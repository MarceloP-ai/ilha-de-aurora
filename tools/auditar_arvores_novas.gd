extends SceneTree
## Auditoria das arvores novas no Livro (2026-12-19,
## 8 variantes auditadas da previa, media cega 8,63):
## entradas/custos/icones, atlas 4x4 embutido
## reproduzivel, metricas das 8 malhas (tris/altura/
## vento/colisao), fantasma valido/invalido sem colisao,
## confirmar com gasto, cilindro de tronco, bosque 4x2
## de variantes, save/load com kinds preservados, save
## antigo, Mover/Remover com reembolso e capturas
## dia/noite.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_arvores_novas.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/arvores-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const ArvoresNovas := preload("res://scripts/arvores_novas.gd")
const AtlasDados := preload(
	"res://scripts/arvores_novas_atlas_dados.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _nino: Node3D
var _placement: Node
var _resources: Node
var _capturar := false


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
	if not _capturar:
		return
	await _frames(5)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)


func _camera_para(alvo: Vector3, tamanho: float) -> void:
	_camera.position = alvo + Vector3(10.0, 14.14, 10.0)
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = tamanho
	_camera.far = 220.0


func _teleportar(pos: Vector2, yaw := PI) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.y) + 0.02, pos.y)
	_nino.rotation.y = yaw
	_nino.set("_intro_lying", false)


func _proximo_local(kind: String) -> Vector2:
	# Primeiro centro real onde o fantasma valida ja com
	# as arvores colocadas (espacamento da pegada incluido).
	for z in range(6, 18):
		for x in range(-18, 16):
			var c := Vector2(x, z)
			_teleportar(c + Vector2(0, 3))
			if _placement._validate(Vector2i(c), kind, 0):
				return c
	return Vector2.INF


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(12)
	_camera = _main.get_node("Camera3D")
	_nino = _main.get_node("Nino")
	_placement = _main.get_node("Posicionamento")
	_resources = _main.get_node("Recursos")
	_nino.wake_up_slow()
	await create_timer(1.9).timeout
	_main.set_process(false)
	_main.set_physics_process(false)
	(_main.get_node("CicloDiaNoite") as Node).set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	_nino.set_physics_process(false)
	_placement.set_process(false)
	_resources.set_process(false)
	_placement.layout_action_buttons(Vector4.ZERO)
	await _frames(2)

	# Malhas das 8 variantes auditadas + atlas 4x4.
	var esperado := {"A_carvalho": 1430, "B_pinheiro": 596,
		"C_palmeira": 1512, "D_ipe": 1538,
		"E_frutifera": 1792, "F_outono": 1422,
		"G_mangue": 1536, "H_muda": 972}
	var alturas := {"A_carvalho": 5.64, "B_pinheiro": 6.34,
		"C_palmeira": 5.32, "D_ipe": 5.25,
		"E_frutifera": 4.91, "F_outono": 5.64,
		"G_mangue": 5.18, "H_muda": 3.22}
	var soma := 0
	for variante in ArvoresNovas.VARIANTES:
		var mv: Dictionary = ArvoresNovas.metricas(variante)
		soma += int(mv["tris"])
		_ok(int(mv["tris"]) == int(esperado[variante])
			and int(mv["uv_fora_celula"]) == 0
			and absf(float(mv["altura"])
				- float(alturas[variante])) < 0.05
			and float(mv["base"]) >= -0.08
			and int(mv["folhas"]) >= 170
			and float(mv["vento_max"]) >= 0.85
			and float(mv["vento_tronco_max"]) <= 0.30,
			"variante %s tris/UV/altura/vento da previa"
				% variante)
	_ok(soma == 10798, "soma das 8 variantes 10798 tris")
	var tex: Texture2D = AtlasDados.textura()
	_ok(tex != null and tex.get_width() == 2304
		and tex.get_height() == 2304,
		"atlas embutido 2304x2304 descodifica")

	# Livro: 8 entradas selecionaveis, custo e icone.
	var kinds := ["arvore_carvalho", "arvore_pinheiro",
		"arvore_palmeira", "arvore_ipe",
		"arvore_frutifera", "arvore_outono",
		"arvore_mangue", "arvore_muda"]
	var inventario: Node = _main.get_node_or_null("Inventario")
	if inventario == null:
		inventario = _main.find_child("Inventario", true, false)
	_ok(inventario != null, "inventario presente")
	for kind in kinds:
		var entrada: Dictionary = \
			_resources.get_survival_book_entry(kind)
		var custo: Dictionary = _placement.get_cost(kind)
		var madeira := 2 if kind == "arvore_muda" else 4
		var folhas := 3 if kind == "arvore_muda" else 4
		_ok(not entrada.is_empty()
			and String(entrada.get("kind", "")) == "build"
			and String(entrada.get("icon", "")) == kind
			and int(custo.get("madeira", 0)) == madeira
			and int(custo.get("folhas", 0)) == folhas
			and custo.size() == 2,
			"Livro/custo " + kind)
		if inventario != null:
			var icone: Control = inventario._icone(kind, 68)
			_ok(icone.get_child_count() > 0,
				"icone desenha " + kind)
			icone.free()
	_ok(_resources.get_survival_book_entry("arvore")
		.get("id", "") == "arvore",
		"arvore com lanternas continua no Livro")

	_resources.debug_set_inventory({"madeira": 99, "folhas": 99,
		"pedra": 99, "sucata": 99, "minerio": 99})
	_placement.clear_placed()
	await _frames(1)
	var canto := _proximo_local("arvore_carvalho")
	print("CANTO BOSQUE ", canto)
	_ok(canto != Vector2.INF, "existe local valido no mapa")
	if canto == Vector2.INF:
		print("RESULTADO checks=", _checks, " erros=", _erros + 1)
		quit(1)
		return

	# Fantasma invalido (ruinas) nao cobra nem tem colisao;
	# valido cobra so no Confirmar, com toque real.
	_teleportar(Vector2(-13, -9))
	var antes: Dictionary = _resources.get_inventory()
	_ok(_placement.start_build("arvore_carvalho"),
		"entra em posicionar")
	_placement._update_ghost()
	_ok(not _placement.get_ghost_valid(),
		"fantasma vermelho em local invalido")
	var fantasma: Node = _placement.get("_ghost")
	var fantasma_colisoes := 0
	var fantasma_malhas := 0
	for filho in fantasma.get_children():
		if filho is CollisionShape3D:
			fantasma_colisoes += 1
		if filho is MeshInstance3D:
			fantasma_malhas += 1
	_ok(fantasma_malhas == 1 and fantasma_colisoes == 0,
		"fantasma 1 malha sem colisao")
	_ok(not _placement.confirm_placement()
		and _resources.get_inventory() == antes,
		"confirmar invalido recusado sem cobrar")
	_placement.cancel_placement()
	_teleportar(canto + Vector2(0, 3))
	antes = _resources.get_inventory()
	_ok(_placement.start_build("arvore_carvalho"),
		"posicionar no local valido")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid()
		and _placement.get("_ghost_cell") == Vector2i(canto),
		"fantasma verde na celula pedida")
	_camera_para(Vector3(canto.x,
		Terreno.altura(canto.x, canto.y) + 2.2, canto.y), 11.0)
	await _captura("01-fantasma-verde.png")
	var botao: Control = _placement.get("_confirm_btn")
	for premido in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = botao.get_global_rect().get_center()
		ev.pressed = premido
		Input.parse_input_event(ev)
		await _frames(5)
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	_ok(_placement.get_placed_arvores_count() == 1,
		"toque no Confirmar posiciona")
	var depois: Dictionary = _resources.get_inventory()
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 4
		and int(antes["folhas"]) - int(depois["folhas"]) == 4,
		"custo cobrado so no Confirmar")
	_ok("Carvalho construído" in _resources.get_toast_text(),
		"aviso no genero certo")

	# Cilindro de tronco e base no terreno.
	var entry: Dictionary = _placement.get("_placed")[0]
	var corpo: Node3D = entry["body"]
	var forma: CollisionShape3D = null
	var malhas := 0
	for filho in corpo.get_children():
		if filho is CollisionShape3D:
			forma = filho
		if filho is MeshInstance3D:
			malhas += 1
			_ok((filho as MeshInstance3D).cast_shadow
				== GeometryInstance3D
					.SHADOW_CASTING_SETTING_ON,
				"solida projeta sombra")
	_ok(malhas == 1 and forma != null
		and absf((forma.shape as CylinderShape3D).radius
			- 0.40) < 0.001
		and absf((forma.shape as CylinderShape3D).height
			- 2.6) < 0.001
		and forma.position == Vector3(0, 1.3, 0),
		"colisao cilindro de tronco do carvalho")
	_ok(absf(corpo.position.y
		- Terreno.altura(canto.x, canto.y)) < 0.01,
		"base assenta no terreno")
	await _captura("02-carvalho-dia-nino.png")

	# Bosque: restantes 7 variantes nos proximos locais
	# reais que validam ja com as colocadas (sem sobrepor).
	var bosque_ok := true
	for i in range(1, kinds.size()):
		var c := _proximo_local(String(kinds[i]))
		if c == Vector2.INF:
			bosque_ok = false
			continue
		print("LOCAL ", kinds[i], " ", c)
		_placement._build_solid(String(kinds[i]),
			Vector2i(c), i * 90 % 360)
	_ok(bosque_ok, "bosque valida sem sobrepor")
	_ok(_placement.get_placed_arvores_count() == 8,
		"bosque de 8 variantes colocado")
	_teleportar(Vector2(1, 17))
	_camera_para(Vector3(1,
		Terreno.altura(1, 11) + 2.2, 11), 20.0)
	await _captura("03-bosque-variantes-dia.png")

	# Save/load repoe as 8 com rotacao e kinds.
	var save: Dictionary = _placement.get_save_data()
	_placement.clear_placed()
	await _frames(1)
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_arvores_count() == 8,
		"save/load repoe as arvores")
	var kinds_save := {}
	for entrada_save in save["placed"]:
		kinds_save[String(entrada_save[0])] = true
	_ok(kinds_save.size() >= 8,
		"save preserva kinds das 8 variantes")
	# Save antigo (antes das arvores novas): bloco de
	# grama continua a carregar, sem migracao nem perda.
	var save_antigo := {"placed": [["bloco_grama",
		int(canto.x), int(canto.y), 90]],
		"shelter": save["shelter"], "fire": save["fire"]}
	_placement.apply_save_data(save_antigo)
	await _frames(1)
	_ok(_placement.get_placed_count("bloco_grama") == 1
		and _placement.get_placed_arvores_count() == 0,
		"save antigo bloco_grama carrega")
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_arvores_count() == 8,
		"save novo repoe bosque apos save antigo")

	# Noite a serio (22h) + rim no valor do night_factor.
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(22.0)
	ArvoresNovas.definir_rim_noite(0.8)
	await _captura("04-bosque-variantes-noite.png")
	ArvoresNovas.definir_rim_noite(0.0)
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(8.0)

	# Mover sem custo e Remover com reembolso metade.
	entry = _placement.get("_placed")[0]
	var destino := Vector2.INF
	for dz in range(-4, 9):
		for dx in range(-8, 17):
			var c := canto + Vector2(dx, dz)
			if c.distance_to(canto) < 5.0:
				continue
			_teleportar(c + Vector2(0, 3))
			if destino == Vector2.INF and _placement._validate(
					Vector2i(c), "arvore_carvalho", 0):
				destino = c
	_ok(destino != Vector2.INF, "ha destino livre para Mover")
	_teleportar(destino + Vector2(0, 3))
	antes = _resources.get_inventory()
	_ok(_placement.start_move("arvore_carvalho",
		entry["body"], entry), "entra em Mover")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid(), "fantasma de Mover valido")
	_ok(_placement.confirm_placement(), "Mover confirma")
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	corpo = entry["body"]
	_ok(Vector2(corpo.position.x, corpo.position.z) == destino
		and _resources.get_inventory() == antes,
		"Mover muda de sitio sem cobrar")
	antes = _resources.get_inventory()
	_ok(_placement.remove_placed(entry), "remover funciona")
	depois = _resources.get_inventory()
	_ok(int(depois["madeira"]) - int(antes["madeira"]) == 2
		and int(depois["folhas"]) - int(antes["folhas"]) == 2,
		"remover reembolsa metade (2 Madeira + 2 Folhas)")
	await _frames(1)
	_ok(_placement.get_placed_arvores_count() == 7,
		"removida da lista")

	# Sem recursos nao posiciona e o Livro avisa.
	_resources.debug_set_inventory({"madeira": 0, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _placement.start_build("arvore_carvalho"),
		"sem recursos nao posiciona")
	var estado: Dictionary = _resources.get_survival_book_state(
		_resources.get_survival_book_entry("arvore_carvalho"))
	_ok(String(estado.get("estado", "")) == "falta",
		"Livro avisa que faltam materiais")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
