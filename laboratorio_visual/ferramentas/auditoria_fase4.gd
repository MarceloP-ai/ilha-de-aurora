extends SceneTree
## Auditoria Fase 4 — vento do item 8 na vegetação de PRODUÇÃO.
## Verifica: copas dos 6 arbustos da ilha principal com o shader de
## vento (força 0.7, amplitude 0.06, altura 0.6, base_y -0.3, base
## presa: rotação zero, sem balanço por código no _process);
## troncos, pedras e madeira SEM vento (StandardMaterial); setor
## (tufos, arbustos, flores, copas) ainda com vento 0.7 e pedras/
## troncos do setor sem vento; ilha intacta (5184 células, terra
## 2793), setor integrado (ponte, limite leste 55,0), missões passo
## 0, calor 100 de dia e drenagem noturna, save/load v2 no spawn,
## 25/25 ícones em ui/icons/. Nada é alterado no projeto, exceto o
## teste de save, que escreve e apaga user://ilha_save.cfg.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_fase4.gd

const SHADER_VENTO := "res://laboratorio_visual/shaders/vento_vegetacao.gdshader"

var _main: Node3D
var _erros := 0


func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FASE4: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	_verificar_vento_ilha()
	_verificar_vento_setor()
	_verificar_meshlib()
	_medir_ilha()
	_verificar_setor()
	_spawn_e_sistemas()
	_verificar_icones()
	await _teste_save_spawn()
	await _teste_calor_noite()
	print("FASE4 AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _eh_vento(mat: Material, forca_esperada: float) -> bool:
	if not (mat is ShaderMaterial):
		return false
	var sm := mat as ShaderMaterial
	if sm.shader == null or sm.shader.resource_path != SHADER_VENTO:
		return false
	if not is_equal_approx(float(sm.get_shader_parameter("wind_strength")), forca_esperada):
		return false
	if not is_equal_approx(float(sm.get_shader_parameter("wind_amplitude")), 0.06):
		return false
	return true


func _verificar_vento_ilha() -> void:
	print("=== FASE4 VENTO — ILHA PRINCIPAL (6 arbustos) ===")
	# Deslocamento teórico máximo no topo: 0,06 × 0,7 × (0,65+0,35) = 0,042 m.
	print("deslocamento teorico max no topo (forca 0.7) = 0.042 m; base presa (h=0)")
	for n in range(1, 7):
		var nome := "Arbusto%d" % n
		var body := _main.get_node_or_null(nome) as StaticBody3D
		if body == null:
			_falha(nome + " em falta")
			continue
		var copa: MeshInstance3D = null
		var tronco: MeshInstance3D = null
		for filho in body.get_children():
			if filho is MeshInstance3D:
				var mi := filho as MeshInstance3D
				if is_equal_approx(mi.position.y, 1.8):
					copa = mi
				elif is_equal_approx(mi.position.y, 1.25):
					tronco = mi
		if copa == null:
			_falha(nome + ": copa em falta")
			continue
		var mat_copa := (copa.mesh as BoxMesh).material
		print(nome, ": copa mat=", mat_copa.get_class() if mat_copa != null else "null",
			" vento07=", _eh_vento(mat_copa, 0.7),
			" altura=", (mat_copa as ShaderMaterial).get_shader_parameter("altura") if mat_copa is ShaderMaterial else "-",
			" base_y=", (mat_copa as ShaderMaterial).get_shader_parameter("base_y") if mat_copa is ShaderMaterial else "-",
			" rot=", copa.rotation, " pos=", copa.position)
		if not _eh_vento(mat_copa, 0.7):
			_falha(nome + ": copa sem shader de vento 0.7")
		elif mat_copa is ShaderMaterial:
			var sm := mat_copa as ShaderMaterial
			if not is_equal_approx(float(sm.get_shader_parameter("altura")), 0.6):
				_falha(nome + ": altura devia ser 0.6")
			if not is_equal_approx(float(sm.get_shader_parameter("base_y")), -0.3):
				_falha(nome + ": base_y devia ser -0.3")
			if bool(sm.get_shader_parameter("usar_cor_vertice")):
				_falha(nome + ": usar_cor_vertice devia ser false (BoxMesh sem ARRAY_COLOR)")
		# Base presa: sem rotação por código (o balanço antigo do _process foi removido).
		if not copa.rotation.is_equal_approx(Vector3.ZERO):
			_falha(nome + ": copa com rotacao (balanco por codigo ainda ativo?): " + str(copa.rotation))
		if not copa.position.is_equal_approx(Vector3(0, 1.8, 0)):
			_falha(nome + ": copa fora da posicao (0,1.8,0): " + str(copa.position))
		if tronco == null:
			_falha(nome + ": tronco em falta")
			continue
		var mat_tronco := (tronco.mesh as BoxMesh).material
		print(nome, ": tronco mat=", mat_tronco.get_class() if mat_tronco != null else "null",
			" (esperado StandardMaterial3D, SEM vento)")
		if not (mat_tronco is StandardMaterial3D):
			_falha(nome + ": tronco devia ser StandardMaterial3D (sem vento)")
	# Pedras e tábuas: SEM vento.
	for nome in ["Pedra1", "Pedra2", "Pedra3", "Pedra4", "Pedra5", "Pedra6", "Pedra7",
			"Destrocos1", "Destrocos2", "Destrocos3"]:
		var body := _main.get_node_or_null(nome) as StaticBody3D
		if body == null:
			_falha(nome + " em falta")
			continue
		var ok := true
		for filho in body.get_children():
			if filho is MeshInstance3D:
				var m := (filho as MeshInstance3D).mesh
				if m is BoxMesh and not ((m as BoxMesh).material is StandardMaterial3D):
					ok = false
		print(nome, ": StandardMaterial (sem vento)=", ok)
		if not ok:
			_falha(nome + ": devia ser StandardMaterial3D (sem vento)")


func _verificar_vento_setor() -> void:
	print("=== FASE4 VENTO — SETOR (MultiMesh, ja com vento 0.7 desde a Fase 2) ===")
	var veg := _main.get_node_or_null("Setor/Ruinas/Expansao/Vegetacao") as Node3D
	if veg == null:
		_falha("Setor/Ruinas/Expansao/Vegetacao em falta")
		return
	var com_vento := 0
	var sem_vento := 0
	for filho in veg.get_children():
		if not (filho is MultiMeshInstance3D):
			continue
		var mm := filho as MultiMeshInstance3D
		var nome: String = mm.name
		var mat := mm.material_override
		var deve_ter_vento := nome.begins_with("Grama_MM") or nome.begins_with("Arbusto_MM") \
			or nome.begins_with("Flor_MM") or nome.begins_with("ArvoreCopa_MM") \
			or nome == "DemoFlores"
		if deve_ter_vento:
			com_vento += 1
			print(nome, ": vento07=", _eh_vento(mat, 0.7), " instancias=", mm.multimesh.instance_count)
			if not _eh_vento(mat, 0.7):
				_falha(nome + ": vegetacao do setor sem vento 0.7")
		else:
			sem_vento += 1
			print(nome, ": mat=", mat.get_class() if mat != null else "null",
				" (esperado StandardMaterial3D, SEM vento)")
			if not (mat is StandardMaterial3D):
				_falha(nome + ": pedras/troncos do setor deviam ser StandardMaterial3D")
	print("setor: MultiMesh com vento=", com_vento, " sem vento=", sem_vento)
	if com_vento == 0:
		_falha("nenhum MultiMesh de vegetacao com vento no setor")


func _verificar_meshlib() -> void:
	print("=== FASE4 MESHLIBRARY (intacta, vertex colors Fase 3) ===")
	var lib := load("res://mesh_library.res") as MeshLibrary
	print("itens=", lib.get_item_count(), " (esperado 6)")
	if lib.get_item_count() != 6:
		_falha("MeshLibrary devia ter 6 itens, tem %d" % lib.get_item_count())
	for id in range(lib.get_item_count()):
		var mesh: Mesh = lib.get_item_mesh(id)
		var nome: String = lib.get_item_name(id)
		var tem_cor := false
		if mesh != null:
			for s in range(mesh.get_surface_count()):
				var arr: Array = mesh.surface_get_arrays(s)
				if arr[Mesh.ARRAY_COLOR] != null:
					tem_cor = true
		print("item ", id, " ", nome, ": ARRAY_COLOR=", tem_cor)
		if id in [0, 1, 4, 5] and not tem_cor:
			_falha("item %d (%s) perdeu ARRAY_COLOR" % [id, nome])
		if id in [2, 3] and tem_cor:
			_falha("item %d (%s) NAO devia ter ARRAY_COLOR" % [id, nome])


func _medir_ilha() -> void:
	print("=== FASE4 ILHA INTACTA ===")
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
	print("NINO spawn=", nino.position, " island_limit_east=", nino.get("island_limit_east"))
	if not is_equal_approx(float(nino.get("island_limit_east")), 55.0):
		_falha("island_limit_east devia ser 55.0, e %s" % str(nino.get("island_limit_east")))


func _verificar_setor() -> void:
	print("=== FASE4 SETOR INTEGRADO ===")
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


func _spawn_e_sistemas() -> void:
	print("=== FASE4 SPAWN / SISTEMAS (dia) ===")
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


func _verificar_icones() -> void:
	print("=== FASE4 ICONES ===")
	var dir := DirAccess.open("res://ui/icons")
	if dir == null:
		_falha("ui/icons nao abre")
		return
	var n := 0
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if f.ends_with(".png"):
			n += 1
		f = dir.get_next()
	dir.list_dir_end()
	print("icones PNG em ui/icons/ = ", n, " (esperado 25)")
	if n != 25:
		_falha("deviam ser 25 icones, sao %d" % n)


func _teste_save_spawn() -> void:
	print("=== FASE4 SAVE/LOAD v2 (spawn) ===")
	var save := _main.get_node("GuardarJogo")
	var nino := _main.get_node("Nino") as Node3D
	var ok_a: bool = save.call("save_game", true)
	print("save no spawn: ok=", ok_a)
	if not ok_a:
		_falha("save_game no spawn falhou")
	nino.position = Vector3(10, 1.0, 10)
	var ok_load_a: bool = save.call("load_game")
	print("load apos save no spawn: ok=", ok_load_a, " nino=", nino.position, " (esperado (0,1,0))")
	if not ok_load_a or absf(nino.position.x) > 0.01 or absf(nino.position.z) > 0.01:
		_falha("load devia repor o Nino no spawn, esta em %s" % str(nino.position))
	nino.position = Vector3(0, 1.0, 0)
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame


func _teste_calor_noite() -> void:
	print("=== FASE4 CALOR NOTURNO ===")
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
