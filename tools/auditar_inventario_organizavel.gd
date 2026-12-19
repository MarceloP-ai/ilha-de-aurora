extends SceneTree
## Auditoria do inventario organizavel (2026-12-19): arrastar
## um item para outro espaco troca os dois de lugar (inclusive
## espaco vazio), botoes Mover/Repor ordem, equipar/desequipar
## por arrasto intactos, ordem na preferencia e no save, save
## antigo sem a chave na ordem inicial. Toque real com
## InputEventScreenTouch/Drag; HOME isolado na execucao.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_inventario_organizavel.gd

const SAIDA := "/home/hatch/workspace/godot/inventario-organizavel-capturas/"
const ORDEM_PADRAO: Array = ["madeira", "folhas", "pedra", "sucata",
	"minerio", "machado", "picareta", "facao", "pa", "tocha",
	"fogueira", "cama", "escudo_viking", "armadura_viking"]

var _checks := 0
var _erros := 0
var _inv: Node = null


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _toque(pos: Vector2, premido: bool, indice: int = 31) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _tocar_controle(c: Control, indice: int = 31) -> void:
	var centro := c.get_global_rect().get_center()
	_toque(centro, true, indice)
	await _frames(3)
	_toque(centro, false, indice)
	await _frames(6)


func _celula(key: String) -> Control:
	return (_inv.get("_slot_panels") as Dictionary)[key]


func _ordem() -> Array:
	return _inv.call("ordem_inventario")


## Arrasta com toque real do centro de um controlo para outro.
func _arrastar(de: Control, para: Control, captura: String = "") -> void:
	var a := de.get_global_rect().get_center()
	var b := para.get_global_rect().get_center()
	_toque(a, true)
	await _frames(3)
	var anterior := a
	for i in range(1, 9):
		var pos := a.lerp(b, float(i) / 8.0)
		var ev := InputEventScreenDrag.new()
		ev.index = 31
		ev.position = pos
		ev.relative = pos - anterior
		Input.parse_input_event(ev)
		anterior = pos
		await _frames(2)
	if captura != "":
		await _captura(captura)
	_toque(b, false)
	await _frames(8)


func _captura(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(SAIDA)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img != null and img.save_png(SAIDA + nome) == OK,
		"captura " + nome)


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(40)
	var nino: CharacterBody3D = main.get_node("Nino")
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	_inv = main.get_node("Inventario")
	var recursos: Node = main.get_node("Recursos")
	var ferramentas: Node = main.get_node("Ferramentas")
	var guardar: Node = main.get_node("GuardarJogo")

	_ok(_ordem() == ORDEM_PADRAO, "ordem inicial padrao")
	recursos.call("debug_set_inventory",
		{"madeira": 7, "folhas": 5, "pedra": 3, "sucata": 2})
	ferramentas.call("apply_save_data",
		{"owned": {"machado": 80}, "equipped": ""})
	_ok(bool(_inv.call("open_inventory", "inventario")), "mochila abre")
	await _frames(15)
	var frame: Control = _inv.get("_frame")
	var rect := frame.get_global_rect()
	_ok(rect.position.x >= 0.0 and rect.position.y >= 0.0
		and rect.end.x <= 1280.0 and rect.end.y <= 720.0,
		"painel cabe em 1280x720 " + str(rect))
	var repor := frame.find_child("BotaoReporOrdem", true, false) as Button
	var mover_esq := frame.find_child("BotaoMoverEsquerda", true,
		false) as Button
	var mover_dir := frame.find_child("BotaoMoverDireita", true,
		false) as Button
	_ok(repor != null and repor.get_global_rect().size.y >= 40.0,
		"botao Repor ordem presente")
	_ok(mover_esq != null and mover_dir != null
		and mover_esq.get_global_rect().size.y >= 44.0
		and mover_dir.get_global_rect().size.y >= 44.0,
		"botoes Mover >=44px")
	# Nada cortado no fundo: Mover, total e feedback dentro da moldura.
	var total_lab: Label = _inv.get("_total_label")
	var feedback_lab: Label = _inv.get("_feedback_label")
	_ok(mover_dir.get_global_rect().end.y <= rect.end.y
		and mover_esq.get_global_rect().end.y <= rect.end.y,
		"botoes Mover dentro da moldura " + str(mover_dir.get_global_rect()))
	_ok(total_lab.get_global_rect().end.y <= rect.end.y
		and feedback_lab.get_global_rect().end.y <= rect.end.y,
		"total e feedback dentro da moldura")
	await _captura("01-antes.png")

	# Toque curto continua a selecionar (sem trocar nada).
	await _tocar_controle(_celula("pedra"))
	_ok(String(_inv.call("estado")["sel_item"]) == "pedra"
		and _ordem() == ORDEM_PADRAO,
		"toque curto seleciona sem trocar")

	# Arrastar Madeira -> Pedra troca os dois de lugar.
	await _arrastar(_celula("madeira"), _celula("pedra"),
		"02-arrastando.png")
	var ordem := _ordem()
	_ok(ordem[0] == "pedra" and ordem[2] == "madeira",
		"arrastar troca Madeira/Pedra " + str(ordem.slice(0, 4)))
	var grade: GridContainer = _inv.get("_grid")
	_ok(grade.get_child(0) == _celula("pedra")
		and grade.get_child(2) == _celula("madeira"),
		"grelha reflete a nova ordem")
	_ok(String(_inv.call("estado")["sel_item"]) == "madeira",
		"item arrastado fica selecionado")
	await _captura("03-depois-troca.png")

	# Arrastar para um espaco vazio (item nao obtido) tambem move.
	await _arrastar(_celula("madeira"), _celula("escudo_viking"))
	ordem = _ordem()
	_ok(ordem[12] == "madeira" and ordem[2] == "escudo_viking"
		and bool(_inv.call("slot_ocupado", "madeira")),
		"arrastar para espaco vazio move o item")

	# Botoes Mover: alternativa sem arrastar.
	_inv.call("selecionar_item", "madeira")
	await _frames(4)
	var antes_mover := _ordem()
	await _tocar_controle(mover_esq)
	ordem = _ordem()
	_ok(ordem[11] == "madeira" and ordem[12] == antes_mover[11],
		"botao Mover esquerda troca com o vizinho")

	# Repor ordem volta ao inicial.
	await _tocar_controle(repor)
	_ok(_ordem() == ORDEM_PADRAO, "Repor ordem volta ao inicial")

	# Equipar por arrasto continua a funcionar.
	var equip_panels: Dictionary = _inv.get("_equip_slot_panels")
	await _arrastar(_celula("machado"), equip_panels["mao_direita"])
	_ok(String(ferramentas.call("get_equipped")) == "machado"
		and not bool(_inv.call("slot_ocupado", "machado")),
		"arrastar para a mao equipa")
	# Desequipar largando noutro espaco: volta e fica nesse lugar.
	await _arrastar(equip_panels["mao_direita"], _celula("folhas"))
	ordem = _ordem()
	_ok(String(ferramentas.call("get_equipped")) == ""
		and ordem[1] == "machado" and ordem[5] == "folhas"
		and bool(_inv.call("slot_ocupado", "machado")),
		"desequipar para outro espaco troca e devolve")

	# Com filtro, Mover salta os escondidos.
	_inv.call("set_filter", "recursos")
	await _frames(6)
	_ok(int(_inv.call("get_visible_item_count")) == 7,
		"filtro recursos mostra 7")
	_inv.call("selecionar_item", "madeira")
	await _frames(4)
	var vizinho := String(_inv.call("_vizinho_visivel", "madeira", 1))
	var antes_filtro := _ordem()
	await _tocar_controle(mover_dir)
	ordem = _ordem()
	_ok(vizinho != "" and ordem[antes_filtro.find(vizinho)] == "madeira"
		and ordem[antes_filtro.find("madeira")] == vizinho,
		"Mover com filtro troca com o vizinho visivel")
	_inv.call("set_filter", "tudo")
	await _frames(6)

	# Entrada corrompida/parcial nunca perde itens.
	_inv.call("definir_ordem_inventario",
		["pedra", "pedra", "desconhecido", "madeira"])
	ordem = _ordem()
	var unicos := {}
	for k in ordem:
		unicos[k] = true
	_ok(ordem.size() == 14 and unicos.size() == 14
		and ordem[0] == "pedra" and ordem[1] == "madeira",
		"ordem corrompida sanitizada sem perder itens")

	# Preferencia guardada e preservada ao guardar configuracoes.
	var cfg := ConfigFile.new()
	_ok(cfg.load("user://ilha_settings.cfg") == OK
		and (cfg.get_value("mochila", "ordem", []) as Array) == _ordem(),
		"ordem guardada na preferencia")
	main.call("_save_settings")
	var cfg2 := ConfigFile.new()
	_ok(cfg2.load("user://ilha_settings.cfg") == OK
		and (cfg2.get_value("mochila", "ordem", []) as Array) == _ordem()
		and cfg2.has_section_key("hud", "som"),
		"guardar configuracoes nao apaga a ordem")

	# Save do jogo leva a ordem; carregar repoe.
	guardar.set("_save_path", "user://auditoria_inventario.cfg")
	guardar.set("_backup_path", "user://auditoria_inventario.cfg.bak")
	guardar.set("_temp_path", "user://auditoria_inventario.cfg.tmp")
	var ordem_guardada := _ordem()
	_ok(bool(guardar.call("save_game", true)), "guardar jogo")
	var cfg_save := ConfigFile.new()
	_ok(cfg_save.load("user://auditoria_inventario.cfg") == OK
		and int(cfg_save.get_value("meta", "version", 0)) == 3
		and ((cfg_save.get_value("game", "inventory_order", {})
			as Dictionary).get("ordem", []) as Array) == ordem_guardada,
		"save v3 contem a ordem")
	_inv.call("repor_ordem_padrao")
	_ok(_ordem() == ORDEM_PADRAO, "ordem baralhada antes de carregar")
	_ok(bool(guardar.call("load_game")), "carregar jogo")
	await _frames(10)
	_ok(_ordem() == ordem_guardada, "carregar repoe a ordem guardada")
	_ok(int((recursos.call("get_inventory") as Dictionary)["madeira"]) == 7,
		"inventario intacto apos carregar")

	# Save antigo (sem inventory_order): ordem inicial, sem perder.
	var cfg_antigo := ConfigFile.new()
	cfg_antigo.set_value("meta", "version", 3)
	cfg_antigo.set_value("nino", "x", 0.0)
	cfg_antigo.set_value("nino", "z", 14.0)
	cfg_antigo.set_value("nino", "rot", 0.0)
	cfg_antigo.set_value("time", "hour", 9.0)
	cfg_antigo.set_value("game", "resources",
		{"inventory": {"madeira": 9, "folhas": 1, "pedra": 0,
			"sucata": 0, "minerio": 0}, "total": 10})
	cfg_antigo.save("user://auditoria_inventario.cfg")
	_ok(bool(guardar.call("load_game")), "save antigo carrega")
	await _frames(10)
	_ok(_ordem() == ORDEM_PADRAO
		and int((recursos.call("get_inventory") as Dictionary)["madeira"]) == 9,
		"save antigo: ordem inicial e inventario preservado")

	# Ordem corrompida dentro do save tambem sanitiza.
	cfg_antigo.set_value("game", "inventory_order",
		{"ordem": ["madeira", "madeira", "xpto"]})
	cfg_antigo.save("user://auditoria_inventario.cfg")
	_ok(bool(guardar.call("load_game")), "save com ordem corrompida carrega")
	await _frames(10)
	ordem = _ordem()
	unicos.clear()
	for k in ordem:
		unicos[k] = true
	_ok(ordem.size() == 14 and unicos.size() == 14 and ordem[0] == "madeira",
		"ordem corrompida do save sanitizada")

	_inv.call("repor_ordem_padrao")
	_inv.call("close_inventory", true)
	await _frames(6)
	print("AUDITORIA INVENTARIO ORGANIZAVEL: %d verificacoes, %d erros" % [
		_checks, _erros])
	quit(1 if _erros > 0 else 0)
