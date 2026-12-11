extends Node3D
## Ilha Grande 60×60 — protótipo de laboratório (referência de dimensão:
## Minecraft Dungeons — trechos ligados, marcos fixos, travessia em minutos).
## GridMap 72×72 (x -36..35, z -36..35) com a MESMA MeshLibrary de
## produção (res://mesh_library.res) — nenhuma MeshLibrary nova, nenhum
## shader novo, nenhuma alteração de produção. É a ilha atual escalada
## ×2,5 (raio 12 → 30): mesmas zonas, mesmas regras (espuma nos 4
## vizinhos, anti-órfão, jitter), âncoras ×2,5 (ver nota
## laboratorio_visual/referencias/IlhaGrande60x60.md).
## O Nino (res://scenes/nino.tscn, island_limit = 30.5) está instanciado
## no spawn para a cena ser andável com o teclado (WASD/setas) no editor;
## a câmara segue-o com o mesmo enquadramento do jogo (orto 12,5).
## Vegetação e pedras em MultiMeshInstance3D por chunks (item 5) e vento
## (item 8) SÓ na vegetação — padrão copiado de expansao_ilha.gd.

const MESH_LIB := "res://mesh_library.res"
const NINO_SCENE := "res://scenes/nino.tscn"
const MAT_GRAMA := "res://materiais/material_terreno_grama.tres"
const MAT_AREIA := "res://materiais/material_terreno_areia.tres"
const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_FOLHA := "res://materiais/material_vegetacao_folha.tres"
const MAT_TRONCO := "res://materiais/material_vegetacao_tronco.tres"
const NRM_GRAMA := "res://materiais/texturas/nrm_grama.png"
const RGH_GRAMA := "res://materiais/texturas/rgh_grama.png"
const GRAD_UMIDADE := "res://materiais/gradientes/rampa_umidade.tres"
const GRAD_TERRA_ROCHA := "res://materiais/gradientes/gradiente_terra_rocha.tres"
const SHADER_VENTO := "res://laboratorio_visual/shaders/vento_vegetacao.gdshader"

const ITEM_SAND := 0
const ITEM_GRASS := 1
const ITEM_WATER := 2
const ITEM_FOAM := 3
const ITEM_SAND_LIGHT := 4
const ITEM_GRASS_DARK := 5

# Escala da ilha: grelha 72×72, raio da terra 30 (atual: 32×32, raio 12).
const GRID_HALF := 36
const LAND_R := 30.0
# Morro leste (MOUND_CELLS da produção ×2,5): (8,-3)(9,-3)(8,-2)(9,-2).
const MOUND_CELLS: Array[Vector2i] = [Vector2i(20, -8), Vector2i(21, -8), Vector2i(20, -7), Vector2i(21, -7)]

# Âncoras (produção ×2,5 — ver nota de desenho).
const PONTO_DESTROCOS := Vector2i(-22, 5)
const ANCORA_FOGO := Vector3(15, 1, 5)
const PONTO_ABRIGO := Vector2i(8, -5)
const ROCHA_DURA: Array[Vector2i] = [Vector2i(18, -10), Vector2i(25, -8), Vector2i(18, -3), Vector2i(25, -5)]

# Cores da paleta (PaletaCores, item 1) — nenhuma inventada.
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_TRONCO := Color(0.45, 0.30, 0.16)
const COR_DOURADO := Color(0.93, 0.86, 0.68)
const COR_CREME := Color(1.0, 0.97, 0.88)
const COR_AREIA_CLARA := Color(0.91, 0.80, 0.60)
const COR_GRAMA := Color(0.34, 0.70, 0.34)
const COR_GRAMA_ESCURA := Color(0.28, 0.61, 0.30)
const COR_BASE := Color(0.10, 0.30, 0.40)
const COR_CORAL := Color(0.95, 0.45, 0.35)
const COR_MADEIRA := Color(0.45, 0.30, 0.16)
const COR_ROCHA := Color(0.55, 0.55, 0.58)

var _ruido := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _mat_folha: StandardMaterial3D
var _mat_rocha: StandardMaterial3D
var _mat_tronco: StandardMaterial3D
var _mat_areia: StandardMaterial3D
var _nrm_grama: Texture2D
var _rgh_grama: Texture2D
var _grad_umidade: GradientTexture2D
var _grad_terra_rocha: GradientTexture2D
var _grid: GridMap
var _contagem := {}
var _nino: Node
var _cam: Camera3D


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
	_nrm_grama = load(NRM_GRAMA) as Texture2D
	_rgh_grama = load(RGH_GRAMA) as Texture2D
	_grad_umidade = load(GRAD_UMIDADE) as GradientTexture2D
	_grad_terra_rocha = load(GRAD_TERRA_ROCHA) as GradientTexture2D
	_nino = get_node_or_null("Nino")
	_cam = get_node_or_null("Camera3D") as Camera3D
	_construir()
	_verificar_regras()
	_imprimir_contagem()


func _physics_process(delta: float) -> void:
	# Cena andável com o teclado no editor (WASD/setas): o mesmo
	# Input.get_vector que o main.gd usa quando não há joystick.
	# Sem input (headless/sonda) o vetor é zero e o Nino fica parado.
	if _nino != null and _nino.has_method("move"):
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_nino.call("move", v, delta)


func _process(_delta: float) -> void:
	# A câmara segue o Nino com o enquadramento do jogo (orto 12,5).
	if _nino != null and _cam != null:
		_cam.position = (_nino as Node3D).position + Vector3(10, 14.14, 10)


func _vc_material(path: String) -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	var m := load(path) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.vertex_color_use_as_albedo = true
	return d


func _vento(forca: float, altura: float, base_y: float, usar_cor_vertice: bool, albedo: Color) -> ShaderMaterial:
	# Mesmo padrão do item 8 (_vento de shader_material.gd): um
	# ShaderMaterial por combinação, o shader é um só ficheiro.
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_VENTO) as Shader
	m.set_shader_parameter("albedo_color", Vector4(albedo.r, albedo.g, albedo.b, 1.0))
	m.set_shader_parameter("normal_texture", _nrm_grama)
	m.set_shader_parameter("roughness_texture", _rgh_grama)
	m.set_shader_parameter("roughness", 0.9)
	m.set_shader_parameter("specular", 0.5)
	m.set_shader_parameter("usar_cor_vertice", usar_cor_vertice)
	m.set_shader_parameter("wind_strength", forca)
	m.set_shader_parameter("wind_speed", 1.2)
	m.set_shader_parameter("wind_amplitude", 0.06)
	m.set_shader_parameter("wind_direction", Vector2(1.0, 0.35))
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("base_y", base_y)
	return m


func _rotulo(texto: String, pos: Vector3, tamanho_fonte: int = 96, pixel: float = 0.012) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tamanho_fonte
	l.pixel_size = pixel
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1, 0.97, 0.88, 1)
	l.outline_size = 12
	l.outline_modulate = Color(0.16, 0.12, 0.08, 1)
	l.position = pos
	add_child(l)


func _hash2(x: int, z: int) -> float:
	# Igual a scripts/main.gd: ruído determinístico 0..1 por célula.
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)


func _land_r(x: int, z: int) -> float:
	# Igual a scripts/main.gd, com o raio 12 → 30: distância elíptica
	# normalizada com jitter, costa irregular, não um quadrado.
	var ex := float(x) / LAND_R
	var ez := float(z) / LAND_R
	return sqrt(ex * ex + ez * ez) + (_hash2(x, z) - 0.5) * 0.24


func _is_land(x: int, z: int) -> bool:
	# Igual a scripts/main.gd (regra anti-órfão): terra dentro do
	# raio COM um vizinho de terra; órfã vira água.
	if _land_r(x, z) > 1.0:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _land_r(x + d.x, z + d.y) <= 1.0:
			return true
	return false


func _eh_mor(x: int, z: int) -> bool:
	return Vector2i(x, z) in MOUND_CELLS


func _chao_y(x: int, z: int) -> float:
	# Topo do chão andável: 2.0 no morro (célula y=1), 1.0 no resto.
	if not _is_land(x, z):
		return -1.0
	return 2.0 if _eh_mor(x, z) else 1.0


func _cor_mais_proxima(c: Color, candidatos: Array) -> int:
	var melhor := 0
	var melhor_d := 1e9
	for i in range(candidatos.size()):
		var k: Color = candidatos[i]
		var d := (c.r - k.r) * (c.r - k.r) + (c.g - k.g) * (c.g - k.g) + (c.b - k.b) * (c.b - k.b)
		if d < melhor_d:
			melhor_d = d
			melhor = i
	return melhor


func _tile_por_umidade(x: int, z: int) -> int:
	# rampa_umidade (item 4): t = humidade 0..1 pelo ruído seed 61.
	var t := clampf(0.5 + _ruido.get_noise_2d(float(x) * 0.6, float(z) * 0.6) * 0.6, 0.0, 1.0)
	var c := _grad_umidade.gradient.sample(t)
	var idx := _cor_mais_proxima(c, [COR_AREIA_CLARA, COR_GRAMA, COR_GRAMA_ESCURA])
	return [ITEM_SAND_LIGHT, ITEM_GRASS, ITEM_GRASS_DARK][idx]


func _tile_por_rocha(x: int, z: int) -> int:
	# gradiente_terra_rocha (item 4): limiar 0.42 separa o topo
	# claro do topo escuro do morro (~2/3 escuro).
	var t := clampf(0.5 + _ruido.get_noise_2d(float(x) * 0.6 + 11.0, float(z) * 0.6 + 11.0) * 0.6, 0.0, 1.0)
	var c := _grad_terra_rocha.gradient.sample(t)
	var lum := 0.30 * c.r + 0.59 * c.g + 0.11 * c.b
	return ITEM_GRASS if lum >= 0.42 else ITEM_GRASS_DARK


func _contar(item: int, y: int) -> void:
	var chave := "%d@%d" % [item, y]
	_contagem[chave] = int(_contagem.get(chave, 0)) + 1


func _construir_grid() -> void:
	_grid = GridMap.new()
	_grid.name = "GridMap"
	_grid.mesh_library = load(MESH_LIB) as MeshLibrary
	_grid.cell_size = Vector3(1, 1, 1)
	add_child(_grid)
	for x in range(-GRID_HALF, GRID_HALF):
		for z in range(-GRID_HALF, GRID_HALF):
			var cell := Vector2i(x, z)
			if cell in MOUND_CELLS:
				_grid.set_cell_item(Vector3i(x, 1, z), ITEM_GRASS)
				_contar(ITEM_GRASS, 1)
				continue
			var r := _land_r(x, z)
			var h := _hash2(x * 3 + 1, z * 5 + 2)
			if _is_land(x, z):
				# Zonas da produção, com os limiares ×2,5.
				if r > 0.85:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif z >= 12:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif x <= -15:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				elif z <= -12:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.6 else ITEM_GRASS)
				elif r <= 0.3:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.25 else ITEM_GRASS)
				elif absi(x) <= 2 or absi(z) <= 2:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND)
				else:
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK if h < 0.25 else ITEM_GRASS)
				_contar(_grid.get_cell_item(Vector3i(x, 0, z)), 0)
			else:
				# Água. Espuma na beira: água vizinha de terra (4 vizinhos).
				var costa := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _is_land(x + d.x, z + d.y):
						costa = true
				var item3 := ITEM_FOAM if costa else ITEM_WATER
				_grid.set_cell_item(Vector3i(x, -1, z), item3)
				_contar(item3, -1)


func _construir_base() -> void:
	# Base de maquete (como BaseIlha): grelha 72×72 de -36 a 36;
	# a base 73×73 sai 0,5 de cada lado, simétrica.
	var base := MeshInstance3D.new()
	base.name = "BaseIlha"
	var malha := BoxMesh.new()
	malha.size = Vector3(73, 1.5, 73)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_BASE
	malha.material = mat
	base.mesh = malha
	base.position = Vector3(0, -1.75, 0)
	add_child(base)


func _fundir_caixas(caixas: Array) -> ArrayMesh:
	# Igual ao item 5: funde BoxMesh com cor por vértice (ARRAY_COLOR).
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
	return _fundir_caixas([
		[Vector3(1.08, 0.72, 1.08), Vector3(0, 0.36, 0), Color(0.97, 1.0, 0.95)],
		[Vector3(0.72, 0.6, 0.72), Vector3(0, 0.90, 0), Color(1.03, 1.05, 0.98)],
	])


func _malha_flor() -> ArrayMesh:
	return _fundir_caixas([
		[Vector3(0.08, 0.5, 0.08), Vector3(0, 0.25, 0), COR_FOLHA],
		[Vector3(0.24, 0.08, 0.24), Vector3(0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(-0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, 0.15), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, -0.15), COR_DOURADO],
		[Vector3(0.12, 0.1, 0.12), Vector3(0, 0.58, 0), COR_CREME],
	])


func _malha_copa() -> ArrayMesh:
	return _fundir_caixas([
		[Vector3(1.56, 1.08, 1.56), Vector3(0, 2.22, 0), Color(0.98, 1.0, 0.97)],
		[Vector3(1.08, 0.84, 1.08), Vector3(0, 3.0, 0), Color(1.04, 1.05, 1.0)],
	])


func _cor_instancia(tipo: String, x: float, z: float) -> Color:
	# Igual ao item 5: variação subtil por instância, tons da paleta.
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


func _multimesh(nome: String, malha: Mesh, mat: Material, dados: Array, tipo_cor: String) -> MultiMeshInstance3D:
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
	return inst


func _perto_ancora(x: int, z: int) -> bool:
	# Livre junto às âncoras: spawn (raio 4) e destroços / fogueira /
	# abrigo (raio 3) ficam sem vegetação por cima.
	for a in [Vector2i(0, 0), PONTO_DESTROCOS, Vector2i(15, 5), PONTO_ABRIGO]:
		if absi(x - a.x) <= 4 and absi(z - a.y) <= 4:
			return true
	return false


func _construir_vegetacao() -> void:
	var pai := Node3D.new()
	pai.name = "Vegetacao"
	add_child(pai)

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

	# Vento (item 8) SÓ na vegetação, força 0.7; troncos e pedras
	# usam StandardMaterial — nunca vento.
	var mat_tufo := _vento(0.7, 0.5, -0.25, false, COR_FOLHA)
	var mat_arbusto := _vento(0.7, 1.2, 0.0, true, COR_FOLHA)
	var mat_flor := _vento(0.7, 0.63, 0.0, true, Color.WHITE)
	var mat_copa := _vento(0.7, 1.74, 1.68, true, COR_FOLHA)

	var dados_grama: Array = []
	var dados_arbusto: Array = []
	var dados_flor: Array = []
	var dados_pedra: Array = []
	var dados_arvore: Array = []

	# Tufos de grama: varredura de 3 em 3, só em células de grama,
	# fora das âncoras e fora da areia. À escala da ilha grande,
	# a densidade é a mesma do setor (1 tufo por cada ~9 m² de grama).
	for gx in range(-30, 31, 3):
		for gz in range(-30, 31, 3):
			if not _is_land(gx, gz) or _perto_ancora(gx, gz):
				continue
			var item := _grid.get_cell_item(Vector3i(gx, 0, gz))
			if item != ITEM_GRASS and item != ITEM_GRASS_DARK:
				continue
			if _hash2(gx * 2 + 1, gz * 3 + 1) < 0.35:
				continue
			var px := float(gx) + _rng.randf_range(-0.5, 0.5)
			var pz := float(gz) + _rng.randf_range(-0.5, 0.5)
			dados_grama.append([Vector3(px, _chao_y(gx, gz) + 0.25, pz), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.3)])

	# Arbustos, flores, pedras e árvores: posições do setor ×2,5,
	# filtradas por terra e fora das âncoras.
	var arbusto_pos := [Vector2i(-15, -3), Vector2i(-8, -3), Vector2i(20, -3), Vector2i(-13, 0), Vector2i(23, 0), Vector2i(-18, 5), Vector2i(-10, 10), Vector2i(20, 10), Vector2i(-15, -13), Vector2i(8, -15)]
	for c in arbusto_pos:
		if not _is_land(c.x, c.y) or _perto_ancora(c.x, c.y):
			continue
		dados_arbusto.append([Vector3(float(c.x) + _rng.randf_range(-0.3, 0.3), _chao_y(c.x, c.y), float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.1)])

	var flor_pos := [Vector2i(-15, 8), Vector2i(-10, 10), Vector2i(-5, 8), Vector2i(18, 8), Vector2i(23, 8), Vector2i(-18, 10), Vector2i(-13, 3), Vector2i(20, 3), Vector2i(-8, 5), Vector2i(23, 13), Vector2i(-15, 13), Vector2i(18, 13)]
	for c in flor_pos:
		if not _is_land(c.x, c.y) or _perto_ancora(c.x, c.y):
			continue
		dados_flor.append([Vector3(float(c.x) + _rng.randf_range(-0.3, 0.3), _chao_y(c.x, c.y), float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.2)])

	var pedra_pos := [Vector2i(-18, -18), Vector2i(-10, -15), Vector2i(-3, -18), Vector2i(5, -13), Vector2i(13, -18), Vector2i(20, -15), Vector2i(0, -8), Vector2i(15, -10), Vector2i(-18, -8), Vector2i(8, -20), Vector2i(18, -5), Vector2i(-5, -10), Vector2i(-15, 15), Vector2i(8, 15), Vector2i(20, 15), Vector2i(-13, 10), Vector2i(23, 5), Vector2i(-5, 0)]
	for c in pedra_pos:
		if not _is_land(c.x, c.y) or _perto_ancora(c.x, c.y):
			continue
		dados_pedra.append([Vector3(float(c.x) + _rng.randf_range(-0.3, 0.3), _chao_y(c.x, c.y) + 0.2, float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(1.2, 2.4)])
	# Afloramentos no topo do morro (y=2).
	for c in MOUND_CELLS:
		dados_pedra.append([Vector3(float(c.x), 2.2, float(c.y)), _rng.randf_range(0, TAU), _rng.randf_range(1.5, 2.2)])
	# Rocha dura (marcadores de recurso do futuro): 4 pedras maiores.
	for c in ROCHA_DURA:
		dados_pedra.append([Vector3(float(c.x), _chao_y(c.x, c.y) + 0.35, float(c.y)), _rng.randf_range(0, TAU), 2.6])

	var arvore_pos := [Vector2i(-15, -10), Vector2i(20, -13), Vector2i(-13, 8), Vector2i(20, 5), Vector2i(-22, 18), Vector2i(22, 18)]
	for c in arvore_pos:
		if not _is_land(c.x, c.y) or _perto_ancora(c.x, c.y):
			continue
		dados_arvore.append([Vector3(float(c.x), _chao_y(c.x, c.y), float(c.y)), _rng.randf_range(0, TAU), _rng.randf_range(0.9, 1.2)])

	# 2 chunks por tipo (item 5) — nunca um MultiMesh gigante.
	for chunk in range(2):
		var metade_g: int = dados_grama.size() / 2
		pai.add_child(_multimesh("Grama_MM_%d" % chunk, tufo, mat_tufo, (dados_grama as Array).slice(chunk * metade_g, (chunk + 1) * metade_g), "grama"))
		var metade_a: int = dados_arbusto.size() / 2
		pai.add_child(_multimesh("Arbusto_MM_%d" % chunk, arbusto, mat_arbusto, (dados_arbusto as Array).slice(chunk * metade_a, (chunk + 1) * metade_a), "arbusto"))
		var metade_f: int = dados_flor.size() / 2
		pai.add_child(_multimesh("Flor_MM_%d" % chunk, flor, mat_flor, (dados_flor as Array).slice(chunk * metade_f, (chunk + 1) * metade_f), "flor"))
		var metade_p: int = dados_pedra.size() / 2
		pai.add_child(_multimesh("Pedra_MM_%d" % chunk, pedra, _mat_rocha, (dados_pedra as Array).slice(chunk * metade_p, (chunk + 1) * metade_p), "pedra"))
		var metade_ar: int = dados_arvore.size() / 2
		var ar: Array = (dados_arvore as Array).slice(chunk * metade_ar, (chunk + 1) * metade_ar)
		var troncos: Array = []
		for d in ar:
			var dd: Array = d.duplicate()
			dd[0] = Vector3((d[0] as Vector3).x, (d[0] as Vector3).y + 0.84 * float(d[2]), (d[0] as Vector3).z)
			troncos.append(dd)
		pai.add_child(_multimesh("ArvoreTronco_MM_%d" % chunk, tronco, _mat_tronco, troncos, "tronco"))
		pai.add_child(_multimesh("ArvoreCopa_MM_%d" % chunk, copa, mat_copa, ar, "copa"))

	print("ilha_grande: vegetacao tufo=", dados_grama.size(), " arbusto=", dados_arbusto.size(), " flor=", dados_flor.size(), " pedra=", dados_pedra.size(), " arvore=", dados_arvore.size())


func _marcador(nome: String, pos: Vector3, cor: Color) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = pos
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.7, 0.7, 0.7)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	caixa.material = mat
	malha.mesh = caixa
	corpo.add_child(malha)
	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	caixa_forma.size = Vector3(0.7, 0.7, 0.7)
	forma.shape = caixa_forma
	corpo.add_child(forma)
	add_child(corpo)


func _construir_marcadores() -> void:
	# Marcadores das âncoras (só no laboratório): cubos coloridos
	# com colisão, para a sonda de travessia os detetar e para o
	# Marcelo ver onde ficam os pontos da primeira noite.
	_marcador("MarcadorSpawn", Vector3(0, 1.35, 0), COR_CREME)
	_marcador("MarcadorDestrocos", Vector3(PONTO_DESTROCOS.x + 0.5, 1.35, PONTO_DESTROCOS.y + 0.5), COR_DOURADO)
	_marcador("MarcadorFogueira", Vector3(ANCORA_FOGO.x, 1.35, ANCORA_FOGO.z), COR_CORAL)
	_marcador("MarcadorAbrigo", Vector3(PONTO_ABRIGO.x + 0.5, 1.35, PONTO_ABRIGO.y + 0.5), COR_MADEIRA)
	_marcador("MarcadorMorro", Vector3(20.5, 2.35, -7.5), COR_ROCHA)


func _construir() -> void:
	_construir_grid()
	_construir_base()
	_construir_vegetacao()
	_construir_marcadores()
	_rotulo("Ilha Grande 60x60 — protótipo", Vector3(0, 6.0, -32.0), 96, 0.012)
	_rotulo("SPAWN (0,1,0)", Vector3(0, 2.6, 2.5), 64, 0.007)
	_rotulo("DESTROCOS (-22,5)", Vector3(-22, 2.6, 5), 64, 0.007)
	_rotulo("FOGUEIRA (15,5)", Vector3(15, 2.6, 5), 64, 0.007)
	_rotulo("ABRIGO (8,-5)", Vector3(8, 2.6, -5), 64, 0.007)
	_rotulo("MORRO LESTE", Vector3(20.5, 4.6, -7.5), 64, 0.007)
	_rotulo("PRAIA SUL", Vector3(0, 2.6, 26.0), 64, 0.007)
	_rotulo("FLORESTA NORTE", Vector3(0, 2.6, -20.0), 64, 0.007)


func _verificar_regras() -> void:
	# Auditoria interna: espuma só em água vizinha de terra (4 vizinhos),
	# água sem espuma junto à terra, e nenhuma célula de terra isolada.
	var erros := 0
	for x in range(-GRID_HALF, GRID_HALF):
		for z in range(-GRID_HALF, GRID_HALF):
			var item := _grid.get_cell_item(Vector3i(x, -1, z))
			if item == ITEM_FOAM or item == ITEM_WATER:
				var vizinha_terra := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _is_land(x + d.x, z + d.y):
						vizinha_terra = true
				if item == ITEM_FOAM and not vizinha_terra:
					push_error("espuma sem terra vizinha em (%d,%d)" % [x, z])
					erros += 1
				if item == ITEM_WATER and vizinha_terra:
					push_error("água sem espuma junto à terra em (%d,%d)" % [x, z])
					erros += 1
			if _is_land(x, z):
				var tem_vizinho := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _is_land(x + d.x, z + d.y):
						tem_vizinho = true
				if not tem_vizinho:
					push_error("terra órfã em (%d,%d)" % [x, z])
					erros += 1
	print("ilha_grande: verificação de regras — erros=", erros)


func _imprimir_contagem() -> void:
	var total := 0
	for chave in _contagem.keys():
		total += int(_contagem[chave])
	print("ilha_grande: células GridMap por item@Y: ", _contagem, " total=", total)
	var terra := 0
	for chave in _contagem.keys():
		var item := int((chave as String).split("@")[0])
		if item != ITEM_WATER and item != ITEM_FOAM:
			terra += int(_contagem[chave])
	print("ilha_grande: terra=", terra, " agua+espuma=", total - terra)
