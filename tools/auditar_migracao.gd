extends SceneTree
## Auditoria da migração aplicada (2026-12-16): terreno
## 48x48 + anexo leste do bosque em L, chunks de 8 m,
## ruínas no topo, obelisco,
## recursos/arbusto, colocação na altura do terreno,
## save antigo migrado, Poeira simples, LOD e
## desempenho por ponto (triângulos visíveis <= 60 mil).
## Contagem de geometria da VM, NÃO FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_migracao.gd -- --capturas

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Arbusto := preload("res://scripts/arbusto.gd")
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
	var caminho := OS.get_environment("HOME") + "/workspace/godot/" + nome
	_ok(img.save_png(caminho) == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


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
		total += (idx.size() / 3) if idx.size() > 0 else (vtx.size() / 3)
	_cache_tris[chave] = total
	return total


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(12)
	var nino: Node3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	var recursos: Node = cena.get_node("Recursos")
	var placement: Node = cena.get_node("Posicionamento")
	var livro: Node = cena.get_node("LivroTemplo")
	var clima: Node = cena.get_node("Clima")
	var dia_noite: Node = cena.get_node("CicloDiaNoite")
	var guardar: Node = cena.get_node("GuardarJogo")
	_ok(cena.get_node_or_null("GridMap") == null, "GridMap antigo removido")
	_ok(cena.get_node_or_null("Setor") == null, "setor +46 removido")
	var terreno: Node = cena.get_node_or_null("TerrenoMigracao")
	_ok(terreno != null, "terreno de migracao existe")
	var chunks: Array = []
	for filho in terreno.get_children():
		if String(filho.name).begins_with("Chunk_"):
			chunks.append(filho)
	_ok(chunks.size() == 42, "42 chunks de 8m (36+6 anexo) (%d)" % chunks.size())
	var dados: Dictionary = Terreno.dados()
	print("TERRENO tris=", dados["tris"], " faces=", dados["faces"],
		" destinos=", dados["faces_destino"])
	_ok(int(dados["tris"]) > 30000, "terreno completo")
	for d in [0, 1, 2, 3, 5]:
		_ok(int(dados["faces_destino"].get(d, 0)) > 100,
			"destino %s presente" % Terreno.DESTINOS[d])
	_ok(chunks.all(func(c): return c.visibility_range_end > 0.0),
		"chunks com visibility_range")
	_ok(nino.position.distance_to(Terreno.posicao_spawn()) < 0.6,
		"spawn na praia sul %s" % nino.position)
	# Rota: passos suaves e chao fisico (raycast).
	var pior := 0.0
	var espaco = cena.get_world_3d().direct_space_state
	var sem_chao := 0
	for i in Terreno.ROTA.size() - 1:
		var a: Array = Terreno.ROTA[i]
		var b: Array = Terreno.ROTA[i + 1]
		var passos := maxi(1, int(Vector2(a[0], a[1]).distance_to(
			Vector2(b[0], b[1])) / 0.25))
		var anterior := Terreno.altura(a[0], a[1])
		if absf(a[1] - 4.0) < 4.0 and absf(a[0] - Terreno.centro_canal(4.0)) < 2.7:
			anterior = 1.11
		for k in range(1, passos + 1):
			var t := float(k) / float(passos)
			var x := lerpf(a[0], b[0], t)
			var z := lerpf(a[1], b[1], t)
			var h := Terreno.altura(x, z)
			# Sobre a ponte (z~4) o chao e o tabuleiro.
			if absf(z - 4.0) < 4.0 and absf(x - Terreno.centro_canal(4.0)) < 2.7:
				h = 1.11
			pior = maxf(pior, absf(h - anterior))
			anterior = h
			if k % 4 == 0:
				var consulta := PhysicsRayQueryParameters3D.create(
					Vector3(x, h + 3.0, z), Vector3(x, h - 2.0, z))
				if espaco.intersect_ray(consulta).is_empty():
					sem_chao += 1
	print("ROTA pior_passo_0.25m=", pior, " sem_chao=", sem_chao)
	_ok(pior <= 0.35, "rota sem degraus altos")
	_ok(sem_chao == 0, "chao fisico ao longo da rota")
	# Agua continua sob a ponte e no vale.
	var agua_ok := true
	for z in [-16.0, -8.0, 0.0, 4.0, 10.0, 18.0]:
		if Terreno.fundo_canal(z) >= Terreno.nivel_agua(z):
			agua_ok = false
	_ok(agua_ok, "canal com agua de norte a sul")
	# Ruinas/obelsico.
	_ok(livro.position.distance_to(Terreno.DESLOC_RUINAS) < 0.01,
		"livro deslocado para o plato")
	var estado: Dictionary = livro.estado()
	print("LIVRO estado=", estado)
	_ok((estado["feixe_intersecoes"] as Array).is_empty(),
		"feixe sem cruzamentos (4 trocos fixos cobrem 512 combinacoes)")
	_ok(terreno.get_node_or_null("Monolito") != null
		or terreno.find_child("Monolito*", true, false) != null,
		"obelisco construido")
	# Texturas das ruinas: nenhum elemento liso indevido.
	var lisos := 0
	var texturizados := 0
	var pilha: Array = [livro]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MeshInstance3D and no.mesh != null:
			var mat: Material = no.material_override
			if mat == null and no.mesh.get_surface_count() > 0:
				mat = no.mesh.surface_get_material(0)
			if mat is StandardMaterial3D:
				if mat.albedo_texture != null:
					texturizados += 1
				elif mat.emission_energy_multiplier < 0.4:
					lisos += 1
					print("LISO ", livro.get_path_to(no))
			elif mat is ShaderMaterial:
				texturizados += 1
	print("RUINAS texturizados=", texturizados, " lisos=", lisos)
	_ok(lisos <= 14, "ruinas sem elementos lisos indevidos")
	_ok(livro.find_child("ArbustoTemplo1", true, false) != null,
		"arbustos do templo em tufos")
	# Recursos.
	var nos: Array = recursos.get_nodes()
	_ok(nos.size() == 140, "140 nos (106+22 bosque+12 tabuas) (%d)" % nos.size())
	var por_tipo := {}
	var sul_mao := {"madeira": 0, "folhas": 0, "arbusto": 0, "pedrinhas": 0}
	for n in nos:
		por_tipo[n["type"]] = int(por_tipo.get(n["type"], 0)) + 1
		var p: Vector3 = n["pos"]
		if p.z > 10.0 and sul_mao.has(n["type"]):
			sul_mao[n["type"]] += 1
	print("RECURSOS ", por_tipo, " sul_mao=", sul_mao)
	_ok(int(por_tipo.get("arbusto", 0)) == 20, "20 arbustos (8+12 bosque)")
	_ok(sul_mao["madeira"] >= 3 and sul_mao["folhas"] + sul_mao["arbusto"] >= 3
		and sul_mao["pedrinhas"] >= 4, "primeira noite sem soft-lock")
	# LOD arbusto.
	var cheio := 0
	for v in Arbusto.dados(0)["tris"].values():
		cheio += int(v)
	var lod := 0
	for v in Arbusto.dados(0, true)["tris"].values():
		lod += int(v)
	print("ARBUSTO tris cheio=", cheio, " lod=", lod)
	_ok(lod < cheio * 0.75, "LOD do arbusto reduz triangulos")
	# Poeira.
	var poeira: GPUParticles3D = cena.get_node("Poeira")
	var esfera := poeira.draw_pass_1 as SphereMesh
	var tris_poeira := _tris(esfera) * poeira.amount
	print("POEIRA tris=", tris_poeira, " sombra=", poeira.cast_shadow)
	_ok(tris_poeira < 3000, "Poeira simples (<3 mil tris)")
	_ok(poeira.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"Poeira sem sombra")
	# Colocacao: zonas validas, encosta/canal/ruinas invalidos.
	for zona in Terreno.ZONAS_CONSTRUCAO:
		_ok(Terreno.area_construivel(zona[0], Vector2(2.38, 1.95)),
			"zona de construcao valida %s" % zona[0])
	_ok(not Terreno.area_construivel(Vector2(-13, -13), Vector2(1, 1)),
		"ruinas reservadas")
	_ok(not Terreno.area_construivel(
		Vector2(Terreno.centro_canal(10.0), 10.0), Vector2(0.9, 0.9)),
		"canal nao construivel")
	placement._build_solid("fogueira", Vector2i(-9, 12), 0, Vector2(-9, 11.5))
	placement._build_solid("abrigo", Vector2i(11, 12), 0, Vector2(11, 12))
	await _frames(3)
	var fogos: Array = placement.get_fire_positions()
	_ok(fogos.size() == 1 and absf(fogos[0].y + 1.0 - 1.36) < 0.25,
		"fogueira na altura do terreno %s" % fogos)
	# Save antigo v2 -> migracao.
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 2)
	cfg.set_value("nino", "x", 20.0)
	cfg.set_value("nino", "z", -10.0)
	cfg.set_value("nino", "rot", 0.5)
	cfg.set_value("time", "hour", 10.0)
	cfg.set_value("game", "resources", {
		"inventory": {"madeira": 7, "folhas": 3, "pedra": 2,
			"sucata": 1, "minerio": 0},
		"total": 5, "dig": 0, "fire_level": 0,
		"fire_pos": [15.0, 5.0], "has_torch": true,
		"torch_equipped": true, "collected": [0, 1],
		"hits": [[40, 1]], "beds": [[8.0, 1.0, -4.0, 0.0]]})
	cfg.set_value("game", "placement", {"placed": [
		["abrigo", 8, -5, 0], ["fogueira", 12, 0, 90]]})
	cfg.set_value("abilities", "light_unlocked", true)
	cfg.set_value("abilities", "light_puzzle_solved", true)
	cfg.set_value("abilities", "light_mirrors", [1, 2, 3])
	cfg.set_value("abilities", "light_gate_open", true)
	cfg.set_value("abilities", "light_block_x", 47.5)
	cfg.set_value("abilities", "light_block_z", 2.5)
	cfg.save("user://ilha_save.cfg")
	_ok(guardar.load_game(), "save v2 carrega e migra")
	await _frames(5)
	_ok(nino.position.distance_to(Terreno.posicao_spawn()) < 0.6,
		"Nino migrado para o spawn")
	var inv: Dictionary = recursos.get_save_data()["inventory"]
	_ok(int(inv["madeira"]) == 7, "inventario preservado")
	_ok(placement.get_placed_positions("abrigo").size() == 1,
		"cabana migrada")
	_ok(recursos.get_bed_positions().size() == 1, "cama migrada")
	print("SAVE cama=", recursos.get_bed_positions(),
		" abrigo=", placement.get_placed_positions("abrigo"))
	_ok(guardar.save_game(true), "save novo grava")
	var cfg2 := ConfigFile.new()
	cfg2.load("user://ilha_save.cfg")
	_ok(int(cfg2.get_value("meta", "version", 0)) == 3, "save v3")
	# Desempenho por ponto (frustum + visibility_range).
	var pontos := {
		"praia_spawn": Terreno.posicao_spawn(),
		"vale_ponte": Vector3(5, 1.2, 4),
		"subida": Vector3(-8, 3.6, 0.5),
		"ruinas": Vector3(-13, 7.14, -8),
		"obelisco": Vector3(15, 4.08, -4),
		"zona_construcao": Vector3(-9, 1.36, 11.5),
		"bosque": Vector3(32, 1.9, -14),
	}
	for nome_ponto in pontos:
		var alvo: Vector3 = pontos[nome_ponto]
		nino.position = alvo
		camera.position = alvo + CAM_OFFSET
		camera.look_at(alvo, Vector3.UP)
		await _frames(3)
		var soma := _medir(cena, camera)
		print("PERF ", nome_ponto, " tris=", soma[0],
			" draws_aprox=", soma[1], " por_cat=", soma[2])
		_ok(soma[0] <= 60000, "orcamento 60k em " + nome_ponto)
	# Capturas.
	if capturas:
		dia_noite.set_time_of_day(10.0)
		await _vista(cena, nino, camera, Vector3(0, 2, 4), 34.0,
			"ilha-de-aurora-migracao-aplicada-panorama.png")
		await _vista(cena, nino, camera, Vector3(-13, 7.14, -8), 12.5,
			"ilha-de-aurora-migracao-aplicada-ruinas.png")
		await _vista(cena, nino, camera, Vector3(15, 4.08, -4), 12.5,
			"ilha-de-aurora-migracao-aplicada-obelisco.png")
		await _vista(cena, nino, camera, Vector3(5, 1.2, 4), 12.5,
			"ilha-de-aurora-migracao-aplicada-vale.png")
		await _vista(cena, nino, camera, Terreno.posicao_spawn(), 12.5,
			"ilha-de-aurora-migracao-aplicada-praia.png")
		dia_noite.set_time_of_day(22.0)
		await _vista(cena, nino, camera, Vector3(-9, 1.36, 11.5), 12.5,
			"ilha-de-aurora-migracao-aplicada-noite.png")
		dia_noite.set_time_of_day(10.0)
		clima.debug_force_weather("tempestade", 120.0)
		await _frames(30)
		await _vista(cena, nino, camera, Vector3(5, 1.2, 4), 12.5,
			"ilha-de-aurora-migracao-aplicada-chuva.png")
	print("AUDITORIA_MIGRACAO checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _vista(cena: Node, nino: Node3D, camera: Camera3D,
		alvo: Vector3, tamanho: float, nome: String) -> void:
	nino.position = alvo
	camera.size = tamanho
	camera.position = alvo + CAM_OFFSET * (tamanho / 12.5)
	camera.look_at(alvo, Vector3.UP)
	await _captura(nome)
	camera.size = 12.5


func _medir(cena: Node, camera: Camera3D) -> Array:
	var planos := camera.get_frustum()
	var tris := 0
	var draws := 0
	var por_cat := {}
	var pilha: Array = [cena]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is CanvasLayer or no is Control:
			continue
		for filho in no.get_children():
			pilha.append(filho)
		var caminho := str(cena.get_path_to(no))
		var aabb := AABB()
		var t := 0
		var d := 0
		var cat := caminho.split("/")[0]
		if no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if not mmi.is_visible_in_tree() or mmi.multimesh == null:
				continue
			var qtd := mmi.multimesh.visible_instance_count
			if qtd < 0:
				qtd = mmi.multimesh.instance_count
			aabb = mmi.global_transform * mmi.get_aabb()
			t = _tris(mmi.multimesh.mesh) * qtd
			d = mmi.multimesh.mesh.get_surface_count()
		elif no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			if mi.visibility_range_end > 0.0 and camera.position.distance_to(
					mi.global_position + mi.get_aabb().get_center()) \
					> mi.visibility_range_end + mi.visibility_range_end_margin:
				continue
			if mi.visibility_range_begin > 0.0 and camera.position.distance_to(
					mi.global_position + mi.get_aabb().get_center()) \
					< mi.visibility_range_begin - mi.visibility_range_begin_margin:
				continue
			aabb = mi.global_transform * mi.get_aabb()
			t = _tris(mi.mesh)
			d = mi.mesh.get_surface_count()
			if String(mi.name).begins_with("Chunk_"):
				cat = "terreno_chunks"
			elif "LivroTemplo" in caminho:
				cat = "ruinas_templo"
			elif "Recursos" in caminho:
				cat = "recursos"
			elif "TerrenoMigracao" in caminho:
				cat = "terreno_outros"
		elif no is GPUParticles3D:
			var part := no as GPUParticles3D
			if not part.is_visible_in_tree() or part.draw_pass_1 == null:
				continue
			aabb = part.global_transform * part.visibility_aabb
			t = _tris(part.draw_pass_1) * part.amount
			d = 1
			cat = "particulas"
		else:
			continue
		var dentro := true
		for plano in planos:
			var p: Plane = plano
			# Planos do get_frustum: normal para fora;
			# dentro quando normal.dot(ponto) <= d.
			var canto := Vector3(
				aabb.position.x if p.normal.x > 0.0 else aabb.end.x,
				aabb.position.y if p.normal.y > 0.0 else aabb.end.y,
				aabb.position.z if p.normal.z > 0.0 else aabb.end.z)
			if p.normal.dot(canto) > p.d:
				dentro = false
				break
		if not dentro:
			continue
		tris += t
		draws += d
		por_cat[cat] = int(por_cat.get(cat, 0)) + t
	return [tris, draws, por_cat]
