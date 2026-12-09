extends Node3D
## Item 8 — ShaderMaterial (laboratório).
## Comparação lado a lado, mesma câmera, luz e texturas:
##   atrás = ÁGUA: esquerda "atual" (res://shaders/water.gdshader),
##           direita "refinada" (lab agua_refinada.gdshader, NORMAL_MAP
##           + fresnel/alfa lateral como uniforms, mesmos valores).
##   3 filas = VENTO: 0.0 (controlo, StandardMaterial) / 0.5 / 1.0,
##           com grama, arbustos, flores, árvores (só a copa) e pedras
##           (controlo — StandardMaterial, nunca com vento).
## O shader de vento (vento_vegetacao.gdshader) só desloca vértices:
## amplitude máxima 0.06 m no topo com força 1.0; a base fica presa
## ao chão; a fase vem da posição no mundo. Nada aqui toca em
## res://shaders/water.gdshader, mesh_library.res, scenes/, scripts/,
## tools/ ou materiais/ (originais). Variação: FastNoiseLite Perlin
## seed 61 (itens 2-5) para tons por instância; posições fixas.

const MAT_AREIA := "res://materiais/material_terreno_areia.tres"
const MAT_FOLHA := "res://materiais/material_vegetacao_folha.tres"
const MAT_TRONCO := "res://materiais/material_vegetacao_tronco.tres"
const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_ESPUMA := "res://materiais/material_espuma.tres"
const TEX_AGUA := "res://materiais/texturas/tex_agua.png"
const NRM_AGUA := "res://materiais/texturas/nrm_agua.png"
const NRM_GRAMA := "res://materiais/texturas/nrm_grama.png"
const RGH_GRAMA := "res://materiais/texturas/rgh_grama.png"
const SHADER_AGUA_ATUAL := "res://shaders/water.gdshader"
const SHADER_AGUA_REFINADA := "res://laboratorio_visual/shaders/agua_refinada.gdshader"
const SHADER_VENTO := "res://laboratorio_visual/shaders/vento_vegetacao.gdshader"

# Cores da paleta (PaletaCores, item 1) — nenhuma inventada.
const COR_FOLHA := Color(0.32, 0.58, 0.18)
const COR_TRONCO := Color(0.45, 0.30, 0.16)
const COR_DOURADO := Color(0.93, 0.86, 0.68)
const COR_CREME := Color(1.0, 0.97, 0.88)

var _ruido := FastNoiseLite.new()
var _mat_folha: StandardMaterial3D
var _mat_rocha: StandardMaterial3D
var _mat_tronco: StandardMaterial3D
var _mat_areia: StandardMaterial3D
var _mat_espuma: StandardMaterial3D
var _tex_agua: Texture2D
var _nrm_agua: Texture2D
var _nrm_grama: Texture2D
var _rgh_grama: Texture2D


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_mat_folha = _vc_material(MAT_FOLHA)
	_mat_rocha = _vc_material(MAT_ROCHA)
	_mat_tronco = _vc_material(MAT_TRONCO)
	_mat_areia = load(MAT_AREIA) as StandardMaterial3D
	_mat_espuma = load(MAT_ESPUMA) as StandardMaterial3D
	_tex_agua = load(TEX_AGUA) as Texture2D
	_nrm_agua = load(NRM_AGUA) as Texture2D
	_nrm_grama = load(NRM_GRAMA) as Texture2D
	_rgh_grama = load(RGH_GRAMA) as Texture2D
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
	# Mesmo padrão do item 5: funde BoxMesh com ARRAY_COLOR.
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
	# Base 1.08x0.72x1.08 + topo 0.72x0.6x0.72 (como Grama.tscn);
	# y local 0..1.20 — base_y 0, altura 1.20 no shader de vento.
	return _fundir_caixas([
		[Vector3(1.08, 0.72, 1.08), Vector3(0, 0.36, 0), Color(0.97, 1.0, 0.95)],
		[Vector3(0.72, 0.6, 0.72), Vector3(0, 0.90, 0), Color(1.03, 1.05, 0.98)],
	])


func _malha_flor() -> ArrayMesh:
	# Flor low-poly do item 5: caule verde, pétalas douradas, centro
	# creme. Cores VIVEM nos vértices; y local 0..0.63.
	return _fundir_caixas([
		[Vector3(0.08, 0.5, 0.08), Vector3(0, 0.25, 0), COR_FOLHA],
		[Vector3(0.24, 0.08, 0.24), Vector3(0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(-0.15, 0.54, 0), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, 0.15), COR_DOURADO],
		[Vector3(0.24, 0.08, 0.24), Vector3(0, 0.54, -0.15), COR_DOURADO],
		[Vector3(0.12, 0.1, 0.12), Vector3(0, 0.58, 0), COR_CREME],
	])


func _malha_copa() -> ArrayMesh:
	# Copa 1.56x1.08x1.56 + topo 1.08x0.84x1.08 (como Arvores.tscn);
	# y local 1.68..3.42 — base_y 1.68, altura 1.74 no shader de vento.
	return _fundir_caixas([
		[Vector3(1.56, 1.08, 1.56), Vector3(0, 2.22, 0), Color(0.98, 1.0, 0.97)],
		[Vector3(1.08, 0.84, 1.08), Vector3(0, 3.0, 0), Color(1.04, 1.05, 1.0)],
	])


func _agua(shader_path: String, refinada: bool) -> ShaderMaterial:
	# Água com os parâmetros padronizados do item 8 — os mesmos valores
	# da produção (tools/build_mesh_library.gd): alfa 0.78,
	# wave_amount 0.015, wave_speed 0.35, sky_tint (0.75, 0.90, 1.0).
	var m := ShaderMaterial.new()
	m.shader = load(shader_path) as Shader
	m.set_shader_parameter("albedo_texture", _tex_agua)
	m.set_shader_parameter("normal_texture", _nrm_agua)
	m.set_shader_parameter("sky_tint", Vector4(0.75, 0.90, 1.0, 1.0))
	m.set_shader_parameter("wave_speed", 0.35)
	m.set_shader_parameter("wave_amount", 0.015)
	m.set_shader_parameter("alpha", 0.78)
	m.set_shader_parameter("night_factor", 0.0)
	m.set_shader_parameter("sunset_factor", 0.0)
	if refinada:
		m.set_shader_parameter("fresnel_strength", 0.22)
		m.set_shader_parameter("side_alpha", 0.92)
	return m


func _vento(forca: float, altura: float, base_y: float, usar_cor_vertice: bool, albedo: Color) -> ShaderMaterial:
	# Um ShaderMaterial por combinação (força × tipo): o shader é um
	# só ficheiro (vento_vegetacao.gdshader), os parâmetros variam.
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


func _chao_peca(nome: String, tamanho: Vector3, pos: Vector3) -> void:
	var chao := MeshInstance3D.new()
	chao.name = nome
	var malha := BoxMesh.new()
	malha.size = tamanho
	malha.material = _mat_areia
	chao.mesh = malha
	chao.position = pos
	add_child(chao)


func _caixa(nome: String, tamanho: Vector3, mat: Material, pos: Vector3, pai: Node) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.name = nome
	var malha := BoxMesh.new()
	malha.size = tamanho
	no.mesh = malha
	no.material_override = mat
	no.position = pos
	pai.add_child(no)
	return no


func _malha_no(nome: String, malha: Mesh, mat: Material, pos: Vector3, esc: float, pai: Node) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = malha
	no.material_override = mat
	no.position = pos
	no.scale = Vector3(esc, esc, esc)
	pai.add_child(no)
	return no


func _piscina(pai: Node, cx: float, refinada: bool, rotulo: String) -> void:
	# Uma piscina de teste: margem de areia ATRÁS + água + espuma na
	# fronteira + rocha. A areia é só uma faixa (7x1x1.5): a base de
	# areia NÃO pode ficar debaixo da água — os dois topos a y=0
	# lutavam em profundidade (z-fighting) e a água sumia em manchas
	# conforme a ondulação do vértice (correção do item 8).
	var areia := _caixa("AreiaBase", Vector3(7, 1, 1.5), _mat_areia, Vector3(cx, -0.5, -8.25), pai)
	areia.name = ("AreiaBase_Refinada" if refinada else "AreiaBase_Atual")
	_caixa("Agua_Refinada" if refinada else "Agua_Atual", Vector3(7, 0.3, 3.5),
		_agua(SHADER_AGUA_REFINADA if refinada else SHADER_AGUA_ATUAL, refinada),
		Vector3(cx, -0.15, -5.75), pai)
	_caixa("Espuma_Refinada" if refinada else "Espuma_Atual", Vector3(7, 0.06, 0.5),
		_mat_espuma, Vector3(cx, 0.03, -7.4), pai)
	_caixa("RochaPiscina_Refinada" if refinada else "RochaPiscina_Atual",
		Vector3(0.7, 0.6, 0.7), _mat_rocha, Vector3(cx + 2.6, 0.3, -8.2), pai)
	_rotulo(rotulo, Vector3(cx, 2.2, -8.9), 64)


func _fila_vento(pai: Node, z: float, forca: float, rotulo: String) -> void:
	# Uma fila de vegetação com a mesma força de vento: tufos, arbustos,
	# flores, árvore (tronco SEM vento + copa COM vento) e pedras
	# (controlo — StandardMaterial, nunca com vento).
	var tufo := BoxMesh.new()
	tufo.size = Vector3(0.15, 0.5, 0.15)
	var arbusto := _malha_arbusto()
	var flor := _malha_flor()
	var copa := _malha_copa()
	var pedra := BoxMesh.new()
	pedra.size = Vector3(0.5, 0.4, 0.5)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.11
	tronco.bottom_radius = 0.14
	tronco.height = 1.68

	# O controlo usa O MESMO shader de vento com força 0.0: a única
	# variável entre filas é o vento. (Usar o StandardMaterial no
	# controlo falsearia a comparação na VM: o StandardMaterial
	# ignora normal maps no caminho Compatibility/llvmpipe, mas o
	# ShaderMaterial honra NORMAL_MAP — item 2. No S24, Mobile/
	# Vulkan, os dois lados usam normal maps.)
	var mat_tufo: Material = _vento(forca, 0.5, -0.25, false, COR_FOLHA)
	var mat_arbusto: Material = _vento(forca, 1.2, 0.0, true, COR_FOLHA)
	var mat_flor: Material = _vento(forca, 0.63, 0.0, true, Color.WHITE)
	var mat_copa: Material = _vento(forca, 1.74, 1.68, true, COR_FOLHA)

	var tufos_x := [-11.0, -10.5, -10.0, -9.5, -9.0]
	var tufos_dz := [-0.3, 0.2, -0.1, 0.3, 0.0]
	var tufos_esc := [1.0, 1.3, 0.8, 1.2, 1.1]
	for i in range(5):
		_malha_no("Tufo_%d" % i, tufo, mat_tufo,
			Vector3(tufos_x[i], 0.25, z + tufos_dz[i]), tufos_esc[i], pai)
	_malha_no("Arbusto_0", arbusto, mat_arbusto, Vector3(-6.8, 0, z), 1.0, pai)
	_malha_no("Arbusto_1", arbusto, mat_arbusto, Vector3(-5.4, 0, z + 0.2), 0.85, pai)
	var flores_x := [-2.6, -1.9, -1.2, -0.5]
	var flores_dz := [-0.2, 0.15, -0.1, 0.2]
	for i in range(4):
		_malha_no("Flor_%d" % i, flor, mat_flor,
			Vector3(flores_x[i], 0, z + flores_dz[i]), 1.0, pai)
	# Árvore: tronco SEMPRE StandardMaterial; só a copa leva vento.
	_malha_no("Tronco", tronco, _mat_tronco, Vector3(2.5, 0.84, z), 1.0, pai)
	_malha_no("Copa", copa, mat_copa, Vector3(2.5, 0, z), 1.0, pai)
	# Pedras: controlo — StandardMaterial nas 3 filas, sem vento.
	_malha_no("Pedra_0", pedra, _mat_rocha, Vector3(6.5, 0.2, z + 0.3), 1.2, pai)
	_malha_no("Pedra_1", pedra, _mat_rocha, Vector3(7.7, 0.2, z - 0.2), 0.9, pai)
	_rotulo(rotulo, Vector3(-13.6, 1.6, z), 64)


func _construir() -> void:
	# Chão de areia (material original, só lido) em 4 peças, com dois
	# buracos rectangulares (x -10..-3 e 3..10, z -9..-4) onde ficam
	# as piscinas: a água fica à face do chão (topo y=0), como na
	# AguaTeste e na ilha — sem o buraco, o chão tapava a água.
	_chao_peca("ChaoFrente", Vector3(30, 1, 13.5), Vector3(0, -0.5, 2.75))
	_chao_peca("ChaoTrasEsq", Vector3(5, 1, 5.5), Vector3(-12.5, -0.5, -6.75))
	_chao_peca("ChaoTrasMeio", Vector3(6, 1, 5.5), Vector3(0, -0.5, -6.75))
	_chao_peca("ChaoTrasDir", Vector3(5, 1, 5.5), Vector3(12.5, -0.5, -6.75))

	_rotulo("ShaderMaterial — Item 8", Vector3(0, 5.6, -9.2), 96)
	_rotulo("Água atual vs água refinada · vento 0 / 0.5 / 1.0", Vector3(0, 4.4, -9.2), 56)

	# Água: duas piscinas lado a lado, atrás.
	_piscina(self, -6.5, false, "Água atual")
	_piscina(self, 6.5, true, "Água refinada")

	# Vento: 3 filas — controlo, 0.5 e 1.0.
	_fila_vento(self, -1.0, 0.0, "Sem vento (controlo)")
	_fila_vento(self, 2.5, 0.5, "Vento 0.5")
	_fila_vento(self, 6.0, 1.0, "Vento 1.0")

	# Rótulos das colunas, à frente.
	_rotulo("Grama", Vector3(-10.0, 0.9, 8.8), 56)
	_rotulo("Arbustos", Vector3(-6.1, 0.9, 8.8), 56)
	_rotulo("Flores", Vector3(-1.5, 0.9, 8.8), 56)
	_rotulo("Árvores — só a copa", Vector3(2.5, 0.9, 8.8), 56)
	_rotulo("Pedras (sem vento)", Vector3(7.1, 0.9, 8.8), 56)
