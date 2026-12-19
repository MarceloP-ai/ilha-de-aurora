extends SceneTree
## Auditoria de producao da ponte em arco de madeira na
## posicao corrigida (2026-12-19), junto da cerca das
## ruinas: posicao perpendicular ao canal, encontros
## secos, agua sob a coroa, lobo pela formula do arco,
## area reservada, travessia real nos dois sentidos e
## capturas dia/noite na camara do jogo.

const Terreno := preload("res://scripts/terreno_migracao.gd")
const CENTRO := Terreno.PONTE_CENTRO
const EIXO := Terreno.PONTE_EIXO
const LATERAL := Terreno.PONTE_LATERAL
const MEIO_VAO := Terreno.PONTE_MEIO_VAO
const LARGURA := Terreno.PONTE_LARGURA

var _checks := 0
var _erros := 0
var _cena: Node
var _nino: CharacterBody3D
var _camera: Camera3D
var _pior_angulo := 0.0
var _tris := 0
var _nos := 0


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


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _deck_y(s: float) -> float:
	return Terreno.altura_ponte(CENTRO + EIXO * s)


func _deck_angulo(s: float) -> float:
	var d := (_deck_y(s + 0.05) - _deck_y(s - 0.05)) / 0.1
	return atan(d)


func _ponto(s: float, lateral: float, y: float) -> Vector3:
	var p: Vector2 = CENTRO + EIXO * s + LATERAL * lateral
	return Vector3(p.x, y, p.y)


func _basis_ponte(s: float) -> Basis:
	var x_axis := Vector3(LATERAL.x, 0.0, LATERAL.y)
	var z_axis := Vector3(-EIXO.x, 0.0, -EIXO.y)
	var y_axis := z_axis.cross(x_axis).normalized()
	var yaw := Basis(x_axis, y_axis, z_axis)
	return Basis(x_axis, _deck_angulo(s)) * yaw


func _basis_plana() -> Basis:
	var x_axis := Vector3(LATERAL.x, 0.0, LATERAL.y)
	var z_axis := Vector3(-EIXO.x, 0.0, -EIXO.y)
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)


func _captura(nome: String) -> void:
	await _frames(10)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pasta := OS.get_environment("HOME") \
		+ "/workspace/godot/ponte-arco-producao-capturas"
	DirAccess.make_dir_recursive_absolute(pasta)
	_ok(img.save_png(pasta + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", nome, " nino=", _nino.global_position)


func _esconder_hud(no: Node) -> void:
	if no is CanvasLayer:
		(no as CanvasLayer).visible = false
	for filho in no.get_children():
		_esconder_hud(filho)


func _local_ponte(p: Vector2) -> Vector2:
	var d := p - CENTRO
	return Vector2(d.dot(EIXO), d.dot(LATERAL))


func _na_ponte_corrigida(p: Vector2) -> bool:
	var local := _local_ponte(p)
	return absf(local.x) <= MEIO_VAO + 0.45 \
		and absf(local.y) <= LARGURA * 0.5 - 0.15


func _altura_lobo_corrigida(p: Vector2) -> float:
	var h := Terreno.altura(p.x, p.y)
	if _na_ponte_corrigida(p):
		h = maxf(h, _deck_y(clampf(_local_ponte(p).x,
			-MEIO_VAO, MEIO_VAO)))
	return h


func _auditar_posicao_e_lobo() -> void:
	var tangente := Vector2(0.426, 1.0).normalized()
	_ok(absf(EIXO.dot(tangente)) < 0.01,
		"eixo perpendicular a tangente do canal")
	_ok(absf(CENTRO.x - Terreno.centro_canal(CENTRO.y)) < 0.02,
		"coroa centrada no canal")
	for sinal in [-1.0, 1.0]:
		var encontro: Vector2 = CENTRO + EIXO * sinal * MEIO_VAO
		var dx: float = encontro.x - Terreno.centro_canal(encontro.y)
		var h := Terreno.altura(encontro.x, encontro.y)
		print("ENCONTRO sinal=", sinal, " p=", encontro,
			" dx_canal=", dx, " h=", h)
		_ok(absf(dx) > 3.0, "encontro fora da agua sinal " + str(sinal))
		_ok(h > Terreno.nivel_agua(encontro.y) + 0.25,
			"encontro em margem seca sinal " + str(sinal))
		_ok(absf(h - _deck_y(sinal * MEIO_VAO)) < 0.05,
			"encontro nivelado com tabuleiro sinal " + str(sinal))
	# Lobo: altura pela formula do arco no retangulo rodado,
	# nunca pela altura fixa antiga nem fora das guardas.
	var lobo_ok := true
	for s in [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]:
		for lat in [-1.2, 0.0, 1.2]:
			var p: Vector2 = CENTRO + EIXO * s + LATERAL * lat
			if not _na_ponte_corrigida(p) \
					or _altura_lobo_corrigida(p) < _deck_y(s) - 0.01:
				lobo_ok = false
	_ok(lobo_ok, "lobo segue arco dentro das guardas")
	_ok(not _na_ponte_corrigida(CENTRO + LATERAL * 1.8),
		"lobo fora da guarda nao flutua sobre agua")
	_ok(Terreno.altura(CENTRO.x, CENTRO.y) \
		< Terreno.nivel_agua(CENTRO.y) - 0.05,
		"agua a passar sob a coroa")
	_ok(not Terreno.area_construivel(CENTRO, Vector2(1, 1)),
		"pegada da ponte reservada a construcoes")
	_ok(not Terreno.area_construivel(
		CENTRO - EIXO * 4.2, Vector2(0.8, 0.8)),
		"encontro oeste reservado")
	_ok(not Terreno.area_construivel(
		CENTRO + EIXO * 4.2, Vector2(0.8, 0.8)),
		"encontro leste reservado")
	var ponte := _cena.find_child("PonteArco", true, false)
	_ok(ponte != null, "PonteArco presente na producao")
	var tris := 0
	var nos := 0
	if ponte != null:
		for no in ponte.find_children("*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			nos += 1
			for sup in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(sup)
				tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("PONTE tris=", tris, " nos_desenho=", nos)
	_ok(nos == 3, "ponte fundida em 3 nos")
	_ok(tris > 1200 and tris < 2200, "triangulos da ponte no orcamento")
	_ok(_cena.find_child("TabuaPonte0", true, false) == null,
		"ponte plana antiga ausente")
	# BFS de rota do lobo sobre terreno seco + ponte corrigida.
	var inicio := Vector2i(2, 11) # (1,0; 5,5) em grelha 0,5 m
	var alvo := Vector2i(16, 4) # (8,0; 2,0)
	var fila: Array[Vector2i] = [inicio]
	var vistos := {inicio: true}
	var anterior := {}
	var chegou := false
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if atual == alvo:
			chegou = true
			break
		for passo in [Vector2i(1,0), Vector2i(-1,0),
				Vector2i(0,1), Vector2i(0,-1),
				Vector2i(1,1), Vector2i(1,-1),
				Vector2i(-1,1), Vector2i(-1,-1)]:
			var prox: Vector2i = atual + passo
			if vistos.has(prox) or prox.x < 0 or prox.x > 22 \
					or prox.y < 0 or prox.y > 20:
				continue
			var p := Vector2(float(prox.x) * 0.5,
				-1.0 + float(prox.y) * 0.5)
			var andavel := _na_ponte_corrigida(p) \
				or (Terreno.altura(p.x, p.y) >= 0.88 \
				and Terreno.declive(p.x, p.y) <= 0.62)
			if andavel:
				vistos[prox] = true
				anterior[prox] = atual
				fila.append(prox)
	_ok(chegou, "rota BFS do lobo atravessa pela ponte corrigida")
	if chegou:
		var cruza_coroa := false
		var cursor := alvo
		while anterior.has(cursor):
			var p := Vector2(float(cursor.x) * 0.5,
				-1.0 + float(cursor.y) * 0.5)
			var local := _local_ponte(p)
			if absf(local.x) <= 0.75 and absf(local.y) <= 1.45:
				cruza_coroa = true
			cursor = anterior[cursor]
		_ok(cruza_coroa, "rota do lobo passa pela coroa")


# ---------- caminhada real ----------

func _soltar() -> void:
	for acao in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(acao)


func _andar_ate(alvo: Vector2, rotulo: String) -> bool:
	var limite := 360
	var quadros := 0
	while quadros < limite:
		var delta := Vector3(alvo.x - _nino.global_position.x, 0.0,
			alvo.y - _nino.global_position.z)
		if delta.length() <= 0.45:
			break
		var dir := delta.normalized()
		_soltar()
		if dir.x < -0.02:
			Input.action_press("move_left", -dir.x)
		if dir.x > 0.02:
			Input.action_press("move_right", dir.x)
		if dir.z < -0.02:
			Input.action_press("move_up", -dir.z)
		if dir.z > 0.02:
			Input.action_press("move_down", dir.z)
		await physics_frame
		quadros += 1
		if _nino.is_on_floor():
			var ang := rad_to_deg(acos(clampf(
				_nino.get_floor_normal().dot(Vector3.UP), -1.0, 1.0)))
			_pior_angulo = maxf(_pior_angulo, ang)
	_soltar()
	var fim := _nino.global_position
	var chegou := Vector2(fim.x, fim.z).distance_to(alvo) <= 0.45
	print("TRECHO ", rotulo, " fim=", fim, " quadros=", quadros,
		" chao=", _nino.is_on_floor())
	_ok(chegou, "andar sem salto: " + rotulo)
	return chegou


func _camara_jogo() -> void:
	_cena.set_process(false)
	var alvo := Vector3(CENTRO.x, 1.35, CENTRO.y)
	_camera.position = alvo + Vector3(10.0, 14.14, 10.0)
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = 12.5


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = 3.0
	root.size = Vector2i(1280, 720)
	_cena = load("res://scenes/main.tscn").instantiate()
	root.add_child(_cena)
	await _frames(20)
	_nino = _cena.get_node("Nino")
	_camera = _cena.get_node("Camera3D")
	_esconder_hud(_cena)
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	_auditar_posicao_e_lobo()
	_nino.global_position = _ponto(0.0, 0.0, _deck_y(0.0) + 0.35)
	_nino.velocity = Vector3.ZERO
	await _fisica(30)
	_camara_jogo()
	await _captura("01-ponte-corrigida-dia.png")
	_cena.set_process(true)
	var oeste := CENTRO - EIXO * 4.4
	var encontro_oeste := CENTRO - EIXO * MEIO_VAO
	var encontro_leste := CENTRO + EIXO * MEIO_VAO
	_nino.global_position = Vector3(oeste.x,
		Terreno.altura(oeste.x, oeste.y) + 0.4, oeste.y)
	_nino.velocity = Vector3.ZERO
	await _fisica(30)
	await _andar_ate(encontro_oeste, "aproximacao margem oeste")
	await _andar_ate(CENTRO, "margem oeste -> coroa")
	await _captura("02-nino-coroa.png")
	await _andar_ate(encontro_leste, "coroa -> margem leste")
	await _andar_ate(Vector2(7.6, 0.6), "encosta leste -> caminho")
	await _andar_ate(Vector2(7.8, -0.8), "caminho -> rota obelisco")
	await _andar_ate(Vector2(7.6, 0.6), "regresso encosta leste")
	await _andar_ate(encontro_leste, "regresso margem leste")
	await _andar_ate(oeste, "regresso margem oeste")
	print("PIOR_ANGULO_CHAO=", _pior_angulo)
	_ok(_pior_angulo < 30.0, "inclinacao do arco abaixo de 30 graus")
	_ok(absf(rad_to_deg(_deck_angulo(-MEIO_VAO))) < 20.0,
		"inclinacao analitica maxima abaixo de 20 graus")
	var dn: Node = _cena.get("_day_night")
	if dn != null and dn.has_method("set_time_of_day"):
		dn.call("set_time_of_day", 22.0)
	_nino.global_position = _ponto(0.0, 0.0, _deck_y(0.0) + 0.35)
	_nino.velocity = Vector3.ZERO
	await _fisica(30)
	_camara_jogo()
	await _captura("03-ponte-corrigida-noite.png")
	print("AUDITORIA PONTE ARCO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
