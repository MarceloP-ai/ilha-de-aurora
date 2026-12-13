extends SceneTree
## Auditoria do novo visual do Nino EM PRODUÇÃO (main.tscn real):
## expressão determinada, mochila sempre nas costas, caixas
## fundidas por pivô/cor, e todas as poses pela API real — intro
## deitado/levantar, andar, pular, agachar, pegar, colocar,
## braços do livro, tocha + ferramenta nas duas mãos, dormir na
## cama, Mochila (pedestal + equipado). Capturas spawn dia/noite,
## Mochila, ruínas e a dormir. Missões 0->5 e rota das ruínas
## ficam nas sondas próprias (coleta/ruínas produção).
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_nino_visual_producao.gd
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


func _nino() -> CharacterBody3D:
	return _main.get_node("Nino") as CharacterBody3D


func _capturar(sufixo: String) -> void:
	for i in range(3):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _esperar(quadros: int) -> void:
	for i in range(quadros):
		await physics_frame


func _contar(n: Node, tipo: String) -> int:
	var total := 0
	if tipo == "multi" and n is MultiMeshInstance3D and (n as MultiMeshInstance3D).visible:
		total += 1
	if tipo == "mesh" and n is MeshInstance3D and (n as MeshInstance3D).visible:
		total += 1
	if tipo == "instancias" and n is MultiMeshInstance3D:
		total += (n as MultiMeshInstance3D).multimesh.instance_count
	for f in n.get_children():
		total += _contar(f, tipo)
	return total


func _aabb(n: Node) -> AABB:
	var caixa := AABB()
	var primeiro := true
	if n is GeometryInstance3D and (n as GeometryInstance3D).visible:
		var gi := n as GeometryInstance3D
		var local := gi.get_aabb()
		if gi is MultiMeshInstance3D:
			local = gi.custom_aabb
		if local.size != Vector3.ZERO:
			caixa = gi.global_transform * local
			primeiro = false
	for f in n.get_children():
		var sub := _aabb(f)
		if sub.size != Vector3.ZERO:
			caixa = sub if primeiro else caixa.merge(sub)
			primeiro = false
	return caixa


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_nino_visual_producao.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate() as Node3D
	root.add_child(_main)
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 16
	for i in range(25):
		await process_frame
	var nino := _nino()
	var dia: Node = _main.get_node("CicloDiaNoite")
	dia.call("set_time_of_day", 10.0)
	await _esperar(10)

	# Visual aplicado e fundido.
	_ok(nino.has_meta("nino_visual_aplicado"), "visual aplicado no _ready")
	var grupos := _contar(nino, "multi")
	var caixas := _contar(nino, "instancias")
	var malhas := _contar(nino, "mesh")
	print("GRUPOS multi=", grupos, " caixas=", caixas, " malhas_visiveis=", malhas)
	_ok(caixas >= 65, "caixas do visual >= 65")
	_ok(grupos > 0 and grupos <= 40, "grupos fundidos <= 40")
	_ok(not (nino.get_node("CorpoGrupo/Corpo") as MeshInstance3D).visible,
		"malha antiga do tronco escondida")
	# Expressão determinada: sobrancelhas inclinadas, sem bochechas.
	var sob_e := nino.get_node("CabecaGrupo/SobrancelhaEsquerda") as MeshInstance3D
	var sob_d := nino.get_node("CabecaGrupo/SobrancelhaDireita") as MeshInstance3D
	_ok(sob_e.rotation.z < -0.2 and sob_d.rotation.z > 0.2,
		"sobrancelhas determinadas inclinadas")
	_ok(not (nino.get_node("CabecaGrupo/BochechaEsquerda") as MeshInstance3D).visible,
		"sem bochechas")

	# Intro: deitado na areia, depois levantar.
	_ok(bool(nino.call("is_lying")), "intro deitado")
	await _capturar("spawn-dia-deitado")
	Input.action_press("move_right")
	await _esperar(20)
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 400:
		await physics_frame
		espera += 1
	_ok(not bool(nino.call("is_lying")), "levantou da intro")
	await _esperar(30)
	var altura := _aabb(nino).size.y
	print("ALTURA mundo=", altura)
	_ok(altura > 2.3 and altura < 2.7, "altura ~2,50 m")
	_ok(_aabb(nino).position.y > 0.85, "pes no chao do spawn")
	print("DRAW_CALLS spawn_dia=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _capturar("spawn-dia")

	# Andar / pular / agachar pela API real.
	var pos0 := nino.position
	Input.action_press("move_right")
	await _esperar(50)
	Input.action_release("move_right")
	_ok(nino.position.x > pos0.x + 0.5, "andar desloca")
	_ok(absf(float(nino.call("get_rotacao_perna_esquerda"))) > 0.03
		or absf(float(nino.call("get_rotacao_perna_direita"))) > 0.03,
		"andar anima pernas")
	await _esperar(40)
	nino.call("try_jump")
	var subiu := false
	for i in range(60):
		await physics_frame
		if nino.position.y > 1.5:
			subiu = true
			break
	_ok(subiu, "pular sobe")
	await _esperar(80)
	nino.call("set_crouch", true)
	await _esperar(50)
	_ok((nino.get_node("CorpoGrupo") as Node3D).position.y < 0.4, "agachar baixa")
	nino.call("set_crouch", false)
	await _esperar(50)

	# Pegar / colocar.
	nino.call("play_pickup")
	await _esperar(5)
	_ok(float(nino.get("_pickup_t")) > 0.0, "pegar em curso")
	await _esperar(80)
	nino.call("play_place")
	await _esperar(5)
	_ok(bool(nino.call("is_busy")), "colocar em curso")
	await _esperar(110)

	# Braços do livro.
	_ok(bool(nino.call("begin_book_pickup", 0.0)), "livro: comeca coleta")
	nino.call("set_book_arms", 1.0)
	await _esperar(50)
	_ok(absf(float(nino.call("get_rotacao_braco_direito")) + 1.18) < 0.3,
		"livro: bracos levantados")
	_ok(float(nino.call("get_book_amount")) > 0.7, "livro: amount sobe")
	nino.call("end_book_pickup")
	await _esperar(50)

	# Tocha + ferramenta nas duas mãos (craft/equip reais).
	var rec: Node = _main.get_node("Recursos")
	var fer: Node = _main.get_node("Ferramentas")
	rec.call("debug_set_inventory", {"madeira": 9, "pedra": 9, "folhas": 9,
		"sucata": 3, "minerio": 1})
	rec.call("debug_set_torch", true)
	await _esperar(40)
	_ok(absf(float(nino.call("get_rotacao_braco_direito")) + 1.0) < 0.3,
		"tocha na mao direita levantada")
	_ok(bool(fer.call("craft_tool", "machado")), "machado criado")
	_ok(bool(fer.call("equip", "machado")), "machado equipado")
	await _esperar(50)
	_ok(absf(float(nino.call("get_rotacao_braco_direito")) + 1.0) < 0.3,
		"ferramenta na mao direita levantada")
	_ok(absf(float(nino.call("get_rotacao_braco_esquerdo")) + 1.0) < 0.3,
		"tocha passa para a mao esquerda levantada")

	# Mochila: pedestal com o novo visual + equipado.
	var inv: Node = _main.get_node("Inventario")
	_ok(bool(inv.call("open_inventory", "inventario")), "Mochila abre")
	await _esperar(40)
	var vp_nino: Node3D = inv.get("_vp_nino")
	_ok(vp_nino != null and vp_nino.has_meta("nino_visual_aplicado"),
		"pedestal com novo visual")
	_ok(_contar(vp_nino, "instancias") >= 65, "pedestal com caixas do visual")
	await _capturar("mochila")
	inv.call("close_inventory") if inv.has_method("close_inventory") else inv.call("toggle_inventory")
	await _esperar(30)

	# Noite no spawn.
	dia.call("set_time_of_day", 22.0)
	await _esperar(40)
	print("DRAW_CALLS spawn_noite=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _capturar("spawn-noite")
	dia.call("set_time_of_day", 10.0)

	# Ruínas: teleportar para a praça (rota completa na sonda própria).
	nino.position = Vector3(43.0, 1.0, 1.5)
	nino.velocity = Vector3.ZERO
	await _esperar(50)
	_ok(nino.position.x > 40.0, "Nino nas ruinas")
	await _capturar("ruinas")

	# Dormir na cama (cama real colocada + climb_into_bed).
	nino.position = Vector3(2.0, 1.0, 6.0)
	nino.velocity = Vector3.ZERO
	await _esperar(30)
	var cama: Node3D = rec.call("add_bed_at", Vector3(3.5, 1.0, 6.0), 0.0)
	_ok(cama != null, "cama colocada")
	_ok(bool(nino.call("climb_into_bed", Vector3(3.5, 1.0, 6.0), 0.0)),
		"deitar na cama")
	await _esperar(120)
	_ok(bool(nino.call("is_sleeping")) or bool(nino.call("is_lying")),
		"a dormir/deitado na cama")
	dia.call("set_time_of_day", 23.0)
	await _esperar(30)
	await _capturar("dormir")
	nino.call("wake_up_slow")
	await _esperar(140)
	_ok(not bool(nino.call("is_lying")), "acordou da cama")

	print("auditar_nino_visual_producao: erros=", _erros)
	quit(1 if _erros > 0 else 0)
