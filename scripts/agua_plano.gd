extends Node3D
## Agua B enriquecida (producao, 2026-12-13) — plano unico de
## agua sobre a maquete, aprovado pelo Marcelo a partir da
## previa do laboratorio (AguaOpcoes.md, opcao B) e da pesquisa
## de teto (AguaTetoGodot.md): o maximo recomendado no renderer
## Mobile sem trocar de renderer.
##
## - Shader proprio (shaders/agua_plano.gdshader): profundidade
##   real + Beer-Lambert, refracao, dois normais em scroll
##   cruzado, Fresnel, glitter, Gerstner leve, espuma por
##   profundidade + ruido, causticas no raso, cristas da folha
##   discretas, recorte ao footprint da maquete e saia lateral
##   em gradiente. 2 draw calls (plano + saia).
## - As celulas de agua do GridMap ficam INVISIVEIS (malha do
##   item 2 trocada por malha vazia em runtime): colisao, limites
##   e validacao de posicionamento continuam nas celulas.
## - As celulas de espuma mantem-se visiveis na margem, por cima
##   do plano (render_priority -1 no plano/saia).
## - Dia/noite: night_factor/sunset_factor lidos do ciclo com
##   cache de 0,002 (como o main fazia com o shader antigo).

const SHADER := preload("res://shaders/agua_plano.gdshader")
const TEX_CRISTAS := preload("res://materiais/texturas/agua_superficie.png")
const TEX_CAUSTICAS := preload("res://materiais/texturas/agua_causticas.png")
const TEX_NORMAL := preload("res://materiais/texturas/nrm_agua.png")

# Plano: x -36,5..56,2 (ilha + setor), z -36,5..36,5, y=0,52
# (logo acima do topo das celulas de agua, y=0,5, e abaixo do
# topo da espuma, y=0,53).
const PLANO_CENTRO := Vector3(9.85, 0.52, 0.0)
const PLANO_TAMANHO := Vector2(92.7, 73.0)
const ITEM_AGUA := 2

var _day_night: Node = null
var _mat_plano: ShaderMaterial = null
var _mat_saia: ShaderMaterial = null
var _last_nf := -1.0
var _last_sunset := -1.0


func setup(day_night: Node, grid_map: GridMap) -> void:
	_day_night = day_night
	_esconder_celulas_agua(grid_map)
	_suavizar_espuma(grid_map)
	_mat_plano = _material(0.0)
	_mat_saia = _material(1.0)
	_construir_plano()
	_construir_saia()
	_atualizar_fatores(true)


func get_material() -> ShaderMaterial:
	return _mat_plano


func set_fatores(nf: float, sunset: float) -> void:
	if _mat_plano != null:
		_mat_plano.set_shader_parameter("night_factor", nf)
		_mat_plano.set_shader_parameter("sunset_factor", sunset)
	if _mat_saia != null:
		_mat_saia.set_shader_parameter("night_factor", nf)
		_mat_saia.set_shader_parameter("sunset_factor", sunset)


func _process(_delta: float) -> void:
	_atualizar_fatores(false)


func _atualizar_fatores(forcar: bool) -> void:
	if _day_night == null:
		return
	var nf: float = _day_night.get_night_factor()
	var hh: float = _day_night.get_hour()
	var sunset: float = clampf(1.0 - absf(hh - 18.0) / 2.5, 0.0, 1.0)
	if forcar or absf(nf - _last_nf) > 0.002 \
			or absf(sunset - _last_sunset) > 0.002:
		_last_nf = nf
		_last_sunset = sunset
		set_fatores(nf, sunset)


func _esconder_celulas_agua(grid_map: GridMap) -> void:
	# Malha vazia no item Agua: visual some, formas de colisao
	# do item (1x4x1) ficam — a agua continua a bloquear na
	# beira e a validacao de posicionamento le as celulas.
	if grid_map == null or grid_map.mesh_library == null:
		return
	var lib := grid_map.mesh_library
	if lib.get_item_mesh(ITEM_AGUA) != null \
			and lib.get_item_mesh(ITEM_AGUA).get_surface_count() > 0:
		lib.set_item_mesh(ITEM_AGUA, ArrayMesh.new())


func _suavizar_espuma(grid_map: GridMap) -> void:
	# Com o plano continuo por baixo, a espuma das celulas a
	# alfa 0,55 lia como placas brancas retangulares; 0,34
	# mantem a margem sem marcar a celula.
	if grid_map == null or grid_map.mesh_library == null:
		return
	var mat := grid_map.mesh_library.get_item_mesh(3) \
		.surface_get_material(0) as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("alpha", 0.34)


func _material(saia: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("crest_texture", TEX_CRISTAS)
	m.set_shader_parameter("caustics_texture", TEX_CAUSTICAS)
	m.set_shader_parameter("normal_texture", TEX_NORMAL)
	m.set_shader_parameter("modo_saia", saia)
	# Plano/saia desenham antes das celulas de espuma
	# (transparentes) para a espuma ficar por cima.
	m.render_priority = -1
	return m


func _construir_plano() -> void:
	var plano := MeshInstance3D.new()
	plano.name = "PlanoAgua"
	var pm := PlaneMesh.new()
	pm.size = PLANO_TAMANHO
	# Subdivisao para as ondas Gerstner de vertice (~0,66 m).
	pm.subdivide_width = 140
	pm.subdivide_depth = 110
	plano.mesh = pm
	plano.material_override = _mat_plano
	plano.position = PLANO_CENTRO
	plano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plano)


func _construir_saia() -> void:
	# Saia lateral em volta do footprint unido (ilha + setor),
	# de y=0,52 ate y=-1,02 (topo da base da maquete).
	var contorno: Array[Vector2] = [
		Vector2(-36.5, -36.5), Vector2(36.5, -36.5),
		Vector2(36.5, -16.6), Vector2(56.2, -16.6),
		Vector2(56.2, 16.6), Vector2(36.5, 16.6),
		Vector2(36.5, 36.5), Vector2(-36.5, 36.5),
	]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in range(contorno.size()):
		var a: Vector2 = contorno[i]
		var b: Vector2 = contorno[(i + 1) % contorno.size()]
		var dir := (b - a).normalized()
		var normal := Vector3(dir.y, 0.0, -dir.x)
		var base_i := verts.size()
		verts.append(Vector3(a.x, 0.52, a.y))
		verts.append(Vector3(b.x, 0.52, b.y))
		verts.append(Vector3(b.x, -1.02, b.y))
		verts.append(Vector3(a.x, -1.02, a.y))
		for j in range(4):
			norms.append(normal)
		uvs.append(Vector2(0, 0))
		uvs.append(Vector2(1, 0))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(0, 1))
		idx.append_array([base_i, base_i + 1, base_i + 2,
			base_i, base_i + 2, base_i + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var saia := MeshInstance3D.new()
	saia.name = "SaiaAgua"
	saia.mesh = malha
	saia.material_override = _mat_saia
	saia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(saia)
