extends SceneTree
## Auditoria: Mesa de Trabalho + Arvore em PRODUCAO e
## caverna sem duplicar (2026-12-14) -- Livro de
## Sobrevivencia (mesa 6 Madeira + 2 Pedra + 1 Sucata,
## arvore 4 Madeira + 6 Folhas, cobrados so ao
## Confirmar), fantasma com a mesma geometria dos GLB,
## validacao, rotacao, gaveta/manivela/bolsa com o Nino
## perto, Fogueira forte destravada perto da mesa (e
## travada longe/sem fogueira), vento e lanternas a
## noite na arvore (base rente ao terreno), mover,
## remover com reembolso de metade, save/load sem
## duplicar e save antigo sem mesa/arvore.
## Uso Xvfb 1280x720 opengl3, args: -- <pasta capturas>

var _main: Node3D
var _erros := 0
var _pasta := ""


func _ok(c: bool, n: String) -> void:
	if c:
		print("OK   ", n)
	else:
		_erros += 1
		printerr("FALHA ", n)


func _esperar(n: int) -> void:
	for i in range(n):
		await physics_frame
	for i in range(3):
		await process_frame


func _cap(nome: String, esconder_pilulas: bool = false) -> void:
	if esconder_pilulas and _main != null:
		# Pilulas Mover/Remover tapam o modelo na captura.
		_place().set_process(false)
		(_place().get("_move_btn") as Control).visible = false
		(_place().get("_remove_btn") as Control).visible = false
	await _esperar(6)
	var caminho := _pasta.path_join(
			"ilha-de-aurora-base-" + nome + ".png")
	var err := root.get_texture().get_image().save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", nome, " -> ", caminho)
	if esconder_pilulas and _main != null:
		_place().set_process(true)


func _nino() -> Node3D:
	return _main.get_node("Nino") as Node3D


func _rec() -> Node:
	return _main.get_node("Recursos")


func _place() -> Node:
	return _main.get_node("Posicionamento")


func _inv() -> Dictionary:
	return _rec().call("get_inventory")


func _nova_cena() -> void:
	if _main != null:
		root.remove_child(_main)
		_main.queue_free()
		await _esperar(10)
	_main = (load("res://scenes/main.tscn") as PackedScene) \
			.instantiate() as Node3D
	root.add_child(_main)
	await _esperar(30)
	Input.action_press("move_right")
	await _esperar(20)
	Input.action_release("move_right")
	var espera := 0
	while bool(_nino().call("is_busy")) and espera < 300:
		await physics_frame
		espera += 1
	var inv: Dictionary = _rec().get("_inventory")
	for k in ["madeira", "folhas", "pedra", "sucata", "minerio"]:
		inv[k] = 60
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	_nino().position = Vector3(0, 1, 0)
	_nino().velocity = Vector3.ZERO


func _celula_livre(kind: String) -> Vector2i:
	# Nino longe do alvo para a validacao nao o contar.
	_nino().position = Vector3(-14, 1, -14)
	_nino().velocity = Vector3.ZERO
	for z in range(6, 24):
		for x in range(-8, 22):
			var cell := Vector2i(x, z)
			if bool(_place().call("_validate", cell, kind, 0)):
				return cell
	return Vector2i.ZERO


func _dist(kind: String) -> float:
	match kind:
		"mesa":
			return 2.6
		"arvore", "caverna":
			return 3.4
		_:
			return 2.0


func _posicionar(kind: String, cell: Vector2i) -> bool:
	_nino().position = Vector3(float(cell.x), 1.0,
			float(cell.y) - _dist(kind))
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = 0.0
	await _esperar(6)
	if not bool(_place().call("start_build", kind)):
		return false
	await _esperar(6)
	return bool(_place().call("get_ghost_valid"))


func _confirmar() -> void:
	_ok(bool(_place().call("confirm_placement")),
			"confirmar posicionamento")
	await _esperar(40)


func _entrada(kind: String) -> Dictionary:
	for p in _place().get("_placed"):
		if String(p["kind"]) == kind:
			return p
	return {}


func _contar(no: Node, malhas: Array, colisoes: Array) -> void:
	if no is MeshInstance3D:
		malhas.append(no)
	if no is CollisionShape3D:
		colisoes.append(no)
	for filho in no.get_children():
		_contar(filho, malhas, colisoes)


func _aabb(no: Node) -> AABB:
	var malhas: Array = []
	var colisoes: Array = []
	_contar(no, malhas, colisoes)
	var caixa := AABB()
	var primeira := true
	for mi in malhas:
		var g: AABB = (mi as MeshInstance3D).global_transform \
				* (mi as MeshInstance3D).get_aabb()
		caixa = g if primeira else caixa.merge(g)
		primeira = false
	return caixa


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_pasta = String(args[0]) if args.size() > 0 else "/tmp"
	# llvmpipe e lento: acelerar o relogio da sonda.
	Engine.time_scale = 2.5
	await _nova_cena()
	var passo_missao: int = int(_main.get_node("Missoes") \
			.call("get_step_index"))

	# ---------- Livro: entradas unicas e custos ----------
	var ids: Array = []
	for e in _rec().call("get_survival_book_entries"):
		ids.append(String(e.get("id", "")))
	for kind in ["mesa", "arvore", "caverna"]:
		_ok(ids.count(kind) == 1,
				kind + " uma so vez no Livro " + str(ids))
	var mesa_e: Dictionary = _rec().call(
			"get_survival_book_entry", "mesa")
	_ok(String(mesa_e.get("kind", "")) == "build"
			and int(mesa_e["cost"].get("madeira", 0)) == 6
			and int(mesa_e["cost"].get("pedra", 0)) == 2
			and int(mesa_e["cost"].get("sucata", 0)) == 1,
			"mesa posicionavel 6 Madeira + 2 Pedra + 1 Sucata")
	var arv_e: Dictionary = _rec().call(
			"get_survival_book_entry", "arvore")
	_ok(String(arv_e.get("kind", "")) == "build"
			and int(arv_e["cost"].get("madeira", 0)) == 4
			and int(arv_e["cost"].get("folhas", 0)) == 6,
			"arvore posicionavel 4 Madeira + 6 Folhas")
	_ok(ResourceLoader.exists("res://ui/icons/icone_mesa.png")
			and ResourceLoader.exists(
					"res://ui/icons/icone_arvore.png"),
			"icones mesa/arvore existem")
	_ok(not ids.has("cerca") == false and ids.count("mesa") == 1,
			"mesa saiu dos placeholders Em breve")
	# Fogueira forte travada sem mesa.
	var forte_e: Dictionary = _rec().call(
			"get_survival_book_entry", "fogueira_forte")
	var forte_st: Dictionary = _rec().call(
			"get_survival_book_state", forte_e)
	_ok(String(forte_e.get("selo", "")) == "Mesa"
			and String(forte_st.get("estado", "")) == "mesa",
			"Fogueira forte travada com selo Mesa sem mesa")
	_ok(not bool(_rec().call("try_craft", "fogueira")),
			"Fogueira forte nao cria sem mesa")
	var mochila := _main.get_node("Inventario")
	_ok(bool(mochila.call("open_inventory", "livro")),
			"Mochila abre no Livro")
	mochila.call("selecionar_craft", "mesa")
	await _esperar(10)
	var estado: Dictionary = mochila.call("estado")
	_ok(String(estado.get("sel_craft", "")) == "mesa"
			and bool(estado.get("craft_ativo", false)),
			"POSICIONAR mesa ativo com materiais")
	await _cap("mesa-livro")
	mochila.call("close_inventory", true)
	await _esperar(10)

	# ---------- Mesa: fantasma, rotacao, custo ao confirmar
	var cell_mesa := _celula_livre("mesa")
	print("CELULA mesa ", cell_mesa)
	_ok(cell_mesa != Vector2i.ZERO, "celula livre para a mesa")
	var antes := _inv().duplicate()
	_ok(await _posicionar("mesa", cell_mesa),
			"fantasma da mesa verde")
	await _cap("mesa-fantasma")
	_place().call("rotate_ghost")
	await _esperar(6)
	_ok(int(_place().call("get_rotation_deg")) == 90,
			"fantasma da mesa roda 90 graus")
	for i in range(3):
		_place().call("rotate_ghost")
	await _esperar(6)
	_ok(_inv() == antes, "fantasma nao cobra nada")
	await _confirmar()
	_ok(int(_place().call("get_placed_count", "mesa")) == 1,
			"mesa colocada uma vez")
	var depois := _inv()
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 6
			and int(antes["pedra"]) - int(depois["pedra"]) == 2
			and int(antes["sucata"]) - int(depois["sucata"]) == 1,
			"custo da mesa cobrado so ao Confirmar")
	var mesa_entry := _entrada("mesa")
	var mesa_body: Node3D = mesa_entry["body"]
	var malhas: Array = []
	var colisoes: Array = []
	_contar(mesa_body, malhas, colisoes)
	_ok(malhas.size() >= 6 and colisoes.size() >= 2,
			"mesa solida com malhas e proxies de colisao")
	var caixa_mesa := _aabb(mesa_body)
	print("AABB mesa producao: ", caixa_mesa)
	_ok(absf(caixa_mesa.size.y - 2.20) < 0.08
			and absf(caixa_mesa.position.y - 1.0) < 0.05,
			"mesa 2,20 m assente no terreno")
	# Gaveta abre com o Nino perto; manivela gira.
	_nino().position = Vector3(float(cell_mesa.x), 1.0,
			float(cell_mesa.y) + 2.2)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = PI
	await _esperar(55)
	var refs: Dictionary = mesa_entry.get("refs", {})
	_ok(float(refs.get("abertura", 0.0)) > 0.8,
			"gaveta abre com o Nino perto da mesa")
	var gaveta: Node3D = refs.get("gaveta")
	_ok(gaveta != null and gaveta.position.z
			- float(refs.get("gaveta_z", 0.0)) > 0.4,
			"gaveta desliza para a frente")
	_nino().position = Vector3(float(cell_mesa.x) + 2.6, 1.0,
			float(cell_mesa.y) + 3.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	await _cap("mesa-colocada", true)

	# ---------- Fogueira forte: mesa perto mas sem fogueira
	_nino().position = Vector3(float(cell_mesa.x), 1.0,
			float(cell_mesa.y) + 2.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	forte_e = _rec().call("get_survival_book_entry",
			"fogueira_forte")
	forte_st = _rec().call("get_survival_book_state", forte_e)
	_ok(String(forte_st.get("estado", "")) == "mesa"
			and String(forte_st.get("nota", "")).contains("Fogueira"),
			"Fogueira forte pede fogueira colocada: "
			+ String(forte_st.get("nota", "")))
	var cell_fogo := _celula_livre("fogueira")
	_ok(await _posicionar("fogueira", cell_fogo),
			"fantasma da fogueira verde")
	await _confirmar()
	# Voltar para perto da mesa: destrava.
	_nino().position = Vector3(float(cell_mesa.x), 1.0,
			float(cell_mesa.y) + 2.2)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	forte_e = _rec().call("get_survival_book_entry",
			"fogueira_forte")
	forte_st = _rec().call("get_survival_book_state", forte_e)
	_ok(String(forte_st.get("estado", "")) == "ok"
			and String(forte_e.get("selo", "")) == "",
			"Fogueira forte destravada perto da mesa, sem selo")
	antes = _inv().duplicate()
	_ok(bool(mochila.call("open_inventory", "livro")),
			"Mochila abre para o craft avancado")
	mochila.call("selecionar_craft", "fogueira_forte")
	await _esperar(10)
	estado = mochila.call("estado")
	_ok(bool(estado.get("craft_ativo", false)),
			"CRIAR Fogueira forte ativo perto da mesa")
	_ok(bool(mochila.call("tentar_craft")),
			"Fogueira forte criada pelo Livro")
	_ok(int(_rec().call("get_fire_level")) == 1,
			"Fogueira forte Nv 1")
	depois = _inv()
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 3
			and int(antes["pedra"]) - int(depois["pedra"]) == 2,
			"custo da Fogueira forte 3 Madeira + 2 Pedra")
	mochila.call("close_inventory", true)
	await _esperar(10)
	# Longe da mesa volta a travar.
	_nino().position = Vector3(-14, 1, -14)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	forte_e = _rec().call("get_survival_book_entry",
			"fogueira_forte")
	forte_st = _rec().call("get_survival_book_state", forte_e)
	_ok(String(forte_st.get("estado", "")) == "mesa"
			and not bool(_rec().call("try_craft", "fogueira")),
			"Fogueira forte trava longe da mesa")

	# ---------- Arvore: fantasma, custo, base, vento, noite
	var cell_arv := _celula_livre("arvore")
	print("CELULA arvore ", cell_arv)
	_ok(cell_arv != Vector2i.ZERO, "celula livre para a arvore")
	antes = _inv().duplicate()
	_ok(await _posicionar("arvore", cell_arv),
			"fantasma da arvore verde")
	await _cap("arvore-fantasma")
	_place().call("cancel_placement")
	await _esperar(6)
	_ok(_inv() == antes
			and int(_place().call("get_placed_count", "arvore")) == 0,
			"cancelar arvore nao cobra nem coloca")
	_ok(await _posicionar("arvore", cell_arv),
			"fantasma da arvore verde outra vez")
	await _confirmar()
	_ok(int(_place().call("get_placed_count", "arvore")) == 1,
			"arvore colocada uma vez")
	depois = _inv()
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 4
			and int(antes["folhas"]) - int(depois["folhas"]) == 6,
			"custo da arvore cobrado so ao Confirmar")
	var arv_entry := _entrada("arvore")
	var arv_body: Node3D = arv_entry["body"]
	malhas.clear()
	colisoes.clear()
	_contar(arv_body, malhas, colisoes)
	_ok(malhas.size() >= 6 and colisoes.size() >= 2,
			"arvore solida com malhas e proxies de colisao")
	var caixa_arv := _aabb(arv_body)
	print("AABB arvore producao: ", caixa_arv)
	_ok(absf(caixa_arv.position.y - 1.0) < 0.06
			and absf(caixa_arv.size.y - 6.60) < 0.20,
			"base da arvore rente ao terreno, 6,60 m")
	var arefs: Dictionary = arv_entry.get("refs", {})
	var copa: Node3D = arefs.get("copa")
	_ok(copa != null and arefs.get("luz_esq") != null
			and arefs.get("luz_dir") != null,
			"copa e luzes das lanternas presentes")
	var rot0 := copa.rotation.z
	await _esperar(40)
	_ok(absf(copa.rotation.z - rot0) > 0.002,
			"vento balanca a copa")
	_nino().position = Vector3(float(cell_arv.x) + 4.8, 1.0,
			float(cell_arv.y) - 0.5)
	_nino().velocity = Vector3.ZERO
	_nino().rotation.y = -PI / 2.0
	await _esperar(20)
	await _cap("arvore-escala", true)
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 22.0)
	await _esperar(18)
	var luz_esq: OmniLight3D = arefs.get("luz_esq")
	_ok(luz_esq != null and luz_esq.light_energy > 1.5,
			"lanternas acendem a noite (energia %.2f)"
			% (luz_esq.light_energy if luz_esq != null else -1.0))
	await _cap("arvore-noite", true)
	_main.get_node("CicloDiaNoite").call("set_time_of_day", 10.0)
	await _esperar(20)

	# ---------- Mover mesa e arvore ----------
	for kind in ["mesa", "arvore"]:
		var entry := _entrada(kind)
		var destino := _celula_livre(kind)
		# A celula livre pode ser a atual; deslocar ate diferir.
		var atual: Vector2i = entry["cell"]
		var tentativas := 0
		while destino == atual and tentativas < 40:
			destino += Vector2i(1, 0)
			if not bool(_place().call("_validate",
					destino, kind, 0)):
				destino = atual
			tentativas += 1
		_ok(destino != atual, "destino livre para mover " + kind)
		_nino().position = Vector3(float(destino.x), 1.0,
				float(destino.y) - _dist(kind))
		_nino().velocity = Vector3.ZERO
		_nino().rotation.y = 0.0
		await _esperar(6)
		_ok(bool(_place().call("start_move", kind,
				entry["body"], entry)),
				"comeca a mover " + kind)
		await _esperar(6)
		_ok(bool(_place().call("get_ghost_valid")),
				"fantasma de mover " + kind + " verde")
		await _confirmar()
		_ok(int(_place().call("get_placed_count", kind)) == 1
				and (_entrada(kind)["cell"] as Vector2i) == destino,
				kind + " movida sem duplicar")

	# ---------- Caverna sem duplicar + save/load ----------
	var cell_cav := _celula_livre("caverna")
	_ok(await _posicionar("caverna", cell_cav),
			"fantasma da caverna verde")
	await _confirmar()
	_ok(int(_place().call("get_placed_count", "caverna")) == 1,
			"caverna colocada uma vez (ja era producao)")
	var save: Dictionary = _place().call("get_save_data")
	var kinds_save: Array = []
	for e in save.get("placed", []):
		kinds_save.append(String(e[0]))
	for kind in ["mesa", "arvore", "caverna", "fogueira"]:
		_ok(kinds_save.count(kind) == 1,
				"save lista " + kind + " uma vez")
	_place().call("apply_save_data", save)
	await _esperar(40)
	for kind in ["mesa", "arvore", "caverna", "fogueira"]:
		_ok(int(_place().call("get_placed_count", kind)) == 1,
				"load reconstroi " + kind + " sem duplicar")
	# Save antigo sem mesa/arvore/caverna.
	_place().call("apply_save_data", {
		"placed": [["fogueira", cell_fogo.x, cell_fogo.y, 0]],
		"shelter": [8.0, -5.0, 0.0], "fire": [15.0, 5.0, 0.0]})
	await _esperar(18)
	_ok(int(_place().call("get_placed_count", "mesa")) == 0
			and int(_place().call("get_placed_count", "arvore")) == 0
			and int(_place().call("get_placed_count", "fogueira")) == 1,
			"save antigo sem mesa/arvore carrega intacto")
	# Recolocar para testar remover/reembolso.
	_ok(await _posicionar("mesa", _celula_livre("mesa")),
			"mesa outra vez para remover")
	await _confirmar()
	_ok(await _posicionar("arvore", _celula_livre("arvore")),
			"arvore outra vez para remover")
	await _confirmar()
	antes = _inv().duplicate()
	_ok(bool(_place().call("remove_placed", _entrada("arvore"))),
			"remover arvore")
	depois = _inv()
	_ok(int(depois["madeira"]) - int(antes["madeira"]) == 2
			and int(depois["folhas"]) - int(antes["folhas"]) == 3,
			"reembolso arvore metade: 2 Madeira + 3 Folhas")
	antes = depois.duplicate()
	_ok(bool(_place().call("remove_placed", _entrada("mesa"))),
			"remover mesa")
	depois = _inv()
	_ok(int(depois["madeira"]) - int(antes["madeira"]) == 3
			and int(depois["pedra"]) - int(antes["pedra"]) == 1
			and int(depois["sucata"]) == int(antes["sucata"]),
			"reembolso mesa metade: 3 Madeira + 1 Pedra")
	_nino().position = Vector3(0, 1, 8)
	_nino().velocity = Vector3.ZERO
	await _esperar(10)
	forte_e = _rec().call("get_survival_book_entry",
			"fogueira_forte")
	forte_st = _rec().call("get_survival_book_state", forte_e)
	_ok(String(forte_st.get("estado", "")) == "mesa",
			"sem mesa, Fogueira forte volta a travar")
	_ok(int(_main.get_node("Missoes").call("get_step_index"))
			== passo_missao,
			"missoes intactas durante a auditoria")

	print("ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
