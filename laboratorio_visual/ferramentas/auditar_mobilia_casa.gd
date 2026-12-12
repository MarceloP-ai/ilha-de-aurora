extends SceneTree
## Auditoria da mobília dentro da casa modular (laboratório):
## cama de folhas REAL e baú simples dentro da casa 3x3, mais
## fogueira de teste. Validação contra chão/paredes/arco da
## porta, fantasma com telhado esmaecido, guardar/pegar itens
## com contagens exatas, capacidade do baú, save/load com
## conteúdo, calor de produção dentro da casa (medido: cai
## sem tocha — integração pendente) e Dormir dentro de casa
## à noite com a cama sobre o chão de madeira.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_mobilia_casa.gd
##     -- <prefixo_capturas>

var _lab: Node3D        # mobilia_casa.gd
var _constr: Node3D     # construcao_modular.gd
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
		push_error("uso: auditar_mobilia_casa.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _run() -> void:
	var cena: PackedScene = load(
		"res://laboratorio_visual/ilha/MobiliaCasa.tscn")
	_lab = cena.instantiate() as Node3D
	root.add_child(_lab)
	_constr = _lab.get_node("Construcao") as Node3D
	_main = _constr.get_node("Ilha") as Node3D
	for i in range(20):
		await process_frame
	await _acordar()
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	_lab.call("setup", _constr, _main)
	_rec().call("debug_set_inventory",
		{"madeira": 80, "folhas": 40, "pedra": 10, "sucata": 5,
			"minerio": 3})
	await _teleportar(Vector3(-1, 1.0, 17.5), PI)
	print("DRAW_CALLS antes=", _draw_calls())

	# ---- Chão 3x3 (células x -2..0, z 12..14) ----
	for x in range(-2, 1):
		for z in range(12, 15):
			_ok(bool(_constr.call("colocar", "chao", Vector2i(x, z), 1)),
				"chao %d,%d" % [x, z])

	# ---- Baú ANTES das paredes (encostado à futura parede este) ----
	_ok(bool(_lab.call("colocar_mobilia", "bau", Vector2(0, 13), 0)),
		"bau colocado sobre o chao antes das paredes")
	_ok(int(_inv()["madeira"]) == 67 and int(_inv()["sucata"]) == 4,
		"bau custou 4 madeira + 1 sucata (proposta)")

	# ---- Paredes + porta sul + telhado ----
	for x in range(-2, 1):
		_constr.call("colocar", "parede", Vector2i(x, 12), 0)
	for x in [-2, 0]:
		_constr.call("colocar", "parede", Vector2i(x, 14), 1)
	for z in range(12, 15):
		_constr.call("colocar", "parede", Vector2i(-2, z), 2)
		_constr.call("colocar", "parede", Vector2i(0, z), 3)
	_ok(bool(_constr.call("colocar", "porta", Vector2i(-1, 14), 1)),
		"porta sul")
	for x in range(-2, 1):
		for z in range(12, 15):
			_constr.call("colocar", "telhado", Vector2i(x, z), 1)
	_ok(int(_constr.call("contagem", "telhado")) == 9, "9 telhados")
	print("DRAW_CALLS casa+bau=", _draw_calls())

	# ---- Validação da mobília: recusas com motivo, sem desconto ----
	var inv0 := _inv()
	var v: Dictionary = _lab.call("validar_mobilia", "bau",
		Vector2(-1, 14), 0)
	_ok(not bool(v["ok"]) and String(v["motivo"]).contains("porta"),
		"bau no arco da porta recusado: " + String(v["motivo"]))
	v = _lab.call("validar_mobilia", "cama", Vector2(-1, 11.5), 0)
	_ok(not bool(v["ok"]),
		"cama a cavalgar parede/borda do chao recusada: "
		+ String(v["motivo"]))
	v = _lab.call("validar_mobilia", "bau", Vector2(0, 13), 0)
	_ok(not bool(v["ok"]) and String(v["motivo"]).contains("mobília"),
		"bau sobre bau recusado")
	v = _lab.call("validar_mobilia", "bau", Vector2(0.5, 13), 0)
	_ok(not bool(v["ok"]),
		"bau meio no chao meio fora recusado: " + String(v["motivo"]))
	_ok(_inv() == inv0, "recusas de mobilia sem desconto")

	# ---- Cama DEPOIS das paredes: fantasma dentro de casa ----
	_ok(bool(_constr.call("alternar_porta", Vector2i(-1, 14), 1)),
		"porta abre")
	await create_timer(0.7).timeout
	await _teleportar(Vector3(-1, 1.0, 16.2), PI)
	await _andar("move_up", 1.6)
	_ok(_nino().position.z < 14.2,
		"Nino entrou (z=%.2f)" % _nino().position.z)
	await create_timer(0.8).timeout
	_ok(float(_constr.call("telhado_alpha")) < 0.35,
		"telhado esmaecido dentro (alpha=%.2f)"
		% float(_constr.call("telhado_alpha")))
	# Nino junto à porta, virado a norte: fantasma da cama a
	# 2 m cai encostado à parede norte, sobre o chão.
	await _teleportar(Vector3(-1, 1.06, 14.0), PI)
	var inv_antes_cama := _inv()
	_ok(bool(_lab.call("iniciar_fantasma", "cama")),
		"fantasma cama inicia dentro de casa")
	for i in range(3):
		await process_frame
	_ok(bool(_lab.call("fantasma_valido")),
		"fantasma cama valido (verde) sobre o chao, telhado esmaecido")
	_ok((_lab.call("fantasma_pos") as Vector2) == Vector2(-1, 12),
		"fantasma cama encostado a parede norte (-1,12)")
	_ok(_inv() == inv_antes_cama, "fantasma nao cobra antes de confirmar")
	_ok(bool(_lab.call("confirmar_fantasma")), "cama colocada dentro")
	_ok(int(_inv()["madeira"]) == int(inv_antes_cama["madeira"]) - 4
		and int(_inv()["folhas"]) == int(inv_antes_cama["folhas"]) - 4,
		"cama custou 4 madeira + 4 folhas (producao)")
	_ok(bool(_rec().call("bed_built")), "bed_built() ve a cama da casa")
	var info_cama: Dictionary = _rec().call("get_nearest_bed_info",
		_nino().position)
	_ok(not info_cama.is_empty()
		and abs(float((info_cama["pos"] as Vector3).y) - 1.06) < 0.01,
		"cama registada sobre o chao (y=%.2f)"
		% float((info_cama["pos"] as Vector3).y))
	await _capturar("interior-cama-bau")
	print("DRAW_CALLS interior=", _draw_calls())

	# Caminho da porta livre com cama a norte e baú a este.
	await _teleportar(Vector3(-1, 1.06, 13.0), 0.0)
	await _andar("move_down", 1.6)
	_ok(_nino().position.z > 15.3,
		"saiu pela porta com mobilia dentro (z=%.2f)" % _nino().position.z)
	await _teleportar(Vector3(-1, 1.0, 16.2), PI)
	await _andar("move_up", 1.6)
	_ok(_nino().position.z < 14.2, "voltou a entrar")

	# ---- Baú: guardar/pegar com contagens exatas ----
	_rec().call("debug_set_inventory",
		{"madeira": 20, "folhas": 7, "pedra": 0, "sucata": 2,
			"minerio": 0})
	var pos_bau := Vector2(0, 13)
	_ok(int(_lab.call("guardar_no_bau", pos_bau, "madeira", -1)) == 20,
		"guardou 20 madeira")
	_ok(int(_inv()["madeira"]) == 0
		and int((_lab.call("conteudo_bau", pos_bau) as Dictionary)["madeira"]) == 20,
		"mochila 0 / bau 20 madeira")
	_ok(int(_lab.call("guardar_no_bau", pos_bau, "folhas", 5)) == 5,
		"guardou 5 de 7 folhas")
	_ok(int(_lab.call("pegar_do_bau", pos_bau, "madeira", 8)) == 8,
		"pegou 8 madeira de volta")
	_ok(int(_inv()["madeira"]) == 8 and int(_inv()["folhas"]) == 2,
		"mochila 8 madeira / 2 folhas")
	var conteudo: Dictionary = _lab.call("conteudo_bau", pos_bau)
	_ok(int(conteudo["madeira"]) == 12 and int(conteudo["folhas"]) == 5,
		"bau 12 madeira / 5 folhas")
	# Pilha máxima 99: encher até ao teto.
	_rec().call("debug_set_inventory",
		{"madeira": 200, "folhas": 2, "pedra": 0, "sucata": 2,
			"minerio": 0})
	_ok(int(_lab.call("guardar_no_bau", pos_bau, "madeira", -1)) == 87,
		"pilha do bau trava nos 99 (moveu 87)")
	_ok(int(_lab.call("pegar_do_bau", pos_bau, "madeira", -1)) == 99,
		"pegou a pilha inteira (99)")
	_rec().call("debug_set_inventory",
		{"madeira": 8, "folhas": 2, "pedra": 0, "sucata": 2,
			"minerio": 0})

	# ---- Baú: abrir (tampa + UI), captura, fechar ----
	await _teleportar(Vector3(-0.6, 1.06, 13.0), PI / 2.0)
	await _capturar("bau-fechado")
	_ok(bool(_lab.call("abrir_bau", pos_bau)), "bau abre")
	_ok(bool(_lab.call("bau_aberto")), "bau consta aberto")
	await create_timer(0.6).timeout
	await _capturar("bau-aberto-ui")
	_lab.call("fechar_bau")
	_ok(not bool(_lab.call("bau_aberto")), "bau fecha")
	await create_timer(0.5).timeout

	# ---- Baú lá fora, no terreno (sem chão) ----
	_rec().call("debug_set_inventory",
		{"madeira": 30, "folhas": 10, "pedra": 10, "sucata": 5,
			"minerio": 0})
	_ok(bool(_lab.call("colocar_mobilia", "bau", Vector2(3, 13), 0)),
		"bau tambem vai para o terreno la fora")
	var r: Dictionary = _lab.call("remover_mobilia", "bau", Vector2(3, 13))
	_ok(bool(r["ok"]), "bau de fora removido (vazio)")
	r = _lab.call("remover_mobilia", "bau", pos_bau)
	_ok(not bool(r["ok"]), "bau com conteudo nao sai")

	# ---- Fogueira dentro: validação + calor ----
	var vf: Dictionary = _lab.call("validar_mobilia", "fogueira",
		Vector2(-2, 13), 0)
	print("FOGUEIRA validar: ", vf)
	_ok(bool(_lab.call("colocar_mobilia", "fogueira", Vector2(-2, 13), 0)),
		"fogueira colocada a oeste sobre o chao (canto SO bloqueia a porta)")
	_ok((_lab.call("posicoes_fogueira") as Array).size() == 1,
		"posicao da fogueira registada para o calor")
	await _capturar("interior-fogueira")
	# Calor de PRODUÇÃO dentro da casa fechada, sem tocha: a
	# casa modular e a fogueira do laboratório ainda não são
	# conhecidas do warmth.gd — mede-se a queda (integração
	# pendente, registada na nota).
	_rec().call("debug_set_torch", false)
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 22.0)
	var calor := _main.get_node_or_null("CalorNoite")
	_ok(calor != null, "no de calor de producao presente")
	await _teleportar(Vector3(-1, 1.06, 13.0), PI)
	if calor != null:
		calor.call("debug_set_warmth", 50.0)
		await create_timer(3.0).timeout
		var depois := float(calor.call("get_warmth"))
		print("CALOR dentro de casa 3s: 50 -> ", depois)
		_ok(depois < 49.0,
			"calor de producao CAI dentro da casa (integracao pendente)")

	# ---- Dormir dentro de casa, cama sobre o chão ----
	var missoes := _main.get_node_or_null("Missoes")
	if missoes == null:
		for filho in _main.get_children():
			if filho.has_method("can_sleep"):
				missoes = filho
	_ok(missoes != null, "no de missoes presente")
	await _teleportar(Vector3(-1, 1.06, 13.0), PI)
	for i in range(4):
		await physics_frame
	_ok(bool(missoes.call("can_sleep")),
		"can_sleep junto a cama dentro de casa")
	var hora_antes: float = _main.get_node("CicloDiaNoite").call("get_hour")
	_ok(bool(missoes.call("_begin_sleep", 1.0)),
		"comecou a dormir dentro de casa")
	await create_timer(1.2).timeout
	print("NINO a dormir y=", _nino().position.y,
		" pos=", _nino().position)
	_ok(abs(_nino().position.x - (-1.0)) < 0.8
		and abs(_nino().position.z - 12.0) < 0.8,
		"Nino deitado sobre a cama da casa")
	await _capturar("dormir-dentro")
	var espera := 0
	while bool(missoes.call("is_sleeping")) and espera < 900:
		await physics_frame
		espera += 1
	# Acordar também leva tempo (animação de levantar).
	espera = 0
	while bool(_nino().get("_waking")) and espera < 600:
		await physics_frame
		espera += 1
	var hora_depois: float = _main.get_node("CicloDiaNoite").call("get_hour")
	print("HORA dormir: ", hora_antes, " -> ", hora_depois,
		" acordou em ", _nino().position)
	_ok(hora_depois > hora_antes + 0.5, "o tempo avancou a dormir")
	# LIMITACAO MEDIDA (producao): find_wake_spot nao conhece as
	# paredes modulares e rejeita |z|>11 (limite antigo da ilha
	# pequena) — o Nino acorda FORA, a norte da casa. Em producao
	# o wake tem de conhecer paredes/mobilia modulares.
	_ok(_nino().position.z < 11.5,
		"MEDIDO: acordou fora de casa (wake nao conhece a casa)")

	# ---- Save/load: casa + mobília + conteúdo do baú ----
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	var dados_casa: Dictionary = _constr.call("get_save_data")
	var dados_mobilia: Dictionary = _lab.call("get_save_data")
	var inv_antes_save := _inv()
	_lab.call("limpar_mobilia")
	_constr.call("limpar_tudo")
	for i in range(3):
		await process_frame
	_ok(int(_lab.call("contagem", "bau")) == 0
		and int(_constr.call("contagem", "chao")) == 0,
		"limpar esvazia casa e mobilia")
	_constr.call("apply_save_data", dados_casa)
	_lab.call("apply_save_data", dados_mobilia)
	for i in range(3):
		await process_frame
	_ok(int(_constr.call("contagem", "chao")) == 9
		and int(_lab.call("contagem", "cama")) == 1
		and int(_lab.call("contagem", "bau")) == 1
		and int(_lab.call("contagem", "fogueira")) == 1,
		"save/load repoe casa + cama + bau + fogueira")
	conteudo = _lab.call("conteudo_bau", pos_bau)
	_ok(int(conteudo.get("folhas", 0)) == 5,
		"conteudo do bau sobrevive ao save (5 folhas)")
	_ok(_inv() == inv_antes_save, "carregar nao cobra materiais")
	_ok(bool(_rec().call("bed_built")), "cama volta a contar apos load")
	await _teleportar(Vector3(-1, 1.0, 17.5), PI)
	await _capturar("casa-exterior-depois-load")
	print("DRAW_CALLS fim=", _draw_calls())

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
