extends SceneTree
## Auditoria da missão do viking em produção (2026-12-16):
## barco na praia sul sem sobrepor destroços/rota/recursos,
## diálogo, 3 entregas com custos exatos e sem desconto
## quando falta, estágios visíveis, recompensa equipável
## na Mochila com visual no Nino, proteção ao frio, save
## antigo sem a missão e colisores. Capturas com
## -- --capturas.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_missao_viking.gd -- --capturas

const PASTA := "/workspace/godot/ilha-de-aurora-missao-viking"
const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _missao: Node
var _recursos: Node
var _inventario: Node
var _calor: Node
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
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				total += (idx.size() if idx.size() > 0 \
					else verts.size()) / 3
	for filho in no.get_children():
		total += _tris(filho)
	return total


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
	_nino = _main.get_node("Nino")
	_ok(_missao != null, "missao do viking na cena")
	_main.set_process(false)
	(_main.get_node("CicloDiaNoite") as Node).set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	_missao.set_process(false)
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
	# Patrulha: anda sem diálogo, para perto do Nino.
	_nino.position = Terreno.posicao_spawn()
	var x0: float = viking.position.x
	for i in 30:
		_missao._process(0.1)
	print("PATRULHA x0=", x0, " x1=", viking.position.x)
	_ok(absf(viking.position.x - x0) > 0.2, "viking patrulha")
	_ok(viking.position.z > 21.0 and viking.position.z < 23.5,
		"patrulha na praia junto ao barco")
	# Diálogo junto ao viking.
	_nino.position = viking.position + Vector3(0, 0, 2.2)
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
	# Save: ida e volta + save antigo sem a missão.
	var dados: Dictionary = _missao.get_save_data()
	_missao.apply_save_data({})
	_ok(_missao.get_estagio() == 0 and not _missao.missao_aceita()
		and not _missao.possui_item("escudo_viking"),
		"save antigo sem missao carrega limpo")
	_missao.apply_save_data(dados)
	_ok(_missao.get_estagio() == 3 and _missao.recompensa_recebida()
		and _missao.item_equipado("armadura_viking"),
		"save da missao restaura estado")
	barco = _missao.get_node("BarcoViking")
	_ok(int(barco.get_meta("estagio")) == 3,
		"barco completo apos load")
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
