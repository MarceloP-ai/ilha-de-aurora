extends RefCounted
## Terreno híbrido de produção (migração aprovada em
## 2026-12-16), método escolhido pelo Marcelo depois da
## comparativa contínuo x por face inspirada no método de
## blocos, com assets próprios:
## - grama, terra, areia e caminho por face: tile inteiro
##   do atlas de blocos, 4 variantes e rotação
##   0/90/180/270° determinísticas, AO por vértice e tinta
##   de estação sobre a luminância da grama;
## - rocha e musgo contínuos: quad inteira por lado e
##   triplanar no espaço do mundo, atravessando juntas;
## - água contínua do canal com rolagem, espuma e tinta.
## UV2.x = destino; UV2.y = variante*4+rotação (por face).

const DESTINOS := ["grama", "terra", "rocha", "areia",
	"agua", "musgo"]
const CONTINUOS := [2, 5] # rocha, musgo
const FILEIRA := 0.5
const ESTACOES := {
	"primavera": {
		"tinta_grama": Vector3(0.6983, 1.0893, 0.4556),
		"tinta_agua": Vector3(0.3613, 1.1105, 1.2809),
		"tinta_musgo": Vector3(0.9696, 1.0023, 0.8243)},
	"verao": {
		"tinta_grama": Vector3(0.55, 1.12, 0.34),
		"tinta_agua": Vector3(0.30, 1.08, 1.34),
		"tinta_musgo": Vector3(0.82, 1.00, 0.66)},
	"outono": {
		"tinta_grama": Vector3(0.98, 0.94, 0.42),
		"tinta_agua": Vector3(0.42, 0.98, 1.12),
		"tinta_musgo": Vector3(1.02, 0.90, 0.62)},
	"inverno": {
		"tinta_grama": Vector3(0.62, 0.92, 0.66),
		"tinta_agua": Vector3(0.44, 0.96, 1.22),
		"tinta_musgo": Vector3(0.86, 0.94, 0.84)},
}

static var _material: ShaderMaterial = null
static var _material_agua: ShaderMaterial = null


static func hash2(a: float, b: float) -> float:
	var s := sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)


static func hash_bloco(x: float, z: float,
		semente: float) -> float:
	# Hash em blocos de 1 m: manchas agrupadas de 2x2
	# células em vez de quadrados isolados em xadrez.
	return hash2(floorf(x) * 1.7 + semente,
		floorf(z) * 1.9 + semente * 0.37)


static func sorteio(i: int, j: int, dir: int, fileira: int,
		destino: int) -> Vector2i:
	var a := hash2(i * 3.1 + dir * 17.7 + destino * 5.3,
		j * 2.7 + fileira * 11.3)
	var b := hash2(i * 1.9 + fileira * 7.1 + destino,
		j * 3.3 + dir * 13.9)
	return Vector2i(mini(int(a * 4.0), 3), mini(int(b * 4.0), 3))


class ConstrutorBloco:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var faces := 0
	var faces_destino := {}
	var variantes := {}
	var rotacoes := [0, 0, 0, 0]
	var ao_soma := 0.0
	var ao_min := 1.0
	var ao_escuros := 0

	func face(destino: int, variante: int, rotacao: int,
			pontos: Array, normal: Vector3,
			aos: Array, alfa: float = 1.0,
			alfas: Array = []) -> void:
		var uv_local := [Vector2(0, 1), Vector2(1, 1),
			Vector2(1, 0), Vector2(0, 0)]
		var ordem := [0, 1, 2, 0, 2, 3]
		var a: Vector3 = pontos[0]
		var b: Vector3 = pontos[1]
		var c: Vector3 = pontos[2]
		if (b - a).cross(c - a).dot(normal) > 0.0:
			ordem = [0, 2, 1, 0, 3, 2]
		var base := verts.size()
		for k in ordem:
			verts.append(pontos[k])
			normals.append(normal)
			uvs.append(uv_local[k])
			uv2s.append(Vector2(destino,
				variante * 4 + rotacao))
			var ao: float = aos[k]
			var a_v: float = alfas[k] if alfas.size() == 4 \
				else alfa
			cores.append(Color(ao, ao, ao, a_v))
			ao_soma += ao
			ao_min = minf(ao_min, ao)
			if ao < 0.9:
				ao_escuros += 1
		for k in 6:
			indices.append(base + k)
		faces += 1
		faces_destino[destino] = int(
			faces_destino.get(destino, 0)) + 1
		var chave := str(destino) + ":" + str(variante)
		variantes[chave] = int(variantes.get(chave, 0)) + 1
		rotacoes[rotacao] += 1

	func malha() -> ArrayMesh:
		var arr := []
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


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load(
			"res://shaders/terreno_hibrido.gdshader")
		_material.set_shader_parameter("atlas_bloco",
			load("res://materiais/texturas/"
				+ "terreno_atlas_bloco.png"))
		_material.set_shader_parameter("atlas_continuo",
			load("res://materiais/texturas/terreno_atlas.png"))
	return _material


static func material_agua() -> ShaderMaterial:
	if _material_agua == null:
		_material_agua = ShaderMaterial.new()
		_material_agua.shader = load(
			"res://shaders/terreno_agua_canal.gdshader")
		_material_agua.set_shader_parameter("albedo_texture",
			load("res://materiais/texturas/terreno_atlas.png"))
		# Canal de borda a borda no terreno 48x48: fade fora.
		_material_agua.set_shader_parameter("fade_inicio_a", -24.5)
		_material_agua.set_shader_parameter("fade_inicio_b", -23.5)
		_material_agua.set_shader_parameter("fade_fim_a", 24.5)
		_material_agua.set_shader_parameter("fade_fim_b", 25.5)
	return _material_agua


static func aplicar_estacao(nome: String) -> void:
	if not ESTACOES.has(nome):
		return
	var tintas: Dictionary = ESTACOES[nome]
	for mat in [material(), material_agua()]:
		for chave in tintas:
			mat.set_shader_parameter(chave, tintas[chave])
