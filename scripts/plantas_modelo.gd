extends Node3D
## Tres plantas decorativas — producao (aprovadas
## 2026-12-17, variante melhorada), geradas ESTRITAMENTE da
## folha workspace/user/files/415142_28_dx3y.png (capim
## alto, arbusto florido amarelo/rosa, folhas largas tipo
## bananeira), pelo metodo adotado: menos quadrados e
## maiores, cada caixa uma forma inteira, atlas pixel
## proprio por destino de textura. Bases de areia da folha
## ignoradas: pousam no chao do jogo. Alturas
## 1,10 / 1,60 / 1,80 m; Nino 2,59 m. Decorativas, sem
## colisao nem coleta, 12 plantas bem espacadas (4 de cada
## tipo) em MultiMesh (3 nos que desenham), vento leve por
## shader de vertice (base presa ao chao) e rim azulado
## subtil para leitura a noite.

const Terreno := preload("res://scripts/terreno_migracao.gd")

# Distribuicao aprovada por Marcelo: 12 plantas bem
# espacadas, 4 de cada tipo. [tipo, x, z, zona]
# Capim nas bordas de areia/costa; arbusto florido no
# interior/bosque; folhas largas junto a agua/sombra.
# Fora do plato das ruinas, zonas de construcao, rota,
# spawn, barco viking, destrocos e recursos.
const DIST := [
	[0, -19.5, 19.5, "praia sul/oeste"],
	[0, -21.0, 6.0, "costa oeste"],
	[0, 23.0, 17.0, "costa sudeste"],
	[0, 10.0, -21.0, "praia norte"],
	[1, -1.5, 12.5, "interior/vale"],
	[1, 19.5, 5.5, "interior leste"],
	[1, 31.5, -10.5, "bosque/clareira"],
	[1, 36.0, -21.0, "bosque/leste"],
	[2, 5.5, -16.0, "margem do canal"],
	[2, 26.0, -4.0, "bosque/entrada sombra"],
	[2, -11.5, 18.5, "sombra praia sul"],
	[2, 31.3, -15.7, "bosque/sombra norte"],
]

const ALTURAS := [1.10, 1.60, 1.80]
const NOMES := ["capim alto", "arbusto florido", "folhas largas"]
const VENTO := [0.85, 0.35, 0.60]
# Destinos de textura no atlas 4x2 (celulas 64x64):
# 0 capim lateral, 1 capim topo, 2 arbusto em clusters,
# 3 folha larga topo/nervura, 4 folha borda, 5 flor, 6 caule.
const DESTINOS := ["capim lateral", "capim topo",
	"arbusto clusters", "folha nervura", "folha borda",
	"flor centro", "caule"]
const ESCALA_UV := [Vector2(2.2, 1.35), Vector2(3.0, 3.0),
	Vector2(1.05, 1.05), Vector2(0.75, 1.05), Vector2(0.75, 4.0),
	Vector2(2.6, 2.6), Vector2(2.2, 1.2)]

# Paleta tirada da folha: capim oliva, arbusto verde medio com
# topo claro e flores amarelas/rosas, folhas largas vivas.
const CAPIM := Color(0.68, 0.73, 0.40)
const CAPIM_CLARO := Color(0.80, 0.84, 0.50)
const CAPIM_ESCURO := Color(0.56, 0.63, 0.35)
const ARBUSTO := Color(0.62, 0.76, 0.47)
const ARBUSTO_CLARO := Color(0.74, 0.86, 0.55)
const ARBUSTO_ESCURO := Color(0.50, 0.66, 0.40)
const FLOR_AMARELA := Color(1.06, 0.86, 0.38)
const FLOR_ROSA := Color(1.03, 0.68, 0.60)
const FLOR_CENTRO := Color(0.88, 0.52, 0.24)
const FOLHA := Color(0.62, 0.83, 0.47)
const FOLHA_CLARA := Color(0.76, 0.91, 0.56)
const FOLHA_ESCURA := Color(0.51, 0.72, 0.41)
const CAULE := Color(0.42, 0.54, 0.30)

var caixas := [0, 0, 0]
var caixas_longe := [0, 0, 0]
var tris := [0, 0, 0]
var tris_longe := [0, 0, 0]
var nos_desenham := 0
var instancias := [0, 0, 0]

# ---------- construtor de caixas fundidas ----------

class Coletor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var destinos := [0, 0, 0, 0, 0, 0, 0]
	var indices := PackedInt32Array()
	var total := 0
	var topo := 0.0
	var base := 999.0

	func caixa(pos: Vector3, tam: Vector3, cor: Color,
			rot := Vector3.ZERO, destino_forcado := -1) -> void:
		var b := Basis(Vector3.UP, rot.y) \
			* Basis(Vector3.RIGHT, rot.x) \
			* Basis(Vector3.BACK, rot.z)
		var meio := tam * 0.5
		# 6 faces: normal local, 4 cantos locais.
		var faces := [
			[Vector3.RIGHT, [Vector3(1, -1, 1), Vector3(1, -1, -1),
				Vector3(1, 1, -1), Vector3(1, 1, 1)]],
			[Vector3.LEFT, [Vector3(-1, -1, -1), Vector3(-1, -1, 1),
				Vector3(-1, 1, 1), Vector3(-1, 1, -1)]],
			[Vector3.UP, [Vector3(-1, 1, 1), Vector3(1, 1, 1),
				Vector3(1, 1, -1), Vector3(-1, 1, -1)]],
			[Vector3.DOWN, [Vector3(-1, -1, -1), Vector3(1, -1, -1),
				Vector3(1, -1, 1), Vector3(-1, -1, 1)]],
			[Vector3.BACK, [Vector3(-1, -1, 1), Vector3(1, -1, 1),
				Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
			[Vector3.FORWARD, [Vector3(1, -1, -1), Vector3(-1, -1, -1),
				Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
		]
		var destino_base := destino_forcado
		if destino_base < 0:
			if cor in [CAPIM, CAPIM_CLARO, CAPIM_ESCURO]:
				destino_base = 0
			elif cor in [ARBUSTO, ARBUSTO_CLARO, ARBUSTO_ESCURO]:
				destino_base = 2
			elif cor in [FOLHA, FOLHA_CLARA, FOLHA_ESCURA]:
				destino_base = 3
			elif cor in [FLOR_AMARELA, FLOR_ROSA, FLOR_CENTRO]:
				destino_base = 5
			elif cor == CAULE:
				destino_base = 6
			else:
				destino_base = 2
		for fi in faces.size():
			var f: Array = faces[fi]
			var n: Vector3 = b * f[0]
			var destino := destino_base
			if destino_base == 0 and fi in [2, 3]:
				destino = 1
			elif destino_base == 3 and fi != 2:
				destino = 4
			destinos[destino] += 1
			var dims := Vector2(tam.z, tam.y)
			if fi in [2, 3]:
				dims = Vector2(tam.x, tam.z)
			elif fi in [4, 5]:
				dims = Vector2(tam.x, tam.y)
			var inicio := verts.size()
			for c in f[1]:
				var local := Vector3(c.x * meio.x, c.y * meio.y,
					c.z * meio.z)
				var v := pos + b * local
				verts.append(v)
				normais.append(n)
				cores.append(cor)
				var uv01 := Vector2((c.x + 1.0) * 0.5,
					(c.y + 1.0) * 0.5)
				if fi in [0, 1]:
					uv01 = Vector2((c.z + 1.0) * 0.5,
						(c.y + 1.0) * 0.5)
				elif fi in [2, 3]:
					uv01 = Vector2((c.x + 1.0) * 0.5,
						(c.z + 1.0) * 0.5)
				uvs.append(uv01 * dims * ESCALA_UV[destino])
				uv2s.append(Vector2(float(destino), float(fi)))
				topo = maxf(topo, v.y)
				base = minf(base, v.y)
			indices.append_array(PackedInt32Array(
				[inicio, inicio + 1, inicio + 2,
				inicio, inicio + 2, inicio + 3]))
		total += 1

	func normalizar(alvo: float) -> void:
		var escala := alvo / maxf(topo - base, 0.001)
		for i in verts.size():
			var v := verts[i]
			v.y = (v.y - base) * escala
			verts[i] = v
		topo = alvo
		base = 0.0

	func malha() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		arrays[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m

# ---------- as tres plantas (origem no solo) ----------

static func _capim(longe := false) -> Coletor:
	var c := Coletor.new()
	# Touceira baixa escura de onde nascem as laminas.
	c.caixa(Vector3(0, 0.07, 0), Vector3(0.52, 0.14, 0.52),
		CAPIM_ESCURO, Vector3(0, 0.3, 0))
	c.caixa(Vector3(0, 0.10, 0), Vector3(0.40, 0.16, 0.40),
		CAPIM, Vector3(0, -0.2, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 415142
	var laminas := 8 if longe else 14
	for i in laminas:
		var ang := TAU * float(i) / float(laminas) \
			+ rng.randf_range(-0.30, 0.30)
		var raio := rng.randf_range(0.03, 0.38)
		var px := cos(ang) * raio
		var pz := sin(ang) * raio
		var altura := rng.randf_range(0.78, 1.08)
		if i == 0:
			altura = 1.10
		elif i % 4 == 2:
			altura = rng.randf_range(0.58, 0.76)
		var incl := rng.randf_range(0.05, 0.20)
		# Lamina estreita em trechos escalonados: cada trecho
		# afina e desloca para fora, ponta em degrau como a
		# folha, em vez de um bloco largo unico.
		var trechos := 2 if longe else 3
		var fracoes := [0.45, 0.78, 1.0]
		var larguras := [0.17, 0.13, 0.085]
		var cores := [CAPIM_ESCURO, CAPIM, CAPIM_CLARO]
		var y0 := 0.0
		for t in trechos:
			var y1: float = altura * fracoes[t]
			var desvio := float(t) * 0.055
			var lado := 0.025 if t == 1 else -0.015
			c.caixa(Vector3(px + cos(ang) * desvio
					- sin(ang) * lado, (y0 + y1) * 0.5,
					pz + sin(ang) * desvio
					+ cos(ang) * lado),
				Vector3(larguras[t], y1 - y0 + 0.03,
					larguras[t] * 0.78),
				cores[t] if i % 3 != 1 else CAPIM_CLARO,
				Vector3(sin(ang) * incl * (0.4 + 0.35 * t),
					ang, cos(ang) * incl * (0.4 + 0.35 * t)))
			y0 = y1
	return c

static func _arbusto(longe := false) -> Coletor:
	var c := Coletor.new()
	if longe:
		c.caixa(Vector3(0, 0.52, 0), Vector3(1.42, 1.04, 1.42),
			ARBUSTO, Vector3(0, 0.2, 0))
		c.caixa(Vector3(0, 1.24, 0), Vector3(0.98, 0.66, 0.98),
			ARBUSTO_CLARO, Vector3(0, 0.55, 0))
		for i in 4:
			var ang := TAU * float(i) / 4.0 + 0.4
			c.caixa(Vector3(cos(ang) * 0.66, 0.72,
					sin(ang) * 0.66),
				Vector3(0.46, 0.46, 0.46),
				ARBUSTO_CLARO if i % 2 == 0 else ARBUSTO,
				Vector3(0, ang, 0))
			c.caixa(Vector3(cos(ang) * 0.80, 0.95,
					sin(ang) * 0.80),
				Vector3(0.19, 0.19, 0.19),
				FLOR_AMARELA if i % 2 == 0 else FLOR_ROSA)
		return c
	# Nucleo menor em degraus; a silhueta vem dos lobos
	# pequenos e irregulares a volta, como os clusters da
	# folha, em vez de tres blocos grandes lisos.
	c.caixa(Vector3(0, 0.38, 0), Vector3(1.34, 0.76, 1.34),
		ARBUSTO_ESCURO, Vector3(0, 0.05, 0))
	c.caixa(Vector3(0, 0.88, 0), Vector3(1.22, 0.64, 1.22),
		ARBUSTO, Vector3(0, 0.16, 0))
	c.caixa(Vector3(0, 1.28, 0), Vector3(0.94, 0.50, 0.94),
		ARBUSTO_CLARO, Vector3(0, 0.04, 0))
	var lobos := [
		[Vector3(-0.58, 0.48, 0.34), 0.52],
		[Vector3(0.60, 0.58, 0.30), 0.48],
		[Vector3(0.30, 0.42, 0.62), 0.44],
		[Vector3(-0.28, 0.66, 0.60), 0.40],
		[Vector3(0.66, 0.86, -0.18), 0.46],
		[Vector3(-0.66, 0.82, -0.22), 0.50],
		[Vector3(0.18, 0.58, -0.66), 0.44],
		[Vector3(-0.42, 0.40, -0.52), 0.42],
		[Vector3(0.52, 1.08, 0.38), 0.42],
		[Vector3(-0.50, 1.12, 0.30), 0.40],
		[Vector3(0.08, 1.20, 0.52), 0.38],
		[Vector3(-0.16, 1.08, -0.54), 0.42],
		[Vector3(0.44, 1.30, -0.30), 0.38],
		[Vector3(-0.34, 1.36, -0.08), 0.40],
		[Vector3(0.02, 1.42, 0.14), 0.36],
		[Vector3(0.70, 0.34, -0.44), 0.40],
	]
	for i in lobos.size():
		var pos: Vector3 = lobos[i][0]
		var tam: float = lobos[i][1]
		var cor := ARBUSTO
		if pos.y > 1.05:
			cor = ARBUSTO_CLARO
		elif i % 3 == 2:
			cor = ARBUSTO_ESCURO
		c.caixa(pos, Vector3(tam, tam * 0.92, tam), cor,
			Vector3(0, float(i) * 0.37, 0))
	# Brotos finos na base, como os tufinhos da folha.
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.7
		c.caixa(Vector3(cos(ang) * 0.78, 0.14,
				sin(ang) * 0.78),
			Vector3(0.09, 0.28, 0.09), ARBUSTO_CLARO,
			Vector3(sin(ang) * 0.18, ang, cos(ang) * 0.18))
	# Flores cubo amarelas e rosas encaixadas nos lobos, com
	# centro virado para fora, como na folha.
	var flores := [
		[Vector3(-0.60, 1.02, 0.58), FLOR_AMARELA],
		[Vector3(0.30, 1.18, 0.60), FLOR_ROSA],
		[Vector3(0.72, 0.80, 0.40), FLOR_AMARELA],
		[Vector3(-0.76, 0.66, 0.28), FLOR_ROSA],
		[Vector3(0.04, 0.74, 0.80), FLOR_AMARELA],
		[Vector3(-0.34, 1.40, 0.40), FLOR_ROSA],
		[Vector3(0.80, 1.08, -0.18), FLOR_AMARELA],
		[Vector3(-0.80, 1.00, -0.26), FLOR_AMARELA],
		[Vector3(0.36, 0.58, -0.76), FLOR_ROSA],
		[Vector3(-0.14, 1.50, -0.06), FLOR_AMARELA],
	]
	for f in flores:
		var p: Vector3 = f[0]
		var fora := Vector3(p.x, 0, p.z).normalized()
		c.caixa(p - fora * 0.035, Vector3(0.28, 0.28, 0.28), f[1],
			Vector3(0, atan2(fora.x, fora.z), 0))
		c.caixa(p + fora * 0.115 + Vector3(0, 0.01, 0),
			Vector3(0.09, 0.09, 0.09), FLOR_CENTRO,
			Vector3(0, atan2(fora.x, fora.z), 0))
	return c

static func _folhas_largas(longe := false) -> Coletor:
	var c := Coletor.new()
	# Caules curtos agrupados no centro.
	var caules := 3 if longe else 5
	for i in caules:
		var ang := TAU * float(i) / float(caules) + 0.5
		c.caixa(Vector3(cos(ang) * 0.15, 0.50, sin(ang) * 0.15),
			Vector3(0.16, 1.00, 0.16), CAULE,
			Vector3(sin(ang) * 0.16, ang, cos(ang) * 0.16))
	# Folhas em leque irregular: angulos, comprimentos e
	# alturas diferentes para nao ler estrela de cima. Cada
	# folha sobe do centro e dobra para fora em segmentos de
	# largura alternada e desvio lateral: borda serrilhada
	# em degraus e curvatura, como a folha.
	var dados := [
		[0.15, 1.50, 1.06, 1.0],
		[1.05, 1.28, 0.88, 0.8],
		[1.85, 1.58, 0.98, 0.9],
		[2.85, 1.18, 1.14, 1.1],
		[3.70, 1.52, 0.84, 0.75],
		[4.65, 1.30, 1.02, 0.95],
		[5.55, 1.42, 0.92, 0.85],
	]
	var folhas := 5 if longe else dados.size()
	for i in folhas:
		var ang: float = dados[i][0]
		var comp: float = dados[i][1]
		var base_y: float = dados[i][2]
		var forca: float = dados[i][3]
		var dir := Vector3(cos(ang), 0, sin(ang))
		var lado := Vector3(-sin(ang), 0, cos(ang))
		var cor := FOLHA_CLARA if i % 3 == 0 else FOLHA
		var trechos := 2 if longe else 4
		var centros := [0.16, 0.42, 0.68, 0.90]
		var larguras := [0.28, 0.48, 0.39, 0.21]
		var alturas := [0.10, 0.34, 0.42, 0.20]
		var inclinacoes := [0.82, 0.50, 0.08, -0.58]
		var desvios := [-0.03, 0.055, -0.055, 0.02]
		for t in trechos:
			var idx := t if not longe else t * 2 + 1
			var centro: Vector3 = dir * (comp * centros[idx]) \
				+ lado * desvios[idx] \
				+ Vector3(0, base_y
					+ alturas[idx] * forca, 0)
			var cor_t := cor
			if t == trechos - 1 and i % 3 != 0:
				cor_t = FOLHA_ESCURA
			c.caixa(centro,
				Vector3(comp * 0.32, 0.07, larguras[idx]),
				cor_t,
				Vector3(0, -ang, inclinacoes[idx] * forca))
			# Nervura geometrica sobre o trecho mais largo.
			if idx == 1 or (idx == 2 and i % 2 == 0):
				c.caixa(centro + Vector3(0, 0.05, 0),
					Vector3(comp * 0.30, 0.035, 0.08),
					FOLHA_CLARA,
					Vector3(0, -ang,
						inclinacoes[idx] * forca), 4)
	return c

static func coletor(tipo: int, longe := false) -> Coletor:
	match tipo:
		0: return _capim(longe)
		1: return _arbusto(longe)
		_: return _folhas_largas(longe)


# ---------- atlas pixel proprio (nao extraido da folha) ----------

static func _hash2(x: int, y: int, semente: int) -> float:
	var n := (x * 374761393 + y * 668265263
		+ semente * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n & 1023) / 1023.0

static func _pixel_atlas(destino: int, x: int, y: int) -> Color:
	var v := 0.92
	var tom := Color(0.94, 1.0, 0.90)
	match destino:
		0: # capim: faixas verticais, segmentos e gradiente.
			var faixa: float = [0.82, 0.98, 1.04, 0.90][(x / 12) % 4]
			v = faixa * lerpf(0.84, 1.07, float(y) / 63.0)
			if _hash2(x / 8, y / 8, 11) > 0.86:
				v *= 1.10
			tom = Color(0.98, 1.0, 0.86)
		1: # topo do capim: xadrez claro.
			v = 0.92 if (x / 12 + y / 12) % 2 == 0 else 1.04
			if abs(x - 32) < 3 or abs(y - 32) < 3:
				v *= 0.82
		2: # arbusto: clusters de folhas com costuras escuras.
			var bloco := _hash2(x / 16, y / 16, 23)
			v = lerpf(0.78, 1.06, bloco)
			if x % 16 < 5 and y % 16 < 5:
				v *= 1.08
			elif x % 16 > 11 and y % 16 > 11:
				v *= 0.90
			if _hash2(x / 3, y / 3, 29) > 0.90:
				v *= 1.08
			elif _hash2(x / 3, y / 3, 31) > 0.92:
				v *= 0.84
		3: # folha larga: nervura central, veios e segmentos.
			v = 0.98 if (x / 12) % 2 == 0 else 1.01
			if (x + abs(y - 32)) % 32 < 2:
				v *= 0.93
			if abs(y - 32) <= 3:
				v = 0.78
			elif abs(y - 32) <= 5:
				v *= 0.88
			if y < 3 or y > 60:
				v *= 0.84
			if x > 58:
				v *= 0.90
			tom = Color(0.90, 1.0, 0.88)
		4: # borda da folha/caule fino: listras longitudinais.
			v = [0.80, 0.98, 0.88, 1.02][(y / 10) % 4]
			if x % 12 == 0:
				v *= 0.82
		5: # flor: petalas em blocos e centro escuro.
			var d := Vector2(x - 32, y - 32).length()
			v = 1.0 if (x / 8 + y / 8) % 2 == 0 else 1.06
			if d < 8.0:
				v = 0.82
			elif d < 12.0:
				v *= 0.82
			if x < 4 or x > 59 or y < 4 or y > 59:
				v *= 0.92
			tom = Color(1.0, 0.96, 0.88)
		6: # caule: faixas verticais.
			v = [0.78, 0.96, 0.86, 1.02][(x / 10) % 4]
			if y % 18 < 2:
				v *= 0.84
	return Color(v * tom.r, v * tom.g, v * tom.b)

static func atlas_textura() -> ImageTexture:
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for destino in 7:
		var ox := (destino % 4) * 64
		var oy := (destino / 4) * 64
		for y in 64:
			for x in 64:
				img.set_pixel(ox + x, oy + y,
					_pixel_atlas(destino, x, y))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ---------- montagem MultiMesh + LOD ----------

func _material(tipo: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/plantas_vento.gdshader")
	m.set_shader_parameter("wind_strength", VENTO[tipo])
	m.set_shader_parameter("altura", ALTURAS[tipo])
	m.set_shader_parameter("base_y", 0.0)
	m.set_shader_parameter("tipo", tipo)
	m.set_shader_parameter("atlas", atlas_textura())
	return m

## distribuicao: lista de [tipo, posicao Vector3 no chao,
## giro_y, escala]. Uma MultiMesh perto e uma longe por tipo:
## 6 nos que desenham no total, sem colisao.
func montar(distribuicao: Array) -> void:
	for tipo in 3:
		var itens: Array = distribuicao.filter(
			func(d): return d[0] == tipo)
		instancias[tipo] = itens.size()
		if itens.is_empty():
			continue
		# Sem troca de LOD por distancia: o MultiMesh global
		# mede a distancia pelo conjunto inteiro, nao por
		# planta, e a malha longe fragmentava as folhas na
		# camara do jogo. Com 12 plantas, a malha perto e
		# barata e fica sempre; a longe continua auditavel
		# em coletor(tipo, true) para uso futuro por zonas.
		var col_longe := coletor(tipo, true)
		caixas_longe[tipo] = col_longe.total
		tris_longe[tipo] = col_longe.total * 12
		for longe in [false]:
			var col := coletor(tipo, longe)
			caixas[tipo] = col.total
			tris[tipo] = col.total * 12
			col.normalizar(ALTURAS[tipo])
			var mesh := col.malha()
			mesh.surface_set_material(0, _material(tipo))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = itens.size()
			var limites := AABB()
			for i in itens.size():
				var d: Array = itens[i]
				var pos: Vector3 = d[1]
				var escala: float = d[3]
				var var_x := 0.94 + 0.04 * float(i % 4)
				var var_y := 0.95 + 0.05 * float((i + tipo) % 3)
				var basis := Basis(Vector3.UP, d[2]) \
					* Basis.from_scale(Vector3(
						escala * var_x, escala * var_y,
						escala * (2.0 - var_x)))
				mm.set_instance_transform(i,
					Transform3D(basis, pos))
				var tom := 0.94 + 0.04 * float(i % 3)
				mm.set_instance_color(i, Color(
					tom * (1.0 + 0.025 * float(i % 2)), tom,
					tom * (0.97 + 0.02 * float((i + 1) % 3))))
				limites = limites.merge(AABB(
					pos - Vector3(1.6, 0, 1.6),
					Vector3(3.2, 2.2, 3.2)))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Plantas%d%s" % [tipo,
				"Longe" if longe else "Perto"]
			mmi.multimesh = mm
			mmi.custom_aabb = limites
			mmi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mmi)
			nos_desenham += 1

## Monta as 12 plantas aprovadas nos pontos de DIST, com
## giro e escala deterministicos (mesma semente da previa
## aprovada) e base pousada na altura do terreno.
func montar_aprovadas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var lista: Array = []
	for d in DIST:
		var x: float = d[1]
		var z: float = d[2]
		lista.append([d[0],
			Vector3(x, Terreno.altura(x, z) + 0.01, z),
			rng.randf_range(0.0, TAU),
			rng.randf_range(0.88, 1.12)])
	montar(lista)
