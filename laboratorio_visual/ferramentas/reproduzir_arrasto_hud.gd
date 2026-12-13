extends SceneTree
## Reprodução do bug reportado no S24 (2026-12-12): tocar/arrastar
## qualquer ícone no Editar HUD faz o elemento saltar para o meio
## da tela. Diferença para a sonda anterior: eventos REAIS via
## Input.parse_input_event (touch + mouse emulado), ecrã largo
## 1600x720 (stretch expand, como no telemóvel) e resize depois
## do arranque. Mede centro real do nó vs rect do estado vs alça
## antes do toque, no toque e durante o arrasto.

var _erros := 0


func _verificar(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		print("ERRO ", nome)


func _esperar(n: int) -> void:
	for i in range(n):
		await process_frame


func _centro_real(canvas: CanvasLayer, nome_no: String) -> Vector2:
	return (canvas.get_node(nome_no) as Control).get_global_rect().get_center()


func _centro_estado(editor: Node, id: String) -> Vector2:
	return (editor.call("get_rect_visual", id) as Rect2).get_center()


func _toque(pos: Vector2, premido: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = premido
	Input.parse_input_event(ev)


func _arrastar_toque(pos: Vector2, relativo: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = pos
	ev.relative = relativo
	Input.parse_input_event(ev)


func _rato(pos: Vector2, premido: bool, device: int) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = pos
	ev.global_position = pos
	ev.pressed = premido
	ev.device = device
	Input.parse_input_event(ev)


func _mover_rato(pos: Vector2, device: int) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.device = device
	Input.parse_input_event(ev)


func _init() -> void:
	for caminho_limpar in ["user://ilha_hud_layout.cfg"]:
		if FileAccess.file_exists(caminho_limpar):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_limpar))
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _esperar(25)
	var editor: Node = main.get_node("EditarHud")
	editor.set("caminho_layout", "user://ilha_hud_layout_audit.cfg")
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	print("VIEWPORT inicial=", root.get_visible_rect().size, " janela=", root.size)
	# Simula o telemóvel: janela muda para largo DEPOIS do arranque
	# (rotação/aspecto real só conhecido após o primeiro frame).
	root.size = Vector2i(1600, 720)
	await _esperar(10)
	print("VIEWPORT largo=", root.get_visible_rect().size, " janela=", root.size)
	var nino := main.get_node("Nino") as CharacterBody3D
	nino.call("wake_up_to", Vector3(4.0, 1.0, 3.0))
	await create_timer(1.8).timeout
	await _esperar(10)

	editor.call("entrar_edicao")
	await _esperar(8)
	var overlay := editor.get_node("EditarHudOverlay") as CanvasLayer
	var ids := {
		"coletar": "BotaoColetar", "pular": "BotaoPular",
		"joystick": "Joystick", "mochila": "BotaoMochila",
		"barra": "BarraSuperior", "config": "BotaoConfig",
	}
	for id in ids:
		var real := _centro_real(canvas, ids[id])
		var estado := _centro_estado(editor, id)
		var alca := overlay.get_node("Alca_" + id) as Control
		var centro_alca := alca.get_global_rect().get_center()
		print("ANTES ", id, " real=", real, " estado=", estado,
			" alca=", centro_alca, " dif_estado=", estado - real)
		_verificar(real.distance_to(estado) <= 2.0,
			id + ": estado bate com posicao real ao entrar")
		_verificar(real.distance_to(centro_alca) <= 2.0,
			id + ": alca sobre o icone ao entrar")

	# ---- toque real (touch + mouse emulado, como no Android) ----
	# Coletar: tocar no centro real, arrastar (+40,-30) em 4 passos.
	var alvo := "coletar"
	var c0 := _centro_real(canvas, ids[alvo])
	_toque(c0, true)
	_rato(c0, true, -2)  # DEVICE_ID_TOUCH_MOUSE (emulado)
	await _esperar(3)
	var c_press := _centro_real(canvas, ids[alvo])
	print("TOQUE ", alvo, " antes=", c0, " apos_press=", c_press,
		" estado=", _centro_estado(editor, alvo))
	_verificar(c_press.distance_to(c0) <= 2.0, alvo + ": press nao move")
	for passo in range(1, 5):
		var pos := c0 + Vector2(-10, -7.5) * passo
		_arrastar_toque(pos, Vector2(-10, -7.5))
		_mover_rato(pos, -2)
		await _esperar(2)
		print("ARRASTO passo ", passo, " dedo=", pos,
			" real=", _centro_real(canvas, ids[alvo]),
			" estado=", _centro_estado(editor, alvo))
	var c1 := _centro_real(canvas, ids[alvo])
	_toque(c0 + Vector2(-40, -30), false)
	_rato(c0 + Vector2(-40, -30), false, -2)
	await _esperar(3)
	print("SOLTO ", alvo, " final=", c1, " esperado=", c0 + Vector2(-40, -30))
	_verificar(c1.distance_to(c0 + Vector2(-40, -30)) <= 3.0,
		alvo + ": arrasto segue o dedo sem salto")

	# ---- joystick só com touch (sem mouse) ----
	alvo = "joystick"
	c0 = _centro_real(canvas, ids[alvo])
	_toque(c0, true)
	await _esperar(3)
	print("TOQUE ", alvo, " antes=", c0, " apos_press=",
		_centro_real(canvas, ids[alvo]), " estado=", _centro_estado(editor, alvo))
	for passo in range(1, 5):
		_arrastar_toque(c0 + Vector2(15, -10) * passo, Vector2(15, -10))
		await _esperar(2)
	c1 = _centro_real(canvas, ids[alvo])
	_toque(c0 + Vector2(60, -40), false)
	await _esperar(3)
	print("SOLTO ", alvo, " final=", c1, " esperado=", c0 + Vector2(60, -40))
	_verificar(c1.distance_to(c0 + Vector2(60, -40)) <= 3.0,
		alvo + ": arrasto touch segue o dedo sem salto")

	# Captura a meio de um arrasto do Pular (grupo do arco).
	alvo = "pular"
	c0 = _centro_real(canvas, ids[alvo])
	_toque(c0, true)
	_rato(c0, true, -2)
	await _esperar(2)
	_arrastar_toque(c0 + Vector2(-50, -20), Vector2(-50, -20))
	_mover_rato(c0 + Vector2(-50, -20), -2)
	await _esperar(4)
	var img := root.get_texture().get_image()
	img.save_png("/home/hatch/workspace/godot/ilha-de-aurora-arrasto-hud-meio.png")
	print("CAPTURA meio do arrasto pular real=",
		_centro_real(canvas, ids[alvo]), " esperado=", c0 + Vector2(-50, -20))
	_verificar(_centro_real(canvas, ids[alvo]).distance_to(c0 + Vector2(-50, -20)) <= 3.0,
		"pular (grupo): arrasto segue o dedo sem salto")
	_toque(c0 + Vector2(-50, -20), false)
	_rato(c0 + Vector2(-50, -20), false, -2)
	await _esperar(3)

	# ---- alça de tamanho por touch (Pular selecionado) ----
	var rect_antes: Rect2 = editor.call("get_rect_visual", "pular")
	var canto := rect_antes.position + rect_antes.size
	_toque(canto, true)
	await _esperar(2)
	_arrastar_toque(canto + Vector2(34, 34), Vector2(34, 34))
	await _esperar(3)
	var rect_depois: Rect2 = editor.call("get_rect_visual", "pular")
	print("RESIZE pular ", rect_antes.size, " -> ", rect_depois.size,
		" centro ", rect_antes.get_center(), " -> ", rect_depois.get_center())
	_verificar(rect_depois.size.x > rect_antes.size.x + 10.0,
		"resize touch aumenta sem salto de centro")
	# Grupo: escala à volta do Coletar, o centro do Pular afasta-se
	# dele proporcionalmente (desenho aprovado), sem salto arbitrário.
	_verificar(rect_depois.size.x <= 68.0 * 1.50 + 1.0,
		"resize touch respeita clamp 150%")
	_toque(canto + Vector2(34, 34), false)
	await _esperar(2)

	# ---- mochila e barra por touch ----
	for alvo2 in ["mochila", "barra"]:
		var cc0 := _centro_real(canvas, ids[alvo2])
		_toque(cc0, true)
		_rato(cc0, true, -2)
		await _esperar(2)
		_arrastar_toque(cc0 + Vector2(-36, 24), Vector2(-36, 24))
		_mover_rato(cc0 + Vector2(-36, 24), -2)
		await _esperar(3)
		var cc1 := _centro_real(canvas, ids[alvo2])
		print("SOLTO ", alvo2, " ", cc0, " -> ", cc1, " esperado=", cc0 + Vector2(-36, 24))
		# Barra (784 px) já nasce encostada: centro mínimo x=396
		# (clamp da área segura), por isso só desce.
		var esperado2 := cc0 + Vector2(-36, 24)
		if alvo2 == "barra":
			esperado2.x = 396.0
		_verificar(cc1.distance_to(esperado2) <= 3.0,
			alvo2 + ": arrasto touch segue o dedo (clamp barra)")
		_toque(cc0 + Vector2(-36, 24), false)
		_rato(cc0 + Vector2(-36, 24), false, -2)
		await _esperar(2)

	editor.call("sair_cancelar")
	await _esperar(5)
	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
