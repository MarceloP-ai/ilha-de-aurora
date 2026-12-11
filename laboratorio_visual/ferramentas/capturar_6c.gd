extends SceneTree
## Capturas 6C — produção, dia nos destroços + noite junto a uma
## fogueira real. 1. Dia: câmara iso size 20 sobre os destroços
## (-22,5), com o Nino acordado ao lado; 2. Noite (23:00): câmara
## iso size 12 sobre uma fogueira real colocada em (10,10), com o
## Nino ao lado e o calor a 50 — a pílula do calor aparece no HUD.
## Imprime os draw calls de cada plano.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_6c.gd
##     -- <dia.png> <noite.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: capturar_6c.gd -- <dia.png> <noite.png>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var nino := inst.get_node("Nino") as CharacterBody3D
	await _acordar(nino)

	# --- 1. Dia: destroços, Nino ao lado.
	nino.position = Vector3(-22, 1.0, 5)
	for i in range(20):
		await process_frame
	var cam := _cam_iso(inst, Vector3(-22.0, 1.0, 5.0), 20.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("dia-destrocos")
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 2. Noite: fogueira real em (10,10), Nino ao lado, calor 50.
	var pos = inst.get_node("Posicionamento")
	pos.call("_build_solid", "fogueira", Vector2i(10, 10), 0)
	var dia = inst.get_node("CicloDiaNoite")
	dia.call("set_time_of_day", 23.0)
	var calor = inst.get_node("CalorNoite")
	nino.position = Vector3(10, 1.0, 11.5)
	for i in range(60):
		await process_frame
	# Pôr o calor a 40 SÓ agora: na VM cada quadro demora ~130 ms
	# e o calor enchia até 100 durante a espera (a pílula some
	# com calor >= 99,5) — com 40, a pílula do calor aparece.
	calor.call("debug_set_warmth", 40.0)
	for i in range(5):
		await process_frame
	cam = _cam_iso(inst, Vector3(10.0, 1.0, 10.0), 12.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("noite-fogueira")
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
	print("capturar_6c: Nino acordado apos ", espera, " quadros de espera")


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
	print("capturar_6c: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_6c: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
