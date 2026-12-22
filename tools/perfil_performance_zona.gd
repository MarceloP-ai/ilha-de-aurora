extends SceneTree
## Perfil de performance da zona inicial (VM/Xvfb, nao e S24).
## Instancia o vilarejo em modo jogo, teleporta o Nino por
## pontos representativos dia/noite e mede frame time real,
## draw calls, primitivas, objetos e nos via Performance.
## Uso: godot --path . -s res://tools/perfil_performance_zona.gd

var vila: Node


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _medir(rotulo: String, n := 45) -> Dictionary:
	await _frames(15)
	var tempos: Array[float] = []
	var dc := 0.0
	var prim := 0.0
	var dc_max := 0
	var t_ant := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var t := Time.get_ticks_usec()
		tempos.append(float(t - t_ant) / 1000.0)
		t_ant = t
		var d := int(Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		dc += d
		dc_max = maxi(dc_max, d)
		prim += Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	tempos.sort()
	var soma := 0.0
	for x in tempos:
		soma += x
	var media := soma / tempos.size()
	var p95: float = tempos[int(tempos.size() * 0.95)]
	var p99: float = tempos[int(tempos.size() * 0.99)]
	var r := {
		"rotulo": rotulo,
		"ms_medio": snappedf(media, 0.01),
		"fps_medio": snappedf(1000.0 / media, 0.1),
		"p95_ms": snappedf(p95, 0.01),
		"p99_ms": snappedf(p99, 0.01),
		"draw_calls_medio": int(round(dc / n)),
		"draw_calls_max": dc_max,
		"primitivas_medio": int(round(prim / n)),
		"objetos": int(Performance.get_monitor(
			Performance.OBJECT_COUNT)),
		"nos": int(Performance.get_monitor(
			Performance.OBJECT_NODE_COUNT)),
		"memoria_mb": snappedf(Performance.get_monitor(
			Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"vram_mb": snappedf(Performance.get_monitor(
			Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"process_ms": snappedf(Performance.get_monitor(
			Performance.TIME_PROCESS) * 1000.0, 0.01),
		"physics_ms": snappedf(Performance.get_monitor(
			Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
	}
	print("PERFIL ", JSON.stringify(r))
	return r


func _init() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	var cena: PackedScene = load(
		"res://scenes/vilarejo_medieval.tscn")
	vila = cena.instantiate()
	root.add_child(vila)
	# Espera o _ready assincrono terminar (HUD visivel/modo jogo).
	for i in 600:
		await process_frame
		if bool(vila.get("modo_jogo")) \
				and vila.get("zona_hud") != null \
				and (vila.get("zona_hud") as CanvasLayer).visible:
			break
	await _frames(60)
	print("PERFIL_CARGA_MS ", Time.get_ticks_msec() - t0)
	# Inventario estatico.
	var cont := {}
	var mats := {}
	var shaders := {}
	var transparentes := 0
	var sombras := 0
	var malhas := 0
	for no in vila.find_children("*", "", true, false):
		var tipo := no.get_class()
		cont[tipo] = int(cont.get(tipo, 0)) + 1
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			malhas += 1
			if mi.cast_shadow != GeometryInstance3D \
					.SHADOW_CASTING_SETTING_OFF:
				sombras += 1
			var m := mi.material_override
			if m == null and mi.mesh != null \
					and mi.mesh.get_surface_count() > 0:
				m = mi.mesh.surface_get_material(0)
			if m != null:
				mats[m.get_instance_id()] = true
				if m is ShaderMaterial:
					var sh := (m as ShaderMaterial).shader
					if sh != null:
						shaders[sh.get_instance_id()] = true
				elif m is StandardMaterial3D:
					var sm := m as StandardMaterial3D
					if sm.transparency != BaseMaterial3D \
							.TRANSPARENCY_DISABLED \
							or sm.albedo_color.a < 0.999:
						transparentes += 1
	print("PERFIL_INVENTARIO ", JSON.stringify({
		"tipos": cont, "malhas": malhas,
		"materiais_unicos": mats.size(),
		"shaders_unicos": shaders.size(),
		"transparentes": transparentes,
		"cast_shadow": sombras}))
	var pontos := [
		["portao_sul_dia", Vector2(0, 27.5), 9.0],
		["praca_mercado_dia", Vector2(0, 5.6), 9.0],
		["lago_pier_dia", Vector2(15, 15), 9.0],
		["praca_noite", Vector2(0, 5.6), 22.0],
	]
	for p in pontos:
		vila.set("ciclo_hora", float(p[2]))
		vila.call("_ciclo_aplicar_visual")
		vila.call("_zona_teleportar", p[1], Vector2(0, -1))
		await _medir(String(p[0]))
	# Capturas de referencia visual (dia praca / noite praca).
	vila.set("ciclo_hora", 9.0)
	vila.call("_ciclo_aplicar_visual")
	vila.call("_zona_teleportar", Vector2(0, 5.6), Vector2(0, -1))
	await _frames(10)
	await RenderingServer.frame_post_draw
	print("CAPTURA_DIA ", root.get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://capturas/perf-praca-dia.png")))
	vila.set("ciclo_hora", 22.0)
	vila.call("_ciclo_aplicar_visual")
	await _frames(10)
	await RenderingServer.frame_post_draw
	print("CAPTURA_NOITE ", root.get_texture().get_image().save_png(
		ProjectSettings.globalize_path("res://capturas/perf-praca-noite.png")))
	print("PERFIL_FIM")
	quit(0)
