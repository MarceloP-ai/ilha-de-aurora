extends SceneTree
## Sonda da Tarefa 5E (laboratório): verifica o fade do teto da
## caverna na Exploracao.tscn, com o Nino REAL:
## - fora da caverna: teto opaco (alfa 1,0);
## - dentro da caverna: teto desvanece para alfa 0,10;
## - histerese na borda: a mesma posição dá resultados
##   diferentes conforme o histórico (sem cintilação);
## - salto dentro da caverna: o teto NÃO restaura a meio
##   do salto (pés até y≈2,41 < 2,6);
## - o resto da caverna (casca, chão, tochas, cristais)
##   nunca é afetado.
## Corre HEADLESS:
##   godot --path . --headless --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/sonda_5e.gd

var _falhas := 0


func _init() -> void:
	await _testar()
	if _falhas == 0:
		print("sonda_5e: TODOS OS TESTES OK")
		quit(0)
	else:
		print("sonda_5e: FALHAS = ", _falhas)
		quit(1)


func _confere(nome: String, ok: bool, detalhe: String) -> void:
	if ok:
		print("sonda_5e: OK ", nome, " — ", detalhe)
	else:
		_falhas += 1
		print("sonda_5e: FALHA ", nome, " — ", detalhe)


func _alfa(mat: StandardMaterial3D) -> float:
	return mat.albedo_color.a


func _teleportar(nino: CharacterBody3D, pos: Vector3) -> void:
	nino.position = pos
	nino.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame


func _esperar(frames: int) -> void:
	for i in range(frames):
		await process_frame


func _testar() -> void:
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	for i in range(60):
		await process_frame
	var nino := inst.get_node_or_null("Ilha/Nino") as CharacterBody3D
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	var casca := inst.get_node_or_null("Setor/CavernaConteudo/CavernaCasca") as MeshInstance3D
	if nino == null or teto == null or casca == null:
		push_error("sonda_5e: Nino/teto/casca não encontrados")
		_falhas += 1
		return
	var mat_teto := teto.material_override as StandardMaterial3D
	var mat_casca := casca.material_override as StandardMaterial3D
	if mat_teto == null or mat_casca == null:
		push_error("sonda_5e: materiais do teto/casca não encontrados")
		_falhas += 1
		return
	_confere("teto é malha separada da casca",
		teto != casca and teto.mesh != casca.mesh,
		"CavernaTeto e CavernaCasca são nós distintos")
	_confere("material do teto tem transparência alfa",
		mat_teto.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA,
		"transparency=" + str(mat_teto.transparency))
	_confere("material da casca continua opaco",
		mat_casca.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED,
		"transparency=" + str(mat_casca.transparency))

	# 1. Estado inicial (Nino no spawn, fora da caverna).
	_confere("fora da caverna: teto opaco (alfa 1,0)",
		is_equal_approx(_alfa(mat_teto), 1.0),
		"alfa=" + str(_alfa(mat_teto)) + " Nino em " + str(nino.position))

	# 2. Dentro da caverna: desvanece para 0,10.
	await _teleportar(nino, Vector3(29.0, 1.0, -5.5))
	await _esperar(60)
	_confere("dentro da caverna: teto desvanece para 0,10",
		absf(_alfa(mat_teto) - 0.10) < 0.02,
		"alfa=" + str(_alfa(mat_teto)) + " Nino em " + str(nino.position))

	# 3. Histerese A: sair do retângulo de ENTRAR mas ficar no
	# de SAIR (z=-1,5) — continua desvanecido.
	await _teleportar(nino, Vector3(29.0, 1.0, -1.5))
	await _esperar(30)
	_confere("histerese A: em z=-1,5 (fora do entrar, dentro do sair) continua 0,10",
		absf(_alfa(mat_teto) - 0.10) < 0.02,
		"alfa=" + str(_alfa(mat_teto)))

	# 4. Sair do retângulo de SAIR (z=-0,5): volta a 1,0.
	await _teleportar(nino, Vector3(29.0, 1.0, -0.5))
	await _esperar(60)
	_confere("fora do retângulo de sair: teto volta a 1,0",
		is_equal_approx(_alfa(mat_teto), 1.0),
		"alfa=" + str(_alfa(mat_teto)))

	# 5. Histerese B: vindo de fora, z=-1,5 NÃO desvanece
	# (a mesma posição do teste 3, com histórico diferente).
	await _teleportar(nino, Vector3(29.0, 1.0, -1.5))
	await _esperar(30)
	_confere("histerese B: em z=-1,5 vindo de fora continua 1,0",
		is_equal_approx(_alfa(mat_teto), 1.0),
		"alfa=" + str(_alfa(mat_teto)))

	# 6. Salto dentro da caverna: o teto não restaura a meio
	# do salto (pés até y≈2,41 < 2,6, o limiar de saída em y).
	await _teleportar(nino, Vector3(29.0, 1.0, -5.5))
	await _esperar(60)
	_confere("pré-salto: teto em 0,10",
		absf(_alfa(mat_teto) - 0.10) < 0.02,
		"alfa=" + str(_alfa(mat_teto)))
	# Acordar o Nino: a introdução só termina com input de
	# movimento (nino.gd:318-323 — teleportar não acorda).
	# Sem isto o try_jump() volta cedo e o salto não acontece.
	# Esperar em PHYSICS frames (não process frames): em
	# headless os process frames correm mais depressa que a
	# física, e 120 process frames não chegam aos 1,5 s do
	# acordar (WAKE_DUR) — a primeira versão falhou aqui.
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera_fisica := 0
	while bool(nino.get("_waking")) and espera_fisica < 300:
		await physics_frame
		espera_fisica += 1
	_confere("Nino acordou antes do salto (_waking=false)",
		not bool(nino.get("_waking")),
		"espera=%d frames de física" % espera_fisica)
	nino.try_jump()
	var max_y := 1.0
	var max_alfa_salto := 0.0
	for i in range(90):
		await physics_frame
		max_y = maxf(max_y, nino.position.y)
		max_alfa_salto = maxf(max_alfa_salto, _alfa(mat_teto))
	# O salto dentro da caverna é limitado PELO TETO: o Nino tem
	# 2,21 m e o teto está a 2,5 m do chão — os pés só chegam a
	# y≈1,29 (cabeça a 3,50, o fundo do teto) antes de bater no
	# colisor do teto. O limiar é 1,2 (e não 1,5): o salto
	# aconteceu (1,0 → 1,29) e o teto não restaurou.
	_confere("salto aconteceu (pés acima de y=1,2; teto limita a 1,29)",
		max_y > 1.2,
		"max_y=%.2f" % max_y)
	_confere("salto: teto NÃO restaura a meio do salto (alfa ≤ 0,15)",
		max_alfa_salto <= 0.15,
		"max_alfa=%.3f max_y=%.2f" % [max_alfa_salto, max_y])
	await _esperar(30)
	_confere("após o salto: teto continua 0,10",
		absf(_alfa(mat_teto) - 0.10) < 0.02,
		"alfa=" + str(_alfa(mat_teto)))

	# 7. Cintilação na borda: parado exatamente no limiar de
	# entrar (z=-2,0), o alfa converge uma vez e fica.
	await _teleportar(nino, Vector3(29.0, 1.0, -0.5))
	await _esperar(60)
	_confere("pré-borda: teto em 1,0",
		is_equal_approx(_alfa(mat_teto), 1.0),
		"alfa=" + str(_alfa(mat_teto)))
	await _teleportar(nino, Vector3(29.0, 1.0, -2.0))
	var amostras: Array = []
	for i in range(120):
		await process_frame
		amostras.append(_alfa(mat_teto))
	var inversoes := 0
	for i in range(2, amostras.size()):
		var d1: float = amostras[i - 1] - amostras[i - 2]
		var d2: float = amostras[i] - amostras[i - 1]
		if d1 != 0.0 and d2 != 0.0 and signf(d1) != signf(d2):
			inversoes += 1
	_confere("borda z=-2,0: sem cintilação (0 inversões de direção)",
		inversoes == 0,
		"inversões=%d alfa final=%.3f min=%.3f max=%.3f" % [inversoes, float(amostras[amostras.size() - 1]), float(amostras.min()), float(amostras.max())])
	_confere("borda z=-2,0: alfa converge para 0,10",
		absf(float(amostras[amostras.size() - 1]) - 0.10) < 0.02,
		"alfa final=" + str(amostras[amostras.size() - 1]))

	# 8. O resto da caverna não é afetado.
	var chao := inst.get_node_or_null("Setor/CavernaConteudo/CavernaChao") as MeshInstance3D
	var chama := inst.get_node_or_null("Setor/CavernaConteudo/TochasChama") as MeshInstance3D
	var cristais := inst.get_node_or_null("Setor/CavernaConteudo/CristaisRecompensa") as MeshInstance3D
	var pau := inst.get_node_or_null("Setor/CavernaConteudo/TochasPau") as MeshInstance3D
	_confere("casca continua opaca (alfa 1,0)",
		is_equal_approx(_alfa(mat_casca), 1.0),
		"alfa=" + str(_alfa(mat_casca)))
	_confere("chão, tochas e cristais visíveis",
		chao != null and chao.visible and chama != null and chama.visible and cristais != null and cristais.visible and pau != null and pau.visible,
		"todos visible=true")
	_confere("teto continua visível (fade por alfa, não por visible)",
		teto.visible,
		"visible=true, alfa=" + str(_alfa(mat_teto)))
