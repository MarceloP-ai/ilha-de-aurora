extends SceneTree
## Auditoria da interface Configuracoes V2 (2026-12-19):
## painel largo Jogo|Acessibilidade, linhas com estado/pilula,
## prova/exportar, limite 60/120, acessibilidade e toque real.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_configuracoes_v2.gd

const SAIDA := "/home/hatch/workspace/godot/icones-configuracoes-producao-capturas/"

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


func _toque(pos: Vector2, premido: bool, indice: int = 21) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = indice
	ev.pressed = premido
	ev.position = pos
	Input.parse_input_event(ev)


func _tocar(c: Control, indice: int = 21) -> void:
	var centro := c.get_global_rect().get_center()
	_toque(centro, true, indice)
	await _frames(3)
	_toque(centro, false, indice)
	await _frames(6)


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
	nino.set("_intro_lying", false)
	nino.set("_waking", false)
	main.call("_toggle_settings")
	await _frames(25)
	var painel: Control = main.get("_settings_panel")
	var rect := painel.get_global_rect()
	_ok(painel.name == "PainelConfigV2", "painel V2 presente")
	_ok(rect.position.x >= 0.0 and rect.position.y >= 0.0
		and rect.end.x <= 1280.0 and rect.end.y <= 720.0,
		"painel V2 cabe em 1280x720 " + str(rect))
	_ok(rect.size.x >= 1050.0, "painel largo da referencia")

	var nomes := ["BotaoSom", "BotaoFps", "BotaoLimiteFps",
		"BotaoGotas", "BotaoEditarHud", "BotaoGuardar",
		"BotaoCarregar", "BotaoProvaAparelho", "BotaoExportarProva",
		"BotaoReiniciar", "BotaoContinuar", "BotaoFecharConfig",
		"BotaoTextoEscala", "BotaoAltoContraste", "BotaoIconesTexto",
		"BotaoReduzirMovimento", "BotaoChuvaSuave", "BotaoVibracao",
		"BotaoColetaModo"]
	var botoes := {}
	for nome in nomes:
		var b := painel.find_child(nome, true, false) as Button
		botoes[nome] = b
		_ok(b != null and b.get_global_rect().size.x >= 44.0
			and b.get_global_rect().size.y >= 44.0,
			"alvo >=44px " + nome)

	# Sem sobreposicao entre botoes visiveis do painel.
	var sobreposicoes := 0
	for i in range(nomes.size()):
		for j in range(i + 1, nomes.size()):
			var a: Button = botoes[nomes[i]]
			var b: Button = botoes[nomes[j]]
			if a != null and b != null and a.visible and b.visible \
					and a.get_global_rect().intersects(b.get_global_rect()):
				sobreposicoes += 1
	_ok(sobreposicoes == 0, "sem sobreposicao de botoes")

	# Icones do Marcelo: 20 nos (18 botoes + 2 rotulos duplos),
	# 18 destinos distintos do atlas, regioes 128x128 validas.
	var icones := painel.find_children("IconeConfig", "TextureRect", true, false)
	var destinos := {}
	var regioes_ok := true
	for tr in icones:
		destinos[String(tr.get_meta("destino"))] = true
		var at := (tr as TextureRect).texture as AtlasTexture
		if at == null or at.atlas == null or at.region.size != Vector2(128, 128):
			regioes_ok = false
	_ok(icones.size() == 20, "20 icones no painel (%d)" % icones.size())
	_ok(destinos.size() == 18, "18 destinos de icone (%d)" % destinos.size())
	_ok(regioes_ok, "regioes do atlas 128x128 com textura")
	var esperado := ["som", "fps", "limite", "gotas", "hud",
		"progresso", "prova", "reiniciar", "continuar", "guardar",
		"exportar", "texto", "contraste", "chuva", "vibracao",
		"coleta", "icones_texto", "movimento"]
	var faltam := 0
	for d in esperado:
		if not destinos.has(d):
			faltam += 1
	_ok(faltam == 0, "nenhum destino de icone em falta")

	# Interruptores tem estado escrito + pilula (nao so cor).
	for nome in ["BotaoSom", "BotaoFps", "BotaoGotas",
			"BotaoAltoContraste", "BotaoVibracao"]:
		var b: Button = botoes[nome]
		var estado := b.find_child("EstadoConfig", true, false) as Label
		var pilula := b.find_child("PilulaConfig", true, false)
		_ok(estado != null and estado.text in ["Ligado", "Desligado",
			"Ligada", "Desligada"] and pilula != null,
			"estado+pilula " + nome)

	await _captura("01-configuracoes-v2-100.png")

	# Toque real: Som alterna e pilula acompanha.
	var som: Button = botoes["BotaoSom"]
	var estado_som := som.find_child("EstadoConfig", true, false) as Label
	var antes := estado_som.text
	await _tocar(som)
	_ok(estado_som.text != antes, "toque real alterna Som")
	await _tocar(som)
	_ok(estado_som.text == antes, "toque real repoe Som")

	# Limite continua seletor 60/120, nunca toggle generico.
	var limite: Button = botoes["BotaoLimiteFps"]
	var estado_lim := limite.find_child("EstadoConfig", true, false) as Label
	_ok("60 FPS" in estado_lim.text or "120 FPS" in estado_lim.text,
		"limite mostra valor 60/120")
	var limite_antes := int(main.call("limite_fps"))
	await _tocar(limite)
	_ok(int(main.call("limite_fps")) != limite_antes
		and int(main.call("limite_fps")) in [60, 120],
		"toque alterna limite 60/120")
	await _tocar(limite)
	_ok(int(main.call("limite_fps")) == limite_antes,
		"limite repoe valor")

	# Prova do aparelho liga/desliga; Exportar continua presente.
	var prova: Button = botoes["BotaoProvaAparelho"]
	var prova_antes := bool(main.call("is_prova_aparelho_on"))
	await _tocar(prova)
	_ok(bool(main.call("is_prova_aparelho_on")) != prova_antes,
		"toque alterna prova do aparelho")
	await _tocar(prova)
	_ok(bool(main.call("is_prova_aparelho_on")) == prova_antes,
		"prova repoe estado")
	_ok(botoes["BotaoExportarProva"] != null, "exportar prova presente")

	# Toque real nos dois extras novos (icones+texto/movimento).
	for par in [["BotaoIconesTexto", "is_icones_texto"],
			["BotaoReduzirMovimento", "is_reduzir_movimento"]]:
		var antes_extra := bool(main.call(par[1]))
		await _tocar(botoes[par[0]])
		_ok(bool(main.call(par[1])) != antes_extra,
			"toque real alterna " + par[0])
		await _tocar(botoes[par[0]])
		_ok(bool(main.call(par[1])) == antes_extra,
			"toque real repoe " + par[0])

	# Texto 130% sem sair do painel; captura para inspecao.
	var texto: Button = botoes["BotaoTextoEscala"]
	while float(main.call("texto_escala")) < 1.29:
		await _tocar(texto)
	_ok(is_equal_approx(float(main.call("texto_escala")), 1.30),
		"texto 130% selecionavel")
	await _frames(10)
	rect = painel.get_global_rect()
	_ok(rect.end.x <= 1280.0 and rect.end.y <= 720.0,
		"painel 130% continua em 1280x720")
	await _captura("02-configuracoes-v2-130.png")
	# Repoe 100% para nao deixar preferencia da auditoria.
	await _tocar(texto)
	_ok(is_equal_approx(float(main.call("texto_escala")), 1.0),
		"texto repoe 100%")

	# Reiniciar mantem confirmacao em dois toques (nao reinicia aqui).
	var reiniciar: Button = botoes["BotaoReiniciar"]
	await _tocar(reiniciar)
	_ok(bool(main.get("_restart_armed")),
		"reiniciar arma confirmacao sem executar")
	main.call("_toggle_settings")
	await _frames(10)
	_ok(not bool(main.call("is_settings_open")),
		"fechar configuracoes")
	main.call("_toggle_settings")
	await _frames(10)
	_ok(not bool(main.get("_restart_armed")),
		"reabrir desarma reiniciar")

	# X fecha; Continuar tambem.
	await _tocar(botoes["BotaoFecharConfig"])
	await _frames(10)
	_ok(not bool(main.call("is_settings_open")), "X fecha configuracoes")
	main.call("_toggle_settings")
	await _frames(10)
	await _tocar(botoes["BotaoContinuar"])
	await _frames(10)
	_ok(not bool(main.call("is_settings_open")),
		"Continuar fecha configuracoes")

	print("AUDITORIA CONFIG V2: %d verificacoes, %d erros" % [
		_checks, _erros])
	quit(1 if _erros > 0 else 0)
