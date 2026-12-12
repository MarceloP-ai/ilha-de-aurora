extends Node3D
## LABORATÓRIO — Nova Mochila com Livro de Sobrevivência (protótipo).
## Pedido do Marcelo (2026-12-12): ao abrir a Mochila, duas secções
## — INVENTÁRIO e LIVRO — e ícones interativos em vez de cartões
## com nomes. O livro guarda os crafts BÁSICOS (sem mesa de
## crafting): abrir o livro, tocar num craft, ver os itens
## necessários (tenho/preciso) e criar só com tudo no inventário.
## A mesa de crafting vem DEPOIS, para crafts avançados/evolução
## de construções: aqui a "Fogueira forte" já aparece travada com
## essa nota, para a estrutura de gating ficar provada.
##
## Divisão registada (ver MochilaLivro.md):
##  BÁSICOS (livro, em qualquer lugar): Machado, Picareta, Facão,
##  Pá, Tocha, Reparar, e as construções de posicionar Fogueira,
##  Abrigo e Cama de folhas.
##  MESA FUTURA: Fogueira forte (evolução) e crafts avançados.
##
## Liga-se aos sistemas REAIS da produção (Recursos, Ferramentas,
## Posicionamento da cena main.tscn instanciada ao lado): criar
## desconta de verdade e equipar equipa de verdade. Produção
## intocada — isto é só a prévia para aprovação.
## Semente de laboratório: inventário inicial para a prévia ter
## crafts possíveis e impossíveis (madeira 6, folhas 3, pedra 2,
## sucata 1, minério 1).

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const COL_TEXT := Color(0.25, 0.16, 0.08)
const COL_MUTED := Color(0.48, 0.36, 0.20)
const COL_OK := Color(0.16, 0.55, 0.22)
const COL_BAD := Color(0.85, 0.22, 0.16)
const COL_LEAF := Color(0.32, 0.58, 0.18)

const ITEM_NAMES := {
	"madeira": "Madeira", "folhas": "Folhas", "pedra": "Pedra",
	"sucata": "Sucata", "minerio": "Minério", "machado": "Machado",
	"picareta": "Picareta", "facao": "Facão", "pa": "Pá",
	"tocha": "Tocha", "fogueira": "Fogueira", "abrigo": "Abrigo",
	"cama": "Cama de folhas", "fogueira_forte": "Fogueira forte",
}
const ITEM_DESCS := {
	"madeira": "Troncos da floresta, para construir e acender fogo.",
	"folhas": "Dos arbustos e palmeiras, para a cama e para a tocha.",
	"pedra": "Pedras da praia, para a fogueira e ferramentas.",
	"sucata": "Metal dos destroços do avião, resto do acidente.",
	"minerio": "Cristais roxos da rocha dura, para reparar ferramentas.",
	"machado": "Corta madeira com 1 golpe.",
	"picareta": "Parte pedra e rocha dura. Sem ela, a rocha não cede.",
	"facao": "Corta folhas com um golpe lateral. De 2 em 2, +1 folha.",
	"pa": "Escava os montes de areia da praia sul.",
	"tocha": "Luz que acompanha o Nino à noite e aquece.",
	"fogueira": "Fogueira para posicionar na ilha. Aquece à noite.",
	"abrigo": "Abrigo simples para posicionar. Protege do frio.",
	"cama": "Cama de folhas para posicionar. Dormir passa a noite.",
	"fogueira_forte": "Evolução da fogueira: chamas e luz maiores, até Nv 3.",
}
const INV_ORDER: Array = ["madeira", "folhas", "pedra", "sucata", "minerio",
	"machado", "picareta", "facao", "pa", "tocha", "fogueira", "cama"]
const TOOL_IDS: Array = ["machado", "picareta", "facao", "pa"]
# Custos lidos dos sistemas reais quando existem (ferramentas e
# posicionamento); tocha/fogueira_forte espelham RECIPES de
# resources.gd (constante sem getter público).
const COST_TOCHA := {"madeira": 2, "folhas": 1}
const COST_FOGUEIRA_FORTE := {"madeira": 3, "pedra": 2}

var _ilha: Node = null
var _resources: Node = null
var _tools: Node = null
var _placement: Node = null
var _nino: Node3D = null

var _root: Control = null
var _reopen_btn: Button = null
var _aba := "inventario"  # "inventario" | "livro"
var _livro_aberto := false
var _tab_btns := {}
var _pag_inv: Control = null
var _pag_livro: Control = null
var _livro_fechado: Control = null
var _livro_aberto_ui: Control = null
var _toast_lab: Label = null

var _inv_btns := {}       # key -> Button
var _inv_qty := {}        # key -> Label (badge)
var _inv_bars := {}       # tool -> ProgressBar
var _sel_item := ""
var _det_icon: Control = null
var _det_title: Label = null
var _det_desc: Label = null
var _equip_btn: Button = null

var _craft_btns := {}     # craft_id -> Button
var _craft_grid: GridContainer = null
var _sel_craft := ""
var _craft_icon: Control = null
var _craft_title: Label = null
var _craft_desc: Label = null
var _ing_box: VBoxContainer = null
var _craft_note: Label = null
var _craft_action: Button = null

var _equip_labels := {}
var _vp_nino: Node3D = null
var _vp_world: Node3D = null
var _vp_arm_l: Node3D = null
var _vp_arm_r: Node3D = null
var _vp_copies: Array = []
var _vp_time := 0.0


func _ready() -> void:
	_ilha = get_node_or_null("Ilha")
	if _ilha == null:
		push_error("MochilaLivro lab: falta o nó Ilha (main.tscn)")
		return
	# Espera a main construir os sistemas (setup no _ready dela).
	await get_tree().process_frame
	await get_tree().process_frame
	_resources = _ilha.get_node_or_null("Recursos")
	_tools = _ilha.get_node_or_null("Ferramentas")
	_placement = _ilha.get_node_or_null("Posicionamento")
	_nino = _ilha.get_node_or_null("Nino") as Node3D
	# Semente da prévia + Nino acordado (posicionar exige não estar
	# deitado/a acordar — is_busy).
	if _resources != null and _resources.has_method("debug_set_inventory"):
		_resources.debug_set_inventory(
			{"madeira": 6, "folhas": 3, "pedra": 2, "sucata": 1, "minerio": 1})
	if _nino != null and _nino.has_method("wake_up_slow"):
		_nino.wake_up_slow()
	_build_ui()
	_refresh_all()


# ------------------------------------------------------------------
# API para a sonda / prévia
# ------------------------------------------------------------------
func abrir_mochila() -> void:
	_root.visible = true
	_reopen_btn.visible = false
	_refresh_all()


func fechar_mochila() -> void:
	_root.visible = false
	_reopen_btn.visible = true


func mostrar_aba(aba: String) -> void:
	if aba != "inventario" and aba != "livro":
		return
	_aba = aba
	_pag_inv.visible = aba == "inventario"
	_pag_livro.visible = aba == "livro"
	for k in _tab_btns:
		var b: Button = _tab_btns[k]
		var sel: bool = k == aba
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state,
				IlhaGohud.estilo_box("AbaSelecionada" if sel else "Aba", "normal"))
	_refresh_all()


func abrir_livro() -> void:
	_livro_aberto = true
	_livro_fechado.visible = false
	_livro_aberto_ui.visible = true
	_refresh_crafts()


func fechar_livro() -> void:
	_livro_aberto = false
	_livro_fechado.visible = true
	_livro_aberto_ui.visible = false


func selecionar_item(key: String) -> void:
	_sel_item = key
	_refresh_inventory()


func selecionar_craft(craft_id: String) -> void:
	_sel_craft = craft_id
	_refresh_crafts()


func estado() -> Dictionary:
	return {"aba": _aba, "livro_aberto": _livro_aberto,
		"sel_item": _sel_item, "sel_craft": _sel_craft,
		"craft_ativo": _craft_action != null and not _craft_action.disabled,
		"aberta": _root != null and _root.visible}


# ------------------------------------------------------------------
# Dados de craft
# ------------------------------------------------------------------
func _craft_entries() -> Array:
	# Básicos primeiro; reparos só para ferramentas tidas e gastas;
	# a evolução travada no fim, a mostrar o gating da mesa futura.
	var out: Array = []
	for tid in TOOL_IDS:
		out.append({"id": tid, "kind": "tool", "grupo": "Ferramentas"})
	out.append({"id": "tocha", "kind": "recipe", "grupo": "Fogo e luz"})
	out.append({"id": "fogueira", "kind": "build", "grupo": "Construir"})
	out.append({"id": "abrigo", "kind": "build", "grupo": "Construir"})
	out.append({"id": "cama", "kind": "build", "grupo": "Construir"})
	if _tools != null:
		for tid in TOOL_IDS:
			if _tools.has_tool(tid) and int(_tools.get_durability(tid)) < 100:
				out.append({"id": "reparar_" + tid, "kind": "repair",
					"tool": tid, "grupo": "Reparar"})
	out.append({"id": "fogueira_forte", "kind": "mesa", "grupo": "Mesa de crafting"})
	return out


func _craft_cost(entry: Dictionary) -> Dictionary:
	match String(entry["kind"]):
		"tool":
			return _tools.get_tool_cost(String(entry["id"])) if _tools != null else {}
		"build":
			return _placement.get_cost(String(entry["id"])) if _placement != null else {}
		"repair":
			return _tools.get_repair_cost() if _tools != null else {}
		"recipe":
			return COST_TOCHA.duplicate()
		"mesa":
			return COST_FOGUEIRA_FORTE.duplicate()
	return {}


func _craft_state(entry: Dictionary) -> Dictionary:
	# {estado: ok|falta|tens|mesa, nota: String}
	var kind := String(entry["kind"])
	var id := String(entry["id"])
	if kind == "mesa":
		return {"estado": "mesa",
			"nota": "Precisa de uma mesa de crafting (em breve)."}
	if kind == "tool" and _tools != null and _tools.has_tool(id):
		return {"estado": "tens",
			"nota": "Já tens · durabilidade %d" % int(_tools.get_durability(id))}
	if id == "tocha" and _resources != null and _resources.has_torch():
		return {"estado": "tens", "nota": "Já tens uma tocha."}
	if id == "cama" and _resources != null and _resources.bed_built():
		return {"estado": "tens", "nota": "Já construída — só há uma cama."}
	if kind == "build" and _placement != null \
			and not _placement.can_build(id) \
			and _resources != null and _resources.can_afford(_craft_cost(entry)):
		return {"estado": "tens", "nota": "Limite atingido."}
	var cost := _craft_cost(entry)
	if _resources == null or not _resources.can_afford(cost):
		return {"estado": "falta", "nota": "Faltam itens — vê o que precisas."}
	return {"estado": "ok", "nota": "Tens tudo. Toca em Criar!"}


func tentar_craft() -> bool:
	# Criar de verdade pelos sistemas reais. Só com tudo no
	# inventário (o botão já nasce desativado sem isso; aqui
	# volta-se a confirmar — nunca criar "em silêncio").
	var entry := {}
	for e in _craft_entries():
		if String(e["id"]) == _sel_craft:
			entry = e
	if entry.is_empty():
		return false
	var st := _craft_state(entry)
	if String(st["estado"]) != "ok":
		_toast(String(st["nota"]))
		return false
	var kind := String(entry["kind"])
	var id := String(entry["id"])
	var ok := false
	match kind:
		"tool":
			ok = _tools.craft_tool(id)
		"recipe":
			ok = _resources.try_craft(id)
		"repair":
			ok = _tools.repair(String(entry["tool"]))
		"build":
			# Posicionar: fecha a mochila e entra no modo fantasma;
			# os recursos só saem ao Confirmar (placement.gd).
			fechar_mochila()
			ok = _placement.start_build(id)
			if not ok:
				abrir_mochila()
				_toast("Não deu para posicionar agora.")
	if ok and kind != "build":
		_toast("%s criado!" % String(ITEM_NAMES.get(
			String(entry.get("tool", id)), id)))
	_refresh_all()
	return ok


func equipar_selecionado() -> bool:
	if _tools == null or _sel_item not in TOOL_IDS:
		return false
	if String(_tools.get_equipped()) == _sel_item:
		_tools.unequip()
	else:
		if not _tools.has_tool(_sel_item):
			_toast("Ainda não tens %s — cria-o no livro." %
				String(ITEM_NAMES[_sel_item]))
			return false
		_tools.equip(_sel_item)
	_refresh_all()
	return true


# ------------------------------------------------------------------
# Ícones (26 desenhados em código + fallback desenhado)
# ------------------------------------------------------------------
func _icone(key: String, lado: int) -> Control:
	var nome := key
	if key.begins_with("reparar_"):
		nome = key.trim_prefix("reparar_")
	if nome == "fogueira_forte":
		nome = "fogueira"
	var tex: Texture2D = ThemedButtons._textura_para(nome)
	var c := Control.new()
	c.custom_minimum_size = Vector2(lado, lado)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(tr)
		return c
	# Sem textura (abrigo/cama): desenho simples na mesma paleta.
	var s := float(lado) / 60.0
	if nome == "abrigo":
		_rect(c, Vector2(6, 26) * s, Vector2(48, 8) * s, Color(0.42, 0.28, 0.14), -0.35)
		_rect(c, Vector2(10, 30) * s, Vector2(40, 24) * s, Color(0.72, 0.55, 0.32))
		_rect(c, Vector2(24, 38) * s, Vector2(12, 16) * s, Color(0.25, 0.16, 0.08))
	elif nome == "cama":
		_rect(c, Vector2(4, 34) * s, Vector2(52, 14) * s, COL_LEAF)
		_rect(c, Vector2(8, 24) * s, Vector2(18, 12) * s, Color(0.55, 0.75, 0.40))
		_rect(c, Vector2(30, 36) * s, Vector2(22, 10) * s, Color(0.18, 0.45, 0.20))
	else:
		_rect(c, Vector2(14, 14) * s, Vector2(32, 32) * s, COL_LEAF, PI * 0.25)
	return c


func _rect(parent: Control, pos: Vector2, size: Vector2, color: Color,
		rot: float = 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if rot != 0.0:
		r.pivot_offset = size * 0.5
		r.rotation = rot
	parent.add_child(r)
	return r


func _label(texto: String, tamanho: int, cor: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _botao_icone(key: String, lado: int) -> Button:
	# Ícone interativo: botão quadrado só com o desenho (sem nome
	# no cartão — o nome vive no detalhe ao tocar).
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(lado, lado)
	b.tooltip_text = String(ITEM_NAMES.get(
		key.trim_prefix("reparar_"), key))
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(_icone(key, lado - 28))
	b.add_child(centro)
	return b


func _estilo_icone(b: Button, selecionado: bool, apagado: bool) -> void:
	var tipo := "SlotMochilaDim" if apagado else (
		"SlotMochilaSel" if selecionado else "SlotMochila")
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, IlhaGohud.estilo_box(tipo, "panel"))


# ------------------------------------------------------------------
# Construção da interface
# ------------------------------------------------------------------
func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "CanvasMochilaLivroLab"
	canvas.layer = 40
	add_child(canvas)
	_reopen_btn = Button.new()
	_reopen_btn.text = "Abrir Mochila (lab)"
	_reopen_btn.position = Vector2(16, 16)
	_reopen_btn.custom_minimum_size = Vector2(220, 48)
	_reopen_btn.visible = false
	ThemedButtons.style_button(_reopen_btn, "wood", "mochila")
	_reopen_btn.pressed.connect(abrir_mochila)
	canvas.add_child(_reopen_btn)

	_root = Control.new()
	_root.name = "MochilaLivroLab"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.12, 0.10, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(1180, 660)
	frame.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("MolduraMochila", "panel"))
	center.add_child(frame)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 16)
	frame.add_child(main_row)
	_build_left(main_row)
	_build_right(main_row)
	mostrar_aba("inventario")


func _build_left(main_row: HBoxContainer) -> void:
	# Personagem: o mesmo Nino 3D da Mochila de produção (vista
	# própria do lab, pose de pé com o pivô no quadril) + lugares
	# de equipamento. Intocado em espírito — só a direita muda.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("PanoPersonagem", "panel"))
	main_row.add_child(panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(340, 0)
	panel.add_child(left)
	left.add_child(_label("Nino — 19 anos", 24))
	left.add_child(_label("Explorador da Ilha de Aurora", 15, COL_MUTED))
	var area := Control.new()
	area.custom_minimum_size = Vector2(340, 400)
	left.add_child(area)
	_build_viewport(area)
	_equip_slot(area, "peito", "Peito", Vector2(0, 0), true)
	_equip_slot(area, "cabeca", "Cabeça", Vector2(256, 0), true)
	_equip_slot(area, "mao_esquerda", "Mão esquerda", Vector2(0, 296))
	_equip_slot(area, "mao_direita", "Mão direita", Vector2(256, 296))
	var nota := _label("Toca num ícone e depois em Equipar.", 15, COL_MUTED)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(nota)
	_equip_btn = Button.new()
	_equip_btn.text = "Equipar"
	_equip_btn.custom_minimum_size = Vector2(170, 50)
	_equip_btn.add_theme_font_size_override("font_size", 19)
	_equip_btn.visible = false
	ThemedButtons.style_button(_equip_btn, "leaf", "confirmar")
	_equip_btn.pressed.connect(equipar_selecionado)
	left.add_child(_equip_btn)


func _equip_slot(parent: Control, key: String, title: String,
		pos: Vector2, dim: bool = false) -> void:
	var t := _label(title, 13, COL_MUTED)
	t.position = pos
	t.size = Vector2(84, 18)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(t)
	var slot := PanelContainer.new()
	slot.position = pos + Vector2(0, 20)
	slot.size = Vector2(84, 84)
	slot.custom_minimum_size = Vector2(84, 84)
	slot.add_theme_stylebox_override("panel", IlhaGohud.estilo_box(
		"SlotMochilaDim" if dim else "SlotEquipamento", "panel"))
	parent.add_child(slot)
	var lab := _label("Em breve" if dim else "Vazio", 15)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	slot.add_child(lab)
	_equip_labels[key] = lab


func _build_right(main_row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("PanoItens", "panel"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	panel.add_child(right)
	right.add_child(_label("Mochila do Nino", 28))
	# As duas secções pedidas: Inventário | Livro.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	for par in [["inventario", "Inventário"],
			["livro", "Livro de sobrevivência"]]:
		var tb := Button.new()
		tb.text = String(par[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(260, 48)
		tb.add_theme_font_size_override("font_size", 19)
		tb.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
		tb.pressed.connect(mostrar_aba.bind(String(par[0])))
		tabs.add_child(tb)
		_tab_btns[String(par[0])] = tb
	_pag_inv = _build_pagina_inventario()
	_pag_inv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_pag_inv)
	_pag_livro = _build_pagina_livro()
	_pag_livro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_pag_livro)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_toast_lab = _label("", 16, COL_MUTED)
	_toast_lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_toast_lab)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(170, 50)
	fechar.add_theme_font_size_override("font_size", 19)
	ThemedButtons.style_button(fechar, "dark", "cancelar")
	fechar.pressed.connect(fechar_mochila)
	footer.add_child(fechar)
	right.add_child(footer)


func _build_pagina_inventario() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for key in INV_ORDER:
		var b := _botao_icone(key, 112)
		b.pressed.connect(selecionar_item.bind(key))
		grid.add_child(b)
		_inv_btns[key] = b
		var badge := _label("×0", 19, Color(0.10, 0.45, 0.50))
		badge.position = Vector2(58, 80)
		badge.size = Vector2(48, 26)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(badge)
		_inv_qty[key] = badge
		if key in TOOL_IDS:
			var bar := ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.show_percentage = false
			bar.position = Vector2(10, 98)
			bar.size = Vector2(92, 8)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_theme_stylebox_override("background",
				IlhaGohud.estilo_box("BarraDurabilidade", "background"))
			bar.add_theme_stylebox_override("fill",
				IlhaGohud.estilo_box("BarraDurabilidade", "fill"))
			b.add_child(bar)
			_inv_bars[key] = bar
	# Detalhe do ícone tocado: nome, quantidade e descrição aqui,
	# não em cada cartão.
	var det := PanelContainer.new()
	det.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("SlotMochila", "panel"))
	page.add_child(det)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	det.add_child(row)
	_det_icon = Control.new()
	_det_icon.custom_minimum_size = Vector2(76, 76)
	row.add_child(_det_icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_det_title = _label("Toca num ícone para ver o que é.", 21)
	col.add_child(_det_title)
	_det_desc = _label("", 15, COL_MUTED)
	_det_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_det_desc)
	return page



func _papel() -> StyleBox:
	# Página do livro aberto: PapelCaderno clareado para ler como
	# papel sobre o pano da Mochila (cópia do estilo, tema intacto).
	var st := IlhaGohud.estilo_box("PapelCaderno", "panel")
	if st is StyleBoxFlat:
		(st as StyleBoxFlat).bg_color = Color(0.97, 0.92, 0.78)
	return st

func _build_pagina_livro() -> Control:
	var page := Control.new()
	# --- Livro fechado: capa tocável ---
	_livro_fechado = CenterContainer.new()
	_livro_fechado.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(_livro_fechado)
	var capa := Button.new()
	capa.focus_mode = Control.FOCUS_NONE
	capa.custom_minimum_size = Vector2(400, 470)
	for state in ["normal", "hover", "pressed"]:
		capa.add_theme_stylebox_override(state,
			IlhaGohud.estilo_box("CapaCaderno", "panel"))
	capa.pressed.connect(abrir_livro)
	_livro_fechado.add_child(capa)
	var capa_col := VBoxContainer.new()
	capa_col.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_col.alignment = BoxContainer.ALIGNMENT_CENTER
	capa_col.add_theme_constant_override("separation", 14)
	capa_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(capa_col)
	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_icone("criar", 130))
	capa_col.add_child(ic)
	var titulo := _label("Livro de\nsobrevivência", 34, Color(1, 0.97, 0.88))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	capa_col.add_child(titulo)
	var sub := _label("Crafts básicos, sem mesa\nToca para abrir", 17,
		Color(0.95, 0.88, 0.70))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	capa_col.add_child(sub)
	# --- Livro aberto: página esquerda (ícones) + direita (detalhe) ---
	_livro_aberto_ui = HBoxContainer.new()
	_livro_aberto_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_livro_aberto_ui.add_theme_constant_override("separation", 10)
	_livro_aberto_ui.visible = false
	page.add_child(_livro_aberto_ui)
	var pag_esq := PanelContainer.new()
	pag_esq.add_theme_stylebox_override("panel", _papel())
	pag_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_livro_aberto_ui.add_child(pag_esq)
	var esq := VBoxContainer.new()
	esq.add_theme_constant_override("separation", 8)
	pag_esq.add_child(esq)
	esq.add_child(_label("Crafts básicos", 21))
	_craft_grid = GridContainer.new()
	_craft_grid.columns = 4
	_craft_grid.add_theme_constant_override("h_separation", 8)
	_craft_grid.add_theme_constant_override("v_separation", 8)
	esq.add_child(_craft_grid)
	var btn_fechar_livro := Button.new()
	btn_fechar_livro.text = "Fechar o livro"
	btn_fechar_livro.custom_minimum_size = Vector2(190, 44)
	btn_fechar_livro.add_theme_font_size_override("font_size", 16)
	ThemedButtons.style_button(btn_fechar_livro, "wood", "cancelar")
	btn_fechar_livro.pressed.connect(fechar_livro)
	esq.add_child(btn_fechar_livro)
	var pag_dir := PanelContainer.new()
	pag_dir.add_theme_stylebox_override("panel", _papel())
	pag_dir.custom_minimum_size = Vector2(300, 0)
	_livro_aberto_ui.add_child(pag_dir)
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	pag_dir.add_child(dir)
	_craft_icon = Control.new()
	_craft_icon.custom_minimum_size = Vector2(96, 96)
	var ic_wrap := CenterContainer.new()
	ic_wrap.add_child(_craft_icon)
	dir.add_child(ic_wrap)
	_craft_title = _label("Toca num craft", 23)
	_craft_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dir.add_child(_craft_title)
	_craft_desc = _label("", 15, COL_MUTED)
	_craft_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dir.add_child(_craft_desc)
	dir.add_child(_label("Precisas de:", 16))
	_ing_box = VBoxContainer.new()
	_ing_box.add_theme_constant_override("separation", 6)
	dir.add_child(_ing_box)
	_craft_note = _label("", 15, COL_MUTED)
	_craft_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dir.add_child(_craft_note)
	_craft_action = Button.new()
	_craft_action.text = "Criar"
	_craft_action.custom_minimum_size = Vector2(220, 56)
	_craft_action.add_theme_font_size_override("font_size", 21)
	_craft_action.disabled = true
	ThemedButtons.style_button(_craft_action, "leaf", "confirmar")
	_craft_action.pressed.connect(tentar_craft)
	dir.add_child(_craft_action)
	return page


# ------------------------------------------------------------------
# Nino 3D da vista (mesma receita da Mochila de produção)
# ------------------------------------------------------------------
func _build_viewport(parent: Control) -> void:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(340, 400)
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	parent.add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(340, 400)
	vp.own_world_3d = true
	container.add_child(vp)
	_vp_world = Node3D.new()
	vp.add_child(_vp_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.94, 0.88, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.96, 0.88)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	_vp_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(35.0), 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	_vp_world.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(2.0, 2.6, 5.0)
	cam.fov = 30.0
	cam.current = true
	_vp_world.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	var ground := MeshInstance3D.new()
	var gcyl := CylinderMesh.new()
	gcyl.top_radius = 1.7
	gcyl.bottom_radius = 1.7
	gcyl.height = 0.12
	gcyl.radial_segments = 32
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.85, 0.75, 0.55)
	gmat.roughness = 1.0
	gcyl.material = gmat
	ground.mesh = gcyl
	ground.position = Vector3(0, -0.07, 0)
	_vp_world.add_child(ground)
	_vp_nino = load("res://scenes/nino.tscn").instantiate() as Node3D
	_vp_nino.name = "NinoVistaLab"
	_vp_nino.scale = Vector3(1.3, 1.3, 1.3)
	_vp_world.add_child(_vp_nino)
	_vp_nino.set_script(null)
	_reset_vp_pose()
	var shadow: MeshInstance3D = _vp_nino.get_node_or_null(
		"SombraContato") as MeshInstance3D
	if shadow != null:
		shadow.visible = false
	var col: CollisionShape3D = _vp_nino.get_node_or_null(
		"CollisionShape3D") as CollisionShape3D
	if col != null:
		col.disabled = true
	_vp_arm_l = _vp_nino.get_node_or_null("BracoEsquerdo") as Node3D
	_vp_arm_r = _vp_nino.get_node_or_null("BracoDireito") as Node3D


func _reset_vp_pose() -> void:
	# Pose de pé com o pivô no quadril (valores da cena, como a
	# correção da Mochila de produção de 2026-12-12).
	var body: Node3D = _vp_nino.get_node_or_null("CorpoGrupo") as Node3D
	if body != null:
		body.rotation = Vector3.ZERO
		body.position = Vector3(0, 0.52, 0)
		body.scale = Vector3.ONE
	var head: Node3D = _vp_nino.get_node_or_null("CabecaGrupo") as Node3D
	if head != null:
		head.rotation = Vector3.ZERO
		head.position = Vector3(0, 1.16, 0)
	for par in [["BracoEsquerdo", -0.43], ["BracoDireito", 0.43]]:
		var arm: Node3D = _vp_nino.get_node_or_null(String(par[0])) as Node3D
		if arm != null:
			arm.rotation = Vector3.ZERO
			arm.position = Vector3(float(par[1]), 1.10, 0)
	for par in [["PernaEsquerda", -0.17], ["PernaDireita", 0.17]]:
		var leg: Node3D = _vp_nino.get_node_or_null(String(par[0])) as Node3D
		if leg != null:
			leg.rotation = Vector3.ZERO
			leg.position = Vector3(float(par[1]), 0.52, 0)


func _sync_viewport() -> void:
	if _vp_nino == null or _nino == null:
		return
	for c in _vp_copies:
		if c != null and is_instance_valid(c):
			(c as Node).queue_free()
	_vp_copies.clear()
	var eq := String(_tools.get_equipped()) if _tools != null else ""
	var has_torch: bool = _resources != null and _resources.has_torch()
	if eq != "":
		var src: Node3D = _nino.get_node_or_null(
			"BracoDireito/Ferramenta" + String(_tools.get_tool_name(eq))) as Node3D
		if src != null:
			var copy: Node3D = src.duplicate() as Node3D
			copy.visible = true
			copy.rotation.x = 1.0
			(_vp_nino.get_node("BracoDireito") as Node3D).add_child(copy)
			_vp_copies.append(copy)
	if has_torch:
		var arm_name := "BracoEsquerdo" if eq != "" else "BracoDireito"
		var src_t: Node3D = _nino.get_node_or_null(arm_name + "/Tocha") as Node3D
		if src_t != null:
			var copy_t: Node3D = src_t.duplicate() as Node3D
			copy_t.visible = true
			copy_t.rotation.x = 1.0
			(_vp_nino.get_node(arm_name) as Node3D).add_child(copy_t)
			_vp_copies.append(copy_t)
	if _vp_arm_r != null:
		_vp_arm_r.rotation.x = -1.0 if (eq != "" or has_torch) else 0.0
	if _vp_arm_l != null:
		_vp_arm_l.rotation.x = -1.0 if (has_torch and eq != "") else 0.0


# ------------------------------------------------------------------
# Refrescos
# ------------------------------------------------------------------
func _toast(texto: String) -> void:
	if _toast_lab != null:
		_toast_lab.text = texto
	if _resources != null:
		_resources.show_toast(texto)


func _qty_of(key: String) -> int:
	if _resources == null:
		return 0
	var inv: Dictionary = _resources.get_inventory()
	if inv.has(key):
		return int(inv[key])
	if key in TOOL_IDS:
		return 1 if (_tools != null and _tools.has_tool(key)) else 0
	if key == "tocha":
		return 1 if _resources.has_torch() else 0
	if key == "fogueira":
		return _placement.get_placed_count("fogueira") if _placement != null else 0
	if key == "cama":
		return 1 if _resources.bed_built() else 0
	return 0


func _refresh_all() -> void:
	if _root == null:
		return
	_refresh_inventory()
	_refresh_crafts()
	_refresh_equipment()
	_sync_viewport()


func _refresh_inventory() -> void:
	for key in _inv_btns:
		var q := _qty_of(key)
		(_inv_qty[key] as Label).text = "×%d" % q
		_estilo_icone(_inv_btns[key], key == _sel_item, q == 0)
		if _inv_bars.has(key):
			(_inv_bars[key] as ProgressBar).value = \
				float(_tools.get_durability(key)) \
				if (_tools != null and _tools.has_tool(key)) else 0.0
	if _sel_item == "":
		return
	for c in _det_icon.get_children():
		c.queue_free()
	_det_icon.add_child(_icone(_sel_item, 76))
	_det_title.text = "%s · ×%d" % [
		String(ITEM_NAMES.get(_sel_item, _sel_item)), _qty_of(_sel_item)]
	_det_desc.text = String(ITEM_DESCS.get(_sel_item, ""))


func _refresh_equipment() -> void:
	var eq := String(_tools.get_equipped()) if _tools != null else ""
	var has_torch: bool = _resources != null and _resources.has_torch()
	if _equip_labels.has("mao_direita"):
		(_equip_labels["mao_direita"] as Label).text = \
			String(_tools.get_tool_name(eq)) if eq != "" else (
			"Tocha" if has_torch else "Vazio")
	if _equip_labels.has("mao_esquerda"):
		(_equip_labels["mao_esquerda"] as Label).text = \
			"Tocha" if (eq != "" and has_torch) else "Vazio"
	if _equip_btn != null:
		var mostra: bool = _sel_item in TOOL_IDS and _tools != null \
			and _tools.has_tool(_sel_item)
		_equip_btn.visible = mostra
		if mostra:
			ThemedButtons.set_text(_equip_btn,
				"Desequipar" if eq == _sel_item else "Equipar")


func _refresh_crafts() -> void:
	if _craft_grid == null:
		return
	# Reconstrói a grelha (reparos entram/saem conforme o estado).
	for c in _craft_grid.get_children():
		c.queue_free()
	_craft_btns.clear()
	var entries := _craft_entries()
	for entry in entries:
		var id := String(entry["id"])
		var b := _botao_icone(id, 96)
		var st := _craft_state(entry)
		_estilo_icone(b, id == _sel_craft, String(st["estado"]) != "ok")
		if String(entry["kind"]) == "mesa":
			var cadeado := _label("MESA", 13, COL_BAD)
			cadeado.position = Vector2(8, 70)
			b.add_child(cadeado)
		b.pressed.connect(selecionar_craft.bind(id))
		_craft_grid.add_child(b)
		_craft_btns[id] = b
	# Detalhe do craft selecionado.
	var sel := {}
	for e in entries:
		if String(e["id"]) == _sel_craft:
			sel = e
	if sel.is_empty():
		_craft_action.disabled = true
		return
	for c in _craft_icon.get_children():
		c.queue_free()
	_craft_icon.add_child(_icone(_sel_craft, 96))
	var nome := String(ITEM_NAMES.get(
		String(sel.get("tool", _sel_craft)), _sel_craft))
	if String(sel["kind"]) == "repair":
		nome = "Reparar " + nome
	_craft_title.text = nome
	_craft_desc.text = String(ITEM_DESCS.get(
		String(sel.get("tool", _sel_craft)), ""))
	for c in _ing_box.get_children():
		c.queue_free()
	var cost := _craft_cost(sel)
	for k in cost:
		var need := int(cost[k])
		var have := _qty_of(String(k))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_icone(String(k), 40))
		var lab := _label("%s — tens %d de %d" % [
			String(ITEM_NAMES.get(String(k), String(k))), have, need], 16,
			COL_OK if have >= need else COL_BAD)
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(lab)
		_ing_box.add_child(row)
	var st2 := _craft_state(sel)
	_craft_note.text = String(st2["nota"])
	_craft_note.add_theme_color_override("font_color",
		COL_OK if String(st2["estado"]) == "ok" else COL_BAD)
	_craft_action.disabled = String(st2["estado"]) != "ok"
	var verbo := "Criar"
	if String(sel["kind"]) == "build":
		verbo = "Posicionar"
	elif String(sel["kind"]) == "repair":
		verbo = "Reparar"
	elif String(sel["kind"]) == "mesa":
		verbo = "Precisa de mesa"
	ThemedButtons.set_text(_craft_action, verbo)


func _process(delta: float) -> void:
	if _root != null and _root.visible and _vp_world != null:
		_vp_time += delta
		_vp_world.rotation.y += delta * 0.25
