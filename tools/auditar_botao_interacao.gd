extends SceneTree
## Auditoria do botão único de Interação (2026-12-16): arte
## extraída com alfa limpo, um só botão para coletar/falar/
## entregar/girar/ler, rótulo do contexto, só o alvo válido
## mais perto responde, toque real (InputEventScreenTouch),
## pulso/premir e editor de HUD com migração do layout antigo
## [coletar]. Capturas com -- --capturas.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_botao_interacao.gd -- --capturas

const PASTA := "/workspace/godot/ilha-de-aurora-botao-interacao"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Livro := preload("res://scripts/livro_templo.gd")

var _checks := 0
var _erros := 0
var _capturas := false
var _main: Node3D
var _nino: Node3D
var _recursos: Node
var _missao: Node
var _livro: Node
var _botao: Button
var _rotulo: Label
var _premido_visto := false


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
	await _frames(3)
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("HOME") + PASTA
	DirAccess.make_dir_recursive_absolute(dir)
	var img := root.get_texture().get_image()
	_ok(img.save_png(dir + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", dir, "/", nome)


func _teleportar(pos: Vector3) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.z) + 0.45, pos.z)
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO


func _contexto() -> Dictionary:
	return _recursos.contexto_interacao_atual()


func _toque_botao() -> void:
	# Toque REAL no centro do botão (não pressed.emit): o GUI
	# recebe InputEventScreenTouch, o BotaoCircular simula a
	# ação "interagir" e só o sistema do alvo mais perto age.
	var centro := _botao.get_global_rect().get_center()
	var premir := InputEventScreenTouch.new()
	premir.index = 0
	premir.pressed = true
	premir.position = centro
	Input.parse_input_event(premir)
	await _frames(3)
	_premido_visto = _botao.button_pressed or _botao.scale.x < 0.99
	var soltar := InputEventScreenTouch.new()
	soltar.index = 0
	soltar.pressed = false
	soltar.position = centro
	Input.parse_input_event(soltar)
	await _frames(6)


func _run() -> void:
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)

	# --- Extração: alfa, cantos, franja branca, pontas pretas ---
	var img := Image.load_from_file("res://ui/botao_interacao.png")
	_ok(img != null and img.get_size() == Vector2i(512, 512),
		"arte 512x512")
	if img != null:
		_ok(img.get_pixel(0, 0).a == 0.0
			and img.get_pixel(511, 0).a == 0.0
			and img.get_pixel(0, 511).a == 0.0
			and img.get_pixel(511, 511).a == 0.0,
			"cantos transparentes")
		_ok(img.get_pixel(256, 256).a > 0.99, "centro opaco")
		var min_x := 512
		var min_y := 512
		var max_x := -1
		var max_y := -1
		var franja_branca := 0
		var pontas := 0
		for y in 512:
			for x in 512:
				var px := img.get_pixel(x, y)
				if px.a > 0.03:
					min_x = mini(min_x, x)
					min_y = mini(min_y, y)
					max_x = maxi(max_x, x)
					max_y = maxi(max_y, y)
					var d := Vector2(x - 255.5, y - 255.5).length()
					if d > 232.0 and px.a > 0.8 and px.r > 0.96 \
							and px.g > 0.96 and px.b > 0.96:
						franja_branca += 1
					# Pontas pretas da origem viviam fora do
					# círculo, junto aos eixos nas bordas.
					if d > 250.0 and px.a > 0.5:
						pontas += 1
		print("ALFA bbox=", min_x, ",", min_y, " ", max_x, ",", max_y,
			" franja=", franja_branca, " pontas=", pontas)
		_ok(min_x >= 4 and min_y >= 4 and max_x <= 507 and max_y <= 507,
			"círculo dentro da imagem com margem")
		_ok(franja_branca == 0, "sem franja branca na borda")
		_ok(pontas == 0, "sem pontas pretas fora do círculo")

	# --- Cena e botão único ---
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de produção carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(14)
	_nino = _main.get_node("Nino")
	# Intro: Nino acorda deitado e só o input o levanta; sem
	# isto a coleta fica bloqueada (is_busy) durante a auditoria.
	_nino.wake_up_slow()
	await create_timer(1.9).timeout
	_recursos = _main.get_node("Recursos")
	_missao = _main.get_node_or_null("MissaoViking")
	_livro = _main.get_node_or_null("LivroTemplo")
	var canvas := _main.get_node("CanvasLayer")
	_botao = canvas.get_node_or_null("BotaoInteragir") as Button
	_ok(_botao != null, "BotaoInteragir presente")
	_ok(canvas.get_node_or_null("BotaoColetar") == null
		and canvas.get_node_or_null("BotaoFalarViking") == null
		and canvas.get_node_or_null("PromptLivroTemplo") == null,
		"sem botões/prompts antigos")
	if _botao == null:
		print("AUDITORIA botao_interacao checks=", _checks,
			" erros=", _erros + 1)
		quit(1)
		return
	_rotulo = _botao.get_node_or_null("RotuloInteracao/TextoInteracao") as Label
	_ok(_rotulo != null, "rótulo do contexto presente")
	_ok(String(_botao.get("icone_nome")) == "interagir"
		and bool(_botao.get("pulso")), "arte nova com pulso")
	var icone := _botao.get_node_or_null("Icone") as TextureRect
	_ok(icone != null and icone.texture != null
		and icone.texture.resource_path == "res://ui/botao_interacao.png",
		"textura do botão aplicada")
	_ok(_botao.custom_minimum_size == Vector2(96, 96),
		"alvo de toque principal 96px")

	# --- Sem alvo válido: escondido ---
	var sem_alvo := false
	for gx in range(-20, 24, 4):
		for gz in range(-20, 24, 4):
			_teleportar(Vector3(gx, 0, gz))
			if _contexto().is_empty():
				sem_alvo = true
				break
		if sem_alvo:
			break
	await _frames(4)
	_ok(sem_alvo and not _botao.visible,
		"escondido sem alvo válido")

	# --- Coletar: rótulo, pulso e toque real ---
	var no_recurso := {}
	for n in _recursos._nodes:
		if bool(n["active"]) and String(n["type"]) == "folhas":
			no_recurso = n
			break
	_ok(not no_recurso.is_empty(), "nó de recurso para o teste")
	var pos_recurso: Vector3 = no_recurso["pos"]
	_teleportar(pos_recurso + Vector3(0.8, 0, 0))
	await _frames(5)
	var ctx := _contexto()
	print("CTX recurso=", ctx)
	_ok(String(ctx.get("origem", "")) == "recurso"
		and _botao.visible
		and _rotulo.text.begins_with("Coletar "),
		"contexto coletar com rótulo")
	var brilho0: float = icone.modulate.r
	await create_timer(0.45).timeout
	_ok(absf(icone.modulate.r - brilho0) > 0.01,
		"pulso de brilho anima")
	await _captura("coletar.png")
	for i in 40:
		if not _nino.is_busy():
			break
		await _frames(2)
	var total0: int = _recursos.get_total_collected()
	var golpes0 := int(no_recurso.get("hits", 0))
	await _toque_botao()
	_ok(_premido_visto, "estado premido visível no toque")
	_ok(int(no_recurso.get("hits", 0)) > golpes0
		or _recursos.get_total_collected() > total0
		or not bool(no_recurso["active"]),
		"toque real coleta/golpeia o recurso")

	# --- Viking: falar, entregar, diálogo bloqueia o botão ---
	# Ele só chega na manhã do dia 5; a auditoria avança o
	# calendário antes de testar o contexto dele.
	_ok(not _missao.chegou()
		and _missao.get_node_or_null("Viking") == null,
		"viking ausente antes do dia 5")
	_main.get_node("Clima").debug_set_dia(4)
	_missao._process(0.016)
	_ok(_missao.chegou(), "viking chega no dia 5")
	var viking: Node3D = _missao.get_node("Viking")
	# Rotina desligada neste trecho: o teste teleporta o
	# viking para a arbitragem e ele não pode andar de volta.
	var rotina: Node = _missao.get_rotina()
	if rotina != null:
		rotina.set_process(false)
	# Sem recurso a competir neste trecho (a arbitragem tem o
	# seu próprio teste abaixo): desativa nós junto ao viking.
	for n in _recursos._nodes:
		if (n["pos"] as Vector3).distance_to(viking.position) < 4.0:
			n["active"] = false
	_teleportar(viking.position + Vector3(0, 0, -2.0))
	await _frames(6)
	ctx = _contexto()
	print("CTX viking=", ctx)
	_ok(String(ctx.get("origem", "")) == "viking"
		and _botao.visible and _rotulo.text == "Falar com o viking",
		"contexto falar com o viking")
	await _captura("falar-viking.png")
	await _toque_botao()
	_ok(bool(_missao.dialogo_aberto()), "toque real abre o diálogo")
	await _frames(4)
	_ok(not _botao.visible, "botão escondido com diálogo aberto")
	_missao.acao_dialogo()  # aceitar
	_missao.fechar_dialogo()
	await _frames(5)
	ctx = _contexto()
	_ok(String(ctx.get("origem", "")) == "viking"
		and _rotulo.text == "Entregar: Casco",
		"rótulo de entrega da etapa")
	await _captura("entregar-viking.png")

	# --- Arbitragem: recurso vs viking, o mais perto vence ---
	no_recurso["active"] = true
	no_recurso["hits"] = 0
	var pos_viking_original := viking.position
	viking.position = pos_recurso + Vector3(2.0, 0, 0)
	_teleportar(pos_recurso + Vector3(0.5, 0, 0))
	await _frames(4)
	_ok(String(_contexto().get("origem", "")) == "recurso",
		"recurso mais perto vence o viking")
	_teleportar(viking.position + Vector3(-0.5, 0, 0))
	await _frames(4)
	_ok(String(_contexto().get("origem", "")) == "viking",
		"viking mais perto vence o recurso")
	_recursos._toast.text = ""
	var total1: int = _recursos.get_total_collected()
	await _toque_botao()
	_ok(bool(_missao.dialogo_aberto())
		and _recursos.get_total_collected() == total1
		and not _recursos._toast.text.begins_with("Precisa de"),
		"toque no viking não coleta o recurso ao lado")
	_missao.fechar_dialogo()
	viking.position = pos_viking_original

	# --- Espelho: girar com toque real ---
	var espelho_pos: Vector3 = _livro.position + Livro.ESPELHOS[0]["pos"]
	_teleportar(espelho_pos + Vector3(0, 0, 1.6))
	await _frames(6)
	ctx = _contexto()
	print("CTX espelho=", ctx)
	_ok(String(ctx.get("origem", "")) == "ruinas"
		and _botao.visible
		and _rotulo.text.begins_with("Girar o espelho"),
		"contexto girar espelho com rótulo")
	await _captura("girar-espelho.png")
	var passos0: int = _livro._passos[0]
	await _toque_botao()
	await _frames(8)
	_ok(int(_livro._passos[0]) != passos0,
		"toque real gira o espelho")

	# --- Livro da Luz: rótulo de ler (sem tocar) ---
	var livro_pos: Vector3 = _livro.position + Livro.LIVRO_POS
	_teleportar(livro_pos + Vector3(0, 0, 1.2))
	await _frames(6)
	ctx = _contexto()
	print("CTX livro=", ctx)
	_ok(String(ctx.get("origem", "")) == "ruinas"
		and _rotulo.text == "Ler o Livro da Luz",
		"contexto ler o Livro da Luz")
	await _captura("ler-livro.png")

	# --- Bloqueio: Mochila aberta esconde e não interage ---
	_recursos.set_inventory_open(true)
	await _frames(4)
	_ok(not _botao.visible, "escondido com a Mochila aberta")
	_recursos.set_inventory_open(false)
	await _frames(4)
	_ok(_botao.visible, "volta ao fechar a Mochila")

	# --- Editor de HUD: def nova + migração do layout antigo ---
	var editor: Node = _main.get_node_or_null("EditarHud")
	_ok(editor != null, "editor de HUD presente")
	if editor != null:
		var estado: Dictionary = editor.get_estado()
		_ok(estado.has("interagir") and not estado.has("coletar"),
			"editor usa interagir (sem coletar)")
		var cfg := ConfigFile.new()
		cfg.set_value("hud", "versao", 1)
		cfg.set_value("hud", "modo_grupo", true)
		cfg.set_value("coletar", "centro", Vector2(0.80, 0.82))
		cfg.set_value("coletar", "escala", 1.25)
		cfg.set_value("coletar", "personalizado", true)
		var caminho := "user://auditoria_hud_antigo.cfg"
		_ok(cfg.save(caminho) == OK, "layout antigo de teste gravado")
		editor.set("caminho_layout", caminho)
		_ok(bool(editor.call("carregar_layout")),
			"layout antigo carrega")
		estado = editor.get_estado()
		var centro: Vector2 = estado["interagir"]["centro"]
		_ok(centro.distance_to(Vector2(0.80, 0.82)) < 0.05
			and absf(float(estado["interagir"]["escala"]) - 1.25) < 0.01
			and bool(editor.call("is_personalizado", "interagir")),
			"layout [coletar] migra para o botão Interagir")
		editor.call("aplicar_estado")
		await _frames(4)
		_ok(_botao.get_global_rect().size.x > 110.0,
			"escala migrada aplica ao botão")
		editor.call("entrar_edicao")
		await _captura("editar-hud.png")
		_ok(_botao.visible, "botão visível no editor de HUD")
		_ok(not (_botao.get_node("RotuloInteracao") as Control).visible,
			"rótulo escondido no editor de HUD")
		editor.call("sair_cancelar")
		await _frames(4)

	print("AUDITORIA botao_interacao checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
