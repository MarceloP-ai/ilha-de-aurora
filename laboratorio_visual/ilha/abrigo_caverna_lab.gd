extends Node3D
## Abrigo em caverna -- cena de laboratorio (2026-12-14).
##
## Monta a caverna (abrigo_caverna.gd) sobre um retalho
## de relva, com camara ortografica isometrica como a do
## jogo. A estrutura rochosa e UMA peca unica de contorno
## (teste pedido pelo Marcelo); so arco de madeira, piso
## e pedras de borda sao separados. A vista interior
## mostra a peca a desvanecer com o Nino dentro e as
## vistas contorno/contorno_lateral mostram a silhueta
## da peca sem textura. A sonda conduz as vistas:
## iso/frente/lateral/interior/partes/escala/noite/arco/
## parede/contorno/contorno_lateral.

const Caverna := preload(
		"res://laboratorio_visual/ilha/abrigo_caverna.gd")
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
var _luz_interior: OmniLight3D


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

	var relva := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(17.0, 0.6, 17.0)
	relva.mesh = caixa
	relva.position = Vector3(0.0, -0.49, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.50, 0.22)
	mat.roughness = 0.95
	relva.material_override = mat
	add_child(relva)

	var caverna := Node3D.new()
	caverna.name = "AbrigoCaverna"
	add_child(caverna)
	partes = Caverna.construir(caverna)

	# Luz quente suave no interior (leitura da boca e da
	# vista interior/noite; proposta, nao e sistema).
	_luz_interior = OmniLight3D.new()
	_luz_interior.position = Vector3(0.4, 1.6, 0.2)
	_luz_interior.light_color = Color(1.0, 0.78, 0.52)
	_luz_interior.light_energy = 0.30
	_luz_interior.omni_range = 4.2
	_luz_interior.shadow_enabled = true
	add_child(_luz_interior)

	# Cama de folhas dentro (escala/interior): ao comprido
	# encostada a parede oeste, interior vazio sem ela.
	_cama_interior = Node3D.new()
	_cama_interior.position = Vector3(-0.92, 0.06, -0.55)
	_cama_interior.rotation.y = PI / 2.0
	add_child(_cama_interior)
	Cama.construir(_cama_interior)
	_cama_interior.visible = false

	# Nino de pe a frente da entrada, so para a escala.
	_escala = Node3D.new()
	_escala.position = Vector3(0.85, 0.0, 3.35)
	_escala.rotation.y = 0.8
	add_child(_escala)
	var nino := (load("res://scenes/nino.tscn") as PackedScene) \
			.instantiate() as Node3D
	_escala.add_child(nino)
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
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var plano := WorldBoundaryShape3D.new()
	forma.shape = plano
	chao.add_child(forma)
	add_child(chao)
	_escala.visible = false

	_cotas_frente = _cotas(true)
	_cotas_lateral = _cotas(false)
	_cotas_frente.visible = false
	_cotas_lateral.visible = false
	add_child(_cotas_frente)
	add_child(_cotas_lateral)

	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 9.0
	add_child(_cam)
	vista("iso")


func vista(nome: String) -> void:
	_escala.visible = nome == "escala"
	_cama_interior.visible = nome in ["interior", "escala"]
	_cotas_frente.visible = nome == "frente"
	_cotas_lateral.visible = nome == "lateral"
	Caverna.definir_partes_individuais(partes,
			1.0 if nome == "partes" else 0.0)
	_contorno(nome.begins_with("contorno"))
	_desvanecer(nome == "interior")
	_noite(nome == "noite")
	match nome:
		"iso", "noite":
			_cam.size = 8.4
			_apontar(Vector3(10.5, 10.5, 10.5),
					Vector3(0.0, 1.2, 0.0))
		"frente":
			_cam.size = 7.4
			_apontar(Vector3(0.0, 2.8, 15.0),
					Vector3(0.0, 1.7, 0.0))
		"lateral":
			_cam.size = 7.8
			_apontar(Vector3(15.0, 3.0, 0.0),
					Vector3(0.0, 1.6, 0.0))
		"interior":
			_cam.size = 7.6
			_apontar(Vector3(7.5, 8.5, 10.5),
					Vector3(-0.2, 0.7, -0.3))
		"partes":
			_cam.size = 14.5
			_apontar(Vector3(12.0, 11.0, 12.0),
					Vector3(0.0, 1.4, 0.0))
		"parede":
			_cam.size = 4.4
			_apontar(Vector3(15.0, 1.9, 0.6),
					Vector3(2.3, 1.6, 0.6))
		"arco":
			_cam.size = 4.6
			_apontar(Vector3(4.2, 3.4, 8.6),
					Vector3(0.0, 1.65, 2.1))
		"escala":
			_cam.size = 8.8
			_apontar(Vector3(6.5, 5.5, 12.0),
					Vector3(0.0, 1.3, 0.6))
		"contorno":
			_cam.size = 6.4
			_apontar(Vector3(0.0, 2.0, 15.0),
					Vector3(0.0, 1.85, 0.0))
		"contorno_lateral":
			_cam.size = 6.8
			_apontar(Vector3(15.0, 2.0, 0.0),
					Vector3(0.0, 1.85, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)


func _contorno(ativo: bool) -> void:
	# Silhueta da peca unica: so a estrutura rochosa,
	# sem textura, para julgar o formato da referencia.
	for nome in partes:
		(partes[nome] as MeshInstance3D).visible = \
				not ativo or nome == "EstruturaRochosa"
	if ativo:
		_ambiente.background_color = Color(0.92, 0.94, 0.96)
		(partes["EstruturaRochosa"] as MeshInstance3D) \
				.material_override = Caverna.material_contorno()


func _desvanecer(ativo: bool) -> void:
	# Proposta de producao: a peca rochosa desvanece com
	# o Nino dentro, como a Cabana/templo. Na vista de
	# contorno manda a silhueta, nao se mexe no material.
	if not (partes["ArcoEntrada"] as MeshInstance3D).visible:
		return
	var mi := partes["EstruturaRochosa"] as MeshInstance3D
	mi.material_override = Caverna.material_desvanecido() \
			if ativo else Caverna.material_opaco()


func _noite(ativo: bool) -> void:
	if ativo:
		_ambiente.background_color = Color(0.05, 0.08, 0.16)
		_ambiente.ambient_light_color = Color(0.30, 0.38, 0.58)
		_ambiente.ambient_light_energy = 0.78
		_sol.light_energy = 0.38
		_sol.light_color = Color(0.65, 0.75, 1.0)
		_luz_interior.light_energy = 0.90
	else:
		_ambiente.background_color = Color(0.62, 0.78, 0.88)
		_ambiente.ambient_light_color = Color(0.75, 0.82, 0.90)
		_ambiente.ambient_light_energy = 0.78
		_sol.light_energy = 1.05
		_sol.light_color = Color.WHITE
		_luz_interior.light_energy = 0.30


func _cotas(frente: bool) -> Node3D:
	var grupo := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.22, 0.34)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if frente:
		var z := 3.05
		_linha(grupo, mat, Vector3(-2.30, 0.02, z),
				Vector3(2.30, 0.02, z))
		_rotulo(grupo, "4,60 m", Vector3(0.0, 0.32, z))
		_linha(grupo, mat, Vector3(1.45, 0.0, z),
				Vector3(1.45, 2.90, z))
		_rotulo(grupo, "2,90 m", Vector3(1.45, 3.14, z))
		_linha(grupo, mat, Vector3(2.75, 0.0, z),
				Vector3(2.75, 3.80, z))
		_rotulo(grupo, "3,80 m", Vector3(2.75, 4.04, z))
	else:
		var x := 3.05
		_linha(grupo, mat, Vector3(x, 0.18, -2.40),
				Vector3(x, 0.18, 2.40))
		_rotulo(grupo, "4,80 m", Vector3(x, 0.48, 0.0))
		_linha(grupo, mat, Vector3(x, 0.95, -2.10),
				Vector3(x, 0.95, 2.10))
		_rotulo(grupo, "4,20 m", Vector3(x, 1.25, 0.0))
		_linha(grupo, mat, Vector3(x, 0.0, 2.75),
				Vector3(x, 3.80, 2.75))
		_rotulo(grupo, "3,80 m", Vector3(x, 4.04, 2.75))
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
