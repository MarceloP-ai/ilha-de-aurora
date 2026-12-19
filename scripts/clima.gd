extends Node3D
## Chuva sazonal com tempestade e raios — Ilha de Aurora.
##
## Calendário: 4 estações, 3 dias de jogo cada, ciclo de 12 dias.
## O dia muda às 06:00, integrado ao ciclo de 15 minutos. Cada
## estação tem probabilidade, duração, intensidade e vento próprios:
## primavera moderada e frequente; verão com pancadas curtas e
## fortes, vento, raios e trovões; outono com garoa longa e céu
## cinzento; inverno com chuva rara, fria e ventosa.
##
## Visual leve para o S24: duas GPUParticles3D seguindo o Nino
## (gotas + respingos), sem luz nova. As nuvens escurecem antes da
## chuva, a intensidade entra e sai suavemente, os vagalumes se
## escondem, a vegetação e a água respondem ao vento/chuva por
## parâmetros globais de shader e o som é gerado em código.
## Raios são distantes, sem dano, um clarão suave por descarga e
## trovão atrasado — sem estrobo rápido.

const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Hibrido := preload("res://scripts/terreno_hibrido.gd")
const ESTACOES_CHAVE: Array[String] = ["primavera", "verao", "outono", "inverno"]

const ESTACOES: Array[String] = ["Primavera", "Verão", "Outono", "Inverno"]
const DIAS_POR_ESTACAO := 3
const DIAS_CICLO := 12
const MAX_GOTAS := 2200
const MAX_RESPINGOS := 420
const RAIO_MIN_INTERVALO := 7.0
const RAIO_MAX_INTERVALO := 16.0
const CLARAO_MAX_ALFA := 0.26

# Perfil por estação. tempos em segundos de jogo (o dormir a 10x
# também faz o clima avançar, como o relógio).
const PERFIS: Array = [
	{ # Primavera
		"probabilidade": 0.68, "tipo": "chuva", "intensidade": 0.58,
		"limpo_min": 110.0, "limpo_max": 230.0,
		"chuva_min": 90.0, "chuva_max": 180.0, "vento": 0.35,
	},
	{ # Verão
		"probabilidade": 0.46, "tipo": "tempestade", "intensidade": 1.0,
		"limpo_min": 170.0, "limpo_max": 340.0,
		"chuva_min": 45.0, "chuva_max": 95.0, "vento": 1.0,
	},
	{ # Outono
		"probabilidade": 0.82, "tipo": "garoa", "intensidade": 0.30,
		"limpo_min": 80.0, "limpo_max": 180.0,
		"chuva_min": 180.0, "chuva_max": 320.0, "vento": 0.22,
	},
	{ # Inverno
		"probabilidade": 0.26, "tipo": "chuva_fria", "intensidade": 0.46,
		"limpo_min": 240.0, "limpo_max": 430.0,
		"chuva_min": 60.0, "chuva_max": 125.0, "vento": 0.62,
	},
]

var _nino: Node3D = null
var _camera: Camera3D = null
var _canvas: CanvasLayer = null
var _day_night: Node = null
var _placement: Node = null
var _resources: Node = null
var _main: Node = null
var _sound: Node = null

var _rng := RandomNumberGenerator.new()
var _dia := 0
var _estado := "limpo" # limpo, nublado, chuva, tempestade, garoa, chuva_fria
var _proximo_tipo := ""
var _timer := 150.0
var _intensidade := 0.0
var _intensidade_alvo := 0.0
var _nuvem := 0.0
var _nuvem_alvo := 0.0
var _vento := 0.0
var _vento_alvo := 0.0
var _chuva_suave := false
var _reduzir_movimento := false
var _hora_anterior := 8.0
var _tempo := 0.0
var _raio_timer := 9.0
var _raio_visivel_t := 0.0
var _clarao := 0.0
var _trovoes: Array[float] = []
var _total_raios := 0
var _ultimo_raio_em := -100.0
var _colisores_timer := 0.0
var _hud_timer := 0.0
# Segundo log S24: fatores globais/particulas/som a cada
# quadro para transicoes de 6-9 s. Aplica a 10 Hz (ou na
# hora com forcar); o emissor so muda de grelha quando o
# Nino muda de celula de 1 m.
var _fatores_t := 99.0
var _grelha_emissor := Vector2(9999.0, 9999.0)
var _hud_texto := ""

var _gotas: GPUParticles3D = null
var _respingos: GPUParticles3D = null
var _mat_gotas: ParticleProcessMaterial = null
var _raio_mesh: MeshInstance3D = null
var _clarao_rect: ColorRect = null
var _hud_panel: PanelContainer = null
var _hud_label: Label = null
var _hud_dot: ColorRect = null
var _hud_chuva_linhas: Array[ColorRect] = []
var _hud_raio: Polygon2D = null
var _colisores: Array[GPUParticlesCollisionBox3D] = []


static func perfil_da_estacao(estacao: int) -> Dictionary:
	return PERFIS[clampi(estacao, 0, 3)]


static func decidir_evento(estacao: int, rng: RandomNumberGenerator) -> String:
	var perfil := perfil_da_estacao(estacao)
	if rng.randf() < float(perfil["probabilidade"]):
		return String(perfil["tipo"])
	return ""


func setup(nino: Node3D, camera: Camera3D, canvas: CanvasLayer,
		day_night: Node, placement: Node, resources: Node,
		main_node: Node, sound: Node) -> void:
	_nino = nino
	_camera = camera
	_canvas = canvas
	_day_night = day_night
	_placement = placement
	_resources = resources
	_main = main_node
	_sound = sound
	_rng.seed = 20261215
	if _day_night != null:
		_hora_anterior = float(_day_night.get_hour())
	_construir_particulas()
	_construir_raio()
	_construir_hud()
	_iniciar_limpo(true)
	_atualizar_colisores_abrigo()
	_aplicar_fatores(true)


func get_dia() -> int:
	return _dia


func get_estacao() -> int:
	return int(floor(float(posmod(_dia, DIAS_CICLO)) / float(DIAS_POR_ESTACAO)))


func get_estacao_nome() -> String:
	return ESTACOES[get_estacao()]


func get_estado() -> String:
	return _estado


func get_estado_nome() -> String:
	match _estado:
		"nublado":
			return "Nublado"
		"chuva":
			return "Chuva"
		"tempestade":
			return "Tempestade"
		"garoa":
			return "Garoa"
		"chuva_fria":
			return "Chuva fria"
	return "Limpo"


func get_intensidade() -> float:
	return _intensidade


func get_nuvem() -> float:
	return _nuvem


func get_vento() -> float:
	return _vento


func set_chuva_suave(v: bool) -> void:
	# So apresentacao: probabilidade, duracao, frio, save e
	# mecanicas da chuva nao mudam.
	_chuva_suave = v
	_aplicar_fatores(true)


func is_chuva_suave() -> bool:
	return _chuva_suave


func set_reduzir_movimento(v: bool) -> void:
	_reduzir_movimento = v
	if v:
		_clarao = 0.0
		if _clarao_rect != null:
			_clarao_rect.visible = false
	_aplicar_fatores(true)


func is_reduzir_movimento() -> bool:
	return _reduzir_movimento


func is_raining() -> bool:
	return _intensidade > 0.03


func is_storm() -> bool:
	return _estado == "tempestade" and _intensidade > 0.25


func get_total_raios() -> int:
	return _total_raios


func get_clarao() -> float:
	return _clarao


func is_sheltered(pos: Vector3) -> bool:
	if _placement == null or not _placement.has_method("get_shelter_infos"):
		return false
	for s in _placement.get_shelter_infos():
		var c: Vector2 = s["pos"]
		var rot := deg_to_rad(float(s.get("rot", 0)))
		var dx := pos.x - c.x
		var dz := pos.z - c.y
		var lx := dx * cos(rot) - dz * sin(rot)
		var lz := dx * sin(rot) + dz * cos(rot)
		var half: Vector2 = s.get("interior_half", Vector2(1.9, 1.65))
		if absf(lx) <= half.x and absf(lz) <= half.y:
			return true
	return false


func _nome_tipo(tipo: String) -> String:
	match tipo:
		"tempestade":
			return "tempestade"
		"garoa":
			return "garoa"
		"chuva_fria":
			return "chuva fria"
		"chuva":
			return "chuva"
	return "céu limpo"


func get_previsao_texto() -> String:
	# Previsão honesta a partir do estado já decidido pelo
	# sistema (não inventa um segundo sorteio): nublado é
	# chuva a chegar; limpo com próximo tipo é risco próximo.
	if is_raining():
		return "%s agora" % get_estado_nome().to_lower()
	if _estado == "nublado":
		var tipo := _proximo_tipo if _proximo_tipo != "" \
			else String(_perfil()["tipo"])
		return "%s a chegar" % _nome_tipo(tipo)
	if _proximo_tipo != "" and _timer <= 120.0:
		return "risco de %s em breve" % _nome_tipo(_proximo_tipo)
	return "sem chuva prevista já"


func get_resumo_amanhecer() -> String:
	return "Dia %d · %s · %s" % [_dia + 1,
		get_estacao_nome(), get_previsao_texto()]


func get_save_data() -> Dictionary:
	return {
		"dia": _dia,
		"estado": _estado,
		"proximo_tipo": _proximo_tipo,
		"timer": _timer,
		"intensidade": _intensidade,
		"nuvem": _nuvem,
		"vento": _vento,
		"rng_state": int(_rng.state),
	}


func apply_save_data(d: Dictionary) -> void:
	# Save antigo sem clima: Primavera, dia 0, céu limpo.
	_dia = maxi(0, int(d.get("dia", 0)))
	_estado = String(d.get("estado", "limpo"))
	if _estado not in ["limpo", "nublado", "chuva", "tempestade", "garoa", "chuva_fria"]:
		_estado = "limpo"
	_proximo_tipo = String(d.get("proximo_tipo", ""))
	_timer = clampf(float(d.get("timer", 150.0)), 1.0, 600.0)
	_intensidade = clampf(float(d.get("intensidade", 0.0)), 0.0, 1.0)
	_nuvem = clampf(float(d.get("nuvem", 0.0)), 0.0, 1.0)
	_vento = clampf(float(d.get("vento", 0.0)), 0.0, 1.0)
	if d.has("rng_state"):
		_rng.state = int(d["rng_state"])
	_definir_alvos_do_estado()
	Hibrido.aplicar_estacao(ESTACOES_CHAVE[get_estacao()])
	if _day_night != null:
		_hora_anterior = float(_day_night.get_hour())
	_aplicar_fatores(true)
	_atualizar_hud(true)


func debug_set_dia(dia: int) -> void:
	_dia = maxi(0, dia)
	Hibrido.aplicar_estacao(ESTACOES_CHAVE[get_estacao()])
	_atualizar_hud(true)


func debug_force_weather(tipo: String, duracao: float = 120.0) -> void:
	if tipo == "limpo":
		_estado = "limpo"
		_proximo_tipo = ""
		_timer = duracao
	elif tipo == "nublado":
		_estado = "nublado"
		_proximo_tipo = String(perfil_da_estacao(get_estacao())["tipo"])
		_timer = duracao
	else:
		_estado = tipo
		_timer = duracao
		_raio_timer = minf(_raio_timer, 2.0)
	_definir_alvos_do_estado()
	_aplicar_fatores(true)
	_atualizar_hud(true)


func debug_strike() -> void:
	_disparar_raio()


func get_resumo() -> Dictionary:
	return {
		"dia": _dia,
		"estacao": get_estacao_nome(),
		"estado": _estado,
		"intensidade": _intensidade,
		"nuvem": _nuvem,
		"vento": _vento,
		"gotas_max": MAX_GOTAS,
		"respingos_max": MAX_RESPINGOS,
		"gotas_ratio": _gotas.amount_ratio if _gotas != null else 0.0,
		"respingos_ratio": _respingos.amount_ratio if _respingos != null else 0.0,
		"draw_calls_chuva": 2,
		"raios": _total_raios,
		"clarao": _clarao,
		"hud": _hud_label.text if _hud_label != null else "",
	}


func _perfil() -> Dictionary:
	return perfil_da_estacao(get_estacao())


func _iniciar_limpo(inicial: bool = false) -> void:
	var perfil := _perfil()
	_estado = "limpo"
	_proximo_tipo = decidir_evento(get_estacao(), _rng)
	_timer = _rng.randf_range(float(perfil["limpo_min"]), float(perfil["limpo_max"]))
	if inicial:
		# A primeira manhã começa limpa; a primeira chuva da
		# primavera chega depois de o jogador se orientar.
		_timer = maxf(_timer, 120.0)
	_definir_alvos_do_estado()


func _iniciar_nublado() -> void:
	_estado = "nublado"
	_timer = _rng.randf_range(18.0, 30.0)
	_definir_alvos_do_estado()
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast("As nuvens estão fechando…")


func _iniciar_chuva() -> void:
	var perfil := _perfil()
	_estado = _proximo_tipo if _proximo_tipo != "" else String(perfil["tipo"])
	_proximo_tipo = ""
	_timer = _rng.randf_range(float(perfil["chuva_min"]), float(perfil["chuva_max"]))
	_raio_timer = _rng.randf_range(3.0, 8.0)
	_definir_alvos_do_estado()
	if _resources != null and _resources.has_method("show_toast"):
		if _estado == "tempestade":
			_resources.show_toast("Tempestade de verão — procura abrigo")
		elif _estado == "garoa":
			_resources.show_toast("Garoa de outono")
		elif _estado == "chuva_fria":
			_resources.show_toast("Chuva fria de inverno")
		else:
			_resources.show_toast("Começou a chover")


func _definir_alvos_do_estado() -> void:
	var perfil := _perfil()
	match _estado:
		"limpo":
			_intensidade_alvo = 0.0
			_nuvem_alvo = 0.08 if get_estacao() == 2 else 0.0
			_vento_alvo = 0.08 if get_estacao() == 3 else 0.0
		"nublado":
			_intensidade_alvo = 0.0
			_nuvem_alvo = 0.82
			_vento_alvo = float(perfil["vento"]) * 0.55
		_:
			_intensidade_alvo = float(perfil["intensidade"])
			# Se o save trouxer um tipo de outra estação, mantém
			# a leitura do tipo sem trocar a estação guardada.
			if _estado == "tempestade":
				_intensidade_alvo = 1.0
			elif _estado == "garoa":
				_intensidade_alvo = 0.30
			elif _estado == "chuva_fria":
				_intensidade_alvo = 0.46
			_nuvem_alvo = 1.0
			_vento_alvo = float(perfil["vento"])
			if _estado == "tempestade":
				_vento_alvo = 1.0


func _avancar_estado() -> void:
	match _estado:
		"limpo":
			if _proximo_tipo != "":
				_iniciar_nublado()
			else:
				_iniciar_limpo()
		"nublado":
			_iniciar_chuva()
		_:
			_iniciar_limpo()


func _process(delta: float) -> void:
	_tempo += delta
	var escala := 1.0
	if _day_night != null and _day_night.has_method("get_time_scale"):
		escala = float(_day_night.get_time_scale())
	var dt_jogo := delta * escala
	_atualizar_dia()
	_timer -= dt_jogo
	if _timer <= 0.0:
		_avancar_estado()
	# Transições suaves, sem ligar/desligar a chuva de repente.
	var passo := clampf(delta / 7.0, 0.0, 1.0)
	_intensidade = lerpf(_intensidade, _intensidade_alvo, passo)
	_nuvem = lerpf(_nuvem, _nuvem_alvo, clampf(delta / 9.0, 0.0, 1.0))
	_vento = lerpf(_vento, _vento_alvo, clampf(delta / 6.0, 0.0, 1.0))
	if _intensidade < 0.002 and _intensidade_alvo == 0.0:
		_intensidade = 0.0
	_atualizar_raios(delta)
	_seguir_nino()
	_fatores_t += delta
	if _fatores_t >= 0.1 or _clarao > 0.003:
		_fatores_t = 0.0
		_aplicar_fatores(false)
	_colisores_timer -= delta
	if _colisores_timer <= 0.0:
		_colisores_timer = 1.0
		_atualizar_colisores_abrigo()
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.5
		_atualizar_hud(false)


func _atualizar_dia() -> void:
	if _day_night == null:
		return
	var hora := float(_day_night.get_hour())
	var salto := absf(hora - _hora_anterior)
	# Cruzar as 06:00 dormindo/acordado muda o dia. Saltos de
	# carregamento de save não contam como dias jogados.
	var cruzou_seis := (_hora_anterior < 6.0 and hora >= 6.0 and hora < 18.0) \
		or (_hora_anterior >= 18.0 and hora >= 6.0 and hora < 12.0)
	if cruzou_seis and salto < 13.0:
		var estacao_antes := get_estacao()
		_dia += 1
		if get_estacao() != estacao_antes:
			# Tinta de estação do terreno híbrido.
			Hibrido.aplicar_estacao(ESTACOES_CHAVE[get_estacao()])
			if _resources != null and _resources.has_method("show_toast"):
				_resources.show_toast("Nova estação: " + get_estacao_nome())
		_atualizar_hud(true)
	_hora_anterior = hora


func _seguir_nino() -> void:
	if _nino == null:
		return
	# Grelha de 1 m: o emissor acompanha a câmara sem as gotas
	# já no ar "nadarem" com cada passo do Nino.
	var centro := Vector3(roundf(_nino.position.x), 0.0, roundf(_nino.position.z))
	if Vector2(centro.x, centro.z) == _grelha_emissor:
		return
	_grelha_emissor = Vector2(centro.x, centro.z)
	if _gotas != null:
		_gotas.position = centro + Vector3(0, 13.0, 0)
	if _respingos != null:
		_respingos.position = centro + Vector3(0, Terreno.altura(centro.x, centro.z) + 0.04, 0)


func _aplicar_fatores(forcar: bool) -> void:
	var ratio := clampf(_intensidade, 0.0, 1.0)
	if _chuva_suave:
		ratio *= 0.35
	var vento_visual := _vento * (0.30 if _reduzir_movimento else 1.0)
	if _gotas != null:
		_gotas.amount_ratio = ratio
		_gotas.visible = ratio > 0.01
	if _respingos != null:
		_respingos.amount_ratio = ratio
		_respingos.visible = ratio > 0.01
	if _mat_gotas != null:
		_mat_gotas.gravity = Vector3(vento_visual * 5.5, -23.0, vento_visual * 1.9)
		_mat_gotas.initial_velocity_min = 1.5 + vento_visual * 1.5
		_mat_gotas.initial_velocity_max = 2.5 + vento_visual * 2.0
	if _day_night != null and _day_night.has_method("set_weather_factors"):
		_day_night.set_weather_factors(_nuvem, _intensidade, 0.0 if (_reduzir_movimento or _chuva_suave) else _clarao, get_estacao())
	RenderingServer.global_shader_parameter_set("clima_vento", vento_visual)
	RenderingServer.global_shader_parameter_set("clima_chuva", ratio)
	if _main != null and _main.has_method("set_weather_wind"):
		_main.set_weather_wind(vento_visual)
	if _sound != null and _sound.has_method("set_rain"):
		var abrigado := _nino != null and is_sheltered(_nino.position)
		_sound.set_rain(_intensidade * (0.45 if abrigado else 1.0) * (0.55 if _chuva_suave else 1.0))


func _atualizar_raios(delta: float) -> void:
	if _reduzir_movimento or _chuva_suave:
		# Sem clarão nem fita visual; trovão continua como aviso
		# sonoro e a tempestade continua a existir no mundo.
		_clarao = 0.0
		if _clarao_rect != null:
			_clarao_rect.visible = false
		if _raio_mesh != null:
			_raio_mesh.visible = false
	if _raio_visivel_t > 0.0:
		_raio_visivel_t -= delta
		if _raio_visivel_t <= 0.0 and _raio_mesh != null:
			_raio_mesh.visible = false
	_clarao = maxf(0.0, _clarao - delta / 0.45)
	if _clarao_rect != null:
		_clarao_rect.modulate.a = _clarao
		_clarao_rect.visible = _clarao > 0.003
	for i in range(_trovoes.size() - 1, -1, -1):
		_trovoes[i] -= delta
		if _trovoes[i] <= 0.0:
			_trovoes.remove_at(i)
			if _sound != null and _sound.has_method("play_thunder"):
				_sound.play_thunder()
			if _main != null and _main.has_method("vibrate"):
				_main.vibrate(35)
	if not is_storm():
		return
	_raio_timer -= delta
	if _raio_timer <= 0.0:
		_disparar_raio()
		_raio_timer = _rng.randf_range(RAIO_MIN_INTERVALO, RAIO_MAX_INTERVALO)


func _disparar_raio() -> void:
	# Um clarão suave por descarga, no máximo um a cada 7 s no
	# ciclo natural: sem estrobo e sem dano ao Nino.
	_total_raios += 1
	_ultimo_raio_em = _tempo
	_clarao = CLARAO_MAX_ALFA
	if _clarao_rect != null:
		_clarao_rect.visible = true
		_clarao_rect.modulate.a = _clarao
	_construir_fita_raio()
	if _raio_mesh != null:
		_raio_mesh.visible = true
	_raio_visivel_t = 0.14
	_trovoes.append(_rng.randf_range(0.8, 2.5))


func _construir_particulas() -> void:
	# Gotas: risquinhos inclinados pelo vento, 1 draw call.
	_gotas = GPUParticles3D.new()
	_gotas.name = "ChuvaGotas"
	_gotas.amount = MAX_GOTAS
	_gotas.lifetime = 0.72
	_gotas.preprocess = 0.72
	_gotas.local_coords = false
	_gotas.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	_gotas.visibility_aabb = AABB(Vector3(-22, -16, -18), Vector3(44, 20, 36))
	_gotas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat_gotas = ParticleProcessMaterial.new()
	_mat_gotas.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_mat_gotas.emission_box_extents = Vector3(16, 0.1, 12)
	_mat_gotas.direction = Vector3(0.18, -1, 0.06).normalized()
	_mat_gotas.spread = 3.0
	_mat_gotas.gravity = Vector3(0, -23, 0)
	_mat_gotas.initial_velocity_min = 1.5
	_mat_gotas.initial_velocity_max = 2.5
	_mat_gotas.scale_min = 0.75
	_mat_gotas.scale_max = 1.25
	_mat_gotas.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_gotas.process_material = _mat_gotas
	var quad := QuadMesh.new()
	quad.size = Vector2(0.028, 0.44)
	var mat_gota := StandardMaterial3D.new()
	mat_gota.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_gota.albedo_color = Color(0.72, 0.86, 1.0, 0.46)
	mat_gota.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat_gota.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat_gota
	_gotas.draw_pass_1 = quad
	add_child(_gotas)
	# Respingos: anelzinhos que abrem no chão/água, 1 draw call.
	_respingos = GPUParticles3D.new()
	_respingos.name = "ChuvaRespingos"
	_respingos.amount = MAX_RESPINGOS
	_respingos.lifetime = 0.42
	_respingos.preprocess = 0.42
	_respingos.local_coords = false
	_respingos.visibility_aabb = AABB(Vector3(-20, -2, -16), Vector3(40, 4, 32))
	_respingos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_resp := ParticleProcessMaterial.new()
	mat_resp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat_resp.emission_box_extents = Vector3(15, 0.02, 11)
	mat_resp.direction = Vector3.UP
	mat_resp.spread = 0.0
	mat_resp.gravity = Vector3.ZERO
	mat_resp.initial_velocity_min = 0.0
	mat_resp.initial_velocity_max = 0.0
	mat_resp.scale_min = 0.7
	mat_resp.scale_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.35))
	curva.add_point(Vector2(1, 1.9))
	var curva_tex := CurveTexture.new()
	curva_tex.curve = curva
	mat_resp.scale_curve = curva_tex
	var grad := Gradient.new()
	grad.set_color(0, Color(0.82, 0.93, 1.0, 0.55))
	grad.set_color(1, Color(0.82, 0.93, 1.0, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	mat_resp.color_ramp = grad_tex
	_respingos.process_material = mat_resp
	var anel := TorusMesh.new()
	anel.inner_radius = 0.085
	anel.outer_radius = 0.115
	anel.rings = 12
	anel.ring_segments = 4
	var mat_anel := StandardMaterial3D.new()
	mat_anel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_anel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_anel.albedo_color = Color(0.82, 0.93, 1.0, 0.55)
	mat_anel.vertex_color_use_as_albedo = true
	anel.material = mat_anel
	_respingos.draw_pass_1 = anel
	add_child(_respingos)
	# Escudo do Nino: as gotas somem ao tocar nele, sem atravessar.
	if _nino != null:
		var escudo := GPUParticlesCollisionSphere3D.new()
		escudo.name = "EscudoChuvaNino"
		# Ajudante invisível: GPUParticlesCollisionSphere3D
		# não tem malha nem sombra, só colide com partículas.
		escudo.radius = 0.85
		escudo.position = Vector3(0, 1.55, 0)
		_nino.add_child(escudo)


func _atualizar_colisores_abrigo() -> void:
	# Caixas de colisão de partículas sobre os abrigos colocados:
	# a chuva não cai dentro da Cabana/Tenda/Caverna. Altura >= 1 m
	# para a gota rápida não saltar a caixa entre atualizações.
	var infos: Array = []
	if _placement != null and _placement.has_method("get_shelter_infos"):
		infos = _placement.get_shelter_infos()
	while _colisores.size() < infos.size():
		var caixa := GPUParticlesCollisionBox3D.new()
		caixa.name = "EscudoChuvaAbrigo"
		# Idem: caixa invisível sobre o abrigo, sem malha
		# nem sombra, só colide com partículas.
		add_child(caixa)
		_colisores.append(caixa)
	for i in _colisores.size():
		var caixa := _colisores[i]
		if i >= infos.size():
			caixa.visible = false
			continue
		var s: Dictionary = infos[i]
		var c: Vector2 = s["pos"]
		var half: Vector2 = s.get("interior_half", Vector2(1.9, 1.65))
		caixa.visible = true
		caixa.position = Vector3(c.x, 3.2, c.y)
		caixa.rotation.y = deg_to_rad(float(s.get("rot", 0)))
		caixa.size = Vector3(half.x * 2.0 + 1.2, 5.0, half.y * 2.0 + 1.2)


func _construir_raio() -> void:
	_raio_mesh = MeshInstance3D.new()
	_raio_mesh.name = "RaioDistante"
	_raio_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raio_mesh.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 40, 160))
	_raio_mesh.visible = false
	add_child(_raio_mesh)
	_clarao_rect = ColorRect.new()
	_clarao_rect.name = "ClaraoRaio"
	_clarao_rect.color = Color(0.88, 0.93, 1.0, 1.0)
	_clarao_rect.modulate.a = 0.0
	_clarao_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clarao_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clarao_rect.visible = false
	if _canvas != null:
		_canvas.add_child(_clarao_rect)


func _construir_fita_raio() -> void:
	if _raio_mesh == null or _nino == null:
		return
	# Descarga distante, atrás da ilha em relação à câmara
	# isométrica (noroeste), nunca sobre o Nino.
	# Na câmara ortográfica 45/45, uma descarga muito longe sai
	# do quadro; este afastamento põe a parte baixa da fita no
	# topo da tela, atrás da ilha e longe do Nino.
	var base := _nino.position + Vector3(
		_rng.randf_range(0.0, 4.0), 0.0, _rng.randf_range(-9.0, -6.0))
	var direita := Vector3(0.707, 0, -0.707)
	var pontos: Array[Vector3] = []
	var p := base + Vector3(0, 16.0, 0)
	for i in 10:
		pontos.append(p)
		p += Vector3(_rng.randf_range(-0.9, 0.9), -1.95, _rng.randf_range(-0.5, 0.5))
	pontos.append(Vector3(p.x, Terreno.altura(p.x, p.z) + 0.2, p.z))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in pontos.size():
		var largura := 0.16 if i < 3 else 0.10
		verts.append(pontos[i] - direita * largura)
		verts.append(pontos[i] + direita * largura)
		norms.append(Vector3(0.707, 0, 0.707))
		norms.append(Vector3(0.707, 0, 0.707))
		cols.append(Color(1, 1, 1, 0.95))
		cols.append(Color(1, 1, 1, 0.95))
		if i > 0:
			var b := (i - 1) * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.96, 1.0, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.75, 0.85, 1.0)
	mat.emission_energy_multiplier = 2.2
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	malha.surface_set_material(0, mat)
	_raio_mesh.mesh = malha


func _construir_hud() -> void:
	_hud_panel = PanelContainer.new()
	_hud_panel.name = "ClimaHUD"
	_hud_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hud_panel.offset_left = 12.0
	_hud_panel.offset_top = 76.0
	_hud_panel.offset_right = 228.0
	_hud_panel.offset_bottom = 110.0
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_theme_stylebox_override("panel", IlhaGohud.hud_panel_style(16, 0.78))
	if _canvas != null:
		_canvas.add_child(_hud_panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 7)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_child(fila)
	var icone := Control.new()
	icone.custom_minimum_size = Vector2(24, 24)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(icone)
	_hud_dot = ColorRect.new()
	_hud_dot.position = Vector2(6, 3)
	_hud_dot.size = Vector2(12, 12)
	_hud_dot.color = Color(1.0, 0.85, 0.35)
	_hud_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.add_child(_hud_dot)
	for i in 3:
		var linha := ColorRect.new()
		linha.position = Vector2(4.0 + float(i) * 7.0, 16.0)
		linha.size = Vector2(2, 7)
		linha.rotation = 0.35
		linha.color = Color(0.62, 0.82, 1.0)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.visible = false
		icone.add_child(linha)
		_hud_chuva_linhas.append(linha)
	_hud_raio = Polygon2D.new()
	_hud_raio.polygon = PackedVector2Array([
		Vector2(14, 0), Vector2(7, 13), Vector2(12, 13),
		Vector2(9, 24), Vector2(18, 10), Vector2(13, 10)])
	_hud_raio.color = Color(1.0, 0.88, 0.30)
	_hud_raio.visible = false
	icone.add_child(_hud_raio)
	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 16)
	_hud_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(_hud_label)
	_atualizar_hud(true)


func _atualizar_hud(forcar: bool) -> void:
	if _hud_label == null:
		return
	var texto := "%s · %s" % [get_estacao_nome(), get_estado_nome()]
	if texto == _hud_texto and not forcar:
		return
	_hud_texto = texto
	_hud_label.text = texto
	var chovendo := _estado in ["chuva", "tempestade", "garoa", "chuva_fria"]
	for linha in _hud_chuva_linhas:
		linha.visible = chovendo
	if _hud_raio != null:
		_hud_raio.visible = _estado == "tempestade"
	if _hud_dot != null:
		if _estado == "tempestade":
			_hud_dot.color = Color(0.38, 0.42, 0.55)
		elif chovendo or _estado == "nublado":
			_hud_dot.color = Color(0.62, 0.70, 0.82)
		else:
			_hud_dot.color = Color(1.0, 0.85, 0.35)
