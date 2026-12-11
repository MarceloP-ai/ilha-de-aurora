extends SceneTree
## Auditoria da prévia de texturas novas (lab only).
## Uso headless: godot --path . --headless -s res://laboratorio_visual/ferramentas/auditoria_texturas_novas.gd
## Verifica: cena carrega sem erros, geração das 15 texturas, contagem
## de nós/materiais, draw calls (headless devolve 0 — medir sob Xvfb).

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var packed := load("res://laboratorio_visual/terreno/TexturasNovas.tscn") as PackedScene
	if packed == null:
		push_error("auditoria_texturas_novas: não foi possível carregar TexturasNovas.tscn")
		quit(1)
		return
	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	var t1 := Time.get_ticks_msec()
	var nos := 0
	var meshes := 0
	var labels := 0
	var stack: Array = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nos += 1
		if n is MeshInstance3D:
			meshes += 1
		if n is Label3D:
			labels += 1
		for c in n.get_children():
			stack.push_back(c)
	print("auditoria_texturas_novas: geração+carga em ", t1 - t0, " ms")
	print("auditoria_texturas_novas: nós=", nos, " meshes=", meshes, " labels=", labels)
	var rs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("auditoria_texturas_novas: draw calls (headless)=", rs)
	for i in range(120):
		await process_frame
	print("auditoria_texturas_novas: 120 frames sem crash — ver erros no log")
	quit()
