extends SceneTree
## Auditoria da edição do HUD em PRODUÇÃO (ui/editar_hud.gd,
## grupo do arco por padrão): entrada pelas Configurações,
## arrasto por alça, slider individual/global, grupo do arco,
## snap/clamp à área segura, persistência versionada
## (roundtrip + ficheiro inválido cai para o padrão),
## cancelar, repor padrão, botões a funcionar depois de
## movidos (Pular, Coletar, Confirmar/Cancelar do
## posicionamento, Dormir, Luz), Mochila/Configurações,
## rótulo das missões, save/load do jogo e ecrã largo.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_editar_hud_producao.gd
##     -- <editar> <jogo> <noite> <reposto>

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
	await _esperar_quadros(5)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK and img.get_width() == 1280 and img.get_height() == 720,
		"captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _perto(a: float, b: float, tol: float = 2.0) -> bool:
	return absf(a - b) <= tol


func _centro(editor: Node, id: String) -> Vector2:
	return (editor.call("get_rect_visual", id) as Rect2).get_center()


func _escala(editor: Node, id: String) -> float:
	var estado: Dictionary = editor.call("get_estado")
	return float(estado[id]["escala"])


func _rato(alca: Control, premido: bool, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = premido
	ev.position = pos
	ev.global_position = pos
	alca.emit_signal("gui_input", ev)


func _mover_rato(alca: Control, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	alca.emit_signal("gui_input", ev)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_editar_hud_producao.gd -- <editar> <jogo> <noite> <reposto>")
		quit(1)
		return
	var nomes := ["editar", "jogo", "noite", "reposto"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	# Layout de auditoria isolado (não toca o do utilizador):
	# apaga o de produção antes de arrancar (arranque limpo =
	# padrão aprovado) e aponta o editor para o de auditoria.
	var caminho := "user://ilha_hud_layout_audit.cfg"
	for caminho_limpar in [caminho, "user://ilha_hud_layout.cfg"]:
		if FileAccess.file_exists(caminho_limpar):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_limpar))

	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _esperar_quadros(25)
	var editor: Node = main.get_node("EditarHud")
	editor.set("caminho_layout", caminho)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	var nino := main.get_node("Nino") as CharacterBody3D
	var rec: Node = main.get_node("Recursos")
	nino.call("wake_up_to", Vector3(4.0, 1.0, 3.0))
	await create_timer(1.8).timeout
	nino.position = Vector3(4.0, 1.0, 3.0)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(10)

	var draw_antes := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS antes=", draw_antes)
	var centro_joy0 := _centro(editor, "joystick")
	var centro_coletar0 := _centro(editor, "coletar")
	var centro_pular0 := _centro(editor, "pular")
	var centro_agachar0 := _centro(editor, "agachar")
	var rect_barra0: Rect2 = editor.call("get_rect_visual", "barra")
	_verificar(rect_barra0.size == Vector2(784, 56), "barra padrao 784x56")
	_verificar(bool(editor.call("get_modo_grupo")), "grupo do arco e o modo padrao")
	_verificar(not bool(editor.call("is_personalizado", "coletar"))
		and not bool(editor.call("is_personalizado", "barra")),
		"arranque sem personalizacao (HUD aprovado)")

	# ---- entrada pelas Configurações ----
	var config := canvas.get_node("BotaoConfig") as Button
	config.pressed.emit()
	await _esperar_quadros(8)
	var painel_config := canvas.get_node("PainelConfig") as Control
	_verificar(painel_config.visible, "configuracoes abrem")
	var btn_editar := painel_config.find_child("BotaoEditarHud", true, false) as Button
	_verificar(btn_editar != null, "botao Editar HUD nas configuracoes")
	btn_editar.pressed.emit()
	await _esperar_quadros(8)
	_verificar(bool(editor.call("esta_editando")), "modo de edicao ativo")
	_verificar(paused, "jogo congelado durante a edicao")
	var overlay := editor.get_node("EditarHudOverlay") as CanvasLayer
	_verificar(overlay.visible, "overlay de edicao visivel")
	for nome in ["BotaoColetar", "BotaoConfirmar", "BotaoCancelar",
			"BotaoRotacionar", "BotaoDormir", "BotaoHabilidadeLuz"]:
		_verificar((canvas.get_node(nome) as Control).visible,
			nome + " visivel para editar")
	await _capturar("editar")
	var draw_editar := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS editar=", draw_editar)

	# ---- arrastar joystick pela alça ----
	var alca_joy := overlay.get_node("Alca_joystick") as Control
	_rato(alca_joy, true, centro_joy0)
	_mover_rato(alca_joy, centro_joy0 + Vector2(72, -54))
	_rato(alca_joy, false, centro_joy0 + Vector2(72, -54))
	await _esperar_quadros(4)
	var centro_joy1 := _centro(editor, "joystick")
	_verificar(_perto(centro_joy1.x, centro_joy0.x + 72.0)
		and _perto(centro_joy1.y, centro_joy0.y - 54.0),
		"joystick arrastado: %s -> %s" % [centro_joy0, centro_joy1])
	_verificar(String(editor.call("get_selecionado")) == "joystick",
		"joystick selecionado ao arrastar")

	# ---- redimensionar individual (slider/API) + alça ↘ ----
	editor.call("definir_modo_grupo", false)
	editor.call("selecionar", "pular")
	editor.call("definir_escala_selecionado", 1.30)
	await _esperar_quadros(4)
	var rect_pular: Rect2 = editor.call("get_rect_visual", "pular")
	_verificar(_perto(rect_pular.size.x, 68.0 * 1.30, 1.0),
		"pular redimensionado 130%%: " + str(rect_pular.size))
	var pular_no := canvas.get_node("BotaoPular") as Control
	_verificar(_perto(pular_no.get_global_rect().size.x, 68.0 * 1.30, 1.0),
		"pular tamanho real acompanha")
	editor.call("definir_escala_selecionado", 99.0)
	_verificar(_perto(_escala(editor, "pular"), 1.50, 0.001),
		"escala maxima limitada a 150%")
	editor.call("definir_escala_selecionado", 0.01)
	_verificar(_perto(_escala(editor, "pular"), 0.70, 0.001),
		"escala minima limitada a 70% (alvo >= 47px)")
	editor.call("definir_escala_selecionado", 1.30)

	# ---- modo grupo do arco: mover + escalar juntos ----
	editor.call("definir_modo_grupo", true)
	editor.call("selecionar", "coletar")
	var pular_antes_grupo := _centro(editor, "pular")
	var agachar_antes_grupo := _centro(editor, "agachar")
	editor.call("arrastar_selecionado_para", centro_coletar0 + Vector2(-92, -44))
	await _esperar_quadros(4)
	_verificar(_perto(_centro(editor, "pular").x, pular_antes_grupo.x - 92.0)
		and _perto(_centro(editor, "pular").y, pular_antes_grupo.y - 44.0),
		"grupo: pular move com o arco")
	_verificar(_perto(_centro(editor, "agachar").x, agachar_antes_grupo.x - 92.0)
		and _perto(_centro(editor, "agachar").y, agachar_antes_grupo.y - 44.0),
		"grupo: agachar move com o arco")
	editor.call("definir_escala_selecionado", 1.20)
	await _esperar_quadros(4)
	_verificar(_perto(_escala(editor, "coletar"), 1.20, 0.001),
		"grupo: coletar a 120%")
	_verificar(_perto(_escala(editor, "pular"), 1.50, 0.001),
		"grupo: pular escala junto (clamp 150%)")
	editor.call("definir_modo_grupo", false)

	# ---- escala global + ajuste individual por cima ----
	editor.call("definir_escala_global", 0.85)
	await _esperar_quadros(4)
	_verificar(_perto(_escala(editor, "config"), 0.85, 0.001)
		and _perto(_escala(editor, "joystick"), 0.85, 0.001)
		and _perto(_escala(editor, "barra"), 0.85, 0.001),
		"escala global 85% em config/joystick/barra")
	var joy_no := canvas.get_node("Joystick") as Control
	_verificar(_perto(joy_no.get_global_rect().size.x, 240.0 * 0.85, 1.0)
		and joy_no.scale == Vector2.ONE
		and _perto(float(joy_no.call("get_escala")), 0.85, 0.001),
		"joystick tamanho real/raio parametrizado, sem scale")
	var barra_no := canvas.get_node("BarraSuperior") as Control
	print("BARRA rect=", barra_no.get_global_rect(), " min=", barra_no.get_combined_minimum_size())
	for nome_pilula in ["MissoesHUD", "Relogio", "CalorHUD", "MonitorFPS"]:
		var pilula := canvas.find_child(nome_pilula, true, false) as Control
		print("PILULA ", nome_pilula, " rect=", pilula.get_global_rect(), " min=", pilula.get_combined_minimum_size(), " custom_min=", pilula.custom_minimum_size)
	_verificar(_perto(barra_no.get_global_rect().size.x, 784.0 * 0.85, 2.0)
		and barra_no.scale == Vector2.ONE,
		"barra tamanho real por fontes/minimos, sem scale")
	editor.call("selecionar", "coletar")
	editor.call("definir_escala_selecionado", 1.25)
	editor.call("selecionar", "pular")
	editor.call("definir_escala_selecionado", 1.15)
	editor.call("selecionar", "joystick")
	editor.call("definir_escala_selecionado", 1.0)
	await _esperar_quadros(4)

	# ---- clamp à área segura (margens simuladas de notch) ----
	editor.call("set_margens_teste", Vector4(60, 30, 80, 40))
	editor.call("selecionar", "mochila")
	editor.call("arrastar_selecionado_para", Vector2(5000, -500))
	await _esperar_quadros(4)
	var rect_mochila: Rect2 = editor.call("get_rect_visual", "mochila")
	_verificar(rect_mochila.position.x >= 64.0 - 0.5
		and rect_mochila.position.y >= 34.0 - 0.5
		and rect_mochila.position.x + rect_mochila.size.x <= 1280.0 - 80.0 - 4.0 + 0.5
		and rect_mochila.position.y + rect_mochila.size.y <= 720.0 - 40.0 - 4.0 + 0.5,
		"mochila limitada a area segura: " + str(rect_mochila))
	editor.call("set_margens_teste", Vector4.ZERO)
	editor.call("arrastar_selecionado_para", Vector2(1180, 130))
	editor.call("selecionar", "config")
	editor.call("arrastar_selecionado_para", Vector2(1096, 130))
	await _esperar_quadros(4)

	# ---- confirmar grava; roundtrip de persistência ----
	var estado_guardado: Dictionary = editor.call("get_estado")
	editor.call("sair_confirmar")
	await _esperar_quadros(8)
	_verificar(not bool(editor.call("esta_editando")) and not paused,
		"confirmar sai e descongela")
	_verificar(FileAccess.file_exists(caminho), "layout gravado em user://")
	editor.call("repor_padrao")
	await _esperar_quadros(4)
	_verificar(_perto(_escala(editor, "coletar"), 1.0, 0.001),
		"repor padrao fora da edicao (pre-roundtrip)")
	_verificar(bool(editor.call("carregar_layout")), "carregar_layout OK")
	editor.call("aplicar_estado")
	await _esperar_quadros(4)
	var estado_lido: Dictionary = editor.call("get_estado")
	var roundtrip := true
	for id in estado_guardado:
		var c0: Vector2 = estado_guardado[id]["centro"]
		var c1: Vector2 = estado_lido[id]["centro"]
		if c0.distance_to(c1) > 0.002 \
				or absf(float(estado_guardado[id]["escala"])
					- float(estado_lido[id]["escala"])) > 0.001:
			roundtrip = false
			print("ROUNDTRIP difere: ", id, " ", c0, "->", c1)
	_verificar(roundtrip, "persistencia roundtrip (centros+escalas)")

	# Ficheiro de outra versão / tipos errados: cai para o
	# padrão sem erro e sem mexer no estado.
	var cfg_mau := ConfigFile.new()
	cfg_mau.set_value("hud", "versao", 99)
	cfg_mau.set_value("coletar", "centro", "lixo")
	cfg_mau.save(caminho)
	_verificar(not bool(editor.call("carregar_layout")),
		"layout invalido rejeitado (fallback padrao)")
	_verificar(_perto(_escala(editor, "coletar"), 1.25, 0.001),
		"estado intacto apos layout invalido")
	editor.call("guardar_layout")

	# ---- cancelar repõe o layout de entrada ----
	editor.call("entrar_edicao")
	await _esperar_quadros(4)
	editor.call("repor_padrao")
	await _esperar_quadros(4)
	editor.call("sair_cancelar")
	await _esperar_quadros(6)
	_verificar(_perto(_escala(editor, "coletar"), 1.25, 0.001),
		"cancelar repoe layout guardado")

	# ---- jogo com layout movido/redimensionado ----
	nino.position = Vector3(4.0, 1.0, 3.0)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(10)
	var coletar := canvas.get_node("BotaoColetar") as Button
	_verificar(coletar.visible, "coletar visivel junto a pedra")
	_verificar(_perto(coletar.get_global_rect().size.x, 96.0 * 1.25, 1.0),
		"coletar 125% no jogo: " + str(coletar.get_global_rect().size))
	await _capturar("jogo")
	var draw_jogo := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS jogo layout personalizado=", draw_jogo)

	# Pular depois de movido/redimensionado.
	var pular := canvas.get_node("BotaoPular") as Button
	var y0 := nino.position.y
	pular.button_down.emit()
	await _esperar_fisica(18)
	var y1 := nino.position.y
	pular.button_up.emit()
	_verificar(y1 > y0 + 0.15, "pular funciona movido: y %.2f -> %.2f" % [y0, y1])
	await create_timer(1.2).timeout
	nino.position = Vector3(4.0, 1.0, 3.0)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(8)

	# Coletar real depois de movido/redimensionado.
	var inv0: Dictionary = rec.call("get_inventory")
	var pedra0 := int(inv0.get("pedra", 0))
	for golpe in range(5):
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
		coletar.button_up.emit()
		await _esperar_quadros(10)
	var inv1: Dictionary = rec.call("get_inventory")
	_verificar(int(inv1.get("pedra", 0)) == pedra0 + 1,
		"coletar funciona movido (+1 Pedra)")

	# ---- Mochila/Configurações e rótulo das missões ----
	var missoes: Node = main.get_node("Missoes")
	var rotulo_obj := canvas.find_child("MissoesHUD", true, false).find_children("*", "Label", true, false)
	var texto_obj := ""
	for r in rotulo_obj:
		texto_obj += (r as Label).text
	_verificar(texto_obj.contains(String(missoes.call("get_step_text")).substr(0, 12)),
		"rotulo do objetivo na barra: " + texto_obj)
	var mochila_btn := canvas.get_node("BotaoMochila") as Button
	mochila_btn.button_down.emit()
	mochila_btn.button_up.emit()
	await _esperar_quadros(8)
	var inventario: Node = main.get_node("Inventario")
	_verificar(bool(inventario.call("is_open")), "mochila abre movida/redimensionada")
	inventario.call("close_inventory", true)
	await _esperar_quadros(6)
	config.pressed.emit()
	await _esperar_quadros(8)
	_verificar(painel_config.visible, "configuracoes abrem movidas")
	main.call("_close_settings")
	await _esperar_quadros(8)

	# ---- posicionar: Confirmar/Cancelar movidos ----
	rec.call("apply_save_data", {"inventory": {"madeira": 10, "pedra": 10, "folhas": 10, "sucata": 5}})
	var posicionamento: Node = main.get_node("Posicionamento")
	nino.position = Vector3(0.0, 1.0, 0.0)
	nino.rotation.y = 0.0
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(10)
	await _esperar_quadros(6)
	_verificar(bool(posicionamento.call("start_build", "fogueira")),
		"posicionar fogueira comeca")
	await _esperar_quadros(6)
	var confirmar := canvas.get_node("BotaoConfirmar") as Button
	var cancelar := canvas.get_node("BotaoCancelar") as Button
	_verificar(confirmar.visible and cancelar.visible,
		"confirmar/cancelar visiveis a posicionar")
	_verificar(_centro(editor, "confirmar").distance_to(
		confirmar.get_global_rect().get_center()) <= 2.0,
		"confirmar no sitio personalizado")
	cancelar.button_down.emit()
	cancelar.button_up.emit()
	await _esperar_quadros(8)
	_verificar(not bool(posicionamento.call("is_placing")),
		"cancelar movido cancela o posicionamento")
	_verificar(bool(posicionamento.call("start_build", "fogueira")),
		"posicionar recomeca")
	await _esperar_quadros(6)
	print("GHOST valido=", posicionamento.call("get_ghost_valid"))
	if bool(posicionamento.call("get_ghost_valid")):
		confirmar.button_down.emit()
		confirmar.button_up.emit()
		await _esperar_quadros(10)
		_verificar(int(posicionamento.call("get_placed_count", "fogueira")) >= 1,
			"confirmar movido coloca a fogueira")
	else:
		cancelar.button_down.emit()
		cancelar.button_up.emit()
		await _esperar_quadros(6)
		_verificar(false, "fantasma valido para confirmar")

	# ---- noite: Dormir + Luz movidos, captura ----
	rec.call("add_bed_at", Vector3(2.0, 1.0, 14.0), 0.0)
	nino.position = Vector3(0.5, 1.0, 14.0)
	nino.velocity = Vector3.ZERO
	ciclo.call("set_time_of_day", 22.0)
	await _esperar_fisica(12)
	await _esperar_quadros(10)
	var dormir := canvas.get_node("BotaoDormir") as Button
	_verificar(dormir.visible, "dormir visivel junto a cama a noite")
	_verificar(_centro(editor, "dormir").distance_to(
		dormir.get_global_rect().get_center()) <= 2.0,
		"dormir no sitio personalizado")
	await _capturar("noite")
	dormir.button_down.emit()
	dormir.button_up.emit()
	await _esperar_quadros(8)
	_verificar(bool(missoes.call("is_sleep_panel_open")),
		"dormir movido abre o painel do sono")
	missoes.call("close_sleep_panel")
	await _esperar_quadros(4)
	var livro: Node = main.get_node("LivroTemplo")
	livro.call("apply_save_data", {"light_unlocked": true})
	livro.set("_estado", 2)  # HABILIDADE_DESBLOQUEADA (pós-coleta)
	await _esperar_quadros(8)
	var luz := canvas.get_node("BotaoHabilidadeLuz") as Button
	_verificar(luz.visible, "luz visivel desbloqueada")
	# BotaoCircular da Luz usa o sinal pressed (sem acao_input).
	luz.pressed.emit()
	await _esperar_quadros(8)
	_verificar(bool(livro.call("luz_ativa")), "luz movida ativa a habilidade")
	luz.pressed.emit()
	await _esperar_quadros(6)
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(6)

	# ---- save/load do jogo intacto ----
	var guardar: Node = main.get_node("GuardarJogo")
	_verificar(bool(guardar.call("save_game", true)), "save do jogo grava")
	var inv_save: Dictionary = rec.call("get_inventory")
	_verificar(bool(guardar.call("load_game")), "load do jogo carrega")
	await _esperar_quadros(10)
	var inv_load: Dictionary = rec.call("get_inventory")
	_verificar(int(inv_load.get("madeira", -1)) == int(inv_save.get("madeira", -2)),
		"inventario preservado no save/load")
	guardar.call("delete_save")

	# ---- centro normalizado em ecrã largo (1600x720) ----
	root.size = Vector2i(1600, 720)
	await _esperar_quadros(12)
	var vp_largo := root.get_visible_rect().size
	print("VP largo=", vp_largo)
	if vp_largo.x > 1400.0:
		var centro_config_largo := (canvas.get_node("BotaoConfig") as Control).get_global_rect().get_center()
		_verificar(centro_config_largo.x > 1280.0,
			"config personalizada acompanha ecra largo: " + str(centro_config_largo))
	else:
		print("AVISO: janela nao alargou no Xvfb (vp=", vp_largo, ")")
	root.size = Vector2i(1280, 720)
	await _esperar_quadros(12)

	# ---- repor padrão + captura ----
	editor.call("entrar_edicao")
	await _esperar_quadros(4)
	editor.call("repor_padrao")
	await _esperar_quadros(6)
	print("REPOR joystick=", _centro(editor, "joystick"), " esperado=", centro_joy0,
		" coletar=", _centro(editor, "coletar"), " esperado=", centro_coletar0,
		" vp=", root.get_visible_rect().size)
	_verificar(_centro(editor, "joystick").distance_to(centro_joy0) <= 2.0,
		"repor: joystick no sitio aprovado")
	_verificar(_centro(editor, "coletar").distance_to(centro_coletar0) <= 2.0,
		"repor: coletar no centro do arco")
	_verificar(_centro(editor, "pular").distance_to(centro_pular0) <= 2.0
		and _centro(editor, "agachar").distance_to(centro_agachar0) <= 2.0,
		"repor: arco aprovado")
	_verificar(_perto(_escala(editor, "coletar"), 1.0, 0.001)
		and _perto(_escala(editor, "barra"), 1.0, 0.001),
		"repor: escalas a 100%")
	await _capturar("reposto")
	editor.call("sair_confirmar")
	await _esperar_quadros(6)
	_verificar(not paused, "fim descongelado")

	print("auditar_editar_hud_producao: erros=", _erros,
		" draw_antes=", draw_antes, " draw_editar=", draw_editar,
		" draw_jogo=", draw_jogo)
	quit(1 if _erros > 0 else 0)
