extends RefCounted
## PintarTexturasNovas — texturas 256x256 v2, pintadas por código.
## Evolução do tools/paint_textures.gd (mesma filosofia: tudo original,
## só as 17 cores da paleta, tileable por construção via amostragem com
## wrap). Novidades face à v1:
##   - fbm com 4 oitavas em vez de 2 (detalhe fino sem perder o grão grosso);
##   - domain warp (o ruído é amostrado em coordenadas deformadas por outro
##     campo — quebra a repetição e dá formas orgânicas);
##   - rocha com fendas Voronoi + estratos horizontais + manchas de musgo;
##     correção 2026-12-11 (aplicação em produção): células Voronoi 9 -> 7,
##     warp do fundo 1.0 -> 1.6, warp dos estratos 6.0 -> 9.0, fendas
##     gap/5.0 -> gap/4.5 — as células liam como "pedras de calçada".
##   - normal maps mais fortes na rocha (as fendas são relevo real);
##   - areia com ondulações (ripples) deformadas pelo warp.
## Uso: as funções devolvem Image; a cena do laboratório constrói
## ImageTextures em runtime. A aplicação em produção coze PNGs com
## estas funções, tal como a v1 cozeu os PNGs atuais.
## Rocha: o problema do teto da caverna não é só a textura — a laje tem
## UV 0..1 numa peça de 10 m, por isso uma textura 256 estica-se até
## ficar lisa. A prévia mostra a rocha nova COM repetição de UV (1 tile
## por ~2,5 m); sem isso, nenhuma textura resolve.

const SIZE := 256
const FIELD := 64
const VORO := 128

static func _field(seed: int, freq: float, octaves: int = 4) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_PERLIN
	n.frequency = freq
	n.fractal_octaves = octaves
	var f := PackedFloat32Array()
	f.resize(FIELD * FIELD)
	for y in range(FIELD):
		for x in range(FIELD):
			f[y * FIELD + x] = n.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
	return f

static func _sample(f: PackedFloat32Array, x: int, y: int, size: int = SIZE) -> float:
	var fx := float(x) / float(size) * float(FIELD)
	var fy := float(y) / float(size) * float(FIELD)
	var x0 := int(fx) % FIELD
	var y0 := int(fy) % FIELD
	var x1 := (x0 + 1) % FIELD
	var y1 := (y0 + 1) % FIELD
	var tx: float = fx - floorf(fx)
	var ty: float = fy - floorf(fy)
	var a := lerpf(f[y0 * FIELD + x0], f[y0 * FIELD + x1], tx)
	var b := lerpf(f[y1 * FIELD + x0], f[y1 * FIELD + x1], tx)
	return lerpf(a, b, ty)

static func _hash01(x: int, y: int, seed: int) -> float:
	var h := (x * 374761393 + y * 668265263 + seed * 974634) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	h = (h ^ (h >> 16)) & 0x7fffffff
	return float(h % 10000) / 10000.0

static func _mix(a: Color, b: Color, t: float) -> Color:
	return Color(lerpf(a.r, b.r, t), lerpf(a.g, b.g, t), lerpf(a.b, b.b, t), 1.0)

static func _dot(img: Image, x: int, y: int, col: Color, r: int = 0) -> void:
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var px := x + dx
			var py := y + dy
			if px >= 0 and px < SIZE and py >= 0 and py < SIZE:
				if r == 0 or dx * dx + dy * dy <= r * r:
					img.set_pixel(px, py, col)

# Campo Voronoi com wrap: devolve [fenda 0..1, altura 0..1] por pixel
# num campo 128x128 (depois ampliado bilinearmente para 256).
static func _voro_field(seed: int, cells: int) -> Array:
	var fenda := PackedFloat32Array()
	var altura := PackedFloat32Array()
	fenda.resize(VORO * VORO)
	altura.resize(VORO * VORO)
	var cs := float(VORO) / float(cells)
	for y in range(VORO):
		for x in range(VORO):
			var cx := int(float(x) / cs)
			var cy := int(float(y) / cs)
			var f1 := 1e9
			var f2 := 1e9
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var gx := (cx + ox + cells) % cells
					var gy := (cy + oy + cells) % cells
					var jx := _hash01(gx, gy, seed) * 0.8 + 0.1
					var jy := _hash01(gx, gy, seed + 500) * 0.8 + 0.1
					var px := (float(gx) + jx) * cs
					var py := (float(gy) + jy) * cs
					var dx := float(x) - px
					var dy := float(y) - py
					# Distância com wrap (a célula pode estar do outro lado).
					if dx > float(VORO) * 0.5:
						dx -= float(VORO)
					elif dx < -float(VORO) * 0.5:
						dx += float(VORO)
					if dy > float(VORO) * 0.5:
						dy -= float(VORO)
					elif dy < -float(VORO) * 0.5:
						dy += float(VORO)
					var d := dx * dx + dy * dy
					if d < f1:
						f2 = f1
						f1 = d
					elif d < f2:
						f2 = d
			var gap := sqrt(f2) - sqrt(f1)
			var c := clampf(1.0 - gap / 4.5, 0.0, 1.0)
			c = c * c
			fenda[y * VORO + x] = c
			altura[y * VORO + x] = 1.0 - c * 0.75
	return [fenda, altura]

static func _sample_voro(f: PackedFloat32Array, x: int, y: int) -> float:
	var fx := float(x) / float(SIZE) * float(VORO)
	var fy := float(y) / float(SIZE) * float(VORO)
	var x0 := int(fx) % VORO
	var y0 := int(fy) % VORO
	var x1 := (x0 + 1) % VORO
	var y1 := (y0 + 1) % VORO
	var tx: float = fx - floorf(fx)
	var ty: float = fy - floorf(fy)
	var a := lerpf(f[y0 * VORO + x0], f[y0 * VORO + x1], tx)
	var b := lerpf(f[y1 * VORO + x0], f[y1 * VORO + x1], tx)
	return lerpf(a, b, ty)

static func _base_warped(seed: int, dark: Color, base: Color, light: Color, warp_amp: float) -> Image:
	var blotch := _field(seed, 0.55, 4)
	var warp := _field(seed + 31, 0.35, 2)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in range(SIZE):
		for x in range(SIZE):
			var w := _sample(warp, x, y) - 0.5
			var wx := x + int(w * warp_amp * 16.0)
			var wy := y + int((_sample(warp, y, x) - 0.5) * warp_amp * 16.0)
			var t := _sample(blotch, wx, wy)
			var col := _mix(dark, light, t)
			var g := _hash01(x, y, seed + 100)
			col = _mix(col, base, 0.55 + (g - 0.5) * 0.35)
			img.set_pixel(x, y, col)
	return img

# --- ROCHA v2: fbm + estratos + fendas Voronoi + musgo ---
static func albedo_rocha() -> Image:
	var cinza_escuro := Color(0.30, 0.31, 0.35)
	var cinza := Color(0.45, 0.47, 0.52)
	var cinza_claro := Color(0.62, 0.64, 0.68)
	var img := _base_warped(61, cinza_escuro, cinza, cinza_claro, 1.6)
	var voro := _voro_field(61, 7)
	var fenda: PackedFloat32Array = voro[0]
	var warp := _field(61 + 77, 0.30, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 61 * 7 + 3
	# Estratos: bandas horizontais suaves deformadas pelo warp.
	for y in range(SIZE):
		for x in range(SIZE):
			var w := _sample(warp, x, y) - 0.5
			var s := 0.5 + 0.5 * sin(float(y) * 0.22 + w * 9.0)
			var cur := img.get_pixel(x, y)
			var alvo := cinza_escuro if s < 0.5 else cinza_claro
			img.set_pixel(x, y, _mix(cur, alvo, absf(s - 0.5) * 0.35))
			# Fendas: escurecer e arrefecer a cor.
			var c := _sample_voro(fenda, x, y)
			if c > 0.05:
				cur = img.get_pixel(x, y)
				img.set_pixel(x, y, _mix(cur, Color(0.16, 0.17, 0.20), c * 0.7))
	# Manchas de musgo (verde folha da paleta, discretas).
	for i in range(14):
		var x := rng.randi_range(6, SIZE - 7)
		var y := rng.randi_range(6, SIZE - 7)
		_dot(img, x, y, Color(0.32, 0.58, 0.18), 3)
		_dot(img, x, y, Color(0.28, 0.50, 0.16), 2)
	# Grão grosso: pedrinhas claras.
	for i in range(500):
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		img.set_pixel(x, y, cinza_claro if rng.randf() < 0.5 else cinza_escuro)
	return img

static func height_rocha() -> PackedFloat32Array:
	var voro := _voro_field(61, 7)
	var altura: PackedFloat32Array = voro[1]
	var fbm := _field(61, 0.9, 4)
	var h := PackedFloat32Array()
	h.resize(VORO * VORO)
	for y in range(VORO):
		for x in range(VORO):
			var fx := float(x) / float(VORO) * float(FIELD)
			var fy := float(y) / float(VORO) * float(FIELD)
			var x0 := int(fx) % FIELD
			var y0 := int(fy) % FIELD
			var x1 := (x0 + 1) % FIELD
			var y1 := (y0 + 1) % FIELD
			var tx: float = fx - floorf(fx)
			var ty: float = fy - floorf(fy)
			var a := lerpf(fbm[y0 * FIELD + x0], fbm[y0 * FIELD + x1], tx)
			var b := lerpf(fbm[y1 * FIELD + x0], fbm[y1 * FIELD + x1], tx)
			var n := lerpf(a, b, ty)
			h[y * VORO + x] = clampf(altura[y * VORO + x] * 0.65 + n * 0.35, 0.0, 1.0)
	return h

# --- GRAMA v2: fbm 4 oitavas + tufos + trevo + flores ---
static func albedo_grama(escura: bool) -> Image:
	var dark := Color(0.20, 0.48, 0.20) if escura else Color(0.24, 0.55, 0.24)
	var base := Color(0.28, 0.61, 0.30) if escura else Color(0.34, 0.70, 0.34)
	var light := Color(0.42, 0.78, 0.38) if escura else Color(0.48, 0.84, 0.42)
	var img := _base_warped(11 if escura else 7, dark, base, light, 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = (11 if escura else 7) * 7 + 3
	# Tufos de erva: traços verticais curtos, mais densos que a v1 (1100 -> 1700).
	for i in range(1700):
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		var col := light if rng.randf() < 0.5 else dark
		var len := rng.randi_range(3, 7)
		for d in range(len):
			if y + d < SIZE:
				img.set_pixel(x, y + d, Color(col.r, col.g, col.b, 1.0))
	# Manchas de trevo/musgo: verde mais fechado, formas redondas.
	for i in range(16):
		var x := rng.randi_range(5, SIZE - 6)
		var y := rng.randi_range(5, SIZE - 6)
		_dot(img, x, y, Color(0.22, 0.46, 0.16), 4)
		_dot(img, x, y, Color(0.26, 0.52, 0.18), 3)
	# Manchas secas (dourado pálido da paleta), poucas.
	for i in range(6):
		var x := rng.randi_range(5, SIZE - 6)
		var y := rng.randi_range(5, SIZE - 6)
		_dot(img, x, y, Color(0.80, 0.74, 0.45), 3)
	# Florzinhas (8), amarelo pálido.
	for i in range(8):
		var x := rng.randi_range(4, SIZE - 5)
		var y := rng.randi_range(4, SIZE - 5)
		_dot(img, x, y, Color(0.96, 0.90, 0.55, 1.0), 1)
		img.set_pixel(x, y, Color(0.95, 0.80, 0.25, 1.0))
	return img

# --- AREIA v2: fbm + ripples deformados + grão fino + conchas ---
static func albedo_areia(clara: bool) -> Image:
	var dark := Color(0.78, 0.64, 0.42) if clara else Color(0.74, 0.60, 0.38)
	var base := Color(0.91, 0.80, 0.60) if clara else Color(0.88, 0.76, 0.55)
	var light := Color(0.97, 0.88, 0.70) if clara else Color(0.94, 0.84, 0.64)
	var img := _base_warped(21 if clara else 17, dark, base, light, 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = (21 if clara else 17) * 7 + 11
	var warp := _field(17 + 41, 0.30, 2)
	# Ripples: ondas suaves deformadas pelo warp (o padrão da espuma/água,
	# mas em tons de areia e com contraste baixo para não marcar a grelha).
	for i in range(24):
		var y0 := rng.randi_range(0, SIZE - 1)
		var phase := rng.randf() * TAU
		for x in range(SIZE):
			var w := (_sample(warp, x, y0) - 0.5) * 10.0
			var y := y0 + int(sin(float(x) * 0.05 + phase) * 2.0 + w)
			if y >= 0 and y < SIZE:
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, _mix(cur, light, 0.16))
	# Grão fino: mais denso que a v1 (1600 -> 2400).
	for i in range(2400):
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		var col := light if rng.randf() < 0.5 else dark
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		if rng.randf() < 0.3 and x + 1 < SIZE:
			img.set_pixel(x + 1, y, Color(col.r, col.g, col.b, 1.0))
	# Conchinhas: 6, rosa pálido com contorno mais escuro.
	for i in range(6):
		var x := rng.randi_range(8, SIZE - 9)
		var y := rng.randi_range(8, SIZE - 9)
		_dot(img, x, y, Color(0.98, 0.90, 0.82, 1.0), 3)
		_dot(img, x, y, Color(0.92, 0.78, 0.66, 1.0), 2)
	# Pedrinhas: 12, cinza-bege.
	for i in range(12):
		var x := rng.randi_range(4, SIZE - 5)
		var y := rng.randi_range(4, SIZE - 5)
		_dot(img, x, y, Color(0.62, 0.58, 0.50, 1.0), 1)
	return img

# Normal map a partir de um campo de altura 64x64 (fbm) com força dada.
static func normal_from_field(seed: int, strength: float) -> Image:
	var h := _field(seed, 0.9, 4)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var hx1 := _sample(h, x + 2, y)
			var hx0 := _sample(h, x - 2, y)
			var hy1 := _sample(h, x, y + 2)
			var hy0 := _sample(h, x, y - 2)
			var n := Vector3(-(hx1 - hx0) * strength, -(hy1 - hy0) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return img

# Normal map da rocha: altura = fendas Voronoi + fbm (força maior).
static func normal_rocha() -> Image:
	var h := height_rocha()
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var hx1 := _sample_voro(h, x + 2, y)
			var hx0 := _sample_voro(h, x - 2, y)
			var hy1 := _sample_voro(h, x, y + 2)
			var hy0 := _sample_voro(h, x, y - 2)
			var n := Vector3(-(hx1 - hx0) * 2.2, -(hy1 - hy0) * 2.2, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return img

static func roughness_map(seed: int, base: float, variation: float) -> Image:
	var f := _field(seed, 0.7, 4)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for y in range(SIZE):
		for x in range(SIZE):
			var v := clampf(base + (_sample(f, x, y) - 0.5) * variation, 0.05, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img

static func roughness_rocha() -> Image:
	var voro := _voro_field(61, 7)
	var fenda: PackedFloat32Array = voro[0]
	var f := _field(61, 0.7, 4)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for y in range(SIZE):
		for x in range(SIZE):
			var c := _sample_voro(fenda, x, y)
			var v := clampf(0.92 + (_sample(f, x, y) - 0.5) * 0.15 + c * 0.08, 0.05, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img

static func to_texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)

# Conjunto completo de um material: [albedo, normal, roughness].
static func material_set(nome: String) -> Array:
	match nome:
		"rocha":
			return [albedo_rocha(), normal_rocha(), roughness_rocha()]
		"grama":
			return [albedo_grama(false), normal_from_field(7, 1.0), roughness_map(7, 0.9, 0.2)]
		"grama_escura":
			return [albedo_grama(true), normal_from_field(11, 1.0), roughness_map(11, 0.9, 0.2)]
		"areia":
			return [albedo_areia(false), normal_from_field(17, 0.8), roughness_map(17, 0.85, 0.2)]
		"areia_clara":
			return [albedo_areia(true), normal_from_field(21, 0.8), roughness_map(21, 0.85, 0.2)]
	return []

# =====================================================================
# v3 (2026-12-13) — blocos das folhas de referência do Marcelo:
# grama (topo com tufos/flor + lado de terra com grama a escorrer),
# areia (ondulações, conchas rosa, pedrinhas, rebento), pedra
# (estratos rachados, pedrinhas, musgo) e tábuas de madeira com
# pregos (+ variante danificada, guardada para madeira destrutível).
# Estilo pixel/voxel: decisões por célula de 4 px (grelha 64x64),
# paleta amostrada das folhas, tileable por construção (bandas com
# ciclos inteiros por tile, manchas com wrap, ruído com wrap).
# =====================================================================

const CEL := 4
const GRE := 64

static func _celula(img: Image, cx: int, cy: int, col: Color) -> void:
	var x0 := ((cx % GRE) + GRE) % GRE * CEL
	var y0 := ((cy % GRE) + GRE) % GRE * CEL
	for dy in range(CEL):
		for dx in range(CEL):
			img.set_pixel(x0 + dx, y0 + dy, col)

static func _mancha(img: Image, cx: int, cy: int, col: Color, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				_celula(img, cx + dx, cy + dy, col)

# Base pixelada: manchas fbm (wrap) quantizadas em 3 tons + grão por célula.
static func _base_pixel(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var blotch := _field(seed, 0.55, 4)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for cy in range(GRE):
		for cx in range(GRE):
			var t := _sample(blotch, cx * CEL + 2, cy * CEL + 2)
			var g := _hash01(cx, cy, seed + 100)
			var v := t * 0.75 + g * 0.25
			var col := dark if v < 0.38 else (light if v > 0.66 else base)
			_celula(img, cx, cy, col)
	return img

# --- GRAMA v3 (topo): verdes da folha, bandas diagonais claras,
# tufos, trevo, pedrinhas e flor amarela esparsa. ---
static func albedo_grama_bloco(escura: bool) -> Image:
	var dark := Color(0.11, 0.34, 0.14) if escura else Color(0.13, 0.38, 0.16)
	var base := Color(0.17, 0.46, 0.20) if escura else Color(0.20, 0.52, 0.23)
	var light := Color(0.26, 0.58, 0.25) if escura else Color(0.30, 0.64, 0.28)
	var img := _base_pixel(31 if escura else 29, dark, base, light)
	# Bandas diagonais suaves (3 ciclos/tile = tileable), como na folha.
	for cy in range(GRE):
		for cx in range(GRE):
			var s := 0.5 + 0.5 * sin(TAU * 3.0 * float(cx + cy) / float(GRE))
			if s > 0.88:
				var cur := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(cur, light, 0.45))
	var rng := RandomNumberGenerator.new()
	rng.seed = (31 if escura else 29) * 13 + 5
	# Tufos: 2-3 células verticais, ponta clara.
	for i in range(90):
		var cx := rng.randi_range(0, GRE - 1)
		var cy := rng.randi_range(0, GRE - 1)
		_celula(img, cx, cy, dark)
		_celula(img, cx, cy - 1, light)
		if rng.randf() < 0.5:
			_celula(img, cx + 1, cy, dark)
	# Trevo/musgo fechado.
	for i in range(10):
		_mancha(img, rng.randi_range(0, GRE - 1), rng.randi_range(0, GRE - 1), Color(0.24, 0.48, 0.20), 1)
	# Pedrinhas cinzentas.
	for i in range(14):
		_celula(img, rng.randi_range(0, GRE - 1), rng.randi_range(0, GRE - 1), Color(0.62, 0.62, 0.58))
	# Flor amarela: 2 por tile, pequena (o tile repete a cada 1 m).
	for i in range(2):
		var cx := rng.randi_range(2, GRE - 3)
		var cy := rng.randi_range(2, GRE - 3)
		_celula(img, cx, cy, Color(0.98, 0.78, 0.25))
		_celula(img, cx - 1, cy, Color(0.96, 0.88, 0.50))
		_celula(img, cx + 1, cy, Color(0.96, 0.88, 0.50))
		_celula(img, cx, cy - 1, Color(0.96, 0.88, 0.50))
		_celula(img, cx, cy + 1, Color(0.96, 0.88, 0.50))
	return img

# --- TERRA (lado do bloco de grama): castanhos em estratos,
# pedras incrustadas e grama a escorrer do topo (v=0 é o topo). ---
static func albedo_terra() -> Image:
	var dark := Color(0.42, 0.29, 0.17)
	var base := Color(0.58, 0.40, 0.24)
	var light := Color(0.70, 0.52, 0.34)
	var img := _base_pixel(37, dark, base, light)
	# Estratos horizontais: bandas de 8 células com junta escura.
	for cy in range(GRE):
		for cx in range(GRE):
			var ond := int(sin(TAU * 2.0 * float(cx) / float(GRE) + float(cy) * 0.35) * 1.5)
			var band := (cy + ond) % 21
			if band == 20 and cy > 12:
				var curt := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(curt, dark, 0.55))
			elif band == 0 and cy > 12:
				var curt2 := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(curt2, light, 0.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 37 * 13 + 5
	# Pedras incrustadas (cinza, com sombra por baixo).
	for i in range(16):
		var cx := rng.randi_range(0, GRE - 1)
		var cy := rng.randi_range(10, GRE - 2)
		_celula(img, cx, cy, Color(0.66, 0.64, 0.60))
		_celula(img, cx, cy + 1, dark)
	# Raízes finas claras a descer da grama.
	for i in range(10):
		var cx := rng.randi_range(0, GRE - 1)
		var len := rng.randi_range(3, 7)
		for d in range(len):
			_celula(img, cx, 6 + d, Color(0.78, 0.66, 0.48))
	# Grama a escorrer: faixa verde no topo com pingos de comprimento
	# variável por coluna (determinístico e tileable em x).
	for cx in range(GRE):
		var drip := 5 + int(_hash01(cx, 3, 37) * 6.0)
		for cy in range(drip):
			var col := Color(0.26, 0.60, 0.27) if cy < 3 else Color(0.20, 0.50, 0.22)
			if _hash01(cx, cy, 41) < 0.25:
				col = Color(0.40, 0.74, 0.34)
			_celula(img, cx, cy, col)
	return img

# --- AREIA v3 (topo): pálida, ondulações diagonais, conchas rosa,
# pedrinhas e rebento verde esparso. ---
static func albedo_areia_bloco(clara: bool) -> Image:
	var dark := Color(0.76, 0.60, 0.38) if clara else Color(0.72, 0.55, 0.33)
	var base := Color(0.88, 0.74, 0.51) if clara else Color(0.84, 0.69, 0.45)
	var light := Color(0.95, 0.84, 0.63) if clara else Color(0.92, 0.79, 0.56)
	var img := _base_pixel(43 if clara else 41, dark, base, light)
	# Ondulações: crista clara + sombra logo a seguir (3 ciclos/tile).
	for cy in range(GRE):
		for cx in range(GRE):
			var s := sin(TAU * 3.0 * float(cx + cy) / float(GRE))
			if s > 0.90:
				var cur2 := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(cur2, light, 0.5))
			elif s < -0.90:
				var cur3 := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(cur3, dark, 0.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = (43 if clara else 41) * 13 + 7
	# Conchas rosa (3 por tile): cruz clara com centro rosa.
	for i in range(3):
		var cx := rng.randi_range(2, GRE - 3)
		var cy := rng.randi_range(2, GRE - 3)
		_celula(img, cx, cy, Color(0.94, 0.66, 0.58))
		_celula(img, cx - 1, cy, Color(0.97, 0.82, 0.76))
		_celula(img, cx + 1, cy, Color(0.97, 0.82, 0.76))
		_celula(img, cx, cy - 1, Color(0.97, 0.82, 0.76))
		_celula(img, cx, cy + 1, Color(0.90, 0.72, 0.64))
	# Pedrinhas bege/cinza.
	for i in range(18):
		_celula(img, rng.randi_range(0, GRE - 1), rng.randi_range(0, GRE - 1), Color(0.70, 0.64, 0.54))
	# Rebento verde: 1 por tile.
	var bx := rng.randi_range(2, GRE - 3)
	var by := rng.randi_range(2, GRE - 3)
	_celula(img, bx, by, Color(0.35, 0.62, 0.30))
	_celula(img, bx, by - 1, Color(0.45, 0.74, 0.36))
	_celula(img, bx + 1, by - 1, Color(0.45, 0.74, 0.36))
	return img

# --- AREIA (lado): estratos suaves + pedrinhas, sem conchas. ---
static func albedo_areia_lado() -> Image:
	var img := _base_pixel(47, Color(0.80, 0.65, 0.42), Color(0.90, 0.78, 0.55), Color(0.96, 0.86, 0.66))
	for cy in range(GRE):
		for cx in range(GRE):
			var ond2 := int(sin(TAU * 2.0 * float(cx) / float(GRE) + float(cy) * 0.3) * 1.5)
			if (cy + ond2) % 21 == 20:
				var cura := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(cura, Color(0.80, 0.65, 0.42), 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 47 * 13 + 7
	for i in range(16):
		var cx := rng.randi_range(0, GRE - 1)
		var cy := rng.randi_range(2, GRE - 2)
		_celula(img, cx, cy, Color(0.70, 0.64, 0.54))
		_celula(img, cx, cy + 1, Color(0.80, 0.65, 0.42))
	return img

# --- PEDRA v3: cinzentos da folha, estratos com junta escura,
# fendas, pedrinhas em relevo e musgo esparso. ---
static func albedo_pedra_bloco() -> Image:
	var dark := Color(0.30, 0.31, 0.33)
	var base := Color(0.45, 0.46, 0.48)
	var light := Color(0.60, 0.61, 0.62)
	var img := _base_pixel(53, dark, base, light)
	# Estratos: 3 bandas por tile com junta escura e realce por cima.
	for cy in range(GRE):
		for cx in range(GRE):
			var ond3 := int(sin(TAU * 2.0 * float(cx) / float(GRE) + float(cy) * 0.4) * 2.0)
			var band := (cy + ond3) % 21
			if band == 20:
				var curr := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(curr, Color(0.32, 0.33, 0.34), 0.65))
			elif band == 0 and cy > 0:
				var curr2 := img.get_pixel(cx * CEL, cy * CEL)
				_celula(img, cx, cy, _mix(curr2, light, 0.45))
	var rng := RandomNumberGenerator.new()
	rng.seed = 53 * 13 + 3
	# Fendas: passeios escuros irregulares (com wrap).
	for i in range(7):
		var cx := rng.randi_range(0, GRE - 1)
		var cy := rng.randi_range(0, GRE - 1)
		for d in range(rng.randi_range(8, 18)):
			_celula(img, cx, cy, Color(0.30, 0.31, 0.32))
			cx += rng.randi_range(-1, 1)
			cy += rng.randi_range(0, 1)
	# Pedrinhas em relevo: ponto claro com sombra.
	for i in range(26):
		var cx := rng.randi_range(0, GRE - 1)
		var cy := rng.randi_range(0, GRE - 2)
		_celula(img, cx, cy, light)
		_celula(img, cx, cy + 1, dark)
	# Musgo esparso (verde-azeitona da folha).
	for i in range(8):
		_mancha(img, rng.randi_range(0, GRE - 1), rng.randi_range(0, GRE - 1), Color(0.52, 0.58, 0.38), 1)
	return img

# --- TÁBUAS v3: 4 tábuas horizontais, veio da madeira, juntas
# escuras e pregos cinzentos junto às pontas. Danificada: fendas,
# buracos escuros e farpas (guardada p/ madeira destrutível). ---
static func albedo_madeira_tabuas(danificada: bool) -> Image:
	var dark := Color(0.52, 0.36, 0.20)
	var base := Color(0.72, 0.52, 0.30)
	var light := Color(0.84, 0.64, 0.40)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 59 * 13 + (9 if danificada else 1)
	for tabua in range(4):
		var y0 := tabua * 16
		var tom := _hash01(tabua, 7, 59)
		for cy in range(y0, y0 + 16):
			for cx in range(GRE):
				var veio := _hash01(cx / 4, cy, 61 + tabua)
				var g := _hash01(cx, cy, 67)
				var v := tom * 0.4 + veio * 0.35 + g * 0.25
				var col := dark if v < 0.34 else (light if v > 0.68 else base)
				_celula(img, cx, cy, col)
		# Junta escura em baixo, realce em cima.
		for cx in range(GRE):
			_celula(img, cx, y0, light)
			_celula(img, cx, y0 + 15, Color(0.38, 0.25, 0.13))
			_celula(img, cx, y0 + 14, dark)
		# Pregos: 2 por ponta, cinza com brilho.
		for px in [3, GRE - 5]:
			for py in [y0 + 3, y0 + 10]:
				_celula(img, px, py, Color(0.42, 0.44, 0.47))
				_celula(img, px + 1, py, Color(0.42, 0.44, 0.47))
				_celula(img, px, py + 1, Color(0.42, 0.44, 0.47))
				_celula(img, px + 1, py + 1, Color(0.42, 0.44, 0.47))
				img.set_pixel(px * CEL + 2, py * CEL + 2, Color(0.88, 0.90, 0.93))
				img.set_pixel(px * CEL + 3, py * CEL + 2, Color(0.88, 0.90, 0.93))
				img.set_pixel(px * CEL + 2, py * CEL + 3, Color(0.88, 0.90, 0.93))
	if danificada:
		# Fendas longas a atravessar tábuas + buracos + farpas claras.
		for i in range(6):
			var cx := rng.randi_range(0, GRE - 1)
			var cy := rng.randi_range(0, GRE - 1)
			for d in range(rng.randi_range(14, 30)):
				_celula(img, cx, cy, Color(0.30, 0.19, 0.10))
				cx += rng.randi_range(0, 1)
				cy += rng.randi_range(-1, 1)
		for i in range(5):
			_mancha(img, rng.randi_range(2, GRE - 3), rng.randi_range(2, GRE - 3), Color(0.24, 0.15, 0.08), rng.randi_range(1, 2))
		for i in range(40):
			_celula(img, rng.randi_range(0, GRE - 1), rng.randi_range(0, GRE - 1), Color(0.90, 0.74, 0.50))
	return img

# Normal pixelada a partir da luminância do albedo (relevo das
# células: juntas/fendas fundem, pedrinhas sobem). Tileable (wrap).
static func normal_de_albedo(albedo: Image, strength: float) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var hx1 := albedo.get_pixel((x + 2) % SIZE, y).get_luminance()
			var hx0 := albedo.get_pixel((x - 2 + SIZE) % SIZE, y).get_luminance()
			var hy1 := albedo.get_pixel(x, (y + 2) % SIZE).get_luminance()
			var hy0 := albedo.get_pixel(x, (y - 2 + SIZE) % SIZE).get_luminance()
			var n := Vector3(-(hx1 - hx0) * strength, -(hy1 - hy0) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return img

# Atlas 512x256: metade esquerda = topo, direita = lado. Um só
# material/superfície por tile (2 superfícies custavam +125 draw
# calls no spawn, medido; o atlas mantém o custo da v2).
static func _atlas(esq: Image, dir: Image) -> Image:
	var img := Image.create(SIZE * 2, SIZE, false, esq.get_format())
	img.blit_rect(esq, Rect2i(0, 0, SIZE, SIZE), Vector2i(0, 0))
	img.blit_rect(dir, Rect2i(0, 0, SIZE, SIZE), Vector2i(SIZE, 0))
	return img

# Conjuntos v3: [albedo, normal, roughness] ("" no cozer = partilhado).
static func material_set_v3(nome: String) -> Array:
	match nome:
		"grama_bloco":
			var topo := albedo_grama_bloco(false)
			var lado := albedo_terra()
			return [_atlas(topo, lado),
				_atlas(normal_de_albedo(topo, 0.9), normal_de_albedo(lado, 1.2)),
				_atlas(roughness_map(29, 0.9, 0.2), roughness_map(37, 0.95, 0.15))]
		"grama_escura_bloco":
			return [_atlas(albedo_grama_bloco(true), albedo_terra()), null, null]
		"areia_bloco":
			var topo2 := albedo_areia_bloco(false)
			var lado2 := albedo_areia_lado()
			return [_atlas(topo2, lado2),
				_atlas(normal_de_albedo(topo2, 0.7), normal_de_albedo(lado2, 0.7)),
				_atlas(roughness_map(41, 0.85, 0.2), roughness_map(47, 0.85, 0.2))]
		"areia_clara_bloco":
			return [_atlas(albedo_areia_bloco(true), albedo_areia_lado()), null, null]
		"pedra_bloco":
			var a4 := albedo_pedra_bloco()
			return [a4, normal_de_albedo(a4, 1.6), roughness_map(53, 0.92, 0.15)]
		"madeira_tabuas":
			var a5 := albedo_madeira_tabuas(false)
			return [a5, normal_de_albedo(a5, 1.1), roughness_map(59, 0.85, 0.2)]
		"madeira_danificada":
			return [albedo_madeira_tabuas(true), null, null]
	return []
