extends SceneTree
## Auditoria da cerca viva B como contorno das ruinas
## (2026-12-19): segmentos/custo/UV, colisao, vaos de
## entrada sul e rampa leste, acesso aos 3 espelhos,
## area do bloco/placa/portao livre, entrada do templo
## livre, feixe sem cruzamentos e capturas dia/noite.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_cerca_ruinas.gd -- --capturas

const Cerca := preload("res://scripts/cerca_ruinas.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
var _checks := 0
var _erros := 0
var _nino: CharacterBody3D
var _capturas := false


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _captura(nome: String) -> void:
	if not _capturas:
		return
	await _frames(10)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pasta := OS.get_environment("HOME") \
		+ "/workspace/godot/cerca-ruinas-producao-capturas"
	DirAccess.make_dir_recursive_absolute(pasta)
	_ok(img.save_png(pasta + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", pasta + "/" + nome, " ", img.get_size())


func _soltar() -> void:
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)


func _andar_ate(alvo: Vector2, rotulo: String) -> bool:
	var limite := 60 * 25
	var quadros := 0
	while quadros < limite:
		var delta := Vector3(alvo.x - _nino.global_position.x, 0,
			alvo.y - _nino.global_position.z)
		if delta.length() < 0.7:
			break
		_soltar()
		var dir := delta.normalized()
		if dir.x < -0.02: Input.action_press("move_left", -dir.x)
		if dir.x > 0.02: Input.action_press("move_right", dir.x)
		if dir.z < -0.02: Input.action_press("move_up", -dir.z)
		if dir.z > 0.02: Input.action_press("move_down", dir.z)
		await physics_frame
		quadros += 1
	_soltar()
	var dist := Vector2(_nino.global_position.x,
		_nino.global_position.z).distance_to(alvo)
	print("ROTA ", rotulo, " dist=", dist, " pos=", _nino.global_position)
	_ok(dist < 0.9 and _nino.global_position.y > 6.9, "andar: " + rotulo)
	return dist < 0.9


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	Engine.time_scale = 3.0
	Engine.max_physics_steps_per_frame = 1
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(20)
	_nino = cena.get_node("Nino")
	var livro: Node3D = cena.get_node("LivroTemplo")
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	var m: Dictionary = Cerca.metricas()
	print("CERCA ", m)
	_ok(int(m["segmentos"]) == 18, "18 segmentos de contorno")
	_ok(int(m["tris_perto_segmento"]) == 2472,
		"B perto 2472 tris/segmento")
	_ok(int(m["tris_lod_segmento"]) <= 1250,
		"LOD longe <=1250 tris/segmento (%d)" % int(m["tris_lod_segmento"]))
	_ok(int(m["uv_fora_celula"]) == 0, "UV dentro da celula do destino")
	var aabb: AABB = m["aabb_perto"]
	_ok(aabb.size.y < 1.45, "topo podado sem pontas (%.3f m)" % aabb.size.y)
	# Nos visuais + colisores registados.
	var visuais := 0
	var colisores := 0
	for no in livro.get_children():
		if String(no.name).begins_with("CercaRuinas") and no is MeshInstance3D:
			visuais += 1
	for solido in livro.get("_solidos"):
		if String(solido["nome"]) == "CercaRuinas":
			colisores += 1
	print("NOS visuais=", visuais, " colisores=", colisores)
	_ok(visuais == 36, "par perto/LOD por segmento (36 nos)")
	_ok(colisores == 18, "colisor do nucleo por segmento")
	# Nenhum segmento invade puzzle/entrada (AABB local).
	var proibidas := [
		Rect2(41.5, 3.5, 12.5, 2.0),   # feixe cristal->Lua (z=4,5)
		Rect2(52.0, -4.5, 2.0, 10.0),  # feixe Lua->Estrela (x=53)
		Rect2(44.5, -4.5, 9.5, 2.0),   # feixe Estrela->Sol (z=-3,5)
		Rect2(43.8, 0.8, 5.4, 3.4),    # bloco/placa
		Rect2(46.2, -2.8, 2.6, 2.6),   # portao
		Rect2(44.2, -7.6, 2.6, 2.4),   # porta/escada do templo
		Rect2(45.9, 5.9, 3.2, 2.2),    # vao entrada sul
	]
	var invasoes := 0
	for seg in Cerca.SEGMENTOS:
		var pos: Vector3 = seg[0]
		var giro: float = seg[1]
		var ex := absf(cos(giro)) * 1.6 + absf(sin(giro)) * 0.64
		var ez := absf(sin(giro)) * 1.6 + absf(cos(giro)) * 0.64
		var r := Rect2(pos.x - ex, pos.z - ez, ex * 2.0, ez * 2.0)
		for p in proibidas:
			if r.intersects(p):
				invasoes += 1
				print("  invasao ", pos, " em ", p)
	_ok(invasoes == 0, "nenhum segmento invade puzzle/entradas")
	# Feixe: solidos registados, 512 combinacoes.
	var intersecoes: Array = livro.call("feixe_intersecoes")
	print("FEIXE intersecoes=", intersecoes)
	_ok(intersecoes.is_empty(), "feixe sem cruzamentos com a cerca")
	# Colisao real: raio contra segmento sul acerta a cerca.
	var espaco = cena.get_world_3d().direct_space_state
	var alvo_global: Vector3 = livro.to_global(Vector3(43.98, 1.6, 6.95))
	var q := PhysicsRayQueryParameters3D.create(
		alvo_global + Vector3(0, 0, 2.2), alvo_global + Vector3(0, 0, -2.2))
	var hit: Dictionary = espaco.intersect_ray(q)
	print("RAIO cerca hit=", hit.get("collider", null))
	_ok(not hit.is_empty(), "raio acerta colisor da cerca")
	# Capturas dia: praca com Nino, entrada sul, templo.
	_nino.global_position = Vector3(-13.0, 7.3, -3.0)
	_nino.velocity = Vector3.ZERO
	await _fisica(8)
	await _captura("01-praca-dia.png")
	_nino.global_position = Vector3(-13.0, 7.3, 1.5)
	_nino.velocity = Vector3.ZERO
	await _fisica(8)
	await _captura("02-entrada-sul-dia.png")
	_nino.global_position = Vector3(-7.5, 7.3, -6.5)
	_nino.velocity = Vector3.ZERO
	await _fisica(8)
	await _captura("03-espelhos-dia.png")
	# Rota entrada sul: encosta -> praca pelo vao.
	_nino.global_position = Vector3(-11.5, Terreno.altura(-11.5, 2.5) + 0.3, 2.5)
	_nino.velocity = Vector3.ZERO
	await _fisica(10)
	await _andar_ate(Vector2(-13.0, -6.5), "entrada sul ate a praca")
	# Espelhos dos 4 lados sem cair/encravar.
	var espelhos := [Vector3(-7.5, 7.14, -2.5),
		Vector3(-7.5, 7.14, -10.5), Vector3(-15.0, 7.14, -10.5)]
	var esp_ok := true
	for i in espelhos.size():
		var lados := [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0),
			Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]
		for li in lados.size():
			_nino.global_position = espelhos[i] + lados[li] + Vector3(0, 0.4, 0)
			_nino.velocity = Vector3.ZERO
			await _fisica(4)
			if li == 0:
				livro.call("girar_espelho", i)
				await _fisica(3)
			if _nino.global_position.y < 7.0:
				esp_ok = false
	_ok(esp_ok, "girar os 3 espelhos dos 4 lados com a cerca")
	# Bloco: posicao inicial e empurrar nao bloqueados pela cerca.
	var bloco_ok := true
	for p in [Vector3(-15.0, 7.5, -4.5), Vector3(-13.0, 7.5, -4.5),
			Vector3(-15.0, 7.5, -6.5), Vector3(-13.0, 7.5, -6.5)]:
		_nino.global_position = p
		_nino.velocity = Vector3.ZERO
		await _fisica(8)
		if _nino.global_position.y < 7.0:
			bloco_ok = false
	_ok(bloco_ok, "area bloco/placa livre")
	_nino.global_position = Vector3(-13.0, 7.3, -12.5)
	_nino.velocity = Vector3.ZERO
	await _fisica(8)
	await _captura("05-templo-dia.png")
	# Noite: rim legivel, sem estouro.
	for nome in ["DayNight", "DiaNoite", "CicloDiaNoite"]:
		var dn: Node = cena.get_node_or_null(nome)
		if dn != null and dn.has_method("apply_time"):
			dn.call("apply_time", 22.0)
			break
	_nino.global_position = Vector3(-13.0, 7.3, -3.0)
	_nino.velocity = Vector3.ZERO
	await _fisica(8)
	await _frames(20)
	await _captura("04-praca-noite.png")
	print("AUDITORIA_CERCA_RUINAS checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
