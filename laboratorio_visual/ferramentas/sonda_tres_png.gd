extends SceneTree
## Sonda alteração 3 — os PNGs cozidos em materiais/texturas/ são
## iguais, píxel a píxel, às texturas que o build_mesh_library.gd
## pinta em memória? E qual é o valor numérico de
## TEXTURE_FILTER_NEAREST vs o texture_filter dos .tres?
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/sonda_tres_png.gd

const Paint := preload("res://tools/paint_textures.gd")


func _soma(img: Image) -> String:
	var d := img.get_data()
	var s := 0
	for i in range(d.size()):
		s = (s + int(d[i]) * 31 + i) % 1000000007
	return str(d.size()) + ":" + str(s)


func _comparar(nome: String, a: Image, b: Image) -> void:
	var da := a.get_data()
	var db := b.get_data()
	var iguais := da.size() == db.size()
	var diff := 0
	var maxd := 0
	if iguais:
		for i in range(da.size()):
			var d: int = abs(int(da[i]) - int(db[i]))
			if d != 0:
				diff += 1
				maxd = maxi(maxd, d)
		iguais = diff == 0
	print("PNG ", nome, ": soma_a=", _soma(a), " soma_b=", _soma(b), " iguais=", iguais, " px_diferentes=", diff, " max_d=", maxd)


func _init() -> void:
	print("TEXTURE_FILTER_NEAREST=", BaseMaterial3D.TEXTURE_FILTER_NEAREST, " LINEAR=", BaseMaterial3D.TEXTURE_FILTER_LINEAR)
	for caminho in ["res://materiais/material_terreno_grama.tres", "res://materiais/material_terreno_areia.tres", "res://materiais/material_espuma.tres", "res://materiais/material_agua_simples.tres"]:
		var m: StandardMaterial3D = load(caminho) as StandardMaterial3D
		print(caminho, ": texture_filter=", m.texture_filter, " vc=", m.vertex_color_use_as_albedo, " roughness=", m.roughness, " albedo=", m.albedo_color)
	# Albedos pintados em memória (mesmos argumentos do builder).
	_comparar("tex_grama", Paint.to_texture(Paint.albedo_grass(11, Color(0.27, 0.60, 0.28), Color(0.34, 0.70, 0.34), Color(0.42, 0.78, 0.40))).get_image(), (load("res://materiais/texturas/tex_grama.png") as Texture2D).get_image())
	_comparar("tex_grama_escura", Paint.to_texture(Paint.albedo_grass(12, Color(0.23, 0.53, 0.25), Color(0.28, 0.61, 0.30), Color(0.33, 0.68, 0.34))).get_image(), (load("res://materiais/texturas/tex_grama_escura.png") as Texture2D).get_image())
	_comparar("tex_areia", Paint.to_texture(Paint.albedo_sand(23, Color(0.80, 0.68, 0.46), Color(0.88, 0.76, 0.55), Color(0.94, 0.84, 0.64))).get_image(), (load("res://materiais/texturas/tex_areia.png") as Texture2D).get_image())
	_comparar("tex_areia_clara", Paint.to_texture(Paint.albedo_sand(24, Color(0.84, 0.73, 0.52), Color(0.91, 0.80, 0.60), Color(0.96, 0.86, 0.67))).get_image(), (load("res://materiais/texturas/tex_areia_clara.png") as Texture2D).get_image())
	_comparar("tex_agua", Paint.to_texture(Paint.albedo_water(37, Color(0.11, 0.70, 0.77), Color(0.14, 0.74, 0.80), Color(0.18, 0.78, 0.83))).get_image(), (load("res://materiais/texturas/tex_agua.png") as Texture2D).get_image())
	_comparar("tex_espuma", Paint.to_texture(Paint.albedo_foam(41, Color(0.28, 0.52, 0.66), Color(0.40, 0.66, 0.78), Color(0.58, 0.78, 0.88))).get_image(), (load("res://materiais/texturas/tex_espuma.png") as Texture2D).get_image())
	# Normais e rugosidades.
	_comparar("nrm_grama", Paint.to_texture(Paint.normal_map(11, 0.8)).get_image(), (load("res://materiais/texturas/nrm_grama.png") as Texture2D).get_image())
	_comparar("nrm_areia", Paint.to_texture(Paint.normal_map(23, 0.6)).get_image(), (load("res://materiais/texturas/nrm_areia.png") as Texture2D).get_image())
	_comparar("nrm_agua", Paint.to_texture(Paint.normal_map(37, 0.35)).get_image(), (load("res://materiais/texturas/nrm_agua.png") as Texture2D).get_image())
	_comparar("nrm_espuma", Paint.to_texture(Paint.normal_map(41, 0.5)).get_image(), (load("res://materiais/texturas/nrm_espuma.png") as Texture2D).get_image())
	_comparar("rgh_grama", Paint.to_texture(Paint.roughness_map(51, 0.82, 0.16)).get_image(), (load("res://materiais/texturas/rgh_grama.png") as Texture2D).get_image())
	_comparar("rgh_areia", Paint.to_texture(Paint.roughness_map(52, 0.92, 0.10)).get_image(), (load("res://materiais/texturas/rgh_areia.png") as Texture2D).get_image())
	_comparar("rgh_agua", Paint.to_texture(Paint.roughness_map(53, 0.14, 0.06)).get_image(), (load("res://materiais/texturas/rgh_agua.png") as Texture2D).get_image())
	_comparar("rgh_espuma", Paint.to_texture(Paint.roughness_map(54, 0.50, 0.20)).get_image(), (load("res://materiais/texturas/rgh_espuma.png") as Texture2D).get_image())
	quit(0)
