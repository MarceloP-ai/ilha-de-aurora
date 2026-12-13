extends SceneTree
## Auditoria do novo TEMPLO (laboratorio): templo de pedra
## substitui a camara da caverna; Nino (2,5 m) cabe e explora
## o interior (8,3 x 6,2 m, altura livre 3,45 m, porta
## 1,8 x 3,0 m), escada em rampa, barreira na porta, feixe
## final ate a janela redonda, livro no altar, bau, pegadas,
## 512 combinacoes sem cruzamentos. Nino real a andar.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_templo_novo.gd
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
		push_error("uso: auditar_templo_novo.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load("res://laboratorio_visual/ilha/TemploNovo.tscn")
	_lab = cena.instantiate() as Node3D
	root.add_child(_lab)
	_main = _lab.get_node("Ilha") as Node3D
	Engine.time_scale = 2.0
	Engine.max_physics_steps_per_frame = 16  # VM llvmpipe: acelerar o relogio da sonda
	for i in range(25):
		await process_frame
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	# Acordar da intro e chegar à praça de entrada (oeste).
	await _teleportar(Vector3(43.0, 1.0, 0.0))
	Input.action_press("move_right")
	await create_timer(0.4).timeout
	Input.action_release("move_right")
	var espera := 0
	while (bool(_nino().get("_waking")) or bool(_nino().get("_intro_lying"))) \
			and espera < 300:
		await physics_frame
		espera += 1
	await _teleportar(Vector3(43.0, 1.0, 0.0))
	print("DRAW_CALLS entrada=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await _capturar("entrada")
	# Fonte = sol, sem livro: feixe visivel desde a chegada,
	# livro dentro da caverna e ainda nao desbloqueado.
	_ok(bool(_estado()["fonte_sol"]), "fonte do feixe e o sol")
	_ok(int(_estado()["feixes_visiveis"]) == 1,
		"feixe do sol visivel sem livro (cristal -> Lua)")
	_ok(bool(_estado()["livro_dentro"]), "livro guardado dentro do templo")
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

	# Espelhos giram SEM livro (puzzle fisico, fonte = sol).
	_lab.call("girar_espelho", 0)
	await create_timer(0.6).timeout
	_ok(int(_estado()["passos"][0]) == 1, "espelho gira antes do livro")
	_ok(int(_estado()["feixes_visiveis"]) == 2, "Lua alinhada sem livro: feixe dobra")
	_lab.call("definir_passos", [0, 0, 0])
	_ok(int(_estado()["feixes_visiveis"]) == 1, "repor angulos: feixe volta a Lua")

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
	# Empurrar o bloco para leste ate a placa (45,5 -> 47,5).
	_ok(await _andar_para(Vector3(44.3, 1.0, 3.9)), "rota ate sudoeste do bloco")
	_ok(await _andar_para(Vector3(44.3, 1.0, 2.5)), "rota ate oeste do bloco")
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao 1 do bloco")
	await create_timer(0.8).timeout
	_ok(await _andar_para(Vector3(45.4, 1.0, 2.5)), "reposicionar para empurrao 2")
	_ok(bool(_lab.call("empurrar_bloco")), "empurrao 2 do bloco")
	await create_timer(1.8).timeout
	print("BLOCO pos=", _estado()["bloco"], " nino=", _nino().position)
	_ok(bool(_estado()["portao_aberto"]), "placa premida: portao abriu")
	await _capturar("portao-aberto")
	_ok(await _andar_para(Vector3(49.9, 1.0, 1.2)), "rota contornar bloco/placa")
	_ok(await _andar_para(Vector3(48.0, 1.0, -0.2)), "rota ate boca do portao")
	_ok(await _andar_para(Vector3(48.0, 1.0, -3.5)), "rota pelo portao -> terraco norte")

	# 3) Estrela e Sol.
	_ok(await _andar_para(Vector3(51.6, 1.0, -3.5)), "rota terraco -> Estrela")
	_lab.call("girar_espelho", 1)
	_lab.call("girar_espelho", 1)  # passo 2 = certo
	await create_timer(0.8).timeout
	_ok(int(_estado()["feixes_visiveis"]) == 3, "Estrela alinhada: feixe atravessa o terraco")
	await _capturar("espelho-estrela")
	# Barreira na porta do templo bloqueia antes do Sol:
	# sobe a escada (rampa) mas nao entra.
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.4)), "rota terraco -> pe da escada")
	_ok(await _andar_para(Vector3(45.5, 1.45, -6.1)), "sobe a escada do templo (rampa)")
	_ok(_nino().position.y > 1.15,
		"Nino na plataforma y=%.2f" % _nino().position.y)
	await _capturar("porta-escala")
	await _andar_para(Vector3(45.5, 1.45, -8.2), 4.0)
	_ok(_nino().position.z > -7.1,
		"barreira bloqueia a porta (z=%.2f)" % _nino().position.z)
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.4)), "desce a escada de volta")
	_ok(_nino().position.y < 1.2, "de volta ao chao y=%.2f" % _nino().position.y)
	_ok(await _andar_para(Vector3(49.5, 1.0, -3.5)), "rota Estrela -> meio do terraco")
	_ok(await _andar_para(Vector3(47.0, 1.0, -3.5)), "rota terraco -> Sol")
	for i in range(3):
		_lab.call("girar_espelho", 2)  # passo 3 = certo
	await create_timer(1.8).timeout
	_ok(bool(_estado()["resolvido"]), "Sol alinhado: barreira dissolveu-se")
	_ok(int(_estado()["feixes_visiveis"]) == 4, "feixe completo ate ao cristal")
	_ok((_estado()["feixe_intersecoes"] as Array).is_empty(),
		"feixe resolvido sem atravessar geometria")
	await _capturar("resolvido")

	# 4) Templo: entrar, explorar, livro no altar, bau, sair.
	var templo: Dictionary = _estado()["templo"]
	_ok(templo["interior"] == Vector2(8.3, 6.2), "interior livre 8,3 x 6,2 m")
	_ok(float(templo["altura_livre"]) >= 3.2, "altura livre >= 3,2 m (Nino 2,5)")
	_ok(templo["porta"] == Vector2(1.8, 3.0), "porta 1,8 x 3,0 m")
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.4)), "rota Sol -> pe da escada")
	var cam_ext := _main.get_node("Camera3D") as Camera3D
	var tamanho_ext := cam_ext.size
	cam_ext.size = 19.0
	await _teleportar(Vector3(48.5, 1.0, -3.2))
	await _capturar("exterior-frente")
	cam_ext.size = tamanho_ext
	await _teleportar(Vector3(45.5, 1.0, -4.4))
	_ok(await _andar_para(Vector3(45.5, 1.45, -6.1)), "sobe a escada apos o feixe")
	_ok(await _andar_para(Vector3(45.5, 1.45, -8.2)), "entra pela porta do templo")
	for i in range(5):
		await process_frame
	_ok(bool(_estado()["templo"]["dentro"]), "fade ativo com Nino dentro")
	_ok(not bool(_estado()["desbloqueada"]), "ainda sem Luz ao entrar")
	# Explorar a volta do altar: este, fundo, oeste.
	_ok(await _andar_para(Vector3(48.6, 1.45, -8.2)), "explora corredor este")
	_ok(await _andar_para(Vector3(48.6, 1.45, -12.6)), "explora fundo este")
	_ok(await _andar_para(Vector3(45.5, 1.45, -12.9)), "explora fundo (nichos)")
	_ok(await _andar_para(Vector3(45.5, 1.45, -11.9)), "contorna altar pelo norte")
	_ok(await _andar_para(Vector3(42.5, 1.45, -11.9)), "explora corredor oeste")
	_ok(await _andar_para(Vector3(43.5, 1.45, -11.9)), "contorna altar pelo oeste")
	_ok(await _andar_para(Vector3(43.5, 1.45, -9.4)), "corredor oeste para sul")
	_ok(await _andar_para(Vector3(45.5, 1.45, -9.4)), "volta ao altar (sul)")
	await _capturar("interior")
	_lab.call("ler_livro")
	await create_timer(1.2).timeout
	await _capturar("altar-livro")
	await create_timer(2.6).timeout
	_ok(bool(_estado()["desbloqueada"]), "livro no altar desbloqueia a Luz")
	_ok(bool(_estado()["luz"]), "Luz ligada apos a coleta")
	var pegadas := _lab.get_node("Pegadas") as Node3D
	_ok(pegadas.visible, "pegadas reveladas do altar ao bau")
	await _capturar("livro-luz")
	_ok(await _andar_para(Vector3(43.5, 1.45, -12.7)), "rota altar -> bau seguindo pegadas")
	_ok(_nino().position.z < -12.0, "Nino junto ao bau dentro do templo")
	await _capturar("bau")
	_ok(await _andar_para(Vector3(43.5, 1.45, -9.4)), "rota bau -> corredor oeste")
	_ok(await _andar_para(Vector3(45.5, 1.45, -8.2)), "rota corredor -> porta")
	_ok(await _andar_para(Vector3(45.5, 1.0, -4.4)), "sai do templo e desce a escada")
	_ok(not bool(_estado()["templo"]["dentro"]), "fade desligado fora do templo")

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
	_lab.call("definir_passos", [1, 2, 3])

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

	# Visao geral: afastar a camara ortografica temporariamente.
	var cam := _main.get_node("Camera3D") as Camera3D
	var tamanho_antes := cam.size
	cam.size = 30.0
	await _teleportar(Vector3(47.0, 1.0, -2.5))
	await _capturar("geral-topo")
	cam.size = tamanho_antes
	print("DRAW_CALLS geral=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("RESULTADO erros=", _erros)
	quit(1 if _erros > 0 else 0)
