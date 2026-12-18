extends SceneTree
## Auditoria das 12 plantas decorativas em producao
## (melhor combinacao ferramentas/metodos aplicada
## 2026-12-17: 2 variantes/tipo, triplanar hibrido,
## AO vertice, INSTANCE_CUSTOM, vento hierarquico,
## fresnel noite, flores em cruz de petalas). Uso:
## xvfb-run godot --path . --resolution 1280x720
## --script res://tools/auditar_plantas.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/plantas-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Plantas := preload("res://scripts/plantas_modelo.gd")
const Tabela := preload("res://scripts/posicoes_recursos_tabela.gd")
const Recursos := preload("res://scripts/resources.gd")
const Bosque := preload("res://scripts/bosque.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")

const DIST := Plantas.DIST

var _checks := 0
var _erros := 0
var _capturar := false
var _camera: Camera3D


func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _dist_rota(p: Vector2, rota: Array) -> float:
	var d := 999.0
	for i in range(rota.size() - 1):
		d = minf(d, _dist_segmento(p,
			Vector2(rota[i][0], rota[i][1]),
			Vector2(rota[i + 1][0], rota[i + 1][1])))
	return d

func _dist_rect(p: Vector2, r: Rect2) -> float:
	var dx := maxf(r.position.x - p.x, p.x - r.end.x)
	var dz := maxf(r.position.y - p.y, p.y - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()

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
	await _frames(5)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)

func _olhar(alvo: Vector3, desloc: Vector3, tamanho: float) -> void:
	_camera.size = tamanho
	_camera.position = alvo + desloc
	_camera.look_at(alvo, Vector3.UP)

func _initialize() -> void:
	_run()

func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena do jogo carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(8)
	for i in 600:
		if main.get_node_or_null("CicloDiaNoite") != null:
			break
		await process_frame
	var nino: Node3D = main.get_node("Nino")
	nino.wake_up_slow()
	await create_timer(1.9).timeout
	_camera = main.get_node("Camera3D")
	var day_night: Node = main.get_node("CicloDiaNoite")
	nino.set_physics_process(false)
	nino.set_process(false)
	day_night.set_process(false)
	var clima: Node = main.get_node_or_null("Clima")
	if clima:
		clima.set_process(false)
		clima.set("_estado", "limpo")
		clima.set("_intensidade", 0.0)
		clima.set("_intensidade_alvo", 0.0)
		clima.set("_nuvem", 0.0)
		for nome in ["_gotas", "_respingos"]:
			var part: Variant = clima.get(nome)
			if part:
				part.emitting = false
				part.visible = false
	main.set_process(false)
	main.get_node("CanvasLayer").visible = false
	day_night.set_time_of_day(10.0)

	# Producao: o no nasce no arranque do jogo, sem injecao
	# da auditoria.
	var plantas: Node3D = main.get_node_or_null(
		"PlantasDecorativas")
	_ok(plantas != null, "PlantasDecorativas nasce no arranque")
	if plantas == null:
		print("AUDITORIA ", _checks, " verificacoes, ",
			_erros, " erros")
		quit(1)
		return
	_ok(plantas.instancias == [4, 4, 4],
		"instancias 4/4/4 (%s)" % str(plantas.instancias))
	var mm_ok := true
	var pos_ok := true
	for tipo in 3:
		var esperado: Array = DIST.filter(
			func(d): return d[0] == tipo)
		for variante in 2:
			var mmi: MultiMeshInstance3D = plantas \
				.get_node_or_null("Plantas%dVar%d"
				% [tipo, variante])
			if mmi == null or mmi.multimesh == null \
					or mmi.multimesh.instance_count != 2 \
					or not mmi.multimesh.use_custom_data:
				mm_ok = false
				continue
			for i in 2:
				var origem := mmi.multimesh \
					.get_instance_transform(i).origin
				var d: Array = esperado[variante + i * 2]
				if absf(origem.x - float(d[1])) > 0.01 \
						or absf(origem.z - float(d[2])) > 0.01 \
						or absf(origem.y - (Terreno.altura(
						float(d[1]), float(d[2])) + 0.01)) > 0.01:
					pos_ok = false
			var mat: ShaderMaterial = mmi.multimesh.mesh \
				.surface_get_material(0)
			_ok(mat != null and mat.shader != null
				and mat.get_shader_parameter("atlas") != null,
				"%s var%d material atlas/vento/rim"
				% [Plantas.NOMES[tipo], variante])
	_ok(mm_ok,
		"6 MultiMesh (2 variantes x 3 tipos) com 2 instancias")
	_ok(pos_ok,
		"instancias nos pontos aprovados, base no terreno")
	var recursos_node: Node = main.get_node_or_null("Recursos")
	_ok(recursos_node != null
		and recursos_node.get("_nodes").size() == 140,
		"140 nos de recursos intactos (plantas nao coletaveis)")
	var pn := Vector2(-9.9, 20.8)
	nino.position = Vector3(pn.x, Terreno.altura(pn.x, pn.y) + 0.02,
		pn.y)
	nino.rotation.y = -0.6
	nino.set("_intro_lying", false)

	# Auditoria do modelo: medidas, contato, custo.
	for tipo in 3:
		for longe in [false, true]:
			var col = Plantas.coletor(tipo, longe)
			col.normalizar(Plantas.ALTURAS[tipo])
			print("TIPO ", tipo, " longe=", longe, " caixas=",
				col.total, " tris=", col.total * 12,
				" topo=", col.topo, " base=", col.base)
			_ok(is_equal_approx(col.topo, Plantas.ALTURAS[tipo]),
				"%s altura %.2f m" % [Plantas.NOMES[tipo],
				Plantas.ALTURAS[tipo]])
			_ok(is_equal_approx(col.base, 0.0),
				"%s base no chao (contato)" % Plantas.NOMES[tipo])
		_ok(plantas.tris[tipo] <= 570,
			"%s perto %d tris <= 570" % [Plantas.NOMES[tipo],
			plantas.tris[tipo]])
		_ok(plantas.tris_longe[tipo] < plantas.tris[tipo],
			"%s LOD longe mais leve (%d tris)"
			% [Plantas.NOMES[tipo], plantas.tris_longe[tipo]])
	# Auditoria de textura: UV, UV2/destinos e atlas.
	var atlas = Plantas.atlas_textura()
	_ok(atlas != null and atlas.get_width() == 256
		and atlas.get_height() == 128,
		"atlas pixel proprio 256x128 (4x2 celulas)")
	for tipo in 3:
		for longe in [false, true]:
			var col = Plantas.coletor(tipo, longe)
			_ok(col.uvs.size() == col.verts.size()
				and col.uv2s.size() == col.verts.size(),
				"%s UV+UV2 em todos os vertices longe=%s"
				% [Plantas.NOMES[tipo], longe])
			var faces_destino := 0
			for n in col.destinos:
				faces_destino += n
			_ok(faces_destino == col.total * 6,
				"%s todas as faces com destino longe=%s"
				% [Plantas.NOMES[tipo], longe])
			print("DESTINOS tipo=", tipo, " longe=", longe,
				" ", col.destinos)
	var esperado := [[0, 1], [2, 5], [3, 4, 6]]
	for tipo in 3:
		var col = Plantas.coletor(tipo, false)
		for d in esperado[tipo]:
			_ok(col.destinos[d] > 0,
				"%s usa destino %s" % [Plantas.NOMES[tipo],
				Plantas.DESTINOS[d]])
	_ok(plantas.nos_desenham == 6,
		"6 nos que desenham (2 variantes x 3 tipos)")
	# Variantes de malha diferentes por tipo + triplanar hibrido.
	for tipo in 3:
		var ca = Plantas.coletor(tipo, false, 0)
		var cb = Plantas.coletor(tipo, false, 1)
		var dif := 0.0
		for i in mini(ca.verts.size(), cb.verts.size()):
			dif = maxf(dif, ca.verts[i].distance_to(cb.verts[i]))
		_ok(dif > 0.05, "%s variante B difere da A (max %.2f m)"
			% [Plantas.NOMES[tipo], dif])
		print("VARIANTE tipo=", tipo, " trisA=", ca.total * 12,
			" trisB=", cb.total * 12)
	var shader_txt := FileAccess.get_file_as_string(
		"res://shaders/plantas_vento.gdshader")
	_ok("triplanar(d, pos_local" in shader_txt,
		"triplanar local continuo nos destinos 2/6")
	_ok("d == 2.0 || d == 6.0" in shader_txt,
		"destinos direcionais 0/1/3/4/5 mantem UV")
	_ok("INSTANCE_CUSTOM" in shader_txt
		and "fator_noite" in shader_txt
		and "ao_vertice" in shader_txt,
		"shader usa INSTANCE_CUSTOM, AO vertice e rim noite")
	# AO analitico e peso hierarquico do vento.
	for tipo in 3:
		var col_ao = Plantas.coletor(tipo, false)
		col_ao.normalizar(Plantas.ALTURAS[tipo])
		var ao_min := 9.0
		var ao_max := 0.0
		var peso_max := 0.0
		var peso_base := 0.0
		for i in col_ao.verts.size():
			ao_min = minf(ao_min, col_ao.cores[i].a)
			ao_max = maxf(ao_max, col_ao.cores[i].a)
			peso_max = maxf(peso_max, col_ao.uv2s[i].y)
			if col_ao.verts[i].y < 0.03:
				peso_base = maxf(peso_base, col_ao.uv2s[i].y)
		print("AO_VENTO tipo=", tipo, " ao=", ao_min, "..", ao_max,
			" peso_base=", peso_base, " peso_max=", peso_max)
		_ok(ao_min < 0.82 and ao_max > 0.95,
			"%s AO vertice com faixa util" % Plantas.NOMES[tipo])
		_ok(peso_base < 0.08 and peso_max > (0.30 if tipo == 1 else 0.55),
			"%s vento preso na base e livre na ponta"
			% Plantas.NOMES[tipo])
	var col_flor = Plantas.coletor(1, false)
	_ok(col_flor.destinos[5] == 8 * 3 * 6,
		"flores em cruz: 8 flores x 3 caixas x 6 faces")
	var fases := {}
	var custom_ok := true
	for f in plantas.get_children():
		if f is MultiMeshInstance3D:
			var mm: MultiMesh = f.multimesh
			custom_ok = custom_ok and mm.use_custom_data
			for i in mm.instance_count:
				var d := mm.get_instance_custom_data(i)
				fases["%.3f" % d.r] = true
				custom_ok = custom_ok and d.r >= 0.0 and d.r <= 1.0 \
					and d.b >= 0.82 and d.b <= 1.18 \
					and d.a >= 0.94 and d.a <= 1.06
	_ok(custom_ok and fases.size() >= 10,
		"INSTANCE_CUSTOM valido e fases distintas (%d)" % fases.size())
	var colisoes := 0
	for f in plantas.get_children():
		if f is CollisionObject3D:
			colisoes += 1
	_ok(colisoes == 0, "sem colisao (decorativas)")

	# Auditoria da distribuicao de 12 plantas.
	_ok(DIST.size() == 12, "distribuicao tem 12 plantas")
	for tipo in 3:
		var n := 0
		for d in DIST:
			if d[0] == tipo:
				n += 1
		_ok(n == 4, "%s tem 4 plantas" % Plantas.NOMES[tipo])
	var recursos: Array = []
	for r in Tabela.POSICOES:
		recursos.append(Vector2(r.x, r.z))
	for d in Recursos.TABUAS_DEFS:
		recursos.append(Vector2(d[1], d[2]))
	for lista_bosque in [Bosque.ARVORES_REDONDAS, Bosque.PINHEIROS,
			Bosque.ARBUSTOS, Bosque.FLORES, Bosque.ROCHAS,
			Bosque.TRONCOS_CAIDOS, Bosque.COGUMELOS]:
		for d in lista_bosque:
			recursos.append(Bosque.CENTRO + Vector2(d[0], d[1]))
	var reservadas := [
		Terreno.PLATO_RUINAS.grow(1.5),
		Terreno.PLATO_OBELISCO.grow(1.5),
		Rect2(8.5, 15.5, 12.0, 8.0).grow(1.0),
		Rect2(Terreno.centro_canal(4.0) - 2.9, 2.1,
			5.8, 3.8).grow(0.8),
	]
	for r in Cruzeiro.RESERVADAS:
		reservadas.append(Rect2(r[0] - r[1],
			r[1] * 2.0).grow(1.0))
	var min_recurso := 999.0
	var min_entre := 999.0
	var min_rota := 999.0
	var min_zona := 999.0
	var min_reserva := 999.0
	var min_spawn := 999.0
	var max_desnivel := 0.0
	for i in DIST.size():
		var d: Array = DIST[i]
		var p := Vector2(d[1], d[2])
		var h := Terreno.altura(p.x, p.y)
		_ok(h > 0.82, "planta %d %s fora da agua (h=%.2f)"
			% [i, d[3], h])
		_ok(p.x >= -23.0 and p.x <= 39.0 and p.y >= -23.0
			and p.y <= 23.0 and not (p.x >= 24.0 and p.y >= 0.0),
			"planta %d dentro do mapa em L" % i)
		for a in 16:
			var q := p + Vector2(cos(TAU * a / 16.0),
				sin(TAU * a / 16.0)) * 0.8
			max_desnivel = maxf(max_desnivel,
				absf(Terreno.altura(q.x, q.y) - h))
		for r in recursos:
			min_recurso = minf(min_recurso, p.distance_to(r))
		min_rota = minf(min_rota, minf(
			_dist_rota(p, Terreno.ROTA),
			_dist_rota(p, Terreno.RAMPA_RUINAS)))
		for zona in Terreno.ZONAS_CONSTRUCAO:
			min_zona = minf(min_zona,
				p.distance_to(zona[0]) - float(zona[1]))
		for r in reservadas:
			min_reserva = minf(min_reserva, _dist_rect(p, r))
		min_spawn = minf(min_spawn,
			p.distance_to(Vector2(-2.5, 19.0)))
		for j in range(i + 1, DIST.size()):
			var e: Array = DIST[j]
			min_entre = minf(min_entre,
				p.distance_to(Vector2(e[1], e[2])))
	print("DIST12 min_recurso=", min_recurso,
		" min_entre=", min_entre, " min_rota=", min_rota,
		" min_zona=", min_zona, " min_reserva=", min_reserva,
		" min_spawn=", min_spawn,
		" max_desnivel=", max_desnivel)
	_ok(min_recurso >= 1.35,
		"distancia a recursos >= 1,35 m (min %.2f)" % min_recurso)
	_ok(min_entre >= 5.0,
		"espacamento entre plantas >= 5,0 m (min %.2f)"
		% min_entre)
	_ok(min_rota >= 2.5,
		"distancia a rota/rampa >= 2,5 m (min %.2f)" % min_rota)
	_ok(min_zona >= 1.5,
		"fora das zonas de construcao +1,5 m (min %.2f)"
		% min_zona)
	_ok(min_reserva > 0.0,
		"fora de ruinas/obelisco/barco/ponte/destrocos (min %.2f)"
		% min_reserva)
	_ok(min_spawn >= 5.0,
		"longe do spawn >= 5,0 m (min %.2f)" % min_spawn)
	_ok(max_desnivel <= 0.34,
		"desnivel sob a planta <= 0,34 m (max %.2f)"
		% max_desnivel)
	# Sem trios alinhados (fileiras artificiais).
	var min_trio := 999.0
	for i in DIST.size():
		for j in range(i + 1, DIST.size()):
			for k in range(j + 1, DIST.size()):
				var a := Vector2(DIST[i][1], DIST[i][2])
				var b := Vector2(DIST[j][1], DIST[j][2])
				var c := Vector2(DIST[k][1], DIST[k][2])
				min_trio = minf(min_trio,
					_dist_segmento(c, a, b))
	print("DIST12 min_trio_alinhado=", min_trio)
	_ok(min_trio >= 0.35,
		"sem trio alinhado (min %.2f m)" % min_trio)
	# Custo exato: soma das malhas reais x instancias.
	var tris_total := 0
	var tris_longe_total := 0
	for tipo in 3:
		tris_longe_total += plantas.tris_longe[tipo] * 4
	for f in plantas.get_children():
		if f is MultiMeshInstance3D:
			var arrays: Array = f.multimesh.mesh.surface_get_arrays(0)
			tris_total += arrays[Mesh.ARRAY_INDEX].size() / 3 \
				* f.multimesh.instance_count
	print("CUSTO12 perto=", tris_total,
		" longe=", tris_longe_total,
		" nos=", plantas.nos_desenham)
	_ok(tris_total == 6048,
		"12 plantas perto %d tris == 6048" % tris_total)

	# Capturas de zona (dia) e noite na praia sul com Nino.
	nino.visible = false
	_olhar(Vector3(-15, Terreno.altura(-15, 18) + 0.5, 18),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("01-praia-sul-camara-jogo.png")
	_olhar(Vector3(32.5, Terreno.altura(32.5, -13) + 0.8, -13),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("02-bosque.png")
	_olhar(Vector3(-20, Terreno.altura(-20, 8) + 0.6, 8),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("03-costa-oeste.png")
	_olhar(Vector3(21, Terreno.altura(21, 12.5) + 0.6, 12.5),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("04-costa-leste-sudeste.png")
	_olhar(Vector3(-1, Terreno.altura(-1, 12) + 0.5, 12),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("05-interior-vale.png")
	_olhar(Vector3(7, Terreno.altura(7, -15) + 0.7, -15),
		Vector3(10, 14.14, 10), 12.5)
	await _captura("06-canal-norte-praia-norte.png")
	day_night.set_time_of_day(22.0)
	nino.visible = true
	plantas.set_process(true)
	await _frames(6)
	var fator_ok := false
	for f in plantas.get_children():
		if f is MultiMeshInstance3D:
			var m: ShaderMaterial = f.multimesh.mesh \
				.surface_get_material(0)
			if m != null and float(m.get_shader_parameter(
					"fator_noite")) > 0.5:
				fator_ok = true
	_ok(fator_ok, "fresnel noite recebe fator_noite as 22:00")
	_olhar(Vector3(-13.2, Terreno.altura(-13.2, 20.0) + 0.8, 20.0),
		Vector3(6, 8.49, 6), 7.5)
	await _captura("07-praia-sul-noite.png")

	print("AUDITORIA ", _checks, " verificacoes, ", _erros,
		" erros")
	quit(1 if _erros > 0 else 0)
