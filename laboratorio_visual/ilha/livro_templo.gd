extends Node3D
## Laboratório — Livro da Luz, animação de pegar e puzzle das tochas.
##
## Protótipo APENAS de laboratório: instancia a produção real
## (main.tscn como "Ilha", setor integrado com offset +46 X) e
## acrescenta por cima, sem tocar em nenhum ficheiro de produção:
## - livro low-poly a flutuar/rodar sobre o altar global (49, 2),
## - prompt de interação por Area3D + ação existente "interagir",
## - sequência de coleta com Tween (braços do Nino levantados,
##   voo do livro, capa e páginas a abrir/virar, partículas
##   douradas GPUParticles3D, feixe de luz, toast e ícone no arco),
## - habilidade da Luz (botão circular no arco / tecla L) que
##   revela pegadas e símbolos escondidos,
## - um puzzle de observação: acender Sol -> Lua -> Estrela para
##   dissolver a barreira de luz da entrada da caverna.
##
## Escolha registada: o Marcelo aprovou o livro que desbloqueia
## uma habilidade, mas não escolheu qual; o protótipo usa por
## omissão o Livro da Luz. Vento/Salto continuam possíveis.
##
## Estado do puzzle em enum de código (não AnimationNodeStateMachine:
## essa máquina é para estados de animação, não para lógica de jogo
## guardável/testável). A AnimationTree de produção continua dona
## das pernas/tronco; os braços já são do código e aqui são
## conduzidos por Tween durante a coleta, com a física da Ilha
## pausada só no laboratório para o _animate não lutar com a pose.

signal etapa_coleta(nome: String)

enum Estado {
	LIVRO_DISPONIVEL,
	COLETA,
	HABILIDADE_DESBLOQUEADA,
	PUZZLE_ATIVO,
	PUZZLE_RESOLVIDO,
}

const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")

const ALTAR := Vector3(49.0, 1.0, 2.0)
const LIVRO_BASE_Y := 2.48
const INICIO_NINO := Vector3(49.0, 1.0, 4.6)
const TOCHAS: Array = [
	{"nome": "Sol", "pos": Vector3(47.7, 1.0, 0.7)},
	{"nome": "Lua", "pos": Vector3(50.3, 1.0, 0.7)},
	{"nome": "Estrela", "pos": Vector3(48.25, 1.0, -1.25)},
]

# Paleta do projeto (17 cores / derivados já usados no HUD e setor).
const COR_CAPA := Color(0.10, 0.32, 0.42)
const COR_CAPA_ESCURA := Color(0.06, 0.20, 0.28)
const COR_PAGINA := Color(1.0, 0.97, 0.88)
const COR_AREIA := Color(0.93, 0.86, 0.68)
const COR_DOURADO := Color(1.0, 0.78, 0.28)
const COR_MADEIRA := Color(0.42, 0.28, 0.14)
const COR_MADEIRA_ESCURA := Color(0.25, 0.18, 0.12)
const COR_ROCHA := Color(0.45, 0.47, 0.52)
const COR_LARANJA := Color(1.0, 0.48, 0.12)
const COR_CREME := Color(1.0, 0.97, 0.88)

var _ilha: Node3D
var _nino: CharacterBody3D
var _recursos: Node
var _canvas: CanvasLayer
var _estado: Estado = Estado.LIVRO_DISPONIVEL
var _habilidade := false
var _luz_ativa := false
var _passo_puzzle := 0
var _desbloqueios := 0
var _sequencia_ativa := false
var _tempo := 0.0

var _livro: Node3D
var _capa_pivo: Node3D
var _paginas: Array[Node3D] = []
var _halo_mat: StandardMaterial3D
var _luz_livro: OmniLight3D
var _particulas: GPUParticles3D
var _feixe: MeshInstance3D
var _feixe_vertical: MeshInstance3D
var _feixe_mat: StandardMaterial3D

var _pegadas: Node3D
var _pegada_mats: Array[StandardMaterial3D] = []
var _simbolos: Array[Node3D] = []
var _chamas: Array[Node3D] = []
var _chamas_internas: Array[MeshInstance3D] = []
var _tocha_acesa: Array[bool] = [false, false, false]
var _barreira: MeshInstance3D
var _barreira_mat: StandardMaterial3D
var _barreira_colisao: CollisionShape3D
var _pilar_recompensa: MeshInstance3D

var _area_livro_dentro := false
var _area_tocha_dentro: Array[bool] = [false, false, false]
var _alvo_tipo := ""
var _alvo_indice := -1
var _prompt: Button
var _botao_luz: BotaoCircular


func _ready() -> void:
	_ilha = $Ilha as Node3D
	_nino = _ilha.get_node("Nino") as CharacterBody3D
	_recursos = _ilha.get_node_or_null("Recursos")
	_canvas = _ilha.get_node("CanvasLayer") as CanvasLayer
	var ciclo := _ilha.get_node_or_null("CicloDiaNoite")
	if ciclo != null and ciclo.has_method("set_time_of_day"):
		ciclo.call("set_time_of_day", 10.0)
	_preparar_nino_lab()
	_construir_livro()
	_construir_pegadas()
	_construir_tochas()
	_construir_barreira()
	_construir_areas()
	_construir_ui()
	_rotulo_lab()
	print("livro_templo: laboratório pronto — Livro da Luz sobre o altar (49, 2), puzzle Sol/Lua/Estrela, produção intacta")


# ---------- preparação do laboratório ----------

func _preparar_nino_lab() -> void:
	# O laboratório começa junto ao altar, já de pé, para o Marcelo
	# ver o protótipo sem atravessar a ilha. Em produção isto NÃO
	# se faz assim: o plano pede uma API pública no Nino para
	# bloquear movimento/levantar os braços (ver nota do laboratório).
	var camara := _ilha.get_node("Camera3D") as Camera3D
	var offset_camara := camara.position - _nino.position
	_nino.position = INICIO_NINO
	_nino.rotation = Vector3(0.0, PI, 0.0) # virado a norte, para o altar
	_nino.velocity = Vector3.ZERO
	_nino.set("_intro_lying", false)
	_nino.set("_waking", false)
	_nino.set("_sleeping", false)
	_nino.set("_going_to_bed", false)
	_nino.set("_lie_amount", 0.0)
	_nino.set("move_direction", Vector3.ZERO)
	for nome in ["CorpoGrupo", "CabecaGrupo", "PernaEsquerda", "PernaDireita", "BracoEsquerdo", "BracoDireito"]:
		var parte := _nino.get_node_or_null(nome) as Node3D
		if parte != null:
			parte.rotation = Vector3.ZERO
	var colisao := _nino.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if colisao != null:
		colisao.disabled = false
	camara.position = _nino.position + offset_camara
	camara.look_at(_nino.position, Vector3.UP)


func _rotulo_lab() -> void:
	var l := Label3D.new()
	l.name = "RotuloLaboratorioLivro"
	l.text = "Laboratório — Livro da Luz"
	l.font_size = 56
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = COR_CREME
	l.outline_size = 12
	l.outline_modulate = Color(0.16, 0.12, 0.08, 1.0)
	l.position = Vector3(49.0, 4.55, 2.0)
	add_child(l)


# ---------- materiais e malhas simples ----------

func _mat(cor: Color, emissao: float = 0.0, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := cor
	c.a = alfa
	m.albedo_color = c
	m.roughness = 0.55
	if alfa < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	return m


func _caixa(pai: Node3D, nome: String, tamanho: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


func _esfera(pai: Node3D, nome: String, raio: float, pos: Vector3, mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 20
	mesh.rings = 12
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node3D, nome: String, raio_topo: float, raio_base: float, altura: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = 20
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


# ---------- livro ----------

func _construir_livro() -> void:
	_livro = Node3D.new()
	_livro.name = "LivroDaLuz"
	_livro.position = Vector3(ALTAR.x, LIVRO_BASE_Y, ALTAR.z)
	_livro.rotation.y = 0.4
	_livro.scale = Vector3.ONE * 1.15
	add_child(_livro)

	var mat_capa := _mat(COR_CAPA, 0.08)
	var mat_capa_escura := _mat(COR_CAPA_ESCURA, 0.05)
	var mat_pagina := _mat(COR_PAGINA)
	var mat_dourado := _mat(COR_DOURADO, 0.85)

	# Capa inferior + bloco de páginas + lombada. O livro deita-se
	# quase horizontal sobre o altar; a lombada fica no eixo Z em
	# x=-0,36 e a capa superior abre rodando em Z.
	_caixa(_livro, "CapaInferior", Vector3(0.72, 0.05, 0.52), Vector3(0.0, -0.055, 0.0), mat_capa_escura)
	_caixa(_livro, "BlocoPaginas", Vector3(0.64, 0.075, 0.45), Vector3(0.025, 0.0, 0.0), mat_pagina)
	_caixa(_livro, "Lombada", Vector3(0.09, 0.15, 0.54), Vector3(-0.36, 0.0, 0.0), mat_dourado)
	_caixa(_livro, "FechoDourado", Vector3(0.07, 0.035, 0.16), Vector3(0.36, 0.045, 0.0), mat_dourado)

	# Páginas soltas que viram sozinhas durante a coleta.
	for i in range(3):
		var pivo := Node3D.new()
		pivo.name = "PaginaPivo%d" % i
		pivo.position = Vector3(-0.30, 0.042 + float(i) * 0.012, 0.0)
		_livro.add_child(pivo)
		_caixa(pivo, "Pagina", Vector3(0.58, 0.012, 0.42), Vector3(0.29, 0.0, 0.0), mat_pagina)
		# Linhas/runas douradas simples na página (sem texto inventado).
		_caixa(pivo, "RunaPagina", Vector3(0.30, 0.016, 0.035), Vector3(0.29, 0.008, -0.10), mat_dourado)
		_caixa(pivo, "RunaPagina2", Vector3(0.22, 0.016, 0.035), Vector3(0.29, 0.008, 0.02), mat_dourado)
		_paginas.append(pivo)

	# Capa superior com pivô na lombada.
	_capa_pivo = Node3D.new()
	_capa_pivo.name = "CapaSuperiorPivo"
	_capa_pivo.position = Vector3(-0.36, 0.075, 0.0)
	_livro.add_child(_capa_pivo)
	_caixa(_capa_pivo, "CapaSuperior", Vector3(0.72, 0.05, 0.52), Vector3(0.36, 0.0, 0.0), mat_capa)
	_cilindro(_capa_pivo, "EmblemaSol", 0.13, 0.13, 0.025, Vector3(0.36, 0.04, 0.0), mat_dourado)
	_esfera(_capa_pivo, "EmblemaCentro", 0.055, Vector3(0.36, 0.065, 0.0), _mat(COR_CREME, 1.2), Vector3(1.0, 0.45, 1.0))

	# Halo suave + uma única luz local sem sombra. O brilho principal
	# vem da emissão (barato no Mobile); a luz só aquece o altar.
	_halo_mat = _mat(COR_DOURADO, 1.1, 0.11)
	var halo := _esfera(_livro, "HaloLuz", 0.50, Vector3.ZERO, _halo_mat, Vector3(1.15, 0.55, 0.9))
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz_livro = OmniLight3D.new()
	_luz_livro.name = "LuzLivro"
	_luz_livro.light_color = COR_DOURADO
	_luz_livro.light_energy = 0.55
	_luz_livro.omni_range = 3.2
	_luz_livro.shadow_enabled = false
	_luz_livro.position = Vector3(0.0, 0.25, 0.0)
	_livro.add_child(_luz_livro)

	# Partículas douradas da abertura/feixe: GPUParticles3D pequeno
	# (42), uma só explosão de cada vez — ver pesquisa na nota.
	_particulas = GPUParticles3D.new()
	_particulas.name = "ParticulasDouradas"
	_particulas.amount = 56
	_particulas.lifetime = 1.35
	_particulas.one_shot = true
	_particulas.explosiveness = 0.85
	_particulas.local_coords = false
	_particulas.emitting = false
	var processo := ParticleProcessMaterial.new()
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	processo.emission_sphere_radius = 0.24
	processo.direction = Vector3(0.0, 1.0, 0.0)
	processo.spread = 38.0
	processo.gravity = Vector3(0.0, 0.35, 0.0)
	processo.initial_velocity_min = 0.75
	processo.initial_velocity_max = 1.35
	processo.damping_min = 0.35
	processo.damping_max = 0.65
	processo.scale_min = 0.65
	processo.scale_max = 1.25
	processo.color = Color(1.0, 0.82, 0.35, 0.95)
	_particulas.process_material = processo
	var particula_mesh := SphereMesh.new()
	particula_mesh.radius = 0.05
	particula_mesh.height = 0.10
	particula_mesh.radial_segments = 8
	particula_mesh.rings = 6
	particula_mesh.material = _mat(COR_DOURADO, 2.2)
	_particulas.draw_pass_1 = particula_mesh
	_particulas.position = Vector3(0.0, 0.12, 0.0)
	_livro.add_child(_particulas)

	# Feixe livro -> Nino (cilindro de altura 1, escalado na coleta).
	_feixe_mat = _mat(Color(1.0, 0.66, 0.10), 2.6, 0.0)
	_feixe = MeshInstance3D.new()
	_feixe.name = "FeixeLuz"
	var feixe_mesh := CylinderMesh.new()
	feixe_mesh.top_radius = 0.22
	feixe_mesh.bottom_radius = 0.38
	feixe_mesh.height = 1.0
	feixe_mesh.radial_segments = 18
	_feixe.mesh = feixe_mesh
	_feixe.material_override = _feixe_mat
	_feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe.visible = false
	add_child(_feixe)
	# Pilar vertical do mesmo feixe: sobe do livro e le-se na camara
	# isometrica mesmo quando o troco inclinado fica atras do Nino.
	_feixe_vertical = MeshInstance3D.new()
	_feixe_vertical.name = "FeixeLuzVertical"
	var pilar_mesh := CylinderMesh.new()
	pilar_mesh.top_radius = 0.17
	pilar_mesh.bottom_radius = 0.30
	pilar_mesh.height = 1.0
	pilar_mesh.radial_segments = 18
	_feixe_vertical.mesh = pilar_mesh
	_feixe_vertical.material_override = _feixe_mat
	_feixe_vertical.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe_vertical.visible = false
	add_child(_feixe_vertical)


# ---------- pegadas e símbolos escondidos ----------

func _construir_pegadas() -> void:
	_pegadas = Node3D.new()
	_pegadas.name = "PegadasLuz"
	_pegadas.visible = false
	add_child(_pegadas)
	# Percurso que ensina a ordem sem texto: altar -> Sol -> Lua ->
	# Estrela -> entrada da caverna. As pegadas só aparecem com a Luz.
	var pontos: Array[Vector3] = [
		Vector3(49.0, 1.03, 3.15),
		Vector3(48.15, 1.03, 2.15),
		Vector3(47.7, 1.03, 1.25),
		Vector3(48.75, 1.03, 1.15),
		Vector3(49.85, 1.03, 1.15),
		Vector3(50.3, 1.03, 1.25),
		Vector3(49.55, 1.03, 0.15),
		Vector3(48.65, 1.03, -0.55),
		Vector3(48.25, 1.03, -0.75),
		Vector3(48.85, 1.03, -1.35),
		Vector3(49.0, 1.03, -1.65),
	]
	var indice := 0
	for s in range(pontos.size() - 1):
		var a := pontos[s]
		var b := pontos[s + 1]
		var passos := maxi(1, int(round(a.distance_to(b) / 0.52)))
		for p in range(passos):
			var t := float(p) / float(passos)
			var pos := a.lerp(b, t)
			var dir := (b - a).normalized()
			var lado := Vector3(-dir.z, 0.0, dir.x) * (0.16 if indice % 2 == 0 else -0.16)
			var mat := _mat(Color(1.0, 0.62, 0.08), 1.9, 0.0)
			var pegada := _esfera(_pegadas, "Pegada%d" % indice, 0.145, pos + lado, mat, Vector3(0.95, 0.12, 1.80))
			pegada.rotation.y = atan2(dir.x, dir.z)
			pegada.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_pegada_mats.append(mat)
			indice += 1


func _construir_simbolo(indice: int, pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Simbolo%s" % String(TOCHAS[indice]["nome"])
	raiz.position = pos + Vector3(0.0, 1.80, 0.0)
	raiz.visible = false
	add_child(raiz)
	var dourado := _mat(COR_DOURADO, 1.25)
	var creme := _mat(COR_CREME, 0.9)
	if indice == 0:
		# Sol: disco + raios curtos.
		_esfera(raiz, "SolDisco", 0.17, Vector3.ZERO, dourado, Vector3(1.0, 1.0, 0.35))
		for i in range(8):
			var a := TAU * float(i) / 8.0
			var raio := _caixa(raiz, "SolRaio%d" % i, Vector3(0.055, 0.17, 0.045), Vector3(cos(a) * 0.27, sin(a) * 0.27, 0.0), dourado)
			raio.rotation.z = a - PI * 0.5
	elif indice == 1:
		# Lua: crescente por sobreposição de duas esferas achatadas.
		_esfera(raiz, "LuaCheia", 0.22, Vector3.ZERO, creme, Vector3(0.82, 1.12, 0.32))
		_esfera(raiz, "LuaSombra", 0.20, Vector3(0.11, 0.035, 0.035), _mat(COR_CAPA_ESCURA, 0.15), Vector3(0.82, 1.12, 0.34))
	else:
		# Estrela: diamante vertical + cruz curta.
		_esfera(raiz, "EstrelaCentro", 0.20, Vector3.ZERO, dourado, Vector3(0.72, 1.35, 0.32))
		_caixa(raiz, "EstrelaHorizontal", Vector3(0.46, 0.075, 0.05), Vector3.ZERO, dourado)
		_caixa(raiz, "EstrelaVertical", Vector3(0.075, 0.58, 0.05), Vector3.ZERO, dourado)
	return raiz


# ---------- tochas do puzzle e barreira ----------

func _construir_tochas() -> void:
	var mat_rocha := _mat(COR_ROCHA)
	var mat_madeira := _mat(COR_MADEIRA_ESCURA)
	var mat_taca := _mat(COR_MADEIRA)
	for i in range(TOCHAS.size()):
		var pos: Vector3 = TOCHAS[i]["pos"]
		var raiz := Node3D.new()
		raiz.name = "TochaPuzzle%s" % String(TOCHAS[i]["nome"])
		raiz.position = pos
		add_child(raiz)
		_cilindro(raiz, "BasePedra", 0.26, 0.36, 0.42, Vector3(0.0, 0.21, 0.0), mat_rocha)
		_cilindro(raiz, "Poste", 0.09, 0.11, 0.62, Vector3(0.0, 0.70, 0.0), mat_madeira)
		_cilindro(raiz, "Taca", 0.24, 0.13, 0.22, Vector3(0.0, 1.08, 0.0), mat_taca)
		_caixa(raiz, "LenhaA", Vector3(0.34, 0.07, 0.09), Vector3(0.0, 1.20, 0.0), mat_madeira, Vector3(0.0, 0.5, 0.0))
		_caixa(raiz, "LenhaB", Vector3(0.34, 0.07, 0.09), Vector3(0.0, 1.23, 0.0), mat_madeira, Vector3(0.0, -0.6, 0.0))
		# Anel de runa no chão: só acende com a habilidade.
		var anel_mat := _mat(COR_DOURADO, 0.9, 0.20)
		var anel := _cilindro(raiz, "AnelRuna", 0.43, 0.43, 0.025, Vector3(0.0, 0.035, 0.0), anel_mat)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.set_meta("anel_mat", anel_mat)
		# Chama (escondida até acertar na ordem).
		var chama := Node3D.new()
		chama.name = "Chama"
		chama.position = Vector3(0.0, 1.38, 0.0)
		chama.scale = Vector3.ONE * 0.01
		chama.visible = false
		raiz.add_child(chama)
		_esfera(chama, "ChamaExterior", 0.20, Vector3.ZERO, _mat(COR_LARANJA, 1.9, 0.92), Vector3(0.82, 1.45, 0.82))
		var interna := _esfera(chama, "ChamaInterior", 0.115, Vector3(0.0, 0.05, 0.0), _mat(COR_DOURADO, 2.4), Vector3(0.78, 1.5, 0.78))
		_chamas.append(chama)
		_chamas_internas.append(interna)
		_simbolos.append(_construir_simbolo(i, pos))


func _construir_barreira() -> void:
	_barreira_mat = _mat(COR_DOURADO, 1.15, 0.27)
	_barreira = _caixa(self, "BarreiraLuzCaverna", Vector3(1.05, 2.15, 0.08), Vector3(49.0, 2.05, -1.82), _barreira_mat)
	_barreira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(3):
		var runa := _caixa(_barreira, "RunaBarreira%d" % i, Vector3(0.16, 0.16, 0.03), Vector3(0.0, -0.62 + float(i) * 0.62, 0.065), _mat(COR_CREME, 1.5, 0.85))
		runa.rotation.z = PI * 0.25
		runa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var corpo := StaticBody3D.new()
	corpo.name = "ColisorBarreiraLuz"
	corpo.position = Vector3(49.0, 2.05, -1.82)
	add_child(corpo)
	_barreira_colisao = CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.05, 2.15, 0.12)
	_barreira_colisao.shape = forma
	corpo.add_child(_barreira_colisao)
	# Pilar de recompensa na boca da caverna, só após resolver.
	var pilar_mat := _mat(COR_DOURADO, 1.5, 0.0)
	_pilar_recompensa = _cilindro(self, "PilarRecompensa", 0.22, 0.38, 3.0, Vector3(49.0, 2.5, -2.25), pilar_mat)
	_pilar_recompensa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pilar_recompensa.visible = false


func _construir_areas() -> void:
	# Area3D nativa: monitoring ligado, monitorable desligado,
	# máscara 1 (camada do Nino). Os sinais body_entered/exited
	# alimentam o prompt; a distância confirma e evita prompt preso.
	var area_livro := _area("AreaLivro", Vector3(ALTAR.x, 1.8, ALTAR.z), 2.5)
	area_livro.body_entered.connect(func(corpo: Node3D) -> void:
		if corpo == _nino:
			_area_livro_dentro = true)
	area_livro.body_exited.connect(func(corpo: Node3D) -> void:
		if corpo == _nino:
			_area_livro_dentro = false)
	for i in range(TOCHAS.size()):
		var pos: Vector3 = TOCHAS[i]["pos"]
		var area := _area("AreaTocha%s" % String(TOCHAS[i]["nome"]), pos + Vector3(0.0, 1.1, 0.0), 1.7)
		var indice := i
		area.body_entered.connect(func(corpo: Node3D) -> void:
			if corpo == _nino:
				_area_tocha_dentro[indice] = true)
		area.body_exited.connect(func(corpo: Node3D) -> void:
			if corpo == _nino:
				_area_tocha_dentro[indice] = false)


func _area(nome: String, pos: Vector3, raio: float) -> Area3D:
	var area := Area3D.new()
	area.name = nome
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	area.monitorable = false
	var colisao := CollisionShape3D.new()
	var forma := SphereShape3D.new()
	forma.radius = raio
	colisao.shape = forma
	area.add_child(colisao)
	add_child(area)
	return area


# ---------- UI do laboratório ----------

func _construir_ui() -> void:
	var camada := CanvasLayer.new()
	camada.name = "CanvasLaboratorioLivro"
	camada.layer = 20
	add_child(camada)
	_prompt = Button.new()
	_prompt.name = "PromptLivroTemplo"
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = -242.0
	_prompt.offset_bottom = -184.0
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_color_override("font_color", COR_CREME)
	_prompt.add_theme_color_override("font_hover_color", COR_CREME)
	_prompt.add_theme_color_override("font_pressed_color", COR_CREME)
	for estado in ["normal", "hover", "pressed"]:
		_prompt.add_theme_stylebox_override(estado, IlhaGohud.hud_panel_style(18, 0.92))
	_prompt.visible = false
	_prompt.pressed.connect(interagir_agora)
	camada.add_child(_prompt)

	# Ícone da habilidade no arco: reutiliza o BotaoCircular real e,
	# só no laboratório, o ícone existente do sol. Em produção, o
	# 26.º ícone tem de nascer do mesmo sistema desenhado em código.
	_botao_luz = BotaoCircularScene.instantiate() as BotaoCircular
	_botao_luz.name = "BotaoHabilidadeLuz"
	_botao_luz.text = ""
	_botao_luz.tooltip_text = "Luz — revelar pegadas (L)"
	_botao_luz.focus_mode = Control.FOCUS_NONE
	_botao_luz.mouse_filter = Control.MOUSE_FILTER_STOP
	_botao_luz.custom_minimum_size = Vector2(68.0, 68.0)
	_botao_luz.icone_nome = "sol_dia"
	_botao_luz.visible = false
	_botao_luz.pressed.connect(func() -> void: alternar_luz())
	_canvas.add_child(_botao_luz)
	_posicionar_botao_luz()
	get_viewport().size_changed.connect(_posicionar_botao_luz)


func _posicionar_botao_luz() -> void:
	if _botao_luz == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centros: Dictionary = IlhaGohud.arc_centers(vp, IlhaGohud.margins_for(get_window()))
	# Ranhura exterior do arco (a do Rotacionar, que só aparece a
	# posicionar construções). Produção tem de decidir a ranhura
	# definitiva sem partir a geometria aprovada do arco.
	IlhaGohud.place_arc_button(_botao_luz, centros["rotacionar"], vp)
	_botao_luz.pivot_offset = _botao_luz.size * 0.5


# ---------- entrada e prompt ----------

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and _alvo_tipo != "":
		interagir_agora()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var tecla := event as InputEventKey
		if tecla.pressed and not tecla.echo and tecla.keycode == KEY_L and _habilidade:
			alternar_luz()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_tempo += delta
	if _estado != Estado.COLETA:
		_livro.position.y = LIVRO_BASE_Y + sin(_tempo * 1.6) * 0.07
		_livro.rotation.y += delta * 0.45
	for i in range(_simbolos.size()):
		if _simbolos[i].visible:
			var base: Vector3 = TOCHAS[i]["pos"]
			_simbolos[i].position.y = base.y + 1.80 + sin(_tempo * 2.0 + float(i) * 1.3) * 0.06
			_simbolos[i].rotation.y = sin(_tempo * 1.1 + float(i)) * 0.22
	for i in range(_chamas_internas.size()):
		if _chamas[i].visible:
			var s := 1.0 + sin(_tempo * 11.0 + float(i) * 2.1) * 0.07
			_chamas_internas[i].scale = Vector3(0.78 * s, 1.5 * (2.0 - s), 0.78 * s)
	_atualizar_prompt()


func _atualizar_prompt() -> void:
	_alvo_tipo = ""
	_alvo_indice = -1
	if _estado == Estado.COLETA or _sequencia_ativa:
		_prompt.visible = false
		return
	var melhor_dist := 999.0
	if _estado == Estado.LIVRO_DISPONIVEL and _area_livro_dentro:
		var d := _nino.global_position.distance_to(Vector3(ALTAR.x, 1.0, ALTAR.z))
		if d < 2.6 and d < melhor_dist:
			melhor_dist = d
			_alvo_tipo = "livro"
	elif _habilidade and not _luz_ativa and _area_livro_dentro and _estado != Estado.PUZZLE_RESOLVIDO:
		var d := _nino.global_position.distance_to(Vector3(ALTAR.x, 1.0, ALTAR.z))
		if d < 2.6 and d < melhor_dist:
			melhor_dist = d
			_alvo_tipo = "luz"
	if _habilidade and _estado != Estado.PUZZLE_RESOLVIDO:
		for i in range(TOCHAS.size()):
			if not _area_tocha_dentro[i]:
				continue
			var pos: Vector3 = TOCHAS[i]["pos"]
			var d := _nino.global_position.distance_to(pos)
			if d < 1.85 and d < melhor_dist:
				melhor_dist = d
				_alvo_tipo = "tocha"
				_alvo_indice = i
	if _alvo_tipo == "":
		_prompt.visible = false
		return
	match _alvo_tipo:
		"livro":
			_prompt.text = "E / toque: Ler o Livro da Luz"
		"luz":
			_prompt.text = "E / toque: Revelar as pegadas da Luz"
		"tocha":
			var nome := String(TOCHAS[_alvo_indice]["nome"])
			_prompt.text = "E / toque: Acender a tocha do %s" % nome if _luz_ativa else "Usa a Luz para ver a ordem das tochas"
	_prompt.visible = true


func interagir_agora() -> void:
	if _estado == Estado.COLETA or _sequencia_ativa:
		return
	match _alvo_tipo:
		"livro":
			_sequencia_coleta()
		"luz":
			alternar_luz(true)
		"tocha":
			_tentar_tocha(_alvo_indice)


# ---------- sequência de pegar o livro ----------

func _sequencia_coleta() -> void:
	if _estado != Estado.LIVRO_DISPONIVEL:
		return
	_estado = Estado.COLETA
	_sequencia_ativa = true
	_prompt.visible = false
	_alvo_tipo = ""
	# Nino para: no laboratório pausa-se a física da Ilha (só move o
	# Nino) para os braços serem do Tween sem luta com o _animate.
	_ilha.set_physics_process(false)
	_nino.velocity = Vector3.ZERO
	_nino.set("move_direction", Vector3.ZERO)
	var braco_esq := _nino.get_node("BracoEsquerdo") as Node3D
	var braco_dir := _nino.get_node("BracoDireito") as Node3D
	var yaw_alvo := atan2(ALTAR.x - _nino.position.x, ALTAR.z - _nino.position.z)
	var frente := Vector3(sin(yaw_alvo), 0.0, cos(yaw_alvo))
	var maos := _nino.position + frente * 0.62 + Vector3(0.0, 1.28, 0.0)

	# 1) Virar para o altar e levantar os dois braços.
	var tw_bracos := create_tween()
	tw_bracos.set_parallel(true)
	tw_bracos.tween_property(_nino, "rotation:y", yaw_alvo, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_bracos.tween_property(braco_esq, "rotation:x", -1.18, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_bracos.tween_property(braco_dir, "rotation:x", -1.18, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_bracos.tween_property(braco_esq, "rotation:z", 0.16, 0.48)
	tw_bracos.tween_property(braco_dir, "rotation:z", -0.16, 0.48)
	await tw_bracos.finished
	etapa_coleta.emit("bracos")

	# 2) O livro voa do altar para as mãos, a endireitar-se.
	var tw_voo := create_tween()
	tw_voo.set_parallel(true)
	tw_voo.tween_property(_livro, "global_position", maos, 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_voo.tween_property(_livro, "rotation", Vector3(-0.48, yaw_alvo, 0.0), 0.88).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.44).timeout
	etapa_coleta.emit("voo")
	await tw_voo.finished

	# 3) A capa abre, as páginas viram sozinhas, som de página
	# existente e partículas douradas.
	_particulas.restart()
	_ilha.call("play_sound", "page")
	var tw_capa := create_tween()
	tw_capa.tween_property(_capa_pivo, "rotation:z", 2.72, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.36).timeout
	etapa_coleta.emit("abertura")
	await tw_capa.finished
	for pagina in _paginas:
		_ilha.call("play_sound", "page")
		var tw_pagina := create_tween()
		tw_pagina.tween_property(pagina, "rotation:z", 2.62, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await get_tree().create_timer(0.30).timeout
	await get_tree().create_timer(0.28).timeout

	# 4) Feixe do livro para o Nino + desbloqueio (uma só vez).
	if not _habilidade:
		_habilidade = true
		_desbloqueios += 1
	_estado = Estado.HABILIDADE_DESBLOQUEADA
	_particulas.restart()
	_ilha.call("play_sound", "craft")
	_mostrar_feixe(maos, _nino.position + Vector3(0.0, 1.85, 0.0))
	var tw_feixe := create_tween()
	tw_feixe.set_parallel(true)
	tw_feixe.tween_property(_feixe_mat, "albedo_color:a", 0.90, 0.38)
	tw_feixe.tween_property(_feixe, "scale:y", _feixe.get_meta("comprimento"), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_feixe.tween_property(_feixe_vertical, "scale:y", 1.70, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.34).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	etapa_coleta.emit("feixe")
	if tw_feixe.is_running():
		await tw_feixe.finished
	if _recursos != null and _recursos.has_method("show_toast"):
		_recursos.call("show_toast", "Nova habilidade aprendida")
	_botao_luz.visible = true
	_posicionar_botao_luz()
	_botao_luz.pivot_offset = _botao_luz.size * 0.5
	_botao_luz.scale = Vector2.ONE * 0.55
	var tw_icone := create_tween()
	for i in range(3):
		tw_icone.tween_property(_botao_luz, "scale", Vector2.ONE * 1.28, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_icone.tween_property(_botao_luz, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(0.48).timeout
	etapa_coleta.emit("toast")

	# 5) O livro fecha e volta ao altar; os braços descem e o
	# movimento é devolvido. O livro fica como marco, sem repetir.
	var tw_fechar := create_tween()
	tw_fechar.set_parallel(true)
	tw_fechar.tween_property(_feixe_mat, "albedo_color:a", 0.0, 0.42)
	tw_fechar.tween_property(_capa_pivo, "rotation:z", 0.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for pagina in _paginas:
		tw_fechar.tween_property(pagina, "rotation:z", 0.0, 0.55)
	await tw_fechar.finished
	_feixe.visible = false
	_feixe_vertical.visible = false
	_halo_mat.albedo_color.a = 0.08
	_luz_livro.light_energy = 0.35
	var tw_volta := create_tween()
	tw_volta.set_parallel(true)
	tw_volta.tween_property(_livro, "global_position", Vector3(ALTAR.x, LIVRO_BASE_Y, ALTAR.z), 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_volta.tween_property(_livro, "rotation", Vector3(0.0, 0.4, 0.0), 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw_volta.tween_property(braco_esq, "rotation", Vector3.ZERO, 0.62)
	tw_volta.tween_property(braco_dir, "rotation", Vector3.ZERO, 0.62)
	await tw_volta.finished
	_ilha.set_physics_process(true)
	_sequencia_ativa = false
	etapa_coleta.emit("fim")
	print("livro_templo: habilidade da Luz desbloqueada (vezes=", _desbloqueios, "); toca no Sol do arco ou prime L")


func _mostrar_feixe(de: Vector3, para: Vector3) -> void:
	var dir := para - de
	var comprimento := dir.length()
	_feixe.visible = true
	_feixe.position = de.lerp(para, 0.5)
	_feixe.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	_feixe.scale = Vector3(1.0, 0.05, 1.0)
	_feixe.set_meta("comprimento", comprimento)
	_feixe_vertical.visible = true
	_feixe_vertical.position = de + Vector3(0.0, 0.85, 0.0)
	_feixe_vertical.scale = Vector3(1.0, 0.05, 1.0)
	_feixe_mat.albedo_color.a = 0.0


# ---------- habilidade da Luz ----------

func alternar_luz(forcar_ligar: bool = false) -> void:
	if not _habilidade or _estado == Estado.COLETA or _sequencia_ativa:
		return
	var ligar := true if forcar_ligar else not _luz_ativa
	if ligar == _luz_ativa:
		return
	_luz_ativa = ligar
	if _luz_ativa and _estado == Estado.HABILIDADE_DESBLOQUEADA:
		_estado = Estado.PUZZLE_ATIVO
	_ilha.call("play_sound", "collect" if _luz_ativa else "click")
	if _luz_ativa:
		_pegadas.visible = true
		var tw := create_tween()
		tw.set_parallel(true)
		for i in range(_pegada_mats.size()):
			var mat := _pegada_mats[i]
			tw.tween_property(mat, "albedo_color:a", 0.96, 0.42).set_delay(float(i) * 0.045)
		for simbolo in _simbolos:
			simbolo.visible = true
			simbolo.scale = Vector3.ONE * 0.35
			tw.tween_property(simbolo, "scale", Vector3.ONE * 1.28, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _recursos != null and _recursos.has_method("show_toast"):
			_recursos.call("show_toast", "Segue as pegadas: Sol, Lua, Estrela")
	else:
		var tw := create_tween()
		tw.set_parallel(true)
		for mat in _pegada_mats:
			tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
		tw.chain().tween_callback(func() -> void:
			_pegadas.visible = false
			for simbolo in _simbolos:
				simbolo.visible = false)


# ---------- puzzle das tochas ----------

func _tentar_tocha(indice: int) -> void:
	if indice < 0 or _estado == Estado.PUZZLE_RESOLVIDO:
		return
	if not _luz_ativa:
		if _recursos != null and _recursos.has_method("show_toast"):
			_recursos.call("show_toast", "Usa a Luz para ver a ordem")
		return
	if indice != _passo_puzzle:
		# Erro leve, sem castigo: as chamas apagam e recomeça a ordem.
		_passo_puzzle = 0
		for i in range(_tocha_acesa.size()):
			_apagar_tocha(i)
		_ilha.call("play_sound", "error")
		if _recursos != null and _recursos.has_method("show_toast"):
			_recursos.call("show_toast", "A ordem apagou-se — segue as pegadas")
		print("livro_templo: ordem errada na tocha ", String(TOCHAS[indice]["nome"]), "; puzzle reposto")
		return
	_acender_tocha(indice)
	_passo_puzzle += 1
	_ilha.call("play_sound", "craft")
	print("livro_templo: tocha ", String(TOCHAS[indice]["nome"]), " acesa (passo ", _passo_puzzle, "/3)")
	if _passo_puzzle >= TOCHAS.size():
		_resolver_puzzle()
	elif _recursos != null and _recursos.has_method("show_toast"):
		_recursos.call("show_toast", "Uma tocha acendeu-se (%d/3)" % _passo_puzzle)


func _acender_tocha(indice: int) -> void:
	_tocha_acesa[indice] = true
	var chama := _chamas[indice]
	chama.visible = true
	chama.scale = Vector3.ONE * 0.01
	var tw := create_tween()
	tw.tween_property(chama, "scale", Vector3.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var raiz := get_node("TochaPuzzle%s" % String(TOCHAS[indice]["nome"]))
	var anel_mat := raiz.get_meta("anel_mat") as StandardMaterial3D
	if anel_mat != null:
		anel_mat.albedo_color.a = 0.72
		anel_mat.emission_energy_multiplier = 1.6


func _apagar_tocha(indice: int) -> void:
	_tocha_acesa[indice] = false
	_chamas[indice].visible = false
	_chamas[indice].scale = Vector3.ONE * 0.01
	var raiz := get_node("TochaPuzzle%s" % String(TOCHAS[indice]["nome"]))
	var anel_mat := raiz.get_meta("anel_mat") as StandardMaterial3D
	if anel_mat != null:
		anel_mat.albedo_color.a = 0.20
		anel_mat.emission_energy_multiplier = 0.9


func _resolver_puzzle() -> void:
	_estado = Estado.PUZZLE_RESOLVIDO
	_barreira_colisao.set_deferred("disabled", true)
	_pilar_recompensa.visible = true
	var pilar_mat := _pilar_recompensa.material_override as StandardMaterial3D
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_barreira_mat, "albedo_color:a", 0.0, 0.85)
	tw.tween_property(_barreira, "scale:y", 0.04, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if pilar_mat != null:
		tw.tween_property(pilar_mat, "albedo_color:a", 0.34, 0.65)
	tw.chain().tween_callback(func() -> void: _barreira.visible = false)
	_particulas.global_position = Vector3(49.0, 2.1, -1.85)
	_particulas.restart()
	_ilha.call("play_sound", "craft")
	if _recursos != null and _recursos.has_method("show_toast"):
		_recursos.call("show_toast", "O caminho da caverna abriu-se")
	print("livro_templo: puzzle resolvido — barreira dissolvida, caminho da caverna aberto")


# ---------- API para a sonda de auditoria ----------

func get_estado() -> int:
	return int(_estado)

func habilidade_desbloqueada() -> bool:
	return _habilidade

func luz_ativa() -> bool:
	return _luz_ativa

func passo_puzzle() -> int:
	return _passo_puzzle

func puzzle_resolvido() -> bool:
	return _estado == Estado.PUZZLE_RESOLVIDO

func numero_desbloqueios() -> int:
	return _desbloqueios

func alvo_prompt() -> String:
	return _alvo_tipo

func area_livro_ativa() -> bool:
	return _area_livro_dentro

func pegadas_visiveis() -> bool:
	return _pegadas.visible

func botao_luz_visivel() -> bool:
	return _botao_luz.visible

func tocha_acesa(indice: int) -> bool:
	return _tocha_acesa[indice]
