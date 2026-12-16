extends SceneTree
func _init() -> void:
	_run.call_deferred()
func _frames(n: int) -> void:
	for i in n: await process_frame
func _fisica(n: int) -> void:
	for i in n: await physics_frame
func _captura(nome: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var dir := OS.get_environment("HOME") + "/workspace/godot/ruinas-colisao"
	DirAccess.make_dir_recursive_absolute(dir)
	print("CAPTURA ", dir + "/" + nome, " erro=", img.save_png(dir + "/" + nome))
func _run() -> void:
	root.size = Vector2i(1280, 720)
	debug_collisions_hint = true
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(15)
	var nino: CharacterBody3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	nino.set("_intro_lying", false)
	nino.set("_lie_amount", 0.0)
	# Junto à Lua, onde o Marcelo caiu.
	nino.global_position = Vector3(-6.1, 7.3, -1.1)
	nino.velocity = Vector3.ZERO
	await _fisica(14)
	print("NINO lua y=", nino.global_position.y)
	await _captura("lua-iso.png")
	# Praça inteira afastada.
	nino.global_position = Vector3(-13.0, 7.3, -11.0)
	nino.velocity = Vector3.ZERO
	await _fisica(10)
	camera.size = 30.0
	await _captura("praca-iso.png")
	# Topo com colisores.
	cena.set_process(false)
	camera.size = 30.0
	camera.global_position = Vector3(-13.0, 42.0, -11.0)
	camera.look_at(Vector3(-13.0, 7.0, -11.0), Vector3(0, 0, -1))
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := OS.get_environment("HOME") + "/workspace/godot/ruinas-colisao/topo-colisores.png"
	print("CAPTURA ", caminho, " erro=", img.save_png(caminho))
	quit(0)
