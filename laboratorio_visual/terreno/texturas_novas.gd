extends Node3D
## TexturasNovas — prévia ANTES (materiais atuais) vs DEPOIS (pintor v2).
## Tudo gerado em runtime pelo tools/pintar_texturas_novas.gd: nenhum PNG
## novo no repositório, nenhuma textura externa.
## Fileiras: rocha, grama, grama escura, areia, areia clara.
## Atrás: maqueta do teto da caverna — ANTES com UV 0..1 numa laje de
## 10 m (o defeito da captura do S24) vs DEPOIS com a rocha nova e UV
## repetido (1 tile por 2,5 m). À frente: maqueta do planalto — grama
## escura com afloramentos de rocha nova.

const Pintor := preload("res://tools/pintar_texturas_novas.gd")

const MATERIAIS := [
	["rocha", "res://materiais/material_rocha.tres", "Rocha"],
	["grama", "res://materiais/material_terreno_grama.tres", "Grama"],
	["grama_escura", "res://materiais/material_terreno_grama_escura.tres", "Grama escura"],
	["areia", "res://materiais/material_terreno_areia.tres", "Areia"],
	["areia_clara", "res://materiais/material_terreno_areia_clara.tres", "Areia clara"],
]

func _novo_material(nome: String) -> StandardMaterial3D:
	var conjunto: Array = Pintor.material_set(nome)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Pintor.to_texture(conjunto[0])
	m.normal_texture = Pintor.to_texture(conjunto[1])
	m.roughness_texture = Pintor.to_texture(conjunto[2])
	m.albedo_color = Color(1.14, 1.12, 1.06, 1)
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m

func _caixa(pos: Vector3, tamanho: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

# Laje plana com UV repetido: 1 tile de textura por `tile` m.
# tile = 4,0 m na maqueta do teto: com 2,5 m as células Voronoi
# (7 por tile) ficavam com ~0,36 m e liam como "pedras de calçada";
# com 4,0 m ficam com ~0,57 m, como na caixa de referência 4x4 m.
func _laje_uv_repetido(pos: Vector3, largura: float, profundidade: float, mat: Material, tile: float = 2.5) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var hx := largura * 0.5
	var hz := profundidade * 0.5
	var cantos := [
		[Vector3(-hx, 0, -hz), Vector2(0, 0)],
		[Vector3(hx, 0, -hz), Vector2(largura / tile, 0)],
		[Vector3(hx, 0, hz), Vector2(largura / tile, profundidade / tile)],
		[Vector3(-hx, 0, hz), Vector2(0, profundidade / tile)],
	]
	for c in cantos:
		st.set_uv(c[1])
		st.add_vertex(c[0])
	st.add_index(0)
	st.add_index(1)
	st.add_index(2)
	st.add_index(0)
	st.add_index(2)
	st.add_index(3)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	return mi

func _rotulo(texto: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.12, 0.10, 0.08)
	l.outline_size = 8
	l.outline_modulate = Color(1, 0.97, 0.88)
	l.position = pos
	return l

func _ready() -> void:
	# Rótulos das colunas.
	add_child(_rotulo("ANTES", Vector3(-3.2, 1.6, 2.5)))
	add_child(_rotulo("DEPOIS", Vector3(3.2, 1.6, 2.5)))
	var z := 0.0
	for entrada in MATERIAIS:
		var nome: String = entrada[0]
		var atual: Material = load(entrada[1])
		var novo := _novo_material(nome)
		add_child(_caixa(Vector3(-3.2, 0.25, z), Vector3(4, 0.5, 4), atual))
		add_child(_caixa(Vector3(3.2, 0.25, z), Vector3(4, 0.5, 4), novo))
		add_child(_rotulo(entrada[2], Vector3(0, 1.2, z)))
		z -= 6.0
	# Maqueta do teto da caverna (lajes 10 x 6 m).
	var rocha_atual: Material = load("res://materiais/material_rocha.tres")
	var rocha_nova := _novo_material("rocha")
	add_child(_caixa(Vector3(-3.2, 0.15, 8.0), Vector3(10, 0.3, 6), rocha_atual))
	add_child(_laje_uv_repetido(Vector3(8.0, 0.15, 8.0), 10.0, 6.0, rocha_nova, 4.0))
	add_child(_rotulo("Teto ANTES", Vector3(-3.2, 1.2, 11.5)))
	add_child(_rotulo("Teto DEPOIS", Vector3(8.0, 1.2, 11.5)))
	# Maqueta do planalto: grama escura nova com afloramentos de rocha nova.
	var grama_escura_nova := _novo_material("grama_escura")
	add_child(_caixa(Vector3(0, 0.25, -32.0), Vector3(12, 0.5, 8), grama_escura_nova))
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in range(7):
		var x := rng.randf_range(-5.0, 5.0)
		var zz := rng.randf_range(-35.0, -29.0)
		var s := rng.randf_range(0.8, 1.8)
		add_child(_caixa(Vector3(x, 0.5 + s * 0.4, zz), Vector3(s, s * 0.8, s), rocha_nova))
	add_child(_rotulo("Planalto (novo)", Vector3(0, 1.6, -27.0)))
	print("texturas_novas: cena pronta")
