extends SceneTree
## Tarefa 6A — Diagnóstico da divergência sul (só leitura).
## Verifica as células (0,11..13) e raios a sul com desvios em x.

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(60):
		await process_frame
	for i in range(30):
		await physics_frame
	var grid := inst.get_node("GridMap") as GridMap
	for z in [10, 11, 12, 13, 14]:
		for y in [-1, 0, 1]:
			print("celula (0,", y, ",", z, ") item=", grid.get_cell_item(Vector3i(0, y, z)))
	for x in [-1, 0, 1]:
		for y in [-1, 0]:
			print("celula (", x, ",", y, ",12) item=", grid.get_cell_item(Vector3i(x, y, 12)))
	# Raios para sul a y=1.5 com desvios em x.
	for ox in [-0.4, 0.0, 0.4]:
		_raio_h(inst, Vector3(ox, 1.5, 0), Vector3(0, 0, 1), 30.0, "sul x=" + str(ox))
	# Raio para baixo em (0.5, 13.5) e (0.5, 12.5).
	_raio_down(inst, Vector3(0.5, 20, 13.5), "baixo (0,13)")
	_raio_down(inst, Vector3(0.5, 20, 12.5), "baixo (0,12)")
	# Topo visual da água: AABB do mesh da água na MeshLibrary.
	var lib := grid.mesh_library
	print("mesh agua: size=", (lib.get_item_mesh(2) as BoxMesh).size, " transform=", lib.get_item_mesh_transform(2))
	print("mesh espuma: size=", (lib.get_item_mesh(3) as BoxMesh).size, " transform=", lib.get_item_mesh_transform(3))
	print("mesh areia: size=", (lib.get_item_mesh(0) as BoxMesh).size, " transform=", lib.get_item_mesh_transform(0))
	quit()

func _raio_h(inst: Node, from: Vector3, dir: Vector3, dist: float, rotulo: String) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * dist)
	q.collide_with_areas = false
	var res: Dictionary = inst.get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		print("RAIO-H ", rotulo, ": sem colisao")
	else:
		var hit: Vector3 = res["position"]
		var col = res["collider"]
		print("RAIO-H ", rotulo, ": ", snappedf(from.distance_to(hit), 0.01), " m em ", hit, " colisor=", (col as Node).name if col is Node else col)

func _raio_down(inst: Node, from: Vector3, rotulo: String) -> void:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -30, 0))
	q.collide_with_areas = false
	var res: Dictionary = inst.get_world_3d().direct_space_state.intersect_ray(q)
	if res.is_empty():
		print("RAIO-D ", rotulo, ": sem colisao")
	else:
		var hit: Vector3 = res["position"]
		var col = res["collider"]
		print("RAIO-D ", rotulo, ": topo_y=", snappedf(hit.y, 0.01), " colisor=", (col as Node).name if col is Node else col)
