extends SceneTree
## Capturas de gameplay do HUD enxuto (1280x720, VM/Xvfb —
## NAO e prova no S24). Inclui estados dos itens 1-3
## (2026-12-30): icones agachar/construir, cooldown a meio,
## vida a piscar no dano, energia a faltar, moedas a subir,
## dialogo a deslizar e reduzir movimento. Uso:
##   godot --path . --resolution 1280x720 \
##     --script res://tools/capturar_hud_enxuto.gd

const HudEnxuto := preload("res://ui/hud_enxuto.gd")
const IconesHud := preload("res://ui/icones_hud_dados.gd")


func _init() -> void:
	_run.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var caminho := "res://capturas/" + nome
	var err := img.save_png(caminho)
	print("CAPTURA ", caminho, " err=", err,
		" tamanho=", img.get_size())


func _zona(cena: String) -> Node:
	var ps := load(cena) as PackedScene
	var no := ps.instantiate()
	root.add_child(no)
	await _esperar(30)
	return no


func _libertar(no: Node) -> void:
	root.remove_child(no)
	no.queue_free()
	await _esperar(10)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://capturas")
	var so_estados := "--so-estados" in OS.get_cmdline_user_args()
	if not so_estados:
		# Vilarejo: praca, dialogo e mochila em grade.
		var vila := await _zona(
			"res://scenes/vilarejo_medieval.tscn")
		vila.call("_zona_teleportar", Vector2(0, 9.0),
			Vector2(0.4, 1))
		vila.set("zona_camera_alvo", Vector3.ZERO)
		vila.call("_zona_atualizar_hud")
		await _esperar(20)
		await _foto("hud-enxuto-vilarejo.png")
		vila.call("_rui_abrir_dialogo")
		await _esperar(1)
		await _foto("hud-itens123-dialogo-deslizando.png")
		await _esperar(20)
		await _foto("hud-enxuto-dialogo.png")
		# Loja do Mercador: icones da folha nos itens a venda.
		vila.call("_zona_fechar_dialogo")
		await _esperar(20)
		vila.call("_merc_abrir_dialogo")
		await _esperar(20)
		await _foto("hud-folha-loja.png")
		vila.call("_zona_fechar_dialogo")
		await _esperar(1)
		await _foto("hud-itens123-dialogo-saindo.png")
		await _esperar(20)
		vila.call("_rui_abrir_dialogo")
		await _esperar(20)
		vila.call("_zona_fechar_paineis")
		var inv: Dictionary = vila.get("zona_inventario")
		inv["espada_ferro"] = 1
		inv["escudo_carvalho"] = 1
		inv["pao"] = 3
		inv["flechas"] = 12
		inv["la"] = 2
		vila.set("zona_arma_selecionada", "espada")
		var sistemas: Node = vila.get("sistemas")
		sistemas.call("_abrir", "mochila")
		await _esperar(15)
		await _foto("hud-enxuto-mochila.png")
		sistemas.call("_fechar")
		await _libertar(vila)
		# Floresta: combate (spawn) e furtivo agachado.
		var floresta := await _zona("res://scenes/floresta.tscn")
		await _foto("hud-enxuto-floresta-combate.png")
		floresta.set("ref_modo", "agachado")
		floresta.call("_atualizar_hud_furtivo")
		floresta.call("_atualizar_hud_real")
		await _esperar(10)
		await _foto("hud-enxuto-floresta-furtivo.png")
		await _libertar(floresta)
		# Mina e fazenda no spawn.
		var mina := await _zona("res://scenes/mina.tscn")
		await _foto("hud-enxuto-mina.png")
		await _libertar(mina)
		var fazenda := await _zona("res://scenes/fazenda.tscn")
		await _foto("hud-enxuto-fazenda.png")
		await _libertar(fazenda)

	# Estados itens 1-3 sobre fundo escuro (leitura dos
	# icones/estados sem o mundo atras).
	var fundo := ColorRect.new()
	fundo.color = Color(0.10, 0.16, 0.14)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(fundo)
	var camada := CanvasLayer.new()
	root.add_child(camada)
	var hud = HudEnxuto.new()
	camada.add_child(hud)
	hud.setup("Floresta")
	hud.criar_joystick()
	var primaria := Button.new()
	primaria.text = "Atacar"
	primaria.icon = IconesHud.icone("atacar")
	camada.add_child(primaria)
	var sec_agachar := Button.new()
	sec_agachar.text = "Agachar"
	sec_agachar.icon = IconesHud.icone("agachar")
	camada.add_child(sec_agachar)
	var sec_construir := Button.new()
	sec_construir.text = "Construir"
	sec_construir.icon = IconesHud.icone("construir")
	camada.add_child(sec_construir)
	hud.definir_slot(primaria, 0)
	hud.definir_slot(sec_agachar, 1)
	hud.definir_slot(sec_construir, 2)
	hud.atualizar_estado(100.0, 34.0, 55, 1, 9.0)
	await _esperar(30)
	# Dano (vida pisca) + energia falta + moedas sobem +
	# cooldown a meio, tudo no mesmo instante da foto.
	hud.atualizar_estado(64.0, 34.0, 80, 1, 9.0)
	hud.avisar_energia_insuficiente()
	hud.set_cooldown(primaria, 0.30, 0.60)
	hud._tempo = 0.0604
	hud._process(0.30)
	await _esperar(3)
	await _foto("hud-itens123-estados.png")
	# Reduzir movimento: mesmos estados, sem animacao.
	var p: Dictionary = hud.prefs.duplicate()
	p["reduzir_movimento"] = true
	hud.aplicar_prefs(p)
	hud.atualizar_estado(64.0, 34.0, 105, 1, 9.0)
	hud.avisar_energia_insuficiente()
	hud._process(0.30)
	await _esperar(3)
	await _foto("hud-itens123-reduzir-movimento.png")
	camada.queue_free()
	fundo.queue_free()
	await _esperar(5)
	print("CAPTURAS_HUD fim")
	quit(0)
