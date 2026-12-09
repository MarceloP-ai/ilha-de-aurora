## PaintTextures — texturas 256x256 pintadas por código (tudo original).
## Rápido: o ruído é amostrado UMA vez num campo 64x64 e depois
## interpolado bilinearmente no loop de pixels (sem chamada de ruído
## por pixel — a versão anterior com get_noise_2d por pixel era lenta
## demais em GDScript e não terminava). O grão fino usa hash inteiro.
## Detalhes pintados: grama com folhinhas e florzinhas, areia com
## grãos, conchas e pedrinhas, água com listras de onda suaves,
## espuma com bolhas. Também gera mapa de normal (do relevo do campo)
## e mapa de rugosidade. Nenhuma imagem externa, nenhum asset copiado.

const SIZE := 256
const FIELD := 64

static func _field(seed: int, freq: float, octaves: int = 2) -> PackedFloat32Array:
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

static func _sample(f: PackedFloat32Array, x: int, y: int) -> float:
	# Amostragem bilinear com wrap, do campo 64 para a textura 256.
	var fx := float(x) / float(SIZE) * float(FIELD)
	var fy := float(y) / float(SIZE) * float(FIELD)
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

static func _base_image(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var blotch := _field(seed, 0.55, 2)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in range(SIZE):
		for x in range(SIZE):
			var t := _sample(blotch, x, y)
			var col := _mix(dark, light, t)
			var g := _hash01(x, y, seed + 100)
			col = _mix(col, base, 0.55 + (g - 0.5) * 0.35)
			img.set_pixel(x, y, col)
	return img

static func albedo_grass(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var img := _base_image(seed, dark, base, light)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + 3
	# Folhinhas: traços verticais curtos, mais claros e mais escuros.
	for i in range(1100):
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		var col := light if rng.randf() < 0.5 else dark
		var len := rng.randi_range(3, 6)
		for d in range(len):
			if y + d < SIZE:
				img.set_pixel(x, y + d, Color(col.r, col.g, col.b, 1.0))
	# Florzinhas discretas (8), amarelo pálido.
	for i in range(8):
		var x := rng.randi_range(4, SIZE - 5)
		var y := rng.randi_range(4, SIZE - 5)
		_dot(img, x, y, Color(0.96, 0.90, 0.55, 1.0), 1)
		img.set_pixel(x, y, Color(0.95, 0.80, 0.25, 1.0))
	return img

static func albedo_sand(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var img := _base_image(seed, dark, base, light)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + 11
	# Grãos de areia: pontinhos mais claros e mais escuros.
	for i in range(1600):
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

static func albedo_water(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var img := _base_image(seed, dark, base, light)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + 5
	# Listras de onda suaves: linhas horizontais onduladas mais claras.
	# Contraste reduzido (0.45 -> 0.18) e menos listras (42 -> 28):
	# a textura repete-se igual em cada célula do GridMap, e as
	# listras fortes marcavam a grelha como um xadrez na água.
	for i in range(28):
		var y0 := rng.randi_range(0, SIZE - 1)
		var phase := rng.randf() * TAU
		var amp := rng.randf_range(1.0, 3.0)
		for x in range(SIZE):
			var y := y0 + int(sin(float(x) * 0.045 + phase) * amp)
			if y >= 0 and y < SIZE:
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, _mix(cur, light, 0.18))
	# Algumas listras mais escuras, para profundidade.
	for i in range(12):
		var y0 := rng.randi_range(0, SIZE - 1)
		var phase := rng.randf() * TAU
		for x in range(SIZE):
			var y := y0 + int(cos(float(x) * 0.03 + phase) * 2.0)
			if y >= 0 and y < SIZE:
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, _mix(cur, dark, 0.12))
	return img

static func albedo_foam(seed: int, dark: Color, base: Color, light: Color) -> Image:
	var img := _base_image(seed, dark, base, light)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7 + 9
	# Bolhas de espuma: pontinhos azul-água suaves (nunca branco
	# puro — o branco puro com emissão é o que lia como neve/gelo
	# à noite), mais densos e com alguns grupos maiores. Reduzido
	# (600 -> 260, grupos 60 -> 24) e mais azul (0.88,0.94,0.98 ->
	# 0.66,0.82,0.90): a espuma lia como placas de neve porque a
	# textura era quase branca e cheia de bolhas brancas.
	for i in range(260):
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		_dot(img, x, y, Color(0.66, 0.82, 0.90, 1.0), 0 if rng.randf() < 0.7 else 1)
	for i in range(24):
		var x := rng.randi_range(2, SIZE - 3)
		var y := rng.randi_range(2, SIZE - 3)
		_dot(img, x, y, Color(0.66, 0.82, 0.90, 1.0), 1)
	return img

static func normal_map(seed: int, strength: float) -> Image:
	var h := _field(seed, 0.9, 2)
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

static func roughness_map(seed: int, base: float, variation: float) -> Image:
	var f := _field(seed, 0.7, 2)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for y in range(SIZE):
		for x in range(SIZE):
			var v := clampf(base + (_sample(f, x, y) - 0.5) * variation, 0.05, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img

static func to_texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)
