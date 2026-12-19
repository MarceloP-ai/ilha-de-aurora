extends RefCounted
## Geometria determinística da ilha antiga (Fase 7, 2026-12-19):
## hash por célula, raio elíptico com jitter e teste de terra
## extraídos de main.gd sem mudar fórmula nem valores.
## main.gd mantém wrappers _hash2/_land_r/_is_land.

static func hash2(x: int, z: int) -> float:
	# Ruído determinístico 0..1 a partir da célula (mesma ilha sempre).
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)

static func land_r(x: int, z: int) -> float:
	# Distância elíptica normalizada (raio ~30 células) com jitter:
	# a costa fica irregular, não um quadrado perfeito. Ilha andável
	# de ~60x60 no meio de um GridMap 72x72.
	var ex := float(x) / 30.0
	var ez := float(z) / 30.0
	return sqrt(ex * ex + ez * ez) + (hash2(x, z) - 0.5) * 0.24

static func is_land(x: int, z: int) -> bool:
	# Terra = dentro do raio com jitter. Uma célula de terra sem
	# nenhum vizinho de terra (4 vizinhos) é um bloco órfão no mar:
	# o mapa tinha 6 — (-13,0), (-12,-5), (-2,-13), (1,-12),
	# (4,12) e (10,7) — e o de (4,12)/(10,7) lia-se como um cubo
	# de areia sozinho dentro da água na captura do telemóvel.
	# Células órfãs contam como água (e as vizinhas deixam de ser
	# espuma, porque já não há terra ao lado).
	if land_r(x, z) > 1.0:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if land_r(x + d.x, z + d.y) <= 1.0:
			return true
	return false
