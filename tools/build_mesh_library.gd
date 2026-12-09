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
## Colisão: Areia/Grama/variantes = caixa 1x1x1; Agua/Espuma = caixa 1x4x1
## com centro +1.0 (topo a +2.0 acima da célula y=-1: a água bloqueia na
## beira). Topo do chão andável = y 1.0. A malha da água é subida +0.5
## (topo em y=0, encostado na terra) e a da espuma +1.0 (película em
## y=0.03, sobre a água) — sem vão cinza entre a terra e a água.

const Paint := preload("res://tools/paint_textures.gd")

func _std_material(albedo: Texture2D, normal: Texture2D, rough: Texture2D, roughness: float, alpha: float, tint: Color = Color(1, 1, 1)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo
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


func _make_ground_box(mat_top: Material, mat_side: Material) -> Mesh:
	# Bloco do chão: BoxMesh de 1 superfície (mat_top).
	# A ArrayMesh de 2 superfícies (topo mais claro / lados
	# normais, grupo 3) foi REVERTIDA: provado por renders A/B
	# que ela partia cada bloco na diagonal em dois triângulos
	# com sombreamento diferente — nem as tangentes nem tirar
	# o mapa de normal a corrigiram; só o BoxMesh sai limpo
	# (a configuração da era dia.png / max-grafico.png). O
	# topo mais claro fica como tinta uniforme no bloco todo
	# (1.14) e a leitura dos degraus vem do sol, que já
	# escurece as faces laterais — ver o render de teste.
	# mat_side fica por usar (1 material por bloco).
	var mesh := BoxMesh.new()
	mesh.material = mat_top
	mesh.size = Vector3(1, 1, 1)
	return mesh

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
	var mat_sand := _std_material(tex_sand, nrm_sand, rgh_sand, 1.0, 1.0)
	var mat_sand_light := _std_material(tex_sand_light, nrm_sand, rgh_sand, 1.0, 1.0)
	var mat_grass := _std_material(tex_grass, nrm_grass, rgh_grass, 1.0, 1.0)
	var mat_grass_dark := _std_material(tex_grass_dark, nrm_grass, rgh_grass, 1.0, 1.0)
	# Topos mais claros dos blocos do chão (grupo 3): a mesma
	# textura, só com o albedo ~14% mais claro — o topo de cada
	# bloco lê-se mais claro que as faces laterais.
	var top_tint := Color(1.14, 1.12, 1.06)
	var mat_sand_top := _std_material(tex_sand, nrm_sand, rgh_sand, 1.0, 1.0, top_tint)
	var mat_sand_light_top := _std_material(tex_sand_light, nrm_sand, rgh_sand, 1.0, 1.0, top_tint)
	var mat_grass_top := _std_material(tex_grass, nrm_grass, rgh_grass, 1.0, 1.0, top_tint)
	var mat_grass_dark_top := _std_material(tex_grass_dark, nrm_grass, rgh_grass, 1.0, 1.0, top_tint)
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
	var defs := [
		[0, "Areia", _make_ground_box(mat_sand_top, mat_sand), [ground_shape, Transform3D.IDENTITY]],
		[1, "Grama", _make_ground_box(mat_grass_top, mat_grass), [ground_shape, Transform3D.IDENTITY]],
		[2, "Agua", _make_box(mat_water, Vector3(1, 1, 1)), [water_shape, water_shape_xform]],
		[3, "Espuma", _make_box(mat_foam, Vector3(1, 0.06, 1)), [water_shape, water_shape_xform]],
		[4, "AreiaClara", _make_ground_box(mat_sand_light_top, mat_sand_light), [ground_shape, Transform3D.IDENTITY]],
		[5, "GramaEscura", _make_ground_box(mat_grass_dark_top, mat_grass_dark), [ground_shape, Transform3D.IDENTITY]],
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
		print("  item ", i, " ", lib.get_item_name(i), " shapes=", lib.get_item_shapes(i).size() / 2)
	quit()
