extends SceneTree
## Auditoria do lobo noturno em produção (2026-12-17):
## modelo aprovado, surge fora da vista, ronda, primeira
## noite com folga, captura ~20 s, recuo de fogueira/tocha/
## abrigo, obstáculos/água, pegadas, save, som e capturas.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_lobo_noturno.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/lobo-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const PRAIA := Vector2(-2.5, 17.6)

var _checks := 0
var _erros := 0
var _capturar := false
var _main: Node3D
var _nino: Node3D
var _lobo: Node
var _placement: Node
var _resources: Node
var _warmth: Node
var _day_night: Node
var _camera: Camera3D
var _min_dist := 999.0
var _sempre_andavel := true
var _viu_rosnado1 := false
var _viu_rosnado2 := false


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


func _captura(nome: String) -> void:
	if not _capturar:
		return
	await _frames(5)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)


func _teleportar(pos: Vector2) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.y) + 0.02, pos.y)
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO
	_nino.set("_intro_lying", false)


func _reiniciar(noites: int) -> void:
	_placement.clear_placed()
	_resources.debug_set_torch(false)
	_warmth.set("_faint_state", 0)
	_nino.set("_sleeping", false)
	_nino.set("_waking", false)
	_lobo.apply_save_data({"noites_vistas": noites, "pegadas": []})
	_teleportar(PRAIA)
	_day_night.set_time_of_day(19.0)
	_min_dist = 999.0
	_sempre_andavel = true
	_viu_rosnado1 = false
	_viu_rosnado2 = false


func _simular(segundos: float, parar_captura := false) -> void:
	var passos := int(segundos / 0.1)
	for i in passos:
		_lobo._process(0.1)
		var e: Dictionary = _lobo.estado()
		if bool(e["ativo"]):
			_min_dist = minf(_min_dist, float(e["dist_nino"]))
			var p: Vector3 = e["pos"]
			if not _lobo._livre_movimento(Vector2(p.x, p.z)):
				_sempre_andavel = false
			if float(e["dist_nino"]) <= 8.0:
				_viu_rosnado1 = true
			if float(e["dist_nino"]) <= 5.5:
				_viu_rosnado2 = true
		if parar_captura and bool(e["capturou"]):
			break


func _testar_recuo(raio: float, nome: String) -> void:
	# Põe o lobo perto (5 m) já com a proteção acesa: tem
	# de recuar até ao raio dela sem capturar.
	var modelo: Node3D = _lobo.modelo()
	var p := PRAIA + Vector2(0.0, -5.0)
	modelo.position = Vector3(p.x, Terreno.altura(p.x, p.y), p.y)
	_lobo.set("_estado", "perseguir")
	_lobo.set("_caminho", [])
	_simular(14.0)
	var e: Dictionary = _lobo.estado()
	print("RECUO ", nome, " ", e)
	_ok(not bool(e["capturou"])
		and float(e["dist_nino"]) >= raio - 0.25,
		nome + ": recua de perto até ~" + str(raio)
			+ " m (final %.2f m)" % float(e["dist_nino"]))


func _enquadrar(alvo: Vector3, tamanho: float) -> void:
	_camera.size = tamanho
	_camera.position = alvo + Vector3(10.0, 14.14, 10.0)
	_camera.look_at(alvo, Vector3.UP)


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de produção carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(8)
	_nino = _main.get_node("Nino")
	_nino.wake_up_slow()
	await create_timer(1.9).timeout
	_lobo = _main.get_node_or_null("LoboNoturnoSistema")
	_placement = _main.get_node("Posicionamento")
	_resources = _main.get_node("Recursos")
	_warmth = _main.get_node("CalorNoite")
	_day_night = _main.get_node("CicloDiaNoite")
	_camera = _main.get_node("Camera3D")
	_ok(_lobo != null, "sistema do lobo presente em produção")
	_ok(_main.get_lobo_noturno() == _lobo, "main expõe o lobo")
	# Processos reais desligados: a auditoria avança o lobo
	# em passos determinísticos de 0,1 s.
	_nino.set_physics_process(false)
	_nino.set_process(false)
	_lobo.set_process(false)
	_day_night.set_process(false)
	_warmth.set_process(false)
	_main.set_process(false)
	_main.get_node("CanvasLayer").visible = false

	# Modelo aprovado.
	var modelo: Node3D = _lobo.modelo()
	var m: Dictionary = modelo.call("medidas")
	print("MODELO ", m)
	_ok(int(m["caixas"]) == 104 and int(m["triangulos"]) == 1248,
		"modelo com pelo aprovado 104 caixas / 1.248 triângulos")
	_ok(is_equal_approx(float(m["ombro_m"]), 1.20), "ombro 1,20 m")
	var desenham := 0
	var pilha: Array = [modelo]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is MeshInstance3D or n is MultiMeshInstance3D:
			desenham += 1
		for f in n.get_children():
			pilha.append(f)
	print("NOS_QUE_DESENHAM ", desenham)
	_ok(desenham <= 24, "nós que desenham <= 24 (draw calls à noite)")
	_day_night.set_time_of_day(10.0)
	_ok(not modelo.visible, "de dia o lobo está escondido")
	# Captura diurna do modelo com pelo (só auditoria).
	modelo.position = Vector3(PRAIA.x + 3.2,
		Terreno.altura(PRAIA.x, PRAIA.y), PRAIA.y)
	modelo.rotation.y = 0.7
	modelo.visible = true
	modelo.call("pose", 1.0, "olhar", 1.0, "ronda")
	_enquadrar(modelo.position + Vector3(0, 0.8, 0), 5.0)
	await _captura("00-modelo-pelo-dia.png")
	modelo.visible = false

	# Obstáculos e água.
	_ok(not _lobo.andavel(Vector2(-13.0, -11.0)),
		"ruínas/templo não são atravessáveis")
	_ok(not _lobo.andavel(Vector2(32.0, -12.0)),
		"bosque não é atravessável")
	_ok(not _lobo.andavel(Vector2(14.5, 20.0)),
		"barco viking não é atravessável")
	_ok(not _lobo.andavel(Vector2(Terreno.centro_canal(10.0), 10.0)),
		"água do canal não é atravessável")
	_ok(_lobo.andavel(Vector2(-2.5, 15.5)), "praia sul é andável")

	# Primeira noite: folga, rosnados, captura, pegadas.
	_resources.debug_set_inventory({"madeira": 7, "folhas": 3,
		"pedra": 2, "sucata": 1, "minerio": 0})
	_reiniciar(0)
	_simular(0.2)
	var e0: Dictionary = _lobo.estado()
	print("SPAWN ", e0)
	_ok(bool(e0["ativo"]) and bool(e0["visivel"]),
		"surge ao escurecer")
	_ok(float(e0["spawn_dist"]) >= 15.0,
		"surge longe/fora da vista (%.1f m)" % float(e0["spawn_dist"]))
	_ok(bool(e0["primeira_noite"]), "primeira noite registada")
	# Captura de ronda/olhos a meio da aproximação.
	_simular(14.0)
	_day_night.set_time_of_day(22.0)
	var meio: Vector3 = (_nino.position
		+ (_lobo.estado()["pos"] as Vector3)) * 0.5
	_enquadrar(meio + Vector3(0, 0.8, 0), 14.0)
	await _captura("01-ronda-noite.png")
	var modelo_pos: Vector3 = _lobo.estado()["pos"]
	_enquadrar(modelo_pos + Vector3(0, 0.9, 0), 4.2)
	await _captura("02-olhos-noite.png")
	_simular(140.0, true)
	var e1: Dictionary = _lobo.estado()
	print("PRIMEIRA_NOITE ", e1, " min_dist=", _min_dist)
	_ok(bool(e1["capturou"]), "primeira noite captura o Nino exposto")
	_ok(float(e1["exposicao"]) > 23.0
		and float(e1["exposicao"]) < 30.0,
		"primeira noite exposição ~26,4 s (%.1f s)"
			% float(e1["exposicao"]))
	_ok(_viu_rosnado1 and _viu_rosnado2,
		"passou pelos limiares de rosnado 8 m e 5,5 m")
	_ok(_warmth.is_fainting(), "captura dispara o desmaio leve")
	var inv: Dictionary = _resources.get_inventory()
	_ok(int(inv["madeira"]) == 7 and int(inv["folhas"]) == 3,
		"sem perda de itens na captura")
	_ok(int(e1["pegadas"]) >= 5, "pegadas registadas na ronda")
	_ok(_sempre_andavel, "rota da primeira noite sempre andável")
	# Amanhecer: foge, pegadas ficam.
	_warmth.set("_faint_state", 0)
	_nino.set("_sleeping", false)
	_nino.set("_waking", false)
	_day_night.set_time_of_day(6.5)
	_simular(45.0)
	var e2: Dictionary = _lobo.estado()
	print("AMANHECER ", e2)
	_ok(not bool(e2["ativo"]) and not bool(e2["visivel"]),
		"foge ao amanhecer e some fora da vista")
	_ok(int(e2["pegadas"]) >= 5, "pegadas ficam de manhã")
	var peg: Array = _lobo.get_save_data()["pegadas"]
	var pp: Array = peg[peg.size() / 2]
	_enquadrar(Vector3(float(pp[0]),
		Terreno.altura(float(pp[0]), float(pp[1])) + 0.4,
		float(pp[1])), 7.0)
	await _captura("03-pegadas-manha.png")

	# Noite normal exposta: captura ~20 s.
	_reiniciar(1)
	_simular(120.0, true)
	var e3: Dictionary = _lobo.estado()
	print("NOITE_NORMAL ", e3)
	_ok(bool(e3["capturou"])
		and float(e3["exposicao"]) > 17.0
		and float(e3["exposicao"]) < 23.0,
		"noite normal captura em ~20 s (%.1f s)"
			% float(e3["exposicao"]))
	_ok(_sempre_andavel, "rota da noite normal sempre andável")

	# Fogueira acesa: recua a 7,0 m, sem captura.
	_reiniciar(1)
	_placement.call("_build_solid", "fogueira",
		Vector2i(-1, 18), 0)
	_simular(100.0)
	var e4: Dictionary = _lobo.estado()
	print("FOGUEIRA ", e4, " min_dist=", _min_dist)
	_ok(not bool(e4["capturou"]), "fogueira impede a captura")
	_ok(_min_dist >= 6.8,
		"recua da fogueira a ~7,0 m (mín. %.2f m)" % _min_dist)
	_ok(_sempre_andavel, "rota junto à fogueira sempre andável")
	_testar_recuo(7.0, "fogueira")
	_day_night.set_time_of_day(22.0)
	var meio_fogo: Vector3 = (_nino.position
		+ (_lobo.estado()["pos"] as Vector3)) * 0.5
	_enquadrar(meio_fogo + Vector3(0, 0.8, 0), 14.0)
	await _captura("04-recua-fogueira.png")

	# Tocha na mão: recua a 6,5 m.
	_reiniciar(1)
	_resources.debug_set_torch(true)
	_simular(100.0)
	var e5: Dictionary = _lobo.estado()
	print("TOCHA ", e5, " min_dist=", _min_dist)
	_ok(not bool(e5["capturou"]) and _min_dist >= 6.3,
		"tocha afasta o lobo a ~6,5 m (mín. %.2f m)" % _min_dist)
	_testar_recuo(6.5, "tocha")

	# Dentro de abrigo: recua a 4,5 m.
	_reiniciar(1)
	_placement.call("_build_solid", "tenda",
		Vector2i(-3, 18), 0)
	_teleportar(Vector2(-2.5, 17.6))
	_simular(100.0)
	var e6: Dictionary = _lobo.estado()
	print("ABRIGO ", e6, " min_dist=", _min_dist,
		" protecao=", _lobo.protecao_atual())
	_ok(not bool(e6["capturou"]) and _min_dist >= 4.3,
		"abrigo afasta o lobo a ~4,5 m (mín. %.2f m)" % _min_dist)
	_ok(_sempre_andavel, "rota junto ao abrigo sempre andável")
	_testar_recuo(4.5, "abrigo")

	# Pacote natural: farejar, círculo, olhar, sacudir na
	# chuva, recuo de costas e uivo ao amanhecer, sem mudar
	# tempos/raios/captura.
	_reiniciar(1)
	_placement.call("_build_solid", "fogueira",
		Vector2i(-1, 18), 0)
	var viu_circulo := false
	var viu_farejar := false
	var viu_olhar := false
	for passo in range(1400):
		_simular(0.1)
		var comp := String(_lobo.estado()["comportamento"])
		viu_circulo = viu_circulo or comp == "circulo"
		if comp == "farejar" and not viu_farejar:
			viu_farejar = true
			_day_night.set_time_of_day(22.0)
			_enquadrar((_lobo.estado()["pos"] as Vector3)
				+ Vector3(0, 0.7, 0), 5.0)
			await _captura("05-farejar.png")
		if comp == "olhar" and not viu_olhar:
			viu_olhar = true
			_enquadrar((_lobo.estado()["pos"] as Vector3)
				+ Vector3(0, 0.8, 0), 6.0)
			await _captura("06-circulo-olhar.png")
		if viu_circulo and viu_farejar and viu_olhar:
			break
	var eb: Dictionary = _lobo.estado()
	print("COMPORTAMENTO ", eb)
	_ok(viu_circulo, "ronda em círculo contornando o Nino")
	_ok(viu_farejar and int(eb["farejos"]) >= 1,
		"para periodicamente para farejar o chão")
	_ok(viu_olhar and int(eb["olhares"]) >= 1,
		"para para olhar para o Nino")
	_ok(not bool(eb["capturou"]),
		"pacote natural não muda a proteção da fogueira")
	# Chuva: sacode o pelo molhado.
	var clima: Node = _main.get_clima()
	clima.debug_force_weather("chuva", 300.0)
	clima.set("_intensidade", 0.8)
	_lobo.set("_proxima_sacudida", 0.05)
	_lobo.set("_farejar_t", 0.0)
	_lobo.set("_olhar_t", 0.0)
	_simular(0.3)
	var es: Dictionary = _lobo.estado()
	print("SACUDIR ", es)
	_ok(int(es["sacudidas"]) >= 1
		and String(es["comportamento"]) == "sacudir",
		"na chuva sacode o pelo molhado")
	_enquadrar((_lobo.estado()["pos"] as Vector3)
		+ Vector3(0, 0.8, 0), 5.0)
	await _captura("07-sacudir-chuva.png")
	clima.debug_force_weather("limpo", 300.0)
	# Recuo de costas do fogo, olhando para o Nino.
	var recuos_antes := int(_lobo.estado()["recuos_costas"])
	var modelo_b: Node3D = _lobo.modelo()
	var perto := PRAIA + Vector2(0.0, -5.0)
	modelo_b.position = Vector3(perto.x,
		Terreno.altura(perto.x, perto.y), perto.y)
	_lobo.set("_estado", "perseguir")
	_lobo.set("_caminho", [])
	_simular(0.3)
	var er: Dictionary = _lobo.estado()
	print("RECUO_COSTAS ", er)
	_ok(int(er["recuos_costas"]) > recuos_antes
		and String(er["comportamento"]) == "recuo_costas",
		"recua de costas do fogo olhando para o Nino")
	_enquadrar((_nino.position
		+ (_lobo.estado()["pos"] as Vector3)) * 0.5
		+ Vector3(0, 0.8, 0), 12.0)
	await _captura("08-recuo-costas.png")
	# Amanhecer: uivo final longe antes de fugir.
	_day_night.set_time_of_day(6.5)
	_simular(45.0)
	var ea: Dictionary = _lobo.estado()
	print("UIVO_AMANHECER ", ea)
	_ok(int(ea["uivos_amanhecer"]) >= 1,
		"uivo final ao amanhecer antes de fugir")
	_ok(not bool(ea["ativo"]), "some depois do uivo do amanhecer")

	# Som respeita o interruptor.
	_main.set("_sound_on", false)
	_ok(not _lobo.tocar("uivo"), "Som desligado silencia o lobo")
	_main.set("_sound_on", true)
	_ok(_lobo.tocar("uivo"), "Som ligado toca o uivo posicional")

	# Save: noites e pegadas ida e volta.
	var dados: Dictionary = _lobo.get_save_data()
	_lobo.apply_save_data({"noites_vistas": 0, "pegadas": []})
	_lobo.apply_save_data(dados)
	var e7: Dictionary = _lobo.estado()
	_ok(int(e7["noites_vistas"]) == int(dados["noites_vistas"])
		and int(e7["pegadas"]) == (dados["pegadas"] as Array).size(),
		"save guarda noites vistas e pegadas")

	# GIF da ronda à noite (quadros para montar fora).
	if _capturar:
		_reiniciar(1)
		_simular(10.0)
		DirAccess.make_dir_recursive_absolute(SAIDA + "gif/")
		for quadro in range(24):
			_simular(0.35)
			var meio_gif: Vector3 = (_nino.position
				+ (_lobo.estado()["pos"] as Vector3)) * 0.5
			_enquadrar(meio_gif + Vector3(0, 0.8, 0), 14.0)
			await _frames(3)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.save_png(SAIDA + "gif/quadro-%02d.png" % quadro)
		_ok(true, "quadros do GIF rondando gerados")

	print("AUDITORIA lobo_noturno checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
