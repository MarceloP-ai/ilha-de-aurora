extends Node
## Motor da sonda de rota (Etapa 5, laboratório).
## - Corpo de prova com a cápsula EXATA do Nino em jogo:
##   r=0,25 h=1,7 × escala 1,3 do nó em main.tscn → r=0,325,
##   h=2,21 (topo da cabeça ~3,2 com o chão a y=1,0).
##   É o corpo de prova que decide se o percurso é transitável.
## - A sonda só é criada 5 frames de física DEPOIS de o Nino
##   ser teleportado para longe do spawn: se a sonda nascesse no
##   mesmo frame no mesmo lugar do Nino, a separação da física
##   atirava-a para longe (foi o que aconteceu na 1.ª corrida).
## - Percurso (33 waypoints, contínuo, ida e volta): spawn →
##   rampa da ilha → ponte → costa do setor → sul da rampa do
##   planalto → rampa → patamar → OESTE do planalto (fora do
##   teto da caverna) → topo → descida → BRECHA OESTE (entrada
##   das ruínas, z 2,0..3,0) → corredor x=28,0 → arco → porta
##   → interior (baú) → saída → ponte → spawn.
##   A rampa do planalto NÃO se atravessa a nível do chão: os
##   lados da rampa são paredes para quem vem de oeste/leste
##   (caixa inclinada 1,2 m de largura); entra-se nela só pela
##   ponta sul (z=2,325).
##   O teto da caverna (lajes e colisor y 3,5..4,0, x local
##   -2..8, z -8..-2) paira SOBRE o planalto: o Nino (2,21 m,
##   cabeça a 4,21 com os pés a 2,0) não cabe debaixo dele — o
##   waypoint "Topo planalto" a (25,3,-2,5) é inalcançável a pé.
##   O topo só é transitável FORA da pegada do teto (a oeste
##   de x local -2,75). A rota sobe ao topo pelo oeste.
##   A brecha da parede oeste (z 2,0..3,0) estava bloqueada
##   pela fogueira apagada (27,5,3,0): a janela entre West_B
##   (z=2,0) e a fogueira (z=2,55) tinha 0,55 m — a sonda tem
##   0,65 m. CORRIGIDO no lab (ruinas.gd): a fogueira mudou
##   0,5 m para sul, para (1,5; 3,5) local, e a brecha ficou
##   livre. A volta pelo sul (z=5,3) foi abandonada: a subida
##   a x=31,3 encrava entre o BlocoCaido_B e a ColunaQuebrada
##   (vão de 0,29 m). A rota entra pela brecha, como a Etapa 3
##   desenhou, e sobe pelo corredor x=28,0 (0,7 m entre o
##   bloco caído A e o altar — a sonda desliza nas faces).
##   Armadilha medida (diag_deslize.gd): a sonda a apontar
##   para (31,3, 4,5) ficou presa no canto sudoeste da
##   ParedeOeste_C (26,25, 4,0) com velocidade (0,0,0) — o
##   contacto no canto tem normal diagonal e anula o deslize.
##   Um jogador com joystick contorna o canto à vista; a
##   sonda, com direção fixa, não.
##   A medição de draw calls NÃO é feita aqui: em --headless
##   não há frames renderizados e os contadores ficam a 0.
##   Mede-se à parte com sonda_etapa4.gd sob Xvfb.
## - Depois: demonstração do clamp do Nino (island_limit 12,5;
##   na exploração, island_limit_east 35,0 — Tarefa 5D):
##   teleporta o Nino para (24, 1, 5,5), na costa sul do setor,
##   e simula "andar para leste" com Input.action_press(
##   "move_right"), registando (t, x, y, z, no_chão) a cada
##   0,5 s. A demonstração dura 9 s: acordar (~1,5 s) +
##   atravessar até x=35,0 a 5 m/s. (A via z=0, usada na
##   Etapa 5, já não serve: o Nino bate no LADO da rampa do
##   planalto a x≈24,4 — geometria pré-existente da Etapa 3.)
## - Por fim: mede draw calls da cena combinada com uma câmara
##   de vista geral (medido em _process, 30 frames depois de a
##   câmara ficar current, para a renderização acontecer).
##   Tudo rotulado como VM no relatório.
## Só corre quando este nó é adicionado à cena (pela sonda).

const SPEED := 5.0
const GRAVITY := 20.0
const TEMPO_LIMITE_WP := 10.0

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
var _medir_t := 0
var _cam_vista: Camera3D
var _log_t := 0


func _ready() -> void:
	var raiz := get_parent() as Node3D
	_nino = raiz.get_node_or_null("Ilha/Nino") as CharacterBody3D
	if _nino == null:
		push_error("motor_sonda: Nino não encontrado")
		concluido = true
		return
	# O Nino fica fora do caminho da sonda (dentro do clamp).
	_nino.position = Vector3(-10, 1.0, 10)
	_nino.velocity = Vector3.ZERO
	print("motor_sonda: Nino teleportado para (-10,1,10); sonda nasce em 5 frames")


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
	# Coordenadas globais (setor com offset +26 X).
	_pontos = [
		["Ilha leste", Vector3(9.0, 1.0, 0.0), 0.6, 1.4],
		["Rampa ilha", Vector3(10.03, 1.85, 0.0), 1.45, 2.25],
		["Ponte meio", Vector3(15.5, 2.7, 0.0), 2.3, 3.1],
		["Rampa setor", Vector3(20.97, 1.85, 0.0), 1.45, 2.25],
		["Costa setor", Vector3(22.5, 1.0, 0.0), 0.6, 1.4],
		["Sudeste da rampa", Vector3(26.6, 1.0, 2.6), 0.6, 1.4],
		["Sul da rampa", Vector3(25.3, 1.0, 2.8), 0.6, 1.4],
		["Rampa planalto", Vector3(25.3, 1.5, 0.825), 1.2, 1.9],
		["Patamar", Vector3(25.3, 2.02, -1.125), 1.7, 2.3],
		["Oeste do planalto", Vector3(22.5, 2.0, -1.5), 1.7, 2.3],
		["Topo planalto", Vector3(21.0, 2.0, -3.0), 1.7, 2.3],
		["Oeste do planalto (volta)", Vector3(22.5, 2.0, -1.5), 1.7, 2.3],
		["Patamar (descida)", Vector3(25.3, 2.02, -1.125), 1.7, 2.3],
		["Rampa (descida)", Vector3(25.3, 1.5, 0.825), 1.2, 1.9],
		["Sul da rampa (descida)", Vector3(25.3, 1.0, 2.8), 0.6, 1.4],
		["Brecha oeste", Vector3(28.0, 1.0, 2.5), 0.6, 1.4],
		["Corredor ruínas", Vector3(28.0, 1.0, 0.5), 0.6, 1.4],
		["Sul do arco", Vector3(29.0, 1.0, 0.5), 0.6, 1.4],
		["Arco", Vector3(29.0, 1.0, -0.5), 0.6, 1.4],
		["Corredor da porta", Vector3(29.0, 1.0, -1.2), 0.6, 1.4],
		["Porta da caverna", Vector3(29.0, 1.0, -2.0), 0.6, 1.4],
		["Interior (baú)", Vector3(29.0, 1.0, -7.0), 0.6, 1.4],
		["Porta (saída)", Vector3(29.0, 1.0, -2.0), 0.6, 1.4],
		["Corredor (saída)", Vector3(29.0, 1.0, -1.2), 0.6, 1.4],
		["Arco (saída)", Vector3(29.0, 1.0, -0.5), 0.6, 1.4],
		["Sul do arco (saída)", Vector3(29.0, 1.0, 0.5), 0.6, 1.4],
		["Corredor (volta)", Vector3(27.85, 1.0, 0.5), 0.6, 1.4, 0.1],
		["Brecha oeste (volta)", Vector3(27.85, 1.0, 2.5), 0.6, 1.4, 0.1],
		["Sul da rampa (volta)", Vector3(25.3, 1.0, 2.8), 0.6, 1.4],
		["Costa setor (volta)", Vector3(22.5, 1.0, 0.0), 0.6, 1.4],
		["Rampa setor (volta)", Vector3(20.97, 1.85, 0.0), 1.45, 2.25],
		["Ponte meio (volta)", Vector3(15.5, 2.7, 0.0), 2.3, 3.1],
		["Rampa ilha (volta)", Vector3(10.03, 1.85, 0.0), 1.45, 2.25],
		["Spawn (volta)", Vector3(0.0, 1.0, 0.0), 0.6, 1.4],
	]
	_fase = "rota"
	print("motor_sonda: rota com ", _pontos.size(), " waypoints; corpo de prova r=0,325 h=2,21; Nino em ", _nino.position)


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


func _process(_delta: float) -> void:
	# A medição de draw calls é feita pela sonda (SceneTree), que
	# espera process_frames como a sonda da Etapa 4 — medir aqui
	# devolvia sempre 0 (a leitura em _process de um Node não via
	# o frame renderizado com a câmara nova).
	pass


func _passo_rota(delta: float) -> void:
	_log_t += 1
	if _idx >= _pontos.size():
		print("motor_sonda: ROTA COMPLETA — ", _resultados.size(), " waypoints")
		for r in _resultados:
			print("  ", r)
		_fase = "nino"
		_nino_t = 0.0
		_nino_max_x = -999.0
		_nino_amostras.clear()
		_nino.position = Vector3(24.0, 1.0, 5.5)
		_nino.velocity = Vector3.ZERO
		Input.action_press("move_right")
		print("motor_sonda: demonstração do clamp — Nino a (24,1,5,5), na costa sul do setor, a andar para leste")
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
	# a x<=27,95 antes de descer, senão encrava no canto
	# noroeste do altar (duas faces não paralelas anulam a
	# velocidade; faces paralelas só deslizam).
	var tol := 0.6
	if wp.size() > 4:
		tol = float(wp[4])
	if _log_t % 60 == 0:
		print("motor_sonda: a caminho de ", wp[0], " pos=", _sonda.position, " dist_h=%.2f" % dist_h)
	var chegou := dist_h < tol and _sonda.position.y >= float(wp[2]) and _sonda.position.y <= float(wp[3])
	if chegou:
		_resultados.append("OK %s (%.1fs, pos=%s)" % [wp[0], _tempo_wp, str(_sonda.position)])
		print("motor_sonda: OK ", wp[0], " em %.1fs" % _tempo_wp)
		_idx += 1
		_tempo_wp = 0.0
		return
	if _tempo_wp > TEMPO_LIMITE_WP:
		_resultados.append("BLOQUEADO %s (pos=%s, alvo=%s)" % [wp[0], str(_sonda.position), str(alvo)])
		print("motor_sonda: BLOQUEADO ", wp[0], " pos=", _sonda.position, " alvo=", alvo)
		_idx += 1
		_tempo_wp = 0.0
		return
	var dir := dh.normalized() if dist_h > 0.05 else Vector3.ZERO
	_sonda.velocity.x = dir.x * SPEED
	_sonda.velocity.z = dir.z * SPEED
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
		print("motor_sonda: CLAMP Nino — x máx atingido: %.2f (limite leste 35,0); amostras:" % _nino_max_x)
		for a in _nino_amostras:
			print("  ", a)
		_fase = "medir"
		_cam_vista = Camera3D.new()
		_cam_vista.position = Vector3(31, 30, 17)
		_cam_vista.rotation = Vector3(-0.7853982, 0.7853982, 0)
		_cam_vista.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam_vista.size = 30.0
		_cam_vista.far = 100.0
		_cam_vista.current = true
		get_parent().add_child(_cam_vista)
		print("motor_sonda: câmara de vista geral ligada (size 30)")
		medicao_pronta = true
