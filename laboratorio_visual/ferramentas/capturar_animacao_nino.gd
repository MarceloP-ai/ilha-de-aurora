extends SceneTree
## Captura o Nino a meio do andar no protótipo de animação.
## Espera até o piloto automático chegar ao estado Andar com a
## perna a meio do balanço (|rotação| > 0,3 rad) e captura o
## viewport. Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_animacao_nino.gd
##     -- <saida.png> [cam_size] [max_frames]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_animacao_nino.gd -- <saida.png> [cam_size] [max_frames]")
		quit(1)
		return
	var saida: String = args[0]
	var cam_size := 5.0
	if args.size() > 1:
		cam_size = float(args[1])
	var max_frames := 1200
	if args.size() > 2:
		max_frames = int(args[2])
	var packed := load("res://laboratorio_visual/animacao/AnimacaoNino.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var cam := inst.get_node("Camera3D") as Camera3D
	cam.size = cam_size
	var pronto := false
	for i in range(max_frames):
		await process_frame
		if inst.get_estado_atual() == "Andar" and absf(inst.get_rotacao_perna_esquerda()) > 0.3:
			pronto = true
			break
	print("capturar_animacao_nino: pronto=", pronto, " estado=", inst.get_estado_atual(),
		" perna_esq=", snappedf(inst.get_rotacao_perna_esquerda(), 0.01))
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_animacao_nino: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()
