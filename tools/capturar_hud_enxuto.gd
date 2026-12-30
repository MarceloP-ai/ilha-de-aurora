extends SceneTree
## Capturas de gameplay do HUD enxuto (1280x720, VM/Xvfb —
## NAO e prova no S24). Uso:
##   godot --path . --resolution 1280x720 \
##     --script res://tools/capturar_hud_enxuto.gd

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
	await _esperar(15)
	await _foto("hud-enxuto-dialogo.png")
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
	print("CAPTURAS_HUD fim")
	quit(0)
