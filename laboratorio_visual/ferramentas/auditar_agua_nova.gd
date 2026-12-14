extends SceneTree
## Auditoria da agua (2026-12-13): plano unico B enriquecido
## (agua_plano.gd) + espuma em faixa por shader nas celulas da
## margem; celulas de agua invisiveis, colisao/ciclo intactos.
## Sonda detalhada: auditar_agua_plano.gd.
## Uso (Xvfb opengl3 1280x720): godot --path . --resolution
## 1280x720 --rendering-driver opengl3 -s
## res://laboratorio_visual/ferramentas/auditar_agua_nova.gd
## -- <praia_dia> <margem_perto> <entardecer> <noite> <panorama>

var _erros := 0
var _caps: Array = []


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(caminho: String, nome: String) -> void:
	for i in range(10):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 5:
		push_error("uso: auditar_agua_nova.gd -- <dia> <margem> <tarde> <noite> <pano>")
		quit(1)
		return
	_caps = args.slice(0, 5)
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	for i in range(25):
		await process_frame
	var dia: Node = main.get_node("CicloDiaNoite")
	var cam := main.get_node("Camera3D") as Camera3D
	var nino := main.get_node("Nino") as Node3D

	var lib: MeshLibrary = (main.get_node("GridMap") as GridMap).mesh_library
	_ok(lib.get_item_count() == 6, "MeshLibrary 6 itens")
	_ok(lib.get_item_mesh(2).get_surface_count() == 0,
		"celulas de agua invisiveis (plano unico)")
	var agua: Node = main.get_node_or_null("AguaPlano")
	_ok(agua != null, "no AguaPlano")
	var mat_agua := agua.call("get_material") as ShaderMaterial
	_ok(mat_agua != null, "agua plano ShaderMaterial")
	for par in ["crest_texture", "caustics_texture", "normal_texture"]:
		var tex: Texture2D = mat_agua.get_shader_parameter(par)
		_ok(tex != null, "agua parametro " + par)
	var mat_esp := lib.get_item_mesh(3).surface_get_material(0) as ShaderMaterial
	_ok(mat_esp != null, "espuma ShaderMaterial")
	var tex_esp: Texture2D = mat_esp.get_shader_parameter("foam_texture")
	_ok(tex_esp != null and tex_esp.resource_path.ends_with("espuma_faixa.png"),
		"espuma faixa da folha")
	_ok(lib.get_item_shapes(2).size() == 2 and lib.get_item_shapes(3).size() == 2,
		"colisao agua/espuma intacta")

	main.set_process(false)
	(main.get_node("CanvasLayer") as CanvasLayer).visible = false
	var we := main.get_node("WorldEnvironment") as WorldEnvironment
	if we.environment != null:
		we.environment.fog_enabled = false
	nino.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL

	# Praia de dia (agua + margem + espuma).
	dia.call("set_time_of_day", 10.0)
	agua.call("set_fatores", 0.0, 0.0)
	mat_esp.set_shader_parameter("night_factor", 0.0)
	cam.size = 14.0
	cam.position = Vector3(-2, 0, 27) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(-2, 0, 27), Vector3.UP)
	await _capturar(_caps[0], "praia dia")
	# Margem de perto (espuma na beira).
	cam.size = 7.0
	cam.position = Vector3(0, 0, 28.5) + Vector3(6, 8.5, 6)
	cam.look_at(Vector3(0, 0, 28.5), Vector3.UP)
	await _capturar(_caps[1], "margem perto")
	# Entardecer.
	dia.call("set_time_of_day", 18.0)
	agua.call("set_fatores", 0.0, 1.0)
	cam.size = 14.0
	cam.position = Vector3(-2, 0, 27) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(-2, 0, 27), Vector3.UP)
	await _capturar(_caps[2], "entardecer")
	# Noite.
	dia.call("set_time_of_day", 23.0)
	agua.call("set_fatores", 1.0, 0.0)
	mat_esp.set_shader_parameter("night_factor", 1.0)
	await _capturar(_caps[3], "noite")
	# Panorama dia.
	dia.call("set_time_of_day", 10.0)
	agua.call("set_fatores", 0.0, 0.0)
	mat_esp.set_shader_parameter("night_factor", 0.0)
	cam.size = 76.0
	cam.position = Vector3(-6, 0, -6) + Vector3(42, 59.4, 42)
	cam.look_at(Vector3(-6, 0, -6), Vector3.UP)
	await _capturar(_caps[4], "panorama")
	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("auditar_agua_nova: erros=", _erros)
	quit(1 if _erros > 0 else 0)
