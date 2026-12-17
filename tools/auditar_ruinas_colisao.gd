extends SceneTree
## Auditoria das colisões das ruínas (2026-12-16): o
## Marcelo caiu pelo chão ao girar o espelho Lua e
## havia partes sem colisão. Causa: o platô (16x20 m)
## era menor que o conjunto das ruínas (~17,8x23,2 m)
## e o corredor da rota + bordas escavavam o terreno
## por baixo da praça (junto à Lua: ~2,6 m sob o piso
## visual a 7,14 m). Correções: platô ampliado e
## aplanado por último, laje de piso físico contínuo
## sob toda a área, colisores nos arbustos e cristais
## do templo. Esta sonda prova: terreno plano sob o
## conjunto inteiro, chão físico em grade, cápsula do
## Nino largada em grade sem cair, espelhos girados
## dos 4 lados, interior do templo, bordas, rota de
## entrada e feixe sem cruzamentos (512 combinações).
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_ruinas_colisao.gd -- --capturas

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


func _captura(nome: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := OS.get_environment("HOME") \
		+ "/workspace/godot/ruinas-colisao/" + nome
	DirAccess.make_dir_recursive_absolute(
		OS.get_environment("HOME") + "/workspace/godot/ruinas-colisao")
	_ok(img.save_png(caminho) == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(15)
	var nino: CharacterBody3D = cena.get_node("Nino")
	var livro: Node3D = cena.get_node("LivroTemplo")
	var camera: Camera3D = cena.get_node("Camera3D")
	nino.set("_intro_lying", false)
	nino.set("_lie_amount", 0.0)
	# 1) Terreno plano sob o conjunto inteiro das ruínas.
	var plato := Terreno.PLATO_RUINAS
	var fora_plato := 0
	var nao_plano := 0
	var entalhe_rampa := 0
	var x := -22.5
	while x <= -4.8:
		var z := -22.7
		while z <= 0.3:
			if not plato.has_point(Vector2(x, z)):
				fora_plato += 1
			if absf(Terreno.altura(x, z)
					- Terreno.PLATO_RUINAS_Y) > 0.01:
				# Entalhe da rampa de subida na borda
				# leste do platô (2026-12-16): o terreno
				# desce pela rampa, mas a laje PisoRuinas
				# mantém o chão físico contínuo (grade e
				# cápsula abaixo provam-no). Fora do
				# corredor da rampa tem de estar plano.
				if float(Terreno._dist_rampa_ruinas(x, z)[0]) < 3.2:
					entalhe_rampa += 1
				else:
					nao_plano += 1
			z += 0.5
		x += 0.5
	print("TERRENO fora_plato=", fora_plato, " nao_plano=", nao_plano,
		" entalhe_rampa=", entalhe_rampa)
	_ok(fora_plato == 0,
		"conjunto das ruinas todo sobre o plato")
	_ok(nao_plano == 0,
		"terreno plano a 7,14 m sob o conjunto (fora do entalhe da rampa)")
	# 2) Chão físico em grade (raycast curto sobre o piso).
	var espaco = cena.get_world_3d().direct_space_state
	var sem_chao := 0
	var total := 0
	x = -21.75
	while x <= -4.95:
		var z := -22.75
		while z <= 0.45:
			total += 1
			var q := PhysicsRayQueryParameters3D.create(
				Vector3(x, 7.45, z), Vector3(x, 6.7, z))
			var hit: Dictionary = espaco.intersect_ray(q)
			if hit.is_empty() \
					or float(hit.position.y) < 7.0:
				sem_chao += 1
				if sem_chao <= 10:
					print("  sem chao ", x, " ", z, " ", hit)
			z += 0.5
		x += 0.5
	print("GRADE chao total=", total, " sem_chao=", sem_chao)
	_ok(sem_chao == 0, "chao fisico continuo em toda a area")
	# 3) Cápsula do Nino largada em grade: nunca cai
	# abaixo do platô (dentro de muros/props é empurrado
	# ou pousa em cima, nunca atravessa o piso).
	var quedas := 0
	var pior_y := 99.0
	var pontos := 0
	x = -21.5
	while x <= -5.0:
		var z := -22.5
		while z <= 0.0:
			pontos += 1
			nino.global_position = Vector3(x, 7.55, z)
			nino.velocity = Vector3.ZERO
			nino.set("move_direction", Vector3.ZERO)
			await _fisica(10)
			pior_y = minf(pior_y, nino.global_position.y)
			if nino.global_position.y < 6.9:
				quedas += 1
				print("  queda em ", x, " ", z, " y=",
					nino.global_position.y)
			z += 1.5
		x += 1.5
	print("CAPSULA pontos=", pontos, " quedas=", quedas,
		" pior_y=", pior_y)
	_ok(quedas == 0, "Nino nao cai em nenhum ponto das ruinas")
	# 4) Espelhos: girar dos 4 lados sem cair.
	var espelhos := [Vector3(-7.5, 7.14, -2.5),
		Vector3(-7.5, 7.14, -10.5), Vector3(-15.0, 7.14, -10.5)]
	var esp_ok := true
	for i in espelhos.size():
		for lado in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0),
				Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
			nino.global_position = espelhos[i] + lado \
				+ Vector3(0, 0.4, 0)
			nino.velocity = Vector3.ZERO
			await _fisica(16)
			livro.call("girar_espelho", i)
			await _fisica(10)
			if nino.global_position.y < 7.0:
				esp_ok = false
				print("  espelho ", i, " lado ", lado,
					" y=", nino.global_position.y)
	_ok(esp_ok, "girar os 3 espelhos dos 4 lados sem cair")
	# 5) Interior do templo + porta + altar/baú.
	var interior_ok := true
	for p in [Vector3(-15.0, 7.6, -14.0), Vector3(-17.5, 7.6, -17.5),
			Vector3(-12.5, 7.6, -19.5), Vector3(-15.0, 7.6, -20.3),
			Vector3(-18.0, 7.6, -19.8)]:
		nino.global_position = p
		nino.velocity = Vector3.ZERO
		await _fisica(18)
		print("  interior ", p, " -> ", nino.global_position)
		if nino.global_position.y < 7.4:
			interior_ok = false
	_ok(interior_ok, "interior do templo com chao (plataforma)")
	# 6) Colisores novos: arbustos e cristais não se
	# atravessam (raycast horizontal acerta).
	var props_ok := true
	for alvo in [Vector3(-20.7, 7.6, -6.2), Vector3(-5.5, 7.6, -1.2),
			Vector3(-7.7, 7.6, -13.2), Vector3(-20.5, 7.6, -0.9)]:
		var q := PhysicsRayQueryParameters3D.create(
			alvo + Vector3(-1.6, 0, 0), alvo + Vector3(1.6, 0, 0))
		var hit: Dictionary = espaco.intersect_ray(q)
		print("  arbusto ", alvo, " hit=",
			hit.get("collider", null))
		if hit.is_empty():
			props_ok = false
	_ok(props_ok, "arbustos das ruinas com colisao")
	# 7) Rota de entrada: andar da encosta sul até à praça.
	nino.global_position = Vector3(-11.5, Terreno.altura(-11.5, 2.5) + 0.3, 2.5)
	nino.velocity = Vector3.ZERO
	await _fisica(10)
	var quadros := 0
	var chegou := false
	while quadros < 60 * 20:
		await physics_frame
		quadros += 1
		var alvo := Vector3(-13.0, nino.global_position.y, -6.5)
		var delta := alvo - nino.global_position
		delta.y = 0.0
		if delta.length() < 0.9:
			chegou = true
			break
		var dir := delta.normalized()
		for acao in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(acao)
		if dir.x < -0.05: Input.action_press("move_left", -dir.x)
		if dir.x > 0.05: Input.action_press("move_right", dir.x)
		if dir.z < -0.05: Input.action_press("move_up", -dir.z)
		if dir.z > 0.05: Input.action_press("move_down", dir.z)
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)
	print("ROTA entrada quadros=", quadros, " pos=",
		nino.global_position)
	_ok(chegou and nino.global_position.y > 6.9,
		"subida sul entra na praca sem cair nem encravar")
	# 8) Feixe sem cruzamentos (512 combinações).
	var intersecoes: Array = livro.call("feixe_intersecoes")
	print("FEIXE intersecoes=", intersecoes)
	_ok(intersecoes.is_empty(),
		"feixe sem cruzamentos (512 combinacoes)")
	# 9) Bordas: pousar nas 4 bordas do conjunto.
	var bordas_ok := true
	for p in [Vector3(-21.8, 7.6, -11.0), Vector3(-4.9, 7.6, -11.0),
			Vector3(-13.0, 7.6, -22.6), Vector3(-13.0, 7.6, 0.3)]:
		nino.global_position = p
		nino.velocity = Vector3.ZERO
		await _fisica(18)
		print("  borda ", p, " -> ", nino.global_position)
		if nino.global_position.y < 6.9:
			bordas_ok = false
	_ok(bordas_ok, "bordas do conjunto com chao")
	if capturas:
		# Iso junto à Lua (onde ele caiu).
		nino.global_position = Vector3(-6.2, 7.2, -1.2)
		nino.velocity = Vector3.ZERO
		await _fisica(12)
		await _captura("lua-iso.png")
		# Praça inteira: câmara afastada sobre o platô.
		nino.global_position = Vector3(-13.0, 7.2, -11.0)
		nino.velocity = Vector3.ZERO
		await _fisica(10)
		camera.size = 30.0
		await _captura("praca-iso.png")
		# Topo com colisores visíveis.
		debug_collisions_hint = true
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 30.0
		camera.global_position = Vector3(-13.0, 42.0, -11.0)
		camera.look_at(Vector3(-13.0, 7.0, -11.0),
			Vector3(0, 0, -1))
		await _frames(3)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var caminho := OS.get_environment("HOME") \
			+ "/workspace/godot/ruinas-colisao/topo-colisores.png"
		_ok(img.save_png(caminho) == OK, "captura topo-colisores")
		print("CAPTURA ", caminho)
	print("AUDITORIA RUINAS COLISAO checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)
