extends SceneTree
## Auditoria das correcoes do log S24 (2026-12-19):
## sessao 548 s, 105,3 FPS medios sem limite, p99 16,7 ms,
## 13 travadas >100 ms, bateria -8% (~52%/h), temp 41,3 C,
## termico severo, draw calls medio 428 (max 590), ruinas
## setor mais caro (84,4 FPS). Correcoes: limite padrao
## 60 FPS (120 opcional), LOD perto/longe sem sobreposicao
## nem fade (antes a faixa 24-33 m desenhava os dois), e
## marcador do pior quadro no log. VM nao e FPS do S24.

const Prova := preload("res://scripts/prova_aparelho.gd")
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
	prova.set_ativo(false)
	prova.queue_free()
	nino.queue_free()
	await _frames(2)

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
