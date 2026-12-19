extends Node3D
const Terreno := preload("res://scripts/terreno_migracao.gd")
## Sobrevivência leve da noite — Opção B (aprovada pelo Marcelo).
## Só à noite (21:00–05:00) e só ACORDADO: um medidor de calor
## 0–100 que cai ~100 em 60 s longe do calor e enche em ~10–15 s
## perto dele. De dia nada muda; a dormir na cama a noite salta
## sem punição, como hoje. Calor = fogueiras COLOCADAS (alcance
## da luz à noite: 9,5 no Nv 0, até 12,5 no Nv 3 — o nível da
## fogueira forte aumenta o alcance das fogueiras reais), tocha na
## mão (alcance 4,5, enche mais devagar) e dentro de um abrigo
## COLOCADO (lugar seguro). 6C: a fogueira original não existe
## (a 6B removeu-a da praia) — o ponto herdado (15,5) e o abrigo
## fantasma (8,-5) JÁ NÃO aquecem nem contam para nada; só
## construções reais contam. HUD discreta: ícone de chama/floco +
## barrinha fina (GoBar, como a de durabilidade) ao lado da
## pílula do objetivo, só à noite e só com calor < 100. A 25 ou
## menos: aviso + o Nino treme (só animação). Opção B, calor 0
## por mais ~10 s: o Nino DESMAIA de leve e acorda no abrigo às
## 06:00, como se tivesse dormido — reutiliza o sono que já
## existe (deitar/levantar da cama). NADA se perde: sem morte,
## sem HP, sem fome, sem combustível, sem inimigos, sem Puff.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const WARMTH_MAX := 100.0
# Longe do calor: 100 em 60 s — dá para atravessar a ilha, mas
# não para ficar parado no escuro a noite toda.
const DRAIN_PER_SEC := 100.0 / 60.0
# Perto da fogueira / dentro do abrigo: 100 em ~12 s.
const REFILL_FIRE_PER_SEC := 100.0 / 12.0
# Só com a tocha na mão: 100 em ~25 s — dá para explorar à noite,
# mas enche mais devagar do que parado na fogueira.
const REFILL_TORCH_PER_SEC := 100.0 / 25.0
const TORCH_RANGE := 4.5
const COLD_WARN_AT := 25.0
# Opção B: calor 0 por mais ~10 s e ele desmaia.
const FAINT_DELAY := 10.0
# Tempos do desmaio: deitar devagar, fade, acordar no abrigo.
const FAINT_LIE_WAIT := 0.9
const FAINT_FADE_OUT := 1.0
const FAINT_FADE_IN := 1.2
# Interior da Cabana (retangulo rodado): metade 1,9 x 1,65.
# A Tenda traz o seu interior_half em get_shelter_infos().
const SHELTER_HALF := Vector2(1.9, 1.65)

var _nino: Node3D = null
var _resources: Node = null
var _day_night: Node = null
var _missions: Node = null
var _placement: Node = null
var _main: Node = null
var _clima: Node = null
var _protecao_frio := 1.0

var _warmth := 100.0
var _zero_t := 0.0
var _cold_warned := false
var _was_night := false
var _aviso_entardecer_feito := false
# Desmaio: 0 = nada, 1 = a deitar, 2 = fade para preto,
# 3 = a acordar no abrigo (fade de volta).
var _faint_state := 0
var _faint_t := 0.0

var _hud_panel: PanelContainer = null
var _warm_bar: GoBar = null
var _warm_label: Label = null
var _icon_wrap: Control = null
var _icon_kind := ""
var _fade: ColorRect = null


func setup(nino: Node3D, canvas: CanvasLayer, resources_node: Node, day_night_node: Node, missions_node: Node, placement_node: Node, main_node: Node) -> void:
	_nino = nino
	_resources = resources_node
	_day_night = day_night_node
	_missions = missions_node
	_placement = placement_node
	_main = main_node
	_build_hud(canvas)
	_fade = ColorRect.new()
	_fade.name = "FadeDesmaio"
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate = Color(1, 1, 1, 0)
	canvas.add_child(_fade)


func get_warmth() -> float:
	return _warmth


func set_clima(clima: Node) -> void:
	_clima = clima


func set_protecao_frio(f: float) -> void:
	# Armadura/escudo viking: dreno do frio multiplicado.
	_protecao_frio = clampf(f, 0.3, 1.0)


func get_protecao_frio() -> float:
	return _protecao_frio


func _rain_intensity() -> float:
	if _clima != null and _clima.has_method("get_intensidade"):
		return float(_clima.get_intensidade())
	return 0.0


func is_sheltered_now() -> bool:
	return _nino != null and _inside_any_shelter(_nino.position)


func is_night() -> bool:
	if _day_night == null:
		return false
	var h: float = _day_night.get_hour()
	return h >= 21.0 or h < 5.0


func is_fainting() -> bool:
	return _faint_state != 0


func is_near_heat() -> bool:
	return _heat_rate() > 0.0


func get_heat_rate() -> float:
	return _heat_rate()


func get_zero_time() -> float:
	return _zero_t


func debug_set_warmth(v: float) -> void:
	_warmth = clampf(v, 0.0, WARMTH_MAX)
	if _warmth > 0.0:
		_zero_t = 0.0
	# Marcar a noite como já começada: senão o próximo quadro
	# via o anoitecer e repunha o calor em 100 — o que apagava
	# o valor carregado de um save noturno (save_game.gd).
	_was_night = is_night()


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: a pílula do calor vive na barra
	# superior do novo HUD (deslocada pelo hud_novo.gd).
	pass


func _horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _inside_shelter(p: Vector3, s: Dictionary) -> bool:
	# Dentro do retângulo do abrigo, rodado com ele: local x/z
	# a partir do centro, com a rotação inversa (rot em graus).
	var c: Vector2 = s["pos"]
	var rot: float = deg_to_rad(float(s["rot"]))
	var dx: float = p.x - c.x
	var dz: float = p.z - c.y
	var lx: float = dx * cos(rot) - dz * sin(rot)
	var lz: float = dx * sin(rot) + dz * cos(rot)
	var half: Vector2 = s.get("interior_half", SHELTER_HALF)
	return absf(lx) <= half.x and absf(lz) <= half.y


func _inside_any_shelter(p: Vector3) -> bool:
	if _placement == null or not _placement.has_method("get_shelter_infos"):
		return false
	for s in _placement.get_shelter_infos():
		if _inside_shelter(p, s):
			return true
	return false


func _heat_rate() -> float:
	# > 0 = a aquecer (taxa por segundo); 0 = longe do calor.
	# A fogueira ganha primeiro (enche mais depressa que a tocha).
	if _nino == null or _resources == null:
		return 0.0
	var p: Vector3 = _nino.position
	# 6C: só fogueiras REAIS colocadas aquecem — o ponto herdado
	# da fogueira original (15,5) é um ponto vazio e já não conta.
	# O alcance é o da luz à noite (9,5 no Nv 0 até 12,5 no Nv 3);
	# o nível da fogueira forte aumenta-o para as fogueiras reais.
	var fire_range := 9.5
	if _day_night != null and _day_night.has_method("get_fire_range"):
		fire_range = float(_day_night.get_fire_range())
	var chuva := _rain_intensity()
	var abrigado := _inside_any_shelter(p)
	if _placement != null and _placement.has_method("get_fire_positions"):
		for fp in _placement.get_fire_positions():
			if _horizontal_dist(p, fp) <= fire_range:
				# Fogueira descoberta rende menos na chuva, mas
				# continua aquecendo: sem softlock nas missões.
				var fogo_abrigado := _inside_any_shelter(fp)
				var fator := 1.0 if fogo_abrigado else 1.0 - chuva * 0.55
				return REFILL_FIRE_PER_SEC * fator
	# Dentro de um abrigo REAL colocado: lugar seguro, mesmo que
	# a fogueira tenha sido movida para longe (o abrigo, por si,
	# aquece). Abrigos fantasmas (nó nulo) são filtrados em
	# placement.gd — não chegam aqui.
	if abrigado:
		return REFILL_FIRE_PER_SEC
	# Tocha na mão: luz própria (alcance 4,5), enche mais devagar.
	if _resources.has_method("is_torch_equipped") and bool(_resources.is_torch_equipped()):
		return REFILL_TORCH_PER_SEC * (1.0 - chuva * 0.35)
	return 0.0


func _blocked() -> bool:
	# Menus / posicionamento / painéis abertos: o frio congela
	# (não cai nem conta para o desmaio) — o jogador está a ler,
	# não a jogar. O sono do missions também congela (ver _process).
	if _placement != null and _placement.has_method("is_placing") and bool(_placement.is_placing()):
		return true
	if _resources != null and _resources.has_method("is_crafting_open") and bool(_resources.is_crafting_open()):
		return true
	if _main != null and _main.has_method("is_inventory_open") and bool(_main.is_inventory_open()):
		return true
	if _main != null and _main.has_method("is_settings_open") and bool(_main.is_settings_open()):
		return true
	if _missions != null and _missions.has_method("is_sleep_panel_open") and bool(_missions.is_sleep_panel_open()):
		return true
	return false


func _set_shiver(v: bool) -> void:
	if _nino != null and _nino.has_method("set_shivering"):
		_nino.set_shivering(v)


func _build_hud(canvas: CanvasLayer) -> void:
	# Pílula do calor — madeira escura com rebordo dourado, como
	# as outras pílulas do HUD. Novo HUD: vive na barra superior
	# (148x44, lugar reservado) com ícone + barra 72 + número,
	# como no protótipo; só aparece à noite e abaixo de 100.
	var pill := IlhaGohud.hud_panel_style(18, 0.88)
	var panel := PanelContainer.new()
	panel.name = "CalorHUD"
	_hud_panel = panel
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = 180.0
	panel.offset_right = 164.0
	panel.offset_bottom = 216.0
	panel.add_theme_stylebox_override("panel", pill)
	panel.visible = false
	canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(row)
	_icon_wrap = Control.new()
	_icon_wrap.custom_minimum_size = Vector2(22, 22)
	_icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon_wrap)
	_set_icon("fogueira")
	_warm_bar = GoBar.new()
	_warm_bar.label_text = ""
	_warm_bar.readout = GoBar.Readout.NONE
	_warm_bar.thickness = 5
	_warm_bar.segments = 0
	_warm_bar.ink = Color(1.0, 0.55, 0.15)
	_warm_bar.custom_minimum_size = Vector2(72, 6)
	_warm_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_warm_bar.set_values(_warmth, WARMTH_MAX, false)
	row.add_child(_warm_bar)
	_warm_label = Label.new()
	_warm_label.text = "100"
	_warm_label.add_theme_font_size_override("font_size", 16)
	_warm_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_warm_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_warm_label)


func _set_icon(kind: String) -> void:
	# Ícone desenhado do jogo: chama quando está quente, floco
	# de neve quando está frio (<= 25). Só redesenha ao mudar.
	if kind == _icon_kind or _icon_wrap == null:
		return
	_icon_kind = kind
	for child in _icon_wrap.get_children():
		child.queue_free()
	if kind == "floco":
		# Floco: _draw_icon resolve a textura (icone_frio.png)
		# e só desenha as três barras cruzadas se não houver.
		ThemedButtons._draw_icon(_icon_wrap, "floco", Vector2(0, 0), 22.0)
	else:
		ThemedButtons._draw_icon(_icon_wrap, "fogueira", Vector2(0, 0), 22.0)


func _update_hud() -> void:
	if _hud_panel == null:
		return
	# Só à noite, só com calor < 100, só acordado e sem painéis:
	# de dia some, com calor cheio some, a dormir some (o sono
	# salta a noite), com o caderno/inventário/configurações some.
	var show := is_night() and _warmth < 99.5 and _faint_state == 0
	if _missions != null and _missions.has_method("is_sleeping") and bool(_missions.is_sleeping()):
		show = false
	if _blocked():
		show = false
	_hud_panel.visible = show
	if not show:
		return
	_set_icon("floco" if _warmth <= COLD_WARN_AT else "fogueira")
	if _warm_bar != null:
		# A cor vai de laranja (quente) a azul-gelo (frio).
		_warm_bar.ink = Color(1.0, 0.55, 0.15).lerp(Color(0.40, 0.65, 1.0), 1.0 - _warmth / WARMTH_MAX)
		_warm_bar.alert = _warmth <= COLD_WARN_AT
		_warm_bar.set_values(_warmth, WARMTH_MAX)
		if _warm_label != null:
			_warm_label.text = str(int(round(_warmth)))


func start_faint_lobo() -> void:
	# Captura do lobo noturno: mesmo desmaio leve, acordar
	# de manhã sem perder itens (lobo_noturno.gd).
	if _faint_state != 0:
		return
	_start_faint("O lobo alcançou o Nino…")


func _start_faint(mensagem: String = "O Nino desmaiou de frio…") -> void:
	# Opção B: calor 0 por ~10 s — desmaio leve. O Nino deita-se
	# devagar onde caiu (reutiliza o deitar do sono), o ecrã
	# escurece e ele acorda no abrigo às 06:00. Nada se perde.
	_faint_state = 1
	_faint_t = 0.0
	_set_shiver(false)
	if _nino != null and _nino.has_method("lie_down_for_sleep"):
		_nino.lie_down_for_sleep()
	if _resources != null:
		_resources.play_sound("faint")
		_resources.vibrate(150)
		_resources.show_toast(mensagem)


func _faint_wake_spot() -> Vector3:
	# Acordar NO ABRIGO: de preferência ao lado de uma cama que
	# esteja DENTRO de um abrigo real colocado (mesma regra do
	# acordar do sono: lado +Z da cama, a 1,0 do centro); senão,
	# no centro do abrigo real mais próximo; sem abrigos reais
	# (o original não existe desde a 6B), no spawn.
	if _resources != null and _resources.has_method("get_bed_positions"):
		for bp in _resources.get_bed_positions():
			var bpos: Vector3 = bp
			if _inside_any_shelter(bpos):
				var info: Dictionary = _resources.get_nearest_bed_info(bpos)
				if not info.is_empty():
					# Corredor do abrigo (Cabana/Tenda) via placement.
					if _placement != null and _placement.has_method("find_wake_spot"):
						return _placement.find_wake_spot(bpos, float(info["rot"]))
					var rot: float = float(info["rot"])
					var side := Vector3(sin(rot), 0.0, cos(rot))
					return Vector3(bpos.x, bpos.y, bpos.z) + side * 1.0
	if _placement != null and _placement.has_method("get_shelter_infos"):
		var best := Vector3.ZERO
		var best_d := 1.0e9
		for s in _placement.get_shelter_infos():
			var c: Vector2 = s["pos"]
			var d := Vector2(_nino.position.x - c.x, _nino.position.z - c.y).length()
			if d < best_d:
				best_d = d
				best = Vector3(c.x, Terreno.altura(c.x, c.y), c.y)
		if best_d < 1.0e8:
			return best
	return Terreno.posicao_spawn()


func _update_faint(delta: float) -> void:
	# Máquina de estados do desmaio (o _process normal fica em
	# pausa enquanto ela corre — o frio não cai a desmaiar).
	_faint_t += delta
	match _faint_state:
		1:
			# A deitar devagar onde caiu (0,9 s), ecrã ainda claro.
			if _faint_t >= FAINT_LIE_WAIT:
				_faint_state = 2
				_faint_t = 0.0
		2:
			# Fade para preto (1,0 s); no fim, teleportar (ecrã
			# preto), pôr as 06:00 e acordar no abrigo.
			if _fade != null:
				_fade.modulate = Color(1, 1, 1, clampf(_faint_t / FAINT_FADE_OUT, 0.0, 1.0))
			if _faint_t >= FAINT_FADE_OUT:
				var spot := _faint_wake_spot()
				if _nino != null:
					_nino.position = spot
				if _day_night != null and _day_night.has_method("set_time_of_day"):
					_day_night.set_time_of_day(6.0)
				_warmth = WARMTH_MAX
				_zero_t = 0.0
				_cold_warned = false
				_was_night = false
				if _nino != null and _nino.has_method("wake_up_to"):
					_nino.wake_up_to(spot)
				_faint_state = 3
				_faint_t = 0.0
		3:
			# Fade de volta (1,2 s) enquanto ele se levanta no
			# abrigo (~1,5 s); só termina quando já está de pé.
			if _fade != null:
				_fade.modulate = Color(1, 1, 1, 1.0 - clampf(_faint_t / FAINT_FADE_IN, 0.0, 1.0))
			if _faint_t >= 1.8:
				_faint_state = 0
				_faint_t = 0.0
				if _fade != null:
					_fade.modulate = Color(1, 1, 1, 0)
				if _resources != null:
					_resources.show_toast("Acordaste no abrigo às 06:00")
	_update_hud()


func _verificar_aviso_entardecer() -> void:
	# Preparação antes da punição: uma vez por entardecer,
	# entre 18:30 e 20:59, diz exatamente o que falta para a
	# noite (abrigo/fogueira/tocha/cama) e o risco do clima.
	if _day_night == null or _resources == null:
		return
	var hora := float(_day_night.get_hour())
	if hora >= 6.0 and hora < 12.0:
		_aviso_entardecer_feito = false
		return
	if _aviso_entardecer_feito or hora < 18.5 or hora >= 21.0:
		return
	if _blocked() or (_missions != null and _missions.is_sleeping()):
		return
	_aviso_entardecer_feito = true
	var faltas: Array[String] = []
	var tem_abrigo: bool = _placement != null \
		and not _placement.get_shelter_infos().is_empty()
	var tem_fogueira: bool = _placement != null \
		and not _placement.get_fire_positions().is_empty()
	if not tem_abrigo:
		faltas.append("abrigo")
	if not tem_fogueira:
		faltas.append("fogueira")
	if not _resources.has_torch():
		faltas.append("tocha")
	if not _resources.bed_built():
		faltas.append("cama")
	var previsao := ""
	if _clima != null and _clima.has_method("get_previsao_texto"):
		previsao = String(_clima.get_previsao_texto())
	if faltas.is_empty():
		if previsao.contains("tempestade") \
				or previsao.contains("chuva"):
			_resources.show_toast(
				"Noite preparada · %s. Fica perto do abrigo." % previsao)
		return
	var texto := "A noite vem aí: falta %s." % ", ".join(faltas)
	if previsao != "":
		texto += " Clima: %s." % previsao
	_resources.show_toast(texto)


func _process(delta: float) -> void:
	if _faint_state != 0:
		_update_faint(delta)
		return
	if _day_night == null or _nino == null:
		return
	_verificar_aviso_entardecer()
	var night := is_night()
	if not night:
		# De dia: calor sempre cheio — nada muda, nada cai.
		if _was_night:
			_warmth = WARMTH_MAX
			_zero_t = 0.0
			_cold_warned = false
		_was_night = false
		_set_shiver(false)
		_update_hud()
		return
	if not _was_night:
		# Ao anoitecer, o calor começa em 100.
		_warmth = WARMTH_MAX
		_zero_t = 0.0
		_cold_warned = false
	_was_night = true
	# A dormir na cama (o sono salta a noite), a subir para a
	# cama, com menus/painéis abertos ou a colocar: o frio congela
	# — não cai, não conta para o desmaio, não há punição no sono.
	if _blocked():
		_update_hud()
		return
	if _missions != null and _missions.has_method("is_sleeping") and bool(_missions.is_sleeping()):
		_update_hud()
		return
	if _nino.has_method("is_sleeping") and bool(_nino.is_sleeping()):
		_update_hud()
		return
	if _nino.has_method("is_going_to_bed") and bool(_nino.is_going_to_bed()):
		_update_hud()
		return
	var rate := _heat_rate()
	if rate > 0.0:
		_warmth = minf(WARMTH_MAX, _warmth + rate * delta)
		_zero_t = 0.0
	else:
		# Chuva sem abrigo esfria mais rápido; inverno soma um
		# pouco. Com tocha/fogueira/abrigo o ritmo continua justo.
		var dreno := 1.0 + _rain_intensity() * 0.60
		if _clima != null and _clima.has_method("get_estacao") \
				and int(_clima.get_estacao()) == 3:
			dreno += 0.15
		_warmth = maxf(0.0, _warmth - DRAIN_PER_SEC * dreno * _protecao_frio * delta)
	if _warmth <= 0.0:
		_zero_t += delta
		if _zero_t >= FAINT_DELAY:
			_start_faint()
	elif _warmth <= COLD_WARN_AT:
		if not _cold_warned:
			_cold_warned = true
			if _resources != null:
				_resources.show_toast("Está frio — volta para a fogueira")
	if _warmth > 40.0:
		_cold_warned = false
	_set_shiver(_warmth <= COLD_WARN_AT and _warmth > 0.0)
	_update_hud()
