extends SceneTree
## Auditoria do navio de cruzeiro (producao 2026-12-16):
## bote no spawn com Nino a acordar dentro e a sair para a
## areia, casco/caixa/barril/conteiner/boia/ancora
## espalhados com colisores e atlas partilhado, primeira
## missao no casco, save antigo no mesmo passo, areas
## reservadas contra construcoes, sucata junto aos
## destrocos e orcamento de setor. VM, nao e S24.
## Uso: godot --headless --path . \
##   --script res://tools/auditar_cruzeiro.gd
## Capturas: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_cruzeiro.gd -- --capturas

const Terreno := preload("res://scripts/terreno_migracao.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")
const Recursos := preload("res://scripts/resources.gd")
const PASTA := "/home/hatch/workspace/godot/cruzeiro-producao-capturas/"
const ORCAMENTOS := {
	"bote": 900, "casco": 1400, "conteiner": 900,
	"caixa": 400, "barril": 300, "boia": 300, "ancora": 500,
}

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
	# Frustum + visibility_range; MultiMesh conta instancias
	# visiveis (mesmo metodo das auditorias de setor).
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
		elif no is GPUParticles3D:
			var part := no as GPUParticles3D
			if not part.is_visible_in_tree() \
					or part.draw_pass_1 == null:
				continue
			aabb = part.global_transform * part.visibility_aabb
			t = _tris(part.draw_pass_1) * part.amount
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
			draws += 1
	return [tris, draws]


func _captura(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var err := img.save_png(PASTA + nome)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", PASTA + nome, " ", img.get_size())


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var capturas := "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(20)
	var nino: Node3D = cena.get_node("Nino")
	var camera: Camera3D = cena.get_node("Camera3D")
	var missoes: Node = cena.get_node("Missoes")
	var recursos: Node = cena.get_node("Recursos")
	var raiz: Node = cena.find_child("DestrocosCruzeiro",
		true, false)
	_ok(raiz != null, "destrocos do cruzeiro montados")
	_ok(cena.find_child("Destrocos", true, false) == null,
		"destrocos do aviao removidos")

	# Pecas, orcamentos, destinos e colisores.
	var total := 0
	var destinos := {}
	for c in Cruzeiro.COLOCACOES:
		var peca := String(c[0])
		var no := raiz.get_node_or_null("Cruzeiro_" + peca)
		_ok(no != null, "peca presente " + peca)
		if no == null:
			continue
		var tris := 0
		var superficies := 0
		for filho in no.find_children("*", "MeshInstance3D",
				true, false):
			var mi := filho as MeshInstance3D
			tris += _tris(mi.mesh)
			for s in mi.mesh.get_surface_count():
				superficies += 1
				var mat := mi.get_surface_override_material(s)
				var destino := ""
				if mat is ShaderMaterial:
					var celula: Vector2 = mat.get_shader_parameter(
						"celula")
					for nome_destino in Cruzeiro.CELULAS:
						if Cruzeiro.CELULAS[nome_destino] == celula:
							destino = nome_destino
				destinos[destino] = true
		total += tris
		_ok(tris <= int(ORCAMENTOS[peca]),
			"%s %d tris dentro do orcamento" % [peca, tris])
		_ok(superficies > 0, peca + " com superficies")
		var colisores := no.find_children("*", "StaticBody3D",
			true, false)
		_ok(colisores.size() >= 1, peca + " com colisor")
		var esperado := Vector2(float(c[1]), float(c[2]))
		_ok(Vector2(no.position.x, no.position.z)
			.distance_to(esperado) < 0.01,
			peca + " na colocacao auditada")
	_ok(total == 3628, "conjunto 3628 tris (%d)" % total)
	_ok(destinos.size() == Cruzeiro.CELULAS.size()
		and not destinos.has(""),
		"11 destinos ligados ao atlas partilhado")

	# Intro: Nino deitado dentro do bote, levanta para a areia.
	var spawn := Terreno.posicao_spawn()
	_ok(Vector2(nino.position.x, nino.position.z)
		.distance_to(Cruzeiro.POS_BOTE) < 0.35,
		"Nino nasce dentro do bote no spawn")
	_ok(nino.position.y > spawn.y + 0.2,
		"Nino deitado sobre o fundo do bote y=%.3f spawn=%.3f" % [nino.position.y, spawn.y])
	_ok(bool(nino.get("_intro_lying")),
		"intro deitado no bote")
	_ok(missoes.get_step_text()
		== "Chegar aos destroços do cruzeiro",
		"primeira missao aponta ao casco do cruzeiro")
	if capturas:
		var hud := cena.get_node_or_null("CanvasLayer")
		if hud != null:
			(hud as CanvasLayer).visible = false
		camera.size = 13.5
		var alvo := Vector3(-4.5, 1.4, 19.0)
		camera.look_at_from_position(
			alvo + Vector3(10, 14.14, 10), alvo, Vector3.UP)
		await _frames(4)
		await _captura("praia-bote-casco.png")
		camera.size = 7.0
		alvo = Vector3(-2.5, 1.2, 19.0)
		camera.look_at_from_position(
			alvo + Vector3(10, 14.14, 10), alvo, Vector3.UP)
		await _frames(4)
		await _captura("nino-no-bote.png")
	# Input de movimento acorda e sai do bote.
	for i in 140:
		nino.move(Vector2(0, -1), 1.0 / 60.0)
		await physics_frame
	_ok(not bool(nino.get("_intro_lying"))
		and not bool(nino.get("_waking")),
		"Nino levantou do bote com input")
	_ok(Vector2(nino.position.x, nino.position.z)
		.distance_to(Cruzeiro.POS_BOTE) > 1.8,
		"Nino saiu do bote para a areia")
	_ok(absf(nino.position.y
		- Terreno.altura_terreno(nino.position.x,
			nino.position.z)) < 0.35,
		"Nino assente no terreno apos sair")

	# Missao: chegar ao casco completa o passo 1; save antigo
	# no passo 0/1 continua no mesmo passo (novo alvo/texto).
	missoes.apply_save_data({"step": 0, "done": false})
	nino.position = Vector3(Cruzeiro.POS_CASCO.x + 2.8,
		Terreno.altura_terreno(Cruzeiro.POS_CASCO.x + 2.8,
			Cruzeiro.POS_CASCO.y), Cruzeiro.POS_CASCO.y)
	missoes._check_current_step()
	_ok(missoes.get_step_index() == 1,
		"chegar ao casco completa o passo 1")
	missoes.apply_save_data({"step": 1, "done": false})
	_ok(missoes.get_step_index() == 1
		and missoes.get_save_data()["step"] == 1,
		"save antigo mantem o passo da missao")

	# Areas reservadas: nenhuma construcao sobre as pecas.
	var reservadas_ok := true
	for r in Cruzeiro.RESERVADAS:
		if Terreno.area_construivel(r[0], Vector2(0.5, 0.5)):
			reservadas_ok = false
	_ok(reservadas_ok,
		"areas do bote/destrocos reservadas contra construcoes")

	# Sucata coletavel junto aos destrocos (praia oeste).
	var posicoes := Terreno.posicoes_recursos(Recursos.NODE_DEFS)
	var sucata_perto := 0
	var sucata_total := 0
	for i in Recursos.NODE_DEFS.size():
		if String(Recursos.NODE_DEFS[i][0]) != "sucata":
			continue
		sucata_total += 1
		var p: Vector3 = posicoes[i]
		for c in Cruzeiro.COLOCACOES:
			if Vector2(p.x, p.z).distance_to(
					Vector2(float(c[1]), float(c[2]))) <= 7.0:
				sucata_perto += 1
				break
	_ok(sucata_total == 14 and sucata_perto >= 6,
		"sucata junto aos destrocos (%d de %d)"
		% [sucata_perto, sucata_total])
	_ok(recursos.get_nodes().size() == 128,
		"128 nos de recursos intactos")

	# Dicas do loading com o cruzeiro, linguagem simples.
	var loading_script: Script = load("res://ui/loading.gd")
	var dicas: Array = loading_script.get_script_constant_map()[
		"DICAS"]
	var texto_dicas := " ".join(dicas).to_lower()
	_ok("cruzeiro" in texto_dicas and "destroços" in texto_dicas,
		"dicas do loading falam dos destrocos do cruzeiro")

	# Setores com as pecas novas.
	if capturas:
		cena.set_process(false)
		camera.size = 12.5
		for ponto in [["praia_spawn", Vector3(-2.5, 1.2, 19.0)],
				["costa_oeste", Vector3(-20.0, 1.7, 16.0)],
				["costa_nordeste", Vector3(20.0, 1.2, -21.5)],
				["ruinas", Vector3(-13.5, 7.14, -11.0)]]:
			var alvo2: Vector3 = ponto[1]
			nino.position = alvo2
			camera.look_at_from_position(
				alvo2 + Vector3(10, 14.14, 10), alvo2,
				Vector3.UP)
			await _frames(4)
			var soma := _medir(cena, camera)
			print("PERF ", ponto[0], " tris=", soma[0],
				" draws_aprox=", soma[1])
			_ok(soma[0] <= 60000,
				"orcamento 60k em " + String(ponto[0]))
		camera.size = 13.5
		var alvo3 := Vector3(-20.0, 2.0, 16.0)
		nino.position = alvo3 + Vector3(3.5, -0.3, 3.5)
		camera.look_at_from_position(
			alvo3 + Vector3(10, 14.14, 10), alvo3, Vector3.UP)
		await _frames(4)
		await _captura("conteiner-oeste.png")
		var alvo4 := Vector3(20.0, 1.4, -21.5)
		nino.position = alvo4 + Vector3(-3.5, -0.2, 3.5)
		camera.look_at_from_position(
			alvo4 + Vector3(10, 14.14, 10), alvo4, Vector3.UP)
		await _frames(4)
		await _captura("ancora-nordeste.png")
	print("AUDITORIA_CRUZEIRO checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
