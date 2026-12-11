extends SceneTree
## Ilha Grande 60×60 — capturas top-down + vista isométrica do jogo.
## Instancia laboratorio_visual/ilha/IlhaGrande.tscn. Top-down: câmara
## ortográfica a olhar de cima (size 80 cobre x/z -40..40) com rótulos
## de coordenadas. Iso: acorda o Nino com input simulado (move_up) e
## captura com a câmara do laboratório, que segue o Nino como a do jogo.
## Só leitura — nada é alterado.
## Uso (Xvfb, opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/capturar_ilha_grande.gd \
##     -- <topdown.png> <iso.png> [frames]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: capturar_ilha_grande.gd -- <topdown.png> <iso.png> [frames]")
		quit(1)
		return
	var saida_top: String = args[0]
	var saida_iso: String = args[1]
	var frames := 60
	if args.size() > 2:
		frames = int(args[2])
	var packed := load("res://laboratorio_visual/ilha/IlhaGrande.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(frames):
		await process_frame
	for i in range(30):
		await physics_frame

	# --- Top-down ---
	var cam_top := Camera3D.new()
	cam_top.name = "CamTopDown"
	cam_top.position = Vector3(0, 60, 0.01)
	cam_top.rotation = Vector3(-1.5707963, 0, 0)
	cam_top.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam_top.size = 80.0
	cam_top.far = 150.0
	cam_top.current = true
	inst.add_child(cam_top)
	# Rótulos dos eixos só para o top-down: guardados para os apagar
	# antes da foto iso (senão ficam gigantes no enquadramento do jogo).
	var rotulos_eixos: Array = []
	for v in [-30, -20, -10, 10, 20, 30]:
		rotulos_eixos.append(_rotulo(inst, "x=" + str(v), Vector3(v, 1.6, 0)))
		rotulos_eixos.append(_rotulo(inst, "z=" + str(v), Vector3(0, 1.6, v)))
	rotulos_eixos.append(_rotulo(inst, "NORTE (-z)", Vector3(0, 1.6, -35)))
	rotulos_eixos.append(_rotulo(inst, "SUL (+z)", Vector3(0, 1.6, 35)))
	rotulos_eixos.append(_rotulo(inst, "LESTE (+x)", Vector3(35, 1.6, 0)))
	rotulos_eixos.append(_rotulo(inst, "OESTE (-x)", Vector3(-35, 1.6, 0)))
	for i in range(10):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida_top)
	print("capturar_ilha_grande topdown: -> ", saida_top, " err=", err, " ", img.get_width(), "x", img.get_height())
	cam_top.queue_free()
	for r in rotulos_eixos:
		(r as Node).queue_free()
	for i in range(5):
		await process_frame

	# --- Iso (câmara do laboratório, segue o Nino) ---
	var cam_iso := inst.get_node("Camera3D") as Camera3D
	cam_iso.current = true
	# Acordar o Nino: input simulado (o _intro_lying só acaba com
	# direção de movimento). ~1,5 s de acordar + estabilizar.
	Input.action_press("move_up")
	for i in range(150):
		await physics_frame
	Input.action_release("move_up")
	for i in range(30):
		await process_frame
	var img2 := root.get_texture().get_image()
	var err2 := img2.save_png(saida_iso)
	print("capturar_ilha_grande iso: -> ", saida_iso, " err=", err2, " ", img2.get_width(), "x", img2.get_height())
	quit()

func _rotulo(pai: Node, texto: String, pos: Vector3) -> Node:
	var l := Label3D.new()
	l.text = texto
	l.position = pos
	l.font_size = 64
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1, 1, 1, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 1)
	pai.add_child(l)
	return l
