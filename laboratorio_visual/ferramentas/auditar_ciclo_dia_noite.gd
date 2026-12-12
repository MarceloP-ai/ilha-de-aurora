extends SceneTree
## Auditoria do ciclo dia/noite de 15 min (10 dia + 5 noite).
##
## Prova, na cena de produção real (main.tscn instanciada):
## 1. constantes: ciclo 900 s = 600 s de dia + 300 s de noite;
## 2. integração do relógio: 06:00 +600 s = 18:00; 18:00 +300 s
##    = 06:00; fronteiras 06:00/18:00 atravessadas com a taxa
##    certa de cada lado; volta completa 900 s;
## 3. _process real: 50 s ao meio-dia = +1 h; 25 s à meia-noite
##    = +1 h;
## 4. night_factor/glow: 0/0,65 ao meio-dia, 1/0,8 à meia-noite,
##    subida suave ao entardecer;
## 5. janela de noite (calor/missões): 21:00–05:00 abre/fecha
##    nas fronteiras certas;
## 6. calor: drena 100/60 por segundo longe de calor real à
##    noite; constantes de recarga intactas;
## 7. save/load preserva a hora do dia;
## 8. capturas amanhecer/meio-dia/entardecer/noite.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_ciclo_dia_noite.gd
##     -- <amanhecer> <meiodia> <entardecer> <noite>

var _erros := 0
var _capturas: Dictionary = {}


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _perto(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_ciclo_dia_noite.gd -- <amanhecer> <meiodia> <entardecer> <noite>")
		quit(1)
		return
	_capturas = {"amanhecer": args[0], "meiodia": args[1], "entardecer": args[2], "noite": args[3]}
	_run()


func _capturar(nome: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_capturas[nome])
	print("captura ", nome, " -> ", _capturas[nome])


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	var ilha: Node = cena.instantiate()
	root.add_child(ilha)
	await process_frame
	await process_frame
	var dn: Node = ilha.get_node("CicloDiaNoite")
	var calor: Node = ilha.get_node("CalorNoite")
	var missoes: Node = ilha.get_node("Missoes")
	var guardar: Node = ilha.get_node("GuardarJogo")

	# 1. Constantes
	_ok(_perto(dn.CYCLE_LENGTH, 900.0, 0.001), "CYCLE_LENGTH = 900 s")
	_ok(_perto(dn.DAY_SECONDS, 600.0, 0.001), "DAY_SECONDS = 600 s")
	_ok(_perto(dn.NIGHT_SECONDS, 300.0, 0.001), "NIGHT_SECONDS = 300 s")

	# 2. Integração do relógio (função pura)
	_ok(_perto(dn._advance_hours(6.0, 600.0), 18.0, 0.001), "06:00 +600 s = 18:00 (dia = 10 min)")
	_ok(_perto(dn._advance_hours(18.0, 300.0), 6.0, 0.001), "18:00 +300 s = 06:00 (noite = 5 min)")
	_ok(_perto(dn._advance_hours(8.0, 900.0), 8.0, 0.001), "08:00 +900 s = 08:00 (volta completa)")
	_ok(_perto(dn._advance_hours(17.0, 100.0), 20.0, 0.001), "17:00 +100 s = 20:00 (50 s dia + 50 s noite)")
	_ok(_perto(dn._advance_hours(5.0, 75.0), 7.0, 0.001), "05:00 +75 s = 07:00 (25 s noite + 50 s dia)")
	_ok(_perto(dn._advance_hours(22.0, 200.0), 6.0, 0.001), "22:00 +200 s = 06:00 (janela de dormir = 200 s)")

	# 3. _process real com passos manuais (sem quadros pelo meio)
	dn.set_time_of_day(12.0)
	dn._process(50.0)
	_ok(_perto(dn.get_hour(), 13.0, 0.01), "_process: 50 s ao meio-dia avanca 1 h")
	dn.set_time_of_day(23.0)
	dn._process(25.0)
	_ok(_perto(dn.get_hour(), 0.0, 0.01), "_process: 25 s as 23:00 avanca 1 h")

	# 4. night_factor e glow
	var env: Environment = (ilha.get_node("WorldEnvironment") as WorldEnvironment).environment
	dn.set_time_of_day(12.0)
	_ok(_perto(dn.get_night_factor(), 0.0, 0.01), "meio-dia: night_factor = 0")
	_ok(_perto(env.glow_intensity, 0.65, 0.01), "meio-dia: glow = 0,65")
	dn.set_time_of_day(0.0)
	_ok(_perto(dn.get_night_factor(), 1.0, 0.01), "meia-noite: night_factor = 1")
	_ok(_perto(env.glow_intensity, 0.8, 0.01), "meia-noite: glow = 0,8")
	dn.set_time_of_day(17.0)
	var nf17: float = dn.get_night_factor()
	dn.set_time_of_day(18.0)
	var nf18: float = dn.get_night_factor()
	dn.set_time_of_day(19.0)
	var nf19: float = dn.get_night_factor()
	_ok(nf17 <= nf18 and nf18 <= nf19 and nf19 > nf17, "entardecer: night_factor sobe suave 17h->19h")

	# 5. Janela de noite 21:00-05:00 (calor e missoes)
	for par in [[20.98, false], [21.0, true], [4.98, true], [5.0, false], [12.0, false]]:
		dn.set_time_of_day(par[0])
		_ok(calor.is_night() == par[1] and missoes.is_night() == par[1],
			"is_night as %s = %s" % [par[0], par[1]])

	# 6. Calor: constantes intactas + dreno real longe de calor
	_ok(_perto(calor.DRAIN_PER_SEC, 100.0 / 60.0, 0.001), "DRAIN_PER_SEC intacto (100/60)")
	_ok(_perto(calor.REFILL_FIRE_PER_SEC, 100.0 / 12.0, 0.001), "REFILL_FIRE intacto (100/12)")
	_ok(_perto(calor.REFILL_TORCH_PER_SEC, 100.0 / 25.0, 0.001), "REFILL_TORCH intacto (100/25)")
	dn.set_time_of_day(23.0)
	calor.debug_set_warmth(100.0)
	calor._process(30.0)
	_ok(_perto(calor.get_warmth(), 50.0, 1.5), "calor drena ~50 em 30 s longe de calor (23:00, spawn)")

	# 7. Save/load preserva a hora
	dn.set_time_of_day(23.5)
	_ok(bool(guardar.save_game(true)), "save_game OK")
	dn.set_time_of_day(10.0)
	_ok(bool(guardar.load_game()), "load_game OK")
	_ok(_perto(dn.get_hour(), 23.5, 0.05), "load repoe a hora guardada (23:30)")

	# 8. Capturas
	dn.set_time_of_day(6.5)
	await _capturar("amanhecer")
	dn.set_time_of_day(12.0)
	await _capturar("meiodia")
	dn.set_time_of_day(18.0)
	await _capturar("entardecer")
	dn.set_time_of_day(0.0)
	await _capturar("noite")

	print("SONDA CICLO: ", "0 erros" if _erros == 0 else str(_erros) + " FALHAS")
	quit(1 if _erros > 0 else 0)
