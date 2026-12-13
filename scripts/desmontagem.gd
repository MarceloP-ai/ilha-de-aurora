extends Node3D
## Desmontagem (produção, GDScript) — árvores e minérios que
## se desmontam ao serem quebrados, em vez de simplesmente
## encolherem e sumirem (pedido do Marcelo, 2026-12-12;
## aplicado em produção a 2026-12-13 junto com a resistência:
## palmeira/coqueiro 3 golpes de machado, rocha dura 5 golpes
## de picareta — ver _hits_needed em resources.gd).
##
## Ferramenta escolhida na pesquisa (ver
## laboratorio_visual/referencias/Desmontagem.md): peças
## cinemáticas em código — as MESMAS primitivas e cores com que
## o nó foi construído (tronco em 3 segmentos, folhas da copa,
## cocos, blocos da rocha, cristais), lançadas com velocidade e
## giro próprios e integradas aqui em _process (gravidade,
## arrasto, ressalto no chão, repouso, encolher e reciclar).
## Sem RigidBody3D: nada colide com o Nino nem com o terreno,
## nada bloqueia o caminho, o resultado é determinístico a
## partir da posição do nó (a mesma árvore parte sempre igual)
## e o custo é um pool fixo de MeshInstance3D reutilizadas —
## zero alocações por quebra depois do arranque.
##
## Em produção este nó é criado pelo resources.gd (setup) e
## chamado no ramo final de collect_nearest: o rendimento, o
## toast e o colisor desligado são os de sempre; aqui só se
## troca o encolher (dying) pelas peças. Nos golpes não finais
## de árvore/minério, lascas() dá o feedback do impacto.
## Rendimentos, missões e saves não mudam: nó coletado continua
## coletado e carregar um save não relança peças.
##
## Rocha comum (pedra/rocha da praia, folha de referência
## 2026-12-13): estágios de dano em scripts/rocha_comum.gd e,
## no golpe final, pilha de entulho aqui — cubinhos que tombam
## para fora, assentam ~2 s e limpam, sem bloquear nada.
##
## Estados cobertos: impacto (peças nascem nas posições exatas
## da árvore/rocha), desmontagem (copa espalha e flutua, tronco
## tomba em segmentos, cocos quicam, blocos tombam para fora,
## cristais saltam), repouso no chão, limpeza (encolhem e
## voltam ao pool; nenhum resíduo fica no mundo) e lascas nos
## golpes não finais (árvore 1/3 e 2/3; minério 1/5 a 4/5).
## O protótipo original vive em
## laboratorio_visual/ilha/desmontagem.gd (só laboratório).

const Coqueiro := preload("res://scripts/coqueiro.gd")

const POOL_TAMANHO := 80

var _pool: Array = []  # MeshInstance3D livres/ocupadas
var _pecas: Array = []  # dicionários das peças em voo/repouso
var _materiais := {}
var _malhas := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Pool fixo: criado uma vez, reutilizado em todas as
	# quebras. Peças escondidas não desenham nem custam.
	for i in range(POOL_TAMANHO):
		var mi := MeshInstance3D.new()
		mi.name = "Peca%d" % i
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_pool.append(mi)


func pecas_ativas() -> int:
	return _pecas.size()


func pool_total() -> int:
	return _pool.size()


func limpar() -> void:
	for p in _pecas:
		(p["mi"] as MeshInstance3D).visible = false
	_pecas.clear()


# ---------- materiais e malhas partilhados ----------

func _material(cor: Color, emissao: float = 0.0,
		cor_vertice: bool = false) -> StandardMaterial3D:
	var chave := "%s|%.2f|%s" % [cor.to_html(), emissao, cor_vertice]
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.vertex_color_use_as_albedo = cor_vertice
		m.roughness = 0.9
		if emissao > 0.0:
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = emissao
		_materiais[chave] = m
	return _materiais[chave]


func _malha_caixa(size: Vector3) -> BoxMesh:
	var chave := "caixa%s" % size
	if not _malhas.has(chave):
		var b := BoxMesh.new()
		b.size = size
		_malhas[chave] = b
	return _malhas[chave]


func _malha_esfera(raio: float) -> SphereMesh:
	var chave := "esfera%.3f" % raio
	if not _malhas.has(chave):
		var s := SphereMesh.new()
		s.radius = raio
		s.height = raio * 2.0
		s.radial_segments = 12
		s.rings = 8
		_malhas[chave] = s
	return _malhas[chave]


func _malha_cilindro(raio_topo: float, raio_base: float, altura: float) -> CylinderMesh:
	var chave := "cil%.3f|%.3f|%.3f" % [raio_topo, raio_base, altura]
	if not _malhas.has(chave):
		var c := CylinderMesh.new()
		c.top_radius = raio_topo
		c.bottom_radius = raio_base
		c.height = altura
		c.radial_segments = 10
		_malhas[chave] = c
	return _malhas[chave]


# ---------- lançamento e integração ----------

func _lancar(malha: Mesh, cor: Color, pos: Vector3, rot: Vector3,
		vel: Vector3, giro: Vector3, opcoes: Dictionary = {}) -> void:
	# Tira uma peça do pool (se o pool esgotar, a peça mais
	# antiga é reciclada à força — nunca cresce sem limite).
	var mi: MeshInstance3D = null
	for candidata in _pool:
		if not (candidata as MeshInstance3D).visible:
			mi = candidata
			break
	if mi == null and not _pecas.is_empty():
		var antiga: Dictionary = _pecas.pop_front()
		mi = antiga["mi"]
	if mi == null:
		return
	mi.mesh = malha
	mi.material_override = _material(cor, float(opcoes.get("emissao", 0.0)),
		bool(opcoes.get("cor_vertice", false)))
	mi.position = pos
	mi.rotation = rot
	mi.scale = Vector3.ONE
	mi.visible = true
	_pecas.append({
		"mi": mi,
		"vel": vel,
		"giro": giro,
		"grav": float(opcoes.get("grav", 14.0)),
		"arrasto": float(opcoes.get("arrasto", 0.0)),
		"queda_max": float(opcoes.get("queda_max", 99.0)),
		"chao_y": float(opcoes.get("chao_y", pos.y)),
		"restit": float(opcoes.get("restit", 0.3)),
		"vida": float(opcoes.get("vida", 1.6)),
		"vida_max": float(opcoes.get("vida", 1.6)),
		"repouso": false,
	})


func _process(delta: float) -> void:
	if _pecas.is_empty():
		return
	var restantes: Array = []
	for p in _pecas:
		p["vida"] = float(p["vida"]) - delta
		var mi: MeshInstance3D = p["mi"]
		if float(p["vida"]) <= 0.0:
			mi.visible = false
			continue
		var vel: Vector3 = p["vel"]
		if not bool(p["repouso"]):
			vel.y = maxf(vel.y - float(p["grav"]) * delta,
				-float(p["queda_max"]))
			var arrasto := float(p["arrasto"])
			if arrasto > 0.0:
				var f := maxf(1.0 - arrasto * delta, 0.0)
				vel.x *= f
				vel.z *= f
			mi.position += vel * delta
			mi.rotation += (p["giro"] as Vector3) * delta
			# Chão: ressalto com perda; abaixo de um limiar a
			# peça assenta (repouso) e só espera encolher.
			if mi.position.y <= float(p["chao_y"]) and vel.y < 0.0:
				mi.position.y = float(p["chao_y"])
				if absf(vel.y) > 1.1:
					vel.y = -vel.y * float(p["restit"])
					vel.x *= 0.65
					vel.z *= 0.65
					p["giro"] = (p["giro"] as Vector3) * 0.55
				else:
					vel = Vector3.ZERO
					p["repouso"] = true
			p["vel"] = vel
		# Limpeza: nos últimos 0,35 s a peça encolhe até sumir
		# (brinquedo de vinil a desvanecer, sem alpha nem
		# material próprio por peça).
		var vida: float = p["vida"]
		if vida < 0.35:
			var f := clampf(vida / 0.35, 0.01, 1.0)
			mi.scale = Vector3.ONE * f
		restantes.append(p)
	_pecas = restantes


# ---------- árvore: palmeira / coqueiro ----------

func quebrar_arvore(pos: Vector3, coqueiro: bool, dir_queda: Vector3) -> int:
	# Replica a geometria de _build_palmeira (resources.gd),
	# incluindo a semente da posição: as peças nascem exatamente
	# onde a árvore estava — rumo, inclinação, folhas e cocos.
	_rng.seed = int(absf(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453) * 100000.0) + 7
	var semente := sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453
	var h01: float = semente - floor(semente)
	var rumo := h01 * TAU
	var inclinacao := deg_to_rad(7.0 + h01 * 6.0)
	var altura := 2.9 if coqueiro else 3.4
	var raio_base := 0.26 if coqueiro else 0.20
	var raio_topo := 0.17 if coqueiro else 0.13
	var eixo := Vector3(sin(inclinacao) * cos(rumo), cos(inclinacao),
		sin(inclinacao) * sin(rumo))
	var rot_tronco := Vector3(inclinacao * sin(rumo), 0.0,
		-inclinacao * cos(rumo))
	var chao := pos.y  # topo do terreno onde o nó assentava
	var antes := _pecas.size()
	# Direção da queda: para longe de quem bateu (dir_queda já
	# vem horizontal e normalizada de quem chama).
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(cos(rumo), 0, sin(rumo))
	queda = queda.normalized()
	# Eixo de tombo: horizontal, perpendicular à queda.
	var eixo_tombo := Vector3(-queda.z, 0, queda.x)
	# Tronco em 3 segmentos que tombam e se separam; o segmento
	# do meio leva a cor do anel, como os anéis do tronco.
	var cor_tronco := Color(0.58, 0.42, 0.24)
	var cor_anel := Color(0.45, 0.30, 0.16)
	for i in range(3):
		var f0 := float(i) / 3.0
		var f1 := float(i + 1) / 3.0
		var fm := (f0 + f1) * 0.5
		var seg_altura := altura / 3.0
		var malha := _malha_cilindro(
			lerpf(raio_base, raio_topo, f1),
			lerpf(raio_base, raio_topo, f0), seg_altura)
		var centro := pos + eixo * (altura * fm) + Vector3(0, 0.10, 0)
		var vel := queda * (0.7 + fm * 1.6) + Vector3(0, 0.6 + fm * 0.8, 0)
		var giro := eixo_tombo * (2.2 + fm * 1.8)
		_lancar(malha, cor_anel if i == 1 else cor_tronco, centro,
			rot_tronco, vel, giro, {
				"grav": 13.0, "chao_y": chao + raio_base,
				"restit": 0.22, "vida": 2.0,
			})
	# Copa: centro arredondado cai e quica pouco; as folhas
	# espalham, flutuam (gravidade baixa + arrasto + queda
	# máxima baixa) e assentam espalhadas no chão.
	var copa_centro := pos + eixo * altura + Vector3(0, 0.20, 0)
	# Sem o shader de vento da copa, as peças liam verde-menta
	# lavado nas capturas; cores escurecidas para casar com a
	# copa original (0,30/0,62/0,28 e 0,38/0,68/0,30).
	var cor_folha := Color(0.17, 0.43, 0.17) if coqueiro else Color(0.20, 0.48, 0.20)
	var cor_folha_clara := Color(0.28, 0.56, 0.22)
	_lancar(_malha_esfera(0.34), cor_folha, copa_centro, Vector3.ZERO,
		queda * 1.4 + Vector3(0, 0.8, 0),
		Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-2.0, 2.0)),
		{"grav": 11.0, "chao_y": chao + 0.30, "restit": 0.30, "vida": 2.1})
	for camada in range(2):
		var n_folhas := 7 if camada == 0 else 5
		var comp := 1.75 if camada == 0 else 1.25
		var descida := -0.48 if camada == 0 else 0.18
		for i in range(n_folhas):
			var yaw := rumo + float(i) * TAU / float(n_folhas) \
				+ (0.45 if camada == 1 else 0.0)
			var dir := Vector3(cos(yaw), 0, -sin(yaw))
			var centro := copa_centro + dir * (comp * 0.42) \
				+ Vector3(0, sin(descida) * comp * 0.42, 0)
			var cor := cor_folha_clara if (i + camada) % 2 == 0 else cor_folha
			var vel := dir * _rng.randf_range(1.2, 2.4) + queda * 0.8 \
				+ Vector3(0, _rng.randf_range(0.4, 1.4), 0)
			var giro := Vector3(_rng.randf_range(-3.0, 3.0),
				_rng.randf_range(-2.0, 2.0), _rng.randf_range(-3.0, 3.0))
			_lancar(_malha_caixa(Vector3(comp, 0.08, 0.44)), cor, centro,
				Vector3(0, yaw, descida), vel, giro, {
					"grav": 3.6, "arrasto": 1.6, "queda_max": 1.25,
					"chao_y": chao + 0.06, "restit": 0.05, "vida": 2.4,
				})
	# Cocos do coqueiro: caem, quicam e rolam um pouco.
	if coqueiro:
		var cor_coco := Color(0.42, 0.36, 0.18)
		for i in range(3):
			var yaw_c := rumo + float(i) * TAU / 3.0 + 0.4
			var offset_c := Vector3(cos(yaw_c) * 0.30, -0.34,
				-sin(yaw_c) * 0.30)
			var vel := Vector3(cos(yaw_c), 0, -sin(yaw_c)) \
				* _rng.randf_range(0.8, 1.6) + queda * 0.6
			var giro := Vector3(-vel.z, 0, vel.x) * 4.0
			_lancar(_malha_esfera(0.17), cor_coco, copa_centro + offset_c,
				Vector3.ZERO, vel, giro, {
					"grav": 14.0, "chao_y": chao + 0.17,
					"restit": 0.55, "vida": 2.2,
				})
	return _pecas.size() - antes



func quebrar_coqueiro(pos: Vector3, dir_queda: Vector3) -> int:
	# Coqueiro da folha de referência (scripts/coqueiro.gd):
	# as peças nascem da geometria partilhada do estágio 2 —
	# os 4 segmentos acima do entalhe tombam, as folhas que
	# restam espalham e flutuam, os cocos caem e quicam, e o
	# toco lascado fica a assentar antes de limpar.
	_rng.seed = int(absf(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453) * 100000.0) + 7
	# Parte da geometria do estágio 2 (muito danificado): a
	# parte de cima já vem tombada do entalhe, e o toco
	# (estágio 3) fica como peça que assenta e limpa.
	var geo := Coqueiro.geometria(pos, 2)
	var geo_toco := Coqueiro.geometria(pos, 3)
	var chao := pos.y
	var antes := _pecas.size()
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(1, 0, 0)
	queda = queda.normalized()
	var eixo_tombo := Vector3(-queda.z, 0, queda.x)
	# Toco lascado: nasce onde estava, sem velocidade, assenta
	# ~2,4 s e encolhe para o pool — nada bloqueia o caminho
	# (colisor do nó já desligado por quem chama).
	_lancar(Coqueiro._fundir(geo_toco["tronco_pecas"]),
		Color.WHITE, pos, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, {
			"grav": 0.0, "chao_y": chao, "restit": 0.0, "vida": 2.4,
			"cor_vertice": true,
		})
	var segmentos: Array = geo["segmentos"]
	for i in range(3, segmentos.size()):
		var seg: Dictionary = segmentos[i]
		var fm := (float(i) + 0.5) / float(segmentos.size())
		var vel := queda * (0.7 + fm * 1.7) + Vector3(0, 0.6 + fm * 0.8, 0)
		_lancar(_malha_caixa(seg["tam"]), seg["cor"],
			pos + (seg["centro"] as Vector3) + Vector3(0, 0.10, 0),
			seg["rot"], vel, eixo_tombo * (2.2 + fm * 1.8), {
				"grav": 13.0, "chao_y": chao + 0.22,
				"restit": 0.22, "vida": 2.0,
			})
	var copa_centro: Vector3 = pos + (geo["copa_centro"] as Vector3) \
		+ Vector3(0, 0.10, 0)
	_lancar(_malha_esfera(0.24), Color(0.14, 0.34, 0.16), copa_centro,
		Vector3.ZERO, queda * 1.4 + Vector3(0, 0.8, 0),
		Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-2.0, 2.0)),
		{"grav": 11.0, "chao_y": chao + 0.28, "restit": 0.30, "vida": 2.1})
	var folhas: Array = geo["folhas"]
	for folha in folhas:
		var yaw: float = folha["yaw"]
		var dir := Vector3(cos(yaw), 0, -sin(yaw))
		var vel := dir * _rng.randf_range(1.2, 2.4) + queda * 0.8 \
			+ Vector3(0, _rng.randf_range(0.4, 1.4), 0)
		var giro := Vector3(_rng.randf_range(-3.0, 3.0),
			_rng.randf_range(-2.0, 2.0), _rng.randf_range(-3.0, 3.0))
		# Cor escurecida: sem o shader de vento, o verde da
		# folha lia lavado nas capturas (como na palmeira).
		_lancar(folha["malha"], Color(0.20, 0.48, 0.20), copa_centro,
			folha["rot"], vel, giro, {
				"grav": 3.6, "arrasto": 1.6, "queda_max": 1.25,
				"chao_y": chao + 0.08, "restit": 0.05, "vida": 2.4,
			})
	var cocos: Array = geo["cocos"]
	for coco in cocos:
		var centro: Vector3 = pos + (coco["centro"] as Vector3)
		var fora := Vector3(centro.x - copa_centro.x, 0,
			centro.z - copa_centro.z)
		var vel := fora.normalized() * _rng.randf_range(0.8, 1.6) \
			+ queda * 0.6 if fora.length() > 0.01 else queda * 0.6
		_lancar(_malha_esfera(coco["raio"]), coco["cor"], centro,
			Vector3.ZERO, vel, Vector3(-vel.z, 0, vel.x) * 4.0, {
				"grav": 14.0, "chao_y": chao + float(coco["raio"]),
				"restit": 0.55, "vida": 2.2,
			})
	return _pecas.size() - antes


# ---------- minério: rocha dura ----------

func quebrar_minerio(pos: Vector3, dir_queda: Vector3) -> int:
	# A rocha dura de _make_node (resources.gd): bloco escuro
	# 0,75 + 2 cristais roxos. Parte-se em 6 blocos menores que
	# tombam para fora e os cristais saltam e brilham no chão
	# antes de encolher.
	_rng.seed = int(absf(sin(pos.x * 7.13 + pos.z * 3.71) * 24634.63) * 100000.0) + 11
	var chao := pos.y
	var antes := _pecas.size()
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(1, 0, 0)
	queda = queda.normalized()
	# Tons escurecidos vs rocha original (0,30/0,30/0,38): a
	# face de cima dos blocos apanha a luz toda e lia cinzento
	# claro nas capturas.
	var tons := [Color(0.22, 0.22, 0.30), Color(0.27, 0.27, 0.35),
		Color(0.19, 0.19, 0.25)]
	# 6 blocos: 2 camadas de 3, nascendo dentro do volume da
	# rocha original (centro ~0,40 acima do chão).
	for i in range(6):
		var camada := i / 3
		var ang := float(i % 3) * TAU / 3.0 + float(camada) * 0.6
		var radial := Vector3(cos(ang), 0, sin(ang))
		var tam := Vector3(0.46, 0.34, 0.46) if camada == 0 \
			else Vector3(0.36, 0.30, 0.36)
		var centro := pos + radial * 0.18 \
			+ Vector3(0, 0.25 + float(camada) * 0.30, 0)
		var vel := radial * _rng.randf_range(0.8, 1.5) + queda * 0.8 \
			+ Vector3(0, _rng.randf_range(1.0, 1.8), 0)
		var giro := Vector3(_rng.randf_range(-4.0, 4.0),
			_rng.randf_range(-3.0, 3.0), _rng.randf_range(-4.0, 4.0))
		_lancar(_malha_caixa(tam), tons[i % tons.size()], centro,
			Vector3(0, ang, 0), vel, giro, {
				"grav": 15.0, "chao_y": chao + tam.y * 0.5,
				"restit": 0.32, "vida": 1.9,
			})
	# Cristais: os mesmos 2 do nó, com emissão, saltam mais alto.
	var cor_cristal := Color(0.72, 0.45, 0.85)
	var cristais := [
		[Vector3(-0.15, 0.78, 0.10), Vector3(0.22, 0.28, 0.22)],
		[Vector3(0.20, 0.72, -0.12), Vector3(0.16, 0.22, 0.16)],
	]
	for c in cristais:
		var offset: Vector3 = c[0]
		var tam: Vector3 = c[1]
		var vel := Vector3(offset.x, 0, offset.z).normalized() * 1.3 \
			+ queda * 0.5 + Vector3(0, 2.6, 0)
		var giro := Vector3(_rng.randf_range(-5.0, 5.0), 0,
			_rng.randf_range(-5.0, 5.0))
		_lancar(_malha_caixa(tam), cor_cristal, pos + offset,
			Vector3(0, 0.5, 0), vel, giro, {
				"grav": 14.0, "chao_y": chao + tam.y * 0.5,
				"restit": 0.40, "vida": 2.0, "emissao": 1.2,
			})
	return _pecas.size() - antes



# ---------- rocha comum: pilha de entulho ----------

func quebrar_rocha_comum(pos: Vector3, grande: bool, dir_queda: Vector3) -> int:
	# Estágio final da folha de referência: o aglomerado
	# desfaz-se em cubinhos e pedrinhas que tombam para fora,
	# assentam como pilha de entulho no sítio da rocha e
	# encolhem/limpam em ~2,2 s. Sem colisão: nada bloqueia.
	_rng.seed = int(absf(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453) * 100000.0) + 13
	var chao := pos.y
	var escala: float = preload("res://scripts/rocha_comum.gd").escala_de(grande)
	var antes := _pecas.size()
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(1, 0, 0)
	queda = queda.normalized()
	var tons := [Color(0.47, 0.48, 0.52), Color(0.39, 0.40, 0.44),
		Color(0.58, 0.59, 0.62), Color(0.30, 0.31, 0.35)]
	# 14 cubinhos: nascem dentro do volume da rocha (camadas),
	# velocidade radial baixa para assentarem em pilha, não
	# espalhados pela praia.
	for i in range(14):
		var ang := _rng.randf() * TAU
		var radial := Vector3(cos(ang), 0, sin(ang))
		var camada := i / 5
		var tam := (0.30 - 0.05 * float(camada)) * escala
		var centro := pos + radial * 0.20 * escala \
			+ Vector3(0, (0.22 + 0.26 * float(camada)) * escala, 0)
		var vel := radial * _rng.randf_range(0.5, 1.1) * escala \
			+ queda * 0.35 + Vector3(0, _rng.randf_range(0.7, 1.4), 0)
		var giro := Vector3(_rng.randf_range(-4.0, 4.0),
			_rng.randf_range(-3.0, 3.0), _rng.randf_range(-4.0, 4.0))
		_lancar(_malha_caixa(Vector3(tam, tam * 0.85, tam)),
			tons[i % tons.size()], centro, Vector3(0, ang, 0), vel, giro, {
				"grav": 15.0, "chao_y": chao + tam * 0.42,
				"restit": 0.30, "vida": 2.2,
			})
	# 6 pedrinhas que saltam um pouco mais longe.
	for i in range(6):
		var ang := _rng.randf() * TAU
		var radial := Vector3(cos(ang), 0, sin(ang))
		var tam := 0.11 * escala
		var vel := radial * _rng.randf_range(1.0, 1.8) * escala \
			+ Vector3(0, _rng.randf_range(1.2, 2.0), 0)
		_lancar(_malha_caixa(Vector3(tam, tam * 0.8, tam)),
			tons[(i + 1) % tons.size()],
			pos + Vector3(0, 0.35 * escala, 0), Vector3.ZERO, vel,
			Vector3(_rng.randf_range(-6.0, 6.0), 0,
				_rng.randf_range(-6.0, 6.0)), {
				"grav": 14.0, "chao_y": chao + tam * 0.4,
				"restit": 0.38, "vida": 2.0,
			})
	return _pecas.size() - antes


# ---------- lascas nos golpes não finais ----------

func lascas(pos: Vector3, tipo: String, dir_queda: Vector3) -> int:
	# Feedback barato do golpe que ainda não parte o nó: 6
	# lascas pequenas da cor do material saltam do ponto de
	# impacto (o abanão rotation.z já existe em produção).
	# Em produção desde 2026-12-13 (resistência dos nós).
	_rng.seed = int(Time.get_ticks_msec() % 100000) + 3
	var antes := _pecas.size()
	var cor := Color(0.36, 0.36, 0.44)
	var altura_impacto := 0.55
	if tipo == "palmeira" or tipo == "coqueiro":
		cor = Color(0.30, 0.62, 0.28)
		altura_impacto = 1.1
	elif tipo == "rocha":
		cor = Color(0.72, 0.45, 0.85)
	elif tipo == "pedra" or tipo == "rocha_praia":
		cor = Color(0.50, 0.51, 0.55)
		altura_impacto = 0.55 if tipo == "rocha_praia" else 0.38
	for i in range(6):
		var ang := _rng.randf() * TAU
		var vel := Vector3(cos(ang), 0, sin(ang)) \
			* _rng.randf_range(0.8, 1.8) \
			+ Vector3(0, _rng.randf_range(1.4, 2.6), 0)
		var giro := Vector3(_rng.randf_range(-6.0, 6.0), 0,
			_rng.randf_range(-6.0, 6.0))
		_lancar(_malha_caixa(Vector3(0.09, 0.09, 0.09)), cor,
			pos + Vector3(0, altura_impacto, 0), Vector3.ZERO,
			vel, giro, {
				"grav": 12.0, "chao_y": pos.y + 0.05,
				"restit": 0.35, "vida": 0.8,
				"emissao": 1.2 if tipo == "rocha" else 0.0,
			})
	return _pecas.size() - antes


# ---------- gancho com o nó real (produção) ----------

func desmontar_no(no: Dictionary, pos_nino: Vector3) -> int:
	# Chamado por collect_nearest no golpe final de
	# palmeira/coqueiro/rocha/pedra/rocha_praia: o nó já está
	# inativo e o colisor
	# desligado; aqui só se troca o encolher (dying) pelas peças.
	var tipo: String = no["type"]
	var pos: Vector3 = no["pos"]
	var visual: Node3D = no["visual"]
	var corpo: Node3D = no["body"]
	visual.visible = false
	corpo.visible = false
	no["dying"] = 0.0
	var dir_queda := pos - pos_nino
	match tipo:
		"palmeira":
			return quebrar_arvore(pos, false, dir_queda)
		"coqueiro":
			return quebrar_coqueiro(pos, dir_queda)
		"rocha":
			return quebrar_minerio(pos, dir_queda)
		"pedra":
			return quebrar_rocha_comum(pos, false, dir_queda)
		"rocha_praia":
			return quebrar_rocha_comum(pos, true, dir_queda)
	return 0
