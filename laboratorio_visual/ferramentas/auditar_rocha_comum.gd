extends SceneTree
## Auditoria da rocha comum com estágios de dano em produção
## (folha de referência do Marcelo, 2026-12-13: intacta ->
## rachada -> muito rachada -> pilha de entulho).
## - pedra comum (+1 Pedra) e rocha da praia (+2 Pedra, maior)
##   partilham o monte piramidal texturizado em degraus de
##   scripts/rocha_comum.gd (atlas da folha, 1 superficie/
##   draw call, variacao deterministica, musgo/areia na base);
## - só com picareta (3 golpes): estágio 1 no 1.º, 2 no 2.º,
##   entulho no 3.º; à mão recusa; pedrinhas dão pedra inicial;
## - golpe final desmonta em entulho (desmontagem.gd): peças
##   assentam ~2 s e limpam, colisor desligado, nada bloqueia;
## - lascas cinzentas e abanão nos golpes não finais;
## - rendimentos/durabilidade inalterados; rocha dura de
##   minério intocada (5 golpes de picareta, cristais roxos);
## - save/load: coletada continua coletada sem peças, golpes
##   parciais repõem o estágio de dano.
## Missões 0->5: sonda auditar_coleta_ferramentas.gd.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_rocha_comum.gd
##     -- <cap_intacta> <cap_rachada> <cap_entulho> <cap_praia>

var _main: Node3D
var _erros := 0
var _caps: Array = []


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


func _fer() -> Node:
	return _main.get_node("Ferramentas")


func _des() -> Node:
	return _rec().call("get_desmontagem")


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


func _toast() -> String:
	var t: Label = _rec().get("_toast")
	return t.text if t != null else ""


func _pecas() -> int:
	return int(_des().call("pecas_ativas"))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("uso: auditar_rocha_comum.gd -- <intacta> <rachada> <entulho> <praia>")
		quit(1)
		return
	_caps = [args[0], args[1], args[2], args[3]]
	_run()


func _acordar() -> void:
	var nino := _nino()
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


func _esperar_livre() -> void:
	var nino := _nino()
	var espera := 0
	while espera < 300:
		if not bool(nino.call("is_busy")) and not bool(nino.call("is_swinging")):
			return
		await physics_frame
		espera += 1


func _ir_para(indice: int) -> void:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	_nino().position = Vector3(p.x, 1.0, p.z + 1.50)
	_nino().velocity = Vector3.ZERO
	for i in range(3):
		await physics_frame


func _tentar(indice: int) -> bool:
	await _ir_para(indice)
	return bool(_rec().call("collect_nearest"))


func _ativos(tipo: String) -> Array:
	var out: Array = []
	var nos: Array = _rec().call("get_nodes")
	for i in range(nos.size()):
		if bool(nos[i]["active"]) and String(nos[i]["type"]) == tipo:
			out.append(i)
	return out


func _pos_captura(indice: int) -> void:
	# Nino a noroeste da rocha: a câmara isométrica (sudeste)
	# vê a rocha sem o Nino à frente.
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	_nino().position = Vector3(p.x - 2.05, 1.0, p.z - 0.35)
	_nino().velocity = Vector3.ZERO
	for i in range(8):
		await physics_frame


func _capturar(caminho: String, nome: String) -> void:
	for i in range(6):
		await process_frame
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, nome)
	print("CAPTURA ", nome, " -> ", caminho)


func _esperar_limpeza() -> bool:
	var tentativas := 0
	while tentativas < 100:
		if _pecas() == 0:
			return true
		await create_timer(0.1).timeout
		tentativas += 1
	return _pecas() == 0


func _run() -> void:
	var cena: PackedScene = load("res://scenes/main.tscn")
	_main = cena.instantiate() as Node3D
	root.add_child(_main)
	for i in range(20):
		await process_frame
	await _acordar()
	var rec := _rec()
	var fer := _fer()
	var dia: Node = _main.get_node("CicloDiaNoite")
	dia.call("set_time_of_day", 10.0)
	var nos: Array = rec.call("get_nodes")
	var cam := _main.get_node("Camera3D") as Camera3D
	print("DRAW_CALLS spawn=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	var pedras := _ativos("pedra")
	var praias := _ativos("rocha_praia")
	_ok(pedras.size() == 16, "16 pedras comuns (%d)" % pedras.size())
	_ok(praias.size() == 6, "6 rochas da praia (%d)" % praias.size())
	_ok(int(rec.call("_hits_needed", "pedra", "picareta")) == 3
		and int(rec.call("_hits_needed", "rocha_praia", "picareta")) == 3
		and int(rec.call("_hits_needed", "pedrinhas", "")) == 1
		and int(rec.call("_hits_needed", "rocha", "picareta")) == 5
		and String(rec.call("_required_tool", "pedra")) == "picareta"
		and String(rec.call("_required_tool", "rocha_praia")) == "picareta",
		"rochas so picareta 3 golpes; pedrinhas a mao 1")

	# Geometria: malha fundida, AABB no chão e na pegada.
	var mi_pedra: MeshInstance3D = nos[pedras[0]]["rocha_mi"]
	var mi_praia: MeshInstance3D = nos[praias[0]]["rocha_mi"]
	_ok(mi_pedra != null and mi_praia != null, "visual novo nos dois tipos")
	_ok(mi_pedra.mesh.get_surface_count() == 1
		and mi_praia.mesh.get_surface_count() == 1,
		"malha fundida atlas (1 superficie/draw call por rocha)")
	var mat_rocha := mi_pedra.material_override as StandardMaterial3D
	_ok(mat_rocha != null and mat_rocha.albedo_texture != null
		and mat_rocha.albedo_texture.resource_path.ends_with("rocha_atlas.png"),
		"textura atlas da folha aplicada")
	var mat_minerio_ok := false
	for filho in (nos[_ativos("rocha")[0]]["visual"] as Node3D).get_children():
		var mi_m2 := filho as MeshInstance3D
		if mi_m2 != null and mi_m2.mesh is BoxMesh:
			var mm := (mi_m2.mesh as BoxMesh).material as StandardMaterial3D
			if mm != null and mm.albedo_texture != null and mm.albedo_texture.resource_path.ends_with("rocha_estratos.png"):
				mat_minerio_ok = true
	_ok(mat_minerio_ok, "base do minerio com estratos da folha (cristais intactos)")
	var aabb_p := mi_pedra.get_aabb()
	var aabb_r := mi_praia.get_aabb()
	print("AABB pedra=", aabb_p, " praia=", aabb_r)
	# Rochas à altura do rosto (2026-12-13; Nino ~2,5 m,
	# rosto ~2,2 m): pedra escala 2,35 (~2,16 m de altura),
	# praia 2,50 (~2,30 m); colisores 2,10 / 2,30 com
	# meia-largura + cápsula (0,325) dentro do raio de
	# coleta de 1,6 m (1,38 / 1,48 m do centro).
	_ok(aabb_p.position.y >= -0.02 and aabb_p.size.y > 2.05
		and aabb_p.size.y < 2.30,
		"pedra a altura do rosto, assenta no chao")
	_ok(aabb_r.position.y >= -0.02 and aabb_r.size.y > 2.18
		and aabb_r.size.y < 2.42,
		"rocha da praia a altura do rosto, maior, no chao")
	var col_p: Vector3 = (nos[pedras[0]]["shape"].shape as BoxShape3D).size
	var col_r: Vector3 = (nos[praias[0]]["shape"].shape as BoxShape3D).size
	_ok(col_p.x >= 2.0 and col_r.x >= 2.2
		and col_p.x * 0.5 + 0.325 < 1.6
		and col_r.x * 0.5 + 0.325 < 1.6,
		"colisores acompanham e coleta alcanca (%s / %s)" % [col_p, col_r])
	# Minério também à altura do rosto: visual dos cristais.
	var minerios := _ativos("rocha")
	_ok(minerios.size() == 4, "4 rochas duras de minerio")
	var vis_m: Node3D = nos[minerios[0]]["visual"]
	var topo_m := 0.0
	for filho in vis_m.get_children():
		var mi_m := filho as MeshInstance3D
		if mi_m != null:
			topo_m = maxf(topo_m,
			(mi_m.global_transform * mi_m.get_aabb()).end.y
			- (nos[minerios[0]]["pos"] as Vector3).y)
	var col_m: Vector3 = (nos[minerios[0]]["shape"].shape as BoxShape3D).size
	print("MINERIO topo=", topo_m, " colisor=", col_m)
	_ok(topo_m > 2.05 and topo_m < 2.30
		and col_m.x * 0.5 + 0.325 < 1.6,
		"minerio a altura do rosto e coleta alcanca")
	_ok(int(rec.call("get_estagio_rocha", nos[pedras[0]])) == 0,
		"estagio inicial intacta")

	# Captura intacta (rocha da praia, maior e legível).
	cam.size = 8.0
	await _pos_captura(praias[0])
	await _capturar(_caps[0], "captura intacta")

	# A mao: recusa total nas rochas grandes, sem golpe.
	var a: int = pedras[0]
	var pedra0 := int(_inv()["pedra"])
	_ok(not await _tentar(a), "pedra recusa a mao")
	_ok(bool(nos[a]["active"]) and int(nos[a]["hits"]) == 0
		and int(_inv()["pedra"]) == pedra0, "recusa sem golpe nem rendimento")
	_ok(_toast().contains("picareta"), "aviso pede picareta")
	# Pedrinhas soltas a mao: pedra inicial sem soft-lock.
	var soltas := _ativos("pedrinhas")
	_ok(soltas.size() == 12, "12 pedrinhas soltas (%d)" % soltas.size())
	_ok(await _tentar(soltas[0]), "pedrinhas coletadas a mao")
	_ok(not bool(nos[soltas[0]]["active"])
		and int(_inv()["pedra"]) == pedra0 + 1, "pedrinhas +1 Pedra")
	# Picareta pelo craft real (pedra das pedrinhas + debug
	# so para nao alongar a sonda; economia completa na
	# sonda de coleta/missoes).
	rec.call("debug_set_inventory", {"madeira": 9, "pedra": 9})
	_ok(bool(fer.call("craft_tool", "picareta")), "picareta criada")
	_ok(bool(fer.call("equip", "picareta")), "picareta equipada")
	var dur0 := int(fer.call("get_durability", "picareta"))
	var pedra1 := int(_inv()["pedra"])
	var t0 := Time.get_ticks_usec()
	_ok(await _tentar(a), "golpe 1 de picareta na pedra")
	print("TEMPO golpe1 ms=", (Time.get_ticks_usec() - t0) / 1000.0)
	_ok(bool(nos[a]["active"])
		and int(rec.call("get_estagio_rocha", nos[a])) == 1,
		"golpe 1: estagio rachada")
	_ok(_toast().contains("1/3"), "toast 1/3")
	_ok(_pecas() >= 6, "lascas cinzentas (%d pecas)" % _pecas())
	_ok((nos[a]["visual"] as Node3D).rotation.z < 0.04,
		"abanao pequeno ao rachar (sem bug de inclinacao)")
	t0 = Time.get_ticks_usec()
	_ok(await _tentar(a), "golpe 2 de picareta na pedra")
	print("TEMPO golpe2 ms=", (Time.get_ticks_usec() - t0) / 1000.0)
	_ok(bool(nos[a]["active"])
		and int(rec.call("get_estagio_rocha", nos[a])) == 2,
		"golpe 2: estagio muito rachada")
	await _pos_captura(a)
	await _capturar(_caps[1], "captura rachada")
	t0 = Time.get_ticks_usec()
	_ok(await _tentar(a), "golpe 3 de picareta na pedra")
	print("TEMPO golpe final ms=", (Time.get_ticks_usec() - t0) / 1000.0)
	_ok(not bool(nos[a]["active"]), "pedra destruida no 3o golpe")
	_ok(int(_inv()["pedra"]) == pedra1 + 1, "rendimento +1 Pedra")
	_ok(int(fer.call("get_durability", "picareta")) == dur0 - 18,
		"durabilidade -18 (3 golpes x 6)")
	await create_timer(0.6).timeout
	_ok(_pecas() >= 14, "pilha de entulho visivel (%d pecas)" % _pecas())
	await _pos_captura(a)
	await _capturar(_caps[2], "captura entulho")
	_ok((nos[a]["shape"] as CollisionShape3D).disabled,
		"colisor desligado no entulho")
	_ok(await _esperar_limpeza(), "entulho limpa sozinho (pool a 0)")
	# Rocha da praia com picareta: estagios +2 Pedra.
	var r: int = praias[0]
	var pedra2 := int(_inv()["pedra"])
	_ok(await _tentar(r), "golpe 1 na rocha da praia")
	_ok(int(rec.call("get_estagio_rocha", nos[r])) == 1,
		"praia rachada no 1o golpe")
	_ok(await _tentar(r), "golpe 2 na rocha da praia")
	_ok(int(rec.call("get_estagio_rocha", nos[r])) == 2,
		"praia muito rachada no 2o golpe")
	await _pos_captura(r)
	await _capturar(_caps[3], "captura praia rachada")
	_ok(await _tentar(r), "golpe 3 na rocha da praia")
	_ok(not bool(nos[r]["active"])
		and int(_inv()["pedra"]) == pedra2 + 2,
		"praia destruida, +2 Pedra")
	_ok(await _esperar_limpeza(), "entulho da praia limpa")

	# Save/load: parcial repõe estágio; coletada fica coletada.
	var c: int = pedras[2]
	_ok(await _tentar(c), "golpe parcial para o save")
	_ok(int(rec.call("get_estagio_rocha", nos[c])) == 1,
		"parcial em estagio 1 antes do save")
	_ok(await _esperar_limpeza(), "lascas do parcial limpam antes do save")
	var dados: Dictionary = rec.call("get_save_data")
	rec.call("apply_save_data", dados)
	_ok(bool(nos[c]["active"]) and int(nos[c]["hits"]) == 1
		and int(rec.call("get_estagio_rocha", nos[c])) == 1,
		"load repoe golpes e estagio rachada")
	_ok(not bool(nos[a]["active"])
		and not (nos[a]["body"] as Node3D).visible,
		"load mantem pedra destruida coletada")
	_ok(_pecas() == 0, "load nao relanca entulho")

	cam.size = 12.5
	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
