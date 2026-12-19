extends Node3D
## Ciclo dia/noite — Ilha de Aurora.
## Um dia inteiro dura 900 s (15 min): 10 min de dia e 5 min de
## noite (escolha do Marcelo, 2026-12-11 — antes eram 240 s e o
## ciclo passava depressa demais). O mapeamento no relógio:
##   dia   06:00–18:00 (sol acima do horizonte): 12 h de jogo
##         em 600 s reais → 50 s por hora de jogo;
##   noite 18:00–06:00: 12 h de jogo em 300 s reais
##         → 25 s por hora de jogo.
## As horas do relógio são desiguais de propósito (é o que
## "10 min de dia, 5 de noite" significa); a janela de dormir
## (21:00–05:00) continua a mesma no relógio e dura 200 s reais.
## Começa de manhã (08:00). O mesmo DirectionalLight3D "Sol" faz de
## sol durante o dia e de luar à noite (fraco e azulado) — só há uma
## luz direcional na cena, como o Mobile exige. O céu é o Skybox
## diorama (shaders/skybox_diorama.gdshader, aprovado 2026-12-16:
## gradiente, sol/lua de brinquedo, estrelas e nuvens suaves em
## espaço de tela, sem texturas); as nuvens em bloco da cena ficam
## por cima. A luz ambiente, a névoa e a fogueira seguem o horário. Nada aqui aloca por quadro: só interpolações de
## cores, rotações e energias.
## Não mexe no modelo do Nino — isso fica para uma passada posterior.

const SkyboxShader := preload("res://shaders/skybox_diorama.gdshader")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const ThemedButtons := preload("res://ui/themed_buttons.gd")
const TerrenoHibrido := preload("res://scripts/terreno_hibrido.gd")

# Pacote noite+HUD (prévia aprovada pelo Marcelo em
# 2026-12-17, intensidade exata da prévia às 22:00):
# piso de ambiente azulado sem preto quase puro, luar frio,
# sombra mais suave, névoa fria e glow um pouco maior.
# Entra pelo fator pacote = night_factor^2: de dia é 0 e o
# dia fica praticamente igual; ao entardecer entra devagar
# para não lavar o pôr-do-sol quente; noite funda = 1 e os
# valores são exatamente os da prévia. Chuva/nuvens/clarão
# continuam a aplicar-se por cima, como antes.
const NOITE_AMBIENTE_COR := Color(0.50, 0.58, 0.80)
const NOITE_AMBIENTE_ENERGIA := 0.255
const NOITE_LUAR_COR := Color(0.62, 0.72, 0.96)
const NOITE_LUAR_ENERGIA := 0.175
const NOITE_SOMBRA_OPACIDADE := 0.70
const NOITE_SOMBRA_BLUR := 1.9
const NOITE_NEVOA_COR := Color(0.23, 0.28, 0.42)
const NOITE_NEVOA_ENERGIA := 0.15
const NOITE_GLOW := 0.82

const CYCLE_LENGTH := 900.0
const DAY_SECONDS := 600.0
const NIGHT_SECONDS := 300.0
const START_HOUR := 8.0
# Tinta do céu por estação (clima.gd: 0 primavera, 1 verão,
# 2 outono, 3 inverno), aplicada suave no shader do Skybox.
const TINTAS_ESTACAO: Array[Color] = [
	Color(0.55, 0.85, 0.60), Color(1.00, 0.82, 0.45),
	Color(0.95, 0.62, 0.35), Color(0.65, 0.78, 0.95),
]

const KEYS: Array = [
	# [hora, energia do sol/lua, cor do sol/lua, céu topo, céu horizonte,
	#  chão horizonte, luz ambiente, cor da névoa, energia da névoa,
	#  COR da luz ambiente (fonte = Color, não o céu — ver apply_time)].
	# Entardecer quente: o sol e o ambiente ficam laranja/dourado às
	# 18:00 e castanho quente às 20:00 — nunca azul, para a areia não
	# lavar para roxo. À noite o ambiente é azul-acinzentado mas fraco.
	[6.0, 0.70, Color(1.0, 0.65, 0.40), Color(0.45, 0.60, 0.85), Color(0.98, 0.75, 0.55), Color(0.98, 0.75, 0.55), 0.35, Color(0.95, 0.75, 0.60), 0.45, Color(0.95, 0.78, 0.62)],
	[8.0, 1.10, Color(1.0, 0.85, 0.65), Color(0.30, 0.55, 0.90), Color(0.75, 0.87, 0.97), Color(0.75, 0.87, 0.97), 0.45, Color(0.70, 0.83, 0.95), 0.50, Color(0.75, 0.85, 0.95)],
	[12.0, 1.35, Color(1.0, 0.90, 0.75), Color(0.25, 0.55, 0.90), Color(0.72, 0.86, 0.97), Color(0.72, 0.86, 0.97), 0.45, Color(0.60, 0.78, 0.92), 0.50, Color(0.72, 0.86, 0.97)],
	[16.0, 1.20, Color(1.0, 0.85, 0.60), Color(0.28, 0.55, 0.88), Color(0.80, 0.85, 0.90), Color(0.80, 0.85, 0.90), 0.42, Color(0.65, 0.78, 0.90), 0.50, Color(0.80, 0.85, 0.92)],
	[18.0, 0.60, Color(1.0, 0.55, 0.25), Color(0.38, 0.32, 0.58), Color(1.00, 0.62, 0.30), Color(1.00, 0.62, 0.30), 0.34, Color(0.98, 0.62, 0.38), 0.42, Color(1.00, 0.66, 0.38)],
	[20.0, 0.22, Color(0.95, 0.52, 0.28), Color(0.12, 0.14, 0.32), Color(0.72, 0.38, 0.22), Color(0.60, 0.34, 0.22), 0.22, Color(0.55, 0.38, 0.30), 0.28, Color(0.85, 0.55, 0.38)],
	# Noite AZUL/ROXA (grupo 3): o ambiente já não é um escurecer
	# plano — é azul-violeta (0.44, 0.42, 0.70) com energia 0.22,
	# para a cena ler como noite azul e os degraus dos blocos
	# continuarem legíveis. O dia não muda (os keyframes de dia
	# ficam como estavam).
	[24.0, 0.15, Color(0.50, 0.62, 0.95), Color(0.03, 0.05, 0.16), Color(0.10, 0.12, 0.28), Color(0.10, 0.12, 0.28), 0.22, Color(0.16, 0.18, 0.34), 0.15, Color(0.44, 0.42, 0.70)],
	[28.0, 0.16, Color(0.50, 0.62, 0.95), Color(0.04, 0.06, 0.18), Color(0.11, 0.13, 0.29), Color(0.11, 0.13, 0.29), 0.22, Color(0.17, 0.19, 0.36), 0.15, Color(0.46, 0.44, 0.72)],
	[30.0, 0.70, Color(1.0, 0.65, 0.40), Color(0.45, 0.60, 0.85), Color(0.98, 0.75, 0.55), Color(0.98, 0.75, 0.55), 0.35, Color(0.95, 0.75, 0.60), 0.45, Color(0.95, 0.78, 0.62)],
]

var _hour: float = START_HOUR
var _sun: DirectionalLight3D = null
var _env: Environment = null
var _fire_light: OmniLight3D = null
var _sky_mat: ShaderMaterial = null
var _follow: Node3D = null
var _island_center := Vector3(-0.5, 0, -0.5)
var _cloud_mats: Array[StandardMaterial3D] = []
var _label: Label = null
var _clock_panel: PanelContainer = null
var _clock_icon: ColorRect = null
var _clock_rays: Array = []
# Ícone do relógio em textura (sol dia / sol entardecer / lua):
# mostra-se quando há textura e esconde-se o disco desenhado;
# sem textura, fica o disco + raios desenhados (fallback).
var _clock_tex: TextureRect = null
var _time := 0.0
var _night_factor := 0.0
var _fator_pacote_noite := 0.0
var _fator_terreno_enviado := -1.0
var _fire_level := 0
# Escala de tempo (dormir): 1.0 = normal, 10.0 = avanço rápido
# visível — o sol/lua e o céu movem-se depressa, sem salto.
var _time_scale := 1.0
var _weather_cloud := 0.0
var _weather_rain := 0.0
var _weather_flash := 0.0
var _season := 0
var _sky_tempo := 0.0
var _sky_tempo_enviado := -1.0
# Segundo log S24 (2026-12-19): apply_time escrevia ~14
# uniforms do ceu + ambiente + rotulo a cada quadro para um
# ciclo que anda 50 s/hora de jogo. O relogio logico avanca
# a cada quadro; o visual aplica a 15 Hz (30 Hz a dormir),
# e na hora quando o clarão/estacao muda.
var _visual_t := 99.0
var _visual_forcar := true
var _minuto_rotulo := -1


func set_time_scale(v: float) -> void:
	_time_scale = clampf(v, 1.0, 10.0)


func set_weather_factors(cloud: float, rain: float, flash: float, season: int = -1) -> void:
	var flash_novo := clampf(flash, 0.0, 0.3)
	if absf(flash_novo - _weather_flash) > 0.01:
		_visual_forcar = true
	_weather_cloud = clampf(cloud, 0.0, 1.0)
	_weather_rain = clampf(rain, 0.0, 1.0)
	_weather_flash = flash_novo
	if season >= 0 and clampi(season, 0, 3) != _season:
		_season = clampi(season, 0, 3)
		_visual_forcar = true


func get_time_scale() -> float:
	return _time_scale


func set_fire_level(level: int) -> void:
	# Nível da fogueira forte (crafting, até 3): soma-se à base da
	# luz da fogueira, de dia e de noite.
	_fire_level = clampi(level, 0, 3)


func _fire_base_energy() -> float:
	return lerpf(0.9, 2.4, _night_factor) + 0.6 * float(_fire_level)


func _fire_base_range() -> float:
	return lerpf(5.5, 9.5, _night_factor) + 1.0 * float(_fire_level)


func get_fire_range() -> float:
	# Alcance da luz da fogueira (calor da noite, warmth.gd):
	# 9,5 à noite no Nv 0, até 12,5 no Nv 3.
	return _fire_base_range()


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: a pílula do relógio vive na barra
	# superior do novo HUD (deslocada pelo hud_novo.gd).
	pass


func setup(sun: DirectionalLight3D, world_env: WorldEnvironment, fire_light: OmniLight3D, canvas: CanvasLayer, island_center: Vector3, follow: Node3D = null) -> void:
	_sun = sun
	_fire_light = fire_light
	_island_center = island_center
	_follow = follow
	_env = world_env.environment
	# Skybox diorama: substitui o ProceduralSky da cena.
	# Radiância incremental a 64: o ambiente do jogo é por
	# cor, o cubemap é só para reflexos e não deve atualizar
	# a cada quadro no telemóvel.
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SkyboxShader
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	_env.sky = sky
	_env.background_mode = Environment.BG_SKY
	# Nuvens: escurecer à noite. Cada nuvem tem o seu material.
	var parent_node: Node = get_parent()
	if parent_node != null:
		for child in parent_node.get_children():
			if child.name.begins_with("Nuvem"):
				for part in child.get_children():
					if part is MeshInstance3D:
						var m: StandardMaterial3D = (part as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
						if m != null and not _cloud_mats.has(m):
							_cloud_mats.append(m)
	# Relógio — uma pílula pequena no canto superior direito,
	# com um ícone de sol/lua desenhado (sem emoji) e a hora.
	# Por baixo dele fica o botão redondo da Mochila.
	_clock_panel = PanelContainer.new()
	_clock_panel.name = "Relogio"
	_clock_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_clock_panel.offset_left = -158.0
	_clock_panel.offset_top = 12.0
	_clock_panel.offset_right = -24.0
	_clock_panel.offset_bottom = 56.0
	var pill := IlhaGohud.hud_panel_style(20, 0.88)
	_clock_panel.add_theme_stylebox_override("panel", pill)
	canvas.add_child(_clock_panel)
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 6)
	clock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_clock_panel.add_child(clock_row)
	# Ícone de sol desenhado: disco + 4 raios; à noite os raios
	# escondem-se e fica só o disco pálido (lua).
	var icon_wrap := Control.new()
	icon_wrap.custom_minimum_size = Vector2(20, 20)
	icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_row.add_child(icon_wrap)
	# Textura do relógio (sol dia / entardecer / lua), por cima
	# do desenho: vence-o quando existe (ver apply_time).
	_clock_tex = TextureRect.new()
	_clock_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clock_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_clock_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_tex.visible = false
	icon_wrap.add_child(_clock_tex)
	_clock_icon = ColorRect.new()
	_clock_icon.position = Vector2(5, 5)
	_clock_icon.size = Vector2(10, 10)
	_clock_icon.color = Color(1.0, 0.85, 0.35)
	_clock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_wrap.add_child(_clock_icon)
	for rpos in [Vector2(9, 0), Vector2(9, 16), Vector2(0, 9), Vector2(16, 9)]:
		var ray := ColorRect.new()
		ray.position = rpos
		ray.size = Vector2(2, 4) if rpos.y in [0.0, 16.0] else Vector2(4, 2)
		ray.color = Color(1.0, 0.85, 0.35)
		ray.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_wrap.add_child(ray)
		_clock_rays.append(ray)
	_label = Label.new()
	_label.text = "08:00"
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1, 1, 1))
	clock_row.add_child(_label)
	apply_time(_hour)


func get_hour() -> float:
	return _hour


func get_ambient_color() -> Color:
	# Cor do ambiente atual (para a auditoria: à meia-noite tem
	# de ser azul/roxa, não um escurecer plano).
	if _env != null:
		return _env.ambient_light_color
	return Color(0, 0, 0)


func get_fire_energy() -> float:
	# Energia atual da luz da fogueira (para a auditoria do tremeluzir).
	if _fire_light != null:
		return _fire_light.light_energy
	return 0.0


func get_night_factor() -> float:
	return _night_factor


func get_fator_pacote_noite() -> float:
	# 0 de dia, 1 na noite funda: alimenta o pacote
	# noite+HUD (ambiente/luar/terreno/rim do destaque).
	return _fator_pacote_noite


func get_phase_name() -> String:
	var h: float = fmod(_hour, 24.0)
	if h >= 5.0 and h < 7.0:
		return "Amanhecer"
	if h >= 7.0 and h < 11.0:
		return "Manhã"
	if h >= 11.0 and h < 15.0:
		return "Meio-dia"
	if h >= 15.0 and h < 17.0:
		return "Tarde"
	if h >= 17.0 and h < 19.0:
		return "Pôr do sol"
	if h >= 19.0 and h < 21.0:
		return "Entardecer"
	return "Noite"


func set_time_of_day(hour: float) -> void:
	apply_time(hour)


func apply_time(hour: float) -> void:
	_hour = fmod(hour, 24.0)
	if _hour < 0.0:
		_hour += 24.0
	var h: float = _hour
	# Horário estendido para fechar o ciclo (24..30 = 00..06).
	var he: float = h + 24.0 if h < 6.0 else h
	# Encontrar os dois keyframes vizinhos.
	var k0: Array = KEYS[0]
	var k1: Array = KEYS[KEYS.size() - 1]
	for i in KEYS.size() - 1:
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if he >= float(a[0]) and he <= float(b[0]):
			k0 = a
			k1 = b
			break
	var span: float = float(k1[0]) - float(k0[0])
	var f: float = 0.0 if span <= 0.0 else clampf((he - float(k0[0])) / span, 0.0, 1.0)
	# Interpolação suave dentro do troço.
	f = f * f * (3.0 - 2.0 * f)
	var sun_energy: float = lerpf(float(k0[1]), float(k1[1]), f)
	var sun_color: Color = (k0[2] as Color).lerp(k1[2] as Color, f)
	var sky_top: Color = (k0[3] as Color).lerp(k1[3] as Color, f)
	var sky_horizon: Color = (k0[4] as Color).lerp(k1[4] as Color, f)
	var ground_horizon: Color = (k0[5] as Color).lerp(k1[5] as Color, f)
	var ambient: float = lerpf(float(k0[6]), float(k1[6]), f)
	var fog_color: Color = (k0[7] as Color).lerp(k1[7] as Color, f)
	var fog_energy: float = lerpf(float(k0[8]), float(k1[8]), f)
	var ambient_color: Color = (k0[9] as Color).lerp(k1[9] as Color, f)
	# Sol / lua: "luz do dia" = sin((h-6)/12 * PI): + de dia, - à noite.
	var daylight: float = sin((h - 6.0) / 12.0 * PI)
	var elev_deg: float = absf(daylight) * 65.0
	var az_deg: float = 0.0
	if daylight >= 0.0:
		# Dia: o sol nasce a leste e põe-se a oeste.
		az_deg = lerpf(-70.0, 70.0, clampf((h - 6.0) / 12.0, 0.0, 1.0))
		_sun.rotation = Vector3(deg_to_rad(-elev_deg), deg_to_rad(az_deg), 0.0)
	else:
		# Noite: a mesma luz faz de luar, do lado oposto.
		var mh: float = h + 24.0 if h < 18.0 else h
		az_deg = lerpf(-70.0, 70.0, clampf((mh - 18.0) / 12.0, 0.0, 1.0))
		_sun.rotation = Vector3(deg_to_rad(-elev_deg), deg_to_rad(az_deg + 180.0), 0.0)
	# Fator noite: 0 com o sol alto, 1 com o sol bem abaixo do horizonte.
	_night_factor = clampf((0.12 - daylight) / 0.30, 0.0, 1.0)
	_night_factor = _night_factor * _night_factor * (3.0 - 2.0 * _night_factor)
	_fator_pacote_noite = _night_factor * _night_factor
	# Pacote noite+HUD: mistura os keyframes para os valores
	# da prévia aprovada; o clima aplica-se depois, por cima.
	if _fator_pacote_noite > 0.001:
		var pacote := _fator_pacote_noite
		sun_energy = lerpf(sun_energy, NOITE_LUAR_ENERGIA, pacote)
		sun_color = sun_color.lerp(NOITE_LUAR_COR, pacote)
		ambient = lerpf(ambient, NOITE_AMBIENTE_ENERGIA, pacote)
		ambient_color = ambient_color.lerp(NOITE_AMBIENTE_COR, pacote)
		fog_color = fog_color.lerp(NOITE_NEVOA_COR, pacote)
		fog_energy = lerpf(fog_energy, NOITE_NEVOA_ENERGIA, pacote)
	# Chuva sazonal: sol velado pelas nuvens; o clarão do raio
	# soma um brilho breve e suave, sem estrobo.
	_sun.light_energy = sun_energy * (1.0 - _weather_cloud * 0.68) + _weather_flash * 1.6
	_sun.light_color = sun_color.lerp(Color(0.62, 0.70, 0.84), _weather_cloud * 0.72)
	_sun.shadow_opacity = lerpf(0.85, NOITE_SOMBRA_OPACIDADE,
		_fator_pacote_noite)
	_sun.shadow_blur = lerpf(1.5, NOITE_SOMBRA_BLUR,
		_fator_pacote_noite)
	# Terreno: dessaturação 14% só à noite + bordas dos
	# degraus (shader terreno_hibrido, fator_noite).
	if absf(_fator_pacote_noite - _fator_terreno_enviado) > 0.002:
		_fator_terreno_enviado = _fator_pacote_noite
		var mat_terreno := TerrenoHibrido.material()
		mat_terreno.set_shader_parameter(
			"fator_noite", _fator_pacote_noite)
		mat_terreno.set_shader_parameter(
			"dessaturacao_noite", 0.14)
		mat_terreno.set_shader_parameter(
			"realce_bordas_noite", 1.0)
	# Céu, ambiente e névoa.
	var cinzento := Color(0.42, 0.50, 0.62).lerp(Color(0.10, 0.13, 0.24), _night_factor)
	sky_top = sky_top.lerp(cinzento, _weather_cloud * 0.78)
	sky_horizon = sky_horizon.lerp(cinzento.lightened(0.18), _weather_cloud * 0.72)
	ground_horizon = ground_horizon.lerp(cinzento, _weather_cloud * 0.65)
	ambient_color = ambient_color.lerp(Color(0.55, 0.62, 0.74), _weather_cloud * 0.55)
	fog_color = fog_color.lerp(Color(0.58, 0.66, 0.76), _weather_cloud * 0.65)
	if _sky_mat != null:
		# Uniformes do Skybox diorama, dos mesmos fatores
		# que já alimentavam o ProceduralSky + clima.
		var dia: float = clampf(daylight, 0.0, 1.0)
		var t_sol: float = clampf((h - 6.0) / 12.0, 0.0, 1.0)
		var h_lua: float = h + 24.0 if h < 12.0 else h
		var t_lua: float = clampf((h_lua - 18.0) / 12.0, 0.0, 1.0)
		_sky_mat.set_shader_parameter("cor_topo", sky_top)
		_sky_mat.set_shader_parameter("cor_meio", sky_top.lerp(sky_horizon, 0.55))
		_sky_mat.set_shader_parameter("cor_horizonte", sky_horizon)
		_sky_mat.set_shader_parameter("cor_chao", ground_horizon.darkened(0.45))
		_sky_mat.set_shader_parameter("cor_sol", Color(1.0, 0.85, 0.55).lerp(Color(1.0, 0.52, 0.24), clampf(1.0 - dia * 2.2, 0.0, 1.0)))
		_sky_mat.set_shader_parameter("tinta_estacao", TINTAS_ESTACAO[_season])
		_sky_mat.set_shader_parameter("fator_noite", _night_factor)
		_sky_mat.set_shader_parameter("cobertura_nuvem", maxf(_weather_cloud, 0.35 * (1.0 - _night_factor * 0.65)))
		_sky_mat.set_shader_parameter("chuva", _weather_rain)
		_sky_mat.set_shader_parameter("clarao", _weather_flash)
		_sky_mat.set_shader_parameter("pos_sol", Vector2(lerpf(0.20, 0.80, t_sol), 0.32 - sin(t_sol * PI) * 0.20))
		_sky_mat.set_shader_parameter("sol_visivel", clampf(dia * 3.0, 0.0, 1.0))
		_sky_mat.set_shader_parameter("pos_lua", Vector2(lerpf(0.18, 0.82, t_lua), 0.28 - sin(t_lua * PI) * 0.20))
		_sky_mat.set_shader_parameter("lua_visivel", _night_factor)
		var vp := get_viewport()
		if vp != null and vp.get_visible_rect().size.y > 0.0:
			_sky_mat.set_shader_parameter("aspeto", vp.get_visible_rect().size.x / vp.get_visible_rect().size.y)
	if _env != null:
		# Fonte do ambiente = Color (não o céu): antes, com fonte Sky,
		# o ambiente vinha do horizonte azul-roxo do entardecer e
		# lavava a areia para roxo. Com Color, o ambiente segue o
		# keyframe quente do pôr do sol/entardecer.
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = ambient_color
		_env.ambient_light_energy = ambient * (1.0 - _weather_cloud * 0.38) + _weather_flash * 0.8
		_env.fog_light_color = fog_color
		_env.fog_light_energy = fog_energy + _weather_cloud * 0.30
		_env.glow_intensity = lerpf(0.65, NOITE_GLOW,
			_fator_pacote_noite)
	# Nuvens em bloco escurecem à noite (não ficam brancas a brilhar no escuro).
	for m in _cloud_mats:
		var cor_nuvem := Color(1, 1, 1, 0.92).lerp(Color(0.15, 0.18, 0.30, 0.35), _night_factor)
		cor_nuvem = cor_nuvem.lerp(Color(0.30, 0.36, 0.48, 0.96), _weather_cloud * 0.88)
		m.albedo_color = cor_nuvem
	# Fogueira: luz principal à noite, discreta de dia (o tremeluzir
	# soma-se a esta base no _process).
	if _fire_light != null:
		_fire_light.light_energy = _fire_base_energy()
		_fire_light.omni_range = _fire_base_range()
	# Rótulo de hora (a pílula do relógio) + cor do ícone:
	# sol amarelo de dia, lua pálida à noite, laranja ao pôr-do-sol.
	if _label != null:
		var hh: int = int(h)
		var mm: int = int((h - float(hh)) * 60.0)
		if hh * 60 + mm != _minuto_rotulo:
			_minuto_rotulo = hh * 60 + mm
			_label.text = "%02d:%02d" % [hh, mm]
	if _clock_icon != null:
		# Textura do relógio pela fase: lua à noite, sol
		# laranja ao pôr-do-sol/amanhecer, sol amarelo de dia.
		# Sem textura, fica o disco + raios desenhados (fallback).
		var tex_nome := "sol"
		# CORREÇÃO (auditoria do passe de ícones): a fase vence
		# o fator noite — antes o teste night_factor > 0,7 corria
		# primeiro e a lua vencia a partir das ~18:15; e faltava
		# "Entardecer" (19:00–21:00) na lista, por isso essa fase
		# nunca chegava ao sol_entardecer. Agora o entardecer
		# mostra o sol laranja das ~17:00 às ~21:00.
		if get_phase_name() in ["Pôr do sol", "Entardecer", "Amanhecer"]:
			tex_nome = "sol_entardecer"
		elif _night_factor > 0.7:
			tex_nome = "lua"
		var tex := ThemedButtons._textura_para(tex_nome)
		if tex != null and _clock_tex != null:
			_clock_tex.texture = tex
			_clock_tex.visible = true
			_clock_icon.visible = false
			for ray in _clock_rays:
				(ray as ColorRect).visible = false
		else:
			if _clock_tex != null:
				_clock_tex.visible = false
			_clock_icon.visible = true
			var icol := Color(1.0, 0.85, 0.35)
			if get_phase_name() in ["Pôr do sol", "Entardecer", "Amanhecer"]:
				icol = Color(1.0, 0.60, 0.25)
			elif _night_factor > 0.7:
				icol = Color(0.85, 0.90, 1.0)
			_clock_icon.color = icol
			for ray in _clock_rays:
				(ray as ColorRect).color = icol
				(ray as ColorRect).visible = _night_factor <= 0.7


func _seconds_per_game_hour(h: float) -> float:
	# Dia (06:00–18:00): 600 s / 12 h = 50 s por hora de jogo.
	# Noite (18:00–06:00): 300 s / 12 h = 25 s por hora de jogo.
	return DAY_SECONDS / 12.0 if h >= 6.0 and h < 18.0 else NIGHT_SECONDS / 12.0


func _advance_hours(hour: float, real_seconds: float) -> float:
	# Avança o relógio integrando por troços: se o passo atravessa
	# as 06:00 ou as 18:00, a parte antes da fronteira usa a taxa
	# antiga e o resto usa a nova — o total fecha exatamente nos
	# 600 s de dia + 300 s de noite, mesmo com o avanço rápido do
	# dormir (time_scale 10).
	var h: float = fmod(hour, 24.0)
	if h < 0.0:
		h += 24.0
	var rest: float = real_seconds
	while rest > 0.0:
		var rate: float = _seconds_per_game_hour(h)
		var boundary: float = 18.0 if h >= 6.0 and h < 18.0 else (30.0 if h >= 18.0 else 6.0)
		var hours_left: float = boundary - h
		var seconds_left: float = hours_left * rate
		if rest < seconds_left:
			h += rest / rate
			rest = 0.0
		else:
			h = fmod(boundary, 24.0)
			rest -= seconds_left
	return fmod(h, 24.0)


func _process(delta: float) -> void:
	_time += delta
	# Deriva das nuvens/estrelas do Skybox: uniform tempo a
	# ritmo baixo (4x/s), sem TIME no shader.
	_sky_tempo += delta
	if _sky_mat != null and _sky_tempo - _sky_tempo_enviado >= 0.25:
		_sky_tempo_enviado = _sky_tempo
		_sky_mat.set_shader_parameter("tempo", _sky_tempo)
	_hour = _advance_hours(_hour, delta * _time_scale)
	_visual_t += delta
	var intervalo_visual := 1.0 / 30.0 if _time_scale > 1.0 else 1.0 / 15.0
	if _visual_forcar or _visual_t >= intervalo_visual:
		_visual_t = 0.0
		_visual_forcar = false
		apply_time(_hour)
	# Fogueira: luz principal à noite, discreta de dia, com
	# tremeluzir SUAVE (grupo 3): três senos sobrepostos
	# (amplitude total ~0,26 sobre a base de 2,4 à noite, ~11%)
	# — vê-se a chama a respirar sem piscar.
	if _fire_light != null:
		var base: float = _fire_base_energy()
		_fire_light.light_energy = base + sin(_time * 11.0) * 0.12 + sin(_time * 23.0) * 0.08 + sin(_time * 5.3) * 0.06
		_fire_light.omni_range = _fire_base_range()
