extends SceneTree
## Auditoria do TESTE monolito (laboratorio): texturas
## extraidas da folha, monolito integro + quebrado, Nino
## ao lado para escala, capturas nos angulos da folha.
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_monolito.gd
##     -- <prefixo_capturas>

var _erros := 0
var _prefixo := ""
var _lab: Node3D
var _cam: Camera3D


func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)


func _capturar(sufixo: String) -> void:
	for i in range(4):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	_ok(root.get_texture().get_image().save_png(caminho) == OK,
		"captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)


func _vista(pos: Vector3, alvo: Vector3, tamanho: float) -> void:
	_cam.position = pos
	_cam.size = tamanho
	_cam.look_at(alvo, Vector3.UP)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_prefixo = args[0] if args.size() > 0 else "/tmp/monolito-"
	_lab = load("res://laboratorio_visual/ilha/Monolito2.tscn").instantiate()
	root.add_child(_lab)
	for i in range(10):
		await process_frame
	# Nino de pe para escala (sem intro deitado)
	var nino: Node3D = _lab.get_node("Nino")
	nino.set("_intro_lying", false)
	nino.set_physics_process(false)
	var poses := {"CorpoGrupo": Vector3(0, 0.52, 0), "CabecaGrupo": Vector3(0, 1.16, 0),
		"BracoEsquerdo": Vector3(-0.43, 1.10, 0), "BracoDireito": Vector3(0.43, 1.10, 0),
		"PernaEsquerda": Vector3(-0.17, 0.52, 0), "PernaDireita": Vector3(0.17, 0.52, 0)}
	for nome in poses:
		var parte: Node3D = nino.get_node_or_null(nome)
		if parte:
			parte.rotation = Vector3.ZERO
			parte.position = poses[nome]
	_cam = _lab.get_node("CameraLab")
	var estado: Dictionary = _lab.call("estado")
	_ok(int(estado.solidos) > 20, "colisores registados: %d" % estado.solidos)
	var malhas := 0
	var pilha: Array = [_lab]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is MeshInstance3D:
			malhas += 1
		pilha.append_array(n.get_children())
	_ok(malhas > 60, "malhas construidas: %d" % malhas)
	print("DRAW_CALLS ", Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	# angulos da folha
	_vista(Vector3(13, 12, 13), Vector3(0, 2.4, 0), 10.5)
	await _capturar("iso")
	_vista(Vector3(0, 3.2, 18), Vector3(0, 2.8, 0), 9.5)
	await _capturar("frente")
	_vista(Vector3(18, 3.2, 0), Vector3(0, 2.8, 0), 9.5)
	await _capturar("lado")
	_vista(Vector3(0.01, 22, 0.01), Vector3(0, 0, 0), 13.0)
	await _capturar("topo")
	_vista(Vector3(11 + 10, 9, 10), Vector3(11, 1.8, 0), 9.5)
	await _capturar("quebrado")
	_vista(Vector3(9, 7, 9), Vector3(2.2, 2.2, 1.2), 9.0)
	await _capturar("nino-escala")
	_vista(Vector3(3.2, 4.6, 5.2), Vector3(0, 3.6, 0), 4.2)
	await _capturar("textura-perto")
	print("ERROS ", _erros)
	quit(1 if _erros > 0 else 0)
