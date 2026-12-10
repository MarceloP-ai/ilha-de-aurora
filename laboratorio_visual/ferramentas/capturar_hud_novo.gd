extends SceneTree
## Captura o novo HUD com a secção de prioridades aberta e um
## cartão de prioridade ativo (Alta), para a captura mostrar o
## filtro a funcionar.
## Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_hud_novo.gd
##     -- <saida.png> [max_frames]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_hud_novo.gd -- <saida.png> [max_frames]")
		quit(1)
		return
	var saida: String = args[0]
	var max_frames := 600
	if args.size() > 1:
		max_frames = int(args[1])
	var packed := load("res://laboratorio_visual/ui/HudNovo.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(60):
		await process_frame
	# Estado da captura: filtro Alta ativo + primeira linha expandida.
	inst.clicar("prioridade_alta")
	await process_frame
	inst.clicar_linha(0)
	for i in range(30):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_hud_novo: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height(),
		" visiveis=", inst.itens_visiveis())
	quit()
