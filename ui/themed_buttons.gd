extends RefCounted
## Botões temáticos do HUD — Ilha de Aurora.
## Em vez de botões genéricos do Godot (ou só ícones), cada botão
## de ação é desenhado na linguagem do jogo: madeira quente,
## folha verde, pano de areia e turquesa, cantos redondos, rebordo
## de areia, com um ícone DESENHADO (retângulos de cor, sem emoji
## nem assets externos) para cada ação e o texto ao lado. São
## Buttons de verdade (pressed/hover/disabled) com alvos de toque
## grandes (mín. 56 px; o Coletar é o maior). O texto vive num
## Label filho ("ThemedLabel") para o ícone não tapar o texto;
## usa-se set_text() para mudar o texto depois (ex.: "Coletar (1/2)").
## Idempotente: chamar style_button duas vezes não duplica o ícone.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const COL_WOOD := Color(0.55, 0.36, 0.18)
const COL_WOOD_DARK := Color(0.42, 0.28, 0.14)
const COL_SAND := Color(0.93, 0.86, 0.68)
const COL_LEAF := Color(0.32, 0.58, 0.18)
const COL_LEAF_DARK := Color(0.16, 0.32, 0.14)
const COL_TEAL := Color(0.16, 0.55, 0.62)
const COL_CREAM := Color(1.0, 0.97, 0.88)
const COL_SKIN := Color(0.93, 0.78, 0.62)
const COL_METAL := Color(0.72, 0.74, 0.78)
const COL_FLAME := Color(1.0, 0.55, 0.15)
const COL_MOON := Color(1.0, 0.85, 0.35)

# Texturas de ícones (256 px, estilo da prancha de referência:
# volume 3D, sombra suave, brilho de vinil). _draw_icon tenta
# SEMPRE a textura primeiro e só desenha por código quando não
# há textura (fallback — nunca fica em branco). É isto que liga
# as texturas à cápsula de recursos, ao chip da ferramenta, aos
# botões temáticos (Configurações, Guardar, etc.), ao calor e
# ao caderno — sem tocar em cada chamada. Os botões circulares
# (BotaoCircular) já resolvem as suas texturas sozinhos.
static var _tex_cache: Dictionary = {}


static func _textura_para(nome: String) -> Texture2D:
	if nome == "":
		return null
	if _tex_cache.has(nome):
		return _tex_cache[nome] as Texture2D
	var ficheiro := ""
	match nome:
		"madeira":
			ficheiro = "icone_recurso_madeira.png"
		"folhas":
			ficheiro = "icone_recurso_folhas.png"
		"pedra":
			ficheiro = "icone_recurso_pedra.png"
		"sucata":
			ficheiro = "icone_recurso_sucata.png"
		"minerio":
			ficheiro = "icone_recurso_minerio.png"
		"sol":
			ficheiro = "icone_sol_dia.png"
		"sol_entardecer":
			ficheiro = "icone_sol_entardecer.png"
		"lua":
			ficheiro = "icone_lua.png"
		"fogueira", "calor":
			ficheiro = "icone_calor.png"
		"floco":
			ficheiro = "icone_frio.png"
		"escudo_viking":
			ficheiro = "icone_escudo.png"
		"armadura_viking":
			ficheiro = "icone_armadura.png"
		_:
			ficheiro = "icone_%s.png" % nome
	var caminho := "res://ui/icons/" + ficheiro
	if not ResourceLoader.exists(caminho):
		_tex_cache[nome] = null
		return null
	var tex := load(caminho) as Texture2D
	_tex_cache[nome] = tex
	return tex


static func _estilo_botao(tipo: String, estado: String, raio: int) -> StyleBox:
	# Estilo do TemaBase para o tipo/estado, com o raio do botão.
	# Os botões só com ícone usam raio = metade do lado (círculo).
	# O "focus" é um StyleBoxEmpty (sem raio para aplicar).
	var s := IlhaGohud.estilo_box(tipo, estado)
	if s is StyleBoxFlat:
		(s as StyleBoxFlat).set_corner_radius_all(raio)
	return s


static func _aplicar_cores_fonte(btn: Button, tipo: String) -> void:
	# Cores de fonte do TemaBase para o tipo (creme, branco no
	# hover, creme apagado quando desativado, sombra preta).
	var tema := IlhaGohud.tema_base()
	btn.add_theme_color_override("font_color", tema.get_color("font_color", tipo))
	btn.add_theme_color_override("font_hover_color", tema.get_color("font_hover_color", tipo))
	btn.add_theme_color_override("font_disabled_color", tema.get_color("font_disabled_color", tipo))
	btn.add_theme_color_override("font_shadow_color", tema.get_color("font_shadow_color", tipo))
	btn.add_theme_constant_override("shadow_offset_x", 1)
	btn.add_theme_constant_override("shadow_offset_y", 1)


static func _tipo_botao(kind: String) -> String:
	# kind de produção -> tipo do TemaBase (mesmas cores de antes).
	match kind:
		"primary":
			return "BotaoPrimario"
		"dark":
			return "BotaoEscuro"
		"leaf":
			return "BotaoFolha"
		_:
			return "BotaoMadeira"


static func _rotulo(btn: Button, texto: String) -> void:
	# Texto do botão num Label filho ("ThemedLabel"), para o ícone
	# não tapar o texto; usa-se set_text() para mudar o texto
	# depois (ex.: "Coletar (1/2)").
	var lab := Label.new()
	lab.name = "ThemedLabel"
	lab.text = texto
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab.offset_left = 56.0
	lab.offset_top = 0.0
	lab.offset_right = -6.0
	lab.offset_bottom = 0.0
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lab.add_theme_font_size_override("font_size", btn.get_theme_font_size("font_size"))
	lab.add_theme_color_override("font_color", COL_CREAM)
	lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	lab.add_theme_constant_override("shadow_offset_x", 1)
	lab.add_theme_constant_override("shadow_offset_y", 1)
	btn.add_child(lab)
	btn.set_meta("themed_label", lab)


static func _r(parent: Control, pos: Vector2, size: Vector2, color: Color, rot: float = 0.0) -> ColorRect:
	# Cada retângulo do ícone leva três camadas, sempre na mesma
	# ordem: (1) sombra de contraste escura, deslocada 1,3 u para
	# baixo/direita, por trás do traço — é ela que separa o ícone
	# da madeira escura do botão; (2) o traço principal, na cor do
	# ícone; (3) um filete luminoso no topo do traço (luz de
	# cima/esquerda, alfa baixo), que dá o relevo de brinquedo.
	# A sombra e o filete usam o mesmo pivot/rotação do traço,
	# por isso os ícones rodados (martelo, X, setas) mantêm o
	# volume. "u" aqui é a unidade do ícone (size do desenho /
	# 36); a sombra/filete escalam com o ícone, por isso o mesmo
	# traço lê-se a 24 px (cápsula) e a 68 px (botão primário).
	var u := 1.0
	if parent != null and parent.size.x > 0.0:
		u = parent.size.x / 36.0
	var sombra := ColorRect.new()
	sombra.color = Color(0.08, 0.05, 0.03, 0.55)
	sombra.position = pos + Vector2(1.3, 1.3) * u
	sombra.size = size
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rot != 0.0:
		sombra.pivot_offset = size * 0.5
		sombra.rotation = rot
	parent.add_child(sombra)
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rot != 0.0:
		r.pivot_offset = size * 0.5
		r.rotation = rot
	parent.add_child(r)
	var alt := minf(size.y * 0.22, 1.2 * u)
	if alt >= 0.5:
		var luz := ColorRect.new()
		luz.color = Color(1.0, 0.96, 0.85, 0.32)
		luz.position = pos
		luz.size = Vector2(size.x, alt)
		luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if rot != 0.0:
			luz.pivot_offset = size * 0.5
			luz.rotation = rot
		parent.add_child(luz)
	return r


static func _draw_icon(parent: Control, icon: String, pos: Vector2, size: float) -> void:
	# Ícones desenhados com retângulos, à escala do quadrado size.
	# Cada um usa as cores do jogo (madeira, folha, pele, metal,
	# chama, lua) para se ler como "feito à mão" no diorama.
	var u := size / 36.0
	var c := Control.new()
	c.position = pos
	c.size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	# Textura primeiro: se há uma textura 256 px para este ícone,
	# mostra-se ela (nítida a qualquer tamanho) e não se desenha
	# nada — sem ícone duplo. Sem textura, cai no desenho por
	# código abaixo (fallback).
	var tex := _textura_para(icon)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(tr)
		return
	if icon.begins_with("muro_"):
		_draw_icone_muro(c, icon, u)
		return
	if icon.begins_with("casa_telhado_"):
		_draw_icone_casa(c, icon, u)
		return
	match icon:
		"coletar":
			# Mão (pele) a pegar num tronco castanho.
			_r(c, Vector2(10, 8) * u, Vector2(16, 12) * u, COL_SKIN)
			_r(c, Vector2(10, 8) * u, Vector2(5, 8) * u, Color(0.82, 0.65, 0.48))
			_r(c, Vector2(4, 24) * u, Vector2(28, 8) * u, Color(0.58, 0.40, 0.20), -0.12)
			_r(c, Vector2(28, 24) * u, Vector2(5, 8) * u, Color(0.72, 0.55, 0.32), -0.12)
		"criar":
			# Martelo: cabo de madeira na diagonal, cabeça de metal.
			_r(c, Vector2(16, 10) * u, Vector2(6, 22) * u, COL_WOOD_DARK, 0.6)
			_r(c, Vector2(5, 4) * u, Vector2(24, 10) * u, COL_METAL, 0.6)
		"dormir":
			# Cama de folhas com travesseiro + lua amarela.
			_r(c, Vector2(24, 3) * u, Vector2(9, 9) * u, COL_MOON)
			_r(c, Vector2(3, 22) * u, Vector2(30, 8) * u, COL_LEAF)
			_r(c, Vector2(5, 15) * u, Vector2(11, 7) * u, Color(0.55, 0.75, 0.40))
			_r(c, Vector2(20, 24) * u, Vector2(12, 5) * u, Color(0.18, 0.45, 0.20))
		"mover":
			# Quatro setas (cima/baixo/esquerda/direita) em areia.
			_r(c, Vector2(16, 2) * u, Vector2(4, 12) * u, COL_SAND)
			_r(c, Vector2(16, 22) * u, Vector2(4, 12) * u, COL_SAND)
			_r(c, Vector2(2, 16) * u, Vector2(12, 4) * u, COL_SAND)
			_r(c, Vector2(22, 16) * u, Vector2(12, 4) * u, COL_SAND)
			_r(c, Vector2(14, 14) * u, Vector2(8, 8) * u, COL_LEAF)
		"rotacionar":
			# Seta curva: arco turquesa com ponta.
			_r(c, Vector2(6, 6) * u, Vector2(22, 6) * u, COL_TEAL)
			_r(c, Vector2(22, 6) * u, Vector2(6, 16) * u, COL_TEAL)
			_r(c, Vector2(20, 18) * u, Vector2(12, 6) * u, COL_TEAL, 0.6)
			_r(c, Vector2(6, 24) * u, Vector2(14, 6) * u, COL_SAND)
		"agachar":
			# Figura agachada: cabeça, tronco azul, pernas dobradas.
			_r(c, Vector2(13, 3) * u, Vector2(10, 10) * u, COL_SKIN)
			_r(c, Vector2(11, 14) * u, Vector2(14, 10) * u, Color(0.16, 0.55, 0.62))
			_r(c, Vector2(8, 25) * u, Vector2(20, 6) * u, Color(0.15, 0.25, 0.45))
		"pular":
			# Seta para cima, com o Nino por baixo (tronco azul).
			_r(c, Vector2(15, 10) * u, Vector2(6, 18) * u, COL_SAND)
			_r(c, Vector2(8, 4) * u, Vector2(20, 6) * u, COL_SAND, 0.7)
			_r(c, Vector2(8, 4) * u, Vector2(20, 6) * u, COL_SAND, -0.7)
			_r(c, Vector2(12, 28) * u, Vector2(12, 6) * u, COL_TEAL)
		"confirmar":
			# Certo verde, em folha.
			_r(c, Vector2(6, 18) * u, Vector2(12, 6) * u, COL_LEAF, 0.7)
			_r(c, Vector2(14, 10) * u, Vector2(18, 6) * u, COL_LEAF, -0.7)
		"cancelar":
			# X vermelho, em areia escura.
			_r(c, Vector2(8, 8) * u, Vector2(20, 6) * u, Color(0.90, 0.25, 0.20), 0.7)
			_r(c, Vector2(8, 8) * u, Vector2(20, 6) * u, Color(0.90, 0.25, 0.20), -0.7)
		"armadura_viking":
			# Peitoral de couro com placa de ferro e ombreiras,
			# mesmo sistema de retângulos dos outros ícones.
			_r(c, Vector2(3, 8) * u, Vector2(9, 7) * u, COL_METAL)
			_r(c, Vector2(24, 8) * u, Vector2(9, 7) * u, COL_METAL)
			_r(c, Vector2(10, 6) * u, Vector2(16, 24) * u, Color(0.55, 0.38, 0.22))
			_r(c, Vector2(14, 10) * u, Vector2(8, 13) * u, COL_METAL)
			_r(c, Vector2(10, 24) * u, Vector2(16, 4) * u, COL_WOOD_DARK)
			_r(c, Vector2(16, 13) * u, Vector2(4, 4) * u, Color(0.93, 0.75, 0.30))
		"mochila":
			# Mochila de madeira com aba de folha e bolso.
			_r(c, Vector2(14, 3) * u, Vector2(8, 7) * u, COL_WOOD_DARK)
			_r(c, Vector2(7, 9) * u, Vector2(22, 22) * u, COL_WOOD)
			_r(c, Vector2(7, 9) * u, Vector2(22, 8) * u, COL_LEAF)
			_r(c, Vector2(12, 20) * u, Vector2(12, 9) * u, COL_LEAF_DARK)
		"tocha":
			_r(c, Vector2(15, 20) * u, Vector2(6, 14) * u, COL_WOOD_DARK)
			_r(c, Vector2(11, 6) * u, Vector2(14, 16) * u, COL_FLAME)
			_r(c, Vector2(14, 12) * u, Vector2(8, 10) * u, COL_MOON)
		"fogueira":
			_r(c, Vector2(5, 28) * u, Vector2(9, 6) * u, COL_METAL)
			_r(c, Vector2(22, 28) * u, Vector2(9, 6) * u, COL_METAL)
			_r(c, Vector2(13, 12) * u, Vector2(10, 18) * u, COL_FLAME)
			_r(c, Vector2(15, 18) * u, Vector2(6, 12) * u, COL_MOON)
		"poco":
			# Poco: telhado terracota, postes, anel de
			# pedra e agua turquesa (mesmo sistema).
			_r(c, Vector2(4, 5) * u, Vector2(28, 6) * u,
				Color(0.72, 0.38, 0.24), 0.0)
			_r(c, Vector2(8, 2) * u, Vector2(20, 5) * u,
				Color(0.80, 0.50, 0.33), 0.0)
			_r(c, Vector2(7, 11) * u, Vector2(4, 13) * u,
				COL_WOOD_DARK)
			_r(c, Vector2(25, 11) * u, Vector2(4, 13) * u,
				COL_WOOD_DARK)
			_r(c, Vector2(11, 13) * u, Vector2(14, 3) * u,
				COL_WOOD)
			_r(c, Vector2(16, 16) * u, Vector2(4, 5) * u,
				Color(0.72, 0.58, 0.38))
			_r(c, Vector2(4, 23) * u, Vector2(28, 9) * u,
				Color(0.55, 0.57, 0.55))
			_r(c, Vector2(9, 23) * u, Vector2(18, 4) * u,
				Color(0.16, 0.72, 0.78))
		"arvore_carvalho", "arvore_pinheiro", \
				"arvore_palmeira", "arvore_ipe", \
				"arvore_frutifera", "arvore_outono", \
				"arvore_mangue", "arvore_muda":
			# Arvore por variante: tronco e copa na cor e
			# forma da variante (mesmo sistema de retangulos).
			var copa := COL_LEAF
			var copa_clara := Color(0.45, 0.78, 0.35)
			match icon:
				"arvore_pinheiro":
					copa = Color(0.16, 0.42, 0.28)
					copa_clara = Color(0.28, 0.58, 0.38)
				"arvore_ipe":
					copa = Color(0.85, 0.52, 0.68)
					copa_clara = Color(0.95, 0.72, 0.82)
				"arvore_outono":
					copa = Color(0.80, 0.45, 0.16)
					copa_clara = Color(0.93, 0.65, 0.25)
				"arvore_mangue":
					copa = Color(0.20, 0.52, 0.42)
					copa_clara = Color(0.38, 0.70, 0.55)
				"arvore_muda":
					copa_clara = Color(0.62, 0.88, 0.45)
			if icon == "arvore_pinheiro":
				_r(c, Vector2(15, 24) * u, Vector2(6, 10) * u,
						COL_WOOD_DARK)
				_r(c, Vector2(4, 20) * u, Vector2(28, 7) * u, copa)
				_r(c, Vector2(8, 13) * u, Vector2(20, 7) * u, copa)
				_r(c, Vector2(12, 6) * u, Vector2(12, 7) * u,
						copa_clara)
				_r(c, Vector2(16, 1) * u, Vector2(4, 6) * u,
						copa_clara)
			elif icon == "arvore_palmeira":
				_r(c, Vector2(14, 22) * u, Vector2(6, 12) * u,
						Color(0.62, 0.52, 0.38), 0.25)
				_r(c, Vector2(18, 12) * u, Vector2(6, 12) * u,
						Color(0.62, 0.52, 0.38), 0.45)
				_r(c, Vector2(2, 6) * u, Vector2(18, 5) * u,
						COL_LEAF, -0.45)
				_r(c, Vector2(16, 4) * u, Vector2(18, 5) * u,
						copa_clara, 0.45)
				_r(c, Vector2(12, 2) * u, Vector2(16, 5) * u,
						COL_LEAF, 0.05)
				_r(c, Vector2(20, 11) * u, Vector2(5, 5) * u,
						Color(0.50, 0.40, 0.28))
			elif icon == "arvore_muda":
				_r(c, Vector2(15, 18) * u, Vector2(5, 16) * u,
						COL_WOOD)
				_r(c, Vector2(23, 16) * u, Vector2(3, 18) * u,
						COL_WOOD_DARK)
				_r(c, Vector2(8, 8) * u, Vector2(20, 12) * u, copa)
				_r(c, Vector2(12, 4) * u, Vector2(13, 8) * u,
						copa_clara)
			else:
				_r(c, Vector2(15, 20) * u, Vector2(7, 14) * u,
						COL_WOOD_DARK)
				if icon == "arvore_mangue":
					_r(c, Vector2(6, 26) * u, Vector2(10, 5) * u,
							COL_WOOD_DARK, 0.6)
					_r(c, Vector2(21, 26) * u, Vector2(10, 5) * u,
							COL_WOOD_DARK, -0.6)
				_r(c, Vector2(4, 10) * u, Vector2(28, 13) * u, copa)
				_r(c, Vector2(9, 4) * u, Vector2(19, 10) * u,
						copa_clara)
				if icon == "arvore_frutifera":
					_r(c, Vector2(10, 12) * u, Vector2(5, 5) * u,
							Color(0.95, 0.55, 0.15))
					_r(c, Vector2(22, 10) * u, Vector2(5, 5) * u,
							Color(0.95, 0.55, 0.15))
					_r(c, Vector2(16, 17) * u, Vector2(5, 5) * u,
							Color(0.98, 0.68, 0.22))
		"bloco_grama", "bloco_grama_premium", "bloco_grama_classico", \
				"bloco_grama_seco", "bloco_grama_florido", \
				"bloco_grama_musgo", "bloco_grama_sombra", \
				"bloco_grama_outono", "bloco_grama_areia":
			# Bloco isometrico por variante: topo e franja na
			# cor da variante, faces de terra (mesmo sistema).
			var topo := COL_LEAF
			var topo_claro := Color(0.45, 0.78, 0.35)
			var terra := Color(0.48, 0.32, 0.18)
			var terra_clara := Color(0.56, 0.38, 0.22)
			match icon:
				"bloco_grama_seco":
					topo = Color(0.72, 0.66, 0.30)
					topo_claro = Color(0.84, 0.78, 0.42)
				"bloco_grama_musgo":
					topo = Color(0.21, 0.42, 0.20)
					topo_claro = Color(0.34, 0.58, 0.30)
					terra = Color(0.32, 0.27, 0.16)
					terra_clara = Color(0.40, 0.34, 0.20)
				"bloco_grama_sombra":
					topo = Color(0.22, 0.41, 0.31)
					topo_claro = Color(0.34, 0.56, 0.42)
					terra = Color(0.33, 0.30, 0.24)
					terra_clara = Color(0.42, 0.38, 0.30)
				"bloco_grama_outono":
					topo = Color(0.72, 0.42, 0.16)
					topo_claro = Color(0.86, 0.58, 0.24)
					terra = Color(0.48, 0.31, 0.19)
					terra_clara = Color(0.58, 0.38, 0.24)
				"bloco_grama_areia":
					topo = Color(0.87, 0.77, 0.56)
					topo_claro = Color(0.94, 0.86, 0.68)
					terra = Color(0.82, 0.70, 0.48)
					terra_clara = Color(0.90, 0.79, 0.58)
			_r(c, Vector2(6, 14) * u, Vector2(24, 18) * u, terra)
			_r(c, Vector2(6, 14) * u, Vector2(12, 18) * u, terra_clara)
			_r(c, Vector2(6, 8) * u, Vector2(24, 9) * u, topo)
			_r(c, Vector2(10, 4) * u, Vector2(16, 7) * u, topo_claro)
			if icon in ["bloco_grama", "bloco_grama_florido"]:
				_r(c, Vector2(12, 5) * u, Vector2(4, 4) * u,
						Color(0.98, 0.55, 0.65))
				_r(c, Vector2(22, 7) * u, Vector2(4, 4) * u,
						Color(0.98, 0.85, 0.40))
			_r(c, Vector2(9, 19) * u, Vector2(4, 6) * u, topo)
			_r(c, Vector2(23, 21) * u, Vector2(4, 6) * u, topo)
		"bloco_areia_praia", "bloco_areia_classica", \
				"bloco_areia_molhada", "bloco_areia_duna", \
				"bloco_areia_grossa", "bloco_areia_conchas", \
				"bloco_areia_submersa", "bloco_areia_margem":
			# Bloco isometrico de areia por variante: topo e
			# faces arenosas, detalhe da variante (mesmo sistema).
			var topo := Color(0.90, 0.78, 0.55)
			var topo_claro := Color(0.96, 0.87, 0.66)
			var lado := Color(0.82, 0.68, 0.45)
			var lado_claro := Color(0.89, 0.76, 0.53)
			match icon:
				"bloco_areia_classica":
					topo = Color(0.88, 0.79, 0.60)
					topo_claro = Color(0.94, 0.87, 0.70)
				"bloco_areia_molhada":
					topo = Color(0.80, 0.66, 0.45)
					topo_claro = Color(0.90, 0.78, 0.57)
					lado = Color(0.72, 0.57, 0.38)
					lado_claro = Color(0.80, 0.66, 0.45)
				"bloco_areia_duna":
					topo = Color(0.94, 0.85, 0.62)
					topo_claro = Color(0.98, 0.91, 0.73)
				"bloco_areia_grossa":
					topo = Color(0.85, 0.72, 0.50)
					topo_claro = Color(0.92, 0.81, 0.60)
					lado = Color(0.76, 0.62, 0.42)
				"bloco_areia_submersa":
					topo = Color(0.62, 0.80, 0.70)
					topo_claro = Color(0.76, 0.90, 0.80)
					lado = Color(0.52, 0.72, 0.62)
					lado_claro = Color(0.62, 0.80, 0.70)
				"bloco_areia_margem":
					topo = Color(0.84, 0.70, 0.48)
					topo_claro = Color(0.93, 0.81, 0.60)
			_r(c, Vector2(6, 14) * u, Vector2(24, 18) * u, lado)
			_r(c, Vector2(6, 14) * u, Vector2(12, 18) * u, lado_claro)
			_r(c, Vector2(6, 8) * u, Vector2(24, 9) * u, topo)
			_r(c, Vector2(10, 4) * u, Vector2(16, 7) * u, topo_claro)
			match icon:
				"bloco_areia_praia", "bloco_areia_conchas":
					_r(c, Vector2(11, 6) * u, Vector2(5, 4) * u,
							Color(0.99, 0.94, 0.88))
					_r(c, Vector2(22, 8) * u, Vector2(5, 4) * u,
							Color(0.97, 0.82, 0.72))
					if icon == "bloco_areia_praia":
						_r(c, Vector2(16, 10) * u, Vector2(5, 5) * u,
								Color(0.95, 0.65, 0.42))
				"bloco_areia_duna":
					_r(c, Vector2(12, 2) * u, Vector2(3, 8) * u,
							Color(0.72, 0.70, 0.42))
					_r(c, Vector2(21, 3) * u, Vector2(3, 7) * u,
							Color(0.78, 0.76, 0.48))
				"bloco_areia_grossa":
					_r(c, Vector2(11, 7) * u, Vector2(4, 3) * u,
							Color(0.62, 0.58, 0.52))
					_r(c, Vector2(22, 9) * u, Vector2(4, 3) * u,
							Color(0.70, 0.64, 0.55))
				"bloco_areia_molhada":
					_r(c, Vector2(12, 6) * u, Vector2(9, 3) * u,
							Color(0.98, 0.94, 0.84))
				"bloco_areia_margem":
					_r(c, Vector2(6, 12) * u, Vector2(24, 3) * u,
							Color(0.97, 0.99, 0.98))
				"bloco_areia_submersa":
					_r(c, Vector2(10, 5) * u, Vector2(16, 3) * u,
							Color(0.35, 0.78, 0.80))
		"bloco_pedra_rustica", "bloco_pedra_classica", \
				"bloco_pedra_aparelhada", "bloco_pedra_musgo", \
				"bloco_pedra_rachada", "bloco_pedra_seixos", \
				"bloco_pedra_ardosia", "bloco_pedra_arenito":
			# Bloco isometrico de pedra por variante: topo e
			# faces de pedra, detalhe da variante (mesmo sistema
			# dos blocos de grama/areia).
			var topo := Color(0.55, 0.57, 0.60)
			var topo_claro := Color(0.68, 0.70, 0.72)
			var lado := Color(0.44, 0.46, 0.50)
			var lado_claro := Color(0.54, 0.56, 0.59)
			match icon:
				"bloco_pedra_classica":
					topo = Color(0.60, 0.61, 0.63)
					topo_claro = Color(0.72, 0.73, 0.74)
				"bloco_pedra_aparelhada":
					topo = Color(0.63, 0.64, 0.66)
					topo_claro = Color(0.75, 0.76, 0.77)
					lado = Color(0.52, 0.53, 0.56)
					lado_claro = Color(0.62, 0.63, 0.65)
				"bloco_pedra_musgo":
					topo = Color(0.42, 0.56, 0.40)
					topo_claro = Color(0.54, 0.68, 0.48)
					lado = Color(0.38, 0.46, 0.38)
					lado_claro = Color(0.48, 0.56, 0.46)
				"bloco_pedra_ardosia":
					topo = Color(0.32, 0.36, 0.44)
					topo_claro = Color(0.44, 0.50, 0.60)
					lado = Color(0.25, 0.29, 0.37)
					lado_claro = Color(0.34, 0.39, 0.48)
				"bloco_pedra_arenito":
					topo = Color(0.80, 0.64, 0.44)
					topo_claro = Color(0.89, 0.75, 0.55)
					lado = Color(0.70, 0.54, 0.36)
					lado_claro = Color(0.79, 0.64, 0.45)
			_r(c, Vector2(6, 14) * u, Vector2(24, 18) * u, lado)
			_r(c, Vector2(6, 14) * u, Vector2(12, 18) * u, lado_claro)
			_r(c, Vector2(6, 8) * u, Vector2(24, 9) * u, topo)
			_r(c, Vector2(10, 4) * u, Vector2(16, 7) * u, topo_claro)
			match icon:
				"bloco_pedra_rustica", "bloco_pedra_seixos":
					_r(c, Vector2(10, 18) * u, Vector2(6, 5) * u, topo_claro)
					_r(c, Vector2(21, 24) * u, Vector2(6, 5) * u, topo)
					_r(c, Vector2(14, 6) * u, Vector2(5, 4) * u, lado_claro)
				"bloco_pedra_aparelhada", "bloco_pedra_arenito":
					_r(c, Vector2(6, 20) * u, Vector2(24, 2) * u, lado_claro)
					_r(c, Vector2(6, 26) * u, Vector2(24, 2) * u, lado_claro)
					_r(c, Vector2(17, 14) * u, Vector2(2, 6) * u, lado_claro)
				"bloco_pedra_musgo":
					_r(c, Vector2(9, 5) * u, Vector2(7, 5) * u,
							Color(0.30, 0.52, 0.28))
					_r(c, Vector2(21, 8) * u, Vector2(6, 4) * u,
							Color(0.36, 0.60, 0.32))
				"bloco_pedra_rachada":
					_r(c, Vector2(15, 5) * u, Vector2(3, 9) * u,
							Color(0.22, 0.23, 0.26))
					_r(c, Vector2(12, 10) * u, Vector2(3, 6) * u,
							Color(0.22, 0.23, 0.26))
					_r(c, Vector2(18, 18) * u, Vector2(3, 10) * u,
							Color(0.20, 0.21, 0.24))
				"bloco_pedra_ardosia":
					_r(c, Vector2(9, 6) * u, Vector2(10, 3) * u, topo_claro)
					_r(c, Vector2(19, 10) * u, Vector2(9, 3) * u, topo)
					_r(c, Vector2(8, 22) * u, Vector2(12, 3) * u, topo)
		"bloco_agua_turquesa", "bloco_agua_classica", \
				"bloco_agua_profunda", "bloco_agua_rasa", \
				"bloco_agua_correnteza", "bloco_agua_espuma", \
				"bloco_agua_lume", "bloco_agua_queda":
			# Bloco isometrico de agua por variante: topo
			# ondulado e faces translucidas na cor da
			# variante, detalhe proprio (mesmo sistema
			# dos blocos de grama/areia/pedra).
			var topo := Color(0.20, 0.78, 0.82, 0.92)
			var topo_claro := Color(0.45, 0.90, 0.92, 0.95)
			var lado := Color(0.12, 0.62, 0.72, 0.88)
			var lado_claro := Color(0.25, 0.74, 0.80, 0.90)
			match icon:
				"bloco_agua_classica":
					topo = Color(0.18, 0.62, 0.84, 0.92)
					topo_claro = Color(0.42, 0.78, 0.94, 0.95)
					lado = Color(0.12, 0.48, 0.72, 0.88)
					lado_claro = Color(0.24, 0.62, 0.84, 0.90)
				"bloco_agua_profunda":
					topo = Color(0.10, 0.38, 0.66, 0.96)
					topo_claro = Color(0.22, 0.54, 0.82, 0.96)
					lado = Color(0.07, 0.28, 0.54, 0.94)
					lado_claro = Color(0.15, 0.42, 0.70, 0.94)
				"bloco_agua_rasa":
					topo = Color(0.55, 0.90, 0.88, 0.82)
					topo_claro = Color(0.78, 0.97, 0.94, 0.88)
					lado = Color(0.42, 0.80, 0.80, 0.80)
					lado_claro = Color(0.62, 0.90, 0.88, 0.84)
				"bloco_agua_lume":
					topo = Color(0.12, 0.42, 0.62, 0.94)
					topo_claro = Color(0.25, 0.62, 0.82, 0.94)
					lado = Color(0.09, 0.32, 0.54, 0.92)
					lado_claro = Color(0.18, 0.50, 0.72, 0.92)
			_r(c, Vector2(6, 14) * u, Vector2(24, 18) * u, lado)
			_r(c, Vector2(6, 14) * u, Vector2(12, 18) * u, lado_claro)
			_r(c, Vector2(6, 8) * u, Vector2(24, 9) * u, topo)
			_r(c, Vector2(10, 4) * u, Vector2(16, 7) * u, topo_claro)
			match icon:
				"bloco_agua_turquesa", "bloco_agua_classica", \
						"bloco_agua_rasa":
					_r(c, Vector2(9, 7) * u, Vector2(9, 3) * u,
							Color(0.92, 1.0, 0.99, 0.95))
					_r(c, Vector2(20, 10) * u, Vector2(7, 3) * u,
							Color(0.92, 1.0, 0.99, 0.85))
				"bloco_agua_profunda":
					_r(c, Vector2(11, 20) * u, Vector2(4, 4) * u,
							Color(0.75, 0.92, 1.0, 0.80))
					_r(c, Vector2(21, 25) * u, Vector2(3, 3) * u,
							Color(0.75, 0.92, 1.0, 0.70))
				"bloco_agua_correnteza":
					_r(c, Vector2(8, 7) * u, Vector2(15, 3) * u,
							Color(0.94, 1.0, 0.99, 0.95))
					_r(c, Vector2(21, 5) * u, Vector2(7, 3) * u,
							Color(0.94, 1.0, 0.99, 0.95), 0.6)
					_r(c, Vector2(21, 10) * u, Vector2(7, 3) * u,
							Color(0.94, 1.0, 0.99, 0.95), -0.6)
				"bloco_agua_espuma", "bloco_agua_queda":
					_r(c, Vector2(8, 5) * u, Vector2(7, 5) * u,
							Color(0.97, 1.0, 0.99, 0.96))
					_r(c, Vector2(18, 7) * u, Vector2(8, 5) * u,
							Color(0.97, 1.0, 0.99, 0.92))
					_r(c, Vector2(12, 11) * u, Vector2(6, 4) * u,
							Color(0.97, 1.0, 0.99, 0.88))
					if icon == "bloco_agua_queda":
						_r(c, Vector2(11, 16) * u, Vector2(3, 13) * u,
								Color(0.88, 0.98, 1.0, 0.85))
						_r(c, Vector2(20, 16) * u, Vector2(3, 13) * u,
								Color(0.88, 0.98, 1.0, 0.75))
				"bloco_agua_lume":
					_r(c, Vector2(10, 6) * u, Vector2(4, 4) * u,
							Color(0.45, 1.0, 0.92, 0.98))
					_r(c, Vector2(21, 9) * u, Vector2(3, 3) * u,
							Color(0.45, 1.0, 0.92, 0.95))
					_r(c, Vector2(15, 21) * u, Vector2(3, 3) * u,
							Color(0.45, 1.0, 0.92, 0.90))
		"cama":
			_r(c, Vector2(3, 22) * u, Vector2(30, 8) * u, COL_LEAF)
			_r(c, Vector2(5, 15) * u, Vector2(11, 7) * u, Color(0.55, 0.75, 0.40))
			_r(c, Vector2(20, 24) * u, Vector2(12, 5) * u, Color(0.18, 0.45, 0.20))
		"machado":
			_r(c, Vector2(15, 10) * u, Vector2(6, 24) * u, COL_WOOD_DARK)
			_r(c, Vector2(6, 5) * u, Vector2(24, 9) * u, COL_METAL)
		"picareta":
			_r(c, Vector2(15, 10) * u, Vector2(6, 24) * u, COL_WOOD_DARK)
			_r(c, Vector2(4, 5) * u, Vector2(28, 7) * u, COL_METAL)
		"facao":
			_r(c, Vector2(15, 22) * u, Vector2(6, 12) * u, COL_WOOD_DARK)
			_r(c, Vector2(15, 4) * u, Vector2(6, 20) * u, COL_METAL)
		"pa":
			_r(c, Vector2(15, 4) * u, Vector2(6, 20) * u, COL_WOOD_DARK)
			_r(c, Vector2(10, 24) * u, Vector2(16, 10) * u, COL_METAL)
		"foto":
			# Câmara do modo foto: corpo areia, topo turquesa,
			# lente escura com brilho e ponto do obturador.
			_r(c, Vector2(3, 11) * u, Vector2(30, 20) * u, COL_SAND)
			_r(c, Vector2(12, 6) * u, Vector2(12, 7) * u, COL_TEAL)
			_r(c, Vector2(11, 15) * u, Vector2(14, 14) * u, COL_WOOD_DARK)
			_r(c, Vector2(14, 18) * u, Vector2(8, 8) * u, COL_TEAL)
			_r(c, Vector2(16, 20) * u, Vector2(3, 3) * u, COL_CREAM)
			_r(c, Vector2(27, 8) * u, Vector2(5, 4) * u, COL_FLAME)
		"config":
			# Engrenagem: braços em cruz + centro + furo.
			_r(c, Vector2(14, 2) * u, Vector2(8, 32) * u, COL_SAND)
			_r(c, Vector2(2, 14) * u, Vector2(32, 8) * u, COL_SAND)
			_r(c, Vector2(6, 6) * u, Vector2(24, 24) * u, COL_SAND, 0.78)
			_r(c, Vector2(11, 11) * u, Vector2(14, 14) * u, COL_WOOD_DARK)
			_r(c, Vector2(15, 15) * u, Vector2(6, 6) * u, COL_SAND)
		"sol":
			# Sol: disco amarelo + 4 raios curtos.
			_r(c, Vector2(16, 2) * u, Vector2(4, 6) * u, COL_MOON)
			_r(c, Vector2(16, 28) * u, Vector2(4, 6) * u, COL_MOON)
			_r(c, Vector2(2, 16) * u, Vector2(6, 4) * u, COL_MOON)
			_r(c, Vector2(28, 16) * u, Vector2(6, 4) * u, COL_MOON)
			_r(c, Vector2(11, 11) * u, Vector2(14, 14) * u, COL_MOON)
		"lua":
			_r(c, Vector2(10, 5) * u, Vector2(16, 26) * u, Color(0.85, 0.90, 1.0))
			_r(c, Vector2(18, 9) * u, Vector2(12, 18) * u, Color(0.55, 0.60, 0.85))
		"bussola":
			# Bússola: anel de areia + agulha vermelha/branca.
			_r(c, Vector2(10, 10) * u, Vector2(16, 16) * u, COL_SAND)
			_r(c, Vector2(13, 13) * u, Vector2(10, 10) * u, Color(0.25, 0.30, 0.38))
			_r(c, Vector2(16, 14) * u, Vector2(4, 8) * u, Color(0.90, 0.25, 0.20), 0.6)
			_r(c, Vector2(16, 14) * u, Vector2(4, 8) * u, COL_CREAM, -0.6)
		"retrato":
			# Rosto do Nino: cabeça grande, cabelo escuro, olhos, sorriso.
			_r(c, Vector2(7, 9) * u, Vector2(22, 22) * u, COL_SKIN)
			_r(c, Vector2(7, 4) * u, Vector2(22, 9) * u, Color(0.20, 0.14, 0.10))
			_r(c, Vector2(7, 9) * u, Vector2(5, 6) * u, Color(0.20, 0.14, 0.10))
			_r(c, Vector2(24, 9) * u, Vector2(5, 6) * u, Color(0.20, 0.14, 0.10))
			_r(c, Vector2(12, 17) * u, Vector2(3, 4) * u, Color(0.12, 0.10, 0.08))
			_r(c, Vector2(21, 17) * u, Vector2(3, 4) * u, Color(0.12, 0.10, 0.08))
			_r(c, Vector2(14, 25) * u, Vector2(8, 2) * u, Color(0.55, 0.25, 0.20))
			_r(c, Vector2(9, 31) * u, Vector2(18, 4) * u, Color(0.16, 0.55, 0.62))
		# Ícones de recursos (grupo 1: a cápsula do topo usa estes
		# ícones desenhados em vez dos quadrados coloridos — o
		# mesmo traço dos ícones da Mochila e do caderno).
		"madeira":
			# Tronco: duas tábuas cruzadas + topo claro do corte.
			_r(c, Vector2(3, 20) * u, Vector2(28, 9) * u, Color(0.58, 0.40, 0.20), -0.12)
			_r(c, Vector2(6, 7) * u, Vector2(24, 8) * u, Color(0.45, 0.30, 0.16), 0.18)
			_r(c, Vector2(27, 20) * u, Vector2(5, 9) * u, Color(0.72, 0.55, 0.32), -0.12)
		"folhas":
			# Folha: losango verde + nervura clara.
			_r(c, Vector2(9, 9) * u, Vector2(18, 18) * u, COL_LEAF, PI * 0.25)
			_r(c, Vector2(14, 14) * u, Vector2(8, 8) * u, Color(0.45, 0.70, 0.28), PI * 0.25)
		"pedra":
			# Pedra: bloco cinzento + pedra escura em cima.
			_r(c, Vector2(5, 18) * u, Vector2(26, 14) * u, Color(0.55, 0.57, 0.62))
			_r(c, Vector2(14, 8) * u, Vector2(12, 12) * u, Color(0.38, 0.40, 0.45))
		"sucata":
			# Sucata: chapa de metal + faixa azul dos destroços.
			_r(c, Vector2(4, 14) * u, Vector2(28, 12) * u, Color(0.78, 0.80, 0.83))
			_r(c, Vector2(4, 19) * u, Vector2(28, 4) * u, Color(0.25, 0.45, 0.65))
			_r(c, Vector2(22, 6) * u, Vector2(8, 8) * u, Color(0.55, 0.58, 0.62))
		"minerio":
			# Minério: rocha escura + dois cristais roxos.
			_r(c, Vector2(6, 18) * u, Vector2(24, 14) * u, Color(0.30, 0.30, 0.38))
			_r(c, Vector2(12, 6) * u, Vector2(8, 14) * u, Color(0.72, 0.45, 0.85), 0.3)
			_r(c, Vector2(22, 10) * u, Vector2(6, 10) * u, Color(0.85, 0.65, 0.95), -0.3)
		"calor":
			# Chama (fallback desenhado do ícone de calor).
			_r(c, Vector2(13, 12) * u, Vector2(10, 18) * u, COL_FLAME)
			_r(c, Vector2(15, 18) * u, Vector2(6, 12) * u, COL_MOON)
		"floco":
			# Floco de neve (fallback desenhado): três barras
			# cruzadas em azul pálido.
			_r(c, Vector2(17, 3) * u, Vector2(2, 30) * u, Color(0.65, 0.80, 1.0), 0.0)
			_r(c, Vector2(17, 3) * u, Vector2(2, 30) * u, Color(0.65, 0.80, 1.0), 1.047)
			_r(c, Vector2(17, 3) * u, Vector2(2, 30) * u, Color(0.65, 0.80, 1.0), -1.047)
		_:
			_r(c, Vector2(10, 10) * u, Vector2(16, 16) * u, COL_LEAF)


static func _draw_icone_muro(c: Control, icon: String,
		u: float) -> void:
	# Muro por variante/peca (mesmo sistema de retangulos):
	# corpo na cor da variante, remate no topo e a forma da
	# peca (reto/canto/T/extremidade/portao com lintel).
	var resto := icon.trim_prefix("muro_")
	var peca := "reto"
	for sufixo in ["canto", "juncao_t", "extremidade",
			"portao", "reto"]:
		if resto.ends_with("_" + sufixo):
			peca = sufixo
			resto = resto.trim_suffix("_" + sufixo)
			break
	var corpo := Color(0.58, 0.54, 0.48)
	var claro := Color(0.72, 0.68, 0.60)
	var escuro := Color(0.42, 0.38, 0.33)
	match resto:
		"pedra_aparelhada":
			corpo = Color(0.72, 0.70, 0.66)
			claro = Color(0.84, 0.82, 0.78)
			escuro = Color(0.52, 0.50, 0.47)
		"tabuas", "palicada":
			corpo = Color(0.58, 0.40, 0.20)
			claro = Color(0.72, 0.52, 0.28)
			escuro = COL_WOOD_DARK
		"taipa":
			corpo = Color(0.78, 0.62, 0.42)
			claro = Color(0.72, 0.38, 0.24)
			escuro = COL_WOOD_DARK
		"tijolo":
			corpo = Color(0.72, 0.36, 0.26)
			claro = Color(0.84, 0.48, 0.34)
			escuro = Color(0.52, 0.26, 0.19)
		"ruina":
			corpo = Color(0.50, 0.54, 0.44)
			claro = Color(0.32, 0.58, 0.24)
			escuro = Color(0.36, 0.40, 0.32)
		"bambu":
			corpo = Color(0.62, 0.72, 0.34)
			claro = Color(0.78, 0.86, 0.46)
			escuro = Color(0.45, 0.55, 0.24)
	match peca:
		"canto":
			_r(c, Vector2(4, 12) * u, Vector2(20, 18) * u, corpo)
			_r(c, Vector2(4, 12) * u, Vector2(8, 18) * u, escuro)
			_r(c, Vector2(20, 4) * u, Vector2(12, 26) * u, corpo)
			_r(c, Vector2(20, 4) * u, Vector2(12, 5) * u, claro)
			_r(c, Vector2(4, 12) * u, Vector2(20, 5) * u, claro)
		"juncao_t":
			_r(c, Vector2(3, 10) * u, Vector2(30, 12) * u, corpo)
			_r(c, Vector2(3, 10) * u, Vector2(30, 4) * u, claro)
			_r(c, Vector2(14, 10) * u, Vector2(8, 22) * u, corpo)
			_r(c, Vector2(14, 10) * u, Vector2(8, 4) * u, escuro)
		"extremidade":
			_r(c, Vector2(3, 14) * u, Vector2(20, 16) * u, corpo)
			_r(c, Vector2(3, 14) * u, Vector2(20, 4) * u, claro)
			_r(c, Vector2(23, 7) * u, Vector2(9, 23) * u, escuro)
			_r(c, Vector2(22, 4) * u, Vector2(11, 5) * u, claro)
		"portao":
			_r(c, Vector2(3, 8) * u, Vector2(7, 24) * u, escuro)
			_r(c, Vector2(26, 8) * u, Vector2(7, 24) * u, escuro)
			_r(c, Vector2(2, 4) * u, Vector2(32, 6) * u, claro)
			var folha := corpo
			if resto in ["pedra_rustica", "pedra_aparelhada",
					"ruina"]:
				folha = Color(0.58, 0.40, 0.20)
			_r(c, Vector2(11, 13) * u, Vector2(14, 19) * u, folha)
			_r(c, Vector2(11, 18) * u, Vector2(14, 3) * u, escuro)
			_r(c, Vector2(17, 13) * u, Vector2(2, 19) * u, escuro)
			_r(c, Vector2(21, 24) * u, Vector2(3, 3) * u, COL_MOON)
		_:
			_r(c, Vector2(3, 12) * u, Vector2(30, 18) * u, corpo)
			_r(c, Vector2(3, 12) * u, Vector2(30, 5) * u, claro)
			_r(c, Vector2(3, 21) * u, Vector2(30, 3) * u, escuro)
			_r(c, Vector2(12, 12) * u, Vector2(3, 18) * u, escuro)
			_r(c, Vector2(23, 12) * u, Vector2(3, 18) * u, escuro)
	if resto == "ruina":
		_r(c, Vector2(8, 8) * u, Vector2(7, 5) * u, claro)
		_r(c, Vector2(24, 26) * u, Vector2(6, 4) * u, claro)
	elif resto == "palicada" and peca == "reto":
		for px in [6, 14, 22]:
			_r(c, Vector2(px, 7) * u, Vector2(5, 6) * u, claro, 0.78)


static func _squash_kill(btn: Button) -> void:
	if btn.has_meta("squash_tween"):
		var tw: Tween = btn.get_meta("squash_tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()


static func _squash_down(btn: Button) -> void:
	# Premir: encolhe para 0,93 em 0,06 s.
	if btn == null or not is_instance_valid(btn):
		return
	_squash_kill(btn)
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween()
	btn.set_meta("squash_tween", tw)
	tw.tween_property(btn, "scale", Vector2(0.93, 0.93), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _squash_up(btn: Button) -> void:
	# Soltar: volta a 1,0 em 0,12 s.
	if btn == null or not is_instance_valid(btn):
		return
	_squash_kill(btn)
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween()
	btn.set_meta("squash_tween", tw)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _is_botao_circular(btn: Button) -> bool:
	# Um BotaoCircular já traz o estilo do guia (madeira +
	# rebordo dourado, cena botao_circular.tscn): nunca se lhe
	# aplica o tema antigo por cima (estragava o estilo, punha
	# um segundo tween de escala e desenhava o ícone duas vezes).
	# Verificação pelo caminho do script — sem depender da
	# classe global estar registada na altura do parse.
	var sc := btn.get_script() as Script
	return sc != null and sc.resource_path == "res://ui/botao_circular.gd"


static func style_pill(btn: Button, icon: String = "") -> void:
	# Pílula do guia (ex.: "Mover Fogueira"): as mesmas cores
	# do botão circular — madeira #5A3E28 (alfa 235), rebordo
	# dourado #C8A165 de 3 px — com raio 18 px (não 999) e
	# margens 14/6. Premida: madeira #3E291A, rebordo #F0C987.
	# Ícone desenhado à esquerda + texto num Label filho, como
	# no style_button, para o ThemedButtons.set_text() continuar
	# a funcionar ("Mover Fogueira" / "Mover Abrigo").
	if btn == null:
		return
	if _is_botao_circular(btn):
		return
	if bool(btn.get_meta("themed", false)):
		return
	btn.set_meta("themed", true)
	# Guia passo 4: sem contorno de foco no mobile e sem o toque
	# vazar para a cena 3D (a pílula Mover era Button.new() sem
	# focus_mode — o padrão do Button é FOCUS_ALL).
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	var tb_script: GDScript = load("res://ui/themed_buttons.gd")
	btn.button_down.connect(Callable(tb_script, "_squash_down").bind(btn))
	btn.button_up.connect(Callable(tb_script, "_squash_up").bind(btn))
	var normal := IlhaGohud.estilo_box("Pilula", "normal")
	var hover := IlhaGohud.estilo_box("Pilula", "hover")
	var pressed := IlhaGohud.estilo_box("Pilula", "pressed")
	var disabled := IlhaGohud.estilo_box("Pilula", "disabled")
	var focus := IlhaGohud.estilo_box("Pilula", "focus")
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", focus)
	_aplicar_cores_fonte(btn, "Pilula")
	var label_text := btn.text
	btn.text = ""
	var h: float = btn.custom_minimum_size.y if btn.custom_minimum_size.y > 0.0 else 48.0
	var isize := 34.0
	if icon != "":
		_draw_icon(btn, icon, Vector2(14, (h - isize) * 0.5), isize)
	_rotulo(btn, label_text)


static func style_button(btn: Button, kind: String, icon: String = "") -> void:
	# Aplica o tema a um botão do HUD. kind: "primary" (turquesa,
	# ação principal), "wood" (madeira, secundária), "dark"
	# (folha escura, Pular/Agachar/Cancelar), "leaf" (folha).
	if btn == null:
		return
	if _is_botao_circular(btn):
		return
	if bool(btn.get_meta("themed", false)):
		return
	btn.set_meta("themed", true)
	# Guia passo 4: sem contorno de foco no mobile e sem o toque
	# vazar para a cena 3D. Centralizado aqui para cobrir TODOS
	# os botões temáticos (Mover, Equipar, Fechar, opções de
	# sono, Guardar/Carregar...) — vários eram Button.new() sem
	# focus_mode, e o padrão do Button é FOCUS_ALL.
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	var tb_script: GDScript = load("res://ui/themed_buttons.gd")
	btn.button_down.connect(Callable(tb_script, "_squash_down").bind(btn))
	btn.button_up.connect(Callable(tb_script, "_squash_up").bind(btn))
	var tipo := _tipo_botao(kind)
	var radius := 16
	var icon_only := btn.text == "" and icon != ""
	if icon_only:
		var bw2: float = btn.size.x if btn.size.x > 0.0 else btn.custom_minimum_size.x
		var bh2: float = btn.size.y if btn.size.y > 0.0 else btn.custom_minimum_size.y
		radius = int(minf(bw2, bh2) * 0.5) if minf(bw2, bh2) > 0.0 else 36
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(state, _estilo_botao(tipo, state, radius))
	_aplicar_cores_fonte(btn, tipo)
	var label_text := btn.text
	btn.text = ""
	if icon_only:
		# Ícone solto no botão: 52 px num botão de 96 px e 38 px
		# num botão de 68 px — margem limpa de 22 px / 15 px até
		# à borda, para o glifo nunca encostar no rebordo
		# (antes 56/44 px, margem de 20/12 px). O desenho em si
		# ocupa ~89% desta caixa (ver _draw_icon), por isso o
		# glifo fica a ~24/17 px da borda do botão.
		var sz := 38.0
		var bw: float = btn.size.x if btn.size.x > 0.0 else btn.custom_minimum_size.x
		var bh: float = btn.size.y if btn.size.y > 0.0 else btn.custom_minimum_size.y
		if bw >= 96.0:
			sz = 52.0
		_draw_icon(btn, icon, Vector2((bw - sz) * 0.5, (bh - sz) * 0.5), sz)
		return
	# Ícone à esquerda (36 px) + texto num Label filho à direita.
	var h: float = btn.custom_minimum_size.y if btn.custom_minimum_size.y > 0.0 else 68.0
	var isize := 34.0 if h >= 64.0 else 28.0
	_draw_icon(btn, icon, Vector2(14, (h - isize) * 0.5), isize)
	_rotulo(btn, label_text)


static func set_text(btn: Button, txt: String) -> void:
	# Muda o texto de um botão temático (o Label filho, se existir).
	if btn == null:
		return
	if btn.has_meta("themed_label"):
		var lab: Label = btn.get_meta("themed_label") as Label
		if lab != null:
			lab.text = txt
			return
	btn.text = txt


static func get_text(btn: Button) -> String:
	if btn == null:
		return ""
	if btn.has_meta("themed_label"):
		var lab: Label = btn.get_meta("themed_label") as Label
		if lab != null:
			return lab.text
	return btn.text


static func _draw_icone_casa(c: Control, icon: String,
		u: float) -> void:
	# Casa com telhado por variante (mesmo sistema de
	# retangulos): paredes creme/pedra, telhado na cor e
	# forma da variante, porta e janela.
	var resto := icon.trim_prefix("casa_telhado_")
	var parede := Color(0.94, 0.88, 0.76)
	var telhado := Color(0.78, 0.36, 0.22)
	var telhado_claro := Color(0.90, 0.50, 0.30)
	match resto:
		"ardosia":
			parede = Color(0.72, 0.70, 0.66)
			telhado = Color(0.36, 0.42, 0.52)
			telhado_claro = Color(0.52, 0.60, 0.72)
		"palha", "piramide_palha":
			parede = Color(0.92, 0.82, 0.62)
			telhado = Color(0.82, 0.64, 0.30)
			telhado_claro = Color(0.94, 0.78, 0.42)
		"tabuas":
			telhado = Color(0.58, 0.40, 0.20)
			telhado_claro = Color(0.72, 0.52, 0.28)
		"verde":
			telhado = Color(0.16, 0.52, 0.38)
			telhado_claro = Color(0.28, 0.68, 0.48)
		"mansarda":
			parede = Color(0.72, 0.70, 0.66)
			telhado = Color(0.42, 0.32, 0.24)
			telhado_claro = Color(0.78, 0.36, 0.22)
	# paredes + fundacao
	_r(c, Vector2(7, 18) * u, Vector2(22, 14) * u, parede)
	_r(c, Vector2(5, 30) * u, Vector2(26, 3) * u,
		Color(0.58, 0.54, 0.48))
	# telhado: duas aguas (piramide/mansarda mais altas,
	# uma agua inclinada, concavo com pontas levantadas)
	if resto == "tabuas":
		_r(c, Vector2(3, 8) * u, Vector2(30, 7) * u,
			telhado, 0.22)
		_r(c, Vector2(3, 8) * u, Vector2(30, 3) * u,
			telhado_claro, 0.22)
	elif resto in ["piramide_palha", "palha", "mansarda"]:
		_r(c, Vector2(4, 12) * u, Vector2(20, 7) * u,
			telhado, -0.62)
		_r(c, Vector2(13, 12) * u, Vector2(20, 7) * u,
			telhado_claro, 0.62)
		_r(c, Vector2(16, 2) * u, Vector2(4, 5) * u,
			telhado_claro)
	else:
		_r(c, Vector2(3, 13) * u, Vector2(19, 7) * u,
			telhado, -0.48)
		_r(c, Vector2(14, 13) * u, Vector2(19, 7) * u,
			telhado_claro, 0.48)
		if resto == "concavo":
			_r(c, Vector2(1, 10) * u, Vector2(6, 4) * u,
				telhado_claro, -0.7)
			_r(c, Vector2(29, 10) * u, Vector2(6, 4) * u,
				telhado_claro, 0.7)
		if resto in ["ceramica", "ardosia"]:
			_r(c, Vector2(25, 4) * u, Vector2(4, 8) * u,
				Color(0.58, 0.54, 0.48))
	# porta + janela
	_r(c, Vector2(10, 22) * u, Vector2(6, 10) * u,
		Color(0.58, 0.40, 0.20))
	_r(c, Vector2(20, 21) * u, Vector2(6, 6) * u,
		Color(0.55, 0.75, 0.95))
	_r(c, Vector2(22, 21) * u, Vector2(2, 6) * u,
		Color(0.58, 0.40, 0.20))
