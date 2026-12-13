extends Node3D
## Etapa 2 — Expansão da ilha no laboratório (ruínas e caverna, protótipo).
## GridMap 20×16 (x -10..9, z -8..7) com a MESMA MeshLibrary de produção
## (res://mesh_library.res) — nenhuma MeshLibrary nova, nenhum shader
## novo, nenhuma alteração de produção. Setor separado, concetualmente
## a leste da ilha principal, separado por um canal de água; a ilha
## principal (32×32) não é tocada nem cosida a este setor.
## Layout (aprovado na Etapa 1):
##   - canal de água a oeste, x -10..-8 (3 células), água y=-1, espuma
##     onde toca na terra (regra dos 4 vizinhos, como _build_island);
##   - costa a sul, z 5..6 areia/areia clara, z 7 água + espuma;
##   - planalto rochoso a norte, z -8..-2: base y=0 + topo y=1
##     (precedente MOUND_CELLS), grama escura + gradiente terra→rocha;
##   - centro (x 0..6, z -1..4) fica LIVRE para as ruínas da Etapa 3.
## Tiles: os gradientes do item 4 DECIDEM o tipo de tile por célula
## (amostragem do GradientTexture2D + cor mais próxima da paleta);
## vertex colors (item 3) vivem nas malhas fundidas e nas cores por
## instância do MultiMesh — as células do GridMap partilham a malha da
## MeshLibrary e não aceitam tinta por célula (limitação do Godot).
## Vegetação e pedras em MultiMeshInstance3D por chunks (item 5);
## vento (vento_vegetacao.gdshader, item 8) SÓ na vegetação — troncos
## e pedras usam StandardMaterial, nunca vento.
## Variação: FastNoiseLite Perlin seed 61 (itens 2-5) + hash
## determinístico por célula (como _hash2 de scripts/main.gd).

const MESH_LIB := "res://mesh_library.res"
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

# Cores da paleta (PaletaCores, item 1) — nenhuma inventada.
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_TRONCO := Color(0.45, 0.30, 0.16)
const COR_DOURADO := Color(0.93, 0.86, 0.68)
const COR_CREME := Color(1.0, 0.97, 0.88)
const COR_AREIA_CLARA := Color(0.91, 0.80, 0.60)
const COR_GRAMA := Color(0.34, 0.70, 0.34)
const COR_GRAMA_ESCURA := Color(0.28, 0.61, 0.30)
const COR_BASE := Color(0.10, 0.30, 0.40)

# Reserva das ruínas (Etapa 3): sem vegetação, pedras ou árvores.
const RUINAS_MIN := Vector2i(0, -1)
const RUINAS_MAX := Vector2i(6, 4)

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
	_construir()
	_verificar_regras()
	_imprimir_contagem()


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


func _hash2(x: int, z: int) -> float:
	# Igual a scripts/main.gd: ruído determinístico 0..1 por célula.
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)


func _eh_terra(x: int, z: int) -> bool:
	# Terra = retângulo x -7..9, z -8..6 (canal a oeste, faixa de
	# água a sul). Sólido por construção: sem órfãos possíveis.
	return x >= -7 and x <= 9 and z >= -8 and z <= 6


func _eh_planalto(x: int, z: int) -> bool:
	return _eh_terra(x, z) and z <= -2


func _em_ruinas(x: int, z: int) -> bool:
	return x >= RUINAS_MIN.x and x <= RUINAS_MAX.x and z >= RUINAS_MIN.y and z <= RUINAS_MAX.y


func _em_ruinas_novas(x: int, z: int) -> bool:
	# Novas ruinas em producao (2026-12-13): praca 14x13 m ocupa
	# quase todo o setor (global x>=40) e o planalto norte e
	# nivelado pelo main.gd — vegetacao ai dentro tapava os
	# caminhos ou ficava a flutuar sobre o antigo topo y=2,0.
	# A faixa oeste e a costa sul mantem a vegetacao.
	return x >= -6 and z >= -8 and z <= 6


func _chao_y(x: int, z: int) -> float:
	# Topo do chão andável: 2.0 no planalto (célula y=1), 1.0 no resto.
	if not _eh_terra(x, z):
		return -1.0
	return 2.0 if _eh_planalto(x, z) else 1.0


func _cor_mais_proxima(c: Color, candidatos: Array) -> int:
	# Índice do candidato (cor) mais próximo em RGB — é assim que o
	# gradiente decide o tile: a cor amostrada do gradiente escolhe
	# o tile da paleta mais parecido.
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
	# A cor amostrada escolhe areia clara / grama / grama escura.
	var t := clampf(0.5 + _ruido.get_noise_2d(float(x) * 0.6, float(z) * 0.6) * 0.6, 0.0, 1.0)
	var c := _grad_umidade.gradient.sample(t)
	var idx := _cor_mais_proxima(c, [COR_AREIA_CLARA, COR_GRAMA, COR_GRAMA_ESCURA])
	return [ITEM_SAND_LIGHT, ITEM_GRASS, ITEM_GRASS_DARK][idx]


func _tile_por_rocha(x: int, z: int) -> int:
	# gradiente_terra_rocha (item 4): terra (luminância ~0.31) →
	# rocha (luminância ~0.47). Amostrado pelo ruído seed 61; o
	# limiar 0.42 separa o topo claro do topo escuro do planalto
	# (~2/3 escuro, para o planalto ler como rochoso).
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
	for x in range(-10, 10):
		for z in range(-8, 8):
			if _eh_terra(x, z):
				if _eh_planalto(x, z):
					# Base escura (lados do planalto) + topo pelo gradiente.
					_grid.set_cell_item(Vector3i(x, 0, z), ITEM_GRASS_DARK)
					_contar(ITEM_GRASS_DARK, 0)
					var topo := _tile_por_rocha(x, z)
					_grid.set_cell_item(Vector3i(x, 1, z), topo)
					_contar(topo, 1)
				elif z >= 5:
					# Costa a sul: areia / areia clara pelo hash.
					var h := _hash2(x, z)
					var item := ITEM_SAND_LIGHT if h < 0.25 else ITEM_SAND
					_grid.set_cell_item(Vector3i(x, 0, z), item)
					_contar(item, 0)
				else:
					# Centro: rampa de umidade decide o tile.
					var item2 := _tile_por_umidade(x, z)
					_grid.set_cell_item(Vector3i(x, 0, z), item2)
					_contar(item2, 0)
			else:
				# Água. Espuma na beira: água vizinha de terra (4 vizinhos).
				var costa := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _eh_terra(x + d.x, z + d.y):
						costa = true
				var item3 := ITEM_FOAM if costa else ITEM_WATER
				_grid.set_cell_item(Vector3i(x, -1, z), item3)
				_contar(item3, -1)


func _construir_base() -> void:
	# Base de maquete do setor (como BaseIlha): grelha 20×16 centrada
	# em (-0.5, -0.5); a base 21×17 sai 0.5 de cada lado, simétrica.
	var base := MeshInstance3D.new()
	base.name = "BaseSetor"
	var malha := BoxMesh.new()
	malha.size = Vector3(21, 1.5, 17)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_BASE
	malha.material = mat
	base.mesh = malha
	base.position = Vector3(-0.5, -1.75, -0.5)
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


func _multimesh(nome: String, malha: Mesh, mat: Material, dados: Array, tipo_cor: String, visiveis: int = -1) -> MultiMeshInstance3D:
	# Igual ao item 5: um MultiMesh por tipo; visible_instance_count
	# vive no recurso MultiMesh, não no nó.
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
		multi.visible_instance_count = visiveis
	return inst


func _x_terra(px: float) -> float:
	# V2 (varredura 2026-12-12): a célula de terra mais a oeste é
	# x=-7 e ocupa [-7, -6); o jitter a partir de gx=-7 punha
	# centros em x<-7, já sobre a célula de espuma x=-8
	# (Grama_MM_0#3/#4, Flor_MM_0#5). Limitar o centro a x>=-6,9
	# mantém a instância em célula de terra sem mexer no RNG
	# (só as instâncias da costa oeste são afetadas).
	return maxf(px, -6.9)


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

	# Tufos de grama: varredura do setor com jitter, só em terra
	# de grama, fora da reserva das ruínas e fora da costa de areia.
	for gx in range(-7, 10, 2):
		for gz in range(-8, 7, 2):
			if not _eh_terra(gx, gz) or _em_ruinas(gx, gz) or _em_ruinas_novas(gx, gz) or gz >= 5:
				continue
			if _hash2(gx * 2 + 1, gz * 3 + 1) < 0.35:
				continue
			var px := _x_terra(float(gx) + _rng.randf_range(-0.5, 0.5))
			var pz := float(gz) + _rng.randf_range(-0.5, 0.5)
			dados_grama.append([Vector3(px, _chao_y(gx, gz) + 0.25, pz), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.3)])

	# Arbustos: borda sul do planalto e centro-norte, fora das ruínas.
	var arbusto_pos := [Vector2i(-6, -1), Vector2i(-3, -1), Vector2i(8, -1), Vector2i(-5, 0), Vector2i(9, 0), Vector2i(-7, 2), Vector2i(-4, 4), Vector2i(8, 4), Vector2i(-6, -5), Vector2i(3, -6)]
	for c in arbusto_pos:
		if _em_ruinas(c.x, c.y) or _em_ruinas_novas(c.x, c.y):
			continue
		dados_arbusto.append([Vector3(_x_terra(float(c.x) + _rng.randf_range(-0.3, 0.3)), _chao_y(c.x, c.y), float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.1)])

	# Flores: centro-sul, fora das ruínas.
	var flor_pos := [Vector2i(-6, 3), Vector2i(-4, 4), Vector2i(-2, 3), Vector2i(7, 3), Vector2i(9, 3), Vector2i(-7, 4), Vector2i(-5, 1), Vector2i(8, 1), Vector2i(-3, 2), Vector2i(9, 5), Vector2i(-6, 5), Vector2i(7, 5)]
	for c in flor_pos:
		if _em_ruinas(c.x, c.y) or _em_ruinas_novas(c.x, c.y):
			continue
		dados_flor.append([Vector3(_x_terra(float(c.x) + _rng.randf_range(-0.3, 0.3)), _chao_y(c.x, c.y), float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(0.8, 1.2)])

	# Pedras: afloramentos no topo do planalto (y=2) + costa + centro.
	# StandardMaterial rocha — NUNCA vento.
	var pedra_pos := [Vector2i(-7, -7), Vector2i(-4, -6), Vector2i(-1, -7), Vector2i(2, -5), Vector2i(5, -7), Vector2i(8, -6), Vector2i(0, -3), Vector2i(6, -4), Vector2i(-7, -3), Vector2i(3, -8), Vector2i(7, -2), Vector2i(-2, -4), Vector2i(-6, 6), Vector2i(3, 6), Vector2i(8, 6), Vector2i(-5, 4), Vector2i(9, 2), Vector2i(-2, 0)]
	for c in pedra_pos:
		if _em_ruinas(c.x, c.y) or _em_ruinas_novas(c.x, c.y):
			continue
		dados_pedra.append([Vector3(_x_terra(float(c.x) + _rng.randf_range(-0.3, 0.3)), _chao_y(c.x, c.y) + 0.2, float(c.y) + _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, TAU), _rng.randf_range(1.2, 2.4)])

	# Árvores: 2 no planalto, 2 no centro. Tronco StandardMaterial;
	# só a copa leva vento (padrão do item 8).
	var arvore_pos := [Vector2i(-6, -4), Vector2i(8, -5), Vector2i(-5, 3), Vector2i(8, 2)]
	for c in arvore_pos:
		if _em_ruinas_novas(c.x, c.y):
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

	# Faixa de demonstração de visible_instance_count: 8 flores na
	# costa sul, só 4 visíveis (padrão do item 5).
	var demo: Array = []
	for i in range(8):
		# #0 fora da faixa: a 0,6 m para sul (z 6,8) ainda sobrepunha o AABB
		# da pedra Pedra_MM_1#3 (a pedra rodada estende-se até z=7,04; para
		# sul só sairia a z>7,31, já sobre a água). Nova posição (-6,5; 5,0):
		# continua na areia da costa sul (célula z=5), a 1,3 m da faixa,
		# fora do AABB da pedra (z máx. 5,27 < 5,54) e da flor Flor_MM_1#4
		# (x máx. 39,77 < 39,90). Verificado pela sonda de interseções.
		var p := Vector3(-6.5, 1.0, 5.0) if i == 0 else Vector3(-6.0 + float(i) * 1.0, 1.0, 6.2)
		demo.append([p, 0.0, 1.0])
	pai.add_child(_multimesh("DemoFlores", flor, mat_flor, demo, "flor", 4))


func _construir() -> void:
	_construir_grid()
	_construir_base()
	_construir_vegetacao()
	_rotulo("Expansão da Ilha — Etapa 2", Vector3(-0.5, 6.0, -7.5), 96)
	_rotulo("Canal", Vector3(-9.0, 2.4, 0.5), 56)
	_rotulo("Planalto rochoso", Vector3(1.0, 4.6, -7.0), 64)
	_rotulo("Costa sul", Vector3(-2.0, 3.4, 6.5), 56)
	# Rótulo "Ruínas — reservado (Etapa 3)" REMOVIDO na Etapa 4: a
	# Etapa 3 já foi construída e o rótulo marcava uma reserva que
	# já não existe (as ruínas estão no lugar).


func _verificar_regras() -> void:
	# Auditoria interna: espuma só em água vizinha de terra (4 vizinhos)
	# e nenhuma célula de terra isolada na água (regra anti-órfão).
	var erros := 0
	for x in range(-10, 10):
		for z in range(-8, 8):
			var item := _grid.get_cell_item(Vector3i(x, -1, z))
			if item == ITEM_FOAM or item == ITEM_WATER:
				var vizinha_terra := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _eh_terra(x + d.x, z + d.y):
						vizinha_terra = true
				if item == ITEM_FOAM and not vizinha_terra:
					push_error("espuma sem terra vizinha em (%d,%d)" % [x, z])
					erros += 1
				if item == ITEM_WATER and vizinha_terra:
					push_error("água sem espuma junto à terra em (%d,%d)" % [x, z])
					erros += 1
			if _eh_terra(x, z):
				var tem_vizinho := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if _eh_terra(x + d.x, z + d.y):
						tem_vizinho = true
				if not tem_vizinho:
					push_error("terra órfã em (%d,%d)" % [x, z])
					erros += 1
	print("expansao_ilha: verificação de regras — erros=", erros)


func _imprimir_contagem() -> void:
	# Contagem por item e camada Y, para o relatório da Etapa 2.
	var total := 0
	for chave in _contagem.keys():
		total += int(_contagem[chave])
	print("expansao_ilha: células GridMap por item@Y: ", _contagem, " total=", total)
	var terra := 0
	for chave in _contagem.keys():
		var item := int((chave as String).split("@")[0])
		if item != ITEM_WATER and item != ITEM_FOAM:
			terra += int(_contagem[chave])
	print("expansao_ilha: terra=", terra, " agua+espuma=", total - terra)
