extends Node3D
## Urso da caverna GLB -- cena de laboratorio
## (2026-12-14). Criatura da folha do Marcelo
## (390343_12_igvk.png): modelado no Blender por
## script (tools/modelar_urso_blender.py), exportado
## em GLB e importado aqui, com a textura das
## amostras por cima em triplanar continuo
## (urso_glb_continua.gdshader, destino na UV2).
## Partes individuais com pivo proprio (Torso raiz >
## Cabeca > Focinho, pernas e Cauda filhos do Torso)
## permitem as poses de previa sem esqueleto:
## quadrupede (folha: 1,75 m x 2,40 m), bipede
## (2,85 m, ombros 1,55 m), idle (respiracao) e
## andar (passo diagonal), so pose -- sem IA,
## combate ou comportamento. Vistas: iso/frente/
## lateral/tras/partes (explodido com rotulos)/
## quadrupede (perfil com cotas)/bipede/escala
## (quadrupede + Nino 2,59 m + bipede)/caverna
## (urso a entrada da caverna de producao)/idle/
## andar. Producao intacta; comportamento e
## aplicacao no jogo base pendentes de aprovacao.

const GLB := "res://laboratorio_visual/ilha/urso_glb/" \
		+ "urso.glb"
const ATLAS := "res://materiais/texturas/urso_atlas.png"
const SHADER := "res://laboratorio_visual/shaders/" \
		+ "urso_glb_continua.gdshader"
const NinoVisual := preload("res://scripts/nino_visual.gd")
const CavernaProducao := preload(
		"res://scripts/abrigo_caverna.gd")

var malhas_urso: Array[MeshInstance3D] = []
var partes: Dictionary = {}
var _urso: Node3D
var _urso2: Node3D
var _partes2: Dictionary = {}
var _repouso: Dictionary = {}
var _repouso2: Dictionary = {}
var _nino: Node3D
var _caverna: Node3D
var _rotulos: Node3D
var _cam: Camera3D
var _animacao := ""
var _tempo := 0.0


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

	# Base de maquete: relva sobre terra, topo em y=0
	# (as patas do urso assentam em y=0).
	_caixa(Vector3(26.0, 0.35, 18.0),
			Vector3(0.0, -0.175, 0.0),
			Color(0.24, 0.44, 0.20))
	_caixa(Vector3(26.4, 0.55, 18.4),
			Vector3(0.0, -0.62, 0.0),
			Color(0.42, 0.30, 0.18))

	_urso = _instanciar_urso()
	partes = _recolher_partes(_urso)
	_repouso = _guardar_repouso(partes)
	_urso2 = _instanciar_urso()
	_partes2 = _recolher_partes(_urso2)
	_repouso2 = _guardar_repouso(_partes2)
	_urso2.visible = false

	_nino = _criar_nino()
	_nino.visible = false

	_caverna = Node3D.new()
	_caverna.position = Vector3(-0.6, 0.0, -1.4)
	add_child(_caverna)
	CavernaProducao.construir(_caverna)
	_caverna.visible = false

	_rotulos = Node3D.new()
	add_child(_rotulos)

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


func _instanciar_urso() -> Node3D:
	var urso := (load(GLB) as PackedScene) \
			.instantiate() as Node3D
	add_child(urso)
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	mat.set_shader_parameter("atlas", load(ATLAS))
	var malhas: Array = []
	_recolher_malhas(urso, malhas)
	for mi in malhas:
		(mi as MeshInstance3D).material_override = mat
	if malhas_urso.is_empty():
		for mi in malhas:
			malhas_urso.append(mi)
	return urso


func _recolher_malhas(no: Node, lista: Array) -> void:
	if no is MeshInstance3D:
		lista.append(no)
	for filho in no.get_children():
		_recolher_malhas(filho, lista)


func _recolher_partes(urso: Node3D) -> Dictionary:
	var mapa := {}
	var pilha: Array[Node] = [urso]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is MeshInstance3D:
			mapa[no.name] = no
		for filho in no.get_children():
			pilha.append(filho)
	return mapa


func _guardar_repouso(mapa: Dictionary) -> Dictionary:
	var repouso := {}
	for nome in mapa:
		var no := mapa[nome] as Node3D
		repouso[nome] = {
			"posicao": no.position,
			"rotacao": no.rotation,
			"escala": no.scale,
		}
	return repouso


func _repor(mapa: Dictionary, repouso: Dictionary) -> void:
	for nome in mapa:
		var no := mapa[nome] as Node3D
		no.position = repouso[nome]["posicao"]
		no.rotation = repouso[nome]["rotacao"]
		no.scale = repouso[nome]["escala"]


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


func aabb_urso(urso: Node3D) -> AABB:
	var malhas: Array = []
	_recolher_malhas(urso, malhas)
	var caixa := AABB()
	var primeira := true
	for mi in malhas:
		var m := mi as MeshInstance3D
		var global := m.global_transform * m.get_aabb()
		caixa = global if primeira else caixa.merge(global)
		primeira = false
	return caixa


func altura_minima_urso(urso: Node3D) -> float:
	# Vertices reais: o AABB rodado usa cantos vazios
	# da caixa e inventa penetracao no chao.
	var malhas: Array = []
	_recolher_malhas(urso, malhas)
	var minima := INF
	for mi in malhas:
		var m := mi as MeshInstance3D
		for sup in range(m.mesh.get_surface_count()):
			var verts: PackedVector3Array = \
					m.mesh.surface_get_arrays(sup)[
					Mesh.ARRAY_VERTEX]
			for v in verts:
				minima = minf(minima,
						(m.global_transform * v).y)
	return minima


func _assentar(urso: Node3D) -> void:
	# Poe a parte mais baixa da pose em y=0.
	urso.position.y -= aabb_urso(urso).position.y


func pose_quadrupede(mapa: Dictionary,
		repouso: Dictionary) -> void:
	_repor(mapa, repouso)


func pose_bipede(urso: Node3D, mapa: Dictionary,
		repouso: Dictionary) -> void:
	# Postura bipede da folha (2,85 m, ombros 1,55 m):
	# torso roda no pivo do quadril, cabeca compensa
	# para olhar em frente, patas dianteiras viram
	# bracos pendurados ao lado do tronco e as
	# traseiras ficam plantadas (transform global de
	# repouso, quadril sobe com as pernas esticadas).
	_repor(mapa, repouso)
	urso.position.y = 0.0
	var traseira_esq := mapa["PernaTraseiraEsq"] as Node3D
	var traseira_dir := mapa["PernaTraseiraDir"] as Node3D
	var pos_esq := traseira_esq.global_position
	var pos_dir := traseira_dir.global_position
	var torso := mapa["Torso"] as Node3D
	torso.rotation.x = deg_to_rad(-74.0)
	torso.position.y += 0.20
	(mapa["Cabeca"] as Node3D).rotation.x = \
			deg_to_rad(68.0)
	(mapa["Focinho"] as Node3D).rotation.x = \
			deg_to_rad(6.0)
	for nome in ["PernaDianteiraEsq", "PernaDianteiraDir"]:
		var braco := mapa[nome] as Node3D
		braco.rotation.x = deg_to_rad(42.0)
		braco.position.x = signf(braco.position.x) * 0.56
		braco.rotation.z = \
				-signf(braco.position.x) * deg_to_rad(6.0)
	(mapa["Cauda"] as Node3D).rotation.x = \
			deg_to_rad(50.0)
	traseira_esq.global_position = pos_esq \
			+ Vector3(0.0, 0.0, -0.06)
	traseira_dir.global_position = pos_dir \
			+ Vector3(0.0, 0.0, -0.06)
	traseira_esq.global_rotation = Vector3(
			deg_to_rad(4.0), 0.0, 0.0)
	traseira_dir.global_rotation = Vector3(
			deg_to_rad(4.0), 0.0, 0.0)
	_assentar(urso)


func pose_idle(mapa: Dictionary, repouso: Dictionary,
		t: float) -> void:
	# Previa idle: respiracao lenta no torso, cabeca
	# a balancar de leve e cauda a abanar devagar.
	_repor(mapa, repouso)
	var ciclo := sin(t * TAU * 0.25)
	var torso := mapa["Torso"] as Node3D
	# Respirar so em largura/profundidade: escalar Y
	# da raiz afundava ou levantava as quatro patas.
	torso.scale = Vector3(1.0 + ciclo * 0.015, 1.0,
			1.0 + ciclo * 0.015)
	(mapa["Cabeca"] as Node3D).rotation.x = \
			ciclo * 0.05
	(mapa["Cauda"] as Node3D).rotation.z = \
			sin(t * TAU * 0.5) * 0.18


func pose_andar(mapa: Dictionary, repouso: Dictionary,
		t: float) -> void:
	# Previa andar: passo diagonal (dianteira esq +
	# traseira dir contra dianteira dir + traseira
	# esq), balanco do torso e da cabeca.
	_repor(mapa, repouso)
	var fase := t * TAU * 0.9
	var balanco := sin(fase) * 0.34
	(mapa["PernaDianteiraEsq"] as Node3D).rotation.x = \
			balanco
	(mapa["PernaTraseiraDir"] as Node3D).rotation.x = \
			balanco
	(mapa["PernaDianteiraDir"] as Node3D).rotation.x = \
			-balanco
	(mapa["PernaTraseiraEsq"] as Node3D).rotation.x = \
			-balanco
	var torso := mapa["Torso"] as Node3D
	torso.position.y += absf(sin(fase)) * 0.080
	torso.rotation.z = sin(fase) * 0.04
	(mapa["Cabeca"] as Node3D).rotation.x = \
			sin(fase * 2.0) * 0.06
	(mapa["Cauda"] as Node3D).rotation.z = \
			sin(fase) * 0.20


func _process(delta: float) -> void:
	if _animacao == "":
		return
	_tempo += delta
	if _animacao == "idle":
		pose_idle(partes, _repouso, _tempo)
	elif _animacao == "andar":
		pose_andar(partes, _repouso, _tempo)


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


func _explodir_partes() -> void:
	pose_quadrupede(partes, _repouso)
	var afastar := {
		"Cabeca": Vector3(0.0, 0.55, 0.75),
		"Focinho": Vector3(0.0, 0.22, 0.95),
		"PernaDianteiraEsq": Vector3(-0.75, -0.05, 0.40),
		"PernaDianteiraDir": Vector3(0.75, -0.05, 0.40),
		"PernaTraseiraEsq": Vector3(-0.75, -0.05, -0.40),
		"PernaTraseiraDir": Vector3(0.75, -0.05, -0.40),
		"Cauda": Vector3(0.0, 0.45, -0.85),
	}
	for nome in afastar:
		(partes[nome] as Node3D).position += afastar[nome]
	var nomes := {
		"Torso": "02 Torso e dorso",
		"Cabeca": "01 Cabeca e orelhas",
		"Focinho": "05 Focinho",
		"PernaDianteiraEsq": "03 Patas dianteiras",
		"PernaTraseiraDir": "04 Patas traseiras",
		"Cauda": "05 Cauda curta",
	}
	var alturas := {
		"Torso": 1.90, "Cabeca": 1.15, "Focinho": 0.70,
		"PernaDianteiraEsq": 1.55,
		"PernaTraseiraDir": 1.55, "Cauda": 0.85,
	}
	for nome in nomes:
		var no := partes[nome] as Node3D
		_rotulo(nomes[nome], no.global_position
				+ Vector3(0, alturas[nome], 0))


func vista(nome: String) -> void:
	_animacao = ""
	_limpar_rotulos()
	_urso.visible = true
	_urso.position = Vector3.ZERO
	_urso.rotation = Vector3.ZERO
	_urso2.visible = false
	_nino.visible = false
	_caverna.visible = false
	pose_quadrupede(partes, _repouso)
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
		"partes":
			_explodir_partes()
			_cam.size = 7.2
			_apontar(Vector3(7.0, 6.0, 8.0),
					Vector3(0.0, 0.9, 0.0))
		"quadrupede":
			_rotulo("Altura 1,75 m",
					Vector3(0.0, 2.15, 0.9))
			_rotulo("Comprimento 2,40 m",
					Vector3(0.0, 0.25, -1.5))
			_cam.size = 4.4
			_apontar(Vector3(10.0, 1.6, 0.0),
					Vector3(0.0, 0.9, 0.0))
		"bipede":
			pose_bipede(_urso, partes, _repouso)
			_rotulo("Bipede 2,85 m",
					Vector3(0.0, 3.25, 0.0))
			_cam.size = 5.4
			_apontar(Vector3(5.5, 4.5, 8.0),
					Vector3(0.0, 1.35, 0.0))
		"escala":
			_urso.position = Vector3(-3.5, 0.0, 0.0)
			_urso.rotation.y = 0.9
			_nino.visible = true
			_nino.position = Vector3(0.0, 0.0, 0.3)
			_nino.rotation.y = 0.5
			_urso2.visible = true
			_urso2.position = Vector3(3.5, 0.0, 0.0)
			_urso2.rotation.y = 0.5
			pose_bipede(_urso2, _partes2, _repouso2)
			_rotulo("Quadrupede 1,75 m",
					Vector3(-3.5, 2.25, 0.0))
			_rotulo("Nino 2,59 m",
					Vector3(0.0, 3.05, 0.3))
			_rotulo("Bipede 2,85 m",
					Vector3(3.5, 3.35, 0.0))
			_cam.size = 8.8
			_apontar(Vector3(7.0, 6.5, 10.0),
					Vector3(0.0, 1.2, 0.0))
		"caverna":
			_caverna.visible = true
			_urso.position = Vector3(1.5, 0.0, 2.9)
			_urso.rotation.y = 0.7
			_cam.size = 9.4
			_apontar(Vector3(9.0, 8.5, 11.0),
					Vector3(0.0, 1.3, 0.0))
		"idle":
			_animacao = "idle"
			_tempo = 0.6
			pose_idle(partes, _repouso, _tempo)
			_cam.size = 4.6
			_apontar(Vector3(6.0, 5.5, 7.0),
					Vector3(0.0, 0.85, 0.0))
		"andar":
			_animacao = "andar"
			_tempo = 0.18
			pose_andar(partes, _repouso, _tempo)
			_cam.size = 4.8
			_apontar(Vector3(7.0, 4.5, 6.0),
					Vector3(0.0, 0.85, 0.0))
		"cabeca":
			_cam.size = 2.2
			_apontar(Vector3(3.2, 2.5, 4.2),
					Vector3(0.0, 1.22, 0.95))
		"pernas":
			_cam.size = 3.0
			_apontar(Vector3(4.2, 2.2, 4.8),
					Vector3(0.0, 0.45, 0.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)
