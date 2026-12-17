extends SceneTree
## Auditoria física da subida às ruínas (2026-12-16):
## o Marcelo tentou subir até às ruínas no S24 e o Nino
## não subia. A auditoria de migração só media alturas
## ao longo da linha central da rota; esta sonda anda a
## rota inteira com a cápsula real e o input normal
## (spawn -> destroços -> vale -> ponte -> obelisco ->
## vale -> subida -> praça), sem salto, e continua para
## os pontos de interação dos 3 espelhos e para dentro
## do templo. O portão/barreira são abertos por save
## depois de chegar à praça só para auditar o acesso
## físico; abrir o portão com o bloco e resolver o
## puzzle têm auditorias próprias.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_subida_ruinas.gd -- --capturas

const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0
var _nino: CharacterBody3D
var _camera: Camera3D
var _capturas := false
var _pior_angulo := 0.0
var _pior_angulo_pos := Vector3.ZERO
var _pior_passo := 0.0
var _saltos := 0
var _y_anterior := 0.0
var _vel_y_max := 0.0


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


func _soltar_input() -> void:
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)


func _dirigir(dir: Vector3) -> void:
	_soltar_input()
	if dir.x < -0.02:
		Input.action_press("move_left", -dir.x)
	if dir.x > 0.02:
		Input.action_press("move_right", dir.x)
	if dir.z < -0.02:
		Input.action_press("move_up", -dir.z)
	if dir.z > 0.02:
		Input.action_press("move_down", dir.z)


func _captura(nome: String) -> void:
	if not _capturas:
		return
	_soltar_input()
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pasta := OS.get_environment("HOME") \
		+ "/workspace/godot/subida-ruinas"
	DirAccess.make_dir_recursive_absolute(pasta)
	var caminho := pasta + "/" + nome
	_ok(img.save_png(caminho) == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size(),
		" nino=", _nino.global_position)


func _colisoes() -> String:
	var partes: Array[String] = []
	for i in _nino.get_slide_collision_count():
		var c := _nino.get_slide_collision(i)
		var colisor: Object = c.get_collider()
		var nome := "?"
		if colisor is Node:
			nome = String((colisor as Node).name)
		partes.append("%s normal=%s angulo=%.1f" % [
			nome, c.get_normal(),
			rad_to_deg(c.get_angle())])
	return "; ".join(partes)


func _andar_ate(alvo_xz: Vector2, rotulo: String,
		tolerancia := 0.55) -> bool:
	var inicio := _nino.global_position
	var dist_inicial := Vector2(inicio.x, inicio.z).distance_to(alvo_xz)
	# 5 m/s a 60 Hz = 12 quadros/m; margem larga para
	# curvas, deslize em encosta e arranque.
	var limite := int(dist_inicial * 36.0) + 240
	var melhor := dist_inicial
	var sem_progresso := 0
	var quadros := 0
	var y_min := inicio.y
	var y_max := inicio.y
	while quadros < limite:
		var delta := Vector3(alvo_xz.x - _nino.global_position.x,
			0.0, alvo_xz.y - _nino.global_position.z)
		var dist := delta.length()
		if dist <= tolerancia:
			break
		_dirigir(delta.normalized())
		await physics_frame
		quadros += 1
		y_min = minf(y_min, _nino.global_position.y)
		y_max = maxf(y_max, _nino.global_position.y)
		_vel_y_max = maxf(_vel_y_max, _nino.velocity.y)
		if _nino.is_on_floor():
			var angulo := rad_to_deg(acos(clampf(
				_nino.get_floor_normal().dot(Vector3.UP),
				-1.0, 1.0)))
			if angulo > _pior_angulo:
				_pior_angulo = angulo
				_pior_angulo_pos = _nino.global_position
		if dist < melhor - 0.04:
			melhor = dist
			sem_progresso = 0
		else:
			sem_progresso += 1
			if sem_progresso >= 180:
				break
	_soltar_input()
	var fim := _nino.global_position
	var dist_final := Vector2(fim.x, fim.z).distance_to(alvo_xz)
	var chegou := dist_final <= tolerancia
	print("TRECHO ", rotulo, " alvo=", alvo_xz,
		" inicio=", inicio, " fim=", fim,
		" dist=", dist_inicial, "->", dist_final,
		" quadros=", quadros, " y=", y_min, "..", y_max,
		" chao=", _nino.is_on_floor(),
		" parede=", _nino.is_on_wall(),
		" normal_chao=", _nino.get_floor_normal(),
		" velocidade=", _nino.velocity)
	if not chegou:
		print("  ENCRAVADO colisoes: ", _colisoes())
	_ok(chegou, "andar sem salto: " + rotulo)
	return chegou


func _amostrar_rota() -> void:
	# Perfil analítico da linha central: altura do
	# terreno a cada ~0,1 m, pior degrau e pior inclinação
	# local. Sobre a ponte o chão físico é o tabuleiro
	# (topo ~1,18 m), não o leito do canal.
	var pior := 0.0
	var pior_onde := Vector2.ZERO
	var pior_ang := 0.0
	var pior_ang_onde := Vector2.ZERO
	for i in Terreno.ROTA.size() - 1:
		var a: Array = Terreno.ROTA[i]
		var b: Array = Terreno.ROTA[i + 1]
		var pa := Vector2(a[0], a[1])
		var pb := Vector2(b[0], b[1])
		var passos := maxi(1, int(ceil(pa.distance_to(pb) / 0.1)))
		var anterior := _altura_rota(pa)
		for k in range(1, passos + 1):
			var p := pa.lerp(pb, float(k) / float(passos))
			var h := _altura_rota(p)
			var passo := h - anterior
			if absf(passo) > absf(pior):
				pior = passo
				pior_onde = p
			var ang := rad_to_deg(atan2(absf(passo),
				pa.distance_to(pb) / float(passos)))
			if ang > pior_ang:
				pior_ang = ang
				pior_ang_onde = p
			anterior = h
	_pior_passo = pior
	print("PERFIL_ROTA pior_passo_0.1m=", pior, " em ", pior_onde,
		" pior_inclinacao_local=", pior_ang, " graus em ",
		pior_ang_onde)
	for i in Terreno.ROTA.size():
		var p: Array = Terreno.ROTA[i]
		print("  ROTA[", i, "] x=", p[0], " z=", p[1],
			" alvo=", Terreno.ROTA_ALTURAS.get(i, -999.0),
			" terreno=", Terreno.altura(p[0], p[1]))


func _altura_rota(p: Vector2) -> float:
	# Pegada real do tabuleiro da ponte (colisor em
	# terreno_hibrido.gd): x 2,31..7,71, z 0,1..7,9,
	# topo 1,12 m. Fora dela vale o terreno.
	if p.x >= 2.31 and p.x <= 7.71 \
			and p.y >= 0.1 and p.y <= 7.9:
		return 1.12
	return Terreno.altura(p.x, p.y)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(15)
	_nino = cena.get_node("Nino")
	_camera = cena.get_node("Camera3D")
	var livro: Node3D = cena.get_node("LivroTemplo")
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	var forma: CollisionShape3D = _nino.get_node("CollisionShape3D")
	var capsula := forma.shape as CapsuleShape3D
	print("NINO capsula_raio=", capsula.radius,
		" altura=", capsula.height, " centro=", forma.position,
		" floor_max_angle=", rad_to_deg(_nino.floor_max_angle),
		" floor_snap=", _nino.floor_snap_length,
		" safe_margin=", _nino.safe_margin,
		" velocidade=", _nino.get("SPEED"),
		" salto=", _nino.get("JUMP_VELOCITY"))
	_amostrar_rota()
	# Arrancar ao lado do bote (fim da intro do cruzeiro:
	# o spawn e dentro do bote salva-vidas), assentar no chão.
	_nino.set("_intro_lying", false)
	_nino.global_position = Vector3(-0.7,
		Terreno.altura_terreno(-0.7, 17.6) + 0.25, 17.6)
	_nino.velocity = Vector3.ZERO
	await _fisica(20)
	_y_anterior = _nino.global_position.y
	print("SPAWN pos=", _nino.global_position,
		" chao=", _nino.is_on_floor())
	var rota_ok := true
	for i in range(1, Terreno.ROTA.size()):
		var p: Array = Terreno.ROTA[i]
		var alvo := Vector2(p[0], p[1])
		if i == 11:
			# O ponto da rota (11,2; -4,0) cai dentro do
			# colisor cheio da escada oeste do monolito
			# (x 10,78..11,83, topo 5,08 m): o alvo físico
			# é a margem oeste do platô, junto à escada.
			alvo = Vector2(10.3, -4.0)
		var ok := await _andar_ate(alvo,
			"rota[%d] (%.1f, %.1f)" % [i, alvo.x, alvo.y])
		if i == 6:
			await _captura("ponte.png")
		if i == 11:
			await _captura("obelisco.png")
		if i == 19:
			await _captura("subida.png")
		if not ok:
			rota_ok = false
			await _captura("encravado.png")
			break
	_ok(rota_ok, "rota fisica completa spawn->praca sem salto")
	if rota_ok:
		await _captura("praca.png")
		# Abrir portão/barreira por save só para auditar o
		# acesso físico aos espelhos do norte e ao templo.
		livro.call("apply_save_data", {
			"light_unlocked": true,
			"light_puzzle_solved": true,
			"light_mirrors": [1, 2, 3],
			"light_gate_open": true,
			"light_block_x": 47.5,
			"light_block_z": 2.5,
		})
		await _fisica(10)
		var pontos := [
			[Vector2(-7.5, -0.9), "espelho Lua (sul)"],
			[Vector2(-13.0, -6.5), "regresso a praca"],
			[Vector2(-13.0, -8.5), "portao das ruinas"],
			[Vector2(-9.1, -10.5), "espelho Estrela (oeste)"],
			[Vector2(-13.4, -10.5), "espelho Sol (este)"],
			[Vector2(-15.0, -11.8), "escada do templo"],
			[Vector2(-15.0, -14.0), "porta do templo"],
			[Vector2(-15.0, -16.2), "interior do templo"],
		]
		var acesso_ok := true
		for ponto in pontos:
			var ok2 := await _andar_ate(ponto[0], ponto[1], 0.6)
			if not ok2:
				acesso_ok = false
				await _captura("encravado-ruinas.png")
				break
		_ok(acesso_ok,
			"espelhos, escada e interior do templo a andar")
		if acesso_ok:
			await _captura("templo-interior.png")
	if rota_ok:
		# Robustez da rampa: repetir a subida passando
		# pelo ponto medio de cada perna desfasado
		# +-0,4 m na perpendicular, como um jogador a
		# corrigir com o joystick dentro do caminho de
		# terra, sem ir pelo eixo exato.
		for desfasamento in [0.4, -0.4]:
			_nino.global_position = Vector3(1.8,
				Terreno.altura(1.8, 4.0) + 0.35, 4.0)
			_nino.velocity = Vector3.ZERO
			await _fisica(20)
			var robusto := true
			for i in range(16, Terreno.ROTA.size() - 1):
				var a: Array = Terreno.ROTA[i - 1]
				var b: Array = Terreno.ROTA[i]
				var pa := Vector2(a[0], a[1])
				var pb := Vector2(b[0], b[1])
				var dir := (pb - pa).normalized()
				var perp := Vector2(-dir.y, dir.x)
				var meio: Vector2 = pa.lerp(pb, 0.5) \
					+ perp * desfasamento
				if not await _andar_ate(meio,
						"rampa desfasada %+.1f meio rota[%d]"
						% [desfasamento, i], 0.65):
					robusto = false
					break
				if not await _andar_ate(pb,
						"rampa desfasada %+.1f rota[%d]"
						% [desfasamento, i], 0.65):
					robusto = false
					break
			_ok(robusto,
				"rampa subivel com desfasamento %+.1f m"
				% desfasamento)
	print("RESUMO pior_angulo_chao=", _pior_angulo,
		" em=", _pior_angulo_pos,
		" pior_passo_perfil=", _pior_passo,
		" velocidade_y_max=", _vel_y_max,
		" pos_final=", _nino.global_position)
	_ok(_vel_y_max < 1.0, "nenhum salto usado na rota")
	print("AUDITORIA SUBIDA RUINAS checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)
