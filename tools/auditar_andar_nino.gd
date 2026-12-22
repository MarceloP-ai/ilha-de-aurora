extends SceneTree
## Auditoria do andar do Nino (2026-12-22, relato do
## Marcelo "Nino não anda ele flutua"): modo externo do
## vilarejo tem de andar com contato — pé de apoio junto
## ao chão, pé de balanço levantado, amplitude por
## velocidade, paragem para Parado, idle longo, agachar,
## pegar e deitar sem joelho dobrado. VM/Xvfb não é S24.
## Uso: xvfb-run godot --path . --resolution 960x720 \
##   --script res://tools/auditar_andar_nino.gd -- --depois

var _nino: Node3D
var _cam: Camera3D
var _sufixo := "antes"
var _checks := 0
var _erros := 0


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _pe_min_y(perna: Node3D) -> float:
	var minimo := 999.0
	var pilha: Array = [perna]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MeshInstance3D and no.is_visible_in_tree():
			var mi := no as MeshInstance3D
			if mi.mesh == null:
				continue
			var caixa := mi.get_aabb()
			for ix in [0.0, 1.0]:
				for iy in [0.0, 1.0]:
					for iz in [0.0, 1.0]:
						var canto := caixa.position + Vector3(
							caixa.size.x * ix, caixa.size.y * iy,
							caixa.size.z * iz)
						minimo = minf(minimo,
							(mi.global_transform * canto).y)
	return minimo


func _captura(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://capturas/" + nome)
	print("CAPTURA ", nome)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if "--depois" in args:
		_sufixo = "depois"
	_run()


func _run() -> void:
	var cena := Node3D.new()
	root.add_child(cena)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -35, 0)
	luz.shadow_enabled = true
	cena.add_child(luz)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.7
	amb.environment = env
	cena.add_child(amb)
	# Chão xadrez de 1 m para ler deslocamento/passada.
	for ix in range(-14, 15):
		for iz in range(-4, 5):
			var q := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1, 0.1, 1)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.55, 0.62, 0.5) \
				if (ix + iz) % 2 == 0 else Color(0.42, 0.5, 0.4)
			bm.material = mat
			q.mesh = bm
			q.position = Vector3(ix, -0.05, iz)
			cena.add_child(q)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 4.2
	cena.add_child(_cam)
	var packed := load("res://scenes/nino.tscn") as PackedScene
	_nino = packed.instantiate() as Node3D
	_nino.scale = Vector3.ONE * 1.3
	_nino.position = Vector3(-6, 0, 0)
	_nino.rotation.y = PI / 2.0  # frente +X
	cena.add_child(_nino)
	await process_frame
	_nino.call("comecar_de_pe_externo")
	for i in 30:
		await process_frame
	print("SONDA parado externo: is_on_floor=",
		_nino.call("is_on_floor"),
		" estado_arvore=", _nino.call("get_estado_arvore"),
		" arvore_ativa=", _nino.call("is_arvore_ativa"),
		" pernaE=", snappedf(_nino.call(
			"get_rotacao_perna_esquerda"), 0.001),
		" corpo_y=", snappedf((_nino.get_node("CorpoGrupo")
			as Node3D).position.y, 0.001))
	_ok(String(_nino.call("get_estado_arvore")) == "Parado",
		"parado externo entra em Parado (nao Pular)")
	_ok(absf(_nino.call("get_rotacao_perna_esquerda")) < 0.05,
		"parado externo pernas esticadas no chao")
	for velocidade in [2.1, 3.5, 5.4]:
		_nino.position = Vector3(-6, 0, 0)
		var t := 0.0
		var min_pe := 999.0
		var max_pe_baixo := -999.0
		var max_ambos := -999.0
		var amostras := 0
		var estados := {}
		var perna_min := 999.0
		var perna_max := -999.0
		var quadril_min := 999.0
		var quadril_max := -999.0
		var relogio := Time.get_ticks_msec()
		while t < 3.0:
			await process_frame
			var agora := Time.get_ticks_msec()
			var delta := clampf(
				(agora - relogio) / 1000.0, 0.001, 0.1)
			relogio = agora
			_nino.position.x += velocidade * delta
			_nino.set("move_direction", Vector3(1, 0, 0)
				* clampf(velocidade / 5.4, 0.0, 1.0))
			await process_frame
			t += delta
			if t < 0.6:
				continue
			amostras += 1
			var pe_e := _pe_min_y(_nino.get_node("PernaEsquerda"))
			var pe_d := _pe_min_y(_nino.get_node("PernaDireita"))
			min_pe = minf(min_pe, minf(pe_e, pe_d))
			max_pe_baixo = maxf(max_pe_baixo, minf(pe_e, pe_d))
			max_ambos = maxf(max_ambos, maxf(pe_e, pe_d))
			var re: float = _nino.call(
				"get_rotacao_perna_esquerda")
			perna_min = minf(perna_min, re)
			perna_max = maxf(perna_max, re)
			var qy := (_nino.get_node("CorpoGrupo")
				as Node3D).position.y
			quadril_min = minf(quadril_min, qy)
			quadril_max = maxf(quadril_max, qy)
			var est := String(_nino.call("get_estado_arvore"))
			estados[est] = int(estados.get(est, 0)) + 1
		print("SONDA v=", velocidade, " estados=", estados,
			" pernaE[", snappedf(perna_min, 0.001), ",",
			snappedf(perna_max, 0.001), "]",
			" pe_mais_baixo min=", snappedf(min_pe, 0.001),
			" max=", snappedf(max_pe_baixo, 0.001),
			" pe_mais_alto_max=", snappedf(max_ambos, 0.001),
			" quadril_local[", snappedf(quadril_min, 0.001),
			",", snappedf(quadril_max, 0.001), "]",
			" amostras=", amostras)
		_ok(perna_max - perna_min > 0.75,
			"amplitude da passada v=" + str(velocidade))
		_ok(min_pe > -0.03,
			"sem penetracao v=" + str(velocidade))
		_ok(max_pe_baixo < 0.035,
			"pe de apoio plantado v=" + str(velocidade))
		_ok(max_ambos > 0.05,
			"pe de balanco levanta v=" + str(velocidade))
	# Sequência lateral por fase controlada do ciclo
	# (capturar por tempo aliasa com o FPS da VM).
	_nino.position = Vector3(0, 0, 0)
	_nino.rotation.y = PI / 2.0
	for k in 8:
		for i in 3:
			_nino.set("_walk_phase", k * TAU / 8.0)
			_nino.set("_gait_amount", 1.0)
			_nino.set("_velocidade_andar", 3.5)
			_nino.position.x += 0.001
			_nino.set("move_direction",
				Vector3(1, 0, 0) * (3.5 / 5.4))
			await process_frame
		_nino.set_process(false)
		var alvo := _nino.position + Vector3(0, 1.25, 0)
		_cam.size = 4.2
		_cam.position = alvo + Vector3(0, 0.4, 14)
		_cam.look_at(alvo, Vector3.UP)
		await _captura("168-andar-lado-%s-%d.png" % [_sufixo, k])
		_nino.set_process(true)
	# Frente e 3/4 em pose de passada.
	_nino.rotation.y = 0.0
	_nino.position = Vector3(0, 0, 0)
	for i in 3:
		_nino.set("_walk_phase", 0.9)
		_nino.set("_gait_amount", 1.0)
		_nino.set("_velocidade_andar", 3.5)
		_nino.position.z += 0.001
		_nino.set("move_direction",
			Vector3(0, 0, 1) * (3.5 / 5.4))
		await process_frame
	_nino.set_process(false)
	var alvo2 := _nino.position + Vector3(0, 1.25, 0)
	_cam.position = alvo2 + Vector3(0, 0.6, 14)
	_cam.look_at(alvo2, Vector3.UP)
	await _captura("169-andar-frente-%s.png" % _sufixo)
	_cam.position = alvo2 + Vector3(9, 6, 9)
	_cam.look_at(alvo2, Vector3.UP)
	await _captura("170-andar-tres-quartos-%s.png" % _sufixo)
	_cam.size = 15.2
	_cam.position = alvo2 + Vector3(17, 16, 17)
	_cam.look_at(alvo2, Vector3.UP)
	await _captura("171-andar-distancia-jogo-%s.png" % _sufixo)
	# Paragem: pernas voltam a zero e a arvore assume Parado.
	_nino.set_process(true)
	_nino.rotation.y = PI / 2.0
	for i in 90:
		_nino.set("move_direction", Vector3.ZERO)
		await process_frame
	_ok(absf(_nino.call("get_rotacao_perna_esquerda")) < 0.08,
		"paragem pernas a zero")
	_ok(String(_nino.call("get_estado_arvore")) == "Parado",
		"paragem volta a Parado")
	# Idle longo no vilarejo: senta e levanta ao mexer.
	_nino.set("_idle_time", 23.0)
	for i in 60:
		await process_frame
	_ok(float(_nino.call("get_sentado_amount")) > 0.4,
		"idle longo senta no modo externo")
	_nino.set("idle_bloqueado_externo", true)
	_nino.set("_idle_time", 0.0)
	for i in 30:
		_nino.position.x += 0.05
		_nino.set("move_direction", Vector3(1, 0, 0))
		await process_frame
	_ok(float(_nino.call("get_sentado_amount")) < 0.2,
		"mexer desfaz o sentado")
	_nino.set("idle_bloqueado_externo", false)
	# Agachar e pegar continuam a responder.
	_nino.set("move_direction", Vector3.ZERO)
	_nino.call("set_crouch", true)
	for i in 40:
		await process_frame
	_ok(_nino.call("get_rotacao_perna_esquerda") < -0.6,
		"agachar dobra as pernas")
	_nino.call("set_crouch", false)
	_nino.call("play_pickup")
	for i in 3:
		_nino.set("_pickup_t", 0.3)
		await process_frame
	_ok(_nino.call("get_rotacao_braco_esquerdo") < -0.3,
		"pegar estende o braco")
	print("ANDAR NINO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
