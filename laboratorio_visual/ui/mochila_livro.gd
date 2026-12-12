extends Node3D
## LABORATÓRIO — Nova Mochila com Livro de Sobrevivência (protótipo
## ajustado pelo GUIA do Marcelo, 2026-12-12).
##
## A imagem dele é GUIA de layout, não arte final: moldura de
## madeira com cantos dourados, placa "MOCHILA DO NINO" no topo,
## Fechar vermelho, Nino no pedestal de pedra com os 4 lugares,
## abas Inventário (marrom) / Livro de Sobrevivência (verde),
## grade de crafts COM NOMES embaixo dos ícones, detalhe fixo à
## direita (ícone grande, descrição, ingredientes tenho/preciso
## com ✓, "Tens todos os materiais!", botão CRIAR verde).
## Recriado com os ícones desenhados em código e a família
## marrom/dourada — nada recortado da imagem.
##
## Divisão registada (ver MochilaLivro.md):
##  BÁSICOS (livro, em qualquer lugar): Machado, Picareta, Facão,
##  Pá, Tocha, Reparar, Fogueira, Abrigo (mostrado "Cabana" como
##  no guia — renomear em produção é decisão do Marcelo) e Cama.
##  MESA FUTURA: Fogueira forte travada com selo MESA.
##  PLACEHOLDERS do guia (sistemas não existem, só para julgar o
##  layout): Cerca, Mesa de Trabalho, Corda — marcados "Em breve".
##
## Liga-se aos sistemas REAIS (Recursos/Ferramentas/Posicionamento
## da main.tscn ao lado). Produção intocada.
## Semente: madeira 6, folhas 3, pedra 2, sucata 1, minério 1
## (como o guia: Machado 6/2 e 2/2, pronto a criar).

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const ICONES_GUIA := "res://laboratorio_visual/ui/icones_guia/"

const COL_TEXT := Color(0.25, 0.16, 0.08)
const COL_MUTED := Color(0.48, 0.36, 0.20)
const COL_OK := Color(0.16, 0.55, 0.22)
const COL_BAD := Color(0.85, 0.22, 0.16)
const COL_LEAF := Color(0.32, 0.58, 0.18)
const COL_GOLD := Color(0.93, 0.86, 0.68)
const COL_WOOD := Color(0.42, 0.28, 0.14)
const COL_RED := Color(0.78, 0.16, 0.14)

const ITEM_NAMES := {
	"madeira": "Madeira", "folhas": "Folhas", "pedra": "Pedra",
	"sucata": "Sucata", "minerio": "Minério", "machado": "Machado",
	"picareta": "Picareta", "facao": "Facão", "pa": "Pá",
	"tocha": "Tocha", "fogueira": "Fogueira", "abrigo": "Cabana",
	"cama": "Cama de folhas", "fogueira_forte": "Fogueira forte",
	"cerca": "Cerca", "mesa": "Mesa de Trabalho", "corda": "Corda",
}
const ITEM_DESCS := {
	"madeira": "Troncos da floresta, para construir e acender fogo.",
	"folhas": "Dos arbustos e palmeiras, para a cama e para a tocha.",
	"pedra": "Pedras da praia, para a fogueira e ferramentas.",
	"sucata": "Metal dos destroços do avião, resto do acidente.",
	"minerio": "Cristais roxos da rocha dura, para reparar ferramentas.",
	"machado": "Corta madeira em 1 golpe.",
	"picareta": "Parte pedra e rocha dura. Sem ela, a rocha não cede.",
	"facao": "Corta folhas com um golpe lateral. De 2 em 2, +1 folha.",
	"pa": "Escava os montes de areia da praia sul.",
	"tocha": "Luz que acompanha o Nino à noite e aquece.",
	"fogueira": "Fogueira para posicionar na ilha. Aquece à noite.",
	"abrigo": "Cabana simples para posicionar. Protege do frio.",
	"cama": "Cama de folhas para posicionar. Dormir passa a noite.",
	"fogueira_forte": "Evolução da fogueira: chamas e luz maiores, até Nv 3.",
	"cerca": "Cerca de madeira para cercar a base. (Em breve)",
	"mesa": "Mesa de trabalho: destrava crafts avançados. (Em breve)",
	"corda": "Corda feita de folhas, para amarrar construções. (Em breve)",
}
const INV_ORDER: Array = ["madeira", "folhas", "pedra", "sucata", "minerio",
	"machado", "picareta", "facao", "pa", "tocha", "fogueira", "cama"]
const TOOL_IDS: Array = ["machado", "picareta", "facao", "pa"]
const COST_TOCHA := {"madeira": 2, "folhas": 1}
const COST_FOGUEIRA_FORTE := {"madeira": 3, "pedra": 2}

var _ilha: Node = null
var _resources: Node = null
var _tools: Node = null
var _placement: Node = null
var _nino: Node3D = null

var _root: Control = null
var _reopen_btn: Button = null
var _aba := "livro"  # guia abre no Livro, Machado selecionado
var _tab_btns := {}
var _paginas := {}
var _toast_lab: Label = null

var _inv_btns := {}
var _inv_qty := {}
var _inv_bars := {}
var _sel_item := "madeira"

var _craft_btns := {}
var _craft_grid: GridContainer = null
var _sel_craft := "machado"

# Detalhe fixo à direita (partilhado pelas duas abas, como o guia).
var _det_icon_box: Control = null
var _det_title: Label = null
var _det_desc: Label = null
var _det_ing: VBoxContainer = null
var _det_note: Label = null
var _det_action: Button = null

var _slot_icons := {}    # key -> Control (ícone dentro do lugar)
var _slot_names := {}    # key -> Label (nome embaixo: Vazio/Machado)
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
	await get_tree().process_frame
	await get_tree().process_frame
	_resources = _ilha.get_node_or_null("Recursos")
	_tools = _ilha.get_node_or_null("Ferramentas")
	_placement = _ilha.get_node_or_null("Posicionamento")
	_nino = _ilha.get_node_or_null("Nino") as Node3D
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
	for k in _paginas:
		(_paginas[k] as Control).visible = k == aba
	for k in _tab_btns:
		# Guia: Inventário marrom, Livro verde; a aba ativa cheia,
		# a outra esbatida.
		(_tab_btns[k] as Button).modulate = \
			Color.WHITE if k == aba else Color(0.82, 0.78, 0.72, 0.85)
	_refresh_all()


func selecionar_item(key: String) -> void:
	_sel_item = key
	_refresh_all()


func selecionar_craft(craft_id: String) -> void:
	_sel_craft = craft_id
	_refresh_all()


func estado() -> Dictionary:
	return {"aba": _aba, "sel_item": _sel_item, "sel_craft": _sel_craft,
		"craft_ativo": _det_action != null and not _det_action.disabled
			and _aba == "livro",
		"aberta": _root != null and _root.visible}


# ------------------------------------------------------------------
# Dados de craft
# ------------------------------------------------------------------
func _craft_entries() -> Array:
	# Ordem do guia: ferramentas, fogo, construções, placeholders,
	# evolução travada; reparos dinâmicos no fim.
	var out: Array = []
	for tid in ["machado", "picareta", "pa", "facao"]:
		out.append({"id": tid, "kind": "tool"})
	out.append({"id": "tocha", "kind": "recipe"})
	out.append({"id": "fogueira", "kind": "build"})
	out.append({"id": "abrigo", "kind": "build"})
	out.append({"id": "cama", "kind": "build"})
	out.append({"id": "cerca", "kind": "breve"})
	out.append({"id": "mesa", "kind": "breve", "selo": "Mesa"})
	out.append({"id": "corda", "kind": "breve"})
	out.append({"id": "fogueira_forte", "kind": "mesa", "selo": "Mesa"})
	if _tools != null:
		for tid in TOOL_IDS:
			if _tools.has_tool(tid) and int(_tools.get_durability(tid)) < 100:
				out.append({"id": "reparar_" + tid, "kind": "repair",
					"tool": tid})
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
	var kind := String(entry["kind"])
	var id := String(entry["id"])
	if kind == "breve":
		return {"estado": "breve",
			"nota": "Em breve — ainda não existe no jogo."}
	if kind == "mesa":
		return {"estado": "mesa",
			"nota": "Requer mesa de trabalho para itens avançados."}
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
		return {"estado": "falta", "nota": "Faltam materiais."}
	return {"estado": "ok", "nota": "Tens todos os materiais!"}


func tentar_craft() -> bool:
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


func _acao_detalhe() -> void:
	if _aba == "livro":
		tentar_craft()
	else:
		equipar_selecionado()


# ------------------------------------------------------------------
# Ícones: 26 de produção + 8 do guia (laboratório)
# ------------------------------------------------------------------
func _textura_icone(nome: String) -> Texture2D:
	var guia := {"abrigo": "cabana", "cama": "cama", "cerca": "cerca",
		"corda": "corda", "mesa": "mesa", "chapeu": "chapeu",
		"camisa": "camisa", "escudo": "escudo"}
	if guia.has(nome):
		var caminho := ICONES_GUIA + "icone_%s.png" % String(guia[nome])
		if ResourceLoader.exists(caminho):
			return load(caminho) as Texture2D
	return ThemedButtons._textura_para(nome)


func _icone(key: String, lado: int) -> Control:
	var nome := key.trim_prefix("reparar_")
	if nome == "fogueira_forte":
		nome = "fogueira"
	var tex := _textura_icone(nome)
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


func _label(texto: String, tamanho: int, cor: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _celula(key: String, nome: String) -> Button:
	# Célula do guia: ícone grande + nome embaixo, dentro do botão.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(118, 132)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_icone(key, 74))
	col.add_child(ic)
	var lab := _label(nome, 16)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(lab)
	return b


func _estilo_celula(b: Button, selecionado: bool, apagado: bool) -> void:
	var tipo := "SlotMochilaDim" if apagado else (
		"SlotMochilaSel" if selecionado else "SlotMochila")
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, IlhaGohud.estilo_box(tipo, "panel"))


func _selo(b: Button, texto: String, cor: Color) -> void:
	# Etiqueta "Mesa"/"Em breve" no canto da célula, como o guia.
	var fundo := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = cor
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.content_margin_left = 7
	st.content_margin_right = 7
	st.content_margin_top = 1
	st.content_margin_bottom = 2
	fundo.add_theme_stylebox_override("panel", st)
	fundo.position = Vector2(118 - 52, -8)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lab := _label(texto, 13, Color(1, 0.97, 0.88))
	fundo.add_child(lab)
	b.add_child(fundo)


func _estilo_placa() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = COL_WOOD
	st.border_color = COL_GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 7
	st.content_margin_bottom = 9
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 4
	st.shadow_offset = Vector2(0, 2)
	return st


# ------------------------------------------------------------------
# Construção da interface (layout do guia)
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
	# Moldura do guia: madeira, cantos dourados, placa no topo.
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(1240, 668)
	center.add_child(wrap)
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("MolduraMochila", "panel"))
	wrap.add_child(frame)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 14)
	frame.add_child(main_row)
	_build_left(main_row)
	_build_right(main_row)
	_cantos_dourados(wrap)
	_placa(wrap)
	_botao_fechar(wrap)
	mostrar_aba("livro")


func _cantos_dourados(wrap: Control) -> void:
	for canto in [Vector2(0, 0), Vector2(1240 - 34, 0),
			Vector2(0, 668 - 34), Vector2(1240 - 34, 668 - 34)]:
		var p := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.85, 0.68, 0.38)
		st.border_color = Color(0.55, 0.38, 0.16)
		st.set_border_width_all(2)
		st.set_corner_radius_all(7)
		p.add_theme_stylebox_override("panel", st)
		p.position = canto + Vector2(-3, -3) \
			+ Vector2(6 if canto.x > 0 else 0, 6 if canto.y > 0 else 0) \
			- Vector2(6 if canto.x > 0 else 0, 6 if canto.y > 0 else 0)
		p.size = Vector2(34, 34)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(p)
		var rebite := ColorRect.new()
		rebite.color = Color(0.42, 0.28, 0.14)
		rebite.position = Vector2(13, 13)
		rebite.size = Vector2(8, 8)
		rebite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(rebite)


func _placa(wrap: Control) -> void:
	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", _estilo_placa())
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(placa)
	var lab := _label("MOCHILA DO NINO", 21, Color(1, 0.97, 0.88))
	placa.add_child(lab)
	# Centrada sobre a moldura, a transbordar o topo como o guia.
	placa.reset_size()
	placa.position = Vector2((1240 - placa.size.x) * 0.5, -16)


func _botao_fechar(wrap: Control) -> void:
	var fechar := Button.new()
	fechar.text = "✕  Fechar"
	fechar.focus_mode = Control.FOCUS_NONE
	fechar.custom_minimum_size = Vector2(128, 42)
	fechar.add_theme_font_size_override("font_size", 18)
	fechar.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	for state in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = COL_RED if state != "pressed" \
			else COL_RED.darkened(0.18)
		st.border_color = COL_RED.darkened(0.35)
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		fechar.add_theme_stylebox_override(state, st)
	fechar.position = Vector2(1240 - 128 - 22, 20)
	fechar.pressed.connect(fechar_mochila)
	wrap.add_child(fechar)


func _build_left(main_row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("PanoPersonagem", "panel"))
	main_row.add_child(panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.custom_minimum_size = Vector2(336, 0)
	panel.add_child(left)
	var titulo := _label("NINO - 19 ANOS", 25)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(titulo)
	var sub := _label("Explorador da Ilha de Aurora", 15, COL_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(sub)
	left.add_child(HSeparator.new())
	var area := Control.new()
	area.custom_minimum_size = Vector2(336, 438)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(area)
	_build_viewport(area)
	# Lugares nas posições do guia: Cabeça/Peito em cima,
	# Mão Esquerda/Direita embaixo, nome embaixo de cada lugar.
	_equip_slot(area, "cabeca", "Cabeça", "chapeu", Vector2(8, 6))
	_equip_slot(area, "peito", "Peito", "camisa", Vector2(250, 6))
	_equip_slot(area, "mao_esquerda", "Mão\nEsquerda", "escudo",
		Vector2(8, 330))
	_equip_slot(area, "mao_direita", "Mão Direita", "", Vector2(250, 330))
	var nota_margem := MarginContainer.new()
	nota_margem.add_theme_constant_override("margin_left", 10)
	nota_margem.add_theme_constant_override("margin_right", 6)
	nota_margem.add_theme_constant_override("margin_bottom", 6)
	var nota := _label("Toque em um item para inspecionar ou equipar.",
		15, COL_MUTED)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota_margem.add_child(nota)
	left.add_child(nota_margem)


func _equip_slot(parent: Control, key: String, title: String,
		icone_vazio: String, pos: Vector2) -> void:
	var t := _label(title, 14)
	t.position = pos + Vector2(-8, -2)
	t.size = Vector2(100, 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(t)
	var slot := PanelContainer.new()
	slot.position = pos + Vector2(4, 34)
	slot.size = Vector2(76, 76)
	slot.custom_minimum_size = Vector2(76, 76)
	var slot_st := StyleBoxFlat.new()
	slot_st.bg_color = Color(0.93, 0.86, 0.68)
	slot_st.border_color = Color(0.58, 0.40, 0.20)
	slot_st.set_border_width_all(2)
	slot_st.set_corner_radius_all(14)
	slot.add_theme_stylebox_override("panel", slot_st)
	parent.add_child(slot)
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(centro)
	_slot_icons[key] = centro
	if icone_vazio != "":
		var ic := _icone(icone_vazio, 52)
		ic.modulate = Color(1, 1, 1, 0.45)
		centro.add_child(ic)
	var nome := _label("Vazio", 15, COL_MUTED)
	nome.position = pos + Vector2(-8, 112)
	nome.size = Vector2(100, 22)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(nome)
	_slot_names[key] = nome


func _build_right(main_row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("PanoItens", "panel"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	panel.add_child(right)
	right.add_child(_label("MOCHILA DO NINO", 26))
	# Abas do guia: Inventário marrom, Livro verde, com ícone.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	right.add_child(tabs)
	for par in [["inventario", "Inventário", "wood", "mochila"],
			["livro", "Livro de Sobrevivência", "leaf", "criar"]]:
		var tb := Button.new()
		tb.text = String(par[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(300, 50)
		tb.add_theme_font_size_override("font_size", 19)
		ThemedButtons.style_button(tb, String(par[2]), String(par[3]))
		tb.pressed.connect(mostrar_aba.bind(String(par[0])))
		tabs.add_child(tb)
		_tab_btns[String(par[0])] = tb
	# Conteúdo: grade à esquerda + detalhe fixo à direita.
	var conteudo := HBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(conteudo)
	var esquerda := VBoxContainer.new()
	esquerda.add_theme_constant_override("separation", 8)
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_child(esquerda)
	_paginas["inventario"] = _build_grade_inventario()
	_paginas["livro"] = _build_grade_livro()
	esquerda.add_child(_paginas["inventario"])
	esquerda.add_child(_paginas["livro"])
	_toast_lab = _label("", 15, COL_MUTED)
	esquerda.add_child(_toast_lab)
	conteudo.add_child(_build_detalhe())


func _cabecalho_seccao(texto: String) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.90, 0.82, 0.64)
	st.set_corner_radius_all(9)
	st.content_margin_left = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_icone("criar", 24))
	row.add_child(_label(texto, 19))
	p.add_child(row)
	return p


func _build_grade_inventario() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(_cabecalho_seccao("Inventário"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for key in INV_ORDER:
		var b := _celula(key, String(ITEM_NAMES[key]))
		b.pressed.connect(selecionar_item.bind(key))
		grid.add_child(b)
		_inv_btns[key] = b
		var badge := _label("×0", 18, Color(0.10, 0.45, 0.50))
		badge.position = Vector2(66, 6)
		badge.size = Vector2(46, 24)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(badge)
		_inv_qty[key] = badge
		if key in TOOL_IDS:
			var bar := ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.show_percentage = false
			bar.position = Vector2(12, 122)
			bar.size = Vector2(94, 7)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_theme_stylebox_override("background",
				IlhaGohud.estilo_box("BarraDurabilidade", "background"))
			bar.add_theme_stylebox_override("fill",
				IlhaGohud.estilo_box("BarraDurabilidade", "fill"))
			b.add_child(bar)
			_inv_bars[key] = bar
	page.add_child(_label(
		"Toca num item para ver o detalhe à direita.", 15, COL_MUTED))
	return page


func _build_grade_livro() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(_cabecalho_seccao("Crafts Básicos"))
	_craft_grid = GridContainer.new()
	_craft_grid.columns = 4
	_craft_grid.add_theme_constant_override("h_separation", 10)
	_craft_grid.add_theme_constant_override("v_separation", 10)
	page.add_child(_craft_grid)
	page.add_child(_label(
		"Requer mesa de trabalho para itens avançados.", 15, COL_MUTED))
	return page


func _build_detalhe() -> Control:
	# Painel de detalhe fixo do guia (as duas abas partilham).
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(292, 0)
	var det_st := IlhaGohud.estilo_box("SlotMochila", "panel").duplicate() as StyleBoxFlat
	det_st.content_margin_left = 16
	det_st.content_margin_right = 16
	det_st.content_margin_top = 14
	det_st.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", det_st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var inset := PanelContainer.new()
	inset.custom_minimum_size = Vector2(0, 150)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.93, 0.86, 0.68)
	st.set_corner_radius_all(12)
	inset.add_theme_stylebox_override("panel", st)
	col.add_child(inset)
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_child(centro)
	_det_icon_box = centro
	_det_title = _label("", 24)
	_det_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_det_title)
	_det_desc = _label("", 15, COL_MUTED)
	_det_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_det_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_det_desc)
	col.add_child(HSeparator.new())
	_det_ing = VBoxContainer.new()
	_det_ing.add_theme_constant_override("separation", 7)
	col.add_child(_det_ing)
	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espaco)
	_det_note = _label("", 16, COL_MUTED)
	_det_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_det_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_det_note)
	_det_action = Button.new()
	_det_action.text = "CRIAR"
	_det_action.custom_minimum_size = Vector2(0, 58)
	_det_action.add_theme_font_size_override("font_size", 22)
	ThemedButtons.style_button(_det_action, "leaf", "confirmar")
	_det_action.pressed.connect(_acao_detalhe)
	col.add_child(_det_action)
	return panel


# ------------------------------------------------------------------
# Nino 3D no pedestal de pedra (guia)
# ------------------------------------------------------------------
func _build_viewport(parent: Control) -> void:
	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	parent.add_child(container)
	var vp := SubViewport.new()
	vp.size = Vector2i(336, 438)
	vp.own_world_3d = true
	vp.transparent_bg = true
	container.add_child(vp)
	_vp_world = Node3D.new()
	vp.add_child(_vp_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.94, 0.88, 0.72, 0.0)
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
	cam.position = Vector3(2.3, 2.8, 7.0)
	cam.fov = 30.0
	cam.current = true
	_vp_world.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	# Pedestal de pedra do guia: duas lajes cinzentas com musgo.
	_laje(Vector3(1.8, 0.20, 1.35), Vector3(0, 0.10, 0),
		Color(0.52, 0.54, 0.56))
	_laje(Vector3(1.5, 0.16, 1.1), Vector3(0, 0.28, 0),
		Color(0.60, 0.62, 0.63))
	for musgo in [Vector3(-0.62, 0.37, 0.42), Vector3(0.55, 0.37, -0.35),
			Vector3(0.72, 0.21, 0.55)]:
		_laje(Vector3(0.42, 0.05, 0.34), musgo, Color(0.38, 0.58, 0.30))
	_vp_nino = load("res://scenes/nino.tscn").instantiate() as Node3D
	_vp_nino.name = "NinoVistaLab"
	_vp_nino.scale = Vector3(1.12, 1.12, 1.12)
	_vp_nino.position = Vector3(0, 0.36, 0)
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


func _laje(tamanho: Vector3, pos: Vector3, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = tamanho
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 1.0
	box.material = mat
	mi.mesh = box
	mi.position = pos
	_vp_world.add_child(mi)


func _reset_vp_pose() -> void:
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
	_refresh_detalhe()
	_sync_viewport()


func _refresh_inventory() -> void:
	for key in _inv_btns:
		var q := _qty_of(key)
		(_inv_qty[key] as Label).text = "×%d" % q
		_estilo_celula(_inv_btns[key], key == _sel_item, q == 0)
		if _inv_bars.has(key):
			(_inv_bars[key] as ProgressBar).value = \
				float(_tools.get_durability(key)) \
				if (_tools != null and _tools.has_tool(key)) else 0.0


func _refresh_equipment() -> void:
	var eq := String(_tools.get_equipped()) if _tools != null else ""
	var has_torch: bool = _resources != null and _resources.has_torch()
	# Mão Direita: ferramenta equipada (ou tocha); nome embaixo.
	_preencher_slot("mao_direita",
		eq if eq != "" else ("tocha" if has_torch else ""))
	(_slot_names["mao_direita"] as Label).text = \
		String(_tools.get_tool_name(eq)) if eq != "" else (
		"Tocha" if has_torch else "Vazio")
	_preencher_slot("mao_esquerda",
		"tocha" if (eq != "" and has_torch) else "escudo")
	(_slot_names["mao_esquerda"] as Label).text = \
		"Tocha" if (eq != "" and has_torch) else "Vazio"
	(_slot_names["cabeca"] as Label).text = "Vazio"
	(_slot_names["peito"] as Label).text = "Vazio"


func _preencher_slot(key: String, icone: String) -> void:
	var centro: CenterContainer = _slot_icons.get(key)
	if centro == null:
		return
	for c in centro.get_children():
		c.queue_free()
	if icone != "":
		var ic := _icone(icone, 52)
		if icone == "escudo":
			ic.modulate = Color(1, 1, 1, 0.45)
		centro.add_child(ic)


func _refresh_crafts() -> void:
	if _craft_grid == null:
		return
	for c in _craft_grid.get_children():
		c.queue_free()
	_craft_btns.clear()
	for entry in _craft_entries():
		var id := String(entry["id"])
		var nome := String(ITEM_NAMES.get(
			String(entry.get("tool", id)), id))
		if String(entry["kind"]) == "repair":
			nome = "Reparar " + nome
		var b := _celula(id, nome)
		var st := _craft_state(entry)
		_estilo_celula(b, id == _sel_craft, String(st["estado"]) != "ok")
		if entry.has("selo"):
			_selo(b, String(entry["selo"]), COL_WOOD)
		elif String(entry["kind"]) == "breve":
			_selo(b, "Em breve", COL_LEAF)
		b.pressed.connect(selecionar_craft.bind(id))
		_craft_grid.add_child(b)
		_craft_btns[id] = b


func _linha_ingrediente(key: String, have: int, need: int) -> HBoxContainer:
	# Linha do guia: ícone + "Madeira: 6 / 2" + Disponível/Falta + ✓/✕.
	var ok := have >= need
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_icone(key, 48))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	var lab := _label("%s: %d / %d" % [
		String(ITEM_NAMES.get(key, key)), have, need], 18)
	col.add_child(lab)
	col.add_child(_label("Disponível" if ok else "Em falta", 14,
		COL_OK if ok else COL_BAD))
	row.add_child(col)
	var marca := _label("✓" if ok else "✕", 26, COL_OK if ok else COL_BAD)
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(marca)
	return row


func _refresh_detalhe() -> void:
	if _det_title == null:
		return
	for c in _det_icon_box.get_children():
		c.queue_free()
	for c in _det_ing.get_children():
		c.queue_free()
	if _aba == "livro":
		var sel := {}
		for e in _craft_entries():
			if String(e["id"]) == _sel_craft:
				sel = e
		if sel.is_empty():
			return
		_det_icon_box.add_child(_icone(_sel_craft, 128))
		var nome := String(ITEM_NAMES.get(
			String(sel.get("tool", _sel_craft)), _sel_craft))
		if String(sel["kind"]) == "repair":
			nome = "Reparar " + nome
		_det_title.text = nome.to_upper()
		_det_desc.text = String(ITEM_DESCS.get(
			String(sel.get("tool", _sel_craft)), ""))
		var cost := _craft_cost(sel)
		if cost.is_empty():
			_det_ing.add_child(_label("Sem receita ainda.", 15, COL_MUTED))
		for k in cost:
			_det_ing.add_child(_linha_ingrediente(
				String(k), _qty_of(String(k)), int(cost[k])))
		var st := _craft_state(sel)
		_det_note.text = String(st["nota"])
		_det_note.add_theme_color_override("font_color",
			COL_OK if String(st["estado"]) == "ok" else COL_BAD)
		_det_action.disabled = String(st["estado"]) != "ok"
		var verbo := "CRIAR"
		if String(sel["kind"]) == "build":
			verbo = "POSICIONAR"
		elif String(sel["kind"]) == "repair":
			verbo = "REPARAR"
		elif String(sel["kind"]) in ["mesa", "breve"]:
			verbo = "EM BREVE"
		ThemedButtons.set_text(_det_action, verbo)
	else:
		_det_icon_box.add_child(_icone(_sel_item, 128))
		_det_title.text = String(
			ITEM_NAMES.get(_sel_item, _sel_item)).to_upper()
		_det_desc.text = String(ITEM_DESCS.get(_sel_item, ""))
		_det_ing.add_child(_linha_ingrediente(
			_sel_item, _qty_of(_sel_item), 1))
		var eq := String(_tools.get_equipped()) if _tools != null else ""
		var equipavel: bool = _sel_item in TOOL_IDS and _tools != null \
			and _tools.has_tool(_sel_item)
		_det_note.text = "Na mão direita." if eq == _sel_item else (
			"Tens %d." % _qty_of(_sel_item))
		_det_note.add_theme_color_override("font_color", COL_MUTED)
		_det_action.disabled = not equipavel
		ThemedButtons.set_text(_det_action,
			"DESEQUIPAR" if eq == _sel_item else "EQUIPAR")


func _process(delta: float) -> void:
	if _root != null and _root.visible and _vp_world != null:
		_vp_time += delta
		_vp_world.rotation.y += delta * 0.25
