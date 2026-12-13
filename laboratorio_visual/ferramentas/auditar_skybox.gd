extends SceneTree
## Auditoria/prévia SkyBox (laboratório, 2026-12-13).
##
## Instancia SkyBoxLab.tscn (cena de produção real + controlador),
## aplica as 3 opções de céu (procedural refinado / físico /
## shader diorama) às 06:30, 12:00, 18:00 e 00:00, captura cada
## uma em vista diorama afastada (ortho 58 — é onde o céu se vê;
## no enquadramento de jogo, ortho 12,5, o céu ocupa só os
## cantos) e mede draw calls + tempo médio de quadro na VM
## (llvmpipe — NÃO é FPS do S24, serve só para comparar opções).
## No fim repõe o material original e confirma que o céu da
## produção ficou intacto.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_skybox.gd
##     -- <prefixo_capturas>

var _erros := 0
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: auditar_skybox.gd -- <prefixo_capturas>")
		quit(1)
		return
	_prefixo = args[0]
	_run()


func _capturar(nome: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(_prefixo + nome + ".png")
	print("captura ", nome)


func _medir_quadro() -> Dictionary:
	# Tempo médio de 30 quadros + draw calls do último quadro.
	var inicio := Time.get_ticks_msec()
	for i in 10:
		await process_frame
	var ms := float(Time.get_ticks_msec() - inicio) / 10.0
	var draws := RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	return {"ms": ms, "draws": draws}


func _run() -> void:
	var cena: PackedScene = load(
			"res://laboratorio_visual/ilha/SkyBoxLab.tscn")
	var lab: Node = cena.instantiate()
	root.add_child(lab)
	await process_frame
	await process_frame
	var ilha: Node = lab.get_node("Ilha")
	# Sem HUD nas capturas e câmara diorama afastada a olhar
	# para o centro da ilha (a câmara de jogo segue o Nino com
	# ortho 12,5; aqui interessa ver o céu em volta da maquete).
	(ilha.get_node("CanvasLayer") as CanvasLayer).visible = false
	var camera := ilha.get_node("Camera3D") as Camera3D
	camera.size = 58.0
	camera.position = Vector3(48.0, 52.0, 48.0)
	camera.look_at(Vector3(6.0, 0.0, 0.0), Vector3.UP)
	# O _process da produção recentra a câmara no Nino: desligar
	# só esse nó durante a prévia (não altera ficheiros).
	ilha.set_process(false)
	ilha.set_physics_process(false)
	var dn: Node = ilha.get_node("CicloDiaNoite")
	dn.set_process(false)

	var opcoes := ["procedural", "fisico", "diorama"]
	var horas := [[6.5, "amanhecer"], [12.0, "meiodia"],
			[18.0, "entardecer"], [0.0, "noite"]]
	for opcao in opcoes:
		for par in horas:
			lab.aplicar(opcao, par[0])
			await _capturar("%s-%s" % [opcao, par[1]])
		lab.aplicar(opcao, 12.0)
		var medida := await _medir_quadro()
		print("MEDIDA %s meio-dia: %.2f ms/quadro (VM llvmpipe), %d draw calls"
				% [opcao, medida["ms"], medida["draws"]])
		lab.aplicar(opcao, 0.0)
		medida = await _medir_quadro()
		print("MEDIDA %s noite: %.2f ms/quadro (VM llvmpipe), %d draw calls"
				% [opcao, medida["ms"], medida["draws"]])

	# Repor e confirmar: material original de volta, ciclo a
	# escrever as cores de produção.
	lab.repor_original()
	dn.set_time_of_day(12.0)
	var env: Environment = (ilha.get_node("WorldEnvironment")
			as WorldEnvironment).environment
	_ok(env.sky.sky_material is ProceduralSkyMaterial,
			"material original reposto (ProceduralSkyMaterial)")
	var mat := env.sky.sky_material as ProceduralSkyMaterial
	_ok(mat.sky_top_color.is_equal_approx(Color(0.25, 0.55, 0.90)),
			"cores de producao intactas ao meio-dia")
	_ok(absf(dn.get_night_factor()) < 0.01,
			"ciclo dia/noite intacto (night_factor 0 ao meio-dia)")

	print("RESULTADO: ", "0 erros" if _erros == 0
			else "%d falhas" % _erros)
	quit(1 if _erros > 0 else 0)
