extends Node3D
## Setor da ilha das folhas 390781_19_nfqc.png
## (terreno 24x24, rio/cachoeira/caminhos/sockets)
## e 390782_20_vnd6.png (falesia/caverna/escadarias/
## arvores/rochas/cogumelos/lanterna) -- laboratorio
## (2026-12-14). Terreno modular voxel construido
## por codigo, textura continua triplanar do atlas
## das amostras (tools/extrair_texturas_setor.py),
## arvores/rochas/cogumelos por script voxel leve
## (opcao B estendida; bibliotecas so referencia).
##
## Adaptacoes das incoerencias (registradas):
## - patamares de 1,3 m da folha 1 sobem por
##   escadaria de degraus de ~0,33 m (folha 2:
##   0,35 m) com rampa de colisao invisivel, para o
##   Nino subir andando, sem pulo;
## - vista superior da folha 2 (14,5x12 m) e recorte
##   da falesia: os props encaixam nos sockets dos
##   24x24 m da folha 1;
## - entrada da caverna com 2,8 m de altura livre
##   (Nino ~2,59 m), interior escavado sob os
##   patamares;
## - altura maxima 9,5 m da base da maquete ao topo
##   da falesia (base de terra 4,15 m + falesia
##   5,35 m acima da relva);
## - amostras so nos destinos usados; cogumelos e
##   lanterna sao amostras de objeto: viram cor e
##   detalhe dos props, nao textura repetida.
## Producao intacta; aplicacao no jogo base
## pendente de aprovacao.
##
## REMODELAGEM APLICANDO A REGRA (2026-12-14):
## 1. Reto/modular (base, terreno, patamares,
##    fachada da caverna, degraus, ponte): codigo
##    peca por peca em GridMap + MeshLibrary
##    (setor_mesh_library.res, gerada por
##    tools/gerar_mesh_library_setor.gd).
## 2. Repetido (relevo da falesia, musgo, rochas,
##    tufos, flores, cogumelos, caminhos rodados,
##    estalactites): MultiMeshInstance3D.
## 3. Organico (falesia/caverna/arbores): pesquisa
##    Kenney/Quaternius/KayKit (CC0) e Poly Pizza
##    (CC0/CC-BY por modelo) -- nenhuma entrega a
##    falesia voxel pixel das folhas com caverna
##    escavada, sockets e lanterna; ficam proprios
##    por script (opcao B estendida a rochas e
##    cogumelos; bibliotecas so como referencia).
##    O GLB da arvore (15.680 tri x 6 = 94.080)
##    estourava o orcamento: arvore do setor e
##    voxel por script, ~500 tri cada.
## 4. Animacao: cachoeira/agua por shader, vento
##    nas arvores e lanterna oscilante por codigo
##    (sem rig; geracao IA nao serve aqui).
## Nino 2,59 m de regua; colisao simplificada.

const ATLAS := "res://materiais/texturas/" \
		+ "setor_atlas.png"
const SHADER_TRIPLANAR := preload(
		"res://laboratorio_visual/shaders/"
		+ "setor_triplanar.gdshader")
const SHADER_AGUA := preload(
		"res://laboratorio_visual/shaders/"
		+ "setor_agua.gdshader")
const ARVORE_GLB := "res://modelos/arvore.glb"
const NinoVisual := preload(
		"res://scripts/nino_visual.gd")

# Regiao do atlas 4x3 por destino da amostra.
const REGIOES := {
	"grama": 0, "terra": 1, "agua": 2, "espuma": 3,
	"caminho": 4, "pedra_falesia": 5,
	"pedra_escada": 6, "tronco": 7, "folhagem": 8,
	"cogumelos": 9, "lanterna": 10,
}
const ESCALAS := {
	"grama": 0.30, "terra": 0.16, "agua": 0.22,
	"espuma": 0.30, "caminho": 0.34,
	"pedra_falesia": 0.42, "pedra_escada": 0.42,
	"tronco": 0.55, "folhagem": 0.45,
	"cogumelos": 0.50, "lanterna": 0.50,
}
const SPAWN := Vector3(1.0, 0.0, 7.6)
# Rota auditavel: praia -> caminho -> caverna ->
# escadaria oeste -> topo junto a piscina.
const ROTA: Array[Vector3] = [
	Vector3(1.0, 0.0, 7.6), Vector3(1.0, 0.0, 3.0),
	Vector3(1.4, 0.0, -2.0), Vector3(1.8, 0.0, -4.7),
	Vector3(1.8, 0.0, -7.9), Vector3(1.8, 0.0, -4.7),
	Vector3(-2.0, 0.0, -3.2), Vector3(-6.6, 0.0, -2.9),
	Vector3(-6.6, 1.3, -5.2), Vector3(-6.6, 2.6, -7.0),
	Vector3(-6.6, 3.9, -8.8), Vector3(-6.6, 5.45, -10.9),
	Vector3(-3.2, 5.36, -10.4),
]

var _caixas: Dictionary = {}
var _modulares: Array = []
var _caule_cogumelo: Array = []
var _chapeu_cogumelo: Array = []
var _pintas_cogumelo: Array = []
var _estalactites: Array = []
var _gridmap: GridMap
var _biblioteca: MeshLibrary
var _colisores: Array = []
var _limites := AABB()
var _primeira_caixa := true
var _arvores: Array = []
var _tri_tipo := {"terreno": 0, "falesia_caverna": 0,
		"arvores": 0, "rochas": 0, "props": 0,
		"agua": 0}
var _tri_arvore: Array = []
var _aglomerados_rocha := 0
var _planos_agua := 0
var _luzes_lanterna: Array = []
var _pivo_lanterna: Node3D
var _ambiente: Environment
var _sol: DirectionalLight3D
var _cam: Camera3D
var _nino: Node3D
var _rotulos: Node3D
var _tempo := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20261214
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.background_color = Color(0.62, 0.78, 0.88)
	_ambiente.ambient_light_source = \
			Environment.AMBIENT_SOURCE_COLOR
	_ambiente.ambient_light_color = \
			Color(0.75, 0.82, 0.90)
	_ambiente.ambient_light_energy = 0.78
	_ambiente.tonemap_mode = \
			Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-52.0, 42.0, 0.0)
	_sol.light_energy = 1.05
	_sol.light_color = Color(1.0, 0.96, 0.88)
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 80.0
	add_child(_sol)

	_construir_base_e_terreno()
	_construir_agua()
	_construir_falesia_e_caverna()
	_construir_escadaria()
	_patamar_topo()
	_construir_caminhos()
	_construir_props()
	_montar_gridmap()
	_montar_multimeshes()
	_montar_colisores()
	_plantar_arvores()
	_nino = _criar_nino()
	_nino.position = SPAWN
	_nino.rotation.y = PI
	_rotulos = Node3D.new()
	add_child(_rotulos)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 27.0
	_cam.far = 200.0
	add_child(_cam)
	vista("iso")


# ---------- primitivas ----------

func _caixa(regiao: String, centro: Vector3,
		tamanho: Vector3, cor := Color.WHITE,
		rot := Vector3.ZERO, colide := true,
		repetida := false, tipo := "") -> void:
	if tipo == "":
		tipo = "falesia_caverna" if regiao in \
				["pedra_falesia", "pedra_escada"] \
				else "terreno"
	_tri_tipo[tipo] = int(_tri_tipo[tipo]) + 12
	var basis := Basis.from_euler(rot).scaled(tamanho)
	var transf := Transform3D(basis, centro)
	if repetida or rot != Vector3.ZERO:
		# Classe 2 da regra: repetidos e pecas
		# rodadas (caminhos, relevo) em MultiMesh.
		if not _caixas.has(regiao):
			_caixas[regiao] = []
		_caixas[regiao].append([transf, cor])
	else:
		# Classe 1 da regra: reto/modular em
		# GridMap + MeshLibrary.
		_modulares.append([regiao, centro, tamanho, cor])
	var caixa := transf * AABB(Vector3(-0.5, -0.5, -0.5),
			Vector3.ONE)
	_limites = caixa if _primeira_caixa \
			else _limites.merge(caixa)
	_primeira_caixa = false
	if colide:
		_colisores.append([centro, tamanho, rot])


func _colisor(centro: Vector3, tamanho: Vector3,
		rot := Vector3.ZERO) -> void:
	_colisores.append([centro, tamanho, rot])


func _retangulo(regiao: String, x0: float, x1: float,
		z0: float, z1: float, y0: float, y1: float,
		cor := Color.WHITE, colide := true) -> void:
	_caixa(regiao,
			Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0,
					(z0 + z1) / 2.0),
			Vector3(x1 - x0, y1 - y0, z1 - z0),
			cor, Vector3.ZERO, colide)


func _material_cor(cor: Color,
		emissao := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.92
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = emissao
	return mat


func _cilindro(centro: Vector3, raio: float,
		altura: float, cor: Color,
		raio_topo := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio if raio_topo < 0.0 \
			else raio_topo
	cil.bottom_radius = raio
	cil.height = altura
	cil.radial_segments = 10
	mi.mesh = cil
	mi.position = centro
	mi.material_override = _material_cor(cor)
	add_child(mi)
	return mi


func _esfera(centro: Vector3, escala: Vector3,
		cor: Color, emissao := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 12
	esfera.rings = 8
	mi.mesh = esfera
	mi.position = centro
	mi.scale = escala
	mi.material_override = _material_cor(cor, emissao)
	add_child(mi)
	return mi


# ---------- terreno (folha 1) ----------

func _terrao(x0: float, x1: float, z0: float,
		z1: float, regiao_topo := "grama") -> void:
	# Camada de solo/areia + capa de relva (topo y=0).
	_retangulo("terra", x0, x1, z0, z1, -0.55, -0.14)
	_retangulo(regiao_topo, x0 - 0.06, x1 + 0.06,
			z0 - 0.06, z1 + 0.06, -0.14, 0.0)


func _construir_base_e_terreno() -> void:
	# Base da maquete: terra estratificada ate -4,15
	# (topo da falesia 5,35 => altura maxima 9,5 m).
	_retangulo("terra", -12.0, 12.0, -12.0, 12.0,
			-4.15, -0.55, Color(0.92, 0.88, 0.84), false)
	_retangulo("terra", -12.25, 12.25, -12.25, 12.25,
			-4.35, -4.05, Color(0.72, 0.64, 0.56), false)
	# Terras (canais de rio/lago ficam abertos).
	_terrao(-12.0, -10.5, -12.0, 3.0)        # margem O
	_terrao(-8.0, -4.9, -12.0, 6.8)          # centro O
	_terrao(-3.9, 8.5, -12.0, 6.8)           # centro E
	_terrao(10.5, 12.0, -3.0, 12.0)          # margem E
	_terrao(-8.0, -4.9, 6.8, 8.5, "caminho") # praia
	_terrao(-3.9, 8.5, 6.8, 8.5, "caminho")  # praia
	# Fundos dos canais (terra, colidem).
	_retangulo("terra", -10.5, -8.0, -12.0, 12.0,
			-0.75, -0.55)
	_retangulo("terra", 8.5, 10.5, -12.0, 12.0,
			-0.75, -0.55)
	_retangulo("terra", -8.0, 8.5, 8.5, 12.0,
			-0.75, -0.55)
	_retangulo("terra", -12.0, -10.5, 3.0, 12.0,
			-0.75, -0.55)
	_retangulo("terra", -4.9, -3.9, -3.8, 8.5,
			-0.75, -0.55)
	# Limites invisiveis do setor.
	_colisor(Vector3(-12.3, 1.5, 0.0),
			Vector3(0.6, 7.0, 24.6))
	_colisor(Vector3(12.3, 1.5, 0.0),
			Vector3(0.6, 7.0, 24.6))
	_colisor(Vector3(0.0, 1.5, -12.3),
			Vector3(24.6, 7.0, 0.6))
	_colisor(Vector3(0.0, 1.5, 12.3),
			Vector3(24.6, 7.0, 0.6))


func _plano_agua(x0: float, x1: float, z0: float,
		z1: float, y: float, queda := false) -> void:
	_planos_agua += 1
	_tri_tipo["agua"] = int(_tri_tipo["agua"]) + 2
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(x1 - x0, z1 - z0)
	mi.mesh = plano
	mi.position = Vector3((x0 + x1) / 2.0, y,
			(z0 + z1) / 2.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_AGUA
	mat.set_shader_parameter("atlas", load(ATLAS))
	mat.set_shader_parameter("queda",
			1.0 if queda else 0.0)
	mi.material_override = mat
	add_child(mi)


func _queda(x: float, z: float, y0: float,
		y1: float) -> void:
	_planos_agua += 1
	_tri_tipo["agua"] = int(_tri_tipo["agua"]) + 2
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.1, y1 - y0)
	mi.mesh = quad
	mi.position = Vector3(x, (y0 + y1) / 2.0, z)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_AGUA
	mat.set_shader_parameter("atlas", load(ATLAS))
	mat.set_shader_parameter("queda", 1.0)
	mat.set_shader_parameter("alfa", 0.88)
	mi.material_override = mat
	add_child(mi)
	# Espuma na base da queda.
	_plano_agua(x - 0.85, x + 0.85, z - 0.1, z + 0.85,
			y0 + 0.05)


func _construir_agua() -> void:
	_plano_agua(-10.5, -8.0, -12.0, 12.0, -0.34)
	_plano_agua(8.5, 10.5, -12.0, 12.0, -0.34)
	_plano_agua(-12.0, 8.5, 8.5, 12.0, -0.34)
	_plano_agua(-12.0, -10.5, 3.0, 8.5, -0.34)
	_plano_agua(-4.9, -3.9, -3.8, 8.5, -0.32)
	# Poco ao pe da cachoeira + riachos dos patamares.
	_plano_agua(-5.2, -3.6, -5.3, -3.8, -0.30)
	_retangulo("terra", -5.2, -3.6, -5.3, -3.8,
			-0.75, -0.55)
	_plano_agua(-4.95, -3.85, -6.9, -5.5, 1.50)
	_plano_agua(-4.95, -3.85, -8.5, -7.0, 2.80)
	_plano_agua(-4.95, -3.85, -9.5, -8.5, 4.10)
	# Piscina superior (fonte, pivot da folha 1).
	_plano_agua(-5.2, -3.6, -11.0, -9.6, 5.40)
	_queda(-4.4, -9.42, 4.06, 5.36)
	_queda(-4.4, -8.42, 2.76, 4.06)
	_queda(-4.4, -6.92, 1.46, 2.76)
	_queda(-4.4, -5.42, -0.30, 1.46)
	# Faixas de espuma nas margens.
	for faixa in [[-8.35, -8.0, -12.0, 8.5],
			[8.5, 8.85, -12.0, 8.5],
			[-8.0, 8.5, 8.5, 8.85],
			[-4.9, -4.72, -3.8, 8.5],
			[-4.08, -3.9, -3.8, 8.5]]:
		_plano_agua(faixa[0], faixa[1], faixa[2],
				faixa[3], -0.28)


# ---------- falesia e caverna (folha 2) ----------

func _patamar(x0: float, x1: float, z0: float,
		z1: float, y0: float, y1: float) -> void:
	_retangulo("pedra_falesia", x0, x1, z0, z1, y0, y1)
	_retangulo("grama", x0 - 0.10, x1 + 0.10,
			z0 - 0.10, z1 + 0.10, y1, y1 + 0.16)


func _construir_falesia_e_caverna() -> void:
	# Patamares escalonados de 1,3 m (folha 1),
	# recortados onde fica a camara da caverna
	# (x 0,2..3,4, z -9,3..-6,1).
	_patamar(-6.0, 0.2, -11.5, -5.5, 0.0, 1.3)
	_patamar(0.2, 3.0, -11.5, -9.3, 0.0, 1.3)
	_patamar(-6.0, 0.2, -11.5, -7.0, 1.3, 2.6)
	_patamar(0.2, 1.0, -11.5, -9.3, 1.3, 2.6)
	_patamar(-6.0, -1.0, -11.5, -8.5, 2.6, 3.9)
	_patamar(-6.0, -2.5, -11.5, -9.5, 3.9, 5.2)
	# Fachada da caverna (frente sul, z -6,1..-5,3)
	# com arco escalonado: abertura 2,2 x 2,8 m.
	_retangulo("pedra_falesia", -1.2, 0.7,
			-6.1, -5.3, 0.0, 3.9)
	_retangulo("pedra_falesia", 2.9, 3.6,
			-6.1, -5.3, 0.0, 3.9)
	_retangulo("pedra_falesia", 0.7, 2.9,
			-6.1, -5.3, 2.8, 3.9)
	_retangulo("pedra_falesia", 0.7, 1.05,
			-6.1, -5.3, 2.45, 2.8)
	_retangulo("pedra_falesia", 2.55, 2.9,
			-6.1, -5.3, 2.45, 2.8)
	_retangulo("grama", -1.3, 3.7, -6.2, -5.2,
			3.9, 4.06)
	# Camara interior escavada sob os patamares.
	var escuro := Color(0.52, 0.54, 0.60)
	_retangulo("pedra_escada", 0.2, 3.4,
			-9.3, -6.1, -0.06, 0.06)
	_retangulo("pedra_falesia", 0.2, 0.7,
			-9.3, -6.1, 0.0, 2.8, escuro)
	_retangulo("pedra_falesia", 2.9, 3.4,
			-9.3, -6.1, 0.0, 2.8, escuro)
	_retangulo("pedra_falesia", 0.2, 3.4,
			-9.3, -8.8, 0.0, 2.8, escuro)
	_retangulo("pedra_falesia", 0.2, 3.4,
			-9.3, -5.3, 2.8, 3.1)
	_retangulo("grama", -0.2, 3.6, -9.5, -5.3,
			3.1, 3.26)
	var luz_caverna := OmniLight3D.new()
	luz_caverna.position = Vector3(1.8, 2.2, -7.8)
	luz_caverna.light_color = Color(1.0, 0.78, 0.52)
	luz_caverna.light_energy = 0.7
	luz_caverna.omni_range = 5.5
	add_child(luz_caverna)
	# Relevo voxel da falesia: blocos salientes e
	# musgo (folhagem) nas bordas, deterministicos.
	for i in range(46):
		var nivel := _rng.randi_range(0, 3)
		var y := 0.65 + nivel * 1.3 \
				+ _rng.randf_range(-0.35, 0.35)
		var x := _rng.randf_range(-5.8, 2.8 - nivel)
		var z_face: float = [-5.5, -7.0, -8.5, -9.5][nivel]
		if x > -5.2 and x < -3.6:
			continue  # canal da cachoeira livre
		if nivel == 0 and x > -1.4:
			continue  # fachada/caverna livre
		var s := _rng.randf_range(0.45, 0.95)
		var tom := _rng.randf_range(0.82, 1.08)
		_caixa("pedra_falesia",
				Vector3(x, y, z_face + 0.08),
				Vector3(s, s * 0.9, 0.34),
				Color(tom, tom, tom * 1.02),
				Vector3(0.0, _rng.randf_range(
						-0.12, 0.12), 0.0), false)
	for i in range(16):
		var nivel := _rng.randi_range(0, 3)
		var x := _rng.randf_range(-5.7, 2.6 - nivel)
		var z_face: float = [-5.5, -7.0, -8.5, -9.5][nivel]
		if x > -5.2 and x < -3.6:
			continue
		_caixa("folhagem",
				Vector3(x, 1.3 * (nivel + 1) + 0.20,
						z_face + 0.22),
				Vector3(_rng.randf_range(0.5, 1.0),
						0.16, 0.4),
				Color.WHITE, Vector3.ZERO, false, true)


func _construir_escadaria() -> void:
	# Quatro lances na face oeste: degraus de
	# ~0,33 m (folha 2: 0,35 m) vencendo os
	# patamares de 1,3 m, com rampa de colisao
	# invisivel (adaptacao registada).
	var z_inicio := -3.3
	for lance in range(4):
		var y_base := lance * 1.3
		for degrau in range(4):
			var topo := y_base + 0.325 * (degrau + 1)
			var z := z_inicio - 0.45 * degrau - 0.225
			# Degraus visuais sem colisao: quem
			# colide e a rampa invisivel sobre os
			# focinhos dos degraus (sem face vertical
			# para travar a capsula do Nino).
			_caixa("pedra_escada",
					Vector3(-6.6, (topo - 0.2) / 2.0,
							z),
					Vector3(1.2, topo + 0.2, 0.45),
					Color.WHITE, Vector3.ZERO, false)
		var angulo := atan2(1.3, 1.8)
		# Ultimo lance: rampa alongada sobre o
		# patamar de chegada do topo.
		var extra := 0.9 if lance == 3 else 0.0
		_colisor(Vector3(-6.6,
						y_base + 0.55
								+ extra * 0.29,
						z_inicio - 0.9
								- extra * 0.40),
				Vector3(1.2, 0.18, 3.10 + extra),
				Vector3(angulo, 0.0, 0.0))
		# Mureta lateral de pedra do lance.
		_caixa("pedra_falesia",
				Vector3(-7.32, y_base + 0.95,
						z_inicio - 0.9),
				Vector3(0.24, 0.7, 2.3),
				Color(0.95, 0.95, 0.97),
				Vector3(angulo, 0.0, 0.0), false)
		z_inicio -= 1.8


# ---------- caminhos e props ----------

func _caminho(pontos: Array, largura := 0.85) -> void:
	for i in range(pontos.size() - 1):
		var a: Vector2 = pontos[i]
		var b: Vector2 = pontos[i + 1]
		var meio := (a + b) / 2.0
		var comp := a.distance_to(b) + largura * 0.55
		_caixa("caminho",
				Vector3(meio.x, 0.035, meio.y),
				Vector3(largura, 0.07, comp),
				Color.WHITE,
				Vector3(0.0, atan2(b.x - a.x,
						b.y - a.y), 0.0), false)


func _patamar_topo() -> void:
	# Visual sem colisao: a rampa alongada do
	# ultimo lance passa sobre o patamar.
	_caixa("pedra_escada", Vector3(-6.6, 5.065, -10.975),
			Vector3(1.2, 0.43, 1.05),
			Color.WHITE, Vector3.ZERO, false)
	# Rampa curta do patamar para a capa de relva
	# do topo (5,36 m), sem face vertical.
	_colisor(Vector3(-6.0, 5.24, -10.8),
			Vector3(0.8, 0.10, 1.7),
			Vector3(0.0, 0.0, -0.22))


func _construir_caminhos() -> void:
	_caminho([Vector2(1.0, 8.3), Vector2(1.0, 3.0),
			Vector2(1.4, -2.0), Vector2(1.8, -4.9)])
	_caminho([Vector2(1.4, -2.6), Vector2(-2.0, -3.2),
			Vector2(-6.4, -3.0)])
	_caminho([Vector2(1.0, 3.0), Vector2(3.6, 2.2),
			Vector2(6.2, 0.6)])
	_caminho([Vector2(1.0, 6.2), Vector2(-2.2, 5.4),
			Vector2(-4.4, 4.6)])
	# Ponte de tabuas sobre o riacho (tronco).
	for i in range(5):
		_caixa("tronco",
				Vector3(-4.4, 0.14, 3.86 + i * 0.28),
				Vector3(1.7, 0.12, 0.24))
	_colisor(Vector3(-4.4, 0.10, 4.42),
			Vector3(1.7, 0.10, 1.5))
	_colisor(Vector3(-3.62, 0.02, 4.42),
			Vector3(0.35, 0.08, 1.5),
			Vector3(0.0, 0.0, -0.38))
	_colisor(Vector3(-5.18, 0.02, 4.42),
			Vector3(0.35, 0.08, 1.5),
			Vector3(0.0, 0.0, 0.38))
	_caminho([Vector2(-5.4, 4.42), Vector2(-6.8, 4.6)])


func _rochas(pos: Vector3, escala: float) -> void:
	_aglomerados_rocha += 1
	for i in range(4):
		var s := escala * _rng.randf_range(0.55, 1.05)
		var tom := _rng.randf_range(0.85, 1.05)
		_caixa("pedra_falesia",
				pos + Vector3(
						_rng.randf_range(-0.7, 0.7)
								* escala,
						s * 0.32,
						_rng.randf_range(-0.7, 0.7)
								* escala),
				Vector3(s, s * 0.72, s * 0.9),
				Color(tom, tom, tom * 1.02),
				Vector3(_rng.randf_range(-0.14, 0.14),
						_rng.randf_range(0.0, PI),
						_rng.randf_range(-0.14, 0.14)),
				true, false, "rochas")


func _cogumelo(pos: Vector3, escala: float) -> void:
	# Classe 2: cogumelos repetidos em MultiMesh
	# (caule, chapeu e pintas), amostra de objeto
	# vira cor/detalhe.
	_caule_cogumelo.append(Transform3D(
			Basis().scaled(Vector3(
					0.26, 0.40, 0.26) * escala),
			pos + Vector3(0.0, 0.20 * escala, 0.0)))
	_chapeu_cogumelo.append(Transform3D(
			Basis().scaled(Vector3(
					0.78, 0.46, 0.78) * escala),
			pos + Vector3(0.0, 0.46 * escala, 0.0)))
	for i in range(5):
		var ang := i * 1.256
		_pintas_cogumelo.append(Transform3D(
				Basis().scaled(Vector3(
						0.13, 0.05, 0.13) * escala),
				pos + Vector3(cos(ang) * 0.20 * escala,
						0.62 * escala,
						sin(ang) * 0.20 * escala)))


func _lanterna(pos: Vector3) -> void:
	# Amostra metal/vidro da lanterna: poste de
	# tronco, lanterna pendurada que oscila, vidro
	# ambar emissivo e luz a noite.
	_caixa("tronco", pos + Vector3(0.0, 1.05, 0.0),
			Vector3(0.20, 2.1, 0.20), Color.WHITE,
			Vector3.ZERO, true, false, "props")
	_caixa("tronco", pos + Vector3(0.32, 2.02, 0.0),
			Vector3(0.85, 0.16, 0.16), Color.WHITE,
			Vector3.ZERO, true, false, "props")
	_tri_tipo["props"] = int(_tri_tipo["props"]) + 24
	_pivo_lanterna = Node3D.new()
	_pivo_lanterna.position = pos \
			+ Vector3(0.68, 2.02, 0.0)
	add_child(_pivo_lanterna)
	var corpo := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.34, 0.44, 0.34)
	corpo.mesh = caixa
	corpo.position = Vector3(0.0, -0.42, 0.0)
	corpo.material_override = _material_cor(
			Color(0.92, 0.62, 0.28), 1.0)
	_pivo_lanterna.add_child(corpo)
	var tampa := MeshInstance3D.new()
	var caixa_tampa := BoxMesh.new()
	caixa_tampa.size = Vector3(0.44, 0.10, 0.44)
	tampa.mesh = caixa_tampa
	tampa.position = Vector3(0.0, -0.17, 0.0)
	tampa.material_override = _material_cor(
			Color(0.30, 0.22, 0.16))
	_pivo_lanterna.add_child(tampa)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0.0, -0.42, 0.0)
	luz.light_color = Color(1.0, 0.72, 0.40)
	luz.light_energy = 0.35
	luz.omni_range = 7.0
	_pivo_lanterna.add_child(luz)
	_luzes_lanterna.append(luz)


func _construir_props() -> void:
	_rochas(Vector3(5.6, 0.0, 4.6), 1.15)
	_rochas(Vector3(7.2, 0.0, -4.2), 1.0)
	_rochas(Vector3(-7.2, 0.0, 5.8), 0.9)
	_rochas(Vector3(11.2, 0.0, -1.6), 0.8)
	_rochas(Vector3(-7.4, 0.0, -0.4), 0.7)
	_rochas(Vector3(4.6, 3.26, -8.2), 0.55)
	_cogumelo(Vector3(3.95, 0.0, -4.65), 1.0)
	_cogumelo(Vector3(4.35, 0.0, -4.25), 0.68)
	_cogumelo(Vector3(-10.95, 0.0, -4.1), 0.9)
	_cogumelo(Vector3(6.05, 0.0, 0.9), 0.8)
	_cogumelo(Vector3(-1.9, 1.46, -6.1), 0.75)
	_lanterna(Vector3(3.75, 0.0, -4.95))
	# Tufos de relva/folhagem e flores simples.
	for i in range(45):
		var x := _rng.randf_range(-7.8, 8.2)
		var z := _rng.randf_range(-4.6, 6.5)
		if x > -5.1 and x < -3.7:
			continue
		if x > -7.4 and x < -5.8 and z < -2.6:
			continue
		_caixa("grama", Vector3(x, 0.10, z),
				Vector3(0.30, 0.20, 0.30),
				Color.WHITE,
				Vector3(0.0, _rng.randf_range(
						0.0, PI), 0.0), false, false,
				"props")
	# Flores repetidas (cor de instancia, classe 2).
	for i in range(26):
		var x := _rng.randf_range(-7.6, 8.0)
		var z := _rng.randf_range(-4.4, 6.4)
		if x > -5.1 and x < -3.7:
			continue
		var cor_flor: Color = [Color(1.6, 0.75, 0.85),
				Color(1.7, 1.45, 0.55),
				Color(1.55, 1.5, 1.45)][i % 3]
		_caixa("folhagem", Vector3(x, 0.16, z),
				Vector3(0.17, 0.17, 0.17), cor_flor,
				Vector3(0.0, _rng.randf_range(
						0.0, PI), 0.0), false, false,
				"props")
	# Pedras de margem ao longo dos rios (classe 2).
	for i in range(34):
		var lado := i % 2
		var x := -8.15 if lado == 0 else 8.65
		var z := _rng.randf_range(-11.0, 8.0)
		var s := _rng.randf_range(0.28, 0.55)
		_caixa("pedra_falesia",
				Vector3(x + _rng.randf_range(-0.15, 0.15),
						-0.18, z),
				Vector3(s, s * 0.7, s * 0.9),
				Color(0.95, 0.95, 0.98),
				Vector3(0.0, _rng.randf_range(
						0.0, PI), 0.0), false, false,
				"rochas")
	# Estalactites da caverna (classe 2, MultiMesh).
	for i in range(9):
		_estalactites.append(Transform3D(
				Basis.from_euler(Vector3(PI, 0.0, 0.0))
						.scaled(Vector3(0.30,
								_rng.randf_range(
										0.5, 0.95),
								0.30)),
				Vector3(_rng.randf_range(0.7, 2.9),
						2.72, _rng.randf_range(
								-8.6, -6.3))))
	# Faixas de estrato na fachada (classe 1).
	for faixa_y in [0.85, 1.75, 3.35]:
		_retangulo("terra", -1.2, 0.7, -5.34, -5.26,
				faixa_y, faixa_y + 0.16,
				Color(0.88, 0.84, 0.80), false)
		_retangulo("terra", 2.9, 3.6, -5.34, -5.26,
				faixa_y, faixa_y + 0.16,
				Color(0.88, 0.84, 0.80), false)


func _arvore_script(altura: float,
		grande: bool) -> Node3D:
	# Classe 3, opcao B estendida: arvore voxel por
	# script a partir das folhas (tronco com raizes
	# em degraus, galhos, copa escalonada de
	# aglomerados, flores e lanterna), texturas
	# tronco/folhagem do atlas. ~40 caixas = ~480
	# tri, bem abaixo dos tetos 6.000/4.000.
	var raiz := Node3D.new()
	var pecas := {"tronco": [], "folhagem": []}
	var u := altura / 5.2
	var add := func(regiao: String, centro: Vector3,
			tamanho: Vector3, cor := Color.WHITE,
			rot := Vector3.ZERO) -> void:
		pecas[regiao].append([
			Transform3D(Basis.from_euler(rot)
					.scaled(tamanho), centro), cor])
	# Tronco afunilado em segmentos + raizes.
	for i in range(4):
		var t := float(i) / 4.0
		var larg := lerpf(0.95, 0.55, t) * u
		add.call("tronco",
				Vector3(0.0, (0.35 + i * 0.62) * u, 0.0),
				Vector3(larg, 0.68 * u, larg))
	for i in range(4):
		var ang := i * PI / 2.0 + 0.4
		add.call("tronco",
				Vector3(cos(ang) * 0.62 * u, 0.14 * u,
						sin(ang) * 0.62 * u),
				Vector3(0.85 * u, 0.28 * u, 0.34 * u),
				Color.WHITE, Vector3(0.0, -ang, 0.0))
	# Galhos para as lanternas (folha da arvore).
	for lado in [-1.0, 1.0]:
		add.call("tronco",
				Vector3(lado * 0.75 * u, 2.45 * u, 0.0),
				Vector3(1.15 * u, 0.24 * u, 0.24 * u),
				Color.WHITE,
				Vector3(0.0, 0.0, lado * 0.35))
	# Copa: aglomerados escalonados (centro + anel).
	var centros := [Vector3(0.0, 4.15, 0.0)]
	for i in range(6):
		var ang := i * PI / 3.0
		centros.append(Vector3(cos(ang) * 1.25,
				3.55 + (0.25 if i % 2 == 0 else 0.0),
				sin(ang) * 1.25))
	centros.append(Vector3(0.0, 4.85, 0.0))
	for c in centros:
		var base: Vector3 = c * u
		var tom := _rng.randf_range(0.88, 1.05)
		for nivel in range(3):
			var larg := (1.85 - nivel * 0.42) * u
			add.call("folhagem",
					base + Vector3(0.0,
							nivel * 0.34 * u, 0.0),
					Vector3(larg, 0.40 * u, larg),
					Color(tom, tom, tom))
	# Flores pequenas na copa.
	for i in range(6):
		var ang := _rng.randf_range(0.0, TAU)
		add.call("folhagem",
				Vector3(cos(ang) * 1.55 * u,
						_rng.randf_range(3.4, 4.6) * u,
						sin(ang) * 1.55 * u),
				Vector3.ONE * 0.17 * u,
				[Color(1.6, 0.75, 0.85),
				Color(1.7, 1.45, 0.55)][i % 2])
	var tri := 0
	for regiao in pecas:
		var lista: Array = pecas[regiao]
		tri += lista.size() * 12
		var mm := MultiMesh.new()
		mm.transform_format = \
				MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var caixa := BoxMesh.new()
		caixa.size = Vector3.ONE
		mm.mesh = caixa
		mm.instance_count = lista.size()
		for i in range(lista.size()):
			mm.set_instance_transform(i, lista[i][0])
			mm.set_instance_color(i, lista[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = \
				_material_regiao(regiao, Color.WHITE)
		mmi.cast_shadow = GeometryInstance3D \
				.SHADOW_CASTING_SETTING_ON
		raiz.add_child(mmi)
	# Lanternas penduradas nos galhos (ambar).
	for lado in [-1.0, 1.0]:
		var corpo := MeshInstance3D.new()
		var caixa_l := BoxMesh.new()
		caixa_l.size = Vector3(0.30, 0.40, 0.30) * u
		corpo.mesh = caixa_l
		corpo.position = Vector3(lado * 1.28 * u,
				2.18 * u, 0.0)
		corpo.material_override = _material_cor(
				Color(0.92, 0.62, 0.28), 0.9)
		raiz.add_child(corpo)
		tri += 12
	if grande:
		var luz := OmniLight3D.new()
		luz.position = Vector3(1.28 * u, 2.18 * u, 0.0)
		luz.light_color = Color(1.0, 0.72, 0.40)
		luz.light_energy = 0.3
		luz.omni_range = 6.0
		raiz.add_child(luz)
		_luzes_lanterna.append(luz)
	_tri_arvore.append(tri)
	_tri_tipo["arvores"] = \
			int(_tri_tipo["arvores"]) + tri
	return raiz


func _plantar_arvores() -> void:
	# Sockets das folhas: 2 grandes ~5,2 m e
	# 4 medias ~3,6/3,2 m, por script (opcao B).
	var sockets := [
		[Vector3(-11.25, 0.0, -6.5), 5.2],
		[Vector3(6.8, 0.0, -0.5), 5.2],
		[Vector3(-11.25, 0.0, 1.6), 3.6],
		[Vector3(11.25, 0.0, 5.5), 3.6],
		[Vector3(-0.6, 2.76, -10.6), 3.2],
		[Vector3(2.9, 3.26, -8.6), 3.2],
	]
	for socket in sockets:
		var pos: Vector3 = socket[0]
		var altura: float = socket[1]
		var arvore := _arvore_script(altura,
				altura > 4.5)
		arvore.position = pos
		arvore.rotation.y = _rng.randf_range(0.0, PI)
		add_child(arvore)
		_arvores.append(arvore)
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var cilindro := CylinderShape3D.new()
		cilindro.radius = 0.45 * altura / 5.2
		cilindro.height = altura * 0.55
		forma.shape = cilindro
		forma.position = pos + Vector3(
				0.0, altura * 0.275, 0.0)
		corpo.add_child(forma)
		add_child(corpo)


# ---------- montagem ----------

func _material_regiao(regiao: String,
		cor: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_TRIPLANAR
	mat.set_shader_parameter("atlas", load(ATLAS))
	mat.set_shader_parameter("regiao",
			float(REGIOES[regiao]))
	mat.set_shader_parameter("escala", ESCALAS[regiao])
	var tinta := cor
	if regiao == "grama":
		tinta = cor * Color(0.80, 0.90, 0.76)
	elif regiao == "caminho":
		tinta = cor * Color(0.90, 0.84, 0.74)
	mat.set_shader_parameter("tinta", tinta)
	return mat


func _chave_peca(peca: Array) -> String:
	var t: Vector3 = peca[2]
	var c: Color = peca[3]
	return "%s|%.3f,%.3f,%.3f|%.2f,%.2f,%.2f" % [
			peca[0], t.x, t.y, t.z, c.r, c.g, c.b]


func biblioteca() -> MeshLibrary:
	if _biblioteca:
		return _biblioteca
	var caminho := "res://laboratorio_visual/ilha/" \
			+ "setor_mesh_library.res"
	if ResourceLoader.exists(caminho):
		_biblioteca = load(caminho) as MeshLibrary
		if _biblioteca and _biblioteca.get_item_list() \
				.size() > 0:
			return _biblioteca
	_biblioteca = MeshLibrary.new()
	var vistos := {}
	for peca in _modulares:
		var chave := _chave_peca(peca)
		if vistos.has(chave):
			continue
		vistos[chave] = true
		var id := _biblioteca.get_last_unused_item_id()
		_biblioteca.create_item(id)
		_biblioteca.set_item_name(id, chave)
		var caixa := BoxMesh.new()
		caixa.size = peca[2]
		caixa.material = _material_regiao(
				peca[0], peca[3])
		_biblioteca.set_item_mesh(id, caixa)
	return _biblioteca


func _montar_gridmap() -> void:
	# Classe 1: pecas retas/modulares no GridMap.
	_gridmap = GridMap.new()
	_gridmap.name = "SetorGridMap"
	_gridmap.mesh_library = biblioteca()
	_gridmap.cell_size = Vector3(0.025, 0.025, 0.025)
	_gridmap.cell_center_x = false
	_gridmap.cell_center_y = false
	_gridmap.cell_center_z = false
	add_child(_gridmap)
	for peca in _modulares:
		var id := _biblioteca.find_item_by_name(
				_chave_peca(peca))
		if id < 0:
			continue
		var centro: Vector3 = peca[1]
		var celula := Vector3i(
				roundi(centro.x / 0.025),
				roundi(centro.y / 0.025),
				roundi(centro.z / 0.025))
		_gridmap.set_cell_item(celula, id)


func _multimesh_simples(nome: String, malha: Mesh,
		transforms: Array, cor: Color) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	mmi.material_override = _material_cor(cor)
	mmi.cast_shadow = GeometryInstance3D \
			.SHADOW_CASTING_SETTING_ON
	add_child(mmi)


func _montar_multimeshes() -> void:
	for regiao in _caixas:
		var lista: Array = _caixas[regiao]
		var mm := MultiMesh.new()
		mm.transform_format = \
				MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var caixa := BoxMesh.new()
		caixa.size = Vector3.ONE
		mm.mesh = caixa
		mm.instance_count = lista.size()
		for i in range(lista.size()):
			mm.set_instance_transform(i, lista[i][0])
			mm.set_instance_color(i, lista[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Setor_" + regiao
		mmi.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_TRIPLANAR
		mat.set_shader_parameter("atlas", load(ATLAS))
		mat.set_shader_parameter("regiao",
				float(REGIOES[regiao]))
		mat.set_shader_parameter("escala",
				ESCALAS[regiao])
		if regiao == "grama":
			mat.set_shader_parameter("tinta",
					Color(0.80, 0.90, 0.76))
		elif regiao == "caminho":
			mat.set_shader_parameter("tinta",
					Color(0.90, 0.84, 0.74))
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D \
				.SHADOW_CASTING_SETTING_ON
		add_child(mmi)


	var cil := CylinderMesh.new()
	cil.top_radius = 0.42
	cil.bottom_radius = 0.5
	cil.height = 1.0
	cil.radial_segments = 8
	_multimesh_simples("CogumelosCaule", cil,
			_caule_cogumelo, Color(0.93, 0.86, 0.74))
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 8
	esfera.rings = 4
	_multimesh_simples("CogumelosChapeu", esfera,
			_chapeu_cogumelo, Color(0.80, 0.24, 0.18))
	var pinta := BoxMesh.new()
	pinta.size = Vector3.ONE
	_multimesh_simples("CogumelosPintas", pinta,
			_pintas_cogumelo, Color(0.97, 0.93, 0.84))
	# Triangulos medidos: caule cil 8 seg = 32,
	# chapeu esfera 8x4 = 64, 5 pintas caixa = 60;
	# ~156 tri por cogumelo (teto 300/prop).
	_tri_tipo["props"] = int(_tri_tipo["props"]) \
			+ _chapeu_cogumelo.size() * 156 \
			+ _estalactites.size() * 24
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 8
	_multimesh_simples("Estalactites", cone,
			_estalactites, Color(0.62, 0.64, 0.70))


func _montar_colisores() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "ColisoresSetor"
	add_child(corpo)
	for item in _colisores:
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = item[1]
		forma.shape = caixa
		forma.position = item[0]
		forma.rotation = item[2]
		corpo.add_child(forma)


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


func _process(delta: float) -> void:
	_tempo += delta
	for i in range(_arvores.size()):
		_arvores[i].rotation.z = \
				sin(_tempo * 0.9 + i * 1.7) * 0.012
	if _pivo_lanterna:
		_pivo_lanterna.rotation.z = \
				sin(_tempo * 1.6) * 0.10
		_pivo_lanterna.rotation.x = \
				sin(_tempo * 1.25 + 0.7) * 0.06


# ---------- vistas e auditoria ----------

func _definir_noite(noite: bool) -> void:
	if noite:
		_ambiente.background_color = \
				Color(0.05, 0.08, 0.18)
		_ambiente.ambient_light_color = \
				Color(0.30, 0.38, 0.58)
		_ambiente.ambient_light_energy = 0.55
		_sol.light_energy = 0.22
		_sol.light_color = Color(0.65, 0.75, 1.0)
		for luz in _luzes_lanterna:
			luz.light_energy = 2.4
	else:
		_ambiente.background_color = \
				Color(0.62, 0.78, 0.88)
		_ambiente.ambient_light_color = \
				Color(0.75, 0.82, 0.90)
		_ambiente.ambient_light_energy = 0.78
		_sol.light_energy = 1.05
		_sol.light_color = Color(1.0, 0.96, 0.88)
		for luz in _luzes_lanterna:
			luz.light_energy = 0.35


func _rotulo(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 96
	rotulo.pixel_size = 0.006
	rotulo.modulate = Color(0.10, 0.16, 0.28)
	rotulo.outline_size = 12
	rotulo.outline_modulate = Color(1, 1, 1, 0.85)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = pos
	_rotulos.add_child(rotulo)


func vista(nome: String) -> void:
	for filho in _rotulos.get_children():
		filho.queue_free()
	_definir_noite(nome == "noite")
	_nino.visible = nome in ["caverna", "rota",
			"escala", "noite"]
	match nome:
		"iso", "noite":
			_nino.position = SPAWN
			_cam.size = 27.0
			_apontar(Vector3(21.0, 19.0, 21.0),
					Vector3(0.0, 0.4, 0.0))
		"frente":
			_cam.size = 15.5
			_apontar(Vector3(0.0, 3.0, 36.0),
					Vector3(0.0, 0.6, 0.0))
		"lateral":
			_cam.size = 15.5
			_apontar(Vector3(36.0, 3.0, 0.0),
					Vector3(0.0, 0.6, 0.0))
		"tras":
			_cam.size = 15.5
			_apontar(Vector3(0.0, 3.0, -36.0),
					Vector3(0.0, 0.6, 0.0))
		"topo":
			_cam.size = 25.5
			_apontar(Vector3(0.0, 38.0, 0.01),
					Vector3(0.0, 0.0, 0.0))
		"caverna":
			_nino.position = Vector3(1.8, 0.0, -4.55)
			_nino.rotation.y = PI
			_cam.size = 8.5
			_apontar(Vector3(-6.5, 5.0, 7.5),
					Vector3(1.8, 1.4, -6.0))
		"cachoeira":
			_cam.size = 11.5
			_apontar(Vector3(-14.0, 7.5, 6.0),
					Vector3(-4.2, 2.4, -7.0))
		"rota":
			_nino.position = Vector3(-6.6, 0.0, -2.55)
			_nino.rotation.y = PI
			_cam.size = 19.0
			_apontar(Vector3(15.0, 13.0, 17.0),
					Vector3(-2.0, 0.8, -2.0))
		"escala":
			_nino.position = SPAWN
			_rotulo("Setor 24 x 24 m",
					Vector3(-3.5, 7.2, -8.0))
			_rotulo("Nino 2,59 m",
					Vector3(1.4, 3.4, 7.6))
			_cam.size = 13.0
			_apontar(Vector3(11.0, 8.0, 17.0),
					Vector3(-0.5, 1.2, 2.0))


func _apontar(de: Vector3, para: Vector3) -> void:
	_cam.position = de
	_cam.look_at(para, Vector3.UP)


func aabb_setor() -> AABB:
	return _limites


func destinos() -> Dictionary:
	var saida := {}
	for regiao in _caixas:
		saida[regiao] = _caixas[regiao].size()
	for peca in _modulares:
		saida[peca[0]] = int(saida.get(peca[0], 0)) + 1
	return saida


func contagem() -> Dictionary:
	var caixas := _modulares.size()
	for regiao in _caixas:
		caixas += _caixas[regiao].size()
	return {
		"caixas": caixas,
		"modulares_gridmap": _modulares.size(),
		"itens_mesh_library":
				biblioteca().get_item_list().size(),
		"celulas_gridmap":
				_gridmap.get_used_cells().size()
				if _gridmap else 0,
		"cogumelos": _chapeu_cogumelo.size(),
		"estalactites": _estalactites.size(),
		"triangulos_caixas": caixas * 12,
		"colisores": _colisores.size(),
		"arvores": _arvores.size(),
		"regioes": _caixas.size(),
		"aglomerados_rocha": _aglomerados_rocha,
		"planos_agua": _planos_agua,
		"tri_por_tipo": _tri_tipo.duplicate(),
		"tri_por_arvore": _tri_arvore.duplicate(),
		"tri_total": _tri_tipo.values().reduce(
				func(a, b): return a + b, 0),
	}
