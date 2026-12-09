extends Node3D
## Teste mínimo de occlusion culling (Etapa 4, laboratório).
## Variante "réplica da caverna": replica EXATAMENTE a geometria da
## caverna — mesma câmara isométrica alta (10.1,15,10.1, size 19),
## mesma caixa oclusora (x -2.5..8.5, y 1.0..3.5, z -2.5..-8.5) e
## 4 cubos nas posições das malhas do interior (piso, tochas,
## chamas, cristais). Sem GridMap, sem luzes com sombra, sem rótulos.
## Se esta réplica cortar (OFF 5 / ON 1), o problema está noutro
## conteúdo da cena Caverna; se der 0 de diferença, o problema é a
## geometria da câmara/oclusor.

func _ready() -> void:
	# Câmara isométrica da caverna (a mesma da ExpansaoIlha).
	var cam := Camera3D.new()
	cam.position = Vector3(10.1, 15, 10.1)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 19.0
	cam.near = 0.1
	cam.far = 100.0
	cam.current = true
	add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 0.5, 0)
	sol.shadow_enabled = false
	add_child(sol)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.6, 0.7, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	e.ambient_light_energy = 1.0
	env.environment = e
	add_child(env)
	# Oclusor: a caixa exata da caverna.
	var occ := ArrayOccluder3D.new()
	occ.vertices = PackedVector3Array([
		Vector3(-2.5, 1.0, -2.5), Vector3(8.5, 1.0, -2.5),
		Vector3(8.5, 3.5, -2.5), Vector3(-2.5, 3.5, -2.5),
		Vector3(-2.5, 1.0, -8.5), Vector3(8.5, 1.0, -8.5),
		Vector3(8.5, 3.5, -8.5), Vector3(-2.5, 3.5, -8.5),
	])
	occ.indices = PackedInt32Array([
		0, 1, 2, 0, 2, 3,
		5, 4, 7, 5, 7, 6,
		1, 5, 6, 1, 6, 2,
		4, 0, 3, 4, 3, 7,
		3, 2, 6, 3, 6, 7,
		4, 5, 1, 4, 1, 0,
	])
	var oi := OccluderInstance3D.new()
	oi.name = "OclusorTeste"
	oi.occluder = occ
	add_child(oi)
	# A caixa oclusora também é visível (cinzenta), para confirmar
	# que está no sítio certo.
	var mat_occ := StandardMaterial3D.new()
	mat_occ.albedo_color = Color(0.5, 0.5, 0.55)
	var vis := MeshInstance3D.new()
	vis.name = "CaixaOclusora"
	var bm := BoxMesh.new()
	bm.size = Vector3(11, 2.5, 6)
	vis.mesh = bm
	vis.material_override = mat_occ
	vis.position = Vector3(3.0, 2.25, -5.5)
	add_child(vis)
	# 4 cubos nas posições das malhas do interior da caverna.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.3, 0.2)
	var posicoes := [
		Vector3(3.0, 0.75, -5.5),   # piso (centro)
		Vector3(3.0, 2.25, -5.5),   # tochas (centro, aprox.)
		Vector3(3.0, 2.3, -5.5),    # chamas (centro, aprox.)
		Vector3(3.0, 2.3, -7.6),    # cristais (recompensa)
	]
	for i in range(posicoes.size()):
		var mi := MeshInstance3D.new()
		mi.name = "Interior_%d" % i
		var b := BoxMesh.new()
		b.size = Vector3(0.8, 0.8, 0.8)
		mi.mesh = b
		mi.material_override = mat
		mi.position = posicoes[i]
		add_child(mi)
	print("teste_oclusao: replica da caverna (4 cubos dentro da caixa)")
