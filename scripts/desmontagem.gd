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
## Rochas novas (2026-12-16): A comum/praia e B minério
## desmontam em fragmentos facetados da mesma família
## (malha "fragmento" triplanar, sem cubinhos), que tombam
## para fora, assentam ~2 s e limpam, sem bloquear nada.
## Lascas dos golpes não finais também são fragmentos.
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
const Rocha := preload("res://scripts/rocha_comum.gd")
const Palmeira := preload("res://scripts/palmeira.gd")

const POOL_TAMANHO := 80
# Escala do minério à altura do rosto (2026-12-13), a mesma
# usada no visual em resources.gd (_make_node, "rocha").
const ESCALA_MINERIO := 1.05

var _pool: Array = []  # MeshInstance3D livres/ocupadas
var _pecas: Array = []  # dicionários das peças em voo/repouso
var _materiais := {}
var _malhas := {}
var _rng := RandomNumberGenerator.new()
var _aquecimento: Node3D = null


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
	_preaquecer_pecas()


func _preaquecer_pecas() -> void:
	# Materiais/texturas e malhas do entulho criados e
	# desenhados um quadro no arranque (debaixo da ilha):
	# o golpe final nao carrega PNG nem faz upload GPU
	# (queda de FPS ao destruir rochas, S24 2026-12-13).
	_aquecimento = Node3D.new()
	_aquecimento.position = Vector3(0, -60, 0)
	add_child(_aquecimento)
	for minerio in [false, true]:
		_dummy(Rocha.malha("fragmento", false),
			Rocha.material_fragmento(minerio))
	_dummy(Rocha.malha("cristal", false),
		Rocha.material_cristal())

func _dummy(malha: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
	_aquecimento.add_child(mi)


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
		cor_vertice: bool = false, textura: String = "") -> StandardMaterial3D:
	var chave := "%s|%.2f|%s|%s" % [cor.to_html(), emissao, cor_vertice, textura]
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		if textura != "":
			m.albedo_texture = load(textura)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
	mi.material_override = opcoes.get("material", null) \
		if opcoes.has("material") else _material(cor,
			float(opcoes.get("emissao", 0.0)),
			bool(opcoes.get("cor_vertice", false)),
			String(opcoes.get("textura", "")))
	mi.position = pos
	mi.rotation = rot
	mi.scale = opcoes.get("escala_base", Vector3.ONE)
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
		"escala_base": opcoes.get("escala_base", Vector3.ONE),
	})


func aquecimento_pendente() -> int:
	return 1 if _aquecimento != null else 0


func preaquecer_passo() -> void:
	if _aquecimento != null:
		_aquecimento.queue_free()
		_aquecimento = null


func _process(delta: float) -> void:
	preaquecer_passo()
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
			mi.scale = (p.get("escala_base", Vector3.ONE)
				as Vector3) * f
		restantes.append(p)
	_pecas = restantes


# ---------- árvores: coqueiro / palmeira ----------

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
	var _geo_toco := Coqueiro.geometria(pos, 3)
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
	_lancar(Coqueiro.malha_toco(pos),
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


func quebrar_palmeira(pos: Vector3, dir_queda: Vector3) -> int:
	# Palmeira da folha de referência (scripts/palmeira.gd):
	# as peças nascem da geometria partilhada do estágio 2 —
	# os 4 segmentos acima do entalhe tombam, as folhas que
	# restam espalham e flutuam, as fibras da saia caem, e o
	# toco lascado fica a assentar antes de limpar. Sem cocos.
	_rng.seed = int(absf(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453) * 100000.0) + 7
	# Parte da geometria do estágio 2 (muito danificado): a
	# parte de cima já vem tombada do entalhe, e o toco
	# (estágio 3) fica como peça que assenta e limpa.
	var geo := Palmeira.geometria(pos, 2)
	var _geo_toco := Palmeira.geometria(pos, 3)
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
	_lancar(Palmeira.malha_toco(pos),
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
	var fibras: Array = geo["fibras"]
	for fibra in fibras:
		var centro_f: Vector3 = pos + (fibra["centro"] as Vector3)
		var fora_f := Vector3(centro_f.x - copa_centro.x, 0,
			centro_f.z - copa_centro.z)
		var vel_f := fora_f.normalized() * _rng.randf_range(0.5, 1.1) \
			+ queda * 0.5 if fora_f.length() > 0.01 else queda * 0.5
		_lancar(_malha_caixa(Vector3(0.09, float(fibra["comp"]), 0.05)),
			fibra["cor"], centro_f, fibra["rot"], vel_f,
			Vector3(_rng.randf_range(-3.0, 3.0), 0,
				_rng.randf_range(-3.0, 3.0)), {
				"grav": 6.0, "arrasto": 1.2, "queda_max": 1.6,
				"chao_y": chao + 0.05, "restit": 0.05, "vida": 2.2,
			})
	return _pecas.size() - antes



# ---------- minério: rocha dura ----------

func quebrar_minerio(pos: Vector3, dir_queda: Vector3) -> int:
	# Variante B (geoda) desmonta em fragmentos facetados
	# escuros + lascas do cristal roxo suavizado da folha,
	# que saltam antes de encolher.
	_rng.seed = int(absf(sin(pos.x * 7.13 + pos.z * 3.71) * 24634.63) * 100000.0) + 11
	var chao := pos.y
	var antes := _pecas.size()
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(1, 0, 0)
	queda = queda.normalized()
	for i in range(9):
		var camada := i / 5
		var ang := _rng.randf() * TAU
		var radial := Vector3(cos(ang), 0, sin(ang))
		var tam := (0.78 - 0.16 * float(camada)) \
			* _rng.randf_range(0.85, 1.1)
		var centro := pos + radial * 0.35 \
			+ Vector3(0, 0.45 + 0.55 * float(camada), 0)
		var vel := radial * _rng.randf_range(1.0, 2.0) \
			+ queda * 1.0 + Vector3(0, _rng.randf_range(1.2, 2.2), 0)
		var giro := Vector3(_rng.randf_range(-4.0, 4.0),
			_rng.randf_range(-3.0, 3.0), _rng.randf_range(-4.0, 4.0))
		_lancar(Rocha.malha("fragmento", false), Color.WHITE,
			centro, Vector3(0, ang, 0), vel, giro, {
				"grav": 15.0, "chao_y": chao + tam * 0.42,
				"restit": 0.30, "vida": 1.9,
				"material": Rocha.material_fragmento(true),
				"escala_base": Vector3.ONE * tam,
			})
	var cristais := [
		[Vector3(-0.42, 1.45, 0.24), Vector3(0.44, 0.92, 0.44)],
		[Vector3(0.46, 1.25, -0.30), Vector3(0.34, 0.72, 0.34)],
		[Vector3(0.05, 1.65, -0.42), Vector3(0.26, 0.54, 0.26)],
	]
	for c in cristais:
		var offset: Vector3 = c[0]
		var tam_c: Vector3 = c[1]
		var vel_c := Vector3(offset.x, 0, offset.z).normalized() * 1.3 \
			+ queda * 0.5 + Vector3(0, 2.6, 0)
		_lancar(Rocha.malha("cristal", false), Color.WHITE,
			pos + offset, Vector3(0.4, 0.5, 0.2), vel_c,
			Vector3(_rng.randf_range(-5.0, 5.0), 0,
				_rng.randf_range(-5.0, 5.0)), {
				"grav": 14.0, "chao_y": chao + tam_c.y * 0.4,
				"restit": 0.40, "vida": 2.0,
				"material": Rocha.material_cristal(),
				"escala_base": tam_c,
			})
	return _pecas.size() - antes


# ---------- rocha comum: fragmentos facetados ----------

func quebrar_rocha_comum(pos: Vector3, grande: bool, dir_queda: Vector3) -> int:
	# Variante A desmonta em fragmentos facetados que
	# tombam para fora, assentam como entulho organico no
	# sitio da rocha e encolhem/limpam em ~2,2 s.
	_rng.seed = int(absf(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453) * 100000.0) + 13
	var chao := pos.y
	var escala: float = Rocha.escala_de(grande)
	var antes := _pecas.size()
	var queda := dir_queda
	queda.y = 0.0
	if queda.length() < 0.01:
		queda = Vector3(1, 0, 0)
	queda = queda.normalized()
	for i in range(14):
		var ang := _rng.randf() * TAU
		var radial := Vector3(cos(ang), 0, sin(ang))
		var camada := i / 5
		var tam: float = (0.72 - 0.14 * float(camada)) * escala \
			* _rng.randf_range(0.85, 1.1)
		var centro := pos + radial * 0.38 * escala \
			+ Vector3(0, (0.42 + 0.48 * float(camada)) * escala, 0)
		var vel := radial * _rng.randf_range(0.5, 1.1) * escala \
			+ queda * 0.35 + Vector3(0, _rng.randf_range(0.7, 1.4), 0)
		var giro := Vector3(_rng.randf_range(-4.0, 4.0),
			_rng.randf_range(-3.0, 3.0), _rng.randf_range(-4.0, 4.0))
		_lancar(Rocha.malha("fragmento", false), Color.WHITE,
			centro, Vector3(0, ang, 0), vel, giro, {
				"grav": 15.0, "chao_y": chao + tam * 0.42,
				"restit": 0.30, "vida": 2.2,
				"material": Rocha.material_fragmento(false),
				"escala_base": Vector3.ONE * tam,
			})
	for i in range(6):
		var ang2 := _rng.randf() * TAU
		var radial2 := Vector3(cos(ang2), 0, sin(ang2))
		var tam2 := 0.26 * escala
		var vel2 := radial2 * _rng.randf_range(1.0, 1.8) * escala \
			+ Vector3(0, _rng.randf_range(1.2, 2.0), 0)
		_lancar(Rocha.malha("fragmento", false), Color.WHITE,
			pos + Vector3(0, 0.75 * escala, 0), Vector3.ZERO,
			vel2, Vector3(_rng.randf_range(-6.0, 6.0), 0,
				_rng.randf_range(-6.0, 6.0)), {
				"grav": 14.0, "chao_y": chao + tam2 * 0.42,
				"restit": 0.38, "vida": 2.0,
				"material": Rocha.material_fragmento(false),
				"escala_base": Vector3.ONE * tam2,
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
	if tipo == "palmeira" or tipo == "coqueiro" \
			or tipo == "arvore_bosque":
		cor = Color(0.30, 0.62, 0.28)
		altura_impacto = 1.1
	elif tipo == "rocha":
		cor = Color(0.72, 0.45, 0.85)
		altura_impacto = 1.10
	elif tipo == "pedra" or tipo == "rocha_praia":
		cor = Color(0.92, 0.92, 0.90)
		altura_impacto = 1.15 if tipo == "rocha_praia" else 1.05
	var eh_rocha := tipo in ["pedra", "rocha_praia", "rocha"]
	for i in range(6):
		var ang := _rng.randf() * TAU
		var vel := Vector3(cos(ang), 0, sin(ang)) \
			* _rng.randf_range(0.8, 1.8) \
			+ Vector3(0, _rng.randf_range(1.4, 2.6), 0)
		var giro := Vector3(_rng.randf_range(-6.0, 6.0), 0,
			_rng.randf_range(-6.0, 6.0))
		if eh_rocha:
			_lancar(Rocha.malha("fragmento", false), Color.WHITE,
				pos + Vector3(0, altura_impacto, 0), Vector3.ZERO,
				vel, giro, {
					"grav": 12.0, "chao_y": pos.y + 0.05,
					"restit": 0.35, "vida": 0.8,
					"material": Rocha.material_fragmento(
						tipo == "rocha"),
					"escala_base": Vector3.ONE * 0.16,
				})
		else:
			_lancar(_malha_caixa(Vector3(0.09, 0.09, 0.09)), cor,
				pos + Vector3(0, altura_impacto, 0), Vector3.ZERO,
				vel, giro, {
					"grav": 12.0, "chao_y": pos.y + 0.05,
					"restit": 0.35, "vida": 0.8,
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
			return quebrar_palmeira(pos, dir_queda)
		"coqueiro":
			return quebrar_coqueiro(pos, dir_queda)
		"rocha":
			return quebrar_minerio(pos, dir_queda)
		"pedra":
			return quebrar_rocha_comum(pos, false, dir_queda)
		"rocha_praia":
			return quebrar_rocha_comum(pos, true, dir_queda)
	return 0
