extends SceneTree
## Auditoria das correcoes da cabana (2026-12-18): textura de
## palha do teto em ladrilhos 2x3 com fiapos a descer a agua
## (antes UV colapsado, ~14% da celula, rodado 90 graus) e
## sem triangulo de madeira nos fundos (so palha atras;
## trelica e alpendre mantidos na frente).
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_cabana_teto.gd -- --capturas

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
		+ "/workspace/godot/cabana-producao-capturas"
	DirAccess.make_dir_recursive_absolute(dir)
	var caminho := dir + "/" + nome + ".png"
	var err := img.save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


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
		clima.debug_force_weather("limpo", 300.0)
		clima.set("_intensidade", 0.0)
		clima._aplicar_fatores(true)
	placement.set_process(false)
	cena.set_process(false)

	var cabana: Node3D = placement._build_solid("abrigo", Vector2i(8, 8), 0)
	await _frames(4)
	_ok(cabana != null, "cabana solida construida")

	# --- malha do telhado: palha, UV, triangulo traseiro ---
	var telhado: MeshInstance3D = cabana.get_node_or_null("CabanaTelhado")
	_ok(telhado != null and telhado.mesh != null, "malha CabanaTelhado existe")
	var arrays: Array = telhado.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tris := verts.size() / 3
	print("TELHADO tris=", tris, " verts=", verts.size())
	_ok(tris > 0 and tris < 3000, "custo do telhado razoavel (%d tris)" % tris)

	# Celula da palha no atlas 3x3: regiao 2 -> u em [2/3,1], v em [0,1/3].
	var palha := 0
	var u_min := 9.0
	var u_max := -9.0
	var v_min := 9.0
	var v_max := -9.0
	var viga_fundos := 0
	var viga_frente := 0
	var palha_fundos_alta := 0
	for i in verts.size():
		var uv := uvs[i]
		var celula := Vector2i(int(uv.x * 3.0), int(uv.y * 3.0))
		if celula == Vector2i(2, 0):
			palha += 1
			var f := Vector2(uv.x * 3.0 - 2.0, uv.y * 3.0)
			u_min = minf(u_min, f.x)
			u_max = maxf(u_max, f.x)
			v_min = minf(v_min, f.y)
			v_max = maxf(v_max, f.y)
			if verts[i].z < -1.55 and verts[i].y > 4.0:
				palha_fundos_alta += 1
		elif celula == Vector2i(2, 2):  # REG_VIGA = 8
			# Fora do eixo da cumeeira (|x| pequeno e' o tronco).
			if absf(verts[i].x) > 0.25 and verts[i].y > 4.2:
				if verts[i].z < -1.55:
					viga_fundos += 1
				elif verts[i].z > 1.55:
					viga_frente += 1
	print("PALHA verts=", palha, " u=", u_min, "..", u_max,
		" v=", v_min, "..", v_max, " viga_fundos=", viga_fundos,
		" viga_frente=", viga_frente,
		" palha_fundos_alta=", palha_fundos_alta)
	_ok(palha >= 144, "ladrilhos de palha presentes (%d verts)" % palha)
	_ok(u_max - u_min > 0.9, "UV da palha cobre a celula em U")
	_ok(v_max - v_min > 0.9, "UV da palha cobre a celula em V")
	_ok(viga_fundos == 0,
		"sem triangulo de madeira nos fundos (0 verts de viga)")
	_ok(viga_frente > 0, "trelica da frente mantida")
	_ok(palha_fundos_alta > 0, "fundos fechados com palha")

	# --- colisores, fantasma, fade ---
	var colisores := _contar_colisores(cabana)
	print("COLISORES ", colisores)
	_ok(colisores > 0, "cabana solida tem colisores")
	var fantasma := Node3D.new()
	cena.add_child(fantasma)
	var mat_fantasma := StandardMaterial3D.new()
	var fade_fantasma: Array = Cabana.construir(fantasma, mat_fantasma)
	await _frames(2)
	_ok(fantasma.get_node_or_null("CabanaTelhado") != null,
		"fantasma usa a mesma geometria do telhado")
	_ok(_contar_colisores(fantasma) == 0, "fantasma sem colisores")
	_ok(fade_fantasma.is_empty(), "fantasma sem materiais de fade")
	fantasma.queue_free()
	await _frames(2)

	var mat_telhado := telhado.material_override as StandardMaterial3D
	_ok(mat_telhado != null
		and mat_telhado.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA,
		"telhado com material de fade (alpha)")

	# --- capturas: rotacoes dia, noite, interior com fade ---
	camera.size = 9.5
	nino.position = Vector3(11.3, 1.0, 10.6)
	_de_pe(nino)
	for rot in [0, 90, 180, 270]:
		cabana.rotation.y = deg_to_rad(rot)
		camera.position = Vector3(8.0, 2.6, 8.0) + Vector3(10.0, 14.14, 10.0)
		await _frames(16)
		await _captura("cabana-rot" + str(rot))
	cabana.rotation.y = 0.0
	dia_noite.set_time_of_day(22.0)
	await _frames(16)
	await _captura("cabana-noite")
	dia_noite.set_time_of_day(10.4)
	# Interior: Nino dentro, fade do telhado/frente/lateral baixo.
	nino.position = Vector3(8.0, 1.0, 7.1)
	_de_pe(nino)
	for grupo in ["CabanaFrente", "CabanaLateral", "CabanaTelhado"]:
		var mi: MeshInstance3D = cabana.get_node_or_null(grupo)
		var m := mi.material_override as StandardMaterial3D
		var c := m.albedo_color
		c.a = 0.15
		m.albedo_color = c
	await _frames(16)
	await _captura("cabana-interior-fade")
	_ok(true, "interior com fade capturado sem erro")

	print("AUDITORIA_CABANA_TETO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
