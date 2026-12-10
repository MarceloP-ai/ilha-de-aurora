extends SceneTree
## Depuração rápida: lista os Label3D na instância da Caverna
## e confirma onde estão Sol/WorldEnvironment/Camera3D.

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Caverna.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var n_lab := 0
	var todos: Array = [inst]
	while not todos.is_empty():
		var no: Node = todos.pop_back()
		if no is Label3D:
			n_lab += 1
			print("LABEL: ", no.get_path(), " texto=", (no as Label3D).text)
		for f in no.get_children():
			todos.append(f)
	print("TOTAL Label3D no setor: ", n_lab)
	for nome in ["Sol", "WorldEnvironment", "Camera3D"]:
		var n: Node = inst.get_node_or_null(nome)
		print(nome, " na raiz da Caverna: ", n != null)
	quit(0)
