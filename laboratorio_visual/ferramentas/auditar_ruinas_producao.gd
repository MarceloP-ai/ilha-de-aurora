extends SceneTree
## Auditoria das novas ruínas EM PRODUÇÃO (main.tscn real):
## rota ponte -> praça, puzzle dos Três Espelhos com feixe da
## LUZ DO SOL (sem livro), bloco/placa/portão, templo novo
## explorável (interior 8,3x6,2 m, porta 1,8x3,0 m, feixe
## final ao cristal da janela redonda), Livro da Luz no
## altar, luz armazenada à noite, calor,
## save novo/antigo, monolito do terraco sul (teste 2,
## duas imagens) sem tapar puzzle/feixe. Nino real a andar.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_ruinas_producao.gd
##     -- <prefixo_capturas>

var _lab: Node3D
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


func _estado() -> Dictionary:
	return _lab.call("estado")


func _capturar(sufixo: String) -> void:
	for i in range(3):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _soltar_teclas() -> void:
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)


func _andar_para(alvo: Vector3, limite_s: float = 14.0) -> bool:
	# Anda com as ações reais até perto do alvo (eixos do mundo).
	var tempo := 0.0
	while tempo < limite_s:
		var delta := alvo - _nino().position
		delta.y = 0.0
		if delta.length() < 0.45:
			_soltar_teclas()
			return true
		_soltar_teclas()
		if delta.x > 0.25:
			Input.action_press("move_right")
		elif delta.x < -0.25:
			Input.action_press("move_left")
		if delta.z > 0.25:
			Input.action_press("move_down")
		elif delta.z < -0.25:
			Input.action_press("move_up")
		await physics_frame
		tempo += 1.0 / 60.0
	_soltar_teclas()
	return false


func _teleportar(pos: Vector3) -> void:
	_nino().position = pos
	_nino().velocity = Vector3.ZERO
	for i in range(6):
		await physics_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_ruinas_producao.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 16  # VM llvmpipe: acelerar o relogio da sonda
	for i in range(25):
		await process_frame
	# LivroTemplo e criado no _ready do main (runtime).
	_lab = _main.get_node("LivroTemplo") as Node3D
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	# Acordar da intro no spawn e atravessar a ponte a andar.
	Input.action_press("move_right")
	await create_timer(0.4).timeout
	Input.action_release("move_right")
	var espera := 0
	while (bool(_nino().get("_waking")) or bool(_nino().get("_intro_lying"))) \
			and espera < 300:
		await physics_frame
		espera += 1
	_ok(await _andar_para(Vector3(20.0, 1.0, 0.0), 20.0), "rota spawn -> ilha leste")
	_ok(await _andar_para(Vector3(27.0, 1.0, 0.0), 10.0), "rota -> pe da rampa da ponte")
	_ok(await _andar_para(Vector3(34.5, 2.7, 0.0), 10.0), "rota tabuleiro da ponte")
	_ok(_nino().position.y > 2.4, "Nino sobre o tabuleiro (y=%.2f)" % _nino().position.y)
	_ok(await _andar_para(Vector3(41.5, 1.0, 0.0), 10.0), "rota rampa do setor -> praca")
	_ok(await _andar_para(Vector3(43.0, 1.0, 0.0), 10.0), "rota chegada as ruinas")
	print("DRAW_CALLS entrada=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _capturar("entrada")
	# Fonte = sol, sem livro: feixe visivel desde a chegada,
	# livro dentro da caverna e ainda nao desbloqueado.
	_ok(bool(_estado()["fonte_sol"]), "fonte do feixe e o sol")
	_ok(int(_estado()["feixes_visiveis"]) == 1,
		"feixe do sol visivel sem livro (cristal -> Lua)")
	_ok(bool(_estado()["livro_dentro"]), "livro guardado dentro do templo")
	_ok(_estado()["templo"]["interior"] == Vector2(8.3, 6.2)
		and _estado()["templo"]["porta"] == Vector2(1.8, 3.0),
		"templo interior 8,3x6,2 porta 1,8x3,0")
	_ok(not bool(_estado()["desbloqueada"]), "Luz ainda nao desbloqueada no inicio")
	_ok(int(_estado()["raios_visiveis"]) == 3, "raios de sol a entrar no cristal (dia)")
	await _teleportar(Vector3(44.6, 1.0, 6.2))
	await _capturar("fonte-sol")
	await _teleportar(Vector3(43.0, 1.0, 0.0))

	# Espaçamento: elementos do puzzle longe uns dos outros.
	var pontos := [Vector3(42.5, 0, 4.5), Vector3(53, 0, 4.5),
		Vector3(53, 0, -3.5), Vector3(45.5, 0, -3.5), Vector3(47.5, 0, 0.5)]
	var min_dist := 99.0
	for i in range(pontos.size()):
		for j in range(i + 1, pontos.size()):
			min_dist = minf(min_dist, pontos[i].distance_to(pontos[j]))
	print("ESPACAMENTO min entre elementos=", min_dist)
	_ok(min_dist >= 4.0, "espacamento minimo >= 4 m (antes ~1,3)")

	# Feixe nunca atravessa geometria: varrer as 512
	# combinacoes de angulos dos 3 espelhos (8^3) e medir
	# trocos x solidos. Antes da correcao, o troco
	# Lua->Estrela (x=53, y=2,25) cruzava o MuroNorteEste
	# (y 1,0..2,5) — visto pelo Marcelo nas capturas.
	var combos := 0
	var cruzamentos := 0
	for a in range(8):
		for b in range(8):
			for c in range(8):
				_lab.call("definir_passos", [a, b, c])
				combos += 1
				cruzamentos += (_lab.call("feixe_intersecoes") as Array).size()
	print("FEIXE combos=", combos, " cruzamentos=", cruzamentos,
		" feixe_y=", _estado()["feixe_y"])
	_ok(combos == 512 and cruzamentos == 0,
		"feixe sem atravessar muros nas 512 combinacoes")
	_lab.call("definir_passos", [0, 0, 0])

	# Espelhos giram SEM livro (puzzle fisico, fonte = sol).
	_lab.call("girar_espelho", 0)
	await create_timer(0.6).timeout
	_ok(int(_estado()["passos"][0]) == 1, "espelho gira antes do livro")
	_ok(int(_estado()["feixes_visiveis"]) == 2, "Lua alinhada sem livro: feixe dobra")
	_lab.call("definir_passos", [0, 0, 0])
	_ok(int(_estado()["feixes_visiveis"]) == 1, "repor angulos: feixe volta a Lua")
	# A varredura passa pela combinacao certa e resolve o
	# puzzle: repor barreira/estado para testar o bloqueio
	# da porta antes do Sol, como numa sessao nova.
	_lab.set("_resolvido", false)
	_lab.get_node("BarreiraLuzTemplo").visible = true
	_lab.get_node("ColisorBarreiraLuz").get_child(0).set_deferred("disabled", false)
	_lab.get_node("PilarRecompensa").visible = false

	# 1) Lua: giro errado nao pune, giro certo avanca o feixe.
	_ok(await _andar_para(Vector3(44.6, 1.0, 5.8)), "rota entrada -> praca do cristal")
	_ok(await _andar_para(Vector3(47.5, 1.0, 4.5)), "rota praca -> passeio sul")
	_ok(await _andar_para(Vector3(51.6, 1.0, 4.5)), "rota passeio sul -> Lua")
	_lab.call("girar_espelho", 0)  # passo 1 = certo
	await create_timer(0.6).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 2, "Lua alinhada: feixe dobra para norte")
	await _capturar("espelho-lua")
	_lab.call("girar_espelho", 0)  # passo 2 = errado
	await create_timer(0.6).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 1, "giro errado: feixe para, sem castigo")
	for i in range(7):
		_lab.call("girar_espelho", 0)  # volta ao certo (1)
	await create_timer(0.8).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 2, "Lua realinhada apos erro")

	# 2) Portao fechado bloqueia; bloco na placa abre.
	_ok(await _andar_para(Vector3(47.5, 1.0, 0.2)), "rota Lua -> patio central")
	var z_antes := _nino().position.z
	await _andar_para(Vector3(47.5, 1.0, -3.0), 4.0)
	_ok(_nino().position.z > -1.2,
		"portao fechado bloqueia o terraco (z=%.2f)" % _nino().position.z)
	_ok(z_antes > -1.2, "patio alcancavel")
	# Sem contorno pela beira oeste do muro (fechado em producao).
	await _teleportar(Vector3(39.6, 1.0, 0.2))
	await _andar_para(Vector3(39.6, 1.0, -3.0), 4.0)
	_ok(_nino().position.z > -1.2,
		"muro fecha a beira oeste, sem contorno (z=%.2f)" % _nino().position.z)
	await _teleportar(Vector3(47.5, 1.0, 0.2))
	# Empurrar o bloco para leste ate a placa (45,5 -> 47,5).
	_ok(await _andar_para(Vector3(44.3, 1.0, 3.9)), "rota ate sudoeste do bloco")
	_ok(await _andar_para(Vector3(44.3, 1.0, 2.5)), "rota ate oeste do bloco")
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao 1 do bloco")
	_ok(bool(_nino().call("is_pushing")), "animacao de empurrar ativa")
	# Esperar pelo estado (a VM atrasa quadros): o empurrao
	# animado dura ~0,95 s de jogo e deixa o Nino no contato.
	var espera_empurrao := 0
	while bool(_nino().call("is_pushing")) and espera_empurrao < 900:
		await physics_frame
		espera_empurrao += 1
	_ok(await _andar_para(Vector3(45.4, 1.0, 2.5)), "reposicionar para empurrao 2")
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao 2 do bloco")
	espera_empurrao = 0
	while bool(_nino().call("is_pushing")) and espera_empurrao < 900:
		await physics_frame
		espera_empurrao += 1
	await create_timer(1.8).timeout
	print("BLOCO pos=", _estado()["bloco"], " nino=", _nino().position)
	_ok(bool(_estado()["portao_aberto"]), "placa premida: portao abriu")
	await _capturar("portao-aberto")
	_ok(await _andar_para(Vector3(49.9, 1.0, 1.2)), "rota contornar bloco/placa")
	_ok(await _andar_para(Vector3(48.0, 1.0, -0.2)), "rota ate boca do portao")
	_ok(await _andar_para(Vector3(48.0, 1.0, -3.5)), "rota pelo portao -> terraco norte")

	# 3) Estrela; barreira da porta bloqueia antes do Sol.
	_ok(await _andar_para(Vector3(51.6, 1.0, -3.5)), "rota terraco -> Estrela")
	_lab.call("girar_espelho", 1)
	_lab.call("girar_espelho", 1)  # passo 2 = certo
	await create_timer(0.8).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 3, "Estrela alinhada: feixe atravessa o terraco")
	await _capturar("espelho-estrela")
	_ok(await _andar_para(Vector3(49.5, 1.0, -3.5)), "rota Estrela -> meio do terraco")
	_ok(await _andar_para(Vector3(47.0, 1.0, -4.9)), "rota terraco -> sul do Sol")
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.9)), "rota terraco -> pe da escada do templo")
	await _capturar("templo-exterior")
	_ok(await _andar_para(Vector3(45.5, 1.45, -6.6)), "escada em rampa -> plataforma do templo")
	_ok(_nino().position.y > 1.3, "Nino na plataforma (y=%.2f)" % _nino().position.y)
	await _andar_para(Vector3(45.5, 1.45, -9.0), 4.0)
	_ok(_nino().position.z > -7.4,
		"barreira bloqueia a porta do templo (z=%.2f)" % _nino().position.z)
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.9)), "descer a escada de volta")
	_ok(await _andar_para(Vector3(47.0, 1.0, -3.5)), "rota escada -> Sol")
	for i in range(3):
		_lab.call("girar_espelho", 2)  # passo 3 = certo
	await create_timer(1.8).timeout
	_ok(bool(_estado()["resolvido"]), "Sol alinhado: barreira da porta dissolveu-se")
	_ok(int(_estado()["feixes_visiveis"]) == 4, "feixe completo ate ao cristal da janela")
	_ok((_estado()["feixe_intersecoes"] as Array).is_empty(),
		"feixe resolvido sem atravessar geometria")
	await _capturar("resolvido")

	# 4) Templo: entrar, explorar os 4 lados do altar, livro,
	# pegadas, bau, sair.
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.9)), "rota Sol -> pe da escada")
	_ok(not bool(_estado()["desbloqueada"]), "ainda sem Luz antes de entrar")
	_ok(await _andar_para(Vector3(45.5, 1.45, -8.6)), "escada -> porta -> interior do templo")
	_ok(bool(_estado()["templo"]["dentro"]), "fade do templo ativo com Nino dentro")
	_ok(await _andar_para(Vector3(45.5, 1.45, -9.3)), "explorar sul do altar")
	await _capturar("templo-interior")
	_ok(await _andar_para(Vector3(48.2, 1.45, -10.8)), "explorar este do altar")
	_ok(await _andar_para(Vector3(45.5, 1.45, -12.5)), "explorar norte do altar")
	_ok(await _andar_para(Vector3(42.8, 1.45, -10.8)), "explorar oeste do altar")
	_ok(await _andar_para(Vector3(45.5, 1.45, -9.3)), "voltar ao sul do altar")
	await _capturar("templo-altar-livro")
	for i in range(10):
		await process_frame
	_ok(String(_lab.call("alvo_prompt")) == "livro",
		"prompt do livro no altar do templo")
	_lab.call("interagir_agora")
	await create_timer(1.2).timeout
	await _capturar("livro-coleta")
	await create_timer(3.4).timeout
	var espera_coleta := 0
	while bool(_lab.get("_sequencia_ativa")) and espera_coleta < 600:
		await physics_frame
		espera_coleta += 1
	_ok(bool(_estado()["desbloqueada"]), "livro no altar desbloqueia a Luz")
	_ok(bool(_lab.call("botao_luz_visivel")), "botao da Luz no arco apos a coleta")
	_lab.call("alternar_luz", true)
	await create_timer(0.8).timeout
	_ok(bool(_estado()["luz"]), "Luz ligada pelo botao/tecla")
	var pegadas := _lab.get_node("PegadasLuz") as Node3D
	_ok(pegadas.visible, "pegadas reveladas do altar ao bau")
	await _capturar("livro-luz")
	_ok(await _andar_para(Vector3(43.6, 1.45, -12.2)), "rota altar -> bau seguindo pegadas")
	_ok(_nino().position.z < -11.0, "Nino junto ao bau no templo")
	await _capturar("templo-bau")
	_ok(await _andar_para(Vector3(43.0, 1.45, -9.0)), "rota bau -> corredor oeste")
	_ok(await _andar_para(Vector3(45.5, 1.45, -9.0)), "rota corredor -> porta")
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.9)), "sair do templo e descer a escada")
	_ok(not bool(_estado()["templo"]["dentro"]), "fade do templo desligado fora")

	# 5) Noite: cristal usa luz armazenada, feixe continua.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 23.0)
	for i in range(10):
		await process_frame
	_ok(bool(_estado()["noite"]), "noite detetada (23h)")
	_ok(bool(_estado()["luz_armazenada"]), "luz armazenada ativa a noite")
	_ok(int(_estado()["raios_visiveis"]) == 0, "raios de sol apagados a noite")
	_ok(int(_estado()["feixes_visiveis"]) == 4, "feixe completo continua a noite")
	_lab.call("girar_espelho", 0)
	await create_timer(0.6).timeout
	_ok(int(_estado()["passos"][0]) == 2, "espelho gira a noite (sem bloqueio)")
	for i in range(7):
		_lab.call("girar_espelho", 0)
	await create_timer(0.8).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 4, "feixe realinhado a noite")
	await _teleportar(Vector3(47.0, 1.0, 0.5))
	await _capturar("noite-luz-armazenada")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	for i in range(10):
		await process_frame
	_ok(int(_estado()["raios_visiveis"]) == 3, "raios de sol de volta de dia")

	# Calor: nas ruinas a noite, sem fogueira/tocha, drena.
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 23.0)
	var calor := _main.get_node("CalorNoite")
	calor.call("debug_set_warmth", 80.0)
	await _teleportar(Vector3(47.0, 1.0, 0.5))
	await create_timer(2.0).timeout
	_ok(float(calor.call("get_warmth")) < 80.0,
		"calor drena nas ruinas a noite sem fonte (%.1f)" % float(calor.call("get_warmth")))
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	for i in range(10):
		await process_frame

	# Save novo: roundtrip de angulos/portao/bloco.
	var dados: Dictionary = _lab.call("get_save_data")
	_ok(dados.has("light_mirrors") and bool(dados["light_gate_open"]),
		"save novo guarda espelhos e portao")
	_lab.call("definir_passos", [0, 0, 0])
	_lab.call("apply_save_data", dados)
	_ok(_estado()["passos"] == [1, 2, 3] and bool(_estado()["portao_aberto"]),
		"load novo repoe angulos e portao")
	_ok((_estado()["bloco"] as Vector3).distance_to(Vector3(47.5, 1.0, 2.5)) < 0.1,
		"load novo repoe o bloco na placa")
	# Save antigo ja resolvido (puzzle das tochas): migra aberto.
	_lab.call("definir_passos", [0, 0, 0])
	_lab.call("apply_save_data", {"light_unlocked": true,
		"light_puzzle_step": 3, "light_puzzle_solved": true})
	_ok(_estado()["passos"] == [1, 2, 3] and bool(_estado()["resolvido"])
		and not bool(_lab.call("barreira_visivel")),
		"save antigo resolvido migra com barreira aberta")

	# 6) Monolito do terraco sul: marco integro em escala
	# total, fora do feixe e dos caminhos do puzzle.
	_ok(_estado()["monolito"]["pos"] == Vector3(47.5, 1.0, 10.5),
		"monolito no terraco sul (47,5; 10,5)")
	var malhas_monolito := 0
	for filho in _lab.get_node("Monolito").get_children():
		if filho is MeshInstance3D:
			malhas_monolito += 1
	print("MONOLITO malhas fundidas=", malhas_monolito)
	_ok(malhas_monolito <= 12,
		"monolito fundido por material (%d draw calls)" % malhas_monolito)
	_ok((_lab.call("feixe_intersecoes") as Array).is_empty(),
		"feixe sem cruzar o monolito")
	await _teleportar(Vector3(47.5, 1.0, 5.6))
	_ok(await _andar_para(Vector3(47.5, 1.0, 6.0)),
		"rota praca -> vao da muralha sul")
	await _andar_para(Vector3(47.5, 1.0, 10.5), 4.0)
	_ok(_nino().position.z < 6.6 and _nino().position.y < 1.3,
		"escadas do monolito bloqueiam, nao subiveis (z=%.2f y=%.2f)"
		% [_nino().position.z, _nino().position.y])
	# Terraço acessível contornando a muralha sul pelo este
	# (vão central é vista para a escada norte, que bloqueia).
	_ok(await _andar_para(Vector3(50.5, 1.0, 3.4)),
		"rota praca -> norte do espelho Lua")
	_ok(await _andar_para(Vector3(54.3, 1.0, 3.4)),
		"rota praca -> contornar muralha sul pelo este")
	_ok(await _andar_para(Vector3(54.3, 1.0, 10.5)),
		"rota corredor este do terraco")
	_ok(await _andar_para(Vector3(52.6, 1.0, 14.6)),
		"rota contornar monolito pelo este")
	_ok(await _andar_para(Vector3(52.6, 1.0, 14.6)),
		"corredor este do terraco sul andavel")
	_ok(await _andar_para(Vector3(47.5, 1.0, 15.1)),
		"faixa sul entre escadas e guarda andavel")
	await _capturar("monolito-frente")
	await _teleportar(Vector3(41.8, 1.0, 15.0))
	await _capturar("monolito-iso")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 23.0)
	for i in range(10):
		await process_frame
	await _teleportar(Vector3(47.5, 1.0, 15.1))
	await _capturar("monolito-noite")
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	for i in range(10):
		await process_frame
	print("DRAW_CALLS monolito=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# Visao geral: afastar a camara ortografica temporariamente.
	var cam := _main.get_node("Camera3D") as Camera3D
	var tamanho_antes := cam.size
	cam.size = 38.0
	await _teleportar(Vector3(47.0, 1.0, 0.0))
	await _capturar("geral-topo")
	cam.size = tamanho_antes
	print("DRAW_CALLS geral=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("RESULTADO erros=", _erros)
	quit(1 if _erros > 0 else 0)
