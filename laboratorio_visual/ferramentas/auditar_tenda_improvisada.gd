extends SceneTree
## Auditoria: tenda improvisada no laboratorio (2026-12-14),
## metodo novo por partes (estrutura/lona/cordas/pedras/
## piso construidos separados e montados). Verifica as 5
## partes texturizadas (atlas + UV), dimensoes, cama/Nino a
## caber, entrada livre SEM haste central, vista das partes
## individuais e captura iso/frente/lateral/interior/partes/
## escala/noite.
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
	_ok(unida.size.x > 4.4 and unida.size.x < 5.4,
			"pegada com espias ~5,0 de largura")
	_ok(unida.size.z > 4.6 and unida.size.z < 5.6,
			"pegada com espias ~5,1 de comprimento")
	_ok(unida.size.y > 3.1 and unida.size.y < 3.45,
			"topo dos postes cruzados ~3,22")
	_ok(unida.position.y > -0.25 and unida.position.y < 0.05,
			"assentada no chao")

	# Escala: cama 2,7x1,0 dentro e Nino de pe sob a cumeeira.
	_ok(Tenda.COMPRIMENTO > 2.7 + 0.5,
			"comprimento 3,4 deixa folga para a cama de 2,7")
	_ok(Tenda.CUMEEIRA_Y - 0.17 > 2.59,
			"cumeeira com barriga acima do Nino (2,59)")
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

	for nome in ["iso", "frente", "lateral", "interior",
			"partes", "escala", "noite"]:
		await _cap(lab, nome)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
