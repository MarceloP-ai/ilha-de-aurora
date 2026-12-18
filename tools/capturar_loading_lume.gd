extends SceneTree
## Captura sequencia do loading LUME de producao para
## GIF (Xvfb 1280x720): quadros reais do overlay com
## progresso real, silhueta 0,1,2,3 e dica embaixo.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/capturar_loading_lume.gd

const PASTA := "/home/hatch/workspace/godot/lume-producao-capturas/"

func _init() -> void:
	_correr()

func _correr() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var cena := load("res://scenes/loading.tscn") as PackedScene
	var loading = cena.instantiate()
	root.add_child(loading)
	var quadro := 0
	var limite := Time.get_ticks_msec() + 120000
	while not loading.is_terminado() \
			and Time.get_ticks_msec() < limite:
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(PASTA + "quadro-%02d.png" % quadro)
		print("QUADRO ", quadro, " progresso ",
			loading.get_progresso(), " mostrado ",
			loading.get_corredor_fracao())
		quadro += 1
		if quadro >= 60:
			break
	print("CAPTURAS LUME: ", quadro, " quadros")
	quit(0)
