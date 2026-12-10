extends SceneTree
## Diagnóstico 3 da Etapa 5: ler da mesh_library.res (o ficheiro
## real, não o script) as formas de colisão dos itens Água (2) e
## Espuma (3) — forma + transform — para explicar o muro medido
## (face oeste x=12,0, topo y=2,5) e decidir a altura do tabuleiro.

func _init() -> void:
	var lib := load("res://mesh_library.res") as MeshLibrary
	for id in [0, 2, 3]:
		print("diag3: item ", id, " (", lib.get_item_name(id), ")")
		print("   mesh_transform=", lib.get_item_mesh_transform(id))
		var formas: Array = lib.get_item_shapes(id)
		# Em 4.7 a lista é plana: [forma, transform, forma, transform...]
		var i := 0
		while i + 1 < formas.size():
			var shape: Shape3D = formas[i]
			var xf: Transform3D = formas[i + 1]
			print("   forma=", shape.get_class(), " size=", (shape as BoxShape3D).size, " transform=", xf)
			i += 2
		if formas.size() % 2 != 0:
			print("   (lista com ", formas.size(), " elementos — formato inesperado)")
	quit(0)
