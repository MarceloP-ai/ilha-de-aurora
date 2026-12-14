extends Node3D
## Abrigo em caverna GLB -- cena de laboratorio
## (2026-12-14). Teste do metodo recomendado para
## estruturas organicas: modelar no Blender
## (tools/modelar_caverna_blender.py), exportar GLB e
## importar no Godot, em vez de montar a casca vertice
## a vertice em GDScript. A vista "comparativo" poe a
## peca unica atual (codigo, a esquerda) ao lado da
## versao GLB (Blender, a direita), nas mesmas medidas
## da folha. As restantes vistas olham so para o GLB:
## iso/frente/lateral/interior (peca desvanecida, cama
## dentro)/parede (textura de perto)/glb_puro (materiais
## embutidos no GLB, sem o shader do laboratorio)/
## colisao (proxies simplificados -colonly a translucido).
## Producao intacta; adocao do metodo pendente.

const Caverna := preload(
		"res://laboratorio_visual/ilha/abrigo_caverna.gd")
const Cama := preload("res://scripts/cama_folhas.gd")
const GLB := "res://laboratorio_visual/ilha/caverna_glb/" \
		+ "abrigo_caverna.glb"
const ATLAS := "res://materiais/texturas/caverna_atlas.png"
const SHADER := "res://laboratorio_visual/shaders/" \
		+ "caverna_glb_continua.gdshader"
const SHADER_FADE := "res://laboratorio_visual/shaders/" \
		+ "caverna_glb_continua_fade.gdshader"
const X_ATUAL := -3.6
const X_GLB := 3.6

var partes_atual: Dictionary = {}
var glb: Node3D
var malhas_glb: Array[MeshInstance3D] = []
var _cam: Camera3D
var _rotulos: Node3D
var _cama: Node3D
var _proxies: Node3D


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

	var relva := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(24.0, 0.6, 17.0)
	relva.mesh = caixa
	relva.position = Vector3(0.0, -0.49, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.50, 0.22)
	mat.roughness = 0.95
	relva.material_override = mat
	add_child(relva)

	var atual := Node3D.new()
	atual.name = "AtualCodigo"
	atual.position.x = X_ATUAL
	add_child(atual)
	partes_atual = Caverna.construir(atual)

	glb = (load(GLB) as PackedScene).instantiate() as Node3D
	glb.name = "VersaoGLB"
	glb.position.x = X_GLB
	add_child(glb)
	_recolher_malhas(glb)
	_aplicar_shader(false)

	var luz := OmniLight3D.new()
	luz.position = Vector3(X_GLB + 0.4, 1.6, 0.2)
	luz.light_color = Color(1.0, 0.78, 0.52)
	luz.light_energy = 0.30
	luz.omni_range = 4.2
	luz.shadow_enabled = true
	add_child(luz)

	_cama = Node3D.new()
	_cama.position = Vector3(X_GLB - 0.92, 0.06, -0.55)
	_cama.rotation.y = PI / 2.0
	add_child(_cama)
	Cama.construir(_cama)
	_cama.visible = false

	_rotulos = Node3D.new()
	add_child(_rotulos)
	_rotulo("Atual (codigo)", Vector3(X_ATUAL, 4.6, 0.0))
	_rotulo("GLB (Blender)", Vector3(X_GLB, 4.6, 0.0))

	_proxies = Node3D.new()
	_proxies.visible = false
	add_child(_proxies)
	_desenhar_proxies()

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 9.0
	add_child(_cam)
	vista("comparativo")


func vista(nome: String) -> void:
	var so_glb := nome != "comparativo"
	(get_node("AtualCodigo") as Node3D).visible = not so_glb
	_rotulos.visible = not so_glb
	_cama.visible = nome == "interior"
	_proxies.visible = nome == "colisao"
	_aplicar_shader(nome in ["interior", "piso"])
	if nome == "glb_puro":
		for mi in malhas_glb:
			mi.material_override = null
	match nome:
		"comparativo":
			_cam.size = 13.5
			_apontar(Vector3(11.0, 11.0, 11.0),
					Vector3(0.0, 1.1, 0.0))
		"glb_iso", "glb_puro", "colisao":
			_cam.size = 8.4
			_apontar(Vector3(X_GLB + 10.5, 10.5, 10.5),
					Vector3(X_GLB, 1.2, 0.0))
		"frente":
			_cam.size = 7.4
			_apontar(Vector3(X_GLB, 2.8, 15.0),
					Vector3(X_GLB, 1.7, 0.0))
		"lateral":
			_cam.size = 7.8
			_apontar(Vector3(X_GLB + 15.0, 3.0, 0.0),
					Vector3(X_GLB, 1.6, 0.0))
		"interior":
			_cam.size = 7.6
			_apontar(Vector3(X_GLB + 7.5, 8.5, 10.5),
					Vector3(X_GLB - 0.2, 0.7, -0.3))
		"parede":
			_cam.size = 4.4
			_apontar(Vector3(X_GLB + 15.0, 1.9, 0.6),
					Vector3(X_GLB + 2.3, 1.6, 0.6))
		"arco":
			# Arco de madeira de perto (auditoria de
			# texturas 2026-12-14: a madeira lia musgo).
			_cam.size = 4.6
			_apontar(Vector3(X_GLB + 2.2, 3.4, 12.0),
					Vector3(X_GLB, 1.45, 2.0))
		"piso":
			# Piso de pedra clara com a casca desvanecida.
			_cam.size = 6.4
			_apontar(Vector3(X_GLB + 4.5, 11.0, 8.5),
					Vector3(X_GLB, 0.0, -0.2))
		"teto":
			# Cobertura e borda com musgo de cima.
			_cam.size = 6.8
			_apontar(Vector3(X_GLB + 7.0, 12.0, 7.0),
					Vector3(X_GLB, 2.2, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)


func _recolher_malhas(no: Node) -> void:
	if no is MeshInstance3D:
		malhas_glb.append(no)
	for filho in no.get_children():
		_recolher_malhas(filho)


func _material(desvanecido: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_FADE if desvanecido else SHADER)
	m.set_shader_parameter("atlas", load(ATLAS))
	if desvanecido:
		m.set_shader_parameter("alfa", 0.16)
	return m


func _aplicar_shader(desvanecer_casca: bool) -> void:
	# Textura das amostras por cima, triplanar continua,
	# destino lido da UV2 do GLB. Na vista
	# interior so a casca rochosa desvanece (proposta).
	for mi in malhas_glb:
		mi.material_override = _material(
				desvanecer_casca
				and mi.name == "EstruturaRochosa")


func _desenhar_proxies() -> void:
	# Mostra os colisores simplificados que o Godot criou
	# dos objetos -colonly do GLB, a vermelho translucido.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.2, 0.2, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pilha: Array[Node] = [glb]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is CollisionShape3D:
			var forma := (no as CollisionShape3D).shape
			if forma != null:
				var mi := MeshInstance3D.new()
				mi.mesh = forma.get_debug_mesh()
				mi.material_override = mat
				mi.global_transform = \
						(no as CollisionShape3D).global_transform
				_proxies.add_child(mi)
		for filho in no.get_children():
			pilha.append(filho)


func _rotulo(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.005
	rotulo.modulate = Color(0.10, 0.16, 0.28)
	rotulo.outline_size = 12
	rotulo.outline_modulate = Color(1, 1, 1, 0.85)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = pos
	_rotulos.add_child(rotulo)
