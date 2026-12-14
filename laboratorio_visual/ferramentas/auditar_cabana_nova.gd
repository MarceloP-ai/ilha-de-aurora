extends SceneTree
## Auditoria: nova cabana da folha unica do Marcelo
## (2026-12-14) -- troncos, fundacao de pedra, palha com hera,
## chamine com lareira exterior, porta aberta para dentro,
## interior VAZIO (objetos da referencia ignorados), cama
## 2,7x1,0 dentro nas duas ordens, rota pela porta, fade
## frente/lateral/telhado, calor, dormir/acordar, save/load.
## Uso Xvfb 1280x720 opengl3, args:
##   -- <exterior> <fantasma> <interior> <noite>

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


func _celula_livre() -> Vector2i:
	_nino().position = Vector3(0, 1, 0)
	_nino().velocity = Vector3.ZERO
	for z in range(12, 23):
		for x in range(-11, 12):
			var cell := Vector2i(x, z)
			if bool(_place().call("_validate", cell, "abrigo", 0)):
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


func _cabana() -> Node3D:
	for filho in _main.get_children():
		if String(filho.name).begins_with("ColocadoCabana"):
			return filho as Node3D
	return null


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_caps = {"exterior": args[0], "fantasma": args[1],
		"interior": args[2], "noite": args[3]}

	# ---------- Ordem A: cama primeiro, Cabana por cima ----------
	await _nova_cena()
	var cell := _celula_livre()
	print("CELULA ", cell)
	_ok(cell != Vector2i.ZERO, "celula livre para a cabana nova")
	_ok(await _posicionar("cama", cell, 2.0), "fantasma da cama verde (ordem A)")
	await _confirmar()
	var antes: Dictionary = _rec().call("get_inventory")
	_ok(await _posicionar("abrigo", cell, 2.8),
		"fantasma da cabana VERDE sobre a cama")
	var fantasma := _main.get_node_or_null("Fantasma") as Node3D
	_ok(fantasma != null, "fantasma existe")
	if fantasma != null:
		var grupos := 0
		var colisoes := 0
		for filho in fantasma.get_children():
			if String(filho.name).begins_with("Cabana"):
				grupos += 1
			if filho is CollisionShape3D:
				colisoes += 1
		_ok(grupos == 4, "fantasma: 4 grupos (mesma geometria)")
		_ok(colisoes == 0, "fantasma: sem colisores")
	await _cap("fantasma")
	await _confirmar()
	var depois: Dictionary = _rec().call("get_inventory")
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 6, "custo 6 madeira")
	_ok(int(antes["folhas"]) - int(depois["folhas"]) == 4, "custo 4 folhas")
	var esperado := Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)
	_ok(_cama_pos().distance_to(esperado) < 0.01,
		"cama recolhida aos fundos " + str(_cama_pos()))
	var cabana := _cabana()
	_ok(cabana != null, "cabana solida existe")
	if cabana != null:
		var aabb := AABB()
		var primeiro := true
		var grupos := 0
		var colisoes := 0
		var objetos := 0
		for filho in cabana.get_children():
			if filho is MeshInstance3D:
				grupos += 1
				var caixa: AABB = (filho as MeshInstance3D).get_aabb()
				aabb = caixa if primeiro else aabb.merge(caixa)
				primeiro = false
			if filho is CollisionShape3D:
				colisoes += 1
			var nome := String(filho.name).to_lower()
			if nome.contains("bau") or nome.contains("banco") \
					or nome.contains("fogueira") or nome.contains("cama"):
				objetos += 1
		print("AABB cabana ", aabb)
		_ok(grupos == 4, "solida: 4 malhas fundidas")
		_ok(colisoes >= 15, "solida: colisores paredes/fundacao/postes")
		_ok(objetos == 0, "interior vazio (sem bau/banco/fogueira/cama embutida)")
		_ok(aabb.size.x > 4.5 and aabb.size.x < 5.2, "largura ~4,76 m")
		_ok(aabb.size.z > 3.8 and aabb.size.z < 4.6, "profundidade ~3,90 m + beiral")
		_ok(aabb.position.y + aabb.size.y > 5.6, "cumeeira/chamine acima de 5,6")
	# Exterior de dia, Nino a sudeste.
	_nino().position = Vector3(float(cell.x) + 2.9, 1.0, float(cell.y) + 2.9)
	_nino().velocity = Vector3.ZERO
	await _esperar(20)
	await _cap("exterior")

	# Rota real pela porta: Nino a sul da porta, anda para norte.
	_nino().position = Vector3(float(cell.x) + 0.35, 1.0, float(cell.y) + 3.4)
	_nino().velocity = Vector3.ZERO
	await _esperar(6)
	Input.action_press("move_up")
	var passos := 0
	while _nino().position.z > float(cell.y) + 0.45 and passos < 110:
		await physics_frame
		passos += 1
	Input.action_release("move_up")
	await _esperar(12)
	var dentro := _nino().position
	print("NINO_DENTRO ", dentro, " passos=", passos)
	_ok(absf(dentro.x - (float(cell.x) + 0.35)) < 0.65
		and dentro.z < float(cell.y) + 0.9
		and dentro.z > float(cell.y) - 0.35,
		"Nino entra pela porta e fica no corredor")
	# Fade frente/lateral/telhado com o Nino dentro.
	await _esperar(45)
	var fade_ok := true
	for entrada in _place().call("get_shelter_roofs"):
		for mat in entrada["mats"]:
			if (mat as StandardMaterial3D).albedo_color.a > 0.35:
				fade_ok = false
	_ok(fade_ok, "frente/lateral/telhado desvanecem dentro")
	await _cap("interior")

	# Noite: calor, dormir na cama e acordar no corredor.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 22.0)
	var calor := _main.get_node("CalorNoite")
	calor.call("debug_set_warmth", 50.0)
	await _esperar(30)
	_ok(float(calor.call("get_heat_rate")) > 0.0, "calor sobe dentro da cabana")
	var missoes := _main.get_node("Missoes")
	_ok(bool(missoes.call("can_sleep")), "can_sleep junto a cama dentro")
	var wake: Vector3 = _place().call("find_wake_spot", _cama_pos(), 0.0)
	_ok(absf(wake.x - float(cell.x)) < 0.6
		and wake.z > float(cell.y) - 0.35 and wake.z < float(cell.y) + 1.44,
		"acordar no corredor " + str(wake))
	_ok(bool(missoes.call("_begin_sleep", 1.0)), "comecar a dormir")
	await _esperar(80)
	_ok(bool(_nino().call("is_sleeping")) or bool(missoes.call("is_sleeping")),
		"Nino a dormir na cama dentro da cabana")
	await _cap("noite")
	var espera_sono := 0
	while bool(missoes.call("is_sleeping")) and espera_sono < 900:
		await physics_frame
		espera_sono += 1
	await _esperar(30)
	var acordado := _nino().position
	print("ACORDADO ", acordado, " espera=", espera_sono)
	_ok(absf(acordado.x - float(cell.x)) < 1.2
		and acordado.z > float(cell.y) - 0.6
		and acordado.z < float(cell.y) + 1.6,
		"acorda dentro da cabana, no corredor")

	# ---------- Ordem B: Cabana primeiro, cama dentro ----------
	await _nova_cena()
	cell = _celula_livre()
	_ok(await _posicionar("abrigo", cell, 2.8), "fantasma da cabana verde (ordem B)")
	await _confirmar()
	_nino().position = Vector3(float(cell.x), 1.0, float(cell.y) + 2.0)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(6)
	_ok(bool(_place().call("start_build", "cama")), "posicionar a cama")
	await _esperar(6)
	_ok(bool(_place().call("get_ghost_valid")), "fantasma da cama VERDE dentro")
	var ghost_pos: Vector2 = _place().get("_ghost_pos")
	_ok(ghost_pos.distance_to(Vector2(float(cell.x), float(cell.y) - 0.90)) < 0.01,
		"fantasma encaixado aos fundos " + str(ghost_pos))
	await _confirmar()
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)) < 0.01,
		"cama nasceu dentro da cabana")

	# Save/load: cabana reconstruida, cama intacta.
	var dados: Dictionary = _place().call("get_save_data")
	_place().call("apply_save_data", dados)
	await _esperar(20)
	_ok(int(_place().call("get_placed_count", "abrigo")) == 1,
		"save/load repoe a cabana")
	var visual_reposto := false
	for entrada in _place().get("_placed"):
		var corpo: Node3D = entrada["body"]
		if corpo != null and corpo.get_node_or_null("CabanaEstatica") != null:
			visual_reposto = true
	_ok(visual_reposto, "save/load: visual novo reposto")
	_ok(_cama_pos().distance_to(
		Vector3(float(cell.x), 1.0, float(cell.y) - 0.90)) < 0.01,
		"save/load mantem a cama dentro")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
