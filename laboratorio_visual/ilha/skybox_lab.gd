extends Node3D
## SkyBox — laboratório (2026-12-13).
##
## O Marcelo está a pensar aplicar um SkyBox. A produção já tem um
## céu: ProceduralSkyMaterial animado pelos keyframes de
## scripts/day_night.gd (cores topo/horizonte/chão por hora), mais
## nuvens em blocos, 90 estrelas MultiMesh e lua em esfera.
## Este laboratório compara, na cena real instanciada e sem tocar
## na produção, três formas de desenhar esse céu:
##
##   A "procedural" — o ProceduralSkyMaterial atual, refinado
##      (curva mais suave, disco do sol menor e mais definido);
##   B "fisico" — PhysicalSkyMaterial (dispersão Rayleigh/Mie):
##      pôr-do-sol bonito de borla, mas cores pouco dirigíveis
##      e noite quase preta;
##   D "diorama" — shader de céu personalizado
##      (laboratorio_visual/shaders/ceu_diorama.gdshader):
##      gradiente dos keyframes + halo do sol + nuvens em banda
##      + mar de nuvens sob a maquete + estrelas no shader.
##
## (A quarta via, PanoramaSkyMaterial com imagem equirretangular,
## ficou só na comparação escrita da nota: uma imagem fixa congela
## a hora do dia e o ciclo é de 15 min — só faria sentido com 4
## panoramas em crossfade dentro de um shader, ou seja, a via D
## com texturas.)
##
## Em todas as opções o ciclo continua a mandar: chama-se
## set_time_of_day(hora) primeiro (sol, ambiente, névoa, nuvens,
## estrelas e lua da produção) e só depois se troca o material
## do céu, lendo as cores que o ciclo escreveu no material
## procedural original. Assim a comparação é só do céu.

const SHADER_CEU := preload(
		"res://laboratorio_visual/shaders/ceu_diorama.gdshader")

var _ilha: Node = null
var _dn: Node = null
var _env: Environment = null
var _mat_original: ProceduralSkyMaterial = null
var _mat_diorama: ShaderMaterial = null


func _ready() -> void:
	_ilha = get_node("Ilha")
	_dn = _ilha.get_node("CicloDiaNoite")
	_env = (_ilha.get_node("WorldEnvironment")
			as WorldEnvironment).environment
	_mat_original = _env.sky.sky_material as ProceduralSkyMaterial
	_mat_diorama = ShaderMaterial.new()
	_mat_diorama.shader = SHADER_CEU


func aplicar(opcao: String, hora: float) -> void:
	# O ciclo manda primeiro: sol/ambiente/névoa/cores do céu.
	_dn.set_time_of_day(hora)
	var topo: Color = _mat_original.sky_top_color
	var horizonte: Color = _mat_original.sky_horizon_color
	var chao: Color = _mat_original.ground_bottom_color
	match opcao:
		"procedural":
			# Refinado: gradiente mais suave (sky_curve maior),
			# disco do sol mais pequeno e definido, chão a
			# acompanhar o horizonte sem escurecer de repente.
			_mat_original.sky_curve = 0.16
			_mat_original.sky_energy_multiplier = 1.05
			_mat_original.sun_angle_max = 14.0
			_mat_original.sun_curve = 0.06
			_mat_original.ground_curve = 0.08
			_mat_original.ground_energy_multiplier = 0.9
			_env.sky.sky_material = _mat_original
		"fisico":
			var fisico := PhysicalSkyMaterial.new()
			fisico.rayleigh_coefficient = 1.6
			fisico.mie_coefficient = 0.004
			fisico.mie_eccentricity = 0.85
			fisico.turbidity = 8.0
			fisico.ground_color = chao
			fisico.energy_multiplier = 1.0
			_env.sky.sky_material = fisico
		"diorama":
			_mat_diorama.set_shader_parameter("cor_topo", topo)
			_mat_diorama.set_shader_parameter(
					"cor_horizonte", horizonte)
			# Chão do diorama: horizonte escurecido (vazio macio
			# em volta da maquete), não o quase-preto da produção.
			_mat_diorama.set_shader_parameter("cor_chao",
					horizonte.lerp(chao, 0.55))
			var nf: float = _dn.get_night_factor()
			_mat_diorama.set_shader_parameter("fator_noite", nf)
			_mat_diorama.set_shader_parameter("cor_nuvem",
					Color(1, 1, 1).lerp(
							Color(0.16, 0.19, 0.32), nf))
			# Sol a atravessar o topo do quadro (06h esquerda,
			# 18h direita, mais alto ao meio-dia); à noite o
			# mesmo brilho faz de lua, pálido e fraco.
			var h: float = fmod(hora, 24.0)
			var dia: float = clampf((h - 6.0) / 12.0, 0.0, 1.0)
			var elev: float = sin(dia * PI)
			_mat_diorama.set_shader_parameter("pos_sol",
					Vector2(lerpf(0.12, 0.88, dia),
							lerpf(0.30, 0.10, elev)))
			var sol: Node = _ilha.get_node("Sol")
			_mat_diorama.set_shader_parameter("cor_sol",
					sol.light_color)
			_mat_diorama.set_shader_parameter("forca_sol",
					clampf(sol.light_energy, 0.0, 1.35) * 0.8)
			_env.sky.sky_material = _mat_diorama


func repor_original() -> void:
	_env.sky.sky_material = _mat_original
