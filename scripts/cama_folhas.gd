extends RefCounted
## Visual da cama de folhas em produção, a partir da folha de
## referência do Marcelo (2026-12-13: "Essa será a nova cama de
## folhas vamos substituir"): estrutura de varas de madeira com
## 4 postes, amarrações de corda em X nos cantos, travessas
## diagonais por baixo, esteira creme tecida, cobertor de uma
## folha de palmeira grande (talo central + folíolos a cair dos
## lados) e travesseiro de folha enrolada na cabeceira.
##
## Construtor partilhado: a cama sólida (resources.gd) e o
## fantasma de posicionamento (placement.gd) usam EXATAMENTE a
## mesma geometria — o fantasma só troca o material pelo verde/
## vermelho translúcido. Tudo fundido numa só malha com cor por
## vértice (1 draw call), como as palmeiras de resources.gd.
##
## Pegada ampliada para o tamanho do Nino (2026-12-13, ele
## reparou que a cama era menor que o personagem): 2,7 x 1,0 m
## para um Nino de ~2,5 m deitado, topo da esteira a 0,22 (o
## SLEEP_Y do nino.gd continua a descansar sobre ela) e
## cabeceira/travesseiro no -X local. A Cabana alargou um pouco
## para a cama continuar a caber com corredor à frente.
##
## Paleta amostrada das amostras da folha de referência.

const MADEIRA := Color(0.55, 0.38, 0.22)
const MADEIRA_ESCURA := Color(0.42, 0.28, 0.15)
const CORDA := Color(0.72, 0.55, 0.34)
const ESTEIRA := Color(0.90, 0.82, 0.64)
const ESTEIRA_ESCURA := Color(0.78, 0.68, 0.48)
const FOLHA := Color(0.38, 0.62, 0.26)
const FOLHA_CLARA := Color(0.52, 0.74, 0.34)
const FOLHA_ESCURA := Color(0.26, 0.48, 0.20)
const TALO := Color(0.30, 0.52, 0.22)

static var _malha_cache: ArrayMesh = null
static var _mat_cache: StandardMaterial3D = null


static func construir(parent: Node, material_fantasma: Material = null) -> MeshInstance3D:
	# material_fantasma != null -> fantasma de posicionamento
	# (verde/vermelho translúcido, sem sombra); null -> sólida.
	var mesh := MeshInstance3D.new()
	mesh.name = "CamaFolhasVisual"
	mesh.mesh = _malha()
	if material_fantasma != null:
		mesh.material_override = material_fantasma
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mesh.material_override = _material()
	parent.add_child(mesh)
	return mesh


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.roughness = 0.9
	return _mat_cache


static func _malha() -> ArrayMesh:
	if _malha_cache != null:
		return _malha_cache
	var pecas: Array = []
	_estrutura(pecas)
	_esteira(pecas)
	_cobertor_folha(pecas)
	_travesseiro(pecas)
	_malha_cache = _fundir(pecas)
	return _malha_cache


static func _estrutura(pecas: Array) -> void:
	# 4 postes quadrados nos cantos (cabeceira -X mais alta, como
	# na folha), varas laterais e de topo/fundo em cilindro, e
	# travessas diagonais por baixo a ligar os postes.
	for px in [-1.22, 1.22]:
		var altura := 0.52 if px < 0.0 else 0.43
		for pz in [-0.40, 0.40]:
			_caixa(pecas, Vector3(px, altura * 0.5, pz),
				Vector3(0.13, altura, 0.13), MADEIRA)
			# Amarração de corda: faixa à volta do poste + X na
			# face exterior, à altura da vara lateral.
			_caixa(pecas, Vector3(px, 0.17, pz),
				Vector3(0.135, 0.08, 0.135), CORDA)
			for s in [-1.0, 1.0]:
				_caixa(pecas, Vector3(px, 0.17, pz + signf(pz) * 0.072),
					Vector3(0.18, 0.032, 0.02), CORDA,
					Vector3(0, 0, s * 0.7))
	# Varas laterais (ao longo do X) e varas de cabeceira/pés.
	for pz in [-0.40, 0.40]:
		_vara(pecas, Vector3(0, 0.17, pz), 2.56, 0.05,
			Vector3(0, 0, PI * 0.5), MADEIRA_ESCURA)
	for px in [-1.22, 1.22]:
		_vara(pecas, Vector3(px, 0.17, 0), 0.82, 0.05,
			Vector3(PI * 0.5, 0, 0), MADEIRA_ESCURA)
	# Travessas diagonais por baixo, dos postes para o centro.
	for px in [-1.22, 1.22]:
		for pz in [-0.40, 0.40]:
			_caixa(pecas, Vector3(px * 0.72, 0.145, pz),
				Vector3(0.70, 0.055, 0.055), MADEIRA_ESCURA,
				Vector3(0, 0, -signf(px) * 0.32))


static func _esteira(pecas: Array) -> void:
	# Esteira creme tecida sobre a estrutura: topo a 0,22, a
	# mesma altura de descanso da cama antiga. Faixas alternadas
	# leem como o tecido entrançado da folha.
	_caixa(pecas, Vector3(0, 0.19, 0), Vector3(2.42, 0.06, 0.80), ESTEIRA)
	for i in range(10):
		var x := -1.08 + float(i) * 0.24
		_caixa(pecas, Vector3(x, 0.222, 0),
			Vector3(0.11, 0.006, 0.80), ESTEIRA_ESCURA)


static func _cobertor_folha(pecas: Array) -> void:
	# Folha de palmeira grande como cobertor: talo central ao
	# longo da cama e pares de folíolos inclinados a cair para
	# os lados (sem sair da pegada de 0,72 de largura).
	_vara(pecas, Vector3(0.32, 0.245, 0), 1.86, 0.028,
		Vector3(0, 0, PI * 0.5), TALO)
	for i in range(13):
		var t := float(i) / 12.0
		var x := -0.48 + t * 1.60
		# Folíolos maiores no meio da folha, menores nas pontas.
		var comp := 0.42 + 0.12 * sin(t * PI)
		for lado in [-1.0, 1.0]:
			var cor := FOLHA_CLARA if (i % 2 == 0) else FOLHA
			_caixa(pecas,
				Vector3(x + 0.05, 0.24, lado * comp * 0.36),
				Vector3(0.13, 0.03, comp), cor,
				Vector3(lado * 0.38, -lado * 0.55, 0))
			# Ponta a cair na lateral da cama.
			_caixa(pecas,
				Vector3(x + 0.15, 0.185, lado * 0.475),
				Vector3(0.08, 0.16, 0.018), FOLHA_ESCURA,
				Vector3(0, -lado * 0.55, 0))


static func _travesseiro(pecas: Array) -> void:
	# Folha enrolada na cabeceira (-X): rolo ao longo da largura,
	# tampas em espiral nas pontas e faixa de amarração.
	_vara(pecas, Vector3(-0.90, 0.30, 0), 0.68, 0.14,
		Vector3(PI * 0.5, 0, 0), FOLHA)
	for pz in [-0.345, 0.345]:
		_vara(pecas, Vector3(-0.90, 0.30, pz), 0.02, 0.09,
			Vector3(PI * 0.5, 0, 0), FOLHA_ESCURA)
		_vara(pecas, Vector3(-0.90, 0.30, pz + signf(pz) * 0.012),
			0.012, 0.05, Vector3(PI * 0.5, 0, 0), FOLHA_CLARA)
	_caixa(pecas, Vector3(-0.90, 0.30, 0),
		Vector3(0.27, 0.27, 0.06), TALO)


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor])


static func _vara(pecas: Array, pos: Vector3, comp: float,
		raio: float, rot: Vector3, cor: Color) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = comp
	c.radial_segments = 10
	pecas.append([c, pos, rot, cor])


static func _fundir(pecas: Array) -> ArrayMesh:
	# Mesmo padrão de _fundir_pecas (resources.gd): peças
	# primitivas fundidas com cor por vértice numa só malha.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		for i in range(v.size()):
			verts.append(base_rot * v[i] + offset)
			normals.append(base_rot * n[i])
			cores.append(cor)
			var tv := base_rot * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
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
