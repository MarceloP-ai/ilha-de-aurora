extends Node3D
## Item 4 — GradientTexture2D (laboratório).
## Constrói em runtime uma comparação lado a lado:
##   esquerda = SEM gradiente (mudança abrupta entre dois tons fixos)
##   direita  = COM gradiente (transição contínua amostrada do Gradient)
## O MESMO material de teste é usado nos dois lados — um material branco de
## laboratório (duplicado em runtime a partir do original, sem textura de
## albedo, com vertex_color_use_as_albedo = true) — por isso a diferença
## observada vem só do gradiente, sem alterar nenhum albedo original.
## Os recursos GradientTexture2D aparecem também como textura de albedo em
## painéis próprios (fila de cima), e as combinações pedidas são:
##   Gradiente + Vertex Colors: todas as faixas (a cor do vértice É a amostra
##     do gradiente);
##   Gradiente + NoiseTexture2D: faixa Terra→Rocha, metade direita da rampa e
##     mancha radial (o ruído do item 2, seed 61, perturba a coordenada t).
## Nada aqui toca em res://materiais/, mesh_library.res, scenes/ ou shaders/.
## Cores todas da PaletaCores (nenhuma inventada). "Terra" usa madeira_escura
## (0.42, 0.28, 0.14) — não existe material "terra" separado no jogo.

const MAT_BASE := "res://materiais/material_terreno_grama.tres"
const GRAD_GRAMA_AREIA := "res://materiais/gradientes/gradiente_grama_areia.tres"
const GRAD_GRAMA_TERRA := "res://materiais/gradientes/gradiente_grama_terra.tres"
const GRAD_TERRA_ROCHA := "res://materiais/gradientes/gradiente_terra_rocha.tres"
const RAMPA_UMIDADE := "res://materiais/gradientes/rampa_umidade.tres"
const MANCHA_UMIDADE := "res://materiais/gradientes/mancha_umidade.tres"

# Cores da PaletaCores (ver laboratorio_visual/referencias/paleta_cores.gd).
const COR_GRAMA := Color(0.34, 0.70, 0.34)
const COR_AREIA := Color(0.88, 0.76, 0.55)
const COR_TERRA := Color(0.42, 0.28, 0.14)
const COR_ROCHA := Color(0.45, 0.47, 0.52)

var _ruido := FastNoiseLite.new()


func _ready() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	_ruido.seed = 61
	_ruido.frequency = 0.6
	_ruido.fractal_octaves = 2
	_construir()


func _mat_branco() -> StandardMaterial3D:
	# Cópia local de teste: o original em res://materiais/ nunca é alterado.
	# Sem textura de albedo e com albedo branco, para a cor do vértice ler
	# pura; o gradiente é a única variável entre os dois lados.
	var m := load(MAT_BASE) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.albedo_texture = null
	d.normal_texture = null
	d.roughness_texture = null
	d.albedo_color = Color(1, 1, 1, 1)
	d.vertex_color_use_as_albedo = true
	return d


func _mat_painel(tex: Texture2D) -> StandardMaterial3D:
	# Material de laboratório que mostra o GradientTexture2D como albedo.
	var m := load(MAT_BASE) as StandardMaterial3D
	var d := m.duplicate() as StandardMaterial3D
	d.albedo_texture = tex
	d.normal_texture = null
	d.roughness_texture = null
	d.albedo_color = Color(1, 1, 1, 1)
	d.vertex_color_use_as_albedo = false
	return d


func _caixa_colorida(tamanho: Vector3, topo: Color, lados: Color, fundo: Color, tons_lado: Dictionary = {}) -> ArrayMesh:
	# BoxMesh (24 vértices, 4 por face) + ARRAY_COLOR por face.
	# Padrão reutilizado do item 3 (vertex_colors.gd).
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


func _bloco(nome: String, pos: Vector3, mat: StandardMaterial3D, topo: Color, lados: Color, fundo: Color) -> void:
	var inst := MeshInstance3D.new()
	inst.name = nome
	inst.mesh = _caixa_colorida(Vector3.ONE, topo, lados, fundo)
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


func _gradiente(path: String) -> Gradient:
	var tex := load(path) as GradientTexture2D
	return tex.gradient


func _faixa(nome: String, z: float, grad: Gradient, cor_de: Color, cor_para: Color, com_ruido: bool) -> void:
	# 16 blocos: esquerda (x -8.5..-0.5) SEM gradiente — mudança abrupta a
	# meio; direita (x 0.5..8.5) COM gradiente — amostra do Gradient por bloco.
	# Com ruído, a coordenada t é perturbada (Gradiente + NoiseTexture2D).
	var mat := _mat_branco()
	for lado in range(2):
		var variante := lado == 1
		var x0 := -8.5 if lado == 0 else 0.5
		for col in range(8):
			var x := x0 + float(col)
			var topo: Color
			if not variante:
				topo = cor_de if col < 4 else cor_para
			else:
				var t := float(col) / 7.0
				if com_ruido:
					t = clampf(t + _ruido.get_noise_2d(x * 0.6, z * 0.6) * 0.3, 0.0, 1.0)
				topo = grad.sample(t)
			var lados := Color(topo.r * 0.95, topo.g * 0.95, topo.b * 0.95)
			var fundo := Color(0.8, 0.8, 0.8)
			_bloco("%s_%d_%d" % [nome, lado, col], Vector3(x, 0.5, z), mat, topo, lados, fundo)


func _construir() -> void:
	var g_ga := _gradiente(GRAD_GRAMA_AREIA)
	var g_gt := _gradiente(GRAD_GRAMA_TERRA)
	var g_tr := _gradiente(GRAD_TERRA_ROCHA)
	var g_ru := _gradiente(RAMPA_UMIDADE)
	var g_mu := _gradiente(MANCHA_UMIDADE)

	_rotulo("GradientTexture2D — Item 4", Vector3(0, 6.2, -10.0), 96)
	_rotulo("SEM gradiente", Vector3(-4.5, 2.8, -8.0), 72)
	_rotulo("COM gradiente", Vector3(4.5, 2.8, -8.0), 72)

	# Fila de painéis (z = 10.5, à frente): cada GradientTexture2D como
	# textura de albedo. À frente para os rótulos não colidirem com as faixas.
	var paineis := [
		[GRAD_GRAMA_AREIA, "Grama→Areia", -6.8],
		[GRAD_GRAMA_TERRA, "Grama→Terra", -3.4],
		[GRAD_TERRA_ROCHA, "Terra→Rocha", 0.0],
		[RAMPA_UMIDADE, "Rampa", 3.4],
		[MANCHA_UMIDADE, "Mancha", 6.8],
	]
	for i in range(paineis.size()):
		var dados: Array = paineis[i]
		var tex := load(dados[0]) as GradientTexture2D
		# Laje escura por baixo (BoxMesh 3.3×0.1×1.5, cor madeira_painel).
		var laje := MeshInstance3D.new()
		laje.name = "Laje_%d" % i
		var escuro := Color(0.16, 0.12, 0.08)
		laje.mesh = _caixa_colorida(Vector3(3.3, 0.1, 1.5), escuro, escuro, escuro)
		laje.material_override = _mat_branco()
		laje.position = Vector3(dados[2], 0.05, 10.5)
		add_child(laje)
		# O gradiente em si vai num PlaneMesh: os UVs do PlaneMesh cobrem
		# 0..1 em toda a face, enquanto o topo do BoxMesh só amostra
		# u 1/3..2/3 e v 1/2..1 (verificado por sonda) — com BoxMesh o painel
		# só mostrava o terço central do gradiente.
		var inst := MeshInstance3D.new()
		inst.name = "Painel_%d" % i
		var plano := PlaneMesh.new()
		plano.size = Vector2(3.2, 1.4)
		inst.mesh = plano
		inst.material_override = _mat_painel(tex)
		inst.position = Vector3(dados[2], 0.14, 10.5)
		add_child(inst)
		_rotulo(dados[1], Vector3(dados[2], 0.9, 12.2), 52)

	# Rótulos das faixas, centrados acima de cada fila (não à esquerda: em
	# projeção isométrica os rótulos laterais caíam sobre outras filas).
	_rotulo("Grama → Areia", Vector3(0, 1.7, -7.0), 56)
	_rotulo("Grama → Terra", Vector3(0, 1.7, -4.0), 56)
	_rotulo("Terra → Rocha (+ ruído)", Vector3(0, 1.7, -1.0), 56)
	_rotulo("Rampa de humidade", Vector3(0, 1.7, 2.0), 56)
	_rotulo("Mancha radial (pura | + ruído)", Vector3(0, 1.7, 6.0), 56)

	# Faixas de transição (Gradiente + Vertex Colors).
	_faixa("FaixaGA", -7.0, g_ga, COR_GRAMA, COR_AREIA, false)
	_faixa("FaixaGT", -4.0, g_gt, COR_GRAMA, COR_TERRA, false)
	# Terra → Rocha com ruído (Gradiente + NoiseTexture2D).
	_faixa("FaixaTR", -1.0, g_tr, COR_TERRA, COR_ROCHA, true)

	# Rampa de humidade (z = 2.0): 16 blocos, t = col/15; esquerda pura,
	# direita com ruído (Gradiente + NoiseTexture2D).
	var mat_rampa := _mat_branco()
	for col in range(16):
		var x := -8.5 + float(col)
		var t := float(col) / 15.0
		if col >= 8:
			t = clampf(t + _ruido.get_noise_2d(x * 0.6, 2.0 * 0.6) * 0.2, 0.0, 1.0)
		var topo := g_ru.sample(t)
		var lados := Color(topo.r * 0.95, topo.g * 0.95, topo.b * 0.95)
		_bloco("Rampa_%d" % col, Vector3(x, 0.5, 2.0), mat_rampa, topo, lados, Color(0.8, 0.8, 0.8))

	# Mancha radial: duas grelhas 5×5 (centros -4.5 e 4.5, z = 6.0).
	# Esquerda: radial pura. Direita: radial + ruído (Gradiente + Noise).
	var mat_mancha := _mat_branco()
	for gz in range(5):
		for gx in range(5):
			# Esquerda: amostra radial pura.
			var xc := -6.5 + float(gx)
			var zc := 4.0 + float(gz)
			var dist_c := Vector2(xc - -4.5, zc - 6.0).length() / 2.83
			var topo_c := g_mu.sample(clampf(dist_c, 0.0, 1.0))
			_bloco("ManchaPura_%d_%d" % [gx, gz], Vector3(xc, 0.5, zc), mat_mancha, topo_c, Color(topo_c.r * 0.95, topo_c.g * 0.95, topo_c.b * 0.95), Color(0.8, 0.8, 0.8))
			# Direita: amostra radial + ruído.
			var xv := 2.5 + float(gx)
			var zv := 4.0 + float(gz)
			var dist := Vector2(xv - 4.5, zv - 6.0).length() / 2.83
			var tv := clampf(dist + _ruido.get_noise_2d(xv * 0.6, zv * 0.6) * 0.12, 0.0, 1.0)
			var topo_v := g_mu.sample(tv)
			var lados_v := Color(topo_v.r * 0.95, topo_v.g * 0.95, topo_v.b * 0.95)
			_bloco("Mancha_%d_%d" % [gx, gz], Vector3(xv, 0.5, zv), mat_mancha, topo_v, lados_v, Color(0.8, 0.8, 0.8))
