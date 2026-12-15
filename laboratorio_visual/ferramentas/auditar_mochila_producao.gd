extends SceneTree
## Auditoria da Mochila + Livro de Sobrevivência em PRODUÇÃO
## (aplicação do guia aprovado, 2026-12-12). Na cena real:
## - BotaoCriar/PainelCrafting aposentados; ranhura do arco fica
##   para Dormir/Cancelar; open_crafting é no-op;
## - missões 0->5 com a tocha criada pelo Livro;
## - craft com desconto certo, falta recusa sem descontar,
##   placeholders Cerca/Corda e Fogueira forte (MESA, sem mesa colocada)
##   recusam sem descontar;
## - equipar/desequipar pelo detalhe e por arrastar;
## - reparar ferramenta gasta pelo Livro;
## - Fogueira/Cabana/Cama posicionadas pelo Livro (fecha a
##   Mochila, fantasma, recursos só ao Confirmar);
## - calor congela com a Mochila aberta e sobe com tocha/fogueira;
## - save/load v2 e save antigo v1 preservam inventário/equipamento;
## - capturas Inventário/Livro pronto/Livro falta/MESA/noite e
##   draw calls fechado vs aberto.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_mochila_producao.gd
##     -- <inventario> <livro_pronto> <livro_falta> <mesa> <noite>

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
	# Tempo real + poucos quadros: na VM (llvmpipe) cada quadro
	# demora ~0,15 s; esperar n quadros estourava o timeout.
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


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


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


func _arrastar(inventario: Node, de: Vector2, para: Vector2) -> void:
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


func _centro(no: Control) -> Vector2:
	return no.get_global_rect().get_center()


func _colocar_do_livro(id: String, spots: Array, yaw: float) -> bool:
	var inventario: Node = _main.get_node("Inventario")
	var pos: Node = _main.get_node("Posicionamento")
	var nino := _nino()
	# Os spots historicos podem cair sobre nos novos da
	# praia (pedrinhas/palmeiras): acrescentar celulas
	# livres procuradas na validacao real como reserva.
	var candidatos: Array = spots.duplicate()
	var dist := 2.8 if id == "abrigo" else 2.0
	nino.position = Vector3(-14, 1, -14)
	nino.velocity = Vector3.ZERO
	for z in range(6, 21):
		for x in range(-10, 21):
			if candidatos.size() >= spots.size() + 4:
				break
			if bool(pos.call("_validate", Vector2i(x, z), id, 0)):
				candidatos.append(Vector3(float(x), 1.0,
						float(z) + dist))
	for spot in candidatos:
		await _esperar_livre()
		nino.position = spot
		nino.velocity = Vector3.ZERO
		nino.rotation.y = yaw
		await _esperar_fisica(20)
		if not bool(inventario.call("open_inventory", "livro")):
			continue
		inventario.call("selecionar_craft", id)
		await _esperar(5)
		var antes := _inv()
		if not bool(inventario.call("tentar_craft")):
			continue
		_ok(not bool(inventario.call("is_open")),
			"Mochila fechou ao posicionar " + id)
		_ok(bool(pos.call("is_placing")), "fantasma ativo: " + id)
		_ok(antes == _inv(),
			"nada descontado antes do Confirmar: " + id)
		await _esperar(10)
		await _esperar_fisica(10)
		print("FANTASMA ", id, " celula=", pos.get("_ghost_cell"),
			" nino=", nino.position,
			" rot_y=", snappedf(nino.rotation.y, 0.01),
			" valido=", pos.call("get_ghost_valid"))
		if not bool(pos.call("get_ghost_valid")):
			pos.call("cancel_placement")
			await _esperar_fisica(10)
			continue
		_ok(true, "fantasma válido: " + id)
		var confirmado := bool(pos.call("confirm_placement"))
		_ok(confirmado, "Confirmar posicionamento: " + id)
		await create_timer(1.4).timeout
		await _esperar_fisica(20)
		return confirmado
	_ok(false, "fantasma válido: " + id)
	return false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 5:
		push_error("uso: auditar_mochila_producao.gd -- <inventario> "
			+ "<livro_pronto> <livro_falta> <mesa> <noite>")
		quit(1)
		return
	var nomes := ["inventario", "livro_pronto", "livro_falta", "mesa", "noite"]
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
	var pos: Node = _main.get_node("Posicionamento")
	var mis: Node = _main.get_node("Missoes")
	var dia: Node = _main.get_node("CicloDiaNoite")
	var inventario: Node = _main.get_node("Inventario")
	var calor: Node = _main.get_node("CalorNoite")
	var save: Node = _main.get_node("GuardarJogo")
	var canvas: CanvasLayer = _main.get_node("CanvasLayer")
	var nino := _nino()
	dia.call("set_time_of_day", 10.0)
	nino.position = Vector3(0, 1.0, 14.5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(30)
	var dc_fechado := await _draw_calls("fechado")

	# ---- Criar aposentado, arco estável ----
	_ok(canvas.get_node_or_null("BotaoCriar") == null,
		"BotaoCriar aposentado (não existe)")
	_ok(canvas.get_node_or_null("PainelCrafting") == null,
		"PainelCrafting aposentado (não existe)")
	_ok(canvas.get_node_or_null("BotaoDormir") != null,
		"BotaoDormir continua na ranhura do arco")
	_ok(canvas.get_node_or_null("BotaoCancelar") != null,
		"BotaoCancelar continua na ranhura do arco")
	var gohud: Script = load("res://ui/ilha_gohud.gd")
	var centros: Dictionary = gohud.call("arc_centers",
		Vector2(1280, 720), Vector4.ZERO)
	_ok(centros.has("criar") and centros.has("coletar"),
		"geometria do arco intacta (ranhura criar existe)")
	rec.call("open_crafting")
	await _esperar(5)
	_ok(not bool(rec.call("is_crafting_open")),
		"open_crafting é no-op (sem caderno)")

	# ---- Missões: destroços + coletar 3 ----
	_ok(int(mis.call("get_step_index")) == 0, "missões começam no passo 0")
	nino.position = Vector3(-22, 1.0, 5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(30)
	_ok(int(mis.call("get_step_index")) == 1,
		"passo destroços completo")
	_ok(await _coletar_no(0), "coletou madeira (nó 0)")
	_ok(await _coletar_no(18), "coletou folhas (nó 18)")
	_ok(await _coletar_no(94), "coletou pedrinhas (nó 94; pedra grande exige picareta)")
	await _esperar_fisica(20)
	_ok(int(rec.call("get_total_collected")) >= 3, "3 recursos coletados")
	_ok(int(mis.call("get_step_index")) == 2,
		"passo coletar completo; tocha é o passo atual")

	# ---- Livro pronto (semente do guia) ----
	rec.call("debug_set_inventory",
		{"madeira": 6, "folhas": 3, "pedra": 2, "sucata": 1, "minerio": 1})
	nino.position = Vector3(0, 1.0, 14.5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(20)
	_ok(bool(inventario.call("open_inventory", "livro")),
		"Mochila abre direto no Livro")
	inventario.call("selecionar_craft", "machado")
	await _esperar(10)
	var estado: Dictionary = inventario.call("estado")
	_ok(String(estado["aba"]) == "livro" and bool(estado["craft_ativo"]),
		"Livro: Machado CRIAR ativo (6/2, 2/2)")
	var dc_livro := await _draw_calls("livro_aberto")
	await _capturar("livro_pronto")
	_ok(bool(inventario.call("tentar_craft")), "Machado criado pelo Livro")
	var inv := _inv()
	_ok(int(inv["madeira"]) == 4 and int(inv["pedra"]) == 0,
		"desconto Machado: madeira 6->4, pedra 2->0")
	_ok(bool(ferramentas.call("has_tool", "machado")),
		"Machado no inventário real")

	# ---- Falta recusa sem descontar ----
	inventario.call("selecionar_craft", "cama")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok(not bool(estado["craft_ativo"])
		and String(estado["craft_estado"]) == "falta",
		"Cama sem folhas: CRIAR desativado (falta)")
	var antes := _inv()
	_ok(not bool(inventario.call("tentar_craft")),
		"tentar_craft recusa sem materiais")
	_ok(antes == _inv(), "nada descontado na recusa por falta")
	await _capturar("livro_falta")

	# ---- Placeholders e MESA recusam sem descontar ----
	for ph in ["cerca", "corda"]:
		inventario.call("selecionar_craft", ph)
		await _esperar(3)
		antes = _inv()
		_ok(not bool(inventario.call("tentar_craft")),
			"placeholder %s recusado (Em breve)" % ph)
		_ok(antes == _inv(), "placeholder %s não desconta" % ph)
	inventario.call("selecionar_craft", "fogueira_forte")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok(String(estado["craft_estado"]) == "mesa"
		and not bool(estado["craft_ativo"]),
		"Fogueira forte travada com selo MESA")
	antes = _inv()
	_ok(not bool(inventario.call("tentar_craft")),
		"Fogueira forte recusada pelo Livro")
	_ok(not bool(rec.call("try_craft", "fogueira")),
		"Fogueira forte recusada também por try_craft")
	_ok(antes == _inv() and int(rec.call("get_fire_level")) == 0,
		"Fogueira forte travada não desconta nem sobe nível")
	await _capturar("mesa")

	# ---- Tocha pelo Livro completa o passo da missão ----
	inventario.call("selecionar_craft", "tocha")
	await _esperar(5)
	_ok(bool(inventario.call("tentar_craft")), "Tocha criada pelo Livro")
	inv = _inv()
	_ok(int(inv["madeira"]) == 2 and int(inv["folhas"]) == 2,
		"desconto Tocha: madeira 4->2, folhas 3->2")
	_ok(bool(rec.call("has_torch")), "tocha existe no jogo")
	await _esperar_fisica(20)
	_ok(int(mis.call("get_step_index")) == 3,
		"missão: passo tocha completo via Livro")

	# ---- Inventário: detalhe, equipar e arrastar ----
	inventario.call("mostrar_aba", "inventario")
	inventario.call("selecionar_item", "machado")
	await _esperar(10)
	var dc_inv := await _draw_calls("inventario_aberto")
	await _capturar("inventario")
	_ok(bool(inventario.call("equipar_selecionado")),
		"equipar Machado pelo detalhe")
	_ok(String(ferramentas.call("get_equipped")) == "machado",
		"Machado equipado (Mão Direita)")
	_ok(bool(inventario.call("equipar_selecionado")),
		"desequipar Machado pelo detalhe")
	_ok(String(ferramentas.call("get_equipped")) == "",
		"Machado desequipado pelo detalhe")
	await _esperar(10)
	var paineis: Dictionary = inventario.get("_slot_panels")
	var lugares: Dictionary = inventario.get("_equip_slot_panels")
	_arrastar(inventario, _centro(paineis["machado"]),
		_centro(lugares["mao_direita"]))
	await _esperar(10)
	_ok(String(ferramentas.call("get_equipped")) == "machado",
		"arrastar grade->Mão Direita equipa")
	_arrastar(inventario, _centro(lugares["mao_direita"]),
		_centro(paineis["machado"]))
	await _esperar(10)
	_ok(String(ferramentas.call("get_equipped")) == "",
		"arrastar Mão Direita->grade desequipa")
	_ok(bool(inventario.call("equipar_selecionado")),
		"reequipar Machado para reparo/save")

	# ---- Reparar pelo Livro ----
	ferramentas.call("debug_set_durability", "machado", 50)
	inventario.call("mostrar_aba", "livro")
	inventario.call("selecionar_craft", "reparar_machado")
	await _esperar(5)
	estado = inventario.call("estado")
	_ok(bool(estado["craft_ativo"]), "Reparar Machado ativo no Livro")
	_ok(bool(inventario.call("tentar_craft")), "Machado reparado pelo Livro")
	inv = _inv()
	_ok(int(inv["madeira"]) == 0 and int(inv["minerio"]) == 0,
		"desconto reparo: madeira 2->0, minério 1->0")
	_ok(int(ferramentas.call("get_durability", "machado")) == 100,
		"durabilidade reposta a 100")

	# ---- Posicionar pelo Livro: Fogueira, Cabana, Cama ----
	rec.call("debug_set_inventory",
		{"madeira": 20, "folhas": 12, "pedra": 6, "sucata": 2, "minerio": 1})
	inventario.call("close_inventory", true)
	_ok(await _colocar_do_livro("fogueira", [Vector3(0, 1.0, 14.0)], PI),
		"Fogueira posicionada pelo Livro")
	inv = _inv()
	_ok(int(pos.call("get_placed_count", "fogueira")) == 1
		and int(inv["madeira"]) == 17 and int(inv["pedra"]) == 4,
		"Fogueira sólida; desconto só no Confirmar (20/6->17/4)")
	var entrada_abrigo: Dictionary = rec.call(
		"get_survival_book_entry", "abrigo")
	_ok(String(entrada_abrigo.get("name", "")) == "Cabana",
		"abrigo mostra-se Cabana (rótulo do guia, id intacto)")
	_ok(await _colocar_do_livro("abrigo", [Vector3(-19, 1.0, 16.5), Vector3(13, 1.0, 17.0)], PI),
		"Cabana posicionada pelo Livro")
	inv = _inv()
	_ok(int(pos.call("get_placed_count", "abrigo")) == 1
		and int(inv["madeira"]) == 11 and int(inv["folhas"]) == 8,
		"Cabana sólida; desconto só no Confirmar (17/12->11/8)")
	_ok(await _colocar_do_livro("cama", [Vector3(3, 1.0, 15.0), Vector3(-3, 1.0, 15.0)], PI),
		"Cama posicionada pelo Livro")
	inv = _inv()
	_ok(bool(rec.call("bed_built"))
		and int(inv["madeira"]) == 7 and int(inv["folhas"]) == 4,
		"Cama sólida; desconto só no Confirmar (11/8->7/4)")
	await _esperar_fisica(20)
	_ok(int(mis.call("get_step_index")) == 4,
		"missão: passo cama completo; dormir é o atual")

	# ---- Calor: congela na Mochila, sobe fechada; captura noite ----
	dia.call("set_time_of_day", 23.0)
	nino.position = Vector3(1.5, 1.0, 13.5)
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(20)
	_ok(bool(inventario.call("open_inventory", "livro")),
		"Mochila abre à noite")
	inventario.call("selecionar_craft", "fogueira_forte")
	await _esperar(10)
	await _capturar("noite")
	calor.call("debug_set_warmth", 50.0)
	await create_timer(1.0).timeout
	var calor_aberto: float = calor.call("get_warmth")
	_ok(absf(calor_aberto - 50.0) < 0.01,
		"calor congela com a Mochila aberta (50 -> %.2f)" % calor_aberto)
	inventario.call("close_inventory", true)
	await create_timer(1.0).timeout
	var calor_fechado: float = calor.call("get_warmth")
	_ok(calor_fechado > calor_aberto,
		"calor sobe fechada junto à fogueira/tocha (%.2f -> %.2f)"
		% [calor_aberto, calor_fechado])

	# ---- Dormir completa a cadeia 0->5 ----
	dia.call("set_time_of_day", 4.5)
	var camas: Array = rec.call("get_bed_positions")
	_ok(not camas.is_empty(), "cama registada para dormir")
	if not camas.is_empty():
		var cama: Vector3 = camas[0]
		nino.position = Vector3(cama.x, 1.0, cama.z - 1.5)
		nino.velocity = Vector3.ZERO
		await _esperar_fisica(20)
		var horas: float = mis.call("_hours_until_morning")
		_ok(bool(mis.call("_begin_sleep", horas)),
			"sono começou junto à cama às 04:30")
		var tentativas := 0
		while tentativas < 60 and int(mis.call("get_step_index")) < 5:
			await create_timer(0.5).timeout
			tentativas += 1
		print("MISSOES apos sono passo=", mis.call("get_step_index"),
			" hora=", snappedf(float(dia.call("get_hour")), 0.01))
		_ok(int(mis.call("get_step_index")) >= 5,
			"cadeia de missões completa 0->5 (tocha pelo Livro)")

	# ---- Save/load v2 preserva inventário e equipamento ----
	dia.call("set_time_of_day", 10.0)
	rec.call("debug_set_inventory",
		{"madeira": 9, "folhas": 8, "pedra": 7, "sucata": 6, "minerio": 5})
	ferramentas.call("debug_set_durability", "machado", 80)
	if String(ferramentas.call("get_equipped")) != "machado":
		ferramentas.call("equip", "machado")
	_ok(bool(save.call("save_game", true)), "save v2 guardado")
	rec.call("debug_set_inventory",
		{"madeira": 0, "folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0})
	ferramentas.call("unequip")
	ferramentas.call("debug_set_durability", "machado", 10)
	_ok(bool(save.call("load_game")), "load v2 carregado")
	inv = _inv()
	_ok(int(inv["madeira"]) == 9 and int(inv["folhas"]) == 8
		and int(inv["pedra"]) == 7 and int(inv["sucata"]) == 6
		and int(inv["minerio"]) == 5,
		"load v2 repõe contagens do inventário")
	_ok(String(ferramentas.call("get_equipped")) == "machado"
		and int(ferramentas.call("get_durability", "machado")) == 80,
		"load v2 repõe equipamento e durabilidade")
	_ok(bool(rec.call("has_torch")) and bool(rec.call("bed_built"))
		and int(pos.call("get_placed_count", "abrigo")) == 1,
		"load v2 repõe tocha, cama e Cabana")

	# ---- Save antigo v1: migra e preserva inventário/equipamento ----
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 1)
	cfg.set_value("time", "hour", 10.0)
	cfg.set_value("nino", "x", 4.0)
	cfg.set_value("nino", "z", 1.0)
	cfg.set_value("nino", "rot", 0.0)
	cfg.set_value("warmth", "value", 88.0)
	cfg.set_value("game", "resources", rec.call("get_save_data"))
	cfg.set_value("game", "tools", ferramentas.call("get_save_data"))
	cfg.set_value("game", "missions", mis.call("get_save_data"))
	cfg.set_value("game", "placement", pos.call("get_save_data"))
	_ok(cfg.save("user://ilha_save.cfg") == OK, "save v1 de teste escrito")
	rec.call("debug_set_inventory",
		{"madeira": 0, "folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0})
	ferramentas.call("unequip")
	_ok(bool(save.call("load_game")), "load de save antigo v1")
	inv = _inv()
	_ok(int(inv["madeira"]) == 9 and int(inv["minerio"]) == 5
		and String(ferramentas.call("get_equipped")) == "machado",
		"save v1 preserva inventário e equipamento")
	_ok(nino.position.is_equal_approx(Vector3(10, 1.0, 2.5)),
		"save v1 migra posição do Nino x2,5")
	DirAccess.remove_absolute("user://ilha_save.cfg")
	_ok(not FileAccess.file_exists("user://ilha_save.cfg"),
		"save de teste apagado")

	print("DRAW_CALLS_RESUMO fechado=", dc_fechado,
		" inventario=", dc_inv, " livro=", dc_livro)
	print("MOCHILA_PRODUCAO AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
