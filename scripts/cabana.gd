extends RefCounted
## Visual da cabana inicial em producao, a partir da folha
## unica do Marcelo (2026-12-14): paredes de tabuas
## horizontais (texturas da folha 386713_0_nf86.png), fundacao de pedra, telhado de palha de duas
## aguas com hera/musgo, chamine de pedra com lareira exterior,
## porta de tabuas com ferragens, pano pendurado, janelas e
## postes de alpendre. Interior VAZIO a pedido dele: os
## objetos da vista interior da referencia (bau, banco,
## fogueira, cama embutida) foram ignorados -- so o piso de
## pedra/terra ficou.
##
## Dimensoes (terreno y=1,0): pegada de validacao 4,76 x 3,90,
## interior livre 3,48 x 2,88, paredes ate y=4,03, porta
## 1,15 x 2,74 (o Nino tem ~2,59 com cabelo), cumeeira a
## y=5,52. A cama de folhas (2,7 x 1,0) encaixa encostada aos
## fundos (centro local z=-0,90) com corredor de 1,84 a frente.
##
## Construtor partilhado: cabana solida e fantasma de
## posicionamento (placement.gd) usam EXATAMENTE a mesma
## geometria; o fantasma so troca o material e nao leva
## colisores. Quatro malhas fundidas com atlas 3x3
## (tools/extrair_texturas_cabana.py): estatica, frente,
## lateral leste e telhado -- as tres ultimas desvanecem
## quando o Nino esta dentro (main.gd _update_roof_fade),
## para a cama e o sono se verem na camara isometrica.
## Custo, calor, encaixe da cama e save ficam em placement.gd.

const REG_TRONCOS := 0
const REG_PEDRA_BASE := 1
const REG_PALHA := 2
const REG_PORTA := 3
const REG_PEDRA_CHAMINE := 4
const REG_PISO := 5
const REG_TECIDO := 6
const REG_MUSGO := 7
const REG_VIGA := 8

const METADE := Vector2(2.38, 1.95)
const INTERIOR_METADE := Vector2(1.74, 1.44)
const CAMA_LOCAL := Vector2(0.0, -0.90)
const PORTA_CENTRO_X := 0.35
const PORTA_LARGURA := 1.15
const PORTA_ALTURA := 2.74

const TOM := Color(0.97, 0.96, 0.94)
const TOM_MEDIO := Color(0.88, 0.87, 0.85)
const TOM_ESCURO := Color(0.72, 0.70, 0.68)
const TOM_QUENTE := Color(1.0, 0.94, 0.86)

static var _malhas_cache: Dictionary = {}
static var _mat_cache: StandardMaterial3D = null


static func construir(parent: Node, material_fantasma: Material = null) -> Array:
	# Devolve os materiais que desvanecem com o Nino dentro
	# (frente, lateral leste, telhado); [] no fantasma.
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
			mi.material_override = _material()
		else:
			var m := _material().duplicate() as StandardMaterial3D
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mi.material_override = m
			fade_mats.append(m)
		parent.add_child(mi)
	if not fantasma:
		_colisores(parent)
	return fade_mats


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.albedo_texture = load(
			"res://materiais/texturas/cabana_atlas.png")
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.roughness = 0.95
		_mat_cache.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat_cache


static func _malha(grupo: String) -> ArrayMesh:
	if _malhas_cache.has(grupo):
		return _malhas_cache[grupo]
	var pecas: Array = []
	match grupo:
		"Estatica":
			_fundacao_e_piso(pecas)
			_parede_fundos(pecas)
			_parede_oeste_e_chamine(pecas)
			_postes_canto(pecas, [-1.85], [-1.55, 1.55])
		"Frente":
			_parede_frente(pecas)
			_postes_canto(pecas, [1.85], [1.55])
			_alpendre(pecas)
		"Lateral":
			_parede_leste(pecas)
			_postes_canto(pecas, [1.85], [-1.55])
		"Telhado":
			_telhado(pecas)
	var malha := _fundir(pecas)
	_malhas_cache[grupo] = malha
	return malha


# ---------- pecas por grupo ----------

static func _fundacao_e_piso(pecas: Array) -> void:
	# Piso interior vazio de pedra/terra, topo a y=1,02 (a cama
	# nasce a y=1,0 sem afundar) e faixa de fundacao de pedra
	# a volta, topo a y=1,32, com musgo nas juntas baixas.
	# O piso vai em 12 ladrilhos (4x3), cada um com a UV
	# primitiva inteira: numa caixa unica a textura esticava
	# uma so vez pelos 3,72x3,10 m sem repetir. Ladrilhos
	# alternados rodam 180 graus para o desenho nao repetir
	# sempre na mesma orientacao; medidas totais intactas.
	for ix in 4:
		for iz in 3:
			var centro := Vector3(-1.395 + float(ix) * 0.93, 0.99,
				-1.033333 + float(iz) * 1.033333)
			var rot := Vector3(0, PI, 0) if (ix + iz) % 2 else Vector3.ZERO
			_caixa(pecas, centro, Vector3(0.93, 0.06, 1.033333),
				TOM_QUENTE, rot, REG_PISO, false, true)
	# Faixas norte/sul/leste/oeste da fundacao.
	_caixa(pecas, Vector3(0, 1.16, -1.66), Vector3(4.16, 0.34, 0.24),
		TOM, Vector3.ZERO, REG_PEDRA_BASE)
	_caixa(pecas, Vector3(-1.28, 1.16, 1.66), Vector3(1.60, 0.34, 0.24),
		TOM, Vector3.ZERO, REG_PEDRA_BASE)
	_caixa(pecas, Vector3(1.55, 1.16, 1.66), Vector3(1.06, 0.34, 0.24),
		TOM, Vector3.ZERO, REG_PEDRA_BASE)
	for px in [-1.96, 1.96]:
		_caixa(pecas, Vector3(px, 1.16, 0), Vector3(0.24, 0.34, 3.56),
			TOM, Vector3.ZERO, REG_PEDRA_BASE)
	# Soleira e degrau de pedra na porta.
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 1.03, 1.66),
		Vector3(1.30, 0.07, 0.30), TOM_MEDIO, Vector3.ZERO, REG_PEDRA_BASE)
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 1.015, 1.86),
		Vector3(1.45, 0.04, 0.22), TOM_MEDIO, Vector3.ZERO, REG_PEDRA_BASE)
	# Musgo na base exterior.
	for spec in [[Vector3(-1.2, 1.10, 1.79), Vector3(0.85, 0.22, 0.03)],
			[Vector3(1.96 + 0.13, 1.10, -0.8), Vector3(0.03, 0.22, 0.95)],
			[Vector3(0.9, 1.10, -1.79), Vector3(0.95, 0.22, 0.03)]]:
		_caixa(pecas, spec[0], spec[1], TOM, Vector3.ZERO, REG_MUSGO)


static func _parede_fundos(pecas: Array) -> void:
	# Parede norte de troncos com janela pequena a leste.
	_caixa(pecas, Vector3(-0.55, 2.68, -1.55), Vector3(2.60, 2.72, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.55, 2.68, -1.55), Vector3(0.60, 2.72, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.0, 1.94, -1.55), Vector3(0.50, 1.24, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.0, 3.60, -1.55), Vector3(0.50, 0.88, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_janela(pecas, Vector3(1.0, 2.86, -1.55), 0.50, 0.60, 0.0)
	_viga_topo(pecas, Vector3(0, 4.08, -1.55), 3.95, 0.0)


static func _parede_oeste_e_chamine(pecas: Array) -> void:
	# Parede oeste de troncos com janela a sul; chamine de
	# pedra encostada por fora com lareira exterior (boca
	# escura e troncos, sem luz nem calor -- mecanica intacta).
	_caixa(pecas, Vector3(-1.85, 2.68, -0.85), Vector3(0.22, 2.72, 1.40),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-1.85, 2.68, 1.32), Vector3(0.22, 2.72, 0.46),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-1.85, 1.90, 0.72), Vector3(0.22, 1.16, 0.74),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-1.85, 3.58, 0.72), Vector3(0.22, 0.92, 0.74),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_janela(pecas, Vector3(-1.85, 2.80, 0.72), 0.74, 0.64, PI * 0.5)
	_viga_topo(pecas, Vector3(-1.85, 4.08, 0), 3.35, PI * 0.5)
	# Base larga da lareira + fuste da chamine ate acima do telhado.
	_caixa(pecas, Vector3(-2.08, 1.62, -0.55), Vector3(0.58, 1.26, 1.15),
		TOM, Vector3.ZERO, REG_PEDRA_CHAMINE)
	_caixa(pecas, Vector3(-2.02, 3.55, -0.55), Vector3(0.50, 2.75, 0.78),
		TOM, Vector3.ZERO, REG_PEDRA_CHAMINE)
	_caixa(pecas, Vector3(-2.02, 5.02, -0.55), Vector3(0.62, 0.20, 0.90),
		TOM_MEDIO, Vector3.ZERO, REG_PEDRA_CHAMINE)
	# Boca escura da lareira e troncos la dentro.
	_caixa(pecas, Vector3(-2.36, 1.38, -0.55), Vector3(0.05, 0.62, 0.62),
		Color(0.16, 0.13, 0.12), Vector3.ZERO, REG_VIGA)
	for i in 3:
		_cilindro(pecas, Vector3(-2.34, 1.18 + float(i) * 0.09,
			-0.68 + float(i) * 0.13), 0.055, 0.48, TOM_MEDIO,
			Vector3(PI * 0.5, 0, 0.25 * float(i - 1)), REG_VIGA)


static func _parede_frente(pecas: Array) -> void:
	# Frente sul: janela a oeste, porta ao centro-direita
	# (aberta para dentro, encostada a parede), pano a leste.
	var z := 1.55
	# Troco oeste com janela.
	_caixa(pecas, Vector3(-1.60, 2.68, z), Vector3(0.50, 2.72, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-0.48, 2.68, z), Vector3(0.54, 2.72, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-1.05, 1.88, z), Vector3(0.60, 1.12, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(-1.05, 3.59, z), Vector3(0.60, 0.90, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_janela(pecas, Vector3(-1.05, 2.80, z), 0.60, 0.70, 0.0)
	# Verga sobre a porta e troco leste.
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 3.91, z),
		Vector3(PORTA_LARGURA, 0.26, 0.22), TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.39, 2.68, z), Vector3(0.93, 2.72, 0.22),
		TOM, Vector3.ZERO, REG_TRONCOS)
	# Ombreiras e verga de viga escura da porta.
	for px in [PORTA_CENTRO_X - PORTA_LARGURA * 0.5 - 0.06,
			PORTA_CENTRO_X + PORTA_LARGURA * 0.5 + 0.06]:
		_caixa(pecas, Vector3(px, 2.41, z), Vector3(0.13, 2.78, 0.30),
			TOM, Vector3.ZERO, REG_VIGA)
	_caixa(pecas, Vector3(PORTA_CENTRO_X, 3.84, z),
		Vector3(PORTA_LARGURA + 0.30, 0.15, 0.30), TOM, Vector3.ZERO, REG_VIGA)
	# Folha da porta aberta para dentro, encostada a parede
	# leste da frente (textura da folha com ferragens).
	_caixa(pecas, Vector3(1.42, 2.40, 1.36), Vector3(1.02, 2.66, 0.08),
		TOM, Vector3.ZERO, REG_PORTA, true)
	# Pano pendurado a leste da porta, como na referencia.
	_caixa(pecas, Vector3(1.42, 2.95, 1.69), Vector3(0.68, 0.98, 0.04),
		TOM, Vector3.ZERO, REG_TECIDO, true)
	_caixa(pecas, Vector3(1.42, 3.48, 1.70), Vector3(0.78, 0.06, 0.06),
		TOM_ESCURO, Vector3.ZERO, REG_VIGA)
	_viga_topo(pecas, Vector3(0, 4.08, z), 3.95, 0.0)
	# Hera a cair junto a janela da frente.
	_caixa(pecas, Vector3(-1.42, 3.55, 1.68), Vector3(0.55, 0.85, 0.04),
		TOM, Vector3.ZERO, REG_MUSGO, true)


static func _parede_leste(pecas: Array) -> void:
	# Parede leste de troncos com janela ao centro.
	_caixa(pecas, Vector3(1.85, 2.68, -1.02), Vector3(0.22, 2.72, 1.06),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.85, 2.68, 1.02), Vector3(0.22, 2.72, 1.06),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.85, 1.88, 0.0), Vector3(0.22, 1.12, 0.98),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_caixa(pecas, Vector3(1.85, 3.62, 0.0), Vector3(0.22, 0.84, 0.98),
		TOM, Vector3.ZERO, REG_TRONCOS)
	_janela(pecas, Vector3(1.85, 2.82, 0.0), 0.98, 0.76, PI * 0.5)
	_viga_topo(pecas, Vector3(1.85, 4.08, 0), 3.35, PI * 0.5)
	# Hera na parede leste.
	_caixa(pecas, Vector3(1.98, 3.30, -0.95), Vector3(0.04, 1.05, 0.70),
		TOM, Vector3.ZERO, REG_MUSGO, true)


static func _postes_canto(pecas: Array, xs: Array, zs: Array) -> void:
	# Postes de canto com pontas de tronco salientes a alturas
	# alternadas, como nas esquinas da referencia.
	for px in xs:
		for pz in zs:
			_caixa(pecas, Vector3(px, 2.68, pz), Vector3(0.34, 2.86, 0.34),
				TOM, Vector3.ZERO, REG_VIGA)
			for i in 4:
				var y := 1.70 + float(i) * 0.62
				var dir_x := signf(float(px))
				var dir_z := signf(float(pz))
				if i % 2 == 0:
					_cilindro(pecas, Vector3(px + dir_x * 0.20, y, pz),
						0.105, 0.30, TOM_MEDIO,
						Vector3(0, 0, PI * 0.5), REG_VIGA)
				else:
					_cilindro(pecas, Vector3(px, y, pz + dir_z * 0.20),
						0.105, 0.30, TOM_MEDIO,
						Vector3(PI * 0.5, 0, 0), REG_VIGA)


static func _alpendre(pecas: Array) -> void:
	# Postes do alpendre a sustentar o beiral da frente.
	for px in [-1.78, 1.78]:
		_caixa(pecas, Vector3(px, 2.48, 1.92), Vector3(0.20, 2.96, 0.20),
			TOM, Vector3.ZERO, REG_VIGA)
		_caixa(pecas, Vector3(px, 1.06, 1.92), Vector3(0.34, 0.14, 0.34),
			TOM_MEDIO, Vector3.ZERO, REG_PEDRA_BASE)
	_caixa(pecas, Vector3(0, 3.98, 1.92), Vector3(3.85, 0.16, 0.20),
		TOM, Vector3.ZERO, REG_VIGA)


static func _telhado(pecas: Array) -> void:
	# Duas aguas de palha com cumeeira norte-sul, empenas de
	# troncos em degraus com asnas de viga, hera sobre a palha
	# e pontas cruzadas na cumeeira, como na referencia.
	var inclinacao := 0.60
	for lado in [-1.0, 1.0]:
		# Agua em ladrilhos 2 (descida) x 3 (cumeeira), cada um
		# com a celula de palha inteira e os fiapos a descer a
		# agua: numa caixa unica o UV so existia nos cantos e o
		# fposmod colapsava as repeticoes (a textura percorria
		# ~14% da celula na descida e ~70% ao contrario ao longo
		# da cumeeira, com os fiapos rodados 90 graus).
		var centro_agua := Vector3(lado * 1.14, 4.72, 0)
		var base_agua := Basis.from_euler(
			Vector3(0, 0, -lado * inclinacao), EULER_ORDER_YXZ)
		for ix in 2:
			for iz in 3:
				var local := Vector3(-0.7125 + float(ix) * 1.425, 0,
					-1.383333 + float(iz) * 1.383333)
				_caixa(pecas, centro_agua + base_agua * local,
					Vector3(1.425, 0.20, 1.383333), TOM,
					Vector3(0, 0, -lado * inclinacao), REG_PALHA,
					false, false, int(lado))
		# Beiral de viga ao longo da agua.
		_cilindro(pecas, Vector3(lado * 2.28, 3.98, 0), 0.09, 4.20,
			TOM, Vector3(PI * 0.5, 0, 0), REG_VIGA)
		# Manchas de hera sobre a palha.
		for spec in [[Vector3(lado * 0.85, 5.02, -0.85), Vector3(1.15, 0.06, 1.35)],
				[Vector3(lado * 1.55, 4.52, 0.95), Vector3(0.95, 0.06, 1.10)]]:
			_caixa(pecas, spec[0], spec[1], TOM,
				Vector3(0, 0, -lado * inclinacao), REG_MUSGO, true)
	# Cumeeira de tronco com pontas cruzadas SO na frente
	# (identidade da entrada, com o alpendre). Nos fundos nao
	# ha estrutura de madeira nenhuma: a cumeeira termina
	# dentro do beiral traseiro (z=-1,90), sem sair atras.
	_cilindro(pecas, Vector3(0, 5.52, 0.175), 0.14, 4.15, TOM,
		Vector3(PI * 0.5, 0, 0), REG_VIGA)
	for s in [-1.0, 1.0]:
		_cilindro(pecas, Vector3(s * 0.16, 5.68, 2.05), 0.075, 0.72,
			TOM, Vector3(0, 0, s * 0.75), REG_VIGA)
	# Frente: empena de troncos em degraus + trelica decorativa
	# (asnas diagonais + prumo central), identidade da entrada.
	# Fundos: SEM triangulo de madeira -- nem diagonais, nem
	# prumo, nem viga horizontal, nem pontas cruzadas. O fecho
	# da parede traseira e empena simples de PALHA em degraus
	# (mesma celula das aguas), um pouco mais estreita e recuada
	# para nao furar a agua: atras so se ve telhado de palha.
	for pz in [-1.55, 1.55]:
		if pz > 0.0:
			var larguras := [3.30, 2.55, 1.75, 0.95]
			for i in larguras.size():
				_caixa(pecas, Vector3(0, 4.22 + float(i) * 0.30, pz),
					Vector3(float(larguras[i]), 0.30, 0.20), TOM,
					Vector3.ZERO, REG_TRONCOS)
			for lado in [-1.0, 1.0]:
				_caixa(pecas, Vector3(lado * 0.82, 4.62, pz + 0.14),
					Vector3(1.95, 0.15, 0.13), TOM,
					Vector3(0, 0, -lado * 0.62), REG_VIGA)
			_caixa(pecas, Vector3(0, 4.72, pz + 0.14),
				Vector3(0.16, 1.15, 0.13), TOM, Vector3.ZERO, REG_VIGA)
		else:
			var larguras_palha := [3.00, 2.25, 1.45, 0.75]
			for i in larguras_palha.size():
				_caixa(pecas, Vector3(0, 4.14 + float(i) * 0.29, pz + 0.13),
					Vector3(float(larguras_palha[i]), 0.30, 0.18), TOM,
					Vector3.ZERO, REG_PALHA)


static func _janela(pecas: Array, centro: Vector3, largura: float,
		altura: float, yaw: float) -> void:
	# Moldura de viga e fundo escuro recuado (sem vidro).
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var lado := Vector3(cos(yaw), 0, -sin(yaw))
	_caixa(pecas, centro - dir * 0.06,
		Vector3(largura, altura, 0.05) if yaw == 0.0 else Vector3(0.05, altura, largura),
		Color(0.14, 0.16, 0.20), Vector3.ZERO, REG_VIGA)
	for s in [-1.0, 1.0]:
		var p: Vector3 = centro + lado * s * (largura * 0.5 + 0.045)
		_caixa(pecas, p,
			Vector3(0.09, altura + 0.18, 0.30) if yaw == 0.0 else Vector3(0.30, altura + 0.18, 0.09),
			TOM, Vector3.ZERO, REG_VIGA)
		var q: Vector3 = centro + Vector3(0, s * (altura * 0.5 + 0.045), 0)
		_caixa(pecas, q,
			Vector3(largura + 0.18, 0.09, 0.30) if yaw == 0.0 else Vector3(0.30, 0.09, largura + 0.18),
			TOM, Vector3.ZERO, REG_VIGA)


static func _viga_topo(pecas: Array, centro: Vector3, comp: float,
		yaw: float) -> void:
	_caixa(pecas, centro,
		Vector3(comp, 0.17, 0.30) if yaw == 0.0 else Vector3(0.30, 0.17, comp),
		TOM, Vector3.ZERO, REG_VIGA)


static func _colisores(parent: Node) -> void:
	# Paredes, fundacao, postes e chamine colidem; porta aberta
	# encostada tambem. Telhado e empenas nao (acima da cabeca,
	# desvanecem com o Nino dentro). A abertura da porta e o
	# corredor interior ficam livres para a cama e o Nino.
	var caixas: Array = [
		# Fundacao (frente com vao na porta).
		[Vector3(0, 1.16, -1.66), Vector3(4.16, 0.34, 0.24)],
		[Vector3(-1.28, 1.16, 1.66), Vector3(1.60, 0.34, 0.24)],
		[Vector3(1.55, 1.16, 1.66), Vector3(1.06, 0.34, 0.24)],
		[Vector3(-1.96, 1.16, 0), Vector3(0.24, 0.34, 3.56)],
		[Vector3(1.96, 1.16, 0), Vector3(0.24, 0.34, 3.56)],
		# Paredes fundos/oeste/leste inteiras.
		[Vector3(0, 2.68, -1.55), Vector3(3.70, 2.72, 0.22)],
		[Vector3(-1.85, 2.68, 0), Vector3(0.22, 2.72, 3.10)],
		[Vector3(1.85, 2.68, 0), Vector3(0.22, 2.72, 3.10)],
		# Frente: trocos oeste/leste e verga (vao da porta livre).
		[Vector3(-1.04, 2.68, 1.55), Vector3(1.62, 2.72, 0.22)],
		[Vector3(1.39, 2.68, 1.55), Vector3(0.93, 2.72, 0.22)],
		[Vector3(PORTA_CENTRO_X, 3.91, 1.55), Vector3(PORTA_LARGURA, 0.26, 0.22)],
		# Folha da porta aberta e chamine/lareira.
		[Vector3(1.42, 2.40, 1.36), Vector3(1.02, 2.66, 0.08)],
		[Vector3(-2.08, 2.40, -0.55), Vector3(0.58, 2.85, 1.15)],
	]
	for px in [-1.85, 1.85]:
		for pz in [-1.55, 1.55]:
			caixas.append([Vector3(px, 2.68, pz), Vector3(0.34, 2.86, 0.34)])
	for px in [-1.78, 1.78]:
		caixas.append([Vector3(px, 2.48, 1.92), Vector3(0.20, 2.96, 0.20)])
	for spec in caixas:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = spec[1]
		shape.shape = box_shape
		shape.position = spec[0]
		parent.add_child(shape)


# ---------- fundir pecas com atlas ----------

static func _caixa(pecas: Array, pos: Vector3, size: Vector3,
		cor: Color, rot: Vector3, regiao: int, uv_primitiva := false,
		uv_plano := false, uv_telhado := 0) -> void:
	var b := BoxMesh.new()
	b.size = size
	pecas.append([b, pos, rot, cor, regiao, uv_primitiva, uv_plano,
		uv_telhado])


static func _cilindro(pecas: Array, pos: Vector3, raio: float,
		altura: float, cor: Color, rot: Vector3, regiao: int) -> void:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 12
	pecas.append([c, pos, rot, cor, regiao, false, false, 0])


static func _escala_uv(regiao: int) -> float:
	match regiao:
		REG_TRONCOS: return 0.50
		REG_PEDRA_BASE: return 0.45
		REG_PALHA: return 0.52
		REG_PEDRA_CHAMINE: return 0.55
		REG_PISO: return 0.58
		REG_VIGA: return 0.80
		_: return 0.55


static func _tom_regiao(regiao: int) -> Color:
	# Tabuas/pedra/palha/folhas vem da folha de texturas do
	# Marcelo (386713_0_nf86.png) ja com a cor final: sem tom.
	# Viga e piso continuam da folha do modelo, com tom.
	match regiao:
		REG_VIGA: return Color(0.70, 0.52, 0.36)
		REG_PISO: return Color(0.92, 0.84, 0.72)
		_: return Color(1, 1, 1)


static func _fundir(pecas: Array) -> ArrayMesh:
	# Pecas fundidas numa superficie com atlas 3x3: UV pelo
	# eixo dominante da normal em coordenadas locais (continuo
	# entre pecas), salvo paineis unicos (porta/tecido/hera)
	# que usam a UV primitiva para a textura inteira caber.
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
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
		var uv_telhado: int = peca[7] if peca.size() > 7 else 0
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
			cores.append(cor * _tom_regiao(regiao))
			var f: Vector2
			if uv_telhado != 0 and malha is BoxMesh:
				# Ladrilho da agua: U ao longo da cumeeira (z
				# local), V a descer a agua (x local no sentido
				# do beiral de cada lado), celula inteira.
				var tamanho_t: Vector3 = (malha as BoxMesh).size
				f = Vector2(v[i].z / tamanho_t.z + 0.5,
					0.5 + float(uv_telhado) * v[i].x / tamanho_t.x)
			elif uv_plano and malha is BoxMesh:
				# Ladrilho do piso: cada face usa a celula
				# inteira do atlas, normalizada pelo tamanho
				# local da caixa (a UV primitiva da BoxMesh
				# so usa uma fatia da celula no topo).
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
			var margem := 0.02 if uv_telhado != 0 else 0.085
			f = Vector2(margem, margem) + f * (1.0 - margem * 2.0)
			var celula := Vector2(float(regiao % 3), float(regiao / 3))
			uvs.append((celula + f) / Vector2(3.0, 3.0))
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
	arr[Mesh.ARRAY_INDEX] = indices
	var malha_fundida := ArrayMesh.new()
	malha_fundida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return malha_fundida
