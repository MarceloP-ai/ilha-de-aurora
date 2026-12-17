extends SceneTree
## Auditoria das tábuas coletáveis da praia (2026-12-17):
## distribuição (12 nós, índices 128+, variantes 1/2/3),
## contato com o chão, sobreposição com nós/destroços/
## spawn/rota/zonas/barco viking/canal, espaçamento sem
## fileira, coleta à mão +1/+2/+3 Madeira com som e
## desaparecimento, save compatível com saves antigos e
## capturas/GIF.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_tabuas.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/tabuas-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _nino: Node3D
var _resources: Node
var _capturar := false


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


func _captura(nome: String) -> void:
	if not _capturar:
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)


func _teleportar(pos: Vector2, yaw := 0.0) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.y) + 0.02, pos.y)
	_nino.rotation.y = yaw
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO
	_nino.set("_intro_lying", false)


func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab)
		/ maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _dist_rect(p: Vector2, rect: Rect2) -> float:
	var q := Vector2(
		clampf(p.x, rect.position.x, rect.position.x + rect.size.x),
		clampf(p.y, rect.position.y, rect.position.y + rect.size.y))
	return p.distance_to(q)


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de produção carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(60)
	_nino = _main.get_node_or_null("Nino")
	_resources = _main.get_node_or_null("Recursos")
	_ok(_nino != null and _resources != null, "Nino e Recursos presentes")
	var nodes: Array = _resources.get_nodes()
	_ok(nodes.size() == 140,
		"140 nós (106 + 22 bosque + 12 tábuas) (%d)" % nodes.size())
	var tabuas: Array = []
	for i in nodes.size():
		if String(nodes[i]["type"]) == "tabuas":
			tabuas.append(i)
	_ok(tabuas.size() == 12, "12 tábuas (%d)" % tabuas.size())
	_ok(tabuas.size() == 12 and int(tabuas[0]) == 128
		and int(tabuas[11]) == 139,
		"índices 128-139 no fim (saves antigos intactos)")
	var contagem := {1: 0, 2: 0, 3: 0}
	var rendimento_total := 0
	for i in tabuas:
		var v := int(nodes[i].get("variante", 0))
		contagem[v] = int(contagem.get(v, 0)) + 1
		rendimento_total += v
	_ok(int(contagem[1]) == 5 and int(contagem[2]) == 4
		and int(contagem[3]) == 3,
		"variantes 5 únicas / 4 cruzadas / 3 pilhas")
	_ok(rendimento_total == 22, "rendimento total +22 Madeira")

	# Distribuição: contato, sobreposição, espaçamento.
	var min_no := 999.0
	var min_tabua := 999.0
	var max_desnivel := 0.0
	for i in tabuas:
		var p: Vector3 = nodes[i]["pos"]
		var p2 := Vector2(p.x, p.z)
		_ok(absf(p.y - Terreno.altura(p.x, p.z)) < 0.01,
			"tábua %d pousada na altura do terreno" % i)
		_ok(absf(p.x) <= 23.0 and absf(p.z) <= 23.0,
			"tábua %d dentro do mapa" % i)
		# Desnível do terreno sob a tábua (1,8 m): sem
		# flutuar nem enterrar uma ponta.
		var rumo := float((nodes[i]["visual"] as Node3D).rotation.y)
		var dir := Vector2(sin(rumo), cos(rumo))
		for t in [-0.85, -0.4, 0.0, 0.4, 0.85]:
			var q: Vector2 = p2 + dir * float(t)
			max_desnivel = maxf(max_desnivel,
				absf(Terreno.altura(q.x, q.y) - p.y))
		for j in nodes.size():
			if j == i:
				continue
			var q: Vector3 = nodes[j]["pos"]
			var d := p2.distance_to(Vector2(q.x, q.z))
			if String(nodes[j]["type"]) == "tabuas":
				min_tabua = minf(min_tabua, d)
			else:
				min_no = minf(min_no, d)
		var dcruz := 999.0
		for r in Cruzeiro.RESERVADAS:
			dcruz = minf(dcruz, _dist_rect(p2, Rect2(
				(r[0] as Vector2) - (r[1] as Vector2),
				(r[1] as Vector2) * 2.0)))
		_ok(dcruz >= 0.55,
			"tábua %d fora dos destroços (%.2f m)" % [i, dcruz])
		_ok(p2.distance_to(Vector2(Terreno.SPAWN.x,
				Terreno.SPAWN.z)) >= 2.5,
			"tábua %d fora do spawn" % i)
		var drota := 999.0
		for k in Terreno.ROTA.size() - 1:
			var a: Array = Terreno.ROTA[k]
			var b: Array = Terreno.ROTA[k + 1]
			drota = minf(drota, _dist_seg(p2,
				Vector2(a[0], a[1]), Vector2(b[0], b[1])))
		_ok(drota >= 1.7, "tábua %d fora da rota (%.2f m)" % [i, drota])
		var dzona := 999.0
		for zona in Terreno.ZONAS_CONSTRUCAO:
			dzona = minf(dzona,
				p2.distance_to(zona[0]) - float(zona[1]))
		_ok(dzona > 0.0,
			"tábua %d fora das zonas de construção" % i)
		_ok(_dist_rect(p2, Rect2(8.5, 15.5, 12.0, 8.0)) >= 1.0,
			"tábua %d fora do barco viking" % i)
		_ok(absf(p.x - Terreno.centro_canal(p.z)) >= 3.0,
			"tábua %d fora do canal" % i)
	print("TABUAS min_no=%.2f min_tabua=%.2f max_desnivel=%.2f"
		% [min_no, min_tabua, max_desnivel])
	_ok(min_no >= 1.30,
		"sem sobrepor nós vizinhos (mín %.2f m)" % min_no)
	_ok(min_tabua >= 1.80,
		"espaçamento entre tábuas (mín %.2f m)" % min_tabua)
	_ok(max_desnivel <= 0.36,
		"contato sem flutuar/enterrar (desnível %.2f m)"
			% max_desnivel)
	# Sem fileira: nenhum trio quase colinear.
	var colineares := 0
	for a in tabuas.size():
		for b in range(a + 1, tabuas.size()):
			for c in range(b + 1, tabuas.size()):
				var pa: Vector3 = nodes[tabuas[a]]["pos"]
				var pb: Vector3 = nodes[tabuas[b]]["pos"]
				var pc: Vector3 = nodes[tabuas[c]]["pos"]
				var area := absf((pb.x - pa.x) * (pc.z - pa.z)
					- (pc.x - pa.x) * (pb.z - pa.z)) * 0.5
				if area < 0.6:
					colineares += 1
	_ok(colineares == 0, "sem trios enfileirados (%d)" % colineares)

	# Modelo: caixas/triângulos e MultiMesh partilhado.
	var mm_por_variante := {}
	var tris_total := 0
	var nos_desenho := 0
	for i in tabuas:
		var visual: Node3D = nodes[i]["visual"]
		var modelo := visual.get_child(0)
		var v := int(nodes[i].get("variante", 0))
		tris_total += int(modelo.get("total_caixas")) * 12
		for filho in modelo.get_children():
			if filho is GeometryInstance3D:
				nos_desenho += 1
			if filho is MultiMeshInstance3D:
				var mm = (filho as MultiMeshInstance3D).multimesh
				if mm_por_variante.has(v):
					_ok(mm_por_variante[v] == mm,
						"MultiMesh partilhado variante %d" % v)
				else:
					mm_por_variante[v] = mm
	print("TABUAS tris_total=%d nos_desenho=%d"
		% [tris_total, nos_desenho])
	_ok(tris_total == 5280, "5.280 triângulos nas 12 tábuas")
	_ok(nos_desenho == 24, "24 nós que desenham (2 por tábua)")

	# Capturas da distribuição antes de coletar.
	_teleportar(Vector2(-9.0, 20.0), 2.6)
	await _frames(15)
	await _captura("01-praia-sul-destrocos.png")
	_teleportar(Vector2(18.5, -17.5), -2.2)
	await _frames(15)
	await _captura("02-praia-norte.png")

	# Coleta à mão de cada variante: +1/+2/+3 Madeira.
	var inv_antes: Dictionary = _resources.get_save_data()["inventory"]
	var madeira_antes := int(inv_antes["madeira"])
	# Alvos isolados: unica e cruzadas da praia norte,
	# pilha junto aos destrocos (GIF da coleta).
	for alvo in [139, 138, 128]:
		var v := int(nodes[alvo].get("variante", 0))
		var p: Vector3 = nodes[alvo]["pos"]
		_teleportar(Vector2(p.x + 1.15, p.z + 0.35), -1.2)
		await _frames(12)
		for espera in 240:
			if not _nino.is_busy() and not _nino.is_swinging():
				break
			await _frames(5)
		var ctx: Dictionary = _resources.contexto_interacao_atual()
		_ok(String(ctx.get("rotulo", "")) == "Coletar Tábuas",
			"rótulo do botão variante %d (%s)"
				% [v, String(ctx.get("rotulo", ""))])
		if _capturar and alvo == 128:
			DirAccess.make_dir_recursive_absolute(SAIDA)
			for f in 4:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(
					SAIDA + "coleta_%02d.png" % f)
				await _frames(2)
		_ok(bool(_resources.collect_nearest()),
			"coleta variante %d" % v)
		# Ler ja: a missao pode sobrepor o aviso dela
		# no quadro seguinte (3.a coleta da sessao).
		var toast: Label = _resources.get("_toast")
		_ok(toast != null and toast.text
				== "+%d Madeira (tábuas)" % v,
			"aviso +%d Madeira" % v)
		_ok(not bool(nodes[alvo]["active"]),
			"tábua variante %d coletada" % v)
		if _capturar and v == 3:
			DirAccess.make_dir_recursive_absolute(SAIDA)
			for f in range(4, 16):
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.save_png(SAIDA + "coleta_%02d.png" % f)
				await _frames(2)
		await _frames(35)
		_ok(not (nodes[alvo]["body"] as Node3D).visible,
			"tábua variante %d desapareceu" % v)
	var inv_depois: Dictionary = _resources.get_save_data()["inventory"]
	_ok(int(inv_depois["madeira"]) == madeira_antes + 6,
		"+6 Madeira das três variantes")

	# Save: coletadas guardadas; save antigo (sem tábuas)
	# nasce com elas inteiras; save novo repõe coletadas.
	var save: Dictionary = _resources.get_save_data()
	var coletadas: Array = save["collected"]
	var tabuas_coletadas := 0
	for i in tabuas:
		if coletadas.has(i):
			tabuas_coletadas += 1
	_ok(tabuas_coletadas == 3, "save guarda tábuas coletadas")
	var save_antigo := save.duplicate(true)
	save_antigo["collected"] = [0, 50, 127]
	_resources.apply_save_data(save_antigo)
	await _frames(10)
	var ativas := 0
	for i in tabuas:
		if bool(nodes[i]["active"]):
			ativas += 1
	_ok(ativas == 12,
		"save antigo: 12 tábuas inteiras (%d)" % ativas)
	_resources.apply_save_data(save)
	await _frames(10)
	var inativas := 0
	for i in tabuas:
		if not bool(nodes[i]["active"]) \
				and not (nodes[i]["body"] as Node3D).visible:
			inativas += 1
	_ok(inativas == 3,
		"save novo repõe 3 coletadas escondidas (%d)" % inativas)

	_teleportar(Vector2(-9.0, 20.0), 2.6)
	await _frames(15)
	await _captura("03-camara-jogo.png")
	print("AUDITORIA tabuas checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
