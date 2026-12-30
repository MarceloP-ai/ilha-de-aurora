extends SceneTree
## Auditoria do HUD enxuto profissional (2026-12-30):
## estados contextuais, transitorios (moedas/hora/numeros),
## menu unico, rotulos somem/manter, texto 130% + alto
## contraste, toque REAL InputEventScreenTouch/Drag.
## Uso: HOME=/tmp/... xvfb-run godot --path . \
##   --resolution 1280x720 \
##   --script res://tools/auditar_hud_enxuto.gd
## VM/Xvfb nao e prova no S24.

const HudEnxuto := preload("res://ui/hud_enxuto.gd")
const IconesHud := preload("res://ui/icones_hud_dados.gd")

var _checks := 0
var _falhas := 0


func _ok(nome: String, cond: bool, detalhe := "") -> void:
	_checks += 1
	if cond:
		print("OK  ", nome, " | ", detalhe)
	else:
		_falhas += 1
		print("FALHA  ", nome, " | ", detalhe)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _toque(pos: Vector2, premido: bool, indice := 7) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _arrasto(pos: Vector2, relativo: Vector2, indice := 7) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = indice
	ev.position = pos
	ev.relative = relativo
	Input.parse_input_event(ev)


func _tocar(c: Control) -> void:
	var centro := c.get_global_rect().get_center()
	_toque(centro, true)
	await _frames(3)
	_toque(centro, false)
	await _frames(5)


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var hud = HudEnxuto.new()
	camada.add_child(hud)
	hud.setup("Floresta")
	hud.criar_joystick()
	var primaria := Button.new()
	primaria.text = "Atacar"
	primaria.icon = IconesHud.icone("atacar")
	camada.add_child(primaria)
	var sec1 := Button.new()
	sec1.text = "Agachar"
	sec1.icon = IconesHud.icone("esquiva")
	camada.add_child(sec1)
	var sec2 := Button.new()
	sec2.text = "Esquiva"
	sec2.icon = IconesHud.icone("esquiva")
	camada.add_child(sec2)
	hud.definir_slot(primaria, 0)
	hud.definir_slot(sec1, 1)
	hud.definir_slot(sec2, 2)
	await _frames(3)
	_ok("slots_toque", primaria.size.x >= 100.0
		and sec1.size.x >= 58.0 and sec2.size.x >= 58.0
		and not primaria.get_global_rect().intersects(
			sec1.get_global_rect())
		and not primaria.get_global_rect().intersects(
			sec2.get_global_rect()),
		"primaria %s sec %s/%s sem sobrepor" % [
			str(primaria.size), str(sec1.size), str(sec2.size)])
	_ok("joystick_menor_translucido",
		hud._joy_base.size.x <= 160.0
		and hud._joy_base.modulate.a < 0.7,
		"%s alfa %.2f" % [str(hud._joy_base.size),
			hud._joy_base.modulate.a])
	hud.set_joystick(Vector2(0.8, 0.0), true)
	_ok("joystick_opaco_ao_tocar", hud._joy_base.modulate.a > 0.9
		and hud._joy_miolo.offset_left > -30.0, "alfa/miolo")
	hud.set_joystick(Vector2.ZERO, false)
	# Segmentos + numeros transitorios.
	hud.atualizar_estado(100.0, 100.0, 30, 1, 9.0)
	hud._process(0.1)
	_ok("numeros_escondidos", not hud._num_vida.visible
		and hud._segs_vida.size() == 10
		and hud._segs_energia.size() == 10, "10+10 segmentos")
	hud.atualizar_estado(72.0, 45.0, 30, 1, 9.0)
	hud._process(0.1)
	var seg_cheios := 0
	for seg in hud._segs_vida:
		if (seg as ColorRect).color.a > 0.9:
			seg_cheios += 1
	_ok("numeros_ao_mudar", hud._num_vida.visible
		and hud._num_vida.text == "72" and seg_cheios == 7,
		"vida 72, %d segmentos cheios" % seg_cheios)
	hud._process(3.0)
	_ok("numeros_somem", not hud._num_vida.visible, "apos 3 s")
	# Moedas/hora transitorios.
	hud._process(10.0)
	_ok("moedas_relogio_escondidos",
		not hud._pilula_moedas.visible
		and not hud._pilula_relogio.visible, "repouso limpo")
	hud.atualizar_estado(72.0, 45.0, 55, 1, 9.0)
	hud._process(0.1)
	_ok("moedas_ao_ganhar", hud._pilula_moedas.visible
		and hud._rotulo_moedas.text.contains("55"),
		hud._rotulo_moedas.text)
	hud.atualizar_estado(72.0, 45.0, 55, 1, 21.5)
	hud._process(0.1)
	_ok("relogio_ao_mudar_periodo", hud._pilula_relogio.visible
		and hud._rotulo_relogio.text.contains("21:30"),
		hud._rotulo_relogio.text)
	# Furtivo + nome contexto breve.
	hud.set_furtivo(true, 4.0)
	_ok("badge_furtivo", hud._badge_furtivo.visible, "agachado")
	hud.set_furtivo(false)
	_ok("badge_furtivo_some", not hud._badge_furtivo.visible,
		"levantou")
	hud.set_nome_contexto("Falar com Rui")
	_ok("nome_contexto_breve", hud._nome_contexto.visible
		and hud._nome_rotulo.text == "Falar com Rui", "acima primaria")
	hud._process(3.5)
	_ok("nome_contexto_some", not hud._nome_contexto.visible, "")
	# Rotulos somem; manter rotulos segura.
	primaria.text = "Atacar!"
	hud._process(0.1)
	primaria.text = "Atacar"
	hud._process(0.1)
	_ok("rotulo_visivel_inicio",
		primaria.get_theme_color("font_color").a > 0.9, "")
	hud._process(7.0)
	_ok("rotulo_some", primaria.get_theme_color("font_color").a < 0.1,
		"so icone apos 7 s")
	var p: Dictionary = hud.prefs.duplicate()
	p["manter_rotulos"] = true
	hud.aplicar_prefs(p)
	hud._process(7.0)
	_ok("manter_rotulos",
		primaria.get_theme_color("font_color").a > 0.9, "opcao")
	p["manter_rotulos"] = false
	p["mostrar_numeros"] = true
	hud.aplicar_prefs(p)
	hud._process(0.1)
	_ok("numeros_opcao", hud._num_vida.visible, "acessibilidade")
	p["mostrar_numeros"] = false
	hud.aplicar_prefs(p)
	# Menu unico por toque real -> mochila em grade.
	var abriu := {"mochila": false, "config": false}
	hud.menu_mochila.connect(func() -> void:
		abriu["mochila"] = true
		hud.abrir_mochila_grade(HudEnxuto.itens_grade(
			{"pao": 2, "kit_espada": 1, "kit_escudo": 1},
			"kit_espada", true), "Moedas 55"))
	hud.menu_config.connect(func() -> void:
		abriu["config"] = true
		hud.abrir_config())
	await _tocar(hud._botao_menu)
	_ok("menu_unico_toque_real", hud._painel_menu.visible
		and hud._pilula_moedas.visible, "menu+transitorios")
	var botoes_menu: Array = []
	for no in hud._painel_menu.find_children("*", "Button", true, false):
		botoes_menu.append(no)
	_ok("menu_duas_opcoes", botoes_menu.size() == 3
		and (botoes_menu[0] as Button).text == "Mochila"
		and (botoes_menu[1] as Button).text == "Configurações",
		"%d botoes" % botoes_menu.size())
	await _tocar(botoes_menu[0])
	_ok("mochila_grade", bool(abriu["mochila"])
		and hud._painel_grade.visible
		and hud._grade.get_child_count() >= 40,
		"%d cartoes" % hud._grade.get_child_count())
	var selo := false
	for cartao in hud._grade.get_children():
		if (cartao as Button).text.contains("EQUIPADO") \
				and (cartao as Button).text.contains("× 1"):
			selo = true
	_ok("mochila_selo_equipado_qtd", selo, "icone+nome+qtd+selo")
	hud.fechar_paineis()
	await _tocar(hud._botao_menu)
	await _tocar(botoes_menu[1])
	_ok("config_acessibilidade", bool(abriu["config"])
		and hud._painel_config.visible
		and hud._config_caixa.get_child_count() == 4,
		"texto/contraste/rotulos/numeros")
	hud.fechar_paineis()
	# Arrasto real (drag) sobre a primaria nao quebra estado.
	var centro := primaria.get_global_rect().get_center()
	_toque(centro, true, 9)
	await _frames(2)
	_arrasto(centro + Vector2(-40, -20), Vector2(-40, -20), 9)
	await _frames(2)
	_toque(centro + Vector2(-40, -20), false, 9)
	await _frames(3)
	_ok("toque_drag_real", primaria.visible, "sem erro de drag")
	# Texto 130% + alto contraste sem corte/sobreposicao.
	p = hud.prefs.duplicate()
	p["texto_escala"] = 1.30
	p["alto_contraste"] = true
	hud.aplicar_prefs(p)
	hud.definir_slot(primaria, 0)
	hud.definir_slot(sec1, 1)
	hud.definir_slot(sec2, 2)
	await _frames(3)
	var fonte_menu: int = hud._botao_menu.get_theme_font_size("font_size")
	var estilo_placa := hud._placa.get_theme_stylebox("panel") \
		as StyleBoxFlat
	_ok("texto130_alto_contraste", fonte_menu >= 22
		and estilo_placa.bg_color == Color(0, 0, 0, 0.96)
		and estilo_placa.border_color == Color.WHITE
		and primaria.size.x >= 100.0
		and not primaria.get_global_rect().intersects(
			sec1.get_global_rect()),
		"fonte menu %d, placa preta/borda branca" % fonte_menu)
	hud.abrir_mochila_grade(HudEnxuto.itens_grade(
		{"pao": 2}, "", false), "Moedas 55")
	await _frames(3)
	_ok("mochila_130_cabe", hud._painel_grade.size.x <= 1280.0
		and hud._painel_grade.size.y <= 720.0,
		str(hud._painel_grade.size))
	hud.fechar_paineis()
	# Preferencias persistem (chaves opcionais, merge).
	HudEnxuto.guardar_prefs(p)
	var lidas := HudEnxuto.carregar_prefs()
	_ok("prefs_persistem", bool(lidas["alto_contraste"])
		and absf(float(lidas["texto_escala"]) - 1.30) < 0.01,
		str(lidas))
	print("HUD ENXUTO checks=", _checks, " falhas=", _falhas,
		" (VM/Xvfb, nao S24)")
	quit(1 if _falhas > 0 else 0)
