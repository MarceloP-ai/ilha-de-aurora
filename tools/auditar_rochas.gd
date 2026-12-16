extends SceneTree
## Auditoria de producao das rochas novas (2026-12-16):
## A pedregulho unico (pedra/praia), B facetada mineral
## (minerio + cristais), C afloramento decorativo do
## bosque. Geometria/winding/normais, destinos de textura
## triplanar, MultiMesh+LOD+estagios pre-aquecidos,
## colisores, coleta so com picareta (3/3/5 golpes,
## rendimentos intactos), pedrinhas a mao, fragmentos
## facetados, save com golpes parciais/coletados e
## orcamento de triangulos por setor. VM, nao S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_rochas.gd -- --capturas

const Rocha := preload("res://scripts/rocha_comum.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Bosque := preload("res://scripts/bosque.gd")
const PASTA := "/home/hatch/workspace/godot/ilha-de-aurora-rochas/"
const CAM_OFFSET := Vector3(10.0, 14.14, 10.0)

var _checks := 0
var _erros := 0
var _cache_tris := {}


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _dentro_l(x: float, z: float) -> bool:
	# Mapa em L: principal 48x48 + anexo leste do bosque.
	if x >= -24.0 and x <= 24.0 and z >= -24.0 and z <= 24.0:
		return true
	return x > 24.0 and x <= 40.0 and z >= -24.0 and z <= 0.0


func _caixa_dentro_l(centro: Vector3, meia: float) -> bool:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			if not _dentro_l(centro.x + sx * meia,
					centro.z + sz * meia):
				return false
	return true


func _meia_rocha(variante: String, escala: float) -> float:
	# Raio conservador da AABB (rotacao em Y troca x/z).
	var aabb := Rocha.malha(variante, false).get_aabb()
	return maxf(aabb.size.x, aabb.size.z) * 0.5 * escala


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(camera: Camera3D, alvo: Vector3, tamanho: float,
		nome: String) -> void:
	camera.size = tamanho
	camera.position = alvo + CAM_OFFSET * (tamanho / 12.5)
	camera.look_at(alvo, Vector3.UP)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img.save_png(PASTA + nome) == OK, "captura " + nome)
	print("CAPTURA ", PASTA + nome, " ", img.get_size())


func _auditar_malha(nome: String, malha: ArrayMesh) -> void:
	var arr := malha.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var degenerados := 0
	var winding_errado := 0
	var normais_ruins := 0
	for t in range(0, indices.size(), 3):
		var a := verts[indices[t]]
		var b := verts[indices[t + 1]]
		var c := verts[indices[t + 2]]
		var cruz := (b - a).cross(c - a)
		if cruz.length() < 0.0000001:
			degenerados += 1
		elif cruz.normalized().dot(normals[indices[t]]) < 0.5:
			winding_errado += 1
	for n in normals:
		if absf(n.length() - 1.0) > 0.01:
			normais_ruins += 1
	var caixa := malha.get_aabb()
	print("MALHA ", nome, " tris=", Rocha.tris(malha),
		" aabb=", caixa)
	_ok(degenerados == 0, nome + " sem degenerados")
	_ok(winding_errado == 0, nome + " winding/normais coerentes")
	# Winding consistente em relacao ao centro: sinal
	# radial maioritario (frente horaria no Godot);
	# mistura desenharia casca oca com cull_back.
	var centro_caixa := caixa.get_center()
	var radiais_pos := 0
	var radiais_neg := 0
	for t in range(0, indices.size(), 3):
		var centroide: Vector3 = (verts[indices[t]]
			+ verts[indices[t + 1]]
			+ verts[indices[t + 2]]) / 3.0
		var radial := centroide - centro_caixa
		if radial.length() < 0.2:
			continue
		var sinal := normals[indices[t]].dot(radial.normalized())
		if sinal > 0.25:
			radiais_pos += 1
		elif sinal < -0.25:
			radiais_neg += 1
	_ok(maxi(radiais_pos, radiais_neg)
			>= int((radiais_pos + radiais_neg) * 0.72),
		nome + " winding consistente (sem casca oca)")
	_ok(normais_ruins == 0, nome + " normais unitarias")
	_ok(malha.get_surface_count() == 1,
		nome + " uma superficie (1 draw call por grupo)")


func _tris(malha: Mesh) -> int:
	if malha == null:
		return 0
	var chave := malha.get_instance_id()
	if _cache_tris.has(chave):
		return _cache_tris[chave]
	var total := Rocha.tris(malha)
	_cache_tris[chave] = total
	return total


func _medir(cena: Node, camera: Camera3D) -> Array:
	# Frustum + visibility_range, como auditar_bosque.gd;
	# MultiMesh conta visible_instance_count.
	var planos := camera.get_frustum()
	var tris := 0
	var draws := 0
	var pilha: Array = [cena]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is CanvasLayer or no is Control:
			continue
		for filho in no.get_children():
			pilha.append(filho)
		var aabb := AABB()
		var t := 0
		var d := 0
		if no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() \
					or mmi.multimesh == null \
					or mmi.multimesh.visible_instance_count == 0:
				continue
			aabb = mmi.global_transform * mmi.get_aabb()
			t = _tris(mmi.multimesh.mesh) \
				* mmi.multimesh.visible_instance_count
			d = 1
		elif no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var centro := mi.global_position \
				+ mi.get_aabb().get_center()
			var dist := camera.position.distance_to(centro)
			if mi.visibility_range_end > 0.0 and dist \
					> mi.visibility_range_end \
					+ mi.visibility_range_end_margin:
				continue
			if mi.visibility_range_begin > 0.0 and dist \
					< mi.visibility_range_begin \
					- mi.visibility_range_begin_margin:
				continue
			aabb = mi.global_transform * mi.get_aabb()
			t = _tris(mi.mesh)
			d = 1
		elif no is GPUParticles3D:
			var part := no as GPUParticles3D
			if not part.is_visible_in_tree() \
					or part.draw_pass_1 == null:
				continue
			aabb = part.global_transform * part.visibility_aabb
			t = _tris(part.draw_pass_1) * part.amount
			d = 1
		else:
			continue
		var dentro := true
		for plano in planos:
			var p: Plane = plano
			var canto := Vector3(
				aabb.position.x if p.normal.x > 0.0
				else aabb.end.x,
				aabb.position.y if p.normal.y > 0.0
				else aabb.end.y,
				aabb.position.z if p.normal.z > 0.0
				else aabb.end.z)
			if p.normal.dot(canto) > p.d:
				dentro = false
				break
		if dentro:
			tris += t
			draws += d
	return [tris, draws]


func _soma_grupo(gestor: Node, variante: String,
		estagio: int) -> int:
	var soma := 0
	for chave in gestor.grupos():
		var g: MultiMeshInstance3D = gestor.grupos()[chave]
		if String(g.get_meta("variante")) == variante \
				and int(g.get_meta("estagio")) == estagio \
				and not bool(g.get_meta("longe")):
			soma += g.multimesh.visible_instance_count
	return soma


func _indice_tipo(nos: Array, tipo: String, ocorrencia := 0) -> int:
	var vistos := 0
	for i in nos.size():
		if String(nos[i]["type"]) == tipo:
			if vistos == ocorrencia:
				return i
			vistos += 1
	return -1


func _posicionar_perto(nino: Node3D, recursos: Node,
		nos: Array, indice: int, distancia := 1.45) -> bool:
	# Procura direcao livre: outro no mais perto (areia,
	# folhas) roubaria o golpe e a auditoria falharia.
	var rotulos := {"pedra": "Coletar Pedra",
		"rocha_praia": "Coletar Rocha da praia",
		"rocha": "Coletar Rocha dura",
		"pedrinhas": "Coletar Pedrinhas"}
	var esperado := String(rotulos.get(
		String(nos[indice]["type"]), ""))
	for k in 16:
		var ang := TAU * float(k) / 16.0
		nino.position = (nos[indice]["pos"] as Vector3) \
			+ Vector3(cos(ang) * distancia, 0.2,
				sin(ang) * distancia)
		nino.velocity = Vector3.ZERO
		await _frames(2)
		var ctx: Dictionary = recursos.contexto_interacao_atual()
		if String(ctx.get("rotulo", "")).begins_with(esperado):
			return true
	return false


func _golpear(recursos: Node, vezes: int) -> bool:
	var tudo := true
	for golpe in vezes:
		var tentativas := 0
		while not recursos.collect_nearest() and tentativas < 30:
			await create_timer(0.12).timeout
			tentativas += 1
		if tentativas >= 30:
			tudo = false
		await create_timer(0.4).timeout
	return tudo


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	# --- geometria, medidas, destinos ---
	for variante in ["a", "b", "c"]:
		for longe in [false, true]:
			_auditar_malha(variante + (" longe" if longe else " perto"),
				Rocha.malha(variante, longe))
		_ok(Rocha.tris(Rocha.malha(variante, true))
			< Rocha.tris(Rocha.malha(variante, false)),
			"LOD " + variante + " mais leve")
	_auditar_malha("fragmento", Rocha.malha("fragmento", false))
	_auditar_malha("cristal", Rocha.malha("cristal", false))
	var aabb_a := Rocha.malha("a", false).get_aabb()
	var altura_a := aabb_a.size.y * Rocha.escala_de(false)
	var altura_praia := aabb_a.size.y * Rocha.escala_de(true)
	print("A altura pedra=", altura_a, " praia=", altura_praia,
		" largura=", aabb_a.size.x * Rocha.escala_de(false))
	_ok(altura_a > 1.95 and altura_a < 2.35,
		"A pedra a altura do rosto (Nino 2,59 m)")
	_ok(altura_praia > altura_a and altura_praia < 2.5,
		"A praia maior que a pedra")
	_ok(aabb_a.position.y > -0.05 and aabb_a.position.y < 0.3,
		"A base assentada")
	var aabb_b := Rocha.malha("b", false).get_aabb()
	_ok(aabb_b.size.y * Rocha.escala_minerio() > 1.8
		and aabb_b.size.y * Rocha.escala_minerio() < 2.3,
		"B minerio a altura do rosto")
	var aabb_c := Rocha.malha("c", false).get_aabb()
	_ok(aabb_c.size.y > 1.9 and aabb_c.size.y < 2.3
		and aabb_c.position.y >= 0.0,
		"C afloramento assentado ~2,10 m")
	_ok(Rocha.tris(Rocha.malha("a", false)) < 500
		and Rocha.tris(Rocha.malha("b", false)) < 800
		and Rocha.tris(Rocha.malha("c", false)) < 400,
		"variantes dentro do orcamento por rocha")
	_ok(Rocha.destinos().size() == 5,
		"5 destinos de textura registados")
	for variante2 in ["a", "b", "c", "fragmento",
			"fragmento_minerio", "pedrinha"]:
		var mat := Rocha.material(variante2, 0)
		_ok(mat.shader.resource_path
			== "res://shaders/rocha_triplanar.gdshader"
			and mat.get_shader_parameter("atlas") != null,
			"material triplanar " + variante2)
	_ok(float(Rocha.material("a", 1)
		.get_shader_parameter("dano")) > 0.4
		and float(Rocha.material("a", 2)
		.get_shader_parameter("dano")) > 0.9,
		"A rachadura progressiva nos materiais")
	_ok(float(Rocha.material("b", 4)
		.get_shader_parameter("dano")) > 0.9
		and (Rocha.material("b", 0)
		.get_shader_parameter("tinta") as Vector3).z > 0.6,
		"B dano progressivo e tinta escura azulada")
	# --- cena de producao ---
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(16)
	var nino: Node3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	var recursos: Node = cena.get_node("Recursos")
	var ferramentas: Node = cena.get_node("Ferramentas")
	var bosque: Node = cena.get_node_or_null("Bosque")
	var gestor: Node = recursos.get_rochas_gestor()
	_ok(gestor != null, "gestor MultiMesh das rochas montado")
	var nos: Array = recursos.get_nodes()
	var contagens := {}
	for n in nos:
		contagens[String(n["type"])] = \
			int(contagens.get(String(n["type"]), 0)) + 1
	print("NOS ", contagens)
	_ok(int(contagens.get("pedra", 0)) == 16
		and int(contagens.get("rocha_praia", 0)) == 6
		and int(contagens.get("rocha", 0)) == 4
		and int(contagens.get("pedrinhas", 0)) == 12,
		"contagens de rochas intactas")
	_ok(gestor.total() == 26,
		"26 rochas coletaveis no gestor (%d)" % gestor.total())
	var grupos: Dictionary = gestor.grupos()
	_ok(grupos.size() == 64,
		"64 grupos variante+estagio+LOD+quadrante (%d)"
		% grupos.size())
	var soma_a0 := 0
	var soma_b0 := 0
	var lod_ok := true
	var malhas_cache := true
	for chave in grupos:
		var g: MultiMeshInstance3D = grupos[chave]
		malhas_cache = malhas_cache and g.multimesh.mesh \
			== Rocha.malha(String(g.get_meta("variante")),
				bool(g.get_meta("longe")))
		if bool(g.get_meta("longe")):
			lod_ok = lod_ok \
				and g.visibility_range_begin == 27.0 \
				and g.visibility_range_end == 46.0
		else:
			lod_ok = lod_ok and g.visibility_range_end == 30.0
			if int(g.get_meta("estagio")) == 0:
				if String(g.get_meta("variante")) == "a":
					soma_a0 += g.multimesh.visible_instance_count
				else:
					soma_b0 += g.multimesh.visible_instance_count
	_ok(soma_a0 == 22 and soma_b0 == 4,
		"instancias intactas A=22 B=4")
	_ok(lod_ok, "LOD perto/longe nas rochas coletaveis")
	_ok(malhas_cache, "grupos usam malhas A/B do cache")
	# Bosque: variante C decorativa.
	var info: Dictionary = bosque.get_info()
	var nomes := {}
	for no in info["instancias"]:
		nomes[String(no.name)] = no
	_ok(nomes.has("Rochas") and nomes.has("RochasLonge"),
		"bosque com Rochas/RochasLonge")
	var rochas_bosque: MultiMeshInstance3D = nomes["Rochas"]
	_ok(rochas_bosque.multimesh.mesh == Rocha.malha("c", false)
		and (nomes["RochasLonge"] as MultiMeshInstance3D)
		.multimesh.mesh == Rocha.malha("c", true),
		"bosque usa variante C perto/longe")
	_ok(rochas_bosque.multimesh.instance_count == 6
		and int(info["colisores"]) == 30,
		"6 rochas decorativas e 30 colisores do bosque")
	# Colisores dos nos coletaveis intactos.
	var i_pedra := _indice_tipo(nos, "pedra")
	var i_praia := _indice_tipo(nos, "rocha_praia")
	var i_minerio := _indice_tipo(nos, "rocha")
	var i_pedrinhas := _indice_tipo(nos, "pedrinhas")
	for par in [[i_pedra, 2.10], [i_praia, 2.30],
			[i_minerio, 1.85]]:
		var forma: CollisionShape3D = nos[int(par[0])]["shape"]
		var caixa := forma.shape as BoxShape3D
		_ok(absf(caixa.size.x - float(par[1])) < 0.01,
			"colisor intacto " + String(nos[int(par[0])]["type"]))
	var posicoes_rochas := {}
	var duplicadas := 0
	for n in nos:
		if String(n["type"]) in ["pedra", "rocha_praia", "rocha"]:
			var chave_pos := str(snappedf((n["pos"] as Vector3).x, 0.1)) \
				+ "|" + str(snappedf((n["pos"] as Vector3).z, 0.1))
			if posicoes_rochas.has(chave_pos):
				duplicadas += 1
			posicoes_rochas[chave_pos] = true
	_ok(duplicadas == 0,
		"nenhuma rocha coletavel empilhada no mesmo ponto")
	# Limites do mapa em L: AABB inteira de cada rocha de
	# producao dentro do terreno (principal + anexo).
	var fora_coletaveis := 0
	for r in gestor.get("_rochas"):
		if not _caixa_dentro_l(r["pos"],
				_meia_rocha(String(r["variante"]),
					float(r["escala"]))):
			fora_coletaveis += 1
	_ok(fora_coletaveis == 0,
		"26 rochas coletaveis dentro dos limites do mapa")
	var fora_pedrinhas := 0
	for n in nos:
		if String(n["type"]) == "pedrinhas" \
				and not _caixa_dentro_l(n["pos"], 0.6):
			fora_pedrinhas += 1
	_ok(fora_pedrinhas == 0,
		"12 pedrinhas dentro dos limites do mapa")
	var fora_bosque := 0
	for item in Bosque.ROCHAS:
		var pos_c := Vector3(
			Bosque.CENTRO.x + float(item[0]), 0.0,
			Bosque.CENTRO.y + float(item[1]))
		if not _caixa_dentro_l(pos_c,
				_meia_rocha("c", float(item[2]) * 0.78)):
			fora_bosque += 1
	_ok(fora_bosque == 0,
		"6 rochas C do bosque dentro do anexo leste")
	_ok((nos[i_minerio]["cristais"] as Array).size() == 3,
		"minerio com 3 cristais facetados")
	# --- capturas de contexto (antes de coletar) ---
	if capturas:
		var hud := cena.get_node_or_null("CanvasLayer") as CanvasLayer
		if hud != null:
			hud.visible = false
		for nuvem in cena.get("_cloud_nodes"):
			(nuvem as Node3D).visible = false
		var dia_noite: Node = cena.get_node("CicloDiaNoite")
		dia_noite.set_time_of_day(10.0)
		nino.set("_intro_lying", false)
		nino.set("_waking", false)
		var i_praia_cap := _indice_tipo(nos, "rocha_praia", 5)
		var pos_praia: Vector3 = nos[i_praia_cap]["pos"]
		nino.position = pos_praia + Vector3(2.0, 0.1, 2.0)
		await _captura(camera, pos_praia + Vector3(0, 1.0, 0),
			8.0, "rochas-a-praia.png")
		var pos_min: Vector3 = nos[_indice_tipo(nos, "rocha", 1)]["pos"]
		nino.position = pos_min + Vector3(-2.0, 0.1, 2.0)
		await _captura(camera, pos_min + Vector3(0, 1.0, 0),
			8.0, "rochas-b-minerio.png")
		nino.position = Vector3(27.0,
			Terreno.altura(27.0, -19.0), -19.0)
		await _captura(camera, Vector3(25.2,
			Terreno.altura(25.2, -21.4) + 0.7, -21.4),
			8.0, "rochas-c-bosque.png")
		# Linha de estagios temporaria na praia sul, toda
		# dentro do mapa (a versao anterior punha A0 com
		# centro em z=25,05, fora do limite z=24, e A1
		# pendurada na borda: parecia rocha fora do mapa).
		var linha := Node3D.new()
		linha.name = "LinhaEstagiosAuditoria"
		cena.add_child(linha)
		var base_y := Terreno.altura(-10.0, 17.5)
		var specs := [["a", 0], ["a", 1], ["a", 2],
			["b", 0], ["b", 2], ["b", 4], ["c", 0]]
		var fila_fora := 0
		for i in specs.size():
			var mi := MeshInstance3D.new()
			mi.mesh = Rocha.malha(String(specs[i][0]), false)
			mi.material_override = Rocha.material(
				String(specs[i][0]), int(specs[i][1]))
			var esc := 1.05 if String(specs[i][0]) != "c" else 0.8
			mi.scale = Vector3.ONE * esc
			var px := -16.0 + float(i) * 2.0
			var pz := 20.5 - float(i) * 1.0
			mi.position = Vector3(px, Terreno.altura(px, pz), pz)
			if not _caixa_dentro_l(mi.position,
					_meia_rocha(String(specs[i][0]), esc)):
				fila_fora += 1
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			linha.add_child(mi)
			var rotulo := Label3D.new()
			rotulo.text = String(specs[i][0]).to_upper() \
				+ " " + str(specs[i][1])
			rotulo.font_size = 64
			rotulo.pixel_size = 0.005
			rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			rotulo.no_depth_test = true
			rotulo.modulate = Color(0.08, 0.10, 0.12)
			rotulo.outline_size = 10
			rotulo.outline_modulate = Color(1, 1, 1, 0.92)
			rotulo.position = mi.position + Vector3(0, 3.0, 0)
			linha.add_child(rotulo)
		_ok(fila_fora == 0,
			"fila de estagios da auditoria dentro do mapa")
		# Camera segue o Nino: ele fica no centro da fila,
		# deslocado para o lado da camera, senao B4/C0
		# saem do enquadramento.
		nino.position = Vector3(-8.4,
			Terreno.altura(-8.4, 20.7), 20.7)
		await _captura(camera, Vector3(-10.0, base_y + 1.0, 17.5),
			15.5, "rochas-estagios.png")
		linha.queue_free()
		await _frames(3)
	# --- coleta: pedra so com picareta, 3 golpes, +1 ---
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.set("_sleeping", false)
	nino.set("_lie_amount", 0.0)
	var inv0: Dictionary = recursos.get_inventory()
	var pos_pedra: Vector3 = nos[i_pedra]["pos"]
	_ok(await _posicionar_perto(nino, recursos, nos, i_pedra),
		"aproximacao livre da pedra")
	ferramentas.unequip()
	_ok(not recursos.collect_nearest()
		and int(nos[i_pedra]["hits"]) == 0,
		"sem picareta nao parte a pedra")
	ferramentas.set("_owned", {"picareta": 100})
	_ok(ferramentas.equip("picareta"), "picareta equipada")
	_ok(await _golpear(recursos, 1), "golpe 1/3 na pedra")
	_ok(int(gestor.estado(
		int(nos[i_pedra]["rocha_indice"]))["estagio"]) == 1,
		"pedra rachada apos 1 golpe")
	_ok(await _golpear(recursos, 1), "golpe 2/3 na pedra")
	_ok(int(gestor.estado(
		int(nos[i_pedra]["rocha_indice"]))["estagio"]) == 2,
		"pedra muito rachada apos 2 golpes")
	_ok(await _golpear(recursos, 1), "golpe 3/3 na pedra")
	var inv1: Dictionary = recursos.get_inventory()
	_ok(int(inv1["pedra"]) - int(inv0["pedra"]) == 1,
		"pedra +1 Pedra")
	_ok(not bool(nos[i_pedra]["active"])
		and not bool(gestor.estado(
			int(nos[i_pedra]["rocha_indice"]))["ativa"]),
		"pedra coletada some da instancia")
	var desmontagem: Node = recursos.get_desmontagem()
	_ok(desmontagem.pecas_ativas() > 0,
		"fragmentos facetados lancados (%d pecas)"
		% desmontagem.pecas_ativas())
	var usa_fragmento := false
	for peca in desmontagem.get("_pecas"):
		if (peca["mi"] as MeshInstance3D).mesh \
				== Rocha.malha("fragmento", false):
			usa_fragmento = true
	_ok(usa_fragmento, "pecas usam malha fragmento, sem cubinhos")
	if capturas:
		await _captura(camera, pos_pedra + Vector3(0, 0.7, 0),
			9.0, "rochas-fragmentos.png")
	# Praia: 3 golpes, +2.
	_ok(await _posicionar_perto(nino, recursos, nos, i_praia, 1.5),
		"aproximacao livre da praia")
	_ok(await _golpear(recursos, 3), "3 golpes na rocha da praia")
	var inv2: Dictionary = recursos.get_inventory()
	_ok(int(inv2["pedra"]) - int(inv1["pedra"]) == 2,
		"rocha da praia +2 Pedra")
	# Minerio: 5 golpes, dano progressivo, +2 +1.
	var escala_cristal0: Vector3 = (nos[i_minerio]["cristais"][0]
		as MeshInstance3D).scale
	var pos_min2: Vector3 = nos[i_minerio]["pos"]
	_ok(await _posicionar_perto(nino, recursos, nos, i_minerio, 1.4),
		"aproximacao livre do minerio")
	_ok(await _golpear(recursos, 2), "2 golpes no minerio")
	_ok(int(gestor.estado(
		int(nos[i_minerio]["rocha_indice"]))["estagio"]) == 2,
		"minerio estagio 2 apos 2 golpes")
	_ok((nos[i_minerio]["cristais"][0] as MeshInstance3D)
		.scale.y < escala_cristal0.y,
		"cristais encolhem com o dano")
	_ok(await _golpear(recursos, 3), "5 golpes no minerio")
	var inv3: Dictionary = recursos.get_inventory()
	_ok(int(inv3["pedra"]) - int(inv2["pedra"]) == 2
		and int(inv3["minerio"]) - int(inv2["minerio"]) == 1,
		"minerio +2 Pedra +1 Minerio")
	# Pedrinhas a mao: +1.
	ferramentas.unequip()
	_ok(await _posicionar_perto(nino, recursos, nos,
		i_pedrinhas, 1.0), "aproximacao livre das pedrinhas")
	_ok(await _golpear(recursos, 1), "pedrinhas a mao")
	var inv4: Dictionary = recursos.get_inventory()
	_ok(int(inv4["pedra"]) - int(inv3["pedra"]) == 1,
		"pedrinhas +1 Pedra a mao")
	# --- save: golpes parciais e coletados repoem ---
	var i_pedra2 := _indice_tipo(nos, "pedra", 1)
	var i_minerio2 := _indice_tipo(nos, "rocha", 1)
	recursos.apply_save_data({
		"inventory": {}, "total": 0, "dig": 0, "fire_level": 0,
		"fire_pos": [11.0, 12.0], "has_torch": false,
		"torch_equipped": false,
		"collected": [i_praia],
		"hits": [[i_pedra2, 2], [i_minerio2, 3]], "beds": []})
	await _frames(3)
	_ok(int(gestor.estado(
		int(nos[i_pedra2]["rocha_indice"]))["estagio"]) == 2
		and int(gestor.estado(
			int(nos[i_minerio2]["rocha_indice"]))["estagio"]) == 3,
		"save repoe estagios parciais A/B")
	_ok(not bool(gestor.estado(
		int(nos[i_praia]["rocha_indice"]))["ativa"]),
		"save repoe rocha coletada escondida")
	_ok(bool(gestor.estado(
		int(nos[i_pedra]["rocha_indice"]))["ativa"]),
		"save antigo repoe rochas inteiras")
	recursos.apply_save_data({
		"inventory": {}, "total": 0, "dig": 0, "fire_level": 0,
		"fire_pos": [11.0, 12.0], "has_torch": false,
		"torch_equipped": false, "collected": [], "hits": [],
		"beds": []})
	await _frames(3)
	_ok(_soma_grupo(gestor, "a", 0) == 22
		and _soma_grupo(gestor, "b", 0) == 4,
		"reset repoe todas as instancias")
	# --- desempenho por setor ---
	var dia_noite2: Node = cena.get_node("CicloDiaNoite")
	dia_noite2.set_time_of_day(10.0)
	for ponto in [["praia_spawn", Vector3(0, 1.4, 18)],
			["minerio_leste", pos_min2],
			["bosque_clareira", Vector3(32, 1.9, -14)],
			["ruinas", Vector3(-13.5, 7.14, -11)],
			["vale_ponte", Vector3(2, 1.6, -2)]]:
		var alvo: Vector3 = ponto[1]
		nino.position = alvo
		camera.size = 12.5
		camera.position = alvo + CAM_OFFSET
		camera.look_at(alvo, Vector3.UP)
		await _frames(4)
		var soma := _medir(cena, camera)
		print("PERF ", ponto[0], " tris=", soma[0],
			" draws_aprox=", soma[1])
		_ok(soma[0] <= 60000,
			"orcamento 60k em " + String(ponto[0]))
	print("AUDITORIA_ROCHAS checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
