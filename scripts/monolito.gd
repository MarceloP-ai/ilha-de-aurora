extends RefCounted
## Monolito em produção (2026-12-13, "Aplique no game base"):
## versão do TESTE 2 (duas imagens — folha do modelo + folha
## separada de texturas, amostras 241 px, ~2,7x mais nítidas
## que o teste monolítico). Texturas extraídas da folha do
## Marcelo, já no repositório em
## laboratorio_visual/monolito2/texturas/ — referenciadas de
## lá (zero binários novos; precedente do shader de vento).
##
## Geometria do laboratório (monolito2.gd) promovida e
## FUNDIDA por material: ~160 malhas -> 11 draw calls
## (piso, tijolo musgo, tijolo pedra, glifos, pedra rachada,
## friso, bronze, entulho no chão, 3 trepadeiras).
## Plataforma 6,4 m com escadas nos 4 lados, pedestal com
## painéis de glifos + friso na cornija + faixa de bronze,
## obelisco afunilado com painéis inclinados e piramidion,
## trepadeiras, escombros. Altura total ~6,1 m.
## Variante quebrada fica no laboratório para futuro.
##
## Colisores: plataforma + 4 escadas (caixas cheias até ao
## topo da plataforma — escadas NÃO subíveis, bloqueiam),
## pedestal e obelisco. Devolve os sólidos (AABB global)
## para o livro_templo registar na auditoria do feixe.

const TEX := "res://laboratorio_visual/monolito2/texturas/"

# material -> [textura, escala UV, alfa recortado]
const MATERIAIS := {
	"piso": ["tex_piso_rachado", Vector2(3, 3), false],
	"tijolo_musgo": ["tex_tijolo_musgo", Vector2(3, 1), false],
	"tijolo": ["tex_tijolo_pedra", Vector2(1.6, 1), false],
	"glifos": ["tex_painel_glifos", Vector2.ONE, false],
	"pedra": ["tex_pedra_rachada", Vector2.ONE, false],
	"friso": ["tex_friso_glifos", Vector2(2, 1), false],
	"bronze": ["tex_faixa_bronze", Vector2.ONE, false],
	"entulho": ["tex_entulho_chao", Vector2(3, 3), false],
	"trepadeira": ["sprite_trepadeira", Vector2.ONE, true],
	"trepadeira2": ["sprite_trepadeira2", Vector2.ONE, true],
	"trepadeira3": ["sprite_trepadeira3", Vector2.ONE, true],
}

var _pecas: Dictionary = {}  # material -> {verts, norms, uvs, indices}


func _acumulador(mat: String) -> Dictionary:
	if not _pecas.has(mat):
		_pecas[mat] = {
			"verts": PackedVector3Array(), "norms": PackedVector3Array(),
			"uvs": PackedVector2Array(), "indices": PackedInt32Array(),
		}
	return _pecas[mat]


func _juntar(mat: String, verts: Array, norms: Array, uvs: Array,
		indices: Array) -> void:
	var acc := _acumulador(mat)
	var base: int = acc["verts"].size()
	var escala_uv: Vector2 = MATERIAIS[mat][1]
	for v in verts:
		acc["verts"].append(v)
	for n in norms:
		acc["norms"].append(n)
	for uv in uvs:
		acc["uvs"].append(uv * escala_uv)
	for i in indices:
		acc["indices"].append(base + i)


func _caixa(mat: String, pos: Vector3, tam: Vector3, rot_y := 0.0) -> void:
	var bm := BoxMesh.new()
	bm.size = tam
	var src: Array = bm.surface_get_arrays(0)
	var base_rot := Basis(Vector3.UP, rot_y)
	var verts: Array = []
	var norms: Array = []
	for v in src[Mesh.ARRAY_VERTEX]:
		verts.append(base_rot * v + pos)
	for n in src[Mesh.ARRAY_NORMAL]:
		norms.append(base_rot * n)
	_juntar(mat, verts, norms, src[Mesh.ARRAY_TEX_UV],
		src[Mesh.ARRAY_INDEX])


func _quad(mat: String, pos: Vector3, tam: Vector2, rot_y: float,
		inclinacao := 0.0) -> void:
	var qm := QuadMesh.new()
	qm.size = tam
	var src: Array = qm.surface_get_arrays(0)
	var base_rot := Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, inclinacao)
	var verts: Array = []
	var norms: Array = []
	for v in src[Mesh.ARRAY_VERTEX]:
		verts.append(base_rot * v + pos)
	for n in src[Mesh.ARRAY_NORMAL]:
		norms.append(base_rot * n)
	_juntar(mat, verts, norms, src[Mesh.ARRAY_TEX_UV],
		src[Mesh.ARRAY_INDEX])


# Tronco de pirâmide (obelisco afunilado) com UV por face.
func _frustum(mat: String, centro: Vector3, base: float, topo: float,
		altura: float) -> void:
	var b := base / 2.0
	var t := topo / 2.0
	var cantos_b := [Vector3(-b, 0, -b), Vector3(b, 0, -b),
		Vector3(b, 0, b), Vector3(-b, 0, b)]
	var cantos_t := [Vector3(-t, altura, -t), Vector3(t, altura, -t),
		Vector3(t, altura, t), Vector3(-t, altura, t)]
	var verts: Array = []
	var norms: Array = []
	var uvs: Array = []
	var indices: Array = []
	for i in range(4):
		var j := (i + 1) % 4
		var quad := [cantos_b[i], cantos_b[j], cantos_t[j], cantos_t[i]]
		var n: Vector3 = (quad[3] - quad[0]).cross(quad[1] - quad[0]).normalized()
		var base_i := verts.size()
		var uvq := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in range(4):
			verts.append(centro + quad[k])
			norms.append(n)
			uvs.append(uvq[k])
		indices.append_array([base_i, base_i + 1, base_i + 2,
			base_i, base_i + 2, base_i + 3])
	var quad_t := [cantos_t[3], cantos_t[2], cantos_t[1], cantos_t[0]]
	var base_t := verts.size()
	for k in range(4):
		verts.append(centro + quad_t[k])
		norms.append(Vector3.UP)
		uvs.append(Vector2(quad_t[k].x, quad_t[k].z) + Vector2(0.5, 0.5))
	indices.append_array([base_t, base_t + 1, base_t + 2,
		base_t, base_t + 2, base_t + 3])
	_juntar(mat, verts, norms, uvs, indices)


func _piramide(mat: String, centro: Vector3, base: float,
		altura: float) -> void:
	var b := base / 2.0
	var cantos := [Vector3(-b, 0, -b), Vector3(b, 0, -b),
		Vector3(b, 0, b), Vector3(-b, 0, b)]
	var apice := Vector3(0, altura, 0)
	var verts: Array = []
	var norms: Array = []
	var uvs: Array = []
	var indices: Array = []
	for i in range(4):
		var j := (i + 1) % 4
		var tri := [cantos[i], cantos[j], apice]
		var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
		var base_i := verts.size()
		var uvt := [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0)]
		for k in range(3):
			verts.append(centro + tri[k])
			norms.append(n)
			uvs.append(uvt[k])
		indices.append_array([base_i, base_i + 1, base_i + 2])
	_juntar(mat, verts, norms, uvs, indices)


func _escombros(centro: Vector3, n: int, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for i in range(n):
		var s := rng.randf_range(0.14, 0.42)
		var p := centro + Vector3(rng.randf_range(-1.6, 1.6), s / 2.0,
			rng.randf_range(-1.6, 1.6))
		_caixa("pedra", p, Vector3(s, s * 0.75, s),
			rng.randf_range(0.0, PI))


func _material(nome: String) -> StandardMaterial3D:
	var dados: Array = MATERIAIS[nome]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + String(dados[0]) + ".png")
	m.albedo_color = Color(0.88, 0.88, 0.86)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if bool(dados[2]):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
	return m


func _colisor(pai: Node3D, nome: String, origem: Vector3,
		pos_local: Vector3, tam: Vector3) -> Dictionary:
	# Colisor filho da raiz (posição local); AABB registada
	# em coordenadas globais para a auditoria do feixe.
	var corpo := StaticBody3D.new()
	corpo.name = nome + "Corpo"
	corpo.position = pos_local
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tam
	cs.shape = forma
	corpo.add_child(cs)
	pai.add_child(corpo)
	return {"nome": nome,
		"aabb": AABB(origem + pos_local - tam * 0.5, tam)}


## Constrói o monolito íntegro com a base em `origem`
## (topo do chão). Devolve os sólidos registados (AABB
## global) para a auditoria do feixe.
func construir(pai: Node3D, origem: Vector3) -> Array:
	_pecas.clear()
	var raiz := Node3D.new()
	raiz.name = "Monolito"
	raiz.position = origem
	pai.add_child(raiz)
	# Chão de entulho à volta da base (folha de texturas).
	_caixa("entulho", Vector3(0, 0.015, 0), Vector3(8.8, 0.03, 8.8))
	# Plataforma em degraus com escadas nos 4 lados.
	_caixa("tijolo_musgo", Vector3(0, 0.18, 0), Vector3(6.4, 0.36, 6.4))
	_caixa("piso", Vector3(0, 0.52, 0), Vector3(5.4, 0.34, 5.4))
	_caixa("piso", Vector3(0, 0.84, 0), Vector3(4.5, 0.32, 4.5))
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		for degrau in range(3):
			var dist := 3.2 + 0.34 * (2 - degrau)
			var y := 0.14 + 0.28 * degrau
			var tam := Vector3(1.7, 0.28, 0.38) if lado % 2 == 0 \
				else Vector3(0.38, 0.28, 1.7)
			_caixa("piso", dir * dist + Vector3(0, y, 0), tam)
		var perp := Vector3(dir.z, 0, -dir.x)
		for s in [-1.0, 1.0]:
			var pos2: Vector3 = dir * 3.45 + perp * 1.0 * s + Vector3(0, 0.42, 0)
			var tam2 := Vector3(0.3, 0.85, 1.5) if lado % 2 == 0 \
				else Vector3(1.5, 0.85, 0.3)
			_caixa("tijolo_musgo", pos2, tam2)
	var y_topo := 1.0
	# Pedestal com painéis de glifos, friso e faixa de bronze.
	var y_base := y_topo
	_caixa("tijolo", Vector3(0, y_base + 0.16, 0), Vector3(2.5, 0.32, 2.5))
	_caixa("tijolo", Vector3(0, y_base + 0.85, 0), Vector3(2.0, 1.1, 2.0))
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		_quad("glifos", dir * 1.02 + Vector3(0, y_base + 0.85, 0),
			Vector2(1.25, 0.95), lado * PI / 2.0)
		_quad("friso", dir * 1.19 + Vector3(0, y_base + 1.52, 0),
			Vector2(2.35, 0.22), lado * PI / 2.0)
		_quad("bronze", dir * 1.26 + Vector3(0, y_base + 0.16, 0),
			Vector2(2.5, 0.2), lado * PI / 2.0)
	_caixa("tijolo", Vector3(0, y_base + 1.52, 0), Vector3(2.35, 0.26, 2.35))
	var y_ped := y_base + 1.65
	# Obelisco afunilado + painéis inclinados + piramidion.
	_frustum("pedra", Vector3(0, y_ped, 0), 1.35, 0.88, 2.9)
	var inclinacao := atan2((1.35 - 0.88) / 2.0, 2.9)
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		var meio := (1.35 + 0.88) / 4.0 + 0.02
		_quad("glifos", dir * meio + Vector3(0, y_ped + 1.45, 0),
			Vector2(0.62, 2.3), lado * PI / 2.0, -inclinacao)
	_piramide("pedra", Vector3(0, y_ped + 2.9, 0), 0.88, 0.6)
	# Trepadeiras (3 variantes da folha) e escombros.
	_quad("trepadeira", Vector3(0.75, y_ped - 0.5, 1.03),
		Vector2(1.7, 0.7) * 0.9, 0.0)
	_quad("trepadeira2", Vector3(-1.03, y_ped - 0.9, -0.5),
		Vector2(1.7, 0.7) * 1.1, -PI / 2.0)
	_quad("trepadeira3", Vector3(1.6, 0.75, 2.72),
		Vector2(1.7, 0.7) * 0.8, 0.0)
	_quad("trepadeira2", Vector3(-2.72, 0.7, 1.4),
		Vector2(1.7, 0.7) * 0.85, -PI / 2.0)
	_escombros(Vector3(2.6, 0, 2.8), 6, 31)
	_escombros(Vector3(-2.8, 0, -2.4), 5, 47)
	_escombros(Vector3(3.4, 0, -2.6), 5, 59)
	# Fundir por material: 1 malha (draw call) por material.
	for nome in _pecas:
		var acc: Dictionary = _pecas[nome]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = acc["verts"]
		arr[Mesh.ARRAY_NORMAL] = acc["norms"]
		arr[Mesh.ARRAY_TEX_UV] = acc["uvs"]
		arr[Mesh.ARRAY_INDEX] = acc["indices"]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		malha.surface_set_material(0, _material(nome))
		var mi := MeshInstance3D.new()
		mi.name = "Monolito_" + nome
		mi.mesh = malha
		raiz.add_child(mi)
	# Colisores: plataforma e escadas cheias até ao topo
	# (não subíveis), pedestal e obelisco.
	var solidos: Array = []
	solidos.append(_colisor(raiz, "MonolitoPlataforma", origem,
		Vector3(0, 0.5, 0), Vector3(6.4, 1.0, 6.4)))
	for lado in range(4):
		var dir := Vector3(sin(lado * PI / 2.0), 0, cos(lado * PI / 2.0))
		var tam := Vector3(2.3, 1.0, 1.05) if lado % 2 == 0 \
			else Vector3(1.05, 1.0, 2.3)
		solidos.append(_colisor(raiz, "MonolitoEscada", origem,
			dir * 3.7 + Vector3(0, 0.5, 0), tam))
	solidos.append(_colisor(raiz, "MonolitoPedestal", origem,
		Vector3(0, y_base + 0.825, 0), Vector3(2.5, 1.65, 2.5)))
	solidos.append(_colisor(raiz, "MonolitoObelisco", origem,
		Vector3(0, y_ped + 1.75, 0), Vector3(1.35, 3.5, 1.35)))
	return solidos
