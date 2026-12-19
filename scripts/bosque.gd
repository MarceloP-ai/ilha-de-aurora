extends Node3D
## Pequeno Bosque em producao (2026-12-16, opcao B):
## anexo leste 16x24 m (x 24..40, z -24..0), escolhido
## pelo Marcelo. Classificacao pela regra de
## modelagem: repetido muitas vezes -> MultiMeshInstance3D
## (troncos, copas, arbustos, flores, rochas, troncos
## caidos, cogumelos, manchas de solo), com LOD perto/
## longe, vento so na vegetacao e colisores simples.
## Texturas extraidas da folha do Marcelo
## (399436_20_m9ja.png) para
## materiais/texturas/bosque_atlas.png 4x3; malha das
## folhas 399437_21_gj3n.png: copa redonda em blocos +
## pinheiro escalonado, sem a base quadrada e sem o
## riacho (o mapa ja tem canal com ponte). Arvores e
## arbustos sao nos coletaveis acrescentados no fim da
## lista de resources.gd (indices antigos intactos);
## estagios/coletados mexem so nas instancias MultiMesh.
## Rochas decorativas: variante C ANGULAR (afloramento
## poliedrico, triplanar continuo em rocha_comum.gd)
## desde 2026-12-16, fora dos cantos simetricos, com
## escala nao uniforme/inclinacao/enterramento proprios
## e satelites decorativos pequenos.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Rocha := preload("res://scripts/rocha_comum.gd")

const CENTRO := Vector2(32.0, -12.0)
const ANEXO := Rect2(24.0, -24.0, 16.0, 24.0)
const DESTINOS := [
	"folhagem", "casca", "casca_pinheiro", "topo_tronco",
	"grama", "terra_raizes", "rocha", "madeira_morta",
	"arbusto", "flores", "folha_caida", "cogumelo",
]
const D_FOLHAGEM := 0
const D_CASCA := 1
const D_CASCA_PINHEIRO := 2
const D_TOPO := 3
const D_GRAMA := 4
const D_TERRA := 5
const D_ROCHA := 6
const D_MADEIRA_MORTA := 7
const D_ARBUSTO := 8
const D_FLORES := 9
const D_FOLHA_CAIDA := 10
const D_COGUMELO := 11

# Layout B auditado: 10 arvores espacadas no anexo,
# clareira em (32,-14), entrada oeste a partir do
# obelisco por z~-12. Posicoes relativas ao centro
# (x, z, escala, rotacao).
const ARVORES_REDONDAS := [
	[-5.0, -8.0, 1.0, 0.4], [0.0, -9.0, 0.95, 1.7],
	[5.0, -8.0, 1.05, 2.9], [-5.0, -1.0, 0.92, 0.9],
	[5.0, 0.0, 1.0, 2.2], [0.0, 7.0, 0.95, 1.2],
]
const PINHEIROS := [
	[-6.0, -4.5, 0.95, 0.2], [6.0, -4.5, 0.9, 2.6],
	[-3.0, 3.5, 1.0, 1.1], [3.0, 3.5, 0.95, 1.9],
]
const ARBUSTOS := [
	[-6.6, -7.0, 1.0], [-2.6, -9.4, 0.9], [2.6, -9.4, 0.85],
	[6.6, -7.0, 1.0], [-6.7, 1.8, 0.9], [6.7, 2.2, 0.95],
	[-4.4, 6.4, 0.85], [4.4, 6.4, 0.9], [-1.8, -6.2, 0.75],
	[1.8, -6.2, 0.8], [-6.8, -1.8, 0.85], [6.8, -1.6, 0.8],
]
const FLORES := [
	[-1.8, -1.2], [1.9, -0.8], [-4.6, -6.4], [4.4, -6.2],
	[-6.9, -3.2], [6.9, 4.4], [-0.4, 4.8], [2.8, 6.8],
	[-3.8, 1.4], [5.8, -9.2],
]
# [x, z, escala, rotacao, inclinacao_x, inclinacao_z,
#  fator_escala_y, enterrado] — posicoes irregulares,
# sem cantos simetricos nem fileiras.
const ROCHAS := [
	# Reespalhadas 2026-12-16: a anterior punha uma C a
	# 1,15 m de um arbusto (dentro da copa) e as outras
	# em cantos quase simetricos. Agora folga >=2,28 m
	# de arvores, >=2,42 m de arbustos, >=1,6 m de
	# flores/troncos, fora da clareira e da trilha,
	# espacamento entre si muito variado (7-14 m).
	[-6.30, -10.20, 0.92, 0.5, 0.04, -0.03, 1.02, 0.08],
	[6.70, -10.60, 0.78, 1.9, -0.05, 0.04, 0.94, 0.12],
	[-6.50, 5.20, 0.86, 2.8, 0.03, 0.06, 1.06, 0.05],
	[6.60, 9.80, 0.72, 0.1, -0.04, -0.05, 0.90, 0.14],
	[-3.90, -3.60, 0.58, 1.2, 0.06, -0.02, 0.96, 0.10],
	[2.70, 1.10, 0.52, 2.4, -0.03, 0.07, 1.04, 0.07],
]
const TRONCOS_CAIDOS := [[-3.8, -0.4, 0.5], [4.0, -2.2, 2.4]]
const COGUMELOS := [
	[-4.2, -6.8, 1.4], [-4.0, -6.5, 1.0], [4.3, -6.6, 1.3],
	[4.6, -6.3, 0.95], [-5.4, 0.4, 1.2], [5.9, 1.1, 1.25],
	[-1.2, -7.8, 1.1], [1.4, 5.6, 1.05],
]
const MANCHAS_TERRA := [[0.0, -2.0, 2.6], [-4.0, -3.6, 1.5],
	[4.4, -3.8, 1.4], [0.0, 3.8, 1.6]]
const MANCHAS_FOLHA := [[-4.8, -7.2, 1.6], [5.0, -7.2, 1.5],
	[-4.2, 0.2, 1.4], [5.4, 0.8, 1.3]]


class Coletor:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var tris_destino := {}

	func quad(a: Vector3, b: Vector3, c: Vector3,
			d: Vector3, destino: int, cor: Color,
			uv_a: Vector2, uv_b: Vector2,
			uv_c: Vector2, uv_d: Vector2,
			normal_forcada := Vector3.ZERO) -> void:
		var n := normal_forcada if normal_forcada != Vector3.ZERO \
			else (b - a).cross(d - a).normalized()
		var base := verts.size()
		for p in [a, b, c, d]:
			verts.append(p)
			normals.append(n)
			uv2s.append(Vector2(float(destino), 0.0))
			cores.append(cor)
		for uv in [uv_a, uv_b, uv_c, uv_d]:
			uvs.append(uv)
		if c == d:
			# Leque (tampa/manchas): um so triangulo.
			indices.append_array(PackedInt32Array(
				[base, base + 1, base + 2]))
			tris_destino[destino] = int(
				tris_destino.get(destino, 0)) + 1
		else:
			indices.append_array(PackedInt32Array(
				[base, base + 1, base + 2,
				 base, base + 2, base + 3]))
			tris_destino[destino] = int(
				tris_destino.get(destino, 0)) + 2

	func quad_alpha(a: Vector3, b: Vector3, c: Vector3,
			d: Vector3, destino: int, alfas: Array,
			uv_a: Vector2, uv_b: Vector2,
			uv_c: Vector2, uv_d: Vector2) -> void:
		var n := (b - a).cross(d - a).normalized()
		var base := verts.size()
		var pontos := [a, b, c, d]
		for i in 4:
			verts.append(pontos[i])
			normals.append(n)
			uv2s.append(Vector2(float(destino), 0.0))
			cores.append(Color(1, 1, 1, float(alfas[i])))
		for uv in [uv_a, uv_b, uv_c, uv_d]:
			uvs.append(uv)
		if c == d:
			indices.append_array(PackedInt32Array(
				[base, base + 1, base + 2]))
			tris_destino[destino] = int(
				tris_destino.get(destino, 0)) + 1
		else:
			indices.append_array(PackedInt32Array(
				[base, base + 1, base + 2,
				 base, base + 2, base + 3]))
			tris_destino[destino] = int(
				tris_destino.get(destino, 0)) + 2

	func caixa(centro: Vector3, tam: Vector3, destino: int,
			cor: Color, rot_y := 0.0, rot_z := 0.0) -> void:
		var hx := tam.x * 0.5
		var hy := tam.y * 0.5
		var hz := tam.z * 0.5
		var basis := Basis(Vector3.UP, rot_y) * Basis(Vector3(0, 0, 1), rot_z)
		# Faces: [normal, canto, eixo_u, eixo_v] locais.
		var faces := [
			[Vector3(0, 0, 1), Vector3(-hx, -hy, hz),
				Vector3(tam.x, 0, 0), Vector3(0, tam.y, 0)],
			[Vector3(0, 0, -1), Vector3(hx, -hy, -hz),
				Vector3(-tam.x, 0, 0), Vector3(0, tam.y, 0)],
			[Vector3(1, 0, 0), Vector3(hx, -hy, hz),
				Vector3(0, 0, -tam.z), Vector3(0, tam.y, 0)],
			[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz),
				Vector3(0, 0, tam.z), Vector3(0, tam.y, 0)],
			[Vector3(0, 1, 0), Vector3(-hx, hy, hz),
				Vector3(tam.x, 0, 0), Vector3(0, 0, -tam.z)],
			[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz),
				Vector3(tam.x, 0, 0), Vector3(0, 0, tam.z)],
		]
		for face in faces:
			var canto: Vector3 = face[1]
			var eu: Vector3 = face[2]
			var ev: Vector3 = face[3]
			var p0 := centro + basis * canto
			var p1 := centro + basis * (canto + eu)
			var p2 := centro + basis * (canto + eu + ev)
			var p3 := centro + basis * (canto + ev)
			quad(p0, p1, p2, p3, destino, cor,
				Vector2(0, 0), Vector2(eu.length(), 0),
				Vector2(eu.length(), ev.length()),
				Vector2(0, ev.length()))

	func cilindro(centro: Vector3, raio_base: float,
			raio_topo: float, altura: float, lados: int,
			destino: int, cor: Color,
			destino_topo := -1, uv_motivo := false) -> void:
		var y0 := centro.y - altura * 0.5
		var y1 := centro.y + altura * 0.5
		for i in lados:
			var a0 := TAU * float(i) / float(lados)
			var a1 := TAU * float(i + 1) / float(lados)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var arco := TAU * raio_base / float(lados)
			quad(Vector3(centro.x, y0, centro.z)
					+ d0 * raio_base,
				Vector3(centro.x, y1, centro.z)
					+ d0 * raio_topo,
				Vector3(centro.x, y1, centro.z)
					+ d1 * raio_topo,
				Vector3(centro.x, y0, centro.z)
					+ d1 * raio_base,
				destino, cor,
				Vector2(float(i) / lados, 0) if uv_motivo
					else Vector2(arco * i, 0),
				Vector2(float(i) / lados, 1) if uv_motivo
					else Vector2(arco * i, altura),
				Vector2(float(i + 1) / lados, 1) if uv_motivo
					else Vector2(arco * (i + 1), altura),
				Vector2(float(i + 1) / lados, 0) if uv_motivo
					else Vector2(arco * (i + 1), 0))
		if destino_topo >= 0:
			# Tampas em leque (topo e base), UV radial
			# 0..1 de motivo: sem extremidade aberta.
			for tampa in [[y1, raio_topo, 1.0],
					[y0, raio_base, -1.0]]:
				var cy: float = tampa[0]
				var raio: float = tampa[1]
				var sinal: float = tampa[2]
				if raio <= 0.01:
					continue
				var centro_tampa := Vector3(centro.x, cy, centro.z)
				for i in lados:
					var a0 := TAU * float(i) / float(lados)
					var a1 := TAU * float(i + 1) / float(lados)
					var p0 := centro_tampa + Vector3(
						cos(a0), 0, sin(a0)) * raio
					var p1 := centro_tampa + Vector3(
						cos(a1), 0, sin(a1)) * raio
					var pa := p1 if sinal > 0.0 else p0
					var pb := p0 if sinal > 0.0 else p1
					quad(centro_tampa, pa, pb, pb, destino_topo,
						cor, Vector2(0.5, 0.5),
						Vector2(0.5 + cos(a1) * 0.48,
							0.5 + sin(a1) * 0.48),
						Vector2(0.5 + cos(a0) * 0.48,
							0.5 + sin(a0) * 0.48),
						Vector2(0.5 + cos(a0) * 0.48,
							0.5 + sin(a0) * 0.48))

	func esfera(centro: Vector3, raio: Vector3, destino: int,
			cor: Color, segmentos := 8, aneis := 5,
			uv_motivo := false) -> void:
		# Aneis internos + leques nos polos (sem degenerados).
		var arco := TAU * raio.x / float(segmentos)
		var altura := PI * raio.y / float(aneis)
		for j in range(1, aneis - 1):
			var v0 := PI * float(j) / float(aneis)
			var v1 := PI * float(j + 1) / float(aneis)
			for i in segmentos:
				var u0 := TAU * float(i) / float(segmentos)
				var u1 := TAU * float(i + 1) \
					/ float(segmentos)
				var p00 := centro + Vector3(
					sin(v0) * cos(u0) * raio.x,
					cos(v0) * raio.y,
					sin(v0) * sin(u0) * raio.z)
				var p10 := centro + Vector3(
					sin(v0) * cos(u1) * raio.x,
					cos(v0) * raio.y,
					sin(v0) * sin(u1) * raio.z)
				var p11 := centro + Vector3(
					sin(v1) * cos(u1) * raio.x,
					cos(v1) * raio.y,
					sin(v1) * sin(u1) * raio.z)
				var p01 := centro + Vector3(
					sin(v1) * cos(u0) * raio.x,
					cos(v1) * raio.y,
					sin(v1) * sin(u0) * raio.z)
				quad(p00, p10, p11, p01, destino, cor,
					Vector2(float(i) / segmentos,
						float(j) / aneis) if uv_motivo
						else Vector2(arco * i, altura * j),
					Vector2(float(i + 1) / segmentos,
						float(j) / aneis) if uv_motivo
						else Vector2(arco * (i + 1), altura * j),
					Vector2(float(i + 1) / segmentos,
						float(j + 1) / aneis) if uv_motivo
						else Vector2(arco * (i + 1),
							altura * (j + 1)),
					Vector2(float(i) / segmentos,
						float(j + 1) / aneis) if uv_motivo
						else Vector2(arco * i, altura * (j + 1)))
		for polo in [1.0, -1.0]:
			var v := PI / float(aneis) if polo > 0.0 \
				else PI - PI / float(aneis)
			var topo := centro + Vector3(0, polo * raio.y, 0)
			for i in segmentos:
				var u0 := TAU * float(i) / float(segmentos)
				var u1 := TAU * float(i + 1) \
					/ float(segmentos)
				var p0 := centro + Vector3(
					sin(v) * cos(u0) * raio.x,
					cos(v) * raio.y,
					sin(v) * sin(u0) * raio.z)
				var p1 := centro + Vector3(
					sin(v) * cos(u1) * raio.x,
					cos(v) * raio.y,
					sin(v) * sin(u1) * raio.z)
				if polo > 0.0:
					quad(topo, p1, p0, p0, destino, cor,
						Vector2(float(i) / segmentos, 0)
							if uv_motivo else Vector2(arco * i, 0),
						Vector2(float(i + 1) / segmentos,
							1.0 / aneis) if uv_motivo
							else Vector2(arco * (i + 1), altura),
						Vector2(float(i) / segmentos,
							1.0 / aneis) if uv_motivo
							else Vector2(arco * i, altura),
						Vector2(float(i) / segmentos,
							1.0 / aneis) if uv_motivo
							else Vector2(arco * i, altura))
				else:
					quad(topo, p0, p1, p1, destino, cor,
						Vector2(float(i) / segmentos, 1)
							if uv_motivo
							else Vector2(arco * i, PI * raio.y),
						Vector2(float(i) / segmentos,
							1.0 - 1.0 / aneis) if uv_motivo
							else Vector2(arco * i,
								PI * raio.y - altura),
						Vector2(float(i + 1) / segmentos,
							1.0 - 1.0 / aneis) if uv_motivo
							else Vector2(arco * (i + 1),
								PI * raio.y - altura),
						Vector2(float(i + 1) / segmentos, 1)
							if uv_motivo else Vector2(
								arco * (i + 1), PI * raio.y))

	func malha() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
		arr[Mesh.ARRAY_COLOR] = cores
		arr[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	func tris() -> int:
		return indices.size() / 3


static var _atlas: Texture2D
static var _shader: Shader

var _info := {}
var _grupos := {}
var _transforms_base := {}
var _corpos_arvores: Array = []
var _corpos_arbustos: Array = []


static func _material(uv_escala: float, vento: float,
		altura: float, base_y: float) -> ShaderMaterial:
	if _atlas == null:
		_atlas = load(
			"res://materiais/texturas/bosque_atlas.png")
		_shader = load(
			"res://shaders/bosque_vento.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("albedo_texture", _atlas)
	mat.set_shader_parameter("uv_escala", uv_escala)
	mat.set_shader_parameter("vento_forca", vento)
	mat.set_shader_parameter("altura", altura)
	mat.set_shader_parameter("base_y", base_y)
	return mat


# ---------- malhas por tipo (origem no solo) ----------

static func _tronco_redondo(longe := false) -> Coletor:
	var c := Coletor.new()
	var lados := 6 if longe else 9
	c.cilindro(Vector3(0, 1.35, 0), 0.34, 0.24, 2.7, lados,
		D_CASCA, Color.WHITE)
	# Raizes baixas em cruz.
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.4
		c.caixa(Vector3(cos(ang) * 0.36, 0.11, sin(ang) * 0.36),
			Vector3(0.58, 0.24, 0.26), D_CASCA,
			Color(0.92, 0.9, 0.88), -ang)
	# Galhos para a copa.
	if not longe:
		for i in 3:
			var ang := TAU * float(i) / 3.0 + 0.8
			c.caixa(Vector3(cos(ang) * 0.42, 2.82,
					sin(ang) * 0.42),
				Vector3(0.85, 0.18, 0.18), D_CASCA,
				Color(0.95, 0.93, 0.9), -ang, 0.55)
	return c


static func _copa_redonda(longe := false) -> Coletor:
	var c := Coletor.new()
	if longe:
		# Mesma silhueta da copa perto (topo 5,45 m):
		# sem encolher no salto de LOD.
		c.caixa(Vector3(0, 4.0, 0), Vector3(2.9, 2.9, 2.9),
			D_FOLHAGEM, Color.WHITE)
		return c
	# Blocos escalonados como na folha de malha.
	var blocos := [
		[Vector3(0, 3.45, 0), Vector3(2.7, 1.4, 2.7), 1.04],
		[Vector3(-0.75, 4.3, 0.45), Vector3(1.65, 1.2, 1.65), 1.08],
		[Vector3(0.85, 4.2, -0.5), Vector3(1.5, 1.1, 1.5), 1.0],
		[Vector3(0.1, 4.95, 0.1), Vector3(1.3, 1.0, 1.3), 1.1],
		[Vector3(-1.2, 3.0, -0.8), Vector3(1.05, 0.9, 1.05), 0.96],
		[Vector3(1.25, 3.1, 0.85), Vector3(1.0, 0.85, 1.0), 1.0],
	]
	for i in blocos.size():
		var b: Array = blocos[i]
		var tom: float = b[2]
		c.caixa(b[0], b[1], D_FOLHAGEM,
			Color(tom, tom, tom * 0.98), float(i) * 0.13)
	return c


static func _tronco_pinheiro(longe := false) -> Coletor:
	var c := Coletor.new()
	c.cilindro(Vector3(0, 1.1, 0), 0.3, 0.2, 2.2,
		6 if longe else 9, D_CASCA_PINHEIRO, Color.WHITE)
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.2
		c.caixa(Vector3(cos(ang) * 0.33, 0.1, sin(ang) * 0.33),
			Vector3(0.52, 0.22, 0.24), D_CASCA_PINHEIRO,
			Color(0.92, 0.9, 0.88), -ang)
	return c


static func _copa_pinheiro(longe := false) -> Coletor:
	var c := Coletor.new()
	var camadas := 3 if longe else 5
	for i in camadas:
		var t := float(i) / float(maxi(camadas - 1, 1))
		var largura := lerpf(2.2, 0.75, t)
		var y := lerpf(2.35, 5.0, t)
		var tom := lerpf(0.98, 1.1, t)
		c.caixa(Vector3(0, y, 0),
			Vector3(largura, 0.95, largura), D_FOLHAGEM,
			Color(tom * 0.9, tom, tom * 0.88),
			float(i) * 0.22)
	c.caixa(Vector3(0, 5.65, 0), Vector3(0.5, 0.7, 0.5),
		D_FOLHAGEM, Color(1.0, 1.1, 0.98), 0.3)
	return c


static func _arbusto(longe := false) -> Coletor:
	var c := Coletor.new()
	if longe:
		c.caixa(Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.5),
			D_ARBUSTO, Color.WHITE)
		return c
	var tufos := [
		[Vector3(0, 0.62, 0), Vector3(1.55, 1.15, 1.55), 1.0],
		[Vector3(-0.55, 0.42, 0.4), Vector3(0.95, 0.8, 0.95), 0.9],
		[Vector3(0.6, 0.48, -0.35), Vector3(1.0, 0.85, 1.0), 1.06],
		[Vector3(0.05, 1.12, 0.05), Vector3(0.95, 0.7, 0.95), 1.1],
	]
	for i in tufos.size():
		var t: Array = tufos[i]
		var tom: float = t[2]
		c.caixa(t[0], t[1], D_ARBUSTO,
			Color(tom, tom, tom), float(i) * 0.31)
	return c


static func _flores(longe := false) -> Coletor:
	var c := Coletor.new()
	c.caixa(Vector3(0, 0.13, 0), Vector3(1.3, 0.28, 1.3),
		D_GRAMA, Color.WHITE, 0.2)
	if longe:
		c.caixa(Vector3(0, 0.36, 0), Vector3(0.9, 0.3, 0.9),
			D_FLORES, Color.WHITE, 0.5)
		return c
	# Cabecas individuais coloridas: a textura de flores
	# e maioritariamente grama e lia como bolinha verde.
	var cabecas := [
		[Vector3(-0.42, 0.44, 0.3), Color(1.5, 1.15, 0.35)],
		[Vector3(0.1, 0.54, -0.25), Color(1.45, 1.4, 1.3)],
		[Vector3(0.48, 0.42, 0.35), Color(1.5, 0.55, 0.45)],
		[Vector3(-0.15, 0.4, -0.5), Color(1.5, 1.15, 0.35)],
		[Vector3(0.35, 0.6, 0.02), Color(1.45, 1.4, 1.3)],
	]
	for item in cabecas:
		var pos: Vector3 = item[0]
		c.cilindro(Vector3(pos.x, pos.y * 0.55, pos.z),
			0.035, 0.03, pos.y * 0.9, 5, D_GRAMA,
			Color(0.85, 0.95, 0.8))
		c.esfera(pos, Vector3(0.18, 0.14, 0.18), D_TOPO,
			item[1], 6, 3, true)
	return c


# Rochas decorativas usam Rocha.malha("c", longe) +
# Rocha.material("c") (variante C triplanar), montadas em
# montar() fora dos grupos do atlas do bosque.


static func _tronco_caido() -> Coletor:
	var c := Coletor.new()
	# Cilindro deitado: constroi em pe e roda os vertices.
	var tmp := Coletor.new()
	tmp.cilindro(Vector3.ZERO, 0.34, 0.3, 2.6, 9,
		D_MADEIRA_MORTA, Color.WHITE, D_TOPO)
	var basis := Basis(Vector3(0, 0, 1), PI * 0.5)
	for i in tmp.verts.size():
		tmp.verts[i] = basis * tmp.verts[i] \
			+ Vector3(0, 0.32, 0)
		tmp.normals[i] = basis * tmp.normals[i]
	c.verts = tmp.verts
	c.normals = tmp.normals
	c.uvs = tmp.uvs
	c.uv2s = tmp.uv2s
	c.cores = tmp.cores
	c.indices = tmp.indices
	c.tris_destino = tmp.tris_destino
	# Toco de galho e musgo de folhagem por cima.
	c.cilindro(Vector3(0.5, 0.62, 0.1), 0.11, 0.08, 0.5, 7,
		D_MADEIRA_MORTA, Color(0.95, 0.93, 0.9), D_TOPO)
	c.esfera(Vector3(-0.55, 0.56, 0), Vector3(0.5, 0.16, 0.34),
		D_FOLHAGEM, Color(0.82, 0.94, 0.8), 8, 4)
	return c


static func _cogumelo() -> Coletor:
	var c := Coletor.new()
	c.cilindro(Vector3(0, 0.17, 0), 0.11, 0.085, 0.34, 8,
		D_MADEIRA_MORTA, Color(1.35, 1.22, 1.02))
	c.cilindro(Vector3(0, 0.44, 0), 0.3, 0.07, 0.26, 10,
		D_COGUMELO, Color.WHITE, D_COGUMELO, true)
	return c


static func _altura_custom(altura_custom: Callable,
		x: float, z: float) -> float:
	if altura_custom.is_valid():
		return float(altura_custom.call(x, z))
	return Terreno.altura_terreno(x, z)


static func _mancha(centro: Vector2, raio: float,
		destino: int, altura_custom := Callable()) -> Coletor:
	# Disco com anel interno seguindo o terreno e borda
	# translucida: sem circulo duro nem chordas a cortar
	# a encosta entre centro e rim.
	var c := Coletor.new()
	var lados := 16
	var aneis := [[0.0, 0.96], [0.55, 0.92], [1.0, 0.0]]
	var pontos: Array = []
	for anel in aneis:
		var fila: Array = []
		for i in lados:
			var ang := TAU * float(i) / float(lados)
			var r := raio * float(anel[0])
			var x := centro.x + cos(ang) * r
			var z := centro.y + sin(ang) * r
			fila.append([Vector3(x, _altura_custom(
				altura_custom, x, z) + 0.04, z),
				Vector2(cos(ang) * r, sin(ang) * r),
				float(anel[1])])
		pontos.append(fila)
	for j in range(aneis.size() - 1):
		for i in lados:
			var i1 := (i + 1) % lados
			var a: Array = pontos[j][i]
			var b: Array = pontos[j][i1]
			var cc: Array = pontos[j + 1][i1]
			var d: Array = pontos[j + 1][i]
			if j == 0:
				c.quad_alpha(a[0], cc[0], d[0], d[0], destino,
					[a[2], cc[2], d[2], d[2]],
					a[1], cc[1], d[1], d[1])
			else:
				c.quad_alpha(a[0], b[0], cc[0], d[0], destino,
					[a[2], b[2], cc[2], d[2]],
					a[1], b[1], cc[1], d[1])
	return c


# ---------- montagem MultiMesh + LOD + colisores ----------

static func _multimesh(pai: Node3D, nome: String,
		coletor: Coletor, material: Material,
		transforms: Array, longe: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = coletor.malha()
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i][0])
		mm.set_instance_color(i, transforms[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	var caixa := AABB()
	var primeiro := true
	for t in transforms:
		var local: AABB = mm.mesh.get_aabb()
		var global := (t[0] as Transform3D) * local
		caixa = global if primeiro else caixa.merge(global)
		primeiro = false
	mmi.custom_aabb = caixa.grow(0.3)
	mmi.material_override = material
	mmi.set_meta("tris_destino", coletor.tris_destino)
	mmi.set_meta("tris_instancia", coletor.tris())
	if longe:
		mmi.visibility_range_begin = 28.5
		mmi.visibility_range_begin_margin = 0.0
		mmi.visibility_range_end = 46.0
		mmi.visibility_range_end_margin = 0.0
	else:
		mmi.visibility_range_end = 28.5
		mmi.visibility_range_end_margin = 0.0
	mmi.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pai.add_child(mmi)
	return mmi


static func _multimesh_malha(pai: Node3D, nome: String,
		malha: Mesh, material: Material,
		transforms: Array, longe: bool) -> MultiMeshInstance3D:
	# Grupo MultiMesh com malha pronta (rochas C): mesmos
	# LOD/AABB/metadados dos grupos do bosque.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i][0])
		mm.set_instance_color(i, transforms[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	var caixa := AABB()
	var primeiro := true
	for t in transforms:
		var global := (t[0] as Transform3D) * malha.get_aabb()
		caixa = global if primeiro else caixa.merge(global)
		primeiro = false
	mmi.custom_aabb = caixa.grow(0.3)
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.set_meta("tris_destino", {})
	mmi.set_meta("tris_instancia", Rocha.tris(malha))
	if longe:
		mmi.visibility_range_begin = 28.5
		mmi.visibility_range_begin_margin = 0.0
		mmi.visibility_range_end = 46.0
		mmi.visibility_range_end_margin = 0.0
	else:
		mmi.visibility_range_end = 28.5
		mmi.visibility_range_end_margin = 0.0
	mmi.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pai.add_child(mmi)
	return mmi


static func _transforms(lista: Array, centro: Vector2,
		afundar: float, com_escala: bool,
		altura_custom := Callable()) -> Array:
	var saida: Array = []
	for i in lista.size():
		var item: Array = lista[i]
		var x := centro.x + float(item[0])
		var z := centro.y + float(item[1])
		var escala := float(item[2]) if com_escala \
			and item.size() > 2 else 1.0
		var rot := float(item[3]) if item.size() > 3 \
			else (float(item[2]) if not com_escala
				and item.size() > 2 else float(i) * 0.83)
		var y := _altura_custom(altura_custom, x, z) - afundar
		var basis := Basis(Vector3.UP, rot) \
			.scaled(Vector3.ONE * escala)
		var tom := 0.96 + 0.06 * fposmod(
			sin(float(i) * 12.9898) * 43758.5453, 1.0)
		saida.append([Transform3D(basis, Vector3(x, y, z)),
			Color(tom, tom, tom)])
	return saida


static func _colisor(pai: Node3D, forma: Shape3D,
		posicao: Vector3, rot_y := 0.0) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = forma
	corpo.add_child(col)
	corpo.position = posicao
	corpo.rotation.y = rot_y
	pai.add_child(corpo)
	return corpo



static func _transforms_rochas(centro: Vector2) -> Array:
	# C angular com escala nao uniforme, inclinacao e
	# enterramento por instancia (ROCHAS). Fator 0,78:
	# topo ~2,06 m * escala * 0,78 legivel sem tapar a
	# trilha. Base coluna a coluna (sem Basis.scaled
	# nao uniforme a misturar eixos).
	var saida: Array = []
	for i in ROCHAS.size():
		var item: Array = ROCHAS[i]
		var x := centro.x + float(item[0])
		var z := centro.y + float(item[1])
		var esc := float(item[2]) * 0.78
		var escala := Vector3(esc,
			esc * float(item[6]), esc * 0.94)
		var rot := Basis(Vector3.UP, float(item[3])) \
			* Basis(Vector3.RIGHT, float(item[4])) \
			* Basis(Vector3(0, 0, 1), float(item[5]))
		var basis := Basis(rot.x * escala.x,
			rot.y * escala.y, rot.z * escala.z)
		var y := Terreno.altura_terreno(x, z) \
			- 0.06 - float(item[7])
		var tom := 0.94 + 0.08 * fposmod(
			sin(float(i) * 12.9898) * 43758.5453, 1.0)
		saida.append([Transform3D(basis, Vector3(x, y, z)),
			Color(tom, tom, tom * 1.01)])
	return saida


static func _transforms_satelites_rochas(
		centro: Vector2) -> Array:
	# Um fragmento decorativo junto a cada rocha C,
	# validado contra arvores, arbustos, rochas, clareira,
	# trilha de entrada e limites do anexo. Sem colisor.
	var ocupados: Array = []
	for lista in [ARVORES_REDONDAS, PINHEIROS]:
		for item in lista:
			ocupados.append([centro + Vector2(item[0],
				item[1]), 1.45])
	for item in ARBUSTOS:
		# Fragmento fora da copa do arbusto (raio ~1,0).
		ocupados.append([centro + Vector2(item[0],
			item[1]), 1.40])
	for item in ROCHAS:
		ocupados.append([centro + Vector2(item[0],
			item[1]), 0.95])
	var saida: Array = []
	var aceites: Array = []
	for i in ROCHAS.size():
		var dono := centro + Vector2(ROCHAS[i][0],
			ROCHAS[i][1])
		for tentativa in range(24):
			var v: float = sin(float(i) * 12.9898
				+ float(tentativa) * 78.233) * 43758.5453
			var ang: float = (v - floor(v)) * TAU
			var dist := 0.92 + fposmod(v * 7.0, 1.0) * 0.35
			var pos := dono + Vector2(cos(ang),
				sin(ang)) * dist
			if pos.x < 25.3 or pos.x > 38.7 \
					or pos.y < -22.7 or pos.y > -1.3:
				continue
			if pos.distance_to(Vector2(32, -14)) < 2.3:
				continue
			if pos.x < 29.0 and absf(pos.y + 12.0) < 1.3:
				continue
			var livre := true
			for ocupado in ocupados:
				var minimo: float = ocupado[1]
				if (ocupado[0] as Vector2) == dono:
					minimo = 0.82
				if pos.distance_to(ocupado[0]) < minimo:
					livre = false
					break
			if livre:
				for aceite in aceites:
					if pos.distance_to(aceite) < 0.72:
						livre = false
						break
			if not livre:
				continue
			aceites.append(pos)
			var esc := 0.38 + fposmod(v * 13.0, 1.0) * 0.18
			var escala := Vector3(esc, esc * 0.82, esc * 0.94)
			var rot := Basis(Vector3.UP, ang * 1.7) \
				* Basis(Vector3.RIGHT, 0.12) \
				* Basis(Vector3(0, 0, 1), -0.09)
			var basis := Basis(rot.x * escala.x,
				rot.y * escala.y, rot.z * escala.z)
			var y := Terreno.altura_terreno(pos.x, pos.y) + 0.14
			saida.append([Transform3D(basis,
				Vector3(pos.x, y, pos.y)),
				Color(0.97, 0.97, 0.98)])
			break
	return saida


func montar() -> Dictionary:
	# Monta o bosque neste no (main.gd cria-o antes dos
	# recursos, que registam arvores/arbustos coletaveis).
	name = "Bosque"
	var raiz: Node3D = self
	var centro := CENTRO
	var layout := {}
	var altura_custom := Callable()
	var mat_casca := _material(0.5, 0.0, 1.0, 0.0)
	var mat_copa := _material(0.42, 0.55, 3.2, 2.4)
	var mat_arbusto := _material(0.5, 0.45, 1.2, 0.0)
	var mat_solo := _material(0.35, 0.0, 1.0, 0.0)
	var mat_motivo := _material(1.0, 0.0, 1.0, 0.0)

	var t_redondas := _transforms(
		layout.get("redondas", ARVORES_REDONDAS), centro,
		0.06, true, altura_custom)
	var t_pinheiros := _transforms(
		layout.get("pinheiros", PINHEIROS), centro,
		0.06, true, altura_custom)
	var t_arbustos := _transforms(
		layout.get("arbustos", ARBUSTOS), centro, 0.05, true,
		altura_custom)
	var t_flores := _transforms(
		layout.get("flores", FLORES), centro, 0.04, false,
		altura_custom)
	var t_rochas := _transforms_rochas(centro)
	var t_satelites := _transforms_satelites_rochas(centro)
	var t_caidos := _transforms(
		layout.get("caidos", TRONCOS_CAIDOS), centro,
		0.03, false, altura_custom)
	var t_cogumelos := _transforms(
		layout.get("cogumelos", COGUMELOS), centro,
		0.02, true, altura_custom)

	var grupos := [
		["TroncosRedondos", _tronco_redondo(), mat_casca,
			t_redondas, false],
		["CopasRedondas", _copa_redonda(), mat_copa,
			t_redondas, false],
		["TroncosPinheiros", _tronco_pinheiro(), mat_casca,
			t_pinheiros, false],
		["CopasPinheiros", _copa_pinheiro(), mat_copa,
			t_pinheiros, false],
		["Arbustos", _arbusto(), mat_arbusto, t_arbustos,
			false],
		["Flores", _flores(), mat_arbusto, t_flores, false],
		["TroncosCaidos", _tronco_caido(), mat_casca,
			t_caidos, false],
		["Cogumelos", _cogumelo(), mat_motivo, t_cogumelos,
			false],
		["TroncosRedondosLonge", _tronco_redondo(true),
			mat_casca, t_redondas, true],
		["CopasRedondasLonge", _copa_redonda(true), mat_copa,
			t_redondas, true],
		["TroncosPinheirosLonge", _tronco_pinheiro(true),
			mat_casca, t_pinheiros, true],
		["CopasPinheirosLonge", _copa_pinheiro(true),
			mat_copa, t_pinheiros, true],
		["ArbustosLonge", _arbusto(true), mat_arbusto,
			t_arbustos, true],
		["FloresLonge", _flores(true), mat_arbusto, t_flores, true],
		["TroncosCaidosLonge", _tronco_caido(), mat_casca,
			t_caidos, true],
		["CogumelosLonge", _cogumelo(), mat_motivo,
			t_cogumelos, true],
	]
	var instancias: Array = []
	for g in grupos:
		var mmi := _multimesh(raiz, g[0], g[1], g[2],
			g[3], g[4])
		instancias.append(mmi)
		_grupos[g[0]] = mmi
		_transforms_base[g[0]] = g[3]
	for longe in [false, true]:
		var nome_rocha := "RochasLonge" if longe else "Rochas"
		var mmi_rocha := _multimesh_malha(raiz, nome_rocha,
			Rocha.malha("c", longe), Rocha.material("c", 0),
			t_rochas, longe)
		instancias.append(mmi_rocha)
		_grupos[nome_rocha] = mmi_rocha
		_transforms_base[nome_rocha] = t_rochas
		var nome_sat := "RochasSatelitesLonge" if longe \
			else "RochasSatelites"
		var mmi_sat := _multimesh_malha(raiz, nome_sat,
			Rocha.malha("fragmento", false),
			Rocha.material("pedrinha", 0), t_satelites, longe)
		instancias.append(mmi_sat)
		_grupos[nome_sat] = mmi_sat
		_transforms_base[nome_sat] = t_satelites

	# Manchas de solo seguindo o terreno (malha unica).
	for manchas in [[layout.get("manchas_terra", MANCHAS_TERRA),
				D_TERRA, "ManchasTerra"],
			[layout.get("manchas_folha", MANCHAS_FOLHA),
				D_FOLHA_CAIDA, "ManchasFolha"]]:
		var coletor := Coletor.new()
		for m in manchas[0]:
			var parte := _mancha(
				centro + Vector2(m[0], m[1]), float(m[2]),
				int(manchas[1]), altura_custom)
			var base := coletor.verts.size()
			coletor.verts.append_array(parte.verts)
			coletor.normals.append_array(parte.normals)
			coletor.uvs.append_array(parte.uvs)
			coletor.uv2s.append_array(parte.uv2s)
			coletor.cores.append_array(parte.cores)
			for idx in parte.indices:
				coletor.indices.append(base + idx)
			for d in parte.tris_destino:
				coletor.tris_destino[d] = int(
					coletor.tris_destino.get(d, 0)) \
					+ int(parte.tris_destino[d])
		var mi := MeshInstance3D.new()
		mi.name = manchas[2]
		mi.mesh = coletor.malha()
		mi.material_override = mat_solo
		mi.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 46.0
		mi.visibility_range_end_margin = 0.0
		mi.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		mi.set_meta("tris_destino", coletor.tris_destino)
		mi.set_meta("tris_instancia", coletor.tris())
		raiz.add_child(mi)
		instancias.append(mi)

	# Colisores: troncos, arbustos coletaveis, rochas e
	# troncos caidos. Corpos de arvores/arbustos ficam
	# registados para resources.gd os desligar ao coletar.
	var colisores := 0
	_corpos_arvores.clear()
	for t in t_redondas + t_pinheiros:
		var origem: Vector3 = t[0].origin
		var escala: float = (t[0] as Transform3D).basis.x.length()
		var forma := CylinderShape3D.new()
		forma.radius = 0.36 * escala
		forma.height = 2.8 * escala
		_corpos_arvores.append(_colisor(raiz, forma,
			origem + Vector3(0, 1.4 * escala, 0)))
		colisores += 1
	_corpos_arbustos.clear()
	for t in t_arbustos:
		var origem_a: Vector3 = t[0].origin
		var escala_a: float = \
			(t[0] as Transform3D).basis.x.length()
		var forma_a := CylinderShape3D.new()
		forma_a.radius = 0.55 * escala_a
		forma_a.height = 1.1 * escala_a
		_corpos_arbustos.append(_colisor(raiz, forma_a,
			origem_a + Vector3(0, 0.55 * escala_a, 0)))
		colisores += 1
	for t in t_rochas:
		var origem: Vector3 = t[0].origin
		var escala: float = (t[0] as Transform3D).basis.x.length()
		var forma := SphereShape3D.new()
		# escala ja inclui o 0,78 da variante C angular.
		forma.radius = 0.95 * escala
		_colisor(raiz, forma,
			origem + Vector3(0, 0.62 * escala, 0))
		colisores += 1
	var lista_caidos: Array = layout.get("caidos", TRONCOS_CAIDOS)
	for i in lista_caidos.size():
		var t: Array = t_caidos[i]
		var origem: Vector3 = t[0].origin
		var forma := CapsuleShape3D.new()
		forma.radius = 0.34
		forma.height = 2.6
		var corpo := StaticBody3D.new()
		var col := CollisionShape3D.new()
		col.shape = forma
		col.rotation.z = PI * 0.5
		corpo.add_child(col)
		corpo.position = origem + Vector3(0, 0.34, 0)
		corpo.rotation.y = float(lista_caidos[i][2])
		raiz.add_child(corpo)
		colisores += 1

	var pos_arvores: Array = []
	for i in (t_redondas + t_pinheiros).size():
		var t: Array = (t_redondas + t_pinheiros)[i]
		var corpo_a: StaticBody3D = _corpos_arvores[i]
		pos_arvores.append({
			"pos": (t[0] as Transform3D).origin
				+ Vector3(0, 0.06, 0),
			"body": corpo_a,
			"shape": corpo_a.get_child(0),
			"pinheiro": i >= t_redondas.size(),
		})
	var pos_arbustos: Array = []
	for i in t_arbustos.size():
		var t2: Array = t_arbustos[i]
		var corpo_b: StaticBody3D = _corpos_arbustos[i]
		pos_arbustos.append({
			"pos": (t2[0] as Transform3D).origin
				+ Vector3(0, 0.05, 0),
			"body": corpo_b,
			"shape": corpo_b.get_child(0),
		})
	_info = {"raiz": raiz, "instancias": instancias,
		"colisores": colisores, "centro": centro,
		"transforms_arvores": t_redondas + t_pinheiros,
		"transforms_arbustos": t_arbustos,
		"arvores": pos_arvores, "arbustos": pos_arbustos}
	return _info


func get_info() -> Dictionary:
	return _info


func _definir_instancia(grupo: String, indice: int,
		transform: Transform3D) -> void:
	var mmi: MultiMeshInstance3D = _grupos.get(grupo, null)
	if mmi != null and indice >= 0 \
			and indice < mmi.multimesh.instance_count:
		mmi.multimesh.set_instance_transform(indice, transform)


func _transform_estagio(base: Transform3D, escala: Vector3,
		inclinacao: float) -> Transform3D:
	var basis := Basis(Vector3(0, 0, 1), inclinacao) \
		* base.basis.scaled(escala)
	return Transform3D(basis, base.origin)


func aplicar_estagio_arvore(indice: int, estagio: int) -> void:
	# 0 inteira, 1/2 golpes de machado (copa menor e
	# inclinacao crescente), 3 coletada (instancia some).
	var redonda := indice < ARVORES_REDONDAS.size()
	var local := indice if redonda \
		else indice - ARVORES_REDONDAS.size()
	var nomes := ["TroncosRedondos", "CopasRedondas",
		"TroncosRedondosLonge", "CopasRedondasLonge"] \
		if redonda else ["TroncosPinheiros",
		"CopasPinheiros", "TroncosPinheirosLonge",
		"CopasPinheirosLonge"]
	for k in nomes.size():
		var base: Transform3D = \
			_transforms_base[nomes[k]][local][0]
		var copa := k % 2 == 1
		var transform := base
		if estagio >= 3:
			transform = _transform_estagio(base,
				Vector3.ONE * 0.001, 0.0)
		elif estagio == 1:
			transform = _transform_estagio(base,
				Vector3.ONE * (0.90 if copa else 1.0),
				0.06 if copa else 0.035)
		elif estagio == 2:
			transform = _transform_estagio(base,
				Vector3.ONE * (0.76 if copa else 1.0),
				0.12 if copa else 0.075)
		_definir_instancia(nomes[k], local, transform)


func aplicar_estagio_arbusto(indice: int, estagio: int) -> void:
	# 0 cheio, 1 meio (primeiro toque a mao), 2 coletado.
	for grupo in ["Arbustos", "ArbustosLonge"]:
		var base: Transform3D = \
			_transforms_base[grupo][indice][0]
		var transform := base
		if estagio >= 2:
			transform = _transform_estagio(base,
				Vector3.ONE * 0.001, 0.0)
		elif estagio == 1:
			transform = _transform_estagio(base,
				Vector3(0.68, 0.55, 0.68), 0.0)
		_definir_instancia(grupo, indice, transform)


func repor_estagios() -> void:
	for i in ARVORES_REDONDAS.size() + PINHEIROS.size():
		aplicar_estagio_arvore(i, 0)
	for i in ARBUSTOS.size():
		aplicar_estagio_arbusto(i, 0)
