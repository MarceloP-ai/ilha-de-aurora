extends SceneTree
## Auditoria + capturas do laboratório Livro da Luz.
##
## Prova, na cena real do laboratório (produção instanciada, sem
## ficheiros de produção alterados):
## 1. baseline de draw calls da produção no mesmo enquadramento;
## 2. livro a flutuar sobre o altar e prompt por Area3D;
## 3. sequência completa de coleta por ação "interagir" simulada
##    (braços, voo, abertura/páginas, feixe, toast, ícone no arco);
## 4. desbloqueio exatamente uma vez;
## 5. Luz liga/desliga pegadas e símbolos;
## 6. ordem errada repõe o puzzle; Sol -> Lua -> Estrela resolve;
## 7. missões/calor/save continuam presentes e sem regressão.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_livro_templo.gd
##     -- <flutuando> <voo> <abertura> <feixe> <toast> <revelado> <resolvido>

var _erros := 0
var _capturas: Dictionary = {}
var _etapas_vistas: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 7:
		push_error("uso: auditar_livro_templo.gd -- <flutuando> <voo> <abertura> <feixe> <toast> <revelado> <resolvido>")
		quit(1)
		return
	var nomes := ["flutuando", "voo", "abertura", "feixe", "toast", "revelado", "resolvido"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	await _medir_baseline_producao()

	var packed := load("res://laboratorio_visual/ilha/LivroTemplo.tscn") as PackedScene
	var lab := packed.instantiate() as Node3D
	root.add_child(lab)
	await _esperar_quadros(12)
	await _esperar_fisica(6)

	var ilha := lab.get_node("Ilha") as Node3D
	var nino := ilha.get_node("Nino") as CharacterBody3D
	var livro := lab.get_node("LivroDaLuz") as Node3D
	_verificar(ilha.get_node_or_null("Setor") != null, "setor integrado presente")
	_verificar(ilha.get_node_or_null("Missoes") != null, "missoes presentes")
	_verificar(ilha.get_node_or_null("CalorNoite") != null, "calor presente")
	_verificar(ilha.get_node_or_null("GuardarJogo") != null, "save presente")
	var missoes := ilha.get_node("Missoes")
	var calor := ilha.get_node("CalorNoite")
	var passo_missao_antes := int(missoes.call("get_step_index"))
	var calor_antes := float(calor.call("get_warmth"))
	print("auditar_livro: missoes passo=", passo_missao_antes, " calor=", calor_antes)

	# Livro a flutuar: posição sobre o altar e movimento entre quadros.
	var y1 := livro.position.y
	var rot1 := livro.rotation.y
	await create_timer(0.7).timeout
	await _esperar_quadros(4)
	_verificar(absf(livro.position.x - 49.0) < 0.05 and absf(livro.position.z - 2.0) < 0.05, "livro sobre o altar global (49, 2)")
	_verificar(absf(livro.position.y - y1) > 0.004 or absf(livro.rotation.y - rot1) > 0.05, "livro flutua/roda")
	_verificar(bool(lab.call("area_livro_ativa")), "Area3D do livro detetou o Nino")
	_verificar(String(lab.call("alvo_prompt")) == "livro", "prompt do livro ativo")
	_imprimir_dc("laboratorio antes da coleta")
	_gravar("flutuando")

	lab.connect("etapa_coleta", _ao_etapa_coleta)
	_simular_interagir()
	var espera := 0
	while not _etapas_vistas.has("fim") and espera < 1800:
		await process_frame
		espera += 1
	_verificar(_etapas_vistas.has("bracos"), "etapa bracos levantados")
	_verificar(_etapas_vistas.has("voo"), "etapa voo do livro")
	_verificar(_etapas_vistas.has("abertura"), "etapa abertura/paginas")
	_verificar(_etapas_vistas.has("feixe"), "etapa feixe de luz")
	_verificar(_etapas_vistas.has("toast"), "etapa toast/icone")
	_verificar(bool(lab.call("habilidade_desbloqueada")), "habilidade desbloqueada")
	_verificar(int(lab.call("numero_desbloqueios")) == 1, "desbloqueio exatamente uma vez")
	_verificar(bool(lab.call("botao_luz_visivel")), "icone da Luz visivel no arco")
	_verificar(ilha.is_physics_processing(), "movimento devolvido apos coleta")
	_imprimir_dc("laboratorio apos desbloqueio")

	# Repetir a interação junto ao livro não desbloqueia outra vez;
	# neste estado o prompt passa a ser revelar as pegadas.
	await _esperar_quadros(5)
	_verificar(String(lab.call("alvo_prompt")) == "luz", "prompt passa a revelar pegadas")
	lab.call("alternar_luz", true)
	await create_timer(1.45).timeout
	await _esperar_quadros(5)
	_verificar(bool(lab.call("luz_ativa")), "Luz ativa")
	_verificar(bool(lab.call("pegadas_visiveis")), "pegadas reveladas")
	_imprimir_dc("laboratorio pegadas reveladas")
	_gravar("revelado")

	# Desligar e religar prova o interruptor da habilidade.
	lab.call("alternar_luz", false)
	await create_timer(0.55).timeout
	await _esperar_quadros(5)
	_verificar(not bool(lab.call("pegadas_visiveis")), "Luz desligada esconde pegadas")
	lab.call("alternar_luz", true)
	await create_timer(1.45).timeout
	await _esperar_quadros(5)
	_verificar(bool(lab.call("pegadas_visiveis")), "Luz religada mostra pegadas")

	# Ordem errada primeiro: Lua antes do Sol repõe o puzzle.
	await _ir_para(nino, Vector3(50.3, 1.0, 1.95))
	_verificar(String(lab.call("alvo_prompt")) == "tocha", "prompt da tocha Lua")
	_simular_interagir()
	await create_timer(0.35).timeout
	await _esperar_quadros(4)
	_verificar(int(lab.call("passo_puzzle")) == 0, "ordem errada repoe passo")
	_verificar(not bool(lab.call("tocha_acesa", 1)), "ordem errada nao acende Lua")

	# Ordem certa: Sol -> Lua -> Estrela.
	await _ir_para(nino, Vector3(47.7, 1.0, 1.95))
	_simular_interagir()
	await create_timer(0.65).timeout
	await _esperar_quadros(4)
	_verificar(bool(lab.call("tocha_acesa", 0)) and int(lab.call("passo_puzzle")) == 1, "Sol aceso, passo 1/3")
	await _ir_para(nino, Vector3(50.3, 1.0, 1.95))
	_simular_interagir()
	await create_timer(0.65).timeout
	await _esperar_quadros(4)
	_verificar(bool(lab.call("tocha_acesa", 1)) and int(lab.call("passo_puzzle")) == 2, "Lua acesa, passo 2/3")
	await _ir_para(nino, Vector3(48.65, 1.0, -0.15))
	_simular_interagir()
	await create_timer(1.15).timeout
	await _esperar_quadros(5)
	_verificar(bool(lab.call("tocha_acesa", 2)), "Estrela acesa")
	_verificar(bool(lab.call("puzzle_resolvido")), "puzzle resolvido")
	_verificar(not (lab.get_node("BarreiraLuzCaverna") as MeshInstance3D).visible, "barreira dissolvida")
	_imprimir_dc("laboratorio puzzle resolvido")
	_gravar("resolvido")

	# Sem regressão nos sistemas de produção dentro da cena do lab.
	_verificar(int(missoes.call("get_step_index")) == passo_missao_antes, "missoes sem regressao")
	_verificar(absf(float(calor.call("get_warmth")) - calor_antes) < 0.01, "calor sem regressao")
	var save := ilha.get_node("GuardarJogo")
	_verificar(save.has_method("has_save") and save.has_method("save_game") and save.has_method("load_game"), "API de save intacta (sem gravar na auditoria)")
	_verificar(int(lab.call("numero_desbloqueios")) == 1, "continua um so desbloqueio no fim")

	print("auditar_livro: etapas=", _etapas_vistas, " erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _medir_baseline_producao() -> void:
	# Mesmo enquadramento, sem overlay do laboratório: Nino junto ao
	# altar, câmara do jogo, dia. Serve de "antes" honesto.
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	await _esperar_quadros(10)
	var nino := inst.get_node("Nino") as CharacterBody3D
	var camara := inst.get_node("Camera3D") as Camera3D
	var ciclo := inst.get_node_or_null("CicloDiaNoite")
	if ciclo != null and ciclo.has_method("set_time_of_day"):
		ciclo.call("set_time_of_day", 10.0)
	var offset := camara.position - nino.position
	nino.position = Vector3(49.0, 1.0, 4.6)
	nino.rotation = Vector3(0.0, PI, 0.0)
	nino.velocity = Vector3.ZERO
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.set("_sleeping", false)
	nino.set("_lie_amount", 0.0)
	for nome in ["CorpoGrupo", "CabecaGrupo", "PernaEsquerda", "PernaDireita", "BracoEsquerdo", "BracoDireito"]:
		var parte := nino.get_node_or_null(nome) as Node3D
		if parte != null:
			parte.rotation = Vector3.ZERO
	camara.position = nino.position + offset
	camara.look_at(nino.position, Vector3.UP)
	await _esperar_quadros(8)
	_imprimir_dc("baseline producao no altar (sem overlay)")
	root.remove_child(inst)
	inst.queue_free()
	await _esperar_quadros(6)


func _esperar_quadros(n: int) -> void:
	for i in range(n):
		await process_frame


func _esperar_fisica(n: int) -> void:
	for i in range(n):
		await physics_frame


func _ao_etapa_coleta(nome: String) -> void:
	_etapas_vistas.append(nome)
	print("auditar_livro: etapa ", nome)
	if nome in ["voo", "abertura", "feixe", "toast"]:
		_gravar(nome)


func _ir_para(nino: CharacterBody3D, pos: Vector3) -> void:
	nino.position = pos
	nino.velocity = Vector3.ZERO
	await _esperar_fisica(6)
	await _esperar_quadros(5)


func _simular_interagir() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interagir"
	ev.pressed = true
	Input.parse_input_event(ev)
	var ev_soltar := InputEventAction.new()
	ev_soltar.action = &"interagir"
	ev_soltar.pressed = false
	Input.parse_input_event(ev_soltar)


func _verificar(condicao: bool, nome: String) -> void:
	if condicao:
		print("OK: ", nome)
	else:
		_erros += 1
		print("FALHA: ", nome)


func _imprimir_dc(plano: String) -> void:
	var rs := RenderingServer
	print("auditar_livro: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(nome: String) -> void:
	var saida := String(_capturas[nome])
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("auditar_livro: captura ", nome, " -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	if err != OK or img.get_width() != 1280 or img.get_height() != 720:
		_erros += 1
		print("FALHA: captura ", nome, " invalida")
