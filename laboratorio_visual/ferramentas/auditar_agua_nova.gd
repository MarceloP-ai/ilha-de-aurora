extends SceneTree
## Auditoria da agua nova (folhas do Marcelo, duas imagens,
## 2026-12-13): superficie/profunda/causticas/bolhas por UV do
## mundo, espuma em faixa por shader, alfa/colisao/ciclo intactos.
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

	var lib: MeshLibrary = load("res://mesh_library.res")
	_ok(lib.get_item_count() == 6, "MeshLibrary 6 itens")
	var mat_agua := lib.get_item_mesh(2).surface_get_material(0) as ShaderMaterial
	_ok(mat_agua != null, "agua ShaderMaterial")
	for par in ["albedo_texture", "deep_texture", "caustics_texture",
			"bubbles_texture", "normal_texture"]:
		var tex: Texture2D = mat_agua.get_shader_parameter(par)
		_ok(tex != null, "agua parametro " + par)
	_ok(absf(float(mat_agua.get_shader_parameter("alpha")) - 0.78) < 0.001,
		"agua alfa 0.78 intacto")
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
	mat_agua.set_shader_parameter("night_factor", 0.0)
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
	mat_agua.set_shader_parameter("sunset_factor", 1.0)
	cam.size = 14.0
	cam.position = Vector3(-2, 0, 27) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(-2, 0, 27), Vector3.UP)
	await _capturar(_caps[2], "entardecer")
	# Noite.
	dia.call("set_time_of_day", 23.0)
	mat_agua.set_shader_parameter("sunset_factor", 0.0)
	mat_agua.set_shader_parameter("night_factor", 1.0)
	mat_esp.set_shader_parameter("night_factor", 1.0)
	await _capturar(_caps[3], "noite")
	# Panorama dia.
	dia.call("set_time_of_day", 10.0)
	mat_agua.set_shader_parameter("night_factor", 0.0)
	mat_esp.set_shader_parameter("night_factor", 0.0)
	cam.size = 76.0
	cam.position = Vector3(-6, 0, -6) + Vector3(42, 59.4, 42)
	cam.look_at(Vector3(-6, 0, -6), Vector3.UP)
	await _capturar(_caps[4], "panorama")
	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("auditar_agua_nova: erros=", _erros)
	quit(1 if _erros > 0 else 0)
