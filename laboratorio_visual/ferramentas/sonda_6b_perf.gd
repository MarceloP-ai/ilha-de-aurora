extends SceneTree
## Medição rápida (6B): draw calls da cena principal DEPOIS da
## remoção do abrigo, fogueira e destroços. Sem base "antes" nesta
## tarefa (não foi medida na 6A) — o número serve como referência
## para comparações futuras. Câmara do jogo, vista normal.
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_6b_perf.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(90):
		await process_frame
	var rs := RenderingServer
	print("sonda_6b_perf: draw_calls=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
