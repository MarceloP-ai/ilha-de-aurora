extends RefCounted
## Terreno de produção da migração aprovada pelo Marcelo
## (2026-12-16, com chunks de 8 m, LOD de vegetação e
## correção da Poeira): terreno híbrido 48x48 m com
## montanha, vale e canal; ruínas "Os Três Espelhos" +
## templo no platô do topo da montanha (livro_templo.gd
## com origem deslocada para o platô, coordenadas locais
## e save do bloco preservados); obelisco/monolito na
## colina do outro lado do vale; spawn no bote salva-vidas e destroços do cruzeiro na
## praia sul; recursos redistribuídos e zonas planas de
## construção na parte baixa. Substitui a ilha GridMap
## 60x60 e o setor +46 X. Anexo leste do Pequeno Bosque
## (opcao B aprovada 2026-12-16): 16x24 m em L
## (x 24..40, z -24..0), mesmo terreno hibrido em
## chunks de 8 m (36 + 6 = 42), costura subivel na
## borda x=24 e entrada a oeste por z~-12, a norte do
## plato do obelisco. Recursos atuais nao mudam: os
## candidatos continuam dentro dos 48x48 originais.

const Hibrido := preload("res://scripts/terreno_hibrido.gd")
const Monolito := preload("res://scripts/monolito.gd")
const TabelaPosicoes := preload(
	"res://scripts/posicoes_recursos_tabela.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")

const TAM := 48.0
const CEL := 0.5
const N := 96
# Grelha total com anexo: x -24..40 (128 celulas),
# z -24..24 (96); celulas x>=24 e z>=0 nao existem (L).
const NX := 128
const NZ := 96
const ANEXO_BOSQUE := Rect2(24.0, -24.0, 16.0, 24.0)
const BASE_Y := -1.6
const DESTINOS := Hibrido.DESTINOS
const CONTINUOS := Hibrido.CONTINUOS

# Platô das ruínas no topo da montanha (noroeste).
# Correção 2026-12-16: o conjunto real das ruínas
# (praça + templo + muros + arbustos) mede ~17,8 x
# 23,2 m em planta (x -22,54..-4,74, z -22,8..0,4) e
# transbordava o platô antigo de 16 x 20 m por todos
# os lados — piso visual sem terreno por baixo e queda
# junto ao espelho Lua. Platô ampliado para cobrir o
# conjunto inteiro com margem.
const PLATO_RUINAS := Rect2(-23.0, -23.2, 18.7, 24.0)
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
# Ponte em arco de madeira (posicao corrigida 2026-12-19):
# atravessa o canal perpendicularmente a tangente em z=3,
# ligando o inicio da rampa das ruinas ao caminho do
# obelisco. Centro no centro do canal, vao de 6,0 m.
const PONTE_CENTRO := Vector2(4.609317, 3.0)
const PONTE_EIXO := Vector2(0.919936, -0.392069)
const PONTE_LATERAL := Vector2(0.392069, 0.919936)
const PONTE_MEIO_VAO := 3.0
const PONTE_Y_OESTE := 1.12
const PONTE_Y_LESTE := 1.27
const PONTE_ELEVACAO := 0.62
const PONTE_LARGURA := 3.2

const SPAWN := Vector3(-2.5, 0.0, 19.0) # margem oeste do canal
const DESTROCOS := Vector3(-6.5, 0.0, 19.0) # casco do cruzeiro
# Zonas planas de construção na parte baixa (centro, raio).
const ZONAS_CONSTRUCAO := [
	[Vector2(-9.0, 11.5), 4.5, 1.36], [Vector2(11.0, 12.0), 4.5, 1.36],
	[Vector2(-16.5, 9.5), 4.0, 1.70], [Vector2(13.0, 8.5), 3.5, 1.36],
]
# Rota principal auditável: spawn -> destroços -> vale ->
# ponte -> obelisco -> vale -> subida -> praça -> templo.
# [x, z] com altura da função do terreno (corredor
# aplanado em rampa suave ao longo da rota).
const ROTA := [
	[-2.5, 19.0], [-1.0, 17.8], [-2.6, 16.2], [-1.0, 15.5],
	[3.5, 12.0], [2.0, 8.2], [0.56, 4.73], [1.85, 4.18],
	[4.61, 3.0], [7.37, 1.82], [7.6, 0.6], [7.8, -0.8],
	[9.0, -1.6], [10.8, -2.8], [11.2, -4.0],
	[7.8, -0.8], [7.6, 0.6], [7.37, 1.82], [4.61, 3.0],
	[1.85, 4.18], [0.8, 2.0], [-0.7, -1.2], [-1.8, -4.0],
	[-3.6, -6.6], [-5.0, -2.2], [-6.0, -2.2], [-13.0, -6.5],
]
# Alturas-alvo da rota nos pontos de subida (índice ->
# altura); nos restantes vale a altura natural do relevo.
const ROTA_ALTURAS := {
	0: 0.85, 1: 0.90, 2: 0.94, 3: 1.02, 4: 1.10, 5: 1.15,
	6: 1.12, 7: 1.12, 8: 1.815, 9: 1.27, 10: 1.35, 11: 1.7,
	12: 3.2, 13: PLATO_OBELISCO_Y, 14: PLATO_OBELISCO_Y,
	15: 1.7, 16: 1.35, 17: 1.27, 18: 1.815, 19: 1.12,
	20: 1.19, 21: 2.55, 22: 4.25, 23: 5.80,
	24: PLATO_RUINAS_Y, 25: PLATO_RUINAS_Y,
	26: PLATO_RUINAS_Y,
}
# Rampa física de subida às ruínas (correção 2026-12-16):
# a rota antiga atravessava o canal em vau e apontava a
# pontos que o platô alargado engoliu; o aplanamento do
# platô, aplicado por último, transformava a face leste
# numa parede de ~54 graus e o Nino (sem step-up)
# não subia. A rampa em zigue-
# zague pela face leste tem declives de 29-57% (16-30
# graus), núcleo de ~3,2 m e entrada leste da praça a
# z=-2,2 (vão entre a parede este e o arbusto). É
# aplicada DEPOIS do platô e do canal, para o corredor
# não ser escavado de volta.
# [x, z, altura-alvo]
const RAMPA_RUINAS := [
	[1.85, 4.18, 1.12], [0.8, 2.0, 1.19], [-0.7, -1.2, 2.55],
	[-1.8, -4.0, 4.25], [-3.6, -6.6, 5.80],
	[-5.0, -2.2, PLATO_RUINAS_Y],
	[-6.0, -2.2, PLATO_RUINAS_Y],
]
# Corredor de relevo/textura/recursos congelado na rota
# anterior à rampa: _dist_rota alimenta o aplanamento
# base, a textura de caminho e a exclusão/pontuação dos
# recursos. Trocar a ROTA inteira nesse cálculo
# redistribuía 32 dos 106 nós pela ilha; com o corredor
# congelado, só a rampa (exclusão própria) mexe nos nós
# que estavam em cima dela. A ROTA acima é a rota física
# auditável atual.
const CORREDOR_TERRENO := [
	[-2.5, 19.0], [-1.0, 17.8], [-2.6, 16.2], [-1.0, 15.5],
	[3.5, 12.0], [5.0, 8.0], [5.0, 4.0], [6.5, 0.5],
	[7.8, -0.8], [9.0, -1.6], [10.8, -2.8], [11.2, -4.0],
	[7.8, -0.8], [6.5, 0.5], [5.0, 4.0], [2.0, 0.0], [-1.5, -3.5],
	[-4.5, -1.0], [-8.0, 0.5], [-11.5, 1.5], [-13.5, 0.0],
	[-13.0, -3.0], [-13.0, -6.5],
]
const CORREDOR_ALTURAS := {
	0: 0.85, 1: 0.90, 2: 0.94, 3: 1.02, 4: 1.10, 5: 1.15,
	6: 1.12, 7: 1.2, 8: 1.7, 9: 3.2, 10: PLATO_OBELISCO_Y,
	11: PLATO_OBELISCO_Y, 12: 1.7, 13: 1.2, 14: 1.12, 15: 1.25,
	16: 1.70, 17: 2.2, 18: 3.6, 19: 5.0, 20: 6.2, 21: 6.9,
	22: PLATO_RUINAS_Y,
}

static var _cache := {}


static func centro_canal(z: float) -> float:
	return 2.0 + 3.2 * sin(z * 0.16) + 1.2 * sin(z * 0.07 + 1.7)


static func ponte_local(p: Vector2) -> Vector2:
	var d := p - PONTE_CENTRO
	return Vector2(d.dot(PONTE_EIXO), d.dot(PONTE_LATERAL))


static func na_ponte(p: Vector2) -> bool:
	# Retangulo rodado dentro das guardas (lobo e Nino).
	var local := ponte_local(p)
	return absf(local.x) <= PONTE_MEIO_VAO + 0.45 \
		and absf(local.y) <= PONTE_LARGURA * 0.5 - 0.15


static func altura_ponte(p: Vector2) -> float:
	var s := clampf(ponte_local(p).x,
		-PONTE_MEIO_VAO, PONTE_MEIO_VAO)
	var t := (s + PONTE_MEIO_VAO) / (2.0 * PONTE_MEIO_VAO)
	return lerpf(PONTE_Y_OESTE, PONTE_Y_LESTE, t) \
		+ PONTE_ELEVACAO * sin(PI * t)


static func ponte_pegada_rect() -> Rect2:
	# AABB da pegada rodada inteira (tabuleiro, encontros
	# e lajes), para a area reservada de construcao.
	var minimo := Vector2(999.0, 999.0)
	var maximo := Vector2(-999.0, -999.0)
	for s in [-4.45, 4.45]:
		for lat in [-1.85, 1.85]:
			var canto: Vector2 = PONTE_CENTRO \
				+ PONTE_EIXO * s + PONTE_LATERAL * lat
			minimo = minimo.min(canto)
			maximo = maximo.max(canto)
	return Rect2(minimo, maximo - minimo)


static func _dist_segmento(p: Vector2, a: Vector2,
		b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(),
		0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _dist_aproximacoes_ponte(x: float,
		z: float) -> float:
	# Caminhos de terra so nas aproximacoes secas; sob o
	# vao quem manda e o canal, sem trilha na agua.
	var p := Vector2(x, z)
	var d := _dist_segmento(p, Vector2(2.0, 8.2),
		Vector2(0.56, 4.73))
	d = minf(d, _dist_segmento(p, Vector2(0.56, 4.73),
		Vector2(1.85, 4.18)))
	d = minf(d, _dist_segmento(p, Vector2(7.37, 1.82),
		Vector2(7.8, -0.8)))
	return d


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
	# Alvo suavizado entre segmentos próximos: com o
	# segmento mais próximo seco, onde a rota de ida e
	# a de volta se cruzam (subida do obelisco) o alvo
	# saltava ~0,9 m e nascia um penhasco onde o Nino
	# encravava a andar. Média ponderada por distância.
	var soma := 0.0
	var pesos := 0.0
	for i in range(CORREDOR_TERRENO.size() - 1):
		var a := Vector2(CORREDOR_TERRENO[i][0],
			CORREDOR_TERRENO[i][1])
		var b := Vector2(CORREDOR_TERRENO[i + 1][0],
			CORREDOR_TERRENO[i + 1][1])
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(),
			0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		melhor = minf(melhor, d)
		var ha: float = CORREDOR_ALTURAS.get(i, -999.0)
		var hb: float = CORREDOR_ALTURAS.get(i + 1, -999.0)
		var alvo_seg := -999.0
		if ha > -900.0 and hb > -900.0:
			alvo_seg = lerpf(ha, hb, t)
		elif ha > -900.0:
			alvo_seg = ha
		elif hb > -900.0:
			alvo_seg = hb
		if alvo_seg > -900.0 and d < 4.5:
			var peso := exp(-d * d / 2.88)
			soma += alvo_seg * peso
			pesos += peso
	var altura_alvo := soma / pesos if pesos > 0.0 else -999.0
	return [melhor, altura_alvo]


static func _dist_rampa_ruinas(x: float, z: float) -> Array:
	# Distância ao eixo da rampa e altura-alvo. A altura
	# é média ponderada com núcleo estreito (sigma
	# 0,7 m): no eixo manda o segmento próprio (a perna
	# seguinte fica a ~2,5 m e pesa <1%), e entre as
	# pernas do zigue-zague a transição faz-se em ~1,4 m
	# em vez de um penhasco na linha equidistante
	# (sigma 0,4 criava parede lateral de 47-63 graus).
	var p := Vector2(x, z)
	var melhor := 999.0
	var soma := 0.0
	var pesos := 0.0
	for i in range(RAMPA_RUINAS.size() - 1):
		var a := Vector2(RAMPA_RUINAS[i][0], RAMPA_RUINAS[i][1])
		var b := Vector2(RAMPA_RUINAS[i + 1][0],
			RAMPA_RUINAS[i + 1][1])
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(),
			0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		melhor = minf(melhor, d)
		if d < 4.0:
			var peso := exp(-d * d / 0.98)
			soma += lerpf(float(RAMPA_RUINAS[i][2]),
				float(RAMPA_RUINAS[i + 1][2]), t) * peso
			pesos += peso
	var alvo := soma / pesos if pesos > 0.0 else -999.0
	return [melhor, alvo]


static func no_anexo(x: float, z: float) -> bool:
	return x > 24.0 and x <= 40.0 and z >= -24.0 and z <= 0.0


static func limitar_posicao(x: float, z: float) -> Vector2:
	# Limite em L: mapa original 48x48 mais anexo leste
	# so na faixa norte (z -24..0). Sudeste novo nao
	# existe: quem la cair volta a borda sul do anexo.
	var cx := clampf(x, -23.5, 39.5)
	var cz := clampf(z, -23.5, 23.5)
	if cx > 23.5:
		cz = minf(cz, -0.5)
	return Vector2(cx, cz)


static func altura_bruta(x: float, z: float) -> float:
	if x > 24.0:
		if z < -24.0 or z > 0.0 or x > 40.0:
			return BASE_Y
		# Anexo do bosque: costura na altura atual da
		# borda x=24, sobe suave para ~1,7-2,2 m e
		# desce nas bordas novas (previa B auditada).
		var alvo := 1.68
		alvo += 0.48 * exp(-((x - 32.0) * (x - 32.0)
			+ (z + 16.0) * (z + 16.0)) / 72.0)
		alvo += 0.26 * exp(-((x - 36.0) * (x - 36.0)
			+ (z + 7.0) * (z + 7.0)) / 50.0)
		var borda_anexo := minf(40.0 - x,
			minf(z + 24.0, -z))
		alvo = lerpf(0.98, alvo,
			smoothstep(0.0, 3.2, borda_anexo))
		return lerpf(_altura_bruta_base(24.0, z), alvo,
			smoothstep(24.0, 28.0, x))
	return _altura_bruta_base(x, z)


static func _altura_bruta_base(x: float, z: float) -> float:
	var h := 0.9
	h += _gauss(x, z, -13.0, -13.0, 6.4, 8.5) # montanha
	h += _gauss(x, z, -19.0, -4.0, 3.2, 6.0) # crista oeste
	h += _gauss(x, z, 15.0, -4.0, 3.6, 6.5) # colina do obelisco
	h += _gauss(x, z, 17.0, 13.0, 1.9, 6.0) # colina sudeste
	h += _gauss(x, z, -17.0, 13.0, 1.7, 6.0) # colina sudoeste
	h += _gauss(x, z, 2.0, -20.0, 1.6, 7.0) # fundo norte
	# Praia sul plana para spawn (bote), destroços do
# cruzeiro e construção.
	h = lerpf(h, 0.95, smoothstep(13.5, 17.0, z) * 0.85)
	# Canal sinuoso escavado no vale.
	var d_canal := absf(x - centro_canal(z))
	h = lerpf(fundo_canal(z), h, smoothstep(1.6, 5.2, d_canal))
	# Zonas de construção aplanadas na parte baixa.
	for zona in ZONAS_CONSTRUCAO:
		var dz := Vector2(x, z).distance_to(zona[0])
		h = lerpf(float(zona[2]), h,
			smoothstep(float(zona[1]) * 0.75, float(zona[1]) + 2.2, dz))
	var d_ruinas := _dist_rect(Vector2(x, z), PLATO_RUINAS)
	var d_obelisco := _dist_rect(Vector2(x, z), PLATO_OBELISCO)
	# Bordas da maquete descem para patamar baixo.
	var borda := maxf(absf(x), absf(z))
	h = lerpf(h, 0.95, smoothstep(21.5, 24.0, borda) * 0.75)
	# Platô do obelisco achatado antes do corredor: a
	# rampa de aproximação escava a borda oeste como
	# antes (a plataforma do obelisco fica a 4,08 m).
	h = lerpf(PLATO_OBELISCO_Y, h, smoothstep(0.0, 3.2, d_obelisco))
	# Corredor da rota: rampa suave nas subidas.
	var rota := _dist_rota(x, z)
	if float(rota[1]) > -900.0:
		# Corredor desvanece dentro dos platôs (onde o
		# alvo já é a altura do platô), sem degrau na
		# fronteira da máscara.
		var dentro := d_ruinas
		var mascara := smoothstep(-4.0, -2.0, dentro)
		var corredor := lerpf(float(rota[1]), h,
			smoothstep(2.2, 4.2, float(rota[0])))
		h = lerpf(h, corredor, mascara)
	# Platôs achatados POR ÚLTIMO (correção 2026-12-16):
	# antes o aplanamento vinha antes das bordas e do
	# corredor da rota, e os dois escavavam o platô por
	# baixo da praça — junto ao espelho Lua o terreno
	# caía para ~2,6 m sob o piso visual a 7,14 m e o
	# Nino caía pelo chão ao girar o espelho. Agora o
	# platô inteiro fica plano na altura-alvo e a
	# transição para a encosta/rota faz-se fora dele.
	h = lerpf(PLATO_RUINAS_Y, h, smoothstep(0.0, 5.2, d_ruinas))
	# Canal por último (correção 2026-12-15): o corredor
	# da rota, as zonas e a praia, aplicados depois da
	# primeira escavação, elevavam o leito acima da água
	# de z=-6 a z=14 e o canal lia como leito seco, até
	# sob a ponte. Reescavar no fim, só aprofundando, com
	# proteções: fita da rota (a margem onde o caminho
	# encosta no canal continua seca e a água corre ao
	# lado), interior das zonas de construção e platôs.
	# Sob a ponte em arco a rota é o tabuleiro, não o
	# leito, por isso a proteção da rota é ignorada ali.
	if d_canal < 2.6:
		var alvo := lerpf(fundo_canal(z), h,
			smoothstep(1.1, 2.6, d_canal))
		alvo = minf(alvo, h)
		var forca := smoothstep(0.35, 0.95, float(rota[0]))
		# Sob o vao da ponte em arco a escavacao e cheia
		# (agua a passar); desvanece junto aos encontros
		# para as margens secas nao serem escavadas. A
		# protecao segue o retangulo rodado da ponte, nao
		# mais a faixa antiga em z=4.
		var local_ponte := ponte_local(Vector2(x, z))
		var ponte := smoothstep(2.1, 1.55,
			absf(local_ponte.y)) \
			* smoothstep(4.3, 3.2, absf(local_ponte.x))
		forca = maxf(forca, ponte)
		for zona in ZONAS_CONSTRUCAO:
			forca *= smoothstep(float(zona[1]) * 0.55,
				float(zona[1]) * 0.95,
				Vector2(x, z).distance_to(zona[0]))
		forca *= smoothstep(-0.5, 0.5,
			minf(d_ruinas, d_obelisco))
		h = lerpf(h, alvo, forca)
	# Rampa das ruínas por último (correção 2026-12-16):
	# núcleo de ~3,2 m na altura-alvo da polilinha,
	# transição para a encosta até 3,2 m do eixo. Sem
	# isto o platô (aplanado acima) e o canal voltavam a
	# escavar o caminho e a face leste ficava parede.
	var rampa := _dist_rampa_ruinas(x, z)
	if float(rampa[0]) < 3.2:
		h = lerpf(float(rampa[1]), h,
			smoothstep(1.6, 3.2, float(rampa[0])))
	return h


static func altura(x: float, z: float) -> float:
	# Degraus voxel de 0,34 m; junto à rota e nos platôs,
	# degraus finos de 0,085 m para subir a andar. Anexo
	# do bosque em degraus de 0,17 m (costura subivel).
	var h := altura_bruta(x, z)
	if x > 24.0:
		return roundf(h / 0.17) * 0.17
	var d_rota: float = minf(float(_dist_rota(x, z)[0]),
		float(_dist_rampa_ruinas(x, z)[0]))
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
	# Trilha do bosque: entrada a oeste por z~-12
	# (a norte do obelisco) ate a clareira e eixo
	# norte-sul por x~32, como na previa B.
	if absf(z + 12.0) < 0.95 and x >= 19.0 and x < 32.5:
		return "terra"
	if absf(x - 32.0) < 0.95 and z > -22.0 and z < -4.0:
		return "terra"
	var d_rota: float = _dist_rota(x, z)[0]
	if d_rota < 0.95 \
			or _dist_aproximacoes_ponte(x, z) < 0.95 \
			or float(_dist_rampa_ruinas(x, z)[0]) < 1.05:
		return "terra" # caminho (inclui a rampa das ruínas)
	var d_canal := absf(x - centro_canal(z))
	if d_canal < 2.0 and h < 1.1:
		return "areia"
	if z > 15.5 and h < 1.3:
		return "areia" # praia sul
	# Transição do platô das ruínas: musgo a quebrar a
	# encosta, senão a face inteira lê como retângulo
	# cinzento sem textura (relato do Marcelo, 2026-12-16).
	if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 5.2 \
			and h > 4.4:
		return "musgo" if Hibrido.hash_bloco(x, z, 11.0) < 0.55 \
			else "rocha"
	if h > 5.6:
		return "rocha"
	if h > 4.4:
		return "musgo" if Hibrido.hash_bloco(x, z, 11.0) < 0.45 \
			else "rocha"
	if declive > 1.36:
		return "rocha"
	if declive > 0.68 and d_canal < 5.0:
		return "musgo"
	if Hibrido.hash_bloco(x, z, 40.0) < 0.08:
		return "terra"
	return "grama"


static func _destino_lado(x: float, z: float, h: float,
		queda: float) -> String:
	var d_rota: float = minf(float(_dist_rota(x, z)[0]),
		float(_dist_rampa_ruinas(x, z)[0]))
	if (d_rota < 1.3 \
			or _dist_aproximacoes_ponte(x, z) < 1.3) \
			and queda < 2.04:
		return "terra"
	# Faces da encosta do platô das ruínas com manchas de
	# musgo, pela mesma razão do topo (2026-12-16).
	if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 5.2 \
			and h > 4.4 \
			and Hibrido.hash_bloco(x, z, 23.0) < 0.35:
		return "musgo"
	if queda >= 1.36 or h > 4.4:
		return "rocha"
	var d_canal := absf(x - centro_canal(z))
	if d_canal < 2.2 and h < 1.3 and queda < 0.68:
		return "areia"
	if d_canal < 4.5 and Hibrido.hash_bloco(x, z, 23.0) < 0.35:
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
			if ni >= 0 and ni < NX and nj >= 0 and nj < NZ \
					and _celula_valida(ni, nj) \
					and float(alturas[nj][ni]) > h + 0.01:
				altos += 1
	return clampf(1.0 - 0.15 * float(altos), 0.55, 1.0)


static func _celula_valida(i: int, j: int) -> bool:
	return i >= 0 and i < NX and j >= 0 and j < NZ \
		and not (i >= N and j >= N / 2)


static var _dados_estado := {}


static func dados_progresso() -> float:
	# Fracao 0..1 da construcao fatiada de dados()
	# (alturas 35%, faces 50%, malhas dos chunks 15%),
	# para o loading avancar pelo trabalho real.
	if _cache.has("migracao"):
		return 1.0
	if _dados_estado.is_empty():
		return 0.0
	var fase: int = _dados_estado["fase"]
	var j: int = _dados_estado["j"]
	if fase == 0:
		return 0.35 * float(j) / float(NZ)
	if fase == 1:
		return 0.35 + 0.50 * float(j) / float(NZ)
	var total: int = maxi(1, (_dados_estado["celulas_chunk"]
		as Array).size())
	return 0.85 + 0.15 * float(_dados_estado["indice_chunk"]) \
		/ float(total)


static func dados_passo(filas: int, chunks_por_passo := 7) -> bool:
	# Constroi dados() em fatias (fluidez do loading,
	# 2026-12-17): cada chamada processa algumas filas
	# da grelha ou alguns chunks e devolve true quando
	# o resultado esta em cache. A ordem de calculo e
	# exatamente a de dados() sincrono, por isso as
	# malhas sao identicas; quem chama entre fatias
	# (loading) deixa a silhueta e a barra animarem em
	# vez de congelarem ~1,4 s num bloco so (VM).
	if _cache.has("migracao"):
		return true
	if _dados_estado.is_empty():
		_dados_estado = {
			"fase": 0, "j": 0, "alturas": [],
			"construtores": {}, "expostas": 0,
			"escondidas": 0, "faces_continuas": 0,
			"celulas_chunk": [], "indice_chunk": 0,
			"chunks": [], "faces_total": 0,
			"vertices_total": 0, "faces_destino": {},
			"variantes": {}, "rotacoes": [0, 0, 0, 0],
			"ao_soma": 0.0, "ao_min": 1.0,
			"aabb_total": AABB(),
		}
	var fase: int = _dados_estado["fase"]
	if fase == 0:
		var fim := mini(NZ, int(_dados_estado["j"]) + filas)
		while int(_dados_estado["j"]) < fim:
			_dados_alturas_fila(int(_dados_estado["j"]))
			_dados_estado["j"] = int(_dados_estado["j"]) + 1
		if int(_dados_estado["j"]) >= NZ:
			_dados_estado["fase"] = 1
			_dados_estado["j"] = 0
		return false
	if fase == 1:
		var fim1 := mini(NZ, int(_dados_estado["j"]) + filas)
		while int(_dados_estado["j"]) < fim1:
			_dados_faces_fila(int(_dados_estado["j"]))
			_dados_estado["j"] = int(_dados_estado["j"]) + 1
		if int(_dados_estado["j"]) >= NZ:
			# Chunks de 8x8 m (16x16 células): 42 malhas
			# com AABB próprio para frustum culling +
			# visibility_range, em vez da superfície
			# única de ~34 mil triângulos desenhada
			# inteira em qualquer ponto do mapa.
			var celulas: Array = []
			for cj in 6:
				for ci in 8:
					if (_dados_estado["construtores"]
							as Dictionary).has(Vector2i(ci, cj)):
						celulas.append(Vector2i(ci, cj))
			_dados_estado["celulas_chunk"] = celulas
			_dados_estado["fase"] = 2
		return false
	var celulas_chunk: Array = _dados_estado["celulas_chunk"]
	var fim2 := mini(celulas_chunk.size(),
		int(_dados_estado["indice_chunk"]) + chunks_por_passo)
	while int(_dados_estado["indice_chunk"]) < fim2:
		_dados_chunk_finalizar(
			celulas_chunk[int(_dados_estado["indice_chunk"])])
		_dados_estado["indice_chunk"] = \
			int(_dados_estado["indice_chunk"]) + 1
	if int(_dados_estado["indice_chunk"]) < celulas_chunk.size():
		return false
	_cache["migracao"] = {
		"chunks": _dados_estado["chunks"],
		"aabb": _dados_estado["aabb_total"],
		"faces": _dados_estado["faces_total"],
		"tris": int(_dados_estado["faces_total"]) * 2,
		"vertices": _dados_estado["vertices_total"],
		"alturas": _dados_estado["alturas"],
		"faces_destino": _dados_estado["faces_destino"],
		"variantes": _dados_estado["variantes"],
		"rotacoes": _dados_estado["rotacoes"],
		"expostas": _dados_estado["expostas"],
		"escondidas": _dados_estado["escondidas"],
		"faces_continuas": _dados_estado["faces_continuas"],
		"ao_media": float(_dados_estado["ao_soma"]) / float(
			maxi(int(_dados_estado["vertices_total"]), 1)),
		"ao_min": _dados_estado["ao_min"],
	}
	_dados_estado = {}
	return true


static func _dados_alturas_fila(j: int) -> void:
	var linha: Array = []
	for i in NX:
		if _celula_valida(i, j):
			linha.append(altura(
				-TAM * 0.5 + (float(i) + 0.5) * CEL,
				-TAM * 0.5 + (float(j) + 0.5) * CEL))
		else:
			linha.append(BASE_Y)
	(_dados_estado["alturas"] as Array).append(linha)


static func _dados_faces_fila(j: int) -> void:
	var alturas: Array = _dados_estado["alturas"]
	var construtores: Dictionary = _dados_estado["construtores"]
	var metade := TAM * 0.5
	for i in NX:
		if not _celula_valida(i, j):
			continue
		var x0 := -metade + float(i) * CEL
		var z0 := -metade + float(j) * CEL
		var x1 := x0 + CEL
		var z1 := z0 + CEL
		var xc := x0 + CEL * 0.5
		var zc := z0 + CEL * 0.5
		var h: float = alturas[j][i]
		var chave_chunk := Vector2i(i / 16, j / 16)
		if not construtores.has(chave_chunk):
			construtores[chave_chunk] = \
				Hibrido.ConstrutorBloco.new()
		var c = construtores[chave_chunk]
		var declive := 0.0
		for viz in [[i - 1, j], [i + 1, j], [i, j - 1],
				[i, j + 1]]:
			if _celula_valida(viz[0], viz[1]):
				declive = maxf(declive,
					absf(alturas[viz[1]][viz[0]] - h))
		var destino_topo := DESTINOS.find(
			_destino_topo(xc, zc, h, declive))
		var s := Vector2i(0, 0)
		if destino_topo not in CONTINUOS:
			s = Hibrido.sorteio(i, j, 4, 0, destino_topo)
		else:
			_dados_estado["faces_continuas"] = \
				int(_dados_estado["faces_continuas"]) + 1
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
			var dentro := _celula_valida(ni, nj)
			if dentro:
				hb = alturas[nj][ni]
			if h - hb <= 0.001:
				_dados_estado["escondidas"] = \
					int(_dados_estado["escondidas"]) + 1
				continue
			_dados_estado["expostas"] = \
				int(_dados_estado["expostas"]) + 1
			var destino := DESTINOS.find(
				_destino_lado(xc, zc, h, h - hb))
			if hb <= BASE_Y + 0.001:
				destino = 1
			if destino in CONTINUOS:
				_dados_estado["faces_continuas"] = \
					int(_dados_estado["faces_continuas"]) + 1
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
				var yb := maxf(hb, y - Hibrido.FILEIRA)
				var sf := Hibrido.sorteio(i, j, dir, fileira,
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


static func _dados_chunk_finalizar(celula: Vector2i) -> void:
	var cc = (_dados_estado["construtores"] as Dictionary)[celula]
	var malha_chunk: ArrayMesh = cc.malha()
	(_dados_estado["chunks"] as Array).append(
		{"celula": celula, "malha": malha_chunk,
		"aabb": malha_chunk.get_aabb(),
		"faces": cc.faces, "tris": cc.faces * 2})
	var faces_antes: int = _dados_estado["faces_total"]
	_dados_estado["faces_total"] = faces_antes + cc.faces
	_dados_estado["vertices_total"] = \
		int(_dados_estado["vertices_total"]) + cc.verts.size()
	_dados_estado["ao_soma"] = \
		float(_dados_estado["ao_soma"]) + cc.ao_soma
	_dados_estado["ao_min"] = \
		minf(float(_dados_estado["ao_min"]), cc.ao_min)
	_dados_estado["aabb_total"] = \
		(_dados_estado["aabb_total"] as AABB).merge(
			malha_chunk.get_aabb()) \
		if faces_antes > 0 else malha_chunk.get_aabb()
	var faces_destino: Dictionary = _dados_estado["faces_destino"]
	for d in cc.faces_destino:
		faces_destino[d] = int(faces_destino.get(d, 0)) \
			+ int(cc.faces_destino[d])
	var variantes: Dictionary = _dados_estado["variantes"]
	for v in cc.variantes:
		variantes[v] = int(variantes.get(v, 0)) \
			+ int(cc.variantes[v])
	var rotacoes: Array = _dados_estado["rotacoes"]
	for r in 4:
		rotacoes[r] += cc.rotacoes[r]


static func dados() -> Dictionary:
	while not dados_passo(NZ, 64):
		pass
	return _cache["migracao"]


static func dados_agua() -> Dictionary:
	if _cache.has("agua_migracao"):
		return _cache["agua_migracao"]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var tris := 0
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
		var base := verts.size()
		var pontos := [a, b, cc, a, cc, d]
		var uvs_p := [Vector2(0, v), Vector2(1, v),
			Vector2(1, v + 0.5), Vector2(0, v),
			Vector2(1, v + 0.5), Vector2(0, v + 0.5)]
		for k in 6:
			verts.append(pontos[k])
			normais.append(Vector3.UP)
			uvs.append(Vector2(uvs_p[k].x, uvs_p[k].y * 0.55))
			uv2s.append(Vector2(4, 0))
			cores.append(Color(1, 1, 1, 1))
		indices.append_array([base, base + 1, base + 2,
			base + 3, base + 4, base + 5])
		tris += 2
		v += 0.5
		z = z2
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var resultado := {"malha": malha, "tris": tris}
	_cache["agua_migracao"] = resultado
	return resultado


static func _caixa(pai: Node3D, nome: String, tamanho: Vector3,
		pos: Vector3, cor: Color, rot := Vector3.ZERO,
		textura := "", uv_escala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	if textura != "":
		mat.albedo_texture = load(
			"res://materiais/texturas/" + textura + ".png")
		mat.uv1_scale = uv_escala
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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


static func _ponte_deck_y(s: float) -> float:
	var t := clampf((s + PONTE_MEIO_VAO) \
		/ (2.0 * PONTE_MEIO_VAO), 0.0, 1.0)
	return lerpf(PONTE_Y_OESTE, PONTE_Y_LESTE, t) \
		+ PONTE_ELEVACAO * sin(PI * t)


static func _ponte_deck_angulo(s: float) -> float:
	var t := clampf((s + PONTE_MEIO_VAO) \
		/ (2.0 * PONTE_MEIO_VAO), 0.0, 1.0)
	var derivada := (PONTE_Y_LESTE - PONTE_Y_OESTE) \
		/ (2.0 * PONTE_MEIO_VAO) \
		+ PONTE_ELEVACAO * PI / (2.0 * PONTE_MEIO_VAO) \
		* cos(PI * t)
	return atan(derivada)


static func _ponte_ponto(s: float, lateral: float,
		y: float) -> Vector3:
	var p: Vector2 = PONTE_CENTRO + PONTE_EIXO * s \
		+ PONTE_LATERAL * lateral
	return Vector3(p.x, y, p.y)


static func _ponte_basis(s: float) -> Basis:
	var x_axis := Vector3(PONTE_LATERAL.x, 0.0,
		PONTE_LATERAL.y)
	var z_axis := Vector3(-PONTE_EIXO.x, 0.0,
		-PONTE_EIXO.y)
	var y_axis := z_axis.cross(x_axis).normalized()
	var yaw := Basis(x_axis, y_axis, z_axis)
	return Basis(x_axis, _ponte_deck_angulo(s)) * yaw


static func _ponte_basis_plana() -> Basis:
	var x_axis := Vector3(PONTE_LATERAL.x, 0.0,
		PONTE_LATERAL.y)
	var z_axis := Vector3(-PONTE_EIXO.x, 0.0,
		-PONTE_EIXO.y)
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)


# ---------- ponte em arco (geometria fundida) ----------

static func _ponte_nova_lista() -> Dictionary:
	return {"verts": PackedVector3Array(),
		"normals": PackedVector3Array(),
		"uvs": PackedVector2Array(),
		"cores": PackedColorArray(),
		"indices": PackedInt32Array()}


static func _ponte_caixa(lista: Dictionary, tamanho: Vector3, pos: Vector3,
		basis: Basis, cor: Color) -> void:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var arrays := caixa.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var base: int = lista["verts"].size()
	for i in verts.size():
		lista["verts"].append(pos + basis * verts[i])
		lista["normals"].append((basis * normals[i]).normalized())
		lista["uvs"].append(uvs[i])
		lista["cores"].append(cor)
	for idx in indices:
		lista["indices"].append(base + idx)


static func _ponte_malha(lista: Dictionary, textura: String,
		nome: String, pai: Node3D) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = lista["verts"]
	arrays[Mesh.ARRAY_NORMAL] = lista["normals"]
	arrays[Mesh.ARRAY_TEX_UV] = lista["uvs"]
	arrays[Mesh.ARRAY_COLOR] = lista["cores"]
	arrays[Mesh.ARRAY_INDEX] = lista["indices"]
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(
		"res://materiais/texturas/" + textura + ".png")
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = mat
	pai.add_child(mi)


static func _ponte_colisor(pai: StaticBody3D, tamanho: Vector3, pos: Vector3,
		basis: Basis) -> void:
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	cs.shape = forma
	cs.transform = Transform3D(basis, pos)
	pai.add_child(cs)


static func _ponte(pai: Node3D) -> void:
	# Ponte em arco de madeira na posicao corrigida:
	# tabuleiro de 17 tabuas, vigas-arco, guardas, estacas
	# e encontros de pedra, fundidos em 3 nos de desenho
	# com as texturas de madeira/pedra ja existentes.
	var raiz := Node3D.new()
	raiz.name = "PonteArco"
	pai.add_child(raiz)
	pai = raiz
	var tabuas := _ponte_nova_lista()
	var vigas := _ponte_nova_lista()
	var pedra := _ponte_nova_lista()
	var corpo := StaticBody3D.new()
	corpo.name = "ColisoresPonteArco"
	pai.add_child(corpo)

	# Tabuleiro: 17 tabuas transversais seguindo o arco, no eixo
	# perpendicular ao canal (s=-3 margem oeste, s=+3 margem leste).
	var n := 17
	var passo := 2.0 * PONTE_MEIO_VAO / float(n)
	for i in n:
		var s := -PONTE_MEIO_VAO + passo * (float(i) + 0.5)
		var tom := 0.92 + 0.10 * fposmod(float(i) * 0.618, 1.0)
		_ponte_caixa(tabuas, Vector3(PONTE_LARGURA, 0.16, passo - 0.035),
			_ponte_ponto(s, 0.0, _ponte_deck_y(s) - 0.08), _ponte_basis(s),
			Color(tom, tom * 0.96, tom * 0.90))
		_ponte_colisor(corpo, Vector3(PONTE_LARGURA, 0.16, passo + 0.04),
			_ponte_ponto(s, 0.0, _ponte_deck_y(s) - 0.08), _ponte_basis(s))

	# Vigas-arco laterais, guarda-corpos e postes.
	for lado_v in [-1.0, 1.0]:
		var lado: float = lado_v
		var lat_viga := lado * (PONTE_LARGURA * 0.5 - 0.22)
		var lat_guarda := lado * (PONTE_LARGURA * 0.5 - 0.10)
		for i in n:
			var s := -PONTE_MEIO_VAO + passo * (float(i) + 0.5)
			_ponte_caixa(vigas, Vector3(0.30, 0.38, passo + 0.03),
				_ponte_ponto(s, lat_viga, _ponte_deck_y(s) - 0.34),
				_ponte_basis(s), Color(0.78, 0.70, 0.62))
			_ponte_caixa(vigas, Vector3(0.14, 0.14, passo + 0.02),
				_ponte_ponto(s, lat_guarda, _ponte_deck_y(s) + 0.92),
				_ponte_basis(s), Color(0.88, 0.80, 0.72))
			_ponte_caixa(vigas, Vector3(0.10, 0.10, passo + 0.02),
				_ponte_ponto(s, lat_guarda, _ponte_deck_y(s) + 0.52),
				_ponte_basis(s), Color(0.84, 0.76, 0.68))
		for i in 10:
			var s := -PONTE_MEIO_VAO + 2.0 * PONTE_MEIO_VAO \
				* (float(i) + 0.5) / 10.0
			_ponte_colisor(corpo,
				Vector3(0.14, 1.0, 2.0 * PONTE_MEIO_VAO / 10.0 + 0.05),
				_ponte_ponto(s, lat_guarda, _ponte_deck_y(s) + 0.5),
				_ponte_basis(s))
		for k in 5:
			var s := -PONTE_MEIO_VAO + 0.25 \
				+ float(k) * (2.0 * PONTE_MEIO_VAO - 0.5) / 4.0
			_ponte_caixa(vigas, Vector3(0.18, 1.05, 0.18),
				_ponte_ponto(s, lat_guarda, _ponte_deck_y(s) + 0.48),
				_ponte_basis_plana(), Color(0.80, 0.72, 0.64))

	# Estacas na agua, sob o vao livre, sem fechar o canal.
	for s in [-1.5, 1.5]:
		for lado_v in [-1.0, 1.0]:
			var lado: float = lado_v
			var topo := _ponte_deck_y(s) - 0.45
			_ponte_caixa(vigas, Vector3(0.30, topo + 0.4, 0.30),
				_ponte_ponto(s, lado * (PONTE_LARGURA * 0.5 - 0.35),
					(topo - 0.4) * 0.5),
				_ponte_basis_plana(), Color(0.70, 0.62, 0.55))
		_ponte_caixa(vigas, Vector3(PONTE_LARGURA - 0.3, 0.22, 0.24),
			_ponte_ponto(s, 0.0, _ponte_deck_y(s) - 0.62),
			_ponte_basis_plana(), Color(0.74, 0.66, 0.58))

	# Encontros de pedra assentados nas margens secas e lajes de
	# aproximacao alinhadas com os caminhos de entrada/saida.
	for sinal in [-1.0, 1.0]:
		var s_encontro: float = sinal * (PONTE_MEIO_VAO + 0.38)
		_ponte_caixa(pedra, Vector3(PONTE_LARGURA + 0.5, 0.85, 0.95),
			_ponte_ponto(s_encontro, 0.0, _ponte_deck_y(sinal * PONTE_MEIO_VAO) - 0.43),
			_ponte_basis_plana(), Color(0.82, 0.82, 0.80))
		_ponte_colisor(corpo, Vector3(PONTE_LARGURA + 0.5, 0.85, 0.95),
			_ponte_ponto(s_encontro, 0.0, _ponte_deck_y(sinal * PONTE_MEIO_VAO) - 0.43), _ponte_basis_plana())
		var s_laje: float = sinal * (PONTE_MEIO_VAO + 1.05)
		_ponte_caixa(pedra, Vector3(PONTE_LARGURA + 0.2, 0.22, 0.75),
			_ponte_ponto(s_laje, 0.0, _ponte_deck_y(sinal * PONTE_MEIO_VAO) - 0.13),
			_ponte_basis_plana(), Color(0.78, 0.78, 0.76))
		_ponte_colisor(corpo, Vector3(PONTE_LARGURA + 0.2, 0.22, 0.75),
			_ponte_ponto(s_laje, 0.0, _ponte_deck_y(sinal * PONTE_MEIO_VAO) - 0.13), _ponte_basis_plana())

	_ponte_malha(tabuas, "tex_madeira", "TabuleiroArco", pai)
	_ponte_malha(vigas, "templo_madeira", "VigasArco", pai)
	_ponte_malha(pedra, "fogueira_pedra", "EncontrosPedra", pai)



static func _destrocos(pai: Node3D) -> void:
	# Bote salva-vidas no spawn e destrocos do cruzeiro
	# espalhados pela ilha (scripts/cruzeiro.gd); alturas
	# daqui para nao haver preload circular.
	var alturas: Array = []
	for c in Cruzeiro.COLOCACOES:
		alturas.append(altura(float(c[1]), float(c[2])))
	Cruzeiro.construir(pai, alturas)



# ---------- APIs de produção ----------

static func posicao_spawn() -> Vector3:
	return Vector3(SPAWN.x, altura(SPAWN.x, SPAWN.z), SPAWN.z)


static func posicao_destrocos() -> Vector3:
	return Vector3(DESTROCOS.x,
		altura(DESTROCOS.x, DESTROCOS.z), DESTROCOS.z)


static func altura_terreno(x: float, z: float) -> float:
	return altura(x, z)


static func declive(x: float, z: float) -> float:
	var h := altura(x, z)
	var d := 0.0
	for viz in [[0.5, 0.0], [-0.5, 0.0], [0.0, 0.5], [0.0, -0.5]]:
		d = maxf(d, absf(altura(x + viz[0], z + viz[1]) - h))
	return d


static func area_construivel(centro: Vector2, metade: Vector2) -> bool:
	# Construção assenta na altura do terreno: pegada dentro
	# do mapa, seca, suficientemente plana (variação <=0,20 m
	# em 5x5 amostras) e fora das áreas reservadas (ruínas,
	# monolito, ponte, destroços). Zonas planas da parte
	# baixa e praia sul passam; encostas e canal não.
	if absf(centro.x) + metade.x > 23.0 \
			or absf(centro.y) + metade.y > 23.0:
		return false
	var reservadas := [
		Rect2(PLATO_RUINAS.position - Vector2(0.5, 0.5),
			PLATO_RUINAS.size + Vector2.ONE),
		Rect2(Vector2(OBELISCO_POS.x, OBELISCO_POS.z)
			- Vector2(3.4, 3.4), Vector2(6.8, 6.8)),
		ponte_pegada_rect().grow(0.5),
		# Barco viking na praia sul (missao_viking.gd):
		# reservado desde o dia 1, embora só chegue no
		# dia 5, para nenhuma construção ficar sob ele.
		Rect2(Vector2(8.5, 15.5), Vector2(12.0, 8.0)),
		# Anexo do bosque reservado: sem construcoes
		# entre as arvores (com margem na costura).
		Rect2(Vector2(23.5, -24.5), Vector2(17.0, 25.0)),
	]
	for r_cruzeiro in Cruzeiro.RESERVADAS:
		reservadas.append(Rect2(
			(r_cruzeiro[0] as Vector2) - (r_cruzeiro[1] as Vector2),
			(r_cruzeiro[1] as Vector2) * 2.0))
	var pegada := Rect2(centro - metade, metade * 2.0)
	for r in reservadas:
		if pegada.intersects(r):
			return false
	var h_min := 999.0
	var h_max := -999.0
	for iz in 5:
		for ix in 5:
			var x := centro.x + lerpf(-metade.x, metade.x,
				float(ix) / 4.0)
			var z := centro.y + lerpf(-metade.y, metade.y,
				float(iz) / 4.0)
			var h := altura(x, z)
			h_min = minf(h_min, h)
			h_max = maxf(h_max, h)
			if absf(x - centro_canal(z)) < 2.2 \
					and h < nivel_agua(z) + 0.25:
				return false
	return h_max - h_min <= 0.20


const SLOTS_MIGRACAO := [
	Vector2(-9.0, 11.5), Vector2(11.0, 12.0),
	Vector2(-16.5, 9.5), Vector2(13.0, 8.5),
	Vector2(-14.0, 17.0), Vector2(14.0, 17.0),
	Vector2(-18.0, 14.0), Vector2(18.0, 14.0),
	Vector2(-5.0, 14.5), Vector2(16.0, 18.5),
	Vector2(-19.0, 18.0), Vector2(5.0, 17.5),
]


static func posicao_migracao_construcao(metade: Vector2,
		ocupados: Array) -> Vector2:
	# Save antigo: construções migram para slots planos
	# seguros, mantendo tipo/rotação (placement.gd), sem
	# sobrepor as já migradas.
	for slot in SLOTS_MIGRACAO:
		if not area_construivel(slot, metade):
			continue
		var livre := true
		for outro in ocupados:
			var o: Vector2 = outro[0]
			var om: Vector2 = outro[1]
			if absf(slot.x - o.x) < metade.x + om.x + 0.3 \
					and absf(slot.y - o.y) < metade.y + om.y + 0.3:
				livre = false
				break
		if livre:
			return slot
	return SLOTS_MIGRACAO[0]


static func _candidato_recurso(tipo: String, x: float, z: float,
		h: float, decl: float) -> float:
	# Pontuação de preferência (maior = melhor); -999 = fora.
	if h < 0.75 or h > 5.8:
		return -999.0
	if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 1.5 \
			or _dist_rect(Vector2(x, z), PLATO_OBELISCO) < 1.5:
		return -999.0
	if absf(x - centro_canal(z)) < 3.0:
		return -999.0
	if _dist_rota(x, z)[0] < 1.7 \
			or float(_dist_rampa_ruinas(x, z)[0]) < 1.7:
		return -999.0
	for zona in ZONAS_CONSTRUCAO:
		if Vector2(x, z).distance_to(zona[0]) \
				< float(zona[1]) * 0.85:
			return -999.0
	if Vector2(x, z).distance_to(Vector2(SPAWN.x, SPAWN.z)) < 2.5:
		return -999.0
	if Vector2(x, z).distance_to(
			Vector2(DESTROCOS.x, DESTROCOS.z)) < 3.2:
		return -999.0
	# Área do barco viking e da patrulha: sem recursos,
	# mesmo antes da chegada no dia 5.
	if x > 8.0 and x < 21.0 and z > 15.0:
		return -999.0
	# Anexo do bosque: recursos proprios registados em
	# resources.gd, fora desta redistribuicao.
	if x > 23.0:
		return -999.0
	var sul := smoothstep(6.0, 16.0, z)
	match tipo:
		"sucata":
			var d := Vector2(x, z).distance_to(
				Vector2(DESTROCOS.x, DESTROCOS.z))
			if z < 8.0 or d > 11.0:
				return -999.0
			return 3.0 - d * 0.18 + sul
		"areia":
			if z < 13.5 or decl > 0.34:
				return -999.0
			return sul * 2.0
		"palmeira", "coqueiro":
			if decl > 0.34 or h > 2.6:
				return -999.0
			return sul * 2.2 + (1.0 if z > 8.0 else 0.0)
		"rocha_praia":
			if z < 11.0 or decl > 0.5:
				return -999.0
			return sul * 2.0
		"rocha":
			if h < 2.2 or decl > 0.68:
				return -999.0
			return h * 0.35
		"pedra":
			if decl > 0.68 or h > 4.4:
				return -999.0
			return decl + sul * 0.5
		"pedrinhas":
			if decl > 0.5:
				return -999.0
			return sul * 2.0
		_: # madeira, folhas, arbusto
			if decl > 0.5 or h > 3.4:
				return -999.0
			return sul * 1.6 + (0.6 if tipo == "arbusto" else 0.0)
	return 0.0



static func _hash_rocha(indice: int, sal: float) -> float:
	var v := sin(float(indice) * 12.9898 + sal * 78.233) \
		* 43758.5453
	return v - floor(v)


static func _folga_recurso(tipo_outro: String) -> float:
	# Folga centro-a-centro para a rocha (raio ~1,1 m)
	# nao nascer dentro da vegetacao nem de outro no:
	# arbusto tem copa ~1,0 m de raio, palmeira/coqueiro
	# tronco + copa baixa, folhas/madeira sao montes
	# largos. A versao anterior usava 1,45-1,75 m para
	# tudo e punha rocha encostada/dentro do arbusto.
	match tipo_outro:
		"arbusto":
			return 2.45
		"palmeira", "coqueiro":
			return 2.25
		"folhas":
			return 2.05
		"madeira":
			return 1.95
		"areia", "sucata":
			return 1.75
		"pedrinhas":
			return 1.55
	return 1.60


static func _rocha_candidato_livre(tipo: String, x: float,
		z: float, defs: Array, posicoes: Array, indice: int,
		min_rocha: float, min_outro: float,
		colocadas: Array = []) -> bool:
	# Validacao completa da distribuicao natural: limites,
	# declive/altura e regras por tipo (_candidato_recurso
	# cobre rota, canal, platôs, spawn, destrocos, barco
	# viking e zonas), mais margens reforcadas, folga da
	# vegetacao e distancia as rochas ja colocadas
	# (colocadas = [[indice, Vector2], ...]; as rochas
	# ainda nao colocadas nao contam, senao o jitter
	# antigo prendia a distribuicao nova as fileiras).
	if absf(x) > 21.6 or absf(z) > 21.6:
		return false
	var h := altura(x, z)
	if _candidato_recurso(tipo, x, z, h, declive(x, z)) \
			<= -900.0:
		return false
	# Rocha coletavel em declive suave: em encosta forte
	# o Nino escorrega ao bater e o golpe perde o alvo
	# (auditoria apanhou minerio assim).
	if tipo in ["pedra", "rocha", "rocha_praia"] \
			and declive(x, z) > 0.52:
		return false
	if _dist_rota(x, z)[0] < 2.0 \
			or float(_dist_rampa_ruinas(x, z)[0]) < 2.0:
		return false
	if absf(x - centro_canal(z)) < 3.4:
		return false
	for zona in ZONAS_CONSTRUCAO:
		if Vector2(x, z).distance_to(zona[0]) \
				< float(zona[1]) + 0.4:
			return false
	# Trilha de entrada do bosque (a norte do obelisco).
	if x > 19.0 and z > -14.5 and z < -9.5:
		return false
	var ponto := Vector2(x, z)
	for j in defs.size():
		if j == indice:
			continue
		var tipo_outro := String(defs[j][0])
		if tipo_outro in ["pedra", "rocha", "rocha_praia"]:
			continue # so contam as ja colocadas (abaixo)
		var outro: Vector3 = posicoes[j]
		if ponto.distance_to(Vector2(outro.x, outro.z)) \
				< maxf(min_outro, _folga_recurso(tipo_outro)):
			return false
	for colocada in colocadas:
		if int(colocada[0]) == indice:
			continue
		if ponto.distance_to(colocada[1]) < min_rocha:
			return false
	return true


static func _penalidade_alinhamento(ponto: Vector2,
		colocadas: Array) -> float:
	# Anti-fileira: penaliza candidato quase colinear com
	# duas rochas ja colocadas (trios em linha liam como
	# fila mesmo fora da grelha) e candidato a partilhar
	# a mesma banda x/z de duas ou mais rochas.
	var penalidade := 0.0
	var banda_x := 0
	var banda_z := 0
	for colocada in colocadas:
		var outro: Vector2 = colocada[1]
		if absf(ponto.x - outro.x) < 0.35:
			banda_x += 1
		if absf(ponto.y - outro.y) < 0.35:
			banda_z += 1
	if banda_x >= 2:
		penalidade += 2.6 + 0.6 * float(banda_x - 2)
	if banda_z >= 2:
		penalidade += 2.6 + 0.6 * float(banda_z - 2)
	for a in colocadas.size():
		var pa: Vector2 = colocadas[a][1]
		var da := ponto.distance_to(pa)
		if da > 10.0:
			continue
		for b in range(a + 1, colocadas.size()):
			var pb: Vector2 = colocadas[b][1]
			if ponto.distance_to(pb) > 10.0 \
					or pa.distance_to(pb) > 10.0:
				continue
			var area2 := absf((pa - ponto).cross(pb - ponto))
			var base := pa.distance_to(pb)
			if base > 0.1 and area2 / base < 0.45:
				penalidade += 4.2
	return penalidade



static func _contar_alinhamentos(pontos: Array) -> int:
	# Trios quase colineares (<10 m) + rochas em banda
	# x/z partilhada com 2+ outras: a metrica da queixa
	# "em fila assim nao e natural".
	var total := 0
	for a in pontos.size():
		var pa: Vector2 = pontos[a]
		var banda_x := 0
		var banda_z := 0
		for b in pontos.size():
			if b == a:
				continue
			if absf(pa.x - pontos[b].x) < 0.35:
				banda_x += 1
			if absf(pa.y - pontos[b].y) < 0.35:
				banda_z += 1
		if banda_x >= 2 or banda_z >= 2:
			total += 1
		for b in range(a + 1, pontos.size()):
			for c in range(b + 1, pontos.size()):
				var pb: Vector2 = pontos[b]
				var pc: Vector2 = pontos[c]
				var maior := maxf(pa.distance_to(pb),
					maxf(pa.distance_to(pc),
						pb.distance_to(pc)))
				if maior > 10.0:
					continue
				if absf((pb - pa).cross(pc - pa)) / maior < 0.45:
					total += 1
	return total


static func _naturalizar_rochas(defs: Array,
		posicoes: Array) -> void:
	# Reespalhamento natural (2026-12-16, apos o Marcelo
	# ver pedra dentro do arbusto e fileiras na imagem
	# B0): em vez de jitter curto a volta da grelha com
	# distancia maxima (que cria rede regular e bandas),
	# cada rocha e colocada de novo no habitat dela, por
	# ordem de escassez (minerio, praia, pedra), com
	# alvo de espacamento PROPRIO: umas em aglomerado
	# (vizinho a 2,6-3,4 m), outras isoladas (4-6 m),
	# penalidade anti-alinhamento/anti-banda e folga
	# dura da vegetacao. Indices/tipos intactos (save
	# valido); so a posicao muda.
	var ordem: Array = []
	for tipo_ordem in ["rocha", "rocha_praia", "pedra"]:
		for i in defs.size():
			if String(defs[i][0]) == tipo_ordem:
				ordem.append(i)
	var colocadas: Array = []
	for i in ordem:
		var tipo := String(defs[i][0])
		var base: Vector3 = posicoes[i]
		# Dominio de procura por habitat.
		var x_min := -22.2
		var x_max := 22.2
		var z_min := -22.2
		var z_max := 20.5
		if tipo == "rocha":
			z_max = 8.0
		elif tipo == "rocha_praia":
			z_min = 10.5
			z_max = 22.2
		# Alvo de vizinho mais proximo: aglomerado ou
		# isolada, deterministico pelo indice.
		var aglomerado := _hash_rocha(i, 301.0) < 0.42
		var alvo := 2.65 + _hash_rocha(i, 302.0) * 0.75 \
			if aglomerado else 4.0 + _hash_rocha(i, 302.0) * 2.1
		var escolhido := base
		for relaxo in [[2.45, 1.60], [2.32, 1.50],
				[2.20, 1.42]]:
			var melhor := -999.0
			for tentativa in range(1400):
				var x := lerpf(x_min, x_max,
					_hash_rocha(i, 310.0 + float(tentativa)))
				var z := lerpf(z_min, z_max,
					_hash_rocha(i, 1110.0 + float(tentativa)))
				if not _rocha_candidato_livre(tipo, x, z,
						defs, posicoes, i,
						float(relaxo[0]), float(relaxo[1]),
						colocadas):
					continue
				var ponto := Vector2(x, z)
				var vizinho := 99.0
				var densidade := 0.0
				for colocada in colocadas:
					var d_colocada := ponto.distance_to(
						colocada[1])
					vizinho = minf(vizinho, d_colocada)
					# Sem enxame: aglomerado e 2-3 rochas,
					# nao um canto do mapa cheio delas.
					densidade += maxf(0.0, 7.5 - d_colocada)
				var habitat := _candidato_recurso(tipo, x, z,
					altura(x, z), declive(x, z))
				var pontos := habitat * 0.18 \
					+ _hash_rocha(i, 2110.0 + float(tentativa)) * 0.45 \
					- _penalidade_alinhamento(ponto, colocadas)
				if vizinho < 90.0:
					pontos -= absf(minf(vizinho, 7.0) - alvo) * 0.85
				pontos -= densidade * (0.10 if aglomerado else 0.20)
				# Equilibrio por setor 12x12 e longe da
				# borda da maquete (rocha encostada ao
				# limite lia como fila na margem).
				var mesmo_setor := 0
				for colocada in colocadas:
					var outra: Vector2 = colocada[1]
					if int(floor((ponto.x + 24.0) / 12.0)) \
							== int(floor((outra.x + 24.0) / 12.0)) \
							and int(floor((ponto.y + 24.0) / 12.0)) \
							== int(floor((outra.y + 24.0) / 12.0)):
						mesmo_setor += 1
				pontos -= float(maxi(mesmo_setor - 1, 0)) * 0.55
				pontos -= maxf(0.0, absf(ponto.x) - 19.0) * 0.35
				pontos -= maxf(0.0, absf(ponto.y) - 19.0) * 0.35
				# Leve preferencia pela regiao original
				# (bioma/equilibrio da primeira noite),
				# sem prender a rocha a fileira antiga.
				pontos -= ponto.distance_to(
					Vector2(base.x, base.z)) * 0.012
				if pontos > melhor:
					melhor = pontos
					escolhido = Vector3(x, altura(x, z), z)
			if melhor > -900.0:
				break
		posicoes[i] = escolhido
		colocadas.append([i, Vector2(escolhido.x, escolhido.z)])

	# Reparacao anti-fila: a colocacao sequencial nao
	# ve os trios/bandas que so aparecem no fim; quem
	# estiver num alinhamento e recolocado (mesmas
	# validacoes) so se o total de alinhamentos baixar.
	for rodada in range(4):
		var pontos_atuais: Array = []
		for colocada in colocadas:
			pontos_atuais.append(colocada[1])
		var alinhamentos := _contar_alinhamentos(pontos_atuais)
		if alinhamentos == 0:
			break
		var melhorou := false
		for ci in colocadas.size():
			var i_r := int(colocadas[ci][0])
			var tipo_r := String(defs[i_r][0])
			var atual_r: Vector2 = colocadas[ci][1]
			var outras: Array = []
			var pontos_outras: Array = []
			for cj in colocadas.size():
				if cj != ci:
					outras.append(colocadas[cj])
					pontos_outras.append(colocadas[cj][1])
			var z_min_r := -22.2
			var z_max_r := 20.5
			if tipo_r == "rocha":
				z_max_r = 8.0
			elif tipo_r == "rocha_praia":
				z_min_r = 10.5
				z_max_r = 22.2
			var melhor_r := -999.0
			var escolhido_r := atual_r
			for tentativa in range(900):
				var x_r := lerpf(-22.2, 22.2, _hash_rocha(
					i_r, 3100.0 + float(rodada * 977 + tentativa)))
				var z_r := lerpf(z_min_r, z_max_r, _hash_rocha(
					i_r, 4100.0 + float(rodada * 977 + tentativa)))
				if not _rocha_candidato_livre(tipo_r, x_r, z_r,
						defs, posicoes, i_r, 2.45, 1.60, outras):
					continue
				var ponto_r := Vector2(x_r, z_r)
				var novo_total := _contar_alinhamentos(
					pontos_outras + [ponto_r])
				if novo_total >= alinhamentos:
					continue
				var vizinho_r := 99.0
				for outra in pontos_outras:
					vizinho_r = minf(vizinho_r,
						ponto_r.distance_to(outra))
				var pontos_r := -float(novo_total) * 12.0 \
					- _penalidade_alinhamento(ponto_r, outras) * 1.5 \
					+ _candidato_recurso(tipo_r, x_r, z_r,
						altura(x_r, z_r), declive(x_r, z_r)) * 0.18 \
					- absf(minf(vizinho_r, 7.0) - 3.6) * 0.5 \
					- ponto_r.distance_to(atual_r) * 0.05 \
					+ _hash_rocha(i_r,
						5100.0 + float(tentativa)) * 0.3
				if pontos_r > melhor_r:
					melhor_r = pontos_r
					escolhido_r = ponto_r
			if melhor_r > -900.0:
				posicoes[i_r] = Vector3(escolhido_r.x,
					altura(escolhido_r.x, escolhido_r.y),
					escolhido_r.y)
				colocadas[ci] = [i_r, escolhido_r]
				melhorou = true
				break
		if not melhorou:
			break

	# Pedrinhas tambem reespalhadas (a faixa z=15/16 da
	# praia lia como fila): alvo de espacamento proprio,
	# folga da vegetacao/rochas e as 6 iniciais sempre
	# na praia sul, mas espalhadas ao longo dela.
	var colocadas_p: Array = []
	var ocorrencia_pedrinha := 0
	for i in defs.size():
		if String(defs[i][0]) != "pedrinhas":
			continue
		var base_p: Vector3 = posicoes[i]
		var alvo_p := 2.3 + _hash_rocha(i, 401.0) * 2.4
		var escolhido_p := base_p
		var melhor_p := -999.0
		for tentativa in range(420):
			var x_p := lerpf(-22.2, 22.2,
				_hash_rocha(i, 410.0 + float(tentativa)))
			var z_p := lerpf(10.5, 22.2,
				_hash_rocha(i, 810.0 + float(tentativa))) \
				if ocorrencia_pedrinha < 6 else lerpf(-20.0, 20.5,
				_hash_rocha(i, 810.0 + float(tentativa)))
			if not _rocha_candidato_livre("pedrinhas",
					x_p, z_p, defs, posicoes, i, 1.55, 1.25,
					colocadas + colocadas_p):
				continue
			var ponto_p := Vector2(x_p, z_p)
			var vizinho_p := 99.0
			for colocada in colocadas_p:
				vizinho_p = minf(vizinho_p,
					ponto_p.distance_to(colocada[1]))
			var pontos_p := _hash_rocha(i,
				1210.0 + float(tentativa)) * 0.4 \
				- _penalidade_alinhamento(ponto_p,
					colocadas + colocadas_p) * 0.6
			if vizinho_p < 90.0:
				pontos_p -= absf(minf(vizinho_p, 6.0)
					- alvo_p) * 0.8
			pontos_p -= ponto_p.distance_to(
				Vector2(base_p.x, base_p.z)) * 0.01
			if pontos_p > melhor_p:
				melhor_p = pontos_p
				escolhido_p = Vector3(x_p,
					altura(x_p, z_p), z_p)
		posicoes[i] = escolhido_p
		colocadas_p.append([i,
			Vector2(escolhido_p.x, escolhido_p.z)])
		ocorrencia_pedrinha += 1


static func satelites_rochas(defs: Array,
		posicoes: Array) -> Array:
	# Arranque lê a tabela pré-calculada (opção B do
	# loading); o cálculo fica para a ferramenta de
	# regeneração e para quando a tabela não bate com
	# os tipos (terreno/NODE_DEFS mudaram sem regenerar).
	if _tabela_valida(defs) \
			and posicoes.size() == TabelaPosicoes.POSICOES.size():
		var copia: Array = []
		for sat in TabelaPosicoes.SATELITES:
			copia.append((sat as Dictionary).duplicate())
		return copia
	return calcular_satelites_rochas(defs, posicoes)


static func _tabela_valida(defs: Array) -> bool:
	if defs.size() != TabelaPosicoes.TIPOS.size() \
			or defs.size() != TabelaPosicoes.POSICOES.size():
		return false
	for i in defs.size():
		if String(defs[i][0]) != TabelaPosicoes.TIPOS[i]:
			return false
	return true


static func calcular_satelites_rochas(defs: Array,
		posicoes: Array) -> Array:
	# Satelites decorativos: 1-2 fragmentos angulares
	# pequenos junto a cada rocha coletavel (aglomerado
	# natural, sem virar no coletavel nem colisor).
	# Validados contra rota/canal/barco/zonas/declive/
	# limites e distancia a recursos e satelites.
	# Com tabela válida, satélites de donos que não
	# mudaram de sítio e fora da rampa ficam onde
	# estavam (mesma preservação das posições); só os
	# em falta são procurados de novo.
	var resultado: Array = []
	var aceites: Array = []
	var contagem_original := {}
	var contagem_preservada := {}
	if _tabela_valida(defs):
		for sat in TabelaPosicoes.SATELITES:
			var dono_idx := int(sat["indice"])
			contagem_original[dono_idx] = int(
				contagem_original.get(dono_idx, 0)) + 1
			var sp: Vector3 = sat["pos"]
			var dono_atual: Vector3 = posicoes[dono_idx]
			var dono_tabela: Vector3 = \
				TabelaPosicoes.POSICOES[dono_idx]
			if dono_atual.distance_to(dono_tabela) < 0.01 \
					and float(_dist_rampa_ruinas(
						sp.x, sp.z)[0]) >= 1.6 \
					and absf(altura(sp.x, sp.z) + 0.16
						- sp.y) <= 0.25:
				resultado.append(sat.duplicate())
				aceites.append(Vector2(sp.x, sp.z))
				contagem_preservada[dono_idx] = int(
					contagem_preservada.get(dono_idx, 0)) + 1
	for i in defs.size():
		var tipo := String(defs[i][0])
		if tipo not in ["pedra", "rocha", "rocha_praia"]:
			continue
		var dono: Vector3 = posicoes[i]
		var quantos := 2 if _hash_rocha(i, 41.0) < 0.45 else 1
		if _tabela_valida(defs):
			quantos = int(contagem_original.get(i, 0)) \
				- int(contagem_preservada.get(i, 0))
		for k in quantos:
			var colocado := false
			for tentativa in range(28, 128):
				if colocado:
					break
				var ang := _hash_rocha(i,
					50.0 + float(k * 31 + tentativa)) * TAU
				var dist := 1.28 + _hash_rocha(i,
					60.0 + float(k * 31 + tentativa)) * 0.55
				var x := dono.x + cos(ang) * dist
				var z := dono.z + sin(ang) * dist
				if absf(x) > 22.6 or absf(z) > 22.6:
					continue
				var h := altura(x, z)
				if h < 0.70 or h > 5.9 \
						or declive(x, z) > 0.68:
					continue
				if _dist_rota(x, z)[0] < 1.6 \
						or float(_dist_rampa_ruinas(x, z)[0]) < 1.6 \
						or absf(x - centro_canal(z)) < 2.6:
					continue
				if _dist_rect(Vector2(x, z), PLATO_RUINAS) < 1.0 \
						or _dist_rect(Vector2(x, z),
							PLATO_OBELISCO) < 1.0:
					continue
				if x > 8.0 and x < 21.0 and z > 15.0:
					continue
				if x > 19.0 and z > -14.5 and z < -9.5:
					continue
				var livre := true
				for zona in ZONAS_CONSTRUCAO:
					if Vector2(x, z).distance_to(zona[0]) \
							< float(zona[1]):
						livre = false
				if Vector2(x, z).distance_to(
						Vector2(SPAWN.x, SPAWN.z)) < 2.0 \
						or Vector2(x, z).distance_to(Vector2(
							DESTROCOS.x, DESTROCOS.z)) < 2.6:
					livre = false
				for j in defs.size():
					var outro: Vector3 = posicoes[j]
					var d := Vector2(x, z).distance_to(
						Vector2(outro.x, outro.z))
					var minimo := 1.30
					if j == i:
						minimo = 1.22
					elif String(defs[j][0]) in \
							["pedra", "rocha", "rocha_praia"]:
						minimo = 1.40
					elif String(defs[j][0]) in \
							["arbusto", "palmeira", "coqueiro",
								"folhas", "madeira"]:
						# Satelite fora da copa/monte:
						# a folga antiga punha fragmento
						# dentro do arbusto.
						minimo = 1.55
					if d < minimo:
						livre = false
						break
				if livre:
					for outro_sat in aceites:
						if Vector2(x, z).distance_to(
								outro_sat) < 0.75:
							livre = false
							break
				if not livre:
					continue
				aceites.append(Vector2(x, z))
				resultado.append({
					"indice": i,
					"pos": Vector3(x, h + 0.16, z),
					"escala": Vector3(
						0.42 + _hash_rocha(i, 70.0 + k) * 0.26,
						0.34 + _hash_rocha(i, 71.0 + k) * 0.21,
						0.42 + _hash_rocha(i, 72.0 + k) * 0.26),
					"rumo": _hash_rocha(i, 73.0 + k) * TAU,
					"inclinacao": Vector2(
						(_hash_rocha(i, 74.0 + k) - 0.5) * 0.36,
						(_hash_rocha(i, 75.0 + k) - 0.5) * 0.36),
				})
				colocado = true
	return resultado


static func posicoes_recursos(defs: Array) -> Array:
	# Arranque lê a tabela pré-calculada (opção B do
	# loading, 2026-12-16): o cálculo determinístico
	# custava ~97% do arranque para chegar às mesmas
	# posições. Se a tabela não bater com os tipos
	# (terreno/NODE_DEFS mudaram sem regenerar), cai
	# para o cálculo — lento mas correto — e a
	# auditoria do loading acusa a divergência.
	if _tabela_valida(defs):
		var copia: Array = []
		copia.assign(TabelaPosicoes.POSICOES)
		return copia
	return calcular_posicoes_recursos(defs)


static func _reparar_posicoes_tabela(defs: Array) -> Array:
	# Distribuição aprovada preservada (2026-12-16): a
	# tabela é a distribuição que o Marcelo já viu e
	# auditou (rochas sem fileiras, folga da vegetação,
	# amontoados planos). Recalcular do zero a cada
	# ajuste de terreno reespalhava 20-33 nós em cascata
	# e quebrava essas folgas. Com a tabela válida, só
	# os nós invalidados pelo terreno atual (sobre a
	# rampa das ruínas ou com a altura desfasada) são
	# relocalizados, validados contra todos os outros;
	# os restantes ficam exatamente onde estavam.
	var resultado: Array = []
	resultado.assign(TabelaPosicoes.POSICOES)
	for idx in defs.size():
		var tipo := String(defs[idx][0])
		var atual: Vector3 = resultado[idx]
		var limite := 2.0 if tipo in ["pedra", "rocha",
			"rocha_praia"] else 1.7
		if float(_dist_rampa_ruinas(atual.x, atual.z)[0]) \
				>= limite \
				and absf(altura(atual.x, atual.z) - atual.y) \
				<= 0.2:
			continue
		var melhor := atual
		var melhor_pontos := -9999.0
		var gx := -21.0
		while gx <= 21.0:
			var gz := -21.0
			while gz <= 21.0:
				var h := altura(gx, gz)
				var pontos := _candidato_recurso(tipo,
					gx, gz, h, declive(gx, gz))
				if pontos > -900.0:
					var livre := true
					for j in defs.size():
						if j == idx:
							continue
						var outro: Vector3 = resultado[j]
						var tipo_outro := String(defs[j][0])
						var minimo := 1.9
						if tipo in ["pedra", "rocha",
								"rocha_praia"]:
							minimo = maxf(minimo,
								_folga_recurso(tipo_outro))
							if tipo_outro in ["pedra",
									"rocha", "rocha_praia"]:
								minimo = 2.55
						elif tipo_outro in ["pedra",
								"rocha", "rocha_praia"]:
							minimo = maxf(minimo,
								_folga_recurso(tipo))
						if tipo in ["arbusto", "palmeira",
								"coqueiro"] and tipo_outro in \
								["arbusto", "palmeira",
								"coqueiro"]:
							minimo = 3.0
						if Vector2(gx, gz).distance_to(
								Vector2(outro.x, outro.z)) \
								< minimo:
							livre = false
							break
					if livre:
						if tipo in ["pedra", "rocha",
								"rocha_praia"]:
							var colocadas: Array = []
							for j in defs.size():
								if j != idx and String(
										defs[j][0]) in ["pedra",
										"rocha", "rocha_praia"]:
									var outro_r: Vector3 = \
										resultado[j]
									colocadas.append([j, Vector2(
										outro_r.x, outro_r.z)])
							pontos -= _penalidade_alinhamento(
								Vector2(gx, gz), colocadas) * 2.0
						pontos -= Vector2(gx, gz).distance_to(
							Vector2(atual.x, atual.z)) * 0.05
						if pontos > melhor_pontos:
							melhor_pontos = pontos
							melhor = Vector3(gx, h, gz)
				gz += 0.5
			gx += 0.5
		resultado[idx] = melhor
	return resultado


static func calcular_posicoes_recursos(defs: Array) -> Array:
	# Mesmos tipos/índices dos nós de produção (saves de nós
	# coletados continuam válidos), posições redistribuídas
	# no terreno novo: sucata junto aos destroços, areia e
	# rochas da praia a sul, árvores na parte baixa, rocha
	# dura nas encostas, arbustos novos no lugar de parte
	# dos montes de folhas (resources.gd decide o tipo).
	# Com tabela válida vale a reparação local acima; o
	# cálculo completo abaixo é para tabela ausente ou
	# tipos mudados.
	if _tabela_valida(defs):
		return _reparar_posicoes_tabela(defs)
	var candidatos: Array = []
	var gx := -21.0
	while gx <= 21.0:
		var gz := -21.0
		while gz <= 21.0:
			candidatos.append(Vector2(gx, gz))
			gz += 1.0
		gx += 1.0
	var escolhidos: Array = []
	var resultado: Array = []
	var totais := {}
	var ocorrencias := {}
	for def in defs:
		totais[def[0]] = int(totais.get(def[0], 0)) + 1
	for idx in defs.size():
		var tipo: String = defs[idx][0]
		var ocorrencia := int(ocorrencias.get(tipo, 0))
		ocorrencias[tipo] = ocorrencia + 1
		# Espalhar pelo mapa: latitude-alvo por ocorrência
		# (sul primeiro para a primeira noite, depois vale
		# e encostas), em vez de tudo amontoado na praia.
		var fracao := float(ocorrencia) / float(maxi(int(totais[tipo]) - 1, 1))
		var z_alvo := lerpf(16.0, -12.0, fracao)
		if tipo == "pedrinhas" and ocorrencia < 6:
			z_alvo = 15.0 # Pedra inicial a mao garantida
		var pontuados: Array = []
		for c in candidatos:
			# Pedrinhas iniciais: garantia dura de praia
			# sul (a pontuacao suave deixava-as todas a
			# norte quando a praia encheu de rochas/areia:
			# primeira noite sem Pedra a mao perto do spawn).
			if tipo == "pedrinhas" and ocorrencia < 6 \
					and c.y < 10.5:
				continue
			var h := altura(c.x, c.y)
			var decl := declive(c.x, c.y)
			var pontos := _candidato_recurso(tipo, c.x, c.y,
				h, decl)
			if pontos <= -900.0:
				continue
			pontos += Hibrido.hash2(c.x * 3.7 + idx * 13.1,
				c.y * 2.9 - idx * 7.3) * 1.4
			if tipo in ["madeira", "folhas", "arbusto", "pedra",
					"pedrinhas"]:
				pontos -= absf(c.y - z_alvo) * 0.22
			pontuados.append([pontos, c, h])
		pontuados.sort_custom(func(a, b): return a[0] > b[0])
		var minimo := 3.0 if tipo in ["palmeira", "coqueiro",
			"pedra", "rocha", "rocha_praia", "arbusto"] else 1.9
		if tipo == "pedrinhas" and ocorrencia < 6:
			minimo = 1.4
		var escolhido := Vector3(0, altura(0, 15), 15)
		# Se o espaçamento ideal esgotar os candidatos
		# (rochas da praia/minério chegam tarde na lista),
		# relaxa por degraus em vez de empilhar vários nós
		# no mesmo ponto de reserva.
		var achou_geral := false
		for minimo_tentativa in [minimo, 2.4, 2.0, 1.6]:
			if minimo_tentativa > minimo:
				continue
			var achou := false
			for entrada in pontuados:
				var c: Vector2 = entrada[1]
				var livre := true
				for outro in escolhidos:
					if c.distance_to(outro) < minimo_tentativa:
						livre = false
						break
				if livre:
					escolhido = Vector3(c.x, entrada[2], c.y)
					achou = true
					break
			if achou:
				achou_geral = true
				break
		if not achou_geral and tipo == "rocha_praia":
			# Reserva propria na praia oeste/sul, fora do
			# canal, barco, spawn e zonas de construcao.
			for reserva in [Vector2(-20, 18), Vector2(-15, 21),
					Vector2(-10, 19), Vector2(-19, 14),
					Vector2(-13, 16), Vector2(6, 20),
					Vector2(-21, 20), Vector2(-17, 19),
					Vector2(-8, 21), Vector2(-21, 12),
					Vector2(-18, 15), Vector2(-6, 16)]:
				var livre_reserva := true
				for outro in escolhidos:
					if reserva.distance_to(outro) < 1.4:
						livre_reserva = false
						break
				if livre_reserva:
					escolhido = Vector3(reserva.x,
						altura(reserva.x, reserva.y), reserva.y)
					break
		escolhidos.append(Vector2(escolhido.x, escolhido.z))
		resultado.append(escolhido)
	# Rochas fora da grelha: distribuicao natural validada
	# (indices/tipos intactos, save de coletados valido).
	_naturalizar_rochas(defs, resultado)
	# Amontoados de folhas em terreno plano (decisao do
	# Marcelo 2026-12-16): tabela da auditoria de prontidao
	# S5 com ajuste fino dos idx 27/34 para Delta-h = 0
	# (folga >= 0,30, fora de caminho/
	# trilha/arbusto; indices/tipos intactos, save valido).
	var folhas_planas := {
		18: Vector2(-22.0, 17.5), 19: Vector2(-2.5, 14.0),
		22: Vector2(-19.0, 10.5), 23: Vector2(-18.5, 7.5),
		26: Vector2(11.5, 7.0), 27: Vector2(15.0, 7.5),
		30: Vector2(12.5, 9.0), 31: Vector2(5.5, -10.5),
		34: Vector2(10.0, -15.0), 35: Vector2(22.5, -17.5),
	}
	for idx_f in folhas_planas:
		var pf: Vector2 = folhas_planas[idx_f]
		resultado[idx_f] = Vector3(pf.x, altura(pf.x, pf.y), pf.y)
	return resultado


static func construir_progresso(estado: Dictionary) -> float:
	# Fracao 0..1 de construir_passo(), para o loading.
	if estado.is_empty():
		return 0.0
	var fase: int = estado.get("fase", 0)
	if fase == 0:
		return 0.0
	if fase == 1:
		var total: int = maxi(1,
			(estado["dados"]["chunks"] as Array).size())
		return 0.30 * float(estado["indice_chunk"]) / float(total)
	if fase == 2:
		return 0.35
	if fase == 3:
		return 0.35 + 0.35 * float(estado["linha"]) \
			/ float(N + 1)
	if fase == 4:
		return 0.70 + 0.10 * float(estado["linha"]) / 49.0
	if fase == 5:
		return 0.85
	if fase == 6:
		return 0.92
	return 1.0


static func construir_passo(pai: Node3D,
		estado: Dictionary) -> bool:
	# construir() em fatias (fluidez do loading,
	# 2026-12-17): chunks em lotes, colisoes por filas
	# de alturas, ponte/destrocos/monolito em passos
	# proprios. Mesma ordem e mesmos nos de construir()
	# sincrono. Devolve true com estado["resultado"]
	# pronto. Pressupoe dados() ja em cache no caminho
	# fatiado (o loading fatia dados_passo antes); sem
	# cache, dados() constroi sincrono como antes.
	if estado.is_empty():
		estado["fase"] = 0
		estado["indice_chunk"] = 0
		estado["linha"] = 0
		estado["chunks"] = []
		estado["mapa"] = PackedFloat32Array()
		estado["mapa_anexo"] = PackedFloat32Array()
	var fase: int = estado["fase"]
	if fase == 0:
		var raiz := Node3D.new()
		raiz.name = "TerrenoMigracao"
		pai.add_child(raiz)
		estado["raiz"] = raiz
		estado["dados"] = dados()
		estado["fase"] = 1
		return false
	var raiz: Node3D = estado["raiz"]
	if fase == 1:
		var lista: Array = estado["dados"]["chunks"]
		var fim := mini(lista.size(),
			int(estado["indice_chunk"]) + 7)
		while int(estado["indice_chunk"]) < fim:
			var chunk: Dictionary = \
				lista[int(estado["indice_chunk"])]
			var mi := MeshInstance3D.new()
			var celula: Vector2i = chunk["celula"]
			mi.name = "Chunk_%d_%d" % [celula.x, celula.y]
			mi.mesh = chunk["malha"]
			mi.material_override = Hibrido.material()
			# LOD/culling: chunk de 8 m só desenha dentro
			# do alcance da câmara ortográfica (offset
			# ~20 m + meia-vista ~13 m), com fade.
			mi.visibility_range_end = 38.0
			mi.visibility_range_end_margin = 0.0
			mi.visibility_range_fade_mode = \
				GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			raiz.add_child(mi)
			(estado["chunks"] as Array).append(mi)
			estado["indice_chunk"] = \
				int(estado["indice_chunk"]) + 1
		if int(estado["indice_chunk"]) >= lista.size():
			Hibrido.aplicar_estacao("primavera")
			estado["fase"] = 2
		return false
	if fase == 2:
		var agua := MeshInstance3D.new()
		agua.name = "AguaCanal"
		agua.mesh = dados_agua()["malha"]
		agua.material_override = Hibrido.material_agua()
		agua.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		agua.visibility_range_end = 44.0
		agua.visibility_range_end_margin = 0.0
		raiz.add_child(agua)
		estado["agua"] = agua
		estado["fase"] = 3
		estado["linha"] = 0
		return false
	if fase == 3:
		var mapa: PackedFloat32Array = estado["mapa"]
		var fim3 := mini(N + 1, int(estado["linha"]) + 16)
		while int(estado["linha"]) < fim3:
			var j: int = estado["linha"]
			for i in N + 1:
				mapa.append(altura(
					-TAM * 0.5 + float(i) * CEL,
					-TAM * 0.5 + float(j) * CEL))
			estado["linha"] = j + 1
		estado["mapa"] = mapa
		if int(estado["linha"]) >= N + 1:
			var corpo := StaticBody3D.new()
			corpo.name = "ColisaoTerreno"
			var forma := HeightMapShape3D.new()
			forma.map_width = N + 1
			forma.map_depth = N + 1
			forma.map_data = mapa
			var colisor := CollisionShape3D.new()
			colisor.shape = forma
			colisor.scale = Vector3(CEL, 1.0, CEL)
			corpo.add_child(colisor)
			raiz.add_child(corpo)
			estado["corpo"] = corpo
			estado["fase"] = 4
			estado["linha"] = 0
		return false
	if fase == 4:
		# Colisao propria do anexo (HeightMap 16x24 m
		# centrado em (32,-12)); a do mapa original fica
		# intacta e a costura partilha as alturas x=24.
		var mapa_anexo: PackedFloat32Array = \
			estado["mapa_anexo"]
		var fim4 := mini(49, int(estado["linha"]) + 16)
		while int(estado["linha"]) < fim4:
			var j4: int = estado["linha"]
			for i in 33:
				mapa_anexo.append(altura(
					24.0 + float(i) * CEL,
					-24.0 + float(j4) * CEL))
			estado["linha"] = j4 + 1
		estado["mapa_anexo"] = mapa_anexo
		if int(estado["linha"]) >= 49:
			var corpo_anexo := StaticBody3D.new()
			corpo_anexo.name = "ColisaoAnexoBosque"
			var forma_anexo := HeightMapShape3D.new()
			forma_anexo.map_width = 33
			forma_anexo.map_depth = 49
			forma_anexo.map_data = mapa_anexo
			var colisor_anexo := CollisionShape3D.new()
			colisor_anexo.shape = forma_anexo
			colisor_anexo.scale = Vector3(CEL, 1.0, CEL)
			colisor_anexo.position = Vector3(32.0, 0.0, -12.0)
			corpo_anexo.add_child(colisor_anexo)
			raiz.add_child(corpo_anexo)
			estado["corpo_anexo"] = corpo_anexo
			# Base da maquete do anexo, alinhada com a
			# atual (topo a y=-1,6, margem a volta do L).
			var base_anexo := MeshInstance3D.new()
			base_anexo.name = "BaseAnexoBosque"
			var caixa_base := BoxMesh.new()
			caixa_base.size = Vector3(17.0, 1.0, 25.0)
			var mat_base := StandardMaterial3D.new()
			mat_base.albedo_color = Color(0.36, 0.24, 0.16)
			mat_base.roughness = 0.95
			caixa_base.material = mat_base
			base_anexo.mesh = caixa_base
			base_anexo.position = Vector3(32.0, -2.1, -12.0)
			raiz.add_child(base_anexo)
			estado["base_anexo"] = base_anexo
			estado["fase"] = 5
		return false
	if fase == 5:
		_ponte(raiz)
		estado["fase"] = 6
		return false
	if fase == 6:
		_destrocos(raiz)
		estado["fase"] = 7
		return false
	var construtor = Monolito.new()
	var solidos_obelisco: Array = construtor.construir(raiz,
		OBELISCO_POS)
	estado["resultado"] = {"raiz": raiz,
		"chunks": estado["chunks"], "agua": estado["agua"],
		"corpo": estado["corpo"],
		"corpo_anexo": estado["corpo_anexo"],
		"base_anexo": estado["base_anexo"],
		"solidos_obelisco": solidos_obelisco,
		"dados": estado["dados"]}
	estado["fase"] = 8
	return true


static func construir(pai: Node3D) -> Dictionary:
	var estado := {}
	while not construir_passo(pai, estado):
		pass
	return estado["resultado"]
