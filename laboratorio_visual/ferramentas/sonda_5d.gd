extends SceneTree
## Sonda da Tarefa 5D (laboratório): verifica o clamp do Nino
## REAL (não o corpo de prova) nas duas cenas:
## - main.tscn: island_limit 12,5 em todos os lados (o default
##   do @export em nino.gd) — o muro da água pára-o a ~11,68.
## - Exploracao.tscn: leste libertado a 35,0 (só nesta
##   instância); oeste/sul/norte mantêm 12,5; a borda norte
##   do setor é fechada pela GuardaNorte invisível.
## Corre HEADLESS (a física corre à velocidade real):
##   godot --path . --headless --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/sonda_5d.gd

var _falhas := 0


func _init() -> void:
	await _testar_main()
	await _testar_exploracao()
	if _falhas == 0:
		print("sonda_5d: TODOS OS TESTES OK")
		quit(0)
	else:
		print("sonda_5d: FALHAS = ", _falhas)
		quit(1)


func _carregar(caminho: String) -> Node:
	var packed := load(caminho) as PackedScene
	if packed == null:
		push_error("sonda_5d: não foi possível carregar " + caminho)
		return null
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	return inst


func _confere(nome: String, ok: bool, detalhe: String) -> void:
	if ok:
		print("sonda_5d: OK ", nome, " — ", detalhe)
	else:
		_falhas += 1
		print("sonda_5d: FALHA ", nome, " — ", detalhe)


func _andar(nino: CharacterBody3D, acao: String, segundos: float) -> Dictionary:
	Input.action_press(acao)
	var frames := int(segundos * 60.0)
	var max_x := nino.position.x
	var min_x := nino.position.x
	var max_z := nino.position.z
	var min_z := nino.position.z
	var min_y := nino.position.y
	for i in range(frames):
		await physics_frame
		max_x = maxf(max_x, nino.position.x)
		min_x = minf(min_x, nino.position.x)
		max_z = maxf(max_z, nino.position.z)
		min_z = minf(min_z, nino.position.z)
		min_y = minf(min_y, nino.position.y)
	Input.action_release(acao)
	for i in range(30):
		await physics_frame
	return {
		"pos": nino.position,
		"max_x": max_x, "min_x": min_x,
		"max_z": max_z, "min_z": min_z,
		"min_y": min_y, "chao": nino.is_on_floor(),
	}


func _teleportar(nino: CharacterBody3D, pos: Vector3) -> void:
	nino.position = pos
	nino.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame


func _testar_main() -> void:
	print("sonda_5d: === main.tscn (ilha principal) ===")
	var inst := await _carregar("res://scenes/main.tscn")
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	if nino == null:
		push_error("sonda_5d: Nino não encontrado na main")
		_falhas += 1
		return
	_confere("main island_limit=12,5 (default)",
		is_equal_approx(float(nino.get("island_limit")), 12.5),
		"island_limit=" + str(nino.get("island_limit")))
	_confere("main island_limit_east=-1 (usa island_limit)",
		is_equal_approx(float(nino.get("island_limit_east")), -1.0),
		"island_limit_east=" + str(nino.get("island_limit_east")))
	# Leste pela praia sul (z=5, via livre — a z=0 há um nó de
	# pedra em (10, 0) que pára o Nino a x=9,40).
	await _teleportar(nino, Vector3(8, 1.0, 5))
	var r := await _andar(nino, "move_right", 6.0)
	# Pára no muro da água da costa elíptica (célula de água
	# (10, 5), face oeste a x=10,0) — antes do clamp 12,5, como
	# antes da Tarefa 5D. O que se prova aqui: não passa 12,5.
	_confere("main leste pára no muro da água (≤12,5)",
		float(r["max_x"]) <= 12.55 and float(r["max_x"]) > 9.0,
		"max_x=%.2f pos=%s chão=%s" % [float(r["max_x"]), str(r["pos"]), str(r["chao"])])
	_confere("main leste não cai (y≈1,0, no chão)",
		bool(r["chao"]) and float(r["min_y"]) > 0.5,
		"min_y=%.2f" % float(r["min_y"]))
	inst.queue_free()
	for i in range(10):
		await process_frame


func _testar_exploracao() -> void:
	print("sonda_5d: === Exploracao.tscn ===")
	var inst := await _carregar("res://laboratorio_visual/ilha/Exploracao.tscn")
	var nino := inst.get_node_or_null("Ilha/Nino") as CharacterBody3D
	if nino == null:
		push_error("sonda_5d: Nino não encontrado na Exploracao")
		_falhas += 1
		return
	_confere("exploracao island_limit=12,5",
		is_equal_approx(float(nino.get("island_limit")), 12.5),
		"island_limit=" + str(nino.get("island_limit")))
	_confere("exploracao island_limit_east=35,0 (só nesta instância)",
		is_equal_approx(float(nino.get("island_limit_east")), 35.0),
		"island_limit_east=" + str(nino.get("island_limit_east")))
	# Leste, na costa sul do setor (via livre até x=35,5).
	await _teleportar(nino, Vector3(24, 1.0, 5.5))
	var r := await _andar(nino, "move_right", 8.0)
	_confere("exploracao leste pára a 35,0 (clamp)",
		absf(float(r["max_x"]) - 35.0) < 0.1,
		"max_x=%.2f pos=%s chão=%s" % [float(r["max_x"]), str(r["pos"]), str(r["chao"])])
	_confere("exploracao leste no chão (y≈1,0)",
		bool(r["chao"]) and float(r["min_y"]) > 0.5,
		"min_y=%.2f" % float(r["min_y"]))
	# Norte, no topo do planalto (guarda invisível a z=-8,5).
	await _teleportar(nino, Vector3(21, 2.0, -3.0))
	r = await _andar(nino, "move_up", 6.0)
	_confere("exploracao norte pára na guarda (z≈-8,18)",
		float(r["min_z"]) > -8.6 and float(r["min_z"]) < -7.8,
		"min_z=%.2f pos=%s chão=%s" % [float(r["min_z"]), str(r["pos"]), str(r["chao"])])
	_confere("exploracao norte no chão do planalto (y≈2,0)",
		bool(r["chao"]) and float(r["min_y"]) > 1.5,
		"min_y=%.2f" % float(r["min_y"]))
	# Oeste pela faixa z=-5 (via livre — a z=0 há um nó de
	# sucata em (-6, 0) que pára o Nino a x=-5,34).
	await _teleportar(nino, Vector3(0, 1.0, -5))
	r = await _andar(nino, "move_left", 6.0)
	# Pára na Pedra5 (-8, -5), adereço pré-existente rodado
	# -0,5 rad — antes do clamp -12,5, como antes da 5D.
	_confere("exploracao oeste pára na Pedra5 (≥-12,5)",
		float(r["min_x"]) >= -12.55 and float(r["min_x"]) < -6.0,
		"min_x=%.2f pos=%s chão=%s" % [float(r["min_x"]), str(r["pos"]), str(r["chao"])])
	# Sul pela faixa x=3 (via livre — a x=0 há um nó de folhas
	# em (0, 3) que pára o Nino a z=2,30).
	await _teleportar(nino, Vector3(3, 1.0, 0))
	r = await _andar(nino, "move_down", 6.0)
	# Pára no muro da água da costa sul (célula de água (3, 11),
	# face norte a z=11,0) — antes do clamp 12,5, como antes.
	_confere("exploracao sul pára no muro da água (≤12,5)",
		float(r["max_z"]) <= 12.55 and float(r["max_z"]) > 10.0,
		"max_z=%.2f pos=%s chão=%s" % [float(r["max_z"]), str(r["pos"]), str(r["chao"])])
