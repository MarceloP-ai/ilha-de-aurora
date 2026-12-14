extends SceneTree
## Auditoria da resistência + desmontagem em produção
## (pedido do Marcelo, 2026-12-13), na cena real, tudo em
## GDScript:
## - palmeira/coqueiro: 3 golpes de machado (antes 1), abanão
##   e lascas nos golpes 1/3 e 2/3, cai no 3.º e desmonta-se
##   em peças (16/19) em vez de encolher e sumir;
## - rocha dura (minério): 5 golpes de picareta (antes 3),
##   lascas de cristal, desmonta-se em 8 peças;
## - ferramenta errada continua recusada sem golpes;
## - rendimentos e durabilidade por golpe inalterados
##   (machado -15 por árvore, picareta -30 por rocha);
## - peças limpam sozinhas (pool volta a 0), colisor desligado;
## - save/load: nó desmontado continua coletado, sem peças ao
##   carregar; save antigo com a árvore ativa repõe o visual;
## - outros nós (tronco, folhas, pedra, sucata, areia) com os
##   golpes de sempre.
## A cadeia de missões 0->5 é verificada pela sonda
## auditar_coleta_ferramentas.gd (expectativas atualizadas).
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_resistencia_desmontagem.gd
##     -- <cap_lascas> <cap_palmeira> <cap_minerio>

var _main: Node3D
var _erros := 0
var _caps: Array = []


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


func _des() -> Node:
	return _rec().call("get_desmontagem")


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


func _toast() -> String:
	var t: Label = _rec().get("_toast")
	return t.text if t != null else ""


func _pecas() -> int:
	return int(_des().call("pecas_ativas"))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: auditar_resistencia_desmontagem.gd -- <cap_lascas> <cap_palmeira> <cap_minerio>")
		quit(1)
		return
	_caps = [args[0], args[1], args[2]]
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
	_nino().position = Vector3(p.x, 1.0, p.z + 1.0)
	_nino().velocity = Vector3.ZERO
	for i in range(3):
		await physics_frame


func _tentar(indice: int) -> bool:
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


func _capturar(caminho: String, nome: String) -> void:
	for i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _esperar_limpeza() -> bool:
	# Peças vivem 1,9-2,4 s; espera em tempo real.
	var tentativas := 0
	while tentativas < 80:
		if _pecas() == 0:
			return true
		await create_timer(0.1).timeout
		tentativas += 1
	return _pecas() == 0


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(20):
		await process_frame
	await _acordar()
	var rec := _rec()
	var fer := _fer()
	var dia: Node = _main.get_node("CicloDiaNoite")
	dia.call("set_time_of_day", 10.0)
	var nos: Array = rec.call("get_nodes")
	_ok(_des() != null, "no Desmontagem criado pelo Recursos (GDScript)")
	print("DRAW_CALLS spawn=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# Resistência declarada e outros nós inalterados.
	_ok(int(rec.call("_hits_needed", "palmeira", "machado")) == 3,
		"palmeira precisa de 3 golpes")
	_ok(int(rec.call("_hits_needed", "coqueiro", "machado")) == 3,
		"coqueiro precisa de 3 golpes")
	_ok(int(rec.call("_hits_needed", "rocha", "picareta")) == 5,
		"rocha dura precisa de 5 golpes")
	_ok(int(rec.call("_hits_needed", "madeira", "")) == 2
		and int(rec.call("_hits_needed", "folhas", "")) == 1
		and int(rec.call("_hits_needed", "pedra", "")) == 3
		and int(rec.call("_hits_needed", "sucata", "")) == 3
		and int(rec.call("_hits_needed", "areia", "pa")) == 2,
		"outros nos com os golpes de sempre")

	# Arranque à mão e machado pelo craft real.
	_ok(await _coletar_no(5), "tronco coletado a mao")
	_ok(await _coletar_no(7), "segundo tronco coletado a mao")
	_ok(not await _tentar(38), "pedra comum recusa a mao (picareta)")
	_ok(_toast().contains("picareta"), "aviso pede picareta p/ rocha")
	_ok(await _coletar_no(94), "pedrinhas coletadas a mao")
	_ok(await _coletar_no(95), "pedrinhas 2 coletadas a mao")
	_ok(await _coletar_no(96), "pedrinhas 3 coletadas a mao")
	_ok(bool(fer.call("craft_tool", "machado")), "machado criado")
	_ok(bool(fer.call("equip", "machado")), "machado equipado")

	# Palmeira (80): 3 golpes, lascas, desmontagem em 16 peças.
	var inv0 := _inv()
	var dur0 := int(fer.call("get_durability", "machado"))
	_ok(await _tentar(80), "golpe 1 na palmeira")
	_ok(bool(nos[80]["active"]) and int(nos[80]["hits"]) == 1,
		"palmeira de pe apos 1 golpe (resistencia)")
	_ok(_toast().contains("1/3"), "toast mostra 1/3")
	_ok(_pecas() >= 6, "lascas do golpe 1 (%d pecas)" % _pecas())
	_ok(_inv() == inv0, "sem rendimento antes de cair")
	_ok(await _tentar(80), "golpe 2 na palmeira")
	_ok(bool(nos[80]["active"]) and int(nos[80]["hits"]) == 2,
		"palmeira de pe apos 2 golpes")
	_ok(_toast().contains("2/3"), "toast mostra 2/3")
	await _capturar(_caps[0], "captura lascas/abanao palmeira 2/3")
	_des().call("limpar")
	_ok(await _tentar(80), "golpe 3 na palmeira (final)")
	_ok(not bool(nos[80]["active"]), "palmeira caiu no 3o golpe")
	_ok(_pecas() == 16, "palmeira desmontou-se em 16 pecas (%d)" % _pecas())
	_ok(float(nos[80]["dying"]) == 0.0, "sem encolher (dying=0)")
	_ok(not (nos[80]["visual"] as Node3D).visible
		and not (nos[80]["body"] as Node3D).visible,
		"visual/corpo escondidos, pecas no lugar")
	var inv := _inv()
	_ok(int(inv["madeira"]) == int(inv0["madeira"]) + 2
		and int(inv["folhas"]) == int(inv0["folhas"]) + 2,
		"palmeira rende +2 Madeira +2 Folhas")
	_ok(int(fer.call("get_durability", "machado")) == dur0 - 15,
		"machado gastou 15 (3 golpes x 5)")
	for i in range(3):
		await physics_frame
	_ok(bool((nos[80]["shape"] as CollisionShape3D).disabled),
		"colisor da palmeira desligado")
	print("DRAW_CALLS desmontagem palmeira=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	for i in range(4):
		await process_frame
	await _capturar(_caps[1], "captura desmontagem palmeira")
	_ok(await _esperar_limpeza(), "pecas da palmeira limparam (pool a 0)")

	# Coqueiro (81): 3 golpes, 19 peças (com cocos).
	_ok(await _tentar(81), "golpe 1 no coqueiro")
	_ok(await _tentar(81), "golpe 2 no coqueiro")
	_ok(bool(nos[81]["active"]) and int(nos[81]["hits"]) == 2,
		"coqueiro de pe apos 2 golpes")
	_des().call("limpar")
	_ok(await _tentar(81), "golpe 3 no coqueiro (final)")
	_ok(not bool(nos[81]["active"]) and _pecas() == 19,
		"coqueiro desmontou-se em 19 pecas (%d)" % _pecas())
	_ok(await _esperar_limpeza(), "pecas do coqueiro limparam")

	# Minério (66): ferramenta errada recusa; picareta 5 golpes.
	fer.call("unequip")
	inv0 = _inv()
	_ok(not await _tentar(66), "minerio a mao recusado")
	_ok(bool(nos[66]["active"]) and int(nos[66]["hits"]) == 0
		and _inv() == inv0, "rocha intacta apos recusa a mao")
	_ok(bool(fer.call("equip", "machado")), "machado equipado p/ recusa")
	_ok(not await _tentar(66), "minerio com machado recusado")
	_ok(int(nos[66]["hits"]) == 0, "sem golpes registados na recusa")
	await _garantir(3, 3, 0)
	_ok(bool(fer.call("craft_tool", "picareta")), "picareta criada")
	_ok(bool(fer.call("equip", "picareta")), "picareta equipada")
	inv0 = _inv()
	for golpe in range(1, 5):
		_ok(await _tentar(66), "golpe %d na rocha dura" % golpe)
		_ok(bool(nos[66]["active"]) and int(nos[66]["hits"]) == golpe,
			"rocha de pe apos %d golpes" % golpe)
		_ok(_toast().contains("%d/5" % golpe),
			"toast mostra %d/5" % golpe)
	_ok(_pecas() >= 6, "lascas de cristal nos golpes (%d pecas)" % _pecas())
	_ok(_inv() == inv0, "sem rendimento antes de partir")
	_des().call("limpar")
	_ok(await _tentar(66), "golpe 5 na rocha dura (final)")
	_ok(not bool(nos[66]["active"]) and _pecas() == 8,
		"minerio desmontou-se em 8 pecas (%d)" % _pecas())
	inv = _inv()
	_ok(int(inv["pedra"]) == int(inv0["pedra"]) + 2
		and int(inv["minerio"]) == int(inv0["minerio"]) + 1,
		"rocha rende +2 Pedra +1 Minerio")
	_ok(int(fer.call("get_durability", "picareta")) == 100 - 30,
		"picareta gastou 30 (5 golpes x 6)")
	for i in range(4):
		await process_frame
	await _capturar(_caps[2], "captura desmontagem minerio")
	_ok(await _esperar_limpeza(), "pecas do minerio limparam (pool a 0)")

	# Save/load: desmontados continuam coletados, sem peças;
	# save com a árvore ativa repõe visual/corpo/colisor.
	var dados: Dictionary = rec.call("get_save_data")
	var coletados: Array = dados["collected"]
	_ok(80 in coletados and 81 in coletados and 66 in coletados,
		"save regista palmeira/coqueiro/rocha coletados")
	rec.call("apply_save_data", dados.duplicate(true))
	for i in range(5):
		await physics_frame
	_ok(not bool(nos[80]["active"]) and not bool(nos[66]["active"])
		and not (nos[80]["body"] as Node3D).visible,
		"load mantem desmontados coletados")
	_ok(_pecas() == 0, "load nao relanca pecas")
	var dados_antigos: Dictionary = dados.duplicate(true)
	(dados_antigos["collected"] as Array).erase(80)
	rec.call("apply_save_data", dados_antigos)
	for i in range(5):
		await physics_frame
	_ok(bool(nos[80]["active"]) and (nos[80]["visual"] as Node3D).visible
		and (nos[80]["body"] as Node3D).visible
		and not bool((nos[80]["shape"] as CollisionShape3D).disabled),
		"save antigo repoe palmeira ativa e visivel")
	rec.call("apply_save_data", dados.duplicate(true))
	for i in range(5):
		await physics_frame
	_ok(not bool(nos[80]["active"]), "load final repoe estado coletado")

	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("RESISTENCIA DESMONTAGEM AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
