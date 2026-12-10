extends SceneTree
## Tarefa 6A — Captura top-down da praia, com referência de coordenadas.
## Instancia res://scenes/main.tscn, esconde o HUD, põe uma câmara
## ortográfica a olhar de cima e desenha rótulos de coordenadas (Label3D)
## ao longo dos eixos. Só leitura — nada é alterado no ficheiro.
## Uso (Xvfb, opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/capturar_praia_topdown.gd \
##     -- <saida.png> [frames]
## A câmara cobre x/z de -18 a 18 (size 36) a 1280x720.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_praia_topdown.gd -- <saida.png> [frames]")
		quit(1)
		return
	var saida: String = args[0]
	var frames := 60
	if args.size() > 1:
		frames = int(args[1])
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(frames):
		await process_frame
	# Esconder o HUD para a leitura ficar limpa (só na instância).
	var canvas := inst.get_node_or_null("CanvasLayer") as CanvasLayer
	if canvas != null:
		canvas.visible = false
	# Câmara top-down: mesmo centro da ilha, a olhar para baixo.
	var cam := Camera3D.new()
	cam.name = "CamTopDown"
	cam.position = Vector3(0, 45, 0.01)
	cam.rotation = Vector3(-1.5707963, 0, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 40.0
	cam.far = 100.0
	cam.current = true
	inst.add_child(cam)
	# Rótulos de coordenadas ao longo dos eixos (y=1.5, por cima do chão).
	for v in [-15, -10, -5, 5, 10, 15]:
		_rotulo(inst, "x=" + str(v), Vector3(v, 1.6, 0))
		_rotulo(inst, "z=" + str(v), Vector3(0, 1.6, v))
	_rotulo(inst, "SPAWN (0,1,0)", Vector3(0, 2.2, 2.5))
	_rotulo(inst, "DESTROCOS (-9,2)", Vector3(-9, 2.6, 2))
	_rotulo(inst, "ABRIGO (3,-2)", Vector3(3, 4.4, -2))
	_rotulo(inst, "FOGUEIRA (6,2)", Vector3(6, 2.6, 2))
	_rotulo(inst, "NORTE (-z)", Vector3(0, 1.6, -19))
	_rotulo(inst, "SUL (+z) PRAIA", Vector3(0, 1.6, 19))
	_rotulo(inst, "LESTE (+x)", Vector3(19.5, 1.6, 0))
	_rotulo(inst, "OESTE (-x)", Vector3(-19.5, 1.6, 0))
	for i in range(10):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_praia_topdown: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()

func _rotulo(pai: Node, texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.position = pos
	l.font_size = 96
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1, 1, 1, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 1)
	pai.add_child(l)
