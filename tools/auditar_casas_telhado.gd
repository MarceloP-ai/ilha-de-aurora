extends SceneTree
## Auditoria das casas com telhado no Livro (2026-12-20,
## 8 variantes da previa auditada 8,57 com verde/palha
## melhorados): entradas/custos/icones, atlas 4x4
## embutido, malhas corpo+frente/telhado com UV na celula,
## interior vazio com vao de porta e colisores de parede,
## fantasma valido/invalido, confirmar com toque real e
## gasto, cama encaixada ao fundo, fade frente/leste/
## telhado com o Nino dentro e reposicao opaca fora,
## abrigo registado (calor), save/load com kinds, save
## antigo sem casas, Mover com a cama e Remover com
## reembolso de metade, capturas dia/interior/noite.
## Xvfb nao e FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_casas_telhado.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/casas-telhado-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Casas := preload("res://scripts/casas_telhado.gd")
const AtlasDados := preload(
	"res://scripts/casas_telhado_atlas_dados.gd")

const KINDS := ["casa_telhado_ceramica",
	"casa_telhado_ardosia", "casa_telhado_palha",
	"casa_telhado_tabuas", "casa_telhado_verde",
	"casa_telhado_mansarda",
	"casa_telhado_piramide_palha", "casa_telhado_concavo"]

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


func _celula_valida(kind: String, excluir: Array = []) -> Vector2:
	for z in range(-20, 21):
		for x in range(-20, 21):
			var c := Vector2(x, z)
			if c in excluir:
				continue
			_teleportar(c + Vector2(0, 4))
			if _placement._validate(Vector2i(c), kind, 0):
				return c
	return Vector2.INF


func _entry_do_kind(kind: String) -> Dictionary:
	for p in _placement.get("_placed"):
		if String(p["kind"]) == kind:
			return p
	return {}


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

	# Malhas das 8 variantes: corpo+frente, UV na celula,
	# custo total contido (previa somava 2.836 tris macica;
	# oca com porta fica na mesma ordem de grandeza).
	var soma := 0
	for i in KINDS.size():
		var st: Dictionary = Casas.estatisticas(i)
		soma += int(st["triangulos"])
		print("METRICAS ", KINDS[i], " tris=",
			int(st["triangulos"]), " corpo=",
			int(st["tris_corpo"]), " frente=",
			int(st["tris_frente"]), " uv_fora=",
			int(st["uv_fora"]))
		_ok(int(st["triangulos"]) > 150
			and int(st["triangulos"]) < 900
			and int(st["uv_fora"]) == 0
			and int(st["nos"]) == 2
			and Casas.eh_casa(KINDS[i])
			and Casas.variante_do_kind(KINDS[i]) == i,
			"variante %s tris/UV/kind" % KINDS[i])
	_ok(soma < 4500, "soma das 8 variantes contida (%d)" % soma)
	var tex: Texture2D = AtlasDados.textura()
	_ok(tex != null and tex.get_width() == 2048
		and tex.get_height() == 2048,
		"atlas embutido 2048x2048 descodifica")

	# Colisores: 6 caixas de parede e o vao da porta livre.
	var cols := Casas.colisores()
	_ok(cols.size() == 6, "6 colisores de parede")
	var porta_livre := true
	for c in cols:
		var centro: Vector3 = c[0]
		var tam: Vector3 = c[1]
		if absf(-1.1 - centro.x) < tam.x * 0.5 \
				and absf(1.71 - centro.z) < tam.z * 0.5 \
				and centro.y - tam.y * 0.5 < 1.4:
			porta_livre = false
	_ok(porta_livre, "vao da porta sem colisor a altura do Nino")

	# Livro: 8 entradas, custos premium, icone de cada.
	var inventario: Node = _main.find_child(
		"Inventario", true, false)
	_ok(inventario != null, "inventario presente")
	for kind in KINDS:
		var entrada: Dictionary = \
			_resources.get_survival_book_entry(kind)
		var custo: Dictionary = _placement.get_cost(kind)
		var total := 0
		for k in custo:
			total += int(custo[k])
		_ok(not entrada.is_empty()
			and String(entrada.get("kind", "")) == "build"
			and String(entrada.get("icon", "")) == kind
			and total >= 14,
			"Livro/custo " + kind)
		if inventario != null:
			var icone: Control = inventario._icone(kind, 68)
			_ok(icone.get_child_count() > 0,
				"icone desenha " + kind)
			icone.free()
	_ok(_resources.get_survival_book_entry("abrigo") \
			.get("id", "") == "abrigo",
		"Cabana continua no Livro ao lado das casas")

	_resources.debug_set_inventory({"madeira": 99,
		"folhas": 99, "pedra": 99, "sucata": 99,
		"minerio": 99})
	_placement.clear_placed()
	await _frames(1)

	# As 8 variantes lado a lado (solidas directas, so
	# para a captura; validacao a serio vem a seguir).
	var base := _celula_valida(KINDS[0])
	print("CELULA CASA ", base)
	_ok(base != Vector2.INF, "existe celula valida para casa")
	if base == Vector2.INF:
		print("RESULTADO checks=", _checks,
			" erros=", _erros + 1)
		quit(1)
		return
	for i in KINDS.size():
		var c := Vector2i(int(base.x) + (i % 4) * 6,
			int(base.y) - (i / 4) * 7)
		_placement._build_solid(KINDS[i], c, 0)
	await _frames(2)
	_ok(_placement.get_placed_casas_count() == 8,
		"8 casas colocadas")
	_teleportar(base + Vector2(9, 6))
	_camera_para(Vector3(base.x + 7,
		Terreno.altura(base.x, base.y) + 1.0,
		base.y - 5.0), 21.0)
	await _captura("01-variantes-dia.png")
	_placement.clear_placed()
	await _frames(1)
	_ok(_placement.get_placed_casas_count() == 0,
		"limpar remove as casas e os abrigos")

	# Fantasma invalido nao cobra; valido cobra so no
	# Confirmar, com toque real no botao.
	_teleportar(Vector2(-13, -9))
	var antes: Dictionary = _resources.get_inventory()
	_ok(_placement.start_build(KINDS[0]),
		"entra em posicionar casa")
	_placement._update_ghost()
	_ok(not _placement.get_ghost_valid(),
		"fantasma vermelho em local invalido")
	_ok(not _placement.confirm_placement()
		and _resources.get_inventory() == antes,
		"confirmar invalido recusado sem cobrar")
	_placement.cancel_placement()
	_teleportar(base + Vector2(0, 3))
	antes = _resources.get_inventory()
	_ok(_placement.start_build(KINDS[0]),
		"posicionar casa no local valido")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid()
		and _placement.get("_ghost_cell") == Vector2i(base),
		"fantasma verde na celula pedida")
	_camera_para(Vector3(base.x,
		Terreno.altura(base.x, base.y) + 1.0, base.y), 9.0)
	await _captura("02-fantasma-verde.png")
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
	_ok(_placement.get_placed_casas_count() == 1,
		"toque no Confirmar posiciona a casa")
	var depois: Dictionary = _resources.get_inventory()
	_ok(int(antes["madeira"]) - int(depois["madeira"]) == 8
		and int(antes["pedra"]) - int(depois["pedra"]) == 6,
		"custo 8 Madeira + 6 Pedra so no Confirmar")

	var entry := _entry_do_kind(KINDS[0])
	var corpo: Node3D = entry["body"]
	_ok(absf(corpo.position.y
			- (Terreno.altura(base.x, base.y) - 0.20)) < 0.01,
		"corpo assenta a -0,20 (piso interior +0,07)")
	var formas := 0
	var nos_desenho := 0
	for filho in corpo.get_children():
		if filho is CollisionShape3D:
			formas += 1
		if filho is MeshInstance3D:
			nos_desenho += 1
	_ok(formas == 6 and nos_desenho == 2,
		"6 colisores e 2 nos de desenho na casa solida")
	var abrigos: Array = _placement.get_shelter_infos()
	var casa_abrigo := false
	for s in abrigos:
		if String(s.get("kind", "")) == KINDS[0]:
			casa_abrigo = true
			_ok(s["interior_half"] == Vector2(2.02, 1.62),
				"interior do abrigo 4,04x3,24")
	_ok(casa_abrigo, "casa registada como abrigo (calor)")

	# Cama encaixa encostada ao fundo, no piso interior.
	var resolvido: Dictionary = _placement._resolve_placement(
		Vector2i(base), "cama", 0)
	_ok(resolvido["pos"] == base + Vector2(0, -0.95)
		and resolvido["inside"] == corpo,
		"cama encaixa ao fundo da casa")
	_placement._build_solid("cama", Vector2i(base), 0,
		resolvido["pos"])
	await _frames(1)
	var camas: Array = _resources.get_bed_positions()
	_ok(camas.size() >= 1, "cama colocada dentro da casa")
	var cama_pos: Vector3 = camas[camas.size() - 1]
	_ok(absf(cama_pos.y
			- (Terreno.altura(base.x, base.y) + 0.07)) < 0.02,
		"cama no piso interior (+0,07)")

	# Fade: Nino dentro -> frente/telhado alfa baixo;
	# fora -> alfa 1 e material opaco reposto.
	var frente := corpo.get_node("FrenteTelhado") \
		as MeshInstance3D
	_teleportar(base + Vector2(0.3, 0.55))
	_nino.position.y = Terreno.altura(base.x, base.y) + 0.07
	for i in 12:
		_main._update_roof_fade(0.1)
	var mat_fade := frente.material_override as ShaderMaterial
	_ok(mat_fade != null
		and float(mat_fade.get_shader_parameter("alfa")) < 0.2,
		"dentro da casa frente/telhado desvanecem")
	_camera_para(Vector3(base.x,
		Terreno.altura(base.x, base.y) + 1.0, base.y), 9.0)
	await _captura("03-interior-fade.png")
	_teleportar(base + Vector2(0, 4))
	for i in 12:
		_main._update_roof_fade(0.1)
	_ok(frente.material_override == Casas.material(),
		"fora da casa material opaco reposto")

	# Noite a serio (22h) + rim.
	(_main.get_node("CicloDiaNoite") as Node) \
		.set_time_of_day(22.0)
	Casas.definir_rim_noite(0.8)
	_teleportar(base + Vector2(2.5, 4.5))
	_camera_para(Vector3(base.x,
		Terreno.altura(base.x, base.y) + 1.0, base.y), 9.0)
	await _captura("04-casa-noite.png")
	Casas.definir_rim_noite(0.0)
	(_main.get_node("CicloDiaNoite") as Node) \
		.set_time_of_day(8.0)

	# Save/load repoe casa e cama; save antigo sem casas
	# carrega; save novo volta a repor.
	var save: Dictionary = _placement.get_save_data()
	var kinds_save := {}
	for entrada_save in save["placed"]:
		kinds_save[String(entrada_save[0])] = true
	_ok(kinds_save.has(KINDS[0]),
		"save guarda o kind da casa")
	_placement.clear_placed()
	await _frames(1)
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_casas_count() == 1,
		"save/load repoe a casa")
	entry = _entry_do_kind(KINDS[0])
	corpo = entry["body"]
	var save_antigo := {"placed": [["bloco_grama",
		int(base.x), int(base.y), 90]],
		"shelter": save["shelter"], "fire": save["fire"]}
	_placement.apply_save_data(save_antigo)
	await _frames(1)
	_ok(_placement.get_placed_casas_count() == 0
		and _placement.get_placed_count("bloco_grama") == 1,
		"save antigo sem casas carrega")
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_casas_count() == 1,
		"save novo repoe a casa apos save antigo")
	entry = _entry_do_kind(KINDS[0])
	corpo = entry["body"]

	# Mover: casa e cama acompanham, sem cobrar.
	var destino := _celula_valida(KINDS[0], [base])
	_ok(destino != Vector2.INF and destino != base,
		"ha destino livre para Mover a casa")
	camas = _resources.get_bed_positions()
	var cama_antes: Vector3 = camas[camas.size() - 1]
	_teleportar(destino + Vector2(0, 3))
	antes = _resources.get_inventory()
	_ok(_placement.start_move(KINDS[0], corpo, entry),
		"entra em Mover casa")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid()
		and _placement.get("_ghost_cell") == Vector2i(destino),
		"fantasma de Mover valido no destino")
	_ok(_placement.confirm_placement(), "Mover confirma")
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	_ok(Vector2(corpo.position.x, corpo.position.z) == destino
		and _resources.get_inventory() == antes,
		"Mover muda a casa de sitio sem cobrar")
	camas = _resources.get_bed_positions()
	var cama_depois: Vector3 = camas[camas.size() - 1]
	_ok(absf((cama_depois.x - cama_antes.x)
			- (destino.x - base.x)) < 0.01
		and absf((cama_depois.z - cama_antes.z)
			- (destino.y - base.y)) < 0.01,
		"cama acompanha a casa no Mover")

	# Remover reembolsa metade (4 Madeira + 3 Pedra).
	antes = _resources.get_inventory()
	_ok(_placement.remove_placed(entry), "remover funciona")
	depois = _resources.get_inventory()
	_ok(int(depois["madeira"]) - int(antes["madeira"]) == 4
		and int(depois["pedra"]) - int(antes["pedra"]) == 3,
		"remover reembolsa metade (4 Madeira + 3 Pedra)")
	await _frames(1)
	_ok(_placement.get_placed_casas_count() == 0,
		"casa removida da lista e dos abrigos")

	# Sem recursos nao posiciona e o Livro avisa.
	_resources.debug_set_inventory({"madeira": 0,
		"folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _placement.start_build(KINDS[0]),
		"sem recursos nao posiciona casa")
	var estado: Dictionary = \
		_resources.get_survival_book_state(
			_resources.get_survival_book_entry(KINDS[0]))
	_ok(String(estado.get("estado", "")) == "falta",
		"Livro avisa que faltam materiais")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
