extends Node3D
## Posicionamento de construções — Ilha de Aurora.
## Sistema genérico: cada construção pode ser posicionada antes de
## ficar sólida. Ao escolher uma construção no Livro de
## Sobrevivência da Mochila aparece um FANTASMA translúcido que segue o Nino
## (2 células à frente, alinhado à grelha): verde quando o local é
## válido, vermelho quando não é. Confirmar torna a construção
## sólida (colisão real, luz/chamas na fogueira); Cancelar não
## gasta nada. Também dá para MOVER o abrigo e a fogueira originais
## — o mesmo fantasma, sem custo, e a cama move-se com o abrigo.
## O bote e os destroços do cruzeiro não se movem nem se constroem.
## Regras: máx. 2 fogueiras extra (3 luzes omni no total, original
## + 2 — o Mobile agradece), 1 cama (a da missão), sem combate,
## sem Puff. A cama colocada conta para bed_built() e para o
## Dormir das missões (que passa a procurar a cama MAIS PRÓXIMA).

const ThemedButtons := preload("res://ui/themed_buttons.gd")
const IlhaGohud := preload("res://ui/ilha_gohud.gd")
const BotaoCircularScene := preload("res://scenes/botao_circular.tscn")
const CamaFolhas := preload("res://scripts/cama_folhas.gd")
const Fogueira := preload("res://scripts/fogueira.gd")
const Cabana := preload("res://scripts/cabana.gd")
const Tenda := preload("res://scripts/tenda_improvisada.gd")
const Caverna := preload("res://scripts/abrigo_caverna.gd")
const Mesa := preload("res://scripts/mesa_trabalho.gd")
const Arvore := preload("res://scripts/arvore_colocavel.gd")
const Poco := preload("res://scripts/poco.gd")
const BlocoGrama := preload("res://scripts/bloco_grama.gd")
const BlocoAreia := preload("res://scripts/bloco_areia.gd")
const BlocoPedra := preload("res://scripts/bloco_pedra.gd")
const BlocoAgua := preload("res://scripts/bloco_agua.gd")
const ArvoresNovas := preload("res://scripts/arvores_novas.gd")
const Muros := preload("res://scripts/muros.gd")
const CasasTelhado := preload("res://scripts/casas_telhado.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")
const Cruzeiro := preload("res://scripts/cruzeiro.gd")

const MAX_EXTRA_FIRES := 2
# Distância do fantasma ao Nino, por tipo: a cabana nova é
# larga (pegada 4,76 x 3,90) e a 2 células sobrepunha o
# próprio Nino na validação — por isso fica a 2,8 células;
# fogueira e cama a 2,0.
const GHOST_DIST := 2.0
const GHOST_DIST_SHELTER := 2.8
# Tenda: pegada com espias/estacas 4,90 x 5,40 — o fantasma
# fica a 3,3 celulas para nao sobrepor o Nino.
const GHOST_DIST_TENT := 3.3
# Caverna GLB: pegada com pedras de borda ~5,35 x 5,35
# (casca 4,60 x 4,80) -- fantasma a 3,4 celulas.
const GHOST_DIST_CAVE := 3.4
# Mesa de Trabalho: pegada 2,60 x 1,60 (tampo 2,40 x 1,30
# + morsa a frente e bolsa lateral) -- fantasma a 2,6.
const GHOST_DIST_MESA := 2.6
# Arvore: base octogonal 4,80 x 4,80 -- fantasma a 3,4,
# como a caverna (a copa larga fica por cima do Nino).
const GHOST_DIST_ARVORE := 3.4
# Poco: anel O 2,40 + telhado 2,85 de largura -- fantasma a 3,0.
const GHOST_DIST_POCO := 3.0
# Arvores novas: copa larga (palmeira assimetrica) --
# fantasma a 3,0 celulas para nao sobrepor o Nino.
const GHOST_DIST_ARVORES_NOVAS := 3.0
# Casas com telhado: pegada 4,64 x 3,84 (fundacao) --
# fantasma a 3,1 celulas para nao sobrepor o Nino.
const GHOST_DIST_CASA := 3.1
# Raio (centro da mesa) para a gaveta abrir e para os
# crafts avancados destravarem (resources.gd pergunta).
const MESA_RAIO_USO := 3.5
const MOVE_RADIUS := 3.0
const AVISO_LOCAL_INVALIDO := \
	"Local inválido — escolhe outro lugar"
# Cama DENTRO da Cabana: a cama mede 2,7 x 1,0 (o Nino tem
# ~2,5 m). A cabana nova da folha do Marcelo (2026-12-14) tem
# interior livre de 3,48 x 2,88 (faces internas a x=+-1,74,
# fundos a z=-1,44, frente a z=1,44), por isso a cama CABE
# encostada aos fundos (centro local z=-0,90) com um corredor
# de 1,84 à frente para o Nino entrar pela porta, circular e
# dormir. O fantasma da cama encaixa neste lugar quando o
# alvo está na pegada da Cabana, e o fantasma da Cabana aceita
# uma cama já colocada na pegada, recolhendo-a para este mesmo
# lugar ao Confirmar.
const BED_IN_SHELTER_LOCAL := Vector2(0.0, -0.90)
# Cama DENTRO da Tenda: ao comprido (rodada 90 graus em
# relacao a tenda), encostada a agua oeste, com o corredor
# central livre para entrar/acordar (ver _shelter_spec).
const BED_IN_TENT_LOCAL := Vector2(-0.55, 0.0)
# Cama DENTRO da Caverna: ao comprido encostada a parede
# oeste (interior livre x=+-1,70, fundo z=-2,10, boca
# z=2,10), corredor livre a leste para entrar/acordar.
const BED_IN_CAVE_LOCAL := Vector2(-1.05, -0.55)

const BLOCOS_GRAMA := ["bloco_grama_premium",
	"bloco_grama_classico", "bloco_grama_seco",
	"bloco_grama_florido", "bloco_grama_musgo",
	"bloco_grama_sombra", "bloco_grama_outono",
	"bloco_grama_areia"]
const BLOCOS_AREIA := ["bloco_areia_praia",
	"bloco_areia_classica", "bloco_areia_molhada",
	"bloco_areia_duna", "bloco_areia_grossa",
	"bloco_areia_conchas", "bloco_areia_submersa",
	"bloco_areia_margem"]
const BLOCOS_PEDRA := ["bloco_pedra_rustica",
	"bloco_pedra_classica", "bloco_pedra_aparelhada",
	"bloco_pedra_musgo", "bloco_pedra_rachada",
	"bloco_pedra_seixos", "bloco_pedra_ardosia",
	"bloco_pedra_arenito"]
const BLOCOS_AGUA := ["bloco_agua_turquesa",
	"bloco_agua_classica", "bloco_agua_profunda",
	"bloco_agua_rasa", "bloco_agua_correnteza",
	"bloco_agua_espuma", "bloco_agua_lume",
	"bloco_agua_queda"]
const ARVORES_NOVAS := ["arvore_carvalho",
	"arvore_pinheiro", "arvore_palmeira", "arvore_ipe",
	"arvore_frutifera", "arvore_outono", "arvore_mangue",
	"arvore_muda"]

const BUILD_DEFS := {
	"fogueira": {"name": "Fogueira", "cost": {"madeira": 3, "pedra": 2}, "half": Vector2(0.9, 0.9)},
	# "valid_half" (correcao 2026-12-17): pegada que a
	# VALIDACAO do fantasma usa. A pegada cheia ("half")
	# inclui espias/estacas da tenda, pedras de borda da
	# caverna, cantos da base octogonal da arvore e
	# alpendre da cabana; com ela a tenda a 0 graus e a
	# caverna tinham ZERO centros validos na grelha
	# inteira (area plana + nos de recurso) e a arvore
	# tinha um. A validacao passa a medir o corpo solido
	# (lona 3,20x3,60 + pernas dos A; casca da caverna
	# 4,60x4,80 com 0,15 de tolerancia nas bordas de
	# pedra; base da arvore sem os cantos cortados;
	# paredes da cabana), sem mudar tamanho visual nem
	# custo. O espaçamento entre construcoes continua a
	# usar a pegada cheia da construcao ja colocada.
	"abrigo": {"name": "Cabana", "cost": {"madeira": 6, "folhas": 4}, "half": Vector2(2.38, 1.95), "valid_half": Vector2(2.20, 1.85)},
	"cama": {"name": "Cama de folhas", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.4, 0.55)},
	# Tenda improvisada (2026-12-14): alternativa leve a Cabana
	# (6 Madeira + 4 Folhas) — menos madeira, mais folhas e
	# pedra das ancoragens. Pegada inclui espias/estacas.
	"tenda": {"name": "Tenda improvisada", "cost": {"madeira": 4, "folhas": 6, "pedra": 2}, "half": Vector2(2.45, 2.70), "valid_half": Vector2(2.00, 2.20)},
	# Abrigo em caverna GLB (2026-12-14): abrigo premium,
	# acima da Tenda e da Cabana; pedra da casca, madeira
	# do arco e folhas do musgo. Pegada inclui as pedras
	# de borda (sem base de relva de maquete).
	"caverna": {"name": "Abrigo em caverna", "cost": {"pedra": 8, "madeira": 4, "folhas": 2}, "half": Vector2(2.70, 2.70), "valid_half": Vector2(2.15, 2.25)},
	# Mesa de Trabalho GLB (2026-12-14): destrava os crafts
	# avancados (Fogueira forte) com o Nino perto dela.
	"mesa": {"name": "Mesa de Trabalho", "cost": {"madeira": 6, "pedra": 2, "sucata": 1}, "half": Vector2(1.30, 0.80)},
	# Arvore colocavel GLB (2026-12-14): decoracao com
	# lanternas; pegada = base octogonal da folha.
	"arvore": {"name": "Árvore", "cost": {"madeira": 4, "folhas": 6}, "half": Vector2(2.40, 2.40), "valid_half": Vector2(2.15, 2.15)},
	# Poco (2026-12-17, folha do Marcelo, metodo menos
	# quadrados): anel O 2,40 x 1,15, telhado 2,85 de
	# largura, manivela no +X. Interagir enche o balde
	# (visual + aviso; sem mecanica de sede).
	"poco": {"name": "Poço", "cost": {"pedra": 8, "madeira": 4, "sucata": 1}, "half": Vector2(1.50, 1.35), "valid_half": Vector2(1.35, 1.25)},
	# Casas com telhado (2026-12-20, 8 variantes da previa
	# auditada 8,57, verde/palha melhorados): abrigos
	# colocaveis 4,4x3,6 com interior vazio, vao de porta,
	# cama encostada ao fundo e fade frente/leste/telhado.
	# Custo premium acima da Cabana (6+4): casa fechada com
	# telhado proprio; palha troca pedra por folhas.
	"casa_telhado_ceramica": {"name": "Casa de telha cerâmica", "cost": {"madeira": 8, "pedra": 6}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_ardosia": {"name": "Casa de ardósia", "cost": {"madeira": 6, "pedra": 8}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_palha": {"name": "Casa de palha", "cost": {"madeira": 8, "folhas": 8}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_tabuas": {"name": "Casa de tábuas", "cost": {"madeira": 12, "pedra": 2}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_verde": {"name": "Casa verde esmaltada", "cost": {"madeira": 8, "pedra": 6, "sucata": 1}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_mansarda": {"name": "Casa mansarda", "cost": {"madeira": 10, "pedra": 8, "sucata": 1}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_piramide_palha": {"name": "Casa pirâmide de palha", "cost": {"madeira": 8, "folhas": 10}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	"casa_telhado_concavo": {"name": "Casa de beiral levantado", "cost": {"madeira": 8, "pedra": 6, "folhas": 2}, "half": Vector2(2.32, 1.92), "valid_half": Vector2(2.20, 1.80)},
	# Blocos de grama (2026-12-19, 8 variantes evoluidas da
	# previa, media cega 8,66): decoracao 1x1x1 selecionavel
	# no Livro; encostam um no outro sem a margem de 0,15
	# (ver _validate) para canteiros/muretas/mosaicos. O kind
	# antigo "bloco_grama" (= florido) fica so para saves
	# antigos carregarem sem migracao; nao aparece no Livro.
	"bloco_grama_premium": {"name": "Grama premium", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_classico": {"name": "Grama clássica", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_seco": {"name": "Grama seca", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_florido": {"name": "Grama florida", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_musgo": {"name": "Grama musgo", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_sombra": {"name": "Grama sombra", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_outono": {"name": "Grama outono", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama_areia": {"name": "Areia com grama", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_grama": {"name": "Grama florida", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	# Blocos de areia (2026-12-19, 8 variantes auditadas da
	# previa, media cega 8,41): decoracao 1x1x1 selecionavel
	# no Livro; encostam um no outro e nos blocos de grama
	# sem a margem de 0,15 (ver _validate) para mosaicos de
	# terreno praia/grama. Custo no padrao da grama
	# (2 do material do bloco + 1 Madeira).
	"bloco_areia_praia": {"name": "Areia de praia", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_classica": {"name": "Areia clássica", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_molhada": {"name": "Areia molhada", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_duna": {"name": "Areia de duna", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_grossa": {"name": "Areia grossa", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_conchas": {"name": "Areia com conchas", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_submersa": {"name": "Areia submersa", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_areia_margem": {"name": "Areia de margem", "cost": {"pedra": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	# Blocos de pedra (2026-12-19, 8 variantes auditadas da
	# previa, media cega 8,56 pos procura de erros):
	# decoracao 1x1x1 selecionavel no Livro; encostam um no
	# outro e nos blocos de grama/areia sem a margem de 0,15
	# (ver _validate) para mosaicos de terreno. Custo 3 Pedra
	# (padrao do muro reto; reembolso metade = 1 Pedra).
	"bloco_pedra_rustica": {"name": "Pedra rústica", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_classica": {"name": "Pedra clássica", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_aparelhada": {"name": "Pedra aparelhada", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_musgo": {"name": "Pedra com musgo", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_rachada": {"name": "Pedra rachada", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_seixos": {"name": "Pedra de seixos", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_ardosia": {"name": "Ardósia", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	"bloco_pedra_arenito": {"name": "Arenito", "cost": {"pedra": 3}, "half": Vector2(0.5, 0.5)},
	# Blocos de agua (2026-12-19, 8 variantes auditadas da
	# previa, media cega 8,53 e massa 8,61): decoracao
	# solida 1x1x1 selecionavel no Livro; encostam um no
	# outro e nos blocos de grama/areia/pedra sem a margem
	# de 0,15 (ver _validate) e as faces entre dois blocos
	# de agua somem (vizinhos reconstruidos ao posicionar/
	# mover/remover/fantasma). Custo no padrao da grama
	# (2 Folhas + 1 Madeira; reembolso metade = 1 Folha).
	# Nadar/flutuar nao foi decidido: colisao caixa 1x1x1.
	"bloco_agua_turquesa": {"name": "Água turquesa", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_classica": {"name": "Água clássica", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_profunda": {"name": "Água profunda", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_rasa": {"name": "Água rasa", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_correnteza": {"name": "Água correnteza", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_espuma": {"name": "Água com espuma", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_lume": {"name": "Água lume", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	"bloco_agua_queda": {"name": "Água de queda", "cost": {"folhas": 2, "madeira": 1}, "half": Vector2(0.5, 0.5)},
	# Arvores novas (2026-12-19, 8 variantes auditadas da
	# previa, media cega 8,63): decoracao selecionavel no
	# Livro, vento na copa e colisao de tronco; sem coleta
	# (nao sao nos de recurso). Pegada = solo/raizes e
	# espacamento da copa; valid_half = corpo solido.
	# Custo abaixo da arvore com lanternas (4+6), que
	# tambem ilumina; a muda e a opcao barata.
	"arvore_carvalho": {"name": "Carvalho", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.55, 1.55), "valid_half": Vector2(1.30, 1.30)},
	"arvore_pinheiro": {"name": "Pinheiro", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.45, 1.45), "valid_half": Vector2(1.15, 1.15)},
	"arvore_palmeira": {"name": "Palmeira", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.90, 1.90), "valid_half": Vector2(1.30, 1.30)},
	"arvore_ipe": {"name": "Ipê florido", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.50, 1.50), "valid_half": Vector2(1.25, 1.25)},
	"arvore_frutifera": {"name": "Árvore frutífera", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.50, 1.50), "valid_half": Vector2(1.25, 1.25)},
	"arvore_outono": {"name": "Árvore de outono", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.55, 1.55), "valid_half": Vector2(1.30, 1.30)},
	"arvore_mangue": {"name": "Mangue", "cost": {"madeira": 4, "folhas": 4}, "half": Vector2(1.50, 1.50), "valid_half": Vector2(1.35, 1.35)},
	"arvore_muda": {"name": "Muda de árvore", "cost": {"madeira": 2, "folhas": 3}, "half": Vector2(0.95, 0.95), "valid_half": Vector2(0.80, 0.80)},
	# Muros/paredes (2026-12-19, 8 variantes x 5 pecas da
	# previa auditada 87/87): segmento de 2 m na grelha,
	# encostam entre si sem a margem de 0,15 (ver _validate)
	# para muros continuos com canto/T/portao. No Livro sao
	# 8 entradas com seletor de peca (inventory.gd compoe o
	# kind); aqui vivem os 40 kinds com custo/pegada.
	# valid_half menor que a pegada (como cabana/arvore):
	# medido 2026-12-19, com valid_half=pegada o canto so
	# validava em 58 celulas do mapa (reto 120) e nenhum
	# patio fechado cabia; o corpo solido continua a
	# contar inteiro no espacamento das ja colocadas.
	"muro_pedra_rustica_reto": {"name": "Muro rústico", "cost": {"pedra": 3}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_pedra_rustica_canto": {"name": "Muro rústico (canto)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_pedra_rustica_juncao_t": {"name": "Muro rústico (junção T)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_pedra_rustica_extremidade": {"name": "Muro rústico (extremidade)", "cost": {"pedra": 3}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_pedra_rustica_portao": {"name": "Muro rústico (portão)", "cost": {"pedra": 4, "madeira": 2, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_pedra_aparelhada_reto": {"name": "Muro aparelhado", "cost": {"pedra": 3}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_pedra_aparelhada_canto": {"name": "Muro aparelhado (canto)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_pedra_aparelhada_juncao_t": {"name": "Muro aparelhado (junção T)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_pedra_aparelhada_extremidade": {"name": "Muro aparelhado (extremidade)", "cost": {"pedra": 3}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_pedra_aparelhada_portao": {"name": "Muro aparelhado (portão)", "cost": {"pedra": 4, "madeira": 2, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_tabuas_reto": {"name": "Cerca de tábuas", "cost": {"madeira": 2}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_tabuas_canto": {"name": "Cerca de tábuas (canto)", "cost": {"madeira": 3}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_tabuas_juncao_t": {"name": "Cerca de tábuas (junção T)", "cost": {"madeira": 3}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_tabuas_extremidade": {"name": "Cerca de tábuas (extremidade)", "cost": {"madeira": 2}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_tabuas_portao": {"name": "Cerca de tábuas (portão)", "cost": {"madeira": 4, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_taipa_reto": {"name": "Parede de taipa", "cost": {"madeira": 2, "folhas": 2}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_taipa_canto": {"name": "Parede de taipa (canto)", "cost": {"madeira": 3, "folhas": 2}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_taipa_juncao_t": {"name": "Parede de taipa (junção T)", "cost": {"madeira": 3, "folhas": 2}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_taipa_extremidade": {"name": "Parede de taipa (extremidade)", "cost": {"madeira": 2, "folhas": 2}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_taipa_portao": {"name": "Parede de taipa (portão)", "cost": {"madeira": 4, "folhas": 2, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_tijolo_reto": {"name": "Muro de tijolo", "cost": {"pedra": 3}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_tijolo_canto": {"name": "Muro de tijolo (canto)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_tijolo_juncao_t": {"name": "Muro de tijolo (junção T)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_tijolo_extremidade": {"name": "Muro de tijolo (extremidade)", "cost": {"pedra": 3}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_tijolo_portao": {"name": "Muro de tijolo (portão)", "cost": {"pedra": 4, "madeira": 2, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_ruina_reto": {"name": "Muro de ruína", "cost": {"pedra": 3}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_ruina_canto": {"name": "Muro de ruína (canto)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_ruina_juncao_t": {"name": "Muro de ruína (junção T)", "cost": {"pedra": 4}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_ruina_extremidade": {"name": "Muro de ruína (extremidade)", "cost": {"pedra": 3}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_ruina_portao": {"name": "Muro de ruína (portão)", "cost": {"pedra": 4, "madeira": 2, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_bambu_reto": {"name": "Cerca de bambu", "cost": {"madeira": 2, "folhas": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_bambu_canto": {"name": "Cerca de bambu (canto)", "cost": {"madeira": 3, "folhas": 1}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_bambu_juncao_t": {"name": "Cerca de bambu (junção T)", "cost": {"madeira": 3, "folhas": 1}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_bambu_extremidade": {"name": "Cerca de bambu (extremidade)", "cost": {"madeira": 2, "folhas": 1}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_bambu_portao": {"name": "Cerca de bambu (portão)", "cost": {"madeira": 4, "folhas": 1, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_palicada_reto": {"name": "Paliçada", "cost": {"madeira": 2}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
	"muro_palicada_canto": {"name": "Paliçada (canto)", "cost": {"madeira": 3}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_palicada_juncao_t": {"name": "Paliçada (junção T)", "cost": {"madeira": 3}, "half": Vector2(1.0, 1.0), "valid_half": Vector2(0.75, 0.75)},
	"muro_palicada_extremidade": {"name": "Paliçada (extremidade)", "cost": {"madeira": 2}, "half": Vector2(0.75, 0.30), "valid_half": Vector2(0.60, 0.22)},
	"muro_palicada_portao": {"name": "Paliçada (portão)", "cost": {"madeira": 4, "sucata": 1}, "half": Vector2(1.0, 0.30), "valid_half": Vector2(0.85, 0.22)},
}

static func _shelter_spec(kind: String) -> Dictionary:
	# Abrigos colocaveis (Cabana e Tenda): interior, encaixe
	# da cama, acordar, entrada livre e fade partilham esta
	# tabela — o resto do sistema nao distingue os dois.
	# Correcao 2026-12-18: fade_half = interior (o fade so
	# dispara com o Nino DENTRO; antes era a pegada inteira
	# e a cabana desvanecia com ele no toldo). bed_y_offset
	# = topo do piso acima do terreno (cabana e caverna
	# 0,02; a cama assentava 0,02 abaixo do topo do piso).
	if CasasTelhado.eh_casa(kind):
		# Casa 4,4x3,6, paredes com 0,18: interior livre
		# x=+-2,02, z=+-1,62; cama encostada ao fundo
		# (centro z=-0,95), corredor a frente ate a porta
		# (vao x -1,65..-0,55); acordar no corredor.
		# Piso interior a +0,07 do terreno (corpo a -0,20).
		return {
			"interior_half": Vector2(2.02, 1.62),
			"snap_half": Vector2(2.32, 1.92),
			"bed_local": Vector2(0.0, -0.95),
			"bed_rot_offset": 0,
			"wake_local": Vector2(0.3, 0.55),
			"wake_at_local": true,
			"fade_half": Vector2(2.02, 1.62),
			"bed_y_offset": 0.07,
			"entrance_offset": 2.85,
			"entrance_half": Vector2(1.60, 0.85),
		}
	match kind:
		"caverna":
			return {
				"interior_half": Vector2(1.70, 2.10),
				"snap_half": Vector2(2.30, 2.40),
				"bed_local": BED_IN_CAVE_LOCAL,
				"bed_rot_offset": 90,
				"wake_local": Vector2(0.55, 1.15),
				"wake_at_local": true,
				"fade_half": Vector2(1.70, 2.10),
				"bed_y_offset": 0.02,
				"entrance_offset": 3.25,
				"entrance_half": Vector2(1.90, 0.85),
			}
		"tenda":
			return {
				"interior_half": Vector2(1.37, 1.80),
				"snap_half": Vector2(1.60, 1.80),
				"bed_local": BED_IN_TENT_LOCAL,
				"bed_rot_offset": 90,
				"wake_local": Vector2(0.30, 1.15),
				"wake_at_local": true,
				"fade_half": Vector2(1.60, 1.80),
				"bed_y_offset": 0.0,
				"entrance_offset": 3.15,
				"entrance_half": Vector2(1.70, 0.85),
			}
		_:
			return {
				"interior_half": Vector2(1.74, 1.44),
				"snap_half": Vector2(2.38, 1.95),
				"bed_local": BED_IN_SHELTER_LOCAL,
				"bed_rot_offset": 0,
				"wake_local": Vector2(0.0, 0.05),
				"fade_half": Vector2(1.74, 1.44),
				"bed_y_offset": 0.02,
				"entrance_offset": 2.85,
				"entrance_half": Vector2(1.95, 1.15),
			}


static func _is_shelter_kind(kind: String) -> bool:
	return kind == "abrigo" or kind == "tenda" or kind == "caverna" \
		or CasasTelhado.eh_casa(kind)


func _bed_y(pos: Vector2) -> float:
	# Altura da cama: terreno; dentro de abrigo, o topo do
	# piso dele (terreno do CENTRO do abrigo + bed_y_offset;
	# o terreno sob a cama pode diferir do centro).
	for s in get_shelter_infos():
		var spec := _shelter_spec(String(s.get("kind", "abrigo")))
		var snap: Vector2 = spec["snap_half"]
		var local := _local_offset(pos, s["pos"],
			int(s.get("rot", 0)))
		if absf(local.x) <= snap.x and absf(local.y) <= snap.y:
			var sp: Vector2 = s["pos"]
			return Terreno.altura(sp.x, sp.y) \
				+ float(spec.get("bed_y_offset", 0.0))
	return Terreno.altura(pos.x, pos.y)


func reassentar_camas() -> void:
	# Save antigo: a cama dentro da cabana/caverna vinha com
	# y = terreno, 0,02 abaixo do topo do piso. Reassenta
	# todas no topo do piso do abrigo (idempotente).
	if _resources == null:
		return
	for bp in _resources.get_bed_positions():
		var bpos: Vector3 = bp
		var novo := Vector3(bpos.x,
			_bed_y(Vector2(bpos.x, bpos.z)), bpos.z)
		if absf(novo.y - bpos.y) > 0.001:
			var corpo: Node3D = _resources.get_bed_body_at(bpos)
			if corpo != null:
				corpo.position = novo
			_resources.update_bed_position(bpos, novo)


static func _body_y(kind: String, pos := Vector2.ZERO) -> float:
	# Altura do nó na altura do terreno (migração
	# 2026-12-16): cama/tenda/mesa/árvore assentam no
	# chão local y=0; a caverna GLB com o topo do piso
	# (local y=0,06) rente; cabana/fogueira já trazem
	# y≈1 nas peças, por isso h-1.
	var h := Terreno.altura(pos.x, pos.y)
	if CasasTelhado.eh_casa(kind):
		# Fundacao/piso da previa: piso interior local
		# y=0,27; assenta a -0,20 para o piso ficar a
		# +0,07 do terreno (degrau vencivel, cama +0,07).
		return h - 0.20
	if BlocoGrama.eh_bloco_grama(kind) \
			or BlocoAreia.eh_bloco_areia(kind) \
			or BlocoPedra.eh_bloco_pedra(kind) \
			or BlocoAgua.eh_bloco_agua(kind) \
			or ArvoresNovas.eh_arvore_nova(kind) \
			or Muros.eh_muro(kind):
		return h
	match kind:
		"cama", "tenda", "mesa", "arvore", "poco":
			return h
		"caverna":
			return h - 0.06
		_:
			return h - 1.0


# Obstáculos fixos do terreno novo [centro, metade]:
# bote e destroços do cruzeiro (scripts/cruzeiro.gd).
# Platôs das ruínas/obelisco, canal e ponte são validados
# por Terreno.area_construivel (planura, seco, reservado).
const PROP_RECTS: Array = Cruzeiro.RESERVADAS

var _nino: Node3D = null
var _resources: Node = null
var _missions: Node = null
var _day_night: Node = null
var _main: Node = null
var _time := 0.0

var _placing := false
var _kind := ""
var _rotation_deg := 0
var _pending_rotation := 0
var _move_orig_rot := 0.0
var _move_node: StaticBody3D = null
var _move_orig_pos := Vector3.ZERO
var _move_bed_body: Node3D = null
var _move_bed_orig_pos := Vector3.ZERO
var _ghost: Node3D = null
var _ghost_mat: StandardMaterial3D = null
var _ghost_cell := Vector2i.ZERO
var _ghost_pos := Vector2.ZERO
var _ghost_inside_shelter: Node3D = null
var _ghost_adopt_bed: Node3D = null
# Telhados dos abrigos colocados: {"node": corpo, "mats": [telhado,
# cumeeira]} — o Main desvanece-os quando o Nino está dentro do
# abrigo (ver main.gd _update_roof_fade), como no abrigo original.
var _solid_shelters: Array = []


func get_shelter_roofs() -> Array:
	return _solid_shelters


func get_fire_positions() -> Array:
	# Posições das fogueiras COLOCADAS (calor da noite, warmth.gd).
	var out: Array = []
	for p in _placed:
		if String(p["kind"]) == "fogueira":
			var body: Node3D = p["body"]
			if body != null:
				out.append(body.position)
	return out


func get_placed_positions(kind: String) -> Array:
	var out: Array = []
	for p in _placed:
		if String(p["kind"]) == kind:
			var body: Node3D = p["body"]
			if body != null:
				out.append(body.position)
	return out


func has_mesa_near(pos: Vector3, radius: float = MESA_RAIO_USO) -> bool:
	# Craft avancado (Fogueira forte) so com uma Mesa de
	# Trabalho colocada e o Nino perto dela.
	for mp in get_placed_positions("mesa"):
		var mpos: Vector3 = mp
		if Vector2(pos.x - mpos.x, pos.z - mpos.z).length() <= radius:
			return true
	return false


func get_obstacle_rects() -> Array:
	# Pegadas das construções colocadas [centro, metade]
	# para o lobo noturno contornar sem atravessar. Muros
	# entram pelos bracos/pilares reais (canto/T nao
	# bloqueiam o quadrante vazio; portao aberto so
	# bloqueia nos pilares, o lobo passa pelo vao).
	var out: Array = []
	for pl in _placed:
		var body: Node3D = pl["body"]
		if body == null:
			continue
		var kind := String(pl["kind"])
		var rot := int(pl.get("rot", 0))
		var centro := Vector2(body.position.x, body.position.z)
		if Muros.eh_muro(kind):
			var refs: Dictionary = pl.get("refs", {})
			var aberto := float(refs.get("abertura", 0.0)) > 0.5
			for r in Muros.retangulos_locais(
					Muros.peca_do_kind(kind), aberto):
				var metade: Vector2 = r[1]
				if rot % 180 == 90:
					metade = Vector2(metade.y, metade.x)
				out.append([centro + _world_offset(r[0], rot),
					metade])
		else:
			out.append([centro, _rotated_half(kind, rot)])
	return out


func get_shelter_infos() -> Array:
	# Abrigos REAIS (colocados): {"pos": Vector2, "node", "rot"}
	# — o calor da noite (warmth.gd) usa-os para o "dentro do
	# abrigo". 6C: entradas com nó nulo (o abrigo fantasma da
	# 6B, em (8,-5)) são filtradas — não aquecem nem bloqueiam.
	var out: Array = []
	for s in _shelters:
		if s.get("node") != null:
			var info := (s as Dictionary).duplicate()
			info["interior_half"] = _shelter_spec(
				String(s.get("kind", "abrigo")))["interior_half"]
			out.append(info)
	return out


func find_wake_spot(bed_pos: Vector3, bed_rot: float) -> Vector3:
	# Lado livre da cama para o Nino ACORDAR (missions.gd): testa
	# os 4 lados da cama (local +Z, -Z, +X, -X) e devolve o
	# primeiro sem pedra/arbusto, construção, cama, nó de recurso
	# ou morrinho — e em terra. A distância conta com a metade da
	# cama nesse lado (0,50 ao lado, 1,35 à cabeça/pés) + 0,55 de
	# margem para o Nino não acordar em cima da própria cama.
	# Se nenhum lado for livre, cai no +Z (comportamento antigo).
	# Cama dentro de uma Cabana: acordar no corredor à frente da
	# cama (dentro da Cabana), não fora dela — o _spot_free
	# rejeitaria esse lugar por sobrepor a pegada da Cabana.
	for s in get_shelter_infos():
		var sp: Vector2 = s["pos"]
		var srot: int = int(s.get("rot", 0))
		var spec := _shelter_spec(String(s.get("kind", "abrigo")))
		var ih: Vector2 = spec["interior_half"]
		var local := _local_offset(Vector2(bed_pos.x, bed_pos.z), sp, srot)
		if absf(local.x) <= ih.x and absf(local.y) <= ih.y:
			if bool(spec.get("wake_at_local", false)):
				# Corredor da tenda/caverna, junto a entrada.
				var wake_t := sp + _world_offset(spec["wake_local"], srot)
				return Vector3(wake_t.x, Terreno.altura(wake_t.x, wake_t.y), wake_t.y)
			var front := Vector2(sin(deg_to_rad(srot)), cos(deg_to_rad(srot)))
			var wake := Vector2(bed_pos.x, bed_pos.z) + front * 0.95
			return Vector3(wake.x, Terreno.altura(wake.x, wake.y), wake.y)
	var z_side := Vector3(sin(bed_rot), 0.0, cos(bed_rot))
	var x_side := Vector3(cos(bed_rot), 0.0, -sin(bed_rot))
	var cands: Array = [
		[z_side, 1.15], [-z_side, 1.15], [x_side, 1.95], [-x_side, 1.95],
	]
	for c in cands:
		var dir: Vector3 = c[0]
		var dist: float = c[1]
		var p := Vector3(bed_pos.x, bed_pos.y, bed_pos.z) + dir * dist
		p.y = Terreno.altura(p.x, p.z)
		if _spot_free(p, bed_pos):
			return p
	var ultimo := Vector3(bed_pos.x, bed_pos.y, bed_pos.z) + z_side * 1.15
	ultimo.y = Terreno.altura(ultimo.x, ultimo.z)
	return ultimo


func _spot_free(p: Vector3, bed_pos: Vector3) -> bool:
	# Um círculo de raio 0,45 (o Nino) cabe aqui? Terra, sem
	# adereço, construção, cama (a não ser a própria cama onde
	# dormiu), nó de recurso ativo ou morrinho.
	var c := Vector2(p.x, p.z)
	var n := Vector2(0.45, 0.45)
	if absf(c.x) > 23.0 or absf(c.y) > 23.0:
		return false
	if not Terreno.area_construivel(c, n):
		return false
	for r in PROP_RECTS:
		if _rects_overlap(c, n, r[0], r[1]):
			return false
	for pl in _placed:
		var body: Node3D = pl["body"]
		if body == null:
			continue
		var ph: Vector2 = _rotated_half(String(pl["kind"]), int(pl.get("rot", 0)))
		if _rects_overlap(c, n, Vector2(body.position.x, body.position.z), ph):
			return false
	for s in _shelters:
		var sp: Vector2 = s["pos"]
		if _rects_overlap(c, n, sp, _rotated_half(String(s.get("kind", "abrigo")), int(s.get("rot", 0)))):
			return false
	var fire_node: Node3D = _main.get_node_or_null("Fogueira")
	if fire_node != null and _rects_overlap(c, n, Vector2(fire_node.position.x, fire_node.position.z), Vector2(0.9, 0.9)):
		return false
	if _resources != null:
		for bp in _resources.get_bed_positions():
			var bpos: Vector3 = bp
			if bpos.distance_to(bed_pos) < 0.1:
				continue
			if _rects_overlap(c, n, Vector2(bpos.x, bpos.z), Vector2(1.4, 1.4)):
				return false
		for node in _resources.get_nodes():
			if not bool(node["active"]):
				continue
			var np: Vector3 = node["pos"]
			var meia_no := 1.0 if String(node["type"]) == "folhas" else 0.55
			if _rects_overlap(c, n, Vector2(np.x, np.z), Vector2(meia_no, meia_no)):
				return false
	return true


func get_save_data() -> Dictionary:
	# Estado para o save (save_game.gd): construções colocadas
	# e a posição/rotação atuais do abrigo e da fogueira
	# originais (podem ter sido movidos).
	var placed: Array = []
	for p in _placed:
		var cell: Vector2i = p["cell"]
		var entrada := [String(p["kind"]), int(cell.x),
			int(cell.y), int(p.get("rot", 0))]
		if String(p["kind"]) == "poco" \
				or Muros.eh_portao(String(p["kind"])):
			# 5o elemento (poco/portao): balde cheio /
			# portao aberto no save. Save antigo sem o
			# 5o elemento carrega fechado/vazio.
			var refs_p: Dictionary = p.get("refs", {})
			if Muros.eh_portao(String(p["kind"])):
				entrada.append(1 if float(
					refs_p.get("alvo", 0.0)) > 0.5 else 0)
			else:
				var modelo_p: Node = refs_p.get("modelo")
				entrada.append(1 if modelo_p != null \
					and bool(modelo_p.get("cheio")) else 0)
		placed.append(entrada)
	var abrigo: Node3D = _main.get_node_or_null("Abrigo") as Node3D
	var fogueira: Node3D = _main.get_node_or_null("Fogueira") as Node3D
	return {
		"placed": placed,
		"shelter": [float(abrigo.position.x), float(abrigo.position.z), float(rad_to_deg(abrigo.rotation.y))] if abrigo != null else [8.0, -5.0, 0.0],
		"fire": [float(fogueira.position.x), float(fogueira.position.z), float(rad_to_deg(fogueira.rotation.y))] if fogueira != null else [15.0, 5.0, 0.0],
	}


func clear_placed() -> void:
	for p in _placed:
		(p["body"] as Node3D).queue_free()
	_placed.clear()
	_extra_fires = 0
	_placed_flames.clear()
	_solid_shelters.clear()
	# Só fica o abrigo original na lista de abrigos.
	var abrigo: Node3D = _main.get_node_or_null("Abrigo") as Node3D
	var kept: Array = []
	for s in _shelters:
		if s["node"] == abrigo:
			kept.append(s)
	_shelters = kept


func apply_save_data(d: Dictionary, migrar_mapa_antigo := false) -> void:
	if d.is_empty():
		return
	# Originais primeiro (posição/rotação atuais).
	var sh: Array = d.get("shelter", [8.0, -5.0, 0.0])
	var fi: Array = d.get("fire", [15.0, 5.0, 0.0])
	var abrigo: Node3D = _main.get_node_or_null("Abrigo") as Node3D
	var fogueira: Node3D = _main.get_node_or_null("Fogueira") as Node3D
	if abrigo != null and sh.size() >= 3:
		abrigo.position = Vector3(float(sh[0]), 0.0, float(sh[1]))
		abrigo.rotation.y = deg_to_rad(float(sh[2]))
		for s in _shelters:
			if s["node"] == abrigo:
				s["pos"] = Vector2(float(sh[0]), float(sh[1]))
				s["rot"] = int(round(float(sh[2])))
	if fogueira != null and fi.size() >= 3:
		fogueira.position = Vector3(float(fi[0]), 0.0, float(fi[1]))
		fogueira.rotation.y = deg_to_rad(float(fi[2]))
		if _resources != null and _resources.has_method("set_fire_pos"):
			_resources.set_fire_pos(Vector3(float(fi[0]), 1.0, float(fi[1])))
	# Colocadas: apagar as atuais e reconstruir as guardadas.
	# Save do mapa antigo: cada construção migra para um
	# slot plano seguro (tipo e rotação mantidos); a cama
	# dentro de abrigo é recolocada pelo save_game depois.
	clear_placed()
	var ocupados: Array = []
	for entry in (d.get("placed", []) as Array):
		var e: Array = entry
		if e.size() >= 4:
			var kind := String(e[0])
			var cell := Vector2i(int(e[1]), int(e[2]))
			if migrar_mapa_antigo and BUILD_DEFS.has(kind):
				var metade := _rotated_half(kind, int(e[3]))
				var slot := Terreno.posicao_migracao_construcao(
					metade, ocupados)
				ocupados.append([slot, metade])
				cell = Vector2i(int(round(slot.x)),
					int(round(slot.y)))
				_build_solid(kind, cell, int(e[3]), slot,
					e.size() >= 5 and int(e[4]) == 1)
			else:
				_build_solid(kind, cell, int(e[3]),
					Vector2.INF,
					e.size() >= 5 and int(e[4]) == 1)
var _ghost_valid := false
var _placed: Array = []
var _shelters: Array = []  # {"pos": Vector2, "node": Node3D}
var _extra_fires := 0
var _placed_flames: Array = []  # {"node": MeshInstance3D, "phase": float, "base": Vector3}
# Construção a surgir: ao Confirmar, o Nino faz a animação de
# colocar (~0,8 s) e a construção sólida surge a meio dela
# (0,4 s), quando as mãos chegam ao chão — não logo no clique.
var _pending_active := false
var _pending_t := 0.0
var _pending_kind := ""
var _pending_cell := Vector2i.ZERO
var _pending_move_node: StaticBody3D = null
var _pending_move_orig := Vector3.ZERO
var _pending_move_bed: Node3D = null
var _pending_move_bed_orig := Vector3.ZERO
var _pending_pos := Vector2.ZERO
var _pending_adopt_bed: Node3D = null
var _pending_adopt_bed_orig := Vector3.ZERO
var _pending_move_orig_rot := 0.0
# Agua ciente de vizinhos: o fantasma e a construcao
# pendente (0,4 s da animacao) contam como ocupacao
# para os vizinhos ja nascerem sem a face interna;
# cancelar repoe as faces, confirmar mantem-nas.
var _ghost_agua_refs := {}
var _ghost_agua_assinatura := ""
var _agua_fantasma_ativo := false
var _agua_fantasma_cell := Vector2i.ZERO
var _agua_fantasma_y := 0.0
var _agua_pendente_ativo := false
var _agua_pendente_cell := Vector2i.ZERO
var _agua_pendente_y := 0.0

var _confirm_btn: BotaoCircular = null
var _cancel_btn: BotaoCircular = null
var _rotate_btn: BotaoCircular = null
var _move_btn: Button = null
var _remove_btn: Button = null
var _encher_btn: Button = null
var _portao_btn: Button = null
# Continuar a posicionar muros: apos Confirmar um muro,
# o fantasma reabre com o mesmo kind/rotacao (se ainda
# houver materiais), para fechar um patio sem voltar ao
# Livro a cada peca. Cancelar termina a serie.
var _continuar_kind := ""
var _continuar_rot := 0
# Opções Mover/Remover DENTRO do botão de interação
# (2026-12-17, captura do Marcelo no S24): as pílulas antigas
# projetavam-se junto à construção e tapavam o centro da tela,
# o Nino e a própria construção. Agora a construção perto só
# acende o BotaoInteragir com o nome dela; tocar nele abre
# este menu compacto ancorado ao botão (canto inferior
# direito, filho dele — acompanha o editor de HUD).
var _menu_opcoes: PanelContainer = null
var _botao_interagir: Button = null
var _menu_aberto := false
var _menu_entry: Dictionary = {}
var _confirmar_remocao := false
var _move_entry: Dictionary = {}
var _pending_move_entry: Dictionary = {}
var _hint: PanelContainer = null
var _hint_label: Label = null
var _hint_rot := -1
var _hint_valid := -1
# Ultimo estado de validacao anunciado no aviso de baixo
# (-1 nenhum, 0 invalido, 1 valido): o aviso segue sempre
# a validacao atual, sem ficar o texto do estado anterior.
var _aviso_estado := -1
# Margens da área segura (Gohud): guardadas para a pílula Mover,
# cuja posição é recalculada a cada quadro a partir da projeção 3D.
var _safe_m := Vector4.ZERO


func layout_action_buttons(m: Vector4) -> void:
	# Confirmar/Cancelar/Rotacionar no ARCO (IlhaGohud.arc_centers):
	# Confirmar é o centro do arco, Cancelar fica à esquerda dele
	# e Rotacionar no segundo anel (260 px, 67,5°) — Pular e
	# Agachar continuam visíveis a posicionar, por isso o
	# Rotacionar NÃO pode partilhar o lugar deles (antes ficava
	# no lugar do Dormir, que no arco novo colidia com o Agachar).
	if _confirm_btn == null or _cancel_btn == null or _rotate_btn == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var centers: Dictionary = IlhaGohud.arc_centers(vp, m)
	IlhaGohud.place_arc_button(_confirm_btn, centers["coletar"], vp)
	IlhaGohud.place_arc_button(_cancel_btn, centers["criar"], vp)
	IlhaGohud.place_arc_button(_rotate_btn, centers["rotacionar"], vp)


func apply_safe_area(m: Vector4) -> void:
	# Área segura do Gohud: Confirmar/Cancelar/Rotacionar vão
	# pelo arco, que já inclui as margens (ver
	# layout_action_buttons), e dica de posicionar (topo, ao
	# centro) por shift_edge. A pílula Mover usa _safe_m no
	# clamp da projeção (ver _process).
	_safe_m = m
	layout_action_buttons(m)
	IlhaGohud.shift_edge(_hint, "top_center", m)


func setup(nino: Node3D, canvas: CanvasLayer, resources_node: Node, missions_node: Node, day_night_node: Node, main_node: Node) -> void:
	_nino = nino
	_resources = resources_node
	_missions = missions_node
	_day_night = day_night_node
	_main = main_node
	# 6C: o abrigo ORIGINAL não existe desde a 6B — só entra na
	# lista de abrigos se o nó existir de facto. Sem isto, um
	# abrigo fantasma em (8,-5) com nó nulo aquecia o Nino à
	# noite, bloqueava a validação do fantasma e o acordar.
	# Fase 1 (ilha 60x60): (3,-2) ×2,5.
	var abrigo_node: Node3D = _main.get_node_or_null("Abrigo")
	if abrigo_node != null:
		_shelters.append({"pos": Vector2(8, -5), "node": abrigo_node, "rot": 0, "kind": "abrigo"})
	_build_ui(canvas)


func is_placing() -> bool:
	return _placing


func get_rotation_deg() -> int:
	return _rotation_deg


func get_ghost_valid() -> bool:
	return _ghost_valid


func get_placed_count(kind: String) -> int:
	var n := 0
	for p in _placed:
		if String(p["kind"]) == kind:
			n += 1
	return n


func get_placed_grama_count() -> int:
	# Todas as variantes + kind antigo do save.
	var n := 0
	for p in _placed:
		if BlocoGrama.eh_bloco_grama(String(p["kind"])):
			n += 1
	return n


func get_placed_arvores_count() -> int:
	var n := 0
	for p in _placed:
		if ArvoresNovas.eh_arvore_nova(String(p["kind"])):
			n += 1
	return n


func get_placed_areia_count() -> int:
	var n := 0
	for p in _placed:
		if BlocoAreia.eh_bloco_areia(String(p["kind"])):
			n += 1
	return n


func get_placed_pedra_count() -> int:
	var n := 0
	for p in _placed:
		if BlocoPedra.eh_bloco_pedra(String(p["kind"])):
			n += 1
	return n


func get_placed_agua_count() -> int:
	var n := 0
	for p in _placed:
		if BlocoAgua.eh_bloco_agua(String(p["kind"])):
			n += 1
	return n


func get_placed_casas_count() -> int:
	var n := 0
	for p in _placed:
		if CasasTelhado.eh_casa(String(p["kind"])):
			n += 1
	return n


func get_placed_muros_count() -> int:
	var n := 0
	for p in _placed:
		if Muros.eh_muro(String(p["kind"])):
			n += 1
	return n


static func _eh_bloco_terreno(kind: String) -> bool:
	# Blocos de terreno (grama/areia/pedra/agua) encostam
	# entre si, sem a margem de 0,15.
	return BlocoGrama.eh_bloco_grama(kind) \
			or BlocoAreia.eh_bloco_areia(kind) \
			or BlocoPedra.eh_bloco_pedra(kind) \
			or BlocoAgua.eh_bloco_agua(kind)


func can_build(kind: String) -> bool:
	if not BUILD_DEFS.has(kind):
		return false
	if kind == "fogueira" and _extra_fires >= MAX_EXTRA_FIRES:
		return false
	if kind == "cama" and _resources != null and _resources.bed_built():
		return false
	if _resources == null:
		return false
	return _resources.can_afford(BUILD_DEFS[kind]["cost"])


func get_cost(kind: String) -> Dictionary:
	if BUILD_DEFS.has(kind):
		return BUILD_DEFS[kind]["cost"]
	return {}


# ---------- materiais e peças ----------

func _mat(color: Color, roughness: float = 0.95, no_specular: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if no_specular:
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _flame_material(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _box(parent: Node, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.material = mat
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.rotation = rot
	parent.add_child(mesh)
	return mesh


func _box_solid(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collide: bool, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := _box(parent, pos, size, mat, rot)
	if collide:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		shape.position = pos
		shape.rotation = rot
		parent.add_child(shape)
	return mesh


func _ghost_box(parent: Node, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	# Peça do fantasma: usa o material partilhado (verde/vermelho
	# translúcido) e não projeta sombra.
	var mesh := _box(parent, pos, size, _ghost_mat, rot)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh


# ---------- modelos (fantasma e sólido usam a mesma geometria) ----------

func _build_shelter_parts(parent: Node, ghost: bool) -> void:
	# Nova cabana da folha do Marcelo (2026-12-14): troncos,
	# fundacao de pedra, palha com hera, chamine com lareira
	# exterior, porta aberta para dentro e interior vazio
	# (scripts/cabana.gd). Fantasma e solida usam a mesma
	# geometria; o fantasma so troca o material e nao leva
	# colisores. Frente/lateral/telhado desvanecem com o Nino
	# dentro (main.gd _update_roof_fade).
	var fade_mats := Cabana.construir(parent, _ghost_mat if ghost else null)
	if not ghost:
		_solid_shelters.append({"node": parent, "mats": fade_mats,
			"half": _shelter_spec("abrigo")["fade_half"]})


func _build_tent_parts(parent: Node, ghost: bool) -> void:
	# Tenda improvisada aprovada (2026-12-14): mesma geometria
	# do laboratorio, fantasma e solida (scripts/
	# tenda_improvisada.gd); a lona desvanece com o Nino dentro.
	var fade_mats := Tenda.construir(parent, _ghost_mat if ghost else null)
	if not ghost:
		_solid_shelters.append({"node": parent, "mats": fade_mats,
			"half": _shelter_spec("tenda")["fade_half"]})


func _build_cave_parts(parent: Node, ghost: bool) -> void:
	# Abrigo em caverna GLB aprovado (2026-12-14): mesma
	# geometria do GLB no fantasma e na solida
	# (scripts/abrigo_caverna.gd); a casca rochosa
	# desvanece com o Nino dentro.
	var fade_mats := Caverna.construir(parent, _ghost_mat if ghost else null)
	if not ghost:
		_solid_shelters.append({"node": parent, "mats": fade_mats,
			"half": _shelter_spec("caverna")["fade_half"]})


func _build_casa_parts(parent: Node, ghost: bool,
		kind: String) -> void:
	# Casa com telhado da variante escolhida (scripts/
	# casas_telhado.gd): interior vazio, vao de porta,
	# colisores de parede; frente/leste/telhado desvanecem
	# com o Nino dentro (main.gd _update_roof_fade).
	var fade_mats := CasasTelhado.construir(parent,
		_ghost_mat if ghost else null,
		CasasTelhado.variante_do_kind(kind))
	if not ghost:
		_solid_shelters.append({"node": parent, "mats": fade_mats,
			"half": _shelter_spec(kind)["fade_half"]})


func _build_mesa_parts(parent: Node, ghost: bool) -> Dictionary:
	# Mesa de Trabalho GLB aprovada (2026-12-14): mesma
	# geometria no fantasma e na solida
	# (scripts/mesa_trabalho.gd); devolve os pivos
	# (gaveta/manivela/bolsa) para animar em _process.
	return Mesa.construir(parent, _ghost_mat if ghost else null)


func _build_arvore_parts(parent: Node, ghost: bool) -> Dictionary:
	# Arvore GLB aprovada (2026-12-14): mesma geometria
	# no fantasma e na solida (scripts/
	# arvore_colocavel.gd); devolve copa/lanternas/luzes
	# para o vento e a noite em _process.
	return Arvore.construir(parent, _ghost_mat if ghost else null)


func _build_poco_parts(parent: Node, ghost: bool) -> Dictionary:
	# Poco aprovado (2026-12-17): interior oco com agua
	# 0,79 m abaixo da borda, baldes ocos de tabuas largas
	# (scripts/poco.gd); devolve o modelo para animar
	# manivela/balde e guardar o estado cheio.
	return Poco.construir(parent, _ghost_mat if ghost else null)


func _build_bloco_grama_parts(parent: Node, ghost: bool,
		kind: String = "bloco_grama") -> Dictionary:
	# Bloco de grama da variante escolhida (scripts/
	# bloco_grama.gd): mesma malha no fantasma e no solido;
	# o solido leva colisao caixa 1x1x1 (base y=0, topo y=1).
	var refs := BlocoGrama.construir(parent,
		_ghost_mat if ghost else null,
		BlocoGrama.variante_do_kind(kind))
	if not ghost:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3.ONE
		shape.shape = box_shape
		shape.position = Vector3(0, 0.5, 0)
		parent.add_child(shape)
	return refs


func _build_bloco_areia_parts(parent: Node, ghost: bool,
		kind: String = "bloco_areia_praia") -> Dictionary:
	# Bloco de areia da variante escolhida (scripts/
	# bloco_areia.gd): mesma malha no fantasma e no solido;
	# o solido leva colisao caixa 1x1x1 (base y=0, topo y=1).
	var refs := BlocoAreia.construir(parent,
		_ghost_mat if ghost else null,
		BlocoAreia.variante_do_kind(kind))
	if not ghost:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3.ONE
		shape.shape = box_shape
		shape.position = Vector3(0, 0.5, 0)
		parent.add_child(shape)
	return refs


func _build_bloco_pedra_parts(parent: Node, ghost: bool,
		kind: String = "bloco_pedra_rustica") -> Dictionary:
	# Bloco de pedra da variante escolhida (scripts/
	# bloco_pedra.gd): mesma malha no fantasma e no solido;
	# o solido leva colisao caixa 1x1x1 (base y=0, topo y=1).
	var refs := BlocoPedra.construir(parent,
		_ghost_mat if ghost else null,
		BlocoPedra.variante_do_kind(kind))
	if not ghost:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3.ONE
		shape.shape = box_shape
		shape.position = Vector3(0, 0.5, 0)
		parent.add_child(shape)
	return refs


func _semente_agua(cell: Vector2i) -> int:
	# Variacao subtil deterministica por celula
	# (espuma/bolhas/tom), igual no fantasma e no
	# solido da mesma celula.
	return absi(cell.x * 31 + cell.y * 17) % 4


func _agua_ocupado(cell: Vector2i, base_y: float) -> bool:
	# Ha agua nesta celula a esta altura? Conta os
	# solidos colocados (menos o que se esta a mover,
	# escondido), o fantasma e a pendente. Altura
	# diferente nao omite face: sem fenda em declive.
	for p in _placed:
		if not BlocoAgua.eh_bloco_agua(String(p["kind"])):
			continue
		var body: Node3D = p["body"]
		if body == null or body == _move_node \
				or body == _pending_move_node:
			continue
		if Vector2i(p["cell"]) == cell \
				and absf(body.position.y - base_y) <= 0.02:
			return true
	if _agua_fantasma_ativo and _agua_fantasma_cell == cell \
			and absf(_agua_fantasma_y - base_y) <= 0.02:
		return true
	if _agua_pendente_ativo and _agua_pendente_cell == cell \
			and absf(_agua_pendente_y - base_y) <= 0.02:
		return true
	return false


func _agua_vizinhos_locais(cell: Vector2i, base_y: float,
		rot_deg: int) -> Dictionary:
	var mundo := {
		"px": _agua_ocupado(cell + Vector2i(1, 0), base_y),
		"nx": _agua_ocupado(cell + Vector2i(-1, 0), base_y),
		"pz": _agua_ocupado(cell + Vector2i(0, 1), base_y),
		"nz": _agua_ocupado(cell + Vector2i(0, -1), base_y),
		"py": false, "ny": false,
	}
	var quartos := ((rot_deg / 90) % 4 + 4) % 4
	return BlocoAgua.vizinhos_locais(mundo, quartos)


func _reconstruir_agua_entry(entry: Dictionary) -> void:
	var kind := String(entry.get("kind", ""))
	if not BlocoAgua.eh_bloco_agua(kind):
		return
	var body: Node3D = entry.get("body")
	var refs: Dictionary = entry.get("refs", {})
	if body == null or refs.is_empty():
		return
	var cell: Vector2i = entry["cell"]
	BlocoAgua.reconstruir(refs,
			BlocoAgua.variante_do_kind(kind),
			_agua_vizinhos_locais(cell, body.position.y,
					int(entry.get("rot", 0))),
			_semente_agua(cell))


func _reconstruir_agua_celulas(cells: Array) -> void:
	# Reconstroi os blocos de agua nestas celulas e os
	# vizinhos ortogonais deles (so quem pode ter
	# ganho/perdido uma face interna).
	var feitos := {}
	for p in _placed:
		if not BlocoAgua.eh_bloco_agua(String(p["kind"])):
			continue
		var cell: Vector2i = p["cell"]
		for c in cells:
			var alvo: Vector2i = c
			if absi(cell.x - alvo.x) + absi(cell.y - alvo.y) <= 1:
				var body: Node3D = p["body"]
				if body != null and not feitos.has(body.get_instance_id()):
					feitos[body.get_instance_id()] = true
					_reconstruir_agua_entry(p)
				break


func _build_bloco_agua_parts(parent: Node, ghost: bool,
		kind: String = "bloco_agua_turquesa",
		cell: Vector2i = Vector2i.ZERO, rot_deg: int = 0,
		base_y: float = 0.0) -> Dictionary:
	# Bloco de agua da variante escolhida (scripts/
	# bloco_agua.gd): malha ciente de vizinhos no
	# fantasma e no solido; o solido leva colisao
	# caixa 1x1x1 (base y=0, topo y=1). Sem sombra
	# solida e com ordenacao AABB (no construtor).
	var refs := BlocoAgua.construir(parent,
			_ghost_mat if ghost else null,
			BlocoAgua.variante_do_kind(kind),
			_agua_vizinhos_locais(cell, base_y, rot_deg),
			_semente_agua(cell))
	if not ghost:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3.ONE
		shape.shape = box_shape
		shape.position = Vector3(0, 0.5, 0)
		parent.add_child(shape)
	return refs


func _build_arvores_novas_parts(parent: Node, ghost: bool,
		kind: String = "arvore_carvalho") -> Dictionary:
	# Arvore nova da variante escolhida (scripts/
	# arvores_novas.gd): mesma malha no fantasma e na
	# solida; a solida leva cilindro de tronco.
	return ArvoresNovas.construir(parent,
		_ghost_mat if ghost else null,
		ArvoresNovas.variante_do_kind(kind))


func _build_muros_parts(parent: Node, ghost: bool,
		kind: String) -> Dictionary:
	# Muro da variante/peca escolhida (scripts/muros.gd):
	# mesma malha no fantasma e na solida; a solida leva
	# caixas de colisao por peca e, no portao, a folha
	# animavel com colisao filha do FolhaPivot.
	return Muros.construir(parent,
		_ghost_mat if ghost else null,
		Muros.variante_do_kind(kind), Muros.peca_do_kind(kind))


func _build_campfire_parts(parent: Node, ghost: bool) -> Array:
	# Nova fogueira das folhas do Marcelo (2026-12-14): anel de
	# pedras, troncos cruzados, brasas, chama pixel e faiscas/
	# fumaca (scripts/fogueira.gd). Fantasma e solida usam a
	# mesma geometria; o fantasma so troca o material e nao
	# leva particulas. Devolve as chamas (tremeluzir).
	var chamas := Fogueira.construir(parent, _ghost_mat if ghost else null)
	if not ghost:
		# Colisao: caixa central nos troncos/chamas + anel de
		# pedras (o Nino chega perto, nao atravessa o fogo).
		var core_shape := CollisionShape3D.new()
		var core_box := BoxShape3D.new()
		core_box.size = Vector3(0.85, 0.55, 0.85)
		core_shape.shape = core_box
		core_shape.position = Vector3(0, 1.28, 0)
		parent.add_child(core_shape)
		for i in 8:
			var a := TAU * float(i) / 8.0
			var shape := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(0.42, 0.36, 0.42)
			shape.shape = box_shape
			shape.position = Vector3(cos(a) * 0.70, 1.18, sin(a) * 0.70)
			parent.add_child(shape)
	return chamas


func _build_bed_parts(parent: Node, ghost: bool) -> void:
	# Mesma geometria da cama sólida (scripts/cama_folhas.gd,
	# folha de referência 2026-12-13): o fantasma só troca o
	# material pelo verde/vermelho translúcido partilhado.
	if ghost:
		CamaFolhas.construir(parent, _ghost_mat)
	else:
		CamaFolhas.construir(parent)
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(2.7, 0.30, 1.0)
		shape.shape = box_shape
		shape.position = Vector3(0, 0.15, 0)
		parent.add_child(shape)


func _build_ghost(kind: String) -> Node3D:
	var g := Node3D.new()
	g.name = "Fantasma"
	if BlocoGrama.eh_bloco_grama(kind):
		_build_bloco_grama_parts(g, true, kind)
		_main.add_child(g)
		return g
	if BlocoAreia.eh_bloco_areia(kind):
		_build_bloco_areia_parts(g, true, kind)
		_main.add_child(g)
		return g
	if BlocoPedra.eh_bloco_pedra(kind):
		_build_bloco_pedra_parts(g, true, kind)
		_main.add_child(g)
		return g
	if BlocoAgua.eh_bloco_agua(kind):
		_ghost_agua_refs = _build_bloco_agua_parts(g, true,
				kind, _ghost_cell, _rotation_deg,
				_body_y(kind, Vector2(_ghost_cell)))
		_ghost_agua_assinatura = ""
		_main.add_child(g)
		return g
	if ArvoresNovas.eh_arvore_nova(kind):
		_build_arvores_novas_parts(g, true, kind)
		_main.add_child(g)
		return g
	if Muros.eh_muro(kind):
		_build_muros_parts(g, true, kind)
		_main.add_child(g)
		return g
	if CasasTelhado.eh_casa(kind):
		_build_casa_parts(g, true, kind)
		_main.add_child(g)
		return g
	match kind:
		"abrigo":
			_build_shelter_parts(g, true)
		"tenda":
			_build_tent_parts(g, true)
		"caverna":
			_build_cave_parts(g, true)
		"mesa":
			_build_mesa_parts(g, true)
		"arvore":
			_build_arvore_parts(g, true)
		"poco":
			_build_poco_parts(g, true)
		"fogueira":
			_build_campfire_parts(g, true)
		"cama":
			_build_bed_parts(g, true)
	_main.add_child(g)
	return g


func _rotated_half(kind: String, rot_deg: int) -> Vector2:
	# Pegada rodada: a 90°/270° a largura e a profundidade trocam
	# (a Cabana é 4,76 x 3,90; rodada fica 3,90 x 4,76). A 0°/180°
	# a pegada é a mesma.
	var h: Vector2 = BUILD_DEFS[kind]["half"]
	if rot_deg % 180 == 90:
		return Vector2(h.y, h.x)
	return h


func _validation_half(kind: String, rot_deg: int) -> Vector2:
	# Pegada do corpo solido para validar o fantasma
	# (ver "valid_half" em BUILD_DEFS); sem valid_half,
	# e a pegada cheia.
	var h: Vector2 = BUILD_DEFS[kind].get(
		"valid_half", BUILD_DEFS[kind]["half"])
	if rot_deg % 180 == 90:
		return Vector2(h.y, h.x)
	return h


func _build_solid(kind: String, cell: Vector2i, rot_deg: int = 0, pos_override := Vector2.INF, estado_extra := false) -> Node3D:
	if not BUILD_DEFS.has(kind):
		return null
	var n := get_placed_count(kind) + 1
	var pos := Vector2(float(cell.x), float(cell.y)) if pos_override == Vector2.INF else pos_override
	if kind == "cama":
		# A cama é construída pelo resources.gd (regista a posição
		# para bed_built() e para o Dormir das missões). Dentro da
		# Cabana nasce encostada aos fundos (pos fora da grelha).
		return _resources.add_bed_at(Vector3(pos.x, _bed_y(pos), pos.y), deg_to_rad(rot_deg))
	var body := StaticBody3D.new()
	body.name = "Colocado" + String(BUILD_DEFS[kind]["name"]).replace(" ", "") + str(n)
	body.position = Vector3(pos.x, _body_y(kind, pos), pos.y)
	# Rodar o nó INTEIRO (visuais + colisões): a rotação aplica-se
	# a tudo, não só à malha.
	body.rotation.y = deg_to_rad(rot_deg)
	_main.add_child(body)
	if kind == "abrigo":
		_build_shelter_parts(body, false)
		_shelters.append({"pos": pos, "node": body, "rot": rot_deg, "kind": kind})
	elif kind == "tenda":
		_build_tent_parts(body, false)
		_shelters.append({"pos": pos, "node": body, "rot": rot_deg, "kind": kind})
	elif kind == "caverna":
		_build_cave_parts(body, false)
		_shelters.append({"pos": pos, "node": body, "rot": rot_deg, "kind": kind})
	elif CasasTelhado.eh_casa(kind):
		_build_casa_parts(body, false, kind)
		_shelters.append({"pos": pos, "node": body, "rot": rot_deg, "kind": kind})
	elif kind == "mesa" or kind == "arvore" or kind == "poco" \
			or BlocoGrama.eh_bloco_grama(kind) \
			or BlocoAreia.eh_bloco_areia(kind) \
			or BlocoPedra.eh_bloco_pedra(kind) \
			or BlocoAgua.eh_bloco_agua(kind) \
			or ArvoresNovas.eh_arvore_nova(kind) \
			or Muros.eh_muro(kind):
		var refs := _build_mesa_parts(body, false) \
				if kind == "mesa" else _build_arvore_parts(body, false) \
				if kind == "arvore" else _build_poco_parts(body, false) \
				if kind == "poco" else _build_bloco_grama_parts(
					body, false, kind) \
				if BlocoGrama.eh_bloco_grama(kind) \
				else _build_bloco_areia_parts(body, false, kind) \
				if BlocoAreia.eh_bloco_areia(kind) \
				else _build_bloco_pedra_parts(body, false, kind) \
				if BlocoPedra.eh_bloco_pedra(kind) \
				else _build_bloco_agua_parts(body, false, kind,
						cell, rot_deg, body.position.y) \
				if BlocoAgua.eh_bloco_agua(kind) \
				else _build_arvores_novas_parts(body, false, kind) \
				if ArvoresNovas.eh_arvore_nova(kind) \
				else _build_muros_parts(body, false, kind)
		if Muros.eh_portao(kind) and estado_extra:
			# Portao guardado aberto nasce aberto (sem
			# animacao); alvo e abertura juntos.
			refs["alvo"] = 1.0
			Muros.definir_abertura(refs, 1.0)
		if kind == "poco" and estado_extra:
			# Estado do save aplicado quando o modelo
			# entrar na arvore (_ready le "cheio").
			(refs["modelo"] as Node).set("cheio", true)
		_placed.append({"kind": kind, "body": body, "cell": cell,
			"rot": rot_deg, "refs": refs,
			"phase": float(n) * 1.37})
		if BlocoAgua.eh_bloco_agua(kind):
			# Vizinhos perdem a face interna ja.
			_reconstruir_agua_celulas([cell])
		return body
	elif kind == "fogueira":
		var flames := _build_campfire_parts(body, false)
		var light := OmniLight3D.new()
		light.name = "LuzFogueira"
		light.position = Vector3(0, 2.1, 0)
		light.light_color = Color(1, 0.55, 0.22, 1)
		light.light_energy = 0.9
		light.omni_range = 5.5
		light.shadow_enabled = false
		body.add_child(light)
		_extra_fires += 1
		for i in flames.size():
			var f: MeshInstance3D = flames[i]
			_placed_flames.append({"node": f, "phase": float(i) * 1.7, "scale": f.scale})
		_placed.append({"kind": kind, "body": body, "light": light, "cell": cell, "rot": rot_deg})
		return body
	_placed.append({"kind": kind, "body": body, "cell": cell, "rot": rot_deg})
	return body


# ---------- validação ----------

func _hash2(x: int, z: int) -> float:
	var s: float = sin(float(x) * 12.9898 + float(z) * 78.233) * 43758.5453
	return s - floor(s)


func _is_land(x: int, z: int) -> bool:
	# Mesmo critério do main.gd: uma célula de terra sem nenhum
	# vizinho de terra é um bloco órfão no mar e conta como água
	# (6 órfãs removidas do mapa: ver _is_land no main.gd).
	# Fase 1 (ilha 60x60): raio 12 -> 30.
	var ex := float(x) / 30.0
	var ez := float(z) / 30.0
	var r := sqrt(ex * ex + ez * ez) + (_hash2(x, z) - 0.5) * 0.24
	if r > 1.0:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var nz: int = z + d.y
		var nex := float(nx) / 30.0
		var nez := float(nz) / 30.0
		var nr := sqrt(nex * nex + nez * nez) + (_hash2(nx, nz) - 0.5) * 0.24
		if nr <= 1.0:
			return true
	return false


func _rects_overlap(c1: Vector2, h1: Vector2, c2: Vector2, h2: Vector2) -> bool:
	return absf(c1.x - c2.x) < h1.x + h2.x and absf(c1.y - c2.y) < h1.y + h2.y


func _local_offset(world: Vector2, center: Vector2, rot_deg: int) -> Vector2:
	var d := world - center
	var r := deg_to_rad(rot_deg)
	return Vector2(d.x * cos(r) - d.y * sin(r), d.x * sin(r) + d.y * cos(r))


func _world_offset(local: Vector2, rot_deg: int) -> Vector2:
	var r := deg_to_rad(rot_deg)
	return Vector2(local.x * cos(r) + local.y * sin(r), -local.x * sin(r) + local.y * cos(r))


func _resolve_placement(cell: Vector2i, kind: String, rot_deg: int) -> Dictionary:
	# Posição FINAL do fantasma: normalmente o centro da célula;
	# cama com alvo na pegada de uma Cabana encaixa encostada aos
	# fundos dela; Cabana com uma cama na pegada recolhe essa cama
	# para dentro ao Confirmar (ver _execute_pending).
	var pos := Vector2(float(cell.x), float(cell.y))
	var inside: Node3D = null
	var adopt: Node3D = null
	if kind == "cama":
		for s in get_shelter_infos():
			var sp: Vector2 = s["pos"]
			var spec := _shelter_spec(String(s.get("kind", "abrigo")))
			var snap: Vector2 = spec["snap_half"]
			var local := _local_offset(pos, sp, int(s.get("rot", 0)))
			if absf(local.x) <= snap.x and absf(local.y) <= snap.y:
				pos = sp + _world_offset(spec["bed_local"], int(s.get("rot", 0)))
				inside = s["node"]
				break
	elif _is_shelter_kind(kind) and _move_node == null and _resources != null:
		var spec2 := _shelter_spec(kind)
		var snap2: Vector2 = spec2["snap_half"]
		for bp in _resources.get_bed_positions():
			var bpos: Vector3 = bp
			var local := _local_offset(Vector2(bpos.x, bpos.z), pos, rot_deg)
			if absf(local.x) <= snap2.x and absf(local.y) <= snap2.y:
				adopt = _resources.get_bed_body_at(bpos)
				break
	return {"pos": pos, "inside": inside, "adopt": adopt}


func _validate(cell: Vector2i, kind: String, rot_deg: int = 0, resolved: Dictionary = {}) -> bool:
	var half: Vector2 = _validation_half(kind, rot_deg)
	if resolved.is_empty():
		resolved = _resolve_placement(cell, kind, rot_deg)
	var c: Vector2 = resolved["pos"]
	var inside_shelter: Node3D = resolved.get("inside")
	var adopt_bed: Node3D = resolved.get("adopt")
	# Cama dentro de um abrigo so cabe na orientacao do
	# encaixe: paralela as paredes na Cabana (fundos) e ao
	# comprido na Tenda (rodada 90 graus em relacao a ela).
	if kind == "cama" and inside_shelter != null:
		for s in get_shelter_infos():
			if s["node"] == inside_shelter:
				var off := int(_shelter_spec(String(s.get("kind", "abrigo")))["bed_rot_offset"])
				if (rot_deg - int(s.get("rot", 0)) - off) % 180 != 0:
					return false
	# Terreno novo: dentro do mapa, pegada plana e seca,
	# fora de ruínas/obelisco/ponte/destroços. Cama dentro
	# de abrigo já assenta no chão dele (sem revalidar).
	if inside_shelter == null and not Terreno.area_construivel(c, half):
		return false
	# Adereços fixos e destroços.
	for r in PROP_RECTS:
		if _rects_overlap(c, half + Vector2(0.15, 0.15), r[0], r[1]):
			return false
	# Construções já colocadas (e as originais, salvo a que se move).
	for p in _placed:
		var b: Node3D = p["body"]
		if b == inside_shelter or b == _move_node:
			continue
		var ph: Vector2 = _rotated_half(String(p["kind"]), int(p.get("rot", 0)))
		# Bloco de terreno encosta em bloco de terreno
		# (mosaico continuo grama/areia); com o resto mantem
		# a margem de 0,15.
		var margem := Vector2.ZERO \
				if (_eh_bloco_terreno(kind) \
					and _eh_bloco_terreno(String(p["kind"]))) \
				or (Muros.eh_muro(kind) \
					and Muros.eh_muro(String(p["kind"]))) \
			else Vector2(0.15, 0.15)
		if _rects_overlap(c, half + margem, Vector2(b.position.x, b.position.z), ph):
			return false
	for s in _shelters:
		var node: Node3D = s["node"]
		if node == _move_node or node == inside_shelter:
			continue
		var sp: Vector2 = s["pos"]
		if _rects_overlap(c, half + Vector2(0.15, 0.15), sp, _rotated_half(String(s.get("kind", "abrigo")), int(s.get("rot", 0)))):
			return false
	var fire_node: Node3D = _main.get_node_or_null("Fogueira")
	if fire_node != null and fire_node != _move_node:
		if _rects_overlap(c, half + Vector2(0.15, 0.15), Vector2(fire_node.position.x, fire_node.position.z), Vector2(0.9, 0.9)):
			return false
	# Camas (a original e as colocadas), salvo a cama que se move
	# com o abrigo. Metade quadrada (1,4 x 1,4): a cama pode estar
	# rodada a 90°, e a pegada rodada é 1,0 x 2,7 — o quadrado é a
	# aproximação segura para os dois casos.
	if _resources != null:
		for bp in _resources.get_bed_positions():
			var bpos: Vector3 = bp
			if _move_bed_body != null and bpos.distance_to(_move_bed_orig_pos) < 0.1:
				continue
			if adopt_bed != null and _resources.get_bed_body_at(bpos) == adopt_bed:
				continue
			if _rects_overlap(c, half + Vector2(0.15, 0.15), Vector2(bpos.x, bpos.z), Vector2(1.4, 1.4)):
				return false
		# Nós de recursos ativos.
		for n in _resources.get_nodes():
			if not bool(n["active"]):
				continue
			var np: Vector3 = n["pos"]
			var meia_no2 := 1.0 if String(n["type"]) == "folhas" else 0.55
			if _rects_overlap(c, half + Vector2(0.15, 0.15), Vector2(np.x, np.z), Vector2(meia_no2, meia_no2)):
				return false
	# O próprio Nino: margens exatas (sem os 0,15 extra dos
	# obstáculos) — o fantasma fica mesmo à frente dele.
	if _rects_overlap(c, half, Vector2(_nino.position.x, _nino.position.z), Vector2(0.45, 0.45)):
		return false
	# Entrada de cada abrigo livre: zona a sul da frente, 1 célula
	# de margem — a porta e o alpendre ficam sempre livres.
	# A zona RODA com o abrigo: a frente local é +z, que no mundo
	# é (sin(rot), cos(rot)) — a 90° a entrada fica a leste, etc.
	for s in _shelters:
		var node2: Node3D = s["node"]
		if node2 == _move_node or node2 == inside_shelter:
			continue
		var sp2: Vector2 = s["pos"]
		var srot: int = int(s.get("rot", 0))
		var spec3 := _shelter_spec(String(s.get("kind", "abrigo")))
		var off := Vector2(sin(deg_to_rad(srot)), cos(deg_to_rad(srot))) * float(spec3["entrance_offset"])
		var zone_c := sp2 + off
		var eh: Vector2 = spec3["entrance_half"]
		var zone_half := eh if srot % 180 == 0 else Vector2(eh.y, eh.x)
		if _rects_overlap(c, half, zone_c, zone_half):
			return false
	return true


func _set_ghost_tint(valid: bool) -> void:
	if _ghost_mat == null:
		return
	if valid:
		_ghost_mat.albedo_color = Color(0.30, 0.90, 0.40, 0.5)
		_ghost_mat.emission = Color(0.20, 0.70, 0.30)
	else:
		_ghost_mat.albedo_color = Color(0.95, 0.25, 0.25, 0.5)
		_ghost_mat.emission = Color(0.70, 0.15, 0.15)
	_ghost_mat.emission_energy_multiplier = 0.6


# ---------- UI ----------

func _build_ui(canvas: CanvasLayer) -> void:
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.emission_enabled = true
	_set_ghost_tint(true)
	# Confirmar (canto inferior direito, no lugar do Coletar).
	# Botão circular do guia (96 px, principal): o toque simula
	# a ação "confirmar" e a tecla E/Enter dispara a mesma ação
	# — o jogo ouve a ação em _unhandled_input, sem "pressed".
	_confirm_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_confirm_btn.name = "BotaoConfirmar"
	_confirm_btn.text = ""
	_confirm_btn.tooltip_text = "Confirmar"
	_confirm_btn.focus_mode = Control.FOCUS_NONE
	_confirm_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_btn.custom_minimum_size = Vector2(96, 96)
	_confirm_btn.icone_nome = "confirmar"
	_confirm_btn.acao_input = &"confirmar"
	_confirm_btn.add_theme_font_size_override("font_size", 24)
	_confirm_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_confirm_btn.offset_left = -140.0
	_confirm_btn.offset_top = -140.0
	_confirm_btn.offset_right = -44.0
	_confirm_btn.offset_bottom = -44.0
	_confirm_btn.visible = false
	canvas.add_child(_confirm_btn)
	# Cancelar (por cima do Confirmar).
	_cancel_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_cancel_btn.name = "BotaoCancelar"
	_cancel_btn.text = ""
	_cancel_btn.tooltip_text = "Cancelar"
	_cancel_btn.focus_mode = Control.FOCUS_NONE
	_cancel_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_cancel_btn.custom_minimum_size = Vector2(68, 68)
	_cancel_btn.icone_nome = "cancelar"
	_cancel_btn.acao_input = &"cancelar"
	_cancel_btn.add_theme_font_size_override("font_size", 24)
	_cancel_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_cancel_btn.offset_left = -274.0
	_cancel_btn.offset_top = -178.0
	_cancel_btn.offset_right = -206.0
	_cancel_btn.offset_bottom = -110.0
	_cancel_btn.visible = false
	canvas.add_child(_cancel_btn)
	# Rotacionar (segundo anel do arco, 260 px a 67,5° — ver
	# layout_action_buttons; o Dormir esconde-se durante o
	# posicionamento, por isso não há sobreposição).
	_rotate_btn = BotaoCircularScene.instantiate() as BotaoCircular
	_rotate_btn.name = "BotaoRotacionar"
	_rotate_btn.text = ""
	_rotate_btn.tooltip_text = "Rotacionar"
	_rotate_btn.focus_mode = Control.FOCUS_NONE
	_rotate_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_rotate_btn.custom_minimum_size = Vector2(68, 68)
	_rotate_btn.icone_nome = "rotacionar"
	_rotate_btn.acao_input = &"rotacionar"
	_rotate_btn.add_theme_font_size_override("font_size", 24)
	_rotate_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_rotate_btn.offset_left = -274.0
	_rotate_btn.offset_top = -288.0
	_rotate_btn.offset_right = -206.0
	_rotate_btn.offset_bottom = -220.0
	_rotate_btn.visible = false
	canvas.add_child(_rotate_btn)
	# Mover/Remover DENTRO do botão de interação: menu
	# compacto filho do BotaoInteragir (resources.gd já o
	# criou neste canvas), ancorado por cima do rótulo do
	# contexto, com a borda direita alinhada à do botão.
	# Nunca no centro, nunca sobre o Nino/construção, e
	# acompanha o botão se o editor de HUD o mover.
	_botao_interagir = canvas.get_node_or_null(
		"BotaoInteragir") as Button
	_menu_opcoes = PanelContainer.new()
	_menu_opcoes.name = "OpcoesConstrucao"
	_menu_opcoes.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_opcoes.set_anchors_preset(Control.PRESET_CENTER)
	_menu_opcoes.offset_left = -332.0
	_menu_opcoes.offset_right = -72.0
	_menu_opcoes.z_index = 40
	_menu_opcoes.offset_top = -274.0
	_menu_opcoes.offset_bottom = -110.0
	var menu_estilo := IlhaGohud.hud_panel_style(18, 0.94)
	menu_estilo.content_margin_left = 8.0
	menu_estilo.content_margin_right = 8.0
	menu_estilo.content_margin_top = 8.0
	menu_estilo.content_margin_bottom = 8.0
	_menu_opcoes.add_theme_stylebox_override(
		"panel", menu_estilo)
	_menu_opcoes.visible = false
	var menu_coluna := VBoxContainer.new()
	menu_coluna.name = "ColunaOpcoes"
	menu_coluna.add_theme_constant_override("separation", 8)
	_menu_opcoes.add_child(menu_coluna)
	_move_btn = Button.new()
	_move_btn.name = "BotaoMover"
	_move_btn.text = "Mover"
	_move_btn.custom_minimum_size = Vector2(244, 44)
	_move_btn.add_theme_font_size_override("font_size", 19)
	_move_btn.focus_mode = Control.FOCUS_NONE
	ThemedButtons.style_pill(_move_btn, "mover")
	_move_btn.pressed.connect(_on_move_pressed)
	menu_coluna.add_child(_move_btn)
	_remove_btn = Button.new()
	_remove_btn.name = "BotaoRemover"
	_remove_btn.text = "Remover"
	_remove_btn.custom_minimum_size = Vector2(244, 44)
	_remove_btn.add_theme_font_size_override("font_size", 19)
	_remove_btn.focus_mode = Control.FOCUS_NONE
	ThemedButtons.style_pill(_remove_btn, "cancelar")
	_remove_btn.pressed.connect(_on_remove_pressed)
	menu_coluna.add_child(_remove_btn)
	# Encher balde: so no Poco, por cima de Mover/Remover
	# no mesmo menu dentro do botao de interacao.
	_encher_btn = Button.new()
	_encher_btn.name = "BotaoEncherBalde"
	_encher_btn.text = "Encher balde"
	_encher_btn.custom_minimum_size = Vector2(244, 44)
	_encher_btn.add_theme_font_size_override("font_size", 19)
	_encher_btn.focus_mode = Control.FOCUS_NONE
	ThemedButtons.style_pill(_encher_btn, "coletar")
	_encher_btn.pressed.connect(_on_encher_pressed)
	_encher_btn.visible = false
	menu_coluna.add_child(_encher_btn)
	menu_coluna.move_child(_encher_btn, 0)
	# Abrir/Fechar portao: so nos portoes, no topo do
	# mesmo menu (padrao do Encher balde do Poco).
	_portao_btn = Button.new()
	_portao_btn.name = "BotaoPortao"
	_portao_btn.text = "Abrir portão"
	_portao_btn.custom_minimum_size = Vector2(244, 44)
	_portao_btn.add_theme_font_size_override("font_size", 19)
	_portao_btn.focus_mode = Control.FOCUS_NONE
	ThemedButtons.style_pill(_portao_btn, "mover")
	_portao_btn.pressed.connect(_on_portao_pressed)
	_portao_btn.visible = false
	menu_coluna.add_child(_portao_btn)
	menu_coluna.move_child(_portao_btn, 0)
	if _botao_interagir != null:
		_botao_interagir.add_child(_menu_opcoes)
	else:
		canvas.add_child(_menu_opcoes)
	# Dica durante o posicionamento (topo, ao centro) — esta é a
	# ÚNICA dica que fica (grupo 1): só aparece enquanto se
	# posiciona. Pílula de madeira escura com rebordo dourado,
	# como o resto do HUD.
	_hint = PanelContainer.new()
	_hint.name = "DicaPosicionar"
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# Novo HUD: por baixo da barra superior, sem tapar
	# Configurações/Mochila.
	_hint.offset_left = -140.0
	_hint.offset_right = 440.0
	_hint.offset_top = 140.0
	_hint.offset_bottom = 174.0
	var hint_style := IlhaGohud.hud_panel_style(17, 0.88)
	hint_style.content_margin_left = 16.0
	hint_style.content_margin_right = 16.0
	hint_style.content_margin_top = 4.0
	hint_style.content_margin_bottom = 4.0
	_hint.add_theme_stylebox_override("panel", hint_style)
	_hint.visible = false
	canvas.add_child(_hint)
	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Sem isto o mínimo do texto estica a pílula para lá dos
	# offsets e tapa Configurações/Mochila (novo HUD).
	_hint_label.custom_minimum_size = Vector2(0, 0)
	_hint_label.clip_contents = true
	_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_hint_label.add_theme_constant_override("shadow_offset_x", 2)
	_hint_label.add_theme_constant_override("shadow_offset_y", 2)
	_hint.add_child(_hint_label)


func _update_hint() -> void:
	if not _placing:
		return
	var label: String = String(BUILD_DEFS[_kind]["name"])
	var verb := "A mover" if _move_node != null else "A posicionar"
	if _hint_label != null:
		var estado := "✓ local válido" if _ghost_valid else \
			"✕ local inválido"
		_hint_label.text = "%s: %s — %d° — %s" % [verb, label, _rotation_deg, estado]
	_hint_rot = _rotation_deg
	_hint_valid = 1 if _ghost_valid else 0


func _sincronizar_aviso(valid: bool) -> void:
	# O aviso de baixo segue a validacao ATUAL (residuo
	# 2026-12-17: fantasma verde e dica "local valido" com
	# o aviso velho "Local invalido" ainda no ecra). Ao
	# passar a valido o aviso de invalido some ja; ao
	# passar a invalido aparece o motivo. So nas
	# transicoes, para nao renovar o temporizador a cada
	# quadro nem apagar avisos de outros sistemas.
	if _resources == null:
		return
	var estado := 1 if valid else 0
	if valid:
		if _resources.has_method("hide_toast_if"):
			_resources.hide_toast_if(AVISO_LOCAL_INVALIDO)
	elif estado != _aviso_estado:
		_resources.show_toast(AVISO_LOCAL_INVALIDO)
	_aviso_estado = estado


func _show_place_ui(kind: String, moving: bool) -> void:
	_hint.visible = true
	_hint_rot = -1
	_hint_valid = -1
	_aviso_estado = -1
	_update_hint()
	_confirm_btn.visible = true
	_cancel_btn.visible = true
	_rotate_btn.visible = true
	fechar_opcoes_construcao()


func _hide_place_ui() -> void:
	# Sair do posicionamento (confirmar/cancelar) tambem
	# limpa o aviso de invalido: nao fica texto velho.
	if _resources != null \
			and _resources.has_method("hide_toast_if"):
		_resources.hide_toast_if(AVISO_LOCAL_INVALIDO)
	_aviso_estado = -1
	_hint.visible = false
	_confirm_btn.visible = false
	_cancel_btn.visible = false
	_rotate_btn.visible = false


func rotate_ghost() -> void:
	# Rodar o fantasma 90° (0 → 90 → 180 → 270 → 0). Revalida o
	# local: um sítio válido a 0° pode ser inválido a 90° (o abrigo
	# é 4,76 x 3,90 e rodado fica 3,90 x 4,76).
	if not _placing or _ghost == null:
		return
	_rotation_deg = (_rotation_deg + 90) % 360
	_update_ghost()


func _nearest_movable() -> Dictionary:
	# Construcao colocada (ou original preservada) perto do
	# Nino: o raio conta com a pegada, para a tenda/cabana se
	# alcancarem da entrada sem entrar nelas.
	var best := {}
	var best_d := 1.0e9
	var candidatos: Array = []
	for p in _placed:
		candidatos.append({"kind": String(p["kind"]),
			"node": p["body"], "entry": p})
	for entry in [{"kind": "abrigo", "node": _main.get_node_or_null("Abrigo")}, {"kind": "fogueira", "node": _main.get_node_or_null("Fogueira")}]:
		if entry["node"] != null:
			candidatos.append(entry)
	for entry in candidatos:
		var node: Node3D = entry["node"]
		if node == null:
			continue
		var d := Vector2(_nino.position.x - node.position.x, _nino.position.z - node.position.z).length()
		var half: Vector2 = _rotated_half(String(entry["kind"]),
			int(round(rad_to_deg(node.rotation.y))))
		# Portao tem prioridade numa linha de muro: sem
		# isto, o reto vizinho (centro a 2 m) roubava o
		# menu a quem esta em frente ao portao.
		var score := d - (0.9 if Muros.eh_portao(
			String(entry["kind"])) else 0.0)
		if d <= MOVE_RADIUS + maxf(half.x, half.y) \
				and score < best_d:
			best_d = score
			best = entry
	return best


## Contexto para o botão único de Interação (resources.gd
## arbitra recurso/viking/ruínas/construção pelo mais perto):
## construção colocada perto acende o botão com o nome dela;
## tocar abre Mover/Remover dentro do botão. A distância
## desconta a pegada, para a tenda se alcançar da entrada.
func contexto_interacao() -> Dictionary:
	if _placing or _pending_active or _nino == null:
		return {}
	if _resources != null and _resources.is_crafting_open():
		return {}
	if _main != null and _main.has_method("is_inventory_open") \
			and _main.is_inventory_open():
		return {}
	var entry := _nearest_movable()
	if entry.is_empty():
		return {}
	var node: Node3D = entry["node"]
	var d := Vector2(_nino.position.x - node.position.x,
		_nino.position.z - node.position.z).length()
	var half: Vector2 = _rotated_half(String(entry["kind"]),
		int(round(rad_to_deg(node.rotation.y))))
	return {"origem": "construcao",
		"dist": maxf(0.0, d - maxf(half.x, half.y)),
		"rotulo": String(
			BUILD_DEFS[String(entry["kind"])]["name"]),
		"destaque": node}


func opcoes_construcao_abertas() -> bool:
	return _menu_aberto


func fechar_opcoes_construcao() -> void:
	_menu_aberto = false
	_menu_entry = {}
	_confirmar_remocao = false
	if _menu_opcoes != null:
		_menu_opcoes.visible = false


func _abrir_opcoes_construcao(entry: Dictionary) -> void:
	_menu_entry = entry
	_menu_aberto = true
	_confirmar_remocao = false
	var nome := String(BUILD_DEFS[String(entry["kind"])]["name"])
	ThemedButtons.set_text(_move_btn, "Mover %s" % nome)
	if _remove_btn != null:
		# Remover só para colocadas pelo jogador (originais
		# só se movem), como nas pílulas antigas.
		_remove_btn.visible = entry.has("entry")
		ThemedButtons.set_text(_remove_btn, "Remover %s" % nome)
	if _encher_btn != null:
		var eh_poco := String(entry["kind"]) == "poco" \
			and entry.has("entry")
		_encher_btn.visible = eh_poco
		if eh_poco:
			var refs_e: Dictionary = \
				(entry["entry"] as Dictionary).get("refs", {})
			var modelo_e: Node = refs_e.get("modelo")
			var cheio_e: bool = modelo_e != null \
				and bool(modelo_e.get("cheio"))
			ThemedButtons.set_text(_encher_btn,
				"Balde já cheio" if cheio_e else "Encher balde")
	if _portao_btn != null:
		var eh_portao := Muros.eh_portao(String(entry["kind"])) \
			and entry.has("entry")
		_portao_btn.visible = eh_portao
		if eh_portao:
			var refs_g: Dictionary = \
				(entry["entry"] as Dictionary).get("refs", {})
			ThemedButtons.set_text(_portao_btn,
				"Fechar portão" if float(
					refs_g.get("alvo", 0.0)) > 0.5
				else "Abrir portão")
	if _menu_opcoes != null:
		_menu_opcoes.visible = true


func _on_portao_pressed() -> void:
	# Abrir/Fechar o portao: a folha roda no FolhaPivot
	# (~0,7 s, animacao em _process) e a colisao segue-a.
	# O estado guarda-se no save (5o elemento).
	var entry := _menu_entry if not _menu_entry.is_empty() \
		else _nearest_movable()
	if entry.is_empty() or not Muros.eh_portao(
			String(entry.get("kind", ""))) \
			or not entry.has("entry"):
		return
	var refs: Dictionary = (entry["entry"] as Dictionary).get(
		"refs", {})
	if refs.is_empty():
		return
	fechar_opcoes_construcao()
	refs["alvo"] = 0.0 if float(refs.get("alvo", 0.0)) > 0.5 \
		else 1.0
	if _resources != null:
		_resources.play_sound("madeira")
		_resources.show_toast("Portão a abrir…" if float(
			refs["alvo"]) > 0.5 else "Portão a fechar…")


func _on_encher_pressed() -> void:
	# Interagir com o Poco: manivela gira, balde desce ate
	# a agua, enche e sobe (animacao em _process). Efeito
	# atual: balde cheio visual + aviso; sem sede.
	var entry := _menu_entry if not _menu_entry.is_empty() \
		else _nearest_movable()
	if entry.is_empty() or String(entry.get("kind", "")) != "poco" \
			or not entry.has("entry"):
		return
	var refs: Dictionary = (entry["entry"] as Dictionary).get(
		"refs", {})
	var modelo: Node = refs.get("modelo")
	if modelo == null or bool(refs.get("animando", false)):
		return
	fechar_opcoes_construcao()
	if bool(modelo.get("cheio")):
		if _resources != null:
			_resources.show_toast("O balde já está cheio.")
		return
	refs["animando"] = true
	refs["t"] = 0.0
	refs["som_agua"] = false
	if _resources != null:
		_resources.play_sound("madeira")


func _alternar_opcoes_construcao() -> void:
	if _menu_aberto:
		fechar_opcoes_construcao()
		return
	var entry := _nearest_movable()
	if not entry.is_empty():
		_abrir_opcoes_construcao(entry)


func _on_remove_pressed() -> void:
	var entry := _menu_entry if not _menu_entry.is_empty() \
		else _nearest_movable()
	if entry.is_empty() or not entry.has("entry"):
		return
	# Dois toques: o primeiro arma a confirmação no próprio
	# botão, o segundo remove (metade de reembolso). Nunca
	# apaga sem querer num toque só.
	if not _confirmar_remocao:
		_confirmar_remocao = true
		ThemedButtons.set_text(_remove_btn,
			"Confirmar remoção")
		return
	fechar_opcoes_construcao()
	remove_placed(entry["entry"])


func remove_placed(entry: Dictionary) -> bool:
	# Remove uma construcao colocada e reembolsa metade do
	# custo (arredondado para baixo). A cama dentro de um
	# abrigo removido fica onde esta; o save deixa de a listar.
	if _placing or _pending_active or entry.is_empty():
		return false
	var kind := String(entry.get("kind", ""))
	var body: Node3D = entry.get("body")
	if body == null or not _placed.has(entry):
		return false
	_placed.erase(entry)
	for s in _shelters.duplicate():
		if s["node"] == body:
			_shelters.erase(s)
	for r in _solid_shelters.duplicate():
		if r["node"] == body:
			_solid_shelters.erase(r)
	if kind == "fogueira":
		_extra_fires = maxi(0, _extra_fires - 1)
		for f in _placed_flames.duplicate():
			var flame: Node = f["node"]
			if flame != null and body.is_ancestor_of(flame):
				_placed_flames.erase(f)
	var celula_removida: Vector2i = entry.get("cell", Vector2i.ZERO)
	body.queue_free()
	if BlocoAgua.eh_bloco_agua(kind):
		# Vizinhos recuperam a face que estava omitida.
		_reconstruir_agua_celulas([celula_removida])
	var refund := {}
	for k in BUILD_DEFS[kind]["cost"]:
		var v := int(BUILD_DEFS[kind]["cost"][k]) / 2
		if v > 0:
			refund[k] = v
	if _resources != null and _resources.has_method("refund"):
		_resources.refund(refund)
	if _resources != null:
		_resources.play_sound("craft")
		_resources.show_toast(("%s removido — metade dos materiais de volta" if _nome_masculino(kind) else "%s removida — metade dos materiais de volta") % String(BUILD_DEFS[kind]["name"]))
	fechar_opcoes_construcao()
	return true


func _nome_masculino(kind: String) -> bool:
	if BlocoAgua.eh_bloco_agua(kind):
		return false
	if BlocoPedra.eh_bloco_pedra(kind):
		# Pedra/Ardosia (feminino) vs Arenito (masculino).
		return kind == "bloco_pedra_arenito"
	if Muros.eh_muro(kind):
		# Muro... (masculino) vs Cerca/Parede/Palicada.
		return String(BUILD_DEFS[kind]["name"]).begins_with(
			"Muro")
	return kind == "poco" or kind.begins_with("bloco_") \
		or kind in ["arvore_carvalho", "arvore_pinheiro",
			"arvore_ipe", "arvore_mangue"]


func _set_collisions(node: Node, enabled: bool) -> void:
	# Liga/desliga colisores e luzes RECURSIVAMENTE: a
	# caverna GLB traz os proxies -colonly aninhados no
	# modelo, nao como filhos diretos do corpo.
	if node is CollisionShape3D:
		(node as CollisionShape3D).set_deferred("disabled", not enabled)
	if node is OmniLight3D:
		(node as OmniLight3D).visible = enabled
	for child in node.get_children():
		_set_collisions(child, enabled)


func _on_move_pressed() -> void:
	var entry := _menu_entry if not _menu_entry.is_empty() \
		else _nearest_movable()
	if entry.is_empty():
		return
	fechar_opcoes_construcao()
	start_move(String(entry["kind"]), entry["node"],
		entry.get("entry", {}))


# ---------- entrar / sair do modo ----------

func start_build(kind: String, rot_deg: int = 0,
		continuar: bool = false) -> bool:
	if _placing or _pending_active or not BUILD_DEFS.has(kind):
		return false
	if _main != null and _main.has_method("is_inventory_open") and _main.is_inventory_open():
		return false
	if _nino != null and _nino.has_method("is_busy") and _nino.is_busy():
		return false
	if not can_build(kind):
		return false
	_kind = kind
	_rotation_deg = rot_deg % 360
	_move_node = null
	_move_entry = {}
	_move_bed_body = null
	_ghost = _build_ghost(kind)
	_ghost_cell = Vector2i.ZERO
	_ghost_valid = false
	_placing = true
	_set_placing_flags(true)
	_show_place_ui(kind, false)
	if continuar:
		# Serie de muros: o fantasma reabre sobre a peca
		# acabada de colocar (vermelho) sem repetir o
		# aviso de local invalido; o aviso volta nas
		# transicoes seguintes.
		_aviso_estado = 0
	_update_ghost()
	return true


func start_move(kind: String, node: StaticBody3D, entry: Dictionary = {}) -> bool:
	_continuar_kind = ""
	if _placing or _pending_active or node == null:
		return false
	if _main != null and _main.has_method("is_inventory_open") and _main.is_inventory_open():
		return false
	if _nino != null and _nino.has_method("is_busy") and _nino.is_busy():
		return false
	_kind = kind
	_move_node = node
	_move_entry = entry
	_move_orig_pos = node.position
	# A rotação atual do original é o ponto de partida do fantasma.
	_move_orig_rot = node.rotation.y
	_rotation_deg = int(round(rad_to_deg(_move_orig_rot))) % 360
	_move_bed_body = null
	# A cama move-se com o abrigo: se ha uma cama dentro da
	# Cabana/Tenda, ela acompanha translacao e rotacao.
	if _is_shelter_kind(kind) and _resources != null:
		var spec := _shelter_spec(kind)
		var ih: Vector2 = spec["interior_half"]
		for bp in _resources.get_bed_positions():
			var bpos: Vector3 = bp
			var local := _local_offset(Vector2(bpos.x, bpos.z),
				Vector2(node.position.x, node.position.z),
				int(round(rad_to_deg(node.rotation.y))))
			if absf(local.x) <= ih.x and absf(local.y) <= ih.y:
				_move_bed_body = _resources.get_bed_body_at(bpos)
				_move_bed_orig_pos = bpos
				break
	# Esconder o original enquanto se move: sem colisão, sem luz.
	node.visible = false
	_set_collisions(node, false)
	if BlocoAgua.eh_bloco_agua(kind):
		# Vizinhos do sitio original recuperam a face
		# interna enquanto o bloco esta escondido.
		_reconstruir_agua_celulas([Vector2i(
				int(round(_move_orig_pos.x)),
				int(round(_move_orig_pos.z)))])
	_ghost = _build_ghost(kind)
	_ghost_cell = Vector2i.ZERO
	_ghost_valid = false
	_placing = true
	_set_placing_flags(true)
	_show_place_ui(kind, true)
	_update_ghost()
	return true


func _set_placing_flags(v: bool) -> void:
	if _resources != null and _resources.has_method("set_placing"):
		_resources.set_placing(v)
	if _missions != null and _missions.has_method("set_placing"):
		_missions.set_placing(v)


func _cleanup_ghost(keep_placing_flags: bool = false) -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_agua_refs = {}
	_ghost_agua_assinatura = ""
	_placing = false
	_kind = ""
	_move_node = null
	_move_entry = {}
	_move_bed_body = null
	if not keep_placing_flags:
		_set_placing_flags(false)
	_hide_place_ui()


func _execute_pending() -> void:
	# A construção sólida surge agora (0,4 s depois do Confirmar,
	# a meio da animação de colocar do Nino).
	var kind := _pending_kind
	var cell := _pending_cell
	var label: String = String(BUILD_DEFS[kind]["name"])
	if _pending_move_node != null:
		# Mover: o original volta sólido no novo local, sem custo,
		# COM a rotação escolhida no fantasma (nó inteiro).
		var node := _pending_move_node
		node.position = Vector3(float(cell.x),
			_body_y(kind, Vector2(cell)), float(cell.y))
		if not _pending_move_entry.is_empty():
			_pending_move_entry["cell"] = cell
			_pending_move_entry["rot"] = _pending_rotation
		node.rotation.y = deg_to_rad(_pending_rotation)
		node.visible = true
		_set_collisions(node, true)
		if BlocoAgua.eh_bloco_agua(kind):
			_agua_pendente_ativo = false
			_pending_move_node = null
			_reconstruir_agua_celulas([Vector2i(
					int(round(_pending_move_orig.x)),
					int(round(_pending_move_orig.z))), cell])
		if _is_shelter_kind(kind):
			for s in _shelters:
				if s["node"] == node:
					s["pos"] = Vector2(float(cell.x), float(cell.y))
					s["rot"] = _pending_rotation
			if _pending_move_bed != null:
				# A cama acompanha translação E rotação da Cabana,
				# mantendo o lugar relativo (encostada aos fundos).
				var local := _local_offset(Vector2(_pending_move_bed_orig.x, _pending_move_bed_orig.z), Vector2(_pending_move_orig.x, _pending_move_orig.z), int(round(rad_to_deg(_pending_move_orig_rot))))
				var new2 := Vector2(float(cell.x), float(cell.y)) + _world_offset(local, _pending_rotation)
				var new_bed := Vector3(new2.x, _bed_y(new2), new2.y)
				_pending_move_bed.position = new_bed
				_pending_move_bed.rotation.y += deg_to_rad(_pending_rotation) - _pending_move_orig_rot
				_resources.update_bed_position(_pending_move_bed_orig, new_bed)
		if kind == "fogueira" and _resources != null and _resources.has_method("set_fire_pos"):
			_resources.set_fire_pos(Vector3(float(cell.x), Terreno.altura(cell.x, cell.y), float(cell.y)))
		if _resources != null:
			_resources.show_toast("%s movido!" % label if _nome_masculino(kind) else "%s movida!" % label)
	else:
		# Construir: a versão sólida (recursos já gastos no Confirmar),
		# com a rotação escolhida no fantasma.
		_build_solid(kind, cell, _pending_rotation, _pending_pos)
		_agua_pendente_ativo = false
		if _is_shelter_kind(kind) and _pending_adopt_bed != null:
			# A cama que estava na pegada fica dentro, no
			# encaixe do abrigo (fundos da Cabana / agua oeste
			# da Tenda) e alinhada com ele.
			var spec := _shelter_spec(kind)
			var bed2 := _pending_pos + _world_offset(spec["bed_local"], _pending_rotation)
			var new_bed_pos := Vector3(bed2.x, _bed_y(bed2), bed2.y)
			_pending_adopt_bed.position = new_bed_pos
			_pending_adopt_bed.rotation.y = deg_to_rad(_pending_rotation + int(spec["bed_rot_offset"]))
			_resources.update_bed_position(_pending_adopt_bed_orig, new_bed_pos)
		if _resources != null:
			_resources.play_sound("craft")
			_resources.show_toast("%s construído!" % label if _nome_masculino(kind) else "%s construída!" % label)
	_pending_active = false
	_pending_kind = ""
	_pending_move_node = null
	_pending_move_entry = {}
	_pending_move_bed = null
	_pending_adopt_bed = null
	_set_placing_flags(false)


func confirm_placement() -> bool:
	if not _placing or _ghost == null:
		return false
	if not _ghost_valid:
		if _resources != null:
			_resources.show_toast(AVISO_LOCAL_INVALIDO)
			_aviso_estado = 0
		return false
	var cell := _ghost_cell
	var kind := _kind
	_pending_rotation = _rotation_deg
	# Gastar já (construir) e guardar o que vai surgir a meio da
	# animação de colocar; mover não custa nada.
	_pending_pos = _ghost_pos
	_pending_adopt_bed = _ghost_adopt_bed
	if _pending_adopt_bed != null:
		_pending_adopt_bed_orig = _pending_adopt_bed.position
	if _move_node != null:
		_pending_move_node = _move_node
		_pending_move_entry = _move_entry
		_pending_move_orig = _move_orig_pos
		_pending_move_orig_rot = _move_orig_rot
		_pending_move_bed = _move_bed_body
		_pending_move_bed_orig = _move_bed_orig_pos
	else:
		var cost: Dictionary = BUILD_DEFS[kind]["cost"]
		if not _resources.spend(cost):
			return false
	_pending_kind = kind
	_pending_cell = cell
	_pending_active = true
	if BlocoAgua.eh_bloco_agua(kind):
		# A ocupacao passa do fantasma para a pendente:
		# os vizinhos mantem a face interna omitida
		# durante a animacao de colocar.
		_agua_pendente_ativo = true
		_agua_pendente_cell = cell
		_agua_pendente_y = _ghost.position.y
		_agua_fantasma_ativo = false
	if _move_node == null and Muros.eh_muro(kind):
		_continuar_kind = kind
		_continuar_rot = _rotation_deg
	_pending_t = 0.4
	# O Nino ajoelha-se a colocar; a construção surge a meio.
	if _nino != null and _nino.has_method("play_place"):
		_nino.play_place()
	# O fantasma some já; as flags de "a posicionar" só caem
	# quando a construção surgir (os botões ficam escondidos).
	_cleanup_ghost(true)
	return true


func cancel_placement() -> void:
	_continuar_kind = ""
	if not _placing:
		return
	var era_agua := BlocoAgua.eh_bloco_agua(_kind)
	var celula_fantasma := _agua_fantasma_cell
	_agua_fantasma_ativo = false
	if _move_node != null:
		# Voltar ao local original, sólido, com a rotação original.
		var node := _move_node
		node.position = _move_orig_pos
		node.rotation.y = _move_orig_rot
		node.visible = true
		_set_collisions(node, true)
		if _move_bed_body != null:
			_move_bed_body.position = _move_bed_orig_pos
		if era_agua:
			# Original de volta: vizinhos dos dois sitios
			# voltam a omitir/recuperar as faces certas.
			_move_node = null
			_reconstruir_agua_celulas([Vector2i(
					int(round(_move_orig_pos.x)),
					int(round(_move_orig_pos.z))),
					celula_fantasma])
	elif era_agua:
		_reconstruir_agua_celulas([celula_fantasma])
	_cleanup_ghost()


# ---------- fantasma ----------

func _update_ghost() -> void:
	if _ghost == null or _nino == null:
		return
	# 2 células à frente do Nino (2,8 na cabana, que é larga),
	# alinhado à grelha.
	var yaw: float = _nino.rotation.y
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var dist := GHOST_DIST
	if _kind == "abrigo":
		dist = GHOST_DIST_SHELTER
	elif _kind == "tenda":
		dist = GHOST_DIST_TENT
	elif _kind == "caverna":
		dist = GHOST_DIST_CAVE
	elif _kind == "mesa":
		dist = GHOST_DIST_MESA
	elif _kind == "arvore":
		dist = GHOST_DIST_ARVORE
	elif _kind == "poco":
		dist = GHOST_DIST_POCO
	elif ArvoresNovas.eh_arvore_nova(_kind):
		dist = GHOST_DIST_ARVORES_NOVAS
	elif CasasTelhado.eh_casa(_kind):
		dist = GHOST_DIST_CASA
	var target := _nino.position + fwd * dist
	var cell := Vector2i(int(round(target.x)), int(round(target.z)))
	_ghost_cell = cell
	# CORREÇÃO DO BUG DO FANTASMA DA CAMA: o fantasma da cama era
	# colocado a y=0, mas as peças da cama são construídas a
	# y≈0,11-0,29 a contar que o pai está a y=1,0 (como a cama
	# sólida, que nasce com add_bed_at a y=1,0). A y=0 o fantasma
	# ficava enterrado dentro do chão (topo y=1,0) e nunca se via.
	# O abrigo e a fogueira têm peças a y≥1,14, por isso apareciam.
	# Agora o fantasma da cama fica a y=1,0, como a cama sólida.
	# Cama a entrar na pegada da Tenda/Caverna: roda
	# sozinha para o encaixe ao comprido (90 graus); sair
	# nao desfaz a rotacao.
	if _kind == "cama":
		var pre := _resolve_placement(cell, _kind, _rotation_deg)
		var dentro: Node3D = pre.get("inside")
		if dentro != null and dentro != _ghost_inside_shelter:
			for s in get_shelter_infos():
				var off := int(_shelter_spec(
						String(s.get("kind", "abrigo")))["bed_rot_offset"])
				if s["node"] == dentro and off != 0:
					_rotation_deg = (int(s.get("rot", 0)) + off) % 360
	var resolved := _resolve_placement(cell, _kind, _rotation_deg)
	_ghost_pos = resolved["pos"]
	_ghost_inside_shelter = resolved.get("inside")
	_ghost_adopt_bed = resolved.get("adopt")
	var ghost_y := _bed_y(_ghost_pos) if _kind == "cama" \
		else _body_y(_kind, _ghost_pos)
	_ghost.position = Vector3(_ghost_pos.x, ghost_y, _ghost_pos.y)
	# A rotação aplica-se ao fantasma inteiro (visuais) — a versão
	# sólida e as colisões rodam da mesma forma ao Confirmar.
	_ghost.rotation.y = deg_to_rad(_rotation_deg)
	var valid := _validate(cell, _kind, _rotation_deg, resolved)
	# Cor SEMPRE da validacao atual (bug 2026-12-17): o
	# material nascia verde e _ghost_valid nascia false;
	# se a primeira validacao ja fosse invalida, valid ==
	# _ghost_valid e a cor nunca mudava para vermelho —
	# fantasma verde com o Confirmar desativado.
	_ghost_valid = valid
	_set_ghost_tint(valid)
	if BlocoAgua.eh_bloco_agua(_kind):
		# Fantasma ciente de vizinhos: a malha omite as
		# faces encostadas e os vizinhos solidos omitem
		# a face virada para o fantasma (massa final,
		# sem parede interna de aquario). So reconstroi
		# quando celula/rotacao/vizinhanca mudam.
		var celula_antes := _agua_fantasma_cell
		var estava_ativo := _agua_fantasma_ativo
		_agua_fantasma_ativo = true
		_agua_fantasma_cell = cell
		_agua_fantasma_y = ghost_y
		var vizinhos := _agua_vizinhos_locais(cell, ghost_y,
				_rotation_deg)
		var assinatura := "%s|%d,%d|%d|%d" % [_kind,
				cell.x, cell.y, _rotation_deg,
				BlocoAgua.mascara(vizinhos)]
		if assinatura != _ghost_agua_assinatura \
				and not _ghost_agua_refs.is_empty():
			_ghost_agua_assinatura = assinatura
			BlocoAgua.reconstruir(_ghost_agua_refs,
					BlocoAgua.variante_do_kind(_kind),
					vizinhos, _semente_agua(cell))
		if not estava_ativo or celula_antes != cell:
			_reconstruir_agua_celulas(
					[celula_antes, cell] if estava_ativo
					else [cell])
	_sincronizar_aviso(valid)
	_confirm_btn.disabled = not valid
	if _hint_rot != _rotation_deg \
			or _hint_valid != (1 if valid else 0):
		_update_hint()


func _input(event: InputEvent) -> void:
	# Toque fora do menu e do botão de interação fecha as
	# opções (toque real e rato). Tocar no botão alterna
	# pela ação "interagir" em _unhandled_input; tocar nas
	# opções é dentro do retângulo do menu e não fecha.
	if not _menu_aberto:
		return
	var pos := Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch \
			and (event as InputEventScreenTouch).pressed:
		pos = (event as InputEventScreenTouch).position
	elif event is InputEventScreenDrag:
		pos = (event as InputEventScreenDrag).position
	elif event is InputEventMouseButton \
			and (event as InputEventMouseButton).pressed:
		pos = (event as InputEventMouseButton).position
	if pos.x < 0.0:
		return
	if _menu_opcoes != null \
			and _menu_opcoes.get_global_rect().has_point(pos):
		return
	if _botao_interagir != null \
			and _botao_interagir.get_global_rect().has_point(pos):
		return
	fechar_opcoes_construcao()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if not _placing:
		# Botão de interação com contexto de construção:
		# abre/fecha Mover/Remover dentro do botão. Só
		# quando a construção é o alvo válido mais perto
		# (a arbitragem vive em resources.gd).
		if event.is_action_pressed("interagir") \
				and _resources != null \
				and _resources.has_method(
					"contexto_interacao_atual"):
			var contexto: Dictionary = _resources.call(
				"contexto_interacao_atual")
			if String(contexto.get("origem", "")) \
					== "construcao":
				_alternar_opcoes_construcao()
		return
	# Um só caminho: a ação do InputMap — o toque no botão
	# circular simula-a e o teclado dispara-a.
	if event.is_action_pressed("confirmar"):
		confirm_placement()
	elif event.is_action_pressed("rotacionar"):
		rotate_ghost()
	elif event.is_action_pressed("cancelar"):
		cancel_placement()


func _process(delta: float) -> void:
	_time += delta
	# Construção pendente: surge a meio da animação de colocar.
	if _pending_active:
		_pending_t -= delta
		if _pending_t <= 0.0:
			_execute_pending()
	# Serie de muros: reabrir o fantasma quando a animacao
	# de colocar termina, se ainda houver materiais.
	if _continuar_kind != "" and not _placing \
			and not _pending_active:
		if not can_build(_continuar_kind) or (_main != null \
				and _main.has_method("is_inventory_open") \
				and _main.is_inventory_open()):
			_continuar_kind = ""
		elif _nino == null or not _nino.is_busy():
			var kind_c := _continuar_kind
			var rot_c := _continuar_rot
			_continuar_kind = ""
			start_build(kind_c, rot_c, true)
	if _placing:
		_update_ghost()
	elif _menu_aberto:
		# Menu aberto só enquanto a mesma construção continua
		# perto e acionável: afastar, abrir Mochila ou outro
		# alvo vencer o contexto fecha as opções.
		var entry := _nearest_movable()
		var bloqueado: bool = _resources == null \
			or _resources.is_crafting_open() \
			or (_main != null \
				and _main.has_method("is_inventory_open") \
				and _main.is_inventory_open())
		var contexto: Dictionary = _resources.call(
			"contexto_interacao_atual") \
			if _resources != null and _resources.has_method(
				"contexto_interacao_atual") else {}
		if bloqueado or entry.is_empty() \
				or entry.get("node") != _menu_entry.get("node") \
				or String(contexto.get("origem", "")) \
					!= "construcao":
			fechar_opcoes_construcao()
	# Fogueiras colocadas: luz principal à noite, como a original
	# (0.9 de dia / 2.4 à noite), com tremeluzir; chamas a dançar.
	var nf := 0.0
	if _day_night != null:
		nf = _day_night.get_night_factor()
	# Blocos de terreno: rim azul da noite segue o ciclo
	# (materiais partilhados; so quando ha bloco/fantasma).
	if BlocoGrama.eh_bloco_grama(_kind) \
			or get_placed_grama_count() > 0:
		BlocoGrama.material().set_shader_parameter(
			"rim_noite", nf)
	if BlocoAreia.eh_bloco_areia(_kind) \
			or get_placed_areia_count() > 0:
		BlocoAreia.definir_rim_noite(nf)
	if BlocoPedra.eh_bloco_pedra(_kind) \
			or get_placed_pedra_count() > 0:
		BlocoPedra.definir_rim_noite(nf)
	if BlocoAgua.eh_bloco_agua(_kind) \
			or get_placed_agua_count() > 0:
		BlocoAgua.definir_rim_noite(nf)
	if ArvoresNovas.eh_arvore_nova(_kind) \
			or get_placed_arvores_count() > 0:
		ArvoresNovas.definir_rim_noite(nf)
	if Muros.eh_muro(_kind) or get_placed_muros_count() > 0:
		Muros.definir_rim_noite(nf)
	if CasasTelhado.eh_casa(_kind) or get_placed_casas_count() > 0:
		CasasTelhado.definir_rim_noite(nf)
	# Portoes: folha roda para o alvo em ~0,7 s (suave no
	# angulo, ver Muros.definir_abertura).
	for p in _placed:
		if not Muros.eh_portao(String(p["kind"])):
			continue
		var refs_g: Dictionary = p.get("refs", {})
		var abertura := float(refs_g.get("abertura", 0.0))
		var alvo := float(refs_g.get("alvo", 0.0))
		if absf(alvo - abertura) > 0.001:
			Muros.definir_abertura(refs_g, move_toward(
				abertura, alvo, delta / 0.7))
	# Mesa de Trabalho: gaveta abre com o Nino perto
	# (uso), manivela gira enquanto abre/fecha e a bolsa
	# oscila de leve sempre. Arvore: vento na copa e nas
	# lanternas; luz ambar forte a noite, tenue de dia.
	for p in _placed:
		var pkind := String(p["kind"])
		if pkind != "mesa" and pkind != "arvore" and pkind != "poco":
			continue
		var pbody: Node3D = p["body"]
		var refs: Dictionary = p.get("refs", {})
		var fase := float(p.get("phase", 0.0))
		if pbody == null or refs.is_empty() or not pbody.visible:
			continue
		if pkind == "mesa":
			var perto := _nino != null and Vector2(
					_nino.position.x - pbody.position.x,
					_nino.position.z - pbody.position.z).length() \
					<= MESA_RAIO_USO
			var alvo := 1.0 if perto else 0.0
			var abertura := move_toward(
					float(refs.get("abertura", 0.0)), alvo,
					delta * 1.4)
			refs["abertura"] = abertura
			var gaveta: Node3D = refs.get("gaveta")
			if gaveta != null:
				gaveta.position.z = float(refs.get("gaveta_z", 0.0)) \
						+ abertura * 0.55
			var manivela: Node3D = refs.get("manivela")
			if manivela != null and absf(alvo - abertura) > 0.001:
				manivela.rotation.z += delta * 5.0
			var bolsa: Node3D = refs.get("bolsa")
			if bolsa != null:
				bolsa.rotation.x = sin(_time * 1.7 + fase) * 0.06
				bolsa.rotation.z = sin(_time * 1.3 + fase) * 0.04
		elif pkind == "poco":
			var modelo: Node = refs.get("modelo")
			if modelo != null and bool(refs.get("animando", false)):
				# 2,6 s: desce (0-1,1), enche na agua
				# (1,1-1,5), sobe (1,5-2,6).
				var t := float(refs.get("t", 0.0)) + delta
				refs["t"] = t
				var fase_p := 0.0
				if t < 1.1:
					fase_p = t / 1.1
				elif t < 1.5:
					fase_p = 1.0
					if not bool(refs.get("som_agua", false)):
						refs["som_agua"] = true
						modelo.call("set_cheio", true)
						if _resources != null:
							_resources.play_sound("agua")
				elif t < 2.6:
					fase_p = 1.0 - (t - 1.5) / 1.1
				else:
					fase_p = 0.0
					refs["animando"] = false
					if _resources != null:
						_resources.play_sound("madeira")
						_resources.show_toast(
							"Balde cheio de água!")
				modelo.call("set_fase",
					smoothstep(0.0, 1.0, clampf(fase_p, 0.0, 1.0)))
		else:
			var copa: Node3D = refs.get("copa")
			if copa != null:
				copa.rotation.z = sin(_time * 0.9 + fase) * 0.013
				copa.rotation.x = sin(_time * 0.7 + fase) * 0.009
			var lesq: Node3D = refs.get("lanterna_esq")
			if lesq != null:
				lesq.rotation.z = sin(_time * 1.6 + fase) * 0.10
				lesq.rotation.x = sin(_time * 1.25 + fase) * 0.05
			var ldir: Node3D = refs.get("lanterna_dir")
			if ldir != null:
				ldir.rotation.z = sin(_time * 1.6 + fase + 2.1) * 0.12
				ldir.rotation.x = sin(_time * 1.35 + fase) * 0.06
			var luz_esq: OmniLight3D = refs.get("luz_esq")
			if luz_esq != null:
				luz_esq.light_energy = lerpf(0.35, 2.6, nf) \
						+ sin(_time * 7.0 + fase) * 0.08 * nf
			var luz_dir: OmniLight3D = refs.get("luz_dir")
			if luz_dir != null:
				luz_dir.light_energy = lerpf(0.35, 2.2, nf) \
						+ sin(_time * 6.3 + fase) * 0.08 * nf
	for p in _placed:
		if String(p["kind"]) != "fogueira":
			continue
		var light: OmniLight3D = p["light"]
		if light != null:
			# Mesmo tremeluzir suave da fogueira original (grupo 3).
			var nivel := 0
			if _resources != null and _resources.has_method("get_fire_level"):
				nivel = int(_resources.get_fire_level())
			light.light_energy = lerpf(0.9, 2.4, nf) + 0.6 * float(nivel) + sin(_time * 11.0) * 0.12 + sin(_time * 23.0) * 0.08 + sin(_time * 5.3) * 0.06
			light.omni_range = lerpf(5.5, 9.5, nf) + 1.0 * float(nivel)
	var nivel_chama := 0
	if _resources != null and _resources.has_method("get_fire_level"):
		nivel_chama = int(_resources.get_fire_level())
	var escala_nivel := 1.0 + 0.16 * float(nivel_chama)
	for f in _placed_flames:
		var flame: MeshInstance3D = f["node"]
		var s: float = (1.0 + sin(_time * 9.0 + float(f["phase"])) * 0.10 + sin(_time * 17.0 + float(f["phase"]) * 2.0) * 0.05) * escala_nivel
		flame.scale = Vector3(s, (1.0 + (s / escala_nivel - 1.0) * 1.6) * escala_nivel, s)
