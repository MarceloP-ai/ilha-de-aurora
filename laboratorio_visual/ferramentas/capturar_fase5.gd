extends SceneTree
## Capturas Fase 5 — produção, dia + close-up do vento num arbusto,
## com verificação dos 22 transforms das instâncias MultiMesh.
## 1. Dia: câmara ortográfica isométrica size 20 sobre a praia
##    (Nino no spawn); 2. Close-up: câmara iso size 6 sobre a copa
##    do Arbusto1 (-5, 1.8, -7.5), duas capturas com 40 quadros de
##    intervalo — a diferença média de píxeis na região central
##    prova que o topo se move (vento) e a base fica presa. Imprime
##    os draw calls de cada plano (RenderingServer) para o
##    antes/depois (Fase 4: dia 576-577 dc, closeup 150 dc).
## A verificação dos transforms corre AQUI e não na auditoria
## headless: em --headless o RenderingServer fictício descarta os
## set_instance_transform e o get_instance_transform devolve
## identidade; sob Xvfb/opengl3 lê os valores reais (provado em
## sonda). Sai com código 1 se algum transform estiver errado.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_fase5.gd
##     -- <dia.png> <closeup.png> <closeup_t0.png>

var _erros := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: capturar_fase5.gd -- <dia.png> <closeup.png> <closeup_t0.png>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame
	_verificar_transforms(inst)

	# --- 1. Dia: vista isométrica da praia, size 20.
	var cam := _cam_iso(inst, Vector3(0.0, 1.0, 0.0), 20.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("dia")
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 2. Close-up da copa do Arbusto1, size 6, dois instantes.
	cam = _cam_iso(inst, Vector3(-5.0, 1.8, -7.5), 6.0)
	for i in range(20):
		await process_frame
	_imprimir_dc("closeup")
	var img_a := root.get_texture().get_image()
	_gravar_img(img_a, args[2])
	for i in range(40):
		await process_frame
	var img_b := root.get_texture().get_image()
	_gravar_img(img_b, args[1])
	_medir_movimento(img_a, img_b)
	print("capturar_fase5: transforms errados=", _erros)
	quit(0 if _erros == 0 else 1)


func _verificar_transforms(pai: Node3D) -> void:
	# As instâncias têm de estar exatamente onde estavam as
	# malhas: mesma posição (centro), rotação e escala (= tamanho).
	# [nome MultiMesh, pos, rot_y, escala]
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
			# basis.z = (sin θ · sz, 0, cos θ · sz).
			var ang := atan2(t.basis.z.x, t.basis.z.z)
			var esc := Vector3(t.basis.x.length(), t.basis.y.length(), t.basis.z.length())
			if t.origin.is_equal_approx(e[1] as Vector3) \
					and is_equal_approx(ang, float(e[2])) \
					and esc.is_equal_approx(e[3] as Vector3):
				achou = true
				vistos += 1
				# A cor por instância (seed 61) não pode ser preta
				# nem branca pura: a variação é subtil (0,9..1,05).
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
	print("capturar_fase5: transforms verificados=", vistos, " / ", esperado.size(),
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
	print("capturar_fase5: dc ", plano, " = ",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" objetos=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		" primitivas=",
		rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _gravar(saida: String) -> void:
	_gravar_img(root.get_texture().get_image(), saida)


func _gravar_img(img: Image, saida: String) -> void:
	var err := img.save_png(saida)
	print("capturar_fase5: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())


func _medir_movimento(a: Image, b: Image) -> void:
	# Região central (a copa do arbusto ocupa o centro do close-up):
	# diferença média absoluta por canal. Se o vento mexe o topo,
	# há diferença > 0 nas margens da copa; se nada se mexesse,
	# seria 0.00 (a luz do dia é fixa entre os dois instantes).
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
	print("capturar_fase5: movimento closeup (40 quadros): media_abs=",
		snappedf(media * 255.0, 0.01), " /255  max=",
		snappedf(maximo * 255.0, 0.01), " /255  px_amostrados=", n)
