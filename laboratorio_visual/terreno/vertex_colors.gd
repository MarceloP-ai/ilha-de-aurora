extends Node3D
## Item 3 — Vertex Colors (laboratório).
## Constrói em runtime uma comparação lado a lado:
##   esquerda = SEM vertex colors (cores de vértice brancas)
##   direita  = COM vertex colors (tons subtis)
## O MESMO material de teste é usado nos dois lados (duplicado em runtime a
## partir do original, com vertex_color_use_as_albedo = true), por isso a
## diferença observada vem só das cores por vértice, sem alterar o albedo.
## Nada aqui toca em res://materiais/, mesh_library.res, scenes/ ou shaders/.
## Variação: FastNoiseLite Perlin seed 61 (família do item 2), amplitude ±6%.

const MAT_GRAMA := "res://materiais/material_terreno_grama.tres"
const MAT_AREIA := "res://materiais/material_terreno_areia.tres"
const MAT_ROCHA := "res://materiais/material_rocha.tres"
const MAT_FOLHA := "res://materiais/material_vegetacao_folha.tres"
const MAT_TRONCO := "res://materiais/material_vegetacao_tronco.tres"

var _ruido := FastNoiseLite.new()


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_construir()


func _vc_material(path: String) -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	var m := load(path) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.vertex_color_use_as_albedo = true
	return d


func _caixa_colorida(tamanho: Vector3, topo: Color, lados: Color, fundo: Color, tons_lado: Dictionary = {}) -> ArrayMesh:
	# BoxMesh (24 vértices, 4 por face) + ARRAY_COLOR por face.
	# A face é decidida pela normal do vértice, por isso funciona seja qual
	# for a ordem das faces na primitiva.
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var src: Array = caixa.surface_get_arrays(0)
	var cores := PackedColorArray()
	cores.resize(src[Mesh.ARRAY_VERTEX].size())
	for i in range(src[Mesh.ARRAY_VERTEX].size()):
		var n: Vector3 = src[Mesh.ARRAY_NORMAL][i]
		var c: Color = lados
		if n.y > 0.9:
			c = topo
		elif n.y < -0.9:
			c = fundo
		elif absf(n.x) > 0.9:
			c = tons_lado.get("x", lados) if n.x > 0.0 else tons_lado.get("-x", lados)
		elif absf(n.z) > 0.9:
			c = tons_lado.get("z", lados) if n.z > 0.0 else tons_lado.get("-z", lados)
		cores[i] = c
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = src[Mesh.ARRAY_VERTEX]
	arr[Mesh.ARRAY_NORMAL] = src[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_TANGENT] = src[Mesh.ARRAY_TANGENT]
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = src[Mesh.ARRAY_TEX_UV]
	arr[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha


func _tom(x: float, z: float, amp: float) -> float:
	# Variação determinista 1 ± amp, a partir do ruído do item 2 (seed 61).
	return 1.0 + _ruido.get_noise_2d(x * 0.6, z * 0.6) * amp


func _bloco(nome: String, pos: Vector3, mat: StandardMaterial3D, topo: Color, lados: Color, fundo: Color, tons_lado: Dictionary = {}) -> void:
	var inst := MeshInstance3D.new()
	inst.name = nome
	inst.mesh = _caixa_colorida(Vector3.ONE, topo, lados, fundo, tons_lado)
	inst.material_override = mat
	inst.position = pos
	add_child(inst)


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


func _construir() -> void:
	var branco := Color(1, 1, 1, 1)
	var mat_grama := _vc_material(MAT_GRAMA)
	var mat_areia := _vc_material(MAT_AREIA)
	var mat_rocha := _vc_material(MAT_ROCHA)
	var mat_folha := _vc_material(MAT_FOLHA)
	var mat_tronco := _vc_material(MAT_TRONCO)

	_rotulo("Vertex Colors — Item 3", Vector3(0, 3.4, -5.6), 96)
	_rotulo("SEM vertex colors", Vector3(-4.5, 2.6, -4.9), 80)
	_rotulo("COM vertex colors", Vector3(4.5, 2.6, -4.9), 80)

	# Grelhas 8 x 2 de grama (z = -2.5, -1.5) e de areia (z = 0.5, 1.5).
	# Controlo à esquerda (x -8.5..-0.5), variante à direita (x 0.5..8.5).
	for lado in range(2):
		var variante := lado == 1
		var x0 := -8.5 if lado == 0 else 0.5
		for col in range(8):
			for fila in range(2):
				var x := x0 + float(col)
				# Grama.
				var z_g := -2.5 + float(fila)
				var t_g := _tom(x, z_g, 0.06) if variante else 1.0
				var topo_g := Color(1.03 * t_g, 1.04 * t_g, 1.02 * t_g) if variante else branco
				var lado_g := Color(0.97 * t_g, 0.98 * t_g, 0.96 * t_g) if variante else branco
				var fundo_g := Color(0.85, 0.85, 0.85) if variante else branco
				_bloco("Grama_%d_%d_%d" % [lado, col, fila], Vector3(x, 0.5, z_g), mat_grama, topo_g, lado_g, fundo_g)
				# Areia (tom ligeiramente mais quente na variante).
				var z_a := 0.5 + float(fila)
				var t_a := _tom(x + 40.0, z_a, 0.05) if variante else 1.0
				var topo_a := Color(1.02 * t_a, 1.01 * t_a, 0.99 * t_a) if variante else branco
				var lado_a := Color(0.97 * t_a, 0.96 * t_a, 0.94 * t_a) if variante else branco
				var fundo_a := Color(0.85, 0.85, 0.85) if variante else branco
				_bloco("Areia_%d_%d_%d" % [lado, col, fila], Vector3(x, 0.5, z_a), mat_areia, topo_a, lado_a, fundo_a)

	# Faixa de transição grama -> areia (z = -0.5): 8 blocos.
	# Colunas 0-3 com material de grama tingido progressivamente de amarelo;
	# colunas 4-7 com material de areia tingido progressivamente de verde.
	for lado in range(2):
		var variante := lado == 1
		var x0 := -8.5 if lado == 0 else 0.5
		for col in range(8):
			var x := x0 + float(col)
			var t := float(col) / 7.0
			if col < 4:
				var f := 1.0
				if variante:
					f = 1.0 + t * 0.05
				var topo := Color(1.02 * f, 1.02, 0.98 * f) if variante else branco
				var lados := Color(0.97 * f, 0.97, 0.94 * f) if variante else branco
				var fundo := Color(0.85, 0.85, 0.85) if variante else branco
				_bloco("Transicao_%d_%d" % [lado, col], Vector3(x, 0.5, -0.5), mat_grama, topo, lados, fundo)
			else:
				var f := 1.0
				if variante:
					f = 1.0 + (1.0 - t) * 0.05
				var topo := Color(0.99 * f, 1.01 * f, 0.98 * f) if variante else branco
				var lados := Color(0.95 * f, 0.97 * f, 0.94 * f) if variante else branco
				var fundo := Color(0.85, 0.85, 0.85) if variante else branco
				_bloco("Transicao_%d_%d" % [lado, col], Vector3(x, 0.5, -0.5), mat_areia, topo, lados, fundo)

	# Rochas com tons discretos por face (z = 3.0): 3 por lado.
	var tons_rocha := {
		"x": Color(1.0, 0.98, 0.96),
		"-x": Color(0.92, 0.94, 0.98),
		"z": Color(0.96, 0.97, 0.97),
		"-z": Color(0.88, 0.90, 0.94),
	}
	var rochas := [
		[Vector3(-6.5, 0.6, 3.0), Vector3(1.4, 1.2, 1.2), 0.3],
		[Vector3(-4.0, 0.5, 3.0), Vector3(1.1, 1.0, 1.1), -0.2],
		[Vector3(-1.5, 0.7, 3.0), Vector3(1.6, 1.4, 1.3), 0.5],
		[Vector3(1.5, 0.7, 3.0), Vector3(1.6, 1.4, 1.3), -0.4],
		[Vector3(4.0, 0.5, 3.0), Vector3(1.1, 1.0, 1.1), 0.25],
		[Vector3(6.5, 0.6, 3.0), Vector3(1.4, 1.2, 1.2), -0.35],
	]
	for i in range(rochas.size()):
		var dados: Array = rochas[i]
		var variante := i >= 3
		var topo := Color(1.08, 1.08, 1.08) if variante else branco
		var lados := branco if not variante else Color(0.97, 0.97, 0.97)
		var fundo := Color(0.8, 0.8, 0.8) if variante else branco
		var tons := tons_rocha if variante else {}
		var inst := MeshInstance3D.new()
		inst.name = "Rocha_%d" % i
		inst.mesh = _caixa_colorida(dados[1], topo, lados, fundo, tons)
		inst.material_override = mat_rocha
		inst.position = dados[0]
		inst.rotation.y = dados[2]
		add_child(inst)

	# Vegetação (z = -3.5): 2 arbustos por lado, tronco + copa.
	# Só incluída porque a variação leve de verde melhora a leitura.
	var arbustos := [
		[Vector3(-6.5, 0, -3.5), 1.0],
		[Vector3(-2.0, 0, -3.5), 0.85],
		[Vector3(2.0, 0, -3.5), 0.85],
		[Vector3(6.5, 0, -3.5), 1.0],
	]
	for i in range(arbustos.size()):
		var dados: Array = arbustos[i]
		var variante := i >= 2
		var centro: Vector3 = dados[0]
		var escala: float = dados[1]
		# Tronco.
		var t_tronco := _tom(centro.x, centro.z, 0.05) if variante else 1.0
		var tronco := MeshInstance3D.new()
		tronco.name = "ArbustoTronco_%d" % i
		tronco.mesh = _caixa_colorida(Vector3(0.3 * escala, 0.9 * escala, 0.3 * escala), Color(t_tronco, t_tronco, t_tronco) if variante else branco, Color(0.95 * t_tronco, 0.95 * t_tronco, 0.95 * t_tronco) if variante else branco, Color(0.8, 0.8, 0.8) if variante else branco)
		tronco.material_override = mat_tronco
		tronco.position = centro + Vector3(0, 0.45 * escala, 0)
		add_child(tronco)
		# Copa com variação leve de verde/amarelo.
		var t_folha := _tom(centro.x + 20.0, centro.z, 0.06) if variante else 1.0
		var copa := MeshInstance3D.new()
		copa.name = "ArbustoCopa_%d" % i
		copa.mesh = _caixa_colorida(Vector3(1.3 * escala, 0.9 * escala, 1.3 * escala), Color(1.02 * t_folha, 1.04 * t_folha, 0.98 * t_folha) if variante else branco, Color(0.97 * t_folha, 0.99 * t_folha, 0.95 * t_folha) if variante else branco, Color(0.8, 0.8, 0.8) if variante else branco)
		copa.material_override = mat_folha
		copa.position = centro + Vector3(0, 1.25 * escala, 0)
		add_child(copa)
