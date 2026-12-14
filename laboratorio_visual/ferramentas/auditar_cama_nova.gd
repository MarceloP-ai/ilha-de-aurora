extends SceneTree
## Auditoria da nova cama de folhas (2026-12-13, folha de
## referência do Marcelo: estrutura de varas amarradas, esteira
## creme, folha-cobertor de palmeira, travesseiro enrolado).
## Verifica: pegada 2,7 x 1,0 (tamanho do Nino, ~2,5 m) e topo
## da esteira a 0,22 (AABB), Nino deitado dentro da pegada,
## malha fundida (1 superfície = 1 draw call), fantasma verde e
## vermelho com a mesma geometria, cama/Cabana nas duas ordens,
## dormir/acordar dentro da Cabana, save/load da cama.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_cama_nova.gd
##     -- <dia> <fantasma> <cabana> <dormir> <noite>

var _main: Node3D
var _erros := 0
var _capturas: Dictionary = {}


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _esperar(n: int) -> void:
	for i in range(n):
		await physics_frame
	for i in range(3):
		await process_frame


func _capturar(nome: String) -> void:
	await _esperar(20)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _place() -> Node:
	return _main.get_node("Posicionamento")


func _nova_cena() -> void:
	if _main != null:
		root.remove_child(_main)
		_main.queue_free()
		await _esperar(10)
	var cena := load("res://scenes/main.tscn") as PackedScene
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	await _esperar(30)
	Input.action_press("move_right")
	await _esperar(20)
	Input.action_release("move_right")
	var espera := 0
	while bool(_nino().call("is_busy")) and espera < 300:
		await physics_frame
		espera += 1
	var inv: Dictionary = _rec().get("_inventory")
	inv["madeira"] = 50
	inv["folhas"] = 50
	inv["pedra"] = 50


func _celula_livre() -> Vector2i:
	# Célula válida e aberta (longe de nós de recursos), para as
	# capturas lerem a cama/Cabana sem palmeiras nem rochas à frente.
	_nino().position = Vector3(0, 1, 0)
	_nino().velocity = Vector3.ZERO
	var melhor := Vector2i.ZERO
	var melhor_folga := -1.0
	for z in range(10, 24):
		for x in range(-14, 15):
			var cell := Vector2i(x, z)
			if not bool(_place().call("_validate", cell, "abrigo", 0)):
				continue
			var folga := 99.0
			for n in _rec().call("get_nodes"):
				if bool(n["active"]):
					var np: Vector3 = n["pos"]
					folga = minf(folga, Vector2(float(x), float(z)).distance_to(Vector2(np.x, np.z)))
			if folga > melhor_folga:
				melhor_folga = folga
				melhor = cell
	print("CELULA ", melhor, " folga ", melhor_folga)
	return melhor


func _posicionar(kind: String, cell: Vector2i, dist: float) -> bool:
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) - dist)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(6)
	if not bool(_place().call("start_build", kind)):
		return false
	await _esperar(6)
	return bool(_place().call("get_ghost_valid"))


func _confirmar() -> void:
	_ok(bool(_place().call("confirm_placement")), "confirmar posicionamento")
	await _esperar(90)


func _cama_pos() -> Vector3:
	var posicoes: Array = _rec().call("get_bed_positions")
	return posicoes[0] if posicoes.size() > 0 else Vector3.INF


func _visual_cama() -> MeshInstance3D:
	var corpo: Node3D = _rec().call("get_bed_body_at", _cama_pos())
	if corpo == null:
		return null
	return corpo.get_node_or_null("CamaFolhasVisual") as MeshInstance3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_capturas = {"dia": args[0], "fantasma": args[1],
		"cabana": args[2], "dormir": args[3], "noite": args[4]}

	# ---------- Fantasma vermelho (alvo na água) ----------
	await _nova_cena()
	var cell := _celula_livre()
	_ok(cell != Vector2i.ZERO, "célula livre encontrada")
	_nino().position = Vector3(0, 1.0, 25.0)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "começar a posicionar a cama")
	await _esperar(6)
	_ok(not bool(_place().call("get_ghost_valid")),
		"fantasma da cama VERMELHO sobre a água")
	var fantasma := _main.get_node_or_null("Fantasma")
	_ok(fantasma != null and fantasma.get_node_or_null("CamaFolhasVisual") != null,
		"fantasma usa a geometria nova")
	_place().call("cancel_placement")
	await _esperar(6)

	# ---------- Ordem A: cama primeiro, Cabana por cima ----------
	_ok(await _posicionar("cama", cell, 2.0), "fantasma da cama VERDE (ordem A)")
	await _capturar("fantasma")
	await _confirmar()
	_ok(_cama_pos().distance_to(Vector3(cell.x, 1, cell.y)) < 0.01,
		"cama colocada na célula")
	var visual := _visual_cama()
	_ok(visual != null, "visual novo presente na cama sólida")
	if visual != null:
		var aabb := visual.get_aabb()
		print("AABB_CAMA ", aabb)
		_ok(aabb.size.x >= 2.55 and aabb.size.x <= 2.72
			and aabb.size.z >= 0.95 and aabb.size.z <= 1.02,
			"pegada 2,7 x 1,0 (maior que o Nino) " + str(aabb.size))
		_ok(aabb.position.y >= -0.01 and aabb.size.y <= 0.55,
			"altura contida (postes) " + str(aabb.size.y))
		_ok(visual.mesh.get_surface_count() == 1,
			"malha fundida: 1 superfície (1 draw call)")
	# Nino ao lado da cama para a captura de dia.
	_nino().position = Vector3(float(cell.x) - 2.2, 1.0, float(cell.y) + 1.8)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = -2.2
	await _esperar(10)
	await _capturar("dia")
	print("DRAW_CALLS_DIA ", Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

	_ok(await _posicionar("abrigo", cell, 2.8),
		"fantasma da Cabana VERDE sobre a cama nova")
	await _confirmar()
	var esperado := Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)
	_ok(_cama_pos().distance_to(esperado) < 0.01,
		"cama recolhida para os fundos da Cabana " + str(_cama_pos()))

	# Entrar, dormir dentro e acordar no corredor.
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.6)
	_nino().velocity = Vector3.ZERO
	await _esperar(6)
	Input.action_press("move_up")
	await _esperar(55)
	Input.action_release("move_up")
	await _esperar(10)
	var dentro := _nino().position
	_ok(absf(dentro.x - float(cell.x)) < 0.6
		and dentro.z < float(cell.y) + 1.44
		and dentro.z > float(cell.y) - 0.35,
		"Nino entra e fica no corredor à frente da cama")
	await _capturar("cabana")
	var ciclo := _main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 22.0)
	await _esperar(10)
	await _capturar("noite")
	var missoes := _main.get_node("Missoes")
	_ok(bool(missoes.call("can_sleep")), "can_sleep junto à cama nova")
	var wake: Vector3 = _place().call("find_wake_spot", _cama_pos(), 0.0)
	_ok(absf(wake.x - float(cell.x)) < 0.6
		and wake.z > float(cell.y) - 0.35
		and wake.z < float(cell.y) + 1.44,
		"acordar no corredor dentro da Cabana " + str(wake))
	_ok(bool(missoes.call("_begin_sleep", 1.0)), "começar a dormir")
	await _esperar(80)
	_ok(bool(_nino().call("is_sleeping")) or bool(missoes.call("is_sleeping")),
		"Nino a dormir na cama nova dentro da Cabana")
	var espera_deitar := 0
	while float(_nino().get("_lie_amount")) < 0.98 and espera_deitar < 300:
		await physics_frame
		espera_deitar += 1
	var pos_dormir := _nino().position
	print("NINO_DORMIR ", pos_dormir, " cama ", _cama_pos())
	_ok(absf(pos_dormir.y - 1.23) < 0.05,
		"corpo à altura de descanso sobre a esteira (SLEEP_Y)")
	var caixa_nino := AABB()
	var primeiro := true
	for no in _nino().find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.visible and mi.mesh != null and mi.name != "SombraContato":
			var caixa: AABB = mi.global_transform * mi.get_aabb()
			caixa_nino = caixa if primeiro else caixa_nino.merge(caixa)
			primeiro = false
	for no in _nino().find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := no as MultiMeshInstance3D
		if mmi.visible:
			var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
			caixa_nino = caixa_mm if primeiro else caixa_nino.merge(caixa_mm)
			primeiro = false
	print("AABB_NINO_DEITADO ", caixa_nino, " cama ", _cama_pos())
	# Comprimento: cabeça e pés dentro dos 2,7 m da cama. (A
	# largura do AABB inclui os braços ao lado do corpo, que
	# podem passar da esteira — não é o critério do tamanho.)
	_ok(caixa_nino.position.x >= _cama_pos().x - 1.40
		and caixa_nino.end.x <= _cama_pos().x + 1.40,
		"Nino deitado cabe no comprimento da cama (cabeça e pés dentro)")
	await _capturar("dormir")

	# ---------- Ordem B: Cabana primeiro, cama dentro ----------
	await _nova_cena()
	cell = _celula_livre()
	_ok(await _posicionar("abrigo", cell, 2.8), "fantasma da Cabana verde (ordem B)")
	await _confirmar()
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.0)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "começar a posicionar a cama")
	await _esperar(6)
	_ok(bool(_place().call("get_ghost_valid")),
		"fantasma da cama nova VERDE dentro da Cabana")
	await _confirmar()
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)) < 0.01,
		"cama nova nasceu dentro da Cabana")
	_ok(_visual_cama() != null, "visual novo dentro da Cabana")

	# Save/load: cama reconstruída com o visual novo.
	var dados_rec: Dictionary = _rec().call("get_save_data")
	_rec().call("apply_save_data", dados_rec)
	await _esperar(20)
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)) < 0.01,
		"save/load mantém a cama")
	_ok(_visual_cama() != null, "save/load repõe o visual novo")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
