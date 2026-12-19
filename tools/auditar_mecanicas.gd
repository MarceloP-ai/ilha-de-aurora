extends SceneTree
## Auditoria das melhorias de mecânicas (2026-12-19):
## save com backup recuperável, bússola do objetivo, fonte
## de material mais próxima, fila de avisos, previsão do
## clima, aviso de entardecer e alerta de ferramenta.
## Uso: HOME isolado + xvfb-run godot --path . \
##   --resolution 1280x720 --script res://tools/auditar_mecanicas.gd

const SAIDA := "/home/hatch/workspace/godot/mecanicas-producao-capturas/"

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
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	var main: Node3D = cena.instantiate()
	root.add_child(main)
	await _frames(35)
	var nino: Node3D = main.get_node("Nino")
	var recursos: Node = main.get_node("Recursos")
	var missoes: Node = main.get_node("Missoes")
	var ferramentas: Node = main.get_node("Ferramentas")
	var clima: Node = main.get_node("Clima")
	var calor: Node = main.get_node("CalorNoite")
	var dia_noite: Node = main.get_node("CicloDiaNoite")
	var guardar: Node = main.get_node("GuardarJogo")
	var hud: Node = main.get_node("HudNovo")
	nino.set("_intro_lying", false)
	nino.position = Vector3(-0.7, nino.position.y, 17.6)

	# Bússola: passo 1 aponta os destroços com rumo de ecrã.
	missoes.call("apply_save_data", {"step": 0, "done": false})
	await _frames(3)
	var alvo: Dictionary = missoes.call("alvo_objetivo")
	_ok(not alvo.is_empty(), "busssola tem alvo no passo 1")
	_ok(String(alvo.get("rotulo", "")) == "destroços",
		"busssola aponta destrocos")
	_ok(float(alvo.get("dist", 0.0)) > 2.0,
		"busssola mede distancia")
	var seta := main.find_child("SetaObjetivo", true, false) as Polygon2D
	_ok(seta != null and seta.visible, "seta da bussola visivel")
	_ok(seta != null and is_equal_approx(
		seta.rotation, float(alvo.get("angulo", 999.0))),
		"seta roda para o rumo do alvo")
	var detalhe := String(hud.call("_texto_detalhe", "objetivo"))
	_ok(detalhe.contains("Bússola:"), "detalhe do objetivo mostra bussola")

	# Fonte acessível e falta com orientação.
	var fonte: Dictionary = recursos.call("fonte_coleta_mais_proxima")
	_ok(not fonte.is_empty() and bool(fonte.get("acessivel", false)),
		"fonte de coleta acessivel sem ferramenta")
	var falta := String(recursos.call("texto_falta_com_fonte",
		{"madeira": 2, "folhas": 1}))
	_ok(falta.contains("Faltam") and falta.contains("Fonte mais próxima"),
		"falta de material indica fonte")
	var entrada_tocha: Dictionary = recursos.call(
		"get_survival_book_entry", "tocha")
	var estado: Dictionary = recursos.call(
		"get_survival_book_state", entrada_tocha)
	_ok(String(estado.get("nota", "")).contains("Fonte mais próxima"),
		"Livro orienta para a fonte em falta")

	# Fila de avisos: importante não é apagado por outro aviso.
	recursos.call("show_toast", "Aviso um")
	recursos.call("show_toast", "Aviso dois")
	_ok(String(recursos.call("get_toast_text")) == "Aviso um",
		"primeiro aviso continua visivel")
	_ok((recursos.call("get_toast_fila") as Array).has("Aviso dois"),
		"segundo aviso entra na fila")
	recursos.call("show_toast", "+1 Madeira")
	_ok(String(recursos.call("get_toast_text")) == "Aviso um",
		"coleta nao apaga aviso importante")

	# Ferramenta: aviso ao cruzar 20 de durabilidade.
	recursos.call("debug_set_inventory",
		{"madeira": 9, "folhas": 9, "pedra": 9, "sucata": 9,
			"minerio": 0})
	_ok(bool(ferramentas.call("craft_tool", "machado")),
		"machado criado para teste")
	_ok(bool(ferramentas.call("equip", "machado")),
		"machado equipado para teste")
	ferramentas.call("debug_set_durability", "machado", 24)
	ferramentas.call("use_hit")
	_ok(int(ferramentas.call("get_durability", "machado")) == 19,
		"durabilidade cruza para 19")
	var fila: Array = recursos.call("get_toast_fila")
	_ok(String(recursos.call("get_toast_text")).contains("quase a partir")
		or fila.any(func(t): return String(t).contains("quase a partir")),
		"aviso de ferramenta quase a partir")

	# Clima: previsão e resumo do amanhecer.
	clima.call("debug_set_dia", 1)
	clima.call("debug_force_weather", "nublado", 60.0)
	_ok(String(clima.call("get_previsao_texto")).contains("a chegar"),
		"previsao nublado anuncia chuva")
	_ok(String(clima.call("get_resumo_amanhecer")).contains("Dia 2"),
		"resumo do amanhecer tem dia e clima")

	# Entardecer: aviso único com o que falta.
	dia_noite.call("set_time_of_day", 19.0)
	calor.set("_aviso_entardecer_feito", false)
	calor.call("_verificar_aviso_entardecer")
	fila = recursos.call("get_toast_fila")
	var texto_atual := String(recursos.call("get_toast_text"))
	_ok(texto_atual.contains("A noite vem aí")
		or fila.any(func(t): return String(t).contains("A noite vem aí")),
		"aviso de entardecer lista preparacao")
	var tamanho_fila := fila.size()
	calor.call("_verificar_aviso_entardecer")
	_ok((recursos.call("get_toast_fila") as Array).size() == tamanho_fila,
		"aviso de entardecer nao repete")

	# Save: segunda gravação preserva a primeira em .bak;
	# corromper o principal recupera a cópia anterior.
	guardar.set("_save_path", "user://auditoria_mecanicas.cfg")
	guardar.set("_backup_path", "user://auditoria_mecanicas.cfg.bak")
	guardar.set("_temp_path", "user://auditoria_mecanicas.cfg.tmp")
	guardar.call("delete_save")
	recursos.call("debug_set_inventory", {"madeira": 7})
	dia_noite.call("set_time_of_day", 10.0)
	_ok(bool(guardar.call("save_game", true)), "save inicial grava")
	recursos.call("debug_set_inventory", {"madeira": 3})
	_ok(bool(guardar.call("save_game", true)), "segundo save grava")
	_ok(FileAccess.file_exists("user://auditoria_mecanicas.cfg.bak"),
		"backup do save anterior existe")
	_ok(not FileAccess.file_exists("user://auditoria_mecanicas.cfg.tmp"),
		"temporario do save nao fica para tras")
	var f := FileAccess.open("user://auditoria_mecanicas.cfg",
		FileAccess.WRITE)
	f.store_string("isto nao e um save")
	f.close()
	recursos.call("debug_set_inventory", {"madeira": 0})
	_ok(bool(guardar.call("load_game")), "save corrompido recupera backup")
	_ok(bool(guardar.call("ultimo_carregamento_recuperado")),
		"recuperacao do save e sinalizada")
	_ok(int((recursos.call("get_inventory") as Dictionary)["madeira"]) == 7,
		"backup repoe o estado anterior")
	guardar.call("delete_save")
	_ok(not bool(guardar.call("has_save")),
		"apagar save remove principal e backup")

	await _frames(6)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + "01-bussola-objetivo.png") == OK,
		"captura bussola")
	print("AUDITORIA MECANICAS: %d verificacoes, %d erros" % [
		_checks, _erros])
	quit(1 if _erros > 0 else 0)
