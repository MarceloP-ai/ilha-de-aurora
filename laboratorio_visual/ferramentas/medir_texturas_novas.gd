extends SceneTree
## Mede draw calls da cena TexturasNovas sob Xvfb.
## Uso: godot --path . --rendering-driver opengl3 -s res://laboratorio_visual/ferramentas/medir_texturas_novas.gd

func _init() -> void:
	var packed := load("res://laboratorio_visual/terreno/TexturasNovas.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(60):
		await process_frame
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prim := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var obj := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	print("medir_texturas_novas: draw_calls=", dc, " primitivas=", prim, " objetos=", obj)
	quit()
