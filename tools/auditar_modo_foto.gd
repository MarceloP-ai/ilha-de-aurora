extends SceneTree
## Auditoria do modo foto (2026-12-19): entrada por toque real,
## pausa, HUD escondida, arrasto/pinca de enquadramento, zoom,
## rotacao, inclinacao, formatos, grade, cartao postal, captura
## limpa sem HUD, guardar PNG, compartilhar (fallback fora do
## Android), nova foto, saida com camara reposta e texto 130%.
## HOME isolado na execucao: fotos/settings da auditoria nao
## tocam nos dados do Marcelo.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_modo_foto.gd

const SAIDA := "/home/hatch/workspace/godot/modo-foto-producao-capturas/"

var _checks := 0
var _erros := 0
var _main: Node3D = null
var _foto: Node = null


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


func _toque(pos: Vector2, premido: bool, indice: int = 41) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _tocar(c: Control, indice: int = 41) -> void:
	var centro := c.get_global_rect().get_center()
	_toque(centro, true, indice)
	await _frames(3)
	_toque(centro, false, indice)
	await _frames(8)


func _arrastar(de: Vector2, para: Vector2, indice: int = 41) -> void:
	_toque(de, true, indice)
	await _frames(3)
	var anterior := de
	for i in range(1, 11):
		var pos := de.lerp(para, float(i) / 10.0)
		var ev := InputEventScreenDrag.new()
		ev.index = indice
		ev.position = pos
		ev.relative = pos - anterior
		Input.parse_input_event(ev)
		anterior = pos
		await _frames(2)
	_toque(para, false, indice)
	await _frames(8)


func _captura(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(SAIDA)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img != null and img.save_png(SAIDA + nome) == OK,
		"captura " + nome)


func _botao(nome: String) -> Button:
	return _foto.find_child(nome, true, false) as Button


func _esperar_preview() -> bool:
	for i in 600:
		var preview := _foto.find_child("PreviewFoto", true, false) as Control
		if preview != null and preview.visible:
			await _frames(5)
			return true
		await process_frame
	return false


func _cores_distintas(img: Image) -> int:
	var vistas := {}
	for y in range(0, img.get_height(), maxi(1, img.get_height() / 40)):
		for x in range(0, img.get_width(), maxi(1, img.get_width() / 40)):
			var c := img.get_pixel(x, y)
			vistas["%d,%d,%d" % [int(c.r * 15), int(c.g * 15),
				int(c.b * 15)]] = true
	return vistas.size()


func _sem_sobreposicao(nomes: Array) -> bool:
	var valido := true
	for i in nomes.size():
		var a := _botao(String(nomes[i])).get_global_rect()
		if a.position.x < 0.0 or a.position.y < 0.0 \
				or a.end.x > 1280.0 or a.end.y > 720.0 \
				or a.size.x < 44.0 or a.size.y < 44.0:
			valido = false
		for j in range(i + 1, nomes.size()):
			if a.intersects(_botao(String(nomes[j])).get_global_rect()):
				valido = false
	return valido


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(60)
	var nino: CharacterBody3D = _main.get_node("Nino")
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	_foto = _main.get_node_or_null("ModoFoto")
	_ok(_foto != null, "modulo ModoFoto presente")
	if _foto == null:
		_terminar()
		return
	var canvas := _main.get_node("CanvasLayer") as CanvasLayer
	var camera := _main.get_node("Camera3D") as Camera3D
	var entrada := canvas.find_child("BotaoFoto", true, false) as Button
	var config := canvas.find_child("BotaoConfig", true, false) as Button
	var mochila := canvas.find_child("BotaoMochila", true, false) as Button
	_ok(entrada != null and entrada.tooltip_text == "Modo foto",
		"botao Modo foto no HUD")
	_ok(entrada.get_global_rect().size == Vector2(68, 68),
		"botao de entrada 68x68")
	_ok(not entrada.get_global_rect().intersects(config.get_global_rect())
		and not entrada.get_global_rect().intersects(
			mochila.get_global_rect()),
		"entrada sem sobrepor Configuracoes/Mochila")
	var editor: Node = _main.get_node("EditarHud")
	_ok((editor.get("_defs") as Dictionary).has("foto"),
		"editor de HUD conhece o botao foto")
	# Bloqueio com Configuracoes abertas (sem abrir o painel).
	_main.set("_settings_open", true)
	_ok(not bool(_foto.call("entrar")),
		"entrada bloqueada com Configuracoes abertas")
	_main.set("_settings_open", false)
	await _frames(30)
	await _captura("00-hud-botao-foto.png")
	var transform_antes := camera.global_transform
	var tamanho_antes := camera.size
	await _tocar(entrada)
	_ok(bool(_foto.call("is_active")) and paused,
		"toque entra e pausa o mundo")
	_ok(not canvas.visible, "HUD inteira escondida no modo foto")
	var layer := _foto.find_child("ModoFotoLayer", true, false) as CanvasLayer
	_ok(layer != null and layer.visible, "interface do modo foto visivel")
	var comandos := ["BotaoFecharFoto", "BotaoGradeFoto",
		"BotaoFormatoFoto", "BotaoCartaoFoto", "BotaoNinoFoto",
		"BotaoRecentrarFoto", "BotaoGirarEsquerdaFoto",
		"BotaoGirarDireitaFoto", "BotaoInclinacaoFoto",
		"BotaoZoomMaisFoto", "BotaoZoomMenosFoto", "BotaoCapturarFoto"]
	_ok(_sem_sobreposicao(comandos),
		"comandos >=44px, dentro do ecra e sem sobreposicao")
	var estado: Dictionary = _foto.call("estado")
	_ok(String(estado["formato"]) == "Postal 3:2"
		and bool(estado["grade"]) and bool(estado["cartao"]),
		"padrao Postal 3:2 + grade + cartao")
	await _captura("01-modo-foto-enquadramento.png")
	# Arrasto real desloca o foco; pinca real faz zoom.
	var foco_antes: Vector3 = estado["foco"]
	await _arrastar(Vector2(640, 360), Vector2(760, 300))
	estado = _foto.call("estado")
	_ok((estado["foco"] as Vector3).distance_to(foco_antes) > 0.5,
		"arrasto desloca o enquadramento")
	var tamanho_zoom := camera.size
	_toque(Vector2(560, 360), true, 51)
	_toque(Vector2(720, 360), true, 52)
	await _frames(3)
	for i in range(1, 7):
		var d := lerpf(80.0, 170.0, float(i) / 6.0)
		for par in [[51, 640.0 - d], [52, 640.0 + d]]:
			var ev := InputEventScreenDrag.new()
			ev.index = int(par[0])
			ev.position = Vector2(float(par[1]), 360)
			ev.relative = Vector2(15.0 if int(par[0]) == 52 else -15.0, 0)
			Input.parse_input_event(ev)
		await _frames(2)
	_toque(Vector2(470, 360), false, 51)
	_toque(Vector2(810, 360), false, 52)
	await _frames(8)
	_ok(camera.size < tamanho_zoom - 1.0, "pinca aproxima (zoom)")
	# Botoes de camara.
	await _tocar(_botao("BotaoZoomMenosFoto"))
	var depois_zoom_menos := camera.size
	await _tocar(_botao("BotaoZoomMaisFoto"))
	_ok(camera.size < depois_zoom_menos, "botoes Zoom -/+ funcionam")
	await _tocar(_botao("BotaoGirarDireitaFoto"))
	estado = _foto.call("estado")
	_ok(absf(float(estado["azimute"]) - 60.0) < 0.01,
		"Girar orbita 15 graus")
	await _tocar(_botao("BotaoInclinacaoFoto"))
	estado = _foto.call("estado")
	_ok(absf(float(estado["inclinacao"]) - 55.0) < 0.01,
		"Inclinacao alterna para 55 graus")
	await _tocar(_botao("BotaoRecentrarFoto"))
	estado = _foto.call("estado")
	_ok(absf(float(estado["azimute"]) - 45.0) < 0.01
		and absf(float(estado["inclinacao"]) - 45.0) < 0.01
		and absf(camera.size - tamanho_antes) < 0.01,
		"Recentrar repoe angulo e zoom aprovados")
	# Formatos + grade + Nino.
	await _tocar(_botao("BotaoFormatoFoto"))
	estado = _foto.call("estado")
	_ok(String(estado["formato"]) == "Retrato 4:5",
		"formato Retrato 4:5")
	await _captura("02-modo-foto-retrato-grade.png")
	await _tocar(_botao("BotaoGradeFoto"))
	_ok(not bool((_foto.call("estado") as Dictionary)["grade"]),
		"grade desliga")
	await _tocar(_botao("BotaoGradeFoto"))
	await _tocar(_botao("BotaoNinoFoto"))
	_ok(not nino.visible, "Nino pode sair da foto")
	await _tocar(_botao("BotaoNinoFoto"))
	_ok(nino.visible, "Nino volta a foto")
	for i in 3:
		await _tocar(_botao("BotaoFormatoFoto"))
	estado = _foto.call("estado")
	_ok(String(estado["formato"]) == "Postal 3:2",
		"formatos circulam ate Postal")
	# Captura cartao postal por toque real.
	await _tocar(_botao("BotaoCapturarFoto"))
	_ok(await _esperar_preview(), "Fotografar mostra pre-visualizacao")
	var imagem: Image = _foto.get("_ultima_imagem")
	_ok(imagem != null and imagem.get_size() == Vector2i(1800, 1200),
		"cartao postal 1800x1200")
	_ok(imagem != null and _cores_distintas(imagem) > 30,
		"cartao nao esta em branco/preto")
	await _captura("03-cartao-postal-preview.png")
	DirAccess.make_dir_recursive_absolute(SAIDA)
	_ok(imagem.save_png(SAIDA + "04-cartao-postal.png") == OK,
		"captura do cartao postal composto")
	await _tocar(_botao("BotaoGuardarFoto"))
	estado = _foto.call("estado")
	var caminho := String(estado["ultimo_caminho"])
	_ok(caminho.begins_with("user://fotos/")
		and FileAccess.file_exists(caminho), "Guardar grava PNG em user://fotos")
	var guardada := Image.load_from_file(
		ProjectSettings.globalize_path(caminho))
	_ok(guardada != null and guardada.get_size() == Vector2i(1800, 1200),
		"PNG guardado descodifica com o tamanho certo")
	await _tocar(_botao("BotaoCompartilharFoto"))
	var texto_estado := String((_foto.get("_preview_estado") as Label).text)
	_ok(OS.get_name() == "Android" or texto_estado.contains("copiado"),
		"Compartilhar fora do Android copia caminho sem fingir folha")
	# Codigo Android: MediaStore + grant, sem permissao nova.
	var fonte := FileAccess.get_file_as_string("res://ui/modo_foto.gd")
	_ok(fonte.contains("Pictures/LUME")
		and fonte.contains("is_pending")
		and fonte.contains("android.intent.action.SEND")
		and fonte.contains("FLAG_GRANT_READ_URI_PERMISSION"),
		"Android MediaStore + ACTION_SEND + grant no codigo")
	# Nova foto -> foto limpa Livre sem cartao.
	await _tocar(_botao("BotaoNovaFoto"))
	_ok(not (_foto.find_child("PreviewFoto", true, false) as Control).visible,
		"Nova foto volta ao enquadramento")
	for i in 3:
		await _tocar(_botao("BotaoFormatoFoto"))
	await _tocar(_botao("BotaoCartaoFoto"))
	estado = _foto.call("estado")
	_ok(String(estado["formato"]) == "Livre"
		and not bool(estado["cartao"]), "Livre sem cartao selecionado")
	_ok(not canvas.visible, "HUD continua escondida antes da captura limpa")
	await _tocar(_botao("BotaoCapturarFoto"))
	_ok(await _esperar_preview(), "foto limpa captura")
	imagem = _foto.get("_ultima_imagem")
	_ok(imagem != null and imagem.get_size() == Vector2i(1280, 720),
		"foto limpa 1280x720 sem HUD")
	_ok(imagem != null and _cores_distintas(imagem) > 30,
		"foto limpa nao esta em branco/preto")
	_ok(imagem.save_png(SAIDA + "05-foto-limpa-sem-hud.png") == OK,
		"captura da foto limpa")
	await _tocar(_botao("BotaoNovaFoto"))
	# Acessibilidade 130% + alto contraste dentro do modo foto.
	_main.set("_texto_escala", 1.30)
	_main.set("_alto_contraste", true)
	_main.set("_icones_texto", true)
	_main.call("_aplicar_acessibilidade")
	await _frames(10)
	_ok(_sem_sobreposicao(comandos),
		"comandos sem sobreposicao com texto 130%")
	await _captura("06-modo-foto-texto-130.png")
	# Saida repoe mundo, HUD e camara.
	await _tocar(_botao("BotaoFecharFoto"))
	_ok(not bool(_foto.call("is_active")) and not paused,
		"Fechar sai e despausa")
	_ok(canvas.visible, "HUD volta ao sair")
	_ok(absf(camera.size - tamanho_antes) < 0.01
		and camera.global_transform.origin.distance_to(
			transform_antes.origin) < 0.35,
		"camara aprovada reposta ao sair")
	_ok(nino.visible, "Nino visivel depois de sair")
	_terminar()


func _terminar() -> void:
	print("MODO FOTO: %d checks, %d erros" % [_checks, _erros])
	quit(1 if _erros > 0 else 0)
