extends SceneTree
## Auditoria da cachoeira sul em produção (aprovada
## pelo Marcelo em 2026-12-17 a partir da prévia
## corrigida): presença na cena real na saída sul do
## rio, mesma textura/escala/tinta do canal, larguras,
## geometria à frente da face sul da maquete,
## orçamento, medianas de cor contra o rio, noite,
## chuva, som e interruptor, aquecimento atrás do
## loading e ausência de colisão/interação/save.
## Headless: godot --headless --path . --script \
##   res://tools/auditar_cachoeira_sul.gd
## Capturas: xvfb-run godot --path . \
##   --resolution 1280x720 --script \
##   res://tools/auditar_cachoeira_sul.gd -- --capturas
## VM/Xvfb (llvmpipe) — não é FPS nem validação do S24.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Hibrido := preload("res://scripts/terreno_hibrido.gd")
const SAIDA := "/home/hatch/workspace/godot/" \
	+ "cachoeira-sul-producao-capturas/"
const CAMERA_OFFSET := Vector3(10.0, 14.14, 10.0)
const ESTACOES_CHAVE := ["primavera", "verao", "outono",
	"inverno"]

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _dia_noite: Node
var _clima: Node
var _nino: Node3D
var _cachoeira: Node3D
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


func _captura(nome: String, guardar := true) -> Image:
	# Headless não desenha: frame_post_draw nunca chega e
	# píxeis/draw calls só se medem com --capturas (Xvfb).
	if not _capturar:
		await _frames(2)
		return Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if guardar:
		DirAccess.make_dir_recursive_absolute(SAIDA)
		_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
		print("CAPTURA ", SAIDA, nome)
	return img


func _camera_para(alvo: Vector3, tamanho: float,
		deslocamento := CAMERA_OFFSET) -> void:
	_camera.position = alvo + deslocamento
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = tamanho
	_camera.far = 220.0


func _hora(h: float, nuvem := 0.0, chuva := 0.0) -> void:
	_dia_noite.set_weather_factors(nuvem, chuva, 0.0, 0)
	_dia_noite.apply_time(h)


func _nino_em(x: float, z: float, rumo: float) -> void:
	_nino.position = Vector3(x, Terreno.altura(x, z) + 0.02, z)
	_nino.rotation.y = rumo
	_nino.set("_intro_lying", false)


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _turquesa_na_regiao(img: Image) -> int:
	# Região central/inferior das vistas da praia e da
	# saída, onde a folha cai pela face da maquete.
	var n := 0
	for y in range(330, 690, 2):
		for x in range(300, 680, 2):
			var c := img.get_pixel(x, y)
			if c.g > c.r + 0.12 and c.b > c.r + 0.10 \
					and c.g > 0.28:
				n += 1
	return n


func _mediana_ciano(img: Image, regiao: Rect2i) -> Vector3:
	# Mesmo método da análise/prévia: amostras de 3 em 3
	# píxeis, só píxeis ciano (b>r+25, g>r+15, b>90 em
	# 0..255), mediana por canal.
	var canais: Array = [[], [], []]
	for y in range(regiao.position.y,
			regiao.position.y + regiao.size.y, 3):
		for x in range(regiao.position.x,
				regiao.position.x + regiao.size.x, 3):
			var c := img.get_pixel(x, y)
			if c.b > c.r + 25.0 / 255.0 \
					and c.g > c.r + 15.0 / 255.0 \
					and c.b > 90.0 / 255.0:
				canais[0].append(c.r * 255.0)
				canais[1].append(c.g * 255.0)
				canais[2].append(c.b * 255.0)
	if canais[0].is_empty():
		return Vector3(-1, -1, -1)
	var mediana := Vector3.ZERO
	for i in 3:
		var valores: Array = canais[i]
		valores.sort()
		mediana[i] = valores[valores.size() / 2]
	return mediana


func _diferenca(a: Image, b: Image) -> int:
	var n := 0
	for y in range(180, 700, 2):
		for x in range(330, 960, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) \
					+ absf(ca.b - cb.b) > 0.10:
				n += 1
	return n


func _triangulos(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices is PackedInt32Array and indices.size() > 0:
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
	_nino = _main.get_node("Nino")
	_cachoeira = _main.get_node_or_null("CachoeiraSul")
	_ok(_cachoeira != null, "cachoeira presente na producao")
	if _cachoeira == null:
		print("CACHOEIRA-SUL checks=", _checks,
			" ERROS=", _erros)
		quit(1)
		return
	_ok(_main.get_cachoeira_sul() == _cachoeira,
		"main expoe a cachoeira (getter)")
	(_main.get_node("CanvasLayer") as CanvasLayer).visible = false
	_main.set_process(false)
	_dia_noite.set_process(false)
	_clima.set_process(false)
	_cachoeira.set_process(false)
	_nino.set_physics_process(false)
	_nino_em(-3.75, 19.15, 0.75)
	await _frames(12)
	_nino.set_process(false)

	# Vistas largas sem depender do fade dos chunks.
	var pilha: Array = [_main]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is GeometryInstance3D:
			(no as GeometryInstance3D).visibility_range_end = 0.0
		pilha.append_array(no.get_children())

	# Continuidade medida contra as funções reais do rio.
	var centro := Terreno.centro_canal(24.0)
	var nivel := Terreno.nivel_agua(24.0)
	var largura := 2.0 * (1.50 + 0.2 * sin(24.0 * 0.5))
	print("BOCA centro=", centro, " nivel=", nivel,
		" largura=", largura)
	_ok(absf(centro + 0.34098236) < 0.001,
		"centro da boca em x=-0,341")
	_ok(absf(nivel - 0.74) < 0.001,
		"nivel da boca em y=0,74")
	_ok(absf(largura - 2.78537083) < 0.001,
		"largura da boca 2,785 m")

	# Estrutura e orçamento.
	var m: Dictionary = _cachoeira.get_metricas()
	print("METRICAS ", m)
	_ok(int(m["triangulos_folha"]) == 1680,
		"folha com 1680 triangulos")
	_ok(int(m["triangulos_folha"]) \
			+ int(m["particulas"]) * 2 <= 2000,
		"folha e particulas dentro do orcamento de 2000")
	_ok(int(m["malhas"]) == 1 \
			and int(m["sistemas_particulas"]) == 2 \
			and int(m["particulas"]) == 100,
		"1 folha e 2 sistemas com 100 particulas")
	_ok(int(m["luzes"]) == 0 and int(m["colisores"]) == 0,
		"sem luz extra, colisao ou interacao")
	_ok(float(m["altura_folha"]) > 4.4 \
			and float(m["altura_folha"]) < 4.55,
		"folha desce 4,46 m e dissolve junto a nevoa")
	_ok(bool(m["som_posicional"]) \
			and absf(float(m["som_max_distance"]) - 12.5) < 0.01 \
			and absf(float(m["som_unit_size"]) - 3.2) < 0.01,
		"som posicional limitado a 12,5 m")
	_ok(float(m["largura_folha_boca"]) >= 2.75 \
			and float(m["largura_dois_tercos"]) >= 2.50,
		"largura quase inteira ate 2/3 da queda (boca %.2f, 2/3 %.2f)"
		% [float(m["largura_folha_boca"]),
			float(m["largura_dois_tercos"])])
	_ok(bool(m["textura_atlas"]),
		"folha usa o atlas continuo do rio")
	var folha := _cachoeira.get_node(
		"FolhaCachoeiraSul") as MeshInstance3D
	_ok(_triangulos(folha.mesh) == 1680,
		"triangulos medidos na malha da folha")
	_ok(folha.cast_shadow \
			== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"folha sem projetar sombra")
	var mat := folha.material_override as ShaderMaterial
	_ok(mat != null and mat.shader != null \
			and mat.shader.resource_path \
			== "res://shaders/cachoeira_sul.gdshader",
		"folha usa shaders/cachoeira_sul.gdshader")
	var atlas: Texture2D = mat.get_shader_parameter(
		"albedo_texture") if mat != null else null
	_ok(atlas != null and atlas.resource_path \
			== "res://materiais/texturas/terreno_atlas.png",
		"atlas e o mesmo do rio (terreno_atlas.png)")
	var fps_ok := true
	for nome in ["NevoaCachoeiraSul", "GotasCachoeiraSul"]:
		var p := _cachoeira.get_node(nome) as GPUParticles3D
		if p == null or p.fixed_fps != 30:
			fps_ok = false
	_ok(fps_ok, "particulas a fixed_fps 30")

	# Shader: mesma água do rio, sem ruído suave.
	var codigo := FileAccess.get_file_as_string(
		"res://shaders/cachoeira_sul.gdshader")
	for trecho in ["filter_nearest", "(4.0 + 0.006",
			"UV.x * 0.8", "0.55 * s", "TIME * 0.22",
			"alfa = 0.82", "ROUGHNESS = 0.25",
			"SPECULAR = 0.65", "tinta_agua",
			"compensacao = 1.16"]:
		_ok(trecho in codigo,
			"shader da folha contem " + trecho)
	_ok(not ("ruido(vec2" in codigo)
			and not ("vec3 fundo" in codigo),
		"sem ruido suave nem cores proprias na folha")
	_ok("tracinho_claro" in codigo
			and "espuma * 0.22" in codigo
			and not ("step(0.58, celula)" in codigo)
			and not ("floor(UV.x * 36.0)" in codigo),
		"espuma so clareia tracinhos do atlas, sem blocos hash")
	_ok("smoothstep(3.72, 4.74" in codigo
			and "floor(UV.x * 72.0)" in codigo,
		"dissolucao inferior fina e continua")

	# Tinta de estação: muda junto com a do rio, da
	# mesma fonte (ESTACOES de terreno_hibrido.gd).
	_cachoeira.definir_ambiente_manual(0.0, 0.0)
	for i in 4:
		_clima.set("_dia", i * 3)
		Hibrido.aplicar_estacao(ESTACOES_CHAVE[i])
		_cachoeira._aplicar_ambiente()
		var tinta_folha: Vector3 = mat.get_shader_parameter(
			"tinta_agua")
		var tinta_rio: Vector3 = Hibrido.material_agua() \
			.get_shader_parameter("tinta_agua")
		var tinta_fonte: Vector3 = Hibrido.ESTACOES[
			ESTACOES_CHAVE[i]]["tinta_agua"]
		_ok(tinta_folha.distance_to(tinta_rio) < 0.001 \
				and tinta_folha.distance_to(tinta_fonte) < 0.001,
			"tinta_agua igual a do rio em " + ESTACOES_CHAVE[i])
	_clima.set("_dia", 0)
	Hibrido.aplicar_estacao("primavera")
	_cachoeira._aplicar_ambiente()

	# Geometria: abaixo do lábio, a folha fica à frente
	# da face sul da base e não a atravessa.
	var arrays := folha.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var min_z_abaixo := 999.0
	var min_y := 999.0
	var max_y := -999.0
	for v in vertices:
		min_y = minf(min_y, v.y)
		max_y = maxf(max_y, v.y)
		if v.y < 0.45:
			min_z_abaixo = minf(min_z_abaixo, v.z)
	print("GEOMETRIA y=", min_y, "..", max_y,
		" min_z_abaixo_labio=", min_z_abaixo)
	_ok(min_z_abaixo > 24.56,
		"folha nao atravessa a face sul da base")
	_ok(min_y < -3.65 and max_y > 0.74,
		"folha liga a boca e termina junto a nevoa")

	# Aquecimento atrás do loading: força partículas e
	# som (mudo) e repõe tudo antes do fade.
	_cachoeira.preparar_aquecimento()
	var som := _cachoeira.get_node(
		"SomCachoeiraSul") as AudioStreamPlayer3D
	var nevoa := _cachoeira.get_node(
		"NevoaCachoeiraSul") as GPUParticles3D
	var gotas := _cachoeira.get_node(
		"GotasCachoeiraSul") as GPUParticles3D
	_ok(_cachoeira.em_aquecimento() and nevoa.emitting \
			and gotas.emitting and som.playing \
			and som.volume_db < -60.0,
		"aquecimento forca particulas e som mudo")
	_cachoeira.terminar_aquecimento()
	_ok(not _cachoeira.em_aquecimento() and not som.playing \
			and som.volume_db > -30.0,
		"fim do aquecimento repoe som e estado")

	# Som segue o interruptor existente das Configurações.
	_cachoeira._atualizar_som()
	await _frames(3)
	_ok(som.playing, "som toca com Som ligado")
	_main.set("_sound_on", false)
	_cachoeira._atualizar_som()
	_ok(not som.playing, "som para com Som desligado")
	_main.set("_sound_on", true)
	_cachoeira._atualizar_som()

	# Base sem cachoeira, mesma câmara da praia.
	_camera_para(Vector3(-0.2, -0.15, 21.7), 12.5)
	_hora(10.0)
	_cachoeira.visible = false
	var sem := await _captura("praia-sem-cachoeira.png")
	var dc_sem := _draw_calls()
	var turquesa_sem := _turquesa_na_regiao(sem)
	_cachoeira.visible = true
	print("BASE draw_calls=", dc_sem,
		" turquesa=", turquesa_sem)

	# Praia/spawn com Nino, bote e cachoeira.
	var praia := await _captura("praia-com-cachoeira.png")
	var dc_com := _draw_calls()
	var turquesa_com := _turquesa_na_regiao(praia)
	print("PRAIA draw_calls=", dc_com, " delta=",
		dc_com - dc_sem, " turquesa=", turquesa_com)
	if _capturar:
		_ok(dc_com - dc_sem <= 4,
			"cachoeira soma no maximo 4 draw calls (delta %d)"
			% (dc_com - dc_sem))
		_ok(turquesa_com > turquesa_sem + 180,
			"queda turquesa visivel na praia")

		# Animação: mesma câmara, 0,7 s depois.
		await create_timer(0.7).timeout
		var praia_depois := await _captura("animacao.png", false)
		var mudaram := _diferenca(praia, praia_depois)
		print("ANIMACAO pixeis_diferentes=", mudaram)
		_ok(mudaram > 180,
			"filetes e particulas animam entre quadros")

	# Perto da saída, Nino de pé para escala.
	_nino_em(-3.15, 22.65, 0.95)
	await _frames(5)
	_camera_para(Vector3(-0.70, -0.55, 23.20), 10.5)
	_hora(10.0)
	var saida := await _captura("saida-sul-perto.png")
	if _capturar:
		var med_rio := _mediana_ciano(saida,
			Rect2i(820, 250, 300, 110))
		var med_labio := _mediana_ciano(saida,
			Rect2i(500, 330, 150, 100))
		var med_queda := _mediana_ciano(saida,
			Rect2i(500, 390, 90, 170))
		var brilho_rio := (med_rio.x + med_rio.y + med_rio.z) / 3.0
		var brilho_queda := (med_queda.x + med_queda.y
			+ med_queda.z) / 3.0
		print("MEDIANAS rio=", med_rio, " labio=", med_labio,
			" queda=", med_queda, " diferenca_brilho=",
			(brilho_queda - brilho_rio) / brilho_rio * 100.0, "%")
		_ok(med_rio.x > 0 and med_queda.x > 0,
			"medianas ciano medidas no rio e na queda")
		_ok(absf(brilho_queda - brilho_rio) / brilho_rio < 0.05,
			"brilho da queda a menos de 5% do rio (antes ~10%)")

	# Lateral/baixa: queda inteira pela maquete.
	_camera_para(Vector3(-0.55, -0.85, 24.55), 10.5,
		Vector3(13.5, 4.2, 13.5))
	_hora(10.0)
	await _captura("queda-lateral.png")

	# Noite: leitura sem neon, pelo fator real do ciclo.
	_camera_para(Vector3(-0.2, -0.15, 21.7), 12.5)
	_nino_em(-3.75, 19.15, 0.75)
	_hora(22.0)
	_cachoeira.definir_ambiente_manual(-1.0, -1.0)
	_cachoeira._aplicar_ambiente()
	_ok(_cachoeira.get_noite() > 0.9,
		"resposta noturna pelo ciclo dia/noite")
	await _captura("praia-noite.png")

	# Chuva: intensidade real do clima e queda mais cheia.
	_hora(10.0, 0.85, 0.85)
	_clima.set("_intensidade", 0.85)
	_clima.set("_nuvem", 0.85)
	_clima.set("_vento", 0.45)
	_clima.call("_seguir_nino")
	_clima.call("_aplicar_fatores", true)
	_cachoeira.definir_ambiente_manual(-1.0, -1.0)
	_cachoeira._aplicar_ambiente()
	_ok(_cachoeira.get_chuva() > 0.84,
		"chuva do clima aumenta a presenca da queda")
	_nino_em(-3.15, 22.65, 0.95)
	_camera_para(Vector3(-0.70, -0.55, 23.20), 10.5)
	await _frames(18)
	await _captura("saida-sul-chuva.png")
	_clima.set("_intensidade", 0.0)
	_clima.set("_nuvem", 0.0)
	_clima.set("_vento", 0.0)

	print("CACHOEIRA-SUL checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
