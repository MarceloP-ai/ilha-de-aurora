extends Node
## Novo HUD em produção — layout do protótipo do laboratório
## (laboratorio_visual/ui/hud_novo.gd + referencias/HudNovo.md,
## aprovado pelo Marcelo em 2026-12-11: "Pode aplicar o novo hud").
##
## O que o protótipo mudou e aqui se aplica:
## 1) Uma só barra superior (objetivo + relógio + calor + FPS,
##    gaps de 12 px) em vez de 5 pílulas flutuantes. As pílulas
##    são as MESMAS da produção (MissoesHUD, Relogio, CalorHUD,
##    MonitorFPS), reparentadas para dentro da barra — nenhum
##    sistema muda, só o invólucro. O retrato do Nino e a
##    cápsula de recursos saíram da barra por decisão do Marcelo
##    (2026-12-12: "Tira o rosto e os itens, deixa só objetivo e
##    relógio"); contagens e durabilidade vivem na Mochila.
## 2) Tocar numa pílula da barra abre a faixa de detalhe por
##    baixo da barra (texto completo do objetivo, FPS com o
##    pior quadro, etc.); tocar outra vez fecha.
## 3) Rotacionar escondido até ao modo posicionar — já era o
##    comportamento da produção (placement.gd), fica igual.
##
## Adaptações registadas (conflito com mudanças aprovadas depois
## do protótipo ou com a geometria real do jogo):
## - Calor: o protótipo mostrava-o sempre (demonstração); fica a
##   regra aprovada — só à noite e abaixo de 100 — dentro da
##   barra, com o lugar reservado para a barra não saltar.
## - FPS: continua opção das Configurações; desligado, o
##   lugar colapsa e a barra encolhe de 784 para 608 px
##   (pacote noite+HUD aprovado em 2026-12-17). Ligado, o
##   texto encurta para "N FPS · X ms" e o "pior" vive na
##   faixa de detalhe.
## - Objetivo 308 px (protótipo 360) com elipse: o texto
##   completo vive na faixa de detalhe.
## - Barra limpa 784x56 encostada à esquerda (2026-12-12): sem
##   retrato nem cápsula, a barra deixou de ser de largura total
##   e encolheu para o conteúdo (objetivo 308 + relógio 104 +
##   calor 148 + FPS 164, gaps de 12, margens de 12).
## - Secção POR PRIORIDADE do protótipo: aplicada em
##   2026-12-11 e ELIMINADA em 2026-12-12 por decisão do
##   Marcelo ("Vamos eliminar essa aba 'Por Prioridade'").
##   Objetivo e calor continuam na barra/faixa de detalhe e
##   os avisos (frio, missões) continuam por toast.
## - Joystick: sem zona/painel recolhível — o do protótipo era
##   demonstração; o real mantém tamanho e posição aprovados.
## - Título "Ilha de Aurora": sai do canto (não existe no
##   protótipo).
## - Configurações e Mochila (68 px) descem para baixo da barra
##   (96..164), à direita; a faixa de detalhe termina antes
##   deles para nunca os tapar.
## Estilos: só TemaBase.tres via IlhaGohud — nenhum StyleBoxFlat
## novo criado aqui além dos duplicados do tema.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const COR_CREME := Color(1.0, 0.97, 0.88)

var _main: Node = null
var _canvas: CanvasLayer = null
var _missions: Node = null
var _day_night: Node = null
var _warmth: Node = null
var _clima: Node = null

var _barra: PanelContainer = null
var _fila: HBoxContainer = null
var _pilulas: Array = []  # {no, inv, tamanho base}
var _escala_barra := 1.0
var _barra_personalizada := false
var _detalhe_painel: PanelContainer = null
var _detalhe_rotulo: Label = null
var _detalhe_aberto := ""
var _margens := Vector4.ZERO
var _fps_ligado := true
var _texto_escala := 1.0
var _lugar_fps: Control = null


func setup(main_node: Node, canvas: CanvasLayer, missions_node: Node, day_night_node: Node, warmth_node: Node, clima_node: Node = null) -> void:
	_main = main_node
	_canvas = canvas
	_missions = missions_node
	_day_night = day_night_node
	_warmth = warmth_node
	_clima = clima_node
	if _main != null and _main.has_method("is_fps_on"):
		_fps_ligado = bool(_main.call("is_fps_on"))
	_construir_barra()
	_construir_detalhe()
	_aplicar_fps()


# ---------- barra superior única ----------

func _construir_barra() -> void:
	_barra = PanelContainer.new()
	_barra.name = "BarraSuperior"
	# Barra limpa (2026-12-12): largura do conteúdo, encostada
	# à esquerda — objetivo 308 + relógio 104 + calor 148 +
	# FPS 164 + 3 gaps de 12 + margens de 12 = 784x56.
	# Sem FPS (Configurações): 608x56 (noite+HUD 2026-12-17).
	_barra.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_barra.offset_left = 12.0
	_barra.offset_top = 12.0
	_barra.offset_right = 12.0 + _largura_barra()
	_barra.offset_bottom = 68.0
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := IlhaGohud.hud_panel_style(20, 0.88)
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 6.0
	estilo.content_margin_bottom = 6.0
	_barra.add_theme_stylebox_override("panel", estilo)
	_canvas.add_child(_barra)
	var fila := HBoxContainer.new()
	_fila = fila
	fila.name = "FilaBarra"
	fila.add_theme_constant_override("separation", 12)
	fila.alignment = BoxContainer.ALIGNMENT_BEGIN
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(fila)
	# Rosto e itens fora (decisão do Marcelo, 2026-12-12): o
	# retrato e a cápsula de recursos escondem-se onde nascem —
	# contagens e durabilidade vivem na Mochila (Inventário).
	# Os nós ficam (os donos atualizam-nos sem erro), só não se
	# veem nem recebem toques.
	for nome_fora in ["RetratoNino", "RecursosHUD"]:
		var fora := _canvas.get_node_or_null(nome_fora) as Control
		if fora != null:
			fora.visible = false
			fora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ordem: objetivo, relógio, calor, FPS. Calor e FPS levam
	# invólucro com lugar reservado: escondidos (dia/calor
	# cheio/FPS desligado) a barra não salta.
	_mover_pilula("MissoesHUD", fila, Vector2(308, 44), "objetivo", false)
	_mover_pilula("Relogio", fila, Vector2(104, 44), "relogio", false)
	_mover_pilula("CalorHUD", fila, Vector2(148, 44), "calor", true)
	_mover_pilula("MonitorFPS", fila, Vector2(164, 44), "fps", true)
	_lugar_fps = fila.get_node_or_null("LugarMonitorFPS") as Control
	# Título flutuante sai (não existe no protótipo).
	var titulo := _canvas.get_node_or_null("Titulo") as Control
	if titulo != null:
		titulo.visible = false
	# A barra fica por baixo dos painéis (Mochila/caderno/
	# Configurações/dormir) e dos botões do arco: entra logo a
	# seguir a Titulo/Dica/Joystick na ordem do CanvasLayer.
	_canvas.move_child(_barra, 3)


func _mover_pilula(nome: String, fila: HBoxContainer, tamanho: Vector2, chave: String, reservar: bool) -> void:
	var pilula := _canvas.get_node_or_null(nome) as Control
	if pilula == null:
		push_error("HudNovo: pílula em falta no CanvasLayer: " + nome)
		return
	var pai: Control = fila
	if reservar:
		var inv := Control.new()
		inv.name = "Lugar" + nome
		inv.custom_minimum_size = tamanho
		inv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(inv)
		pai = inv
	pilula.reparent(pai, false)
	pilula.set_anchors_preset(Control.PRESET_FULL_RECT if reservar else Control.PRESET_TOP_LEFT)
	pilula.offset_left = 0.0
	pilula.offset_top = 0.0
	pilula.offset_right = 0.0
	pilula.offset_bottom = 0.0
	pilula.custom_minimum_size = tamanho
	pilula.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pilula.mouse_filter = Control.MOUSE_FILTER_STOP
	pilula.clip_contents = true
	_pilulas.append({"no": pilula, "inv": pai if reservar else null, "tamanho": tamanho})
	_ignorar_filhos(pilula)
	var c := chave
	pilula.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton:
			var mb := evento as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_tocar_pilula(c)
	)


func _ignorar_filhos(no: Node) -> void:
	for filho in no.get_children():
		if filho is Control:
			(filho as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignorar_filhos(filho)


func set_texto_escala(v: float) -> void:
	# Acessibilidade: a pilula do objetivo cresce com a fonte
	# para o texto nao elipsar a 115/130%.
	_texto_escala = clampf(v, 1.0, 1.30)
	_escalar_conteudo_barra()
	if _barra != null and not _barra_personalizada:
		_aplicar_margens()
	elif _barra != null:
		_barra.offset_right = _barra.offset_left \
			+ _largura_barra() * _escala_barra


func _largura_barra() -> float:
	# 784 com FPS, 608 sem (objetivo+relógio+calor+gaps+
	# margens). O calor mantém o lugar reservado (a barra
	# não salta entre dia/noite); só o FPS colapsa.
	var base := 784.0 if _fps_ligado else 608.0
	return base + 308.0 * (_texto_escala - 1.0)


func _aplicar_fps() -> void:
	if _lugar_fps != null:
		_lugar_fps.visible = _fps_ligado
	_escalar_conteudo_barra()
	if _barra != null:
		if _barra_personalizada:
			_barra.offset_right = _barra.offset_left \
				+ _largura_barra() * _escala_barra
		else:
			_aplicar_margens()


func _process(_delta: float) -> void:
	# O interruptor do FPS vive nas Configurações (main);
	# aqui só se acompanha a mudança para a barra encolher.
	if _main != null and _main.has_method("is_fps_on"):
		var ligado := bool(_main.call("is_fps_on"))
		if ligado != _fps_ligado:
			_fps_ligado = ligado
			_aplicar_fps()


# ---------- faixa de detalhe ----------

func _construir_detalhe() -> void:
	_detalhe_painel = PanelContainer.new()
	_detalhe_painel.name = "FaixaDetalhe"
	_detalhe_painel.visible = false
	_detalhe_painel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_detalhe_painel.offset_left = 12.0
	_detalhe_painel.offset_top = 96.0
	# Termina antes de Configurações/Mochila (coluna da direita).
	_detalhe_painel.offset_right = -188.0
	_detalhe_painel.offset_bottom = 132.0
	_detalhe_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := IlhaGohud.hud_panel_style(18, 0.92)
	estilo.content_margin_left = 16.0
	estilo.content_margin_right = 16.0
	estilo.content_margin_top = 4.0
	estilo.content_margin_bottom = 4.0
	_detalhe_painel.add_theme_stylebox_override("panel", estilo)
	_canvas.add_child(_detalhe_painel)
	_detalhe_rotulo = Label.new()
	_detalhe_rotulo.add_theme_font_size_override("font_size", 17)
	_detalhe_rotulo.add_theme_color_override("font_color", COR_CREME)
	_detalhe_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detalhe_rotulo.clip_contents = true
	_detalhe_rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detalhe_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detalhe_painel.add_child(_detalhe_rotulo)
	_canvas.move_child(_detalhe_painel, 4)


func _tocar_pilula(chave: String) -> void:
	if _main != null and _main.has_method("play_sound"):
		_main.call("play_sound", "click")
	if _detalhe_aberto == chave:
		_detalhe_painel.visible = false
		_detalhe_aberto = ""
		return
	_detalhe_rotulo.text = _texto_detalhe(chave)
	_detalhe_painel.visible = true
	_detalhe_aberto = chave


func _texto_detalhe(chave: String) -> String:
	match chave:
		"objetivo":
			var alvo := ""
			if _missions != null and _missions.has_method("texto_alvo_objetivo"):
				var t := String(_missions.call("texto_alvo_objetivo"))
				if t != "":
					alvo = " · Bússola: " + t
			if _missions != null and bool(_missions.call("is_done")):
				return "«A primeira noite» completa — primeira noite passada!" + alvo
			var passo := int(_missions.call("get_step_index")) if _missions != null else 0
			return "Passo %d de 5 — «A primeira noite» · %s%s" % [passo + 1, String(_missions.call("get_step_text")) if _missions != null else "", alvo]
		"relogio":
			var hora := float(_day_night.call("get_hour")) if _day_night != null else 8.0
			var fase := String(_day_night.call("get_phase_name")) if _day_night != null else ""
			var clima_txt := ""
			if _clima != null:
				clima_txt = " · %s, dia %d · %s" % [String(_clima.call("get_estacao_nome")), int(_clima.call("get_dia")) + 1, String(_clima.call("get_estado_nome"))]
			return "%s %02d:%02d%s · a noite chega às 21:00 — prepara a fogueira." % [fase, int(hora), int(fmod(hora, 1.0) * 60.0), clima_txt]
		"calor":
			var calor := float(_warmth.call("get_warmth")) if _warmth != null else 100.0
			return "Calor %d/100 · perto da fogueira ou do abrigo não arrefece." % int(round(calor))
		"fps":
			var stats: Dictionary = _main.call("get_fps_stats") if _main != null else {}
			var media := float(stats.get("avg_fps", 0.0))
			var ms := 1000.0 / maxf(media, 0.01)
			return "%d FPS · %.1f ms · pior %.0f ms · alvo 60 FPS · Mobile renderer." % [int(round(media)), ms, float(stats.get("worst_ms", 0.0))]
	return ""

# ---------- área segura ----------

func apply_safe_area(m: Vector4) -> void:
	_margens = m
	_aplicar_margens()


func _aplicar_margens() -> void:
	var m := _margens
	if _barra != null and not _barra_personalizada:
		# Tamanho escala com o editor de HUD; posição padrão
		# encostada à esquerda com as margens da área segura.
		_barra.offset_left = 12.0 + m.x
		_barra.offset_top = 12.0 + m.y
		_barra.offset_right = 12.0 + m.x \
			+ _largura_barra() * _escala_barra
		_barra.offset_bottom = 12.0 + m.y + 56.0 * _escala_barra
	_posicionar_detalhe()


func _posicionar_detalhe() -> void:
	# A faixa de detalhe vive por baixo da barra (segue-a quando
	# o editor de HUD a move/redimensiona) e termina antes de
	# Configurações/Mochila na posição aprovada.
	if _detalhe_painel == null or _barra == null:
		return
	var m := _margens
	var vp := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	var esquerda := _barra.offset_left
	var topo := _barra.offset_bottom + 28.0
	_detalhe_painel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_detalhe_painel.offset_left = esquerda
	_detalhe_painel.offset_top = topo
	_detalhe_painel.offset_right = minf(esquerda + 1080.0, vp.x - 188.0 - m.z)
	_detalhe_painel.offset_bottom = topo + 36.0


# ---------- editor de HUD (ui/editar_hud.gd) ----------

func aplicar_rect_barra(rect: Rect2, escala: float) -> void:
	# Posição/tamanho vindos do editor: a barra escala por
	# fontes e mínimos (nunca por scale, para o texto ficar
	# nítido) e o rect manda até Repor padrão.
	_barra_personalizada = true
	_escala_barra = clampf(escala, 0.75, 1.25)
	if _barra != null:
		_barra.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_barra.offset_left = rect.position.x
		_barra.offset_top = rect.position.y
		_barra.offset_right = rect.position.x + rect.size.x
		_barra.offset_bottom = rect.position.y + rect.size.y
		_barra.scale = Vector2.ONE
	_escalar_conteudo_barra()
	_posicionar_detalhe()


func repor_barra() -> void:
	_barra_personalizada = false
	_escala_barra = 1.0
	_escalar_conteudo_barra()
	_aplicar_margens()


func get_escala_barra() -> float:
	return _escala_barra


func _escalar_conteudo_barra() -> void:
	var s := _escala_barra
	if _fila != null:
		_fila.add_theme_constant_override("separation", int(round(12.0 * s)))
	if _barra != null:
		var estilo := _barra.get_theme_stylebox("panel") as StyleBoxFlat
		if estilo != null:
			# Margem lateral compensa o arredondamento inteiro
			# da separação: largura total exata (784 ou 608
			# sem FPS) vezes a escala.
			var sep := int(round(12.0 * s))
			var resto := 60.0 * s - 3.0 * sep if _fps_ligado \
				else 48.0 * s - 2.0 * sep
			var margem := maxf(4.0, resto * 0.5)
			estilo.content_margin_left = margem
			estilo.content_margin_right = margem
			estilo.content_margin_top = 6.0 * s
			estilo.content_margin_bottom = 6.0 * s
	for entrada in _pilulas:
		var tamanho: Vector2 = (entrada["tamanho"] as Vector2) * s
		if (entrada["no"] as Control).name == "MissoesHUD":
			tamanho.x += 308.0 * (_texto_escala - 1.0) * s
		(entrada["no"] as Control).custom_minimum_size = tamanho
		if entrada["inv"] != null:
			(entrada["inv"] as Control).custom_minimum_size = tamanho
		_escalar_filhos(entrada["no"], s)


func _escalar_filhos(no: Node, s: float) -> void:
	# Fontes e mínimos dos filhos das pílulas (rótulos, ícones,
	# GoBar do calor): base guardada em meta à primeira vez.
	for filho in no.get_children():
		if filho is Control:
			var c := filho as Control
			if not c.has_meta("ilha_hud_min_base"):
				c.set_meta("ilha_hud_min_base", c.custom_minimum_size)
			var min_base: Vector2 = c.get_meta("ilha_hud_min_base")
			if min_base != Vector2.ZERO:
				c.custom_minimum_size = min_base * s
			if c is Label:
				var rotulo := c as Label
				if not rotulo.has_meta("ilha_hud_fonte_base"):
					var fonte := rotulo.get_theme_font_size("font_size")
					rotulo.set_meta("ilha_hud_fonte_base", fonte if fonte > 0 else 16)
				rotulo.add_theme_font_size_override("font_size",
					maxi(10, int(round(float(rotulo.get_meta("ilha_hud_fonte_base")) * s))))
		_escalar_filhos(filho, s)


func set_detalhe_visivel(v: bool) -> void:
	# Com Mochila/caderno/Configurações abertos a faixa de
	# detalhe esconde-se (a barra fica por baixo do dim/moldura).
	if not v and _detalhe_painel != null:
		_detalhe_painel.visible = false
		_detalhe_aberto = ""


# ---------- API da sonda ----------

func get_resumo() -> Dictionary:
	return {
		"barra": _barra.get_global_rect() if _barra != null else Rect2(),
		"fps_ligado": _fps_ligado,
		"largura_barra": _largura_barra(),
		"detalhe_aberto": _detalhe_aberto,
		"detalhe_visivel": _detalhe_painel.visible if _detalhe_painel != null else false,
	}
