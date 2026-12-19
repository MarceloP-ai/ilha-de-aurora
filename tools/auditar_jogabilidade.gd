extends SceneTree
## Auditoria de jogabilidade (2026-12-19): zona morta/curva do
## joystick, largar ao esconder, aceleracao, buffer/coyote do
## salto, coleta ao segurar Interagir, antecipacao da camara e
## interruptor de vibracao. Toque real com InputEventScreenTouch.
## Uso: HOME isolado + xvfb-run godot --path . --resolution
## 1280x720 --script res://tools/auditar_jogabilidade.gd

const SAIDA := "/home/hatch/workspace/godot/jogabilidade-producao-capturas/"
const JoystickScript := preload("res://ui/joystick.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0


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


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _toque(pos: Vector2, premido: bool, indice: int = 7) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _arrasto(pos: Vector2, indice: int = 7) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = indice
	ev.position = pos
	Input.parse_input_event(ev)


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	# Curva pura, sem depender da cena.
	_ok(JoystickScript.processar_valor(Vector2(0.10, 0)) == Vector2.ZERO,
		"zona morta ignora toque leve")
	var meio: Vector2 = JoystickScript.processar_valor(Vector2(0.56, 0))
	_ok(meio.x > 0.35 and meio.x < 0.50,
		"meio curso da controlo fino")
	_ok(is_equal_approx(
		JoystickScript.processar_valor(Vector2(1, 0)).x, 1.0),
		"borda mantem velocidade maxima")
	_ok(JoystickScript.processar_valor(Vector2(2, 0)).length() <= 1.0,
		"valor nunca passa de 1")

	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(35)
	var nino: CharacterBody3D = main.get_node("Nino")
	var recursos: Node = main.get_node("Recursos")
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	var joystick: Control = canvas.get_node("Joystick")
	var botao: Button = canvas.get_node("BotaoInteragir")
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.position = Vector3(-8.0, Terreno.altura(-8.0, 8.0) + 0.05, 8.0)
	nino.velocity = Vector3.ZERO
	await _fisica(8)

	# Toque real no joystick: arrasto para a direita move, com
	# aceleracao progressiva em vez de velocidade instantanea.
	var centro := joystick.get_global_rect().get_center()
	var raio: float = joystick.get_global_rect().size.x * 0.49
	_toque(centro + Vector2(0, raio), true)
	await _frames(3)
	_ok(bool(joystick.call("is_dragging")), "toque real agarra joystick")
	_ok((joystick.call("get_value") as Vector2).y > 0.85,
		"arrasto na borda da valor alto")
	nino.velocity = Vector3.ZERO
	nino.call("move", Vector2.DOWN, 1.0 / 60.0)
	var vel_inicio := Vector2(nino.velocity.x, nino.velocity.z).length()
	await _fisica(30)
	var vel_depois := Vector2(nino.velocity.x, nino.velocity.z).length()
	_ok(vel_inicio > 0.1 and vel_inicio < 4.95,
		"arranque acelera sem salto instantaneo")
	_ok(vel_depois > 4.5 and vel_depois <= 5.05,
		"velocidade maxima preservada")
	await _frames(3)
	var foco: Vector3 = main.get("_camera_foco")
	_ok(foco.z > nino.position.z + 0.15,
		"camara antecipa direcao do movimento")
	# Esconder a meio do arrasto liberta a manopla.
	joystick.visible = false
	await _frames(3)
	_ok(not bool(joystick.call("is_dragging"))
		and (joystick.call("get_value") as Vector2) == Vector2.ZERO,
		"esconder joystick liberta arrasto")
	_toque(centro + Vector2(0, raio), false)
	joystick.visible = true
	await _fisica(35)
	_ok(Vector2(nino.velocity.x, nino.velocity.z).length() < 0.2,
		"paragem desacelera ate zero")

	# Coyote: pedido logo depois de sair do chao ainda salta.
	nino.position.y += 1.2
	nino.velocity = Vector3.ZERO
	nino.set("_coyote_t", 0.10)
	nino.call("try_jump")
	await _fisica(3)
	_ok(nino.velocity.y > 5.0, "coyote permite salto na beira")
	# Buffer: tocar antes de aterrar executa ao tocar o chao.
	await create_timer(1.0).timeout
	nino.position = Vector3(-8.0, Terreno.altura(-8.0, 12.0) + 0.55, 12.0)
	nino.velocity = Vector3(0, -2.0, 0)
	nino.set("_coyote_t", 0.0)
	nino.call("try_jump")
	var saltou_buffer := false
	for i in 30:
		await physics_frame
		if nino.velocity.y > 5.0:
			saltou_buffer = true
			break
	_ok(saltou_buffer, "buffer executa salto ao aterrar")
	await create_timer(1.0).timeout

	# Segurar Interagir repete a coleta sem toques repetidos.
	var alvo := {}
	for n in recursos.get("_nodes"):
		if not bool(n["active"]) or String(n["type"]) not in ["folhas", "pedrinhas", "tabuas", "arbusto"]:
			continue
		var teste: Vector3 = (n["pos"] as Vector3) + Vector3(1.2, 0, 0)
		var mais_perto := true
		for outro in recursos.get("_nodes"):
			if outro != n and bool(outro["active"]) and Vector2(outro["pos"].x, outro["pos"].z).distance_to(Vector2(teste.x, teste.z)) < 1.2:
				mais_perto = false
				break
		if mais_perto:
			alvo = n
			break
	_ok(not alvo.is_empty(), "recurso para coleta segurada")
	if not alvo.is_empty():
		var pos: Vector3 = alvo["pos"]
		nino.position = Vector3(pos.x + 1.2,
			Terreno.altura(pos.x + 1.2, pos.z) + 0.05, pos.z)
		nino.velocity = Vector3.ZERO
		await _fisica(3)
		nino.position = Vector3(pos.x + 1.2,
			Terreno.altura(pos.x + 1.2, pos.z) + 0.05, pos.z)
		nino.velocity = Vector3.ZERO
		await _frames(8)
		_ok(botao.visible, "botao interagir visivel junto ao recurso")
		var total0: int = recursos.call("get_total_collected")
		var centro_botao := botao.get_global_rect().get_center()
		_toque(centro_botao, true, 8)
		await create_timer(1.25).timeout
		_toque(centro_botao, false, 8)
		await _frames(8)
		_ok(int(recursos.call("get_total_collected")) > total0
			or int(alvo.get("hits", 0)) >= 2,
			"segurar interagir completa coleta repetida")
		_ok(not Input.is_action_pressed("interagir"),
			"largar botao nao deixa acao presa")

	# Vibracao separada do som, persistida nas definicoes.
	var vib0: bool = main.call("is_vibration_on")
	main.call("_toggle_settings")
	await _frames(8)
	var painel: Control = main.get("_settings_panel")
	_ok(painel != null and painel.visible
		and painel.get_global_rect().end.y <= 720.0,
		"painel configuracoes cabe no ecra")
	DirAccess.make_dir_recursive_absolute(SAIDA)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + "01-configuracoes-jogabilidade.png") == OK,
		"captura configuracoes")
	main.call("_on_vibracao_toggle")
	_ok(bool(main.call("is_vibration_on")) != vib0,
		"interruptor vibracao alterna")
	main.call("_on_vibracao_toggle")
	_ok(bool(main.call("is_vibration_on")) == vib0,
		"interruptor vibracao repoe estado")
	main.call("_close_settings")
	await _frames(8)
	await RenderingServer.frame_post_draw
	img = root.get_texture().get_image()
	_ok(img.save_png(SAIDA + "02-jogabilidade.png") == OK,
		"captura jogabilidade")

	print("AUDITORIA JOGABILIDADE: %d verificacoes, %d erros" % [
		_checks, _erros])
	quit(1 if _erros > 0 else 0)
