extends SceneTree
## Auditoria da missão do viking em produção (2026-12-16):
## ausente nos dias 1-4 e chegada na manhã do dia 5 com
## aviso, barco na praia sul sem sobrepor destroços/rota/recursos,
## diálogo, 3 entregas com custos exatos e sem desconto
## quando falta, estágios visíveis, recompensa equipável
## na Mochila com visual no Nino, proteção ao frio, save
## antigo sem a missão e colisores. Capturas com
## -- --capturas.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_missao_viking.gd -- --capturas

const PASTA := "/workspace/godot/ilha-de-aurora-missao-viking"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Barco := preload("res://scripts/barco_viking_modelo.gd")
const Missao := preload("res://scripts/missao_viking.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _missao: Node
var _recursos: Node
var _inventario: Node
var _calor: Node
var _clima: Node
var _dia_noite: Node
var _nino: Node3D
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
	var dir := OS.get_environment("HOME") + PASTA
	DirAccess.make_dir_recursive_absolute(dir)
	var img := root.get_texture().get_image()
	_ok(img.save_png(dir + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", dir, "/", nome)


func _cam(alvo: Vector3, dist := 15.0) -> void:
	_camera.position = alvo + Vector3(dist * 0.62, dist * 0.88,
		dist * 0.62)
	_camera.look_at(alvo, Vector3.UP)


func _tris(no: Node) -> int:
	var total := 0
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				total += ((idx as PackedInt32Array).size()
					if idx != null
					and (idx as PackedInt32Array).size() > 0
					else verts.size()) / 3
	for filho in no.get_children():
		total += _tris(filho)
	return total


func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _dentro_tri(p: Vector2, a: Vector2, b: Vector2,
		c: Vector2) -> bool:
	var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	if absf(d) < 0.00001:
		return false
	var u := ((b.y - c.y) * (p.x - c.x)
		+ (c.x - b.x) * (p.y - c.y)) / d
	var v := ((c.y - a.y) * (p.x - c.x)
		+ (a.x - c.x) * (p.y - c.y)) / d
	return u >= 0.0 and v >= 0.0 and u + v <= 1.0


func _coletar_tris(no: Node, tris: Array) -> void:
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		var mi := no as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx_var: Variant = arr[Mesh.ARRAY_INDEX]
			var idx: PackedInt32Array = idx_var \
				if idx_var != null else PackedInt32Array()
			var n := idx.size() if idx.size() > 0 else verts.size()
			for i in range(0, n, 3):
				var tri: Array = []
				for k in 3:
					var vi := idx[i + k] if idx.size() > 0 else i + k
					tri.append(mi.global_transform * verts[vi])
				if minf(tri[0].y, minf(tri[1].y, tri[2].y)) < 4.4:
					tris.append(tri)
	for filho in no.get_children():
		_coletar_tris(filho, tris)


## Distância mínima (XZ) da rota amostrada à geometria e
## aos colisores do barco num estágio. A rota antiga ao
## sul dava 0,0 (atravessava remos/caixa/casco).
func _folga_rota(estagio: int) -> float:
	var pai := Node3D.new()
	root.add_child(pai)
	var pos := Vector3(Missao.BARCO_POS.x,
		Terreno.altura(Missao.BARCO_POS.x, Missao.BARCO_POS.y),
		Missao.BARCO_POS.y)
	var barco := Barco.construir(pai, pos, estagio)
	barco.rotation.y = Missao.BARCO_ROT
	# Sem esperar um frame, os global_transform das metades
	# partidas ainda não refletem a rotação do barco.
	await process_frame
	var tris: Array = []
	_coletar_tris(barco, tris)
	var colisores: Array = []
	for filho in barco.get_children():
		if filho is StaticBody3D:
			colisores.append(filho)
	var dmin := 99.0
	for i in 81:
		var p: Vector2 = Missao.PATRULHA[0].lerp(
			Missao.PATRULHA[1], float(i) / 80.0)
		for tri in tris:
			var a := Vector2(tri[0].x, tri[0].z)
			var b := Vector2(tri[1].x, tri[1].z)
			var c := Vector2(tri[2].x, tri[2].z)
			var d := 0.0 if _dentro_tri(p, a, b, c) else minf(
				_dist_seg(p, a, b),
				minf(_dist_seg(p, b, c), _dist_seg(p, c, a)))
			if d < dmin:
				dmin = d
		for corpo in colisores:
			var forma := (corpo as StaticBody3D).get_child(0) \
				as CollisionShape3D
			var local: Vector3 = forma.global_transform.affine_inverse() \
				* Vector3(p.x, pos.y + 1.0, p.y)
			var metade: Vector3 = (forma.shape as BoxShape3D).size * 0.5
			var dx := maxf(absf(local.x) - metade.x, 0.0)
			var dz := maxf(absf(local.z) - metade.z, 0.0)
			var dc := Vector2(dx, dz).length()
			if dc < dmin:
				dmin = dc
	pai.queue_free()
	return dmin


func _inv() -> Dictionary:
	return _recursos.get_inventory()


func _run() -> void:
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(25)
	_camera = _main.get_node("Camera3D")
	_missao = _main.get_node_or_null("MissaoViking")
	_recursos = _main.get_node("Recursos")
	_inventario = _main.get_node("Inventario")
	_calor = _main.get_node("CalorNoite")
	_clima = _main.get_node("Clima")
	_dia_noite = _main.get_node("CicloDiaNoite")
	_nino = _main.get_node("Nino")
	_ok(_missao != null, "missao do viking na cena")
	_main.set_process(false)
	(_main.get_node("CicloDiaNoite") as Node).set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	_missao.set_process(false)
	# Dias 1-4: sem barco, viking, colisores ou objetivo.
	# A área continua reservada para nada ficar sob o barco.
	_ok(_clima.get_dia() == 0 and not _missao.chegou(),
		"dia 1 sem chegada do viking")
	_ok(_missao.get_node_or_null("BarcoViking") == null
		and _missao.get_node_or_null("Viking") == null,
		"dias 1-4 sem barco nem viking")
	_ok(_missao.texto_objetivo() == ""
		and not _main.get_node("CanvasLayer/ObjetivoViking").visible,
		"sem objetivo do viking antes do dia 5")
	_nino.position = Vector3(Missao.PATRULHA[0].x,
		Terreno.altura(Missao.PATRULHA[0].x,
			Missao.PATRULHA[0].y), Missao.PATRULHA[0].y)
	_ok(_missao.contexto_interacao().is_empty()
		and not _missao.abrir_dialogo(),
		"sem interacao com viking ausente")
	_ok(not Terreno.area_construivel(Missao.BARCO_POS,
		Vector2(2, 2)),
		"area reservada antes da chegada")
	var recursos_fora_antes := true
	for n in _recursos._nodes:
		var pos_antes: Vector3 = n["pos"]
		if pos_antes.x > 8.0 and pos_antes.x < 21.0 \
				and pos_antes.z > 15.0:
			recursos_fora_antes = false
	_ok(recursos_fora_antes,
		"sem recursos na area antes da chegada")
	for dia in [1, 2, 3]:
		_clima.debug_set_dia(dia)
		_missao._process(0.016)
		_ok(not _missao.chegou()
			and _missao.get_node_or_null("BarcoViking") == null,
			"dia %d ainda sem viking" % (dia + 1))
	_cam(Vector3(Missao.BARCO_POS.x,
		Terreno.altura(Missao.BARCO_POS.x,
			Missao.BARCO_POS.y) + 1.2,
		Missao.BARCO_POS.y), 17.0)
	await _captura("dia4-praia-sem-viking.png")
	# Manhã do dia 5: o relógio cruza as 06:00 (como a
	# dormir com avanço rápido), o clima muda o dia e a
	# missão monta barco quebrado + patrulha + aviso.
	_clima.debug_set_dia(3)
	_nino.position = Vector3(Missao.BARCO_POS.x,
		Terreno.altura(Missao.BARCO_POS.x,
			Missao.BARCO_POS.y), Missao.BARCO_POS.y)
	_dia_noite.set_time_of_day(5.9)
	_clima._hora_anterior = 5.9
	_dia_noite._process(10.0)
	_clima._process(0.016)
	_ok(_clima.get_dia() == 4 and _dia_noite.get_hour() >= 6.0,
		"amanhecer do dia 5 no relogio e no clima")
	_missao._process(0.016)
	var aviso: Control = _main.get_node(
		"CanvasLayer/AvisoViking")
	var aviso_texto: Label = _main.get_node(
		"CanvasLayer/AvisoViking/TextoAvisoViking")
	_ok(_missao.chegou() and aviso.visible
		and aviso_texto.text == "Algo mudou na praia sul",
		"aviso simples na chegada do dia 5")
	_ok(_missao.texto_objetivo().contains("Falar com o viking"),
		"objetivo do viking so depois da chegada")
	_ok(_nino.position.z < 16.8,
		"Nino afastado do casco na chegada")
	await _captura("dia5-chegada-aviso.png")
	var barco: Node3D = _missao.get_node_or_null("BarcoViking")
	var viking: Node3D = _missao.get_node_or_null("Viking")
	_ok(barco != null and viking != null, "barco e viking presentes")
	_ok(_missao.get_estagio() == 0, "comeca quebrado (estagio 0)")
	_ok(barco.get_node_or_null("ColisorPopa") != null
		and barco.get_node_or_null("ColisorProa") != null,
		"colisores das metades partidas")
	var tris := _tris(barco) + _tris(viking)
	print("TRIS barco+viking=", tris)
	_ok(tris > 3000 and tris < 12000, "triangulos dentro do orcamento")
	# Local: praia sul, longe de destroços/spawn/rota/canal.
	var bp := Vector2(barco.position.x, barco.position.z)
	_ok(bp.distance_to(Vector2(-5, 18)) > 14.0,
		"longe dos destrocos do aviao")
	_ok(bp.distance_to(Vector2(-2.5, 19)) > 14.0, "longe do spawn")
	_ok(absf(bp.x - Terreno.centro_canal(bp.y)) > 8.0,
		"longe do canal")
	_ok(not Terreno.area_construivel(bp, Vector2(2, 2)),
		"area do barco reservada (sem construcao)")
	var recursos_fora := true
	for n in _recursos._nodes:
		var pos: Vector3 = n["pos"]
		if pos.x > 8.0 and pos.x < 21.0 and pos.z > 15.0:
			recursos_fora = false
	_ok(recursos_fora, "sem recursos dentro da area do barco")
	# Rotina: anda na faixa norte sem diálogo (o corpo é
	# de rotina_viking.gd; auditoria própria cobre o ciclo).
	_nino.position = Terreno.posicao_spawn()
	var rotina: Node = _missao.get_rotina()
	_ok(rotina != null, "rotina do viking montada no dia 5")
	rotina.set_process(false)
	rotina.forcar_estado("andar")
	var x0: float = viking.position.x
	for i in 30:
		rotina._process(0.1)
	print("PATRULHA x0=", x0, " x1=", viking.position.x)
	_ok(absf(viking.position.x - x0) > 0.2, "viking patrulha")
	_ok(viking.position.z > 16.2 and viking.position.z < 17.25,
		"patrulha ao norte do casco, sem atravessar o barco")
	# Folga da rota à geometria/colisores nos 4 estágios:
	# centro do viking a >0,45 m (meia profundidade 0,39 m
	# + margem; colisão fina medida na prévia da rotina).
	# A rota antiga ao sul dava 0,0.
	for estagio in 4:
		var folga: float = await _folga_rota(estagio)
		print("FOLGA rota estagio ", estagio, " = ", folga)
		_ok(folga > 0.45,
			"rota livre do barco no estagio %d" % estagio)
	# Capturas da patrulha: oeste, centro e leste (estágio 0).
	_cam(barco.position + Vector3(0, 1.2, 0), 17.0)
	for ponto in [[Missao.PATRULHA[0], "patrulha-oeste.png"],
			[Missao.PATRULHA[0].lerp(Missao.PATRULHA[1], 0.5),
				"patrulha-centro.png"],
			[Missao.PATRULHA[1], "patrulha-leste.png"]]:
		var pp: Vector2 = ponto[0]
		viking.position = Vector3(pp.x, Terreno.altura(pp.x, pp.y),
			pp.y)
		viking.rotation.y = PI * 0.5
		await _captura(ponto[1])
	# Diálogo junto ao viking, Nino vindo pelo norte.
	_nino.position = viking.position + Vector3(0, 0, -2.2)
	_nino.position.y = Terreno.altura(_nino.position.x,
		_nino.position.z)
	_ok(_missao.perto_do_viking(), "Nino perto do viking")
	_ok(_missao.abrir_dialogo(), "dialogo abre")
	_ok(_missao.dialogo_aberto(), "dialogo aberto")
	_cam(barco.position + Vector3(0, 1.2, 0), 17.0)
	await _captura("dialogo.png")
	_ok(_missao.acao_dialogo() and _missao.missao_aceita(),
		"aceitar missao")
	_ok(_missao.texto_objetivo().contains("Casco"),
		"objetivo mostra etapa do casco")
	# Sem recursos: nada desconta, estágio não avança.
	_recursos.debug_set_inventory({"madeira": 3, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _missao.acao_dialogo(), "sem recursos nao entrega")
	_ok(int(_inv()["madeira"]) == 3 and _missao.get_estagio() == 0,
		"sem desconto quando falta")
	# Entregas exatas das 3 etapas.
	_recursos.debug_set_inventory({"madeira": 20, "folhas": 10,
		"pedra": 10, "sucata": 5, "minerio": 2})
	_missao.fechar_dialogo()
	_cam(barco.position + Vector3(0, 1.2, 0), 17.0)
	await _captura("estagio0-quebrado.png")
	_ok(_missao.acao_dialogo() and _missao.get_estagio() == 1,
		"entrega casco avanca")
	_ok(int(_inv()["madeira"]) == 12, "casco custou 8 Madeira")
	barco = _missao.get_node("BarcoViking")
	_ok(barco.get_node_or_null("ColisorCasco") != null,
		"casco inteiro com colisor unico")
	await _captura("estagio1-casco.png")
	_ok(_missao.acao_dialogo() and _missao.get_estagio() == 2,
		"entrega mastro/vela avanca")
	_ok(int(_inv()["madeira"]) == 8 and int(_inv()["folhas"]) == 4,
		"mastro/vela custou 4 Madeira + 6 Folhas")
	await _captura("estagio2-mastro.png")
	_ok(_missao.acao_dialogo() and _missao.get_estagio() == 3,
		"entrega ferragens completa")
	_ok(int(_inv()["sucata"]) == 3 and int(_inv()["minerio"]) == 1
		and int(_inv()["pedra"]) == 6,
		"ferragens custou 2 Sucata + 1 Minerio + 4 Pedra")
	await _captura("estagio3-completo.png")
	var centro: Vector2 = Missao.PATRULHA[0].lerp(
		Missao.PATRULHA[1], 0.5)
	viking.position = Vector3(centro.x,
		Terreno.altura(centro.x, centro.y), centro.y)
	viking.rotation.y = PI * 0.5
	await _captura("patrulha-completo.png")
	# Recompensa: possui, equipado, visual e proteção.
	_ok(_missao.acao_dialogo() and _missao.recompensa_recebida(),
		"recompensa recebida")
	_ok(_missao.possui_item("escudo_viking")
		and _missao.possui_item("armadura_viking"),
		"possui escudo e armadura")
	_ok(_missao.item_equipado("escudo_viking")
		and _missao.item_equipado("armadura_viking"),
		"recompensa vem equipada")
	var escudo_visual: Node3D = _nino.get_node_or_null(
		"BracoEsquerdo/EscudoViking")
	var armadura_visual: Node3D = _nino.get_node_or_null(
		"CorpoGrupo/ArmaduraViking")
	_ok(escudo_visual != null and escudo_visual.visible,
		"escudo visivel no Nino")
	_ok(armadura_visual != null and armadura_visual.visible,
		"armadura visivel no Nino")
	_ok(is_equal_approx(_missao.protecao_frio(), 0.65 * 0.85),
		"protecao ao frio combinada")
	_ok(is_equal_approx(float(_calor.get_protecao_frio()),
		0.65 * 0.85), "calor recebe a protecao")
	_nino.rotation.y = 0.7
	_cam(_nino.position + Vector3(0, 1.4, 0), 6.5)
	await _captura("recompensa-nino.png")
	# Mochila: slots, equipar/desequipar e vista.
	_ok(_inventario.open_inventory("inventario"), "mochila abre")
	_inventario.selecionar_item("escudo_viking")
	await _frames(8)
	_ok(_inventario.equipados()["mao_esquerda"] == "escudo_viking",
		"slot mao esquerda com escudo")
	_ok(_inventario.equipados()["peito"] == "armadura_viking",
		"slot peito com armadura")
	_ok(not _inventario.slot_ocupado("escudo_viking"),
		"escudo equipado sai do slot da grade")
	await _captura("mochila-recompensa.png")
	_ok(_inventario.desequipar_item("escudo_viking"),
		"desequipar escudo pela mochila")
	_ok(_inventario.slot_ocupado("escudo_viking")
		and not escudo_visual.visible,
		"escudo volta a grade e sai do Nino")
	_ok(_inventario.equipar_item("escudo_viking")
		and escudo_visual.visible, "reequipar escudo")
	_ok(_inventario.desequipar_slot("peito")
		and not armadura_visual.visible,
		"desequipar armadura tocando no slot")
	_ok(_inventario.equipar_item("armadura_viking"),
		"reequipar armadura")
	_inventario.close_inventory(true)
	# Save: ida e volta, saves antigos e chegada guardada.
	var dados: Dictionary = _missao.get_save_data()
	_ok(bool(dados.get("chegou", false))
		and bool(dados.get("aviso_mostrado", false)),
		"save guarda chegada e aviso mostrado")
	_clima.debug_set_dia(0)
	_missao.apply_save_data({})
	_ok(_missao.get_estagio() == 0 and not _missao.missao_aceita()
		and not _missao.possui_item("escudo_viking")
		and not _missao.chegou()
		and _missao.get_node_or_null("BarcoViking") == null,
		"save antigo sem missao no dia 1 carrega ausente")
	_missao.apply_save_data({"aceita": true, "estagio": 1})
	_ok(_missao.chegou() and _missao.get_estagio() == 1
		and _missao.get_node_or_null("BarcoViking") != null,
		"save antigo aceite preservado antes do dia 5")
	_missao.apply_save_data(dados)
	_ok(_missao.get_estagio() == 3 and _missao.recompensa_recebida()
		and _missao.item_equipado("armadura_viking")
		and _missao.chegou(),
		"save concluido preservado antes do dia 5")
	barco = _missao.get_node("BarcoViking")
	_ok(int(barco.get_meta("estagio")) == 3,
		"barco completo apos load")
	_clima.debug_set_dia(4)
	_missao.apply_save_data({})
	_missao._process(0.016)
	_ok(_missao.chegou()
		and _missao.get_node_or_null("BarcoViking") != null
		and aviso.visible,
		"save antigo sem progresso no dia 5 chega com aviso")
	# Rota principal continua livre (pontos longe do barco).
	var rota_livre := true
	for ponto in Terreno.ROTA:
		if Vector2(ponto[0], ponto[1]).distance_to(bp) < 6.0:
			rota_livre = false
	_ok(rota_livre, "rota principal longe do barco")
	print("AUDITORIA MISSAO VIKING: ", _checks, " verificacoes, ",
		_erros, " erros")
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
