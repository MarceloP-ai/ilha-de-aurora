extends SceneTree
## Diagnóstico da Etapa 5: o que segura a sonda a (25,9, 4,0)
## quando tenta ir para leste ao longo de z=4,5 (sul das ruínas)?
## intersect_shape com a cápsula do Nino em vários pontos e
## cast_shape para leste a partir de (25,9, 1,0, 4,5).

func _init() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var espaco: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var forma := CapsuleShape3D.new()
	forma.radius = 0.325
	forma.height = 2.21
	var pontos: Array = [
		Vector3(25.9, 1.0, 4.5),
		Vector3(26.0, 1.0, 4.5),
		Vector3(26.5, 1.0, 4.5),
		Vector3(25.9, 1.0, 4.0),
		Vector3(25.9, 1.0, 3.9),
		Vector3(25.3, 1.0, 4.5),
		Vector3(28.0, 1.0, 4.5),
		Vector3(31.3, 1.0, 4.5),
		Vector3(31.3, 1.0, 1.2),
	]
	for p in pontos:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = forma
		q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, p.y + 1.105, p.z))
		q.collide_with_bodies = true
		q.collide_with_areas = false
		var res: Array = espaco.intersect_shape(q, 8)
		print("diag_sul: cápsula em pés=", p, " -> ", res.size(), " contactos")
		for r in res:
			var c: Object = r["collider"]
			var caminho := str(c.get_path()) if c is Node else str(c)
			print("   collider: ", caminho)
	# Cast para leste a partir de (25,9, 1,0, 4,5): o que está à frente?
	var q2 := PhysicsShapeQueryParameters3D.new()
	q2.shape = forma
	q2.transform = Transform3D(Basis.IDENTITY, Vector3(25.9, 2.105, 4.5))
	q2.motion = Vector3(6.0, 0, 0)
	q2.collide_with_bodies = true
	q2.collide_with_areas = false
	var cast: Array = espaco.cast_motion(q2)
	print("diag_sul: cast leste de (25,9,4,5): fracção=", cast)
	# Cast para sul a partir de (25,9, 1,0, 4,0): desliza para sul?
	var q3 := PhysicsShapeQueryParameters3D.new()
	q3.shape = forma
	q3.transform = Transform3D(Basis.IDENTITY, Vector3(25.9, 2.105, 4.0))
	q3.motion = Vector3(0, 0, 1.0)
	q3.collide_with_bodies = true
	q3.collide_with_areas = false
	var cast3: Array = espaco.cast_motion(q3)
	print("diag_sul: cast sul de (25,9,4,0): fracção=", cast3)
	quit(0)
