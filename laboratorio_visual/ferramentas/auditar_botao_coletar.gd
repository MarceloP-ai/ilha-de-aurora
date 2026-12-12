extends SceneTree
## Auditoria do TESTE do ícone de Coletar com arte enviada pelo
## Marcelo (2026-12-12): mão a pegar uma pedra, face completa
## 96x96 em ui/botao_circular.gd (USE_BUTTON_ART, icone_nome
## "coletar"), tamanho/posição/toque intactos. O Coletar só
## aparece com um nó de recurso perto e o ícone nunca troca por
## contexto: livro/tochas usam o prompt de texto do LivroTemplo,
## com prioridade ao alvo mais perto — a sonda prova os dois
## contextos (recurso perto: Coletar visível e coleta real pelo
## botão; altar: prompt do livro, Coletar escondido, coleta do
## livro completa), capturas repouso/altar/noite e draw calls.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_botao_coletar.gd
##     -- <repouso> <altar> <noite>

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


func _esperar_fisica(n: int) -> void:
	for i in range(n):
		await physics_frame


func _capturar(nome: String) -> void:
	await _esperar_quadros(4)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK and img.get_width() == 1280 and img.get_height() == 720,
		"captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: auditar_botao_coletar.gd -- <repouso> <altar> <noite>")
		quit(1)
		return
	var nomes := ["repouso", "altar", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	var nino := main.get_node("Nino") as CharacterBody3D
	var rec: Node = main.get_node("Recursos")

	# Acorda da intro (como o jogo) e vai para junto a uma pedra
	# (nó em (4,1,2)); o Coletar só aparece com nó perto.
	nino.call("wake_up_to", Vector3(4.0, 1.0, 3.0))
	await create_timer(1.8).timeout
	nino.position = Vector3(4.0, 1.0, 3.0)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(10)

	var coletar := canvas.get_node("BotaoColetar") as Button
	_verificar(coletar != null and coletar.visible,
		"BotaoColetar visivel junto a recurso")
	_verificar(bool(coletar.get("_arte_botao")),
		"arte de face completa em Coletar")
	print("BOTAO BotaoColetar rect=", coletar.get_global_rect())
	_verificar(coletar.get_global_rect().size == Vector2(96, 96),
		"BotaoColetar 96x96 (alvo de toque intacto)")
	var ic := coletar.get_node("Icone") as TextureRect
	_verificar(ic.texture != null and ic.offset_left == 0.0
		and ic.offset_right == 0.0, "BotaoColetar arte sem margens")
	_verificar(ic.texture != null
		and ic.texture.resource_path == "res://ui/botao_coletar.png",
		"BotaoColetar usa botao_coletar.png")
	var sb := coletar.get_theme_stylebox("normal") as StyleBoxFlat
	_verificar(sb != null and sb.bg_color.a == 0.0
		and sb.border_width_left == 0,
		"BotaoColetar StyleBox so sombra (sem anel duplo)")

	# Sem sobreposição com os vizinhos do arco.
	for vizinho in ["BotaoPular", "BotaoAgachar", "BotaoCriar"]:
		var b := canvas.get_node_or_null(vizinho) as Button
		if b != null and b.visible:
			print("BOTAO ", vizinho, " rect=", b.get_global_rect())
			_verificar(not b.get_global_rect().intersects(coletar.get_global_rect()),
				"sem sobreposicao " + vizinho + "/Coletar")

	# Draw calls com/sem o botão, mesmo enquadramento.
	var dc_com := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	coletar.visible = false
	await _esperar_quadros(6)
	var dc_sem := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	coletar.visible = true
	await _esperar_quadros(6)
	print("DRAW_CALLS repouso dia com Coletar=", dc_com, " sem=", dc_sem)
	await _capturar("repouso")

	# ---- coleta real pelo botão (pedra: 3 golpes à mão, +1) ----
	var inv0: Dictionary = rec.call("get_inventory")
	var pedra0 := int(inv0.get("pedra", 0))
	for golpe in range(4):
		var inv: Dictionary = rec.call("get_inventory")
		if int(inv.get("pedra", 0)) > pedra0:
			break
		var espera := 0
		while (bool(nino.call("is_busy")) or bool(nino.call("is_swinging"))) and espera < 300:
			await physics_frame
			espera += 1
		nino.position = Vector3(4.0, 1.0, 3.0)
		nino.velocity = Vector3.ZERO
		await _esperar_fisica(6)
		await _esperar_quadros(4)
		if not coletar.visible:
			break
		coletar.button_down.emit()
		if golpe == 0:
			_verificar(ic.modulate.r < 0.9, "Coletar premido escurece a arte")
		coletar.button_up.emit()
		await _esperar_quadros(10)
	var inv1: Dictionary = rec.call("get_inventory")
	print("INV pedra antes=", pedra0, " depois=", int(inv1.get("pedra", 0)))
	_verificar(int(inv1.get("pedra", 0)) == pedra0 + 1,
		"coleta pelo botao rende +1 Pedra")
	_verificar(ic.modulate == Color.WHITE, "Coletar solto volta ao normal")

	# ---- estado desativado lê-se (esbatido) ----
	coletar.disabled = true
	coletar.call("_atualizar_estado_arte")
	_verificar(ic.modulate.a < 0.9, "Coletar desativado esbate a arte")
	coletar.disabled = false
	coletar.call("_atualizar_estado_arte")
	_verificar(ic.modulate == Color.WHITE, "Coletar reativado volta ao normal")

	# ---- contexto do livro: prompt de texto, Coletar escondido ----
	var livro_no := main.get_node_or_null("LivroTemplo")
	_verificar(livro_no != null, "LivroTemplo em producao")
	nino.position = Vector3(49.0, 1.0, 4.6)
	nino.rotation = Vector3(0.0, PI, 0.0)
	nino.velocity = Vector3.ZERO
	nino.call("wake_up_to", Vector3(49.0, 1.0, 4.6))
	await create_timer(1.8).timeout
	await _esperar_fisica(6)
	await _esperar_quadros(10)
	_verificar(String(livro_no.call("alvo_prompt")) == "livro",
		"prompt do livro ativo no altar")
	_verificar(not coletar.visible,
		"Coletar escondido no altar (sem recurso perto)")
	await _capturar("altar")

	# Coleta do livro pela ação interagir continua a funcionar.
	var ev := InputEventAction.new()
	ev.action = &"interagir"
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev_soltar := InputEventAction.new()
	ev_soltar.action = &"interagir"
	ev_soltar.pressed = false
	Input.parse_input_event(ev_soltar)
	var espera_livro := 0
	while not bool(livro_no.call("habilidade_desbloqueada")) and espera_livro < 1800:
		await process_frame
		espera_livro += 1
	_verificar(bool(livro_no.call("habilidade_desbloqueada")),
		"livro coletado (habilidade desbloqueada)")
	_verificar(int(livro_no.call("numero_desbloqueios")) == 1,
		"desbloqueio exatamente uma vez")

	# ---- noite, junto a outro recurso (folhas em (0,1,7.5)) ----
	ciclo.call("set_time_of_day", 0.0)
	nino.position = Vector3(0.0, 1.0, 8.5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(10)
	_verificar(coletar.visible, "BotaoColetar visivel de noite junto a recurso")
	await _capturar("noite")

	print("auditar_botao_coletar: erros=", _erros,
		" draw_calls_com=", dc_com, " sem=", dc_sem)
	quit(1 if _erros > 0 else 0)
