extends SceneTree
## Auditoria cama dentro da Cabana (2026-12-13, bug do S24:
## "a cama ainda não cabe no abrigo" — fantasma da Cabana vermelho
## sobre a cama). A cama (1,9 x 0,72) cabe no interior livre da
## Cabana (2,96 x 1,55) encostada aos fundos; o que impedia era a
## validação por pegadas sobrepostas + a grelha inteira. Agora:
## cama com alvo na pegada da Cabana encaixa aos fundos (local
## z=-0,46, corredor de 0,80 à frente) e Cabana sobre uma cama já
## colocada recolhe-a para dentro ao Confirmar.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_cama_cabana.gd
##     -- <fantasma> <dia> <noite>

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
	# Acordar da intro e dar recursos para construir.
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
	# Primeira célula onde a Cabana valida (Nino longe).
	_nino().position = Vector3(0, 1, 0)
	_nino().velocity = Vector3.ZERO
	for z in range(12, 22):
		for x in range(-10, 11):
			var cell := Vector2i(x, z)
			if bool(_place().call("_validate", cell, "abrigo", 0)):
				return cell
	return Vector2i.ZERO


func _posicionar(kind: String, cell: Vector2i, dist: float) -> bool:
	# Nino a sul do alvo, virado para sul (+Z): o fantasma cai
	# exatamente na célula pedida.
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


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_capturas = {"fantasma": args[0], "dia": args[1], "noite": args[2]}

	# ---------- Ordem A: cama primeiro, Cabana por cima ----------
	await _nova_cena()
	var cell := _celula_livre()
	print("CELULA ", cell)
	_ok(cell != Vector2i.ZERO, "célula livre encontrada")
	_ok(await _posicionar("cama", cell, 2.0), "fantasma da cama verde (ordem A)")
	await _confirmar()
	_ok(_cama_pos().distance_to(Vector3(cell.x, 1, cell.y)) < 0.01, "cama colocada na célula")
	_ok(await _posicionar("abrigo", cell, 2.5), "fantasma da Cabana VERDE sobre a cama (bug do S24)")
	await _capturar("fantasma")
	await _confirmar()
	var esperado := Vector3(float(cell.x), 1.0, float(cell.y) - 0.46)
	_ok(_cama_pos().distance_to(esperado) < 0.01, "cama recolhida para os fundos da Cabana " + str(_cama_pos()))
	_ok(int(_place().call("get_placed_count", "abrigo")) == 1, "Cabana construída")

	# Entrar a andar pela frente e chegar ao corredor.
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.6)
	_nino().velocity = Vector3.ZERO
	await _esperar(6)
	Input.action_press("move_up")
	await _esperar(55)
	Input.action_release("move_up")
	await _esperar(10)
	var dentro := _nino().position
	print("NINO_DENTRO ", dentro)
	_ok(absf(dentro.x - float(cell.x)) < 0.6 and dentro.z < float(cell.y) + 0.85 and dentro.z > float(cell.y) - 0.2, "Nino entra e fica no corredor à frente da cama")
	await _capturar("dia")

	# Noite: calor dentro + Dormir na cama dentro da Cabana.
	var ciclo := _main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 22.0)
	var calor := _main.get_node("CalorNoite")
	calor.call("debug_set_warmth", 50.0)
	await _esperar(30)
	_ok(float(calor.call("get_heat_rate")) > 0.0, "calor sobe dentro da Cabana")
	_ok(float(calor.call("get_warmth")) > 50.0, "calor recuperou dentro da Cabana")
	var missoes := _main.get_node("Missoes")
	_ok(bool(missoes.call("can_sleep")), "can_sleep junto à cama dentro da Cabana")
	var wake: Vector3 = _place().call("find_wake_spot", _cama_pos(), 0.0)
	_ok(absf(wake.x - float(cell.x)) < 0.6 and wake.z > float(cell.y) - 0.2 and wake.z < float(cell.y) + 0.85, "acordar no corredor dentro da Cabana " + str(wake))
	_ok(bool(missoes.call("_begin_sleep", 1.0)), "começar a dormir")
	await _esperar(80)
	_ok(bool(_nino().call("is_sleeping")) or bool(missoes.call("is_sleeping")), "Nino a dormir na cama dentro da Cabana")
	await _capturar("noite")

	# ---------- Ordem B: Cabana primeiro, cama dentro ----------
	await _nova_cena()
	cell = _celula_livre()
	_ok(await _posicionar("abrigo", cell, 2.5), "fantasma da Cabana verde (ordem B)")
	await _confirmar()
	# Nino a sul da Cabana virado para norte: alvo = centro dela.
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.0)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "começar a posicionar a cama")
	await _esperar(6)
	_ok(bool(_place().call("get_ghost_valid")), "fantasma da cama VERDE dentro da Cabana")
	var ghost_pos: Vector2 = _place().get("_ghost_pos")
	_ok(ghost_pos.distance_to(Vector2(float(cell.x), float(cell.y) - 0.46)) < 0.01, "fantasma encaixado aos fundos " + str(ghost_pos))
	await _confirmar()
	_ok(_cama_pos().distance_to(Vector3(float(cell.x), 1.0, float(cell.y) - 0.46)) < 0.01, "cama nasceu dentro da Cabana")

	# Save/load das construções: Cabana reconstruída, cama intacta.
	var dados: Dictionary = _place().call("get_save_data")
	_place().call("apply_save_data", dados)
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "abrigo")) == 1, "save/load repõe a Cabana")
	_ok(_cama_pos().distance_to(Vector3(float(cell.x), 1.0, float(cell.y) - 0.46)) < 0.01, "save/load mantém a cama dentro")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
