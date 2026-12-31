extends Node3D
## Aproveitaveis 1+2+3+5 integrados (2026-12-31, ordem do
## Marcelo apos previa aprovada): color grading por zona/hora,
## camera shake comedido ligado a eventos reais, particulas
## com teto (polen/folhas/poeira/faiscas na boca da forja) e
## scatter procedural em MultiMesh (tufo de laminas
## triangulares; folha de particula pontuda com dobra --
## quad solido verde lia como quadrado flutuando, correcao
## 2026-12-31 apos o Marcelo apontar).
## Item 4 (sombra omni) ficou FORA pelo custo medido na previa
## (+940 draws/+66% ms com 3 lanternas): nenhuma sombra nova
## aqui. Custo: grading/shake zero; particulas +4 draws no
## vilarejo (tetos 120/60/80); scatter +2 draws por zona.

# [brilho, contraste, saturacao, exposicao] dia/entardecer/noite
const GRADING := {
	"vilarejo": [[1.02, 1.08, 1.14, 1.00],
		[1.00, 1.12, 1.20, 1.04], [0.98, 1.15, 0.90, 1.00]],
	# Floresta: saturacao 1,08 (1,17 da previa lia neon).
	"floresta": [[1.00, 1.13, 1.08, 1.00],
		[1.00, 1.14, 1.12, 1.03], [0.98, 1.16, 0.92, 1.00]],
	"mina": [[0.99, 1.17, 0.94, 1.02],
		[0.99, 1.17, 0.96, 1.02], [0.98, 1.18, 0.90, 1.00]],
	"fazenda": [[1.01, 1.09, 1.06, 1.00],
		[1.01, 1.10, 1.12, 1.03], [0.98, 1.15, 0.91, 1.00]],
}

var zona := ""
var alvo: Node3D = null        # emissores seguem o jogador
var reduzir_movimento := false
var hora := 10.0

var _shake_t := 0.0
var _shake_dur := 0.35
var _shake_amp := 0.0
var shakes_disparados := 0
var _tempo := 0.0
var _emissores_dia: Array = []
var _faiscas: GPUParticles3D = null
var nivel_forja := 1.0
var scatter_instancias := 0
var scatter_draws := 0


static func aplicar_grading(env: Environment, zona_nome: String,
		hora_dia: float) -> void:
	if env == null or not GRADING.has(zona_nome):
		return
	var h := fmod(hora_dia, 24.0)
	var f_noite := 0.0
	if h >= 18.6 or h < 5.8:
		f_noite = 1.0
	elif h >= 17.8:
		f_noite = smoothstep(17.8, 18.6, h)
	elif h < 6.6:
		f_noite = 1.0 - smoothstep(5.8, 6.6, h)
	var quente := 0.0
	if h >= 17.3 and h < 18.8:
		quente = sin(PI * clampf((h - 17.3) / 1.5, 0.0, 1.0))
	elif h >= 5.5 and h < 7.0:
		quente = sin(PI * clampf((h - 5.5) / 1.5, 0.0, 1.0))
	var tabela: Array = GRADING[zona_nome]
	var valores: Array = []
	for i in 4:
		# Noite primeiro, quente por cima: as 18h o entardecer
		# domina; a noite so assume depois das 18,6.
		var v := lerpf(float(tabela[0][i]), float(tabela[2][i]),
			f_noite)
		v = lerpf(v, float(tabela[1][i]), quente * (1.0 - f_noite))
		valores.append(v)
	env.adjustment_enabled = true
	env.adjustment_brightness = valores[0]
	env.adjustment_contrast = valores[1]
	env.adjustment_saturation = valores[2]
	env.tonemap_exposure = valores[3]


func configurar(zona_nome: String, alvo_no: Node3D,
		pos_forja := Vector3.INF) -> void:
	zona = zona_nome
	alvo = alvo_no
	name = "VisuaisAproveitaveis"
	_montar_particulas(pos_forja)
	_montar_scatter()


func atualizar_hora(hora_dia: float) -> void:
	hora = hora_dia
	var dia := hora >= 6.2 and hora < 18.4
	for e in _emissores_dia:
		(e as GPUParticles3D).emitting = dia


# ---------------- camera shake (item 2) ----------------
func disparar_shake(amp: float, dur := 0.35) -> void:
	# Reduzir movimento: amplitude a 1/4, nunca corte seco.
	# Le a preferencia salva (mesma chave do HUD enxuto).
	var reduzir := reduzir_movimento
	if not reduzir:
		var cfg := ConfigFile.new()
		if cfg.load("user://ilha_settings.cfg") == OK:
			reduzir = bool(cfg.get_value("hud",
				"reduzir_movimento", false))
	_shake_amp = amp * (0.25 if reduzir else 1.0)
	_shake_dur = dur
	_shake_t = dur
	shakes_disparados += 1


func deslocamento_shake() -> Vector3:
	if _shake_t <= 0.0:
		return Vector3.ZERO
	var f := _shake_t / _shake_dur
	return Vector3(sin(_tempo * 47.0), 0.6 * cos(_tempo * 59.0),
		cos(_tempo * 41.0)) * _shake_amp * f


func _process(delta: float) -> void:
	_tempo += delta
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
	# Emissores ambientais acompanham o jogador (caixa local,
	# sem cobrir o mapa inteiro nem gastar fora de tela).
	if alvo != null:
		for e in _emissores_dia:
			var no := e as Node3D
			no.position.x = alvo.position.x
			no.position.z = alvo.position.z
	if _faiscas != null:
		_faiscas.amount_ratio = clampf(
			0.25 + 0.75 * nivel_forja, 0.0, 1.0)
		_faiscas.emitting = nivel_forja > 0.05


# ---------------- particulas (item 3) ----------------
func _malha_folha() -> ArrayMesh:
	# Losango alongado com centro levantado (dobra): 4 tris,
	# pontas em cima/baixo, area ~1/3 do quad antigo.
	var topo := Vector3(0, 0.16, 0)
	var baixo := Vector3(0, -0.16, 0)
	var dir := Vector3(0.07, 0, 0.02)
	var esq := Vector3(-0.07, 0, 0.02)
	var centro := Vector3(0, 0, 0.05)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	for tri in [[topo, dir, centro], [dir, baixo, centro],
			[baixo, esq, centro], [esq, topo, centro]]:
		for v in tri:
			verts.append(v)
			normais.append(Vector3(0, 0, 1))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


func _emissor(nome: String, pos: Vector3, qtd: int,
		vida: float, caixa: Vector3, vel: Vector3,
		grav: Vector3, cor: Color, tamanho: float,
		quad := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = qtd
	p.lifetime = vida
	p.preprocess = vida
	p.position = pos
	p.visibility_aabb = AABB(-caixa - Vector3(2, 2, 2),
		(caixa + Vector3(2, 2, 2)) * 2.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = caixa
	mat.direction = vel.normalized()
	mat.spread = 35.0
	mat.initial_velocity_min = vel.length() * 0.5
	mat.initial_velocity_max = vel.length()
	mat.gravity = grav
	mat.scale_min = tamanho * 0.7
	mat.scale_max = tamanho * 1.3
	mat.color = cor
	p.process_material = mat
	var mm := StandardMaterial3D.new()
	mm.albedo_color = cor
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if cor.a < 1.0:
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var malha: Mesh
	if quad:
		# Folha pontuda com dobra central, NUNCA QuadMesh
		# solido: o retangulo verde sem alpha lia como
		# quadrado flutuando pelo mapa (apontado 2026-12-31).
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		malha = _malha_folha()
		mat.angle_min = -180.0
		mat.angle_max = 180.0
		mat.angular_velocity_min = -90.0
		mat.angular_velocity_max = 90.0
		# Variacao de tom por particula (verde -> amarelo
		# seco), para nao ler como carimbo repetido.
		var grad := Gradient.new()
		grad.set_color(0, Color(0.36, 0.58, 0.24, 0.92))
		grad.set_color(1, Color(0.62, 0.66, 0.30, 0.92))
		var rampa := GradientTexture1D.new()
		rampa.gradient = grad
		mat.color_ramp = rampa
	else:
		var s := SphereMesh.new()
		s.radius = 0.045
		s.height = 0.09
		s.radial_segments = 5
		s.rings = 2
		mm.emission_enabled = true
		mm.emission = cor
		mm.emission_energy_multiplier = 1.6
		malha = s
	malha.surface_set_material(0, mm)
	p.draw_pass_1 = malha
	add_child(p)
	return p


func _montar_particulas(pos_forja: Vector3) -> void:
	var centro := alvo.position if alvo != null else Vector3.ZERO
	match zona:
		"vilarejo", "floresta", "fazenda":
			_emissores_dia.append(_emissor("Polen",
				Vector3(centro.x, 2.2, centro.z), 120, 6.0,
				Vector3(11, 2.0, 11), Vector3(0.35, 0.12, 0.2),
				Vector3(0, 0.03, 0), Color(1.0, 0.92, 0.65, 0.85),
				1.0))
			_emissores_dia.append(_emissor("Folhas",
				Vector3(centro.x, 3.8, centro.z), 60, 5.0,
				Vector3(12, 0.5, 12), Vector3(0.5, -0.1, 0.3),
				Vector3(0, -0.35, 0), Color(0.42, 0.62, 0.27, 0.92),
				1.0, true))
		"mina":
			# Poeira suspensa na luz das lanternas (dia/noite).
			_emissor("PoeiraMina",
				Vector3(centro.x, 2.4, centro.z), 90, 7.0,
				Vector3(10, 1.8, 10), Vector3(0.18, 0.05, 0.12),
				Vector3(0, -0.02, 0), Color(0.95, 0.88, 0.72, 0.7),
				0.8)
	if pos_forja != Vector3.INF:
		# Faiscas na BOCA da forja (na previa o emissor ficou
		# dentro da construcao e nao lia): maiores e quentes.
		_faiscas = _emissor("FaiscasBocaForja", pos_forja, 80,
			0.9, Vector3(0.30, 0.12, 0.16),
			Vector3(0.35, 1.9, 0.55), Vector3(0, -3.4, 0),
			Color(1.0, 0.62, 0.20), 1.25)


# ---------------- scatter procedural (item 5) ----------------
func _malha_tufo_laminas() -> ArrayMesh:
	# 7 laminas triangulares em leque = 7 tris. O tufo antigo
	# era cruz de 2 quads trapezoidais SOLIDOS sem textura/
	# alpha: lia como placa verde (quadrado) no chao. Lamina
	# fina com gradiente base escura -> ponta clara le como
	# capim de qualquer angulo; cor por instancia via
	# MultiMesh multiplica o gradiente.
	# [angulo, inclinacao, altura, meia-largura, afastamento]
	var laminas := [
		[0.0, 0.10, 0.44, 0.035, 0.02],
		[0.9, 0.16, 0.38, 0.032, 0.07],
		[1.8, 0.13, 0.42, 0.034, 0.05],
		[2.7, 0.18, 0.34, 0.030, 0.09],
		[3.6, 0.12, 0.40, 0.033, 0.04],
		[4.5, 0.17, 0.36, 0.031, 0.08],
		[5.4, 0.14, 0.46, 0.035, 0.03],
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var cor_base := Color(0.42, 0.52, 0.40)
	var cor_ponta := Color(1.0, 1.0, 0.82)
	for lam in laminas:
		var dir := Vector3(cos(lam[0]), 0, sin(lam[0]))
		var perp := Vector3(-dir.z, 0, dir.x)
		var centro: Vector3 = dir * lam[4]
		# Base enterrada 0,02: nunca flutua sobre o chao.
		var a: Vector3 = centro - perp * lam[3] \
			+ Vector3(0, -0.02, 0)
		var b: Vector3 = centro + perp * lam[3] \
			+ Vector3(0, -0.02, 0)
		var ponta: Vector3 = centro + dir * lam[1] \
			+ Vector3(0, lam[2], 0)
		verts.append_array([a, b, ponta])
		for i in 3:
			normais.append(Vector3.UP)
		cores.append_array([cor_base, cor_base, cor_ponta])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	malha.surface_set_material(0, mat)
	return malha


func _malha_pedra_octa() -> ArrayMesh:
	# Octaedro achatado = 8 tris (esfera tinha 48 e estourava
	# o orcamento de tris do setor do vilarejo na auditoria).
	var topo := Vector3(0, 0.14, 0)
	var base := Vector3(0, -0.06, 0)
	var anel := [Vector3(0.18, 0, 0), Vector3(0, 0, 0.15),
		Vector3(-0.18, 0, 0), Vector3(0, 0, -0.15)]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	for i in 4:
		var a: Vector3 = anel[i]
		var b: Vector3 = anel[(i + 1) % 4]
		for tri in [[topo, a, b], [base, b, a]]:
			var n: Vector3 = (tri[1] - tri[0]).cross(
				tri[2] - tri[0]).normalized()
			for v in tri:
				verts.append(v)
				normais.append(n)
				cores.append(Color.WHITE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	malha.surface_set_material(0, mat)
	return malha

func _aceita_scatter(p: Vector2) -> bool:
	match zona:
		"vilarejo":
			if Vector2(p.x, p.y - 2.0).length() < 7.0:
				return false  # praca livre
			if absf(p.x) < 2.4 and p.y > -30.0:
				return false  # caminho central livre
			return true
		"floresta":
			if absf(p.x) < 2.8:
				return false  # trilha central livre
			if p.distance_to(Vector2(-19, -18)) < 9.5:
				return false  # covil livre
			if p.distance_to(Vector2(19, -18)) < 9.5:
				return false  # acampamento livre
			if p.distance_to(Vector2(0, -29)) < 6.0:
				return false  # aproche da mina livre
			return true
		"fazenda":
			# So no entorno: nunca dentro do lote construivel.
			return absf(p.x) > 15.0 or absf(p.y) > 11.0
		"mina":
			if absf(p.x) < 3.2:
				return false  # trilhos/rota livres
			return true
	return true


func _montar_scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261231
	var pedra := _malha_pedra_octa()
	# [malha, quantidade, tipo, alcance]
	var lotes: Array
	match zona:
		"vilarejo":
			lotes = [[_malha_tufo_laminas(), 500, "tufos", 32.0],
				[pedra, 220, "pedras_flores", 32.0]]
		"floresta":
			lotes = [[_malha_tufo_laminas(), 650, "tufos", 34.0],
				[pedra, 220, "pedras_flores", 34.0]]
		"fazenda":
			lotes = [[_malha_tufo_laminas(), 420, "tufos", 24.0],
				[pedra, 140, "pedras_flores", 24.0]]
		"mina":
			lotes = [[pedra, 260, "entulho", 17.0]]
		_:
			lotes = []
	for par in lotes:
		# Fatiado por quadrante: culling real por frustum e o
		# orcamento de tris por setor conta so o quadrante
		# visivel (vilarejo ~60 mil/setor).
		var quadrantes := {}
		var postos := 0
		var tentativas := 0
		while postos < par[1] and tentativas < par[1] * 40:
			tentativas += 1
			var x := rng.randf_range(-par[3], par[3])
			var z := rng.randf_range(-par[3], par[3])
			if not _aceita_scatter(Vector2(x, z)):
				continue
			var esc := rng.randf_range(0.7, 1.5)
			var esc_y := esc * rng.randf_range(0.55, 0.85) \
				if par[2] == "tufos" else esc * 0.55
			var base := Basis(Vector3.UP,
				rng.randf_range(0.0, TAU)).scaled(
				Vector3(esc, esc_y, esc))
			# Tufo nasce no chao (base da lamina enterrada);
			# y positivo lia como flutuando.
			var y := 0.0 if par[2] == "tufos" else 0.05
			var cor: Color
			if par[2] == "tufos":
				cor = Color(0.16, 0.38, 0.15).lerp(
					Color(0.32, 0.52, 0.20), rng.randf())
			elif par[2] == "entulho":
				cor = Color(0.42, 0.40, 0.40).lerp(
					Color(0.62, 0.58, 0.52), rng.randf())
			elif rng.randf() < 0.35:
				cor = [Color(0.85, 0.65, 0.22),
					Color(0.80, 0.42, 0.50),
					Color(0.85, 0.82, 0.72)][rng.randi_range(0, 2)]
			else:
				cor = Color(0.42, 0.41, 0.39).lerp(
					Color(0.58, 0.56, 0.52), rng.randf())
			var chave := Vector2i(1 if x >= 0.0 else -1,
				1 if z >= 0.0 else -1)
			if not quadrantes.has(chave):
				quadrantes[chave] = []
			quadrantes[chave].append([Transform3D(base,
				Vector3(x, y, z)), cor])
			postos += 1
		for chave in quadrantes:
			var lista: Array = quadrantes[chave]
			var centro := Vector3(chave.x * par[3] * 0.5, 0,
				chave.y * par[3] * 0.5)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = par[0]
			mm.instance_count = lista.size()
			for i in lista.size():
				var t: Transform3D = lista[i][0]
				t.origin -= centro
				mm.set_instance_transform(i, t)
				mm.set_instance_color(i, lista[i][1])
			var inst := MultiMeshInstance3D.new()
			inst.name = "Scatter_%s_%d_%d" % [par[2],
				chave.x, chave.y]
			inst.multimesh = mm
			inst.position = centro
			inst.custom_aabb = AABB(
				Vector3(-par[3] * 0.5, -1, -par[3] * 0.5),
				Vector3(par[3], 3, par[3]))
			inst.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)
			scatter_draws += 1
		scatter_instancias += postos
