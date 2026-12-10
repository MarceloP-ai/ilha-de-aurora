extends SceneTree
## Diagnóstico 2 da Etapa 5: mapear o obstáculo que bloqueia a
## ponte a x≈11,68 com raycasts (posição exata + normal + colisor).

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var espaco: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	_raio(espaco, "vertical em (11.7,-0.5)", Vector3(11.7, 5, -0.5), Vector3(0, -1, 0), 5.0)
	_raio(espaco, "vertical em (12.5,-0.5)", Vector3(12.5, 5, -0.5), Vector3(0, -1, 0), 5.0)
	_raio(espaco, "vertical em (15,-0.5)", Vector3(15, 5, -0.5), Vector3(0, -1, 0), 5.0)
	_raio(espaco, "vertical em (11.7,0.0)", Vector3(11.7, 5, 0.0), Vector3(0, -1, 0), 5.0)
	_raio(espaco, "vertical em (11.7,-1.0)", Vector3(11.7, 5, -1.0), Vector3(0, -1, 0), 5.0)
	_raio(espaco, "leste a y=2.2 z=-0.5", Vector3(10, 2.2, -0.5), Vector3(1, 0, 0), 6.0)
	_raio(espaco, "leste a y=2.5 z=-0.5", Vector3(10, 2.5, -0.5), Vector3(1, 0, 0), 6.0)
	_raio(espaco, "leste a y=3.0 z=-0.5", Vector3(10, 3.0, -0.5), Vector3(1, 0, 0), 6.0)
	_raio(espaco, "leste a y=1.5 z=-0.5", Vector3(10, 1.5, -0.5), Vector3(1, 0, 0), 6.0)
	_raio(espaco, "leste a y=2.2 z=0.0", Vector3(10, 2.2, 0.0), Vector3(1, 0, 0), 6.0)
	_raio(espaco, "leste a y=2.2 z=-1.0", Vector3(10, 2.2, -1.0), Vector3(1, 0, 0), 6.0)
	quit(0)


func _raio(espaco: PhysicsDirectSpaceState3D, nome: String, origem: Vector3, dir: Vector3, comp: float) -> void:
	var q := PhysicsRayQueryParameters3D.new()
	q.from = origem
	q.to = origem + dir * comp
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var res: Dictionary = espaco.intersect_ray(q)
	if res.is_empty():
		print("diag2: ", nome, " -> sem impacto")
	else:
		var c: Object = res["collider"]
		var caminho := str(c.get_path()) if c is Node else str(c)
		print("diag2: ", nome, " -> impacto em ", res["position"], " normal=", res["normal"], " colisor=", caminho)
