extends SceneTree
## Auditoria do Poço no Livro (2026-12-17): entrada/custo/
## ícone, fantasma válido/inválido, confirmar com gasto,
## colisão, interação Encher balde com toque real (desce,
## enche, sobe), save do estado, Mover/Remover com
## reembolso e capturas/GIF.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_poco.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/poco-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
var CENTRO := Vector2(2.0, 13.0)

var _checks := 0
var _erros := 0
var _main: Node3D
var _nino: Node3D
var _placement: Node
var _resources: Node
var _botao: Button
var _menu: PanelContainer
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
	await _frames(3)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + nome) == OK, "captura " + nome)
	print("CAPTURA ", SAIDA, nome)


func _toque(pos: Vector2) -> void:
	var premir := InputEventScreenTouch.new()
	premir.index = 0
	premir.pressed = true
	premir.position = pos
	Input.parse_input_event(premir)
	await _frames(2)
	var soltar := InputEventScreenTouch.new()
	soltar.index = 0
	soltar.pressed = false
	soltar.position = pos
	Input.parse_input_event(soltar)
	await _frames(3)


func _teleportar(pos: Vector2, yaw := 0.0) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.y) + 0.02, pos.y)
	_nino.rotation.y = yaw
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO
	_nino.set("_intro_lying", false)


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de produção carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(8)
	_nino = _main.get_node("Nino")
	_nino.wake_up_slow()
	await create_timer(1.9).timeout
	_resources = _main.get_node("Recursos")
	_placement = _main.get_node("Posicionamento")
	var canvas := _main.get_node("CanvasLayer")
	_botao = canvas.get_node_or_null("BotaoInteragir") as Button
	_menu = _botao.get_node_or_null("OpcoesConstrucao") \
		as PanelContainer
	_ok(_botao != null and _menu != null,
		"botão de interação e menu presentes")
	for n in _resources._nodes:
		n["active"] = false
	# Centro valido real para a pegada do poco (varredura
	# como a auditoria de posicionamento).
	var candidatos: Array = [Vector2(-9, 12), Vector2(11, 13),
		Vector2(11, 12), Vector2(-9, 11), Vector2(-8, 12),
		Vector2(12, 13), Vector2(10, 13), Vector2(-9, 10)]
	for zona in Terreno.ZONAS_CONSTRUCAO:
		var zc: Vector2 = zona[0]
		candidatos.append(Vector2(roundf(zc.x), roundf(zc.y)))
	for z in range(4, 21, 2):
		for x in range(-20, 21, 2):
			candidatos.append(Vector2(x, z))
	for c in candidatos:
		_teleportar(c + Vector2(0.0, 3.0), PI)
		if _placement._validate(Vector2i(c), "poco", 0):
			CENTRO = c
			break
	print("CENTRO VALIDO poco=", CENTRO)
	_ok(CENTRO != Vector2(2.0, 13.0) or _placement._validate(
		Vector2i(CENTRO), "poco", 0), "existe centro valido")

	# Livro: entrada, custo e ícone.
	var entrada: Dictionary = \
		_resources.get_survival_book_entry("poco")
	_ok(not entrada.is_empty()
		and String(entrada.get("kind", "")) == "build"
		and String(entrada.get("icon", "")) == "poco",
		"Livro tem Poço como construção")
	var custo: Dictionary = entrada.get("cost", {})
	_ok(int(custo.get("pedra", 0)) == 8
		and int(custo.get("madeira", 0)) == 4
		and int(custo.get("sucata", 0)) == 1,
		"custo 8 Pedra + 4 Madeira + 1 Sucata")
	_resources.debug_set_inventory({"madeira": 20, "folhas": 0,
		"pedra": 20, "sucata": 5, "minerio": 0})
	_ok(_placement.can_build("poco"), "can_build com materiais")
	var estado: Dictionary = \
		_resources.get_survival_book_state(entrada)
	_ok(String(estado.get("estado", "")) == "ok",
		"estado do Livro ok")

	# Fantasma válido em área plana.
	_placement.clear_placed()
	_teleportar(CENTRO + Vector2(0.0, 3.0), PI)
	await _frames(3)
	_ok(_placement.start_build("poco"), "start_build abre fantasma")
	await _frames(3)
	_ok(_placement.is_placing() and _placement.get_ghost_valid(),
		"fantasma verde em área plana")
	await _captura("01-fantasma-poco.png")
	# Fantasma inválido: virar para a água a sul.
	_teleportar(Vector2(2.0, 20.0), 0.0)
	await _frames(4)
	_ok(not _placement.get_ghost_valid(),
		"fantasma vermelho fora de área válida")
	_ok(not _placement.confirm_placement(),
		"confirmar inválido recusado sem gastar")
	var inv: Dictionary = _resources.get_inventory()
	_ok(int(inv["pedra"]) == 20 and int(inv["madeira"]) == 20,
		"nada gasto no inválido")
	_placement.cancel_placement()
	await _frames(2)

	# Confirmar válido: gasta e surge sólido com colisão.
	_teleportar(CENTRO + Vector2(0.0, 3.0), PI)
	await _frames(2)
	_ok(_placement.start_build("poco"), "reabre fantasma")
	await _frames(3)
	_ok(_placement.confirm_placement(), "confirmar válido")
	await create_timer(0.8).timeout
	await _frames(3)
	_ok(_placement.get_placed_count("poco") == 1,
		"poço colocado")
	inv = _resources.get_inventory()
	_ok(int(inv["pedra"]) == 12 and int(inv["madeira"]) == 16
		and int(inv["sucata"]) == 4, "custo gasto ao confirmar")
	if _placement._placed.is_empty():
		print("AUDITORIA poco checks=", _checks, " erros=", _erros + 1)
		quit(1)
		return
	var entry: Dictionary = _placement._placed[0]
	var body: Node3D = entry["body"]
	var refs: Dictionary = entry.get("refs", {})
	var modelo: Node = refs.get("modelo")
	_ok(modelo != null and int(modelo.get("total_caixas")) >= 120,
		"modelo com caixas fundidas (%d)" % int(modelo.get("total_caixas")))
	var colisoes := 0
	var pilha: Array = [body]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is CollisionShape3D:
			colisoes += 1
		for filho in no.get_children():
			pilha.append(filho)
	_ok(colisoes >= 3, "colisão anel + postes (%d)" % colisoes)
	_ok(not bool(modelo.get("cheio")), "balde começa vazio")

	# Interação: menu com Encher/Mover/Remover, toque real.
	_teleportar(CENTRO + Vector2(0.0, 3.4), PI)
	await _frames(4)
	var ctx: Dictionary = _resources.contexto_interacao_atual()
	_ok(String(ctx.get("origem", "")) == "construcao"
		and String(ctx.get("rotulo", "")) == "Poço",
		"contexto do botão é o Poço")
	await _toque(_botao.get_global_rect().get_center())
	var encher := _menu.get_node(
		"ColunaOpcoes/BotaoEncherBalde") as Button
	_ok(_menu.visible and encher != null and encher.visible,
		"menu abre com Encher balde")
	await _captura("02-menu-poco.png")
	await _toque(encher.get_global_rect().get_center())
	_ok(bool(refs.get("animando", false)),
		"encher inicia animação")
	# Quadros do GIF durante a animação.
	for i in 8:
		await create_timer(0.32).timeout
		if _capturar:
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(SAIDA)
			root.get_texture().get_image().save_png(
				SAIDA + "gif-%02d.png" % i)
	_ok(not bool(refs.get("animando", true)),
		"animação termina")
	_ok(bool(modelo.get("cheio")), "balde cheio no fim")
	_ok(absf(float(modelo.get("fase"))) < 0.01,
		"balde volta ao topo")
	await _captura("03-poco-jogo.png")

	# Save: estado cheio vai e volta.
	var save: Dictionary = _placement.get_save_data()
	var placed: Array = save.get("placed", [])
	_ok(placed.size() == 1 and (placed[0] as Array).size() >= 5
		and int(placed[0][4]) == 1, "save guarda balde cheio")
	_placement.apply_save_data(save)
	await _frames(4)
	_ok(_placement.get_placed_count("poco") == 1,
		"save reconstrói o poço")
	entry = _placement._placed[0]
	refs = entry.get("refs", {})
	modelo = refs.get("modelo")
	_ok(modelo != null and bool(modelo.get("cheio")),
		"balde volta cheio do save")

	# Mover pelo menu e cancelar restaura.
	_teleportar(CENTRO + Vector2(0.0, 3.4), PI)
	await _frames(4)
	await _toque(_botao.get_global_rect().get_center())
	var mover := _menu.get_node(
		"ColunaOpcoes/BotaoMover") as Button
	await _toque(mover.get_global_rect().get_center())
	_ok(_placement.is_placing(), "Mover entra no posicionamento")
	_placement.cancel_placement()
	await _frames(2)
	_ok(_placement.get_placed_count("poco") == 1,
		"cancelar mover mantém o poço")

	# Remover: dois toques, metade de reembolso.
	_resources.debug_set_inventory({"madeira": 0, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	await _toque(_botao.get_global_rect().get_center())
	var remover := _menu.get_node(
		"ColunaOpcoes/BotaoRemover") as Button
	await _toque(remover.get_global_rect().get_center())
	_ok(_placement.get_placed_count("poco") == 1,
		"primeiro toque só arma remoção")
	await _toque(remover.get_global_rect().get_center())
	inv = _resources.get_inventory()
	_ok(_placement.get_placed_count("poco") == 0
		and int(inv["pedra"]) == 4
		and int(inv["madeira"]) == 2
		and int(inv["sucata"]) == 0,
		"remover reembolsa metade")

	print("AUDITORIA poco checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
