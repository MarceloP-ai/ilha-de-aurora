extends SceneTree
## Auditoria do bug visual da tenda: objeto redondo cinzento a
## piscar/rodar debaixo da entrada (captura do Marcelo,
## 2026-12-15). Reproduz a tenda colocada de dia limpo e com
## chuva, isola os candidatos (piso, sombra da lona/piso,
## colisores de partículas e respingos) e guarda capturas
## antes/depois. Uso:
## godot --path . --script res://tools/auditar_tenda_chuva.gd -- --capturas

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


func _de_pe(nino: Node3D) -> void:
	# Teleporte da auditoria sem a pose de acordar/deitado.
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
	var clima: Node = cena.get_node_or_null("Clima")
	var dia_noite: Node = cena.get_node_or_null("CicloDiaNoite")
	var placement: Node = cena.get_node_or_null("Posicionamento")
	var nino: Node3D = cena.get_node_or_null("Nino")
	var camera: Camera3D = cena.get_node_or_null("Camera3D")
	_ok(clima != null and placement != null and nino != null,
		"clima/posicionamento/nino existem")
	if clima == null or placement == null or nino == null:
		print("AUDITORIA_TENDA_CHUVA checks=", _checks, " ERROS=", _erros)
		quit(1)
		return
	# Tenda colocada como no jogo (sólida, com colisores), cama
	# ao comprido encostada à água oeste e Nino fora, a leste,
	# como na captura do Marcelo.
	var tenda: Node3D = placement._build_solid("tenda", Vector2i(0, 8), 0)
	_ok(tenda != null, "tenda colocada")
	var cama: Node3D = placement._build_solid("cama", Vector2i(0, 8), 90,
		Vector2(-0.55, 8.0))
	_ok(cama != null, "cama dentro da tenda")
	clima._atualizar_colisores_abrigo()
	dia_noite.set_time_of_day(10.4)
	clima.debug_force_weather("limpo", 300.0)
	clima.set("_intensidade", 0.0)
	clima._aplicar_fatores(true)
	nino.position = Vector3(2.7, 1.0, 6.7)
	nino.rotation = Vector3.ZERO
	_de_pe(nino)
	if camera != null:
		camera.size = 11.0
	# Congela relógio/pílulas para as capturas comparáveis; a
	# câmara, o fade da lona e as partículas continuam reais.
	dia_noite.set_process(false)
	placement.set_process(false)
	for nome_botao in ["_move_btn", "_remove_btn"]:
		var botao: CanvasItem = placement.get(nome_botao)
		if botao != null:
			botao.visible = false
	await _frames(16)
	# Inventário dos candidatos visíveis sob a tenda.
	for nome in ["TendaEstruturaMadeira", "TendaLonaVerde",
			"TendaCordasAmarras", "TendaPedrasAncoragem", "TendaPisoTerra"]:
		var mi := tenda.get_node_or_null(nome) as MeshInstance3D
		_ok(mi != null and mi.visible, "parte visivel " + nome)
		if mi != null:
			print("PARTE ", nome, " aabb=", mi.get_aabb(),
				" sombra=", mi.cast_shadow,
				" material=", mi.material_override)
	var colisores: Array = clima.get("_colisores")
	print("COLISORES_CHUVA ", colisores.size())
	for c in colisores:
		var caixa := c as GPUParticlesCollisionBox3D
		print("COLISOR pos=", caixa.position, " size=", caixa.size,
			" visible=", caixa.visible, " classe=", caixa.get_class())
		_ok(caixa.get_class() == "GPUParticlesCollisionBox3D",
			"colisor de chuva nao e malha visivel")
	var respingos := clima.get_node_or_null("ChuvaRespingos") as GPUParticles3D
	var gotas := clima.get_node_or_null("ChuvaGotas") as GPUParticles3D
	_ok(respingos != null and not respingos.visible,
		"respingos escondidos sem chuva")
	_ok(gotas != null and not gotas.visible, "gotas escondidas sem chuva")
	var piso := tenda.get_node_or_null("TendaPisoTerra") as MeshInstance3D
	var lona := tenda.get_node_or_null("TendaLonaVerde") as MeshInstance3D
	# Regressão do bug: alfa de vértice da lona sempre 1 (o
	# fator de tinta não pode baixar o alfa), piso sem
	# projetar/receber sombra e com UV planar, colisores de
	# chuva sem malha/sombra.
	for parte_nome in ["TendaLonaVerde", "TendaPisoTerra"]:
		var parte := tenda.get_node_or_null(parte_nome) as MeshInstance3D
		var arr := parte.mesh.surface_get_arrays(0)
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var alfa_ok := true
		for c in cores:
			alfa_ok = alfa_ok and is_equal_approx(c.a, 1.0)
		_ok(alfa_ok, "alfa de vertice 1 em " + parte_nome)
	var mat_lona := lona.material_override as StandardMaterial3D
	_ok(is_equal_approx(mat_lona.albedo_color.a, 1.0),
		"lona opaca com Nino fora")
	_ok(piso.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"piso nao projeta sombra")
	var mat_piso := piso.material_override as StandardMaterial3D
	_ok(mat_piso.disable_receive_shadows, "piso nao recebe acne de sombra")
	_ok(piso.get_aabb().size.is_equal_approx(Vector3(2.76, 0.05, 3.1)),
		"medidas do piso intactas")
	_ok(lona.get_aabb().size.x > 3.19 and lona.get_aabb().size.z > 3.59,
		"medidas da lona intactas")
	var arr_piso := piso.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr_piso[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr_piso[Mesh.ARRAY_TEX_UV]
	var planar_ok := true
	for i in verts.size():
		if verts[i].y > 0.04:
			# Tampa: UV dentro da célula da terra do atlas
			# (x 1/3..2/3, y 1/2..1) e a acompanhar x/z.
			planar_ok = planar_ok and uvs[i].x > 0.34 and uvs[i].x < 0.66 \
				and uvs[i].y > 0.51 and uvs[i].y < 0.99
	_ok(planar_ok, "UV planar do piso na celula da terra")
	for c in colisores:
		var caixa2 := c as GPUParticlesCollisionBox3D
		_ok(caixa2.size.is_equal_approx(Vector3(3.94, 5.0, 4.8)),
			"tamanho do colisor de chuva intacto")
	var escudo := nino.get_node_or_null("EscudoChuvaNino") as GPUParticlesCollisionSphere3D
	_ok(escudo != null and is_equal_approx(escudo.radius, 0.85),
		"escudo do Nino intacto")
	_ok(clima.is_sheltered(Vector3(0, 1, 8)), "centro da tenda abrigado")
	_ok(not clima.is_sheltered(Vector3(2.7, 1, 6.7)), "Nino fora nao abrigado")
	var colisores_fisicos := 0
	for filho in tenda.get_children():
		if filho is CollisionShape3D:
			colisores_fisicos += 1
	_ok(colisores_fisicos >= 10, "colisores fisicos da tenda intactos")
	var fase := "antes" if "--antes" in OS.get_cmdline_user_args() else "depois"
	if "--capturas" in OS.get_cmdline_user_args():
		await _captura("ilha-de-aurora-tenda-bug-" + fase + "-exterior.png")
		if "--diagnostico" in OS.get_cmdline_user_args():
			# Isola cada candidato na mesma câmara.
			for nome in ["TendaEstruturaMadeira", "TendaLonaVerde",
					"TendaCordasAmarras", "TendaPedrasAncoragem",
					"TendaPisoTerra"]:
				var parte := tenda.get_node_or_null(nome) as MeshInstance3D
				parte.visible = false
				await _captura("ilha-de-aurora-tenda-bug-diag-sem-" +
					nome.trim_prefix("Tenda").to_lower() + ".png")
				parte.visible = true
			cama.visible = false
			await _captura("ilha-de-aurora-tenda-bug-diag-sem-cama.png")
			cama.visible = true
			var sombra_piso := piso.cast_shadow
			piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await _captura("ilha-de-aurora-tenda-bug-diag-piso-sem-sombra.png")
			piso.cast_shadow = sombra_piso
			var sombra_lona := lona.cast_shadow
			lona.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await _captura("ilha-de-aurora-tenda-bug-diag-lona-sem-sombra.png")
			lona.cast_shadow = sombra_lona
			for c in colisores:
				(c as Node3D).visible = false
			await _captura("ilha-de-aurora-tenda-bug-diag-sem-colisores.png")
			for c in colisores:
				(c as Node3D).visible = true
			tenda.visible = false
			cama.visible = false
			await _captura("ilha-de-aurora-tenda-bug-diag-sem-tenda.png")
			tenda.visible = true
			cama.visible = true
		# Interior: Nino dentro, lona desvanecida, cama visível.
		nino.position = Vector3(0.35, 1.0, 9.0)
		_de_pe(nino)
		await _frames(20)
		_ok((lona.material_override as StandardMaterial3D).albedo_color.a < 0.2,
			"lona desvanece com Nino dentro")
		await _captura("ilha-de-aurora-tenda-bug-" + fase + "-interior.png")
		# Chuva: gotas/respingos ativos, colisores sobre a tenda.
		nino.position = Vector3(2.7, 1.0, 6.7)
		_de_pe(nino)
		clima.debug_force_weather("chuva", 300.0)
		clima.set("_intensidade", 0.58)
		clima.set("_nuvem", 1.0)
		clima._aplicar_fatores(true)
		clima._atualizar_colisores_abrigo()
		_ok(gotas.visible and respingos.visible, "gotas/respingos visiveis na chuva")
		await _captura("ilha-de-aurora-tenda-bug-" + fase + "-chuva.png")
	print("AUDITORIA_TENDA_CHUVA checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
