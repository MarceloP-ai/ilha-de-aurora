extends RefCounted
## Visual da fogueira em producao, a partir das folhas do
## Marcelo (2026-12-14: "Essa sera nossa nova fogueira"):
## anel de pedras cinzentas, troncos cruzados com casca e
## aneis nas pontas, brasas no centro, chama pixel animada
## (shaders/fogueira_chama.gdshader) e faiscas/fumaca leves.
##
## Construtor partilhado: a fogueira solida e o fantasma de
## posicionamento (placement.gd) usam EXATAMENTE a mesma
## geometria -- o fantasma so troca o material pelo verde/
## vermelho translucido e nao leva particulas nem luz.
## Pedras/troncos/cinza fundidos numa malha com atlas 3x2
## (pedra/madeira/casca/brasas/aneis/cinza, extraido por
## tools/extrair_texturas_fogueira.py) = 1 draw call; brasas
## emissivas e chamas a parte para brilhar/tremeluzir.
##
## Base a y=1,0 (topo do terreno), pegada do anel ~1,74 m
## dentro da metade 0,9 da validacao; custo, calor, niveis,
## luz e save continuam em placement.gd/warmth.gd.

const REG_PEDRA := 0
const REG_MADEIRA := 1
const REG_CASCA := 2
const REG_BRASAS := 3
const REG_ANEIS := 4
const REG_CINZA := 5

const TOM := Color(0.96, 0.96, 0.94)
const TOM_MEDIO := Color(0.86, 0.86, 0.84)
const TOM_ESCURO := Color(0.74, 0.73, 0.72)

static var _malha_cache: ArrayMesh = null
static var _mat_cache: StandardMaterial3D = null
static var _mat_brasas: StandardMaterial3D = null
static var _mat_chama: ShaderMaterial = null


static func construir(parent: Node, material_fantasma: Material = null) -> Array:
	# Devolve os nos das chamas (tremeluzir em placement.gd).
	var fantasma := material_fantasma != null
	var mi := MeshInstance3D.new()
	mi.name = "FogueiraVisual"
	mi.mesh = _malha()
	if fantasma:
		mi.material_override = material_fantasma
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mi.material_override = _material()
	parent.add_child(mi)
	# Brasas emissivas no centro (disco baixo sobre a cinza).
	var brasas := MeshInstance3D.new()
	brasas.name = "Brasas"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.50
	disco.bottom_radius = 0.56
	disco.height = 0.09
	disco.radial_segments = 18
	brasas.mesh = disco
	brasas.position = Vector3(0, 1.10, 0)
	brasas.material_override = material_fantasma if fantasma else _material_brasas()
	# Disco emissivo baixo sobre a cinza: nunca projeta
	# sombra, nem na solida nem no fantasma.
	brasas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(brasas)
	# Chama pixel: 3 planos cruzados + nucleo menor.
	var chamas: Array = []
	var defs: Array = [
		[0.92, 1.12, 0.0], [0.92, 1.12, PI / 3.0], [0.92, 1.12, 2.0 * PI / 3.0],
		[0.58, 0.84, PI / 6.0],
	]
	for i in defs.size():
		var d: Array = defs[i]
		var q := MeshInstance3D.new()
		q.name = "Chama" + str(i + 1)
		var quad := QuadMesh.new()
		quad.size = Vector2(float(d[0]), float(d[1]))
		q.mesh = quad
		q.position = Vector3(0, 1.16 + float(d[1]) * 0.5, 0)
		q.rotation.y = float(d[2])
		q.material_override = material_fantasma if fantasma else _material_chama()
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(q)
		chamas.append(q)
	if not fantasma:
		parent.add_child(_particulas("Faiscas", 26, 1.7, 0.55, 1.05,
			"res://materiais/texturas/fogueira_faisca.png",
			Color(1.0, 0.72, 0.30, 0.95), 0.16, 0.30, 1.55))
		parent.add_child(_particulas("Fumaca", 12, 3.4, 0.30, 0.55,
			"res://materiais/texturas/fogueira_fumaca.png",
			Color(0.72, 0.72, 0.74, 0.30), 0.55, 1.05, 2.05))
	return chamas


static func _particulas(nome: String, amount: int, lifetime: float,
		vel_min: float, vel_max: float, textura: String,
		cor: Color, escala_min: float, escala_max: float,
		altura: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = amount
	p.lifetime = lifetime
	p.randomness = 0.5
	p.position = Vector3(0, altura, 0)
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.28
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = Vector3(0.06, 0.35, 0)
	pm.scale_min = escala_min
	pm.scale_max = escala_max
	pm.color = cor
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load(textura)
	mat.albedo_color = cor
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	return p


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.albedo_texture = load(
			"res://materiais/texturas/fogueira_atlas.png")
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.roughness = 0.95
		_mat_cache.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat_cache


static func _material_brasas() -> StandardMaterial3D:
	if _mat_brasas == null:
		_mat_brasas = StandardMaterial3D.new()
		_mat_brasas.albedo_texture = load(
			"res://materiais/texturas/fogueira_brasas.png")
		_mat_brasas.emission_enabled = true
		_mat_brasas.emission = Color(1.0, 0.45, 0.10)
		_mat_brasas.emission_texture = _mat_brasas.albedo_texture
		_mat_brasas.emission_energy_multiplier = 1.15
		_mat_brasas.roughness = 1.0
	return _mat_brasas


static func _material_chama() -> ShaderMaterial:
	if _mat_chama == null:
		_mat_chama = ShaderMaterial.new()
		_mat_chama.shader = load("res://shaders/fogueira_chama.gdshader")
		_mat_chama.set_shader_parameter("textura_chama",
			load("res://materiais/texturas/fogueira_chama.png"))
	return _mat_chama


static func _malha() -> ArrayMesh:
	if _malha_cache != null:
		return _malha_cache
	var pecas: Array = []
	# Base de cinza/terra queimada dentro e sob o anel.
	_cilindro(pecas, Vector3(0, 1.035, 0), 0.84, 0.07, TOM_MEDIO,
		Vector3.ZERO, REG_CINZA)
	# Anel de 12 pedras chunky, alturas/rumos ligeiramente
	# variados de forma deterministica, como na folha.
	for i in 12:
		var a := TAU * float(i) / 12.0
		var v := _hash(float(i))
		var r := 0.70 + (v - 0.5) * 0.05
		var h := 0.30 + v * 0.10
		_caixa(pecas, Vector3(cos(a) * r, 1.0 + h * 0.5, sin(a) * r),
			Vector3(0.34, h, 0.40), TOM if i % 3 else TOM_MEDIO,
			Vector3(0, -a + (v - 0.5) * 0.16, 0), REG_PEDRA)
	# Troncos cruzados em tenda: casca nas laterais, aneis nas
	# pontas (regiao por normal no fundir).
	for k in 4:
		var yaw := PI * 0.25 + float(k) * PI * 0.5
		_cilindro(pecas, Vector3(cos(yaw) * 0.10, 1.30, sin(yaw) * 0.10),
			0.115, 1.08, TOM, Vector3(0, -yaw, 1.18), REG_MADEIRA)
	# Um tronco deitado a frente, pontas com aneis visiveis.
	_cilindro(pecas, Vector3(0.05, 1.16, 0.42), 0.11, 0.95, TOM_MEDIO,
		Vector3(0, 0.35, PI * 0.5), REG_MADEIRA)
	# Carvoes escuros entre os troncos.
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.4
		_caixa(pecas, Vector3(cos(a) * 0.34, 1.13, sin(a) * 0.34),
			Vector3(0.20, 0.13, 0.16), TOM_ESCURO,
			Vector3(0, a * 1.7, 0), REG_CASCA)
	_malha_cache = _fundir(pecas)
	return _malha_cache


static func _hash(n: float) -> float:
	var s := sin(n * 12.9898) * 43758.5453
	return s - floor(s)


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot: Vector3, regiao: int) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor, regiao])


static func _cilindro(pecas: Array, pos: Vector3, raio: float,
		altura: float, cor: Color, rot: Vector3, regiao: int) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 12
	pecas.append([c, pos, rot, cor, regiao])


static func _fundir(pecas: Array) -> ArrayMesh:
	# Pecas fundidas numa superficie com atlas: UV pelo eixo
	# dominante da normal em coordenadas locais (continuo entre
	# pecas), mapeado para a regiao com margem anti-sangramento.
	# Troncos: faces de topo/fundo do cilindro (normal ao longo
	# do eixo local Y) usam a regiao dos aneis com UV primitiva.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for pi in range(pecas.size()):
		var peca: Array = pecas[pi]
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var regiao_peca: int = peca[4]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var uv_src: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
		for i in range(v.size()):
			var vertice: Vector3 = base_rot * v[i] + offset
			var normal: Vector3 = (base_rot * n[i]).normalized()
			verts.append(vertice)
			normals.append(normal)
			cores.append(cor)
			var regiao := regiao_peca
			var f: Vector2
			if regiao_peca == REG_MADEIRA and absf(n[i].y) > 0.85:
				# Ponta do tronco: aneis com a UV do cilindro.
				regiao = REG_ANEIS
				f = uv_src[i]
			else:
				var an := normal.abs()
				var uv_mundo: Vector2
				if an.y >= an.x and an.y >= an.z:
					uv_mundo = Vector2(vertice.x, vertice.z)
				elif an.x >= an.z:
					uv_mundo = Vector2(vertice.z, vertice.y)
				else:
					uv_mundo = Vector2(vertice.x, vertice.y)
				f = uv_mundo * 0.85
				f = Vector2(fposmod(f.x, 1.0), fposmod(f.y, 1.0))
			var margem := 0.085
			f = Vector2(margem, margem) + f * (1.0 - margem * 2.0)
			var celula := Vector2(float(regiao % 3), float(regiao / 3))
			uvs.append((celula + f) / Vector2(3.0, 2.0))
			var tv := base_rot * Vector3(
				t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida
