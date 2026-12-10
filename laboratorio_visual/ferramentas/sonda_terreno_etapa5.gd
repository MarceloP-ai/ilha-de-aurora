extends SceneTree
## Sonda de terreno (Etapa 5, laboratório): despeja as células do
## GridMap da ilha principal (main.tscn) e do setor (ExpansaoIlha)
## nas faixas z=-3..0, para decidir a posição da ponte.
## Uso: godot --path . --headless -s res://laboratorio_visual/ferramentas/sonda_terreno_etapa5.gd

func _init() -> void:
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var main_inst := main_packed.instantiate()
	root.add_child(main_inst)
	var setor_packed := load("res://laboratorio_visual/ilha/ExpansaoIlha.tscn") as PackedScene
	var setor_inst := setor_packed.instantiate()
	root.add_child(setor_inst)
	for i in range(10):
		await process_frame
	var grid_ilha: GridMap = main_inst.get_node("GridMap")
	print("ILHA z=-3..0, x=6..15 (item@y; -1=vazio):")
	for z in range(-3, 1):
		var linha := "z=%d: " % z
		for x in range(6, 16):
			var item := -1
			var yy := -99
			for y in [1, 0, -1]:
				var it := grid_ilha.get_cell_item(Vector3i(x, y, z))
				if it >= 0:
					item = it
					yy = y
					break
			linha += "[%d@%d] " % [item, yy] if item >= 0 else "[ . ] "
		print(linha)
	var grid_setor: GridMap = setor_inst.get_node("GridMap")
	print("SETOR z=-3..0, x=-10..-4 (item@y; -1=vazio):")
	for z in range(-3, 1):
		var linha := "z=%d: " % z
		for x in range(-10, -3):
			var item := -1
			var yy := -99
			for y in [1, 0, -1]:
				var it := grid_setor.get_cell_item(Vector3i(x, y, z))
				if it >= 0:
					item = it
					yy = y
					break
			linha += "[%d@%d] " % [item, yy] if item >= 0 else "[ . ] "
		print(linha)
	# Posições dos adereços da ilha a leste (x>=6) — podem bloquear o caminho à ponte.
	print("ADEREÇOS da ilha com x>=5 (nome, pos):")
	for filho in main_inst.get_children():
		if filho is StaticBody3D and filho.position.x >= 5.0:
			print("  ", filho.name, " ", filho.position)
	print("NINO spawn: ", (main_inst.get_node("Nino") as Node3D).position,
		" escala: ", (main_inst.get_node("Nino") as Node3D).scale)
	quit()
