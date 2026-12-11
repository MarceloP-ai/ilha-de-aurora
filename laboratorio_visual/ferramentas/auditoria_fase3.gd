extends SceneTree
## Auditoria Fase 3 — vertex colors nos tiles de PRODUÇÃO (main.tscn).
## Verifica: ilha intacta (5184 células, terra 2793), setor integrado
## (ponte, limite leste 55,0), missões passo 0, calor 100 de dia e
## drenagem noturna, save/load v2 no spawn, 25/25 ícones em ui/icons/,
## e RELATA (sem falhar a auditoria) o estado das vertex colors na
## mesh_library.res: itens do chão com ARRAY_COLOR + material com
## vertex_color_use_as_albedo=true; água (2) e espuma (3) SEM vertex
## colors. Nada é alterado no projeto, exceto o teste de save, que
## escreve e apaga user://ilha_save.cfg.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_fase3.gd

var _main: Node3D
var _erros := 0


func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FASE3: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	_verificar_meshlib()
	_medir_ilha()
	_verificar_setor()
	_spawn_e_sistemas()
	_verificar_icones()
	await _teste_save_spawn()
	await _teste_calor_noite()
	print("FASE3 AUDITORIA: erros=", _erros)
	quit(0 if _erros == 0 else 1)


func _verificar_meshlib() -> void:
	print("=== FASE3 MESHLIBRARY (vertex colors) ===")
	var lib := load("res://mesh_library.res") as MeshLibrary
	print("itens=", lib.get_item_count(), " (esperado 6)")
	if lib.get_item_count() != 6:
		_falha("MeshLibrary devia ter 6 itens, tem %d" % lib.get_item_count())
	for id in range(lib.get_item_count()):
		var mesh: Mesh = lib.get_item_mesh(id)
		var nome: String = lib.get_item_name(id)
		var tem_cor := false
		var cores_unicas := {}
		var aabb := AABB()
		if mesh != null:
			aabb = mesh.get_aabb()
			for s in range(mesh.get_surface_count()):
				var arr: Array = mesh.surface_get_arrays(s)
				if arr[Mesh.ARRAY_COLOR] != null:
					tem_cor = true
					var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
					for c in cols:
						cores_unicas["%.3f,%.3f,%.3f" % [c.r, c.g, c.b]] = true
		var mat := mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
		var flag := false
		if mat is StandardMaterial3D:
			flag = (mat as StandardMaterial3D).vertex_color_use_as_albedo
		elif mat is ShaderMaterial:
			flag = false
		print("item ", id, " ", nome, ": mesh=", mesh.get_class() if mesh != null else "null",
			" superficies=", mesh.get_surface_count() if mesh != null else 0,
			" ARRAY_COLOR=", tem_cor, " cores_unicas=", cores_unicas.keys(),
			" vc_flag=", flag, " aabb=", aabb)
		# Chão (0,1,4,5): vertex colors obrigatórias; água (2) e espuma (3): proibidas.
		if id in [0, 1, 4, 5]:
			if not tem_cor:
				print("INFO VC: item ", id, " (", nome, ") ainda SEM ARRAY_COLOR (biblioteca antiga)")
			if not flag:
				print("INFO VC: item ", id, " (", nome, ") material sem vertex_color_use_as_albedo")
			if not aabb.is_equal_approx(AABB(Vector3(-0.5, -0.5, -0.5), Vector3(1, 1, 1))):
				_falha("item %d (%s) com AABB inesperado: %s" % [id, nome, str(aabb)])
		else:
			if tem_cor:
				_falha("item %d (%s) NAO devia ter ARRAY_COLOR" % [id, nome])
			if flag:
				_falha("item %d (%s) NAO devia ter vertex_color_use_as_albedo" % [id, nome])


func _medir_ilha() -> void:
	print("=== FASE3 ILHA INTACTA ===")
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
	print("=== FASE3 SETOR INTEGRADO ===")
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
	print("=== FASE3 SPAWN / SISTEMAS (dia) ===")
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
	print("=== FASE3 ICONES ===")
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
	print("=== FASE3 SAVE/LOAD v2 (spawn) ===")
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
	print("=== FASE3 CALOR NOTURNO ===")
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
