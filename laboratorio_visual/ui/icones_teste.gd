extends Control
## Item 7 — cena de teste dos ícones (TextureRect + TextureButton).
## Auditoria dos 25 ícones 256 px em res://ui/icons/: TODOS são
## usados pelo jogo, todos pelo caminho "textura primeiro" —
## BotaoCircular resolve a textura no TextureRect filho "Icone",
## e ThemedButtons._draw_icon() põe a textura num TextureRect e
## só desenha por código quando não há textura (fallback).
## Não existe nenhum TextureButton no jogo fora do laboratório
## (grep: 0 ocorrências em scripts/ e ui/); o único TextureButton
## do projeto vive na cena ThemeTeste do item 6 (texture_normal
## = icone_mochila.png). Por isso esta cena NÃO corrige o jogo:
## confirma o uso atual e fixa o padrão para o TextureButton —
## texture_normal obrigatório; hover/pressed/disabled com a
## MESMA textura nos 4 slots (não há variantes por estado no
## jogo; um slot vazio cai no texture_normal, por isso atribuir
## explicitamente documenta a intenção).
## Os botões circulares continuam Button + TextureRect (nunca
## TextureButton — provado no item 6: o TextureButton não
## desenha styleboxes sem textura). Os 4 nomes sem PNG
## (mover, bússola, retrato, cama) mostram o fallback desenhado.

const ThemedButtons := preload("res://ui/themed_buttons.gd")

## (ficheiro, rótulo curto) — os 25 ícones 256 px, todos usados.
const ICONES_25 := [
	["icone_agachar.png", "agachar"],
	["icone_calor.png", "calor"],
	["icone_cancelar.png", "cancelar"],
	["icone_coletar.png", "coletar"],
	["icone_config.png", "config"],
	["icone_confirmar.png", "confirmar"],
	["icone_criar.png", "criar"],
	["icone_dormir.png", "dormir"],
	["icone_facao.png", "facão"],
	["icone_frio.png", "frio"],
	["icone_lua.png", "lua"],
	["icone_machado.png", "machado"],
	["icone_mochila.png", "mochila"],
	["icone_pa.png", "pá"],
	["icone_picareta.png", "picareta"],
	["icone_pular.png", "pular"],
	["icone_recurso_folhas.png", "folhas"],
	["icone_recurso_madeira.png", "madeira"],
	["icone_recurso_minerio.png", "minério"],
	["icone_recurso_pedra.png", "pedra"],
	["icone_recurso_sucata.png", "sucata"],
	["icone_rotacionar.png", "rotacionar"],
	["icone_sol_dia.png", "sol dia"],
	["icone_sol_entardecer.png", "sol pôr-do-sol"],
	["icone_tocha.png", "tocha"],
]

## Nomes sem ficheiro PNG — fallback desenhado por código.
const SEM_TEXTO := ["mover", "bussola", "retrato", "cama"]


func _tex(caminho: String) -> Texture2D:
	return load("res://ui/icons/" + caminho) as Texture2D


func _rotulo(texto: String, tamanho: int = 20) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	return l


func _secao(titulo: String) -> Label:
	var l := _rotulo(titulo, 18)
	l.add_theme_color_override("font_color", Color(0.93, 0.86, 0.68))
	return l


func _painel() -> PanelContainer:
	return PanelContainer.new()


func _tex_rect(tex: Texture2D, lado: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _celula_icone(ficheiro: String, rotulo: String) -> VBoxContainer:
	var cel := VBoxContainer.new()
	cel.add_theme_constant_override("separation", 2)
	var tr := _tex_rect(_tex(ficheiro), 44)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cel.add_child(tr)
	var lab := _rotulo(rotulo, 12)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cel.add_child(lab)
	return cel


func _botao_circular(tex: Texture2D, lado: float, desativado: bool = false) -> Button:
	# Estrutura do BotaoCircular do jogo: Button com os styleboxes
	# "BotaoCircular" do TemaBase.tres + ícone num TextureRect
	# filho com 14 px de margem. Nunca TextureButton (item 6).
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
	ic.texture = tex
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


func _texture_button(tex: Texture2D, estados_4: bool, desativado: bool = false) -> TextureButton:
	# Padrão do item 7: texture_normal obrigatório; quando
	# estados_4 é true, a MESMA textura vai para hover, pressed
	# e disabled (não há variantes por estado no jogo).
	var tb := TextureButton.new()
	tb.texture_normal = tex
	if estados_4:
		tb.texture_hover = tex
		tb.texture_pressed = tex
		tb.texture_disabled = tex
	tb.custom_minimum_size = Vector2(64, 64)
	tb.ignore_texture_size = true
	tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb.focus_mode = Control.FOCUS_NONE
	tb.disabled = desativado
	return tb


func _desenhado(nome: String) -> Control:
	# Fallback desenhado por código (ThemedButtons._draw_icon):
	# sem PNG para este nome, desenha-se com retângulos.
	var c := Control.new()
	c.custom_minimum_size = Vector2(44, 44)
	c.size = Vector2(44, 44)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemedButtons._draw_icon(c, nome, Vector2(0, 0), 44.0)
	return c


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.07, 0.10, 0.11)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 24)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_right", 24)
	margem.add_theme_constant_override("margin_bottom", 12)
	add_child(margem)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 8)
	margem.add_child(raiz)

	raiz.add_child(_rotulo("ÍCONES — TEXTURERECT + TEXTUREBUTTON", 24))
	raiz.add_child(_rotulo("Item 7: 25 ícones 256 px auditados — uso atual = uso padronizado (confirmado); regra nova só para os 4 slots do TextureButton", 15))

	# ---- grelha com os 25 ícones ----
	raiz.add_child(_secao("Os 25 ícones (TextureRect, 256 px) — todos usados pelo jogo"))
	var grelha := GridContainer.new()
	grelha.columns = 13
	grelha.add_theme_constant_override("h_separation", 10)
	grelha.add_theme_constant_override("v_separation", 4)
	for par in ICONES_25:
		grelha.add_child(_celula_icone(par[0], par[1]))
	raiz.add_child(grelha)

	# ---- uso atual vs uso padronizado ----
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 24)
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(colunas)

	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 8)
	esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(esq)
	esq.add_child(_secao("Uso atual (no jogo)"))
	var circ := HBoxContainer.new()
	circ.add_theme_constant_override("separation", 14)
	circ.add_child(_botao_circular(_tex("icone_coletar.png"), 96.0))
	circ.add_child(_botao_circular(_tex("icone_criar.png"), 96.0))
	circ.add_child(_botao_circular(_tex("icone_config.png"), 68.0))
	circ.add_child(_botao_circular(_tex("icone_cancelar.png"), 68.0, true))
	esq.add_child(circ)
	esq.add_child(_rotulo("Botões circulares: Button + TextureRect (96 e 68 px). O último está desativado.", 13))
	var capsula := HBoxContainer.new()
	capsula.add_theme_constant_override("separation", 10)
	var quantidades := {"icone_recurso_madeira.png": "12", "icone_recurso_folhas.png": "7", "icone_recurso_pedra.png": "3", "icone_recurso_sucata.png": "2", "icone_recurso_minerio.png": "1"}
	for ficheiro in quantidades:
		capsula.add_child(_tex_rect(_tex(ficheiro), 28))
		capsula.add_child(_rotulo(String(quantidades[ficheiro]), 16))
	esq.add_child(capsula)
	esq.add_child(_rotulo("Cápsula de recursos: TextureRect com a textura certa (24 px no jogo).", 13))
	var sem_tex := HBoxContainer.new()
	sem_tex.add_theme_constant_override("separation", 14)
	for nome in SEM_TEXTO:
		var cel := VBoxContainer.new()
		cel.add_theme_constant_override("separation", 2)
		cel.add_child(_desenhado(nome))
		var lab := _rotulo(nome, 12)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cel.add_child(lab)
		sem_tex.add_child(cel)
	esq.add_child(sem_tex)
	esq.add_child(_rotulo("Sem PNG: mover, bússola, retrato e cama usam o desenho por código (fallback).", 13))

	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_child(dir)
	dir.add_child(_secao("Uso padronizado (item 7)"))
	var tbs := HBoxContainer.new()
	tbs.add_theme_constant_override("separation", 14)
	tbs.add_child(_texture_button(_tex("icone_mochila.png"), false))
	tbs.add_child(_texture_button(_tex("icone_dormir.png"), true))
	tbs.add_child(_texture_button(_tex("icone_config.png"), true, true))
	dir.add_child(tbs)
	dir.add_child(_rotulo("TextureButton: só texture_normal (válido) · 4 estados, mesma textura · desativado.", 13))
	var molduras := HBoxContainer.new()
	molduras.add_theme_constant_override("separation", 14)
	var moldura := _painel()
	var mv := VBoxContainer.new()
	mv.add_child(_tex_rect(_tex("icone_tocha.png"), 56))
	moldura.add_child(mv)
	molduras.add_child(moldura)
	molduras.add_child(_texture_button(_tex("icone_mochila.png"), true))
	molduras.add_child(_rotulo("Ícone emoldurado\n+ TextureButton\ncom imagem", 14))
	dir.add_child(molduras)
	dir.add_child(_rotulo("TemaBase.tres do item 6 respeitado: painel de madeira escura, rebordo dourado.", 13))
