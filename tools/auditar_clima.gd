extends SceneTree
## Auditoria da chuva sazonal (opção C): estações, probabilidades
## determinísticas, transições, partículas, raios, calor/abrigo,
## vagalumes, som, save novo/antigo e capturas opcionais.
## Uso: godot --path . --script res://tools/auditar_clima.gd -- --capturas

var _checks := 0
var _erros := 0


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _init() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := OS.get_environment("HOME") + "/workspace/godot/" + nome
	var err := img.save_png(caminho)
	_ok(err == OK, "captura " + nome)
	print("CAPTURA ", caminho, " ", img.get_size())


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var cena: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(cena)
	await _frames(10)
	var clima: Node = cena.get_node_or_null("Clima")
	var dia_noite: Node = cena.get_node_or_null("CicloDiaNoite")
	var calor: Node = cena.get_node_or_null("CalorNoite")
	var vagalumes: Node = cena.get_node_or_null("Vagalumes")
	var placement: Node = cena.get_node_or_null("Posicionamento")
	var guardar: Node = cena.get_node_or_null("GuardarJogo")
	var som: Node = cena.get_node_or_null("Som")
	var nino: Node3D = cena.get_node_or_null("Nino")
	_ok(clima != null, "clima existe na producao")
	_ok(cena.get_node_or_null("CanvasLayer/ClimaHUD") != null, "HUD do clima existe")
	if clima == null:
		print("AUDITORIA_CLIMA checks=", _checks, " ERROS=", _erros)
		quit(1)
		return
	# Calendário: 3 dias por estação, ciclo de 12.
	var esperado := ["Primavera", "Verão", "Outono", "Inverno", "Primavera"]
	for i in 5:
		clima.debug_set_dia(i * 3)
		_ok(clima.get_estacao_nome() == esperado[i], "estacao dia %d" % (i * 3))
	# Probabilidades determinísticas por estação.
	var tipos := ["chuva", "tempestade", "garoa", "chuva_fria"]
	for estacao in 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = 424242 + estacao
		var eventos := 0
		var tipo_certo := true
		for i in 4000:
			var tipo: String = clima.decidir_evento(estacao, rng)
			if tipo != "":
				eventos += 1
				tipo_certo = tipo_certo and tipo == tipos[estacao]
		var perfil: Dictionary = clima.perfil_da_estacao(estacao)
		var observado := float(eventos) / 4000.0
		print("PROBABILIDADE ", clima.ESTACOES[estacao], " esperado=",
			perfil["probabilidade"], " observado=", observado)
		_ok(absf(observado - float(perfil["probabilidade"])) < 0.035,
			"probabilidade " + clima.ESTACOES[estacao])
		_ok(tipo_certo, "tipo " + clima.ESTACOES[estacao])
	# Transição nublado -> chuva com intensidade suave.
	clima.debug_set_dia(0)
	clima.debug_force_weather("nublado", 0.01)
	clima.set("_intensidade", 0.0)
	clima.set("_nuvem", 0.8)
	clima._process(0.05)
	_ok(clima.get_estado() == "chuva", "nublado vira chuva primavera")
	var antes: float = clima.get_intensidade()
	for i in 20:
		clima._process(0.5)
	_ok(clima.get_intensidade() > antes and clima.get_intensidade() <= 0.59,
		"intensidade sobe suave ate o perfil")
	var resumo: Dictionary = clima.get_resumo()
	_ok(int(resumo["gotas_max"]) == 2200 and int(resumo["respingos_max"]) == 420,
		"teto de particulas")
	_ok(float(resumo["gotas_ratio"]) > 0.4, "gotas ativas na chuva")
	_ok(int(resumo["draw_calls_chuva"]) == 2, "chuva em 2 draw calls")
	_ok(clima.get_node("ChuvaGotas").draw_pass_1 != null, "draw pass gotas")
	_ok(clima.get_node("ChuvaRespingos").draw_pass_1 != null, "draw pass respingos")
	# Tempestade: raio distante, clarão limitado, trovão atrasado.
	clima.debug_set_dia(3)
	clima.debug_force_weather("tempestade", 120.0)
	clima.set("_intensidade", 1.0)
	clima.set("_vento", 1.0)
	clima._aplicar_fatores(true)
	var raios_antes: int = clima.get_total_raios()
	clima.debug_strike()
	_ok(clima.get_total_raios() == raios_antes + 1, "raio disparado")
	_ok(clima.get_clarao() <= 0.26, "clarao sem estrobo")
	_ok(clima.get_node("RaioDistante").visible, "fita do raio visivel")
	_ok((clima.get("_trovoes") as Array).size() >= 1, "trovao atrasado agendado")
	_ok(clima.RAIO_MIN_INTERVALO >= 7.0, "intervalo minimo entre raios")
	_ok(som != null and som.get_rain_level() > 0.5, "som de chuva por intensidade")
	_ok(som != null and som.get("_streams").has("trovao"), "trovao gerado em codigo")
	# Calor: fogueira descoberta rende menos, abrigo protege,
	# dreno sem abrigo acelera, sem zerar o aquecimento.
	var corpo_fogo := Node3D.new()
	corpo_fogo.position = Vector3(4, 1, 4)
	cena.add_child(corpo_fogo)
	var corpo_abrigo := Node3D.new()
	corpo_abrigo.position = Vector3(-6, 1, -6)
	cena.add_child(corpo_abrigo)
	placement.set("_placed", [{"kind": "fogueira", "body": corpo_fogo, "light": null, "cell": Vector2i(4, 4), "rot": 0}])
	placement.set("_shelters", [{"kind": "abrigo", "node": corpo_abrigo,
		"pos": Vector2(-6, -6), "rot": 0}])
	dia_noite.set_time_of_day(22.0)
	nino.position = Vector3(5, 1, 4)
	var taxa_chuva: float = calor._heat_rate()
	clima.debug_force_weather("limpo", 120.0)
	clima.set("_intensidade", 0.0)
	var taxa_limpo: float = calor._heat_rate()
	_ok(taxa_chuva > 0.0 and taxa_chuva < taxa_limpo,
		"fogueira descoberta rende menos na chuva")
	clima.debug_force_weather("tempestade", 120.0)
	clima.set("_intensidade", 1.0)
	nino.position = Vector3(-6, 1, -6)
	_ok(clima.is_sheltered(nino.position), "abrigo detectado")
	_ok(is_equal_approx(calor._heat_rate(), taxa_limpo),
		"dentro do abrigo aquece cheio")
	nino.position = Vector3(24, 1, 24)
	calor.debug_set_warmth(100.0)
	calor._process(1.0)
	var calor_chuva: float = calor.get_warmth()
	clima.debug_force_weather("limpo", 120.0)
	clima.set("_intensidade", 0.0)
	calor.debug_set_warmth(100.0)
	calor._process(1.0)
	var calor_limpo: float = calor.get_warmth()
	_ok(calor_chuva < calor_limpo, "chuva sem abrigo esfria mais rapido")
	# Vagalumes escondem-se na chuva e voltam sem ela.
	clima.debug_force_weather("chuva", 120.0)
	clima.set("_intensidade", 1.0)
	vagalumes._process(0.1)
	_ok(vagalumes.get_fade() < 0.01 and not vagalumes.visible,
		"vagalumes escondidos na chuva")
	clima.debug_force_weather("limpo", 120.0)
	clima.set("_intensidade", 0.0)
	vagalumes._process(0.1)
	_ok(vagalumes.get_fade() > 0.5, "vagalumes voltam sem chuva")
	# Save do clima e save antigo.
	clima.debug_set_dia(4)
	clima.debug_force_weather("tempestade", 77.0)
	clima.set("_intensidade", 0.9)
	var dados: Dictionary = clima.get_save_data()
	clima.apply_save_data({})
	_ok(clima.get_dia() == 0 and clima.get_estado() == "limpo"
		and clima.get_estacao_nome() == "Primavera", "save antigo padrao")
	clima.apply_save_data(dados)
	_ok(clima.get_dia() == 4 and clima.get_estado() == "tempestade",
		"save do clima restaura")
	_ok(guardar.save_game(true), "save_game grava clima")
	clima.apply_save_data({})
	_ok(guardar.load_game(), "save_game carrega clima")
	_ok(clima.get_dia() == 4 and clima.get_estado() == "tempestade",
		"clima volta do ficheiro")
	_ok(ProjectSettings.has_setting("shader_globals/clima_chuva")
		and ProjectSettings.has_setting("shader_globals/clima_vento"),
		"globais de shader registados")
	# Capturas das quatro estações + noite/HUD.
	if "--capturas" in OS.get_cmdline_user_args():
		placement.set("_placed", [])
		placement.set("_shelters", [])
		corpo_fogo.queue_free()
		corpo_abrigo.queue_free()
		calor.set("_faint_state", 0)
		calor.debug_set_warmth(100.0)
		nino.position = Vector3(0, 1, 10)
		nino.rotation = Vector3.ZERO
		if nino.has_method("wake_up_to"):
			nino.wake_up_to(nino.position)
		var cenarios := [
			[0, "chuva", 10.0, "ilha-de-aurora-clima-primavera.png"],
			[3, "tempestade", 15.0, "ilha-de-aurora-clima-verao-tempestade.png"],
			[6, "garoa", 11.0, "ilha-de-aurora-clima-outono-garoa.png"],
			[9, "chuva_fria", 22.0, "ilha-de-aurora-clima-inverno-noite.png"],
		]
		if "--so-tempestade" in OS.get_cmdline_user_args():
			cenarios = [cenarios[1]]
		for c in cenarios:
			clima.debug_set_dia(int(c[0]))
			clima.debug_force_weather(String(c[1]), 300.0)
			var perfil: Dictionary = clima.perfil_da_estacao(clima.get_estacao())
			clima.set("_intensidade", float(perfil["intensidade"]))
			clima.set("_nuvem", 1.0)
			clima.set("_vento", float(perfil["vento"]))
			dia_noite.set_time_of_day(float(c[2]))
			clima._aplicar_fatores(true)
			clima._atualizar_hud(true)
			await _frames(18)
			if String(c[1]) == "tempestade":
				clima.debug_strike()
				# A VM rende a ~7 FPS: segura a fita só para a foto;
				# no jogo ela dura 0,14 s.
				clima.set("_raio_visivel_t", 2.0)
			await _captura(String(c[3]))
	print("AUDITORIA_CLIMA checks=", _checks, " ERROS=", _erros)
	quit(1 if _erros > 0 else 0)
