extends SceneTree
## Medição rápida: draw calls da cena do protótipo de animação.
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_animacao_perf.gd

func _init() -> void:
	var packed := load("res://laboratorio_visual/animacao/AnimacaoNino.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(90):
		await process_frame
	var rs := RenderingServer
	print("sonda_animacao_perf: estado=", inst.get_estado_atual(),
		" draw_calls=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
