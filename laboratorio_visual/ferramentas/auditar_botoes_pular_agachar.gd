extends SceneTree
## Auditoria do TESTE dos ícones de Pular/Agachar com arte enviada
## pelo Marcelo (2026-12-12): face completa 68x68 em
## ui/botao_circular.gd (USE_BUTTON_ART), tamanho/posição/toque/
## ação intactos, pulo e agachar funcionam, sem sobreposição,
## capturas repouso/pular/agachar/noite e draw calls.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_botoes_pular_agachar.gd
##     -- <repouso> <pular> <agachar> <noite>

var _erros := 0
var _capturas: Dictionary = {}


func _verificar(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		push_error("FALHOU: " + nome)
		print("ERRO ", nome)


func _esperar_quadros(n: int) -> void:
	for i in range(n):
		await process_frame


func _capturar(nome: String) -> void:
	await _esperar_quadros(4)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_botoes_pular_agachar.gd -- <repouso> <pular> <agachar> <noite>")
		quit(1)
		return
	var nomes := ["repouso", "pular", "agachar", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	var pular := canvas.get_node("BotaoPular") as Button
	var agachar := canvas.get_node("BotaoAgachar") as Button
	_verificar(pular != null and pular.visible, "BotaoPular visivel")
	_verificar(agachar != null and agachar.visible, "BotaoAgachar visivel")
	_verificar(bool(pular.get("_arte_botao")), "arte de face completa no Pular")
	_verificar(bool(agachar.get("_arte_botao")), "arte de face completa no Agachar")
	for b in [pular, agachar]:
		print("BOTAO ", b.name, " rect=", b.get_global_rect())
		_verificar(b.get_global_rect().size == Vector2(68, 68),
			b.name + " 68x68 (alvo de toque intacto)")
		var ic := b.get_node("Icone") as TextureRect
		_verificar(ic.texture != null and ic.offset_left == 0.0
			and ic.offset_right == 0.0, b.name + " arte sem margens")
		var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
		_verificar(sb != null and sb.bg_color.a == 0.0
			and sb.border_width_left == 0,
			b.name + " StyleBox so sombra (sem anel duplo)")
	# Outros botões do arco mantêm ícone + StyleBox normais.
	var coletar := canvas.get_node_or_null("BotaoColetar") as Button
	if coletar != null:
		var sb_coletar := coletar.get_theme_stylebox("normal") as StyleBoxFlat
		_verificar(sb_coletar != null and sb_coletar.bg_color.a > 0.5,
			"Coletar mantem StyleBox normal")
		_verificar(not coletar.get_global_rect().intersects(pular.get_global_rect()),
			"sem sobreposicao Coletar/Pular")
		_verificar(not coletar.get_global_rect().intersects(agachar.get_global_rect()),
			"sem sobreposicao Coletar/Agachar")
	_verificar(not pular.get_global_rect().intersects(agachar.get_global_rect()),
		"sem sobreposicao Pular/Agachar")
	var joy := canvas.get_node_or_null("Joystick") as Control
	if joy != null:
		_verificar(not joy.get_global_rect().intersects(pular.get_global_rect()),
			"sem sobreposicao joystick/Pular")
		_verificar(not joy.get_global_rect().intersects(agachar.get_global_rect()),
			"sem sobreposicao joystick/Agachar")

	var draw_repouso := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS repouso dia=", draw_repouso)
	await _capturar("repouso")

	# ---- Pular: premir dispara a ação e o Nino salta ----
	# O Nino começa deitado (intro) e não salta deitado: acordar
	# primeiro, como faz o jogo ao primeiro toque.
	var nino := main.get_node("Nino") as CharacterBody3D
	nino.call("wake_up_slow")
	for i in range(600):
		if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
			break
		await process_frame
	_verificar(not bool(nino.get("_intro_lying")), "Nino acordado da intro")
	nino.global_position = Vector3(0, 1.05, 14)
	nino.velocity = Vector3.ZERO
	await _esperar_quadros(30)
	var y_chao := nino.global_position.y
	pular.button_down.emit()
	var ic_pular := pular.get_node("Icone") as TextureRect
	var y_max := y_chao
	var capturou := false
	for i in range(180):
		await physics_frame
		y_max = maxf(y_max, nino.global_position.y)
		if not capturou and nino.global_position.y > y_chao + 0.3:
			_verificar(ic_pular.modulate.r < 0.9, "Pular premido escurece a arte")
			await _capturar("pular")
			capturou = true
		if capturou and nino.is_on_floor():
			break
	if not capturou:
		await _capturar("pular")
	print("PULO y_chao=", y_chao, " y_max=", y_max)
	_verificar(y_max > y_chao + 0.3, "Nino salta ao premir Pular")
	pular.button_up.emit()
	await _esperar_quadros(40)
	_verificar(ic_pular.modulate == Color.WHITE, "Pular solto volta ao normal")
	_verificar(not Input.is_action_pressed("pular"), "acao pular nao fica presa")

	# ---- Agachar: segurar agacha, soltar levanta ----
	nino.global_position = Vector3(0, 1.05, 14)
	nino.velocity = Vector3.ZERO
	await _esperar_quadros(20)
	agachar.button_down.emit()
	await _esperar_quadros(20)
	_verificar(Input.is_action_pressed("agachar"), "acao agachar premida ao segurar")
	_verificar(bool(nino.get("_crouch_held")), "Nino agachado ao segurar Agachar")
	await _capturar("agachar")
	agachar.button_up.emit()
	await _esperar_quadros(20)
	_verificar(not Input.is_action_pressed("agachar"), "acao agachar solta")
	_verificar(not bool(nino.get("_crouch_held")), "Nino levanta ao soltar Agachar")

	# ---- estado desativado lê-se (esbatido) ----
	agachar.disabled = true
	agachar.call("_atualizar_estado_arte")
	var ic_ag := agachar.get_node("Icone") as TextureRect
	_verificar(ic_ag.modulate.a < 0.9, "Agachar desativado esbate a arte")
	agachar.disabled = false
	agachar.call("_atualizar_estado_arte")
	_verificar(ic_ag.modulate == Color.WHITE, "Agachar reativado volta ao normal")

	# ---- noite ----
	ciclo.call("set_time_of_day", 0.0)
	await _esperar_quadros(10)
	await _capturar("noite")

	print("auditar_botoes_pular_agachar: erros=", _erros,
		" draw_calls_repouso=", draw_repouso)
	quit(1 if _erros > 0 else 0)
