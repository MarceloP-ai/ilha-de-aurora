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
