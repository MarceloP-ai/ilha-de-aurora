extends SceneTree
## Auditoria das texturas das ruínas na prévia de migração
## (2026-12-15): inventário de destinos (muro, colunas,
## praça/caminhos, cristal, espelhos, bloco, placa, portão,
## barreira, ponte, exterior do templo), nenhum cinzento
## liso indevido, UV/alfa/ordem, feixe sem cruzamentos e
## capturas antes/depois. Produção intacta, sem push.
## Uso:
## xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/previa_migracao_texturas.gd -- --capturas

const Migracao := preload("res://scripts/migracao_previa.gd")

var _checks := 0
var _erros := 0
var _camera: Camera3D
var _migracao: Dictionary


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> void:
	await _frames(5)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := OS.get_environment("HOME") \
		+ "/workspace/godot/" + nome
	_ok(img.save_png(caminho) == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


func _apontar(de: Vector3, para: Vector3, tamanho: float) -> void:
	_camera.position = de
	_camera.look_at(para, Vector3.UP)
	_camera.size = tamanho


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var palco := Node3D.new()
	root.add_child(palco)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.93, 0.91, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.92)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	ambiente.environment = env
	palco.add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -38, 0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	palco.add_child(sol)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(90, 90)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.82, 0.80, 0.74)
	chao.material_override = mat_chao
	chao.position.y = -1.62
	palco.add_child(chao)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 260.0
	_camera.current = true
	palco.add_child(_camera)
	var nino := CharacterBody3D.new()
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.325
	capsula.height = 1.9
	forma.shape = capsula
	forma.position.y = 0.95
	nino.add_child(forma)
	palco.add_child(nino)
	nino.global_position = Vector3(Migracao.SPAWN.x,
		Migracao.altura(Migracao.SPAWN.x, Migracao.SPAWN.z) + 0.3,
		Migracao.SPAWN.z)
	var canvas := CanvasLayer.new()
	palco.add_child(canvas)
	var recursos := Node.new()
	palco.add_child(recursos)
	var main_stub := Node.new()
	palco.add_child(main_stub)
	_migracao = Migracao.construir(palco, nino, canvas,
		recursos, main_stub)
	await _frames(10)
	var livro: Node = _migracao["livro"]
	var stats: Dictionary = _migracao["texturas_ruinas"]
	print("TEXTURAS antes=", stats["antes"])
	print("TEXTURAS depois=", stats["depois"])
	print("TEXTURAS destinos tris=", stats["destinos"],
		" total=", stats["tris"])
	_ok(int(stats["antes"]["lisas_indevidas"].size()) > 0,
		"inventario antes regista lisos indevidos (%d)"
		% stats["antes"]["lisas_indevidas"].size())
	_ok(stats["depois"]["lisas_indevidas"].is_empty(),
		"nenhum elemento liso indevido depois")
	_ok(int(stats["depois"]["texturizadas"])
		> int(stats["antes"]["texturizadas"]),
		"mais superficies texturizadas (%d -> %d)" % [
		stats["antes"]["texturizadas"],
		stats["depois"]["texturizadas"]])
	for destino in ["muro_tijolo", "praca_piso", "patio_piso",
			"pedra_clara", "pedra_escura", "musgo",
			"arbusto_folha", "bronze", "dourado",
			"portao_tijolo", "urna_barro"]:
		_ok(int(stats["destinos"].get(destino, 0)) > 0,
			"destino presente " + destino)
	_ok(int(stats["desconhecidos"]) == 0,
		"nenhuma cor sem destino")
	print("TEXTURAS degenerados=", stats["degenerados"],
		" invertidos=", stats["invertidos"],
		" por malha=", stats["fundidas"].keys())
	for caminho in stats["fundidas"]:
		print("TEXTURAS malha ", caminho, " degenerados=",
			stats["fundidas"][caminho]["degenerados"],
			" invertidos=",
			stats["fundidas"][caminho]["invertidos"])
	_ok(int(stats["invertidos"]) == 0,
		"ordem horaria Godot em todas as faces")
	# Degenerados dos polos das esferas removidos na
	# repartição; a malha de saída é recontada abaixo.
	_ok(int(stats["degenerados"]) > 0,
		"degenerados dos polos removidos (%d)"
		% int(stats["degenerados"]))
	# UV finito, alfa de vértice 1 e textura em cada
	# superfície repartida.
	var uv_ok := true
	var alfa_ok := true
	var tex_ok := true
	var superficies := 0
	var deg_saida := 0
	for caminho in ["RuinasNovasFusao", "BlocoEmpurravel/Bloco",
			"PortaoPedra/PortaoLaje"]:
		var mi := livro.get_node(caminho) as MeshInstance3D
		superficies += mi.mesh.get_surface_count()
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			tex_ok = tex_ok and m is StandardMaterial3D and (
				(m as StandardMaterial3D).albedo_texture != null
				or (m as StandardMaterial3D).emission_enabled)
			var arr := mi.mesh.surface_get_arrays(s)
			for uv in arr[Mesh.ARRAY_TEX_UV]:
				uv_ok = uv_ok and is_finite(uv.x) \
					and is_finite(uv.y)
			for cor in arr[Mesh.ARRAY_COLOR]:
				alfa_ok = alfa_ok and cor.a == 1.0
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for ti in range(0, idxs.size(), 3):
				if (vs[idxs[ti + 1]] - vs[idxs[ti]]).cross(
						vs[idxs[ti + 2]] - vs[idxs[ti]]
						).length() < 0.0000001:
					deg_saida += 1
	print("TEXTURAS superficies repartidas=", superficies)
	_ok(uv_ok, "UV finito em todas as superficies")
	_ok(alfa_ok, "alfa de vertice sempre 1")
	_ok(tex_ok, "textura (ou emissao do cristal) por superficie")
	_ok(deg_saida == 0, "zero degenerados na malha de saida")
	# Exterior do templo já texturizado continua presente.
	var templo_tex := 0
	for filho in livro.get_children():
		if String(filho.name).begins_with("TemploTex_"):
			templo_tex += 1
	print("TEMPLO superficies texturizadas=", templo_tex)
	_ok(templo_tex >= 8, "exterior do templo texturizado")
	# Ponte texturizada.
	var ponte_tex := 0
	var pilha: Array = [_migracao["raiz"]]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is MeshInstance3D and (String(no.name).contains(
				"TabuaPonte") or String(no.name).contains(
				"VigaPonte")):
			var m := (no as MeshInstance3D).material_override
			if m is StandardMaterial3D and (m \
					as StandardMaterial3D).albedo_texture != null:
				ponte_tex += 1
		for filho in no.get_children():
			pilha.append(filho)
	print("PONTE pecas texturizadas=", ponte_tex)
	_ok(ponte_tex == 11, "ponte: 9 tabuas + 2 vigas texturizadas")
	# Feixe e geometria do puzzle intactos.
	var intersecoes: Array = livro.call("feixe_intersecoes")
	print("FEIXE intersecoes=", intersecoes)
	_ok(intersecoes.is_empty(),
		"feixe sem cruzamentos (512 combinacoes cobertas)")
	if "--capturas" in OS.get_cmdline_user_args():
		# Mesma câmara da captura "antes" das ruínas.
		_apontar(Vector3(2, 20, 4), Vector3(-13.0, 7.5, -11.0),
			15.0)
		await _captura("ilha-de-aurora-migracao-texturas-depois.png")
		# Muro, portão, bloco e placa de perto.
		_apontar(Vector3(-2, 15, 3), Vector3(-14.0, 7.6, -7.0),
			9.0)
		await _captura("ilha-de-aurora-migracao-texturas-muro.png")
		# Praça, espelhos e Cristal do Sol.
		_apontar(Vector3(-3, 14, 6), Vector3(-14.5, 7.6, -4.0),
			10.0)
		await _captura("ilha-de-aurora-migracao-texturas-praca.png")
		# Frente do templo e barreira.
		_apontar(Vector3(-4, 16, -4), Vector3(-15.0, 8.6, -15.0),
			10.0)
		await _captura("ilha-de-aurora-migracao-texturas-templo.png")
		# Isométrico geral do platô.
		_apontar(Vector3(4, 22, 6), Vector3(-13.0, 7.0, -11.0),
			19.0)
		await _captura("ilha-de-aurora-migracao-texturas-iso.png")
		# Ponte no vale.
		var cx := Migracao.centro_canal(4.0)
		_apontar(Vector3(cx + 9, 8, 13), Vector3(cx, 1.0, 4.0),
			8.0)
		await _captura("ilha-de-aurora-migracao-texturas-ponte.png")
	print("PREVIA_MIGRACAO_TEXTURAS checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
