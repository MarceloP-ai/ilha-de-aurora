extends SceneTree
## Auditoria do TESTE do ícone da Mochila com arte enviada pelo
## Marcelo (2026-12-12): face completa 68x68 em
## ui/botao_circular.gd (USE_BUTTON_ART, icone_nome "mochila"),
## tamanho/posição/toque/ação intactos, Mochila abre/fecha com
## abas 12/7/5, sem sobreposição com Configurações nem com a
## barra superior, capturas repouso/aberta/noite e draw calls.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_botao_mochila.gd
##     -- <repouso> <aberta> <noite>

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
	if args.size() < 3:
		push_error("uso: auditar_botao_mochila.gd -- <repouso> <aberta> <noite>")
		quit(1)
		return
	var nomes := ["repouso", "aberta", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	var mochila := canvas.get_node("BotaoMochila") as Button
	_verificar(mochila != null and mochila.visible, "BotaoMochila visivel")
	_verificar(bool(mochila.get("_arte_botao")), "arte de face completa na Mochila")
	print("BOTAO BotaoMochila rect=", mochila.get_global_rect())
	_verificar(mochila.get_global_rect().size == Vector2(68, 68),
		"BotaoMochila 68x68 (alvo de toque intacto)")
	var ic := mochila.get_node("Icone") as TextureRect
	_verificar(ic.texture != null and ic.offset_left == 0.0
		and ic.offset_right == 0.0, "BotaoMochila arte sem margens")
	_verificar(ic.texture != null
		and ic.texture.resource_path == "res://ui/botao_mochila.png",
		"BotaoMochila usa botao_mochila.png")
	var sb := mochila.get_theme_stylebox("normal") as StyleBoxFlat
	_verificar(sb != null and sb.bg_color.a == 0.0
		and sb.border_width_left == 0,
		"BotaoMochila StyleBox so sombra (sem anel duplo)")

	# Sem sobreposição com Configurações nem com a barra superior
	# (a barra termina em y=88; o botão vive em y 96..164).
	var config := canvas.get_node_or_null("BotaoConfig") as Button
	if config != null:
		print("BOTAO BotaoConfig rect=", config.get_global_rect())
		_verificar(not config.get_global_rect().intersects(mochila.get_global_rect()),
			"sem sobreposicao Configuracoes/Mochila")
	_verificar(mochila.get_global_rect().position.y >= 88.0,
		"Mochila abaixo da barra superior")

	var draw_repouso := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS repouso dia=", draw_repouso)
	await _capturar("repouso")

	# ---- premir abre a Mochila; premir outra vez fecha ----
	var inventario: Node = main.get_node("Inventario")
	_verificar(not bool(inventario.call("is_open")), "Mochila fechada no arranque")
	mochila.button_down.emit()
	_verificar(ic.modulate.r < 0.9, "Mochila premida escurece a arte")
	mochila.button_up.emit()
	await _esperar_quadros(30)
	_verificar(bool(inventario.call("is_open")), "Mochila abre ao premir o botao")
	_verificar(ic.modulate == Color.WHITE, "Mochila solta volta ao normal")
	_verificar(not Input.is_action_pressed("mochila"), "acao mochila nao fica presa")

	# Abas intactas: Tudo=12, Recursos=7, Ferramentas=5 slots
	# visíveis na grelha.
	var grelha := canvas.find_child("PainelMochila", true, false)
	_verificar(grelha != null and (grelha as Control).visible, "PainelMochila visivel")
	for filtro in [["tudo", 12], ["recursos", 7], ["ferramentas", 5]]:
		inventario.call("set_filter", String(filtro[0]))
		await _esperar_quadros(5)
		var visiveis := 0
		var paineis: Dictionary = inventario.get("_slot_panels")
		for chave in paineis:
			if (paineis[chave] as Control).visible:
				visiveis += 1
		print("ABA ", filtro[0], " slots visiveis=", visiveis)
		_verificar(visiveis == int(filtro[1]),
			"aba " + String(filtro[0]) + " com " + str(filtro[1]) + " itens")
	inventario.call("set_filter", "tudo")
	await _esperar_quadros(10)
	await _capturar("aberta")

	mochila.button_down.emit()
	mochila.button_up.emit()
	await _esperar_quadros(40)
	_verificar(not bool(inventario.call("is_open")), "Mochila fecha ao premir outra vez")

	# ---- estado desativado lê-se (esbatido) ----
	mochila.disabled = true
	mochila.call("_atualizar_estado_arte")
	_verificar(ic.modulate.a < 0.9, "Mochila desativada esbate a arte")
	mochila.disabled = false
	mochila.call("_atualizar_estado_arte")
	_verificar(ic.modulate == Color.WHITE, "Mochila reativada volta ao normal")

	# ---- noite ----
	ciclo.call("set_time_of_day", 0.0)
	await _esperar_quadros(10)
	await _capturar("noite")

	print("auditar_botao_mochila: erros=", _erros,
		" draw_calls_repouso=", draw_repouso)
	quit(1 if _erros > 0 else 0)
