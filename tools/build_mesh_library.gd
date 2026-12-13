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
## Migração .tres (recomendação 3): os materiais do terreno já NÃO
## são gémeos construídos aqui em código — o construtor carrega os
## StandardMaterial3D do Item 1 em res://materiais/ (a única fonte
## da verdade; mudar um .tres e regenerar muda o jogo). A sonda
## sonda_tres_png.gd provou que os PNGs cozidos são píxel a píxel
## iguais às texturas pintadas em memória (0 píxeis diferentes em
## 14 texturas) e que os .tres já traziam os mesmos valores dos
## gémeos (tinta de topo 1.14/1.12/1.06, roughness 1.0, filtro
## NEAREST, espuma alfa 0.42 + emissão 0.05). Só faltava nos .tres
## o flag vertex_color_use_as_albedo (Fase 3) — agora lá está.
## Exceção: a ÁGUA continua com o ShaderMaterial (water.gdshader);
## o material_agua_simples.tres é StandardMaterial3D e NÃO
## equivale ao shader — fica só no laboratório. As texturas do
## shader (albedo/normal) passam a ser os PNGs cozidos, que são
## idênticos aos pintados em memória.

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


func _caixa_bloco(mat: Material, topo: Color, lados: Color, fundo: Color) -> ArrayMesh:
	# v3 (2026-12-13, folhas de referência do Marcelo): cubo manual de
	# 1 superfície com atlas 512x256 (metade esquerda = topo, direita
	# = lado): grama com tufos em cima e terra com grama a escorrer
	# nos lados; areia com conchas em cima e estratos nos lados.
	# 2 superfícies custavam +125 draw calls no spawn (medido
	# 329 -> 454); o atlas mantém o custo da v2. Cada face nasce com
	# normal/tangente/UV próprios (v=0 no topo da face lateral, para
	# o escorrer da grama ficar em cima; UV com margem anti-sangria
	# entre metades do atlas). Vertex colors por face (Fase 3).
	var h := 0.5
	# [normal, tangente(+U), cantos TL/TR/BR/BL vistos de fora, cor, topo?]
	var faces := [
		[Vector3.UP, Vector3.RIGHT, [Vector3(-h, h, -h), Vector3(h, h, -h), Vector3(h, h, h), Vector3(-h, h, h)], topo, true],
		[Vector3(0, 0, 1), Vector3.RIGHT, [Vector3(-h, h, h), Vector3(h, h, h), Vector3(h, -h, h), Vector3(-h, -h, h)], lados, false],
		[Vector3(0, 0, -1), Vector3.LEFT, [Vector3(h, h, -h), Vector3(-h, h, -h), Vector3(-h, -h, -h), Vector3(h, -h, -h)], lados, false],
		[Vector3.RIGHT, Vector3(0, 0, -1), [Vector3(h, h, h), Vector3(h, h, -h), Vector3(h, -h, -h), Vector3(h, -h, h)], lados, false],
		[Vector3.LEFT, Vector3(0, 0, 1), [Vector3(-h, h, -h), Vector3(-h, h, h), Vector3(-h, -h, h), Vector3(-h, -h, -h)], lados, false],
		[Vector3.DOWN, Vector3.RIGHT, [Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(h, -h, -h), Vector3(-h, -h, -h)], fundo, false],
	]
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tangs := PackedFloat32Array()
	var cores := PackedColorArray()
	var tex_uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for f in faces:
		var base_i := verts.size()
		var normal: Vector3 = f[0]
		var tang: Vector3 = f[1]
		var cantos: Array = f[2]
		var cor: Color = f[3]
		var u0 := 0.002 if bool(f[4]) else 0.502
		var u1 := 0.498 if bool(f[4]) else 0.998
		var uvs := [Vector2(u0, 0.002), Vector2(u1, 0.002), Vector2(u1, 0.998), Vector2(u0, 0.998)]
		for i in range(4):
			verts.append(cantos[i])
			norms.append(normal)
			tangs.append_array([tang.x, tang.y, tang.z, 1.0])
			cores.append(cor)
			tex_uv.append(uvs[i])
		idx.append_array([base_i, base_i + 1, base_i + 2, base_i, base_i + 2, base_i + 3])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tangs
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = tex_uv
	arr[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malha.surface_set_material(0, mat)
	return malha

func _make_box(mat: Material, size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.material = mat
	mesh.size = size
	return mesh

func _init() -> void:
	# --- Materiais do Item 1 (.tres, única fonte da verdade) ---
	# Os 4 do chão já trazem a tinta de topo (1.14, 1.12, 1.06), o
	# filtro NEAREST e o flag vertex_color_use_as_albedo (Fase 3);
	# a espuma traz alfa 0.42 + emissão 0.05. Os gémeos em código
	# foram removidos — mudar um .tres e regenerar muda o jogo.
	var mat_sand_top: StandardMaterial3D = load("res://materiais/material_terreno_areia.tres")
	var mat_sand_light_top: StandardMaterial3D = load("res://materiais/material_terreno_areia_clara.tres")
	var mat_grass_top: StandardMaterial3D = load("res://materiais/material_terreno_grama.tres")
	var mat_grass_dark_top: StandardMaterial3D = load("res://materiais/material_terreno_grama_escura.tres")
	# Espuma: ShaderMaterial proprio (faixa da folha, UV do mundo).
	var mat_foam := ShaderMaterial.new()
	mat_foam.shader = load("res://shaders/espuma.gdshader")
	mat_foam.set_shader_parameter("foam_texture", load("res://materiais/texturas/espuma_faixa.png") as Texture2D)
	mat_foam.set_shader_parameter("alpha", 0.55)

	# Água: ShaderMaterial com o shader próprio (ondas + fresnel).
	# As texturas passam a ser os PNGs cozidos (idênticos aos
	# pintados em memória — ver sonda_tres_png.gd).
	var water_shader: Shader = load("res://shaders/water.gdshader")
	var mat_water := ShaderMaterial.new()
	mat_water.shader = water_shader
	mat_water.set_shader_parameter("albedo_texture", load("res://materiais/texturas/agua_superficie.png") as Texture2D)
	mat_water.set_shader_parameter("deep_texture", load("res://materiais/texturas/agua_profunda.png") as Texture2D)
	mat_water.set_shader_parameter("caustics_texture", load("res://materiais/texturas/agua_causticas.png") as Texture2D)
	mat_water.set_shader_parameter("bubbles_texture", load("res://materiais/texturas/agua_bolhas.png") as Texture2D)
	mat_water.set_shader_parameter("normal_texture", load("res://materiais/texturas/nrm_agua.png") as Texture2D)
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
		[0, "Areia", _caixa_bloco(mat_sand_top, topo_areia, lados_areia, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[1, "Grama", _caixa_bloco(mat_grass_top, topo_grama, lados_grama, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[2, "Agua", _make_box(mat_water, Vector3(1, 1, 1)), [water_shape, water_shape_xform]],
		[3, "Espuma", _make_box(mat_foam, Vector3(1, 0.06, 1)), [water_shape, water_shape_xform]],
		[4, "AreiaClara", _caixa_bloco(mat_sand_light_top, topo_areia_clara, lados_areia_clara, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
		[5, "GramaEscura", _caixa_bloco(mat_grass_dark_top, topo_grama_esc, lados_grama_esc, fundo_vc), [ground_shape, Transform3D.IDENTITY]],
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
