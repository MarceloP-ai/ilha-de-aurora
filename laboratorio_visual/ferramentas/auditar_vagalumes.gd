extends SceneTree
## Auditoria dos vagalumes (folhas do Marcelo, 2026-12-13):
## so a noite (fade entardecer/amanhecer), voo suave, piscar
## individual, 5 MultiMesh, sem luz/colisor.
## Uso (Xvfb opengl3 1280x720): godot --path . --resolution
## 1280x720 --rendering-driver opengl3 -s
## res://laboratorio_visual/ferramentas/auditar_vagalumes.gd
## -- <dia> <entardecer> <praia_noite> <grama_noite> <templo_noite> <perto>

var _erros := 0
var _caps: Array = []


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(caminho: String, nome: String) -> void:
	for i in range(8):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 6:
		push_error("uso: auditar_vagalumes.gd -- <dia> <tarde> <praia> <grama> <templo> <perto>")
		quit(1)
		return
	_caps = args.slice(0, 6)
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	for i in range(25):
		await process_frame
	var dia: Node = main.get_node("CicloDiaNoite")
	var vag: Node3D = main.get_node("Vagalumes")
	var cam := main.get_node("Camera3D") as Camera3D
	var nino := main.get_node("Nino") as Node3D

	_ok(vag.get_count() == 30, "30 vagalumes")
	_ok(vag.get_draw_meshes() == 5, "5 MultiMesh (5 draw calls)")
	var sem_luz := true
	var sem_colisor := true
	for filho in vag.get_children():
		if filho is Light3D:
			sem_luz = false
		if filho is CollisionObject3D:
			sem_colisor = false
	_ok(sem_luz, "nenhuma OmniLight por vagalume")
	_ok(sem_colisor, "sem colisor")

	main.set_process(false)
	(main.get_node("CanvasLayer") as CanvasLayer).visible = false
	var we := main.get_node("WorldEnvironment") as WorldEnvironment
	if we.environment != null:
		we.environment.fog_enabled = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL

	# Dia: invisiveis, fade 0, sem desenho.
	dia.call("set_time_of_day", 10.0)
	for i in range(5):
		await process_frame
	_ok(not vag.visible and vag.get_fade() < 0.01, "dia: escondidos fade 0")
	cam.size = 13.0
	cam.position = Vector3(0, 0, 17) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(0, 0, 17), Vector3.UP)
	await _capturar(_caps[0], "dia sem vagalumes")
	var dc_dia := Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)

	# Entardecer: fade parcial a entrar.
	dia.call("set_time_of_day", 17.92)
	for i in range(5):
		await process_frame
	var fade_tarde: float = vag.get_fade()
	_ok(vag.visible and fade_tarde > 0.02 and fade_tarde < 0.98,
		"entardecer: fade parcial %.2f" % fade_tarde)
	await _capturar(_caps[1], "entardecer fade")

	# Noite: visiveis, fade 1, piscar e mover.
	dia.call("set_time_of_day", 23.0)
	for i in range(5):
		await process_frame
	_ok(vag.visible and vag.get_fade() > 0.98, "noite: visiveis fade 1")
	var pos0: Array = []
	var piscar0: Array = []
	for i in vag.get_count():
		pos0.append(vag.get_position_of(i))
		piscar0.append(vag.get_blink(i))
	for i in range(120):
		await process_frame
	var moveu := 0
	var piscou := 0
	var acesos := 0
	for i in vag.get_count():
		if vag.get_position_of(i).distance_to(pos0[i]) > 0.05:
			moveu += 1
		if absf(vag.get_blink(i) - piscar0[i]) > 0.08:
			piscou += 1
		if vag.get_blink(i) > 0.25:
			acesos += 1
	_ok(moveu >= 25, "voo: %d/30 moveram" % moveu)
	_ok(piscou >= 10, "piscar individual: %d mudaram" % piscou)
	_ok(acesos >= 2, "acesos no instante: %d" % acesos)
	# Zonas: praia (z>12), grama/centro, templo (x>39).
	var zonas := [0, 0, 0]
	for i in vag.get_count():
		var p: Vector3 = vag.get_position_of(i)
		if p.x > 39.0:
			zonas[2] += 1
		elif p.z > 12.0:
			zonas[0] += 1
		else:
			zonas[1] += 1
	_ok(zonas[0] >= 6 and zonas[1] >= 8 and zonas[2] >= 5,
		"zonas praia/grama/templo %s" % str(zonas))

	cam.size = 13.0
	cam.position = Vector3(0, 0, 17) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(0, 0, 17), Vector3.UP)
	await _capturar(_caps[2], "praia noite")
	var dc_noite := Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW CALLS dia=", dc_dia, " noite=", dc_noite)
	cam.position = Vector3(-2, 0, -4) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(-2, 0, -4), Vector3.UP)
	await _capturar(_caps[3], "grama noite")
	cam.position = Vector3(47.5, 0, 0) + Vector3(11, 15.5, 11)
	cam.look_at(Vector3(47.5, 0, 0), Vector3.UP)
	await _capturar(_caps[4], "templo noite")

	# Perto: camara no vagalume mais aceso (modelo legivel).
	var melhor := 0
	for i in vag.get_count():
		if vag.get_blink(i) > vag.get_blink(melhor):
			melhor = i
	var alvo: Vector3 = vag.get_position_of(melhor)
	nino.visible = false
	cam.size = 3.2
	cam.position = alvo + Vector3(2.6, 3.4, 2.6)
	cam.look_at(alvo, Vector3.UP)
	await _capturar(_caps[5], "perto modelo")

	# Amanhecer: fade a sair e depois escondidos.
	dia.call("set_time_of_day", 6.0)
	for i in range(5):
		await process_frame
	var fade_amanhecer: float = vag.get_fade()
	_ok(fade_amanhecer > 0.02 and fade_amanhecer < 0.98,
		"amanhecer: fade parcial %.2f" % fade_amanhecer)
	dia.call("set_time_of_day", 7.0)
	for i in range(5):
		await process_frame
	_ok(not vag.visible and vag.get_fade() < 0.01, "manha: escondidos")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
