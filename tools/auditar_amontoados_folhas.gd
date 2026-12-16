extends SceneTree
## Auditoria de producao dos amontoados de folhas caidas
## (2026-12-16, ciclo novo: organico repetido, Blender por
## script gera GLB, MultiMesh no jogo; folha do Marcelo
## 399643_24_gmy6.png). Substitui as 2 caixas verdes dos
## 10 nos "folhas" reposicionados em terreno plano
## (tabela de prontidao S5), coleta a mao em 2 toques
## +1 Folhas em cada (decisao do Marcelo 2026-12-16),
## mesmos indices/save. Geometria/destinos/
## contato com o terreno, distribuicao e folga da
## vegetacao/rota/canal/zonas, coleta com estagio meio,
## save coletado/reset e orcamento por setor.
## VM/headless, nao e FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_amontoados_folhas.gd \
##   -- --capturas

const Terreno := preload("res://scripts/terreno_migracao.gd")
const PASTA := "/home/hatch/workspace/godot/amontoado-folhas-contexto-capturas/"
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
		total += idx.size() / 3
	_cache_tris[chave] = total
	return total


func _medir(cena: Node, camera: Camera3D) -> Array:
	# Frustum + visibility_range (perto/longe nao contam os
	# dois fora da faixa de sobreposicao), MultiMesh conta
	# visible_instance_count.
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
			var dist := camera.position.distance_to(
				aabb.get_center())
			var raio := aabb.size.length() * 0.5
			if mmi.visibility_range_end > 0.0 and dist \
					> mmi.visibility_range_end \
					+ mmi.visibility_range_end_margin + raio:
				continue
			if mmi.visibility_range_begin > 0.0 and dist \
					< mmi.visibility_range_begin \
					- mmi.visibility_range_begin_margin - raio:
				continue
			t = _tris(mmi.multimesh.mesh) \
				* mmi.multimesh.visible_instance_count
			d = 1
		elif no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var centro := mi.global_position \
				+ mi.get_aabb().get_center()
			var dist2 := camera.position.distance_to(centro)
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


func _indice_tipo(nos: Array, tipo: String,
		ocorrencia := 0) -> int:
	var vistos := 0
	for i in nos.size():
		if String(nos[i]["type"]) == tipo:
			if vistos == ocorrencia:
				return i
			vistos += 1
	return -1


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(16)
	var nino: Node3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	var recursos: Node = cena.get_node("Recursos")
	var gestor: Node = recursos.get_amontoados_gestor()
	_ok(gestor != null, "gestor MultiMesh dos amontoados montado")
	var nos: Array = recursos.get_nodes()
	var indices_folhas: Array = []
	for i in nos.size():
		if String(nos[i]["type"]) == "folhas":
			indices_folhas.append(i)
	print("NOS folhas=", indices_folhas)
	_ok(indices_folhas.size() == 10,
		"10 nos folhas (indices intactos)")
	_ok(gestor.total() == 10,
		"10 amontoados no gestor (%d)" % gestor.total())

	# --- geometria, destinos, orcamento por variante ---
	var destinos := {}
	var degenerados := 0
	var normais_ruins := 0
	for chave in gestor.malhas():
		var dados: Dictionary = gestor.malhas()[chave]
		destinos[String(dados["destino"])] = true
		var arr := (dados["malha"] as ArrayMesh) \
			.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var cruz := (verts[idx[t + 1]] - verts[idx[t]]) \
				.cross(verts[idx[t + 2]] - verts[idx[t]])
			if cruz.length() < 0.0000001:
				degenerados += 1
		for nrm in normals:
			if absf(nrm.length() - 1.0) > 0.01:
				normais_ruins += 1
	_ok(degenerados == 0, "sem triangulos degenerados")
	_ok(normais_ruins == 0, "normais unitarias")
	_ok(destinos.size() == 4 and destinos.has("FolhasVerdes")
		and destinos.has("FolhasSecas") and destinos.has("Galho")
		and destinos.has("Frutinha"),
		"4 destinos de textura registados %s" % str(destinos.keys()))
	for variante in [1, 2, 3]:
		var inteiro: int = gestor.tris_variante(variante, 0, false)
		var inteiro_lod: int = gestor.tris_variante(
			variante, 0, true)
		var meio: int = gestor.tris_variante(variante, 1, false)
		var meio_lod: int = gestor.tris_variante(variante, 1, true)
		print("VARIANTE v", variante, " inteiro=", inteiro,
			" lod=", inteiro_lod, " meio=", meio,
			" meio_lod=", meio_lod)
		_ok(inteiro <= 300 and meio < inteiro
			and inteiro_lod < inteiro and meio_lod < meio,
			"v%d dentro do orcamento de prop (300) com LOD" % variante)

	# --- grupos, instancias, LOD, materiais ---
	var grupos: Dictionary = gestor.grupos()
	_ok(grupos.size() == 240,
		"240 grupos variante+estagio+LOD+parte+quadrante (%d)"
		% grupos.size())
	var soma_perto := 0
	var soma_longe := 0
	var lod_ok := true
	var materiais_ok := true
	for chave in grupos:
		var g: MultiMeshInstance3D = grupos[chave]
		if bool(g.get_meta("longe")):
			lod_ok = lod_ok and g.visibility_range_begin == 27.0 \
				and g.visibility_range_end == 46.0
			if int(g.get_meta("estagio")) == 0:
				soma_longe += g.multimesh.visible_instance_count
		else:
			lod_ok = lod_ok and g.visibility_range_end == 30.0
			if int(g.get_meta("estagio")) == 0:
				soma_perto += g.multimesh.visible_instance_count
		var mat := g.material_override as ShaderMaterial
		materiais_ok = materiais_ok and mat != null \
			and mat.shader.resource_path \
				== "res://shaders/amontoado_folhas.gdshader" \
			and mat.get_shader_parameter("atlas") != null
	_ok(soma_perto == 50 and soma_longe == 50,
		"instancias inteiro perto/longe = 10 montes x 5 superficies")
	_ok(lod_ok, "LOD perto/longe nos amontoados")
	_ok(materiais_ok, "atlas partilhado em todos os grupos")

	# --- assentamento, distribuicao e folga ---
	var raios := {"arbusto": 1.10, "palmeira": 0.45,
		"coqueiro": 0.45, "madeira": 0.55, "pedra": 1.10,
		"rocha": 1.10, "rocha_praia": 1.15, "areia": 0.50,
		"sucata": 0.45, "pedrinhas": 0.40, "folhas": 0.92}
	var pior_contato := 0.0
	var pior_folga := 99.0
	var pior_veg := 99.0
	var violacoes := 0
	var variantes_vistas := {}
	for i in indices_folhas:
		var n: Dictionary = nos[i]
		var p: Vector3 = n["pos"]
		var estado: Dictionary = gestor.estado(
			int(n["amontoado_indice"]))
		variantes_vistas[int(estado["variante"])] = true
		# Contato: pontos do perimetro da base transformados
		# contra a altura do terreno (sem flutuar na encosta).
		var transform: Transform3D = gestor._transform(estado)
		for k in 12:
			var ang := TAU * float(k) / 12.0
			var local := Vector3(cos(ang) * 0.80, 0.0,
				sin(ang) * 0.66)
			var mundo: Vector3 = transform * local
			var diff := mundo.y - Terreno.altura(mundo.x, mundo.z)
			pior_contato = maxf(pior_contato, absf(diff))
		if absf(p.x) > 22.6 or absf(p.z) > 22.6:
			violacoes += 1
		if absf(p.x - Terreno.centro_canal(p.z)) < 3.0:
			violacoes += 1
		if Terreno._dist_rota(p.x, p.z)[0] < 1.55:
			violacoes += 1
		# Zonas de construcao: o terreno plano e onde elas
		# estao (prontidao S5); o bloqueio e do placement
		# (meia-largura 1,0), nao violacao de distribuicao.
		for j in nos.size():
			if j == i:
				continue
			var outro: Vector3 = nos[j]["pos"]
			var d := Vector2(p.x, p.z).distance_to(
				Vector2(outro.x, outro.z))
			var folga := d - 0.92 \
				- float(raios.get(String(nos[j]["type"]), 0.5))
			pior_folga = minf(pior_folga, folga)
			if String(nos[j]["type"]) in ["arbusto", "palmeira",
					"coqueiro", "folhas", "madeira"]:
				pior_veg = minf(pior_veg, folga)
	print("CONTATO pior=", pior_contato, " FOLGA pior=",
		pior_folga, " vegetacao=", pior_veg,
		" violacoes=", violacoes)
	_ok(pior_contato <= 0.22,
		"base acompanha o terreno (pior desvio %.3f m)"
		% pior_contato)
	_ok(pior_folga >= -0.30,
		"sem sobreposicao profunda com outros nos (%.2f m)"
		% pior_folga)
	_ok(pior_veg >= -0.15,
		"sem monte dentro da vegetacao (%.2f m)" % pior_veg)
	_ok(violacoes == 0,
		"sem violacoes limites/canal/rota/zonas")
	_ok(variantes_vistas.size() == 3,
		"3 variantes em uso %s" % str(variantes_vistas.keys()))

	# Colisor proxy do cartao do asset.
	var forma: CollisionShape3D = nos[indices_folhas[0]]["shape"]
	var caixa := forma.shape as BoxShape3D
	_ok(caixa.size.is_equal_approx(Vector3(1.60, 0.50, 1.30)),
		"colisor proxy 1,60x0,50x1,30 rodado com o monte")
	_ok(caixa.size.x * 0.5 + 0.325 < 1.6,
		"colisor dentro do raio de coleta")

	# --- capturas de contexto (antes de coletar) ---
	var dia_noite: Node = cena.get_node("CicloDiaNoite")
	dia_noite.set_time_of_day(10.0)
	var hud := cena.get_node_or_null("CanvasLayer") as CanvasLayer
	if hud != null:
		hud.visible = false
	for nuvem in cena.get("_cloud_nodes"):
		(nuvem as Node3D).visible = false
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	var i_perto: int = indices_folhas[4]
	var pos_perto: Vector3 = nos[i_perto]["pos"]
	nino.position = pos_perto + Vector3(1.7, 0.15, 1.3)
	nino.velocity = Vector3.ZERO
	await _frames(6)
	if capturas:
		await _captura(camera, pos_perto + Vector3(0, 0.3, 0),
			6.5, "amontoado-perto.png")
		nino.position = Vector3(13.5,
			Terreno.altura(13.5, 9.5), 9.5)
		nino.velocity = Vector3.ZERO
		await _captura(camera, Vector3(13.0, 1.6, 7.5), 13.0,
			"amontoados-contexto.png")
		nino.position = Vector3(-17.5,
			Terreno.altura(-17.5, 13.5), 13.5)
		nino.velocity = Vector3.ZERO
		await _captura(camera, Vector3(-19.0, 1.4, 11.5), 13.0,
			"amontoados-praia.png")
		nino.position = Vector3(20.5,
			Terreno.altura(20.5, -16.0), -16.0)
		nino.velocity = Vector3.ZERO
		await _captura(camera, Vector3(19.5, 1.8, -16.0), 13.0,
			"amontoados-norte.png")
	# Voltar ao monte da coleta, acordado e ao alcance.
	nino.position = pos_perto + Vector3(1.3, 0.15, -0.6)
	nino.velocity = Vector3.ZERO
	await _frames(6)

	# --- coleta: mao, 2 toques, +1 Folhas em cada ---
	var inv0: Dictionary = recursos.get_inventory()
	var ctx: Dictionary = recursos.contexto_interacao_atual()
	_ok(String(ctx.get("rotulo", "")) == "Coletar Folhas",
		"contexto Coletar Folhas (%s)" % String(ctx.get("rotulo", "")))
	_ok(recursos.collect_nearest(), "primeiro toque a mao")
	var inv1: Dictionary = recursos.get_inventory()
	_ok(int(inv1["folhas"]) - int(inv0["folhas"]) == 1,
		"+1 Folhas no primeiro toque")
	_ok(recursos.get_estagio_amontoado(nos[i_perto]) == 1
		and bool(gestor.estado(
			int(nos[i_perto]["amontoado_indice"]))["ativa"])
		and bool(nos[i_perto]["active"]),
		"meio amontoado ativo apos o primeiro toque")
	var ctx2: Dictionary = recursos.contexto_interacao_atual()
	_ok(String(ctx2.get("rotulo", "")) == "Coletar Folhas 1/2",
		"rotulo 1/2 (%s)" % String(ctx2.get("rotulo", "")))
	if capturas:
		await _captura(camera, pos_perto + Vector3(0, 0.25, 0),
			6.5, "amontoado-meio.png")
	await create_timer(0.9).timeout
	await _frames(4)
	_ok(recursos.collect_nearest(), "segundo toque a mao")
	var inv2: Dictionary = recursos.get_inventory()
	_ok(int(inv2["folhas"]) - int(inv1["folhas"]) == 1,
		"+1 Folhas no segundo toque (total +2)")
	await create_timer(0.6).timeout
	await _frames(4)
	_ok(not bool(gestor.estado(
			int(nos[i_perto]["amontoado_indice"]))["ativa"])
		and not bool(nos[i_perto]["active"]),
		"meio encolhe e some, no coletado")

	# --- save: coletado escondido, reset inteiro, legado meio ---
	var i_outro: int = indices_folhas[5]
	recursos.apply_save_data({
		"inventory": {}, "total": 0, "dig": 0, "fire_level": 0,
		"fire_pos": [11.0, 12.0], "has_torch": false,
		"torch_equipped": false,
		"collected": [i_perto], "hits": [[i_outro, 1]],
		"beds": []})
	await _frames(3)
	_ok(not bool(gestor.estado(
			int(nos[i_perto]["amontoado_indice"]))["ativa"]),
		"save repoe amontoado coletado escondido")
	_ok(int(gestor.estado(
			int(nos[i_outro]["amontoado_indice"]))["estagio"]) == 1
		and int(nos[i_outro]["hits"]) == 1,
		"save com 1 golpe repoe meio amontoado")
	recursos.apply_save_data({
		"inventory": {}, "total": 0, "dig": 0, "fire_level": 0,
		"fire_pos": [11.0, 12.0], "has_torch": false,
		"torch_equipped": false, "collected": [], "hits": [],
		"beds": []})
	await _frames(3)
	var soma_reset := 0
	for chave in grupos:
		var g: MultiMeshInstance3D = grupos[chave]
		if not bool(g.get_meta("longe")) \
				and int(g.get_meta("estagio")) == 0:
			soma_reset += g.multimesh.visible_instance_count
	_ok(soma_reset == 50, "reset repoe os 10 amontoados inteiros")

	# --- desempenho por setor ---
	for ponto in [["praia_spawn", Vector3(0, 1.4, 18)],
			["amontoados_leste", Vector3(12.5, 1.6, 7.5)],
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
	print("AUDITORIA_AMONTOADOS checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
