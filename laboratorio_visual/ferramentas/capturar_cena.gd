extends SceneTree
## Captura uma cena do laboratório (ou outra) para PNG.
## Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/capturar_cena.gd \
##     -- <cena.tscn> <saida.png> [frames] [cam_x,cam_y,cam_z] [cam_size]
## Sem os dois últimos argumentos usa a câmara da cena.
## Exemplo: ... -- res://laboratorio_visual/Main.tscn /tmp/lab.png 40

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: capturar_cena.gd -- <cena.tscn> <saida.png> [frames] [cam_x,cam_y,cam_z] [cam_size]")
		quit(1)
		return
	var cena_path: String = args[0]
	var saida: String = args[1]
	var frames := 40
	if args.size() > 2:
		frames = int(args[2])
	var packed := load(cena_path) as PackedScene
	if packed == null:
		push_error("não foi possível carregar " + cena_path)
		quit(1)
		return
	var inst := packed.instantiate()
	root.add_child(inst)
	# Câmara de aproximação opcional (mesma rotação isométrica -45°/45°).
	if args.size() > 4:
		var partes := (args[3] as String).split(",")
		var cam := Camera3D.new()
		cam.position = Vector3(float(partes[0]), float(partes[1]), float(partes[2]))
		cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = float(args[4])
		cam.current = true
		cam.far = 100.0
		inst.add_child(cam)
	for i in range(frames):
		await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_cena: ", cena_path, " -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()
