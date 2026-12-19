extends Node3D
## Lobo noturno — mecânica aprovada integrada ao jogo base
## (2026-12-17). Modelo de poucas caixas em
## lobo_noturno_modelo.gd, gerado estritamente da folha
## 408953_23_t70g.png. Sem combate e sem perda de itens:
## surge ao escurecer fora da vista com uivo, ronda a ~11 m
## farejando, recua de fogueira acesa (7,0 m), tocha na mão
## (6,5 m) e abrigo (4,5 m), rosna a 8 m e 5,5 m e, com o
## Nino exposto no escuro, aproxima até capturar em ~20 s
## de exposição (primeira noite: espera 25 s e captura em
## ~26,4 s) — desmaio leve reutilizando warmth.gd, acordar
## de manhã sem perder nada. Foge ao amanhecer para fora da
## vista e deixa pegadas que ficam de manhã (guardadas no
## save). Chuva/equipamento viking/osso das simulações da
## prévia NÃO entram: não foram decididos.
## Pacote natural (2026-12-17): farejar parando com poeira
## nas narinas, rondar em círculo parando para olhar,
## orelhas viradas para o Nino, cauda tensa/ronda/entre as
## pernas, recuo de costas do fogo, sacudir o pelo na chuva
## e uivo final ao amanhecer — só comportamento visual, sem
## mudar mecânica, tempos, raios nem captura.

const Modelo := preload("res://scripts/lobo_noturno_modelo.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")

const RAIO_RONDA := 11.0
const RAIO_FOGUEIRA := 7.0
const RAIO_TOCHA := 6.5
const RAIO_ABRIGO := 4.5
const ROSNADO_1 := 8.0
const ROSNADO_2 := 5.5
const DIST_SPAWN := 23.5
const ESPERA_NORMAL := 6.0
const ESPERA_PRIMEIRA := 25.0
const VEL_APROXIMA := 0.44
const VEL_APROXIMA_PRIMEIRA := 0.40
const VEL_RONDA := 1.6
const VEL_FUGA := 2.6
const DIST_CAPTURA := 1.55
const MAX_PEGADAS := 96

var _nino: Node3D = null
var _day_night: Node = null
var _placement: Node = null
var _resources: Node = null
var _warmth: Node = null
var _missions: Node = null
var _main: Node = null
var _camera: Camera3D = null

var _lobo: Node3D = null
var _ativo := false
var _estado := "inativo"  # aproximar|rondar|esperar|perseguir|recuar|fugir
var _tempo := 0.0
var _espera := 0.0
var _exposicao := 0.0
var _primeira_noite := true
var _noites_vistas := 0
var _noite_em_curso := false
var _rosnou := {}
var _rosnar_t := 0.0
var _angulo_ronda := 0.0
var _sentido_ronda := 1.0
var _alvo_fuga := Vector2.ZERO
var _fuga_t := 0.0
var _passo_dist := 0.0
var _pegada_dist := 0.0
var _lado_pegada := 1.0
var _pegadas: Array = []  # [x, z, rot]
var _pegadas_mm: MultiMesh = null
var _sons := {}
var _ultima_protecao := ""
var _spawn_dist := 0.0
var _capturou := false
var _caminho: Array[Vector2] = []
var _caminho_alvo := Vector2.INF
var _base_solida := PackedByteArray()
# Pacote natural: contadores e temporizadores só visuais.
var _comportamento := ""
var _farejar_t := 0.0
var _proximo_farejo := 4.0
var _olhar_t := 0.0
var _proximo_olhar := 9.0
var _sacudir_t := 0.0
var _proxima_sacudida := 14.0
var _recuo_costas_t := 0.0
var _uivo_amanhecer_pendente := false
var _farejos := 0
var _olhares := 0
var _sacudidas := 0
var _recuos_costas := 0
var _uivos_amanhecer := 0


func setup(nino: Node3D, day_night: Node, placement: Node,
		resources: Node, warmth: Node, missions: Node,
		main_node: Node, camera: Camera3D) -> void:
	_nino = nino
	_day_night = day_night
	_placement = placement
	_resources = resources
	_warmth = warmth
	_missions = missions
	_main = main_node
	_camera = camera
	_lobo = Modelo.new()
	_lobo.name = "LoboNoturno"
	_lobo.visible = false
	add_child(_lobo)
	_criar_pegadas()
	_criar_sons()


# ---------- sons posicionais gerados em código ----------
func _wav(duracao: float, funcao: Callable) -> AudioStreamWAV:
	var taxa := 22050
	var dados := PackedByteArray()
	var n := int(duracao * taxa)
	dados.resize(n)
	for i in range(n):
		var t := float(i) / taxa
		var v: float = clampf(funcao.call(t, duracao), -1.0, 1.0)
		dados[i] = int(128.0 + v * 110.0)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = taxa
	stream.data = dados
	return stream


func _criar_sons() -> void:
	var uivo := _wav(1.6, func(t: float, d: float) -> float:
		var f := 520.0 + 260.0 * sin(PI * t / d)
		return sin(TAU * f * t) * sin(PI * t / d) * 0.7)
	var rosnado := _wav(0.9, func(t: float, d: float) -> float:
		return (sin(TAU * 82.0 * t) * 0.6
			+ sin(TAU * 55.0 * t) * 0.4) \
			* (0.7 + 0.3 * sin(TAU * 13.0 * t)) * sin(PI * t / d))
	var passo := _wav(0.14, func(t: float, _d: float) -> float:
		return sin(TAU * 95.0 * t) * exp(-t * 28.0) * 0.8)
	for nome in ["uivo", "rosnado", "passo"]:
		var p := AudioStreamPlayer3D.new()
		p.name = "SomLobo_" + nome
		p.stream = {"uivo": uivo, "rosnado": rosnado,
			"passo": passo}[nome]
		p.max_distance = 34.0
		p.unit_size = 6.0
		_lobo.add_child(p)
		_sons[nome] = p


func _som_ligado() -> bool:
	if _main != null and _main.has_method("is_sound_on"):
		return bool(_main.is_sound_on())
	return true


func tocar(nome: String) -> bool:
	if not _som_ligado() or not _sons.has(nome):
		return false
	(_sons[nome] as AudioStreamPlayer3D).play()
	return true


# ---------- pegadas (ficam de manhã, guardadas no save) ----------
func _criar_pegadas() -> void:
	_pegadas_mm = MultiMesh.new()
	_pegadas_mm.transform_format = MultiMesh.TRANSFORM_3D
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.015, 0.24)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.12, 0.09, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	_pegadas_mm.mesh = mesh
	_pegadas_mm.instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "PegadasLobo"
	mmi.multimesh = _pegadas_mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-42, -2, -26), Vector3(84, 14, 52))
	add_child(mmi)


func _atualizar_pegadas() -> void:
	_pegadas_mm.instance_count = _pegadas.size()
	for i in range(_pegadas.size()):
		var p: Array = _pegadas[i]
		var x := float(p[0])
		var z := float(p[1])
		var basis := Basis(Vector3.UP, float(p[2]))
		_pegadas_mm.set_instance_transform(i, Transform3D(basis,
			Vector3(x, _altura_chao(Vector2(x, z)) + 0.02, z)))


func _registar_pegada() -> void:
	var dir := Vector2(-sin(_lobo.rotation.y), -cos(_lobo.rotation.y))
	var lateral := Vector2(-dir.y, dir.x) * 0.16 * _lado_pegada
	_lado_pegada = -_lado_pegada
	var p := Vector2(_lobo.position.x, _lobo.position.z) + lateral
	if not _andavel(p):
		return
	_pegadas.append([p.x, p.y, _lobo.rotation.y])
	while _pegadas.size() > MAX_PEGADAS:
		_pegadas.pop_front()
	_atualizar_pegadas()


# ---------- terreno e obstáculos ----------
func _dentro_rect(p: Vector2, centro: Vector2, metade: Vector2,
		margem: float) -> bool:
	return absf(p.x - centro.x) <= metade.x + margem \
		and absf(p.y - centro.y) <= metade.y + margem


func _na_ponte(p: Vector2) -> bool:
	# Ponte em arco de madeira (posicao corrigida): o
	# lobo atravessa pelo retangulo rodado dentro das
	# guardas, como o Nino, sem entrar na agua.
	return Terreno.na_ponte(p)


func _altura_chao(p: Vector2) -> float:
	var h := Terreno.altura(p.x, p.y)
	if _na_ponte(p):
		# Altura pela formula do arco (coroa 1,815 m),
		# nao mais a altura fixa do tabuleiro plano.
		h = maxf(h, Terreno.altura_ponte(p))
	return h


func _andavel(p: Vector2) -> bool:
	# Dentro do mapa em L, fora da água do canal, sem declive
	# de parede e fora dos obstáculos: construções colocadas,
	# ruínas/templo, bosque, barco viking, destroços e
	# monolito. O lobo contorna; nunca atravessa.
	if Terreno.limitar_posicao(p.x, p.y) != p:
		return false
	var h := Terreno.altura(p.x, p.y)
	if h < 0.35:
		return false
	if not _na_ponte(p):
		if absf(p.x - Terreno.centro_canal(p.y)) < 3.4 \
				and h < Terreno.nivel_agua(p.y) + 0.14:
			return false
		if Terreno.declive(p.x, p.y) > 0.62:
			return false
	# Ruínas/templo (platô inteiro) e anexo do bosque.
	if Terreno.PLATO_RUINAS.grow(0.7).has_point(p):
		return false
	if Terreno.ANEXO_BOSQUE.grow(0.4).has_point(p):
		return false
	# Barco viking na praia sul e monolito/obelisco.
	if _dentro_rect(p, Vector2(14.5, 20.0), Vector2(6.0, 3.4), 0.5):
		return false
	if Vector2(p.x - Terreno.OBELISCO_POS.x,
			p.y - Terreno.OBELISCO_POS.z).length() < 1.6:
		return false
	for r in Cruzeiro.RESERVADAS:
		if _dentro_rect(p, r[0], r[1], 0.45):
			return false
	if _placement != null \
			and _placement.has_method("get_obstacle_rects"):
		for r in _placement.get_obstacle_rects():
			if _dentro_rect(p, r[0], r[1], 0.45):
				return false
	return true


func _livre_movimento(p: Vector2) -> bool:
	# Como _andavel mas sem o declive pontual: a grelha A*
	# já evita células íngremes; entre centros livres o
	# lobo sobe a encosta seguindo a altura do terreno.
	if Terreno.limitar_posicao(p.x, p.y) != p:
		return false
	var h := Terreno.altura(p.x, p.y)
	if h < 0.35:
		return false
	if not _na_ponte(p) and absf(p.x - Terreno.centro_canal(p.y)) < 3.4 \
			and h < Terreno.nivel_agua(p.y) + 0.14:
		return false
	if Terreno.PLATO_RUINAS.grow(0.7).has_point(p):
		return false
	if Terreno.ANEXO_BOSQUE.grow(0.4).has_point(p):
		return false
	if _dentro_rect(p, Vector2(14.5, 20.0), Vector2(6.0, 3.4), 0.5):
		return false
	if Vector2(p.x - Terreno.OBELISCO_POS.x,
			p.y - Terreno.OBELISCO_POS.z).length() < 1.6:
		return false
	for r in Cruzeiro.RESERVADAS:
		if _dentro_rect(p, r[0], r[1], 0.45):
			return false
	if _placement != null \
			and _placement.has_method("get_obstacle_rects"):
		for r in _placement.get_obstacle_rects():
			if _dentro_rect(p, r[0], r[1], 0.45):
				return false
	return true


func _segmento_livre(a: Vector2, b: Vector2) -> bool:
	var passos := maxi(1, int(a.distance_to(b) / 0.35))
	for i in range(1, passos + 1):
		if not _livre_movimento(a.lerp(b, float(i) / float(passos))):
			return false
	return true


func _celula(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)) + 24, 0, 63),
		clampi(int(floor(p.y)) + 24, 0, 47))


func _centro_celula(c: Vector2i) -> Vector2:
	return Vector2(float(c.x - 24) + 0.5, float(c.y - 24) + 0.5)


func _calcular_caminho(de: Vector2, para: Vector2) -> void:
	# A* em grelha de 1 m sobre o mapa real: contorna canal,
	# ruínas, bosque, barco e construções em vez de encravar
	# na margem. Base estática em cache; construções e
	# fogueiras entram como sólidos dinâmicos.
	_caminho.clear()
	_caminho_alvo = para
	if _base_solida.is_empty():
		_base_solida.resize(64 * 48)
		for j in range(48):
			for i in range(64):
				_base_solida[j * 64 + i] = 0 if _andavel(
					_centro_celula(Vector2i(i, j))) else 1
	var grade := AStarGrid2D.new()
	grade.region = Rect2i(0, 0, 64, 48)
	grade.cell_size = Vector2.ONE
	grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grade.update()
	for j in range(48):
		for i in range(64):
			if _base_solida[j * 64 + i] == 1:
				grade.set_point_solid(Vector2i(i, j), true)
	if _placement != null:
		for r in _placement.get_obstacle_rects():
			var c0 := _celula((r[0] as Vector2) - (r[1] as Vector2)
				- Vector2.ONE * 0.5)
			var c1 := _celula((r[0] as Vector2) + (r[1] as Vector2)
				+ Vector2.ONE * 0.5)
			for j in range(c0.y, c1.y + 1):
				for i in range(c0.x, c1.x + 1):
					grade.set_point_solid(Vector2i(i, j), true)
		if _estado != "fugir":
			for fp in _placement.get_fire_positions():
				var centro := Vector2(fp.x, fp.z)
				var c0 := _celula(centro - Vector2.ONE * RAIO_FOGUEIRA)
				var c1 := _celula(centro + Vector2.ONE * RAIO_FOGUEIRA)
				for j in range(c0.y, c1.y + 1):
					for i in range(c0.x, c1.x + 1):
						if _centro_celula(Vector2i(i, j)) \
								.distance_to(centro) < RAIO_FOGUEIRA:
							grade.set_point_solid(Vector2i(i, j), true)
	var inicio := _celula(de)
	var fim := _celula(para)
	grade.set_point_solid(inicio, false)
	if grade.is_point_solid(fim):
		# Alvo dentro de obstáculo (abrigo/ruínas/bosque):
		# termina na célula livre mais perto dele.
		var melhor := Vector2i(-1, -1)
		var melhor_d := 1.0e9
		for j in range(48):
			for i in range(64):
				if grade.is_point_solid(Vector2i(i, j)):
					continue
				var d := _centro_celula(Vector2i(i, j)).distance_to(para)
				if d < melhor_d:
					melhor_d = d
					melhor = Vector2i(i, j)
		if melhor.x < 0:
			return
		fim = melhor
	for c in grade.get_id_path(inicio, fim, true):
		_caminho.append(_centro_celula(c))
	if not _caminho.is_empty():
		_caminho.pop_front()


func _mover_para(alvo: Vector2, velocidade: float, delta: float,
		dist_minima_alvo: float = 0.0,
		centro_minima := Vector2.INF) -> float:
	# Move em direção ao alvo com desvio: testa direções em
	# leque e escolhe a livre que mais aproxima sem entrar
	# em obstáculo/água nem passar da distância mínima.
	var atual := Vector2(_lobo.position.x, _lobo.position.z)
	if atual.distance_to(alvo) > 1.4 and (_caminho.is_empty()
			or _caminho_alvo.distance_to(alvo) > 2.0):
		_calcular_caminho(atual, alvo)
	while not _caminho.is_empty() \
			and atual.distance_to(_caminho[0]) < 0.55:
		_caminho.pop_front()
	var destino := alvo
	if not _caminho.is_empty() and atual.distance_to(alvo) > 1.4:
		destino = _caminho[0]
	var para_alvo := destino - atual
	var dist := para_alvo.length()
	if dist < 0.001:
		return 0.0
	var passo := minf(velocidade * delta, dist)
	var dir_base := para_alvo / dist
	var melhor := atual
	var melhor_pontos := -1.0e9
	for desvio in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0]:
		var dir := dir_base.rotated(desvio)
		var cand := atual + dir * passo
		if not _segmento_livre(atual, cand):
			continue
		var nova_dist := cand.distance_to(destino)
		var centro := alvo if centro_minima == Vector2.INF \
			else centro_minima
		var nova_dist_alvo := cand.distance_to(centro)
		if nova_dist_alvo < dist_minima_alvo - 0.001 \
				and nova_dist_alvo <= atual.distance_to(centro) + 0.001:
			continue
		# Fogueiras acesas repelem o próprio lobo (7,0 m),
		# mesmo quando o Nino está longe delas.
		var perto_fogo := false
		if _placement != null:
			for fp in _placement.get_fire_positions():
				var fogo := Vector2(fp.x, fp.z)
				if cand.distance_to(fogo) < RAIO_FOGUEIRA \
						and cand.distance_to(fogo) \
							<= atual.distance_to(fogo) + 0.001:
					perto_fogo = true
					break
		if perto_fogo and _estado != "fugir":
			continue
		var pontos := -nova_dist - absf(desvio) * 0.35
		if pontos > melhor_pontos:
			melhor_pontos = pontos
			melhor = cand
	if melhor == atual:
		return 0.0
	var andado := atual.distance_to(melhor)
	_lobo.position = Vector3(melhor.x,
		_altura_chao(melhor), melhor.y)
	var dir_mov := (melhor - atual) / andado
	var rot_alvo := atan2(-dir_mov.x, -dir_mov.y)
	_lobo.rotation.y = lerp_angle(_lobo.rotation.y, rot_alvo,
		clampf(delta * 5.0, 0.0, 1.0))
	_passo_dist += andado
	_pegada_dist += andado
	if _passo_dist >= 0.85:
		_passo_dist = 0.0
		tocar("passo")
	if _pegada_dist >= 1.2:
		_pegada_dist = 0.0
		_registar_pegada()
	return andado


func _ponto_fora_da_vista(distancia: float) -> Vector2:
	# Ponto andável longe do Nino e fora da câmara; prefere
	# os 23,5 m da mecânica e desce só se o mapa não der
	# (Nino no centro: a borda fica a menos disso).
	var centro := Vector2(_nino.position.x, _nino.position.z)
	var melhor := Vector2.INF
	var melhor_dist := -1.0
	for raio in [distancia, 21.0, 19.0, 17.0, 15.0]:
		for i in range(72):
			var ang := TAU * float(i) / 72.0
			var p: Vector2 = centro + Vector2(sin(ang), cos(ang)) * raio
			if not _andavel(p):
				continue
			if _camera != null and _camera.is_position_in_frustum(
					Vector3(p.x, Terreno.altura(p.x, p.y) + 1.0, p.y)):
				continue
			var d: float = p.distance_to(centro)
			# Preferir a mesma margem do canal que o Nino:
			# surgir do outro lado obriga a contornar até à
			# ponte e atrasa a ronda sem necessidade.
			var margem_nino := signf(centro.x
				- Terreno.centro_canal(centro.y))
			var margem_p := signf(p.x - Terreno.centro_canal(p.y))
			var pontos := d - (7.0 if margem_p != margem_nino
				and margem_nino != 0.0 else 0.0)
			# Evitar surgir no alto da montanha para um Nino
			# na praia: rota longa e íngreme atrasa a ronda.
			pontos -= maxf(0.0, _altura_chao(p)
				- _altura_chao(centro)) * 1.6
			pontos -= Terreno.declive(p.x, p.y) * 9.0
			if pontos > melhor_dist:
				melhor_dist = pontos
				melhor = p
		if melhor != Vector2.INF:
			return melhor
	return melhor


# ---------- proteção real do jogo ----------
func protecao_atual() -> Dictionary:
	# {"tipo": "abrigo"|"fogueira"|"tocha"|"", "raio": m}
	if _warmth != null and _warmth.has_method("is_sheltered_now") \
			and bool(_warmth.is_sheltered_now()):
		return {"tipo": "abrigo", "raio": RAIO_ABRIGO}
	if _placement != null:
		for fp in _placement.get_fire_positions():
			if Vector2(_nino.position.x - fp.x,
					_nino.position.z - fp.z).length() <= 6.0:
				return {"tipo": "fogueira", "raio": RAIO_FOGUEIRA}
	if _resources != null \
			and _resources.has_method("is_torch_equipped") \
			and bool(_resources.is_torch_equipped()):
		return {"tipo": "tocha", "raio": RAIO_TOCHA}
	return {"tipo": "", "raio": 0.0}


func _bloqueado() -> bool:
	# Menus/painéis/sono/desmaio: o lobo espera, como o frio.
	if _warmth != null and bool(_warmth.is_fainting()):
		return true
	if _missions != null and _missions.has_method("is_sleeping") \
			and bool(_missions.is_sleeping()):
		return true
	if _nino.has_method("is_sleeping") and bool(_nino.is_sleeping()):
		return true
	if _placement != null and bool(_placement.is_placing()):
		return true
	if _main != null and _main.has_method("is_inventory_open") \
			and bool(_main.is_inventory_open()):
		return true
	if _main != null and _main.has_method("is_settings_open") \
			and bool(_main.is_settings_open()):
		return true
	if _resources != null \
			and _resources.has_method("is_crafting_open") \
			and bool(_resources.is_crafting_open()):
		return true
	return false


func _e_noite() -> bool:
	if _day_night == null:
		return false
	var h: float = _day_night.get_hour()
	return (h >= 18.5 or h < 5.5) \
		and float(_day_night.get_night_factor()) > 0.55


func _surgir() -> void:
	var p := _ponto_fora_da_vista(DIST_SPAWN)
	if p == Vector2.INF:
		return
	_noites_vistas += 1
	_primeira_noite = _noites_vistas <= 1
	_noite_em_curso = true
	_capturou = false
	_pegadas.clear()
	_atualizar_pegadas()
	_lobo.position = Vector3(p.x, _altura_chao(p), p.y)
	_spawn_dist = p.distance_to(
		Vector2(_nino.position.x, _nino.position.z))
	_lobo.visible = true
	_ativo = true
	_estado = "aproximar"
	_espera = ESPERA_PRIMEIRA if _primeira_noite else ESPERA_NORMAL
	_exposicao = 0.0
	_rosnou = {}
	_farejar_t = 0.0
	_proximo_farejo = 4.0
	_olhar_t = 0.0
	_proximo_olhar = 9.0
	_sacudir_t = 0.0
	_proxima_sacudida = 14.0
	_recuo_costas_t = 0.0
	_uivo_amanhecer_pendente = false
	_lobo.call("definir_noite", true)
	tocar("uivo")
	if _resources != null and _resources.has_method("show_toast"):
		_resources.show_toast("Um uivo ao longe… algo ronda no escuro")


func _fugir() -> void:
	if not _ativo:
		return
	_uivo_amanhecer_pendente = true
	_estado = "fugir"
	_fuga_t = 0.0
	_alvo_fuga = _ponto_fora_da_vista(DIST_SPAWN)
	if _alvo_fuga == Vector2.INF:
		_alvo_fuga = Vector2(_lobo.position.x, _lobo.position.z)


func _desativar() -> void:
	_ativo = false
	_estado = "inativo"
	_noite_em_curso = false
	_lobo.visible = false
	_lobo.call("definir_noite", false)


func _capturar() -> void:
	_capturou = true
	_estado = "fugir"
	_fuga_t = 0.0
	_alvo_fuga = _ponto_fora_da_vista(DIST_SPAWN)
	if _warmth != null and _warmth.has_method("start_faint_lobo"):
		_warmth.start_faint_lobo()
	elif _resources != null:
		_resources.show_toast("O lobo alcançou o Nino…")


func _a_chover() -> bool:
	if _main != null and _main.has_method("get_clima"):
		var clima: Node = _main.get_clima()
		if clima != null and clima.has_method("is_raining"):
			return bool(clima.is_raining())
	return false


func _encarar_nino(delta: float, rapidez := 6.0) -> void:
	var dir := Vector2(_nino.position.x - _lobo.position.x,
		_nino.position.z - _lobo.position.z)
	if dir.length() > 0.01:
		_lobo.rotation.y = lerp_angle(_lobo.rotation.y,
			atan2(-dir.x, -dir.y), clampf(delta * rapidez, 0.0, 1.0))


func _process(delta: float) -> void:
	if _nino == null or _day_night == null:
		return
	_tempo += delta
	var noite := _e_noite()
	if noite and not _ativo and not _noite_em_curso:
		_surgir()
	if not _ativo:
		return
	if not noite and _estado != "fugir":
		_fugir()
	var nino2 := Vector2(_nino.position.x, _nino.position.z)
	var lobo2 := Vector2(_lobo.position.x, _lobo.position.z)
	var dist := lobo2.distance_to(nino2)
	var prot := protecao_atual()
	_ultima_protecao = String(prot["tipo"])
	var raio_prot := float(prot["raio"])
	var modo_pose := "parado"
	var orelha_alvo := 0.0
	var cauda_modo := "ronda"
	_comportamento = _estado
	_rosnar_t = maxf(0.0, _rosnar_t - delta)
	_farejar_t = maxf(0.0, _farejar_t - delta)
	_olhar_t = maxf(0.0, _olhar_t - delta)
	_sacudir_t = maxf(0.0, _sacudir_t - delta)

	match _estado:
		"aproximar":
			orelha_alvo = 1.0
			# Da borda fora da vista até rondar a ~11 m.
			var ang := atan2(lobo2.x - nino2.x, lobo2.y - nino2.y)
			_angulo_ronda = ang
			var alvo := nino2 + Vector2(sin(ang), cos(ang)) * RAIO_RONDA
			_mover_para(alvo, VEL_RONDA, delta,
				raio_prot if raio_prot > 0.0 else RAIO_RONDA - 0.3, nino2)
			modo_pose = "trote"
			if dist <= RAIO_RONDA + 0.4:
				_estado = "esperar"
		"esperar":
			# Ronda em círculo a ~11 m contornando o Nino,
			# parando periodicamente para farejar o chão e
			# para olhar; na chuva sacode o pelo molhado.
			# As pausas são só visuais: a espera conta igual.
			orelha_alvo = 1.0
			if _sacudir_t > 0.0:
				modo_pose = "sacudir"
				_comportamento = "sacudir"
			elif _farejar_t > 0.0:
				modo_pose = "farejar"
				_comportamento = "farejar"
			elif _olhar_t > 0.0:
				modo_pose = "olhar"
				_comportamento = "olhar"
				_encarar_nino(delta, 4.0)
			else:
				_proximo_farejo -= delta
				_proximo_olhar -= delta
				if _a_chover():
					_proxima_sacudida -= delta
				if _proxima_sacudida <= 0.0 and _a_chover():
					_sacudir_t = 0.9
					_proxima_sacudida = 18.0
					_sacudidas += 1
					modo_pose = "sacudir"
					_comportamento = "sacudir"
				elif _proximo_farejo <= 0.0:
					_farejar_t = 1.8
					_proximo_farejo = 7.0
					_farejos += 1
					modo_pose = "farejar"
					_comportamento = "farejar"
				elif _proximo_olhar <= 0.0:
					_olhar_t = 1.6
					_proximo_olhar = 11.0
					_olhares += 1
					modo_pose = "olhar"
					_comportamento = "olhar"
					_encarar_nino(delta, 4.0)
				else:
					_angulo_ronda += delta * 0.055 * _sentido_ronda
					var alvo := nino2 + Vector2(sin(_angulo_ronda),
						cos(_angulo_ronda)) * RAIO_RONDA
					var margem_nino := signf(nino2.x
						- Terreno.centro_canal(nino2.y))
					var margem_alvo := signf(alvo.x
						- Terreno.centro_canal(alvo.y))
					if not _livre_movimento(alvo) or (margem_nino != 0.0
							and margem_alvo != margem_nino):
						_sentido_ronda = -_sentido_ronda
						_angulo_ronda += delta * 0.11 * _sentido_ronda
						alvo = nino2 + Vector2(sin(_angulo_ronda),
							cos(_angulo_ronda)) * RAIO_RONDA
					_mover_para(alvo, 0.85, delta,
						raio_prot if raio_prot > 0.0 else RAIO_RONDA - 0.3, nino2)
					modo_pose = "trote"
					_comportamento = "circulo"
			if not _bloqueado():
				_espera -= delta
				if _espera <= 0.0:
					_estado = "perseguir"
		"perseguir":
			orelha_alvo = 1.0
			cauda_modo = "tensa"
			if raio_prot > 0.0:
				_exposicao = 0.0
				_recuo_costas_t = 1.4
				_recuos_costas += 1
				_estado = "recuar"
			elif _bloqueado():
				modo_pose = "farejar"
			else:
				var vel := VEL_APROXIMA_PRIMEIRA if _primeira_noite \
					else VEL_APROXIMA
				# Desvio por obstáculo/ponte não pode esticar
				# os ~20 s: trota mais rápido no contorno,
				# mantendo o ritmo de fecho da mecânica.
				if not _caminho.is_empty() and dist > DIST_CAPTURA:
					var comprimento := Vector2(_lobo.position.x,
						_lobo.position.z).distance_to(_caminho[0])
					for i in range(_caminho.size() - 1):
						comprimento += _caminho[i].distance_to(
							_caminho[i + 1])
					vel *= sqrt(clampf(comprimento
						/ maxf(dist - DIST_CAPTURA, 1.0), 1.0, 4.0))
				if dist <= RAIO_RONDA + 0.5:
					_exposicao += delta
				_mover_para(nino2, vel, delta)
				modo_pose = "trote"
				for limiar in [ROSNADO_1, ROSNADO_2]:
					if dist <= limiar and not _rosnou.has(limiar):
						_rosnou[limiar] = true
						_rosnar_t = 1.1
						tocar("rosnado")
						if _resources != null:
							_resources.show_toast(
								"O lobo está perto — procura fogo ou abrigo!")
				if dist <= DIST_CAPTURA:
					_capturar()
		"recuar":
			# Proteção acesa: primeiro recua de costas alguns
			# passos olhando para o Nino, orelhas levantadas e
			# cauda entre as pernas; depois vira e ronda.
			orelha_alvo = 1.0
			cauda_modo = "entre_pernas"
			var alvo_dist := maxf(raio_prot, RAIO_RONDA) \
				if raio_prot > 0.0 else RAIO_RONDA
			var ang := atan2(lobo2.x - nino2.x, lobo2.y - nino2.y)
			_angulo_ronda = ang
			var alvo := nino2 + Vector2(sin(ang), cos(ang)) * alvo_dist
			_mover_para(alvo, VEL_RONDA, delta,
				raio_prot if raio_prot > 0.0 else 0.0, nino2)
			if _recuo_costas_t > 0.0:
				_recuo_costas_t -= delta
				_encarar_nino(delta, 8.0)
				modo_pose = "recuar"
				_comportamento = "recuo_costas"
			else:
				modo_pose = "trote" if dist < alvo_dist - 0.4 else "farejar"
			if dist >= alvo_dist - 0.4 and _recuo_costas_t <= 0.0:
				_espera = ESPERA_NORMAL
				_rosnou = {}
				_estado = "esperar"
		"fugir":
			_fuga_t += delta
			cauda_modo = "entre_pernas"
			orelha_alvo = 1.0
			_mover_para(_alvo_fuga, VEL_FUGA, delta)
			modo_pose = "trote"
			# Uivo final ao amanhecer, já longe, antes de sumir.
			if _uivo_amanhecer_pendente and dist > 14.0:
				_uivo_amanhecer_pendente = false
				_uivos_amanhecer += 1
				tocar("uivo")
			var fora := _camera == null or not _camera \
				.is_position_in_frustum(_lobo.position + Vector3.UP)
			if (_fuga_t > 4.0 and fora and dist > 16.0) \
					or _fuga_t > 30.0:
				_desativar()
				return
	if _rosnar_t > 0.0:
		modo_pose = "rosnar"
		orelha_alvo = -1.0
		cauda_modo = "tensa"
		_comportamento = "rosnar"
		_encarar_nino(delta, 6.0)
	_lobo.call("pose", _tempo, modo_pose, orelha_alvo, cauda_modo)


# ---------- save ----------
func get_save_data() -> Dictionary:
	return {
		"noites_vistas": _noites_vistas,
		"pegadas": _pegadas.duplicate(),
	}


func apply_save_data(d: Dictionary) -> void:
	_noites_vistas = int(d.get("noites_vistas", 0))
	_primeira_noite = _noites_vistas < 1
	_pegadas = []
	for p in d.get("pegadas", []):
		if p is Array and p.size() >= 3:
			_pegadas.append([float(p[0]), float(p[1]), float(p[2])])
	while _pegadas.size() > MAX_PEGADAS:
		_pegadas.pop_front()
	_atualizar_pegadas()
	# Carregar a meio da noite: surge de novo fora da vista
	# na próxima verificação do _process.
	_noite_em_curso = false
	if _ativo:
		_desativar()


# ---------- leitura para auditoria ----------
func estado() -> Dictionary:
	var dist := -1.0
	if _nino != null and _lobo != null:
		dist = Vector2(_lobo.position.x - _nino.position.x,
			_lobo.position.z - _nino.position.z).length()
	return {
		"ativo": _ativo, "estado": _estado, "dist_nino": dist,
		"exposicao": _exposicao, "espera": _espera,
		"primeira_noite": _primeira_noite,
		"noites_vistas": _noites_vistas,
		"protecao": _ultima_protecao,
		"pegadas": _pegadas.size(), "spawn_dist": _spawn_dist,
		"capturou": _capturou,
		"pos": _lobo.position if _lobo != null else Vector3.ZERO,
		"visivel": _lobo.visible if _lobo != null else false,
		"comportamento": _comportamento,
		"farejos": _farejos, "olhares": _olhares,
		"sacudidas": _sacudidas,
		"recuos_costas": _recuos_costas,
		"uivos_amanhecer": _uivos_amanhecer,
	}


func modelo() -> Node3D:
	return _lobo


func andavel(p: Vector2) -> bool:
	return _andavel(p)
