extends Node3D
## Tenda improvisada -- cena de laboratorio (2026-12-14).
##
## Monta a tenda parte a parte (tenda_improvisada.gd) sobre
## um retalho de relva, com camara ortografica isometrica
## como a do jogo, para o Marcelo julgar o metodo novo de
## criacao por partes antes de qualquer producao.
## A sonda auditar_tenda_improvisada.gd conduz as vistas:
## iso/frente/lateral/interior/partes/escala/noite.

const Tenda := preload(
		"res://laboratorio_visual/ilha/tenda_improvisada.gd")
const Cama := preload("res://scripts/cama_folhas.gd")
const NinoVisual := preload("res://scripts/nino_visual.gd")

var partes: Dictionary = {}
var _cam: Camera3D
var _sol: DirectionalLight3D
var _ambiente: Environment
var _escala: Node3D
var _cama_interior: Node3D


func _ready() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color(0.62, 0.78, 0.88)
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
	_ambiente.ambient_light_energy = 0.55
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)

	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	_sol.light_energy = 1.25
	_sol.shadow_enabled = true
	add_child(_sol)

	# Retalho de relva (base de maquete simplificada).
	var relva := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(15.0, 0.6, 15.0)
	relva.mesh = caixa
	relva.position = Vector3(0.0, -0.31, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.50, 0.22)
	mat.roughness = 0.95
	relva.material_override = mat
	add_child(relva)

	var tenda := Node3D.new()
	tenda.name = "TendaImprovisada"
	add_child(tenda)
	partes = Tenda.construir(tenda)

	# Cama de folhas dentro (escala/interior): ao comprido,
	# encostada a um lado, interior continua vazio sem ela.
	_cama_interior = Node3D.new()
	_cama_interior.position = Vector3(-0.42, 0.05, -0.10)
	_cama_interior.rotation.y = PI / 2.0
	add_child(_cama_interior)
	Cama.construir(_cama_interior)
	_cama_interior.visible = false

	# Nino de pe ao lado, so para a vista de escala.
	_escala = Node3D.new()
	_escala.position = Vector3(2.85, 0.0, 2.05)
	_escala.rotation.y = 0.8
	add_child(_escala)
	var nino := (load("res://scenes/nino.tscn") as PackedScene) \
			.instantiate() as Node3D
	_escala.add_child(nino)
	NinoVisual.aplicar(nino)
	# De pe para a escala (a cena nasce deitada, intro) e
	# chao de colisao para nao cair do retalho.
	nino.set("_intro_lying", false)
	nino.set("_lie_amount", 0.0)
	for pivo in ["CorpoGrupo", "CabecaGrupo", "BracoEsquerdo",
			"BracoDireito", "PernaEsquerda", "PernaDireita"]:
		(nino.get_node(pivo) as Node3D).rotation = Vector3.ZERO
	(nino.get_node("CorpoGrupo") as Node3D).position.y = 0.52
	nino.set_physics_process(false)
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var plano := WorldBoundaryShape3D.new()
	forma.shape = plano
	chao.add_child(forma)
	add_child(chao)
	_escala.visible = false

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 8.6
	add_child(_cam)
	vista("iso")


func vista(nome: String) -> void:
	_escala.visible = nome == "escala"
	_cama_interior.visible = nome in ["interior", "escala"]
	Tenda.definir_partes_individuais(partes,
			1.0 if nome == "partes" else 0.0)
	_noite(nome == "noite")
	match nome:
		"iso", "noite":
			_cam.size = 8.6
			_apontar(Vector3(9.5, 9.5, 9.5), Vector3(0.0, 0.9, 0.0))
		"frente":
			_cam.size = 7.4
			_apontar(Vector3(0.0, 2.6, 14.0), Vector3(0.0, 1.35, 0.0))
		"lateral":
			_cam.size = 8.2
			_apontar(Vector3(14.0, 2.8, 0.0), Vector3(0.0, 1.3, 0.0))
		"interior":
			_cam.size = 5.6
			_apontar(Vector3(3.4, 3.2, 8.5), Vector3(-0.2, 0.8, -0.2))
		"partes":
			_cam.size = 12.8
			_apontar(Vector3(11.0, 10.0, 11.0), Vector3(0.0, 1.6, 0.0))
		"escala":
			_cam.size = 9.4
			_apontar(Vector3(10.0, 9.0, 10.0), Vector3(0.5, 0.9, 0.4))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)


func _noite(ativo: bool) -> void:
	if ativo:
		_ambiente.background_color = Color(0.05, 0.08, 0.16)
		_ambiente.ambient_light_color = Color(0.30, 0.38, 0.58)
		_ambiente.ambient_light_energy = 0.55
		_sol.light_energy = 0.38
		_sol.light_color = Color(0.65, 0.75, 1.0)
	else:
		_ambiente.background_color = Color(0.62, 0.78, 0.88)
		_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
		_ambiente.ambient_light_energy = 0.55
		_sol.light_energy = 1.25
		_sol.light_color = Color.WHITE
