extends SceneTree
## Auditoria de acessibilidade (2026-12-19): escala de texto,
## alto contraste, icones+texto, reduzir movimento, chuva suave,
## vibracao e coleta segurar/toque/alternancia. Toque real com
## InputEventScreenTouch; HOME isolado na execucao.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_acessibilidade.gd

const SAIDA := "/home/hatch/workspace/godot/acessibilidade-producao-capturas/"
const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0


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


func _fisica(n: int) -> void:
	for i in n:
		await physics_frame


func _toque(pos: Vector2, premido: bool, indice: int = 11) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _tocar_controle(c: Control, indice: int = 11) -> void:
	var centro := c.get_global_rect().get_center()
	_toque(centro, true, indice)
	await _frames(3)
	_toque(centro, false, indice)
	await _frames(5)


func _captura(nome: String) -> void:
	DirAccess.make_dir_recursive_absolute(SAIDA)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ok(img != null and img.save_png(SAIDA + nome) == OK,
		"captura " + nome)


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(40)
	var nino: CharacterBody3D = main.get_node("Nino")
	var recursos: Node = main.get_node("Recursos")
	var clima: Node = main.get_node("Clima")
	var gotas: Node = main.get_node("GotasTela")
	var canvas: CanvasLayer = main.get_node("CanvasLayer")
	nino.set("_intro_lying", false)
	nino.set("_waking", false)

	main.call("_toggle_settings")
	await _frames(25)
	var painel: Control = main.get("_settings_panel")
	var rect := painel.get_global_rect()
	_ok(rect.position.x >= 0.0 and rect.position.y >= 0.0
		and rect.end.x <= 1280.0 and rect.end.y <= 720.0,
		"painel duas colunas cabe em 1280x720")
	var nomes := ["BotaoTextoEscala", "BotaoAltoContraste",
		"BotaoIconesTexto", "BotaoReduzirMovimento", "BotaoChuvaSuave",
		"BotaoVibracao", "BotaoColetaModo"]
	var botoes := {}
	for nome in nomes:
		var b := painel.find_child(nome, true, false) as Button
		botoes[nome] = b
		_ok(b != null and b.get_global_rect().size.y >= 44.0,
			"alvo de toque >=44px: " + nome)

	# Escala de texto por toque real: 100 -> 115 -> 130 -> 100.
	var texto_btn: Button = botoes["BotaoTextoEscala"]
	var rotulo := texto_btn.find_child("ThemedLabel", true, false) as Label
	var fonte0 := rotulo.get_theme_font_size("font_size")
	await _tocar_controle(texto_btn)
	_ok(is_equal_approx(float(main.call("texto_escala")), 1.15)
		and rotulo.get_theme_font_size("font_size") > fonte0,
		"texto 115% aumenta fonte real")
	await _tocar_controle(texto_btn)
	_ok(is_equal_approx(float(main.call("texto_escala")), 1.30),
		"texto 130% selecionavel")
	await _captura("01-configuracoes-acessibilidade.png")

	# Alto contraste: cor + contorno, nao so matiz.
	await _tocar_controle(botoes["BotaoAltoContraste"])
	_ok(bool(main.call("is_alto_contraste"))
		and rotulo.get_theme_color("font_color").r > 0.98
		and rotulo.get_theme_constant("outline_size") >= 5,
		"alto contraste com contorno preto")
	await _tocar_controle(botoes["BotaoAltoContraste"])
	_ok(not bool(main.call("is_alto_contraste"))
		and rotulo.get_theme_constant("outline_size") < 5,
		"desligar contraste repoe visual")

	# Icones redundantes com texto nos botoes circulares.
	await _tocar_controle(botoes["BotaoIconesTexto"])
	await _frames(5)
	var pular := canvas.find_child("BotaoPular", true, false) as Control
	var rot_pular := pular.find_child("RotuloAcessibilidade", true,
		false) as Label
	_ok(bool(main.call("is_icones_texto")) and rot_pular != null
		and rot_pular.visible and rot_pular.text == "Pular",
		"icone Pular ganha texto redundante")
	var interagir := canvas.find_child("BotaoInteragir", true,
		false) as Control
	var rot_int := interagir.find_child("RotuloAcessibilidade", true,
		false) as Label
	_ok(rot_int == null or not rot_int.visible,
		"Interagir nao duplica rotulo de contexto")

	# Movimento/chuva suaves chegam aos sistemas donos.
	await _tocar_controle(botoes["BotaoReduzirMovimento"])
	_ok(bool(main.call("is_reduzir_movimento"))
		and bool(clima.call("is_reduzir_movimento"))
		and bool(gotas.call("is_reduzir_movimento")),
		"reduzir movimento chega a clima e gotas")
	await _tocar_controle(botoes["BotaoChuvaSuave"])
	_ok(bool(main.call("is_chuva_suave"))
		and bool(clima.call("is_chuva_suave"))
		and not bool(gotas.call("is_ligado")),
		"chuva suave desliga gotas na tela")

	# Vibracao continua separada e alternavel por toque real.
	var vib0 := bool(main.call("is_vibration_on"))
	await _tocar_controle(botoes["BotaoVibracao"])
	_ok(bool(main.call("is_vibration_on")) != vib0,
		"vibracao alterna por toque real")
	await _tocar_controle(botoes["BotaoVibracao"])
	_ok(bool(main.call("is_vibration_on")) == vib0,
		"vibracao repoe estado")

	# Coleta: segurar -> toque a toque -> alternancia.
	await _tocar_controle(botoes["BotaoColetaModo"])
	_ok(int(main.call("coleta_modo")) == 1
		and int(recursos.call("coleta_modo")) == 1,
		"coleta toque a toque selecionada")
	await _tocar_controle(botoes["BotaoColetaModo"])
	_ok(int(main.call("coleta_modo")) == 2
		and int(recursos.call("coleta_modo")) == 2,
		"coleta alternancia selecionada")

	# Persistencia nas preferencias, sem tocar no save do jogo.
	var cfg := ConfigFile.new()
	_ok(cfg.load("user://ilha_settings.cfg") == OK
		and is_equal_approx(float(cfg.get_value("hud",
			"texto_escala", 0.0)), 1.30)
		and int(cfg.get_value("hud", "coleta_modo", -1)) == 2
		and bool(cfg.get_value("hud", "reduzir_movimento", false)),
		"preferencias persistidas em hud/*")

	var continuar := painel.find_child("BotaoContinuar", true,
		false) as Button
	await _tocar_controle(continuar)
	await _frames(10)
	_ok(not bool(main.call("is_settings_open")),
		"Continuar fecha configuracoes")

	# Alternancia com toque real sobre recurso de mao.
	var alvo := {}
	for n in recursos.get("_nodes"):
		if not bool(n["active"]) or String(n["type"]) != "sucata":
			continue
		var teste: Vector3 = (n["pos"] as Vector3) + Vector3(1.2, 0, 0)
		var mais_perto := true
		for outro in recursos.get("_nodes"):
			if outro != n and bool(outro["active"]) \
					and Vector2(outro["pos"].x, outro["pos"].z).distance_to(
						Vector2(teste.x, teste.z)) < 1.2:
				mais_perto = false
				break
		if mais_perto:
			alvo = n
			break
	_ok(not alvo.is_empty(), "recurso para coleta alternancia")
	if not alvo.is_empty():
		var pos: Vector3 = alvo["pos"]
		nino.position = Vector3(pos.x + 1.2,
			Terreno.altura(pos.x + 1.2, pos.z) + 0.05, pos.z)
		nino.velocity = Vector3.ZERO
		await _fisica(4)
		nino.position = Vector3(pos.x + 1.2,
			Terreno.altura(pos.x + 1.2, pos.z) + 0.05, pos.z)
		nino.velocity = Vector3.ZERO
		await _frames(10)
		var botao := canvas.find_child("BotaoInteragir", true,
			false) as Button
		_ok(botao.visible, "botao interagir visivel no recurso")
		await _captura("02-hud-icones-texto.png")
		# Sucata a mao leva 3 golpes: apos 2 quadros lentos a
		# coleta automatica continua ligada e pode ser desligada
		# pelo segundo toque (folhas de 2 golpes terminava antes
		# da leitura e desligava-se corretamente).
		Engine.time_scale = 0.05
		var centro_int := botao.get_global_rect().get_center()
		_toque(centro_int, true, 12)
		await _frames(2)
		_ok(bool(recursos.call("coleta_automatica_ativa")),
			"um toque liga coleta automatica")
		_toque(centro_int, false, 12)
		await _frames(3)
		await _tocar_controle(botao, 12)
		_ok(not bool(recursos.call("coleta_automatica_ativa")),
			"outro toque desliga coleta automatica")
		_ok(not Input.is_action_pressed("interagir"),
			"toques nao deixam acao presa")
		Engine.time_scale = 1.0

	# Toque a toque: segurar nao repete.
	main.call("_on_coleta_modo_toggle") # alternancia -> segurar
	main.call("_on_coleta_modo_toggle") # segurar -> toque a toque
	_ok(int(recursos.call("coleta_modo")) == 1
		and not bool(recursos.call("coleta_automatica_ativa")),
		"modo toque a toque sem automatico residual")

	print("AUDITORIA ACESSIBILIDADE: %d verificacoes, %d erros" % [
		_checks, _erros])
	quit(1 if _erros > 0 else 0)
