extends SceneTree
## Auditoria: tenda improvisada em PRODUCAO (2026-12-14) --
## Livro de Sobrevivencia, fantasma mesma geometria, custo
## 4 Madeira + 6 Folhas + 2 Pedra, pegada com espias/estacas,
## cama dentro nas duas ordens, entrada sem haste central,
## fade da lona, calor, dormir/acordar, mover com a cama,
## remover com reembolso de metade, save/load e save antigo
## sem tenda. Uso Xvfb 1280x720 opengl3, args:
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
	for z in range(8, 23):
		for x in range(-20, 21):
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


func _tenda() -> Node3D:
	for p in _place().get("_placed"):
		if String(p["kind"]) == "tenda":
			return p["body"] as Node3D
	return null


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_caps = {"fantasma": args[0], "exterior": args[1],
		"interior": args[2], "noite": args[3], "mochila": args[4]}

	# ---------- Livro de Sobrevivencia ----------
	await _nova_cena()
	var entrada: Dictionary = _rec().call("get_survival_book_entry", "tenda")
	_ok(not entrada.is_empty(), "tenda no Livro de Sobrevivencia")
	_ok(String(entrada.get("name", "")) == "Tenda improvisada",
		"nome no Livro")
	_ok(String(entrada.get("icon", "")) == "tenda", "icone no Livro")
	var custo: Dictionary = entrada.get("cost", {})
	_ok(int(custo.get("madeira", 0)) == 4
		and int(custo.get("folhas", 0)) == 6
		and int(custo.get("pedra", 0)) == 2,
		"custo 4 Madeira + 6 Folhas + 2 Pedra " + str(custo))
	_ok(ResourceLoader.exists("res://ui/icons/icone_tenda.png"),
		"icone_tenda.png existe")
	var mochila := _main.get_node("Inventario")
	_ok(bool(mochila.call("open_inventory", "livro")), "Mochila abre no Livro")
	mochila.call("selecionar_craft", "tenda")
	await _esperar(10)
	var estado: Dictionary = mochila.call("estado")
	_ok(String(estado.get("sel_craft", "")) == "tenda"
		and bool(estado.get("craft_ativo", false)),
		"POSICIONAR ativo com materiais " + str(estado))
	await _cap("mochila")
	mochila.call("close_inventory", true)
	await _esperar(10)

	# ---------- Ordem A: cama primeiro, tenda recolhe ----------
	var cell := _celula_livre("tenda")
	print("CELULA ", cell)
	_ok(cell != Vector2i.ZERO, "celula livre para a tenda (pegada c/ espias)")
	_ok(await _posicionar("cama", cell, 2.0), "fantasma da cama verde (ordem A)")
	await _confirmar()
	var antes: Dictionary = _rec().call("get_inventory")
	_ok(await _posicionar("tenda", cell, 3.3),
		"fantasma da tenda VERDE sobre a cama")
	var fantasma := _main.get_node_or_null("Fantasma") as Node3D
	_ok(fantasma != null, "fantasma existe")
	if fantasma != null:
		var partes := 0
		var colisoes := 0
		for filho in fantasma.get_children():
			if String(filho.name).begins_with("Tenda"):
				partes += 1
			if filho is CollisionShape3D:
				colisoes += 1
		_ok(partes == 5, "fantasma: 5 partes (mesma geometria)")
		_ok(colisoes == 0, "fantasma: sem colisores")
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
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 4, "custo 4 madeira")
	_ok(int(antes["folhas"]) - int(depois["folhas"]) == 6, "custo 6 folhas")
	_ok(int(antes["pedra"]) - int(depois["pedra"]) == 2, "custo 2 pedra")
	var cama_esperada := Vector3(float(cell.x) - 0.55, 1.0, float(cell.y))
	_ok(_cama_pos().distance_to(cama_esperada) < 0.01,
		"cama recolhida ao comprido na tenda " + str(_cama_pos()))
	var cama_info: Dictionary = _rec().call("get_nearest_bed_info", _cama_pos())
	_ok(absf(absf(float(cama_info.get("rot", 0.0))) - PI * 0.5) < 0.01,
		"cama rodada 90 graus em relacao a tenda")
	var tenda := _tenda()
	_ok(tenda != null, "tenda solida existe")
	if tenda != null:
		var aabb := AABB()
		var primeiro := true
		var partes := 0
		var colisoes := 0
		for filho in tenda.get_children():
			if filho is MeshInstance3D:
				partes += 1
				var caixa: AABB = (filho as MeshInstance3D).get_aabb()
				aabb = caixa if primeiro else aabb.merge(caixa)
				primeiro = false
			if filho is CollisionShape3D:
				colisoes += 1
		print("AABB tenda ", aabb)
		_ok(partes == 5, "solida: 5 malhas fundidas")
		_ok(colisoes >= 10, "solida: colisores aguas/fundo/pernas/fiadas")
		_ok(aabb.size.x > 4.5 and aabb.size.x < 5.4,
			"largura com espias ~4,90 m")
		_ok(aabb.size.z > 5.0 and aabb.size.z < 5.8,
			"comprimento com estacas ~5,40 m")
		_ok(aabb.position.y + aabb.size.y > 2.80
			and aabb.position.y + aabb.size.y < 2.95,
			"altura 2,85 m")
	# Exterior de dia, Nino a sudeste da entrada.
	_nino().position = Vector3(float(cell.x) + 2.5, 1.0, float(cell.y) + 4.8)
	_nino().velocity = Vector3.ZERO
	await _esperar(20)
	await _cap("exterior")

	# Rota real pela entrada (sem haste central): sul -> centro.
	_nino().position = Vector3(float(cell.x) + 0.34, 1.0, float(cell.y) + 3.6)
	_nino().velocity = Vector3.ZERO
	await _esperar(6)
	Input.action_press("move_up")
	var passos := 0
	while _nino().position.z > float(cell.y) + 0.85 and passos < 300:
		await physics_frame
		passos += 1
	Input.action_release("move_up")
	await _esperar(12)
	var dentro := _nino().position
	print("NINO_DENTRO ", dentro, " passos=", passos)
	_ok(absf(dentro.x - float(cell.x)) < 0.65
		and dentro.z < float(cell.y) + 1.35
		and dentro.z > float(cell.y) - 0.4,
		"Nino entra pelo centro e fica no corredor")
	await _esperar(45)
	var fade_ok := true
	for entrada_fade in _place().call("get_shelter_roofs"):
		for mat in entrada_fade["mats"]:
			if (mat as StandardMaterial3D).albedo_color.a > 0.35:
				fade_ok = false
	_ok(fade_ok, "lona desvanece com o Nino dentro")
	await _cap("interior")

	# Noite: calor, dormir na cama e acordar no corredor.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 22.0)
	var calor := _main.get_node("CalorNoite")
	calor.call("debug_set_warmth", 50.0)
	await _esperar(30)
	_ok(float(calor.call("get_heat_rate")) > 0.0, "calor sobe dentro da tenda")
	var missoes := _main.get_node("Missoes")
	_ok(bool(missoes.call("can_sleep")), "can_sleep junto a cama dentro")
	var wake: Vector3 = _place().call("find_wake_spot", _cama_pos(), PI * 0.5)
	_ok(absf(wake.x - (float(cell.x) + 0.30)) < 0.1
		and absf(wake.z - (float(cell.y) + 1.15)) < 0.1,
		"acordar no corredor central " + str(wake))
	_ok(bool(missoes.call("_begin_sleep", 1.0)), "comecar a dormir")
	await _esperar(80)
	_ok(bool(_nino().call("is_sleeping")) or bool(missoes.call("is_sleeping")),
		"Nino a dormir na cama dentro da tenda")
	await _cap("noite")
	var espera_sono := 0
	while bool(missoes.call("is_sleeping")) and espera_sono < 900:
		await physics_frame
		espera_sono += 1
	await _esperar(30)
	var acordado := _nino().position
	print("ACORDADO ", acordado, " espera=", espera_sono)
	_ok(absf(acordado.x - float(cell.x)) < 0.8
		and acordado.z > float(cell.y) + 0.3
		and acordado.z < float(cell.y) + 1.8,
		"acorda dentro da tenda, no corredor")

	# Save/load: tenda reconstruida, cama intacta.
	var dados: Dictionary = _place().call("get_save_data")
	_place().call("apply_save_data", dados)
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "tenda")) == 1,
		"save/load repoe a tenda")
	_ok(_tenda() != null
		and _tenda().get_node_or_null("TendaLonaVerde") != null,
		"save/load: visual reposto")
	_ok(_cama_pos().distance_to(cama_esperada) < 0.01,
		"save/load mantem a cama dentro")

	# Mover a tenda colocada (com a cama) para outra celula.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 3.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	var perto: Dictionary = _place().call("_nearest_movable")
	_ok(String(perto.get("kind", "")) == "tenda",
		"pilula Mover alcanca a tenda da entrada")
	_ok(bool(_place().call("start_move", "tenda", perto.get("node"),
		perto.get("entry", {}))), "comecar a mover a tenda")
	var cell2 := Vector2i.ZERO
	for z2 in range(-6, 23):
		for x2 in range(-20, 21):
			var cand := Vector2i(x2, z2)
			if cand.distance_to(cell) >= 7.0 \
					and bool(_place().call("_validate", cand, "tenda", 0)):
				cell2 = cand
				break
		if cell2 != Vector2i.ZERO:
			break
	print("CELULA2 ", cell2)
	_nino().position = Vector3(float(cell2.x), 1.0, float(cell2.y) - 3.3)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(10)
	_ok(bool(_place().call("get_ghost_valid")),
		"fantasma de mover valido no novo local")
	await _confirmar()
	_ok(_tenda() != null
		and absf(_tenda().position.x - float(cell2.x)) < 0.01
		and absf(_tenda().position.z - float(cell2.y)) < 0.01,
		"tenda movida para a nova celula")
	_ok(_cama_pos().distance_to(
		Vector3(float(cell2.x) - 0.55, 1.0, float(cell2.y))) < 0.01,
		"cama acompanhou a tenda movida")

	# Remover: reembolso de metade, cama fica.
	var inv_antes: Dictionary = _rec().call("get_inventory")
	var entrada_tenda: Dictionary = {}
	for p in _place().get("_placed"):
		if String(p["kind"]) == "tenda":
			entrada_tenda = p
	_ok(bool(_place().call("remove_placed", entrada_tenda)),
		"remover a tenda colocada")
	await _esperar(10)
	_ok(int(_place().call("get_placed_count", "tenda")) == 0,
		"tenda removida da lista")
	var inv_depois: Dictionary = _rec().call("get_inventory")
	_ok(int(inv_depois["madeira"]) - int(inv_antes["madeira"]) == 2
		and int(inv_depois["folhas"]) - int(inv_antes["folhas"]) == 3
		and int(inv_depois["pedra"]) - int(inv_antes["pedra"]) == 1,
		"reembolso metade: 2 Madeira + 3 Folhas + 1 Pedra")
	_ok(_cama_pos() != Vector3.INF, "cama fica apos remover a tenda")

	# ---------- Ordem B: tenda primeiro, cama dentro ----------
	await _nova_cena()
	cell = _celula_livre("tenda")
	_ok(await _posicionar("tenda", cell, 3.3), "fantasma da tenda verde (ordem B)")
	await _confirmar()
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.0)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "posicionar a cama")
	await _esperar(6)
	_ok(bool(_place().call("get_ghost_valid")),
		"fantasma da cama VERDE dentro (roda sozinho p/ o encaixe)")
	var ghost_pos: Vector2 = _place().get("_ghost_pos")
	_ok(ghost_pos.distance_to(Vector2(float(cell.x) - 0.55, float(cell.y))) < 0.01,
		"fantasma encaixado a agua oeste " + str(ghost_pos))
	await _confirmar()
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x) - 0.55, 1.0, float(cell.y))) < 0.01,
		"cama nasceu dentro da tenda")

	# ---------- Save antigo (sem tenda) ----------
	await _nova_cena()
	var cell_cabana := _celula_livre("abrigo")
	_place().call("apply_save_data", {
		"placed": [["abrigo", cell_cabana.x, cell_cabana.y, 0],
			["fogueira", cell_cabana.x + 5, cell_cabana.y, 0]],
		"shelter": [8.0, -5.0, 0.0], "fire": [15.0, 5.0, 0.0]})
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "abrigo")) == 1
		and int(_place().call("get_placed_count", "fogueira")) == 1
		and int(_place().call("get_placed_count", "tenda")) == 0,
		"save antigo sem tenda carrega intacto")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
