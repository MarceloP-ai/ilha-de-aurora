extends SceneTree
## Auditoria aproveitaveis 1+2+3+5 (2026-12-31): grading por
## zona/hora (floresta saturacao 1,08), shake com reduzir
## movimento, particulas com teto + faiscas na boca da forja,
## scatter MultiMesh tufo em cruz, NENHUMA sombra omni nova.
## HOME isolado; capturas em capturas/aproveitaveis-*.png.

const SAIDA := "/home/hatch/workspace/godot/ilha-de-aurora/capturas"
var falhas := 0
var total := 0


func _check(nome: String, ok: bool, detalhe := "") -> void:
	total += 1
	if not ok:
		falhas += 1
	print("VISUAIS ", "OK " if ok else "FALHA ", nome, " ", detalhe)


func _capturar(nome: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(SAIDA + "/" + nome)
	print("VISUAIS_CAPTURA ", nome, " draw=", int(
		Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" prim=", int(Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


func _carregar(caminho: String) -> Node:
	var inst = (load(caminho) as PackedScene).instantiate()
	var pronto := [false]
	if inst.has_signal("carregamento_concluido"):
		inst.carregamento_concluido.connect(
			func() -> void: pronto[0] = true)
	root.add_child(inst)
	var guarda := 0
	while not pronto[0] and guarda < 3000:
		await process_frame
		guarda += 1
	for i in 20:
		await process_frame
	return inst


func _env_de(inst: Node) -> Environment:
	if "ambiente" in inst and inst.ambiente != null:
		return inst.ambiente.environment \
			if inst.ambiente is WorldEnvironment \
			else inst.ambiente
	if "ambiente_ref" in inst and inst.ambiente_ref != null:
		return inst.ambiente_ref.environment
	return null


func _camara(cam: Camera3D, alvo: Vector3, tamanho: float) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 220.0
	cam.position = alvo + Vector3(17, 16, 17)
	cam.look_at(alvo, Vector3.UP)


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)

	# ---- vilarejo: grading 3 periodos + forja + scatter ----
	var vila = await _carregar(
		"res://scenes/vilarejo_medieval.tscn")
	var env := _env_de(vila)
	var vis = vila.visuais
	vila.zona_camera_segue = false
	vila.ciclo_ativo = false
	_check("vilarejo visuais instalado", vis != null)
	for par in [[10.0, "dia", 1.14], [18.0, "entardecer", 1.20],
			[22.0, "noite", 0.90]]:
		vila.ciclo_hora = par[0]
		vila._ciclo_aplicar_visual()
		_check("grading vilarejo " + par[1],
			absf(env.adjustment_saturation - par[2]) < 0.03,
			"sat=%.2f" % env.adjustment_saturation)
		_camara(vila.cam, Vector3(0, 0.8, 6), 15.2)
		await _capturar("aproveitaveis-vilarejo-" + par[1] + ".png")
	_check("scatter vilarejo 720/quadrantes",
		vis.scatter_instancias >= 700 and vis.scatter_draws == 8,
		"%d inst %d draws" % [vis.scatter_instancias,
			vis.scatter_draws])
	var faiscas = vis.get_node_or_null("FaiscasBocaForja")
	_check("faiscas boca forja teto80",
		faiscas != null and faiscas.amount == 80
		and faiscas.position.distance_to(
			Vector3(12.9, 1.49, -1.9)) < 0.6,
		str(faiscas.position) if faiscas else "ausente")
	var polen = vis.get_node_or_null("Polen")
	_check("polen teto120 folhas60",
		polen != null and polen.amount == 120
		and vis.get_node("Folhas").amount == 60)
	# Regressao quadrados verdes (2026-12-31): folha nunca
	# QuadMesh solido; tufo nunca quad trapezoidal solido.
	var folhas = vis.get_node("Folhas")
	var malha_folha = folhas.draw_pass_1
	var tufo_no = vis.get_node_or_null("Scatter_tufos_1_1")
	var verts_tufo := 0
	if tufo_no != null:
		verts_tufo = tufo_no.multimesh.mesh.surface_get_arrays(
			0)[Mesh.ARRAY_VERTEX].size()
	_check("sem quadrado verde solido",
		malha_folha is ArrayMesh and not malha_folha is QuadMesh
		and verts_tufo == 21,
		"folha=%s verts_tufo=%d" % [
			malha_folha.get_class(), verts_tufo])
	# shake: normal vs reduzir movimento
	vis.reduzir_movimento = false
	vis.disparar_shake(0.12)
	var amp_normal: float = vis._shake_amp
	vis.reduzir_movimento = true
	vis.disparar_shake(0.12)
	_check("shake reduzir = 1/4",
		absf(amp_normal - 0.12) < 0.001
		and absf(vis._shake_amp - 0.03) < 0.001,
		"%.3f -> %.3f" % [amp_normal, vis._shake_amp])
	vis.reduzir_movimento = false
	# nenhuma sombra omni nova (item 4 fora)
	var omni_sombra := 0
	for no in vila.find_children("*", "OmniLight3D", true, false):
		if (no as OmniLight3D).shadow_enabled:
			omni_sombra += 1
	_check("sem sombra omni (item4 fora)", omni_sombra == 0,
		"%d omnis com sombra" % omni_sombra)
	vila.ciclo_hora = 10.0
	vila._ciclo_aplicar_visual()
	# Boca da forja e interior: abre o terreo p/ a captura
	# provar as faiscas (de fora o telhado oculta, como deve).
	vila.set_process(false)
	vila._fer_aplicar_estado("terreo")
	vis.nivel_forja = 1.0
	_camara(vila.cam, Vector3(12.9, 1.2, -1.9), 9.0)
	for i in 30:
		await process_frame
	await _capturar("aproveitaveis-forja-faiscas.png")
	vila.queue_free()
	await process_frame
	await process_frame

	# ---- outras zonas ----
	for zona in [["res://scenes/floresta.tscn", "floresta", 1.08],
			["res://scenes/mina.tscn", "mina", 0.94],
			["res://scenes/fazenda.tscn", "fazenda", 1.06]]:
		var inst = await _carregar(zona[0])
		if "ciclo_hora" in inst:
			inst.ciclo_hora = 10.0
		if "hora_dia" in inst:
			inst.hora_dia = 10.0
		for metodo in ["_aplicar_hora_visual",
				"_aplicar_horario_visual"]:
			if inst.has_method(metodo):
				inst.call(metodo)
		var envz := _env_de(inst)
		_check("grading " + zona[1] + " dia",
			envz != null and absf(
				envz.adjustment_saturation - zona[2]) < 0.03,
			"sat=%.2f" % envz.adjustment_saturation
			if envz else "sem env")
		var visz = inst.visuais
		_check("scatter " + zona[1],
			visz != null and visz.scatter_instancias > 200
			and visz.scatter_draws <= 8,
			"%d inst %d draws" % [visz.scatter_instancias,
				visz.scatter_draws] if visz else "ausente")
		_camara(inst.cam, Vector3(0, 0.8, 6), 15.2)
		await _capturar("aproveitaveis-" + zona[1] + ".png")
		inst.queue_free()
		await process_frame
		await process_frame

	print("VISUAIS_FIM total=", total, " falhas=", falhas)
	quit(1 if falhas > 0 else 0)
