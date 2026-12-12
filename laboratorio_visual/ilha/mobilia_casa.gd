extends Node3D
## Mobília dentro da casa modular (laboratório) — cama de
## folhas e baú simples dentro da casa 3x3 do protótipo de
## construção modular, mais uma fogueira de teste. Pedido do
## Marcelo (2026-12-12): "É possível colocar coisas dentro da
## casa como baú, cama e outras coisas?" -> "Testa no
## laboratório: cama e baú dentro da casa".
##
## O que este módulo testa (produção intocada):
## - CAMA: a cama REAL de produção (resources.add_bed_at)
##   posicionada sobre o chão de madeira (topo y=1,06). O
##   fantasma funciona com o telhado esmaecido; o Dormir das
##   missões encontra a cama (cama mais próxima) e o Nino
##   deita nela dentro de casa. NOTA medida: nino.gd usa
##   SLEEP_Y absoluto (1,23, pensado para cama a y=1,0); sobre
##   o chão a cama sobe 6 cm e o corpo fica ~5 cm dentro do
##   colchão — em produção, SLEEP_Y deve virar bed_pos.y+0,23.
## - BAÚ: peça nova em código (caixa de madeira, tampa com
##   pivô, fecho dourado), posicionável sobre o chão ou no
##   terreno lá fora. Interagir perto abre a tampa e uma UI
##   de armazenamento na linguagem da Mochila (grade de
##   ícones, toque move a pilha mochila <-> baú). Capacidade
##   proposta: 12 espaços, pilhas até 99; só recursos
##   empilháveis por agora (ferramentas têm durabilidade —
##   decisão registada). Custo proposto: 4 madeira + 1 sucata.
## - FOGUEIRA dentro: validação sobre o chão e raio de calor
##   medido aqui; o warmth.gd de produção NÃO a conhece (só
##   fogueiras do placement.gd e abrigo colocado) — a
##   integração em produção regista posições de fogueira e o
##   retângulo da casa como abrigo. Medido na sonda: dentro
##   da casa fechada, sem tocha, o calor de produção CAI.
## - VALIDAÇÃO da mobília: pegada (AABB) toda sobre células
##   com chão (sem cavalgar a borda) OU toda em terra firme
##   lá fora; sem sobrepor outra mobília, paredes/porta
##   (arestas) nem o arco de abertura da porta (setor de
##   0,76 m a partir da dobradiça). Porta de 1 m não é
##   problema: o fantasma coloca antes ou depois das paredes,
##   não se carrega móvel pela porta.
## - SAVE: lista de mobília (tipo, posição, rotação) + conteúdo
##   dos baús; carregar não cobra.

const CHAO_TOPO := 1.06
const BAU_CAPACIDADE := 12       # espaços (pilhas)
const BAU_PILHA_MAX := 99
const RECURSOS: Array = ["madeira", "folhas", "pedra", "sucata", "minerio"]
const NOMES := {
	"madeira": "Madeira", "folhas": "Folhas", "pedra": "Pedra",
	"sucata": "Sucata", "minerio": "Minério",
}

const DEFS := {
	"cama": {
		"name": "Cama de folhas",
		"cost": {"madeira": 4, "folhas": 4},  # custo de produção
		"half": Vector2(0.95, 0.36),
	},
	"bau": {
		"name": "Baú",
		"cost": {"madeira": 4, "sucata": 1},  # proposta
		"half": Vector2(0.42, 0.32),  # cabe encostado a parede da celula
	},
	"fogueira": {
		"name": "Fogueira",
		"cost": {"madeira": 3, "pedra": 2},  # custo de produção
		"half": Vector2(0.40, 0.40),  # cabe no canto da celula
	},
}

var _construcao: Node3D = null
var _main: Node3D = null
var _nino: Node3D = null
var _resources: Node = null
var _canvas: CanvasLayer = null

var _moveis: Array = []  # {kind,pos,rot,node,conteudo,pivo,aberto}
var _mat_madeira: StandardMaterial3D
var _mat_madeira_esc: StandardMaterial3D
var _mat_dourado: StandardMaterial3D
var _mat_folha: StandardMaterial3D
var _fantasma_mat: StandardMaterial3D

var _a_posicionar := ""
var _fantasma: Node3D = null
var _fantasma_pos := Vector2.ZERO
var _fantasma_rot := 0  # 0 ou 90 graus
var _fantasma_valido := false
var _fantasma_motivo := ""
var _dica: Label = null

var _bau_aberto: Dictionary = {}
var _painel_bau: PanelContainer = null
var _grade_mochila: GridContainer = null
var _grade_bau: GridContainer = null
var _titulo_bau: Label = null


func _ready() -> void:
	_mat_madeira = _mat(Color(0.62, 0.42, 0.24))
	_mat_madeira_esc = _mat(Color(0.42, 0.27, 0.15))
	_mat_dourado = _mat(Color(0.92, 0.72, 0.30))
	_mat_folha = _mat(Color(0.25, 0.55, 0.25))
	_fantasma_mat = StandardMaterial3D.new()
	_fantasma_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fantasma_mat.emission_enabled = true
	_fantasma_mat.emission_energy_multiplier = 0.6
	_tingir_fantasma(true)


func setup(construcao: Node3D, main: Node3D) -> void:
	_construcao = construcao
	_main = main
	_nino = main.get_node("Nino") as Node3D
	_resources = main.get_node("Recursos")
	_canvas = main.get_node("CanvasLayer") as CanvasLayer
	_construcao.call("setup", _nino, _resources, _canvas)
	_dica = Label.new()
	_dica.name = "DicaMobilia"
	_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_dica.offset_left = -420.0
	_dica.offset_right = 420.0
	_dica.offset_top = 176.0
	_dica.offset_bottom = 212.0
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 20)
	_dica.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	_dica.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_dica.add_theme_constant_override("shadow_offset_x", 2)
	_dica.add_theme_constant_override("shadow_offset_y", 2)
	_dica.visible = false
	_canvas.add_child(_dica)
	_montar_painel_bau()


func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	return m


func construcao() -> Node3D:
	return _construcao


func custo(kind: String) -> Dictionary:
	if DEFS.has(kind):
		return (DEFS[kind]["cost"] as Dictionary).duplicate()
	return {}


func contagem(kind: String) -> int:
	var n := 0
	for m in _moveis:
		if String(m["kind"]) == kind:
			n += 1
	return n


# ---------- pegada / validação ----------

func _half(kind: String, rot: int) -> Vector2:
	var h: Vector2 = DEFS[kind]["half"]
	return Vector2(h.y, h.x) if rot == 90 else h


func _aabb(pos: Vector2, half: Vector2) -> Rect2:
	return Rect2(pos - half, half * 2.0)


func _sobre_chao(pos: Vector2, half: Vector2) -> int:
	# 2 = pegada toda sobre chão; 1 = parte sobre chão (cavalga
	# a borda); 0 = nada sobre chão (terreno lá fora).
	var pontos := [
		pos, pos + Vector2(-half.x, -half.y), pos + Vector2(half.x, -half.y),
		pos + Vector2(-half.x, half.y), pos + Vector2(half.x, half.y),
		pos + Vector2(-half.x, 0), pos + Vector2(half.x, 0),
		pos + Vector2(0, -half.y), pos + Vector2(0, half.y)]
	var dentro := 0
	for p in pontos:
		var celula := Vector2i(int(round(p.x)), int(round(p.y)))
		if bool(_construcao.call("tem_chao", celula)):
			dentro += 1
	if dentro == pontos.size():
		return 2
	return 1 if dentro > 0 else 0


func _arestas_paredes() -> Array:
	# AABB fina de cada parede/porta (segmento de 1 m na aresta).
	var lista: Array = []
	var paredes: Dictionary = _construcao.get("_paredes")
	for chave in paredes:
		var e: Dictionary = paredes[chave]
		var node := e["node"] as Node3D
		var horizontal := int(e["dir"]) == 0 or int(e["dir"]) == 1
		var half := Vector2(0.5, 0.09) if horizontal else Vector2(0.09, 0.5)
		lista.append(_aabb(Vector2(node.position.x, node.position.z), half))
	return lista


func _arco_porta() -> Array:
	# Setores de abertura das portas: dobradiça + raio da folha
	# (0,76) + ângulos fechado/aberto no plano XZ.
	var lista: Array = []
	var paredes: Dictionary = _construcao.get("_paredes")
	for chave in paredes:
		var e: Dictionary = paredes[chave]
		if String(e["kind"]) != "porta":
			continue
		var node := e["node"] as Node3D
		var pivo := e["pivo"] as Node3D
		if pivo == null:
			continue
		var dobradica := Vector2(
			node.position.x + pivo.position.x * cos(node.rotation.y)
				+ pivo.position.z * sin(node.rotation.y),
			node.position.z - pivo.position.x * sin(node.rotation.y)
				+ pivo.position.z * cos(node.rotation.y))
		# Folha local +X; abrir roda rotation.y até 1,85 (para -Z
		# local). Ângulos no plano (x, z) com atan2(z, x).
		var base := -node.rotation.y
		lista.append({"centro": dobradica, "raio": 0.80,
			"a0": base - 1.85, "a1": base})
	return lista


func _no_arco(p: Vector2, arco: Dictionary) -> bool:
	var d: Vector2 = p - (arco["centro"] as Vector2)
	if d.length() > float(arco["raio"]) or d.length() < 0.05:
		return false
	var ang := atan2(d.y, d.x)
	# Normaliza para perto do intervalo [a0, a1].
	while ang < float(arco["a0"]) - PI:
		ang += TAU
	while ang > float(arco["a1"]) + PI:
		ang -= TAU
	return ang >= float(arco["a0"]) - 0.05 and ang <= float(arco["a1"]) + 0.05


func validar_mobilia(kind: String, pos: Vector2, rot: int = 0,
		verificar_custo: bool = true) -> Dictionary:
	if not DEFS.has(kind):
		return {"ok": false, "motivo": "Peça desconhecida"}
	if verificar_custo and _resources != null \
			and not _resources.can_afford(custo(kind)):
		return {"ok": false, "motivo": "Faltam materiais"}
	var half := _half(kind, rot)
	var caixa := _aabb(pos, half)
	var sobre := _sobre_chao(pos, half)
	if sobre == 1:
		return {"ok": false,
			"motivo": "A mobília tem de caber toda no chão"}
	if sobre == 0:
		# Lá fora, no terreno: terra firme nos cantos.
		for p in [pos, pos + Vector2(-half.x, -half.y),
				pos + Vector2(half.x, half.y)]:
			if abs(p.x) > 27.0 or abs(p.y) > 27.0 \
					or not bool(_construcao.call("_is_land",
						int(round(p.x)), int(round(p.y)))):
				return {"ok": false, "motivo": "Precisa de terra firme"}
	for m in _moveis:
		var outra := _aabb(m["pos"], _half(String(m["kind"]), int(m["rot"])))
		if caixa.intersects(outra.grow(-0.02)):
			return {"ok": false, "motivo": "Já há mobília aqui"}
	for parede in _arestas_paredes():
		if caixa.intersects((parede as Rect2).grow(-0.01)):
			return {"ok": false, "motivo": "Encosta na parede"}
	for arco in _arco_porta():
		# Amostra a pegada: se algum ponto cai no arco da porta,
		# a folha bateria na mobília ao abrir.
		var x := caixa.position.x
		while x <= caixa.position.x + caixa.size.x + 0.001:
			var z := caixa.position.y
			while z <= caixa.position.y + caixa.size.y + 0.001:
				if _no_arco(Vector2(x, z), arco):
					return {"ok": false,
						"motivo": "Bloqueia a abertura da porta"}
				z += 0.1
			x += 0.1
	return {"ok": true, "motivo": "", "sobre_chao": sobre == 2}


# ---------- colocar / remover ----------

func colocar_mobilia(kind: String, pos: Vector2, rot: int = 0,
		cobrar: bool = true, conteudo: Dictionary = {}) -> bool:
	var v := validar_mobilia(kind, pos, rot, cobrar)
	if not bool(v["ok"]):
		if _resources != null:
			_resources.show_toast(String(v["motivo"]))
		return false
	if cobrar and _resources != null and not _resources.spend(custo(kind)):
		return false
	var sobre_chao := bool(v.get("sobre_chao", false))
	var y := CHAO_TOPO if sobre_chao else 1.0
	var node: Node3D
	var pivo: Node3D = null
	if kind == "cama":
		# A cama REAL de produção: Dormir/missões encontram-na.
		node = _resources.add_bed_at(Vector3(pos.x, y, pos.y),
			deg_to_rad(float(rot)))
	else:
		node = _montar_movel(kind, false)
		node.position = Vector3(pos.x, y, pos.y)
		node.rotation.y = deg_to_rad(float(rot))
		add_child(node)
		pivo = node.get_node_or_null("PivoTampa")
	_moveis.append({"kind": kind, "pos": pos, "rot": rot, "node": node,
		"conteudo": conteudo.duplicate(), "pivo": pivo, "aberto": false,
		"sobre_chao": sobre_chao})
	if _resources != null:
		_resources.play_sound("craft")
		_resources.show_toast("%s colocada!" % String(DEFS[kind]["name"])
			if kind == "cama" or kind == "fogueira" else "%s colocado!" % String(DEFS[kind]["name"]))
	return true


func remover_mobilia(kind: String, pos: Vector2) -> Dictionary:
	for i in range(_moveis.size()):
		var m: Dictionary = _moveis[i]
		if String(m["kind"]) == kind \
				and (m["pos"] as Vector2).distance_to(pos) < 0.3:
			if kind == "bau" and not (m["conteudo"] as Dictionary).is_empty():
				return {"ok": false, "motivo": "Esvazia o baú primeiro"}
			(m["node"] as Node3D).queue_free()
			_moveis.remove_at(i)
			if kind == "cama":
				# Laboratório: a única cama é a nossa.
				_resources.clear_beds()
			return {"ok": true, "motivo": ""}
	return {"ok": false, "motivo": "Não há essa mobília aqui"}


func limpar_mobilia() -> void:
	for m in _moveis:
		(m["node"] as Node3D).queue_free()
	_moveis.clear()
	_resources.clear_beds()
	_bau_aberto = {}
	if _painel_bau != null:
		_painel_bau.visible = false


func posicoes_fogueira() -> Array:
	var lista: Array = []
	for m in _moveis:
		if String(m["kind"]) == "fogueira":
			var p: Vector2 = m["pos"]
			lista.append(Vector3(p.x, CHAO_TOPO, p.y))
	return lista


# ---------- baú: conteúdo ----------

func _bau_em(pos: Vector2) -> Dictionary:
	for m in _moveis:
		if String(m["kind"]) == "bau" \
				and (m["pos"] as Vector2).distance_to(pos) < 0.3:
			return m
	return {}


func conteudo_bau(pos: Vector2) -> Dictionary:
	var bau := _bau_em(pos)
	return (bau["conteudo"] as Dictionary).duplicate() \
		if not bau.is_empty() else {}


func guardar_no_bau(pos: Vector2, item: String, qtd: int = -1) -> int:
	# Move da mochila para o baú; devolve quanto moveu de facto
	# (capacidade: 12 pilhas, 99 por pilha; só recursos).
	var bau := _bau_em(pos)
	if bau.is_empty() or not RECURSOS.has(item):
		return 0
	var inv: Dictionary = _resources.get_inventory()
	var disponivel := int(inv.get(item, 0))
	var quer := disponivel if qtd < 0 else mini(qtd, disponivel)
	var conteudo: Dictionary = bau["conteudo"]
	var atual := int(conteudo.get(item, 0))
	if atual == 0 and conteudo.size() >= BAU_CAPACIDADE:
		return 0
	var move := mini(quer, BAU_PILHA_MAX - atual)
	if move <= 0:
		return 0
	conteudo[item] = atual + move
	inv[item] = disponivel - move
	_resources.debug_set_inventory(inv)
	if _bau_aberto == bau:
		_refrescar_painel()
	return move


func pegar_do_bau(pos: Vector2, item: String, qtd: int = -1) -> int:
	var bau := _bau_em(pos)
	if bau.is_empty() or not RECURSOS.has(item):
		return 0
	var conteudo: Dictionary = bau["conteudo"]
	var atual := int(conteudo.get(item, 0))
	var move := atual if qtd < 0 else mini(qtd, atual)
	if move <= 0:
		return 0
	if move == atual:
		conteudo.erase(item)
	else:
		conteudo[item] = atual - move
	var inv: Dictionary = _resources.get_inventory()
	inv[item] = int(inv.get(item, 0)) + move
	_resources.debug_set_inventory(inv)
	if _bau_aberto == bau:
		_refrescar_painel()
	return move


func abrir_bau(pos: Vector2) -> bool:
	var bau := _bau_em(pos)
	if bau.is_empty():
		return false
	_bau_aberto = bau
	bau["aberto"] = true
	var pivo := bau["pivo"] as Node3D
	if pivo != null:
		var tween := create_tween()
		tween.tween_property(pivo, "rotation:x", -1.85, 0.4) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _resources != null:
		_resources.play_sound("click")
	_refrescar_painel()
	_painel_bau.visible = true
	return true


func fechar_bau() -> void:
	if not _bau_aberto.is_empty():
		_bau_aberto["aberto"] = false
		var pivo := _bau_aberto["pivo"] as Node3D
		if pivo != null:
			var tween := create_tween()
			tween.tween_property(pivo, "rotation:x", 0.0, 0.35) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_bau_aberto = {}
	if _painel_bau != null:
		_painel_bau.visible = false


func bau_aberto() -> bool:
	return not _bau_aberto.is_empty()


func _bau_mais_proximo() -> Dictionary:
	if _nino == null:
		return {}
	var melhor := {}
	var melhor_dist := 1.9
	for m in _moveis:
		if String(m["kind"]) != "bau":
			continue
		var p: Vector2 = m["pos"]
		var d := Vector2(p.x - _nino.position.x,
			p.y - _nino.position.z).length()
		if d < melhor_dist:
			melhor_dist = d
			melhor = m
	return melhor


# ---------- save ----------

func get_save_data() -> Dictionary:
	var lista: Array = []
	for m in _moveis:
		var p: Vector2 = m["pos"]
		lista.append({"kind": String(m["kind"]), "x": p.x, "z": p.y,
			"rot": int(m["rot"]),
			"conteudo": (m["conteudo"] as Dictionary).duplicate()})
	return {"mobilia": lista}


func apply_save_data(d: Dictionary) -> void:
	limpar_mobilia()
	for item in d.get("mobilia", []):
		colocar_mobilia(String(item["kind"]),
			Vector2(float(item["x"]), float(item["z"])),
			int(item.get("rot", 0)), false,
			(item.get("conteudo", {}) as Dictionary).duplicate())


# ---------- fantasma (mesmo padrão do placement.gd) ----------

func iniciar_fantasma(kind: String) -> bool:
	if not DEFS.has(kind) or _a_posicionar != "":
		return false
	_a_posicionar = kind
	_fantasma_rot = 0
	_fantasma = _montar_movel(kind, true)
	add_child(_fantasma)
	_atualizar_fantasma()
	return true


func cancelar_fantasma() -> void:
	if _fantasma != null:
		_fantasma.queue_free()
		_fantasma = null
	_a_posicionar = ""
	if _dica != null:
		_dica.visible = false


func confirmar_fantasma() -> bool:
	if _a_posicionar == "":
		return false
	if not _fantasma_valido:
		if _resources != null:
			_resources.show_toast(_fantasma_motivo)
		return false
	var ok := colocar_mobilia(_a_posicionar, _fantasma_pos, _fantasma_rot)
	if ok:
		cancelar_fantasma()
	return ok


func rodar_fantasma() -> void:
	if _a_posicionar == "":
		return
	_fantasma_rot = 90 - _fantasma_rot
	_atualizar_fantasma()


func fantasma_valido() -> bool:
	return _fantasma_valido


func fantasma_motivo() -> String:
	return _fantasma_motivo


func fantasma_pos() -> Vector2:
	return _fantasma_pos


func _tingir_fantasma(valido: bool) -> void:
	if valido:
		_fantasma_mat.albedo_color = Color(0.30, 0.90, 0.40, 0.5)
		_fantasma_mat.emission = Color(0.20, 0.70, 0.30)
	else:
		_fantasma_mat.albedo_color = Color(0.95, 0.25, 0.25, 0.5)
		_fantasma_mat.emission = Color(0.70, 0.15, 0.15)


func _atualizar_fantasma() -> void:
	if _fantasma == null or _nino == null:
		return
	var yaw: float = _nino.rotation.y
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var alvo := _nino.position + fwd * 2.0
	# Encaixa em meios-metros: a cama (1,9) encosta à parede
	# norte da 3x3 sem cavalgar o chão.
	_fantasma_pos = Vector2(round(alvo.x * 2.0) / 2.0,
		round(alvo.z * 2.0) / 2.0)
	var sobre := _sobre_chao(_fantasma_pos,
		_half(_a_posicionar, _fantasma_rot))
	_fantasma.position = Vector3(_fantasma_pos.x,
		CHAO_TOPO if sobre == 2 else 1.0, _fantasma_pos.y)
	_fantasma.rotation.y = deg_to_rad(float(_fantasma_rot))
	var v := validar_mobilia(_a_posicionar, _fantasma_pos, _fantasma_rot)
	_fantasma_valido = bool(v["ok"])
	_fantasma_motivo = String(v["motivo"])
	_tingir_fantasma(_fantasma_valido)
	if _dica != null:
		_dica.visible = true
		_dica.text = String(DEFS[_a_posicionar]["name"]) + (
			" — Confirmar (E) · Rodar (R) · Cancelar (Esc)"
			if _fantasma_valido else " — " + _fantasma_motivo)
		_dica.add_theme_color_override("font_color",
			Color(1.0, 0.96, 0.88) if _fantasma_valido
			else Color(1.0, 0.55, 0.45))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if _a_posicionar != "":
		if event.is_action_pressed("confirmar"):
			confirmar_fantasma()
		elif event.is_action_pressed("rotacionar"):
			rodar_fantasma()
		elif event.is_action_pressed("cancelar"):
			cancelar_fantasma()
	elif bau_aberto():
		if event.is_action_pressed("cancelar") \
				or event.is_action_pressed("interagir"):
			fechar_bau()
	elif event.is_action_pressed("interagir"):
		# Em produção: arbitragem pelo alvo mais perto (porta,
		# baú, livro, recursos), como o Livro da Luz.
		var bau := _bau_mais_proximo()
		if not bau.is_empty():
			abrir_bau(bau["pos"])


func _process(_delta: float) -> void:
	if _a_posicionar != "":
		_atualizar_fantasma()
	elif _dica != null and not bau_aberto():
		var bau := _bau_mais_proximo()
		if bau.is_empty():
			_dica.visible = false
		else:
			_dica.visible = true
			_dica.text = "E / toque: Abrir o baú"
			_dica.add_theme_color_override("font_color",
				Color(1.0, 0.96, 0.88))


# ---------- geometria ----------

func _caixa(pai: Node, pos: Vector3, tamanho: Vector3, mat: Material,
		colidir: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = tamanho
	box.material = mat
	mi.mesh = box
	mi.position = pos
	pai.add_child(mi)
	if colidir:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = tamanho
		forma.shape = caixa
		forma.position = pos
		pai.add_child(forma)
	return mi


func _montar_movel(kind: String, fantasma: bool) -> Node3D:
	var raiz := StaticBody3D.new() if not fantasma else Node3D.new()
	raiz.name = "Movel_" + kind
	var m1: Material = _fantasma_mat if fantasma else _mat_madeira
	var m2: Material = _fantasma_mat if fantasma else _mat_madeira_esc
	var md: Material = _fantasma_mat if fantasma else _mat_dourado
	match kind:
		"cama":
			# Espelho da cama real (resources.add_bed_at), para o
			# fantasma ler igual à peça colocada.
			var mf: Material = _fantasma_mat if fantasma else _mat_folha
			_caixa(raiz, Vector3(0, 0.11, 0), Vector3(1.9, 0.22, 0.72), mf)
			_caixa(raiz, Vector3(-0.6, 0.29, 0),
				Vector3(0.55, 0.14, 0.55), mf)
			_caixa(raiz, Vector3(0.35, 0.27, 0),
				Vector3(1.0, 0.10, 0.62), mf)
		"bau":
			# Caixa de tábuas com cintas escuras, tampa com pivô
			# atrás e fecho dourado à frente.
			_caixa(raiz, Vector3(0, 0.26, 0), Vector3(0.84, 0.52, 0.64),
				m1, not fantasma)
			for x in [-0.30, 0.30]:
				_caixa(raiz, Vector3(x, 0.27, 0),
					Vector3(0.1, 0.56, 0.68), m2)
			_caixa(raiz, Vector3(0, 0.05, 0), Vector3(0.88, 0.1, 0.68), m2)
			var pivo := Node3D.new()
			pivo.name = "PivoTampa"
			pivo.position = Vector3(0, 0.52, -0.32)
			raiz.add_child(pivo)
			_caixa(pivo, Vector3(0, 0.09, 0.32),
				Vector3(0.86, 0.18, 0.66), m1)
			for x in [-0.30, 0.30]:
				_caixa(pivo, Vector3(x, 0.10, 0.32),
					Vector3(0.1, 0.2, 0.68), m2)
			_caixa(raiz, Vector3(0, 0.48, 0.34), Vector3(0.16, 0.2, 0.05), md)
			_caixa(raiz, Vector3(0, 0.40, 0.35), Vector3(0.08, 0.1, 0.05), md)
		"fogueira":
			# Versão de laboratório: pedras em anel, troncos,
			# chama emissiva e luz (sem sombra, como produção).
			var mp: Material = _fantasma_mat if fantasma \
				else _mat(Color(0.45, 0.45, 0.48))
			for i in range(8):
				var ang := TAU * float(i) / 8.0
				_caixa(raiz, Vector3(cos(ang) * 0.30, 0.09, sin(ang) * 0.30),
					Vector3(0.18, 0.18, 0.18), mp, not fantasma)
			for i in range(3):
				var tronco := _caixa(raiz, Vector3(0, 0.08, 0),
					Vector3(0.62, 0.11, 0.13), m2)
				tronco.rotation.y = TAU * float(i) / 3.0
			var chama_mat := StandardMaterial3D.new()
			chama_mat.albedo_color = Color(1.0, 0.55, 0.15)
			chama_mat.emission_enabled = true
			chama_mat.emission = Color(1.0, 0.5, 0.12)
			chama_mat.emission_energy_multiplier = 2.2
			_caixa(raiz, Vector3(0, 0.34, 0), Vector3(0.3, 0.5, 0.3),
				_fantasma_mat if fantasma else chama_mat)
			if not fantasma:
				var luz := OmniLight3D.new()
				luz.position = Vector3(0, 0.7, 0)
				luz.light_color = Color(1.0, 0.6, 0.25)
				luz.light_energy = 1.4
				luz.omni_range = 7.0
				luz.shadow_enabled = false
				raiz.add_child(luz)
	if fantasma:
		for no in raiz.find_children("*", "MeshInstance3D", true, false):
			(no as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


# ---------- UI do baú (linguagem da Mochila) ----------

func _montar_painel_bau() -> void:
	_painel_bau = PanelContainer.new()
	_painel_bau.name = "PainelBau"
	_painel_bau.set_anchors_preset(Control.PRESET_CENTER)
	_painel_bau.offset_left = -430.0
	_painel_bau.offset_right = 430.0
	_painel_bau.offset_top = -250.0
	_painel_bau.offset_bottom = 250.0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.16, 0.12, 0.08, 0.95)
	estilo.border_color = Color(0.92, 0.72, 0.30)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(20)
	estilo.set_content_margin_all(20.0)
	_painel_bau.add_theme_stylebox_override("panel", estilo)
	_painel_bau.visible = false
	_canvas.add_child(_painel_bau)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	_painel_bau.add_child(coluna)
	_titulo_bau = Label.new()
	_titulo_bau.text = "Baú"
	_titulo_bau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo_bau.add_theme_font_size_override("font_size", 30)
	_titulo_bau.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	coluna.add_child(_titulo_bau)
	var dica := Label.new()
	dica.text = "Toque num item para mover a pilha entre a mochila e o baú."
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 16)
	dica.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	coluna.add_child(dica)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 24)
	coluna.add_child(lados)
	_grade_mochila = _lado(lados, "Mochila")
	_grade_bau = _lado(lados, "Baú")
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(180, 52)
	fechar.add_theme_font_size_override("font_size", 20)
	fechar.pressed.connect(fechar_bau)
	var centro := CenterContainer.new()
	centro.add_child(fechar)
	coluna.add_child(centro)


func _lado(pai: Container, titulo: String) -> GridContainer:
	var caixa := VBoxContainer.new()
	caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(caixa)
	var rotulo := Label.new()
	rotulo.text = titulo
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	caixa.add_child(rotulo)
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	caixa.add_child(grade)
	return grade


func _icone_item(item: String) -> Texture2D:
	var caminho := "res://ui/icons/icone_recurso_%s.png" % item
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	return null


func _celula(item: String, qtd: int, guardar: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(112, 104)
	b.disabled = qtd <= 0
	var tex := _icone_item(item)
	if tex != null:
		b.icon = tex
		b.expand_icon = true
	b.text = "%s\n×%d" % [String(NOMES[item]), qtd]
	b.add_theme_font_size_override("font_size", 15)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var pos: Vector2 = _bau_aberto.get("pos", Vector2.ZERO)
	if guardar:
		b.pressed.connect(func() -> void: guardar_no_bau(pos, item))
	else:
		b.pressed.connect(func() -> void: pegar_do_bau(pos, item))
	return b


func _refrescar_painel() -> void:
	if _bau_aberto.is_empty() or _grade_mochila == null:
		return
	var conteudo: Dictionary = _bau_aberto["conteudo"]
	_titulo_bau.text = "Baú  (%d/%d espaços)" % [
		conteudo.size(), BAU_CAPACIDADE]
	for grade in [_grade_mochila, _grade_bau]:
		for filho in grade.get_children():
			filho.queue_free()
	var inv: Dictionary = _resources.get_inventory()
	for item in RECURSOS:
		_grade_mochila.add_child(
			_celula(item, int(inv.get(item, 0)), true))
		_grade_bau.add_child(
			_celula(item, int(conteudo.get(item, 0)), false))
