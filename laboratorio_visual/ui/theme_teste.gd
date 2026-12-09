extends Control
## Item 6 — cena de teste do tema consolidado (TemaBase.tres).
## Constrói tudo em runtime a partir do tema da raiz: nenhum estilo
## novo é inventado aqui — cada StyleBoxFlat/cor vem do TemaBase.tres
## (que por sua vez regista a fonte: ilha_gohud.gd / themed_buttons.gd /
## botao_circular.gd / TemaBase do item 1). Os botões circulares do
## jogo (BotaoCircular.tscn) NÃO são duplicados: a demonstração usa
## Button + TextureRect com os estilos "BotaoCircular" do tema
## (o TextureButton do Godot 4.7.2 não desenha styleboxes sem textura).
## Os botões "Hover (estilo)" e "Premido (estilo)" mostram o stylebox
## do tema aplicado como normal — são demonstrações de estilo, não
## estados ao vivo; os botões "Testar"/"Fechar" são botões reais.

const ICONES_RECURSO := ["madeira", "folhas", "pedra", "sucata", "minerio"]
const ICONES_FICHEIRO := {
	"madeira": "icone_recurso_madeira.png",
	"folhas": "icone_recurso_folhas.png",
	"pedra": "icone_recurso_pedra.png",
	"sucata": "icone_recurso_sucata.png",
	"minerio": "icone_recurso_minerio.png",
	"tocha": "icone_tocha.png",
	"machado": "icone_machado.png",
	"picareta": "icone_picareta.png",
	"lua": "icone_lua.png",
	"sol": "icone_sol_dia.png",
	"calor": "icone_calor.png",
	"frio": "icone_frio.png",
	"coletar": "icone_coletar.png",
	"criar": "icone_criar.png",
	"config": "icone_config.png",
	"dormir": "icone_dormir.png",
	"mochila": "icone_mochila.png",
	"cancelar": "icone_cancelar.png",
}


func _icone(nome: String) -> Texture2D:
	return load("res://ui/icons/" + String(ICONES_FICHEIRO[nome])) as Texture2D


func _rotulo(texto: String, tamanho: int = 20) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	return l


func _secao(titulo: String) -> Label:
	var l := _rotulo(titulo, 20)
	l.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	return l


func _painel() -> PanelContainer:
	return PanelContainer.new()


func _botao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(150, 48)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _tex_rect(nome: String, lado: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _icone(nome)
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _botao_circular(nome: String, lado: float, desativado: bool = false) -> Button:
	# Demonstração do estilo circular do tema (madeira + rebordo
	# dourado, raio 999): um Button com os styleboxes
	# "BotaoCircular" do TemaBase.tres e o ícone num TextureRect
	# filho com 14 px de margem — exatamente a estrutura do
	# BotaoCircular do jogo (extends Button, filho "Icone").
	# CORREÇÃO (provado por sonda): o TextureButton do Godot
	# 4.7.2 NÃO desenha styleboxes de tema quando não há
	# textura — só desenha texturas. Por isso o círculo aqui
	# é um Button, e o TextureButton fica só para o botão com
	# imagem (secção "Molduras"), onde a textura existe.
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
	ic.texture = _icone(nome)
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 14.0
	ic.offset_top = 14.0
	ic.offset_right = -14.0
	ic.offset_bottom = -14.0
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.add_child(ic)
	tb.disabled = desativado
	return tb


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.07, 0.10, 0.11)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 24)
	margem.add_theme_constant_override("margin_top", 16)
	margem.add_theme_constant_override("margin_right", 24)
	margem.add_theme_constant_override("margin_bottom", 16)
	add_child(margem)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 10)
	margem.add_child(raiz)

	var titulo := _rotulo("TEMA BASE — ILHA DE AURORA", 26)
	raiz.add_child(titulo)
	var sub := _rotulo("Item 6: Theme + StyleBoxFlat consolidado — madeira escura, rebordo dourado, botões circulares", 16)
	raiz.add_child(sub)

	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 24)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(colunas)

	# ---- coluna esquerda: painéis e botões ----
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 10)
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(esq)

	esq.add_child(_secao("Painéis"))
	var painel := _painel()
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	painel.add_child(pv)
	pv.add_child(_rotulo("Painel de madeira escura", 18))
	pv.add_child(_rotulo("Rebordo dourado de 2 px, cantos 20 px.", 16))
	var interno := _painel()
	var iv := VBoxContainer.new()
	iv.add_child(_rotulo("Painel dentro de painel", 16))
	interno.add_child(iv)
	pv.add_child(interno)
	esq.add_child(painel)

	esq.add_child(_secao("Botões — estados"))
	var estados := HBoxContainer.new()
	estados.add_theme_constant_override("separation", 10)
	estados.add_child(_botao("Normal"))
	var hov := _botao("Hover (estilo)")
	hov.add_theme_stylebox_override("normal", get_theme_stylebox("hover", "Button"))
	estados.add_child(hov)
	var pre := _botao("Premido (estilo)")
	pre.add_theme_stylebox_override("normal", get_theme_stylebox("pressed", "Button"))
	estados.add_child(pre)
	var des := _botao("Desativado")
	des.disabled = true
	estados.add_child(des)
	esq.add_child(estados)

	var vivos := HBoxContainer.new()
	vivos.add_theme_constant_override("separation", 10)
	vivos.add_child(_botao("Testar"))
	vivos.add_child(_botao("Fechar"))
	var com_icone := _botao("Guardar")
	com_icone.text = ""
	var ic_g := _tex_rect("mochila", 34)
	ic_g.position = Vector2(10, 7)
	com_icone.add_child(ic_g)
	var lab_g := Label.new()
	lab_g.text = "Guardar"
	lab_g.position = Vector2(52, 0)
	lab_g.size = Vector2(92, 48)
	lab_g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab_g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	com_icone.add_child(lab_g)
	vivos.add_child(com_icone)
	esq.add_child(vivos)
	esq.add_child(_rotulo("Os botões Testar / Fechar / Guardar são reais: passa o rato e prime.", 14))

	esq.add_child(_secao("Botões circulares (Button + TextureRect)"))
	var circ := HBoxContainer.new()
	circ.add_theme_constant_override("separation", 16)
	circ.add_child(_botao_circular("coletar", 96.0))
	circ.add_child(_botao_circular("criar", 96.0))
	circ.add_child(_botao_circular("config", 68.0))
	circ.add_child(_botao_circular("cancelar", 68.0, true))
	esq.add_child(circ)
	esq.add_child(_rotulo("96 px e 68 px — os tamanhos do jogo. O último está desativado.", 14))

	# ---- coluna direita: ícones, molduras e HUD de teste ----
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 10)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(dir)

	dir.add_child(_secao("Ícones (TextureRect, 256 px)"))
	var grelha := GridContainer.new()
	grelha.columns = 6
	grelha.add_theme_constant_override("h_separation", 12)
	grelha.add_theme_constant_override("v_separation", 8)
	for nome in ["madeira", "folhas", "pedra", "sucata", "minerio", "tocha", "machado", "picareta", "lua", "sol", "calor", "frio"]:
		grelha.add_child(_tex_rect(nome, 48))
	dir.add_child(grelha)

	dir.add_child(_secao("Molduras e TextureButton"))
	var molduras := HBoxContainer.new()
	molduras.add_theme_constant_override("separation", 16)
	var moldura := _painel()
	var mv := VBoxContainer.new()
	mv.add_child(_tex_rect("dormir", 64))
	moldura.add_child(mv)
	molduras.add_child(moldura)
	var tb_img := TextureButton.new()
	tb_img.texture_normal = _icone("mochila")
	tb_img.custom_minimum_size = Vector2(64, 64)
	tb_img.ignore_texture_size = true
	tb_img.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb_img.focus_mode = Control.FOCUS_NONE
	molduras.add_child(tb_img)
	molduras.add_child(_rotulo("Ícone emoldurado\n+ TextureButton\ncom imagem", 16))
	dir.add_child(molduras)

	dir.add_child(_secao("HUD completo de teste"))
	var hud := _painel()
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	hud.add_child(hv)
	var capsula := HBoxContainer.new()
	capsula.add_theme_constant_override("separation", 14)
	var quantidades := {"madeira": "12", "folhas": "7", "pedra": "3", "sucata": "2", "minerio": "1"}
	for nome in quantidades:
		capsula.add_child(_tex_rect(nome, 28))
		var q := _rotulo(String(quantidades[nome]), 18)
		capsula.add_child(q)
	hv.add_child(capsula)
	hv.add_child(_rotulo("Objetivo: chegar aos destroços do avião", 16))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(_tex_rect("sol", 24))
	linha.add_child(_rotulo("08:00", 18))
	linha.add_child(_tex_rect("calor", 24))
	linha.add_child(_rotulo("100", 18))
	linha.add_child(_tex_rect("lua", 24))
	linha.add_child(_rotulo("Noite 21:00", 18))
	hv.add_child(linha)
	dir.add_child(hud)
	dir.add_child(_rotulo("Cápsula de recursos, objetivo, relógio e calor — o HUD do jogo.", 14))
