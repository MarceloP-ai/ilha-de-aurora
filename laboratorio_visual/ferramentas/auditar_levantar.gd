extends SceneTree
## Auditoria da animação de LEVANTAR (acordar/deitar) e do PEGAR:
## o tronco não pode levantar desconectado das pernas.
##
## Métrica: distância (em unidades locais do Nino, escala 1,3
## removida) entre o centro da base do tronco (malha Corpo,
## ponto (0,-0,29,0)) e o centro do topo das pernas (malhas
## PernaMesh, ponto (0,0,25,0)). De pé e parado vale 0,05
## (base do tronco a 0,57, topo das pernas/quadril a 0,52, com
## o cinto a cobrir a junta). O EXCESSO sobre 0,05 é o
## descolamento visível: com o pivô do CorpoGrupo na origem
## (pés), inclinar/levantar varria a base do tronco para longe
## dos quadris (excesso de ~0,27-0,34); com o pivô no quadril
## (0,52, o mesmo ponto dos pivôs das pernas), a base do tronco
## roda em torno dos quadris e o excesso fica ~0 em todas as
## poses (levantar, pegar, colocar, agachar, golpes).
##
## Prova, na cena de produção real (main.tscn instanciada):
## 1. excesso máximo durante o levantar (intro), o pegar, o
##    colocar e o agachar, com capturas quadro a quadro;
## 2. regressões: AnimationTree Parado/Andar/Pular, segurar
##    tocha/ferramenta a -1,0 rad, golpe volta ao segurar,
##    fallback sem árvore (_animate) com o mesmo pivô;
## 3. draw calls no enquadramento de perto.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_levantar.gd
##     -- <prefixo_capturas>
## Capturas: <prefixo>-deitado.png, -levantar-meio.png,
## -de-pe.png, -pegar.png, -colocar.png

const EXCESSO_MAX := 0.02

var _main: Node3D
var _erros := 0
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _excesso() -> float:
	# Excesso de descolamento tronco/pernas (unidades locais).
	var nino := _nino()
	var corpo := nino.get_node("CorpoGrupo/Corpo") as Node3D
	var base_tronco: Vector3 = corpo.global_transform * Vector3(0.0, -0.29, 0.0)
	var topo_e: Vector3 = (nino.get_node("PernaEsquerda/PernaMesh") as Node3D).global_transform * Vector3(0.0, 0.25, 0.0)
	var topo_d: Vector3 = (nino.get_node("PernaDireita/PernaMesh") as Node3D).global_transform * Vector3(0.0, 0.25, 0.0)
	var topo_pernas := (topo_e + topo_d) * 0.5
	return base_tronco.distance_to(topo_pernas) / 1.3 - 0.05


func _enquadrar() -> void:
	# Câmara de lado, perto, para ler a junta tronco/pernas.
	# O _process do main (que segue o Nino) fica desligado na
	# sonda; a física (nino.move) continua no _physics_process.
	_main.set_process(false)
	var cam := _main.get_node("Camera3D") as Camera3D
	cam.size = 4.2
	var nino := _nino()
	cam.position = nino.position + Vector3(9.0, 1.6, 0.0)
	cam.look_at(nino.position + Vector3(0.0, 0.9, 0.0), Vector3.UP)


func _capturar(nome: String) -> void:
	_enquadrar()
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_prefixo + "-" + nome + ".png")
	print("captura ", nome, " excesso=", snappedf(_excesso(), 0.001),
		" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_levantar.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(10):
		await physics_frame
	var nino := _nino()
	_ok(bool(nino.get("_intro_lying")), "intro: Nino comeca deitado")
	await _capturar("deitado")
	print("excesso deitado=", snappedf(_excesso(), 0.001))

	# --- LEVANTAR (acordar da intro, ~1,5 s) ---
	nino.call("wake_up_slow")
	var max_levantar := 0.0
	var capturou_meio := false
	var espera := 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
		max_levantar = maxf(max_levantar, _excesso())
		if not capturou_meio and float(nino.get("_lie_amount")) < 0.55:
			capturou_meio = true
			await _capturar("levantar-meio")
	for i in range(30):
		await physics_frame
	print("excesso maximo ao levantar=", snappedf(max_levantar, 0.001))
	_ok(max_levantar < EXCESSO_MAX, "levantar: tronco ligado as pernas (excesso < 0,02)")
	await _capturar("de-pe")
	_ok(absf(_excesso()) < EXCESSO_MAX, "de pe: junta tronco/pernas no nominal")

	# --- AnimationTree: Parado assume ---
	espera = 0
	while not bool(nino.call("is_arvore_ativa")) and espera < 300:
		await physics_frame
		espera += 1
	_ok(bool(nino.call("is_arvore_ativa")) and String(nino.call("get_estado_arvore")) == "Parado",
		"arvore ativa em Parado apos levantar")

	# --- PEGAR (~0,6 s): inclina e volta, pes plantados ---
	nino.call("play_pickup")
	var max_pegar := 0.0
	var capturou_pegar := false
	espera = 0
	while float(nino.get("_pickup_t")) > 0.0 and espera < 200:
		await physics_frame
		espera += 1
		max_pegar = maxf(max_pegar, _excesso())
		if not capturou_pegar and float(nino.get("_pickup_t")) < 0.32:
			capturou_pegar = true
			await _capturar("pegar")
	print("excesso maximo ao pegar=", snappedf(max_pegar, 0.001))
	_ok(max_pegar < EXCESSO_MAX, "pegar: tronco pivota no quadril (excesso < 0,02)")

	# --- COLOCAR (~0,8 s) e AGACHAR: mesmo pivo ---
	nino.call("play_place")
	var max_colocar := 0.0
	var capturou_colocar := false
	espera = 0
	while float(nino.get("_place_t")) > 0.0 and espera < 200:
		await physics_frame
		espera += 1
		max_colocar = maxf(max_colocar, _excesso())
		if not capturou_colocar and float(nino.get("_place_t")) < 0.42:
			capturou_colocar = true
			await _capturar("colocar")
	print("excesso maximo ao colocar=", snappedf(max_colocar, 0.001))
	_ok(max_colocar < EXCESSO_MAX, "colocar: tronco ligado as pernas (excesso < 0,02)")
	for i in range(20):
		await physics_frame
	nino.call("set_crouch", true)
	for i in range(40):
		await physics_frame
	var exc_agachar := _excesso()
	print("excesso agachado=", snappedf(exc_agachar, 0.001))
	_ok(absf(exc_agachar) < EXCESSO_MAX, "agachar: tronco ligado as pernas")
	nino.call("set_crouch", false)
	for i in range(40):
		await physics_frame

	# --- Segurar tocha/ferramenta a -1,0 e golpe volta ao segurar ---
	nino.call("set_torch_equipped", true)
	for i in range(40):
		await physics_frame
	_ok(absf(float(nino.call("get_rotacao_braco_direito")) + 1.0) < 0.05,
		"tocha: braco direito levantado a -1,0 rad")
	nino.call("set_tool_equipped", true)
	nino.call("set_torch_left", true)
	nino.call("play_swing", "machado")
	espera = 0
	while bool(nino.call("is_swinging")) and espera < 200:
		await physics_frame
		espera += 1
	for i in range(40):
		await physics_frame
	_ok(absf(float(nino.call("get_rotacao_braco_direito")) + 1.0) < 0.05,
		"golpe machado: volta ao segurar a -1,0 rad")
	_ok(absf(float(nino.call("get_rotacao_braco_esquerdo")) + 1.0) < 0.05,
		"tocha na esquerda: braco esquerdo a -1,0 rad")
	nino.call("set_tool_equipped", false)
	nino.call("set_torch_left", false)
	nino.call("set_torch_equipped", false)
	for i in range(20):
		await physics_frame

	# --- Andar e Pular com a arvore ---
	Input.action_press("move_right")
	var viu_andar := false
	var perna_max := 0.0
	for i in range(90):
		await physics_frame
		if String(nino.call("get_estado_arvore")) == "Andar":
			viu_andar = true
		perna_max = maxf(perna_max, absf(float(nino.call("get_rotacao_perna_esquerda"))))
	Input.action_release("move_right")
	_ok(viu_andar and perna_max > 0.3, "arvore Andar com balanco de pernas")
	for i in range(60):
		await physics_frame
	nino.call("try_jump")
	var saiu_do_chao := false
	for i in range(90):
		await physics_frame
		if not nino.is_on_floor():
			saiu_do_chao = true
	_ok(saiu_do_chao, "pular: sai do chao (fisica)")
	for i in range(60):
		await physics_frame

	# --- FALLBACK sem arvore: pegar com o mesmo pivo ---
	nino.call("set_usar_arvore", false)
	for i in range(20):
		await physics_frame
	nino.call("play_pickup")
	var max_fallback := 0.0
	espera = 0
	while float(nino.get("_pickup_t")) > 0.0 and espera < 200:
		await physics_frame
		espera += 1
		max_fallback = maxf(max_fallback, _excesso())
	print("excesso maximo ao pegar (fallback)=", snappedf(max_fallback, 0.001))
	_ok(max_fallback < EXCESSO_MAX, "fallback _animate: pegar ligado as pernas")
	nino.call("set_usar_arvore", true)

	print("auditar_levantar: erros=", _erros)
	quit(1 if _erros > 0 else 0)
