extends Node3D
## Urso MAXIMO -- teste de capacidade de modelagem
## (laboratorio, 2026-12-14). Casca organica unica
## tipo escultura (metaballs -> remesh -> decimacao),
## esqueleto com 22 ossos e pesos por distancia,
## animacoes Idle/Andar/Bipede/Rugido/Dormir no GLB,
## shell de pelagem + normal map, LOD0/1/2 por
## distancia e proxies de colisao -colonly.
## tools/modelar_urso_max_blender.py. Vistas: iso/
## frente/lateral/tras/cabeca/patas/pelagem/
## wireframe/rig/idle/andar/bipede/rugido/dormir/
## escala/caverna/comparativo (baseline de pecas
## com pivo ao lado)/lod/giro0..3 (turntable).
## Producao intacta.

const GLB := "res://laboratorio_visual/ilha/" \
		+ "urso_max_glb/urso_max.glb"
const GLB_BASE := "res://laboratorio_visual/ilha/" \
		+ "urso_glb/urso.glb"
const ATLAS := "res://materiais/texturas/urso_atlas.png"
const SHADER := "res://laboratorio_visual/shaders/" \
		+ "urso_max_continua.gdshader"
const SHADER_SHELL := "res://laboratorio_visual/" \
		+ "shaders/urso_max_pelagem_shell.gdshader"
const SHADER_BASE := "res://laboratorio_visual/" \
		+ "shaders/urso_glb_continua.gdshader"
const NinoVisual := preload("res://scripts/nino_visual.gd")
const CavernaProducao := preload(
		"res://scripts/abrigo_caverna.gd")

var urso: Node3D
var urso_base: Node3D
var malhas: Dictionary = {}
var esqueleto: Skeleton3D
var animador: AnimationPlayer
var _nino: Node3D
var _caverna: Node3D
var _rotulos: Node3D
var _rig_linhas: MeshInstance3D
var _cam: Camera3D
var _vista_atual := ""


func _ready() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.62, 0.78, 0.88)
	ambiente.ambient_light_source = \
			Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
	ambiente.ambient_light_energy = 0.78
	ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = ambiente
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52.0, 42.0, 0.0)
	sol.light_energy = 1.05
	sol.shadow_enabled = true
	add_child(sol)
	_caixa(Vector3(30.0, 0.35, 20.0),
			Vector3(0.0, -0.175, 0.0),
			Color(0.24, 0.44, 0.20))
	_caixa(Vector3(30.4, 0.55, 20.4),
			Vector3(0.0, -0.62, 0.0),
			Color(0.42, 0.30, 0.18))

	urso = _instanciar_max()
	urso_base = _instanciar_base()
	urso_base.visible = false
	_nino = _criar_nino()
	_nino.visible = false
	_caverna = Node3D.new()
	_caverna.position = Vector3(-0.6, 0.0, -1.4)
	add_child(_caverna)
	CavernaProducao.construir(_caverna)
	_caverna.visible = false
	_rotulos = Node3D.new()
	add_child(_rotulos)
	_rig_linhas = MeshInstance3D.new()
	_rig_linhas.visible = false
	add_child(_rig_linhas)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 5.0
	add_child(_cam)
	vista("iso")


func _caixa(tamanho: Vector3, pos: Vector3,
		cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.95
	mi.material_override = mat
	add_child(mi)


func _recolher(no: Node, lista: Array) -> void:
	if no is MeshInstance3D:
		lista.append(no)
	for filho in no.get_children():
		_recolher(filho, lista)


func _carregar_glb(caminho: String) -> Node3D:
	# GLTFDocument em runtime: o editor headless da VM
	# nao conclui a varredura de importacao; no editor
	# do Marcelo o .import ao lado do GLB importa
	# normalmente. O resultado e a mesma cena.
	var doc := GLTFDocument.new()
	var estado := GLTFState.new()
	var err := doc.append_from_file(
			ProjectSettings.globalize_path(caminho),
			estado)
	if err != OK:
		push_error("GLB nao carregou: " + caminho)
		return Node3D.new()
	return doc.generate_scene(estado) as Node3D


func _textura(caminho: String) -> Texture2D:
	var img := Image.load_from_file(
			ProjectSettings.globalize_path(caminho))
	if img:
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	return load(caminho)


func _instanciar_max() -> Node3D:
	var instancia := _carregar_glb(GLB)
	add_child(instancia)
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("atlas", load(ATLAS))
	mat.set_shader_parameter("normal_pelagem",
			_textura("res://materiais/texturas/"
			+ "urso_pelagem_normal.png"))
	var lista: Array = []
	_recolher(instancia, lista)
	for mi in lista:
		var m := mi as MeshInstance3D
		m.material_override = mat
		malhas[m.name] = m
	# LOD por distancia: so um nivel de cada vez.
	if malhas.has("Corpo_LOD0"):
		(malhas["Corpo_LOD0"] as MeshInstance3D) \
				.visibility_range_end = 14.0
	if malhas.has("Corpo_LOD1"):
		var lod1 := malhas["Corpo_LOD1"] as MeshInstance3D
		lod1.visibility_range_begin = 14.0
		lod1.visibility_range_end = 28.0
	if malhas.has("Corpo_LOD2"):
		(malhas["Corpo_LOD2"] as MeshInstance3D) \
				.visibility_range_begin = 28.0
	# Shell de pelagem: copia da casca LOD0 com o
	# mesmo esqueleto/skin.
	if malhas.has("Corpo_LOD0"):
		var corpo := malhas["Corpo_LOD0"] as MeshInstance3D
		var shell := corpo.duplicate() as MeshInstance3D
		shell.name = "PelagemShell"
		var mat_shell := ShaderMaterial.new()
		mat_shell.shader = load(SHADER_SHELL)
		mat_shell.set_shader_parameter("atlas",
				load(ATLAS))
		mat_shell.set_shader_parameter("fios",
				_textura("res://materiais/texturas/"
				+ "urso_pelagem_fios.png"))
		shell.material_override = mat_shell
		shell.cast_shadow = GeometryInstance3D \
				.SHADOW_CASTING_SETTING_OFF
		corpo.get_parent().add_child(shell)
		malhas["PelagemShell"] = shell
	# Proxies -colonly: a importacao do editor cria o
	# StaticBody pelo sufixo; no carregamento runtime
	# via GLTFDocument criamos aqui a partir do AABB.
	for nome in malhas.keys():
		if String(nome).begins_with("Colisao"):
			var proxy := malhas[nome] as MeshInstance3D
			proxy.visible = false
			var corpo_col := StaticBody3D.new()
			corpo_col.name = String(nome) + "Corpo"
			var forma := CollisionShape3D.new()
			var capsula := CapsuleShape3D.new()
			var caixa := proxy.get_aabb()
			capsula.radius = minf(caixa.size.x,
					caixa.size.y) * 0.5
			capsula.height = maxf(caixa.size.z,
					capsula.radius * 2.0)
			forma.shape = capsula
			forma.rotation_degrees.x = 90.0
			forma.position = caixa.get_center()
			corpo_col.add_child(forma)
			instancia.add_child(corpo_col)
	var pilha: Array[Node] = [instancia]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is Skeleton3D:
			esqueleto = no
		if no is AnimationPlayer:
			animador = no
		for filho in no.get_children():
			pilha.append(filho)
	return instancia


func _instanciar_base() -> Node3D:
	var instancia := (load(GLB_BASE) as PackedScene) \
			.instantiate() as Node3D
	add_child(instancia)
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_BASE)
	mat.set_shader_parameter("atlas", load(ATLAS))
	var lista: Array = []
	_recolher(instancia, lista)
	for mi in lista:
		(mi as MeshInstance3D).material_override = mat
	return instancia


func _criar_nino() -> Node3D:
	var suporte := Node3D.new()
	add_child(suporte)
	var nino := (load("res://scenes/nino.tscn")
			as PackedScene).instantiate() as Node3D
	suporte.add_child(nino)
	NinoVisual.aplicar(nino)
	nino.set("_intro_lying", false)
	nino.set("_lie_amount", 0.0)
	nino.scale = Vector3.ONE * 1.3
	var pivos := {
		"CorpoGrupo": Vector3(0.0, 0.52, 0.0),
		"CabecaGrupo": Vector3(0.0, 1.16, 0.0),
		"BracoEsquerdo": Vector3(-0.43, 1.10, 0.0),
		"BracoDireito": Vector3(0.43, 1.10, 0.0),
		"PernaEsquerda": Vector3(-0.17, 0.52, 0.0),
		"PernaDireita": Vector3(0.17, 0.52, 0.0),
	}
	for pivo in pivos:
		var no := nino.get_node(pivo) as Node3D
		no.rotation = Vector3.ZERO
		no.position = pivos[pivo]
	nino.set_physics_process(false)
	nino.set_process(false)
	return suporte


func aabb_de(raiz: Node3D) -> AABB:
	# Vertices reais transformados (com skinning o
	# AABB da malha nao segue a pose; usar ossos +
	# margem nao basta para medir bipede: amostrar
	# vertices com os pesos seria caro, por isso a
	# sonda mede pelas posicoes globais dos ossos
	# extremos e pelas malhas sem skin).
	var lista: Array = []
	_recolher(raiz, lista)
	var caixa := AABB()
	var primeira := true
	for mi in lista:
		var m := mi as MeshInstance3D
		if not m.visible:
			continue
		var global := m.global_transform * m.get_aabb()
		caixa = global if primeira \
				else caixa.merge(global)
		primeira = false
	return caixa


func tocar(nome: String, tempo: float) -> void:
	if animador and animador.has_animation(nome):
		animador.play(nome)
		animador.seek(tempo, true)
		animador.pause()


func repouso() -> void:
	if animador:
		animador.stop()
	if esqueleto:
		esqueleto.reset_bone_poses()


func _desenhar_rig() -> void:
	var imediata := ImmediateMesh.new()
	imediata.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(esqueleto.get_bone_count()):
		var pai := esqueleto.get_bone_parent(i)
		if pai < 0:
			continue
		var a := esqueleto.global_transform \
				* esqueleto.get_bone_global_pose(pai) \
				.origin
		var b := esqueleto.global_transform \
				* esqueleto.get_bone_global_pose(i) \
				.origin
		imediata.surface_add_vertex(a)
		imediata.surface_add_vertex(b)
	imediata.surface_end()
	_rig_linhas.mesh = imediata
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.25, 0.2)
	mat.no_depth_test = true
	_rig_linhas.material_override = mat
	_rig_linhas.visible = true


func _limpar_rotulos() -> void:
	for filho in _rotulos.get_children():
		filho.queue_free()


func _rotulo(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.003
	rotulo.modulate = Color(0.10, 0.16, 0.28)
	rotulo.outline_size = 12
	rotulo.outline_modulate = Color(1, 1, 1, 0.85)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = pos
	_rotulos.add_child(rotulo)


func vista(nome: String) -> void:
	_vista_atual = nome
	_limpar_rotulos()
	_rig_linhas.visible = false
	urso.visible = true
	urso.position = Vector3.ZERO
	urso.rotation = Vector3.ZERO
	urso_base.visible = false
	_nino.visible = false
	_caverna.visible = false
	repouso()
	# LODs escondidos fora da vista lod (a distancia
	# da camara ortografica nao os seleciona sozinha
	# nas capturas de perto).
	for lod in ["Corpo_LOD1", "Corpo_LOD2"]:
		if malhas.has(lod):
			(malhas[lod] as MeshInstance3D).visible = \
					nome == "lod"
	if malhas.has("Corpo_LOD0"):
		(malhas["Corpo_LOD0"] as MeshInstance3D).visible = \
				true
	if malhas.has("PelagemShell"):
		(malhas["PelagemShell"] as MeshInstance3D) \
				.visible = nome != "wireframe" \
				and nome != "lod"
	get_viewport().debug_draw = \
			Viewport.DEBUG_DRAW_WIREFRAME \
			if nome == "wireframe" \
			else Viewport.DEBUG_DRAW_DISABLED
	match nome:
		"iso":
			_cam.size = 4.6
			_apontar(Vector3(6.0, 5.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"frente":
			_cam.size = 3.4
			_apontar(Vector3(0.0, 1.6, 10.0),
					Vector3(0.0, 0.9, 0.0))
		"lateral":
			_cam.size = 3.8
			_apontar(Vector3(10.0, 1.4, 0.0),
					Vector3(0.0, 0.85, 0.0))
		"tras":
			_cam.size = 4.6
			_apontar(Vector3(-6.0, 5.0, -7.0),
					Vector3(0.0, 0.85, 0.0))
		"cabeca":
			_cam.size = 2.0
			_apontar(Vector3(3.0, 2.4, 4.4),
					Vector3(0.0, 1.22, 1.0))
		"patas":
			_cam.size = 2.6
			_apontar(Vector3(4.0, 2.0, 5.0),
					Vector3(0.0, 0.42, 0.25))
		"pelagem":
			_cam.size = 2.4
			_apontar(Vector3(3.4, 3.0, 3.4),
					Vector3(0.0, 1.25, -0.1))
		"wireframe":
			_cam.size = 4.6
			_apontar(Vector3(6.0, 5.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"rig":
			tocar("Andar", 0.35)
			_desenhar_rig()
			_rotulo("22 ossos",
					Vector3(0.0, 2.2, 0.0))
			_cam.size = 4.8
			_apontar(Vector3(6.5, 4.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"idle":
			tocar("Idle", 0.5)
			_cam.size = 4.6
			_apontar(Vector3(6.0, 5.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"andar":
			tocar("Andar", 0.30)
			_cam.size = 4.8
			_apontar(Vector3(7.0, 4.5, 6.0),
					Vector3(0.0, 0.85, 0.0))
		"bipede":
			tocar("Bipede", 1.4)
			_rotulo("Bipede", Vector3(0.0, 3.25, 0.0))
			_cam.size = 5.4
			_apontar(Vector3(5.5, 4.5, 8.0),
					Vector3(0.0, 1.35, 0.0))
		"rugido":
			tocar("Rugido", 0.75)
			_cam.size = 4.4
			_apontar(Vector3(5.0, 3.6, 7.5),
					Vector3(0.0, 1.0, 0.3))
		"dormir":
			tocar("Dormir", 1.6)
			_cam.size = 4.8
			_apontar(Vector3(6.5, 5.0, 7.0),
					Vector3(0.0, 0.55, 0.0))
		"escala":
			urso.position = Vector3(-3.2, 0.0, 0.0)
			urso.rotation.y = 0.9
			_nino.visible = true
			_nino.position = Vector3(0.6, 0.0, 0.3)
			_nino.rotation.y = 0.5
			_rotulo("Urso 1,75 m",
					Vector3(-3.2, 2.25, 0.0))
			_rotulo("Nino 2,59 m",
					Vector3(0.6, 3.05, 0.3))
			_cam.size = 7.6
			_apontar(Vector3(7.0, 6.5, 10.0),
					Vector3(-1.2, 1.2, 0.0))
		"caverna":
			_caverna.visible = true
			urso.position = Vector3(1.5, 0.0, 2.9)
			urso.rotation.y = 0.7
			_cam.size = 9.4
			_apontar(Vector3(9.0, 8.5, 11.0),
					Vector3(0.0, 1.3, 0.0))
		"comparativo":
			urso.position = Vector3(2.3, 0.0, 0.0)
			urso.rotation.y = 0.65
			urso_base.visible = true
			urso_base.position = Vector3(-2.3, 0.0, 0.0)
			urso_base.rotation.y = 0.65
			_rotulo("Baseline: pecas com pivo",
					Vector3(-2.3, 2.3, 0.0))
			_rotulo("Maximo: casca + rig",
					Vector3(2.3, 2.3, 0.0))
			_cam.size = 8.6
			_apontar(Vector3(7.5, 6.5, 10.5),
					Vector3(0.0, 0.95, 0.0))
		"lod":
			# Tres copias nao: LOD0/1/2 da mesma
			# instancia lado a lado nao da (partilham
			# esqueleto); mostrar os tres niveis
			# sobrepostos com rotulo e a sonda mede.
			_rotulo("LOD0/1/2 sobrepostos",
					Vector3(0.0, 2.3, 0.0))
			_cam.size = 4.6
			_apontar(Vector3(6.0, 5.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"giro0", "giro1", "giro2", "giro3":
			var passo := int(nome.substr(4))
			var ang := passo * TAU / 4.0 + 0.6
			_cam.size = 4.6
			_apontar(Vector3(sin(ang) * 9.0, 4.2,
					cos(ang) * 9.0),
					Vector3(0.0, 0.85, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)
