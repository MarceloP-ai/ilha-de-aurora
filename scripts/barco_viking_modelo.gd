extends RefCounted
## Barco viking de produção (2026-12-16), usado pela
## missão do viking (missao_viking.gd). Classificação (regra de
## modelagem): orgânico/escultural -> script (casco por loft de
## seções, proa de dragão e popa em espiral por caixas ao longo
## de curvas), texturas da folha do Marcelo por destino no atlas
## barco_viking_atlas.png. Escala: casco ~8,6 m, Nino 2,59 m.
## Estágios de reparo: 0 quebrado, 1 casco reparado,
## 2 mastro e vela reparados, 3 completo.

const ATLAS := "res://materiais/texturas/barco_viking_atlas.png"
# Células 4x2 do atlas, destino -> Vector2i(coluna, linha).
const DESTINOS := {
	"casco": Vector2i(0, 0), "entalhe": Vector2i(1, 0),
	"vela": Vector2i(2, 0), "corda": Vector2i(3, 0),
	"escudo": Vector2i(0, 1), "remo": Vector2i(1, 1),
	"tabua": Vector2i(2, 1), "areia": Vector2i(3, 1),
}
const COMPRIMENTO := 8.6
const MEIA_LARGURA := 1.55

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.albedo_texture = load(ATLAS)
		_material.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_material.roughness = 0.85
		# Alfa da vela rasgada; restantes destinos são opacos.
		_material.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_material.alpha_scissor_threshold = 0.5
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.vertex_color_use_as_albedo = true
	return _material


class Parte:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var tris_por_destino := {}


static func _pingpong(t: float) -> float:
	var f := fmod(absf(t), 2.0)
	return f if f <= 1.0 else 2.0 - f


static func _uv(destino: String, u: float, v: float) -> Vector2:
	var cel: Vector2i = DESTINOS[destino]
	# Repeticao espelhada dentro da celula: UV em metros pode
	# passar de 1 sem sangrar para o destino vizinho.
	var uu := lerpf(0.02, 0.98, _pingpong(u))
	var vv := lerpf(0.02, 0.98, _pingpong(v))
	return Vector2((float(cel.x) + uu) / 4.0,
		(float(cel.y) + vv) / 2.0)


static func _vert(p: Parte, pos: Vector3, normal: Vector3,
		destino: String, uv: Vector2, tinta: Color) -> void:
	p.verts.append(pos)
	p.normais.append(normal)
	p.uvs.append(_uv(destino, uv.x, uv.y))
	p.cores.append(tinta)


## Quad a-b-c-d em volta do perímetro; normal plana calculada.
static func _quad(p: Parte, a: Vector3, b: Vector3, c: Vector3,
		d: Vector3, destino: String, uv := Rect2(0, 0, 1, 1),
		tinta := Color.WHITE) -> void:
	var normal := (b - a).cross(d - a)
	if normal.length() < 0.000001:
		return
	normal = normal.normalized()
	var base := p.verts.size()
	_vert(p, a, normal, destino,
		Vector2(uv.position.x, uv.position.y + uv.size.y), tinta)
	_vert(p, b, normal, destino,
		Vector2(uv.position.x + uv.size.x,
			uv.position.y + uv.size.y), tinta)
	_vert(p, c, normal, destino,
		Vector2(uv.position.x + uv.size.x, uv.position.y), tinta)
	_vert(p, d, normal, destino, uv.position, tinta)
	p.indices.append_array(PackedInt32Array(
		[base, base + 2, base + 1, base, base + 3, base + 2]))
	p.tris_por_destino[destino] = \
		int(p.tris_por_destino.get(destino, 0)) + 2


static func _tri(p: Parte, a: Vector3, b: Vector3, c: Vector3,
		destino: String, tinta := Color.WHITE) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length() < 0.000001:
		return
	normal = normal.normalized()
	var base := p.verts.size()
	_vert(p, a, normal, destino, Vector2(0.1, 0.9), tinta)
	_vert(p, b, normal, destino, Vector2(0.9, 0.9), tinta)
	_vert(p, c, normal, destino, Vector2(0.5, 0.1), tinta)
	p.indices.append_array(PackedInt32Array(
		[base, base + 2, base + 1]))
	p.tris_por_destino[destino] = \
		int(p.tris_por_destino.get(destino, 0)) + 1


const FACES := [
	[Vector3(0, 0, 1), [Vector3(-1,-1,1), Vector3(-1,1,1),
		Vector3(1,1,1), Vector3(1,-1,1)]],
	[Vector3(0, 0, -1), [Vector3(1,-1,-1), Vector3(1,1,-1),
		Vector3(-1,1,-1), Vector3(-1,-1,-1)]],
	[Vector3(1, 0, 0), [Vector3(1,-1,1), Vector3(1,1,1),
		Vector3(1,1,-1), Vector3(1,-1,-1)]],
	[Vector3(-1, 0, 0), [Vector3(-1,-1,-1), Vector3(-1,1,-1),
		Vector3(-1,1,1), Vector3(-1,-1,1)]],
	[Vector3(0, 1, 0), [Vector3(-1,1,1), Vector3(-1,1,-1),
		Vector3(1,1,-1), Vector3(1,1,1)]],
	[Vector3(0, -1, 0), [Vector3(-1,-1,-1), Vector3(-1,-1,1),
		Vector3(1,-1,1), Vector3(1,-1,-1)]],
]
const UV_CANTOS := [Vector2(0, 1), Vector2(0, 0),
	Vector2(1, 0), Vector2(1, 1)]


static func _caixa(p: Parte, pos: Vector3, tam: Vector3,
		destino: String, rot := Basis.IDENTITY,
		sub := Rect2(0, 0, 1, 1), tinta := Color.WHITE) -> void:
	for f in FACES.size():
		var normal: Vector3 = rot * FACES[f][0]
		var base := p.verts.size()
		# Escala de pixel constante: destinos repetiveis usam
		# UV proporcional ao tamanho da face (~1,35 m por tile).
		var dims := Vector2(tam.x, tam.y)
		if f == 2 or f == 3:
			dims = Vector2(tam.z, tam.y)
		elif f == 4 or f == 5:
			dims = Vector2(tam.x, tam.z)
		var rect := sub
		var tiles := Vector2i.ONE
		if destino in ["casco", "tabua", "corda", "areia"]:
			tiles = Vector2i(
				clampi(int(ceil(dims.x / 1.35)), 1, 4),
				clampi(int(ceil(dims.y / 1.35)), 1, 4))
			var desloc := Vector2(
				fmod(absf(pos.x * 0.37 + pos.z * 0.53
					+ float(f) * 0.29), 0.6),
				fmod(absf(pos.y * 0.41 + float(f) * 0.17), 0.6))
			rect = Rect2(desloc,
				Vector2(dims.x / 1.35 / float(tiles.x),
					dims.y / 1.35 / float(tiles.y)))
		elif destino == "entalhe":
			rect = Rect2(sub.position,
				Vector2(minf(0.96,
					maxf(sub.size.x, dims.x / 1.1)),
					sub.size.y))
		var cantos := []
		for c in 4:
			var sinal: Vector3 = FACES[f][1][c]
			cantos.append(pos + rot * (Vector3(
				sinal.x * tam.x, sinal.y * tam.y,
				sinal.z * tam.z) * 0.5))
		for ty in tiles.y:
			for tx in tiles.x:
				var u0 := float(tx) / float(tiles.x)
				var u1 := float(tx + 1) / float(tiles.x)
				var v0 := float(ty) / float(tiles.y)
				var v1 := float(ty + 1) / float(tiles.y)
				# Cantos na ordem UV_CANTOS: (0,1)(0,0)(1,0)(1,1)
				var pontos := [
					cantos[0].lerp(cantos[3], u0).lerp(
						cantos[1].lerp(cantos[2], u0), 1.0 - v1),
					cantos[0].lerp(cantos[3], u0).lerp(
						cantos[1].lerp(cantos[2], u0), 1.0 - v0),
					cantos[0].lerp(cantos[3], u1).lerp(
						cantos[1].lerp(cantos[2], u1), 1.0 - v0),
					cantos[0].lerp(cantos[3], u1).lerp(
						cantos[1].lerp(cantos[2], u1), 1.0 - v1)]
				var base_t := p.verts.size()
				var uvs_t := [Vector2(0, 1), Vector2(0, 0),
					Vector2(1, 0), Vector2(1, 1)]
				for c in 4:
					var uv: Vector2 = uvs_t[c]
					_vert(p, pontos[c], normal, destino,
						Vector2(rect.position.x
							+ uv.x * rect.size.x,
							rect.position.y
							+ uv.y * rect.size.y), tinta)
				p.indices.append_array(PackedInt32Array(
					[base_t, base_t + 1, base_t + 2,
					base_t, base_t + 2, base_t + 3]))
				p.tris_por_destino[destino] = \
					int(p.tris_por_destino.get(destino, 0)) + 2


## Prisma entre dois pontos (mastro, cordas, remos, vigas).
static func _cilindro(p: Parte, a: Vector3, b: Vector3,
		raio: float, destino: String, seg := 7,
		tinta := Color.WHITE, uv_rep := 1.0) -> void:
	var eixo := (b - a).normalized()
	var ref := Vector3.UP
	if absf(eixo.dot(ref)) > 0.9:
		ref = Vector3.RIGHT
	var u := eixo.cross(ref).normalized()
	var v := eixo.cross(u).normalized()
	var comp := a.distance_to(b)
	var volta := maxf(0.25, TAU * raio / 0.55)
	var aneis := clampi(int(ceil(comp / 0.85)), 1, 8)
	var ao_longo := clampf(comp / 0.85 / float(aneis),
		0.15, 1.0) * uv_rep
	for anel in aneis:
		var pa := a.lerp(b, float(anel) / float(aneis))
		var pb := a.lerp(b, float(anel + 1) / float(aneis))
		for i in seg:
			var t0 := TAU * float(i) / float(seg)
			var t1 := TAU * float(i + 1) / float(seg)
			var d0 := u * cos(t0) + v * sin(t0)
			var d1 := u * cos(t1) + v * sin(t1)
			_quad(p, pa + d0 * raio, pa + d1 * raio,
				pb + d1 * raio, pb + d0 * raio, destino,
				Rect2(fmod(volta * float(i) / float(seg), 0.9),
					fmod(float(anel) * 0.37, 0.6),
					minf(0.9, volta / float(seg)),
					minf(0.9, ao_longo)), tinta)
	# Tampas em leque com UV radial (sem catavento).
	for i in seg:
		var t0 := TAU * float(i) / float(seg)
		var t1 := TAU * float(i + 1) / float(seg)
		var d0 := u * cos(t0) + v * sin(t0)
		var d1 := u * cos(t1) + v * sin(t1)
		for ponta in [[b, eixo], [a, -eixo]]:
			var centro: Vector3 = ponta[0]
			var nrm: Vector3 = ponta[1]
			var base := p.verts.size()
			_vert(p, centro, nrm, destino,
				Vector2(0.5, 0.5), tinta)
			_vert(p, centro + d0 * raio, nrm, destino,
				Vector2(0.5 + 0.42 * cos(t0),
					0.5 - 0.42 * sin(t0)), tinta)
			_vert(p, centro + d1 * raio, nrm, destino,
				Vector2(0.5 + 0.42 * cos(t1),
					0.5 - 0.42 * sin(t1)), tinta)
			if nrm == eixo:
				p.indices.append_array(PackedInt32Array(
					[base, base + 2, base + 1]))
			else:
				p.indices.append_array(PackedInt32Array(
					[base, base + 1, base + 2]))
			p.tris_por_destino[destino] = \
				int(p.tris_por_destino.get(destino, 0)) + 1


## Corda com barriga (catenária simples em segmentos).
static func _corda(p: Parte, a: Vector3, b: Vector3,
		barriga: float, raio := 0.03) -> void:
	var anterior := a
	for i in range(1, 7):
		var t := float(i) / 6.0
		var ponto := a.lerp(b, t)
		ponto.y -= barriga * 4.0 * t * (1.0 - t)
		_cilindro(p, anterior, ponto, raio, "corda", 5,
			Color(0.82, 0.74, 0.60), 0.35)
		anterior = ponto


## Disco (escudo): frente com a célula inteira, costas e aro.
static func _disco(p: Parte, centro: Vector3, eixo_x: Vector3,
		eixo_y: Vector3, raio: float, espessura: float,
		meio := false) -> void:
	var normal := eixo_x.cross(eixo_y).normalized()
	var frente := centro + normal * espessura * 0.5
	var costas := centro - normal * espessura * 0.5
	var seg := 18
	var inicio := 0
	var fim := seg
	if meio:
		inicio = 0
		fim = seg / 2
	for i in range(inicio, fim):
		var t0 := TAU * float(i) / float(seg)
		var t1 := TAU * float(i + 1) / float(seg)
		var d0 := eixo_x * cos(t0) + eixo_y * sin(t0)
		var d1 := eixo_x * cos(t1) + eixo_y * sin(t1)
		# Frente: UV radial sobre a ilustração do escudo.
		var base := p.verts.size()
		var n := normal
		_vert(p, frente, n, "escudo", Vector2(0.5, 0.5),
			Color.WHITE)
		_vert(p, frente + d0 * raio, n, "escudo",
			Vector2(0.5 + 0.47 * cos(t0), 0.5 - 0.47 * sin(t0)),
			Color.WHITE)
		_vert(p, frente + d1 * raio, n, "escudo",
			Vector2(0.5 + 0.47 * cos(t1), 0.5 - 0.47 * sin(t1)),
			Color.WHITE)
		p.indices.append_array(PackedInt32Array(
			[base, base + 2, base + 1]))
		p.tris_por_destino["escudo"] = \
			int(p.tris_por_destino.get("escudo", 0)) + 1
		# Costas com UV radial: tabuas sem catavento.
		var base_c := p.verts.size()
		_vert(p, costas, -normal, "tabua", Vector2(0.5, 0.5),
			Color(0.78, 0.70, 0.58))
		_vert(p, costas + d0 * raio, -normal, "tabua",
			Vector2(0.5 + 0.44 * cos(t0),
				0.5 - 0.44 * sin(t0)),
			Color(0.78, 0.70, 0.58))
		_vert(p, costas + d1 * raio, -normal, "tabua",
			Vector2(0.5 + 0.44 * cos(t1),
				0.5 - 0.44 * sin(t1)),
			Color(0.78, 0.70, 0.58))
		p.indices.append_array(PackedInt32Array(
			[base_c, base_c + 1, base_c + 2]))
		p.tris_por_destino["tabua"] = \
			int(p.tris_por_destino.get("tabua", 0)) + 1
		_quad(p, costas + d0 * raio, costas + d1 * raio,
			frente + d1 * raio, frente + d0 * raio, "casco",
			Rect2(0.3, 0.3, 0.4, 0.2), Color(0.55, 0.5, 0.45))
	# Boss central.
	_cilindro(p, centro, frente + normal * 0.07, raio * 0.24,
		"casco", 10, Color(0.62, 0.64, 0.68), 0.2)


static func _malha(p: Parte) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p.verts
	arr[Mesh.ARRAY_NORMAL] = p.normais
	arr[Mesh.ARRAY_TEX_UV] = p.uvs
	arr[Mesh.ARRAY_COLOR] = p.cores
	arr[Mesh.ARRAY_INDEX] = p.indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malha.surface_set_material(0, material())
	return malha


static func _no_parte(pai: Node3D, nome: String,
		p: Parte) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = _malha(p)
	mi.set_meta("tris_destino", p.tris_por_destino)
	pai.add_child(mi)
	return mi


static func _pivo(pai: Node3D, nome: String,
		pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	return n


# ---------- Casco por loft de seções ----------

static func _meia_largura(x: float) -> float:
	var t := clampf(absf(x) / (COMPRIMENTO * 0.5), 0.0, 1.0)
	return MEIA_LARGURA * sqrt(maxf(0.018, 1.0 - pow(t, 2.6)))


static func _borda_y(x: float) -> float:
	var t := clampf(absf(x) / (COMPRIMENTO * 0.5), 0.0, 1.0)
	return 1.52 + 0.88 * pow(t, 3.0)


static func _quilha_y(x: float) -> float:
	var t := clampf(absf(x) / (COMPRIMENTO * 0.5), 0.0, 1.0)
	return 0.20 + 1.10 * pow(t, 4.0)


const SECCAO_S := [0.0, 0.18, 0.38, 0.58, 0.78, 0.92, 1.0]


static func _ponto_casco(x: float, s: float,
		lado: float) -> Vector3:
	var y := lerpf(_borda_y(x), _quilha_y(x), pow(s, 0.82))
	var z := lado * _meia_largura(x) * pow(cos(s * PI * 0.5), 0.62)
	return Vector3(x, y, z)


static func _u_casco(x: float) -> float:
	# Pingue-pongue na célula: sem costura vertical no casco.
	var f := fmod((x + COMPRIMENTO * 0.5) / 2.7, 2.0)
	return f if f <= 1.0 else 2.0 - f


## Troço de casco entre x0 e x1 (metade ou inteiro).
static func _casco(p: Parte, x0: float, x1: float) -> void:
	var passos := maxi(2, int(round((x1 - x0) / 0.43)))
	for lado in [1.0, -1.0]:
		for i in passos:
			var xa := lerpf(x0, x1, float(i) / float(passos))
			var xb := lerpf(x0, x1, float(i + 1) / float(passos))
			for j in SECCAO_S.size() - 1:
				var s0: float = SECCAO_S[j]
				var s1: float = SECCAO_S[j + 1]
				var uv := Rect2(_u_casco(xa), s0 * 0.96,
					_u_casco(xb) - _u_casco(xa),
					(s1 - s0) * 0.96)
				var a := _ponto_casco(xa, s0, lado)
				var b := _ponto_casco(xb, s0, lado)
				var c := _ponto_casco(xb, s1, lado)
				var d := _ponto_casco(xa, s1, lado)
				var tinta_fora := Color(1.16, 1.10, 1.02)
				if lado > 0.0:
					_quad(p, a, b, c, d, "casco", uv, tinta_fora)
				else:
					_quad(p, b, a, d, c, "casco", uv, tinta_fora)
				# Interior até ao fundo, mais escuro.
				if s1 <= 0.79:
					var ai := a * Vector3(1, 1, 0.90) \
						+ Vector3(0, -0.08, 0)
					var bi := b * Vector3(1, 1, 0.90) \
						+ Vector3(0, -0.08, 0)
					var ci := c * Vector3(1, 1, 0.90) \
						+ Vector3(0, -0.08, 0)
					var di := d * Vector3(1, 1, 0.90) \
						+ Vector3(0, -0.08, 0)
					var tinta := Color(0.92, 0.85, 0.74)
					if lado > 0.0:
						_quad(p, bi, ai, di, ci, "casco", uv, tinta)
					else:
						_quad(p, ai, bi, ci, di, "casco", uv, tinta)
			# Aro da borda (rim) entre fora e dentro.
			var fora_a := _ponto_casco(xa, 0.0, lado)
			var fora_b := _ponto_casco(xb, 0.0, lado)
			var dentro_a := fora_a * Vector3(1, 1, 0.90) \
				+ Vector3(0, -0.08, 0)
			var dentro_b := fora_b * Vector3(1, 1, 0.90) \
				+ Vector3(0, -0.08, 0)
			_quad(p, fora_a, fora_b, dentro_b, dentro_a, "entalhe",
				Rect2(_u_casco(xa), 0.86,
					_u_casco(xb) - _u_casco(xa), 0.12))
	# Quilha: faixa central ao longo do fundo.
	for i in passos:
		var xa := lerpf(x0, x1, float(i) / float(passos))
		var xb := lerpf(x0, x1, float(i + 1) / float(passos))
		_cilindro(p, Vector3(xa, _quilha_y(xa) + 0.02, 0),
			Vector3(xb, _quilha_y(xb) + 0.02, 0), 0.09,
			"entalhe", 6, Color(0.85, 0.76, 0.64), 0.25)


## Remendos de tábua clara sobre a antiga fratura.
static func _remendos(p: Parte) -> void:
	for lado in [1.0, -1.0]:
		for k in 4:
			var s := 0.16 + float(k) * 0.19
			var a := _ponto_casco(-0.55, s, lado) \
				+ Vector3(0, 0, lado * 0.055)
			var b := _ponto_casco(0.95, s, lado) \
				+ Vector3(0, 0, lado * 0.055)
			var c := _ponto_casco(0.95, s + 0.16, lado) \
				+ Vector3(0, 0, lado * 0.055)
			var d := _ponto_casco(-0.55, s + 0.16, lado) \
				+ Vector3(0, 0, lado * 0.055)
			var uv := Rect2(0.04, float(k) * 0.24, 0.92, 0.22)
			var tinta_rem := Color(0.96, 0.90, 0.80)
			if lado > 0.0:
				_quad(p, a, b, c, d, "tabua", uv, tinta_rem)
			else:
				_quad(p, b, a, d, c, "tabua", uv, tinta_rem)


## Pontas partidas e tábuas dentadas numa secção de corte.
static func _fratura(p: Parte, x: float, direcao: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 + int(x * 100.0)
	for lado in [1.0, -1.0]:
		for k in 5:
			var s := 0.08 + float(k) * 0.18
			var base := _ponto_casco(x, s, lado)
			var comp := rng.randf_range(0.22, 0.52)
			var rot := Basis(Vector3(0, 0, 1),
				direcao * rng.randf_range(-0.35, 0.35)) \
				* Basis(Vector3(0, 1, 0),
					lado * rng.randf_range(-0.3, 0.3))
			_caixa(p, base + Vector3(direcao * comp * 0.4,
				rng.randf_range(-0.08, 0.08), 0),
				Vector3(comp, 0.16, 0.07), "tabua", rot,
				Rect2(0, float(k) * 0.18, 1, 0.16),
				Color(0.9, 0.84, 0.74))
	# Secção do interior partido em faixas de tábua, nao
	# um triangulo liso: costelas e pontas de tabua visiveis.
	for k in 3:
		var s0 := float(k) * 0.25
		var s1 := s0 + 0.25
		var a := _ponto_casco(x, s0, 1.0)
		var b := _ponto_casco(x, s0, -1.0)
		var c := _ponto_casco(x, s1, -1.0)
		var d := _ponto_casco(x, s1, 1.0)
		var uv := Rect2(0.0, s0 * 1.2, 0.96, 0.30)
		if direcao > 0.0:
			_quad(p, a, b, c, d, "tabua", uv,
				Color(0.62, 0.54, 0.44))
		else:
			_quad(p, b, a, d, c, "tabua", uv,
				Color(0.62, 0.54, 0.44))
	for lado in [1.0, -1.0]:
		for k in 3:
			var base := _ponto_casco(x, 0.25 + float(k) * 0.28,
				lado)
			_cilindro(p, base + Vector3(0, 0.35, -lado * 0.30),
				base + Vector3(0, -0.35, -lado * 0.05),
				0.055, "tabua", 6, Color(0.80, 0.72, 0.60), 0.3)


# ---------- Proa de dragão e popa em espiral ----------

static func _curva_caixas(p: Parte, pontos: Array,
		espessura: float, destino: String,
		tinta := Color.WHITE) -> void:
	for i in pontos.size() - 1:
		var a: Vector3 = pontos[i]
		var b: Vector3 = pontos[i + 1]
		var meio := (a + b) * 0.5
		var dir := (b - a)
		var comp := dir.length() + espessura * 0.55
		var ang := atan2(dir.y, dir.x)
		var rot := Basis(Vector3(0, 0, 1), ang)
		var esc := 1.0 - 0.35 * float(i) / float(pontos.size())
		_caixa(p, meio, Vector3(comp, espessura * esc,
			espessura * 0.72 * esc), destino, rot,
			Rect2(float(i) * 0.55, 0.74, comp / 1.1, 0.24),
			tinta)


static func _proa_dragao(p: Parte) -> void:
	var pescoco := []
	for i in 11:
		var t := float(i) / 10.0
		var x := lerpf(3.90, 4.72, pow(t, 0.72)) \
			+ 0.16 * sin(t * PI)
		var y := lerpf(2.0, 3.55, pow(t, 1.3))
		pescoco.append(Vector3(x, y, 0))
	_curva_caixas(p, pescoco, 0.44, "entalhe",
		Color(0.94, 0.86, 0.72))
	# Crista de barbatanas no pescoço, inclinadas para trás.
	for i in range(1, 10):
		var ponto: Vector3 = pescoco[i]
		var alt := 0.34 - 0.012 * float(i)
		_caixa(p, ponto + Vector3(-0.20, 0.20, 0),
			Vector3(0.16, alt, 0.07), "entalhe",
			Basis(Vector3(0, 0, 1), 0.85),
			Rect2(0.3, 0.74, 0.4, 0.24),
			Color(0.98, 0.90, 0.76))
	# Cabeça de dragão: crânio alto, focinho afilado e
	# levantado em dois troços, mandíbula aberta, sobrancelhas.
	var cab := Vector3(4.82, 3.62, 0)
	_caixa(p, cab, Vector3(0.58, 0.56, 0.44), "entalhe",
		Basis(Vector3(0, 0, 1), 0.10),
		Rect2(0.05, 0.30, 0.9, 0.55))
	_caixa(p, cab + Vector3(0.42, 0.02, 0),
		Vector3(0.52, 0.34, 0.34), "entalhe",
		Basis(Vector3(0, 0, 1), 0.16),
		Rect2(0.1, 0.40, 0.85, 0.42))
	_caixa(p, cab + Vector3(0.78, 0.14, 0),
		Vector3(0.42, 0.24, 0.28), "entalhe",
		Basis(Vector3(0, 0, 1), 0.30),
		Rect2(0.1, 0.48, 0.85, 0.36))
	# Narinas salientes na ponta do focinho.
	for lado in [1.0, -1.0]:
		_caixa(p, cab + Vector3(0.94, 0.26, lado * 0.09),
			Vector3(0.16, 0.13, 0.13), "entalhe",
			Basis(Vector3(0, 0, 1), 0.3),
			Rect2(0.4, 0.74, 0.3, 0.24),
			Color(0.98, 0.90, 0.76))
		# Sobrancelha saliente sobre o olho.
		_caixa(p, cab + Vector3(0.20, 0.24, lado * 0.20),
			Vector3(0.34, 0.11, 0.14), "entalhe",
			Basis(Vector3(0, 0, 1), -0.25),
			Rect2(0.3, 0.74, 0.5, 0.24),
			Color(0.98, 0.90, 0.76))
	_caixa(p, cab + Vector3(0.46, -0.36, 0),
		Vector3(0.72, 0.12, 0.28), "entalhe",
		Basis(Vector3(0, 0, 1), -0.42),
		Rect2(0.1, 0.6, 0.85, 0.35))
	# Língua escura dentro da boca aberta.
	_caixa(p, cab + Vector3(0.52, -0.22, 0),
		Vector3(0.55, 0.06, 0.20), "corda",
		Basis(Vector3(0, 0, 1), -0.30),
		Rect2(0.45, 0.45, 0.1, 0.1), Color(0.55, 0.22, 0.20))
	for lado in [1.0, -1.0]:
		# Olho escuro e narina.
		_caixa(p, cab + Vector3(0.22, 0.10, lado * 0.235),
			Vector3(0.14, 0.14, 0.03), "corda",
			Basis.IDENTITY, Rect2(0.45, 0.45, 0.1, 0.1),
			Color(0.16, 0.12, 0.10))
		# Chifre varrido para trás.
		_cilindro(p, cab + Vector3(-0.16, 0.30, lado * 0.15),
			cab + Vector3(-0.52, 0.40, lado * 0.30), 0.065,
			"tabua", 6, Color(0.82, 0.76, 0.64), 0.2)
		# Dentes superiores.
		for k in 3:
			_caixa(p, cab + Vector3(0.48 + float(k) * 0.20,
				-0.16 + float(k) * 0.05, lado * 0.12),
				Vector3(0.07, 0.17, 0.07),
				"tabua", Basis(Vector3(0, 0, 1), 0.15),
				Rect2(0.45, 0.45, 0.1, 0.1),
				Color(0.96, 0.93, 0.85))


static func _popa_espiral(p: Parte) -> void:
	var pontos := []
	for i in 8:
		var t := float(i) / 7.0
		pontos.append(Vector3(lerpf(-3.90, -4.58, t),
			lerpf(2.0, 3.02, pow(t, 1.25)), 0))
	# Espiral aberta: volta e meia com vazio no meio,
	# troços finos para nao ler como disco.
	var centro := Vector3(-4.58, 3.42, 0)
	for i in range(1, 17):
		var t := float(i) / 16.0
		var ang := -PI * 0.5 + t * PI * 2.7
		var raio := lerpf(0.48, 0.15, t)
		pontos.append(centro + Vector3(cos(ang) * raio,
			sin(ang) * raio, 0))
	_curva_caixas(p, pontos, 0.24, "entalhe",
		Color(0.94, 0.86, 0.72))


# ---------- Convés, escudos, remos, carga ----------

static func _conves(p: Parte, estagio: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 15:
		var x := lerpf(-3.6, 3.6, float(i) / 14.0)
		if estagio == 0 and i >= 6 and i <= 8:
			continue  # buraco no convés partido
		var largura := _meia_largura(x) * 1.58
		var incl := 0.0
		if estagio == 0 and (i == 5 or i == 9):
			incl = 0.16
		_caixa(p, Vector3(x, 0.98, 0),
			Vector3(0.42, 0.09, largura), "tabua",
			Basis(Vector3(0, 0, 1), incl),
			Rect2(0, rng.randf_range(0.0, 0.7), 1, 0.28),
			Color(0.80, 0.74, 0.64))
	# Bancos de remador.
	for x in [-2.4, -0.8, 0.9, 2.5]:
		if estagio == 0 and absf(x) < 1.0:
			continue
		_caixa(p, Vector3(x, 1.28, 0),
			Vector3(0.34, 0.10, _meia_largura(x) * 1.66),
			"casco", Basis.IDENTITY, Rect2(0, 0.1, 1, 0.3),
			Color(0.92, 0.86, 0.76))
		for lado in [1.0, -1.0]:
			_caixa(p, Vector3(x, 1.12,
				lado * _meia_largura(x) * 0.62),
				Vector3(0.26, 0.24, 0.14), "tabua",
				Basis.IDENTITY, Rect2(0, 0.2, 1, 0.3),
				Color(0.82, 0.76, 0.66))


static func _escudos(p: Parte, estagio: int) -> void:
	var xs := [-3.0, -1.8, -0.6, 0.6, 1.8, 3.0]
	for lado in [1.0, -1.0]:
		for i in xs.size():
			var x: float = xs[i]
			var presente := true
			if estagio == 0:
				presente = (i == 0 or i == 4 or i == 5) \
					if lado > 0.0 else (i == 1 or i == 5)
			elif estagio == 1:
				presente = i != 2
			elif estagio == 2:
				presente = not (lado < 0.0 and i == 3)
			if not presente:
				continue
			var centro := Vector3(x, _borda_y(x) - 0.46,
				lado * (_meia_largura(x) + 0.03))
			var eixo_x := Vector3(1, 0, 0)
			var eixo_y := Vector3(0, 1, lado * 0.38).normalized()
			_cilindro(p, centro - Vector3(0, 0, lado * 0.05),
				Vector3(x, _borda_y(x) - 0.46,
					lado * (_meia_largura(x) - 0.16)),
				0.045, "tabua", 6, Color(0.70, 0.62, 0.50), 0.3)
			if lado < 0.0:
				eixo_x = Vector3(-1, 0, 0)
			_disco(p, centro, eixo_x, eixo_y, 0.44, 0.09)


static func _remo(p: Parte, a: Vector3, b: Vector3) -> void:
	_cilindro(p, a, b, 0.045, "tabua", 6,
		Color(0.95, 0.90, 0.80), 0.5)
	var dir := (b - a).normalized()
	var pa := b + dir * 0.42
	var lado := dir.cross(Vector3.UP)
	if lado.length() < 0.1:
		lado = Vector3.RIGHT
	lado = lado.normalized()
	var cima := lado.cross(dir).normalized()
	_quad(p, b - lado * 0.14, b + lado * 0.14,
		pa + lado * 0.20, pa - lado * 0.20, "remo",
		Rect2(0.06, 0.55, 0.38, 0.42))
	_quad(p, b + lado * 0.14 + cima * 0.03,
		b - lado * 0.14 + cima * 0.03,
		pa - lado * 0.20 + cima * 0.03,
		pa + lado * 0.20 + cima * 0.03, "remo",
		Rect2(0.06, 0.55, 0.38, 0.42))


static func _carga(p: Parte, estagio: int) -> void:
	# Caixa de madeira com travessas.
	var cx := Vector3(2.9, 0.55, 2.55) if estagio < 3 \
		else Vector3(2.6, 1.42, 0.55)
	var rot := Basis(Vector3(0, 1, 0), 0.5 if estagio < 3 else 0.15)
	_caixa(p, cx, Vector3(0.95, 0.95, 0.95), "casco", rot,
		Rect2(0.05, 0.05, 0.9, 0.9))
	for dy in [-0.42, 0.42]:
		for dz in [-0.42, 0.42]:
			_caixa(p, cx + rot * Vector3(0, dy, dz),
				Vector3(1.0, 0.13, 0.13), "tabua", rot,
				Rect2(0, 0.2, 1, 0.25),
				Color(0.84, 0.78, 0.68))
	for dx in [-0.42, 0.42]:
		for dz in [-0.42, 0.42]:
			_caixa(p, cx + rot * Vector3(dx, 0, dz),
				Vector3(0.13, 0.95, 0.13), "tabua", rot,
				Rect2(0, 0.2, 1, 0.25),
				Color(0.84, 0.78, 0.68))
	# Barril junto à popa.
	var barril := Vector3(-3.1, 1.45, -0.55) if estagio >= 2 \
		else Vector3(-3.4, 0.48, 2.3)
	_cilindro(p, barril + Vector3(0, -0.45, 0),
		barril + Vector3(0, 0.45, 0), 0.42, "casco", 12,
		Color.WHITE, 0.8)
	for dy in [-0.28, 0.28]:
		_cilindro(p, barril + Vector3(0, dy - 0.05, 0),
			barril + Vector3(0, dy + 0.05, 0), 0.445,
			"corda", 12, Color(0.45, 0.40, 0.36), 0.15)


# ---------- Mastro, vela e cordame ----------

static func _vela_grade(p: Parte, topo_a: Vector3,
		topo_b: Vector3, altura: float, uv: Rect2,
		barriga: float, queda := 0.0,
		drape := Vector3.ZERO) -> void:
	var colunas := 7
	var linhas := 5
	for j in linhas:
		for i in colunas:
			var pontos := []
			for canto in [Vector2(i, j), Vector2(i + 1, j),
					Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var u: float = canto.x / float(colunas)
				var v: float = canto.y / float(linhas)
				var topo := topo_a.lerp(topo_b, u)
				var ponto := topo + Vector3(
					barriga * sin(u * PI) * sin(v * PI * 0.85),
					-altura * v - queda * v * sin(u * PI),
					0) + drape * (v * v) \
					+ Vector3(0, 0.10 * sin(u * TAU * 2.0) * v, 0)
				pontos.append(ponto)
			var uvq := Rect2(
				uv.position.x + uv.size.x * float(i) / colunas,
				uv.position.y + uv.size.y * float(j) / linhas,
				uv.size.x / colunas, uv.size.y / linhas)
			_quad(p, pontos[3], pontos[2], pontos[1], pontos[0],
				"vela", uvq)


static func _mastro_caido(p: Parte) -> void:
	var base := Vector3(-0.4, 1.15, -0.2)
	var topo := Vector3(2.75, 2.55, 1.55)
	_cilindro(p, base, topo, 0.11, "tabua", 8,
		Color(0.92, 0.86, 0.76), 0.6)
	# Verga atravessada perto do topo.
	var centro_verga := base.lerp(topo, 0.82)
	var dir_verga := Vector3(0.88, 0.22, 0.42).normalized()
	var va := centro_verga - dir_verga * 1.75
	var vb := centro_verga + dir_verga * 1.75
	_cilindro(p, va, vb, 0.07, "tabua", 7,
		Color(0.92, 0.86, 0.76), 0.5)
	# Vela rasgada pendurada, alfa dos rasgos da folha.
	_vela_grade(p, va + Vector3(0, -0.06, 0),
		vb + Vector3(0, -0.06, 0), 1.45,
		Rect2(0.02, 0.02, 0.96, 0.96), 0.10, 0.18,
		Vector3(-0.55, 0, -0.85))
	# Amarrações da vela à verga.
	for t in [0.08, 0.38, 0.68, 0.95]:
		var ponto := va.lerp(vb, t)
		_corda(p, ponto + Vector3(0, 0.10, 0),
			ponto + Vector3(0, -0.22, 0), 0.02, 0.02)
	# Cordame frouxo até proa, popa e bordas.
	_corda(p, topo, Vector3(4.35, 2.45, 0), 0.45)
	_corda(p, topo, Vector3(-4.3, 2.45, 0), 0.55)
	_corda(p, va, Vector3(0.4, 1.55, 1.5), 0.30)
	_corda(p, vb, Vector3(1.6, 1.35, -1.35), 0.30)
	# Pedaço de mastro partido no convés.
	_cilindro(p, Vector3(-1.7, 1.25, 0.7),
		Vector3(-0.55, 1.45, 0.15), 0.10, "tabua", 8,
		Color(0.88, 0.80, 0.68), 0.5)


static func _mastro_reparado(p: Parte, estagio: int) -> void:
	var base := Vector3(0.2, 1.0, 0)
	var topo := Vector3(0.2, 5.65, 0)
	_cilindro(p, base, topo, 0.12, "tabua", 9,
		Color(0.94, 0.89, 0.79), 0.7)
	# Sapata e cunhas na base.
	_caixa(p, Vector3(0.2, 1.18, 0), Vector3(0.62, 0.34, 0.62),
		"casco", Basis.IDENTITY, Rect2(0.1, 0.1, 0.8, 0.8))
	var va := Vector3(0.2, 5.18, -1.78)
	var vb := Vector3(0.2, 5.18, 1.78)
	_cilindro(p, va, vb, 0.07, "tabua", 7,
		Color(0.94, 0.89, 0.79), 0.5)
	# Vela remendada: recorte intacto das listras, com barriga.
	_vela_grade(p, va + Vector3(0, -0.08, 0),
		vb + Vector3(0, -0.08, 0), 2.55,
		Rect2(0.03, 0.03, 0.94, 0.52), 0.42)
	# Remendo de pano claro cosido num canto.
	_quad(p, Vector3(0.58, 3.02, 0.52), Vector3(0.52, 3.02, 1.04),
		Vector3(0.50, 3.60, 1.06), Vector3(0.56, 3.60, 0.54),
		"vela", Rect2(0.30, 0.10, 0.16, 0.30),
		Color(1.05, 1.02, 0.95))
	# Cordame esticado.
	_corda(p, topo, Vector3(4.45, 2.60, 0), 0.10, 0.026)
	_corda(p, topo, Vector3(-4.4, 2.60, 0), 0.10, 0.026)
	_corda(p, va, Vector3(-0.6, 1.60, -1.45), 0.08, 0.024)
	_corda(p, vb, Vector3(-0.6, 1.60, 1.45), 0.08, 0.024)
	_corda(p, Vector3(0.2, 2.62, -1.72),
		Vector3(-1.5, 1.58, -1.42), 0.06, 0.022)
	_corda(p, Vector3(0.2, 2.62, 1.72),
		Vector3(-1.5, 1.58, 1.42), 0.06, 0.022)
	if estagio >= 3:
		# Flâmula vermelha no topo.
		_tri(p, topo, topo + Vector3(0, -0.34, 0),
			topo + Vector3(-1.05, -0.17, 0), "vela",
			Color(1.0, 0.92, 0.88))


# ---------- Destroços na areia ----------

static func _destrocos(p: Parte, estagio: int) -> void:
	if estagio >= 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var quantas := 11 if estagio == 0 else (6 if estagio == 1 else 3)
	for i in quantas:
		var x := rng.randf_range(-3.6, 3.8)
		var lado := 1.0 if i % 2 == 0 else -1.0
		var z := lado * rng.randf_range(2.0, 3.1)
		var rot := Basis(Vector3(0, 1, 0),
			rng.randf_range(0.0, TAU)) \
			* Basis(Vector3(0, 0, 1), rng.randf_range(-0.14, 0.14))
		_caixa(p, Vector3(x, 0.10, z),
			Vector3(rng.randf_range(0.9, 1.9), 0.11, 0.30),
			"casco" if i % 3 else "tabua", rot,
			Rect2(0, rng.randf_range(0.0, 0.75), 1, 0.22),
			Color(0.92, 0.88, 0.80))
	# Escudo partido caído e rolo de corda.
	if estagio == 0:
		_disco(p, Vector3(0.9, 0.42, 2.45),
			Vector3(1, 0, 0.25).normalized(),
			Vector3(-0.25, 0.72, 0.65).normalized(),
			0.44, 0.09, true)
		for k in 3:
			var centro := Vector3(-1.9, 0.09 + float(k) * 0.11,
				2.65)
			for i in 12:
				var t0 := TAU * float(i) / 12.0
				var t1 := TAU * float(i + 1) / 12.0
				_cilindro(p,
					centro + Vector3(cos(t0) * 0.34, 0,
						sin(t0) * 0.34),
					centro + Vector3(cos(t1) * 0.34, 0,
						sin(t1) * 0.34),
					0.055, "corda", 5, Color(0.95, 0.90, 0.78),
					0.3)


## Berma de areia e troncos de apoio: o barco esta
## encalhado, nao a flutuar sobre a praia.
static func _berma(p: Parte, estagio: int) -> void:
	if estagio >= 3:
		return
	for x in [-2.6, 0.2, 2.8]:
		_cilindro(p, Vector3(x, 0.16, -1.55),
			Vector3(x, 0.16, 1.55), 0.15, "tabua", 8,
			Color(0.78, 0.70, 0.58), 0.5)


# ---------- Construção por estágio ----------

static func _colisor(pai: Node3D, nome: String, tam: Vector3,
		pos: Vector3, rot_y := 0.0) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.rotation.y = rot_y
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tam
	forma.shape = caixa
	forma.position = pos
	corpo.add_child(forma)
	pai.add_child(corpo)


## Estágio 0 quebrado, 1 casco, 2 mastro/vela, 3 completo.
static func construir(pai: Node3D, pos := Vector3.ZERO,
		estagio := 0) -> Node3D:
	var raiz := _pivo(pai, "BarcoViking", pos)
	# Casco 8,6 m; com proa/popas ~9,7 m no total.
	raiz.scale = Vector3.ONE * 0.92
	raiz.set_meta("estagio", estagio)
	if estagio == 0:
		# Duas metades afastadas e torcidas, fratura exposta.
		var popa := _pivo(raiz, "MetadePopa", Vector3(-0.25, 0.22, 0))
		popa.rotation = Vector3(0.035, 0.13, 0.03)
		var pp := Parte.new()
		_casco(pp, -COMPRIMENTO * 0.5, 0.10)
		_fratura(pp, 0.10, 1.0)
		_popa_espiral(pp)
		_no_parte(popa, "CascoPopa", pp)
		var proa := _pivo(raiz, "MetadeProa",
			Vector3(0.55, 0.34, 0.42))
		proa.rotation = Vector3(0.07, -0.17, -0.035)
		var pq := Parte.new()
		_casco(pq, 0.78, COMPRIMENTO * 0.5)
		_fratura(pq, 0.78, -1.0)
		_proa_dragao(pq)
		_no_parte(proa, "CascoProa", pq)
		_colisor(raiz, "ColisorPopa", Vector3(4.6, 1.8, 3.0),
			Vector3(-2.2, 0.95, 0))
		_colisor(raiz, "ColisorProa", Vector3(4.0, 1.8, 3.0),
			Vector3(2.7, 0.9, 0.4))
	else:
		var pc := Parte.new()
		_casco(pc, -COMPRIMENTO * 0.5, COMPRIMENTO * 0.5)
		_remendos(pc)
		_proa_dragao(pc)
		_popa_espiral(pc)
		_no_parte(raiz, "Casco", pc)
		_colisor(raiz, "ColisorCasco", Vector3(8.7, 1.8, 3.05),
			Vector3(0, 0.95, 0))
	var p := Parte.new()
	_berma(p, estagio)
	_conves(p, estagio)
	_escudos(p, estagio)
	_carga(p, estagio)
	_destrocos(p, estagio)
	if estagio <= 1:
		_mastro_caido(p)
		_colisor(raiz, "ColisorMastroCaido",
			Vector3(3.4, 0.5, 0.5), Vector3(1.2, 1.85, 0.7),
			-0.5)
	else:
		_mastro_reparado(p, estagio)
		_colisor(raiz, "ColisorMastro", Vector3(0.4, 4.6, 0.4),
			Vector3(0.2, 3.3, 0))
	# Remos: encostados no quebrado, arrumados no completo.
	if estagio == 0:
		_remo(p, Vector3(-2.9, 1.85, 1.35),
			Vector3(-1.7, 0.25, 2.75))
		_remo(p, Vector3(2.2, 0.16, 3.15),
			Vector3(3.9, 0.16, 3.75))
	elif estagio == 3:
		_remo(p, Vector3(-2.6, 1.62, 1.30),
			Vector3(0.4, 1.62, 1.42))
		_remo(p, Vector3(-2.6, 1.62, -1.30),
			Vector3(0.4, 1.62, -1.42))
	else:
		_remo(p, Vector3(-2.6, 1.30, 0.85),
			Vector3(0.3, 1.30, 0.95))
	_no_parte(raiz, "Detalhes", p)
	return raiz
