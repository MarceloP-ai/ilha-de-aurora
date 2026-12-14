extends SceneTree
## Auditoria: nova fogueira das folhas do Marcelo (2026-12-14)
## -- fantasma e solida com a mesma geometria (anel de pedras,
## troncos, brasas, chama pixel, faiscas/fumaca), custo, luz
## por nivel, calor a noite, save/load e capturas.
## Uso Xvfb 1280x720 opengl3, args: <dia> <noite> <fantasma> <perto>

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
	await _esperar(10)
	var err := root.get_texture().get_image().save_png(String(_caps[nome]))
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", _caps[nome])

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: -- <dia> <noite> <fantasma> <perto>"); quit(1); return
	_caps = {"dia": args[0], "noite": args[1], "fantasma": args[2], "perto": args[3]}
	_run()

func _run() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _esperar(60)
	var rec := _main.get_node("Recursos")
	var pos := _main.get_node("Posicionamento")
	var calor := _main.get_node("CalorNoite")
	var ciclo := _main.get_node("CicloDiaNoite")
	var nino := _main.get_node("Nino") as Node3D
	ciclo.call("set_time_of_day", 10.0)
	rec.call("debug_set_inventory", {"madeira": 20, "folhas": 5, "pedra": 20, "sucata": 0, "minerio": 0})
	Input.action_press("move_right")
	await _esperar(20)
	Input.action_release("move_right")
	var espera := 0
	while bool(nino.call("is_busy")) and espera < 600:
		await physics_frame
		espera += 1
	print("DIAG busy=", nino.call("is_busy"), " can_build=", pos.call("can_build", "fogueira"),
		" inv=", rec.call("get_inventory"))
	nino.global_position = Vector3(0, 1.05, 14)
	nino.rotation.y = PI
	await _esperar(20)
	# Fantasma: mesma geometria, sem particulas/luz/colisao.
	_ok(bool(pos.call("start_build", "fogueira")), "start_build fogueira")
	await _esperar(15)
	var fantasma := _main.get_node_or_null("Fantasma") as Node3D
	_ok(fantasma != null, "fantasma existe")
	_ok(bool(pos.call("get_ghost_valid")), "fantasma valido na praia")
	if fantasma != null:
		_ok(fantasma.get_node_or_null("FogueiraVisual") != null, "fantasma: anel/troncos fundidos")
		_ok(fantasma.get_node_or_null("Brasas") != null, "fantasma: brasas")
		_ok(fantasma.get_node_or_null("Faiscas") == null, "fantasma: sem particulas")
		_ok(fantasma.get_node_or_null("LuzFogueira") == null, "fantasma: sem luz")
	await _cap("fantasma")
	# Confirmar: custo 3 madeira + 2 pedra, solida completa.
	var antes: Dictionary = rec.call("get_inventory")
	_ok(bool(pos.call("confirm_placement")), "confirmar fogueira")
	await _esperar(20)
	var depois: Dictionary = rec.call("get_inventory")
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 3, "custo 3 madeira")
	_ok(int(antes["pedra"]) - int(depois["pedra"]) == 2, "custo 2 pedra")
	_ok(int(pos.call("get_placed_count", "fogueira")) == 1, "1 fogueira colocada")
	var fogos: Array = pos.call("get_fire_positions")
	_ok(fogos.size() == 1, "posicao de calor registada")
	var corpo: Node3D = null
	for filho in _main.get_children():
		if String(filho.name).begins_with("ColocadoFogueira"):
			corpo = filho
	_ok(corpo != null, "corpo solido existe")
	if corpo != null:
		var visual := corpo.get_node_or_null("FogueiraVisual") as MeshInstance3D
		_ok(visual != null and visual.mesh.get_surface_count() == 1,
			"malha fundida 1 superficie")
		if visual != null:
			var aabb := visual.get_aabb()
			_ok(aabb.size.x > 1.5 and aabb.size.x < 1.95, "anel ~1,74 m de largura")
			_ok(aabb.position.y > 0.95, "assentada no terreno")
		var chamas := 0
		var colisoes := 0
		for filho in corpo.get_children():
			if String(filho.name).begins_with("Chama"): chamas += 1
			if filho is CollisionShape3D: colisoes += 1
		_ok(chamas == 4, "4 planos de chama pixel")
		var shader_chama := (load("res://shaders/fogueira_chama.gdshader") as Shader).code
		_ok(shader_chama.contains("depth_prepass_alpha")
			and not shader_chama.contains("depth_draw_alpha_prepass"),
			"shader da chama compila (sem placas cinzentas)")
		_ok(colisoes == 9, "colisao centro + anel (9)")
		_ok(corpo.get_node_or_null("Faiscas") != null, "faiscas")
		_ok(corpo.get_node_or_null("Fumaca") != null, "fumaca")
		_ok(corpo.get_node_or_null("LuzFogueira") != null, "luz")
		nino.global_position = corpo.global_position + Vector3(2.2, 1.05, 2.2)
		nino.look_at(corpo.global_position + Vector3(0, 1.2, 0), Vector3.UP)
	await _esperar(30)
	await _cap("dia")
	await _cap("perto")
	# Calor a noite junto a fogueira real.
	ciclo.call("set_time_of_day", 23.0)
	calor.call("debug_set_warmth", 40.0)
	await _esperar(90)
	_ok(float(calor.call("get_warmth")) > 55.0, "calor sobe junto a fogueira")
	await _cap("noite")
	# Nivel da fogueira forte: luz e chama maiores.
	if corpo != null:
		var luz := corpo.get_node("LuzFogueira") as OmniLight3D
		var alcance0 := luz.omni_range
		rec.set("_fire_level", 3)
		await _esperar(20)
		_ok(luz.omni_range > alcance0 + 2.5, "Nv3: alcance da luz maior")
		rec.set("_fire_level", 0)
	# Save/load: fogueira reposta com o visual novo.
	var dados: Dictionary = pos.call("get_save_data")
	pos.call("clear_placed")
	await _esperar(10)
	_ok(int(pos.call("get_placed_count", "fogueira")) == 0, "clear remove")
	pos.call("apply_save_data", dados)
	await _esperar(20)
	_ok(int(pos.call("get_placed_count", "fogueira")) == 1, "load repoe fogueira")
	_ok((pos.call("get_fire_positions") as Array).size() == 1, "load repoe calor")
	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
