extends Node3D
## Ferramentas funcionais — Ilha de Aurora.
## 4 ferramentas, cada uma com a sua animação (ver nino.gd
## play_swing), a sua malha 3D na mão direita do Nino e a sua
## durabilidade (100). Cada golpe gasta durabilidade; a 0 a
## ferramenta parte-se e desaparece. Reparar custa 2 Madeira +
## 1 Minério e repõe 100 (só ferramentas que ainda se têm).
## Regra das mãos: a ferramenta equipada vai para a mão DIREITA;
## se a tocha também existir, ela passa para a mão ESQUERDA
## (braço esquerdo levantado a segurá-la); sem ferramenta, a
## tocha volta à mão direita. A ferramenta segura-se COMO A TOCHA:
## o braço direito fica levantado (-1,0 rad, ver nino.gd) e o cabo
## fica VERTICAL no mundo (a rotação do braço é compensada a cada
## quadro em _process), com a cabeça bem acima e à frente da mão —
## nunca a pender ao longo do antebraço (era assim que se lia como
## "grudada"). Durante o golpe a compensação desliga-se e a
## ferramenta desce com o braço; ao acabar o golpe volta à vertical.
## Equipar/desequipar faz-se na Mochila (inventory.gd); a
## ferramenta equipada é a que conta para a dureza dos nós
## (ver resources.gd). Sem combate — só coleta.

const TOOL_DEFS := {
	"machado": {
		"name": "Machado", "cost": {"madeira": 2, "pedra": 2},
		"dur_cost": 5,
		"desc": "Machado — derruba palmeiras e coqueiros em 3 golpes (só com ele). Troncos caídos: 1 golpe.",
	},
	"picareta": {
		"name": "Picareta", "cost": {"madeira": 3, "pedra": 3},
		"dur_cost": 6,
		"desc": "Picareta — parte rochas em 3 golpes e extrai o minério da rocha dura em 5 (só com ela).",
	},
	"facao": {
		"name": "Facão", "cost": {"madeira": 2, "sucata": 1},
		"dur_cost": 4,
		"desc": "Facão — corta folhas com um golpe lateral. De 2 em 2 cortes, +1 folha.",
	},
	"pa": {
		"name": "Pá", "cost": {"madeira": 2, "pedra": 1},
		"dur_cost": 5,
		"desc": "Pá — escava os montes de areia da praia sul.",
	},
}
const REPAIR_COST := {"madeira": 2, "minerio": 1}
const TOOL_ORDER: Array = ["machado", "picareta", "facao", "pa"]

var _nino: Node3D = null
var _resources: Node = null
var _owned := {}  # id -> durabilidade (0..100)
var _equipped := ""
var _meshes := {}  # id -> Node3D (na mão direita)
var _facao_leaf_count := 0


func setup(nino: Node3D, resources_node: Node) -> void:
	_nino = nino
	_resources = resources_node
	for tid in TOOL_ORDER:
		_meshes[tid] = _build_tool_mesh(tid)


func get_tool_ids() -> Array:
	return TOOL_ORDER.duplicate()


func get_tool_def(tid: String) -> Dictionary:
	return TOOL_DEFS.get(tid, {})


func get_tool_name(tid: String) -> String:
	var d: Dictionary = TOOL_DEFS.get(tid, {})
	return String(d.get("name", tid))


func get_tool_cost(tid: String) -> Dictionary:
	var d: Dictionary = TOOL_DEFS.get(tid, {})
	return (d.get("cost", {}) as Dictionary).duplicate()


func get_tool_desc(tid: String) -> String:
	var d: Dictionary = TOOL_DEFS.get(tid, {})
	return String(d.get("desc", ""))


func get_repair_cost() -> Dictionary:
	return REPAIR_COST.duplicate()


func has_tool(tid: String) -> bool:
	return _owned.has(tid)


func get_durability(tid: String) -> int:
	return int(_owned.get(tid, 0))


func get_equipped() -> String:
	return _equipped


func get_owned_ids() -> Array:
	var out: Array = []
	for tid in TOOL_ORDER:
		if _owned.has(tid):
			out.append(tid)
	return out


func get_facao_bonus() -> bool:
	# Facão: de 2 em 2 cortes de folhas, +1 folha extra.
	_facao_leaf_count += 1
	return _facao_leaf_count % 2 == 0


func craft_tool(tid: String) -> bool:
	if _owned.has(tid):
		return false
	if _resources == null:
		return false
	var cost: Dictionary = get_tool_cost(tid)
	if not _resources.can_afford(cost):
		return false
	_resources.spend(cost)
	_owned[tid] = 100
	_resources.show_toast("%s criado! Equipa-o na Mochila" % get_tool_name(tid))
	_resources.refresh_tool_ui()
	return true


func equip(tid: String) -> bool:
	if not _owned.has(tid):
		return false
	if _equipped == tid:
		return true
	unequip()
	_equipped = tid
	(_meshes[tid] as Node3D).visible = true
	if _resources != null and _resources.has_method("play_sound"):
		_resources.play_sound("equip")
	if _nino != null and _nino.has_method("set_tool_equipped"):
		_nino.set_tool_equipped(true)
	# Tocha para a mão esquerda (se existir).
	if _resources != null and _resources.is_torch_equipped():
		_resources.move_torch_to_left()
		if _nino != null and _nino.has_method("set_torch_left"):
			_nino.set_torch_left(true)
	_resources.refresh_tool_ui()
	return true


func unequip() -> void:
	if _equipped == "":
		return
	(_meshes[_equipped] as Node3D).visible = false
	_equipped = ""
	if _nino != null and _nino.has_method("set_tool_equipped"):
		_nino.set_tool_equipped(false)
	# Tocha volta à mão direita.
	if _resources != null and _resources.is_torch_equipped():
		_resources.move_torch_to_right()
		if _nino != null and _nino.has_method("set_torch_left"):
			_nino.set_torch_left(false)
	_resources.refresh_tool_ui()


func use_hit() -> bool:
	# Um golpe com a ferramenta equipada: gasta durabilidade.
	# Devolve false se a ferramenta se partiu neste golpe.
	if _equipped == "":
		return true
	var cost: int = int((TOOL_DEFS[_equipped] as Dictionary)["dur_cost"])
	var antes := int(_owned[_equipped])
	_owned[_equipped] = antes - cost
	if int(_owned[_equipped]) <= 0:
		var name: String = get_tool_name(_equipped)
		_owned.erase(_equipped)
		unequip()
		if _resources != null:
			_resources.play_sound("break")
			_resources.vibrate(120)
			_resources.show_toast("O %s partiu-se!" % name.to_lower())
		return false
	# Aviso antes da quebra: ao cruzar 20, diz quantos golpes
	# restam e como reparar, em vez de a ferramenta sumir sem
	# preparação. Só uma vez por cruzamento.
	if antes > 20 and int(_owned[_equipped]) <= 20 \
			and _resources != null:
		var golpes := int(ceil(float(_owned[_equipped]) / float(cost)))
		var reparo := "repara no Livro (2 Madeira + 1 Minério)"
		if not _resources.can_afford(REPAIR_COST):
			reparo = _resources.texto_falta_com_fonte(REPAIR_COST)
		_resources.show_toast("%s quase a partir: %d golpes. %s" % [
			get_tool_name(_equipped), golpes, reparo])
	_resources.refresh_tool_ui()
	return true


func repair(tid: String) -> bool:
	# Reparar uma ferramenta que se tem e está gasta (<100):
	# 2 Madeira + 1 Minério, repõe 100.
	if not _owned.has(tid):
		return false
	if int(_owned[tid]) >= 100:
		return false
	if _resources == null or not _resources.can_afford(REPAIR_COST):
		return false
	_resources.spend(REPAIR_COST)
	_owned[tid] = 100
	_resources.show_toast("%s reparado!" % get_tool_name(tid))
	_resources.refresh_tool_ui()
	return true


func debug_set_durability(tid: String, v: int) -> void:
	if _owned.has(tid):
		_owned[tid] = v
		_resources.refresh_tool_ui()


func get_tool_node(tid: String) -> Node3D:
	return _meshes.get(tid, null)


func get_save_data() -> Dictionary:
	return {"owned": _owned.duplicate(), "equipped": _equipped}


func apply_save_data(d: Dictionary) -> void:
	if d.is_empty():
		return
	unequip()
	_owned.clear()
	var owned: Dictionary = d.get("owned", {})
	for k in owned:
		if String(k) in TOOL_ORDER:
			_owned[String(k)] = clampi(int(owned[k]), 1, 100)
	var eq := String(d.get("equipped", ""))
	if eq != "" and _owned.has(eq):
		equip(eq)
	if _resources != null:
		_resources.refresh_tool_ui()


func _process(delta: float) -> void:
	# SEGURAR COMO A TOCHA: a ferramenta fica com o cabo VERTICAL
	# no mundo enquanto está segurada — compensa-se a rotação do
	# braço levantado (-1,0 rad) com +1,0 rad na ferramenta, como
	# a tocha (ver resources.gd _process). Durante o golpe a
	# compensação desliga-se (a ferramenta segue o braço e desce
	# com o golpe) e volta devagar ao acabar o golpe. Sem isto, o
	# cabo ficava a 57° ao longo do antebraço e lia-se como grudado.
	if _nino == null or _equipped == "":
		return
	var tool: Node3D = _meshes.get(_equipped, null)
	if tool == null:
		return
	var arm: Node3D = _nino.get_node_or_null("BracoDireito") as Node3D
	if arm == null:
		return
	var swinging := _nino.has_method("is_swinging") and bool(_nino.is_swinging())
	var target := 0.0 if swinging else -arm.rotation.x
	tool.rotation.x = lerpf(tool.rotation.x, target, minf(delta * 12.0, 1.0))


func _mat(color: Color, roughness: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _box(parent: Node, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.material = mat
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.rotation = rot
	parent.add_child(mesh)
	return mesh


func _build_tool_mesh(tid: String) -> Node3D:
	# Malha da ferramenta na mão direita (pivô BracoDireito — a
	# mão está em y -0.55): fica À FRENTE da mão, NÃO no eixo do
	# braço. AUDITORIA (foto do Marcelo, 09:13): o machado estava
	# DENTRO do braço — o cabo, a z 0,10, passava pelo antebraço
	# (que vai de z -0,13 a +0,13 e de y -0,52 a -0,18) e a cabeça
	# também o tocava. Agora o nó fica a z 0,22: o cabo (meia
	# espessura 0,045) fica com a face de trás a z 0,175, ou seja
	# 0,045 à frente do antebraço e 0,055 à frente da mão — lê-se
	# como segurado na palma, sem atravessar nada. O cabo é mais
	# curto e o seu centro fica na mão (y -0,55 no braço), para o
	# punho não subir para dentro do antebraço. Escondida até equipar.
	var arm: Node3D = _nino.get_node("BracoDireito")
	var tool := Node3D.new()
	tool.name = "Ferramenta" + get_tool_name(tid)
	tool.position = Vector3(0, -0.62, 0.22)
	tool.visible = false
	arm.add_child(tool)
	var wood := _mat(Color(0.50, 0.33, 0.17))
	var metal := _mat(Color(0.80, 0.82, 0.86), 0.35)
	var metal_dark := _mat(Color(0.50, 0.52, 0.57), 0.55)
	match tid:
		"machado":
			# CABEÇA GRANDE e legível à distância isométrica (era
			# 0,34 x 0,16, cinzenta e pequena, e na foto do
			# telemóvel nem se lia como machado): lâmina larga
			# 0,48 x 0,24, cinzenta-clara com gume escuro em cunha
			# e contrapeso atrás; cabo castanho mais grosso (0,10)
			# e mais comprido, com a cabeça bem acima da mão.
			_box(tool, Vector3(0, 0.08, 0), Vector3(0.10, 0.52, 0.10), wood)
			_box(tool, Vector3(0.12, 0.40, 0), Vector3(0.48, 0.24, 0.09), metal)
			_box(tool, Vector3(0.34, 0.40, 0), Vector3(0.12, 0.28, 0.09), metal_dark)
			_box(tool, Vector3(-0.14, 0.40, 0), Vector3(0.10, 0.16, 0.09), metal_dark)
		"picareta":
			_box(tool, Vector3(0, 0.07, 0), Vector3(0.09, 0.45, 0.09), wood)
			_box(tool, Vector3(0, 0.38, 0), Vector3(0.42, 0.10, 0.08), metal)
			_box(tool, Vector3(-0.22, 0.32, 0), Vector3(0.10, 0.14, 0.08), metal, Vector3(0, 0, 0.5))
			_box(tool, Vector3(0.22, 0.32, 0), Vector3(0.10, 0.14, 0.08), metal, Vector3(0, 0, -0.5))
		"facao":
			# Lâmina mais fina em z (0,14): com o nó a z 0,22 a
			# face de trás fica a 0,15, à frente do antebraço (0,13).
			_box(tool, Vector3(0, 0.07, 0), Vector3(0.09, 0.30, 0.09), wood)
			_box(tool, Vector3(0, 0.42, 0), Vector3(0.07, 0.55, 0.14), metal)
			_box(tool, Vector3(0, 0.66, 0), Vector3(0.07, 0.10, 0.14), metal_dark)
		"pa":
			_box(tool, Vector3(0, 0.07, 0), Vector3(0.09, 0.50, 0.09), wood)
			_box(tool, Vector3(0, -0.34, 0), Vector3(0.24, 0.28, 0.06), metal_dark)
			_box(tool, Vector3(0, -0.50, 0), Vector3(0.18, 0.10, 0.06), metal)
	return tool
