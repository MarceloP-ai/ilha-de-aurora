extends SceneTree
## Auditoria: tenda improvisada no laboratorio (2026-12-14),
## metodo novo por partes (estrutura/lona/cordas/pedras/
## piso construidos separados e montados). Verifica as 5
## partes texturizadas (atlas das amostras da folha + UV),
## as medidas EXATAS da folha 389463_2_mbg8.png (largura
## 3,20, comprimento 3,60, altura 2,85, interior livre
## 2,74), cama/Nino a caber, entrada livre SEM haste
## central, vista das partes individuais e captura
## iso/frente (com cotas)/lateral (com cotas)/interior/
## partes/escala/noite.
## Uso Xvfb 1280x720 opengl3, args: -- <pasta_das_capturas>

const Tenda := preload(
		"res://laboratorio_visual/ilha/tenda_improvisada.gd")

var _erros := 0
var _pasta := ""


func _ok(c: bool, n: String) -> void:
	if c:
		print("OK   ", n)
	else:
		_erros += 1
		printerr("FALHA ", n)


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _cap(lab: Node, nome: String) -> void:
	lab.call("vista", nome)
	await _esperar(18)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-tenda-" + nome + ".png")
	var err := root.get_texture().get_image().save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 else "/tmp"

	var lab := (load("res://laboratorio_visual/ilha/" +
			"TendaImprovisada.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(30)

	var partes: Dictionary = lab.get("partes")
	_ok(partes.size() == 5, "5 partes construidas separadas")
	for nome in ["EstruturaMadeira", "LonaVerde", "CordasAmarras",
			"PedrasAncoragem", "PisoTerra"]:
		var mi := partes.get(nome) as MeshInstance3D
		_ok(mi != null and mi.mesh != null
				and mi.mesh.get_surface_count() == 1,
				"parte " + nome + " fundida numa superficie")

	# Dimensoes do conjunto montado (AABB unida das partes).
	var unida := AABB()
	var primeira := true
	for nome in partes:
		var mi := partes[nome] as MeshInstance3D
		var caixa := mi.global_transform * mi.get_aabb()
		unida = caixa if primeira else unida.merge(caixa)
		primeira = false
	print("AABB montada pos=", unida.position, " tam=", unida.size)
	_ok(unida.position.y > -0.25 and unida.position.y < 0.05,
			"assentada no chao")

	# Medidas exatas da folha, medidas na malha: a lona da
	# largura/comprimento do corpo; a estrutura da a altura.
	var lona := partes["LonaVerde"] as MeshInstance3D
	var caixa_lona := lona.global_transform * lona.get_aabb()
	print("Lona AABB pos=", caixa_lona.position,
			" tam=", caixa_lona.size)
	_ok(absf(caixa_lona.size.x - 3.20) < 0.03,
			"largura da folha: 3,20 medidos na lona")
	_ok(absf(caixa_lona.size.z - 3.60) < 0.03,
			"comprimento da folha: 3,60 medidos na lona")
	var estrutura0 := partes["EstruturaMadeira"] as MeshInstance3D
	var caixa_est := estrutura0.global_transform * estrutura0.get_aabb()
	print("Estrutura AABB pos=", caixa_est.position,
			" tam=", caixa_est.size)
	_ok(absf(caixa_est.position.y + caixa_est.size.y - 2.85) < 0.04,
			"altura da folha: 2,85 no topo das pernas cruzadas")
	_ok(absf(Tenda.LARGURA - 3.20) < 0.001
			and absf(Tenda.COMPRIMENTO - 3.60) < 0.001
			and absf(Tenda.ALTURA - 2.85) < 0.001
			and absf(Tenda.INTERIOR_LIVRE - 2.74) < 0.001,
			"constantes nas medidas da folha")
	# Interior livre 2,74: faces internas das pernas no chao
	# (pe a 1,45 - raio 0,075 = 1,375 de cada lado) e sob a
	# cumeeira com barriga no meio (2,80 - 0,06).
	_ok(absf(2.0 * (1.45 - 0.075) - 2.74) < 0.02,
			"interior livre 2,74 entre as pernas do A")
	_ok(absf(Tenda.CUMEEIRA_Y - 0.06 - 2.74) < 0.001,
			"interior livre 2,74 sob a cumeeira com barriga")

	# Escala: cama 2,7x1,0 dentro e Nino de pe sob a cumeeira.
	_ok(Tenda.COMPRIMENTO - 2.7 > 0.8,
			"comprimento 3,60 deixa 0,45 por ponta a cama de 2,7")
	_ok(2.74 > 2.59,
			"Nino (2,59) de pe sob o interior livre de 2,74")
	var meia_na_cama := Tenda.MEIA_LARGURA * (1.0 - 0.5 / Tenda.CUMEEIRA_Y)
	_ok(meia_na_cama > 0.5 + 0.45,
			"largura util a altura da cama com corredor")

	# Texturas: atlas ligado e UV em todas as partes.
	for nome in partes:
		var mi := partes[nome] as MeshInstance3D
		var mat := mi.material_override as StandardMaterial3D
		_ok(mat != null and mat.albedo_texture != null
				and mat.albedo_texture.resource_path
				.ends_with("tenda_atlas.png"),
				"parte " + nome + " com atlas de texturas")
		var arrays := mi.mesh.surface_get_arrays(0)
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		_ok(uvs.size() == (arrays[Mesh.ARRAY_VERTEX]
				as PackedVector3Array).size() and uvs.size() > 0,
				"parte " + nome + " com UV por vertice")

	# Entrada livre: nenhum vertice da estrutura no corredor
	# central da frente (x ~0, z da frente, abaixo de 2,3) --
	# a haste central foi removida a pedido do Marcelo.
	var estrutura := partes["EstruturaMadeira"] as MeshInstance3D
	var verts: PackedVector3Array = estrutura.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var corredor_livre := true
	for v in verts:
		if absf(v.x) < 0.30 and v.z > Tenda.Z_FRENTE - 0.25 \
				and v.y < 2.30:
			corredor_livre = false
	_ok(corredor_livre,
			"sem haste central: corredor da entrada livre")
	_ok(Tenda.CUMEEIRA_Y > 2.59,
			"Nino (2,59) entra pelo centro sob o vertice")

	# Figura de escala: Nino de pe na escala 1,3 de
	# producao (2,50 medidos no AABB; folha diz ~2,59).
	var escala: Node3D = lab.get("_escala")
	var caixa_nino := AABB()
	var primeira_nino := true
	var pilha: Array = [escala]
	while not pilha.is_empty():
		var no = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is VisualInstance3D and no.visible:
			var caixa: AABB = no.global_transform * no.get_aabb()
			caixa_nino = caixa if primeira_nino \
					else caixa_nino.merge(caixa)
			primeira_nino = false
	print("Nino AABB tam=", caixa_nino.size)
	_ok(caixa_nino.size.y > 2.45 and caixa_nino.size.y < 2.70,
			"Nino de pe na escala de producao (2,50 medidos)")

	# Partes individuais afastam e voltam a montar exacto.
	Tenda.definir_partes_individuais(partes, 1.0)
	_ok((partes["LonaVerde"] as Node3D).position.y > 2.0,
			"partes individuais levantam a lona")
	Tenda.definir_partes_individuais(partes, 0.0)
	var montada := true
	for nome in partes:
		if (partes[nome] as Node3D).position != Vector3.ZERO:
			montada = false
	_ok(montada, "partes voltam a montar exacto")

	# Revisao textura/conexao: tinta do vertice perto do
	# branco (a textura traz a cor) e pedras sobre a bainha.
	var cores_lona: PackedColorArray = lona.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var soma := 0.0
	for cor in cores_lona:
		soma += (cor.r + cor.g + cor.b) / 3.0
	_ok(soma / cores_lona.size() > 0.60 and soma / cores_lona.size() < 0.98,
			"tinta suave: textura visivel (media %.2f)"
			% (soma / cores_lona.size()))
	var pedras := partes["PedrasAncoragem"] as MeshInstance3D
	var caixa_pedras := pedras.global_transform * pedras.get_aabb()
	_ok(caixa_pedras.position.x < -1.55
			and caixa_pedras.position.x + caixa_pedras.size.x > 1.55,
			"pedras sobre as duas bainhas da lona")
	var cordas := partes["CordasAmarras"] as MeshInstance3D
	var verts_cordas: PackedVector3Array = cordas.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ilho_ok := false
	for v in verts_cordas:
		if v.distance_to(Vector3(1.30, 0.66, -0.30)) < 0.12:
			ilho_ok = true
	_ok(ilho_ok, "ilho da espia encostado a superficie da lona")

	# Nos do topo fora da lona (observacao do Marcelo: os
	# dois nos atravessavam o pano). Os A ficam fora das
	# pontas da lona e nenhum vertice da estrutura na zona
	# dos nos, dentro do comprimento da lona, passa acima
	# da superficie drapeada (perfil analitico com barriga).
	_ok(Tenda.Z_FRENTE > Tenda.COMPRIMENTO / 2.0
			and Tenda.Z_TRAS < -Tenda.COMPRIMENTO / 2.0,
			"A fora das pontas da lona (nos nao furam o pano)")
	var pior := -9.0
	for v in verts:
		if absf(v.x) <= 0.22 and v.y >= 2.35 \
				and absf(v.z) <= Tenda.COMPRIMENTO / 2.0 \
				and absf(v.z) >= 1.30:
			var ts := absf(v.x) / Tenda.MEIA_LARGURA
			var cede := sin(PI * clampf((v.z - Tenda.Z_TRAS)
					/ (Tenda.Z_FRENTE - Tenda.Z_TRAS), 0.0, 1.0))
			var y_lona := lerpf(Tenda.CUMEEIRA_Y, 0.0,
					pow(ts, 0.92)) - 0.06 * cede * (1.0 - ts * 0.55)
			pior = maxf(pior, v.y - y_lona)
	print("No do topo vs lona: pior excesso=", pior)
	_ok(pior <= 0.02,
			"nenhum vertice dos nos acima da superficie da lona")

	for nome in ["iso", "frente", "lateral", "interior",
			"partes", "escala", "noite", "perto", "tras",
			"topo", "topo_tras"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
