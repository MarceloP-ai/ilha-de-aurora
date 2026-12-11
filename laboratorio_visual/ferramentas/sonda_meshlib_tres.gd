extends SceneTree
## Sonda alteração 3 — estrutura da mesh_library.res: itens, nomes,
## AABBs, formas de colisão e materiais (caminhos) de cada item.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/sonda_meshlib_tres.gd -- <caminho-da-biblioteca>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var caminho := "res://mesh_library.res"
	if args.size() >= 1:
		caminho = args[0]
	var lib := load(caminho) as MeshLibrary
	if lib == null:
		push_error("sonda_meshlib_tres: não carregou " + caminho)
		quit(1)
		return
	print("BIBLIOTECA ", caminho, " items=", lib.get_item_count())
	for id in range(lib.get_item_count()):
		var mesh: Mesh = lib.get_item_mesh(id)
		var aabb := mesh.get_aabb() if mesh != null else AABB()
		var mat_path := ""
		if mesh != null and mesh.get_surface_count() > 0:
			var m: Material = mesh.surface_get_material(0)
			if m != null:
				mat_path = m.resource_path
		print("item ", id, " ", lib.get_item_name(id), " mesh=", mesh.get_class() if mesh != null else "null",
			" sup=", mesh.get_surface_count() if mesh != null else 0,
			" aabb=", aabb, " shapes=", lib.get_item_shapes(id).size() / 2,
			" mat=", mat_path)
	quit(0)
