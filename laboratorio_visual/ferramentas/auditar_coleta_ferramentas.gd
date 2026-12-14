extends SceneTree
## Auditoria da regra "árvores e minérios só com ferramentas
## específicas" (pedido do Marcelo, 2026-12-12), na cena real:
## - palmeira/coqueiro à mão e com ferramenta errada: recusa,
##   sem rendimento, sem golpes registados, com aviso;
## - palmeira com machado: +2 Madeira +2 Folhas, durabilidade
##   gasta;
## - rocha dura (minério) à mão e com machado: recusa; com
##   picareta: +2 Pedra +1 Minério;
## - troncos caídos, montes de folhas, pedra comum, rocha da
##   praia e sucata continuam à mão (arranque do jogo);
## - facão mantém o bónus de folhas;
## - cadeia "A primeira noite" completa 0->5 pela ordem real:
##   destroços, coletas à mão, machado pelo Livro (craft_tool),
##   tocha, cama posicionada, dormir.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_coleta_ferramentas.gd
##     -- <captura_recusa_arvore>

var _main: Node3D
var _erros := 0
var _captura := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _fer() -> Node:
	return _main.get_node("Ferramentas")


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


func _toast() -> String:
	var t: Label = _rec().get("_toast")
	return t.text if t != null else ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_coleta_ferramentas.gd -- <captura_recusa>")
		quit(1)
		return
	_captura = args[0]
	_run()


func _acordar() -> void:
	var nino := _nino()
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
	var nino := _nino()
	var espera := 0
	while espera < 300:
		if not bool(nino.call("is_busy")) and not bool(nino.call("is_swinging")):
			return
		await physics_frame
		espera += 1


func _ir_para(indice: int) -> void:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	# Rochas à altura do rosto: aproximar a 1,50 m (fora do
	# colisor, dentro do raio de coleta 1,6); os outros nós
	# a 1,0 m, para o collect_nearest não apanhar uma rocha
	# grande vizinha em vez do nó alvo.
	var dist := 1.50 if String(nos[indice]["type"]) in \
		["pedra", "rocha_praia", "rocha"] else 1.0
	_nino().position = Vector3(p.x, 1.0, p.z + dist)
	_nino().velocity = Vector3.ZERO
	for i in range(3):
		await physics_frame


func _tentar(indice: int) -> bool:
	# Um único toque de Coletar junto ao nó.
	await _ir_para(indice)
	return bool(_rec().call("collect_nearest"))


func _coletar_no(indice: int) -> bool:
	var nos: Array = _rec().call("get_nodes")
	for golpe in range(8):
		if not bool(nos[indice]["active"]):
			return true
		await _tentar(indice)
	await _esperar_livre()
	return not bool(nos[indice]["active"])


func _primeiro_ativo(tipos: Array) -> int:
	var nos: Array = _rec().call("get_nodes")
	for tipo in tipos:
		for i in range(nos.size()):
			if bool(nos[i]["active"]) and String(nos[i]["type"]) == tipo:
				return i
	return -1


func _garantir(madeira: int, pedra: int, folhas: int) -> void:
	# Coleta troncos/montes/pedras (à mão ou com o que estiver
	# equipado) até ter os mínimos pedidos.
	var guarda := 0
	while guarda < 40:
		guarda += 1
		var inv := _inv()
		if int(inv["madeira"]) < madeira:
			var i := _primeiro_ativo(["madeira"])
			if i < 0 or not await _coletar_no(i):
				return
		elif int(inv["folhas"]) < folhas:
			var i := _primeiro_ativo(["folhas"])
			if i < 0 or not await _coletar_no(i):
				return
		elif int(inv["pedra"]) < pedra:
			var i := _primeiro_ativo(["pedrinhas", "rocha_praia", "pedra"])
			if i < 0 or not await _coletar_no(i):
				return
		else:
			return


func _colocar(kind: String, spots: Array) -> bool:
	var pos: Node = _main.get_node("Posicionamento")
	for spot in spots:
		await _esperar_livre()
		_nino().position = spot
		_nino().velocity = Vector3.ZERO
		for i in range(20):
			await physics_frame
		if not bool(pos.call("start_build", kind)):
			continue
		for i in range(10):
			await physics_frame
		if bool(pos.call("get_ghost_valid")) and bool(pos.call("confirm_placement")):
			for i in range(60):
				await physics_frame
			return true
		pos.call("cancel_placement")
		for i in range(10):
			await physics_frame
	return false


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(20):
		await process_frame
	await _acordar()
	var rec := _rec()
	var fer := _fer()
	var mis: Node = _main.get_node("Missoes")
	var dia: Node = _main.get_node("CicloDiaNoite")
	var nino := _nino()
	dia.call("set_time_of_day", 10.0)
	var nos: Array = rec.call("get_nodes")
	_ok(nos.size() == 106, "106 nos de recursos")
	print("DRAW_CALLS spawn=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# Índices: madeira 0-17, folhas 18-35, pedra 36-51,
	# sucata 52-65, rocha (minério) 66-69, areia 70-79,
	# palmeiras/coqueiros 80-87, rochas da praia 88-93.
	_ok(String(nos[80]["type"]) == "palmeira", "no 80 e palmeira")
	_ok(String(nos[66]["type"]) == "rocha", "no 66 e rocha dura (minerio)")

	# 1. Árvore à mão: recusa total, com aviso. Captura aqui.
	var inv0 := _inv()
	_ok(not await _tentar(80), "palmeira a mao recusada")
	_ok(bool(nos[80]["active"]) and int(nos[80]["hits"]) == 0,
		"palmeira intacta apos recusa (sem golpes)")
	_ok(_inv() == inv0, "inventario igual apos recusa na arvore")
	print("TOAST arvore a mao: ", _toast())
	_ok(_toast().contains("machado"), "aviso pede machado")
	for i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(_captura) == OK, "captura recusa junto a palmeira")
	print("CAPTURA recusa -> ", _captura)

	# 2. Arranque à mão: 2 troncos + pedra comum + rocha da praia.
	_ok(await _coletar_no(5), "tronco caido coletado a mao")
	_ok(await _coletar_no(7), "segundo tronco coletado a mao")
	_ok(not await _tentar(38), "pedra comum recusa a mao (picareta)")
	_ok(_toast().contains("picareta"), "aviso pede picareta p/ rocha")
	_ok(await _coletar_no(94), "pedrinhas coletadas a mao")
	_ok(await _coletar_no(95), "pedrinhas 2 coletadas a mao")
	_ok(await _coletar_no(96), "pedrinhas 3 coletadas a mao")
	var inv := _inv()
	print("INV arranque=", inv)
	_ok(int(inv["madeira"]) == 2 and int(inv["pedra"]) == 3,
		"arranque: 2 Madeira + 3 Pedra (pedrinhas) a mao")

	# 3. Machado pelo craft real, equipar, árvore com ferramenta
	# errada (pá) recusa, com machado derruba.
	_ok(bool(fer.call("craft_tool", "machado")), "machado criado (2 Madeira + 2 Pedra)")
	_ok(bool(fer.call("equip", "machado")), "machado equipado")
	await _garantir(2, 1, 0)
	_ok(bool(fer.call("craft_tool", "pa")), "pa criada")
	_ok(bool(fer.call("equip", "pa")), "pa equipada")
	inv0 = _inv()
	_ok(not await _tentar(80), "palmeira com pa recusada")
	_ok(bool(nos[80]["active"]) and int(nos[80]["hits"]) == 0 and _inv() == inv0,
		"palmeira intacta apos recusa com pa")
	_ok(bool(fer.call("equip", "machado")), "machado reequipado")
	var dur_antes := int(fer.call("get_durability", "machado"))
	inv0 = _inv()
	_ok(await _coletar_no(80), "palmeira derrubada com machado")
	inv = _inv()
	_ok(int(inv["madeira"]) == int(inv0["madeira"]) + 2
		and int(inv["folhas"]) == int(inv0["folhas"]) + 2,
		"palmeira rende +2 Madeira +2 Folhas")
	_ok(int(fer.call("get_durability", "machado")) == dur_antes - 15,
		"machado gastou 15 de durabilidade (3 golpes, resistencia)")

	# 4. Minério: à mão recusa, com machado recusa, com picareta vai.
	fer.call("unequip")
	inv0 = _inv()
	_ok(not await _tentar(66), "minerio a mao recusado")
	print("TOAST minerio a mao: ", _toast())
	_ok(_toast().contains("picareta"), "aviso pede picareta")
	_ok(bool(nos[66]["active"]) and int(nos[66]["hits"]) == 0 and _inv() == inv0,
		"rocha dura intacta apos recusa a mao")
	_ok(bool(fer.call("equip", "machado")), "machado equipado p/ teste minerio")
	_ok(not await _tentar(66), "minerio com machado recusado")
	_ok(bool(nos[66]["active"]) and int(nos[66]["hits"]) == 0,
		"rocha dura intacta apos recusa com machado")
	await _garantir(3, 3, 0)
	_ok(bool(fer.call("craft_tool", "picareta")), "picareta criada (3 Madeira + 3 Pedra)")
	_ok(bool(fer.call("equip", "picareta")), "picareta equipada")
	inv0 = _inv()
	_ok(await _coletar_no(66), "minerio extraido com picareta")
	inv = _inv()
	_ok(int(inv["pedra"]) == int(inv0["pedra"]) + 2
		and int(inv["minerio"]) == int(inv0["minerio"]) + 1,
		"rocha dura rende +2 Pedra +1 Minerio")
	_ok(int(fer.call("get_durability", "picareta")) == 100 - 30,
		"picareta gastou 30 (5 golpes x 6, resistencia)")

	# 5. Sucata e folhas à mão; facão mantém o bónus.
	fer.call("unequip")
	inv0 = _inv()
	_ok(await _coletar_no(52), "sucata coletada a mao")
	_ok(int(_inv()["sucata"]) == int(inv0["sucata"]) + 1, "+1 Sucata a mao")
	inv0 = _inv()
	_ok(await _coletar_no(24), "monte de folhas coletado a mao")
	_ok(int(_inv()["folhas"]) == int(inv0["folhas"]) + 1, "+1 Folhas a mao")
	await _garantir(2, 0, 0)
	_ok(bool(fer.call("craft_tool", "facao")), "facao criado (2 Madeira + 1 Sucata)")
	_ok(bool(fer.call("equip", "facao")), "facao equipado")
	inv0 = _inv()
	var f1 := _primeiro_ativo(["folhas"])
	_ok(f1 >= 0 and await _coletar_no(f1), "folhas cortadas com facao (1o corte)")
	var f2 := _primeiro_ativo(["folhas"])
	_ok(f2 >= 0 and await _coletar_no(f2), "folhas cortadas com facao (2o corte)")
	_ok(int(_inv()["folhas"]) == int(inv0["folhas"]) + 3,
		"facao: +1 e +2 folhas (bonus de 2 em 2 intacto)")

	# 6. Cadeia "A primeira noite" 0->5 pela ordem real.
	_ok(int(mis.call("get_step_index")) == 0, "missoes comecam no passo 0")
	nino.position = Vector3(-22, 1.0, 5)
	nino.velocity = Vector3.ZERO
	for i in range(40):
		await physics_frame
	print("MISSOES apos destrocos passo=", mis.call("get_step_index"),
		" coletas=", rec.call("get_total_collected"))
	_ok(int(mis.call("get_step_index")) >= 2, "destrocos + coletar 3 completos")
	await _garantir(2, 0, 1)
	_ok(bool(rec.call("try_craft", "tocha")), "tocha criada")
	for i in range(40):
		await physics_frame
	_ok(int(mis.call("get_step_index")) >= 3, "passo tocha completo")
	await _garantir(4, 0, 4)
	var spots := [Vector3(0, 1.0, 14.0), Vector3(6, 1.0, 13.0),
		Vector3(-6, 1.0, 11.0), Vector3(12, 1.0, 11.0)]
	_ok(await _colocar("cama", spots), "cama de folhas posicionada")
	for i in range(40):
		await physics_frame
	print("MISSOES apos tocha+cama passo=", mis.call("get_step_index"))
	_ok(int(mis.call("get_step_index")) == 4, "passo dormir alcancado")
	var camas: Array = rec.call("get_bed_positions")
	_ok(not camas.is_empty(), "cama registada para dormir")
	if not camas.is_empty():
		var cama: Vector3 = camas[0]
		dia.call("set_time_of_day", 22.0)
		for i in range(20):
			await physics_frame
		nino.position = Vector3(cama.x, 1.0, cama.z + 1.5)
		nino.velocity = Vector3.ZERO
		for i in range(20):
			await physics_frame
		var horas: float = mis.call("_hours_until_morning")
		_ok(bool(mis.call("_begin_sleep", horas)), "sono comecou junto a cama as 22:00")
		# Espera em tempo real: o sono acelera o relógio x10 e na
		# VM (llvmpipe) os quadros de física não medem tempo real.
		var tentativas := 0
		while tentativas < 90:
			await create_timer(1.0).timeout
			tentativas += 1
			if not bool(mis.call("is_sleeping")) and int(mis.call("get_step_index")) >= 5:
				break
		print("MISSOES apos sono passo=", mis.call("get_step_index"))
		_ok(int(mis.call("get_step_index")) >= 5, "cadeia de missoes completa 0->5")

	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("COLETA FERRAMENTAS AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
