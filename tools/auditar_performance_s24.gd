extends SceneTree
## Auditoria das correcoes do log S24 (2026-12-19):
## sessao 548 s, 105,3 FPS medios sem limite, p99 16,7 ms,
## 13 travadas >100 ms, bateria -8% (~52%/h), temp 41,3 C,
## termico severo, draw calls medio 428 (max 590), ruinas
## setor mais caro (84,4 FPS). Correcoes: limite padrao
## 60 FPS (120 opcional), LOD perto/longe sem sobreposicao
## nem fade (antes a faixa 24-33 m desenhava os dois), e
## marcador do pior quadro no log. VM nao e FPS do S24.
##
## Segundo log (283 s, limite 60): 59,3 FPS, p95 16,7,
## p99 20 (balde), pior 143 ms, travadas 74/42/21/13,
## draw calls medio 425 (max 600), primitivas max 251.394,
## bateria 12%->9% (38,2%/h, fora do protocolo 40-80%),
## temp 36,4 C, termico leve. Termico/bateria melhoraram;
## p99 e travadas nao. Correcoes: sombra ortogonal 48 m +
## mapa 2048 (antes PSSM2 120 m + 4096), autosave em
## thread, prova sem recriar objetos Java (30 s), visual
## dia/noite a 15 Hz, clima a 10 Hz, HUD/destaque sem
## escrita redundante, log com lista de travadas >50 ms.

const Prova := preload("res://scripts/prova_aparelho.gd")
const SaveScript := preload("res://scripts/save_game.gd")
const FONTES_LOD: Array[String] = [
	"res://scripts/cerca_ruinas.gd",
	"res://scripts/amontoados_gestor.gd",
	"res://scripts/arbusto.gd",
	"res://scripts/bosque.gd",
	"res://scripts/resources.gd",
	"res://scripts/rocha_comum.gd",
	"res://scripts/rochas_gestor.gd",
	"res://scripts/terreno_migracao.gd",
]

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


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)

	# LOD: nenhum fade, nenhuma margem, perto/longe encontram-se.
	for caminho in FONTES_LOD:
		var fonte := FileAccess.get_file_as_string(caminho)
		_ok(not ("VISIBILITY_RANGE_FADE_SELF" in fonte),
			"sem fade LOD " + caminho.get_file())
		_ok(not ("_margin = 3.0" in fonte)
			and not ("_margin = 4.0" in fonte),
			"sem margem LOD " + caminho.get_file())
	var cerca := FileAccess.get_file_as_string(FONTES_LOD[0])
	_ok("visibility_range_begin = 28.5" in cerca
		and "visibility_range_end = 28.5" in cerca,
		"cerca ruinas LOD encontra-se em 28,5 m")

	# Marcador do pior quadro (setor/posicao/limite/bateria-h).
	var prova: Node = Prova.new()
	root.add_child(prova)
	var nino := Node3D.new()
	root.add_child(nino)
	prova.setup(nino, null, null)
	prova.set_ativo(true)
	for i in 100:
		prova.registrar_quadro(10.0, Vector3(0, 1, 18))
	prova.registrar_quadro(146.0, Vector3(-14, 7, -11))
	var r: Dictionary = prova.resumo()
	_ok(String(r["pior_setor"]) == "ruinas_templo"
		and absf(float(r["quadro_pior_ms"]) - 146.0) < 0.01,
		"pior quadro marcado nas ruinas")
	_ok(int(r["limite_fps"]) == Engine.max_fps,
		"resumo regista limite de FPS")
	_ok("Pior quadro em ruinas_templo" in prova.resumo_texto(r),
		"texto do log traz o pior quadro")
	var lista: Array = r.get("travadas_lista", [])
	_ok(lista.size() == 1
		and String(lista[0]["setor"]) == "ruinas_templo"
		and "Travadas >50 ms:" in prova.resumo_texto(r),
		"log lista travadas >50 ms com setor/tempo")
	_ok(Prova.indice_histograma(17.0) \
		!= Prova.indice_histograma(19.0),
		"histograma fino junto a meta (18/20 ms)")
	_ok(Prova.media_pior_fracao_histograma(
		[0, 0, 0, 0, 0, 0, 99, 0, 0, 0, 0, 0, 0, 1, 0],
		0.01) >= 100.0, "1% pior e media do pior 1%")
	prova.set_ativo(false)
	prova.queue_free()
	nino.queue_free()
	await _frames(2)


	# Segundo log: sombra ortogonal curta + mapa 2048.
	var cena_txt := FileAccess.get_file_as_string(
		"res://scenes/main.tscn")
	_ok("directional_shadow_mode = 0" in cena_txt
		and "directional_shadow_max_distance = 48.0" in cena_txt,
		"sombra ortogonal 48 m (sem PSSM2 120 m)")
	_ok(int(ProjectSettings.get_setting(
		"rendering/lights_and_shadows/directional_shadow/size",
		0)) == 2048, "mapa de sombra direcional 2048")

	# Throttles de trabalho por quadro (fontes).
	var dn := FileAccess.get_file_as_string(
		"res://scripts/day_night.gd")
	_ok("1.0 / 15.0" in dn and "_minuto_rotulo" in dn,
		"dia/noite visual a 15 Hz e rotulo por minuto")
	var clima_txt := FileAccess.get_file_as_string(
		"res://scripts/clima.gd")
	_ok("_fatores_t >= 0.1" in clima_txt
		and "_grelha_emissor" in clima_txt,
		"clima fatores a 10 Hz e emissor por grelha")
	var missoes_txt := FileAccess.get_file_as_string(
		"res://scripts/missions.gd")
	_ok("_hud_label.text != texto" in missoes_txt
		and "texto_alvo_objetivo()" not in missoes_txt.split(
			"func _atualizar_bussola")[1].split("func ")[0],
		"HUD objetivo sem escrita/recomputo redundante")
	var destaque_txt := FileAccess.get_file_as_string(
		"res://scripts/destaque_noite.gd")
	_ok("_sync_t >= 0.25" in destaque_txt
		and "_tempo_revarredura >= 1.0" in destaque_txt,
		"destaque fixos espacados, revarredura 1 s")

	# Autosave em thread: escrita segura estatica + fonte.
	var save_txt := FileAccess.get_file_as_string(
		"res://scripts/save_game.gd")
	_ok("WorkerThreadPool.add_task" in save_txt
		and "save_game(true, true)" in save_txt,
		"autosave assincrono em thread")
	var cfg_teste := ConfigFile.new()
	cfg_teste.set_value("meta", "version", 3)
	cfg_teste.set_value("nino", "x", 1.0)
	cfg_teste.set_value("nino", "z", 2.0)
	cfg_teste.set_value("time", "hour", 8.0)
	var base_teste := "user://auditoria_perf_save"
	_ok(SaveScript._gravar_texto_seguro(cfg_teste.encode_to_text(),
		base_teste + ".cfg", base_teste + ".bak",
		base_teste + ".tmp"), "escrita segura grava e valida")
	_ok(SaveScript._ficheiro_save_valido(base_teste + ".cfg"),
		"save da escrita segura e valido")
	cfg_teste.set_value("nino", "x", 3.0)
	_ok(SaveScript._gravar_texto_seguro(cfg_teste.encode_to_text(),
		base_teste + ".cfg", base_teste + ".bak",
		base_teste + ".tmp")
		and SaveScript._ficheiro_save_valido(base_teste + ".bak"),
		"segunda escrita preserva backup valido")
	for suf in [".cfg", ".bak", ".tmp"]:
		DirAccess.remove_absolute(base_teste + suf)

	# Jogo: limite padrao aplicado e botao nas Configuracoes.
	var cena: PackedScene = load("res://scenes/main.tscn")
	var main: Node = cena.instantiate()
	root.add_child(main)
	await _frames(30)
	_ok(main.has_method("limite_fps")
		and int(main.call("limite_fps")) in [60, 120],
		"limite de FPS 60/120 no jogo")
	_ok(Engine.max_fps == int(main.call("limite_fps")),
		"Engine.max_fps segue a definicao")
	var btn: Button = main.find_child("BotaoLimiteFps", true, false)
	_ok(btn != null and btn.custom_minimum_size.y >= 50.0,
		"botao Limite FPS nas Configuracoes")
	var antes := int(main.call("limite_fps"))
	main.call("_on_limite_fps_toggle")
	_ok(int(main.call("limite_fps")) != antes
		and Engine.max_fps == int(main.call("limite_fps")),
		"alternar limite aplica na hora")
	main.call("_on_limite_fps_toggle")
	_ok(int(main.call("limite_fps")) == antes,
		"alternar de volta repoe o limite")
	main.call("_toggle_settings")
	await _frames(8)
	var painel: Control = main.get("_settings_panel")
	if painel != null:
		var rect := painel.get_global_rect()
		print("PAINEL_CONFIG ", rect)
		_ok(rect.end.y <= 720.0 and rect.position.y >= 0.0,
			"painel continua dentro de 720 px")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)
