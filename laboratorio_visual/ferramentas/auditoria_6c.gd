extends SceneTree
## Auditoria 6C — rewiring das âncoras invisíveis (recomendação 1).
## Verifica: (a) o ponto herdado da fogueira original (15,5) e o
## abrigo fantasma (8,-5) JÁ NÃO aquecem nem abrem o crafting;
## (b) o crafting abre junto aos destroços (-22,5) e perto de uma
## fogueira REAL colocada, e só aí; (c) a receita "Fogueira forte"
## exige fogueira real; (d) o calor noturno drena no spawn, no
## ponto (15,5) e no ponto (8,-5), e enche junto a uma fogueira
## real; (e) a cadeia de missões completa-se de ponta a ponta
## (destroços → 3 coletas → tocha → cama → dormir à noite);
## (f) save/load v2 continua a funcionar. Nada é alterado no
## projeto, exceto o teste de save, que escreve e apaga
## user://ilha_save.cfg, e as construções de teste (fogueira e
## cama) que só existem nesta sessão.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_6c.gd

var _main: Node3D
var _erros := 0


func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("6C: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	await _acordar()
	_verificar_base()
	await _teste_fantasmas()
	await _teste_fogueira_real()
	await _teste_missoes()
	await _teste_save()
	print("6C AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _acordar() -> void:
	# A introdução só termina com input de movimento (ver
	# capturar_fase9.gd): sem isto o Nino fica deitado e
	# is_busy() bloqueia a coleta e o crafting.
	var nino = _nino()
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 300:
		await physics_frame
		espera += 1
	print("6C: Nino acordado apos ", espera, " quadros de espera")
	if bool(nino.get("_intro_lying")) or bool(nino.get("_waking")):
		_falha("Nino não acordou com o input simulado")


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec():
	return _main.get_node("Recursos")


func _pos():
	return _main.get_node("Posicionamento")


func _calor():
	return _main.get_node("CalorNoite")


func _dia():
	return _main.get_node("CicloDiaNoite")


func _mis():
	return _main.get_node("Missoes")


func _verificar_base() -> void:
	print("=== 6C BASE (dia) ===")
	var mis = _mis()
	print("MISSOES passo=", mis.call("get_step_index"))
	if int(mis.call("get_step_index")) != 0:
		_falha("missoes deviam comecar no passo 0")
	var calor = _calor()
	if not is_equal_approx(float(calor.call("get_warmth")), 100.0):
		_falha("calor de dia devia ser 100.0")
	var pos = _pos()
	var abrigos: Array = pos.call("get_shelter_infos")
	print("ABRIGOS reais (get_shelter_infos) = ", abrigos.size(), " (esperado 0)")
	if abrigos.size() != 0:
		_falha("abrigo fantasma (8,-5) ainda na lista de abrigos")
	var fogos: Array = pos.call("get_fire_positions")
	print("FOGUEIRAS reais = ", fogos.size(), " (esperado 0)")
	if fogos.size() != 0:
		_falha("devia haver 0 fogueiras reais no arranque")
	var rec = _rec()
	if bool(rec.call("has_real_fire")):
		_falha("has_real_fire devia ser false no arranque")


func _medir_calor(segundos: float) -> float:
	# Mede a variação do calor durante ~`segundos` (quadros de física).
	var calor = _calor()
	var antes: float = calor.call("get_warmth")
	var n: int = int(segundos * 60.0)
	for i in range(n):
		await physics_frame
	var depois: float = calor.call("get_warmth")
	return depois - antes


func _teste_fantasmas() -> void:
	print("=== 6C FANTASMAS (noite, sem tocha) ===")
	var dia = _dia()
	var nino := _nino()
	var rec = _rec()
	rec.call("debug_set_torch", false)
	dia.call("set_time_of_day", 23.0)
	for i in range(30):
		await physics_frame
	# (a) Spawn: drena (já drenava antes — controlo).
	nino.position = Vector3(0, 1.0, 0)
	var d_spawn := await _medir_calor(6.0)
	print("CALOR spawn 6 s: delta=", snappedf(d_spawn, 0.01), " (esperado ~-10)")
	if d_spawn > -5.0:
		_falha("calor nao drenou no spawn de noite (delta %s)" % str(d_spawn))
	# (b) Ponto da fogueira original (15,5): ANTES aquecia; agora drena.
	nino.position = Vector3(15, 1.0, 5)
	var d_fogo := await _medir_calor(4.0)
	print("CALOR (15,5) 4 s: delta=", snappedf(d_fogo, 0.01), " (esperado ~-6.7)")
	if d_fogo > -3.0:
		_falha("ponto fantasma (15,5) ainda aquece (delta %s)" % str(d_fogo))
	# (c) Ponto do abrigo fantasma (8,-5): ANTES aquecia; agora drena.
	nino.position = Vector3(8, 1.0, -5)
	var d_abrigo := await _medir_calor(4.0)
	print("CALOR (8,-5) 4 s: delta=", snappedf(d_abrigo, 0.01), " (esperado ~-6.7)")
	if d_abrigo > -3.0:
		_falha("abrigo fantasma (8,-5) ainda aquece (delta %s)" % str(d_abrigo))
	# (d) Crafting: fecha longe de tudo, abre nos destroços.
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame
	var perto_spawn: bool = rec.call("_near_fire")
	print("CRAFTING perto do spawn: ", perto_spawn, " (esperado false)")
	if perto_spawn:
		_falha("crafting abre no spawn sem fogueira real nem destroços")
	nino.position = Vector3(-22, 1.0, 5)
	for i in range(10):
		await physics_frame
	var perto_destrocos: bool = rec.call("_near_fire")
	print("CRAFTING nos destrocos: ", perto_destrocos, " (esperado true)")
	if not perto_destrocos:
		_falha("crafting devia abrir junto aos destroços")
	nino.position = Vector3(15, 1.0, 5)
	for i in range(10):
		await physics_frame
	var perto_fantasma: bool = rec.call("_near_fire")
	print("CRAFTING em (15,5): ", perto_fantasma, " (esperado false)")
	if perto_fantasma:
		_falha("crafting abre no ponto fantasma (15,5)")
	# (e) Receita "Fogueira forte" sem fogueira real: indisponível.
	var pode_forte: bool = rec.call("_can_craft", "fogueira")
	print("RECEITA fogueira forte sem fogueira real: ", pode_forte, " (esperado false)")
	if pode_forte:
		_falha("receita fogueira forte devia estar bloqueada sem fogueira real")
	var est: Dictionary = rec.call("_nb_entry_state", {"kind": "recipe", "id": "fogueira"})
	print("CADERNO fogueira forte: estado=", est.get("state"), " nota=", est.get("note"))
	if String(est.get("state")) != "missing":
		_falha("caderno devia mostrar a fogueira forte como indisponível")


func _teste_fogueira_real() -> void:
	print("=== 6C FOGUEIRA REAL ===")
	var dia = _dia()
	var nino := _nino()
	var rec = _rec()
	var pos = _pos()
	var calor = _calor()
	# Colocar uma fogueira real em (10,10) pelo caminho interno
	# (regista-a em _placed, como o Confirmar faria).
	pos.call("_build_solid", "fogueira", Vector2i(10, 10), 0)
	for i in range(10):
		await physics_frame
	var fogos: Array = pos.call("get_fire_positions")
	print("FOGUEIRAS reais apos colocar: ", fogos.size(), " (esperado 1)")
	if fogos.size() != 1:
		_falha("fogueira colocada não aparece em get_fire_positions")
	if not bool(rec.call("has_real_fire")):
		_falha("has_real_fire devia ser true com fogueira colocada")
	nino.position = Vector3(10, 1.0, 10)
	for i in range(10):
		await physics_frame
	var perto_fogo: bool = rec.call("_near_fire")
	print("CRAFTING junto à fogueira real: ", perto_fogo, " (esperado true)")
	if not perto_fogo:
		_falha("crafting devia abrir junto à fogueira real")
	# Receita "Fogueira forte" agora disponível (com ingredientes).
	rec.call("debug_set_inventory", {"madeira": 3, "pedra": 2})
	var pode_forte: bool = rec.call("_can_craft", "fogueira")
	print("RECEITA fogueira forte com fogueira real: ", pode_forte, " (esperado true)")
	if not pode_forte:
		_falha("receita fogueira forte devia estar disponível com fogueira real")
	# Calor: junto à fogueira real, enche (de 50 para cima).
	dia.call("set_time_of_day", 23.0)
	for i in range(30):
		await physics_frame
	calor.call("debug_set_warmth", 50.0)
	nino.position = Vector3(10, 1.0, 10)
	var d_fogo := await _medir_calor(3.0)
	print("CALOR junto à fogueira real 3 s: delta=", snappedf(d_fogo, 0.01), " (esperado ~+25)")
	if d_fogo < 15.0:
		_falha("calor nao encheu junto à fogueira real (delta %s)" % str(d_fogo))
	# Nível da fogueira forte aumenta o alcance: 9,5 -> 10,5.
	var alcance_antes: float = dia.call("get_fire_range")
	rec.call("try_craft", "fogueira")
	var alcance_depois: float = dia.call("get_fire_range")
	print("ALCANCE fogo: antes=", snappedf(alcance_antes, 0.01), " depois Nv1=", snappedf(alcance_depois, 0.01), " (esperado 9.5 -> 10.5)")
	if not is_equal_approx(alcance_depois, 10.5):
		_falha("alcance devia ser 10.5 no Nv 1, é %s" % str(alcance_depois))
	calor.call("debug_set_warmth", 100.0)
	dia.call("set_time_of_day", 10.0)
	for i in range(10):
		await physics_frame


func _coletar_folhas(n: int) -> void:
	# Coleta `n` nós de folhas reais, a teleportar o Nino para
	# junto de cada um (1 golpe cada, à mão).
	var rec = _rec()
	var nino := _nino()
	var feitos := 0
	var nos: Array = rec.call("get_nodes")
	for node in nos:
		if feitos >= n:
			break
		if String(node["type"]) != "folhas" or not bool(node["active"]):
			continue
		var p: Vector3 = node["pos"]
		nino.position = Vector3(p.x, 1.0, p.z + 1.0)
		for i in range(10):
			await physics_frame
		var antes: int = rec.call("get_total_collected")
		rec.call("collect_nearest")
		for i in range(40):
			await physics_frame
		if int(rec.call("get_total_collected")) > antes:
			feitos += 1
	print("COLETAS folhas: ", feitos, "/", n)
	if feitos < n:
		_falha("só se coletaram %d de %d nós de folhas" % [feitos, n])


func _teste_missoes() -> void:
	print("=== 6C MISSOES PONTA A PONTA ===")
	var dia = _dia()
	var nino := _nino()
	var rec = _rec()
	var mis = _mis()
	var pos = _pos()
	dia.call("set_time_of_day", 10.0)
	for i in range(10):
		await physics_frame
	# Passo 0: chegar aos destroços.
	nino.position = Vector3(-22, 1.0, 5)
	for i in range(30):
		await physics_frame
	print("MISSOES apos destrocos: passo=", mis.call("get_step_index"), " (esperado 1)")
	if int(mis.call("get_step_index")) != 1:
		_falha("passo 0 não completou nos destroços")
	# Passo 1: coletar 3 recursos.
	await _coletar_folhas(3)
	for i in range(30):
		await physics_frame
	print("MISSOES apos 3 coletas: passo=", mis.call("get_step_index"), " (esperado 2)")
	if int(mis.call("get_step_index")) != 2:
		_falha("passo 1 não completou com 3 coletas")
	# Passo 2: criar a tocha junto aos destroços (caderno abre aí).
	nino.position = Vector3(-22, 1.0, 5)
	for i in range(10):
		await physics_frame
	rec.call("debug_set_inventory", {"madeira": 2, "folhas": 1})
	var abriu: bool = false
	rec.call("open_crafting")
	for i in range(10):
		await physics_frame
	abriu = bool(rec.call("is_crafting_open"))
	print("CADERNO abre nos destrocos: ", abriu, " (esperado true)")
	if not abriu:
		_falha("caderno não abriu junto aos destroços")
	var ok_tocha: bool = rec.call("try_craft", "tocha")
	print("TOCHA criada: ", ok_tocha, " has_torch=", rec.call("has_torch"))
	if not ok_tocha or not bool(rec.call("has_torch")):
		_falha("tocha não foi criada nos destroços")
	for i in range(30):
		await physics_frame
	print("MISSOES apos tocha: passo=", mis.call("get_step_index"), " (esperado 3)")
	if int(mis.call("get_step_index")) != 3:
		_falha("passo 2 não completou com a tocha")
	# Passo 3: criar a cama (posicionamento) e confirmar no spawn.
	rec.call("debug_set_inventory", {"madeira": 4, "folhas": 4})
	var ok_cama: bool = rec.call("try_craft", "cama")
	print("CAMA try_craft: ", ok_cama, " a colocar=", pos.call("is_placing"))
	if not ok_cama or not bool(pos.call("is_placing")):
		_falha("cama não entrou em modo de posicionamento")
	nino.position = Vector3(0, 1.0, 0)
	for i in range(30):
		await physics_frame
	var ok_conf: bool = pos.call("confirm_placement")
	print("CAMA confirmada: ", ok_conf)
	for i in range(60):
		await physics_frame
	print("MISSOES apos cama: passo=", mis.call("get_step_index"), " bed_built=", rec.call("bed_built"), " (esperado 4 / true)")
	if not bool(rec.call("bed_built")):
		_falha("cama não ficou construída após Confirmar")
	if int(mis.call("get_step_index")) != 4:
		_falha("passo 3 não completou com a cama")
	# Passo 4: dormir na cama à noite, até de manhã.
	var camas: Array = rec.call("get_bed_positions")
	print("CAMAS: ", camas)
	if camas.is_empty():
		_falha("sem cama registada para dormir")
		return
	var cama: Vector3 = camas[0]
	dia.call("set_time_of_day", 22.0)
	for i in range(30):
		await physics_frame
	nino.position = Vector3(cama.x, 1.0, cama.z + 1.5)
	for i in range(30):
		await physics_frame
	var horas: float = mis.call("_hours_until_morning")
	var ok_sono: bool = mis.call("_begin_sleep", horas)
	print("SONO começou: ", ok_sono, " horas até às 06:00=", snappedf(horas, 0.01))
	if not ok_sono:
		_falha("sono não começou junto à cama às 22:00")
		return
	var tentativas := 0
	# Ciclo de 15 min: dormir a janela inteira leva ~20 s reais de
	# avanco visivel (antes ~8 s) — a espera tem de acompanhar.
	while tentativas < 160:
		for i in range(30):
			await physics_frame
		tentativas += 1
		if not bool(mis.call("is_sleeping")) and int(mis.call("get_step_index")) >= 5:
			break
	print("MISSOES apos sono: passo=", mis.call("get_step_index"), " hora=", snappedf(float(dia.call("get_hour")), 0.01), " (esperado 5, ~06:00)")
	if int(mis.call("get_step_index")) < 5:
		_falha("passo 4 não completou após dormir até de manhã")
	# Esperar o acordar terminar (wake_up_to desliza o Nino até
	# ao lado da cama ~1,5 s): senão a animação ainda a correr
	# arrastava o Nino depois do load do teste de save.
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 300:
		await physics_frame
		espera += 1
	print("6C: acordar apos o sono terminado apos ", espera, " quadros")
	dia.call("set_time_of_day", 10.0)
	for i in range(30):
		await physics_frame


func _teste_save() -> void:
	print("=== 6C SAVE/LOAD v2 ===")
	var save = _main.get_node("GuardarJogo")
	var nino := _nino()
	nino.position = Vector3(5, 1.0, 5)
	for i in range(10):
		await physics_frame
	var ok_a: bool = save.call("save_game", true)
	print("save: ok=", ok_a)
	if not ok_a:
		_falha("save_game falhou")
	nino.position = Vector3(10, 1.0, 10)
	var ok_load: bool = save.call("load_game")
	print("load: ok=", ok_load, " nino=", nino.position, " (esperado (5,1,5))")
	if not ok_load or absf(nino.position.x - 5.0) > 0.01 or absf(nino.position.z - 5.0) > 0.01:
		_falha("load devia repor o Nino em (5,1,5)")
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame
