extends SceneTree
## Auditoria dos 4 blocos novos em produção (folhas de referência
## do Marcelo, 2026-12-13, enviadas em lote): grama (topo + lado
## de terra com grama a escorrer), areia (topo + lado em estratos),
## pedra (material_rocha) e tábuas de madeira com pregos
## (material_objeto_madeira; danificada guardada, sem sistema).
## Tiles do GridMap: cubo manual, atlas 512x256 topo|lado.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_blocos_novos.gd
##     -- <panorama_iso> <panorama_topo> <praia> <grama> <ruinas> <cabana>

var _main: Node3D
var _erros := 0
var _caps: Array = []


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(caminho: String, nome: String) -> void:
	for i in range(8):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 6:
		push_error("uso: auditar_blocos_novos.gd -- <iso> <topo> <praia> <grama> <ruinas> <cabana>")
		quit(1)
		return
	_caps = [args[0], args[1], args[2], args[3], args[4], args[5]]
	_run()


func _tex_path(mat: Material) -> String:
	var m := mat as StandardMaterial3D
	if m == null or m.albedo_texture == null:
		return ""
	return m.albedo_texture.resource_path


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(20):
		await process_frame
	var dia: Node = _main.get_node("CicloDiaNoite")
	dia.call("set_time_of_day", 10.0)
	var cam := _main.get_node("Camera3D") as Camera3D
	var nino := _main.get_node("Nino") as Node3D
	print("DRAW_CALLS spawn=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# --- MeshLibrary: 2 superfícies nos 4 tiles de chão ---
	var lib: MeshLibrary = load("res://mesh_library.res")
	_ok(lib.get_item_count() == 6, "MeshLibrary com 6 itens")
	var esperado := {
		0: "tex_areia.png",
		1: "tex_grama.png",
		4: "tex_areia_clara.png",
		5: "tex_grama_escura.png",
	}
	for id in esperado:
		var malha: Mesh = lib.get_item_mesh(id)
		_ok(malha.get_surface_count() == 1,
			"item %d %s com 1 superficie (atlas topo|lado)" % [id, lib.get_item_name(id)])
		_ok(_tex_path(malha.surface_get_material(0)).ends_with(esperado[id]),
			"item %d atlas = %s" % [id, esperado[id]])
		var tex := (malha.surface_get_material(0) as StandardMaterial3D).albedo_texture
		_ok(tex.get_width() == 512 and tex.get_height() == 256,
			"item %d atlas 512x256" % id)
		_ok(lib.get_item_shapes(id).size() == 2,
			"item %d colisao intacta" % id)
	_ok(lib.get_item_mesh(2).get_surface_count() == 1
		and lib.get_item_mesh(3).get_surface_count() == 1,
		"agua/espuma intocadas")

	# --- Materiais pedra/madeira ---
	var mat_rocha: StandardMaterial3D = load("res://materiais/material_rocha.tres")
	_ok(_tex_path(mat_rocha).ends_with("tex_rocha.png"), "pedra com albedo novo")
	var mat_mad: StandardMaterial3D = load("res://materiais/material_objeto_madeira.tres")
	_ok(_tex_path(mat_mad).ends_with("tex_madeira.png"), "madeira com tabuad de pregos")
	var mat_dan: StandardMaterial3D = load("res://materiais/material_objeto_madeira_danificada.tres")
	_ok(mat_dan != null and _tex_path(mat_dan).ends_with("tex_madeira_danificada.png"),
		"madeira danificada guardada (sem sistema)")

	# --- Cabana nova de troncos (folha 2026-12-14) ---
	var pos: Node = _main.get_node("Posicionamento")
	var cabana: Node3D = pos.call("_build_solid", "abrigo", Vector2i(4, 8), 0)
	_ok(cabana != null, "cabana construida")
	var parede_ok := false
	for filho in cabana.get_children():
		var mi := filho as MeshInstance3D
		if mi != null and String(mi.name).begins_with("Cabana"):
			if mi.material_override != null and _tex_path(mi.material_override).ends_with("cabana_atlas.png"):
				parede_ok = true
	_ok(parede_ok, "cabana com atlas de troncos/pedra/palha da folha")

	# --- Capturas (sem HUD; nevoa desligada so na captura) ---
	_main.set_process(false) # camera segue o Nino no _process do main
	var canvas := _main.get_node("CanvasLayer") as CanvasLayer
	canvas.visible = false
	var we := _main.get_node("WorldEnvironment") as WorldEnvironment
	if we.environment != null:
		we.environment.fog_enabled = false
	nino.visible = false
	# Panorama isometrico da ilha principal (45/45, ortho 76).
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 76.0
	cam.position = Vector3(-6, 0, -6) + Vector3(42, 59.4, 42)
	cam.look_at(Vector3(-6, 0, -6), Vector3.UP)
	await _capturar(_caps[0], "panorama isometrico")
	# Panorama de topo (norte para cima).
	cam.position = Vector3(-2, 80, 0.01)
	cam.look_at(Vector3(-2, 0, 0), Vector3(0, 0, -1))
	await _capturar(_caps[1], "panorama topo")
	# Praia de perto (areia + coqueiros + lado dos blocos na costa).
	cam.size = 12.5
	cam.position = Vector3(-6, 1, 16) + Vector3(10, 14.14, 10)
	cam.look_at(Vector3(-6, 1, 16), Vector3.UP)
	await _capturar(_caps[2], "praia perto")
	# Grama de perto na transicao grama/areia (borda reta conhecida).
	cam.position = Vector3(2, 1, 8) + Vector3(10, 14.14, 10)
	cam.look_at(Vector3(2, 1, 8), Vector3.UP)
	await _capturar(_caps[3], "grama perto")
	# Ruinas (pedra nova) na praca dos espelhos.
	cam.size = 16.0
	cam.position = Vector3(47.5, 1, 0) + Vector3(10, 14.14, 10)
	cam.look_at(Vector3(47.5, 1, 0), Vector3.UP)
	await _capturar(_caps[4], "ruinas pedra")
	# Cabana nova de perto.
	nino.visible = false
	cam.size = 9.0
	cam.position = Vector3(4, 1.5, 8) + Vector3(7, 9.9, 7)
	cam.look_at(Vector3(4, 1.5, 8), Vector3.UP)
	await _capturar(_caps[5], "cabana nova")
	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("auditar_blocos_novos: erros=", _erros)
	quit(1 if _erros > 0 else 0)
