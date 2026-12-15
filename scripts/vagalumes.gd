extends Node3D
## Vagalumes — Ilha de Aurora (folhas do Marcelo, 2026-12-13:
## modelo 378626_27_jnky + texturas 378627_28_gnxj).
##
## Comportamento padronizado (prometido ao Marcelo):
## - So aparecem a noite: surgem ao entardecer e somem ao
##   amanhecer, seguindo o night_factor do ciclo de 15 min
##   (fade suave, sem aparecer/sumir de repente). De dia ficam
##   invisiveis e sem custo de desenho (0 draw calls).
## - Voo lento e suave (curvas de Lissajous deterministicas)
##   perto da vegetacao e da agua: praia sul, grama/centro e
##   arredores do templo/ruinas.
## - Cada um pisca em ritmo proprio (periodo 2,4–4,6 s, pulso
##   suave) com halo falso — nenhuma OmniLight por vagalume.
## - Sem colisor: desviam suavemente do Nino se ele chegar perto.
##
## Eficiencia: 30 vagalumes em 5 MultiMesh (corpo, abdomen,
## asa esquerda, asa direita, halo) = 5 draw calls a noite.
## O abdomen usa shader com INSTANCE_CUSTOM (piscar/fade por
## instancia); o halo e um quad billboard com cor por instancia.

const COUNT := 30
const TEX_CASCO := preload("res://materiais/texturas/vagalume_casco.png")
const TEX_TORAX := preload("res://materiais/texturas/vagalume_torax.png")
const TEX_VENTRE := preload("res://materiais/texturas/vagalume_ventre.png")
const TEX_ABDOMEN := preload("res://materiais/texturas/vagalume_abdomen.png")
const TEX_ASA := preload("res://materiais/texturas/vagalume_asa.png")
const TEX_HALO := preload("res://materiais/texturas/vagalume_halo.png")
const SHADER_ABDOMEN := preload("res://shaders/vagalume_abdomen.gdshader")

# Zonas de voo: [centro, raio_x, raio_z, altura_base, quantidade]
# praia sul (perto da agua), grama/centro, templo/ruinas.
const ZONAS: Array = [
	[Vector3(0, 2.4, 19), 17.0, 4.5, 10],
	[Vector3(-2, 2.6, -4), 15.0, 11.0, 12],
	[Vector3(47.5, 2.8, 2), 6.5, 8.0, 8],
]

var _day_night: Node = null
var _clima: Node = null
var _nino: Node3D = null
var _tempo := 0.0
var _fade := 0.0
var _ativo := false
var _mm: Array[MultiMesh] = []  # corpo, abdomen, asa_e, asa_d, halo
var _casas: Array[Vector3] = []
var _fases: Array[float] = []
var _posicoes: Array[Vector3] = []
var _piscar: Array[float] = []


func _hash1(i: int) -> float:
	var s: float = sin(float(i) * 12.9898) * 43758.5453
	return s - floor(s)


func setup(day_night: Node, nino: Node3D) -> void:
	_day_night = day_night
	_nino = nino
	_gerar_casas()
	_construir()
	visible = false


func set_clima(clima: Node) -> void:
	_clima = clima


func get_count() -> int:
	return COUNT


func get_fade() -> float:
	return _fade


func is_active() -> bool:
	return _ativo


func get_blink(i: int) -> float:
	return _piscar[i] if i >= 0 and i < _piscar.size() else 0.0


func get_position_of(i: int) -> Vector3:
	return _posicoes[i] if i >= 0 and i < _posicoes.size() else Vector3.ZERO


func get_draw_meshes() -> int:
	return _mm.size()


func _gerar_casas() -> void:
	var idx := 0
	for zona in ZONAS:
		var centro: Vector3 = zona[0]
		var rx: float = zona[1]
		var rz: float = zona[2]
		var qtd: int = zona[3]
		for k in qtd:
			var a := _hash1(idx * 7 + 1) * TAU
			var r := sqrt(_hash1(idx * 7 + 2))
			var casa := centro + Vector3(cos(a) * rx * r,
				(_hash1(idx * 7 + 3) - 0.5) * 1.2, sin(a) * rz * r)
			_casas.append(casa)
			_fases.append(_hash1(idx * 7 + 4) * 100.0)
			_posicoes.append(casa)
			_piscar.append(0.0)
			idx += 1


# --- geometria em caixas (modelo voxel da folha) -----------------
# Eixo do corpo: +Z = frente (cabeca), -Z = abdomen brilhante.

func _nova_superficie() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(),
		"c": PackedColorArray(), "uv": PackedVector2Array(),
		"i": PackedInt32Array()}


func _caixa(sup: Dictionary, centro: Vector3, tamanho: Vector3,
		rot: Vector3, cor: Color) -> void:
	var cantos: Array[Vector3] = []
	for s in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1),
			Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1),
			Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
		cantos.append(s * tamanho * 0.5)
	var faces := [
		[Vector3(0, 0, 1), [4, 5, 6, 7]], [Vector3(0, 0, -1), [1, 0, 3, 2]],
		[Vector3(1, 0, 0), [1, 2, 6, 5]], [Vector3(-1, 0, 0), [0, 4, 7, 3]],
		[Vector3(0, 1, 0), [3, 7, 6, 2]], [Vector3(0, -1, 0), [0, 1, 5, 4]],
	]
	var base: Basis = Basis.from_euler(rot)
	var v: PackedVector3Array = sup["v"]
	var n: PackedVector3Array = sup["n"]
	var c: PackedColorArray = sup["c"]
	var uv: PackedVector2Array = sup["uv"]
	var ind: PackedInt32Array = sup["i"]
	for face in faces:
		var normal: Vector3 = base * (face[0] as Vector3)
		var inicio := v.size()
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for k in 4:
			v.append(centro + base * cantos[face[1][k]])
			n.append(normal)
			c.append(cor)
			uv.append(uvs[k])
		ind.append_array([inicio, inicio + 1, inicio + 2,
			inicio, inicio + 2, inicio + 3])
	sup["v"] = v
	sup["n"] = n
	sup["c"] = c
	sup["uv"] = uv
	sup["i"] = ind


func _malha(superficies: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for entrada in superficies:
		var sup: Dictionary = entrada[0]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = sup["v"]
		arrays[Mesh.ARRAY_NORMAL] = sup["n"]
		arrays[Mesh.ARRAY_COLOR] = sup["c"]
		arrays[Mesh.ARRAY_TEX_UV] = sup["uv"]
		arrays[Mesh.ARRAY_INDEX] = sup["i"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, entrada[1])
	return mesh


func _material(tex: Texture2D, alfa := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.65
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission = Color(0.13, 0.12, 0.11)
	if alfa:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _malha_corpo() -> ArrayMesh:
	var casco := _nova_superficie()
	var torax := _nova_superficie()
	var ventre := _nova_superficie()
	var branco := Color(0.62, 0.58, 0.55)
	var escuro := Color(0.55, 0.5, 0.48)
	# Cabeca escura + olhos pretos laterais.
	_caixa(casco, Vector3(0, 0.0, 0.21), Vector3(0.15, 0.14, 0.13),
		Vector3.ZERO, branco)
	for lado in [-1.0, 1.0]:
		_caixa(casco, Vector3(lado * 0.078, 0.015, 0.235),
			Vector3(0.03, 0.075, 0.075), Vector3.ZERO, Color(0.05, 0.05, 0.06))
		# Antenas segmentadas para a frente.
		_caixa(casco, Vector3(lado * 0.045, 0.075, 0.30),
			Vector3(0.018, 0.018, 0.11), Vector3(-0.5, lado * 0.35, 0), escuro)
		_caixa(casco, Vector3(lado * 0.075, 0.115, 0.36),
			Vector3(0.016, 0.016, 0.07), Vector3(-0.9, lado * 0.5, 0), escuro)
	# Torax laranja (pronoto) da folha.
	_caixa(torax, Vector3(0, 0.015, 0.10), Vector3(0.19, 0.15, 0.13),
		Vector3.ZERO, Color(1.25, 0.78, 0.42))
	_caixa(torax, Vector3(0, 0.085, 0.10), Vector3(0.16, 0.04, 0.11),
		Vector3.ZERO, Color(1.3, 0.85, 0.5))
	# Elitros escuros em duas metades com sulco central.
	for lado in [-1.0, 1.0]:
		_caixa(casco, Vector3(lado * 0.052, 0.035, -0.075),
			Vector3(0.098, 0.11, 0.26), Vector3(0.06, 0, lado * -0.05), branco)
	# Ventre segmentado por baixo.
	_caixa(ventre, Vector3(0, -0.045, -0.02), Vector3(0.15, 0.07, 0.30),
		Vector3.ZERO, Color(0.85, 0.82, 0.8))
	# Seis patas finas dobradas.
	for lado in [-1.0, 1.0]:
		for k in 3:
			var z := 0.12 - float(k) * 0.11
			_caixa(casco, Vector3(lado * 0.13, -0.055, z),
				Vector3(0.13, 0.02, 0.02), Vector3(0, 0, lado * 0.55), escuro)
			_caixa(casco, Vector3(lado * 0.185, -0.125, z - 0.02),
				Vector3(0.018, 0.11, 0.018), Vector3(0.25, 0, lado * -0.2), escuro)
	return _malha([[casco, _material(TEX_CASCO)],
		[torax, _material(TEX_TORAX)], [ventre, _material(TEX_VENTRE)]])


func _malha_abdomen() -> ArrayMesh:
	var sup := _nova_superficie()
	# Ponta brilhante afunilada atras dos elitros.
	_caixa(sup, Vector3(0, 0.0, -0.205), Vector3(0.145, 0.105, 0.09),
		Vector3(0.08, 0, 0), Color.WHITE)
	_caixa(sup, Vector3(0, -0.008, -0.275), Vector3(0.11, 0.085, 0.07),
		Vector3(0.12, 0, 0), Color.WHITE)
	_caixa(sup, Vector3(0, -0.015, -0.33), Vector3(0.07, 0.06, 0.055),
		Vector3(0.16, 0, 0), Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_ABDOMEN
	mat.set_shader_parameter("abdomen_texture", TEX_ABDOMEN)
	return _malha([[sup, mat]])


func _malha_asa(lado: float) -> ArrayMesh:
	# Asa translucida: quad afunilado no plano XZ, pivo no corpo,
	# estendendo-se para o lado e um pouco para tras.
	var sup := _nova_superficie()
	var v: PackedVector3Array = sup["v"]
	var n: PackedVector3Array = sup["n"]
	var c: PackedColorArray = sup["c"]
	var uv: PackedVector2Array = sup["uv"]
	var ind: PackedInt32Array = sup["i"]
	# Raiz estreita junto ao torax, ponta larga atras.
	var pontos := [Vector3(lado * 0.03, 0.07, 0.10),
		Vector3(lado * 0.34, 0.07, -0.02),
		Vector3(lado * 0.38, 0.07, -0.26),
		Vector3(lado * 0.05, 0.07, -0.20)]
	var uvs := [Vector2(0.15, 0), Vector2(0.95, 0.25),
		Vector2(0.85, 1), Vector2(0.1, 0.85)]
	for k in 4:
		v.append(pontos[k])
		n.append(Vector3.UP)
		c.append(Color(1, 1, 1, 0.85))
		uv.append(uvs[k])
	ind.append_array([0, 1, 2, 0, 2, 3])
	sup["v"] = v
	sup["n"] = n
	sup["c"] = c
	sup["uv"] = uv
	sup["i"] = ind
	var mat := _material(TEX_ASA, true)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false
	return _malha([[sup, mat]])


func _malha_halo() -> ArrayMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 1.25)
	quad.orientation = QuadMesh.FACE_Z
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TEX_HALO
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.no_depth_test = false
	quad.material = mat
	# QuadMesh nao e ArrayMesh; embrulha via superficie copiada.
	var arrays := quad.get_mesh_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


func _construir() -> void:
	var malhas := [_malha_corpo(), _malha_abdomen(),
		_malha_asa(-1.0), _malha_asa(1.0), _malha_halo()]
	var nomes := ["VagalumesCorpo", "VagalumesAbdomen", "VagalumesAsaE",
		"VagalumesAsaD", "VagalumesHalo"]
	for k in malhas.size():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = k == 1
		multi.mesh = malhas[k]
		multi.instance_count = COUNT
		var inst := MultiMeshInstance3D.new()
		inst.name = nomes[k]
		inst.multimesh = multi
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# As instancias espalham-se pela ilha/setor: sem isto o
		# culling pela AABB da malha base esconderia o enxame.
		inst.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(110, 12, 80))
		add_child(inst)
		_mm.append(multi)


func _process(delta: float) -> void:
	if _day_night == null:
		return
	var nf: float = _day_night.get_night_factor()
	# Fade padrao: entra ao entardecer (nf 0,05->0,65), sai ao
	# amanhecer pelo mesmo caminho. De dia: invisivel, sem desenho.
	_fade = smoothstep(0.05, 0.65, nf)
	# Na chuva os vagalumes se escondem; voltam quando abre.
	if _clima != null and _clima.has_method("get_intensidade"):
		_fade *= 1.0 - clampf(float(_clima.get_intensidade()) * 2.2, 0.0, 1.0)
	_ativo = _fade > 0.01
	visible = _ativo
	if not _ativo:
		return
	_tempo += delta
	var nino_pos := Vector3(0, -100, 0)
	if _nino != null:
		nino_pos = _nino.global_position + Vector3(0, 1.6, 0)
	for i in COUNT:
		var f := _fases[i]
		var casa := _casas[i]
		# Voo lento: Lissajous suave ao redor da casa.
		var pos := casa + Vector3(
			sin(_tempo * 0.31 + f) * 1.7 + sin(_tempo * 0.83 + f * 1.7) * 0.45,
			sin(_tempo * 0.57 + f * 2.3) * 0.42,
			cos(_tempo * 0.26 + f * 1.3) * 1.7 + cos(_tempo * 0.71 + f) * 0.45)
		# Desvia do Nino sem colisor.
		var delta_nino := pos - nino_pos
		var dist := delta_nino.length()
		if dist < 1.3 and dist > 0.001:
			pos += delta_nino / dist * (1.3 - dist) * 0.8
		# Rumo pela derivada aproximada do caminho.
		var vel := Vector3(
			cos(_tempo * 0.31 + f) * 0.53,
			cos(_tempo * 0.57 + f * 2.3) * 0.24,
			-sin(_tempo * 0.26 + f * 1.3) * 0.44)
		var yaw := atan2(vel.x, vel.z)
		var pitch := clampf(-vel.y * 0.55, -0.35, 0.35)
		var base := Basis.from_euler(Vector3(pitch, yaw,
			sin(_tempo * 0.9 + f) * 0.10))
		var escala := lerpf(0.4, 1.18, _fade)
		var t_corpo := Transform3D(base.scaled(Vector3.ONE * escala), pos)
		_posicoes[i] = pos
		# Piscar individual: pulso suave com pausa escura.
		var periodo := lerpf(2.4, 4.6, _hash1(i * 11 + 5))
		var fase_p := fmod(_tempo / periodo + _hash1(i * 11 + 6), 1.0)
		var pulso := 0.0
		if fase_p < 0.5:
			pulso = sin(fase_p / 0.5 * PI)
			pulso = pulso * pulso * (3.0 - 2.0 * pulso)
		_piscar[i] = pulso
		_mm[0].set_instance_transform(i, t_corpo)
		_mm[0].set_instance_color(i, Color(1, 1, 1, _fade))
		_mm[1].set_instance_transform(i, t_corpo)
		_mm[1].set_instance_custom_data(i, Color(pulso, _fade, 0, 0))
		# Asas batem rapido ao redor do eixo do corpo (Z local).
		var bater := sin(_tempo * 46.0 + f * 9.0) * 0.75 + 0.15
		for k in 2:
			var lado := -1.0 if k == 0 else 1.0
			var rot_asa := Basis.from_euler(Vector3(0, 0, lado * bater))
			_mm[2 + k].set_instance_transform(i,
				Transform3D((base * rot_asa).scaled(Vector3.ONE * escala), pos))
			_mm[2 + k].set_instance_color(i, Color(1, 1, 1, _fade))
		# Halo no abdomen, alfa pelo piscar (brilho falso).
		var pos_halo := pos + base * Vector3(0, 0, -0.28 * escala)
		var escala_halo := escala * lerpf(0.55, 1.25, pulso)
		_mm[4].set_instance_transform(i,
			Transform3D(Basis().scaled(Vector3.ONE * escala_halo), pos_halo))
		_mm[4].set_instance_color(i,
			Color(1, 1, 1, pulso * _fade))
