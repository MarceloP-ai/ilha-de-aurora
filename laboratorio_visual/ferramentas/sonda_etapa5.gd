extends SceneTree
## Sonda da Etapa 5 (laboratório): instancia Exploracao.tscn,
## liga o motor de rota (waypoints + clamp do Nino) e termina.
## Corre HEADLESS: a física corre à velocidade real (sob Xvfb
## com llvmpipe a renderização atrasa a física e a rota de 37
## waypoints não cabe em 280 s). A medição de draw calls é
## feita À PARTE, com sonda_etapa4.gd sob Xvfb (em --headless
## não há frames renderizados e os contadores ficam a 0):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path .
##     --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/sonda_etapa4.gd
##     -- res://laboratorio_visual/ilha/Exploracao.tscn 60 30 -1 -1 31,30,17 30
## Uso da sonda: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_etapa5.gd

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	if packed == null:
		push_error("sonda_etapa5: não foi possível carregar Exploracao.tscn")
		quit(1)
		return
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var motor_script := load("res://laboratorio_visual/ferramentas/motor_sonda_etapa5.gd") as Script
	var motor := Node.new()
	motor.set_script(motor_script)
	motor.name = "MotorSonda"
	inst.add_child(motor)
	var frames := 0
	var max_frames := 60 * 270
	while not motor.get("medicao_pronta") and not motor.get("concluido") and frames < max_frames:
		await physics_frame
		frames += 1
	if motor.get("concluido"):
		print("sonda_etapa5: motor terminou com erro")
		quit(1)
		return
	if frames >= max_frames:
		print("sonda_etapa5: TEMPO ESGOTADO (", frames, " frames)")
		quit(1)
		return
	# A câmara de vista geral foi ligada pelo motor; em headless
	# não há medição de draw calls (ver cabeçalho) — só se
	# espera a estabilização e termina.
	for i in range(30):
		await process_frame
	print("sonda_etapa5: MEDIÇÃO de draw calls feita à parte com sonda_etapa4.gd sob Xvfb (headless dá 0)")
	print("sonda_etapa5: CONCLUÍDA em ", frames, " frames")
	quit(0)
