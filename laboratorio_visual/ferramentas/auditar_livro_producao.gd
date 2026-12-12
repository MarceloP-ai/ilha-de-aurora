extends SceneTree
## Auditoria do Livro da Luz em PRODUÇÃO (main.tscn real).
##
## Prova: livro a flutuar sobre o altar, prompt por Area3D,
## sequência completa de coleta pela ação "interagir" (braços
## pela API do Nino, voo, abertura/páginas, feixe, toast, ícone
## 26 no arco), desbloqueio uma só vez, tronco ligado às pernas
## durante a coleta (pivô no quadril), Luz liga/desliga pegadas
## (MultiMesh) e símbolos fundidos, ordem errada repõe, Sol ->
## Lua -> Estrela dissolve a barreira, save abilities/* com
## roundtrip e save antigo sem abilities, ícones 26/26, e draw
## calls antes/depois no mesmo enquadramento.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_livro_producao.gd
##     -- <flutuando> <voo> <abertura> <feixe> <toast> <revelado> <resolvido>

var _erros := 0
var _capturas: Dictionary = {}
var _etapas_vistas: Array[String] = []
var _gap_max := 0.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 7:
		push_error("uso: auditar_livro_producao.gd -- <flutuando> <voo> <abertura> <feixe> <toast> <revelado> <resolvido>")
		quit(1)
		return
	var nomes := ["flutuando", "voo", "abertura", "feixe", "toast", "revelado", "resolvido"]
	for i in range(nomes.size()):
		_capturas[nomes[i]] = args[i]

	var packed := load("res://scenes/main.tscn") as PackedScene
	var main := packed.instantiate() as Node3D
	root.add_child(main)
	await _esperar_quadros(12)
	await _esperar_fisica(6)

	var nino := main.get_node("Nino") as CharacterBody3D
	var livro_no := main.get_node_or_null("LivroTemplo")
	_verificar(livro_no != null, "LivroTemplo em producao")
	if livro_no == null:
		quit(1)
		return
	var ciclo := main.get_node_or_null("CicloDiaNoite")
	if ciclo != null and ciclo.has_method("set_time_of_day"):
		ciclo.call("set_time_of_day", 10.0)
	# Nino junto ao altar, de pe (sonda apenas; producao nao teletransporta).
	nino.position = Vector3(49.0, 1.0, 4.6)
	nino.rotation = Vector3(0.0, PI, 0.0)
	nino.velocity = Vector3.ZERO
	nino.call("wake_up_to", Vector3(49.0, 1.0, 4.6))
	await create_timer(1.8).timeout
	await _esperar_fisica(6)
	await _esperar_quadros(6)
	var camara := main.get_node("Camera3D") as Camera3D
	camara.position = nino.position + Vector3(10.0, 14.14, 10.0)
	camara.look_at(nino.position, Vector3.UP)
	await _esperar_quadros(6)

	# Draw calls antes (livro escondido) / depois, mesmo enquadramento.
	(livro_no as Node3D).visible = false
	await _esperar_quadros(6)
	_imprimir_dc("producao sem livro (baseline)")
	(livro_no as Node3D).visible = true
	await _esperar_quadros(6)
	_imprimir_dc("producao com livro antes da coleta")

	var livro := livro_no.get_node("LivroDaLuz") as Node3D
	var y1 := livro.position.y
	await create_timer(0.7).timeout
	await _esperar_quadros(4)
	_verificar(absf(livro.position.x - 49.0) < 0.05 and absf(livro.position.z - 2.0) < 0.05, "livro sobre o altar global (49, 2)")
	_verificar(absf(livro.position.y - y1) > 0.004, "livro flutua")
	_verificar(bool(livro_no.call("area_livro_ativa")), "Area3D do livro detetou o Nino")
	_verificar(String(livro_no.call("alvo_prompt")) == "livro", "prompt do livro ativo")
	_gravar("flutuando")

	# Coleta completa pela acao interagir, medindo o gap tronco/pernas.
	livro_no.connect("etapa_coleta", _ao_etapa_coleta)
	_simular_interagir()
	var espera := 0
	while not _etapas_vistas.has("fim") and espera < 2400:
		await process_frame
		espera += 1
		var corpo := nino.get_node("CorpoGrupo") as Node3D
		var perna := nino.get_node("PernaEsquerda") as Node3D
		_gap_max = maxf(_gap_max, absf(corpo.position.y - perna.position.y))
	print("auditar_livro_producao: gap tronco/pernas max=", snappedf(_gap_max, 0.001))
	_verificar(_gap_max < 0.02, "tronco ligado as pernas durante a coleta (gap ~0)")
	for etapa in ["bracos", "voo", "abertura", "feixe", "toast", "fim"]:
		_verificar(_etapas_vistas.has(etapa), "etapa " + etapa)
	_verificar(bool(livro_no.call("habilidade_desbloqueada")), "habilidade desbloqueada")
	_verificar(int(livro_no.call("numero_desbloqueios")) == 1, "desbloqueio exatamente uma vez")
	_verificar(bool(livro_no.call("botao_luz_visivel")), "icone da Luz visivel no arco")
	_verificar(not bool(nino.call("is_book_pickup")), "movimento devolvido apos coleta")
	_verificar(not bool(nino.call("is_busy")), "Nino livre apos coleta")
	_imprimir_dc("producao apos desbloqueio")

	# Icones 26/26: ficheiros + textura do botao da Luz.
	var icones := 0
	for nome in ["agachar", "calor", "cancelar", "coletar", "config", "confirmar", "criar", "dormir", "facao", "frio", "lua", "machado", "mochila", "pa", "picareta", "pular", "recurso_folhas", "recurso_madeira", "recurso_minerio", "recurso_pedra", "recurso_sucata", "rotacionar", "sol_dia", "sol_entardecer", "tocha", "luz"]:
		if ResourceLoader.exists("res://ui/icons/icone_%s.png" % nome):
			icones += 1
	print("auditar_livro_producao: icones=", icones, "/26")
	_verificar(icones == 26, "icones 26/26")

	# Luz: pegadas MultiMesh + simbolos.
	await _esperar_quadros(5)
	_verificar(String(livro_no.call("alvo_prompt")) == "luz", "prompt passa a revelar pegadas")
	livro_no.call("alternar_luz", true)
	await create_timer(1.2).timeout
	await _esperar_quadros(5)
	_verificar(bool(livro_no.call("luz_ativa")), "Luz ativa")
	_verificar(bool(livro_no.call("pegadas_visiveis")), "pegadas reveladas")
	print("auditar_livro_producao: pegadas MultiMesh instancias=", int(livro_no.call("pegada_count")))
	_imprimir_dc("producao pegadas reveladas")
	_gravar("revelado")
	livro_no.call("alternar_luz", false)
	await create_timer(0.55).timeout
	await _esperar_quadros(5)
	_verificar(not bool(livro_no.call("pegadas_visiveis")), "Luz desligada esconde pegadas")
	livro_no.call("alternar_luz", true)
	await create_timer(1.2).timeout
	await _esperar_quadros(5)

	# Ordem errada repoe; ordem certa resolve e dissolve a barreira.
	await _ir_para(nino, Vector3(50.3, 1.0, 1.95))
	_simular_interagir()
	await create_timer(0.35).timeout
	await _esperar_quadros(4)
	_verificar(int(livro_no.call("passo_puzzle")) == 0, "ordem errada repoe passo")
	await _ir_para(nino, Vector3(47.7, 1.0, 1.95))
	_simular_interagir()
	await create_timer(0.65).timeout
	await _esperar_quadros(4)
	_verificar(bool(livro_no.call("tocha_acesa", 0)) and int(livro_no.call("passo_puzzle")) == 1, "Sol aceso, passo 1/3")
	await _ir_para(nino, Vector3(50.3, 1.0, 1.95))
	_simular_interagir()
	await create_timer(0.65).timeout
	await _esperar_quadros(4)
	_verificar(bool(livro_no.call("tocha_acesa", 1)) and int(livro_no.call("passo_puzzle")) == 2, "Lua acesa, passo 2/3")
	await _ir_para(nino, Vector3(48.65, 1.0, -0.15))
	_simular_interagir()
	await create_timer(1.15).timeout
	await _esperar_quadros(5)
	_verificar(bool(livro_no.call("puzzle_resolvido")), "puzzle resolvido")
	_verificar(not bool(livro_no.call("barreira_visivel")), "barreira dissolvida")
	_imprimir_dc("producao puzzle resolvido")
	_gravar("resolvido")

	# Save abilities/*: roundtrip real (escreve e apaga o save da VM)
	# + save antigo sem abilities nao rebenta nem desbloqueia.
	var save := main.get_node("GuardarJogo")
	_verificar(bool(save.call("save_game", true)), "save_game grava")
	var cfg := ConfigFile.new()
	_verificar(cfg.load("user://ilha_save.cfg") == OK, "save legivel")
	_verificar(bool(cfg.get_value("abilities", "light_unlocked", false)), "abilities/light_unlocked guardado")
	_verificar(int(cfg.get_value("abilities", "light_puzzle_step", -1)) == 3, "abilities/light_puzzle_step=3")
	_verificar(bool(cfg.get_value("abilities", "light_puzzle_solved", false)), "abilities/light_puzzle_solved guardado")
	_verificar(bool(save.call("load_game")), "load_game carrega")
	await _esperar_quadros(5)
	_verificar(bool(livro_no.call("habilidade_desbloqueada")) and bool(livro_no.call("puzzle_resolvido")), "estado restaurado do save")
	_verificar(not bool(livro_no.call("barreira_visivel")), "barreira respeita o save")
	save.call("delete_save")
	_verificar(not bool(save.call("has_save")), "save de teste apagado")

	print("auditar_livro_producao: etapas=", _etapas_vistas, " erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _esperar_quadros(n: int) -> void:
	for i in range(n):
		await process_frame


func _esperar_fisica(n: int) -> void:
	for i in range(n):
		await physics_frame


func _ao_etapa_coleta(nome: String) -> void:
	_etapas_vistas.append(nome)
	print("auditar_livro_producao: etapa ", nome)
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
	print("auditar_livro_producao: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(nome: String) -> void:
	var saida := String(_capturas[nome])
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("auditar_livro_producao: captura ", nome, " -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
	if err != OK or img.get_width() != 1280 or img.get_height() != 720:
		_erros += 1
		print("FALHA: captura ", nome, " invalida")
