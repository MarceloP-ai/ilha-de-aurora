extends SceneTree
## Gera a MeshLibrary do setor da ilha (classe 1 da
## regra de modelagem: reto/modular em GridMap +
## MeshLibrary) a partir das pecas do laboratorio.
## Uso headless: godot --headless --script <este>


func _initialize() -> void:
	var lab := (load("res://laboratorio_visual/ilha/"
			+ "SetorIlha.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(lab)
	await process_frame
	await process_frame
	var biblioteca: MeshLibrary = lab.call("biblioteca")
	var caminho := "res://laboratorio_visual/ilha/" \
			+ "setor_mesh_library.res"
	var err := ResourceSaver.save(biblioteca, caminho)
	print("MeshLibrary itens=",
			biblioteca.get_item_list().size(),
			" err=", err, " -> ", caminho)
	quit(0 if err == OK else 1)
