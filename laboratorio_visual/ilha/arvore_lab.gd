extends Node3D
## Arvore da folha do Marcelo (390390_13_h8fq.png)
## -- cena de laboratorio (2026-12-14). Teste de
## fidelidade: FRONT/SIDE/BACK/3-4 ISOMETRIC/TOP +
## detalhe do tronco modelados no Blender por script
## (tools/modelar_arvore_blender.py), exportados em
## GLB com as texturas pixeladas da paleta da folha
## embutidas. Copa voxel escalonada de aglomerados
## com flores, tronco grosso com raizes em degraus,
## duas lanternas penduradas nos galhos (quadrada
## grande a esquerda, redonda pequena a direita),
## cogumelo vermelho e base octogonal de maquete.
## Escala escolhida: 6,60 m de altura total, copa
## 5,38 m, base 4,80 m (Nino 2,59 m sob os galhos).
## Vento: copa balanca de leve e as lanternas
## oscilam nos pivos; a noite as lanternas acendem
## (OmniLight + emissivo). Vistas: frente/lateral/
## tras/iso/topo/detalhe/noite/escala/vento.
## Producao intacta; aplicacao no jogo base
## pendente de aprovacao.

const GLB := "res://laboratorio_visual/ilha/" \
		+ "arvore_glb/arvore.glb"
const NinoVisual := preload("res://scripts/nino_visual.gd")

var arvore: Node3D
var copa: Node3D
var lanterna_esq: Node3D
var lanterna_dir: Node3D
var luz_esq: OmniLight3D
var luz_dir: OmniLight3D
var malhas: Dictionary = {}

var _ambiente: Environment
var _sol: DirectionalLight3D
var _nino: Node3D
var _rotulos: Node3D
var _cam: Camera3D
var _animando := false
var _tempo := 0.0


func _ready() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.ambient_light_source = \
			Environment.AMBIENT_SOURCE_COLOR
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)

	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52.0, 42.0, 0.0)
	_sol.shadow_enabled = true
	add_child(_sol)

	# Chao de maquete sob a base octogonal (topo y=0).
	_caixa(Vector3(30.0, 0.35, 22.0),
			Vector3(0.0, -0.175, 0.0),
			Color(0.30, 0.52, 0.26))
	_caixa(Vector3(30.4, 0.55, 22.4),
			Vector3(0.0, -0.62, 0.0),
			Color(0.45, 0.32, 0.20))

	arvore = (load(GLB) as PackedScene) \
			.instantiate() as Node3D
	add_child(arvore)
	_recolher(arvore)
	copa = arvore.get_node("Copa") as Node3D
	lanterna_esq = arvore.get_node("LanternaEsq") \
			as Node3D
	lanterna_dir = arvore.get_node("LanternaDir") \
			as Node3D
	luz_esq = _luz_lanterna(lanterna_esq)
	luz_dir = _luz_lanterna(lanterna_dir)

	_nino = _criar_nino()
	_nino.visible = false
	_rotulos = Node3D.new()
	add_child(_rotulos)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 8.0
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


func _luz_lanterna(pivo: Node3D) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = Vector3(0.0, -0.68, 0.0)
	luz.light_color = Color(1.0, 0.72, 0.38)
	luz.omni_range = 6.5
	luz.omni_attenuation = 1.4
	luz.shadow_enabled = false
	pivo.add_child(luz)
	return luz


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


func aabb_arvore() -> AABB:
	var caixa := AABB()
	var primeira := true
	for nome in malhas:
		var m := malhas[nome] as MeshInstance3D
		var global := m.global_transform * m.get_aabb()
		caixa = global if primeira \
				else caixa.merge(global)
		primeira = false
	return caixa


func aplicar_vento(t: float) -> void:
	# Copa balanca de leve no pivo do topo do tronco;
	# lanternas oscilam como pendulos nos galhos.
	copa.rotation.z = sin(t * 0.9) * 0.013
	copa.rotation.x = sin(t * 0.7 + 1.0) * 0.009
	lanterna_esq.rotation.z = sin(t * 1.6) * 0.10
	lanterna_esq.rotation.x = sin(t * 1.25 + 0.7) * 0.05
	lanterna_dir.rotation.z = sin(t * 1.6 + 2.1) * 0.12
	lanterna_dir.rotation.x = sin(t * 1.35 + 2.8) * 0.06


func _process(delta: float) -> void:
	if not _animando:
		return
	_tempo += delta
	aplicar_vento(_tempo)


func _dia() -> void:
	_ambiente.background_color = Color(0.62, 0.78, 0.88)
	_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
	_ambiente.ambient_light_energy = 0.78
	_sol.light_energy = 1.05
	_sol.light_color = Color(1.0, 0.96, 0.88)
	luz_esq.light_energy = 0.35
	luz_dir.light_energy = 0.35


func _noite() -> void:
	_ambiente.background_color = Color(0.05, 0.08, 0.16)
	_ambiente.ambient_light_color = Color(0.35, 0.45, 0.65)
	_ambiente.ambient_light_energy = 0.35
	_sol.light_energy = 0.18
	_sol.light_color = Color(0.65, 0.75, 1.0)
	luz_esq.light_energy = 2.6
	luz_dir.light_energy = 2.2


func _limpar_rotulos() -> void:
	for filho in _rotulos.get_children():
		filho.queue_free()


func _rotulo(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.004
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
	aplicar_vento(0.0)
	copa.rotation = Vector3.ZERO
	lanterna_esq.rotation = Vector3.ZERO
	lanterna_dir.rotation = Vector3.ZERO
	_dia()
	match nome:
		"frente":
			_cam.size = 7.6
			_apontar(Vector3(0.0, 3.4, 15.0),
					Vector3(0.0, 3.25, 0.0))
		"lateral":
			_cam.size = 7.6
			_apontar(Vector3(15.0, 3.4, 0.0),
					Vector3(0.0, 3.25, 0.0))
		"tras":
			_cam.size = 7.6
			_apontar(Vector3(0.0, 3.4, -15.0),
					Vector3(0.0, 3.25, 0.0))
		"iso":
			_cam.size = 8.4
			_apontar(Vector3(9.5, 8.5, 11.5),
					Vector3(0.0, 2.9, 0.0))
		"topo":
			_cam.size = 7.4
			_apontar(Vector3(0.0, 17.0, 0.6),
					Vector3(0.0, 0.0, 0.0))
		"detalhe":
			_cam.size = 4.4
			_apontar(Vector3(4.6, 3.4, 6.4),
					Vector3(0.0, 1.85, 0.0))
		"noite":
			_noite()
			aplicar_vento(1.1)
			_cam.size = 8.2
			_apontar(Vector3(7.5, 6.0, 11.0),
					Vector3(0.0, 2.9, 0.0))
		"escala":
			_nino.visible = true
			_nino.position = Vector3(3.35, 0.0, 1.35)
			_nino.rotation.y = 0.55
			_rotulo("Arvore 6,60 m",
					Vector3(0.0, 7.15, 0.0))
			_rotulo("Nino 2,59 m",
					Vector3(3.35, 3.15, 1.35))
			_cam.size = 9.2
			_apontar(Vector3(9.5, 8.0, 12.0),
					Vector3(0.6, 2.9, 0.0))
		"vento":
			_animando = true
			_tempo = 1.1
			aplicar_vento(_tempo)
			_cam.size = 8.4
			_apontar(Vector3(9.5, 8.5, 11.5),
					Vector3(0.0, 2.9, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)
