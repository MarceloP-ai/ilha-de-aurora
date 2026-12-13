extends SceneTree
## Varredura do mapa (2026-12-12): alfa do teto da caverna
## dentro/fora + roundtrip save/load da posição do Nino.
## Headless (a lógica corre sem render). Restaura o save anterior.
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/auditar_varredura_saveload.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	for i in range(60):
		await process_frame
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	if teto != null and nino != null:
		var mat := teto.material_override as StandardMaterial3D
		nino.global_position = Vector3(49, 1.0, -5.5)
		nino.velocity = Vector3.ZERO
		for i in range(180):
			await process_frame
		print("varredura_saveload: alfa teto dentro=",
			mat.albedo_color.a if mat != null else -1.0)
		nino.global_position = Vector3(0, 1.0, 0)
		nino.velocity = Vector3.ZERO
		for i in range(180):
			await process_frame
		print("varredura_saveload: alfa teto fora=",
			mat.albedo_color.a if mat != null else -1.0)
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
		print("varredura_saveload: save=", ok_save, " load=", ok_load,
			" pos_apos_load=", nino.global_position)
		if backup != "":
			var f := FileAccess.open(caminho, FileAccess.WRITE)
			f.store_string(backup)
			f.close()
			print("varredura_saveload: save anterior restaurado")
		else:
			DirAccess.remove_absolute(caminho)
			print("varredura_saveload: save de teste removido (nao havia anterior)")
	print("varredura_saveload: fim")
	quit()
