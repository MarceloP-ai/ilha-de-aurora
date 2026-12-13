extends SceneTree
## Auditoria focada do monolito em produção (terraço sul):
## rota à volta, escadas bloqueiam, capturas, feixe.
## Uso: godot --path . --resolution 1280x720
##   --rendering-driver opengl3 -s <este> -- <prefixo>

var _main: Node3D
var _lab: Node3D
var _erros := 0
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _nino() -> CharacterBody3D:
	return _main.get_node("Nino") as CharacterBody3D


func _capturar(sufixo: String) -> void:
	for i in range(3):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	_ok(root.get_texture().get_image().save_png(caminho) == OK,
		"captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _soltar() -> void:
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)


func _andar_para(alvo: Vector3, limite_s: float = 8.0) -> bool:
	var tempo := 0.0
	while tempo < limite_s:
		var delta := alvo - _nino().position
		delta.y = 0.0
		if delta.length() < 0.45:
			_soltar()
			return true
		_soltar()
		if delta.x > 0.25:
			Input.action_press("move_right")
		elif delta.x < -0.25:
			Input.action_press("move_left")
		if delta.z > 0.25:
			Input.action_press("move_down")
		elif delta.z < -0.25:
			Input.action_press("move_up")
		await physics_frame
		tempo += 1.0 / 60.0
	_soltar()
	print("POS apos andar para ", alvo, " = ", _nino().position)
	return false


func _teleportar(pos: Vector3) -> void:
	_nino().position = pos
	_nino().velocity = Vector3.ZERO
	for i in range(6):
		await physics_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 16
	for i in range(25):
		await process_frame
	_lab = _main.get_node("LivroTemplo")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	var estado: Dictionary = _lab.call("estado")
	_ok(estado["monolito"]["pos"] == Vector3(47.5, 1.0, 10.5),
		"monolito no terraco sul (47,5; 10,5)")
	var malhas := 0
	for filho in _lab.get_node("Monolito").get_children():
		if filho is MeshInstance3D:
			malhas += 1
	print("MONOLITO malhas fundidas=", malhas)
	_ok(malhas <= 12, "monolito fundido (%d draw calls)" % malhas)
	# 512 combinações com o monolito registado nos sólidos.
	var combos := 0
	var cruzamentos := 0
	for a in range(8):
		for b in range(8):
			for c in range(8):
				_lab.call("definir_passos", [a, b, c])
				combos += 1
				cruzamentos += (_lab.call("feixe_intersecoes") as Array).size()
	print("FEIXE combos=", combos, " cruzamentos=", cruzamentos)
	_ok(combos == 512 and cruzamentos == 0,
		"feixe 512 combinacoes sem cruzar monolito/geometria")
	_lab.call("definir_passos", [1, 2, 3])
	await create_timer(0.5).timeout
	# Rota: praça -> vão sul -> escadas bloqueiam -> contornar.
	await _teleportar(Vector3(47.5, 1.0, 5.6))
	_ok(await _andar_para(Vector3(47.5, 1.0, 6.0)),
		"rota praca -> vao da muralha sul")
	await _andar_para(Vector3(47.5, 1.0, 10.5), 4.0)
	_ok(_nino().position.z < 6.6 and _nino().position.y < 1.3,
		"escadas bloqueiam, nao subiveis (z=%.2f y=%.2f)"
		% [_nino().position.z, _nino().position.y])
	# Terraço acessível contornando a muralha sul pelo este
	# (vão central é vista para a escada norte, que bloqueia).
	_ok(await _andar_para(Vector3(50.5, 1.0, 3.4)),
		"rota praca -> norte do espelho Lua")
	_ok(await _andar_para(Vector3(54.3, 1.0, 3.4)),
		"rota praca -> contornar muralha sul pelo este")
	_ok(await _andar_para(Vector3(54.3, 1.0, 10.5)),
		"rota corredor este do terraco")
	_ok(await _andar_para(Vector3(52.6, 1.0, 14.6)),
		"rota contornar monolito pelo este")
	_ok(await _andar_para(Vector3(52.6, 1.0, 14.6)),
		"corredor este do terraco sul andavel")
	_ok(await _andar_para(Vector3(47.5, 1.0, 15.1)),
		"faixa sul entre escadas e guarda andavel")
	await _andar_para(Vector3(47.5, 1.0, 10.5), 4.0)
	_ok(_nino().position.z > 14.4,
		"escadas sul tambem bloqueiam (z=%.2f)" % _nino().position.z)
	await _teleportar(Vector3(47.5, 1.0, 15.1))
	await _capturar("monolito-frente")
	await _teleportar(Vector3(41.8, 1.0, 15.0))
	await _capturar("monolito-iso")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 23.0)
	for i in range(10):
		await process_frame
	await _teleportar(Vector3(47.5, 1.0, 15.1))
	await _capturar("monolito-noite")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	for i in range(10):
		await process_frame
	print("DRAW_CALLS monolito=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var cam := _main.get_node("Camera3D") as Camera3D
	var tamanho_antes := cam.size
	cam.size = 38.0
	await _teleportar(Vector3(47.0, 1.0, 0.0))
	await _capturar("geral-topo")
	cam.size = tamanho_antes
	print("DRAW_CALLS geral=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("RESULTADO erros=", _erros)
	quit(1 if _erros > 0 else 0)
