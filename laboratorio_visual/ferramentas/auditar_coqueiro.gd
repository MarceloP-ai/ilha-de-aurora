extends SceneTree
## Auditoria do novo coqueiro em produção (folha de
## referência do Marcelo, 2026-12-13: "Vamos trocar o
## coqueiro por esse" — tronco curvo segmentado, copa
## serrilhada com vento, cacho de cocos, raízes na base;
## scripts/coqueiro.gd, tronco+copa fundidos = 2 draw calls).
## - palmeira intocada; coqueiro continua só com machado,
##   3 golpes, +2 Madeira +2 Folhas, lascas/abanão;
## - estágios de destruição (folha do Marcelo): golpe 1 =
##   danificado (entalhe, folhas rasgadas, destroços), golpe
##   2 = muito danificado (tronco partido, copa descaída);
## - golpe final desmonta a partir do estágio 2 (toco lascado
##   + 4 segmentos + miolo + 5 folhas + 2 cocos = 13 peças),
##   assentam e limpam, colisor desligado;
## - save/load: derrubado continua coletado sem peças.
## Missões 0->5: sonda auditar_coleta_ferramentas.gd.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_coqueiro.gd
##     -- <cap_dia> <cap_estagio1> <cap_estagio2> <cap_destruido> <cap_noite>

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
	if args.size() < 5:
		push_error("uso: auditar_coqueiro.gd -- <dia> <estagio1> <estagio2> <destruido> <noite>")
		quit(1)
		return
	_caps = [args[0], args[1], args[2], args[3], args[4]]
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


func _ir_para(indice: int, dist := 1.05) -> void:
	var nos: Array = _rec().call("get_nodes")
	var p: Vector3 = nos[indice]["pos"]
	await _esperar_livre()
	_nino().position = Vector3(p.x, 1.0, p.z + dist)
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

	var coqueiros := _ativos("coqueiro")
	var palmeiras := _ativos("palmeira")
	_ok(coqueiros.size() == 4, "4 coqueiros (%d)" % coqueiros.size())
	_ok(palmeiras.size() == 4, "4 palmeiras intocadas (%d)" % palmeiras.size())
	_ok(int(rec.call("_hits_needed", "coqueiro", "machado")) == 3,
		"coqueiro continua 3 golpes de machado")

	# Geometria nova: tronco+copa fundidos, altura e copa
	# acima da cabeça do Nino (~2,5 m), base no chão.
	var visual: Node3D = nos[coqueiros[0]]["visual"]
	var tronco := visual.get_node("Tronco") as MeshInstance3D
	var copa := visual.get_node("Copa") as MeshInstance3D
	_ok(tronco != null and copa != null, "tronco e copa presentes")
	_ok(tronco.mesh.get_surface_count() == 1
		and copa.mesh.get_surface_count() == 1,
		"fundidos (2 draw calls por coqueiro)")
	var aabb_t := tronco.get_aabb()
	var aabb_c := copa.get_aabb()
	print("AABB tronco=", aabb_t, " copa=", aabb_c)
	_ok(aabb_t.position.y >= -0.05 and aabb_t.size.y > 3.2,
		"tronco alto assenta no chao")
	_ok(aabb_c.position.y + aabb_c.size.y > 3.6
		and aabb_c.size.x > 2.6,
		"copa larga acima da cabeca do Nino")
	_ok(copa.material_override is ShaderMaterial,
		"copa com shader de vento")
	var col: Vector3 = (nos[coqueiros[0]]["shape"].shape as BoxShape3D).size
	_ok(col.x <= 0.6 and col.y > 3.2, "colisor so no tronco (%s)" % col)

	# Captura de dia ao lado do Nino (escala).
	cam.size = 9.5
	await _ir_para(coqueiros[0], 1.35)
	await _capturar(_caps[0], "captura coqueiro dia")

	# Sem machado: recusa, sem golpe registado.
	var a: int = coqueiros[0]
	var mad0 := int(_inv()["madeira"])
	await _tentar(a)
	_ok(bool(nos[a]["active"]) and int(nos[a]["hits"]) == 0,
		"sem machado recusa sem registar golpe")
	_ok(_toast().contains("machado"), "aviso pede machado: " + _toast())
	_ok(int(_inv()["madeira"]) == mad0, "recusa nao rende nada")

	# Com machado: 3 golpes, +2 Madeira +2 Folhas, desmonta.
	rec.call("debug_set_inventory", {"madeira": 9, "pedra": 9, "folhas": 0})
	_ok(bool(fer.call("craft_tool", "machado")), "machado criado")
	_ok(bool(fer.call("equip", "machado")), "machado equipado")
	var mad1 := int(_inv()["madeira"])
	var fol1 := int(_inv()["folhas"])
	_ok(await _tentar(a), "golpe 1 de machado")
	_ok(bool(nos[a]["active"]) and int(nos[a]["hits"]) == 1,
		"de pe apos 1 golpe")
	_ok(_pecas() >= 6, "lascas no golpe 1 (%d pecas)" % _pecas())
	_ok(int(rec.call("get_estagio_coqueiro", nos[a])) == 1,
		"golpe 1: estagio danificado")
	await _esperar_limpeza()
	await _ir_para(a, 1.35)
	await _capturar(_caps[1], "captura estagio 1 danificado")
	_ok(await _tentar(a), "golpe 2 de machado")
	_ok(bool(nos[a]["active"]) and int(nos[a]["hits"]) == 2,
		"de pe apos 2 golpes")
	_ok(_toast().contains("2/3"), "toast 2/3")
	_ok(int(rec.call("get_estagio_coqueiro", nos[a])) == 2,
		"golpe 2: estagio muito danificado")
	_ok(await _esperar_limpeza(), "lascas limpam antes do golpe final")
	await _ir_para(a, 1.35)
	await _capturar(_caps[2], "captura estagio 2 muito danificado")
	_ok(await _tentar(a), "golpe 3 de machado")
	_ok(not bool(nos[a]["active"]), "coqueiro cai no 3o golpe")
	_ok(int(_inv()["madeira"]) == mad1 + 2
		and int(_inv()["folhas"]) == fol1 + 2,
		"rendimento +2 Madeira +2 Folhas")
	await create_timer(0.45).timeout
	_ok(_pecas() == 13,
		"destruido 13 pecas (toco+4 segmentos+miolo+5 folhas+2 cocos) = %d"
		% _pecas())
	await _capturar(_caps[3], "captura destruido com toco")
	_ok((nos[a]["shape"] as CollisionShape3D).disabled,
		"colisor desligado apos cair")
	_ok(await _esperar_limpeza(), "pecas assentam e limpam (pool a 0)")

	# Noite: outro coqueiro de pé, leitura com pouca luz.
	dia.call("set_time_of_day", 22.0)
	await _ir_para(coqueiros[1], 1.35)
	await _capturar(_caps[4], "captura coqueiro noite")
	dia.call("set_time_of_day", 10.0)

	# Save/load: parcial repõe o estágio; derrubado continua
	# coletado, sem peças.
	_ok(await _tentar(coqueiros[1]), "golpe parcial noutro coqueiro")
	_ok(int(rec.call("get_estagio_coqueiro", nos[coqueiros[1]])) == 1,
		"parcial em estagio 1 antes do save")
	_ok(await _esperar_limpeza(), "lascas do parcial limpam")
	var dados: Dictionary = rec.call("get_save_data")
	rec.call("apply_save_data", dados)
	_ok(not bool(nos[a]["active"])
		and not (nos[a]["body"] as Node3D).visible,
		"load mantem coqueiro derrubado coletado")
	_ok(bool(nos[coqueiros[1]]["active"])
		and int(nos[coqueiros[1]]["hits"]) == 1
		and int(rec.call("get_estagio_coqueiro", nos[coqueiros[1]])) == 1,
		"load repoe golpes e estagio danificado")
	_ok(_pecas() == 0, "load nao relanca pecas")

	cam.size = 12.5
	print("DRAW_CALLS fim=", RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
