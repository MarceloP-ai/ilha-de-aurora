extends SceneTree
## Auditoria das correcoes menores de 2026-12-15:
## piso da caverna 2 cm acima do terreno e sem projetar
## sombra (evita disputar profundidade/piscar como a tenda),
## textura do piso da cabana repetida por ladrilhos e disco
## de brasas da fogueira sem projetar sombra.
## Uso: godot --path . --script \
## res://tools/auditar_caverna_cabana_fogueira.gd -- --capturas

var _checks := 0
var _erros := 0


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
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := OS.get_environment("HOME") + "/workspace/godot/" + nome
	var err := img.save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


func _procurar(no: Node, nome: String) -> Node:
	if String(no.name) == nome:
		return no
	for filho in no.get_children():
		var achado := _procurar(filho, nome)
		if achado != null:
			return achado
	return null


func _contar_colisores(no: Node) -> int:
	var total := 1 if no is CollisionShape3D else 0
	for filho in no.get_children():
		total += _contar_colisores(filho)
	return total


func _aabb_global(mi: MeshInstance3D) -> AABB:
	return mi.global_transform * mi.get_aabb()


func _de_pe(nino: Node3D) -> void:
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.set("_sleeping", false)
	nino.set("_lie_amount", 0.0)
	nino.rotation = Vector3.ZERO


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(12)
	var placement: Node = cena.get_node_or_null("Posicionamento")
	var nino: Node3D = cena.get_node_or_null("Nino")
	var camera: Camera3D = cena.get_node_or_null("Camera3D")
	var dia_noite: Node = cena.get_node_or_null("CicloDiaNoite")
	var clima: Node = cena.get_node_or_null("Clima")
	_ok(placement != null and nino != null and camera != null,
		"posicionamento/nino/camera existem")
	if placement == null or nino == null:
		print("AUDITORIA_CAVERNA_CABANA_FOGUEIRA checks=", _checks,
			" ERROS=", _erros)
		quit(1)
		return
	dia_noite.set_time_of_day(10.4)
	dia_noite.set_process(false)
	if clima != null:
		clima.debug_force_weather("limpo", 300.0)
		clima.set("_intensidade", 0.0)
		clima._aplicar_fatores(true)
	placement.set_process(false)
	for nome_botao in ["_move_btn", "_remove_btn"]:
		var botao: CanvasItem = placement.get(nome_botao)
		if botao != null:
			botao.visible = false
	camera.size = 10.5

	# Caverna solida + cama ao comprido encostada a parede oeste.
	var caverna: Node3D = placement._build_solid("caverna",
		Vector2i(-8, 8), 0)
	var cama_caverna: Node3D = placement._build_solid("cama",
		Vector2i(-8, 8), 90, Vector2(-9.05, 7.45))
	_ok(caverna != null and cama_caverna != null,
		"caverna e cama colocadas")
	await _frames(4)
	var piso := _procurar(caverna, "PisoPedra") as MeshInstance3D
	var casca := _procurar(caverna, "EstruturaRochosa") as MeshInstance3D
	_ok(piso != null and casca != null, "piso/casca da caverna existem")
	if piso != null:
		var aabb_piso := _aabb_global(piso)
		print("CAVERNA_PISO aabb=", aabb_piso, " topo=",
			aabb_piso.position.y + aabb_piso.size.y,
			" sombra=", piso.cast_shadow)
		_ok(is_equal_approx(aabb_piso.position.y + aabb_piso.size.y,
				caverna.position.y + 0.08),
			"topo do piso da caverna 0,08 acima do corpo")
		_ok(piso.cast_shadow ==
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"piso da caverna nao projeta sombra")
	if casca != null:
		var aabb_casca := _aabb_global(casca)
		print("CAVERNA_CASCA aabb=", aabb_casca)
		_ok(aabb_casca.size.x > 4.5 and aabb_casca.size.z > 4.7
			and aabb_casca.size.y > 3.6,
			"medidas da casca da caverna intactas")
	var colisores_caverna := _contar_colisores(caverna)
	print("CAVERNA_COLISORES ", colisores_caverna)
	_ok(colisores_caverna == 5, "5 colisores da caverna intactos")
	# Cama no topo do piso da caverna (corpo + 0,08), nao
	# 0,02 abaixo dele (correcao 2026-12-18).
	print("CAMA_CAVERNA pos=", cama_caverna.position,
		" caverna pos=", caverna.position)
	_ok(cama_caverna.position.is_equal_approx(
			Vector3(-9.05, caverna.position.y + 0.08, 7.45)),
		"cama da caverna no topo do piso")
	# Fantasma: mesma geometria subida, sem colisores/sombra.
	var fantasma_caverna: Node3D = placement._build_ghost("caverna")
	fantasma_caverna.position = Vector3(0, 0, -18)
	await _frames(2)
	var piso_fantasma := _procurar(fantasma_caverna, "PisoPedra") \
		as MeshInstance3D
	_ok(piso_fantasma != null, "piso do fantasma da caverna existe")
	if piso_fantasma != null:
		var aabb_f := _aabb_global(piso_fantasma)
		print("CAVERNA_FANTASMA_PISO aabb=", aabb_f)
		_ok(is_equal_approx(aabb_f.position.y + aabb_f.size.y, 0.08),
			"piso do fantasma tambem subiu 2 cm")
		_ok(piso_fantasma.cast_shadow ==
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"piso do fantasma sem sombra")
	_ok(_contar_colisores(fantasma_caverna) == 0,
		"fantasma da caverna sem colisores")
	fantasma_caverna.visible = false

	# Cabana solida: piso em 12 ladrilhos com a textura repetida.
	var cabana: Node3D = placement._build_solid("abrigo",
		Vector2i(8, 8), 0)
	_ok(cabana != null, "cabana colocada")
	await _frames(4)
	var estatica := _procurar(cabana, "CabanaEstatica") as MeshInstance3D
	_ok(estatica != null, "malha estatica da cabana existe")
	if estatica != null:
		var arr := estatica.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var triangulos_piso := 0
		var uv_ok := true
		var menor_span_u := INF
		var menor_span_v := INF
		var min_x := INF
		var max_x := -INF
		var min_z := INF
		var max_z := -INF
		for t in range(0, indices.size(), 3):
			var ids := [indices[t], indices[t + 1], indices[t + 2]]
			var topo := true
			for id in ids:
				topo = topo and is_equal_approx(verts[id].y, 1.02) \
					and normals[id].y > 0.99 \
					and uvs[id].x > 0.25 and uvs[id].x < 0.50 and uvs[id].y > 0.33 \
					and uvs[id].y < 0.67
			if not topo:
				continue
			triangulos_piso += 1
			var min_u := INF
			var max_u := -INF
			var min_v := INF
			var max_v := -INF
			for id in ids:
				min_x = minf(min_x, verts[id].x)
				max_x = maxf(max_x, verts[id].x)
				min_z = minf(min_z, verts[id].z)
				max_z = maxf(max_z, verts[id].z)
				min_u = minf(min_u, uvs[id].x)
				max_u = maxf(max_u, uvs[id].x)
				min_v = minf(min_v, uvs[id].y)
				max_v = maxf(max_v, uvs[id].y)
			# Cada triangulo do topo usa uma fatia larga da
			# celula do piso: a textura repete por ladrilho em
			# vez de esticar uma so vez pelo piso inteiro.
			menor_span_u = minf(menor_span_u, max_u - min_u)
			menor_span_v = minf(menor_span_v, max_v - min_v)
			# Atlas 4x3 da cabana nova: fatia larga em U
			# (~0,19) e faixa de tabuas em V (~0,06).
			uv_ok = uv_ok and max_u - min_u > 0.12 \
				and max_v - min_v > 0.04
		print("CABANA_PISO triangulos=", triangulos_piso,
			" x=", min_x, "..", max_x, " z=", min_z, "..", max_z,
			" menor_span_uv=", menor_span_u, ",", menor_span_v)
		_ok(triangulos_piso == 24,
			"piso da cabana em 12 ladrilhos (24 triangulos)")
		_ok(uv_ok, "UV do piso da cabana repete por ladrilho")
		_ok(is_equal_approx(min_x, -1.86) and is_equal_approx(max_x, 1.86)
			and is_equal_approx(min_z, -1.55)
			and is_equal_approx(max_z, 1.55),
			"medidas do piso da cabana intactas")
	var colisores_cabana := _contar_colisores(cabana)
	print("CABANA_COLISORES ", colisores_cabana)
	_ok(colisores_cabana >= 13, "colisores da cabana intactos")

	# Fogueira solida e fantasma: brasas sem projetar sombra.
	var fogueira: Node3D = placement._build_solid("fogueira",
		Vector2i(0, 14), 0)
	_ok(fogueira != null, "fogueira colocada")
	await _frames(4)
	var brasas := _procurar(fogueira, "Brasas") as MeshInstance3D
	_ok(brasas != null, "disco de brasas existe")
	if brasas != null:
		print("FOGUEIRA_BRASAS pos=", brasas.position,
			" sombra=", brasas.cast_shadow)
		_ok(brasas.cast_shadow ==
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"brasas nao projetam sombra")
		_ok(brasas.position.is_equal_approx(Vector3(0, 1.10, 0)),
			"posicao das brasas intacta")
	var fantasma_fogueira: Node3D = placement._build_ghost("fogueira")
	fantasma_fogueira.position = Vector3(4, 0, -18)
	await _frames(2)
	var brasas_f := _procurar(fantasma_fogueira, "Brasas") as MeshInstance3D
	_ok(brasas_f != null and brasas_f.cast_shadow ==
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"brasas do fantasma sem sombra")
	fantasma_fogueira.visible = false

	# Fade da caverna (correcao 2026-12-18, mesmo padrao da
	# cabana): casca OPACA fora do fade, fade so com o Nino
	# no interior (meia-interior 1,70x2,10), volta a opaca
	# ao sair. Antes a casca vivia no shader com ALPHA e o
	# gatilho era a pegada inteira (2,30x2,40).
	cena.set_process(false)
	var casca_mat := casca.material_override as ShaderMaterial
	_ok(casca_mat != null
		and not casca_mat.shader.code.contains("ALPHA ="),
		"casca da caverna opaca fora do fade (sem ALPHA)")
	nino.position = Vector3(-8.0, 1.0, 10.35)
	_de_pe(nino)
	for i in 40:
		cena._update_roof_fade(0.1)
	casca_mat = casca.material_override as ShaderMaterial
	_ok(not casca_mat.shader.code.contains("ALPHA ="),
		"Nino na boca da caverna nao dispara fade")
	camera.size = 10.5
	camera.position = Vector3(-8.0, 1.0, 8.0) \
		+ Vector3(10.0, 14.14, 10.0)
	camera.look_at(Vector3(-8.0, 1.0, 8.0), Vector3.UP)
	if "--capturas" in OS.get_cmdline_user_args():
		await _captura("caverna-fade-boca-opaca.png")
	nino.position = Vector3(-8.0, 1.0, 8.0)
	_de_pe(nino)
	for i in 40:
		cena._update_roof_fade(0.1)
	casca_mat = casca.material_override as ShaderMaterial
	_ok(casca_mat.shader.code.contains("ALPHA =")
		and float(casca_mat.get_shader_parameter("alfa")) < 0.11,
		"Nino dentro da caverna: casca em fade alfa 0,10")
	if "--capturas" in OS.get_cmdline_user_args():
		await _captura("caverna-fade-interior-cama.png")
	nino.position = Vector3(-4.0, 1.0, 12.0)
	for i in 40:
		cena._update_roof_fade(0.1)
	casca_mat = casca.material_override as ShaderMaterial
	_ok(not casca_mat.shader.code.contains("ALPHA ="),
		"Nino fora: casca da caverna volta a opaca")
	cena.set_process(true)

	if "--capturas" in OS.get_cmdline_user_args():
		camera.size = 12.5
		nino.position = Vector3(-4.6, 1.0, 12.6)
		_de_pe(nino)
		await _frames(16)
		await _captura("ilha-de-aurora-correcoes-caverna-exterior.png")
		camera.size = 10.5
		nino.position = Vector3(-7.35, 1.0, 9.25)
		_de_pe(nino)
		await _frames(20)
		await _captura("ilha-de-aurora-correcoes-caverna-interior.png")
		nino.position = Vector3(8.0, 1.0, 8.35)
		_de_pe(nino)
		await _frames(20)
		await _captura("ilha-de-aurora-correcoes-cabana-interior.png")
		nino.position = Vector3(2.6, 1.0, 14.0)
		_de_pe(nino)
		camera.size = 8.0
		await _frames(16)
		await _captura("ilha-de-aurora-correcoes-fogueira.png")
	print("AUDITORIA_CAVERNA_CABANA_FOGUEIRA checks=", _checks,
		" ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
