extends SceneTree
## Gerador da MeshLibrary do Ilha de Aurora — versão máximo gráfico.
## Uso: godot --headless --path . -s res://tools/build_mesh_library.gd
## Guarda a biblioteca em mesh_library.res (formato BINÁRIO do Godot).
## Antes era mesh_library.tres (12,4 MB de texto: as 13 imagens 256x256
## iam como listas decimais de bytes — ~2,6 MB de pixels viravam
## 12,4 MB de texto, e o carregamento demorava 2,8 s só a fazer parse).
## O .res binário tem 2,5 MB, carrega em ~5 ms e tem os pixels
## byte a byte iguais (provado por MD5 das 17 texturas). Por isso o
## .res ENTRA no repositório GitHub e o .tres foi abandonado.
## Tudo original e procedural: texturas 256x256 pintadas por código
## (tools/paint_textures.gd), mapas de normal e de rugosidade gerados
## do ruído, blocos chanfrados (tools/bevel_box.gd) e água com shader
## próprio (water.gdshader). Nenhum asset baixado, nenhuma imagem externa.
## Itens: 0 Areia | 1 Grama | 2 Agua | 3 Espuma | 4 AreiaClara | 5 GramaEscura
## Fase 3: os 4 tiles do chão são ArrayMesh com ARRAY_COLOR por face
## (Item 3: topo/lados/fundo, FastNoiseLite seed 61) e os materiais do
## chão têm vertex_color_use_as_albedo = true. Água (shader) e espuma
## ficam como estavam (BoxMesh, sem vertex colors).
## Colisão: Areia/Grama/variantes = caixa 1x1x1; Agua/Espuma = caixa 1x4x1
## com centro +1.0 (topo a +2.0 acima da célula y=-1: a água bloqueia na
## beira). Topo do chão andável = y 1.0. A malha da água é subida +0.5
## (topo em y=0, encostado na terra) e a da espuma +1.0 (película em
## y=0.03, sobre a água) — sem vão cinza entre a terra e a água.

const Paint := preload("res://tools/paint_textures.gd")

func _std_material(albedo: Texture2D, normal: Texture2D, rough: Texture2D, roughness: float, alpha: float, tint: Color = Color(1, 1, 1), vc: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo
	# Vertex colors (Fase 3 / Itens 3-4): o flag é o que faz o
	# shader multiplicar o albedo pela cor do vértice. Só os
	# materiais do chão o têm a true; água (shader) e espuma não.
	mat.vertex_color_use_as_albedo = vc
	# Mapa de normal reativado (o teste provou que ele NÃO é a
	# causa dos triângulos — a ArrayMesh era; com BoxMesh o
	# chão sai limpo com ou sem normal). Força suave (0.8/0.6).
	mat.normal_texture = normal
	mat.roughness_texture = rough
	mat.roughness = roughness
	mat.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


func _caixa_colorida(caixa: BoxMesh, topo: Color, lados: Color, fundo: Color) -> ArrayMesh:
	# Fase 3 (Item 3) — BoxMesh -> ArrayMesh com ARRAY_COLOR por face.
	# A face é decidida pela normal do vértice (mesmo método do
	# laboratório, vertex_colors.gd). Vértices, normais, tangentes,
	# UVs e índices são copiados tal como estão; o material da
	# superfície é preservado. A cor é UNIFORME por face de propósito:
	# os tiles do GridMap partilham UMA malha por item, por isso a
	# variação por célula do laboratório (±6% por bloco) não cabe
	# aqui — exigiria variantes de item + reatribuir as 5184 células
	# em main.tscn (fora desta fase). Cantos diferentes dentro da
	# mesma face criariam um degrau de cor em cada aresta de tile,
	# porque a malha se repete a cada 1 m.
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
	malha.surface_set_material(0, caixa.material)
	return malha


func _vc_tom(ruido: FastNoiseLite, ox: float, oz: float, amp: float) -> float:
	# Variação determinística 1 ± amp, FastNoiseLite Perlin seed 61
	# (família do item 2, mesma do laboratório). Uma só amostra por
	# material — o tile é partilhado por todas as células — com
	# offsets distintos para cada variante não sair com o mesmo tom.
	return 1.0 + ruido.get_noise_2d(ox, oz) * amp


func _vc_normalizar(topo: Color, lados: Color) -> Array:
	# O .res guarda as cores de vértice em 8 bits: valores > 1.0
	# são cortados para 1.0 e tudo é quantizado a 1/255 (sonda da
	# Fase 3: topo 1.0393 lido de volta como 1.000, fundo 0.85 como
	# 0.847). Para o contraste topo/lados do Item 3 não se perder no
	# corte, normaliza-se o par para o topo ficar no máximo a 1.0 —
	# a razão topo/lados (~1.06) fica intacta.
	var m := maxf(topo.r, maxf(topo.g, topo.b))
	if m > 1.0:
		var s := 1.0 / m
		topo = Color(topo.r * s, topo.g * s, topo.b * s)
		lados = Color(lados.r * s, lados.g * s, lados.b * s)
	return [topo, lados]


func _make_ground_box(mat_top: Material, mat_side: Material, topo: Color, lados: Color, fundo: Color) -> Mesh:
	# Bloco do chão: BoxMesh de 1 superfície (mat_top) convertido
	# para ArrayMesh com vertex colors por face (Item 3). A ArrayMesh
	# de 2 superfícies (topo mais claro / lados normais, grupo 3) foi
	# REVERTIDA: provado por renders A/B que ela partia cada bloco na
	# diagonal em dois triângulos com sombreamento diferente — nem as
	# tangentes nem tirar o mapa de normal a corrigiram; só o BoxMesh
	# sai limpo (a configuração da era dia.png / max-grafico.png). O
	# topo mais claro fica como tinta uniforme no bloco todo
	# (1.14) e a leitura dos degraus vem do sol, que já
	# escurece as faces laterais — ver o render de teste.
	# mat_side fica por usar (1 material por bloco).
	var caixa := BoxMesh.new()
	caixa.material = mat_top
	caixa.size = Vector3(1, 1, 1)
	return _caixa_colorida(caixa, topo, lados, fundo)

func _make_box(mat: Material, size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.material = mat
	mesh.size = size
	return mesh

func _init() -> void:
	# --- Texturas 256px pintadas (cores limpas, saturadas mas suaves) ---
	var tex_grass := Paint.to_texture(Paint.albedo_grass(11, Color(0.27, 0.60, 0.28), Color(0.34, 0.70, 0.34), Color(0.42, 0.78, 0.40)))
	var tex_grass_dark := Paint.to_texture(Paint.albedo_grass(12, Color(0.23, 0.53, 0.25), Color(0.28, 0.61, 0.30), Color(0.33, 0.68, 0.34)))
	var tex_sand := Paint.to_texture(Paint.albedo_sand(23, Color(0.80, 0.68, 0.46), Color(0.88, 0.76, 0.55), Color(0.94, 0.84, 0.64)))
	var tex_sand_light := Paint.to_texture(Paint.albedo_sand(24, Color(0.84, 0.73, 0.52), Color(0.91, 0.80, 0.60), Color(0.96, 0.86, 0.67)))
	var tex_water := Paint.to_texture(Paint.albedo_water(37, Color(0.11, 0.70, 0.77), Color(0.14, 0.74, 0.80), Color(0.18, 0.78, 0.83)))
	# Espuma: cores bem mais azuis e escuras (antes quase branca:
	# escuro 0.42,0.68,0.78 / base 0.60,0.80,0.86 / claro
	# 0.82,0.92,0.96). A película cobria células inteiras da costa
	# com uma textura quase branca — lia-se como placa de neve.
	var tex_foam := Paint.to_texture(Paint.albedo_foam(41, Color(0.28, 0.52, 0.66), Color(0.40, 0.66, 0.78), Color(0.58, 0.78, 0.88)))

	# --- Mapas de normal (relevo SUAVE) e de rugosidade ---
	# Força reduzida (grama 1.6 -> 0.8, areia 1.2 -> 0.6): com a
	# base tangente errada o relevo forte escurecia e acinzentava
	# o chão; mesmo com tangentes certas, o relevo forte num
	# bloco de 1 m lido de longe só suja a cor. O relevo fica
	# como textura subtil, não como sombra.
	var nrm_grass := Paint.to_texture(Paint.normal_map(11, 0.8))
	var nrm_sand := Paint.to_texture(Paint.normal_map(23, 0.6))
	# Normal da água mais suave (0.6 -> 0.35): a textura repete-se
	# igual em cada célula do GridMap, e o relevo forte marcava a
	# grelha como um xadrez na superfície da água.
	var nrm_water := Paint.to_texture(Paint.normal_map(37, 0.35))
	var nrm_foam := Paint.to_texture(Paint.normal_map(41, 0.5))
	var rgh_grass := Paint.to_texture(Paint.roughness_map(51, 0.82, 0.16))
	var rgh_sand := Paint.to_texture(Paint.roughness_map(52, 0.92, 0.10))
	var rgh_water := Paint.to_texture(Paint.roughness_map(53, 0.14, 0.06))
	var rgh_foam := Paint.to_texture(Paint.roughness_map(54, 0.50, 0.20))

	# --- Materiais ---
	# Chão com vertex_color_use_as_albedo=true (Fase 3): sem o flag
	# as cores de vértice não têm efeito nenhum. Água (ShaderMaterial)
	# e espuma ficam como estão.
	var mat_sand := _std_material(tex_sand, nrm_sand, rgh_sand, 1.0, 1.0, Color(1, 1, 1), true)
	var mat_sand_light := _std_material(tex_sand_light, nrm_sand, rgh_sand, 1.0, 1.0, Color(1, 1, 1), true)
	var mat_grass := _std_material(tex_grass, nrm_grass, rgh_grass, 1.0, 1.0, Color(1, 1, 1), true)
	var mat_grass_dark := _std_material(tex_grass_dark, nrm_grass, rgh_grass, 1.0, 1.0, Color(1, 1, 1), true)
	# Topos mais claros dos blocos do chão (grupo 3): a mesma
	# textura, só com o albedo ~14% mais claro — o topo de cada
	# bloco lê-se mais claro que as faces laterais.
	var top_tint := Color(1.14, 1.12, 1.06)
	var mat_sand_top := _std_material(tex_sand, nrm_sand, rgh_sand, 1.0, 1.0, top_tint, true)
	var mat_sand_light_top := _std_material(tex_sand_light, nrm_sand, rgh_sand, 1.0, 1.0, top_tint, true)
	var mat_grass_top := _std_material(tex_grass, nrm_grass, rgh_grass, 1.0, 1.0, top_tint, true)
	var mat_grass_dark_top := _std_material(tex_grass_dark, nrm_grass, rgh_grass, 1.0, 1.0, top_tint, true)
	# Espuma: película fina e azul, nunca branca. Alfa 0.60 -> 0.42
	# (a película cobria células inteiras da costa com 60% de uma
	# textura quase branca — lia-se como placa de neve) e emissão
	# 0.12 -> 0.05 com cor mais azul.
	var mat_foam := _std_material(tex_foam, nrm_foam, rgh_foam, 0.4, 0.42)
	# Espuma: emissão MUITO suave com a própria textura — a emissão
	# é o que a deixava branca a brilhar à noite (a emissão não
	# escurece com a luz). Era 0.35; agora 0.05, e o main.gd ainda
	# a leva a 0 à noite com o fator noite. Alfa 0.72 -> 0.60 ->
	# 0.42 e textura mais azul-escura, para não ler como placa branca.
	mat_foam.emission_enabled = true
	mat_foam.emission_texture = tex_foam
	mat_foam.emission = Color(0.45, 0.68, 0.82)
	mat_foam.emission_energy_multiplier = 0.05

	# Água: ShaderMaterial com o shader próprio (ondas + fresnel).
	var water_shader: Shader = load("res://shaders/water.gdshader")
	var mat_water := ShaderMaterial.new()
	mat_water.shader = water_shader
	mat_water.set_shader_parameter("albedo_texture", tex_water)
	mat_water.set_shader_parameter("normal_texture", nrm_water)
	mat_water.set_shader_parameter("alpha", 0.78)
	# Fixar o valor no material (não só no default do shader):
	# get_shader_parameter devolve null para parâmetros nunca
	# definidos, e a auditoria lê o valor daqui. 0.03 -> 0.015.
	mat_water.set_shader_parameter("wave_amount", 0.015)

	var lib := MeshLibrary.new()
	var ground_shape := BoxShape3D.new()
	ground_shape.size = Vector3(1, 1, 1)
	var water_shape := BoxShape3D.new()
	water_shape.size = Vector3(1, 4, 1)
	var water_shape_xform := Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))

	# Blocos do chão: tinta ~14% mais clara no material do
	# bloco todo (o topo lê-se mais claro que as laterais
	# porque o sol já escurece as faces laterais — ver
	# _make_ground_box, BoxMesh de 1 superfície).
	# A colisão continua sendo a caixa 1x1x1. Espuma: lâmina fina 0.06.
	# --- Tons por face (Fase 3 / Item 3) ---
	# Fórmulas do laboratório (vertex_colors.gd): grama topo
	# (1.03, 1.04, 1.02) / lados (0.97, 0.98, 0.96), amp ±6%;
	# areia topo (1.02, 1.01, 0.99) / lados (0.97, 0.96, 0.94),
	# tom ligeiramente mais quente, amp ±5%; fundo 0.85. O Item 4
	# entra como o tom quente da areia e o verde da grama — a
	# transição grama→areia por célula não cabe no tile partilhado
	# (ver _caixa_colorida).
	var vc_ruido := FastNoiseLite.new()
	vc_ruido.noise_type = FastNoiseLite.TYPE_PERLIN
	vc_ruido.seed = 61
	vc_ruido.frequency = 0.6
	vc_ruido.fractal_octaves = 2
	var t_grama := _vc_tom(vc_ruido, 0.37, 0.53, 0.06)
	var t_grama_esc := _vc_tom(vc_ruido, 120.71, 0.19, 0.06)
	var t_areia := _vc_tom(vc_ruido, 40.61, 0.83, 0.05)
	var t_areia_clara := _vc_tom(vc_ruido, 80.23, 0.47, 0.05)
	var fundo_vc := Color(0.85, 0.85, 0.85)
	var _ng := _vc_normalizar(Color(1.03 * t_grama, 1.04 * t_grama, 1.02 * t_grama), Color(0.97 * t_grama, 0.98 * t_grama, 0.96 * t_grama))
	var topo_grama: Color = _ng[0]
	var lados_grama: Color = _ng[1]
	var _nge := _vc_normalizar(Color(1.03 * t_grama_esc, 1.04 * t_grama_esc, 1.02 * t_grama_esc), Color(0.97 * t_grama_esc, 0.98 * t_grama_esc, 0.96 * t_grama_esc))
	var topo_grama_esc: Color = _nge[0]
	var lados_grama_esc: Color = _nge[1]
	var _na := _vc_normalizar(Color(1.02 * t_areia, 1.01 * t_areia, 0.99 * t_areia), Color(0.97 * t_areia, 0.96 * t_areia, 0.94 * t_areia))
	var topo_areia: Color = _na[0]
	var lados_areia: Color = _na[1]
	var _nac := _vc_normalizar(Color(1.02 * t_areia_clara, 1.01 * t_areia_clara, 0.99 * t_areia_clara), Color(0.97 * t_areia_clara, 0.96 * t_areia_clara, 0.94 * t_areia_clara))
	var topo_areia_clara: Color = _nac[0]
	var lados_areia_clara: Color = _nac[1]
	print("build_mesh_library: tons VC grama=", topo_grama, "/", lados_grama,
		" areia=", topo_areia, "/", lados_areia)

	var defs := [
		[0, "Areia", _make_ground_box(mat_sand_top, mat_sand, topo_areia, lados_areia, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[1, "Grama", _make_ground_box(mat_grass_top, mat_grass, topo_grama, lados_grama, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[2, "Agua", _make_box(mat_water, Vector3(1, 1, 1)), [water_shape, water_shape_xform]],
		[3, "Espuma", _make_box(mat_foam, Vector3(1, 0.06, 1)), [water_shape, water_shape_xform]],
		[4, "AreiaClara", _make_ground_box(mat_sand_light_top, mat_sand_light, topo_areia_clara, lados_areia_clara, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[5, "GramaEscura", _make_ground_box(mat_grass_dark_top, mat_grass_dark, topo_grama_esc, lados_grama_esc, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
	]
	for d in defs:
		var id: int = d[0]
		lib.create_item(id)
		lib.set_item_name(id, d[1])
		lib.set_item_mesh(id, d[2])
		lib.set_item_mesh_transform(id, Transform3D.IDENTITY)
		if id == 2:
			# Água: malha subida +0.5 — o topo da água fica em y=0.0,
			# encostado na base da terra (y=0). Antes o topo era -0.5
			# e havia um vão de 0.5 sem nada entre a terra e a água,
			# onde aparecia a base escura: a faixa cinza sem textura
			# que o Marcelo viu entre a água e a ilha. A colisão não
			# muda (a forma da água continua com centro +1.0).
			lib.set_item_mesh_transform(id, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
		if id == 3:
			# Espuma: película fina sobre a água (topo da água = 0.0),
			# centro a +1.0 da célula y=-1: topo a +0.03, só 0.03 acima
			# da água, sem vão por baixo (antes era +0.53, com 0.5 de
			# vazio escuro por baixo da película transparente).
			lib.set_item_mesh_transform(id, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)))
			lib.set_item_mesh_cast_shadow(id, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		lib.set_item_shapes(id, d[3])

	var err := ResourceSaver.save(lib, "res://mesh_library.res")
	print("build_mesh_library: save err=", err, " items=", lib.get_item_count())
	for i in range(6):
		var m: Mesh = lib.get_item_mesh(i)
		print("  item ", i, " ", lib.get_item_name(i), " mesh=", m.get_class(), " superficies=", m.get_surface_count(), " shapes=", lib.get_item_shapes(i).size() / 2)
	quit()
