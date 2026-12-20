extends SceneTree
## Auditoria dos blocos de agua no Livro (2026-12-19,
## 8 variantes): entradas/custos/icones, atlas 4x4
## embutido, metricas exatas da previa (soma 1.136
## tris), alfa por variante, omissao de faces entre
## vizinhos (unidade + mosaico 3x3 no jogo + fantasma
## encostado + cancelar repoe), rotacao de vizinhos,
## bloco cercado vazio, fantasma valido/invalido,
## confirmar com toque real e gasto, colisao 1x1x1
## sem sombra solida, mosaico agua+grama+areia+pedra
## encostado sem margem, save/load com kinds e faces
## preservados, save antigo sem agua, Mover/Remover
## com reconstrucao de vizinhos e reembolso, capturas
## dia/noite. Xvfb nao e FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_bloco_agua.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/bloco-agua-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const BlocoAgua := preload("res://scripts/bloco_agua.gd")
const AtlasDados := preload("res://scripts/bloco_agua_atlas_dados.gd")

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
	for z in range(6, 19):
		for x in range(-18, 19):
			var centro := Vector2(x, z)
			var livre := true
			for dz in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var c := centro + Vector2(dx, dz)
					_teleportar(c + Vector2(0, 2))
					if not _placement._validate(
							Vector2i(c), "bloco_agua_turquesa", 0):
						livre = false
			if livre:
				return centro
	return Vector2.INF


func _entry_na_celula(cell: Vector2i) -> Dictionary:
	for p in _placement.get("_placed"):
		if Vector2i(p["cell"]) == cell:
			return p
	return {}


func _laterais(entry: Dictionary) -> int:
	var refs: Dictionary = entry.get("refs", {})
	var modelo := refs.get("modelo") as MeshInstance3D
	if modelo == null:
		return -1
	return BlocoAgua.contar_triangulos(modelo.mesh, "lateral")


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

	# Malhas das 8 variantes: custos exatos da previa
	# auditada, UV dentro da celula e alfa ordenado
	# rasa < turquesa < profunda, todas translucidas.
	var variantes := ["A_turquesa", "B_classica",
		"C_profunda", "D_rasa", "E_correnteza",
		"F_espuma", "G_lume", "H_queda"]
	var tris_esperados := [136, 116, 104, 130, 164, 188, 118, 180]
	_ok(BlocoAgua.VARIANTES == variantes,
		"variantes A_turquesa..H_queda na ordem")
	var soma := 0
	for i in variantes.size():
		var mv: Dictionary = BlocoAgua.metricas(variantes[i])
		soma += int(mv["tris"])
		print("METRICAS ", variantes[i], " tris=", int(mv["tris"]),
			" uv_fora=", int(mv["uv_fora_celula"]),
			" alfa=", float(mv["alfa"]))
		_ok(int(mv["tris"]) == tris_esperados[i]
			and int(mv["uv_fora_celula"]) == 0,
			"variante %s tris/UV da previa" % variantes[i])
	_ok(soma == 1136, "soma das 8 variantes = 1136 tris (%d)" % soma)
	var alfa_rasa := float(BlocoAgua.metricas("D_rasa")["alfa"])
	var alfa_turq := float(BlocoAgua.metricas("A_turquesa")["alfa"])
	var alfa_prof := float(BlocoAgua.metricas("C_profunda")["alfa"])
	_ok(alfa_rasa < alfa_turq and alfa_turq < alfa_prof
		and alfa_prof < 0.92 and alfa_rasa > 0.25,
		"alfa rasa<turquesa<profunda translucido")
	var aabb: AABB = BlocoAgua.metricas()["aabb"]
	_ok(aabb.position.y > -0.01 and aabb.size.y > 0.90
		and aabb.size.y < 1.0 and aabb.size.x > 0.99
		and aabb.size.x < 1.01 and aabb.size.z > 0.99
		and aabb.size.z < 1.01,
		"aabb 1x1 assente, superficie abaixo da borda")
	var tex: Texture2D = AtlasDados.textura()
	_ok(tex != null and tex.get_width() == 2304
		and tex.get_height() == 2304,
		"atlas embutido 2304x2304 descodifica")
	_ok(float(BlocoAgua.material("G_lume") \
			.get_shader_parameter("emissao_noite")) > 0.9,
		"lume com emissao noturna")

	# Vizinhos (unidade): lateral isolada 24 tris
	# (4 lados x 3 linhas x 2), cada vizinho omite 6,
	# centro de grade sem laterais, topo/fundo entre
	# empilhados omitidos e cercado vazio sem erro.
	var isolado: Dictionary = BlocoAgua.dados("A_turquesa")
	_ok(BlocoAgua.contar_triangulos(isolado["mesh"], "lateral") == 24
		and BlocoAgua.contar_triangulos(isolado["mesh"], "topo") == 50
		and BlocoAgua.contar_triangulos(isolado["mesh"], "fundo") == 2,
		"isolado lateral/topo/fundo 24/50/2")
	var um_vizinho: Dictionary = BlocoAgua.dados(
		"A_turquesa", {"px": true})
	_ok(BlocoAgua.contar_triangulos(um_vizinho["mesh"], "lateral") == 18,
		"um vizinho omite uma lateral (18)")
	var centro_grade: Dictionary = BlocoAgua.dados("A_turquesa",
		{"px": true, "nx": true, "pz": true, "nz": true})
	_ok(BlocoAgua.contar_triangulos(centro_grade["mesh"], "lateral") == 0
		and BlocoAgua.contar_triangulos(centro_grade["mesh"], "topo") == 50,
		"centro de grade sem laterais, topo exposto")
	var com_acima: Dictionary = BlocoAgua.dados(
		"A_turquesa", {"py": true})
	_ok(BlocoAgua.contar_triangulos(com_acima["mesh"], "topo") == 0
		and BlocoAgua.contar_triangulos(com_acima["mesh"], "espuma") == 0,
		"agua acima omite topo e espuma")
	var com_abaixo: Dictionary = BlocoAgua.dados(
		"A_turquesa", {"ny": true})
	_ok(BlocoAgua.contar_triangulos(com_abaixo["mesh"], "fundo") == 0,
		"agua abaixo omite fundo")
	var cercado: Dictionary = BlocoAgua.dados("A_turquesa",
		{"px": true, "nx": true, "py": true, "ny": true,
		"pz": true, "nz": true})
	_ok(int(cercado["tris"]) == 0
		and (cercado["mesh"] as Mesh).get_surface_count() == 0,
		"bloco cercado gera malha vazia")
	var locais := BlocoAgua.vizinhos_locais({"px": true}, 1)
	_ok(bool(locais.get("pz", false))
		and not bool(locais.get("px", false)),
		"rotacao 90 graus converte vizinho do mundo")

	# Livro: 8 entradas, custo 2 Folhas + 1 Madeira,
	# icone de cada; kind <-> variante coerentes.
	var kinds := ["bloco_agua_turquesa",
		"bloco_agua_classica", "bloco_agua_profunda",
		"bloco_agua_rasa", "bloco_agua_correnteza",
		"bloco_agua_espuma", "bloco_agua_lume",
		"bloco_agua_queda"]
	var inventario: Node = _main.get_node_or_null("Inventario")
	if inventario == null:
		inventario = _main.find_child("Inventario", true, false)
	_ok(inventario != null, "inventario presente")
	for i in kinds.size():
		var kind: String = kinds[i]
		var entrada: Dictionary = \
			_resources.get_survival_book_entry(kind)
		var custo: Dictionary = _placement.get_cost(kind)
		_ok(not entrada.is_empty()
			and String(entrada.get("kind", "")) == "build"
			and String(entrada.get("icon", "")) == kind
			and int(custo.get("folhas", 0)) == 2
			and int(custo.get("madeira", 0)) == 1
			and custo.size() == 2
			and BlocoAgua.eh_bloco_agua(kind)
			and BlocoAgua.variante_do_kind(kind) == variantes[i],
			"Livro/custo " + kind)
		if inventario != null:
			var icone: Control = inventario._icone(kind, 68)
			_ok(icone.get_child_count() > 0,
				"icone desenha " + kind)
			icone.free()
	_ok(_resources.get_survival_book_entry("bloco_pedra_rustica") \
			.get("id", "") == "bloco_pedra_rustica",
		"pedra continua no Livro ao lado da agua")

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

	# Fantasma invalido nao cobra; valido cobra so no
	# Confirmar, com toque real no botao.
	_teleportar(Vector2(-13, -9))
	var antes: Dictionary = _resources.get_inventory()
	_ok(_placement.start_build("bloco_agua_turquesa"),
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
	_ok(_placement.start_build("bloco_agua_turquesa"),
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
	_ok(_placement.get_placed_agua_count() == 1,
		"toque no Confirmar posiciona")
	var depois: Dictionary = _resources.get_inventory()
	_ok(int(antes["folhas"]) - int(depois["folhas"]) == 2
		and int(antes["madeira"]) - int(depois["madeira"]) == 1,
		"custo 2 Folhas + 1 Madeira so no Confirmar")

	# Colisao caixa 1x1x1, base no terreno, sem sombra
	# solida e ordenacao pelo centro do AABB.
	var entry_centro := _entry_na_celula(Vector2i(centro))
	var corpo: Node3D = entry_centro["body"]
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
	var modelo_centro := (entry_centro["refs"] as Dictionary) \
		.get("modelo") as MeshInstance3D
	_ok(modelo_centro != null
		and modelo_centro.cast_shadow \
			== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		and modelo_centro.sorting_use_aabb_center,
		"sem sombra solida, ordenacao AABB")
	await _captura("02-turquesa-dia-nino.png")

	# Mosaico 3x3: centro turquesa, 7 variantes de agua
	# e um bloco de grama encostados sem margem, com
	# rotacoes variadas. Centro fica sem laterais;
	# cantos de agua com 12, bordas com 6.
	var vizinhos := ["bloco_grama_florido",
		"bloco_agua_classica", "bloco_agua_profunda",
		"bloco_agua_rasa", "bloco_agua_correnteza",
		"bloco_agua_espuma", "bloco_agua_lume",
		"bloco_agua_queda"]
	var vizinhos_ok := true
	var idx_vizinho := 0
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dz == 0:
				continue
			var c := centro + Vector2(dx, dz)
			_teleportar(c + Vector2(0, 2))
			if not _placement._validate(
					Vector2i(c), vizinhos[idx_vizinho], 0):
				vizinhos_ok = false
			_placement._build_solid(vizinhos[idx_vizinho],
				Vector2i(c), (dx + dz + 4) * 90 % 360)
			idx_vizinho += 1
	_ok(vizinhos_ok, "vizinhos encostados validam sem margem")
	_ok(_placement.get_placed_agua_count() == 8
		and _placement.get_placed_grama_count() == 1,
		"mosaico 3x3 agua+grama colocado")
	entry_centro = _entry_na_celula(Vector2i(centro))
	_ok(_laterais(entry_centro) == 0,
		"centro do mosaico sem faces internas")
	_ok(_laterais(_entry_na_celula(
			Vector2i(centro) + Vector2i(1, 1))) == 12
		and _laterais(_entry_na_celula(
			Vector2i(centro) + Vector2i(1, 0))) == 6,
		"canto 12 e borda 6 laterais no mosaico")

	# Areia e pedra encostam por fora do mosaico.
	var extras := ["bloco_areia_praia", "bloco_pedra_rustica"]
	var extras_ok := true
	for extra in extras:
		var celula_extra := Vector2.INF
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if maxi(absi(dx), absi(dz)) != 2:
					continue
				var c := centro + Vector2(dx, dz)
				_teleportar(c + Vector2(0, 2))
				if celula_extra == Vector2.INF \
						and _placement._validate(
							Vector2i(c), extra, 0):
					celula_extra = c
		if celula_extra == Vector2.INF:
			extras_ok = false
		else:
			_placement._build_solid(extra,
				Vector2i(celula_extra), 0)
	_ok(extras_ok and _placement.get_placed_areia_count() == 1
		and _placement.get_placed_pedra_count() == 1,
		"areia e pedra encostam no mosaico de agua")
	_teleportar(centro + Vector2(0, 3.2))
	_camera_para(Vector3(centro.x,
		Terreno.altura(centro.x, centro.y) + 0.5, centro.y), 8.0)
	await _captura("03-mosaico-variantes-dia.png")

	# Fantasma encostado: omite a propria face e a do
	# vizinho solido; cancelar repoe a face do vizinho.
	var celula_fantasma := Vector2.INF
	var entry_vizinha := {}
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if maxi(absi(dx), absi(dz)) != 2:
				continue
			var c := centro + Vector2(dx, dz)
			_teleportar(c + Vector2(0, 2))
			if celula_fantasma != Vector2.INF \
					or not _placement._validate(
						Vector2i(c), "bloco_agua_turquesa", 0):
				continue
			for passo in [Vector2i(1, 0), Vector2i(-1, 0),
					Vector2i(0, 1), Vector2i(0, -1)]:
				var vizinha := _entry_na_celula(
					Vector2i(c) + passo)
				if not vizinha.is_empty() and BlocoAgua \
						.eh_bloco_agua(String(vizinha["kind"])):
					celula_fantasma = c
					entry_vizinha = vizinha
					break
	_ok(celula_fantasma != Vector2.INF,
		"ha celula livre encostada ao mosaico")
	if celula_fantasma != Vector2.INF:
		var laterais_antes := _laterais(entry_vizinha)
		_teleportar(celula_fantasma + Vector2(0, 2))
		_ok(_placement.start_build("bloco_agua_turquesa"),
			"fantasma encostado entra")
		_placement._update_ghost()
		var refs_fantasma: Dictionary = \
			_placement.get("_ghost_agua_refs")
		var modelo_fantasma := refs_fantasma.get("modelo") \
			as MeshInstance3D
		_ok(_placement.get_ghost_valid()
			and modelo_fantasma != null
			and BlocoAgua.contar_triangulos(
				modelo_fantasma.mesh, "lateral") < 24,
			"fantasma omite face encostada")
		_ok(_laterais(entry_vizinha) == laterais_antes - 6,
			"vizinho omite face para o fantasma")
		await _captura("05-fantasma-vizinho.png")
		_placement.cancel_placement()
		_ok(_laterais(entry_vizinha) == laterais_antes,
			"cancelar repoe a face do vizinho")

	# Save/load repoe blocos, kinds e faces omitidas.
	var save: Dictionary = _placement.get_save_data()
	_placement.clear_placed()
	await _frames(1)
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_agua_count() == 8
		and _placement.get_placed_grama_count() == 1
		and _placement.get_placed_areia_count() == 1
		and _placement.get_placed_pedra_count() == 1,
		"save/load repoe os blocos")
	_ok(_laterais(_entry_na_celula(Vector2i(centro))) == 0,
		"save/load mantem faces internas omitidas")
	var kinds_save := {}
	for entrada_save in save["placed"]:
		kinds_save[String(entrada_save[0])] = true
	var kinds_preservados := kinds_save.size() == 11
	for kind in kinds:
		if not kinds_save.has(kind):
			kinds_preservados = false
	_ok(kinds_preservados
		and kinds_save.has("bloco_grama_florido")
		and kinds_save.has("bloco_areia_praia")
		and kinds_save.has("bloco_pedra_rustica"),
		"save preserva kinds agua+grama+areia+pedra")
	var save_antigo := {"placed": [["bloco_grama",
		int(centro.x), int(centro.y), 90],
		["bloco_areia_praia",
		int(centro.x) + 1, int(centro.y), 0]],
		"shelter": save["shelter"], "fire": save["fire"]}
	_placement.apply_save_data(save_antigo)
	await _frames(1)
	_ok(_placement.get_placed_count("bloco_grama") == 1
		and _placement.get_placed_areia_count() == 1
		and _placement.get_placed_agua_count() == 0,
		"save antigo sem agua carrega")
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_agua_count() == 8,
		"save novo repoe mosaico apos save antigo")

	# Noite a serio (22h) + rim; lume no mosaico.
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(22.0)
	BlocoAgua.definir_rim_noite(0.8)
	_teleportar(centro + Vector2(0, 3.2))
	_camera_para(Vector3(centro.x,
		Terreno.altura(centro.x, centro.y) + 0.5, centro.y), 8.0)
	await _captura("04-mosaico-variantes-noite.png")
	BlocoAgua.definir_rim_noite(0.0)
	(_main.get_node("CicloDiaNoite") as Node).set_time_of_day(8.0)

	# Mover o canto (queda): vizinhos ortogonais do
	# sitio original recuperam a face, o movido fica
	# isolado e nao cobra. Remover reembolsa 1 Folha.
	var entry_canto := _entry_na_celula(
		Vector2i(centro) + Vector2i(1, 1))
	var entry_leste := _entry_na_celula(
		Vector2i(centro) + Vector2i(1, 0))
	var laterais_leste_antes := _laterais(entry_leste)
	var destino := Vector2.INF
	for dz in range(-4, 5):
		for dx in range(3, 9):
			var c := centro + Vector2(dx, dz)
			_teleportar(c + Vector2(0, 2))
			if destino == Vector2.INF and _placement._validate(
					Vector2i(c), "bloco_agua_queda", 0):
				destino = c
	_ok(destino != Vector2.INF, "ha destino livre para Mover")
	_teleportar(destino + Vector2(0, 2))
	antes = _resources.get_inventory()
	_ok(_placement.start_move("bloco_agua_queda",
		entry_canto["body"], entry_canto), "entra em Mover")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid(), "fantasma de Mover valido")
	_ok(_laterais(entry_leste) == laterais_leste_antes + 6,
		"esconder original repoe face do vizinho")
	_ok(_placement.confirm_placement(), "Mover confirma")
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	corpo = entry_canto["body"]
	_ok(Vector2(corpo.position.x, corpo.position.z) == destino
		and _resources.get_inventory() == antes,
		"Mover muda de sitio sem cobrar")
	_ok(_laterais(entry_canto) == 24
		and _laterais(entry_leste) == laterais_leste_antes + 6,
		"movido isolado e vizinhos reconstruidos")
	antes = _resources.get_inventory()
	_ok(_placement.remove_placed(entry_canto), "remover funciona")
	depois = _resources.get_inventory()
	_ok(int(depois["folhas"]) - int(antes["folhas"]) == 1
		and int(depois["madeira"]) - int(antes["madeira"]) == 0,
		"remover reembolsa metade (1 Folha)")
	await _frames(1)
	_ok(_placement.get_placed_agua_count() == 7,
		"removido da lista")

	# Sem recursos nao posiciona e o Livro avisa.
	_resources.debug_set_inventory({"madeira": 0, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _placement.start_build("bloco_agua_turquesa"),
		"sem recursos nao posiciona")
	var estado: Dictionary = _resources.get_survival_book_state(
		_resources.get_survival_book_entry("bloco_agua_turquesa"))
	_ok(String(estado.get("estado", "")) == "falta",
		"Livro avisa que faltam materiais")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
