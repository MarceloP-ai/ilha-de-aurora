extends SceneTree
## Auditoria da nova Cabana em producao (folha 420319_1_dmcy.png):
## uma agua de tabuas, frestas visuais, toldo, pes de pedra,
## mesma pegada/custo/colisores/fade/cama da cabana atual.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_cabana_nova.gd -- --capturas

const Cabana := preload("res://scripts/cabana.gd")

var _checks := 0
var _erros := 0
var _capturas := false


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
	if not _capturas:
		return
	await _frames(6)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var dir := OS.get_environment("HOME") \
		+ "/workspace/godot/cabana-nova-producao-capturas"
	DirAccess.make_dir_recursive_absolute(dir)
	var err := img.save_png(dir + "/" + nome + ".png")
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " ", img.get_size())


func _de_pe(nino: Node3D) -> void:
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	nino.set("_sleeping", false)
	nino.set("_lie_amount", 0.0)
	nino.rotation = Vector3.ZERO


func _contar_colisores(no: Node) -> int:
	var total := 1 if no is CollisionShape3D else 0
	for filho in no.get_children():
		total += _contar_colisores(filho)
	return total


func _stats(raiz: Node) -> Dictionary:
	var tris := 0
	var nos := 0
	var caixa := AABB()
	var primeiro := true
	var celulas := {}
	var uv_fora := 0
	for grupo in ["CabanaEstatica", "CabanaFrente", "CabanaLateral",
			"CabanaTelhado"]:
		var mi: MeshInstance3D = raiz.get_node_or_null(grupo)
		if mi == null or mi.mesh == null:
			continue
		nos += 1
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		tris += verts.size() / 3
		for i in verts.size():
			if primeiro:
				caixa = AABB(verts[i], Vector3.ZERO)
				primeiro = false
			else:
				caixa = caixa.expand(verts[i])
			var uv := uvs[i]
			if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
				uv_fora += 1
			var px := uv * Vector2(2304.0, 1728.0)
			var cel := Vector2i(mini(3, int(px.x / 576.0)),
				mini(2, int(px.y / 576.0)))
			var f := Vector2((px.x - float(cel.x) * 576.0 - 32.0) / 512.0,
				(px.y - float(cel.y) * 576.0 - 32.0) / 512.0)
			if f.x < -0.07 or f.x > 1.07 or f.y < -0.07 or f.y > 1.07:
				uv_fora += 1
			if not celulas.has(cel):
				celulas[cel] = [0, f, f]
			var reg: Array = celulas[cel]
			reg[0] += 1
			reg[1] = Vector2(minf(reg[1].x, f.x), minf(reg[1].y, f.y))
			reg[2] = Vector2(maxf(reg[2].x, f.x), maxf(reg[2].y, f.y))
	return {"tris": tris, "nos": nos, "caixa": caixa,
		"celulas": celulas, "uv_fora": uv_fora}


func _run() -> void:
	_capturas = "--capturas" in OS.get_cmdline_user_args()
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
		"cena principal carregada")
	dia_noite.set_time_of_day(10.4)
	dia_noite.set_process(false)
	if clima != null:
		clima.debug_force_weather("limpo", 600.0)
		clima.set("_intensidade", 0.0)
		clima._aplicar_fatores(true)
	placement.set_process(false)
	cena.set_process(false)

	# Custo/pegada intactos na tabela de construcoes.
	var spec: Dictionary = placement.get_script() \
		.get_script_constant_map()["BUILD_DEFS"]["abrigo"]
	_ok(spec["cost"] == {"madeira": 6, "folhas": 4},
		"custo intacto 6 Madeira + 4 Folhas")
	_ok(spec["half"] == Vector2(2.38, 1.95), "pegada intacta 4,76 x 3,90")

	var cabana: Node3D = placement._build_solid("abrigo", Vector2i(8, 8), 0)
	await _frames(4)
	_ok(cabana != null, "nova cabana solida construida")
	var stats := _stats(cabana)
	var caixa: AABB = stats["caixa"]
	print("NOVA tris=", stats["tris"], " nos=", stats["nos"],
		" caixa=", caixa, " uv_fora=", stats["uv_fora"])
	_ok(stats["nos"] == 4, "4 nos que desenham")
	_ok(stats["tris"] < 6000, "custo razoavel (%d tris)" % stats["tris"])
	_ok(stats["uv_fora"] == 0, "nenhum UV fora do atlas")
	_ok(absf(caixa.position.x) <= 2.40
		and absf(caixa.position.x + caixa.size.x) <= 2.40,
		"largura dentro da pegada (x %.2f..%.2f)"
			% [caixa.position.x, caixa.position.x + caixa.size.x])
	_ok(caixa.position.y > 0.90 and caixa.position.y < 1.05,
		"base em contato com o terreno (y=%.2f)" % caixa.position.y)
	_ok(caixa.position.y + caixa.size.y < 4.85,
		"topo de uma agua abaixo de 4,85 m (y=%.2f)"
			% (caixa.position.y + caixa.size.y))

	# Destinos de textura do atlas do ZIP (grelha 4x3):
	# tabuas, topo, palha, porta, pedra, piso, pano, musgo,
	# viga, corda e fundo escuro presentes.
	var celulas: Dictionary = stats["celulas"]
	var nomes := {Vector2i(0, 0): "tabuas", Vector2i(1, 0): "topo",
		Vector2i(2, 0): "palha", Vector2i(3, 0): "porta",
		Vector2i(0, 1): "pedra", Vector2i(1, 1): "piso",
		Vector2i(2, 1): "pano", Vector2i(3, 1): "musgo",
		Vector2i(0, 2): "viga", Vector2i(1, 2): "corda",
		Vector2i(2, 2): "fundo"}
	for cel in nomes:
		_ok(celulas.has(cel) and celulas[cel][0] > 0,
			"destino " + nomes[cel] + " presente")
	if celulas.has(Vector2i(0, 0)):
		var reg: Array = celulas[Vector2i(0, 0)]
		print("TABUAS verts=", reg[0], " u=", reg[1].x, "..", reg[2].x,
			" v=", reg[1].y, "..", reg[2].y)
		_ok(reg[2].x - reg[1].x > 0.9, "UV das tabuas cobre a celula em U")
		_ok(reg[2].y - reg[1].y > 0.8,
			"UV das tabuas cobre faixas da celula em V (sem colapso)")

	for cel in celulas:
		var reg2: Array = celulas[cel]
		print("DESTINO ", cel, " verts=", reg2[0],
			" u=", snappedf(reg2[1].x, 0.001), "..",
			snappedf(reg2[2].x, 0.001), " v=",
			snappedf(reg2[1].y, 0.001), "..",
			snappedf(reg2[2].y, 0.001))
	_ok(not celulas.has(Vector2i(3, 2)),
		"celula livre do atlas sem uso")
	# Cor media dos vertices da lateral leste (+x) vs frente (+z)
	# e vertices com tom de corda.
	var soma_lat := 0.0
	var n_lat := 0
	var soma_fre := 0.0
	var n_fre := 0
	var verts_corda := 0
	for grupo in ["CabanaEstatica", "CabanaFrente", "CabanaLateral",
			"CabanaTelhado"]:
		var mi2: MeshInstance3D = cabana.get_node_or_null(grupo)
		var arr2: Array = mi2.mesh.surface_get_arrays(0)
		var nor2: PackedVector3Array = arr2[Mesh.ARRAY_NORMAL]
		var cor2: PackedColorArray = arr2[Mesh.ARRAY_COLOR]
		for i in nor2.size():
			if grupo == "CabanaLateral" and nor2[i].x > 0.9:
				soma_lat += cor2[i].get_luminance()
				n_lat += 1
			if grupo == "CabanaFrente" and nor2[i].z > 0.9:
				soma_fre += cor2[i].get_luminance()
				n_fre += 1
			if cor2[i].r > 0.98 and cor2[i].g > 0.90 \
					and cor2[i].g < 0.98 and cor2[i].b > 0.65 \
					and cor2[i].b < 0.80:
				verts_corda += 1
	var lum_lat := soma_lat / maxf(1.0, float(n_lat))
	var lum_fre := soma_fre / maxf(1.0, float(n_fre))
	print("LUM_VERTICE lateral=", snappedf(lum_lat, 0.001),
		" frente=", snappedf(lum_fre, 0.001),
		" verts_corda=", verts_corda)
	var mat_lat := (cabana.get_node("CabanaLateral") as MeshInstance3D) \
		.material_override as ShaderMaterial
	var mat_fre := (cabana.get_node("CabanaFrente") as MeshInstance3D) \
		.material_override as ShaderMaterial
	var tinta_lat: Vector3 = mat_lat.get_shader_parameter("tinta")
	var tinta_fre: Vector3 = mat_fre.get_shader_parameter("tinta")
	print("TINTA lateral=", tinta_lat, " frente=", tinta_fre)
	_ok(tinta_lat.length() > tinta_fre.length() * 1.10,
		"lateral leste clareada na tinta vs frente")
	# Metodos de textura: UV2 destino/modo, AO em COLOR.a,
	# atlas com mipmaps (o filtro anisotropico pede-os).
	var destinos := {}
	var modos := {}
	var ao_min := 1.0
	var ao_max := 0.0
	var uv2_fora := 0
	for grupo in ["CabanaEstatica", "CabanaFrente", "CabanaLateral",
			"CabanaTelhado"]:
		var mi3: MeshInstance3D = cabana.get_node_or_null(grupo)
		var arr3: Array = mi3.mesh.surface_get_arrays(0)
		var uv2: PackedVector2Array = arr3[Mesh.ARRAY_TEX_UV2]
		var cor3: PackedColorArray = arr3[Mesh.ARRAY_COLOR]
		for i in uv2.size():
			var d := int(round(uv2[i].x))
			destinos[d] = int(destinos.get(d, 0)) + 1
			var chave_modo := str(d) + ":" + str(int(round(uv2[i].y)))
			modos[chave_modo] = int(modos.get(chave_modo, 0)) + 1
			if uv2[i].x < -0.01 or uv2[i].x > 10.01 \
					or (uv2[i].y > 0.01 and uv2[i].y < 0.99):
				uv2_fora += 1
			ao_min = minf(ao_min, cor3[i].a)
			ao_max = maxf(ao_max, cor3[i].a)
	print("UV2 destinos=", destinos, " modos=", modos,
		" AO=", snappedf(ao_min, 0.001), "..",
		snappedf(ao_max, 0.001))
	_ok(uv2_fora == 0, "UV2 destino/modo validos em todos os vertices")
	for d in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]:
		_ok(int(destinos.get(d, 0)) > 0,
			"UV2 destino %d presente" % d)
	_ok(int(modos.get("4:1", 0)) > 0 and int(modos.get("7:1", 0)) > 0
		and int(modos.get("10:1", 0)) > 0
		and int(modos.get("8:1", 0)) == 0,
		"triplanar so pedra/musgo/fundo")
	_ok(int(modos.get("0:1", 0)) == 0 and int(modos.get("2:1", 0)) == 0
		and int(modos.get("6:1", 0)) == 0,
		"direcionais tabuas/palha/pano sem triplanar")
	_ok(ao_min < 0.85 and ao_max > 0.95,
		"AO por vertice varia (%.3f..%.3f)" % [ao_min, ao_max])
	var atlas: Texture2D = mat_fre.get_shader_parameter("atlas")
	var img_atlas := atlas.get_image()
	print("ATLAS tamanho=", img_atlas.get_size(),
		" mipmaps=", img_atlas.has_mipmaps(),
		" formato=", img_atlas.get_format())
	_ok(img_atlas.has_mipmaps(),
		"atlas importado com mipmaps para o filtro anisotropico")
	_ok(img_atlas.get_size() == Vector2i(2304, 1728),
		"atlas do ZIP 2304x1728 (4x3, conteudo 512, margem 32)")
	_ok(absf(lum_lat - lum_fre) < 0.08,
		"cor de vertice lateral/frente equivalente (sem lavar)")
	_ok(int(destinos.get(9, 0)) > 200,
		"corda em tiras presente (%d verts)" % int(destinos.get(9, 0)))

	# Colisores, vao da porta, fantasma e fade.
	var colisores := _contar_colisores(cabana)
	print("COLISORES ", colisores)
	_ok(colisores >= 13, "colisores presentes (%d)" % colisores)
	var porta_livre := true
	for filho in cabana.get_children():
		if filho is CollisionShape3D:
			var forma := (filho as CollisionShape3D).shape as BoxShape3D
			var c: Vector3 = (filho as CollisionShape3D).position
			var s: Vector3 = forma.size
			var sobrepoe := absf(c.x - 0.35) < (s.x + 1.0) * 0.5 \
				and absf(c.y - 2.40) < (s.y + 2.60) * 0.5 \
				and absf(c.z - 1.55) < (s.z + 0.30) * 0.5
			if sobrepoe:
				porta_livre = false
				print("COLISOR NA PORTA ", c, " ", s)
	_ok(porta_livre, "vao da porta livre de colisores")
	var fantasma := Node3D.new()
	cena.add_child(fantasma)
	var mat_fantasma := StandardMaterial3D.new()
	var fade_fantasma: Array = Cabana.construir(fantasma, mat_fantasma)
	await _frames(2)
	_ok(_stats(fantasma)["tris"] == stats["tris"],
		"fantasma com a mesma geometria")
	_ok(_contar_colisores(fantasma) == 0, "fantasma sem colisores")
	_ok(fade_fantasma.is_empty(), "fantasma sem materiais de fade")
	fantasma.queue_free()
	await _frames(2)
	# Correcao 2026-12-18: fora do fade os 4 grupos usam a
	# variante OPACA (shader sem escrita de ALPHA); com
	# ALPHA sempre escrito o piso pintava sobre a parede.
	for grupo in ["CabanaEstatica", "CabanaFrente",
			"CabanaLateral", "CabanaTelhado"]:
		var mi: MeshInstance3D = cabana.get_node_or_null(grupo)
		var m := mi.material_override as ShaderMaterial
		_ok(m != null and m.shader != null
			and not m.shader.code.contains("ALPHA ="),
			grupo + " opaco fora do fade (sem ALPHA)")

	# Cama dentro, encostada aos fundos.
	var cama: Node3D = placement._build_solid("cama", Vector2i(8, 7),
		0, Vector2(8.0, 7.1))
	await _frames(3)
	_ok(cama != null, "cama de folhas construida dentro")
	# Cama alinhada ao topo do piso (corpo + 1,02), nao
	# 0,02 abaixo dele (correcao 2026-12-18).
	var piso_topo: float = cabana.position.y + 1.02
	print("CAMA y=", cama.position.y, " piso_topo=", piso_topo)
	_ok(absf(cama.position.y - piso_topo) < 0.01,
		"cama assenta no topo do piso da cabana")

	# Capturas: rotacoes de dia, frente perto, noite, chuva,
	# interior com fade (cama + Nino).
	camera.size = 9.5
	nino.position = Vector3(11.3, 1.0, 10.6)
	_de_pe(nino)
	for rot in [0, 90, 180, 270]:
		cabana.rotation.y = deg_to_rad(rot)
		camera.position = Vector3(8.0, 2.6, 8.0) + Vector3(10.0, 14.14, 10.0)
		await _frames(16)
		await _captura("nova-rot" + str(rot))
	cabana.rotation.y = 0.0
	camera.size = 7.0
	await _frames(12)
	await _captura("nova-frente-perto")
	camera.size = 4.6
	await _frames(12)
	await _captura("nova-remendos-perto")
	camera.size = 9.5
	dia_noite.set_time_of_day(22.0)
	await _frames(16)
	await _captura("nova-noite")
	dia_noite.set_time_of_day(10.4)
	if clima != null:
		clima.debug_force_weather("tempestade", 600.0)
		clima.set("_intensidade", 1.0)
		clima._aplicar_fatores(true)
	await _frames(20)
	await _captura("nova-chuva")
	if clima != null:
		clima.debug_force_weather("limpo", 600.0)
		clima.set("_intensidade", 0.0)
		clima._aplicar_fatores(true)
	# Fade so com o Nino no INTERIOR (correcao 2026-12-18):
	# no toldo (z local 1,75, fora da parede) nao desvanece
	# e os grupos ficam opacos; dentro, frente/lateral/
	# telhado trocam para o shader com alfa 0,10; ao sair,
	# voltam a opacos.
	camera.size = 9.5
	nino.position = Vector3(7.2, cabana.position.y + 1.0, 9.75)
	_de_pe(nino)
	for i in 40:
		cena._update_roof_fade(0.1)
	var toldo_opaco := true
	for grupo in ["CabanaFrente", "CabanaLateral", "CabanaTelhado"]:
		var mi_t: MeshInstance3D = cabana.get_node_or_null(grupo)
		var m_t := mi_t.material_override as ShaderMaterial
		if m_t == null or m_t.shader.code.contains("ALPHA ="):
			toldo_opaco = false
	_ok(toldo_opaco, "Nino no toldo nao dispara fade (opaco)")
	await _frames(8)
	await _captura("nova-toldo-sem-fade")
	nino.position = Vector3(8.0, cabana.position.y + 1.0, 8.5)
	_de_pe(nino)
	for i in 40:
		cena._update_roof_fade(0.1)
	var dentro_fade := true
	for grupo in ["CabanaFrente", "CabanaLateral", "CabanaTelhado"]:
		var mi_d: MeshInstance3D = cabana.get_node_or_null(grupo)
		var m_d := mi_d.material_override as ShaderMaterial
		if m_d == null or not m_d.shader.code.contains("ALPHA =") \
				or float(m_d.get_shader_parameter("alfa")) > 0.11:
			dentro_fade = false
	_ok(dentro_fade, "Nino dentro: fade alfa 0,10 nos 3 grupos")
	var mi_e: MeshInstance3D = cabana.get_node_or_null("CabanaEstatica")
	_ok(not (mi_e.material_override as ShaderMaterial) \
			.shader.code.contains("ALPHA ="),
		"estatica continua opaca com Nino dentro")
	await _frames(8)
	await _captura("nova-interior-fade")
	_ok(true, "interior com cama e fade capturado")
	nino.position = Vector3(11.3, cabana.position.y + 1.0, 10.6)
	for i in 40:
		cena._update_roof_fade(0.1)
	var voltou_opaco := true
	for grupo in ["CabanaFrente", "CabanaLateral", "CabanaTelhado"]:
		var mi_f: MeshInstance3D = cabana.get_node_or_null(grupo)
		var m_f := mi_f.material_override as ShaderMaterial
		if m_f == null or m_f.shader.code.contains("ALPHA ="):
			voltou_opaco = false
	_ok(voltou_opaco, "Nino fora: grupos voltam a opacos")

	print("DRAW_CALLS frame=",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" primitivas=",
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	print("AUDITORIA_CABANA_NOVA checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
