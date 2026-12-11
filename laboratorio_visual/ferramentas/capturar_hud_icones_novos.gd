extends SceneTree
## Icones novos em codigo — Captura da HUD com os 25 PNGs novos em
## res://ui/icons/. Instancia res://scenes/main.tscn, acorda o Nino e
## fotografa com a HUD VISIVEL (capsula de recursos + arco de botoes),
## para confirmar que as texturas novas carregam e se leem no jogo.
## Uso (Xvfb, opengl3):
##   godot --path . --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_hud_icones_novos.gd
##     -- <saida.png> [frames]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: capturar_hud_icones_novos.gd -- <saida.png> [frames]")
		quit(1)
		return
	var saida: String = args[0]
	var frames := 60
	if args.size() > 1:
		frames = int(args[1])
	# Confirmar que as 25 texturas novas carregam antes de fotografar.
	var nomes := ["icone_agachar", "icone_calor", "icone_cancelar",
		"icone_coletar", "icone_config", "icone_confirmar", "icone_criar",
		"icone_dormir", "icone_facao", "icone_frio", "icone_lua",
		"icone_machado", "icone_mochila", "icone_pa", "icone_picareta",
		"icone_pular", "icone_recurso_folhas", "icone_recurso_madeira",
		"icone_recurso_minerio", "icone_recurso_pedra", "icone_recurso_sucata",
		"icone_rotacionar", "icone_sol_dia", "icone_sol_entardecer", "icone_tocha"]
	var falhadas: Array = []
	for n in nomes:
		var tex := load("res://ui/icons/" + n + ".png") as Texture2D
		if tex == null:
			falhadas.append(n)
		else:
			print("icone ok: ", n, " ", tex.get_width(), "x", tex.get_height())
	print("capturar_hud_icones_novos: texturas carregadas ", nomes.size() - falhadas.size(),
		"/", nomes.size(), " falhadas=", falhadas)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(frames):
		await process_frame
	for i in range(30):
		await physics_frame
	# Acordar o Nino (senao fica na introducao, deitado).
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while nino != null and bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
	print("capturar_hud_icones_novos: Nino acordado, em ", nino.position if nino != null else "?")
	for i in range(10):
		await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_hud_icones_novos: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	quit()
