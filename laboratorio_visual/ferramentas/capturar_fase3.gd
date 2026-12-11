extends SceneTree
## Capturas Fase 3 — produção, dia + close-up do chão.
## 1. Dia: câmara ortográfica isométrica size 20 sobre a praia
##    (Nino no spawn); 2. Close-up: câmara iso size 6 sobre o chão
##    junto ao spawn (lê a variação subtil dos tiles). Imprime os
##    draw calls de cada plano (RenderingServer) para o antes/depois.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_fase3.gd
##     -- <dia.png> <closeup.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: capturar_fase3.gd -- <dia.png> <closeup.png>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame

	# --- 1. Dia: vista isométrica da praia, size 20.
	var cam := _cam_iso(inst, Vector3(0.0, 1.0, 0.0), 20.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("dia")
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 2. Close-up do chão junto ao spawn, size 6.
	cam = _cam_iso(inst, Vector3(2.0, 1.0, 2.0), 6.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("closeup")
	_gravar(args[1])
	quit(0)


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
	print("capturar_fase3: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_fase3: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
