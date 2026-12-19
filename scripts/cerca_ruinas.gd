extends RefCounted
## Cerca viva B (rosetas, topo podado) com texturas da folha
## ZIP v2 do Marcelo, como contorno das ruinas (2026-12-19).
## Fluxo: stack ArrayMesh em teste separado, revisao de
## qualidade feita nas previas (critico cego B ZIP2 8,64);
## Marcelo ordenou colocar como contorno das ruinas.
## Segmento nominal 3,20x1,22x1,28 m, 2.472 tris perto,
## LOD longe sem rosetas. Coordenadas locais do
## livro_templo.gd (chao y=1,0). Vaos obrigatorios:
## entrada sul x 45,6..49,6, rampa leste/Lua z>2,1 e
## acesso leste ao espelho Estrela z -6,1..-1,1. Topo
## local ~2,39 m, abaixo do feixe (y=2,75).

const L := 3.20
const H := 1.22
const D := 1.28
const AtlasDados := preload("res://scripts/cerca_ruinas_atlas_dados.gd")
const ShaderCerca := preload("res://shaders/cerca_ruinas.gdshader")

# [centro local (chao y=1), rotacao Y]
const SEGMENTOS: Array = [
	# Sul (vao de entrada ao centro, x=47,5)
	[Vector3(40.8, 1.0, 6.95), 0.0], [Vector3(43.98, 1.0, 6.95), 0.0],
	[Vector3(51.2, 1.0, 6.95), 0.0], [Vector3(54.38, 1.0, 6.95), 0.0],
	# Oeste, encostada ao templo/praca
	[Vector3(39.7, 1.0, 5.0), PI * 0.5], [Vector3(39.7, 1.0, 1.82), PI * 0.5],
	[Vector3(39.7, 1.0, -1.36), PI * 0.5], [Vector3(39.7, 1.0, -4.54), PI * 0.5],
	[Vector3(39.7, 1.0, -7.72), PI * 0.5], [Vector3(39.7, 1.0, -10.9), PI * 0.5],
	[Vector3(39.7, 1.0, -14.08), PI * 0.5],
	# Este so no flanco do templo (espelhos/rampa livres)
	[Vector3(54.95, 1.0, -7.72), PI * 0.5],
	[Vector3(54.95, 1.0, -10.9), PI * 0.5],
	[Vector3(54.95, 1.0, -14.08), PI * 0.5],
	# Norte, atras do templo
	[Vector3(42.0, 1.0, -15.15), 0.0], [Vector3(45.18, 1.0, -15.15), 0.0],
	[Vector3(48.36, 1.0, -15.15), 0.0], [Vector3(51.54, 1.0, -15.15), 0.0],
]

static var _cache := {}

static func material() -> ShaderMaterial:
	if _cache.has("material"):
		return _cache["material"]
	var m := ShaderMaterial.new()
	m.shader = ShaderCerca
	m.set_shader_parameter("atlas", AtlasDados.textura())
	m.set_shader_parameter("wind_amplitude", 0.018)
	m.set_shader_parameter("rim_forca", 0.10)
	_cache["material"] = m
	return m

static func dados(lod: bool) -> Dictionary:
	var chave := "lod" if lod else "perto"
	if not _cache.has(chave):
		_cache[chave] = _gerar_segmento(1, 421400, 1 if lod else 0)
	return _cache[chave]

static func construir(pai: Node3D) -> Array:
	var perto: Dictionary = dados(false)
	var longe: Dictionary = dados(true)
	var mat := material()
	for i in SEGMENTOS.size():
		var pos: Vector3 = SEGMENTOS[i][0]
		var giro: float = SEGMENTOS[i][1]
		for par in [[perto, false], [longe, true]]:
			var mi := MeshInstance3D.new()
			mi.name = "CercaRuinas%d%s" % [i + 1, "LOD" if par[1] else ""]
			mi.mesh = par[0]["mesh"]
			mi.material_override = mat
			mi.position = pos
			mi.rotation.y = giro + (PI if i % 2 else 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if par[1]:
				mi.visibility_range_begin = 28.5
				mi.visibility_range_begin_margin = 0.0
				mi.visibility_range_end = 46.0
				mi.visibility_range_end_margin = 0.0
			else:
				mi.visibility_range_end = 28.5
				mi.visibility_range_end_margin = 0.0
			mi.visibility_range_fade_mode = \
				GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			pai.add_child(mi)
	return SEGMENTOS

static func metricas() -> Dictionary:
	var p: Dictionary = dados(false)
	var l: Dictionary = dados(true)
	return {"segmentos": SEGMENTOS.size(),
		"tris_perto_segmento": p["tris"], "tris_lod_segmento": l["tris"],
		"aabb_perto": p["aabb"], "uv_fora_celula": int(p["uv_fora_celula"]) + int(l["uv_fora_celula"]),
		"destinos": p["destinos"]}

class Coletor:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	var tris := 0
	var calotas := 0
	var folhas := 0
	var uv_fora_celula := 0
	var destinos_usados := {}

	static func celula_uv(destino: float, local: Vector2) -> Vector2:
		# Atlas da folha do Marcelo: pitch 576, conteudo 512, margem 32.
		var d := int(destino)
		var col := d % 4
		var linha := d / 4
		var l := Vector2(clampf(local.x, 0.06, 0.94), clampf(local.y, 0.06, 0.94))
		return Vector2(
			(float(col) * 576.0 + 32.0 + l.x * 512.0) / 2304.0,
			(float(linha) * 576.0 + 32.0 + l.y * 512.0) / 1152.0)

	func tri(a: Vector3, b: Vector3, c: Vector3, cor: Color,
			destino: float, vento: float,
			na: Vector3, nb: Vector3, nc: Vector3,
			uv_tri: Array = []) -> void:
		if (b - a).cross(c - a).length() < 0.000001:
			return
		var base := verts.size()
		var pontos := [a, b, c]
		var ns := [na, nb, nc]
		for i in 3:
			var v: Vector3 = pontos[i]
			verts.append(v)
			normais.append(ns[i].normalized())
			cores.append(cor)
			var uv: Vector2 = uv_tri[i] if uv_tri.size() == 3 \
				else celula_uv(destino, Vector2(0.5, 0.5))
			uvs.append(uv)
			var d := int(destino)
			destinos_usados[d] = true
			var col := float(d % 4)
			var linha := float(d / 4)
			if uv.x < (col * 576.0 + 32.0 + 0.05 * 512.0) / 2304.0 \
					or uv.x > (col * 576.0 + 32.0 + 0.95 * 512.0) / 2304.0 \
					or uv.y < (linha * 576.0 + 32.0 + 0.05 * 512.0) / 1152.0 \
					or uv.y > (linha * 576.0 + 32.0 + 0.95 * 512.0) / 1152.0:
				uv_fora_celula += 1
			uv2s.append(Vector2(destino, vento))
		indices.append_array([base, base + 1, base + 2])
		tris += 1

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
			cor: Color, destino: float, vento: float,
			normal: Vector3) -> void:
		var uva := celula_uv(destino, Vector2(0.08, 0.92))
		var uvb := celula_uv(destino, Vector2(0.92, 0.92))
		var uvc := celula_uv(destino, Vector2(0.92, 0.08))
		var uvd := celula_uv(destino, Vector2(0.08, 0.08))
		tri(a, b, c, cor, destino, vento, normal, normal, normal, [uva, uvb, uvc])
		tri(a, c, d, cor, destino, vento, normal, normal, normal, [uva, uvc, uvd])

	func caixa(centro: Vector3, tam: Vector3) -> void:
		var m := tam * 0.5
		var p := [
			centro + Vector3(-m.x, -m.y, -m.z),
			centro + Vector3(m.x, -m.y, -m.z),
			centro + Vector3(m.x, -m.y, m.z),
			centro + Vector3(-m.x, -m.y, m.z),
			centro + Vector3(-m.x, m.y, -m.z),
			centro + Vector3(m.x, m.y, -m.z),
			centro + Vector3(m.x, m.y, m.z),
			centro + Vector3(-m.x, m.y, m.z),
		]
		var topo := Color(0.96, 0.98, 0.96, 0.80)
		var frente := Color(0.92, 0.96, 0.92, 0.68)
		var lado := Color(0.86, 0.94, 0.96, 0.62)
		quad(p[4], p[5], p[6], p[7], topo, 0.0, 0.0, Vector3.UP)
		quad(p[3], p[2], p[6], p[7], frente, 1.0, 0.0, Vector3.BACK)
		quad(p[1], p[0], p[4], p[5], frente, 1.0, 0.0, Vector3.FORWARD)
		quad(p[2], p[1], p[5], p[6], lado, 2.0, 0.0, Vector3.RIGHT)
		quad(p[0], p[3], p[7], p[4], lado, 2.0, 0.0, Vector3.LEFT)
		quad(p[1], p[2], p[3], p[0], lado, 3.0, 0.0, Vector3.DOWN)

	# Folhas planas sobrepostas (escamas), sem domo: cada folha e um losango
	# apontado com dobra leve na nervura, normal constante por folha (sem
	# gradiente esferico) e AO linear base->ponta (sem aneis concentricos).
	# 5 folhas x 4 tris = 20; LOD 4 folhas = 16.
	func calota(centro: Vector3, eixo_u: Vector3, eixo_v: Vector3,
			normal: Vector3, ru: float, rv: float, altura: float,
			cor: Color, destino: float, vento: float,
			rng: RandomNumberGenerator, lados := 7) -> void:
		calotas += 1
		var n_folhas := 5 if lados >= 7 else 4
		var giro := rng.randf_range(0.0, TAU)
		for f in n_folhas:
			folhas += 1
			# Centro desencontrado dentro da elipse: quebra a grade regular.
			var ang_c := giro + TAU * float(f) / float(n_folhas) + rng.randf_range(-0.35, 0.35)
			var dist := rng.randf_range(0.05, 0.42)
			var c_local := Vector2(cos(ang_c) * ru * dist, sin(ang_c) * rv * dist)
			# Direcao da folha: leque para fora + giro livre.
			var ang := ang_c + rng.randf_range(-0.45, 0.45)
			var dir := Vector2(cos(ang), sin(ang))
			var perp := Vector2(-dir.y, dir.x)
			var comp := rng.randf_range(0.44, 0.60) * (ru / 0.27)
			var larg := comp * rng.randf_range(0.48, 0.60)
			var base2 := c_local - dir * comp * 0.42
			var ponta2 := c_local + dir * comp * 0.58
			var esq2 := c_local + perp * larg + dir * comp * 0.05
			var dir2 := c_local - perp * larg + dir * comp * 0.05
			# Camadas: folhas mais externas um pouco a frente, como escamas.
			var camada := 0.012 + 0.010 * float(f) + rng.randf_range(0.0, 0.012)
			var inclina := rng.randf_range(0.015, 0.07)
			var ponto := func(p2: Vector2, levanta: float) -> Vector3:
				var q := Vector2(p2.x / (ru * 1.04), p2.y / (rv * 1.04))
				if q.length() > 1.0:
					p2 = p2 / q.length()
				return centro + eixo_u * p2.x + eixo_v * p2.y + normal * (camada + levanta)
			var base: Vector3 = ponto.call(base2, 0.0)
			var ponta: Vector3 = ponto.call(ponta2, inclina * comp * 0.55)
			var esq: Vector3 = ponto.call(esq2, inclina * comp * 0.18)
			var dirp: Vector3 = ponto.call(dir2, inclina * comp * 0.18)
			var meio: Vector3 = ponto.call(c_local + dir * comp * 0.04, 0.018 + inclina * comp * 0.22)
			# Normal constante da folha: luz plana, sem leitura de bola.
			var tangente := eixo_u * dir.x + eixo_v * dir.y
			var n := (normal + tangente * inclina * 0.7).normalized()
			# UV: janela propria na celula do destino, orientada com a folha.
			var uv_c := Vector2(rng.randf_range(0.36, 0.64), rng.randf_range(0.36, 0.64))
			var uv_ang := rng.randf_range(0.0, TAU)
			var uv_dir := Vector2(cos(uv_ang), sin(uv_ang))
			var uv_perp := Vector2(-uv_dir.y, uv_dir.x)
			var uv_base := celula_uv(destino, uv_c - uv_dir * 0.22)
			var uv_ponta := celula_uv(destino, uv_c + uv_dir * 0.22)
			var uv_esq := celula_uv(destino, uv_c + uv_perp * 0.15)
			var uv_dirp := celula_uv(destino, uv_c - uv_perp * 0.15)
			var uv_meio := celula_uv(destino, uv_c)
			var cor_base := cor
			cor_base.a *= 0.82
			var cor_lado := cor
			cor_lado.a *= 0.95
			tri(base, esq, meio, cor_base, destino, vento * 0.55, n, n, n,
				[uv_base, uv_esq, uv_meio])
			tri(esq, ponta, meio, cor_lado, destino, vento, n, n, n,
				[uv_esq, uv_ponta, uv_meio])
			tri(base, meio, dirp, cor_base, destino, vento * 0.55, n, n, n,
				[uv_base, uv_meio, uv_dirp])
			tri(meio, ponta, dirp, cor, destino, vento, n, n, n,
				[uv_meio, uv_ponta, uv_dirp])

	func folha_larga(centro: Vector3, direcao: Vector3, largura: float,
			comprimento: float, cor: Color, rng: RandomNumberGenerator) -> void:
		folhas += 1
		var lado := Vector3.UP.cross(direcao).normalized()
		if lado.length() < 0.1:
			lado = Vector3.RIGHT
		var base := centro - direcao * comprimento * 0.42
		# Topo podado: ponta deitada sobre a cerca, sem levantar espinho.
		var ponta := centro + direcao * comprimento * 0.58 \
			+ Vector3.UP * rng.randf_range(-0.012, 0.004)
		var esquerda := centro + lado * largura \
			+ Vector3.UP * rng.randf_range(-0.016, 0.002)
		var direita := centro - lado * largura \
			+ Vector3.UP * rng.randf_range(-0.016, 0.002)
		var meio := centro + Vector3.UP * 0.010
		var n := (ponta - base).cross(esquerda - base).normalized()
		if n.y < 0.0:
			n = -n
		var uv_base := celula_uv(4.0, Vector2(0.5, 0.94))
		var uv_esq := celula_uv(4.0, Vector2(0.07, 0.48))
		var uv_ponta := celula_uv(4.0, Vector2(0.5, 0.06))
		var uv_dir := celula_uv(4.0, Vector2(0.93, 0.48))
		var uv_meio := celula_uv(4.0, Vector2(0.5, 0.48))
		var cor_sombra := cor
		cor_sombra.a *= 0.82
		tri(base, esquerda, meio, cor_sombra, 4.0, 1.0, n, n, n,
			[uv_base, uv_esq, uv_meio])
		tri(esquerda, ponta, meio, cor, 4.0, 1.0, n, n, n,
			[uv_esq, uv_ponta, uv_meio])
		tri(base, meio, direita, cor_sombra, 4.0, 1.0, n, n, n,
			[uv_base, uv_meio, uv_dir])
		tri(meio, ponta, direita, cor, 4.0, 1.0, n, n, n,
			[uv_meio, uv_ponta, uv_dir])

	func malha() -> ArrayMesh:
		var arrays: Array = []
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


static func _variar(cor: Color, rng: RandomNumberGenerator, ao := 1.0) -> Color:
	var v := rng.randf_range(0.90, 1.10)
	var quente := rng.randf_range(-0.018, 0.028)
	return Color(clampf(cor.r * v + quente, 0.0, 1.0),
		clampf(cor.g * v, 0.0, 1.0),
		clampf(cor.b * v - quente * 0.45, 0.0, 1.0), ao)


static func _gerar_segmento(variante: int, semente: int, lod := 0,
		extremidades := true) -> Dictionary:
	var c := Coletor.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	c.caixa(Vector3(0, H * 0.5, 0), Vector3(L - 0.10, H - 0.04, D - 0.10))
	var topo := Color(1.0, 1.0, 0.98)
	var frente := Color(0.94, 0.98, 0.94)
	var lado := Color(0.88, 0.95, 0.97)
	var lados := 7 if lod == 0 else 5
	var passo := 0.40 if lod == 0 else 0.48
	var escala := 1.0
	if variante == 1:
		escala = 0.94
	elif variante == 2:
		escala = 0.98

	# Topo quase plano, tres fileiras desencontradas.
	var fileiras_z := [-0.42, 0.0, 0.42]
	for fi in fileiras_z.size():
		var x := -1.40 + (0.10 if fi % 2 else -0.04)
		while x <= 1.42:
			var vento := 0.72 + 0.28 * absf(fileiras_z[fi]) / 0.42
			c.calota(Vector3(x + rng.randf_range(-0.025, 0.025), H - 0.015,
					fileiras_z[fi] + rng.randf_range(-0.025, 0.025)),
				Vector3.RIGHT, Vector3.BACK, Vector3.UP,
				0.275 * escala * (1.14 if lod else 1.0), 0.275 * escala * (1.14 if lod else 1.0), 0.17,
				_variar(topo, rng, 1.0), 0.0, vento, rng, lados)
			x += passo
	# Frente e tras. Variante 2 alonga na vertical (fibra), sem misturar motivos.
	var alturas := [0.30, 0.68, 1.03] if lod == 0 else [0.42, 0.94]
	for sinal in [1.0, -1.0]:
		for hi in alturas.size():
			var yy: float = alturas[hi]
			var x := -1.40 + fposmod(yy * 1.31 + sinal, 0.22)
			while x <= 1.42:
				var ao := lerpf(0.58, 0.96, yy / H)
				var cor := frente.lerp(topo, clampf((yy - 0.72) * 0.75, 0.0, 0.42))
				if sinal < 0.0:
					cor = cor.lerp(lado, 0.28)
					ao *= 0.88
				var ru := 0.27 * escala
				var rv := 0.25 * escala
				if variante == 2:
					ru *= 0.62
					rv *= 1.45
				if lod:
					ru *= 1.14
					rv *= 1.14
				c.calota(Vector3(x, yy + rng.randf_range(-0.02, 0.02),
						sinal * (D * 0.5 - 0.015)),
					Vector3.RIGHT, Vector3.UP, Vector3(0, 0, sinal),
					ru, rv, 0.15, _variar(cor, rng, ao),
					5.0 if variante == 2 else 1.0,
					lerpf(0.35, 0.90, yy / H), rng, lados)
				x += passo
	# Arestas superiores: quebram a caixa sem virar domo.
	for sinal in [1.0, -1.0]:
		var x := -1.40
		while x <= 1.42:
			var normal := Vector3(0, 0.72, sinal * 0.70).normalized()
			c.calota(Vector3(x, H - 0.015, sinal * 0.56),
				Vector3.RIGHT, Vector3(0, 0.70, -sinal * 0.72).normalized(),
				normal, 0.26 * escala, 0.23 * escala, 0.14,
				_variar(topo.lerp(frente, 0.22), rng, 0.97), 0.0, 0.95,
				rng, lados)
			x += 0.40 if lod else passo
	if extremidades:
		# Extremidades frias e escuras, tambem nas duas pontas para juncao/rotacao.
		for sinal in [1.0, -1.0]:
			for yy in alturas:
				for zz in ([-0.40, 0.0, 0.40] if lod == 0 else [-0.34, 0.34]):
					var ao := lerpf(0.54, 0.88, yy / H)
					c.calota(Vector3(sinal * (L * 0.5 - 0.015), yy, zz),
						Vector3.BACK, Vector3.UP, Vector3(sinal, 0, 0),
						0.25 * escala, 0.25 * escala, 0.13,
						_variar(lado.lerp(frente, yy * 0.16), rng, ao), 2.0,
						lerpf(0.30, 0.78, yy / H), rng, lados)
		# Cantos verticais.
		for sx in [1.0, -1.0]:
			for sz in [1.0, -1.0]:
				for yy in alturas:
					var normal := Vector3(sx * 0.72, 0.18, sz * 0.72).normalized()
					c.calota(Vector3(sx * (L * 0.5 - 0.04), yy, sz * (D * 0.5 - 0.04)),
						Vector3(-sz, 0, sx).normalized(), Vector3.UP, normal,
						0.22 * escala, 0.24 * escala, 0.12,
						_variar(lado.lerp(frente, 0.30), rng, 0.78), 2.0, 0.72,
						rng, lados)
	if variante == 1 and lod == 0:
		# Rosetas/folhas largas so no topo; LOD longe as remove.
		var clara := Color(0.88, 0.94, 0.88)
		var media := Color(0.78, 0.88, 0.80)
		# Rosetas deitadas no topo podado: centros rente a H e folhas
		# horizontais, sem pontas levantadas sobre o modelo do meio.
		for centro in [Vector3(-1.24, H + 0.015, 0.08),
				Vector3(-0.62, H + 0.025, -0.18), Vector3(0.0, H + 0.018, 0.14),
				Vector3(0.62, H + 0.025, -0.14), Vector3(1.24, H + 0.015, 0.06)]:
			for i in 8:
				var ang := TAU * float(i) / 8.0 + rng.randf_range(-0.09, 0.09)
				c.folha_larga(centro + Vector3(cos(ang), 0, sin(ang)) * 0.16,
					Vector3(cos(ang), 0.02, sin(ang)).normalized(),
					0.160, 0.46, _variar(clara if i % 2 == 0 else media, rng, 1.0), rng)
			c.calota(centro + Vector3(0, 0.004, 0), Vector3.RIGHT, Vector3.BACK,
				Vector3.UP, 0.13, 0.13, 0.08, _variar(clara, rng, 1.0),
				7.0, 1.0, rng, 6)
	return {"mesh": c.malha(), "tris": c.tris, "calotas": c.calotas,
		"folhas": c.folhas, "aabb": c.malha().get_aabb(),
		"uv_fora_celula": c.uv_fora_celula,
		"destinos": c.destinos_usados.keys()}


