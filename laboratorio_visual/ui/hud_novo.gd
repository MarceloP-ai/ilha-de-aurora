extends Control
## Protótipo do novo HUD — Ilha de Aurora (laboratório).
## Redesign visual/interativo do HUD atual, sem mudar a informação:
## os mesmos contadores, os mesmos botões, a mesma paleta.
## Ferramenta que mais se destaca: Theme + StyleBoxFlat — UM tema
## reutilizável (laboratorio_visual/ui/TemaBase.tres) comanda TODOS
## os painéis e botões. Nenhum StyleBoxFlat é criado aqui: cada
## estilo vem de get_theme_stylebox() do TemaBase.tres.
## O que muda face ao HUD atual (valores lidos de
## ui/ilha_gohud.gd, ui/themed_buttons.gd, ui/botao_circular.gd,
## scripts/main.gd e scripts/resources.gd):
## 1) Uma só barra superior (retrato 64 + cápsula + objetivo +
##    relógio + calor + FPS — as mesmas medidas do jogo, compactadas
##    para caberem numa barra: cápsula 450x44 -> 360x44, objetivo
##    562x36 -> 360x36, texto completo na faixa de detalhe) em vez
##    de 5 pílulas flutuantes com offsets absolutos e estilo por código.
## 2) Secção "POR PRIORIDADE": Alta/Média/Baixa clicáveis que
##    filtram a lista; antes tudo tinha o mesmo peso visual.
## 3) Todas as secções são clicáveis e recolhíveis (cabeçalho
##    com seta); antes as pílulas eram só de leitura.
## 4) Pílulas de filtro por categoria (Todas/Recursos/Ações/
##    Sistema) clicáveis; antes não havia filtro nenhum.
## 5) Cada linha da lista expande o detalhe ao toque e mostra
##    um toast; antes era preciso abrir o caderno/Mochila.
## O arco de ações mantém a geometria aprovada (raio 175 px,
## Rotacionar a 260 px / 67,5°) e a estrutura Button +
## TextureRect "Icone" (TextureButton não desenha styleboxes
## sem textura — item 6). Ícones: as 25 texturas reais de
## res://ui/icons/ (referência, sem cópias).

const ICONES := {
	"madeira": "icone_recurso_madeira.png",
	"folhas": "icone_recurso_folhas.png",
	"pedra": "icone_recurso_pedra.png",
	"sucata": "icone_recurso_sucata.png",
	"minerio": "icone_recurso_minerio.png",
	"tocha": "icone_tocha.png",
	"machado": "icone_machado.png",
	"coletar": "icone_coletar.png",
	"criar": "icone_criar.png",
	"pular": "icone_pular.png",
	"agachar": "icone_agachar.png",
	"rotacionar": "icone_rotacionar.png",
	"mochila": "icone_mochila.png",
	"sol": "icone_sol_dia.png",
	"lua": "icone_lua.png",
	"calor": "icone_calor.png",
	"config": "icone_config.png",
	"dormir": "icone_dormir.png",
}

# Lista de prioridades: a MESMA informação do HUD atual, agrupada.
# prioridade: 0=Alta, 1=Média, 2=Baixa. categoria: Recursos/Ações/Sistema.
const ITENS := [
	{"titulo": "Calor baixo — volta à fogueira", "prioridade": 0, "categoria": "Sistema", "icone": "calor", "detalhe": "Calor 62/100 · a fogueira aquece num raio de 9,5 m à noite."},
	{"titulo": "Objetivo: chegar aos destroços", "prioridade": 0, "categoria": "Ações", "icone": "coletar", "detalhe": "Passo 1 de 5 — «A primeira noite» · faltam 8 m até (-9, 2)."},
	{"titulo": "Tocha por criar", "prioridade": 0, "categoria": "Recursos", "icone": "tocha", "detalhe": "2 madeira + 1 sucata — tens 12 madeira e 2 sucata."},
	{"titulo": "Durabilidade do machado: 62", "prioridade": 1, "categoria": "Recursos", "icone": "machado", "detalhe": "Reparar custa 2 madeira + 1 minério."},
	{"titulo": "Abrigo por construir", "prioridade": 1, "categoria": "Ações", "icone": "criar", "detalhe": "6 madeira + 4 folhas · coloca-o em terra firme."},
	{"titulo": "Noite às 21:00", "prioridade": 1, "categoria": "Sistema", "icone": "lua", "detalhe": "Prepara a fogueira antes do anoitecer."},
	{"titulo": "FPS 60", "prioridade": 2, "categoria": "Sistema", "icone": "sol", "detalhe": "Alvo 60 FPS · Mobile renderer."},
	{"titulo": "Mochila: 12 itens", "prioridade": 2, "categoria": "Recursos", "icone": "mochila", "detalhe": "Recursos 7 · Ferramentas 5."},
]

const NOMES_PRIORIDADE := ["Alta", "Média", "Baixa"]
const CORES_PRIORIDADE := [Color(1.0, 0.45, 0.30), Color(1.0, 0.85, 0.35), Color(0.45, 0.75, 0.30)]

var _filtro_prioridade := -1 # -1 = todas
var _filtro_categoria := "Todas"
var _toast_token := 0
var _detalhe_aberto := ""

var _painel_prioridade: PanelContainer
var _corpo_prioridade: VBoxContainer
var _lista: VBoxContainer
var _rolagem: ScrollContainer
var _toast_painel: PanelContainer
var _toast_rotulo: Label
var _detalhe_painel: PanelContainer
var _detalhe_rotulo: Label
var _botoes: Dictionary = {} # nome -> Button (para a sonda clicar)
var _cabecalhos: Dictionary = {} # nome -> {"botao": Button, "corpo": Control}
var _linhas: Array = [] # dicionários {item, botao, detalhe}


func _icone(nome: String, lado: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load("res://ui/icons/" + String(ICONES[nome])) as Texture2D
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _rotulo(texto: String, tamanho: int = 20) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	return l


func _sb_painel() -> StyleBox:
	# O estilo de painel vem SEMPRE do tema — nunca criado aqui.
	return get_theme_stylebox("panel", "PanelContainer")


func _botao_pilula(texto: String) -> Button:
	# Pílula clicável com o visual de painel do tema (normal/
	# hover/premido do Button) — o estilo continua a vir do
	# TemaBase.tres, só muda o tipo de controlo (PanelContainer
	# não é clicável, Button é).
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _sb_painel())
	b.add_theme_stylebox_override("hover", get_theme_stylebox("hover", "Button"))
	b.add_theme_stylebox_override("pressed", get_theme_stylebox("pressed", "Button"))
	b.add_theme_stylebox_override("disabled", get_theme_stylebox("disabled", "Button"))
	return b


func _botao_circular(nome_icone: String, lado: float) -> Button:
	# Estrutura do BotaoCircular do jogo (item 6/7): Button com
	# os styleboxes "BotaoCircular" do tema + TextureRect filho
	# "Icone" com 14 px de margem. Nunca TextureButton.
	var tb := Button.new()
	tb.custom_minimum_size = Vector2(lado, lado)
	tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tb.focus_mode = Control.FOCUS_NONE
	tb.add_theme_stylebox_override("normal", get_theme_stylebox("normal", "BotaoCircular"))
	tb.add_theme_stylebox_override("hover", get_theme_stylebox("hover", "BotaoCircular"))
	tb.add_theme_stylebox_override("pressed", get_theme_stylebox("pressed", "BotaoCircular"))
	tb.add_theme_stylebox_override("disabled", get_theme_stylebox("disabled", "BotaoCircular"))
	tb.add_theme_stylebox_override("focus", get_theme_stylebox("focus", "BotaoCircular"))
	var ic := TextureRect.new()
	ic.name = "Icone"
	ic.texture = load("res://ui/icons/" + String(ICONES[nome_icone])) as Texture2D
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 14.0
	ic.offset_top = 14.0
	ic.offset_right = -14.0
	ic.offset_bottom = -14.0
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.add_child(ic)
	return tb


func _cabecalho(nome: String, titulo: String, corpo: Control) -> Button:
	# Cabeçalho clicável de secção: toca para recolher/expandir.
	var b := Button.new()
	b.name = "Cab_" + nome
	b.text = "▼ " + titulo
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void:
		corpo.visible = not corpo.visible
		b.text = ("▼ " if corpo.visible else "▶ ") + titulo
	)
	_cabecalhos[nome] = {"botao": b, "corpo": corpo}
	return b


func _mostrar_toast(texto: String) -> void:
	_toast_token += 1
	var token := _toast_token
	_toast_rotulo.text = texto
	_toast_painel.visible = true
	await get_tree().create_timer(2.0).timeout
	if token == _toast_token:
		_toast_painel.visible = false


func _mostrar_detalhe(chave: String, texto: String) -> void:
	# Faixa de detalhe sob a barra superior: toca outra vez no
	# mesmo elemento para fechar.
	if _detalhe_aberto == chave:
		_detalhe_painel.visible = false
		_detalhe_aberto = ""
		return
	_detalhe_rotulo.text = texto
	_detalhe_painel.visible = true
	_detalhe_aberto = chave


func _aplicar_filtro() -> void:
	for linha in _linhas:
		var item: Dictionary = linha["item"]
		var ok_p := _filtro_prioridade < 0 or int(item["prioridade"]) == _filtro_prioridade
		var ok_c := _filtro_categoria == "Todas" or String(item["categoria"]) == _filtro_categoria
		linha["caixa"].visible = ok_p and ok_c
		if not (ok_p and ok_c):
			linha["detalhe"].visible = false


func _contar(prioridade: int) -> int:
	var n := 0
	for item in ITENS:
		if int(item["prioridade"]) == prioridade:
			n += 1
	return n


func _construir_lista() -> void:
	for filho in _lista.get_children():
		filho.queue_free()
	_linhas.clear()
	for item in ITENS:
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 0)
		_lista.add_child(caixa)
		var linha := Button.new()
		linha.focus_mode = Control.FOCUS_NONE
		linha.custom_minimum_size = Vector2(0, 44)
		linha.add_theme_stylebox_override("normal", get_theme_stylebox("normal", "Button"))
		linha.add_theme_stylebox_override("hover", get_theme_stylebox("hover", "Button"))
		linha.add_theme_stylebox_override("pressed", get_theme_stylebox("pressed", "Button"))
		caixa.add_child(linha)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(hb)
		hb.add_child(_icone(String(item["icone"]), 28))
		var t := _rotulo(String(item["titulo"]), 16)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.clip_contents = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hb.add_child(t)
		var selo := _rotulo(String(NOMES_PRIORIDADE[int(item["prioridade"])]).to_upper(), 14)
		selo.custom_minimum_size = Vector2(44, 0)
		selo.add_theme_color_override("font_color", CORES_PRIORIDADE[int(item["prioridade"])])
		selo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(selo)
		var detalhe := _rotulo(String(item["detalhe"]), 15)
		detalhe.visible = false
		detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caixa.add_child(detalhe)
		var entrada := {"item": item, "caixa": caixa, "botao": linha, "detalhe": detalhe}
		_linhas.append(entrada)
		linha.pressed.connect(func() -> void:
			detalhe.visible = not detalhe.visible
			_mostrar_toast(String(item["titulo"]))
		)
	_aplicar_filtro()


func _ready() -> void:
	var vp: Vector2 = get_viewport_rect().size

	# ---- fundo de demonstração (vista do jogo) ----
	var ceu := ColorRect.new()
	ceu.color = Color(0.45, 0.78, 0.85)
	ceu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ceu)
	var areia := ColorRect.new()
	areia.color = Color(0.93, 0.82, 0.55)
	areia.anchor_top = 0.62
	areia.anchor_right = 1.0
	areia.anchor_bottom = 1.0
	areia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(areia)
	var marca := _rotulo("Ilha de Aurora — protótipo de HUD (fundo de demonstração)", 16)
	marca.position = Vector2(470, 300)
	marca.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	add_child(marca)

	# ---- barra superior única (retrato + cápsula + objetivo + relógio + calor + FPS) ----
	var barra := PanelContainer.new()
	barra.name = "BarraSuperior"
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.offset_left = 12
	barra.offset_top = 12
	barra.offset_right = -12
	barra.offset_bottom = 88
	add_child(barra)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_child(bh)

	# Retrato clicável (64x64, circular, rosto desenhado como no retrato_nino.gd)
	var retrato := _botao_circular("coletar", 64.0)
	retrato.name = "Retrato"
	# O ícone de demonstração é substituído pelo rosto desenhado:
	(retrato.get_node("Icone") as TextureRect).texture = null
	var rosto := Control.new()
	rosto.set_anchors_preset(Control.PRESET_FULL_RECT)
	rosto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(retrato.get_node("Icone") as TextureRect).add_child(rosto)
	var pele := ColorRect.new()
	pele.color = Color(0.93, 0.78, 0.62)
	pele.position = Vector2(8, 10)
	pele.size = Vector2(22, 24)
	rosto.add_child(pele)
	var cabelo := ColorRect.new()
	cabelo.color = Color(0.35, 0.22, 0.12)
	cabelo.position = Vector2(8, 4)
	cabelo.size = Vector2(22, 10)
	rosto.add_child(cabelo)
	for ex in [13.0, 25.0]:
		var olho := ColorRect.new()
		olho.color = Color(0.12, 0.10, 0.08)
		olho.position = Vector2(ex, 20)
		olho.size = Vector2(3, 5)
		rosto.add_child(olho)
	retrato.pressed.connect(func() -> void:
		_mostrar_detalhe("retrato", "Nino, 19 anos — acorda na praia depois do acidente de avião.")
		_mostrar_toast("Nino — 19 anos")
	)
	bh.add_child(retrato)
	_botoes["retrato"] = retrato

	# Cápsula de recursos (450x44 no jogo): 5 recursos + ferramenta equipada
	var capsula := _botao_pilula("")
	capsula.name = "CapsulaRecursos"
	capsula.custom_minimum_size = Vector2(360, 44)
	capsula.pressed.connect(func() -> void:
		_mostrar_detalhe("capsula", "Madeira 12 · Folhas 7 · Pedra 3 · Sucata 2 · Minério 1 · Ferramenta: machado (62).")
	)
	var ch := HBoxContainer.new()
	ch.set_anchors_preset(Control.PRESET_FULL_RECT)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 6)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capsula.add_child(ch)
	for par in [["madeira", "12"], ["folhas", "7"], ["pedra", "3"], ["sucata", "2"], ["minerio", "1"], ["machado", "62"]]:
		ch.add_child(_icone(String(par[0]), 24))
		ch.add_child(_rotulo(String(par[1]), 16))
	bh.add_child(capsula)
	_botoes["capsula"] = capsula

	# Objetivo (562x36 no jogo; aqui 360 px — o texto completo vive na faixa de detalhe)
	var objetivo := _botao_pilula("Objetivo: chegar aos destroços")
	objetivo.name = "Objetivo"
	objetivo.custom_minimum_size = Vector2(360, 36)
	objetivo.pressed.connect(func() -> void:
		_mostrar_detalhe("objetivo", "Passo 1 de 5 — «A primeira noite» · destroços em (-9, 2).")
	)
	bh.add_child(objetivo)
	_botoes["objetivo"] = objetivo

	# Relógio
	var relogio := _botao_pilula("")
	relogio.name = "Relogio"
	relogio.custom_minimum_size = Vector2(110, 44)
	relogio.pressed.connect(func() -> void:
		_mostrar_detalhe("relogio", "Dia 08:00 · a noite chega às 21:00 — prepara a fogueira.")
	)
	var rh := HBoxContainer.new()
	rh.set_anchors_preset(Control.PRESET_FULL_RECT)
	rh.alignment = BoxContainer.ALIGNMENT_CENTER
	rh.add_theme_constant_override("separation", 6)
	rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	relogio.add_child(rh)
	rh.add_child(_icone("sol", 24))
	rh.add_child(_rotulo("08:00", 18))
	bh.add_child(relogio)
	_botoes["relogio"] = relogio

	# Calor (100/100, só à noite e abaixo de 100 no jogo — aqui sempre visível na demonstração)
	var calor := _botao_pilula("")
	calor.name = "Calor"
	calor.custom_minimum_size = Vector2(150, 44)
	calor.pressed.connect(func() -> void:
		_mostrar_detalhe("calor", "Calor 100/100 · perto da fogueira ou do abrigo não arrefece.")
	)
	var kh := HBoxContainer.new()
	kh.set_anchors_preset(Control.PRESET_FULL_RECT)
	kh.alignment = BoxContainer.ALIGNMENT_CENTER
	kh.add_theme_constant_override("separation", 6)
	kh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calor.add_child(kh)
	kh.add_child(_icone("calor", 24))
	var enchimento := ColorRect.new()
	enchimento.color = Color(0.45, 0.75, 0.30)
	enchimento.custom_minimum_size = Vector2(72, 12)
	enchimento.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kh.add_child(enchimento)
	kh.add_child(_rotulo("100", 18))
	bh.add_child(calor)
	_botoes["calor"] = calor

	# FPS
	var fps := _botao_pilula("60 FPS")
	fps.name = "FPS"
	fps.custom_minimum_size = Vector2(96, 44)
	fps.pressed.connect(func() -> void:
		_mostrar_detalhe("fps", "60 FPS · alvo do jogo · Mobile renderer.")
	)
	bh.add_child(fps)
	_botoes["fps"] = fps

	# ---- faixa de detalhe (abre ao tocar numa pílula da barra) ----
	_detalhe_painel = PanelContainer.new()
	_detalhe_painel.name = "FaixaDetalhe"
	_detalhe_painel.visible = false
	_detalhe_painel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_detalhe_painel.offset_left = 12
	_detalhe_painel.offset_top = 96
	_detalhe_painel.offset_right = -12
	_detalhe_painel.offset_bottom = 132
	add_child(_detalhe_painel)
	_detalhe_rotulo = _rotulo("", 17)
	_detalhe_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detalhe_painel.add_child(_detalhe_rotulo)

	# ---- secção POR PRIORIDADE (esquerda, recolhível) ----
	_painel_prioridade = PanelContainer.new()
	_painel_prioridade.name = "PainelPrioridade"
	_painel_prioridade.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_painel_prioridade.offset_left = 12
	_painel_prioridade.offset_top = 144
	_painel_prioridade.offset_right = 432
	_painel_prioridade.offset_bottom = 476
	add_child(_painel_prioridade)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_painel_prioridade.add_child(pv)
	_corpo_prioridade = VBoxContainer.new()
	_corpo_prioridade.add_theme_constant_override("separation", 8)
	pv.add_child(_cabecalho("prioridade", "POR PRIORIDADE", _corpo_prioridade))
	pv.add_child(_corpo_prioridade)

	# Cartões de prioridade clicáveis (filtram a lista)
	var cartoes := HBoxContainer.new()
	cartoes.add_theme_constant_override("separation", 8)
	_corpo_prioridade.add_child(cartoes)
	for p in range(3):
		var cartao := _botao_pilula("%s (%d)" % [NOMES_PRIORIDADE[p], _contar(p)])
		cartao.name = "Prioridade" + NOMES_PRIORIDADE[p]
		cartao.custom_minimum_size = Vector2(124, 48)
		var pp := p
		cartao.pressed.connect(func() -> void:
			_filtro_prioridade = pp if _filtro_prioridade != pp else -1
			_aplicar_filtro()
			_mostrar_toast("Prioridade %s" % NOMES_PRIORIDADE[pp] if _filtro_prioridade >= 0 else "Todas as prioridades")
		)
		cartoes.add_child(cartao)
		_botoes["prioridade_" + NOMES_PRIORIDADE[p].to_lower()] = cartao

	# Pílulas de filtro por categoria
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
			_mostrar_toast("Categoria: " + cc)
		)
		filtros.add_child(pilula)
		_botoes["filtro_" + cat.to_lower()] = pilula

	# Lista (com rolagem) — linhas clicáveis que expandem o detalhe
	_rolagem = ScrollContainer.new()
	_rolagem.custom_minimum_size = Vector2(0, 150)
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_corpo_prioridade.add_child(_rolagem)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 6)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_lista)
	_construir_lista()

	# ---- zona do joystick (canto inferior esquerdo) ----
	var zona := PanelContainer.new()
	zona.name = "ZonaJoystick"
	zona.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	zona.offset_left = 12
	zona.offset_top = -236
	zona.offset_right = 232
	zona.offset_bottom = -8
	add_child(zona)
	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 4)
	zona.add_child(zv)
	var corpo_joy := VBoxContainer.new()
	corpo_joy.add_theme_constant_override("separation", 4)
	zv.add_child(_cabecalho("joystick", "JOYSTICK", corpo_joy))
	zv.add_child(corpo_joy)
	var base := _botao_circular("coletar", 140.0)
	base.name = "JoystickBase"
	base.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(base.get_node("Icone") as TextureRect).texture = null
	corpo_joy.add_child(base)
	var manete := _botao_circular("mochila", 68.0)
	manete.name = "JoystickManete"
	(manete.get_node("Icone") as TextureRect).texture = null
	manete.position = Vector2(36, 36)
	manete.pressed.connect(func() -> void: _mostrar_toast("Joystick — arrastar para andar"))
	base.add_child(manete)
	_botoes["joystick"] = manete
	var nota_joy := _rotulo("Arrastar para andar · N/E/S/O", 14)
	nota_joy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo_joy.add_child(nota_joy)

	# ---- arco de ações (canto inferior direito, geometria aprovada) ----
	var centro := Vector2(vp.x - 84.0, vp.y - 84.0)
	var r := 175.0
	var r2 := 260.0
	var arco := {
		"coletar": [centro, 96.0, "coletar"],
		"criar": [centro + Vector2(-r, 0.0), 96.0, "criar"],
		"pular": [centro + Vector2(0.0, -r), 96.0, "pular"],
		"agachar": [centro + Vector2(-r * 0.7071, -r * 0.7071), 68.0, "agachar"],
		"rotacionar": [centro + Vector2(-r2 * 0.3827, -r2 * 0.9239), 68.0, "rotacionar"],
	}
	for nome in arco:
		var dados: Array = arco[nome]
		var b := _botao_circular(String(dados[2]), float(dados[1]))
		b.name = "Arco_" + nome
		b.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var c: Vector2 = dados[0]
		var lado: float = dados[1]
		b.position = c - Vector2(lado, lado) * 0.5
		b.size = Vector2(lado, lado)
		var nn: String = nome
		b.pressed.connect(func() -> void: _mostrar_toast("Ação: " + nn))
		add_child(b)
		_botoes["arco_" + nome] = b
	# Rotacionar só aparece em modo posicionar (como no jogo)
	(_botoes["arco_rotacionar"] as Button).visible = false
	var modo := _botao_pilula("Modo posicionar: OFF")
	modo.name = "ModoPosicionar"
	modo.custom_minimum_size = Vector2(190, 40)
	modo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	modo.offset_left = -480
	modo.offset_top = -56
	modo.offset_right = -290
	modo.offset_bottom = -16
	modo.pressed.connect(func() -> void:
		var rot := _botoes["arco_rotacionar"] as Button
		rot.visible = not rot.visible
		modo.text = "Modo posicionar: ON" if rot.visible else "Modo posicionar: OFF"
		_mostrar_toast("Rotacionar " + ("visível" if rot.visible else "oculto"))
	)
	add_child(modo)
	_botoes["modo_posicionar"] = modo

	# ---- toast (centro inferior) ----
	_toast_painel = PanelContainer.new()
	_toast_painel.name = "Toast"
	_toast_painel.visible = false
	_toast_painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_painel.offset_left = -210
	_toast_painel.offset_top = -120
	_toast_painel.offset_right = 210
	_toast_painel.offset_bottom = -72
	add_child(_toast_painel)
	_toast_rotulo = _rotulo("", 17)
	_toast_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_painel.add_child(_toast_rotulo)


# ---------- API da sonda ----------

func clicar(nome: String) -> bool:
	if not _botoes.has(nome):
		return false
	(_botoes[nome] as Button).emit_signal("pressed")
	return true


func clicar_cabecalho(nome: String) -> bool:
	if not _cabecalhos.has(nome):
		return false
	(_cabecalhos[nome]["botao"] as Button).emit_signal("pressed")
	return true


func clicar_linha(indice: int) -> bool:
	if indice < 0 or indice >= _linhas.size():
		return false
	(_linhas[indice]["botao"] as Button).emit_signal("pressed")
	return true


func itens_visiveis() -> int:
	var n := 0
	for linha in _linhas:
		if (linha["caixa"] as Control).visible:
			n += 1
	return n


func get_resumo() -> Dictionary:
	return {
		"tema": theme.resource_path if theme != null else "",
		"botoes": _botoes.keys(),
		"cabecalhos": _cabecalhos.keys(),
		"linhas_total": _linhas.size(),
		"linhas_visiveis": itens_visiveis(),
		"filtro_prioridade": _filtro_prioridade,
		"filtro_categoria": _filtro_categoria,
		"toast_visivel": _toast_painel.visible,
		"detalhe_aberto": _detalhe_aberto,
		"rotacionar_visivel": (_botoes["arco_rotacionar"] as Button).visible,
	}


func get_rectos() -> Dictionary:
	# Retângulos das secções principais (para a sonda verificar sobreposições).
	var r := {}
	r["barra"] = get_node("BarraSuperior").get_global_rect()
	r["prioridade"] = _painel_prioridade.get_global_rect()
	r["joystick"] = get_node("ZonaJoystick").get_global_rect()
	r["toast"] = _toast_painel.get_global_rect()
	for nome in _botoes:
		if String(nome).begins_with("arco_"):
			r[nome] = (_botoes[nome] as Button).get_global_rect()
	return r
