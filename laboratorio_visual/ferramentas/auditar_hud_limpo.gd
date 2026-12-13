extends SceneTree
## Auditoria do HUD superior LIMPO (decisão do Marcelo,
## 2026-12-12: "Tira o rosto e os itens, deixa só objetivo e
## relógio"): sem retrato do Nino e sem cápsula de recursos na
## barra superior; ficam objetivo + relógio, com calor (noite)
## e FPS discretos nos lugares reservados. Contagens e
## durabilidade vivem na Mochila. A secção POR PRIORIDADE foi
## eliminada depois (2026-12-12: "Vamos eliminar essa aba
## 'Por Prioridade'") — esta sonda prova a ausência dela e que
## objetivo/calor/toast de frio continuam a funcionar.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_hud_limpo.gd
##     -- <dia> <noite> <posicionar> <mochila>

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


func _tocar(pilula: Control) -> void:
	var clique := InputEventMouseButton.new()
	clique.pressed = true
	clique.button_index = MOUSE_BUTTON_LEFT
	pilula.emit_signal("gui_input", clique)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_hud_limpo.gd -- <dia> <noite> <posicionar> <mochila>")
		quit(1)
		return
	var nomes := ["dia", "noite", "posicionar", "mochila"]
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

	# ---- barra limpa: objetivo + relógio (+ calor/FPS) ----
	var barra := canvas.get_node_or_null("BarraSuperior") as Control
	_verificar(barra != null and barra.visible, "barra superior visivel")
	_verificar(barra.get_global_rect() == Rect2(12, 12, 784, 56), "barra 12,12 784x56: " + str(barra.get_global_rect()))
	var fila := barra.get_node("FilaBarra") as HBoxContainer
	var ordem: Array[String] = []
	for c in fila.get_children():
		ordem.append(String(c.name))
	_verificar(ordem == ["MissoesHUD", "Relogio", "LugarCalorHUD", "LugarMonitorFPS"], "ordem da barra: " + str(ordem))
	# Rosto e itens fora da barra e invisíveis em toda a árvore.
	for nome_fora in ["RetratoNino", "RecursosHUD"]:
		var fora := canvas.find_child(nome_fora, true, false) as Control
		_verificar(fora == null or not fora.is_visible_in_tree(), nome_fora + " invisivel")
		_verificar(fila.get_node_or_null(nome_fora) == null, nome_fora + " fora da barra")
	var rects_barra: Array[Rect2] = []
	for c in fila.get_children():
		var r := (c as Control).get_global_rect()
		rects_barra.append(r)
		_verificar(barra.get_global_rect().encloses(r), "pilula dentro da barra: " + String(c.name))
	for i in range(rects_barra.size()):
		for j in range(i + 1, rects_barra.size()):
			_sem_sobreposicao(rects_barra[i], rects_barra[j], "barra %d/%d" % [i, j])
	_verificar(canvas.get_node_or_null("PainelPrioridade") == null, "painel POR PRIORIDADE ausente")
	_verificar(canvas.find_child("CabecalhoPrioridade", true, false) == null, "cabecalho POR PRIORIDADE ausente")
	_verificar(canvas.find_child("RolagemPrioridade", true, false) == null, "lista POR PRIORIDADE ausente")
	_sem_sobreposicao(barra.get_global_rect(), (canvas.get_node("BotaoConfig") as Control).get_global_rect(), "barra/config")
	_sem_sobreposicao(barra.get_global_rect(), (canvas.get_node("BotaoMochila") as Control).get_global_rect(), "barra/mochila")
	_sem_sobreposicao(barra.get_global_rect(), (canvas.get_node("Joystick") as Control).get_global_rect(), "barra/joystick")
	var draw_dia := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS dia spawn=", draw_dia)
	await _capturar("dia")

	# ---- objetivo atualiza por passo ----
	var missoes: Node = main.get_node("Missoes")
	var rotulo_obj := fila.get_node("MissoesHUD").find_children("*", "Label", true, false)[0] as Label
	_verificar(rotulo_obj.text.contains("Objetivo:"), "objetivo com texto: " + rotulo_obj.text)
	var texto_passo0 := rotulo_obj.text
	missoes.call("apply_save_data", {"step": 2, "done": false})
	await _esperar_quadros(4)
	_verificar(rotulo_obj.text != texto_passo0 and rotulo_obj.text.contains("Objetivo:"), "objetivo muda com o passo: " + rotulo_obj.text)
	missoes.call("apply_save_data", {"step": 0, "done": false})
	await _esperar_quadros(4)

	# ---- relógio avança ----
	var hora0 := float(ciclo.call("get_hour"))
	await create_timer(1.2).timeout
	_verificar(float(ciclo.call("get_hour")) > hora0, "relogio avanca: %.3f -> %.3f" % [hora0, float(ciclo.call("get_hour"))])

	# ---- faixa de detalhe: objetivo e relógio ----
	var detalhe := canvas.get_node("FaixaDetalhe") as Control
	_tocar(fila.get_node("MissoesHUD") as Control)
	await _esperar_quadros(3)
	_verificar(detalhe.visible, "detalhe abre ao tocar no objetivo")
	_sem_sobreposicao(detalhe.get_global_rect(), (canvas.get_node("BotaoConfig") as Control).get_global_rect(), "detalhe/config")
	_sem_sobreposicao(detalhe.get_global_rect(), (canvas.get_node("BotaoMochila") as Control).get_global_rect(), "detalhe/mochila")
	_tocar(fila.get_node("MissoesHUD") as Control)
	await _esperar_quadros(3)
	_verificar(not detalhe.visible, "detalhe fecha ao tocar outra vez")
	_tocar(fila.get_node("Relogio") as Control)
	await _esperar_quadros(3)
	_verificar(detalhe.visible, "detalhe abre ao tocar no relogio")
	_tocar(fila.get_node("Relogio") as Control)
	await _esperar_quadros(3)
	_verificar(not detalhe.visible, "detalhe do relogio fecha")

	# ---- FPS liga/desliga sem a barra saltar ----
	var fps_pilula := fila.get_node("LugarMonitorFPS/MonitorFPS") as Control
	main.call("_set_fps_on", false)
	await _esperar_quadros(4)
	_verificar(not fps_pilula.visible, "FPS escondido ao desligar")
	_verificar(barra.get_global_rect() == Rect2(12, 12, 784, 56), "barra nao salta sem FPS")
	main.call("_set_fps_on", true)
	await _esperar_quadros(4)
	_verificar(fps_pilula.visible, "FPS visivel ao ligar")

	# ---- sem painel: resumo só com barra/detalhe ----
	var resumo: Dictionary = hud.call("get_resumo")
	_verificar(not resumo.has("prioridade") and not resumo.has("itens_total"), "resumo sem campos de prioridade: " + str(resumo.keys()))

	# ---- posicionar: dica sem sobreposição ----
	var recursos: Node = main.get_node("Recursos")
	recursos.call("debug_set_inventory", {"madeira": 20, "folhas": 10, "pedra": 10, "sucata": 5, "minerio": 2})
	var nino := main.get_node("Nino") as CharacterBody3D
	nino.call("wake_up_to", nino.position)
	await create_timer(1.8).timeout
	await _esperar_quadros(6)
	var pos: Node = main.get_node("Posicionamento")
	_verificar(bool(pos.call("start_build", "fogueira")), "start_build fogueira")
	await _esperar_quadros(6)
	var dica := canvas.get_node("DicaPosicionar") as Control
	_verificar(dica.visible, "dica de posicionar visivel")
	_sem_sobreposicao(dica.get_global_rect(), (canvas.get_node("Joystick") as Control).get_global_rect(), "dica/joystick")
	_sem_sobreposicao(dica.get_global_rect(), (canvas.get_node("BotaoConfig") as Control).get_global_rect(), "dica/config")
	_sem_sobreposicao(dica.get_global_rect(), barra.get_global_rect(), "dica/barra")
	await _capturar("posicionar")
	pos.call("cancel_placement")
	await _esperar_quadros(4)

	# ---- noite: calor na barra ----
	ciclo.call("set_time_of_day", 23.0)
	var calor_no: Node = main.get_node("CalorNoite")
	calor_no.call("debug_set_warmth", 50.0)
	await _esperar_quadros(10)
	var calor_pilula := fila.get_node("LugarCalorHUD/CalorHUD") as Control
	_verificar(calor_pilula.visible, "calor visivel na barra a noite")
	_verificar(barra.get_global_rect().encloses(calor_pilula.get_global_rect()), "calor dentro da barra")
	await _capturar("noite")
	# Aviso de frio continua por toast (sem lista de prioridades).
	calor_no.call("debug_set_warmth", 20.0)
	await create_timer(0.6).timeout
	await _esperar_quadros(4)
	var toast_rotulo := canvas.get_node("MensagemFundo/Mensagem") as Label
	_verificar(toast_rotulo.text.contains("Está frio"), "toast de frio dispara: " + toast_rotulo.text)
	ciclo.call("set_time_of_day", 10.0)
	calor_no.call("debug_set_warmth", 100.0)
	await _esperar_quadros(6)

	# ---- Mochila abre (contagens vivem lá) ----
	var inventario: Node = main.get_node("Inventario")
	inventario.call("open_inventory")
	await _esperar_quadros(10)
	_verificar(bool(inventario.call("is_open")), "mochila abre")
	await _capturar("mochila")
	inventario.call("close_inventory")
	await _esperar_quadros(6)

	print("auditar_hud_limpo: erros=", _erros, " draw_calls_dia=", draw_dia)
	quit(1 if _erros > 0 else 0)
