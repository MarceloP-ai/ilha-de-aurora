extends SceneTree
## Auditoria: TODO item equipado desequipa e volta ao inventário
## (regra do Marcelo, 2026-12-13) — 4 ferramentas + tocha,
## botão do detalhe, toque no lugar ocupado, arrastar para a
## grade, lugares vazios sem ação, save/load dos dois estados.
## Uso Xvfb 1280x720 opengl3, args: <equipados> <tocha_guardada>
## <reequipada>

var _main: Node3D
var _erros := 0
var _caps := {}

func _ok(c: bool, n: String) -> void:
	if c: print("OK   ", n)
	else:
		_erros += 1
		printerr("FALHA ", n)

func _esperar(n: int) -> void:
	await create_timer(float(n) / 60.0).timeout
	for i in range(3): await process_frame

func _cap(nome: String) -> void:
	await _esperar(8)
	var err := root.get_texture().get_image().save_png(String(_caps[nome]))
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _caps[nome])

func _centro(c: Control) -> Vector2: return c.get_global_rect().get_center()

func _tocar(pos: Vector2) -> void:
	var inv := _main.get_node("Inventario")
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.pressed = pressed; e.position = pos
		inv.call("_input", e)

func _arrastar(de: Vector2, para: Vector2) -> void:
	var inv := _main.get_node("Inventario")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT; press.pressed = true; press.position = de
	inv.call("_input", press)
	for pos in [de.lerp(para, 0.4), para]:
		var m := InputEventMouseMotion.new(); m.position = pos
		inv.call("_input", m)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT; rel.pressed = false; rel.position = para
	inv.call("_input", rel)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: -- <equipados> <tocha_guardada> <reequipada>"); quit(1); return
	_caps = {"equipados": args[0], "guardada": args[1], "reequipada": args[2]}
	_run()

func _run() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _esperar(60)
	var rec := _main.get_node("Recursos")
	var tools := _main.get_node("Ferramentas")
	var inv := _main.get_node("Inventario")
	var save := _main.get_node("GuardarJogo")
	var nino := _main.get_node("Nino")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	# Dar todas as ferramentas + tocha pelo craft real.
	rec.call("debug_set_inventory", {"madeira": 30, "folhas": 5, "pedra": 30, "sucata": 5, "minerio": 0})
	for tid in ["machado", "picareta", "facao", "pa"]:
		_ok(bool(tools.call("craft_tool", tid)), "criou " + tid)
	_ok(bool(rec.call("try_craft", "tocha")), "criou tocha (equipada ao criar)")
	_ok(bool(rec.call("is_torch_equipped")), "tocha nasce equipada")
	_ok(bool(inv.call("open_inventory", "inventario")), "Mochila abre")
	await _esperar(10)
	var lugares: Dictionary = inv.get("_equip_slot_panels")
	var rotulos: Dictionary = inv.get("_equip_labels")
	var paineis: Dictionary = inv.get("_slot_panels")
	# Lugares vazios: toque sem ação.
	_tocar(_centro(lugares["cabeca"])); await _esperar(5)
	_tocar(_centro(lugares["peito"])); await _esperar(5)
	_ok(not bool(inv.call("desequipar_slot", "cabeca")), "Cabeça vazia: desequipar sem ação")
	_ok(not bool(inv.call("desequipar_item", "madeira")), "item não equipável: sem ação")
	# Cada ferramenta: equipar, slot vazio, desequipar pelo botão.
	for tid in ["machado", "picareta", "facao", "pa"]:
		inv.call("selecionar_item", tid)
		_ok(bool(inv.call("equipar_selecionado")), tid + " equipada")
		await _esperar(5)
		var st: Dictionary = inv.call("estado")
		_ok(tid not in st["slots_ocupados"] and "tocha" not in st["slots_ocupados"],
			tid + "+tocha equipadas fora dos slots")
		_ok((rotulos["mao_esquerda"] as Label).text == "Tocha", "tocha na esquerda com " + tid)
		_ok(bool(inv.call("equipar_selecionado")), tid + " DESEQUIPAR pelo detalhe")
		await _esperar(5)
		st = inv.call("estado")
		_ok(tid in st["slots_ocupados"], tid + " voltou ao inventário")
	# Equipar machado; captura dos dois equipados.
	inv.call("selecionar_item", "machado"); inv.call("equipar_selecionado")
	await _esperar(8)
	await _cap("equipados")
	# Desequipar a TOCHA tocando na Mão Esquerda.
	_tocar(_centro(lugares["mao_esquerda"])); await _esperar(8)
	var st2: Dictionary = inv.call("estado")
	_ok(not bool(rec.call("is_torch_equipped")) and bool(rec.call("has_torch")),
		"toque Mão Esquerda: tocha desequipada mas continua a ter")
	_ok("tocha" in st2["slots_ocupados"], "tocha voltou ao slot do inventário")
	_ok((rotulos["mao_esquerda"] as Label).text == "Vazio", "Mão Esquerda Vazio")
	var tocha_node: Node3D = nino.get_node_or_null("BracoEsquerdo/Tocha")
	if tocha_node == null: tocha_node = nino.get_node_or_null("BracoDireito/Tocha")
	_ok(tocha_node != null and not tocha_node.visible, "visual da tocha removido da mão")
	await _cap("guardada")
	# Reequipar arrastando grade -> mão; volta à esquerda.
	_arrastar(_centro(paineis["tocha"]), _centro(lugares["mao_esquerda"]))
	await _esperar(8)
	_ok(bool(rec.call("is_torch_equipped")), "arrastar grade->mão reequipa tocha")
	_ok((rotulos["mao_esquerda"] as Label).text == "Tocha", "tocha reequipada na esquerda")
	await _cap("reequipada")
	# Desequipar tocha arrastando mão -> grade.
	_arrastar(_centro(lugares["mao_esquerda"]), _centro(paineis["tocha"]))
	await _esperar(8)
	_ok(not bool(rec.call("is_torch_equipped")), "arrastar mão->grade desequipa tocha")
	# Save com tocha guardada + machado equipado; load repõe.
	_ok(bool(save.call("save_game", true)), "save guardado")
	rec.call("set_torch_equipped", true); tools.call("unequip")
	_ok(bool(save.call("load_game")), "load carregado")
	await _esperar(8)
	_ok(not bool(rec.call("is_torch_equipped")) and bool(rec.call("has_torch")),
		"load: tocha guardada no inventário")
	_ok(String(tools.call("get_equipped")) == "machado", "load: machado equipado")
	# Save antigo sem torch_equipped: tocha equipada por padrão.
	var dados: Dictionary = rec.call("get_save_data"); dados.erase("torch_equipped")
	rec.call("apply_save_data", dados); await _esperar(5)
	_ok(bool(rec.call("is_torch_equipped")), "save antigo: tocha equipada por padrão")
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("DESEQUIPAR_TODOS AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)
