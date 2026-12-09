extends SceneTree
## Gerador das texturas do Item 2 — NoiseTexture2D + FastNoiseLite.
## Uso: godot --headless --path . -s res://laboratorio_visual/ferramentas/gerar_ruidos_item2.gd
## Gera 6 PNGs 256x256 em res://materiais/texturas/ e 6 recursos
## NoiseTexture2D + FastNoiseLite em res://materiais/ruidos/.
##
## Pipeline: o MESMO de tools/paint_textures.gd (só leitura aqui) —
## FastNoiseLite TYPE_PERLIN, campo 64x64 amostrado UMA vez e
## interpolado bilinearmente para 256x256. Nada de ruído por pixel
## (a versão antiga por pixel era lenta demais em GDScript).
## As transformações extra do Item 2 (crista/cume para a casca,
## estiramento vertical, veios sinusoidais para a madeira) são
## aplicadas sobre o campo, nunca sobre o ruído por pixel.
##
## Sementes — mesma família de tools/build_mesh_library.gd:
##   albedo 11, 12 (grama) / 23, 24 (areia) / 37 (água) / 41 (espuma)
##   rugosidade 51..54 (grama, areia, água, espuma)
##   Item 2: normais 61 (rocha), 62 (tronco), 63 (madeira);
##           rugosidade 71 (rocha), 72 (tronco), 73 (madeira).
##   Tipo, frequência e oitavas do .tres são os mesmos do bake;
##   a frequência no .tres é o equivalente por pixel (freq_campo / 4),
##   porque o bake amostra um campo 64x64 ampliado para 256 px e o
##   NoiseTexture2D amostra por pixel (x, y). Seed, tipo e oitavas
##   são idênticos nos dois lados.

const Paint := preload("res://tools/paint_textures.gd")

const SIZE := 256
const FIELD := 64

# --- Parâmetros do Item 2 (ver laboratorio_visual/referencias/RuidosItem2.md) ---
const SEED_NRM_ROCHA := 61
const FREQ_NRM_ROCHA := 0.35
const FORCA_NRM_ROCHA := 1.2
const SEED_RGH_ROCHA := 71
const FREQ_RGH_ROCHA := 0.35
const BASE_RGH_ROCHA := 0.90
const VAR_RGH_ROCHA := 0.25

const SEED_NRM_TRONCO := 62
const FREQ_NRM_TRONCO := 0.9
const FORCA_NRM_TRONCO := 1.0
const ESTIRAR_TRONCO_Y := 0.25 # veios verticais: o campo muda 4x mais devagar em Y
const SEED_RGH_TRONCO := 72
const FREQ_RGH_TRONCO := 0.7
const BASE_RGH_TRONCO := 0.90
const VAR_RGH_TRONCO := 0.20

const SEED_NRM_MADEIRA := 63
const FREQ_NRM_MADEIRA := 0.5
const FORCA_NRM_MADEIRA := 0.7
const LINHAS_MADEIRA := 12.0 # veios verticais, 12 linhas na textura
const BALANCO_MADEIRA := 6.0 # ondulação dos veios, em radianos
const SEED_RGH_MADEIRA := 73
const FREQ_RGH_MADEIRA := 0.7
const BASE_RGH_MADEIRA := 0.90
const VAR_RGH_MADEIRA := 0.12


static func _samplef(f: PackedFloat32Array, px: float, py: float) -> float:
	# Bilinear com wrap, igual a Paint._sample mas com coords float
	# (o estiramento vertical da casca precisa de py fracionário).
	var fx := px / float(SIZE) * float(FIELD)
	var fy := py / float(SIZE) * float(FIELD)
	var x0 := int(floorf(fx)) % FIELD
	var y0 := int(floorf(fy)) % FIELD
	if x0 < 0:
		x0 += FIELD
	if y0 < 0:
		y0 += FIELD
	var x1 := (x0 + 1) % FIELD
	var y1 := (y0 + 1) % FIELD
	var tx: float = fx - floorf(fx)
	var ty: float = fy - floorf(fy)
	var a := lerpf(f[y0 * FIELD + x0], f[y0 * FIELD + x1], tx)
	var b := lerpf(f[y1 * FIELD + x0], f[y1 * FIELD + x1], tx)
	return lerpf(a, b, ty)


static func _normal_map(height: Callable, strength: float) -> Image:
	# Mesmo gradiente central (±2 px) de Paint.normal_map.
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var hx1: float = height.call(x + 2, y)
			var hx0: float = height.call(x - 2, y)
			var hy1: float = height.call(x, y + 2)
			var hy0: float = height.call(x, y - 2)
			var n := Vector3(-(hx1 - hx0) * strength, -(hy1 - hy0) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	return img


static func _roughness_map(seed: int, freq: float, base: float, variation: float) -> Image:
	# Igual a Paint.roughness_map, mas com frequência própria
	# (a da rocha é grosseira: 0.35 em vez de 0.7).
	var f := Paint._field(seed, freq, 2)
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_L8)
	for y in range(SIZE):
		for x in range(SIZE):
			var v := clampf(base + (_samplef(f, float(x), float(y)) - 0.5) * variation, 0.05, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	return img


static func _save_noise_resource(path: String, seed: int, freq_campo: float) -> void:
	# Recurso editável: o ruído-base que o bake usou.
	# Frequência por pixel = freq_campo / 4 (campo 64 -> textura 256).
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_PERLIN
	fnl.seed = seed
	fnl.frequency = freq_campo / 4.0
	fnl.fractal_octaves = 2
	var nt := NoiseTexture2D.new()
	nt.width = SIZE
	nt.height = SIZE
	nt.seamless = true
	nt.noise = fnl
	var err := ResourceSaver.save(nt, path)
	print("  ruido: ", path, " err=", err)


static func _save_png(img: Image, path: String) -> void:
	var err := img.save_png(path)
	print("  png: ", path, " err=", err, " ", img.get_width(), "x", img.get_height())


func _init() -> void:
	print("gerar_ruidos_item2: início")

	# --- Rocha: campo grosseiro, baixa frequência, sem transformação. ---
	var f_rocha := Paint._field(SEED_NRM_ROCHA, FREQ_NRM_ROCHA, 2)
	var nrm_rocha := _normal_map(func(px: float, py: float) -> float: return _samplef(f_rocha, px, py), FORCA_NRM_ROCHA)
	_save_png(nrm_rocha, "res://materiais/texturas/nrm_rocha.png")
	var rgh_rocha := _roughness_map(SEED_RGH_ROCHA, FREQ_RGH_ROCHA, BASE_RGH_ROCHA, VAR_RGH_ROCHA)
	_save_png(rgh_rocha, "res://materiais/texturas/rgh_rocha.png")
	_save_noise_resource("res://materiais/ruidos/nrm_rocha.tres", SEED_NRM_ROCHA, FREQ_NRM_ROCHA)
	_save_noise_resource("res://materiais/ruidos/rgh_rocha.tres", SEED_RGH_ROCHA, FREQ_RGH_ROCHA)

	# --- Tronco: cristas (1 - |ruído|) + estiramento vertical = veios de casca. ---
	var f_tronco := Paint._field(SEED_NRM_TRONCO, FREQ_NRM_TRONCO, 2)
	var nrm_tronco := _normal_map(
		func(px: float, py: float) -> float:
			var t := _samplef(f_tronco, px, py * ESTIRAR_TRONCO_Y)
			return 1.0 - absf(t * 2.0 - 1.0),
		FORCA_NRM_TRONCO)
	_save_png(nrm_tronco, "res://materiais/texturas/nrm_tronco.png")
	var rgh_tronco := _roughness_map(SEED_RGH_TRONCO, FREQ_RGH_TRONCO, BASE_RGH_TRONCO, VAR_RGH_TRONCO)
	_save_png(rgh_tronco, "res://materiais/texturas/rgh_tronco.png")
	_save_noise_resource("res://materiais/ruidos/nrm_tronco.tres", SEED_NRM_TRONCO, FREQ_NRM_TRONCO)
	_save_noise_resource("res://materiais/ruidos/rgh_tronco.tres", SEED_RGH_TRONCO, FREQ_RGH_TRONCO)

	# --- Madeira: veios sinusoidais verticais (12 linhas) com ondulação de ruído. ---
	var f_madeira := Paint._field(SEED_NRM_MADEIRA, FREQ_NRM_MADEIRA, 2)
	var k_linhas := TAU * LINHAS_MADEIRA / float(SIZE)
	var nrm_madeira := _normal_map(
		func(px: float, py: float) -> float:
			var t := _samplef(f_madeira, px, py)
			return 0.5 + 0.5 * sin(float(px) * k_linhas + (t - 0.5) * BALANCO_MADEIRA),
		FORCA_NRM_MADEIRA)
	_save_png(nrm_madeira, "res://materiais/texturas/nrm_madeira.png")
	var rgh_madeira := _roughness_map(SEED_RGH_MADEIRA, FREQ_RGH_MADEIRA, BASE_RGH_MADEIRA, VAR_RGH_MADEIRA)
	_save_png(rgh_madeira, "res://materiais/texturas/rgh_madeira.png")
	_save_noise_resource("res://materiais/ruidos/nrm_madeira.tres", SEED_NRM_MADEIRA, FREQ_NRM_MADEIRA)
	_save_noise_resource("res://materiais/ruidos/rgh_madeira.tres", SEED_RGH_MADEIRA, FREQ_RGH_MADEIRA)

	# --- Máscara de mistura de biomas (MisturaBiomas.tscn, faixa z=2.5 / 3.5) ---
	# Amostra o campo da rocha (seed 61, freq 0.35) no centro de cada
	# célula nova; >= 0.5 -> areia, < 0.5 -> grama. Limiar ajustado
	# para a mediana dos 8 valores, para a faixa nunca sair de um só bioma.
	print("mascara_biomas: campo rocha (seed 61, freq 0.35), células novas:")
	var valores: Array[float] = []
	var celulas: Array = []
	for z in [2.5, 3.5]:
		for x in [-1.5, -0.5, 0.5, 1.5]:
			var px := (float(x) + 2.0) * 64.0
			var py := (float(z) - 2.0) * 64.0
			var v := _samplef(f_rocha, px, py)
			valores.append(v)
			celulas.append([x, z, v])
	var ordenados: Array[float] = []
	ordenados.assign(valores)
	ordenados.sort()
	var mediana: float = (ordenados[3] + ordenados[4]) * 0.5
	print("  mediana=", snappedf(mediana, 0.001))
	for c in celulas:
		var mat := "areia" if c[2] >= mediana else "grama"
		print("  celula x=", c[0], " z=", c[1], " v=", snappedf(c[2], 0.001), " -> ", mat)

	print("gerar_ruidos_item2: fim")
	quit()
