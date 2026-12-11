extends Node
## Motor da sonda de rota (Fase 2, produção).
## Adaptação do motor_sonda_etapa5.gd (Etapa 5, laboratório) à
## cena integrada: main.tscn com o setor a offset +46 X (a
## exploração usava +26 X, dentro da ilha 60x60) e a ponte nova
## (tabuleiro x 29,5..39,5 a y=2,7). O Nino é filho direto da
## raiz ("Nino", não "Ilha/Nino").
## - Corpo de prova com a cápsula EXATA do Nino em jogo:
##   r=0,25 h=1,7 × escala 1,3 do nó em main.tscn → r=0,325,
##   h=2,21. É o corpo de prova que decide se o percurso é
##   transitável.
## - A sonda só é criada 5 frames de física DEPOIS de o Nino
##   ser teleportado para longe do spawn: se a sonda nascesse no
##   mesmo frame no mesmo lugar do Nino, a separação da física
##   atirava-a para longe (Etapa 5).
## - DESVIO (novo na Fase 2): a ilha 60x60 tem nós de recurso
##   COM colisão na reta z=0 — pedra a (4,1,0) e a (25,1,0),
##   mesmo no caminho do spawn para a ponte. A sonda, com
##   direção fixa, para encostada à face do nó (velocidade a
##   zero, como os cantos da Etapa 5). Se ficar parada 1 s, faz
##   um desvio lateral de 0,5 s (alterna norte/sul) e retoma a
##   busca — só lógica da sonda, nada do jogo. Um jogador com
##   joystick contorna o nó à vista.
## - Percurso (34 waypoints, contínuo, ida e volta): spawn →
##   ponte → costa do setor → sul da rampa do planalto → rampa
##   → patamar → OESTE do planalto (fora do teto da caverna)
##   → topo → descida → BRECHA OESTE (entrada das ruínas,
##   z 2,0..3,0) → corredor x=48,0 → arco → porta → interior
##   (baú) → saída → ponte → spawn. Coordenadas globais
##   (setor com offset +46 X: as do lab +20 em X).
## - Depois: demonstração do Nino real a andar para leste na
##   costa sul do setor (44,1,5,5) até ao limite leste 55,0.
## A medição de draw calls NÃO é feita aqui: em --headless
## não há frames renderizados e os contadores ficam a 0.
## Mede-se à parte com sonda_etapa4.gd sob Xvfb (câmara do jogo).
## Só corre quando este nó é adicionado à cena (pela sonda).

const SPEED := 5.0
const GRAVITY := 20.0
const TEMPO_LIMITE_WP := 10.0
const PARADO_LIMITE := 60
const DESVIO_FRAMES := 30

var concluido := false
var medicao_pronta := false
var _sonda: CharacterBody3D
var _nino: CharacterBody3D
var _fase := "espera"
var _espera := 5
var _idx := 0
var _tempo_wp := 0.0
var _pontos: Array = []
var _resultados: Array = []
var _nino_t := 0.0
var _nino_max_x := -999.0
var _nino_amostras: Array = []
var _log_t := 0
var _ultima_pos := Vector3.ZERO
var _parado := 0
var _desvio := 0
var _desvio_lado := 1.0


func _ready() -> void:
	var raiz := get_parent() as Node3D
	_nino = raiz.get_node_or_null("Nino") as CharacterBody3D
	if _nino == null:
		push_error("motor_sonda_fase2: Nino não encontrado")
		concluido = true
		return
	# O Nino fica fora do caminho da sonda (dentro do clamp).
	_nino.position = Vector3(-10, 1.0, 10)
	_nino.velocity = Vector3.ZERO
	print("motor_sonda_fase2: Nino teleportado para (-10,1,10); sonda nasce em 5 frames")


func _criar_sonda() -> void:
	var raiz := get_parent() as Node3D
	_sonda = CharacterBody3D.new()
	_sonda.name = "SondaRota"
	var cs := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = 0.325
	forma.height = 2.21
	cs.shape = forma
	cs.position = Vector3(0, 1.105, 0)
	_sonda.add_child(cs)
	var vis := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.6, 2.2, 0.6)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.1)
	vis.mesh = caixa
	vis.material_override = mat
	vis.position = Vector3(0, 1.1, 0)
	_sonda.add_child(vis)
	_sonda.position = Vector3(0, 1.0, 0)
	raiz.add_child(_sonda)
	# Waypoints: [nome, pos, y_min, y_max].
	# Coordenadas globais (setor com offset +46 X).
	_pontos = [
		["Ilha leste", Vector3(27.0, 1.0, 0.0), 0.6, 1.4],
		["Rampa ilha", Vector3(28.03, 1.85, 0.0), 1.45, 2.25],
		["Ponte meio", Vector3(34.5, 2.7, 0.0), 2.3, 3.1],
		["Rampa setor", Vector3(40.97, 1.85, 0.0), 1.45, 2.25],
		["Costa setor", Vector3(42.5, 1.0, 0.0), 0.6, 1.4],
		["Sudeste da rampa", Vector3(46.6, 1.0, 2.6), 0.6, 1.4],
		["Sul da rampa", Vector3(45.3, 1.0, 2.8), 0.6, 1.4],
		["Rampa planalto", Vector3(45.3, 1.5, 0.825), 1.2, 1.9],
		["Patamar", Vector3(45.3, 2.02, -1.125), 1.7, 2.3],
		["Oeste do planalto", Vector3(42.5, 2.0, -1.5), 1.7, 2.3],
		["Topo planalto", Vector3(41.0, 2.0, -3.0), 1.7, 2.3],
		["Oeste do planalto (volta)", Vector3(42.5, 2.0, -1.5), 1.7, 2.3],
		["Patamar (descida)", Vector3(45.3, 2.02, -1.125), 1.7, 2.3],
		["Rampa (descida)", Vector3(45.3, 1.5, 0.825), 1.2, 1.9],
		["Sul da rampa (descida)", Vector3(45.3, 1.0, 2.8), 0.6, 1.4],
		["Brecha oeste", Vector3(48.0, 1.0, 2.5), 0.6, 1.4],
		["Corredor ruínas", Vector3(48.0, 1.0, 0.5), 0.6, 1.4],
		["Sul do arco", Vector3(49.0, 1.0, 0.5), 0.6, 1.4],
		["Arco", Vector3(49.0, 1.0, -0.5), 0.6, 1.4],
		["Corredor da porta", Vector3(49.0, 1.0, -1.2), 0.6, 1.4],
		["Porta da caverna", Vector3(49.0, 1.0, -2.0), 0.6, 1.4],
		["Interior (baú)", Vector3(49.0, 1.0, -7.0), 0.6, 1.4],
		["Porta (saída)", Vector3(49.0, 1.0, -2.0), 0.6, 1.4],
		["Corredor (saída)", Vector3(49.0, 1.0, -1.2), 0.6, 1.4],
		["Arco (saída)", Vector3(49.0, 1.0, -0.5), 0.6, 1.4],
		["Sul do arco (saída)", Vector3(49.0, 1.0, 0.5), 0.6, 1.4],
		["Corredor (volta)", Vector3(47.85, 1.0, 0.5), 0.6, 1.4, 0.1],
		["Brecha oeste (volta)", Vector3(47.85, 1.0, 2.5), 0.6, 1.4, 0.1],
		["Sul da rampa (volta)", Vector3(45.3, 1.0, 2.8), 0.6, 1.4],
		["Costa setor (volta)", Vector3(42.5, 1.0, 0.0), 0.6, 1.4],
		["Rampa setor (volta)", Vector3(40.97, 1.85, 0.0), 1.45, 2.25],
		["Ponte meio (volta)", Vector3(34.5, 2.7, 0.0), 2.3, 3.1],
		["Rampa ilha (volta)", Vector3(28.03, 1.85, 0.0), 1.45, 2.25],
		["Spawn (volta)", Vector3(0.0, 1.0, 0.0), 0.6, 1.4],
	]
	_fase = "rota"
	_ultima_pos = _sonda.position
	print("motor_sonda_fase2: rota com ", _pontos.size(), " waypoints; corpo de prova r=0,325 h=2,21; Nino em ", _nino.position)


func _physics_process(delta: float) -> void:
	if concluido:
		return
	match _fase:
		"espera":
			_espera -= 1
			if _espera <= 0:
				_criar_sonda()
		"rota":
			_passo_rota(delta)
		"nino":
			_passo_nino(delta)


func _passo_rota(delta: float) -> void:
	_log_t += 1
	if _idx >= _pontos.size():
		print("motor_sonda_fase2: ROTA COMPLETA — ", _resultados.size(), " waypoints")
		for r in _resultados:
			print("  ", r)
		_fase = "nino"
		_nino_t = 0.0
		_nino_max_x = -999.0
		_nino_amostras.clear()
		_nino.position = Vector3(44.0, 1.0, 5.5)
		_nino.velocity = Vector3.ZERO
		Input.action_press("move_right")
		print("motor_sonda_fase2: demonstração do limite leste — Nino a (44,1,5,5), na costa sul do setor, a andar para leste")
		return
	var wp: Array = _pontos[_idx]
	var alvo: Vector3 = wp[1]
	_tempo_wp += delta
	var d := alvo - _sonda.position
	var dh := Vector3(d.x, 0, d.z)
	var dist_h := dh.length()
	# Tolerância de chegada por waypoint (5.º elemento, omissão
	# 0,6 m): o corredor entre o bloco caído A e o altar tem
	# 0,7 m e a sonda 0,65 m — na volta, a sonda tem de estar
	# a x<=47,95 antes de descer, senão encrava no canto
	# noroeste do altar (Etapa 5).
	var tol := 0.6
	if wp.size() > 4:
		tol = float(wp[4])
	if _log_t % 60 == 0:
		print("motor_sonda_fase2: a caminho de ", wp[0], " pos=", _sonda.position, " dist_h=%.2f" % dist_h)
	var chegou := dist_h < tol and _sonda.position.y >= float(wp[2]) and _sonda.position.y <= float(wp[3])
	if chegou:
		_resultados.append("OK %s (%.1fs, pos=%s)" % [wp[0], _tempo_wp, str(_sonda.position)])
		print("motor_sonda_fase2: OK ", wp[0], " em %.1fs" % _tempo_wp)
		_idx += 1
		_tempo_wp = 0.0
		_parado = 0
		_desvio = 0
		return
	if _tempo_wp > TEMPO_LIMITE_WP:
		_resultados.append("BLOQUEADO %s (pos=%s, alvo=%s)" % [wp[0], str(_sonda.position), str(alvo)])
		print("motor_sonda_fase2: BLOQUEADO ", wp[0], " pos=", _sonda.position, " alvo=", alvo)
		_idx += 1
		_tempo_wp = 0.0
		_parado = 0
		_desvio = 0
		return
	# Desvio: parado 1 s (nó de recurso ou canto) → anda 0,5 s
	# para o lado (alterna norte/sul) e retoma a busca.
	if _desvio > 0:
		_desvio -= 1
		_sonda.velocity.x = 0.0
		_sonda.velocity.z = _desvio_lado * SPEED
	elif _sonda.position.distance_to(_ultima_pos) < 0.01:
		_parado += 1
		if _parado >= PARADO_LIMITE:
			_parado = 0
			_desvio = DESVIO_FRAMES
			_desvio_lado = -_desvio_lado
			print("motor_sonda_fase2: DESVIO lateral em ", wp[0], " pos=", _sonda.position, " lado=", _desvio_lado)
			_sonda.velocity.x = 0.0
			_sonda.velocity.z = _desvio_lado * SPEED
	else:
		_parado = 0
		var dir := dh.normalized() if dist_h > 0.05 else Vector3.ZERO
		_sonda.velocity.x = dir.x * SPEED
		_sonda.velocity.z = dir.z * SPEED
	_ultima_pos = _sonda.position
	if _sonda.is_on_floor():
		_sonda.velocity.y = -0.5
	else:
		_sonda.velocity.y -= GRAVITY * delta
	_sonda.move_and_slide()


func _passo_nino(delta: float) -> void:
	_nino_t += delta
	_nino_max_x = maxf(_nino_max_x, _nino.position.x)
	if int(_nino_t * 60.0) % 30 == 0 and _nino_amostras.size() < int(_nino_t * 2.0) + 1:
		_nino_amostras.append("t=%.1f pos=%s chão=%s" % [_nino_t, str(_nino.position), str(_nino.is_on_floor())])
	if _nino_t >= 9.0:
		Input.action_release("move_right")
		print("motor_sonda_fase2: LIMITE LESTE Nino — x máx atingido: %.2f (limite leste 55,0); amostras:" % _nino_max_x)
		for a in _nino_amostras:
			print("  ", a)
		medicao_pronta = true
