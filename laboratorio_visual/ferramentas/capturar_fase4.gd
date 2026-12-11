extends SceneTree
## Capturas Fase 4 — produção, dia + close-up do vento num arbusto.
## 1. Dia: câmara ortográfica isométrica size 20 sobre a praia
##    (Nino no spawn); 2. Close-up: câmara iso size 6 sobre a copa
##    do Arbusto1 (-5, 1.8, -7.5), duas capturas com 40 quadros de
##    intervalo — a diferença média de píxeis na região central
##    prova que o topo se move (vento) e a base fica presa. Imprime
##    os draw calls de cada plano (RenderingServer) para o
##    antes/depois (Fase 3: closeup 223 dc; Fase 2: dia 349-354 dc).
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_fase4.gd
##     -- <dia.png> <closeup.png> <closeup_t0.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: capturar_fase4.gd -- <dia.png> <closeup.png> <closeup_t0.png>")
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

	# --- 2. Close-up da copa do Arbusto1, size 6, dois instantes.
	cam = _cam_iso(inst, Vector3(-5.0, 1.8, -7.5), 6.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("closeup")
	var img_a := root.get_texture().get_image()
	_gravar_img(img_a, args[2])
	for i in range(40):
		await process_frame
	var img_b := root.get_texture().get_image()
	_gravar_img(img_b, args[1])
	_medir_movimento(img_a, img_b)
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
	print("capturar_fase4: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	_gravar_img(root.get_texture().get_image(), saida)


func _gravar_img(img: Image, saida: String) -> void:
	var err := img.save_png(saida)
	print("capturar_fase4: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())


func _medir_movimento(a: Image, b: Image) -> void:
	# Região central (a copa do arbusto ocupa o centro do close-up):
	# diferença média absoluta por canal. Se o vento mexe o topo,
	# há diferença > 0 nas margens da copa; se nada se mexesse,
	# seria 0.00 (a luz do dia é fixa entre os dois instantes).
	var w := a.get_width()
	var h := a.get_height()
	var x0 := w / 4
	var y0 := h / 4
	var x1 := w * 3 / 4
	var y1 := h * 3 / 4
	var soma := 0.0
	var n := 0
	var maximo := 0.0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			soma += d
			n += 1
			if d > maximo:
				maximo = d
	var media := soma / float(n) if n > 0 else 0.0
	print("capturar_fase4: movimento closeup (40 quadros): media_abs=",
		snappedf(media * 255.0, 0.01), " /255  max=",
		snappedf(maximo * 255.0, 0.01), " /255  px_amostrados=", n)
