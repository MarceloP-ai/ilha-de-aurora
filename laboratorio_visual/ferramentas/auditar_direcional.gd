extends SceneTree
## Auditoria do TESTE do direcional com arte enviada pelo Marcelo
## (2026-12-12): base/manopla PNG em ui/joystick.gd, comportamento
## de entrada igual (raio, valor, soltar), Nino anda nas 4 direções
## + diagonal, sem sobreposição com painel de prioridades nem arco,
## capturas repouso/arrastado/diagonal/noite e draw calls.
## Centro da base transparente (2026-12-12): alfa 0 no centro,
## anel e disco à volta opacos.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_direcional.gd
##     -- <repouso> <cima> <diagonal> <noite>

var _erros := 0
var _capturas: Dictionary = {}


func _verificar(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		push_error("FALHOU: " + nome)
		print("ERRO ", nome)


func _esperar_quadros(n: int) -> void:
	for i in range(n):
		await process_frame


func _capturar(nome: String) -> void:
	await _esperar_quadros(4)
	var img := root.get_texture().get_image()
	var err := img.save_png(String(_capturas[nome]))
	_verificar(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _capturas[nome])


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_direcional.gd -- <repouso> <cima> <diagonal> <noite>")
		quit(1)
		return
	var nomes := ["repouso", "cima", "diagonal", "noite"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(20)
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var ciclo: Node = main.get_node("CicloDiaNoite")
	ciclo.call("set_time_of_day", 10.0)
	await _esperar_quadros(10)

	var joy := canvas.get_node("Joystick") as Control
	_verificar(joy != null and joy.visible, "joystick visivel")
	_verificar(joy.get("_base_art") != null, "arte da base carregada")
	_verificar(joy.get("_knob_art") != null, "arte da manopla carregada")
	var base_img := Image.load_from_file(
		ProjectSettings.globalize_path("res://ui/joystick_direcional.png"))
	_verificar(base_img != null and base_img.get_pixel(256, 256).a < 0.02,
		"centro da base transparente")
	_verificar(base_img != null and base_img.get_pixel(256, 24).a > 0.9,
		"anel da base opaco")
	_verificar(base_img != null and base_img.get_pixel(256, 116).a > 0.9,
		"disco a volta do furo opaco")
	print("JOYSTICK rect=", joy.get_global_rect())
	_verificar(joy.get_global_rect().size == Vector2(240, 240), "joystick 240x240")

	# Sem sobreposição: painel de prioridades (termina y=440) e arco.
	var painel := canvas.get_node_or_null("PainelPrioridade") as Control
	if painel != null:
		_verificar(not painel.get_global_rect().intersects(joy.get_global_rect()),
			"sem sobreposicao prioridade/joystick")
	for nome_botao in ["BotaoColetar", "BotaoPular", "BotaoAgachar"]:
		var b := canvas.get_node_or_null(nome_botao) as Control
		if b != null:
			_verificar(not b.get_global_rect().intersects(joy.get_global_rect()),
				"sem sobreposicao " + nome_botao + "/joystick")

	var draw_repouso := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS repouso dia=", draw_repouso)
	await _capturar("repouso")

	# ---- entrada: valor, clamp ao raio, soltar ----
	var centro: Vector2 = joy.global_position + joy.size * 0.5
	var nino_cap := main.get_node("Nino") as CharacterBody3D
	nino_cap.global_position = Vector3(0, 1.05, 16)
	nino_cap.velocity = Vector3.ZERO
	await _esperar_quadros(15)
	joy.call("_update_knob", centro + Vector2(0, -110))
	_verificar((joy.call("get_value") as Vector2).is_equal_approx(Vector2(0, -1)),
		"valor cima = (0,-1): " + str(joy.call("get_value")))
	await _capturar("cima")
	nino_cap.global_position = Vector3(0, 1.05, 0)
	nino_cap.velocity = Vector3.ZERO
	await _esperar_quadros(15)
	joy.call("_update_knob", centro + Vector2(500, 500))
	var vdiag: Vector2 = joy.call("get_value")
	_verificar(absf(vdiag.length() - 1.0) < 0.001, "diagonal clamp raio |v|=1: " + str(vdiag))
	await _capturar("diagonal")
	joy.call("_release")
	_verificar((joy.call("get_value") as Vector2) == Vector2.ZERO, "soltar volta a zero")

	# ---- Nino anda nas 4 direções + diagonal e para ao soltar ----
	var nino := main.get_node("Nino") as CharacterBody3D
	var dirs := {
		"cima": Vector2(0, -110), "baixo": Vector2(0, 110),
		"esquerda": Vector2(-110, 0), "direita": Vector2(110, 0),
		"diagonal": Vector2(78, -78),
	}
	for nome_dir in dirs:
		nino.global_position = Vector3(0, 1.05, 14)
		nino.velocity = Vector3.ZERO
		await _esperar_quadros(5)
		var antes := nino.global_position
		joy.call("_update_knob", centro + dirs[nome_dir])
		await _esperar_quadros(30)
		var dist := (nino.global_position - antes).length()
		print("MOVIMENTO ", nome_dir, " dist=", dist, " pos=", nino.global_position)
		_verificar(dist > 0.5, "Nino anda " + nome_dir)
		joy.call("_release")
		await _esperar_quadros(10)
		var parado := nino.global_position
		await _esperar_quadros(20)
		_verificar((nino.global_position - parado).length() < 0.05,
			"Nino para ao soltar (" + nome_dir + ")")

	# ---- noite ----
	nino.global_position = Vector3(0, 1.05, 14)
	ciclo.call("set_time_of_day", 0.0)
	await _esperar_quadros(10)
	joy.call("_update_knob", centro + Vector2(-60, -60))
	await _capturar("noite")
	joy.call("_release")

	print("auditar_direcional: erros=", _erros, " draw_calls_repouso=", draw_repouso)
	quit(1 if _erros > 0 else 0)
