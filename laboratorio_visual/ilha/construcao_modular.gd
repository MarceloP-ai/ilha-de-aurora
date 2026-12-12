extends Node3D
## Construção modular (laboratório) — chão, parede, porta e
## telhado peça a peça, com a regra do Marcelo (2026-12-12):
## "primeiro precisa ter o chão de algum material para poder
## colocar as paredes e portas".
##
## Ferramenta escolhida na pesquisa (ver
## laboratorio_visual/referencias/ConstrucaoModular.md):
## estender o sistema de fantasma que já existe em produção
## (placement.gd — fantasma verde/vermelho translúcido,
## alinhado à grelha de 1 m, Confirmar/Cancelar/Rodacionar,
## custo só ao confirmar) com um registo de peças por célula
## e por aresta. Sem add-on pago, sem GridMap novo: o GridMap
## da ilha é o terreno; as peças são nós próprios (a porta
## precisa de girar e de colisão própria, coisa que uma célula
## de GridMap não faz).
##
## Regras do protótipo:
## - CHÃO: tile 1x1 em terra firme, topo a y=1,06 (laje fina,
##   6 cm acima do terreno — o Nino sobe sem saltar). O campo
##   "material" já existe ("madeira" agora; "pedra" depois,
##   evolução com a mesa de trabalho).
## - PAREDE/PORTA: segmento de 1 m numa ARESTA de célula.
##   Só é válido se pelo menos uma das duas células da aresta
##   tiver chão — sem chão, fantasma vermelho e o motivo
##   "Precisa de um chão primeiro". A porta ocupa o mesmo
##   lugar de uma parede (não se sobrepõem) e abre/fecha com
##   "interagir" perto dela.
## - TELHADO: tile 1x1 sobre uma célula com chão E apoio:
##   parede/porta numa aresta da célula OU telhado vizinho
##   (para fechar o meio de uma casa 3x3). Com o Nino dentro
##   (sobre uma célula com telhado), os telhados esmaecem
##   para alpha 0,15, como o teto da caverna.
## - Custo só sai ao Confirmar (resources.spend), como nas
##   construções atuais. Remover devolve metade (proposta).
## - Save: listas de células/arestas (get_save_data /
##   apply_save_data), sem custo ao carregar.
##
## No laboratório a cena instancia a main.tscn real e este
## script liga-se ao Nino e aos Recursos reais. Em produção,
## o módulo viveria ao lado do placement.gd (ou dentro dele),
## as peças entrariam no Livro de Sobrevivência (secção
## Construção) e a validação somaria adereços/nós/construções
## já colocadas, como o _validate atual faz.

const CHAO_TOPO := 1.06
const PAREDE_ALTURA := 2.6  # Nino tem 2,21 m: a porta precisa de vao livre
const TELHADO_BASE := CHAO_TOPO + PAREDE_ALTURA

# Direcções de aresta: 0=N, 1=S, 2=O, 3=E.
const DIR_VETOR: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

const DEFS := {
	"chao": {
		"name": "Chão de madeira",
		"cost": {"madeira": 1},
		"desc": "Base da construção. Paredes e portas só nascem sobre um chão.",
	},
	"parede": {
		"name": "Parede de madeira",
		"cost": {"madeira": 2},
		"desc": "Fecha um lado da casa. Precisa de chão numa das células da aresta.",
	},
	"porta": {
		"name": "Porta de madeira",
		"cost": {"madeira": 2, "folhas": 1},
		"desc": "Entrada da casa: abre e fecha com interagir. Precisa de chão primeiro.",
	},
	"telhado": {
		"name": "Telhado de folhas",
		"cost": {"madeira": 1, "folhas": 2},
		"desc": "Cobre a célula. Precisa de chão e de paredes (ou telhado vizinho) para apoiar.",
	},
}

var _nino: Node3D = null
var _resources: Node = null

var _pisos := {}     # Vector2i -> {"node": Node3D, "material": String}
var _paredes := {}   # chave aresta -> {"kind","cell","dir","node","pivo","aberta"}
var _telhados := {}  # Vector2i -> {"node": Node3D}

var _mat_madeira: StandardMaterial3D
var _mat_madeira_esc: StandardMaterial3D
var _mat_porta: StandardMaterial3D
var _mat_telhado: StandardMaterial3D
var _mat_dourado: StandardMaterial3D
var _fantasma_mat: StandardMaterial3D

var _a_posicionar := ""
var _fantasma: Node3D = null
var _fantasma_celula := Vector2i.ZERO
var _fantasma_dir := 1
var _fantasma_valido := false
var _fantasma_motivo := ""
var _orientacao_forcada := -1  # -1 auto, 0 horizontal, 1 vertical
var _dica: Label = null
var _telhado_alpha := 1.0


func _ready() -> void:
	_mat_madeira = _mat(Color(0.72, 0.52, 0.32))
	_mat_madeira_esc = _mat(Color(0.45, 0.30, 0.17))
	_mat_porta = _mat(Color(0.55, 0.36, 0.20))
	_mat_dourado = _mat(Color(0.92, 0.72, 0.30))
	_mat_telhado = _mat(Color(0.28, 0.52, 0.24))
	_mat_telhado.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fantasma_mat = StandardMaterial3D.new()
	_fantasma_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fantasma_mat.emission_enabled = true
	_fantasma_mat.emission_energy_multiplier = 0.6
	_tingir_fantasma(true)


func setup(nino: Node3D, resources_node: Node, canvas: CanvasLayer) -> void:
	_nino = nino
	_resources = resources_node
	_dica = Label.new()
	_dica.name = "DicaConstrucaoModular"
	_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_dica.offset_left = -420.0
	_dica.offset_right = 420.0
	_dica.offset_top = 140.0
	_dica.offset_bottom = 176.0
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 20)
	_dica.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	_dica.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_dica.add_theme_constant_override("shadow_offset_x", 2)
	_dica.add_theme_constant_override("shadow_offset_y", 2)
	_dica.visible = false
	canvas.add_child(_dica)


func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	return m


# ---------- catálogo ----------

func defs() -> Dictionary:
	return DEFS


func custo(kind: String) -> Dictionary:
	if DEFS.has(kind):
		return (DEFS[kind]["cost"] as Dictionary).duplicate()
	return {}


func contagem(kind: String) -> int:
	match kind:
		"chao":
			return _pisos.size()
		"telhado":
			return _telhados.size()
		"parede", "porta":
			var n := 0
			for k in _paredes:
				if String(_paredes[k]["kind"]) == kind:
					n += 1
			return n
	return 0


func tem_chao(cell: Vector2i) -> bool:
	return _pisos.has(cell)


func tem_telhado(cell: Vector2i) -> bool:
	return _telhados.has(cell)


# ---------- arestas ----------

func _chave_aresta(cell: Vector2i, dir: int) -> String:
	# A mesma aresta vista dos dois lados tem a mesma chave:
	# horizontal guarda (x, 2z±1); vertical guarda (2x±1, z).
	if dir == 0:
		return "h_%d_%d" % [cell.x, 2 * cell.y - 1]
	if dir == 1:
		return "h_%d_%d" % [cell.x, 2 * cell.y + 1]
	if dir == 2:
		return "v_%d_%d" % [2 * cell.x - 1, cell.y]
	return "v_%d_%d" % [2 * cell.x + 1, cell.y]


func _celulas_da_aresta(cell: Vector2i, dir: int) -> Array:
	return [cell, cell + DIR_VETOR[dir]]


func _centro_aresta(cell: Vector2i, dir: int) -> Vector2:
	var d := DIR_VETOR[dir]
	return Vector2(float(cell.x) + 0.5 * float(d.x),
		float(cell.y) + 0.5 * float(d.y))


func _aresta_horizontal(dir: int) -> bool:
	return dir == 0 or dir == 1


# ---------- terreno (mesmo critério do placement.gd) ----------

func _hash2(x: int, z: int) -> float:
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)


func _is_land(x: int, z: int) -> bool:
	var ex := float(x) / 30.0
	var ez := float(z) / 30.0
	var r := sqrt(ex * ex + ez * ez) + (_hash2(x, z) - 0.5) * 0.24
	if r > 1.0:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var nz: int = z + d.y
		var nex := float(nx) / 30.0
		var nez := float(nz) / 30.0
		var nr := sqrt(nex * nex + nez * nez) + (_hash2(nx, nz) - 0.5) * 0.24
		if nr <= 1.0:
			return true
	return false


# ---------- validação (a regra do chão) ----------

func validar(kind: String, cell: Vector2i, dir: int = 1) -> Dictionary:
	if not DEFS.has(kind):
		return {"ok": false, "motivo": "Peça desconhecida"}
	if _resources != null and not _resources.can_afford(custo(kind)):
		return {"ok": false, "motivo": "Faltam materiais"}
	match kind:
		"chao":
			if abs(cell.x) > 27 or abs(cell.y) > 27 or not _is_land(cell.x, cell.y):
				return {"ok": false, "motivo": "O chão precisa de terra firme"}
			if _pisos.has(cell):
				return {"ok": false, "motivo": "Já há um chão aqui"}
		"parede", "porta":
			if _paredes.has(_chave_aresta(cell, dir)):
				return {"ok": false, "motivo": "Já há uma parede ou porta aqui"}
			var tem := false
			for c in _celulas_da_aresta(cell, dir):
				if _pisos.has(c):
					tem = true
			if not tem:
				return {"ok": false, "motivo": "Precisa de um chão primeiro"}
		"telhado":
			if not _pisos.has(cell):
				return {"ok": false, "motivo": "Precisa de um chão primeiro"}
			if _telhados.has(cell):
				return {"ok": false, "motivo": "Já há um telhado aqui"}
			if not _tem_apoio(cell):
				return {"ok": false,
					"motivo": "Precisa de paredes para apoiar o telhado"}
	return {"ok": true, "motivo": ""}


func _tem_apoio(cell: Vector2i) -> bool:
	for dir in range(4):
		if _paredes.has(_chave_aresta(cell, dir)):
			return true
		if _telhados.has(cell + DIR_VETOR[dir]):
			return true
	return false


# ---------- construir / remover ----------

func colocar(kind: String, cell: Vector2i, dir: int = 1,
		cobrar: bool = true, material: String = "madeira") -> bool:
	var v := validar(kind, cell, dir)
	if not bool(v["ok"]):
		if _resources != null:
			_resources.show_toast(String(v["motivo"]))
		return false
	if cobrar and _resources != null and not _resources.spend(custo(kind)):
		return false
	_construir(kind, cell, dir, material)
	if _resources != null:
		_resources.play_sound("craft")
		_resources.show_toast("%s construído!" % String(DEFS[kind]["name"])
			if kind == "chao" or kind == "telhado"
			else "%s construída!" % String(DEFS[kind]["name"]))
	return true


func _construir(kind: String, cell: Vector2i, dir: int,
		material: String = "madeira") -> void:
	var node := _montar_peca(kind, false)
	add_child(node)
	match kind:
		"chao":
			node.position = Vector3(float(cell.x), 0.0, float(cell.y))
			_pisos[cell] = {"node": node, "material": material}
		"telhado":
			node.position = Vector3(float(cell.x), 0.0, float(cell.y))
			_telhados[cell] = {"node": node}
		"parede", "porta":
			var centro := _centro_aresta(cell, dir)
			node.position = Vector3(centro.x, 0.0, centro.y)
			if not _aresta_horizontal(dir):
				node.rotation.y = PI / 2.0
			_paredes[_chave_aresta(cell, dir)] = {
				"kind": kind, "cell": cell, "dir": dir, "node": node,
				"pivo": node.get_node_or_null("PivoPorta"),
				"aberta": false,
			}


func remover(kind: String, cell: Vector2i, dir: int = 1) -> Dictionary:
	# Proposta: remover devolve metade do custo (arredondado
	# para baixo). Chão com parede/porta/telhado em cima não
	# sai — primeiro as peças de cima, como na regra inversa.
	var node: Node3D = null
	match kind:
		"chao":
			if not _pisos.has(cell):
				return {"ok": false, "motivo": "Não há chão aqui"}
			if _telhados.has(cell):
				return {"ok": false, "motivo": "Tira o telhado primeiro"}
			for d in range(4):
				if _paredes.has(_chave_aresta(cell, d)):
					return {"ok": false,
						"motivo": "Tira as paredes e a porta primeiro"}
			node = _pisos[cell]["node"]
			_pisos.erase(cell)
		"telhado":
			if not _telhados.has(cell):
				return {"ok": false, "motivo": "Não há telhado aqui"}
			node = _telhados[cell]["node"]
			_telhados.erase(cell)
		"parede", "porta":
			var chave := _chave_aresta(cell, dir)
			if not _paredes.has(chave) \
					or String(_paredes[chave]["kind"]) != kind:
				return {"ok": false, "motivo": "Não há essa peça aqui"}
			node = _paredes[chave]["node"]
			_paredes.erase(chave)
		_:
			return {"ok": false, "motivo": "Peça desconhecida"}
	if node != null:
		node.queue_free()
	var reembolso := {}
	for k in custo(kind):
		var metade := int(custo(kind)[k]) / 2
		if metade > 0:
			reembolso[k] = metade
	if _resources != null and not reembolso.is_empty():
		var inv: Dictionary = _resources.get_inventory()
		for k in reembolso:
			inv[k] = int(inv.get(k, 0)) + int(reembolso[k])
		_resources.debug_set_inventory(inv)
	return {"ok": true, "motivo": "", "reembolso": reembolso}


func limpar_tudo() -> void:
	for cell in _pisos:
		(_pisos[cell]["node"] as Node3D).queue_free()
	for chave in _paredes:
		(_paredes[chave]["node"] as Node3D).queue_free()
	for cell in _telhados:
		(_telhados[cell]["node"] as Node3D).queue_free()
	_pisos.clear()
	_paredes.clear()
	_telhados.clear()


# ---------- porta ----------

func porta_aberta(cell: Vector2i, dir: int) -> bool:
	var chave := _chave_aresta(cell, dir)
	if not _paredes.has(chave):
		return false
	return bool(_paredes[chave]["aberta"])


func alternar_porta(cell: Vector2i, dir: int) -> bool:
	var chave := _chave_aresta(cell, dir)
	if not _paredes.has(chave) \
			or String(_paredes[chave]["kind"]) != "porta":
		return false
	var entrada: Dictionary = _paredes[chave]
	var abrir := not bool(entrada["aberta"])
	entrada["aberta"] = abrir
	var pivo := entrada["pivo"] as Node3D
	if pivo != null:
		var tween := create_tween()
		tween.tween_property(pivo, "rotation:y",
			1.85 if abrir else 0.0, 0.45) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _resources != null:
		_resources.play_sound("click")
	return true


func _porta_mais_proxima() -> Dictionary:
	if _nino == null:
		return {}
	var melhor := {}
	var melhor_dist := 1.9
	for chave in _paredes:
		var entrada: Dictionary = _paredes[chave]
		if String(entrada["kind"]) != "porta":
			continue
		var node := entrada["node"] as Node3D
		var d := Vector2(node.position.x - _nino.position.x,
			node.position.z - _nino.position.z).length()
		if d < melhor_dist:
			melhor_dist = d
			melhor = entrada
	return melhor


func alternar_porta_mais_proxima() -> bool:
	var entrada := _porta_mais_proxima()
	if entrada.is_empty():
		return false
	return alternar_porta(entrada["cell"], int(entrada["dir"]))


# ---------- save ----------

func get_save_data() -> Dictionary:
	var pisos: Array = []
	for cell in _pisos:
		pisos.append([cell.x, cell.y, String(_pisos[cell]["material"])])
	var paredes: Array = []
	for chave in _paredes:
		var e: Dictionary = _paredes[chave]
		paredes.append([String(e["kind"]), (e["cell"] as Vector2i).x,
			(e["cell"] as Vector2i).y, int(e["dir"]), bool(e["aberta"])])
	var telhados: Array = []
	for cell in _telhados:
		telhados.append([cell.x, cell.y])
	return {"pisos": pisos, "paredes": paredes, "telhados": telhados}


func apply_save_data(d: Dictionary) -> void:
	limpar_tudo()
	# Ordem importa: chão primeiro (a regra), depois paredes e
	# portas, telhado por último (precisa de apoio).
	for p in d.get("pisos", []):
		_construir("chao", Vector2i(int(p[0]), int(p[1])), 1,
			String(p[2]) if p.size() > 2 else "madeira")
	for p in d.get("paredes", []):
		var cell := Vector2i(int(p[1]), int(p[2]))
		_construir(String(p[0]), cell, int(p[3]))
		if String(p[0]) == "porta" and p.size() > 4 and bool(p[4]):
			var entrada: Dictionary = _paredes[_chave_aresta(cell, int(p[3]))]
			entrada["aberta"] = true
			var pivo := entrada["pivo"] as Node3D
			if pivo != null:
				pivo.rotation.y = 1.85
	for p in d.get("telhados", []):
		_construir("telhado", Vector2i(int(p[0]), int(p[1])), 1)


# ---------- fantasma (mesmo padrão do placement.gd) ----------

func iniciar_fantasma(kind: String) -> bool:
	if not DEFS.has(kind) or _a_posicionar != "":
		return false
	_a_posicionar = kind
	_orientacao_forcada = -1
	_fantasma = _montar_peca(kind, true)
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
	var kind := _a_posicionar
	var ok := colocar(kind, _fantasma_celula, _fantasma_dir)
	if ok:
		cancelar_fantasma()
	return ok


func rodar_fantasma() -> void:
	# Rodar troca a orientação da parede/porta (horizontal <->
	# vertical). Chão e telhado são quadrados: nada muda.
	if _a_posicionar != "parede" and _a_posicionar != "porta":
		return
	_orientacao_forcada = 1 - (0 if _aresta_horizontal(_fantasma_dir) else 1)
	_atualizar_fantasma()


func fantasma_valido() -> bool:
	return _fantasma_valido


func fantasma_motivo() -> String:
	return _fantasma_motivo


func fantasma_celula() -> Vector2i:
	return _fantasma_celula


func fantasma_dir() -> int:
	return _fantasma_dir


func a_posicionar() -> String:
	return _a_posicionar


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
	if _a_posicionar == "parede" or _a_posicionar == "porta":
		# A parede encaixa na ARESTA mais perto do ponto alvo
		# (centros em meios-inteiros), não no centro da célula.
		var centro_h := Vector2(round(alvo.x), round(alvo.z - 0.5) + 0.5)
		var centro_v := Vector2(round(alvo.x - 0.5) + 0.5, round(alvo.z))
		var horizontal: bool
		if _orientacao_forcada == 0:
			horizontal = true
		elif _orientacao_forcada == 1:
			horizontal = false
		else:
			horizontal = Vector2(alvo.x, alvo.z).distance_to(centro_h) \
				<= Vector2(alvo.x, alvo.z).distance_to(centro_v)
		if horizontal:
			_fantasma_celula = Vector2i(int(centro_h.x),
				int(floor(centro_h.y)))
			_fantasma_dir = 1
			_fantasma.position = Vector3(centro_h.x, 0.0, centro_h.y)
			_fantasma.rotation.y = 0.0
		else:
			_fantasma_celula = Vector2i(int(floor(centro_v.x)),
				int(centro_v.y))
			_fantasma_dir = 3
			_fantasma.position = Vector3(centro_v.x, 0.0, centro_v.y)
			_fantasma.rotation.y = PI / 2.0
	else:
		_fantasma_celula = Vector2i(int(round(alvo.x)), int(round(alvo.z)))
		_fantasma_dir = 1
		_fantasma.position = Vector3(float(_fantasma_celula.x), 0.0,
			float(_fantasma_celula.y))
		_fantasma.rotation.y = 0.0
	var v := validar(_a_posicionar, _fantasma_celula, _fantasma_dir)
	_fantasma_valido = bool(v["ok"])
	_fantasma_motivo = String(v["motivo"])
	_tingir_fantasma(_fantasma_valido)
	if _dica != null:
		_dica.visible = true
		var nome := String(DEFS[_a_posicionar]["name"])
		_dica.text = nome + (" — Confirmar (E) · Cancelar (Esc)"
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
	elif event.is_action_pressed("interagir"):
		# Em produção isto entra na arbitragem do alvo mais
		# perto (como o Livro da Luz): a porta só ganha o toque
		# se for o alvo mais próximo.
		alternar_porta_mais_proxima()


func _process(delta: float) -> void:
	if _a_posicionar != "":
		_atualizar_fantasma()
	# Telhado esmaece com o Nino dentro, como o teto da caverna.
	var dentro := false
	if _nino != null and not _telhados.is_empty():
		var celula_nino := Vector2i(int(round(_nino.position.x)),
			int(round(_nino.position.z)))
		dentro = _telhados.has(celula_nino)
	var alvo := 0.15 if dentro else 1.0
	_telhado_alpha = move_toward(_telhado_alpha, alvo, delta * 3.0)
	var cor := _mat_telhado.albedo_color
	cor.a = _telhado_alpha
	_mat_telhado.albedo_color = cor
	# Dica da porta quando perto (e sem fantasma ativo).
	if _a_posicionar == "" and _dica != null:
		var entrada := _porta_mais_proxima()
		if entrada.is_empty():
			_dica.visible = false
		else:
			_dica.visible = true
			_dica.text = "E / toque: %s a porta" % (
				"Fechar" if bool(entrada["aberta"]) else "Abrir")
			_dica.add_theme_color_override("font_color",
				Color(1.0, 0.96, 0.88))


func telhado_alpha() -> float:
	return _telhado_alpha


# ---------- geometria das peças ----------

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


func _montar_peca(kind: String, fantasma: bool) -> Node3D:
	var raiz := StaticBody3D.new() if not fantasma else Node3D.new()
	raiz.name = "Peca_" + kind
	var m1: Material = _fantasma_mat if fantasma else _mat_madeira
	var m2: Material = _fantasma_mat if fantasma else _mat_madeira_esc
	match kind:
		"chao":
			# Laje fina de tábuas: topo a 1,06, sulcos escuros.
			_caixa(raiz, Vector3(0, 1.0, 0), Vector3(0.98, 0.12, 0.98),
				m1, not fantasma)
			for i in range(-1, 2):
				_caixa(raiz, Vector3(0, CHAO_TOPO + 0.004, float(i) * 0.33),
					Vector3(0.98, 0.008, 0.045), m2)
		"parede":
			# Painel + travessas + postes nas pontas (os postes
			# tapam os cantos onde duas paredes se encontram).
			_caixa(raiz, Vector3(0, CHAO_TOPO + PAREDE_ALTURA / 2.0, 0),
				Vector3(1.0, PAREDE_ALTURA, 0.14), m1, not fantasma)
			for alt in [0.6, 2.0]:
				_caixa(raiz, Vector3(0, CHAO_TOPO + alt, 0),
					Vector3(1.02, 0.14, 0.18), m2)
			for lado in [-0.43, 0.43]:
				_caixa(raiz,
					Vector3(lado, CHAO_TOPO + PAREDE_ALTURA / 2.0, 0),
					Vector3(0.14, PAREDE_ALTURA + 0.04, 0.18), m2)
		"porta":
			for lado in [-0.44, 0.44]:
				_caixa(raiz,
					Vector3(lado, CHAO_TOPO + PAREDE_ALTURA / 2.0, 0),
					Vector3(0.12, PAREDE_ALTURA, 0.18), m2, not fantasma)
			_caixa(raiz, Vector3(0, CHAO_TOPO + 2.45, 0),
				Vector3(1.0, 0.3, 0.16), m2, not fantasma)
			var pivo := Node3D.new()
			pivo.name = "PivoPorta"
			pivo.position = Vector3(-0.38, CHAO_TOPO, 0)
			raiz.add_child(pivo)
			var folha := StaticBody3D.new() if not fantasma else Node3D.new()
			folha.name = "FolhaPorta"
			pivo.add_child(folha)
			var mp: Material = _fantasma_mat if fantasma else _mat_porta
			_caixa(folha, Vector3(0.38, 1.14, 0),
				Vector3(0.76, 2.28, 0.08), mp, not fantasma)
			_caixa(folha, Vector3(0.38, 0.5, 0),
				Vector3(0.78, 0.12, 0.11), m2)
			_caixa(folha, Vector3(0.38, 1.8, 0),
				Vector3(0.78, 0.12, 0.11), m2)
			var macaneta := MeshInstance3D.new()
			var esfera := SphereMesh.new()
			esfera.radius = 0.055
			esfera.height = 0.11
			esfera.material = _fantasma_mat if fantasma else _mat_dourado
			macaneta.mesh = esfera
			macaneta.position = Vector3(0.68, 1.05, 0.09)
			folha.add_child(macaneta)
		"telhado":
			# Pirâmide baixa de folhas com beiral (1,18 de base):
			# tiles vizinhos leem como telhado de palha contínuo.
			var mi := MeshInstance3D.new()
			mi.mesh = _malha_piramide(
				_fantasma_mat if fantasma else _mat_telhado)
			mi.position = Vector3(0, TELHADO_BASE, 0)
			raiz.add_child(mi)
			# Beiral em moldura (4 tiras), nao laje cheia: a laje
			# opaca tapava o interior mesmo com a piramide
			# esmaecida (medido no teste de mobilia, 2026-12-12).
			for lado in [-0.56, 0.56]:
				_caixa(raiz, Vector3(lado, TELHADO_BASE + 0.03, 0),
					Vector3(0.08, 0.07, 1.2), m2)
				_caixa(raiz, Vector3(0, TELHADO_BASE + 0.03, lado),
					Vector3(1.2, 0.07, 0.08), m2)
	if fantasma:
		for no in raiz.find_children("*", "MeshInstance3D", true, false):
			(no as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


func _malha_piramide(mat: Material) -> ArrayMesh:
	var b := 0.59
	var h := 0.65
	var cantos := [
		Vector3(-b, 0, -b), Vector3(b, 0, -b),
		Vector3(b, 0, b), Vector3(-b, 0, b)]
	var topo := Vector3(0, h, 0)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	for i in range(4):
		var a: Vector3 = cantos[i]
		var c: Vector3 = cantos[(i + 1) % 4]
		var n := (c - a).cross(topo - a).normalized()
		if n.y < 0.0:
			n = -n
		for v in [a, c, topo]:
			verts.append(v)
			normais.append(n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.surface_set_material(0, mat)
	return malha
