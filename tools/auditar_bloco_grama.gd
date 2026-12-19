extends SceneTree
## Auditoria do Bloco de grama florido no Livro
## (2026-12-19, variante D da previa aprovada): entrada/
## custo/icone, atlas embutido, metricas da malha, fantasma
## valido/invalido, confirmar com gasto, colisao 1x1x1,
## grade 3x3 encostada, save/load, Mover/Remover com
## reembolso e capturas dia/noite com o Nino ao lado.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_bloco_grama.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/bloco-grama-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const BlocoGrama := preload("res://scripts/bloco_grama.gd")
const AtlasDados := preload("res://scripts/bloco_grama_atlas_dados.gd")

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


func _centro_grade() -> Vector2:
	# Centro onde a grade 3x3 inteira valida (terreno seco
	# e plano, sem nos/obstaculos), Nino sempre a sul.
	for z in range(6, 19):
		for x in range(-18, 19):
			var centro := Vector2(x, z)
			var livre := true
			for dz in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var c := centro + Vector2(dx, dz)
					_teleportar(c + Vector2(0, 2))
					if not _placement._validate(
							Vector2i(c), "bloco_grama", 0):
						livre = false
			if livre:
				return centro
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

	# Malha e atlas da variante D aprovada.
	var m: Dictionary = BlocoGrama.metricas()
	print("METRICAS ", m)
	_ok(int(m["tris"]) > 1000 and int(m["tris"]) < 2000,
		"malha D florido com tris esperado")
	_ok(int(m["uv_fora_celula"]) == 0,
		"UV sempre dentro da celula do atlas")
	var aabb: AABB = m["aabb"]
	_ok(aabb.position.y > -0.01 and aabb.size.y > 1.0
		and aabb.size.y < 1.35 and aabb.size.x < 1.15
		and aabb.size.z < 1.15,
		"aabb 1x1 com flores acima do topo")
	var tex: Texture2D = AtlasDados.textura()
	_ok(tex != null and tex.get_width() == 2304
		and tex.get_height() == 1152,
		"atlas embutido 2304x1152 descodifica")

	# Livro: entrada, custo Folhas/Madeira e icone.
	var entrada: Dictionary = \
		_resources.get_survival_book_entry("bloco_grama")
	_ok(not entrada.is_empty()
		and String(entrada.get("kind", "")) == "build"
		and String(entrada.get("icon", "")) == "bloco_grama",
		"entrada no Livro como construcao")
	var custo: Dictionary = _placement.get_cost("bloco_grama")
	_ok(int(custo.get("folhas", 0)) == 2
		and int(custo.get("madeira", 0)) == 1
		and custo.size() == 2,
		"custo 2 Folhas + 1 Madeira")
	var inventario: Node = _main.get_node_or_null("Inventario")
	if inventario == null:
		inventario = _main.find_child("Inventario", true, false)
	_ok(inventario != null, "inventario presente")
	if inventario != null:
		var icone: Control = inventario._icone("bloco_grama", 68)
		_ok(icone.get_child_count() > 0,
			"icone do Livro desenha (sem PNG)")
		icone.free()

	_resources.debug_set_inventory({"madeira": 99, "folhas": 99,
		"pedra": 99, "sucata": 99, "minerio": 99})
	_placement.clear_placed()
	await _frames(1)
	var centro := _centro_grade()
	print("CENTRO GRADE ", centro)
	_ok(centro != Vector2.INF, "existe grade 3x3 valida no mapa")
	if centro == Vector2.INF:
		print("RESULTADO checks=", _checks, " erros=", _erros + 1)
		quit(1)
		return

	# Fantasma invalido (ruinas) nao cobra; valido cobra so
	# no Confirmar, com toque real no botao.
	_teleportar(Vector2(-13, -9))
	var antes: Dictionary = _resources.get_inventory()
	_ok(_placement.start_build("bloco_grama"),
		"entra em posicionar")
	_placement._update_ghost()
	_ok(not _placement.get_ghost_valid(),
		"fantasma vermelho em local invalido")
	_ok(not _placement.confirm_placement()
		and _resources.get_inventory() == antes,
		"confirmar invalido recusado sem cobrar")
	_placement.cancel_placement()
	_teleportar(centro + Vector2(0, 2))
	antes = _resources.get_inventory()
	_ok(_placement.start_build("bloco_grama"),
		"posicionar no local valido")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid()
		and _placement.get("_ghost_cell") == Vector2i(centro),
		"fantasma verde na celula pedida")
	_camera_para(Vector3(centro.x,
		Terreno.altura(centro.x, centro.y) + 0.5, centro.y), 7.0)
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
	_ok(_placement.get_placed_count("bloco_grama") == 1,
		"toque no Confirmar posiciona")
	var depois: Dictionary = _resources.get_inventory()
	_ok(int(antes["folhas"]) - int(depois["folhas"]) == 2
		and int(antes["madeira"]) - int(depois["madeira"]) == 1,
		"custo cobrado so no Confirmar")

	# Colisao caixa 1x1x1 e base no terreno.
	var entry: Dictionary = _placement.get("_placed")[0]
	var corpo: Node3D = entry["body"]
	var forma: CollisionShape3D = null
	for filho in corpo.get_children():
		if filho is CollisionShape3D:
			forma = filho
	_ok(forma != null and (forma.shape as BoxShape3D).size \
		== Vector3.ONE and forma.position == Vector3(0, 0.5, 0),
		"colisao caixa 1x1x1 centrada")
	_ok(absf(corpo.position.y
		- Terreno.altura(centro.x, centro.y)) < 0.01,
		"base assenta no terreno")
	await _captura("02-bloco-dia-nino.png")

	# Grade 3x3 encostada: vizinhos validam sem margem.
	var vizinhos_ok := true
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			var c := centro + Vector2(dx, dz)
			_teleportar(c + Vector2(0, 2))
			if not _placement._validate(
					Vector2i(c), "bloco_grama", 0):
				vizinhos_ok = false
			_placement._build_solid("bloco_grama",
				Vector2i(c), (dx + dz + 4) * 90 % 360)
	_ok(vizinhos_ok, "vizinhos encostados validam")
	_ok(_placement.get_placed_count("bloco_grama") == 9,
		"grade 3x3 colocada")
	_teleportar(centro + Vector2(0, 3.2))
	_camera_para(Vector3(centro.x,
		Terreno.altura(centro.x, centro.y) + 0.5, centro.y), 8.0)
	await _captura("03-grade-3x3-dia.png")

	# Save/load repoe os 9 blocos com rotacao.
	var save: Dictionary = _placement.get_save_data()
	_placement.clear_placed()
	await _frames(1)
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_count("bloco_grama") == 9,
		"save/load repoe os blocos")

	# Noite a serio (22h) + rim no valor do night_factor.
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(22.0)
	BlocoGrama.material().set_shader_parameter("rim_noite", 0.8)
	await _captura("04-grade-noite-rim.png")
	BlocoGrama.material().set_shader_parameter("rim_noite", 0.0)
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(8.0)

	# Mover sem custo e Remover com reembolso metade.
	entry = _placement.get("_placed")[0]
	var destino := Vector2.INF
	for dz in range(-4, 5):
		for dx in range(3, 9):
			var c := centro + Vector2(dx, dz)
			_teleportar(c + Vector2(0, 2))
			if destino == Vector2.INF and _placement._validate(
					Vector2i(c), "bloco_grama", 0):
				destino = c
	_ok(destino != Vector2.INF, "ha destino livre para Mover")
	_teleportar(destino + Vector2(0, 2))
	antes = _resources.get_inventory()
	_ok(_placement.start_move("bloco_grama",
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
	_ok(int(depois["folhas"]) - int(antes["folhas"]) == 1
		and int(depois["madeira"]) - int(antes["madeira"]) == 0,
		"remover reembolsa metade (1 Folha)")
	await _frames(1)
	_ok(_placement.get_placed_count("bloco_grama") == 8,
		"removido da lista")

	# Sem recursos nao posiciona e o Livro avisa.
	_resources.debug_set_inventory({"madeira": 0, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _placement.start_build("bloco_grama"),
		"sem recursos nao posiciona")
	var estado: Dictionary = _resources.get_survival_book_state(
		_resources.get_survival_book_entry("bloco_grama"))
	_ok(String(estado.get("estado", "")) == "falta",
		"Livro avisa que faltam materiais")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
