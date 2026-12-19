extends SceneTree
## Auditoria da prova no aparelho (fase 1, 2026-12-19):
## percentis/histograma, setores da rota, sessao sintetica
## com travadas conhecidas, exportacao CSV/JSON/TXT +
## resumo, integracao nas Configuracoes (botoes reais,
## painel dentro de 720 px) e custo do registo.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_prova_aparelho.gd -- --capturas
## Numeros da VM nao sao FPS do S24.

const Prova := preload("res://scripts/prova_aparelho.gd")
const SAIDA := "/home/hatch/workspace/godot/prova-aparelho-capturas/"

var _checks := 0
var _erros := 0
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


func _init() -> void:
	_run()


func _run() -> void:
	_capturar = "--capturas" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)

	# Setores da rota real.
	_ok(Prova.setor_para(Vector3(0, 1, 18)) == "praia_sul",
		"setor praia sul")
	_ok(Prova.setor_para(Vector3(32, 1, -12)) == "bosque_leste",
		"setor bosque leste")
	_ok(Prova.setor_para(Vector3(-14, 7, -11)) == "ruinas_templo",
		"setor ruinas/templo")
	_ok(Prova.setor_para(Vector3(15, 4, -4)) == "obelisco",
		"setor obelisco")
	_ok(Prova.setor_para(Vector3(4.6, 1, 3)) == "ponte_canal",
		"setor ponte/canal")
	_ok(Prova.nome_termico(0) == "nenhum"
		and Prova.nome_termico(3) == "severo"
		and Prova.nome_termico(-1) == "indisponivel",
		"nomes do estado termico")

	# Sessao sintetica: 600 quadros a 10 ms na praia,
	# 60 a 20 ms no bosque e 3 travadas de 80 ms.
	var prova: Node = Prova.new()
	root.add_child(prova)
	var nino := Node3D.new()
	nino.position = Vector3(0, 1, 18)
	root.add_child(nino)
	prova.setup(nino, null, null)
	prova.set_ativo(true)
	_ok(prova.is_ativo() and prova.is_processing(),
		"sessao liga e processa")
	var t0 := Time.get_ticks_usec()
	for i in 600:
		prova.registrar_quadro(10.0, Vector3(0, 1, 18))
	for i in 60:
		prova.registrar_quadro(20.0, Vector3(32, 1, -12))
	for i in 3:
		prova.registrar_quadro(80.0, Vector3(32, 1, -12))
	var custo_us := float(Time.get_ticks_usec() - t0) / 663.0
	print("CUSTO_REGISTO_US_POR_QUADRO ", custo_us)
	_ok(custo_us < 50.0, "registo barato (<50 us/quadro na VM)")
	var r: Dictionary = prova.resumo()
	_ok(int(r["quadros"]) == 663, "quadros registados 663")
	_ok(absf(float(r["fps_medio"]) - 90.0) < 3.0,
		"FPS medio sintetico ~90")
	_ok(float(r["quadro_p95_ms"]) <= 20.0
		and float(r["quadro_p99_ms"]) <= 20.0,
		"p95/p99 sinteticos <=20 ms")
	_ok(absf(float(r["quadro_pior_ms"]) - 80.0) < 0.01,
		"pior quadro 80 ms")
	var trav: Dictionary = r["travadas"]
	_ok(int(trav["50ms"]) == 3 and int(trav["100ms"]) == 0,
		"travadas 50 ms = 3, 100 ms = 0")
	var setores: Array = r["setores_por_custo"]
	_ok(setores.size() == 2
		and String(setores[0]["setor"]) == "bosque_leste",
		"setor mais caro primeiro (bosque)")
	_ok(String(r["plataforma"]) == OS.get_name()
		and int(r["meta_fps"]) == 60,
		"resumo marca plataforma e meta 60")

	# Exportacao real: CSV com cabecalho, JSON legivel,
	# TXT com o resumo e area de transferencia.
	var exp: Dictionary = prova.exportar()
	_ok(FileAccess.file_exists(String(exp["csv"]))
		and FileAccess.file_exists(String(exp["json"]))
		and FileAccess.file_exists(String(exp["txt"])),
		"exporta CSV/JSON/TXT")
	var csv := FileAccess.get_file_as_string(String(exp["csv"]))
	_ok(csv.begins_with("tempo_s,fps,quadro_medio_ms")
		and "setor" in csv and "bateria_pct" in csv
		and "temp_bateria_c" in csv and "draw_calls" in csv,
		"CSV com FPS/setor/bateria/temp/draw calls")
	var json: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(String(exp["json"])))
	_ok(json is Dictionary
		and int((json as Dictionary)["quadros"]) == 663,
		"JSON do resumo legivel")
	_ok("prova no aparelho" in String(exp["texto"])
		and "Setores por custo" in String(exp["texto"]),
		"resumo em texto completo")
	prova.set_ativo(false)
	_ok(not prova.is_processing(), "desligada nao processa (custo zero)")
	prova.queue_free()
	nino.queue_free()
	await _frames(2)

	# Integracao no jogo: no, botoes e painel.
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	var main: Node = cena.instantiate()
	root.add_child(main)
	await _frames(30)
	var no_prova: Node = main.get_node_or_null("ProvaAparelho")
	_ok(no_prova != null, "ProvaAparelho no jogo")
	_ok(main.has_method("is_prova_aparelho_on")
		and main.has_method("get_prova_aparelho"),
		"main expoe estado da prova")
	var btn: Button = main.find_child("BotaoProvaAparelho", true, false)
	var btn_exp: Button = main.find_child("BotaoExportarProva", true, false)
	_ok(btn != null and btn_exp != null,
		"botoes Prova/Exportar nas Configuracoes")
	if btn != null and btn_exp != null:
		_ok(btn.custom_minimum_size.y >= 50.0
			and btn_exp.custom_minimum_size.y >= 50.0,
			"alvos de toque >=50 px")
	main.call("_toggle_settings")
	await _frames(8)
	var painel: Control = main.get("_settings_panel")
	if painel != null:
		var rect := painel.get_global_rect()
		print("PAINEL_CONFIG ", rect)
		_ok(rect.size.y <= 720.0 and rect.position.y >= 0.0
			and rect.end.y <= 720.0,
			"painel de Configuracoes dentro de 720 px")
	if _capturar:
		DirAccess.make_dir_recursive_absolute(SAIDA)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		_ok(img.save_png(SAIDA + "01-configuracoes-prova.png") == OK,
			"captura configuracoes")
		print("CAPTURA ", SAIDA, "01-configuracoes-prova.png")
	# Ligar pela funcao do botao e exportar sem erro.
	main.call("_on_prova_toggle")
	await _frames(3)
	_ok(bool(main.call("is_prova_aparelho_on"))
		and no_prova != null and bool(no_prova.call("is_ativo")),
		"botao liga a sessao")
	main.call("_on_prova_export_pressed")
	await _frames(2)
	main.call("_on_prova_toggle")
	_ok(not bool(main.call("is_prova_aparelho_on")),
		"botao desliga a sessao")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
