extends SceneTree
## Auditoria do Skybox diorama em produção (2026-12-16).
## Carrega a cena real: céu tem de ser o shader próprio,
## sem estrelas/lua em malha, com as nuvens em bloco
## mantidas, e dia/entardecer/noite/tempestade têm de
## diferir no céu. Capturas com -- --capturas.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_skybox.gd -- --capturas

const PASTA := "/workspace/godot/ilha-de-aurora-skybox-producao"

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _dia_noite: Node
var _capturas := false


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> Image:
	await _frames(6)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if _capturas:
		var dir := OS.get_environment("HOME") + PASTA
		DirAccess.make_dir_recursive_absolute(dir)
		_ok(img.save_png(dir + "/" + nome) == OK, "captura " + nome)
		print("CAPTURA ", dir, "/", nome)
	return img


func _ceu_difere(a: Image, b: Image) -> float:
	var soma := 0.0
	var n := 0
	for y in range(8, 150, 6):
		for x in range(8, 1272, 24):
			if x > 420 and x < 860 and y < 90:
				continue
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			soma += absf(ca.r - cb.r) + absf(ca.g - cb.g) \
					+ absf(ca.b - cb.b)
			n += 1
	return soma / maxf(1.0, float(n))


func _estado(hora: float, nuvem: float, chuva: float,
		clarao: float, estacao: int) -> void:
	_dia_noite.set_weather_factors(nuvem, chuva, clarao, estacao)
	_dia_noite.apply_time(hora)


func _run() -> void:
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(20)
	_camera = _main.get_node("Camera3D")
	_dia_noite = _main.get_node("CicloDiaNoite")
	(_main.get_node("CanvasLayer") as CanvasLayer).visible = false
	_main.set_process(false)
	_dia_noite.set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	var nino := _main.get_node("Nino") as Node3D
	nino.set_physics_process(false)
	nino.set_process(false)
	# Panorama: visibility_range dos chunks desligado só
	# nesta instância para a ilha caber na captura.
	var pilha: Array = [_main]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is GeometryInstance3D:
			(no as GeometryInstance3D).visibility_range_end = 0.0
		pilha.append_array(no.get_children())

	var env: Environment = (_main.get_node("WorldEnvironment")
			as WorldEnvironment).environment
	_ok(env.background_mode == Environment.BG_SKY,
			"fundo e o ceu")
	_ok(env.sky != null and env.sky.sky_material is ShaderMaterial,
			"ceu e ShaderMaterial do Skybox")
	var mat := env.sky.sky_material as ShaderMaterial
	_ok(mat.shader != null and mat.shader.resource_path
			== "res://shaders/skybox_diorama.gdshader",
			"shader skybox_diorama em producao")
	_ok(env.sky.process_mode == Sky.PROCESS_MODE_INCREMENTAL
			and env.sky.radiance_size == Sky.RADIANCE_SIZE_64,
			"radiancia incremental 64")
	_ok(_dia_noite.get_node_or_null("Estrelas") == null
			and _dia_noite.get_node_or_null("Lua") == null,
			"sem estrelas/lua em malha")
	var nuvens := 0
	for filho in _main.get_children():
		if "Nuvem" in filho.name:
			nuvens += 1
	_ok(nuvens > 0, "nuvens em bloco mantidas (%d)" % nuvens)

	_camera.position = Vector3(0, 2.0, 0) \
			+ Vector3(1, 1, 1).normalized() * 26.0
	_camera.look_at(Vector3(0, 2.0, 0), Vector3.UP)
	_camera.size = 30.0
	_camera.far = 220.0
	# escala_proj segue o tamanho da câmara da captura;
	# no jogo é fixo (12,5 -> 0,1536, o default).
	mat.set_shader_parameter("escala_proj", 1.92 / 30.0)

	_estado(10.0, 0.0, 0.0, 0.0, 0)
	var dia := await _captura("dia.png")
	_estado(18.0, 0.0, 0.0, 0.0, 0)
	var entardecer := await _captura("entardecer.png")
	_estado(0.0, 0.0, 0.0, 0.0, 0)
	var noite := await _captura("noite.png")
	_estado(14.0, 1.0, 1.0, 0.16, 1)
	var tempestade := await _captura("tempestade.png")
	print("DIF dia-entardecer=", _ceu_difere(dia, entardecer),
			" dia-noite=", _ceu_difere(dia, noite),
			" dia-tempestade=", _ceu_difere(dia, tempestade))
	_ok(_ceu_difere(dia, entardecer) > 0.05,
			"entardecer difere do dia")
	_ok(_ceu_difere(dia, noite) > 0.05, "noite difere do dia")
	_ok(_ceu_difere(dia, tempestade) > 0.02,
			"tempestade difere do dia limpo")

	# Transições e fatores.
	var noites: Array = []
	for hora in [12.0, 16.0, 18.0, 19.5, 21.0, 0.0]:
		_estado(hora, 0.0, 0.0, 0.0, 0)
		noites.append(_dia_noite.get_night_factor())
	var monotona := true
	for i in range(1, 6):
		monotona = monotona and noites[i] >= noites[i - 1] - 0.001
	_ok(noites[0] == 0.0 and noites[5] > 0.95 and monotona,
			"transicao dia-noite monotona")
	_estado(12.0, 1.0, 1.0, 0.0, 1)
	var fechado := await _captura("transicao-tempestade.png")
	_estado(12.0, 1.0, 1.0, 0.26, 1)
	var raio := await _captura("transicao-raio.png")
	_ok(_ceu_difere(fechado, raio) > 0.01,
			"clarao do raio ilumina o ceu")
	_estado(10.0, 0.0, 0.0, 0.0, 0)
	var primavera := await _captura("transicao-primavera.png")
	_estado(10.0, 0.0, 0.0, 0.0, 3)
	var inverno := await _captura("transicao-inverno.png")
	_ok(_ceu_difere(primavera, inverno) > 0.005,
			"tinta de estacao muda o ceu")
	_ok(float(mat.get_shader_parameter("fator_noite")) >= 0.0
			and mat.get_shader_parameter("tinta_estacao") != null,
			"uniformes do clima chegam ao shader")

	# Vista do jogo (tamanho 12,5) no vale, de dia.
	mat.set_shader_parameter("escala_proj", 0.1536)
	_camera.position = Vector3(2, 3.0, 6) \
			+ Vector3(1, 1, 1).normalized() * 26.0
	_camera.look_at(Vector3(2, 3.0, 6), Vector3.UP)
	_camera.size = 12.5
	_estado(10.0, 0.0, 0.0, 0.0, 0)
	await _captura("vale-jogo-dia.png")
	_estado(0.0, 0.0, 0.0, 0.0, 0)
	await _captura("vale-jogo-noite.png")

	print("SKYBOX-PRODUCAO checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
