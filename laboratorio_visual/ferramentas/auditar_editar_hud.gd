extends SceneTree
## Auditoria do protótipo de edição do HUD (laboratório):
## reposicionar + redimensionar ícones/botões sobre a main real.
## Prova entrada pelas Configurações, arrasto por alça, slider
## individual/global, modo grupo do arco, snap/clamp à área
## segura, persistência ConfigFile (roundtrip), cancelar,
## repor padrão, botões a funcionar depois de movidos
## (Pular + Coletar real) e centro normalizado em ecrã largo.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_editar_hud.gd
##     -- <editar> <jogo> <reposto>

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
	if args.size() < 3:
		push_error("uso: auditar_editar_hud.gd -- <editar> <jogo> <reposto>")
		quit(1)
		return
	var nomes := ["editar", "jogo", "reposto"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	# Layout de auditoria isolado (não toca o do utilizador).
	var caminho := "user://ilha_hud_layout_lab_audit.cfg"
	var caminho_abs := ProjectSettings.globalize_path(caminho)
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho_abs)

	var cena := (load("res://laboratorio_visual/ui/EditarHud.tscn") as PackedScene).instantiate()
	cena.set("caminho_layout", caminho)
	root.add_child(cena)
	await _esperar_quadros(25)
	var editor: Node = cena
	var main: Node = cena.get_node("Ilha")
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

	# ---- entrada pelas Configurações ----
	var config := canvas.get_node("BotaoConfig") as Button
	config.pressed.emit()
	await _esperar_quadros(8)
	var painel_config := canvas.get_node("PainelConfig") as Control
	_verificar(painel_config.visible, "configuracoes abrem")
	var btn_editar := painel_config.find_child("BotaoEditarHudLab", true, false) as Button
	_verificar(btn_editar != null, "botao Editar HUD nas configuracoes")
	btn_editar.pressed.emit()
	await _esperar_quadros(8)
	_verificar(bool(editor.call("esta_editando")), "modo de edicao ativo")
	_verificar(paused, "jogo congelado durante a edicao")
	var overlay := cena.get_node("EditarHudOverlay") as CanvasLayer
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

	# ---- centro normalizado em ecrã largo (1600x720) ----
	var estado: Dictionary = editor.call("get_estado")
	var centro_norm: Vector2 = estado["config"]["centro"]
	var centro_largo := centro_norm * Vector2(1600, 720)
	_verificar(centro_largo.x > 1280.0 and centro_largo.x < 1600.0,
		"centro normalizado acompanha ecra largo: " + str(centro_largo))

	# ---- repor padrão + captura ----
	editor.call("entrar_edicao")
	await _esperar_quadros(4)
	editor.call("repor_padrao")
	await _esperar_quadros(6)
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

	print("auditar_editar_hud: erros=", _erros,
		" draw_antes=", draw_antes, " draw_editar=", draw_editar,
		" draw_jogo=", draw_jogo)
	quit(1 if _erros > 0 else 0)
