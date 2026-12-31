extends RefCounted
## Visual do Nino em producao: campones medieval da epoca
## (aprovado pelo Marcelo em 2026-12-27, previa
## nino-campones-previa). Identidade preservada: cabeca
## grande, cabelo castanho em mechas com volume, franja
## acima das sobrancelhas determinadas, olhos grandes,
## lenco laranja em V, sem pescoco, escala 2,59 m.
## Roupa de epoca em camadas: tunica verde-musgo com
## lateral em tres valores, camisa/avental de linho gasto,
## amarracao, cinto de couro com fivela, calca russet
## escura, faixas nas pernas, botas de dobra, alca fina,
## alforje, bolsa, odre, rolo de cobertor, bainha de faca,
## colher e machadinha de trabalho na mao direita.
##
## Metodo campeao (Guerreiro das Sombras v2, fechado no
## S24): auditoria, profundidade/transicoes, atlas
## procedural 512 em grandes zonas gerado em codigo (sem
## arquivo novo no APK), 6 materiais ativos e fusao por
## pivo + material em ArrayMesh: 154 caixas -> 23
## superficies fundidas (+ olhos/sobrancelhas proprios).
##
## Abordagem: reconstruir as malhas sob os MESMOS pivos de
## producao (CorpoGrupo, CabecaGrupo, Perna*, Braco*) e
## esconder as malhas antigas da cena. Nenhum pivo,
## colisao, AnimationTree ou API de nino.gd muda. Cotovelo
## (Cotovelo*) e canela/tornozelo sao pivos novos criados
## aqui, como ja era a canela; o cotovelo nasce com dobra
## leve constante (o codigo de animacao nao o escreve) e
## a machadinha nasce inclinada para nao tocar o chao em
## repouso. Os olhos continuam nos nos OlhoEsquerdo/Direito
## (o piscar em codigo escala esses nos) e as
## sobrancelhas nos nos proprios. A machadinha vive no
## no FerramentaCampones: o vilarejo a esconde quando
## espada/arco/vara estao na mao, sem duplicar arma.

const TILES := {
	"pele": [Color(0.94, 0.62, 0.44), "liso"],
	"pele_escura": [Color(0.80, 0.48, 0.33), "liso"],
	"cabelo": [Color(0.26, 0.17, 0.11), "mechas"],
	"cabelo_claro": [Color(0.38, 0.26, 0.16), "mechas"],
	"lenco": [Color(0.90, 0.32, 0.04), "tecido"],
	"lenco_escuro": [Color(0.74, 0.23, 0.03), "tecido"],
	"tunica": [Color(0.23, 0.29, 0.16), "tecido"],
	"tunica_clara": [Color(0.34, 0.41, 0.23), "tecido"],
	"tunica_escura": [Color(0.13, 0.19, 0.10), "tecido"],
	"linho": [Color(0.54, 0.44, 0.31), "tecido"],
	"linho_escuro": [Color(0.43, 0.34, 0.24), "tecido"],
	"calca": [Color(0.25, 0.14, 0.09), "tecido"],
	"calca_clara": [Color(0.31, 0.19, 0.12), "tecido"],
	"remendo": [Color(0.35, 0.25, 0.15), "tecido"],
	"couro": [Color(0.42, 0.27, 0.15), "couro"],
	"couro_escuro": [Color(0.29, 0.18, 0.10), "couro"],
	"couro_claro": [Color(0.56, 0.38, 0.22), "couro"],
	"madeira": [Color(0.55, 0.38, 0.22), "madeira"],
	"madeira_escura": [Color(0.40, 0.26, 0.15), "madeira"],
	"ferro": [Color(0.34, 0.38, 0.44), "metal"],
	"ferro_claro": [Color(0.68, 0.72, 0.78), "metal"],
	"latao": [Color(0.72, 0.55, 0.28), "metal"],
	"branco": [Color(0.97, 0.96, 0.93), "liso"],
	"olho": [Color(0.10, 0.09, 0.09), "liso"],
	"boca": [Color(0.50, 0.28, 0.20), "liso"],
	"corda": [Color(0.52, 0.42, 0.28), "tecido"],
}

static var _specs: Array = []
static var _materiais := {}
static var _atlas: ImageTexture
static var _tile_index := {}

static func _box(pivo: Node3D, nome: String, pos: Vector3, tam: Vector3, tile: String,
		material := "tecido", rot := Vector3.ZERO, grupo := "") -> void:
	_specs.append({
		"pivo": pivo, "nome": nome, "pos": pos, "tam": tam, "tile": tile,
		"material": material, "rot": rot, "grupo": grupo if grupo != "" else pivo.name,
	})

static func _criar_atlas_e_materiais() -> void:
	if _atlas != null:
		return
	var nomes := TILES.keys()
	nomes.sort()
	for i in nomes.size():
		_tile_index[nomes[i]] = i
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for nome in nomes:
		var idx: int = _tile_index[nome]
		var ox := (idx % 8) * 64
		var oy := (idx / 8) * 64
		var base: Color = TILES[nome][0]
		var padrao: String = TILES[nome][1]
		for y in 64:
			for x in 64:
				var f := 1.0
				match padrao:
					"tecido":
						f = 0.985 + 0.015 * float((x / 16 + y / 16) % 2)
					"couro":
						f = 0.965 + 0.035 * sin(float(x) * 0.14 + float(y) * 0.30)
					"madeira":
						f = 0.94 + 0.06 * sin(float(x) * 0.30 + sin(float(y) * 0.12) * 1.5)
					"mechas":
						f = 0.97 + 0.03 * float((x / 16) % 2)
					"metal":
						f = 0.97 + 0.03 * sin(float(y) * 0.25)
				img.set_pixel(ox + x, oy + y, Color(base.r * f, base.g * f, base.b * f))
	img.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(img)
	var defs := {
		"tecido": [0.92, 0.0, 0.22], "couro": [0.78, 0.0, 0.28],
		"pele": [0.62, 0.0, 0.32], "cabelo": [0.82, 0.0, 0.25],
		"metal": [0.42, 0.55, 0.42], "olho": [0.22, 0.0, 0.55],
	}
	for nome in defs:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _atlas
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.roughness = defs[nome][0]
		m.metallic = defs[nome][1]
		m.metallic_specular = defs[nome][2]
		m.vertex_color_use_as_albedo = false
		_materiais[nome] = m

static func _corpo(c: Node3D) -> void:
	# Tunica em camadas: peito, cintura, laterais e costas com profundidade.
	_box(c, "quadril_calca", Vector3(0, -0.03, 0), Vector3(0.60, 0.18, 0.46), "calca")
	_box(c, "tunica_cintura", Vector3(0, 0.17, 0), Vector3(0.62, 0.30, 0.48), "tunica")
	_box(c, "tunica_peito", Vector3(0, 0.43, 0), Vector3(0.68, 0.30, 0.50), "tunica")
	_box(c, "tunica_costas", Vector3(0, 0.34, -0.26), Vector3(0.62, 0.50, 0.07), "tunica_escura")
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_box(c, "peito_painel" + s, Vector3(0.19 * lado, 0.46, 0.252), Vector3(0.28, 0.27, 0.065),
			"tunica_clara" if lado < 0.0 else "tunica", "tecido", Vector3(-5, -8 * lado, 0))
		# Lateral em tres valores e costura de corda: quebra o bloco verde
		# liso no perfil sem criar superficie/material novo.
		_box(c, "tunica_lateral_alta" + s, Vector3(0.325 * lado, 0.49, 0.01), Vector3(0.06, 0.20, 0.44),
			"tunica_clara", "tecido", Vector3(0, 0, -3 * lado))
		_box(c, "tunica_lateral_meio" + s, Vector3(0.33 * lado, 0.32, -0.02), Vector3(0.06, 0.18, 0.42),
			"tunica", "tecido", Vector3(0, 0, -4 * lado))
		_box(c, "tunica_lateral_baixa" + s, Vector3(0.325 * lado, 0.16, 0.01), Vector3(0.06, 0.17, 0.44),
			"tunica_escura", "tecido", Vector3(0, 0, -5 * lado))
		_box(c, "ombro_tunica" + s, Vector3(0.34 * lado, 0.585, -0.02), Vector3(0.24, 0.11, 0.42), "tunica_clara")
		_box(c, "gola_lateral" + s, Vector3(0.20 * lado, 0.605, 0.19), Vector3(0.24, 0.07, 0.08),
			"linho_escuro", "tecido", Vector3(0, -18 * lado, 10 * lado))
	# Camisa interna estreita: um V curto e um unico X, respiro no peito.
	_box(c, "linho_v1", Vector3(0, 0.53, 0.282), Vector3(0.19, 0.11, 0.032), "linho")
	_box(c, "linho_v2", Vector3(0, 0.45, 0.288), Vector3(0.12, 0.10, 0.032), "linho_escuro")
	_box(c, "amarra_a", Vector3(0, 0.39, 0.302), Vector3(0.04, 0.15, 0.024),
		"couro_escuro", "couro", Vector3(0, 0, 36))
	_box(c, "amarra_b", Vector3(0, 0.39, 0.306), Vector3(0.04, 0.15, 0.024),
		"couro", "couro", Vector3(0, 0, -36))
	# Avental curto e estreito so na cintura; sem bolso/remendo no peito.
	_box(c, "avental", Vector3(0, 0.13, 0.278), Vector3(0.28, 0.24, 0.03), "linho_escuro")
	_box(c, "avental_barra", Vector3(0, 0.025, 0.286), Vector3(0.30, 0.04, 0.033), "remendo")
	# Lenco laranja de identidade sobre a gola, ponta curta em V.
	_box(c, "lenco_volta", Vector3(0, 0.63, 0.01), Vector3(0.48, 0.09, 0.44), "lenco")
	_box(c, "lenco_dobra", Vector3(0, 0.585, 0.035), Vector3(0.42, 0.04, 0.42), "lenco_escuro")
	_box(c, "lenco_no", Vector3(0, 0.575, 0.275), Vector3(0.13, 0.08, 0.05), "lenco_escuro")
	_box(c, "lenco_ponta1", Vector3(0, 0.505, 0.308), Vector3(0.22, 0.07, 0.028), "lenco")
	_box(c, "lenco_ponta2", Vector3(0, 0.445, 0.312), Vector3(0.14, 0.06, 0.028), "lenco_escuro")
	_box(c, "lenco_ponta3", Vector3(0, 0.395, 0.316), Vector3(0.07, 0.05, 0.028), "lenco")
	# Cinto de couro, fivela simples e ponta solta.
	_box(c, "cinto", Vector3(0, 0.08, 0), Vector3(0.70, 0.12, 0.52), "couro", "couro")
	_box(c, "cinto_borda", Vector3(0, 0.145, 0), Vector3(0.71, 0.025, 0.53), "couro_claro", "couro")
	_box(c, "fivela", Vector3(0, 0.08, 0.272), Vector3(0.15, 0.10, 0.035), "latao", "metal")
	_box(c, "fivela_vao", Vector3(0, 0.08, 0.292), Vector3(0.09, 0.05, 0.018), "couro_escuro", "couro")
	_box(c, "cinto_ponta", Vector3(0.16, -0.015, 0.268), Vector3(0.09, 0.20, 0.03),
		"couro", "couro", Vector3(0, 0, -8))
	# Saia da tunica com fendas: avental central estreito e laterais
	# afastadas, para a coxa girar sem atravessar o tecido rigido.
	# Abas frontais/traseiras vivem nos pivôs das pernas (_perna),
	# acompanhando a coxa como saia partida da túnica.
	for lado in [-1.0, 1.0]:
		var s := "E" if lado < 0.0 else "D"
		_box(c, "saia_lateral" + s, Vector3(0.435 * lado, 0.035, 0), Vector3(0.05, 0.12, 0.28),
			"tunica", "tecido", Vector3(0, 0, -5 * lado), "saia")
		_box(c, "saia_lateral_barra" + s, Vector3(0.44 * lado, -0.045, 0), Vector3(0.045, 0.05, 0.29),
			"tunica_escura", "tecido", Vector3(0, 0, -5 * lado), "saia")
	# Alca fina e mais lateral, sem atravessar o centro do peito.
	for i in 2:
		var t := float(i)
		_box(c, "alca_alforje%d" % i, Vector3(lerpf(0.29, 0.05, t), lerpf(0.50, 0.27, t), 0.296),
			Vector3(0.05, 0.24, 0.026), "couro_escuro", "couro", Vector3(0, 0, 38))
	# Alforje atras do quadril esquerdo, bolsa direita, odre e rolo de cobertor.
	_box(c, "alforje", Vector3(-0.20, 0.16, -0.42), Vector3(0.32, 0.32, 0.17),
		"couro_claro", "couro", Vector3(0, 8, 4), "alforje")
	_box(c, "alforje_aba", Vector3(-0.21, 0.27, -0.505), Vector3(0.33, 0.15, 0.04),
		"couro", "couro", Vector3(0, 8, 4), "alforje")
	_box(c, "alforje_fivela", Vector3(-0.21, 0.18, -0.52), Vector3(0.09, 0.09, 0.03),
		"latao", "metal", Vector3(0, 8, 0), "alforje")
	_box(c, "alforje_bolso", Vector3(-0.20, 0.06, -0.515), Vector3(0.20, 0.15, 0.04),
		"couro_escuro", "couro", Vector3(0, 8, 4), "alforje")
	_box(c, "bolsa_cinto", Vector3(0.31, 0.07, -0.42), Vector3(0.17, 0.20, 0.13),
		"couro", "couro", Vector3(0, -8, -4), "alforje")
	_box(c, "bolsa_aba", Vector3(0.32, 0.15, -0.485), Vector3(0.18, 0.09, 0.04),
		"couro_escuro", "couro", Vector3(0, -8, -4), "alforje")
	# Odre e rolo no grupo "bagagem": fundem em malhas
	# proprias p/ o vestuario os esconder com peitoral de
	# ferro/aco (previa skins-armaduras). Alforje fica.
	_box(c, "odre", Vector3(0.22, 0.24, -0.42), Vector3(0.22, 0.34, 0.17),
		"couro_escuro", "couro", Vector3(0, 0, -7), "bagagem")
	_box(c, "odre_gargalo", Vector3(0.19, 0.46, -0.42), Vector3(0.09, 0.12, 0.10),
		"couro", "couro", Vector3(0, 0, -12), "bagagem")
	_box(c, "rolo_cobertor", Vector3(-0.02, 0.52, -0.40), Vector3(0.56, 0.15, 0.19), "calca_clara", "tecido", Vector3.ZERO, "bagagem")
	_box(c, "rolo_meio", Vector3(-0.02, 0.53, -0.40), Vector3(0.34, 0.17, 0.21), "remendo", "tecido", Vector3.ZERO, "bagagem")
	for x in [-0.24, 0.20]:
		_box(c, "tira_rolo", Vector3(x, 0.525, -0.40), Vector3(0.06, 0.17, 0.23), "couro_escuro", "couro", Vector3.ZERO, "bagagem")
	# Bainha de faca e colher de madeira no cinto.
	_box(c, "bainha_faca", Vector3(0.27, -0.08, 0.25), Vector3(0.09, 0.28, 0.06),
		"couro_escuro", "couro", Vector3(0, 0, -10))
	_box(c, "cabo_faca", Vector3(0.245, 0.09, 0.265), Vector3(0.06, 0.13, 0.06),
		"madeira_escura", "couro", Vector3(0, 0, -10))
	_box(c, "colher_cabo", Vector3(-0.34, -0.10, -0.27), Vector3(0.045, 0.30, 0.045),
		"madeira", "couro", Vector3(0, 0, 9))
	_box(c, "colher_concha", Vector3(-0.365, 0.06, -0.285), Vector3(0.10, 0.13, 0.04),
		"madeira", "couro", Vector3(0, 0, 9))

static func _cabeca(c: Node3D) -> void:
	# Medidas e cabelo exatamente na linguagem do Nino de producao.
	_box(c, "cabeca", Vector3(0, 0.26, 0), Vector3(0.74, 0.60, 0.56), "pele", "pele")
	for lado in [-1.0, 1.0]:
		_box(c, "orelha", Vector3(0.385 * lado, 0.24, 0), Vector3(0.06, 0.16, 0.13),
			"pele_escura", "pele")
	_box(c, "cabelo_base", Vector3(0, 0.575, -0.03), Vector3(0.78, 0.11, 0.60), "cabelo", "cabelo")
	var topo := [
		[-0.28, 0.645, 0.10, 0.20, 0.09, 0.30, 0], [-0.09, 0.66, 0.12, 0.20, 0.10, 0.28, 1],
		[0.10, 0.65, 0.10, 0.20, 0.09, 0.30, 0], [0.28, 0.635, 0.08, 0.18, 0.08, 0.28, 1],
		[-0.24, 0.68, -0.14, 0.22, 0.10, 0.30, 1], [-0.03, 0.695, -0.12, 0.22, 0.11, 0.32, 0],
		[0.19, 0.675, -0.15, 0.20, 0.09, 0.28, 1], [-0.12, 0.715, -0.24, 0.24, 0.08, 0.22, 0],
		[0.12, 0.705, -0.25, 0.22, 0.08, 0.20, 1],
	]
	for i in topo.size():
		var m: Array = topo[i]
		_box(c, "mecha_topo%d" % i, Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]),
			"cabelo_claro" if m[6] == 1 else "cabelo", "cabelo")
	_box(c, "franja_base", Vector3(0, 0.565, 0.24), Vector3(0.72, 0.11, 0.10), "cabelo", "cabelo")
	var franja := [[-0.30, 0.565, 0.11, 0.13], [-0.15, 0.555, 0.10, 0.15],
		[-0.01, 0.575, 0.11, 0.11], [0.13, 0.55, 0.10, 0.16], [0.28, 0.565, 0.11, 0.13]]
	for i in franja.size():
		var m: Array = franja[i]
		_box(c, "mecha_franja%d" % i, Vector3(m[0], m[1], 0.255), Vector3(m[2], m[3], 0.13),
			"cabelo_claro" if i % 2 == 1 else "cabelo", "cabelo")
	_box(c, "cabelo_tras", Vector3(0, 0.38, -0.28), Vector3(0.76, 0.42, 0.10), "cabelo", "cabelo")
	_box(c, "cabelo_tras_degrau", Vector3(0, 0.18, -0.31), Vector3(0.66, 0.12, 0.10),
		"cabelo_claro", "cabelo")
	for lado in [-1.0, 1.0]:
		_box(c, "cabelo_lado", Vector3(0.37 * lado, 0.42, -0.06), Vector3(0.08, 0.36, 0.48),
			"cabelo", "cabelo")
		_box(c, "costeleta", Vector3(0.38 * lado, 0.32, 0.22), Vector3(0.06, 0.18, 0.10),
			"cabelo", "cabelo")
	_box(c, "cabelo_nuca", Vector3(0, 0.10, -0.30), Vector3(0.62, 0.22, 0.10), "cabelo", "cabelo")
	_box(c, "nariz", Vector3(0, 0.20, 0.29), Vector3(0.06, 0.09, 0.04), "pele_escura", "pele")
	_box(c, "nariz_ponta", Vector3(0, 0.16, 0.295), Vector3(0.09, 0.035, 0.045), "pele_escura", "pele")
	_box(c, "boca", Vector3(0, 0.075, 0.285), Vector3(0.18, 0.035, 0.02), "boca", "pele")

static func _braco(braco: Node3D, ante: Node3D, lado: float) -> void:
	_box(braco, "manga_ombro", Vector3(0, -0.03, 0), Vector3(0.28, 0.15, 0.38), "tunica_clara")
	_box(braco, "manga", Vector3(0, -0.17, 0), Vector3(0.25, 0.29, 0.35), "tunica")
	_box(braco, "manga_lateral_alta", Vector3(0.13 * lado, -0.10, 0.02), Vector3(0.04, 0.13, 0.31),
		"tunica_clara")
	_box(braco, "manga_lateral_baixa", Vector3(0.13 * lado, -0.24, -0.02), Vector3(0.04, 0.14, 0.31),
		"tunica_escura")
	_box(braco, "manga_barra", Vector3(0, -0.315, 0), Vector3(0.26, 0.055, 0.36), "tunica_escura")
	_box(ante, "antebraco_linho", Vector3(0, -0.13, 0), Vector3(0.22, 0.29, 0.32), "linho_escuro")
	_box(ante, "antebraco_sombra", Vector3(0.115 * lado, -0.13, 0), Vector3(0.04, 0.27, 0.30),
		"linho_escuro")
	_box(ante, "punho_couro", Vector3(0, -0.285, 0), Vector3(0.26, 0.07, 0.34), "couro", "couro")
	_box(ante, "mao", Vector3(0, -0.38, 0.01), Vector3(0.21, 0.16, 0.29), "pele_escura", "pele")
	_box(ante, "dedos", Vector3(0, -0.43, 0.10), Vector3(0.19, 0.09, 0.10), "pele", "pele")
	_box(ante, "polegar", Vector3(-0.11 * lado, -0.37, 0.10), Vector3(0.06, 0.13, 0.09),
		"pele", "pele", Vector3(0, 0, 12 * lado))

static func _ferramenta(f: Node3D) -> void:
	# Machadinha simples de trabalho, sempre na mao direita.
	_box(f, "cabo", Vector3(0, -0.10, 0), Vector3(0.075, 0.56, 0.075), "madeira", "couro", Vector3.ZERO, "ferramenta")
	_box(f, "cabo_punho", Vector3(0, 0.02, 0), Vector3(0.09, 0.18, 0.09), "couro_escuro", "couro", Vector3.ZERO, "ferramenta")
	_box(f, "cabeca_machado", Vector3(0.10, -0.28, 0), Vector3(0.20, 0.15, 0.085), "ferro", "metal", Vector3.ZERO, "ferramenta")
	_box(f, "lamina_machado", Vector3(0.21, -0.30, 0), Vector3(0.09, 0.22, 0.065), "ferro", "metal", Vector3.ZERO, "ferramenta")
	_box(f, "barba_machado", Vector3(0.17, -0.42, 0), Vector3(0.13, 0.08, 0.065), "ferro", "metal", Vector3.ZERO, "ferramenta")
	_box(f, "fio_machado", Vector3(0.27, -0.32, 0), Vector3(0.045, 0.30, 0.05), "ferro_claro", "metal", Vector3.ZERO, "ferramenta")
	_box(f, "olhal_machado", Vector3(0, -0.28, 0), Vector3(0.12, 0.19, 0.11), "ferro", "metal", Vector3.ZERO, "ferramenta")
	_box(f, "cunha_machado", Vector3(0, -0.165, 0), Vector3(0.07, 0.05, 0.07), "madeira_escura", "couro", Vector3.ZERO, "ferramenta")

static func _perna(perna: Node3D, canela: Node3D, torno: Node3D, lado: float) -> void:
	_box(perna, "saia_frente", Vector3(0, -0.02, 0.205), Vector3(0.25, 0.22, 0.05),
		"tunica", "tecido", Vector3(6, 0, 0), "saia")
	_box(perna, "saia_frente_barra", Vector3(0, -0.135, 0.225), Vector3(0.26, 0.035, 0.05),
		"tunica_escura", "tecido", Vector3(6, 0, 0), "saia")
	_box(perna, "saia_costas", Vector3(0, -0.02, -0.205), Vector3(0.25, 0.22, 0.05),
		"tunica_escura", "tecido", Vector3(-6, 0, 0), "saia")
	_box(perna, "coxa", Vector3(0, -0.16, 0), Vector3(0.29, 0.24, 0.34), "calca")
	_box(perna, "coxa_lateral", Vector3(0.15 * lado, -0.16, 0), Vector3(0.045, 0.22, 0.30), "calca")
	_box(perna, "remendo_joelho", Vector3(0.05 * lado, -0.25, 0.19), Vector3(0.11, 0.09, 0.03), "remendo")
	_box(canela, "canela_calca", Vector3(0, -0.075, 0), Vector3(0.25, 0.20, 0.32), "calca")
	_box(canela, "bainha_calca", Vector3(0, -0.17, 0), Vector3(0.28, 0.07, 0.35), "calca")
	for i in 2:
		var y := -0.06 - i * 0.09
		_box(canela, "faixa_perna%d" % i, Vector3(0, y, 0), Vector3(0.27, 0.045, 0.34),
			"couro_escuro", "tecido")
	_box(torno, "bota_cano", Vector3(0, 0.055, -0.02), Vector3(0.29, 0.13, 0.35), "couro", "couro")
	_box(torno, "bota_dobra", Vector3(0, 0.115, -0.02), Vector3(0.31, 0.055, 0.37), "couro_claro", "couro")
	_box(torno, "bota", Vector3(0, 0.005, 0.01), Vector3(0.28, 0.11, 0.38), "couro", "couro")
	_box(torno, "bota_biqueira", Vector3(0, 0.008, 0.175), Vector3(0.26, 0.10, 0.05), "couro_escuro", "couro")
	_box(torno, "bota_sola", Vector3(0, -0.042, 0.005), Vector3(0.30, 0.035, 0.39), "couro_escuro", "couro")
	_box(torno, "bota_tira", Vector3(0, 0.025, -0.02), Vector3(0.30, 0.04, 0.36), "couro_escuro", "couro")

static func _fundir() -> int:
	var grupos := {}
	for spec in _specs:
		var pivo: Node3D = spec["pivo"]
		var chave: String = str(pivo.get_instance_id()) + "|" + str(spec["material"])
		# Grupo "bagagem" (odre/rolo) funde a parte: o
		# vestuario esconde-o com peitoral de ferro/aco.
		if String(spec["grupo"]) == "bagagem":
			chave += "|bagagem"
		if not grupos.has(chave):
			grupos[chave] = {"pivo": pivo, "material": spec["material"], "itens": [],
				"bagagem": String(spec["grupo"]) == "bagagem"}
		grupos[chave]["itens"].append(spec)
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	var criadas := 0
	for chave in grupos:
		var grupo: Dictionary = grupos[chave]
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var uvs := PackedVector2Array()
		var cores := PackedColorArray()
		var indices := PackedInt32Array()
		for spec in grupo["itens"]:
			var rot: Vector3 = spec["rot"]
			var basis := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
			var xf := Transform3D(basis, spec["pos"])
			var meio: Vector3 = spec["tam"] * 0.5
			var idx: int = _tile_index[spec["tile"]]
			var uv0 := Vector2(float(idx % 8) / 8.0, float(idx / 8) / 8.0)
			var uv_tam := Vector2(1.0 / 8.0, 1.0 / 8.0)
			var margem := uv_tam * 0.06
			for face in faces:
				var n: Vector3 = face[0]
				var u: Vector3 = face[1]
				var v: Vector3 = face[2]
				var centro := n * meio
				var eu := u * meio
				var ev := v * meio
				var locais := [centro - eu - ev, centro + eu - ev, centro + eu + ev, centro - eu + ev]
				var uv_cantos := [
					uv0 + margem, uv0 + Vector2(uv_tam.x - margem.x, margem.y),
					uv0 + uv_tam - margem, uv0 + Vector2(margem.x, uv_tam.y - margem.y)]
				var base := verts.size()
				var ao := 0.88 if n.y < -0.9 else (1.0 if n.y > 0.9 else 0.96)
				for i in 4:
					verts.append(xf * locais[i])
					normais.append((basis * n).normalized())
					uvs.append(uv_cantos[i])
					cores.append(Color(ao, ao, ao))
				indices.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cores
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _materiais[grupo["material"]])
		var mi := MeshInstance3D.new()
		mi.name = "Fundido_" + grupo["pivo"].name + "_" + grupo["material"] \
			+ ("_bagagem" if bool(grupo.get("bagagem", false)) else "")
		mi.mesh = malha
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		grupo["pivo"].add_child(mi)
		criadas += 1
	return criadas


## Aplica o visual a uma instancia real de scenes/nino.tscn.
## Idempotente (meta): instancias da Mochila e do laboratorio
## chamam outra vez sem duplicar. Devolve o numero de caixas.
static func aplicar(nino: Node3D) -> int:
	if nino.has_meta("nino_visual_aplicado"):
		return 0
	nino.set_meta("nino_visual_aplicado", true)
	_criar_atlas_e_materiais()
	_specs.clear()
	# Esconder malhas antigas (menos olhos/sobrancelhas,
	# reutilizados, e a sombra de contato).
	for caminho in [
		"CorpoGrupo/Corpo", "CorpoGrupo/OmbroEsquerdo", "CorpoGrupo/OmbroDireito",
		"CorpoGrupo/Colarinho", "CorpoGrupo/Bolso", "CorpoGrupo/Cinto",
		"CabecaGrupo/Cabeca", "CabecaGrupo/CabeloBase", "CabecaGrupo/CabeloTopo",
		"CabecaGrupo/CabeloTras", "CabecaGrupo/Franja", "CabecaGrupo/FranjaMeio",
		"CabecaGrupo/Nariz", "CabecaGrupo/Sorriso",
		"CabecaGrupo/BochechaEsquerda", "CabecaGrupo/BochechaDireita",
		"PernaEsquerda/PernaMesh", "PernaEsquerda/SapatoEsquerdo",
		"PernaDireita/PernaMesh", "PernaDireita/SapatoDireito",
		"BracoEsquerdo/MangaEsquerda", "BracoEsquerdo/AntebracoEsquerdo", "BracoEsquerdo/MaoEsquerda",
		"BracoDireito/MangaDireita", "BracoDireito/AntebracoDireito", "BracoDireito/MaoDireita",
	]:
		(nino.get_node(caminho) as MeshInstance3D).visible = false

	var corpo: Node3D = nino.get_node("CorpoGrupo")
	var cabeca: Node3D = nino.get_node("CabecaGrupo")
	_corpo(corpo)
	_cabeca(cabeca)
	# Olhos: reutilizar os nos (piscar em codigo), branco +
	# pupila + brilho fundidos sob cada olho.
	for lado in [-1.0, 1.0]:
		var olho: MeshInstance3D = nino.get_node(
			"CabecaGrupo/OlhoEsquerdo" if lado < 0.0 else "CabecaGrupo/OlhoDireito")
		olho.mesh = null
		olho.position = Vector3(0.175 * lado, 0.27, 0.275)
		olho.rotation = Vector3.ZERO
		_box(olho, "branco", Vector3.ZERO, Vector3(0.17, 0.21, 0.03), "branco", "olho")
		_box(olho, "pupila", Vector3(0, 0, 0.0175), Vector3(0.085, 0.145, 0.02), "olho", "olho")
		_box(olho, "brilho", Vector3(-0.018 * lado, 0.045, 0.0325),
			Vector3(0.03, 0.04, 0.01), "branco", "olho")
		# Sobrancelhas inclinadas (determinado), separadas da
		# franja: lado interno baixo, sem tocar nas mechas.
		var sob: MeshInstance3D = nino.get_node(
			"CabecaGrupo/SobrancelhaEsquerda" if lado < 0.0 else "CabecaGrupo/SobrancelhaDireita")
		sob.mesh = null
		sob.position = Vector3(0.175 * lado, 0.425, 0.29)
		sob.rotation = Vector3(0, 0, 0.26 * lado)
		_box(sob, "sobrancelha", Vector3.ZERO, Vector3(0.19, 0.045, 0.03),
			"cabelo", "cabelo")
	# Bracos com cotovelo: manga no Braco*, antebraco/mao no
	# Antebraco* (dobra leve constante, mao a frente do quadril).
	for lado in [-1.0, 1.0]:
		var braco: Node3D = nino.get_node(
			"BracoEsquerdo" if lado < 0.0 else "BracoDireito")
		var ante := Node3D.new()
		ante.name = "CotoveloEsquerdo" if lado < 0.0 else "CotoveloDireito"
		ante.position = Vector3(0, -0.32, 0)
		ante.rotation.x = -0.22
		braco.add_child(ante)
		_braco(braco, ante, lado)
		if lado > 0.0:
			# Machadinha inclinada para tras: a ponta nao toca
			# o chao em repouso nem no balanco da passada.
			var ferramenta := Node3D.new()
			ferramenta.name = "FerramentaCampones"
			ferramenta.position = Vector3(0, -0.38, 0.03)
			ferramenta.rotation.x = 0.92
			ante.add_child(ferramenta)
			_ferramenta(ferramenta)
	# Pernas: saia partida da tunica acompanha a coxa; canela
	# e tornozelo nos pivos que nino.gd ja anima.
	for lado in [-1.0, 1.0]:
		var perna: Node3D = nino.get_node(
			"PernaEsquerda" if lado < 0.0 else "PernaDireita")
		var canela := Node3D.new()
		canela.name = "CanelaEsquerda" if lado < 0.0 else "CanelaDireita"
		canela.position = Vector3(0, -0.26, 0)
		perna.add_child(canela)
		var tornozelo := Node3D.new()
		tornozelo.name = "TornozeloEsquerdo" if lado < 0.0 else "TornozeloDireito"
		tornozelo.position = Vector3(0, -0.20, 0)
		canela.add_child(tornozelo)
		_perna(perna, canela, tornozelo, lado)
	var total := _specs.size()
	_fundir()
	_specs.clear()
	return total
