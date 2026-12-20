extends Node3D
## Coleta e crafting simples — Ilha de Aurora.
## 106 nós originais + 22 do bosque no anexo leste
## (10 árvores + 12 arbustos, índices 106+ sem renumerar
## saves antigos) + 12 tábuas da praia (índices 128+,
## 2026-12-17; saves antigos nascem com elas inteiras)
## espalhados pela ilha (18 Madeira, 18 Folhas,
## 16 Pedra, 14 Sucata, 4 Rocha dura, 10 Areia, 4 Palmeiras,
## 4 Coqueiros, 6 Rochas da praia e 12 Pedrinhas soltas), cada um com colisão e balanço subtil para se
## ver que é coletável — SEM nomes flutuantes por cima (imersão) e
## SEM respawn: um nó coletado fica coletado a sessão toda (106 nós
## finitos por sessão; numa sessão nova voltam todos). Perto de um
## nó (1.6) aparece o botão "Coletar" (ou a tecla E); o nó some.
## Os contadores ficam no topo, por baixo do título. Os crafts
## básicos vivem no Livro de Sobrevivência da Mochila
## (ui/inventory.gd), em qualquer lugar: a lista e os estados vêm
## de get_survival_book_entries()/get_survival_book_state() aqui,
## com custos lidos dos donos (tools.gd, placement.gd e RECIPES).
## O antigo botão/caderno "Criar" e a regra de proximidade foram
## aposentados; a Fogueira forte (craft avancado) destrava
## com uma Mesa de Trabalho colocada e o Nino perto dela. A tocha vai para a mão direita do Nino, que a segura
## levantada (ver nino.gd). Sem combate, sem Puff. As missões
## vivem em missions.gd e usam estes ganchos: get_total_collected()
## (coletas acumuladas da sessão), has_torch(), bed_built() e
## show_toast() para as mensagens curtas.

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")
const Desmontagem := preload("res://scripts/desmontagem.gd")
const CamaFolhas := preload("res://scripts/cama_folhas.gd")
const RochaComum := preload("res://scripts/rocha_comum.gd")
const RochasGestor := preload("res://scripts/rochas_gestor.gd")
const AmontoadosGestor := preload("res://scripts/amontoados_gestor.gd")
const Coqueiro := preload("res://scripts/coqueiro.gd")
const Palmeira := preload("res://scripts/palmeira.gd")
const Arbusto := preload("res://scripts/arbusto.gd")
const TabuasModelo := preload("res://scripts/tabuas_modelo.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Catalogo := preload("res://scripts/resources_catalogo.gd")

const COLLECT_RADIUS := 1.6
# 6C: FIRE_POS era a fogueira ORIGINAL — que a 6B removeu da
# praia. Não há fogueira original nenhuma na cena: _fire_pos é
# só um valor herdado (legado, guardado no save por compat) e
# nunca aquece nem destrava crafts (ver warmth.gd). Os crafts
# básicos fazem-se no Livro de Sobrevivência, em qualquer lugar.
const FIRE_POS := Vector3(15.0, 1.0, 5.0)
const WRECKAGE_POS := Vector3(-22.0, 1.0, 5.0)
const FIRE_MAX_LEVEL := 3

# Catálogo extraído na Fase 7 (scripts/resources_catalogo.gd);
# aliases mantêm os nomes e valores para todos os consumidores.
const TYPE_NAMES := Catalogo.TYPE_NAMES
const TYPE_COLORS := Catalogo.TYPE_COLORS
const NODE_DEFS: Array = Catalogo.NODE_DEFS
const TABUAS_DEFS: Array = Catalogo.TABUAS_DEFS
const RECIPES: Array = Catalogo.RECIPES

var _inventory := {"madeira": 0, "folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0}
var _total_collected := 0
var _nodes: Array = []
var _nino: Node3D = null
var _main: Node = null
var _time := 0.0
var _has_torch := false
var _torch_equipped := false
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
# Desmontagem de árvores/minérios (scripts/desmontagem.gd,
# GDScript): peças cinemáticas em pool no golpe final e lascas
# nos golpes não finais, em vez de encolher e sumir.
var _desmontagem: Node3D = null
# Fila de pré-aquecimento dos estágios das árvores/rochas: um por
# quadro nos primeiros instantes, para o golpe nunca
# reconstruir geometria (bug S24 2026-12-13, travamentos).
var _preaquecer_fila: Array = []
# Gestor MultiMesh das rochas coletaveis A/B (estagios/LOD).
var _rochas_gestor: Node3D = null
# Gestor MultiMesh dos amontoados de folhas (GLB do ciclo
# novo, variantes/inteiro/meio/LOD; mecanica intacta).
var _amontoados_gestor: Node3D = null
var _aquecimento_atual: Node3D = null

var _counter_labels := {}
var _counter_icons := {}
var _hud_panel: PanelContainer = null
var _interact_btn: BotaoCircular = null
var _interact_label: Label = null
var _interact_panel: PanelContainer = null
var _contexto_atual := {}
var _suprimir_coleta_ate_quadro := -1
var _buffer_interagir_t := 0.0
var _repetir_interagir_t := 0.0
# Acessibilidade da coleta: 0 segurar (padrao aprovado),
# 1 toque a toque, 2 alternancia (um toque liga a repeticao
# sobre o recurso atual, outro toque desliga).
var _coleta_modo := 0
var _coleta_automatica := false
var _icones_texto := false
var _toast: Label = null
var _toast_panel: PanelContainer = null
var _toast_timer := 0.0
var _toast_fila: Array[String] = []

func setup(nino: Node3D, canvas: CanvasLayer) -> void:
	_nino = nino
	_main = get_parent()
	_desmontagem = Desmontagem.new()
	_desmontagem.name = "Desmontagem"
	add_child(_desmontagem)
	_rochas_gestor = RochasGestor.new()
	add_child(_rochas_gestor)
	_amontoados_gestor = AmontoadosGestor.new()
	add_child(_amontoados_gestor)
	# Migração 2026-12-16: mesmos tipos/índices (save de
	# coletados válido; parte dos montes de folhas virou
	# arbusto), posições redistribuídas no terreno 48x48
	# na altura do terreno.
	var posicoes := Terreno.posicoes_recursos(NODE_DEFS)
	for i in NODE_DEFS.size():
		var def: Array = NODE_DEFS[i]
		_make_node(String(def[0]), posicoes[i])
		if String(def[0]) in ["palmeira", "coqueiro"]:
			_preaquecer_fila.append([String(def[0]), posicoes[i]])
	_registar_satelites_rochas(posicoes)
	_registar_bosque()
	_registar_tabuas()
	_build_torch()
	_build_hud(canvas)


func _registar_satelites_rochas(posicoes: Array) -> void:
	# Aglomerados naturais: fragmentos decorativos junto
	# a cada rocha coletavel (terreno_migracao valida
	# posicoes; gestor esconde com a dona coletada).
	if _rochas_gestor == null:
		return
	for sat in Terreno.satelites_rochas(NODE_DEFS, posicoes):
		var no: Dictionary = _nodes[int(sat["indice"])]
		_rochas_gestor.registar_satelite(
			int(no["rocha_indice"]), sat["pos"],
			sat["escala"], float(sat["rumo"]),
			sat["inclinacao"])


func _bosque() -> Node:
	var pai := get_parent()
	return pai.get_node_or_null("Bosque") if pai != null else null


func _registar_bosque() -> void:
	# Arvores/arbustos do bosque como nos coletaveis
	# ACRESCENTADOS no fim (indices 106+): saves antigos
	# nao os conhecem e nascem inteiros; saves novos
	# guardam coletados/golpes pelos mesmos indices.
	# Visual e colisor sao do bosque (MultiMesh); aqui
	# fica so um visual vazio para abanao/dying genericos.
	var bosque := _bosque()
	if bosque == null or not bosque.has_method("get_info"):
		return
	var info: Dictionary = bosque.get_info()
	for i in (info.get("arvores", []) as Array).size():
		var item: Dictionary = info["arvores"][i]
		_acrescentar_no_bosque("arvore_bosque", "arvore", i, item)
	for i in (info.get("arbustos", []) as Array).size():
		var item2: Dictionary = info["arbustos"][i]
		_acrescentar_no_bosque("arbusto", "arbusto", i, item2)


func _acrescentar_no_bosque(rtype: String, bosque_tipo: String,
		indice: int, item: Dictionary) -> void:
	var body: StaticBody3D = item["body"]
	body.name = "RecursoBosque" + bosque_tipo.capitalize() \
		+ str(indice + 1)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	_nodes.append({
		"type": rtype, "pos": item["pos"], "body": body,
		"visual": visual, "shape": item["shape"],
		"active": true, "hits": 0, "dying": 0.0,
		"phase": randf() * TAU, "rocha_mi": null, "rocha_indice": -1,
		"amontoado_indice": -1,
		"estagio": 0, "bosque_tipo": bosque_tipo,
		"bosque_indice": indice,
	})


func _registar_tabuas() -> void:
	# Tabuas da praia como nos coletaveis ACRESCENTADOS
	# no fim (indices 128+), pousadas na altura do
	# terreno; visual MultiMesh partilhado por variacao
	# (tabuas_modelo.gd), colisor baixo sobre as tabuas.
	for def in TABUAS_DEFS:
		var x := float(def[1])
		var z := float(def[2])
		_make_node("tabuas",
			Vector3(x, Terreno.altura(x, z), z),
			int(def[0]), float(def[3]))


func set_placement(p: Node) -> void:
	_placement = p


func set_coleta_modo(modo: int) -> void:
	var novo := clampi(modo, 0, 2)
	if novo == _coleta_modo:
		return
	_coleta_modo = novo
	_coleta_automatica = false
	_buffer_interagir_t = 0.0


func coleta_modo() -> int:
	return _coleta_modo


func coleta_automatica_ativa() -> bool:
	return _coleta_automatica


func set_icones_texto(v: bool) -> void:
	_icones_texto = v


func is_icones_texto() -> bool:
	return _icones_texto


func set_tools(t: Node) -> void:
	_tools = t


func get_tools() -> Node:
	return _tools


func get_desmontagem() -> Node3D:
	return _desmontagem


func get_equipped_tool() -> String:
	if _tools != null and _tools.has_method("get_equipped"):
		return String(_tools.get_equipped())
	return ""


func refresh_tool_ui() -> void:
	_update_tool_hud()


func move_torch_to_left() -> void:
	# Ferramenta na direita: a tocha EQUIPADA passa para a esquerda.
	if not _torch_equipped or _torch == null or _nino == null:
		return
	var arm: Node3D = _nino.get_node("BracoEsquerdo")
	if _torch.get_parent() == arm:
		return
	_torch.get_parent().remove_child(_torch)
	arm.add_child(_torch)
	_torch.position = Vector3(0, -0.62, 0.16)


func move_torch_to_right() -> void:
	# Sem ferramenta: a tocha EQUIPADA volta à mão direita.
	if not _torch_equipped or _torch == null or _nino == null:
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
	# Mochila aberta (Inventário ou Livro): o botão Interagir
	# esconde-se e a coleta não dispara por trás do painel.
	_inventory_open = v


func is_inventory_open() -> bool:
	return _inventory_open


func set_fire_pos(pos: Vector3) -> void:
	# Legado 6C: a fogueira original não existe (6B); o placement
	# continua a chamar isto ao colocar/mover uma fogueira, mas
	# _fire_pos não aquece nem destrava crafts — só fica guardado
	# no save por compatibilidade com saves antigos.
	_fire_pos = pos


func get_fire_pos() -> Vector3:
	# Legado 6C: posição da última fogueira conhecida; NÃO é
	# uma fogueira real — warmth.gd não a usa.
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


func refund(cost: Dictionary) -> void:
	# Reembolso ao remover uma construcao colocada
	# (placement.gd calcula metade do custo).
	for k in cost:
		if _inventory.has(k):
			_inventory[k] = int(_inventory[k]) + int(cost[k])
	_update_counters()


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


func get_toast_fila() -> Array:
	return _toast_fila.duplicate()


func hide_toast_if(text: String) -> void:
	# Apaga ja um aviso especifico (ex.: "Local invalido"
	# do posicionamento quando o fantasma volta a valido),
	# sem tocar noutro aviso que entretanto o substituiu.
	_toast_fila.erase(text)
	if _toast != null and _toast.text == text:
		_toast_timer = 0.0
		if _toast_panel != null:
			_toast_panel.modulate = Color(1, 1, 1, 0)


func get_toast_text() -> String:
	return _toast.text if _toast != null else ""


func is_toast_visible() -> bool:
	return _toast_panel != null \
		and _toast_panel.modulate.a > 0.05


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
		"torch_equipped": _torch_equipped,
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
	# Save antigo não tinha torch_equipped: tocha criada estava
	# sempre na mão, por isso o padrão é equipada se existir.
	_torch_equipped = _has_torch and bool(d.get("torch_equipped", true))
	_sync_torch_equipped()
	# Nós: repor os coletados como coletados e os golpes parciais.
	var bosque_save := _bosque()
	if bosque_save != null and bosque_save.has_method(
			"repor_estagios"):
		bosque_save.repor_estagios()
	for i in _nodes.size():
		var n: Dictionary = _nodes[i]
		n["active"] = true
		n["hits"] = 0
		n["dying"] = 0.0
		(n["body"] as Node3D).visible = true
		(n["shape"] as CollisionShape3D).disabled = false
		(n["visual"] as Node3D).visible = true
		(n["visual"] as Node3D).scale = Vector3.ONE
		_aplicar_estagio_rocha(n, 0)
		if String(n["type"]) == "folhas":
			_aplicar_estagio_amontoado(n, 0)
		if String(n["type"]) == "coqueiro":
			n["estagio"] = 0
			Coqueiro.aplicar_estagio(n["visual"], n["pos"], 0)
		if String(n["type"]) == "palmeira":
			n["estagio"] = 0
			Palmeira.aplicar_estagio(n["visual"], n["pos"], 0)
		if String(n["type"]) == "arbusto":
			_aplicar_estagio_arbusto(n, 0)
		if String(n.get("bosque_tipo", "")) == "arvore" \
				and bosque_save != null:
			bosque_save.aplicar_estagio_arvore(
				int(n["bosque_indice"]), 0)
	for idx in (d.get("collected", []) as Array):
		var i: int = int(idx)
		if i >= 0 and i < _nodes.size():
			var n2: Dictionary = _nodes[i]
			n2["active"] = false
			n2["dying"] = 0.0
			_esconder_rocha(n2)
			_esconder_amontoado(n2)
			(n2["body"] as Node3D).visible = false
			(n2["shape"] as CollisionShape3D).set_deferred("disabled", true)
			if bosque_save != null:
				if String(n2.get("bosque_tipo", "")) == "arvore":
					bosque_save.aplicar_estagio_arvore(
						int(n2["bosque_indice"]), 3)
				elif String(n2.get("bosque_tipo", "")) == "arbusto":
					bosque_save.aplicar_estagio_arbusto(
						int(n2["bosque_indice"]), 2)
	for pair in (d.get("hits", []) as Array):
		var p: Array = pair
		if p.size() >= 2:
			var j: int = int(p[0])
			if j >= 0 and j < _nodes.size() and bool(_nodes[j]["active"]):
				_nodes[j]["hits"] = int(p[1])
				# Golpes parciais guardados repõem o estágio de
				# dano da rocha comum (1 golpe = rachada,
				# 2 = muito rachada).
				# A 0..2, B (minerio) 0..4: clamp no gestor.
				_aplicar_estagio_rocha(_nodes[j], int(p[1]))
				if String(_nodes[j]["type"]) == "folhas":
					_aplicar_estagio_amontoado(_nodes[j],
						clampi(int(p[1]), 0, 1))
				if String(_nodes[j]["type"]) == "coqueiro":
					_nodes[j]["estagio"] = clampi(int(p[1]), 0, 2)
					Coqueiro.aplicar_estagio(_nodes[j]["visual"],
						_nodes[j]["pos"], clampi(int(p[1]), 0, 2))
				if String(_nodes[j]["type"]) == "palmeira":
					_nodes[j]["estagio"] = clampi(int(p[1]), 0, 2)
					Palmeira.aplicar_estagio(_nodes[j]["visual"],
						_nodes[j]["pos"], clampi(int(p[1]), 0, 2))
				if String(_nodes[j]["type"]) == "arbusto":
					_aplicar_estagio_arbusto(_nodes[j],
						clampi(int(p[1]), 0, 1))
				if String(_nodes[j].get("bosque_tipo", "")) \
						== "arvore" and bosque_save != null:
					_nodes[j]["estagio"] = clampi(int(p[1]), 0, 2)
					bosque_save.aplicar_estagio_arvore(
						int(_nodes[j]["bosque_indice"]),
						clampi(int(p[1]), 0, 2))
	# Camas: apagar as atuais e reconstruir as guardadas.
	clear_beds()
	for b in (d.get("beds", []) as Array):
		var bp: Array = b
		if bp.size() >= 4:
			add_bed_at(Vector3(float(bp[0]), float(bp[1]), float(bp[2])), float(bp[3]))
	_update_counters()
	_update_tool_hud()


func get_nodes() -> Array:
	return _nodes


func get_fire_level() -> int:
	return _fire_level


func has_torch() -> bool:
	# Posse (criada), equipada ou guardada no inventário.
	return _has_torch


func is_torch_equipped() -> bool:
	return _has_torch and _torch_equipped


func set_torch_equipped(v: bool) -> bool:
	# Regra 2026-12-13: todo item equipado desequipa e volta ao
	# inventário — a tocha incluída. Sem tocha criada, sem ação.
	if not _has_torch:
		return false
	if _torch_equipped == v:
		return true
	_torch_equipped = v
	_sync_torch_equipped()
	_update_tool_hud()
	return true


func _sync_torch_equipped() -> void:
	# Visual/mão/calor seguem só o estado equipado; a posse fica.
	if _torch != null:
		_torch.visible = is_torch_equipped()
	if _nino != null and _nino.has_method("set_torch_equipped"):
		_nino.set_torch_equipped(is_torch_equipped())
	var tool_eq := get_equipped_tool() != ""
	if is_torch_equipped() and tool_eq:
		move_torch_to_left()
		if _nino != null and _nino.has_method("set_torch_left"):
			_nino.set_torch_left(true)
	elif is_torch_equipped():
		move_torch_to_right()
		if _nino != null and _nino.has_method("set_torch_left"):
			_nino.set_torch_left(false)
	elif _nino != null and _nino.has_method("set_torch_left"):
		_nino.set_torch_left(false)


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
	_torch_equipped = v
	_sync_torch_equipped()
	_update_tool_hud()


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


func _make_node(rtype: String, pos: Vector3,
		variante: int = 1, rumo: float = 0.0) -> void:
	# Corpo estático com colisão (o Nino não atravessa o nó antes
	# de o coletar) + visual (balança, exceto pedras/minérios,
	# que são estáticos). Sem etiqueta flutuante:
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
	var rocha_mi: MeshInstance3D = null
	var rocha_indice := -1
	var amontoado_indice := -1
	match rtype:
		"madeira":
			var wood := _mat(Color(0.58, 0.40, 0.20))
			var wood_dark := _mat(Color(0.45, 0.30, 0.16))
			_box(visual, Vector3(0, 0.15, 0), Vector3(0.95, 0.30, 0.30), wood, 0.3)
			_box(visual, Vector3(0, 0.38, 0), Vector3(0.70, 0.22, 0.22), wood_dark, -0.5)
			box_shape.size = Vector3(0.95, 0.55, 0.55)
			shape.position = Vector3(0, 0.27, 0)
		"folhas":
			# Amontoado de folhas caidas do ciclo novo
			# (2026-12-16, folha 399643_24_gmy6.png): GLB do
			# Blender por script em MultiMesh (3 variantes,
			# inteiro/meio, LOD, atlas partilhado), assentado
			# na normal do terreno pelo gestor. Substitui as
			# 2 caixas verdes; coleta a mao em 2 toques,
			# +1 Folhas em cada (decisao 2026-12-16). Colisor proxy
			# achatado do cartao do asset: meia-largura
			# 0,725 + capsula 0,325 = 1,05 m do centro,
			# dentro do raio de coleta de 1,6 m.
			amontoado_indice = _amontoados_gestor.registar(
				pos, _nodes.size())
			# Colisor 1,60x0,50x1,30 rodado com o monte
			# (prontidao S3: face 1,13 m e canto 1,36 m do
			# centro com a capsula, dentro dos 1,6 m).
			box_shape.size = Vector3(1.60, 0.50, 1.30)
			shape.position = Vector3(0, 0.25, 0)
			shape.rotation.y = float(_amontoados_gestor.estado(
				amontoado_indice)["rumo"])
		"arbusto":
			# Arbusto novo (folha do Marcelo): coleta à
			# mão em 2 toques, +2 Folhas +1 Madeira
			# (galhos); estágios cheio -> meio -> galhos.
			# LOD perto/longe (arbusto.gd).
			var par := Arbusto.construir_com_lod(visual, 0)
			for mi in par:
				(mi as MeshInstance3D).rotation.y = \
					fposmod(pos.x * 1.7 + pos.z * 2.3, TAU)
			box_shape.size = Vector3(1.5, 1.6, 1.5)
			shape.position = Vector3(0, 0.8, 0)
		"pedra":
			# Angular A1/A2/A3 (2026-12-16): poliedro de
			# faces grandes, textura triplanar continua,
			# MultiMesh com LOD/estagios no gestor e
			# aparencia propria por indice. Colisor 2,10
			# (meia-largura 1,05 + capsula 0,325 = 1,38 m do
			# centro, dentro do raio de coleta de 1,6 m).
			var apar_pedra := RochaComum.aparencia(
				_nodes.size(), rtype)
			rocha_indice = _rochas_gestor.registar(
				String(apar_pedra["variante"]), pos,
				apar_pedra["escala"],
				float(apar_pedra["rumo"]),
				apar_pedra["inclinacao"],
				float(apar_pedra["enterrado"]))
			box_shape.size = Vector3(2.10, 2.10, 2.10)
			shape.position = Vector3(0, 1.05, 0)
		"pedrinhas":
			# Pedrinhas soltas: fragmentos facetados da nova
			# familia (sem caixas), a mao, +1 Pedra num golpe.
			for spec in [[Vector3(-0.16, 0, 0.08), 0.36, 0.4],
					[Vector3(0.17, 0, -0.05), 0.30, -0.5],
					[Vector3(0.02, 0.10, 0.02), 0.26, 0.9],
					[Vector3(0.30, 0, 0.18), 0.16, 0.2]]:
				var frag := MeshInstance3D.new()
				frag.mesh = RochaComum.malha("fragmento", false)
				frag.material_override = \
					RochaComum.material_pedrinhas()
				frag.position = spec[0] + Vector3(0,
					float(spec[1]) * 0.42, 0)
				frag.scale = Vector3(float(spec[1]),
					float(spec[1]) * 0.82,
					float(spec[1]) * 0.94)
				frag.rotation = Vector3(
					float(spec[2]) * 0.35, float(spec[2]),
					-float(spec[2]) * 0.28)
				frag.cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				frag.visibility_range_end = 34.0
				frag.visibility_range_end_margin = 0.0
				frag.visibility_range_fade_mode = \
					GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
				visual.add_child(frag)
			box_shape.size = Vector3(0.70, 0.40, 0.60)
			shape.position = Vector3(0, 0.20, 0)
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
			# B rocha de minerio com geoda (folha do
			# Marcelo 399618_22_msif.png, 2026-12-16):
			# corpo+encaixe+aglomerado no gestor
			# MultiMesh, geoda embutida que encolhe e
			# afunda a cada um dos 5 golpes de picareta.
			var apar_min := RochaComum.aparencia(
				_nodes.size(), rtype)
			rocha_indice = _rochas_gestor.registar("b", pos,
				apar_min["escala"],
				float(apar_min["rumo"]),
				apar_min["inclinacao"],
				float(apar_min["enterrado"]))
			# Colisor 2,05: meia-largura 1,025 + capsula
			# do Nino (0,325) = 1,35 m do centro, dentro
			# do raio de coleta de 1,6 m; cobre o corpo
			# 2,14 m e a protrusao da geoda.
			box_shape.size = Vector3(2.05, 2.0, 2.05)
			shape.position = Vector3(0, 1.0, 0)
		"areia":
			# Monte de areia para escavar: areia mais escura, com
			# uma marca de pá — só a pá o escava.
			var sand := _mat(Color(0.82, 0.70, 0.45))
			var sand_dark := _mat(Color(0.68, 0.55, 0.32))
			_box(visual, Vector3(0, 0.10, 0), Vector3(0.85, 0.20, 0.85), sand)
			_box(visual, Vector3(0, 0.26, 0), Vector3(0.55, 0.18, 0.55), sand_dark, 0.4)
			box_shape.size = Vector3(0.85, 0.40, 0.85)
			shape.position = Vector3(0, 0.20, 0)
		"palmeira":
			# Palmeira da folha de referência (2026-12-13):
			# tronco curvo segmentado, copa serrilhada com
			# vento e saia de fibras sob a copa, sem cocos —
			# scripts/palmeira.gd, 2 draw calls. Colisor só
			# no tronco (segue a curva a meio caminho).
			var copa_palm := Palmeira.construir(visual, pos)
			box_shape.size = Vector3(0.55, copa_palm.y, 0.55)
			shape.position = Vector3(copa_palm.x * 0.35, copa_palm.y * 0.5, copa_palm.z * 0.35)
		"coqueiro":
			# Coqueiro da folha de referência (2026-12-13):
			# tronco curvo segmentado, copa serrilhada com
			# vento e cacho de cocos — scripts/coqueiro.gd,
			# 2 draw calls. Colisor só no tronco (segue a
			# curva a meio caminho do topo).
			var copa_coq := Coqueiro.construir(visual, pos)
			box_shape.size = Vector3(0.55, copa_coq.y, 0.55)
			shape.position = Vector3(copa_coq.x * 0.35, copa_coq.y * 0.5, copa_coq.z * 0.35)
		"rocha_praia":
			# Angular A1/A2/A3 maior (+2 Pedra), mesmo
			# gestor e aparencia propria por indice.
			var apar_praia := RochaComum.aparencia(
				_nodes.size(), rtype)
			rocha_indice = _rochas_gestor.registar(
				String(apar_praia["variante"]), pos,
				apar_praia["escala"],
				float(apar_praia["rumo"]),
				apar_praia["inclinacao"],
				float(apar_praia["enterrado"]))
			# Colisor 2,30 (1,15 + capsula 0,325 = 1,48 m do
			# centro < raio de coleta 1,6 m).
			box_shape.size = Vector3(2.30, 2.30, 2.30)
			shape.position = Vector3(0, 1.15, 0)
		"tabuas":
			# Tabuas de destroco na areia: modelo de
			# poucas caixas grandes fundidas (MultiMesh
			# partilhado por variacao), pousado e
			# estatico (sem balanco, ver _update_nodes).
			# Colisor baixo 1,90x0,35x1,30 rodado com
			# o rumo; face a ~1,28 m do centro com a
			# capsula, dentro do raio de coleta 1,6 m.
			var modelo := TabuasModelo.new()
			modelo.variante = variante
			visual.add_child(modelo)
			visual.rotation.y = rumo
			box_shape.size = Vector3(1.90, 0.35, 1.30)
			shape.position = Vector3(0, 0.17, 0)
			shape.rotation.y = rumo
	shape.shape = box_shape
	body.add_child(shape)
	if rtype in ["palmeira", "coqueiro"]:
		# LOD de vegetação: copa/tronco só dentro do
		# alcance da câmara ortográfica + margem.
		for filho in visual.get_children():
			if filho is GeometryInstance3D:
				(filho as GeometryInstance3D).visibility_range_end = 40.0
				(filho as GeometryInstance3D).visibility_range_end_margin = 0.0
	_nodes.append({
		"type": rtype, "pos": pos, "body": body, "visual": visual,
		"shape": shape, "active": true, "hits": 0,
		"dying": 0.0, "phase": randf() * TAU,
		"rocha_mi": rocha_mi, "rocha_indice": rocha_indice,
		"amontoado_indice": amontoado_indice,
		"estagio": 0, "variante": variante,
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
	# Visual novo da folha de referência (2026-12-13): estrutura
	# de varas amarradas + esteira + folha-cobertor + travesseiro
	# enrolado, fundido numa malha (scripts/cama_folhas.gd). A
	# pegada 2,7 x 1,0 (tamanho do Nino), topo da esteira a 0,22.
	CamaFolhas.construir(body)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.7, 0.30, 1.0)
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
	panel.offset_right = 388.0
	panel.offset_bottom = 128.0
	var pill := IlhaGohud.hud_panel_style(20, 0.88)
	pill.content_margin_left = 8.0
	pill.content_margin_right = 8.0
	# Margens 3 (eram 4): o GoBar da durabilidade tem altura mínima
	# maior que o ProgressBar antigo e a cápsula crescia 2 px —
	# com 3 px a cápsula volta aos 44 px de antes.
	pill.content_margin_top = 3.0
	pill.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", pill)
	canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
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
		lab.add_theme_font_size_override("font_size", 16)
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
	_tool_name_label.add_theme_font_size_override("font_size", 16)
	_tool_name_label.add_theme_color_override("font_color", Color(1, 1, 1))
	tool_top.add_child(_tool_name_label)
	_tool_bar = GoBar.new()
	_tool_bar.label_text = ""
	_tool_bar.readout = GoBar.Readout.NONE
	_tool_bar.thickness = 5
	_tool_bar.segments = 0
	_tool_bar.ink = Color(0.45, 0.75, 0.30)
	_tool_bar.custom_minimum_size = Vector2(64, 6)
	tool_chip.add_child(_tool_bar)
	_update_tool_hud()
	# Botão único de Interação (canto inferior direito, centro
	# do arco; 96 px, principal): a arte da mão/luz do Marcelo,
	# com pulso suave e rótulo do contexto por cima. O toque
	# simula a ação "interagir" do InputMap e a tecla E dispara
	# a mesma ação — cada sistema ouve a ação e só o alvo válido
	# mais perto responde (ver contexto_interacao_atual). A
	# posição vem do arco (layout_action_buttons); os offsets
	# aqui são só um ponto de partida para o _ready. O editor de
	# HUD trata-o como "interagir" (layout antigo "coletar" migra).
	_interact_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_interact_btn.name = "BotaoInteragir"
	_interact_btn.text = ""
	_interact_btn.tooltip_text = "Interagir"
	_interact_btn.focus_mode = Control.FOCUS_NONE
	_interact_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_interact_btn.custom_minimum_size = Vector2(96, 96)
	_interact_btn.icone_nome = "interagir"
	_interact_btn.acao_input = &"interagir"
	_interact_btn.pulso = true
	_interact_btn.add_theme_font_size_override("font_size", 24)
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.offset_left = -140.0
	_interact_btn.offset_top = -140.0
	_interact_btn.offset_right = -44.0
	_interact_btn.offset_bottom = -44.0
	_interact_btn.visible = false
	canvas.add_child(_interact_btn)
	# Rótulo do contexto: pílula centrada por cima do botão,
	# filha dele para acompanhar posição/tamanho do editor de
	# HUD. Não recebe toque (o alvo é o botão) e esconde-se com
	# ele. Largura folgada para "Entregar: Mastro e vela".
	var rotulo_painel := PanelContainer.new()
	rotulo_painel.name = "RotuloInteracao"
	rotulo_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo_painel.set_anchors_preset(Control.PRESET_CENTER)
	# Deslocada para a esquerda: o botão vive junto à borda
	# direita e uma pílula centrada saía do ecrã (captura da
	# auditoria) — a borda direita do rótulo alinha com a do botão.
	rotulo_painel.offset_left = -188.0
	rotulo_painel.offset_right = 48.0
	rotulo_painel.offset_top = -104.0
	rotulo_painel.offset_bottom = -62.0
	var rotulo_estilo := IlhaGohud.hud_panel_style(18, 0.92)
	rotulo_estilo.content_margin_left = 12.0
	rotulo_estilo.content_margin_right = 12.0
	rotulo_estilo.content_margin_top = 5.0
	rotulo_estilo.content_margin_bottom = 5.0
	rotulo_painel.add_theme_stylebox_override("panel", rotulo_estilo)
	_interact_panel = rotulo_painel
	_interact_btn.add_child(rotulo_painel)
	_interact_label = Label.new()
	_interact_label.name = "TextoInteracao"
	_interact_label.text = "Interagir"
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_interact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interact_label.add_theme_font_size_override("font_size", 19)
	_interact_label.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	_interact_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_interact_label.add_theme_constant_override("shadow_offset_x", 1)
	_interact_label.add_theme_constant_override("shadow_offset_y", 1)
	rotulo_painel.add_child(_interact_label)
	# Mensagem curta no fundo, ao centro, acima do joystick —
	# nunca por cima dos contadores nem do objetivo. Pílula de
	# madeira escura com rebordo dourado, como o resto do HUD.
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "MensagemFundo"
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_panel.offset_left = -320.0
	_toast_panel.offset_right = 320.0
	_toast_panel.offset_top = -120.0
	_toast_panel.offset_bottom = -72.0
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
		icon_kind = "tocha" if is_torch_equipped() else "coletar"
	if _tool_icon_wrap != null and icon_kind != _tool_icon_kind:
		_tool_icon_kind = icon_kind
		for child in _tool_icon_wrap.get_children():
			child.queue_free()
		ThemedButtons._draw_icon(_tool_icon_wrap, icon_kind, Vector2(0, 0), 24.0)
	if eq == "":
		_tool_name_label.text = "Tocha" if is_torch_equipped() else "Mãos"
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
	# Interagir no ARCO de ações (IlhaGohud.arc_centers): é o
	# centro do arco. A ranhura "criar" continua a existir na
	# geometria (Dormir e Cancelar reutilizam-na), mas o botão
	# Criar foi aposentado — os crafts básicos vivem no Livro
	# de Sobrevivência da Mochila. Posições a partir do tamanho
	# real do viewport + área segura. Chamado por apply_safe_area
	# e a cada redimensionar (via Main._apply_safe_area).
	if _interact_btn == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centers: Dictionary = IlhaGohud.arc_centers(vp, m)
	IlhaGohud.place_arc_button(_interact_btn, centers["coletar"], vp)


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: a cápsula vive na barra superior do
	# novo HUD (deslocada pelo hud_novo.gd); aviso (fundo, ao
	# centro) por shift_edge; o botão Coletar vai pelo
	# arco, que já inclui as margens (ver layout_action_buttons).
	layout_action_buttons(m)
	IlhaGohud.shift_edge(_toast_panel, "bottom_center", m)


func _toast_eh_coleta(text: String) -> bool:
	return text.begins_with("+") or " (" in text and "/" in text


func _show_toast(text: String) -> void:
	if _toast == null:
		return
	# Avisos importantes não se apagam uns aos outros: objetivo,
	# frio, ferramenta e clima entram numa fila curta. O spam
	# de coleta continua imediato e nunca fica preso na fila.
	if _toast_timer > 0.4 and _toast.text != text \
			and not _toast_eh_coleta(text) \
			and text not in _toast_fila and _toast_fila.size() < 3:
		_toast_fila.append(text)
		return
	if _toast_timer > 0.4 and _toast_eh_coleta(text) \
			and not _toast_eh_coleta(_toast.text):
		return
	_toast.text = text
	if _toast_panel != null:
		_toast_panel.modulate = Color(1, 1, 1, 1)
	_toast_timer = clampf(2.5 + float(text.length()) / 55.0,
		2.5, 4.5)


func _horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Catalogo.horizontal_dist(a, b)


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

const FONTES_POR_RECURSO := {
	"madeira": ["madeira", "tabuas", "arbusto", "palmeira",
		"coqueiro", "arvore_bosque"],
	"folhas": ["folhas", "arbusto", "palmeira", "coqueiro",
		"arvore_bosque"],
	"pedra": ["pedrinhas", "pedra", "rocha_praia", "rocha",
		"areia"],
	"sucata": ["sucata", "areia"],
	"minerio": ["rocha"],
}


func _fonte_acessivel(n: Dictionary) -> bool:
	var req := _required_tool(String(n["type"]))
	return req == "" or (_tools != null and _tools.has_tool(req))


func fonte_mais_proxima(recurso: String) -> Dictionary:
	# Fonte ativa mais próxima que rende o recurso pedido.
	# Prefere sempre uma fonte utilizável com as ferramentas
	# atuais; só aponta uma bloqueada se não houver alternativa.
	if _nino == null or not FONTES_POR_RECURSO.has(recurso):
		return {}
	var tipos: Array = FONTES_POR_RECURSO[recurso]
	var melhor := {}
	var melhor_pontos := 1.0e9
	for n in _nodes:
		if not bool(n["active"]) or String(n["type"]) not in tipos:
			continue
		var dist := _horizontal_dist(_nino.position, n["pos"])
		var acessivel := _fonte_acessivel(n)
		var pontos := dist + (0.0 if acessivel else 1000.0)
		if pontos < melhor_pontos:
			melhor_pontos = pontos
			melhor = {
				"pos": n["pos"], "dist": dist,
				"tipo": String(n["type"]),
				"rotulo": String(TYPE_NAMES.get(
					String(n["type"]), String(n["type"]))),
				"ferramenta": _required_tool(String(n["type"])),
				"acessivel": acessivel,
			}
	return melhor


func fonte_coleta_mais_proxima() -> Dictionary:
	# Para o passo "coletar": qualquer fonte utilizável agora,
	# sem mandar o jogador a uma árvore/rocha sem ferramenta.
	if _nino == null:
		return {}
	var melhor := {}
	var melhor_dist := 1.0e9
	for n in _nodes:
		if not bool(n["active"]) or not _fonte_acessivel(n):
			continue
		var dist := _horizontal_dist(_nino.position, n["pos"])
		if dist < melhor_dist:
			melhor_dist = dist
			melhor = {
				"pos": n["pos"], "dist": dist,
				"tipo": String(n["type"]),
				"rotulo": String(TYPE_NAMES.get(
					String(n["type"]), String(n["type"]))),
				"ferramenta": _required_tool(String(n["type"])),
				"acessivel": true,
			}
	return melhor


static func rumo_ecra(de: Vector3, para: Vector3) -> Dictionary:
	# Câmara isométrica fixa a partir de (+x,+z): direita do
	# ecrã ~= (+x,-z), cima do ecrã no chão ~= (-x,-z).
	var d := Vector2(para.x - de.x, para.z - de.z)
	var dist := d.length()
	if dist < 0.05:
		return {"dist": dist, "angulo": 0.0, "texto": "aqui"}
	var direita := (d.x - d.y) / sqrt(2.0)
	var cima := (-d.x - d.y) / sqrt(2.0)
	var angulo := atan2(-cima, direita)
	var setores := ["para a direita", "para baixo e à direita",
		"para baixo", "para baixo e à esquerda",
		"para a esquerda", "para cima e à esquerda",
		"para cima", "para cima e à direita"]
	var idx := posmod(int(round(angulo / (PI / 4.0))), 8)
	return {"dist": dist, "angulo": angulo,
		"texto": setores[idx]}


func texto_falta_com_fonte(cost: Dictionary) -> String:
	var falta := _missing_for_cost(cost)
	if falta == "":
		return ""
	var partes: Array[String] = []
	for recurso in cost:
		if int(_inventory.get(recurso, 0)) >= int(cost[recurso]):
			continue
		var fonte := fonte_mais_proxima(String(recurso))
		if fonte.is_empty():
			partes.append("sem fonte ativa de %s" %
				String(TYPE_NAMES.get(recurso, recurso)))
			continue
		var rumo := rumo_ecra(_nino.position, fonte["pos"])
		var ferramenta := String(fonte.get("ferramenta", ""))
		var nota_tool := ""
		if ferramenta != "" and not bool(fonte["acessivel"]):
			nota_tool = " (precisa de %s)" % ferramenta
		partes.append("%s a %.0f m, %s%s" % [
			String(fonte["rotulo"]), float(fonte["dist"]),
			String(rumo["texto"]), nota_tool])
	return "Faltam %s. Fonte mais próxima: %s." % [
		falta, "; ".join(partes)]


func is_placing() -> bool:
	return _placing


## Viking/ruínas chamam isto ao consumir o "interagir": os dois
## _unhandled_input recebem o mesmo evento e, depois de o
## diálogo abrir, o contexto recalculado já não inclui o viking
## — sem esta guarda a coleta disparava também no mesmo toque.
func suprimir_coleta_neste_quadro() -> void:
	_suprimir_coleta_ate_quadro = Engine.get_process_frames() + 1


func _contexto_recurso() -> Dictionary:
	var n := _nearest_node()
	if n.is_empty():
		return {}
	var rtype := String(n["type"])
	var rotulo := "Coletar " + String(TYPE_NAMES.get(rtype, rtype))
	var golpes := int(n.get("hits", 0))
	if golpes > 0:
		rotulo += " %d/%d" % [golpes,
			_hits_needed(rtype, get_equipped_tool())]
	return {"origem": "recurso",
		"dist": _horizontal_dist(_nino.position, n["pos"]),
		"rotulo": rotulo, "destaque": n["visual"]}


## Contexto único de interação: junta recurso, ruínas/templo
## (livro_templo.contexto_interacao) e viking
## (missao_viking.contexto_interacao) e devolve só o alvo
## válido mais perto. Em empate exato, o contexto especial
## (falar/girar/ler) vence o recurso, como antes. Sem alvo
## válido devolve {} e o botão fica escondido.
func contexto_interacao_atual() -> Dictionary:
	var candidatos: Array = []
	var pai := get_parent()
	if pai != null:
		for nome_no in ["LivroTemplo", "MissaoViking", "Posicionamento"]:
			var no := pai.get_node_or_null(nome_no)
			if no != null and no.has_method("contexto_interacao"):
				var c: Dictionary = no.call("contexto_interacao")
				if not c.is_empty():
					candidatos.append(c)
	var recurso := _contexto_recurso()
	if not recurso.is_empty():
		candidatos.append(recurso)
	var melhor := {}
	for c in candidatos:
		if melhor.is_empty() or float(c["dist"]) < float(melhor["dist"]):
			melhor = c
	return melhor


func get_contexto_atual() -> Dictionary:
	# Contexto já filtrado pelo bloqueio (posicionar, mochila,
	# dormir...), o mesmo que mostra o botão de Interação.
	# O destaque noturno (rim do interagível) lê daqui.
	return _contexto_atual


func _interacao_bloqueada() -> bool:
	if _placing or _inventory_open:
		return true
	# Deitado na intro/a dormir não é alvo acionável.
	if _nino != null and _nino.has_method("is_lying") \
			and bool(_nino.is_lying()):
		return true
	if _main != null:
		if _main.has_method("is_fainting") and bool(_main.is_fainting()):
			return true
		if _main.has_method("is_settings_open") \
				and bool(_main.is_settings_open()):
			return true
		var missoes := _main.get_node_or_null("Missoes")
		if missoes != null and missoes.has_method("is_sleeping") \
				and bool(missoes.is_sleeping()):
			return true
	return false


# ---------- dureza e ferramentas ----------

func _aplicar_estagio_rocha(n: Dictionary, estagio: int) -> void:
	# Estagio de dano das rochas coletaveis no gestor
	# MultiMesh: A 0/1/2, B 0..4 (geoda encolhe/afunda
	# no gestor). Outros nos nao tem rocha_indice.
	var indice := int(n.get("rocha_indice", -1))
	if indice < 0 or _rochas_gestor == null:
		return
	var maximo := 4 if String(n["type"]) == "rocha" else 2
	var e := clampi(estagio, 0, maximo)
	n["estagio"] = e
	_rochas_gestor.aplicar_estagio(indice, e)


func _esconder_rocha(n: Dictionary) -> void:
	var indice := int(n.get("rocha_indice", -1))
	if indice >= 0 and _rochas_gestor != null:
		_rochas_gestor.esconder(indice)


func get_rochas_gestor() -> Node3D:
	return _rochas_gestor


func _aplicar_estagio_amontoado(n: Dictionary, estagio: int) -> void:
	# 0 inteiro, 1 meio amontoado (animacao de coleta).
	var indice := int(n.get("amontoado_indice", -1))
	if indice < 0 or _amontoados_gestor == null:
		return
	n["estagio"] = clampi(estagio, 0, 1)
	_amontoados_gestor.aplicar_estagio(indice, int(n["estagio"]))


func _esconder_amontoado(n: Dictionary) -> void:
	var indice := int(n.get("amontoado_indice", -1))
	if indice >= 0 and _amontoados_gestor != null:
		_amontoados_gestor.esconder(indice)


func get_amontoados_gestor() -> Node3D:
	return _amontoados_gestor


func get_estagio_amontoado(n: Dictionary) -> int:
	return int(n.get("estagio", 0))


func _aplicar_estagio_arbusto(n: Dictionary, estagio: int) -> void:
	n["estagio"] = estagio
	if String(n.get("bosque_tipo", "")) == "arbusto":
		var bosque := _bosque()
		if bosque != null:
			bosque.aplicar_estagio_arbusto(
				int(n["bosque_indice"]), estagio)
		return
	var visual: Node3D = n["visual"]
	for filho in visual.get_children():
		if filho is MeshInstance3D:
			var longe: bool = String(filho.name).ends_with("Longe")
			(filho as MeshInstance3D).mesh = \
				Arbusto.dados(estagio, longe)["malha"]


func get_estagio_arbusto(n: Dictionary) -> int:
	return int(n.get("estagio", 0))


func get_estagio_rocha(n: Dictionary) -> int:
	return int(n.get("estagio", 0))


func get_estagio_coqueiro(n: Dictionary) -> int:
	return int(n.get("estagio", 0))


func get_estagio_palmeira(n: Dictionary) -> int:
	return int(n.get("estagio", 0))



func _required_tool(rtype: String) -> String:
	# Ferramenta OBRIGATÓRIA para o nó: sem ela, nem um golpe.
	# Regra do Marcelo (2026-12-12): árvores e minérios só com
	# ferramenta específica — palmeira/coqueiro (as árvores de pé
	# coletáveis) só com MACHADO; rocha dura (minério) só com
	# PICARETA. Troncos caídos ("madeira") e montes de folhas
	# ("folhas") NÃO são árvores: continuam à mão, senão o
	# primeiro machado (2 Madeira + 2 Pedra) era impossível de
	# criar e a cadeia da primeira noite quebrava. Rochas
	# grandes (pedra/rocha da praia/minério) só com PICARETA
	# (2026-12-13); as pedrinhas soltas dão a Pedra inicial.
	if rtype in ["palmeira", "coqueiro", "arvore_bosque"]:
		return "machado"
	if rtype in ["rocha", "pedra", "rocha_praia"]:
		return "picareta"
	if rtype == "areia":
		return "pa"
	return ""


func _hits_needed(rtype: String, tool: String) -> int:
	# Golpes para coletar o nó, com a ferramenta equipada (ou à mão).
	match rtype:
		"madeira":
			return 1 if tool == "machado" else 2
		"palmeira", "coqueiro", "arvore_bosque":
			# Só com machado (ver _required_tool) e com
			# resistência (2026-12-13): 3 golpes, com abanão e
			# lascas em cada um; cai e desmonta-se no terceiro.
			return 3
		"folhas":
			# Decisao do Marcelo 2026-12-16: amontoado em
			# 2 toques a mao, +1 Folhas em cada (inteiro ->
			# meio -> coletado).
			return 2
		"arbusto":
			return 2
		"pedra", "rocha_praia":
			# So picareta: 3 golpes, estagios 1 e 2 visiveis.
			return 3
		"pedrinhas":
			return 1
		"tabuas":
			# A mao, um toque (rendimento por variacao).
			return 1
		"sucata":
			return 2 if tool == "picareta" else 3
		"rocha":
			# Resistência do minério (2026-12-13): 5 golpes de
			# picareta (antes 3), lascas de cristal em cada um.
			return 5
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
	if rtype == "tabuas":
		# Pegar tabuas e sempre a mao: sem golpe de
		# ferramenta nem gasto de durabilidade.
		tool = ""
	# Nós que exigem ferramenta específica: sem ela equipada,
	# nem um golpe — avisa e não desconta nada. O botão Interagir
	# continua a aparecer junto ao nó; o toque dá este aviso.
	var req := _required_tool(rtype)
	if req != "" and tool != req:
		match req:
			"machado":
				_show_toast("Precisa de um machado para derrubar a árvore")
			"picareta":
				_show_toast("Precisa de uma picareta para o minério" \
					if rtype == "rocha" else \
					"Precisa de uma picareta para partir a rocha")
			_:
				_show_toast("Precisa de uma pá para escavar a areia")
		return false
	# Golpe: animação da ferramenta (ou pegar, à mão) + abanão do
	# nó + gasto de durabilidade. O progresso vê-se no rótulo
	# do botão ("Coletar Folhas 1/2") e no abanão do nó.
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
	var needed: int = _hits_needed(rtype, tool)
	# Abanão cresce com o dano acumulado: a árvore/rocha lê-se
	# cada vez mais perto de cair.
	# Rochas quase nao inclinam: o abanao grande lia como bug
	# ao rachar (S24); arvores mantem o abanao crescente.
	if rtype in ["pedra", "rocha_praia", "rocha"]:
		# Abanao na instancia MultiMesh (visual e vazio).
		if _rochas_gestor != null:
			_rochas_gestor.abanar(int(n.get("rocha_indice", -1)),
				0.015 + 0.02 * float(int(n["hits"]))
					/ float(needed))
	elif rtype == "folhas":
		# Idem amontoado: abanao em torno da base no gestor.
		if _amontoados_gestor != null:
			_amontoados_gestor.abanar(
				int(n.get("amontoado_indice", -1)), 0.05)
	else:
		visual.rotation.z = 0.08 + 0.10 \
			* float(int(n["hits"])) / float(needed)
	if int(n["hits"]) < needed:
		play_sound("hit")
		# Lascas do impacto nos nós com resistência.
		if _desmontagem != null and rtype in ["palmeira", "coqueiro", "arvore_bosque", "rocha", "pedra", "rocha_praia"]:
			_desmontagem.lascas(n["pos"], rtype,
				(n["pos"] as Vector3) - _nino.position)
		# Rocha comum racha a cada golpe de picareta:
		# 1 = rachada, 2 = muito rachada, 3 = entulho.
		if rtype in ["pedra", "rocha_praia", "rocha"]:
			_aplicar_estagio_rocha(n, int(n["hits"]))
		# Coqueiro danifica-se a cada golpe (folha de estágios
		# 2026-12-13): 1 = entalhe/folhas rasgadas/destroços,
		# 2 = tronco partido e copa descaída; o 3.º derruba.
		if rtype == "coqueiro":
			n["estagio"] = int(n["hits"])
			Coqueiro.aplicar_estagio(visual, n["pos"], int(n["hits"]))
		# Palmeira idem (folha de referência 2026-12-13):
		# 1 = entalhe/folhas rasgadas/folha caída, 2 =
		# tronco partido e copa descaída; o 3.º derruba.
		if rtype == "palmeira":
			n["estagio"] = int(n["hits"])
			Palmeira.aplicar_estagio(visual, n["pos"], int(n["hits"]))
		if rtype == "arbusto":
			n["estagio"] = 1
			_aplicar_estagio_arbusto(n, 1)
		if rtype == "folhas":
			# Primeiro toque: meio amontoado e +1 Folhas
			# (o bonus do facao fica para o toque final,
			# como na coleta antiga de um toque).
			_aplicar_estagio_amontoado(n, 1)
			_inventory["folhas"] = int(_inventory["folhas"]) + 1
			_show_toast("+1 Folhas (%d/%d)" % [int(n["hits"]), needed])
			return true
		if rtype == "arvore_bosque":
			n["estagio"] = int(n["hits"])
			var bosque_golpe := _bosque()
			if bosque_golpe != null:
				bosque_golpe.aplicar_estagio_arvore(
					int(n["bosque_indice"]), int(n["hits"]))
		_show_toast("%s %d/%d" % [String(TYPE_NAMES[rtype]), int(n["hits"]), needed])
		return true
	# Nó completo: sem respawn, dá os recursos. Árvores,
	# minério e rocha comum DESMONTAM-SE em peças
	# (desmontagem.gd — a rocha vira pilha de entulho que
	# assenta e limpa) em vez de encolherem e sumirem; os
	# outros nós mantêm o encolher
	# curto. A rocha dura dá 2 Pedra + 1 Minério; o monte de
	# areia dá 1 Pedra e, de 2 em 2 escavações, +1 Sucata; o
	# facão dá +1 folha de 2 em 2 cortes.
	n["active"] = false
	(n["shape"] as CollisionShape3D).set_deferred("disabled", true)
	var bosque_coleta := _bosque()
	if bosque_coleta != null:
		if String(n.get("bosque_tipo", "")) == "arvore":
			bosque_coleta.aplicar_estagio_arvore(
				int(n["bosque_indice"]), 3)
		elif String(n.get("bosque_tipo", "")) == "arbusto":
			bosque_coleta.aplicar_estagio_arbusto(
				int(n["bosque_indice"]), 2)
	visual.rotation.z = 0.0
	_esconder_rocha(n)
	if rtype == "folhas":
		# Toque final: o meio amontoado encolhe no dying
		# e some; +1 Folhas no match abaixo (total +2).
		_aplicar_estagio_amontoado(n, 1)
	var desmonta: bool = rtype in ["palmeira", "coqueiro", "rocha", "pedra", "rocha_praia"] \
		and _desmontagem != null
	if desmonta:
		n["dying"] = 0.0
		_desmontagem.desmontar_no(n, _nino.position)
	else:
		n["dying"] = 0.30
	match rtype:
		"palmeira", "coqueiro":
			# Tronco vira madeira, copa vira folhas.
			_inventory["madeira"] = int(_inventory["madeira"]) + 2
			_inventory["folhas"] = int(_inventory["folhas"]) + 2
			_show_toast("+2 Madeira, +2 Folhas")
		"arvore_bosque":
			_inventory["madeira"] = int(_inventory["madeira"]) + 2
			_inventory["folhas"] = int(_inventory["folhas"]) + 1
			_show_toast("+2 Madeira, +1 Folhas")
		"rocha_praia":
			_inventory["pedra"] = int(_inventory["pedra"]) + 2
			_show_toast("+2 Pedra")
		"pedrinhas":
			_inventory["pedra"] = int(_inventory["pedra"]) + 1
			_show_toast("+1 Pedra")
		"tabuas":
			var rendimento := int(n.get("variante", 1))
			_inventory["madeira"] = \
				int(_inventory["madeira"]) + rendimento
			_show_toast("+%d Madeira (tábuas)" % rendimento)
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
		"arbusto":
			_inventory["folhas"] = int(_inventory["folhas"]) + 2
			_inventory["madeira"] = int(_inventory["madeira"]) + 1
			_show_toast("+2 Folhas, +1 Madeira (galhos)")
		_:
			_inventory[rtype] = int(_inventory[rtype]) + 1
			_show_toast("+1 " + String(TYPE_NAMES[rtype]))
	_total_collected += 1
	# Quebra a sério nos nós que se desmontam; coleta normal
	# nos outros.
	play_sound("break" if desmonta else
		("madeira" if rtype == "tabuas" else "collect"))
	vibrate(80 if desmonta else 50)
	_update_counters()
	return true



# ---------- Livro de Sobrevivência (catálogo partilhado) ----------
# FONTE ÚNICA da lista de crafts mostrada na Mochila
# (ui/inventory.gd): ordem, nomes de ecrã, descrições, ícones e
# selos vivem aqui; os CUSTOS são lidos dos donos de cada sistema
# (tools.gd: ferramentas/reparo; placement.gd: construções;
# RECIPES acima: tocha/fogueira forte) — nunca duplicados na UI.
# "abrigo" mostra-se "Cabana" (guia do Marcelo) só como rótulo:
# o id interno continua "abrigo" para saves/missões não mudarem.
# Corda é placeholder "Em breve" do guia (sistema não
# existe); a antiga Cerca "Em breve" foi substituida pelos
# muros reais (2026-12-19): 8 entradas de variante com
# seletor de peca no detalhe (inventory.gd compoe o kind
# muro_<variante>_<peca>; custo inicial = reto). Mesa de
# Trabalho e Arvore sao construcoes
# posicionaveis reais (2026-12-14); a Fogueira forte e o
# craft avancado da mesa: selo MESA e travada ate haver uma
# mesa colocada com o Nino perto dela.
func get_recipe(rid: String) -> Dictionary:
	return _recipe(rid).duplicate(true)


func get_survival_book_entries() -> Array:
	var out: Array = []
	for tid in ["machado", "picareta", "pa", "facao"]:
		out.append({
			"id": tid, "kind": "tool", "icon": tid,
			"name": String(_tools.get_tool_name(tid)) if _tools != null else tid,
			"desc": String(_tools.get_tool_desc(tid)) if _tools != null else "",
			"cost": _tools.get_tool_cost(tid) if _tools != null else {},
		})
	var tocha := _recipe("tocha")
	out.append({
		"id": "tocha", "kind": "recipe", "icon": "tocha",
		"name": String(tocha.get("name", "Tocha")),
		"desc": "Luz que acompanha o Nino à noite e aquece.",
		"cost": (tocha.get("cost", {}) as Dictionary).duplicate(),
	})
	for build in [
		["fogueira", "Fogueira", "fogueira",
			"Fogueira para posicionar na ilha. Aquece à noite."],
		["abrigo", "Cabana", "cabana",
			"Cabana simples para posicionar. Protege do frio."],
		["tenda", "Tenda improvisada", "tenda",
			"Tenda de lona para posicionar. Protege do frio e cabe a cama."],
		["caverna", "Abrigo em caverna", "caverna",
			"Caverna de pedra para posicionar. Protege do frio e cabe a cama."],
		["casa_telhado_ceramica", "Casa de telha cerâmica", "casa_telhado_ceramica",
			"Casa fechada de telha cerâmica para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_ardosia", "Casa de ardósia", "casa_telhado_ardosia",
			"Casa de pedra com telhado de ardósia para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_palha", "Casa de palha", "casa_telhado_palha",
			"Casa de telhado de palha íngreme para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_tabuas", "Casa de tábuas", "casa_telhado_tabuas",
			"Casa de telhado de tábuas de uma água para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_verde", "Casa verde esmaltada", "casa_telhado_verde",
			"Casa de telha verde esmaltada com remates para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_mansarda", "Casa mansarda", "casa_telhado_mansarda",
			"Casa mansarda com trapeira para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_piramide_palha", "Casa pirâmide de palha", "casa_telhado_piramide_palha",
			"Casa de telhado pirâmide de palha para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["casa_telhado_concavo", "Casa de beiral levantado", "casa_telhado_concavo",
			"Casa de telhado côncavo com beiral levantado para posicionar. Interior vazio, cabe a cama e protege do frio."],
		["mesa", "Mesa de Trabalho", "mesa",
			"Mesa para posicionar. Perto dela destravam os crafts avançados."],
		["arvore", "Árvore", "arvore",
			"Árvore com lanternas para posicionar. As lanternas acendem à noite."],
		["arvore_carvalho", "Carvalho", "arvore_carvalho",
			"Carvalho grande de copa densa para posicionar. Decora e faz sombra."],
		["arvore_pinheiro", "Pinheiro", "arvore_pinheiro",
			"Pinheiro alto de andares para posicionar. Bom para o bosque."],
		["arvore_palmeira", "Palmeira", "arvore_palmeira",
			"Palmeira inclinada com cocos para posicionar. Boa junto à praia."],
		["arvore_ipe", "Ipê florido", "arvore_ipe",
			"Ipê de copa rosa florida para posicionar. Decora clareiras."],
		["arvore_frutifera", "Árvore frutífera", "arvore_frutifera",
			"Árvore com frutos laranja para posicionar. Decora o acampamento."],
		["arvore_outono", "Árvore de outono", "arvore_outono",
			"Árvore de folhas laranja de outono para posicionar. Decora caminhos."],
		["arvore_mangue", "Mangue", "arvore_mangue",
			"Mangue de raízes em arco para posicionar. Bom junto a margens."],
		["arvore_muda", "Muda de árvore", "arvore_muda",
			"Muda pequena com estaca para posicionar. Opção leve para jardins."],
		["poco", "Poço", "poco",
			"Poço de pedra para posicionar. Interage para encher o balde de água."],
		["bloco_grama_premium", "Grama premium", "bloco_grama_premium",
			"Bloco de grama rico e denso para posicionar. Encosta noutros blocos para fazer canteiros e terreno."],
		["bloco_grama_classico", "Grama clássica", "bloco_grama_classico",
			"Bloco de grama simples e leve para posicionar. Base para canteiros e terreno."],
		["bloco_grama_seco", "Grama seca", "bloco_grama_seco",
			"Bloco de grama seca e alta para posicionar. Bom para zonas secas do terreno."],
		["bloco_grama_florido", "Grama florida", "bloco_grama_florido",
			"Bloco de grama com flores para posicionar. Decora e encosta noutros blocos para fazer canteiros."],
		["bloco_grama_musgo", "Grama musgo", "bloco_grama_musgo",
			"Bloco de musgo escuro e úmido para posicionar. Bom junto a ruínas e margens."],
		["bloco_grama_sombra", "Grama sombra", "bloco_grama_sombra",
			"Bloco de grama de sombra, verde-azulado, para posicionar. Bom para bosque fechado."],
		["bloco_grama_outono", "Grama outono", "bloco_grama_outono",
			"Bloco de folhas caídas de outono para posicionar. Decora caminhos e clareiras."],
		["bloco_grama_areia", "Areia com grama", "bloco_grama_areia",
			"Bloco de areia com grama rala para posicionar. Transição para a praia."],
		["bloco_areia_praia", "Areia de praia", "bloco_areia_praia",
			"Bloco de areia de praia com conchas e estrela-do-mar para posicionar. Encosta noutros blocos para fazer terreno."],
		["bloco_areia_classica", "Areia clássica", "bloco_areia_classica",
			"Bloco de areia simples e leve para posicionar. Base para praias e terreno."],
		["bloco_areia_molhada", "Areia molhada", "bloco_areia_molhada",
			"Bloco de areia molhada e brilhante para posicionar. Bom junto à água."],
		["bloco_areia_duna", "Areia de duna", "bloco_areia_duna",
			"Bloco de duna com capim seco para posicionar. Bom para zonas altas da praia."],
		["bloco_areia_grossa", "Areia grossa", "bloco_areia_grossa",
			"Bloco de areia grossa com cascalho para posicionar. Transição para pedra."],
		["bloco_areia_conchas", "Areia com conchas", "bloco_areia_conchas",
			"Bloco de areia cheio de conchas para posicionar. Decora a praia."],
		["bloco_areia_submersa", "Areia submersa", "bloco_areia_submersa",
			"Bloco de areia sob água turquesa para posicionar. Fundo raso e margens."],
		["bloco_areia_margem", "Areia de margem", "bloco_areia_margem",
			"Bloco de areia de margem com espuma para posicionar. Beira da água."],
		["bloco_pedra_rustica", "Pedra rústica", "bloco_pedra_rustica",
			"Bloco de pedra rústica com pedrinhas para posicionar. Encosta noutros blocos para fazer terreno e muretas."],
		["bloco_pedra_classica", "Pedra clássica", "bloco_pedra_classica",
			"Bloco de pedra simples e leve para posicionar. Base para caminhos e terreno."],
		["bloco_pedra_aparelhada", "Pedra aparelhada", "bloco_pedra_aparelhada",
			"Bloco de pedra aparelhada em fiadas para posicionar. Bom para construção e ruínas."],
		["bloco_pedra_musgo", "Pedra com musgo", "bloco_pedra_musgo",
			"Bloco de pedra com musgo úmido para posicionar. Bom junto a ruínas e margens."],
		["bloco_pedra_rachada", "Pedra rachada", "bloco_pedra_rachada",
			"Bloco de pedra rachada com lascas para posicionar. Ruína e clima."],
		["bloco_pedra_seixos", "Pedra de seixos", "bloco_pedra_seixos",
			"Bloco de seixos arredondados para posicionar. Cascalho e praia de pedra."],
		["bloco_pedra_ardosia", "Ardósia", "bloco_pedra_ardosia",
			"Bloco de ardósia escura e brilhante para posicionar. Bom junto à água."],
		["bloco_pedra_arenito", "Arenito", "bloco_pedra_arenito",
			"Bloco de arenito quente em fiadas para posicionar. Transição da areia."],
		["bloco_agua_turquesa", "Água turquesa", "bloco_agua_turquesa",
			"Bloco sólido de água turquesa para posicionar. Encosta noutros blocos e as faces entre águas somem."],
		["bloco_agua_classica", "Água clássica", "bloco_agua_classica",
			"Bloco sólido de água clássica para posicionar. Base para lagos e canais decorativos."],
		["bloco_agua_profunda", "Água profunda", "bloco_agua_profunda",
			"Bloco sólido de água profunda e escura para posicionar. Fundo de lago e mar."],
		["bloco_agua_rasa", "Água rasa", "bloco_agua_rasa",
			"Bloco sólido de água rasa e clara para posicionar. Margens e praia."],
		["bloco_agua_correnteza", "Água correnteza", "bloco_agua_correnteza",
			"Bloco sólido de água com correnteza para posicionar. Roda para apontar o fluxo."],
		["bloco_agua_espuma", "Água com espuma", "bloco_agua_espuma",
			"Bloco sólido de água com espuma para posicionar. Marola e quebra junto à margem."],
		["bloco_agua_lume", "Água lume", "bloco_agua_lume",
			"Bloco sólido de água lume para posicionar. Brilha à noite como plankton."],
		["bloco_agua_queda", "Água de queda", "bloco_agua_queda",
			"Bloco sólido de água de queda para posicionar. Cachoeira e espuma em anel."],
		["cama", "Cama de folhas", "cama",
			"Cama de folhas para posicionar. Dormir passa a noite."],
	]:
		out.append({
			"id": String(build[0]), "kind": "build",
			"name": String(build[1]), "icon": String(build[2]),
			"desc": String(build[3]),
			"cost": _placement.get_cost(String(build[0])) \
				if _placement != null else {},
		})
	for muro in [
		["pedra_rustica", "Muro de pedra rústica",
			"Muro de pedra rústica para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["pedra_aparelhada", "Muro de pedra aparelhada",
			"Muro de blocos de pedra aparelhada para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["tabuas", "Cerca de tábuas",
			"Cerca de tábuas de madeira para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["taipa", "Parede de taipa",
			"Parede de taipa com telhado de telha para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["tijolo", "Muro de tijolo",
			"Muro de tijolo para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["ruina", "Muro de ruína",
			"Muro de pedra com musgo, em ruína, para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["bambu", "Cerca de bambu",
			"Cerca de varas de bambu amarradas para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
		["palicada", "Paliçada",
			"Paliçada de troncos com ponta para posicionar. Escolhe a peça abaixo; o portão abre e fecha."],
	]:
		out.append({
			"id": "muro_" + String(muro[0]), "kind": "muro",
			"variante": String(muro[0]),
			"name": String(muro[1]),
			"icon": "muro_" + String(muro[0]),
			"desc": String(muro[2]),
			"cost": _placement.get_cost(
				"muro_" + String(muro[0]) + "_reto") \
				if _placement != null else {},
		})
	for breve in [
		["corda", "Corda",
			"Corda feita de folhas, para amarrar construções. (Em breve)", ""],
	]:
		var entrada := {
			"id": String(breve[0]), "kind": "breve", "icon": String(breve[0]),
			"name": String(breve[1]), "desc": String(breve[2]), "cost": {},
		}
		if String(breve[3]) != "":
			entrada["selo"] = String(breve[3])
		out.append(entrada)
	var forte := _recipe("fogueira")
	var entrada_forte := {
		"id": "fogueira_forte", "kind": "mesa", "icon": "fogueira",
		"name": String(forte.get("name", "Fogueira forte")),
		"desc": "Craft avançado da Mesa de Trabalho: evolução da fogueira, chamas e luz maiores, até Nv 3.",
		"cost": (forte.get("cost", {}) as Dictionary).duplicate(),
	}
	# Selo MESA so enquanto estiver travada (sem mesa perto);
	# destravada, o selo some da celula.
	if not _mesa_perto():
		entrada_forte["selo"] = "Mesa"
	out.append(entrada_forte)
	if _tools != null:
		for tid in ["machado", "picareta", "facao", "pa"]:
			if _tools.has_tool(tid) and int(_tools.get_durability(tid)) < 100:
				out.append({
					"id": "reparar_" + tid, "kind": "repair", "tool": tid,
					"icon": tid,
					"name": "Reparar " + String(_tools.get_tool_name(tid)),
					"desc": String(_tools.get_tool_desc(tid)),
					"cost": _tools.get_repair_cost(),
				})
	return out


func get_survival_book_entry(entry_id: String) -> Dictionary:
	for entry in get_survival_book_entries():
		if String(entry.get("id", "")) == entry_id:
			return entry
	return {}


func get_craft_cost(entry: Dictionary) -> Dictionary:
	return (entry.get("cost", {}) as Dictionary).duplicate()


func _mesa_perto() -> bool:
	return _placement != null and _nino != null \
			and _placement.has_method("has_mesa_near") \
			and bool(_placement.has_mesa_near(_nino.position))


func _tem_fogueira_colocada() -> bool:
	return _placement != null \
			and _placement.has_method("get_fire_positions") \
			and not (_placement.get_fire_positions() as Array).is_empty()


func get_survival_book_state(entry: Dictionary) -> Dictionary:
	# Estado de uma entrada do Livro: ok / falta / tens / mesa /
	# breve, com a nota mostrada no detalhe. A UI só desenha isto.
	var kind := String(entry.get("kind", ""))
	var id := String(entry.get("id", ""))
	if kind == "breve":
		return {"estado": "breve",
			"nota": "Em breve — ainda não existe no jogo."}
	if kind == "mesa":
		# Fogueira forte: craft avancado da Mesa de Trabalho.
		if _fire_level >= FIRE_MAX_LEVEL:
			return {"estado": "tens",
				"nota": "Já está no nível máximo (Nv 3)."}
		if not _mesa_perto():
			return {"estado": "mesa",
				"nota": "Requer uma Mesa de Trabalho colocada, com o Nino perto dela."}
		if not _tem_fogueira_colocada():
			return {"estado": "mesa",
				"nota": "Coloca uma Fogueira primeiro — a forte evolui a que já tens."}
		if not can_afford(get_craft_cost(entry)):
			return {"estado": "falta",
				"nota": texto_falta_com_fonte(get_craft_cost(entry))}
		return {"estado": "ok",
			"nota": "Mesa por perto: craft avançado destravado!"}
	if kind == "tool" and _tools != null and _tools.has_tool(id):
		return {"estado": "tens",
			"nota": "Já tens · durabilidade %d" % int(_tools.get_durability(id))}
	if id == "tocha" and _has_torch:
		return {"estado": "tens", "nota": "Já tens uma tocha."}
	if id == "cama" and bed_built():
		return {"estado": "tens", "nota": "Já construída — só há uma cama."}
	var cost := get_craft_cost(entry)
	if kind == "build" and _placement != null \
			and not _placement.can_build(id) and can_afford(cost):
		return {"estado": "tens", "nota": "Limite atingido."}
	if not can_afford(cost):
		return {"estado": "falta",
				"nota": texto_falta_com_fonte(get_craft_cost(entry))}
	return {"estado": "ok", "nota": "Tens todos os materiais!"}


func _recipe(rid: String) -> Dictionary:
	for r in RECIPES:
		if String(r["id"]) == rid:
			return r
	return {}


func _cost_string(recipe: Dictionary) -> String:
	return Catalogo.cost_string(recipe)


func _missing_string(recipe: Dictionary) -> String:
	return Catalogo.missing_string(recipe, _inventory)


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
	if rid == "fogueira":
		# Fogueira forte é craft AVANÇADO da Mesa de
		# Trabalho: so com mesa colocada, Nino perto dela e
		# uma fogueira colocada para evoluir.
		if not _mesa_perto() or not _tem_fogueira_colocada():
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
		# Quem chama a partir da Mochila fecha-a primeiro (o
		# placement recusa com o inventário aberto); os recursos
		# só são gastos ao Confirmar o local.
		return _placement.start_build("cama")
	var recipe := _recipe(rid)
	for k in (recipe["cost"] as Dictionary):
		_inventory[k] = int(_inventory[k]) - int((recipe["cost"] as Dictionary)[k])
	match rid:
		"tocha":
			_has_torch = true
			_torch_equipped = true
			_sync_torch_equipped()
			_update_tool_hud()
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
	return true


func _missing_for_cost(cost: Dictionary) -> String:
	return Catalogo.missing_for_cost(cost, _inventory)


func open_crafting() -> void:
	# Aposentado: o caderno "Criar" já não existe. Os crafts
	# básicos vivem no Livro de Sobrevivência da Mochila
	# (ui/inventory.gd), em qualquer lugar. Mantido como no-op
	# para chamadores antigos não partirem.
	pass


func close_crafting() -> void:
	pass


func is_crafting_open() -> bool:
	# Sem caderno, nunca está aberto. A Mochila aberta já bloqueia
	# movimento/HUD/calor pelos seus próprios caminhos
	# (is_inventory_open), por isso os chamadores antigos podem
	# continuar a perguntar sem mudar de comportamento.
	return false


func _unhandled_input(event: InputEvent) -> void:
	# A posicionar: as teclas E/Esc são do placement.gd — não se
	# coleta durante o posicionamento. Com a Mochila aberta, E
	# também não coleta por trás do painel. A ação "criar" (C)
	# já não abre caderno nenhum: é a Mochila que a ouve para
	# abrir direto no Livro de Sobrevivência.
	if _placing or _inventory_open:
		return
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_action_pressed("interagir"):
		if Engine.get_process_frames() <= _suprimir_coleta_ate_quadro:
			return
		# Só coleta se o recurso for o alvo válido mais perto;
		# falar/girar/ler mais perto ficam com o toque.
		if _interacao_bloqueada():
			return
		var contexto := contexto_interacao_atual()
		if String(contexto.get("origem", "")) == "recurso":
			if _coleta_modo == 2 and _coleta_automatica:
				_coleta_automatica = false
				_buffer_interagir_t = 0.0
				_show_toast("Coleta automática desligada")
				return
			if _coleta_modo == 2:
				_coleta_automatica = true
			if not collect_nearest():
				# Toque durante o golpe anterior fica em buffer
				# curto em vez de se perder.
				_buffer_interagir_t = 0.30


func _update_nodes(delta: float) -> void:
	for n in _nodes:
		var visual: Node3D = n["visual"]
		if float(n["dying"]) > 0.0:
			n["dying"] = float(n["dying"]) - delta
			var f: float = maxf(float(n["dying"]) / 0.30, 0.01)
			visual.scale = Vector3.ONE * f
			if String(n["type"]) == "folhas" \
					and _amontoados_gestor != null:
				_amontoados_gestor.encolher(
					int(n.get("amontoado_indice", -1)), f)
			if float(n["dying"]) <= 0.0:
				_esconder_amontoado(n)
				(n["body"] as Node3D).visible = false
				# SEM respawn: o nó fica coletado a sessão toda.
		elif bool(n["active"]):
			# Pedras e minérios são ESTÁTICOS (pedido do Marcelo,
			# 2026-12-13): assentados no chão, sem flutuar nem
			# pulsar. Os outros nós balançam para se lerem
			# coletáveis. O abanão do golpe (rotation.z abaixo)
			# é feedback de interação e mantém-se.
			if String(n["type"]) in ["pedra", "rocha_praia", "rocha", "pedrinhas", "folhas", "tabuas"]:
				visual.position.y = 0.0
				visual.scale = Vector3.ONE
			else:
				visual.position.y = 0.10 + sin(_time * 2.0 + float(n["phase"])) * 0.06
				var p: float = 1.0 + sin(_time * 2.0 + float(n["phase"])) * 0.03
				visual.scale = Vector3(p, p, p)
			# Abanão do golpe: volta devagar a 0 depois do golpe.
			visual.rotation.z = lerpf(visual.rotation.z, 0.0, delta * 4.0)
		# Nó inativo (coletado): não faz nada — não volta.


func aquecimento_pendente() -> int:
	# Passos de aquecimento que faltam: fila das arvores
	# (uma construcao sincrona de estagios por passo) +
	# no atual por libertar + gestores/desmontagem.
	var total := _preaquecer_fila.size() \
		+ (1 if _aquecimento_atual != null else 0)
	for gestor in [_rochas_gestor, _amontoados_gestor, _desmontagem]:
		if gestor != null and gestor.has_method("aquecimento_pendente"):
			total += int(gestor.aquecimento_pendente())
	return total


func preaquecer_passo() -> void:
	# UM passo de aquecimento: constroi os estagios de UMA
	# arvore (trabalho sincrono, o custo que o Marcelo
	# sentia como leve travada logo apos o loading quando
	# a fila so drenava ja no jogo) e avanca os gestores.
	# A montagem por etapas chama isto um passo por quadro
	# atras do overlay do loading; na execucao direta da
	# cena, o _process chama-o nos primeiros quadros.
	if _aquecimento_atual != null:
		# Ja foi desenhado um quadro debaixo da ilha: upload
		# GPU e shader quentes, pode sair.
		_aquecimento_atual.queue_free()
		_aquecimento_atual = null
	if not _preaquecer_fila.is_empty():
		var item: Array = _preaquecer_fila.pop_front()
		match String(item[0]):
			"palmeira":
				_aquecimento_atual = Palmeira.preaquecer(item[1])
			"coqueiro":
				_aquecimento_atual = Coqueiro.preaquecer(item[1])
			_:
				_aquecimento_atual = Node3D.new()
		add_child(_aquecimento_atual)
	for gestor in [_rochas_gestor, _amontoados_gestor, _desmontagem]:
		if gestor != null and gestor.has_method("preaquecer_passo"):
			gestor.preaquecer_passo()


func _process(delta: float) -> void:
	_time += delta
	# Acessibilidade/coletas repetidas: segurar Interagir repete
	# apenas sobre recurso, ao ritmo do golpe; um toque em buffer
	# tambem executa quando o golpe anterior termina. Dialogos,
	# construcoes e ruinas continuam a exigir toque deliberado.
	_buffer_interagir_t = maxf(_buffer_interagir_t - delta, 0.0)
	_repetir_interagir_t = maxf(_repetir_interagir_t - delta, 0.0)
	if _coleta_automatica and (_placing or _inventory_open \
			or _interacao_bloqueada()):
		_coleta_automatica = false
	if not _placing and not _inventory_open and not _interacao_bloqueada():
		var segurar_repete := _coleta_modo == 0 \
			and Input.is_action_pressed("interagir")
		var alternancia_repete := _coleta_modo == 2 \
			and _coleta_automatica
		var quer_repetir := _buffer_interagir_t > 0.0 or \
			((segurar_repete or alternancia_repete) \
			and _repetir_interagir_t <= 0.0)
		if quer_repetir:
			var ctx_rep := contexto_interacao_atual()
			if String(ctx_rep.get("origem", "")) == "recurso":
				var a_golpear: bool = _nino != null and _nino.has_method("is_swinging") and bool(_nino.is_swinging())
				if not a_golpear:
					collect_nearest()
					_buffer_interagir_t = 0.0
					# Mesmo sem ferramenta, segurar nao repete o aviso
					# a cada quadro.
					_repetir_interagir_t = 0.35
	if _coleta_automatica:
		var ctx_auto := contexto_interacao_atual()
		if String(ctx_auto.get("origem", "")) != "recurso":
			_coleta_automatica = false
	preaquecer_passo()
	_update_nodes(delta)
	# A tocha fica sempre vertical no mundo: compensa a rotação do
	# braço que a segura (direito, ou esquerdo quando há ferramenta
	# na direita) a cada quadro.
	if _torch != null and _torch.visible and _nino != null:
		var arm: Node3D = _torch.get_parent() as Node3D
		if arm != null:
			_torch.rotation.x = -arm.rotation.x
	# Botão único de Interação: só com um alvo válido perto
	# (recurso, viking ou ruínas), sempre o mais perto, com o
	# rótulo do contexto. A posicionar, com Mochila/Configurações
	# abertas, a dormir ou a desmaiar, esconde-se — o Confirmar
	# do posicionamento ocupa a mesma ranhura do arco.
	_contexto_atual = {} if _interacao_bloqueada() \
		else contexto_interacao_atual()
	_interact_btn.visible = not _contexto_atual.is_empty()
	# O editor de HUD força o botão visível para arrastar; o
	# rótulo só acompanha com contexto real (não tapa o editor).
	if _interact_panel != null:
		_interact_panel.visible = not _contexto_atual.is_empty()
	if _interact_btn.visible:
		var rotulo := String(_contexto_atual.get("rotulo", "Interagir"))
		if _icones_texto:
			var simbolo := "◆ "
			match String(_contexto_atual.get("origem", "")):
				"viking":
					simbolo = "! "
				"ruinas":
					simbolo = "▲ "
				"construcao":
					simbolo = "■ "
			if _coleta_automatica:
				simbolo = "▶ "
			rotulo = simbolo + rotulo
		if _interact_label.text != rotulo:
			_interact_label.text = rotulo
		if _interact_btn.tooltip_text != rotulo:
			_interact_btn.tooltip_text = rotulo
	# Mensagem some devagar (o fade é na pílula, não no texto).
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and not _toast_fila.is_empty():
			var proximo: String = _toast_fila.pop_front()
			_toast_timer = 0.0
			_show_toast(proximo)
		elif _toast_panel != null:
			if _toast_timer <= 0.0:
				_toast_panel.modulate = Color(1, 1, 1, 0)
			elif _toast_timer < 0.5:
				_toast_panel.modulate = Color(1, 1, 1, _toast_timer * 2.0)
