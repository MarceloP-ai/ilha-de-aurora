extends SceneTree
## Auditoria da prévia do novo visual do Nino (laboratório):
## pivôs intactos, altura, malhas visíveis, poses (andar, pular,
## agachar, tocha/ferramenta via move() real), capturas
## comparativas atual vs novo.
##
## Uso (Xvfb, opengl3, 1280x720):
##   godot --path . --resolution 1280x720 --rendering-driver opengl3
##     -s res://laboratorio_visual/ferramentas/auditar_nino_novo_visual.gd
##     -- <prefixo_capturas>

var _erros := 0
var _prefixo := ""
var _lab: Node3D
var _atual: CharacterBody3D
var _novo: CharacterBody3D
var _cam: Camera3D

func _ok(cond: bool, nome: String) -> void:
	if cond:
		print("OK   ", nome)
	else:
		_erros += 1
		printerr("FALHA ", nome)

func _capturar(sufixo: String) -> void:
	for i in range(3):
		await process_frame
	var caminho := _prefixo + sufixo + ".png"
	var img := root.get_texture().get_image()
	_ok(img.save_png(caminho) == OK, "captura " + sufixo)
	print("CAPTURA ", sufixo, " -> ", caminho)

func _camera(pos: Vector3, alvo: Vector3, tamanho: float) -> void:
	_cam.position = pos
	_cam.size = tamanho
	_cam.look_at(alvo, Vector3.UP)

func _visiveis(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and (n as MeshInstance3D).visible:
		total += 1
	for f in n.get_children():
		total += _visiveis(f)
	return total

func _aabb(n: Node) -> AABB:
	var caixa := AABB()
	var primeiro := true
	if n is MeshInstance3D and (n as MeshInstance3D).visible:
		caixa = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		primeiro = false
	for f in n.get_children():
		var sub := _aabb(f)
		if sub.size != Vector3.ZERO:
			caixa = sub if primeiro else caixa.merge(sub)
			primeiro = false
	return caixa

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	_prefixo = args[0] if args.size() > 0 else "/tmp/nino-novo-"
	_lab = load("res://laboratorio_visual/personagem/NinoNovoVisual.tscn").instantiate()
	root.add_child(_lab)
	await process_frame
	await process_frame
	_atual = _lab.get_node("NinoAtual")
	_novo = _lab.get_node("NinoNovo")
	_cam = _lab.get_node("Camera3D")

	# Pivôs idênticos aos de produção.
	for caminho in ["CorpoGrupo", "CabecaGrupo", "PernaEsquerda", "PernaDireita",
			"BracoEsquerdo", "BracoDireito"]:
		var a: Node3D = _atual.get_node(caminho)
		var b: Node3D = _novo.get_node(caminho)
		_ok(a.position.is_equal_approx(b.position), "pivo intacto " + caminho)
	_ok(int(_lab.get("caixas_novas")) > 40, "caixas novas > 40")
	var vis_atual := _visiveis(_atual)
	var vis_novo := _visiveis(_novo)
	print("MALHAS visiveis atual=", vis_atual, " novo=", vis_novo)
	var alt_atual := _aabb(_atual).size.y
	var alt_novo := _aabb(_novo).size.y
	print("ALTURA mundo atual=", alt_atual, " novo=", alt_novo)
	_ok(absf(alt_novo - alt_atual) < 0.25, "altura semelhante (escala Mochila)")
	_ok(_aabb(_novo).position.y > -0.05, "pes no chao")

	# Comparativas: frente, 3/4, lado, costas.
	_camera(Vector3(0, 1.5, 9), Vector3(0, 1.25, 0), 3.6)
	await _capturar("comparativo-frente")
	_camera(Vector3(5.5, 4.5, 7), Vector3(0, 1.1, 0), 3.8)
	await _capturar("comparativo-tres-quartos")
	_camera(Vector3(9, 1.5, 0), Vector3(0, 1.25, 0), 3.6)
	await _capturar("comparativo-lado")
	_camera(Vector3(0, 1.5, -9), Vector3(0, 1.25, 0), 3.6)
	await _capturar("comparativo-costas")

	# Só o novo, perto: rosto/lenco/mochila.
	_atual.visible = false
	_lab.get_node("RotuloAtual").visible = false
	_lab.get_node("RotuloNovo").visible = false
	_novo.position = Vector3(0, 0, 0)
	_camera(Vector3(2.6, 2.6, 4.2), Vector3(0, 1.35, 0), 2.9)
	await _capturar("novo-perto")
	_camera(Vector3(-2.8, 2.8, -4.2), Vector3(0, 1.3, 0), 2.9)
	await _capturar("novo-mochila")

	# Poses reais via move(): andar (no sitio), agachar, tocha.
	_camera(Vector3(3.4, 3.0, 5.2), Vector3(0, 1.15, 0), 3.2)
	for i in range(45):
		_novo.call("move", Vector2(0, -1), 1.0 / 60.0)
		_novo.position = Vector3(0, 0, 0)
		_novo.velocity = Vector3.ZERO
		await process_frame
	_ok(absf(float(_novo.call("get_rotacao_perna_esquerda"))) > 0.05, "andar anima pernas")
	_novo.rotation.y = 0.6
	await _capturar("novo-andar")
	_novo.call("set_crouch", true)
	for i in range(40):
		_novo.call("move", Vector2.ZERO, 1.0 / 60.0)
		await process_frame
	_novo.rotation.y = 0.6
	await _capturar("novo-agachar")
	_novo.call("set_crouch", false)
	_novo.call("set_torch_equipped", true)
	for i in range(40):
		_novo.call("move", Vector2.ZERO, 1.0 / 60.0)
		await process_frame
	_ok(absf(float(_novo.call("get_rotacao_braco_direito")) + 1.0) < 0.25,
		"braco da tocha a -1.0 rad")
	_novo.rotation.y = 0.6
	await _capturar("novo-tocha")
	_novo.call("set_torch_equipped", false)
	# Pular: pose no ar via move com salto pedido.
	_novo.call("try_jump")
	var subiu := false
	for i in range(50):
		_novo.call("move", Vector2.ZERO, 1.0 / 60.0)
		if _novo.position.y > 0.25:
			subiu = true
			break
		await physics_frame
	_ok(subiu, "salto sobe")
	_novo.rotation.y = 0.6
	_camera(Vector3(3.6, 3.4, 5.6), Vector3(0, 1.45, 0), 3.9)
	await _capturar("novo-pular")
	for i in range(90):
		_novo.call("move", Vector2.ZERO, 1.0 / 60.0)
		await physics_frame
	_novo.position = Vector3(0, 0, 0)

	# Pedestal (escala da Mochila): lajes de pedra sob o novo.
	for i in range(2):
		var laje := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.5 - 0.25 * i, 0.16, 1.5 - 0.25 * i)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.57, 0.60)
		mesh.material = mat
		laje.mesh = mesh
		laje.position = Vector3(0, 0.08 + 0.16 * i, 0)
		_lab.add_child(laje)
	_novo.position = Vector3(0, 0.32, 0)
	_novo.rotation.y = 0.5
	for i in range(30):
		_novo.call("move", Vector2.ZERO, 1.0 / 60.0)
		_novo.position = Vector3(0, 0.32, 0)
		_novo.rotation.y = 0.5
		await process_frame
	_camera(Vector3(2.8, 2.9, 4.4), Vector3(0, 1.5, 0), 3.3)
	await _capturar("novo-pedestal")

	await process_frame
	var dc := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("DRAW_CALLS cena_lab=", dc, " malhas_novo=", vis_novo, " malhas_atual=", vis_atual)
	print("auditar_nino_novo_visual: erros=", _erros)
	quit(1 if _erros > 0 else 0)
