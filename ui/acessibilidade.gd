extends RefCounted
## Acessibilidade visual do LUME (2026-12-19).
##
## Aplica, sem reconstruir o HUD, duas preferencias persistentes:
## escala de texto (100/115/130%) e alto contraste. A base de
## cada fonte/cor e guardada em metadata na primeira visita, para
## voltar exatamente ao visual aprovado quando a opcao desliga e
## para controles criados depois (Mochila, dialogos, Livro)
## receberem a mesma regra na reaplicacao periodica do main.gd.
## Nao muda layout, areas de toque, save nem mecanicas.

const META_FONTE_BASE := "acess_fonte_base"
const META_COR_BASE := "acess_cor_base"
const META_COR_TINHA := "acess_cor_tinha_override"
const META_SOMBRA_BASE := "acess_sombra_base"
const META_SOMBRA_TINHA := "acess_sombra_tinha_override"
const META_CONTORNO_BASE := "acess_contorno_base"
const META_CONTORNO_TINHA := "acess_contorno_tinha_override"
const META_CONTORNO_COR_BASE := "acess_contorno_cor_base"
const META_CONTORNO_COR_TINHA := "acess_contorno_cor_tinha_override"


static func aplicar(raiz: Node, escala: float, alto_contraste: bool) -> void:
	if raiz == null:
		return
	var fila: Array[Node] = [raiz]
	while not fila.is_empty():
		var no: Node = fila.pop_back()
		if no is Label or no is Button:
			_aplicar_controle(no as Control, escala, alto_contraste)
		for filho in no.get_children():
			fila.append(filho)


static func _aplicar_controle(c: Control, escala: float,
		alto_contraste: bool) -> void:
	# BotaoCircular e so icone: o texto redundante vive num Label
	# filho proprio e escala como qualquer outro rotulo.
	if not c.has_meta(META_FONTE_BASE):
		c.set_meta(META_FONTE_BASE, c.get_theme_font_size("font_size"))
	var base := int(c.get_meta(META_FONTE_BASE))
	if base > 0:
		c.add_theme_font_size_override("font_size",
			maxi(10, int(round(float(base) * escala))))
	_guardar_cor(c, "font_color", META_COR_BASE, META_COR_TINHA)
	_guardar_cor(c, "font_shadow_color", META_SOMBRA_BASE,
		META_SOMBRA_TINHA)
	_guardar_cor(c, "font_outline_color", META_CONTORNO_COR_BASE,
		META_CONTORNO_COR_TINHA)
	if not c.has_meta(META_CONTORNO_BASE):
		c.set_meta(META_CONTORNO_TINHA,
			c.has_theme_constant_override("outline_size"))
		c.set_meta(META_CONTORNO_BASE,
			c.get_theme_constant("outline_size"))
	if alto_contraste:
		# Branco quente sobre contorno/sombra pretos: legivel sobre
		# madeira, areia, agua e noite, sem depender so da cor.
		c.add_theme_color_override("font_color",
			Color(1.0, 0.99, 0.92))
		c.add_theme_color_override("font_shadow_color",
			Color(0.0, 0.0, 0.0, 0.95))
		c.add_theme_color_override("font_outline_color",
			Color(0.0, 0.0, 0.0, 0.95))
		c.add_theme_constant_override("outline_size", 5)
		c.add_theme_constant_override("shadow_offset_x", 2)
		c.add_theme_constant_override("shadow_offset_y", 2)
		if c is Button:
			var b := c as Button
			b.add_theme_color_override("font_hover_color",
				Color(1.0, 0.94, 0.62))
			b.add_theme_color_override("font_pressed_color",
				Color(1.0, 0.94, 0.62))
			b.add_theme_color_override("font_focus_color",
				Color(1.0, 0.99, 0.92))
	else:
		_repor_cor(c, "font_color", META_COR_BASE, META_COR_TINHA)
		_repor_cor(c, "font_shadow_color", META_SOMBRA_BASE,
			META_SOMBRA_TINHA)
		_repor_cor(c, "font_outline_color", META_CONTORNO_COR_BASE,
			META_CONTORNO_COR_TINHA)
		if bool(c.get_meta(META_CONTORNO_TINHA)):
			c.add_theme_constant_override("outline_size",
				int(c.get_meta(META_CONTORNO_BASE)))
		else:
			c.remove_theme_constant_override("outline_size")
		if c is Button:
			var b := c as Button
			for nome in ["font_hover_color", "font_pressed_color",
					"font_focus_color"]:
				# As cores de estado aprovadas vivem no tema dos
				# botoes; remover o override de contraste repoe-as.
				if b.has_theme_color_override(nome):
					b.remove_theme_color_override(nome)


static func _guardar_cor(c: Control, nome: String, meta_valor: String,
		meta_tinha: String) -> void:
	if c.has_meta(meta_valor):
		return
	c.set_meta(meta_tinha, c.has_theme_color_override(nome))
	c.set_meta(meta_valor, c.get_theme_color(nome))


static func _repor_cor(c: Control, nome: String, meta_valor: String,
		meta_tinha: String) -> void:
	if bool(c.get_meta(meta_tinha)):
		c.add_theme_color_override(nome, c.get_meta(meta_valor))
	else:
		c.remove_theme_color_override(nome)
