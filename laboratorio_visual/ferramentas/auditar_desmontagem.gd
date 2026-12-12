extends SceneTree
## Auditoria do protótipo de desmontagem (laboratório):
## palmeira, coqueiro e rocha dura (minério) REAIS da
## main.tscn, coletados pelo collect_nearest real (rendimento,
## toast, colisor desligado) e desmontados em peças pelo
## laboratorio_visual/ilha/desmontagem.gd em vez de encolherem
## e sumirem. Verifica: peças nascem, colisor desligado,
## rendimento inalterado, limpeza completa (pool volta a 0
## peças ativas, sem resíduo), lascas nos golpes não finais do
## minério e draw calls antes/durante/depois.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_desmontagem.gd
##     -- <prefixo_capturas>

var _lab: Node3D
var _main: Node3D
var _erros := 0
var _prefixo := ""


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


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _capturar(sufixo: String) -> void:
	for i in range(2):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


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


func _ir_para(indice: int) -> void:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	_nino().position = Vector3(p.x, 1.0, p.z + 1.2)
	_nino().velocity = Vector3.ZERO
	for i in range(6):
		await physics_frame


func _esperar_limpeza() -> bool:
	var espera := 0.0
	while int(_lab.call("pecas_ativas")) > 0 and espera < 6.0:
		await create_timer(0.2).timeout
		espera += 0.2
	return int(_lab.call("pecas_ativas")) == 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_desmontagem.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load(
		"res://laboratorio_visual/ilha/Desmontagem.tscn")
	_lab = cena.instantiate() as Node3D
	root.add_child(_lab)
	_main = _lab.get_node("Ilha") as Node3D
	for i in range(20):
		await process_frame
	await _acordar()
	var rec := _rec()
	var fer := _fer()
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	var nos: Array = rec.call("get_nodes")
	_ok(nos.size() == 94, "94 nos de recursos reais")
	_ok(int(_lab.call("pool_total")) == 80, "pool fixo de 80 pecas")
	_ok(int(_lab.call("pecas_ativas")) == 0, "sem pecas no arranque")

	# Ferramentas reais pelo craft: inventário de laboratório
	# chega para machado + picareta.
	rec.call("debug_set_inventory",
		{"madeira": 6, "folhas": 0, "pedra": 6, "sucata": 0, "minerio": 0})
	_ok(bool(fer.call("craft_tool", "machado")), "machado criado")
	_ok(bool(fer.call("craft_tool", "picareta")), "picareta criada")
	_ok(bool(fer.call("equip", "machado")), "machado equipado")

	# ---- Palmeira (índice 80): 1 golpe, desmonta ----
	await _ir_para(80)
	for i in range(4):
		await process_frame
	var dc_antes := _draw_calls()
	print("DRAW_CALLS antes palmeira=", dc_antes)
	await _capturar("palmeira-antes")
	var inv0 := _inv()
	_ok(bool(rec.call("collect_nearest")), "golpe final na palmeira")
	var n_pecas := int(_lab.call("desmontar_no", nos[80], _nino().position))
	print("PECAS palmeira=", n_pecas)
	_ok(n_pecas == 16, "palmeira desmonta em 16 pecas (3 tronco + centro + 12 folhas)")
	_ok(not bool(nos[80]["active"]), "palmeira inativa apos coleta")
	for i in range(3):
		await physics_frame
	_ok((nos[80]["shape"] as CollisionShape3D).disabled,
		"colisor da palmeira desligado")
	var inv := _inv()
	_ok(int(inv["madeira"]) == int(inv0["madeira"]) + 2
		and int(inv["folhas"]) == int(inv0["folhas"]) + 2,
		"rendimento palmeira inalterado (+2 Madeira +2 Folhas)")
	await create_timer(0.18).timeout
	await _capturar("palmeira-impacto")
	var dc_durante := _draw_calls()
	print("DRAW_CALLS durante palmeira=", dc_durante)
	await create_timer(0.75).timeout
	await _capturar("palmeira-desmontada")
	_ok(await _esperar_limpeza(), "limpeza completa apos palmeira")
	await _capturar("palmeira-limpo")
	for i in range(4):
		await process_frame
	var dc_depois := _draw_calls()
	print("DRAW_CALLS depois palmeira=", dc_depois)

	# ---- Coqueiro (índice 81): cocos quicam ----
	await _ir_para(81)
	inv0 = _inv()
	_ok(bool(rec.call("collect_nearest")), "golpe final no coqueiro")
	n_pecas = int(_lab.call("desmontar_no", nos[81], _nino().position))
	print("PECAS coqueiro=", n_pecas)
	_ok(n_pecas == 19, "coqueiro desmonta em 19 pecas (16 + 3 cocos)")
	inv = _inv()
	_ok(int(inv["madeira"]) == int(inv0["madeira"]) + 2
		and int(inv["folhas"]) == int(inv0["folhas"]) + 2,
		"rendimento coqueiro inalterado (+2 Madeira +2 Folhas)")
	await create_timer(0.35).timeout
	await _capturar("coqueiro-desmontado")
	_ok(await _esperar_limpeza(), "limpeza completa apos coqueiro")

	# ---- Rocha dura/minério (índice 66): lascas + desmonta ----
	_ok(bool(fer.call("equip", "picareta")), "picareta equipada")
	await _ir_para(66)
	for i in range(4):
		await process_frame
	dc_antes = _draw_calls()
	print("DRAW_CALLS antes minerio=", dc_antes)
	await _capturar("minerio-antes")
	inv0 = _inv()
	for golpe in range(2):
		_ok(bool(rec.call("collect_nearest")),
			"golpe nao final no minerio %d/3" % (golpe + 1))
		var n_lascas := int(_lab.call("lascas", nos[66]["pos"],
			"rocha", (nos[66]["pos"] as Vector3) - _nino().position))
		_ok(n_lascas == 6, "lascas do golpe %d (6)" % (golpe + 1))
		_ok(bool(nos[66]["active"]), "minerio continua ativo no golpe %d"
			% (golpe + 1))
		await _esperar_livre()
	await create_timer(0.15).timeout
	await _capturar("minerio-lascas")
	_ok(await _esperar_limpeza(), "lascas limpam sozinhas")
	await _esperar_livre()
	_ok(bool(rec.call("collect_nearest")), "golpe final no minerio 3/3")
	n_pecas = int(_lab.call("desmontar_no", nos[66], _nino().position))
	print("PECAS minerio=", n_pecas)
	_ok(n_pecas == 8, "minerio desmonta em 8 pecas (6 blocos + 2 cristais)")
	_ok(not bool(nos[66]["active"]), "minerio inativo apos coleta")
	for i in range(3):
		await physics_frame
	_ok((nos[66]["shape"] as CollisionShape3D).disabled,
		"colisor do minerio desligado")
	inv = _inv()
	_ok(int(inv["pedra"]) == int(inv0["pedra"]) + 2
		and int(inv["minerio"]) == int(inv0["minerio"]) + 1,
		"rendimento minerio inalterado (+2 Pedra +1 Minerio)")
	await create_timer(0.22).timeout
	await _capturar("minerio-impacto")
	dc_durante = _draw_calls()
	print("DRAW_CALLS durante minerio=", dc_durante)
	await create_timer(0.8).timeout
	await _capturar("minerio-desmontado")
	_ok(await _esperar_limpeza(), "limpeza completa apos minerio")
	await _capturar("minerio-limpo")
	for i in range(4):
		await process_frame
	dc_depois = _draw_calls()
	print("DRAW_CALLS depois minerio=", dc_depois)
	_ok(int(_lab.call("pecas_ativas")) == 0,
		"pool de volta a 0 pecas ativas (sem residuo)")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
