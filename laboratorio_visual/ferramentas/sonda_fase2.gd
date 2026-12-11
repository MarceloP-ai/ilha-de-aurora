extends SceneTree
## Sonda da Fase 2 (produção): instancia res://scenes/main.tscn
## (ilha 60x60 + setor integrado), liga o motor de rota
## (waypoints + limite leste do Nino) e termina.
## Corre HEADLESS: a física corre à velocidade real (sob Xvfb
## com llvmpipe a renderização atrasa a física e a rota não
## cabe no limite). A medição de draw calls é feita À PARTE,
## com sonda_etapa4.gd sob Xvfb (em --headless não há frames
## renderizados e os contadores ficam a 0):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path .
##     --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/sonda_etapa4.gd
##     -- res://scenes/main.tscn 60 30 -1 -1
## Uso da sonda: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_fase2.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("sonda_fase2: não foi possível carregar main.tscn")
		quit(1)
		return
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var motor_script := load("res://laboratorio_visual/ferramentas/motor_sonda_fase2.gd") as Script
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
		print("sonda_fase2: motor terminou com erro")
		quit(1)
		return
	if frames >= max_frames:
		print("sonda_fase2: TEMPO ESGOTADO (", frames, " frames)")
		quit(1)
		return
	for i in range(30):
		await process_frame
	print("sonda_fase2: MEDIÇÃO de draw calls feita à parte com sonda_etapa4.gd sob Xvfb (headless dá 0)")
	print("sonda_fase2: CONCLUÍDA em ", frames, " frames")
	quit(0)
