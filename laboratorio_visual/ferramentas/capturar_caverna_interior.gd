extends SceneTree
## Captura em perspetiva do interior da caverna (Etapa 4).
## A câmara ortográfica isométrica do capturar_cena.gd não serve
## dentro da caverna (o teto taparia a vista): aqui a câmara é de
## perspetiva, dentro da sala, a olhar para norte (para a recompensa).
## Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/capturar_caverna_interior.gd \
##     -- <saida.png> [frames] [cam_x,cam_y,cam_z] [pitch] [fov]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_caverna_interior.gd -- <saida.png> [frames] [cam_x,cam_y,cam_z] [pitch] [fov]")
		quit(1)
		return
	var saida: String = args[0]
	var frames := 60
	if args.size() > 1:
		frames = int(args[1])
	var cam_pos := Vector3(3.0, 2.1, -3.0)
	if args.size() > 2:
		var partes := (args[2] as String).split(",")
		cam_pos = Vector3(float(partes[0]), float(partes[1]), float(partes[2]))
	var pitch := -0.10
	if args.size() > 3:
		pitch = float(args[3])
	var fov := 55.0
	if args.size() > 4:
		fov = float(args[4])
	var packed := load("res://laboratorio_visual/ilha/Caverna.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var cam := Camera3D.new()
	cam.position = cam_pos
	cam.rotation = Vector3(pitch, 0.0, 0.0)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = fov
	cam.near = 0.05
	cam.far = 100.0
	cam.current = true
	inst.add_child(cam)
	for i in range(frames):
		await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_caverna_interior: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()
