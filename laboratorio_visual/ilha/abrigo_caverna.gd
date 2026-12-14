extends RefCounted
## Abrigo em caverna -- LABORATORIO (2026-12-14).
##
## Folha do Marcelo (389490_8_swsp.png) no metodo
## recomendado: modelo montado, partes INDIVIDUAIS
## nomeadas, medidas com figura de escala (Nino ~2,59 m)
## e amostras de textura seamless separadas. Cada parte e
## construida separadamente, como grupo proprio, e so
## depois montada:
##
##   01 ArcoEntrada -- estrutura de madeira (postes, viga,
##      escoras diagonais) POR DENTRO da boca curva, sem a
##      atravessar, e pedras nas bases dos postes;
##   02 ParedesLateraisFundo -- paredes laterais e fundo em
##      blocos de rocha escalonados + fachada frontal em
##      volta da boca em arco;
##   03 CoberturaRochosa -- cobertura em degraus com musgo;
##   04 PisoPedra -- piso de pedra rustico, interior VAZIO;
##   05 PedrasMusgoBorda -- pedras e musgo de borda sobre a
##      base de maquete.
##
## Cada parte e uma malha fundida com cor por vertice e UV
## para o atlas de texturas da caverna (caverna_atlas.png,
## 3x2: rocha/piso/musgo/madeira/rocha_escura/ponta,
## extraido das amostras por
## tools/extrair_texturas_caverna.py), 5 draw calls. A
## textura e CONTINUA em espaco local pelo eixo dominante
## (shader caverna_continua.gdshader): corre pela parede
## inteira atravessando as juntas dos blocos, com musgo e
## variacao de tom por ruido continuo -- antes cada bloco
## repetia a amostra na face e a parede lia desconexa,
## pedra a pedra (observacao do Marcelo, 2026-12-14).
##
## Medidas da folha (chao local y=0, entrada +Z): largura
## 4,60, profundidade total 4,80, altura total 3,80,
## altura da entrada 2,90 (topo da viga de madeira; a boca
## em arco abre ate ~2,95), profundidade interior 4,20
## (da face interna da fachada ao fundo). Interior livre
## ~3,40 de largura e teto a 3,00: a cama de folhas
## (2,7 x 1,0) cabe ao comprido encostada a parede oeste
## com corredor ao lado, e o Nino (~2,59) entra de pe sob
## a viga (vao livre 2,72). Proposta para producao: a
## cobertura e a fachada desvanecem com o Nino dentro,
## como o telhado da Cabana e a lona da tenda (a cena do
## laboratorio mostra o desvanecimento na vista interior).
## Sem colisores/custo/save: e so laboratorio, producao
## intacta, aplicacao pendente de aprovacao.

const LARGURA := 4.60
const PROFUNDIDADE := 4.80
const ALTURA := 3.80
const ENTRADA_ALTURA := 2.90
const INTERIOR_PROFUNDIDADE := 4.20
const MEIA_LARGURA := LARGURA / 2.0
const MEIA_PROF := PROFUNDIDADE / 2.0
const Z_FRENTE_INT := 2.10 # face interna da fachada
const Z_FUNDO_INT := -2.10 # face interna do fundo
const X_INT := 1.70 # face interna das paredes laterais
const TETO_Y := 3.00 # face inferior da cobertura
const BOCA_MEIA := 1.05 # meia largura da boca em arco
const BOCA_ARCO_Y := 1.90 # centro do arco da boca
const VIGA_TOPO := 2.90 # topo da viga = altura da entrada
const VIGA_VAO := 2.72 # vao livre sob a viga

const PARTES_INDIVIDUAIS := {
	"ArcoEntrada": Vector3(-0.6, 0.0, 3.6),
	"ParedesLateraisFundo": Vector3(-4.6, 0.0, -1.0),
	"CoberturaRochosa": Vector3(2.4, 2.8, -2.4),
	"PisoPedra": Vector3(4.2, 0.0, 1.8),
	"PedrasMusgoBorda": Vector3(-1.2, 0.0, -5.0),
}

# Tintas de vertice (multiplicadores suaves: a textura
# traz a cor das amostras, como na revisao da tenda).
const T_ROCHA := Color(0.96, 0.98, 1.02)
const T_ROCHA_CLARA := Color(1.06, 1.07, 1.08)
const T_ROCHA_SOMBRA := Color(0.82, 0.86, 0.94)
const T_PISO := Color(0.98, 0.97, 0.95)
const T_PISO_CLARO := Color(1.07, 1.05, 1.00)
const T_MUSGO := Color(0.74, 0.84, 0.72)
const T_MADEIRA := Color(0.96, 0.94, 0.92)
const T_MADEIRA_CLARA := Color(1.06, 1.03, 0.98)
const T_MADEIRA_ESCURA := Color(0.84, 0.82, 0.80)
const T_RELVA := Color(0.55, 0.85, 0.42)

const ATLAS := "res://materiais/texturas/caverna_atlas.png"
# Regioes do atlas 3x2.
const R_ROCHA := 0
const R_PISO := 1
const R_MUSGO := 2
const R_MADEIRA := 3
const R_ROCHA_ESCURA := 4
const R_PONTA := 5


static func construir(parent: Node) -> Dictionary:
	var partes := {}
	var construtores := {
		"ArcoEntrada": _parte_arco,
		"ParedesLateraisFundo": _parte_paredes,
		"CoberturaRochosa": _parte_cobertura,
		"PisoPedra": _parte_piso,
		"PedrasMusgoBorda": _parte_borda,
	}
	for nome in construtores:
		var pecas: Array = []
		(construtores[nome] as Callable).call(pecas)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.mesh = _fundir(pecas)
		# Material proprio por parte: a vista interior do
		# laboratorio desvanece cobertura/paredes (proposta
		# de producao) sem tocar nas outras partes.
		mi.material_override = material_opaco()
		parent.add_child(mi)
		partes[nome] = mi
	return partes


static func definir_partes_individuais(partes: Dictionary,
		t: float) -> void:
	for nome in partes:
		var mi := partes[nome] as Node3D
		mi.position = (PARTES_INDIVIDUAIS[nome] as Vector3) * t


const SHADER_CONTINUO := "res://laboratorio_visual/shaders/" \
		+ "caverna_continua.gdshader"
const SHADER_FADE := "res://laboratorio_visual/shaders/" \
		+ "caverna_continua_fade.gdshader"


static func material_opaco() -> ShaderMaterial:
	# Opaco de proposito (sem ALPHA no shader): a malha
	# fundida na fila transparente abria buracos de
	# ordenacao entre blocos sobrepostos.
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_CONTINUO)
	m.set_shader_parameter("atlas", load(ATLAS))
	return m


static func material_desvanecido() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER_FADE)
	m.set_shader_parameter("atlas", load(ATLAS))
	m.set_shader_parameter("alfa", 0.16)
	return m


static func _hash(n: int) -> float:
	var s := sin(float(n) * 127.1 + 311.7) * 43758.5453
	return s - floorf(s)


static func _tinta_rocha(_seed: int) -> Color:
	# Tom uniforme: a variacao vem do ruido continuo do
	# shader, sem salto de bloco para bloco.
	return T_ROCHA


# ---------- 01 Arco de entrada (madeira por dentro) ----------

static func _parte_arco(pecas: Array) -> void:
	# Estrutura de madeira recuada para dentro da boca
	# (plano z=1,98, atras da face interna da fachada
	# z=2,10): postes, viga e escoras nao atravessam a
	# rocha da boca curva, como os nos da tenda nao
	# atravessam a lona.
	var z := 1.98
	for lado in [-1.0, 1.0]:
		_viga(pecas, Vector3(0.84 * lado, -0.04, z),
				Vector3(0.84 * lado, VIGA_VAO, z), 0.18,
				T_MADEIRA)
		# Escora diagonal do poste a viga.
		_viga(pecas, Vector3(0.84 * lado, 1.92, z),
				Vector3(0.36 * lado, VIGA_VAO - 0.04, z), 0.13,
				T_MADEIRA_CLARA)
		# Pedras nas bases dos postes (fora, na soleira).
		_pedra(pecas, Vector3(1.28 * lado, 0.20, 2.42),
				Vector3(0.34, 0.24, 0.30), T_ROCHA, R_ROCHA)
		_pedra(pecas, Vector3(1.52 * lado, 0.13, 2.62),
				Vector3(0.24, 0.16, 0.22), T_ROCHA, R_MUSGO)
		_pedra(pecas, Vector3(1.05 * lado, 0.11, 2.66),
				Vector3(0.19, 0.13, 0.18), T_ROCHA_CLARA, R_ROCHA)
	# Viga horizontal: topo a 2,90 (altura da entrada da
	# folha), vao livre de 2,72 para o Nino (2,59).
	_viga(pecas, Vector3(-0.98, VIGA_VAO + 0.09, z),
			Vector3(0.98, VIGA_VAO + 0.09, z), 0.18,
			T_MADEIRA_ESCURA)
	var seed := 50
	# Faixa do arco: blocos pequenos a seguir a curva da
	# boca, por fora do perfil (nao invadem a abertura).
	for k in range(9):
		var ang := deg_to_rad(12.0 + float(k) * 19.5)
		var centro := Vector3(cos(ang) * 1.30,
				BOCA_ARCO_Y + sin(ang) * 1.30, 2.30)
		seed += 1
		_caixa(pecas, centro, Vector3(0.32, 0.32, 0.38),
				T_ROCHA,
				R_MUSGO if k % 3 == 1 else R_ROCHA)
	# Cavilhas nas juncoes poste/viga.
	for lado in [-1.0, 1.0]:
		_viga(pecas, Vector3(0.84 * lado, VIGA_VAO + 0.09,
					z - 0.10),
				Vector3(0.84 * lado, VIGA_VAO + 0.09,
					z + 0.10), 0.07, T_MADEIRA_CLARA)


# ---------- 02 Paredes laterais, fundo e fachada ----------

static func _parte_paredes(pecas: Array) -> void:
	var seed := 100
	# Paredes laterais em fiadas escalonadas: a face
	# externa recua a cada fiada (perfil de caverna).
	for lado in [-1.0, 1.0]:
		for fiada in range(6):
			var y := 0.25 + float(fiada) * 0.5
			var externo := MEIA_LARGURA - float(fiada) * 0.055
			var desvio := 0.4 if fiada % 2 == 1 else 0.0
			var z := -MEIA_PROF - desvio
			while z < MEIA_PROF:
				var z0 := maxf(z, -MEIA_PROF)
				var comp := minf(z + 0.8, MEIA_PROF) - z0
				var zc := z0 + comp / 2.0
				var esp := 0.56 + _hash(seed) * 0.12
				var ext := externo - _hash(seed + 7) * 0.07
				seed += 1
				_caixa(pecas,
						Vector3(lado * (ext - esp / 2.0), y, zc),
						Vector3(esp, 0.54, comp),
						_tinta_rocha(seed),
						R_MUSGO if fiada == 0
								and _hash(seed + 3) > 0.72
								else R_ROCHA)
				z += comp
	# Fundo: blocos entre as paredes laterais.
	for fiada in range(6):
		var y := 0.25 + float(fiada) * 0.5
		var externo := -MEIA_PROF + float(fiada) * 0.04
		var desvio := 0.42 if fiada % 2 == 1 else 0.0
		var x := -X_INT - desvio
		while x < X_INT:
			var x0 := maxf(x, -X_INT)
			var comp := minf(x + 0.85, X_INT) - x0
			var xc := x0 + comp / 2.0
			seed += 1
			_caixa(pecas,
					Vector3(xc, y, externo + 0.15),
					Vector3(comp, 0.54, 0.30),
					_tinta_rocha(seed).lerp(
							Color(0.78, 0.82, 0.92), 0.45),
					R_ROCHA_ESCURA)
			x += comp
	# Fachada frontal em volta da boca em arco: grelha de
	# blocos, saltando o perfil da abertura.
	for fiada in range(6):
		var y := 0.2375 + float(fiada) * 0.475
		for col in range(10):
			var x := -2.07 + float(col) * 0.46
			if absf(x) < 1.30:
				var arco: float = BOCA_ARCO_Y + sqrt(maxf(0.0,
						BOCA_MEIA * BOCA_MEIA - x * x))
				if y < arco + 0.18:
					continue
			seed += 1
			_caixa(pecas, Vector3(x, y, 2.25),
					Vector3(0.46, 0.52, 0.30),
					_tinta_rocha(seed),
					R_MUSGO if fiada == 0
							and _hash(seed + 5) > 0.65
							else R_ROCHA)



# ---------- 03 Cobertura rochosa ----------

static func _parte_cobertura(pecas: Array) -> void:
	# Monte rochoso escalonado (voxel): colunas de blocos
	# cuja altura segue o perfil da folha -- topo a 3,80
	# sobre a boca, descendo para os lados e para o fundo.
	# A face inferior fica a 2,90 (teto interior).
	var seed := 500
	for ix in range(10):
		for iz in range(10):
			var xc := -2.07 + float(ix) * 0.46
			var zc := -2.16 + float(iz) * 0.48
			var topo := ALTURA \
					- 0.88 * pow(xc / MEIA_LARGURA, 2.0) \
					- 0.50 * pow((zc - 0.8) / 3.2, 2.0)
			var y := 2.90
			while y < topo - 0.04:
				seed += 1
				var h := minf(0.24, topo - y)
				var topo_bloco := y + h >= topo - 0.05
				_caixa(pecas, Vector3(xc, y + h / 2.0, zc),
						Vector3(0.46, h + (0.0 if topo_bloco else 0.02), 0.48),
						_tinta_rocha(seed),
						R_MUSGO if topo_bloco
								and _hash(seed + 9) > 0.78
								else R_ROCHA)
				y += 0.225
	# Blocos pendentes da pala frontal, aos lados da boca
	# (nunca sobre o centro da entrada).
	for lado in [-1.0, 1.0]:
		seed += 1
		_caixa(pecas, Vector3(1.72 * lado, 2.92, 2.22),
				Vector3(0.72, 0.34, 0.34),
				_tinta_rocha(seed), R_ROCHA)
		_caixa(pecas, Vector3(2.05 * lado, 2.80, 2.22),
				Vector3(0.46, 0.30, 0.30), T_ROCHA, R_MUSGO)


# ---------- 04 Piso de pedra (interior vazio) ----------

static func _parte_piso(pecas: Array) -> void:
	# Lajes do interior (profundidade interior 4,20, da
	# fachada ao fundo) mais a soleira da entrada.
	var seed := 900
	for ix in range(6):
		for iz in range(6):
			seed += 1
			var xc := -1.725 + float(ix) * 0.69
			var zc := -1.725 + float(iz) * 0.75
			_caixa(pecas, Vector3(xc, 0.0, zc),
					Vector3(0.66, 0.12, 0.72),
					T_PISO,
					R_PISO)
	# Soleira: laje larga a frente da boca.
	_caixa(pecas, Vector3(0.0, -0.015, 2.54),
			Vector3(2.60, 0.09, 0.56), T_PISO, R_PISO)
	_caixa(pecas, Vector3(0.0, -0.05, 2.86),
			Vector3(2.10, 0.07, 0.34), T_PISO_CLARO, R_PISO)


# ---------- 05 Pedras e musgo de borda ----------

static func _parte_borda(pecas: Array) -> void:
	# Base de maquete com relva, como na vista isometrica
	# da folha (passa do corpo, como as espias da tenda).
	_caixa(pecas, Vector3(0.0, -0.10, 0.1),
			Vector3(5.15, 0.16, 5.45), T_RELVA, R_MUSGO, 4)
	var seed := 1300
	# Pedras de borda a volta da base, mais densas a
	# frente e nos cantos.
	var posicoes: Array = []
	for k in range(9):
		posicoes.append(Vector3(-2.35 + float(k) * 0.59, 0.0,
				2.72 + _hash(seed + k) * 0.18))
	for k in range(6):
		posicoes.append(Vector3(-2.48, 0.0,
				-2.0 + float(k) * 0.85))
		posicoes.append(Vector3(2.48, 0.0,
				-2.0 + float(k) * 0.85))
	for k in range(5):
		posicoes.append(Vector3(-1.9 + float(k) * 0.95, 0.0,
				-2.62))
	for p in posicoes:
		seed += 1
		if absf(p.x) < 1.45 and p.z > 2.5:
			continue # soleira livre
		var r := 0.16 + _hash(seed) * 0.20
		_pedra(pecas, Vector3(p.x, r * 0.55 - 0.02, p.z),
				Vector3(r, r * 0.72, r * 0.9),
				T_ROCHA,
				R_MUSGO if _hash(seed + 4) > 0.45 else R_ROCHA)
	# Tufos de relva/musgo junto as paredes.
	for k in range(14):
		seed += 1
		var lado := -1.0 if k % 2 == 0 else 1.0
		var z := -2.2 + _hash(seed) * 4.6
		_pedra(pecas, Vector3(2.38 * lado, 0.05, z),
				Vector3(0.22, 0.10, 0.30), T_RELVA, R_MUSGO, 4)


# ---------- primitivas fundidas com cor e UV ----------
# Cada peca: [verts, normais, cores, indices, uvs,
# regioes, modos]. Modo (UV2.y do shader continuo):
# 0 pedra, 1 piso, 2 madeira, 3 ponta, 4 relva.

static func _novo() -> Array:
	return [[], [], [], [], [], [], []]


static func _fundir(pecas: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for peca in pecas:
		var base := v.size()
		v.append_array(peca[0])
		n.append_array(peca[1])
		for k in range(peca[0].size()):
			c.append(_tinta(peca[2][k], int(peca[5][k])))
			uv.append(peca[4][k])
			uv2.append(Vector2(float(peca[5][k]),
					float(peca[6][k])))
		for i in peca[3]:
			idx.append(base + int(i))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


static func _tinta(cor: Color, regiao: int) -> Color:
	# A textura traz a cor das amostras; o vertice so da
	# variacao suave. Fator por material compensa sol +
	# ambiente/AgX do laboratorio sem lavar a textura.
	var fatores := [1.03, 0.98, 0.95, 0.90, 1.00, 0.90]
	var f: float = fatores[clampi(regiao, 0, 5)]
	return Color(minf(cor.r, 1.1) * f, minf(cor.g, 1.1) * f,
			minf(cor.b, 1.1) * f)


static func _uv_plano(ponto: Vector3, normal: Vector3) -> Vector2:
	# Plano continuo pelo eixo dominante em coordenadas
	# locais (sem desvio por bloco): o shader escala e
	# faz o fract, a textura atravessa as juntas.
	if absf(normal.y) >= absf(normal.x) \
			and absf(normal.y) >= absf(normal.z):
		return Vector2(ponto.x, ponto.z)
	if absf(normal.x) >= absf(normal.z):
		return Vector2(ponto.z, ponto.y)
	return Vector2(ponto.x, ponto.y)


static func _caixa(pecas: Array, centro: Vector3,
		tamanho: Vector3, cor: Color, regiao: int,
		modo: int = -1) -> void:
	var metade := tamanho / 2.0
	if modo < 0:
		modo = 1 if regiao == R_PISO else 0
	# Faces: [normal, eixo u, eixo v]
	# u x v = normal em cada face (enrolamento CCW).
	var faces := [
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP],
		[Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	]
	var p := _novo()
	for face in faces:
		var normal: Vector3 = face[0]
		var u: Vector3 = face[1]
		var vdir: Vector3 = face[2]
		var cu := Vector3(u.x * metade.x, u.y * metade.y,
				u.z * metade.z)
		var cv := Vector3(vdir.x * metade.x, vdir.y * metade.y,
				vdir.z * metade.z)
		var cn := Vector3(normal.x * metade.x,
				normal.y * metade.y, normal.z * metade.z)
		var base: int = p[0].size()
		var cantos := [centro + cn - cu - cv,
				centro + cn + cu - cv,
				centro + cn + cu + cv,
				centro + cn - cu + cv]
		for j in range(4):
			p[0].append(cantos[j])
			p[1].append(normal)
			p[2].append(cor)
			p[4].append(_uv_plano(cantos[j], normal))
			p[5].append(regiao)
			p[6].append(modo)
		p[3].append_array([base, base + 1, base + 2,
				base, base + 2, base + 3])
	pecas.append(p)


static func _viga(pecas: Array, a: Vector3, b: Vector3,
		espessura: float, cor: Color) -> void:
	# Viga de seccao quadrada entre dois pontos (postes,
	# viga e escoras do arco), veio ao comprido (eixo V).
	var eixo := (b - a).normalized()
	var ref := Vector3.UP if absf(eixo.dot(Vector3.UP)) < 0.9 \
			else Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var w := eixo.cross(u).normalized()
	var metade := espessura / 2.0
	var comprimento := a.distance_to(b)
	var p := _novo()
	var cantos := [u + w, -u + w, -u - w, u - w]
	for k in range(4):
		var k2 := (k + 1) % 4
		var normal: Vector3 = (cantos[k] + cantos[k2]).normalized()
		var base: int = p[0].size()
		var pontos := [a + cantos[k] * metade,
				a + cantos[k2] * metade,
				b + cantos[k2] * metade,
				b + cantos[k] * metade]
		var uvs := [Vector2(float(k) / 4.0, 0.0),
				Vector2(float(k2) / 4.0, 0.0),
				Vector2(float(k2) / 4.0, comprimento * 0.32),
				Vector2(float(k) / 4.0, comprimento * 0.32)]
		for j in range(4):
			p[0].append(pontos[j])
			p[1].append(normal)
			p[2].append(cor)
			p[4].append(uvs[j])
			p[5].append(R_MADEIRA)
			p[6].append(2)
		p[3].append_array([base, base + 2, base + 1,
				base, base + 3, base + 2])
	# Tampas com aneis de madeira cortada.
	for ip in range(2):
		var ponta: Array = [[a, -eixo], [b, eixo]][ip]
		var centro: Vector3 = ponta[0]
		var normal: Vector3 = ponta[1]
		var base: int = p[0].size()
		for k in range(4):
			var uv_tampa := Vector2(0.5, 0.5) \
					+ Vector2(cantos[k].dot(u),
							cantos[k].dot(w)) * 0.35
			p[0].append(centro + cantos[k] * metade)
			p[1].append(normal)
			p[2].append(cor.lerp(Color(1.0, 0.92, 0.78), 0.4))
			p[4].append(uv_tampa)
			p[5].append(R_PONTA)
			p[6].append(3)
		if ip == 0:
			p[3].append_array([base, base + 1, base + 2,
					base, base + 2, base + 3])
		else:
			p[3].append_array([base, base + 2, base + 1,
					base, base + 3, base + 2])
	pecas.append(p)


static func _pedra(pecas: Array, centro: Vector3,
		raios: Vector3, cor: Color, regiao: int,
		modo: int = 0) -> void:
	# Pedra low-poly achatada (lat/long), como as pedras
	# de ancoragem da tenda.
	var aneis := 5
	var lados := 9
	var p := _novo()
	for r in range(aneis + 1):
		var phi := PI * float(r) / float(aneis)
		for k in range(lados):
			var th := TAU * float(k) / float(lados)
			var dir := Vector3(sin(phi) * cos(th), cos(phi),
					sin(phi) * sin(th))
			var ponto := centro + Vector3(dir.x * raios.x,
					dir.y * raios.y, dir.z * raios.z)
			p[0].append(ponto)
			p[1].append(dir)
			p[2].append(cor)
			p[4].append(_uv_plano(ponto, dir))
			p[5].append(regiao)
			p[6].append(modo)
	for r in range(aneis):
		for k in range(lados):
			var k2 := (k + 1) % lados
			var a := r * lados + k
			var b := r * lados + k2
			var c2 := (r + 1) * lados + k
			var d := (r + 1) * lados + k2
			p[3].append_array([a, c2, b, b, c2, d])
	pecas.append(p)
