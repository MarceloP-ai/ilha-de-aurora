extends SceneTree
## Tarefa 6B — Captura da praia SEM as estruturas, na vista do jogo.
## Instancia res://scenes/main.tscn, acorda o Nino com um toque de
## movimento (a introdução só termina com input), esconde o HUD e
## fotografa com a câmara do jogo, com rótulos nos 3 sítios limpos.
## Só leitura — nada é alterado no ficheiro.
## Uso (Xvfb, opengl3):
##   godot --path . --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_praia_sem_estruturas.gd
##     -- <saida.png> [frames]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_praia_sem_estruturas.gd -- <saida.png> [frames]")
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
	for i in range(30):
		await physics_frame
	# Acordar o Nino (senão fica na introdução, deitado).
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while nino != null and bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
	print("capturar_praia_sem_estruturas: Nino acordado, em ", nino.position if nino != null else "?")
	# Esconder o HUD para a leitura ficar limpa (só na instância).
	var canvas := inst.get_node_or_null("CanvasLayer") as CanvasLayer
	if canvas != null:
		canvas.visible = false
	# Rótulos nos 3 sítios limpos + spawn (y acima do chão).
	_rotulo(inst, "SPAWN (0,1,0)", Vector3(0, 2.0, 3.2))
	_rotulo(inst, "ABRIGO REMOVIDO (3,-2)", Vector3(3, 3.6, -2))
	_rotulo(inst, "FOGUEIRA REMOVIDA (6,2)", Vector3(6, 2.8, 2))
	_rotulo(inst, "DESTROCOS REMOVIDOS (-9,2)", Vector3(-9, 3.2, 2))
	for i in range(10):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_praia_sem_estruturas: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()


func _rotulo(pai: Node, texto: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = texto
	l.position = pos
	l.font_size = 64
	l.pixel_size = 0.007
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1, 1, 1, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 1)
	pai.add_child(l)
