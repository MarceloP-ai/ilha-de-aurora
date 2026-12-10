extends SceneTree
## Sonda da Tarefa 6B (laboratório): verifica que a praia ficou
## limpa — Abrigo, Fogueira e DestrocosAviao AUSENTES — sem quebrar
## o jogo: spawn do Nino, acordar, tábuas, pedras, arbustos e os
## sistemas (placement, crafting, day/night) continuam de pé.
## Corre HEADLESS:
##   godot --path . --headless --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/sonda_6b.gd
## Os erros do motor (ERROR / SCRIPT ERROR) contam-se na saída
## do comando, não aqui — ver o relatório da 6B.

var _falhas := 0


func _init() -> void:
	await _testar()
	if _falhas == 0:
		print("sonda_6b: TODOS OS TESTES OK")
		quit(0)
	else:
		print("sonda_6b: FALHAS = ", _falhas)
		quit(1)


func _confere(nome: String, ok: bool, detalhe: String) -> void:
	if ok:
		print("sonda_6b: OK ", nome, " — ", detalhe)
	else:
		_falhas += 1
		print("sonda_6b: FALHA ", nome, " — ", detalhe)


func _esperar(frames: int) -> void:
	for i in range(frames):
		await process_frame


func _testar() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	await _esperar(60)
	for i in range(30):
		await physics_frame
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	if nino == null:
		push_error("sonda_6b: Nino não encontrado")
		_falhas += 1
		return

	# 1. As 3 estruturas removidas: nenhum nó com esses nomes.
	_confere("Abrigo ausente",
		inst.get_node_or_null("Abrigo") == null, "get_node_or_null(\"Abrigo\") == null")
	_confere("Fogueira ausente",
		inst.get_node_or_null("Fogueira") == null, "get_node_or_null(\"Fogueira\") == null")
	_confere("DestrocosAviao ausente",
		inst.get_node_or_null("DestrocosAviao") == null, "get_node_or_null(\"DestrocosAviao\") == null")
	_confere("LuzFogueira ausente (sem luz órfã)",
		inst.find_child("LuzFogueira", true, false) == null, "nenhum nó LuzFogueira na cena")
	_confere("Brasas/Fumaca ausentes (sem partículas órfãs)",
		inst.find_child("Brasas", true, false) == null and inst.find_child("Fumaca", true, false) == null,
		"nenhum nó Brasas/Fumaca na cena")

	# 2. Spawn do Nino intacto e ele não cai.
	_confere("spawn do Nino em (0,1,0)",
		absf(nino.position.x) < 0.05 and absf(nino.position.z) < 0.05 and absf(nino.position.y - 1.0) < 0.05,
		"Nino em " + str(nino.position))
	# Acordar: a introdução só termina com input de movimento
	# (nino.gd — teleportar/acordar sem input não chega).
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1
	_confere("Nino acorda na praia (_waking=false)",
		not bool(nino.get("_waking")),
		"espera=%d frames de física, Nino em %s" % [espera, str(nino.position)])
	_confere("Nino continua no chão após acordar (não caiu)",
		absf(nino.position.y - 1.0) < 0.1,
		"y=" + str(nino.position.y))

	# 3. O que fica: tábuas, pedras, arbustos.
	for t in ["Destrocos1", "Destrocos2", "Destrocos3"]:
		_confere("tábua preservada: " + t,
			inst.get_node_or_null(t) != null,
			"nó presente em " + str((inst.get_node_or_null(t) as Node3D).position) if inst.get_node_or_null(t) != null else "ausente")
	_confere("Pedra1 com filhos (adereços reconstruídos)",
		inst.get_node_or_null("Pedra1") != null and (inst.get_node_or_null("Pedra1") as Node).get_child_count() > 0,
		"Pedra1 presente com filhos")
	_confere("Arbusto1 presente",
		inst.get_node_or_null("Arbusto1") != null, "nó presente")
	_confere("GridMap intacto (1024 células)",
		(inst.get_node_or_null("GridMap") as GridMap).get_used_cells().size() == 1024,
		"células=" + str((inst.get_node_or_null("GridMap") as GridMap).get_used_cells().size()))
	_confere("BaseIlha presente",
		inst.get_node_or_null("BaseIlha") != null, "nó presente")

	# 4. Sistemas de pé: placement, crafting, dia/noite, missões.
	var placement := inst.get_node_or_null("Posicionamento") as Node
	if placement == null:
		# O nome do nó pode variar — procurar por tipo/método.
		for c in inst.get_children():
			if c.has_method("get_shelter_roofs"):
				placement = c
	_confere("placement existe e regista 0 telhados (só colocados)",
		placement != null and placement.has_method("get_shelter_roofs") and (placement as Node).call("get_shelter_roofs").size() == 0,
		"telhados=" + (str((placement as Node).call("get_shelter_roofs").size()) if placement != null else "sem placement"))
	var infos: Array = []
	if placement != null and placement.has_method("get_shelter_infos"):
		infos = (placement as Node).call("get_shelter_infos")
	print("sonda_6b: INFO get_shelter_infos() = ", infos,
		" (a entrada (3,-2) com node=null é o registo fantasma da 6B — ver relatório)")
	var recursos := inst.get_node_or_null("Recursos") as Node
	if recursos != null and recursos.has_method("get_fire_pos"):
		print("sonda_6b: INFO _fire_pos do crafting = ", recursos.call("get_fire_pos"),
			" (âncora invisível em (6,2) — ver relatório, fora do âmbito da 6B)")
	var dn := inst.get_node_or_null("CicloDiaNoite") as Node
	_confere("ciclo dia/noite existe (luz da fogueira null é aceite)",
		dn != null, "CicloDiaNoite presente")
	var missoes := inst.get_node_or_null("Missoes") as Node
	_confere("missões existem (passo 0 = destroços, por posição)",
		missoes != null and missoes.has_method("get_step_text"),
		"passo atual: " + (str(missoes.call("get_step_text")) if missoes != null else "?"))
