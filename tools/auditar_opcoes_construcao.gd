extends SceneTree
## Auditoria das opções Mover/Remover dentro do botão de
## interação (2026-12-17, captura do Marcelo no S24: as
## pílulas projetadas junto à construção tapavam o centro).
## Toque real, abrir/fechar, tocar fora, afastar, Mover,
## Remover com confirmação e reembolso, todas as construções
## movíveis, editor de HUD e captura 1280x720.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_opcoes_construcao.gd \
##   -- --capturas

const SAIDA := "/home/hatch/workspace/godot/opcoes-construcao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")
const ThemedButtons := preload("res://ui/themed_buttons.gd")
const TIPOS := ["fogueira", "abrigo", "tenda", "caverna",
	"mesa", "arvore"]
const CENTRO := Vector2(2.0, 13.0)

var _checks := 0
var _erros := 0
var _main: Node3D
var _nino: Node3D
var _placement: Node
var _resources: Node
var _botao: Button
var _menu: PanelContainer
var _mover: Button
var _remover: Button
var _rotulo: Label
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


func _toque_controlo(c: Control) -> void:
	await _toque(c.get_global_rect().get_center())


func _teleportar(pos: Vector2) -> void:
	_nino.position = Vector3(pos.x,
		Terreno.altura(pos.x, pos.y) + 0.02, pos.y)
	if _nino is CharacterBody3D:
		(_nino as CharacterBody3D).velocity = Vector3.ZERO
	_nino.set("_intro_lying", false)


func _limpar() -> void:
	if _placement.is_placing():
		_placement.cancel_placement()
	_placement.fechar_opcoes_construcao()
	_placement.clear_placed()
	_resources.clear_beds()
	await _frames(2)


func _preparar(tipo: String) -> void:
	await _limpar()
	# Sem recursos a competir pelo contexto junto ao centro.
	for n in _resources._nodes:
		if Vector2(n["pos"].x, n["pos"].z).distance_to(CENTRO) < 8.0:
			n["active"] = false
	_placement.call("_build_solid", tipo,
		Vector2i(int(CENTRO.x), int(CENTRO.y)), 0)
	_teleportar(CENTRO + Vector2(0.0, 3.2))
	await _frames(3)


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
	_ok(_botao != null, "BotaoInteragir presente")
	_menu = _botao.get_node_or_null("OpcoesConstrucao") \
		as PanelContainer
	_ok(_menu != null, "menu é filho do botão de interação")
	_ok(canvas.get_node_or_null("BotaoMover") == null
		and canvas.get_node_or_null("BotaoRemover") == null,
		"sem pílulas soltas no canvas")
	_mover = _menu.get_node("ColunaOpcoes/BotaoMover") as Button
	_remover = _menu.get_node("ColunaOpcoes/BotaoRemover") as Button
	_rotulo = _botao.get_node("RotuloInteracao/TextoInteracao") as Label
	_resources.debug_set_inventory({"madeira": 50, "folhas": 50,
		"pedra": 50, "sucata": 50, "minerio": 50})

	# Todas as construções movíveis: contexto, abrir, fechar
	# tocando fora, reabrir, Mover entra no posicionamento.
	for tipo in TIPOS:
		await _preparar(tipo)
		var ctx: Dictionary = _resources.contexto_interacao_atual()
		_ok(String(ctx.get("origem", "")) == "construcao"
			and _botao.visible and not _menu.visible,
			tipo + ": botão acende sem menu no centro")
		await _toque_controlo(_botao)
		var rect := _menu.get_global_rect()
		_ok(_menu.visible and _placement.opcoes_construcao_abertas(),
			tipo + ": toque real abre opções")
		_ok(rect.position.x > 640.0 and rect.position.y > 300.0
			and rect.end.x <= 1280.0 and rect.end.y <= 720.0,
			tipo + ": menu no canto inferior direito " + str(rect))
		_ok(not rect.has_point(Vector2(640, 360)),
			tipo + ": centro da tela livre")
		if tipo == "tenda":
			await _captura("tenda-opcoes-no-botao.png")
		await _toque(Vector2(300, 300))
		_ok(not _menu.visible,
			tipo + ": tocar fora fecha")
		await _toque_controlo(_botao)
		_ok(_menu.visible, tipo + ": reabre")
		await _toque_controlo(_mover)
		_ok(_placement.is_placing() and not _menu.visible,
			tipo + ": Mover entra no posicionamento")
		_placement.cancel_placement()
		await _frames(2)

	# Afastar fecha; arrastar fora também.
	await _preparar("tenda")
	await _toque_controlo(_botao)
	_ok(_menu.visible and _rotulo.text == "Tenda improvisada",
		"tenda: rótulo do contexto no botão")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(320, 320)
	drag.relative = Vector2(-40, 0)
	Input.parse_input_event(drag)
	await _frames(4)
	_ok(not _menu.visible, "arrastar fora fecha")
	await _toque_controlo(_botao)
	_teleportar(CENTRO + Vector2(0.0, 14.0))
	await _frames(3)
	_ok(not _menu.visible, "afastar fecha")

	# Remover: dois toques, reembolso de metade.
	await _preparar("tenda")
	_resources.debug_set_inventory({"madeira": 10, "folhas": 10,
		"pedra": 10, "sucata": 0, "minerio": 0})
	await _toque_controlo(_botao)
	await _toque_controlo(_remover)
	_ok(_placement.get_placed_count("tenda") == 1
		and _menu.visible
		and "Confirmar" in ThemedButtons.get_text(_remover),
		"primeiro toque só arma a confirmação")
	await _toque_controlo(_remover)
	var inv: Dictionary = _resources.get_inventory()
	_ok(_placement.get_placed_count("tenda") == 0
		and not _menu.visible
		and int(inv["madeira"]) == 12
		and int(inv["folhas"]) == 13
		and int(inv["pedra"]) == 11,
		"segundo toque remove com metade de reembolso")

	# Editor de HUD: mover o botão move o menu junto.
	await _preparar("mesa")
	var rect_antes := _botao.get_global_rect()
	_botao.position -= Vector2(180.0, 90.0)
	await _frames(3)
	await _toque_controlo(_botao)
	var rect_menu := _menu.get_global_rect()
	var rect_botao := _botao.get_global_rect()
	_ok(_menu.visible
		and absf((rect_botao.end.x - rect_menu.end.x) - 120.0) < 2.0
		and rect_botao.position.x < rect_antes.position.x - 100.0,
		"menu acompanha o botão movido no editor de HUD")
	await _captura("mesa-botao-movido.png")

	print("AUDITORIA opcoes_construcao checks=", _checks,
		" erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
