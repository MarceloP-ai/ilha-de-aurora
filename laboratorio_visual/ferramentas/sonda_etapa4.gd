extends SceneTree
## Sonda de desempenho — Etapa 4 (caverna), laboratório.
## Mede draw calls / objetos / primitivas (RenderingServer) de uma cena,
## sempre na MESMA cena e MESMA câmara, para comparações honestas.
## Uso (com Xvfb, --rendering-driver opengl3):
##   godot --path . --rendering-driver opengl3 \
##     -s res://laboratorio_visual/ferramentas/sonda_etapa4.gd \
##     -- <cena.tscn> [estab] [amostras] [sombra|-1] [oclusao|-1] [cam_x,cam_y,cam_z] [cam_size]
##   sombra: 0=ortogonal, 1=PSSM 2 splits, 2=PSSM 4 splits, -1=não mexer.
##   oclusao: 0=off, 1=on, -1=não mexer (define o ProjectSetting ANTES
##     de carregar a cena; se o motor só o lê no arranque, os números
##     com/sem serão iguais — nesse caso o resultado é inconclusivo e
##     deve ser registado como tal, não inventado).
## Sem câmara extra usa a câmara da cena. Imprime min/máx/último.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("uso: sonda_etapa4.gd -- <cena.tscn> [estab] [amostras] [sombra] [oclusao] [cam] [size]")
		quit(1)
		return
	var cena_path: String = args[0]
	var estab := 60
	var amostras := 30
	var sombra := -1
	var oclusao := -1
	if args.size() > 1:
		estab = int(args[1])
	if args.size() > 2:
		amostras = int(args[2])
	if args.size() > 3:
		sombra = int(args[3])
	if args.size() > 4:
		oclusao = int(args[4])

	# Oclusão: tentar ativar ANTES de carregar a cena. A definição do
	# projeto pode já ter sido lida pelo motor no arranque — por isso
	# define-se também a propriedade do viewport raiz, que é o
	# interruptor que vale em runtime (get_tree().root).
	if oclusao >= 0:
		ProjectSettings.set_setting("rendering/occlusion_culling/use_occlusion_culling", oclusao == 1)
		root.use_occlusion_culling = oclusao == 1
		print("sonda: occlusion_culling pedido=", oclusao, " projeto=", ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling"), " viewport_raiz=", root.use_occlusion_culling)

	var packed := load(cena_path) as PackedScene
	if packed == null:
		push_error("não foi possível carregar " + cena_path)
		quit(1)
		return
	var inst := packed.instantiate()
	root.add_child(inst)

	# Modo de sombra do Sol (lab): só mede, nunca toca em produção.
	if sombra >= 0:
		var sol := _procurar_sol(inst)
		if sol != null:
			sol.directional_shadow_mode = sombra
			print("sonda: shadow_mode definido=", sombra, " (", sol.directional_shadow_mode, ")")
		else:
			push_error("sonda: Sol (DirectionalLight3D) não encontrado")

	if args.size() > 6:
		var partes := (args[5] as String).split(",")
		var cam := Camera3D.new()
		cam.position = Vector3(float(partes[0]), float(partes[1]), float(partes[2]))
		cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = float(args[6])
		cam.current = true
		cam.far = 100.0
		inst.add_child(cam)

	for i in range(estab):
		await process_frame
	var min_dc := 1000000
	var max_dc := 0
	var min_obj := 1000000
	var max_obj := 0
	var min_prim := 100000000
	var max_prim := 0
	var last_dc := 0
	var last_obj := 0
	var last_prim := 0
	for i in range(amostras):
		await process_frame
		last_dc = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		last_obj = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		last_prim = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		min_dc = mini(min_dc, last_dc)
		max_dc = maxi(max_dc, last_dc)
		min_obj = mini(min_obj, last_obj)
		max_obj = maxi(max_obj, last_obj)
		min_prim = mini(min_prim, last_prim)
		max_prim = maxi(max_prim, last_prim)
	print("sonda: cena=", cena_path, " sombra=", sombra, " oclusao=", oclusao)
	print("sonda: draw_calls min=", min_dc, " max=", max_dc, " ultimo=", last_dc)
	print("sonda: objetos min=", min_obj, " max=", max_obj, " ultimo=", last_obj)
	print("sonda: primitivas min=", min_prim, " max=", max_prim, " ultimo=", last_prim)
	quit()


func _procurar_sol(no: Node) -> DirectionalLight3D:
	if no is DirectionalLight3D and no.name == "Sol":
		return no
	for filho in no.get_children():
		var achado := _procurar_sol(filho)
		if achado != null:
			return achado
	return null
