extends RefCounted
## Tenda improvisada (abrigo) -- LABORATORIO (2026-12-14).
##
## Teste de um metodo novo de criacao de estruturas pedido pelo
## Marcelo: a folha dele mostra o modelo completo e as partes
## da tenda INDIVIDUALMENTE, e cada parte e construida
## SEPARADAMENTE, como um grupo proprio, e so depois montada:
##
##   01 EstruturaMadeira -- chassis em A, cumeeira, travessas,
##      amarracoes de corda nos cruzamentos;
##   02 LonaVerde -- lona drapeada sobre a cumeeira com barriga
##      (sag) entre os dois A, dobras e costuras por cor de
##      vertice, aba traseira fechada, frente aberta;
##   03 CordasAmarras -- espias laterais/frontais/traseiras,
##      estacas inclinadas e nos;
##   04 PedrasAncoragem -- pedras cinzentas a prender a bainha
##      da lona ao chao;
##   05 PisoTerra -- piso de terra batida, interior VAZIO.
##
## Cada parte e uma malha fundida com cor por vertice e UV
## para o atlas de texturas da tenda (tenda_atlas.png, 3x2:
## madeira/lona/corda/pedra/terra/ponta, extraido/gerado da
## folha por tools/extrair_texturas_tenda.py), 5 draw calls
## no total. Como as partes sao grupos independentes, a
## vista das partes individuais e so afastar os grupos
## (definir_partes_individuais) -- e numa futura producao
## cada parte pode nascer/animar em sequencia (montar a tenda
## peca a peca) ou ser trocada sem tocar nas outras.
##
## Revisao 2026-12-14 (pedido do Marcelo): texturas em todas
## as partes e SEM a haste de madeira no meio da entrada --
## a frente reforca-se com duas escoras diagonais das pernas
## do A ao vertice e uma travessa alta curta, deixando o
## triangulo da entrada livre para o Nino entrar pelo centro.
##
## Ajuste 2026-12-14 a folha de medidas/escala/texturas dele
## (389463_2_mbg8.png), metodo recomendado (partes
## individuais + medidas + figura de escala + amostras de
## textura separadas): medidas EXATAS da folha e texturas
## recortadas das amostras seamless (madeira/lona/corda/
## pedra), substituindo as procedurais anteriores.
##
## Medidas da folha (chao local y=0; em producao somar o
## y=1,0 do terreno): largura 3,20 (bainha da lona no chao),
## comprimento 3,60 (lona/cumeeira, eixo Z), altura total
## 2,85 (topo das pernas cruzadas), interior livre 2,74 --
## entre as faces internas das pernas do A no chao E sob a
## cumeeira com barriga no meio (2,80 - 0,06). A cama de
## folhas (2,7 x 1,0) cabe ao comprido dentro com 0,45 de
## folga em cada ponta e corredor lateral; o Nino (~2,59
## com cabelo, figura de escala da folha) fica de pe no
## centro e entra pelo centro da frente (+Z), sem haste
## central. Espias/estacas/pedras passam das medidas do
## corpo, como na folha. Sem colisores/custo/save: e so
## laboratorio.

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
const Z_FRENTE := 1.58
const Z_TRAS := -1.58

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


static func construir(parent: Node) -> Dictionary:
	# Monta as 5 partes como grupos irmaos e devolve
	# {nome: MeshInstance3D} para a vista das partes
	# individuais.
	var partes := {}
	var construtores := {
		"EstruturaMadeira": _parte_estrutura,
		"LonaVerde": _parte_lona,
		"CordasAmarras": _parte_cordas,
		"PedrasAncoragem": _parte_pedras,
		"PisoTerra": _parte_piso,
	}
	for nome in construtores:
		var pecas: Array = []
		(construtores[nome] as Callable).call(pecas)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.mesh = _fundir(pecas)
		mi.material_override = _material_lona() \
				if nome == "LonaVerde" else _material()
		parent.add_child(mi)
		partes[nome] = mi
	return partes


static func definir_partes_individuais(partes: Dictionary,
		t: float) -> void:
	for nome in partes:
		var mi := partes[nome] as Node3D
		mi.position = (PARTES_INDIVIDUAIS[nome] as Vector3) * t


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
					Vector3(-0.28 * lado, 2.80, zf), 0.075,
					MADEIRA if lado < 0.0 else MADEIRA_CLARA)
			# Pe enterrado / estaca curta ao lado da perna.
			_vara(pecas, Vector3(1.56 * lado, -0.05, zf + 0.28),
					Vector3(1.50 * lado, 0.42, zf + 0.24), 0.045,
					MADEIRA_ESCURA)
		if zf > 0.0:
			# Frente SEM haste central (pedido do Marcelo):
			# em vez da travessa baixa, duas escoras diagonais
			# das pernas do A ao vertice e uma travessa alta
			# curta -- o triangulo da entrada fica livre.
			for lado in [-1.0, 1.0]:
				_vara(pecas, Vector3(0.50 * lado, 1.55, zf),
						Vector3(0.0, 2.70, zf), 0.05,
						MADEIRA_CLARA)
				_amarracao(pecas, Vector3(0.50 * lado, 1.55, zf),
						0.10)
			_vara(pecas, Vector3(-0.30, 2.42, zf),
					Vector3(0.30, 2.42, zf), 0.05, MADEIRA)
			_amarracao(pecas, Vector3(0.0, 2.70, zf), 0.11)
		else:
			# Travessa horizontal do A de tras (entre as
			# pernas, sem furar a lona).
			_vara(pecas, Vector3(-0.52, 1.72, zf),
					Vector3(0.52, 1.72, zf), 0.055, MADEIRA)
			for lado in [-1.0, 1.0]:
				_amarracao(pecas, Vector3(0.42 * lado, 1.72, zf),
						0.10)
		# Amarracao do cruzamento do topo.
		_amarracao(pecas, Vector3(0.0, 2.72, zf), 0.13)
	# Cumeeira ao comprido: comprimento exato da folha,
	# 3,60 de ponta a ponta, assente no cruzamento dos A.
	_vara(pecas, Vector3(0.0, 2.76, -COMPRIMENTO / 2.0),
			Vector3(0.0, 2.76, COMPRIMENTO / 2.0), 0.06, MADEIRA)
	# Varas laterais baixas a ligar os dois A.
	for lado in [-1.0, 1.0]:
		_vara(pecas, Vector3(1.16 * lado, 0.58, Z_TRAS),
				Vector3(1.16 * lado, 0.58, Z_FRENTE), 0.045,
				MADEIRA_ESCURA)


static func _amarracao(pecas: Array, centro: Vector3, raio: float) -> void:
	# No de corda: esfera achatada + duas voltas finas.
	_esfera(pecas, centro, Vector3(raio, raio * 0.82, raio), CORDA)
	for dy in [-0.045, 0.045]:
		_anel(pecas, centro + Vector3(0.0, dy, 0.0), raio * 1.02,
				0.022, CORDA_ESCURA)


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
			x += lado * 0.07 * sin(PI * ts) * cede
			# Dobras verticais suaves.
			var dobra := 0.016 * sin(z * 8.5 + ts * 4.0) \
					* sin(PI * ts)
			x += lado * dobra
			y += 0.35 * dobra
			linha.append(Vector3(x, y, z))
		grade.append(linha)
	for j in range(nv - 1):
		var tv := float(j) / float(nv - 1)
		for i in range(nu - 1):
			var tu := float(i) / float(nu - 1)
			var ts := absf(tu - 0.5) * 2.0
			var cor := LONA.lerp(LONA_CLARA,
					0.45 * (1.0 - ts) + 0.18 * sin(tv * 19.0))
			if ts > 0.93:
				cor = LONA_ESCURA # bainha
			# Costuras ao comprido e transversais.
			if absf(fposmod(tv * 4.0, 1.0)) < 0.022:
				cor = LONA_COSTURA
			_quad(pecas, grade[j][i], grade[j][i + 1],
					grade[j + 1][i + 1], grade[j + 1][i], cor)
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
	# Espias laterais: da bainha da lona a estacas afastadas.
	for lado in [-1.0, 1.0]:
		for z in [-1.30, -0.30, 0.70]:
			var topo := Vector3(1.48 * lado, 0.62, z)
			var pe := Vector3(2.38 * lado, 0.04, z + 0.35 * signf(z + 0.01))
			_espia(pecas, topo, pe)
		# Espias dos cantos da frente/tras a partir do A.
		_espia(pecas, Vector3(0.85 * lado, 1.85, Z_FRENTE),
				Vector3(2.00 * lado, 0.04, 2.60))
		_espia(pecas, Vector3(0.85 * lado, 1.85, Z_TRAS),
				Vector3(2.00 * lado, 0.04, -2.60))


static func _espia(pecas: Array, topo: Vector3, pe: Vector3) -> void:
	_vara(pecas, topo, pe, 0.021, CORDA)
	_esfera(pecas, topo, Vector3.ONE * 0.055, CORDA_ESCURA)
	# Estaca inclinada contra a tracao + no.
	var dir := (pe - topo).normalized()
	var base := pe - dir * 0.02 + Vector3(0.0, -0.16, 0.0)
	var ponta := pe + Vector3(dir.x * -0.10, 0.30, dir.z * -0.10)
	_vara(pecas, base, ponta, 0.04, MADEIRA_ESCURA)
	_esfera(pecas, pe + Vector3(0.0, 0.07, 0.0),
			Vector3.ONE * 0.06, CORDA)


# ---------- 04 Pedras de ancoragem ----------

static func _parte_pedras(pecas: Array) -> void:
	# Pedras a prender a bainha dos dois lados e nos cantos.
	var semente := 0
	for lado in [-1.0, 1.0]:
		for z in [-1.55, -0.95, -0.35, 0.25, 0.85, 1.40]:
			semente += 1
			var r := 0.16 + 0.07 * absf(sin(float(semente) * 2.7))
			var pos := Vector3((MEIA_LARGURA + 0.10) * lado,
					r * 0.66, z + 0.10 * sin(float(semente) * 5.1))
			_esfera(pecas, pos, Vector3(r * 1.3, r * 0.92, r * 1.05),
					PEDRA.lerp(PEDRA_ESCURA,
							0.5 + 0.5 * sin(float(semente) * 3.9)))
			if semente % 3 == 0: # pedra pequena encostada
				_esfera(pecas, pos + Vector3(0.22 * lado, -0.04, 0.18),
						Vector3.ONE * r * 0.55, PEDRA_ESCURA)
	for canto in [Vector3(-1.25, 0.10, 1.85), Vector3(1.30, 0.10, 1.80),
			Vector3(-1.35, 0.10, -1.88), Vector3(1.20, 0.10, -1.90)]:
		_esfera(pecas, canto, Vector3(0.24, 0.15, 0.20), PEDRA)


# ---------- 05 Piso de terra (interior vazio) ----------

static func _parte_piso(pecas: Array) -> void:
	# Laje de terra batida arredondada, topo a y=0,05.
	_cilindro(pecas, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.05, 0.0),
			1.0, TERRA, 28, Vector3(MEIA_LARGURA, 1.0,
					COMPRIMENTO / 2.0))
	# Manchas e pedrinhas deterministicas.
	for k in range(26):
		var a := float(k) * 2.39996
		var rr := 0.25 + 0.68 * absf(sin(float(k) * 7.3))
		var pos := Vector3(cos(a) * rr * 1.35, 0.055,
				sin(a) * rr * 1.55)
		_cilindro(pecas, pos, pos + Vector3(0.0, 0.012, 0.0),
				0.07 + 0.08 * absf(cos(float(k) * 3.1)),
				TERRA_ESCURA if k % 3 else TERRA.lerp(Color.WHITE, 0.12),
				9)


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
		c.append_array(peca[2])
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


static func _uv_plano(ponto: Vector3, normal: Vector3) -> Vector2:
	# UV planar pelo eixo dominante (lona, aba traseira).
	var escala := 0.55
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


static func _vara(pecas: Array, a: Vector3, b: Vector3, raio: float,
		cor: Color) -> void:
	_cilindro(pecas, a, b, raio, cor, 8)


static func _cilindro(pecas: Array, a: Vector3, b: Vector3, raio: float,
		cor: Color, lados: int, escala := Vector3.ONE) -> void:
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
				comprimento * 0.65))
		p[5].append(-1)
		p[5].append(-1)
	for k in range(lados):
		var k2 := (k + 1) % lados
		p[3].append_array([k * 2, k2 * 2, k * 2 + 1,
				k2 * 2, k2 * 2 + 1, k * 2 + 1])
	# Tampas (pontas dos postes leem como corte de madeira,
	# com a regiao dos aneis do atlas).
	var regiao_tampa := 5 if _regiao_da_cor(cor) == 0 else -1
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
		var uv_tampa := Vector2(0.5 + 0.5 * cos(ang),
				0.5 + 0.5 * sin(ang))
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
		p[4].append(Vector2(0.5 + 0.5 * cos(ang2),
				0.5 + 0.5 * sin(ang2)))
		p[5].append(regiao_tampa)
		var vb2: int = p[0].size()
		p[0].append(p[0][k2 * 2 + 1])
		p[1].append(eixo)
		p[2].append(p[2][k2 * 2 + 1])
		p[4].append(Vector2(0.5 + 0.5 * cos(ang2),
				0.5 + 0.5 * sin(ang2)))
		p[5].append(regiao_tampa)
		p[3].append_array([centro_a, va2, va])
		p[3].append_array([centro_b, vb, vb2])
	pecas.append(p)


static func _esfera(pecas: Array, centro: Vector3, raios: Vector3,
		cor: Color) -> void:
	# Esfera low-poly (lat/long) -- pedras e nos de corda.
	var aneis := 5
	var lados := 9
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
			p[4].append(Vector2(float(k) / float(lados),
					float(r) / float(aneis)))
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
	var lados := 12
	var seccao := 5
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
