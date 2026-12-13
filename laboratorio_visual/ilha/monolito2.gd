extends Node3D
## TESTE 2 do modelo de criacao DUAS IMAGENS (laboratorio,
## 2026-12-13): folha do modelo + folha separada so de
## texturas (amostras 241 px vs 144 px do teste monolito).
## Texturas extraidas da folha 2, incl. friso de glifos e
## faixa de bronze. Producao intocada.
## Paleta: #a3a194 #8a8778 #626e6e #5f5f53 #b89254
## #799048 #5e7a3f #57743e #a17d4d #927150 #d9d1ba

const TEX := "res://laboratorio_visual/monolito2/texturas/"
var _solidos := 0


func _mat_tex(nome: String, escala_uv := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + nome + ".png")
	m.uv1_scale = escala_uv
	m.albedo_color = Color(0.88, 0.88, 0.86)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _mat_cor(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


func _caixa(pai: Node3D, pos: Vector3, tam: Vector3, mat: Material,
		rot_y := 0.0, colisor := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	pai.add_child(mi)
	if colisor:
		var corpo := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = tam
		cs.shape = forma
		corpo.add_child(cs)
		corpo.position = pos
		corpo.rotation.y = rot_y
		pai.add_child(corpo)
		_solidos += 1
	return mi


# Tronco de piramide (obelisco afunilado) com UV por face.
func _frustum(pai: Node3D, centro: Vector3, base: float, topo: float,
		altura: float, mat: Material) -> MeshInstance3D:
	var b := base / 2.0
	var t := topo / 2.0
	var y0 := 0.0
	var y1 := altura
	var cantos_b := [Vector3(-b, y0, -b), Vector3(b, y0, -b),
		Vector3(b, y0, b), Vector3(-b, y0, b)]
	var cantos_t := [Vector3(-t, y1, -t), Vector3(t, y1, -t),
		Vector3(t, y1, t), Vector3(-t, y1, t)]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in range(4):
		var j := (i + 1) % 4
		var quad := [cantos_b[i], cantos_b[j], cantos_t[j], cantos_t[i]]
		var n: Vector3 = (quad[3] - quad[0]).cross(quad[1] - quad[0]).normalized()
		var idx := [0, 1, 2, 0, 2, 3]
		var uvq := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in idx:
			verts.append(quad[k])
			norms.append(n)
			uvs.append(uvq[k])
	# topo
	var quad_t := [cantos_t[3], cantos_t[2], cantos_t[1], cantos_t[0]]
	for k in [0, 1, 2, 0, 2, 3]:
		verts.append(quad_t[k])
		norms.append(Vector3.UP)
		uvs.append(Vector2(quad_t[k].x, quad_t[k].z) + Vector2(0.5, 0.5))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = centro
	pai.add_child(mi)
	return mi


func _piramide(pai: Node3D, centro: Vector3, base: float, altura: float,
		mat: Material) -> MeshInstance3D:
	var b := base / 2.0
	var cantos := [Vector3(-b, 0, -b), Vector3(b, 0, -b),
		Vector3(b, 0, b), Vector3(-b, 0, b)]
	var apice := Vector3(0, altura, 0)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i in range(4):
		var j := (i + 1) % 4
		var tri := [cantos[i], cantos[j], apice]
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		var uvt := [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0)]
		for k in range(3):
			verts.append(tri[k])
			norms.append(n)
			uvs.append(uvt[k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = centro
	pai.add_child(mi)
	return mi


func _painel(pai: Node3D, pos: Vector3, tam: Vector2, mat: Material,
		rot_y: float, inclinacao := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = tam
	qm.material = mat
	mi.mesh = qm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.rotation.x = inclinacao
	pai.add_child(mi)
	return mi


func _trepadeira(pai: Node3D, pos: Vector3, rot_y: float, escala := 1.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + "sprite_trepadeira.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	_painel(pai, pos, Vector2(1.7, 0.7) * escala, m, rot_y)


func _escombros(pai: Node3D, centro: Vector3, n: int, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var mat := _mat_tex("tex_pedra_rachada")
	for i in range(n):
		var s := rng.randf_range(0.14, 0.42)
		var p := centro + Vector3(rng.randf_range(-1.6, 1.6), s / 2.0,
			rng.randf_range(-1.6, 1.6))
		_caixa(pai, p, Vector3(s, s * 0.75, s), mat,
			rng.randf_range(0.0, PI), false)


func _plataforma(pai: Node3D, origem: Vector3) -> float:
	# Plataforma em degraus com escadas nos 4 lados (folha:
	# vista de topo). Devolve o y do topo.
	var piso := _mat_tex("tex_piso_rachado", Vector3(3, 3, 3))
	var tijolo := _mat_tex("tex_tijolo_musgo", Vector3(3, 1, 3))
	_caixa(pai, origem + Vector3(0, 0.18, 0), Vector3(6.4, 0.36, 6.4), tijolo)
	_caixa(pai, origem + Vector3(0, 0.52, 0), Vector3(5.4, 0.34, 5.4), piso)
	_caixa(pai, origem + Vector3(0, 0.84, 0), Vector3(4.5, 0.32, 4.5), piso)
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		for degrau in range(3):
			var dist := 3.2 + 0.34 * (2 - degrau)
			var y := 0.14 + 0.28 * degrau
			var pos := origem + dir * dist + Vector3(0, y, 0)
			var tam := Vector3(1.7, 0.28, 0.38) if lado % 2 == 0 \
				else Vector3(0.38, 0.28, 1.7)
			_caixa(pai, pos, tam, piso)
		# muretas laterais da escada
		var perp := Vector3(dir.z, 0, -dir.x)
		for s in [-1.0, 1.0]:
			var pos2: Vector3 = origem + dir * 3.45 + perp * 1.0 * s + Vector3(0, 0.42, 0)
			var tam2 := Vector3(0.3, 0.85, 1.5) if lado % 2 == 0 \
				else Vector3(1.5, 0.85, 0.3)
			_caixa(pai, pos2, tam2, tijolo)
	return 1.0


func _pedestal(pai: Node3D, origem: Vector3, y_base: float) -> float:
	var tijolo := _mat_tex("tex_tijolo_pedra", Vector3(1.6, 1, 1.6))
	var glifos := _mat_tex("tex_painel_glifos")
	_caixa(pai, origem + Vector3(0, y_base + 0.16, 0),
		Vector3(2.5, 0.32, 2.5), tijolo)
	_caixa(pai, origem + Vector3(0, y_base + 0.85, 0),
		Vector3(2.0, 1.1, 2.0), tijolo)
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		_painel(pai, origem + dir * 1.02 + Vector3(0, y_base + 0.85, 0),
			Vector2(1.25, 0.95), glifos, lado * PI / 2.0)
	_caixa(pai, origem + Vector3(0, y_base + 1.52, 0),
		Vector3(2.35, 0.26, 2.35), tijolo)
	# folha 2: friso de glifos na cornija + faixa de bronze
	# na base do pedestal (detalhe da folha do modelo)
	var friso := _mat_tex("tex_friso_glifos", Vector3(2, 1, 1))
	var bronze := _mat_tex("tex_faixa_bronze", Vector3(1, 1, 1))
	for lado in range(4):
		var dir2 := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		_painel(pai, origem + dir2 * 1.19 + Vector3(0, y_base + 1.52, 0),
			Vector2(2.35, 0.22), friso, lado * PI / 2.0)
		_painel(pai, origem + dir2 * 1.26 + Vector3(0, y_base + 0.16, 0),
			Vector2(2.5, 0.2), bronze, lado * PI / 2.0)
	return y_base + 1.65


func construir_monolito(origem: Vector3, quebrado: bool) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = origem
	add_child(raiz)
	var y_topo := _plataforma(raiz, Vector3.ZERO)
	var y_ped := _pedestal(raiz, Vector3.ZERO, y_topo)
	var pedra := _mat_tex("tex_pedra_rachada")
	var glifos := _mat_tex("tex_painel_glifos")
	if not quebrado:
		_frustum(raiz, Vector3(0, y_ped, 0), 1.35, 0.88, 2.9, pedra)
		# paineis de glifos inclinados nas 4 faces do obelisco
		var inclinacao := atan2((1.35 - 0.88) / 2.0, 2.9)
		for lado in range(4):
			var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
			var meio := (1.35 + 0.88) / 4.0 + 0.02
			_painel(raiz, dir * meio + Vector3(0, y_ped + 1.45, 0),
				Vector2(0.62, 2.3), glifos, lado * PI / 2.0, -inclinacao)
		_piramide(raiz, Vector3(0, y_ped + 2.9, 0), 0.88, 0.6, pedra)
		var corpo := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(1.35, 3.5, 1.35)
		cs.shape = forma
		cs.position = Vector3(0, y_ped + 1.75, 0)
		corpo.add_child(cs)
		raiz.add_child(corpo)
		_solidos += 1
	else:
		# Variante quebrada da folha: topo partido e oco,
		# escombros grandes encostados ao pedestal.
		_frustum(raiz, Vector3(0, y_ped, 0), 1.35, 1.12, 1.05, pedra)
		var escuro := _mat_cor(Color("#58554c"))
		_caixa(raiz, Vector3(0, y_ped + 1.06, 0), Vector3(0.8, 0.06, 0.8),
			escuro, 0.0, false)
		for lado in range(4):
			var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
			var alt: float = [0.42, 0.22, 0.5, 0.3][lado]
			var tam := Vector3(1.12, alt, 0.18) if lado % 2 == 0 \
				else Vector3(0.18, alt, 1.12)
			_caixa(raiz, dir * 0.47 + Vector3(0, y_ped + 1.05 + alt / 2.0, 0),
				tam, pedra, 0.0, false)
			_painel(raiz, dir * 0.69 + Vector3(0, y_ped + 0.5, 0),
				Vector2(0.62, 0.85), glifos, lado * PI / 2.0)
		_escombros(raiz, Vector3(-1.9, y_topo, 0.6), 7, 77)
		_caixa(raiz, Vector3(-2.1, y_topo + 0.4, -0.4),
			Vector3(1.1, 0.8, 0.8), pedra, 0.5, false)
	# trepadeiras e escombros (folha: musgo a escorrer)
	_trepadeira(raiz, Vector3(0.75, y_ped - 0.5, 1.03), 0.0, 0.9)
	_trepadeira(raiz, Vector3(-1.03, y_ped - 0.9, -0.5), -PI / 2.0, 1.1)
	_trepadeira(raiz, Vector3(1.6, 0.75, 2.72), 0.0, 0.8)
	_escombros(raiz, Vector3(2.6, 0, 2.8), 6, 31)
	_escombros(raiz, Vector3(-2.8, 0, -2.4), 5, 47)
	return raiz


func _ready() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.shadow_enabled = true
	sol.light_energy = 0.95
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#bfe3ea")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dfe8dd")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	pm.material = _mat_cor(Color("#5c793f"))
	chao.mesh = pm
	add_child(chao)
	var corpo_chao := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(60, 0.2, 60)
	cs.shape = forma
	cs.position.y = -0.1
	corpo_chao.add_child(cs)
	add_child(corpo_chao)
	construir_monolito(Vector3.ZERO, false)
	construir_monolito(Vector3(11, 0, 0), true)
	var nino: Node3D = load("res://scenes/nino.tscn").instantiate()
	nino.position = Vector3(4.6, 0, 3.4)
	nino.rotation.y = -0.7
	add_child(nino)
	nino.set("_intro_lying", false)  # escala: de pe, sem intro
	var cam := Camera3D.new()
	cam.name = "CameraLab"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.0
	cam.position = Vector3(14, 13, 14)
	cam.look_at(Vector3(2.5, 2.0, 0), Vector3.UP)
	add_child(cam)
	cam.current = true


func estado() -> Dictionary:
	return {"solidos": _solidos}
