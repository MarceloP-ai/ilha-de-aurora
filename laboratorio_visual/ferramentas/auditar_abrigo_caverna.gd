extends SceneTree
## Auditoria: abrigo em caverna no laboratorio
## (2026-12-14), folha 389490_8_swsp.png no metodo
## recomendado (partes individuais + medidas + figura de
## escala + amostras seamless). Verifica as 5 partes
## texturizadas (atlas das amostras + UV), as medidas da
## folha (largura 4,60, profundidade 4,80, altura 3,80,
## entrada 2,90, interior 4,20), paredes/cobertura
## LISAS de uma peca so com normais suaves e textura
## triplanar continua por cima (revisao do Marcelo),
## arco de madeira por dentro da boca sem a atravessar,
## corredor da entrada
## livre, cama/Nino a caber, desvanecimento proposto da
## cobertura/fachada, vista das partes individuais e
## captura iso/frente/lateral/interior/partes/escala/
## noite/arco.
## Uso Xvfb 1280x720 opengl3, args: -- <pasta_das_capturas>

const Caverna := preload(
		"res://laboratorio_visual/ilha/abrigo_caverna.gd")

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
			"ilha-de-aurora-caverna-" + nome + ".png")
	var err := root.get_texture().get_image().save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _caixa(partes: Dictionary, nome: String) -> AABB:
	var mi := partes[nome] as MeshInstance3D
	return mi.global_transform * mi.get_aabb()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 else "/tmp"

	var lab := (load("res://laboratorio_visual/ilha/" +
			"AbrigoCaverna.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await _esperar(30)

	var partes: Dictionary = lab.get("partes")
	_ok(partes.size() == 5, "5 partes construidas separadas")
	for nome in ["ArcoEntrada", "ParedesLateraisFundo",
			"CoberturaRochosa", "PisoPedra",
			"PedrasMusgoBorda"]:
		var mi := partes.get(nome) as MeshInstance3D
		_ok(mi != null and mi.mesh != null
				and mi.mesh.get_surface_count() == 1,
				"parte " + nome + " fundida numa superficie")

	# Medidas da folha medidas na malha: corpo = paredes +
	# cobertura (a base de maquete e as pedras de borda
	# passam do corpo, como na folha).
	var corpo := _caixa(partes, "ParedesLateraisFundo") \
			.merge(_caixa(partes, "CoberturaRochosa"))
	print("Corpo AABB pos=", corpo.position,
			" tam=", corpo.size)
	_ok(absf(corpo.size.x - 4.60) < 0.03,
			"largura da folha: 4,60 medidos no corpo")
	_ok(absf(corpo.size.z - 4.80) < 0.06,
			"profundidade da folha: 4,80 medidos no corpo")
	_ok(absf(corpo.position.y + corpo.size.y - 3.80) < 0.03,
			"altura da folha: 3,80 no topo da cobertura")
	_ok(corpo.position.y > -0.05 and corpo.position.y < 0.05,
			"assentada no chao")
	_ok(absf(Caverna.LARGURA - 4.60) < 0.001
			and absf(Caverna.PROFUNDIDADE - 4.80) < 0.001
			and absf(Caverna.ALTURA - 3.80) < 0.001
			and absf(Caverna.ENTRADA_ALTURA - 2.90) < 0.001
			and absf(Caverna.INTERIOR_PROFUNDIDADE - 4.20) < 0.001,
			"constantes nas medidas da folha")
	_ok(absf(Caverna.Z_FRENTE_INT - Caverna.Z_FUNDO_INT
			- 4.20) < 0.001,
			"profundidade interior 4,20 entre fachada e fundo")

	# Arco de madeira por dentro da boca, sem atravessar:
	# vertices da madeira atras da face interna da fachada
	# e dentro do perfil da abertura.
	var arco := partes["ArcoEntrada"] as MeshInstance3D
	var verts: PackedVector3Array = arco.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var uvs_arco: PackedVector2Array = arco.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var madeira_atras := true
	var madeira_dentro := true
	var topo_viga := 0.0
	for k in range(verts.size()):
		var v := verts[k]
		# Regiao madeira/ponta no UV2.x (3/5).
		if uvs_arco[k].x > 2.5:
			if v.z > Caverna.Z_FRENTE_INT - 0.02:
				madeira_atras = false
			if absf(v.x) > 1.02 or v.y > 2.92:
				madeira_dentro = false
			topo_viga = maxf(topo_viga, v.y)
	print("Topo da viga=", topo_viga)
	_ok(madeira_atras,
			"madeira do arco atras da fachada (nao atravessa)")
	_ok(madeira_dentro,
			"madeira dentro do perfil da boca em arco")
	_ok(absf(topo_viga - 2.90) < 0.03,
			"altura da entrada 2,90 no topo da viga")
	_ok(Caverna.VIGA_VAO > 2.59,
			"Nino (2,59) entra de pe sob a viga (vao 2,72)")

	# Corredor da entrada livre: nenhum vertice das
	# paredes no centro da boca abaixo do vao da viga.
	var paredes := partes["ParedesLateraisFundo"] as MeshInstance3D
	var verts_p: PackedVector3Array = paredes.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var corredor_livre := true
	for v in verts_p:
		# Dentro do perfil da boca (abaixo da curva do
		# arco) nao pode haver vertice da casca lisa.
		if absf(v.x) < Caverna.BOCA_MEIA - 0.02 and v.z > 1.85:
			var arco_y: float = Caverna.BOCA_ARCO_Y \
					+ sqrt(maxf(0.0, Caverna.BOCA_MEIA
					* Caverna.BOCA_MEIA - v.x * v.x))
			if v.y < arco_y - 0.04:
				if corredor_livre:
					print("Vertice no corredor: ", v,
							" arco_y=", arco_y)
				corredor_livre = false
	_ok(corredor_livre, "corredor central da entrada livre")

	# Escala: cama 2,7x1,0 dentro e Nino de pe no interior.
	_ok(Caverna.INTERIOR_PROFUNDIDADE - 2.7 > 1.2,
			"interior 4,20 deixa folga a cama de 2,7")
	_ok(2.0 * Caverna.X_INT - 1.0 > 1.6,
			"largura interior 3,40: cama + corredor")
	_ok(Caverna.TETO_Y > 2.59,
			"Nino (2,59) de pe sob o teto interior (3,00)")

	# Texturas: atlas ligado e UV em todas as partes.
	for nome in partes:
		var mi := partes[nome] as MeshInstance3D
		var mat := mi.material_override as ShaderMaterial
		var atlas: Texture2D = mat.get_shader_parameter("atlas") \
				if mat != null else null
		_ok(mat != null and mat.shader != null
				and mat.shader.resource_path
				.ends_with("caverna_continua.gdshader")
				and atlas != null
				and atlas.resource_path
				.ends_with("caverna_atlas.png"),
				"parte " + nome + " com shader continuo + atlas")
		var arrays := mi.mesh.surface_get_arrays(0)
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		_ok(uvs.size() == (arrays[Mesh.ARRAY_VERTEX]
				as PackedVector3Array).size() and uvs.size() > 0
				and uv2s.size() == uvs.size(),
				"parte " + nome + " com UV + UV2 por vertice")

	# Textura continua (observacao do Marcelo): o UV das
	# paredes e o plano local pelo eixo dominante, sem
	# desvio nem repeticao por bloco -- vertices vizinhos
	# de blocos diferentes partilham o mesmo plano.
	var arr_p := paredes.mesh.surface_get_arrays(0)
	var norm_p: PackedVector3Array = arr_p[Mesh.ARRAY_NORMAL]
	var uv_p: PackedVector2Array = arr_p[Mesh.ARRAY_TEX_UV]
	var continuo := true
	for k in range(verts_p.size()):
		var v := verts_p[k]
		var nrm := norm_p[k]
		var esperado: Vector2
		if absf(nrm.y) >= absf(nrm.x) \
				and absf(nrm.y) >= absf(nrm.z):
			esperado = Vector2(v.x, v.z)
		elif absf(nrm.x) >= absf(nrm.z):
			esperado = Vector2(v.z, v.y)
		else:
			esperado = Vector2(v.x, v.y)
		if uv_p[k].distance_to(esperado) > 0.001:
			continuo = false
	_ok(continuo,
			"UV das paredes continuo no plano local (sem bloco)")
	# Sem tinta aleatoria por bloco: poucas cores base
	# (rocha/fundo escuro), o tom varia no shader.
	var cores_p: PackedColorArray = arr_p[Mesh.ARRAY_COLOR]
	var distintas: Array = []
	for cor in cores_p:
		var vista_cor := false
		for outra in distintas:
			if absf(cor.r - outra.r) + absf(cor.g - outra.g) + absf(cor.b - outra.b) < 0.001:
				vista_cor = true
		if not vista_cor:
			distintas.append(cor)
	print("Cores distintas nas paredes=", distintas.size())
	_ok(distintas.size() <= 4,
			"paredes sem tinta por bloco (tom continuo)")

	# Paredes lisas de uma peca so (revisao do Marcelo):
	# normais suaves variadas (sem facetas de bloco) nas
	# paredes e na cobertura, e shader triplanar.
	for nome_liso in ["ParedesLateraisFundo",
			"CoberturaRochosa"]:
		var arr_l := (partes[nome_liso] as MeshInstance3D) \
				.mesh.surface_get_arrays(0)
		var norm_l: PackedVector3Array = arr_l[Mesh.ARRAY_NORMAL]
		var nao_eixo := 0
		var normais_distintas := {}
		for nrm_l in norm_l:
			if maxf(absf(nrm_l.x), maxf(absf(nrm_l.y),
					absf(nrm_l.z))) < 0.98:
				nao_eixo += 1
			normais_distintas[Vector3i(
					roundi(nrm_l.x * 20.0),
					roundi(nrm_l.y * 20.0),
					roundi(nrm_l.z * 20.0))] = true
		print(nome_liso, " vertices=", norm_l.size(),
				" normais nao-eixo=", nao_eixo,
				" distintas=", normais_distintas.size())
		_ok(norm_l.size() > 1500
				and float(nao_eixo) / norm_l.size() > 0.15
				and normais_distintas.size() > 80,
				nome_liso + " lisa: normais suaves variadas")
	var codigo_shader: String = ((partes[
			"ParedesLateraisFundo"] as MeshInstance3D)
			.material_override as ShaderMaterial) \
			.shader.code
	_ok(codigo_shader.contains("triplanar"),
			"textura triplanar continua sobre a casca lisa")

	# Tinta suave: a textura traz a cor (media perto do
	# branco multiplicado pelo fator do material).
	var cores: PackedColorArray = paredes.mesh \
			.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var soma := 0.0
	for cor in cores:
		soma += (cor.r + cor.g + cor.b) / 3.0
	_ok(soma / cores.size() > 0.70 and soma / cores.size() < 1.02,
			"tinta suave: textura visivel (media %.2f)"
			% (soma / cores.size()))

	# Figura de escala: Nino de pe na escala de producao.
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

	# Desvanecimento proposto: vista interior poe cobertura
	# e paredes translucidas e repõe ao sair.
	lab.call("vista", "interior")
	var mat_cob := (partes["CoberturaRochosa"] as MeshInstance3D) \
			.material_override as ShaderMaterial
	_ok(mat_cob.shader.resource_path
			.ends_with("caverna_continua_fade.gdshader")
			and float(mat_cob.get_shader_parameter("alfa")) < 0.3,
			"cobertura desvanece na vista interior (proposta)")
	lab.call("vista", "iso")
	mat_cob = (partes["CoberturaRochosa"] as MeshInstance3D) \
			.material_override as ShaderMaterial
	_ok(mat_cob.shader.resource_path
			.ends_with("caverna_continua.gdshader"),
			"cobertura opaca fora da vista interior")

	# Partes individuais afastam e voltam a montar exacto.
	Caverna.definir_partes_individuais(partes, 1.0)
	_ok((partes["CoberturaRochosa"] as Node3D).position.y > 2.0,
			"partes individuais levantam a cobertura")
	Caverna.definir_partes_individuais(partes, 0.0)
	var montada := true
	for nome in partes:
		if (partes[nome] as Node3D).position != Vector3.ZERO:
			montada = false
	_ok(montada, "partes voltam a montar exacto")

	for nome in ["iso", "frente", "lateral", "interior",
			"partes", "escala", "noite", "arco", "parede"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
