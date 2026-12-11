extends SceneTree
## Capturas Fase 2 — produção com o setor integrado.
## 1. Ponte (câmara ortográfica isométrica sobre o tabuleiro, Nino
##    em cima da ponte); 2. Ruínas (idem, sobre o centro das
##    ruínas); 3. Caverna (câmara DO JOGO, Nino dentro da caverna
##    com o teto desvanecido — prova o fade 5E em produção).
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/capturar_fase2.gd
##     -- <ponte.png> <ruinas.png> <caverna.png>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: capturar_fase2.gd -- <ponte.png> <ruinas.png> <caverna.png>")
		quit(1)
		return
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	for i in range(30):
		await process_frame
	var nino := inst.get_node_or_null("Nino") as CharacterBody3D
	if nino == null:
		push_error("capturar_fase2: Nino não encontrado")
		quit(1)
		return

	# --- 1. Ponte: Nino no meio do tabuleiro, câmara iso a size 14.
	await _colocar_nino(nino, Vector3(34.5, 2.7, 0.0))
	var cam := _cam_iso(inst, Vector3(34.5, 2.0, 0.0), 14.0)
	for i in range(20):
		await process_frame
	_gravar(args[0])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 2. Ruínas: Nino no centro das ruínas, câmara iso a size 12.
	await _colocar_nino(nino, Vector3(49.0, 1.0, 1.5))
	cam = _cam_iso(inst, Vector3(49.0, 1.5, 1.5), 12.0)
	for i in range(20):
		await process_frame
	_gravar(args[1])
	cam.queue_free()
	for i in range(5):
		await process_frame

	# --- 3. Caverna: Nino dentro da caverna, CÂMARA DO JOGO
	# (segue o Nino; o teto desvanece pelo fade da Fase 2).
	await _colocar_nino(nino, Vector3(49.0, 1.0, -5.5))
	for i in range(30):
		await process_frame
	var teto := inst.get_node_or_null("Setor/CavernaConteudo/CavernaTeto") as MeshInstance3D
	var alfa := -1.0
	if teto != null:
		alfa = (teto.material_override as StandardMaterial3D).albedo_color.a
	print("capturar_fase2: caverna — Nino em ", nino.position, " alfa teto=", alfa)
	_gravar(args[2])
	quit(0)


func _colocar_nino(nino: CharacterBody3D, pos: Vector3) -> void:
	# Teleporta o Nino e acorda-o (a introdução só termina com
	# input de movimento); espera o acordar em physics frames.
	nino.position = pos
	nino.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	var espera := 0
	while bool(nino.get("_waking")) and espera < 300:
		await physics_frame
		espera += 1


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


func _gravar(saida: String) -> void:
	var img := root.get_texture().get_image()
	var err := img.save_png(saida)
	print("capturar_fase2: -> ", saida, " err=", err, " ", img.get_width(), "x", img.get_height())
