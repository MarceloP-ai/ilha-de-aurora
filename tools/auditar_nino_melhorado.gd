extends SceneTree
## Auditoria das melhorias do Nino atual (2026-12-20), sem
## trocar de estilo: paleta dosada (pele pessego, lenco
## laranja, camisa azul-petroleo), franja em mechas com
## falhas, sobrancelha separada da franja, olhos maiores,
## silhueta menos retangular (tronco afunilado, ombros e
## quadril em degrau), botas com sola/cano/biqueira,
## mochila com fivelas-moldura, piscar, respiro e balanco
## de cabeca (idle e ao andar). Escala 2,59 m e pose de
## ferramenta intactas. Xvfb nao e FPS do S24.
## Uso: xvfb-run godot --path . --resolution 1280x720 \
##   --script res://tools/auditar_nino_melhorado.gd \
##   -- --capturas-depois   (ou --capturas-antes)

const SAIDA := "/home/hatch/workspace/godot/nino-melhorado-capturas/"
const NinoVisual := preload("res://scripts/nino_visual.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")

var _checks := 0
var _erros := 0
var _main: Node3D
var _camera: Camera3D
var _nino: Node3D
var _prefixo := ""


func _ok(cond: bool, nome: String) -> void:
	_checks += 1
	if cond:
		print("OK ", nome)
	else:
		_erros += 1
		printerr("ERRO ", nome)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _captura(nome: String) -> void:
	if _prefixo == "":
		return
	await _frames(5)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(SAIDA)
	var img := root.get_texture().get_image()
	_ok(img.save_png(SAIDA + _prefixo + nome) == OK,
		"captura " + _prefixo + nome)
	print("CAPTURA ", SAIDA, _prefixo, nome)


func _camera_para(alvo: Vector3, desloc: Vector3,
		tamanho: float) -> void:
	_camera.position = alvo + desloc
	_camera.look_at(alvo, Vector3.UP)
	_camera.size = tamanho
	_camera.far = 220.0
	# Recortar o primeiro plano que tapava o Nino.
	_camera.near = maxf(desloc.length() - 2.2, 0.1)


func _aabb_visual() -> AABB:
	var total := AABB()
	var primeiro := true
	var pilha: Array = [_nino]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MultiMeshInstance3D and no.visible:
			var caixa: AABB = (no as MultiMeshInstance3D) \
				.global_transform * no.custom_aabb
			total = caixa if primeiro else total.merge(caixa)
			primeiro = false
		elif no is MeshInstance3D and no.visible:
			var caixa2: AABB = (no as MeshInstance3D) \
				.global_transform * no.get_aabb()
			total = caixa2 if primeiro else total.merge(caixa2)
			primeiro = false
	return total


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capturas-antes" in args:
		_prefixo = "antes-"
	elif "--capturas-depois" in args:
		_prefixo = "depois-"
	root.size = Vector2i(1280, 720)
	var cena: PackedScene = load("res://scenes/main.tscn")
	_ok(cena != null, "cena de producao carrega")
	_main = cena.instantiate()
	root.add_child(_main)
	await _frames(12)
	_camera = _main.get_node("Camera3D")
	_nino = _main.get_node("Nino")
	_nino.wake_up_slow()
	await create_timer(1.9).timeout
	_main.set_process(false)
	_main.set_physics_process(false)
	(_main.get_node("CicloDiaNoite") as Node).set_process(false)
	(_main.get_node("Clima") as Node).set_process(false)
	_nino.set_physics_process(false)
	for filho in _main.get_children():
		if filho is CanvasLayer:
			(filho as CanvasLayer).visible = false
	await _frames(2)

	# Paleta dosada (constantes do visual).
	print("METRICAS pele=", NinoVisual.PELE,
		" lenco=", NinoVisual.LENCO,
		" camisa=", NinoVisual.CAMISA)
	_ok(NinoVisual.PELE.r > 0.90 and NinoVisual.PELE.g > 0.62
		and NinoVisual.PELE.b < 0.55,
		"pele pessego (nao taupe lavado)")
	_ok(NinoVisual.LENCO.r > 0.92 and NinoVisual.LENCO.g < 0.55,
		"lenco laranja de verdade")
	_ok(NinoVisual.CAMISA.g > NinoVisual.CAMISA.r + 0.25
		and NinoVisual.CAMISA.b < 0.55
		and NinoVisual.CAMISA.r < 0.20,
		"camisa azul-petroleo saturada")

	# Sair do bote para um sitio aberto (capturas limpas).
	_nino.position = Vector3(6.0,
		Terreno.altura(6.0, 20.0) + 0.02, 20.0)
	# Escala: AABB global do visual ~2,59 m, pes no chao.
	_nino.set("_intro_lying", false)
	_nino.set("_lie_amount", 0.0)
	for i in 30:
		_nino._animate(1.0 / 30.0)
	var caixa := _aabb_visual()
	var altura := caixa.size.y
	print("METRICAS altura=", snappedf(altura, 0.001),
		" largura=", snappedf(caixa.size.x, 0.001),
		" base_y=", snappedf(caixa.position.y, 0.001),
		" nino_y=", snappedf(_nino.global_position.y, 0.001))
	_ok(altura > 2.50 and altura < 2.68,
		"altura na regua 2,59 m (%.3f)" % altura)
	_ok(absf(caixa.position.y - _nino.global_position.y) < 0.12,
		"pes junto ao chao, sem flutuar nem afundar")

	# Olhos maiores + sobrancelha separada da franja.
	var olho: MeshInstance3D = _nino.get_node(
		"CabecaGrupo/OlhoEsquerdo")
	var olho_tam: Vector3 = (olho.mesh as BoxMesh).size
	var sob: MeshInstance3D = _nino.get_node(
		"CabecaGrupo/SobrancelhaEsquerda")
	print("METRICAS olho=", olho_tam, " sob_y=", sob.position.y,
		" olho_y=", olho.position.y)
	_ok(olho_tam.x >= 0.15 and olho_tam.y >= 0.19,
		"olhos maiores, legiveis a distancia")
	_ok(sob.position.y - olho.position.y >= 0.13,
		"sobrancelha separada do olho e da franja")

	# Custo: grupos fundidos contidos.
	var grupos := 0
	var caixas := 0
	var pilha: Array = [_nino]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		for filho in no.get_children():
			pilha.append(filho)
		if no is MultiMeshInstance3D:
			grupos += 1
			caixas += (no as MultiMeshInstance3D) \
				.multimesh.instance_count
	print("METRICAS grupos=", grupos, " caixas=", caixas,
		" tris~", caixas * 12)
	_ok(grupos <= 40, "nos de desenho contidos (%d)" % grupos)
	_ok(caixas * 12 < 2500,
		"custo contido (%d tris)" % (caixas * 12))

	# Animacao em codigo: piscar, respiro, balanco de cabeca.
	var cabeca: Node3D = _nino.get_node("CabecaGrupo")
	var corpo: Node3D = _nino.get_node("CorpoGrupo")
	_nino.set("_idle_time", 3.0)
	var piscou := false
	var respiro_min := 9.0
	var respiro_max := -9.0
	var balanco_min := 9.0
	var balanco_max := -9.0
	var olhar_max := 0.0
	for i in 600:
		_nino._animate(1.0 / 60.0)
		if olho.scale.y < 0.5:
			piscou = true
		respiro_min = minf(respiro_min, cabeca.position.y)
		respiro_max = maxf(respiro_max, cabeca.position.y)
		balanco_min = minf(balanco_min, cabeca.rotation.z)
		balanco_max = maxf(balanco_max, cabeca.rotation.z)
		olhar_max = maxf(olhar_max, absf(cabeca.rotation.y))
	print("METRICAS respiro=", snappedf(respiro_min, 0.001),
		"..", snappedf(respiro_max, 0.001),
		" balanco_z=", snappedf(balanco_min, 0.001),
		"..", snappedf(balanco_max, 0.001),
		" olhar=", snappedf(olhar_max, 0.001))
	_ok(piscou, "pisca parado")
	_ok(respiro_max - respiro_min > 0.008,
		"respiro idle visivel sem exagerar")
	_ok(balanco_max - balanco_min > 0.02,
		"balanco de cabeca idle")
	_ok(olhar_max > 0.1, "olhar ao redor parado mantido")

	# Ferramenta: braco direito levantado, mao livre.
	_nino.set("_tool_equipped", true)
	for i in 60:
		_nino._animate(1.0 / 60.0)
	var braco_d: Node3D = _nino.get_node("BracoDireito")
	print("METRICAS braco_ferramenta=", braco_d.rotation.x)
	_ok(braco_d.rotation.x < -0.8,
		"ferramenta segurada levantada, como antes")
	_nino.set("_tool_equipped", false)
	for i in 60:
		_nino._animate(1.0 / 60.0)

	# Capturas: frente, tres quartos, costas (mochila), jogo.
	_nino.rotation.y = 0.0
	for i in 30:
		_nino._animate(1.0 / 30.0)
	var alvo := _nino.global_position + Vector3(0, 1.30, 0)
	_camera_para(alvo, Vector3(0, 0.55, 9), 3.1)
	await _captura("01-frente.png")
	_camera_para(alvo, Vector3(6.4, 3.4, 6.4), 3.1)
	await _captura("02-tres-quartos.png")
	_nino.rotation.y = PI
	_camera_para(alvo, Vector3(0, 0.55, 9), 3.1)
	await _captura("03-costas-mochila.png")
	_nino.rotation.y = 0.0
	_camera_para(_nino.global_position + Vector3(0, 0.8, 0),
		Vector3(10.0, 14.14, 10.0), 12.5)
	await _captura("04-jogo.png")

	print("RESULTADO checks=", _checks, " erros=", _erros)
	quit(1 if _erros > 0 else 0)


func _initialize() -> void:
	_run()
