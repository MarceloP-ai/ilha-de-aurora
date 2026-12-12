extends SceneTree
## Auditoria das PERNAS na pose DEITADO (intro/dormir/desmaiar):
## as pernas têm de estar estendidas no chão, do lado OPOSTO à
## cabeça, ligadas ao tronco pelo quadril e sem atravessar o chão.
##
## Causa encontrada (screenshot do S24, 2026-12-12): o tronco
## deita com rotação.x = -LIE_ROT (cabeça para -Z local) mas as
## pernas rodavam +LIE_ROT — o vetor "para baixo" da perna
## (0,-1,0) rodado +83° aponta para -Z, o MESMO lado da cabeça:
## as pernas ficavam dobradas por baixo do tronco, escondidas.
## O sinal certo é -LIE_ROT (pés para +Z, oposto à cabeça).
## A métrica antiga (excesso tronco/pernas) não apanhava isto:
## mede o pivô do quadril, não a direção das pernas.
##
## Prova, na cena de produção real (main.tscn instanciada):
## 1. deitado (intro): pés em +Z local, cabeça em -Z local,
##    AABB das pernas acima do chão, excesso ~0; capturas da
##    câmara do jogo, de lado e de cima;
## 2. levantar: excesso máximo e fundo mínimo das pernas;
## 3. cama: subir, dormir (pés para a ponta, sem atravessar o
##    topo da cama), acordar ao lado;
## 4. agachar/pegar/colocar: excesso ~0 (regressão do pivô).
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_pernas_deitado.gd
##     -- <prefixo_capturas>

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
	var nino := _nino()
	var corpo := nino.get_node("CorpoGrupo/Corpo") as Node3D
	var base_tronco: Vector3 = corpo.global_transform * Vector3(0.0, -0.29, 0.0)
	var topo_e: Vector3 = (nino.get_node("PernaEsquerda/PernaMesh") as Node3D).global_transform * Vector3(0.0, 0.25, 0.0)
	var topo_d: Vector3 = (nino.get_node("PernaDireita/PernaMesh") as Node3D).global_transform * Vector3(0.0, 0.25, 0.0)
	return base_tronco.distance_to((topo_e + topo_d) * 0.5) / 1.3 - 0.05


func _local(p: Vector3) -> Vector3:
	# Ponto global -> unidades locais do Nino (escala 1,3 removida).
	return _nino().global_transform.affine_inverse() * p


func _aabb_global(no: MeshInstance3D) -> AABB:
	return no.global_transform * no.get_aabb()


func _fundo_pernas() -> float:
	var nino := _nino()
	var f := INF
	for caminho in ["PernaEsquerda/PernaMesh", "PernaEsquerda/SapatoEsquerdo",
			"PernaDireita/PernaMesh", "PernaDireita/SapatoDireito"]:
		f = minf(f, _aabb_global(nino.get_node(caminho) as MeshInstance3D).position.y)
	return f


func _medir(rotulo: String) -> Dictionary:
	var nino := _nino()
	var pe_e := _local((nino.get_node("PernaEsquerda/SapatoEsquerdo") as Node3D).global_position)
	var pe_d := _local((nino.get_node("PernaDireita/SapatoDireito") as Node3D).global_position)
	var cabeca := _local((nino.get_node("CabecaGrupo/Cabeca") as Node3D).global_position)
	var quadril := _local((nino.get_node("CorpoGrupo") as Node3D).global_position)
	var fundo := _fundo_pernas()
	var fundo_tronco := _aabb_global(nino.get_node("CorpoGrupo/Corpo") as MeshInstance3D).position.y
	print(rotulo, ": rot_perna=", snappedf((nino.get_node("PernaEsquerda") as Node3D).rotation.x, 0.001),
		" rot_tronco=", snappedf((nino.get_node("CorpoGrupo") as Node3D).rotation.x, 0.001),
		" pe_local=", pe_e, "/", pe_d, " cabeca_local=", cabeca,
		" quadril_local=", quadril, " fundo_pernas_y=", snappedf(fundo, 0.001),
		" fundo_tronco_y=", snappedf(fundo_tronco, 0.001),
		" excesso=", snappedf(_excesso(), 0.001), " nino_y=", snappedf(nino.position.y, 0.001))
	return {"pe_z": (pe_e.z + pe_d.z) * 0.5, "cabeca_z": cabeca.z,
		"fundo": fundo, "fundo_tronco": fundo_tronco}


func _capturar(nome: String, vista: String) -> void:
	var cam := _main.get_node("Camera3D") as Camera3D
	var nino := _nino()
	if vista == "lado":
		_main.set_process(false)
		cam.size = 4.2
		cam.position = nino.position + Vector3(9.0, 1.6, 0.0)
		cam.look_at(nino.position + Vector3(0.0, 0.9, 0.0), Vector3.UP)
	elif vista == "topo":
		_main.set_process(false)
		cam.size = 4.2
		cam.position = nino.position + Vector3(0.0, 10.0, 0.001)
		cam.look_at(nino.position, Vector3(0.0, 0.0, -1.0))
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_prefixo + "-" + nome + ".png")
	print("captura ", nome, " draw_calls=",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_pernas_deitado.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(15):
		await physics_frame
	var nino := _nino()
	_ok(bool(nino.get("_intro_lying")), "intro: Nino comeca deitado")
	var m := _medir("deitado")
	await _capturar("deitado-jogo", "jogo")
	await _capturar("deitado-lado", "lado")
	await _capturar("deitado-topo", "topo")
	_ok(float(m["cabeca_z"]) < -0.5, "deitado: cabeca para -Z local")
	_ok(float(m["pe_z"]) > 0.3, "deitado: pes para +Z local (oposto a cabeca)")
	_ok(float(m["fundo"]) >= nino.position.y - 0.02, "deitado: pernas sem atravessar o chao")
	_ok(float(m["fundo_tronco"]) >= nino.position.y - 0.02, "deitado: tronco sem atravessar o chao")
	_ok(absf(_excesso()) < 0.02, "deitado: tronco ligado as pernas (excesso < 0,02)")

	# --- LEVANTAR (intro, ~1,5 s) ---
	nino.call("wake_up_slow")
	var max_exc := 0.0
	var min_fundo := INF
	var capturou_meio := false
	var espera := 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
		max_exc = maxf(max_exc, _excesso())
		min_fundo = minf(min_fundo, _fundo_pernas())
		if not capturou_meio and float(nino.get("_lie_amount")) < 0.55:
			capturou_meio = true
			_medir("levantar-meio")
			await _capturar("levantar-meio", "lado")
	for i in range(30):
		await physics_frame
	print("levantar: excesso_max=", snappedf(max_exc, 0.001),
		" fundo_min_pernas_y=", snappedf(min_fundo, 0.001))
	_ok(max_exc < 0.02, "levantar: tronco ligado as pernas")
	_ok(min_fundo >= 0.95, "levantar: pes sem atravessar o chao (fundo >= 0,95)")
	await _capturar("de-pe", "lado")
	_medir("de-pe")

	# --- CAMA: subir, dormir, acordar ao lado ---
	# Cama ficticia no spawn: centro (0,1,3), rot 0 (eixo X do
	# mundo), topo a y=1,22, travesseiro no extremo -X.
	var cama := Vector3(0.0, 1.0, 3.0)
	_ok(bool(nino.call("climb_into_bed", cama, 0.0)), "cama: climb_into_bed aceite")
	espera = 0
	while not bool(nino.get("_sleeping")) and espera < 300:
		await physics_frame
		espera += 1
	for i in range(60):
		await physics_frame
	var ms := _medir("dormir")
	await _capturar("dormir-lado", "lado")
	await _capturar("dormir-topo", "topo")
	# No mundo: cabeca para -X (travesseiro), pes para +X (ponta).
	var pe_mundo := (nino.get_node("PernaEsquerda/SapatoEsquerdo") as Node3D).global_position
	var cab_mundo := (nino.get_node("CabecaGrupo/Cabeca") as Node3D).global_position
	print("dormir mundo: pe_x=", snappedf(pe_mundo.x, 0.001),
		" cabeca_x=", snappedf(cab_mundo.x, 0.001), " nino=", nino.position)
	_ok(cab_mundo.x < cama.x and pe_mundo.x > cama.x,
		"dormir: cabeca no travesseiro (-X), pes para a ponta (+X)")
	_ok(float(ms["fundo"]) >= 1.20, "dormir: pernas sem atravessar o topo da cama (1,22)")
	_ok(absf(_excesso()) < 0.02, "dormir: tronco ligado as pernas")
	nino.call("wake_up_to", Vector3(0.0, 1.0, 5.0))
	espera = 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
	for i in range(30):
		await physics_frame
	_ok(absf(nino.position.y - 1.0) < 0.05, "acordar da cama: de pe no chao")

	# --- Regressao do pivo: agachar/pegar/colocar ---
	nino.call("set_crouch", true)
	for i in range(40):
		await physics_frame
	_ok(absf(_excesso()) < 0.02, "agachar: tronco ligado as pernas")
	nino.call("set_crouch", false)
	for i in range(40):
		await physics_frame
	for metodo in ["play_pickup", "play_place"]:
		nino.call(metodo)
		var mx := 0.0
		espera = 0
		while espera < 200:
			await physics_frame
			espera += 1
			mx = maxf(mx, _excesso())
			if float(nino.get("_pickup_t")) <= 0.0 and float(nino.get("_place_t")) <= 0.0 and espera > 10:
				break
		_ok(mx < 0.02, metodo + ": tronco ligado as pernas (excesso < 0,02)")

	print("auditar_pernas_deitado: erros=", _erros)
	quit(1 if _erros > 0 else 0)
