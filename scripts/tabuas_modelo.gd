extends Node3D
## Tábuas coletáveis da praia (2026-12-17), geradas
## ESTRITAMENTE da folha workspace/user/files/408980_25_cnri.png
## (tábua única, duas cruzadas, pilha de três), pelo método
## adotado: menos quadrados e maiores, cada caixa uma forma
## inteira, cor chapada por zona, caixas fundidas (MultiMesh)
## como o Nino, o lobo e o poço. Texto, divisórias e manchas
## de areia da folha ignorados: pousam direto no chão do jogo.
## Tábua 1,80 × 0,35 × 0,08 m; pilha máx. 0,35 m; Nino 2,59 m.

const COMP := 1.80
const LARG := 0.35
const ESP := 0.08

# Correção de textura 2026-12-17: um tom mais escura contra a
# areia clara, laterais bem mais escuras que o topo e interior
# da ponta quebrada claro, para a espessura ler na câmara.
const MADEIRA := Color(0.29, 0.21, 0.14)      # desgastada pelo mar
const MADEIRA_CLARA := Color(0.37, 0.28, 0.19)
const MADEIRA_ESCURA := Color(0.20, 0.14, 0.09)  # laterais
const VEIO := Color(0.17, 0.12, 0.08)
const NO := Color(0.13, 0.09, 0.06)           # nós escuros
const PONTA := Color(0.60, 0.46, 0.29)        # interior quebrado
const MUSGO := Color(0.28, 0.36, 0.22)
const PREGO := Color(0.32, 0.21, 0.15)        # enferrujado discreto

var variante := 1  # 1 única, 2 cruzadas, 3 pilha
var rendimento := 1  # Madeira ao coletar à mão
var total_caixas := 0
var grupos_fundidos := 0
var altura_max := 0.0

var _itens: Array = []
var _mats := {}
# MultiMesh partilhado por variacao: as 12 tabuas da praia
# reutilizam 3 malhas (unica/cruzadas/pilha) em vez de
# reconstruir caixas por instancia.
static var _cache_mm := {}
static var _cache_sombra: Mesh = null

func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.9
		if cor == Color.WHITE:
			m.vertex_color_use_as_albedo = true
		_mats[cor] = m
	return _mats[cor]

func _cx(pos: Vector3, tam: Vector3, cor: Color,
		rot := Vector3.ZERO) -> void:
	_itens.append([pos, tam, rot, cor])
	total_caixas += 1

## Uma tábua deitada: corpo grande, ponta quebrada em dois
## dentes com entalhe (como a folha), veios em faixas largas
## no topo, musgo discreto e pregos perto das pontas.
## `base` = altura do fundo da tábua; `yaw` = giro no chão.
func _tabua(centro: Vector3, base: float, yaw: float,
		tom: Color, semente: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var y := base + ESP * 0.5
	# Corpo principal (sem a ponta quebrada) na cor escura das
	# laterais; o topo é uma placa fina recuada no tom da tábua,
	# para a espessura ler contra a areia.
	var corpo_comp := COMP - 0.28
	_cx(centro + b * Vector3(0.14, y, 0),
		Vector3(corpo_comp, ESP, LARG), MADEIRA_ESCURA,
		Vector3(0, yaw, 0))
	_cx(centro + b * Vector3(0.14, base + ESP + 0.004, 0),
		Vector3(corpo_comp - 0.02, 0.008, LARG - 0.035), tom,
		Vector3(0, yaw, 0))
	# Ponta quebrada: dois dentes com entalhe no meio, interior
	# claro como madeira recém-partida.
	for lado in [-1.0, 1.0]:
		_cx(centro + b * Vector3(-COMP * 0.5 + 0.14, y,
				lado * LARG * 0.27),
			Vector3(0.28, ESP, LARG * 0.40), PONTA,
			Vector3(0, yaw, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	# Trechos escuros de desgaste perto das duas pontas.
	for px in [-0.48, 0.66]:
		_cx(centro + b * Vector3(px, base + ESP + 0.010,
				rng.randf_range(-0.04, 0.04)),
			Vector3(rng.randf_range(0.24, 0.34), 0.006, 0.23),
			MADEIRA_ESCURA, Vector3(0, yaw, 0))
	# Veios irregulares: segmentos de larguras e comprimentos
	# variados, deslocados, em vez de faixas retas uniformes.
	for i in 6:
		var z := -LARG * 0.38 + i * LARG * 0.155 \
			+ rng.randf_range(-0.018, 0.018)
		var comp := rng.randf_range(0.40, 1.25)
		var x := rng.randf_range(-0.35, 0.40)
		_cx(centro + b * Vector3(x, base + ESP + 0.015, z),
			Vector3(comp, 0.007, rng.randf_range(0.025, 0.075)),
			VEIO if i % 3 != 1 else MADEIRA_CLARA,
			Vector3(0, yaw, 0))
	# Nós escuros da madeira.
	for i in 2:
		_cx(centro + b * Vector3(rng.randf_range(-0.45, 0.55),
				base + ESP + 0.017,
				rng.randf_range(-0.09, 0.09)),
			Vector3(0.10, 0.009, 0.085), NO, Vector3(0, yaw, 0))
	# Musgo esverdeado leve só numa ponta, como na folha.
	for i in 2:
		_cx(centro + b * Vector3(rng.randf_range(0.58, 0.80),
				base + ESP + 0.014,
				rng.randf_range(-0.09, 0.09)),
			Vector3(rng.randf_range(0.12, 0.20), 0.008, 0.085),
			MUSGO, Vector3(0, yaw, 0))
	# Pregos enferrujados perto das duas pontas.
	for px in [-0.62, 0.78]:
		for pz in [-0.10, 0.10]:
			_cx(centro + b * Vector3(px, base + ESP + 0.012, pz),
				Vector3(0.055, 0.024, 0.055), PREGO,
				Vector3(0, yaw, 0))
	altura_max = maxf(altura_max, base + ESP + 0.024)

func _ready() -> void:
	rendimento = variante
	match variante:
		1:
			_tabua(Vector3.ZERO, 0.0, 0.35, MADEIRA, 11)
		2:
			_tabua(Vector3(0, 0, -0.18), 0.0, 0.10, MADEIRA, 21)
			_tabua(Vector3(0.05, 0, 0.16), ESP, -0.82,
				MADEIRA_CLARA, 22)
		3:
			_tabua(Vector3(-0.10, 0, -0.34), 0.0, 0.06, MADEIRA, 31)
			_tabua(Vector3(0.12, 0, 0.30), 0.0, -0.05,
				MADEIRA_ESCURA, 32)
			_tabua(Vector3(0.0, 0, -0.02), ESP, 0.78,
				MADEIRA_CLARA, 33)
	if _cache_mm.has(variante):
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = _cache_mm[variante]
		mmi.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6),
			Vector3(3.2, 0.8, 3.2))
		mmi.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)
		grupos_fundidos = 1
		total_caixas = [0, 20, 40, 60][variante]
		altura_max = [0.0, 0.10, 0.18, 0.18][variante]
		_itens.clear()
	else:
		_fundir()
	_sombra_contato()

func _fundir() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	mesh.material = _mat(Color.WHITE)
	mm.mesh = mesh
	mm.instance_count = _itens.size()
	_cache_mm[variante] = mm
	var limites := AABB()
	for i in range(_itens.size()):
		var pos: Vector3 = _itens[i][0]
		var tam: Vector3 = _itens[i][1]
		var rot: Vector3 = _itens[i][2]
		var basis := Basis.from_euler(rot) * Basis.from_scale(tam)
		mm.set_instance_transform(i, Transform3D(basis, pos))
		mm.set_instance_color(i, _itens[i][3])
		limites = limites.merge(AABB(pos - tam, tam * 2.0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.custom_aabb = limites.grow(0.6)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mmi)
	grupos_fundidos = 1
	_itens.clear()

## Sombra de contato suave sob as tábuas (não flutuar na areia).
func _sombra_contato() -> void:
	var mi := MeshInstance3D.new()
	if _cache_sombra != null:
		mi.mesh = _cache_sombra
		mi.position = Vector3(0, 0.008, 0)
		mi.scale = Vector3(1.15, 1.0, 0.72)
		mi.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.92
	mesh.bottom_radius = 0.92
	mesh.height = 0.012
	mesh.radial_segments = 20
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.16, 0.10, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	_cache_sombra = mesh
	mi.mesh = mesh
	mi.position = Vector3(0, 0.008, 0)
	mi.scale = Vector3(1.15, 1.0, 0.72)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## Coleta simulada: encolhe e some (o rendimento é do chamador).
func coletar() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)
