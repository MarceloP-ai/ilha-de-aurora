extends RefCounted
## Catálogo de recursos do LUME (Fase 7, 2026-12-19): nomes, cores,
## definições dos nós/tábuas e receitas extraídos de resources.gd
## sem mudar valores, ordem nem índices (saves intactos).
## resources.gd mantém aliases com os mesmos nomes para os
## consumidores existentes (auditorias leem Recursos.NODE_DEFS).

const TYPE_NAMES := {"madeira": "Madeira", "folhas": "Folhas", "pedra": "Pedra", "sucata": "Sucata", "minerio": "Minério", "rocha": "Rocha dura", "areia": "Monte de areia", "palmeira": "Palmeira", "coqueiro": "Coqueiro", "rocha_praia": "Rocha da praia", "pedrinhas": "Pedrinhas", "arbusto": "Arbusto", "arvore_bosque": "Árvore do bosque", "tabuas": "Tábuas"}
const TYPE_COLORS := {
	"madeira": Color(0.58, 0.40, 0.20),
	"folhas": Color(0.38, 0.68, 0.30),
	"pedra": Color(0.62, 0.64, 0.68),
	"sucata": Color(0.85, 0.87, 0.90),
	"minerio": Color(0.72, 0.45, 0.85),
	"palmeira": Color(0.30, 0.62, 0.28),
	"coqueiro": Color(0.25, 0.55, 0.25),
	"rocha_praia": Color(0.55, 0.57, 0.62),
	"pedrinhas": Color(0.62, 0.64, 0.68),
	"arvore_bosque": Color(0.24, 0.52, 0.24),
	"tabuas": Color(0.42, 0.31, 0.19),
}

# [tipo, posição (x, z)] — todos em terra, fora de adereços e
# construções, a 1.5 de um adereço vizinho quando há relação
# (folhas junto a arbustos, pedra junto a pedras, sucata junto
# aos destroços do cruzeiro, madeira na floresta/praia).
# Fase 1 (ilha 60x60): os 38 nós da produção ×2,5 (a rocha dura
# foi para as 4 posições novas do plano) + 42 novos nas zonas
# externas — 80 no total. O nó de pedra (9, 7.5) ×2,5 caía fora
# da terra (22.5, 19) e foi para (20, 17), o vizinho em terra.
const NODE_DEFS: Array = [
	["madeira", Vector3(-10, 1, -15)], ["madeira", Vector3(0, 1, -17.5)],
	["madeira", Vector3(12.5, 1, -17.5)], ["madeira", Vector3(-17.5, 1, -10)],
	["madeira", Vector3(17.5, 1, -5)], ["madeira", Vector3(-5, 1, 15)],
	["madeira", Vector3(20, 1, 10)], ["madeira", Vector3(-12.5, 1, 17.5)],
	["madeira", Vector3(-12, 1, -25.5)], ["madeira", Vector3(6, 1, -27.5)],
	["madeira", Vector3(-0.5, 1, -7.5)], ["madeira", Vector3(5, 1, -14)],
	["madeira", Vector3(-10, 1, -18.5)], ["madeira", Vector3(13.5, 1, -13.5)],
	["madeira", Vector3(-6.5, 1, -22.5)], ["madeira", Vector3(3, 1, -25)],
	["madeira", Vector3(11.5, 1, -25)], ["madeira", Vector3(-9.5, 1, -20.5)],
	["folhas", Vector3(-5, 1, -11)], ["folhas", Vector3(10, 1, 6)],
	["arbusto", Vector3(2.5, 1, -14)], ["arbusto", Vector3(-15, 1, -16)],
	["folhas", Vector3(5, 1, -19)], ["folhas", Vector3(-22.5, 1, -11)],
	["arbusto", Vector3(0, 1, 7.5)], ["arbusto", Vector3(15, 1, -15)],
	["folhas", Vector3(4.5, 1, -20.5)], ["folhas", Vector3(8.5, 1, 5.5)],
	["arbusto", Vector3(23, 1, -7.5)], ["arbusto", Vector3(4, 1, 6.5)],
	["folhas", Vector3(-12.5, 1, -18)], ["folhas", Vector3(-1.5, 1, -20)],
	["arbusto", Vector3(-1, 1, -13.5)], ["arbusto", Vector3(-14.5, 1, -5.5)],
	["folhas", Vector3(-20, 1, -19)], ["folhas", Vector3(-6.5, 1, -15)],
	["pedra", Vector3(-7.5, 1, 9)], ["pedra", Vector3(15.6, 1, -7.1)],
	["pedra", Vector3(5, 1, 14)], ["pedra", Vector3(-12.5, 1, -6)],
	["pedra", Vector3(-20, 1, -16)], ["pedra", Vector3(20, 1, 17)],
	["pedra", Vector3(-2.5, 1, 19)], ["pedra", Vector3(25, 1, 2)],
	["pedra", Vector3(4, 1, -3.5)], ["pedra", Vector3(27.5, 1, -12.5)],
	["pedra", Vector3(4, 1, 2)], ["pedra", Vector3(14, 1, -2)],
	["pedra", Vector3(-5, 1, 4)], ["pedra", Vector3(6.9, 1, 2)],
	["pedra", Vector3(28.5, 1, -7.5)], ["pedra", Vector3(-4.5, 1, 10)],
	["sucata", Vector3(-17.5, 1, 2.5)], ["sucata", Vector3(-17.5, 1, 9)],
	["sucata", Vector3(-25, 1, 0)], ["sucata", Vector3(-25, 1, 10)],
	["sucata", Vector3(-15, 1, 0)], ["sucata", Vector3(-27.5, 1, 5)],
	["sucata", Vector3(-17.5, 1, 25)], ["sucata", Vector3(-15, 1, -7.5)],
	["sucata", Vector3(-14.5, 1, -10.5)], ["sucata", Vector3(-17.5, 1, -5)],
	["sucata", Vector3(-22, 1, 9.5)], ["sucata", Vector3(-14.5, 1, 14)],
	["sucata", Vector3(-14.5, 1, 16)], ["sucata", Vector3(-29, 1, -3)],
	# Rocha dura (minério): 4 nós no morro a leste — só com picareta.
	# Fase 1: posições novas do plano (junto ao morro).
	["rocha", Vector3(18, 1, -10)], ["rocha", Vector3(25, 1, -8)],
	["rocha", Vector3(18, 1, -3)], ["rocha", Vector3(25, 1, -5)],
	# Montes de areia para escavar (pá): 10 na praia larga ao sul.
	["areia", Vector3(-5, 1, 20)], ["areia", Vector3(5, 1, 22.5)],
	["areia", Vector3(12.5, 1, 20)], ["areia", Vector3(-12.5, 1, 22.5)],
	["areia", Vector3(-2, 1, 12.5)], ["areia", Vector3(6, 1, 20.5)],
	["areia", Vector3(26, 1, 15.5)], ["areia", Vector3(23.5, 1, 12.5)],
	["areia", Vector3(15, 1, 16)], ["areia", Vector3(-9, 1, 17)],
	# Praia sul (z >= 12): recursos iniciais garantidos. A auditoria
	# de 2026-12-11 contou na praia só 2 Madeira, 0 Folhas e
	# 3 Pedra coletáveis à mão — insuficiente para Machado
	# (2 Madeira + 2 Pedra) + Fogueira (3 Madeira + 2 Pedra) +
	# Cama de folhas (4 Madeira + 4 Folhas) = 9/4/4. Entram no FIM
	# da lista para os índices 0-79 dos saves antigos não mudarem.
	# Palmeira/coqueiro: +2 Madeira + 2 Folhas cada (só com
	# machado, 3 golpes — resistência de 2026-12-13; os troncos e
	# montes de folhas da praia dão o arranque à mão). Rocha da
	# praia: +2 Pedra cada (só com picareta, 3 golpes).
	# Praia passa a 18 Madeira, 16 Folhas
	# e 15 Pedra — mais do dobro do necessário, sem atravessar a
	# ilha. Posições em terra, fora da clareira do spawn, do
	# corredor destroços/ponte e a >= 2,5 m dos nós/adereços
	# vizinhos; o posicionamento já bloqueia nós ativos.
	["palmeira", Vector3(-24, 1, 13)], ["coqueiro", Vector3(-15, 1, 20)],
	["palmeira", Vector3(-9, 1, 13.5)], ["coqueiro", Vector3(-1, 1, 17)],
	["palmeira", Vector3(3, 1, 18)], ["coqueiro", Vector3(10, 1, 15)],
	["palmeira", Vector3(17, 1, 13)], ["coqueiro", Vector3(20.5, 1, 12.5)],
	["rocha_praia", Vector3(-19, 1, 20)], ["rocha_praia", Vector3(-6, 1, 23)],
	["rocha_praia", Vector3(0, 1, 22)], ["rocha_praia", Vector3(8, 1, 17.5)],
	["rocha_praia", Vector3(14, 1, 22.5)], ["rocha_praia", Vector3(21, 1, 20)],
	# Pedrinhas soltas (2026-12-13): rochas grandes so com
	# picareta; estas dao a Pedra inicial a mao (machado 2 +
	# picareta 3 + fogueira 2 = 7; 8 na praia, 12 no total),
	# sem soft-lock. No FIM da lista: indices antigos intactos.
	["pedrinhas", Vector3(-18, 1, 14.5)], ["pedrinhas", Vector3(-11, 1, 15)],
	["pedrinhas", Vector3(2, 1, 21)], ["pedrinhas", Vector3(7, 1, 13)],
	["pedrinhas", Vector3(11, 1, 22)], ["pedrinhas", Vector3(16, 1, 19)],
	["pedrinhas", Vector3(24, 1, 18)], ["pedrinhas", Vector3(-21, 1, 16)],
	["pedrinhas", Vector3(-4, 1, 7)], ["pedrinhas", Vector3(8, 1, -1)],
	["pedrinhas", Vector3(-10, 1, -3)], ["pedrinhas", Vector3(18, 1, 5)],
]

# Tabuas coletaveis da praia (2026-12-17, folha
# 408980_25_cnri.png): [variante, x, z, rumo]. 1=unica
# (+1 Madeira), 2=cruzadas (+2), 3=pilha (+3), a mao.
# Distribuidas pela praia sul junto aos destrocos do
# cruzeiro, costa oeste, canto sudeste e praia norte,
# fora de spawn/destrocos/barco viking/zonas de
# construcao/rota/canal e sem sobrepor nos vizinhos
# (auditoria tools/auditar_tabuas.gd). Indices 128+:
# saves antigos nao as conhecem e nascem inteiras.
const TABUAS_DEFS: Array = [
	[3, -4.8, 16.0, 0.6], [2, -10.5, 22.0, -0.4],
	[1, -13.8, 22.6, 0.9], [1, -8.6, 22.4, 0.15],
	[3, -21.3, 21.8, 0.2], [2, -20.8, 8.5, -0.7],
	[1, 22.2, 22.3, -0.7], [2, 21.9, 13.8, 0.45],
	[3, 14.0, -22.0, -0.3], [1, 17.5, -22.3, 0.8],
	[2, 7.0, -22.3, 0.1], [1, 21.5, -19.0, -1.1],
]

const RECIPES: Array = [
	{"id": "tocha", "name": "Tocha", "cost": {"madeira": 2, "folhas": 1},
		"desc": "Luz que acompanha o Nino à noite"},
	{"id": "fogueira", "name": "Fogueira forte", "cost": {"madeira": 3, "pedra": 2},
		"desc": "Chamas e luz maiores (até Nv 3)"},
	{"id": "cama", "name": "Cama de folhas", "cost": {"madeira": 4, "folhas": 4},
		"desc": "Cama dentro do abrigo"},
]

static func horizontal_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func cost_string(recipe: Dictionary) -> String:
	var parts: Array = []
	for k in (recipe["cost"] as Dictionary):
		parts.append("%d %s" % [int((recipe["cost"] as Dictionary)[k]), String(TYPE_NAMES[k])])
	return " + ".join(parts)


static func missing_string(recipe: Dictionary, inventory: Dictionary) -> String:
	return missing_for_cost(recipe["cost"], inventory)


static func missing_for_cost(cost: Dictionary, inventory: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		var need: int = int(cost[k])
		var have: int = int(inventory[k])
		if have < need:
			parts.append("%d %s" % [need - have, String(TYPE_NAMES[k])])
	return ", ".join(parts)
