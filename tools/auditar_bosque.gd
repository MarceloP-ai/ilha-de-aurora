extends SceneTree
## Auditoria de producao do Pequeno Bosque / anexo leste
## (opcao B aprovada 2026-12-16): geometria e destinos
## de textura, terreno hibrido em L (42 chunks), costura
## e acesso pelo obelisco subiveis, chao fisico, limite
## do Nino, construcoes reservadas, coleta (arvores com
## Machado 3 golpes +2 Madeira +1 Folhas; arbustos a mao
## 2 toques), save antigo sem indices novos e save novo
## com coletados/golpes, LOD e orcamento de triangulos.
## Contagem da VM, NAO FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_bosque.gd -- --capturas

const Bosque := preload("res://scripts/bosque.gd")
const Rocha := preload("res://scripts/rocha_comum.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const PASTA := "/home/hatch/workspace/godot/ilha-de-aurora-bosque/"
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


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img.save_png(PASTA + nome) == OK, "captura " + nome)
	print("CAPTURA ", PASTA + nome, " ", img.get_size())


func _aabb(c) -> AABB:
	var caixa := AABB(c.verts[0], Vector3.ZERO)
	for v in c.verts:
		caixa = caixa.expand(v)
	return caixa


func _auditar_coletor(nome: String, c) -> void:
	var degenerados := 0
	var winding_errado := 0
	var uv_motivo_fora := 0
	for t in range(0, c.indices.size(), 3):
		var ia: int = c.indices[t]
		var ib: int = c.indices[t + 1]
		var ic: int = c.indices[t + 2]
		var a: Vector3 = c.verts[ia]
		var b: Vector3 = c.verts[ib]
		var d: Vector3 = c.verts[ic]
		var cruz := (b - a).cross(d - a)
		if cruz.length() < 0.000001:
			degenerados += 1
			continue
		if cruz.normalized().dot(c.normals[ia]) < 0.5:
			winding_errado += 1
		var destino := int(round(c.uv2s[ia].x))
		if destino == Bosque.D_TOPO \
				or destino == Bosque.D_COGUMELO:
			for idx in [ia, ib, ic]:
				var uv: Vector2 = c.uvs[idx]
				if uv.x < -0.01 or uv.x > 1.01 \
						or uv.y < -0.01 or uv.y > 1.01:
					uv_motivo_fora += 1
	_ok(degenerados == 0, nome + " sem degenerados")
	_ok(winding_errado == 0,
		nome + " winding/normais coerentes")
	_ok(uv_motivo_fora == 0,
		nome + " UV de motivo dentro de 0..1")


func _tris(malha: Mesh) -> int:
	if malha == null:
		return 0
	var chave := malha.get_instance_id()
	if _cache_tris.has(chave):
		return _cache_tris[chave]
	var total := 0
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var vtx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		total += (idx.size() / 3) if idx.size() > 0 \
			else (vtx.size() / 3)
	_cache_tris[chave] = total
	return total


func _medir(cena: Node, camera: Camera3D) -> Array:
	# Frustum + visibility_range (perto/longe do bosque
	# contam so o par activo a distancia da camara).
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
					or mmi.multimesh == null:
				continue
			var centro := mmi.global_transform \
				* mmi.get_aabb().get_center()
			var dist := camera.position.distance_to(centro)
			if mmi.visibility_range_end > 0.0 and dist \
					> mmi.visibility_range_end \
					+ mmi.visibility_range_end_margin:
				continue
			if mmi.visibility_range_begin > 0.0 and dist \
					< mmi.visibility_range_begin \
					- mmi.visibility_range_begin_margin:
				continue
			aabb = mmi.global_transform * mmi.get_aabb()
			var n_inst := mmi.multimesh.visible_instance_count
			if n_inst < 0:
				n_inst = mmi.multimesh.instance_count
			t = _tris(mmi.multimesh.mesh) * n_inst
			d = mmi.multimesh.mesh.get_surface_count()
		elif no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var centro2 := mi.global_position \
				+ mi.get_aabb().get_center()
			var dist2 := camera.position.distance_to(centro2)
			if mi.visibility_range_end > 0.0 and dist2 \
					> mi.visibility_range_end \
					+ mi.visibility_range_end_margin:
				continue
			if mi.visibility_range_begin > 0.0 and dist2 \
					< mi.visibility_range_begin \
					- mi.visibility_range_begin_margin:
				continue
			aabb = mi.global_transform * mi.get_aabb()
			t = _tris(mi.mesh)
			d = mi.mesh.get_surface_count()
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	# --- geometria / medidas (auditoria minuciosa) ---
	var tipos := {
		"tronco_redondo": Bosque._tronco_redondo(),
		"copa_redonda": Bosque._copa_redonda(),
		"copa_redonda_longe": Bosque._copa_redonda(true),
		"tronco_pinheiro": Bosque._tronco_pinheiro(),
		"copa_pinheiro": Bosque._copa_pinheiro(),
		"copa_pinheiro_longe": Bosque._copa_pinheiro(true),
		"arbusto": Bosque._arbusto(),
		"flores": Bosque._flores(),
		"tronco_caido": Bosque._tronco_caido(),
		"cogumelo": Bosque._cogumelo(),
	}
	for nome in tipos:
		_auditar_coletor(nome, tipos[nome])
	# Rochas decorativas: variante C triplanar (rocha_comum).
	_ok(Rocha.tris(Rocha.malha("c", true))
		< Rocha.tris(Rocha.malha("c", false)),
		"rocha C do bosque com LOD mais leve")
	var copa := _aabb(tipos["copa_redonda"])
	_ok(copa.position.y + copa.size.y > 5.2
		and copa.position.y + copa.size.y < 5.7,
		"arvore redonda topo ~5,45 m (Nino 2,59 m)")
	var pin := _aabb(tipos["copa_pinheiro"])
	_ok(pin.position.y + pin.size.y > 5.8
		and pin.position.y + pin.size.y < 6.2,
		"pinheiro topo ~6,0 m")

	# --- cena de producao ---
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(14)
	var nino: Node3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	var recursos: Node = cena.get_node("Recursos")
	var ferramentas: Node = cena.get_node("Ferramentas")
	var bosque: Node = cena.get_node_or_null("Bosque")
	_ok(bosque != null, "bosque montado na producao")
	var info: Dictionary = bosque.get_info()
	var terreno: Node = cena.get_node("TerrenoMigracao")
	var chunks: Array = []
	for filho in terreno.get_children():
		if String(filho.name).begins_with("Chunk_"):
			chunks.append(filho)
	_ok(chunks.size() == 42,
		"42 chunks (36 + 6 anexo) (%d)" % chunks.size())
	_ok(terreno.get_node_or_null("ColisaoAnexoBosque") != null,
		"colisao propria do anexo")
	_ok(terreno.get_node_or_null("BaseAnexoBosque") != null,
		"base da maquete do anexo")
	_ok(int(info["colisores"]) == 30,
		"30 colisores do bosque (%d)" % int(info["colisores"]))
	# LOD + destinos + tris do bosque.
	var nomes := {}
	var perto := 0
	var longe := 0
	var destinos := {}
	for no in info["instancias"]:
		nomes[String(no.name)] = no
		var qtd := 1
		if no is MultiMeshInstance3D:
			qtd = no.multimesh.instance_count
		if String(no.name).ends_with("Longe"):
			longe += int(no.get_meta("tris_instancia")) * qtd
		else:
			perto += int(no.get_meta("tris_instancia")) * qtd
		for d in no.get_meta("tris_destino"):
			destinos[int(d)] = true
	print("BOSQUE tris perto=", perto, " longe=", longe,
		" draws=", info["instancias"].size())
	for base in ["TroncosRedondos", "CopasRedondas",
			"TroncosPinheiros", "CopasPinheiros", "Arbustos",
			"Flores", "Rochas", "TroncosCaidos", "Cogumelos"]:
		_ok(nomes.has(base) and nomes.has(base + "Longe"),
			"LOD perto/longe " + base)
	_ok(destinos.size() == 11,
		"11 destinos do atlas do bosque (C triplanar)")
	_ok(perto < 7000 and longe < perto,
		"bosque leve com LOD (%d/%d)" % [perto, longe])
	# Espacamento / clareira / bases no terreno.
	var arvores: Array = []
	var desvio_base := 0.0
	for item in info["arvores"]:
		var p: Vector3 = item["pos"]
		arvores.append(Vector2(p.x, p.z))
		desvio_base = maxf(desvio_base,
			absf(p.y - Terreno.altura(p.x, p.z)))
	var min_esp := 999.0
	var min_clareira := 999.0
	for i in arvores.size():
		min_clareira = minf(min_clareira,
			arvores[i].distance_to(Vector2(32, -14)))
		for j in range(i + 1, arvores.size()):
			min_esp = minf(min_esp,
				arvores[i].distance_to(arvores[j]))
	print("BOSQUE espacamento_min=", min_esp,
		" clareira_raio=", min_clareira,
		" desvio_base=", desvio_base)
	_ok(arvores.size() == 10, "10 arvores no anexo")
	_ok(min_esp >= 3.4, "espacamento minimo >=3,4 m")
	_ok(min_clareira >= 3.5, "clareira livre raio >=3,5 m")
	_ok(desvio_base < 0.01, "bases das arvores no terreno")
	# Costura + trilha de acesso: degraus a cada 0,25 m.
	var pior_costura := 0.0
	var z := -23.5
	while z <= -0.5:
		var anterior := Terreno.altura(23.0, z)
		var x := 23.25
		while x <= 29.0:
			var h := Terreno.altura(x, z)
			pior_costura = maxf(pior_costura, absf(h - anterior))
			anterior = h
			x += 0.25
		z += 0.5
	print("COSTURA pior_passo_0.25m=", pior_costura)
	_ok(pior_costura <= 0.35, "costura do anexo subivel")
	var pior_trilha := 0.0
	var anterior_t := Terreno.altura(15.0, -12.0)
	var xt := 15.25
	while xt <= 32.0:
		var ht := Terreno.altura(xt, -12.0)
		pior_trilha = maxf(pior_trilha, absf(ht - anterior_t))
		anterior_t = ht
		xt += 0.25
	print("TRILHA_OBELISCO_BOSQUE pior_passo=", pior_trilha)
	_ok(pior_trilha <= 0.35,
		"acesso obelisco->bosque sem degraus altos")
	# Chao fisico em grade no anexo + trilha.
	var espaco = cena.get_world_3d().direct_space_state
	var sem_chao := 0
	var amostras := 0
	var gx := 24.5
	while gx <= 39.5:
		var gz := -23.5
		while gz <= -0.5:
			var h := Terreno.altura(gx, gz)
			var consulta := PhysicsRayQueryParameters3D.create(
				Vector3(gx, h + 3.0, gz),
				Vector3(gx, h - 2.0, gz))
			amostras += 1
			if espaco.intersect_ray(consulta).is_empty():
				sem_chao += 1
			gz += 1.0
		gx += 1.0
	print("ANEXO grade=", amostras, " sem_chao=", sem_chao)
	_ok(sem_chao == 0, "chao fisico em todo o anexo")
	# Limite em L + construcoes reservadas.
	_ok(Terreno.limitar_posicao(39.0, -12.0) == Vector2(39.0, -12.0),
		"limite permite anexo norte")
	_ok(Terreno.limitar_posicao(39.0, 10.0).y <= -0.5,
		"limite fecha sudeste inexistente")
	_ok(Terreno.limitar_posicao(0.0, 20.0) == Vector2(0.0, 20.0),
		"limite original intacto")
	_ok(not Terreno.area_construivel(Vector2(32, -14),
		Vector2(1, 1)), "bosque reservado sem construcoes")
	_ok(not Terreno.area_construivel(Vector2(26, -12),
		Vector2(1, 1)), "entrada do bosque reservada")
	# Recursos: 106 originais + 22 do bosque.
	var nos: Array = recursos.get_nodes()
	_ok(nos.size() == 140, "140 nos (106 + 22 bosque + 12 tabuas) (%d)"
		% nos.size())
	var originais_fora := 0
	for i in 106:
		var p: Vector3 = nos[i]["pos"]
		if p.x > 23.0:
			originais_fora += 1
	_ok(originais_fora == 0,
		"recursos originais fora do anexo (inalterados)")
	_ok(String(nos[106]["type"]) == "arvore_bosque"
		and String(nos[116]["type"]) == "arbusto",
		"indices novos 106+ sem renumerar")
	# Caminhada fisica: obelisco -> trilha -> clareira.
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.set("_sleeping", false)
	nino.set("_lie_amount", 0.0)
	nino.position = Vector3(18.0, Terreno.altura(18.0, -12.0),
		-12.0)
	nino.velocity = Vector3.ZERO
	await _frames(4)
	var quadros := 0
	# Contorna o monte de folhas original em (21,-12)
	# e o tronco caido da entrada,
	# como o jogador faria; recursos nao foram movidos.
	for alvo_caminhada in [Vector2(19.5, -13.6),
			Vector2(22.5, -13.4), Vector2(28.0, -10.9),
			Vector2(31.5, -12.0)]:
		while Vector2(nino.position.x, nino.position.z) \
				.distance_to(alvo_caminhada) > 0.45 \
				and quadros < 900:
			var direcao: Vector2 = (alvo_caminhada - Vector2(
				nino.position.x, nino.position.z)).normalized()
			nino.move(direcao, 1.0 / 60.0)
			await physics_frame
			quadros += 1
	print("CAMINHADA entrada quadros=", quadros,
		" pos=", nino.position)
	_ok(nino.position.x >= 31.0,
		"Nino entra no bosque a andar pelo obelisco")
	_ok(nino.position.y > 0.5, "Nino nao caiu no anexo")
	# Coleta: arvore so com Machado, 3 golpes, +2/+1.
	var inv0: Dictionary = recursos.get_inventory()
	var pos_arvore: Vector3 = nos[106]["pos"]
	nino.position = pos_arvore + Vector3(0, 0.2, 1.25)
	nino.velocity = Vector3.ZERO
	await _frames(3)
	_ok(not recursos.collect_nearest(),
		"sem machado nao derruba arvore do bosque")
	ferramentas.set("_owned", {"machado": 100})
	_ok(ferramentas.equip("machado"), "machado equipado")
	for golpe in 3:
		var tentativas := 0
		while not recursos.collect_nearest() and tentativas < 40:
			await create_timer(0.12).timeout
			tentativas += 1
		_ok(int(nos[106]["hits"]) == golpe + 1,
			"golpe %d/3 na arvore" % (golpe + 1))
		await create_timer(0.55).timeout
	var inv1: Dictionary = recursos.get_inventory()
	_ok(int(inv1["madeira"]) - int(inv0["madeira"]) == 2
		and int(inv1["folhas"]) - int(inv0["folhas"]) == 1,
		"arvore do bosque +2 Madeira +1 Folhas")
	_ok(not bool(nos[106]["active"]), "arvore coletada inativa")
	var copa_mmi: MultiMeshInstance3D = nomes["CopasRedondas"]
	_ok(copa_mmi.multimesh.get_instance_transform(0).basis
		.x.length() < 0.01, "instancia da arvore coletada some")
	# Arbusto a mao: 2 toques, +2 Folhas +1 Madeira.
	ferramentas.unequip()
	var pos_arbusto: Vector3 = nos[116]["pos"]
	nino.position = pos_arbusto + Vector3(0, 0.2, 1.1)
	nino.velocity = Vector3.ZERO
	await _frames(3)
	for toque in 2:
		var tentativas2 := 0
		while not recursos.collect_nearest() \
				and tentativas2 < 40:
			await create_timer(0.12).timeout
			tentativas2 += 1
		await create_timer(0.55).timeout
	var inv2: Dictionary = recursos.get_inventory()
	_ok(int(inv2["folhas"]) - int(inv1["folhas"]) == 2
		and int(inv2["madeira"]) - int(inv1["madeira"]) == 1,
		"arbusto do bosque a mao +2 Folhas +1 Madeira")
	# Save novo guarda indices do bosque; save antigo
	# (sem 106+) repoe o bosque inteiro sem perder nada.
	var dados_save: Dictionary = recursos.get_save_data()
	_ok((dados_save["collected"] as Array).has(106)
		and (dados_save["collected"] as Array).has(116),
		"save guarda coletados do bosque")
	recursos.apply_save_data({
		"inventory": {"madeira": 5, "folhas": 0, "pedra": 0,
			"sucata": 0, "minerio": 0},
		"total": 0, "dig": 0, "fire_level": 0,
		"fire_pos": [11.0, 12.0], "has_torch": false,
		"torch_equipped": false, "collected": [0],
		"hits": [[107, 2], [117, 1]], "beds": []})
	await _frames(3)
	_ok(bool(nos[106]["active"]) and bool(nos[116]["active"]),
		"save antigo: bosque nasce inteiro")
	_ok(int(nos[107]["hits"]) == 2
		and int(nos[117]["hits"]) == 1,
		"golpes parciais do bosque restaurados")
	_ok(copa_mmi.multimesh.get_instance_transform(0).basis
		.x.length() > 0.5, "instancia reposta no save antigo")
	recursos.apply_save_data(dados_save)
	await _frames(3)
	_ok(not bool(nos[106]["active"])
		and not bool(nos[116]["active"]),
		"save novo repoe coletados do bosque")
	# Repor para capturas/performance.
	recursos.apply_save_data({
		"inventory": {}, "total": 0, "dig": 0,
		"fire_level": 0, "fire_pos": [11.0, 12.0],
		"has_torch": false, "torch_equipped": false,
		"collected": [], "hits": [], "beds": []})
	await _frames(3)
	# Desempenho no bosque e no obelisco (setor leste).
	var dia_noite: Node = cena.get_node("CicloDiaNoite")
	dia_noite.set_time_of_day(10.0)
	for ponto in [["bosque_clareira", Vector3(32, 1.9, -14)],
			["bosque_norte", Vector3(32, 2.0, -20)],
			["obelisco", Vector3(15, 4.08, -4)]]:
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
	if capturas:
		var hud := cena.get_node_or_null("CanvasLayer") \
			as CanvasLayer
		if hud != null:
			hud.visible = false
		for nuvem in cena.get("_cloud_nodes"):
			(nuvem as Node3D).visible = false
		nino.position = Vector3(32, Terreno.altura(32, -14), -14)
		nino.rotation.y = 0.6
		await _vista(camera, Vector3(32, 3.0, -12), 17.0,
			"bosque-anexo-iso.png")
		await _vista(camera, Vector3(32, 1.9, -14), 12.5,
			"bosque-clareira.png")
		await _vista(camera, Vector3(25, 2.0, -11), 25.0,
			"bosque-contexto-obelisco.png")
		# Topo/mapa do L inteiro.
		camera.size = 34.0
		camera.position = Vector3(8, 42, 7.99)
		camera.look_at(Vector3(8, 1.5, 0), Vector3.UP)
		await _captura("bosque-mapa-l.png")
		camera.size = 12.5
	print("AUDITORIA_BOSQUE checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _vista(camera: Camera3D, alvo: Vector3, tamanho: float,
		nome: String) -> void:
	camera.size = tamanho
	camera.position = alvo + CAM_OFFSET * (tamanho / 12.5)
	camera.look_at(alvo, Vector3.UP)
	await _captura(nome)


func _init() -> void:
	_run.call_deferred()
