extends SceneTree
## Auditoria do protótipo de construção modular (laboratório):
## chão/parede/porta/telhado na main.tscn real, com a regra
## "primeiro o chão" — parede/porta/telhado sem chão recusados
## com motivo e sem desconto; casa 3x3 construída peça a peça
## (9 chãos, 11 paredes, 1 porta, 9 telhados), porta fechada
## bloqueia, aberta deixa entrar, telhado esmaece por dentro,
## save/load por listas, remover com reembolso de metade e
## fantasma válido/inválido. Custos só ao confirmar.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_construcao_modular.gd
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


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


func _draw_calls() -> int:
	return RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _capturar(sufixo: String) -> void:
	for i in range(2):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _acordar() -> void:
	var nino := _nino()
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) \
			and espera < 300:
		await physics_frame
		espera += 1


func _teleportar(pos: Vector3, yaw: float) -> void:
	_nino().position = pos
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = yaw
	for i in range(6):
		await physics_frame


func _andar(acao: String, segundos: float) -> void:
	Input.action_press(acao)
	await create_timer(segundos).timeout
	Input.action_release(acao)
	for i in range(4):
		await physics_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_construcao_modular.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load(
		"res://laboratorio_visual/ilha/ConstrucaoModular.tscn")
	_lab = cena.instantiate() as Node3D
	root.add_child(_lab)
	_main = _lab.get_node("Ilha") as Node3D
	for i in range(20):
		await process_frame
	await _acordar()
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	_lab.call("setup", _nino(), _rec(), _main.get_node("CanvasLayer"))
	_rec().call("debug_set_inventory",
		{"madeira": 60, "folhas": 40, "pedra": 0, "sucata": 0,
			"minerio": 0})
	# Sul da futura casa (células x -2..0, z 12..14), virado a norte.
	await _teleportar(Vector3(-1, 1.0, 17.5), PI)
	var dc_antes := _draw_calls()
	print("DRAW_CALLS antes=", dc_antes)

	# ---- A regra: sem chão, nada de parede/porta/telhado ----
	_ok(bool(_lab.call("iniciar_fantasma", "parede")), "fantasma parede inicia")
	for i in range(3):
		await process_frame
	_ok(not bool(_lab.call("fantasma_valido")),
		"fantasma parede sem chao invalido (vermelho)")
	_ok(String(_lab.call("fantasma_motivo")) == "Precisa de um chão primeiro",
		"motivo: Precisa de um chao primeiro")
	await _capturar("fantasma-invalido")
	var inv0 := _inv()
	_ok(not bool(_lab.call("confirmar_fantasma")),
		"confirmar parede sem chao recusado")
	_ok(_inv() == inv0, "recusa sem desconto")
	_lab.call("cancelar_fantasma")
	_ok(not bool(_lab.call("colocar", "porta", Vector2i(-1, 14), 1)),
		"porta sem chao recusada")
	_ok(not bool(_lab.call("colocar", "telhado", Vector2i(-1, 13), 1)),
		"telhado sem chao recusado")
	_ok(not bool(_lab.call("colocar", "chao", Vector2i(0, 34), 1)),
		"chao na agua recusado")
	_ok(_inv() == inv0, "todas as recusas sem desconto")

	# ---- Chão 3x3 ----
	for x in range(-2, 1):
		for z in range(12, 15):
			_ok(bool(_lab.call("colocar", "chao", Vector2i(x, z), 1)),
				"chao %d,%d" % [x, z])
	_ok(int(_lab.call("contagem", "chao")) == 9, "9 chaos")
	_ok(not bool(_lab.call("colocar", "chao", Vector2i(-1, 13), 1)),
		"chao duplicado recusado")
	_ok(int(_inv()["madeira"]) == 51, "chaos custaram 9 madeira")
	# Telhado com chão mas sem paredes: sem apoio.
	var v: Dictionary = _lab.call("validar", "telhado", Vector2i(-1, 13), 1)
	_ok(not bool(v["ok"]) and String(v["motivo"]).contains("paredes"),
		"telhado sem apoio recusado")
	await _capturar("chao-3x3")

	# ---- Paredes do perímetro + porta a sul ----
	for x in range(-2, 1):
		_ok(bool(_lab.call("colocar", "parede", Vector2i(x, 12), 0)),
			"parede norte %d" % x)
	for x in [-2, 0]:
		_ok(bool(_lab.call("colocar", "parede", Vector2i(x, 14), 1)),
			"parede sul %d" % x)
	for z in range(12, 15):
		_ok(bool(_lab.call("colocar", "parede", Vector2i(-2, z), 2)),
			"parede oeste %d" % z)
		_ok(bool(_lab.call("colocar", "parede", Vector2i(0, z), 3)),
			"parede este %d" % z)
	_ok(bool(_lab.call("colocar", "porta", Vector2i(-1, 14), 1)),
		"porta sul colocada sobre o chao")
	_ok(int(_lab.call("contagem", "parede")) == 11, "11 paredes")
	_ok(int(_lab.call("contagem", "porta")) == 1, "1 porta")
	_ok(not bool(_lab.call("colocar", "parede", Vector2i(-1, 14), 1)),
		"parede sobre a porta recusada (mesma aresta)")
	_ok(not bool(_lab.call("colocar", "porta", Vector2i(-1, 12), 0)),
		"porta sobre parede recusada (mesma aresta)")
	# A mesma aresta vista de fora também está ocupada.
	_ok(not bool(_lab.call("colocar", "parede", Vector2i(-1, 15), 0)),
		"aresta ocupada vista da celula vizinha")

	# ---- Telhado: perímetro primeiro, centro apoiado nos vizinhos ----
	v = _lab.call("validar", "telhado", Vector2i(-1, 13), 1)
	_ok(not bool(v["ok"]), "telhado do centro sem apoio ainda recusado")
	for x in range(-2, 1):
		for z in range(12, 15):
			if x == -1 and z == 13:
				continue
			_ok(bool(_lab.call("colocar", "telhado", Vector2i(x, z), 1)),
				"telhado %d,%d" % [x, z])
	_ok(bool(_lab.call("colocar", "telhado", Vector2i(-1, 13), 1)),
		"telhado do centro apoiado nos vizinhos")
	_ok(int(_lab.call("contagem", "telhado")) == 9, "9 telhados")
	_ok(int(_inv()["madeira"]) == 18 and int(_inv()["folhas"]) == 21,
		"casa custou 42 madeira + 19 folhas no total")
	for i in range(4):
		await process_frame
	var dc_casa := _draw_calls()
	print("DRAW_CALLS com casa=", dc_casa)
	await _capturar("casa-exterior")

	# ---- Porta fechada bloqueia; aberta deixa entrar ----
	await _teleportar(Vector3(-1, 1.0, 16.2), PI)
	await _andar("move_up", 1.0)
	_ok(_nino().position.z > 14.75,
		"porta fechada bloqueia (z=%.2f)" % _nino().position.z)
	_ok(bool(_lab.call("alternar_porta_mais_proxima")), "porta abre")
	_ok(bool(_lab.call("porta_aberta", Vector2i(-1, 14), 1)),
		"porta consta aberta")
	await create_timer(0.7).timeout
	await _capturar("porta-aberta")
	await _andar("move_up", 1.4)
	_ok(_nino().position.z < 13.8,
		"Nino entrou pela porta (z=%.2f)" % _nino().position.z)
	_ok(_nino().position.y > 1.02,
		"Nino sobre o chao de madeira (y=%.2f)" % _nino().position.y)
	await create_timer(0.8).timeout
	_ok(float(_lab.call("telhado_alpha")) < 0.35,
		"telhado esmaece com o Nino dentro (alpha=%.2f)"
		% float(_lab.call("telhado_alpha")))
	await _capturar("interior")
	# Parede bloqueia por dentro também.
	await _andar("move_up", 1.2)
	_ok(_nino().position.z > 11.7,
		"parede norte bloqueia por dentro (z=%.2f)" % _nino().position.z)
	await _andar("move_down", 1.6)
	_ok(_nino().position.z > 15.3,
		"Nino saiu pela porta (z=%.2f)" % _nino().position.z)
	await create_timer(0.8).timeout
	_ok(float(_lab.call("telhado_alpha")) > 0.9,
		"telhado volta opaco fora de casa")
	await _teleportar(Vector3(-1, 1.0, 16.2), PI)
	_ok(bool(_lab.call("alternar_porta_mais_proxima")), "porta fecha")
	await create_timer(0.7).timeout
	_ok(not bool(_lab.call("porta_aberta", Vector2i(-1, 14), 1)),
		"porta consta fechada")

	# ---- Save/load por listas ----
	var dados: Dictionary = _lab.call("get_save_data")
	var inv_antes_save := _inv()
	_lab.call("limpar_tudo")
	for i in range(3):
		await process_frame
	_ok(int(_lab.call("contagem", "chao")) == 0, "limpar_tudo esvazia")
	_lab.call("apply_save_data", dados)
	for i in range(3):
		await process_frame
	_ok(int(_lab.call("contagem", "chao")) == 9
		and int(_lab.call("contagem", "parede")) == 11
		and int(_lab.call("contagem", "porta")) == 1
		and int(_lab.call("contagem", "telhado")) == 9,
		"save/load repoe a casa inteira")
	_ok(_inv() == inv_antes_save, "carregar nao cobra materiais")

	# ---- Remover: ordem inversa + reembolso de metade ----
	var r: Dictionary = _lab.call("remover", "chao", Vector2i(-2, 12), 1)
	_ok(not bool(r["ok"]), "chao com telhado/paredes nao sai")
	r = _lab.call("remover", "telhado", Vector2i(-2, 12), 1)
	_ok(bool(r["ok"]) and int((r["reembolso"] as Dictionary).get("folhas", 0)) == 1,
		"remover telhado devolve metade (1 folha)")
	_ok(bool(_lab.call("colocar", "telhado", Vector2i(-2, 12), 1)),
		"telhado recolocado")
	r = _lab.call("remover", "parede", Vector2i(-2, 12), 0)
	_ok(bool(r["ok"]) and int((r["reembolso"] as Dictionary).get("madeira", 0)) == 1,
		"remover parede devolve metade (1 madeira)")
	_ok(bool(_lab.call("colocar", "parede", Vector2i(-2, 12), 0)),
		"parede recolocada")

	# ---- Fantasma válido confirma e cobra só então ----
	await _teleportar(Vector3(2, 1.0, 16.0), PI)
	var inv_antes_fantasma := _inv()
	_ok(bool(_lab.call("iniciar_fantasma", "chao")), "fantasma chao inicia")
	for i in range(3):
		await process_frame
	_ok(bool(_lab.call("fantasma_valido")), "fantasma chao valido (verde)")
	_ok(_inv() == inv_antes_fantasma, "fantasma nao cobra antes de confirmar")
	await _capturar("fantasma-valido")
	_ok(bool(_lab.call("confirmar_fantasma")), "confirmar chao constroi")
	_ok(int(_inv()["madeira"]) == int(inv_antes_fantasma["madeira"]) - 1,
		"custo saiu ao confirmar (1 madeira)")
	r = _lab.call("remover", "chao", Vector2i(2, 14), 1)
	_ok(bool(r["ok"]), "chao extra removido (limpeza da sonda)")

	# ---- Noite com tocha, casa fechada ----
	_rec().call("debug_set_torch", true)
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 21.5)
	await _teleportar(Vector3(-1, 1.0, 17.5), PI)
	for i in range(6):
		await process_frame
	await _capturar("noite")
	print("DRAW_CALLS noite=", _draw_calls())

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
