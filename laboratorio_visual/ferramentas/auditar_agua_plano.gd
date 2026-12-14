extends SceneTree
## Auditoria da agua B enriquecida em producao (2026-12-13):
## plano unico por profundidade (Beer-Lambert, refracao, normais
## cruzados, Fresnel, glitter, Gerstner leve, espuma por
## profundidade, causticas), celulas de agua invisiveis com
## colisao intacta, celulas de espuma mantidas, saia lateral.
## Uso (Xvfb opengl3 1280x720): godot --path . --resolution
## 1280x720 --rendering-driver opengl3 -s
## res://laboratorio_visual/ferramentas/auditar_agua_plano.gd
## -- <prefixo_saida>

var _erros := 0
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(nome: String) -> void:
	for i in range(14):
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
		push_error("uso: auditar_agua_plano.gd -- <prefixo>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	for i in range(30):
		await process_frame
	var dia: Node = main.get_node("CicloDiaNoite")
	var cam := main.get_node("Camera3D") as Camera3D
	var nino := main.get_node("Nino") as Node3D
	var grid := main.get_node("GridMap") as GridMap

	var agua: Node = main.get_node_or_null("AguaPlano")
	_ok(agua != null, "no AguaPlano existe")
	var plano := agua.get_node_or_null("PlanoAgua") as MeshInstance3D
	var saia := agua.get_node_or_null("SaiaAgua") as MeshInstance3D
	_ok(plano != null and saia != null, "plano + saia existem")
	var mat := agua.call("get_material") as ShaderMaterial
	_ok(mat != null, "material do plano")
	for par in ["crest_texture", "caustics_texture", "normal_texture"]:
		_ok(mat.get_shader_parameter(par) != null, "parametro " + par)
	_ok(absf(plano.position.y - 0.52) < 0.001, "plano a y=0,52")
	var pm := plano.mesh as PlaneMesh
	_ok(pm != null and pm.subdivide_width >= 100,
		"plano subdividido p/ Gerstner")

	var lib: MeshLibrary = grid.mesh_library
	_ok(lib.get_item_mesh(2).get_surface_count() == 0,
		"celulas de agua invisiveis (malha vazia)")
	_ok(lib.get_item_shapes(2).size() == 2
		and lib.get_item_shapes(3).size() == 2,
		"colisao agua/espuma intacta")
	var mat_esp := lib.get_item_mesh(3).surface_get_material(0) as ShaderMaterial
	_ok(mat_esp != null
		and (mat_esp.get_shader_parameter("foam_texture") as Texture2D) != null,
		"celulas de espuma mantidas")
	var n_agua := 0
	var n_espuma := 0
	for c in grid.get_used_cells():
		var item := grid.get_cell_item(c)
		if item == 2:
			n_agua += 1
		elif item == 3:
			n_espuma += 1
	print("celulas agua=", n_agua, " espuma=", n_espuma)
	_ok(n_agua > 500 and n_espuma > 50, "celulas agua/espuma no mapa")

	main.set_process(false)
	(main.get_node("CanvasLayer") as CanvasLayer).visible = false
	var we := main.get_node("WorldEnvironment") as WorldEnvironment
	if we.environment != null:
		we.environment.fog_enabled = false
	nino.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL

	var vistas := {
		"praia": [14.0, Vector3(-2, 0, 27), 10.0],
		"perto": [7.0, Vector3(0, 0, 28.5), 10.0],
		"panorama": [58.0, Vector3(9, 0, 0), 10.0],
		"canal-templo": [16.0, Vector3(42, 0, -4), 10.0],
		"entardecer": [14.0, Vector3(-2, 0, 27), 18.0],
		"noite": [14.0, Vector3(-2, 0, 27), 23.0],
	}
	for vista in vistas:
		var cfg: Array = vistas[vista]
		dia.call("set_time_of_day", cfg[2])
		cam.size = cfg[0]
		var alvo: Vector3 = cfg[1]
		cam.position = alvo + Vector3(11, 15.5, 11) * (cam.size / 14.0)
		cam.look_at(alvo, Vector3.UP)
		await _capturar(vista)
	# Fatores do ciclo chegam ao shader (noite = 1).
	_ok(absf(float(mat.get_shader_parameter("night_factor")) - 1.0) < 0.05,
		"night_factor=1 a noite no plano")
	dia.call("set_time_of_day", 10.0)
	for i in range(6):
		await process_frame
	_ok(absf(float(mat.get_shader_parameter("night_factor"))) < 0.05,
		"night_factor=0 de dia no plano")
	print("auditar_agua_plano: erros=", _erros)
	quit(1 if _erros > 0 else 0)
