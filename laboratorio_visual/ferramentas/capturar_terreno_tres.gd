extends SceneTree
## Capturas do terreno para a alteração 3 (migração para os .tres).
## 1. Vista isométrica dia size 20 sobre o spawn (areia/relva/água/
## espuma); 2. Close-up size 6 sobre a fronteira areia-relva em
## (2,1,6). Imprime os draw calls. Serve para comparar ANTES e
## DEPOIS da regeneração da mesh_library.res com os .tres do
## Item 1 — as imagens devem ser (quase) idênticas.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_terreno_tres.gd
##     -- <dia.png> <closeup.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: capturar_terreno_tres.gd -- <dia.png> <closeup.png>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var nino := inst.get_node("Nino") as CharacterBody3D
	await _acordar(nino)
	var cam := _cam_iso(inst, Vector3(0.0, 1.0, 0.0), 20.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("dia")
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame
	cam = _cam_iso(inst, Vector3(2.0, 1.0, 6.0), 6.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("closeup")
	_gravar(args[1])
	quit(0)


func _acordar(nino: CharacterBody3D) -> void:
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 300:
		await physics_frame
		espera += 1
	print("capturar_terreno_tres: Nino acordado apos ", espera, " quadros")


func _cam_iso(pai: Node, alvo: Vector3, tamanho: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.position = alvo + Vector3(10.0, 14.14, 10.0)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 100.0
	cam.current = true
	pai.add_child(cam)
	return cam


func _imprimir_dc(plano: String) -> void:
	var rs := RenderingServer
	print("capturar_terreno_tres: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_terreno_tres: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
