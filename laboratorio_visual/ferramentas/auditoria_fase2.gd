extends SceneTree
## Auditoria Fase 2 — setor integrado em PRODUÇÃO (main.tscn).
## Instancia res://scenes/main.tscn e verifica: ilha intacta
## (5184 células, terra 2793), setor presente e ligado (ponte,
## guarda norte, limite leste 55,0, base à face, 0 rótulos),
## missões passo 0, calor 100 de dia e drenagem noturna, save/
## load v2 no spawn E no setor, e que Exploracao.tscn continua
## a funcionar sem duplicar o setor (1 só "Setor", dentro de
## Ilha). Nada é alterado no projeto, exceto o teste de save,
## que escreve e apaga user://ilha_save.cfg.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_fase2.gd

var _main: Node3D
var _erros := 0


func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FASE2: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	_medir_ilha()
	_verificar_setor()
	_spawn_e_sistemas()
	await _teste_save_setor()
	await _teste_calor_noite()
	await _testar_exploracao()
	print("FASE2 AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _medir_ilha() -> void:
	print("=== FASE2 ILHA INTACTA ===")
	var grid := _main.get_node("GridMap") as GridMap
	var cells := grid.get_used_cells()
	var terra_n := 0
	for c in cells:
		var item: int = grid.get_cell_item(c)
		if item != 2 and item != 3:
			terra_n += 1
	print("celulas=", cells.size(), " terra=", terra_n, " (esperado 5184 / 2793)")
	if cells.size() != 5184:
		_falha("GridMap devia ter 5184 celulas, tem %d" % cells.size())
	if terra_n != 2793:
		_falha("terra devia ser 2793 m2, e %d" % terra_n)
	var nino := _main.get_node("Nino") as CharacterBody3D
	print("NINO spawn=", nino.position, " island_limit=", nino.get("island_limit"), " island_limit_east=", nino.get("island_limit_east"))
	if not is_equal_approx(float(nino.get("island_limit_east")), 55.0):
		_falha("island_limit_east devia ser 55.0, e %s" % str(nino.get("island_limit_east")))


func _contar_rotulos(no: Node) -> int:
	var n := 0
	if no == null:
		return 0
	for filho in no.get_children():
		if filho is Label3D:
			n += 1
		else:
			n += _contar_rotulos(filho)
	return n


func _verificar_setor() -> void:
	print("=== FASE2 SETOR INTEGRADO ===")
	var setor := _main.get_node_or_null("Setor") as Node3D
	if setor == null:
		_falha("Setor em falta em main.tscn")
		return
	print("Setor pos=", setor.position, " (esperado (46,0,0))")
	if not setor.position.is_equal_approx(Vector3(46, 0, 0)):
		_falha("Setor devia estar a (46,0,0), esta em %s" % str(setor.position))
	var ponte := _main.get_node_or_null("Ponte") as Node3D
	if ponte == null:
		_falha("Ponte em falta")
	else:
		var tabuas := ponte.get_node_or_null("Tabuas") as MeshInstance3D
		var cols := 0
		for filho in ponte.get_children():
			if filho is StaticBody3D:
				cols += 1
		print("Ponte: tabuas=", tabuas != null, " colisores=", cols, " (esperado 5)")
		if tabuas == null or cols != 5:
			_falha("ponte incompleta (tabuas=%s, colisores=%d)" % [str(tabuas != null), cols])
	var guarda := _main.get_node_or_null("GuardaNorte") as Node3D
	print("GuardaNorte=", guarda != null, " pos=", guarda.position if guarda != null else "?")
	if guarda == null:
		_falha("GuardaNorte em falta")
	var base := _main.get_node_or_null("Setor/Ruinas/Expansao/BaseSetor") as Node3D
	if base == null:
		_falha("BaseSetor em falta")
	else:
		# Posição local no Setor (offset +46): aresta oeste global
		# = 46 + pos.x - 10,5 (base 21 de largura). Esperado 36,5.
		var aresta_oeste := 46.0 + base.position.x - 10.5
		print("BaseSetor pos local=", base.position, " aresta oeste global=", aresta_oeste, " (esperado 36,5)")
		if not is_equal_approx(aresta_oeste, 36.5):
			_falha("BaseSetor devia encontrar a base da ilha a 36,5, esta a %s" % str(aresta_oeste))
	var rotulos := _contar_rotulos(setor)
	print("Rotulos no setor=", rotulos, " (esperado 0)")
	if rotulos != 0:
		_falha("setor ainda tem %d rotulos de laboratorio" % rotulos)
	if _main.get_node_or_null("Setor/Ruinas/Expansao/Sol") != null:
		_falha("Sol do setor nao foi removido")
	if _main.get_node_or_null("Setor/Ruinas/Expansao/Camera3D") != null:
		_falha("Camera3D do setor nao foi removida")
	if _main.get_node_or_null("Setor/Ruinas/Expansao/WorldEnvironment") != null:
		_falha("WorldEnvironment do setor nao foi removido")
	var teto := _main.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	if teto == null:
		_falha("CavernaTeto em falta")
	else:
		var m := teto.material_override as StandardMaterial3D
		print("CavernaTeto alfa=", m.albedo_color.a, " (esperado 1,0 fora da caverna)")
		if not is_equal_approx(m.albedo_color.a, 1.0):
			_falha("teto devia estar opaco fora da caverna")
	# Água contínua: célula de água da ilha a x=35 e do setor
	# (canal local -10) a x=36, ambas a z=0, y=-1.
	var grid_ilha := _main.get_node("GridMap") as GridMap
	var grid_setor := _main.get_node("Setor/Ruinas/Expansao/GridMap") as GridMap
	var agua_ilha: int = grid_ilha.get_cell_item(Vector3i(35, -1, 0))
	var agua_setor: int = grid_setor.get_cell_item(Vector3i(-10, -1, 0))
	print("Agua continua: ilha x=35 item=", agua_ilha, " setor local x=-10 item=", agua_setor, " (esperado 2 ou 3)")
	if agua_ilha != 2 and agua_ilha != 3:
		_falha("sem agua da ilha a x=35 (item %d)" % agua_ilha)
	if agua_setor != 2 and agua_setor != 3:
		_falha("sem agua do setor no canal (item %d)" % agua_setor)


func _spawn_e_sistemas() -> void:
	print("=== FASE2 SPAWN / SISTEMAS (dia) ===")
	var nino := _main.get_node("Nino") as CharacterBody3D
	print("NINO pos=", nino.position, " is_on_floor=", nino.is_on_floor())
	if not nino.is_on_floor():
		_falha("Nino nao esta no chao no spawn")
	if absf(nino.position.x) > 0.01 or absf(nino.position.z) > 0.01 or absf(nino.position.y - 1.0) > 0.05:
		_falha("Nino devia acordar em (0,1,0), esta em %s" % str(nino.position))
	var mis := _main.get_node("Missoes")
	print("MISSOES passo=", mis.call("get_step_index"), " texto=", mis.call("get_step_text"))
	if int(mis.call("get_step_index")) != 0:
		_falha("missoes deviam comecar no passo 0")
	var calor := _main.get_node("CalorNoite")
	print("CALOR (dia) = ", calor.call("get_warmth"))
	if not is_equal_approx(float(calor.call("get_warmth")), 100.0):
		_falha("calor de dia devia ser 100.0")
	var dia_noite := _main.get_node("CicloDiaNoite")
	print("HORA = ", dia_noite.call("get_hour"))


func _teste_save_setor() -> void:
	print("=== FASE2 SAVE/LOAD v2 (spawn + setor) ===")
	var save := _main.get_node("GuardarJogo")
	var nino := _main.get_node("Nino") as Node3D
	# (a) Guardar no spawn, carregar: volta ao spawn.
	var ok_a: bool = save.call("save_game", true)
	print("save no spawn: ok=", ok_a)
	if not ok_a:
		_falha("save_game no spawn falhou")
	nino.position = Vector3(10, 1.0, 10)
	var ok_load_a: bool = save.call("load_game")
	print("load apos save no spawn: ok=", ok_load_a, " nino=", nino.position, " (esperado (0,1,0))")
	if not ok_load_a or absf(nino.position.x) > 0.01 or absf(nino.position.z) > 0.01:
		_falha("load devia repor o Nino no spawn, esta em %s" % str(nino.position))
	# (b) Guardar DENTRO do setor (caverna), carregar: volta ao setor.
	nino.position = Vector3(49, 1.0, -5.5)
	for i in range(10):
		await physics_frame
	var ok_b: bool = save.call("save_game", true)
	print("save no setor (49,1,-5,5): ok=", ok_b)
	if not ok_b:
		_falha("save_game no setor falhou")
	nino.position = Vector3(0, 1.0, 0)
	var ok_load_b: bool = save.call("load_game")
	print("load apos save no setor: ok=", ok_load_b, " nino=", nino.position, " (esperado (49,1,-5,5))")
	if not ok_load_b or absf(nino.position.x - 49.0) > 0.01 or absf(nino.position.z + 5.5) > 0.01:
		_falha("load devia repor o Nino no setor (49,1,-5,5), esta em %s" % str(nino.position))
	nino.position = Vector3(0, 1.0, 0)
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame


func _teste_calor_noite() -> void:
	print("=== FASE2 CALOR NOTURNO ===")
	var dia_noite := _main.get_node("CicloDiaNoite")
	var calor := _main.get_node("CalorNoite")
	var nino := _main.get_node("Nino") as Node3D
	dia_noite.call("set_time_of_day", 23.0)
	for i in range(30):
		await physics_frame
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame
	var antes: float = calor.call("get_warmth")
	for i in range(360):
		await physics_frame
	var depois: float = calor.call("get_warmth")
	print("CALOR noite no spawn: antes=", snappedf(antes, 0.01), " depois de ~6 s=", snappedf(depois, 0.01), " (esperado cair ~10)")
	if depois >= antes:
		_falha("calor nao caiu de noite no spawn (antes %s, depois %s)" % [str(antes), str(depois)])
	dia_noite.call("set_time_of_day", 10.0)
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame


func _testar_exploracao() -> void:
	print("=== FASE2 EXPLORACAO.TSCN (sem duplicar o setor) ===")
	var packed := load("res://laboratorio_visual/ilha/Exploracao.tscn") as PackedScene
	if packed == null:
		_falha("não foi possível carregar Exploracao.tscn")
		return
	var exp := packed.instantiate() as Node3D
	root.add_child(exp)
	for i in range(60):
		await process_frame
	# Contar nós "Setor" em toda a árvore (devia ser 1, dentro de Ilha).
	_contagem_nome = 0
	_contar_nome_rec(exp, "Setor")
	var setores := _contagem_nome
	print("Nos 'Setor' em Exploracao.tscn=", setores, " (esperado 1)")
	if setores != 1:
		_falha("Exploracao.tscn tem %d setores (duplicado?)" % setores)
	var setor_ilha := exp.get_node_or_null("Ilha/Setor") as Node3D
	var setor_raiz := exp.get_node_or_null("Setor") as Node3D
	print("Setor em Ilha/Setor=", setor_ilha != null, " | Setor na raiz=", setor_raiz != null, " (esperado true/false)")
	if setor_ilha == null or setor_raiz != null:
		_falha("setor devia estar só em Ilha/Setor")
	var ponte := exp.get_node_or_null("Ilha/Ponte") as Node3D
	var nino := exp.get_node_or_null("Ilha/Nino") as CharacterBody3D
	print("Ponte em Ilha/Ponte=", ponte != null, " island_limit_east=", nino.get("island_limit_east") if nino != null else "?")
	if ponte == null:
		_falha("ponte integrada em falta na Exploracao")
	if nino == null or not is_equal_approx(float(nino.get("island_limit_east")), 55.0):
		_falha("island_limit_east na Exploracao devia ser 55.0")
	exp.queue_free()


var _contagem_nome := 0


func _contar_nome_rec(no: Node, nome: String) -> void:
	if no.name == nome:
		_contagem_nome += 1
	for filho in no.get_children():
		_contar_nome_rec(filho, nome)
