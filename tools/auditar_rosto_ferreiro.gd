extends SceneTree
## Auditoria dedicada do rosto do Rui, o ferreiro (ordem do
## Marcelo, 2026-12-22): frente/lado/costas/3/4/perto/distância
## de jogo/dia-noite e poses martelar/enxugar/falar/dormir.
## Mede a caixa da cabeça contra o Nino (1,120x1,072x0,917 m),
## prova que a face frontal da pele existe (testa/bochechas não
## podem ser apagadas pela remoção de faces internas), que as
## pálpebras fecham a dormir e que olhos/boca estão presentes.
## VM/Xvfb não é prova no S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_rosto_ferreiro.gd -- --antes

var _sufixo := "antes"
var _checks := 0
var _erros := 0
var _cam: Camera3D
var _sol: DirectionalLight3D
var _env: Environment


func _ok(cond: bool, nome: String, detalhe := "") -> void:
	_checks += 1
	if cond:
		print("OK ", nome, " | ", detalhe)
	else:
		_erros += 1
		printerr("ERRO ", nome, " | ", detalhe)


func _captura(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://capturas/" + nome)
	print("CAPTURA ", nome)


func _mirar(alvo: Vector3, deslocamento: Vector3, tamanho: float) -> void:
	_cam.size = tamanho
	_cam.position = alvo + deslocamento
	_cam.look_at(alvo, Vector3.UP)


func _malhas(raiz: Node) -> Array:
	var resultado: Array = []
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MeshInstance3D:
			resultado.append(no)
	return resultado


func _init() -> void:
	if "--depois" in OS.get_cmdline_user_args():
		_sufixo = "depois"
	_run()


func _run() -> void:
	var cena := Node3D.new()
	root.add_child(cena)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52, -38, 0)
	_sol.shadow_enabled = true
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.directional_shadow_max_distance = 130.0
	_sol.shadow_blur = 0.7
	_sol.shadow_bias = 0.02
	_sol.shadow_normal_bias = 0.55
	_sol.shadow_opacity = 0.74
	_sol.light_energy = 1.28
	cena.add_child(_sol)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.55, 0.72, 0.88)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.76, 0.86, 0.96)
	_env.ambient_light_energy = 0.42
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = _env
	cena.add_child(we)
	var chao := MeshInstance3D.new()
	var chao_mesh := BoxMesh.new()
	chao_mesh.size = Vector3(16, 0.1, 8)
	var chao_mat := StandardMaterial3D.new()
	chao_mat.albedo_color = Color(0.42, 0.50, 0.38)
	chao_mesh.material = chao_mat
	chao.mesh = chao_mesh
	chao.position = Vector3(0, -0.05, 0)
	cena.add_child(chao)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cena.add_child(_cam)

	var nino := (load("res://scenes/nino.tscn") as PackedScene) \
		.instantiate() as Node3D
	nino.scale = Vector3.ONE * 1.3
	nino.position = Vector3(-1.9, 0, 0)
	cena.add_child(nino)

	var vila: Node3D = load(
		"res://scripts/vilarejo_medieval.gd").new()
	var fer := Node3D.new()
	fer.name = "PalcoRui"
	fer.position = Vector3(1.4, -0.30, 0)
	cena.add_child(fer)
	vila.set("fer_no", fer)
	vila.set("rui_pos_local", Vector2.ZERO)
	vila.set("rui_giro", 0.0)
	vila.call("_rui_criar")
	var rui := vila.get("rui_no") as Node3D
	var cabeca := vila.get("rui_cabeca") as Node3D
	await process_frame
	nino.call("comecar_de_pe_externo")
	for i in 20:
		await process_frame
	nino.set_process(false)
	rui.rotation = Vector3.ZERO
	vila.call("_rui_aplicar_pose", "idle", 0.0, 0.0)
	await process_frame

	# Caixa da cabeça (malhas sob o pivô da cabeça, coords locais).
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	var pele_frente_area := 0.0
	var pele_topo := -1e9
	var cabelo_topo := -1e9
	var tris_cabeca := 0
	var destinos := {}
	for no in _malhas(cabeca):
		var mi := no as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var destino := ""
		if mi.has_meta("rui_destino"):
			destino = String(mi.get_meta("rui_destino"))
		destinos[destino] = true
		var rel := cabeca.global_transform.affine_inverse() \
			* mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			tris_cabeca += indices.size() / 3
			for v in verts:
				var p: Vector3 = rel * v
				minimo = minimo.min(p)
				maximo = maximo.max(p)
				if destino == "pele":
					pele_topo = maxf(pele_topo, p.y)
				if destino == "cabelo":
					cabelo_topo = maxf(cabelo_topo, p.y)
			if destino == "pele":
				for t in range(0, indices.size(), 3):
					var n: Vector3 = (rel.basis
						* normais[indices[t]]).normalized()
					if n.z > 0.9:
						var a: Vector3 = rel * verts[indices[t]]
						var b: Vector3 = rel * verts[indices[t + 1]]
						var c: Vector3 = rel * verts[indices[t + 2]]
						# Só a face frontal do crânio (z alto,
						# acima da barba): testa/bochechas.
						if a.z > 0.30 and (a.y + b.y + c.y) / 3.0 > 0.30:
							pele_frente_area += absf(
								(b - a).cross(c - a).length()) * 0.5
	var caixa := maximo - minimo
	print("SONDA cabeca caixa=", caixa, " min=", minimo, " max=", maximo,
		" pele_frente_area=", pele_frente_area,
		" pele_topo=", pele_topo, " cabelo_topo=", cabelo_topo,
		" tris_cabeca=", tris_cabeca, " destinos=", destinos.keys())
	_ok(absf(caixa.x - 1.120) <= 0.06,
		"largura da cabeça = Nino", "%.3f m (Nino 1,120)" % caixa.x)
	_ok(absf(caixa.y - 1.072) <= 0.10,
		"altura da cabeça ~ Nino (barba pode passar um pouco)",
		"%.3f m (Nino 1,072)" % caixa.y)
	_ok(absf(caixa.z - 0.917) <= 0.08,
		"profundidade da cabeça = Nino", "%.3f m (Nino 0,917)" % caixa.z)
	_ok(pele_frente_area > 0.10,
		"face frontal da pele existe (testa/bochechas)",
		"área %.3f m² de pele virada para a frente acima da barba"
			% pele_frente_area)
	_ok(cabelo_topo - pele_topo >= 0.18,
		"volume de cabelo acima da pele",
		"%.3f m (meta ~0,263 do Nino)" % (cabelo_topo - pele_topo))
	for destino in ["pele", "cabelo", "olho"]:
		_ok(destinos.has(destino), "destino presente: " + destino,
			str(destinos.keys()))

	# Pálpebras fecham a dormir; pupila some; boca presente.
	vila.call("_rui_aplicar_pose", "dormir", 0.0, 0.0)
	await process_frame
	var pior := -999.0
	for pal in vila.get("rui_palpebras"):
		var p_no := pal as Node3D
		pior = maxf(pior, p_no.position.y - 0.13 * p_no.scale.y)
	_ok(pior <= -0.10, "pálpebra fecha a dormir",
		"borda inferior %.3f, fundo do olho -0,110" % pior)
	var pupila_visivel := false
	for pup in vila.get("rui_pupilas"):
		if (pup as Node3D).visible:
			pupila_visivel = true
	_ok(not pupila_visivel, "pupila escondida a dormir", "")
	vila.call("_rui_aplicar_pose", "idle", 0.0, 0.0)
	await process_frame
	var boca := vila.get("rui_boca") as Node3D
	_ok(boca != null and boca.is_visible_in_tree()
		and _malhas(boca).size() > 0, "boca presente e visível", "")

	# Capturas: rosto perto frente/lado/costas/3-4, Nino régua,
	# distância de jogo, poses e noite.
	var rosto := Vector3(1.4, 2.30, 0)
	_mirar(rosto, Vector3(0, 0.25, 7), 1.55)
	await _captura("207-rosto-rui-frente-%s.png" % _sufixo)
	rui.rotation.y = PI / 2.0
	await process_frame
	_mirar(rosto, Vector3(0, 0.25, 7), 1.55)
	await _captura("208-rosto-rui-lado-%s.png" % _sufixo)
	rui.rotation.y = PI
	await process_frame
	_mirar(rosto, Vector3(0, 0.25, 7), 1.55)
	await _captura("209-rosto-rui-costas-%s.png" % _sufixo)
	rui.rotation.y = 0.0
	await process_frame
	_mirar(rosto, Vector3(4.5, 2.2, 5.5), 1.75)
	await _captura("210-rosto-rui-tres-quartos-%s.png" % _sufixo)
	_mirar(Vector3(-0.25, 1.40, 0), Vector3(0, 0.9, 16), 4.6)
	await _captura("211-rui-ao-lado-nino-%s.png" % _sufixo)
	_mirar(Vector3(1.4, 1.40, 0), Vector3(13, 12, 13), 8.6)
	await _captura("212-rui-distancia-jogo-%s.png" % _sufixo)
	for pose in [["martelar", 0.45], ["enxugar", 0.5],
			["falar", 0.4], ["dormir", 0.0]]:
		vila.call("_rui_aplicar_pose", pose[0], pose[1], 0.0)
		await process_frame
		_mirar(Vector3(1.4, 1.55, 0), Vector3(4.2, 2.4, 6.2), 3.6)
		await _captura("213-rui-pose-%s-%s.png" % [pose[0], _sufixo])
	vila.call("_rui_aplicar_pose", "idle", 0.0, 0.0)
	_sol.light_energy = 0.22
	_sol.light_color = Color(0.62, 0.72, 1.0)
	_env.background_color = Color(0.05, 0.09, 0.20)
	_env.ambient_light_color = Color(0.30, 0.38, 0.62)
	_env.ambient_light_energy = 0.55
	await process_frame
	_mirar(rosto, Vector3(3.6, 1.8, 5.2), 2.1)
	await _captura("214-rosto-rui-noite-%s.png" % _sufixo)

	print("ROSTO FERREIRO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
