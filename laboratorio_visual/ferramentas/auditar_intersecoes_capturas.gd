extends SceneTree
## Capturas da auditoria de interseções (Xvfb, sem --headless).
## Uso: xvfb-run -a godot --path . -s
##   res://laboratorio_visual/ferramentas/auditar_intersecoes_capturas.gd
## Gera 5 PNGs em ~/workspace/godot/ilha-de-aurora-intersecoes-*.png:
##   geral (câmara do jogo no spawn), setor-vegetacao, flor-pedra,
##   tocha-caverna (Nino movido para dentro da caverna para o teto
##   desvanecer) e setor-topo (vista de cima do setor).

const SAIDA := "/home/hatch/workspace/godot/ilha-de-aurora-intersecoes-"

func _cam_iso(alvo: Vector3, dist: float, tamanho: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.position = alvo + Vector3(dist, dist, dist)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 120.0
	cam.current = true
	return cam

func _captura(nome: String, frames: int = 40) -> void:
	for i in range(frames):
		await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var err := img.save_png(SAIDA + nome + ".png")
	print("auditar_capturas: ", nome, " err=", err, " ", img.get_width(), "x", img.get_height())

func _init() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	print("auditar_capturas: nino=", nino != null,
		" draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

	# 1. Vista geral do jogo (câmara da cena, Nino no spawn).
	await _captura("geral", 60)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("auditar_capturas: draw_calls_dia=", draws)

	# 2. Vegetação do setor: arbusto+pedra (42.5,1.5,-0.5) e flor
	# dentro do arbusto (42,1.5,3.9) — uma só vista cobre os dois.
	var cam2 := _cam_iso(Vector3(43.0, 1.5, 1.5), 7.0, 11.0)
	inst.add_child(cam2)
	await _captura("setor-vegetacao", 40)
	cam2.queue_free()

	# 3. Flor de demonstração movida (39.5,1.3,5.0) — antes dentro da
	# pedra em (40,1.3,6.2); agora fora da faixa, na areia a norte da pedra.
	var cam3 := _cam_iso(Vector3(39.5, 1.3, 5.0), 6.0, 6.0)
	inst.add_child(cam3)
	await _captura("flor-pedra", 40)
	cam3.queue_free()

	# 4. Chama da tocha oeste da caverna vs parede (44.15,2.3,-4.0):
	# pôr o Nino dentro da caverna para o teto desvanecer (alfa 0.10).
	if nino != null:
		nino.global_position = Vector3(45.0, 1.0, -4.0)
		nino.velocity = Vector3.ZERO
	var cam4 := _cam_iso(Vector3(44.15, 2.3, -4.0), 5.0, 5.0)
	inst.add_child(cam4)
	await _captura("tocha-caverna", 60)
	cam4.queue_free()

	# 5. Vista de cima do setor (x 31..61, z -15..15).
	var cam5 := Camera3D.new()
	cam5.position = Vector3(46.0, 30.0, 0.0)
	cam5.rotation = Vector3(-1.5707963, 0.0, 0.0)
	cam5.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam5.size = 32.0
	cam5.far = 120.0
	cam5.current = true
	inst.add_child(cam5)
	await _captura("setor-topo", 40)
	cam5.queue_free()

	quit()
