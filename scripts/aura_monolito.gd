extends Node3D
## Aura azul misteriosa do monolito (produção,
## aprovada pelo Marcelo em 2026-12-17 a partir da
## prévia). Instanciada por main.gd na etapa do clima,
## sobre o platô do obelisco.
##
## Método (pesquisa Godot Mobile): sem volumetria nem
## pós-processamento. Um shader aditivo barato em 3 malhas
## (aura externa, núcleo e anel no chão), 2 GPUParticles3D
## pequenos (44 motas + 18 glifos, fixed_fps 30) e 1
## OmniLight3D azul sem sombra. Total: 5 draw calls.
## A intensidade segue a hora do day_night.gd e é
## atenuada pela chuva do clima.gd; de dia o nó esconde-se
## (custo zero). Sem colisão, sem missão, sem interação:
## é só mistério visual.

const COR_FUNDA := Color(0.10, 0.30, 1.00)
const COR_CLARA := Color(0.45, 0.85, 1.00)

const SHADER := preload("res://shaders/aura_monolito.gdshader")

var _dia_noite: Node = null
var _clima: Node = null
var _materiais: Array[ShaderMaterial] = []
var _motas: GPUParticles3D = null
var _glifos: GPUParticles3D = null
var _luz: OmniLight3D = null
var _intensidade := 0.0
var _alvo := 0.0
var _chuva_manual := -1.0
var _tempo := 0.0
var _aquecimento_forcado := false


func setup(dia_noite: Node, clima: Node) -> void:
	_dia_noite = dia_noite
	_clima = clima


## Só para a auditoria: força a chuva sem mexer no
## clima real (-1 volta a ler o clima.gd).
func definir_chuva_manual(v: float) -> void:
	_chuva_manual = v


func get_intensidade() -> float:
	return _intensidade


func get_alvo() -> float:
	return _alvo


## Aquecimento atrás do loading: de dia a aura está
## escondida e o shader/partículas só compilaríam na
## primeira noite (travada). main.gd aponta a câmara
## ao monolito por alguns quadros com o overlay opaco a
## tapar, chama isto, e depois termina_aquecimento()
## repõe o estado normal antes do fade.
func preparar_aquecimento() -> void:
	_aquecimento_forcado = true
	_intensidade = 1.0
	visible = true
	for mat in _materiais:
		mat.set_shader_parameter("intensidade", 1.0)
	if _luz != null:
		_luz.light_energy = 1.15
	if _motas != null:
		_motas.amount_ratio = 1.0
		_motas.emitting = true
		_motas.restart()
	if _glifos != null:
		_glifos.amount_ratio = 1.0
		_glifos.emitting = true
		_glifos.restart()


func terminar_aquecimento() -> void:
	_aquecimento_forcado = false
	_intensidade = 0.0
	_alvo = 0.0
	visible = false
	for mat in _materiais:
		mat.set_shader_parameter("intensidade", 0.0)
	if _luz != null:
		_luz.light_energy = 0.0
	if _motas != null:
		_motas.emitting = false
	if _glifos != null:
		_glifos.emitting = false


func em_aquecimento() -> bool:
	return _aquecimento_forcado


func _material(forca: float, altura: float, modo: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = 8
	mat.set_shader_parameter("forca", forca)
	mat.set_shader_parameter("altura", altura)
	mat.set_shader_parameter("modo", modo)
	mat.set_shader_parameter("cor_funda", COR_FUNDA)
	mat.set_shader_parameter("cor_clara", COR_CLARA)
	_materiais.append(mat)
	return mat


func _malha(nome: String, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _textura_radial() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _textura_glifo() -> ImageTexture:
	# Losango com traço vertical e ponto: lê como glifo
	# antigo sem copiar nenhum símbolo real.
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var tracos := [
		[Vector2(32, 6), Vector2(52, 32)],
		[Vector2(52, 32), Vector2(32, 58)],
		[Vector2(32, 58), Vector2(12, 32)],
		[Vector2(12, 32), Vector2(32, 6)],
		[Vector2(32, 16), Vector2(32, 48)],
		[Vector2(22, 32), Vector2(42, 32)],
	]
	for traco in tracos:
		var a: Vector2 = traco[0]
		var b: Vector2 = traco[1]
		for i in 65:
			var p := a.lerp(b, float(i) / 64.0)
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var px := int(round(p.x)) + dx
					var py := int(round(p.y)) + dy
					if px >= 0 and px < 64 and py >= 0 and py < 64:
						var queda := 1.0 - Vector2(dx, dy).length() / 3.0
						var atual := img.get_pixel(px, py).a
						img.set_pixel(px, py, Color(1, 1, 1,
							maxf(atual, clampf(queda, 0.0, 1.0))))
	return ImageTexture.create_from_image(img)


func _particulas(nome: String, quantidade: int, vida: float,
		vel_min: float, vel_max: float, raio: float,
		raio_interno: float, tamanho: float,
		textura: Texture2D, alfa: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = quantidade
	p.lifetime = vida
	p.preprocess = vida
	p.randomness = 0.65
	p.fixed_fps = 30
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3.5, -0.5, -3.5),
		Vector3(7.0, 13.5, 7.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = raio
	pm.emission_ring_inner_radius = raio_interno
	pm.emission_ring_height = 0.5
	pm.direction = Vector3.UP
	pm.spread = 7.0
	pm.initial_velocity_min = vel_min
	pm.initial_velocity_max = vel_max
	pm.gravity = Vector3(0, 0.10, 0)
	pm.orbit_velocity_min = 0.04
	pm.orbit_velocity_max = 0.10
	pm.scale_min = 0.6
	pm.scale_max = 1.15
	pm.angle_min = -25.0
	pm.angle_max = 25.0
	pm.angular_velocity_min = -18.0
	pm.angular_velocity_max = 18.0
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.85, 1.0, 0.0))
	grad.set_color(1, Color(0.35, 0.65, 1.0, 0.0))
	grad.add_point(0.18, Color(0.65, 0.90, 1.0, alfa))
	grad.add_point(0.72, Color(0.45, 0.75, 1.0, alfa * 0.75))
	var rampa := GradientTexture1D.new()
	rampa.gradient = grad
	pm.color_ramp = rampa
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(tamanho, tamanho)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = textura
	mat.render_priority = 9
	quad.material = mat
	p.draw_pass_1 = quad
	p.position = Vector3(0, 1.1, 0)
	add_child(p)
	return p


func _ready() -> void:
	# Aura externa: cone aberto do pedestal (y=1) ao céu.
	var externa := CylinderMesh.new()
	externa.top_radius = 0.80
	externa.bottom_radius = 1.45
	externa.height = 11.0
	externa.radial_segments = 24
	externa.rings = 1
	externa.cap_top = false
	externa.cap_bottom = false
	externa.material = _material(0.30, 11.0, 0.0)
	_malha("AuraExterna", externa, Vector3(0, 6.5, 0))
	# Núcleo mais estreito e um pouco mais aceso.
	var nucleo := CylinderMesh.new()
	nucleo.top_radius = 0.30
	nucleo.bottom_radius = 0.52
	nucleo.height = 10.2
	nucleo.radial_segments = 16
	nucleo.rings = 1
	nucleo.cap_top = false
	nucleo.cap_bottom = false
	nucleo.material = _material(0.42, 10.2, 0.0)
	_malha("AuraNucleo", nucleo, Vector3(0, 6.1, 0))
	# Anel de glifos sobre a plataforma.
	var anel := TorusMesh.new()
	anel.inner_radius = 1.52
	anel.outer_radius = 1.74
	anel.rings = 48
	anel.ring_segments = 6
	anel.material = _material(0.30, 1.0, 1.0)
	_malha("AnelGlifos", anel, Vector3(0, 1.03, 0))
	# Motas e glifos a subir.
	_motas = _particulas("Motas", 44, 4.2, 0.85, 1.35,
		1.15, 0.35, 0.17, _textura_radial(), 0.85)
	_glifos = _particulas("Glifos", 18, 6.0, 0.50, 0.80,
		0.85, 0.20, 0.36, _textura_glifo(), 0.80)
	# Luz azul suave sobre pedra e chão, sem sombra.
	_luz = OmniLight3D.new()
	_luz.name = "LuzAura"
	_luz.position = Vector3(0, 3.4, 0)
	_luz.light_color = Color(0.35, 0.60, 1.0)
	_luz.light_energy = 0.0
	_luz.omni_range = 9.0
	_luz.omni_attenuation = 1.2
	_luz.shadow_enabled = false
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 30.0
	_luz.distance_fade_length = 10.0
	add_child(_luz)
	visible = false


func _process(delta: float) -> void:
	if _aquecimento_forcado:
		return
	_tempo += delta
	# Envelope por hora do relógio: o fator noite do
	# day_night satura às ~18:20 e a aura enchia de
	# repente. Assim nasce devagar no entardecer
	# (17:42–19:24), fica cheia a noite toda e apaga
	# ao amanhecer (04:48–06:12).
	var base := 0.0
	if _dia_noite != null and _dia_noite.has_method("get_hour"):
		var h := float(_dia_noite.get_hour())
		if h >= 12.0:
			base = smoothstep(17.7, 19.4, h)
		else:
			base = 1.0 - smoothstep(4.8, 6.2, h)
	elif _dia_noite != null \
			and _dia_noite.has_method("get_night_factor"):
		base = smoothstep(0.55, 0.995,
			float(_dia_noite.get_night_factor()))
	var chuva := 0.0
	if _chuva_manual >= 0.0:
		chuva = clampf(_chuva_manual, 0.0, 1.0)
	elif _clima != null and _clima.has_method("get_intensidade"):
		chuva = clampf(float(_clima.get_intensidade()), 0.0, 1.0)
	# Chuva vela a aura, não a apaga: o mistério fica.
	_alvo = base * (1.0 - 0.45 * chuva)
	_intensidade = move_toward(_intensidade, _alvo,
		delta * 0.45)
	visible = _intensidade > 0.01
	if not visible:
		return
	for mat in _materiais:
		mat.set_shader_parameter("intensidade", _intensidade)
	var respira := 0.92 + 0.08 * sin(_tempo * 0.8)
	_luz.light_energy = 1.15 * _intensidade * respira
	var ratio := clampf((0.35 + 0.65 * _intensidade)
		* (1.0 - 0.35 * chuva), 0.05, 1.0)
	_motas.amount_ratio = ratio
	_glifos.amount_ratio = ratio
	_motas.emitting = true
	_glifos.emitting = true
