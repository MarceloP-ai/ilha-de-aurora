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
		if no is MultiMeshInstance3D and no.is_visible_in_tree():
			var caixa: AABB = (no as MultiMeshInstance3D) \
				.global_transform * no.custom_aabb
			total = caixa if primeiro else total.merge(caixa)
			primeiro = false
		elif no is MeshInstance3D and no.is_visible_in_tree():
			var caixa2: AABB = (no as MeshInstance3D) \
				.global_transform * no.get_aabb()
			total = caixa2 if primeiro else total.merge(caixa2)
			primeiro = false
	return total


## Caixas fundidas de um pivo: [pos, tam, cor] por instancia.
func _caixas_de(pivo: Node3D) -> Array:
	var saida: Array = []
	for filho in pivo.get_children():
		if filho is MultiMeshInstance3D:
			var mmi := filho as MultiMeshInstance3D
			var cor: Color = (mmi.multimesh.mesh.material \
				as StandardMaterial3D).albedo_color
			for i in mmi.multimesh.instance_count:
				var tr := mmi.multimesh.get_instance_transform(i)
				saida.append([tr.origin, tr.basis.get_scale(), cor])
	return saida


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
	_ok(NinoVisual.PELE.r > 0.90 and NinoVisual.PELE.g > 0.58
		and NinoVisual.PELE.b < 0.50,
		"pele pessego (nao taupe lavado)")
	_ok(NinoVisual.LENCO.r > 0.88 and NinoVisual.LENCO.g < 0.40,
		"lenco laranja de verdade")
	_ok(NinoVisual.CAMISA.g > NinoVisual.CAMISA.r + 0.25
		and NinoVisual.CAMISA.b < 0.45
		and NinoVisual.CAMISA.r < 0.12,
		"camisa azul-petroleo saturada")

	# Sair do bote para um sitio aberto (capturas limpas).
	_nino.position = Vector3(2.0,
		Terreno.altura(2.0, 24.0) + 0.02, 24.0)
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
	# Altura real do visual em producao ~2,50 m (escala 1,3);
	# a regua de desenho e 2,59 m e a escala de jogo nao muda.
	_ok(altura > 2.44 and altura < 2.56,
		"altura real do visual (%.3f)" % altura)
	_ok(absf(caixa.position.y - _nino.global_position.y) < 0.04,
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

	# Destinos da correcao modelo/texturas (2026-12-20).
	var corpo_cx := _caixas_de(_nino.get_node("CorpoGrupo"))
	var cabeca_cx := _caixas_de(_nino.get_node("CabecaGrupo"))
	var perna_cx := _caixas_de(_nino.get_node("PernaEsquerda"))
	var sola_min := 9.0
	for cx in perna_cx:
		sola_min = minf(sola_min, cx[0].y - cx[1].y * 0.5)
	_ok(sola_min > -0.521 and sola_min < -0.519,
		"sola termina no chao do pivo (%.3f)" % sola_min)
	var orelha_fora := 0.0
	var franja_fundo := 9.0
	for cx in cabeca_cx:
		if cx[2] == NinoVisual.PELE_ESCURA and cx[0].y > 0.18 \
				and cx[0].y < 0.32:
			orelha_fora = maxf(orelha_fora,
				absf(cx[0].x) + cx[1].x * 0.5)
		if (cx[2] == NinoVisual.CABELO \
				or cx[2] == NinoVisual.CABELO_CLARO) \
				and cx[0].z > 0.18 and cx[0].y > 0.40 \
				and cx[0].y < 0.65:
			franja_fundo = minf(franja_fundo, cx[0].y - cx[1].y * 0.5)
	_ok(orelha_fora > 0.40,
		"orelhas fora do cabelo lateral (%.3f)" % orelha_fora)
	_ok(franja_fundo > 0.46,
		"franja sem tocar a sobrancelha (fundo %.3f)" % franja_fundo)
	var pupila_x := 9.0
	for cx in _caixas_de(olho):
		if cx[2] == NinoVisual.OLHO:
			pupila_x = cx[0].x
	_ok(absf(pupila_x) < 0.001,
		"pupila centrada, sem ler vesgo (%.3f)" % pupila_x)
	var fivela_laterais := 0
	var botoes := 0
	var rolo_ok := false
	for cx in corpo_cx:
		if cx[2] == NinoVisual.METAL and cx[1].y >= 0.085 \
				and cx[1].x <= 0.03:
			fivela_laterais += 1
		if cx[2] == NinoVisual.METAL and cx[0].z > 0.22 \
				and absf(cx[0].x) < 0.03:
			botoes += 1
		if cx[2] == NinoVisual.ROLO:
			rolo_ok = true
	_ok(fivela_laterais >= 12,
		"fivelas-moldura fechadas (%d laterais)" % fivela_laterais)
	_ok(botoes >= 3, "botoes da camisa visiveis (%d)" % botoes)
	_ok(rolo_ok and NinoVisual.ROLO != NinoVisual.LENCO,
		"rolo de tecido com cor propria, nao do lenco")
	var metal_ok := false
	var pilha_m: Array = [_nino]
	while not pilha_m.is_empty():
		var no_m: Node = pilha_m.pop_back()
		for filho_m in no_m.get_children():
			pilha_m.append(filho_m)
		if no_m is MultiMeshInstance3D:
			var mat_m := (no_m as MultiMeshInstance3D).multimesh \
				.mesh.material as StandardMaterial3D
			if mat_m.albedo_color == NinoVisual.METAL:
				metal_ok = mat_m.metallic > 0.5
	_ok(metal_ok, "metal das fivelas e metalico de verdade")

	# Nota maxima (2026-12-20): cabeca maior sem passar
	# do vao de porta (1,10 m), topo sem placas e lenco
	# leve. Medidas locais do pivo CabecaGrupo/CorpoGrupo;
	# escala de producao 1,3.
	var cabeca_larg := 0.0
	var span_cabeca := 0.0
	var placa_max := 0.0
	var mechas_topo := 0
	for cx in cabeca_cx:
		span_cabeca = maxf(span_cabeca,
			(absf(cx[0].x) + cx[1].x * 0.5) * 2.0)
		if cx[2] == NinoVisual.PELE and cx[1].x > 0.5:
			cabeca_larg = cx[1].x
		if (cx[2] == NinoVisual.CABELO \
				or cx[2] == NinoVisual.CABELO_CLARO) \
				and cx[0].y > 0.60:
			placa_max = maxf(placa_max, cx[1].x * cx[1].z)
			if cx[1].x <= 0.24:
				mechas_topo += 1
	print("METRICAS cabeca_larg=", cabeca_larg,
		" span_m=", snappedf(span_cabeca * 1.3, 0.001),
		" placa_max=", snappedf(placa_max, 0.001),
		" mechas_topo=", mechas_topo)
	_ok(cabeca_larg >= 0.72,
		"cabeca um pouco maior (%.2f local)" % cabeca_larg)
	_ok(span_cabeca * 1.3 <= 1.10,
		"cabeca/orelhas dentro do vao de porta 1,10 m (%.3f)"
			% (span_cabeca * 1.3))
	_ok(placa_max <= 0.08 and mechas_topo >= 8,
		"topo em mechas, sem placas (%d mechas)" % mechas_topo)
	var lenco_area := 0.0
	for cx in corpo_cx:
		if (cx[2] == NinoVisual.LENCO \
				or cx[2] == NinoVisual.LENCO_ESCURO) \
				and cx[0].z > 0.15:
			lenco_area += cx[1].x * cx[1].y
	print("METRICAS lenco_frente=", snappedf(lenco_area, 0.004))
	_ok(lenco_area < 0.045,
		"lenco leve, sem massa no peito (%.3f)" % lenco_area)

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

	# Idle longo (2026-12-20): olhar amplo, alongar, bocejar
	# e sentar, sem bloquear movimento. Tempo fixo por fase
	# para a auditoria ser deterministica.
	_nino.rotation.y = 0.0
	_nino.set("move_direction", Vector3.ZERO)
	var alvo_idle := _nino.global_position + Vector3(0, 1.15, 0)
	_camera_para(alvo_idle, Vector3(5.6, 3.2, 6.8), 3.6)
	for fase in [
			[10.47, "olhar", "05-idle-olhar.png"],
			[13.6, "alongar", "06-idle-alongar.png"],
			[16.8, "bocejar", "07-idle-bocejar.png"],
			[25.0, "sentado", "08-idle-sentado.png"]]:
		for i in 150:
			_nino.set("_idle_time", fase[0])
			_nino._animate(1.0 / 60.0)
		print("METRICAS idle_fase=", fase[1],
			" fase_lida=", _nino.get_idle_longo_fase(),
			" sentado=", snappedf(_nino.get_sentado_amount(), 0.001),
			" cabeca_y=", snappedf(cabeca.rotation.y, 0.001),
			" braco_e=", snappedf((_nino.get_node("BracoEsquerdo") as Node3D).rotation.x, 0.001),
			" braco_d=", snappedf((_nino.get_node("BracoDireito") as Node3D).rotation.x, 0.001),
			" perna_e=", snappedf((_nino.get_node("PernaEsquerda") as Node3D).rotation.x, 0.001),
			" corpo_y=", snappedf(corpo.position.y, 0.001))
		_ok(_nino.get_idle_longo_fase() == fase[1],
			"idle longo chega a " + String(fase[1]))
		if fase[1] == "olhar":
			_ok(absf(cabeca.rotation.y) > 0.45,
				"olhar longo amplo, sem virar o corpo")
		elif fase[1] == "alongar":
			_ok((_nino.get_node("BracoEsquerdo") as Node3D).rotation.x < -2.4
				and (_nino.get_node("BracoDireito") as Node3D).rotation.x < -2.4,
				"alongar com os dois bracos acima da cabeca")
		elif fase[1] == "bocejar":
			var boca: MeshInstance3D = _nino.get_node(
				"CabecaGrupo/BocaBocejo")
			_ok(boca.visible and boca.scale.y > 0.7
				and olho.scale.y < 0.35,
				"bocejo abre a boca e fecha os olhos")
		elif fase[1] == "sentado":
			_ok(_nino.get_sentado_amount() > 0.9
				and (_nino.get_node("PernaEsquerda") as Node3D).rotation.x < -1.05
				and corpo.position.y < 0.30,
				"sentado no chao, pernas para a frente")
		await _captura(fase[2])
	# Andar desfaz o sentado depressa: controlo nunca espera.
	_nino.set("move_direction", Vector3(0, 0, 1))
	for i in 30:
		_nino._animate(1.0 / 60.0)
	_ok(_nino.get_sentado_amount() < 0.12,
		"andar levanta do sentado em ~0,5 s (%.3f)"
			% _nino.get_sentado_amount())
	_nino.set("move_direction", Vector3.ZERO)
	# Com ferramenta equipada nao senta nem alonga: so olha.
	_nino.set("_tool_equipped", true)
	for i in 120:
		_nino.set("_idle_time", 25.0)
		_nino._animate(1.0 / 60.0)
	_ok(_nino.get_sentado_amount() < 0.05,
		"ferramenta equipada nao entra no sentado")
	_nino.set("_tool_equipped", false)
	# Reduzir movimento: sem gestos grandes nem sentar sozinho.
	_nino.set_reduzir_movimento(true)
	for i in 120:
		_nino.set("_idle_time", 25.0)
		_nino._animate(1.0 / 60.0)
	_ok(_nino.get_sentado_amount() < 0.05,
		"reduzir movimento nao senta sozinho")
	_nino.set_reduzir_movimento(false)
	_nino.set("_idle_time", 0.0)
	for i in 60:
		_nino._animate(1.0 / 60.0)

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
