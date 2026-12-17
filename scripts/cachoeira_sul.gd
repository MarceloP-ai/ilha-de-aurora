extends Node3D
## Cachoeira na saída sul do rio (produção, aprovada
## pelo Marcelo em 2026-12-17 a partir da prévia
## corrigida). Instanciada por main.gd na etapa do
## clima, nas coordenadas do mundo da boca do rio.
##
## Classificação: água/VFX por código, uma folha
## contínua em superfície transparente própria,
## partículas GPU discretas (gotas e névoa) e som
## posicional gerado em código. A folha usa a MESMA
## célula 4 do atlas contínuo do rio
## (terreno_atlas.png), com a mesma escala de pixel,
## tinta de estação, alfa e brilho do shader do canal
## (shaders/cachoeira_sul.gdshader); os tracinhos só
## esticam e aceleram depois de sair da borda. Sem
## colisão, interação ou save.

const CENTRO_BOCA := Vector3(-0.34098236, 0.74, 24.0)
const LARGURA_BOCA := 2.78537083
const TOPO_QUEDA_Y := 0.74
const FUNDO_FOLHA_Y := -3.72
const SEGMENTOS_LARGURA := 24
const LINHAS_PERFIL := 36
const PARTICULAS_NEVOA := 64
const PARTICULAS_GOTAS := 36

const SHADER := preload("res://shaders/cachoeira_sul.gdshader")
const ATLAS_RIO := preload(
	"res://materiais/texturas/terreno_atlas.png")
# Fonte única das tintas de estação: as mesmas que o
# clima aplica ao material do rio via
# Hibrido.aplicar_estacao().
const Hibrido := preload("res://scripts/terreno_hibrido.gd")
const ESTACOES_CHAVE := ["primavera", "verao", "outono",
	"inverno"]

# [centro, largura, mistura da direção lateral]
# A direção lateral começa alinhada com a boca diagonal
# do rio e endireita para X durante a queda, para a
# folha não atravessar a face sul da base (z=24,5).
# Largura quase inteira até a parte baixa: a boca fica
# com a largura do rio e a dissolução final é por alfa
# e névoa, não por afunilamento forte.
const PERFIL := [
	[Vector3(0.00, 0.752, 23.45), 2.74, 0.00],
	[Vector3(-0.22, 0.745, 23.82), 2.76, 0.05],
	[Vector3(-0.32, 0.738, 24.00), 2.78, 0.12],
	[Vector3(-0.38, 0.728, 24.05), 2.78, 0.18],
	[Vector3(-0.46, 0.675, 24.38), 2.74, 0.38],
	[Vector3(-0.52, 0.535, 24.66), 2.70, 0.62],
	[Vector3(-0.56, 0.250, 24.90), 2.66, 0.82],
	[Vector3(-0.58, -0.30, 24.94), 2.62, 0.94],
	[Vector3(-0.60, -1.00, 24.97), 2.58, 1.00],
	[Vector3(-0.61, -1.72, 25.00), 2.54, 1.00],
	[Vector3(-0.62, -2.42, 25.04), 2.50, 1.00],
	[Vector3(-0.63, -3.18, 25.06), 2.34, 1.00],
	[Vector3(-0.64, -3.72, 25.10), 2.08, 1.00],
]

var _dia_noite: Node = null
var _clima: Node = null
var _main: Node = null
var _material: ShaderMaterial = null
var _nevoa: GPUParticles3D = null
var _gotas: GPUParticles3D = null
var _mat_nevoa_visual: StandardMaterial3D = null
var _mat_gotas_visual: StandardMaterial3D = null
var _som: AudioStreamPlayer3D = null
var _chuva := 0.0
var _noite := 0.0
var _chuva_manual := -1.0
var _noite_manual := -1.0
var _triangulos_folha := 0
var _tempo_som := 0.0
var _aquecimento_forcado := false


func _ready() -> void:
	_construir_folha()
	_construir_particulas()
	_construir_som()
	_aplicar_ambiente()


func setup(dia_noite: Node, clima: Node, main_node: Node) -> void:
	_dia_noite = dia_noite
	_clima = clima
	_main = main_node
	_aplicar_ambiente()


## Só para a auditoria: força chuva e noite sem
## alterar o clima nem o ciclo de produção.
func definir_ambiente_manual(chuva: float, noite: float) -> void:
	_chuva_manual = chuva
	_noite_manual = noite
	_aplicar_ambiente()


func get_chuva() -> float:
	return _chuva


func get_noite() -> float:
	return _noite


## Aquecimento atrás do loading: main.gd aponta a
## câmara à cachoeira por alguns quadros com o overlay
## opaco a tapar, para o shader e as partículas
## compilarem e o som arrancar (mudo) antes do fade,
## sem trabalho síncrono novo nos primeiros quadros
## jogáveis. terminar_aquecimento() repõe o estado
## normal; o som só volta a tocar no _process, já com
## os sistemas religados e pelo interruptor Som.
func preparar_aquecimento() -> void:
	_aquecimento_forcado = true
	_aplicar_ambiente()
	if _nevoa != null:
		_nevoa.amount_ratio = 1.0
		_nevoa.emitting = true
		_nevoa.restart()
	if _gotas != null:
		_gotas.amount_ratio = 1.0
		_gotas.emitting = true
		_gotas.restart()
	if _som != null:
		_som.volume_db = -80.0
		if not _som.playing:
			_som.play()


func terminar_aquecimento() -> void:
	_aquecimento_forcado = false
	if _som != null:
		_som.stop()
		_som.volume_db = lerpf(-25.0, -22.5, _chuva)
	_tempo_som = 0.0
	_aplicar_ambiente()


func em_aquecimento() -> bool:
	return _aquecimento_forcado


func get_metricas() -> Dictionary:
	var malhas := 0
	var sistemas := 0
	var particulas := 0
	var luzes := 0
	var colisores := 0
	for filho in get_children():
		if filho is MeshInstance3D:
			malhas += 1
		elif filho is GPUParticles3D:
			sistemas += 1
			particulas += (filho as GPUParticles3D).amount
		elif filho is Light3D:
			luzes += 1
		elif filho is CollisionObject3D \
				or filho is CollisionShape3D:
			colisores += 1
	var largura_dois_tercos := 0.0
	var y_dois_tercos := TOPO_QUEDA_Y \
		- (TOPO_QUEDA_Y - FUNDO_FOLHA_Y) * 2.0 / 3.0
	for i in PERFIL.size() - 1:
		var ya: float = (PERFIL[i][0] as Vector3).y
		var yb: float = (PERFIL[i + 1][0] as Vector3).y
		if ya >= y_dois_tercos and yb <= y_dois_tercos:
			largura_dois_tercos = lerpf(
				float(PERFIL[i][1]), float(PERFIL[i + 1][1]),
				(ya - y_dois_tercos) / (ya - yb))
	return {
		"centro_boca": CENTRO_BOCA,
		"largura_boca": LARGURA_BOCA,
		"largura_folha_boca": float(PERFIL[2][1]),
		"largura_dois_tercos": largura_dois_tercos,
		"textura_atlas": _material != null and _material \
			.get_shader_parameter("albedo_texture") != null,
		"tinta_agua": _material.get_shader_parameter(
			"tinta_agua") if _material else Vector3.ZERO,
		"altura_folha": TOPO_QUEDA_Y - FUNDO_FOLHA_Y,
		"triangulos_folha": _triangulos_folha,
		"malhas": malhas,
		"sistemas_particulas": sistemas,
		"particulas": particulas,
		"draw_calls_previstos": malhas + sistemas,
		"luzes": luzes,
		"colisores": colisores,
		"som_posicional": _som != null,
		"som_max_distance": _som.max_distance if _som else 0.0,
		"som_unit_size": _som.unit_size if _som else 0.0,
	}


func _process(delta: float) -> void:
	if _aquecimento_forcado:
		return
	_aplicar_ambiente()
	_tempo_som -= delta
	if _tempo_som <= 0.0:
		_tempo_som = 0.25
		_atualizar_som()


func _aplicar_ambiente() -> void:
	if _chuva_manual >= 0.0:
		_chuva = clampf(_chuva_manual, 0.0, 1.0)
	elif _clima != null and _clima.has_method("get_intensidade"):
		_chuva = clampf(float(_clima.get_intensidade()), 0.0, 1.0)
	if _noite_manual >= 0.0:
		_noite = clampf(_noite_manual, 0.0, 1.0)
	elif _dia_noite != null \
			and _dia_noite.has_method("get_night_factor"):
		_noite = clampf(float(_dia_noite.get_night_factor()),
			0.0, 1.0)
	if _material != null:
		_material.set_shader_parameter("chuva", _chuva)
		_material.set_shader_parameter("noite", _noite)
		if _clima != null and _clima.has_method("get_estacao"):
			# Mesma fonte do rio: ESTACOES de
			# terreno_hibrido.gd, que o clima aplica ao
			# material do canal em aplicar_estacao().
			var estacao := clampi(
				int(_clima.get_estacao()), 0, 3)
			var tintas: Dictionary = Hibrido.ESTACOES[
				ESTACOES_CHAVE[estacao]]
			_material.set_shader_parameter("tinta_agua",
				tintas["tinta_agua"])
	if _nevoa != null:
		_nevoa.amount_ratio = lerpf(0.72, 1.0, _chuva)
	if _gotas != null:
		_gotas.amount_ratio = lerpf(0.68, 1.0, _chuva)
	if _mat_nevoa_visual != null:
		_mat_nevoa_visual.albedo_color = Color(
			0.82, 0.96, 1.0).lerp(
			Color(0.36, 0.50, 0.62), _noite)
	if _mat_gotas_visual != null:
		_mat_gotas_visual.albedo_color = Color(
			0.78, 0.97, 1.0).lerp(
			Color(0.34, 0.52, 0.66), _noite)


func _ponto_perfil(t: float) -> Array:
	var pos := t * float(PERFIL.size() - 1)
	var i := mini(int(floor(pos)), PERFIL.size() - 2)
	var f := pos - float(i)
	f = f * f * (3.0 - 2.0 * f)
	var a: Array = PERFIL[i]
	var b: Array = PERFIL[i + 1]
	return [
		(a[0] as Vector3).lerp(b[0] as Vector3, f),
		lerpf(float(a[1]), float(b[1]), f),
		lerpf(float(a[2]), float(b[2]), f),
	]


func _construir_folha() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.render_priority = 2
	# O mesmo atlas continuo do rio de producao.
	_material.set_shader_parameter("albedo_texture",
		ATLAS_RIO)

	var linhas: Array = []
	var comprimentos := PackedFloat32Array()
	var total := 0.0
	var centro_anterior := Vector3.ZERO
	for r in LINHAS_PERFIL:
		var t := float(r) / float(LINHAS_PERFIL - 1)
		var perfil := _ponto_perfil(t)
		linhas.append(perfil)
		var centro: Vector3 = perfil[0]
		if r > 0:
			total += centro.distance_to(centro_anterior)
		comprimentos.append(total)
		centro_anterior = centro

	var lateral_rio := Vector3(0.904, 0.0, 0.428).normalized()
	var lateral_queda := Vector3.RIGHT
	var pontos: Array = []
	for r in LINHAS_PERFIL:
		var perfil: Array = linhas[r]
		var centro: Vector3 = perfil[0]
		var largura := float(perfil[1])
		var mistura := float(perfil[2])
		var lateral := lateral_rio.lerp(
			lateral_queda, mistura).normalized()
		# UV.y em metros ao longo do perfil: o shader
		# multiplica por 0,55, a mesma escala do rio.
		var v := comprimentos[r]
		var linha: Array = []
		for c in SEGMENTOS_LARGURA + 1:
			var u := float(c) / float(SEGMENTOS_LARGURA)
			var lado := (u - 0.5) * largura
			var borda := pow(absf(u - 0.5) * 2.0, 6.0)
			var irregular := sin(float(r) * 1.71
				+ signf(u - 0.5) * 2.3) * 0.045 * borda
			var p := centro + lateral * (lado + irregular)
			# Barriga suave para sul e ondulação fina: a
			# folha não lê como vidro plano.
			p.z += sin(u * PI) * 0.045 * mistura
			p.z += sin(u * 31.0 + float(r) * 0.37) \
				* 0.012 * mistura
			linha.append([p, Vector2(u, v)])
		pontos.append(linha)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in LINHAS_PERFIL - 1:
		for c in SEGMENTOS_LARGURA:
			var a: Array = pontos[r][c]
			var b: Array = pontos[r][c + 1]
			var d: Array = pontos[r + 1][c]
			var e: Array = pontos[r + 1][c + 1]
			for ponto in [a, d, b, b, d, e]:
				st.set_uv(ponto[1])
				st.add_vertex(ponto[0])
			_triangulos_folha += 2
	st.generate_normals()
	var malha := st.commit()

	var instancia := MeshInstance3D.new()
	instancia.name = "FolhaCachoeiraSul"
	instancia.mesh = malha
	instancia.material_override = _material
	instancia.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instancia.custom_aabb = AABB(
		Vector3(-2.4, -4.0, 22.4), Vector3(4.2, 5.1, 3.2))
	add_child(instancia)


func _textura_suave() -> ImageTexture:
	var tamanho := 64
	var img := Image.create(tamanho, tamanho, false,
		Image.FORMAT_RGBA8)
	for y in tamanho:
		for x in tamanho:
			var d := Vector2(float(x) / float(tamanho - 1) - 0.5,
				float(y) / float(tamanho - 1) - 0.5).length()
			var a := clampf(1.0 - smoothstep(0.08, 0.5, d),
				0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)


func _material_particula(cor: Color,
		textura: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = cor
	mat.albedo_texture = textura
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = false
	return mat


func _rampa(alfa_meio: float) -> GradientTexture1D:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(1, 1, 1, 0))
	gradiente.set_color(1, Color(1, 1, 1, 0))
	gradiente.add_point(0.28, Color(1, 1, 1, alfa_meio))
	gradiente.add_point(0.72, Color(1, 1, 1, alfa_meio * 0.72))
	var textura := GradientTexture1D.new()
	textura.gradient = gradiente
	return textura


func _curva_escala(inicial: float, final: float) -> CurveTexture:
	var curva := Curve.new()
	curva.add_point(Vector2(0, inicial))
	curva.add_point(Vector2(1, final))
	var textura := CurveTexture.new()
	textura.curve = curva
	return textura


func _construir_particulas() -> void:
	var textura := _textura_suave()

	# Névoa onde a folha se dissolve, abaixo da base.
	_nevoa = GPUParticles3D.new()
	_nevoa.name = "NevoaCachoeiraSul"
	_nevoa.amount = PARTICULAS_NEVOA
	_nevoa.lifetime = 3.2
	_nevoa.preprocess = 3.2
	_nevoa.fixed_fps = 30
	_nevoa.local_coords = false
	_nevoa.position = Vector3(-0.62, -2.68, 25.20)
	_nevoa.visibility_aabb = AABB(
		Vector3(-2.2, -1.2, -0.8), Vector3(4.4, 2.4, 2.2))
	var mat_nevoa := ParticleProcessMaterial.new()
	mat_nevoa.emission_shape = \
		ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_nevoa.emission_box_extents = Vector3(1.05, 0.34, 0.16)
	mat_nevoa.direction = Vector3(0, 0.18, 1)
	mat_nevoa.spread = 34.0
	mat_nevoa.gravity = Vector3(0, -0.07, 0.10)
	mat_nevoa.initial_velocity_min = 0.16
	mat_nevoa.initial_velocity_max = 0.42
	mat_nevoa.damping_min = 0.18
	mat_nevoa.damping_max = 0.34
	mat_nevoa.scale_min = 0.70
	mat_nevoa.scale_max = 1.45
	mat_nevoa.scale_curve = _curva_escala(0.55, 1.55)
	mat_nevoa.color_ramp = _rampa(0.32)
	_nevoa.process_material = mat_nevoa
	var quad_nevoa := QuadMesh.new()
	quad_nevoa.size = Vector2(0.98, 0.64)
	_mat_nevoa_visual = _material_particula(
		Color(0.82, 0.96, 1.0, 1.0), textura)
	quad_nevoa.material = _mat_nevoa_visual
	_nevoa.draw_pass_1 = quad_nevoa
	_nevoa.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_nevoa)

	# Gotas destacadas a sair do lábio: dão velocidade e
	# quebram a silhueta sem uma segunda folha transparente.
	_gotas = GPUParticles3D.new()
	_gotas.name = "GotasCachoeiraSul"
	_gotas.amount = PARTICULAS_GOTAS
	_gotas.lifetime = 1.25
	_gotas.preprocess = 1.25
	_gotas.fixed_fps = 30
	_gotas.local_coords = false
	_gotas.position = Vector3(-0.52, 0.48, 24.86)
	_gotas.visibility_aabb = AABB(
		Vector3(-1.8, -3.8, -0.5), Vector3(3.6, 4.2, 1.6))
	var mat_gotas := ParticleProcessMaterial.new()
	mat_gotas.emission_shape = \
		ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_gotas.emission_box_extents = Vector3(1.18, 0.05, 0.08)
	mat_gotas.direction = Vector3(0, -1, 0.16)
	mat_gotas.spread = 9.0
	mat_gotas.gravity = Vector3(0, -2.7, 0.05)
	mat_gotas.initial_velocity_min = 1.45
	mat_gotas.initial_velocity_max = 2.35
	mat_gotas.scale_min = 0.65
	mat_gotas.scale_max = 1.25
	mat_gotas.color_ramp = _rampa(0.62)
	_gotas.process_material = mat_gotas
	var quad_gotas := QuadMesh.new()
	quad_gotas.size = Vector2(0.075, 0.24)
	_mat_gotas_visual = _material_particula(
		Color(0.78, 0.97, 1.0, 1.0), textura)
	quad_gotas.material = _mat_gotas_visual
	_gotas.draw_pass_1 = quad_gotas
	_gotas.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gotas)


func _loop_agua() -> AudioStreamWAV:
	# Ruído filtrado em loop, gerado em código como os
	# outros sons do jogo; pontas cruzadas sem clique.
	var taxa := 22050
	var duracao := 4.0
	var frames := int(taxa * duracao)
	var bruto := PackedFloat32Array()
	bruto.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var grave := 0.0
	var medio := 0.0
	for i in frames:
		var branco := rng.randf_range(-1.0, 1.0)
		grave = lerpf(grave, branco, 0.055)
		medio = lerpf(medio, branco, 0.24)
		var respira := 0.88 + 0.12 * sin(
			TAU * float(i) / float(frames) * 3.0)
		bruto[i] = (grave * 0.72 + medio * 0.34
			+ branco * 0.045) * respira
	var dados := PackedByteArray()
	dados.resize(frames * 2)
	var fade := int(taxa * 0.35)
	for i in frames:
		var s := bruto[i]
		if i < fade:
			var f := float(i) / float(fade)
			s = lerpf(bruto[frames - fade + i], s, f)
		dados.encode_s16(i * 2,
			int(clampf(s * 0.62, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = taxa
	stream.stereo = false
	stream.data = dados
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream


func _construir_som() -> void:
	_som = AudioStreamPlayer3D.new()
	_som.name = "SomCachoeiraSul"
	_som.stream = _loop_agua()
	_som.position = Vector3(-0.55, -0.70, 25.09)
	_som.attenuation_model = \
		AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	_som.unit_size = 3.2
	_som.max_distance = 12.5
	_som.max_db = -8.0
	_som.volume_db = -25.0
	_som.attenuation_filter_cutoff_hz = 4200.0
	add_child(_som)


func _atualizar_som() -> void:
	if _som == null:
		return
	var ligado := true
	if _main != null and _main.has_method("is_sound_on"):
		ligado = bool(_main.is_sound_on())
	_som.volume_db = lerpf(-25.0, -22.5, _chuva)
	if ligado and not _som.playing:
		_som.play()
	elif not ligado and _som.playing:
		_som.stop()
