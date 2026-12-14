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
var _cotas_frente: Node3D
var _cotas_lateral: Node3D


func _ready() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color(0.62, 0.78, 0.88)
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
	_ambiente.ambient_light_energy = 0.78
	_ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)

	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52.0, 42.0, 0.0)
	_sol.light_energy = 1.05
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
	_cama_interior.position = Vector3(-0.42, 0.05, 0.0)
	_cama_interior.rotation.y = PI / 2.0
	add_child(_cama_interior)
	Cama.construir(_cama_interior)
	_cama_interior.visible = false

	# Nino de pe ao lado, so para a vista de escala.
	_escala = Node3D.new()
	_escala.position = Vector3(0.55, 0.0, 2.55)
	_escala.rotation.y = 0.8
	add_child(_escala)
	var nino := (load("res://scenes/nino.tscn") as PackedScene) \
			.instantiate() as Node3D
	_escala.add_child(nino)
	NinoVisual.aplicar(nino)
	# De pe para a escala (a cena nasce deitada, intro; sem
	# fisica a pose deitado fica congelada, por isso repor
	# rotacoes E posicoes dos pivos) e na escala de producao
	# (main.tscn instancia o Nino a 1,3: ~2,59 m com cabelo,
	# a figura de escala da folha).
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
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var plano := WorldBoundaryShape3D.new()
	forma.shape = plano
	chao.add_child(forma)
	add_child(chao)
	_escala.visible = false

	# Cotas das medidas da folha (largura/comprimento/
	# altura/interior livre), so nas vistas frente/lateral.
	_cotas_frente = _cotas(true)
	_cotas_lateral = _cotas(false)
	_cotas_frente.visible = false
	_cotas_lateral.visible = false
	add_child(_cotas_frente)
	add_child(_cotas_lateral)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 8.6
	add_child(_cam)
	vista("iso")


func vista(nome: String) -> void:
	_escala.visible = nome == "escala"
	_cama_interior.visible = nome in ["interior", "escala"]
	_cotas_frente.visible = nome == "frente"
	_cotas_lateral.visible = nome == "lateral"
	Tenda.definir_partes_individuais(partes,
			1.0 if nome == "partes" else 0.0)
	_noite(nome == "noite")
	match nome:
		"iso", "noite":
			_cam.size = 7.2
			_apontar(Vector3(9.5, 9.5, 9.5), Vector3(0.0, 0.9, 0.0))
		"frente":
			_cam.size = 6.2
			_apontar(Vector3(0.0, 2.6, 14.0), Vector3(0.0, 1.35, 0.0))
		"lateral":
			_cam.size = 6.8
			_apontar(Vector3(14.0, 2.8, 0.0), Vector3(0.0, 1.3, 0.0))
		"interior":
			_cam.size = 5.6
			_apontar(Vector3(3.4, 3.2, 8.5), Vector3(-0.2, 0.8, -0.2))
		"partes":
			_cam.size = 12.8
			_apontar(Vector3(11.0, 10.0, 11.0), Vector3(0.0, 1.6, 0.0))
		"perto":
			_cam.size = 4.0
			_apontar(Vector3(5.2, 3.6, 6.4), Vector3(0.7, 0.85, 0.5))
		"tras":
			_cam.size = 7.2
			_apontar(Vector3(-9.5, 9.5, -9.5), Vector3(0.0, 0.9, 0.0))
		"topo":
			_cam.size = 2.4
			_apontar(Vector3(3.4, 4.6, 6.2), Vector3(0.0, 2.5, 1.8))
		"topo_tras":
			_cam.size = 2.4
			_apontar(Vector3(-3.4, 4.6, -6.2), Vector3(0.0, 2.5, -1.8))
		"escala":
			_cam.size = 7.6
			_apontar(Vector3(6.0, 5.0, 11.0), Vector3(0.0, 1.0, 0.4))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)


func _noite(ativo: bool) -> void:
	if ativo:
		_ambiente.background_color = Color(0.05, 0.08, 0.16)
		_ambiente.ambient_light_color = Color(0.30, 0.38, 0.58)
		_ambiente.ambient_light_energy = 0.78
		_sol.light_energy = 0.38
		_sol.light_color = Color(0.65, 0.75, 1.0)
	else:
		_ambiente.background_color = Color(0.62, 0.78, 0.88)
		_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
		_ambiente.ambient_light_energy = 0.78
		_sol.light_energy = 1.05
		_sol.light_color = Color.WHITE


func _cotas(frente: bool) -> Node3D:
	# Linhas de cota + rotulos com as medidas da folha.
	var grupo := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.22, 0.34)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var z := 2.05 if frente else 0.0
	var x := 0.0 if frente else 2.15
	if frente:
		_linha(grupo, mat, Vector3(-1.60, 0.02, z),
				Vector3(1.60, 0.02, z))
		_rotulo(grupo, "3,20 m", Vector3(0.0, 0.28, z))
		_linha(grupo, mat, Vector3(-1.37, 0.55, z),
				Vector3(1.37, 0.55, z))
		_rotulo(grupo, "2,74 m", Vector3(0.0, 0.92, z))
		_linha(grupo, mat, Vector3(2.05, 0.0, z),
				Vector3(2.05, 2.85, z))
		_rotulo(grupo, "2,85 m", Vector3(2.05, 3.08, z))
	else:
		_linha(grupo, mat, Vector3(x, 0.18, -1.80),
				Vector3(x, 0.18, 1.80))
		_rotulo(grupo, "3,60 m", Vector3(x, 0.48, 0.0))
		_linha(grupo, mat, Vector3(x, 0.0, 2.05),
				Vector3(x, 2.85, 2.05))
		_rotulo(grupo, "2,85 m", Vector3(x, 3.08, 2.05))
	return grupo


func _linha(grupo: Node3D, mat: Material, a: Vector3,
		b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	var d := b - a
	caixa.size = Vector3(maxf(absf(d.x), 0.025),
			maxf(absf(d.y), 0.025), maxf(absf(d.z), 0.025))
	mi.mesh = caixa
	mi.material_override = mat
	mi.position = (a + b) / 2.0
	grupo.add_child(mi)
	for ponta in [a, b]:
		var marca := MeshInstance3D.new()
		var cubo := BoxMesh.new()
		cubo.size = Vector3.ONE * 0.09
		marca.mesh = cubo
		marca.material_override = mat
		marca.position = ponta
		grupo.add_child(marca)


func _rotulo(grupo: Node3D, texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.0045
	rotulo.modulate = Color(0.10, 0.16, 0.28)
	rotulo.outline_size = 12
	rotulo.outline_modulate = Color(1, 1, 1, 0.85)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = pos
	grupo.add_child(rotulo)
