extends SceneTree
## Auditoria: abrigo em caverna GLB em PRODUCAO
## (2026-12-14) -- Livro de Sobrevivencia, fantasma com a
## mesma geometria do GLB, custo 8 Pedra + 4 Madeira +
## 2 Folhas cobrado so ao Confirmar, pegada com pedras
## de borda, rotacao, cama dentro nas duas ordens,
## entrada pelo corredor, casca desvanece, calor,
## dormir/acordar, mover com a cama, remover com
## reembolso de metade, save/load e save antigo sem
## caverna. Uso Xvfb 1280x720 opengl3, args:
##   -- <fantasma> <exterior> <interior> <noite> <mochila>

var _main: Node3D
var _erros := 0
var _caps := {}


func _ok(c: bool, n: String) -> void:
	if c:
		print("OK   ", n)
	else:
		_erros += 1
		printerr("FALHA ", n)


func _esperar(n: int) -> void:
	for i in range(n):
		await physics_frame
	for i in range(3):
		await process_frame


func _cap(nome: String) -> void:
	await _esperar(15)
	var err := root.get_texture().get_image().save_png(String(_caps[nome]))
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _caps[nome])


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _place() -> Node:
	return _main.get_node("Posicionamento")


func _nova_cena() -> void:
	if _main != null:
		root.remove_child(_main)
		_main.queue_free()
		await _esperar(10)
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(_main)
	await _esperar(30)
	Input.action_press("move_right")
	await _esperar(20)
	Input.action_release("move_right")
	var espera := 0
	while bool(_nino().call("is_busy")) and espera < 300:
		await physics_frame
		espera += 1
	var inv: Dictionary = _rec().get("_inventory")
	inv["madeira"] = 50
	inv["folhas"] = 50
	inv["pedra"] = 50
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)


func _celula_livre(kind: String) -> Vector2i:
	_nino().position = Vector3(0, 1, 0)
	_nino().velocity = Vector3.ZERO
	for z in range(10, 23):
		for x in range(-8, 21):
			var cell := Vector2i(x, z)
			if bool(_place().call("_validate", cell, kind, 0)):
				return cell
	return Vector2i.ZERO


func _posicionar(kind: String, cell: Vector2i, dist: float) -> bool:
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) - dist)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(6)
	if not bool(_place().call("start_build", kind)):
		return false
	await _esperar(6)
	return bool(_place().call("get_ghost_valid"))


func _confirmar() -> void:
	_ok(bool(_place().call("confirm_placement")), "confirmar posicionamento")
	await _esperar(90)


func _cama_pos() -> Vector3:
	var posicoes: Array = _rec().call("get_bed_positions")
	return posicoes[0] if posicoes.size() > 0 else Vector3.INF


func _caverna() -> Node3D:
	for p in _place().get("_placed"):
		if String(p["kind"]) == "caverna":
			return p["body"] as Node3D
	return null


func _contar(no: Node, malhas: Array, colisoes: Array) -> void:
	if no is MeshInstance3D:
		malhas.append(no)
	if no is CollisionShape3D:
		colisoes.append(no)
	for filho in no.get_children():
		_contar(filho, malhas, colisoes)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_caps = {"fantasma": args[0], "exterior": args[1],
		"interior": args[2], "noite": args[3], "mochila": args[4]}

	# ---------- Livro de Sobrevivencia ----------
	await _nova_cena()
	var entrada: Dictionary = _rec().call("get_survival_book_entry", "caverna")
	_ok(not entrada.is_empty(), "caverna no Livro de Sobrevivencia")
	_ok(String(entrada.get("name", "")) == "Abrigo em caverna",
		"nome no Livro")
	_ok(String(entrada.get("icon", "")) == "caverna", "icone no Livro")
	var custo: Dictionary = entrada.get("cost", {})
	_ok(int(custo.get("pedra", 0)) == 8
		and int(custo.get("madeira", 0)) == 4
		and int(custo.get("folhas", 0)) == 2,
		"custo 8 Pedra + 4 Madeira + 2 Folhas " + str(custo))
	_ok(ResourceLoader.exists("res://ui/icons/icone_caverna.png"),
		"icone_caverna.png existe")
	var mochila := _main.get_node("Inventario")
	_ok(bool(mochila.call("open_inventory", "livro")), "Mochila abre no Livro")
	mochila.call("selecionar_craft", "caverna")
	await _esperar(10)
	var estado: Dictionary = mochila.call("estado")
	_ok(String(estado.get("sel_craft", "")) == "caverna"
		and bool(estado.get("craft_ativo", false)),
		"POSICIONAR ativo com materiais " + str(estado))
	await _cap("mochila")
	mochila.call("close_inventory", true)
	await _esperar(10)

	# ---------- Ordem A: cama primeiro, caverna recolhe ----------
	var cell := _celula_livre("caverna")
	print("CELULA ", cell)
	_ok(cell != Vector2i.ZERO, "celula livre para a caverna (pegada c/ pedras)")
	_ok(await _posicionar("cama", cell, 2.0), "fantasma da cama verde (ordem A)")
	await _confirmar()
	var antes: Dictionary = _rec().call("get_inventory")
	_ok(await _posicionar("caverna", cell, 3.4),
		"fantasma da caverna VERDE sobre a cama")
	var fantasma := _main.get_node_or_null("Fantasma") as Node3D
	_ok(fantasma != null, "fantasma existe")
	if fantasma != null:
		var malhas: Array = []
		var colisoes: Array = []
		_contar(fantasma, malhas, colisoes)
		_ok(malhas.size() == 4,
			"fantasma: 4 malhas do GLB (mesma geometria)")
		_ok(colisoes.size() == 0, "fantasma: sem colisores")
		var nomes := []
		for mi in malhas:
			nomes.append(String((mi as Node).name))
		_ok("EstruturaRochosa" in nomes and "ArcoEntrada" in nomes,
			"fantasma: casca e arco do GLB " + str(nomes))
	# Rodar o fantasma e voltar (rotacao valida nas duas).
	_place().call("rotate_ghost")
	await _esperar(6)
	_ok(int(_place().call("get_rotation_deg")) == 90, "fantasma roda 90 graus")
	_place().call("rotate_ghost")
	_place().call("rotate_ghost")
	_place().call("rotate_ghost")
	await _esperar(6)
	_ok(int(_place().call("get_rotation_deg")) == 0
		and bool(_place().call("get_ghost_valid")),
		"fantasma volta a 0 graus valido")
	await _cap("fantasma")
	await _confirmar()
	var depois: Dictionary = _rec().call("get_inventory")
	_ok(int(antes["pedra"]) - int(depois["pedra"]) == 8, "custo 8 pedra")
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 4, "custo 4 madeira")
	_ok(int(antes["folhas"]) - int(depois["folhas"]) == 2, "custo 2 folhas")
	var cama_esperada := Vector3(float(cell.x) - 1.05, 1.0, float(cell.y) - 0.55)
	_ok(_cama_pos().distance_to(cama_esperada) < 0.01,
		"cama recolhida ao comprido na caverna " + str(_cama_pos()))
	var cama_info: Dictionary = _rec().call("get_nearest_bed_info", _cama_pos())
	_ok(absf(absf(float(cama_info.get("rot", 0.0))) - PI * 0.5) < 0.01,
		"cama rodada 90 graus em relacao a caverna")
	var caverna := _caverna()
	_ok(caverna != null, "caverna solida existe")
	if caverna != null:
		var malhas2: Array = []
		var colisoes2: Array = []
		_contar(caverna, malhas2, colisoes2)
		var aabb := AABB()
		var primeiro := true
		for mi in malhas2:
			var caixa: AABB = (mi as MeshInstance3D).get_aabb()
			caixa.position += (mi as Node3D).position
			aabb = caixa if primeiro else aabb.merge(caixa)
			primeiro = false
		print("AABB caverna ", aabb, " corpo y=", caverna.position.y)
		_ok(malhas2.size() == 4, "solida: 4 malhas do GLB")
		_ok(colisoes2.size() == 5,
			"solida: 5 proxies de colisao -colonly")
		_ok(aabb.size.x > 5.0 and aabb.size.x < 5.7,
			"largura com pedras de borda ~5,35 m")
		_ok(aabb.size.z > 5.0 and aabb.size.z < 5.7,
			"profundidade com pedras de borda ~5,35 m")
		_ok(aabb.position.y + aabb.size.y > 3.70
			and aabb.position.y + aabb.size.y < 3.90,
			"altura 3,80 m")
	# Exterior de dia, Nino a sudeste da entrada.
	_nino().position = Vector3(float(cell.x) + 2.8, 1.0, float(cell.y) + 3.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(20)
	await _cap("exterior")

	# Rota real pela entrada: sul -> corredor leste.
	_nino().position = Vector3(float(cell.x) + 0.55, 1.0, float(cell.y) + 4.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(6)
	Input.action_press("move_up")
	var passos := 0
	while _nino().position.z > float(cell.y) + 1.15 and passos < 400:
		await physics_frame
		passos += 1
	Input.action_release("move_up")
	await _esperar(12)
	var dentro := _nino().position
	print("NINO_DENTRO ", dentro, " passos=", passos)
	_ok(absf(dentro.x - (float(cell.x) + 0.55)) < 0.65
		and dentro.z < float(cell.y) + 1.70
		and dentro.z > float(cell.y) + 0.4,
		"Nino entra pela boca e fica no corredor")
	await _esperar(45)
	var fade_ok := true
	for entrada_fade in _place().call("get_shelter_roofs"):
		for mat in entrada_fade["mats"]:
			if mat is ShaderMaterial:
				if float((mat as ShaderMaterial).get_shader_parameter("alfa")) > 0.35:
					fade_ok = false
			elif (mat as StandardMaterial3D).albedo_color.a > 0.35:
				fade_ok = false
	_ok(fade_ok, "casca desvanece com o Nino dentro")
	_nino().position = Vector3(float(cell.x) + 0.55, 1.0, float(cell.y) - 0.3)
	_nino().velocity = Vector3.ZERO
	await _esperar(20)
	await _cap("interior")

	# Noite: calor, dormir na cama e acordar no corredor.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 22.0)
	var calor := _main.get_node("CalorNoite")
	calor.call("debug_set_warmth", 50.0)
	await _esperar(30)
	_ok(float(calor.call("get_heat_rate")) > 0.0, "calor sobe dentro da caverna")
	# Junto a cama para poder dormir.
	_nino().position = Vector3(float(cell.x) + 0.2, 1.0, float(cell.y) - 0.55)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	var missoes := _main.get_node("Missoes")
	_ok(bool(missoes.call("can_sleep")), "can_sleep junto a cama dentro")
	var wake: Vector3 = _place().call("find_wake_spot", _cama_pos(), PI * 0.5)
	_ok(absf(wake.x - (float(cell.x) + 0.55)) < 0.1
		and absf(wake.z - (float(cell.y) + 1.15)) < 0.1,
		"acordar no corredor " + str(wake))
	_ok(bool(missoes.call("_begin_sleep", 1.0)), "comecar a dormir")
	await _esperar(80)
	_ok(bool(_nino().call("is_sleeping")) or bool(missoes.call("is_sleeping")),
		"Nino a dormir na cama dentro da caverna")
	await _cap("noite")
	var espera_sono := 0
	while bool(missoes.call("is_sleeping")) and espera_sono < 900:
		await physics_frame
		espera_sono += 1
	await _esperar(30)
	var acordado := _nino().position
	print("ACORDADO ", acordado, " espera=", espera_sono)
	_ok(absf(acordado.x - (float(cell.x) + 0.55)) < 0.8
		and acordado.z > float(cell.y) + 0.3
		and acordado.z < float(cell.y) + 1.9,
		"acorda dentro da caverna, no corredor")

	# Save/load: caverna reconstruida, cama intacta.
	var dados: Dictionary = _place().call("get_save_data")
	_place().call("apply_save_data", dados)
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "caverna")) == 1,
		"save/load repoe a caverna")
	_ok(_caverna() != null
		and _caverna().find_child("EstruturaRochosa", true, false) != null,
		"save/load: visual GLB reposto")
	_ok(_cama_pos().distance_to(cama_esperada) < 0.01,
		"save/load mantem a cama dentro")

	# Mover a caverna colocada (com a cama) para outra celula.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 3.6)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	var perto: Dictionary = _place().call("_nearest_movable")
	_ok(String(perto.get("kind", "")) == "caverna",
		"pilula Mover alcanca a caverna da entrada")
	_ok(bool(_place().call("start_move", "caverna", perto.get("node"),
		perto.get("entry", {}))), "comecar a mover a caverna")
	# Durante o mover, os proxies aninhados ficam desligados
	# (set_deferred: esperar uns quadros).
	await _esperar(6)
	var proxies_desligados := true
	var malhas3: Array = []
	var colisoes3: Array = []
	_contar(_caverna(), malhas3, colisoes3)
	for forma in colisoes3:
		if not (forma as CollisionShape3D).disabled:
			proxies_desligados = false
	_ok(proxies_desligados, "mover: proxies GLB desligados (recursivo)")
	var cell2 := Vector2i.ZERO
	for z2 in range(-6, 23):
		for x2 in range(-20, 21):
			var cand := Vector2i(x2, z2)
			if cand.distance_to(cell) >= 8.0 \
					and bool(_place().call("_validate", cand, "caverna", 0)):
				cell2 = cand
				break
		if cell2 != Vector2i.ZERO:
			break
	print("CELULA2 ", cell2)
	_nino().position = Vector3(float(cell2.x), 1.0, float(cell2.y) - 3.4)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(10)
	_ok(bool(_place().call("get_ghost_valid")),
		"fantasma de mover valido no novo local")
	await _confirmar()
	_ok(_caverna() != null
		and absf(_caverna().position.x - float(cell2.x)) < 0.01
		and absf(_caverna().position.z - float(cell2.y)) < 0.01,
		"caverna movida para a nova celula")
	_ok(_cama_pos().distance_to(
		Vector3(float(cell2.x) - 1.05, 1.0, float(cell2.y) - 0.55)) < 0.01,
		"cama acompanhou a caverna movida")
	var proxies_ligados := true
	malhas3.clear()
	colisoes3.clear()
	_contar(_caverna(), malhas3, colisoes3)
	for forma in colisoes3:
		if (forma as CollisionShape3D).disabled:
			proxies_ligados = false
	_ok(proxies_ligados, "mover: proxies religados no novo local")

	# Remover: reembolso de metade, cama fica.
	var inv_antes: Dictionary = _rec().call("get_inventory")
	var entrada_caverna: Dictionary = {}
	for p in _place().get("_placed"):
		if String(p["kind"]) == "caverna":
			entrada_caverna = p
	_ok(bool(_place().call("remove_placed", entrada_caverna)),
		"remover a caverna colocada")
	await _esperar(10)
	_ok(int(_place().call("get_placed_count", "caverna")) == 0,
		"caverna removida da lista")
	var inv_depois: Dictionary = _rec().call("get_inventory")
	_ok(int(inv_depois["pedra"]) - int(inv_antes["pedra"]) == 4
		and int(inv_depois["madeira"]) - int(inv_antes["madeira"]) == 2
		and int(inv_depois["folhas"]) - int(inv_antes["folhas"]) == 1,
		"reembolso metade: 4 Pedra + 2 Madeira + 1 Folhas")
	_ok(_cama_pos() != Vector3.INF, "cama fica apos remover a caverna")

	# ---------- Ordem B: caverna primeiro, cama dentro ----------
	await _nova_cena()
	cell = _celula_livre("caverna")
	_ok(await _posicionar("caverna", cell, 3.4), "fantasma da caverna verde (ordem B)")
	await _confirmar()
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.2)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "posicionar a cama")
	await _esperar(6)
	_ok(bool(_place().call("get_ghost_valid")),
		"fantasma da cama VERDE dentro (roda sozinho p/ o encaixe)")
	var ghost_pos: Vector2 = _place().get("_ghost_pos")
	_ok(ghost_pos.distance_to(
		Vector2(float(cell.x) - 1.05, float(cell.y) - 0.55)) < 0.01,
		"fantasma encaixado a parede oeste " + str(ghost_pos))
	await _confirmar()
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x) - 1.05, 1.0, float(cell.y) - 0.55)) < 0.01,
		"cama nasceu dentro da caverna")

	# ---------- Save antigo (sem caverna) ----------
	await _nova_cena()
	var cell_cabana := _celula_livre("abrigo")
	_place().call("apply_save_data", {
		"placed": [["abrigo", cell_cabana.x, cell_cabana.y, 0],
			["fogueira", cell_cabana.x + 5, cell_cabana.y, 0]],
		"shelter": [8.0, -5.0, 0.0], "fire": [15.0, 5.0, 0.0]})
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "abrigo")) == 1
		and int(_place().call("get_placed_count", "fogueira")) == 1
		and int(_place().call("get_placed_count", "caverna")) == 0,
		"save antigo sem caverna carrega intacto")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
