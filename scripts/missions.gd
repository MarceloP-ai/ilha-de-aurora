extends Node3D
## Missões — "A primeira noite" (prioridade 2).
## Cadeia de 5 passos, um de cada vez, só com o que já existe:
## destroços do cruzeiro, coleta acumulada, tocha, cama e dormir na cama
## (Opção C: o jogador escolhe a duração — até de manhã, 2h ou
## 4h — e o tempo passa depressa a 10x, com o Nino deitado).
## HUD: uma linha discreta por baixo dos contadores de recursos.
## Sem lista de missões, sem menu novo, sem nomes flutuantes.
## Sem Puff, sem combate, sem sobrevivência da noite (prioridades
## seguintes). Nova sessão (▶) recomeça a cadeia do passo 1.
## Regra: um passo só completa quando é o passo atual; se a
## condição de um passo posterior já estiver verdadeira (ex.: a
## tocha já foi criada antes do passo 3), ele completa logo que
## se torna o passo atual — não se salta passos por fora de ordem.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

const WRECKAGE_POS := Vector3(-6.5, 1.02, 19.0) # casco do cruzeiro, praia sul
const WRECKAGE_RADIUS := 3.2
const BED_RADIUS := 2.0
const COLLECT_GOAL := 3
const SLEEP_HOUR := 6.0
const FADE_OUT := 1.0
const FADE_IN := 1.2

# "text" é o texto completo (faixa de detalhe do HUD);
# "curto" é o da pílula da barra superior — pacote
# noite+HUD aprovado em 2026-12-17: os cinco cabem nos
# 308 px da pílula sem reticências (medidos na prévia:
# 199–265 px num rótulo de 274 px).
const STEPS: Array = [
	{"id": "destrocos", "text": "Chegar aos destroços do cruzeiro",
		"curto": "Chegar aos destroços"},
	{"id": "coletar", "text": "Coletar 3 recursos",
		"curto": "Coletar 3 recursos"},
	{"id": "tocha", "text": "Criar uma tocha no Livro de Sobrevivência",
		"curto": "Criar uma tocha no Livro"},
	{"id": "cama", "text": "Preparar a cabana — criar a cama de folhas",
		"curto": "Criar a cama de folhas"},
	{"id": "dormir", "text": "Passar a primeira noite — dormir na cama",
		"curto": "Dormir na cama"},
]

var _nino: Node3D = null
var _resources: Node = null
var _day_night: Node = null
var _step := 0
var _done := false
var _sleeping := false
var _sleep_pending := false
var _sleep_target_hours := 0.0
var _sleep_start_hour := 0.0
var _sleep_was_night := false
var _sleep_fade_t := 0.0
var _sleep_bed_pos := Vector3.ZERO
var _sleep_bed_rot := 0.0
var _placing := false
var _inventory_open := false

# Avanço rápido do tempo a dormir: 10x — o sol/lua e o céu
# movem-se depressa e vê-se o tempo a passar, sem salto instantâneo.
const SLEEP_TIME_SCALE := 10.0

var _hud_label: Label = null
var _hud_panel: PanelContainer = null
var _sleep_btn: BotaoCircular = null
var _fade: ColorRect = null
var _sleep_panel: Control = null


var _placement: Node = null
var _clima: Node = null
var _compass: Control = null
var _compass_arrow: Polygon2D = null
var _compass_dot: Polygon2D = null
var _compass_frame := 0


func setup(nino: Node3D, canvas: CanvasLayer, resources_node: Node, day_night_node: Node) -> void:
	_nino = nino
	_resources = resources_node
	_day_night = day_night_node
	_build_hud(canvas)


func set_clima(clima_node: Node) -> void:
	_clima = clima_node


func set_placement(p: Node) -> void:
	# Ligado pelo Main depois de criar o placement.gd: é ele
	# que sabe onde estão os adereços/construções/nós e escolhe
	# o lado livre da cama para o Nino acordar (ver find_wake_spot).
	_placement = p


func set_placing(v: bool) -> void:
	# A posicionar: não se dorme — o botão Dormir esconde-se e a
	# tecla Z não dispara o sono (placement.gd usa E/Esc).
	_placing = v
	if v:
		close_sleep_panel()


func set_inventory_open(v: bool) -> void:
	# Inventário aberto: não se dorme — o botão Dormir esconde-se.
	_inventory_open = v
	if v:
		close_sleep_panel()


func is_sleeping() -> bool:
	return _sleeping


func layout_action_buttons(m: Vector4) -> void:
	# Dormir no ARCO (lugar do Criar, à esquerda do Coletar):
	# Criar e Dormir nunca aparecem ao mesmo tempo no mesmo
	# lugar (um é perto da fogueira, o outro perto da cama).
	if _sleep_btn == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centers: Dictionary = IlhaGohud.arc_centers(vp, m)
	IlhaGohud.place_arc_button(_sleep_btn, centers["criar"], vp)


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: a pílula do objetivo vive na barra
	# superior do novo HUD (deslocada pelo hud_novo.gd); o botão
	# Dormir vai pelo arco, que já inclui as margens.
	layout_action_buttons(m)


func is_sleep_panel_open() -> bool:
	return _sleep_panel != null and _sleep_panel.visible


func get_step_index() -> int:
	return _step


func get_step_text() -> String:
	if _done:
		return "Primeira noite passada!"
	if _step >= 0 and _step < STEPS.size():
		return String(STEPS[_step]["text"])
	return ""


func get_step_text_curto() -> String:
	# Texto da pílula da barra (curto, sem reticências);
	# o completo continua em get_step_text (faixa detalhe).
	if _done:
		return "Primeira noite passada!"
	if _step >= 0 and _step < STEPS.size():
		return String(STEPS[_step].get("curto", STEPS[_step]["text"]))
	return ""


func is_done() -> bool:
	return _done


func get_save_data() -> Dictionary:
	return {"step": _step, "done": _done}


func apply_save_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	_step = clampi(int(d.get("step", 0)), 0, STEPS.size())
	_done = bool(d.get("done", false))
	_update_hud()
	_atualizar_bussola(true)


func _alvo_de_custo(cost: Dictionary, rotulo: String) -> Dictionary:
	if _resources == null:
		return {}
	var inv: Dictionary = _resources.get_inventory()
	for recurso in cost:
		if int(inv.get(recurso, 0)) < int(cost[recurso]):
			var fonte: Dictionary = _resources.fonte_mais_proxima(
				String(recurso))
			if not fonte.is_empty():
				fonte["rotulo"] = "%s para %s" % [
					String(fonte["rotulo"]), rotulo]
				return fonte
	return {}


func _alvo_seguro() -> Dictionary:
	if _nino == null:
		return {}
	var candidatos: Array = []
	if _placement != null:
		for info in _placement.get_shelter_infos():
			var c: Vector2 = info["pos"]
			candidatos.append({"pos": Vector3(c.x, _nino.position.y, c.y),
				"rotulo": "abrigo"})
		for fp in _placement.get_fire_positions():
			candidatos.append({"pos": fp, "rotulo": "fogueira"})
	if _resources != null:
		for bp in _resources.get_bed_positions():
			candidatos.append({"pos": bp, "rotulo": "cama"})
	var melhor := {}
	var melhor_dist := 1.0e9
	for c in candidatos:
		var dist := _horizontal_dist(_nino.position, c["pos"])
		if dist < melhor_dist:
			melhor_dist = dist
			melhor = c.duplicate()
			melhor["dist"] = dist
	return melhor


func alvo_objetivo() -> Dictionary:
	# Alvo espacial do passo atual para a bússola. Sem alvo
	# quando a ação é abrir o Livro/posicionar; depois da
	# primeira noite, ao entardecer/noite aponta segurança.
	if _nino == null:
		return {}
	var alvo := {}
	if _done:
		var hora := float(_day_night.get_hour()) \
			if _day_night != null else 12.0
		if hora >= 18.5 or hora < 6.0:
			alvo = _alvo_seguro()
			if not alvo.is_empty():
				alvo["rotulo"] = "segurança: " + String(alvo["rotulo"])
	elif _step == 0:
		alvo = {"pos": WRECKAGE_POS, "rotulo": "destroços"}
	elif _step == 1 and _resources != null:
		alvo = _resources.fonte_coleta_mais_proxima()
	elif _step == 2 and _resources != null:
		alvo = _alvo_de_custo(
			(_resources.get_recipe("tocha").get("cost", {}) as Dictionary),
			"a tocha")
	elif _step == 3 and _resources != null:
		var custo_cama: Dictionary = {}
		if _placement != null:
			custo_cama = _placement.get_cost("cama")
		alvo = _alvo_de_custo(custo_cama, "a cama")
	elif _step == 4:
		var cama := _nearest_bed_info()
		if not cama.is_empty():
			alvo = {"pos": cama["pos"], "rotulo": "cama"}
	if alvo.is_empty():
		return {}
	var rumo: Dictionary = _resources.rumo_ecra(
		_nino.position, alvo["pos"]) if _resources != null else {}
	alvo["dist"] = float(rumo.get("dist",
		_horizontal_dist(_nino.position, alvo["pos"])))
	alvo["angulo"] = float(rumo.get("angulo", 0.0))
	alvo["rumo"] = String(rumo.get("texto", ""))
	return alvo


func texto_alvo_objetivo() -> String:
	var alvo := alvo_objetivo()
	if alvo.is_empty():
		return ""
	if float(alvo["dist"]) <= 2.0:
		return "%s aqui" % String(alvo["rotulo"])
	return "%s a %.0f m, %s" % [String(alvo["rotulo"]),
		float(alvo["dist"]), String(alvo["rumo"])]


func _atualizar_bussola(forcar := false) -> void:
	if _compass_arrow == null:
		return
	# A procura da fonte é barata, mas não precisa de correr
	# a cada quadro: 4x/s chega para uma seta de orientação.
	_compass_frame += 1
	if not forcar and _compass_frame % 15 != 0:
		return
	var alvo := alvo_objetivo()
	var tem_alvo := not alvo.is_empty() and float(alvo["dist"]) > 2.0
	_compass_arrow.visible = tem_alvo
	if _compass_dot != null:
		_compass_dot.visible = not alvo.is_empty() and not tem_alvo
	if tem_alvo:
		_compass_arrow.rotation = float(alvo["angulo"])
	if _compass != null:
		# Sem recomputar o alvo: o tooltip usa o mesmo alvo
		# que acabou de orientar a seta.
		var dica := ""
		if not alvo.is_empty():
			dica = "%s aqui" % String(alvo["rotulo"]) \
				if float(alvo["dist"]) <= 2.0 else \
				"%s a %.0f m, %s" % [String(alvo["rotulo"]),
					float(alvo["dist"]), String(alvo["rumo"])]
		if _compass.tooltip_text != dica:
			_compass.tooltip_text = dica


func is_night() -> bool:
	if _day_night == null:
		return false
	var h: float = _day_night.get_hour()
	return h >= 21.0 or h < 5.0


func _nearest_bed_info() -> Dictionary:
	# A cama MAIS PRÓXIMA do Nino, com posição e rotação reais.
	# Sem camas, devolve {} — NUNCA uma posição inventada: o
	# fallback antigo (BED_POS) deixava o Nino "dormir" na relva
	# onde a cama ainda nem existia, que foi o bug da foto às 04:51.
	if _resources != null and _resources.has_method("get_nearest_bed_info"):
		return _resources.get_nearest_bed_info(_nino.position)
	return {}


func near_bed() -> bool:
	if _nino == null:
		return false
	var bed := _nearest_bed_info()
	if bed.is_empty():
		return false
	var bpos: Vector3 = bed["pos"]
	return _horizontal_dist(_nino.position, bpos) <= BED_RADIUS


func can_sleep() -> bool:
	# Dormir: perto de uma cama, a QUALQUER hora do dia — e nunca
	# deitado/a acordar/a colocar/com o inventário aberto. De dia
	# é só uma soneca (o painel explica); à noite é o sono completo.
	# Já não é só no passo 5 nem só à noite: a cama é um sítio
	# para descansar sempre que lá se chega.
	if _nino != null and _nino.has_method("is_busy") and _nino.is_busy():
		return false
	return not _sleeping and not _placing and not _inventory_open and near_bed()


func open_sleep_panel() -> bool:
	# Abrir o painel de duração do sono (em vez do salto direto
	# antigo): o jogador escolhe quanto tempo dorme.
	if not can_sleep():
		return false
	_build_sleep_panel_if_needed()
	_sleep_panel.visible = true
	return true


func close_sleep_panel() -> void:
	if _sleep_panel != null:
		_sleep_panel.visible = false


func try_sleep() -> bool:
	# Compatibilidade: o botão Dormir / tecla Z agora abrem o
	# painel de duração em vez de dormirem logo.
	return open_sleep_panel()


func _hours_until_morning() -> float:
	# Horas de jogo até às 06:00 (a próxima): se já passou das
	# 06:00, é até às 06:00 do dia seguinte.
	var h: float = _day_night.get_hour()
	var d: float = fmod(6.0 - h + 24.0, 24.0)
	if d < 0.5:
		d = 24.0
	return d


func _begin_sleep(target_hours: float) -> bool:
	# CORREÇÃO DO BUG "dorme fora da cama": antes, o Nino deitava-se
	# onde estava (até 2,0 da cama — na relva, fora do abrigo) e o
	# fallback BED_POS deixava-o dormir mesmo sem cama nenhuma.
	# Agora: só com uma cama REAL por perto, o Nino SOBE PARA A CAMA
	# primeiro (climb_into_bed: deslize de 0,7 s até ao lugar de
	# dormir, cabeça no travesseiro, corpo sobre a cama) e o avanço
	# rápido do tempo só começa quando ele já está deitado NA cama.
	if not can_sleep():
		return false
	var bed := _nearest_bed_info()
	if bed.is_empty():
		return false
	close_sleep_panel()
	_sleep_bed_pos = bed["pos"]
	_sleep_bed_rot = float(bed["rot"])
	_sleep_was_night = is_night()
	_sleep_target_hours = target_hours
	_sleep_btn.visible = false
	if _nino == null or not _nino.has_method("climb_into_bed"):
		return false
	if not bool(_nino.climb_into_bed(_sleep_bed_pos, _sleep_bed_rot)):
		return false
	_sleep_pending = true
	if _resources != null and _resources.has_method("play_sound"):
		_resources.play_sound("sleep")
	return true


func _panel_style() -> StyleBoxFlat:
	# PainelEscuro do TemaBase (preto 0.45, raio 10, margens 12/8).
	return IlhaGohud.estilo_box("PainelEscuro", "panel") as StyleBoxFlat


func _build_hud(canvas: CanvasLayer) -> void:
	# Linha do objetivo — uma pílula única com o objetivo atual,
	# logo por baixo dos chips de recursos (que ficam em 62..108).
	# Madeira escura com rebordo dourado, como o resto do HUD.
	var pill := IlhaGohud.hud_panel_style(18, 0.88)
	var panel := PanelContainer.new()
	panel.name = "MissoesHUD"
	_hud_panel = panel
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = 136.0
	# Largura 562 (era 604): o conteúdo máximo medido pede 539
	# (rótulo 505 no passo mais comprido + bússola 22 + separação
	# 8 + margens do estilo) — sobram 23 px de folga, sem cortar
	# nada e sem invadir o centro do ecrã (termina 62 px antes
	# do centro a 1280x720).
	panel.offset_right = 578.0
	panel.offset_bottom = 172.0
	panel.add_theme_stylebox_override("panel", pill)
	canvas.add_child(panel)
	var obj_row := HBoxContainer.new()
	obj_row.add_theme_constant_override("separation", 8)
	obj_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	panel.add_child(obj_row)
	var compass := Control.new()
	compass.name = "BussolaObjetivo"
	compass.custom_minimum_size = Vector2(26, 26)
	compass.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_row.add_child(compass)
	_compass = compass
	var fundo := Polygon2D.new()
	fundo.polygon = PackedVector2Array([
		Vector2(13, 1), Vector2(25, 13), Vector2(13, 25),
		Vector2(1, 13)])
	fundo.color = Color(0.16, 0.22, 0.30, 0.95)
	compass.add_child(fundo)
	_compass_arrow = Polygon2D.new()
	_compass_arrow.name = "SetaObjetivo"
	_compass_arrow.position = Vector2(13, 13)
	_compass_arrow.polygon = PackedVector2Array([
		Vector2(10, 0), Vector2(-7, -6), Vector2(-3, 0),
		Vector2(-7, 6)])
	_compass_arrow.color = Color(1.0, 0.78, 0.28)
	compass.add_child(_compass_arrow)
	_compass_dot = Polygon2D.new()
	_compass_dot.name = "PontoObjetivo"
	_compass_dot.position = Vector2(13, 13)
	_compass_dot.polygon = PackedVector2Array([
		Vector2(0, -5), Vector2(5, 0), Vector2(0, 5),
		Vector2(-5, 0)])
	_compass_dot.color = Color(0.55, 0.95, 0.55)
	_compass_dot.visible = false
	compass.add_child(_compass_dot)
	_hud_label = Label.new()
	# Novo HUD: objetivo curto na barra superior (308 px) com
	# elipse — o texto completo vive na faixa de detalhe
	# (ui/hud_novo.gd).
	_hud_label.add_theme_font_size_override("font_size", 16)
	_hud_label.custom_minimum_size = Vector2(0, 0)
	_hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_label.clip_contents = true
	# Sem reticências: o texto curto cabe (ver STEPS); se um
	# dia não couber, corta sem "..." (prévia noite+HUD).
	_hud_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR
	_hud_label.add_theme_color_override("font_color", Color(1, 1, 1))
	obj_row.add_child(_hud_label)
	_update_hud()
	# Botão Dormir (no arco, no lugar do Criar, à esquerda do
	# Coletar). A posição vem do arco (layout_action_buttons,
	# a partir do viewport real) — os offsets aqui são só um
	# ponto de partida para o _ready.
	_sleep_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_sleep_btn.name = "BotaoDormir"
	_sleep_btn.text = ""
	_sleep_btn.tooltip_text = "Dormir"
	_sleep_btn.focus_mode = Control.FOCUS_NONE
	_sleep_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_btn.custom_minimum_size = Vector2(68, 68)
	_sleep_btn.icone_nome = "dormir"
	_sleep_btn.acao_input = &"dormir"
	_sleep_btn.add_theme_font_size_override("font_size", 24)
	_sleep_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_sleep_btn.offset_left = -274.0
	_sleep_btn.offset_top = -288.0
	_sleep_btn.offset_right = -206.0
	_sleep_btn.offset_bottom = -220.0
	_sleep_btn.visible = false
	canvas.add_child(_sleep_btn)
	# Fade para o dormir: preto, opaco só durante o salto.
	_fade = ColorRect.new()
	_fade.name = "FadeDormir"
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate = Color(1, 1, 1, 0)
	canvas.add_child(_fade)
	_build_sleep_panel_if_needed()


func _build_sleep_panel_if_needed() -> void:
	# Painel de duração do sono: o jogador escolhe quanto tempo
	# dorme. O tempo passa depressa (10x) e VÊ-SE a mudar — sem
	# salto instantâneo, exceto o "Até de manhã", que também
	# avança depressa até às 06:00.
	if _sleep_panel != null:
		return
	var canvas: CanvasLayer = _fade.get_parent() as CanvasLayer
	_sleep_panel = Control.new()
	_sleep_panel.name = "PainelDormir"
	_sleep_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_panel.visible = false
	canvas.add_child(_sleep_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_panel.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 420)
	var style := IlhaGohud.hud_panel_style(14, 0.97)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "Dormir"
	title.add_theme_font_size_override("font_size", 28)
	v.add_child(title)
	var sub := Label.new()
	sub.text = "O Nino deita-se na cama e o tempo passa depressa (10x).\nDe dia é uma soneca; à noite, o sono completa a missão."
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	v.add_child(sub)
	var opt_morning := Button.new()
	opt_morning.text = "Até de manhã (06:00)"
	opt_morning.custom_minimum_size = Vector2(500, 56)
	opt_morning.add_theme_font_size_override("font_size", 20)
	ThemedButtons.style_button(opt_morning, "wood", "dormir")
	opt_morning.pressed.connect(_on_sleep_choice.bind(-1.0))
	v.add_child(opt_morning)
	var opt_2h := Button.new()
	opt_2h.text = "Dormir 2 horas"
	opt_2h.custom_minimum_size = Vector2(500, 56)
	opt_2h.add_theme_font_size_override("font_size", 20)
	ThemedButtons.style_button(opt_2h, "wood", "dormir")
	opt_2h.pressed.connect(_on_sleep_choice.bind(2.0))
	v.add_child(opt_2h)
	var opt_4h := Button.new()
	opt_4h.text = "Dormir 4 horas"
	opt_4h.custom_minimum_size = Vector2(500, 56)
	opt_4h.add_theme_font_size_override("font_size", 20)
	ThemedButtons.style_button(opt_4h, "wood", "dormir")
	opt_4h.pressed.connect(_on_sleep_choice.bind(4.0))
	v.add_child(opt_4h)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancelar"
	cancel_btn.custom_minimum_size = Vector2(200, 56)
	cancel_btn.add_theme_font_size_override("font_size", 20)
	ThemedButtons.style_button(cancel_btn, "dark", "cancelar")
	cancel_btn.pressed.connect(close_sleep_panel)
	v.add_child(cancel_btn)


func _on_sleep_choice(hours: float) -> void:
	# -1 = até de manhã (06:00, a próxima); 2/4 = horas de jogo.
	if hours < 0.0:
		_begin_sleep(_hours_until_morning())
	else:
		_begin_sleep(hours)


func _update_hud() -> void:
	if _hud_label == null:
		return
	# Chamado a cada quadro: so escreve o rotulo quando o
	# texto muda (escrever igual redesenha o HUD).
	var texto := ""
	if _done:
		texto = "✓ Primeira noite passada!"
	elif _step == 1:
		var total: int = _resources.get_total_collected() if _resources != null else 0
		texto = "Objetivo: Coletar 3 recursos (%d/%d)" % [mini(total, COLLECT_GOAL), COLLECT_GOAL]
	else:
		texto = "Objetivo: " + get_step_text_curto()
	if _hud_label.text != texto:
		_hud_label.text = texto
	_atualizar_bussola()


func _complete_step() -> void:
	# Passos 1..4 (o 5 completa-se no fim do dormir).
	_step += 1
	if _step >= STEPS.size():
		_step = STEPS.size()
		_done = true
	if _resources != null:
		_resources.show_toast("Objetivo cumprido!")
	_update_hud()
	_atualizar_bussola(true)


func _horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _check_current_step() -> void:
	if _done or _step >= STEPS.size():
		return
	var sid: String = STEPS[_step]["id"]
	match sid:
		"destrocos":
			if _horizontal_dist(_nino.position, WRECKAGE_POS) <= WRECKAGE_RADIUS:
				_complete_step()
		"coletar":
			if _resources != null and _resources.get_total_collected() >= COLLECT_GOAL:
				_complete_step()
		"tocha":
			if _resources != null and _resources.has_torch():
				_complete_step()
		"cama":
			if _resources != null and _resources.bed_built():
				_complete_step()
		"dormir":
			pass


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	# Um só caminho: a ação do InputMap — o toque no botão
	# circular simula-a e o teclado dispara-a.
	if event.is_action_pressed("cancelar") and is_sleep_panel_open():
		close_sleep_panel()
	elif event.is_action_pressed("dormir"):
		if is_sleep_panel_open():
			close_sleep_panel()
		else:
			try_sleep()


func _process(delta: float) -> void:
	if _sleep_pending:
		# A subir para a cama: o avanço rápido do tempo só começa
		# quando o Nino já está deitado NA cama (is_sleeping). Se
		# a subida falhar/cancelar, volta ao normal sem dormir.
		if _nino != null and _nino.has_method("is_sleeping") and _nino.is_sleeping():
			_sleep_pending = false
			_sleeping = true
			_sleep_start_hour = _day_night.get_hour()
			_sleep_fade_t = 0.0
			# O ciclo passa a andar a 10x: o tempo passa depressa e
			# VÊ-SE o sol/lua e o céu a mudarem — sem salto instantâneo.
			if _day_night != null and _day_night.has_method("set_time_scale"):
				_day_night.set_time_scale(SLEEP_TIME_SCALE)
		elif _nino == null or not (_nino.has_method("is_going_to_bed") and _nino.is_going_to_bed()):
			_sleep_pending = false
		return
	if _sleeping:
		# Sono com avanço rápido: o ciclo anda a 10x e o ecrã fica
		# só ligeiramente escurecido (alfa 0,45), para se VER o
		# sol/lua e o céu a mudarem. Horas decorridas desde o
		# início do sono (com volta das 24h).
		_sleep_fade_t += delta
		var dim: float = minf(_sleep_fade_t / 0.5, 1.0) * 0.45
		_fade.modulate = Color(1, 1, 1, dim)
		var elapsed: float = fmod(_day_night.get_hour() - _sleep_start_hour + 24.0, 24.0)
		# Sem tolerância negativa aqui: com -0,02 o sono acabava
		# às 05:58 e a regra "acabar às 06:00" falhava (a missão
		# não completava). Sem ela, o fim cai em [alvo, alvo+0,02].
		if elapsed >= _sleep_target_hours:
			# Fim do sono: o tempo volta ao normal, o ecrã clareia
			# e o Nino levanta-se devagar da cama (~1,5 s).
			if _day_night != null and _day_night.has_method("set_time_scale"):
				_day_night.set_time_scale(1.0)
			_fade.modulate = Color(1, 1, 1, 0)
			_sleeping = false
			var end_hour: float = _day_night.get_hour()
			# Missão passo 5: completa-se se o sono COMEÇOU à noite
			# e ACABOU de manhã (06:00–12:00) — uma soneca de 2h ao
			# meio-dia ou de 2h às 22:00 (acaba à meia-noite) NÃO
			# completa. "Até de manhã" à noite acaba às 06:00.
			if _step == 4 and _sleep_was_night and end_hour >= 6.0 and end_hour < 12.0:
				_step = STEPS.size()
				_done = true
				_update_hud()
				if _resources != null:
					_resources.show_toast("Primeira noite passada!")
					if _clima != null and _clima.has_method("get_resumo_amanhecer"):
						_resources.show_toast(
							_clima.get_resumo_amanhecer())
			else:
				if _resources != null:
					_resources.show_toast("Acordaste às %02d:%02d" % [int(end_hour), int((end_hour - int(end_hour)) * 60.0)])
					if end_hour >= 5.5 and end_hour < 12.0 \
							and _clima != null \
							and _clima.has_method("get_resumo_amanhecer"):
						_resources.show_toast(
							_clima.get_resumo_amanhecer())
			if _nino != null and _nino.has_method("wake_up_to"):
				# Acordar AO LADO da cama, num sítio LIVRE: o
				# placement.gd testa os 4 lados da cama e escolhe
				# o primeiro sem pedra/arbusto/nó/construção —
				# antes era sempre o lado +Z, e se lá estivesse
				# a Pedra3 (2,4) o Nino acordava EM CIMA dela,
				# a flutuar a y=1,5 (topo da pedra).
				var wake_spot: Vector3
				if _placement != null and _placement.has_method("find_wake_spot"):
					wake_spot = _placement.find_wake_spot(_sleep_bed_pos, _sleep_bed_rot)
				else:
					var side := Vector3(sin(_sleep_bed_rot), 0.0, cos(_sleep_bed_rot))
					wake_spot = Vector3(_sleep_bed_pos.x, _sleep_bed_pos.y, _sleep_bed_pos.z) + side * 1.0
				_nino.wake_up_to(wake_spot)
		# Nino parado enquanto dorme: o _physics_process do Main
		# continua a chamar move com o input — anula-se aqui.
		if _nino != null:
			_nino.move(Vector2.ZERO, delta)
		return
	_check_current_step()
	_update_hud()
	# Botão Dormir: perto da cama, a qualquer hora do dia.
	# A posicionar, com a Mochila aberta ou com o painel de sono
	# aberto, não aparece. A pílula do objetivo continua visível
	# por baixo do dim da Mochila, como o resto da barra.
	var crafting_open := _resources != null and _resources.has_method("is_crafting_open") and bool(_resources.is_crafting_open())
	if _hud_panel != null:
		_hud_panel.visible = not crafting_open
	if _sleep_btn != null:
		_sleep_btn.visible = not _placing and not _inventory_open and not crafting_open and not is_sleep_panel_open() and can_sleep()
