extends SceneTree
## Capturas + verificações da varredura do mapa (2026-12-12).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/auditar_varredura_capturas.gd
## Gera ~/workspace/godot/ilha-de-aurora-varredura-*.png e mede:
## alfa do teto da caverna dentro/fora e roundtrip save/load
## (posição do Nino), restaurando o save anterior do utilizador.

const SAIDA := "/home/hatch/workspace/godot/ilha-de-aurora-varredura-"

func _cam_iso(alvo: Vector3, dist: float, tamanho: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.position = alvo + Vector3(dist, dist, dist)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 160.0
	cam.current = true
	return cam

func _captura(nome: String, frames: int = 40) -> void:
	for i in range(frames):
		await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(SAIDA + nome + ".png")
	print("varredura_capturas: ", nome, " err=", err, " ", img.get_width(), "x", img.get_height())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	for i in range(60):
		await process_frame
	print("varredura_capturas: draw_calls_dia=",
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# 1. Vista geral do spawn (câmara do jogo).
	await _captura("geral-spawn", 30)

	# 2. Braseiros do puzzle com vegetação/escombro dentro do corpo
	# (pares CorpoTocha novos): (47.7,0.7) e (50.3,0.7).
	var cam2 := _cam_iso(Vector3(49.0, 1.4, 0.7), 7.0, 9.0)
	inst.add_child(cam2)
	await _captura("braseiros-vegetacao", 40)
	cam2.queue_free()

	# 3. Vegetação na espuma da costa oeste do setor (x~39).
	var cam3 := _cam_iso(Vector3(39.0, 1.2, 1.9), 6.0, 7.0)
	inst.add_child(cam3)
	await _captura("vegetacao-espuma", 40)
	cam3.queue_free()

	# 4. Praia sul: palmeiras/coqueiros/rochas novos.
	var cam4 := _cam_iso(Vector3(0.0, 1.5, 17.0), 12.0, 16.0)
	inst.add_child(cam4)
	await _captura("praia-palmeiras", 40)
	cam4.queue_free()

	# 5. Livro da Luz + halo (par CapaSuperior/HaloLuz intencional).
	var cam5 := _cam_iso(Vector3(49.0, 2.4, 2.0), 5.0, 5.0)
	inst.add_child(cam5)
	await _captura("livro-halo", 40)
	cam5.queue_free()

	# 6. Vista de cima da ilha + setor.
	var cam6 := Camera3D.new()
	cam6.position = Vector3(10.0, 55.0, 0.0)
	cam6.rotation = Vector3(-1.5707963, 0.0, 0.0)
	cam6.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam6.size = 62.0
	cam6.far = 160.0
	cam6.current = true
	inst.add_child(cam6)
	await _captura("topo-mapa", 40)
	cam6.queue_free()

	# 7. Alfa do teto da caverna dentro/fora.
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	if teto != null and nino != null:
		var mat := teto.material_override as StandardMaterial3D
		nino.global_position = Vector3(49, 1.0, -5.5)
		nino.velocity = Vector3.ZERO
		for i in range(120):
			await process_frame
		print("varredura_capturas: alfa teto dentro=",
			mat.albedo_color.a if mat != null else -1.0)
		nino.global_position = Vector3(0, 1.0, 0)
		nino.velocity = Vector3.ZERO
		for i in range(120):
			await process_frame
		print("varredura_capturas: alfa teto fora=",
			mat.albedo_color.a if mat != null else -1.0)

	# 8. Save/load roundtrip da posição (restaurar save anterior).
	var save_node: Node = null
	if inst.has_method("get_save_game"):
		save_node = inst.call("get_save_game")
	if save_node != null and nino != null:
		var caminho := "user://ilha_save.cfg"
		var backup := ""
		if FileAccess.file_exists(caminho):
			backup = FileAccess.get_file_as_string(caminho)
		nino.global_position = Vector3(5, 1.0, 8)
		nino.velocity = Vector3.ZERO
		for i in range(10):
			await process_frame
		var ok_save: bool = save_node.call("save_game", true)
		nino.global_position = Vector3(-5, 1.0, -8)
		nino.velocity = Vector3.ZERO
		for i in range(10):
			await process_frame
		var ok_load: bool = save_node.call("load_game")
		for i in range(10):
			await process_frame
		print("varredura_capturas: save=", ok_save, " load=", ok_load,
			" pos_apos_load=", nino.global_position)
		if backup != "":
			var f := FileAccess.open(caminho, FileAccess.WRITE)
			f.store_string(backup)
			f.close()
			print("varredura_capturas: save anterior restaurado")
		else:
			DirAccess.remove_absolute(caminho)
			print("varredura_capturas: save de teste removido (nao havia anterior)")
	quit()
