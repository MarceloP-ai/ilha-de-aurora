extends Node
## Novo HUD em produção — layout do protótipo do laboratório
## (laboratorio_visual/ui/hud_novo.gd + referencias/HudNovo.md,
## aprovado pelo Marcelo em 2026-12-11: "Pode aplicar o novo hud").
##
## O que o protótipo mudou e aqui se aplica:
## 1) Uma só barra superior (retrato 64 + cápsula + objetivo +
##    relógio + calor + FPS, gaps de 12 px) em vez de 5 pílulas
##    flutuantes. As pílulas são as MESMAS da produção
##    (RecursosHUD, MissoesHUD, Relogio, CalorHUD, MonitorFPS,
##    RetratoNino), reparentadas para dentro da barra — nenhum
##    sistema muda, só o invólucro.
## 2) Tocar numa pílula da barra abre a faixa de detalhe por
##    baixo da barra (texto completo do objetivo, FPS com o
##    pior quadro, etc.); tocar outra vez fecha.
## 3) Secção POR PRIORIDADE à esquerda, recolhível: cartões
##    Alta/Média/Baixa e pílulas Todas/Recursos/Ações/Sistema
##    filtram a lista; cada linha expande o detalhe e mostra
##    toast. A lista é GERADA dos sistemas reais (missões,
##    calor, recursos, ferramentas, posicionamento, livro,
##    FPS) e atualiza 1x por segundo quando muda.
## 4) Rotacionar escondido até ao modo posicionar — já era o
##    comportamento da produção (placement.gd), fica igual.
##
## Adaptações registadas (conflito com mudanças aprovadas depois
## do protótipo ou com a geometria real do jogo):
## - Calor: o protótipo mostrava-o sempre (demonstração); fica a
##   regra aprovada — só à noite e abaixo de 100 — dentro da
##   barra, com o lugar reservado para a barra não saltar.
## - FPS: idem, lugar reservado quando desligado nas
##   Configurações; o texto da barra encurta para "N FPS · X ms"
##   e o "pior" vive na faixa de detalhe e na lista.
## - Cápsula 372 px (protótipo 360): o chip da ferramenta real
##   tem nome + barra de durabilidade, não só o número.
## - Objetivo 308 px (protótipo 360) com elipse: o texto
##   completo vive na faixa de detalhe e na lista.
## - Painel de prioridades 144..440 (protótipo 144..476): o
##   joystick real (240x240) começa aos 448 px, não aos 484 da
##   zona de demonstração.
## - Joystick: sem zona/painel recolhível — o do protótipo era
##   demonstração; o real mantém tamanho e posição aprovados.
## - Título "Ilha de Aurora": sai do canto (não existe no
##   protótipo); vive no detalhe do retrato.
## - Configurações e Mochila (68 px) descem para baixo da barra
##   (96..164), à direita; a faixa de detalhe termina antes
##   deles para nunca os tapar.
## Estilos: só TemaBase.tres via IlhaGohud — nenhum StyleBoxFlat
## novo criado aqui além dos duplicados do tema.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const NOMES_PRIORIDADE := ["Alta", "Média", "Baixa"]
const CORES_PRIORIDADE := [Color(1.0, 0.45, 0.30), Color(1.0, 0.85, 0.35), Color(0.45, 0.75, 0.30)]
const COR_CREME := Color(1.0, 0.97, 0.88)
const ICONES := {
	"coletar": "icone_coletar.png",
	"criar": "icone_criar.png",
	"mochila": "icone_mochila.png",
	"sol": "icone_sol_dia.png",
	"lua": "icone_lua.png",
	"calor": "icone_calor.png",
	"frio": "icone_frio.png",
	"tocha": "icone_tocha.png",
	"luz": "icone_luz.png",
	"machado": "icone_machado.png",
	"picareta": "icone_picareta.png",
	"facao": "icone_facao.png",
	"pa": "icone_pa.png",
	"dormir": "icone_dormir.png",
}

var _main: Node = null
var _canvas: CanvasLayer = null
var _resources: Node = null
var _tools: Node = null
var _missions: Node = null
var _day_night: Node = null
var _warmth: Node = null
var _placement: Node = null
var _livro: Node = null

var _barra: PanelContainer = null
var _detalhe_painel: PanelContainer = null
var _detalhe_rotulo: Label = null
var _detalhe_aberto := ""
var _painel_prioridade: PanelContainer = null
var _corpo_prioridade: VBoxContainer = null
var _cabecalho_prioridade: Button = null
var _lista: VBoxContainer = null
var _cartoes: Array[Button] = []
var _filtros: Array[Button] = []
var _linhas: Array = [] # {item, caixa, botao, detalhe}
var _itens: Array = []
var _assinatura := ""
var _filtro_prioridade := -1
var _filtro_categoria := "Todas"
var _recolhido := false
var _tempo_refresh := 0.0
var _margens := Vector4.ZERO


func setup(main_node: Node, canvas: CanvasLayer, resources_node: Node, tools_node: Node, missions_node: Node, day_night_node: Node, warmth_node: Node, placement_node: Node, livro_node: Node) -> void:
	_main = main_node
	_canvas = canvas
	_resources = resources_node
	_tools = tools_node
	_missions = missions_node
	_day_night = day_night_node
	_warmth = warmth_node
	_placement = placement_node
	_livro = livro_node
	_construir_barra()
	_construir_detalhe()
	_construir_prioridade()
	_atualizar_itens(true)


# ---------- barra superior única ----------

func _construir_barra() -> void:
	_barra = PanelContainer.new()
	_barra.name = "BarraSuperior"
	_barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_barra.offset_left = 12.0
	_barra.offset_top = 12.0
	_barra.offset_right = -12.0
	_barra.offset_bottom = 88.0
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := IlhaGohud.hud_panel_style(20, 0.88)
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 6.0
	estilo.content_margin_bottom = 6.0
	_barra.add_theme_stylebox_override("panel", estilo)
	_canvas.add_child(_barra)
	var fila := HBoxContainer.new()
	fila.name = "FilaBarra"
	fila.add_theme_constant_override("separation", 12)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(fila)
	# Ordem do protótipo: retrato, cápsula, objetivo, relógio,
	# calor, FPS. Calor e FPS levam invólucro com lugar
	# reservado: escondidos (dia/calor cheio/FPS desligado) a
	# barra não salta.
	_mover_pilula("RetratoNino", fila, Vector2(64, 64), "retrato", false)
	_mover_pilula("RecursosHUD", fila, Vector2(372, 44), "capsula", false)
	_mover_pilula("MissoesHUD", fila, Vector2(308, 36), "objetivo", false)
	_mover_pilula("Relogio", fila, Vector2(104, 44), "relogio", false)
	_mover_pilula("CalorHUD", fila, Vector2(148, 44), "calor", true)
	_mover_pilula("MonitorFPS", fila, Vector2(164, 44), "fps", true)
	# Título flutuante sai (não existe no protótipo); o nome do
	# jogo vive no detalhe do retrato.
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
	# O desenho do retrato transborda o círculo (camisa por
	# baixo); dentro da barra isso lia-se fora dela.
	pilula.clip_contents = true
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
		"retrato":
			return "Ilha de Aurora — Nino, 19 anos, acorda na praia depois do acidente de avião."
		"capsula":
			var inv: Dictionary = _resources.call("get_inventory") if _resources != null else {}
			var ferramenta := "Mãos"
			if _tools != null and String(_tools.call("get_equipped")) != "":
				ferramenta = "%s (%d)" % [String(_tools.call("get_tool_name", _tools.call("get_equipped"))), int(_tools.call("get_durability", _tools.call("get_equipped")))]
			return "Madeira %d · Folhas %d · Pedra %d · Sucata %d · Minério %d · Ferramenta: %s" % [
				int(inv.get("madeira", 0)), int(inv.get("folhas", 0)), int(inv.get("pedra", 0)),
				int(inv.get("sucata", 0)), int(inv.get("minerio", 0)), ferramenta]
		"objetivo":
			if _missions != null and bool(_missions.call("is_done")):
				return "«A primeira noite» completa — primeira noite passada!"
			var passo := int(_missions.call("get_step_index")) if _missions != null else 0
			return "Passo %d de 5 — «A primeira noite» · %s" % [passo + 1, String(_missions.call("get_step_text")) if _missions != null else ""]
		"relogio":
			var hora := float(_day_night.call("get_hour")) if _day_night != null else 8.0
			var fase := String(_day_night.call("get_phase_name")) if _day_night != null else ""
			return "%s %02d:%02d · a noite chega às 21:00 — prepara a fogueira." % [fase, int(hora), int(fmod(hora, 1.0) * 60.0)]
		"calor":
			var calor := float(_warmth.call("get_warmth")) if _warmth != null else 100.0
			return "Calor %d/100 · perto da fogueira ou do abrigo não arrefece." % int(round(calor))
		"fps":
			var stats: Dictionary = _main.call("get_fps_stats") if _main != null else {}
			var media := float(stats.get("avg_fps", 0.0))
			var ms := 1000.0 / maxf(media, 0.01)
			return "%d FPS · %.1f ms · pior %.0f ms · alvo 60 FPS · Mobile renderer." % [int(round(media)), ms, float(stats.get("worst_ms", 0.0))]
	return ""


# ---------- secção POR PRIORIDADE ----------

func _botao_pilula(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", COR_CREME)
	b.add_theme_color_override("font_hover_color", COR_CREME)
	b.add_theme_color_override("font_pressed_color", COR_CREME)
	b.add_theme_stylebox_override("normal", IlhaGohud.estilo_box("PanelContainer", "panel"))
	b.add_theme_stylebox_override("hover", IlhaGohud.estilo_box("Button", "hover"))
	b.add_theme_stylebox_override("pressed", IlhaGohud.estilo_box("Button", "pressed"))
	b.add_theme_stylebox_override("disabled", IlhaGohud.estilo_box("Button", "disabled"))
	return b


func _construir_prioridade() -> void:
	_painel_prioridade = PanelContainer.new()
	_painel_prioridade.name = "PainelPrioridade"
	_painel_prioridade.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_painel_prioridade.offset_left = 12.0
	_painel_prioridade.offset_top = 144.0
	_painel_prioridade.offset_right = 432.0
	_painel_prioridade.offset_bottom = 440.0
	var estilo := IlhaGohud.hud_panel_style(20, 0.88)
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 10.0
	estilo.content_margin_bottom = 10.0
	_painel_prioridade.add_theme_stylebox_override("panel", estilo)
	_canvas.add_child(_painel_prioridade)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_painel_prioridade.add_child(pv)
	_cabecalho_prioridade = Button.new()
	_cabecalho_prioridade.name = "CabecalhoPrioridade"
	_cabecalho_prioridade.text = "▼ POR PRIORIDADE"
	_cabecalho_prioridade.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cabecalho_prioridade.focus_mode = Control.FOCUS_NONE
	_cabecalho_prioridade.custom_minimum_size = Vector2(0, 40)
	_cabecalho_prioridade.add_theme_font_size_override("font_size", 17)
	_cabecalho_prioridade.add_theme_color_override("font_color", COR_CREME)
	_cabecalho_prioridade.add_theme_color_override("font_hover_color", COR_CREME)
	_cabecalho_prioridade.add_theme_color_override("font_pressed_color", COR_CREME)
	_cabecalho_prioridade.add_theme_stylebox_override("normal", IlhaGohud.estilo_box("Button", "normal"))
	_cabecalho_prioridade.add_theme_stylebox_override("hover", IlhaGohud.estilo_box("Button", "hover"))
	_cabecalho_prioridade.add_theme_stylebox_override("pressed", IlhaGohud.estilo_box("Button", "pressed"))
	_cabecalho_prioridade.pressed.connect(_alternar_recolhido)
	pv.add_child(_cabecalho_prioridade)
	_corpo_prioridade = VBoxContainer.new()
	_corpo_prioridade.add_theme_constant_override("separation", 8)
	pv.add_child(_corpo_prioridade)
	var cartoes := HBoxContainer.new()
	cartoes.add_theme_constant_override("separation", 8)
	_corpo_prioridade.add_child(cartoes)
	for p in range(3):
		var cartao := _botao_pilula(NOMES_PRIORIDADE[p])
		cartao.name = "Prioridade" + NOMES_PRIORIDADE[p]
		cartao.custom_minimum_size = Vector2(124, 48)
		var pp := p
		cartao.pressed.connect(func() -> void:
			_filtro_prioridade = pp if _filtro_prioridade != pp else -1
			_aplicar_filtro()
			_toast("Prioridade %s" % NOMES_PRIORIDADE[pp] if _filtro_prioridade >= 0 else "Todas as prioridades")
		)
		cartoes.add_child(cartao)
		_cartoes.append(cartao)
	var filtros := HBoxContainer.new()
	filtros.add_theme_constant_override("separation", 8)
	_corpo_prioridade.add_child(filtros)
	for cat in ["Todas", "Recursos", "Ações", "Sistema"]:
		var pilula := _botao_pilula(cat)
		pilula.name = "Filtro" + cat
		pilula.custom_minimum_size = Vector2(90, 36)
		var cc: String = cat
		pilula.pressed.connect(func() -> void:
			_filtro_categoria = cc
			_aplicar_filtro()
			_toast("Categoria: " + cc)
		)
		filtros.add_child(pilula)
		_filtros.append(pilula)
	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemPrioridade"
	rolagem.custom_minimum_size = Vector2(0, 110)
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_corpo_prioridade.add_child(rolagem)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 6)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)
	_canvas.move_child(_painel_prioridade, 5)


func _alternar_recolhido() -> void:
	_recolhido = not _recolhido
	_corpo_prioridade.visible = not _recolhido
	_cabecalho_prioridade.text = ("▶ " if _recolhido else "▼ ") + "POR PRIORIDADE"
	_aplicar_margens()


func _toast(texto: String) -> void:
	if _resources != null and _resources.has_method("show_toast"):
		_resources.call("show_toast", texto)


func _icone(nome: String, lado: float) -> TextureRect:
	var tr := TextureRect.new()
	var ficheiro := String(ICONES.get(nome, "icone_coletar.png"))
	tr.texture = load("res://ui/icons/" + ficheiro) as Texture2D
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _reconstruir_lista() -> void:
	var expandido := ""
	for linha in _linhas:
		if (linha["detalhe"] as Control).visible:
			expandido = String((linha["item"] as Dictionary)["titulo"])
	for filho in _lista.get_children():
		filho.queue_free()
	_linhas.clear()
	for item in _itens:
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 0)
		_lista.add_child(caixa)
		var linha := Button.new()
		linha.focus_mode = Control.FOCUS_NONE
		linha.custom_minimum_size = Vector2(0, 44)
		linha.add_theme_stylebox_override("normal", IlhaGohud.estilo_box("Button", "normal"))
		linha.add_theme_stylebox_override("hover", IlhaGohud.estilo_box("Button", "hover"))
		linha.add_theme_stylebox_override("pressed", IlhaGohud.estilo_box("Button", "pressed"))
		caixa.add_child(linha)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 8.0
		hb.offset_right = -8.0
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(hb)
		hb.add_child(_icone(String(item["icone"]), 28.0))
		var t := Label.new()
		t.text = String(item["titulo"])
		t.add_theme_font_size_override("font_size", 16)
		t.add_theme_color_override("font_color", COR_CREME)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.clip_contents = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(t)
		var selo := Label.new()
		selo.text = String(NOMES_PRIORIDADE[int(item["prioridade"])]).to_upper()
		selo.custom_minimum_size = Vector2(44, 0)
		selo.add_theme_font_size_override("font_size", 14)
		selo.add_theme_color_override("font_color", CORES_PRIORIDADE[int(item["prioridade"])])
		selo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(selo)
		var detalhe := Label.new()
		detalhe.text = String(item["detalhe"])
		detalhe.add_theme_font_size_override("font_size", 15)
		detalhe.add_theme_color_override("font_color", COR_CREME)
		detalhe.visible = String(item["titulo"]) == expandido
		detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detalhe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_child(detalhe)
		_linhas.append({"item": item, "caixa": caixa, "botao": linha, "detalhe": detalhe})
		var titulo_item := String(item["titulo"])
		linha.pressed.connect(func() -> void:
			detalhe.visible = not detalhe.visible
			_toast(titulo_item)
		)
	_aplicar_filtro()
	_atualizar_cartoes()


func _atualizar_cartoes() -> void:
	for p in range(3):
		var n := 0
		for item in _itens:
			if int(item["prioridade"]) == p:
				n += 1
		_cartoes[p].text = "%s (%d)" % [NOMES_PRIORIDADE[p], n]


func _aplicar_filtro() -> void:
	for linha in _linhas:
		var item: Dictionary = linha["item"]
		var ok_p := _filtro_prioridade < 0 or int(item["prioridade"]) == _filtro_prioridade
		var ok_c := _filtro_categoria == "Todas" or String(item["categoria"]) == _filtro_categoria
		(linha["caixa"] as Control).visible = ok_p and ok_c
		if not (ok_p and ok_c):
			(linha["detalhe"] as Control).visible = false


# ---------- itens gerados dos sistemas reais ----------

func _process(delta: float) -> void:
	_tempo_refresh += delta
	if _tempo_refresh >= 1.0:
		_tempo_refresh = 0.0
		_atualizar_itens(false)


func _atualizar_itens(forcar: bool) -> void:
	var novos := _gerar_itens()
	var assinatura := str(novos)
	if not forcar and assinatura == _assinatura:
		return
	_assinatura = assinatura
	_itens = novos
	_reconstruir_lista()


func _gerar_itens() -> Array:
	var itens: Array = []
	var inv: Dictionary = _resources.call("get_inventory") if _resources != null else {}
	# Calor (só à noite e abaixo de 100, como a pílula).
	if _warmth != null and bool(_warmth.call("is_night")):
		var calor := float(_warmth.call("get_warmth"))
		if calor < 99.5:
			itens.append({
				"titulo": "Calor baixo — volta à fogueira" if calor <= 25.0 else "Calor da noite: %d" % int(round(calor)),
				"prioridade": 0 if calor <= 25.0 else 1,
				"categoria": "Sistema",
				"icone": "frio" if calor <= 25.0 else "calor",
				"detalhe": "Calor %d/100 · a fogueira aquece num raio de 9,5 m à noite." % int(round(calor)),
			})
	# Objetivo atual das missões.
	if _missions != null and not bool(_missions.call("is_done")):
		itens.append({
			"titulo": "Objetivo: " + String(_missions.call("get_step_text")),
			"prioridade": 0,
			"categoria": "Ações",
			"icone": "coletar",
			"detalhe": "Passo %d de 5 — «A primeira noite»." % (int(_missions.call("get_step_index")) + 1),
		})
	# Tocha por criar.
	if _resources != null and not bool(_resources.call("has_torch")):
		itens.append({
			"titulo": "Tocha por criar",
			"prioridade": 0,
			"categoria": "Recursos",
			"icone": "tocha",
			"detalhe": "No Livro de Sobrevivência: 2 madeira + 1 folhas — tens %d madeira e %d folhas." % [int(inv.get("madeira", 0)), int(inv.get("folhas", 0))],
		})
	# Durabilidade da ferramenta equipada.
	if _tools != null and String(_tools.call("get_equipped")) != "":
		var tid := String(_tools.call("get_equipped"))
		var dur := int(_tools.call("get_durability", tid))
		itens.append({
			"titulo": "Durabilidade do %s: %d" % [String(_tools.call("get_tool_name", tid)).to_lower(), dur],
			"prioridade": 0 if dur <= 25 else 1,
			"categoria": "Recursos",
			"icone": tid,
			"detalhe": "Reparar custa 2 madeira + 1 minério.",
		})
	# Cabana por construir.
	if _placement != null and int(_placement.call("get_placed_count", "abrigo")) == 0:
		itens.append({
			"titulo": "Cabana por construir",
			"prioridade": 1,
			"categoria": "Ações",
			"icone": "cabana",
			"detalhe": "No Livro de Sobrevivência: 6 madeira + 4 folhas · posiciona-a em terra firme.",
		})
	# Livro da Luz / puzzle das tochas.
	if _livro != null:
		if not bool(_livro.call("habilidade_desbloqueada")):
			itens.append({
				"titulo": "Livro da Luz no templo",
				"prioridade": 1,
				"categoria": "Ações",
				"icone": "luz",
				"detalhe": "Sobre o altar das ruínas, a leste da ponte — desbloqueia a Luz.",
			})
		elif not bool(_livro.call("puzzle_resolvido")):
			itens.append({
				"titulo": "Puzzle das tochas: passo %d/3" % int(_livro.call("passo_puzzle")),
				"prioridade": 1,
				"categoria": "Ações",
				"icone": "luz",
				"detalhe": "Com a Luz ligada, segue as pegadas: Sol, Lua, Estrela.",
			})
		else:
			itens.append({
				"titulo": "Barreira da caverna aberta",
				"prioridade": 2,
				"categoria": "Ações",
				"icone": "luz",
				"detalhe": "Puzzle das tochas resolvido — a caverna está acessível.",
			})
	# Noite / dormir.
	if _day_night != null:
		var hora := float(_day_night.call("get_hour"))
		if hora >= 6.0 and hora < 21.0:
			itens.append({
				"titulo": "Noite às 21:00",
				"prioridade": 1,
				"categoria": "Sistema",
				"icone": "lua",
				"detalhe": "Agora são %02d:%02d — prepara a fogueira antes do anoitecer." % [int(hora), int(fmod(hora, 1.0) * 60.0)],
			})
		else:
			itens.append({
				"titulo": "Noite — dorme na cama",
				"prioridade": 1,
				"categoria": "Sistema",
				"icone": "dormir",
				"detalhe": "Perto da cama de folhas aparece o botão Dormir.",
			})
	# FPS.
	if _main != null:
		var stats: Dictionary = _main.call("get_fps_stats")
		itens.append({
			"titulo": "FPS %d" % int(round(float(stats.get("avg_fps", 0.0)))),
			"prioridade": 2,
			"categoria": "Sistema",
			"icone": "sol",
			"detalhe": "Alvo 60 FPS · pior quadro %.0f ms · Mobile renderer." % float(stats.get("worst_ms", 0.0)),
		})
	# Mochila.
	var total := 0
	for chave in inv:
		total += int(inv[chave])
	var ferramentas := 0
	if _tools != null:
		ferramentas = (_tools.call("get_owned_ids") as Array).size()
	itens.append({
		"titulo": "Mochila: %d itens" % (total + ferramentas),
		"prioridade": 2,
		"categoria": "Recursos",
		"icone": "mochila",
		"detalhe": "Recursos %d · Ferramentas %d." % [total, ferramentas],
	})
	# Ordenar por prioridade, mantendo a ordem dentro de cada uma.
	var ordenados: Array = []
	for p in range(3):
		for item in itens:
			if int(item["prioridade"]) == p:
				ordenados.append(item)
	return ordenados


# ---------- área segura ----------

func apply_safe_area(m: Vector4) -> void:
	_margens = m
	_aplicar_margens()


func _aplicar_margens() -> void:
	var m := _margens
	if _barra != null:
		_barra.offset_left = 12.0 + m.x
		_barra.offset_top = 12.0 + m.y
		_barra.offset_right = -12.0 - m.z
		_barra.offset_bottom = 88.0 + m.y
	if _detalhe_painel != null:
		_detalhe_painel.offset_left = 12.0 + m.x
		_detalhe_painel.offset_top = 96.0 + m.y
		_detalhe_painel.offset_right = -188.0 - m.z
		_detalhe_painel.offset_bottom = 132.0 + m.y
	if _painel_prioridade != null:
		_painel_prioridade.offset_left = 12.0 + m.x
		_painel_prioridade.offset_top = 144.0 + m.y
		_painel_prioridade.offset_right = 432.0 + m.x
		_painel_prioridade.offset_bottom = (208.0 if _recolhido else 440.0) + m.y


func set_painel_prioridade_visivel(v: bool) -> void:
	# Com Mochila/caderno/Configurações abertos o painel e a
	# faixa de detalhe escondem-se (a barra fica por baixo do
	# dim/moldura) — sem toques de filtro atrás dos painéis.
	if _painel_prioridade != null:
		_painel_prioridade.visible = v
	if not v and _detalhe_painel != null:
		_detalhe_painel.visible = false
		_detalhe_aberto = ""


# ---------- API da sonda ----------

func itens_visiveis() -> int:
	var n := 0
	for linha in _linhas:
		if (linha["caixa"] as Control).visible:
			n += 1
	return n


func get_resumo() -> Dictionary:
	return {
		"barra": _barra.get_global_rect() if _barra != null else Rect2(),
		"prioridade": _painel_prioridade.get_global_rect() if _painel_prioridade != null else Rect2(),
		"detalhe_aberto": _detalhe_aberto,
		"detalhe_visivel": _detalhe_painel.visible if _detalhe_painel != null else false,
		"recolhido": _recolhido,
		"itens_total": _itens.size(),
		"itens_visiveis": itens_visiveis(),
		"filtro_prioridade": _filtro_prioridade,
		"filtro_categoria": _filtro_categoria,
		"titulos": _itens.map(func(i: Dictionary) -> String: return String(i["titulo"])),
	}
