extends Node3D
## Coleta e crafting simples — Ilha de Aurora.
## 94 nós de recursos espalhados pela ilha (18 Madeira, 18 Folhas,
## 16 Pedra, 14 Sucata, 4 Rocha dura, 10 Areia, 4 Palmeiras,
## 4 Coqueiros e 6 Rochas da praia), cada um com colisão e balanço subtil para se
## ver que é coletável — SEM nomes flutuantes por cima (imersão) e
## SEM respawn: um nó coletado fica coletado a sessão toda (94 nós
## finitos por sessão; numa sessão nova voltam todos). Perto de um
## nó (1.6) aparece o botão "Coletar" (ou a tecla E); o nó some.
## Os contadores ficam no topo, por baixo do título. Perto de uma
## fogueira REAL colocada ou dos destroços do avião (3.0) aparece
## o botão "Criar" (ou a tecla C), que abre um painel com 3
## receitas: Tocha, Fogueira forte (até Nv 3, só com fogueira real)
## e Cama de folhas (uma vez, dentro do abrigo). A tocha vai para a
## mão direita do Nino, que a segura levantada (ver nino.gd).
## Sem grelha de inventário, sem combate, sem Puff. As missões
## vivem em missions.gd e usam estes ganchos: get_total_collected()
## (coletas acumuladas da sessão), has_torch(), bed_built() e
## show_toast() para as mensagens curtas.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")

const COLLECT_RADIUS := 1.6
const CRAFT_RADIUS := 3.0
# 6C: FIRE_POS era a fogueira ORIGINAL — que a 6B removeu da
# praia. Não há fogueira original nenhuma na cena: _fire_pos é
# só um valor herdado (legado, guardado no save por compat) e
# NUNCA mais abre o crafting nem aquece (ver _near_fire e
# warmth.gd). O crafting abre perto de uma fogueira REAL
# colocada (placement.gd) ou junto aos DESTROÇOS do avião
# (WRECKAGE_POS, igual a missions.gd) — é ali que o jogador
# começa, e é ali que constrói a primeira fogueira.
const FIRE_POS := Vector3(15.0, 1.0, 5.0)
const WRECKAGE_POS := Vector3(-22.0, 1.0, 5.0)
const FIRE_MAX_LEVEL := 3

const TYPE_NAMES := {"madeira": "Madeira", "folhas": "Folhas", "pedra": "Pedra", "sucata": "Sucata", "minerio": "Minério", "rocha": "Rocha dura", "areia": "Monte de areia", "palmeira": "Palmeira", "coqueiro": "Coqueiro", "rocha_praia": "Rocha da praia"}
const TYPE_COLORS := {
	"madeira": Color(0.58, 0.40, 0.20),
	"folhas": Color(0.38, 0.68, 0.30),
	"pedra": Color(0.62, 0.64, 0.68),
	"sucata": Color(0.85, 0.87, 0.90),
	"minerio": Color(0.72, 0.45, 0.85),
	"palmeira": Color(0.30, 0.62, 0.28),
	"coqueiro": Color(0.25, 0.55, 0.25),
	"rocha_praia": Color(0.55, 0.57, 0.62),
}

# [tipo, posição (x, z)] — todos em terra, fora de adereços e
# construções, a 1.5 de um adereço vizinho quando há relação
# (folhas junto a arbustos, pedra junto a pedras, sucata junto
# aos destroços do avião, madeira na floresta/praia).
# Fase 1 (ilha 60x60): os 38 nós da produção ×2,5 (a rocha dura
# foi para as 4 posições novas do plano) + 42 novos nas zonas
# externas — 80 no total. O nó de pedra (9, 7.5) ×2,5 caía fora
# da terra (22.5, 19) e foi para (20, 17), o vizinho em terra.
const NODE_DEFS: Array = [
	["madeira", Vector3(-10, 1, -15)], ["madeira", Vector3(0, 1, -17.5)],
	["madeira", Vector3(12.5, 1, -17.5)], ["madeira", Vector3(-17.5, 1, -10)],
	["madeira", Vector3(17.5, 1, -5)], ["madeira", Vector3(-5, 1, 15)],
	["madeira", Vector3(20, 1, 10)], ["madeira", Vector3(-12.5, 1, 17.5)],
	["madeira", Vector3(-12, 1, -25.5)], ["madeira", Vector3(6, 1, -27.5)],
	["madeira", Vector3(-0.5, 1, -7.5)], ["madeira", Vector3(5, 1, -14)],
	["madeira", Vector3(-10, 1, -18.5)], ["madeira", Vector3(13.5, 1, -13.5)],
	["madeira", Vector3(-6.5, 1, -22.5)], ["madeira", Vector3(3, 1, -25)],
	["madeira", Vector3(11.5, 1, -25)], ["madeira", Vector3(-9.5, 1, -20.5)],
	["folhas", Vector3(-5, 1, -11)], ["folhas", Vector3(10, 1, 6)],
	["folhas", Vector3(2.5, 1, -14)], ["folhas", Vector3(-15, 1, -16)],
	["folhas", Vector3(5, 1, -19)], ["folhas", Vector3(-22.5, 1, -11)],
	["folhas", Vector3(0, 1, 7.5)], ["folhas", Vector3(15, 1, -15)],
	["folhas", Vector3(4.5, 1, -20.5)], ["folhas", Vector3(8.5, 1, 5.5)],
	["folhas", Vector3(23, 1, -7.5)], ["folhas", Vector3(4, 1, 6.5)],
	["folhas", Vector3(-12.5, 1, -18)], ["folhas", Vector3(-1.5, 1, -20)],
	["folhas", Vector3(-1, 1, -13.5)], ["folhas", Vector3(-14.5, 1, -5.5)],
	["folhas", Vector3(-20, 1, -19)], ["folhas", Vector3(-6.5, 1, -15)],
	["pedra", Vector3(-7.5, 1, 9)], ["pedra", Vector3(16, 1, -7.5)],
	["pedra", Vector3(5, 1, 14)], ["pedra", Vector3(-12.5, 1, -6)],
	["pedra", Vector3(-20, 1, -16)], ["pedra", Vector3(20, 1, 17)],
	["pedra", Vector3(-2.5, 1, 19)], ["pedra", Vector3(25, 1, 2)],
	["pedra", Vector3(4, 1, -3.5)], ["pedra", Vector3(27.5, 1, -12.5)],
	["pedra", Vector3(4, 1, 2)], ["pedra", Vector3(14, 1, -2)],
	["pedra", Vector3(-6, 1, 5.5)], ["pedra", Vector3(6.5, 1, 2)],
	["pedra", Vector3(28.5, 1, -7.5)], ["pedra", Vector3(-3.5, 1, 11)],
	["sucata", Vector3(-17.5, 1, 2.5)], ["sucata", Vector3(-17.5, 1, 9)],
	["sucata", Vector3(-25, 1, 0)], ["sucata", Vector3(-25, 1, 10)],
	["sucata", Vector3(-15, 1, 0)], ["sucata", Vector3(-27.5, 1, 5)],
	["sucata", Vector3(-17.5, 1, 25)], ["sucata", Vector3(-15, 1, -7.5)],
	["sucata", Vector3(-14.5, 1, -10.5)], ["sucata", Vector3(-17.5, 1, -5)],
	["sucata", Vector3(-22, 1, 9.5)], ["sucata", Vector3(-14.5, 1, 14)],
	["sucata", Vector3(-14.5, 1, 16)], ["sucata", Vector3(-29, 1, -3)],
	# Rocha dura (minério): 4 nós no morro a leste — só com picareta.
	# Fase 1: posições novas do plano (junto ao morro).
	["rocha", Vector3(18, 1, -10)], ["rocha", Vector3(25, 1, -8)],
	["rocha", Vector3(18, 1, -3)], ["rocha", Vector3(25, 1, -5)],
	# Montes de areia para escavar (pá): 10 na praia larga ao sul.
	["areia", Vector3(-5, 1, 20)], ["areia", Vector3(5, 1, 22.5)],
	["areia", Vector3(12.5, 1, 20)], ["areia", Vector3(-12.5, 1, 22.5)],
	["areia", Vector3(-2, 1, 12.5)], ["areia", Vector3(6, 1, 20.5)],
	["areia", Vector3(26, 1, 15.5)], ["areia", Vector3(23.5, 1, 12.5)],
	["areia", Vector3(15, 1, 16)], ["areia", Vector3(-9, 1, 17)],
	# Praia sul (z >= 12): recursos iniciais garantidos. A auditoria
	# de 2026-12-11 contou na praia só 2 Madeira, 0 Folhas e
	# 3 Pedra coletáveis à mão — insuficiente para Machado
	# (2 Madeira + 2 Pedra) + Fogueira (3 Madeira + 2 Pedra) +
	# Cama de folhas (4 Madeira + 4 Folhas) = 9/4/4. Entram no FIM
	# da lista para os índices 0-79 dos saves antigos não mudarem.
	# Palmeira/coqueiro: +2 Madeira + 2 Folhas cada (2 golpes à
	# mão, 1 com machado). Rocha da praia: +2 Pedra cada (3 golpes
	# à mão, 2 com picareta). Praia passa a 18 Madeira, 16 Folhas
	# e 15 Pedra — mais do dobro do necessário, sem atravessar a
	# ilha. Posições em terra, fora da clareira do spawn, do
	# corredor destroços/ponte e a >= 2,5 m dos nós/adereços
	# vizinhos; o posicionamento já bloqueia nós ativos.
	["palmeira", Vector3(-24, 1, 13)], ["coqueiro", Vector3(-15, 1, 20)],
	["palmeira", Vector3(-9, 1, 13.5)], ["coqueiro", Vector3(-1, 1, 17)],
	["palmeira", Vector3(3, 1, 18)], ["coqueiro", Vector3(10, 1, 15)],
	["palmeira", Vector3(17, 1, 13)], ["coqueiro", Vector3(20.5, 1, 12.5)],
	["rocha_praia", Vector3(-19, 1, 20)], ["rocha_praia", Vector3(-6, 1, 23)],
	["rocha_praia", Vector3(0, 1, 22)], ["rocha_praia", Vector3(8, 1, 17.5)],
	["rocha_praia", Vector3(14, 1, 22.5)], ["rocha_praia", Vector3(21, 1, 20)],
]

const RECIPES: Array = [
	{"id": "tocha", "name": "Tocha", "cost": {"madeira": 2, "folhas": 1},
		"desc": "Luz que acompanha o Nino à noite"},
	{"id": "fogueira", "name": "Fogueira forte", "cost": {"madeira": 3, "pedra": 2},
		"desc": "Chamas e luz maiores (até Nv 3)"},
	{"id": "cama", "name": "Cama de folhas", "cost": {"madeira": 4, "folhas": 4},
		"desc": "Cama dentro do abrigo"},
]

var _inventory := {"madeira": 0, "folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0}
var _total_collected := 0
var _nodes: Array = []
var _nino: Node3D = null
var _main: Node = null
var _time := 0.0
var _has_torch := false
var _fire_level := 0
var _bed_built := false
var _torch: Node3D = null
var _placement: Node = null
var _placing := false
var _inventory_open := false
var _fire_pos := FIRE_POS
var _bed_positions: Array = []
var _bed_bodies: Array = []
var _tools: Node = null
var _tool_name_label: Label = null
var _tool_icon_wrap: Control = null
var _tool_icon_kind := ""
# Barra de durabilidade: GoBar do Gohud (plugin) em vez do
# ProgressBar genérico — desliza suavemente quando a durabilidade
# cai e pulsa em alerta quando fica baixa (<= 25). A cor é a folha
# da Ilha (ver _build_hud), não o accent do tema do Gohud.
var _tool_bar: GoBar = null
var _tool_dur_prev := -1
var _tool_dur_label: Label = null
var _dig_count := 0

var _counter_labels := {}
var _counter_icons := {}
var _hud_panel: PanelContainer = null
var _collect_btn: BotaoCircular = null
var _craft_btn: BotaoCircular = null
var _panel_root: CenterContainer = null
var _nb_cover: PanelContainer = null
var _toast: Label = null
var _toast_panel: PanelContainer = null
var _toast_timer := 0.0

# ---------- caderno de criação ----------
# Folhas do caderno (cada folha tem poucos itens, 2-4): as
# receitas e os custos são OS MESMOS de sempre — só a forma de
# as mostrar muda (a lista escura foi descartada).
const NOTEBOOK_PAGES: Array = [
	{"title": "Ferramentas", "entries": [
		{"kind": "tool", "id": "machado"},
		{"kind": "tool", "id": "picareta"},
		{"kind": "tool", "id": "facao"},
		{"kind": "tool", "id": "pa"},
	]},
	{"title": "Fogo e luz", "entries": [
		{"kind": "recipe", "id": "tocha"},
		{"kind": "recipe", "id": "fogueira"},
		{"kind": "build", "id": "fogueira"},
	]},
	{"title": "Abrigo", "entries": [
		{"kind": "recipe", "id": "cama"},
		{"kind": "build", "id": "abrigo"},
	]},
	{"title": "Reparar", "entries": [
		{"kind": "repair", "id": "machado"},
		{"kind": "repair", "id": "picareta"},
		{"kind": "repair", "id": "facao"},
		{"kind": "repair", "id": "pa"},
	]},
]
var _nb_page := 0
var _nb_cards: Array = []
var _nb_grid: GridContainer = null
var _nb_page_title: Label = null
var _nb_page_label: Label = null
var _nb_prev_btn: Button = null
var _nb_next_btn: Button = null
var _nb_info_label: Label = null
var _nb_swipe_from := Vector2.ZERO
var _nb_swiping := false


func setup(nino: Node3D, canvas: CanvasLayer) -> void:
	_nino = nino
	_main = get_parent()
	for def in NODE_DEFS:
		_make_node(String(def[0]), def[1])
	_build_torch()
	_build_hud(canvas)


func set_placement(p: Node) -> void:
	_placement = p
	_nb_refresh_info()
	_update_recipe_buttons()


func set_tools(t: Node) -> void:
	_tools = t
	_nb_refresh_info()
	_update_recipe_buttons()


func get_tools() -> Node:
	return _tools


func get_equipped_tool() -> String:
	if _tools != null and _tools.has_method("get_equipped"):
		return String(_tools.get_equipped())
	return ""


func refresh_tool_ui() -> void:
	_update_tool_hud()
	_update_recipe_buttons()


func move_torch_to_left() -> void:
	# Ferramenta na direita: a tocha passa para a mão esquerda.
	if _torch == null or _nino == null:
		return
	var arm: Node3D = _nino.get_node("BracoEsquerdo")
	if _torch.get_parent() == arm:
		return
	_torch.get_parent().remove_child(_torch)
	arm.add_child(_torch)
	_torch.position = Vector3(0, -0.62, 0.16)


func move_torch_to_right() -> void:
	# Sem ferramenta: a tocha volta à mão direita.
	if _torch == null or _nino == null:
		return
	var arm: Node3D = _nino.get_node("BracoDireito")
	if _torch.get_parent() == arm:
		return
	_torch.get_parent().remove_child(_torch)
	arm.add_child(_torch)
	_torch.position = Vector3(0, -0.62, 0.16)


func set_placing(v: bool) -> void:
	_placing = v


func set_inventory_open(v: bool) -> void:
	# Inventário aberto: os botões Coletar/Criar escondem-se e o
	# crafting não abre (o inventário fecha-o primeiro).
	_inventory_open = v
	if v:
		close_crafting()


func is_inventory_open() -> bool:
	return _inventory_open


func set_fire_pos(pos: Vector3) -> void:
	# Legado 6C: a fogueira original não existe (6B); o placement
	# continua a chamar isto ao colocar/mover uma fogueira, mas
	# _fire_pos já NÃO abre o crafting nem aquece — só fica
	# guardado no save por compatibilidade com saves antigos.
	_fire_pos = pos


func get_fire_pos() -> Vector3:
	# Legado 6C: posição da última fogueira conhecida; NÃO é
	# uma fogueira real — warmth.gd e _near_fire já não a usam.
	return _fire_pos


func has_real_fire() -> bool:
	# Há alguma fogueira REAL colocada na ilha?
	if _placement != null and _placement.has_method("get_fire_positions"):
		return not (_placement.get_fire_positions() as Array).is_empty()
	return false


func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if int(_inventory[k]) < int(cost[k]):
			return false
	return true


func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for k in cost:
		_inventory[k] = int(_inventory[k]) - int(cost[k])
	_update_counters()
	return true


func get_bed_positions() -> Array:
	return _bed_positions.duplicate()


func get_nearest_bed_info(from_pos: Vector3) -> Dictionary:
	# A cama MAIS PRÓXIMA, com posição e rotação REAIS do nó da cama
	# (não valores guardados): se o abrigo foi movido/rodado, a cama
	# que vai com ele também mudou de sítio/rotação, e o Dormir tem
	# de deitar o Nino na cama onde ela está AGORA. Sem camas,
	# devolve {} — nunca uma posição inventada (o fallback antigo
	# deixava dormir na relva onde a cama AINDA NEM EXISTIA).
	var best := {}
	var best_d := 1.0e9
	for body in _bed_bodies:
		if body == null:
			continue
		var b: Node3D = body
		var d := Vector2(from_pos.x - b.position.x, from_pos.z - b.position.z).length()
		if d < best_d:
			best_d = d
			best = {"pos": b.position, "rot": b.rotation.y, "body": b}
	return best


func get_bed_body_at(pos: Vector3) -> Node3D:
	for i in _bed_bodies.size():
		if (Vector3(_bed_positions[i]) as Vector3).distance_to(pos) < 0.5:
			return _bed_bodies[i]
	return null


func update_bed_position(old_pos: Vector3, new_pos: Vector3) -> void:
	for i in _bed_positions.size():
		if (Vector3(_bed_positions[i]) as Vector3).distance_to(old_pos) < 0.5:
			_bed_positions[i] = new_pos
			return


func get_counter_text(rtype: String) -> String:
	if _counter_labels.has(rtype):
		return (_counter_labels[rtype] as Label).text
	return ""


func get_inventory() -> Dictionary:
	return _inventory.duplicate()


func get_total_collected() -> int:
	# Coletas acumuladas da sessão (não o inventário atual):
	# gastar madeira na tocha não desfaz o objetivo de coletar.
	return _total_collected


func show_toast(text: String) -> void:
	_show_toast(text)


func play_sound(sound_name: String) -> void:
	# Atalho de som para os outros sistemas (ferramentas,
	# missões, calor): o som vive no Main (sound.gd).
	if _main != null and _main.has_method("play_sound"):
		_main.play_sound(sound_name)


func vibrate(ms: int = 60) -> void:
	if _main != null and _main.has_method("vibrate"):
		_main.vibrate(ms)


func clear_beds() -> void:
	for b in _bed_bodies:
		(b as Node3D).queue_free()
	_bed_bodies.clear()
	_bed_positions.clear()
	_bed_built = false


func get_save_data() -> Dictionary:
	# Estado para o save (save_game.gd): inventário, coletas,
	# tocha, nível da fogueira, nós coletados/parcialmente
	# golpeados e camas (posição + rotação).
	var collected: Array = []
	var hits: Array = []
	for i in _nodes.size():
		var n: Dictionary = _nodes[i]
		if not bool(n["active"]):
			collected.append(i)
		elif int(n["hits"]) > 0:
			hits.append([i, int(n["hits"])])
	var beds: Array = []
	for i in _bed_bodies.size():
		var bp: Vector3 = _bed_positions[i]
		var bb: Node3D = _bed_bodies[i]
		beds.append([float(bp.x), float(bp.y), float(bp.z), float(bb.rotation.y)])
	return {
		"inventory": _inventory.duplicate(),
		"total": _total_collected,
		"dig": _dig_count,
		"fire_level": _fire_level,
		"fire_pos": [float(_fire_pos.x), float(_fire_pos.z)],
		"has_torch": _has_torch,
		"collected": collected,
		"hits": hits,
		"beds": beds,
	}


func apply_save_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	var inv: Dictionary = d.get("inventory", {})
	for k in inv:
		if _inventory.has(k):
			_inventory[k] = int(inv[k])
	_total_collected = int(d.get("total", 0))
	_dig_count = int(d.get("dig", 0))
	_fire_level = clampi(int(d.get("fire_level", 0)), 0, FIRE_MAX_LEVEL)
	if _main != null and _main.has_method("set_fire_level"):
		_main.set_fire_level(_fire_level)
	var fp: Array = d.get("fire_pos", [15.0, 5.0])
	if fp.size() >= 2:
		# 6C: repõe-se por compatibilidade, mas _fire_pos já não
		# abre o crafting nem aquece — só fogueiras reais contam.
		_fire_pos = Vector3(float(fp[0]), 1.0, float(fp[1]))
	_has_torch = bool(d.get("has_torch", false))
	if _torch != null:
		_torch.visible = _has_torch
	if _nino != null and _nino.has_method("set_torch_equipped"):
		_nino.set_torch_equipped(_has_torch)
	# Nós: repor os coletados como coletados e os golpes parciais.
	for i in _nodes.size():
		var n: Dictionary = _nodes[i]
		n["active"] = true
		n["hits"] = 0
		n["dying"] = 0.0
		(n["body"] as Node3D).visible = true
		(n["shape"] as CollisionShape3D).disabled = false
		(n["visual"] as Node3D).scale = Vector3.ONE
	for idx in (d.get("collected", []) as Array):
		var i: int = int(idx)
		if i >= 0 and i < _nodes.size():
			var n2: Dictionary = _nodes[i]
			n2["active"] = false
			n2["dying"] = 0.0
			(n2["body"] as Node3D).visible = false
			(n2["shape"] as CollisionShape3D).set_deferred("disabled", true)
	for pair in (d.get("hits", []) as Array):
		var p: Array = pair
		if p.size() >= 2:
			var j: int = int(p[0])
			if j >= 0 and j < _nodes.size() and bool(_nodes[j]["active"]):
				_nodes[j]["hits"] = int(p[1])
	# Camas: apagar as atuais e reconstruir as guardadas.
	clear_beds()
	for b in (d.get("beds", []) as Array):
		var bp: Array = b
		if bp.size() >= 4:
			add_bed_at(Vector3(float(bp[0]), float(bp[1]), float(bp[2])), float(bp[3]))
	_update_counters()
	_update_tool_hud()
	_update_recipe_buttons()


func get_nodes() -> Array:
	return _nodes


func get_fire_level() -> int:
	return _fire_level


func has_torch() -> bool:
	return _has_torch


func bed_built() -> bool:
	# Qualquer cama conta — a original dentro do abrigo ou uma
	# cama colocada em qualquer lugar da ilha (placement.gd).
	return not _bed_positions.is_empty()


func debug_set_inventory(d: Dictionary) -> void:
	for k in d:
		if _inventory.has(k):
			_inventory[k] = int(d[k])
	_update_counters()


func debug_set_torch(v: bool) -> void:
	# Só para testes: tirar/pôr a tocha (a tocha aquece sempre
	# que existe, por isso o teste do desmaio precisa de a tirar).
	_has_torch = v
	if _torch != null:
		_torch.visible = v
	if _nino != null and _nino.has_method("set_torch_equipped"):
		_nino.set_torch_equipped(v)


func debug_advance(delta: float) -> void:
	_update_nodes(delta)


func _mat(color: Color, roughness: float = 0.9, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _box(parent: Node, pos: Vector3, size: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.material = mat
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.rotation.y = rot_y
	parent.add_child(mesh)
	return mesh


func _fundir_pecas(pecas: Array) -> ArrayMesh:
	# Funde peças (BoxMesh/CylinderMesh/SphereMesh) numa só malha
	# com cor por vértice — mesmo padrão de _fundir_caixas_setor
	# (main.gd). Cada peça: [malha, offset, rot_euler, cor].
	# Uma palmeira são ~15 peças: sem fundir eram ~15 draw calls
	# por árvore; fundida, tronco = 1 e copa = 1.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida


func _mat_vertice() -> StandardMaterial3D:
	# Material das peças fundidas: a cor vem dos vértices.
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	return m


func _mat_vento_copa(altura: float, base_y: float) -> ShaderMaterial:
	# Copa com o shader de vento do item 8, como as copas dos
	# arbustos (main.gd _vento_vegetacao, força 0,7): só a copa
	# balança, o tronco fica StandardMaterial. albedo branco +
	# usar_cor_vertice: a cor final é a cor por vértice da copa.
	var m := ShaderMaterial.new()
	m.shader = load("res://laboratorio_visual/shaders/vento_vegetacao.gdshader") as Shader
	m.set_shader_parameter("albedo_color", Vector4(1, 1, 1, 1))
	m.set_shader_parameter("normal_texture", load("res://materiais/texturas/nrm_grama.png") as Texture2D)
	m.set_shader_parameter("roughness_texture", load("res://materiais/texturas/rgh_grama.png") as Texture2D)
	m.set_shader_parameter("roughness", 0.9)
	m.set_shader_parameter("specular", 0.5)
	m.set_shader_parameter("usar_cor_vertice", true)
	m.set_shader_parameter("wind_strength", 0.7)
	m.set_shader_parameter("wind_speed", 1.2)
	m.set_shader_parameter("wind_amplitude", 0.06)
	m.set_shader_parameter("wind_direction", Vector2(1.0, 0.35))
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("base_y", base_y)
	return m


func _caixa_peca(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _esfera_peca(raio: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 12
	s.rings = 8
	return s


func _build_palmeira(visual: Node3D, pos: Vector3, coqueiro: bool) -> Vector3:
	# Palmeira/coqueiro low-poly em código (sem asset externo: a
	# paleta e o estilo diorama ficam garantidos, como nos ícones
	# e texturas desenhados em código). Tronco inclinado com
	# anéis, copa de folhas compridas em duas camadas com vento;
	# o coqueiro é mais baixo e grosso e leva 3 cocos. Inclinação
	# e rumo determinísticos a partir da posição (a mesma árvore
	# em todas as sessões). Devolve o centro da copa (colisor).
	var semente := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	var h01: float = semente - floor(semente)
	var rumo := h01 * TAU
	var inclinacao := deg_to_rad(7.0 + h01 * 6.0)  # 7-13 graus
	var altura := 2.9 if coqueiro else 3.4
	var raio_base := 0.26 if coqueiro else 0.20
	var raio_topo := 0.17 if coqueiro else 0.13
	# Eixo do tronco inclinado para o rumo; a base fica na origem.
	var eixo := Vector3(sin(inclinacao) * cos(rumo), cos(inclinacao), sin(inclinacao) * sin(rumo))
	var rot_tronco := Vector3(inclinacao * sin(rumo), 0.0, -inclinacao * cos(rumo))
	var cor_tronco := Color(0.58, 0.42, 0.24)
	var cor_anel := Color(0.45, 0.30, 0.16)
	var pecas_tronco: Array = []
	var tronco := CylinderMesh.new()
	tronco.top_radius = raio_topo
	tronco.bottom_radius = raio_base
	tronco.height = altura
	tronco.radial_segments = 10
	pecas_tronco.append([tronco, eixo * (altura * 0.5), rot_tronco, cor_tronco])
	for i in range(3):
		var f := 0.28 + float(i) * 0.24
		var anel := CylinderMesh.new()
		anel.top_radius = lerpf(raio_base, raio_topo, f) + 0.035
		anel.bottom_radius = lerpf(raio_base, raio_topo, f) + 0.035
		anel.height = 0.14
		anel.radial_segments = 10
		pecas_tronco.append([anel, eixo * (altura * f), rot_tronco, cor_anel])
	var mi_tronco := MeshInstance3D.new()
	mi_tronco.name = "Tronco"
	mi_tronco.mesh = _fundir_pecas(pecas_tronco)
	mi_tronco.material_override = _mat_vertice()
	visual.add_child(mi_tronco)
	# Copa: centro arredondado + folhas compridas achatadas.
	var copa_centro := eixo * altura + Vector3(0, 0.10, 0)
	var cor_folha := Color(0.25, 0.55, 0.25) if coqueiro else Color(0.30, 0.62, 0.28)
	var cor_folha_clara := Color(0.38, 0.68, 0.30)
	var pecas_copa: Array = []
	pecas_copa.append([_esfera_peca(0.34), copa_centro, Vector3.ZERO, cor_folha])
	# Camada de baixo: 7 folhas compridas a descer; camada de
	# cima: 5 folhas mais curtas levantadas, desencontradas.
	for camada in range(2):
		var n_folhas := 7 if camada == 0 else 5
		var comp := 1.75 if camada == 0 else 1.25
		var descida := -0.48 if camada == 0 else 0.18
		for i in range(n_folhas):
			var yaw := rumo + float(i) * TAU / float(n_folhas) + (0.45 if camada == 1 else 0.0)
			var dir := Vector3(cos(yaw), 0, -sin(yaw))
			var centro := copa_centro + dir * (comp * 0.42) + Vector3(0, sin(descida) * comp * 0.42, 0)
			var cor := cor_folha_clara if (i + camada) % 2 == 0 else cor_folha
			pecas_copa.append([_caixa_peca(Vector3(comp, 0.08, 0.44)), centro, Vector3(0, yaw, descida), cor])
	if coqueiro:
		var cor_coco := Color(0.42, 0.36, 0.18)
		for i in range(3):
			var yaw_c := rumo + float(i) * TAU / 3.0 + 0.4
			var offset_c := Vector3(cos(yaw_c) * 0.30, -0.34, -sin(yaw_c) * 0.30)
			pecas_copa.append([_esfera_peca(0.17), copa_centro + offset_c, Vector3.ZERO, cor_coco])
	var mi_copa := MeshInstance3D.new()
	mi_copa.name = "Copa"
	mi_copa.mesh = _fundir_pecas(pecas_copa)
	# Vento: base da copa presa (h=0 em copa_centro.y-0,5), topo
	# a balançar no máximo 0,06 x 0,7 = 0,042 m, como os arbustos.
	mi_copa.material_override = _mat_vento_copa(1.3, copa_centro.y - 0.5)
	visual.add_child(mi_copa)
	return copa_centro


func _make_node(rtype: String, pos: Vector3) -> void:
	# Corpo estático com colisão (o Nino não atravessa o nó antes
	# de o coletar) + visual que balança. Sem etiqueta flutuante:
	# o nó reconhece-se pela forma e pela cor do adereço.
	var body := StaticBody3D.new()
	body.name = "Recurso" + String(TYPE_NAMES[rtype]) + str(_nodes.size() + 1)
	body.position = pos
	add_child(body)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	match rtype:
		"madeira":
			var wood := _mat(Color(0.58, 0.40, 0.20))
			var wood_dark := _mat(Color(0.45, 0.30, 0.16))
			_box(visual, Vector3(0, 0.15, 0), Vector3(0.95, 0.30, 0.30), wood, 0.3)
			_box(visual, Vector3(0, 0.38, 0), Vector3(0.70, 0.22, 0.22), wood_dark, -0.5)
			box_shape.size = Vector3(0.95, 0.55, 0.55)
			shape.position = Vector3(0, 0.27, 0)
		"folhas":
			var leaf := _mat(Color(0.25, 0.55, 0.25))
			var leaf_light := _mat(Color(0.38, 0.68, 0.30))
			_box(visual, Vector3(0, 0.11, 0), Vector3(0.75, 0.22, 0.75), leaf)
			_box(visual, Vector3(0, 0.30, 0), Vector3(0.50, 0.20, 0.50), leaf_light, 0.6)
			box_shape.size = Vector3(0.75, 0.45, 0.75)
			shape.position = Vector3(0, 0.22, 0)
		"pedra":
			var rock := _mat(Color(0.55, 0.57, 0.62))
			var rock_dark := _mat(Color(0.38, 0.40, 0.45))
			_box(visual, Vector3(0, 0.21, 0), Vector3(0.55, 0.42, 0.55), rock, 0.4)
			_box(visual, Vector3(0, 0.50, 0), Vector3(0.35, 0.25, 0.35), rock_dark, -0.3)
			box_shape.size = Vector3(0.55, 0.60, 0.55)
			shape.position = Vector3(0, 0.30, 0)
		"sucata":
			var metal := _mat(Color(0.78, 0.80, 0.83), 0.6)
			var metal_dark := _mat(Color(0.55, 0.58, 0.62), 0.7)
			var stripe := _mat(Color(0.25, 0.45, 0.65), 0.7)
			_box(visual, Vector3(0, 0.11, 0), Vector3(0.65, 0.22, 0.42), metal, 0.5)
			_box(visual, Vector3(0, 0.24, 0), Vector3(0.65, 0.08, 0.12), stripe, 0.5)
			_box(visual, Vector3(0.22, 0.30, 0), Vector3(0.30, 0.28, 0.30), metal_dark, -0.4)
			box_shape.size = Vector3(0.65, 0.45, 0.45)
			shape.position = Vector3(0, 0.22, 0)
		"rocha":
			# Rocha dura: pedra escura grande com cristais roxos de
			# minério a brilhar — só a picareta a parte.
			var dark := _mat(Color(0.30, 0.30, 0.38))
			var crystal := _mat(Color(0.72, 0.45, 0.85), 0.5, 2.0)
			_box(visual, Vector3(0, 0.30, 0), Vector3(0.75, 0.60, 0.75), dark, 0.3)
			_box(visual, Vector3(-0.15, 0.68, 0.1), Vector3(0.22, 0.28, 0.22), crystal, 0.5)
			_box(visual, Vector3(0.20, 0.62, -0.12), Vector3(0.16, 0.22, 0.16), crystal, -0.4)
			box_shape.size = Vector3(0.75, 0.75, 0.75)
			shape.position = Vector3(0, 0.37, 0)
		"areia":
			# Monte de areia para escavar: areia mais escura, com
			# uma marca de pá — só a pá o escava.
			var sand := _mat(Color(0.82, 0.70, 0.45))
			var sand_dark := _mat(Color(0.68, 0.55, 0.32))
			_box(visual, Vector3(0, 0.10, 0), Vector3(0.85, 0.20, 0.85), sand)
			_box(visual, Vector3(0, 0.26, 0), Vector3(0.55, 0.18, 0.55), sand_dark, 0.4)
			box_shape.size = Vector3(0.85, 0.40, 0.85)
			shape.position = Vector3(0, 0.20, 0)
		"palmeira", "coqueiro":
			# Árvore da praia: tronco+copa fundidos (2 draw calls),
			# colisor só no tronco — o Nino encosta e coleta sem
			# atravessar; a copa fica acima da cabeça dele.
			var copa_centro := _build_palmeira(visual, pos, rtype == "coqueiro")
			box_shape.size = Vector3(0.55, copa_centro.y, 0.55)
			shape.position = Vector3(copa_centro.x * 0.5, copa_centro.y * 0.5, copa_centro.z * 0.5)
		"rocha_praia":
			# Rocha grande da praia: 3 blocos fundidos (1 draw
			# call), tons de cinzento da paleta das pedras.
			var semente_r := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
			var rot_r: float = (semente_r - floor(semente_r)) * TAU
			var pecas_rocha: Array = [
				[_caixa_peca(Vector3(0.95, 0.62, 0.85)), Vector3(0, 0.31, 0), Vector3(0, rot_r, 0), Color(0.55, 0.57, 0.62)],
				[_caixa_peca(Vector3(0.62, 0.45, 0.58)), Vector3(0.14, 0.72, -0.08), Vector3(0, rot_r + 0.7, 0.08), Color(0.45, 0.47, 0.52)],
				[_caixa_peca(Vector3(0.42, 0.32, 0.40)), Vector3(-0.30, 0.58, 0.20), Vector3(0, rot_r - 0.5, -0.06), Color(0.62, 0.64, 0.68)],
			]
			var mi_rocha := MeshInstance3D.new()
			mi_rocha.name = "Rocha"
			mi_rocha.mesh = _fundir_pecas(pecas_rocha)
			mi_rocha.material_override = _mat_vertice()
			visual.add_child(mi_rocha)
			box_shape.size = Vector3(0.95, 0.95, 0.95)
			shape.position = Vector3(0, 0.47, 0)
	shape.shape = box_shape
	body.add_child(shape)
	_nodes.append({
		"type": rtype, "pos": pos, "body": body, "visual": visual,
		"shape": shape, "active": true, "hits": 0,
		"dying": 0.0, "phase": randf() * TAU,
	})


func _build_torch() -> void:
	# Tocha na mão direita do Nino (pivô BracoDireito), SEGURADA e
	# visível — não dentro do braço. O nó fica na mão (o pivô do
	# braço está no ombro; a mão está em y -0.55): o pau passa pela
	# mão e a chama fica acima dela, e a rotação da tocha é
	# compensada em _process (rotation.x = -rotação do braço) para
	# a tocha ficar sempre vertical no mundo, mesmo com o braço
	# levantado a segurá-la. A luz fica acima da chama, fora da
	# cabeça e do tronco. Escondida até a receita ser criada.
	var arm: Node3D = _nino.get_node("BracoDireito")
	_torch = Node3D.new()
	_torch.name = "Tocha"
	_torch.position = Vector3(0, -0.62, 0.16)
	_torch.rotation.x = 1.0
	_torch.visible = false
	arm.add_child(_torch)
	_box(_torch, Vector3(0, 0.15, 0), Vector3(0.09, 0.55, 0.09), _mat(Color(0.45, 0.30, 0.16)))
	_box(_torch, Vector3(0, 0.52, 0), Vector3(0.20, 0.28, 0.20), _mat(Color(1, 0.55, 0.15), 1.0, 3.0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.60, 0)
	light.light_color = Color(1, 0.60, 0.25)
	light.light_energy = 1.3
	light.omni_range = 4.5
	light.shadow_enabled = false
	_torch.add_child(light)


func add_bed_at(pos: Vector3, rot_y: float = 0.0) -> Node3D:
	# Cama de folhas num local qualquer: regista a posição para
	# bed_built() e para o Dormir das missões (cama mais próxima).
	# A rotação roda o nó inteiro (visuais + colisão).
	var body := StaticBody3D.new()
	body.name = "CamaFolhas"
	body.position = pos
	body.rotation.y = rot_y
	_main.add_child(body)
	_box(body, Vector3(0, 0.11, 0), Vector3(1.9, 0.22, 0.72), _mat(Color(0.25, 0.55, 0.25)))
	_box(body, Vector3(-0.6, 0.29, 0), Vector3(0.55, 0.14, 0.55), _mat(Color(0.55, 0.75, 0.40)))
	_box(body, Vector3(0.35, 0.27, 0), Vector3(1.0, 0.10, 0.62), _mat(Color(0.18, 0.45, 0.20)))
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.9, 0.30, 0.72)
	shape.shape = box_shape
	shape.position = Vector3(0, 0.15, 0)
	body.add_child(shape)
	_bed_built = true
	_bed_positions.append(pos)
	_bed_bodies.append(body)
	return body


func _build_bed() -> void:
	# Cama original, dentro do abrigo, encostada à parede dos
	# fundos (z -2.55): a entrada (sul, z -1.15) fica livre.
	add_bed_at(Vector3(3, 1.0, -2.30))


func _panel_style() -> StyleBoxFlat:
	# PainelEscuro do TemaBase (preto 0.45, raio 10, margens 12/8).
	return IlhaGohud.estilo_box("PainelEscuro", "panel") as StyleBoxFlat


func _build_hud(canvas: CanvasLayer) -> void:
	# Contadores — uma fila de chips pequenos e redondos, cada um
	# com o ÍCONE DESENHADO do recurso (tronco, folha, pedra,
	# sucata, cristal roxo) e só o número: lê-se de relance, sem
	# texto e sem quadrados coloridos. Por baixo do chip da
	# ferramenta equipada fica a barra fina de durabilidade.
	var panel := PanelContainer.new()
	panel.name = "RecursosHUD"
	_hud_panel = panel
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = 84.0
	# Largura 450 (era 484): o conteúdo máximo medido pede 427
	# (fila 403 + margens 12+12: 5 contadores a "99" + picareta
	# equipada) — sobram 23 px de folga, sem cortar nada e sem
	# invadir o centro do ecrã. Um offset_right de 427 espremeria
	# a fila em 16 px, porque 403 é o mínimo da fila, não do painel.
	panel.offset_right = 466.0
	panel.offset_bottom = 128.0
	var pill := IlhaGohud.hud_panel_style(20, 0.88)
	pill.content_margin_left = 12.0
	pill.content_margin_right = 12.0
	# Margens 3 (eram 4): o GoBar da durabilidade tem altura mínima
	# maior que o ProgressBar antigo e a cápsula crescia 2 px —
	# com 3 px a cápsula volta aos 44 px de antes.
	pill.content_margin_top = 3.0
	pill.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", pill)
	canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	for rtype in ["madeira", "folhas", "pedra", "sucata", "minerio"]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		var ic := Control.new()
		ic.custom_minimum_size = Vector2(24, 24)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(ic)
		ThemedButtons._draw_icon(ic, rtype, Vector2(0, 0), 24.0)
		_counter_icons[rtype] = ic
		var lab := Label.new()
		lab.add_theme_font_size_override("font_size", 20)
		lab.add_theme_color_override("font_color", Color(1, 1, 1))
		item.add_child(lab)
		row.add_child(item)
		_counter_labels[rtype] = lab
	_update_counters()
	# Chip da ferramenta equipada: ícone da ferramenta (ou da
	# tocha, ou a mão quando não há nada) + nome curto, com a
	# barra fina de durabilidade por baixo. Sem ferramenta, "Mãos".
	var tool_chip := VBoxContainer.new()
	tool_chip.add_theme_constant_override("separation", 1)
	row.add_child(tool_chip)
	var tool_top := HBoxContainer.new()
	tool_top.add_theme_constant_override("separation", 4)
	tool_chip.add_child(tool_top)
	_tool_icon_wrap = Control.new()
	_tool_icon_wrap.custom_minimum_size = Vector2(24, 24)
	_tool_icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tool_icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tool_top.add_child(_tool_icon_wrap)
	_tool_name_label = Label.new()
	_tool_name_label.text = "Mãos"
	_tool_name_label.add_theme_font_size_override("font_size", 20)
	_tool_name_label.add_theme_color_override("font_color", Color(1, 1, 1))
	tool_top.add_child(_tool_name_label)
	_tool_bar = GoBar.new()
	_tool_bar.label_text = ""
	_tool_bar.readout = GoBar.Readout.NONE
	_tool_bar.thickness = 5
	_tool_bar.segments = 0
	_tool_bar.ink = Color(0.45, 0.75, 0.30)
	_tool_bar.custom_minimum_size = Vector2(76, 6)
	tool_chip.add_child(_tool_bar)
	_update_tool_hud()
	# Botão Coletar (canto inferior direito, centro do arco).
	# Botão circular do guia (96 px, principal): o toque simula
	# a ação "interagir" do InputMap e a tecla E dispara a mesma
	# ação — o jogo ouve a ação em _unhandled_input, sem sinal
	# "pressed" (sem duplo disparo). A posição vem do arco
	# (layout_action_buttons, a partir do viewport real) — os
	# offsets aqui são só um ponto de partida para o _ready.
	_collect_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_collect_btn.name = "BotaoColetar"
	_collect_btn.text = ""
	_collect_btn.tooltip_text = "Coletar"
	_collect_btn.focus_mode = Control.FOCUS_NONE
	_collect_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_collect_btn.custom_minimum_size = Vector2(96, 96)
	_collect_btn.icone_nome = "coletar"
	_collect_btn.acao_input = &"interagir"
	_collect_btn.add_theme_font_size_override("font_size", 24)
	_collect_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_collect_btn.offset_left = -140.0
	_collect_btn.offset_top = -140.0
	_collect_btn.offset_right = -44.0
	_collect_btn.offset_bottom = -44.0
	_collect_btn.visible = false
	canvas.add_child(_collect_btn)
	# Botão Criar (no arco, à esquerda do Coletar).
	_craft_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_craft_btn.name = "BotaoCriar"
	_craft_btn.text = ""
	_craft_btn.tooltip_text = "Criar (Caderno)"
	_craft_btn.focus_mode = Control.FOCUS_NONE
	_craft_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_craft_btn.custom_minimum_size = Vector2(68, 68)
	_craft_btn.icone_nome = "criar"
	_craft_btn.acao_input = &"criar"
	_craft_btn.add_theme_font_size_override("font_size", 24)
	_craft_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_craft_btn.offset_left = -274.0
	_craft_btn.offset_top = -178.0
	_craft_btn.offset_right = -206.0
	_craft_btn.offset_bottom = -110.0
	_craft_btn.visible = false
	canvas.add_child(_craft_btn)
	# Mensagem curta no fundo, ao centro, acima do joystick —
	# nunca por cima dos contadores nem do objetivo. Pílula de
	# madeira escura com rebordo dourado, como o resto do HUD.
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "MensagemFundo"
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_left = -320.0
	_toast_panel.offset_right = 320.0
	_toast_panel.offset_top = -150.0
	_toast_panel.offset_bottom = -110.0
	var toast_style := IlhaGohud.hud_panel_style(18, 0.88)
	toast_style.content_margin_left = 16.0
	toast_style.content_margin_right = 16.0
	toast_style.content_margin_top = 4.0
	toast_style.content_margin_bottom = 4.0
	_toast_panel.add_theme_stylebox_override("panel", toast_style)
	_toast_panel.modulate = Color(1, 1, 1, 0)
	canvas.add_child(_toast_panel)
	_toast = Label.new()
	_toast.name = "Mensagem"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_theme_color_override("font_color", Color(1, 1, 1))
	_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_toast.add_theme_constant_override("shadow_offset_x", 2)
	_toast.add_theme_constant_override("shadow_offset_y", 2)
	_toast_panel.add_child(_toast)
	_build_craft_panel(canvas)


func _build_craft_panel(canvas: CanvasLayer) -> void:
	# CADERNO DE CRIAÇÃO (substitui a lista escura): capa de
	# madeira com lombada cosida, páginas de papel cor de areia,
	# cada item com o seu DESENHO — toca-se no desenho para criar.
	# Várias folhas, poucas receitas por folha: Ferramentas (4),
	# Fogo e luz (3), Abrigo (2), Reparar (até 4). Folha
	# criável: cores vivas; sem ingredientes: desenho apagado e
	# o ingrediente em falta a vermelho, com "Falta:" — tocar
	# mostra o que falta em vez de criar. Vira-se a folha com os
	# botões de madeira, com as setas do teclado ou com um gesto
	# (arrastar para o lado sobre o papel).
	_panel_root = CenterContainer.new()
	_panel_root.name = "PainelCrafting"
	_panel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.visible = false
	canvas.add_child(_panel_root)
	var cover := PanelContainer.new()
	cover.custom_minimum_size = Vector2(980, 660)
	_nb_cover = cover
	var cover_style := IlhaGohud.estilo_box("CapaCaderno", "panel")
	cover.add_theme_stylebox_override("panel", cover_style)
	_panel_root.add_child(cover)
	var book := HBoxContainer.new()
	book.add_theme_constant_override("separation", 0)
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(book)
	# Lombada cosida: faixa de madeira escura com pontos de linha.
	var spine := ColorRect.new()
	spine.color = Color(0.24, 0.15, 0.08)
	spine.custom_minimum_size = Vector2(26, 0)
	spine.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(spine)
	for i in 7:
		var stitch := ColorRect.new()
		stitch.color = Color(0.93, 0.86, 0.68)
		stitch.position = Vector2(10, 40.0 + float(i) * 80.0)
		stitch.size = Vector2(6, 14)
		stitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spine.add_child(stitch)
	# Página de papel.
	var paper := PanelContainer.new()
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var paper_style := IlhaGohud.estilo_box("PapelCaderno", "panel")
	paper.add_theme_stylebox_override("panel", paper_style)
	paper.gui_input.connect(_on_nb_gui_input)
	book.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(v)
	# Cabeçalho: título do caderno + nome da folha.
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 12)
	v.add_child(header)
	var title := Label.new()
	title.text = "Caderno de criação"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.25, 0.16, 0.08))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title)
	_nb_page_title = Label.new()
	_nb_page_title.text = "Ferramentas"
	_nb_page_title.add_theme_font_size_override("font_size", 22)
	_nb_page_title.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
	_nb_page_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_page_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_nb_page_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nb_page_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_nb_page_title)
	var sub := Label.new()
	sub.text = "Toca no desenho para criar — perto da fogueira, o jogo continua a correr"
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sub)
	_nb_grid = GridContainer.new()
	_nb_grid.columns = 2
	_nb_grid.add_theme_constant_override("h_separation", 12)
	_nb_grid.add_theme_constant_override("v_separation", 12)
	_nb_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_nb_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_nb_grid)
	for pi in NOTEBOOK_PAGES.size():
		var page: Dictionary = NOTEBOOK_PAGES[pi]
		for entry in (page["entries"] as Array):
			_nb_build_card(entry, pi)
	# Folha Reparar vazia: explica-se em vez de ficar em branco.
	_nb_info_label = Label.new()
	_nb_info_label.text = "Nenhuma ferramenta gasta — quando uma ferramenta ficar com a durabilidade abaixo de 100, aparece aqui para reparar (2 Madeira + 1 Minério)."
	_nb_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nb_info_label.add_theme_font_size_override("font_size", 17)
	_nb_info_label.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
	_nb_info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nb_info_label.visible = false
	v.add_child(_nb_info_label)
	# Navegação: folha anterior / indicador / próxima folha.
	var nav := HBoxContainer.new()
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_theme_constant_override("separation", 12)
	v.add_child(nav)
	_nb_prev_btn = _nb_nav_button("< Folha anterior")
	_nb_prev_btn.pressed.connect(_nb_prev_page)
	nav.add_child(_nb_prev_btn)
	_nb_page_label = Label.new()
	_nb_page_label.text = "Folha 1 de 4"
	_nb_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nb_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nb_page_label.add_theme_font_size_override("font_size", 19)
	_nb_page_label.add_theme_color_override("font_color", Color(0.25, 0.16, 0.08))
	_nb_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nb_page_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_child(_nb_page_label)
	_nb_next_btn = _nb_nav_button("Próxima folha >")
	_nb_next_btn.pressed.connect(_nb_next_page)
	nav.add_child(_nb_next_btn)
	# Rodapé: Fechar.
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_constant_override("separation", 12)
	v.add_child(footer)
	var hint := Label.new()
	hint.text = "Arrasta o papel para o lado para virar a folha"
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(hint)
	var close_btn := Button.new()
	close_btn.text = "Fechar"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(180, 56)
	close_btn.add_theme_font_size_override("font_size", 20)
	ThemedButtons.style_button(close_btn, "dark", "cancelar")
	close_btn.pressed.connect(close_crafting)
	footer.add_child(close_btn)
	# A mensagem (toast) fica por cima do caderno: sem isto, o
	# "Falta: ..." ao tocar num desenho sem ingredientes ficava
	# escondido atrás do painel (o toast foi criado antes dele).
	if _toast_panel != null:
		canvas.move_child(_toast_panel, canvas.get_child_count() - 1)
	_nb_set_page(0)


func _nb_nav_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(240, 56)
	btn.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "disabled"]:
		btn.add_theme_stylebox_override(state, IlhaGohud.estilo_box("BotaoNavegacao", state))
	btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	btn.add_theme_color_override("font_disabled_color", Color(0.85, 0.82, 0.75))
	return btn


func _nb_textura(parent: Control, tex: Texture2D) -> TextureRect:
	# Ilustração do caderno em textura 256 px, centrada com
	# margem de 8 px dentro do quadrado de papel (110 px).
	var tr := TextureRect.new()
	tr.texture = tex
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 8.0
	tr.offset_top = 8.0
	tr.offset_right = -8.0
	tr.offset_bottom = -8.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)
	return tr


func _nb_rect(parent: Control, pos: Vector2, size: Vector2, color: Color, rot: float = 0.0) -> ColorRect:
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


func _nb_draw_tool(c: Control, tid: String) -> void:
	# Desenho grande da ferramenta (110 px), no estilo dos ícones
	# desenhados do inventário e dos botões temáticos, para se
	# tocar no desenho para criar. Textura primeiro (256 px):
	# sem textura, cai no desenho por código abaixo.
	var tex := ThemedButtons._textura_para(tid)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 8.0
		tr.offset_top = 8.0
		tr.offset_right = -8.0
		tr.offset_bottom = -8.0
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(tr)
		return
	match tid:
		"machado":
			_nb_rect(c, Vector2(48, 26), Vector2(14, 76), Color(0.45, 0.30, 0.16))
			_nb_rect(c, Vector2(20, 10), Vector2(66, 26), Color(0.80, 0.82, 0.86))
			_nb_rect(c, Vector2(80, 10), Vector2(14, 26), Color(0.50, 0.52, 0.57))
		"picareta":
			_nb_rect(c, Vector2(48, 26), Vector2(14, 76), Color(0.45, 0.30, 0.16))
			_nb_rect(c, Vector2(12, 10), Vector2(86, 16), Color(0.80, 0.82, 0.86))
			_nb_rect(c, Vector2(8, 22), Vector2(14, 18), Color(0.50, 0.52, 0.57), 0.5)
			_nb_rect(c, Vector2(88, 22), Vector2(14, 18), Color(0.50, 0.52, 0.57), -0.5)
		"facao":
			_nb_rect(c, Vector2(48, 66), Vector2(14, 38), Color(0.45, 0.30, 0.16))
			_nb_rect(c, Vector2(48, 8), Vector2(14, 60), Color(0.80, 0.82, 0.86))
			_nb_rect(c, Vector2(48, 8), Vector2(14, 16), Color(0.50, 0.52, 0.57))
		"pa":
			_nb_rect(c, Vector2(48, 8), Vector2(14, 62), Color(0.45, 0.30, 0.16))
			_nb_rect(c, Vector2(34, 68), Vector2(42, 32), Color(0.50, 0.52, 0.57))
			_nb_rect(c, Vector2(40, 92), Vector2(30, 10), Color(0.80, 0.82, 0.86))


func _nb_icon(kind: String) -> Control:
	# Ilustração desenhada à mão (retângulos de cor, sem fotos nem
	# assets copiados), sobre um quadrado de papel mais claro.
	var c := Control.new()
	c.custom_minimum_size = Vector2(110, 110)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0.98, 0.94, 0.82)
	bg.position = Vector2(0, 0)
	bg.size = Vector2(110, 110)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bg)
	if kind.begins_with("repair:"):
		_nb_draw_tool(c, kind.trim_prefix("repair:"))
		# Selo "+" verde: reparar.
		_nb_rect(c, Vector2(78, 78), Vector2(26, 26), Color(0.20, 0.72, 0.30))
		_nb_rect(c, Vector2(89, 82), Vector2(4, 18), Color(1, 1, 1))
		_nb_rect(c, Vector2(82, 89), Vector2(18, 4), Color(1, 1, 1))
		return c
	match kind:
		"machado", "picareta", "facao", "pa":
			_nb_draw_tool(c, kind)
		"tocha":
			# Textura primeiro (chama 3D); sem ela, o desenho.
			var tex_tocha := ThemedButtons._textura_para("tocha")
			if tex_tocha != null:
				_nb_textura(c, tex_tocha)
			else:
				_nb_rect(c, Vector2(48, 56), Vector2(14, 48), Color(0.45, 0.30, 0.16))
				_nb_rect(c, Vector2(36, 8), Vector2(38, 54), Color(1.0, 0.55, 0.15))
				_nb_rect(c, Vector2(46, 24), Vector2(18, 34), Color(1.0, 0.85, 0.35))
		"fogueira":
			# Textura primeiro (chama 3D); sem ela, o desenho.
			var tex_fogo := ThemedButtons._textura_para("fogueira")
			if tex_fogo != null:
				_nb_textura(c, tex_fogo)
			else:
				_nb_rect(c, Vector2(14, 88), Vector2(20, 14), Color(0.45, 0.47, 0.52))
				_nb_rect(c, Vector2(45, 92), Vector2(20, 14), Color(0.45, 0.47, 0.52))
				_nb_rect(c, Vector2(76, 88), Vector2(20, 14), Color(0.45, 0.47, 0.52))
				_nb_rect(c, Vector2(38, 30), Vector2(34, 62), Color(1.0, 0.55, 0.15))
				_nb_rect(c, Vector2(47, 48), Vector2(16, 40), Color(1.0, 0.85, 0.35))
				_nb_rect(c, Vector2(28, 78), Vector2(54, 10), Color(0.45, 0.30, 0.16), 0.15)
		"cama":
			_nb_rect(c, Vector2(8, 62), Vector2(94, 26), Color(0.25, 0.55, 0.25))
			_nb_rect(c, Vector2(12, 48), Vector2(30, 18), Color(0.55, 0.75, 0.40))
			_nb_rect(c, Vector2(46, 66), Vector2(50, 18), Color(0.18, 0.45, 0.20))
		"abrigo":
			_nb_rect(c, Vector2(20, 56), Vector2(10, 48), Color(0.42, 0.28, 0.14))
			_nb_rect(c, Vector2(80, 56), Vector2(10, 48), Color(0.42, 0.28, 0.14))
			_nb_rect(c, Vector2(30, 58), Vector2(50, 44), Color(0.58, 0.40, 0.20))
			_nb_rect(c, Vector2(6, 30), Vector2(56, 16), Color(0.32, 0.58, 0.18), -0.28)
			_nb_rect(c, Vector2(48, 30), Vector2(56, 16), Color(0.24, 0.48, 0.14), 0.28)
		_:
			_nb_rect(c, Vector2(30, 30), Vector2(50, 50), Color(0.32, 0.58, 0.18))
	return c


func _nb_entry_info(entry: Dictionary) -> Dictionary:
	# Nome, descrição, custo e ícone de uma entrada do caderno.
	# Os custos são OS MESMOS de sempre (placement.gd/tools.gd/
	# RECIPES) — aqui só se lêem, nunca se redefinem.
	var kind: String = entry["kind"]
	var id: String = entry["id"]
	match kind:
		"tool":
			if _tools != null:
				return {"name": _tools.get_tool_name(id), "desc": _tools.get_tool_desc(id), "cost": _tools.get_tool_cost(id), "icon": id}
			return {"name": id.capitalize(), "desc": "", "cost": {}, "icon": id}
		"recipe":
			var r := _recipe(id)
			return {"name": String(r.get("name", id)), "desc": String(r.get("desc", "")), "cost": (r.get("cost", {}) as Dictionary).duplicate(), "icon": id}
		"build":
			var bcost: Dictionary = _placement.get_cost(id) if _placement != null else {}
			if id == "fogueira":
				if bcost.is_empty():
					bcost = {"madeira": 3, "pedra": 2}
				return {"name": "Fogueira", "desc": "Nova fogueira com luz, para posicionar (máx. 2 extra)", "cost": bcost, "icon": "fogueira"}
			if bcost.is_empty():
				bcost = {"madeira": 6, "folhas": 4}
			return {"name": "Abrigo", "desc": "Novo abrigo com telhado de folhas, para posicionar", "cost": bcost, "icon": "abrigo"}
		"repair":
			var tname := id.capitalize()
			if _tools != null:
				tname = _tools.get_tool_name(id)
			var rcost: Dictionary = _tools.get_repair_cost() if _tools != null else {"madeira": 2, "minerio": 1}
			return {"name": "Reparar %s" % tname, "desc": "Repõe a durabilidade para 100", "cost": rcost, "icon": "repair:" + id}
	return {"name": id, "desc": "", "cost": {}, "icon": id}


func _nb_build_card(entry: Dictionary, page: int) -> void:
	# Um cartão do caderno: o CARTÃO TODO é o botão — tocar no
	# desenho cria (ver _on_nb_card_pressed). Os filhos têm
	# mouse_filter IGNORE para o toque chegar ao botão.
	var info := _nb_entry_info(entry)
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = Vector2(436, 190)
	for state in ["normal", "hover", "pressed", "disabled"]:
		card.add_theme_stylebox_override(state, IlhaGohud.estilo_box("CartaoCaderno", state))
	card.pressed.connect(_on_nb_card_pressed.bind(entry))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12.0
	h.offset_top = 10.0
	h.offset_right = -12.0
	h.offset_bottom = -10.0
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	var icon := _nb_icon(String(info["icon"]))
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	h.add_child(v)
	var name_lab := Label.new()
	name_lab.text = String(info["name"])
	name_lab.add_theme_font_size_override("font_size", 21)
	name_lab.add_theme_color_override("font_color", Color(0.25, 0.16, 0.08))
	name_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_lab)
	var desc_lab := Label.new()
	desc_lab.text = String(info["desc"])
	desc_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lab.add_theme_font_size_override("font_size", 15)
	desc_lab.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
	desc_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(desc_lab)
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_theme_constant_override("separation", 10)
	v.add_child(cost_row)
	var cost_labels := {}
	for k in (info["cost"] as Dictionary):
		cost_labels[k] = _nb_cost_chip(cost_row, k, int((info["cost"] as Dictionary)[k]))
	var state_lab := Label.new()
	state_lab.add_theme_font_size_override("font_size", 15)
	state_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(state_lab)
	_nb_grid.add_child(card)
	_nb_cards.append({"entry": entry, "page": page, "card": card, "content": h, "name_lab": name_lab, "desc_lab": desc_lab, "cost_row": cost_row, "state_label": state_lab, "cost_labels": cost_labels, "info": info})


func _nb_cost_chip(cost_row: HBoxContainer, key: String, need: int) -> Label:
	# Um ingrediente do custo: ponto colorido + "2 Madeira".
	var chip := HBoxContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_constant_override("separation", 4)
	var dot := ColorRect.new()
	dot.color = TYPE_COLORS[key]
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(dot)
	var cl := Label.new()
	cl.text = "%d %s" % [need, String(TYPE_NAMES[key])]
	cl.add_theme_font_size_override("font_size", 16)
	cl.add_theme_color_override("font_color", Color(0.25, 0.16, 0.08))
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(cl)
	cost_row.add_child(chip)
	return cl


func _nb_refresh_info() -> void:
	# A informação dos cartões (nome/descrição/custo) lê-se das
	# ferramentas e do posicionamento — que só ficam ligados
	# DEPOIS de o caderno ser construído (ver main.gd: setup e
	# só depois set_tools/set_placement). Sem este refresco, os
	# cartões das ferramentas ficavam sem descrição nem custo
	# (a informação vazia do momento da construção ficava em cache).
	if _nb_cards.is_empty():
		return
	for c in _nb_cards:
		var info := _nb_entry_info(c["entry"])
		c["info"] = info
		(c["name_lab"] as Label).text = String(info["name"])
		(c["desc_lab"] as Label).text = String(info["desc"])
		var cost_row: HBoxContainer = c["cost_row"]
		for child in cost_row.get_children():
			child.free()
		var new_labels := {}
		for k in (info["cost"] as Dictionary):
			new_labels[k] = _nb_cost_chip(cost_row, k, int((info["cost"] as Dictionary)[k]))
		c["cost_labels"] = new_labels
	_update_notebook()


func _nb_entry_state(entry: Dictionary) -> Dictionary:
	# Estado de uma entrada do caderno: "ok" (criável, cores
	# vivas), "missing" (falta ingrediente, desenho apagado),
	# "owned" (já se tem / nível máximo) ou "hidden" (reparar
	# sem nada para reparar — o cartão esconde-se).
	var kind: String = entry["kind"]
	var id: String = entry["id"]
	match kind:
		"tool":
			if _tools == null:
				return {"state": "owned", "note": "", "missing": ""}
			if _tools.has_tool(id):
				return {"state": "owned", "note": "Já tens · durabilidade %d" % _tools.get_durability(id), "missing": ""}
			var cost: Dictionary = _tools.get_tool_cost(id)
			if not can_afford(cost):
				return {"state": "missing", "note": "Falta: " + _missing_for_cost(cost), "missing": _missing_for_cost(cost)}
			return {"state": "ok", "note": "Toca no desenho para criar", "missing": ""}
		"recipe":
			if id == "tocha" and _has_torch:
				return {"state": "owned", "note": "Já tens uma tocha", "missing": ""}
			if id == "fogueira" and _fire_level >= FIRE_MAX_LEVEL:
				return {"state": "owned", "note": "Nível máximo (Nv 3)", "missing": ""}
			if id == "fogueira" and not has_real_fire():
				# 6C: sem fogueira real acesa, não há o que tornar
				# mais forte — o cartão fica esbatido com o motivo.
				return {"state": "missing", "note": "Precisas de uma fogueira acesa", "missing": "fogueira"}
			if id == "cama" and _bed_built:
				return {"state": "owned", "note": "Já construída — só há uma cama", "missing": ""}
			var recipe := _recipe(id)
			if not _can_craft(id):
				return {"state": "missing", "note": "Falta: " + _missing_string(recipe), "missing": _missing_string(recipe)}
			return {"state": "ok", "note": "Toca no desenho para criar", "missing": ""}
		"build":
			if id == "fogueira" and _placement != null and _placement.get_placed_count("fogueira") >= 2:
				return {"state": "owned", "note": "Máx. 2 fogueiras extra", "missing": ""}
			var bcost: Dictionary = _placement.get_cost(id) if _placement != null else {}
			if bcost.is_empty():
				return {"state": "owned", "note": "", "missing": ""}
			if not can_afford(bcost):
				return {"state": "missing", "note": "Falta: " + _missing_for_cost(bcost), "missing": _missing_for_cost(bcost)}
			return {"state": "ok", "note": "Toca no desenho para posicionar", "missing": ""}
		"repair":
			if _tools == null or not _tools.has_tool(id):
				return {"state": "hidden", "note": "", "missing": ""}
			var dur: int = _tools.get_durability(id)
			if dur >= 100:
				return {"state": "hidden", "note": "", "missing": ""}
			var rcost: Dictionary = _tools.get_repair_cost()
			if not can_afford(rcost):
				return {"state": "missing", "note": "Falta: " + _missing_for_cost(rcost), "missing": _missing_for_cost(rcost)}
			return {"state": "ok", "note": "Toca no desenho para reparar (%d)" % dur, "missing": ""}
	return {"state": "owned", "note": "", "missing": ""}


func _on_nb_card_pressed(entry: Dictionary) -> void:
	# Tocar no desenho cria. Sem ingredientes, diz o que falta
	# em vez de criar em silêncio; já tendo o item, diz-se isso.
	var st := _nb_entry_state(entry)
	var state: String = st["state"]
	if state == "hidden":
		return
	if state == "missing":
		play_sound("error")
		_show_toast("Falta: " + String(st["missing"]))
		return
	if state == "owned":
		_show_toast(String(st["note"]))
		return
	var kind: String = entry["kind"]
	var id: String = entry["id"]
	match kind:
		"tool":
			_on_tool_pressed(id)
		"recipe":
			_on_recipe_pressed(id)
		"build":
			_on_build_pressed(id)
		"repair":
			_on_repair_pressed(id)
	_update_recipe_buttons()


func _update_notebook() -> void:
	# Refresca os cartões da folha actual: criável / em falta /
	# já se tem / escondido (reparar), com o ingrediente em falta
	# a vermelho em cada cartão.
	if _nb_grid == null:
		return
	var any_repair_visible := false
	for c in _nb_cards:
		var card: Button = c["card"]
		if int(c["page"]) != _nb_page:
			card.visible = false
			continue
		var st := _nb_entry_state(c["entry"])
		var state: String = st["state"]
		if state == "hidden":
			card.visible = false
			continue
		card.visible = true
		if String((c["entry"] as Dictionary)["kind"]) == "repair":
			any_repair_visible = true
		var content: Control = c["content"]
		var slab: Label = c["state_label"]
		slab.text = String(st["note"])
		if state == "ok":
			content.modulate = Color(1, 1, 1, 1)
			slab.add_theme_color_override("font_color", Color(0.16, 0.45, 0.18))
		elif state == "missing":
			content.modulate = Color(1, 1, 1, 0.62)
			slab.add_theme_color_override("font_color", Color(0.80, 0.20, 0.15))
		else:
			content.modulate = Color(1, 1, 1, 0.75)
			slab.add_theme_color_override("font_color", Color(0.48, 0.36, 0.20))
		var info: Dictionary = c["info"]
		for k in (info["cost"] as Dictionary):
			var cl: Label = (c["cost_labels"] as Dictionary)[k]
			var need: int = int((info["cost"] as Dictionary)[k])
			var have: int = int(_inventory.get(k, 0))
			cl.add_theme_color_override("font_color", Color(0.80, 0.20, 0.15) if have < need else Color(0.25, 0.16, 0.08))
	# Folha Reparar sem nada para reparar: explica-se em vez de
	# ficar uma página vazia.
	if _nb_info_label != null:
		_nb_info_label.visible = _nb_page == NOTEBOOK_PAGES.size() - 1 and not any_repair_visible


func _nb_set_page(i: int) -> void:
	var old := _nb_page
	_nb_page = clampi(i, 0, NOTEBOOK_PAGES.size() - 1)
	if _nb_page != old:
		play_sound("page")
	if _nb_page_title != null:
		_nb_page_title.text = String(NOTEBOOK_PAGES[_nb_page]["title"])
	if _nb_page_label != null:
		_nb_page_label.text = "Folha %d de %d" % [_nb_page + 1, NOTEBOOK_PAGES.size()]
	if _nb_prev_btn != null:
		_nb_prev_btn.disabled = _nb_page == 0
	if _nb_next_btn != null:
		_nb_next_btn.disabled = _nb_page == NOTEBOOK_PAGES.size() - 1
	_update_notebook()


func _nb_next_page() -> void:
	if _nb_page < NOTEBOOK_PAGES.size() - 1:
		_nb_set_page(_nb_page + 1)


func _nb_prev_page() -> void:
	if _nb_page > 0:
		_nb_set_page(_nb_page - 1)


func get_notebook_page() -> int:
	return _nb_page


func get_notebook_page_count() -> int:
	return NOTEBOOK_PAGES.size()


func get_notebook_card_count(page: int) -> int:
	var n := 0
	for c in _nb_cards:
		if int(c["page"]) == page and (c["card"] as Button).visible:
			n += 1
	return n


func _on_nb_gui_input(event: InputEvent) -> void:
	# Virar a folha com um gesto: arrastar o papel para o lado.
	# (Os cartões são botões e consomem os seus próprios toques;
	# o gesto só dispara no papel vazio entre eles.)
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_nb_swipe_from = mb.position
				_nb_swiping = true
			elif _nb_swiping:
				_nb_swiping = false
				var dx := mb.position.x - _nb_swipe_from.x
				if dx < -70.0:
					_nb_next_page()
				elif dx > 70.0:
					_nb_prev_page()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_nb_swipe_from = st.position
			_nb_swiping = true
		elif _nb_swiping:
			_nb_swiping = false
			var dx2 := st.position.x - _nb_swipe_from.x
			if dx2 < -70.0:
				_nb_next_page()
			elif dx2 > 70.0:
				_nb_prev_page()


func _update_counters() -> void:
	# Chips: só o número, o ponto colorido já diz o recurso.
	for rtype in _counter_labels:
		var lab: Label = _counter_labels[rtype]
		lab.text = "%d" % int(_inventory[rtype])


func _update_tool_hud() -> void:
	# Barra de durabilidade da ferramenta equipada no HUD (GoBar)
	# + o ícone da ferramenta/tocha/mão (grupo 1).
	if _tool_name_label == null or _tool_bar == null:
		return
	var eq := get_equipped_tool()
	# Ícone: a ferramenta equipada, a tocha (sem ferramenta, ela
	# está na mão direita) ou a mão (sem nada nas mãos).
	var icon_kind := eq
	if icon_kind == "":
		icon_kind = "tocha" if _has_torch else "coletar"
	if _tool_icon_wrap != null and icon_kind != _tool_icon_kind:
		_tool_icon_kind = icon_kind
		for child in _tool_icon_wrap.get_children():
			child.queue_free()
		ThemedButtons._draw_icon(_tool_icon_wrap, icon_kind, Vector2(0, 0), 24.0)
	if eq == "":
		_tool_name_label.text = "Tocha" if _has_torch else "Mãos"
		_tool_bar.set_values(0.0, 100.0, false)
		_tool_bar.alert = false
		_tool_dur_prev = -1
	elif _tools != null:
		_tool_name_label.text = String(_tools.get_tool_name(eq))
		var dur: int = _tools.get_durability(eq)
		# Queda brusca (golpe): o GoBar mostra o flash de dano.
		if _tool_dur_prev >= 0 and dur < _tool_dur_prev:
			_tool_bar.hit(float(_tool_dur_prev - dur) / 100.0)
		_tool_dur_prev = dur
		_tool_bar.set_values(float(dur), 100.0)
		# Alerta (pulso vermelho) com a durabilidade baixa.
		_tool_bar.alert = dur > 0 and dur <= 25


func layout_action_buttons(m: Vector4) -> void:
	# Coletar/Criar no ARCO de ações (IlhaGohud.arc_centers):
	# Coletar é o centro do arco, Criar fica à esquerda dele.
	# Posições a partir do tamanho real do viewport + área
	# segura — os offsets fixos de 1280x720 não chegavam ao
	# ecrã largo do telemóvel. Chamado por apply_safe_area e
	# a cada redimensionar (via Main._apply_safe_area).
	if _collect_btn == null or _craft_btn == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centers: Dictionary = IlhaGohud.arc_centers(vp, m)
	IlhaGohud.place_arc_button(_collect_btn, centers["coletar"], vp)
	IlhaGohud.place_arc_button(_craft_btn, centers["criar"], vp)


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: cápsula de recursos (canto superior
	# esquerdo) e aviso (fundo, ao centro) por shift_edge; os
	# botões Coletar/Criar vão pelo arco, que já inclui as
	# margens (ver layout_action_buttons) — sem shift por cima.
	IlhaGohud.shift_edge(_hud_panel, "top_left", m)
	layout_action_buttons(m)
	IlhaGohud.shift_edge(_toast_panel, "bottom_center", m)


func _show_toast(text: String) -> void:
	_toast.text = text
	if _toast_panel != null:
		_toast_panel.modulate = Color(1, 1, 1, 1)
	_toast_timer = 2.5


func _horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func get_nearest_node_distance() -> float:
	# Distância horizontal ao nó coletável mais perto (999 sem
	# nenhum no raio de coleta). O livro_templo.gd usa isto para
	# o "interagir" ir para o alvo mais perto: nunca coletar um
	# recurso e ler o livro no mesmo toque.
	var n := _nearest_node()
	if n.is_empty():
		return 999.0
	return _horizontal_dist(_nino.position, n["pos"])


func _nearest_node() -> Dictionary:
	var best := {}
	var best_d := COLLECT_RADIUS
	for n in _nodes:
		if not bool(n["active"]):
			continue
		var d := _horizontal_dist(_nino.position, n["pos"])
		if d < best_d:
			best_d = d
			best = n
	return best


func _near_fire() -> bool:
	# 6C: o crafting abre SÓ perto de uma fogueira REAL colocada
	# ou junto aos destroços do avião (onde o jogador começa e
	# constrói a primeira fogueira). A posição herdada _fire_pos
	# (15,5) é um ponto vazio — já não conta.
	if _placement != null and _placement.has_method("get_fire_positions"):
		for fp in _placement.get_fire_positions():
			if _horizontal_dist(_nino.position, fp) <= CRAFT_RADIUS:
				return true
	return _horizontal_dist(_nino.position, WRECKAGE_POS) <= CRAFT_RADIUS


# ---------- dureza e ferramentas ----------

func _required_tool(rtype: String) -> String:
	# Ferramenta OBRIGATÓRIA para o nó: sem ela, nem um golpe.
	if rtype == "rocha":
		return "picareta"
	if rtype == "areia":
		return "pa"
	return ""


func _hits_needed(rtype: String, tool: String) -> int:
	# Golpes para coletar o nó, com a ferramenta equipada (ou à mão).
	match rtype:
		"madeira", "palmeira", "coqueiro":
			return 1 if tool == "machado" else 2
		"folhas":
			return 1
		"pedra", "rocha_praia":
			return 2 if tool == "picareta" else 3
		"sucata":
			return 2 if tool == "picareta" else 3
		"rocha":
			return 3
		"areia":
			return 2
	return 1


func _swing_kind_for(rtype: String, tool: String) -> String:
	# Animação do golpe: a da ferramenta, ou o pegar à mão.
	if tool != "":
		return tool
	return "mao"


func collect_nearest() -> bool:
	# A deitar/acordar/a colocar não se coleta; durante o golpe
	# anterior também não (um golpe de cada vez).
	if _nino != null and _nino.has_method("is_busy") and _nino.is_busy():
		return false
	if _nino != null and _nino.has_method("is_swinging") and _nino.is_swinging():
		return false
	var n := _nearest_node()
	if n.is_empty():
		return false
	var rtype: String = n["type"]
	var tool := get_equipped_tool()
	# Nós que exigem ferramenta: à mão, nem um golpe — avisa.
	var req := _required_tool(rtype)
	if req != "" and tool != req:
		if req == "picareta":
			_show_toast("Precisas de uma picareta para a rocha dura")
		else:
			_show_toast("Precisas de uma pá para escavar a areia")
		return false
	# Golpe: animação da ferramenta (ou pegar, à mão) + abanão do
	# nó + gasto de durabilidade. O progresso vê-se no botão
	# Coletar ("Coletar (1/2)") e no abanão do nó.
	var kind := _swing_kind_for(rtype, tool)
	if kind == "mao":
		if _nino != null and _nino.has_method("play_pickup"):
			_nino.play_pickup()
	else:
		if _nino != null and _nino.has_method("play_swing"):
			_nino.play_swing(kind)
	if tool != "" and _tools != null:
		_tools.use_hit()
	n["hits"] = int(n["hits"]) + 1
	var visual: Node3D = n["visual"]
	visual.rotation.z = 0.12
	var needed: int = _hits_needed(rtype, tool)
	if int(n["hits"]) < needed:
		play_sound("hit")
		_show_toast("%s %d/%d" % [String(TYPE_NAMES[rtype]), int(n["hits"]), needed])
		return true
	# Nó completo: some, como antes (sem respawn), e dá os recursos.
	# A rocha dura dá 2 Pedra + 1 Minério; o monte de areia dá
	# 1 Pedra e, de 2 em 2 escavações, +1 Sucata; o facão dá +1
	# folha de 2 em 2 cortes.
	n["active"] = false
	n["dying"] = 0.30
	(n["shape"] as CollisionShape3D).set_deferred("disabled", true)
	visual.rotation.z = 0.0
	match rtype:
		"palmeira", "coqueiro":
			# Tronco vira madeira, copa vira folhas.
			_inventory["madeira"] = int(_inventory["madeira"]) + 2
			_inventory["folhas"] = int(_inventory["folhas"]) + 2
			_show_toast("+2 Madeira, +2 Folhas")
		"rocha_praia":
			_inventory["pedra"] = int(_inventory["pedra"]) + 2
			_show_toast("+2 Pedra")
		"rocha":
			_inventory["pedra"] = int(_inventory["pedra"]) + 2
			_inventory["minerio"] = int(_inventory["minerio"]) + 1
			_show_toast("+2 Pedra, +1 Minério")
		"areia":
			_inventory["pedra"] = int(_inventory["pedra"]) + 1
			_dig_count += 1
			if _dig_count % 2 == 0:
				_inventory["sucata"] = int(_inventory["sucata"]) + 1
				_show_toast("+1 Pedra, +1 Sucata")
			else:
				_show_toast("+1 Pedra")
		"folhas":
			_inventory["folhas"] = int(_inventory["folhas"]) + 1
			if tool == "facao" and _tools != null and _tools.get_facao_bonus():
				_inventory["folhas"] = int(_inventory["folhas"]) + 1
				_show_toast("+2 Folhas")
			else:
				_show_toast("+1 Folhas")
		_:
			_inventory[rtype] = int(_inventory[rtype]) + 1
			_show_toast("+1 " + String(TYPE_NAMES[rtype]))
	_total_collected += 1
	play_sound("collect")
	vibrate(50)
	_update_counters()
	return true


func _recipe(rid: String) -> Dictionary:
	for r in RECIPES:
		if String(r["id"]) == rid:
			return r
	return {}


func _cost_string(recipe: Dictionary) -> String:
	var parts: Array = []
	for k in (recipe["cost"] as Dictionary):
		parts.append("%d %s" % [int((recipe["cost"] as Dictionary)[k]), String(TYPE_NAMES[k])])
	return " + ".join(parts)


func _missing_string(recipe: Dictionary) -> String:
	var parts: Array = []
	for k in (recipe["cost"] as Dictionary):
		var need: int = int((recipe["cost"] as Dictionary)[k])
		var have: int = int(_inventory[k])
		if have < need:
			parts.append("%d %s" % [need - have, String(TYPE_NAMES[k])])
	return ", ".join(parts)


func _can_craft(rid: String) -> bool:
	var recipe := _recipe(rid)
	if recipe.is_empty():
		return false
	if rid == "tocha" and _has_torch:
		return false
	if rid == "cama" and _bed_built:
		return false
	if rid == "fogueira" and _fire_level >= FIRE_MAX_LEVEL:
		return false
	if rid == "fogueira" and not has_real_fire():
		# 6C: "Fogueira mais forte" só faz sentido com uma
		# fogueira REAL acesa — sem ela, a receita fica
		# indisponível (o caderno mostra-a esbatida).
		return false
	for k in (recipe["cost"] as Dictionary):
		if int(_inventory[k]) < int((recipe["cost"] as Dictionary)[k]):
			return false
	return true


func try_craft(rid: String) -> bool:
	if not _can_craft(rid):
		return false
	# A cama é POSICIONÁVEL: não se constrói logo no abrigo —
	# entra-se no modo de posicionamento e os recursos só são
	# gastos ao Confirmar o local (placement.gd).
	if rid == "cama" and _placement != null:
		close_crafting()
		var ok: bool = _placement.start_build("cama")
		_update_recipe_buttons()
		return ok
	var recipe := _recipe(rid)
	for k in (recipe["cost"] as Dictionary):
		_inventory[k] = int(_inventory[k]) - int((recipe["cost"] as Dictionary)[k])
	match rid:
		"tocha":
			_has_torch = true
			_torch.visible = true
			if _nino != null and _nino.has_method("set_torch_equipped"):
				_nino.set_torch_equipped(true)
			_show_toast("Tocha criada! Luz contigo à noite")
		"fogueira":
			_fire_level += 1
			if _main != null and _main.has_method("set_fire_level"):
				_main.set_fire_level(_fire_level)
			_show_toast("Fogueira mais forte! Nv %d" % _fire_level)
		"cama":
			_bed_built = true
			_build_bed()
			_show_toast("Abrigo pronto para a noite")
	play_sound("craft")
	_update_counters()
	_update_recipe_buttons()
	return true


func _missing_for_cost(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		var need: int = int(cost[k])
		var have: int = int(_inventory[k])
		if have < need:
			parts.append("%d %s" % [need - have, String(TYPE_NAMES[k])])
	return ", ".join(parts)


func _on_build_pressed(kind: String) -> void:
	if _placement == null:
		return
	close_crafting()
	_placement.start_build(kind)


func _on_tool_pressed(tid: String) -> void:
	if _tools == null:
		return
	if _tools.has_tool(tid):
		_show_toast("Já tens %s — equipa-o na Mochila" % String(_tools.get_tool_name(tid)))
		return
	if _tools.craft_tool(tid):
		_update_recipe_buttons()


func _on_repair_pressed(tid: String) -> void:
	if _tools == null:
		return
	if _tools.repair(tid):
		_update_recipe_buttons()


func _update_recipe_buttons() -> void:
	# Actualiza os cartões do caderno (o painel antigo de lista
	# foi substituído — ver _build_craft_panel). Chamado sempre
	# que o inventário, as ferramentas ou a fogueira mudam.
	_update_notebook()


func open_crafting() -> void:
	if _inventory_open:
		return
	if _nino != null and _nino.has_method("is_busy") and _nino.is_busy():
		return
	if not _near_fire():
		return
	_update_recipe_buttons()
	_panel_root.visible = true
	if _nb_cover != null:
		IlhaGohud.panel_open_tween(_nb_cover)


func close_crafting() -> void:
	if not _panel_root.visible:
		return
	if _nb_cover != null:
		IlhaGohud.panel_close_tween(_nb_cover, _panel_root)
	else:
		_panel_root.visible = false


func is_crafting_open() -> bool:
	return _panel_root.visible


func _on_recipe_pressed(rid: String) -> void:
	# Se a cama já foi construída, diz-se isso em vez de o botão
	# (desativado) não fazer nada em silêncio.
	if rid == "cama" and _bed_built:
		_show_toast("Cama já construída — só há uma cama")
		return
	try_craft(rid)


func _unhandled_input(event: InputEvent) -> void:
	# A posicionar: as teclas E/Esc são do placement.gd — não
	# se coleta nem se abre o crafting durante o posicionamento.
	# Com o inventário aberto: E/C não coletam nem criam.
	# Um só caminho: a ação do InputMap — o toque no botão
	# circular simula-a (botao_circular.gd) e o teclado
	# dispara-a; os dois chegam aqui uma só vez cada.
	if _placing or _inventory_open:
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_action_pressed("interagir"):
		collect_nearest()
	elif event.is_action_pressed("criar"):
		if _panel_root.visible:
			close_crafting()
		elif _near_fire():
			open_crafting()
	elif event.is_action_pressed("cancelar"):
		close_crafting()
	elif event is InputEventKey and _panel_root.visible:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_LEFT:
			# Virar a folha com as setas (o movimento está
			# bloqueado com o caderno aberto, ver main.gd).
			_nb_prev_page()
		elif k.pressed and not k.echo and k.keycode == KEY_RIGHT:
			_nb_next_page()


func _update_nodes(delta: float) -> void:
	for n in _nodes:
		var visual: Node3D = n["visual"]
		if float(n["dying"]) > 0.0:
			n["dying"] = float(n["dying"]) - delta
			var f: float = maxf(float(n["dying"]) / 0.30, 0.01)
			visual.scale = Vector3.ONE * f
			if float(n["dying"]) <= 0.0:
				(n["body"] as Node3D).visible = false
				# SEM respawn: o nó fica coletado a sessão toda.
		elif bool(n["active"]):
			visual.position.y = 0.10 + sin(_time * 2.0 + float(n["phase"])) * 0.06
			var p: float = 1.0 + sin(_time * 2.0 + float(n["phase"])) * 0.03
			visual.scale = Vector3(p, p, p)
			# Abanão do golpe: volta devagar a 0 depois do golpe.
			visual.rotation.z = lerpf(visual.rotation.z, 0.0, delta * 4.0)
		# Nó inativo (coletado): não faz nada — não volta.


func _process(delta: float) -> void:
	_time += delta
	_update_nodes(delta)
	# A tocha fica sempre vertical no mundo: compensa a rotação do
	# braço que a segura (direito, ou esquerdo quando há ferramenta
	# na direita) a cada quadro.
	if _torch != null and _torch.visible and _nino != null:
		var arm: Node3D = _torch.get_parent() as Node3D
		if arm != null:
			_torch.rotation.x = -arm.rotation.x
	# Botões de contexto: Coletar só com um nó perto, Criar só
	# perto da fogueira. Não tapam o joystick (canto inferior esquerdo).
	# A posicionar, com o inventário aberto ou com o CADERNO
	# aberto: escondem-se (o caderno, com 980 px, tapa parte do
	# canto inferior direito — antes ficavam meio escondidos atrás
	# dele; o movimento também está bloqueado nessa altura).
	# Os chips de recursos também se escondem com o caderno aberto:
	# o caderno tapa-lhes a metade direita e mostra o custo em
	# cada cartão (com o que falta a vermelho), por isso não fazem
	# falta enquanto ele está aberto.
	if _hud_panel != null:
		_hud_panel.visible = not _panel_root.visible
	var near := _nearest_node()
	var fainting: bool = _main != null and _main.has_method("is_fainting") and bool(_main.is_fainting())
	_collect_btn.visible = not _placing and not _inventory_open and not _panel_root.visible and not fainting and not near.is_empty()
	# Botão Coletar é circular e só com ícone: NÃO se lhe põe
	# texto (o Button desenhava "Coletar" por cima do ícone da
	# mão). O progresso do golpe já aparece no toast
	# ("Folhas 1/2", em collect_nearest).
	_craft_btn.visible = not _placing and not _inventory_open and not _panel_root.visible and not fainting and _near_fire()
	# Mensagem some devagar (o fade é na pílula, não no texto).
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_panel != null:
			if _toast_timer <= 0.0:
				_toast_panel.modulate = Color(1, 1, 1, 0)
			elif _toast_timer < 0.5:
				_toast_panel.modulate = Color(1, 1, 1, _toast_timer * 2.0)
