extends RefCounted
## Tenda improvisada em producao (2026-12-14), aprovada pelo
## Marcelo a partir do laboratorio: estrutura em A, lona verde
## drapeada, cordas/espias, pedras de ancoragem e piso de
## terra vazio, construidos parte a parte (5 malhas fundidas
## em cache, atlas tenda_atlas.png das amostras dele).
## Medidas da folha: largura 3,20 m, comprimento 3,60 m,
## altura 2,85 m, interior livre 2,74 m. Entrada frontal (+Z)
## SEM haste central; os A e os nos do topo ficam fora das
## pontas da lona, sem a atravessar. A cama de folhas
## (2,7 x 1,0) cabe ao comprido encostada a agua oeste
## (centro local x=-0,45), com corredor central para entrar,
## dormir e acordar. PREVIA 2026-12-20 (manha): primitivas
## simplificadas so nesta copia (nos de corda sem aneis
## duplicados, esferas 4x7, varas 6 lados):
## 13.617 -> ~5 mil tris/tenda, silhueta igual a distancia
## de jogo; producao intacta, proposta a validar.
## Coordenadas locais com chao y=0: o corpo
## colocado nasce a y=1,0 (terreno). Fantasma e solida usam a
## mesma geometria; o fantasma so troca o material e nao leva
## colisores. A lona desvanece com o Nino dentro (placement +
## main _update_roof_fade), como o telhado da Cabana.

const LONA := Color(0.43, 0.63, 0.29)
const LONA_CLARA := Color(0.58, 0.75, 0.41)
const LONA_ESCURA := Color(0.31, 0.50, 0.21)
const LONA_COSTURA := Color(0.35, 0.54, 0.24)
const MADEIRA := Color(0.54, 0.35, 0.20)
const MADEIRA_CLARA := Color(0.66, 0.45, 0.25)
const MADEIRA_ESCURA := Color(0.42, 0.27, 0.15)
const CORDA := Color(0.76, 0.63, 0.42)
const CORDA_ESCURA := Color(0.62, 0.50, 0.32)
const PEDRA := Color(0.60, 0.60, 0.58)
const PEDRA_ESCURA := Color(0.46, 0.46, 0.45)
const TERRA := Color(0.69, 0.54, 0.37)
const TERRA_ESCURA := Color(0.63, 0.49, 0.33)

# Medidas exatas da folha 389463_2_mbg8.png.
const LARGURA := 3.20
const COMPRIMENTO := 3.60
const ALTURA := 2.85
const INTERIOR_LIVRE := 2.74
const MEIA_LARGURA := LARGURA / 2.0
const CUMEEIRA_Y := 2.80 # topo da lona nos A; barriga -0,06
# A fora das pontas da lona (lona z=+-1,80): os nos do
# topo amarram pernas+cumeeira fora do pano, sem o furar.
const Z_FRENTE := 1.94
const Z_TRAS := -1.94

# Deslocamento de cada parte na vista das partes
# individuais (t=1).
const PARTES_INDIVIDUAIS := {
	"EstruturaMadeira": Vector3(-2.7, 0.5, -0.7),
	"LonaVerde": Vector3(0.0, 2.7, 0.0),
	"CordasAmarras": Vector3(2.7, 0.8, -0.7),
	"PedrasAncoragem": Vector3(0.0, 0.0, 2.3),
	"PisoTerra": Vector3(0.0, 0.0, -2.5),
}

static var _mat_cache: StandardMaterial3D = null
static var _mat_lona_cache: StandardMaterial3D = null
static var _mat_piso_cache: StandardMaterial3D = null
static var _malhas_cache: Dictionary = {}


static func construir(parent: Node,
		material_fantasma: Material = null) -> Array:
	# Monta as 5 partes (malhas em cache: fantasma e solida
	# partilham exatamente a mesma geometria). Devolve os
	# materiais que desvanecem com o Nino dentro (a lona);
	# [] no fantasma.
	var fantasma := material_fantasma != null
	var fade_mats: Array = []
	for nome in ["EstruturaMadeira", "LonaVerde", "CordasAmarras",
			"PedrasAncoragem", "PisoTerra"]:
		var mi := MeshInstance3D.new()
		mi.name = "Tenda" + nome
		mi.mesh = _malha(nome)
		if fantasma:
			mi.material_override = material_fantasma
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif nome == "LonaVerde":
			var m := _material_lona().duplicate() \
				as StandardMaterial3D
			# PREVIA: opaca (sem fade nesta cena; o alfa
			# ordenava a agua de tras atraves da da frente)
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			mi.material_override = m
			fade_mats.append(m)
		elif nome == "PisoTerra":
			# Laje rente ao terreno: não projeta sombra (a
			# auto-sombra/acne no mapa de sombras lia como um
			# disco cinzento a piscar debaixo da entrada) e o
			# material não recebe sombras pelo mesmo motivo.
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = _material_piso()
		else:
			mi.material_override = _material()
		parent.add_child(mi)
	if not fantasma:
		_colisores(parent)
	return fade_mats


static func _malha(nome: String) -> ArrayMesh:
	if _malhas_cache.has(nome):
		return _malhas_cache[nome]
	var pecas: Array = []
	match nome:
		"EstruturaMadeira": _parte_estrutura(pecas)
		"LonaVerde": _parte_lona(pecas)
		"CordasAmarras": _parte_cordas(pecas)
		"PedrasAncoragem": _parte_pedras(pecas)
		"PisoTerra": _parte_piso(pecas)
	var malha := _fundir(pecas)
	_malhas_cache[nome] = malha
	return malha


static func _colisores(parent: Node) -> void:
	# Aguas da lona, aba traseira em degraus, pernas dos A e
	# fiadas baixas de pedras/estacas colidem; o triangulo da
	# entrada (+Z, sem haste central) e o corredor central
	# ficam livres para o Nino entrar, dormir e acordar.
	var caixas: Array = []
	for lado in [-1.0, 1.0]:
		# Agua inclinada: da bainha (+-1,60; 0) a cumeeira
		# (0; 2,80), caixa rodada em Z.
		# Colisor 0,18 m para fora da lona: a capsula do Nino
		# (r=0,325, cabeca a 1,89 m) nao cabia no corredor ao
		# lado da cama com o colisor na superficie do pano.
		caixas.append([Vector3(0.956 * lado, 1.49, 0.0),
			Vector3(3.30, 0.12, COMPRIMENTO),
			Vector3(0.0, 0.0, -lado * 1.052)])
		# Fiada baixa de pedras/rail sobre a bainha.
		caixas.append([Vector3(1.58 * lado, 0.18, 0.0),
			Vector3(0.36, 0.36, COMPRIMENTO), Vector3.ZERO])
		# Pernas do A: atras inteiras; a frente so o pe (~0,95 m)
		# de altura -- a capsula do Nino (escala 1,3, topo a
		# 2,21 m) batia no cruzamento das pernas e nao entrava.
		# O cruzamento visual fica sem colisor, como o telhado
		# da Cabana; os pes e a parte baixa continuam solidos.
		caixas.append([Vector3(0.645 * lado, 1.40, Z_TRAS),
			Vector3(0.17, 3.25, 0.17),
			Vector3(0.0, 0.0, lado * 0.524)])
		caixas.append([Vector3(1.185 * lado, 0.48, Z_FRENTE),
			Vector3(0.17, 1.10, 0.17),
			Vector3(0.0, 0.0, lado * 0.524)])
	# Aba traseira fechada, em degraus que seguem o triangulo.
	caixas.append([Vector3(0.0, 0.45, -1.76),
		Vector3(2.70, 0.90, 0.14), Vector3.ZERO])
	caixas.append([Vector3(0.0, 1.35, -1.76),
		Vector3(1.70, 0.90, 0.14), Vector3.ZERO])
	caixas.append([Vector3(0.0, 2.25, -1.76),
		Vector3(0.75, 0.90, 0.14), Vector3.ZERO])
	for spec in caixas:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = spec[1]
		shape.shape = box_shape
		shape.position = spec[0]
		shape.rotation = spec[2]
		parent.add_child(shape)


static func definir_partes_individuais(partes: Dictionary,
		t: float) -> void:
	for nome in partes:
		var mi := partes[nome] as Node3D
		var chave := String(nome).trim_prefix("Tenda")
		mi.position = (PARTES_INDIVIDUAIS[chave] as Vector3) * t


const ATLAS := "res://materiais/texturas/tenda_atlas.png"


static func _material() -> StandardMaterial3D:
	if _mat_cache == null:
		_mat_cache = StandardMaterial3D.new()
		_mat_cache.albedo_texture = load(ATLAS)
		_mat_cache.vertex_color_use_as_albedo = true
		_mat_cache.texture_filter = BaseMaterial3D\
				.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat_cache.roughness = 0.92
	return _mat_cache


static func _material_piso() -> StandardMaterial3D:
	# Mesmo atlas/tinta das outras partes, sem receber a
	# sombra da lona: a laje fina a y=0,05 apanhava acne de
	# sombra (listras a piscar/rodar com a câmara) e lia
	# como um disco cinzento estranho sob a tenda.
	if _mat_piso_cache == null:
		_mat_piso_cache = _material().duplicate() \
			as StandardMaterial3D
		_mat_piso_cache.disable_receive_shadows = true
	return _mat_piso_cache


static func _material_lona() -> StandardMaterial3D:
	# A lona e uma superficie fina: dos dois lados, para o
	# interior nao desaparecer visto pela frente aberta.
	if _mat_lona_cache == null:
		_mat_lona_cache = StandardMaterial3D.new()
		_mat_lona_cache.albedo_texture = load(ATLAS)
		_mat_lona_cache.vertex_color_use_as_albedo = true
		_mat_lona_cache.texture_filter = BaseMaterial3D\
				.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mat_lona_cache.roughness = 0.85
		_mat_lona_cache.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_lona_cache


# ---------- 01 Estrutura de madeira ----------

static func _parte_estrutura(pecas: Array) -> void:
	# Dois A (frente/tras): pernas que se cruzam acima da
	# cumeeira, como na referencia.
	for zf in [Z_FRENTE, Z_TRAS]:
		for lado in [-1.0, 1.0]:
			# Pe da perna com a face interna a 1,37 do centro:
			# interior livre de 2,74 entre as pernas (folha).
			# Topo cruzado a 2,80 + raio = altura total 2,85.
			_vara(pecas, Vector3(1.45 * lado, -0.05, zf),
					Vector3(-0.16 * lado, 2.80, zf), 0.075,
					MADEIRA if lado < 0.0 else MADEIRA_CLARA)
			# Pe enterrado / estaca curta ao lado da perna.
			_vara(pecas, Vector3(1.56 * lado, -0.05,
						zf + 0.28 * signf(zf)),
					Vector3(1.50 * lado, 0.42,
						zf + 0.24 * signf(zf)), 0.045,
					MADEIRA_ESCURA)
		if zf > 0.0:
			# Frente SEM haste central (pedido do Marcelo):
			# em vez da travessa baixa, duas escoras diagonais
			# das pernas do A ao vertice e uma travessa alta
			# curta -- o triangulo da entrada fica livre.
			for lado in [-1.0, 1.0]:
				_vara(pecas, Vector3(0.50 * lado, 1.55, zf),
						Vector3(0.0, 2.58, zf), 0.05,
						MADEIRA_CLARA)
				_amarracao(pecas, Vector3(0.50 * lado, 1.55, zf),
						0.10)
			# Travessa alta curta ENTRE as escoras (a
			# y=2,42 as escoras estao a +-0,08 do centro).
			_vara(pecas, Vector3(-0.12, 2.42, zf),
					Vector3(0.12, 2.42, zf), 0.05, MADEIRA)
			_amarracao(pecas, Vector3(0.0, 2.58, zf), 0.12)
		else:
			# Travessa horizontal do A de tras (entre as
			# pernas, sem furar a lona).
			_vara(pecas, Vector3(-0.52, 1.72, zf),
					Vector3(0.52, 1.72, zf), 0.055, MADEIRA)
			for lado in [-1.0, 1.0]:
				_amarracao(pecas, Vector3(0.42 * lado, 1.72, zf),
						0.10)
		# Amarracao do cruzamento REAL das pernas (x=0 a
		# y~2,52) a envolver tambem a cumeeira (y=2,76):
		# esfera alongada entre os dois pontos de contacto.
		_esfera(pecas, Vector3(0.0, 2.64, zf),
				Vector3(0.14, 0.20, 0.13), CORDA)
		for dy in [0.0]:
			_anel(pecas, Vector3(0.0, 2.64 + dy, zf), 0.135,
					0.024, CORDA_ESCURA)
	# Cumeeira ao comprido: a lona tem os 3,60 da folha e
	# a vara sobra nas pontas ate aos A (fora da lona),
	# assente no cruzamento das pernas e atada nos nos.
	_vara(pecas, Vector3(0.0, 2.76, -2.02),
			Vector3(0.0, 2.76, 2.02), 0.06, MADEIRA)
	# Varas laterais baixas a ligar os dois A por FORA da
	# bainha da lona (antes corriam sob o pano): saem da
	# perna, afastam-se para x=+-1,46 e correm ao comprido
	# sobre as pedras de ancoragem.
	for lado in [-1.0, 1.0]:
		var trilho := [
			Vector3(1.13 * lado, 0.58, Z_TRAS),
			Vector3(1.46 * lado, 0.48, -1.70),
			Vector3(1.46 * lado, 0.48, 1.70),
			Vector3(1.13 * lado, 0.58, Z_FRENTE),
		]
		for k in range(trilho.size() - 1):
			_vara(pecas, trilho[k], trilho[k + 1], 0.045,
					MADEIRA_ESCURA)
		for zf in [Z_FRENTE, Z_TRAS]:
			_amarracao(pecas, Vector3(1.13 * lado, 0.58, zf), 0.10)
		for zb in [-1.70, 1.70]:
			_amarracao(pecas, Vector3(1.46 * lado, 0.48, zb), 0.08)


static func _amarracao(pecas: Array, centro: Vector3, raio: float) -> void:
	# No de corda: esfera achatada (as duas voltas finas
	# custavam 240 tris por no, invisiveis a distancia).
	_esfera(pecas, centro, Vector3(raio * 1.08, raio * 0.9, raio * 1.08),
			CORDA)


# ---------- 02 Lona verde ----------

static func _parte_lona(pecas: Array) -> void:
	# Superficie drapeada: grelha (u = across a lona, do chao
	# esquerdo a cumeeira ao chao direito; v = ao comprido).
	# Barriga entre os A, dobras suaves e costuras por cor.
	var nu := 25
	var nv := 21
	var z0 := -COMPRIMENTO / 2.0
	var z1 := COMPRIMENTO / 2.0
	var grade: Array = []
	for j in range(nv):
		var tv := float(j) / float(nv - 1)
		var z := lerpf(z0, z1, tv)
		var linha: Array = []
		for i in range(nu):
			var tu := float(i) / float(nu - 1) # 0 esq, .5 topo, 1 dir
			var lado := -1.0 if tu < 0.5 else 1.0
			var ts := absf(tu - 0.5) * 2.0 # 0 topo, 1 bainha
			var x := lado * MEIA_LARGURA * ts
			var y := lerpf(CUMEEIRA_Y, 0.0, pow(ts, 0.92))
			# Barriga: o pano cede entre os dois A e a meio
			# de cada agua.
			var cede := sin(PI * clampf((z - Z_TRAS) /
					(Z_FRENTE - Z_TRAS), 0.0, 1.0))
			y -= 0.06 * cede * (1.0 - ts * 0.55)
			x += lado * 0.10 * sin(PI * ts) * cede
			# Dobras verticais suaves.
			var dobra := 0.034 * sin(z * 8.5 + ts * 4.0) \
					* sin(PI * ts)
			x += lado * dobra
			y += 0.35 * dobra
			# Bainha ondulada (o pano nao e uma placa).
			y += 0.035 * pow(ts, 3.0) * (0.5 + 0.5 * sin(z * 7.0))
			linha.append(Vector3(x, y, z))
		grade.append(linha)
	for j in range(nv - 1):
		var tv := float(j) / float(nv - 1)
		for i in range(nu - 1):
			var tu := float(i) / float(nu - 1)
			var ts := absf(tu - 0.5) * 2.0
			var cor := LONA.lerp(LONA_CLARA, 0.45 * (1.0 - ts))
			if ts > 0.93:
				cor = LONA_ESCURA # bainha
			# Costuras vem da textura da amostra (a banda
			# por cor de vertice lia como listra rigida).
			# Normais suaves da grelha: sem isto cada quad
			# facetava e a lona lia como grade rigida.
			_quad_suave(pecas, grade, j, i, cor)
	# Aba traseira: fecha o triangulo de tras, a ceder para
	# dentro, mais escura (sombra).
	var topo := Vector3(0.0, CUMEEIRA_Y - 0.04, z0 + 0.03)
	var esq := Vector3(-MEIA_LARGURA + 0.05, 0.0, z0 + 0.03)
	var dir := Vector3(MEIA_LARGURA - 0.05, 0.0, z0 + 0.03)
	var meio := Vector3(0.0, 1.05, z0 + 0.38)
	_tri(pecas, esq, meio, topo, LONA_ESCURA)
	_tri(pecas, meio, dir, topo, LONA_ESCURA.lerp(LONA, 0.35))
	_tri(pecas, esq, dir, meio, LONA_ESCURA.lerp(Color.BLACK, 0.15))


# ---------- 03 Cordas e amarras ----------

static func _parte_cordas(pecas: Array) -> void:
	# Cordas de ligacao que cosem as partes: cumeeira sobre
	# a lona (liga as duas amarracoes do topo), bainhas ao
	# chao (sob as pedras) e bordas inclinadas da frente/
	# tras (da cumeeira aos cantos da bainha).
	_vara(pecas, Vector3(0.0, 2.82, Z_TRAS),
			Vector3(0.0, 2.82, Z_FRENTE), 0.028, CORDA)
	for lado in [-1.0, 1.0]:
		_vara(pecas, Vector3(1.58 * lado, 0.07, -COMPRIMENTO / 2.0),
				Vector3(1.58 * lado, 0.07, COMPRIMENTO / 2.0),
				0.026, CORDA)
		for zf in [COMPRIMENTO / 2.0, -COMPRIMENTO / 2.0]:
			_vara(pecas, Vector3(0.0, 2.80, zf),
					Vector3(1.58 * lado, 0.06, zf), 0.026, CORDA)
	# Espias laterais: ilho NA superficie da lona (a y=0,66
	# a agua esta a x~1,30 com a barriga) a estacas.
	for lado in [-1.0, 1.0]:
		for z in [-1.30, -0.30, 0.70]:
			var topo := Vector3(1.30 * lado, 0.66, z)
			var pe := Vector3(2.38 * lado, 0.04, z + 0.35 * signf(z + 0.01))
			_espia(pecas, topo, pe)
		# Espias dos cantos: ilho na borda da lona.
		_espia(pecas, Vector3(0.80 * lado, 1.52, 1.72),
				Vector3(2.00 * lado, 0.04, 2.60))
		_espia(pecas, Vector3(0.80 * lado, 1.52, -1.72),
				Vector3(2.00 * lado, 0.04, -2.60))


static func _espia(pecas: Array, topo: Vector3, pe: Vector3) -> void:
	# Ilho/reforco achatado encostado a lona + no.
	_esfera(pecas, topo, Vector3(0.05, 0.08, 0.08), CORDA_ESCURA)
	# Estaca inclinada contra a tracao; a corda ata ao
	# TOPO da estaca (antes terminava no chao ao lado).
	var dir := (pe - topo).normalized()
	var ponta := pe + Vector3(dir.x * -0.09, 0.32, dir.z * -0.09)
	var base := pe + Vector3(dir.x * 0.05, -0.18, dir.z * 0.05)
	_vara(pecas, base, ponta, 0.042, MADEIRA_ESCURA)
	var atada := ponta + Vector3(0.0, -0.07, 0.0)
	_vara(pecas, topo, atada, 0.021, CORDA)
	_esfera(pecas, atada, Vector3.ONE * 0.062, CORDA)


# ---------- 04 Pedras de ancoragem ----------

static func _parte_pedras(pecas: Array) -> void:
	# Pedras a prender a bainha dos dois lados e nos cantos.
	var semente := 0
	for lado in [-1.0, 1.0]:
		for z in [-1.58, -1.05, -0.52, 0.0, 0.52, 1.05, 1.55]:
			semente += 1
			var r := 0.165 + 0.05 * absf(sin(float(semente) * 2.7))
			# Centro sobre a bainha (x=1,60) e sobre a corda
			# de bainha: a pedra PRENDE o pano, nao flutua
			# ao lado dele.
			var pos := Vector3((MEIA_LARGURA - 0.02) * lado,
					r * 0.80, z + 0.06 * sin(float(semente) * 5.1))
			_esfera(pecas, pos, Vector3(r * 1.25, r * 0.88, r * 1.15),
					PEDRA.lerp(PEDRA_ESCURA,
							0.5 + 0.5 * sin(float(semente) * 3.9)))
			if semente % 3 == 0: # pedra pequena encostada
				_esfera(pecas, pos + Vector3(0.24 * lado, -0.07, 0.20),
						Vector3.ONE * r * 0.55, PEDRA_ESCURA)
	for canto in [Vector3(-1.25, 0.10, 1.85), Vector3(1.30, 0.10, 1.80),
			Vector3(-1.35, 0.10, -1.88), Vector3(1.20, 0.10, -1.90)]:
		_esfera(pecas, canto, Vector3(0.24, 0.15, 0.20), PEDRA)


# ---------- 05 Piso de terra (interior vazio) ----------

static func _parte_piso(pecas: Array) -> void:
	# Laje de terra batida arredondada, topo a y=0,05. UV da
	# tampa planar (x/z): o UV radial das pontas dos postes
	# fazia a textura girar em leque sobre o piso.
	_cilindro(pecas, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.05, 0.0),
			1.0, TERRA, 28, Vector3(MEIA_LARGURA - 0.22, 1.0,
					COMPRIMENTO / 2.0 - 0.25), true)
	# Sem manchas: a textura de terra ja traz graos; os
	# discos liam como bolachas sobre o piso.


# ---------- primitivas fundidas com cor e UV ----------
# Cada peca: [verts, normais, cores, indices, uvs, regioes].
# A regiao do atlas (3x2: 0 madeira, 1 lona, 2 corda,
# 3 pedra, 4 terra, 5 ponta) vem da familia da cor do
# vertice, salvo override explicito (pontas cortadas).

static func _novo() -> Array:
	return [[], [], [], [], [], []]


static func _regiao_da_cor(cor: Color) -> int:
	var familias := [
		[MADEIRA, MADEIRA_CLARA, MADEIRA_ESCURA],
		[LONA, LONA_CLARA, LONA_ESCURA, LONA_COSTURA],
		[CORDA, CORDA_ESCURA],
		[PEDRA, PEDRA_ESCURA],
		[TERRA, TERRA_ESCURA],
	]
	var melhor := 0
	var menor := 1e9
	for regiao in range(familias.size()):
		for ref in familias[regiao]:
			var d := Vector3(cor.r - ref.r, cor.g - ref.g,
					cor.b - ref.b).length_squared()
			if d < menor:
				menor = d
				melhor = regiao
	return melhor


static func _fundir(pecas: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var uv := PackedVector2Array()
	for peca in pecas:
		var base := v.size()
		v.append_array(peca[0])
		n.append_array(peca[1])
		for k in range(peca[0].size()):
			var regiao_c := int(peca[5][k])
			if regiao_c < 0:
				regiao_c = _regiao_da_cor(peca[2][k])
			c.append(_tinta(peca[2][k], regiao_c))
		for k in range(peca[0].size()):
			var regiao := int(peca[5][k])
			if regiao < 0:
				regiao = _regiao_da_cor(peca[2][k])
			var origem := Vector2(float(regiao % 3) / 3.0,
					float(regiao / 3) / 2.0)
			var tamanho := Vector2(1.0 / 3.0, 1.0 / 2.0)
			var bruto: Vector2 = peca[4][k]
			var dentro := Vector2(fposmod(bruto.x, 1.0),
					fposmod(bruto.y, 1.0))
			# Margem dentro da celula contra sangramento.
			dentro = Vector2(0.045, 0.045) + dentro * 0.91
			uv.append(origem + dentro * tamanho)
		for i in peca[3]:
			idx.append(base + int(i))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


static func _tinta(cor: Color, regiao: int) -> Color:
	# A textura traz a cor das amostras; o vertice so da
	# variacao suave em torno do branco. Antes a cor
	# saturada do vertice multiplicava a textura e lia
	# como superficie lisa sem textura.
	var bases := [MADEIRA, LONA, CORDA, PEDRA, TERRA,
			Color(0.85, 0.70, 0.48)]
	var base: Color = bases[clampi(regiao, 0, 5)]
	var razao := Color(
			clampf(cor.r / maxf(base.r, 0.05), 0.55, 1.12),
			clampf(cor.g / maxf(base.g, 0.05), 0.55, 1.12),
			clampf(cor.b / maxf(base.b, 0.05), 0.55, 1.12))
	# Fator por material: compensa sol+ambiente/AgX do
	# laboratorio (senao lava para pastel) sem escurecer
	# a lona, cuja agua virada ao sol ja le escura.
	var fatores := [0.80, 0.90, 0.78, 0.68, 0.78, 0.80]
	var tinta: Color = Color.WHITE.lerp(razao, 0.55) \
			* fatores[clampi(regiao, 0, 5)]
	# O fator é só de cor: multiplicar a Color inteira também
	# baixava o alfa do vértice (lona a 0,898), e a lona —
	# material transparente para o fade — nunca ficava opaca,
	# deixando o piso/cama fantasmarem através dela a piscar.
	tinta.a = 1.0
	return tinta


static func _uv_plano(ponto: Vector3, normal: Vector3) -> Vector2:
	# UV planar pelo eixo dominante (lona, aba traseira).
	# Escala maior: trama/costuras leem na camera do jogo.
	var escala := 0.5
	if absf(normal.y) >= absf(normal.x) \
			and absf(normal.y) >= absf(normal.z):
		return Vector2(ponto.x, ponto.z) * escala
	if absf(normal.x) >= absf(normal.z):
		return Vector2(ponto.z, ponto.y) * escala
	return Vector2(ponto.x, ponto.y) * escala


static func _tri(pecas: Array, a: Vector3, b: Vector3, c: Vector3,
		cor: Color) -> void:
	var p := _novo()
	var normal := (b - a).cross(c - a).normalized()
	if normal == Vector3.ZERO:
		normal = Vector3.UP
	p[0] = [a, b, c]
	p[1] = [normal, normal, normal]
	p[2] = [cor, cor, cor]
	p[3] = [0, 1, 2]
	p[4] = [_uv_plano(a, normal), _uv_plano(b, normal),
			_uv_plano(c, normal)]
	p[5] = [-1, -1, -1]
	pecas.append(p)


static func _quad(pecas: Array, a: Vector3, b: Vector3, c: Vector3,
		d: Vector3, cor: Color) -> void:
	_tri(pecas, a, b, c, cor)
	_tri(pecas, a, c, d, cor)


static func _normal_grade(grade: Array, j: int, i: int) -> Vector3:
	var nj := grade.size()
	var ni: int = (grade[0] as Array).size()
	var j0 := maxi(j - 1, 0)
	var j1 := mini(j + 1, nj - 1)
	var i0 := maxi(i - 1, 0)
	var i1 := mini(i + 1, ni - 1)
	var du: Vector3 = grade[j][i1] - grade[j][i0]
	var dv: Vector3 = grade[j1][i] - grade[j0][i]
	var n := du.cross(dv).normalized()
	return n if n != Vector3.ZERO else Vector3.UP


static func _quad_suave(pecas: Array, grade: Array, j: int,
		i: int, cor: Color) -> void:
	var cantos := [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]
	var p := _novo()
	for canto in cantos:
		var ponto: Vector3 = grade[canto[0]][canto[1]]
		var normal := _normal_grade(grade, canto[0], canto[1])
		p[0].append(ponto)
		p[1].append(normal)
		p[2].append(cor)
		p[4].append(_uv_plano(ponto, normal))
		p[5].append(-1)
	p[3] = [0, 1, 2, 0, 2, 3]
	pecas.append(p)


static func _vara(pecas: Array, a: Vector3, b: Vector3, raio: float,
		cor: Color) -> void:
	_cilindro(pecas, a, b, raio, cor, 6)


static func _cilindro(pecas: Array, a: Vector3, b: Vector3, raio: float,
		cor: Color, lados: int, escala := Vector3.ONE,
		tampa_plana := false) -> void:
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.dot(Vector3.UP)) < 0.9 \
			else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var w := eixo.cross(u).normalized()
	var comprimento := a.distance_to(b)
	var p := _novo()
	for k in range(lados):
		var ang := TAU * float(k) / float(lados)
		var dir := (u * cos(ang) + w * sin(ang))
		var off := Vector3(dir.x * escala.x, dir.y * escala.y,
				dir.z * escala.z) * raio
		p[0].append(a + off)
		p[0].append(b + off)
		p[1].append(dir)
		p[1].append(dir)
		p[2].append(cor)
		p[2].append(cor)
		# U a volta, V ao comprido (veio/torcao acompanham).
		p[4].append(Vector2(float(k) / float(lados), 0.0))
		p[4].append(Vector2(float(k) / float(lados),
				comprimento * 1.35))
		p[5].append(-1)
		p[5].append(-1)
	for k in range(lados):
		var k2 := (k + 1) % lados
		p[3].append_array([k * 2, k2 * 2, k * 2 + 1,
				k2 * 2, k2 * 2 + 1, k * 2 + 1])
	# Tampas (pontas dos postes leem como corte de madeira,
	# com a regiao dos aneis do atlas).
	var regiao_tampa := 5 if _regiao_da_cor(cor) == 0 \
			else _regiao_da_cor(cor)
	var centro_a: int = p[0].size()
	p[0].append(a)
	p[1].append(-eixo)
	p[2].append(cor.lerp(Color(0.85, 0.70, 0.48), 0.55))
	p[4].append(Vector2(0.5, 0.5))
	p[5].append(regiao_tampa)
	var centro_b: int = p[0].size()
	p[0].append(b)
	p[1].append(eixo)
	p[2].append(cor.lerp(Color(0.85, 0.70, 0.48), 0.55))
	p[4].append(Vector2(0.5, 0.5))
	p[5].append(regiao_tampa)
	for k in range(lados):
		var k2 := (k + 1) % lados
		var ang := TAU * float(k) / float(lados)
		var uv_tampa := _uv_tampa(p[0][k * 2], a, raio, escala,
				ang, tampa_plana)
		# Vertices de tampa por sector (UV radial dos aneis).
		var va: int = p[0].size()
		p[0].append(p[0][k * 2])
		p[1].append(-eixo)
		p[2].append(p[2][k * 2])
		p[4].append(uv_tampa)
		p[5].append(regiao_tampa)
		var vb: int = p[0].size()
		p[0].append(p[0][k * 2 + 1])
		p[1].append(eixo)
		p[2].append(p[2][k * 2 + 1])
		p[4].append(uv_tampa)
		p[5].append(regiao_tampa)
		var va2: int = p[0].size()
		var ang2 := TAU * float(k2) / float(lados)
		p[0].append(p[0][k2 * 2])
		p[1].append(-eixo)
		p[2].append(p[2][k2 * 2])
		p[4].append(_uv_tampa(p[0][k2 * 2], a, raio, escala,
				ang2, tampa_plana))
		p[5].append(regiao_tampa)
		var vb2: int = p[0].size()
		p[0].append(p[0][k2 * 2 + 1])
		p[1].append(eixo)
		p[2].append(p[2][k2 * 2 + 1])
		p[4].append(_uv_tampa(p[0][k2 * 2 + 1], a, raio, escala,
				ang2, tampa_plana))
		p[5].append(regiao_tampa)
		# Ordem horária vista de fora (convenção do Godot):
		# com a ordem inversa as tampas eram descartadas pelo
		# culling e via-se o terreno em sombra através do
		# piso — o "disco" escuro sob a tenda.
		p[3].append_array([centro_a, va, va2])
		p[3].append_array([centro_b, vb2, vb])
	pecas.append(p)


static func _uv_tampa(ponto: Vector3, centro: Vector3, raio: float,
		escala: Vector3, ang: float, plana: bool) -> Vector2:
	# Postes: UV radial para os anéis da ponta. Piso: UV
	# planar x/z, para a terra não girar em leque a partir
	# do centro da laje.
	if plana:
		return Vector2(
			0.5 + (ponto.x - centro.x) / (2.0 * raio * escala.x),
			0.5 + (ponto.z - centro.z) / (2.0 * raio * escala.z))
	return Vector2(0.5 + 0.5 * cos(ang), 0.5 + 0.5 * sin(ang))


static func _esfera(pecas: Array, centro: Vector3, raios: Vector3,
		cor: Color) -> void:
	# Esfera low-poly (lat/long) -- pedras e nos de corda.
	var aneis := 4
	var lados := 7
	var p := _novo()
	for r in range(aneis + 1):
		var phi := PI * float(r) / float(aneis)
		for k in range(lados):
			var th := TAU * float(k) / float(lados)
			var dir := Vector3(sin(phi) * cos(th), cos(phi),
					sin(phi) * sin(th))
			p[0].append(centro + Vector3(dir.x * raios.x,
					dir.y * raios.y, dir.z * raios.z))
			p[1].append(dir)
			p[2].append(cor)
			p[4].append(Vector2(float(k) / float(lados) * 2.0,
					float(r) / float(aneis) * 2.0))
			p[5].append(-1)
	for r in range(aneis):
		for k in range(lados):
			var k2 := (k + 1) % lados
			var a := r * lados + k
			var b := r * lados + k2
			var c2 := (r + 1) * lados + k
			var d := (r + 1) * lados + k2
			p[3].append_array([a, c2, b, b, c2, d])
	pecas.append(p)


static func _anel(pecas: Array, centro: Vector3, raio: float,
		tubo: float, cor: Color) -> void:
	# Volta de corda horizontal (toro low-poly).
	var lados := 8
	var seccao := 4
	var p := _novo()
	for k in range(lados):
		var th := TAU * float(k) / float(lados)
		var dir := Vector3(cos(th), 0.0, sin(th))
		for s in range(seccao):
			var ph := TAU * float(s) / float(seccao)
			var nrm := dir * cos(ph) + Vector3.UP * sin(ph)
			p[0].append(centro + dir * raio + nrm * tubo)
			p[1].append(nrm)
			p[2].append(cor)
			p[4].append(Vector2(float(k) / float(lados) * 3.0,
					float(s) / float(seccao)))
			p[5].append(-1)
	for k in range(lados):
		var k2 := (k + 1) % lados
		for s in range(seccao):
			var s2 := (s + 1) % seccao
			var a := k * seccao + s
			var b := k2 * seccao + s
			var c2 := k * seccao + s2
			var d := k2 * seccao + s2
			p[3].append_array([a, b, c2, b, d, c2])
	pecas.append(p)
