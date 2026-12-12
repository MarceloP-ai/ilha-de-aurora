extends SceneTree
## Medição (laboratório): até que tamanho de base modular
## (chão + paredes + porta + telhado) o protótipo aguenta e
## como a colisão se comporta. Pergunta do Marcelo
## (2026-12-12): "até qual tamanho de base podemos fazer e
## vamos ver a colisão".
##
## Constrói bases 3x3, 5x5, 8x8, 12x12 e 20x20 centradas no
## mesmo sítio (canto noroeste fixo em (-10,-2), crescendo
## para sul/este), mede peças, meshes, draw calls na vista do
## Nino, tempo de frame na VM (llvmpipe — NÃO é FPS do S24),
## tamanho do save e custo; depois testa a colisão numa base
## 8x8 com o Nino real (subir no chão, costuras, paredes,
## porta, salto contra a parede, telhado por dentro/fora) e
## os limites da validação (água, borda da ilha, maior
## quadrado de terra firme, chão sobre nó de recurso).
## Só leitura/medição: produção e desenho do protótipo
## intocados.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/medir_base_colisao.gd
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
	# Por frames de fisica, nao por relogio: na VM llvmpipe o
	# frame demora ~700 ms e o tempo de jogo anda mais devagar
	# que o real; frames dao distancia deterministica (5 m/s).
	Input.action_press(acao)
	for i in range(int(segundos * 60.0)):
		await physics_frame
	Input.action_release(acao)
	for i in range(4):
		await physics_frame


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: medir_base_colisao.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


## Constrói base n x n com canto noroeste em (x0,z0): chão,
## paredes do perímetro, 1 porta a sul (célula central do
## lado sul) e telhado em tudo. Sem cobrar (medição).
## Devolve quantas peças falharam a validação.
func _construir_base(n: int, x0: int, z0: int, com_telhado: bool) -> int:
	var falhas := 0
	for x in range(x0, x0 + n):
		for z in range(z0, z0 + n):
			if not bool(_lab.call("colocar", "chao", Vector2i(x, z), 1, false)):
				falhas += 1
	var porta_x := x0 + n / 2
	for x in range(x0, x0 + n):
		if not bool(_lab.call("colocar", "parede", Vector2i(x, z0), 0, false)):
			falhas += 1
		if x == porta_x:
			if not bool(_lab.call("colocar", "porta",
					Vector2i(x, z0 + n - 1), 1, false)):
				falhas += 1
		elif not bool(_lab.call("colocar", "parede",
				Vector2i(x, z0 + n - 1), 1, false)):
			falhas += 1
	for z in range(z0, z0 + n):
		if not bool(_lab.call("colocar", "parede", Vector2i(x0, z), 2, false)):
			falhas += 1
		if not bool(_lab.call("colocar", "parede",
				Vector2i(x0 + n - 1, z), 3, false)):
			falhas += 1
	if com_telhado:
		# Perímetro primeiro; o interior apoia-se nos vizinhos,
		# em anéis de fora para dentro.
		var restantes: Array[Vector2i] = []
		for x in range(x0, x0 + n):
			for z in range(z0, z0 + n):
				restantes.append(Vector2i(x, z))
		var progresso := true
		while not restantes.is_empty() and progresso:
			progresso = false
			var copia := restantes.duplicate()
			for c in copia:
				if bool(_lab.call("colocar", "telhado", c, 1, false)):
					restantes.erase(c)
					progresso = true
		falhas += restantes.size()
	return falhas


func _contar_meshes() -> int:
	return _lab.find_children("*", "MeshInstance3D", true, false).size()


func _contar_corpos() -> int:
	return _lab.find_children("*", "StaticBody3D", true, false).size()


func _tempo_frame_ms(frames: int) -> float:
	var t0 := Time.get_ticks_msec()
	for i in range(frames):
		await process_frame
	return float(Time.get_ticks_msec() - t0) / float(frames)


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
		{"madeira": 100000, "folhas": 100000, "pedra": 0,
			"sucata": 0, "minerio": 0})

	# Vista fixa para todos os tamanhos: Nino a sul do centro
	# da maior base, virado a norte (câmera segue o Nino).
	await _teleportar(Vector3(0, 1.0, 22.0), PI)
	for i in range(4):
		await process_frame
	var dc_base := _draw_calls()
	var ms_base := await _tempo_frame_ms(30)
	print("MEDIDA sem_base draw_calls=", dc_base,
		" frame_ms_vm=%.1f" % ms_base)

	# ---- Tamanhos crescentes, centrados em ~(0,6) ----
	var tamanhos := [3, 5, 8, 12, 20]
	if OS.get_cmdline_user_args().size() > 1 \
			and OS.get_cmdline_user_args()[1] == "colisao":
		tamanhos = []
	elif OS.get_cmdline_user_args().size() > 1 \
			and OS.get_cmdline_user_args()[1] == "oito":
		tamanhos = [8]
	for n in tamanhos:
		var x0 := -10
		var z0 := -2
		# Centra bases pequenas no mesmo sítio da 8x8 p/ a vista
		# ser comparável: canto ajustado para centro ~(0,6).
		x0 = -n / 2
		z0 = 6 - n / 2
		var t0 := Time.get_ticks_msec()
		var falhas := _construir_base(n, x0, z0, true)
		var construir_ms := Time.get_ticks_msec() - t0
		for i in range(4):
			await process_frame
		var dc := _draw_calls()
		var ms := await _tempo_frame_ms(30)
		var pecas := int(_lab.call("contagem", "chao")) \
			+ int(_lab.call("contagem", "parede")) \
			+ int(_lab.call("contagem", "porta")) \
			+ int(_lab.call("contagem", "telhado"))
		var dados: Dictionary = _lab.call("get_save_data")
		var save_bytes := JSON.stringify(dados).length()
		var custo_mad: int = 2 * n * n + 8 * n
		var custo_fol: int = 2 * n * n + 1
		print("MEDIDA n=", n, " pecas=", pecas,
			" meshes=", _contar_meshes(),
			" corpos=", _contar_corpos(),
			" draw_calls_vista=", dc,
			" frame_ms_vm=%.1f" % ms,
			" construir_ms=", construir_ms,
			" save_json_bytes=", save_bytes,
			" custo_madeira=", custo_mad,
			" custo_folhas=", custo_fol,
			" falhas=", falhas)
		_ok(falhas == 0, "base %dx%d construiu sem falhas" % [n, n])
		if n == 8:
			# Captura perto da base (a vista de medicao, a
			# z=22, deixa a base fora do enquadramento).
			await _teleportar(Vector3(0, 1.0, 14.5), PI)
			await _capturar("base-8x8-exterior")
			await _teleportar(Vector3(0, 1.0, 22.0), PI)
		_lab.call("limpar_tudo")
		for i in range(4):
			await process_frame

	if OS.get_cmdline_user_args().size() > 1 \
			and OS.get_cmdline_user_args()[1] == "oito":
		print("ERROS=", _erros)
		quit(1 if _erros > 0 else 0)
		return

	# ---- Colisão numa base 8x8 (x -4..3, z 2..9) ----
	# Primeiro só o chão: subir/descer a borda e costuras.
	for x in range(-4, 4):
		for z in range(2, 10):
			_lab.call("colocar", "chao", Vector2i(x, z), 1, false)
	await _teleportar(Vector3(0, 1.0, 12.0), PI)
	await _andar("move_up", 1.2)
	_ok(_nino().position.z < 9.0 and _nino().position.y > 1.02,
		"sobe a borda do chao sem saltar (z=%.2f y=%.2f)"
		% [_nino().position.z, _nino().position.y])
	# Diagonal sobre as costuras: y estável, sempre no chão.
	var y_min := 99.0
	var y_max := -99.0
	Input.action_press("move_up")
	Input.action_press("move_left")
	for i in range(60):
		await physics_frame
		y_min = minf(y_min, _nino().position.y)
		y_max = maxf(y_max, _nino().position.y)
	Input.action_release("move_up")
	Input.action_release("move_left")
	_ok(y_max - y_min < 0.05,
		"costuras do chao sem solavancos (y %.3f..%.3f)" % [y_min, y_max])
	await _andar("move_down", 2.2)
	_ok(_nino().position.y < 1.03,
		"desce a borda do chao (y=%.2f)" % _nino().position.y)

	# Paredes + porta (sul, x=0) + telhado.
	_construir_base_paredes_telhado(8, -4, 2)
	for i in range(4):
		await process_frame
	# Porta fechada bloqueia; paredes bloqueiam dos 4 lados.
	await _teleportar(Vector3(0, 1.0, 11.2), PI)
	await _andar("move_up", 1.0)
	_ok(_nino().position.z > 9.75,
		"porta fechada bloqueia na base 8x8 (z=%.2f)" % _nino().position.z)
	await _capturar("colisao-porta-fechada")
	# Salto contra a parede/porta: não passa por cima (2,6 m).
	var y_topo := 0.0
	Input.action_press("move_up")
	_nino().call("try_jump")
	for i in range(70):
		await physics_frame
		y_topo = maxf(y_topo, _nino().position.y)
	Input.action_release("move_up")
	_ok(_nino().position.z > 9.6,
		"salto nao passa a parede de 2,6 m (z=%.2f, topo y=%.2f)"
		% [_nino().position.z, y_topo])
	print("MEDIDA salto topo_y=%.2f altura_salto=%.2f"
		% [y_topo, y_topo - 1.0])
	# Abre a porta e entra. Nota: ha um monte de folhas em
	# (0, 7.5) DENTRO da base (a validacao do lab nao verifica
	# nos/aderecos) e ele bloqueia a faixa da porta em z=8,20 —
	# achado registado; para atravessar usa-se a faixa x=2.
	_ok(bool(_lab.call("alternar_porta", Vector2i(0, 9), 1)), "porta abre")
	for i in range(60):
		await physics_frame
	await _andar("move_up", 0.8)
	_ok(_nino().position.z < 9.2,
		"entrou pela porta aberta (z=%.2f)" % _nino().position.z)
	await _teleportar(Vector3(2, 1.06, 8.5), PI)
	await _andar("move_up", 2.0)
	_ok(_nino().position.z < 2.6,
		"atravessa a base e a parede norte bloqueia por dentro (z=%.2f)"
		% _nino().position.z)
	await _teleportar(Vector3(2, 1.06, 6.0), PI)
	for i in range(30):
		await physics_frame
	await _capturar("nino-dentro-8x8")
	# Salto dentro de casa: a cabeça atravessa o telhado?
	# (telhado do protótipo não tem colisão — só esmaece.)
	y_topo = 0.0
	_nino().call("try_jump")
	for i in range(70):
		await physics_frame
		y_topo = maxf(y_topo, _nino().position.y)
	print("MEDIDA salto_dentro topo_y=%.2f cabeca=%.2f telhado_base=3.66"
		% [y_topo, y_topo + 2.21])
	_ok(y_topo + 2.21 > 3.66,
		"cabeca passa a base do telhado ao saltar dentro (sem colisao)")
	# Cair sobre o telhado por fora: atravessa e pousa no chão.
	await _teleportar(Vector3(2, 6.0, 6.0), PI)
	for i in range(90):
		await physics_frame
	_ok(_nino().position.y < 1.2,
		"cair sobre o telhado atravessa ate ao chao (y=%.2f)"
		% _nino().position.y)
	# Sair e fechar; parede este bloqueia por fora.
	await _teleportar(Vector3(0, 1.06, 8.6), 0.0)
	await _andar("move_down", 1.2)
	_ok(_nino().position.z > 10.3,
		"saiu pela porta aberta (z=%.2f)" % _nino().position.z)
	_lab.call("alternar_porta", Vector2i(0, 9), 1)
	for i in range(60):
		await physics_frame
	await _teleportar(Vector3(5.2, 1.0, 6.0), -PI / 2.0)
	await _andar("move_left", 1.0)
	_ok(_nino().position.x > 3.75,
		"parede este bloqueia por fora (x=%.2f)" % _nino().position.x)
	_lab.call("limpar_tudo")
	for i in range(3):
		await process_frame

	# ---- Limites da validação ----
	var v: Dictionary = _lab.call("validar", "chao", Vector2i(0, 34), 1)
	_ok(not bool(v["ok"]), "chao na agua recusado: " + String(v["motivo"]))
	v = _lab.call("validar", "chao", Vector2i(28, 0), 1)
	_ok(not bool(v["ok"]), "chao alem de |27| recusado: " + String(v["motivo"]))
	v = _lab.call("validar", "chao", Vector2i(0, -28), 1)
	_ok(not bool(v["ok"]), "chao a norte alem de |27| recusado")
	# Chão sobre nó de recurso/adereço: a validação do lab NÃO
	# verifica (produção somaria, como o _validate atual).
	v = _lab.call("validar", "chao", Vector2i(3, 18), 1)
	print("MEDIDA chao_sobre_palmeira_3_18 ok=", bool(v["ok"]))
	v = _lab.call("validar", "chao", Vector2i(0, 0), 1)
	print("MEDIDA chao_no_spawn_0_0 ok=", bool(v["ok"]))
	# Células de terra firme e maior quadrado que a validação
	# atual aceita (só terra; sem adereços/nós).
	var terra := {}
	for x in range(-27, 28):
		for z in range(-27, 28):
			var vv: Dictionary = _lab.call("validar", "chao",
				Vector2i(x, z), 1)
			if bool(vv["ok"]):
				terra[Vector2i(x, z)] = true
	var maior := 0
	var maior_canto := Vector2i.ZERO
	for c in terra:
		var n := 1
		var cresce := true
		while cresce:
			for i in range(n + 1):
				if not terra.has(Vector2i(c.x + i, c.y + n)) \
						or not terra.has(Vector2i(c.x + n, c.y + i)):
					cresce = false
					break
			if cresce:
				n += 1
		if n > maior:
			maior = n
			maior_canto = c
	print("MEDIDA celulas_terra_firme=", terra.size(),
		" maior_quadrado=", maior, " canto=", maior_canto)

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


## Paredes do perímetro + porta sul + telhado, assumindo o
## chão já colocado (para o teste de colisão subir no chão
## antes de fechar a casa).
func _construir_base_paredes_telhado(n: int, x0: int, z0: int) -> void:
	var porta_x := x0 + n / 2
	for x in range(x0, x0 + n):
		_lab.call("colocar", "parede", Vector2i(x, z0), 0, false)
		if x == porta_x:
			_lab.call("colocar", "porta", Vector2i(x, z0 + n - 1), 1, false)
		else:
			_lab.call("colocar", "parede", Vector2i(x, z0 + n - 1), 1, false)
	for z in range(z0, z0 + n):
		_lab.call("colocar", "parede", Vector2i(x0, z), 2, false)
		_lab.call("colocar", "parede", Vector2i(x0 + n - 1, z), 3, false)
	var restantes: Array[Vector2i] = []
	for x in range(x0, x0 + n):
		for z in range(z0, z0 + n):
			restantes.append(Vector2i(x, z))
	var progresso := true
	while not restantes.is_empty() and progresso:
		progresso = false
		var copia := restantes.duplicate()
		for c in copia:
			if bool(_lab.call("colocar", "telhado", c, 1, false)):
				restantes.erase(c)
				progresso = true
