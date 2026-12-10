extends SceneTree
## Diagnóstico da Etapa 5: o que bloqueia a cápsula do Nino no
## tabuleiro da ponte a x≈11,68 (pés a y=2,2)?
## Pergunta ao espaço de física (intersect_shape) que colisores
## intersectam a cápsula r=0,325 h=2,21 em vários pontos do
## tabuleiro — e imprime o caminho do colisor.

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
		Vector3(11.0, 2.2, -0.5),
		Vector3(11.7, 2.2, -0.5),
		Vector3(12.5, 2.2, -0.5),
		Vector3(13.0, 2.2, -0.5),
		Vector3(15.0, 2.2, -0.5),
		Vector3(11.7, 2.2, 0.0),
		Vector3(11.7, 2.2, -1.0),
		Vector3(11.7, 2.2, 0.4),
		Vector3(11.7, 3.0, -0.5),
		Vector3(11.7, 1.0, -0.5),
	]
	for p in pontos:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = forma
		q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, p.y + 1.105, p.z))
		q.collide_with_bodies = true
		q.collide_with_areas = false
		var res: Array = espaco.intersect_shape(q, 8)
		print("diag: cápsula em pés=", p, " -> ", res.size(), " contactos")
		for r in res:
			var c: Object = r["collider"]
			var caminho := str(c.get_path()) if c is Node else str(c)
			print("   collider: ", caminho)
	quit(0)
