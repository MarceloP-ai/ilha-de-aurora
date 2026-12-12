extends SceneTree
## Auditoria do novo HUD em PRODUÇÃO (main.tscn real): barra
## superior única com as pílulas existentes, faixa de detalhe ao
## toque, secção POR PRIORIDADE gerada dos sistemas reais
## (cartões/filtros/recolher/linha expande+toast), alvos de
## toque, sobreposições, Rotacionar só a posicionar, prompt do
## livro, Mochila e caderno por cima da barra, calor à noite na
## barra e draw calls no enquadramento do spawn de dia.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_hud_novo.gd
##     -- <dia> <noite> <posicionar> <livro> <mochila> <caderno>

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


func _sem_sobreposicao(a: Rect2, b: Rect2, nome: String) -> void:
	_verificar(not a.intersects(b), "sem sobreposicao: " + nome)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 6:
		push_error("uso: auditar_hud_novo.gd -- <dia> <noite> <posicionar> <livro> <mochila> <caderno>")
		quit(1)
		return
	var nomes := ["dia", "noite", "posicionar", "livro", "mochila", "caderno"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var hud: Node = main.get_node_or_null("HudNovo")
	_verificar(hud != null, "HudNovo em producao")
	if hud == null:
		quit(1)
		return
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	# ---- barra superior única ----
	var barra := canvas.get_node_or_null("BarraSuperior") as Control
	_verificar(barra != null and barra.visible, "barra superior visivel")
	_verificar(barra.get_global_rect() == Rect2(12, 12, 1256, 76), "barra 12,12 1256x76: " + str(barra.get_global_rect()))
	var fila := barra.get_node("FilaBarra") as HBoxContainer
	var ordem: Array[String] = []
	for c in fila.get_children():
		ordem.append(String(c.name))
	_verificar(ordem == ["RetratoNino", "RecursosHUD", "MissoesHUD", "Relogio", "LugarCalorHUD", "LugarMonitorFPS"], "ordem da barra: " + str(ordem))
	var rects_barra: Array[Rect2] = []
	for c in fila.get_children():
		var r := (c as Control).get_global_rect()
		rects_barra.append(r)
		_verificar(barra.get_global_rect().encloses(r), "pilula dentro da barra: " + String(c.name))
	for i in range(rects_barra.size()):
		for j in range(i + 1, rects_barra.size()):
			_sem_sobreposicao(rects_barra[i], rects_barra[j], "barra %d/%d" % [i, j])
	var titulo := canvas.get_node_or_null("Titulo") as Control
	_verificar(titulo != null and not titulo.visible, "titulo flutuante escondido")
	var draw_dia := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS dia spawn=", draw_dia)
	await _capturar("dia")

	# ---- faixa de detalhe ----
	var detalhe := canvas.get_node("FaixaDetalhe") as Control
	var capsula := fila.get_node("RecursosHUD") as Control
	var clique := InputEventMouseButton.new()
	clique.pressed = true
	clique.button_index = MOUSE_BUTTON_LEFT
	capsula.emit_signal("gui_input", clique)
	await _esperar_quadros(3)
	_verificar(detalhe.visible, "detalhe abre ao tocar na capsula")
	_sem_sobreposicao(detalhe.get_global_rect(), (canvas.get_node("BotaoConfig") as Control).get_global_rect(), "detalhe/config")
	_sem_sobreposicao(detalhe.get_global_rect(), (canvas.get_node("BotaoMochila") as Control).get_global_rect(), "detalhe/mochila")
	capsula.emit_signal("gui_input", clique)
	await _esperar_quadros(3)
	_verificar(not detalhe.visible, "detalhe fecha ao tocar outra vez")

	# ---- painel de prioridades ----
	var painel := canvas.get_node("PainelPrioridade") as Control
	_verificar(painel.get_global_rect() == Rect2(12, 144, 424, 296), "painel 12,144 424x296: " + str(painel.get_global_rect()))
	_sem_sobreposicao(painel.get_global_rect(), barra.get_global_rect(), "prioridade/barra")
	_sem_sobreposicao(painel.get_global_rect(), (canvas.get_node("Joystick") as Control).get_global_rect(), "prioridade/joystick")
	var resumo: Dictionary = hud.call("get_resumo")
	_verificar(int(resumo["itens_total"]) >= 6, "itens gerados dos sistemas: " + str(resumo["itens_total"]))
	_verificar((resumo["titulos"] as Array).any(func(t: String) -> bool: return t.begins_with("Objetivo:")), "item do objetivo presente")
	_verificar((resumo["titulos"] as Array).any(func(t: String) -> bool: return t.contains("Livro da Luz")), "item do livro presente")
	# Cartão Alta filtra; tocar outra vez limpa.
	var cartao_alta := painel.find_child("PrioridadeAlta", true, false) as Button
	_verificar(cartao_alta != null and cartao_alta.custom_minimum_size == Vector2(124, 48), "cartao Alta 124x48")
	cartao_alta.emit_signal("pressed")
	await _esperar_quadros(3)
	var vis_alta := int((hud.call("get_resumo") as Dictionary)["itens_visiveis"])
	_verificar(vis_alta >= 1 and vis_alta < int(resumo["itens_total"]), "filtro Alta mostra subset: " + str(vis_alta))
	cartao_alta.emit_signal("pressed")
	await _esperar_quadros(3)
	_verificar(int((hud.call("get_resumo") as Dictionary)["itens_visiveis"]) == int(resumo["itens_total"]), "filtro Alta limpa")
	# Categoria Sistema.
	var filtro_sistema := painel.find_child("FiltroSistema", true, false) as Button
	_verificar(filtro_sistema != null and filtro_sistema.custom_minimum_size == Vector2(90, 36), "filtro Sistema 90x36")
	filtro_sistema.emit_signal("pressed")
	await _esperar_quadros(3)
	_verificar(int((hud.call("get_resumo") as Dictionary)["itens_visiveis"]) >= 1, "filtro Sistema mostra itens")
	(painel.find_child("FiltroTodas", true, false) as Button).emit_signal("pressed")
	await _esperar_quadros(3)
	# Linha expande detalhe + toast.
	var lista := painel.find_child("RolagemPrioridade", true, false).get_child(0) as VBoxContainer
	var primeira_caixa := lista.get_child(0) as VBoxContainer
	var linha := primeira_caixa.get_child(0) as Button
	_verificar(linha.custom_minimum_size.y >= 44.0, "linha alvo >= 44px")
	linha.emit_signal("pressed")
	await _esperar_quadros(3)
	_verificar((primeira_caixa.get_child(1) as Control).visible, "linha expande detalhe")
	var toast := canvas.get_node("MensagemFundo") as Control
	_verificar(toast.modulate.a > 0.9, "toast visivel apos tocar na linha")
	_sem_sobreposicao(toast.get_global_rect(), (canvas.get_node("BotaoCriar") as Control).get_global_rect(), "toast/criar")
	# Recolher/expandir.
	var cab := painel.find_child("CabecalhoPrioridade", true, false) as Button
	cab.emit_signal("pressed")
	await _esperar_quadros(3)
	_verificar(bool((hud.call("get_resumo") as Dictionary)["recolhido"]), "painel recolhe")
	_verificar(painel.get_global_rect().size.y < 100.0, "painel recolhido baixo: " + str(painel.get_global_rect()))
	cab.emit_signal("pressed")
	await _esperar_quadros(3)
	_verificar(not bool((hud.call("get_resumo") as Dictionary)["recolhido"]), "painel expande")

	# ---- alvos de toque do arco e cantos ----
	for par in [["BotaoColetar", 96.0], ["BotaoCriar", 68.0], ["BotaoPular", 68.0], ["BotaoAgachar", 68.0], ["BotaoConfig", 68.0], ["BotaoMochila", 68.0]]:
		var b := canvas.get_node_or_null(String(par[0])) as Control
		_verificar(b != null and b.custom_minimum_size.x >= float(par[1]), "alvo " + String(par[0]) + " >= " + str(par[1]))
	var rot := canvas.get_node("BotaoRotacionar") as Control
	_verificar(not rot.visible, "rotacionar escondido fora de posicionar")

	# ---- posicionar: Rotacionar aparece, dica sem sobreposicao ----
	var recursos: Node = main.get_node("Recursos")
	recursos.call("debug_set_inventory", {"madeira": 20, "folhas": 10, "pedra": 10, "sucata": 5, "minerio": 2})
	# Nino acorda deitado na intro; start_build recusa ocupado.
	var nino_intro := main.get_node("Nino") as CharacterBody3D
	nino_intro.call("wake_up_to", nino_intro.position)
	await create_timer(1.8).timeout
	await _esperar_quadros(6)
	var pos: Node = main.get_node("Posicionamento")
	_verificar(bool(pos.call("start_build", "fogueira")), "start_build fogueira")
	await _esperar_quadros(6)
	_verificar(rot.visible, "rotacionar visivel a posicionar")
	var dica := canvas.get_node("DicaPosicionar") as Control
	_verificar(dica.visible, "dica de posicionar visivel")
	_sem_sobreposicao(dica.get_global_rect(), painel.get_global_rect(), "dica/prioridade")
	_sem_sobreposicao(dica.get_global_rect(), (canvas.get_node("BotaoConfig") as Control).get_global_rect(), "dica/config")
	_sem_sobreposicao(dica.get_global_rect(), barra.get_global_rect(), "dica/barra")
	await _capturar("posicionar")
	pos.call("cancel_placement")
	await _esperar_quadros(4)
	_verificar(not rot.visible, "rotacionar esconde ao cancelar")

	# ---- noite: calor na barra ----
	ciclo.call("set_time_of_day", 23.0)
	var calor_no: Node = main.get_node("CalorNoite")
	calor_no.call("debug_set_warmth", 50.0)
	await _esperar_quadros(10)
	var calor_pilula := fila.get_node("LugarCalorHUD/CalorHUD") as Control
	_verificar(calor_pilula.visible, "calor visivel na barra a noite")
	_verificar(barra.get_global_rect().encloses(calor_pilula.get_global_rect()), "calor dentro da barra")
	resumo = hud.call("get_resumo")
	await create_timer(1.2).timeout
	resumo = hud.call("get_resumo")
	_verificar((resumo["titulos"] as Array).any(func(t: String) -> bool: return t.contains("Calor")), "item de calor na lista a noite")
	await _capturar("noite")
	ciclo.call("set_time_of_day", 10.0)
	calor_no.call("debug_set_warmth", 100.0)
	await _esperar_quadros(6)

	# ---- prompt do livro no altar ----
	var nino := nino_intro
	nino.position = Vector3(49.0, 1.0, 4.6)
	nino.rotation = Vector3(0.0, PI, 0.0)
	nino.velocity = Vector3.ZERO
	nino.call("wake_up_to", Vector3(49.0, 1.0, 4.6))
	await create_timer(1.8).timeout
	await _esperar_quadros(8)
	var prompt := canvas.get_node("PromptLivroTemplo") as Control
	_verificar(prompt.visible, "prompt do livro visivel no altar")
	_sem_sobreposicao(prompt.get_global_rect(), painel.get_global_rect(), "prompt/prioridade")
	_sem_sobreposicao(prompt.get_global_rect(), toast.get_global_rect(), "prompt/toast")
	await _capturar("livro")
	nino.position = Vector3(0.0, 1.0, 0.0)
	nino.velocity = Vector3.ZERO
	await _esperar_quadros(8)

	# ---- Mochila e caderno por cima da barra ----
	var inventario: Node = main.get_node("Inventario")
	inventario.call("open_inventory")
	await _esperar_quadros(10)
	_verificar(bool(inventario.call("is_open")), "mochila abre")
	await _capturar("mochila")
	inventario.call("close_inventory")
	await _esperar_quadros(6)
	# Caderno só abre junto à fogueira ou aos destroços (6C).
	nino.position = Vector3(-20.0, 1.0, 5.0)
	nino.velocity = Vector3.ZERO
	await _esperar_quadros(8)
	recursos.call("open_crafting")
	await _esperar_quadros(10)
	_verificar(bool(recursos.call("is_crafting_open")), "caderno abre")
	await _capturar("caderno")
	recursos.call("close_crafting")
	await _esperar_quadros(6)

	print("auditar_hud_novo: erros=", _erros, " draw_calls_dia=", draw_dia)
	quit(1 if _erros > 0 else 0)
