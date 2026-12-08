## BevelBox — caixa chanfrada (cantos cortados) gerada em código.
## TUDO original e procedural. Um cubo chanfrado tem 26 faces.
## ATENÇÃO (2026-12-07): NÃO USAR no projeto por enquanto — a malha
## foi verificada numericamente (44 triângulos, winding correto, sem
## duplicatas), mas renderiza com listras horizontais no Mobile +
## llvmpipe quando o bloco encosta no chão (y=0); o BoxMesh renderiza
## limpo nas mesmas condições. Pode ser revisitada num GPU real.
## Uso: preload("res://tools/bevel_box.gd").make(Vector3(1,1,1), 0.09)

static func make(size: Vector3, chamfer: float = 0.09, material: Material = null) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var c := minf(chamfer, minf(minf(hx, hy), hz) * 0.45)
	var ax := hx - c
	var ay := hy - c
	var az := hz - c
	var max_dim := maxf(maxf(size.x, size.y), size.z)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var add_face := func(points: Array, normal: Vector3) -> void:
		# Base ortonormal para o UV planar da face e para a tangente.
		var helper := Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT
		var t1 := normal.cross(helper).normalized()
		var t2 := normal.cross(t1)
		var base := verts.size()
		for p in points:
			var v: Vector3 = p
			verts.append(v)
			normals.append(normal)
			# Tangente = t1, com w=+1 (t1, t2, normal é destro, pois
			# t2 = normal × t1). Sem tangente, o shader calcula uma
			# aproximada que escurece e lista as faces chanfradas.
			tangents.append_array([t1.x, t1.y, t1.z, 1.0])
			uvs.append(Vector2(v.dot(t1) / max_dim + 0.5, v.dot(t2) / max_dim + 0.5))
		for i in range(1, points.size() - 1):
			indices.append_array([base, base + i, base + i + 1])

	# 6 faces planas (ordem CCW vista de fora).
	add_face.call([
		Vector3(hx, ay, az), Vector3(hx, -ay, az), Vector3(hx, -ay, -az), Vector3(hx, ay, -az)], Vector3(1, 0, 0))
	add_face.call([
		Vector3(-hx, -ay, az), Vector3(-hx, ay, az), Vector3(-hx, ay, -az), Vector3(-hx, -ay, -az)], Vector3(-1, 0, 0))
	add_face.call([
		Vector3(ax, hy, az), Vector3(ax, hy, -az), Vector3(-ax, hy, -az), Vector3(-ax, hy, az)], Vector3(0, 1, 0))
	add_face.call([
		Vector3(-ax, -hy, az), Vector3(-ax, -hy, -az), Vector3(ax, -hy, -az), Vector3(ax, -hy, az)], Vector3(0, -1, 0))
	add_face.call([
		Vector3(ax, ay, hz), Vector3(-ax, ay, hz), Vector3(-ax, -ay, hz), Vector3(ax, -ay, hz)], Vector3(0, 0, 1))
	add_face.call([
		Vector3(ax, -ay, -hz), Vector3(-ax, -ay, -hz), Vector3(-ax, ay, -hz), Vector3(ax, ay, -hz)], Vector3(0, 0, -1))

	# 12 chanfros nas arestas: para cada par de eixos (u,v) e sinais.
	# P1..P4 na ordem verificada; inverter quando su*sv < 0.
	var axes := [0, 1, 2]
	for ui in range(3):
		for vi in range(ui + 1, 3):
			var wi := 3 - ui - vi
			for su in [-1.0, 1.0]:
				for sv in [-1.0, 1.0]:
					var h := [hx, hy, hz]
					var a := [ax, ay, az]
					var p1 := Vector3.ZERO
					var p2 := Vector3.ZERO
					var p3 := Vector3.ZERO
					var p4 := Vector3.ZERO
					p1[ui] = su * h[ui]
					p1[vi] = sv * a[vi]
					p1[wi] = a[wi]
					p2[ui] = su * h[ui]
					p2[vi] = sv * a[vi]
					p2[wi] = -a[wi]
					p3[ui] = su * a[ui]
					p3[vi] = sv * h[vi]
					p3[wi] = -a[wi]
					p4[ui] = su * a[ui]
					p4[vi] = sv * h[vi]
					p4[wi] = a[wi]
					var pts: Array = [p1, p2, p3, p4]
					# A regra de inverter (su*sv < 0) vale quando (u,v,w)
					# é destro (u×v=w); o par (X,Z) é canhoto (X×Z=-Y),
					# então a regra inverte para ele. Sem isso, os 8
					# triângulos dos chanfros verticais X/Z saem com o
					# winding invertido (confirmado pelo check_bevel).
					var left_handed: bool = (ui == 0 and vi == 2)
					var should_reverse: bool = (su * sv < 0.0) != left_handed
					if should_reverse:
						pts.reverse()
					var n := Vector3.ZERO
					n[ui] = su
					n[vi] = sv
					add_face.call(pts, n.normalized())

	# 8 triângulos nos cantos; inverter quando sx*sy*sz < 0.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var t1 := Vector3(sx * hx, sy * ay, sz * az)
				var t2 := Vector3(sx * ax, sy * hy, sz * az)
				var t3 := Vector3(sx * ax, sy * ay, sz * hz)
				var pts: Array = [t1, t2, t3]
				if sx * sy * sz < 0.0:
					pts.reverse()
				add_face.call(pts, Vector3(sx, sy, sz).normalized())

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if material != null:
		mesh.surface_set_material(0, material)
	return mesh
