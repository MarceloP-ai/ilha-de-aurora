extends SceneTree
## Auditoria dos slots do Inventário + desequipar (2026-12-13,
## regra do Marcelo): slots começam VAZIOS e só ficam ocupados
## depois de o item ser obtido/criado; ao voltar a zero esvaziam;
## ferramenta equipada sai do slot (está na mão) e DESEQUIPAR
## devolve-a ao inventário por três vias — botão do detalhe,
## arrastar da mão para a grade e tocar no lugar Mão Direita.
## Grelha estável (cada item sempre no mesmo lugar).
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_slots_inventario.gd
##     -- <vazio> <parcial> <equipado> <desequipado>

var _main: Node3D
var _erros := 0
var _capturas: Dictionary = {}


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _esperar(n: int) -> void:
	await create_timer(float(n) / 60.0).timeout
	for i in range(3):
		await process_frame


func _esperar_fisica(n: int) -> void:
	for i in range(n):
		await physics_frame


func _capturar(nome: String) -> void:
	await _esperar(8)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _draw_calls(rotulo: String) -> int:
	await _esperar(5)
	var n := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS ", rotulo, "=", n)
	return n


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _inv_node() -> Node:
	return _main.get_node("Inventario")


func _centro(no: Control) -> Vector2:
	return no.get_global_rect().get_center()


func _acordar() -> void:
	var nino := _nino()
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) \
			and espera < 300:
		await physics_frame
		espera += 1


func _esperar_livre() -> void:
	var nino := _nino()
	var espera := 0
	while espera < 300:
		if not bool(nino.call("is_busy")) \
				and not bool(nino.call("is_swinging")):
			return
		await physics_frame
		espera += 1


func _coletar_no(indice: int) -> bool:
	var rec := _rec()
	var nino := _nino()
	var nos: Array = rec.call("get_nodes")
	var node: Dictionary = nos[indice]
	var p: Vector3 = node["pos"]
	for golpe in range(5):
		if not bool(node["active"]):
			return true
		await _esperar_livre()
		nino.position = Vector3(p.x, 1.0, p.z + 1.0)
		nino.velocity = Vector3.ZERO
		await _esperar_fisica(6)
		if not bool(rec.call("collect_nearest")):
			await _esperar_livre()
			nino.position = Vector3(p.x + 1.0, 1.0, p.z)
			nino.velocity = Vector3.ZERO
			await _esperar_fisica(6)
			rec.call("collect_nearest")
	await _esperar_livre()
	return not bool(node["active"])


func _arrastar(de: Vector2, para: Vector2) -> void:
	var inventario := _inv_node()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = de
	inventario.call("_input", press)
	var meio := de.lerp(para, 0.35)
	if meio.distance_to(de) <= 14.0:
		meio = de + Vector2(30, 0)
	var motion := InputEventMouseMotion.new()
	motion.position = meio
	inventario.call("_input", motion)
	var motion2 := InputEventMouseMotion.new()
	motion2.position = para
	inventario.call("_input", motion2)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = para
	inventario.call("_input", release)


func _tocar(pos: Vector2) -> void:
	# Toque real (ScreenTouch), como no S24.
	var inventario := _inv_node()
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = pos
	inventario.call("_input", press)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = pos
	inventario.call("_input", release)


func _conteudo_visivel(key: String) -> bool:
	var contents: Dictionary = _inv_node().get("_slot_contents")
	return (contents[key] as Control).visible


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_slots_inventario.gd -- "
			+ "<vazio> <parcial> <equipado> <desequipado>")
		quit(1)
		return
	var nomes := ["vazio", "parcial", "equipado", "desequipado"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	await _esperar(60)
	await _acordar()
	var rec := _rec()
	var ferramentas: Node = _main.get_node("Ferramentas")
	var mis: Node = _main.get_node("Missoes")
	var dia: Node = _main.get_node("CicloDiaNoite")
	var inventario := _inv_node()
	var save: Node = _main.get_node("GuardarJogo")
	var nino := _nino()
	dia.call("set_time_of_day", 10.0)
	nino.position = Vector3(0, 1.0, 14.5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(20)
	var dc_fechado := await _draw_calls("fechado")

	# ---- Início: todos os slots vazios ----
	_ok(bool(inventario.call("open_inventory", "inventario")),
		"Mochila abre no Inventário")
	await _esperar(10)
	var estado: Dictionary = inventario.call("estado")
	_ok((estado["slots_ocupados"] as Array).is_empty(),
		"início: nenhum slot ocupado")
	var todos_vazios := true
	for key in ["madeira", "folhas", "pedra", "sucata", "minerio",
			"machado", "picareta", "facao", "pa", "tocha",
			"fogueira", "cama"]:
		if _conteudo_visivel(key):
			todos_vazios = false
	_ok(todos_vazios, "início: ícone/nome escondidos em todos os slots")
	_ok(int(inventario.call("get_visible_item_count")) == 12,
		"grelha estável: 12 células presentes (vazias)")
	var titulo: Label = inventario.get("_det_title")
	var acao: Button = inventario.get("_det_action")
	_ok(titulo.text == "VAZIO" and acao.disabled,
		"detalhe de slot vazio: VAZIO, sem ação de equipar")
	var dc_vazio := await _draw_calls("inventario_vazio")
	await _capturar("vazio")
	inventario.call("close_inventory", true)
	await _esperar(5)

	# ---- Coletar madeira: só esse slot fica ocupado ----
	_ok(await _coletar_no(0), "coletou madeira (nó 0, à mão)")
	var inv: Dictionary = rec.call("get_inventory")
	_ok(int(inv["madeira"]) > 0, "madeira no inventário real")
	_ok(bool(inventario.call("open_inventory", "inventario")),
		"Mochila reabre depois de coletar")
	await _esperar(10)
	estado = inventario.call("estado")
	_ok(estado["slots_ocupados"] == ["madeira"],
		"só o slot Madeira ficou ocupado")
	_ok(_conteudo_visivel("madeira") and not _conteudo_visivel("pedra"),
		"Madeira visível, Pedra continua vazia")
	inventario.call("selecionar_item", "madeira")
	await _esperar(5)
	_ok(titulo.text == "MADEIRA", "detalhe mostra o item obtido")
	await _capturar("parcial")

	# ---- Criar Machado: slot aparece; Pedra gasta a zero esvazia ----
	rec.call("debug_set_inventory",
		{"madeira": 6, "folhas": 3, "pedra": 2, "sucata": 0, "minerio": 0})
	inventario.call("mostrar_aba", "livro")
	inventario.call("selecionar_craft", "machado")
	await _esperar(5)
	_ok(bool(inventario.call("tentar_craft")), "Machado criado pelo Livro")
	inventario.call("mostrar_aba", "inventario")
	await _esperar(10)
	estado = inventario.call("estado")
	_ok("machado" in estado["slots_ocupados"],
		"slot Machado ocupado após a criação")
	_ok("pedra" not in estado["slots_ocupados"]
		and not _conteudo_visivel("pedra"),
		"Pedra gasta a zero: slot esvaziou outra vez")

	# ---- Equipar pelo detalhe: sai do slot, vai para a mão ----
	inventario.call("selecionar_item", "machado")
	await _esperar(5)
	_ok(bool(inventario.call("equipar_selecionado")),
		"equipar Machado pelo detalhe")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok(String(ferramentas.call("get_equipped")) == "machado",
		"Machado na Mão Direita")
	_ok("machado" not in estado["slots_ocupados"]
		and not _conteudo_visivel("machado"),
		"equipada: slot do Machado fica vazio (está na mão)")
	var rotulos: Dictionary = inventario.get("_equip_labels")
	_ok((rotulos["mao_direita"] as Label).text == "Machado",
		"rótulo Mão Direita: Machado")
	await _capturar("equipado")

	# ---- Desequipar tocando na Mão Direita: volta ao inventário ----
	var lugares: Dictionary = inventario.get("_equip_slot_panels")
	_tocar(_centro(lugares["mao_direita"]))
	await _esperar(10)
	estado = inventario.call("estado")
	_ok(String(ferramentas.call("get_equipped")) == "",
		"toque na Mão Direita desequipa")
	_ok("machado" in estado["slots_ocupados"]
		and _conteudo_visivel("machado"),
		"desequipada: Machado voltou ao slot do inventário")
	_ok((rotulos["mao_direita"] as Label).text == "Vazio",
		"rótulo Mão Direita: Vazio")
	await _capturar("desequipado")

	# ---- Desequipar pelo botão do detalhe ----
	_ok(bool(inventario.call("equipar_selecionado")), "reequipar (detalhe)")
	await _esperar(5)
	_ok(bool(inventario.call("equipar_selecionado")),
		"DESEQUIPAR pelo detalhe")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok(String(ferramentas.call("get_equipped")) == ""
		and "machado" in estado["slots_ocupados"],
		"detalhe: voltou ao inventário")

	# ---- Arrastar grade->mão equipa; mão->grade desequipa ----
	var paineis: Dictionary = inventario.get("_slot_panels")
	_arrastar(_centro(paineis["machado"]), _centro(lugares["mao_direita"]))
	await _esperar(10)
	_ok(String(ferramentas.call("get_equipped")) == "machado",
		"arrastar grade->Mão Direita equipa")
	_arrastar(_centro(lugares["mao_direita"]), _centro(paineis["machado"]))
	await _esperar(10)
	estado = inventario.call("estado")
	_ok(String(ferramentas.call("get_equipped")) == ""
		and "machado" in estado["slots_ocupados"],
		"arrastar Mão Direita->grade desequipa e devolve")

	# ---- Tocha: mão esquerda com ferramenta, direita sem ----
	rec.call("debug_set_torch", true)
	await _esperar(10)
	_ok((rotulos["mao_direita"] as Label).text == "Tocha",
		"sem ferramenta: tocha na Mão Direita")
	_ok(bool(inventario.call("equipar_selecionado")), "equipar com tocha")
	await _esperar(10)
	_ok((rotulos["mao_esquerda"] as Label).text == "Tocha"
		and (rotulos["mao_direita"] as Label).text == "Machado",
		"com ferramenta: tocha passa à Mão Esquerda")
	_tocar(_centro(lugares["mao_direita"]))
	await _esperar(10)
	_ok((rotulos["mao_direita"] as Label).text == "Tocha",
		"desequipar: tocha volta à Mão Direita")

	# ---- Consumir a zero esvazia; save/load preserva ----
	rec.call("debug_set_inventory",
		{"madeira": 0, "folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0})
	await _esperar(10)
	estado = inventario.call("estado")
	_ok("madeira" not in estado["slots_ocupados"]
		and "folhas" not in estado["slots_ocupados"],
		"recursos a zero: slots vazios outra vez")
	_ok(bool(inventario.call("equipar_selecionado")),
		"equipar para o save")
	await _esperar(5)
	_ok(bool(save.call("save_game", true)), "save guardado")
	ferramentas.call("unequip")
	rec.call("debug_set_inventory",
		{"madeira": 5, "folhas": 5, "pedra": 5, "sucata": 5, "minerio": 5})
	_ok(bool(save.call("load_game")), "load carregado")
	await _esperar(10)
	estado = inventario.call("estado")
	_ok(String(ferramentas.call("get_equipped")) == "machado"
		and "machado" not in estado["slots_ocupados"]
		and "madeira" not in estado["slots_ocupados"],
		"load repõe equipada (slot vazio) e contagens a zero")
	_ok(bool(inventario.call("desequipar")),
		"desequipar depois do load")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok("machado" in estado["slots_ocupados"],
		"depois do load, desequipar devolve ao inventário")
	DirAccess.remove_absolute("user://ilha_save.cfg")
	_ok(not FileAccess.file_exists("user://ilha_save.cfg"),
		"save de teste apagado")
	print("MISSOES passo=", mis.call("get_step_index"))
	print("DRAW_CALLS_RESUMO fechado=", dc_fechado,
		" inventario_vazio=", dc_vazio)
	print("SLOTS_INVENTARIO AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
