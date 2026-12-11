extends SceneTree
## Capturas Fase 9 — varredura final, produção, 7 planos a 1280x720.
## 1. hud: câmara DO JOGO, dia, Nino acordado no spawn (HUD completa);
## 2. dia: iso size 20 sobre a praia (Nino no spawn);
## 3. noite: mesmo plano, 23:00;
## 4. praia: iso size 22 centrada na praia sul (0,1,14);
## 5. ruinas: iso size 16 sobre as ruínas do setor (49,1.5,0.75);
## 6. caverna: câmara DO JOGO, Nino real dentro da caverna
##    (49,1,-5.5), teto desvanecido (alfa 0,10);
## 7. vento: close-up iso size 6 na copa do Arbusto1, dois
##    instantes com 40 quadros de intervalo (mede o movimento).
## Verifica ainda os 22 transforms das instâncias MultiMesh dos
## adereços (só legíveis sob Xvfb/opengl3 — em --headless o
## RenderingServer fictício devolve identidade). Imprime os draw
## calls de cada plano (dia com a câmara do jogo e com a iso;
## noite sem fogueira colocada — numa cena fresca não há fogueira,
## a luz original é null desde a 6B, por isso não há plano
## "noite+fogueira": fica registado, não inventado).
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_fase9.gd
##     -- <dia.png> <noite.png> <praia.png> <ruinas.png> <caverna.png> <hud.png> <vento.png>

var _erros := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 7:
		push_error("uso: capturar_fase9.gd -- <dia> <noite> <praia> <ruinas> <caverna> <hud> <vento>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame
	_verificar_transforms(inst)
	var nino := inst.get_node("Nino") as CharacterBody3D
	var dia_noite := inst.get_node("CicloDiaNoite")
	var cam_jogo := inst.get_node("Camera3D") as Camera3D
	dia_noite.call("set_time_of_day", 10.0)
	for i in range(10):
		await process_frame

	# --- 1. HUD: câmara do jogo, dia, Nino acordado no spawn.
	await _acordar(nino)
	for i in range(30):
		await process_frame
	_imprimir_dc("hud (camara do jogo, dia)")
	_gravar(args[5])
	print("capturar_fase9: hud — Nino em ", nino.position)

	# --- 2. Dia: iso size 20 sobre a praia.
	var cam := _cam_iso(inst, Vector3(0.0, 1.0, 0.0), 20.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("dia (iso 20)")
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 3. Noite: mesmo plano, 23:00.
	dia_noite.call("set_time_of_day", 23.0)
	cam = _cam_iso(inst, Vector3(0.0, 1.0, 0.0), 20.0)
	for i in range(30):
		await process_frame
	_imprimir_dc("noite (iso 20, 23h, sem fogueira colocada)")
	_gravar(args[1])
	cam.queue_free()
	for i in range(5):
		await process_frame
	# Noite também com a câmara do jogo (mesma hora, Nino no spawn).
	cam_jogo.current = true
	for i in range(20):
		await process_frame
	_imprimir_dc("noite (camara do jogo, 23h, sem fogueira colocada)")

	# --- 4. Praia sul, dia.
	dia_noite.call("set_time_of_day", 10.0)
	cam = _cam_iso(inst, Vector3(0.0, 1.0, 14.0), 22.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("praia (iso 22)")
	_gravar(args[2])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 5. Ruínas do setor, dia.
	cam = _cam_iso(inst, Vector3(49.0, 1.5, 0.75), 16.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("ruinas (iso 16)")
	_gravar(args[3])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 6. Caverna: Nino real lá dentro, câmara do jogo, teto a desvanecer.
	nino.position = Vector3(49.0, 1.0, -5.5)
	nino.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame
	await _acordar(nino)
	for i in range(30):
		await process_frame
	cam_jogo.current = true
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	var alfa := -1.0
	if teto != null:
		alfa = (teto.material_override as StandardMaterial3D).albedo_color.a
	_imprimir_dc("caverna (camara do jogo, dia)")
	print("capturar_fase9: caverna — Nino em ", nino.position, " alfa teto=", snappedf(alfa, 0.01), " (esperado 0.10)")
	if not is_equal_approx(alfa, 0.10):
		_erros += 1
		print("FALHA: alfa do teto devia ser 0.10 com o Nino dentro da caverna")
	_gravar(args[4])
	# Repor o Nino no spawn (a cena é descartada, mas fica limpo).
	nino.position = Vector3(0, 1.0, 0)
	for i in range(5):
		await process_frame

	# --- 7. Vento: close-up da copa do Arbusto1, dois instantes.
	cam = _cam_iso(inst, Vector3(-5.0, 1.8, -7.5), 6.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("vento closeup (iso 6)")
	var img_a := root.get_texture().get_image()
	for i in range(40):
		await process_frame
	var img_b := root.get_texture().get_image()
	_gravar_img(img_b, args[6])
	_medir_movimento(img_a, img_b)
	print("capturar_fase9: transforms errados=", _erros)
	quit(0 if _erros == 0 else 1)


func _acordar(nino: CharacterBody3D) -> void:
	# A introdução só termina com input de movimento.
	if not bool(nino.get("_waking")) and not bool(nino.get("_intro_lying")):
		return
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while (bool(nino.get("_waking")) or bool(nino.get("_intro_lying"))) and espera < 300:
		await physics_frame
		espera += 1
	print("capturar_fase9: Nino acordado apos ", espera, " quadros de espera")


func _verificar_transforms(pai: Node3D) -> void:
	var esperado: Array = [
		["Pedra_MM_0", Vector3(-7.5, 1.35, 5), 0.4, Vector3(1.0, 0.7, 0.9)],
		["Pedra_MM_0", Vector3(5, 1.25, 10), 0.9, Vector3(1.1, 0.5, 0.7)],
		["Pedra_MM_0", Vector3(-20, 1.35, -12.5), -0.5, Vector3(0.9, 0.7, 0.8)],
		["Pedra_MM_0", Vector3(-2.5, 1.3, 22.5), 0.1, Vector3(0.8, 0.6, 0.8)],
		["Pedra_MM_1", Vector3(16.25, 1.45, -11.25), -0.3, Vector3(0.8, 0.9, 0.8)],
		["Pedra_MM_1", Vector3(-12.5, 1.3, -2.5), 0.2, Vector3(0.7, 0.6, 0.8)],
		["Pedra_MM_1", Vector3(22.5, 1.3, 15), 0.7, Vector3(1.0, 0.6, 0.9)],
		["Tronco_MM", Vector3(-5, 1.25, -7.5), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Tronco_MM", Vector3(10, 1.25, 2.5), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Tronco_MM", Vector3(2.5, 1.25, -10), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Tronco_MM", Vector3(-15, 1.25, -20), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Tronco_MM", Vector3(5, 1.25, -22.5), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Tronco_MM", Vector3(-22.5, 1.25, -7.5), 0.0, Vector3(0.25, 0.5, 0.25)],
		["Copa_MM_0", Vector3(-5, 1.8, -7.5), 0.0, Vector3.ONE],
		["Copa_MM_0", Vector3(2.5, 1.8, -10), 0.0, Vector3.ONE],
		["Copa_MM_0", Vector3(-15, 1.8, -20), 0.0, Vector3.ONE],
		["Copa_MM_0", Vector3(5, 1.8, -22.5), 0.0, Vector3.ONE],
		["Copa_MM_0", Vector3(-22.5, 1.8, -7.5), 0.0, Vector3.ONE],
		["Copa_MM_1", Vector3(10, 1.8, 2.5), 0.0, Vector3.ONE],
		["Madeira_MM", Vector3(-10, 1.09, 7.5), 0.5, Vector3(1.8, 0.18, 0.45)],
		["Madeira_MM", Vector3(-16.25, 1.09, 11.25), -0.4, Vector3(1.5, 0.18, 0.4)],
		["Madeira_MM", Vector3(-20, 1.09, -5), 0.9, Vector3(1.6, 0.18, 0.45)],
	]
	var vistos := 0
	var cores_ok := 0
	for e in esperado:
		var inst := pai.get_node_or_null(e[0]) as MultiMeshInstance3D
		if inst == null or inst.multimesh == null:
			_erros += 1
			print("FALHA: ", e[0], " em falta")
			continue
		var multi := inst.multimesh
		var achou := false
		for i in range(multi.instance_count):
			var t := multi.get_instance_transform(i)
			var ang := atan2(t.basis.z.x, t.basis.z.z)
			var esc := Vector3(t.basis.x.length(), t.basis.y.length(), t.basis.z.length())
			if t.origin.is_equal_approx(e[1] as Vector3) \
					and is_equal_approx(ang, float(e[2])) \
					and esc.is_equal_approx(e[3] as Vector3):
				achou = true
				vistos += 1
				var cor := multi.get_instance_color(i)
				if cor.r > 0.5 and cor.r < 1.1 and cor.g > 0.5 and cor.g < 1.1:
					cores_ok += 1
				else:
					_erros += 1
					print("FALHA: ", e[0], " cor de instancia fora do esperado: ", cor)
				break
		if not achou:
			_erros += 1
			print("FALHA: ", e[0], " instancia em falta em ", e[1], " rot=", e[2], " esc=", e[3])
	print("capturar_fase9: transforms verificados=", vistos, " / ", esperado.size(),
		" cores por instancia ok=", cores_ok, " / ", esperado.size())
	if vistos != esperado.size():
		_erros += 1


func _cam_iso(pai: Node, alvo: Vector3, tamanho: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.position = alvo + Vector3(10.0, 14.14, 10.0)
	cam.rotation = Vector3(-0.7853982, 0.7853982, 0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tamanho
	cam.far = 100.0
	cam.current = true
	pai.add_child(cam)
	return cam


func _imprimir_dc(plano: String) -> void:
	var rs := RenderingServer
	print("capturar_fase9: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	_gravar_img(root.get_texture().get_image(), saida)


func _gravar_img(img: Image, saida: String) -> void:
	var err := img.save_png(saida)
	print("capturar_fase9: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())


func _medir_movimento(a: Image, b: Image) -> void:
	var w := a.get_width()
	var h := a.get_height()
	var x0 := w / 4
	var y0 := h / 4
	var x1 := w * 3 / 4
	var y1 := h * 3 / 4
	var soma := 0.0
	var n := 0
	var maximo := 0.0
	for y in range(y0, y1, 2):
		for x in range(x0, x1, 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			soma += d
			n += 1
			if d > maximo:
				maximo = d
	var media := soma / float(n) if n > 0 else 0.0
	print("capturar_fase9: movimento closeup (40 quadros): media_abs=",
		snappedf(media * 255.0, 0.01), " /255  max=",
		snappedf(maximo * 255.0, 0.01), " /255  px_amostrados=", n)
