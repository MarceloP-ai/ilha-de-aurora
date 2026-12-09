extends Node3D
## Item 5 — MultiMeshInstance3D (laboratório).
## Comparação lado a lado, mesma câmera, luz e materiais:
##   esquerda = NÓS INDIVIDUAIS (68 MeshInstance3D)
##   direita  = MULTIMESH (13 MultiMeshInstance3D, 2 chunks por tipo)
## Um MultiMesh por tipo de objeto; árvores usam 2 (tronco + copa) porque
## cada um tem o seu material original. Cores por instância subtis
## (use_colors = true; material com vertex_color_use_as_albedo = true).
## As 90 estrelas do jogo (scripts/day_night.gd, _build_stars) NÃO são
## tocadas aqui — continuam intactas na cena principal.
## Nada aqui toca em res://materiais/ (originais), mesh_library.res,
## scenes/ ou shaders/. Variação: FastNoiseLite Perlin seed 61 (item 2)
## + RandomNumberGenerator seed 61 para posições deterministas.

const MAT_GRAMA := "res://materiais/material_terreno_grama.tres"
const MAT_AREIA := "res://materiais/material_terreno_areia.tres"
const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_FOLHA := "res://materiais/material_vegetacao_folha.tres"
const MAT_TRONCO := "res://materiais/material_vegetacao_tronco.tres"

# Cores da paleta (PaletaCores, item 1) — nenhuma inventada.
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_TRONCO := Color(0.45, 0.30, 0.16)
const COR_DOURADO := Color(0.93, 0.86, 0.68)
const COR_CREME := Color(1.0, 0.97, 0.88)

var _ruido := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()

var _mat_folha: StandardMaterial3D
var _mat_rocha: StandardMaterial3D
var _mat_tronco: StandardMaterial3D
var _mat_flor: StandardMaterial3D  # branco + vertex colors (flor é nova, sem material original)
var _mat_areia: StandardMaterial3D


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_rng.seed = 61
	_mat_folha = _vc_material(MAT_FOLHA)
	_mat_rocha = _vc_material(MAT_ROCHA)
	_mat_tronco = _vc_material(MAT_TRONCO)
	_mat_areia = load(MAT_AREIA) as StandardMaterial3D
	_mat_flor = StandardMaterial3D.new()
	_mat_flor.albedo_color = Color(1, 1, 1, 1)
	_mat_flor.roughness = 0.9
	_mat_flor.vertex_color_use_as_albedo = true
	_mat_flor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_construir()


func _vc_material(path: String) -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	var m := load(path) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.vertex_color_use_as_albedo = true
	return d


func _rotulo(texto: String, pos: Vector3, tamanho_fonte: int = 64) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho_fonte
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.97, 0.88, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0.16, 0.12, 0.08, 1)
	l.position = pos
	add_child(l)


func _fundir_caixas(caixas: Array) -> ArrayMesh:
	# Funde várias BoxMesh (tamanho, offset, cor por vértice) num só ArrayMesh
	# com ARRAY_COLOR — o mesmo padrão de _caixa_colorida do item 3.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for caixa in caixas:
		var tamanho: Vector3 = caixa[0]
		var offset: Vector3 = caixa[1]
		var cor: Color = caixa[2]
		var box := BoxMesh.new()
		box.size = tamanho
		var src: Array = box.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		for i in range(v.size()):
			verts.append(v[i] + offset)
			normals.append(src[Mesh.ARRAY_NORMAL][i])
			cores.append(cor)
		tangents.append_array(src[Mesh.ARRAY_TANGENT])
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
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _malha_arbusto() -> ArrayMesh:
	# Base 1.08x0.72x1.08 + topo 0.72x0.6x0.72 (como Grama.tscn), cores
	# por vértice subtis (topo mais claro/amarelado).
	return _fundir_caixas([
		[Vector3(1.08, 0.72, 1.08), Vector3(0, 0.36, 0), Color(0.97, 1.0, 0.95)],
		[Vector3(0.72, 0.6, 0.72), Vector3(0, 0.90, 0), Color(1.03, 1.05, 0.98)],
	])


func _malha_flor() -> ArrayMesh:
	# Flor nova, low-poly, só com cores da paleta: caule verde, 4 pétalas
	# douradas e centro creme. As cores VIVEM nos vértices (material branco).
	return _fundir_caixas([
		[Vector3(0.08, 0.5, 0.08), Vector3(0, 0.25, 0), COR_FOLHA],
		[Vector3(0.24, 0.08, 0.24), Vector3(0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(-0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, 0.15), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, -0.15), COR_DOURADO],
		[Vector3(0.12, 0.1, 0.12), Vector3(0, 0.58, 0), COR_CREME],
	])


func _malha_copa() -> ArrayMesh:
	# Copa 1.56x1.08x1.56 + topo 1.08x0.84x1.08 (como Arvores.tscn).
	return _fundir_caixas([
		[Vector3(1.56, 1.08, 1.56), Vector3(0, 2.22, 0), Color(0.98, 1.0, 0.97)],
		[Vector3(1.08, 0.84, 1.08), Vector3(0, 3.0, 0), Color(1.04, 1.05, 1.0)],
	])


func _tom(x: float, z: float, amp: float) -> float:
	return 1.0 + _ruido.get_noise_2d(x * 0.6, z * 0.6) * amp


func _cor_instancia(tipo: String, x: float, z: float) -> Color:
	# Variação subtil por instância, só com tons da paleta (verde/amarelo/
	# castanho/cinzento). Multiplica o albedo e as vertex colors da malha.
	var n := _ruido.get_noise_2d(x * 0.6 + 30.0, z * 0.6 + 30.0)
	match tipo:
		"grama", "arbusto", "copa":
			return Color(0.97 + n * 0.05, 1.0, 0.94 + n * 0.05)
		"flor":
			return Color(0.98 + n * 0.04, 0.98 + n * 0.03, 0.96 + n * 0.03)
		"pedra":
			var g := 0.92 + n * 0.08
			return Color(g, g * 0.99, g * 1.02)
		"tronco":
			return Color(0.95 + n * 0.06, 0.93 + n * 0.05, 0.91 + n * 0.05)
	return Color.WHITE


func _multimesh(nome: String, malha: Mesh, mat: Material, dados: Array, tipo_cor: String, visiveis: int = -1) -> MultiMeshInstance3D:
	# Um MultiMesh por tipo; dados = [[pos, rot_y, escala], ...].
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = malha
	multi.use_colors = true
	multi.instance_count = dados.size()
	for i in range(dados.size()):
		var d: Array = dados[i]
		var pos: Vector3 = d[0]
		var rot_y: float = d[1]
		var esc: float = d[2]
		var base := Basis(Vector3.UP, rot_y).scaled(Vector3(esc, esc, esc))
		multi.set_instance_transform(i, Transform3D(base, pos))
		multi.set_instance_color(i, _cor_instancia(tipo_cor, pos.x, pos.z))
	var inst := MultiMeshInstance3D.new()
	inst.name = nome
	inst.multimesh = multi
	inst.material_override = mat
	if visiveis >= 0:
		# visible_instance_count vive no recurso MultiMesh, não no nó.
		multi.visible_instance_count = visiveis
	return inst


func _individuo(nome: String, malha: Mesh, mat: Material, pos: Vector3, rot_y: float, esc: float, cor: Color) -> MeshInstance3D:
	# Nó individual equivalente — mesma malha e mesmo material do MultiMesh.
	# A cor por instância não existe aqui (é a vantagem do MultiMesh); a
	# variação da malha (ARRAY_COLOR) é a mesma nos dois lados.
	var inst := MeshInstance3D.new()
	inst.name = nome
	inst.mesh = malha
	inst.material_override = mat
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3(esc, esc, esc)
	return inst


func _construir() -> void:
	# Chão de areia (material original, só lido).
	var chao := MeshInstance3D.new()
	chao.name = "Chao"
	var chao_mesh := BoxMesh.new()
	chao_mesh.size = Vector3(26, 1, 15)
	chao_mesh.material = _mat_areia
	chao.mesh = chao_mesh
	chao.position = Vector3(0, -0.5, 0.5)
	add_child(chao)

	_rotulo("MultiMeshInstance3D — Item 5", Vector3(0, 5.4, -7.2), 96)
	_rotulo("Nós individuais — 68 nós", Vector3(-7.5, 3.2, 6.2), 64)
	_rotulo("MultiMesh — 13 nós", Vector3(7.5, 3.2, 6.2), 64)
	_rotulo("visible_instance_count = 4/8", Vector3(0, 2.0, 7.4), 56)

	var lado_ind := Node3D.new()
	lado_ind.name = "Individuais"
	add_child(lado_ind)
	var lado_mm := Node3D.new()
	lado_mm.name = "MultiMesh"
	add_child(lado_mm)

	# Malhas partilhadas pelos dois lados.
	var tufo := BoxMesh.new()
	tufo.size = Vector3(0.15, 0.5, 0.15)
	var arbusto := _malha_arbusto()
	var flor := _malha_flor()
	var pedra := BoxMesh.new()
	pedra.size = Vector3(0.5, 0.4, 0.5)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.11
	tronco.bottom_radius = 0.14
	tronco.height = 1.68
	var copa := _malha_copa()

	# Posições do lado direito (x > 0); o lado esquerdo espelha x.
	# Filas: grama z=-5, arbustos z=-3, flores z=-1, pedras z=1, árvores z=3.5.
	var dados := {
		"grama": [],
		"arbusto": [],
		"flor": [],
		"pedra": [],
		"arvore": [],
	}
	for i in range(24):
		var col := i % 6
		var fila := i / 6
		dados["grama"].append([Vector3(2.0 + col * 1.7 + _rng.randf_range(-0.3, 0.3), 0.25, -5.6 + fila * 0.7 + _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.3)])
	for i in range(8):
		dados["arbusto"].append([Vector3(2.0 + i * 1.35 + _rng.randf_range(-0.25, 0.25), 0, -3.0 + _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.1)])
	for i in range(12):
		dados["flor"].append([Vector3(2.0 + (i % 6) * 1.7 + _rng.randf_range(-0.3, 0.3), 0, -1.2 + (i / 6) * 0.8 + _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.2)])
	for i in range(12):
		dados["pedra"].append([Vector3(2.0 + (i % 6) * 1.7 + _rng.randf_range(-0.3, 0.3), 0.2, 1.2 + (i / 6) * 0.9 + _rng.randf_range(-0.25, 0.25)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.5)])
	for i in range(6):
		dados["arvore"].append([Vector3(2.5 + i * 1.8 + _rng.randf_range(-0.3, 0.3), 0, 3.5 + _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.2)])

	# Lado esquerdo: nós individuais (espelho de x).
	for i in range(dados["grama"].size()):
		var d: Array = dados["grama"][i]
		var p: Vector3 = d[0]
		lado_ind.add_child(_individuo("Tufo_%d" % i, tufo, _mat_folha, Vector3(-p.x, p.y, p.z), d[1], d[2], Color.WHITE))
	for i in range(dados["arbusto"].size()):
		var d: Array = dados["arbusto"][i]
		var p: Vector3 = d[0]
		lado_ind.add_child(_individuo("Arbusto_%d" % i, arbusto, _mat_folha, Vector3(-p.x, 0, p.z), d[1], d[2], Color.WHITE))
	for i in range(dados["flor"].size()):
		var d: Array = dados["flor"][i]
		var p: Vector3 = d[0]
		lado_ind.add_child(_individuo("Flor_%d" % i, flor, _mat_flor, Vector3(-p.x, 0, p.z), d[1], d[2], Color.WHITE))
	for i in range(dados["pedra"].size()):
		var d: Array = dados["pedra"][i]
		var p: Vector3 = d[0]
		lado_ind.add_child(_individuo("Pedra_%d" % i, pedra, _mat_rocha, Vector3(-p.x, p.y, p.z), d[1], d[2], Color.WHITE))
	for i in range(dados["arvore"].size()):
		var d: Array = dados["arvore"][i]
		var p: Vector3 = d[0]
		var esc: float = d[2]
		var tronco_no := MeshInstance3D.new()
		tronco_no.name = "ArvoreTronco_%d" % i
		tronco_no.mesh = tronco
		tronco_no.material_override = _mat_tronco
		tronco_no.position = Vector3(-p.x, 0.84 * esc, p.z)
		tronco_no.rotation.y = d[1]
		tronco_no.scale = Vector3(esc, esc, esc)
		lado_ind.add_child(tronco_no)
		var copa_no := MeshInstance3D.new()
		copa_no.name = "ArvoreCopa_%d" % i
		copa_no.mesh = copa
		copa_no.material_override = _mat_folha
		copa_no.position = Vector3(-p.x, 0, p.z)
		copa_no.rotation.y = d[1]
		copa_no.scale = Vector3(esc, esc, esc)
		lado_ind.add_child(copa_no)

	# Lado direito: MultiMesh, 2 chunks por tipo (não um MultiMesh gigante).
	# Tronco e copa são 2 MultiMesh por chunk (cada um com o seu material).
	for chunk in range(2):
		var metade: int = (dados["grama"] as Array).size() / 2
		var g: Array = (dados["grama"] as Array).slice(chunk * metade, (chunk + 1) * metade)
		lado_mm.add_child(_multimesh("Grama_MM_%d" % chunk, tufo, _mat_folha, g, "grama"))
		var metade_a: int = (dados["arbusto"] as Array).size() / 2
		var a: Array = (dados["arbusto"] as Array).slice(chunk * metade_a, (chunk + 1) * metade_a)
		lado_mm.add_child(_multimesh("Arbusto_MM_%d" % chunk, arbusto, _mat_folha, a, "arbusto"))
		var metade_f: int = (dados["flor"] as Array).size() / 2
		var f: Array = (dados["flor"] as Array).slice(chunk * metade_f, (chunk + 1) * metade_f)
		lado_mm.add_child(_multimesh("Flor_MM_%d" % chunk, flor, _mat_flor, f, "flor"))
		var metade_p: int = (dados["pedra"] as Array).size() / 2
		var pd: Array = (dados["pedra"] as Array).slice(chunk * metade_p, (chunk + 1) * metade_p)
		lado_mm.add_child(_multimesh("Pedra_MM_%d" % chunk, pedra, _mat_rocha, pd, "pedra"))
		var metade_ar: int = (dados["arvore"] as Array).size() / 2
		var ar: Array = (dados["arvore"] as Array).slice(chunk * metade_ar, (chunk + 1) * metade_ar)
		# Tronco: a malha é centrada na origem, por isso o y é 0.84 * escala.
		var troncos: Array = []
		for d in ar:
			var dd: Array = d.duplicate()
			dd[0] = Vector3((d[0] as Vector3).x, 0.84 * float(d[2]), (d[0] as Vector3).z)
			troncos.append(dd)
		lado_mm.add_child(_multimesh("ArvoreTronco_MM_%d" % chunk, tronco, _mat_tronco, troncos, "tronco"))
		lado_mm.add_child(_multimesh("ArvoreCopa_MM_%d" % chunk, copa, _mat_folha, ar, "copa"))

	# Faixa de demonstração de visible_instance_count: 8 flores, só 4 visíveis.
	var demo: Array = []
	for i in range(8):
		demo.append([Vector3(-3.5 + i * 1.0, 0, 6.5), 0.0, 1.0])
	lado_mm.add_child(_multimesh("DemoFlores", flor, _mat_flor, demo, "flor", 4))
