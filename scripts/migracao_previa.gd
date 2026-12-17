extends RefCounted
## Migração para o terreno novo — PRÉVIA (2026-12-15),
## plano aprovado pelo Marcelo: terreno híbrido ampliado
## para 48x48 m (montanha, vale e canal preservados),
## ruínas "Os Três Espelhos" + templo no platô do topo da
## montanha, obelisco/monolito na colina do outro lado do
## vale, spawn e destroços na praia sul, recursos e zonas
## de construção na parte baixa. Não toca na produção:
## a ilha base continua intacta até ele aprovar aplicar.
##
## As ruínas/templo reais (livro_templo.gd) entram como
## um todo deslocado para o platô; o monolito que ele
## constrói junto é retirado e reconstruído na colina
## leste com o mesmo construtor (monolito.gd). Na
## aplicação real as constantes de posição do
## livro_templo.gd passam a ser relativas à origem do
## platô (hoje são globais do setor +46 X).

const Terreno := preload("res://scripts/terreno_previa.gd")
const Bloco := preload("res://scripts/terreno_bloco_previa.gd")
const Hibrido := preload("res://scripts/terreno_hibrido_previa.gd")
const Monolito := preload("res://scripts/monolito.gd")
const Palmeira := preload("res://scripts/palmeira.gd")
const Coqueiro := preload("res://scripts/coqueiro.gd")
const Rocha := preload("res://scripts/rocha_comum.gd")
const Arbusto := preload("res://scripts/arbusto.gd")

const TAM := 48.0
const CEL := 0.5
const N := 96
const BASE_Y := -1.6
const DESTINOS := Terreno.DESTINOS
const CONTINUOS := Hibrido.CONTINUOS

# Platô das ruínas no topo da montanha (noroeste): a
# praça + templo ocupam ~14 x 17,5 m; platô 16 x 20 m.
const PLATO_RUINAS := Rect2(-21.0, -21.0, 16.0, 20.0)
const PLATO_RUINAS_Y := 7.14
# Origem do livro_templo.gd deslocado: as constantes dele
# têm chão em y=1,0 e centro da praça em x=47,5, z=-4;
# o deslocamento põe a praça no centro do platô.
const DESLOC_RUINAS := Vector3(-13.0 - 47.5,
	PLATO_RUINAS_Y - 1.0, -11.0 + 4.0)
# Colina do obelisco, do outro lado do vale (leste).
const PLATO_OBELISCO := Rect2(10.0, -9.0, 10.0, 10.0)
const PLATO_OBELISCO_Y := 4.08
const OBELISCO_POS := Vector3(15.0, PLATO_OBELISCO_Y, -4.0)

const SPAWN := Vector3(2.0, 0.0, 19.0)
const DESTROCOS := Vector3(-5.0, 0.0, 18.0)
# Zonas planas de construção na parte baixa (centro, raio).
const ZONAS_CONSTRUCAO := [
	[Vector2(-9.0, 11.5), 4.5, 1.36], [Vector2(11.0, 12.0), 4.5, 1.36],
	[Vector2(-16.5, 9.5), 4.0, 1.70], [Vector2(9.0, 9.0), 3.5, 1.36],
]
# Rota principal auditável: spawn -> destroços -> vale ->
# ponte -> obelisco -> vale -> subida -> praça -> templo.
# [x, z] com altura da função do terreno (corredor
# aplanado em rampa suave ao longo da rota).
const ROTA := [
	[2.0, 19.0], [-1.0, 17.8], [-2.6, 16.2], [-1.0, 15.5],
	[3.5, 12.0], [5.0, 8.0], [5.0, 4.0], [6.5, 0.5],
	[9.0, -1.6], [10.8, -2.8], [11.2, -4.0],
	[6.5, 0.5], [5.0, 4.0], [2.0, 0.0], [-1.5, -3.5],
	[-4.5, -1.0], [-8.0, 0.5], [-11.5, 1.5], [-13.5, 0.0],
	[-13.0, -3.0], [-13.0, -6.5],
]
# Alturas-alvo da rota nos pontos de subida (índice ->
# altura); nos restantes vale a altura natural do relevo.
const ROTA_ALTURAS := {
	0: 0.85, 1: 0.90, 2: 0.94, 3: 1.02, 4: 1.10, 5: 1.15,
	6: 1.12, 7: 1.45, 8: 3.2, 9: PLATO_OBELISCO_Y, 10: PLATO_OBELISCO_Y,
	11: 1.45, 12: 1.12, 13: 1.25, 14: 1.70, 15: 2.2,
	16: 3.6, 17: 5.0, 18: 6.2, 19: 6.9,
	20: PLATO_RUINAS_Y,
}

static var _cache := {}


static func centro_canal(z: float) -> float:
	return 2.0 + 3.2 * sin(z * 0.16) + 1.2 * sin(z * 0.07 + 1.7)


static func nivel_agua(z: float) -> float:
	return 0.74 + maxf(0.0, -z - 8.0) * 0.05


static func fundo_canal(z: float) -> float:
	return nivel_agua(z) - 0.29


static func _gauss(x: float, z: float, cx: float, cz: float,
		amp: float, sigma: float) -> float:
	var dx := x - cx
	var dz := z - cz
	return amp * exp(-(dx * dx + dz * dz) / (2.0 * sigma * sigma))


static func _dist_rect(p: Vector2, r: Rect2) -> float:
	var dx := maxf(r.position.x - p.x, p.x - (r.position.x + r.size.x))
	var dz := maxf(r.position.y - p.y, p.y - (r.position.y + r.size.y))
	return maxf(dx, dz)


static func _dist_rota(x: float, z: float) -> Array:
	var p := Vector2(x, z)
	var melhor := 999.0
	var altura_alvo := -999.0
	for i in range(ROTA.size() - 1):
		var a := Vector2(ROTA[i][0], ROTA[i][1])
		var b := Vector2(ROTA[i + 1][0], ROTA[i + 1][1])
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(),
			0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < melhor:
			melhor = d
			var ha: float = ROTA_ALTURAS.get(i, -999.0)
			var hb: float = ROTA_ALTURAS.get(i + 1, -999.0)
			if ha > -900.0 and hb > -900.0:
				altura_alvo = lerpf(ha, hb, t)
			elif ha > -900.0:
				altura_alvo = ha
			elif hb > -900.0:
				altura_alvo = hb
			else:
				altura_alvo = -999.0
	return [melhor, altura_alvo]


static func altura_bruta(x: float, z: float) -> float:
	var h := 0.9
	h += _gauss(x, z, -13.0, -13.0, 6.4, 8.5) # montanha
	h += _gauss(x, z, -19.0, -4.0, 3.2, 6.0) # crista oeste
	h += _gauss(x, z, 15.0, -4.0, 3.6, 6.5) # colina do obelisco
	h += _gauss(x, z, 17.0, 13.0, 1.9, 6.0) # colina sudeste
	h += _gauss(x, z, -17.0, 13.0, 1.7, 6.0) # colina sudoeste
	h += _gauss(x, z, 2.0, -20.0, 1.6, 7.0) # fundo norte
	# Praia sul plana para spawn, destroços e construção.
	h = lerpf(h, 0.95, smoothstep(13.5, 17.0, z) * 0.85)
	# Canal sinuoso escavado no vale.
	var d_canal := absf(x - centro_canal(z))
	h = lerpf(fundo_canal(z), h, smoothstep(1.6, 5.2, d_canal))
	# Zonas de construção aplanadas na parte baixa.
	for zona in ZONAS_CONSTRUCAO:
		var dz := Vector2(x, z).distance_to(zona[0])
		h = lerpf(float(zona[2]), h,
			smoothstep(float(zona[1]) * 0.75, float(zona[1]) + 2.2, dz))
	# Platôs achatados: ruínas no topo, obelisco na colina.
	var d_ruinas := _dist_rect(Vector2(x, z), PLATO_RUINAS)
	h = lerpf(PLATO_RUINAS_Y, h, smoothstep(0.0, 3.6, d_ruinas))
	var d_obelisco := _dist_rect(Vector2(x, z), PLATO_OBELISCO)
	h = lerpf(PLATO_OBELISCO_Y, h, smoothstep(0.0, 3.2, d_obelisco))
	# Bordas da maquete descem para patamar baixo.
	var borda := maxf(absf(x), absf(z))
	h = lerpf(h, 0.95, smoothstep(21.5, 24.0, borda) * 0.75)
	# Corredor da rota: rampa suave nas subidas.
	var rota := _dist_rota(x, z)
	if float(rota[1]) > -900.0:
		# Corredor desvanece dentro dos platôs (onde o
		# alvo já é a altura do platô), sem degrau na
		# fronteira da máscara.
		var dentro := minf(d_ruinas, d_obelisco)
		var mascara := smoothstep(-4.0, -2.0, dentro)
		var corredor := lerpf(float(rota[1]), h,
			smoothstep(2.2, 4.2, float(rota[0])))
		h = lerpf(h, corredor, mascara)
	# Canal por último (correção 2026-12-15): o corredor
	# da rota, as zonas e a praia, aplicados depois da
	# primeira escavação, elevavam o leito acima da água
	# de z=-6 a z=14 e o canal lia como leito seco, até
	# sob a ponte. Reescavar no fim, só aprofundando, com
	# proteções: fita da rota (a margem onde o caminho
	# encosta no canal continua seca e a água corre ao
	# lado), interior das zonas de construção e platôs.
	# Sob a ponte (z=4) a rota é o tabuleiro, não o
	# leito, por isso a proteção da rota é ignorada ali.
	if d_canal < 2.6:
		var alvo := lerpf(fundo_canal(z), h,
			smoothstep(1.1, 2.6, d_canal))
		alvo = minf(alvo, h)
		var forca := smoothstep(0.35, 0.95, float(rota[0]))
		var ponte := smoothstep(1.25, 0.9, absf(z - 4.0))
		# Cauda para norte da ponte: sem ela, o leito
		# escavado sob o tabuleiro acabava num penhasco
		# contra a margem da saída (0,60 -> 1,28 m em
		# 0,5 m) e a rota física encravava no bordo do
		# tabuleiro. A cauda desvanece a escavação até
		# z=1,2 e a saída vira rampa; também alarga a
		# faixa de água onde as duas linhas da rota
		# apertam o canal (z=2 a 2,5).
		if z < 4.0:
			# Atenuada a oeste do centro, onde a linha
			# de retorno da rota cruza em vau e tem de
			# ficar seca; cheia no centro e a leste,
			# onde fica a rampa de saída da ponte.
			var lado := lerpf(0.45, 1.0,
				smoothstep(-0.6, 0.2, x - centro_canal(z)))
			ponte = maxf(ponte,
				0.75 * lado * smoothstep(1.2, 2.9, z))
		forca = maxf(forca, ponte)
		for zona in ZONAS_CONSTRUCAO:
			forca *= smoothstep(float(zona[1]) * 0.55,
				float(zona[1]) * 0.95,
				Vector2(x, z).distance_to(zona[0]))
		forca *= smoothstep(-0.5, 0.5,
			minf(d_ruinas, d_obelisco))
		h = lerpf(h, alvo, forca)
	return h


static func altura(x: float, z: float) -> float:
	# Degraus voxel de 0,34 m; junto à rota e nos platôs,
	# degraus finos de 0,085 m para subir a andar.
	var h := altura_bruta(x, z)
	var d_rota: float = _dist_rota(x, z)[0]
	var fino := smoothstep(3.0, 1.4, d_rota)
	if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 0.6 \
			or _dist_rect(Vector2(x, z), PLATO_OBELISCO) < 0.6:
		fino = 1.0
	var grosso := roundf(h / 0.34) * 0.34
	var passo_fino := roundf(h / 0.085) * 0.085
	return lerpf(grosso, passo_fino, fino)


static func _destino_topo(x: float, z: float, h: float,
		declive: float) -> String:
	if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 0.0:
		return "rocha" # piso de pedra da praça das ruínas
	if _dist_rect(Vector2(x, z), PLATO_OBELISCO) < 0.0:
		return "terra" # piso do obelisco
	var d_rota: float = _dist_rota(x, z)[0]
	if d_rota < 0.95:
		return "terra" # caminho
	var d_canal := absf(x - centro_canal(z))
	if d_canal < 2.0 and h < 1.1:
		return "areia"
	if z > 15.5 and h < 1.3:
		return "areia" # praia sul
	if h > 5.6:
		return "rocha"
	if h > 4.4:
		return "musgo" if Terreno._hash_bloco(x, z, 11.0) < 0.45 \
			else "rocha"
	if declive > 1.36:
		return "rocha"
	if declive > 0.68 and d_canal < 5.0:
		return "musgo"
	if Terreno._hash_bloco(x, z, 40.0) < 0.08:
		return "terra"
	return "grama"


static func _destino_lado(x: float, z: float, h: float,
		queda: float) -> String:
	var d_rota: float = _dist_rota(x, z)[0]
	if d_rota < 1.3 and queda < 2.04:
		return "terra"
	if queda >= 1.36 or h > 4.4:
		return "rocha"
	var d_canal := absf(x - centro_canal(z))
	if d_canal < 2.2 and h < 1.3 and queda < 0.68:
		return "areia"
	if d_canal < 4.5 and Terreno._hash_bloco(x, z, 23.0) < 0.35:
		return "musgo"
	return "terra"


static func _ao_topo(alturas: Array, i: int, j: int,
		ci: int, cj: int) -> float:
	var h: float = alturas[j][i]
	var altos := 0
	for dj in [-1, 0]:
		for di in [-1, 0]:
			var ni: int = ci + di
			var nj: int = cj + dj
			if ni == i and nj == j:
				continue
			if ni >= 0 and ni < N and nj >= 0 and nj < N \
					and float(alturas[nj][ni]) > h + 0.01:
				altos += 1
	return clampf(1.0 - 0.15 * float(altos), 0.55, 1.0)


static func dados() -> Dictionary:
	if _cache.has("migracao"):
		return _cache["migracao"]
	var alturas: Array = []
	for j in N:
		var linha: Array = []
		for i in N:
			linha.append(altura(-TAM * 0.5 + (float(i) + 0.5) * CEL,
				-TAM * 0.5 + (float(j) + 0.5) * CEL))
		alturas.append(linha)
	var c := Bloco.ConstrutorBloco.new()
	var metade := TAM * 0.5
	var expostas := 0
	var escondidas := 0
	var faces_continuas := 0
	for j in N:
		for i in N:
			var x0 := -metade + float(i) * CEL
			var z0 := -metade + float(j) * CEL
			var x1 := x0 + CEL
			var z1 := z0 + CEL
			var xc := x0 + CEL * 0.5
			var zc := z0 + CEL * 0.5
			var h: float = alturas[j][i]
			var declive := 0.0
			for viz in [[i - 1, j], [i + 1, j], [i, j - 1],
					[i, j + 1]]:
				if viz[0] >= 0 and viz[0] < N \
						and viz[1] >= 0 and viz[1] < N:
					declive = maxf(declive,
						absf(alturas[viz[1]][viz[0]] - h))
			var destino_topo := DESTINOS.find(
				_destino_topo(xc, zc, h, declive))
			var s := Vector2i(0, 0)
			if destino_topo not in CONTINUOS:
				s = Bloco._sorteio(i, j, 4, 0, destino_topo)
			else:
				faces_continuas += 1
			c.face(destino_topo, s.x, s.y,
				[Vector3(x0, h, z0), Vector3(x1, h, z0),
					Vector3(x1, h, z1), Vector3(x0, h, z1)],
				Vector3.UP,
				[_ao_topo(alturas, i, j, i, j),
					_ao_topo(alturas, i, j, i + 1, j),
					_ao_topo(alturas, i, j, i + 1, j + 1),
					_ao_topo(alturas, i, j, i, j + 1)])
			var lados := [
				[i + 1, j, Vector3.RIGHT,
					Vector3(x1, 0, z0), Vector3(x1, 0, z1)],
				[i - 1, j, Vector3.LEFT,
					Vector3(x0, 0, z1), Vector3(x0, 0, z0)],
				[i, j + 1, Vector3.BACK,
					Vector3(x1, 0, z1), Vector3(x0, 0, z1)],
				[i, j - 1, Vector3.FORWARD,
					Vector3(x0, 0, z0), Vector3(x1, 0, z0)],
			]
			for dir in lados.size():
				var lado: Array = lados[dir]
				var ni: int = lado[0]
				var nj: int = lado[1]
				var normal: Vector3 = lado[2]
				var pa: Vector3 = lado[3]
				var pb: Vector3 = lado[4]
				var hb := BASE_Y
				var dentro := ni >= 0 and ni < N \
					and nj >= 0 and nj < N
				if dentro:
					hb = alturas[nj][ni]
				if h - hb <= 0.001:
					escondidas += 1
					continue
				expostas += 1
				var destino := DESTINOS.find(
					_destino_lado(xc, zc, h, h - hb))
				if hb <= BASE_Y + 0.001:
					destino = 1
				if destino in CONTINUOS:
					faces_continuas += 1
					c.face(destino, 0, 0,
						[Vector3(pa.x, h, pa.z),
							Vector3(pb.x, h, pb.z),
							Vector3(pb.x, hb, pb.z),
							Vector3(pa.x, hb, pa.z)],
						normal, [1.0, 1.0, 0.82, 0.82])
					continue
				var y := h
				var fileira := 0
				while y > hb + 0.001:
					var yb := maxf(hb, y - Bloco.FILEIRA)
					var sf := Bloco._sorteio(i, j, dir, fileira,
						destino)
					var ao_pe := 0.80 if yb <= hb + 0.001 else 0.92
					c.face(destino, sf.x, sf.y,
						[Vector3(pa.x, y, pa.z),
							Vector3(pb.x, y, pb.z),
							Vector3(pb.x, yb, pb.z),
							Vector3(pa.x, yb, pa.z)],
						normal, [1.0, 1.0, ao_pe, ao_pe])
					y = yb
					fileira += 1
	var malha := c.malha()
	var resultado := {
		"malha": malha, "aabb": malha.get_aabb(),
		"faces": c.faces, "tris": c.faces * 2,
		"vertices": c.verts.size(), "alturas": alturas,
		"faces_destino": c.faces_destino,
		"variantes": c.variantes, "rotacoes": c.rotacoes,
		"expostas": expostas, "escondidas": escondidas,
		"faces_continuas": faces_continuas,
		"ao_media": c.ao_soma / float(maxi(c.verts.size(), 1)),
		"ao_min": c.ao_min,
	}
	_cache["migracao"] = resultado
	return resultado


static func dados_agua() -> Dictionary:
	if _cache.has("agua_migracao"):
		return _cache["agua_migracao"]
	var c := Terreno.Construtor.new()
	var z := -21.0
	var v := 0.0
	while z < 24.0:
		var z2 := minf(z + 0.5, 24.0)
		var cx0 := centro_canal(z)
		var cx1 := centro_canal(z2)
		var larg0 := 1.50 + 0.2 * sin(z * 0.5)
		var larg1 := 1.50 + 0.2 * sin(z2 * 0.5)
		var y0 := nivel_agua(z)
		var y1 := nivel_agua(z2)
		var a := Vector3(cx0 - larg0, y0, z)
		var b := Vector3(cx0 + larg0, y0, z)
		var cc := Vector3(cx1 + larg1, y1, z2)
		var d := Vector3(cx1 - larg1, y1, z2)
		var base := c.verts.size()
		var pontos := [a, b, cc, a, cc, d]
		var uvs_p := [Vector2(0, v), Vector2(1, v),
			Vector2(1, v + 0.5), Vector2(0, v),
			Vector2(1, v + 0.5), Vector2(0, v + 0.5)]
		for k in 6:
			c.verts.append(pontos[k])
			c.normals.append(Vector3.UP)
			c.uvs.append(Vector2(uvs_p[k].x, uvs_p[k].y * 0.55))
			c.uv2s.append(Vector2(4, 0))
			c.cores.append(Color(1, 1, 1, 1))
		c.indices.append_array([base, base + 1, base + 2,
			base + 3, base + 4, base + 5])
		c.tris["agua"] += 2
		v += 0.5
		z = z2
	var resultado := {"malha": c.malha(), "tris": c.tris["agua"]}
	_cache["agua_migracao"] = resultado
	return resultado


static func _caixa(pai: Node3D, nome: String, tamanho: Vector3,
		pos: Vector3, cor: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)
	return mi


static func _colisor_caixa(pai: Node3D, nome: String,
		tamanho: Vector3, pos: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = pos
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	corpo.add_child(cs)
	pai.add_child(corpo)


static func _ponte(pai: Node3D) -> void:
	# Ponte de tábuas sobre o canal na rota (z=4).
	var cx := centro_canal(4.0)
	var y := 1.05
	for k in range(-4, 5):
		_caixa(pai, "TabuaPonte%d" % (k + 4),
			Vector3(0.55, 0.12, 3.4),
			Vector3(cx + float(k) * 0.58, y, 4.0),
			Color(0.55, 0.40, 0.24))
	for vi in 2:
		var s := -1.0 if vi == 0 else 1.0
		_caixa(pai, "VigaPonte%d" % vi, Vector3(5.4, 0.16, 0.18),
			Vector3(cx, y - 0.12, 4.0 + s * 1.5),
			Color(0.42, 0.30, 0.18))
	_colisor_caixa(pai, "ColisorPonte", Vector3(5.4, 0.14, 3.4),
		Vector3(cx, y, 4.0))


static func _destrocos(pai: Node3D) -> void:
	# Destroços do avião na praia sul, junto ao spawn.
	var base := Vector3(DESTROCOS.x, altura(DESTROCOS.x, DESTROCOS.z),
		DESTROCOS.z)
	var raiz := Node3D.new()
	raiz.name = "Destrocos"
	raiz.position = base
	raiz.rotation.y = 0.6
	pai.add_child(raiz)
	var fuselagem := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.85
	cilindro.bottom_radius = 1.0
	cilindro.height = 5.2
	cilindro.radial_segments = 12
	fuselagem.mesh = cilindro
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.84, 0.86)
	mat.roughness = 0.55
	fuselagem.material_override = mat
	fuselagem.position = Vector3(0, 0.95, 0)
	fuselagem.rotation.z = PI * 0.5
	fuselagem.rotation.y = 0.12
	raiz.add_child(fuselagem)
	_caixa(raiz, "FaixaDestrocos", Vector3(5.0, 0.35, 0.1),
		Vector3(0, 1.15, 0.92), Color(0.90, 0.45, 0.15))
	_caixa(raiz, "AsaDestrocos", Vector3(3.4, 0.14, 1.5),
		Vector3(0.4, 0.35, 2.2), Color(0.70, 0.72, 0.75),
		Vector3(0.15, -0.4, 0.1))
	_caixa(raiz, "CaudaDestrocos", Vector3(0.14, 1.6, 1.1),
		Vector3(-2.7, 1.7, 0), Color(0.90, 0.45, 0.15),
		Vector3(0, 0, 0.35))
	_colisor_caixa(raiz, "ColisorDestrocos",
		Vector3(5.4, 1.9, 2.0), Vector3(0, 0.95, 0))


static func _recursos(pai: Node3D) -> Dictionary:
	# Recursos redistribuídos na parte baixa e encostas:
	# palmeiras/coqueiros (madeira/folhas), rochas (pedra/
	# minério) e arbustos novos (folhas/galhos), fora da
	# rota, do canal, dos platôs e das zonas de construção.
	var contagem := {"palmeiras": 0, "coqueiros": 0,
		"rochas": 0, "arbustos": 0}
	var alturas: Array = dados()["alturas"]
	for j in range(2, N - 2, 4):
		for i in range(2, N - 2, 4):
			var x := -TAM * 0.5 + (float(i) + 0.5) * CEL
			var z := -TAM * 0.5 + (float(j) + 0.5) * CEL
			var h: float = alturas[j][i]
			if h > 4.2 or h < 0.75:
				continue
			if _dist_rota(x, z)[0] < 2.2:
				continue
			if absf(x - centro_canal(z)) < 3.2:
				continue
			if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 2.0 \
					or _dist_rect(Vector2(x, z), PLATO_OBELISCO) < 2.0:
				continue
			var na_zona := false
			for zona in ZONAS_CONSTRUCAO:
				if Vector2(x, z).distance_to(zona[0]) < float(zona[1]):
					na_zona = true
			if na_zona:
				continue
			var declive := 0.0
			for viz in [[i - 1, j], [i + 1, j], [i, j - 1],
					[i, j + 1]]:
				declive = maxf(declive,
					absf(alturas[viz[1]][viz[0]] - h))
			var r := Terreno._hash(i * 5.3 + 9.0, j * 3.9)
			var pos := Vector3(x, h, z)
			if declive < 0.34 and r < 0.11:
				var visual := Node3D.new()
				pai.add_child(visual)
				if z > 12.0:
					Coqueiro.construir(visual, pos)
					contagem["coqueiros"] += 1
				else:
					Palmeira.construir(visual, pos)
					contagem["palmeiras"] += 1
			elif declive < 0.5 and r >= 0.11 and r < 0.17:
				Arbusto.construir(pai, 0, pos)
				contagem["arbustos"] += 1
			elif declive >= 0.34 and declive < 1.02 and r < 0.14:
				Rocha.construir(pai, pos, r < 0.08)
				contagem["rochas"] += 1
	return contagem



# ---------- texturas das ruínas (prévia, 2026-12-15) ----------
## Causa do defeito visto pelo Marcelo: o templo já era
## texturizado por etiqueta (templo_*.png), mas tudo o que
## ficou fora das etiquetas fundia numa malha só de cor por
## vértice (RuinasNovasFusao): muro do terraço, paredes
## quebradas, colunas-marco, praça/passeios, pátio de areia,
## pedestais dos espelhos, altar do Cristal do Sol, placa,
## escombros, arbustos, juntas do piso, nichos, urnas e
## musgo liso; e bloco/portão/aros/disco dos espelhos/
## janela redonda/ponte usavam cor lisa. Correção no método
## híbrido aprovado, só na prévia (produção intacta):
## contínuo no espaço do mundo para muro/paredes/praça/
## pedestais (a textura atravessa as peças, sem reiniciar
## por bloco), folha do atlas do arbusto para vegetação,
## bronze/metal para aros, placa e disco dos espelhos,
## madeira por face nas tábuas da ponte. Ficam lisos de
## propósito, por serem luz/cristal/espelho/livro: cristais
## emissivos, símbolos, barreira de luz, feixes, halo,
## claraboia e o Livro da Luz. Na aplicação real esta
## passagem entra no livro_templo.gd por etiquetas, como o
## templo; aqui ela reparte a malha fundida por destino
## (cor de origem) sem tocar em geometria/colisores/feixe.

# [cor de origem, destino, textura, modo UV, escala,
#  tinta, emissão]
const DESTINOS_RUINAS := [
	[Color(0.62, 0.60, 0.55), "praca_piso", "templo_piso",
		"mundo", 0.5, Color(0.82, 0.78, 0.68), 0.0],
	[Color(0.93, 0.86, 0.68), "patio_piso", "templo_piso",
		"mundo", 0.5, Color(0.82, 0.78, 0.68), 0.0],
	[Color(0.45, 0.47, 0.52), "muro_tijolo", "templo_tijolo",
		"mundo", 0.45, Color(0.92, 0.94, 1.0), 0.0],
	[Color(0.42, 0.44, 0.50), "portao_tijolo", "templo_tijolo",
		"mundo", 0.45, Color(0.90, 0.92, 1.0), 0.0],
	[Color(0.58, 0.59, 0.63), "pedra_clara",
		"templo_pedra_irregular", "mundo", 0.5,
		Color(1.0, 1.0, 1.0), 0.0],
	[Color(0.38, 0.39, 0.44), "pedra_escura",
		"templo_pedra_irregular", "mundo", 0.5,
		Color(0.58, 0.60, 0.66), 0.0],
	[Color(0.35, 0.52, 0.22), "musgo", "templo_tijolo_musgo",
		"mundo", 0.45, Color(1.0, 1.0, 1.0), 0.0],
	# Vegetação do templo (auditoria 2026-12-15): a folha
	# quase uniforme da árvore + tinta escura lia como esfera
	# verde lisa. Agora folha/galho são as células do atlas do
	# arbusto novo (textura do Marcelo, cor preservada), com
	# UV dentro da célula e margem anti-sangramento.
	[Color(0.32, 0.58, 0.18), "arbusto_folha", "arbusto_atlas",
		"primitiva_folha", 2.0, Color(1.0, 1.0, 1.0), 0.0],
	[Color(0.30, 0.45, 0.18), "vinha_galho", "arbusto_atlas",
		"primitiva_galho", 2.0, Color(0.92, 0.88, 0.80), 0.0],
	[Color(0.38, 0.60, 0.22), "vinha_folha", "arbusto_atlas",
		"primitiva_folha", 2.0, Color(0.96, 1.0, 0.92), 0.0],
	[Color(0.62, 0.45, 0.22), "bronze", "templo_bronze_placa",
		"primitiva", 1.0, Color(1.0, 0.95, 0.80), 0.12],
	[Color(1.0, 0.78, 0.28), "dourado", "templo_bronze_placa",
		"primitiva", 1.0, Color(1.0, 0.82, 0.35), 0.35],
	[Color(0.55, 0.42, 0.30), "urna_barro",
		"templo_pedra_irregular", "primitiva", 2.0,
		Color(0.92, 0.56, 0.38), 0.0],
	[Color(0.62, 0.42, 0.95), "cristal_roxo",
		"puzzle_gema_estrela", "primitiva", 1.2,
		Color(0.78, 0.55, 1.0), 0.55],
]
const LISOS_INTENCIONAIS := ["CristalDoSol", "CristalJanela",
	"SimboloCor", "MalhaSimbolo", "BarreiraLuzTemplo",
	"HaloLuz", "CorpoLivro", "Pagina", "CapaSuperior",
	"FeixeLuz", "FeixeLuzVertical", "LuzClaraboia",
	"PilarRecompensa", "FeixeLuzSegmento"]

# Arbustos-esfera das ruínas/templo (centros no espaço do
# livro_templo.gd): substituídos por tufos do arbusto novo
# nas mesmas posições e pegada (~1,27 x 0,88 m).
const ARBUSTOS_TEMPLO := [
	Vector3(39.8, 1.0, 0.8), Vector3(55.0, 1.0, 5.8),
	Vector3(52.8, 1.0, -6.2), Vector3(40.0, 1.0, 6.1),
]

static var _mats_ruinas := {}


static func _material_destino(destino: Array,
		fade := false) -> StandardMaterial3D:
	var nome: String = destino[1] + ("_fade" if fade else "")
	if _mats_ruinas.has(nome):
		return _mats_ruinas[nome]
	var mat := StandardMaterial3D.new()
	if String(destino[2]) != "":
		mat.albedo_texture = load("res://materiais/texturas/"
			+ String(destino[2]) + ".png")
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	if String(destino[1]) in ["arbusto_folha", "vinha_folha",
			"vinha_galho"]:
		# Pixel legível da família do arbusto, sem borrar.
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	else:
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if fade:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority = 1
	if float(destino[6]) > 0.0:
		mat.emission_enabled = true
		mat.emission = destino[5]
		mat.emission_energy_multiplier = float(destino[6])
	_mats_ruinas[nome] = mat
	return mat


static func _destino_da_cor(cor: Color) -> Array:
	var melhor: Array = []
	var melhor_d := 999.0
	for destino in DESTINOS_RUINAS:
		var origem: Color = destino[0]
		var d := absf(cor.r - origem.r) + absf(cor.g - origem.g) \
			+ absf(cor.b - origem.b)
		if d < melhor_d:
			melhor_d = d
			melhor = destino
	return melhor if melhor_d < 0.03 else []


static func _tinta_variada(destino: Array, mundo: Vector3,
		local: Vector3) -> Color:
	# Variação contínua de tom + musgo junto ao chão nas
	# pedras, em manchas de 0,5 m no espaço do mundo (não
	# por peça), para o muro não ler como folha única lisa.
	var tinta: Color = destino[5]
	var nome: String = destino[1]
	if nome in ["muro_tijolo", "portao_tijolo", "pedra_clara",
			"pedra_escura", "praca_piso"]:
		var celula := Vector3(floorf(mundo.x * 2.0),
			floorf(mundo.y * 2.0), floorf(mundo.z * 2.0))
		var h := absf(sin(celula.x * 12.9898 + celula.y * 78.233
			+ celula.z * 37.719) * 43758.5453)
		h = h - floorf(h)
		var brilho := lerpf(0.90, 1.04, h)
		tinta = Color(minf(tinta.r * brilho, 1.0),
			minf(tinta.g * brilho, 1.0),
			minf(tinta.b * brilho, 1.0))
		if local.y < 1.75 and h < 0.32:
			tinta = tinta.lerp(Color(0.68, 0.90, 0.60), 0.38)
	tinta.a = 1.0
	return tinta


static func _texturizar_fundida(mi: MeshInstance3D,
		fade := false) -> Dictionary:
	# Reparte a malha fundida de cor por vértice em superfícies
	# por destino texturizado, sem mexer em vértices, normais
	# nem índices (geometria, colisores e feixe intactos).
	var stats := {"tris": 0, "destinos": {}, "desconhecidos": 0,
		"degenerados": 0, "invertidos": 0, "alfa_ok": true,
		"arbustos_esfera_removidos": 0}
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return stats
	var arr := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uvs_orig: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		for i in verts.size():
			indices.append(i)
	var origem := mi.global_transform.origin \
		if mi.is_inside_tree() else mi.position
	var grupos := {}
	for t in range(0, indices.size(), 3):
		# Polos das esferas primitivas geram triângulos de
		# área zero na fusão original: removidos aqui.
		var pa0 := verts[indices[t]]
		var pb0 := verts[indices[t + 1]]
		var pc0 := verts[indices[t + 2]]
		if (pb0 - pa0).cross(pc0 - pa0).length() < 0.0000001:
			stats["degenerados"] = int(stats["degenerados"]) + 1
			continue
		var destino := _destino_da_cor(cores[indices[t]])
		if destino.is_empty():
			stats["desconhecidos"] = int(stats["desconhecidos"]) + 1
			continue
		var nome: String = destino[1]
		if nome == "arbusto_folha" and not fade:
			# Esfera antiga sai; entra tufo do arbusto novo
			# na mesma posição (ver _arbustos_templo).
			stats["arbustos_esfera_removidos"] = int(
				stats["arbustos_esfera_removidos"]) + 1
			continue
		if not grupos.has(nome):
			grupos[nome] = {"destino": destino, "verts": [],
				"normais": [], "uvs": [], "cores": [],
				"indices": []}
		var g: Dictionary = grupos[nome]
		var a := verts[indices[t]]
		var b := verts[indices[t + 1]]
		var cc := verts[indices[t + 2]]
		var cruz := (b - a).cross(cc - a)
		if cruz.dot(normais[indices[t]]) >= 0.0:
			stats["invertidos"] = int(stats["invertidos"]) + 1
		for k in 3:
			var idx := indices[t + k]
			var v := verts[idx]
			var mundo := v + origem
			var normal := normais[idx]
			var modo: String = destino[3]
			var escala: float = destino[4]
			var uv: Vector2
			if modo.begins_with("mundo"):
				var an := normal.abs()
				if an.y >= an.x and an.y >= an.z:
					uv = Vector2(mundo.x, mundo.z)
				elif an.x >= an.z:
					uv = Vector2(mundo.z, mundo.y)
				else:
					uv = Vector2(mundo.x, mundo.y)
				uv *= escala
				if modo == "mundo_areia":
					# tex_areia é atlas topo|lado: só a
					# metade do topo, sem sangrar p/ o lado.
					# Metade lisa salpicada (a outra tem
					# listras diagonais que leem madeira).
					uv.x = 0.5 + fposmod(uv.x, 1.0) * 0.5
			elif modo in ["primitiva_folha", "primitiva_galho"]:
				# Célula folha (0) ou galho (1) do atlas do
				# arbusto, repetida dentro da célula com
				# margem de ~1,5 px: sem sangrar p/ vizinha
				# nem costura de atlas no polo da esfera.
				var celula := 0.0 if modo == "primitiva_folha" \
					else 1.0
				uv = Vector2(
					(celula + 0.006 + fposmod(
						uvs_orig[idx].x * escala, 1.0) * 0.988) / 3.0,
					0.006 + fposmod(
						uvs_orig[idx].y * escala, 1.0) * 0.988)
			else:
				uv = uvs_orig[idx] * escala
			g["indices"].append(g["verts"].size())
			g["verts"].append(v)
			g["normais"].append(normal)
			g["uvs"].append(uv)
			g["cores"].append(_tinta_variada(destino, mundo, v))
		stats["tris"] = int(stats["tris"]) + 1
		stats["destinos"][nome] = int(
			stats["destinos"].get(nome, 0)) + 1
	var malha := ArrayMesh.new()
	for nome in grupos:
		var g: Dictionary = grupos[nome]
		var saida: Array = []
		saida.resize(Mesh.ARRAY_MAX)
		saida[Mesh.ARRAY_VERTEX] = PackedVector3Array(g["verts"])
		saida[Mesh.ARRAY_NORMAL] = PackedVector3Array(g["normais"])
		saida[Mesh.ARRAY_TEX_UV] = PackedVector2Array(g["uvs"])
		saida[Mesh.ARRAY_COLOR] = PackedColorArray(g["cores"])
		saida[Mesh.ARRAY_INDEX] = PackedInt32Array(g["indices"])
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, saida)
		malha.surface_set_material(malha.get_surface_count() - 1,
			_material_destino(g["destino"], fade))
	mi.mesh = malha
	mi.material_override = null
	return stats


static func _texturizar_simples(mi: MeshInstance3D, textura: String,
		tinta: Color, uv_escala: Vector3, metalico := 0.0,
		rugosidade := 0.8, emissao := 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://materiais/texturas/"
		+ textura + ".png")
	mat.albedo_color = tinta
	mat.uv1_scale = uv_escala
	mat.metallic = metalico
	mat.roughness = rugosidade
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = tinta
		mat.emission_energy_multiplier = emissao
	mi.material_override = mat


static func _inventario_texturas(raiz_no: Node) -> Dictionary:
	# Conta MeshInstances texturizadas x lisas (intencionais
	# ou não) numa subárvore, para a auditoria fechar.
	var inv := {"texturizadas": 0, "lisas_intencionais": [],
		"lisas_indevidas": []}
	var pilha: Array = [raiz_no]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			var texturizada := false
			if mi.material_override is StandardMaterial3D:
				texturizada = (mi.material_override \
					as StandardMaterial3D).albedo_texture != null
			elif mi.material_override is ShaderMaterial:
				texturizada = (mi.material_override \
					as ShaderMaterial).get_shader_parameter(
					"albedo_texture") != null
			elif mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					var m := mi.mesh.surface_get_material(s)
					if m is StandardMaterial3D and (m \
							as StandardMaterial3D).albedo_texture != null:
						texturizada = true
			if texturizada:
				inv["texturizadas"] = int(inv["texturizadas"]) + 1
			elif String(mi.name) in LISOS_INTENCIONAIS \
				or String(mi.name).begins_with("FeixeLuzSegmento"):
				inv["lisas_intencionais"].append(String(mi.name))
			else:
				inv["lisas_indevidas"].append(String(mi.name))
		for filho in no.get_children():
			pilha.append(filho)
	return inv


static func _arbustos_templo(livro: Node) -> Dictionary:
	# Substitui as 4 esferas lisas por tufos do arbusto novo
	# (folha do Marcelo, galhos e frutinhas), mesma posição e
	# pegada da esfera antiga: 1,27 m de largura, 0,88 m de
	# altura, base no chão das ruínas (y=1,0 local).
	var dados: Dictionary = Arbusto.dados(0)
	var aabb: AABB = dados["aabb"]
	var tris_folha := int(dados["tris"]["folha"])
	var rotacoes := [0.4, 2.2, 4.1, 5.5]
	for i in ARBUSTOS_TEMPLO.size():
		var mi := MeshInstance3D.new()
		mi.name = "ArbustoTemplo%d" % (i + 1)
		mi.mesh = dados["malha"]
		var mat_arbusto: ShaderMaterial = \
			Arbusto.material().duplicate()
		# Instância reduzida: compensa o UV para o pixel da
		# folha manter o tamanho do arbusto inteiro.
		mat_arbusto.set_shader_parameter("uv_escala", 0.52)
		mi.material_override = mat_arbusto
		mi.position = ARBUSTOS_TEMPLO[i]
		mi.rotation.y = rotacoes[i]
		mi.scale = Vector3(0.52, 0.88 / aabb.size.y, 0.52)
		livro.add_child(mi)
	return {"quantidade": ARBUSTOS_TEMPLO.size(),
		"tris_folha_cada": tris_folha,
		"aabb_origem": aabb}


static func texturizar_ruinas(livro: Node, raiz: Node3D) -> Dictionary:
	var antes := _inventario_texturas(livro)
	var stats := {"antes": antes, "fundidas": {},
		"destinos": {}, "tris": 0, "desconhecidos": 0,
		"degenerados": 0, "invertidos": 0}
	for caminho in ["RuinasNovasFusao", "BlocoEmpurravel/Bloco",
			"PortaoPedra/PortaoLaje"]:
		var mi := livro.get_node_or_null(caminho) as MeshInstance3D
		if mi == null:
			continue
		var st := _texturizar_fundida(mi)
		stats["fundidas"][caminho] = st
		stats["tris"] = int(stats["tris"]) + int(st["tris"])
		stats["desconhecidos"] = int(stats["desconhecidos"]) \
			+ int(st["desconhecidos"])
		stats["degenerados"] = int(stats["degenerados"]) \
			+ int(st["degenerados"])
		stats["invertidos"] = int(stats["invertidos"]) \
			+ int(st["invertidos"])
		for nome in st["destinos"]:
			stats["destinos"][nome] = int(
				stats["destinos"].get(nome, 0)) \
				+ int(st["destinos"][nome])
	# Arbustos do templo/ruínas em tufos (esferas removidas
	# da malha fundida acima).
	var arbustos := _arbustos_templo(livro)
	stats["arbustos_templo"] = arbustos
	stats["destinos"]["arbusto_folha"] = int(
		arbustos["quantidade"]) * int(arbustos["tris_folha_cada"])
	# Vinhas pendentes com fade: caule e folha repartidos por
	# destino (galho/folha do atlas do arbusto), materiais
	# transparentes registados na lista de fade do templo,
	# para o alfa continuar a ser animado com o Nino dentro.
	var plantas := livro.get_node_or_null("TemploPlantasFade") \
		as MeshInstance3D
	if plantas != null:
		var mat_antigo: Material = plantas.material_override
		var st_plantas := _texturizar_fundida(plantas, true)
		stats["fundidas"]["TemploPlantasFade"] = st_plantas
		for nome in st_plantas["destinos"]:
			stats["destinos"][nome] = int(
				stats["destinos"].get(nome, 0)) \
				+ int(st_plantas["destinos"][nome])
		var mats_fade: Array = livro.get("_mats_fade_templo")
		if mat_antigo != null:
			mats_fade.erase(mat_antigo)
		for sup in plantas.mesh.get_surface_count():
			var m := plantas.mesh.surface_get_material(sup)
			if m != null and m not in mats_fade:
				mats_fade.append(m)
		livro.set("_mats_fade_templo", mats_fade)
	# Sprites de trepadeira: versões sem halo branco e com
	# borda de alfa endurecida (produção intacta).
	var pilha_trep: Array = [livro]
	while not pilha_trep.is_empty():
		var filho: Node = pilha_trep.pop_back()
		for neto in filho.get_children():
			pilha_trep.append(neto)
		# Nomes duplicados viram @MeshInstance3D@N: identifica
		# pelo caminho da textura, não pelo nome.
		if filho is MeshInstance3D:
			var mi_trep := filho as MeshInstance3D
			var mat_trep := mi_trep.material_override \
				as StandardMaterial3D
			if mat_trep != null and mat_trep.albedo_texture != null \
					and "templo_trepadeira" in mat_trep \
					.albedo_texture.resource_path:
				var caminho_tex := mat_trep.albedo_texture \
					.resource_path
				mat_trep.albedo_texture = load(caminho_tex \
					.replace(".png", "_previa.png"))
				mat_trep.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	# Peças simples lisas: janela, aros, discos, placa-runa.
	var janela := livro.get_node_or_null("JanelaRedonda") \
		as MeshInstance3D
	if janela != null:
		_texturizar_simples(janela, "templo_pedra_irregular",
			Color(0.72, 0.74, 0.80), Vector3(3, 1, 1))
	var aro_sol := livro.get_node_or_null("AroCristalSol") \
		as MeshInstance3D
	if aro_sol != null:
		_texturizar_simples(aro_sol, "templo_bronze_placa",
			Color(1.0, 0.90, 0.70), Vector3(4, 1, 1), 0.35, 0.5)
	var runa := livro.get_node_or_null("PlacaRuna") \
		as MeshInstance3D
	if runa != null:
		_texturizar_simples(runa, "templo_bronze_placa",
			Color(1.0, 0.85, 0.40), Vector3(2, 1, 1), 0.3, 0.45,
			0.5)
	for nome_espelho in ["EspelhoLua", "EspelhoEstrela",
			"EspelhoSol"]:
		var disco := livro.get_node_or_null(
			nome_espelho + "/Pivo/Disco") as MeshInstance3D
		if disco != null:
			# Espelho: metal polido com a textura do metal,
			# tinta azul-clara e brilho próprio moderado.
			_texturizar_simples(disco, "mesa_metal",
				Color(0.82, 0.92, 1.0), Vector3(1, 1, 1),
				0.65, 0.25, 0.35)
		var aro := livro.get_node_or_null(
			nome_espelho + "/Pivo/Aro") as MeshInstance3D
		if aro != null:
			_texturizar_simples(aro, "templo_bronze_placa",
				Color(1.0, 0.90, 0.70), Vector3(4, 1, 1),
				0.35, 0.5)
	# Ponte e destroços da prévia (madeira/metal por face).
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			var nome := String(mi.name)
			if nome.contains("TabuaPonte"):
				_texturizar_simples(mi, "tex_madeira",
					Color(0.82, 0.72, 0.62), Vector3(1, 1, 1))
			elif nome.contains("VigaPonte"):
				_texturizar_simples(mi, "templo_madeira",
					Color(0.85, 0.78, 0.70), Vector3(3, 1, 1))
			elif nome == "FaixaDestrocos" \
					or nome == "CaudaDestrocos":
				_texturizar_simples(mi, "mesa_metal",
					Color(0.95, 0.55, 0.25), Vector3(2, 1, 1),
					0.4, 0.55)
			elif nome == "AsaDestrocos":
				_texturizar_simples(mi, "mesa_metal",
					Color(0.85, 0.87, 0.90), Vector3(2, 1, 1),
					0.4, 0.55)
		for filho in no.get_children():
			pilha.append(filho)
	var destrocos := raiz.get_node_or_null("Destrocos")
	if destrocos != null:
		for filho in destrocos.get_children():
			if filho is MeshInstance3D and String(filho.name) \
					not in ["FaixaDestrocos", "AsaDestrocos",
					"CaudaDestrocos"]:
				_texturizar_simples(filho, "mesa_metal",
					Color(0.92, 0.94, 0.96), Vector3(3, 1, 1),
					0.4, 0.55)
	# Feixes e raios nascem sem nome no livro_templo.gd:
	# são luz emissiva translúcida intencional.
	var pilha_luz: Array = [livro]
	while not pilha_luz.is_empty():
		var no_luz: Node = pilha_luz.pop_back()
		if no_luz is MeshInstance3D and String(no_luz.name) \
				.begins_with("@MeshInstance3D"):
			var mi_luz := no_luz as MeshInstance3D
			var m_luz: Material = mi_luz.material_override
			if m_luz == null and mi_luz.mesh != null \
					and mi_luz.mesh.get_surface_count() > 0:
				m_luz = mi_luz.mesh.surface_get_material(0)
			if m_luz is StandardMaterial3D and (m_luz \
					as StandardMaterial3D).emission_enabled:
				no_luz.name = "FeixeLuzSegmento"
		for filho_luz in no_luz.get_children():
			pilha_luz.append(filho_luz)
	stats["depois"] = _inventario_texturas(livro)
	return stats


static func construir(pai: Node3D, nino: CharacterBody3D,
		canvas: CanvasLayer, recursos: Node,
		main_node: Node) -> Dictionary:
	var raiz := Node3D.new()
	raiz.name = "MigracaoPrevia"
	pai.add_child(raiz)
	var terreno := MeshInstance3D.new()
	terreno.name = "TerrenoMigracao"
	terreno.mesh = dados()["malha"]
	terreno.material_override = Hibrido.material()
	raiz.add_child(terreno)
	Hibrido.aplicar_estacao("primavera")
	var agua := MeshInstance3D.new()
	agua.name = "AguaMigracao"
	agua.mesh = dados_agua()["malha"]
	# O fade das pontas do shader nasceu para o canal do
	# terreno híbrido 24x24 (z de -9,5 a 12); na migração
	# o canal corre de borda a borda, por isso o fade vai
	# para fora do terreno num material duplicado (o
	# partilhado da prévia híbrida fica intacto).
	var mat_agua: ShaderMaterial = Hibrido.material_agua().duplicate()
	mat_agua.set_shader_parameter("fade_inicio_a", -24.5)
	mat_agua.set_shader_parameter("fade_inicio_b", -23.5)
	mat_agua.set_shader_parameter("fade_fim_a", 24.5)
	mat_agua.set_shader_parameter("fade_fim_b", 25.5)
	agua.material_override = mat_agua
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(agua)
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoMigracao"
	var forma := HeightMapShape3D.new()
	forma.map_width = N + 1
	forma.map_depth = N + 1
	var mapa := PackedFloat32Array()
	for j in N + 1:
		for i in N + 1:
			mapa.append(altura(-TAM * 0.5 + float(i) * CEL,
				-TAM * 0.5 + float(j) * CEL))
	forma.map_data = mapa
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	colisor.scale = Vector3(CEL, 1.0, CEL)
	corpo.add_child(colisor)
	raiz.add_child(corpo)
	_ponte(raiz)
	_destrocos(raiz)
	var contagem := _recursos(raiz)
	# Ruínas + templo reais deslocados para o platô.
	var suporte := Node3D.new()
	suporte.name = "SuporteRuinas"
	suporte.position = DESLOC_RUINAS
	raiz.add_child(suporte)
	var livro = preload("res://scripts/livro_templo.gd").new()
	livro.name = "LivroTemploMigracao"
	suporte.add_child(livro)
	livro.setup(nino, canvas, recursos, main_node)
	# O monolito construído junto às ruínas sai daqui e
	# renasce na colina do outro lado do vale.
	var monolito_antigo: Node = livro.get_node_or_null("Monolito")
	if monolito_antigo != null:
		livro.remove_child(monolito_antigo)
		monolito_antigo.queue_free()
	# Texturas das ruínas resolvidas na prévia (muro, praça,
	# colunas, pedestais, bloco, portão, espelhos, ponte).
	var texturas_ruinas := texturizar_ruinas(livro, raiz)
	var construtor = Monolito.new()
	var solidos_obelisco: Array = construtor.construir(raiz,
		OBELISCO_POS)
	return {"raiz": raiz, "terreno": terreno, "agua": agua,
		"corpo": corpo, "livro": livro, "suporte": suporte,
		"recursos": contagem, "solidos_obelisco": solidos_obelisco,
		"texturas_ruinas": texturas_ruinas}
