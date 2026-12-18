extends SceneTree
## Auditoria do selo "2 nesta vaga" no editor de HUD
## (2026-12-18, aprovado pelo Marcelo): Interagir/Confirmar
## e Cancelar/Dormir partilham vaga; só o ícone da frente
## se vê com selo e rótulo, toque sem arrasto alterna o
## par, arrastar move só o ícone visível/selecionado e a
## alça do escondido nunca recebe toque. Toque real
## (InputEventScreenTouch/Drag). Capturas com -- --capturas.
## Uso: HOME isolado xvfb-run godot --path . \
##   --resolution 1280x720 \
##   --script res://tools/auditar_editor_hud_selo.gd -- --capturas

const PASTA := "/home/hatch/workspace/godot/editor-hud-selo-producao-capturas"

var _checks := 0
var _erros := 0
var _capturas := false
var _editor: Node
var _canvas: CanvasLayer
var _overlay: CanvasLayer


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
	var dir := PASTA
	DirAccess.make_dir_recursive_absolute(dir)
	var img := root.get_texture().get_image()
	_ok(img != null and img.save_png(dir + "/" + nome) == OK, "captura " + nome)
	print("CAPTURA ", dir, "/", nome)


func _alca(id: String) -> Panel:
	return _overlay.get_node_or_null("Alca_" + id) as Panel


func _selo(id: String) -> Label:
	var alca := _alca(id)
	return alca.get_node_or_null("SeloVaga") as Label if alca != null else null


func _rotulo(id: String) -> Label:
	var alca := _alca(id)
	return alca.get_child(0) as Label if alca != null else null


func _centro(id: String) -> Vector2:
	return (_editor.call("get_rect_visual", id) as Rect2).get_center()


func _centro_estado(id: String) -> Vector2:
	var estado: Dictionary = _editor.call("get_estado")
	return estado[id]["centro"]


func _toque(pos: Vector2, pressionado: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = pressionado
	ev.position = pos
	Input.parse_input_event(ev)


func _tap(pos: Vector2) -> void:
	await _frames(3)
	_toque(pos, true)
	await _frames(5)
	print("TAP ", pos, " premido selecionado=",
		String(_editor.call("get_selecionado")))
	_toque(pos, false)
	await _frames(5)
	print("TAP ", pos, " solto selecionado=",
		String(_editor.call("get_selecionado")))


func _arrastar(de: Vector2, para: Vector2) -> void:
	_toque(de, true)
	await _frames(3)
	for i in range(1, 6):
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = de.lerp(para, float(i) / 5.0)
		ev.relative = (para - de) / 5.0
		Input.parse_input_event(ev)
		await _frames(2)
	_toque(para, false)
	await _frames(3)


func _run() -> void:
	_capturas = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var cena := load("res://scenes/main.tscn") as PackedScene
	var main := cena.instantiate()
	root.add_child(main)
	await _frames(30)
	_canvas = main.get_node("CanvasLayer") as CanvasLayer
	_editor = main.get_node("EditarHud")
	_overlay = _editor.get_node("EditarHudOverlay") as CanvasLayer
	var confirmar_vis_antes := (_canvas.get_node("BotaoConfirmar") as Control).visible

	_editor.call("entrar_edicao")
	await _frames(5)
	_ok(bool(_editor.call("vaga_partilhada", "interagir")),
		"Interagir/Confirmar partilham vaga")
	_ok(bool(_editor.call("vaga_partilhada", "cancelar")),
		"Cancelar/Dormir partilham vaga")
	_ok(String(_editor.call("frente_vaga", "confirmar")) == "interagir",
		"frente inicial Interagir")
	_ok(String(_editor.call("frente_vaga", "dormir")) == "cancelar",
		"frente inicial Cancelar")
	_ok(_selo("interagir") != null and _selo("interagir").visible
		and _selo("interagir").text == "2 nesta vaga",
		"selo visível na vaga do Interagir")
	_ok(_selo("cancelar") != null and _selo("cancelar").visible
		and _selo("cancelar").text == "2 nesta vaga",
		"selo visível na vaga do Cancelar")
	_ok(not _alca("confirmar").visible
		and _alca("confirmar").mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"alça do Confirmar escondido inativa")
	_ok(not _alca("dormir").visible
		and _alca("dormir").mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"alça do Dormir escondido inativa")
	_ok(_alca("interagir").visible
		and _alca("interagir").mouse_filter == Control.MOUSE_FILTER_STOP,
		"alça do Interagir ativa")
	_ok(_rotulo("interagir").visible
		and "Interagir" in _rotulo("interagir").text
		and "Confirmar" in _rotulo("interagir").text,
		"rótulo claro com dica de alternar")
	await _captura("01-editor-selo.png")

	# Toque sem arrasto alterna o par (grupo do arco ligado).
	await _tap(_centro("interagir"))
	_ok(String(_editor.call("get_selecionado")) == "confirmar",
		"toque alterna para Confirmar")
	_ok(String(_editor.call("frente_vaga", "interagir")) == "confirmar",
		"Confirmar passa a frente da vaga")
	_ok((_canvas.get_node("BotaoConfirmar") as Control).get_index()
		> (_canvas.get_node("BotaoInteragir") as Control).get_index(),
		"ícone Confirmar por cima do Interagir")
	_ok(_selo("confirmar").visible and not _alca("interagir").visible,
		"selo acompanha a frente, alça do Interagir some")
	await _captura("02-editor-confirmar-frente.png")
	await _tap(_centro("confirmar"))
	_ok(String(_editor.call("get_selecionado")) == "interagir",
		"segundo toque volta ao Interagir")

	# Arrastar em Individual move só o visível/selecionado.
	_editor.call("definir_modo_grupo", false)
	await _frames(3)
	var confirmar_antes := _centro_estado("confirmar")
	var interagir_antes := _centro_estado("interagir")
	var de := _centro("interagir")
	await _arrastar(de, de + Vector2(-140, -90))
	_ok(_centro_estado("interagir").distance_to(interagir_antes) > 0.05,
		"arrasto move o Interagir visível")
	_ok(_centro_estado("confirmar").distance_to(confirmar_antes) < 0.001,
		"arrasto não move o Confirmar escondido")
	_ok(String(_editor.call("get_selecionado")) == "interagir",
		"arrasto não alterna o par")
	_ok(not bool(_editor.call("vaga_partilhada", "interagir"))
		and not _selo("interagir").visible
		and _alca("interagir").visible and _alca("confirmar").visible,
		"par separado: selo some, duas alças visíveis")
	await _captura("03-editor-par-separado.png")

	# Separados: primeiro toque seleciona, segundo não alterna.
	await _tap(_centro("confirmar"))
	_ok(String(_editor.call("get_selecionado")) == "confirmar",
		"toque seleciona Confirmar separado")
	await _tap(_centro("confirmar"))
	_ok(String(_editor.call("get_selecionado")) == "confirmar",
		"sem vaga partilhada o toque não alterna")

	# Cancelar/Dormir: selecionar, alternar, arrastar só o visível.
	await _tap(_centro("cancelar"))
	_ok(String(_editor.call("get_selecionado")) == "cancelar",
		"primeiro toque seleciona Cancelar")
	await _tap(_centro("cancelar"))
	_ok(String(_editor.call("get_selecionado")) == "dormir"
		and String(_editor.call("frente_vaga", "cancelar")) == "dormir"
		and _selo("dormir").visible and not _alca("cancelar").visible,
		"toque alterna para Dormir com selo")
	await _captura("04-editor-dormir-frente.png")
	var cancelar_antes := _centro_estado("cancelar")
	var dormir_antes := _centro_estado("dormir")
	var de_dormir := _centro("dormir")
	await _arrastar(de_dormir, de_dormir + Vector2(-100, -70))
	_ok(_centro_estado("dormir").distance_to(dormir_antes) > 0.05
		and _centro_estado("cancelar").distance_to(cancelar_antes) < 0.001,
		"arrasto move só o Dormir visível")

	# Cancelar a edição repõe estado, visibilidade e despausa.
	_editor.call("sair_cancelar")
	await _frames(5)
	_ok(not paused and not _overlay.visible, "cancelar despausa e esconde overlay")
	_ok(bool(_editor.call("vaga_partilhada", "interagir")),
		"cancelar repõe vagas partilhadas")
	_ok((_canvas.get_node("BotaoConfirmar") as Control).visible == confirmar_vis_antes,
		"visibilidade do Confirmar reposta")
	print("AUDITORIA editor_hud_selo checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _init() -> void:
	_run.call_deferred()
