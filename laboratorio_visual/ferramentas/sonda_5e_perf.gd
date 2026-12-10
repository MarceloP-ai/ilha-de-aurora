extends SceneTree
## Medição rápida (5E): draw calls da cena combinada
## (Exploracao.tscn) depois da separação do teto.
## Uso: godot --path . --headless --rendering-driver opengl3
##   -s res://laboratorio_visual/ferramentas/sonda_5e_perf.gd

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	# Câmara de vista geral, IGUAL à medição da Etapa 5
	# ((31,30,17), size 30), para os números serem comparáveis.
	var cam := Camera3D.new()
	cam.position = Vector3(31, 30, 17)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 30.0
	cam.far = 100.0
	cam.current = true
	inst.add_child(cam)
	for i in range(90):
		await process_frame
	var rs := RenderingServer
	print("sonda_5e_perf: draw_calls=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
