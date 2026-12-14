extends SceneTree
## Auditoria: pedras e minérios ESTÁTICOS (pedido do Marcelo,
## 2026-12-13). Pedra comum, rocha da praia e rocha dura de
## minério assentados no chão, sem flutuar, pulsar ou rodar
## em repouso; abanão/lascas/estágios do golpe mantêm-se.
## Amostra transformações durante 5 s e confere golpes,
## rendimentos e save/load.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_pedras_estaticas.gd
##     -- <cap_pedra> <cap_minerio>

var _main: Node3D
var _erros := 0
var _caps: Array = []


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _rec() -> Node:
	return _main.get_node("Recursos")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: auditar_pedras_estaticas.gd -- <pedra> <minerio>")
		quit(1)
		return
	_caps = [args[0], args[1]]
	_run()


func _acordar() -> void:
	var nino := _main.get_node("Nino") as Node3D
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 300:
		await physics_frame
		espera += 1


func _esperar_livre() -> void:
	var nino := _main.get_node("Nino") as Node3D
	var espera := 0
	while espera < 300:
		if not bool(nino.call("is_busy")) and not bool(nino.call("is_swinging")):
			return
		await physics_frame
		espera += 1


func _ativos(tipo: String) -> Array:
	var out: Array = []
	var nos: Array = _rec().call("get_nodes")
	for i in range(nos.size()):
		if bool(nos[i]["active"]) and String(nos[i]["type"]) == tipo:
			out.append(i)
	return out


func _foto(nos: Array) -> Dictionary:
	var foto := {}
	for i in range(nos.size()):
		if String(nos[i]["type"]) in ["pedra", "rocha_praia", "rocha"] \
				and bool(nos[i]["active"]):
			var v := nos[i]["visual"] as Node3D
			foto[i] = [v.position, v.scale, v.rotation]
	return foto


func _capturar(indice: int, caminho: String, nome: String) -> void:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	var nino := _main.get_node("Nino") as Node3D
	nino.position = Vector3(p.x - 2.05, 1.0, p.z - 0.35)
	nino.velocity = Vector3.ZERO
	for i in range(10):
		await physics_frame
	for i in range(6):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _tentar(indice: int) -> bool:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	var nino := _main.get_node("Nino") as Node3D
	nino.position = Vector3(p.x, 1.0, p.z + 1.50)
	nino.velocity = Vector3.ZERO
	for i in range(3):
		await physics_frame
	return bool(_rec().call("collect_nearest"))


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(20):
		await process_frame
	await _acordar()
	var rec := _rec()
	var fer := _main.get_node("Ferramentas")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	var nos: Array = rec.call("get_nodes")
	var cam := _main.get_node("Camera3D") as Camera3D

	var pedras := _ativos("pedra")
	var praias := _ativos("rocha_praia")
	var minerios := _ativos("rocha")
	_ok(pedras.size() == 16 and praias.size() == 6 and minerios.size() > 0,
		"nos presentes (pedra %d, praia %d, minerio %d)"
		% [pedras.size(), praias.size(), minerios.size()])

	# Repouso 5 s: nenhuma transformação pode mudar.
	await create_timer(0.5).timeout
	var antes := _foto(nos)
	# Testemunha: um nó que balança (madeira) tem de mudar,
	# provando que o tempo passou e a animação corre.
	var madeira := _ativos("madeira")
	var y_madeira_antes := 0.0
	if not madeira.is_empty():
		y_madeira_antes = (nos[madeira[0]]["visual"] as Node3D).position.y
	await create_timer(5.0).timeout
	var depois := _foto(nos)
	var iguais := antes.size() == depois.size() and antes.size() > 0
	var no_chao := true
	for i in antes:
		if antes[i] != depois[i]:
			iguais = false
		var v := nos[i]["visual"] as Node3D
		if v.position.y != 0.0 or v.scale != Vector3.ONE \
				or v.rotation != Vector3.ZERO:
			no_chao = false
	_ok(iguais, "transformacoes identicas apos 5 s (%d nos)" % antes.size())
	_ok(no_chao, "y=0, escala 1, rotacao 0 em todos")
	if not madeira.is_empty():
		var y_depois := (nos[madeira[0]]["visual"] as Node3D).position.y
		_ok(absf(y_depois - y_madeira_antes) > 0.001
			or absf(y_madeira_antes - 0.10) > 0.001,
			"testemunha madeira continua a balancar")

	cam.size = 6.0
	await _capturar(praias[0], _caps[0], "captura pedra praia estatica")
	await _capturar(minerios[0], _caps[1], "captura minerio estatico")
	cam.size = 12.5

	# Rocha grande a mao recusa; com picareta racha.
	var a: int = pedras[0]
	_ok(not await _tentar(a) and int(nos[a]["hits"]) == 0,
		"pedra recusa a mao")
	rec.call("debug_set_inventory", {"madeira": 9, "pedra": 9})
	_ok(bool(fer.call("craft_tool", "picareta")), "picareta criada p/ pedra")
	_ok(bool(fer.call("equip", "picareta")), "picareta equipada p/ pedra")
	_ok(await _tentar(a), "golpe de picareta na pedra")
	_ok(int(rec.call("get_estagio_rocha", nos[a])) == 1,
		"pedra rachada no golpe 1")
	_ok((nos[a]["visual"] as Node3D).rotation.z > 0.0,
		"abanao do golpe mantido")
	# Minério sem picareta: recusa, sem golpe registado.
	var m: int = minerios[0]
	_ok(not await _tentar(m) and int(nos[m]["hits"]) == 0,
		"minerio recusa sem picareta")
	# Com picareta: golpe regista, rendimento final intacto.
	for g in range(5):
		_ok(await _tentar(m), "golpe %d no minerio" % (g + 1))
	var inv: Dictionary = rec.call("get_inventory")
	_ok(not bool(nos[m]["active"]) and int(inv["minerio"]) == 1,
		"minerio destruido em 5 golpes, +1 Minerio")

	# Save/load: parcial e coletado repõem-se.
	var dados: Dictionary = rec.call("get_save_data")
	rec.call("apply_save_data", dados)
	_ok(bool(nos[a]["active"]) and int(nos[a]["hits"]) == 1
		and int(rec.call("get_estagio_rocha", nos[a])) == 1,
		"load repoe pedra parcial rachada")
	_ok(not bool(nos[m]["active"]), "load mantem minerio coletado")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
