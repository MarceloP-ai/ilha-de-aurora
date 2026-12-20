extends SceneTree
## Auditoria dos muros em producao (2026-12-19, 8 variantes
## x 5 pecas da previa auditada 87/87): malhas/custos/UV/
## assinatura de material das 40 pecas, atlas embutido,
## Livro com 8 entradas + seletor de peca (toque real),
## fantasma valido/invalido sem colisao, confirmar com
## gasto (toque real) e continuar a posicionar, adjacencia
## na grelha de 2 m (linha/canto/T/extremidade/portao,
## rotacoes), patio fechado, colisao por raios, portao
## abrir/fechar pelo menu (toque real) com folha a colidir,
## save/load com portao aberto, save antigo, Mover/Remover
## com reembolso, retangulos do lobo e capturas dia/noite.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_muros.gd -- --capturas

const SAIDA := "/home/hatch/workspace/godot/muros-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Muros := preload("res://scripts/muros.gd")
const AtlasDados := preload("res://scripts/muros_atlas_dados.gd")

const VARIANTES := ["pedra_rustica", "pedra_aparelhada",
	"tabuas", "taipa", "tijolo", "ruina", "bambu", "palicada"]
const PECAS := ["reto", "canto", "juncao_t", "extremidade",
	"portao"]
const FAMILIA := {"pedra_rustica": "pedra",
	"pedra_aparelhada": "pedra", "tabuas": "madeira",
	"taipa": "taipa", "tijolo": "pedra", "ruina": "pedra",
	"bambu": "bambu", "palicada": "madeira"}

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _nino: Node3D
var _placement: Node
var _resources: Node
var _inventario: Node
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


func _toque(botao: Control) -> void:
	for premido in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = botao.get_global_rect().get_center()
		ev.pressed = premido
		Input.parse_input_event(ev)
		await _frames(5)


func _custo_esperado(variante: String, peca: String) -> Dictionary:
	match String(FAMILIA[variante]):
		"pedra":
			return {"reto": {"pedra": 3}, "canto": {"pedra": 4},
				"juncao_t": {"pedra": 4},
				"extremidade": {"pedra": 3},
				"portao": {"pedra": 4, "madeira": 2,
					"sucata": 1}}[peca]
		"madeira":
			return {"reto": {"madeira": 2},
				"canto": {"madeira": 3},
				"juncao_t": {"madeira": 3},
				"extremidade": {"madeira": 2},
				"portao": {"madeira": 4, "sucata": 1}}[peca]
		"taipa":
			return {"reto": {"madeira": 2, "folhas": 2},
				"canto": {"madeira": 3, "folhas": 2},
				"juncao_t": {"madeira": 3, "folhas": 2},
				"extremidade": {"madeira": 2, "folhas": 2},
				"portao": {"madeira": 4, "folhas": 2,
					"sucata": 1}}[peca]
		_:
			return {"reto": {"madeira": 2, "folhas": 1},
				"canto": {"madeira": 3, "folhas": 1},
				"juncao_t": {"madeira": 3, "folhas": 1},
				"extremidade": {"madeira": 2, "folhas": 1},
				"portao": {"madeira": 4, "folhas": 1,
					"sucata": 1}}[peca]


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	var params := PhysicsRayQueryParameters3D.create(de, ate,
		0xFFFFFFFF, [_nino.get_rid()])
	return _main.get_world_3d().direct_space_state \
		.intersect_ray(params)


func _pecas_patio(origem: Vector2) -> Array:
	# [kind, celula, rot] do patio 4x4 com portao a sul.
	# (8x6 nao cabe valido no mapa: nos/planura.)
	var x := origem.x
	var z := origem.y
	return [
		["muro_pedra_rustica_canto", Vector2(x, z), 0],
		["muro_pedra_rustica_portao", Vector2(x + 2, z), 0],
		["muro_pedra_rustica_canto", Vector2(x + 4, z), 90],
		["muro_pedra_rustica_reto", Vector2(x + 4, z - 2), 90],
		["muro_pedra_rustica_canto", Vector2(x + 4, z - 4), 180],
		["muro_pedra_rustica_reto", Vector2(x + 2, z - 4), 0],
		["muro_pedra_rustica_canto", Vector2(x, z - 4), 270],
		["muro_pedra_rustica_reto", Vector2(x, z - 2), 90],
	]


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
	_inventario = _main.get_node_or_null("Inventario")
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

	# 40 malhas: tris, UV, assinatura, limites da grelha.
	var soma_tris := 0
	for variante in VARIANTES:
		var linha: String = variante + ":"
		for peca in PECAS:
			var d: Dictionary = Muros.dados(variante, peca)
			soma_tris += int(d["tris"])
			linha += " %s=%d" % [peca, int(d["tris"])]
			var aabb: AABB = d["aabb"]
			var grelha := true
			if peca == "reto":
				grelha = aabb.position.x >= -1.04 \
					and aabb.end.x <= 1.04
			elif peca == "canto":
				grelha = aabb.end.x <= 1.04 \
					and aabb.position.z >= -1.04
			elif peca == "juncao_t":
				grelha = aabb.end.z <= 1.04 \
					and aabb.position.x >= -1.04 \
					and aabb.end.x <= 1.04
			elif peca == "extremidade":
				grelha = aabb.position.x >= -1.04 \
					and aabb.end.x <= 0.70
			elif peca == "portao":
				grelha = aabb.size.y > 3.0
			var previa := String(
				Muros.VARIANTES_KIND[variante])
			var assinatura := true
			for cel in Muros.ASSINATURA_FIXO[previa]:
				if int(cel) not in d["celulas"]:
					assinatura = false
			if peca == "portao":
				for cel in Muros.ASSINATURA_FOLHA[previa]:
					if int(cel) not in d["celulas_folha"]:
						assinatura = false
			_ok(int(d["tris"]) > 0 and int(d["uv_fora"]) == 0
				and assinatura and grelha
				and aabb.position.y >= -0.02,
				"malha %s/%s tris/UV/assinatura/grelha"
				% [variante, peca])
		print("TRIS ", linha)
	print("TRIS soma 40 pecas=", soma_tris)
	var tex: Texture2D = AtlasDados.textura()
	_ok(tex != null and tex.get_width() == 2304
		and tex.get_height() == 2304,
		"atlas embutido 2304x2304 descodifica")

	# Custos dos 40 kinds.
	for variante in VARIANTES:
		for peca in PECAS:
			var kind := Muros.kind_de(variante, peca)
			_ok(_placement.get_cost(kind)
				== _custo_esperado(variante, peca),
				"custo " + kind)

	# Livro: 8 entradas de variante, sem cerca, com corda.
	var entradas: Array = _resources.get_survival_book_entries()
	var muros_livro := 0
	var tem_cerca := false
	var tem_corda := false
	for e in entradas:
		if String(e.get("kind", "")) == "muro":
			muros_livro += 1
		if String(e.get("id", "")) == "cerca":
			tem_cerca = true
		if String(e.get("id", "")) == "corda" \
				and String(e.get("kind", "")) == "breve":
			tem_corda = true
	_ok(muros_livro == 8, "Livro tem 8 entradas de muro")
	_ok(not tem_cerca, "placeholder cerca removido do Livro")
	_ok(tem_corda, "corda continua em breve")
	_ok(_inventario != null, "inventario presente")
	for variante in VARIANTES:
		var entrada: Dictionary = \
			_resources.get_survival_book_entry("muro_" + variante)
		_ok(String(entrada.get("kind", "")) == "muro"
			and entrada.get("cost", {})
				== _custo_esperado(variante, "reto"),
			"Livro entrada/custo reto muro_" + variante)
		if _inventario != null:
			for icone_id in ["muro_" + variante,
					"muro_" + variante + "_portao",
					"muro_" + variante + "_canto"]:
				var icone: Control = _inventario._icone(
					icone_id, 68)
				_ok(icone.get_child_count() > 0,
					"icone desenha " + icone_id)
				icone.free()

	_resources.debug_set_inventory({"madeira": 99, "folhas": 99,
		"pedra": 99, "sucata": 99, "minerio": 99})
	_placement.clear_placed()
	await _frames(1)

	# Seletor de peca no detalhe, com toque real.
	if _inventario != null:
		_main.set_process(true)
		await _frames(3)
		_ok(_inventario.open_inventory("livro"),
			"abre Livro")
		_inventario.selecionar_craft("muro_pedra_rustica")
		await _frames(3)
		var seletor: Control = _inventario.get("_peca_row")
		_ok(seletor != null and seletor.visible,
			"seletor de peca visivel no muro")
		var btns: Dictionary = _inventario.get("_peca_btns")
		_ok(btns.size() == 5, "seletor tem 5 botoes")
		await _toque(btns["portao"])
		await _frames(3)
		_ok(String(_inventario.get("_peca_muro")) == "portao",
			"toque no seletor escolhe Portao")
		var efetiva: Dictionary = _inventario._entry_efetiva(
			_resources.get_survival_book_entry(
				"muro_pedra_rustica"))
		_ok(String(efetiva.get("id", ""))
				== "muro_pedra_rustica_portao"
			and efetiva.get("cost", {})
				== _custo_esperado("pedra_rustica", "portao"),
			"kind/custo compostos do portao")
		_camera_para(_nino.position + Vector3(0, 1.5, 0), 11.0)
		await _captura("01-livro-seletor-portao.png")
		var moldura: Control = _inventario.get("_frame")
		var rect_m := moldura.get_global_rect()
		_ok(rect_m.position.x >= 0.0 and rect_m.end.x <= 1280.0
			and rect_m.end.y <= 720.0,
			"detalhe com seletor cabe em 1280x720 "
			+ str(rect_m))
		await _toque(btns["reto"])
		_inventario.close_inventory(true)
		await _frames(3)
		_main.set_process(false)

	# Fantasma invalido nao cobra nem tem colisao.
	_teleportar(Vector2(-13, -9))
	var antes: Dictionary = _resources.get_inventory()
	_ok(_placement.start_build("muro_pedra_rustica_reto"),
		"entra em posicionar muro")
	_placement._update_ghost()
	_ok(not _placement.get_ghost_valid(),
		"fantasma vermelho em local invalido")
	var fantasma: Node = _placement.get("_ghost")
	var colisoes := 0
	var malhas := 0
	for no in fantasma.find_children("*", "", true, false):
		if no is CollisionShape3D:
			colisoes += 1
		if no is MeshInstance3D:
			malhas += 1
	_ok(malhas == 1 and colisoes == 0,
		"fantasma reto 1 malha sem colisao")
	_ok(not _placement.confirm_placement()
		and _resources.get_inventory() == antes,
		"confirmar invalido recusado sem cobrar")
	_placement.cancel_placement()
	# Fantasma do portao: 2 malhas, folha presente, sem colisao.
	_ok(_placement.start_build("muro_tabuas_portao"),
		"posicionar fantasma de portao")
	fantasma = _placement.get("_ghost")
	colisoes = 0
	malhas = 0
	for no in fantasma.find_children("*", "", true, false):
		if no is CollisionShape3D:
			colisoes += 1
		if no is MeshInstance3D:
			malhas += 1
	_ok(malhas == 2 and colisoes == 0
		and fantasma.get_node_or_null("FolhaPivot") != null,
		"fantasma portao 2 malhas + FolhaPivot sem colisao")
	_placement.cancel_placement()

	# Adjacencia T + reto + extremidade numa fila real.
	var fila := Vector2.INF
	for z in range(2, 18):
		for x in range(-18, 12):
			var ok_fila := true
			for teste in [["muro_tabuas_juncao_t",
					Vector2(x, z), 0],
					["muro_tabuas_reto", Vector2(x + 2, z), 0],
					["muro_tabuas_extremidade",
						Vector2(x + 4, z), 0],
					["muro_tabuas_reto", Vector2(x, z + 2), 90]]:
				_teleportar(Vector2(teste[1]) + Vector2(0, 4))
				if not _placement._validate(
						Vector2i(teste[1]),
						String(teste[0]), int(teste[2])):
					ok_fila = false
					break
			if ok_fila:
				fila = Vector2(x, z)
				break
		if fila != Vector2.INF:
			break
	_ok(fila != Vector2.INF, "existe fila valida T/reto/extremidade")
	if fila != Vector2.INF:
		print("FILA ", fila)
		for teste in [["muro_tabuas_juncao_t", fila, 0],
				["muro_tabuas_reto", fila + Vector2(2, 0), 0],
				["muro_tabuas_extremidade",
					fila + Vector2(4, 0), 0],
				["muro_tabuas_reto", fila + Vector2(0, 2), 90]]:
			_teleportar(Vector2(teste[1]) + Vector2(0, 4))
			_ok(_placement._validate(Vector2i(teste[1]),
					String(teste[0]), int(teste[2])),
				"adjacencia valida " + String(teste[0]))
			_placement._build_solid(String(teste[0]),
				Vector2i(teste[1]), int(teste[2]))
		# Sobrepor continua recusado.
		_teleportar(fila + Vector2(0, 4))
		_ok(not _placement._validate(Vector2i(fila),
				"muro_tabuas_reto", 0),
			"sobrepor a mesma celula recusado")
		_ok(not _placement._validate(
				Vector2i(fila + Vector2(1, 0)),
				"muro_tabuas_reto", 0),
			"sobrepor meia celula recusado")
		_teleportar(fila + Vector2(2, 4))
		_camera_para(Vector3(fila.x + 2,
			Terreno.altura(fila.x + 2, fila.y) + 1.2, fila.y),
			13.0)
		await _captura("02-adjacencia-t-extremidade.png")
		_placement.clear_placed()
		await _frames(1)

	# Patio fechado 4x4. Medido: nenhum perimetro inteiro
	# valida de uma vez no mapa (nos de recurso/planura;
	# a cabana so tem 8 centros validos no mapa todo).
	# Origem = parede sul inteira valida (canto/reto/
	# portao/reto/canto) com a menor variacao de altura
	# do perimetro; as restantes pecas constroem-se e
	# conta-se quantas validam ja com as vizinhas postas.
	var candidatos: Array = []
	for z in range(2, 17):
		for x in range(-16, 9):
			var h_min := 999.0
			var h_max := -999.0
			for peca_p in _pecas_patio(Vector2(x, z)):
				var cel_p: Vector2 = peca_p[1]
				var h := Terreno.altura(cel_p.x, cel_p.y)
				h_min = minf(h_min, h)
				h_max = maxf(h_max, h)
			candidatos.append([h_max - h_min, Vector2(x, z)])
	candidatos.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]))
	var origem := Vector2.INF
	for cand in candidatos:
		var o: Vector2 = cand[1]
		var ok_sul := true
		for peca_p in _pecas_patio(o).slice(0, 3):
			_teleportar(Vector2(peca_p[1]) + Vector2(0, 4))
			if not _placement._validate(Vector2i(peca_p[1]),
					String(peca_p[0]), int(peca_p[2])):
				ok_sul = false
				break
		if ok_sul:
			origem = o
			print("PATIO variacao altura perimetro=",
				cand[0])
			break
	_ok(origem != Vector2.INF,
		"existe parede sul valida para o patio 4x4")
	if origem == Vector2.INF:
		print("RESULTADO checks=", _checks,
			" erros=", _erros + 1)
		quit(1)
		return
	print("PATIO ", origem)
	var pecas := _pecas_patio(origem)
	# Primeira peca (portao sul) por toque real no
	# Confirmar, com gasto e continuar-a-posicionar.
	var cel_reto: Vector2 = pecas[1][1]
	_teleportar(cel_reto + Vector2(0, 2))
	antes = _resources.get_inventory()
	_ok(_placement.start_build("muro_pedra_rustica_portao"),
		"posicionar portao do patio")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid()
		and _placement.get("_ghost_cell") == Vector2i(cel_reto),
		"fantasma verde na celula do patio")
	_camera_para(Vector3(cel_reto.x,
		Terreno.altura(cel_reto.x, cel_reto.y) + 1.2,
		cel_reto.y), 12.0)
	await _captura("03-fantasma-verde.png")
	await _toque(_placement.get("_confirm_btn"))
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	_ok(_placement.get_placed_muros_count() == 1,
		"toque no Confirmar posiciona o muro")
	var depois: Dictionary = _resources.get_inventory()
	_ok(int(antes["pedra"]) - int(depois["pedra"]) == 4
		and int(antes["madeira"]) - int(depois["madeira"]) == 2
		and int(antes["sucata"]) - int(depois["sucata"]) == 1,
		"custo do portao cobrado so no Confirmar")
	# Continuar: fantasma reabre com o mesmo kind.
	_placement._process(0.1)
	_ok(_placement.is_placing()
		and String(_placement.get("_kind"))
			== "muro_pedra_rustica_portao",
		"continuar a posicionar reabre o fantasma")
	_placement.cancel_placement()
	_ok(not _placement.is_placing(),
		"cancelar termina a serie de muros")
	# Restantes pecas: validar adjacencia e construir.
	# Parede sul tem de validar inteira ja com vizinhas;
	# lados/norte contam-se (nos/planura podem recusar).
	var validas_patio := 1
	for i in pecas.size():
		if i == 1:
			continue
		var peca_p: Array = pecas[i]
		_teleportar(Vector2(peca_p[1]) + Vector2(0, 4))
		var valida: bool = _placement._validate(
			Vector2i(peca_p[1]), String(peca_p[0]),
			int(peca_p[2]))
		if valida:
			validas_patio += 1
		if i < 3:
			_ok(valida, "parede sul valida "
				+ String(peca_p[0]) + " rot "
				+ str(peca_p[2]))
		_placement._build_solid(String(peca_p[0]),
			Vector2i(peca_p[1]), int(peca_p[2]))
	print("PATIO pecas validas com vizinhas=",
		validas_patio, "/8")
	_ok(validas_patio >= 3,
		"parede sul do patio valida com adjacencia")
	_ok(_placement.get_placed_muros_count() == 8,
		"patio fechado com 8 pecas")
	# Paralelo a 1 m dentro do patio tambem valida.
	_teleportar(origem + Vector2(2, 3))
	_ok(_placement._validate(
			Vector2i(origem + Vector2(2, -1)),
			"muro_pedra_rustica_reto", 0),
		"muro paralelo a 1 m valida")
	await _frames(2)
	_teleportar(origem + Vector2(2, 3))
	_camera_para(Vector3(origem.x + 2,
		Terreno.altura(origem.x + 2, origem.y - 2) + 1.2,
		origem.y - 2), 13.0)
	await _captura("04-patio-dia.png")

	# Colisao por raios: reto e portao fechado bloqueiam.
	var entrada_portao: Dictionary = {}
	for p in _placement.get("_placed"):
		if Muros.eh_portao(String(p["kind"])):
			entrada_portao = p
	_ok(not entrada_portao.is_empty(), "portao colocado existe")
	var corpo_portao: Node3D = entrada_portao["body"]
	var y_raio := corpo_portao.position.y + 1.0
	var centro_portao := Vector3(corpo_portao.position.x,
		y_raio, corpo_portao.position.z)
	_teleportar(origem + Vector2(2, 5))
	await _frames(2)
	_ok(not _raio(centro_portao + Vector3(0, 0, 3),
			centro_portao - Vector3(0, 0, 3)).is_empty(),
		"portao fechado bloqueia o raio")
	var cel_oeste := origem + Vector2(0, -2)
	var y_oeste := Terreno.altura(cel_oeste.x, cel_oeste.y) + 1.0
	_ok(not _raio(Vector3(cel_oeste.x - 3, y_oeste, cel_oeste.y),
			Vector3(cel_oeste.x + 3, y_oeste, cel_oeste.y))
			.is_empty(),
		"parede oeste bloqueia o raio")
	# Retangulos do lobo: portao fechado = 1, cantos = 3 cada.
	var rects_fechado: Array = _placement.get_obstacle_rects()
	_ok(rects_fechado.size() == 8 + 4 * 2,
		"lobo: rects com portao fechado (%d)"
		% rects_fechado.size())

	# Menu do portao com toque real: Abrir, animar, passar.
	# Resources a processar para o BotaoInteragir aparecer
	# (o menu e filho dele; escondido, o toque nao chega).
	_resources.set_process(true)
	_teleportar(origem + Vector2(2, 2.5))
	await _frames(5)
	var perto: Dictionary = _placement._nearest_movable()
	_ok(Muros.eh_portao(String(perto.get("kind", ""))),
		"menu mira o portao na linha do muro")
	_placement._alternar_opcoes_construcao()
	await _frames(2)
	var btn_portao: Control = _placement.get("_portao_btn")
	_ok(btn_portao.visible, "botao Abrir portao visivel no menu")
	await _captura("05-menu-portao.png")
	await _toque(btn_portao)
	var refs_portao: Dictionary = entrada_portao["refs"]
	_ok(float(refs_portao.get("alvo", 0.0)) == 1.0,
		"toque em Abrir poe alvo=1")
	_placement._process(0.8)
	await _frames(2)
	_ok(float(refs_portao.get("abertura", 0.0)) == 1.0,
		"folha abre em ~0,7 s")
	_ok(_raio(centro_portao + Vector3(0, 0, 3),
			centro_portao - Vector3(0, 0, 3)).is_empty(),
		"portao aberto liberta o centro")
	# Folha aberta colide (raio perpendicular a folha).
	var pivo: Node3D = refs_portao["folha_pivot"]
	var dir_folha := (pivo.global_transform.basis
		* Vector3.RIGHT).normalized()
	var centro_folha := pivo.global_position \
		+ dir_folha * 0.71 + Vector3(0, 1.0, 0)
	var normal_folha := Vector3(dir_folha.z, 0, -dir_folha.x)
	_ok(not _raio(centro_folha + normal_folha * 2.0,
			centro_folha - normal_folha * 2.0).is_empty(),
		"folha aberta colide")
	var rects_aberto: Array = _placement.get_obstacle_rects()
	_ok(rects_aberto.size() == rects_fechado.size() + 1,
		"lobo: portao aberto so bloqueia nos pilares")
	await _captura("06-patio-portao-aberto.png")
	_resources.set_process(false)

	# Noite: rim no material partilhado.
	(_main.get_node("CicloDiaNoite") as Node) \
		.set_time_of_day(22.0)
	Muros.definir_rim_noite(0.8)
	await _captura("07-patio-noite.png")
	Muros.definir_rim_noite(0.0)
	(_main.get_node("CicloDiaNoite") as Node) \
		.set_time_of_day(8.0)

	# Save/load com portao aberto; save antigo fechado.
	var save: Dictionary = _placement.get_save_data()
	var entrada_save_portao: Array = []
	for e in save["placed"]:
		if Muros.eh_portao(String(e[0])):
			entrada_save_portao = e
	_ok(entrada_save_portao.size() == 5
		and int(entrada_save_portao[4]) == 1,
		"save guarda portao aberto no 5o elemento")
	_placement.clear_placed()
	await _frames(1)
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_muros_count() == 8,
		"save/load repoe o patio")
	var refs_load: Dictionary = {}
	for p in _placement.get("_placed"):
		if Muros.eh_portao(String(p["kind"])):
			refs_load = p["refs"]
	_ok(float(refs_load.get("abertura", 0.0)) == 1.0,
		"portao nasce aberto apos load")
	# Save antigo: sem 5o elemento + bloco_grama antigo.
	var save_antigo := {"placed": [
		["muro_pedra_rustica_portao", int(origem.x) + 2,
			int(origem.y), 0],
		["bloco_grama", int(origem.x) + 2, int(origem.y) - 2, 90]],
		"shelter": save["shelter"], "fire": save["fire"]}
	_placement.apply_save_data(save_antigo)
	await _frames(1)
	refs_load = {}
	for p in _placement.get("_placed"):
		if Muros.eh_portao(String(p["kind"])):
			refs_load = p["refs"]
	_ok(float(refs_load.get("abertura", -1.0)) == 0.0
		and _placement.get_placed_count("bloco_grama") == 1,
		"save antigo carrega portao fechado e bloco_grama")
	_placement.apply_save_data(save)
	await _frames(1)
	_ok(_placement.get_placed_muros_count() == 8,
		"save novo repoe patio apos save antigo")

	# Mover sem custo e Remover com reembolso metade.
	var entrada_reto: Dictionary = {}
	var entrada_portao2: Dictionary = {}
	for p in _placement.get("_placed"):
		if String(p["kind"]) == "muro_pedra_rustica_reto" \
				and entrada_reto.is_empty():
			entrada_reto = p
		if Muros.eh_portao(String(p["kind"])):
			entrada_portao2 = p
	var destino := origem + Vector2(2, -2)
	_teleportar(destino + Vector2(0, 2))
	antes = _resources.get_inventory()
	_ok(_placement.start_move("muro_pedra_rustica_reto",
		entrada_reto["body"], entrada_reto), "entra em Mover muro")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid(),
		"fantasma de Mover valido no interior")
	_ok(_placement.confirm_placement(), "Mover confirma")
	_placement._process(0.5)
	_nino.set("_place_t", 0.0)
	await _frames(1)
	var corpo_reto: Node3D = entrada_reto["body"]
	_ok(Vector2(corpo_reto.position.x, corpo_reto.position.z)
			== destino
		and _resources.get_inventory() == antes,
		"Mover muda de sitio sem cobrar")
	antes = _resources.get_inventory()
	_ok(_placement.remove_placed(entrada_portao2),
		"remover portao funciona")
	depois = _resources.get_inventory()
	_ok(int(depois["pedra"]) - int(antes["pedra"]) == 2
		and int(depois["madeira"]) - int(antes["madeira"]) == 1
		and int(depois["sucata"]) - int(antes["sucata"]) == 0,
		"remover reembolsa metade (2 Pedra + 1 Madeira)")
	await _frames(1)

	# Galeria das 8 variantes + sistema, para inspecao.
	_placement.clear_placed()
	await _frames(1)
	for i in VARIANTES.size():
		var cel := origem + Vector2(i * 2, 0)
		_placement._build_solid(
			Muros.kind_de(VARIANTES[i], "reto"),
			Vector2i(cel), 0)
	_teleportar(origem + Vector2(7, 5))
	_camera_para(Vector3(origem.x + 7,
		Terreno.altura(origem.x + 7, origem.y) + 1.2, origem.y),
		19.0)
	await _captura("08-variantes-dia.png")
	_placement.clear_placed()
	await _frames(1)
	for i in PECAS.size():
		var cel2 := origem + Vector2(i * 3, 0)
		_placement._build_solid(
			Muros.kind_de("tabuas", PECAS[i]),
			Vector2i(cel2), 0)
	_camera_para(Vector3(origem.x + 6,
		Terreno.altura(origem.x + 6, origem.y) + 1.2, origem.y),
		17.0)
	await _captura("09-sistema-tabuas.png")

	# Sem recursos nao posiciona e o Livro avisa.
	_resources.debug_set_inventory({"madeira": 0, "folhas": 0,
		"pedra": 0, "sucata": 0, "minerio": 0})
	_ok(not _placement.start_build("muro_pedra_rustica_reto"),
		"sem recursos nao posiciona muro")
	var estado: Dictionary = _resources.get_survival_book_state(
		_resources.get_survival_book_entry("muro_pedra_rustica"))
	_ok(String(estado.get("estado", "")) == "falta",
		"Livro avisa que faltam materiais")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
