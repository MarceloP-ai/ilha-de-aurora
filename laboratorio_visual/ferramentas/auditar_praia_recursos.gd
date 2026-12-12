extends SceneTree
## Auditoria dos recursos iniciais da praia sul.
##
## Prova, na cena de produção real (main.tscn instanciada):
## 1. contagem da praia (z >= 12) por tipo e rendimentos à mão:
##    Madeira/Folhas/Pedra chegam com margem para Machado
##    (2 Madeira + 2 Pedra) + Fogueira (3 Madeira + 2 Pedra) +
##    Cama de folhas (4 Madeira + 4 Folhas) = 9/4/4;
## 2. os 14 nós novos (4 palmeiras, 4 coqueiros, 6 rochas da
##    praia) estão no fim da lista (índices 80-93, saves antigos
##    intactos), em terra e a >= 2,4 m dos outros nós;
## 3. craft real só com recursos coletados na praia: Machado
##    (ferramentas), Fogueira e Cama de folhas (posicionamento);
## 4. cadeia de missões 0 -> 5 continua a completar-se;
## 5. capturas praia de dia / palmeira de perto / noite com
##    fogueira, e draw calls no enquadramento da praia.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_praia_recursos.gd
##     -- <praia> <palmeira> <noite>

var _main: Node3D
var _erros := 0
var _capturas: Dictionary = {}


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


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: auditar_praia_recursos.gd -- <praia> <palmeira> <noite>")
		quit(1)
		return
	_capturas = {"praia": args[0], "palmeira": args[1], "noite": args[2]}
	_run()


func _capturar(nome: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_capturas[nome])
	print("captura ", nome, " -> ", _capturas[nome])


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


func _coletar_no(indice: int) -> bool:
	# Coleta o nó `indice` com collect_nearest real (golpes à mão
	# ou com a ferramenta equipada), teleportando o Nino para
	# 1,0 m a sul dele. Devolve true se o nó ficou coletado.
	var rec := _rec()
	var nino := _nino()
	var nos: Array = rec.call("get_nodes")
	var node: Dictionary = nos[indice]
	var p: Vector3 = node["pos"]
	for golpe in range(4):
		if not bool(node["active"]):
			return true
		await _esperar_livre()
		nino.position = Vector3(p.x, 1.0, p.z + 1.0)
		nino.velocity = Vector3.ZERO
		for i in range(6):
			await physics_frame
		if not bool(rec.call("collect_nearest")):
			await _esperar_livre()
			nino.position = Vector3(p.x + 1.0, 1.0, p.z)
			nino.velocity = Vector3.ZERO
			for i in range(6):
				await physics_frame
			rec.call("collect_nearest")
	await _esperar_livre()
	return not bool(node["active"])


func _colocar(kind: String, spots: Array) -> bool:
	# start_build + confirm num dos pontos livres dados.
	var pos: Node = _main.get_node("Posicionamento")
	var nino := _nino()
	for spot in spots:
		await _esperar_livre()
		nino.position = spot
		nino.velocity = Vector3.ZERO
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
	for i in range(60):
		await process_frame
	await _acordar()
	var rec := _rec()
	var ferramentas: Node = _main.get_node("Ferramentas")
	var pos: Node = _main.get_node("Posicionamento")
	var mis: Node = _main.get_node("Missoes")
	var dia: Node = _main.get_node("CicloDiaNoite")
	var nino := _nino()
	dia.call("set_time_of_day", 10.0)

	# 1. Contagem e rendimentos da praia (z >= 12), à mão.
	var nos: Array = rec.call("get_nodes")
	_ok(nos.size() == 94, "94 nos de recursos (eram 80)")
	var contagem := {}
	var rend := {"madeira": 0, "folhas": 0, "pedra": 0}
	for node in nos:
		var p: Vector3 = node["pos"]
		if p.z < 12.0:
			continue
		var t: String = node["type"]
		contagem[t] = int(contagem.get(t, 0)) + 1
		match t:
			"madeira":
				rend["madeira"] += 1
			"folhas":
				rend["folhas"] += 1
			"pedra":
				rend["pedra"] += 1
			"palmeira", "coqueiro":
				rend["madeira"] += 2
				rend["folhas"] += 2
			"rocha_praia":
				rend["pedra"] += 2
	print("PRAIA contagem=", contagem, " rendimentos a mao=", rend)
	_ok(int(contagem.get("palmeira", 0)) == 4, "4 palmeiras na praia")
	_ok(int(contagem.get("coqueiro", 0)) == 4, "4 coqueiros na praia")
	_ok(int(contagem.get("rocha_praia", 0)) == 6, "6 rochas da praia")
	_ok(int(rend["madeira"]) >= 18, "praia rende >= 18 Madeira (preciso 9)")
	_ok(int(rend["folhas"]) >= 16, "praia rende >= 16 Folhas (preciso 4)")
	_ok(int(rend["pedra"]) >= 15, "praia rende >= 15 Pedra (preciso 4)")

	# 2. Índices novos no fim, em terra, longe dos outros nós.
	var tipos_novos: Array = []
	for i in range(80, 94):
		tipos_novos.append(String(nos[i]["type"]))
	print("INDICES 80-93 tipos=", tipos_novos)
	_ok(tipos_novos.count("palmeira") == 4 and tipos_novos.count("coqueiro") == 4 and tipos_novos.count("rocha_praia") == 6, "indices 80-93 sao os 14 nos novos (saves antigos intactos)")
	var grid := _main.get_node("GridMap") as GridMap
	var dist_min := 99.0
	for i in range(80, 94):
		var p: Vector3 = nos[i]["pos"]
		var item := grid.get_cell_item(Vector3i(int(floor(p.x)), 0, int(floor(p.z))))
		_ok(item in [0, 1, 4, 5], "no novo %d em terra (item %d)" % [i, item])
		for j in range(nos.size()):
			if j == i:
				continue
			var q: Vector3 = nos[j]["pos"]
			var d := Vector2(p.x - q.x, p.z - q.z).length()
			dist_min = minf(dist_min, d)
	print("DISTANCIA minima no novo a outro no=", snappedf(dist_min, 0.01))
	_ok(dist_min >= 2.4, "nos novos a >= 2,4 m dos outros nos")

	# Capturas de dia antes de coletar (praia intacta).
	nino.position = Vector3(0, 1.0, 14.5)
	nino.velocity = Vector3.ZERO
	for i in range(30):
		await physics_frame
	await _capturar("praia")
	var rs := RenderingServer
	print("DRAW CALLS praia dia=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	nino.position = Vector3(-1, 1.0, 20.0)
	nino.velocity = Vector3.ZERO
	for i in range(30):
		await physics_frame
	await _capturar("palmeira")

	# 3. Craft só com recursos da praia.
	# Índices: palmeiras/coqueiros 80-87, rochas 88-93.
	_ok(await _coletar_no(80), "coletou palmeira 80")
	_ok(await _coletar_no(88), "coletou rocha da praia 88")
	var inv: Dictionary = rec.call("get_inventory")
	print("INV apos 1 palmeira + 1 rocha=", inv)
	_ok(int(inv["madeira"]) == 2 and int(inv["folhas"]) == 2 and int(inv["pedra"]) == 2, "rendimento palmeira +2/+2 e rocha +2")
	_ok(bool(ferramentas.call("craft_tool", "machado")), "Machado criado so com recursos da praia")
	_ok(bool(ferramentas.call("has_tool", "machado")), "Machado no inventario de ferramentas")
	# Fogueira: 3 Madeira + 2 Pedra.
	_ok(await _coletar_no(81), "coletou coqueiro 81")
	_ok(await _coletar_no(82), "coletou palmeira 82")
	_ok(await _coletar_no(89), "coletou rocha da praia 89")
	inv = rec.call("get_inventory")
	print("INV antes da fogueira=", inv)
	_ok(int(inv["madeira"]) >= 3 and int(inv["pedra"]) >= 2, "recursos para a Fogueira")
	var spots := [Vector3(0, 1.0, 14.0), Vector3(6, 1.0, 13.0), Vector3(-6, 1.0, 11.0), Vector3(12, 1.0, 11.0)]
	_ok(await _colocar("fogueira", spots), "Fogueira colocada so com recursos da praia")
	_ok(int(pos.call("get_placed_count", "fogueira")) >= 1, "fogueira real registada")
	# Cama de folhas: 4 Madeira + 4 Folhas.
	_ok(await _coletar_no(83), "coletou coqueiro 83")
	_ok(await _coletar_no(84), "coletou palmeira 84")
	inv = rec.call("get_inventory")
	print("INV antes da cama=", inv)
	_ok(int(inv["madeira"]) >= 4 and int(inv["folhas"]) >= 4, "recursos para a Cama de folhas")
	_ok(await _colocar("cama", spots), "Cama de folhas colocada so com recursos da praia")
	_ok(bool(rec.call("bed_built")), "cama registada (bed_built)")

	# Captura de noite junto à fogueira colocada.
	var fogos: Array = pos.call("get_fire_positions")
	if not fogos.is_empty():
		var f: Vector3 = fogos[0]
		dia.call("set_time_of_day", 22.0)
		nino.position = Vector3(f.x + 1.5, 1.0, f.z + 1.5)
		nino.velocity = Vector3.ZERO
		for i in range(40):
			await physics_frame
		await _capturar("noite")
	dia.call("set_time_of_day", 10.0)

	# 4. Missões 0 -> 5 (destroços, coletas já feitas, tocha com
	# recursos da praia, cama já construída, dormir à noite).
	_ok(int(mis.call("get_step_index")) == 0, "missoes comecam no passo 0")
	nino.position = Vector3(-22, 1.0, 5)
	nino.velocity = Vector3.ZERO
	for i in range(40):
		await physics_frame
	print("MISSOES apos destrocos passo=", mis.call("get_step_index"))
	_ok(int(mis.call("get_step_index")) >= 2, "passos destrocos+coletas completos")
	# Tocha: 2 Madeira + 1 Folhas, mais uma palmeira da praia.
	_ok(await _coletar_no(85), "coletou coqueiro 85 para a tocha")
	nino.position = Vector3(-22, 1.0, 5)
	nino.velocity = Vector3.ZERO
	for i in range(10):
		await physics_frame
	_ok(bool(rec.call("try_craft", "tocha")), "Tocha criada com recursos da praia")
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
		var tentativas := 0
		while tentativas < 60:
			for i in range(30):
				await physics_frame
			tentativas += 1
			if not bool(mis.call("is_sleeping")) and int(mis.call("get_step_index")) >= 5:
				break
		print("MISSOES apos sono passo=", mis.call("get_step_index"), " hora=", snappedf(float(dia.call("get_hour")), 0.01))
		_ok(int(mis.call("get_step_index")) >= 5, "cadeia de missoes completa 0->5")

	print("PRAIA AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
