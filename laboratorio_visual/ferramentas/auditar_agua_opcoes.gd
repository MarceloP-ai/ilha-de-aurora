extends SceneTree
## LAB agua (2026-12-13): compara 3 vias sobre a cena real sem
## tocar producao — A shader atual refinado + espuma por
## profundidade; B plano unico por profundidade; C plano
## brinquedo em faixas com ondas de vertice. Capturas iguais:
## praia/perto/panorama/entardecer/noite por opcao.
## Uso: godot --path . --resolution 1280x720
## --rendering-driver opengl3 -s
## res://laboratorio_visual/ferramentas/auditar_agua_opcoes.gd
## -- <prefixo_saida>

var _erros := 0
var _prefixo := ""
var _args: Array = []


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(nome: String) -> void:
	for i in range(12):
		await process_frame
	var caminho := _prefixo + nome + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho, " draw_calls=",
		RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_agua_opcoes.gd -- <prefixo>")
		quit(1)
		return
	_prefixo = args[0]
	_args = args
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
	var mat_orig := lib.get_item_mesh(2).surface_get_material(0) as ShaderMaterial
	var mat_esp := lib.get_item_mesh(3).surface_get_material(0) as ShaderMaterial
	_ok(mat_orig != null and mat_esp != null, "materiais agua/espuma")

	main.set_process(false)
	(main.get_node("CanvasLayer") as CanvasLayer).visible = false
	var we := main.get_node("WorldEnvironment") as WorldEnvironment
	if we.environment != null:
		we.environment.fog_enabled = false
	nino.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL

	var vistas := {
		"praia": [14.0, Vector3(-2, 0, 27)],
		"perto": [7.0, Vector3(0, 0, 28.5)],
		"panorama": [58.0, Vector3(9, 0, 0)],
	}

	var opcoes: Array = ["a", "b", "c"]
	if _args.size() > 1:
		opcoes = String(_args[1]).split(",")
	for opcao in opcoes:
		var plano: MeshInstance3D = null
		if opcao == "a":
			var m := ShaderMaterial.new()
			m.shader = load(
				"res://laboratorio_visual/shaders/agua_opcao_a.gdshader")
			for par in ["albedo_texture", "deep_texture", "caustics_texture"]:
				m.set_shader_parameter(par, mat_orig.get_shader_parameter(par))
			lib.get_item_mesh(2).surface_set_material(0, m)
			mat_esp.set_shader_parameter("alpha", 0.0)
		else:
			lib.get_item_mesh(2).surface_set_material(0, mat_orig)
			mat_orig.set_shader_parameter("alpha", 0.0)
			mat_orig.set_shader_parameter("side_alpha", 0.0)
			mat_esp.set_shader_parameter("alpha", 0.85 if opcao == "c" else 0.0)
			plano = MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(140, 110)
			if opcao == "c":
				pm.subdivide_width = 180
				pm.subdivide_depth = 140
			plano.mesh = pm
			var m := ShaderMaterial.new()
			m.shader = load("res://laboratorio_visual/shaders/agua_opcao_"
				+ opcao + ".gdshader")
			if opcao == "b":
				m.set_shader_parameter("crest_texture",
					mat_orig.get_shader_parameter("albedo_texture"))
			plano.material_override = m
			plano.position = Vector3(10, 0.54, 0)
			plano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(plano)
		var mat_atual: ShaderMaterial = (plano.material_override
			if plano != null else lib.get_item_mesh(2).surface_get_material(0))

		for vista in vistas:
			dia.call("set_time_of_day", 10.0)
			mat_atual.set_shader_parameter("night_factor", 0.0)
			mat_atual.set_shader_parameter("sunset_factor", 0.0)
			mat_esp.set_shader_parameter("night_factor", 0.0)
			var cfg: Array = vistas[vista]
			cam.size = cfg[0]
			var alvo: Vector3 = cfg[1]
			cam.position = alvo + Vector3(11, 15.5, 11) * (cam.size / 14.0)
			cam.look_at(alvo, Vector3.UP)
			await _capturar(opcao + "-" + vista)
		# Entardecer e noite na vista praia.
		cam.size = 14.0
		cam.position = Vector3(-2, 0, 27) + Vector3(11, 15.5, 11)
		cam.look_at(Vector3(-2, 0, 27), Vector3.UP)
		dia.call("set_time_of_day", 18.0)
		mat_atual.set_shader_parameter("sunset_factor", 1.0)
		await _capturar(opcao + "-entardecer")
		dia.call("set_time_of_day", 23.0)
		mat_atual.set_shader_parameter("sunset_factor", 0.0)
		mat_atual.set_shader_parameter("night_factor", 1.0)
		mat_esp.set_shader_parameter("night_factor", 1.0)
		await _capturar(opcao + "-noite")
		if plano != null:
			plano.queue_free()
			await process_frame
		mat_orig.set_shader_parameter("alpha", 0.78)
		mat_orig.set_shader_parameter("side_alpha", 0.92)
		mat_esp.set_shader_parameter("alpha", 0.85)
	lib.get_item_mesh(2).surface_set_material(0, mat_orig)
	print("auditar_agua_opcoes: erros=", _erros)
	quit(1 if _erros > 0 else 0)
