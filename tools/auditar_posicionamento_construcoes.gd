extends SceneTree
## Auditoria do posicionamento de TODAS as construcoes do
## Livro (2026-12-17, bug reportado pelo Marcelo: fantasma
## da tenda sempre verde e Confirmar morto). Para cada
## construcao: comecar em local invalido (vermelho e
## confirmar recusado sem cobrar), local valido real
## (verde e toque real no Confirmar posiciona cobrando),
## girar, cancelar, Mover, remover com reembolso, save/
## load e recursos insuficientes com aviso. A Fogueira
## forte nao tem fantasma proprio: evolui a fogueira
## colocada perto da Mesa (testada no fim).
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_posicionamento_construcoes.gd \
##   -- --capturas

const SAIDA := "/home/hatch/workspace/godot/posicionamento-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const TIPOS := ["fogueira", "abrigo", "cama", "tenda",
	"caverna", "mesa", "arvore", "bloco_grama_florido",
	"bloco_areia_praia", "bloco_pedra_rustica",
	"bloco_agua_turquesa"]
const DIST := {"fogueira": 2.0, "abrigo": 2.8, "cama": 2.0,
	"tenda": 3.3, "caverna": 3.4, "mesa": 2.6, "arvore": 3.4,
	"bloco_grama_florido": 2.0, "bloco_areia_praia": 2.0,
	"bloco_pedra_rustica": 2.0, "bloco_agua_turquesa": 2.0}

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


func _inventario_cheio() -> void:
	_resources.debug_set_inventory({"madeira": 99, "folhas": 99,
		"pedra": 99, "sucata": 99, "minerio": 99})


func _limpar() -> void:
	if _placement.is_placing():
		_placement.cancel_placement()
	_placement.clear_placed()
	_resources.clear_beds()
	await _frames(1)


func _nino_para_centro(centro: Vector2, tipo: String) -> void:
	# Nino a sul do centro, virado para norte (yaw=PI):
	# o fantasma cai exatamente no centro pedido.
	var d := float(DIST[tipo])
	var z := centro.y + d
	_nino.position = Vector3(centro.x,
		Terreno.altura(centro.x, z) + 0.02, z)
	_nino.rotation.y = PI
	_nino.set("_intro_lying", false)


func _cor_fantasma() -> Color:
	var m: StandardMaterial3D = _placement.get("_ghost_mat")
	return m.albedo_color


func _textos_concordam(nome: String, valido: bool) -> void:
	# Fantasma, dica do topo e aviso de baixo dizem o
	# mesmo (residuo 2026-12-17: verde + "local valido"
	# com o aviso velho "Local invalido" ainda visivel).
	var cor := _cor_fantasma()
	var dica: String = (_placement.get("_hint_label")
		as Label).text
	var aviso: String = _resources.get_toast_text()
	var aviso_visivel: bool = _resources.is_toast_visible()
	print("TEXTOS ", nome, " valido=", valido,
		" dica=", dica, " aviso=", aviso,
		" aviso_visivel=", aviso_visivel)
	if valido:
		_ok(cor.g > cor.r and "local válido" in dica
			and not (aviso_visivel
				and "Local inválido" in aviso),
			nome + ": verde, dica valida e sem aviso velho")
	else:
		_ok(cor.r > cor.g and "local inválido" in dica
			and aviso_visivel
			and "Local inválido" in aviso,
			nome + ": vermelho, dica e aviso invalidos")


func _centro_valido(tipo: String,
		excluir := Vector2.INF) -> Vector2:
	# Varre as zonas de construcao e depois a grelha toda
	# a procura de um centro onde a validacao real passa.
	var candidatos: Array = [Vector2(-9, 12), Vector2(11, 13),
		Vector2(11, 12), Vector2(-9, 11), Vector2(-8, 12),
		Vector2(12, 13), Vector2(10, 13), Vector2(-9, 10),
		Vector2(9, 13), Vector2(13, 12)]
	for zona in Terreno.ZONAS_CONSTRUCAO:
		var zc: Vector2 = zona[0]
		candidatos.append(Vector2(roundf(zc.x), roundf(zc.y)))
	for slot in Terreno.SLOTS_MIGRACAO:
		var sc := Vector2(roundf(slot.x), roundf(slot.y))
		if not candidatos.has(sc):
			candidatos.append(sc)
	for z in range(4, 21, 2):
		for x in range(-20, 21, 2):
			candidatos.append(Vector2(x, z))
	for c in candidatos:
		var centro: Vector2 = c
		if centro == excluir:
			continue
		_nino_para_centro(centro, tipo)
		if _placement._validate(Vector2i(centro), tipo, 0):
			return centro
	return Vector2.INF


func _toque_botao(botao: Control) -> void:
	var centro := botao.get_global_rect().get_center()
	for premido in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = centro
		ev.pressed = premido
		Input.parse_input_event(ev)
		await _frames(5)


func _confirmar_toque() -> void:
	var botao: Control = _placement.get("_confirm_btn")
	print("CONFIRMAR rect=", botao.get_global_rect(),
		" disabled=", botao.disabled,
		" valido=", _placement.get_ghost_valid())
	await _toque_botao(botao)
	_placement._process(0.5)
	# A animacao de colocar do Nino nao avanca com a
	# fisica desligada na auditoria; sem isto ele fica
	# "ocupado" e o start_build seguinte recusa.
	_nino.set("_place_t", 0.0)
	await _frames(1)


func _custo(tipo: String) -> Dictionary:
	return _placement.get_cost(tipo)


func _diferenca(antes: Dictionary, depois: Dictionary,
		tipo: String) -> bool:
	for k in _custo(tipo):
		if int(antes[k]) - int(depois[k]) \
				!= int(_custo(tipo)[k]):
			return false
	return true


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
	_main.set_process(false)
	_main.set_physics_process(false)
	(_main.get_node("CicloDiaNoite") as Node).set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	(_main.get_node("MissaoViking") as Node).set_process(false)
	_nino.set_physics_process(false)
	_placement.set_process(false)
	_resources.set_process(false)
	_placement.layout_action_buttons(Vector4.ZERO)
	await _frames(2)
	_inventario_cheio()
	await _limpar()

	for tipo in TIPOS:
		var nome: String = _placement.BUILD_DEFS[tipo]["name"]
		await _limpar()
		_inventario_cheio()
		# 1) Comecar JA em local invalido (praca das ruinas,
		# area reservada): fantasma vermelho desde o
		# primeiro quadro e confirmar recusado sem cobrar.
		# Era aqui o bug: a cor inicial verde nunca mudava
		# se a primeira validacao ja fosse invalida.
		_nino_para_centro(Vector2(-13, -11), tipo)
		var antes: Dictionary = _resources.get_inventory()
		_ok(_placement.start_build(tipo),
			nome + ": entra em posicionar")
		_placement._update_ghost()
		var cor := _cor_fantasma()
		print("INVALIIDO ", tipo, " valido=",
			_placement.get_ghost_valid(), " cor=", cor,
			" celula=", _placement.get("_ghost_cell"))
		_ok(not _placement.get_ghost_valid()
			and cor.r > cor.g,
			nome + ": fantasma vermelho em local invalido")
		_ok(not _placement.confirm_placement()
			and _resources.get_inventory() == antes
			and _placement.is_placing(),
			nome + ": confirmar invalido recusado sem cobrar")
		if tipo in ["tenda", "fogueira"]:
			# Transicoes no MESMO posicionamento:
			# invalido -> valido -> invalido, com os
			# tres sinais sempre a concordar.
			_textos_concordam(nome + " invalido inicial",
				false)
			var centro_trans := _centro_valido(tipo)
			_nino_para_centro(centro_trans, tipo)
			_placement._update_ghost()
			_ok(_placement.get_ghost_valid(),
				nome + ": transicao para valido")
			_textos_concordam(nome + " valido", true)
			if tipo == "tenda":
				_camera_para(Vector3(centro_trans.x,
					Terreno.altura(centro_trans.x,
						centro_trans.y) + 1.4,
					centro_trans.y), 11.0)
				await _captura(
					"tenda-fantasma-verde.png")
			_nino_para_centro(Vector2(-13, -11), tipo)
			_placement._update_ghost()
			_ok(not _placement.get_ghost_valid(),
				nome + ": transicao de volta a invalido")
			_textos_concordam(nome + " invalido final",
				false)
		if tipo == "tenda":
			_camera_para(Vector3(-13, 8.0, -11), 12.5)
			await _captura("tenda-fantasma-vermelho.png")
		_placement.cancel_placement()
		_ok(not _placement.is_placing(),
			nome + ": cancelar sai sem cobrar")
		_ok(_resources.get_inventory() == antes,
			nome + ": cancelar nao cobra")

		# 2) Local valido real: verde, girar volta a 0,
		# toque real no Confirmar posiciona cobrando.
		var centro := _centro_valido(tipo)
		print("VALIDO ", tipo, " centro=", centro)
		_ok(centro != Vector2.INF,
			nome + ": existe local valido real no mapa")
		if centro == Vector2.INF:
			continue
		_nino_para_centro(centro, tipo)
		antes = _resources.get_inventory()
		_ok(_placement.start_build(tipo),
			nome + ": posicionar no local valido")
		_placement._update_ghost()
		cor = _cor_fantasma()
		_ok(_placement.get_ghost_valid() and cor.g > cor.r,
			nome + ": fantasma verde em local valido")
		if tipo == "tenda":
			_camera_para(Vector3(centro.x,
				Terreno.altura(centro.x, centro.y) + 1.4,
				centro.y), 11.0)
			await _captura("tenda-fantasma-verde.png")
		_placement.rotate_ghost()
		_ok(_placement.get_rotation_deg() == 90,
			nome + ": girar roda 90 graus")
		for i in 3:
			_placement.rotate_ghost()
		_placement._update_ghost()
		_ok(_placement.get_rotation_deg() == 0
			and _placement.get_ghost_valid(),
			nome + ": girar 4x volta a 0 valido")
		await _confirmar_toque()
		var colocada: bool = _resources.bed_built() \
			if tipo == "cama" \
			else _placement.get_placed_count(tipo) == 1
		_ok(colocada and not _placement.is_placing(),
			nome + ": toque no Confirmar posiciona")
		_ok(_diferenca(antes, _resources.get_inventory(), tipo),
			nome + ": custo cobrado so no Confirmar")
		if tipo == "tenda":
			await _captura("tenda-posicionada.png")

		# 3) Save/load da construcao posicionada.
		var save_placement: Dictionary = \
			_placement.get_save_data()
		var save_resources: Dictionary = \
			_resources.get_save_data()
		await _limpar()
		_placement.apply_save_data(save_placement)
		_resources.apply_save_data(save_resources)
		await _frames(1)
		var recarregada: bool = _resources.bed_built() \
			if tipo == "cama" \
			else _placement.get_placed_count(tipo) == 1
		_ok(recarregada, nome + ": save/load repoe a construcao")

		# 4) Mover e remover (cama nao e movivel/removivel
		# sozinha: move com o abrigo, testado a parte).
		if tipo != "cama":
			var entry: Dictionary = {}
			for p in _placement.get("_placed"):
				if String(p["kind"]) == tipo:
					entry = p
			var destino := _centro_valido(tipo, centro)
			print("MOVER ", tipo, " de=", centro,
				" destino=", destino,
				" entry_vazia=", entry.is_empty())
			_ok(not entry.is_empty()
				and destino != Vector2.INF,
				nome + ": ha destino livre para Mover")
			if not entry.is_empty() \
					and destino != Vector2.INF:
				_nino_para_centro(destino, tipo)
				antes = _resources.get_inventory()
				_ok(_placement.start_move(tipo,
					entry["body"], entry),
					nome + ": entra em Mover")
				_placement._update_ghost()
				_ok(_placement.get_ghost_valid(),
					nome + ": fantasma de Mover valido")
				await _confirmar_toque()
				var corpo: Node3D = entry["body"]
				_ok(Vector2(corpo.position.x,
					corpo.position.z) == destino
					and _resources.get_inventory() == antes,
					nome + ": Mover muda de sitio sem cobrar")
				antes = _resources.get_inventory()
				_ok(_placement.remove_placed(entry),
					nome + ": remover funciona")
				var reembolso_ok := true
				for k in _custo(tipo):
					var esperado := int(_custo(tipo)[k]) / 2
					if int(_resources.get_inventory()[k]) \
							- int(antes[k]) != esperado:
						reembolso_ok = false
				_ok(reembolso_ok,
					nome + ": remover reembolsa metade")
				await _frames(1)
				_ok(_placement.get_placed_count(tipo) == 0,
					nome + ": removida da lista")

		# 5) Recursos insuficientes: nao entra em
		# posicionar e o Livro avisa "Faltam materiais".
		await _limpar()
		_resources.debug_set_inventory({"madeira": 0,
			"folhas": 0, "pedra": 0, "sucata": 0,
			"minerio": 0})
		_ok(not _placement.start_build(tipo)
			and not _placement.is_placing(),
			nome + ": sem recursos nao posiciona")
		var estado: Dictionary = \
			_resources.get_survival_book_state(
				_resources.get_survival_book_entry(tipo))
		print("SEM_RECURSOS ", tipo, " estado=", estado)
		_ok(String(estado.get("estado", "")) == "falta"
			and String(estado.get("nota", "")).begins_with("Faltam ")
			and "Fonte mais próxima" in String(estado.get("nota", "")),
			nome + ": Livro avisa que faltam materiais")

	# Cama dentro da tenda + Mover tenda mantem a cama.
	await _limpar()
	_inventario_cheio()
	var centro_tenda := _centro_valido("tenda")
	_nino_para_centro(centro_tenda, "tenda")
	_placement.start_build("tenda")
	_placement._update_ghost()
	await _confirmar_toque()
	_ok(_placement.get_placed_count("tenda") == 1,
		"tenda para o teste da cama posicionada")
	# Nino em frente a entrada, fantasma da cama sobre a
	# tenda: encaixa dentro ao comprido.
	_nino_para_centro(centro_tenda, "cama")
	_ok(_placement.start_build("cama"),
		"cama entra em posicionar sobre a tenda")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid(),
		"cama dentro da tenda valida")
	await _confirmar_toque()
	_ok(_resources.bed_built(), "cama dentro da tenda colocada")
	if not _resources.bed_built():
		print("RESULTADO checks=", _checks, " erros=", _erros + 1)
		quit(1)
		return
	var cama_pos: Vector3 = _resources.get_bed_positions()[0]
	var entry_tenda: Dictionary = {}
	for p in _placement.get("_placed"):
		if String(p["kind"]) == "tenda":
			entry_tenda = p
	var destino_tenda := _centro_valido("tenda", centro_tenda)
	# A cama dentro nao pode bloquear o destino: procura
	# com a tenda/cama atuais excluidas pela validacao de
	# Mover (o _validate ignora o no movido e a sua cama
	# so depois de start_move; aqui basta outro centro).
	_nino_para_centro(destino_tenda, "tenda")
	_ok(_placement.start_move("tenda",
		entry_tenda["body"], entry_tenda),
		"Mover tenda com cama dentro entra")
	_placement._update_ghost()
	_ok(_placement.get_ghost_valid(),
		"Mover tenda com cama: destino valido")
	await _confirmar_toque()
	var cama_nova: Vector3 = _resources.get_bed_positions()[0]
	var desloc := Vector2(cama_nova.x - cama_pos.x,
		cama_nova.z - cama_pos.z)
	var esperado := destino_tenda - centro_tenda
	_ok(desloc.distance_to(esperado) < 0.05,
		"cama acompanha a tenda ao Mover (desloc %s)" % desloc)

	# Fogueira forte: sem fantasma proprio, evolui a
	# fogueira colocada com a Mesa perto; sem recursos
	# avisa e nao cobra.
	await _limpar()
	_inventario_cheio()
	var centro_mesa := _centro_valido("mesa")
	_nino_para_centro(centro_mesa, "mesa")
	_placement.start_build("mesa")
	_placement._update_ghost()
	await _confirmar_toque()
	var centro_fogo := _centro_valido("fogueira")
	_nino_para_centro(centro_fogo, "fogueira")
	_placement.start_build("fogueira")
	_placement._update_ghost()
	await _confirmar_toque()
	_nino.position = Vector3(centro_mesa.x,
		Terreno.altura(centro_mesa.x, centro_mesa.y) + 0.02,
		centro_mesa.y + 2.0)
	var nivel_antes: int = _resources.get_fire_level()
	var antes_forte: Dictionary = _resources.get_inventory()
	_ok(_resources.try_craft("fogueira")
		and _resources.get_fire_level() == nivel_antes + 1,
		"Fogueira forte evolui perto da Mesa")
	_ok(int(antes_forte["madeira"]) \
			- int(_resources.get_inventory()["madeira"]) == 3
		and int(antes_forte["pedra"]) \
			- int(_resources.get_inventory()["pedra"]) == 2,
		"Fogueira forte cobra 3 Madeira + 2 Pedra")
	_resources.debug_set_inventory({"madeira": 0,
		"folhas": 0, "pedra": 0, "sucata": 0, "minerio": 0})
	var estado_forte: Dictionary = \
		_resources.get_survival_book_state(
			_resources.get_survival_book_entry("fogueira_forte"))
	_ok(not _resources.try_craft("fogueira")
		and String(estado_forte.get("estado", "")) == "falta",
		"Fogueira forte sem recursos avisa e nao evolui")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run()
