extends Node3D
## Mesa de trabalho da folha corrigida do Marcelo
## (390766_17_dnli.png) -- laboratorio (2026-12-14).
## Modelada peca por peca no Blender
## (tools/modelar_mesa_blender.py) -> GLB com as 5
## amostras da folha embutidas. Medidas da folha:
## 2,40 x 1,30 m, altura total 2,20 m, tampo a
## 1,30 m (cintura do Nino ~2,59 m). Partes/pivos:
## tampo, morsa com manivela giratoria, painel de
## ferramentas, gaveta deslizante, estrutura grossa,
## bolsa lateral de tecido e amarracoes de corda.
## Animacao no lab: gaveta abre/fecha, manivela gira
## e a bolsa oscila. Vistas: frente/lateral/tras/
## topo/iso/detalhe/gaveta/morsa/escala/animacao.
## Producao intacta; aplicacao no jogo base
## pendente de aprovacao.

const GLB := "res://laboratorio_visual/ilha/" \
		+ "mesa_glb/mesa.glb"
const NinoVisual := preload("res://scripts/nino_visual.gd")

var mesa: Node3D
var gaveta: Node3D
var manivela: Node3D
var bolsa: Node3D
var malhas: Dictionary = {}

var _ambiente: Environment
var _sol: DirectionalLight3D
var _nino: Node3D
var _rotulos: Node3D
var _cam: Camera3D
var _animando := false
var _tempo := 0.0
var _gaveta_z := 0.0


func _ready() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color(0.62, 0.78, 0.88)
	_ambiente.ambient_light_source = \
			Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = \
			Color(0.75, 0.82, 0.90)
	_ambiente.ambient_light_energy = 0.78
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)

	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52.0, 42.0, 0.0)
	_sol.light_energy = 1.05
	_sol.light_color = Color(1.0, 0.96, 0.88)
	_sol.shadow_enabled = true
	add_child(_sol)

	# Chao de maquete (topo y=0).
	_caixa(Vector3(16.0, 0.3, 12.0),
			Vector3(0.0, -0.15, 0.0),
			Color(0.30, 0.52, 0.26))
	_caixa(Vector3(16.4, 0.5, 12.4),
			Vector3(0.0, -0.55, 0.0),
			Color(0.45, 0.32, 0.20))

	mesa = (load(GLB) as PackedScene) \
			.instantiate() as Node3D
	add_child(mesa)
	_recolher(mesa)
	gaveta = mesa.get_node("Gaveta") as Node3D
	manivela = mesa.get_node("MorsaManivela") as Node3D
	bolsa = mesa.get_node("Bolsa") as Node3D
	_gaveta_z = gaveta.position.z

	_nino = _criar_nino()
	_nino.visible = false
	_rotulos = Node3D.new()
	add_child(_rotulos)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 3.6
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


func _recolher(no: Node) -> void:
	if no is MeshInstance3D:
		malhas[no.name] = no
	for filho in no.get_children():
		_recolher(filho)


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


func aabb_mesa() -> AABB:
	var caixa := AABB()
	var primeira := true
	for nome in malhas:
		var m := malhas[nome] as MeshInstance3D
		var global := m.global_transform * m.get_aabb()
		caixa = global if primeira \
				else caixa.merge(global)
		primeira = false
	return caixa


func aplicar_animacao(t: float) -> void:
	# Gaveta abre/fecha (desliza para a frente, +Z),
	# manivela da morsa gira no eixo do fuso e a
	# bolsa oscila no gancho.
	var abertura := 0.5 + 0.5 * sin(t * 1.4 - PI / 2.0)
	gaveta.position.z = _gaveta_z + abertura * 0.55
	manivela.rotation.z = t * 2.6
	bolsa.rotation.x = sin(t * 1.7) * 0.09
	bolsa.rotation.z = sin(t * 1.3 + 0.8) * 0.05


func _repouso() -> void:
	gaveta.position.z = _gaveta_z
	manivela.rotation = Vector3.ZERO
	bolsa.rotation = Vector3.ZERO


func _process(delta: float) -> void:
	if not _animando:
		return
	_tempo += delta
	aplicar_animacao(_tempo)


func _limpar_rotulos() -> void:
	for filho in _rotulos.get_children():
		filho.queue_free()


func _rotulo(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.0032
	rotulo.modulate = Color(0.10, 0.16, 0.28)
	rotulo.outline_size = 12
	rotulo.outline_modulate = Color(1, 1, 1, 0.85)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = pos
	_rotulos.add_child(rotulo)


func vista(nome: String) -> void:
	_animando = false
	_limpar_rotulos()
	_nino.visible = false
	_repouso()
	match nome:
		"frente":
			_cam.size = 3.1
			_apontar(Vector3(0.0, 1.35, 9.0),
					Vector3(0.0, 1.12, 0.0))
		"lateral":
			_cam.size = 3.1
			_apontar(Vector3(9.0, 1.35, 0.0),
					Vector3(0.0, 1.12, 0.0))
		"tras":
			_cam.size = 3.1
			_apontar(Vector3(0.0, 1.35, -9.0),
					Vector3(0.0, 1.12, 0.0))
		"topo":
			_cam.size = 3.4
			_apontar(Vector3(0.0, 10.0, 0.45),
					Vector3(0.0, 0.0, 0.0))
		"iso":
			_cam.size = 3.7
			_apontar(Vector3(4.6, 4.2, 5.8),
					Vector3(0.0, 1.0, 0.0))
		"detalhe":
			_cam.size = 2.2
			_apontar(Vector3(2.6, 2.6, 3.6),
					Vector3(0.15, 1.35, 0.0))
		"gaveta":
			aplicar_animacao(2.25)
			_cam.size = 3.4
			_apontar(Vector3(3.4, 3.0, 5.2),
					Vector3(0.1, 0.95, 0.2))
		"morsa":
			manivela.rotation.z = 0.9
			_cam.size = 1.7
			_apontar(Vector3(-2.4, 2.6, 3.2),
					Vector3(-0.85, 1.42, 0.35))
		"escala":
			_nino.visible = true
			_nino.position = Vector3(1.95, 0.0, 0.75)
			_nino.rotation.y = 0.5
			_rotulo("Mesa 2,20 m",
					Vector3(-0.55, 2.55, 0.0))
			_rotulo("Nino 2,59 m",
					Vector3(2.15, 3.10, 0.75))
			_cam.size = 4.1
			_apontar(Vector3(4.8, 4.0, 6.2),
					Vector3(0.45, 1.15, 0.0))
		"animacao":
			_animando = true
			_tempo = 2.25
			aplicar_animacao(_tempo)
			_cam.size = 3.7
			_apontar(Vector3(4.6, 4.2, 5.8),
					Vector3(0.0, 1.0, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)
