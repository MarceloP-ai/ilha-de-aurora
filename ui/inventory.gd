extends Node3D
## Inventário + Equipamento — "Mochila do Nino" (Ilha de Aurora).
## Ecrã de personagem: à ESQUERDA o Nino REAL EM 3D (o mesmo modelo
## do jogo, dentro de um SubViewport com luz suave e fundo de pano
## de areia), a rodar devagar e a respirar/piscar, com os lugares
## de equipamento à volta — Mão direita, Mão esquerda, Cabeça e
## Peito; à DIREITA os itens em grelha.
## EQUIPAR POR ARRASTAR: prime o item na grelha, arrasta-o até ao
## lugar de equipamento e larga — o lugar acende a verde se o item
## cabe lá e a vermelho se não cabe. Largar uma ferramenta de volta
## na grelha desequipa-a. Tocar num item e depois em "Equipar"
## continua a funcionar como alternativa (para quem não descobrir
## o arrastar). A tocha vai para a mão esquerda quando há ferramenta
## na direita, e volta à direita sem ferramenta (ver tools.gd).
## Lugares de Cabeça (Chapéu) e Peito (Colete) existem mas estão
## vazios/bloqueados — "em breve", para o futuro, sem inventar itens.
## Estilo: madeira quente, pano de areia, folhas verdes, cantos
## redondos, sem lona preta nem painel escuro genérico. Botão
## redondo "Mochila" no canto superior direito (por baixo do
## relógio). O jogo continua a correr por trás; o jogador
## não se mexe enquanto estiver aberto (Fechar, Esc ou I). Não abre
## a posicionar nem a dormir.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

const COL_WOOD := Color(0.42, 0.28, 0.14)
const COL_WOOD_LIGHT := Color(0.58, 0.40, 0.20)
const COL_CLOTH := Color(0.93, 0.86, 0.68)
const COL_SLOT := Color(0.86, 0.76, 0.55)
const COL_SLOT_EQ := Color(0.86, 0.76, 0.55, 0.80) # lugar de equipamento: translúcido para o boneco se ver através
const COL_SLOT_DIM := Color(0.82, 0.72, 0.52, 0.55)
const COL_TEXT := Color(0.25, 0.16, 0.08)
const COL_MUTED := Color(0.48, 0.36, 0.20)
const COL_ACCENT := Color(0.16, 0.55, 0.62)
const COL_LEAF := Color(0.32, 0.58, 0.18)
const COL_LEAF_LIGHT := Color(0.45, 0.70, 0.28)
const COL_OK := Color(0.20, 0.72, 0.30)
const COL_BAD := Color(0.90, 0.25, 0.20)

const ITEM_NAMES := {
	"madeira": "Madeira",
	"folhas": "Folhas",
	"pedra": "Pedra",
	"sucata": "Sucata",
	"minerio": "Minério",
	"machado": "Machado",
	"picareta": "Picareta",
	"facao": "Facão",
	"pa": "Pá",
	"tocha": "Tocha",
	"fogueira": "Fogueira forte",
	"cama": "Cama de folhas",
}
const ITEM_DESCS := {
	"madeira": "Madeira — troncos da floresta, para construir e acender fogo.",
	"folhas": "Folhas — dos arbustos da ilha, para a cama e para a tocha.",
	"pedra": "Pedra — pedras da praia, para a fogueira e para construir.",
	"sucata": "Sucata — metal dos destroços do avião, resto do acidente.",
	"minerio": "Minério — cristais roxos da rocha dura, para reparar ferramentas.",
	"machado": "Machado — corta madeira com 1 golpe. Durabilidade 100.",
	"picareta": "Picareta — parte pedra e rocha dura. Sem ela, a rocha não cede.",
	"facao": "Facão — corta folhas com um golpe lateral. De 2 em 2, +1 folha.",
	"pa": "Pá — escava os montes de areia da praia sul.",
	"tocha": "Tocha — luz que acompanha o Nino à noite.",
	"fogueira": "Fogueira forte — chamas e luz maiores, até ao nível 3.",
	"cama": "Cama de folhas — uma cama quentinha, feita de folhas.",
}
const TOOL_IDS: Array = ["machado", "picareta", "facao", "pa"]

var _resources: Node = null
var _placement: Node = null
var _missions: Node = null
var _tools: Node = null
var _nino_ref: Node3D = null
var _open := false
var _root: Control = null
var _frame: PanelContainer = null
var _left_panel: PanelContainer = null
var _right_panel: PanelContainer = null
var _qty_labels := {}
var _tool_bars := {}
var _slot_panels := {}
var _equip_labels := {}
var _equip_slot_panels := {}
var _pip_rects: Array = []
var _total_label: Label = null
var _desc_label: Label = null
var _equip_btn: Button = null
var _selected_key := ""
var _inv_btn: BotaoCircular = null
var _grid: GridContainer = null
# Filtros da grelha (grupo 2): "tudo" | "recursos" | "ferramentas".
# Recursos = 5 matérias-primas + itens criados não-ferramenta
# (Fogueira forte, Cama de folhas); Ferramentas = 4 ferramentas
# + Tocha; Tudo = os 12 itens.
const FILTER_RECURSOS: Array = ["madeira", "folhas", "pedra", "sucata", "minerio", "fogueira", "cama"]
const FILTER_FERRAMENTAS: Array = ["machado", "picareta", "facao", "pa", "tocha"]
var _filter := "tudo"
var _tab_btns := {}

# --- Nino 3D na vista (SubViewport) ---
var _vp_container: SubViewportContainer = null
var _vp_world: Node3D = null
var _vp_nino: Node3D = null
var _vp_body: Node3D = null
var _vp_arm_l: Node3D = null
var _vp_arm_r: Node3D = null
var _vp_eyes: Array = []
var _vp_time := 0.0
var _vp_blink_timer := 3.0
var _vp_blink_t := 0.0
var _vp_view_drag := false
var _vp_sync_key := ""
var _vp_copies := {}  # "tool:<id>" / "torch" -> Node3D copiado para a vista

# --- Arrastar e largar ---
var _press_key := ""
var _press_from := ""
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_key := ""
var _drag_from := ""
var _drag_pos := Vector2.ZERO
var _drag_preview: Control = null
var _drag_hover_slot := ""
var _flash_slot := ""
var _flash_timer := 0.0


func setup(canvas: CanvasLayer, resources_node: Node, placement_node: Node, missions_node: Node, tools_node: Node = null, nino: Node3D = null) -> void:
	_resources = resources_node
	_placement = placement_node
	_missions = missions_node
	_tools = tools_node
	_nino_ref = nino
	_build_ui(canvas)


func set_tools(t: Node) -> void:
	_tools = t


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: botão redondo da Mochila (canto
	# superior direito). O painel da mochila é centrado, por isso
	# já fica dentro da área segura por construção.
	IlhaGohud.shift_edge(_inv_btn, "top_right", m)


func is_open() -> bool:
	return _open


func toggle_inventory() -> bool:
	if _open:
		close_inventory()
		return true
	return open_inventory()


func open_inventory() -> bool:
	if _open:
		return true
	if _placement != null and _placement.has_method("is_placing") and _placement.is_placing():
		if _resources != null:
			_resources.show_toast("Fecha o posicionamento primeiro")
		return false
	if _missions != null and _missions.has_method("is_sleeping") and _missions.is_sleeping():
		return false
	_open = true
	if _resources != null and _resources.has_method("set_inventory_open"):
		_resources.set_inventory_open(true)
	if _missions != null and _missions.has_method("set_inventory_open"):
		_missions.set_inventory_open(true)
	_refresh()
	_root.visible = true
	if _frame != null:
		IlhaGohud.panel_open_tween(_frame)
	return true


func close_inventory() -> void:
	if not _open:
		return
	_open = false
	_cancel_drag()
	if _frame != null:
		IlhaGohud.panel_close_tween(_frame, _root)
	else:
		_root.visible = false
	if _resources != null and _resources.has_method("set_inventory_open"):
		_resources.set_inventory_open(false)
	if _missions != null and _missions.has_method("set_inventory_open"):
		_missions.set_inventory_open(false)


func _refresh() -> void:
	if _resources == null:
		return
	var inv: Dictionary = _resources.get_inventory()
	for k in ["madeira", "folhas", "pedra", "sucata", "minerio"]:
		if _qty_labels.has(k):
			(_qty_labels[k] as Label).text = "×%d" % int(inv.get(k, 0))
	if _tools != null:
		for tid in TOOL_IDS:
			if _qty_labels.has(tid):
				if _tools.has_tool(tid):
					(_qty_labels[tid] as Label).text = "×1"
				else:
					(_qty_labels[tid] as Label).text = "×0"
			if _tool_bars.has(tid):
				var bar: ProgressBar = _tool_bars[tid]
				bar.value = float(_tools.get_durability(tid)) if _tools.has_tool(tid) else 0.0
	if _qty_labels.has("tocha"):
		(_qty_labels["tocha"] as Label).text = "×1" if _resources.has_torch() else "×0"
	if _qty_labels.has("fogueira"):
		(_qty_labels["fogueira"] as Label).text = "Nv %d" % _resources.get_fire_level()
		var lvl: int = _resources.get_fire_level()
		for i in _pip_rects.size():
			(_pip_rects[i] as ColorRect).color = Color(1.0, 0.55, 0.15) if i < lvl else Color(0.62, 0.56, 0.44)
	if _qty_labels.has("cama"):
		(_qty_labels["cama"] as Label).text = "×1" if _resources.bed_built() else "×0"
	if _total_label != null and _resources.has_method("get_total_collected"):
		_total_label.text = "Recolhido nesta sessão: %d recursos" % _resources.get_total_collected()
	_refresh_equipment()
	_sync_viewport()


func set_filter(tab: String) -> void:
	# Mudar de aba: a seleção mantém-se se o item continuar
	# visível; senão limpa-se (sem item selecionado fantasma).
	if tab != "tudo" and tab != "recursos" and tab != "ferramentas":
		return
	_filter = tab
	_apply_filter()
	if _selected_key != "" and not _is_key_visible(_selected_key):
		_selected_key = ""
		if _desc_label != null:
			_desc_label.text = "Toca num item para ver o que é."
	_refresh_equipment()
	_update_tab_styles()


func get_filter() -> String:
	return _filter


func get_visible_item_count() -> int:
	# Itens visíveis na aba atual (para a auditoria).
	var n := 0
	for k in _slot_panels:
		if (_slot_panels[k] as PanelContainer).visible:
			n += 1
	return n


func _is_key_visible(key: String) -> bool:
	if _filter == "tudo":
		return true
	if _filter == "recursos":
		return key in FILTER_RECURSOS
	return key in FILTER_FERRAMENTAS


func _apply_filter() -> void:
	for k in _slot_panels:
		(_slot_panels[k] as PanelContainer).visible = _is_key_visible(k)


func _tab_style(selected: bool) -> StyleBoxFlat:
	# Aba selecionada: folha com rebordo dourado; as outras:
	# madeira com rebordo de areia.
	var s := StyleBoxFlat.new()
	if selected:
		s.bg_color = Color(0.32, 0.58, 0.18)
		s.set_border_width_all(3)
	else:
		s.bg_color = Color(0.55, 0.36, 0.18)
		s.set_border_width_all(2)
	s.border_color = Color(0.93, 0.86, 0.68)
	s.set_corner_radius_all(10)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s


func _update_tab_styles() -> void:
	for tab in _tab_btns:
		var btn: Button = _tab_btns[tab]
		btn.add_theme_stylebox_override("normal", _tab_style(tab == _filter))
		btn.add_theme_stylebox_override("hover", _tab_style(tab == _filter))
		btn.add_theme_stylebox_override("pressed", _tab_style(tab == _filter))


func _refresh_equipment() -> void:
	# Lugares de equipamento: Mão direita (ferramenta, ou tocha se
	# não houver ferramenta), Mão esquerda (tocha se houver
	# ferramenta), Cabeça e Peito (vazios, "em breve").
	var eq := ""
	var has_torch := false
	if _tools != null:
		eq = String(_tools.get_equipped())
	if _resources != null:
		has_torch = _resources.has_torch()
	if _equip_labels.has("mao_direita"):
		var lab: Label = _equip_labels["mao_direita"]
		if eq != "":
			lab.text = String(_tools.get_tool_name(eq))
		elif has_torch:
			lab.text = "Tocha"
		else:
			lab.text = "Vazio"
	if _equip_labels.has("mao_esquerda"):
		var lab2: Label = _equip_labels["mao_esquerda"]
		lab2.text = "Tocha" if (eq != "" and has_torch) else "Vazio"
	if _equip_btn != null:
		if _selected_key in TOOL_IDS and _tools != null and _tools.has_tool(_selected_key):
			_equip_btn.visible = true
			ThemedButtons.set_text(_equip_btn, "Desequipar" if eq == _selected_key else "Equipar")
		else:
			_equip_btn.visible = false


func _flat(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.set_border_width_all(border_w)
		s.border_color = border
	return s


func _wood_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _flat(Color(0.55, 0.36, 0.18), 10))
	btn.add_theme_stylebox_override("hover", _flat(Color(0.65, 0.44, 0.24), 10))
	btn.add_theme_stylebox_override("pressed", _flat(Color(0.45, 0.28, 0.13), 10))
	btn.add_theme_stylebox_override("disabled", _flat(Color(0.45, 0.42, 0.38), 10))
	btn.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))


func _slot_style(selected: bool, dim: bool = false) -> StyleBoxFlat:
	# Cartão da grelha com relevo: sombra suave por baixo e
	# rebordo claro — o cartão lê-se como "levantado" do pano.
	var s: StyleBoxFlat
	if dim:
		s = _flat(COL_SLOT_DIM, 12, Color(0.55, 0.45, 0.30, 0.4), 2)
	elif selected:
		s = _flat(COL_SLOT, 12, COL_ACCENT, 3)
	else:
		s = _flat(COL_SLOT, 12, COL_WOOD_LIGHT, 2)
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


func _rect(parent: Control, pos: Vector2, size: Vector2, color: Color, rot: float = 0.0) -> ColorRect:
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


func _make_icon(kind: String) -> Control:
	# Textura primeiro (256 px, estilo da prancha): se há uma
	# textura para este item, mostra-se ela a 60 px; sem textura
	# (ex.: "cama", "abrigo"), cai no desenho por código abaixo.
	var tex := ThemedButtons._textura_para(kind)
	if tex != null:
		var c0 := Control.new()
		c0.custom_minimum_size = Vector2(60, 60)
		c0.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c0.add_child(tr)
		return c0
	var c := Control.new()
	c.custom_minimum_size = Vector2(60, 60)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match kind:
		"madeira":
			_rect(c, Vector2(6, 30), Vector2(48, 14), Color(0.58, 0.40, 0.20), -0.12)
			_rect(c, Vector2(10, 12), Vector2(40, 12), Color(0.45, 0.30, 0.16), 0.18)
			_rect(c, Vector2(48, 30), Vector2(8, 14), Color(0.72, 0.55, 0.32), -0.12)
		"folhas":
			_rect(c, Vector2(14, 14), Vector2(32, 32), COL_LEAF, PI * 0.25)
			_rect(c, Vector2(22, 22), Vector2(16, 16), COL_LEAF_LIGHT, PI * 0.25)
		"pedra":
			_rect(c, Vector2(8, 22), Vector2(44, 28), Color(0.55, 0.57, 0.62))
			_rect(c, Vector2(28, 10), Vector2(20, 18), Color(0.38, 0.40, 0.45))
		"sucata":
			_rect(c, Vector2(6, 22), Vector2(48, 20), Color(0.78, 0.80, 0.83))
			_rect(c, Vector2(6, 30), Vector2(48, 6), Color(0.25, 0.45, 0.65))
			_rect(c, Vector2(36, 8), Vector2(16, 16), Color(0.55, 0.58, 0.62))
		"minerio":
			_rect(c, Vector2(10, 24), Vector2(40, 28), Color(0.30, 0.30, 0.38))
			_rect(c, Vector2(20, 8), Vector2(14, 22), Color(0.72, 0.45, 0.85), 0.3)
			_rect(c, Vector2(36, 14), Vector2(10, 16), Color(0.85, 0.65, 0.95), -0.3)
		"machado":
			_rect(c, Vector2(26, 14), Vector2(8, 40), Color(0.45, 0.30, 0.16))
			_rect(c, Vector2(14, 8), Vector2(32, 14), Color(0.72, 0.74, 0.78))
			_rect(c, Vector2(40, 8), Vector2(8, 14), Color(0.45, 0.47, 0.52))
		"picareta":
			_rect(c, Vector2(26, 14), Vector2(8, 40), Color(0.45, 0.30, 0.16))
			_rect(c, Vector2(8, 8), Vector2(44, 10), Color(0.72, 0.74, 0.78))
			_rect(c, Vector2(6, 14), Vector2(8, 10), Color(0.45, 0.47, 0.52), 0.5)
			_rect(c, Vector2(46, 14), Vector2(8, 10), Color(0.45, 0.47, 0.52), -0.5)
		"facao":
			_rect(c, Vector2(26, 34), Vector2(8, 22), Color(0.45, 0.30, 0.16))
			_rect(c, Vector2(26, 6), Vector2(8, 30), Color(0.72, 0.74, 0.78))
			_rect(c, Vector2(26, 6), Vector2(8, 10), Color(0.45, 0.47, 0.52))
		"pa":
			_rect(c, Vector2(26, 8), Vector2(8, 34), Color(0.45, 0.30, 0.16))
			_rect(c, Vector2(18, 40), Vector2(24, 16), Color(0.45, 0.47, 0.52))
		"tocha":
			_rect(c, Vector2(26, 28), Vector2(8, 28), Color(0.45, 0.30, 0.16))
			_rect(c, Vector2(20, 6), Vector2(20, 24), Color(1.0, 0.55, 0.15))
			_rect(c, Vector2(25, 14), Vector2(10, 14), Color(1.0, 0.85, 0.35))
		"fogueira":
			_rect(c, Vector2(10, 46), Vector2(12, 10), Color(0.45, 0.47, 0.52))
			_rect(c, Vector2(26, 48), Vector2(12, 10), Color(0.45, 0.47, 0.52))
			_rect(c, Vector2(42, 46), Vector2(12, 10), Color(0.45, 0.47, 0.52))
			_rect(c, Vector2(22, 18), Vector2(16, 26), Color(1.0, 0.55, 0.15))
			_rect(c, Vector2(26, 26), Vector2(8, 16), Color(1.0, 0.85, 0.35))
		"cama":
			_rect(c, Vector2(4, 32), Vector2(52, 16), COL_LEAF)
			_rect(c, Vector2(8, 24), Vector2(18, 12), Color(0.55, 0.75, 0.40))
			_rect(c, Vector2(30, 34), Vector2(22, 12), Color(0.18, 0.45, 0.20))
	return c


func _select_slot(key: String) -> void:
	_selected_key = key
	for k in _slot_panels:
		var p: PanelContainer = _slot_panels[k]
		p.add_theme_stylebox_override("panel", _slot_style(k == key, false))
	if _desc_label != null:
		_desc_label.text = String(ITEM_DESCS.get(key, ""))
	_refresh_equipment()


func _on_equip_pressed() -> void:
	if _tools == null or _selected_key == "":
		return
	if String(_tools.get_equipped()) == _selected_key:
		_tools.unequip()
	else:
		_tools.equip(_selected_key)
	_refresh()


# ------------------------------------------------------------------
# Nino 3D na vista (SubViewport)
# ------------------------------------------------------------------
func _build_viewport(parent: Control) -> void:
	# O Nino REAL do jogo, dentro do seu próprio mundo 3D: luz
	# quente suave, fundo de pano de areia e um disco de areia
	# por baixo dos pés. O modelo é o nino.tscn do jogo — cabeça
	# grande, rosto, cabelo em camadas, camisa, calça e sapatos.
	_vp_container = SubViewportContainer.new()
	_vp_container.custom_minimum_size = Vector2(340, 400)
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	parent.add_child(_vp_container)
	_vp_container.gui_input.connect(_on_viewport_input)
	var vp := SubViewport.new()
	vp.size = Vector2i(340, 400)
	vp.own_world_3d = true
	vp.transparent_bg = false
	_vp_container.add_child(vp)
	_vp_world = Node3D.new()
	_vp_world.name = "MundoVista"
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
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	_vp_world.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(2.0, 2.6, 5.0)
	cam.fov = 30.0
	cam.current = true
	_vp_world.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	# Base CIRCULAR de areia por baixo dos pés (grupo 2): um disco
	# com rebordo de madeira — o Nino fica num pedestal redondo,
	# como uma figura de diorama, em vez de num quadrado.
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
	var rim := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 1.85
	rcyl.bottom_radius = 1.85
	rcyl.height = 0.06
	rcyl.radial_segments = 32
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.42, 0.28, 0.14)
	rmat.roughness = 1.0
	rcyl.material = rmat
	rim.mesh = rcyl
	rim.position = Vector3(0, -0.10, 0)
	_vp_world.add_child(rim)
	# O modelo: instancia-se o nino.tscn. O _ready do nino.gd
	# corre ao entrar na árvore e deixa-o na pose deitado da
	# intro — por isso, logo a seguir, tira-se o script (o boneco
	# da vista não anda, não pula nem acorda) e repõe-se a pose
	# de pé, direita, com os braços ao lado do corpo.
	_vp_nino = load("res://scenes/nino.tscn").instantiate() as Node3D
	_vp_nino.name = "NinoVista"
	_vp_nino.scale = Vector3(1.3, 1.3, 1.3)
	_vp_world.add_child(_vp_nino)
	_vp_nino.set_script(null)
	_reset_vp_pose()
	var shadow: MeshInstance3D = _vp_nino.get_node_or_null("SombraContato") as MeshInstance3D
	if shadow != null:
		shadow.visible = false
	var col: CollisionShape3D = _vp_nino.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null:
		col.disabled = true
	_vp_body = _vp_nino.get_node_or_null("CorpoGrupo") as Node3D
	_vp_arm_l = _vp_nino.get_node_or_null("BracoEsquerdo") as Node3D
	_vp_arm_r = _vp_nino.get_node_or_null("BracoDireito") as Node3D
	var head: Node3D = _vp_nino.get_node_or_null("CabecaGrupo") as Node3D
	if head != null:
		for eye_name in ["OlhoEsquerdo", "OlhoDireito"]:
			var e: MeshInstance3D = head.get_node_or_null(eye_name) as MeshInstance3D
			if e != null:
				_vp_eyes.append(e)


func _reset_vp_pose() -> void:
	# Pose de pé, direita: repõe as rotações/posições que o _ready
	# do nino.gd tinha deixado na pose deitado da intro.
	var body: Node3D = _vp_nino.get_node_or_null("CorpoGrupo") as Node3D
	if body != null:
		body.rotation = Vector3.ZERO
		body.position = Vector3(0, 0, 0)
		body.scale = Vector3.ONE
	var head: Node3D = _vp_nino.get_node_or_null("CabecaGrupo") as Node3D
	if head != null:
		head.rotation = Vector3.ZERO
		head.position = Vector3(0, 1.16, 0)
	for arm_name in ["BracoEsquerdo", "BracoDireito"]:
		var arm: Node3D = _vp_nino.get_node_or_null(arm_name) as Node3D
		if arm != null:
			arm.rotation = Vector3.ZERO
	for leg_name in ["PernaEsquerda", "PernaDireita"]:
		var leg: Node3D = _vp_nino.get_node_or_null(leg_name) as Node3D
		if leg != null:
			leg.rotation = Vector3.ZERO


func _vp_main_node(path: String) -> Node3D:
	if _nino_ref == null:
		return null
	return _nino_ref.get_node_or_null(path) as Node3D


func _sync_viewport() -> void:
	# Espelha o equipamento do jogo no boneco da vista: a
	# ferramenta equipada aparece na mão direita dele e a tocha
	# na mão esquerda (se houver ferramenta) ou direita.
	# Só se reconstrói quando o equipamento muda (chave eq|tocha).
	if _vp_nino == null:
		return
	var eq := ""
	var has_torch := false
	if _tools != null:
		eq = String(_tools.get_equipped())
	if _resources != null:
		has_torch = _resources.has_torch()
	var key := eq + "|" + ("1" if has_torch else "0")
	if key == _vp_sync_key:
		return
	_vp_sync_key = key
	for k in _vp_copies:
		var old: Node = _vp_copies[k]
		if old != null and is_instance_valid(old):
			old.queue_free()
	_vp_copies.clear()
	if eq != "":
		var src: Node3D = _vp_main_node("BracoDireito/Ferramenta" + String(_tools.get_tool_name(eq)))
		if src != null:
			var copy: Node3D = src.duplicate() as Node3D
			copy.visible = true
			# Braço levantado (-1,0): a cópia fica vertical, como
			# a ferramenta no jogo (ver tools.gd _process).
			copy.rotation.x = 1.0
			(_vp_nino.get_node("BracoDireito") as Node3D).add_child(copy)
			_vp_copies["tool"] = copy
	if has_torch:
		var torch_left := eq != ""
		var src_arm := "BracoEsquerdo" if torch_left else "BracoDireito"
		var src_t: Node3D = _vp_main_node(src_arm + "/Tocha")
		if src_t != null:
			var copy_t: Node3D = src_t.duplicate() as Node3D
			copy_t.visible = true
			# Tocha vertical no braço levantado, como no jogo.
			copy_t.rotation.x = 1.0
			(_vp_nino.get_node(src_arm) as Node3D).add_child(copy_t)
			_vp_copies["torch"] = copy_t
	# Braços: a ferramenta segura-se levantada (-1,0 rad), como a
	# tocha — antes, com ferramenta, o braço direito da vista
	# ficava ao lado do corpo e a ferramenta pendia colada a ele
	# (o mesmo bug da foto do telemóvel, na Mochila).
	if _vp_arm_r != null:
		_vp_arm_r.rotation.x = -1.0 if (eq != "" or has_torch) else 0.0
	if _vp_arm_l != null:
		_vp_arm_l.rotation.x = -1.0 if (has_torch and eq != "") else 0.0


func _on_viewport_input(event: InputEvent) -> void:
	# Rodar o boneco com o dedo/rato sobre a vista: arrastar
	# para os lados roda o mundo da vista. A rotação automática
	# pausa enquanto se arrasta e volta 1,5 s depois.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_vp_view_drag = mb.pressed
	elif event is InputEventMouseMotion and _vp_view_drag:
		var mm := event as InputEventMouseMotion
		_vp_world.rotation.y += mm.relative.x * 0.012
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_vp_world.rotation.y += sd.relative.x * 0.012


# ------------------------------------------------------------------
# Arrastar e largar (equipar)
# ------------------------------------------------------------------
func _fits_in_slot(key: String, slot: String) -> bool:
	match slot:
		"mao_direita":
			return key in TOOL_IDS or key == "tocha"
		"mao_esquerda":
			return key == "tocha"
		_:
			return false


func _slot_item_for(slot: String) -> String:
	# O item que está equipado nesse lugar ("" se vazio).
	var eq := ""
	var has_torch := false
	if _tools != null:
		eq = String(_tools.get_equipped())
	if _resources != null:
		has_torch = _resources.has_torch()
	match slot:
		"mao_direita":
			if eq != "":
				return eq
			return "tocha" if has_torch else ""
		"mao_esquerda":
			return "tocha" if (eq != "" and has_torch) else ""
	return ""


func _equip_slot_style(state: String) -> StyleBoxFlat:
	# Lugares CIRCULARES (grupo 2): raio 42 num painel 84x84.
	# normal / ok (cabe) / bad (não cabe).
	if state == "ok":
		return _flat(COL_SLOT_EQ, 42, COL_OK, 3)
	if state == "bad":
		return _flat(COL_SLOT_EQ, 42, COL_BAD, 3)
	return _flat(COL_SLOT_EQ, 42, COL_WOOD_LIGHT, 2)


func _update_drag_highlight() -> void:
	for slot in _equip_slot_panels:
		var panel: PanelContainer = _equip_slot_panels[slot]
		if not _dragging:
			panel.add_theme_stylebox_override("panel", _equip_slot_style("normal"))
		elif slot == _drag_hover_slot:
			panel.add_theme_stylebox_override("panel", _equip_slot_style("ok" if _fits_in_slot(_drag_key, slot) else "bad"))
		else:
			panel.add_theme_stylebox_override("panel", _equip_slot_style("normal"))


func _start_drag(key: String, from: String, pos: Vector2) -> void:
	_dragging = true
	_drag_key = key
	_drag_from = from
	_drag_pos = pos
	_drag_hover_slot = ""
	if _drag_preview == null:
		_drag_preview = Control.new()
		_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_preview.size = Vector2(72, 72)
		_drag_preview.custom_minimum_size = Vector2(72, 72)
		_root.add_child(_drag_preview)
	_drag_preview.visible = true
	for c in _drag_preview.get_children():
		c.queue_free()
	var icon := _make_icon(key)
	icon.position = Vector2(6, 6)
	_drag_preview.add_child(icon)
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.86, 0.68, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_preview.add_child(bg)
	_drag_preview.move_child(bg, 0)
	_drag_preview.position = pos - Vector2(36, 36)
	_update_drag_highlight()


func _cancel_drag() -> void:
	_dragging = false
	_drag_key = ""
	_drag_from = ""
	_press_key = ""
	_press_from = ""
	_drag_hover_slot = ""
	if _drag_preview != null:
		_drag_preview.visible = false
	_update_drag_highlight()


func _finish_drag(pos: Vector2) -> void:
	var key := _drag_key
	var from := _drag_from
	_drag_pos = pos
	# Largar num lugar de equipamento?
	var target := ""
	for slot in _equip_slot_panels:
		var panel: PanelContainer = _equip_slot_panels[slot]
		if panel.get_global_rect().has_point(pos):
			target = slot
			break
	_cancel_drag()
	if target != "":
		_drop_on_slot(key, target)
		return
	# Largar de volta na grelha: desequipa (só ferramentas).
	if from == "slot" and _grid != null and _grid.get_global_rect().has_point(pos):
		if key in TOOL_IDS and _tools != null and String(_tools.get_equipped()) == key:
			_tools.unequip()
			_refresh()
			if _resources != null:
				_resources.show_toast("%s desequipada" % String(_tools.get_tool_name(key)))
		return
	# Largar noutro lado: cancela, sem fazer nada.


func _drop_on_slot(key: String, slot: String) -> void:
	if not _fits_in_slot(key, slot):
		_flash_slot = slot
		_flash_timer = 0.35
		_update_drag_highlight()
		if _resources != null:
			_resources.show_toast("Não cabe aí")
		return
	if key in TOOL_IDS:
		if slot == "mao_direita" and _tools != null:
			_tools.equip(key)
			_refresh()
			if _resources != null:
				_resources.show_toast("%s equipada!" % String(_tools.get_tool_name(key)))
		return
	if key == "tocha":
		var eq := ""
		if _tools != null:
			eq = String(_tools.get_equipped())
		if slot == "mao_direita" and eq == "":
			if _resources != null:
				_resources.show_toast("A tocha já está na mão direita")
		elif slot == "mao_esquerda" and eq != "":
			if _resources != null:
				_resources.show_toast("A tocha já está na mão esquerda")
		elif slot == "mao_esquerda" and eq == "":
			if _resources != null:
				_resources.show_toast("Equipa primeiro uma ferramenta — a tocha fica na direita")


func _pointer_pos(event: InputEvent) -> Vector2:
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).position
	if event is InputEventMouseMotion:
		return (event as InputEventMouseMotion).position
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).position
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).position
	return Vector2.ZERO


func _input(event: InputEvent) -> void:
	# Arrastar e largar: tudo aqui, num só sítio, para rato e
	# toque. Um toque curto (sem arrastar) continua a ser um
	# toque — seleciona o item, como antes.
	if not _open:
		return
	var is_press := false
	var is_release := false
	var is_move := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			is_press = mb.pressed
			is_release = not mb.pressed
	elif event is InputEventMouseMotion:
		is_move = true
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		is_press = st.pressed
		is_release = not st.pressed
	elif event is InputEventScreenDrag:
		is_move = true
	if is_press:
		var pos := _pointer_pos(event)
		_drag_pos = pos
		for k in _slot_panels:
			var panel: PanelContainer = _slot_panels[k]
			# Aba de filtro: um cartão escondido não se agarra —
			# o seu retângulo continua a existir, só não se vê.
			if not panel.visible:
				continue
			if panel.get_global_rect().has_point(pos):
				_press_key = k
				_press_from = "grid"
				_press_pos = pos
				return
		for slot in _equip_slot_panels:
			var panel2: PanelContainer = _equip_slot_panels[slot]
			if panel2.get_global_rect().has_point(pos):
				var item := _slot_item_for(slot)
				if item != "":
					_press_key = item
					_press_from = "slot"
					_press_pos = pos
				return
		return
	if is_move:
		var mpos := _pointer_pos(event)
		_drag_pos = mpos
		if _dragging:
			_drag_hover_slot = ""
			for slot in _equip_slot_panels:
				var panel: PanelContainer = _equip_slot_panels[slot]
				if panel.get_global_rect().has_point(mpos):
					_drag_hover_slot = slot
					break
			_update_drag_highlight()
			return
		if _press_key != "" and mpos.distance_to(_press_pos) > 14.0:
			_start_drag(_press_key, _press_from, mpos)
		return
	if is_release:
		var rpos := _pointer_pos(event)
		_drag_pos = rpos
		if _dragging:
			_finish_drag(rpos)
			return
		if _press_key != "":
			# Toque curto no mesmo sítio: selecionar.
			var hit := false
			for k in _slot_panels:
				var panel: PanelContainer = _slot_panels[k]
				if k == _press_key and panel.get_global_rect().has_point(rpos):
					hit = true
			if hit:
				_select_slot(_press_key)
			_press_key = ""
			_press_from = ""


func _equip_slot(parent: Control, key: String, title: String, pos: Vector2, dim: bool = false) -> void:
	# Um lugar de equipamento CIRCULAR à volta do personagem:
	# título pequeno em cima e, por baixo, o círculo (84x84) com
	# o item equipado (ou "Vazio" / "Em breve"). O círculo é o
	# alvo do arrastar — o título fica fora dele para o texto
	# caber ("Mão esquerda" não cabe num círculo de 84 px).
	var t := Label.new()
	t.text = title
	t.position = pos
	t.size = Vector2(84, 18)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", COL_MUTED)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	var slot := PanelContainer.new()
	slot.position = pos + Vector2(0, 20)
	slot.size = Vector2(84, 84)
	slot.custom_minimum_size = Vector2(84, 84)
	slot.add_theme_stylebox_override("panel", _flat(COL_SLOT_DIM if dim else COL_SLOT_EQ, 42, COL_WOOD_LIGHT, 2))
	parent.add_child(slot)
	_equip_slot_panels[key] = slot
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	slot.add_child(v)
	var lab := Label.new()
	lab.text = "Em breve" if dim else "Vazio"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", COL_TEXT)
	v.add_child(lab)
	_equip_labels[key] = lab


func _build_ui(canvas: CanvasLayer) -> void:
	# Botão redondo da Mochila, no canto superior direito, por
	# baixo do relógio. Botão circular do guia (68 px): o toque
	# simula a ação "mochila" e a tecla I dispara a mesma ação
	# — o jogo ouve a ação em _unhandled_input, sem "pressed".
	_inv_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_inv_btn.name = "BotaoMochila"
	_inv_btn.text = ""
	_inv_btn.tooltip_text = "Mochila"
	_inv_btn.focus_mode = Control.FOCUS_NONE
	_inv_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_inv_btn.custom_minimum_size = Vector2(68, 68)
	_inv_btn.icone_nome = "mochila"
	_inv_btn.acao_input = &"mochila"
	_inv_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inv_btn.offset_left = -94.0
	_inv_btn.offset_top = 66.0
	_inv_btn.offset_right = -26.0
	_inv_btn.offset_bottom = 134.0
	canvas.add_child(_inv_btn)
	_root = Control.new()
	_root.name = "PainelMochila"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	canvas.add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.12, 0.10, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	# Moldura de madeira (o mesmo estilo da mochila), com rebordo
	# dourado. Dentro dela, DOIS painéis separados (grupo 2) —
	# o do personagem e o dos itens — com fundos distintos e uma
	# faixa de madeira entre eles, para se lerem como dois
	# painéis e não como uma folha contínua.
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(1180, 660)
	_frame = frame
	frame.add_theme_stylebox_override("panel", _flat(COL_WOOD, 20, Color(0.93, 0.86, 0.68), 2))
	var frame_style := frame.get_theme_stylebox("panel") as StyleBoxFlat
	frame_style.content_margin_left = 10.0
	frame_style.content_margin_right = 10.0
	frame_style.content_margin_top = 10.0
	frame_style.content_margin_bottom = 10.0
	center.add_child(frame)
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 16)
	frame.add_child(main_row)
	# ---- LADO ESQUERDO: o personagem 3D e os equipamentos ----
	var left_panel := PanelContainer.new()
	_left_panel = left_panel
	var left_cloth := _flat(Color(0.88, 0.80, 0.60), 14, COL_WOOD_LIGHT, 2)
	left_cloth.content_margin_left = 14.0
	left_cloth.content_margin_right = 14.0
	left_cloth.content_margin_top = 12.0
	left_cloth.content_margin_bottom = 12.0
	left_panel.add_theme_stylebox_override("panel", left_cloth)
	main_row.add_child(left_panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(340, 0)
	left_panel.add_child(left)
	var char_title := Label.new()
	char_title.text = "Nino — 19 anos"
	char_title.add_theme_font_size_override("font_size", 24)
	char_title.add_theme_color_override("font_color", COL_TEXT)
	left.add_child(char_title)
	var char_sub := Label.new()
	char_sub.text = "Explorador da Ilha de Aurora"
	char_sub.add_theme_font_size_override("font_size", 15)
	char_sub.add_theme_color_override("font_color", COL_MUTED)
	left.add_child(char_sub)
	var char_area := Control.new()
	char_area.custom_minimum_size = Vector2(340, 400)
	left.add_child(char_area)
	_build_viewport(char_area)
	# Lugares CIRCULARES nos quatro cantos da vista, para nunca
	# taparem o boneco: Cabeça e Peito em cima, mãos em baixo.
	# Cada lugar ocupa 84x104 (título + círculo de 84).
	_equip_slot(char_area, "peito", "Peito", Vector2(0, 0), true)
	_equip_slot(char_area, "cabeca", "Cabeça", Vector2(256, 0), true)
	_equip_slot(char_area, "mao_esquerda", "Mão esquerda", Vector2(0, 296))
	_equip_slot(char_area, "mao_direita", "Mão direita", Vector2(256, 296))
	var equip_note := Label.new()
	equip_note.text = "Arrasta uma ferramenta até à mão do Nino, ou toca nela e depois em Equipar."
	equip_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	equip_note.add_theme_font_size_override("font_size", 15)
	equip_note.add_theme_color_override("font_color", COL_MUTED)
	left.add_child(equip_note)
	# Botão Equipar no painel do personagem (grupo 2): equipa
	# o item selecionado na grelha (só aparece com uma
	# ferramenta selecionada — ver _refresh_equipment).
	_equip_btn = Button.new()
	_equip_btn.text = "Equipar"
	_equip_btn.custom_minimum_size = Vector2(170, 50)
	_equip_btn.add_theme_font_size_override("font_size", 19)
	_equip_btn.visible = false
	ThemedButtons.style_button(_equip_btn, "leaf", "confirmar")
	_equip_btn.pressed.connect(_on_equip_pressed)
	left.add_child(_equip_btn)
	# ---- LADO DIREITO: os itens ----
	var right_panel := PanelContainer.new()
	_right_panel = right_panel
	var cloth := _flat(COL_CLOTH, 14, COL_WOOD_LIGHT, 2)
	cloth.content_margin_left = 22.0
	cloth.content_margin_right = 22.0
	cloth.content_margin_top = 16.0
	cloth.content_margin_bottom = 16.0
	right_panel.add_theme_stylebox_override("panel", cloth)
	main_row.add_child(right_panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	var leaf_box := Control.new()
	leaf_box.custom_minimum_size = Vector2(30, 30)
	leaf_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect(leaf_box, Vector2(4, 4), Vector2(22, 22), COL_LEAF, PI * 0.25)
	title_row.add_child(leaf_box)
	var title := Label.new()
	title.text = "Mochila do Nino"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", COL_TEXT)
	title_row.add_child(title)
	right.add_child(title_row)
	var sub := Label.new()
	sub.text = "Recursos, ferramentas e coisas da ilha"
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", COL_MUTED)
	right.add_child(sub)
	# Abas de filtro (grupo 2): Tudo / Recursos / Ferramentas.
	# Evitam a rolagem quando chegarem mais itens.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	for tab in [["tudo", "Tudo"], ["recursos", "Recursos"], ["ferramentas", "Ferramentas"]]:
		var tb := Button.new()
		tb.text = String(tab[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(150, 44)
		tb.add_theme_font_size_override("font_size", 18)
		tb.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
		tb.pressed.connect(set_filter.bind(String(tab[0])))
		tabs.add_child(tb)
		_tab_btns[String(tab[0])] = tb
	_update_tab_styles()
	var grid := GridContainer.new()
	_grid = grid
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	right.add_child(grid)
	for key in ["madeira", "folhas", "pedra", "sucata", "minerio", "machado", "picareta", "facao", "pa", "tocha", "fogueira", "cama"]:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(168, 128)
		slot.add_theme_stylebox_override("panel", _slot_style(false))
		grid.add_child(slot)
		_slot_panels[key] = slot
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 2)
		slot.add_child(sv)
		# Rebordo claro no topo do cartão: o relevo "levantado".
		var top_edge := ColorRect.new()
		top_edge.color = Color(1.0, 0.97, 0.88, 0.55)
		top_edge.custom_minimum_size = Vector2(0, 4)
		top_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(top_edge)
		var icon_wrap := CenterContainer.new()
		icon_wrap.add_child(_make_icon(key))
		sv.add_child(icon_wrap)
		var name_lab := Label.new()
		name_lab.text = String(ITEM_NAMES[key])
		name_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lab.add_theme_font_size_override("font_size", 16)
		name_lab.add_theme_color_override("font_color", COL_TEXT)
		sv.add_child(name_lab)
		var qty := Label.new()
		qty.text = "×0"
		qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		qty.add_theme_font_size_override("font_size", 19)
		qty.add_theme_color_override("font_color", Color(0.10, 0.45, 0.50))
		sv.add_child(qty)
		_qty_labels[key] = qty
		if key in TOOL_IDS:
			var bar := ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.value = 0.0
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(120, 10)
			# Barra de durabilidade VERDE (grupo 2): fundo escuro
			# de madeira + enchimento verde-folha.
			bar.add_theme_stylebox_override("background", _flat(Color(0.25, 0.16, 0.08), 5))
			bar.add_theme_stylebox_override("fill", _flat(Color(0.20, 0.72, 0.30), 5))
			sv.add_child(bar)
			_tool_bars[key] = bar
		if key == "fogueira":
			var pips := HBoxContainer.new()
			pips.alignment = BoxContainer.ALIGNMENT_CENTER
			pips.add_theme_constant_override("separation", 5)
			for i in 3:
				var pip := ColorRect.new()
				pip.color = Color(0.62, 0.56, 0.44)
				pip.custom_minimum_size = Vector2(12, 12)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pips.add_child(pip)
				_pip_rects.append(pip)
			sv.add_child(pips)
	# Descrição do item selecionado (o botão Equipar vive no
	# painel do personagem, ao lado do Nino — ver acima).
	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 12)
	right.add_child(detail_row)
	_desc_label = Label.new()
	_desc_label.text = "Toca num item para ver o que é."
	_desc_label.add_theme_font_size_override("font_size", 15)
	_desc_label.add_theme_color_override("font_color", COL_MUTED)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_row.add_child(_desc_label)
	# Rodapé: total + Fechar.
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_total_label = Label.new()
	_total_label.text = "Recolhido nesta sessão: 0 recursos"
	_total_label.add_theme_font_size_override("font_size", 17)
	_total_label.add_theme_color_override("font_color", COL_TEXT)
	_total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_total_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_total_label)
	var close_btn := Button.new()
	close_btn.text = "Fechar"
	close_btn.custom_minimum_size = Vector2(170, 50)
	close_btn.add_theme_font_size_override("font_size", 19)
	ThemedButtons.style_button(close_btn, "dark", "cancelar")
	close_btn.pressed.connect(close_inventory)
	footer.add_child(close_btn)
	right.add_child(footer)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	# Um só caminho: a ação do InputMap — o toque no botão
	# circular simula-a e o teclado dispara-a.
	if event.is_action_pressed("mochila"):
		toggle_inventory()
	elif event.is_action_pressed("cancelar") and _open:
		close_inventory()


func _process(delta: float) -> void:
	# Boneco da vista: roda devagar, respira e pisca. A rotação
	# automática pausa enquanto se arrasta a vista com o dedo.
	if _open:
		_vp_time += delta
		if _vp_world != null and not _vp_view_drag:
			_vp_world.rotation.y += delta * 0.25
		if _vp_body != null:
			_vp_body.scale = Vector3(1.0, 1.0 + sin(_vp_time * 2.2) * 0.02, 1.0)
		_vp_blink_timer -= delta
		if _vp_blink_timer <= 0.0:
			_vp_blink_t = 0.12
			_vp_blink_timer = randf_range(2.5, 4.5)
		var eye_scale := 0.15 if _vp_blink_t > 0.0 else 1.0
		if _vp_blink_t > 0.0:
			_vp_blink_t -= delta
		for e in _vp_eyes:
			(e as MeshInstance3D).scale.y = eye_scale
		if _dragging and _drag_preview != null:
			_drag_preview.position = _drag_pos - Vector2(36, 36)
		if _flash_timer > 0.0:
			_flash_timer -= delta
			if _flash_timer <= 0.0 and _flash_slot != "":
				_flash_slot = ""
				_update_drag_highlight()
		_refresh()
