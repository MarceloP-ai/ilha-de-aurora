extends SceneTree
## Auditoria de producao das rochas ANGULARES
## (2026-12-16, previa aprovada apos rejeicao do aspecto
## redondo): A1/A2/A3 poliedros (pedra/praia), B mineral
## angular, B rocha de minerio com geoda embutida
## (folha 399618_22_msif.png), C afloramento angular
## decorativo do bosque, satelites decorativos e
## distribuicao natural fora da grelha (sem fileiras).
## Geometria/winding/normais, destinos de textura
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


func _meia_rocha(variante: String, escala: Variant) -> float:
	# Raio conservador da AABB com escala nao uniforme
	# (rotacao em Y troca x/z) + margem da inclinacao.
	var aabb := Rocha.malha(variante, false).get_aabb()
	var esc := escala as Vector3 if escala is Vector3 \
		else Vector3.ONE * float(escala)
	return maxf(aabb.size.x * esc.x,
		aabb.size.z * esc.z) * 0.5 + 0.10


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


func _auditar_malha(nome: String, malha: ArrayMesh,
		radial_ok := true) -> void:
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
		elif absf(cruz.normalized().dot(
				normals[indices[t]])) < 0.5:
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
	# Normais para FORA (radial positivo maioritario):
	# com cull_back, casca oca leria invertida.
	# Aglomerado de lascas: centro global nao serve (a
	# previa mediu a lasca no proprio eixo, 1,0); o
	# winding/normais coerentes acima guarda a casca.
	if radial_ok:
		_ok(radiais_pos >= int((radiais_pos + radiais_neg) * 0.72),
			nome + " normais para fora (sem casca oca)")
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
		var var_g := String(g.get_meta("variante"))
		var casa := var_g == variante or (variante == "a"
			and var_g in ["a1", "a2", "a3"])
		if casa and int(g.get_meta("estagio")) == estagio \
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
	for variante in ["a1", "a2", "a3", "b", "c"]:
		for longe in [false, true]:
			_auditar_malha(variante + (" longe" if longe else " perto"),
				Rocha.malha(variante, longe))
		_ok(Rocha.tris(Rocha.malha(variante, true))
			< Rocha.tris(Rocha.malha(variante, false)),
			"LOD " + variante + " mais leve")
		var caixa_v := Rocha.malha(variante, false).get_aabb()
		var topo_v := caixa_v.position.y + caixa_v.size.y
		print("VARIANTE ", variante, " topo=", topo_v,
			" tris=", Rocha.tris(Rocha.malha(variante, false)),
			" aabb=", caixa_v)
		_ok(topo_v > 1.95 and topo_v < 2.32
			and caixa_v.position.y < -0.10,
			variante + " topo a altura do rosto, base enterrada")
		_ok(Rocha.tris(Rocha.malha(variante, false)) < 220,
			variante + " leve (<220 tris, faces grandes)")
	_auditar_malha("fragmento", Rocha.malha("fragmento", false))
	_auditar_malha("cristal", Rocha.malha("cristal", false))
	for parte_b in ["b_encaixe", "b_geoda"]:
		for longe_b in [false, true]:
			_auditar_malha(parte_b + (" longe" if longe_b
				else " perto"), Rocha.malha(parte_b, longe_b),
				parte_b != "b_geoda")
		_ok(Rocha.tris(Rocha.malha(parte_b, true))
			< Rocha.tris(Rocha.malha(parte_b, false)),
			"LOD " + parte_b + " mais leve")
	var tris_b := Rocha.tris(Rocha.malha("b", false)) \
		+ Rocha.tris(Rocha.malha("b_encaixe", false)) \
		+ Rocha.tris(Rocha.malha("b_geoda", false))
	var tris_b_longe := Rocha.tris(Rocha.malha("b", true)) \
		+ Rocha.tris(Rocha.malha("b_encaixe", true)) \
		+ Rocha.tris(Rocha.malha("b_geoda", true))
	print("MINERIO_GEODA tris perto=", tris_b,
		" longe=", tris_b_longe)
	_ok(tris_b < 700 and tris_b_longe < tris_b,
		"minerio geoda leve e LOD mais leve")
	var caixa_geoda := Rocha.malha("b_geoda", false).get_aabb()
	_ok(caixa_geoda.position.z < -0.03
		and caixa_geoda.end.z < 0.62,
		"geoda bases enterradas, protrusao contida")
	_ok(Rocha.FATOR_GEODA == [1.0, 0.88, 0.74, 0.58, 0.40],
		"geoda encolhe/afunda 1,00..0,40")
	_ok(Rocha.destinos().size() == 5,
		"5 destinos de textura registados")
	for variante2 in ["a1", "a2", "a3", "c", "fragmento",
			"pedrinha"]:
		var mat := Rocha.material(variante2, 0)
		_ok(mat.shader.resource_path
			== "res://shaders/rocha_triplanar.gdshader"
			and mat.get_shader_parameter("atlas") != null,
			"material triplanar " + variante2)
	for variante_b in ["b", "b_encaixe", "b_geoda",
			"fragmento_minerio"]:
		var mat_b := Rocha.material(variante_b, 0)
		_ok(mat_b.shader.resource_path
			== "res://shaders/rocha_minerio_geoda.gdshader"
			and mat_b.get_shader_parameter("atlas") != null,
			"material geoda da folha " + variante_b)
	_ok(float(Rocha.material("a1", 1)
		.get_shader_parameter("dano")) > 0.4
		and float(Rocha.material("a2", 2)
		.get_shader_parameter("dano")) > 0.9,
		"A rachadura progressiva nos materiais")
	_ok(float(Rocha.material("b", 4)
		.get_shader_parameter("dano")) > 0.9
		and float(Rocha.material("b_geoda", 0)
		.get_shader_parameter("modo")) == 1.0
		and float(Rocha.material("b_encaixe", 0)
		.get_shader_parameter("modo")) == 2.0,
		"B dano progressivo, geoda/encaixe nos modos certos")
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
	_ok(grupos.size() == 200,
		"200 grupos variante+estagio+LOD+quadrante (%d)"
		% grupos.size())
	var soma_a0 := 0
	var soma_b0 := 0
	var lod_ok := true
	var malhas_cache := true
	for chave in grupos:
		var g: MultiMeshInstance3D = grupos[chave]
		var var_grupo := String(g.get_meta("variante"))
		var malha_esperada: Mesh = \
			Rocha.malha("fragmento", false) \
			if var_grupo == "satelite" \
			else Rocha.malha(var_grupo,
				bool(g.get_meta("longe")))
		malhas_cache = malhas_cache \
			and g.multimesh.mesh == malha_esperada
		if bool(g.get_meta("longe")):
			lod_ok = lod_ok \
				and g.visibility_range_begin == 27.0 \
				and g.visibility_range_end == 46.0
		else:
			lod_ok = lod_ok and g.visibility_range_end == 30.0
			if int(g.get_meta("estagio")) == 0:
				if String(g.get_meta("variante")) in \
						["a1", "a2", "a3"]:
					soma_a0 += g.multimesh.visible_instance_count
				elif String(g.get_meta("variante")) == "b":
					soma_b0 += g.multimesh.visible_instance_count
	_ok(soma_a0 == 22 and soma_b0 == 4
		and _soma_grupo(gestor, "b_encaixe", 0) == 4
		and _soma_grupo(gestor, "b_geoda", 0) == 4,
		"instancias intactas A=22 B=4 corpo+encaixe+geoda")
	_ok(lod_ok, "LOD perto/longe nas rochas coletaveis")
	_ok(malhas_cache, "grupos usam malhas angulares do cache")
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
	_ok(nomes.has("RochasSatelites")
		and (nomes["RochasSatelites"] as MultiMeshInstance3D)
			.multimesh.instance_count >= 4,
		"satelites decorativos no bosque (%d)" %
		(nomes["RochasSatelites"] as MultiMeshInstance3D)
			.multimesh.instance_count)
	# Colisores dos nos coletaveis intactos.
	var i_pedra := _indice_tipo(nos, "pedra")
	var i_praia := _indice_tipo(nos, "rocha_praia")
	var i_minerio := _indice_tipo(nos, "rocha")
	var i_pedrinhas := _indice_tipo(nos, "pedrinhas")
	for par in [[i_pedra, 2.10], [i_praia, 2.30],
			[i_minerio, 2.05]]:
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
					r["escala"])):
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

	# Distribuicao natural: fora da grelha, sem fileiras,
	# validada contra rota/canal/zonas/barco/declive e
	# outros recursos; aparencia variada por instancia.
	var pos_rochas: Array = []
	for n in nos:
		if String(n["type"]) in ["pedra", "rocha_praia", "rocha"]:
			pos_rochas.append(n["pos"])
	var fora_grelha := 0
	var dist_min_rochas := 99.0
	var dist_min_outros := 99.0
	var violacoes := 0
	for i in nos.size():
		if String(nos[i]["type"]) not in \
				["pedra", "rocha_praia", "rocha"]:
			continue
		var p: Vector3 = nos[i]["pos"]
		if absf(p.x - roundf(p.x)) > 0.05 \
				or absf(p.z - roundf(p.z)) > 0.05:
			fora_grelha += 1
		if Terreno.declive(p.x, p.z) > 0.68:
			violacoes += 1
		if absf(p.x - Terreno.centro_canal(p.z)) < 3.4:
			violacoes += 1
		if p.x > 8.0 and p.x < 21.0 and p.z > 15.0:
			violacoes += 1
		for zona in Terreno.ZONAS_CONSTRUCAO:
			if Vector2(p.x, p.z).distance_to(zona[0]) \
					< float(zona[1]) + 0.4:
				violacoes += 1
		for seg in range(Terreno.ROTA.size() - 1):
			var ra := Vector2(Terreno.ROTA[seg][0],
				Terreno.ROTA[seg][1])
			var rb := Vector2(Terreno.ROTA[seg + 1][0],
				Terreno.ROTA[seg + 1][1])
			var ab := rb - ra
			var t := clampf((Vector2(p.x, p.z) - ra)
				.dot(ab) / ab.length_squared(), 0.0, 1.0)
			if Vector2(p.x, p.z).distance_to(ra + ab * t) < 2.0:
				violacoes += 1
				break
		for j in nos.size():
			if j == i:
				continue
			var outro: Vector3 = nos[j]["pos"]
			var d := Vector2(p.x, p.z).distance_to(
				Vector2(outro.x, outro.z))
			if String(nos[j]["type"]) in \
					["pedra", "rocha_praia", "rocha"]:
				dist_min_rochas = minf(dist_min_rochas, d)
			else:
				dist_min_outros = minf(dist_min_outros, d)
	print("DISTRIBUICAO fora_grelha=", fora_grelha, "/26",
		" dist_min_rochas=", dist_min_rochas,
		" dist_min_outros=", dist_min_outros,
		" violacoes=", violacoes)
	_ok(fora_grelha >= 24,
		"rochas fora da grelha inteira (%d/26)" % fora_grelha)
	_ok(dist_min_rochas >= 2.0,
		"distancia minima entre rochas >=2,0 m")
	_ok(dist_min_outros >= 1.4,
		"rochas longe dos outros recursos >=1,4 m")
	_ok(violacoes == 0,
		"sem violacoes rota/canal/zonas/barco/declive")
	# Sem pedra dentro do arbusto (queixa do Marcelo na
	# imagem B0) nem encostada a palmeira/coqueiro/folhas:
	# folga centro-a-centro por tipo de vegetacao.
	var folga_veg := {"arbusto": 99.0, "palmeira": 99.0,
		"coqueiro": 99.0, "folhas": 99.0, "madeira": 99.0}
	for i in nos.size():
		if String(nos[i]["type"]) not in \
				["pedra", "rocha_praia", "rocha"]:
			continue
		var p_veg: Vector3 = nos[i]["pos"]
		for j in nos.size():
			var tipo_veg := String(nos[j]["type"])
			if not folga_veg.has(tipo_veg):
				continue
			var outro_veg: Vector3 = nos[j]["pos"]
			folga_veg[tipo_veg] = minf(
				float(folga_veg[tipo_veg]),
				Vector2(p_veg.x, p_veg.z).distance_to(
					Vector2(outro_veg.x, outro_veg.z)))
	print("FOLGA_VEGETACAO ", folga_veg)
	_ok(float(folga_veg["arbusto"]) >= 2.40,
		"nenhuma rocha dentro de arbusto (folga >=2,40 m)")
	_ok(float(folga_veg["palmeira"]) >= 2.20
		and float(folga_veg["coqueiro"]) >= 2.20,
		"rochas longe de palmeiras/coqueiros >=2,20 m")
	_ok(float(folga_veg["folhas"]) >= 2.00
		and float(folga_veg["madeira"]) >= 1.90,
		"rochas longe de folhas/madeira")
	# Sem fileiras: nenhum trio quase colinear a menos
	# de 10 m, nenhuma banda x/z partilhada por 3+ rochas
	# e espacamento do vizinho mais proximo bem variado
	# (aglomerados e isoladas, nao rede regular).
	var trios_colineares := 0
	var vizinhos: Array = []
	for a in pos_rochas.size():
		var pa: Vector3 = pos_rochas[a]
		var vizinho_a := 99.0
		for b in pos_rochas.size():
			if b != a:
				vizinho_a = minf(vizinho_a,
					Vector2(pa.x, pa.z).distance_to(
						Vector2(pos_rochas[b].x,
							pos_rochas[b].z)))
		vizinhos.append(vizinho_a)
		for b in range(a + 1, pos_rochas.size()):
			for c in range(b + 1, pos_rochas.size()):
				var pb: Vector3 = pos_rochas[b]
				var pc: Vector3 = pos_rochas[c]
				var maior := maxf(
					Vector2(pa.x, pa.z).distance_to(
						Vector2(pb.x, pb.z)),
					maxf(Vector2(pa.x, pa.z).distance_to(
						Vector2(pc.x, pc.z)),
						Vector2(pb.x, pb.z).distance_to(
							Vector2(pc.x, pc.z))))
				if maior > 10.0:
					continue
				var altura_trio := absf(
					(pb.x - pa.x) * (pc.z - pa.z)
					- (pb.z - pa.z) * (pc.x - pa.x)) / maior
				if altura_trio < 0.45:
					trios_colineares += 1
	vizinhos.sort()
	var bandas := 0
	for a in pos_rochas.size():
		var banda_x := 0
		var banda_z := 0
		for b in pos_rochas.size():
			if b == a:
				continue
			if absf(pos_rochas[a].x - pos_rochas[b].x) < 0.35:
				banda_x += 1
			if absf(pos_rochas[a].z - pos_rochas[b].z) < 0.35:
				banda_z += 1
		if banda_x >= 2 or banda_z >= 2:
			bandas += 1
	print("FILEIRAS trios_colineares=", trios_colineares,
		" bandas=", bandas, " vizinho_min=", vizinhos[0],
		" vizinho_med=", vizinhos[vizinhos.size() / 2],
		" vizinho_max=", vizinhos[vizinhos.size() - 1])
	_ok(trios_colineares == 0,
		"nenhum trio de rochas em fila (colinear <10 m)")
	_ok(bandas == 0,
		"nenhuma banda x/z com 3+ rochas")
	_ok(float(vizinhos[0]) >= 2.40
		and float(vizinhos[vizinhos.size() - 1]) >= 5.0,
		"espacamento variado: aglomerados e isoladas")
	# Bosque C: folga de arvores/arbustos/flores/troncos.
	var folga_bosque_min := 99.0
	for item in Bosque.ROCHAS:
		var rp := Bosque.CENTRO + Vector2(item[0], item[1])
		for lista in [Bosque.ARVORES_REDONDAS,
				Bosque.PINHEIROS, Bosque.ARBUSTOS]:
			for veg in lista:
				folga_bosque_min = minf(folga_bosque_min,
					rp.distance_to(Bosque.CENTRO
						+ Vector2(veg[0], veg[1])))
	print("FOLGA_BOSQUE_C ", folga_bosque_min)
	_ok(folga_bosque_min >= 2.25,
		"rochas C longe de arvores/arbustos do bosque")
	var variantes_contagem := {}
	var escalas_distintas := {}
	var rumos_distintos := {}
	var alturas_ok := true
	for r in gestor.get("_rochas"):
		variantes_contagem[String(r["variante"])] = int(
			variantes_contagem.get(String(r["variante"]), 0)) + 1
		var esc: Vector3 = r["escala"]
		escalas_distintas["%.3f|%.3f|%.3f" % [esc.x, esc.y,
			esc.z]] = true
		rumos_distintos["%.3f" % float(r["rumo"])] = true
		var caixa_i := Rocha.malha(String(r["variante"]),
			false).get_aabb()
		var topo_i := (caixa_i.position.y + caixa_i.size.y) \
			* esc.y - float(r["enterrado"])
		if topo_i < 1.70 or topo_i > 2.50:
			alturas_ok = false
	print("APARENCIA variantes=", variantes_contagem,
		" escalas=", escalas_distintas.size(),
		" rumos=", rumos_distintos.size())
	_ok(int(variantes_contagem.get("a1", 0)) >= 4
		and int(variantes_contagem.get("a2", 0)) >= 4
		and int(variantes_contagem.get("a3", 0)) >= 4
		and int(variantes_contagem.get("b", 0)) == 4,
		"variantes A1/A2/A3/B todas em uso")
	_ok(escalas_distintas.size() >= 20
		and rumos_distintos.size() >= 20,
		"escala/rumo proprios por instancia")
	_ok(alturas_ok, "topos visiveis 1,70-2,50 m (Nino 2,59)")
	_ok(gestor.total_satelites() >= 26,
		"satelites decorativos junto as coletaveis (%d)"
		% gestor.total_satelites())
	_ok(_soma_grupo(gestor, "satelite", 0)
		== gestor.total_satelites(),
		"satelites visiveis no MultiMesh")
	_ok(not nos[i_minerio].has("cristais"),
		"sem cristais fixos antigos (geoda no gestor)")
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
		# Mapa da distribuicao (topo iso largo): rochas
		# espalhadas sem fileiras nem bandas.
		nino.position = Vector3(6.0,
			Terreno.altura(6.0, -2.0), -2.0)
		await _captura(camera, Vector3(6.0, 1.0, -2.0),
			34.0, "rochas-mapa.png")
		# Especimes de estagio ESPALHADOS numa zona plana
		# aberta (a fila diagonal anterior atravessava
		# arbustos existentes: B0/C0 dentro da copa, queixa
		# do Marcelo; na clareira do bosque as arvores
		# tapavam os especimes). Posicoes irregulares
		# validadas contra todos os recursos e entre si;
		# temporarios, apagados a seguir.
		var linha := Node3D.new()
		linha.name = "EspecimesEstagiosAuditoria"
		cena.add_child(linha)
		var specs := [["a1", 0], ["a2", 1], ["a3", 2],
			["b", 0], ["b", 2], ["b", 4], ["c", 0]]
		var deslocamentos := [Vector2(-1.0, 0.0),
			Vector2(3.4, -1.1), Vector2(1.8, 3.1),
			Vector2(0.4, -3.5), Vector2(-1.6, 3.2),
			Vector2(-2.4, -2.6), Vector2(-3.4, 1.1)]
		var centro_clareira := Vector2(11.0, 12.0)
		var especimes_fora := 0
		var especimes_sobrepostos := 0
		var pos_especimes: Array = []
		for i in specs.size():
			var mi := MeshInstance3D.new()
			mi.mesh = Rocha.malha(String(specs[i][0]), false)
			mi.material_override = Rocha.material(
				String(specs[i][0]), int(specs[i][1]))
			var esc := 0.82 if String(specs[i][0]) != "c" else 0.62
			mi.scale = Vector3(esc, esc, esc * 0.94)
			mi.rotation = Vector3(0.03,
				0.65 if String(specs[i][0]) == "b"
				else float(i) * 0.83, -0.04)
			var ponto_e: Vector2 = centro_clareira + deslocamentos[i]
			mi.position = Vector3(ponto_e.x,
				Terreno.altura(ponto_e.x, ponto_e.y), ponto_e.y)
			pos_especimes.append(ponto_e)
			if not _caixa_dentro_l(mi.position,
					_meia_rocha(String(specs[i][0]), esc)):
				especimes_fora += 1
			# Folga de todos os recursos: especime nunca
			# dentro de arbusto nem encostado a outro no.
			for n_e in nos:
				var pos_e: Vector3 = n_e["pos"]
				var minimo_e := 2.15 if String(n_e["type"]) in \
					["arbusto", "palmeira", "coqueiro",
						"folhas", "madeira"] else 1.75
				if ponto_e.distance_to(
						Vector2(pos_e.x, pos_e.z)) < minimo_e:
					especimes_sobrepostos += 1
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			linha.add_child(mi)
			if String(specs[i][0]) == "b":
				var base_e := Transform3D(
					Basis.from_euler(mi.rotation).scaled(
						mi.scale), mi.position)
				for parte_e in ["b_encaixe", "b_geoda"]:
					var mi_p := MeshInstance3D.new()
					mi_p.mesh = Rocha.malha(parte_e, false)
					mi_p.material_override = Rocha.material(
						parte_e, int(specs[i][1]))
					mi_p.transform = \
						Rocha.transform_parte_minerio(
							base_e, parte_e, int(specs[i][1]))
					mi_p.cast_shadow = \
						GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					linha.add_child(mi_p)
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
			rotulo.position = mi.position + Vector3(0, 2.6, 0)
			linha.add_child(rotulo)
		var especimes_juntos := 0
		for a in pos_especimes.size():
			for b in range(a + 1, pos_especimes.size()):
				if pos_especimes[a].distance_to(
						pos_especimes[b]) < 2.05:
					especimes_juntos += 1
		_ok(especimes_fora == 0,
			"especimes de estagio dentro do mapa")
		_ok(especimes_sobrepostos == 0,
			"especimes fora de arbustos/arvores/flores (B0 livre)")
		_ok(especimes_juntos == 0,
			"especimes espalhados, sem fila nem sobreposicao")
		nino.position = Vector3(11.0,
			Terreno.altura(11.0, 12.0), 12.0)
		await _captura(camera, Vector3(11.0,
			Terreno.altura(11.0, 12.0) + 0.8, 12.0),
			12.5, "rochas-estagios.png")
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
	_ok(_soma_grupo(gestor, "satelite", 0)
		< gestor.total_satelites(),
		"satelites da pedra coletada somem com a dona")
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
	var pos_min2: Vector3 = nos[i_minerio]["pos"]
	_ok(await _posicionar_perto(nino, recursos, nos, i_minerio, 1.4),
		"aproximacao livre do minerio")
	_ok(await _golpear(recursos, 2), "2 golpes no minerio")
	_ok(int(gestor.estado(
		int(nos[i_minerio]["rocha_indice"]))["estagio"]) == 2,
		"minerio estagio 2 apos 2 golpes")
	_ok(_soma_grupo(gestor, "b_geoda", 2) == 1
		and _soma_grupo(gestor, "b_geoda", 0) == 3
		and _soma_grupo(gestor, "b_encaixe", 2) == 1,
		"geoda/encaixe acompanham estagio 2 no gestor")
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
		and _soma_grupo(gestor, "b", 0) == 4
		and _soma_grupo(gestor, "b_geoda", 0) == 4,
		"reset repoe todas as instancias e geodas")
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
