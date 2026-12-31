extends SceneTree
## Auditoria do HUD enxuto profissional (2026-12-30):
## estados contextuais, transitorios (moedas/hora/numeros),
## menu unico, rotulos somem/manter, texto 130% + alto
## contraste, toque REAL InputEventScreenTouch/Drag.
## Itens 1-3 (2026-12-30): icones dedicados agachar/
## construir, cooldown radial, vida a piscar no dano, energia
## a tremer/piscar quando falta, cor da primaria por contexto,
## nascimento com escala, moedas a subir, dialogo a deslizar,
## tudo com reduzir movimento ligado/desligado.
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
	sec1.icon = IconesHud.icone("agachar")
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
		and hud._config_caixa.get_child_count() == 5,
		"texto/contraste/rotulos/numeros/reduzir movimento")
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

	# ---- Itens 1-3: icones, estados vivos, microanimacao ----
	p = hud.prefs.duplicate()
	p["texto_escala"] = 1.0
	p["alto_contraste"] = false
	p["reduzir_movimento"] = false
	hud.aplicar_prefs(p)
	hud.definir_slot(primaria, 0)
	hud.definir_slot(sec1, 1)
	hud.definir_slot(sec2, 2)
	await _frames(3)
	var ic_ag := IconesHud.icone("agachar") as AtlasTexture
	var ic_co := IconesHud.icone("construir") as AtlasTexture
	var ic_es := IconesHud.icone("esquiva") as AtlasTexture
	var ic_cl := IconesHud.icone("coletar") as AtlasTexture
	_ok("icones_dedicados_agachar_construir",
		ic_ag != null and ic_co != null
		and ic_ag.region != ic_es.region
		and ic_co.region != ic_cl.region
		and sec1.icon == ic_ag,
		"agachar %s construir %s (celulas proprias)" % [
			str(ic_ag.region.position),
			str(ic_co.region.position)])
	# Folha nova 48 icones (2026-12-30): atlas proprio,
	# tesoura do item = botao, relogio = dia, itens reais.
	var folha_ok := IconesHud.textura_folha() != null
	var regioes := {}
	for nome in IconesHud.FOLHA_ORDEM:
		var tex := IconesHud.icone(nome) as AtlasTexture
		folha_ok = folha_ok and tex != null \
			and tex.atlas == IconesHud.textura_folha() \
			and not regioes.has(tex.region)
		regioes[tex.region] = nome
	_ok("folha_48_icones_atlas", folha_ok
		and regioes.size() == 48,
		"48 celulas proprias 128 px")
	_ok("folha_aliases_tesoura_relogio",
		IconesHud.icone("tesoura") == IconesHud.icone("tosquiar")
		and IconesHud.icone("dia") == IconesHud.icone("relogio")
		and HudEnxuto.icone_item("tesoura") == "tosquiar"
		and HudEnxuto.icone_item("kit_picareta_lendaria")
			== "picareta_lendaria"
		and HudEnxuto.icone_item("ambar") == "ambar"
		and HudEnxuto.icone_item("la") == "la",
		"tesoura botao, bussola hora, itens reais")
	# Cooldown radial a meio + toque real atraves do overlay.
	hud.set_cooldown(primaria, 0.30, 0.60)
	await _frames(2)
	_ok("cooldown_radial_meio",
		absf(hud.cooldown_fracao(primaria) - 0.5) < 0.01
		and primaria.get_node_or_null("VarreduraCooldown") != null,
		"fracao %.2f" % hud.cooldown_fracao(primaria))
	var toques := {"n": 0}
	primaria.pressed.connect(func() -> void: toques["n"] += 1)
	await _tocar(primaria)
	_ok("toque_real_com_cooldown", int(toques["n"]) == 1,
		"overlay nao bloqueia o toque")
	hud.set_cooldown(primaria, 0.0, 0.60)
	_ok("cooldown_some_no_fim", hud.cooldown_fracao(primaria) == 0.0,
		"recuperado")
	# Cor da primaria por contexto (verbo do botao): desde
	# 2026-12-31 tinge a sombra do disco, sem fundo/circulo
	# do HUD atras do icone da folha (ordem do Marcelo).
	var cores_ok := true
	var detalhe_cores := ""
	for caso in [["Atacar", "combate"], ["Interagir", "interagir"],
			["Coletar", "coleta"], ["Construir", "construir"]]:
		primaria.text = caso[0]
		hud.definir_slot(primaria, 0)
		var esperado: Color = hud.CORES_CONTEXTO[caso[1]]
		cores_ok = cores_ok and hud.contexto_primaria() == caso[1] \
			and primaria.get_meta("hud_cor_contexto") == esperado
		detalhe_cores += "%s=%s " % [caso[0], caso[1]]
	primaria.text = "Atacar"
	hud.definir_slot(primaria, 0)
	_ok("primaria_cor_contexto", cores_ok, detalhe_cores)
	# Sem circulo preto: StyleBox transparente em todos os
	# estados, disco grande, sombra leve presente.
	var sem_circulo := true
	for botao in [primaria, sec1, sec2, hud._botao_menu]:
		for estado in ["normal", "hover", "pressed",
				"disabled", "focus"]:
			var sb := botao.get_theme_stylebox(estado) \
				as StyleBoxFlat
			sem_circulo = sem_circulo and sb != null \
				and sb.bg_color.a == 0.0 \
				and sb.border_width_left == 0
		sem_circulo = sem_circulo \
			and botao.get_node_or_null("SombraDisco") != null
	_ok("botoes_sem_circulo_preto", sem_circulo
		and primaria.get_theme_constant("icon_max_width") >= 76
		and sec1.get_theme_constant("icon_max_width") >= 52,
		"fundo transparente, disco %d/%d px" % [
			primaria.get_theme_constant("icon_max_width"),
			sec1.get_theme_constant("icon_max_width")])
	# Nascimento contextual com escala suave.
	var sec_nova := Button.new()
	sec_nova.text = "Construir"
	sec_nova.icon = IconesHud.icone("construir")
	camada.add_child(sec_nova)
	hud.definir_slot(sec_nova, 1)
	var escala_nascimento: float = sec_nova.scale.x
	await create_timer(0.45).timeout
	_ok("contextual_nasce_escala", escala_nascimento < 0.9
		and absf(sec_nova.scale.x - 1.0) < 0.01,
		"%.2f -> %.2f" % [escala_nascimento, sec_nova.scale.x])
	hud.definir_slot(sec1, 1)
	sec_nova.queue_free()
	# Vida pisca ao tomar dano.
	hud.atualizar_estado(100.0, 80.0, 55, 1, 9.0)
	hud.atualizar_estado(64.0, 80.0, 55, 1, 9.0)
	hud._tempo = 0.0604  # fase alta do piscar
	hud._process(0.001)
	var seg_vida := hud._segs_vida[0] as ColorRect
	_ok("vida_pisca_dano", hud._t_dano > 0.0
		and seg_vida.color != hud.COR_VIDA,
		"t_dano %.2f cor %s" % [hud._t_dano, str(seg_vida.color)])
	hud._process(1.2)
	_ok("vida_para_de_piscar", hud._t_dano == 0.0
		and seg_vida.color == hud.COR_VIDA, "repouso")
	# Energia treme/pisca quando falta.
	hud.avisar_energia_insuficiente()
	var tremeu := false
	var piscou := false
	for i in 12:
		hud._process(0.03)
		if absf(hud._placa.position.x - 18.0) > 0.5:
			tremeu = true
		if (hud._segs_energia[0] as ColorRect).color \
				!= hud.COR_ENERGIA:
			piscou = true
	_ok("energia_falta_treme_pisca", tremeu and piscou
		and hud._num_energia.visible, "placa treme + segmentos")
	hud._process(1.2)
	_ok("energia_falta_para", hud._placa.position.x == 18.0
		and (hud._segs_energia[0] as ColorRect).color
		== hud.COR_ENERGIA, "repouso")
	# Moedas sobem ao ganhar.
	hud.atualizar_estado(64.0, 80.0, 80, 1, 9.0)
	var flutuante: Label = hud._moedas_flutuantes.back() \
		if hud._moedas_flutuantes.size() > 0 else null
	var y_antes := flutuante.offset_top if flutuante != null else 0.0
	hud._process(0.35)
	_ok("moedas_sobem_ao_ganhar", flutuante != null
		and flutuante.text == "+25"
		and flutuante.offset_top < y_antes - 5.0,
		"+25 y %.0f -> %.0f" % [y_antes,
			flutuante.offset_top if flutuante != null else -1.0])
	hud._process(1.2)
	# Dialogo desliza ao abrir e ao fechar (fantasma de saida).
	var raiz_dialogo := Control.new()
	camada.add_child(raiz_dialogo)
	var rotulo_dialogo := Label.new()
	rotulo_dialogo.text = "Rui · ferreiro"
	raiz_dialogo.add_child(rotulo_dialogo)
	hud.sincronizar_dialogo(raiz_dialogo, true)
	var y_abrindo: float = raiz_dialogo.position.y
	await create_timer(0.45).timeout
	_ok("dialogo_desliza_abrir", y_abrindo > 40.0
		and absf(raiz_dialogo.position.y) < 1.0,
		"y %.0f -> %.0f" % [y_abrindo, raiz_dialogo.position.y])
	hud.sincronizar_dialogo(raiz_dialogo, false)
	await _frames(3)
	var fantasma := hud.get_node_or_null("DialogoSaida") as Control
	_ok("dialogo_desliza_fechar", fantasma != null
		and fantasma.position.y > 1.0,
		"saida a deslizar, painel real livre")
	await create_timer(0.4).timeout
	_ok("dialogo_saida_liberta",
		hud.get_node_or_null("DialogoSaida") == null, "fantasma fora")
	raiz_dialogo.queue_free()
	# Paineis deslizam (menu) e libertam o toque ao fechar.
	hud.abrir_menu()
	var y_menu: float = hud._painel_menu.offset_top
	await create_timer(0.45).timeout
	_ok("painel_desliza_abrir",
		y_menu > float(hud._painel_menu.get_meta("base_top")) + 20.0
		and absf(hud._painel_menu.offset_top
			- float(hud._painel_menu.get_meta("base_top"))) < 1.0,
		"offset %.0f -> %.0f" % [y_menu, hud._painel_menu.offset_top])
	hud.fechar_paineis()
	_ok("painel_fechar_liberta_toque", not hud.painel_aberto(),
		"overlay fora de imediato")
	await create_timer(0.4).timeout
	# Reduzir movimento: sem escala/deslize/subida/tremer.
	p = hud.prefs.duplicate()
	p["reduzir_movimento"] = true
	hud.aplicar_prefs(p)
	var sec_rm := Button.new()
	sec_rm.text = "Agachar"
	sec_rm.icon = IconesHud.icone("agachar")
	camada.add_child(sec_rm)
	hud.definir_slot(sec_rm, 2)
	var raiz_rm := Control.new()
	camada.add_child(raiz_rm)
	hud.sincronizar_dialogo(raiz_rm, true)
	hud.atualizar_estado(64.0, 80.0, 105, 1, 9.0)
	var flut_rm: Label = hud._moedas_flutuantes.back() \
		if hud._moedas_flutuantes.size() > 0 else null
	var y_rm := flut_rm.offset_top if flut_rm != null else -1.0
	hud.avisar_energia_insuficiente()
	hud._process(0.35)
	_ok("reduzir_movimento_sem_animacao",
		sec_rm.scale == Vector2.ONE
		and raiz_rm.position.y == 0.0
		and flut_rm != null and flut_rm.offset_top == y_rm
		and hud._placa.position.x == 18.0
		and (hud._segs_energia[0] as ColorRect).color
			!= hud.COR_ENERGIA,
		"escala/deslize/subida/tremer parados; cor avisa")
	hud.sincronizar_dialogo(raiz_rm, false)
	hud._process(1.4)
	sec_rm.queue_free()
	raiz_rm.queue_free()
	hud.definir_slot(sec2, 2)
	p["reduzir_movimento"] = false
	p["texto_escala"] = 1.30
	p["alto_contraste"] = true
	hud.aplicar_prefs(p)
	# Preferencias persistem (chaves opcionais, merge).
	HudEnxuto.guardar_prefs(p)
	var lidas := HudEnxuto.carregar_prefs()
	_ok("prefs_persistem", bool(lidas["alto_contraste"])
		and absf(float(lidas["texto_escala"]) - 1.30) < 0.01,
		str(lidas))
	print("HUD ENXUTO checks=", _checks, " falhas=", _falhas,
		" (VM/Xvfb, nao S24)")
	quit(1 if _falhas > 0 else 0)
