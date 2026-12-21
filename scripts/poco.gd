extends Node3D
## Poço — construção do Livro (aplicada 2026-12-17),
## gerada ESTRITAMENTE da folha
## workspace/user/files/408968_24_omz0.png (frontal, lateral,
## isométrica), pelo método adotado 2026-12-17: menos quadrados
## e maiores, cada caixa uma forma inteira, cor chapada por zona,
## caixas fundidas por pivô (MultiMesh) como o Nino e o lobo.
## Base de areia da folha ignorada. Água turquesa do jogo.
## Medidas: anel Ø 2,40 m × 1,15 m de altura (cintura do Nino
## de 2,59 m), postes até 2,75 m, topo do telhado 3,60 m.
## Manivela no lado +X, como na vista frontal da folha.

const PEDRA := Color(0.52, 0.54, 0.52)
const PEDRA_CLARA := Color(0.64, 0.65, 0.61)
const PEDRA_ESCURA := Color(0.42, 0.44, 0.43)
const MUSGO := Color(0.40, 0.48, 0.36)
const MADEIRA := Color(0.45, 0.30, 0.17)
const MADEIRA_CLARA := Color(0.58, 0.40, 0.23)
const TELHA := Color(0.68, 0.36, 0.24)
const TELHA_CLARA := Color(0.78, 0.48, 0.32)
const TELHA_CINZA := Color(0.63, 0.54, 0.44)
const CORDA := Color(0.72, 0.58, 0.38)
const FERRO := Color(0.35, 0.36, 0.38)
const AGUA := Color(0.16, 0.72, 0.78)
const NIVEL_AGUA := 0.36  # 0,79 m abaixo da borda do anel (1,15 m)

var sarilho: Node3D
var manivela: Node3D
var balde: Node3D
var corda: MeshInstance3D
var agua: MeshInstance3D
var brilhos: Node3D
var total_caixas := 0
var grupos_fundidos := 0
var fase := 0.0  # 0 balde em cima, 1 balde na água
var ghost_mat: Material = null
var cheio := false  # balde pendurado com água (save)

var _mats := {}
var _grupos := {}
var _tempo := 0.0

static var _grao_cache: ImageTexture = null

static func _grao() -> ImageTexture:
	# Prévia do vilarejo: grão neutro sobre a cor por zona, para
	# pedra/madeira/telha/corda/ferro não lerem chapados. A peça
	# de produção segue intacta; isto é só a cópia da prévia.
	if _grao_cache != null:
		return _grao_cache
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var cel := sin(floor(x / 9.0) * 127.1
				+ floor(y / 9.0) * 311.7) * 43758.5453
			cel = cel - floor(cel)
			var fio := sin(x * 1.35 + cel * 7.0) * 0.045
			var junta := 0.78 if x % 32 < 3 or y % 32 < 3 else 1.0
			var v := clampf((0.86 + cel * 0.14 + fio) * junta, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	_grao_cache = ImageTexture.create_from_image(img)
	return _grao_cache

func _mat(cor: Color) -> StandardMaterial3D:
	if not _mats.has(cor):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.albedo_texture = _grao()
		m.uv1_scale = Vector3(2.0, 2.0, 1.0)
		m.texture_filter = BaseMaterial3D\
			.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.85
		if cor == Color.WHITE:
			m.vertex_color_use_as_albedo = true
		_mats[cor] = m
	return _mats[cor]

func cx(pai: Node3D, pos: Vector3, tam: Vector3, cor: Color,
		rot := Vector3.ZERO) -> void:
	var chave := str(pai.get_instance_id())
	if not _grupos.has(chave):
		_grupos[chave] = {"pai": pai, "itens": []}
	(_grupos[chave]["itens"] as Array).append([pos, tam, rot, cor])
	total_caixas += 1

func _fundir() -> void:
	for chave in _grupos:
		var g: Dictionary = _grupos[chave]
		var itens: Array = g["itens"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _mat(Color.WHITE)
		mm.mesh = mesh
		mm.instance_count = itens.size()
		var limites := AABB()
		for i in range(itens.size()):
			var pos: Vector3 = itens[i][0]
			var tam: Vector3 = itens[i][1]
			var rot: Vector3 = itens[i][2]
			var basis := Basis.from_euler(rot) * Basis.from_scale(tam)
			mm.set_instance_transform(i, Transform3D(basis, pos))
			mm.set_instance_color(i, itens[i][3])
			limites = limites.merge(AABB(pos - tam * 0.75, tam * 1.5))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.custom_aabb = limites.grow(0.5)
		(g["pai"] as Node3D).add_child(mmi)
		grupos_fundidos += 1
	_grupos.clear()

func _cilindro(pai: Node3D, pos: Vector3, raio: float, altura: float,
		cor: Color, rot := Vector3.ZERO, lados := 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio
	mesh.bottom_radius = raio
	mesh.height = altura
	mesh.radial_segments = lados
	mesh.material = _mat(cor)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi

func _balde(pai: Node3D, pos: Vector3, com_agua: bool) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	pai.add_child(b)
	# Balde OCO: 8 tábuas verticais largas fora + 8 dentro mais
	# escuras, fundo visível, aros de ferro em ANEL (torus) — nada
	# de laje maciça quadrada, que fechava o interior e cujos
	# cantos liam como espinhos/pente por fora.
	for i in 8:
		var a := i * PI / 4.0
		var tom := MADEIRA_CLARA if i % 2 == 0 else MADEIRA
		cx(b, Vector3(sin(a) * 0.19, 0.0, cos(a) * 0.19),
			Vector3(0.16, 0.42, 0.05), tom, Vector3(0, a, 0))
		cx(b, Vector3(sin(a) * 0.155, -0.01, cos(a) * 0.155),
			Vector3(0.13, 0.38, 0.03), Color(0.30, 0.20, 0.12),
			Vector3(0, a, 0))
	# Fundo por fora e fundo interno legível quando vazio.
	_cilindro(b, Vector3(0, -0.20, 0), 0.19, 0.05, MADEIRA, Vector3.ZERO, 16)
	_cilindro(b, Vector3(0, -0.155, 0), 0.155, 0.03,
		Color(0.36, 0.25, 0.15), Vector3.ZERO, 16)
	# Aros metálicos em anel + bordo de madeira em anel.
	for aro in [[0.14, FERRO], [-0.13, FERRO], [0.215, MADEIRA]]:
		var mi := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.19
		torus.outer_radius = 0.24
		torus.rings = 16
		torus.ring_segments = 6
		torus.material = _mat(aro[1])
		mi.mesh = torus
		mi.position.y = aro[0]
		b.add_child(mi)
	# Alça simples em arco de 3 caixas finas.
	cx(b, Vector3(-0.19, 0.33, 0), Vector3(0.04, 0.26, 0.04), FERRO)
	cx(b, Vector3(0.19, 0.33, 0), Vector3(0.04, 0.26, 0.04), FERRO)
	cx(b, Vector3(0, 0.47, 0), Vector3(0.42, 0.04, 0.04), FERRO)
	if com_agua:
		# Água dentro, abaixo do bordo, com brilho. Nós
		# guardados em meta para ligar/desligar (encher).
		var agua_b := _cilindro(b, Vector3(0, 0.12, 0), 0.15,
			0.04, AGUA, Vector3.ZERO, 16)
		var brilho_b := _cilindro(b, Vector3(0.03, 0.145, 0),
			0.08, 0.012, Color(0.75, 0.97, 0.98),
			Vector3.ZERO, 12)
		brilho_b.scale.z = 0.35
		b.set_meta("agua_balde", [agua_b, brilho_b])
	return b

func _ready() -> void:
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	add_child(corpo)

	# Anel de pedra octogonal: 8 blocos grandes × 3 fiadas.
	var cores := [PEDRA, PEDRA_CLARA, PEDRA_ESCURA, PEDRA]
	for fiada in 3:
		var y := 0.20 + fiada * 0.38
		var raio := 1.02 if fiada < 2 else 1.06
		var prof := 0.40 if fiada < 2 else 0.46
		for i in 8:
			var a := i * PI / 4.0 + (PI / 8.0 if fiada == 1 else 0.0)
			var cor: Color = cores[(i + fiada) % 4]
			if fiada == 0 and i % 3 == 0:
				cor = MUSGO
			cx(corpo, Vector3(sin(a) * raio, y, cos(a) * raio),
				Vector3(0.86, 0.37, prof), cor, Vector3(0, a, 0))
	# Interior OCO com profundidade: parede interna octogonal em
	# 2 fiadas grandes descendo da borda (1,15 m) até perto do
	# fundo, escurecendo para baixo. Nada de cilindro maciço com
	# tampa — era ele que lia como interior sólido sem fundo.
	var tons_internos := [Color(0.30, 0.32, 0.31),
		Color(0.17, 0.19, 0.19)]
	for fiada in 2:
		var y_int := 0.88 - fiada * 0.52
		for i in 8:
			var a := i * PI / 4.0
			cx(corpo, Vector3(sin(a) * 0.84, y_int, cos(a) * 0.84),
				Vector3(0.70, 0.54, 0.10), tons_internos[fiada],
				Vector3(0, a, 0))
	# Borda interna legível: lábio claro logo abaixo do topo do anel.
	for i in 8:
		var a := i * PI / 4.0
		cx(corpo, Vector3(sin(a) * 0.86, 1.10, cos(a) * 0.86),
			Vector3(0.72, 0.10, 0.14), PEDRA_CLARA, Vector3(0, a, 0))
	# Fundo escuro abaixo da água (sombra de profundidade).
	_cilindro(corpo, Vector3(0, 0.16, 0), 0.84, 0.06,
		Color(0.07, 0.10, 0.11), Vector3.ZERO, 16)
	# Água turquesa bem mais baixa: 0,79 m abaixo da borda.
	agua = _cilindro(corpo, Vector3(0, NIVEL_AGUA, 0), 0.80, 0.05,
		AGUA, Vector3.ZERO, 20)
	(agua.mesh as CylinderMesh).material = _mat(AGUA)
	brilhos = Node3D.new()
	brilhos.position.y = NIVEL_AGUA + 0.04
	corpo.add_child(brilhos)
	for i in 3:
		var a := i * TAU / 3.0
		cx(brilhos, Vector3(sin(a) * 0.42, 0, cos(a) * 0.42),
			Vector3(0.42, 0.015, 0.09), Color(0.75, 0.97, 0.98),
			Vector3(0, a + 0.5, 0))

	# Postes e travessas.
	for lado in [-1.0, 1.0]:
		cx(corpo, Vector3(lado * 1.08, 1.38, 0),
			Vector3(0.26, 2.76, 0.26), MADEIRA)
		cx(corpo, Vector3(lado * 1.08, 0.14, 0),
			Vector3(0.44, 0.28, 0.44), PEDRA_ESCURA)
		# Escoras diagonais do telhado.
		cx(corpo, Vector3(lado * 1.08, 2.55, 0.42),
			Vector3(0.16, 0.85, 0.16), MADEIRA,
			Vector3(deg_to_rad(42), 0, 0))
		cx(corpo, Vector3(lado * 1.08, 2.55, -0.42),
			Vector3(0.16, 0.85, 0.16), MADEIRA,
			Vector3(deg_to_rad(-42), 0, 0))
	cx(corpo, Vector3(0, 2.72, 0), Vector3(2.55, 0.20, 0.20),
		MADEIRA)

	# Telhado de duas águas: lajes + telhas grandes em fileiras.
	var incl := deg_to_rad(36)
	for lado in [-1.0, 1.0]:
		var centro := Vector3(0, 3.16, lado * 0.62)
		cx(corpo, centro, Vector3(2.85, 0.13, 1.50), MADEIRA,
			Vector3(lado * incl, 0, 0))
		var tons := [TELHA, TELHA_CLARA, TELHA_CINZA, TELHA]
		for fileira in 3:
			for col in 4:
				var dz := -0.52 + fileira * 0.52
				var local := Vector3(-1.14 + col * 0.76, 0.10, dz)
				var rot := Basis.from_euler(Vector3(lado * incl, 0, 0))
				cx(corpo, centro + rot * local,
					Vector3(0.70, 0.07, 0.48),
					tons[(col + fileira + (1 if lado > 0 else 0)) % 4],
					Vector3(lado * incl, 0, 0))
	cx(corpo, Vector3(0, 3.60, 0), Vector3(2.95, 0.18, 0.30),
		MADEIRA_CLARA)

	# Sarilho com corda enrolada e manivela no +X.
	sarilho = Node3D.new()
	sarilho.position = Vector3(0, 2.18, 0)
	add_child(sarilho)
	_cilindro(sarilho, Vector3.ZERO, 0.17, 1.95, MADEIRA_CLARA,
		Vector3(0, 0, PI / 2), 12)
	for i in 5:
		_cilindro(sarilho, Vector3(-0.24 + i * 0.12, 0, 0), 0.21,
			0.09, CORDA, Vector3(0, 0, PI / 2), 12)
	for lado in [-1.0, 1.0]:
		_cilindro(sarilho, Vector3(lado * 0.42, 0, 0), 0.26, 0.07,
			MADEIRA, Vector3(0, 0, PI / 2), 12)
	manivela = Node3D.new()
	manivela.position = Vector3(1.28, 2.18, 0)
	add_child(manivela)
	cx(manivela, Vector3(0.10, 0, 0), Vector3(0.28, 0.09, 0.09),
		MADEIRA)
	cx(manivela, Vector3(0.22, -0.22, 0), Vector3(0.09, 0.52, 0.09),
		MADEIRA)
	cx(manivela, Vector3(0.38, -0.46, 0), Vector3(0.42, 0.11, 0.11),
		MADEIRA_CLARA)

	# Corda e balde pendurado; segundo balde na borda, como a folha.
	corda = _cilindro(self, Vector3(0, 1.9, 0), 0.025, 1.0, CORDA,
		Vector3.ZERO, 6)
	balde = _balde(self, Vector3(0, 1.62, 0), true)
	_balde(corpo, Vector3(0.72, 1.38, 0.55), false)

	# Sombra de contato.
	var sombra := _cilindro(corpo, Vector3(0, 0.02, 0), 1.45, 0.02,
		Color(0, 0, 0, 0.22), Vector3.ZERO, 20)
	sombra.name = "SombraContatoPoco"
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.22)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(sombra.mesh as CylinderMesh).material = sm
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Colisão: anel + postes, formas diretas sob o modelo
	# (o StaticBody é o corpo da construção no placement).
	# Fantasma não leva colisores.
	var corpo_col: Node3D = self
	var forma_anel := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.28
	cil.height = 1.15
	forma_anel.shape = cil
	forma_anel.position.y = 0.58
	if ghost_mat == null:
		corpo_col.add_child(forma_anel)
	for lado in [-1.0, 1.0]:
		var forma_poste := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(0.30, 2.76, 0.30)
		forma_poste.shape = caixa
		forma_poste.position = Vector3(lado * 1.08, 1.38, 0)
		if ghost_mat == null:
			corpo_col.add_child(forma_poste)

	_fundir()
	set_fase(0.0)
	set_cheio(cheio)
	if ghost_mat != null:
		_aplicar_fantasma(self)

func set_fase(f: float) -> void:
	fase = clampf(f, 0.0, 1.0)
	# Fundo do balde (centro −0,23 m) toca a água a 0,36 m sem
	# atravessar: centro final 0,59 m, descida total 1,03 m.
	var y_balde := lerpf(1.62, 0.59, fase)
	if balde:
		balde.position.y = y_balde
	if corda:
		var topo := 2.05
		var fundo := y_balde + 0.50
		corda.scale.y = maxf(topo - fundo, 0.05)
		corda.position.y = (topo + fundo) / 2.0
	if sarilho:
		sarilho.rotation.x = fase * TAU * 2.0
	if manivela:
		manivela.rotation.x = fase * TAU * 2.0

func _process(delta: float) -> void:
	_tempo += delta
	if agua:
		agua.position.y = NIVEL_AGUA + sin(_tempo * 1.6) * 0.012
	if brilhos:
		brilhos.rotation.y = _tempo * 0.25


func _aplicar_fantasma(no: Node) -> void:
	if no is MeshInstance3D:
		(no as MeshInstance3D).material_override = ghost_mat
		(no as MeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if no is MultiMeshInstance3D:
		(no as MultiMeshInstance3D).material_override = ghost_mat
		(no as MultiMeshInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for filho in no.get_children():
		_aplicar_fantasma(filho)


func set_cheio(v: bool) -> void:
	cheio = v
	if balde != null and balde.has_meta("agua_balde"):
		for no in balde.get_meta("agua_balde"):
			(no as Node3D).visible = v


static func construir(parent: Node,
		ghost: Material = null) -> Dictionary:
	# Mesmo padrão da mesa/árvore: fantasma e sólido usam a
	# mesma geometria; o fantasma só troca o material pelo
	# verde/vermelho translúcido e não leva colisores. O
	# modelo constrói-se no _ready (ao entrar na árvore);
	# devolve-se o nó para o placement animar fase/cheio.
	var modelo = load("res://scripts/poco.gd").new()
	modelo.name = "PocoModelo"
	modelo.ghost_mat = ghost
	parent.add_child(modelo)
	return {"modelo": modelo, "animando": false, "t": 0.0}
