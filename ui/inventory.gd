extends Node3D
## Mochila do Nino + Livro de Sobrevivência — Ilha de Aurora.
## Layout do guia aprovado pelo Marcelo (2026-12-12), aplicado do
## protótipo de laboratório: moldura de madeira com cantos
## dourados, placa "MOCHILA DO NINO", Fechar vermelho, Nino REAL
## em 3D sobre pedestal de pedra com os lugares Cabeça/Peito/
## Mão Esquerda/Mão Direita, abas Inventário (marrom) e Livro de
## Sobrevivência (verde), grades de ícones COM NOMES e detalhe
## fixo à direita (ícone grande, descrição, ingredientes
## tenho/preciso com ✓/✕ e botão de ação).
##
## Crafts BÁSICOS em qualquer lugar, pelo Livro: ferramentas,
## tocha, reparo e posicionar Fogueira/Cabana/Cama (fecha a
## Mochila, fantasma, recursos só ao Confirmar). A lista, os
## custos e os estados vêm de resources.gd
## (get_survival_book_entries/state) — nada duplicado aqui.
## Fogueira forte e o craft avancado da Mesa de Trabalho
## (selo MESA enquanto travada; destrava com mesa colocada
## e o Nino perto); Corda é placeholder "Em breve" e nunca
## cria nada. Muros (2026-12-19): 8 entradas de variante
## com seletor de peca no detalhe (Reto/Canto/Juncao T/
## Extremidade/Portao); o kind composto
## muro_<variante>_<peca> e o custo vem do placement.
## "Cabana" é só o rótulo de ecrã do id interno "abrigo".
##
## SLOTS DO INVENTÁRIO (regra do Marcelo, 2026-12-13): começam
## VAZIOS (sem ícone, nome nem contagem) e só ficam ocupados
## depois de o item ser obtido/criado; ao voltar a zero, o slot
## esvazia outra vez. Ferramenta equipada sai do slot (está na
## mão). ORGANIZÁVEL (2026-12-19): arrastar um item para outro
## espaço troca os dois de lugar (inclusive espaço vazio); os
## botões Mover ◀ ▶ fazem o mesmo sem arrastar e "Repor ordem"
## volta à ordem inicial. A ordem guarda-se na preferência
## (ilha_settings.cfg, secção mochila) e no save do jogo
## (game/inventory_order); save antigo sem a chave carrega na
## ordem inicial, sem perder nada.
## EQUIPAR: toque curto seleciona; arrastar da grade até à mão
## equipa (verde se cabe, vermelho se não).
## REGRA 2026-12-13: TODO item equipado tem DESEQUIPAR e volta
## ao inventário — ferramenta E tocha — por três vias: botão do
## detalhe, arrastar do lugar equipado de volta à grade e tocar
## no lugar ocupado (Cabeça/Peito/Mãos; vazio não faz nada).
## A tocha equipada vai para a mão esquerda com ferramenta na
## direita; desequipada fica no slot e não aquece nem ilumina.
## Botão redondo "Mochila" (I) abre no Inventário/última aba;
## a tecla C abre direto no Livro. Não abre a posicionar nem a
## dormir; o jogador não se mexe com a Mochila aberta.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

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
	"tocha": "Tocha", "fogueira": "Fogueira",
	"cama": "Cama de folhas",
	"escudo_viking": "Escudo Viking",
	"armadura_viking": "Armadura Viking",
}
const ITEM_DESCS := {
	"madeira": "Troncos da floresta, para construir e acender fogo.",
	"folhas": "Dos arbustos e palmeiras, para a cama e para a tocha.",
	"pedra": "Pedras da praia, para a fogueira e ferramentas.",
	"sucata": "Metal dos destroços do cruzeiro, resto do naufrágio.",
	"minerio": "Cristais roxos da rocha dura, para reparar ferramentas.",
	"machado": "Derruba palmeiras e coqueiros em 3 golpes.",
	"picareta": "Parte pedra e rocha dura (5 golpes). Sem ela, a rocha não cede.",
	"facao": "Corta folhas com um golpe lateral. De 2 em 2, +1 folha.",
	"pa": "Escava os montes de areia da praia sul.",
	"tocha": "Luz que acompanha o Nino à noite e aquece.",
	"fogueira": "Fogueiras colocadas na ilha. Aquecem à noite.",
	"cama": "Cama de folhas para posicionar. Dormir passa a noite.",
	"escudo_viking": "Recompensa do viking. Na mão esquerda, corta o vento frio.",
	"armadura_viking": "Recompensa do viking. No peito, protege do frio e da chuva.",
}
const INV_ORDER: Array = ["madeira", "folhas", "pedra", "sucata", "minerio",
	"machado", "picareta", "facao", "pa", "tocha", "fogueira", "cama",
	"escudo_viking", "armadura_viking"]
const TOOL_IDS: Array = ["machado", "picareta", "facao", "pa"]
const FILTER_RECURSOS: Array = ["madeira", "folhas", "pedra", "sucata",
	"minerio", "fogueira", "cama"]
const FILTER_FERRAMENTAS: Array = ["machado", "picareta", "facao", "pa", "tocha",
	"escudo_viking", "armadura_viking"]
const EQUIPABLE_IDS: Array = ["machado", "picareta", "facao", "pa", "tocha",
	"escudo_viking", "armadura_viking"]
const EQUIP_SLOTS: Array = ["cabeca", "peito", "mao_esquerda", "mao_direita"]

var _resources: Node = null
var _placement: Node = null
var _missions: Node = null
var _tools: Node = null
var _viking: Node = null
var _nino_ref: Node3D = null
var _open := false
var _aba := "inventario"
var _filter := "tudo"
var _selected_key := "madeira"
var _sel_craft := "machado"
var _peca_muro := "reto"
var _last_sig := ""
var _feedback := ""

var _root: Control = null
var _frame: Control = null
var _left_panel: PanelContainer = null
var _right_panel: PanelContainer = null
var _inv_btn: BotaoCircular = null
var _tab_btns := {}
var _paginas := {}
var _grid: GridContainer = null
var _craft_grid: GridContainer = null
var _slot_panels := {}
var _slot_contents := {}
var _qty_labels := {}
var _tool_bars := {}
var _craft_btns := {}
var _craft_ids: Array = []
var _total_label: Label = null
var _feedback_label: Label = null

var _det_icon_box: Control = null
var _det_title: Label = null
var _det_desc: Label = null
var _desc_label: Label = null
var _det_ing: VBoxContainer = null
var _det_note: Label = null
var _det_action: Button = null
var _equip_btn: Button = null
var _peca_row: VBoxContainer = null
var _peca_btns := {}

var _equip_slot_panels := {}
var _equip_labels := {}
var _slot_icons := {}
var _equip_icon_key := ""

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
var _vp_copies := {}

var _press_key := ""
var _press_from := ""
var _press_slot := ""
var _press_pos := Vector2.ZERO
var _dragging := false
var _drag_key := ""
var _drag_from := ""
var _drag_pos := Vector2.ZERO
var _drag_preview: Control = null
var _drag_hover_slot := ""
var _drag_hover_key := ""
# Ordem atual dos espaços da grelha (permutação de INV_ORDER).
var _ordem: Array = INV_ORDER.duplicate()
var _ordem_cfg_path := "user://ilha_settings.cfg"
var _mover_row: HBoxContainer = null
var _mover_esq: Button = null
var _mover_dir: Button = null
var _flash_slot := ""
var _flash_timer := 0.0


func setup(canvas: CanvasLayer, resources_node: Node, placement_node: Node,
		missions_node: Node, tools_node: Node = null,
		nino: Node3D = null) -> void:
	_resources = resources_node
	_placement = placement_node
	_missions = missions_node
	_tools = tools_node
	_nino_ref = nino
	_carregar_ordem_preferencia()
	_build_ui(canvas)
	_aplicar_ordem_grade()


func set_tools(t: Node) -> void:
	_tools = t
	_last_sig = ""


func set_missao_viking(v: Node) -> void:
	_viking = v
	_last_sig = ""
	_vp_sync_key = ""


func apply_safe_area(m: Vector4) -> void:
	IlhaGohud.shift_edge(_inv_btn, "top_right", m)


func is_open() -> bool:
	return _open


func toggle_inventory() -> bool:
	if _open:
		close_inventory()
		return true
	return open_inventory()


func open_inventory(tab: String = "") -> bool:
	if tab == "inventario" or tab == "livro":
		_aba = tab
	if _open:
		_apply_tab()
		_refresh(true)
		return true
	if _placement != null and _placement.has_method("is_placing") \
			and _placement.is_placing():
		if _resources != null:
			_resources.show_toast("Fecha o posicionamento primeiro")
		return false
	if _missions != null and _missions.has_method("is_sleeping") \
			and _missions.is_sleeping():
		return false
	_open = true
	if _resources != null and _resources.has_method("set_inventory_open"):
		_resources.set_inventory_open(true)
	if _missions != null and _missions.has_method("set_inventory_open"):
		_missions.set_inventory_open(true)
	_apply_tab()
	_refresh(true)
	_root.visible = true
	if _frame != null:
		IlhaGohud.panel_open_tween(_frame)
	return true


func abrir_mochila(tab: String = "inventario") -> bool:
	return open_inventory(tab)


func close_inventory(immediate: bool = false) -> void:
	if not _open:
		return
	_open = false
	_cancel_drag()
	_last_sig = ""
	if immediate:
		_kill_frame_tween()
		if _frame != null:
			_frame.scale = Vector2.ONE
			_frame.modulate = Color(1, 1, 1, 1)
		_root.visible = false
	elif _frame != null:
		IlhaGohud.panel_close_tween(_frame, _root)
	else:
		_root.visible = false
	if _resources != null and _resources.has_method("set_inventory_open"):
		_resources.set_inventory_open(false)
	if _missions != null and _missions.has_method("set_inventory_open"):
		_missions.set_inventory_open(false)


func fechar_mochila() -> void:
	close_inventory()


func _kill_frame_tween() -> void:
	if _frame != null and _frame.has_meta("ilha_panel_tween"):
		var tw: Tween = _frame.get_meta("ilha_panel_tween") as Tween
		if tw != null and tw.is_valid():
			tw.kill()


func mostrar_aba(aba: String) -> void:
	if aba != "inventario" and aba != "livro":
		return
	_aba = aba
	_apply_tab()
	_refresh()


func get_aba() -> String:
	return _aba


func _apply_tab() -> void:
	for k in _paginas:
		(_paginas[k] as Control).visible = k == _aba
	for k in _tab_btns:
		(_tab_btns[k] as Button).modulate = \
			Color.WHITE if k == _aba else Color(0.82, 0.78, 0.72, 0.85)


func selecionar_item(key: String) -> void:
	if key in INV_ORDER:
		_selected_key = key
		_refresh()


func selecionar_craft(craft_id: String) -> void:
	_sel_craft = craft_id
	_refresh()


const PECAS_MURO := [["reto", "Reto"], ["canto", "Canto"],
	["juncao_t", "Junção T"], ["extremidade", "Extremidade"],
	["portao", "Portão"]]


func selecionar_peca_muro(peca: String) -> void:
	for par in PECAS_MURO:
		if String(par[0]) == peca:
			_peca_muro = peca
			_refresh(true)
			return


func _entry_efetiva(entry: Dictionary) -> Dictionary:
	# Entrada de muro (variante) + peca escolhida no
	# seletor = construcao real do placement: kind
	# composto, custo/icone/nome da peca. O resto passa
	# intacto.
	if String(entry.get("kind", "")) != "muro":
		return entry
	var variante := String(entry.get("variante", ""))
	var rotulo := _peca_muro
	for par in PECAS_MURO:
		if String(par[0]) == _peca_muro:
			rotulo = String(par[1])
	var efetiva := entry.duplicate()
	var id := "muro_" + variante + "_" + _peca_muro
	efetiva["id"] = id
	efetiva["kind"] = "build"
	efetiva["icon"] = id
	efetiva["name"] = String(entry.get("name", id)) \
		+ " — " + rotulo
	if _placement != null:
		efetiva["cost"] = _placement.get_cost(id)
	return efetiva


func estado() -> Dictionary:
	var entry := _entry_efetiva(_selected_craft_entry())
	var st: Dictionary = {}
	if not entry.is_empty() and _resources != null:
		st = _resources.get_survival_book_state(entry)
	var ocupados: Array = []
	for k in INV_ORDER:
		if _slot_occupied(k):
			ocupados.append(k)
	return {"aba": _aba, "sel_item": _selected_key, "sel_craft": _sel_craft,
		"peca_muro": _peca_muro,
		"ordem": _ordem.duplicate(),
		"slots_ocupados": ocupados,
		"sel_ocupado": _slot_occupied(_selected_key),
		"craft_estado": String(st.get("estado", "")),
		"craft_ativo": _det_action != null and not _det_action.disabled
			and _aba == "livro",
		"aberta": _open}


func set_filter(tab: String) -> void:
	if tab != "tudo" and tab != "recursos" and tab != "ferramentas":
		return
	_filter = tab
	_aba = "inventario"
	_apply_tab()
	_apply_filter()
	if _selected_key != "" and not _is_key_visible(_selected_key):
		_selected_key = "madeira"
	_refresh(true)


func get_filter() -> String:
	return _filter


## --- Organização da grelha (2026-12-19) ---

func ordem_inventario() -> Array:
	return _ordem.duplicate()


## Sanitiza qualquer entrada (save antigo/corrompido/futuro):
## só itens conhecidos, sem duplicados, em falta no fim na
## ordem inicial. Nunca perde um item.
func _ordem_sanitizada(entrada: Variant) -> Array:
	var out: Array = []
	if entrada is Array:
		for k in entrada:
			var key := String(k)
			if key in INV_ORDER and key not in out:
				out.append(key)
	for k in INV_ORDER:
		if k not in out:
			out.append(k)
	return out


func definir_ordem_inventario(entrada: Variant,
		persistir: bool = true) -> bool:
	var nova := _ordem_sanitizada(entrada)
	var mudou := nova != _ordem
	_ordem = nova
	_aplicar_ordem_grade()
	if persistir:
		_guardar_ordem_preferencia()
	_refresh(true)
	return mudou


func repor_ordem_padrao() -> bool:
	var mudou := definir_ordem_inventario(INV_ORDER.duplicate())
	_set_feedback("Ordem inicial reposta.")
	_refresh(true)
	return mudou


## Troca dois espaços de lugar (o gesto de arrastar e os
## botões Mover passam os dois por aqui).
func trocar_slots(a: String, b: String) -> bool:
	if a == b or a not in INV_ORDER or b not in INV_ORDER:
		return false
	var ia := _ordem.find(a)
	var ib := _ordem.find(b)
	if ia < 0 or ib < 0:
		return false
	_ordem[ia] = b
	_ordem[ib] = a
	_selected_key = a
	_aplicar_ordem_grade()
	_guardar_ordem_preferencia()
	if _slot_occupied(b):
		_set_feedback("%s ↔ %s — lugares trocados." % [
			String(ITEM_NAMES.get(a, a)),
			String(ITEM_NAMES.get(b, b))])
	else:
		_set_feedback("%s movido para o novo lugar." % String(
			ITEM_NAMES.get(a, a)))
	_refresh(true)
	return true


## Alternativa sem arrastar: move o item selecionado um espaço
## visível para a esquerda/direita (respeita o filtro ativo).
func _vizinho_visivel(key: String, direcao: int) -> String:
	var i := _ordem.find(key)
	if i < 0:
		return ""
	var j := i + direcao
	while j >= 0 and j < _ordem.size():
		if _is_key_visible(String(_ordem[j])):
			return String(_ordem[j])
		j += direcao
	return ""


func mover_selecionado(direcao: int) -> bool:
	if _selected_key == "" or not _slot_occupied(_selected_key):
		return false
	var vizinho := _vizinho_visivel(_selected_key, direcao)
	if vizinho == "":
		return false
	return trocar_slots(_selected_key, vizinho)


func _aplicar_ordem_grade() -> void:
	if _grid == null:
		return
	for i in _ordem.size():
		var panel: Control = _slot_panels.get(String(_ordem[i]))
		if panel != null and panel.get_parent() == _grid:
			_grid.move_child(panel, i)


func _carregar_ordem_preferencia() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_ordem_cfg_path) == OK:
		_ordem = _ordem_sanitizada(
			cfg.get_value("mochila", "ordem", INV_ORDER))


func _guardar_ordem_preferencia() -> void:
	# Carrega primeiro para não apagar as preferências do HUD
	# que vivem no mesmo ficheiro (ilha_settings.cfg).
	var cfg := ConfigFile.new()
	cfg.load(_ordem_cfg_path)
	cfg.set_value("mochila", "ordem", _ordem.duplicate())
	cfg.save(_ordem_cfg_path)


## Save do jogo: a ordem viaja com o progresso. Save antigo
## sem a chave ({} ou sem "ordem") carrega na ordem inicial.
func get_save_data() -> Dictionary:
	return {"ordem": _ordem.duplicate()}


func apply_save_data(d: Dictionary) -> void:
	definir_ordem_inventario(d.get("ordem", INV_ORDER))


func get_visible_item_count() -> int:
	var n := 0
	for k in _slot_panels:
		if (_slot_panels[k] as Control).visible:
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
		(_slot_panels[k] as Control).visible = _is_key_visible(k)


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
		return _placement.get_placed_count("fogueira") \
			if _placement != null else 0
	if key == "cama":
		return 1 if _resources.bed_built() else 0
	if key in ["escudo_viking", "armadura_viking"]:
		return 1 if (_viking != null and _viking.possui_item(key)) else 0
	return 0


func _equipped_key() -> String:
	return String(_tools.get_equipped()) if _tools != null else ""


## Slot ocupado = item obtido/criado e presente no inventário.
## Ferramenta equipada está na mão, não no slot: o slot fica
## vazio até desequipar devolver a ferramenta ao inventário.
func _slot_occupied(key: String) -> bool:
	if _qty_of(key) <= 0:
		return false
	if key in TOOL_IDS and _equipped_key() == key:
		return false
	if key == "tocha" and _torch_equipped():
		return false
	if key in ["escudo_viking", "armadura_viking"] \
			and item_equipado(key):
		return false
	return true


func slot_ocupado(key: String) -> bool:
	return _slot_occupied(key)


func _torch_equipped() -> bool:
	return _resources != null and _resources.has_method(
		"is_torch_equipped") and bool(_resources.is_torch_equipped())


## Registo genérico de equipados (futuro: Cabeça/Peito entram
## aqui e herdam desequipar sem código novo na UI).
func item_equipado(key: String) -> bool:
	if key in TOOL_IDS:
		return _equipped_key() == key
	if key == "tocha":
		return _torch_equipped()
	if key in ["escudo_viking", "armadura_viking"]:
		return _viking != null and _viking.item_equipado(key)
	return false


func equipados() -> Dictionary:
	var out := {}
	for slot in EQUIP_SLOTS:
		out[slot] = _slot_item_for(slot)
	return out


## Desequipa QUALQUER item equipado e devolve-o ao slot do
## inventário (fica visível/ocupado outra vez). Não equipado:
## sem ação.
func desequipar_item(key: String) -> bool:
	if not item_equipado(key):
		return false
	if key in TOOL_IDS:
		_tools.unequip()
	elif key == "tocha":
		_resources.set_torch_equipped(false)
	elif key in ["escudo_viking", "armadura_viking"]:
		_viking.desequipar_item(key)
	_selected_key = key
	_set_feedback("%s desequipada — voltou ao inventário" % String(
		ITEM_NAMES.get(key, key)))
	_refresh(true)
	return true


func desequipar_slot(slot: String) -> bool:
	var key := _slot_item_for(slot)
	if key == "":
		return false
	return desequipar_item(key)


func equipar_item(key: String) -> bool:
	if key in TOOL_IDS:
		if _tools == null or not _tools.has_tool(key):
			return false
		_tools.equip(key)
	elif key == "tocha":
		if _resources == null or not _resources.has_torch():
			return false
		_resources.set_torch_equipped(true)
	elif key in ["escudo_viking", "armadura_viking"]:
		if _viking == null or not _viking.equipar_item(key):
			return false
	else:
		return false
	_selected_key = key
	_set_feedback("%s equipada!" % String(ITEM_NAMES.get(key, key)))
	_refresh(true)
	return true


## Compatibilidade: desequipa o que estiver na mão direita
## (ferramenta primeiro; senão a tocha).
func desequipar() -> bool:
	var eq := _equipped_key()
	if eq != "":
		return desequipar_item(eq)
	return desequipar_item("tocha")


func _craft_entries() -> Array:
	if _resources == null or not _resources.has_method(
			"get_survival_book_entries"):
		return []
	return _resources.get_survival_book_entries()


func _selected_craft_entry() -> Dictionary:
	for entry in _craft_entries():
		if String(entry.get("id", "")) == _sel_craft:
			return entry
	return {}


func _state_signature() -> String:
	var parts: Array = [_aba, _filter, _selected_key, _sel_craft, _peca_muro, _feedback,
		",".join(PackedStringArray(_ordem))]
	if _resources != null:
		var inv: Dictionary = _resources.get_inventory()
		for k in ["madeira", "folhas", "pedra", "sucata", "minerio"]:
			parts.append(str(int(inv.get(k, 0))))
		parts.append("tocha" if _resources.has_torch() else "-")
		parts.append("tocha_eq" if _torch_equipped() else "-")
		parts.append(str(_resources.get_fire_level()))
		parts.append("cama" if _resources.bed_built() else "-")
		parts.append(str(_resources.get_total_collected()))
	if _viking != null:
		for k in ["escudo_viking", "armadura_viking"]:
			parts.append(k if _viking.possui_item(k) else "-")
			parts.append(k + "_eq" if _viking.item_equipado(k) else "-")
	if _tools != null:
		parts.append(String(_tools.get_equipped()))
		for tid in TOOL_IDS:
			parts.append(str(int(_tools.get_durability(tid))) \
				if _tools.has_tool(tid) else "-")
	if _placement != null:
		for kind in ["fogueira", "abrigo", "tenda", "caverna",
				"mesa", "arvore", "poco",
				"casa_telhado_ceramica", "casa_telhado_ardosia",
				"casa_telhado_palha", "casa_telhado_tabuas",
				"casa_telhado_verde", "casa_telhado_mansarda",
				"casa_telhado_piramide_palha",
				"casa_telhado_concavo", "bloco_grama",
				"bloco_grama_premium", "bloco_grama_classico",
				"bloco_grama_seco", "bloco_grama_florido",
				"bloco_grama_musgo", "bloco_grama_sombra",
				"bloco_grama_outono", "bloco_grama_areia",
				"bloco_areia_praia", "bloco_areia_classica",
				"bloco_areia_molhada", "bloco_areia_duna",
				"bloco_areia_grossa", "bloco_areia_conchas",
				"bloco_areia_submersa", "bloco_areia_margem",
				"bloco_pedra_rustica", "bloco_pedra_classica",
				"bloco_pedra_aparelhada", "bloco_pedra_musgo",
				"bloco_pedra_rachada", "bloco_pedra_seixos",
				"bloco_pedra_ardosia", "bloco_pedra_arenito",
				"bloco_agua_turquesa", "bloco_agua_classica",
				"bloco_agua_profunda", "bloco_agua_rasa",
				"bloco_agua_correnteza", "bloco_agua_espuma",
				"bloco_agua_lume", "bloco_agua_queda",
				"arvore_carvalho", "arvore_pinheiro",
				"arvore_palmeira", "arvore_ipe",
				"arvore_frutifera", "arvore_outono",
				"arvore_mangue", "arvore_muda",
				"cama"]:
			parts.append(str(_placement.get_placed_count(kind)))
		if _placement.has_method("get_placed_muros_count"):
			parts.append(str(_placement.get_placed_muros_count()))
	return "|".join(parts)


func tentar_craft() -> bool:
	var entry := _entry_efetiva(_selected_craft_entry())
	if entry.is_empty() or _resources == null:
		return false
	var st: Dictionary = _resources.get_survival_book_state(entry)
	if String(st.get("estado", "")) != "ok":
		_set_feedback(String(st.get("nota", "")))
		_refresh(true)
		return false
	var kind := String(entry.get("kind", ""))
	var id := String(entry.get("id", ""))
	var ok := false
	match kind:
		"tool":
			ok = _tools != null and _tools.craft_tool(id)
		"recipe":
			ok = _resources.try_craft(id)
		"mesa":
			# Fogueira forte (craft avancado): resources.gd
			# valida mesa perto + fogueira colocada + custo.
			ok = _resources.try_craft("fogueira")
		"repair":
			ok = _tools != null and _tools.repair(String(entry.get("tool", "")))
			if ok:
				_sel_craft = String(entry.get("tool", id))
		"build":
			close_inventory(true)
			ok = _placement != null and _placement.start_build(id)
			if not ok:
				open_inventory("livro")
				_set_feedback("Não deu para posicionar agora.")
				_refresh(true)
			return ok
	if ok:
		_set_feedback("%s criado!" % String(entry.get("name", id)))
	_refresh(true)
	return ok


func equipar_selecionado() -> bool:
	if _selected_key not in EQUIPABLE_IDS:
		return false
	if item_equipado(_selected_key):
		return desequipar_item(_selected_key)
	if _qty_of(_selected_key) <= 0:
		_set_feedback("Ainda não tens %s — cria-o no livro." % String(
			ITEM_NAMES[_selected_key]))
		_refresh(true)
		return false
	return equipar_item(_selected_key)


func _acao_detalhe() -> void:
	if _aba == "livro":
		tentar_craft()
	else:
		equipar_selecionado()


func _set_feedback(texto: String) -> void:
	_feedback = texto
	if _feedback_label != null:
		_feedback_label.text = texto


func _select_slot(key: String) -> void:
	selecionar_item(key)


func _on_equip_pressed() -> void:
	equipar_selecionado()


func _icone(key: String, lado: int) -> Control:
	var nome := key.trim_prefix("reparar_")
	if nome == "abrigo":
		nome = "cabana"
	elif nome == "fogueira_forte":
		nome = "fogueira"
	var c := Control.new()
	c.custom_minimum_size = Vector2(lado, lado)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := ThemedButtons._textura_para(nome)
	if tex == null:
		# Sem textura: desenho por codigo da mesma familia
		# (blocos de grama e poco nao tem PNG; antes ficava vazio).
		ThemedButtons._draw_icon(c, nome, Vector2.ZERO, float(lado))
		return c
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(tr)
	return c


func _make_icon(kind: String) -> Control:
	return _icone(kind, 60)


func _label(texto: String, tamanho: int, cor: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _celula(key: String, nome: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(118, 104)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var ic := CenterContainer.new()
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_child(_icone(key, 56))
	col.add_child(ic)
	var lab := _label(nome, 15)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(lab)
	return b


func _estilo_celula(b: Button, selecionado: bool, apagado: bool) -> void:
	var tipo := "SlotMochilaSel" if selecionado else (
		"SlotMochilaDim" if apagado else "SlotMochila")
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state,
			IlhaGohud.estilo_box(tipo, "panel"))
	b.modulate = Color(1, 1, 1, 0.72) if apagado and not selecionado \
		else Color.WHITE


func _selo(b: Button, texto: String, cor: Color) -> void:
	var fundo := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = cor
	st.set_corner_radius_all(8)
	st.content_margin_left = 7
	st.content_margin_right = 7
	st.content_margin_top = 1
	st.content_margin_bottom = 2
	fundo.add_theme_stylebox_override("panel", st)
	fundo.position = Vector2(118 - 52, -8)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(_label(texto, 13, Color(1, 0.97, 0.88)))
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


func _refresh(force: bool = false) -> void:
	if _root == null or _resources == null:
		return
	var sig := _state_signature()
	if not force and sig == _last_sig:
		_sync_viewport()
		return
	_last_sig = sig
	_refresh_inventory()
	_refresh_crafts()
	_refresh_equipment()
	_refresh_detalhe()
	_sync_viewport()
	if _total_label != null:
		_total_label.text = "Recolhido nesta sessão: %d recursos" % \
			_resources.get_total_collected()
	if _feedback_label != null:
		_feedback_label.text = _feedback


func _refresh_inventory() -> void:
	for key in _slot_panels:
		var ocupado := _slot_occupied(key)
		# Slot vazio: sem ícone, sem nome, sem contagem — só a
		# célula em branco no lugar estável da grelha.
		if _slot_contents.has(key):
			(_slot_contents[key] as Control).visible = ocupado
		(_qty_labels[key] as Label).visible = ocupado
		(_qty_labels[key] as Label).text = "×%d" % _qty_of(key)
		_estilo_celula(_slot_panels[key], key == _selected_key,
			not ocupado)
		if _tool_bars.has(key):
			(_tool_bars[key] as ProgressBar).visible = ocupado
			(_tool_bars[key] as ProgressBar).value = \
				float(_tools.get_durability(key)) \
				if (_tools != null and _tools.has_tool(key)) else 0.0


func _refresh_crafts() -> void:
	if _craft_grid == null:
		return
	var entries := _craft_entries()
	# A assinatura inclui o selo: a Fogueira forte perde o
	# selo MESA ao destravar (mesa perto) e a celula refaz-se.
	var ids: Array = []
	var ids_puros: Array = []
	for entry in entries:
		ids.append(String(entry.get("id", "")) + "|"
				+ String(entry.get("selo", "")))
		ids_puros.append(String(entry.get("id", "")))
	if _sel_craft not in ids_puros and not ids_puros.is_empty():
		_sel_craft = String(ids_puros[0])
	if ids != _craft_ids:
		_craft_ids = ids
		for c in _craft_grid.get_children():
			c.queue_free()
		_craft_btns.clear()
		for entry in entries:
			var id := String(entry.get("id", ""))
			var b := _celula(String(entry.get("icon", id)),
				String(entry.get("name", id)))
			if entry.has("selo"):
				_selo(b, String(entry["selo"]), COL_WOOD)
			elif String(entry.get("kind", "")) == "breve":
				_selo(b, "Em breve", COL_LEAF)
			b.pressed.connect(selecionar_craft.bind(id))
			_craft_grid.add_child(b)
			_craft_btns[id] = b
	for entry in entries:
		var id := String(entry.get("id", ""))
		if _craft_btns.has(id):
			var st: Dictionary = _resources.get_survival_book_state(
				_entry_efetiva(entry))
			_estilo_celula(_craft_btns[id], id == _sel_craft,
				String(st.get("estado", "")) != "ok")


func _refresh_equipment() -> void:
	var eq := String(_tools.get_equipped()) if _tools != null else ""
	var has_torch: bool = _torch_equipped()
	var escudo_eq := item_equipado("escudo_viking")
	var armadura_eq := item_equipado("armadura_viking")
	var key := eq + "|" + ("1" if has_torch else "0") \
		+ ("|esc" if escudo_eq else "") \
		+ ("|arm" if armadura_eq else "")
	if key != _equip_icon_key:
		_equip_icon_key = key
		_preencher_slot("mao_direita",
			eq if eq != "" else ("tocha" if has_torch else ""), false)
		_preencher_slot("mao_esquerda",
			"escudo_viking" if escudo_eq else (
			"tocha" if (eq != "" and has_torch) else "escudo"),
			not escudo_eq and not (eq != "" and has_torch))
		_preencher_slot("peito",
			"armadura_viking" if armadura_eq else "camisa",
			not armadura_eq)
	if _equip_labels.has("mao_direita"):
		(_equip_labels["mao_direita"] as Label).text = \
			String(_tools.get_tool_name(eq)) if eq != "" else (
			"Tocha" if has_torch else "Vazio")
	if _equip_labels.has("mao_esquerda"):
		(_equip_labels["mao_esquerda"] as Label).text = \
			"Escudo Viking" if escudo_eq else (
			"Tocha" if (eq != "" and has_torch) else "Vazio")
	if _equip_labels.has("cabeca"):
		(_equip_labels["cabeca"] as Label).text = "Vazio"
	if _equip_labels.has("peito"):
		(_equip_labels["peito"] as Label).text = \
			"Armadura Viking" if armadura_eq else "Vazio"


func _preencher_slot(key: String, icone: String, apagado: bool) -> void:
	var centro: CenterContainer = _slot_icons.get(key)
	if centro == null:
		return
	for c in centro.get_children():
		c.queue_free()
	if icone != "":
		var ic := _icone(icone, 52)
		if apagado:
			ic.modulate = Color(1, 1, 1, 0.45)
		centro.add_child(ic)


func _linha_ingrediente(key: String, have: int, need: int) -> HBoxContainer:
	var ok := have >= need
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icone(key, 48))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_label("%s: %d / %d" % [
		String(ITEM_NAMES.get(key, key)), have, need], 18))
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
	if _mover_row != null:
		var pode_mover: bool = _aba == "inventario" \
			and _slot_occupied(_selected_key)
		_mover_row.visible = _aba == "inventario"
		_mover_esq.disabled = not pode_mover \
			or _vizinho_visivel(_selected_key, -1) == ""
		_mover_dir.disabled = not pode_mover \
			or _vizinho_visivel(_selected_key, 1) == ""
	for c in _det_icon_box.get_children():
		c.queue_free()
	for c in _det_ing.get_children():
		c.queue_free()
	if _peca_row != null:
		_peca_row.visible = _aba == "livro" and String(
			_selected_craft_entry().get("kind", "")) == "muro"
		for peca in _peca_btns:
			_estilo_peca_btn(_peca_btns[peca],
				String(peca) == _peca_muro)
	if _aba == "livro":
		var sel := _entry_efetiva(_selected_craft_entry())
		if sel.is_empty():
			return
		_det_icon_box.add_child(_icone(String(sel.get("icon", _sel_craft)), 96))
		_det_title.text = String(sel.get("name", _sel_craft)).to_upper()
		_det_desc.text = String(sel.get("desc", ""))
		var cost: Dictionary = _resources.get_craft_cost(sel)
		if cost.is_empty():
			_det_ing.add_child(_label("Sem receita ainda.", 15, COL_MUTED))
		for k in cost:
			_det_ing.add_child(_linha_ingrediente(
				String(k), _qty_of(String(k)), int(cost[k])))
		var st: Dictionary = _resources.get_survival_book_state(sel)
		_det_note.text = String(st.get("nota", ""))
		_det_note.add_theme_color_override("font_color",
			COL_OK if String(st.get("estado", "")) == "ok" else COL_BAD)
		_det_action.disabled = String(st.get("estado", "")) != "ok"
		var verbo := "CRIAR"
		if String(sel.get("kind", "")) == "build":
			verbo = "POSICIONAR"
		elif String(sel.get("kind", "")) == "repair":
			verbo = "REPARAR"
		elif String(sel.get("kind", "")) == "breve":
			verbo = "EM BREVE"
		ThemedButtons.set_text(_det_action, verbo)
	elif _qty_of(_selected_key) <= 0:
		# Slot vazio: nada para inspecionar nem equipar.
		_det_title.text = "VAZIO"
		_det_desc.text = "Este espaço fica vazio até obteres ou " \
			+ "criares algo para ele."
		_det_note.text = ""
		_det_note.add_theme_color_override("font_color", COL_MUTED)
		_det_action.disabled = true
		ThemedButtons.set_text(_det_action, "VAZIO")
	else:
		_det_icon_box.add_child(_icone(_selected_key, 96))
		_det_title.text = String(
			ITEM_NAMES.get(_selected_key, _selected_key)).to_upper()
		_det_desc.text = String(ITEM_DESCS.get(_selected_key, ""))
		_det_ing.add_child(_linha_ingrediente(
			_selected_key, _qty_of(_selected_key), 1))
		var eq := String(_tools.get_equipped()) if _tools != null else ""
		var equipavel: bool = _selected_key in EQUIPABLE_IDS \
			and _qty_of(_selected_key) > 0
		if eq == _selected_key:
			_det_note.text = "Na mão direita · durabilidade %d · " \
				% int(_tools.get_durability(_selected_key)) \
				+ "DESEQUIPAR devolve ao inventário."
		elif _selected_key in TOOL_IDS and equipavel:
			_det_note.text = "Durabilidade %d · arrasta para a mão ou equipa." % \
				int(_tools.get_durability(_selected_key))
		elif _selected_key == "fogueira":
			_det_note.text = "Colocadas: %d · Fogueira forte Nv %d" % [
				_qty_of("fogueira"), _resources.get_fire_level()]
		elif _selected_key == "tocha" and _torch_equipped():
			_det_note.text = "Na mão %s · DESEQUIPAR devolve ao inventário." % (
				"esquerda" if eq != "" else "direita")
		elif _selected_key == "tocha" and _resources.has_torch():
			_det_note.text = "Guardada no inventário · EQUIPAR põe na mão."
		elif _selected_key in ["escudo_viking", "armadura_viking"]:
			_det_note.text = ("Equipado · DESEQUIPAR devolve ao inventário."
				if item_equipado(_selected_key) else
				"No inventário · EQUIPAR veste no Nino.")
		else:
			_det_note.text = "Tens %d." % _qty_of(_selected_key)
		_det_note.add_theme_color_override("font_color", COL_MUTED)
		_det_action.disabled = not equipavel
		ThemedButtons.set_text(_det_action,
			"DESEQUIPAR" if item_equipado(_selected_key) else "EQUIPAR")


func _build_viewport(parent: Control) -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	parent.add_child(_vp_container)
	_vp_container.gui_input.connect(_on_viewport_input)
	var vp := SubViewport.new()
	vp.size = Vector2i(336, 438)
	vp.own_world_3d = true
	vp.transparent_bg = true
	_vp_container.add_child(vp)
	_vp_world = Node3D.new()
	_vp_world.name = "MundoVista"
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
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.15
	sun.shadow_enabled = false
	_vp_world.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(2.3, 2.8, 7.0)
	cam.fov = 30.0
	cam.current = true
	_vp_world.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	_laje(Vector3(1.8, 0.20, 1.35), Vector3(0, 0.10, 0),
		Color(0.52, 0.54, 0.56))
	_laje(Vector3(1.5, 0.16, 1.1), Vector3(0, 0.28, 0),
		Color(0.60, 0.62, 0.63))
	for musgo in [Vector3(-0.62, 0.37, 0.42), Vector3(0.55, 0.37, -0.35),
			Vector3(0.72, 0.21, 0.55)]:
		_laje(Vector3(0.42, 0.05, 0.34), musgo, Color(0.38, 0.58, 0.30))
	_vp_nino = load("res://scenes/nino.tscn").instantiate() as Node3D
	_vp_nino.name = "NinoVista"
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
	_vp_body = _vp_nino.get_node_or_null("CorpoGrupo") as Node3D
	_vp_arm_l = _vp_nino.get_node_or_null("BracoEsquerdo") as Node3D
	_vp_arm_r = _vp_nino.get_node_or_null("BracoDireito") as Node3D
	var head: Node3D = _vp_nino.get_node_or_null("CabecaGrupo") as Node3D
	if head != null:
		for eye_name in ["OlhoEsquerdo", "OlhoDireito"]:
			var e: MeshInstance3D = head.get_node_or_null(eye_name) as MeshInstance3D
			if e != null:
				_vp_eyes.append(e)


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
	# Pose de pé com o pivô no quadril corrigido (2026-12-12):
	# CorpoGrupo em y=0,52, cabeça y=1,16, braços nos ombros e
	# pivôs das pernas no quadril — repôr y=0 derrubava o tronco.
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


func _vp_main_node(path: String) -> Node3D:
	if _nino_ref == null:
		return null
	return _nino_ref.get_node_or_null(path) as Node3D


func _sync_viewport() -> void:
	if _vp_nino == null:
		return
	var eq := ""
	var has_torch := false
	if _tools != null:
		eq = String(_tools.get_equipped())
	has_torch = _torch_equipped()
	var key := eq + "|" + ("1" if has_torch else "0") \
		+ ("|esc" if item_equipado("escudo_viking") else "") \
		+ ("|arm" if item_equipado("armadura_viking") else "")
	if key == _vp_sync_key:
		return
	_vp_sync_key = key
	for k in _vp_copies:
		var old: Node = _vp_copies[k]
		if old != null and is_instance_valid(old):
			old.queue_free()
	_vp_copies.clear()
	if eq != "":
		var src: Node3D = _vp_main_node(
			"BracoDireito/Ferramenta" + String(_tools.get_tool_name(eq)))
		if src != null:
			var copy: Node3D = src.duplicate() as Node3D
			copy.visible = true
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
			copy_t.rotation.x = 1.0
			(_vp_nino.get_node(src_arm) as Node3D).add_child(copy_t)
			_vp_copies["torch"] = copy_t
	if item_equipado("escudo_viking"):
		var src_e: Node3D = _vp_main_node(
			"BracoEsquerdo/EscudoViking")
		if src_e != null:
			var copy_e: Node3D = src_e.duplicate() as Node3D
			copy_e.visible = true
			(_vp_nino.get_node("BracoEsquerdo") as Node3D).add_child(copy_e)
			_vp_copies["escudo"] = copy_e
	if item_equipado("armadura_viking"):
		var src_a: Node3D = _vp_main_node(
			"CorpoGrupo/ArmaduraViking")
		if src_a != null:
			var copy_a: Node3D = src_a.duplicate() as Node3D
			copy_a.visible = true
			(_vp_nino.get_node("CorpoGrupo") as Node3D).add_child(copy_a)
			_vp_copies["armadura"] = copy_a
	if _vp_arm_r != null:
		_vp_arm_r.rotation.x = -1.0 if (eq != "" or has_torch) else 0.0
	if _vp_arm_l != null:
		_vp_arm_l.rotation.x = -1.0 if (has_torch and eq != "") else (
			-0.35 if item_equipado("escudo_viking") else 0.0)


func _on_viewport_input(event: InputEvent) -> void:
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


func _fits_in_slot(key: String, slot: String) -> bool:
	match slot:
		"mao_direita":
			return key in TOOL_IDS or key == "tocha"
		"mao_esquerda":
			return key == "tocha" or key == "escudo_viking"
		"peito":
			return key == "armadura_viking"
		_:
			return false


func _slot_item_for(slot: String) -> String:
	var eq := ""
	var has_torch := false
	if _tools != null:
		eq = String(_tools.get_equipped())
	has_torch = _torch_equipped()
	match slot:
		"mao_direita":
			if eq != "":
				return eq
			return "tocha" if has_torch else ""
		"mao_esquerda":
			if item_equipado("escudo_viking"):
				return "escudo_viking"
			return "tocha" if (eq != "" and has_torch) else ""
		"peito":
			return "armadura_viking" \
				if item_equipado("armadura_viking") else ""
	return ""


func _equip_slot_style(state: String) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(14)
	st.set_border_width_all(2)
	match state:
		"ok":
			st.bg_color = Color(0.82, 0.92, 0.72)
			st.border_color = COL_OK
		"bad":
			st.bg_color = Color(0.95, 0.80, 0.74)
			st.border_color = COL_BAD
		_:
			st.bg_color = Color(0.93, 0.86, 0.68)
			st.border_color = Color(0.58, 0.40, 0.20)
	return st


func _update_drag_highlight() -> void:
	# Grelha: destino destacado, origem esbatida enquanto arrasta.
	for k in _slot_panels:
		var celula: Button = _slot_panels[k]
		if _dragging and k == _drag_hover_key and k != _drag_key:
			_estilo_celula(celula, true, false)
		elif _dragging and k == _drag_key:
			_estilo_celula(celula, false, false)
			celula.modulate = Color(1, 1, 1, 0.45)
		else:
			_estilo_celula(celula, k == _selected_key,
				not _slot_occupied(k))
	for slot in _equip_slot_panels:
		var panel: PanelContainer = _equip_slot_panels[slot]
		if not _dragging:
			panel.add_theme_stylebox_override("panel",
				_equip_slot_style("normal"))
		elif slot == _drag_hover_slot:
			panel.add_theme_stylebox_override("panel",
				_equip_slot_style("ok" if _fits_in_slot(_drag_key, slot)
					else "bad"))
		else:
			panel.add_theme_stylebox_override("panel",
				_equip_slot_style("normal"))


func _start_drag(key: String, from: String, pos: Vector2) -> void:
	_dragging = true
	_drag_key = key
	_drag_from = from
	_drag_pos = pos
	_drag_hover_slot = ""
	_drag_hover_key = ""
	if _drag_preview == null:
		_drag_preview = Control.new()
		_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_drag_preview.size = Vector2(84, 96)
		_drag_preview.custom_minimum_size = Vector2(84, 96)
		_root.add_child(_drag_preview)
	_drag_preview.visible = true
	for c in _drag_preview.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.86, 0.68, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_preview.add_child(bg)
	var icon := _make_icon(key)
	icon.position = Vector2(12, 2)
	_drag_preview.add_child(icon)
	var nome := _label(String(ITEM_NAMES.get(key, key)), 14)
	nome.position = Vector2(2, 64)
	nome.size = Vector2(80, 28)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drag_preview.add_child(nome)
	_drag_preview.position = pos - Vector2(42, 48)
	_update_drag_highlight()


func _cancel_drag() -> void:
	_dragging = false
	_drag_key = ""
	_drag_from = ""
	_press_key = ""
	_press_from = ""
	_press_slot = ""
	_drag_hover_slot = ""
	_drag_hover_key = ""
	if _drag_preview != null:
		_drag_preview.visible = false
	_update_drag_highlight()


func _finish_drag(pos: Vector2) -> void:
	var key := _drag_key
	var from := _drag_from
	_drag_pos = pos
	var target := ""
	for slot in _equip_slot_panels:
		var panel: PanelContainer = _equip_slot_panels[slot]
		if panel.get_global_rect().has_point(pos):
			target = slot
			break
	# Destino na grelha: organizar (trocar de lugar). Da mão
	# para a grelha: desequipa e, se largar noutro espaço,
	# fica nesse lugar (troca com o que lá estava).
	var destino_grade := ""
	if _aba == "inventario":
		for k in _slot_panels:
			var celula: Control = _slot_panels[k]
			if celula.visible \
					and celula.get_global_rect().has_point(pos):
				destino_grade = k
				break
	_cancel_drag()
	if target != "":
		_drop_on_slot(key, target)
		return
	if from == "grid" and destino_grade != "":
		if destino_grade == key:
			_select_slot(key)
		else:
			trocar_slots(key, destino_grade)
		return
	if from == "slot" and _aba == "inventario" and _grid != null \
			and _grid.get_global_rect().has_point(pos):
		if desequipar_item(key) and destino_grade != "" \
				and destino_grade != key:
			trocar_slots(key, destino_grade)
		return


func _drop_on_slot(key: String, slot: String) -> void:
	if not _fits_in_slot(key, slot):
		_flash_slot = slot
		_flash_timer = 0.35
		_update_drag_highlight()
		_set_feedback("Não cabe aí")
		_refresh(true)
		return
	if key in TOOL_IDS:
		if slot == "mao_direita" and _tools != null:
			if not _tools.has_tool(key):
				_set_feedback("Ainda não tens %s — cria-o no livro." % String(
					ITEM_NAMES[key]))
			else:
				_tools.equip(key)
				_set_feedback("%s equipada!" % String(
					_tools.get_tool_name(key)))
			_refresh(true)
		return
	if key in ["escudo_viking", "armadura_viking"]:
		equipar_item(key)
		return
	if key == "tocha":
		# Equipa na mão certa pela regra das mãos (direita sem
		# ferramenta, esquerda com ferramenta), largue onde largar.
		if _torch_equipped():
			_set_feedback("A tocha já está equipada")
			_refresh(true)
		else:
			equipar_item("tocha")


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
	if not _open or _aba != "inventario":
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
			var panel: Control = _slot_panels[k]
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
					_press_slot = slot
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
			_drag_hover_key = ""
			if _drag_hover_slot == "":
				for k in _slot_panels:
					var celula: Control = _slot_panels[k]
					if celula.visible and celula \
							.get_global_rect().has_point(mpos):
						_drag_hover_key = k
						break
			_update_drag_highlight()
			return
		if _press_key != "" and mpos.distance_to(_press_pos) > 14.0 \
				and (_press_from == "slot"
					or _slot_occupied(_press_key)):
			_start_drag(_press_key, _press_from, mpos)
		return
	if is_release:
		var rpos := _pointer_pos(event)
		_drag_pos = rpos
		if _dragging:
			_finish_drag(rpos)
			return
		if _press_key != "" and _press_from == "slot":
			# Toque (sem arrastar) em QUALQUER lugar ocupado:
			# desequipa e devolve ao inventário.
			var panel_s: PanelContainer = \
				_equip_slot_panels.get(_press_slot)
			if panel_s != null \
					and panel_s.get_global_rect().has_point(rpos):
				desequipar_slot(_press_slot)
			_press_key = ""
			_press_from = ""
			_press_slot = ""
			return
		if _press_key != "":
			var hit := false
			for k in _slot_panels:
				var panel: Control = _slot_panels[k]
				if k == _press_key and panel.visible \
						and panel.get_global_rect().has_point(rpos):
					hit = true
			if hit:
				_select_slot(_press_key)
			_press_key = ""
			_press_from = ""


func _build_ui(canvas: CanvasLayer) -> void:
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
	_inv_btn.offset_top = 96.0
	_inv_btn.offset_right = -26.0
	_inv_btn.offset_bottom = 164.0
	canvas.add_child(_inv_btn)
	_root = Control.new()
	_root.name = "PainelMochila"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	# Acima de todo o HUD (engrenagem/topbar): a moldura cobre o ecrã.
	_root.z_index = 40
	canvas.add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.12, 0.10, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(1240, 668)
	_frame = wrap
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
	_apply_tab()
	_apply_filter()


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
		p.position = canto + Vector2(-3, -3)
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
	placa.add_child(_label("MOCHILA DO NINO", 21, Color(1, 0.97, 0.88)))
	placa.reset_size()
	placa.position = Vector2((1240 - placa.size.x) * 0.5, -16)


func _botao_fechar(wrap: Control) -> void:
	var fechar := Button.new()
	fechar.name = "BotaoFecharMochila"
	fechar.text = "✕  Fechar"
	fechar.focus_mode = Control.FOCUS_NONE
	fechar.custom_minimum_size = Vector2(128, 42)
	fechar.add_theme_font_size_override("font_size", 18)
	fechar.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	fechar.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	for state in ["normal", "hover", "pressed"]:
		var st := StyleBoxFlat.new()
		st.bg_color = COL_RED if state != "pressed" \
			else COL_RED.darkened(0.18)
		st.border_color = COL_RED.darkened(0.35)
		st.set_border_width_all(2)
		st.set_corner_radius_all(10)
		fechar.add_theme_stylebox_override(state, st)
	fechar.position = Vector2(1240 - 128 - 22, 20)
	fechar.pressed.connect(close_inventory)
	wrap.add_child(fechar)


func _build_left(main_row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	_left_panel = panel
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
	var sub := _label("Explorador de LUME", 15, COL_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(sub)
	left.add_child(HSeparator.new())
	var area := Control.new()
	area.custom_minimum_size = Vector2(336, 404)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(area)
	_build_viewport(area)
	_equip_slot(area, "cabeca", "Cabeça", "chapeu", Vector2(8, 6))
	_equip_slot(area, "peito", "Peito", "camisa", Vector2(250, 6))
	_equip_slot(area, "mao_esquerda", "Mão\nEsquerda", "escudo",
		Vector2(8, 272))
	_equip_slot(area, "mao_direita", "Mão Direita", "", Vector2(250, 272))
	var nota_margem := MarginContainer.new()
	nota_margem.add_theme_constant_override("margin_left", 10)
	nota_margem.add_theme_constant_override("margin_right", 6)
	nota_margem.add_theme_constant_override("margin_bottom", 6)
	var nota := _label("Toque para inspecionar ou equipar. " \
		+ "Arraste um item para outro espaço para organizar.",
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
	slot.add_theme_stylebox_override("panel", _equip_slot_style("normal"))
	parent.add_child(slot)
	_equip_slot_panels[key] = slot
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(centro)
	_slot_icons[key] = centro
	if icone_vazio != "":
		var ic := _icone(icone_vazio, 52)
		ic.modulate = Color(1, 1, 1, 0.45)
		centro.add_child(ic)
	var nome := _label("Vazio", 15, COL_MUTED)
	nome.position = pos + Vector2(-8, 108)
	nome.size = Vector2(100, 22)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(nome)
	_equip_labels[key] = nome


func _build_right(main_row: HBoxContainer) -> void:
	var panel := PanelContainer.new()
	_right_panel = panel
	panel.add_theme_stylebox_override("panel",
		IlhaGohud.estilo_box("PanoItens", "panel"))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(panel)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	panel.add_child(right)
	# Sem título repetido: a placa da moldura já diz MOCHILA DO NINO;
	# o espaço vai para a grelha 4x3 caber inteira.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	right.add_child(tabs)
	for par in [["inventario", "Inventário", "wood", "mochila"],
			["livro", "Livro de Sobrevivência", "leaf", "criar"]]:
		var tb := Button.new()
		tb.text = String(par[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(300, 46)
		tb.add_theme_font_size_override("font_size", 19)
		ThemedButtons.style_button(tb, String(par[2]), String(par[3]))
		tb.pressed.connect(mostrar_aba.bind(String(par[0])))
		tabs.add_child(tb)
		_tab_btns[String(par[0])] = tb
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
	_feedback_label = _label("", 15, COL_MUTED)
	_feedback_label.custom_minimum_size = Vector2(0, 22)
	esquerda.add_child(_feedback_label)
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
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icone("criar", 24))
	row.add_child(_label(texto, 19))
	p.add_child(row)
	return p


## Botão pequeno de madeira sem ícone: o style_button reserva
## 56 px para o ícone e apertava o texto nestes botões.
func _estilo_botao_pequeno(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var st := IlhaGohud.estilo_box("BotaoMadeira", state)
		if st is StyleBoxFlat:
			(st as StyleBoxFlat).set_corner_radius_all(12)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color",
		Color(1, 0.97, 0.88, 0.45))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	b.add_theme_constant_override("shadow_offset_x", 1)
	b.add_theme_constant_override("shadow_offset_y", 1)


func _estilo_peca_btn(b: Button, selecionado: bool) -> void:
	# Peca escolhida em folha verde; as outras em madeira
	# (mesma familia dos botoes pequenos).
	var tipo := "BotaoFolha" if selecionado else "BotaoMadeira"
	for state in ["normal", "hover", "pressed", "disabled",
			"focus"]:
		var st := IlhaGohud.estilo_box(tipo, state)
		if st is StyleBoxFlat:
			(st as StyleBoxFlat).set_corner_radius_all(12)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color",
		Color(1, 0.97, 0.88))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.5))
	b.add_theme_constant_override("shadow_offset_x", 1)
	b.add_theme_constant_override("shadow_offset_y", 1)


func _build_grade_inventario() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cabecalho := _cabecalho_seccao("Inventário")
	page.add_child(cabecalho)
	var linha_cab: HBoxContainer = cabecalho.get_child(0)
	var espaco_cab := Control.new()
	espaco_cab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espaco_cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_cab.add_child(espaco_cab)
	var repor := Button.new()
	repor.name = "BotaoReporOrdem"
	repor.text = "Repor ordem"
	repor.focus_mode = Control.FOCUS_NONE
	repor.custom_minimum_size = Vector2(152, 40)
	repor.add_theme_font_size_override("font_size", 15)
	_estilo_botao_pequeno(repor)
	repor.pressed.connect(repor_ordem_padrao)
	linha_cab.add_child(repor)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	page.add_child(_grid)
	for key in INV_ORDER:
		var b := _celula(key, String(ITEM_NAMES[key]))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(b)
		_slot_panels[key] = b
		_slot_contents[key] = b.get_child(0)
		var badge := _label("×0", 18, Color(0.10, 0.45, 0.50))
		badge.position = Vector2(66, 6)
		badge.size = Vector2(46, 24)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(badge)
		_qty_labels[key] = badge
		if key in TOOL_IDS:
			var bar := ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.show_percentage = false
			bar.position = Vector2(12, 92)
			bar.size = Vector2(94, 7)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_theme_stylebox_override("background",
				IlhaGohud.estilo_box("BarraDurabilidade", "background"))
			bar.add_theme_stylebox_override("fill",
				IlhaGohud.estilo_box("BarraDurabilidade", "fill"))
			b.add_child(bar)
			_tool_bars[key] = bar
	_total_label = _label("Recolhido nesta sessão: 0 recursos", 15, COL_MUTED)
	page.add_child(_total_label)
	return page


func _build_grade_livro() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_cabecalho_seccao("Crafts Básicos"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(518, 0)
	page.add_child(scroll)
	_craft_grid = GridContainer.new()
	_craft_grid.columns = 4
	_craft_grid.add_theme_constant_override("h_separation", 10)
	_craft_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_craft_grid)
	page.add_child(_label(
		"Itens avançados destravam perto da Mesa de Trabalho.", 15, COL_MUTED))
	return page


func _build_detalhe() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(292, 0)
	var det_st := IlhaGohud.estilo_box("SlotMochila", "panel").duplicate() \
		as StyleBoxFlat
	det_st.content_margin_left = 16
	det_st.content_margin_right = 16
	det_st.content_margin_top = 14
	det_st.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", det_st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var inset := PanelContainer.new()
	inset.custom_minimum_size = Vector2(0, 112)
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
	_det_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det_title.custom_minimum_size = Vector2(0, 0)
	col.add_child(_det_title)
	_det_desc = _label("", 15, COL_MUTED)
	_det_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_det_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_det_desc)
	_desc_label = _det_desc
	# Seletor de peca dos muros (so nas 8 variantes):
	# Reto/Canto/Juncao T/Extremidade/Portao.
	_peca_row = VBoxContainer.new()
	_peca_row.name = "SeletorPecaMuro"
	_peca_row.add_theme_constant_override("separation", 6)
	var peca_titulo := _label("Peça:", 15, COL_MUTED)
	_peca_row.add_child(peca_titulo)
	var peca_grade := GridContainer.new()
	peca_grade.columns = 2
	peca_grade.add_theme_constant_override("h_separation", 6)
	peca_grade.add_theme_constant_override("v_separation", 6)
	_peca_row.add_child(peca_grade)
	for par in PECAS_MURO:
		var peca := String(par[0])
		var b := Button.new()
		b.name = "BotaoPeca" + peca.capitalize().replace(" ", "")
		b.text = String(par[1])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		_estilo_peca_btn(b, peca == _peca_muro)
		b.pressed.connect(selecionar_peca_muro.bind(peca))
		peca_grade.add_child(b)
		_peca_btns[peca] = b
	_peca_row.visible = false
	col.add_child(_peca_row)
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
	_det_action.custom_minimum_size = Vector2(0, 54)
	_det_action.add_theme_font_size_override("font_size", 22)
	ThemedButtons.style_button(_det_action, "leaf", "confirmar")
	_det_action.pressed.connect(_acao_detalhe)
	col.add_child(_det_action)
	_equip_btn = _det_action
	# Organizar sem arrastar (acessibilidade): mover o item
	# selecionado um espaço visível para cada lado.
	_mover_row = HBoxContainer.new()
	_mover_row.add_theme_constant_override("separation", 8)
	col.add_child(_mover_row)
	_mover_esq = Button.new()
	_mover_esq.name = "BotaoMoverEsquerda"
	_mover_esq.text = "◀ Mover"
	_mover_esq.focus_mode = Control.FOCUS_NONE
	_mover_esq.custom_minimum_size = Vector2(0, 44)
	_mover_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mover_esq.add_theme_font_size_override("font_size", 16)
	_estilo_botao_pequeno(_mover_esq)
	_mover_esq.pressed.connect(mover_selecionado.bind(-1))
	_mover_row.add_child(_mover_esq)
	_mover_dir = Button.new()
	_mover_dir.name = "BotaoMoverDireita"
	_mover_dir.text = "Mover ▶"
	_mover_dir.focus_mode = Control.FOCUS_NONE
	_mover_dir.custom_minimum_size = Vector2(0, 44)
	_mover_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mover_dir.add_theme_font_size_override("font_size", 16)
	_estilo_botao_pequeno(_mover_dir)
	_mover_dir.pressed.connect(mover_selecionado.bind(1))
	_mover_row.add_child(_mover_dir)
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_action_pressed("mochila"):
		toggle_inventory()
	elif event.is_action_pressed("criar"):
		if _open and _aba == "livro":
			close_inventory()
		else:
			open_inventory("livro")
	elif event.is_action_pressed("cancelar") and _open:
		close_inventory()


func _process(delta: float) -> void:
	if _open:
		_vp_time += delta
		if _vp_world != null and not _vp_view_drag:
			_vp_world.rotation.y += delta * 0.25
		if _vp_body != null:
			_vp_body.scale = Vector3(1.0,
				1.0 + sin(_vp_time * 2.2) * 0.02, 1.0)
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
			_drag_preview.position = _drag_pos - Vector2(42, 48)
		if _flash_timer > 0.0:
			_flash_timer -= delta
			if _flash_timer <= 0.0 and _flash_slot != "":
				_flash_slot = ""
				_update_drag_highlight()
		_refresh()
