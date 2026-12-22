extends SceneTree
## Auditoria do pacote térmico parcial: toque real no botão
## Economia 30 FPS das Configurações do vilarejo, persistência
## em ilha_settings.cfg, perfil/escala/MSAA/sombra e campos
## térmicos do resumo da Prova aparelho. VM/Xvfb, não S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_pacote_termico.gd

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


func _toque(pos: Vector2) -> void:
	for pressionado in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = pos
		ev.pressed = pressionado
		Input.parse_input_event(ev)
		await _frames(3)


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cfg_antes := ConfigFile.new()
	cfg_antes.load("user://ilha_settings.cfg")
	var economia_antes := bool(cfg_antes.get_value(
		"hud", "economia_30_fps", false))
	var cena: PackedScene = load("res://scenes/vilarejo_medieval.tscn")
	var vila: Node = cena.instantiate()
	root.add_child(vila)
	# Espera sistemas de produção (modo jogo) nascerem.
	var sistemas: Node = null
	for i in 3600:
		await process_frame
		sistemas = vila.get_node_or_null("SistemasProducao")
		if sistemas != null:
			break
	_ok(sistemas != null, "sistemas de producao no vilarejo")
	if sistemas == null:
		quit(1)
		return
	await _frames(10)
	var estado0: Dictionary = sistemas.call("get_estado_termico")
	_ok(String(estado0["perfil_termico"]) in ["padrao", "economia"],
		"perfil inicial valido: " + String(estado0["perfil_termico"]))
	# Abre Configurações com toque real no botão.
	var btn_config: Button = null
	for no in sistemas.find_children("*", "Button", true, false):
		if (no as Button).text == "Configurações":
			btn_config = no
	_ok(btn_config != null and btn_config.custom_minimum_size.y >= 50.0,
		"botao Configuracoes alvo >=50 px")
	await _toque(btn_config.get_global_rect().get_center())
	await _frames(5)
	var btn_eco: Button = null
	for no2 in sistemas.find_children("*", "Button", true, false):
		if (no2 as Button).text.begins_with("Economia 30 FPS"):
			btn_eco = no2
	_ok(btn_eco != null and btn_eco.custom_minimum_size.y >= 50.0,
		"botao Economia 30 FPS alvo >=50 px")
	var estava_ligada := bool(sistemas.get("_economia_30"))
	await _toque(btn_eco.get_global_rect().get_center())
	await _frames(5)
	var ligada := bool(sistemas.get("_economia_30"))
	_ok(ligada != estava_ligada, "toque real alterna Economia")
	# Garante ligada para medir o perfil economia.
	if not ligada:
		for no3 in sistemas.find_children("*", "Button", true, false):
			if (no3 as Button).text.begins_with("Economia 30 FPS"):
				btn_eco = no3
		await _toque(btn_eco.get_global_rect().get_center())
		await _frames(5)
		ligada = bool(sistemas.get("_economia_30"))
	var estado: Dictionary = sistemas.call("get_estado_termico")
	_ok(ligada and Engine.max_fps == 30
		and String(estado["perfil_termico"]) == "economia"
		and float(estado["escala_3d"]) <= 0.90
		and int(estado["msaa_3d"]) == 1
		and int(estado["sombra_tamanho"]) == 1024
		and is_equal_approx(float(estado["sombra_distancia_m"]), 45.0),
		"economia: 30 FPS escala<=90 MSAA2X sombra1024/45 " + str(estado))
	var cfg := ConfigFile.new()
	_ok(cfg.load("user://ilha_settings.cfg") == OK
		and bool(cfg.get_value("hud", "economia_30_fps", false)),
		"Economia persiste em ilha_settings.cfg")
	# Resumo da Prova com campos térmicos.
	var prova: Node = sistemas.get("_prova")
	var resumo: Dictionary = prova.call("resumo")
	_ok(resumo.has("temp_bateria_inicio_c")
		and resumo.has("temp_bateria_fim_c")
		and resumo.has("temp_bateria_max_c")
		and String(resumo.get("perfil_termico", "")) == "economia"
		and resumo.has("escala_3d_min")
		and int(resumo.get("msaa_3d", 0)) == 1
		and int(resumo.get("sombra_tamanho", 0)) == 1024
		and bool(resumo.get("economia_30_fps", false)),
		"resumo Prova com perfil/escala/MSAA/sombra/temp")
	# Restaura estado anterior do utilizador da VM.
	if economia_antes != ligada:
		for no4 in sistemas.find_children("*", "Button", true, false):
			if (no4 as Button).text.begins_with("Economia 30 FPS"):
				btn_eco = no4
		await _toque(btn_eco.get_global_rect().get_center())
		await _frames(5)
	_ok(bool(sistemas.get("_economia_30")) == economia_antes
		and Engine.max_fps == (30 if economia_antes else int(
			sistemas.get("_limite_fps"))),
		"estado anterior restaurado")
	print("RESULTADO TERMICO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
