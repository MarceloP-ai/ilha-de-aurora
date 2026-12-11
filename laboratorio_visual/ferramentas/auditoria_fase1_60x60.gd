extends SceneTree
## Auditoria Fase 1 — ilha 60x60 em PRODUÇÃO (SÓ LEITURA, exceto o
## teste de migração de save, que escreve e apaga user://ilha_save.cfg).
## Instancia res://scenes/main.tscn e verifica: células/áreas,
## clearances de água, regras espuma/órfãos, âncoras, os 80 nós de
## recurso e os 16 adereços em terra, spawn do Nino, passo 0 das
## missões, calor 100.0 de dia, drenagem noturna no spawn e
## recarga junto à fogueira nova (15,5), validação de posicionar
## nas zonas externas, migração de save v1 -> v2, duas travessias
## e draw calls. Nada é alterado no projeto.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_fase1_60x60.gd
##   (Xvfb + opengl3 para draw calls reais)

const ITEM_SAND := 0
const ITEM_GRASS := 1
const ITEM_WATER := 2
const ITEM_FOAM := 3
const ITEM_SAND_LIGHT := 4
const ITEM_GRASS_DARK := 5

var _main: Node3D
var _grid: GridMap
var _erros := 0

func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FASE1: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	_medir()
	_ancoras_e_nos()
	_spawn_e_sistemas()
	await _teste_migracao_save()
	await _teste_calor_noite()
	_teste_posicionar()
	await _travessia(Vector3(-28, 2.0, 3), Vector3(28, 1.0, 3), "OESTE->LESTE (z=3)")
	await _travessia(Vector3(3, 2.0, -28), Vector3(3, 1.0, 28), "NORTE->SUL (x=3)")
	_desempenho()
	print("FASE1 AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)

func _medir() -> void:
	_grid = _main.get_node("GridMap") as GridMap
	var nino := _main.get_node("Nino") as Node3D
	var cam := _main.get_node("Camera3D") as Camera3D
	var base := _main.get_node("BaseIlha") as MeshInstance3D
	print("=== FASE1 MEDICAO (producao, main.tscn) ===")
	var counts := {}
	var cells := _grid.get_used_cells()
	print("celulas totais no GridMap = ", cells.size())
	for c in cells:
		var item: int = _grid.get_cell_item(c)
		counts[item] = int(counts.get(item, 0)) + 1
	var nomes := {0: "Areia", 1: "Grama", 2: "Agua", 3: "Espuma", 4: "AreiaClara", 5: "GramaEscura"}
	for item in [0, 1, 2, 3, 4, 5]:
		print("item ", item, " ", nomes[item], ": n=", int(counts.get(item, 0)))
	var terra_n := 0
	var areia_n := 0
	var sul_n := 0
	var agua_n := 0
	var terra_min := Vector3i(999, 999, 999)
	var terra_max := Vector3i(-999, -999, -999)
	for c in cells:
		var item: int = _grid.get_cell_item(c)
		if item == ITEM_WATER or item == ITEM_FOAM:
			agua_n += 1
		else:
			terra_n += 1
			terra_min = Vector3i(mini(terra_min.x, c.x), mini(terra_min.y, c.y), mini(terra_min.z, c.z))
			terra_max = Vector3i(maxi(terra_max.x, c.x), maxi(terra_max.y, c.y), maxi(terra_max.z, c.z))
		if item == ITEM_SAND or item == ITEM_SAND_LIGHT:
			areia_n += 1
			if c.z >= 12:
				sul_n += 1
	print("TERRA total: n=", terra_n, " area=", terra_n, " m2 | bbox x[", terra_min.x, "..", terra_max.x, "] z[", terra_min.z, "..", terra_max.z, "]")
	print("AREIA total (0+4): n=", areia_n, " | PRAIA SUL (z>=12): n=", sul_n)
	print("AGUA+ESPUMA (2,3): n=", agua_n)
	if cells.size() != 5184:
		_falha("GridMap devia ter 5184 celulas, tem %d" % cells.size())
	if terra_n != 2793:
		print("NOTA: terra=", terra_n, " (sonda do laboratorio: 2793 — diferenca esperada so se a geracao divergir)")
	print("NINO spawn = ", nino.position, " island_limit = ", nino.get("island_limit"), " island_limit_east = ", nino.get("island_limit_east"))
	if not is_equal_approx(float(nino.get("island_limit")), 30.5):
		_falha("island_limit devia ser 30.5")
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nome_dir := "LESTE(+x)" if dir == Vector2i(1, 0) else ("OESTE(-x)" if dir == Vector2i(-1, 0) else ("SUL(+z)" if dir == Vector2i(0, 1) else "NORTE(-z)"))
		var p := Vector2i(0, 0)
		var achou := false
		for k in range(1, 41):
			p = Vector2i(dir.x * k, dir.y * k)
			var item: int = _grid.get_cell_item(Vector3i(p.x, -1, p.y))
			if item == ITEM_WATER or item == ITEM_FOAM:
				achou = true
				break
		if achou:
			var origem: Vector3 = _grid.map_to_local(Vector3i(p.x, -1, p.y))
			var dist_spawn: float
			if dir.x != 0:
				dist_spawn = absf(origem.x - 0.5 * signf(float(dir.x)) - nino.position.x)
			else:
				dist_spawn = absf(origem.z - 0.5 * signf(float(dir.y)) - nino.position.z)
			print("AGUA ", nome_dir, ": primeira celula agua/espuma em ", p, " | dist. do spawn=", snappedf(dist_spawn, 0.01), " m")
		else:
			_falha("AGUA " + nome_dir + ": sem agua ate 40 celulas")
	var erros_regras := 0
	for c in cells:
		if c.y == -1:
			var item: int = _grid.get_cell_item(c)
			var vizinha_terra := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if bool(_main.call("_is_land", c.x + d.x, c.z + d.y)):
					vizinha_terra = true
			if item == ITEM_FOAM and not vizinha_terra:
				erros_regras += 1
			if item == ITEM_WATER and vizinha_terra:
				erros_regras += 1
		if c.y == 0:
			if not bool(_main.call("_is_land", c.x, c.z)):
				erros_regras += 1
	print("REGRAS espuma/orfaos: erros=", erros_regras)
	if erros_regras != 0:
		_falha("regras espuma/orfaos com %d erros" % erros_regras)
	var bm := base.mesh as BoxMesh
	print("BASE BaseIlha: tamanho=", bm.size, " posicao=", base.position, " topo_y=", base.position.y + bm.size.y / 2.0)
	if not is_equal_approx(bm.size.x, 73.0) or not is_equal_approx(bm.size.z, 73.0):
		_falha("base devia ser 73x73, e %s" % str(bm.size))
	print("CAMERA: posicao=", cam.position, " size=", cam.size, " | largura visivel a 1280x720 = ", snappedf(cam.size * 1280.0 / 720.0, 0.01), " m")
	if not is_equal_approx(cam.size, 12.5):
		_falha("camara devia continuar 12.5")

func _celula_terra_em(pos: Vector3) -> bool:
	var cell := Vector3i(int(floor(pos.x)), 0, int(floor(pos.z)))
	var item: int = _grid.get_cell_item(cell)
	if item == ITEM_SAND or item == ITEM_GRASS or item == ITEM_SAND_LIGHT or item == ITEM_GRASS_DARK:
		return true
	var item1: int = _grid.get_cell_item(Vector3i(cell.x, 1, cell.z))
	return item1 == ITEM_GRASS

func _ancoras_e_nos() -> void:
	print("=== FASE1 ANCORAS / NOS / ADERECOS ===")
	for a in [[Vector2i(-22, 5), "DESTROCOS", ITEM_SAND], [Vector2i(15, 5), "FOGUEIRA", ITEM_GRASS], [Vector2i(8, -5), "ABRIGO", ITEM_GRASS]]:
		var cell: Vector2i = a[0]
		var item: int = _grid.get_cell_item(Vector3i(cell.x, 0, cell.y))
		var esperado: int = a[2]
		var ok := item == esperado or item == ITEM_SAND_LIGHT or item == ITEM_GRASS_DARK
		print("ANCORA ", a[1], " ", cell, ": item_y0=", item, " (esperado ", esperado, " ou variante) ok=", ok)
		if not ok:
			_falha("ancora %s em item %d, esperado %d" % [a[1], item, esperado])
	for mc in [Vector2i(20, -8), Vector2i(21, -8), Vector2i(20, -7), Vector2i(21, -7)]:
		var item1: int = _grid.get_cell_item(Vector3i(mc.x, 1, mc.y))
		print("MORRO ", mc, ": item_y1=", item1)
		if item1 != ITEM_GRASS:
			_falha("morro %s sem grama em y=1" % str(mc))
	var rec := _main.get_node("Recursos")
	print("FIRE_POS (recursos) = ", rec.call("get_fire_pos"))
	var nos: Array = rec.call("get_nodes")
	print("NOS de recurso: n=", nos.size())
	if nos.size() != 80:
		_falha("deviam ser 80 nos, sao %d" % nos.size())
	var fora := 0
	for n in nos:
		var pos: Vector3 = n["pos"]
		if not _celula_terra_em(pos):
			fora += 1
			print("NO fora da terra: ", n["type"], " ", pos)
	print("NOS fora da terra: ", fora)
	if fora != 0:
		_falha("%d nos fora da terra" % fora)
	var nomes_props := ["Pedra1", "Pedra2", "Pedra3", "Pedra4", "Pedra5", "Pedra6", "Pedra7", "Arbusto1", "Arbusto2", "Arbusto3", "Arbusto4", "Arbusto5", "Arbusto6", "Destrocos1", "Destrocos2", "Destrocos3"]
	var props_fora := 0
	for pn in nomes_props:
		var pnode := _main.get_node_or_null(pn) as Node3D
		if pnode == null:
			_falha("adereco em falta: " + pn)
			continue
		if not _celula_terra_em(pnode.position):
			props_fora += 1
			print("ADERECO fora da terra: ", pn, " ", pnode.position)
	print("ADERECOS: n=", nomes_props.size(), " fora da terra=", props_fora)
	if props_fora != 0:
		_falha("%d aderecos fora da terra" % props_fora)

func _spawn_e_sistemas() -> void:
	print("=== FASE1 SPAWN / SISTEMAS (dia) ===")
	var nino := _main.get_node("Nino") as CharacterBody3D
	print("NINO pos=", nino.position, " is_on_floor=", nino.is_on_floor())
	if not nino.is_on_floor():
		_falha("Nino nao esta no chao no spawn")
	if absf(nino.position.x) > 0.01 or absf(nino.position.z) > 0.01 or absf(nino.position.y - 1.0) > 0.05:
		_falha("Nino devia acordar em (0,1,0), esta em %s" % str(nino.position))
	var mis := _main.get_node("Missoes")
	print("MISSOES passo=", mis.call("get_step_index"), " texto=", mis.call("get_step_text"))
	if int(mis.call("get_step_index")) != 0:
		_falha("missoes deviam comecar no passo 0")
	var calor := _main.get_node("CalorNoite")
	print("CALOR (dia) = ", calor.call("get_warmth"))
	if not is_equal_approx(float(calor.call("get_warmth")), 100.0):
		_falha("calor de dia devia ser 100.0")
	var dia_noite := _main.get_node("CicloDiaNoite")
	print("HORA = ", dia_noite.call("get_hour"))

func _teste_migracao_save() -> void:
	print("=== FASE1 MIGRACAO SAVE v1 -> v2 ===")
	var save := _main.get_node("GuardarJogo")
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 1)
	cfg.set_value("nino", "x", 8.0)
	cfg.set_value("nino", "z", -4.0)
	cfg.set_value("nino", "rot", 0.5)
	cfg.set_value("time", "hour", 10.0)
	cfg.set_value("warmth", "value", 100.0)
	cfg.set_value("game", "resources", {"inventory": {}, "total": 0, "dig": 0, "fire_level": 0, "fire_pos": [6.0, 2.0], "has_torch": false, "collected": [], "hits": [], "beds": []})
	cfg.set_value("game", "tools", {})
	cfg.set_value("game", "missions", {"step": 0, "done": false})
	cfg.set_value("game", "placement", {"placed": [], "shelter": [3.0, -2.0, 0.0], "fire": [6.0, 2.0, 0.0]})
	var err := cfg.save("user://ilha_save.cfg")
	print("save v1 escrito: err=", err)
	var nino := _main.get_node("Nino") as Node3D
	var ok: bool = save.call("load_game")
	print("load_game v1: ok=", ok, " nino=", nino.position, " (esperado ~(20,1,-10))")
	if not ok:
		_falha("load_game recusou o save v1")
	if absf(nino.position.x - 20.0) > 0.01 or absf(nino.position.z + 10.0) > 0.01:
		_falha("migracao v1: Nino devia estar em (20,1,-10), esta em %s" % str(nino.position))
	var rec := _main.get_node("Recursos")
	var fp: Vector3 = rec.call("get_fire_pos")
	print("fire_pos depois da migracao = ", fp, " (esperado (15,1,5))")
	if absf(fp.x - 15.0) > 0.01 or absf(fp.z - 5.0) > 0.01:
		_falha("migracao v1: fire_pos devia ser (15,1,5), e %s" % str(fp))
	# Repor o Nino no spawn e apagar o save de teste.
	nino.position = Vector3(0, 1.0, 0)
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame

func _teste_calor_noite() -> void:
	print("=== FASE1 CALOR NOTURNO ===")
	var dia_noite := _main.get_node("CicloDiaNoite")
	var calor := _main.get_node("CalorNoite")
	var nino := _main.get_node("Nino") as Node3D
	dia_noite.call("set_time_of_day", 23.0)
	for i in range(30):
		await physics_frame
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame
	var antes: float = calor.call("get_warmth")
	for i in range(360):
		await physics_frame
	var depois: float = calor.call("get_warmth")
	print("CALOR noite no spawn: antes=", snappedf(antes, 0.01), " depois de ~6 s=", snappedf(depois, 0.01), " (esperado cair ~10)")
	if depois >= antes:
		_falha("calor nao caiu de noite no spawn (antes %s, depois %s)" % [str(antes), str(depois)])
	nino.position = Vector3(15, 1.0, 5)
	for i in range(10):
		await physics_frame
	var junto_antes: float = calor.call("get_warmth")
	for i in range(360):
		await physics_frame
	var junto_depois: float = calor.call("get_warmth")
	print("CALOR noite junto a fogueira (15,5): antes=", snappedf(junto_antes, 0.01), " depois de ~6 s=", snappedf(junto_depois, 0.01), " (esperado subir)")
	if junto_depois <= junto_antes:
		_falha("calor nao subiu junto a fogueira nova (antes %s, depois %s)" % [str(junto_antes), str(junto_depois)])
	dia_noite.call("set_time_of_day", 10.0)
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame

func _teste_posicionar() -> void:
	print("=== FASE1 VALIDACAO POSICIONAR ===")
	var pl := _main.get_node("Posicionamento")
	var testes := [
		[Vector2i(25, 10), "fogueira", true],
		[Vector2i(0, 20), "abrigo", true],
		[Vector2i(-24, -6), "fogueira", true],
		[Vector2i(33, 0), "fogueira", false],
		[Vector2i(0, 33), "fogueira", false],
		[Vector2i(20, -8), "fogueira", false],
	]
	for t in testes:
		var got: bool = pl.call("_validate", t[0], t[1])
		print("validate ", t[0], " ", t[1], ": ", got, " (esperado ", t[2], ")")
		if got != bool(t[2]):
			_falha("validate %s %s devia ser %s, foi %s" % [str(t[0]), t[1], str(t[2]), str(got)])
	print("_is_land(25,-8)=", pl.call("_is_land", 25, -8), " _is_land(34,0)=", pl.call("_is_land", 34, 0))

func _travessia(inicio: Vector3, alvo: Vector3, rotulo: String) -> void:
	# Travessia com desvios (BFS): a ilha tem 80 nós e 16 adereços
	# com colisão — nenhuma reta costa-a-costa está livre. O corpo
	# segue waypoints por células de terra com folga >= 1,3 m de
	# nós/adereços/morro. Isto prova que a ilha se atravessa a pé
	# (o Nino contorna obstáculos da mesma forma).
	var rota: Array = _rota(inicio, alvo)
	if rota.is_empty():
		_falha("travessia %s: sem rota BFS" % rotulo)
		return
	print("TRAVESSIA ", rotulo, ": waypoints=", rota.size())
	var corpo := CharacterBody3D.new()
	corpo.name = "SondaTravessia"
	corpo.floor_snap_length = 0.1
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.325
	capsula.height = 2.21
	forma.shape = capsula
	corpo.add_child(forma)
	# Posição ANTES de entrar na árvore: o corpo nasce a (0,0,0)
	# se a posição for posta depois do add_child, e o Nino (que
	# está no spawn) é carregado como plataforma até ao destino
	# da sonda — foi o que parou as travessias da primeira
	# auditoria (sonda presa com o Nino em cima).
	corpo.position = Vector3(inicio.x, 2.5, inicio.z)
	root.add_child(corpo)
	for i in range(30):
		await physics_frame
	var frames := 0
	var parado := 0
	var ultimo := corpo.position
	var wp_i := 0
	var chegou := false
	while frames < 7200 and wp_i < rota.size():
		await physics_frame
		frames += 1
		var wp: Vector3 = rota[wp_i]
		var d := Vector2(wp.x - corpo.position.x, wp.z - corpo.position.z)
		if d.length() < 0.7:
			wp_i += 1
			continue
		var dir := Vector2(d.x, d.y).normalized()
		var v := corpo.velocity
		v.x = dir.x * 5.0
		v.z = dir.y * 5.0
		if corpo.is_on_floor():
			v.y = 0.0
		else:
			v.y -= 20.0 / 60.0
		corpo.velocity = v
		corpo.move_and_slide()
		if corpo.position.distance_to(ultimo) < 0.01:
			parado += 1
		else:
			parado = 0
			ultimo = corpo.position
		if parado > 180:
			break
	var fim: Vector3 = corpo.position
	var dist_alvo := Vector2(fim.x - alvo.x, fim.z - alvo.z).length()
	chegou = dist_alvo < 1.5 and wp_i >= rota.size()
	var tempo := float(frames) / 60.0
	print("TRAVESSIA ", rotulo, ": chegou=", chegou, " tempo=", snappedf(tempo, 0.01), " s (", frames, " frames) | fim=", fim, " alvo=", alvo, " | dist. reta=", snappedf(Vector2(alvo.x - inicio.x, alvo.z - inicio.z).length(), 0.01), " m")
	if not chegou:
		_falha("travessia %s nao chegou (fim %s, waypoint %d/%d)" % [rotulo, str(fim), wp_i, rota.size()])
	corpo.queue_free()

func _celula_livre_proxima(cell: Vector2i, livre: Dictionary) -> Vector2i:
	# A célula livre mais próxima de cell (a própria incluída),
	# por anéis de distância de Manhattan até 6 células.
	if livre.has(cell):
		return cell
	for raio in range(1, 7):
		for dx in range(-raio, raio + 1):
			for dz in [-raio, raio]:
				var c := Vector2i(cell.x + dx, cell.y + dz)
				if livre.has(c):
					return c
		for dz in range(-raio + 1, raio):
			for dx in [-raio, raio]:
				var c2 := Vector2i(cell.x + dx, cell.y + dz)
				if livre.has(c2):
					return c2
	return Vector2i(999, 999)

func _rota(inicio: Vector3, alvo: Vector3) -> Array:
	# BFS 4-vizinhos em células de terra com folga de obstáculos.
	var rec := _main.get_node("Recursos")
	var obstaculos: Array = []
	for n in (rec.call("get_nodes") as Array):
		var pos: Vector3 = n["pos"]
		obstaculos.append(Vector2(pos.x, pos.z))
	for pn in ["Pedra1", "Pedra2", "Pedra3", "Pedra4", "Pedra5", "Pedra6", "Pedra7", "Arbusto1", "Arbusto2", "Arbusto3", "Arbusto4", "Arbusto5", "Arbusto6", "Destrocos1", "Destrocos2", "Destrocos3"]:
		var pnode := _main.get_node_or_null(pn) as Node3D
		if pnode != null:
			obstaculos.append(Vector2(pnode.position.x, pnode.position.z))
	var morro := [Vector2i(20, -8), Vector2i(21, -8), Vector2i(20, -7), Vector2i(21, -7)]
	var livre := {}
	for cx in range(-31, 32):
		for cz in range(-31, 32):
			if not bool(_main.call("_is_land", cx, cz)):
				continue
			if Vector2i(cx, cz) in morro:
				continue
			var centro := Vector2(float(cx) + 0.5, float(cz) + 0.5)
			var ok := true
			for o in obstaculos:
				if centro.distance_to(o) < 1.3:
					ok = false
					break
			if ok:
				livre[Vector2i(cx, cz)] = true
	var partida := Vector2i(int(floor(inicio.x)), int(floor(inicio.z)))
	var chegada := Vector2i(int(floor(alvo.x)), int(floor(alvo.z)))
	# A célula exata do alvo pode ser água (a costa tem jitter):
	# usa-se a célula livre mais próxima do alvo/partida.
	partida = _celula_livre_proxima(partida, livre)
	chegada = _celula_livre_proxima(chegada, livre)
	if partida == Vector2i(999, 999) or chegada == Vector2i(999, 999):
		print("ROTA: sem celula livre perto de partida/chegada: ", partida, " ", chegada)
		return []
	var anterior := {}
	var fila: Array = [partida]
	anterior[partida] = partida
	var cabeca := 0
	while cabeca < fila.size():
		var atual: Vector2i = fila[cabeca]
		cabeca += 1
		if atual == chegada:
			break
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var viz: Vector2i = atual + dv
			if livre.has(viz) and not anterior.has(viz):
				anterior[viz] = atual
				fila.append(viz)
	if not anterior.has(chegada):
		return []
	var caminho: Array = []
	var c := chegada
	while c != partida:
		caminho.push_front(c)
		c = anterior[c]
	caminho.push_front(partida)
	var rota: Array = []
	for cell in caminho:
		rota.append(Vector3(float(cell.x) + 0.5, 0.0, float(cell.y) + 0.5))
	return rota

func _desempenho() -> void:
	for i in range(90):
		await process_frame
	var rs := RenderingServer
	print("DESEMPENHO: draw_calls=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
