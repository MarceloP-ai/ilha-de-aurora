extends RefCounted
## Nova Cabana (2026-12-18, aprovada pelo Marcelo) a partir da folha do
## Marcelo 420319_1_dmcy.png -- barraco improvisado de
## sobrevivente: telhado de UMA agua de tabuas com remendos
## de pano e palha, paredes de tabuas horizontais tortas com
## frestas apenas visuais (fundo escuro recuado fecha a
## parede; colisor e abrigo de chuva/lobo intactos), porta e
## janela na frente, toldo de pano em postes, pes de pedra.
## Madeira clareada e pontas grossas para o diorama brinquedo.
##
## Mesma mecanica da cabana atual: pegada 4,76 x 3,90,
## interior livre 3,48 x 2,88, cama 2,7 x 1,0 encostada aos
## fundos (centro local z=-0,90), porta 1,15 x 2,74 (Nino
## 2,59), custo/fantasma/fade/save em placement.gd intactos.
## Quatro malhas fundidas com o atlas proprio das texturas
## do ZIP (materiais/texturas/cabana_atlas_zip.png, 4x3,
## gerado por tools/gerar_atlas_cabana_zip.py): estatica,
## frente, lateral leste e telhado (tres desvanecem com o
## Nino dentro). Cada tabua usa uma faixa da celula de
## tabuas (UV normalizada por peca): sem colapso de UV.

const REG_TRONCOS := 0
const REG_TOPO := 1
const REG_PALHA := 2
const REG_PORTA := 3
const REG_PEDRA_CHAMINE := 4
const REG_PISO := 5
const REG_TECIDO := 6
const REG_MUSGO := 7
const REG_VIGA := 8
const REG_CORDA := 9
const REG_FUNDO := 10

const METADE := Vector2(2.38, 1.95)
const INTERIOR_METADE := Vector2(1.74, 1.44)
const CAMA_LOCAL := Vector2(0.0, -0.90)
const PORTA_CENTRO_X := 0.35
const PORTA_LARGURA := 1.15
const PORTA_ALTURA := 2.74

const TOM := Color(1.06, 1.03, 0.99)
const TOM_MEDIO := Color(1.00, 0.98, 0.95)
const TOM_ESCURO := Color(0.92, 0.89, 0.85)
const TOM_QUENTE := Color(1.05, 1.00, 0.93)
const FUNDO_ESCURO := Color(0.85, 0.80, 0.74)
## Clareamento 2026-12-18: lateral leste e o lado de sombra na
## camara do jogo; multiplicador quente so nela (frente intacta).
const TOM_LATERAL := Color(1.10, 1.08, 1.05)
const FUNDO_LATERAL := Color(0.98, 0.93, 0.87)
const TOM_CORDA := Color(1, 1, 1)
## Janela do pano dentro da celula do tecido (sem a moldura de
## madeira nem os grampos da folha do atlas).
const JANELA_PANO := Rect2(0.03, 0.03, 0.94, 0.94)

const INCLINACAO := 0.161
const PAREDE_BASE := 1.32
const LINHA := 0.34

static var _malhas_cache: Dictionary = {}
static var _mat_cache: ShaderMaterial = null
static var _shader_opaco_cache: Shader = null
const SHADER_TEXTURA := preload(
	"res://shaders/cabana_textura.gdshader")
static var _semente := 0


static func construir(parent: Node, material_fantasma: Material = null) -> Array:
	var fantasma := material_fantasma != null
	var fade_mats: Array = []
	for grupo in ["Estatica", "Frente", "Lateral", "Telhado"]:
		var mi := MeshInstance3D.new()
		mi.name = "Cabana" + grupo
		mi.mesh = _malha(grupo)
		if fantasma:
			mi.material_override = material_fantasma
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif grupo == "Estatica":
			mi.material_override = _material_opaco()
		else:
			# Correcao 2026-12-18 (lado da cabana sumia no
			# S24 com o Nino fora): fora do fade, variante
			# OPACA do shader (sem escrita de ALPHA) -- com
			# ALPHA sempre escrito os 4 grupos caiam na fila
			# transparente sem profundidade e o piso pintava
			# sobre a parte baixa da parede. O shader com
			# "alfa" so entra com o Nino no interior
			# (main.gd _update_roof_fade troca o material).
			# O clareamento da lateral leste vive na "tinta"
			# das duas variantes.
			var opaco := _material_opaco().duplicate() \
				as ShaderMaterial
			var fade := _material().duplicate() as ShaderMaterial
			fade.set_shader_parameter("alfa", 1.0)
			if grupo == "Lateral":
				opaco.set_shader_parameter("tinta",
					Vector3(1.20, 1.16, 1.11))
				fade.set_shader_parameter("tinta",
					Vector3(1.20, 1.16, 1.11))
			mi.material_override = opaco
			fade_mats.append({"mi": mi, "opaco": opaco,
				"fade": fade})
		parent.add_child(mi)
	if not fantasma:
		_colisores(parent)
	return fade_mats


static func _material() -> ShaderMaterial:
	if _mat_cache == null:
		_mat_cache = ShaderMaterial.new()
		_mat_cache.shader = SHADER_TEXTURA
		_mat_cache.set_shader_parameter("atlas", load(
			"res://materiais/texturas/cabana_atlas_zip.png"))
		_mat_cache.set_shader_parameter("alfa", 1.0)
		_mat_cache.set_shader_parameter("tinta", Vector3.ONE)
	return _mat_cache


static func _material_opaco() -> ShaderMaterial:
	# Variante opaca gerada do MESMO shader, sem a linha
	# que escreve ALPHA: uma so fonte de verdade, sem
	# ficheiro duplicado a divergir. Sem ALPHA a malha
	# fica na fila opaca, com escrita de profundidade.
	if _shader_opaco_cache == null:
		_shader_opaco_cache = Shader.new()
		_shader_opaco_cache.code = SHADER_TEXTURA.code.replace(
			"\tALPHA = alfa;\n", "")
	var m := ShaderMaterial.new()
	m.shader = _shader_opaco_cache
	m.set_shader_parameter("atlas", load(
		"res://materiais/texturas/cabana_atlas_zip.png"))
	m.set_shader_parameter("tinta", Vector3.ONE)
	return m


static func _malha(grupo: String) -> ArrayMesh:
	if _malhas_cache.has(grupo):
		return _malhas_cache[grupo]
	_semente = 0
	var pecas: Array = []
	match grupo:
		"Estatica":
			_piso_e_pes(pecas)
			_parede_fundos(pecas)
			_parede_lateral(pecas, -1.85, false)
			_poste_canto(pecas, -1.85, -1.55, 3.78)
			_poste_canto(pecas, 1.85, -1.55, 3.78, TOM_LATERAL)
			_poste_canto(pecas, -1.85, 1.55, 4.34)
		"Frente":
			_parede_frente(pecas)
			_poste_canto(pecas, 1.85, 1.55, 4.34, TOM_LATERAL)
			_toldo(pecas)
		"Lateral":
			_parede_lateral(pecas, 1.85, true)
		"Telhado":
			_telhado(pecas)
	var malha := _fundir(pecas)
	_malhas_cache[grupo] = malha
	return malha


static func _varia(amp: float) -> float:
	_semente += 1
	return sin(float(_semente) * 12.9898) * amp


static func _fatia() -> float:
	_semente += 1
	return [0.02, 0.24, 0.50, 0.78][_semente % 4]


static func _tom_tabua() -> Color:
	_semente += 1
	match _semente % 4:
		0: return TOM
		1: return TOM_MEDIO
		2: return TOM_QUENTE
		_: return TOM_ESCURO


static func _fiada_x(pecas: Array, z: float, y: float,
		aberturas: Array) -> void:
	var intervalos: Array = [[-1.85, 1.85]]
	for ab in aberturas:
		var novos: Array = []
		for iv in intervalos:
			if ab[0] > iv[0]:
				novos.append([iv[0], minf(ab[0], iv[1])])
			if ab[1] < iv[1]:
				novos.append([maxf(ab[1], iv[0]), iv[1]])
		intervalos = novos
	for iv in intervalos:
		var ini: float = iv[0]
		var fim: float = iv[1]
		if fim - ini < 0.12:
			continue
		var n := maxi(1, int(ceil((fim - ini) / 1.28)))
		var larg := (fim - ini) / float(n)
		for i in n:
			var cx := ini + larg * (float(i) + 0.5)
			_caixa(pecas,
				Vector3(cx + _varia(0.012), y + _varia(0.014),
					z + _varia(0.016)),
				Vector3(larg - 0.025, 0.30, 0.15), _tom_tabua(),
				Vector3(0, _varia(0.012), _varia(0.016)),
				REG_TRONCOS, false, false, 0, _fatia())


static func _fiada_z(pecas: Array, x: float, y: float,
		z_ini: float, z_fim: float, aberturas: Array,
		tom_mult := Color(1, 1, 1)) -> void:
	var intervalos: Array = [[z_ini, z_fim]]
	for ab in aberturas:
		var novos: Array = []
		for iv in intervalos:
			if ab[0] > iv[0]:
				novos.append([iv[0], minf(ab[0], iv[1])])
			if ab[1] < iv[1]:
				novos.append([maxf(ab[1], iv[0]), iv[1]])
		intervalos = novos
	for iv in intervalos:
		var ini: float = iv[0]
		var fim: float = iv[1]
		if fim - ini < 0.12:
			continue
		var n := maxi(1, int(ceil((fim - ini) / 1.10)))
		var larg := (fim - ini) / float(n)
		for i in n:
			var cz := ini + larg * (float(i) + 0.5)
			_caixa(pecas,
				Vector3(x + _varia(0.016), y + _varia(0.014),
					cz + _varia(0.012)),
				Vector3(0.15, 0.30, larg - 0.025),
				_tom_tabua() * tom_mult,
				Vector3(_varia(0.016), _varia(0.012), 0),
				REG_TRONCOS, false, false, 0, _fatia())


static func _piso_e_pes(pecas: Array) -> void:
	for ix in 4:
		for iz in 3:
			var centro := Vector3(-1.395 + float(ix) * 0.93, 0.99,
				-1.033333 + float(iz) * 1.033333)
			var rot := Vector3(0, PI, 0) if (ix + iz) % 2 else Vector3.ZERO
			_caixa(pecas, centro, Vector3(0.93, 0.06, 1.033333),
				TOM_QUENTE * Color(0.94, 0.92, 0.90), rot,
				REG_PISO, false, true, 0,
				[0.02, 0.24, 0.50, 0.78][(ix + iz * 2) % 4])
	for px in [-1.85, 0.0, 1.85]:
		for pz in [-1.55, 1.55]:
			_caixa(pecas, Vector3(px, 1.20, pz),
				Vector3(0.46, 0.42, 0.46), TOM_MEDIO,
				Vector3(0, _varia(0.05), 0), REG_PEDRA_CHAMINE,
				false, true, 0, -1.0,
				Rect2(0.04 if px < 0.5 else 0.50, 0.04, 0.46, 0.46))
	for pz in [-0.55, 0.55]:
		for px in [-1.85, 1.85]:
			_caixa(pecas, Vector3(px, 1.18, pz),
				Vector3(0.42, 0.38, 0.42), TOM,
				Vector3(0, _varia(0.05), 0), REG_PEDRA_CHAMINE,
				false, true, 0, -1.0,
				Rect2(0.50 if px < 0.0 else 0.04, 0.50, 0.46, 0.46))
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 1.04, 1.72),
		Vector3(1.35, 0.08, 0.42), TOM_MEDIO, Vector3(0, 0.02, 0),
		REG_TRONCOS, false, false, 0, _fatia())
	for spec in [[Vector3(-1.55, 1.10, 1.80), Vector3(0.80, 0.20, 0.04)],
			[Vector3(2.10, 1.10, -0.6), Vector3(0.04, 0.20, 0.85)],
			[Vector3(0.8, 1.10, -1.80), Vector3(0.90, 0.20, 0.04)]]:
		_caixa(pecas, spec[0], spec[1], TOM, Vector3.ZERO, REG_MUSGO,
			false, true, 0, -1.0, Rect2(0.08, 0.08, 0.55, 0.55))


static func _fundo_parede_x(pecas: Array, z: float, y_topo: float) -> void:
	_caixa(pecas, Vector3(0, (PAREDE_BASE + y_topo) * 0.5, z),
		Vector3(3.68, y_topo - PAREDE_BASE, 0.10), FUNDO_ESCURO,
		Vector3.ZERO, REG_FUNDO)


static func _parede_fundos(pecas: Array) -> void:
	_fundo_parede_x(pecas, -1.52, 3.70)
	var y := PAREDE_BASE + LINHA * 0.5
	while y < 3.70:
		_fiada_x(pecas, -1.60, y, [])
		y += LINHA
	_caixa(pecas, Vector3(0, 2.50, -1.72), Vector3(0.24, 2.42, 0.16),
		TOM, Vector3(0, 0, 0.015), REG_VIGA)
	_caixa(pecas, Vector3(-0.85, 2.45, -1.71), Vector3(2.05, 0.24, 0.10),
		TOM_MEDIO, Vector3(0, 0, 0.42), REG_TRONCOS,
		false, false, 0, _fatia())
	_caixa(pecas, Vector3(0, 3.78, -1.58), Vector3(3.95, 0.16, 0.24),
		TOM, Vector3.ZERO, REG_VIGA, false, false, 0, 2.10)


static func _parede_frente(pecas: Array) -> void:
	var porta := [PORTA_CENTRO_X - PORTA_LARGURA * 0.5,
		PORTA_CENTRO_X + PORTA_LARGURA * 0.5]
	# Fundo escuro com o vao da porta livre.
	for iv in [[-1.85, porta[0]], [porta[1], 1.85]]:
		_caixa(pecas,
			Vector3((iv[0] + iv[1]) * 0.5, 2.84, 1.52),
			Vector3(iv[1] - iv[0], 3.04, 0.10), FUNDO_ESCURO,
			Vector3.ZERO, REG_FUNDO)
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 4.21, 1.52),
		Vector3(PORTA_LARGURA, 0.30, 0.10), FUNDO_ESCURO,
		Vector3.ZERO, REG_FUNDO)
	var janela := [-1.35, -0.75]
	var y := PAREDE_BASE + LINHA * 0.5
	while y < 4.36:
		var aberturas: Array = []
		if y - 0.15 < PAREDE_BASE + PORTA_ALTURA:
			aberturas.append(porta)
		if y > 2.42 and y < 3.18:
			aberturas.append(janela)
		_fiada_x(pecas, 1.60, y, aberturas)
		y += LINHA
	_caixa(pecas, Vector3(-1.05, 2.80, 1.50), Vector3(0.60, 0.70, 0.06),
		Color(0.14, 0.16, 0.20), Vector3.ZERO, REG_FUNDO)
	_moldura(pecas, Vector3(-1.05, 2.80, 1.66), 0.60, 0.70, 0.0, 0.035)
	for px in [porta[0] - 0.07, porta[1] + 0.07]:
		_caixa(pecas, Vector3(px, 2.62, 1.62), Vector3(0.15, 2.72, 0.24),
			TOM, Vector3(0, 0, _varia(0.02)), REG_VIGA)
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 4.02, 1.62),
		Vector3(PORTA_LARGURA + 0.34, 0.17, 0.24), TOM,
		Vector3(0, 0, 0.018), REG_VIGA, false, false, 0, 2.10)
	_caixa(pecas, Vector3(1.42, 2.40, 1.36), Vector3(1.02, 2.66, 0.08),
		TOM, Vector3.ZERO, REG_PORTA, true, false, 0, -1.0,
		Rect2(0.03, 0.03, 0.94, 0.94))
	_caixa(pecas, Vector3(-1.08, 3.62, 1.74), Vector3(1.18, 0.78, 0.05),
		TOM, Vector3(0.03, 0, 0.02), REG_TECIDO, true, false, 0, -1.0,
		JANELA_PANO)
	_caixa(pecas, Vector3(-1.52, 3.42, 1.76), Vector3(0.34, 0.52, 0.04),
		TOM, Vector3(0.05, 0.06, -0.05), REG_TECIDO, true, false, 0,
		-1.0, JANELA_PANO)
	for fx in [-1.48, -1.16, -0.84, -0.56]:
		_caixa(pecas, Vector3(fx, 3.16 + _varia(0.03), 1.75),
			Vector3(0.20, 0.20, 0.035), TOM,
			Vector3(0.10, 0, _varia(0.08)), REG_TECIDO, true, false,
			0, -1.0, JANELA_PANO)
	_caixa(pecas, Vector3(-1.08, 4.04, 1.74), Vector3(1.30, 0.06, 0.06),
		TOM_ESCURO, Vector3.ZERO, REG_VIGA, false, false, 0, 2.10)
	_caixa(pecas, Vector3(1.28, 4.04, 1.72), Vector3(0.95, 0.48, 0.07),
		TOM, Vector3(0.02, 0, -0.015), REG_PALHA, false, true, 0,
		-1.0, Rect2(0.04, 0.04, 0.92, 0.88))
	for fx in [0.94, 1.16, 1.40, 1.62]:
		_caixa(pecas, Vector3(fx, 3.74 + _varia(0.025), 1.74),
			Vector3(0.13, 0.22, 0.045), TOM,
			Vector3(0.08, 0, _varia(0.07)), REG_PALHA, false, true,
			0, -1.0, Rect2(0.30, 0.55, 0.34, 0.40))
	_corda_x(pecas, Vector3(1.28, 4.24, 1.78), 1.02)
	_caixa(pecas, Vector3(0, 4.42, 1.60), Vector3(3.95, 0.17, 0.26),
		TOM, Vector3.ZERO, REG_VIGA, false, false, 0, 2.10)


static func _parede_lateral(pecas: Array, x: float, com_janela: bool) -> void:
	var sinal := signf(x)
	var clarear := x > 0.0
	var tom_mult := TOM_LATERAL if clarear else Color(1, 1, 1)
	var fundo := FUNDO_LATERAL if clarear else FUNDO_ESCURO
	# Fundo escuro em degraus, abaixo do forro do telhado.
	for seg in [[-1.55, -0.50, 3.87], [-0.50, 0.55, 4.04],
			[0.55, 1.55, 4.20]]:
		_caixa(pecas,
			Vector3(x - sinal * 0.03, (PAREDE_BASE + seg[2]) * 0.5,
				(seg[0] + seg[1]) * 0.5),
			Vector3(0.10, seg[2] - PAREDE_BASE, seg[1] - seg[0]),
			fundo, Vector3.ZERO, REG_FUNDO)
	var y := PAREDE_BASE + LINHA * 0.5
	while y < 4.36:
		var z_ini := clampf((y + 0.17 - 4.03) / INCLINACAO, -1.55, 1.55)
		var aberturas: Array = []
		if com_janela and y > 2.42 and y < 3.18:
			aberturas.append([-0.37, 0.37])
		_fiada_z(pecas, x + sinal * 0.05, y, z_ini, 1.55, aberturas,
			tom_mult)
		y += LINHA
	if com_janela:
		_caixa(pecas, Vector3(x - sinal * 0.05, 2.80, 0),
			Vector3(0.06, 0.70, 0.74), Color(0.14, 0.16, 0.20),
			Vector3.ZERO, REG_FUNDO)
		_moldura(pecas, Vector3(x + sinal * 0.11, 2.80, 0),
			0.74, 0.70, PI * 0.5, -0.03, tom_mult)
	_caixa(pecas, Vector3(x + sinal * 0.14, 2.45, -0.15),
		Vector3(0.10, 0.26, 2.35), TOM_MEDIO * tom_mult,
		Vector3(0.40 * sinal, 0, 0), REG_TRONCOS,
		false, false, 0, _fatia())
	_caixa(pecas, Vector3(x, 4.10, 0), Vector3(0.24, 0.16, 3.45),
		TOM * tom_mult, Vector3(-INCLINACAO, 0, 0), REG_VIGA,
		false, false, 0, 2.10)


static func _poste_canto(pecas: Array, px: float, pz: float,
		y_topo: float, tom_mult := Color(1, 1, 1)) -> void:
	var altura := y_topo - 1.30
	_caixa(pecas, Vector3(px, 1.30 + altura * 0.5, pz),
		Vector3(0.30, altura, 0.30), TOM * tom_mult,
		Vector3(_varia(0.014), 0, _varia(0.014)), REG_VIGA)
	for fy in [0.38, 0.72]:
		_cilindro(pecas, Vector3(px, 1.30 + altura * fy, pz),
			0.21, 0.10, TOM_CORDA, Vector3.ZERO, REG_CORDA, 0.0)


static func _toldo(pecas: Array) -> void:
	_caixa(pecas, Vector3(0.1, 4.04, 1.84), Vector3(3.60, 0.05, 0.62),
		TOM, Vector3(0.42, 0, 0.012), REG_TECIDO, true, false, 0,
		-1.0, JANELA_PANO)
	for fx in [-1.45, -0.85, -0.25, 0.38, 0.98, 1.58]:
		_caixa(pecas,
			Vector3(fx, 3.86 + _varia(0.02), 2.08),
			Vector3(0.42, 0.035, 0.20), TOM,
			Vector3(0.62, 0, _varia(0.05)), REG_TECIDO, true, false,
			0, -1.0, JANELA_PANO)
	_caixa(pecas, Vector3(0.1, 4.30, 1.60), Vector3(3.55, 0.07, 0.09),
		TOM_ESCURO, Vector3.ZERO, REG_VIGA, false, false, 0, 2.10)
	for px in [-1.62, 1.78]:
		_cilindro(pecas, Vector3(px, 2.52, 1.90), 0.075, 2.98,
			TOM * (TOM_LATERAL if px > 0.0 else Color(1, 1, 1)),
			Vector3(0.02, 0, _varia(0.035)), REG_VIGA, 0.10)
		_caixa(pecas, Vector3(px, 1.14, 1.90), Vector3(0.34, 0.30, 0.34),
			TOM_MEDIO, Vector3(0, _varia(0.06), 0),
			REG_PEDRA_CHAMINE, false, true, 0, -1.0,
			Rect2(0.04, 0.50, 0.46, 0.46))


static func _telhado(pecas: Array) -> void:
	_caixa(pecas, Vector3(0, 4.22, 0.02), Vector3(4.34, 0.07, 3.98),
		FUNDO_ESCURO, Vector3(-INCLINACAO, 0, 0), REG_FUNDO)
	for linha in 8:
		var z := -1.66 + float(linha) * 0.497
		var y := 4.30 + INCLINACAO * z + 0.07
		for seg in 3:
			var cx := -1.48 + float(seg) * 1.48
			_caixa(pecas,
				Vector3(cx + _varia(0.02), y + _varia(0.018),
					z + _varia(0.015)),
				Vector3(1.44, 0.11, 0.62),
				_tom_tabua() * Color(0.90, 0.88, 0.86),
				Vector3(-INCLINACAO + _varia(0.014), _varia(0.012),
					_varia(0.012)),
				REG_TRONCOS, false, true, 0, -1.0,
				Rect2(0.04 + 0.06 * float((linha + seg) % 3),
					[0.02, 0.24, 0.48, 0.70][(linha * 3 + seg) % 4],
					0.85, 0.26))
	_caixa(pecas, Vector3(0, 4.56, 1.94), Vector3(4.55, 0.16, 0.18),
		TOM, Vector3(0, 0, 0.01), REG_VIGA, false, false, 0, 2.10)
	_caixa(pecas, Vector3(0, 3.94, -1.86), Vector3(4.40, 0.15, 0.17),
		TOM, Vector3(0, 0, -0.012), REG_VIGA, false, false, 0, 2.10)
	_remendo_pano(pecas, Vector3(-0.80, 0, 0.45), 1.30, 1.05)
	_remendo_palha(pecas, Vector3(1.02, 0, -0.85), 1.20, 0.92)
	_remendo_palha(pecas, Vector3(-1.35, 0, 1.25), 0.85, 0.62)


static func _y_telhado(z: float) -> float:
	return 4.30 + INCLINACAO * z + 0.125


static func _corda_x(pecas: Array, centro: Vector3, comprimento: float) -> void:
	_cilindro(pecas, centro, 0.024, comprimento, TOM_CORDA,
		Vector3(0, 0, PI * 0.5), REG_CORDA, 1.0)
	for s in [-1.0, 1.0]:
		_caixa(pecas, centro + Vector3(s * comprimento * 0.5, 0, 0),
			Vector3(0.075, 0.075, 0.075), TOM_CORDA,
			Vector3(0.3, 0.4, 0.2), REG_CORDA, false, true, 0, -1.0,
			Rect2(0.30, 0.30, 0.40, 0.40))


static func _remendo_pano(pecas: Array, centro: Vector3, larg: float,
		comp: float) -> void:
	var y := _y_telhado(centro.z)
	_caixa(pecas, Vector3(centro.x, y + 0.03, centro.z),
		Vector3(larg, 0.06, comp), TOM,
		Vector3(-INCLINACAO, 0.05, 0.02), REG_TECIDO, true, false, 0,
		-1.0, JANELA_PANO)
	_caixa(pecas, Vector3(centro.x - larg * 0.22, y + 0.075,
			centro.z - comp * 0.16),
		Vector3(larg * 0.58, 0.05, comp * 0.56), TOM,
		Vector3(-INCLINACAO - 0.02, -0.08, -0.03), REG_TECIDO, true,
		false, 0, -1.0, JANELA_PANO)
	_caixa(pecas, Vector3(centro.x + larg * 0.27, y + 0.07,
			centro.z + comp * 0.24),
		Vector3(larg * 0.42, 0.05, comp * 0.40), TOM,
		Vector3(-INCLINACAO + 0.015, 0.10, 0.04), REG_TECIDO, true,
		false, 0, -1.0, JANELA_PANO)
	for i in 5:
		var fx := centro.x - larg * 0.40 + float(i) * larg * 0.20
		_caixa(pecas, Vector3(fx, y - 0.015 + _varia(0.012),
				centro.z - comp * 0.56),
			Vector3(larg * 0.15, 0.03, 0.24), TOM,
			Vector3(-INCLINACAO - 0.55, _varia(0.06), _varia(0.05)),
			REG_TECIDO, true, false, 0, -1.0, JANELA_PANO)
	for dz in [-0.30, 0.28]:
		var cz: float = centro.z + comp * dz
		_corda_x(pecas, Vector3(centro.x, _y_telhado(cz) + 0.105, cz),
			larg * 0.94)


static func _remendo_palha(pecas: Array, centro: Vector3, larg: float,
		comp: float) -> void:
	var y := _y_telhado(centro.z)
	_caixa(pecas, Vector3(centro.x, y + 0.035, centro.z),
		Vector3(larg, 0.07, comp), TOM,
		Vector3(-INCLINACAO, -0.03, -0.015), REG_PALHA, false, true,
		0, -1.0, Rect2(0.04, 0.04, 0.92, 0.88))
	for i in 6:
		var fx := centro.x - larg * 0.42 + float(i) * larg * 0.17
		var fl := comp * (0.92 + 0.10 * sin(float(i) * 2.3))
		_caixa(pecas, Vector3(fx, y + 0.085 + _varia(0.01),
				centro.z + _varia(0.03)),
			Vector3(larg * 0.13, 0.05, fl), TOM,
			Vector3(-INCLINACAO, _varia(0.05), _varia(0.03)),
			REG_PALHA, false, true, 0, -1.0,
			Rect2(0.10 + 0.11 * float(i % 4), 0.05, 0.30, 0.80))
	for i in 6:
		var fx := centro.x - larg * 0.42 + float(i) * larg * 0.17
		_caixa(pecas, Vector3(fx, y - 0.01 + _varia(0.012),
				centro.z - comp * 0.58),
			Vector3(larg * 0.11, 0.035, 0.26), TOM,
			Vector3(-INCLINACAO - 0.50, _varia(0.07), _varia(0.05)),
			REG_PALHA, false, true, 0, -1.0,
			Rect2(0.30, 0.55, 0.34, 0.40))
	for dz in [-0.26, 0.30]:
		var cz: float = centro.z + comp * dz
		_corda_x(pecas, Vector3(centro.x, _y_telhado(cz) + 0.125, cz),
			larg * 0.96)


static func _moldura(pecas: Array, centro: Vector3, largura: float,
		altura: float, yaw: float, torto: float,
		tom_mult := Color(1, 1, 1)) -> void:
	var lado := Vector3(cos(yaw), 0, -sin(yaw))
	for s in [-1.0, 1.0]:
		var p: Vector3 = centro + lado * s * (largura * 0.5 + 0.05)
		_caixa(pecas, p,
			Vector3(0.10, altura + 0.20, 0.16) if yaw == 0.0
				else Vector3(0.16, altura + 0.20, 0.10),
			TOM * tom_mult, Vector3(0, 0, torto * s) if yaw == 0.0
				else Vector3(torto * s, 0, 0), REG_VIGA)
		var q: Vector3 = centro + Vector3(0, s * (altura * 0.5 + 0.05), 0)
		_caixa(pecas, q,
			Vector3(largura + 0.20, 0.10, 0.16) if yaw == 0.0
				else Vector3(0.16, 0.10, largura + 0.20),
			TOM * tom_mult, Vector3(0, 0, torto) if yaw == 0.0
				else Vector3(torto, 0, 0), REG_VIGA,
			false, false, 0, 2.10)


static func _colisores(parent: Node) -> void:
	var caixas: Array = [
		[Vector3(0, 2.68, -1.55), Vector3(3.70, 2.72, 0.22)],
		[Vector3(-1.85, 2.68, 0), Vector3(0.22, 2.72, 3.10)],
		[Vector3(1.85, 2.68, 0), Vector3(0.22, 2.72, 3.10)],
		[Vector3(-1.04, 2.68, 1.55), Vector3(1.62, 2.72, 0.22)],
		[Vector3(1.39, 2.68, 1.55), Vector3(0.93, 2.72, 0.22)],
		[Vector3(PORTA_CENTRO_X, 3.91, 1.55), Vector3(PORTA_LARGURA, 0.26, 0.22)],
		[Vector3(1.42, 2.40, 1.36), Vector3(1.02, 2.66, 0.08)],
	]
	for px in [-1.85, 1.85]:
		for pz in [-1.55, 1.55]:
			caixas.append([Vector3(px, 2.68, pz), Vector3(0.34, 2.86, 0.34)])
	for px in [-1.62, 1.78]:
		caixas.append([Vector3(px, 2.52, 1.90), Vector3(0.20, 2.96, 0.20)])
	for spec in caixas:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = spec[1]
		shape.shape = box_shape
		shape.position = spec[0]
		parent.add_child(shape)


static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot: Vector3, regiao: int, uv_primitiva := false,
		uv_plano := false, uv_telhado := 0, uv_fatia := -1.0,
		uv_janela := Rect2()) -> void:
	var b := BoxMesh.new()
	b.size = size
	if regiao == REG_VIGA and uv_fatia < 0.0 and not uv_primitiva:
		uv_fatia = 0.10
	pecas.append([b, pos, rot, cor, regiao, uv_primitiva, uv_plano,
		uv_telhado, uv_fatia, uv_janela])


static func _cilindro(pecas: Array, pos: Vector3, raio: float,
		altura: float, cor: Color, rot: Vector3, regiao: int,
		uv_fatia := -1.0) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 8
	pecas.append([c, pos, rot, cor, regiao, false, false, 0,
		uv_fatia, Rect2()])


static func _escala_uv(regiao: int) -> float:
	match regiao:
		REG_TRONCOS: return 0.50
		REG_TOPO: return 0.45
		REG_PALHA: return 0.52
		REG_PEDRA_CHAMINE: return 0.55
		REG_PISO: return 0.58
		REG_VIGA: return 0.80
		_: return 0.55


static func _tom_regiao(_regiao: int) -> Color:
	# Amostras do ZIP ja vem na cor final; sem tom extra.
	return Color(1, 1, 1)


static func _fundir(pecas: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uvs2 := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for peca in pecas:
		var malha: PrimitiveMesh = peca[0]
		var offset: Vector3 = peca[1]
		var rot: Vector3 = peca[2]
		var cor: Color = peca[3]
		var regiao: int = peca[4]
		var uv_primitiva: bool = peca[5]
		var uv_plano: bool = peca[6]
		var uv_fatia: float = peca[8] if peca.size() > 8 else -1.0
		var uv_janela: Rect2 = peca[9] if peca.size() > 9 else Rect2()
		var regiao_uv := regiao
		# Variacao por peca deterministica: espelho e janela
		# em U quebram a repeticao das 6 faixas das tabuas e
		# a junta vertical da celula a meio das pecas longas.
		var hash_peca := int(absf(offset.x * 13.0 + offset.y * 7.0
			+ offset.z * 11.0) * 10.0)
		var espelhar := hash_peca % 2 == 1
		var janela_u := 0.14 * float(hash_peca % 4) / 3.0
		var base_rot := Basis.from_euler(rot, EULER_ORDER_YXZ)
		var src: Array = malha.surface_get_arrays(0)
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t: PackedFloat32Array = src[Mesh.ARRAY_TANGENT]
		var uv_src: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
		for i in range(v.size()):
			var vertice: Vector3 = base_rot * v[i] + offset
			var normal: Vector3 = (base_rot * n[i]).normalized()
			verts.append(vertice)
			normals.append(normal)
			# AO analitico em COLOR.a: base junto ao chao,
			# faces de baixo (beiral/forro) e faces viradas
			# para o interior leem mais fundas, sem textura.
			var ao := 1.0
			ao *= lerpf(0.80, 1.0,
				clampf((vertice.y - 0.95) / 1.15, 0.0, 1.0))
			if normal.y < -0.35:
				ao *= 0.84
			var para_dentro := (absf(vertice.x) < 1.80
					and absf(vertice.z) < 1.50
					and vertice.y > 1.30 and vertice.y < 4.35
					and ((absf(normal.x) > 0.7
						and signf(normal.x) != signf(vertice.x))
						or (absf(normal.z) > 0.7
						and signf(normal.z) != signf(vertice.z))))
			if para_dentro:
				ao *= 0.88
			var cor_final := cor * _tom_regiao(regiao)
			cor_final.a = clampf(ao, 0.62, 1.0)
			cores.append(cor_final)
			var f: Vector2
			var f_face := Vector2(0.5, 0.5)
			if (uv_plano or uv_fatia >= 0.0) and malha is BoxMesh:
				var tamanho: Vector3 = (malha as BoxMesh).size
				var an_local := n[i].abs()
				if an_local.y >= an_local.x and an_local.y >= an_local.z:
					f = Vector2(v[i].x / tamanho.x + 0.5,
						v[i].z / tamanho.z + 0.5)
				elif an_local.x >= an_local.z:
					f = Vector2(v[i].z / tamanho.z + 0.5,
						v[i].y / tamanho.y + 0.5)
				else:
					f = Vector2(v[i].x / tamanho.x + 0.5,
						v[i].y / tamanho.y + 0.5)
				f_face = f
				if regiao == REG_VIGA and uv_fatia >= 2.0:
					# Viga horizontal: grao ao longo do
					# comprimento (textura rodada 90 graus).
					f = Vector2(0.10 + f_face.y * 0.11, f_face.x)
				elif regiao == REG_VIGA and uv_fatia >= 0.0:
					# Poste/viga vertical: faixa estreita
					# da amostra, grao na vertical.
					f = Vector2(uv_fatia + f_face.x * 0.11,
						f_face.y)
				elif uv_fatia >= 0.0:
					f.y = uv_fatia + f.y * 0.20
			elif regiao == REG_CORDA:
				# Corda so em tiras finas: janela estreita
				# da amostra, repetida ao longo da tira.
				# Tampas do cilindro leem cor lisa (sem disco).
				if absf(normal.y) > 0.9 or absf(normal.x) > 0.9 \
						and uv_fatia >= 0.5:
					f = Vector2(0.5, 0.5)
				elif uv_fatia >= 0.5:
					f = Vector2(fposmod(uv_src[i].y * 3.0, 1.0),
						0.35 + uv_src[i].x * 0.30)
				else:
					f = Vector2(fposmod(uv_src[i].x * 3.0, 1.0),
						0.35 + uv_src[i].y * 0.30)
			elif regiao == REG_VIGA and uv_fatia >= 0.0:
				f = Vector2(uv_fatia + uv_src[i].x * 0.11,
					uv_src[i].y)
			elif uv_fatia >= 0.0:
				f = Vector2(uv_src[i].x, uv_fatia + uv_src[i].y * 0.11)
			elif uv_primitiva:
				f = uv_src[i]
			else:
				var an := normal.abs()
				var uv_mundo: Vector2
				if an.y >= an.x and an.y >= an.z:
					uv_mundo = Vector2(vertice.x, vertice.z)
				elif an.x >= an.z:
					uv_mundo = Vector2(vertice.z, vertice.y)
				else:
					uv_mundo = Vector2(vertice.x, vertice.y)
				f = uv_mundo * _escala_uv(regiao)
				f = Vector2(fposmod(f.x, 1.0), fposmod(f.y, 1.0))
			if (regiao_uv == REG_TRONCOS or regiao_uv == REG_PISO) \
					and uv_fatia >= 0.0:
				if espelhar:
					f.x = 1.0 - f.x
				f.x = janela_u + f.x * 0.86
			if uv_janela.size.x > 0.0:
				f = uv_janela.position + f * uv_janela.size
			# Topo dos postes de canto: um tronco so da
			# amostra de topo de madeira.
			if regiao == REG_VIGA and malha is BoxMesh \
					and normal.y > 0.9:
				var tam: Vector3 = (malha as BoxMesh).size
				if tam.x <= 0.32 and tam.z <= 0.32 and tam.y > 1.0:
					regiao_uv = REG_TOPO
					f = Vector2(0.20 + f_face.x * 0.60,
						0.04 + f_face.y * 0.42)
			var margem := 0.02
			f = Vector2(margem, margem) + f * (1.0 - margem * 2.0)
			# Atlas proprio do ZIP: grelha 4x3, conteudo 512,
			# margem 32 px extrapolada (pitch 576).
			var celula := Vector2(float(regiao_uv % 4),
				float(regiao_uv / 4))
			uvs.append((celula * 576.0 + Vector2(32.0, 32.0)
				+ f * 512.0) / Vector2(2304.0, 1728.0))
			# UV2: destino + modo. Triplanar so nos destinos
			# sem direcao (pedra, musgo, fundo das frestas);
			# o resto mantem o desenho direcional por UV.
			var triplanar := regiao_uv == REG_PEDRA_CHAMINE \
				or regiao_uv == REG_MUSGO \
				or regiao_uv == REG_FUNDO
			uvs2.append(Vector2(float(regiao_uv),
				1.0 if triplanar else 0.0))
			var tv := base_rot * Vector3(
				t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			tangents.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3]])
		var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		for i in range(idx.size()):
			indices.append(idx[i] + base)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uvs2
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida
