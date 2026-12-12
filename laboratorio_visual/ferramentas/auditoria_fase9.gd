extends SceneTree
## Auditoria Fase 9 — varredura final da integração lab -> produção.
## Re-verifica tudo o que as Fases 1-8 deixaram (ilha 60x60, setor,
## MultiMesh, vento, vertex colors, estrelas, mesh_library, spawn,
## missões passo 0, calor, save/load, ícones 26/26, colisão) e soma:
## - migração de save v1 -> v2 (posição do Nino ×2,5; âncora da
##   fogueira (6,2) -> (15,5); outro fire_pos fica onde está);
## - save/load v2 com o Nino longe do spawn (ida e volta exata);
## - calor à noite junto à âncora invisível movida (15,1,5):
##   aquece (registo honesto — a 6C não re-fez as âncoras);
## - corredor z=0 spawn->ponte livre de nós de pedra (as pedras
##   de (4,1,0)/(25,1,0) foram movidas para z=2 depois da Fase 9);
## - divergência do estado desativado do botão circular
##   (TemaBase circ_d vs botao_circular.tscn — decisão pendente).
## Nada é alterado no projeto, exceto o teste de save, que escreve
## e apaga user://ilha_save.cfg.
## Uso:
##   godot --headless --path . -s res://laboratorio_visual/ferramentas/auditoria_fase9.gd

const SHADER_VENTO := "res://laboratorio_visual/shaders/vento_vegetacao.gdshader"

var _main: Node3D
var _erros := 0


func _falha(msg: String) -> void:
	_erros += 1
	print("FALHA: ", msg)


func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("FASE9: não foi possível carregar main.tscn")
		quit(1)
		return
	_main = packed.instantiate() as Node3D
	root.add_child(_main)
	for i in range(120):
		await process_frame
	for i in range(30):
		await physics_frame
	_verificar_props_multimesh()
	_verificar_vento_setor()
	_verificar_estrelas()
	_verificar_meshlib()
	_medir_ilha()
	_verificar_setor()
	_spawn_e_sistemas()
	_verificar_icones()
	_verificar_nos_pedra_corredor()
	_verificar_botao_desativado()
	_contar_nos()
	await _teste_colisao()
	await _teste_save_v2()
	await _teste_migracao_v1()
	await _teste_calor_noite()
	await _teste_calor_ancora()
	print("FASE9 AUDITORIA: erros=", _erros)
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


func _verificar_props_multimesh() -> void:
	print("=== FASE9 PROPS — ILHA PRINCIPAL (22 MeshInstance3D -> 6 MultiMesh) ===")
	var corpos: Array = [
		["Pedra1", Vector3(-7.5, 1.35, 5), 0.4, Vector3(1.0, 0.7, 0.9), Vector3.ZERO],
		["Pedra2", Vector3(16.25, 1.45, -11.25), -0.3, Vector3(0.8, 0.9, 0.8), Vector3.ZERO],
		["Pedra3", Vector3(5, 1.25, 10), 0.9, Vector3(1.1, 0.5, 0.7), Vector3.ZERO],
		["Pedra4", Vector3(-12.5, 1.3, -2.5), 0.2, Vector3(0.7, 0.6, 0.8), Vector3.ZERO],
		["Pedra5", Vector3(-20, 1.35, -12.5), -0.5, Vector3(0.9, 0.7, 0.8), Vector3.ZERO],
		["Pedra6", Vector3(22.5, 1.3, 15), 0.7, Vector3(1.0, 0.6, 0.9), Vector3.ZERO],
		["Pedra7", Vector3(-2.5, 1.3, 22.5), 0.1, Vector3(0.8, 0.6, 0.8), Vector3.ZERO],
		["Arbusto1", Vector3(-5, 0, -7.5), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Arbusto2", Vector3(10, 0, 2.5), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Arbusto3", Vector3(2.5, 0, -10), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Arbusto4", Vector3(-15, 0, -20), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Arbusto5", Vector3(5, 0, -22.5), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Arbusto6", Vector3(-22.5, 0, -7.5), 0.0, Vector3(0.75, 1.4, 0.75), Vector3(0, 1.7, 0)],
		["Destrocos1", Vector3(-10, 1.09, 7.5), 0.5, Vector3(1.8, 0.18, 0.45), Vector3.ZERO],
		["Destrocos2", Vector3(-16.25, 1.09, 11.25), -0.4, Vector3(1.5, 0.18, 0.4), Vector3.ZERO],
		["Destrocos3", Vector3(-20, 1.09, -5), 0.9, Vector3(1.6, 0.18, 0.45), Vector3.ZERO],
	]
	var n_mesh := 0
	for c in corpos:
		var nome: String = c[0]
		var body := _main.get_node_or_null(nome) as StaticBody3D
		if body == null:
			_falha(nome + " em falta (corpo de colisao)")
			continue
		if not body.position.is_equal_approx(c[1] as Vector3):
			_falha(nome + ": posicao mudou: " + str(body.position))
		if not is_equal_approx(body.rotation.y, float(c[2])):
			_falha(nome + ": rotacao mudou: " + str(body.rotation.y))
		var formas := 0
		for filho in body.get_children():
			if filho is MeshInstance3D:
				n_mesh += 1
				_falha(nome + ": ainda tem MeshInstance3D filho (devia ser so colisao)")
			if filho is CollisionShape3D:
				formas += 1
				var shape := filho as CollisionShape3D
				var bs := shape.shape as BoxShape3D
				if bs == null or not bs.size.is_equal_approx(c[3] as Vector3):
					_falha(nome + ": forma de colisao com tamanho errado: " + str(bs.size if bs != null else null))
				if not shape.position.is_equal_approx(c[4] as Vector3):
					_falha(nome + ": forma de colisao fora do sitio: " + str(shape.position))
		if formas != 1:
			_falha(nome + ": devia ter 1 CollisionShape3D, tem %d" % formas)
	print("corpos de colisao: 16 verificados; MeshInstance3D filhos restantes=", n_mesh, " (esperado 0)")
	if n_mesh != 0:
		_falha("ainda ha MeshInstance3D dentro dos corpos dos aderecos")
	var mms: Array = [
		["Pedra_MM_0", 4, Vector3.ONE, "standard"],
		["Pedra_MM_1", 3, Vector3.ONE, "standard"],
		["Tronco_MM", 6, Vector3.ONE, "standard"],
		["Copa_MM_0", 5, Vector3(0.75, 0.6, 0.75), "vento"],
		["Copa_MM_1", 1, Vector3(0.75, 0.6, 0.75), "vento"],
		["Madeira_MM", 3, Vector3.ONE, "standard"],
	]
	var total_inst := 0
	for m in mms:
		var nome: String = m[0]
		var inst := _main.get_node_or_null(nome) as MultiMeshInstance3D
		if inst == null:
			_falha(nome + " em falta")
			continue
		var multi := inst.multimesh
		if multi == null:
			_falha(nome + ": sem MultiMesh")
			continue
		total_inst += multi.instance_count
		print(nome, ": instancias=", multi.instance_count, " (esperado ", m[1], ")",
			" use_colors=", multi.use_colors,
			" visible_instance_count=", multi.visible_instance_count,
			" transform_format_3d=", multi.transform_format == MultiMesh.TRANSFORM_3D)
		if multi.instance_count != int(m[1]):
			_falha(nome + ": instance_count devia ser %d" % int(m[1]))
		if not multi.use_colors:
			_falha(nome + ": use_colors devia ser true (item 5)")
		if multi.visible_instance_count != -1:
			_falha(nome + ": visible_instance_count devia ser -1 (todos visiveis)")
		var box := multi.mesh as BoxMesh
		if box == null or not box.size.is_equal_approx(m[2] as Vector3):
			_falha(nome + ": malha devia ser BoxMesh " + str(m[2]))
		var mat := inst.material_override
		if m[3] == "vento":
			if not _eh_vento(mat, 0.7):
				_falha(nome + ": copa sem shader de vento 0.7")
		else:
			if not (mat is StandardMaterial3D):
				_falha(nome + ": devia ser StandardMaterial3D (sem vento)")
	print("instancias MultiMesh dos aderecos=", total_inst, " (esperado 22)")
	if total_inst != 22:
		_falha("total de instancias devia ser 22")


func _verificar_vento_setor() -> void:
	print("=== FASE9 VENTO — SETOR (MultiMesh, intocado desde a Fase 2) ===")
	var veg := _main.get_node_or_null("Setor/Ruinas/Expansao/Vegetacao") as Node3D
	if veg == null:
		_falha("Setor/Ruinas/Expansao/Vegetacao em falta")
		return
	var com_vento := 0
	var sem_vento := 0
	var inst_vento := 0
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
			inst_vento += mm.multimesh.instance_count
			if not _eh_vento(mat, 0.7):
				_falha(nome + ": vegetacao do setor sem vento 0.7")
		else:
			sem_vento += 1
			if not (mat is StandardMaterial3D):
				_falha(nome + ": pedras/troncos do setor deviam ser StandardMaterial3D")
	print("setor: MultiMesh com vento=", com_vento, " (instancias=", inst_vento, ") sem vento=", sem_vento, " (esperado 9 / 4)")
	if com_vento != 9 or sem_vento != 4:
		_falha("contagem de MultiMesh do setor mudou (era 9 com vento, 4 sem)")


func _verificar_estrelas() -> void:
	print("=== FASE9 ESTRELAS (90, intactas) ===")
	var estrelas := _main.get_node_or_null("CicloDiaNoite/Estrelas") as MultiMeshInstance3D
	if estrelas == null:
		_falha("Estrelas em falta em CicloDiaNoite")
		return
	print("Estrelas: instance_count=", estrelas.multimesh.instance_count,
		" visible=", estrelas.visible, " (dia, esperado 90 / false)")
	if estrelas.multimesh.instance_count != 90:
		_falha("Estrelas deviam ter 90 instancias")
	if estrelas.visible:
		_falha("Estrelas deviam estar invisiveis de dia")


func _verificar_meshlib() -> void:
	print("=== FASE9 MESHLIBRARY (intacta, vertex colors Fase 3) ===")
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
	print("=== FASE9 ILHA 60x60 ===")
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
	print("=== FASE9 SETOR INTEGRADO ===")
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
	var teto := _main.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	if teto == null:
		_falha("CavernaTeto em falta (fade 5E)")
	else:
		var mat := teto.material_override as StandardMaterial3D
		print("CavernaTeto: alfa=", mat.albedo_color.a if mat != null else null, " (esperado 1.0 fora)")
		if mat == null or not is_equal_approx(mat.albedo_color.a, 1.0):
			_falha("alfa do teto devia ser 1.0 com o Nino fora da caverna")


func _spawn_e_sistemas() -> void:
	print("=== FASE9 SPAWN / SISTEMAS (dia) ===")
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
	print("=== FASE9 ICONES ===")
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
	print("icones PNG em ui/icons/ = ", n, " (esperado 26)")
	if n != 26:
		_falha("deviam ser 26 icones, sao %d" % n)


func _verificar_nos_pedra_corredor() -> void:
	print("=== FASE9 NOS DE PEDRA NO CORREDOR z=0 (registo, NAO se movem) ===")
	var achados: Array = []
	var pilha: Array[Node] = [_main]
	while not pilha.is_empty():
		var no := pilha.pop_back() as Node
		if no is StaticBody3D and no.name.begins_with("RecursoPedra"):
			var p := (no as Node3D).position
			if (p - Vector3(4, 1, 0)).length() < 0.01 or (p - Vector3(25, 1, 0)).length() < 0.01:
				achados.append(str(no.name, " em ", p))
		for filho in no.get_children():
			pilha.append(filho)
	for a in achados:
		print("no de pedra no corredor: ", a)
	print("nos de pedra em (4,1,0)/(25,1,0) encontrados=", achados.size(), " (esperado 0)")
	if achados.size() != 0:
		_falha("corredor z=0 devia estar livre de nos de pedra, encontrados %d" % achados.size())


func _verificar_botao_desativado() -> void:
	print("=== FASE9 BOTAO CIRCULAR — ESTADO DESATIVADO (divergencia conhecida, decisao pendente) ===")
	var tema := load("res://laboratorio_visual/ui/TemaBase.tres") as Theme
	var circ_d := tema.get_stylebox("disabled", "BotaoCircular") as StyleBoxFlat
	var cena := load("res://scenes/botao_circular.tscn") as PackedScene
	var inst := cena.instantiate() as Button
	var cena_d := inst.get_theme_stylebox("disabled") as StyleBoxFlat
	if circ_d == null or cena_d == null:
		_falha("nao foi possivel ler o estilo desativado (tema=%s cena=%s)" % [str(circ_d != null), str(cena_d != null)])
		inst.queue_free()
		return
	print("tema circ_d: bg=", circ_d.bg_color, " borda=", circ_d.border_width_left, "px cor=", circ_d.border_color)
	print("cena disabled: bg=", cena_d.bg_color, " borda=", cena_d.border_width_left, "px cor=", cena_d.border_color)
	var diverge := not circ_d.bg_color.is_equal_approx(cena_d.bg_color) \
		or circ_d.border_width_left != cena_d.border_width_left \
		or not circ_d.border_color.is_equal_approx(cena_d.border_color)
	print("diverge=", diverge, " (esperado true — registado na Fase 7, decisao pendente; NAO e falha)")
	inst.queue_free()


func _contar_nos() -> void:
	print("=== FASE9 CONTAGEM DE NOS (arvore toda) ===")
	var n_mesh := 0
	var n_mm := 0
	var n_body := 0
	var pilha: Array[Node] = [_main]
	while not pilha.is_empty():
		var no := pilha.pop_back() as Node
		if no is MeshInstance3D:
			n_mesh += 1
		elif no is MultiMeshInstance3D:
			n_mm += 1
		elif no is StaticBody3D:
			n_body += 1
		for filho in no.get_children():
			pilha.append(filho)
	print("MeshInstance3D=", n_mesh, " MultiMeshInstance3D=", n_mm, " StaticBody3D=", n_body)
	var props_mm := 0
	for nome in ["Pedra_MM_0", "Pedra_MM_1", "Tronco_MM", "Copa_MM_0", "Copa_MM_1", "Madeira_MM"]:
		if _main.get_node_or_null(nome) != null:
			props_mm += 1
	print("MultiMesh dos aderecos presentes=", props_mm, " / 6")
	if props_mm != 6:
		_falha("falta um MultiMesh dos aderecos")


func _teste_colisao() -> void:
	print("=== FASE9 COLISAO (corpo de prova r=0.25 h=1.7, como o Nino) ===")
	await _empurrar(Vector3(-7.5, 1.85, 2.0), Vector3(0, -2, 4),
		Vector3(-7.5, 1.35, 5), 0.4, Vector3(1.0, 0.7, 0.9), "Pedra1")
	await _empurrar(Vector3(-5, 1.85, -10.5), Vector3(0, -2, 4),
		Vector3(-5, 0, -7.5), 0.0, Vector3(0.75, 1.4, 0.75), "Arbusto1")


func _empurrar(inicio: Vector3, vel: Vector3, centro: Vector3, rot_y: float, tamanho: Vector3, alvo: String) -> void:
	var corpo := CharacterBody3D.new()
	corpo.name = "SondaColisao"
	corpo.position = inicio
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.25
	capsula.height = 1.7
	forma.shape = capsula
	corpo.add_child(forma)
	_main.add_child(corpo)
	corpo.velocity = vel
	var andou := false
	var penetrou := false
	var x_final := inicio.x
	for i in range(90):
		corpo.velocity = vel
		corpo.move_and_slide()
		var rel := corpo.position - centro
		var c := cos(rot_y)
		var s := sin(rot_y)
		var lx := rel.x * c - rel.z * s
		var lz := rel.x * s + rel.z * c
		var hx := tamanho.x * 0.5
		var hz := tamanho.z * 0.5
		var qx := clampf(lx, -hx, hx)
		var qz := clampf(lz, -hz, hz)
		var dist_xz := Vector2(lx - qx, lz - qz).length()
		var dentro_y := corpo.position.y - 0.85 < centro.y + tamanho.y * 0.5 \
			and corpo.position.y + 0.85 > centro.y - tamanho.y * 0.5
		if dentro_y and dist_xz < 0.20:
			penetrou = true
		if absf(corpo.position.z - inicio.z) > 0.5:
			andou = true
		x_final = corpo.position.x
		await physics_frame
	var z := corpo.position.z
	print("sonda ", alvo, ": z final=", snappedf(z, 0.01), " x final=", snappedf(x_final, 0.01),
		" andou=", andou, " penetrou=", penetrou, " no_chao=", corpo.is_on_floor())
	if not andou:
		_falha("sonda " + alvo + " nao andou (o teste nao valeu)")
	if penetrou:
		_falha("sonda " + alvo + " penetrou na caixa de colisao")
	if alvo == "Arbusto1" and z > -7.9:
		_falha("sonda Arbusto1 atravessou o arbusto (z=%.2f > -7.9)" % z)
	corpo.queue_free()
	for i in range(5):
		await physics_frame


func _teste_save_v2() -> void:
	print("=== FASE9 SAVE/LOAD v2 (longe do spawn, ida e volta exata) ===")
	var save := _main.get_node("GuardarJogo")
	var nino := _main.get_node("Nino") as Node3D
	var calor := _main.get_node("CalorNoite")
	nino.position = Vector3(20, 1.0, -8)
	calor.call("debug_set_warmth", 73.0)
	var ok_a: bool = save.call("save_game", true)
	print("save em (20,1,-8) calor 73: ok=", ok_a)
	if not ok_a:
		_falha("save_game v2 falhou")
	nino.position = Vector3(0, 1.0, 0)
	calor.call("debug_set_warmth", 100.0)
	var ok_load_a: bool = save.call("load_game")
	print("load v2: ok=", ok_load_a, " nino=", nino.position, " calor=", calor.call("get_warmth"),
		" (esperado (20,1,-8) / 73)")
	if not ok_load_a or not nino.position.is_equal_approx(Vector3(20, 1.0, -8)):
		_falha("load v2 devia repor o Nino em (20,1,-8), esta em %s" % str(nino.position))
	if not is_equal_approx(float(calor.call("get_warmth")), 73.0):
		_falha("load v2 devia repor o calor a 73, esta em %s" % str(calor.call("get_warmth")))
	nino.position = Vector3(0, 1.0, 0)
	calor.call("debug_set_warmth", 100.0)
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame


func _teste_migracao_v1() -> void:
	print("=== FASE9 MIGRACAO v1 -> v2 ===")
	var save := _main.get_node("GuardarJogo")
	var nino := _main.get_node("Nino") as Node3D
	var recursos := _main.get_node("Recursos")
	# Save v1 escrito à mão: Nino em (4,1,1) (ilha 32x32),
	# fire_pos por omissão v1 (6,2), hora 10, calor 88.
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 1)
	cfg.set_value("time", "hour", 10.0)
	cfg.set_value("nino", "x", 4.0)
	cfg.set_value("nino", "z", 1.0)
	cfg.set_value("nino", "rot", 0.0)
	cfg.set_value("warmth", "value", 88.0)
	cfg.set_value("game", "resources", {"fire_pos": [6.0, 2.0]})
	cfg.set_value("game", "tools", {})
	cfg.set_value("game", "missions", {})
	cfg.set_value("game", "placement", {})
	var err := cfg.save("user://ilha_save.cfg")
	print("save v1 escrito: err=", err)
	if err != OK:
		_falha("nao foi possivel escrever o save v1 de teste")
		return
	nino.position = Vector3(0, 1.0, 0)
	var ok_load: bool = save.call("load_game")
	var fp: Vector3 = recursos.call("get_fire_pos")
	print("load v1: ok=", ok_load, " nino=", nino.position, " (esperado (10,1,2.5))",
		" fire_pos=", fp, " (esperado (15,1,5))")
	if not ok_load:
		_falha("load de save v1 falhou (devia migrar)")
	if not nino.position.is_equal_approx(Vector3(10, 1.0, 2.5)):
		_falha("migracao v1 devia por o Nino em (10,1,2.5), esta em %s" % str(nino.position))
	if not fp.is_equal_approx(Vector3(15, 1.0, 5)):
		_falha("migracao v1 devia por fire_pos em (15,1,5), esta em %s" % str(fp))
	nino.position = Vector3(0, 1.0, 0)
	recursos.call("set_fire_pos", Vector3(15, 1.0, 5))
	DirAccess.remove_absolute("user://ilha_save.cfg")
	print("save v1 de teste apagado; existe ainda? ", FileAccess.file_exists("user://ilha_save.cfg"))
	for i in range(10):
		await physics_frame


func _teste_calor_noite() -> void:
	print("=== FASE9 CALOR NOTURNO (longe do calor) ===")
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


func _teste_calor_ancora() -> void:
	print("=== FASE9 CALOR NOTURNO JUNTO A ANCORA (15,1,5) — REGISTO HONESTO ===")
	var dia_noite := _main.get_node("CicloDiaNoite")
	var calor := _main.get_node("CalorNoite")
	var nino := _main.get_node("Nino") as Node3D
	dia_noite.call("set_time_of_day", 23.0)
	for i in range(30):
		await physics_frame
	nino.position = Vector3(15, 1.0, 5)
	for i in range(10):
		await physics_frame
	var taxa: float = calor.call("get_heat_rate")
	var antes: float = calor.call("get_warmth")
	for i in range(360):
		await physics_frame
	var depois: float = calor.call("get_warmth")
	print("CALOR noite na ancora (15,1,5): heat_rate=", snappedf(taxa, 0.01),
		" antes=", snappedf(antes, 0.01), " depois de ~6 s=", snappedf(depois, 0.01))
	print("NOTA: a ancora invisivel da fogueira original continua em (15,1,5) apos a 6B —")
	print("o calor sobe ai mesmo sem fogueira visivel. A 6C nao re-fez as ancoras; fica registado.")
	dia_noite.call("set_time_of_day", 10.0)
	nino.position = Vector3(0, 1.0, 0)
	for i in range(10):
		await physics_frame
