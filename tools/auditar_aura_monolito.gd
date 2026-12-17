extends SceneTree
## Auditoria da aura azul do monolito em produção
## (aprovada pelo Marcelo em 2026-12-17): presença na
## cena real sobre o obelisco, estrutura/orçamento,
## envelope dia/entardecer/noite/amanhecer, chuva do
## clima a velar sem apagar, aquecimento atrás do
## loading e coluna azul medida nos píxeis.
## Headless: godot --headless --path . --script \
##   res://tools/auditar_aura_monolito.gd
## Capturas: xvfb-run godot --path . \
##   --resolution 1280x720 --script \
##   res://tools/auditar_aura_monolito.gd -- --capturas
## VM/Xvfb (llvmpipe) — não é FPS nem validação do S24.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const SAIDA := "/home/hatch/workspace/godot/" \
	+ "monolito-aura-producao-capturas/"
const CAMERA_OFFSET := Vector3(10.0, 14.14, 10.0)

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _dia_noite: Node
var _clima: Node
var _aura: Node3D
var _capturar := false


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
	# Headless não desenha: frame_post_draw nunca chega e
	# píxeis/draw calls só se medem com --capturas (Xvfb).
	if not _capturar:
		await _frames(2)
		return Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(SAIDA)
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)
	return img


func _camera_para(alvo: Vector3, tamanho: float) -> void:
	_camera.position = alvo + CAMERA_OFFSET
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = tamanho
	_camera.far = 220.0


func _hora(h: float, nuvem := 0.0, chuva := 0.0) -> void:
	_dia_noite.set_weather_factors(nuvem, chuva, 0.0, 0)
	_dia_noite.apply_time(h)


## Deixa a intensidade da aura assentar no alvo da hora.
func _assentar() -> void:
	for i in 40:
		_aura._process(0.25)
	await _frames(4)


func _azul_na_regiao(img: Image) -> int:
	# Píxeis fortemente azuis na coluna acima do monolito
	# (vista perto: monolito centrado, feixe para o topo).
	var n := 0
	for y in range(10, 330, 2):
		for x in range(520, 760, 2):
			var c := img.get_pixel(x, y)
			if c.b > c.r + 0.10 and c.b > c.g + 0.04 \
					and c.b > 0.35:
				n += 1
	return n


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _triangulos(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indices.size() > 0:
			total += indices.size() / 3
		else:
			var vertices: PackedVector3Array = \
				arrays[Mesh.ARRAY_VERTEX]
			total += vertices.size() / 3
	return total


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(25)
	_camera = _main.get_node("Camera3D")
	_dia_noite = _main.get_node("CicloDiaNoite")
	_clima = _main.get_node("Clima")
	_aura = _main.get_node_or_null("AuraMonolito")
	_ok(_aura != null, "aura presente na producao")
	if _aura == null:
		print("AURA-MONOLITO checks=", _checks,
			" ERROS=", _erros)
		quit(1)
		return
	_ok(_aura.position.distance_to(Terreno.OBELISCO_POS) < 0.01,
		"aura sobre o obelisco %s" % str(_aura.position))
	_ok(_main.get_aura_monolito() == _aura,
		"main expoe a aura (getter)")
	(_main.get_node("CanvasLayer") as CanvasLayer).visible = false
	_main.set_process(false)
	_dia_noite.set_process(false)
	_clima.set_process(false)
	_aura.set_process(false)
	var nino := _main.get_node("Nino") as Node3D
	nino.set_physics_process(false)
	# Nino junto ao monolito, para escala (2,59 m), de pé.
	nino.position = Vector3(18.7, 4.15, -6.2)
	nino.rotation.y = -2.35
	nino.set("_intro_lying", false)
	await _frames(12)
	nino.set_process(false)
	# Chunks sempre visíveis nas vistas largas da auditoria.
	var pilha: Array = [_main]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is GeometryInstance3D:
			(no as GeometryInstance3D).visibility_range_end = 0.0
		pilha.append_array(no.get_children())

	# Estrutura e orçamento.
	var malhas := 0
	var sistemas := 0
	var particulas := 0
	var luzes := 0
	var colisores := 0
	var sombras := 0
	var triangulos := 0
	var shader_ok := true
	var fps_ok := true
	for filho in _aura.get_children():
		if filho is MeshInstance3D:
			malhas += 1
			var mi := filho as MeshInstance3D
			if mi.cast_shadow \
					!= GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				sombras += 1
			triangulos += _triangulos(mi.mesh)
			var mat := mi.mesh.material as ShaderMaterial
			if mat == null or mat.shader == null \
					or mat.shader.resource_path \
					!= "res://shaders/aura_monolito.gdshader":
				shader_ok = false
		elif filho is GPUParticles3D:
			sistemas += 1
			var p := filho as GPUParticles3D
			particulas += p.amount
			if p.fixed_fps != 30:
				fps_ok = false
		elif filho is OmniLight3D:
			luzes += 1
			var luz := filho as OmniLight3D
			_ok(not luz.shadow_enabled,
				"luz da aura sem sombra")
			_ok(absf(luz.omni_range - 9.0) < 0.01,
				"luz azul com alcance de 9 m")
		elif filho is CollisionObject3D \
				or filho is CollisionShape3D:
			colisores += 1
	_ok(malhas == 3, "3 malhas de shader (aura, nucleo, anel)")
	_ok(shader_ok, "malhas usam shaders/aura_monolito.gdshader")
	_ok(sistemas == 2 and particulas == 62,
		"2 sistemas GPUParticles, 62 particulas no total")
	_ok(fps_ok, "particulas a fixed_fps 30")
	_ok(luzes == 1, "1 OmniLight azul")
	_ok(colisores == 0, "sem colisao nem interacao")
	_ok(sombras == 0, "malhas sem projetar sombra")
	_ok(triangulos > 0 and triangulos < 2000,
		"triangulos das malhas despreziveis (%d)" % triangulos)

	# Base sem aura, noite perto: comparação e draw calls.
	_camera_para(Terreno.OBELISCO_POS + Vector3(0, 3.1, 0), 12.5)
	_hora(22.0)
	_aura.visible = false
	var sem_aura := await _captura("noite-sem-aura.png")
	var dc_sem := _draw_calls()
	var azul_sem := _azul_na_regiao(sem_aura)
	print("BASE draw_calls=", dc_sem, " azul=", azul_sem)

	# Dia: aura apagada e escondida (custo zero).
	_hora(10.0)
	await _assentar()
	_ok(_aura.get_alvo() < 0.01 and not _aura.visible,
		"de dia a aura esta apagada e escondida")
	await _captura("dia-perto.png")

	# Entardecer: nasce suave.
	_hora(18.6)
	await _assentar()
	var alvo_entardecer: float = _aura.get_alvo()
	print("ENTARDECER alvo=", alvo_entardecer)
	_ok(alvo_entardecer > 0.05 and alvo_entardecer < 0.95,
		"no entardecer a aura nasce parcial")
	await _captura("entardecer-perto.png")

	# Noite: cheia, azul visível acima do monolito.
	_hora(22.0)
	await _assentar()
	_ok(_aura.get_alvo() > 0.95 and _aura.visible,
		"a noite a aura esta cheia")
	var noite := await _captura("noite-perto.png")
	var dc_com := _draw_calls()
	var azul_com := _azul_na_regiao(noite)
	print("NOITE draw_calls=", dc_com, " delta=",
		dc_com - dc_sem, " azul=", azul_com)
	if _capturar:
		_ok(azul_com > azul_sem + 120,
			"coluna azul visivel acima do monolito a noite")
		_ok(dc_com - dc_sem <= 6,
			"aura soma no maximo 6 draw calls (delta %d)"
			% (dc_com - dc_sem))

	# Chuva real do clima vela, não apaga.
	_clima.set("_intensidade", 1.0)
	_aura._process(0.016)
	var alvo_chuva: float = _aura.get_alvo()
	print("CHUVA alvo=", alvo_chuva)
	_ok(alvo_chuva > 0.45 and alvo_chuva < 0.65,
		"chuva forte do clima atenua a aura para ~55%")
	_clima.set("_intensidade", 0.0)
	_aura._process(0.016)
	_ok(_aura.get_alvo() > 0.95,
		"sem chuva a aura volta a cheia")

	# Transição monotona ao cair da noite.
	var alvos: Array = []
	for h in [16.0, 17.5, 18.0, 18.6, 19.5, 21.0, 0.0]:
		_hora(h)
		_aura._process(0.016)
		alvos.append(_aura.get_alvo())
	var monotona := true
	for i in range(1, alvos.size()):
		monotona = monotona and alvos[i] >= alvos[i - 1] - 0.001
	_ok(monotona and alvos[0] < 0.01 \
			and alvos[alvos.size() - 1] > 0.95,
		"transicao dia-noite monotona %s" % str(alvos))

	# Aquecimento atrás do loading: força acesa mesmo de
	# dia e repõe escondida/apagada antes do fade.
	_hora(10.0)
	await _assentar()
	_aura.preparar_aquecimento()
	var luz_aq := _aura.get_node("LuzAura") as OmniLight3D
	var motas := _aura.get_node("Motas") as GPUParticles3D
	var glifos := _aura.get_node("Glifos") as GPUParticles3D
	_ok(_aura.em_aquecimento() and _aura.visible \
			and _aura.get_intensidade() > 0.99 \
			and luz_aq.light_energy > 1.0 \
			and motas.emitting and glifos.emitting,
		"aquecimento forca aura acesa de dia")
	_aura.terminar_aquecimento()
	_ok(not _aura.em_aquecimento() and not _aura.visible \
			and _aura.get_intensidade() < 0.01 \
			and luz_aq.light_energy < 0.01 \
			and not motas.emitting and not glifos.emitting,
		"fim do aquecimento repoe aura apagada")

	# Vistas largas: do vale e das ruínas.
	_hora(22.0)
	await _assentar()
	_camera_para(Vector3(6.0, 4.6, -1.0), 20.0)
	await _captura("noite-vale.png")
	_camera_para(Vector3(-1.0, 6.4, -7.0), 27.0)
	await _captura("noite-ruinas.png")
	_camera_para(Terreno.OBELISCO_POS + Vector3(0, 3.1, 0), 12.5)
	_hora(5.6)
	await _assentar()
	_ok(_aura.get_alvo() < 0.6,
		"ao amanhecer a aura ja esta a apagar")
	await _captura("amanhecer-perto.png")

	print("AURA-MONOLITO checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
