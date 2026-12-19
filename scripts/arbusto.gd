extends RefCounted
## Arbusto de coleta de Folhas e Galhos — produção
## (migração 2026-12-16), a partir da folha do Marcelo
## (394771_1_kxfk.png) e da textura de folha dele.
##
## Classificação: orgânico repetido -> modelo por script,
## uma malha fundida por estágio para MultiMesh.
## Medidas: 1,6 m de altura, 2,2 m de largura; Nino 2,59 m.
## Estágios: 0 cheio · 1 meio · 2 só galhos · 3 rebrote.
##
## Textura: UV contínuo em metros (escala igual em todas as
## faces, sem retalho aleatório por face) e destino em UV2.x
## (0 folha, 1 galho, 2 fruta). O shader repete dentro da
## célula do atlas, portanto não há costura de atlas nem
## esticamento dependente do tamanho da face.

const ALTURA := 1.6
const LARGURA := 2.2
const ESTAGIO_CHEIO := 0
const ESTAGIO_MEIO := 1
const ESTAGIO_GALHOS := 2
const ESTAGIO_REBROTE := 3
const ESCALA_UV := 0.62 # galho/fruta: repetições por metro
const ESCALA_UV_FOLHA := 1.35 # folha: célula a cada ~0,74 m,
# tufos da amostra a ~0,19 m, sem ler como bolas/grade

# [centro_x, centro_z, raio, altura]. Frente é +Z: tufo
# pequeno à frente, tufo médio à direita, massa central
# larga e lobos atrás — o trevo da vista de cima da folha.
const TUFOS := [
	[-0.04, -0.10, 0.80, 1.60],
	[0.10, 0.60, 0.35, 0.74],
	[0.54, 0.28, 0.50, 1.00],
	[-0.58, 0.12, 0.53, 1.06],
	[-0.36, -0.46, 0.52, 1.18],
	[0.42, -0.44, 0.50, 1.10],
]
const CAMADA := 0.12
const LADOS := 10

static var _cache := {}
static var _material: ShaderMaterial = null


static func _hash(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453
	return s - floor(s)


static func _perfil(t: float) -> float:
	# Domo largo da folha: base quase cheia, barriga baixa,
	# fechamento gradual e topo plano ainda largo.
	var pontos := [[0.0, 1.0], [0.12, 0.96], [0.35, 0.89],
		[0.60, 0.73], [0.82, 0.56], [1.0, 0.43]]
	for i in range(pontos.size() - 1):
		if t <= pontos[i + 1][0]:
			var f: float = (t - pontos[i][0]) / (pontos[i + 1][0] - pontos[i][0])
			return lerpf(pontos[i][1], pontos[i + 1][1], f)
	return 0.43


static func _escala_xz() -> float:
	var min_x := 999.0
	var max_x := -999.0
	for tufo in TUFOS:
		min_x = minf(min_x, tufo[0] - tufo[2])
		max_x = maxf(max_x, tufo[0] + tufo[2])
	return (LARGURA + 0.04) / (max_x - min_x)


class Construtor:
	var lados := 10
	var camada := 0.12
	const ESCALA_UV := 0.62
	const ESCALA_UV_FOLHA := 1.35
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var tris := {"folha": 0, "galho": 0, "fruta": 0}
	var uv_min := {"folha": Vector2(9, 9), "galho": Vector2(9, 9),
		"fruta": Vector2(9, 9)}
	var uv_max := {"folha": Vector2(-9, -9), "galho": Vector2(-9, -9),
		"fruta": Vector2(-9, -9)}
	var camadas := 0
	var deslocamento_folha := Vector2.ZERO
	var rotacao_folha := 0.0

	func _destino_id(destino: String) -> float:
		return 0.0 if destino == "folha" else (1.0 if destino == "galho" else 2.0)

	func _uv_planar(p: Vector3, normal: Vector3,
			destino := "") -> Vector2:
		# Projeção pelo eixo dominante, contínua no espaço do
		# modelo: faces vizinhas leem a mesma textura no mesmo
		# lugar e o pixel tem o mesmo tamanho em todo o arbusto.
		var n := normal.abs()
		var uv: Vector2
		if n.y >= n.x and n.y >= n.z:
			uv = Vector2(p.x, p.z)
		elif n.x >= n.z:
			uv = Vector2(p.z, p.y)
		else:
			uv = Vector2(p.x, p.y)
		if destino == "folha":
			# Contínuo em metros dentro do tufo; deslocamento
			# próprio por tufo quebra a repetição entre tufos.
			# Rotação própria por tufo: a grade de tufos da
			# amostra não alinha entre tufos vizinhos.
			return (uv * ESCALA_UV_FOLHA).rotated(rotacao_folha) \
				+ deslocamento_folha
		return uv * ESCALA_UV

	func _tri(destino: String, a: Vector3, b: Vector3, c: Vector3,
			normal: Vector3, cor: Color,
			uva := Vector2(999, 999), uvb := Vector2(999, 999),
			uvc := Vector2(999, 999)) -> void:
		if uva.x > 900.0:
			uva = _uv_planar(a, normal, destino)
			uvb = _uv_planar(b, normal, destino)
			uvc = _uv_planar(c, normal, destino)
		for uv in [uva, uvb, uvc]:
			uv_min[destino] = Vector2(minf(uv_min[destino].x, uv.x),
				minf(uv_min[destino].y, uv.y))
			uv_max[destino] = Vector2(maxf(uv_max[destino].x, uv.x),
				maxf(uv_max[destino].y, uv.y))
		var base := verts.size()
		verts.append_array([a, b, c])
		normals.append_array([normal, normal, normal])
		uvs.append_array([uva, uvb, uvc])
		var destino_uv2 := Vector2(_destino_id(destino), 1.0)
		uv2s.append_array([destino_uv2, destino_uv2, destino_uv2])
		# Alfa sempre 1: tinta nunca torna a folhagem translúcida.
		var cor_opaca := Color(cor.r, cor.g, cor.b, 1.0)
		cores.append_array([cor_opaca, cor_opaca, cor_opaca])
		indices.append_array([base, base + 1, base + 2])
		tris[destino] += 1

	func _quad(destino: String, a: Vector3, b: Vector3, c: Vector3,
			d: Vector3, normal: Vector3, cor: Color) -> void:
		_tri(destino, a, b, c, normal, cor)
		_tri(destino, a, c, d, normal, cor)

	func _anel(centro: Vector2, raio: float, y: float, rot: float,
			semente: float) -> Array[Vector3]:
		var anel: Array[Vector3] = []
		for i in lados:
			var ang := rot + float(i) * TAU / float(lados)
			# Irregularidade voxel determinística: nenhum anel é
			# um polígono perfeito, como nas vistas da folha.
			var tremida := 0.985 + 0.03 * _hash_local(
				semente * 17.0 + float(i) * 3.7)
			var dir := Vector2(cos(ang), sin(ang))
			anel.append(Vector3(centro.x + dir.x * raio * tremida, y,
				centro.y + dir.y * raio * tremida))
		return anel

	func _hash_local(n: float) -> float:
		var s := sin(n * 127.1 + 311.7) * 43758.5453
		return s - floor(s)

	func tufo(centro: Vector2, raio_base: float, altura: float,
			tinta: Color, indice: int) -> void:
		var n := maxi(4, int(round(altura / camada)))
		camadas += n
		rotacao_folha = _hash_local(float(indice) * 5.3 + 2.7) * TAU
		deslocamento_folha = Vector2(
			_hash_local(float(indice) * 13.7 + 4.1),
			_hash_local(float(indice) * 7.9 + 9.3))
		var rot := _hash_local(float(indice) * 3.3) * 0.55
		var tom := 0.97 + _hash_local(float(indice) * 7.1) * 0.06
		var aneis: Array = []
		for camada in range(n + 1):
			var t := float(camada) / float(n)
			var raio := raio_base * _perfil_local(t)
			var deriva := Vector2(
				sin(float(indice * 9)) * 0.010,
				cos(float(indice * 5)) * 0.010)
			aneis.append(_anel(centro + deriva, raio,
				0.03 + (altura - 0.03) * t,
				rot,
				float(indice * 31)))
		for camada in n:
			var t := float(camada) / float(n)
			var sombra := lerpf(0.94, 1.02, t) * tom
			var cor := Color(tinta.r * sombra, tinta.g * sombra,
				tinta.b * sombra)
			var inferior: Array = aneis[camada]
			var superior: Array = aneis[camada + 1]
			for i in lados:
				var j := (i + 1) % lados
				var meio: Vector3 = (inferior[i] + inferior[j]) * 0.5
				var normal := Vector3(meio.x - centro.x, 0,
					meio.z - centro.y).normalized()
				# Parede vertical do degrau, no anel inferior.
				_quad("folha", inferior[i], inferior[j],
					Vector3(inferior[j].x, superior[j].y, inferior[j].z),
					Vector3(inferior[i].x, superior[i].y, inferior[i].z),
					normal, cor)
				# Patamar horizontal até o anel seguinte: é este
				# ressalto que lê como camada voxel na folha.
				var y_topo: float = superior[i].y
				_quad("folha",
					Vector3(inferior[i].x, y_topo, inferior[i].z),
					Vector3(inferior[j].x, y_topo, inferior[j].z),
					superior[j], superior[i], Vector3.UP,
					Color(cor.r * 1.04, cor.g * 1.04, cor.b * 0.98))
		# Tampa plana larga.
		var topo_anel: Array = aneis[n]
		var centro_topo := Vector3(centro.x, altura, centro.y)
		var cor_topo := Color(tinta.r * 1.03 * tom,
			tinta.g * 1.03 * tom, tinta.b * 0.99 * tom)
		for i in lados:
			var j := (i + 1) % lados
			_tri("folha", centro_topo, topo_anel[i], topo_anel[j],
				Vector3.UP, cor_topo)

	func _perfil_local(t: float) -> float:
		var pontos := [[0.0, 1.0], [0.12, 0.96], [0.35, 0.95],
			[0.60, 0.83], [0.82, 0.66], [1.0, 0.47]]
		for i in range(pontos.size() - 1):
			if t <= pontos[i + 1][0]:
				var f: float = (t - pontos[i][0]) / (pontos[i + 1][0] - pontos[i][0])
				return lerpf(pontos[i][1], pontos[i + 1][1], f)
		return 0.43

	func caixa_entre(destino: String, p0: Vector3, p1: Vector3,
			esp0: float, esp1: float, cor: Color) -> void:
		var eixo := p1 - p0
		if eixo.length() < 0.001:
			eixo = Vector3.UP * esp0
			p1 = p0 + eixo
		eixo = eixo.normalized()
		var lado := eixo.cross(Vector3.UP)
		if lado.length() < 0.01:
			lado = eixo.cross(Vector3.RIGHT)
		lado = lado.normalized()
		var cima := lado.cross(eixo).normalized()
		var c0: Array[Vector3] = []
		var c1: Array[Vector3] = []
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1),
				Vector2(-1, 1)]:
			c0.append(p0 + (lado * s.x + cima * s.y) * esp0 * 0.5)
			c1.append(p1 + (lado * s.x + cima * s.y) * esp1 * 0.5)
		for i in 4:
			var j := (i + 1) % 4
			var normal := (c0[i] + c0[j] - p0 * 2.0).normalized()
			_quad(destino, c0[i], c0[j], c1[j], c1[i], normal, cor)
		_quad(destino, c1[0], c1[1], c1[2], c1[3], eixo, cor)
		_quad(destino, c0[1], c0[0], c0[3], c0[2], -eixo, cor)

	func fruta(centro: Vector3, tam: float) -> void:
		caixa_entre("fruta", centro - Vector3(0, tam * 0.5, 0),
			centro + Vector3(0, tam * 0.5, 0), tam, tam * 0.82,
			Color.WHITE)


static func _galhos(c: Construtor, escala: float, altura_max: float,
		visiveis: float) -> void:
	var cor := Color(0.96, 0.92, 0.88)
	c.caixa_entre("galho", Vector3(0, -0.02, 0),
		Vector3(0, altura_max * 0.42, 0), 0.19, 0.12, cor)
	for i in TUFOS.size():
		var tufo: Array = TUFOS[i]
		var centro := Vector2(tufo[0], tufo[1]) * escala
		var topo := Vector3(centro.x * 0.92,
			minf(float(tufo[3]), altura_max) * (0.72 + 0.28 * visiveis),
			centro.y * 0.92)
		var meio := Vector3(centro.x * 0.42, topo.y * 0.52,
			centro.y * 0.42)
		c.caixa_entre("galho", Vector3(0, altura_max * 0.20, 0),
			meio, 0.105, 0.07, cor)
		c.caixa_entre("galho", meio, topo, 0.07, 0.038, cor)
		for k in 3:
			var ang := float(i) * 1.7 + float(k) * 2.1
			var ponta := topo + Vector3(cos(ang) * 0.19,
				0.15 + 0.07 * _hash(float(i * 3 + k)), sin(ang) * 0.19)
			c.caixa_entre("galho", topo, ponta, 0.033, 0.015, cor)
	# Raízes e pontas de galho visíveis rente ao chão, como na
	# base das vistas frontal/traseira da folha.
	for i in 8:
		var ang := float(i) * TAU / 8.0 + 0.35
		var dir := Vector3(cos(ang), 0, sin(ang))
		c.caixa_entre("galho", dir * 0.12 + Vector3(0, 0.08, 0),
			dir * (0.66 + 0.14 * _hash(float(i) * 2.3)) + Vector3(0, 0.030, 0),
			0.075, 0.045, cor)


static func _folhagem(c: Construtor, escala: float, fator_altura: float,
		fator_raio: float, tinta: Color) -> void:
	for i in TUFOS.size():
		var tufo: Array = TUFOS[i]
		c.tufo(Vector2(tufo[0], tufo[1]) * escala,
			float(tufo[2]) * escala * fator_raio,
			float(tufo[3]) * fator_altura, tinta, i)


static func _frutas(c: Construtor, escala: float, quantidade: int,
		fator_altura: float) -> void:
	# Poucas, pequenas e meio enterradas na folhagem — na folha
	# são pontos laranja, não cubos salientes.
	var sitios := [
		[0, 2.25, 0.66], [1, 1.35, 0.58], [2, 0.55, 0.42],
		[2, 0.05, 0.68], [3, 2.85, 0.48], [4, 3.65, 0.55],
		[5, -0.75, 0.52], [0, 0.85, 0.82],
	]
	for i in mini(quantidade, sitios.size()):
		var sitio: Array = sitios[i]
		var tufo: Array = TUFOS[int(sitio[0])]
		var centro := Vector2(tufo[0], tufo[1]) * escala
		var altura := float(tufo[3]) * fator_altura
		var t := float(sitio[2])
		var raio := float(tufo[2]) * escala * _perfil(t) + 0.012
		var ang := float(sitio[1])
		c.fruta(Vector3(centro.x + cos(ang) * raio, altura * t,
			centro.y + sin(ang) * raio), 0.085)


static func dados(estagio: int, lod := false) -> Dictionary:
	# LOD de vegetação (2026-12-16): anéis de 6 lados e
	# camadas de 0,24 m — cerca de metade dos triângulos,
	# mesma silhueta/textura; usado além de ~28 m da câmara.
	estagio = clampi(estagio, 0, 3)
	var chave := str(estagio) + ("_lod" if lod else "")
	if _cache.has(chave):
		return _cache[chave]
	var c := Construtor.new()
	if lod:
		c.lados = 6
		c.camada = 0.24
	var escala := _escala_xz()
	match estagio:
		ESTAGIO_CHEIO:
			_galhos(c, escala, ALTURA, 0.25)
			_folhagem(c, escala, 1.0, 1.0, Color.WHITE)
			_frutas(c, escala, 8, 1.0)
		ESTAGIO_MEIO:
			_galhos(c, escala, ALTURA * 0.58, 0.35)
			_folhagem(c, escala, 0.58, 0.90, Color(0.99, 1.0, 0.99))
			_frutas(c, escala, 3, 0.58)
		ESTAGIO_GALHOS:
			_galhos(c, escala, ALTURA * 0.82, 1.0)
		ESTAGIO_REBROTE:
			_galhos(c, escala, ALTURA * 0.48, 1.0)
			_folhagem(c, escala, 0.32, 0.62, Color(1.05, 1.08, 0.82))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = c.verts
	arr[Mesh.ARRAY_NORMAL] = c.normals
	arr[Mesh.ARRAY_TEX_UV] = c.uvs
	arr[Mesh.ARRAY_TEX_UV2] = c.uv2s
	arr[Mesh.ARRAY_COLOR] = c.cores
	arr[Mesh.ARRAY_INDEX] = c.indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var resultado := {
		"malha": malha,
		"aabb": malha.get_aabb(),
		"tris": c.tris,
		"uv_min": c.uv_min,
		"uv_max": c.uv_max,
		"vertices": c.verts.size(),
		"camadas": c.camadas,
		"tufos": TUFOS.size(),
	}
	_cache[chave] = resultado
	return resultado


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(
			"res://shaders/arbusto_vento.gdshader") as Shader
		_material.set_shader_parameter("albedo_texture", load(
			"res://materiais/texturas/arbusto_atlas.png") as Texture2D)
		_material.set_shader_parameter("wind_strength", 0.7)
		_material.set_shader_parameter("wind_speed", 1.2)
		_material.set_shader_parameter("wind_amplitude", 0.05)
		_material.set_shader_parameter("altura", ALTURA)
		_material.set_shader_parameter("base_y", 0.0)
	return _material


static func construir(pai: Node3D, estagio: int,
		posicao := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Arbusto"
	mi.mesh = dados(estagio)["malha"]
	mi.material_override = material()
	mi.position = posicao
	pai.add_child(mi)
	return mi


static func construir_com_lod(pai: Node3D, estagio: int) -> Array:
	# Perto: malha cheia; longe: LOD simplificado. Faixas
	# com margem para a troca não saltar à vista.
	var perto := construir(pai, estagio)
	perto.name = "ArbustoPerto"
	perto.visibility_range_end = 28.5
	perto.visibility_range_end_margin = 0.0
	perto.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	var longe := MeshInstance3D.new()
	longe.name = "ArbustoLonge"
	longe.mesh = dados(estagio, true)["malha"]
	longe.material_override = material()
	longe.visibility_range_begin = 28.5
	longe.visibility_range_begin_margin = 0.0
	longe.visibility_range_end = 44.0
	longe.visibility_range_end_margin = 0.0
	longe.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pai.add_child(longe)
	return [perto, longe]
