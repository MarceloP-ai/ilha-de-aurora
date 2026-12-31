extends Node3D
## Floresta 72x72 m — ZONA SEPARADA integrada ao LUME base
## (Fase 1, ordem expressa do Marcelo 2026-12-30: integrar
## tudo; esta fase e so a floresta). Sai-se pelo portao sul do
## vilarejo (bolsao do lobo, placa "Floresta", gatilho z>=34)
## via tela de loading e volta-se pelo portal sul da floresta
## (botao/tecla E na entrada) tambem via loading. Sem
## objetivos/missoes/marcadores (decisao do Marcelo).
##
## Origem: previa isolada mapa-floresta-dungeons (covil da
## alcateia de 5 NW, acampamento de 3 bandidos NE, 2 grupos
## de cervos com variantes, furtivo/agachar, combate completo,
## 17 nos de rochas/veios coletaveis com picareta, encosta +
## portal da mina na borda norte). Adaptacoes da integracao:
## - Nino REAL de producao (scenes/nino.tscn, escala 1.3,
##   set_crouch/play_swing/move_direction) em vez do campones
##   de referencia; HUD real (joystick toque + botoes
##   Atacar/Esquiva/Arco/Agachar/Bloquear/Picareta/Voltar,
##   vida/energia/moedas/relogio), teclas espelhadas do
##   vilarejo (Espaco/J, Shift/K, F/L, U, Q segurar, C, E).
## - Dano pelo item equipado do kit (espada 34, machado 44,
##   clava 26, machadinha 22, picareta 18, pa 16, flecha 40;
##   treino 34), escudo do kit bloqueia -70% frontal com
##   custo de energia (mesma regra do vilarejo/lobo do portao).
## - Economia coerente, sem inventar: bau do acampamento
##   60 moedas (previa placeholder era 150; kit custa 45-120),
##   carne/couro/pedra/carvao/cobre/ferro vao p/ o inventario
##   real (Mochila), XP placeholder REMOVIDO (sem sistema de
##   XP de combate no base), picareta exige kit_picareta real.
## - Save v4 compativel via EstadoZona (campos opcionais,
##   save antigo carrega): vida/energia/moedas/inventario/
##   equipado/hora/dia atravessam; rochas esgotadas renascem
##   no dia seguinte, acampamento/alcateia idem.
## - Portal da mina ABERTO (Fase 2): E/botao no vao ou
##   andando ate ao fundo do tunel -> loading -> mina
##   36x36; retorno renasce em frente ao portal.
## - Skybox/luz coerentes com o vilarejo: mesmo shader
##   skybox_vilarejo + paleta do ciclo, hora continua do
##   relogio do jogo (nao mais dia/noite binario da previa;
##   _noite/_luz_periodo seguem p/ auditoria/capturas).
## - Lobo do portao sul permanece no vilarejo como encontro
##   inicial; alcateia de 5 no covil (mesmo GLB, ver
##   estado_zona.gd). Assets em modelos/floresta/*.b64.txt
##   (padrao do projeto, include_filter *.b64.txt); o GLB do
##   lobo e o ja existente em modelos/.
## - Performance: MultiMesh/fusao por setor 3x3 da previa +
##   culling por distancia dos setores (52 m, como vilarejo).
## VM/Xvfb nao e S24. Auditoria: --floresta (capturas em
## capturas/floresta-*.png, relatorio no stdout).

const FontesLume := preload("res://ui/fontes_lume.gd")
const CorvoPet := preload("res://scripts/corvo_pet.gd")  # corvo pet (2026-12-30)
const Ovelhas := preload("res://scripts/ovelhas.gd")  # ovelhas (2026-12-30)
const HudEnxuto := preload("res://ui/hud_enxuto.gd")  # HUD enxuto (2026-12-30)
const BannerZona := preload("res://ui/banner_zona.gd")  # banner nome zona (2026-12-30)
const IconesHud := preload("res://ui/icones_hud_dados.gd")
const Visuais := preload("res://scripts/visuais_aproveitaveis.gd")  # 1+2+3+5 (2026-12-31)

signal etapa_carregamento(fracao: float, texto: String)
signal carregamento_concluido

const COVIL_JSON := "{\"posicoes\": [{\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, -6], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, -4], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, -2], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, 0], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, 2], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, 4], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-6, -0.26, 6], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, -6], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, -4], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, -2], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, 0], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [-4, -0.26, 2], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, 4], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-4, -0.26, 6], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, -6], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, -4], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [-2, -0.26, -2], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, 0], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, 2], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, 4], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, 6], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, -6], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, -4], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, -2], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [0, -0.26, 0], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, 2], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, 4], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, 6], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, -6], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, -4], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, -2], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, 0], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [2, -0.26, 2], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, 4], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, 6], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, -6], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, -4], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, -2], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, 0], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, 2], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [4, -0.26, 4], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [4, -0.26, 6], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, -6], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, -4], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, -2], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, 0], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, 2], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, 4], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [6, -0.26, 6], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [-2, -0.26, 8], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [0, -0.26, 8], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [2, -0.26, 8], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [-2, -0.26, 10], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [0, -0.26, 10], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_pedra_musgo\", \"pos\": [2, -0.26, 10], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [-2, -0.26, 12], \"rot_y\": 90, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [0, -0.26, 12], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [2, -0.26, 12], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [-2, -0.26, 14], \"rot_y\": 180, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [0, -0.26, 14], \"rot_y\": 270, \"colisao\": null}, {\"peca\": \"piso_terra_cascalho\", \"pos\": [2, -0.26, 14], \"rot_y\": 0, \"colisao\": null}, {\"peca\": \"parede_canto_externo\", \"pos\": [-6, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-4, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-2, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [0, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [2, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [4, 0, -6], \"rot_y\": 0, \"colisao\": \"parede\"}, {\"peca\": \"parede_canto_externo\", \"pos\": [6, 0, -6], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-6, 0, -4], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_quebrada_raizes\", \"pos\": [6, 0, -4], \"rot_y\": -90, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-6, 0, -2], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_quebrada_raizes\", \"pos\": [6, 0, -2], \"rot_y\": -90, \"colisao\": \"parede\"}, {\"peca\": \"parede_quebrada_raizes\", \"pos\": [-6, 0, 0], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [6, 0, 0], \"rot_y\": -90, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-6, 0, 2], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_quebrada_raizes\", \"pos\": [6, 0, 2], \"rot_y\": -90, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-6, 0, 4], \"rot_y\": 90, \"colisao\": \"parede\"}, {\"peca\": \"parede_quebrada_raizes\", \"pos\": [6, 0, 4], \"rot_y\": -90, \"colisao\": \"parede\"}, {\"peca\": \"parede_canto_externo\", \"pos\": [-6, 0, 6], \"rot_y\": 270, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [-4, 0, 6], \"rot_y\": 180, \"colisao\": \"parede\"}, {\"peca\": \"parede_reta\", \"pos\": [4, 0, 6], \"rot_y\": 180, \"colisao\": \"parede\"}, {\"peca\": \"parede_canto_externo\", \"pos\": [6, 0, 6], \"rot_y\": 180, \"colisao\": \"parede\"}, {\"peca\": \"plato_baixo_1m\", \"pos\": [-4, 0, -4], \"rot_y\": 0, \"colisao\": \"plato\"}, {\"peca\": \"plato_baixo_1m\", \"pos\": [-2, 0, -4], \"rot_y\": 0, \"colisao\": \"plato\"}, {\"peca\": \"plato_baixo_1m\", \"pos\": [0, 0, -4], \"rot_y\": 0, \"colisao\": \"plato\"}, {\"peca\": \"plato_baixo_1m\", \"pos\": [2, 0, -4], \"rot_y\": 0, \"colisao\": \"plato\"}, {\"peca\": \"plato_baixo_1m\", \"pos\": [4, 0, -4], \"rot_y\": 0, \"colisao\": \"plato\"}, {\"peca\": \"rampa_escada_1m\", \"pos\": [-4, 0, -2], \"rot_y\": 0, \"colisao\": \"rampa\"}, {\"peca\": \"rampa_escada_1m\", \"pos\": [-2, 0, -2], \"rot_y\": 0, \"colisao\": \"rampa\"}, {\"peca\": \"rampa_escada_1m\", \"pos\": [2, 0, -2], \"rot_y\": 0, \"colisao\": \"rampa\"}, {\"peca\": \"rampa_escada_1m\", \"pos\": [4, 0, -2], \"rot_y\": 0, \"colisao\": \"rampa\"}, {\"peca\": \"mureta_baixa\", \"pos\": [0, 1.0, -3.1], \"rot_y\": 0, \"colisao\": \"mureta\"}, {\"peca\": \"portal_floresta\", \"pos\": [0, 0, 14], \"rot_y\": 0, \"colisao\": \"portal\"}, {\"peca\": \"braseiro_pedra\", \"pos\": [-4, 0, 4], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"braseiro_pedra\", \"pos\": [4, 0, 4], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"braseiro_pedra\", \"pos\": [-4, 1.0, -4], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"braseiro_pedra\", \"pos\": [4, 1.0, -4], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"tocha_madeira\", \"pos\": [-2.35, 0, 12], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"tocha_madeira\", \"pos\": [2.35, 0, 12], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"tocha_madeira\", \"pos\": [-2.35, 0, 8], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"tocha_madeira\", \"pos\": [2.35, 0, 8], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"tronco_caido\", \"pos\": [-4, 0, 0], \"rot_y\": 90, \"colisao\": \"prop\"}, {\"peca\": \"rochas_cogumelos\", \"pos\": [4, 0, 0], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"rochas_cogumelos\", \"pos\": [-4, -0.26, 10], \"rot_y\": 0, \"colisao\": \"prop\"}, {\"peca\": \"rochas_cogumelos\", \"pos\": [4, -0.26, 10], \"rot_y\": 0, \"colisao\": \"prop\"}]}"
const COVIL := Vector3(-19, 0, -18)       # centro arena 14x14 m
const ACAMP := Vector3(19, 0, -18)        # centro palicada r=8,2 m
const ENTRADA := Vector3(0, 0, 34.5)      # portal sul (retorno)
const TRILHAS := [
	[Vector2(0, 36), Vector2(0, 28), Vector2(0.8, 20), Vector2(0, 12),
		Vector2(0, 8)],
	[Vector2(0, 8), Vector2(-6, 4), Vector2(-12, 0), Vector2(-16, -2),
		Vector2(-19, -3.2)],
	[Vector2(0, 8), Vector2(6, 4), Vector2(12, 0), Vector2(16, -4),
		Vector2(19, -8.6)],
	[Vector2(0.8, 20), Vector2(8, 18), Vector2(14, 20)],
	[Vector2(-6, 4), Vector2(-10, 8), Vector2(-13, 11)],
]
const LARGURAS := [3.6, 3.2, 3.2, 2.2, 2.2]
# ramal norte bifurcacao -> portal da mina (fora de TRILHAS p/ nao
# deslocar o fluxo RNG do layout aprovado; limpeza do corredor e
# deterministica em _mina_conflito, preservando o stream)
const TRILHA_MINA := [Vector2(0, 8), Vector2(-0.8, -2),
	Vector2(0.7, -11), Vector2(-0.6, -19), Vector2(0, -26.4)]
const MINA_PORTAL := Vector3(0, 0, -29)  # origem da peca (frente z=-28)
const CLAREIRAS := [  # [x, z, raio]
	[0.0, 33.0, 6.0], [0.0, 8.0, 5.5], [-19.0, -7.0, 8.0],
	[19.0, -18.0, 11.0], [15.0, 20.0, 5.0], [-13.0, 11.0, 5.0],
]
const PECAS_ATLAS_DUNGEON := ["braseiro_pedra", "mureta_baixa",
	"parede_canto_externo", "parede_canto_interno",
	"parede_quebrada_raizes", "parede_reta", "piso_pedra_musgo",
	"piso_terra_cascalho", "plato_baixo_1m", "portal_floresta",
	"rampa_escada_1m", "rochas_cogumelos", "tocha_madeira",
	"tronco_caido"]
# auditoria de texturas: tile de pedra clara do atlas floresta
# estourava p/ branco sob o sol (pedra/soleira liam caixa branca,
# fora da paleta das rochas da dungeon) -> cor de instancia contida
const COR_PEDRA := Color(0.62, 0.7, 0.64)
const COR_SOLEIRA := Color(0.7, 0.74, 0.76)
const ROTA_LOBO := [
	Vector3(-19, 0, -0.5), Vector3(-16.5, 0, -6), Vector3(-19, 0, -13),
	Vector3(-17, 1, -22), Vector3(-21, 1, -22), Vector3(-21, 0, -14),
	Vector3(-22.5, 0, -7),
]

var cam: Camera3D
var visuais: Node3D = null
var sol: DirectionalLight3D
var rim: DirectionalLight3D
var fill: DirectionalLight3D
var ambiente: WorldEnvironment
var fogo_luz: OmniLight3D
var lobo: Node3D  # alfa (compatibilidade capturas/fluxo)
var alcateia: Array = []  # {no,nome,papel,escala,cor,emissao,clip,alvo}
var referencia: Node3D    # campones (ponto do Nino na simulacao)
var corvo_pet: Node3D  # pet conquistado: segue o Nino (corvo_pet.gd)
var ovelhas: Node3D  # rebanho selvagem + seguindo (ovelhas.gd)
var _ovelhas_auditando := false
var cervos: Array = []    # {no,grupo,papel,escala,clip,offset}
var grupos_cervos: Array = []  # {nome,casa,estado,tempo,centro,dir_fuga}
var cervos_log: Array = []
var cervos_tempo := 0.0
var alc_estado := "patrulha"
var alc_tempo := 0.0
var alc_estado_t := 0.0
var alc_centro_alvo := 0
var alc_pausa := 0.0
var alc_log: Array = []
var alc_min_dist := 999.0
var alc_max_simultaneas := 0
var alc_investindo := -1
var alc_fila_investida: Array = []
var alc_fase_investida := ""
var alc_detectou := -1
var alc_ferido := 3  # flanco_esq recua primeiro na dispersao
var alc_auditando := false
var relatorio := {}
var malhas := {}
var mm_registro := {}       # "peca|setor" -> {tr:[], cores:[], sombra}
var contagem := {}          # peca -> instancias
var colisores: Array = []   # {pos,tam,rot,rot_x,bloqueia}
var corpo_colisoes: StaticBody3D
var copas_mats: Array = []  # materiais das copas fundidas/setor
var fogo_mats: Array = []  # materiais fogo (emissivo por periodo)
var mat_fundida_transp: BaseMaterial3D  # AO/clareiras/feixes (item 3)
var feixes_luz := 0  # feixes entre copas fundidos (0 draws)
var luzes_covil: Array = [] # OmniLights dos braseiros/tochas do covil
var materiais_lobo: Array = []  # {mat, base}: emissivo olhos/alcateia
var tons_copa := {"claro": 0, "escuro": 0}
var margem_trilha := {}     # instancias de margem por peca
# malha fundida do refinamento: superficie 0 opaca (base/borda/
# clareiras/raizes/rampa) + superficie 1 transparente (AO/musgo),
# vertex color, 2 draws no total substituindo base estratificada
# (4 caixas) + discos de clareira (6 cilindros).
var fund_verts := PackedVector3Array()
var fund_normais := PackedVector3Array()
var fund_cores := PackedColorArray()
var fund_indices := PackedInt32Array()
var ao_verts := PackedVector3Array()
var ao_normais := PackedVector3Array()
var ao_cores := PackedColorArray()
var ao_indices := PackedInt32Array()
# borda lateral do diorama: malha propria (1 draw) p/ material sem
# receber sombra (manchas das copas fora do corte) e gradiente
# vertical uniforme nas 4 faces (sem darkening por face = sem
# emenda de vertex color nos cantos). Draw compensado fundindo as
# 5 trilhas numa malha so (antes 5 draws).
var borda_verts := PackedVector3Array()
var borda_normais := PackedVector3Array()
var borda_cores := PackedColorArray()
var borda_indices := PackedInt32Array()
var ao_contagem := {"arvores": 0, "palicada_segmentos_ao": 0,
	"muralha_pecas": 0}
var grupos_copa := [0, 0, 0]  # 3 grupos altura/tom (229 arvores)
# modo furtivo (agachar) da referencia/campones
const FURTIVO_VEL := {"normal": 3.4, "correndo": 5.4,
	"agachado": 1.36}  # agachado = 40% da velocidade normal
const FURTIVO_RUIDO := {"normal": 11.0, "correndo": 14.0,
	"agachado": 4.0}  # raio de ruido (m) por modo
var ref_modo := "normal"  # normal | correndo | agachado
var ref_fase := 0.0       # fase da pose agachada (passos curtos)
var ref_clip := ""
var ref_ap: AnimationPlayer
var ref_nos := {}         # nome -> Node3D (pivos do campones)
var ref_base := {}        # nome -> [posicao, rotacao_deg]
var bandidos: Array = []  # {no,nome,rot_base,estado}
var furtivo_log: Array = []
var hud_furtivo: CanvasLayer
var hud_botao: Button
var hud_estado: PanelContainer
# combate da previa (ver secao _criar_combate)
var combate_ativo := false
var combate_tempo := 0.0
var combate_log: Array = []
var jogador := {}
var acamp_estado := "HOSTIL"
var hud_combate: CanvasLayer
var hud_vida_fill: ColorRect
var hud_energia_fill: ColorRect
var hud_vida_rotulo: Label
var hud_info_rotulo: Label
var hud_banner: PanelContainer
var hud_banner_rotulo: Label
var hud_flash: ColorRect
var banner_t := 0.0
var projeteis: Array = []
var popups: Array = []
var alvo_vida_3d: Label3D
var alvo_vida_t := 0.0
# rochas minerais comuns (ver secao _montar_rochas)
var rochas: Array = []      # {id,tipo,peca,pos,rot,esc,cor,estado,
							#  golpes,respawn_t,setor,local}
var rochas_log: Array = []
var rochas_fundidas := {}   # "setor|estado" -> MeshInstance3D
var rochas_mat: BaseMaterial3D
var rochas_desenhos := 0    # malhas fundidas intactas (draws)
var rocha_flash_id := -1
var rocha_flash_t := 0.0
var malhas_multi := {}      # peca -> [Mesh] (todas as superficies)
# encosta/portal da mina (ver secao _montar_mina)
var mina_instancias: Array = []  # {peca,pos,rot,emissivo}
var mina_desenhos := 0      # malhas fundidas da mina (draws)
var mina_tris := 0
var mina_luzes: Array = []  # 2 omni das lanternas (maximo)
var mina_mat_sem_emissivo: BaseMaterial3D
var mina_mat_emissivo: BaseMaterial3D
var mina_removidos := {"arvores": 0, "props": 0, "solo": 0,
	"degraus": 0}  # limpos do macico/corredor (stream RNG intacto)
var noite := false
var patrulha_ativa := true
var lobo_alvo := 0
var lobo_pausa := 0.0
var rng := RandomNumberGenerator.new()
var tris_cena_extra := 0
# Integracao Fase 1: relogio continuo, HUD real, culling.
var ciclo_hora := 9.0
var ciclo_dia := 1
var _ceu_mat: ShaderMaterial
var _ceu_paleta := {}
var _setores_nos: Array = []  # {no, centro} culling 58 m
var _culling_t := 0.0
var _autosave_t := 0.0
var _joystick := Vector2.ZERO
var _joystick_ativo := false
var _joystick_indice := -1
var _bloqueando := false
var _hud_real: CanvasLayer
var _rotulo_moedas: Label
var _rotulo_relogio: Label
var _botao_voltar: Button
var _botao_mina: Button
var hud_enxuto: Control
var banner_zona: Control  # banner de nome da zona/local
var _b_atacar: Button
var _b_esquiva: Button
var _b_arco: Button
var _b_picareta: Button
var _b_bloquear: Button
var _b_tosquiar: Button
var _saindo := false
const DANO_ITEM := {"kit_espada": 34.0, "kit_machado": 44.0,
	"kit_clava": 26.0, "kit_machadinha": 22.0,
	"kit_picareta": 18.0, "kit_picareta_lendaria": 36.0,
	"kit_pa": 16.0, "kit_arco": 34.0}    # chao/base/trilhas/disc os (malhas da cena)


var _ez_cache: Node = null


func _ez() -> Node:
	# Autoload EstadoZona sem depender do identificador global
	# (auditorias --script nao carregam autoloads: fallback com
	# instancia padrao, sem estado de sessao).
	if _ez_cache != null:
		return _ez_cache
	if is_inside_tree():
		_ez_cache = get_node_or_null("/root/EstadoZona")
	if _ez_cache == null:
		_ez_cache = preload("res://scripts/estado_zona.gd").new()
	return _ez_cache


func _audio() -> Node:
	# Autoload AudioLume (Fase 4) sem identificador global.
	return get_node_or_null("/root/AudioLume")


func _som(nome: String) -> void:
	var audio := _audio()
	if audio != null:
		audio.tocar(nome)


func _som_arma(sufixo: String) -> String:
	var id := String(_ez().item_equipado)
	return ("machado_" if id in ["kit_machado",
		"kit_machadinha"] else "espada_") + sufixo


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 20261228
	_ez().carregar_do_save()
	ciclo_hora = _ez().ciclo_hora
	ciclo_dia = _ez().ciclo_dia
	etapa_carregamento.emit(0.35, "A entrar na floresta...")
	await get_tree().process_frame
	_montar()
	if _ez().retorno_mina:
		# Volta da mina: em frente ao portal, virado p/ sul.
		_ez().retorno_mina = false
		referencia.position = Vector3(0, 0, -25.0)
		referencia.rotation_degrees.y = 0.0
	_aplicar_estado_persistente()
	visuais = Visuais.new()
	add_child(visuais)
	visuais.configurar("floresta", referencia)
	_corvo_pet_criar()
	_ovelhas_criar()
	_criar_hud_real()
	_aplicar_hora_visual()
	var audio := _audio()
	if audio != null:
		audio.definir_zona("floresta", ciclo_hora)
	combate_ativo = true
	hud_furtivo.visible = true
	hud_combate.visible = true
	_hud_real.visible = true
	if OS.get_cmdline_user_args().is_empty():
		banner_zona.mostrar_zona("floresta", "Floresta")
	etapa_carregamento.emit(0.95, "A abrir a trilha...")
	carregamento_concluido.emit()
	print("FLORESTA montada em %d ms (VM, nao S24); WASD/joystick, Espaco atacar, Shift esquiva, F arco, U picareta, Q bloquear, C agachar, E voltar no portal" % (Time.get_ticks_msec() - t0))
	var args := OS.get_cmdline_user_args()
	if "--ovelhas" in args:
		patrulha_ativa = false
		await _auditoria_ovelhas()
	elif "--corvo-pet" in args:
		patrulha_ativa = false
		await _auditoria_corvo_pet()
	elif "--floresta" in args:
		patrulha_ativa = false
		await _auditoria_integracao()
		get_tree().quit(1 if int(relatorio.get("falhas", 0)) > 0 else 0)
	elif "--captura" in args:
		patrulha_ativa = false
		await _capturas_e_auditoria()
		print(JSON.stringify(relatorio))
		get_tree().quit()


# ------------------------------------------------------------- utilidades
func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


func _imagem_b64(nome: String) -> Image:
	var arq := FileAccess.open("res://modelos/floresta/" + nome
		+ ".png.b64.txt", FileAccess.READ)
	if arq == null:
		push_error("floresta: textura b64 nao encontrada " + nome)
		var vazia := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		vazia.fill(Color(0.4, 0.55, 0.35))
		return vazia
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		push_error("floresta: PNG b64 invalido " + nome)
		img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.4, 0.55, 0.35))
	return img


func _glb(nome: String) -> Node3D:
	# Assets b64 (padrao do projeto); lobo reusa o GLB ja
	# existente em modelos/ (md5 identico ao da previa).
	var caminho := "res://modelos/lobo_floresta.glb.b64.txt" \
		if nome == "lobo_floresta" else \
		"res://modelos/floresta/" + nome + ".glb.b64.txt"
	var arq := FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		push_error("floresta: b64 nao encontrado " + caminho)
		return Node3D.new()
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		push_error("GLB falhou " + nome)
		return Node3D.new()
	var cena := doc.generate_scene(state)
	_forcar_nearest(cena)
	return cena


func _forcar_nearest(raiz: Node) -> void:
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					(mat as BaseMaterial3D).texture_filter = \
						BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					(mat as BaseMaterial3D).transparency = \
						BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					(mat as BaseMaterial3D).alpha_scissor_threshold = 0.5


func _malha_de(nome: String) -> Mesh:
	if malhas.has(nome):
		return malhas[nome]
	var cena := _glb(nome)
	var pilha: Array = [cena]
	var achada: Mesh = null
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			achada = (n as MeshInstance3D).mesh
	malhas[nome] = achada
	return achada


func _tris_malha(mesh: Mesh) -> int:
	var tris := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays.size() > Mesh.ARRAY_INDEX \
				and arrays[Mesh.ARRAY_INDEX] != null:
			tris += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return tris


func _setor(pos: Vector3) -> int:
	var sx := clampi(int(floor((pos.x + 36.0) / 24.0)), 0, 2)
	var sz := clampi(int(floor((pos.z + 36.0) / 24.0)), 0, 2)
	return sx + 3 * sz


## Registra instancia em MultiMesh por (peca, setor). cor != branco
## ativa use_colors (copas/estandartes).
func _inst(peca: String, pos: Vector3, rot_y := 0.0, escala := 1.0,
		cor := Color.WHITE, sombra := true,
		escala_xyz := Vector3.ZERO) -> void:
	var esc := escala_xyz if escala_xyz != Vector3.ZERO \
		else Vector3.ONE * escala
	var chave := peca + "|" + str(_setor(pos))
	if not mm_registro.has(chave):
		mm_registro[chave] = {"peca": peca, "tr": [], "cores": [],
			"sombra": sombra, "com_cor": false}
	var reg: Dictionary = mm_registro[chave]
	if sombra:
		reg["sombra"] = true
	reg["tr"].append(Transform3D(
		Basis(Vector3.UP, deg_to_rad(rot_y)).scaled(esc), pos))
	reg["cores"].append(cor)
	if cor != Color.WHITE:
		reg["com_cor"] = true
	contagem[peca] = int(contagem.get(peca, 0)) + 1


func _colisor(pos: Vector3, tam: Vector3, rot_y := 0.0,
		bloqueia := true, rot_x := 0.0) -> void:
	colisores.append({"pos": pos, "tam": tam, "rot": rot_y,
		"rot_x": rot_x, "bloqueia": bloqueia})


func _personagem(peca: String, pos: Vector3, rot_y: float,
		escala: float, clip: String, tempo: float,
		emissivo := false) -> Node3D:
	var n := _glb(peca)
	if not emissivo:
		# emissivo exclusivo fogo/olhos do lobo: bandidos/campones
		# (fivela no tile da chama) com emissao desligada na cena
		var pilha: Array = [n]
		while not pilha.is_empty():
			var nd: Node = pilha.pop_back()
			for f in nd.get_children():
				pilha.append(f)
			if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
				var mi := nd as MeshInstance3D
				for si in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(si)
					if mat is BaseMaterial3D:
						var copia := (mat as BaseMaterial3D) \
							.duplicate() as BaseMaterial3D
						copia.emission_enabled = false
						mi.set_surface_override_material(si, copia)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * escala
	add_child(n)
	_animar(n, clip, tempo)
	contagem[peca] = int(contagem.get(peca, 0)) + 1
	return n


func _animar(raiz: Node, clip: String, tempo: float) -> bool:
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			var ap := n as AnimationPlayer
			if ap.has_animation(clip):
				ap.stop(true)
				ap.play(clip)
				ap.seek(tempo, true)
				ap.advance(0.0)
				ap.pause()
				return true
	return false


func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (a + ab * t)).length()


func _dist_trilha(p: Vector2) -> float:
	var d := 999.0
	for t in TRILHAS:
		for i in t.size() - 1:
			d = minf(d, _dist_segmento(p, t[i], t[i + 1]))
	return d


func _livre(p: Vector2, margem_trilha: float) -> bool:
	if absf(p.x) > 35.2 or p.y > 35.2 or p.y < -35.2:
		return false
	if _dist_trilha(p) < margem_trilha:
		return false
	# covil: retangulo arena+corredor com respiro
	if p.x > -28.5 and p.x < -9.5 and p.y > -27.5 and p.y < -1.0:
		return false
	if Vector2(p.x - ACAMP.x, p.y - ACAMP.z).length() < 11.6:
		return false
	for c in CLAREIRAS:
		if Vector2(p.x - c[0], p.y - c[1]).length() < c[2] * 0.82:
			return false
	if absf(p.x) < 3.6 and p.y > 29.0:
		return false
	return true


func _dist_ramal_mina(p: Vector2) -> float:
	var d := 999.0
	for i in TRILHA_MINA.size() - 1:
		d = minf(d, _dist_segmento(p, TRILHA_MINA[i],
			TRILHA_MINA[i + 1]))
	return d


## Conflito com macico/aproche da mina ou corredor do ramal norte.
## Usado na limpeza deterministica (apos consumir os sorteios RNG
## da instancia, p/ o layout aprovado nao deslocar): arvores
## margem 3,3 m do ramal, props 2,6, solo 1,9, degraus 2,4.
func _mina_conflito(p: Vector2, margem_ramal: float) -> bool:
	if p.y < -25.9 and p.y > -36.5:
		if p.y < -29.9 and absf(p.x) < 8.7:
			return true  # corpo do macico x-8..8, z-36..-30
		if p.y >= -29.9 and p.x > -6.7 and p.x < 8.7:
			return true  # frente/aproche (entalhe oeste x<-6,7 livre)
	if margem_ramal >= 3.0 and p.y < -20.5 and p.y > -28.0 \
			and absf(p.x) < 5.8:
		return true  # respiro do aproche (vao/trilho legiveis)
	for v in [Vector2(-9.6, -29.5), Vector2(9.6, -30.5),
			Vector2(-6.9, -25.2), Vector2(6.9, -25.4)]:
		if p.distance_to(v) < 2.1:
			return true  # ancoras dos veios da base
	return _dist_ramal_mina(p) < margem_ramal


# --------------------------------------------------------------- montagem
func _montar() -> void:
	ambiente = WorldEnvironment.new()
	var env := Environment.new()
	# Skybox coerente com o vilarejo: mesmo shader diorama,
	# paleta interpolada pelo relogio em _aplicar_hora_visual.
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = load(
		"res://shaders/skybox_vilarejo.gdshader")
	var ceu := Sky.new()
	ceu.sky_material = _ceu_mat
	ceu.radiance_size = Sky.RADIANCE_SIZE_64
	ceu.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 0.9)
	env.ambient_light_energy = 0.38
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = \
		Environment.REFLECTION_SOURCE_DISABLED
	# FILMIC como na previa aprovada (materiais da floresta
	# calibrados nele; AGX do vilarejo lavava/amarronzava).
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# glow contido: so emissivo acima do limiar floresce (fogueira/
	# tochas sem estourar; olhos do lobo sobem a noite, ver _noite)
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_strength = 0.85
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.92
	# nevoa de profundidade coerente (sem volumetrica): gameplay
	# dia 34/88 m, entardecer 32/84 m, noite 22/54 m; panoramica
	# da previa afasta p/ ler o mapa inteiro (documentado).
	env.fog_enabled = true
	env.fog_mode = 1
	env.fog_light_color = Color(0.66, 0.78, 0.82)
	env.fog_light_energy = 0.85
	env.fog_sun_scatter = 0.12
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 88.0
	env.fog_sky_affect = 0.3
	ambiente.environment = env
	add_child(ambiente)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_energy = 1.05
	sol.shadow_enabled = true
	# sombra ortogonal dimensionada pela camera (gameplay 26 m ->
	# ~49 m; panoramica da previa 82 m -> 72 m): menos casters no
	# passe de sombra sem perder a sombra do que esta em tela.
	sol.directional_shadow_max_distance = 49.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 1.2
	sol.shadow_blur = 1.4
	sol.shadow_opacity = 0.92
	add_child(sol)
	rim = DirectionalLight3D.new()
	rim.light_color = Color(0.62, 0.76, 1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	rim.visible = false
	rim.position = Vector3(-30, 24, -26)
	add_child(rim)
	rim.look_at(Vector3(0, 1, 0), Vector3.UP)
	fill = DirectionalLight3D.new()
	fill.light_color = Color(0.74, 0.82, 0.96)
	fill.light_energy = 0.32
	fill.shadow_enabled = false
	fill.visible = false
	fill.position = Vector3(26, 14, 30)
	add_child(fill)
	fill.look_at(Vector3(0, 1, 0), Vector3.UP)

	_montar_terreno()
	_montar_covil()
	_montar_acampamento()
	_montar_floresta()
	_montar_entrada_sul()
	_montar_mina()  # antes do refinamento: AO entra na malha fundida
	_montar_refinamento()
	_montar_rochas()
	_finalizar_multimesh()
	_finalizar_colisoes()

	_criar_alcateia()
	_criar_cervos()
	bandidos.append({"nome": "chefe", "estado": "calmo",
		"rot_base": 168.0, "no": _personagem("bandido_chefe",
			ACAMP + Vector3(1.9, 0.06, 2.2), 168, 0.92,
			"ataque", 0.55)})
	bandidos.append({"nome": "vigia", "estado": "calmo",
		"rot_base": 196.0, "no": _personagem("bandido_vigia",
			ACAMP + Vector3(-2.4, 0.06, 1.6), 196, 0.92,
			"idle", 0.6)})
	bandidos.append({"nome": "bruto", "estado": "calmo",
		"rot_base": 12.0, "no": _personagem("bandido_bruto",
			ACAMP + Vector3(-0.4, 0.06, -2.6), 12, 0.98,
			"idle", 1.4)})
	# Nino REAL de producao (integracao): mesma cena/escala do
	# vilarejo, nasce na entrada sul virado p/ a trilha (norte).
	var cena_nino := load("res://scenes/nino.tscn") as PackedScene
	referencia = cena_nino.instantiate() as Node3D
	referencia.name = "Nino"
	referencia.scale = Vector3.ONE * 1.3
	referencia.position = Vector3(0, 0, 31.5)
	referencia.rotation_degrees.y = 180.0
	add_child(referencia)
	if referencia.has_method("comecar_de_pe_externo"):
		referencia.comecar_de_pe_externo()
	referencia.set("move_direction", Vector3.ZERO)
	referencia.set("is_running", false)
	_criar_furtivo()
	_criar_combate()

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.2
	cam.far = 110.0
	cam.position = Vector3(17, 16, 48.5)
	add_child(cam)
	cam.look_at(Vector3(0, 0.8, 30), Vector3.UP)
	cam.current = true


# ------------------------------------------- malha fundida (refinamento)
func _quad_fundido(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		cor: Color, ao := false) -> void:
	# quad a-b-c-d (triangulos a,b,c + a,c,d), normal calculada
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.000001:
		return
	n = n.normalized()
	var verts := ao_verts if ao else fund_verts
	var base := verts.size()
	for v in [a, b, c, d]:
		verts.append(v)
		(ao_normais if ao else fund_normais).append(n)
		(ao_cores if ao else fund_cores).append(cor)
	(ao_indices if ao else fund_indices).append_array(
		[base, base + 1, base + 2, base, base + 2, base + 3])


func _caixa_fundida(pos: Vector3, tam: Vector3, rot_y: float,
		cor: Color) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	var h := tam * 0.5
	var cantos := {}
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				cantos[Vector3(sx, sy, sz)] = pos + b * Vector3(
					sx * h.x, sy * h.y, sz * h.z)
	# faces (ordem p/ normal p/ fora)
	_quad_fundido(cantos[Vector3(-1, 1, -1)], cantos[Vector3(-1, 1, 1)],
		cantos[Vector3(1, 1, 1)], cantos[Vector3(1, 1, -1)], cor)
	_quad_fundido(cantos[Vector3(-1, -1, 1)], cantos[Vector3(-1, -1, -1)],
		cantos[Vector3(1, -1, -1)], cantos[Vector3(1, -1, 1)],
		cor.darkened(0.35))
	_quad_fundido(cantos[Vector3(-1, -1, 1)], cantos[Vector3(1, -1, 1)],
		cantos[Vector3(1, 1, 1)], cantos[Vector3(-1, 1, 1)], cor)
	_quad_fundido(cantos[Vector3(1, -1, -1)], cantos[Vector3(-1, -1, -1)],
		cantos[Vector3(-1, 1, -1)], cantos[Vector3(1, 1, -1)],
		cor.darkened(0.18))
	_quad_fundido(cantos[Vector3(1, -1, 1)], cantos[Vector3(1, -1, -1)],
		cantos[Vector3(1, 1, -1)], cantos[Vector3(1, 1, 1)],
		cor.darkened(0.1))
	_quad_fundido(cantos[Vector3(-1, -1, -1)], cantos[Vector3(-1, -1, 1)],
		cantos[Vector3(-1, 1, 1)], cantos[Vector3(-1, 1, -1)],
		cor.darkened(0.25))


func _clareira_fundida(centro: Vector3, raio: float, cor_fora: Color,
		cor_dentro: Color, fase: float) -> void:
	# leque irregular deterministico (sem circulo perfeito): raio
	# modulado por senos de fase fixa por clareira, centro gasto.
	# Superficie transparente (ao_*) com alfa desvanecendo p/ a
	# borda + textura detalhe_solo: o chao pintado aparece por
	# baixo e a clareira nao le como mancha chapada sem textura
	# (defeito apontado pelo Marcelo 2026-12-28).
	for camada in 2:
		var r_base := raio if camada == 0 else raio * 0.62
		var cor := cor_fora if camada == 0 else cor_dentro
		var y := centro.y + (0.0 if camada == 0 else 0.006)
		var seg := 36
		var aneis := [[0.0, 0.82], [0.62, 0.66], [0.88, 0.34],
			[1.0, 0.0]] if camada == 0 else [[0.0, 0.9],
			[0.7, 0.72], [1.0, 0.0]]
		for i in seg:
			var a0 := TAU * float(i) / seg
			var a1 := TAU * float(i + 1) / seg
			var f0 := 1.0 + 0.07 * sin(i * 2.7 + fase) \
				+ 0.045 * sin(i * 5.3 + fase * 2.0)
			var f1 := 1.0 + 0.07 * sin((i + 1) * 2.7 + fase) \
				+ 0.045 * sin((i + 1) * 5.3 + fase * 2.0)
			var var_i := 0.94 + 0.09 * (0.5 + 0.5 * sin(i * 4.3 + fase))
			for k in aneis.size() - 1:
				var pts := []
				for par in [[a0, f0], [a1, f1]]:
					for anel in [aneis[k], aneis[k + 1]]:
						var p := centro + Vector3(
							cos(par[0]) * r_base * par[1] * anel[0], 0,
							sin(par[0]) * r_base * par[1] * anel[0])
						p.y = y
						pts.append([p, anel[1]])
				# pts: a0-interno, a0-externo, a1-interno, a1-externo
				var base := ao_verts.size()
				for idx in [0, 2, 3, 0, 3, 1]:
					ao_verts.append(pts[idx][0])
					ao_normais.append(Vector3.UP)
					var c := cor * var_i * 1.42  # compensa alfa+textura
					c.a = pts[idx][1]
					ao_cores.append(c)
				ao_indices.append_array([base, base + 1, base + 2,
					base + 3, base + 4, base + 5])


func _quad_borda(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.000001:
		return
	n = n.normalized()
	var base := borda_verts.size()
	for par in [[a, ca], [b, cb], [c, cc], [d, cd]]:
		borda_verts.append(par[0])
		borda_normais.append(n)
		borda_cores.append(par[1])
	# winding horario (convencao Godot): face frontal p/ fora com
	# cull back; ordem anti-horaria culava a face e mostrava o
	# interior escuro da caixa
	borda_indices.append_array(
		[base, base + 2, base + 1, base, base + 3, base + 2])


func _caixa_borda(pos: Vector3, tam: Vector3, cor_topo: Color,
		cor_base: Color) -> void:
	# caixa do corte: MESMO gradiente topo->base nas 4 faces
	# laterais (sem UV/textura, sem darkening por face): a leitura
	# continua vem so da luz, sem salto de vertex color no canto.
	var h := tam * 0.5
	var c := {}
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				c[Vector3(sx, sy, sz)] = pos + Vector3(
					sx * h.x, sy * h.y, sz * h.z)
	_quad_borda(c[Vector3(-1, 1, -1)], c[Vector3(-1, 1, 1)],
		c[Vector3(1, 1, 1)], c[Vector3(1, 1, -1)],
		cor_topo, cor_topo, cor_topo, cor_topo)
	_quad_borda(c[Vector3(-1, -1, 1)], c[Vector3(-1, -1, -1)],
		c[Vector3(1, -1, -1)], c[Vector3(1, -1, 1)],
		cor_base, cor_base, cor_base, cor_base)
	for face in [[Vector3(-1, -1, 1), Vector3(1, -1, 1),
			Vector3(1, 1, 1), Vector3(-1, 1, 1)],
			[Vector3(1, -1, -1), Vector3(-1, -1, -1),
			Vector3(-1, 1, -1), Vector3(1, 1, -1)],
			[Vector3(1, -1, 1), Vector3(1, -1, -1),
			Vector3(1, 1, -1), Vector3(1, 1, 1)],
			[Vector3(-1, -1, -1), Vector3(-1, -1, 1),
			Vector3(-1, 1, 1), Vector3(-1, 1, -1)]]:
		_quad_borda(c[face[0]], c[face[1]], c[face[2]], c[face[3]],
			cor_base, cor_base, cor_topo, cor_topo)


func _finalizar_borda() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = borda_verts
	arrays[Mesh.ARRAY_NORMAL] = borda_normais
	arrays[Mesh.ARRAY_COLOR] = borda_cores
	arrays[Mesh.ARRAY_INDEX] = borda_indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	# corte limpo: copas nao projetam manchas na face lateral
	mat.disable_receive_shadows = true
	malha.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "borda_diorama"
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-36.3, -2.8, -36.3),
		Vector3(72.6, 3.0, 72.6))
	add_child(mi)
	tris_cena_extra += borda_indices.size() / 3
	relatorio["borda_tris"] = borda_indices.size() / 3


func _ao_fan(centro: Vector3, raio: float, alfa: float,
		seg := 24) -> void:
	# AO de contato: leque com alfa no centro -> 0 na borda
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var p0 := centro + Vector3(cos(a0) * raio, 0, sin(a0) * raio)
		var p1 := centro + Vector3(cos(a1) * raio, 0, sin(a1) * raio)
		var base := ao_verts.size()
		var cor_c := Color(0.05, 0.07, 0.04, alfa)
		var cor_b := Color(0.05, 0.07, 0.04, 0.0)
		for par in [[centro, cor_c], [p0, cor_b], [p1, cor_b]]:
			ao_verts.append(par[0])
			ao_normais.append(Vector3.UP)
			ao_cores.append(par[1])
		ao_indices.append_array([base, base + 1, base + 2])


func _finalizar_fundida() -> void:
	# UV planar por mundo (2,4 m por repeticao) + detalhe_solo
	# quase-branco multiplicando a cor de vertice: nenhuma face
	# fundida (mancha/clareira/terraco/raiz) le sem textura.
	var img_det := _imagem_b64("detalhe_solo")
	var tex_det := ImageTexture.create_from_image(img_det)
	var malha := ArrayMesh.new()
	for sup in 2:
		var verts: PackedVector3Array = fund_verts if sup == 0 else ao_verts
		var normais: PackedVector3Array = fund_normais if sup == 0 \
			else ao_normais
		var uvs := PackedVector2Array()
		for i in verts.size():
			var v := verts[i]
			var n := normais[i]
			if absf(n.y) > 0.6:
				uvs.append(Vector2(v.x, v.z) / 2.4)
			elif absf(n.x) > absf(n.z):
				uvs.append(Vector2(v.z, v.y) / 2.4)
			else:
				uvs.append(Vector2(v.x, v.y) / 2.4)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = fund_cores if sup == 0 else ao_cores
		arrays[Mesh.ARRAY_INDEX] = fund_indices if sup == 0 \
			else ao_indices
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex_det
		mat.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.set("texture_repeat", 1)  # repetir UV
		mat.texture_mipmap_bias = -0.5
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.95
		if sup == 1:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mat.render_priority = 2
			mat_fundida_transp = mat
		malha.surface_set_material(sup, mat)
	var mi := MeshInstance3D.new()
	mi.name = "refinamento_fundido"
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-37, -4, -37), Vector3(74, 15, 74))
	add_child(mi)
	tris_cena_extra += fund_indices.size() / 3 + ao_indices.size() / 3
	relatorio["malha_fundida_tris"] = fund_indices.size() / 3 \
		+ ao_indices.size() / 3


func _montar_terreno() -> void:
	# chao 72x72 pintado do mapa inteiro (chao_pintado.png 1024,
	# Nearest): terra pisada nas trilhas, grama falhada nas ruinas,
	# musgo no norte/bordas, centro gasto das clareiras — quebra a
	# grade repetida de 2,4 m. 1 draw, como antes.
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(72, 72)
	var img := _imagem_b64("chao_pintado")
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_texture = ImageTexture.create_from_image(img)
	mat_chao.texture_filter = \
		BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat_chao.texture_mipmap_bias = -0.5
	mat_chao.albedo_color = Color(0.94, 0.98, 0.92)
	mat_chao.roughness = 0.95
	plano.material = mat_chao
	chao.mesh = plano
	chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chao)
	tris_cena_extra += 2
	# borda/corte do diorama: bloco unico sobrio pedra/terra escura
	# limpo (sem UV/textura/faixas; gradiente vertical uniforme nas
	# 4 faces, material sem receber sombra) + labio de pedra no topo
	# sem sobreposicao coplanar nos cantos (leste/oeste encurtados
	# 0,7 m de cada lado, junta seca) + AO de contato no topo.
	_caixa_borda(Vector3(0, -1.42, 0), Vector3(72.6, 2.6, 72.6),
		Color(0.36, 0.30, 0.24), Color(0.22, 0.18, 0.14))
	_caixa_borda(Vector3(0, -0.03, 35.95), Vector3(72.6, 0.18, 0.7),
		Color(0.40, 0.39, 0.35), Color(0.30, 0.29, 0.26))
	_caixa_borda(Vector3(0, -0.03, -35.95), Vector3(72.6, 0.18, 0.7),
		Color(0.40, 0.39, 0.35), Color(0.30, 0.29, 0.26))
	_caixa_borda(Vector3(35.95, -0.03, 0), Vector3(0.7, 0.18, 71.2),
		Color(0.40, 0.39, 0.35), Color(0.30, 0.29, 0.26))
	_caixa_borda(Vector3(-35.95, -0.03, 0), Vector3(0.7, 0.18, 71.2),
		Color(0.40, 0.39, 0.35), Color(0.30, 0.29, 0.26))
	_finalizar_borda()
	# AO de contato no topo da borda (alfa forte fora -> 0 dentro;
	# faixas leste/oeste recortadas p/ nao dobrar o alfa nos cantos)
	for lado in 4:
		var dir: Vector2 = [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0),
			Vector2(-1, 0)][lado]
		var perp := Vector2(-dir.y, dir.x)
		var extensao := 35.7 if lado < 2 else 33.9
		var fora_a: Vector2 = dir * 35.7 + perp * extensao
		var fora_b: Vector2 = dir * 35.7 - perp * extensao
		var dentro_a: Vector2 = dir * 33.9 + perp * extensao
		var dentro_b: Vector2 = dir * 33.9 - perp * extensao
		var base := ao_verts.size()
		var cor_f := Color(0.05, 0.07, 0.04, 0.5)
		var cor_d := Color(0.05, 0.07, 0.04, 0.0)
		for par in [[fora_a, cor_f], [fora_b, cor_f],
				[dentro_b, cor_d], [dentro_a, cor_d]]:
			var q: Vector2 = par[0]
			ao_verts.append(Vector3(q.x, 0.014, q.y))
			ao_normais.append(Vector3.UP)
			ao_cores.append(par[1])
		ao_indices.append_array(
			[base, base + 1, base + 2, base, base + 2, base + 3])
	# terra das clareiras / acampamento: leques irregulares fundidos
	# (centro gasto mais claro, borda musgo/terra escura)
	_clareira_fundida(ACAMP + Vector3(0, 0.032, 0), 8.55,
		Color(0.32, 0.28, 0.19), Color(0.44, 0.36, 0.25), 1.3)
	_clareira_fundida(Vector3(0, 0.028, 8), 4.4,
		Color(0.26, 0.3, 0.18), Color(0.38, 0.34, 0.22), 2.9)
	_clareira_fundida(Vector3(0, 0.028, 32.5), 5.0,
		Color(0.26, 0.3, 0.18), Color(0.38, 0.34, 0.22), 4.1)
	_clareira_fundida(Vector3(-19, 0.028, -6.5), 6.2,
		Color(0.25, 0.29, 0.18), Color(0.37, 0.33, 0.22), 5.7)
	_clareira_fundida(Vector3(15, 0.028, 20), 4.0,
		Color(0.26, 0.31, 0.19), Color(0.37, 0.34, 0.22), 0.6)
	_clareira_fundida(Vector3(-13, 0.028, 11), 4.0,
		Color(0.26, 0.31, 0.19), Color(0.37, 0.34, 0.22), 3.4)
	_montar_trilhas()
	# decal cinza/terra da fogueira (kit bandidos, como esta)
	_decal("decal_fogueira", ACAMP + Vector3(-1.25, 0.085, 1.05),
		Vector2(4.9, 4.9))


func _decal(nome: String, pos: Vector3, tamanho: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = tamanho
	var img := _imagem_b64(nome)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.95
	mat.render_priority = 1
	mat.texture_mipmap_bias = -0.5
	plano.material = mat
	mi.mesh = plano
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	tris_cena_extra += 2


func _montar_trilhas() -> void:
	# fitas de terra batida sobre as polilinhas (textura nova da previa,
	# alpha binario com dither, Nearest; fundidas em 1 draw)
	var img := _imagem_b64("trilha_terra")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.set("texture_repeat", 1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.95
	mat.render_priority = 1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_mipmap_bias = -0.5
	mat.albedo_color = Color(1.12, 1.05, 0.94)
	# 5 fitas fundidas numa malha so (mesmo material/UV/tris):
	# 1 draw em vez de 5, compensando a malha propria da borda
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normais := PackedVector3Array()
	var indices := PackedInt32Array()
	var trilhas_todas: Array = TRILHAS + [TRILHA_MINA]
	var larguras_todas: Array = LARGURAS + [3.0]
	for ti in trilhas_todas.size():
		var pontos: Array = trilhas_todas[ti]
		var largura: float = larguras_todas[ti]
		# fitas se cruzam nas juncoes: y escalonado 4 mm por fita
		# elimina z-fighting coplanar sem degrau visivel; ramal da
		# mina mais baixo (0,034) p/ o leito do trilho (topo 0,04)
		# ficar sobre a terra pisada
		var y_trilha := 0.045 + float(ti) * 0.004 if ti < 5 else 0.034
		var base_v := verts.size()
		var acumulado := 0.0
		for i in pontos.size():
			var p: Vector2 = pontos[i]
			var dir: Vector2
			if i == 0:
				dir = (pontos[1] - p).normalized()
			elif i == pontos.size() - 1:
				dir = (p - pontos[i - 1]).normalized()
			else:
				dir = (pontos[i + 1] - pontos[i - 1]).normalized()
			if i > 0:
				acumulado += (p - pontos[i - 1]).length()
			var perp := Vector2(-dir.y, dir.x) * largura * 0.5
			verts.append(Vector3(p.x - perp.x, y_trilha, p.y - perp.y))
			verts.append(Vector3(p.x + perp.x, y_trilha, p.y + perp.y))
			uvs.append(Vector2(0, acumulado / 3.2))
			uvs.append(Vector2(1, acumulado / 3.2))
			normais.append(Vector3.UP)
			normais.append(Vector3.UP)
			if i > 0:
				var b := base_v + i * 2
				indices.append_array([b - 2, b - 1, b, b - 1, b + 1, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "trilhas_fundidas"
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	tris_cena_extra += indices.size() / 3


func _montar_covil() -> void:
	# montagem 7x7 + corredor do kit, deslocada p/ COVIL (sem regredir)
	var dados = JSON.parse_string(COVIL_JSON)
	var colisoes_kit := {
		"parede": [[Vector3(0, 1.65, 0), Vector3(2, 3.3, 0.62), 0.0, true]],
		"plato": [[Vector3(0, 0.5, 0), Vector3(2, 1, 2), 0.0, false]],
		"rampa": [[Vector3(0, 0.42, 0.04), Vector3(1.7, 0.18, 2.24),
			26.565, false]],
		"mureta": [[Vector3(0, 0.4, 0), Vector3(2, 0.8, 0.45), 0.0, true]],
		"portal": [[Vector3(-1.5, 1.9, 0), Vector3(0.95, 3.8, 0.85),
			0.0, true],
			[Vector3(1.5, 1.9, 0), Vector3(0.95, 3.8, 0.85), 0.0, true]],
		"prop": [[Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), 0.0, true]],
	}
	for p in dados["posicoes"]:
		var pos := COVIL + Vector3(p["pos"][0], p["pos"][1], p["pos"][2])
		var cor_covil := Color.WHITE
		if str(p["peca"]) == "piso_pedra_musgo":
			cor_covil = Color(0.84, 0.88, 0.86)
		elif str(p["peca"]) == "piso_terra_cascalho":
			cor_covil = Color(0.92, 0.9, 0.86)
		_inst(p["peca"], pos, float(p["rot_y"]), 1.0, cor_covil,
			not str(p["peca"]).begins_with("piso_"))
		var tipo := str(p["colisao"])
		if colisoes_kit.has(tipo):
			for caixa in colisoes_kit[tipo]:
				var local: Vector3 = caixa[0]
				var girado := Basis(Vector3.UP,
					deg_to_rad(float(p["rot_y"]))) * local
				_colisor(pos + girado, caixa[1],
					float(p["rot_y"]), caixa[3], caixa[2])
		if tipo in ["parede", "mureta"]:
			# AO de contato reforçado na base da muralha: faixa
			# fundida orientada (alfa 0 nas bordas -> 0,42 junto a
			# parede), sem draw novo e sem escurecer o albedo
			var base_rot := Basis(Vector3.UP,
				deg_to_rad(float(p["rot_y"])))
			var base_ao := ao_verts.size()
			for lx in [-1.12, 1.12]:
				for par in [[-0.9, 0.0], [-0.3, 0.42],
						[0.3, 0.42], [0.9, 0.0]]:
					var w := pos + base_rot * Vector3(lx, 0, par[0])
					w.y = pos.y + 0.052
					ao_verts.append(w)
					ao_normais.append(Vector3.UP)
					ao_cores.append(Color(0.05, 0.07, 0.04, par[1]))
			for faixa in 3:
				var b0 := base_ao + faixa
				ao_indices.append_array(
					[b0, b0 + 4, b0 + 5, b0, b0 + 5, b0 + 1])
			ao_contagem["muralha_pecas"] += 1
	# piso jogavel arena + corredor (topo y=0)
	_colisor(COVIL + Vector3(0, -0.1, 0), Vector3(14, 0.2, 14), 0, false)
	_colisor(COVIL + Vector3(0, -0.1, 11), Vector3(6, 0.2, 8), 0, false)
	# braseiros/tochas do covil: luzes pontuais contidas (noite)
	for desloc in [Vector3(-4, 1.9, 4), Vector3(4, 1.9, 4),
			Vector3(0, 2.2, 12)]:
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.6, 0.3)
		luz.light_energy = 0.55
		luz.omni_range = 5.8
		luz.omni_attenuation = 1.15
		luz.position = COVIL + desloc
		add_child(luz)
		luzes_covil.append(luz)


func _montar_acampamento() -> void:
	# arena do kit bandidos como esta, deslocada p/ ACAMP
	var segmentos := 0
	for i in 26:
		var ang := TAU * float(i) / 26.0
		if absf(wrapf(ang - PI / 2.0, -PI, PI)) < 0.28:
			continue
		var pos := ACAMP + Vector3(cos(ang) * 8.2, 0, sin(ang) * 8.2)
		var rot := -rad_to_deg(ang) + 90.0
		var fator := 1.0 + 0.07 * sin(float(i) * 2.39) \
			+ (0.05 if i % 5 == 2 else 0.0)
		_inst("palicada_madeira", pos, rot, 1.0, Color.WHITE, true,
			Vector3(1.0, fator, 1.0))
		_colisor(pos + Vector3(0, 1.0, 0), Vector3(2.05, 2.0, 0.45), rot)
		segmentos += 1
	relatorio["palicada_segmentos"] = segmentos
	# AO de contato reforçado na paliçada: anel fundido dos dois
	# lados da cerca (alfa 0 -> 0,44 junto aos troncos -> 0),
	# recortado na abertura sul p/ nao manchar a entrada/trilha
	var seg_ao := 72
	for i in seg_ao:
		var a0 := TAU * float(i) / seg_ao
		var a1 := TAU * float(i + 1) / seg_ao
		if absf(wrapf((a0 + a1) * 0.5 - PI / 2.0, -PI, PI)) < 0.34:
			continue
		var base_ao := ao_verts.size()
		for ang in [a0, a1]:
			for par in [[7.35, 0.0], [7.95, 0.44],
					[8.45, 0.44], [9.15, 0.0]]:
				ao_verts.append(ACAMP + Vector3(cos(ang) * par[0],
					0.052, sin(ang) * par[0]))
				ao_normais.append(Vector3.UP)
				ao_cores.append(Color(0.05, 0.07, 0.04, par[1]))
		for faixa in 3:
			var b0 := base_ao + faixa
			ao_indices.append_array(
				[b0, b0 + 4, b0 + 5, b0, b0 + 5, b0 + 1])
		ao_contagem["palicada_segmentos_ao"] += 1
	# flanco de pedras da entrada sul (posicoes do kit)
	var flanco := {
		"pedra_musgo_b": [[Vector3(-2.05, 0.02, 9.15), -52.0, 0.66],
			[Vector3(1.75, 0.02, 8.2), 30.0, 0.58]],
		"pedra_musgo_a": [[Vector3(-3.25, 0.02, 8.55), 64.0, 0.36],
			[Vector3(2.85, 0.02, 7.5), -18.0, 0.42]],
		"pedra_musgo_c": [[Vector3(-1.68, 0.02, 9.55), -97.0, 0.44],
			[Vector3(1.6, 0.02, 9.45), 12.0, 0.36]],
	}
	for nome in flanco:
		for item in flanco[nome]:
			_inst(nome, ACAMP + item[0], item[1], item[2], COR_PEDRA)
	_inst("fogueira_acampamento", ACAMP + Vector3(-1.25, 0.06, 1.05),
		0, 1.0, Color(0.92, 0.88, 0.84))
	_colisor(ACAMP + Vector3(-1.25, 0.5, 1.05), Vector3(1.3, 1.0, 1.3))
	fogo_luz = OmniLight3D.new()
	fogo_luz.light_color = Color(1.0, 0.62, 0.3)
	fogo_luz.light_energy = 1.15
	fogo_luz.omni_range = 7.0
	fogo_luz.omni_attenuation = 1.2
	fogo_luz.position = ACAMP + Vector3(-1.25, 1.6, 1.05)
	add_child(fogo_luz)
	_inst("tenda_bandido", ACAMP + Vector3(-4.4, 0.06, -3.4), 38,
		1.0, Color(0.9, 0.85, 0.76))
	_colisor(ACAMP + Vector3(-4.4, 0.9, -3.4), Vector3(2.6, 1.8, 3.0), 38)
	_inst("tenda_remendo", ACAMP + Vector3(4.6, 0.06, -3.0), -42,
		1.0, Color(0.86, 0.82, 0.74))
	_colisor(ACAMP + Vector3(4.6, 0.9, -3.0), Vector3(2.6, 1.8, 3.0), -42)
	for item in [["barril", -2.6, -4.6, 0.0], ["barril", -1.7, -4.9, 40.0],
			["caixote", 2.8, -4.7, 18.0], ["caixote", 3.6, -4.2, -12.0],
			["bau_dungeon", 0.4, -5.2, 8.0]]:
		_inst(item[0], ACAMP + Vector3(item[1], 0.06, item[2]), item[3])
		_colisor(ACAMP + Vector3(item[1], 0.45, item[2]),
			Vector3(0.9, 0.9, 0.9), item[3])
	for item in [[7.15, 1.9, 24.0], [-7.15, -1.2, -30.0], [6.2, 5.2, 55.0]]:
		_inst("barril", ACAMP + Vector3(item[0], 0.06, item[1]),
			item[2], 1.0, Color.WHITE, false)
		_colisor(ACAMP + Vector3(item[0], 0.45, item[1]),
			Vector3(0.8, 0.9, 0.8), item[2])
	for item in [[7.25, 0.6, 14.0], [-7.25, 0.1, -18.0], [-6.1, 5.0, 38.0]]:
		_inst("caixote", ACAMP + Vector3(item[0], 0.06, item[1]),
			item[2], 1.0, Color.WHITE, false)
		_colisor(ACAMP + Vector3(item[0], 0.45, item[1]),
			Vector3(0.8, 0.9, 0.8), item[2])
	var cor_hostil := Color(1.05, 0.48, 0.44)
	_inst("estandarte_bandido", ACAMP + Vector3(-2.35, 0, 8.9), 12,
		1.0, cor_hostil)
	_inst("estandarte_bandido", ACAMP + Vector3(2.35, 0, 8.9), 168,
		1.0, cor_hostil)
	_inst("soleira_pedra", ACAMP + Vector3(0, 0.02, 8.35), 0, 1.0,
		COR_SOLEIRA, false)
	_montar_particulas_fogueira()


func _montar_particulas_fogueira() -> void:
	var base := ACAMP + Vector3(-1.25, 0.75, 1.05)
	for cfg in [["particula_brasa", 28, 0.13, true, 1.5, 2.6],
			["particula_fumaca", 10, 0.65, false, 3.2, 1.6]]:
		var p := GPUParticles3D.new()
		p.amount = cfg[1]
		p.lifetime = cfg[4]
		p.position = base
		var mat_p := ParticleProcessMaterial.new()
		mat_p.direction = Vector3(0.12, 1, 0.05)
		mat_p.spread = 14.0
		mat_p.initial_velocity_min = cfg[5] * 0.6
		mat_p.initial_velocity_max = cfg[5]
		mat_p.gravity = Vector3(0, 0.35 if cfg[3] else 0.55, 0)
		mat_p.scale_min = 0.7
		mat_p.scale_max = 1.3
		p.process_material = mat_p
		var quad := QuadMesh.new()
		quad.size = Vector2(cfg[2], cfg[2])
		var img := _imagem_b64(cfg[0])
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		mat.texture_filter = \
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if cfg[3]:
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		else:
			mat.albedo_color = Color(1, 1, 1, 0.16)
		quad.material = mat
		p.draw_pass_1 = quad
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)


func _montar_floresta() -> void:
	# arvores: grade com jitter, densas nas bordas, respiro em
	# trilhas/clareiras/arenas; frente sul mais baixa p/ camera 3/4
	var arvores := 0
	var passo := 3.05
	var gx := -34.5
	while gx <= 34.5:
		var gz := -34.5
		while gz <= 34.5:
			var p := Vector2(gx + rng.randf_range(-1.1, 1.1),
				gz + rng.randf_range(-1.1, 1.1))
			var borda := maxf(absf(p.x), absf(p.y))
			var prob := 0.34
			if borda > 29.0:
				prob = 0.92
			elif borda > 24.0:
				prob = 0.68
			# aglomerados internos (variacao em blocos, sem ruido fino)
			if sin(p.x * 0.16 + 1.7) * cos(p.y * 0.14 - 0.6) > 0.42:
				prob += 0.3
			if p.y > 25.0 and absf(p.x) < 24.0:
				prob *= 0.45  # frente sul respirando p/ a camera
			if rng.randf() < prob and _livre(p, 3.6):
				var esc := rng.randf_range(0.85, 1.28)
				if p.y > 25.0:
					esc *= 0.82
				var peca := "arvore_carvalho" if arvores % 2 == 0 \
					else "arvore_pinheiro"
				# 2 tons de copa bem distintos (antes: tom continuo
				# 0,6-0,9 lia como repeticao): claro quente x escuro
				# frio, agrupados em blocos de 12 m c/ mistura, jitter
				# pequeno dentro do tom p/ nao virar xadrez.
				var bloco := int(floor((p.x + 36.0) / 12.0) \
					+ floor((p.y + 36.0) / 12.0)) % 2
				var prob_claro := 0.62 if peca == "arvore_carvalho" \
					else 0.32
				if bloco == 1:
					prob_claro -= 0.28
				var claro := rng.randf() < prob_claro
				var jit := rng.randf_range(-0.05, 0.05)
				var cor := Color(0.72 + jit, 0.88 + jit, 0.58 + jit) \
					if claro else Color(0.4 + jit, 0.6 + jit,
					0.5 + jit)
				tons_copa["claro" if claro else "escuro"] += 1
				# 3 grupos de copa deterministicos por bloco de 6 m
				# (sem RNG novo: layout/posicoes intactos): altura
				# -7%/0/+9% com largura inversa e tom frio/neutro/
				# quente sutil, via scale/instance color do mesmo
				# MultiMesh (zero draws novos)
				var grupo_copa := int(floor((p.x + 36.0) / 6.0) \
					+ 3.0 * floor((p.y + 36.0) / 6.0)) % 3
				grupos_copa[grupo_copa] += 1
				var fy: float = [0.93, 1.0, 1.09][grupo_copa]
				var fxz: float = [1.03, 1.0, 0.97][grupo_copa]
				var tom: Color = [Color(0.94, 1.0, 1.05),
					Color.WHITE, Color(1.05, 1.0, 0.93)][grupo_copa]
				cor = Color(cor.r * tom.r, cor.g * tom.g,
					cor.b * tom.b)
				rng.randf()  # paridade c/ fluxo RNG anterior (layout)
				var rot_arv := rng.randf() * 360.0
				if _mina_conflito(p, 3.3):
					# limpeza do macico/corredor do ramal: sorteios
					# ja consumidos, layout restante nao desloca
					mina_removidos["arvores"] += 1
					tons_copa["claro" if claro else "escuro"] -= 1
					grupos_copa[grupo_copa] -= 1
					gz += passo
					continue
				_inst(peca, Vector3(p.x, 0, p.y), rot_arv,
					esc, cor, true,
					Vector3(esc * fxz, esc * fy, esc * fxz))
				_colisor(Vector3(p.x, 1.5, p.y), Vector3(0.85, 3.0, 0.85))
				# AO de contato reforçado na base do tronco (leque
				# fundido 12 seg, alfa 0,36 -> 0, raio pela escala)
				_ao_fan(Vector3(p.x, 0.016, p.y), 1.5 * esc, 0.36, 12)
				ao_contagem["arvores"] += 1
				arvores += 1
			gz += passo
		gx += passo
	relatorio["arvores"] = arvores

	# props com colisao: rochas, troncos, rochas+cogumelos, arbustos
	var tentativas := 0
	var colocados := {"pedra": 0, "tronco": 0, "arbusto": 0}
	while (colocados["pedra"] < 46 or colocados["tronco"] < 12
			or colocados["arbusto"] < 52) and tentativas < 4000:
		tentativas += 1
		var p := Vector2(rng.randf_range(-34.5, 34.5),
			rng.randf_range(-34.5, 34.5))
		if not _livre(p, 2.7):
			continue
		var sorteio := rng.randf()
		if sorteio < 0.42 and colocados["pedra"] < 46:
			var nome: String = ["pedra_musgo_a", "pedra_musgo_b",
				"pedra_musgo_c"][rng.randi() % 3]
			var esc := rng.randf_range(0.7, 1.35)
			var rot_p := rng.randf() * 360.0
			if _mina_conflito(p, 2.6):
				mina_removidos["props"] += 1
			else:
				_inst(nome, Vector3(p.x, 0, p.y), rot_p, esc,
					COR_PEDRA)
				if esc > 0.85:
					_colisor(Vector3(p.x, 0.4, p.y),
						Vector3(1.0, 0.8, 1.0) * esc)
			colocados["pedra"] += 1
		elif sorteio < 0.55 and colocados["tronco"] < 12:
			var rot := rng.randf() * 360.0
			var esc_t := rng.randf_range(0.9, 1.25)
			if _mina_conflito(p, 2.6):
				mina_removidos["props"] += 1
			else:
				_inst("tronco_caido", Vector3(p.x, 0, p.y), rot, esc_t)
				_colisor(Vector3(p.x, 0.35, p.y),
					Vector3(1.9, 0.7, 0.8), rot)
			colocados["tronco"] += 1
		elif colocados["arbusto"] < 52:
			var cor_arb := Color(0.74, 0.88, 0.64) \
				if colocados["arbusto"] % 2 == 0 \
				else Color(0.5, 0.68, 0.54)
			var rot_a := rng.randf() * 360.0
			var esc_a := rng.randf_range(0.8, 1.4)
			if _mina_conflito(p, 2.6):
				mina_removidos["props"] += 1
			else:
				_inst("arbusto", Vector3(p.x, 0, p.y), rot_a, esc_a,
					cor_arb)
			colocados["arbusto"] += 1
	# rochas+cogumelos do kit dungeon pontuando clareiras/trilhas
	for pos in [Vector3(-8.5, 0, -4.5), Vector3(9.5, 0, -6.5),
			Vector3(-4.5, 0, 14.5), Vector3(5.5, 0, 24.5),
			Vector3(-16.5, 0, 15.5), Vector3(24.5, 0, 12.5),
			Vector3(-27.5, 0, -2.5), Vector3(28.5, 0, -4.5)]:
		_inst("rochas_cogumelos", pos, rng.randf() * 360.0)
		_colisor(pos + Vector3(0, 0.45, 0), Vector3(1.2, 0.9, 1.2))
	# degraus de grama nas bordas das clareiras (visual, sem colisor)
	for c in CLAREIRAS:
		for i in 3:
			var ang := rng.randf() * TAU
			var raio: float = c[2] + rng.randf_range(0.4, 1.8)
			var p := Vector2(c[0] + cos(ang) * raio,
				c[1] + sin(ang) * raio)
			var rot_d := rng.randf() * 360.0
			var esc_d := Vector3(rng.randf_range(0.3, 0.45),
				rng.randf_range(0.3, 0.5), rng.randf_range(0.3, 0.45))
			if _dist_trilha(p) < 2.4 or absf(p.x) > 35.0 \
					or absf(p.y) > 35.0:
				continue
			if _mina_conflito(p, 2.4):
				mina_removidos["degraus"] += 1
				continue
			_inst("degrau_grama", Vector3(p.x, 0, p.y), rot_d, 1.0,
				Color.WHITE, false, esc_d)
	# solo: tufos/flores/cogumelos/folhas (sem sombra, sem colisao)
	# contagens reduzidas p/ compensar margens de trilha + portal
	# do covil sem piorar tris/draws do pior setor (ver refinamento)
	var solo := {"tufo_grama": 120, "flor_solo": 72,
		"cogumelo_solo": 52, "folha_caida": 60}
	for nome in solo:
		var feitos := 0
		var tent := 0
		while feitos < solo[nome] and tent < solo[nome] * 14:
			tent += 1
			var p := Vector2(rng.randf_range(-35.0, 35.0),
				rng.randf_range(-35.0, 35.0))
			if _dist_trilha(p) < 1.35:
				continue
			if p.x > -26.5 and p.x < -11.5 and p.y > -25.5 and p.y < -2.5:
				continue
			if Vector2(p.x - ACAMP.x, p.y - ACAMP.z).length() < 8.6:
				continue
			var cor_solo := Color(0.7, 0.86, 0.64) \
				if nome == "tufo_grama" else Color.WHITE
			var rot_s := rng.randf() * 360.0
			var esc_s := rng.randf_range(0.8, 1.5)
			if _mina_conflito(p, 1.9):
				mina_removidos["solo"] += 1
			else:
				_inst(nome, Vector3(p.x, 0.02, p.y), rot_s, esc_s,
					cor_solo, false)
			feitos += 1
	# margem da terra do acampamento (tufos/pedregulhos do kit)
	for i in 84:
		var ang := rng.randf() * TAU
		var raio := rng.randf_range(7.6, 10.6)
		if absf(wrapf(ang - PI / 2.0, -PI, PI)) < 0.24 and raio < 9.6:
			continue
		var pos := ACAMP + Vector3(cos(ang) * raio, 0.02, sin(ang) * raio)
		_inst("tufo_grama", pos, rng.randf() * 360.0,
			rng.randf_range(0.8, 1.5), Color.WHITE, false)


func _montar_entrada_sul() -> void:
	# portal de retorno ao vilarejo + gatilho documentado (Area3D
	# 4,0x2,4x1,6 em (0,1.2,35.2)); tecla E na previa dispara o
	# loading de volta. Placa de lugar (nome, nao missao).
	_inst("portal_floresta", Vector3(0, 0, 35.2), 180)
	_colisor(Vector3(-1.5, 1.9, 35.2), Vector3(0.95, 3.8, 0.85))
	_colisor(Vector3(1.5, 1.9, 35.2), Vector3(0.95, 3.8, 0.85))
	_inst("tocha_madeira", Vector3(-2.7, 0, 33.6), 0)
	_inst("tocha_madeira", Vector3(2.7, 0, 33.6), 0)
	_colisor(Vector3(-2.7, 0.45, 33.6), Vector3(0.6, 0.9, 0.6))
	_colisor(Vector3(2.7, 0.45, 33.6), Vector3(0.6, 0.9, 0.6))
	_inst("soleira_pedra", Vector3(0, 0.02, 35.2), 0, 1.0,
		COR_SOLEIRA, false)
	_inst("estandarte_bandido", Vector3(-3.6, 0, 34.6), 12, 1.0,
		Color(0.55, 0.75, 0.6))
	_inst("estandarte_bandido", Vector3(3.6, 0, 34.6), 168, 1.0,
		Color(0.55, 0.75, 0.6))
	var placa := Label3D.new()
	placa.text = "Floresta"
	var fonte := FontesLume.titulo()
	placa.font = fonte
	placa.font_size = 96
	placa.pixel_size = 0.0075
	placa.modulate = Color(0.97, 0.92, 0.8)
	placa.outline_size = 14
	placa.outline_modulate = Color(0.16, 0.12, 0.08)
	placa.position = Vector3(0, 5.3, 35.2)
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(placa)
	var gatilho := Area3D.new()
	gatilho.name = "GatilhoRetornoVilarejo"
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4.0, 2.4, 1.6)
	forma.shape = caixa
	gatilho.add_child(forma)
	gatilho.position = Vector3(0, 1.2, 35.2)
	add_child(gatilho)
	gatilho.body_entered.connect(func(c: Node3D) -> void:
		if c is CharacterBody3D:  # so o jogador, nao colisores estaticos
			_voltar_vilarejo())


func _inst_margem(peca: String, pos: Vector3, rot_y: float,
		escala: float, cor := Color.WHITE, sombra := false) -> void:
	_inst(peca, pos, rot_y, escala, cor, sombra)
	margem_trilha[peca] = int(margem_trilha.get(peca, 0)) + 1


func _feixe_luz(base: Vector3, largura: float, alfa: float) -> void:
	# feixe de luz entre copas (item 3): par de quads cruzados
	# inclinados na direcao do sol, alfa desvanecendo p/ o solo,
	# fundidos na superficie transparente existente (0 draws,
	# sem volumetria pesada). O material e modulado por periodo
	# em _noite/_entardecer (dia quente contido, entardecer
	# laranja, noite azul fraco de luar).
	var topo_c := base + Vector3(-3.0, 7.2, -2.0)
	var cor_topo := Color(1.0, 0.92, 0.70, alfa)
	var cor_base := Color(1.0, 0.88, 0.62, alfa * 0.16)
	for eixo in [Vector3(1, 0, 0.35).normalized(),
			Vector3(-0.35, 0, 1).normalized()]:
		var meia: Vector3 = eixo * largura * 0.5
		if eixo.z > 0.9:
			meia *= 0.7
		var pts := [[topo_c - meia, cor_topo], [topo_c + meia, cor_topo],
			[base + meia * 1.25, cor_base],
			[base - meia * 1.25, cor_base]]
		var b0 := ao_verts.size()
		for par in pts:
			ao_verts.append(par[0])
			ao_normais.append(Vector3.UP)
			ao_cores.append(par[1])
		ao_indices.append_array([b0, b0 + 1, b0 + 2, b0, b0 + 2,
			b0 + 3])
	feixes_luz += 1


func _montar_feixes() -> void:
	# feixes contidos guiando o olho: ramal da mina (2), entrada
	# da mina sobre o vagonete, bifurcacao, trilha de entrada,
	# portal do covil, entrada do acampamento e clareiras
	for f in [[Vector3(2.8, 0.1, -25.0), 1.5, 0.12],
			[Vector3(1.8, 0.1, -20.5), 1.3, 0.10],
			[Vector3(-2.2, 0.1, -14.5), 1.6, 0.11],
			[Vector3(2.5, 0.1, 6.0), 1.7, 0.12],
			[Vector3(-2.0, 0.1, 24.0), 1.4, 0.10],
			[Vector3(-16.5, 0.1, -6.0), 1.6, 0.11],
			[Vector3(16.0, 0.1, -7.0), 1.3, 0.10],
			[Vector3(-12.0, 0.1, 12.0), 1.5, 0.10],
			[Vector3(14.0, 0.1, 21.0), 1.4, 0.10]]:
		_feixe_luz(f[0], f[1], f[2])


func _montar_refinamento() -> void:
	# ---- musgo sob as bordas das trilhas (fita AO/musgo fundida,
	# alfa 0 fora -> 0,5 junto a terra; padrao desenhado, sem ruido)
	var trilhas_todas: Array = TRILHAS + [TRILHA_MINA]
	var larguras_todas: Array = LARGURAS + [3.0]
	for ti in trilhas_todas.size():
		var pontos: Array = trilhas_todas[ti]
		var meia: float = larguras_todas[ti] * 0.5
		var base := ao_verts.size()
		for i in pontos.size():
			var pt: Vector2 = pontos[i]
			var dir: Vector2
			if i == 0:
				dir = (pontos[1] - pt).normalized()
			elif i == pontos.size() - 1:
				dir = (pt - pontos[i - 1]).normalized()
			else:
				dir = (pontos[i + 1] - pontos[i - 1]).normalized()
			var perp := Vector2(-dir.y, dir.x)
			for par in [[-meia - 0.6, 0.0], [-meia + 0.12, 0.5],
					[meia - 0.12, 0.5], [meia + 0.6, 0.0]]:
				var q: Vector2 = pt + perp * par[0]
				ao_verts.append(Vector3(q.x, 0.02, q.y))
				ao_normais.append(Vector3.UP)
				ao_cores.append(Color(0.14, 0.26, 0.13, par[1]))
		for i in pontos.size() - 1:
			for faixa in 3:
				var b := base + i * 4 + faixa
				ao_indices.append_array(
					[b, b + 1, b + 5, b, b + 5, b + 4])

	# ---- margens das trilhas: tufos/cogumelos/cascalho/flores em
	# ciclo deterministico a cada 1,9 m (lado alternado), arbustos
	# a cada 6,5 m mais afastados; fora das arenas, sem poluir a
	# trilha (deslocamento >= meia largura + 0,45 m).
	var ciclo := ["tufo_grama", "tufo_grama", "cogumelo_solo",
		"tufo_grama", "pedra", "tufo_grama", "flor_solo", "tufo_grama"]
	var n := 0
	var n_arb := 0
	for ti in trilhas_todas.size():
		var pontos: Array = trilhas_todas[ti]
		var meia: float = larguras_todas[ti] * 0.5
		var acumulado := 0.0
		var proximo := 0.95
		var proximo_arb := 3.2
		for i in pontos.size() - 1:
			var a: Vector2 = pontos[i]
			var b: Vector2 = pontos[i + 1]
			var comp := (b - a).length()
			var dir: Vector2 = (b - a).normalized()
			var perp := Vector2(-dir.y, dir.x)
			while proximo < acumulado + comp:
				var centro := a + dir * (proximo - acumulado)
				var lado := 1.0 if n % 2 == 0 else -1.0
				var q := centro + perp * lado * (meia + 0.48)
				var item: String = ciclo[n % ciclo.size()]
				if _margem_livre(q):
					var rot := fmod(n * 137.5, 360.0)
					if item == "tufo_grama":
						var cor_t := Color(0.54, 0.74, 0.54) \
							if n % 4 < 2 else Color(0.74, 0.88, 0.64)
						_inst_margem(item, Vector3(q.x, 0.02, q.y),
							rot, 0.95 + 0.15 * sin(n * 2.3), cor_t)
					elif item == "pedra":
						var nome_p: String = ["pedra_musgo_a",
							"pedra_musgo_b", "pedra_musgo_c"][n % 3]
						_inst_margem(nome_p, Vector3(q.x, 0.0, q.y),
							rot, 0.3, COR_PEDRA)
					elif item == "cogumelo_solo":
						_inst_margem(item, Vector3(q.x, 0.02, q.y),
							rot, 1.1)
					else:
						_inst_margem(item, Vector3(q.x, 0.02, q.y),
							rot, 1.0)
					if n % 3 == 0:
						var q2 := centro - perp * lado * (meia + 0.5)
						if _margem_livre(q2):
							_inst_margem("tufo_grama",
								Vector3(q2.x, 0.02, q2.y), rot + 90.0,
								0.9, Color(0.54, 0.74, 0.54))
				n += 1
				proximo += 1.9
			while proximo_arb < acumulado + comp:
				var centro_a := a + dir * (proximo_arb - acumulado)
				var lado_a := 1.0 if n_arb % 2 == 0 else -1.0
				var qa := centro_a + perp * lado_a * (meia + 1.35)
				if _margem_livre(qa) and _dist_trilha(qa) > 2.3:
					var cor_a := Color(0.5, 0.68, 0.54) \
						if n_arb % 2 == 0 else Color(0.74, 0.88, 0.64)
					_inst_margem("arbusto", Vector3(qa.x, 0, qa.y),
						fmod(n_arb * 111.0, 360.0),
						0.78 + 0.1 * sin(n_arb * 1.7), cor_a, true)
				n_arb += 1
				proximo_arb += 6.5
			acumulado += comp

	# ---- transicao p/ ruina/covil: portal (-19,-4) envolto por
	# arvores maiores que a media (esc 1,45-1,55; media 0,85-1,28),
	# raizes em volumes simples fundidos, rampa/degraus de pedra
	# de leitura clara e soleira no limiar do corredor.
	var grandes := [
		["arvore_carvalho", Vector3(-25.0, 0, -3.2), 24.0, 1.5, false],
		["arvore_pinheiro", Vector3(-11.6, 0, -6.4), 198.0, 1.6, false],
		["arvore_pinheiro", Vector3(-25.6, 0, -8.8), 70.0, 1.55, false],
		["arvore_carvalho", Vector3(-12.2, 0, -12.5), 310.0, 1.45, true],
	]
	for g in grandes:
		var cor_g := Color(0.72, 0.88, 0.58) if g[4] \
			else Color(0.38, 0.58, 0.46)
		_inst(g[0], g[1], g[2], g[3], cor_g)
		tons_copa["claro" if g[4] else "escuro"] += 1
		_colisor(g[1] + Vector3(0, 1.5, 0), Vector3(1.0, 3.0, 1.0))
		_ao_fan(g[1] + Vector3(0, 0.016, 0), 3.3, 0.42)
		ao_contagem["arvores"] += 1
	relatorio["arvores"] = int(relatorio.get("arvores", 0)) + 4
	relatorio["arvores_grandes_portal_covil"] = 4
	_ao_fan(Vector3(-20.5, 0.018, -4), 1.7, 0.45)
	_ao_fan(Vector3(-17.5, 0.018, -4), 1.7, 0.45)
	# raizes das duas arvores da frente, em leque p/ o portal
	for base_arv in [Vector2(-25.0, -3.2), Vector2(-11.6, -6.4)]:
		var rumo: Vector2 = (Vector2(-19, -2.2) - base_arv).normalized()
		for desvio in [-0.5, 0.0, 0.5]:
			var dir_r: Vector2 = rumo.rotated(desvio)
			var rot_r := rad_to_deg(atan2(dir_r.x, dir_r.y))
			var c1: Vector2 = base_arv + dir_r * 1.15
			_caixa_fundida(Vector3(c1.x, 0.1, c1.y),
				Vector3(0.46, 0.26, 2.3), rot_r, Color(0.26, 0.18, 0.12))
			var c2: Vector2 = base_arv + dir_r * 2.75
			_caixa_fundida(Vector3(c2.x, 0.06, c2.y),
				Vector3(0.3, 0.16, 1.5), rot_r, Color(0.32, 0.23, 0.15))
	# rampa de pedra subindo p/ o corredor + 2 degraus transversais
	var pedra := Color(0.38, 0.4, 0.42)
	_quad_fundido(Vector3(-20.9, 0.02, -1.7), Vector3(-17.1, 0.02, -1.7),
		Vector3(-17.1, 0.3, -3.3), Vector3(-20.9, 0.3, -3.3), pedra)
	_quad_fundido(Vector3(-20.9, 0.0, -1.7), Vector3(-20.9, 0.02, -1.7),
		Vector3(-20.9, 0.3, -3.3), Vector3(-20.9, 0.0, -3.3),
		pedra.darkened(0.25))
	_quad_fundido(Vector3(-17.1, 0.02, -1.7), Vector3(-17.1, 0.0, -1.7),
		Vector3(-17.1, 0.0, -3.3), Vector3(-17.1, 0.3, -3.3),
		pedra.darkened(0.15))
	_caixa_fundida(Vector3(-19, 0.12, -2.2), Vector3(3.8, 0.1, 0.34),
		0, Color(0.47, 0.49, 0.51))
	_caixa_fundida(Vector3(-19, 0.21, -2.78), Vector3(3.8, 0.1, 0.34),
		0, Color(0.47, 0.49, 0.51))
	_inst("soleira_pedra", Vector3(-19, 0.02, -4.3), 0, 1.15,
		COR_SOLEIRA, false)
	# rochas+cogumelos e arbustos flanqueando a entrada (sem fechar
	# a passagem: vaos livres >= 5 m entre colisores)
	for item in [[Vector3(-22.7, 0, -0.9), 40.0, 0.85],
			[Vector3(-15.3, 0, -0.9), 210.0, 0.8]]:
		_inst("rochas_cogumelos", item[0], item[1], item[2])
		_colisor(item[0] + Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 1.0))
	for i in 4:
		var pos_arb: Vector3 = [Vector3(-22.4, 0, -4.8),
			Vector3(-15.6, 0, -4.8), Vector3(-23.8, 0, -0.8),
			Vector3(-14.2, 0, -0.8)][i]
		_inst("arbusto", pos_arb, i * 97.0, 0.95,
			Color(0.5, 0.68, 0.54) if i % 2 == 0 \
			else Color(0.74, 0.88, 0.64))
	for pos_cog in [Vector3(-22.2, 0.02, -2.0), Vector3(-21.6, 0.02, -3.4),
			Vector3(-15.8, 0.02, -2.0), Vector3(-16.4, 0.02, -3.4),
			Vector3(-23.1, 0.02, -4.2), Vector3(-14.9, 0.02, -4.2)]:
		_inst("cogumelo_solo", pos_cog, pos_cog.x * 37.0, 1.25,
			Color.WHITE, false)
	_montar_dungeons_1a3()
	_montar_feixes()
	_finalizar_fundida()


# --------------------------------- dungeons 1-3 (chao/vertical/props)
func _mancha(centro: Vector3, raio: float, cor: Color, fase: float,
		escala_z := 0.78) -> void:
	# mancha de solo irregular (lobos suaves deterministicos) na
	# superficie transparente com alfa desvanecendo p/ a borda +
	# textura detalhe_solo: antes era leque opaco de cor chapada
	# sem UV/textura e lia como mancha sem textura (Marcelo
	# 2026-12-28). Amplitude reduzida (estrela -> lobo organico).
	var seg := 28
	var aneis := [[0.0, 0.8], [0.58, 0.62], [0.86, 0.3], [1.0, 0.0]]
	for i in seg:
		var a0 := TAU * float(i) / seg
		var a1 := TAU * float(i + 1) / seg
		var f0 := 1.0 + 0.1 * sin(i * 2.9 + fase) \
			+ 0.05 * sin(i * 5.7 + fase * 2.0)
		var f1 := 1.0 + 0.1 * sin((i + 1) * 2.9 + fase) \
			+ 0.05 * sin((i + 1) * 5.7 + fase * 2.0)
		var var_i := 0.93 + 0.11 * (0.5 + 0.5 * sin(i * 3.7 + fase * 1.3))
		for k in aneis.size() - 1:
			var pts := []
			for par in [[a0, f0], [a1, f1]]:
				for anel in [aneis[k], aneis[k + 1]]:
					var p := centro + Vector3(
						cos(par[0]) * raio * par[1] * anel[0], 0,
						sin(par[0]) * raio * par[1] * anel[0] * escala_z)
					pts.append([p, anel[1]])
			var base := ao_verts.size()
			for idx in [0, 2, 3, 0, 3, 1]:
				ao_verts.append(pts[idx][0])
				ao_normais.append(Vector3.UP)
				var c := cor * var_i * 1.42  # compensa alfa+textura
				c.a = pts[idx][1]
				ao_cores.append(c)
			ao_indices.append_array([base, base + 1, base + 2,
				base + 3, base + 4, base + 5])


func _terraco(centro: Vector3, tam: Vector2, altura: float,
		rot_y: float, lado_rampa: float) -> void:
	# desnivel suave: plato de terra/grama + rampa de leitura clara
	# num lado (lado_rampa = direcao local +x/-x da rampa), colisao
	# continua (plato nao bloqueante + rampa inclinada + bordas
	# laterais baixas bloqueantes fora da rampa). Sem draw novo
	# (malha fundida) e fora das trilhas/rotas principais.
	var cor_topo := Color(0.42, 0.55, 0.36)
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	var cor_lado := Color(0.52, 0.42, 0.3)
	_caixa_fundida(centro + Vector3(0, altura * 0.5, 0),
		Vector3(tam.x, altura, tam.y), rot_y, cor_topo)
	# topo pintado gasto no centro
	var topo := centro + Vector3(0, altura + 0.012, 0)
	var ht := Vector2(tam.x, tam.y) * 0.5
	_quad_fundido(centro + b * Vector3(-ht.x, altura + 0.006, -ht.y),
		centro + b * Vector3(ht.x, altura + 0.006, -ht.y),
		centro + b * Vector3(ht.x, altura + 0.006, ht.y),
		centro + b * Vector3(-ht.x, altura + 0.006, ht.y),
		Color(0.46, 0.58, 0.38))
	_mancha(topo, tam.x * 0.34, Color(0.45, 0.5, 0.36), centro.x)
	# rampa: quad inclinado do chao a borda do plato + laterais
	var larg_rampa := 2.3
	var comp_rampa := 2.6
	var x0 := lado_rampa * tam.x * 0.5
	var x1 := lado_rampa * (tam.x * 0.5 + comp_rampa)
	var cantos_rampa := []
	for par in [[x0, altura, -larg_rampa * 0.5],
			[x0, altura, larg_rampa * 0.5],
			[x1, 0.02, larg_rampa * 0.5],
			[x1, 0.02, -larg_rampa * 0.5]]:
		cantos_rampa.append(centro + b * Vector3(par[0], par[1], par[2]))
	_quad_fundido(cantos_rampa[0], cantos_rampa[1], cantos_rampa[2],
		cantos_rampa[3], Color(0.54, 0.48, 0.36))
	for sinal in [-1.0, 1.0]:
		var a := centro + b * Vector3(x0, altura,
			sinal * larg_rampa * 0.5)
		var c := centro + b * Vector3(x1, 0.02,
			sinal * larg_rampa * 0.5)
		var d := centro + b * Vector3(x0, 0.0,
			sinal * larg_rampa * 0.5)
		_quad_fundido(a, c, d, d, cor_lado.darkened(0.15))
	# colisoes: plato (chao elevado) + rampa inclinada continua
	_colisor(centro + Vector3(0, altura - 0.1, 0),
		Vector3(tam.x, 0.2, tam.y), rot_y, false)
	var meio_rampa := centro + b * Vector3((x0 + x1) * 0.5,
		altura * 0.5, 0)
	var ang_rampa := rad_to_deg(atan2(altura, comp_rampa))
	_colisor(meio_rampa, Vector3(comp_rampa + 0.4, 0.16, larg_rampa),
		rot_y, false, -lado_rampa * ang_rampa)
	# bordas sem rampa: mureta de terra baixa bloqueante (leitura
	# de desnivel, nao cerca) nos 3 lados restantes
	for lado in [[0.0, -tam.y * 0.5, tam.x, 0.35],
			[0.0, tam.y * 0.5, tam.x, 0.35],
			[-lado_rampa * tam.x * 0.5, 0.0, 0.35, tam.y]]:
		var pos_b := centro + b * Vector3(lado[0], altura * 0.5, lado[1])
		_colisor(pos_b, Vector3(lado[2], altura + 0.3, lado[3]),
			rot_y, true)
	_ao_fan(centro + Vector3(0, 0.018, 0), tam.x * 0.55, 0.18, 20)


func _emblema(pos: Vector3, rot_y: float, cor: Color) -> void:
	# emblema do estandarte: losango fundido nos dois lados do pano
	# (pano local estende +x a partir do mastro, frente +z), sem
	# emissivo e sem draw novo.
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	for lado_z in [0.1, -0.1]:
		for escala_e in [1.0, 0.55]:
			var cor_e := cor if escala_e == 1.0 \
				else cor.darkened(0.45)
			var c := Vector3(0.46, 2.25, lado_z)
			var pts := []
			for par in [[0.0, 0.42], [0.3, 0.0], [0.0, -0.42],
					[-0.3, 0.0]]:
				pts.append(pos + b * (c + Vector3(par[0] * escala_e,
					par[1] * escala_e, 0)))
			_quad_fundido(pts[0], pts[1], pts[2], pts[3], cor_e)


func _cerca_quebrada(centro: Vector3, rot_y: float, n: int,
		fase: float) -> void:
	# cerca quebrada fundida: postes de altura variada + travessas
	# caidas/faltando (historia sem peca nova nem draw novo)
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	var madeira := Color(0.36, 0.26, 0.17)
	for i in n:
		var h := 0.85 + 0.35 * sin(i * 2.1 + fase)
		if i % 4 == 3:
			h *= 0.45  # poste quebrado
		var local := Vector3((i - (n - 1) * 0.5) * 0.85, h * 0.5, 0)
		_caixa_fundida(centro + b * local, Vector3(0.14, h, 0.14),
			rot_y, madeira)
	for nivel in [0.42, 0.78]:
		for i in n - 1:
			if (i + int(nivel * 10.0)) % 3 == 2:
				continue  # travessa faltando
			var local2 := Vector3((i - (n - 2) * 0.5) * 0.85,
				nivel, 0.09)
			_caixa_fundida(centro + b * local2,
				Vector3(0.9, 0.11, 0.06), rot_y,
				madeira.darkened(0.12))


func _pilha_lenha(centro: Vector3, rot_y: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	for camada in 3:
		for i in 3 - camada:
			var local := Vector3((i - (2 - camada) * 0.5) * 0.34,
				0.16 + camada * 0.3, 0)
			_caixa_fundida(centro + b * local,
				Vector3(0.3, 0.3, 1.25), rot_y,
				Color(0.4, 0.29, 0.19) if camada % 2 == 0
				else Color(0.34, 0.24, 0.16))


func _sacos(centro: Vector3, rot_y: float) -> void:
	for par in [[0.0, 0.0, 0.62], [0.55, 0.25, 0.5], [0.24, -0.4, 0.44]]:
		_caixa_fundida(centro + Vector3(par[0], par[2] * 0.5, par[1]),
			Vector3(par[2], par[2], par[2] * 0.9), rot_y + par[0] * 60.0,
			Color(0.52, 0.44, 0.32))


func _ossos(centro: Vector3, fase: float) -> void:
	# ossos espalhados (covil): caixas claras finas deterministicas
	for i in 7:
		var ang := fase + i * 0.9
		var pos := centro + Vector3(cos(ang) * (0.3 + 0.14 * i),
			0.06, sin(ang) * (0.3 + 0.11 * i))
		_caixa_fundida(pos, Vector3(0.09, 0.09, 0.55 + 0.08 * (i % 3)),
			rad_to_deg(ang) + 30.0, Color(0.82, 0.79, 0.7))


func _montar_dungeons_1a3() -> void:
	# ---- 1. chao pintado: manchas de intencao sobre clareiras,
	# arena/campamento (quebra disco chapado e piso repetido)
	var manchas := [
		[Vector3(0, 0.062, 8), 1.9, Color(0.5, 0.54, 0.38), 1.1],
		[Vector3(-2.2, 0.06, 10.5), 1.7, Color(0.42, 0.52, 0.38), 2.4],
		[Vector3(2.4, 0.06, 5.6), 1.5, Color(0.46, 0.52, 0.38), 4.0],
		[Vector3(0, 0.062, 31.5), 2.1, Color(0.5, 0.54, 0.38), 0.4],
		[Vector3(-13, 0.062, 11), 2.2, Color(0.48, 0.52, 0.38), 3.1],
		[Vector3(15, 0.062, 20), 2.2, Color(0.48, 0.52, 0.38), 5.2],
		[Vector3(-19, 0.06, -5.5), 2.6, Color(0.44, 0.5, 0.38), 2.0],
	]
	for m in manchas:
		_mancha(m[0], m[1], m[2], m[3])
	# piso da arena/corredor do covil: musgo nas bordas/sombra,
	# centro gasto onde o lobo patrulha (y sobre o piso y=0)
	for m in [[Vector3(-23.5, 0.058, -22.5), 2.4,
			Color(0.42, 0.54, 0.4), 1.7],
			[Vector3(-14.5, 0.058, -13.5), 2.0,
			Color(0.44, 0.56, 0.4), 3.9],
			[Vector3(-19, 0.056, -16), 3.0,
			Color(0.56, 0.54, 0.45), 0.9],
			[Vector3(-19, 0.056, -8), 1.9,
			Color(0.54, 0.52, 0.43), 5.5],
			[Vector3(-22, 0.058, -12), 1.6,
			Color(0.42, 0.54, 0.4), 2.8]]:
		_mancha(m[0], m[1], m[2], m[3])
	# terra do acampamento: gasto em volta da fogueira/tendas
	for m in [[ACAMP + Vector3(-1.2, 0.07, 1.0), 2.4,
			Color(0.54, 0.48, 0.36), 1.2],
			[ACAMP + Vector3(-4.2, 0.068, -1.2), 1.8,
			Color(0.52, 0.46, 0.35), 3.3],
			[ACAMP + Vector3(4.4, 0.068, -0.8), 1.8,
			Color(0.52, 0.46, 0.35), 4.6],
			[ACAMP + Vector3(0, 0.066, 6.4), 2.0,
			Color(0.5, 0.45, 0.34), 0.2]]:
		_mancha(m[0], m[1], m[2], m[3])

	# ---- 2. verticalidade: 3 terracos com rampa fora das rotas
	_terraco(Vector3(-17.5, 0, 8.0), Vector2(6.0, 4.6), 0.55, 12.0, 1.0)
	_terraco(Vector3(20.5, 0, 16.5), Vector2(5.6, 4.4), 0.7, -14.0, -1.0)
	_terraco(Vector3(7.5, 0, 13.0), Vector2(5.0, 4.0), 0.45, 20.0, -1.0)
	relatorio["terracos"] = [
		{"centro": [-17.5, 8.0], "altura_m": 0.55},
		{"centro": [20.5, 16.5], "altura_m": 0.7},
		{"centro": [7.5, 13.0], "altura_m": 0.45}]
	# muros da ruina com altura quebrada: segmentos baixos sobre o
	# topo norte/leste (escala y variada, fundidos no grupo dungeon
	# existente do quadrante — sem draw novo)
	var topos := [[-4.0, -6.0, 0.0, 0.5], [0.0, -6.0, 0.0, 0.32],
		[4.0, -6.0, 0.0, 0.62], [6.0, -2.0, -90.0, 0.42],
		[6.0, 2.0, -90.0, 0.58], [-6.0, 0.0, 90.0, 0.38]]
	for t in topos:
		_inst("parede_quebrada_raizes",
			COVIL + Vector3(t[0], 2.82, t[1]), t[2], 1.0,
			Color(0.92, 0.94, 0.9), true,
			Vector3(1.0, t[3], 1.0))

	# ---- 3. props com historia (fundidos = 0 draws; GLB so onde
	# o grupo do quadrante ja existe)
	# entrada/bifurcacao/clareiras: cerca, lenha, sacos, barris
	_cerca_quebrada(Vector3(-4.6, 0, 28.5), 24.0, 6, 1.0)
	_cerca_quebrada(Vector3(4.8, 0, 15.5), -38.0, 5, 3.0)
	_cerca_quebrada(Vector3(-10.5, 0, 16.5), 62.0, 5, 5.0)
	_pilha_lenha(Vector3(3.9, 0, 30.8), 18.0)
	_pilha_lenha(ACAMP + Vector3(5.9, 0.06, 1.8), -30.0)
	_pilha_lenha(Vector3(-15.8, 0.55, 7.2), 40.0)  # topo do terraco SW
	_sacos(Vector3(-3.8, 0, 31.8), 12.0)
	_sacos(Vector3(3.4, 0, 9.8), -20.0)
	_sacos(ACAMP + Vector3(-6.0, 0.06, 3.4), 30.0)
	_ossos(Vector3(-16.8, 0, -3.4), 0.7)
	_ossos(COVIL + Vector3(4.6, 0.02, 4.8), 2.9)
	_ossos(Vector3(-21.5, 0, -0.6), 4.4)
	# barris/caixotes/bau extras nos pontos de historia
	for item in [["barril", Vector3(-4.3, 0, 10.6), 30.0],
			["caixote", Vector3(-3.6, 0, 11.3), -14.0],
			["barril", Vector3(18.9, 0.7, 15.6), 70.0],
			["caixote", Vector3(7.9, 0.45, 12.4), 22.0],
			["bau_dungeon", Vector3(-17.2, 0.55, 9.0), -24.0],
			["barril", ACAMP + Vector3(6.3, 0.06, -5.4), 44.0],
			["caixote", ACAMP + Vector3(-6.2, 0.06, -5.0), 8.0]]:
		_inst(item[0], item[1], item[2])
		_colisor(item[1] + Vector3(0, 0.45, 0),
			Vector3(0.85, 0.9, 0.85), item[2])
	# emblema nos estandartes (entrada verde, acampamento hostil)
	_emblema(Vector3(-3.6, 0, 34.6), 12.0, Color(0.92, 0.85, 0.62))
	_emblema(Vector3(3.6, 0, 34.6), 168.0, Color(0.92, 0.85, 0.62))
	_emblema(ACAMP + Vector3(-2.35, 0, 8.9), 12.0,
		Color(0.95, 0.88, 0.66))
	_emblema(ACAMP + Vector3(2.35, 0, 8.9), 168.0,
		Color(0.95, 0.88, 0.66))
	relatorio["dungeons_1a3"] = {
		"chao": "pintura por vertice grade 2 m (terra pisada nas "
			+ "trilhas, falhada nas ruinas, musgo norte/bordas, "
			+ "centro gasto clareiras) + manchas fundidas arena/"
			+ "acampamento/clareiras",
		"verticalidade": "3 terracos 0,45-0,7 m com rampa/colisao "
			+ "continua fora das rotas + 6 topos de muro altura "
			+ "quebrada no covil",
		"props": "3 cercas quebradas, 3 pilhas de lenha, 3 grupos "
			+ "de sacos, ossos x3, barris/caixotes/bau extras, "
			+ "emblema losango nos 4 estandartes (fundidos, "
			+ "0 draws novos; GLB fundidos por quadrante)",
	}


func _margem_livre(q: Vector2) -> bool:
	if absf(q.x) > 35.0 or q.y > 33.0 or q.y < -35.0:
		return false
	if q.y < -25.9 and absf(q.x) < 8.7:
		return false  # macico/aproche da mina
	if absf(q.x) < 1.7 and q.y < -21.5:
		return false  # leito do trilho da mina
	if _dist_trilha(q) < 1.35:
		return false
	if q.x > -27.0 and q.x < -11.0 and q.y > -26.0 and q.y < -1.2:
		return false
	if Vector2(q.x - ACAMP.x, q.y - ACAMP.z).length() < 9.8:
		return false
	return true


# ------------------------------------------------- encosta/portal mina
## Macico da mina na borda norte (kit-encosta-mina, pecas copiadas
## intactas p/ pecas/). Grade 2 m: portal origem (0,-29), frente
## z=-28, vao livre 6,00x2,99 m centrado x=0, corpo x-8..8 x
## z-36..-30 + frente z-30..-28. Canto oeste da frente RECUADO
## (entalhe x-8..-6/z-30..-28 com arvore grande): com canto cheio
## a folga arena do covil -> macico seria 5,0 m (< 6,0 exigidos);
## com entalhe, 6,40 m. Leste folga paliçada -> macico 6,67 m.
## Altura variada: ombros baixos (2,52) com terraco de planalto,
## laterais alta->baixa com terraco, fundos/cantos altos (3,97),
## planalto tampa 2 fileiras + arvores no topo. Trilho alinhado
## ao vao (trechos z-26/-28/-30 entrando no tunel, ponta quebrada
## z-24 ao sul), lanternas flanqueando (2 omni, maximo), tochas
## internas so emissivas (sem omni). Fundido por setor/material:
## setor 1 sem-emissivo (sombra ON) +
## setor 1 nucleo emissivo lanterna/tocha (sombra OFF, postes
## finos) = 2 draws (+1 sombra); trilho inteiro no setor 1.
## Canto interno do kit nao usado (entalhe aberto p/ folga;
## reservado p/ interior). Ouro/ambar ausentes: dentro da mina.
func _mina_inst(peca: String, pos: Vector3, rot_y := 0.0,
		emissivo := false, escala := 1.0) -> void:
	mina_instancias.append({"peca": peca, "pos": pos, "rot": rot_y,
		"emissivo": emissivo, "escala": escala})
	contagem[peca] = int(contagem.get(peca, 0)) + 1


func _mina_colisor_tile(pos: Vector3, altura: float) -> void:
	_colisor(pos + Vector3(0, altura * 0.5, 0),
		Vector3(2, altura, 2))


func _montar_mina() -> void:
	# ITENS 1-2 (2026-12-29) silhueta + historia: ombros com altura
	# variada DE VERDADE (oeste baixo 2,52 m com terraco x leste
	# ALTO 3,97 m), contraforte diagonal no ombro leste, planalto
	# em degraus com pico, arvores maiores quebrando o topo e
	# props de historia na entrada (modulos novos do kit, fundidos
	# na malha da mina = 0 draws novos). Portal/vao 6,00x2,99 m,
	# acesso e colisoes do portal intactos; props fora do vao e
	# folgas >= 6,0 m medidas na auditoria (mina.itens_1_2).
	# frente z=-29 (frente das pecas z=-28): portal + ombro oeste
	# baixo c/ terraco + ombro leste alto + canto leste; entalhe
	# oeste aberto (folga do covil)
	_mina_inst("portal_mina", MINA_PORTAL)
	# Fase 2: portal ABERTO — sem colisor no vao; E/botao
	# junto ao portal ou fundo do tunel (z < -30,6) entra
	# na mina via loading (ver _entrar_mina).
	_mina_inst("encosta_baixa", Vector3(-5, 0, -29))
	_mina_inst("encosta_alta", Vector3(5, 0, -29))
	_mina_inst("canto_externo", Vector3(7, 0, -29), 0)
	_mina_inst("planalto_topo", Vector3(-5, 2.58, -29), 90)
	_mina_inst("planalto_topo", Vector3(5, 3.68, -29), 270)
	_mina_colisor_tile(Vector3(-5, 0, -29), 2.3)
	_mina_colisor_tile(Vector3(5, 0, -29), 3.75)
	_mina_colisor_tile(Vector3(7, 0, -29), 3.75)
	# contraforte diagonal encostado no ombro leste alto: cunha de
	# estratos 3,35 m descendo p/ a ponta sul, girado -14 graus
	# (diagonal na leitura de longe, nao bloco retangular)
	_mina_inst("contraforte_encosta", Vector3(5.4, 0.03, -27.65), -14)
	_colisor(Vector3(5.4, 1.65, -27.65), Vector3(1.85, 3.3, 2.1), -14)
	# laterais x=+-7: oeste canto (canto do entalhe) -> baixa;
	# leste alta -> baixa; terraco de planalto sobre as baixas
	_mina_inst("canto_externo", Vector3(-7, 0, -31), 270)
	_mina_inst("encosta_alta", Vector3(7, 0, -31), 90)
	_mina_inst("encosta_baixa", Vector3(-7, 0, -33), 270)
	_mina_inst("encosta_baixa", Vector3(7, 0, -33), 90)
	_mina_inst("planalto_topo", Vector3(-7, 2.58, -33), 180)
	_mina_inst("planalto_topo", Vector3(7, 2.58, -33), 0)
	_mina_colisor_tile(Vector3(-7, 0, -31), 3.75)
	_mina_colisor_tile(Vector3(7, 0, -31), 3.75)
	_mina_colisor_tile(Vector3(-7, 0, -33), 2.3)
	_mina_colisor_tile(Vector3(7, 0, -33), 2.3)
	# fundos z=-35: fileira alta + cantos (fechamento na borda)
	for fx in [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]:
		_mina_inst("encosta_alta", Vector3(fx, 0, -35), 180)
		_mina_colisor_tile(Vector3(fx, 0, -35), 3.75)
	_mina_inst("canto_externo", Vector3(-7, 0, -35), 180)
	_mina_inst("canto_externo", Vector3(7, 0, -35), 90)
	_mina_colisor_tile(Vector3(-7, 0, -35), 3.75)
	_mina_colisor_tile(Vector3(7, 0, -35), 3.75)
	# planalto tampa EM DEGRAUS (item 1): alturas variadas por
	# tile (frente 3,30-3,70, fundo 3,34-3,85, pico a noroeste do
	# centro) + 2 mesas empilhadas menores - a linha do topo nao
	# le mais laje retangular plana na panoramica
	var planalto := [
		[-5.0, 3.30, -31.0, 0.0], [-3.045, 3.48, -30.97, 90.0],
		[-1.045, 3.70, -30.97, 180.0], [0.955, 3.58, -30.97, 270.0],
		[2.955, 3.38, -30.97, 0.0], [5.0, 3.30, -31.0, 90.0],
		[-5.0, 3.40, -33.0, 180.0], [-3.0, 3.60, -33.0, 270.0],
		[-1.0, 3.85, -33.0, 0.0], [1.0, 3.66, -33.0, 90.0],
		[3.0, 3.46, -33.0, 180.0], [5.0, 3.34, -33.0, 270.0]]
	for pl in planalto:
		_mina_inst("planalto_topo", Vector3(pl[0], pl[1], pl[2]),
			pl[3])
		# tampa sobre o tunel/interior: fisica sim, BFS nao bloqueia
		_colisor(Vector3(pl[0], pl[1] + 0.05, pl[2]),
			Vector3(2, 0.5, 2), 0, false)
	_mina_inst("planalto_topo", Vector3(-1.0, 4.08, -33.1), 40,
		false, 0.72)
	_mina_inst("planalto_topo", Vector3(2.9, 3.62, -31.2), 120,
		false, 0.6)
	_colisor(Vector3(-1.0, 4.2, -33.1), Vector3(1.5, 0.5, 1.5), 0,
		false)
	# colisores do portal (caixas do kit, construir.py:colisao);
	# viga/teto/maos-francesas acima da cabeca: bloqueia=false
	# (BFS/movimento passam por baixo; caixa fisica permanece)
	var portal_col := [
		[Vector3(-3.5, 1.94, -30.0), Vector3(1, 3.88, 4), true],
		[Vector3(3.5, 1.94, -30.0), Vector3(1, 3.88, 4), true],
		[Vector3(0, 3.225, -28.25), Vector3(6.7, 0.45, 0.6), false],
		[Vector3(0, 3.15, -30.19), Vector3(6.32, 0.28, 3.26), false],
		[Vector3(0, 1.89, -31.91), Vector3(8, 3.78, 0.18), true],
		[Vector3(-2.675, 2.77, -28.18), Vector3(0.65, 0.7, 0.3),
			false],
		[Vector3(2.675, 2.77, -28.18), Vector3(0.65, 0.7, 0.3),
			false]]
	for c in portal_col:
		_colisor(c[0], c[1], 0, c[2])
	# trilho alinhado ao vao + ponta quebrada ao sul (sem colisor:
	# transponivel, topo 0,19 m)
	for tz in [-26.0, -28.0, -30.0]:
		_mina_inst("trilho_trecho", Vector3(0, 0.02, tz))
	_mina_inst("trilho_ponta", Vector3(0, 0.02, -24.0))
	# lanternas flanqueando a entrada + 2 omni (maximo da mina)
	for lado in [-1.0, 1.0]:
		var lp := Vector3(lado * 3.6, 0, -26.9)
		_mina_inst("lanterna_poste", lp, 0, true)
		_colisor(lp + Vector3(0, 1.49, 0), Vector3(0.6, 2.98, 0.6))
		var omni := OmniLight3D.new()
		omni.light_color = Color(1.0, 0.72, 0.38)
		omni.light_energy = 0.25
		omni.omni_range = 6.0
		omni.omni_attenuation = 1.15
		omni.position = lp + Vector3(0, 2.45, 0.35)
		add_child(omni)
		mina_luzes.append(omni)
	# tochas internas do tunel: emissivo isolado, SEM omni extra
	_mina_inst("tocha_parede", Vector3(2.98, 1.85, -29.35), 270, true)
	_mina_inst("tocha_parede", Vector3(-2.98, 1.85, -29.35), 90, true)
	_colisor(Vector3(2.85, 2.26, -29.35), Vector3(0.5, 1.5, 0.52))
	_colisor(Vector3(-2.85, 2.26, -29.35), Vector3(0.5, 1.5, 0.52))
	# ---- item 2: historia na entrada (modulos novos do kit
	# .bbmodel+.glb, fundidos na mina = 0 draws; minerio comum
	# pedra/cascalho, ouro/ambar reservados dentro da mina).
	# Vagonete carregado descarrilado encostado no lado leste do
	# trilho (passagem oeste livre p/ o vao), caixotes a leste,
	# barris a oeste, placa torta guiando pelo ramal e escoras/
	# viga caida encostadas no ombro oeste baixo. Offsets y
	# anti-coplanar desencontrados. Folgas medidas na auditoria.
	_mina_inst("vagonete_mina", Vector3(0.35, 0.055, -25.15), -8)
	_colisor(Vector3(0.35, 0.72, -25.15), Vector3(1.5, 1.45, 2.9),
		-8)
	_mina_inst("caixotes_minerio", Vector3(5.0, 0.015, -24.7), -16)
	_colisor(Vector3(5.0, 0.85, -24.7), Vector3(1.9, 1.7, 1.6), -16)
	_mina_inst("barris_minerio", Vector3(-4.65, 0.02, -23.95), 14)
	_colisor(Vector3(-4.65, 0.58, -23.95), Vector3(2.0, 1.15, 2.1),
		14)
	_mina_inst("placa_mina_torta", Vector3(3.7, 0.025, -22.9), 14)
	_colisor(Vector3(3.7, 0.95, -22.9), Vector3(1.7, 1.9, 0.8), 14)
	_mina_inst("escoras_viga_caida", Vector3(-4.5, 0.035, -27.15),
		28)
	_colisor(Vector3(-4.5, 0.98, -27.15), Vector3(2.3, 1.95, 2.4),
		28)
	# arvores de entorno: topo do planalto (sem colisor, fora de
	# alcance) + grande no entalhe oeste + arbusto no terraco leste
	# arvores MAIORES quebrando a linha do topo (item 1: esc
	# 0,80-1,18 contra 0,60-0,72 antes, alturas de base seguindo
	# os degraus do planalto, uma no pico e uma na borda oeste)
	var topo := [
		["arvore_pinheiro", Vector3(-4.7, 3.62, -33.5), 40.0, 1.05,
			Color(0.4, 0.6, 0.5)],
		["arvore_carvalho", Vector3(4.9, 3.55, -31.3), 210.0, 0.92,
			Color(0.72, 0.88, 0.58)],
		["arvore_pinheiro", Vector3(-0.9, 4.02, -33.7), 130.0, 1.18,
			Color(0.38, 0.58, 0.46)],
		["arvore_carvalho", Vector3(-6.3, 2.75, -30.6), 75.0, 0.88,
			Color(0.72, 0.88, 0.58)],
		["arvore_pinheiro", Vector3(6.6, 3.7, -33.2), 300.0, 1.0,
			Color(0.4, 0.6, 0.5)],
		["arvore_carvalho", Vector3(1.8, 3.8, -32.6), 160.0, 0.8,
			Color(0.72, 0.88, 0.58)]]
	for a in topo:
		_inst(a[0], a[1], a[2], a[3], a[4])
		tons_copa["claro" if a[4].r > 0.6 else "escuro"] += 1
	_inst("arvore_carvalho", Vector3(-7.2, 0, -28.6), 75.0, 1.55,
		Color(0.4, 0.6, 0.5))
	tons_copa["escuro"] += 1
	_colisor(Vector3(-7.2, 1.5, -28.6), Vector3(1.0, 3.0, 1.0))
	_ao_fan(Vector3(-7.2, 0.016, -28.6), 2.0, 0.42)
	ao_contagem["arvores"] += 1
	_inst("arbusto", Vector3(7.0, 2.92, -33.0), 160.0, 1.15,
		Color(0.5, 0.68, 0.54))
	_inst("arbusto", Vector3(-5.0, 2.85, -29.2), 40.0, 1.0,
		Color(0.74, 0.88, 0.64))
	relatorio["arvores"] = int(relatorio.get("arvores", 0)) + 7
	# AO de contato na base da frente/laterais (leque fundido)
	for ax in [-5.0, 5.0, 7.0]:
		_ao_fan(Vector3(ax, 0.018, -27.6), 1.6, 0.4)
	_ao_fan(Vector3(8.4, 0.018, -32.0), 1.8, 0.4)
	_fundir_mina()


func _fundir_mina() -> void:
	# 1 malha por setor/material: sem-emissivo (emissao desligada
	# na cena) x nucleo lanterna/tocha (emissivo do kit contido)
	var base_mat := (_malhas_de("portal_mina")[0] as Mesh) \
		.surface_get_material(0) as BaseMaterial3D
	mina_mat_sem_emissivo = base_mat.duplicate() as BaseMaterial3D
	mina_mat_sem_emissivo.emission_enabled = false
	mina_mat_sem_emissivo.texture_mipmap_bias = -0.5
	var em_mat := (_malhas_de("lanterna_poste")[0] as Mesh) \
		.surface_get_material(0) as BaseMaterial3D
	mina_mat_emissivo = em_mat.duplicate() as BaseMaterial3D
	mina_mat_emissivo.emission_enabled = true
	mina_mat_emissivo.emission_energy_multiplier = 0.9
	mina_mat_emissivo.texture_mipmap_bias = -0.5
	var grupos := {}  # "setor|emissivo" -> arrays
	for inst in mina_instancias:
		var pos: Vector3 = inst["pos"]
		var chave := str(_setor(pos)) + "|" + str(inst["emissivo"])
		if not grupos.has(chave):
			grupos[chave] = {"verts": PackedVector3Array(),
				"normais": PackedVector3Array(),
				"uvs": PackedVector2Array(),
				"indices": PackedInt32Array(),
				"emissivo": inst["emissivo"],
				"setor": _setor(pos)}
		var g: Dictionary = grupos[chave]
		var tr := Transform3D(Basis(Vector3.UP,
			deg_to_rad(float(inst["rot"]))).scaled(
			Vector3.ONE * float(inst.get("escala", 1.0))), pos)
		var matriz_normal := tr.basis.inverse().transposed()
		for malha in _malhas_de(inst["peca"]):
			mina_tris += _tris_malha(malha)
			for si in (malha as Mesh).get_surface_count():
				var fonte := (malha as Mesh).surface_get_arrays(si)
				var verts: PackedVector3Array = g["verts"]
				var normais: PackedVector3Array = g["normais"]
				var uvs: PackedVector2Array = g["uvs"]
				var indices: PackedInt32Array = g["indices"]
				var base := verts.size()
				for v in fonte[Mesh.ARRAY_VERTEX]:
					verts.append(tr * v)
				for nv in fonte[Mesh.ARRAY_NORMAL]:
					normais.append(
						(matriz_normal * nv).normalized())
				uvs.append_array(fonte[Mesh.ARRAY_TEX_UV])
				for idx in fonte[Mesh.ARRAY_INDEX]:
					indices.append(base + idx)
	for chave in grupos:
		var g: Dictionary = grupos[chave]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["verts"]
		arrays[Mesh.ARRAY_NORMAL] = g["normais"]
		arrays[Mesh.ARRAY_TEX_UV] = g["uvs"]
		arrays[Mesh.ARRAY_INDEX] = g["indices"]
		var malha_f := ArrayMesh.new()
		malha_f.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
			arrays)
		malha_f.surface_set_material(0, mina_mat_emissivo
			if g["emissivo"] else mina_mat_sem_emissivo)
		var mi := MeshInstance3D.new()
		mi.name = "mina_fundida_" + chave.replace("|", "_")
		mi.mesh = malha_f
		# sombra so no macico (setor 1 sem-emissivo); trilho baixo
		# e postes finos sem passe de sombra (orcamento)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
			if int(g["setor"]) == 1 and not g["emissivo"] \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4.1, 0, -29.7),
			Vector3(8.2, 3.2, 3.4)) if g["emissivo"] else AABB(
			Vector3(-8.6, -0.3, -36.1), Vector3(17.2, 5.4, 14.6))
		add_child(mi)
		mina_desenhos += 1


# ------------------------------------------------------------- rochas
## Nos de coleta comuns na floresta (kit-rochas-minerais ~9,0/10,
## pecas copiadas intactas). Ouro/ambar NAO espalhados: reservados
## p/ a area de mineracao dentro da mina (futuro, ordem do
## Marcelo). Fundidos por setor/estado com rebuild na troca
## intacto<->esgotado (1 draw + sombra por setor ocupado);
## compensacao de draws fundindo as copas por setor. Coleta:
## tecla U com picareta placeholder, golpes contados por tipo,
## recurso placeholder contado, respawn 90 s placeholder. Sem
## objetivo/economia final. Comum nao tem esgotado proprio no kit:
## usa o esgotado generico do carvao com tom quente (documentado).
const ROCHA_DEF := {
	"comum": {"nome": "Rocha comum", "recurso": "pedra",
		"rotulo": "Pedra", "golpes": 3,
		"esgotado": "veio_carvao_esgotado"},
	"carvao": {"nome": "Veio de carvão", "recurso": "carvao",
		"rotulo": "Carvão", "golpes": 4,
		"esgotado": "veio_carvao_esgotado"},
	"cobre": {"nome": "Veio de cobre", "recurso": "cobre",
		"rotulo": "Cobre", "golpes": 5,
		"esgotado": "veio_cobre_esgotado"},
	"ferro": {"nome": "Veio de ferro", "recurso": "ferro",
		"rotulo": "Ferro", "golpes": 6,
		"esgotado": "veio_ferro_esgotado"},
}
const ROCHA_NOS := [
	# [tipo, peca, pos, rot, escala, cor, local, terraco]
	["comum", "rocha_comum_a", Vector3(5.5, 0, 26.0), 35.0, 1.0,
		Color(1.0, 0.98, 0.94), "margem da trilha de entrada", false],
	["comum", "rocha_comum_b", Vector3(-6.5, 0, 12.5), 140.0, 0.92,
		Color(0.94, 0.97, 1.0), "oeste da bifurcação", false],
	["comum", "rocha_comum_a", Vector3(10.5, 0, 24.5), 260.0, 1.08,
		Color(1.03, 1.0, 0.92), "borda da clareira sudeste", false],
	["comum", "rocha_comum_b", Vector3(28.5, 0, -5.5), 80.0, 0.95,
		Color(0.96, 0.96, 0.98), "fora do acampamento (leste)", false],
	["comum", "rocha_comum_a", Vector3(-31.0, 0, -29.0), 310.0,
		1.12, Color(0.92, 0.95, 1.0), "borda noroeste", false],
	["carvao", "veio_carvao_intacto", Vector3(-17.0, 0, 15.5), 20.0,
		1.0, Color(1.0, 0.99, 0.96), "borda da clareira sudoeste",
		false],
	["carvao", "veio_carvao_intacto", Vector3(-24.0, 0, 28.5), 190.0,
		0.9, Color(0.95, 0.97, 1.02), "borda sul", false],
	["carvao", "veio_carvao_intacto", Vector3(-6.9, 0, -25.2), 95.0,
		1.05, Color(1.02, 1.0, 0.95),
		"base oeste da mina (realocado da borda norte)", false],
	["cobre", "veio_cobre_intacto", Vector3(5.9, 0.45, 13.8), 210.0,
		0.95, Color(1.0, 0.98, 0.95), "terraço leste da bifurcação",
		true],
	["cobre", "veio_cobre_intacto", Vector3(22.2, 0.7, 17.8), 45.0,
		1.0, Color(0.97, 1.0, 0.96), "terraço sudeste", true],
	["cobre", "veio_cobre_intacto", Vector3(30.5, 0, 3.0), 330.0,
		0.92, Color(1.03, 0.99, 0.93), "borda leste", false],
	["ferro", "veio_ferro_intacto", Vector3(-22.5, 0, 2.5), 160.0,
		1.05, Color(0.96, 0.98, 1.02), "sudoeste da ruína do covil",
		false],
	["ferro", "veio_ferro_intacto", Vector3(-9.5, 0, -22.0), 275.0,
		0.98, Color(1.0, 0.99, 0.96), "leste da ruína do covil",
		false],
	["ferro", "veio_ferro_intacto", Vector3(-19.3, 0.55, 6.8), 60.0,
		0.94, Color(0.98, 1.0, 0.97), "terraço sudoeste", true],
	# veios comuns da base da mina (2026-12-29): +3 nos coletaveis
	# (total 17: comum x6, carvao x3, cobre x4, ferro x4);
	# ouro/ambar seguem reservados dentro da mina
	["comum", "rocha_comum_b", Vector3(-9.6, 0, -29.5), 210.0,
		0.98, Color(0.96, 0.98, 1.0), "base oeste da mina (entalhe)",
		false],
	["cobre", "veio_cobre_intacto", Vector3(6.9, 0, -25.4), 125.0,
		0.96, Color(1.0, 0.98, 0.95), "base leste da mina", false],
	["ferro", "veio_ferro_intacto", Vector3(9.6, 0, -30.5), 300.0,
		1.02, Color(0.97, 0.99, 1.01), "flanco leste da mina", false],
]
const ROCHA_RESPAWN_S := 90.0
const ROCHA_ALCANCE := 2.7


func _malhas_de(nome: String) -> Array:
	if malhas_multi.has(nome):
		return malhas_multi[nome]
	var cena := _glb(nome)
	var saida: Array = []
	var pilha: Array = [cena]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			saida.append((n as MeshInstance3D).mesh)
	malhas_multi[nome] = saida
	return saida


func _rocha_lugar(ancora: Vector3, terraco: bool) -> Vector3:
	# procura deterministica perto da ancora: fora de trilhas/
	# arenas/acampamento, longe de colisores e de outros nos
	var candidatos := [Vector2.ZERO]
	for raio in [0.6, 1.2, 1.8, 2.4]:
		for i in 8:
			var ang: float = TAU * float(i) / 8.0 + float(raio)
			candidatos.append(Vector2(cos(ang), sin(ang))
				* float(raio))
	for off in candidatos:
		var p := Vector2(ancora.x + off.x, ancora.z + off.y)
		if absf(p.x) > 34.0 or absf(p.y) > 34.0:
			continue
		if _dist_trilha(p) < 2.6:
			continue
		if _dist_ramal_mina(p) < 2.6:
			continue  # ramal norte da mina
		if p.y < -25.9 and absf(p.x) < 8.7:
			continue  # macico/aproche da mina
		if p.x > -27.5 and p.x < -10.5 and p.y > -26.5 \
				and p.y < -1.2:
			continue  # arena/corredor do covil
		if Vector2(p.x - ACAMP.x, p.y - ACAMP.z).length() < 10.5:
			continue  # dentro/junto da palicada
		var ok := true
		for g in CERVO_GRUPOS:
			var casa: Vector3 = g["casa"]
			if Vector2(p.x - casa.x, p.y - casa.z).length() < 3.2:
				ok = false
		for r in rochas:
			var rp: Vector3 = r["pos"]
			if Vector2(p.x - rp.x, p.y - rp.z).length() < 3.4:
				ok = false
		if not ok:
			continue
		for c in colisores:
			if not c["bloqueia"]:
				continue
			var tam: Vector3 = c["tam"]
			if terraco and tam.y < 2.5:
				continue  # bordas do terraco/props baixos
			var pos: Vector3 = c["pos"]
			var folga := Vector2(p.x - pos.x, p.y - pos.z).length() \
				- maxf(tam.x, tam.z) * 0.5
			if folga < 1.05:
				ok = false
				break
		if ok:
			return Vector3(p.x, ancora.y, p.y)
	return ancora


func _montar_rochas() -> void:
	# material unico do atlas das rochas, emissivo desligado
	# (ambar ausente nesta distribuicao; demais veios ja sao
	# emissivo zero no GLB)
	var base_mat := (_malhas_de("rocha_comum_a")[0] as Mesh) \
		.surface_get_material(0) as BaseMaterial3D
	rochas_mat = base_mat.duplicate() as BaseMaterial3D
	rochas_mat.vertex_color_use_as_albedo = true
	rochas_mat.vertex_color_is_srgb = true
	rochas_mat.emission_enabled = false
	rochas_mat.texture_mipmap_bias = -0.5
	for i in ROCHA_NOS.size():
		var def_no: Array = ROCHA_NOS[i]
		var pos := _rocha_lugar(def_no[2], bool(def_no[7]))
		var tipo: String = def_no[0]
		rochas.append({
			"id": i, "tipo": tipo, "peca": def_no[1], "pos": pos,
			"ancora": def_no[2], "rot": def_no[3], "esc": def_no[4],
			"cor": def_no[5], "local": def_no[6],
			"estado": "intacto",
			"golpes": int(ROCHA_DEF[tipo]["golpes"]),
			"respawn_t": 0.0, "setor": _setor(pos)})
		_colisor(pos + Vector3(0, 0.55, 0),
			Vector3(1.15, 1.1, 1.15) * float(def_no[4]),
			float(def_no[3]))
		contagem[def_no[1]] = int(contagem.get(def_no[1], 0)) + 1
	var setores := {}
	for r in rochas:
		setores[int(r["setor"])] = true
	for setor in setores:
		_reconstruir_rochas(int(setor), "intacto")
		_reconstruir_rochas(int(setor), "esgotado")
	rochas_desenhos = setores.size()


func _reconstruir_rochas(setor: int, estado: String) -> void:
	# funde os nos do setor/estado numa malha so (todas as
	# superficies de cada peca, cor de instancia no vertex color)
	var chave := str(setor) + "|" + estado
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for r in rochas:
		if int(r["setor"]) != setor or str(r["estado"]) != estado:
			continue
		var peca: String = r["peca"] if estado == "intacto" \
			else str(ROCHA_DEF[r["tipo"]]["esgotado"])
		var tr := Transform3D(Basis(Vector3.UP,
			deg_to_rad(float(r["rot"]))).scaled(
			Vector3.ONE * float(r["esc"])), r["pos"])
		var matriz_normal := tr.basis.inverse().transposed()
		var cor: Color = r["cor"]
		if int(r["id"]) == rocha_flash_id:
			cor = Color(cor.r * 1.45, cor.g * 1.4, cor.b * 1.3)
		for malha in _malhas_de(peca):
			for s in (malha as Mesh).get_surface_count():
				var fonte := (malha as Mesh).surface_get_arrays(s)
				var base := verts.size()
				for v in fonte[Mesh.ARRAY_VERTEX]:
					verts.append(tr * v)
				for nv in fonte[Mesh.ARRAY_NORMAL]:
					normais.append(
						(matriz_normal * nv).normalized())
				uvs.append_array(fonte[Mesh.ARRAY_TEX_UV])
				for k in (fonte[Mesh.ARRAY_VERTEX] \
						as PackedVector3Array).size():
					cores.append(cor)
				for idx in fonte[Mesh.ARRAY_INDEX]:
					indices.append(base + idx)
	var mi: MeshInstance3D = rochas_fundidas.get(chave)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "rochas_setor%d_%s" % [setor, estado]
		mi.cast_shadow = GeometryInstance3D \
			.SHADOW_CASTING_SETTING_ON
		mi.custom_aabb = AABB(
			Vector3(-36 + (setor % 3) * 24, -1,
				-36 + (setor / 3) * 24), Vector3(24, 14, 24))
		add_child(mi)
		rochas_fundidas[chave] = mi
	if verts.is_empty():
		mi.visible = false
		mi.mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha_f := ArrayMesh.new()
	malha_f.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	malha_f.surface_set_material(0, rochas_mat)
	mi.mesh = malha_f
	mi.visible = true


func _rochas_log(evento: String) -> void:
	rochas_log.append({"t": snappedf(combate_tempo, 0.01),
		"evento": evento})


func _golpe_picareta() -> bool:
	# coleta demonstrável: picareta placeholder (tecla U), no
	# intacto mais perto; sem objetivo/economia final
	if jogador.is_empty() or float(jogador.get("picareta_cd", 0.0)) \
			> 0.0:
		return false
	if not bool(jogador.get("picareta", false)):
		_banner("Precisa da picareta de ferro (Mercador ou Rui)")
		_comb_log("coleta recusada: sem kit_picareta")
		return false
	var melhor: Dictionary = {}
	var melhor_d := ROCHA_ALCANCE
	for r in rochas:
		if str(r["estado"]) != "intacto":
			continue
		var rp: Vector3 = r["pos"]
		var d := Vector2(referencia.position.x - rp.x,
			referencia.position.z - rp.z).length()
		if d < melhor_d:
			melhor_d = d
			melhor = r
	if melhor.is_empty():
		return false
	if combate_ativo and not _gastar_energia(6.0):
		return false
	_sair_furtivo("picareta")
	# Lendaria (recompensa do boss da mina) minera ao
	# dobro: 2/golpe, mesmo rendimento total do no.
	var forca := 2 if bool(jogador.get("lendaria", false)) else 1
	jogador["picareta_cd"] = 0.35 if forca == 2 else 0.55
	_encarar_ref(melhor["pos"])
	var def: Dictionary = ROCHA_DEF[melhor["tipo"]]
	_som("mineracao_metal" if String(melhor["tipo"])
		in ["cobre", "ferro"] else "mineracao_pedra")
	var ganho := mini(forca, int(melhor["golpes"]))
	melhor["golpes"] = int(melhor["golpes"]) - ganho
	var recurso: String = def["recurso"]
	jogador[recurso] = int(jogador.get(recurso, 0)) + ganho
	rocha_flash_id = int(melhor["id"])
	rocha_flash_t = 0.14
	_popup_dano(melhor["pos"],
		"+%d %s" % [ganho, str(def["rotulo"])],
		Color(0.95, 0.9, 0.72))
	_rochas_log("golpe em %s (%s): restam %d, +%s=%d" % [
		def["nome"], melhor["local"], int(melhor["golpes"]),
		recurso, int(jogador[recurso])])
	if int(melhor["golpes"]) <= 0:
		melhor["estado"] = "esgotado"
		_som("coleta_pickup")
		melhor["respawn_t"] = ROCHA_RESPAWN_S
		rocha_flash_id = -1
		_banner(str(def["nome"]) + " esgotado")
		_rochas_log("%s esgotado; respawn em %.0f s placeholder"
			% [def["nome"], ROCHA_RESPAWN_S])
	_reconstruir_rochas(int(melhor["setor"]), "intacto")
	_reconstruir_rochas(int(melhor["setor"]), "esgotado")
	if int(melhor["golpes"]) <= 0:
		var esgotadas: Dictionary = \
			_ez().floresta_estado["rochas_esgotadas"]
		esgotadas[str(int(melhor["id"]))] = ciclo_dia
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_atualizar_hud_combate()
	return true


func _rochas_passo(delta: float) -> void:
	if rocha_flash_t > 0.0:
		rocha_flash_t -= delta
		if rocha_flash_t <= 0.0 and rocha_flash_id >= 0:
			var setor_flash := int(rochas[rocha_flash_id]["setor"])
			rocha_flash_id = -1
			_reconstruir_rochas(setor_flash, "intacto")
	for r in rochas:
		if str(r["estado"]) == "esgotado" \
				and float(r["respawn_t"]) > 0.0:
			r["respawn_t"] = float(r["respawn_t"]) - delta
			if float(r["respawn_t"]) <= 0.0:
				r["estado"] = "intacto"
				r["golpes"] = int(ROCHA_DEF[r["tipo"]]["golpes"])
				_reconstruir_rochas(int(r["setor"]), "intacto")
				_reconstruir_rochas(int(r["setor"]), "esgotado")
				_rochas_log("%s renasceu intacto (%s)" % [
					ROCHA_DEF[r["tipo"]]["nome"], r["local"]])


const ALC_DEF := [
	{"nome": "alfa", "papel": "alfa", "escala": 0.94,
		"cor": Color(0.46, 0.51, 0.6), "emissao": 3.0},
	{"nome": "batedor_esq", "papel": "batedor", "escala": 0.8,
		"cor": Color(0.94, 0.96, 0.98), "emissao": 2.0},
	{"nome": "batedor_dir", "papel": "batedor", "escala": 0.82,
		"cor": Color(1.04, 0.99, 0.9), "emissao": 2.0},
	{"nome": "flanco_esq", "papel": "flanco", "escala": 0.78,
		"cor": Color(0.84, 0.88, 0.92), "emissao": 1.85},
	{"nome": "flanco_dir", "papel": "flanco", "escala": 0.84,
		"cor": Color(0.97, 0.91, 0.83), "emissao": 1.85},
]
# formacao de patrulha (x lateral, z ao longo do rumo; rumo norte
# = -z): batedores na frente, flancos abertos, alfa atras/centro
const ALC_FORMACAO := [Vector2(0, 2.6), Vector2(-1.7, -2.0),
	Vector2(1.7, -2.0), Vector2(-3.1, 0.4), Vector2(3.1, 0.4)]
const ALC_CENTROS := [Vector3(-19, 0, -3.5), Vector3(-19, 0, -8.5),
	Vector3(-19, 0, -13.0), Vector3(-19, 0, -15.5),
	Vector3(-19, 0, -13.0), Vector3(-19, 0, -8.5)]
# cerco ao redor da referencia na arena (alfa ao norte, flancos
# E/O, batedores ao sul deixando a saida do corredor entre eles)
const ALC_CERCO := [Vector2(-2.0, -4.2), Vector2(-2.6, 3.6),
	Vector2(2.6, 3.6), Vector2(-4.6, 0.0), Vector2(4.6, 0.0)]


func _criar_alcateia() -> void:
	# 5 lobos do MESMO GLB (7 sup/1 mat/648 tris cada = 35 sup,
	# 3.240 tris); variacao por escala + cor de material duplicado
	# por lobo (alfa maior, dorso/tons mais escuros, olhos mais
	# fortes). Sem GLB novo. Emissivo segue so no tile dos olhos.
	for i in ALC_DEF.size():
		var def: Dictionary = ALC_DEF[i]
		var pos := ALC_CENTROS[0] + Vector3(ALC_FORMACAO[i].x, 0,
			ALC_FORMACAO[i].y)
		var no := _personagem("lobo_floresta", pos, 180,
			float(def["escala"]), "caminhada", 0.15 * i, true)
		no.name = "lobo_" + str(def["nome"])
		if i > 0:
			# orcamento: comuns sem passe de sombra (-7 draws
			# cada); alfa mantem sombra como foco da alcateia
			var pilha_s: Array = [no]
			while not pilha_s.is_empty():
				var ns: Node = pilha_s.pop_back()
				for f in ns.get_children():
					pilha_s.append(f)
				if ns is MeshInstance3D:
					(ns as MeshInstance3D).cast_shadow = \
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pilha: Array = [no]
		while not pilha.is_empty():
			var nd: Node = pilha.pop_back()
			for f in nd.get_children():
				pilha.append(f)
			if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
				var mi := nd as MeshInstance3D
				for si in mi.mesh.get_surface_count():
					var mat := mi.mesh.surface_get_material(si)
					if mat is BaseMaterial3D:
						var copia := (mat as BaseMaterial3D) \
							.duplicate() as BaseMaterial3D
						copia.albedo_color = def["cor"]
						copia.emission_energy_multiplier = \
							float(def["emissao"]) / 2.3
						mi.set_surface_override_material(si, copia)
						materiais_lobo.append({"mat": copia,
							"base": float(def["emissao"])})
		alcateia.append({"no": no, "nome": def["nome"],
			"papel": def["papel"], "escala": def["escala"],
			"cor": def["cor"], "emissao": def["emissao"],
			"clip": "", "alvo": pos, "espera": 0.0})
	lobo = alcateia[0]["no"]


func _alc_log(evento: String) -> void:
	alc_log.append({"t": snappedf(alc_tempo, 0.01),
		"estado": alc_estado, "evento": evento})


func _alc_definir_estado(novo: String, motivo: String) -> void:
	if alc_estado == novo:
		return
	alc_estado = novo
	alc_estado_t = 0.0
	_alc_log(motivo)


func _alc_clip(i: int, clip: String, tempo := -1.0) -> void:
	var w: Dictionary = alcateia[i]
	if tempo < 0.0 and w["clip"] == clip:
		return
	w["clip"] = clip
	var pilha: Array = [w["no"]]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			var ap := n as AnimationPlayer
			if ap.has_animation(clip):
				var anim := ap.get_animation(clip)
				if clip in ["idle", "caminhada"]:
					anim.loop_mode = Animation.LOOP_LINEAR
				ap.stop(true)
				ap.play(clip)
				if tempo >= 0.0:
					ap.seek(tempo, true)
					ap.advance(0.0)
					ap.pause()
				return


func _alc_altura(p: Vector3) -> float:
	# plato norte do covil y=1 (z -23..-21), rampas z -21..-19
	# nas faixas x dos 4 tiles de rampa (centro e mureta)
	if p.x > -24.2 and p.x < -13.8 and p.z <= -20.9 \
			and p.z >= -23.4:
		return 1.0
	if p.z < -18.9 and p.z > -21.1:
		for cx in [-23.0, -21.0, -17.0, -15.0]:
			if absf(p.x - cx) < 1.0:
				return clampf((-19.0 - p.z) / 2.0, 0.0, 1.0)
	return 0.0


func _alc_limitar(p: Vector3) -> Vector3:
	# territorio: covil + corredor + clareira/trilha proxima;
	# nunca acampamento (leste) nem fora do mapa
	p.x = clampf(p.x, -25.3, -12.7)
	p.z = clampf(p.z, -23.2, -0.8)
	p.y = _alc_altura(p)
	return p


func _alc_mover(i: int, alvo: Vector3, vel: float, delta: float,
		clip := "caminhada") -> bool:
	var w: Dictionary = alcateia[i]
	var no: Node3D = w["no"]
	alvo = _alc_limitar(alvo)
	w["alvo"] = alvo
	var dir := alvo - no.position
	dir.y = 0
	var dist := dir.length()
	if dist < 0.18:
		no.position.y = lerpf(no.position.y, alvo.y,
			clampf(delta * 3.0, 0.0, 1.0))
		return true
	var passo := minf(dist, vel * delta)
	no.position += dir.normalized() * passo
	no.position = _alc_limitar(no.position)
	no.position.y = lerpf(no.position.y, alvo.y,
		clampf(delta * 2.5, 0.0, 1.0))
	var rumo := rad_to_deg(atan2(dir.x, dir.z))
	no.rotation_degrees.y = lerp_angle(
		deg_to_rad(no.rotation_degrees.y), deg_to_rad(rumo),
		clampf(delta * 6.0, 0.0, 1.0)) * 180.0 / PI
	_alc_clip(i, clip)
	return dist - passo < 0.18


func _alc_encarar(i: int, alvo: Vector3, delta: float) -> void:
	var no: Node3D = alcateia[i]["no"]
	var dir := alvo - no.position
	dir.y = 0
	if dir.length() < 0.01:
		return
	var rumo := rad_to_deg(atan2(dir.x, dir.z))
	no.rotation_degrees.y = lerp_angle(
		deg_to_rad(no.rotation_degrees.y), deg_to_rad(rumo),
		clampf(delta * 8.0, 0.0, 1.0)) * 180.0 / PI


func _alc_separacao() -> void:
	# colisao entre lobos: 3 iteracoes empurrando pares a
	# <1,55 m (alfa 1,8 m); distancia minima medida DEPOIS
	for iter in 3:
		for i in alcateia.size():
			for j in range(i + 1, alcateia.size()):
				if float(alcateia[i].get("vida", 100.0)) <= 0.0 \
						or float(alcateia[j].get("vida", 100.0)) <= 0.0:
					continue
				var a: Node3D = alcateia[i]["no"]
				var b: Node3D = alcateia[j]["no"]
				var d := b.position - a.position
				d.y = 0
				var minimo := 1.8 if i == 0 else 1.55
				var dist := d.length()
				if dist > 0.001 and dist < minimo:
					var empurra := d.normalized() \
						* (minimo - dist) * 0.5
					a.position = _alc_limitar(a.position - empurra)
					b.position = _alc_limitar(b.position + empurra)
	for i in alcateia.size():
		for j in range(i + 1, alcateia.size()):
			if float(alcateia[i].get("vida", 100.0)) <= 0.0 \
					or float(alcateia[j].get("vida", 100.0)) <= 0.0:
				continue
			var d: Vector3 = alcateia[j]["no"].position \
				- alcateia[i]["no"].position
			d.y = 0
			alc_min_dist = minf(alc_min_dist, d.length())


func _alcateia_passo(delta: float) -> void:
	# simulacao coordenada auditavel (previa; sem combate novo).
	# Referencia = campones (ponto do Nino). Estados: patrulha em
	# formacao, alerta em cadeia, cerco, investida alternada,
	# dispersao (ferido primeiro, alfa por ultimo).
	alc_tempo += delta
	alc_estado_t += delta
	var ref := referencia.position if referencia else Vector3(0, 0, 31)
	var dist_ref := 999.0
	var mais_perto := -1
	for i in alcateia.size():
		if float(alcateia[i].get("vida", 100.0)) <= 0.0:
			continue
		var d: float = (alcateia[i]["no"].position - ref).length()
		if d < dist_ref:
			dist_ref = d
			mais_perto = i
	# deteccao furtivo: ouvido dentro do raio de ruido do modo
	# (normal 11 / correndo 14 / agachado 4 m) OU visto no cone
	# frontal (visual 9 m, agachado 6,5 m: de frente/perto ve
	# igual, furtivo nao e invisivel)
	var ouvido := dist_ref < _raio_ruido()
	var visto := false
	var visual := 6.5 if ref_modo == "agachado" else 9.0
	for w in alcateia:
		if float(w.get("vida", 100.0)) <= 0.0 \
				or w.get("disperso", false):
			continue
		if _no_cone(w["no"], ref, visual, 130.0):
			visto = true
			break
	# transicoes por distancia (auditoria forca os mesmos estados
	# movendo a referencia; log registra cada transicao)
	if alc_estado == "patrulha" and (ouvido or visto):
		alc_detectou = mais_perto
		_alc_definir_estado("alerta", "detectou: "
			+ str(alcateia[mais_perto]["nome"]))
	elif alc_estado == "alerta" and alc_estado_t > 1.2 \
			and dist_ref < 9.0:
		_alc_definir_estado("cerco", "alerta em cadeia completo")
	elif alc_estado in ["cerco", "investida"] and dist_ref > 12.0:
		alc_investindo = -1
		_alc_definir_estado("dispersao",
			"referencia recuou; ferido primeiro, alfa por ultimo")
	elif alc_estado == "alerta" and dist_ref > 12.0:
		_alc_definir_estado("dispersao", "referencia recuou no alerta")
	elif alc_estado == "dispersao" and alc_estado_t > 9.5:
		_alc_definir_estado("patrulha", "alcateia reagrupou")
	match alc_estado:
		"patrulha":
			if alc_pausa > 0.0:
				alc_pausa -= delta
				# alfa sobe ao plato e vigia; comuns seguram a arena
				if float(alcateia[0].get("vida", 180.0)) > 0.0:
					_alc_mover(0, Vector3(-21, 1, -22), 2.0, delta)
				for i in range(1, alcateia.size()):
					if float(alcateia[i].get("vida", 100.0)) <= 0.0:
						continue
					var slot := Vector3(-19, 0, -15.5) \
						+ Vector3(ALC_FORMACAO[i].x, 0,
						ALC_FORMACAO[i].y)
					if _alc_mover(i, slot, 2.2, delta):
						_alc_clip(i, "idle")
						_alc_encarar(i, Vector3(-19, 0, -4), delta)
				if alc_pausa <= 0.0:
					alc_centro_alvo = (alc_centro_alvo + 1) \
						% ALC_CENTROS.size()
			else:
				var centro: Vector3 = ALC_CENTROS[alc_centro_alvo]
				var rumo_norte := alc_centro_alvo <= 3
				var chegou := true
				for i in alcateia.size():
					if float(alcateia[i].get("vida", 100.0)) <= 0.0:
						continue
					var off: Vector2 = ALC_FORMACAO[i]
					if not rumo_norte:
						off = Vector2(-off.x, -off.y)
					var alvo := centro + Vector3(off.x, 0, off.y)
					var vel := 1.9 if i == 0 else 2.3
					if not _alc_mover(i, alvo, vel, delta):
						chegou = false
				if chegou:
					if alc_centro_alvo == 3:
						alc_pausa = 4.0
						_alc_log("alfa no plato, comuns na arena")
					else:
						alc_centro_alvo = (alc_centro_alvo + 1) \
							% ALC_CENTROS.size()
		"alerta":
			# cadeia: quem detectou encara ja; os outros com atraso
			# de 0,25 s por ordem (batedores, flancos, alfa por fim)
			var ordem := [alc_detectou, 1, 2, 3, 4, 0]
			var vistos := {}
			var k := 0
			for i in ordem:
				if i < 0 or vistos.has(i) \
						or float(alcateia[i].get("vida", 100.0)) <= 0.0:
					continue
				vistos[i] = true
				if alc_estado_t >= 0.25 * k:
					_alc_clip(i, "idle")
					_alc_encarar(i, ref, delta)
					if not alcateia[i].get("alertou", false):
						alcateia[i]["alertou"] = true
						_alc_log("encarou: "
							+ str(alcateia[i]["nome"]))
				k += 1
		"cerco", "investida":
			for i in alcateia.size():
				alcateia[i]["alertou"] = false
			if alc_estado == "cerco" and alc_estado_t > 3.5 \
					and alc_fila_investida.is_empty() \
					and alc_investindo < 0:
				alc_fila_investida = [1, 4, 2, 3, 0]
				_alc_definir_estado("investida",
					"fila de investida alternada (alfa por ultimo)")
			var simultaneas := 0
			for i in alcateia.size():
				if float(alcateia[i].get("vida", 100.0)) <= 0.0 \
						or alcateia[i].get("recua", false) \
						or alcateia[i].get("disperso", false):
					if i == alc_investindo:
						alc_investindo = -1
						alc_fase_investida = ""
					continue
				var slot := ref + Vector3(ALC_CERCO[i].x, 0,
					ALC_CERCO[i].y)
				if i == alc_investindo:
					simultaneas += 1
					if alc_fase_investida == "avanco":
						var parar: Vector3 = ref + (alcateia[i]["no"] \
							.position - ref).normalized() * 2.1
						parar.y = 0
						if _alc_mover(i, parar, 6.5, delta,
								"ataque"):
							alc_fase_investida = "retorno"
							# combate: a investida morde no fim
							# do avanco se o jogador nao saiu da
							# linha (esquiva/invulnerabilidade
							# tratadas em _dano_jogador)
							if combate_ativo and (alcateia[i]["no"] \
									.position - ref).length() <= 2.8:
								_dano_jogador(float(alcateia[i] \
									.get("dano", 8.0)),
									alcateia[i]["no"].position,
									"investida " + str(
										alcateia[i]["nome"]))
							_alc_log("investida de "
								+ str(alcateia[i]["nome"])
								+ " parou a 2,1 m")
					else:
						if _alc_mover(i, slot, 3.4, delta):
							_alc_log("retornou ao cerco: "
								+ str(alcateia[i]["nome"]))
							alc_investindo = -1
							alc_fase_investida = ""
				elif _alc_mover(i, slot, 3.0, delta):
					_alc_clip(i, "idle")
					_alc_encarar(i, ref, delta)
			alc_max_simultaneas = maxi(alc_max_simultaneas,
				simultaneas)
			if alc_estado == "investida" and alc_investindo < 0:
				if alc_fila_investida.is_empty():
					_alc_definir_estado("cerco",
						"rodada de investidas completa")
				else:
					alc_investindo = -1
					while not alc_fila_investida.is_empty():
						var cand := int(
							alc_fila_investida.pop_front())
						if float(alcateia[cand].get("vida", 100.0)) \
								> 0.0 and not alcateia[cand] \
								.get("recua", false) and not \
								alcateia[cand].get("disperso", false):
							alc_investindo = cand
							break
					if alc_investindo < 0:
						_alc_definir_estado("cerco",
							"sem lobos aptos a investir")
						alc_fase_investida = ""
						_alc_separacao()
						return
					alc_fase_investida = "avanco"
					_alc_log("investindo: "
						+ str(alcateia[alc_investindo]["nome"]))
		"dispersao":
			# ferido recua primeiro p/ o plato, comuns depois,
			# alfa cobre a retaguarda e sai por ultimo
			var destinos := [Vector3(-19, 0, -13),
				Vector3(-22.5, 0, -16), Vector3(-15.5, 0, -16),
				Vector3(-21, 1, -22), Vector3(-16.5, 0, -18.5)]
			var atrasos := [3.2, 1.2, 1.6, 0.0, 2.0]
			for i in alcateia.size():
				alcateia[i]["alertou"] = false
				if float(alcateia[i].get("vida", 100.0)) <= 0.0:
					continue
				if alc_estado_t >= atrasos[i]:
					var vel := 2.6 if i == alc_ferido else 2.2
					if _alc_mover(i, destinos[i], vel, delta):
						_alc_clip(i, "idle")
						_alc_encarar(i, ref, delta)
				else:
					_alc_clip(i, "idle")
					_alc_encarar(i, ref, delta)
	_alc_separacao()


# ------------------------------------------------------------- cervos
const CERVO_GRUPOS := [
	{"nome": "sudoeste", "casa": Vector3(-8.5, 0, 21.5),
		"fuga": Vector2(0.35, 0.94)},
	{"nome": "sudeste", "casa": Vector3(14, 0, 27),
		"fuga": Vector2(0.55, 0.84)},
]
const CERVO_DEF := [
	{"papel": "macho", "peca": "cervo_floresta", "escala": 1.0,
		"cor": Color(0.92, 0.86, 0.8), "offset": Vector2(-1.7, -1.1),
		"rot": 128.0, "sombra": true},
	{"papel": "femea", "peca": "cervo_sem_galhada", "escala": 0.88,
		"cor": Color(1.02, 0.94, 0.86), "offset": Vector2(0.7, 0.2),
		"rot": 205.0, "sombra": false},
	{"papel": "jovem", "peca": "cervo_sem_galhada", "escala": 0.65,
		"cor": Color(1.14, 1.05, 0.92), "offset": Vector2(1.9, 1.2),
		"rot": 178.0, "sombra": false},
]


func _criar_cervos() -> void:
	# 2 grupos x 3 (macho 636 tris + femea/jovem 516 = 1.668/grupo,
	# 3.336 total, 48 superficies, 1 material tintado por cervo).
	# Galhada fundida na cabeca do GLB fonte -> variante
	# cervo_sem_galhada gerada do mesmo gerador sem os 10 cubos
	# galhada/haste/ponta; fonte intacta. Emissivo zero (asset) e
	# desligado na cena por _personagem. Sombra so nos machos.
	for gi in CERVO_GRUPOS.size():
		var gdef: Dictionary = CERVO_GRUPOS[gi]
		var casa: Vector3 = gdef["casa"]
		grupos_cervos.append({"nome": gdef["nome"], "casa": casa,
			"estado": "pastando", "tempo": 0.0, "centro": casa,
			"dir_fuga": gdef["fuga"], "calma": 0.0})
		for di in CERVO_DEF.size():
			var def: Dictionary = CERVO_DEF[di]
			var off: Vector2 = def["offset"]
			if gi == 1:
				off = Vector2(-off.x, off.y)
			var pos := casa + Vector3(off.x, 0, off.y)
			var no := _personagem(def["peca"], pos,
				float(def["rot"]) + (24.0 if gi == 1 else 0.0),
				float(def["escala"]), "pastar_olhar",
				0.7 * di + 1.3 * gi)
			no.name = "cervo_%s_%s" % [gdef["nome"], def["papel"]]
			var pilha: Array = [no]
			while not pilha.is_empty():
				var nd: Node = pilha.pop_back()
				for f in nd.get_children():
					pilha.append(f)
				if nd is MeshInstance3D:
					var mi := nd as MeshInstance3D
					if not def["sombra"]:
						mi.cast_shadow = GeometryInstance3D \
							.SHADOW_CASTING_SETTING_OFF
					if mi.mesh:
						for si in mi.mesh.get_surface_count():
							var mat := mi.mesh \
								.surface_get_material(si)
							if mat is BaseMaterial3D:
								var copia := (mat as BaseMaterial3D) \
									.duplicate() as BaseMaterial3D
								copia.albedo_color = def["cor"]
								copia.emission_enabled = false
								mi.set_surface_override_material(
									si, copia)
			cervos.append({"no": no, "grupo": gi,
				"papel": def["papel"], "escala": def["escala"],
				"rot": float(def["rot"]) + (24.0 if gi == 1 else 0.0),
				"clip": "pastar_olhar", "offset": off,
				"fase": 0.7 * di + 1.3 * gi})


func _cervo_log(grupo: String, evento: String) -> void:
	cervos_log.append({"t": snappedf(cervos_tempo, 0.01),
		"grupo": grupo, "evento": evento})


func _cervo_clip(c: Dictionary, clip: String, tempo := -1.0,
		velocidade := 1.0) -> void:
	if tempo < 0.0 and c["clip"] == clip:
		return
	c["clip"] = clip
	var pilha: Array = [c["no"]]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			var ap := n as AnimationPlayer
			if ap.has_animation(clip):
				var anim := ap.get_animation(clip)
				anim.loop_mode = Animation.LOOP_LINEAR
				ap.speed_scale = velocidade
				ap.stop(true)
				ap.play(clip)
				if tempo >= 0.0:
					ap.seek(tempo, true)
					ap.advance(0.0)
					ap.pause()
				return


func _cervo_encarar(c: Dictionary, alvo: Vector3, delta: float) -> void:
	var no: Node3D = c["no"]
	var dir := alvo - no.position
	dir.y = 0
	if dir.length() < 0.01:
		return
	var rumo := rad_to_deg(atan2(dir.x, dir.z))
	no.rotation_degrees.y = lerp_angle(
		deg_to_rad(no.rotation_degrees.y), deg_to_rad(rumo),
		clampf(delta * 7.0, 0.0, 1.0)) * 180.0 / PI


func _cervo_mover(c: Dictionary, alvo: Vector3, vel: float,
		delta: float, clip: String, vel_clip := 1.0) -> bool:
	var no: Node3D = c["no"]
	alvo.x = clampf(alvo.x, -33.5, 33.5)
	alvo.z = clampf(alvo.z, -33.5, 34.5)
	alvo.y = 0.0
	var dir := alvo - no.position
	dir.y = 0
	var dist := dir.length()
	if dist < 0.22:
		return true
	# desvio simples de colisores (arvores/props): tenta rumos
	# girados ate achar passo livre; nunca atravessa parede/palicada
	var rumo := dir.normalized()
	for giro in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var cand := rumo.rotated(Vector3.UP, giro)
		var prox := no.position + cand * minf(dist, vel * delta)
		if not _bloqueado(Vector2(prox.x, prox.z), 0.42):
			no.position = prox
			no.position.y = 0.0
			_cervo_encarar(c, no.position + cand * 4.0, delta)
			_cervo_clip(c, clip, -1.0, vel_clip)
			return dist - vel * delta < 0.22
	_cervo_clip(c, "idle")
	return false


func _cervos_centro(gi: int) -> Vector3:
	var soma := Vector3.ZERO
	var n := 0
	for c in cervos:
		if int(c["grupo"]) == gi \
				and float(c.get("vida", 60.0)) > 0.0:
			soma += (c["no"] as Node3D).position
			n += 1
	if n == 0:
		return grupos_cervos[gi]["casa"]
	return soma / n


func _cervos_passo(delta: float) -> void:
	# presa auditavel: pastando -> alerta (cabecas erguidas) ->
	# fuga em grupo (jovem segue a femea) -> calma -> retorno.
	# Referencia = campones (ponto do Nino). Sem combate/loot.
	cervos_tempo += delta
	var ref := referencia.position if referencia else Vector3(0, 0, 31)
	for gi in grupos_cervos.size():
		var g: Dictionary = grupos_cervos[gi]
		g["tempo"] = float(g["tempo"]) + delta
		var membros: Array = []
		for c in cervos:
			if int(c["grupo"]) == gi \
					and float(c.get("vida", 60.0)) > 0.0:
				membros.append(c)
		if membros.is_empty():
			continue
		var centro := _cervos_centro(gi)
		g["centro"] = centro
		var dist_ref := Vector2(centro.x - ref.x,
			centro.z - ref.z).length()
		# furtivo: ouvido no raio de ruido do modo OU visto no cone
		# da femea (visual 8 m, agachado 6 m, cone 120 graus);
		# limiar de fuga cai agachado (chega a ~5 m sem espantar
		# pelo lado/costas; de frente a femea ve e alerta)
		var ruido := _raio_ruido()
		var visual_c := 6.0 if ref_modo == "agachado" else 8.0
		var vigia_cervo: Dictionary = membros[0]
		for c in membros:
			if c["papel"] == "femea":
				vigia_cervo = c
		var detectou := dist_ref < ruido or _no_cone(
			vigia_cervo["no"], ref, visual_c, 120.0)
		var limiar_fuga := 3.2 if ref_modo == "agachado" \
			else (9.5 if ref_modo == "correndo" else 8.5)
		match str(g["estado"]):
			"pastando":
				for c in membros:
					_cervo_clip(c, "pastar_olhar", -1.0, 0.85)
				if detectou:
					g["estado"] = "alerta"
					g["tempo"] = 0.0
					# Bramido de alerta (cooldown/distancia
					# no AudioLume; 2 grupos nao fazem spam).
					var audio_c := _audio()
					if audio_c != null:
						audio_c.tocar_distancia(
							"cervo_alerta", dist_ref,
							26.0, 10.0)
					_cervo_log(g["nome"],
						"detectou referencia (%s, ruido %.0f m) a %.1f m"
						% [ref_modo, ruido, dist_ref])
			"alerta":
				for c in membros:
					_cervo_clip(c, "idle")
					_cervo_encarar(c, ref, delta)
				if dist_ref < limiar_fuga or (float(g["tempo"]) > 1.6
						and detectou
						and dist_ref < maxf(3.6, ruido * 0.9)):
					var dir := Vector2(centro.x - ref.x,
						centro.z - ref.z)
					if dir.length() < 0.1:
						dir = g["dir_fuga"]
					# mistura com a rota de fuga da clareira p/
					# nao correr p/ dentro das dungeons
					dir = (dir.normalized() * 0.65
						+ (g["dir_fuga"] as Vector2) * 0.35) \
						.normalized()
					g["dir_fuga_atual"] = dir
					g["destino_fuga"] = centro + Vector3(dir.x * 10.0,
					0, dir.y * 10.0)
					g["estado"] = "fuga"
					g["tempo"] = 0.0
					g["calma"] = 0.0
					var audio_f := _audio()
					if audio_f != null:
						audio_f.tocar_distancia(
							"cervo_fuga", dist_ref,
							26.0, 8.0)
					_cervo_log(g["nome"], "fuga em grupo")
				elif float(g["tempo"]) > 2.0 and (dist_ref > 13.0
						or not detectou):
					g["estado"] = "pastando"
					g["tempo"] = 0.0
					_cervo_log(g["nome"], "acalmou sem fugir")
			"fuga":
				var dir: Vector2 = g.get("dir_fuga_atual",
					g["dir_fuga"])
				var femea: Dictionary = membros[0]
				for c in membros:
					if c["papel"] == "femea":
						femea = c
				for c in membros:
					var off: Vector2 = c["offset"]
					var lateral := Vector2(-dir.y, dir.x)
					var destino: Vector3 = g.get("destino_fuga",
						centro + Vector3(dir.x * 10.0, 0, dir.y * 10.0))
					var alvo := destino + Vector3(
						lateral.x * off.x * 0.8 - dir.x * off.y * 0.5, 0,
						lateral.y * off.x * 0.8 - dir.y * off.y * 0.5)
					var vel := 5.2
					if c.get("ferido", false):
						vel = 6.5  # atingido foge mais rapido
					elif (c["no"] as Node3D).position.distance_to(alvo) > 6.0:
						vel = 6.1  # atrasado alcanca o grupo
					if c["papel"] == "jovem":
						# jovem segue a femea, nao o centro
						alvo = (femea["no"] as Node3D).position \
							+ Vector3(-dir.x * 1.5 + lateral.x * 0.8,
								0, -dir.y * 1.5 + lateral.y * 0.8)
						vel = 6.8 if c.get("ferido", false) else 5.5
					_cervo_mover(c, alvo, vel, delta, "trote_fuga",
						1.3 if c.get("ferido", false) else 1.15)
				if dist_ref > 15.0:
					g["calma"] = float(g["calma"]) + delta
				else:
					g["calma"] = 0.0
				if float(g["calma"]) > 1.2 \
						or float(g["tempo"]) > 7.0:
					g["estado"] = "retorno"
					g["tempo"] = 0.0
					_cervo_log(g["nome"],
						"parou de fugir; olha e retorna")
			"retorno":
				var casa: Vector3 = g["casa"]
				var chegou := true
				for c in membros:
					var off: Vector2 = c["offset"]
					var alvo := casa + Vector3(off.x, 0, off.y)
					if float(g["tempo"]) < 1.4:
						_cervo_clip(c, "idle")
						_cervo_encarar(c, ref, delta)
						chegou = false
					elif not _cervo_mover(c, alvo, 1.7, delta,
							"trote_fuga", 0.5):
						chegou = false
				if chegou or float(g["tempo"]) > 16.0:
					g["estado"] = "pastando"
					g["tempo"] = 0.0
					_cervo_log(g["nome"], "voltou a pastar")
	# separacao entre cervos do mesmo grupo (sem sobreposicao)
	for i in cervos.size():
		for j in range(i + 1, cervos.size()):
			if int(cervos[i]["grupo"]) != int(cervos[j]["grupo"]) \
					or float(cervos[i].get("vida", 60.0)) <= 0.0 \
					or float(cervos[j].get("vida", 60.0)) <= 0.0:
				continue
			var a: Node3D = cervos[i]["no"]
			var b: Node3D = cervos[j]["no"]
			var d := b.position - a.position
			d.y = 0
			if d.length() > 0.001 and d.length() < 1.25:
				var emp := d.normalized() * (1.25 - d.length()) * 0.5
				a.position -= emp
				b.position += emp
				a.position.y = 0.0
				b.position.y = 0.0


func _cervos_reset() -> void:
	for gi in grupos_cervos.size():
		var g: Dictionary = grupos_cervos[gi]
		g["estado"] = "pastando"
		g["tempo"] = 0.0
		g["calma"] = 0.0
		for c in cervos:
			if int(c["grupo"]) != gi:
				continue
			var off: Vector2 = c["offset"]
			var no: Node3D = c["no"]
			no.position = (g["casa"] as Vector3) \
				+ Vector3(off.x, 0, off.y)
			no.rotation_degrees.y = float(c.get("rot", 180.0))
			_cervo_clip(c, "pastar_olhar", float(c["fase"]), 0.85)



# ---------------------------------------------------------- furtivo
## Modo furtivo (agachar) na referencia/campones da previa.
## Alterna com C ou botao HUD; velocidade 40% da normal; pose
## procedural nos pivos existentes do GLB (sem tocar no asset):
## tronco abaixado/inclinado, cabeca erguida olhando a frente,
## bracos alcancando, pernas em passos curtos alternados.
## Deteccao = ruido (raio por modo) OU visao (cone frontal com
## distancia visual menor agachado). Sair instantaneo ao correr,
## atacar ou interagir. Sem objetivo/tutorial forcado.
func _criar_furtivo() -> void:
	# Nino real: agachar e o set_crouch() de producao (pose nos
	# pivos oficiais); ref_nos/ref_base da previa nao se aplicam.
	ref_ap = null
	ref_nos = {}
	ref_base = {}
	hud_furtivo = CanvasLayer.new()
	hud_furtivo.layer = 10
	hud_furtivo.visible = false
	add_child(hud_furtivo)
	var fonte := FontesLume.texto()
	hud_botao = Button.new()
	hud_botao.text = "Agachar"
	hud_botao.icon = IconesHud.icone("agachar")  # dedicado (HUD 1-3)
	hud_botao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hud_botao.offset_left = -244
	hud_botao.offset_top = -300
	hud_botao.offset_right = -24
	hud_botao.offset_bottom = -236
	hud_botao.add_theme_font_override("font", fonte)
	hud_botao.add_theme_font_size_override("font_size", 26)
	hud_botao.add_theme_color_override("font_color",
		Color(0.96, 0.93, 0.84))
	var estilo_botao := StyleBoxFlat.new()
	estilo_botao.bg_color = Color(0.13, 0.18, 0.14, 0.82)
	estilo_botao.border_color = Color(0.85, 0.68, 0.38, 0.9)
	estilo_botao.set_border_width_all(2)
	estilo_botao.set_corner_radius_all(14)
	hud_botao.add_theme_stylebox_override("normal", estilo_botao)
	hud_botao.add_theme_stylebox_override("hover", estilo_botao)
	hud_botao.add_theme_stylebox_override("pressed", estilo_botao)
	hud_botao.pressed.connect(_alternar_agachar)
	hud_furtivo.add_child(hud_botao)
	hud_estado = PanelContainer.new()
	hud_estado.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hud_estado.offset_left = -244
	hud_estado.offset_top = -356
	hud_estado.offset_right = -24
	hud_estado.offset_bottom = -310
	var estilo_estado := StyleBoxFlat.new()
	estilo_estado.bg_color = Color(0.35, 0.28, 0.12, 0.88)
	estilo_estado.border_color = Color(0.98, 0.76, 0.36, 0.95)
	estilo_estado.set_border_width_all(2)
	estilo_estado.set_corner_radius_all(14)
	hud_estado.add_theme_stylebox_override("panel", estilo_estado)
	var rotulo := Label.new()
	rotulo.text = "FURTIVO · ruído 4 m"
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_override("font", fonte)
	rotulo.add_theme_font_size_override("font_size", 24)
	rotulo.add_theme_color_override("font_color",
		Color(1.0, 0.95, 0.82))
	hud_estado.add_child(rotulo)
	hud_estado.visible = false
	hud_furtivo.add_child(hud_estado)


func _raio_ruido() -> float:
	# apos golpe/tiro furtivo o jogador sai do agachamento, mas a
	# postura segue baixa por 0,8 s: nenhum alerta pelo ruido
	# antes do impacto do primeiro golpe/tiro
	if float(jogador.get("silencio_t", 0.0)) > 0.0:
		return float(FURTIVO_RUIDO["agachado"])
	return float(FURTIVO_RUIDO[ref_modo])


func _no_cone(no: Node3D, alvo: Vector3, raio: float,
		cone_graus: float) -> bool:
	# visao: alvo dentro do raio e do cone frontal do modelo
	# (frente autoral +Z, mesma convencao de _alc_encarar)
	var d := alvo - no.global_position
	d.y = 0
	var dist := d.length()
	if dist > raio or dist < 0.01:
		return dist <= raio
	var frente := no.global_transform.basis * Vector3(0, 0, 1)
	frente.y = 0
	if frente.length() < 0.01:
		return false
	var ang := rad_to_deg(frente.normalized().angle_to(
		d.normalized()))
	return ang <= cone_graus * 0.5


func _atualizar_hud_furtivo() -> void:
	if hud_botao:
		hud_botao.text = "Levantar" \
			if ref_modo == "agachado" else "Agachar"
	if hud_estado:
		hud_estado.visible = false  # badge vive no hud_enxuto
	if hud_enxuto != null:
		hud_enxuto.set_furtivo(ref_modo == "agachado",
			float(FURTIVO_RUIDO["agachado"]))


func _restaurar_pose_ref() -> void:
	if referencia != null and referencia.has_method("set_crouch"):
		referencia.set_crouch(false)


func _pose_agachado(_intensidade: float) -> void:
	if referencia != null and referencia.has_method("set_crouch"):
		referencia.set_crouch(true)


func _definir_modo_ref(modo: String, motivo: String) -> void:
	if ref_modo == modo:
		return
	furtivo_log.append({"de": ref_modo, "para": modo,
		"motivo": motivo})
	ref_modo = modo
	if modo == "agachado":
		_pose_agachado(0.25)
	else:
		_restaurar_pose_ref()
		ref_clip = ""  # proximo passo escolhe idle/caminhada
	_atualizar_hud_furtivo()


func _alternar_agachar() -> void:
	if ref_modo == "agachado":
		_definir_modo_ref("normal", "alternar (C/botao)")
	else:
		_definir_modo_ref("agachado", "alternar (C/botao)")


func _sair_furtivo(acao: String) -> bool:
	# sair instantaneo ao atacar/interagir/correr
	if ref_modo != "agachado":
		return false
	_definir_modo_ref("normal", "saiu p/ " + acao)
	return true


func _ref_clip(clip: String, _velocidade: float) -> void:
	# Nino real: ataque = play_swing oficial; andar/idle vem do
	# move_direction/is_running escritos em _passo_referencia.
	if referencia == null:
		return
	if clip == "ataque" and referencia.has_method("play_swing"):
		referencia.play_swing("espada")


func _passo_referencia(delta: float, dir: Vector2,
		quer_correr: bool) -> float:
	# movimento da referencia (interativo + auditoria, mesmo
	# caminho): devolve distancia andada no passo
	if quer_correr and dir.length() > 0.01:
		_sair_furtivo("correr")
		_definir_modo_ref("correndo", "correr (Shift)")
	elif ref_modo == "correndo":
		_definir_modo_ref("normal", "parou de correr")
	if dir.length() < 0.01:
		if ref_modo == "agachado":
			ref_fase += delta * 1.6
			_pose_agachado(0.25)
		if referencia != null:
			referencia.set("move_direction", Vector3.ZERO)
			referencia.set("is_running", false)
		return 0.0
	dir = dir.normalized()
	var vel := float(FURTIVO_VEL[ref_modo])
	var passo := dir * vel * delta
	var destino := referencia.position + Vector3(passo.x, 0, passo.y)
	if _bloqueado(Vector2(destino.x, destino.z), 0.45):
		# desliza pelo eixo livre
		var so_x := referencia.position + Vector3(passo.x, 0, 0)
		var so_z := referencia.position + Vector3(0, 0, passo.y)
		if not _bloqueado(Vector2(so_x.x, so_x.z), 0.45):
			destino = so_x
		elif not _bloqueado(Vector2(so_z.x, so_z.z), 0.45):
			destino = so_z
		else:
			destino = referencia.position
	var andado := Vector2(destino.x - referencia.position.x,
		destino.z - referencia.position.z).length()
	referencia.position = destino
	referencia.rotation_degrees.y = rad_to_deg(atan2(dir.x, dir.y))
	if ref_modo == "agachado":
		ref_fase += andado * 2.4  # passos curtos, cadencia maior
		_pose_agachado(1.0)
	if referencia != null:
		referencia.set("move_direction",
			Vector3(dir.x, 0, dir.y) * clampf(vel / 5.4, 0.0, 1.0))
		referencia.set("is_running", ref_modo == "correndo")
	var audio := _audio()
	if audio != null and andado > 0.0:
		var p2 := Vector2(referencia.position.x,
			referencia.position.z)
		var superficie := "grama"
		if p2.distance_to(Vector2(COVIL.x, COVIL.z)) < 8.0 \
				or p2.distance_to(Vector2(ACAMP.x,
					ACAMP.z)) < 8.2:
			superficie = "pedra"
		elif _dist_trilha(p2) < 1.7:
			superficie = "terra"
		audio.registrar_movimento(andado, superficie,
			ref_modo == "correndo", ref_modo == "agachado")
	return andado


func _bandidos_passo(delta: float) -> void:
	# vigia detecta por ruido/visao (furtivo reduz os dois).
	# Com combate ativo: chefe/bruto tambem detectam (visual
	# menor), vigia alerta e chama os outros, combate corpo a
	# corpo com telegrafo (bruto lento/dano alto) e derrotados
	# fogem p/ a saida sul sem gore. Sem combate ativo mantem o
	# comportamento da auditoria do furtivo (calmo/alerta).
	for b in bandidos:
		var no: Node3D = b["no"]
		var ref := referencia.position
		var dist := Vector2(no.position.x - ref.x,
			no.position.z - ref.z).length()
		if b["estado"] == "fora":
			continue
		if b["estado"] == "fugindo_derrotado":
			var saida := Vector3(19, 0, -6.5)
			var dir_f := saida - no.position
			dir_f.y = 0
			if dir_f.length() < 0.6:
				b["estado"] = "fora"
				no.visible = false
				_comb_log("bandido %s saiu do acampamento"
					% str(b["nome"]))
				_verificar_tomada()
			else:
				no.position += dir_f.normalized() * 4.4 * delta
				no.rotation_degrees.y = rad_to_deg(
					atan2(dir_f.x, dir_f.z))
				_bandido_clip(b, "caminhada")
			continue
		if not combate_ativo:
			if b["nome"] != "vigia":
				continue
			var visual0 := 7.0 if ref_modo == "agachado" else 12.0
			var detectou0 := dist < _raio_ruido() or _no_cone(no,
				ref, visual0, 120.0)
			if detectou0 and b["estado"] != "alerta":
				b["estado"] = "alerta"
				furtivo_log.append({"vigia": "alerta",
					"modo_ref": ref_modo,
					"dist_m": snappedf(dist, 0.1)})
			elif not detectou0 and b["estado"] != "calmo":
				b["estado"] = "calmo"
				furtivo_log.append({"vigia": "calmo",
					"modo_ref": ref_modo,
					"dist_m": snappedf(dist, 0.1)})
			var alvo_rot0 := float(b["rot_base"])
			if b["estado"] == "alerta":
				var d0 := ref - no.position
				alvo_rot0 = rad_to_deg(atan2(d0.x, d0.z))
			no.rotation_degrees.y = lerp_angle(
				deg_to_rad(no.rotation_degrees.y),
				deg_to_rad(alvo_rot0),
				clampf(delta * 6.0, 0.0, 1.0)) * 180.0 / PI
			continue
		var def: Dictionary = COMB_BANDIDO[b["nome"]]
		b["cd"] = maxf(float(b["cd"]) - delta, 0.0)
		if b["estado"] == "calmo":
			var visual := float(def["visual_agachado"]) \
				if ref_modo == "agachado" else float(def["visual"])
			var detectou := dist < _raio_ruido() or _no_cone(no,
				ref, visual, 120.0)
			if detectou:
				b["estado"] = "combate"
				_comb_log("bandido %s detectou o jogador "
					% str(b["nome"]) + "(%s, %.1f m)"
					% [ref_modo, dist])
				if b["nome"] == "vigia":
					_alertar_bandidos("vigia chamou", b)
			else:
				_bandido_clip(b, "idle")
				continue
		if b["estado"] == "alerta":
			b["estado"] = "combate"
		# combate: aproxima, telegrafa e bate (dano no fim do
		# telegrafo se o jogador nao esquivou/saiu do alcance)
		var d := ref - no.position
		d.y = 0
		no.rotation_degrees.y = lerp_angle(
			deg_to_rad(no.rotation_degrees.y),
			deg_to_rad(rad_to_deg(atan2(d.x, d.z))),
			clampf(delta * 7.0, 0.0, 1.0)) * 180.0 / PI
		if float(b["telegrafo_t"]) > 0.0:
			b["telegrafo_t"] = float(b["telegrafo_t"]) - delta
			if float(b["telegrafo_t"]) <= 0.0:
				if dist <= float(def["alcance"]) + 0.55:
					_dano_jogador(float(def["dano"]), no.position,
						"bandido " + str(b["nome"]))
				else:
					_comb_log("golpe do %s errou (jogador fora "
						% str(b["nome"]) + "do alcance)")
				b["cd"] = float(def["cooldown"])
			continue
		if dist > float(def["alcance"]):
			var rumo := d.normalized()
			for giro in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
				var cand := rumo.rotated(Vector3.UP, giro)
				var destino := no.position \
					+ cand * float(def["vel"]) * delta
				if not _bloqueado(Vector2(destino.x, destino.z),
						0.42):
					no.position = destino
					break
			_bandido_clip(b, "caminhada")
		else:
			_bandido_clip(b, "idle")
			if float(b["cd"]) <= 0.0:
				b["telegrafo_t"] = float(def["telegrafo"])
				b["clip_combate"] = ""
				_bandido_clip(b, "ataque")
				_comb_log("bandido %s telegrafa golpe (%.2f s)"
					% [str(b["nome"]), float(def["telegrafo"])])



func _posicionar_alcateia(centro: Vector3, rot_y: float,
		clip: String, tempo: float) -> void:
	# formacao de patrulha ao redor do centro, rumo rot_y (graus,
	# 180 = norte). Alfa atras/centro na leitura da captura.
	var base := Basis(Vector3.UP, deg_to_rad(rot_y - 180.0))
	for i in alcateia.size():
		var off: Vector2 = ALC_FORMACAO[i]
		var pos := centro + base * Vector3(off.x, 0, off.y)
		var no: Node3D = alcateia[i]["no"]
		no.position = _alc_limitar(pos)
		no.rotation_degrees.y = rot_y
		_alc_clip(i, clip, tempo + 0.12 * i)


func _sombra_para_camera(tamanho: float) -> void:
	# ortogonal dimensionada pela vista: gameplay 26 m -> ~49 m,
	# panoramica da previa 82 m -> 62 m (teto), minimo 42 m.
	sol.directional_shadow_max_distance = clampf(tamanho * 1.9,
		42.0, 62.0)


func _finalizar_multimesh() -> void:
	# Estatico fundido por setor (com sombra / sem sombra / fogo
	# emissivo contido x 2 atlas), vertex color = cor da instancia.
	# Copas fundidas NO grupo sombra_floresta do setor (mesmo atlas,
	# compensacao 2026-12-29 dos draws da mina: -1 malha e -1 passe
	# de sombra por setor; tom noturno x1,12 do material passa a
	# valer p/ todo o grupo floresta com sombra, sutil e coerente
	# com o luar; de dia identico).
	var fundidos := {}  # setor -> grupo -> arrays
	var desenhos := rochas_desenhos + mina_desenhos
	var cache_arrays := {}
	for chave in mm_registro:
		var reg: Dictionary = mm_registro[chave]
		var grupo := "sem_sombra"
		if reg["peca"] in ["fogueira_acampamento", "tocha_madeira",
				"braseiro_pedra"]:
			grupo = "fogo"
		elif reg["sombra"]:
			grupo = "sombra"
		# dois atlas 1024 (kit dungeon x kit floresta/bandidos):
		# nunca fundir pecas de atlas diferentes no mesmo material
		grupo += "_dungeon" if reg["peca"] in PECAS_ATLAS_DUNGEON \
			else "_floresta"
		if not cache_arrays.has(reg["peca"]):
			var arrays_peca := _malha_de(reg["peca"]) \
				.surface_get_arrays(0)
			cache_arrays[reg["peca"]] = arrays_peca
		var fonte: Array = cache_arrays[reg["peca"]]
		var verts_fonte: PackedVector3Array = fonte[Mesh.ARRAY_VERTEX]
		var normais_fonte: PackedVector3Array = fonte[Mesh.ARRAY_NORMAL]
		var uvs_fonte: PackedVector2Array = fonte[Mesh.ARRAY_TEX_UV]
		var indices_fonte: PackedInt32Array = fonte[Mesh.ARRAY_INDEX]
		for i in reg["tr"].size():
			var tr: Transform3D = reg["tr"][i]
			# quadrante de 12 m dentro do setor de 24 m: culling
			# mais fino (primitivas) com draws ainda muito abaixo
			# do MultiMesh por peca original.
			var qx := clampi(int(floor((tr.origin.x + 36.0) / 12.0)),
				0, 5)
			var qz := clampi(int(floor((tr.origin.z + 36.0) / 12.0)),
				0, 5)
			var chave_fund := qx + 6 * qz
			# compensar draws da alcateia/cervos: TODOS os grupos
			# estaticos fundidos por setor de 24 m (antes sombra por
			# quadrante de 12 m); culling por setor, primitivas sobem
			# um pouco e draws caem (medido no relatorio)
			chave_fund = 100 + _setor(tr.origin)
			if not fundidos.has(chave_fund):
				fundidos[chave_fund] = {}
			if not fundidos[chave_fund].has(grupo):
				fundidos[chave_fund][grupo] = {
					"verts": PackedVector3Array(),
					"normais": PackedVector3Array(),
					"uvs": PackedVector2Array(),
					"cores": PackedColorArray(),
					"indices": PackedInt32Array()}
			var destino: Dictionary = fundidos[chave_fund][grupo]
			var verts: PackedVector3Array = destino["verts"]
			var normais: PackedVector3Array = destino["normais"]
			var uvs: PackedVector2Array = destino["uvs"]
			var cores: PackedColorArray = destino["cores"]
			var indices: PackedInt32Array = destino["indices"]
			var matriz_normal := tr.basis.inverse().transposed()
			var base := verts.size()
			for v in verts_fonte:
				verts.append(tr * v)
			for nv in normais_fonte:
				normais.append((matriz_normal * nv).normalized())
			uvs.append_array(uvs_fonte)
			var cor_inst: Color = reg["cores"][i]
			for k in verts_fonte.size():
				cores.append(cor_inst)
			for idx in indices_fonte:
				indices.append(base + idx)
	for chave_fund in fundidos:
		for grupo in fundidos[chave_fund]:
			var dados: Dictionary = fundidos[chave_fund][grupo]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = dados["verts"]
			arrays[Mesh.ARRAY_NORMAL] = dados["normais"]
			arrays[Mesh.ARRAY_TEX_UV] = dados["uvs"]
			arrays[Mesh.ARRAY_COLOR] = dados["cores"]
			arrays[Mesh.ARRAY_INDEX] = dados["indices"]
			var malha_f := ArrayMesh.new()
			malha_f.add_surface_from_arrays(
				Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mat_base := _malha_de("parede_reta" \
				if grupo.ends_with("_dungeon") \
				else "palicada_madeira").surface_get_material(0)
			var mat_f := (mat_base as BaseMaterial3D).duplicate() \
				as BaseMaterial3D
			mat_f.vertex_color_use_as_albedo = true
			mat_f.vertex_color_is_srgb = true
			mat_f.texture_mipmap_bias = -0.5
			if grupo.begins_with("fogo"):
				# emissivo isolado do atlas, energia contida
				# (so fogueira/tochas/braseiros); modulado por
				# periodo em _noite/_entardecer (item 3)
				mat_f.emission_energy_multiplier = 0.62
				fogo_mats.append(mat_f)
			else:
				# exclusividade: bau (fechadura no tile da chama),
				# rochas/tronco (pontos teal) etc. nao emitem
				mat_f.emission_enabled = false
			if grupo == "sombra_floresta":
				copas_mats.append(mat_f)
			malha_f.surface_set_material(0, mat_f)
			var mi := MeshInstance3D.new()
			mi.name = "fundido_quad%d_%s" % [chave_fund, grupo]
			mi.mesh = malha_f
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				if grupo.begins_with("sem_sombra") \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if chave_fund >= 100:
				var setor_f: int = chave_fund - 100
				mi.custom_aabb = AABB(
					Vector3(-36 + (setor_f % 3) * 24, -1,
						-36 + (setor_f / 3) * 24),
					Vector3(24, 14, 24))
			else:
				mi.custom_aabb = AABB(
					Vector3(-36 + (chave_fund % 6) * 12, -1,
						-36 + (chave_fund / 6) * 12),
					Vector3(12, 14, 12))
			add_child(mi)
			_setores_nos.append({"no": mi,
				"centro": mi.custom_aabb.get_center()})
			desenhos += 1
	relatorio["desenhos_estaticos"] = desenhos
	_aplicar_tom_copas(false)


func _aplicar_tom_copas(eh_noite: bool) -> void:
	# grupo sombra_floresta (copas inclusas): tom noturno x1,12 via
	# multiplicador do material (antes cor de instancia MultiMesh)
	for mat in copas_mats:
		(mat as BaseMaterial3D).albedo_color = \
			Color(1.12, 1.12, 1.08) if eh_noite else Color.WHITE


func _finalizar_colisoes() -> void:
	corpo_colisoes = StaticBody3D.new()
	corpo_colisoes.name = "colisoes_mapa"
	add_child(corpo_colisoes)
	# chao do mapa inteiro (topo y=0)
	_colisor(Vector3(0, -0.25, 0), Vector3(72, 0.5, 72), 0, false)
	for c in colisores:
		var forma := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = c["tam"]
		forma.shape = box
		forma.position = c["pos"]
		forma.rotation_degrees = Vector3(c["rot_x"], c["rot"], 0)
		corpo_colisoes.add_child(forma)
	relatorio["colisores"] = colisores.size()


func _entrar_mina() -> void:
	if _saindo:
		return
	_saindo = true
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_ez().ir_para(_ez().CENA_MINA, "mina", "Mina Aberta")


func _perto_portal_mina() -> bool:
	return absf(referencia.position.x) < 3.2 \
		and referencia.position.z < -26.2


func _voltar_vilarejo() -> void:
	if _saindo:
		return
	_saindo = true
	_sincronizar_estado_zona()
	_ez().retorno_recente = true
	_ez().gravar_no_save()
	_ez().ir_para(_ez().CENA_VILAREJO, "vilarejo",
		"Vilarejo")


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.keycode == KEY_Q:
		_bloqueando = evento.pressed and not evento.echo \
			or (_bloqueando and evento.pressed)
		if not evento.pressed:
			_bloqueando = false
	if evento is InputEventKey and evento.pressed \
			and not evento.echo:
		match evento.keycode:
			KEY_E:
				if ovelhas != null and ovelhas.tentar_tosquiar():
					pass  # tosquia: prompt discreto perto
				elif referencia.position.z > 29.0:
					_voltar_vilarejo()
				elif _perto_portal_mina():
					_entrar_mina()
			KEY_C:
				_alternar_agachar()
			KEY_SPACE, KEY_J:
				_ataque_espada()
			KEY_F, KEY_L:
				_ataque_arco()
			KEY_SHIFT, KEY_K:
				_esquiva(Vector2(sin(deg_to_rad(
					referencia.rotation_degrees.y)),
					cos(deg_to_rad(
						referencia.rotation_degrees.y))))
			KEY_U:
				_golpe_picareta()
	# Joystick toque (mesma area do vilarejo, canto inf. esq.)
	var tamanho := get_viewport().get_visible_rect().size
	var area := Rect2(tamanho * Vector2(0.018, 0.68),
		tamanho * Vector2(0.12, 0.23))
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and area.has_point(toque.position) \
				and not _joystick_ativo:
			_joystick_ativo = true
			_joystick_indice = toque.index
			_joystick_mover(toque.position, area)
		elif not toque.pressed and _joystick_ativo \
				and toque.index == _joystick_indice:
			_joystick_ativo = false
			_joystick_indice = -1
			_joystick = Vector2.ZERO
	elif evento is InputEventScreenDrag and _joystick_ativo:
		var arrasto := evento as InputEventScreenDrag
		if arrasto.index == _joystick_indice:
			_joystick_mover(arrasto.position, area)


func _joystick_mover(pos: Vector2, area: Rect2) -> void:
	var centro := area.get_center()
	var v := (pos - centro) / (area.size.x * 0.5)
	_joystick = v.limit_length(1.0) if v.length() > 0.14 \
		else Vector2.ZERO


func _process(delta: float) -> void:
	if corvo_pet != null:
		corvo_pet.passo(delta, false,
			ciclo_hora >= 18.2 or ciclo_hora < 6.2)
	if not patrulha_ativa or alcateia.is_empty():
		return
	# Relogio continuo (mesma cadencia aprox. do vilarejo:
	# dia ~11 min reais, noite longa comprimida no visual).
	ciclo_hora += delta * (11.0 / 660.0)
	if ciclo_hora >= 24.0:
		ciclo_hora -= 24.0
		ciclo_dia += 1
		_aplicar_estado_persistente()
	_aplicar_hora_visual()
	var audio := _audio()
	if audio != null:
		audio.definir_zona("floresta", ciclo_hora)
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if dir == Vector2.ZERO and _joystick != Vector2.ZERO:
		# joystick da tela -> mundo isometrico (como vilarejo)
		dir = Vector2(_joystick.x + _joystick.y,
			-_joystick.x + _joystick.y)
	if float(jogador.get("dash_t", 0.0)) <= 0.0:
		_passo_referencia(delta, dir,
			Input.is_key_pressed(KEY_SHIFT)
			or _joystick.length() > 0.92)
	_alcateia_passo(delta)
	if ovelhas != null:
		ovelhas.passo(delta)
	_cervos_passo(delta)
	_bandidos_passo(delta)
	_combate_passo(delta)
	_rochas_passo(delta)
	# Camera de gameplay coerente com o vilarejo (ortografica
	# 15,2 m, deslocamento 17/16/17, segue o Nino).
	cam.size = 15.2
	cam.position = referencia.position + Vector3(17, 16, 17) \
		+ (visuais.deslocamento_shake() \
		if visuais != null else Vector3.ZERO)
	cam.look_at(referencia.position + Vector3(0, 0.9, 0),
		Vector3.UP)
	if _botao_voltar != null:
		_botao_voltar.visible = referencia.position.z > 29.0
	if _botao_mina != null:
		_botao_mina.visible = _perto_portal_mina()
	# Andar ate ao fundo do tunel tambem entra na mina.
	if referencia.position.z < -30.6 \
			and absf(referencia.position.x) < 2.6:
		_entrar_mina()
	# Culling por distancia dos setores fundidos (58 m).
	_culling_t -= delta
	if _culling_t <= 0.0:
		_culling_t = 0.25
		for item in _setores_nos:
			(item["no"] as Node3D).visible = \
				referencia.position.distance_to(
					item["centro"]) <= 58.0
	# Autosave 60 s (como vilarejo) + sincroniza espelho.
	_autosave_t += delta
	if _autosave_t >= 60.0:
		_autosave_t = 0.0
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	_atualizar_hud_real()
	# Descoberta de locais nomeados: banner so de perto,
	# sem marcador (covil/acampamento nao se anunciam).
	if banner_zona != null:
		banner_zona.passo_descoberta("covil",
			"Covil dos Lobos", referencia.position,
			COVIL, 10.0, 14.0)
		banner_zona.passo_descoberta("acampamento",
			"Acampamento dos Bandidos",
			referencia.position, ACAMP, 10.0, 14.0)


func _posicionar_lobo(pos: Vector3, rot_y: float, clip: String,
		tempo: float) -> void:
	# compatibilidade: alfa no ponto, alcateia em formacao atras
	var base := Basis(Vector3.UP, deg_to_rad(rot_y - 180.0))
	var centro := pos - base * Vector3(ALC_FORMACAO[0].x, 0,
		ALC_FORMACAO[0].y)
	_posicionar_alcateia(centro, rot_y, clip, tempo)
	lobo.position = _alc_limitar(pos)


func _luz_periodo(periodo: String) -> void:
	# ITEM 3 luz dramatica: equilibrio de emissivos/omnis entre
	# fogueira do acampamento, tochas/braseiros da ruina, olhos
	# ambar da alcateia (foco noturno) e lanternas da mina
	# (pontos quentes guiando ate a entrada). Emissivo isolado
	# nos tiles de fogo/olhos/nucleo (0 px vazando, como medido);
	# sem volumetria pesada (feixes fundidos, 0 draws).
	var cfg: Dictionary = {
		"dia": {"fogo_em": 0.62, "mina_em": 0.75, "fogo": 1.0,
			"fogo_alcance": 6.5, "mina": 0.22, "mina_alcance": 6.0,
			"covil": 0.45, "olhos": 0.38, "glow": 0.16,
			"feixes": Color(1, 1, 1, 1)},
		"entardecer": {"fogo_em": 0.82, "mina_em": 0.95,
			"fogo": 1.6, "fogo_alcance": 7.0, "mina": 0.8,
			"mina_alcance": 6.5, "covil": 0.85, "olhos": 0.8,
			"glow": 0.24, "feixes": Color(1.1, 0.82, 0.60, 1)},
		"noite": {"fogo_em": 0.95, "mina_em": 1.15, "fogo": 2.15,
			"fogo_alcance": 7.5, "mina": 1.25, "mina_alcance": 7.5,
			"covil": 0.92, "olhos": 1.0, "glow": 0.30,
			"feixes": Color(0.30, 0.38, 0.62, 0.55)},
	}[periodo]
	for mat in fogo_mats:
		(mat as BaseMaterial3D).emission_energy_multiplier = \
			float(cfg["fogo_em"])
	if mina_mat_emissivo:
		mina_mat_emissivo.emission_energy_multiplier = \
			float(cfg["mina_em"])
	fogo_luz.light_energy = float(cfg["fogo"])
	fogo_luz.omni_range = float(cfg["fogo_alcance"])
	for luz in mina_luzes:
		(luz as OmniLight3D).light_energy = float(cfg["mina"])
		(luz as OmniLight3D).omni_range = float(cfg["mina_alcance"])
	for luz in luzes_covil:
		(luz as OmniLight3D).light_energy = float(cfg["covil"])
	for mat in materiais_lobo:
		# olhos ambar = foco noturno (base alfa 3,0 a noite)
		(mat["mat"] as BaseMaterial3D) \
				.emission_energy_multiplier = \
				float(mat["base"]) * float(cfg["olhos"])
	ambiente.environment.glow_intensity = float(cfg["glow"])
	if mat_fundida_transp:
		# feixes/AO/clareiras: quente de dia, laranja no
		# entardecer, azul fraco de luar a noite
		mat_fundida_transp.albedo_color = cfg["feixes"]


func _noite(ligado: bool, panoramica := false) -> void:
	noite = ligado
	var env := ambiente.environment
	if ligado:
		# noite azul mais profunda (item 3): ambiente/fog escuros
		# e frios, pontos quentes (fogueira, mina, olhos) guiam
		env.background_color = Color(0.012, 0.02, 0.055)
		env.ambient_light_color = Color(0.28, 0.38, 0.62)
		env.ambient_light_energy = 0.26
		env.fog_light_color = Color(0.07, 0.12, 0.24)
		env.fog_light_energy = 0.65
		env.fog_sun_scatter = 0.0
		env.fog_depth_begin = 130.0 if panoramica else 20.0
		env.fog_depth_end = 240.0 if panoramica else 50.0
		sol.light_energy = 0.14
		sol.light_color = Color(0.55, 0.68, 1.0)
		sol.rotation_degrees = Vector3(-44, 24, 0)  # luar NE
		rim.light_energy = 0.62
		fill.light_energy = 0.26
		rim.visible = true
		fill.visible = true
		_luz_periodo("noite")
	else:
		# dia com feixes entre copas: sol um pouco mais forte e
		# quente, ambiente mais contido (contraste dos feixes),
		# fog coerente um pouco mais perto
		env.background_color = Color(0.62, 0.76, 0.88)
		env.ambient_light_color = Color(0.78, 0.86, 0.9)
		env.ambient_light_energy = 0.34
		env.fog_light_color = Color(0.62, 0.76, 0.78)
		env.fog_light_energy = 0.85
		env.fog_sun_scatter = 0.18
		env.fog_depth_begin = 145.0 if panoramica else 32.0
		env.fog_depth_end = 275.0 if panoramica else 86.0
		sol.light_energy = 1.12
		sol.light_color = Color(1, 0.95, 0.86)
		sol.rotation_degrees = Vector3(-50, -35, 0)
		rim.visible = false
		fill.visible = false
		_luz_periodo("dia")
	_aplicar_tom_copas(ligado)


func _entardecer() -> void:
	# entardecer (item 3): sol baixo a oeste = sombras longas,
	# fog laranja/roxo mais perto, feixes laranja, pontos
	# quentes subindo (fogueira/mina) sem estourar
	var env := ambiente.environment
	env.background_color = Color(0.58, 0.34, 0.38)
	env.ambient_light_color = Color(0.82, 0.60, 0.58)
	env.ambient_light_energy = 0.32
	env.fog_light_color = Color(0.72, 0.46, 0.42)
	env.fog_light_energy = 0.9
	env.fog_sun_scatter = 0.45
	env.fog_depth_begin = 28.0
	env.fog_depth_end = 76.0
	sol.light_energy = 1.0
	sol.light_color = Color(1.0, 0.62, 0.38)
	sol.rotation_degrees = Vector3(-19, -72, 0)
	rim.visible = false
	fill.visible = false
	_luz_periodo("entardecer")
	_aplicar_tom_copas(false)


# ------------------------------------------------------- auditoria/captura
func _foto(nome: String, pos: Vector3, alvo: Vector3,
		tamanho: float) -> void:
	cam.size = tamanho
	_sombra_para_camera(tamanho)
	cam.position = pos
	cam.look_at(alvo, Vector3.UP)
	await _capturar(nome)


func _medir() -> Dictionary:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	return {
		"draw_calls": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitivas": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
	}


func _bloqueado(p: Vector2, raio: float) -> bool:
	if absf(p.x) > 35.6 or p.y > 35.6 or p.y < -35.6:
		return true
	for c in colisores:
		if not c["bloqueia"]:
			continue
		var pos: Vector3 = c["pos"]
		var tam: Vector3 = c["tam"]
		var d := Vector2(p.x - pos.x, p.y - pos.z)
		if d.length() > maxf(tam.x, tam.z) * 0.75 + raio + 0.6:
			continue
		var ang := deg_to_rad(-float(c["rot"]))
		var local := Vector2(d.x * cos(ang) - d.y * sin(ang),
			d.x * sin(ang) + d.y * cos(ang))
		if absf(local.x) < tam.x * 0.5 + raio \
				and absf(local.y) < tam.z * 0.5 + raio:
			return true
	return false


func _auditar_bfs() -> Dictionary:
	# grade 0,5 m, raio do Nino 0,45 m inflado nos colisores
	var passo := 0.5
	var n := 144
	var bloqueios := PackedByteArray()
	bloqueios.resize(n * n)
	# rasteriza cada colisor nas celulas do seu AABB (rapido e exato
	# no teste OBB por celula, raio do Nino 0,45 m inflado)
	for c in colisores:
		if not c["bloqueia"]:
			continue
		var pos: Vector3 = c["pos"]
		var tam: Vector3 = c["tam"]
		var alcance := maxf(tam.x, tam.z) * 0.75 + 0.45 + 0.6
		var i0 := clampi(int((pos.x - alcance + 36.0) / passo), 0, n - 1)
		var i1 := clampi(int((pos.x + alcance + 36.0) / passo), 0, n - 1)
		var j0 := clampi(int((pos.z - alcance + 36.0) / passo), 0, n - 1)
		var j1 := clampi(int((pos.z + alcance + 36.0) / passo), 0, n - 1)
		var ang := deg_to_rad(-float(c["rot"]))
		var ca := cos(ang)
		var sa := sin(ang)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				if bloqueios[j * n + i] == 1:
					continue
				var d := Vector2(-35.75 + i * passo - pos.x,
					-35.75 + j * passo - pos.z)
				var local := Vector2(d.x * ca - d.y * sa,
					d.x * sa + d.y * ca)
				if absf(local.x) < tam.x * 0.5 + 0.45 \
						and absf(local.y) < tam.z * 0.5 + 0.45:
					bloqueios[j * n + i] = 1
	var inicio := Vector2i(int((0.0 + 36.0) / passo),
		int((34.5 + 36.0) / passo))
	var dist := PackedInt32Array()
	dist.resize(n * n)
	for k in dist.size():
		dist[k] = -1
	var fila: Array[Vector2i] = [inicio]
	dist[inicio.y * n + inicio.x] = 0
	var cabeca := 0
	while cabeca < fila.size():
		var atual: Vector2i = fila[cabeca]
		cabeca += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
				Vector2i(0, -1)]:
			var v: Vector2i = atual + d
			if v.x < 0 or v.y < 0 or v.x >= n or v.y >= n:
				continue
			var idx: int = v.y * n + v.x
			if dist[idx] >= 0 or bloqueios[idx] == 1:
				continue
			dist[idx] = dist[atual.y * n + atual.x] + 1
			fila.append(v)
	var alvos := {
		"bifurcacao": Vector2(0, 8),
		"portal_covil": Vector2(-19, -3.2),
		"centro_arena_lobo": Vector2(-19, -15),
		"entrada_acampamento": Vector2(19, -8.6),
		"centro_acampamento": Vector2(19, -15.5),
		"clareira_sudoeste": Vector2(-13, 11),
		"clareira_sudeste": Vector2(15, 20),
		"rota_lobo_clareira": Vector2(-19, -6),
		"entrada_mina": Vector2(-1.8, -25.5),
		"portal_mina": Vector2(0, -30.5),
	}
	var rotas := {}
	var tudo_ok := true
	for nome in alvos:
		var a: Vector2 = alvos[nome]
		var cel := Vector2i(int((a.x + 36.0) / passo),
			int((a.y + 36.0) / passo))
		var d := dist[cel.y * n + cel.x]
		rotas[nome] = {"alcancavel": d >= 0,
			"comprimento_m": snappedf(d * passo, 0.1) if d >= 0 else -1}
		tudo_ok = tudo_ok and d >= 0
	# becos: celulas alcancaveis com 1 vizinho livre (fora das bordas)
	var becos := 0
	var alcancaveis := 0
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			if dist[j * n + i] < 0:
				continue
			alcancaveis += 1
			var vizinhos := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
					Vector2i(0, -1)]:
				if dist[(j + d.y) * n + i + d.x] >= 0:
					vizinhos += 1
			if vizinhos <= 1:
				becos += 1
	return {"grade_m": passo, "raio_inflado_m": 0.45,
		"rotas": rotas, "todas_alcancaveis": tudo_ok,
		"celulas_alcancaveis": alcancaveis,
		"becos_sem_saida_celulas": becos}


func _raio(de: Vector3, ate: Vector3) -> Dictionary:
	var espaco := get_world_3d().direct_space_state
	var hit := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(de, ate))
	if hit:
		return {"bateu": true,
			"y": snappedf(hit["position"].y, 0.01),
			"pos": str(hit["position"])}
	return {"bateu": false}


func _auditar_raycast() -> Dictionary:
	var saida := {}
	# chao ao longo das trilhas (hit esperado y~0)
	var amostras := [Vector3(0, 3, 30), Vector3(0.4, 3, 16),
		Vector3(0, 3, 8), Vector3(-9, 3, 2), Vector3(-19, 3, -3.2),
		Vector3(9, 3, 2), Vector3(19, 3, -8.6), Vector3(-19, 3, -15),
		Vector3(19, 3, -15.5)]
	var chao_ok := 0
	for p in amostras:
		var r := _raio(p, p + Vector3(0, -4, 0))
		if r["bateu"] and absf(r["y"]) < 0.35:
			chao_ok += 1
	saida["chao_trilhas"] = {"ok": chao_ok, "de": amostras.size()}
	saida["plato_lobo"] = _raio(Vector3(-17, 4, -22),
		Vector3(-17, 0, -22))
	# passagens livres (nao pode bater)
	saida["portal_covil_livre"] = not _raio(Vector3(-19, 1.2, 0.5),
		Vector3(-19, 1.2, -9.5))["bateu"]
	saida["entrada_acampamento_livre"] = not _raio(
		Vector3(19, 1.2, -4.5), Vector3(19, 1.2, -14.5))["bateu"]
	saida["entrada_sul_livre"] = not _raio(Vector3(0, 1.2, 38),
		Vector3(0, 1.2, 30))["bateu"]
	# paredes/palicada bloqueiam
	saida["parede_covil_bloqueia"] = _raio(Vector3(-19, 1.5, -15),
		Vector3(-27, 1.5, -15))["bateu"]
	saida["palicada_norte_bloqueia"] = _raio(Vector3(19, 1.2, -18),
		Vector3(19, 1.2, -28))["bateu"]
	saida["tenda_bloqueia"] = _raio(ACAMP + Vector3(-4.4, 1.0, 0.5),
		ACAMP + Vector3(-4.4, 1.0, -3.4))["bateu"]
	# mina: vao transitavel ate o plano escuro, fundo/encosta barram
	# passagem oeste ao lado do vagonete, pelo vao ate o fundo
	saida["entrada_mina_livre"] = not _raio(
		Vector3(-1.8, 1.2, -23), Vector3(-1.8, 1.2, -31.5))["bateu"]
	saida["fundo_mina_bloqueia"] = _raio(Vector3(0, 1.2, -28.6),
		Vector3(0, 1.2, -33))["bateu"]
	saida["encosta_mina_bloqueia"] = _raio(Vector3(5, 1.2, -24),
		Vector3(5, 1.2, -30))["bateu"]
	var chao_ramal := 0
	for p in [Vector3(0, 3, -10), Vector3(0, 3, -20)]:
		var r2 := _raio(p, p + Vector3(0, -4, 0))
		if r2["bateu"] and absf(r2["y"]) < 0.35:
			chao_ramal += 1
	saida["chao_ramal_mina"] = {"ok": chao_ramal, "de": 2}
	return saida


func _contagens() -> Dictionary:
	var tris_por_peca := {}
	var total_inst := 0
	var total_tris := tris_cena_extra
	var setores := {}
	for s in 9:
		setores[str(s)] = {"instancias": 0, "tris": 0}
	for chave in mm_registro:
		var reg: Dictionary = mm_registro[chave]
		var tris := _tris_malha(_malha_de(reg["peca"]))
		tris_por_peca[reg["peca"]] = tris
		var n: int = reg["tr"].size()
		total_inst += n
		total_tris += tris * n
		var setor: String = chave.split("|")[1]
		setores[setor]["instancias"] += n
		setores[setor]["tris"] += tris * n
	# personagens (nos unicos, tris de todas as superficies)
	for peca in ["lobo_floresta", "bandido_chefe", "bandido_vigia",
			"bandido_bruto",
			"cervo_floresta", "cervo_sem_galhada",
			"rocha_comum_a", "rocha_comum_b",
			"veio_carvao_intacto", "veio_cobre_intacto",
			"veio_ferro_intacto", "encosta_baixa", "encosta_alta",
			"canto_externo", "portal_mina", "planalto_topo",
			"trilho_trecho", "trilho_ponta", "lanterna_poste",
			"tocha_parede", "contraforte_encosta", "vagonete_mina",
			"caixotes_minerio", "barris_minerio", "placa_mina_torta",
			"escoras_viga_caida"]:
		var cena := _glb(peca)
		var tris := 0
		var pilha: Array = [cena]
		while not pilha.is_empty():
			var nd: Node = pilha.pop_back()
			for f in nd.get_children():
				pilha.append(f)
			if nd is MeshInstance3D and (nd as MeshInstance3D).mesh:
				tris += _tris_malha((nd as MeshInstance3D).mesh)
		tris_por_peca[peca] = tris
		var n_peca := int(contagem.get(peca, 1))
		total_inst += n_peca
		total_tris += tris * n_peca
	return {"instancias_total": total_inst, "tris_total": total_tris,
		"tris_cena_extra_chao_base_trilhas": tris_cena_extra,
		"por_peca_instancias": contagem,
		"tris_por_peca": tris_por_peca, "setores_24m": setores,
		"grupos_instancias": mm_registro.size(),
		"desenhos_estaticos": relatorio.get("desenhos_estaticos", 0)}


func _auditoria_texturas() -> void:
	# caminhada sistematica de auditoria de texturas: closes de
	# gameplay por trecho (dia/entardecer/noite), prefixo aud-
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dir := Vector3(0.52, 0.58, 0.66)
	var trechos := [
		["aud-01-entrada-portal.png", Vector3(0, 1, 34.6), 11.0],
		["aud-02-trilha-meio.png", Vector3(0, 0.4, 20), 12.0],
		["aud-03-bifurcacao.png", Vector3(0, 0.4, 8), 13.0],
		["aud-04-clareira-sudoeste.png", Vector3(-13, 0.4, 11), 13.0],
		["aud-05-clareira-sudeste.png", Vector3(15, 0.4, 20), 13.0],
		["aud-06-ramo-oeste.png", Vector3(-10, 0.4, 1), 13.0],
		["aud-07-portal-covil.png", Vector3(-19, 1, -4.5), 12.0],
		["aud-08-corredor-covil.png", Vector3(-19, 0.6, -8), 12.0],
		["aud-09-arena-piso-parede.png", Vector3(-21, 0.6, -15), 12.0],
		["aud-10-plato-rampa.png", Vector3(-18, 0.8, -21), 12.0],
		["aud-11-covil-externo-norte.png", Vector3(-19, 0.8, -27), 14.0],
		["aud-12-ramo-leste.png", Vector3(10, 0.4, 0), 13.0],
		["aud-13-entrada-acampamento.png", Vector3(19, 0.8, -8.5), 12.0],
		["aud-14-tendas-palicada.png", Vector3(17, 0.8, -20), 13.0],
		["aud-15-fogueira-props.png", Vector3(18, 0.6, -16.5), 11.0],
		["aud-16-borda-se.png", Vector3(31, 0, 31), 14.0],
		["aud-17-borda-nw.png", Vector3(-31, 0, -31), 14.0],
	]
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	_posicionar_lobo(Vector3(-19, 0, -14), 178, "idle", 0.6)
	for t in trechos:
		var alvo: Vector3 = t[1]
		await _foto(t[0], alvo + dir * 30.0, alvo, t[2])
	_entardecer()
	await _foto("aud-18-entardecer-trilha.png",
		Vector3(0, 0.6, 16) + dir * 30.0, Vector3(0, 0.6, 16), 13.0)
	_noite(true)
	_posicionar_lobo(Vector3(-17.8, 0, -5.6), 38, "idle", 0.8)
	await _foto("aud-19-noite-covil.png",
		Vector3(-18, 0.9, -7) + dir * 30.0, Vector3(-18, 0.9, -7), 13.0)
	await _foto("aud-20-noite-acampamento.png",
		Vector3(18.4, 0.9, -17.4) + dir * 30.0,
		Vector3(18.4, 0.9, -17.4), 13.0)
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)



func _auditar_alcateia() -> Dictionary:
	# simulacao deterministica passo a passo (dt=0,1 s) dos estados
	# da alcateia, movendo a referencia (campones = ponto do Nino).
	# Log de transicoes + distancia minima entre lobos + limites
	# do territorio amostrados a cada passo.
	alc_log.clear()
	alc_min_dist = 999.0
	alc_max_simultaneas = 0
	alc_tempo = 0.0
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 1
	alc_investindo = -1
	alc_fila_investida.clear()
	var limites := {"x_min": 999.0, "x_max": -999.0,
		"z_min": 999.0, "z_max": -999.0, "dist_min_acamp": 999.0}
	var amostrar := func() -> void:
		for w in alcateia:
			var pos: Vector3 = w["no"].position
			limites["x_min"] = minf(limites["x_min"], pos.x)
			limites["x_max"] = maxf(limites["x_max"], pos.x)
			limites["z_min"] = minf(limites["z_min"], pos.z)
			limites["z_max"] = maxf(limites["z_max"], pos.z)
			limites["dist_min_acamp"] = minf(
				limites["dist_min_acamp"],
				Vector2(pos.x - ACAMP.x, pos.z - ACAMP.z).length())
	var passos := func(n: int) -> void:
		for k in n:
			_alcateia_passo(0.1)
			amostrar.call()
	# 1) patrulha em formacao (referencia longe, na entrada)
	referencia.position = Vector3(1.6, 0, 31.5)
	_posicionar_alcateia(Vector3(-19, 0, -8.5), 180,
		"caminhada", 0.3)
	passos.call(450)  # 45 s: corredor -> arena -> plato -> volta
	_posicionar_alcateia(Vector3(-19, 0, -12.5), 180,
		"caminhada", 0.3)
	await _foto("11-alcateia-patrulha.png", Vector3(-11, 17, 2),
		Vector3(-19, 0.8, -14), 21)
	# 2) alerta em cadeia: alcateia voltando p/ sul, referencia
	# entra no territorio pela trilha do covil
	_posicionar_alcateia(Vector3(-19, 0, -13), 0, "caminhada", 0.3)
	referencia.position = Vector3(-19, 0, -4)
	referencia.rotation_degrees.y = 180
	passos.call(6)  # 1,1 s: cadeia quase completa, ainda alerta
	var estado_alerta: String = alc_estado
	await _foto("12-alcateia-alerta.png", Vector3(-11, 17, 4),
		Vector3(-19, 0.8, -11), 21)
	# 3) cerco: referencia avanca p/ a arena
	referencia.position = Vector3(-19, 0, -14.5)
	passos.call(30)
	var estado_cerco: String = alc_estado
	await _foto("13-alcateia-cerco.png", Vector3(-11, 17, 1),
		Vector3(-19, 0.8, -15), 21)
	# 4) investida alternada: captura no meio da 1a investida e
	# roda a rodada inteira (nunca dois ao mesmo tempo)
	var capturou_investida := false
	for k in 400:
		_alcateia_passo(0.1)
		amostrar.call()
		if not capturou_investida and alc_investindo >= 0:
			var d: float = (alcateia[alc_investindo]["no"] \
				.position - referencia.position).length()
			if d < 3.4:
				await _foto("14-alcateia-investida.png",
					Vector3(-11, 17, 1), Vector3(-19, 0.8, -15), 21)
				capturou_investida = true
		if capturou_investida and alc_estado == "cerco" \
				and alc_fila_investida.is_empty() \
				and alc_investindo < 0:
			break
	# 5) dispersao: referencia recua p/ fora do territorio;
	# ferido (flanco_esq) primeiro, alfa cobre e sai por ultimo
	referencia.position = Vector3(-19, 0, 3)
	passos.call(22)
	var estado_dispersao: String = alc_estado
	await _foto("15-alcateia-dispersao.png", Vector3(-11, 17, 4),
		Vector3(-19, 0.8, -13), 23)
	passos.call(68)
	var pos_finais := {}
	for w in alcateia:
		var pos: Vector3 = w["no"].position
		pos_finais[w["nome"]] = [snappedf(pos.x, 0.1),
			snappedf(pos.y, 0.1), snappedf(pos.z, 0.1)]
	# restaura referencia e alcateia p/ as demais capturas
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 1
	return {
		"lobos": alcateia.size(),
		"composicao": "1 alfa escala 0,94 dorso escuro olhos "
			+ "emissao 3,0 + 4 comuns escala 0,78-0,84 tom "
			+ "variado emissao 1,85-2,0; mesmo GLB 7 sup/1 mat/"
			+ "648 tris cada",
		"custo": {"superficies": 35, "materiais": 5,
			"tris": 5 * 648, "tris_antes_1_lobo": 648},
		"estados_capturados": {"alerta": estado_alerta,
			"cerco": estado_cerco, "dispersao": estado_dispersao,
			"investida_capturada": capturou_investida},
		"max_investidas_simultaneas": alc_max_simultaneas,
		"dist_min_entre_lobos_m": snappedf(alc_min_dist, 0.01),
		"territorio_amostrado": limites,
		"posicoes_finais_dispersao": pos_finais,
		"log": alc_log,
	}


func _auditar_cervos() -> Dictionary:
	# simulacao deterministica dt=0,1: pastar -> alerta -> fuga
	# -> retorno nos 2 grupos + interacao com a alcateia perto do
	# covil (lobos alertam/perseguem, cervo escapa, sem morte).
	cervos_log.clear()
	cervos_tempo = 0.0
	_cervos_reset()
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.visible = true
	var passos := func(n: int) -> void:
		for k in n:
			_cervos_passo(0.1)
	# 1) pastando na clareira sudoeste
	passos.call(20)
	await _foto("16-cervos-pastando.png", Vector3(-0.5, 13, 36.5),
		Vector3(-8.5, 0.8, 21.5), 16)
	# 2) alerta: referencia aproxima pela trilha do ramal
	referencia.position = Vector3(1.3, 0, 21.5)
	referencia.rotation_degrees.y = -90
	passos.call(8)
	var estado_alerta: String = grupos_cervos[0]["estado"]
	await _foto("17-cervos-alerta.png", Vector3(-0.5, 13, 36.5),
		Vector3(-7.5, 0.8, 21.5), 17)
	# 3) fuga em grupo (referencia insiste)
	var centro_antes := _cervos_centro(0)
	referencia.position = Vector3(-4.5, 0, 21.5)
	passos.call(5)
	var estado_fuga: String = grupos_cervos[0]["estado"]
	await _foto("18-cervos-fuga.png",
		_cervos_centro(0) + Vector3(10, 12, 16),
		_cervos_centro(0) + Vector3(0, 0.8, 0), 15)
	var centro_fuga := _cervos_centro(0)
	# coesao + jovem perto da femea + separacao minima
	var coesao_max := 0.0
	var sep_min := 999.0
	var jovem_femea := 0.0
	for i in cervos.size():
		if int(cervos[i]["grupo"]) != 0:
			continue
		var pi: Vector3 = cervos[i]["no"].position
		coesao_max = maxf(coesao_max,
			Vector2(pi.x - centro_fuga.x, pi.z - centro_fuga.z).length())
		for j in range(i + 1, cervos.size()):
			if int(cervos[j]["grupo"]) != 0:
				continue
			var pj: Vector3 = cervos[j]["no"].position
			sep_min = minf(sep_min,
				Vector2(pi.x - pj.x, pi.z - pj.z).length())
	jovem_femea = (cervos[2]["no"].position
		- cervos[1]["no"].position).length()
	# 4) calma e retorno (referencia recua p/ a entrada)
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	passos.call(230)
	var estado_final_sw: String = grupos_cervos[0]["estado"]
	var dist_casa_sw := (_cervos_centro(0)
		- (grupos_cervos[0]["casa"] as Vector3)).length()
	# 5) grupo sudeste: alerta + fuga (sem captura, log prova)
	referencia.position = Vector3(4.2, 0, 27)
	passos.call(8)
	var estado_alerta_se: String = grupos_cervos[1]["estado"]
	referencia.position = Vector3(10, 0, 27)
	passos.call(18)
	var estado_fuga_se: String = grupos_cervos[1]["estado"]
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	passos.call(230)
	# 6) noite na clareira sudeste (emissivo zero: so silhueta)
	_cervos_reset()
	_noite(true)
	await _foto("20-cervos-noite.png", Vector3(-0.5, 12, 36.5),
		Vector3(-8.5, 0.8, 21.5), 16)
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	# 7) interacao alcateia: grupo SW espantado p/ a clareira do
	# covil; referencia oculta = posicao da femea (presa). Lobos
	# alertam/cercam/perseguem ate o limite do territorio; cervos
	# fogem p/ sul e escapam, sem morte/gore.
	_cervos_reset()
	var desloc := Vector3(-19, 0, -4.0) \
		- (grupos_cervos[0]["casa"] as Vector3)
	for c in cervos:
		if int(c["grupo"]) == 0:
			(c["no"] as Node3D).position += desloc
	grupos_cervos[0]["estado"] = "fuga"
	grupos_cervos[0]["tempo"] = 0.0
	grupos_cervos[0]["dir_fuga_atual"] = Vector2(0.25, 0.97)
	_cervo_log("sudoeste", "espantado p/ perto do covil")
	_posicionar_alcateia(Vector3(-19, 0, -12), 0, "caminhada", 0.3)
	alc_estado = "alerta"  # ja detectou a presa espantada
	alc_estado_t = 1.0
	alc_detectou = 1
	alc_pausa = 0.0
	alc_investindo = -1
	alc_fila_investida.clear()
	referencia.visible = false
	var estados_lobo := {}
	var min_lobo_cervo := 999.0
	var capturou := false
	for k in 75:
		referencia.position = cervos[1]["no"].position
		_alcateia_passo(0.1)
		_cervos_passo(0.1)
		estados_lobo[alc_estado] = true
		for w in alcateia:
			for c in cervos:
				if int(c["grupo"]) != 0:
					continue
				var d: float = ((w["no"] as Node3D).position
					- (c["no"] as Node3D).position).length()
				min_lobo_cervo = minf(min_lobo_cervo, d)
		if not capturou and k >= 16:
			await _foto("19-cervos-alcateia.png",
				Vector3(-9, 15, 12), Vector3(-18.5, 0.8, -2), 22)
			capturou = true
	var centro_escape := _cervos_centro(0)
	referencia.visible = true
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	_cervos_reset()
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 1
	return {
		"grupos": 2, "cervos": cervos.size(),
		"composicao": "por grupo: macho galhada escala 1,0 (636 "
			+ "tris) + femea sem galhada 0,88 + jovem sem "
			+ "galhada 0,65 tom claro (516 tris cada); variante "
			+ "sem galhada gerada do mesmo gerador (galhada "
			+ "fundida na cabeca da fonte, 10 cubos fora)",
		"custo": {"superficies": 48, "materiais_tintados": 6,
			"tris": 2 * 636 + 4 * 516, "sombra": "so machos"},
		"estados": {"alerta_sw": estado_alerta,
			"fuga_sw": estado_fuga, "final_sw": estado_final_sw,
			"alerta_se": estado_alerta_se,
			"fuga_se": estado_fuga_se},
		"fuga_deslocamento_m": snappedf(
			(centro_fuga - centro_antes).length(), 0.1),
		"coesao_max_m": snappedf(coesao_max, 0.01),
		"separacao_min_m": snappedf(sep_min, 0.01),
		"jovem_femea_m": snappedf(jovem_femea, 0.01),
		"retorno_dist_casa_m": snappedf(dist_casa_sw, 0.1),
		"alcateia": {"estados_lobo": estados_lobo.keys(),
			"min_lobo_cervo_m": snappedf(min_lobo_cervo, 0.01),
			"centro_escape": [snappedf(centro_escape.x, 0.1),
				snappedf(centro_escape.z, 0.1)],
			"sem_morte": true},
		"log": cervos_log,
	}



func _aproximacao_cervo(modo: String) -> Dictionary:
	# aproximacao simulada pelo leste (lado/costas da femea) ao
	# grupo sudoeste, dt=0,1, velocidade do modo: registra a
	# distancia do 1o alerta e da fuga. Agachado para primeiro a
	# 5,0 m (tem que seguir pastando) e so depois insiste.
	_cervos_reset()
	_definir_modo_ref(modo, "auditoria cervos")
	var centro := _cervos_centro(0)
	referencia.position = centro + Vector3(16, 0, 0)
	referencia.rotation_degrees.y = -90
	var vel := float(FURTIVO_VEL[modo])
	var saida := {"modo": modo, "velocidade_m_s": vel,
		"ruido_m": _raio_ruido(), "alerta_dist_m": -1.0,
		"fuga_dist_m": -1.0}
	var parar_em := 5.0 if modo == "agachado" else 2.6
	for fase in 2:
		for k in 600:
			var dist := Vector2(
				_cervos_centro(0).x - referencia.position.x,
				_cervos_centro(0).z - referencia.position.z).length()
			if dist <= parar_em:
				break
			referencia.position.x -= vel * 0.1
			_cervos_passo(0.1)
			var estado := str(grupos_cervos[0]["estado"])
			var dist_agora := Vector2(
				_cervos_centro(0).x - referencia.position.x,
				_cervos_centro(0).z - referencia.position.z).length()
			if estado == "alerta" \
					and float(saida["alerta_dist_m"]) < 0.0:
				saida["alerta_dist_m"] = snappedf(dist_agora, 0.01)
			if estado == "fuga":
				saida["fuga_dist_m"] = snappedf(dist_agora, 0.01)
				break
		if modo != "agachado" or fase == 1:
			break
		saida["estado_a_5m"] = str(grupos_cervos[0]["estado"])
		saida["dist_final_primeira_fase_m"] = snappedf(Vector2(
			_cervos_centro(0).x - referencia.position.x,
			_cervos_centro(0).z - referencia.position.z).length(),
			0.01)
		parar_em = 2.6  # insiste ate espantar
	saida["estado_final"] = str(grupos_cervos[0]["estado"])
	return saida


func _cenario_alcateia(modo: String, ref_pos: Vector3) -> Dictionary:
	# alcateia reposta na mesma formacao a cada passo (isola a
	# deteccao do movimento de patrulha), referencia parada
	_definir_modo_ref(modo, "auditoria alcateia")
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 2
	alc_investindo = -1
	alc_fila_investida.clear()
	alc_detectou = -1
	referencia.position = ref_pos
	for k in 10:
		_posicionar_alcateia(Vector3(-19, 0, -13), 0,
			"caminhada", 0.3)
		_alcateia_passo(0.1)
		if alc_estado != "patrulha":
			break
	var mais_perto := 999.0
	for w in alcateia:
		mais_perto = minf(mais_perto,
			((w["no"] as Node3D).position - ref_pos).length())
	return {"modo": modo, "estado": alc_estado,
		"dist_lobo_mais_perto_m": snappedf(mais_perto, 0.01)}


func _cenario_vigia(modo: String, ref_pos: Vector3) -> Dictionary:
	_definir_modo_ref(modo, "auditoria vigia")
	for b in bandidos:
		if b["nome"] == "vigia":
			b["estado"] = "calmo"
			(b["no"] as Node3D).rotation_degrees.y = \
				float(b["rot_base"])
	referencia.position = ref_pos
	for k in 10:
		_bandidos_passo(0.1)
	var vigia: Dictionary = bandidos[1]
	return {"modo": modo, "estado_vigia": str(vigia["estado"]),
		"dist_vigia_m": snappedf(Vector2(
			(vigia["no"] as Node3D).position.x - ref_pos.x,
			(vigia["no"] as Node3D).position.z - ref_pos.z).length(),
			0.01)}


func _auditar_furtivo() -> Dictionary:
	# auditoria deterministica dt=0,1 do modo furtivo: velocidade,
	# transicoes, deteccao cervos/alcateia/vigia normal x
	# agachado (+ frontal/perto) e capturas 21-25 com HUD.
	furtivo_log.clear()
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	# 1) velocidade medida andando p/ norte na trilha (3 s/modo)
	var velocidades := {}
	for modo in ["normal", "agachado", "correndo"]:
		_definir_modo_ref(modo, "auditoria velocidade")
		referencia.position = Vector3(0, 0, 30)
		referencia.rotation_degrees.y = 180
		var andado := 0.0
		for k in 30:
			andado += _passo_referencia(0.1, Vector2(0, -1),
				modo == "correndo")
		velocidades[modo] = {
			"alvo_m_s": float(FURTIVO_VEL[modo]),
			"medida_m_s": snappedf(andado / 3.0, 0.01),
			"ruido_m": float(FURTIVO_RUIDO[modo])}
	# 2) transicoes: alternar, sair p/ atacar/interagir/correr
	_definir_modo_ref("normal", "auditoria transicoes")
	referencia.position = Vector3(0, 0, 30)
	_alternar_agachar()
	var t1 := ref_modo
	_sair_furtivo("atacar")
	var t2 := ref_modo
	_alternar_agachar()
	_sair_furtivo("interagir")
	var t3 := ref_modo
	_alternar_agachar()
	_passo_referencia(0.1, Vector2(0, -1), true)
	var t4 := ref_modo
	_passo_referencia(0.1, Vector2.ZERO, false)
	var t5 := ref_modo
	var transicoes := {"alternar": t1, "sair_atacar": t2,
		"sair_interagir": t3, "sair_correr": t4,
		"parou_de_correr": t5}
	# 3) cervos: aproximacao normal/correndo/agachado + frontal
	var cervos_med := {}
	for modo in ["normal", "correndo", "agachado"]:
		cervos_med[modo] = _aproximacao_cervo(modo)
	_cervos_reset()
	_definir_modo_ref("agachado", "auditoria cervo frontal")
	var femea: Node3D = cervos[1]["no"]
	var frente_femea := femea.global_transform.basis \
		* Vector3(0, 0, 1)
	frente_femea.y = 0
	referencia.position = femea.position \
		+ frente_femea.normalized() * 5.5
	for k in 10:
		_cervos_passo(0.1)
	cervos_med["agachado_frontal_5_5m"] = {
		"estado": str(grupos_cervos[0]["estado"]),
		"nota": "de frente a femea ve (visual 6 m) e alerta"}
	# 4) alcateia: lateral x frontal, normal x agachado
	var alc_med := {
		"normal_lateral": _cenario_alcateia("normal",
			Vector3(-11, 0, -13)),
		"agachado_lateral": _cenario_alcateia("agachado",
			Vector3(-11, 0, -13)),
		"agachado_frontal_perto": _cenario_alcateia("agachado",
			Vector3(-17.3, 0, -5.2)),
		"agachado_frontal_longe": _cenario_alcateia("agachado",
			Vector3(-17.3, 0, -2.8)),
		"normal_frontal_longe": _cenario_alcateia("normal",
			Vector3(-17.3, 0, -2.8)),
	}
	# 5) vigia: pelo sul (costas p/ entrada) x frontal
	var vigia_pos: Vector3 = bandidos[1]["no"].position
	var vigia_med := {
		"normal_sul_5m": _cenario_vigia("normal",
			vigia_pos + Vector3(0, 0, 5)),
		"agachado_sul_5m": _cenario_vigia("agachado",
			vigia_pos + Vector3(0, 0, 5)),
		"agachado_sul_3_5m": _cenario_vigia("agachado",
			vigia_pos + Vector3(0, 0, 3.5)),
		"agachado_frontal_6m": _cenario_vigia("agachado",
			vigia_pos + Vector3(-1.66, 0, -5.77)),
	}
	# 6) capturas encenadas 21-25 (HUD visivel nas do furtivo)
	hud_furtivo.visible = true
	_cervos_reset()
	_definir_modo_ref("agachado", "captura 21")
	referencia.position = _cervos_centro(0) + Vector3(3.5, 0, 3.5)
	referencia.rotation_degrees.y = -135
	ref_fase = 0.8
	_pose_agachado(1.0)
	for k in 5:
		_cervos_passo(0.1)
	var estado_21 := str(grupos_cervos[0]["estado"])
	await _foto("21-furtivo-cervos-agachado.png",
		Vector3(2, 12, 35), Vector3(-6, 0.8, 21.5), 15)
	_cervos_reset()
	_definir_modo_ref("normal", "captura 22")
	referencia.position = Vector3(-4, 0, 21.5)
	referencia.rotation_degrees.y = -90
	for k in 10:
		_cervos_passo(0.1)
	var estado_22 := str(grupos_cervos[0]["estado"])
	await _foto("22-furtivo-normal-espanta.png",
		_cervos_centro(0) + Vector3(13, 12, 17),
		_cervos_centro(0) + Vector3(2.5, 0.8, 0), 16)
	_definir_modo_ref("agachado", "captura 23")
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 2
	referencia.position = Vector3(-13, 0, -6)
	referencia.rotation_degrees.y = -135
	ref_fase = 2.1
	_pose_agachado(1.0)
	for k in 5:
		_posicionar_alcateia(Vector3(-19, 0, -13), 0,
			"caminhada", 0.3)
		_alcateia_passo(0.1)
	var estado_23 := alc_estado
	await _foto("23-furtivo-alcateia-sem-alertar.png",
		Vector3(-6, 15, 5), Vector3(-16, 0.8, -10), 20)
	referencia.position = Vector3(-1.5, 0, 28.5)
	referencia.rotation_degrees.y = 90
	ref_fase = 0.4
	_pose_agachado(1.0)
	await _foto("24-furtivo-hud.png", Vector3(6, 8, 40),
		Vector3(-0.5, 0.9, 28.5), 10)
	var draws_hud_on := await _medir()
	hud_furtivo.visible = false
	var draws_hud_off := await _medir()
	hud_furtivo.visible = true
	_cervos_reset()
	for b in bandidos:
		if b["nome"] == "vigia":
			b["estado"] = "calmo"
			(b["no"] as Node3D).rotation_degrees.y = \
				float(b["rot_base"])
	referencia.position = vigia_pos + Vector3(0, 0, 5)
	referencia.rotation_degrees.y = 180
	ref_fase = 1.4
	_pose_agachado(1.0)
	for k in 5:
		_bandidos_passo(0.1)
	var estado_25 := str(bandidos[1]["estado"])
	await _foto("25-furtivo-vigia-sem-alertar.png",
		Vector3(27, 13, 1), Vector3(17.5, 0.8, -14), 17)
	# restaura p/ medicoes de setor comparaveis
	hud_furtivo.visible = false
	_definir_modo_ref("normal", "fim auditoria furtivo")
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	_animar(referencia, "idle", 0.5)
	_cervos_reset()
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 1
	for b in bandidos:
		if b["nome"] == "vigia":
			b["estado"] = "calmo"
			(b["no"] as Node3D).rotation_degrees.y = \
				float(b["rot_base"])
	return {
		"personagem": "protagonista_campones da previa (Nino de "
			+ "producao nao copiado); pose agachada procedural "
			+ "nos pivos corpo/tronco/cabeca/bracos/pernas, "
			+ "GLB intacto",
		"controle": "C ou botao HUD alterna; WASD/setas movem; "
			+ "Shift corre e sai do agachamento; X atacar e "
			+ "F interagir saem na hora; sem objetivo/tutorial",
		"velocidades": velocidades,
		"agachado_fracao_normal": snappedf(
			float(FURTIVO_VEL["agachado"])
			/ float(FURTIVO_VEL["normal"]), 0.01),
		"transicoes": transicoes,
		"cervos": cervos_med,
		"alcateia": alc_med,
		"vigia": vigia_med,
		"capturas_estados": {"21_cervos_agachado_5m": estado_21,
			"22_cervos_normal": estado_22,
			"23_alcateia": estado_23, "25_vigia": estado_25},
		"hud_draw_calls": {"com_hud": draws_hud_on["draw_calls"],
			"sem_hud": draws_hud_off["draw_calls"],
			"delta": draws_hud_on["draw_calls"]
				- draws_hud_off["draw_calls"]},
		"log": furtivo_log,
	}


# ---------------------------------------------------------- combate
## Combate completo da previa isolada (sem integrar ao base, sem
## APK). Numeros do base reusados: espada 34, flecha 40, lobo
## comum vida 100. Alcateia: comum dano 8, alfa vida 180 dano 14
## (sugestao registrada). Cervos macho 80 (2 flechas) / femea 60 /
## jovem 40. Bandidos vigia 60/10, chefe 130/16, bruto 180/24
## lento com telegrafo. Derrotas sem gore: lobo/cervo clip de
## morte e some; bandido derrotado foge; jogador acorda na entrada
## sem perder itens/moedas. XP placeholder de caca/combate
## (10-60) maior que o de treino (5), sem progressao final.
## Primeiro golpe/tiro furtivo: x1,5 e nenhum alerta antes do
## impacto. Mira do arco simplificada (trava suave no cone de
## 35 graus + projetil com correcao fraca); sem tremor/Respirar
## nesta previa (nao havia base aqui) — documentado no cartao.
const COMB := {
	"espada_dano": 34.0, "espada_alcance": 2.2,
	"espada_arco_graus": 110.0, "espada_energia": 14.0,
	"espada_cooldown": 0.55,
	"arco_dano": 40.0, "arco_alcance": 22.0, "arco_cone_graus": 35.0,
	"arco_energia": 12.0, "arco_cooldown": 0.9,
	"flecha_vel": 28.0,
	"esquiva_energia": 20.0, "esquiva_cooldown": 0.8,
	"esquiva_dist": 3.2, "esquiva_tempo": 0.28,
	"esquiva_invuln": 0.35, "invuln_apos_dano": 0.8,
	"energia_regen": 18.0, "furtivo_bonus": 1.5,
	"xp_treino_referencia": 5,
}
const COMB_LOBO := {"alfa": {"vida": 180.0, "dano": 14.0, "xp": 60},
	"comum": {"vida": 100.0, "dano": 8.0, "xp": 25}}
const COMB_CERVO := {
	"macho": {"vida": 80.0, "carne": 2, "couro": 2, "xp": 18},
	"femea": {"vida": 60.0, "carne": 2, "couro": 1, "xp": 14},
	"jovem": {"vida": 40.0, "carne": 1, "couro": 1, "xp": 10}}
const COMB_BANDIDO := {
	"vigia": {"vida": 60.0, "dano": 10.0, "vel": 3.2,
		"alcance": 1.9, "cooldown": 1.1, "telegrafo": 0.25,
		"visual": 12.0, "visual_agachado": 7.0, "xp": 30},
	"chefe": {"vida": 130.0, "dano": 16.0, "vel": 2.9,
		"alcance": 2.0, "cooldown": 1.3, "telegrafo": 0.35,
		"visual": 10.0, "visual_agachado": 6.0, "xp": 55},
	"bruto": {"vida": 180.0, "dano": 24.0, "vel": 2.0,
		"alcance": 2.2, "cooldown": 2.0, "telegrafo": 0.6,
		"visual": 9.0, "visual_agachado": 5.5, "xp": 45}}


func _comb_log(evento: String) -> void:
	combate_log.append({"t": snappedf(combate_tempo, 0.01),
		"evento": evento})


func _criar_combate() -> void:
	var inv: Dictionary = _ez().inventario
	jogador = {"vida": _ez().vida, "vida_max": 100.0,
		"energia": _ez().energia,
		"energia_max": 100.0, "invuln_t": 0.0, "espada_cd": 0.0,
		"arco_cd": 0.0, "esquiva_cd": 0.0, "dash_t": 0.0,
		"dash_dir": Vector2.ZERO, "sem_gasto_t": 9.0,
		"silencio_t": 0.0, "log_energia_t": -9.0,
		"flechas": int(inv.get("kit_flecha", 0))
			+ int(inv.get("flechas_treino", 0)),
		"moedas": _ez().moedas, "xp": 0,
		"carne": int(inv.get("carne_cervo", 0)),
		"couro": int(inv.get("couro", 0)),
		"picareta": int(inv.get("kit_picareta", 0)) > 0
			or int(inv.get("kit_picareta_lendaria", 0)) > 0,
		"lendaria": int(inv.get("kit_picareta_lendaria", 0)) > 0,
		"picareta_cd": 0.0,
		"pedra": int(inv.get("pedra_comum", 0)),
		"carvao": int(inv.get("carvao", 0)),
		"cobre": int(inv.get("cobre", 0)),
		"ferro": int(inv.get("ferro", 0)),
		"derrotas": 0, "dano_causado": 0.0,
		"dano_recebido": 0.0}
	for w in alcateia:
		var def: Dictionary = COMB_LOBO["alfa" if w["nome"] == "alfa"
			else "comum"]
		w["vida_max"] = def["vida"]
		w["vida"] = def["vida"]
		w["dano"] = def["dano"]
		w["xp"] = def["xp"]
		w["recua"] = false
		w["disperso"] = false
		w["morto_t"] = -1.0
	for c in cervos:
		var def2: Dictionary = COMB_CERVO[c["papel"]]
		c["vida_max"] = def2["vida"]
		c["vida"] = def2["vida"]
		c["ferido"] = false
		c["morto_t"] = -1.0
	for b in bandidos:
		var def3: Dictionary = COMB_BANDIDO[b["nome"]]
		b["vida_max"] = def3["vida"]
		b["vida"] = def3["vida"]
		b["casa"] = (b["no"] as Node3D).position
		b["cd"] = 0.0
		b["telegrafo_t"] = 0.0
		b["clip_combate"] = ""
	# projeteis (pool, sem emissivo) e numeros de dano contidos
	for i in 6:
		var mi := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.07, 0.07, 0.72)
		caixa.material = _mat(Color(0.85, 0.72, 0.45))
		mi.mesh = caixa
		mi.cast_shadow = GeometryInstance3D \
			.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		projeteis.append({"no": mi, "ativo": false,
			"vel": Vector3.ZERO, "alvo_tipo": "", "alvo": {},
			"bonus": 1.0, "vida_t": 0.0})
	for i in 10:
		var rot := Label3D.new()
		rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rot.shaded = false
		rot.no_depth_test = true
		rot.font_size = 72
		rot.pixel_size = 0.009
		rot.outline_size = 10
		rot.modulate = Color(1.0, 0.92, 0.7)
		rot.outline_modulate = Color(0.16, 0.1, 0.05, 0.9)
		rot.visible = false
		add_child(rot)
		popups.append({"no": rot, "t": 0.0})
	alvo_vida_3d = Label3D.new()
	alvo_vida_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alvo_vida_3d.shaded = false
	alvo_vida_3d.no_depth_test = true
	alvo_vida_3d.font_size = 48
	alvo_vida_3d.pixel_size = 0.0075
	alvo_vida_3d.outline_size = 8
	alvo_vida_3d.modulate = Color(0.98, 0.95, 0.86)
	alvo_vida_3d.outline_modulate = Color(0.14, 0.1, 0.06, 0.9)
	alvo_vida_3d.visible = false
	add_child(alvo_vida_3d)
	_criar_hud_combate()


func _criar_hud_combate() -> void:
	# familia visual do HUD furtivo: painel escuro, borda dourada,
	# Alegreya; vida/energia + contadores placeholder, sem marcador
	hud_combate = CanvasLayer.new()
	hud_combate.layer = 11
	hud_combate.visible = false
	add_child(hud_combate)
	var fonte := FontesLume.texto()
	hud_flash = ColorRect.new()
	hud_flash.color = Color(0.75, 0.12, 0.08, 0.0)
	hud_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_combate.add_child(hud_flash)
	var painel := PanelContainer.new()
	painel.position = Vector2(24, 24)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.13, 0.18, 0.14, 0.85)
	estilo.border_color = Color(0.85, 0.68, 0.38, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	estilo.set_content_margin_all(14)
	painel.add_theme_stylebox_override("panel", estilo)
	hud_combate.add_child(painel)
	painel.visible = false  # HUD enxuto substitui o painel
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)
	hud_vida_rotulo = Label.new()
	hud_vida_rotulo.add_theme_font_override("font", fonte)
	hud_vida_rotulo.add_theme_font_size_override("font_size", 26)
	hud_vida_rotulo.add_theme_color_override("font_color",
		Color(0.98, 0.94, 0.84))
	caixa.add_child(hud_vida_rotulo)
	for par in [["vida", Color(0.72, 0.2, 0.16)],
			["energia", Color(0.35, 0.62, 0.38)]]:
		var fundo := Control.new()
		fundo.custom_minimum_size = Vector2(280, 16)
		var bg := ColorRect.new()
		bg.color = Color(0.05, 0.06, 0.05, 0.85)
		bg.size = Vector2(280, 16)
		fundo.add_child(bg)
		var fill := ColorRect.new()
		fill.color = par[1]
		fill.size = Vector2(280, 16)
		fundo.add_child(fill)
		caixa.add_child(fundo)
		if par[0] == "vida":
			hud_vida_fill = fill
		else:
			hud_energia_fill = fill
	hud_info_rotulo = Label.new()
	hud_info_rotulo.add_theme_font_override("font", fonte)
	hud_info_rotulo.add_theme_font_size_override("font_size", 22)
	hud_info_rotulo.add_theme_color_override("font_color",
		Color(0.92, 0.89, 0.78))
	caixa.add_child(hud_info_rotulo)
	var ajuda := Label.new()
	ajuda.text = ""  # sem dicas de teclado no HUD de toque
	ajuda.add_theme_font_override("font", fonte)
	ajuda.add_theme_font_size_override("font_size", 20)
	ajuda.add_theme_color_override("font_color",
		Color(0.85, 0.84, 0.74, 0.9))
	caixa.add_child(ajuda)
	hud_banner = PanelContainer.new()
	hud_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_banner.offset_left = -340
	hud_banner.offset_right = 340
	hud_banner.offset_top = 36
	hud_banner.offset_bottom = 104
	var estilo_b := StyleBoxFlat.new()
	estilo_b.bg_color = Color(0.35, 0.28, 0.12, 0.9)
	estilo_b.border_color = Color(0.98, 0.76, 0.36, 0.95)
	estilo_b.set_border_width_all(2)
	estilo_b.set_corner_radius_all(14)
	hud_banner.add_theme_stylebox_override("panel", estilo_b)
	hud_banner_rotulo = Label.new()
	hud_banner_rotulo.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	hud_banner_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_banner_rotulo.add_theme_font_override("font", fonte)
	hud_banner_rotulo.add_theme_font_size_override("font_size", 30)
	hud_banner_rotulo.add_theme_color_override("font_color",
		Color(1.0, 0.95, 0.82))
	hud_banner.add_child(hud_banner_rotulo)
	hud_banner.visible = false
	hud_combate.add_child(hud_banner)
	_atualizar_hud_combate()


func _atualizar_hud_combate() -> void:
	if not hud_vida_fill:
		return
	var fv := clampf(float(jogador["vida"])
		/ float(jogador["vida_max"]), 0.0, 1.0)
	var fe := clampf(float(jogador["energia"])
		/ float(jogador["energia_max"]), 0.0, 1.0)
	hud_vida_fill.size.x = 280.0 * fv
	hud_energia_fill.size.x = 280.0 * fe
	hud_vida_rotulo.text = "Vida %d/%d" % [int(ceil(
		float(jogador["vida"]))), int(jogador["vida_max"])]
	hud_info_rotulo.text = "Moedas %d · Flechas %d · Carne %d · Couro %d\nPedra %d · Carvão %d · Cobre %d · Ferro %d" \
		% [int(jogador["moedas"]), int(jogador["flechas"]),
		int(jogador["carne"]), int(jogador["couro"]),
		int(jogador.get("pedra", 0)), int(jogador.get("carvao", 0)),
		int(jogador.get("cobre", 0)), int(jogador.get("ferro", 0))]


func _banner(texto: String, duracao := 3.2) -> void:
	hud_banner_rotulo.text = texto
	hud_banner.visible = false
	banner_t = duracao
	if hud_enxuto != null:
		hud_enxuto.banner(texto, duracao)
	_comb_log("banner: " + texto)


func _popup_dano(pos: Vector3, texto: String, cor: Color) -> void:
	for p in popups:
		if float(p["t"]) <= 0.0:
			p["t"] = 0.95
			var no: Label3D = p["no"]
			no.text = texto
			no.modulate = cor
			no.position = pos + Vector3(0, 1.85, 0)
			no.visible = true
			return


func _mostrar_vida_alvo(ent: Dictionary, nome: String) -> void:
	alvo_vida_3d.text = "%s · %d/%d" % [nome,
		int(ceil(maxf(float(ent["vida"]), 0.0))),
		int(ent["vida_max"])]
	alvo_vida_3d.position = (ent["no"] as Node3D).position \
		+ Vector3(0, 3.15, 0)
	alvo_vida_3d.visible = true
	alvo_vida_t = 2.2


func _frente_ref() -> Vector3:
	var r := deg_to_rad(referencia.rotation_degrees.y)
	return Vector3(sin(r), 0, cos(r))


func _encarar_ref(alvo: Vector3) -> void:
	var d := alvo - referencia.position
	d.y = 0
	if d.length() > 0.05:
		referencia.rotation_degrees.y = rad_to_deg(atan2(d.x, d.z))


func _alvos_vivos() -> Array:
	var saida: Array = []
	for w in alcateia:
		if float(w["vida"]) > 0.0:
			saida.append({"tipo": "lobo", "ent": w,
				"nome": "Lobo " + str(w["nome"])})
	for c in cervos:
		if float(c["vida"]) > 0.0:
			saida.append({"tipo": "cervo", "ent": c,
				"nome": "Cervo " + str(c["papel"])})
	for b in bandidos:
		if float(b["vida"]) > 0.0 \
				and b["estado"] != "fugindo_derrotado" \
				and b["estado"] != "fora":
			saida.append({"tipo": "bandido", "ent": b,
				"nome": "Bandido " + str(b["nome"])})
	if ovelhas != null:
		for ov in ovelhas.ovelhas:
			if float(ov["vida"]) > 0.0:
				saida.append({"tipo": "ovelha", "ent": ov,
					"nome": "Ovelha " + str(ov["cor"])})
	return saida


func _alvo_desprevenido(tipo: String, ent: Dictionary) -> bool:
	if ref_modo != "agachado":
		return false
	match tipo:
		"lobo":
			return alc_estado == "patrulha"
		"cervo":
			return str(grupos_cervos[int(ent["grupo"])]["estado"]) \
				== "pastando"
		"bandido":
			return str(ent["estado"]) == "calmo"
		"ovelha":
			return str(ent["estado"]) == "pastando"
	return false


func _gastar_energia(custo: float) -> bool:
	if float(jogador["energia"]) < custo:
		if combate_tempo - float(jogador.get("log_energia_t", -9.0)) \
				> 1.5:
			jogador["log_energia_t"] = combate_tempo
			_comb_log("sem energia (%.0f < %.0f)" % [
				float(jogador["energia"]), custo])
		if hud_enxuto != null:
			hud_enxuto.avisar_energia_insuficiente()
		return false
	jogador["energia"] = float(jogador["energia"]) - custo
	jogador["sem_gasto_t"] = 0.0
	return true


func _ataque_espada() -> bool:
	if float(jogador["espada_cd"]) > 0.0:
		return false
	var furtivo := ref_modo == "agachado"
	if not _gastar_energia(float(COMB["espada_energia"])):
		return false
	if furtivo:
		jogador["silencio_t"] = 0.8
	_sair_furtivo("atacar")
	jogador["espada_cd"] = float(COMB["espada_cooldown"])
	_som(_som_arma("ar"))
	ref_clip = ""
	_ref_clip("ataque", 1.6)
	var frente := _frente_ref()
	var acertou := 0
	for a in _alvos_vivos():
		var ent: Dictionary = a["ent"]
		var d: Vector3 = (ent["no"] as Node3D).position \
			- referencia.position
		d.y = 0
		if d.length() > float(COMB["espada_alcance"]):
			continue
		var ang := rad_to_deg(frente.angle_to(d.normalized())) \
			if d.length() > 0.05 else 0.0
		if ang > float(COMB["espada_arco_graus"]) * 0.5:
			continue
		var bonus := float(COMB["furtivo_bonus"]) \
			if furtivo and _alvo_desprevenido_pre(
				str(a["tipo"]), ent) else 1.0
		_aplicar_dano_alvo(str(a["tipo"]), ent,
			_dano_equipado() * bonus, "espada", bonus)
		acertou += 1
	_comb_log("espada: %d alvo(s) no arco frontal%s" % [acertou,
		" (furtivo)" if furtivo else ""])
	return true


func _alvo_desprevenido_pre(tipo: String, ent: Dictionary) -> bool:
	# estado do alvo antes do impacto (o jogador ja saiu do
	# agachamento ao atacar; quem conta e o alvo desprevenido)
	match tipo:
		"lobo":
			return alc_estado == "patrulha"
		"cervo":
			return str(grupos_cervos[int(ent["grupo"])]["estado"]) \
				== "pastando"
		"bandido":
			return str(ent["estado"]) == "calmo"
		"ovelha":
			return str(ent["estado"]) == "pastando"
	return false


func _ataque_arco() -> bool:
	if float(jogador["arco_cd"]) > 0.0:
		return false
	if int(jogador["flechas"]) <= 0:
		_comb_log("sem flechas")
		return false
	var furtivo := ref_modo == "agachado"
	if not _gastar_energia(float(COMB["arco_energia"])):
		return false
	if furtivo:
		jogador["silencio_t"] = 0.8
	# mira simplificada: alvo vivo mais proximo no cone frontal
	var frente := _frente_ref()
	var melhor: Dictionary = {}
	var melhor_dist := 999.0  # menor angulo
	for a in _alvos_vivos():
		var ent: Dictionary = a["ent"]
		var d: Vector3 = (ent["no"] as Node3D).position \
			- referencia.position
		d.y = 0
		if d.length() > float(COMB["arco_alcance"]):
			continue
		var ang := rad_to_deg(frente.angle_to(d.normalized()))
		if ang <= float(COMB["arco_cone_graus"]) \
				and ang < melhor_dist:
			melhor_dist = ang
			melhor = a
	_sair_furtivo("atacar")
	jogador["arco_cd"] = float(COMB["arco_cooldown"])
	jogador["flechas"] = int(jogador["flechas"]) - 1
	ref_clip = ""
	_ref_clip("ataque", 1.2)
	for p in projeteis:
		if not p["ativo"]:
			var mi: MeshInstance3D = p["no"]
			mi.position = referencia.position + Vector3(0, 1.55, 0) \
				+ frente * 0.7
			var dir := frente
			p["alvo_tipo"] = ""
			p["alvo"] = {}
			p["bonus"] = 1.0
			if not melhor.is_empty():
				var ent2: Dictionary = melhor["ent"]
				var alvo_pos: Vector3 = (ent2["no"] as Node3D) \
					.position + Vector3(0, 1.1, 0)
				dir = (alvo_pos - mi.position).normalized()
				p["alvo_tipo"] = str(melhor["tipo"])
				p["alvo"] = ent2
				if furtivo and _alvo_desprevenido_pre(
						str(melhor["tipo"]), ent2):
					p["bonus"] = float(COMB["furtivo_bonus"])
			p["vel"] = dir * float(COMB["flecha_vel"])
			p["ativo"] = true
			p["vida_t"] = 1.6
			mi.visible = true
			mi.look_at(mi.position + dir, Vector3.UP)
			_comb_log("flecha disparada%s alvo=%s" % [
				" furtiva" if furtivo else "",
				str(melhor.get("nome", "nenhum"))])
			return true
	return false


func _esquiva(dir: Vector2) -> bool:
	if float(jogador["esquiva_cd"]) > 0.0 \
			or float(jogador["dash_t"]) > 0.0:
		return false
	if not _gastar_energia(float(COMB["esquiva_energia"])):
		return false
	_sair_furtivo("esquivar")
	if dir.length() < 0.05:
		var f := _frente_ref()
		dir = Vector2(f.x, f.z)
	jogador["dash_dir"] = dir.normalized()
	jogador["dash_t"] = float(COMB["esquiva_tempo"])
	jogador["esquiva_cd"] = float(COMB["esquiva_cooldown"])
	jogador["invuln_t"] = maxf(float(jogador["invuln_t"]),
		float(COMB["esquiva_invuln"]))
	referencia.rotation_degrees.y = rad_to_deg(
		atan2(dir.x, dir.y))
	_comb_log("esquiva (invulneravel %.2f s)" % float(
		COMB["esquiva_invuln"]))
	return true


func _dano_jogador(dano: float, origem: Vector3, fonte: String) -> bool:
	if float(jogador["vida"]) <= 0.0:
		return false
	# Escudo do kit (mesma regra do vilarejo): bloquear de
	# frente reduz 70% e custa energia; costas/lado nao protege.
	if _bloqueando and _ez().escudo_equipado:
		var para_origem := origem - referencia.position
		para_origem.y = 0
		if para_origem.length() > 0.05 and rad_to_deg(
				_frente_ref().angle_to(
					para_origem.normalized())) <= 65.0:
			if _gastar_energia(10.0):
				dano *= 0.3
				_popup_dano(referencia.position, "bloqueado",
					Color(0.75, 0.85, 1.0))
				_comb_log("escudo bloqueou %s (-70%%)" % fonte)
	if float(jogador["invuln_t"]) > 0.0:
		_comb_log("dano evitado (invulneravel/esquiva): %s %.0f"
			% [fonte, dano])
		_popup_dano(referencia.position, "esquivou",
			Color(0.75, 0.9, 1.0))
		return false
	# Vestuario: defesa (teto 40%) multiplica com o
	# bloqueio de escudo acima; vale p/ alcateia/bandidos.
	dano = _ez().dano_apos_vestuario(dano)
	jogador["vida"] = float(jogador["vida"]) - dano
	jogador["dano_recebido"] = float(jogador["dano_recebido"]) + dano
	jogador["invuln_t"] = float(COMB["invuln_apos_dano"])
	# knockback contido, respeitando colisao do mapa
	var dir := referencia.position - origem
	dir.y = 0
	if dir.length() > 0.05:
		var destino := referencia.position \
			+ dir.normalized() * 1.15
		if not _bloqueado(Vector2(destino.x, destino.z), 0.45):
			referencia.position = destino
	hud_flash.color.a = 0.26
	if visuais != null and dano >= 10.0:
		visuais.disparar_shake(0.12)
	_popup_dano(referencia.position, "-%d" % int(dano),
		Color(1.0, 0.45, 0.38))
	_comb_log("jogador recebeu %.0f de %s (vida %.0f)" % [dano,
		fonte, maxf(float(jogador["vida"]), 0.0)])
	if float(jogador["vida"]) <= 0.0:
		_derrota_jogador(fonte)
	_atualizar_hud_combate()
	return true


func _derrota_jogador(fonte: String) -> void:
	# sem gore, sem perder itens/moedas: acorda na entrada sul
	jogador["derrotas"] = int(jogador["derrotas"]) + 1
	_comb_log("derrota do jogador (%s); acorda na entrada, "
		% fonte + "itens/moedas preservados")
	referencia.position = Vector3(0, 0, 31.5)
	referencia.rotation_degrees.y = 180
	jogador["vida"] = 55.0
	jogador["energia"] = float(jogador["energia_max"])
	jogador["invuln_t"] = 1.5
	_definir_modo_ref("normal", "derrota/respawn")
	ref_clip = ""
	_ref_clip("idle", 1.0)
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_banner("Você acordou na entrada da floresta")
	_atualizar_hud_combate()


func _clip_entidade(tipo: String, ent: Dictionary, clip: String,
		tempo := -1.0) -> void:
	match tipo:
		"lobo":
			_alc_clip(alcateia.find(ent), clip, tempo)
		"cervo":
			_cervo_clip(ent, clip, tempo)
		"bandido":
			ent["clip_combate"] = clip
			_animar(ent["no"], clip,
				0.45 if tempo < 0.0 else tempo)
		"ovelha":
			if ovelhas != null:
				ovelhas._clip(ent, clip, tempo)


func _aplicar_dano_alvo(tipo: String, ent: Dictionary, dano: float,
		fonte: String, bonus := 1.0) -> void:
	if float(ent["vida"]) <= 0.0:
		return
	if tipo == "ovelha":
		# Abate sem gore + drops no modulo (carne de
		# cordeiro/couro; lugar renasce no dia seguinte).
		_som(_som_arma("alvo"))
		_popup_dano((ent["no"] as Node3D).position,
			"-%d" % int(round(dano)),
			Color(1.0, 0.85, 0.45) if bonus > 1.0
			else Color(1.0, 0.93, 0.75))
		jogador["dano_causado"] = \
			float(jogador["dano_causado"]) + dano
		ovelhas.aplicar_dano(ent, dano, fonte)
		_mostrar_vida_alvo(ent, "Ovelha " + str(ent["cor"]))
		_atualizar_hud_combate()
		return
	ent["vida"] = float(ent["vida"]) - dano
	jogador["dano_causado"] = float(jogador["dano_causado"]) + dano
	var nome := ""
	match tipo:
		"lobo":
			nome = "Lobo " + str(ent["nome"])
		"cervo":
			nome = "Cervo " + str(ent["papel"])
		"bandido":
			nome = "Bandido " + str(ent["nome"])
	_popup_dano((ent["no"] as Node3D).position,
		"-%d" % int(round(dano)),
		Color(1.0, 0.85, 0.45) if bonus > 1.0
		else Color(1.0, 0.93, 0.75))
	_mostrar_vida_alvo(ent, nome)
	_comb_log("%s recebeu %.0f de %s%s (vida %.0f/%.0f)" % [nome,
		dano, fonte, " furtivo x1,5" if bonus > 1.0 else "",
		maxf(float(ent["vida"]), 0.0), float(ent["vida_max"])])
	if float(ent["vida"]) > 0.0:
		_clip_entidade(tipo, ent, "dano", 0.3)
	match tipo:
		"lobo":
			_dano_lobo(ent, fonte)
		"cervo":
			_som(_som_arma("alvo"))
			_dano_cervo(ent)
		"bandido":
			_som(_som_arma("alvo"))
			_dano_bandido(ent, bonus)
	_atualizar_hud_combate()


func _dano_lobo(w: Dictionary, fonte: String) -> void:
	_som("lobo_derrota" if float(w["vida"]) <= 0.0
		else "lobo_dano")
	if float(w["vida"]) <= 0.0:
		w["morto_t"] = 1.4
		_clip_entidade("lobo", w, "morte", 0.5)
		jogador["xp"] = int(jogador["xp"]) + int(w["xp"])
		_comb_log("lobo %s caiu sem gore (+%d XP placeholder); "
			% [str(w["nome"]), int(w["xp"])] + "some apos o clip")
		if w["nome"] == "alfa":
			# regra escolhida: alfa cai => alcateia dispersa e
			# nao volta a atacar nesta visita (renasce no dia
			# seguinte, integracao futura)
			alc_investindo = -1
			alc_fila_investida.clear()
			for outro in alcateia:
				if outro != w and float(outro["vida"]) > 0.0:
					outro["disperso"] = true
					outro["recua"] = true
			_alc_definir_estado("dispersao",
				"alfa caiu: alcateia dispersa")
			_banner("O alfa caiu — a alcateia se dispersa")
		return
	if float(w["vida"]) < 0.3 * float(w["vida_max"]) \
			and not w["recua"]:
		w["recua"] = true
		alc_ferido = alcateia.find(w)
		if alc_investindo == alc_ferido:
			alc_investindo = -1
			alc_fila_investida.clear()
		_comb_log("lobo %s ferido (<30%%) recua p/ o plato"
			% str(w["nome"]))
	if alc_estado == "patrulha":
		alc_detectou = alcateia.find(w)
		_alc_definir_estado("alerta",
			"alcateia alertada pelo dano (" + fonte + ")")


func _dano_cervo(c: Dictionary) -> void:
	var g: Dictionary = grupos_cervos[int(c["grupo"])]
	if float(c["vida"]) <= 0.0:
		c["morto_t"] = 1.6
		_clip_entidade("cervo", c, "morte", 0.5)
		var def: Dictionary = COMB_CERVO[c["papel"]]
		_som("coleta_pickup")
		jogador["carne"] = int(jogador["carne"]) + int(def["carne"])
		jogador["couro"] = int(jogador["couro"]) + int(def["couro"])
		jogador["xp"] = int(jogador["xp"]) + int(def["xp"])
		_comb_log("cervo %s caiu sem gore: +%d carne +%d couro "
			% [str(c["papel"]), int(def["carne"]),
			int(def["couro"])] + "+%d XP placeholder (contado, "
			% int(def["xp"]) + "sem economia/objetivo)")
	else:
		c["ferido"] = true
		_comb_log("cervo %s ferido: foge mais rapido (6,5 m/s) "
			% str(c["papel"]) + "e alerta o grupo")
	# grupo inteiro foge na hora (alerta pelo impacto)
	var centro := _cervos_centro(int(c["grupo"]))
	var dir := Vector2(centro.x - referencia.position.x,
		centro.z - referencia.position.z)
	if dir.length() < 0.1:
		dir = g["dir_fuga"]
	dir = (dir.normalized() * 0.65
		+ (g["dir_fuga"] as Vector2) * 0.35).normalized()
	g["dir_fuga_atual"] = dir
	g["destino_fuga"] = centro + Vector3(dir.x * 11.0, 0,
		dir.y * 11.0)
	g["estado"] = "fuga"
	g["tempo"] = 0.0
	g["calma"] = 0.0
	_cervo_log(str(g["nome"]), "fuga pelo impacto no cervo "
		+ str(c["papel"]))


func _alertar_bandidos(motivo: String, exceto: Dictionary) -> void:
	for b in bandidos:
		if b == exceto or float(b["vida"]) <= 0.0 \
				or b["estado"] in ["fugindo_derrotado", "fora",
				"combate"]:
			continue
		b["estado"] = "combate"
		_comb_log("bandido %s alertado (%s)" % [str(b["nome"]),
			motivo])


func _dano_bandido(b: Dictionary, bonus: float) -> void:
	if float(b["vida"]) <= 0.0:
		# derrotado foge sem gore (nao morre)
		b["estado"] = "fugindo_derrotado"
		var def: Dictionary = COMB_BANDIDO[b["nome"]]
		jogador["xp"] = int(jogador["xp"]) + int(def["xp"])
		_comb_log("bandido %s derrotado foge sem gore "
			% str(b["nome"]) + "(+%d XP placeholder)" % int(def["xp"]))
		# furtivo limpo: se caiu no primeiro golpe/tiro e os
		# outros estavam calmos, ninguem e alertado pelo impacto
		var outros_calmos := true
		for outro in bandidos:
			if outro != b and outro["estado"] == "combate":
				outros_calmos = false
		if bonus > 1.0 and outros_calmos:
			_comb_log("queda furtiva sem testemunha: "
				+ "acampamento segue calmo")
		else:
			_alertar_bandidos("queda do " + str(b["nome"]), b)
		_verificar_tomada()
		return
	b["estado"] = "combate"
	_alertar_bandidos("dano no " + str(b["nome"]), b)


func _verificar_tomada() -> void:
	if acamp_estado != "HOSTIL":
		return
	for b in bandidos:
		if b["estado"] not in ["fugindo_derrotado", "fora"]:
			return
	acamp_estado = "CONQUISTADO"
	_som("inventario_abrir")
	_som("ui_confirmacao")
	jogador["moedas"] = int(jogador["moedas"]) + 60
	_comb_log("tomada do acampamento: HOSTIL -> CONQUISTADO; "
		+ "bau +60 moedas contadas (sem economia "
		+ "final/objetivo)")
	_ez().floresta_estado["acampamento_dia"] = ciclo_dia
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	_banner("Acampamento conquistado — baú +60 moedas")


func _bandido_clip(b: Dictionary, clip: String) -> void:
	if str(b.get("clip_combate", "")) == clip:
		return
	b["clip_combate"] = clip
	var pilha: Array = [b["no"]]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for f in n.get_children():
			pilha.append(f)
		if n is AnimationPlayer:
			var ap := n as AnimationPlayer
			if ap.has_animation(clip):
				if clip in ["idle", "caminhada"]:
					ap.get_animation(clip).loop_mode = \
						Animation.LOOP_LINEAR
				ap.speed_scale = 1.0
				ap.stop(true)
				ap.play(clip)
			return


func _combate_passo(delta: float) -> void:
	combate_tempo += delta
	for chave in ["invuln_t", "espada_cd", "arco_cd", "esquiva_cd",
			"silencio_t", "picareta_cd"]:
		jogador[chave] = maxf(float(jogador[chave]) - delta, 0.0)
	jogador["sem_gasto_t"] = float(jogador["sem_gasto_t"]) + delta
	if float(jogador["sem_gasto_t"]) > 0.8:
		jogador["energia"] = minf(float(jogador["energia_max"]),
			float(jogador["energia"])
			+ float(COMB["energia_regen"]) * delta)
	if float(jogador["dash_t"]) > 0.0:
		jogador["dash_t"] = float(jogador["dash_t"]) - delta
		var dir: Vector2 = jogador["dash_dir"]
		var vel := float(COMB["esquiva_dist"]) \
			/ float(COMB["esquiva_tempo"])
		var destino := referencia.position \
			+ Vector3(dir.x, 0, dir.y) * vel * delta
		if not _bloqueado(Vector2(destino.x, destino.z), 0.45):
			referencia.position = destino
	# projeteis com correcao fraca p/ o alvo travado (mira suave)
	for p in projeteis:
		if not p["ativo"]:
			continue
		p["vida_t"] = float(p["vida_t"]) - delta
		var mi: MeshInstance3D = p["no"]
		var alvo: Dictionary = p["alvo"]
		if not alvo.is_empty() and float(alvo.get("vida", 0.0)) > 0.0:
			var alvo_pos: Vector3 = (alvo["no"] as Node3D).position \
				+ Vector3(0, 1.1, 0)
			var desejada := (alvo_pos - mi.position).normalized() \
				* float(COMB["flecha_vel"])
			p["vel"] = (p["vel"] as Vector3).lerp(desejada,
				clampf(delta * 3.5, 0.0, 1.0))
		mi.position += (p["vel"] as Vector3) * delta
		if (p["vel"] as Vector3).length() > 0.1:
			mi.look_at(mi.position + (p["vel"] as Vector3),
				Vector3.UP)
		var acertou := false
		for a in _alvos_vivos():
			var ent: Dictionary = a["ent"]
			if not alvo.is_empty() and ent != alvo:
				continue  # mira travada: nao acerta quem cruza
			var centro: Vector3 = (ent["no"] as Node3D).position \
				+ Vector3(0, 1.1, 0)
			if mi.position.distance_to(centro) < 0.85:
				_aplicar_dano_alvo(str(a["tipo"]), ent,
					float(COMB["arco_dano"]) * float(p["bonus"])
					if ent == alvo else float(COMB["arco_dano"]),
					"flecha",
					float(p["bonus"]) if ent == alvo else 1.0)
				acertou = true
				break
		if acertou or float(p["vida_t"]) <= 0.0 \
				or mi.position.y < 0.05:
			p["ativo"] = false
			mi.visible = false
			if not acertou:
				_comb_log("flecha errou/perdeu-se")
	# lobos feridos/dispersos recuam p/ o plato (fora do cerco)
	for i in alcateia.size():
		var w: Dictionary = alcateia[i]
		if float(w["vida"]) > 0.0 and w.get("recua", false) \
				and alc_estado != "dispersao":
			var destino := Vector3(-21, 1, -22) if i == 0 \
				else Vector3(-22.5 + 1.6 * i, 0, -19.5)
			if _alc_mover(i, destino, 4.2, delta):
				_alc_clip(i, "idle")
				_alc_encarar(i, referencia.position, delta)
		if float(w.get("morto_t", -1.0)) > 0.0:
			w["morto_t"] = float(w["morto_t"]) - delta
			if float(w["morto_t"]) <= 0.0:
				(w["no"] as Node3D).visible = false
				_comb_log("lobo %s sumiu apos o clip de morte"
					% str(w["nome"]))
	for c in cervos:
		if float(c.get("morto_t", -1.0)) > 0.0:
			c["morto_t"] = float(c["morto_t"]) - delta
			if float(c["morto_t"]) <= 0.0:
				(c["no"] as Node3D).visible = false
				_comb_log("cervo %s sumiu apos o clip de morte"
					% str(c["papel"]))
	for p2 in popups:
		if float(p2["t"]) > 0.0:
			p2["t"] = float(p2["t"]) - delta
			var no2: Label3D = p2["no"]
			no2.position.y += delta * 0.85
			if float(p2["t"]) <= 0.0:
				no2.visible = false
	if alvo_vida_t > 0.0:
		alvo_vida_t -= delta
		if alvo_vida_t <= 0.0:
			alvo_vida_3d.visible = false
	if banner_t > 0.0:
		banner_t -= delta
		if banner_t <= 0.0:
			hud_banner.visible = false
	if hud_flash and hud_flash.color.a > 0.0:
		hud_flash.color.a = maxf(hud_flash.color.a - delta * 0.9,
			0.0)
	_atualizar_hud_combate()


func _reset_jogador(vida := 100.0) -> void:
	jogador["vida"] = vida
	jogador["energia"] = 100.0
	jogador["invuln_t"] = 0.0
	jogador["espada_cd"] = 0.0
	jogador["arco_cd"] = 0.0
	jogador["esquiva_cd"] = 0.0
	jogador["picareta_cd"] = 0.0
	jogador["dash_t"] = 0.0
	jogador["dano_causado"] = 0.0
	jogador["dano_recebido"] = 0.0
	referencia.visible = true


func _reset_alcateia_combate() -> void:
	for w in alcateia:
		w["vida"] = w["vida_max"]
		w["recua"] = false
		w["disperso"] = false
		w["morto_t"] = -1.0
		w["alertou"] = false
		(w["no"] as Node3D).visible = true
	alc_estado = "patrulha"
	alc_estado_t = 0.0
	alc_pausa = 0.0
	alc_centro_alvo = 1
	alc_investindo = -1
	alc_fila_investida.clear()
	alc_detectou = -1


func _reset_cervos_combate() -> void:
	for c in cervos:
		c["vida"] = c["vida_max"]
		c["ferido"] = false
		c["morto_t"] = -1.0
		(c["no"] as Node3D).visible = true
	_cervos_reset()


func _reset_bandidos_combate() -> void:
	for b in bandidos:
		b["vida"] = b["vida_max"]
		b["estado"] = "calmo"
		b["cd"] = 0.0
		b["telegrafo_t"] = 0.0
		b["clip_combate"] = ""
		var no: Node3D = b["no"]
		no.position = b["casa"]
		no.rotation_degrees.y = float(b["rot_base"])
		no.visible = true
		_bandido_clip(b, "idle")
	acamp_estado = "HOSTIL"


func _passo_mundo(delta: float) -> void:
	_alcateia_passo(delta)
	_cervos_passo(delta)
	_bandidos_passo(delta)
	_combate_passo(delta)
	_rochas_passo(delta)



func _politica_luta(alvos_tipo: String, max_passos: int,
		foto: Array) -> Dictionary:
	# politica deterministica do jogador na auditoria (dt=0,1):
	# encara o hostil mais proximo (alfa tem prioridade na
	# alcateia), aproxima ate o alcance da espada, ataca quando
	# pode e esquiva de investida do alfa / telegrafo do bruto
	# (ou com vida baixa). Mesmas funcoes do interativo.
	var capturou := false
	var passos := 0
	var derrotas_inicio := int(jogador["derrotas"])
	for k in max_passos:
		passos += 1
		var hostis: Array = []
		for a in _alvos_vivos():
			if str(a["tipo"]) != alvos_tipo:
				continue
			var ent: Dictionary = a["ent"]
			if alvos_tipo == "lobo" and ent.get("disperso", false):
				continue
			if alvos_tipo == "bandido" \
					and ent["estado"] == "calmo":
				continue
			hostis.append(a)
		if hostis.is_empty():
			break
		var alvo: Dictionary = hostis[0]
		var melhor := 999.0
		for a in hostis:
			var ent2: Dictionary = a["ent"]
			var d: float = ((ent2["no"] as Node3D).position
				- referencia.position).length()
			var peso := d - (3.0 if alvos_tipo == "lobo"
				and ent2["nome"] == "alfa" else 0.0)
			if peso < melhor:
				melhor = peso
				alvo = a
		var ent_alvo: Dictionary = alvo["ent"]
		var pos_alvo: Vector3 = (ent_alvo["no"] as Node3D).position
		var dist := Vector2(pos_alvo.x - referencia.position.x,
			pos_alvo.z - referencia.position.z).length()
		_encarar_ref(pos_alvo)
		# esquiva reativa
		var perigo := false
		if alvos_tipo == "lobo" and alc_investindo >= 0:
			var w: Dictionary = alcateia[alc_investindo]
			var dw: float = ((w["no"] as Node3D).position
				- referencia.position).length()
			perigo = dw < 3.8 and (w["nome"] == "alfa"
				or float(jogador["vida"]) < 42.0
				or float(jogador["energia"]) > 58.0)
		if alvos_tipo == "bandido":
			for b in bandidos:
				if float(b.get("telegrafo_t", 0.0)) > 0.0 \
						and float(b.get("telegrafo_t", 0.0)) <= 0.35 \
						and float(jogador["energia"]) > 60.0 \
						and ((b["no"] as Node3D).position
						- referencia.position).length() < 3.0:
					perigo = true
		var telegrafando := false
		if alvos_tipo == "bandido":
			for b in bandidos:
				if float(b.get("telegrafo_t", 0.0)) > 0.0 \
						and ((b["no"] as Node3D).position
						- referencia.position).length() < 3.4:
					telegrafando = true
		if perigo:
			var f := _frente_ref()
			_esquiva(Vector2(-f.z, f.x))
		elif telegrafando or (float(jogador["energia"]) < 14.0
				and dist < 3.2):
			var dir_fuga := Vector2(
				referencia.position.x - pos_alvo.x,
				referencia.position.z - pos_alvo.z)
			_passo_referencia(0.1, dir_fuga, false)
			_encarar_ref(pos_alvo)
		elif dist > 1.85:
			var dir := Vector2(pos_alvo.x - referencia.position.x,
				pos_alvo.z - referencia.position.z)
			_passo_referencia(0.1, dir, false)
			_encarar_ref(pos_alvo)
		else:
			_ataque_espada()
		_passo_mundo(0.1)
		if not foto.is_empty() and not capturou and k >= 18:
			await _foto(str(foto[0]), foto[1], foto[2],
				float(foto[3]))
			capturou = true
		if int(jogador["derrotas"]) > derrotas_inicio:
			break
	return {"passos": passos, "capturou": capturou}


func _snapshot_jogador() -> Dictionary:
	return {"vida": snappedf(float(jogador["vida"]), 0.1),
		"energia": snappedf(float(jogador["energia"]), 0.1),
		"flechas": int(jogador["flechas"]),
		"moedas": int(jogador["moedas"]), "xp": int(jogador["xp"]),
		"carne": int(jogador["carne"]),
		"couro": int(jogador["couro"]),
		"dano_causado": snappedf(float(jogador["dano_causado"]), 0.1),
		"dano_recebido": snappedf(
			float(jogador["dano_recebido"]), 0.1)}


func _auditar_combate() -> Dictionary:
	# auditoria deterministica dt=0,1 dos 6 encontros (a-f),
	# mesmas funcoes do interativo; capturas 26-32 com HUD.
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	combate_ativo = true
	hud_combate.visible = true
	hud_furtivo.visible = true
	combate_log.clear()
	combate_tempo = 0.0
	var cenarios := {}
	var derrotas_antes := int(jogador["derrotas"])

	# (a) luta contra a alcateia na arena do covil
	_reset_jogador()
	_reset_alcateia_combate()
	_reset_cervos_combate()
	_reset_bandidos_combate()
	_definir_modo_ref("normal", "auditoria combate alcateia")
	referencia.position = Vector3(-19, 0, -14.5)
	referencia.rotation_degrees.y = 180
	_posicionar_alcateia(Vector3(-19, 0, -13), 0, "caminhada", 0.3)
	alc_estado = "alerta"
	alc_estado_t = 1.3
	alc_detectou = 1
	_comb_log("cenario (a) luta contra a alcateia")
	var res_a := await _politica_luta("lobo", 900,
		["26-combate-alcateia.png", Vector3(-11, 17, 1),
		Vector3(-19, 0.8, -15), 21.0])
	for k in 20:
		_passo_mundo(0.1)
	var lobos_a := {}
	for w in alcateia:
		lobos_a[w["nome"]] = {"vida": snappedf(
			maxf(float(w["vida"]), 0.0), 0.1),
			"recua": bool(w["recua"]),
			"disperso": bool(w["disperso"]),
			"visivel": (w["no"] as Node3D).visible}
	cenarios["a_alcateia"] = {"passos": res_a["passos"],
		"jogador": _snapshot_jogador(), "lobos": lobos_a,
		"estado_alcateia": alc_estado,
		"vitoria": float(alcateia[0]["vida"]) <= 0.0
			or _alvos_vivos().filter(
				func(a): return a["tipo"] == "lobo").is_empty()}

	# (b) caca a cervo furtivo + arco (grupo sudoeste)
	_reset_jogador()
	_reset_alcateia_combate()
	_reset_cervos_combate()
	_posicionar_alcateia(Vector3(-19, 0, -13), 0, "idle", 0.3)
	var macho: Dictionary = cervos[0]
	_definir_modo_ref("agachado", "auditoria caca furtiva")
	referencia.position = (macho["no"] as Node3D).position \
		+ Vector3(7, 0, 0)
	_encarar_ref((macho["no"] as Node3D).position)
	ref_fase = 0.8
	_pose_agachado(1.0)
	for k in 5:
		_passo_mundo(0.1)
	var estado_antes_tiro := str(grupos_cervos[0]["estado"])
	hud_banner.visible = false
	banner_t = 0.0
	_comb_log("cenario (b) caca furtiva: grupo %s a 7 m"
		% estado_antes_tiro)
	_ataque_arco()
	_passo_mundo(0.1)
	_passo_mundo(0.1)
	await _foto("27-combate-caca-furtiva.png",
		Vector3(3, 11, 34), Vector3(-6, 0.8, 20.5), 15)
	var vida_macho_1o := -1.0
	for k in 300:
		_passo_mundo(0.1)
		if vida_macho_1o < 0.0 and float(macho["vida"]) < 80.0:
			vida_macho_1o = float(macho["vida"])
		if float(macho["vida"]) <= 0.0:
			break
		if float(jogador["arco_cd"]) <= 0.0 \
				and vida_macho_1o >= 0.0:
			_encarar_ref((macho["no"] as Node3D).position)
			_ataque_arco()
	for k in 20:
		_passo_mundo(0.1)
	cenarios["b_caca_furtiva"] = {
		"estado_grupo_antes_do_tiro": estado_antes_tiro,
		"vida_macho_apos_1a_flecha": vida_macho_1o,
		"macho_vida_final": maxf(float(macho["vida"]), 0.0),
		"estado_grupo_depois": str(grupos_cervos[0]["estado"]),
		"jogador": _snapshot_jogador()}

	# (c) assalto furtivo ao acampamento: vigia cai sem alerta,
	# depois tiro furtivo no chefe e luta com chefe+bruto
	_reset_jogador()
	_reset_bandidos_combate()
	_reset_alcateia_combate()
	_posicionar_alcateia(Vector3(-19, 0, -13), 0, "idle", 0.3)
	var vigia: Dictionary = bandidos[1]
	var chefe: Dictionary = bandidos[0]
	_definir_modo_ref("agachado", "auditoria assalto furtivo")
	referencia.position = (vigia["no"] as Node3D).position \
		+ Vector3(0, 0, 5)
	_encarar_ref((vigia["no"] as Node3D).position)
	ref_fase = 1.2
	_pose_agachado(1.0)
	for k in 5:
		_passo_mundo(0.1)
	var vigia_antes := str(vigia["estado"])
	hud_banner.visible = false
	banner_t = 0.0
	_comb_log("cenario (c) assalto furtivo: vigia %s a 5 m"
		% vigia_antes)
	_ataque_arco()
	for k in 7:
		_passo_mundo(0.1)
	var chefe_apos_vigia := str(chefe["estado"])
	var bruto_apos_vigia := str(bandidos[2]["estado"])
	await _foto("28-combate-assalto-furtivo.png",
		Vector3(27, 13, 1), Vector3(17.5, 0.8, -14), 17)
	# reposiciona agachado atras do chefe (sul) e atira furtivo
	_definir_modo_ref("agachado", "auditoria assalto furtivo 2")
	referencia.position = (chefe["no"] as Node3D).position \
		+ Vector3(0, 0, 5.5)
	_encarar_ref((chefe["no"] as Node3D).position)
	_pose_agachado(1.0)
	for k in 3:
		_passo_mundo(0.1)
	var chefe_antes_tiro := str(chefe["estado"])
	_ataque_arco()
	for k in 12:
		_passo_mundo(0.1)
	var vida_chefe_apos_tiro := float(chefe["vida"])
	var res_c := await _politica_luta("bandido", 700, [])
	for k in 30:
		_passo_mundo(0.1)
	cenarios["c_assalto_furtivo"] = {
		"vigia_antes": vigia_antes,
		"vigia_depois": str(vigia["estado"]),
		"chefe_apos_queda_vigia": chefe_apos_vigia,
		"bruto_apos_queda_vigia": bruto_apos_vigia,
		"chefe_antes_do_tiro": chefe_antes_tiro,
		"vida_chefe_apos_tiro_furtivo": vida_chefe_apos_tiro,
		"acampamento": acamp_estado, "passos_luta": res_c["passos"],
		"jogador": _snapshot_jogador()}

	# (d) assalto frontal: entra correndo pelo sul, vigia alerta
	# e chama chefe+bruto; luta aberta ate a tomada
	_reset_jogador()
	_reset_bandidos_combate()
	_definir_modo_ref("normal", "auditoria assalto frontal")
	referencia.position = Vector3(19, 0, -8.5)
	referencia.rotation_degrees.y = 180
	hud_banner.visible = false
	banner_t = 0.0
	_comb_log("cenario (d) assalto frontal pelo sul")
	for k in 14:
		_passo_referencia(0.1, Vector2(0, -1), true)
		_passo_mundo(0.1)
	var estados_frontal := {}
	for b in bandidos:
		estados_frontal[b["nome"]] = str(b["estado"])
	_definir_modo_ref("normal", "auditoria assalto frontal luta")
	var res_d := await _politica_luta("bandido", 800,
		["29-combate-assalto-frontal.png", Vector3(27, 14, 0),
		Vector3(19, 0.8, -16), 18.0])
	for k in 40:
		_passo_mundo(0.1)
	var bandidos_d := {}
	for b in bandidos:
		bandidos_d[b["nome"]] = {"vida": maxf(float(b["vida"]), 0.0),
			"estado": str(b["estado"])}
	cenarios["d_assalto_frontal"] = {
		"estados_apos_entrada": estados_frontal,
		"bandidos_final": bandidos_d,
		"acampamento": acamp_estado, "passos_luta": res_d["passos"],
		"jogador": _snapshot_jogador()}

	# (e) derrota do jogador: vida baixa encenada, sem atacar,
	# investidas derrubam; acorda na entrada sem perder nada
	_reset_jogador(24.0)
	_reset_alcateia_combate()
	_definir_modo_ref("normal", "auditoria derrota")
	referencia.position = Vector3(-19, 0, -14.5)
	referencia.rotation_degrees.y = 180
	_posicionar_alcateia(Vector3(-19, 0, -13), 0, "caminhada", 0.3)
	alc_estado = "alerta"
	alc_estado_t = 1.3
	alc_detectou = 1
	var antes_derrota := _snapshot_jogador()
	var derrotas_e := int(jogador["derrotas"])
	_comb_log("cenario (e) derrota encenada (vida 24, sem atacar)")
	for k in 400:
		_passo_mundo(0.1)
		if int(jogador["derrotas"]) > derrotas_e:
			break
	for k in 6:
		_passo_mundo(0.1)
	await _foto("30-combate-derrota-respawn.png",
		Vector3(7, 9, 41), Vector3(1.6, 0.9, 31.5), 12)
	cenarios["e_derrota"] = {"antes": antes_derrota,
		"depois": _snapshot_jogador(),
		"posicao_respawn": [referencia.position.x,
			referencia.position.z],
		"itens_preservados": int(jogador["flechas"])
			== int(antes_derrota["flechas"])
			and int(jogador["moedas"]) == int(antes_derrota["moedas"])
			and int(jogador["xp"]) == int(antes_derrota["xp"])}

	# (f) tomada apos vitoria: estado persiste, acampamento
	# livre p/ andar, sem hostis (bandidos fugiram em (d))
	_comb_log("cenario (f) tomada: estado " + acamp_estado)
	referencia.position = Vector3(19, 0, -10)
	referencia.rotation_degrees.y = 180
	for k in 30:
		_passo_referencia(0.1, Vector2(0, -1), false)
		_passo_mundo(0.1)
	await _foto("31-combate-acampamento-conquistado.png",
		Vector3(30, 15, -1), Vector3(19, 0.8, -17), 19)
	cenarios["f_tomada"] = {"acampamento": acamp_estado,
		"bandidos": bandidos_d,
		"jogador": _snapshot_jogador(),
		"posicao_jogador": [snappedf(referencia.position.x, 0.1),
			snappedf(referencia.position.z, 0.1)]}

	# HUD close + custo de draws do HUD de combate
	_reset_jogador(68.0)
	jogador["energia"] = 55.0
	referencia.position = Vector3(-1.5, 0, 28.5)
	referencia.rotation_degrees.y = 90
	_definir_modo_ref("normal", "captura HUD combate")
	_animar(referencia, "idle", 0.5)
	_popup_dano(referencia.position + Vector3(1.6, 0, 0), "-34",
		Color(1.0, 0.93, 0.75))
	_atualizar_hud_combate()
	await _foto("32-combate-hud.png", Vector3(6, 8, 40),
		Vector3(-0.5, 0.9, 28.5), 10)
	var draws_hud_on := await _medir()
	hud_combate.visible = false
	hud_furtivo.visible = false
	var draws_hud_off := await _medir()

	# restaura tudo p/ medicoes de setor comparaveis (sem HUD)
	combate_ativo = false
	_reset_jogador()
	_reset_alcateia_combate()
	_reset_cervos_combate()
	_reset_bandidos_combate()
	for p in projeteis:
		p["ativo"] = false
		(p["no"] as MeshInstance3D).visible = false
	for p2 in popups:
		p2["t"] = 0.0
		(p2["no"] as Label3D).visible = false
	alvo_vida_3d.visible = false
	hud_banner.visible = false
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	_animar(referencia, "idle", 0.5)
	return {
		"regras": {
			"jogador": "vida 100, energia 100 (regen 18/s apos "
				+ "0,8 s); espada 34 alcance 2,2 m arco frontal "
				+ "110 graus custo 14 cooldown 0,55 s; arco flecha "
				+ "40 alcance 22 m cone de mira 35 graus custo 12 "
				+ "cooldown 0,9 s, projetil 28 m/s com correcao "
				+ "fraca, SEM tremor/Respirar (sem base na previa, "
				+ "simplificacao documentada); esquiva Espaco "
				+ "3,2 m/0,28 s custo 20 invulneravel 0,35 s; dano "
				+ "recebido com knockback 1,15 m + invulneravel "
				+ "0,8 s; derrota sem gore acorda na entrada sul "
				+ "vida/energia cheias sem perder itens/moedas",
			"alcateia": "comum vida 100 dano 8, alfa vida 180 "
				+ "dano 14; investida alternada morde no fim do "
				+ "avanco (max 1 simultanea); ferido <30% recua "
				+ "p/ o plato e sai da fila; morte clip + some; "
				+ "alfa cai => alcateia dispersa e nao ataca mais "
				+ "nesta visita",
			"cervos": "macho 80 (2 flechas) / femea 60 / jovem "
				+ "40; atingido foge a 6,5 m/s (antes 5,2) e "
				+ "alerta o grupo na hora; morte sem gore com "
				+ "carne/couro/XP placeholder contados",
			"bandidos": "vigia 60/10 vel 3,2 alerta e chama os "
				+ "outros; chefe 130/16 vel 2,9; bruto 180/24 "
				+ "vel 2,0 telegrafo 0,6 s esquivavel; derrotados "
				+ "fogem sem gore p/ a saida sul; todos fora => "
				+ "HOSTIL->CONQUISTADO + bau 60 moedas",
			"furtivo": "primeiro golpe/tiro agachado em alvo "
				+ "desprevenido x1,5 e nenhum alerta antes do "
				+ "impacto; queda furtiva sem testemunha nao "
				+ "alerta o acampamento",
			"xp_placeholder": "treino 5 (referencia); caca "
				+ "10/14/18; lobo 25, alfa 60; bandido 30/45/55; "
				+ "sem progressao final inventada",
			"teclas": "WASD/setas mover, Shift correr, C "
				+ "agachar, X espada, Q arco, Espaco esquiva, "
				+ "F interagir, N noite, E voltar ao vilarejo",
		},
		"cenarios": cenarios,
		"hud_draw_calls": {"com_hud": draws_hud_on["draw_calls"],
			"sem_hud": draws_hud_off["draw_calls"],
			"delta": draws_hud_on["draw_calls"]
				- draws_hud_off["draw_calls"]},
		"log": combate_log,
	}



func _auditar_rochas() -> Dictionary:
	# distribuicao + coleta auditavel (dt manual, mesmas funcoes
	# do interativo tecla U). Ouro/ambar ausentes = reservados mina.
	var por_tipo := {}
	var min_trilha := 999.0
	var min_entre := 999.0
	var fora_arenas := true
	var nudge_max := 0.0
	for r in rochas:
		por_tipo[r["tipo"]] = int(por_tipo.get(r["tipo"], 0)) + 1
		var p: Vector3 = r["pos"]
		var ancora: Vector3 = r["ancora"]
		nudge_max = maxf(nudge_max,
			Vector2(p.x - ancora.x, p.z - ancora.z).length())
		min_trilha = minf(min_trilha, minf(
			_dist_trilha(Vector2(p.x, p.z)),
			_dist_ramal_mina(Vector2(p.x, p.z))))
		if p.x > -26.5 and p.x < -11.5 and p.z > -25.5 \
				and p.z < -1.5:
			fora_arenas = false
		if Vector2(p.x - ACAMP.x, p.z - ACAMP.z).length() < 9.5:
			fora_arenas = false
		for r2 in rochas:
			if int(r2["id"]) <= int(r["id"]):
				continue
			var p2: Vector3 = r2["pos"]
			min_entre = minf(min_entre,
				Vector2(p.x - p2.x, p.z - p2.z).length())
	# emissivo zero nas pecas usadas (ambar ausente)
	var emissivo_zero := true
	for peca in ["rocha_comum_a", "rocha_comum_b",
			"veio_carvao_intacto", "veio_carvao_esgotado",
			"veio_cobre_intacto", "veio_cobre_esgotado",
			"veio_ferro_intacto", "veio_ferro_esgotado"]:
		for malha in _malhas_de(peca):
			for si in (malha as Mesh).get_surface_count():
				var mat := (malha as Mesh) \
					.surface_get_material(si) as BaseMaterial3D
				if mat and mat.emission_enabled:
					emissivo_zero = false
	# capturas de distribuicao (dia)
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	referencia.position = Vector3(-3.4, 0, 14.6)
	referencia.rotation_degrees.y = 230
	_ref_clip("idle", 1.0)
	await _foto("33-rochas-bifurcacao.png",
		Vector3(7, 13, 27), Vector3(-3.5, 0.6, 13), 17)
	await _foto("34-rochas-ferro-covil.png",
		Vector3(-13, 13, 13), Vector3(-23.5, 0.6, -1), 17)
	# coleta demonstrável no cobre do terraço leste
	combate_ativo = true
	hud_combate.visible = true
	hud_furtivo.visible = false
	_reset_jogador()
	for recurso in ["pedra", "carvao", "cobre", "ferro"]:
		jogador[recurso] = 0
	_atualizar_hud_combate()
	var alvo: Dictionary = rochas[8]  # cobre terraço leste
	var ap: Vector3 = alvo["pos"]
	referencia.position = ap + Vector3(1.7, 0, 1.7)
	_encarar_ref(ap)
	await _foto("35-rochas-coleta-intacto.png",
		ap + Vector3(8.5, 9, 11), ap + Vector3(0, 0.6, 0), 12)
	var coleta := {}
	for tipo in ["comum", "carvao", "cobre", "ferro"]:
		var no: Dictionary = {}
		for r in rochas:
			if str(r["tipo"]) == tipo \
					and str(r["estado"]) == "intacto":
				no = r
				break
		var np: Vector3 = no["pos"]
		referencia.position = np + Vector3(1.7, 0, 1.7)
		_encarar_ref(np)
		var recurso: String = ROCHA_DEF[tipo]["recurso"]
		var antes := int(jogador[recurso])
		var golpes_dados := 0
		while str(no["estado"]) == "intacto" and golpes_dados < 12:
			jogador["picareta_cd"] = 0.0
			jogador["energia"] = 100.0
			if _golpe_picareta():
				golpes_dados += 1
			else:
				break
		coleta[tipo] = {
			"local": no["local"], "golpes": golpes_dados,
			"golpes_esperados": int(ROCHA_DEF[tipo]["golpes"]),
			"recurso": recurso,
			"recurso_ganho": int(jogador[recurso]) - antes,
			"estado_apos": no["estado"],
			"respawn_s": ROCHA_RESPAWN_S}
		if tipo == "cobre":
			await _foto("36-rochas-coleta-esgotado.png",
				np + Vector3(8.5, 9, 11),
				np + Vector3(0, 0.6, 0), 12)
			await _foto("38-rochas-hud-coleta.png",
				np + Vector3(6.5, 7, 8.5),
				np + Vector3(0, 0.6, 0), 10)
		# respawn demonstrável: avanca o relogio placeholder
		_rochas_passo(ROCHA_RESPAWN_S + 1.0)
		coleta[tipo]["estado_apos_respawn"] = no["estado"]
		coleta[tipo]["golpes_apos_respawn"] = int(no["golpes"])
	# noite: rochas sem emissivo (comum da entrada)
	hud_combate.visible = false
	hud_banner.visible = false
	for pop in popups:
		pop["t"] = 0.0
		(pop["no"] as Label3D).visible = false
	alvo_vida_3d.visible = false
	_noite(true)
	var cobre_noite: Vector3 = rochas[0]["pos"]
	await _foto("37-rochas-noite-sem-emissivo.png",
		cobre_noite + Vector3(9, 10, 12),
		cobre_noite + Vector3(0, 0.6, 0), 14)
	# restaura estado p/ medidas de setor/panoramica seguintes
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	hud_combate.visible = false
	hud_banner.visible = false
	banner_t = 0.0
	for pop in popups:
		pop["t"] = 0.0
		(pop["no"] as Label3D).visible = false
	alvo_vida_3d.visible = false
	combate_ativo = false
	referencia.position = Vector3(1.6, 0, 31.5)
	referencia.rotation_degrees.y = 195
	_ref_clip("idle", 1.0)
	var nos := []
	for r in rochas:
		var p: Vector3 = r["pos"]
		nos.append({"tipo": r["tipo"], "peca": r["peca"],
			"local": r["local"],
			"pos": [snappedf(p.x, 0.01), snappedf(p.y, 0.01),
				snappedf(p.z, 0.01)],
			"rot": r["rot"], "escala": r["esc"],
			"setor": int(r["setor"]), "estado": r["estado"]})
	return {
		"distribuicao": {
			"total": rochas.size(), "por_tipo": por_tipo,
			"ouro_ambar": "ausentes na floresta (reservados dentro da "
				+ "mina, alem do plano escuro do portal)",
			"dist_min_trilha_m": snappedf(min_trilha, 0.01),
			"dist_min_entre_nos_m": snappedf(min_entre, 0.01),
			"fora_arenas_acampamento": fora_arenas,
			"desvio_max_ancora_m": snappedf(nudge_max, 0.01),
			"nos": nos},
		"coleta": coleta,
		"regras": "tecla U (picareta placeholder), alcance %.1f m, "
			% ROCHA_ALCANCE
			+ "custo 6 energia/golpe, cooldown 0,55 s, golpes "
			+ "comum 3/carvao 4/cobre 5/ferro 6, +1 recurso/golpe "
			+ "placeholder, respawn %.0f s placeholder, sem "
			% ROCHA_RESPAWN_S
			+ "objetivo/economia final; comum esgotado usa o "
			+ "esgotado generico do carvao (kit sem comum esgotado)",
		"emissivo_zero_pecas_usadas": emissivo_zero,
		"desenhos_fundidos_intacto": rochas_desenhos,
		"log": rochas_log,
	}


func _dist_ponto_ret(p: Vector2, x0: float, x1: float,
		z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz := maxf(maxf(z0 - p.y, p.y - z1), 0.0)
	return Vector2(dx, dz).length()


func _dist_ret_ret(ax0: float, ax1: float, az0: float, az1: float,
		bx0: float, bx1: float, bz0: float, bz1: float) -> float:
	var dx := maxf(maxf(ax0 - bx1, bx0 - ax1), 0.0)
	var dz := maxf(maxf(az0 - bz1, bz0 - az1), 0.0)
	return Vector2(dx, dz).length()


func _auditar_mina() -> Dictionary:
	# folgas medidas (geometria, nao eyeball): paliçada r8,2 em
	# (19,-18) e arena do covil x-26..-12/z-25..-11 contra entrada
	# do portal (0,-28), canto do portal (4,-28) e macico
	# (corpo x-8..8/z-36..-30 + frente x-6..8/z-30..-28)
	var acamp_c := Vector2(ACAMP.x, ACAMP.z)
	var folga_acamp_portal := acamp_c.distance_to(
		Vector2(0, -28)) - 8.2
	var folga_acamp_canto := acamp_c.distance_to(
		Vector2(4, -28)) - 8.2
	var folga_acamp_macico := minf(
		_dist_ponto_ret(acamp_c, -8, 8, -36, -30),
		_dist_ponto_ret(acamp_c, -6, 8, -30, -28)) - 8.2
	var folga_covil_portal := _dist_ponto_ret(Vector2(0, -28),
		-26, -12, -25, -11)
	var folga_covil_macico := minf(
		_dist_ret_ret(-26, -12, -25, -11, -8, 8, -36, -30),
		_dist_ret_ret(-26, -12, -25, -11, -6, 8, -30, -28))
	# emissivo: GLB sem emissivo fora lanterna/tocha; na cena so o
	# grupo nucleo emite (textura emissiva preta fora do nucleo)
	var glb_sem_emissivo := true
	for peca in ["encosta_baixa", "encosta_alta", "canto_externo",
			"portal_mina", "planalto_topo", "trilho_trecho",
			"trilho_ponta", "contraforte_encosta", "vagonete_mina",
			"caixotes_minerio", "barris_minerio", "placa_mina_torta",
			"escoras_viga_caida"]:
		for malha in _malhas_de(peca):
			for si in (malha as Mesh).get_surface_count():
				var mat := (malha as Mesh) \
					.surface_get_material(si) as BaseMaterial3D
				if mat and mat.emission_enabled:
					glb_sem_emissivo = false
	var glb_nucleo_emissivo := true
	for peca in ["lanterna_poste", "tocha_parede"]:
		for malha in _malhas_de(peca):
			for si in (malha as Mesh).get_surface_count():
				var mat := (malha as Mesh) \
					.surface_get_material(si) as BaseMaterial3D
				if not mat or not mat.emission_enabled:
					glb_nucleo_emissivo = false
	var pecas := {}
	for peca in ["encosta_baixa", "encosta_alta", "canto_externo",
			"canto_interno", "portal_mina", "planalto_topo",
			"trilho_trecho", "trilho_ponta", "lanterna_poste",
			"tocha_parede", "contraforte_encosta", "vagonete_mina",
			"caixotes_minerio", "barris_minerio", "placa_mina_torta",
			"escoras_viga_caida"]:
		pecas[peca] = int(contagem.get(peca, 0))
	var veios_base := []
	for r in rochas:
		if "mina" in str(r["local"]):
			var rp: Vector3 = r["pos"]
			veios_base.append({"tipo": r["tipo"],
				"local": r["local"],
				"pos": [snappedf(rp.x, 0.01),
					snappedf(rp.z, 0.01)]})
	# capturas 39-44 (dia, acesso, ramal, topo/veios, noite)
	var alc_salvo := []
	for w in alcateia:
		alc_salvo.append([(w["no"] as Node3D).position,
			(w["no"] as Node3D).rotation_degrees])
	var ref_salvo := [referencia.position,
		referencia.rotation_degrees]
	hud_combate.visible = false
	hud_furtivo.visible = false
	hud_banner.visible = false
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	referencia.position = Vector3(-2.2, 0, -23.4)
	referencia.rotation_degrees.y = 172
	_ref_clip("idle", 0.6)
	await _foto("39-mina-entrada-dia.png", Vector3(8, 11, -10),
		Vector3(0, 1.2, -27.8), 17)
	await _foto("40-mina-perfil-entrada.png", Vector3(3, 4.5, -8),
		Vector3(0, 1.9, -28.5), 15)
	referencia.position = Vector3(10.5, 0, -24.5)
	referencia.rotation_degrees.y = 262
	_ref_clip("caminhada", 0.4)
	await _foto("41-mina-acesso-acampamento.png",
		Vector3(26, 24, -2), Vector3(8, 0, -22), 32)
	referencia.position = Vector3(0.5, 0, -14)
	referencia.rotation_degrees.y = 176
	await _foto("43-mina-ramal-bifurcacao.png", Vector3(11, 14, 2),
		Vector3(-0.5, 0.8, -15), 25)
	referencia.position = Vector3(-5.3, 0, -23.6)
	referencia.rotation_degrees.y = 215
	_ref_clip("idle", 0.6)
	await _foto("44-mina-topo-veios.png", Vector3(-13, 14, -13),
		Vector3(-3, 1.2, -28), 18)
	_entardecer()
	await _foto("46-mina-entardecer-entrada.png",
		Vector3(8, 11, -10), Vector3(0, 1.2, -27.8), 17)
	_noite(true)
	_posicionar_alcateia(Vector3(-19, 0, -15), 0, "idle", 0.6)
	alcateia[0]["no"].position = Vector3(-21, 1, -22)
	referencia.position = Vector3(-2.0, 0, -24.4)
	referencia.rotation_degrees.y = 186
	await _foto("42-mina-noite-entrada.png", Vector3(8, 10, -11),
		Vector3(0, 1.4, -27.8), 16)
	# restaura estado p/ medidas de setor seguintes
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	referencia.position = ref_salvo[0]
	referencia.rotation_degrees = ref_salvo[1]
	_ref_clip("idle", 0.5)
	for i in alcateia.size():
		(alcateia[i]["no"] as Node3D).position = alc_salvo[i][0]
		(alcateia[i]["no"] as Node3D).rotation_degrees = \
			alc_salvo[i][1]
	# folgas dos props/contraforte (itens 1-2): cantos girados
	# das caixas contra palicada (circulo r8,2) e arena do covil
	var props_mina := [
		["contraforte_encosta", Vector2(5.4, -27.65), 1.85, 2.1, -14.0],
		["vagonete_mina", Vector2(0.35, -25.15), 1.5, 2.9, -8.0],
		["caixotes_minerio", Vector2(5.0, -24.7), 1.9, 1.6, -16.0],
		["barris_minerio", Vector2(-4.65, -23.95), 2.0, 2.1, 14.0],
		["placa_mina_torta", Vector2(3.7, -22.9), 1.7, 0.8, 14.0],
		["escoras_viga_caida", Vector2(-4.5, -27.15), 2.3, 2.4, 28.0]]
	var folga_props_acamp := 999.0
	var folga_props_covil := 999.0
	var folga_props_detalhe := {}
	for pr in props_mina:
		var centro: Vector2 = pr[1]
		var b := Basis(Vector3.UP, deg_to_rad(float(pr[4])))
		var fa := 999.0
		var fc := 999.0
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				var local := Vector3(sx * float(pr[2]), 0,
					sz * float(pr[3]))
				var mundo: Vector3 = b * local
				var canto := centro + Vector2(mundo.x, mundo.z)
				fa = minf(fa, canto.distance_to(acamp_c) - 8.2)
				fc = minf(fc, _dist_ponto_ret(canto,
					-26, -12, -25, -11))
		folga_props_detalhe[pr[0]] = {
			"acampamento_m": snappedf(fa, 0.01),
			"covil_m": snappedf(fc, 0.01)}
		folga_props_acamp = minf(folga_props_acamp, fa)
		folga_props_covil = minf(folga_props_covil, fc)
	var bfs_rotas: Dictionary = relatorio.get("bfs", {}).get(
		"rotas", {})
	return {
		"posicao": {"portal_origem": [0, -29],
			"frente_portal_z": -28, "vao_livre_m": [6.0, 2.99],
			"macico_x": [-8, 8], "macico_z": [-36, -28],
			"entalhe_oeste": "frente x-8..-6/z-30..-28 aberta "
				+ "(arvore grande): canto cheio daria folga "
				+ "covil 5,0 m < 6,0 exigidos",
			"trilho_trechos_z": [-26, -28, -30],
			"trilho_ponta_z": -24,
			"lanternas_x": [-3.6, 3.6], "lanternas_z": -26.9,
			"ramal": "bifurcacao (0,8) -> (0,-26.4), largura "
				+ "3,0 m, fita fundida as trilhas (0 draws)"},
		"folgas_m": {
			"palicada_acampamento_ate_entrada_portal":
				snappedf(folga_acamp_portal, 0.01),
			"palicada_acampamento_ate_canto_portal":
				snappedf(folga_acamp_canto, 0.01),
			"palicada_acampamento_ate_macico":
				snappedf(folga_acamp_macico, 0.01),
			"arena_covil_ate_entrada_portal":
				snappedf(folga_covil_portal, 0.01),
			"arena_covil_ate_macico":
				snappedf(folga_covil_macico, 0.01),
			"minimo_exigido": 6.0},
		"pecas_instancias": pecas,
		"instancias_total": mina_instancias.size(),
		"tris_instancias": mina_tris,
		"desenhos_fundidos": mina_desenhos,
		"fusao": "setor1 sem-emissivo sombra ON + setor1 nucleo "
			+ "emissivo sombra OFF = 2 draws (+1 passe de sombra); "
			+ "compensacao: copas fundidas no grupo "
			+ "sombra_floresta do setor (-1 malha/-1 sombra "
			+ "por setor, tom noturno x1,12 do grupo)",
		"omni_lanternas": mina_luzes.size(),
		"emissivo": {
			"glb_sem_emissivo_fora_lanterna_tocha":
				glb_sem_emissivo,
			"glb_nucleo_lanterna_tocha_emissivo":
				glb_nucleo_emissivo,
			"cena_grupo_sem_emissivo_ligado":
				mina_mat_sem_emissivo.emission_enabled,
			"cena_grupo_nucleo_ligado":
				mina_mat_emissivo.emission_enabled,
			"cena_nucleo_energia":
				mina_mat_emissivo.emission_energy_multiplier,
			"nota": "textura emissiva do kit preta fora do "
				+ "nucleo (0 px vazando medido no kit); tochas "
				+ "internas sem omni (max 2 lanternas)"},
		"limpeza_corredor": mina_removidos,
		"arvores_entorno": "3 no planalto + 1 grande no entalhe "
			+ "+ arbusto no terraco leste (copas fundidas setor1, "
			+ "0 draws novos)",
		"veios_base": veios_base,
		"ouro_ambar": "ausentes (reservados dentro da mina)",
		"rota_nova_bfs": {
			"entrada_mina": bfs_rotas.get("entrada_mina", {}),
			"portal_mina": bfs_rotas.get("portal_mina", {})},
		"draws_antes": {"panoramica": 253, "pior_setor": 152,
			"fonte": "relatorio anterior (antes-mina/)"},
		"itens_1_2": {
			"silhueta": "ombro oeste baixo 2,52 m c/ terraco x "
				+ "ombro leste ALTO 3,97 m; contraforte diagonal "
				+ "3,35 m girado -14 graus no ombro leste; planalto "
				+ "em degraus frente 3,30-3,70 / fundo 3,34-3,85 "
				+ "+ 2 mesas empilhadas (pico ~4,35 m); 6 arvores "
				+ "do topo esc 0,80-1,18 (antes 3x 0,60-0,72) + "
				+ "entalhe 1,55",
			"historia": "vagonete carregado descarrilado no "
				+ "trilho (passagem oeste livre), caixotes leste, "
				+ "barris oeste, placa torta no ramal, escoras/"
				+ "viga caida no ombro oeste; modulos novos do kit "
				+ "(.bbmodel+.glb) fundidos na mina, 0 draws novos; "
				+ "minerio comum, ouro/ambar reservados dentro",
			"folgas_props_m": folga_props_detalhe,
			"folga_min_props_acampamento_m":
				snappedf(folga_props_acamp, 0.01),
			"folga_min_props_covil_m":
				snappedf(folga_props_covil, 0.01),
			"draws_antes_itens123": {"panoramica": 238,
				"panoramica_primitivas": 246582,
				"pior_setor": 138, "pior_primitivas": 152664,
				"fonte": "capturas/antes-itens123-mina-luz/"}},
	}

func _capturas_e_auditoria() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	relatorio["mapa"] = {"tamanho_m": [72, 72],
		"covil_centro": [-19, -18], "covil_arena_m": [14, 14],
		"covil_corredor_m": [6, 8], "portal_covil": [-19, -4],
		"acampamento_centro": [19, -18], "palicada_raio_m": 8.2,
		"entrada_acampamento": [19, -9.8], "entrada_sul": [0, 35.2],
		"mina_portal_frente": [0, -28], "mina_macico_x": [-8, 8],
		"mina_macico_z": [-36, -28],
		"bifurcacao": [0, 8]}
	relatorio["contagens"] = _contagens()
	relatorio["bfs"] = _auditar_bfs()
	relatorio["raycast"] = _auditar_raycast()
	relatorio["fog_gameplay_m"] = {"dia": [32, 86],
		"entardecer": [28, 76], "noite": [20, 50],
		"panoramica_previa": "afastada p/ ler o mapa inteiro"}
	relatorio["refinamento"] = {
		"tons_copa": tons_copa,
		"margem_trilha_instancias": margem_trilha,
		"sombra": {"modo": "ortogonal dimensionada pela camera",
			"gameplay_26m_max_m": 49.4, "panoramica_max_m": 62,
			"bias": 0.08, "normal_bias": 1.2, "blur": 1.4,
			"opacidade": 0.92},
		"emissivos": {"fogo_energia": 0.72,
			"olhos_lobo_noite_energia": 2.3,
			"glow_limiar_hdr": 0.92},
		"borda": "bloco unico pedra/terra escura + labio + AO topo",
	}
	relatorio["polimento_final"] = {
		"borda": "malha propria 1 draw, gradiente vertical uniforme "
			+ "nas 4 faces (sem UV/textura/darkening por face), "
			+ "disable_receive_shadows, labio sem "
			+ "sobreposicao nos cantos, AO topo recortado nos cantos",
		"trilhas": "5 fitas fundidas em 1 malha/1 draw (compensa borda)",
		"ao_contato": ao_contagem,
		"ao_alfa": {"arvores": 0.36, "palicada": 0.44,
			"muralha": 0.42},
		"grupos_copa_3": grupos_copa,
		"grupos_copa_altura": [0.93, 1.0, 1.09],
		"emissivo_exclusivo": "fogueira/tochas/braseiros (0,72) + "
			+ "olhos do lobo (2,3 noite); demais materiais da cena "
			+ "com emissao desligada (bau/campones/rochas/tronco/"
			+ "copas/bandidos), GLB copiados intactos",
	}
	relatorio["auditoria_texturas"] = {
		"trechos": "20 closes aud-* (--auditoria-texturas): entrada/"
			+ "trilha/bifurcacao/clareiras/ramos/covil/acampamento/"
			+ "bordas dia, entardecer e noite",
		"corrigido": "pedra_musgo/soleira contidas por cor de "
			+ "instancia (tile pedra clara estourava p/ branco); "
			+ "fitas de trilha com y escalonado 4 mm (z-fighting "
			+ "nas juncoes); piso do covil/tendas/fogueira/"
			+ "estandarte/tufos/arbustos contidos; mipmap bias "
			+ "-0,5 chao/trilha/decal/fundidos (halo de mip)",
		"medido": "39 GLB: UV dentro do atlas, 0 tris sem UV, "
			+ "Nearest 9728, alpha albedo binario, 0 px preto puro "
			+ "no albedo (preto so no fundo do atlas emissivo), "
			+ "emissivo exclusivo fogo/olhos como antes",
	}
	relatorio["rota_lobo"] = []
	for p in ROTA_LOBO:
		relatorio["rota_lobo"].append([p.x, p.y, p.z])

	# panoramica dia (lobo na clareira do covil, caminhada)
	_noite(false, true)
	_posicionar_alcateia(Vector3(-18, 0, -7), 195, "caminhada", 0.4)
	await _foto("01-panoramica-dia.png", Vector3(58, 62, 78),
		Vector3(0, 0, -2), 82)
	relatorio["panoramica_dia"] = await _medir()
	# panoramica noite
	_noite(true, true)
	_posicionar_alcateia(Vector3(-19, 0, -16), 0, "idle", 0.6)
	alcateia[0]["no"].position = Vector3(-21, 1, -22)
	await _foto("02-panoramica-noite.png", Vector3(58, 62, 78),
		Vector3(0, 0, -2), 82)
	relatorio["panoramica_noite"] = await _medir()
	# panoramica entardecer (item 3: sombras longas, fog quente;
	# fog de gameplay 26/72 afasta p/ ler o mapa, como dia/noite)
	_entardecer()
	ambiente.environment.fog_depth_begin = 120.0
	ambiente.environment.fog_depth_end = 230.0
	await _foto("45-panoramica-entardecer.png", Vector3(58, 62, 78),
		Vector3(0, 0, -2), 82)
	relatorio["panoramica_entardecer"] = await _medir()
	# entrada/trilha dia (gameplay)
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	_posicionar_alcateia(Vector3(-18, 0, -7), 195, "caminhada", 0.4)
	await _foto("03-entrada-trilha-dia.png", Vector3(14, 15, 50),
		Vector3(0, 0.8, 31), 24)
	relatorio["setor_entrada_sul"] = await _medir()
	# bifurcacao
	await _foto("04-bifurcacao.png", Vector3(13, 15, 25),
		Vector3(0, 0.8, 8), 22)
	# covil do lobo dia (lobo na arena, preparo de investida)
	_posicionar_alcateia(Vector3(-19, 0, -15.5), 0, "idle", 0.5)
	_alc_clip(0, "ataque", 0.35)
	await _foto("05-covil-lobo-dia.png", Vector3(-4, 16, 2),
		Vector3(-19, 0.8, -16), 25)
	relatorio["setor_covil"] = await _medir()
	# acampamento dia
	await _foto("06-acampamento-bandidos-dia.png", Vector3(34, 16, 1),
		Vector3(19, 0.8, -17), 24)
	relatorio["setor_acampamento"] = await _medir()
	# noite: olhos ambar do lobo na clareira do portal (visivel,
	# sem copa na frente) + tochas/braseiros ao fundo, fog suave
	_noite(true)
	_posicionar_alcateia(Vector3(-19, 0, -15), 0, "idle", 0.6)
	alcateia[0]["no"].position = Vector3(-21, 1, -22)
	alcateia[0]["no"].rotation_degrees.y = 18
	await _foto("07-noite-covil-olhos-lobo.png", Vector3(-11, 14, 0),
		Vector3(-19, 0.9, -16), 19)
	# noite: fogueira + bandidos
	await _foto("08-noite-fogueira-bandidos.png", Vector3(30, 15, -1),
		Vector3(18.4, 0.9, -17.4), 19)
	# entardecer na trilha (fundo laranja/roxo)
	_entardecer()
	_posicionar_alcateia(Vector3(-16, 0, -2), 150, "caminhada", 0.2)
	await _foto("09-entardecer-trilha.png", Vector3(13, 13, 30),
		Vector3(-4, 0.8, 9), 27)
	_noite(false)
	sol.rotation_degrees = Vector3(-50, -35, 0)
	# close da borda lateral do diorama (canto SE: faces sul+leste,
	# labio, AO de topo) p/ auditar seams/manchas antes/depois
	await _foto("10-borda-diorama-close.png", Vector3(46, 15, 46),
		Vector3(30, -0.6, 30), 17)
	relatorio["alcateia"] = await _auditar_alcateia()
	relatorio["cervos"] = await _auditar_cervos()
	_cervos_reset()
	relatorio["furtivo"] = await _auditar_furtivo()
	_cervos_reset()
	relatorio["combate"] = await _auditar_combate()
	_cervos_reset()
	relatorio["rochas"] = await _auditar_rochas()
	_cervos_reset()
	relatorio["mina"] = await _auditar_mina()
	_cervos_reset()
	_sombra_para_camera(26)
	# setores 3x3: draw calls/primitivas com camera de gameplay
	var setores_medidos := {}
	var pior := {"setor": -1, "draw_calls": 0, "primitivas": 0}
	for sz in 3:
		for sx in 3:
			var centro := Vector3(-24 + sx * 24, 0, -24 + sz * 24)
			cam.size = 26
			cam.position = centro + Vector3(15, 16, 19)
			cam.look_at(centro + Vector3(0, 0.8, 0), Vector3.UP)
			var medida := await _medir()
			var chave := str(sx + 3 * sz)
			setores_medidos[chave] = medida
			if medida["draw_calls"] > pior["draw_calls"]:
				pior = {"setor": sx + 3 * sz,
					"draw_calls": medida["draw_calls"],
					"primitivas": medida["primitivas"]}
	relatorio["setores_camera_gameplay"] = setores_medidos
	relatorio["pior_setor"] = pior
	relatorio["luz_dramatica"] = {
		"feixes": str(feixes_luz) + " feixes entre copas (pares "
			+ "de quads cruzados inclinados, alfa desvanecendo) "
			+ "fundidos na superficie transparente existente = "
			+ "0 draws, sem volumetria; material modulado por "
			+ "periodo (dia quente, entardecer laranja, noite "
			+ "azul fraco de luar)",
		"dia": "sol 1,12 quente, ambiente 0,34, fog 32/86 m",
		"entardecer": "sol baixo -19/-72 graus (sombras longas) "
			+ "1,0 laranja, fog 28/76 m scatter 0,45",
		"noite": "azul profunda bg 0,012/0,02/0,055, ambiente "
			+ "0,26 azul, fog 20/50 m, luar NE 0,14 + rim 0,62",
		"emissivos": "fogueira em 0,62/0,82/0,95 e omni "
			+ "1,0/1,6/2,15; lanternas mina em 0,75/0,95/1,15 e "
			+ "omni 0,22/0,8/1,25 alcance ate 7,5 m (guia ate a "
			+ "mina); tochas ruina omni 0,45/0,85/0,92; olhos "
			+ "ambar x0,38/x0,8/x1,0 da base (alfa 3,0 = foco "
			+ "noturno); glow 0,16/0,24/0,30 limiar 0,92; "
			+ "emissivo isolado nos tiles, 0 px novo vazando",
		"panoramica_entardecer": relatorio.get(
			"panoramica_entardecer", {})}
	relatorio["mina"]["draws_depois"] = {
		"panoramica": relatorio["panoramica_dia"]["draw_calls"],
		"panoramica_primitivas":
			relatorio["panoramica_dia"]["primitivas"],
		"pior_setor": pior["draw_calls"],
		"pior_setor_id": pior["setor"],
		"setor1_mina": setores_medidos["1"]["draw_calls"],
		"setor4_ramal": setores_medidos["4"]["draw_calls"]}
	relatorio["tempos_vm_ms"] = {}


# -------------------------------------------------- integracao Fase 1
var _periodo_atual := ""


func _dano_equipado() -> float:
	# Dano do item do kit equipado (valores do base); sem kit,
	# espada de treino 34. Arco equipado bate como espada curta
	# no corpo a corpo (tiro e o botao Arco, flecha 40).
	return float(DANO_ITEM.get(_ez().item_equipado, 34.0))


func _sincronizar_estado_zona() -> void:
	if jogador.is_empty():
		return
	_ez().vida = clampf(float(jogador["vida"]), 1.0, 100.0)
	_ez().energia = clampf(float(jogador["energia"]), 0.0, 100.0)
	_ez().moedas = maxi(0, int(jogador["moedas"]))
	_ez().ciclo_hora = ciclo_hora
	_ez().ciclo_dia = ciclo_dia
	var inv: Dictionary = _ez().inventario
	inv["pedra_comum"] = int(jogador.get("pedra", 0))
	inv["carvao"] = int(jogador.get("carvao", 0))
	inv["cobre"] = int(jogador.get("cobre", 0))
	inv["ferro"] = int(jogador.get("ferro", 0))
	inv["carne_cervo"] = int(jogador.get("carne", 0))
	inv["couro"] = int(jogador.get("couro", 0))
	# Flechas: consome primeiro as do kit, depois as de treino.
	var total_flechas := maxi(0, int(jogador.get("flechas", 0)))
	var do_kit := mini(int(inv.get("kit_flecha", 0)), total_flechas)
	inv["kit_flecha"] = do_kit
	inv["flechas_treino"] = total_flechas - do_kit
	_ez().inventario = inv
	_ez().sincronizado = true


func _aplicar_estado_persistente() -> void:
	# Rochas esgotadas renascem no dia seguinte; acampamento e
	# alcateia idem (bandidos/lobos voltam no dia seguinte a
	# tomada/dispersao — sem objetivo, mundo vivo).
	var esgotadas: Dictionary = \
		_ez().floresta_estado.get("rochas_esgotadas", {})
	var mudou := false
	for chave in esgotadas.keys():
		if ciclo_dia > int(esgotadas[chave]):
			esgotadas.erase(chave)
			mudou = true
	for r in rochas:
		var esgotado := esgotadas.has(str(int(r["id"])))
		if esgotado and str(r["estado"]) != "esgotado":
			r["estado"] = "esgotado"
			r["golpes"] = 0
			r["respawn_t"] = 86400.0  # renasce por dia, nao timer
			_reconstruir_rochas(int(r["setor"]), "intacto")
			_reconstruir_rochas(int(r["setor"]), "esgotado")
		elif not esgotado and str(r["estado"]) == "esgotado" \
				and float(r.get("respawn_t", 0.0)) > 3600.0:
			r["estado"] = "intacto"
			r["golpes"] = int(ROCHA_DEF[r["tipo"]]["golpes"])
			_reconstruir_rochas(int(r["setor"]), "intacto")
			_reconstruir_rochas(int(r["setor"]), "esgotado")
	if mudou:
		_ez().floresta_estado["rochas_esgotadas"] = esgotadas


func _fator_noite() -> float:
	var h := fmod(ciclo_hora, 24.0)
	if h >= 18.6 or h < 5.8:
		return 1.0
	if h >= 17.8:
		return smoothstep(17.8, 18.6, h)
	if h < 6.6:
		return 1.0 - smoothstep(5.8, 6.6, h)
	return 0.0


func _aplicar_hora_visual() -> void:
	# Periodo discreto p/ luzes praticas da previa + skybox do
	# vilarejo interpolado continuo (mesma paleta do ciclo).
	var h := fmod(ciclo_hora, 24.0)
	var periodo := "dia"
	if h >= 18.6 or h < 5.8:
		periodo = "noite"
	elif h >= 17.3 and h < 18.6:
		periodo = "entardecer"
	if periodo != _periodo_atual:
		_periodo_atual = periodo
		if periodo == "noite":
			_noite(true)
		elif periodo == "entardecer":
			_entardecer()
		else:
			_noite(false)
	noite = periodo == "noite"
	if _ceu_mat == null or ambiente == null:
		return
	var f := _fator_noite()
	var quente := 0.0
	if h >= 17.3 and h < 18.8:
		quente = sin(PI * clampf((h - 17.3) / 1.5, 0.0, 1.0))
	elif h >= 5.5 and h < 7.0:
		quente = sin(PI * clampf((h - 5.5) / 1.5, 0.0, 1.0))
	var topo := Color(0.30, 0.55, 0.85).lerp(
		Color(0.03, 0.07, 0.18), f).lerp(
		Color(0.42, 0.36, 0.62), quente * 0.45)
	var horizonte := Color(0.78, 0.88, 0.94).lerp(
		Color(0.10, 0.18, 0.32), f).lerp(
		Color(0.98, 0.58, 0.34), quente * 0.65)
	var tam := get_viewport().get_visible_rect().size
	if tam.x >= 1.0 and tam.y >= 1.0:
		_ceu_mat.set_shader_parameter("inv_resolucao",
			Vector2(1.0 / tam.x, 1.0 / tam.y))
		_ceu_mat.set_shader_parameter("aspeto", tam.x / tam.y)
	_ceu_mat.set_shader_parameter("cor_topo", topo)
	_ceu_mat.set_shader_parameter("cor_meio",
		topo.lerp(horizonte, 0.55))
	_ceu_mat.set_shader_parameter("cor_horizonte", horizonte)
	_ceu_mat.set_shader_parameter("cor_chao",
		Color(0.70, 0.80, 0.82).lerp(Color(0.08, 0.14, 0.24), f))
	_ceu_mat.set_shader_parameter("cor_nevoa",
		ambiente.environment.fog_light_color)
	_ceu_mat.set_shader_parameter("cor_sol",
		Color(1.0, 0.86, 0.56).lerp(Color(1.0, 0.50, 0.24), quente))
	_ceu_mat.set_shader_parameter("fator_noite", f)
	_ceu_mat.set_shader_parameter("fator_quente", quente)
	_ceu_mat.set_shader_parameter("nublado", 0.0)
	_ceu_mat.set_shader_parameter("cobertura_nuvem",
		lerpf(0.48, 0.22, f))
	var t_sol := clampf((h - 6.0) / 12.0, 0.0, 1.0)
	_ceu_mat.set_shader_parameter("pos_sol", Vector2(
		lerpf(0.21, 0.12, t_sol), 0.09 + t_sol * t_sol * 0.15))
	_ceu_mat.set_shader_parameter("sol_visivel",
		clampf(1.0 - f * 1.7, 0.0, 1.0)
		* clampf((18.9 - h) / 0.9, 0.0, 1.0))
	var t_lua := clampf((h - 18.0) / 12.0, 0.0, 1.0)
	_ceu_mat.set_shader_parameter("pos_lua", Vector2(
		lerpf(0.74, 0.88, t_lua),
		0.17 - sin(t_lua * PI) * 0.07))
	_ceu_mat.set_shader_parameter("lua_visivel",
		smoothstep(0.15, 0.65, f))
	_ceu_mat.set_shader_parameter("tempo",
		fmod(Time.get_ticks_msec() / 1000.0, 3600.0))
	Visuais.aplicar_grading(ambiente.environment, "floresta",
		ciclo_hora)
	if visuais != null:
		visuais.atualizar_hora(ciclo_hora)


func _botao_real(texto: String, icone_nome: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.icon = IconesHud.icone(icone_nome)
	_hud_real.add_child(b)
	return b


func _criar_hud_real() -> void:
	# HUD enxuto profissional (2026-12-30): placa segmentada,
	# menu unico (mochila/config), moedas/relogio transitorios,
	# primaria + 2 secundarias contextuais, joystick menor
	# semitransparente. Sem painel de texto/dicas de teclado.
	_hud_real = CanvasLayer.new()
	_hud_real.layer = 12
	_hud_real.visible = false
	add_child(_hud_real)
	hud_enxuto = HudEnxuto.new()
	hud_enxuto.name = "HudEnxuto"
	_hud_real.add_child(hud_enxuto)
	hud_enxuto.setup("Floresta")
	banner_zona = BannerZona.new()
	banner_zona.name = "BannerZona"
	_hud_real.add_child(banner_zona)
	hud_enxuto.criar_joystick()
	hud_enxuto.menu_mochila.connect(_abrir_mochila_hud)
	hud_enxuto.menu_config.connect(func() -> void:
		hud_enxuto.abrir_config())
	hud_enxuto.item_tocado.connect(_item_hud_tocado)
	hud_enxuto.vestuario_tocado.connect(_vestuario_hud_tocado)
	_b_atacar = _botao_real("Atacar", "atacar")
	_b_atacar.pressed.connect(_ataque_espada)
	_b_esquiva = _botao_real("Esquiva", "esquiva")
	_b_esquiva.pressed.connect(func() -> void:
		_esquiva(Vector2(sin(deg_to_rad(
			referencia.rotation_degrees.y)),
			cos(deg_to_rad(referencia.rotation_degrees.y)))))
	_b_arco = _botao_real("Arco", "arco")
	_b_arco.pressed.connect(_ataque_arco)
	_b_picareta = _botao_real("Coletar", "coletar")
	_b_picareta.pressed.connect(_golpe_picareta)
	_b_bloquear = _botao_real("Bloquear", "escudo_botao")
	_b_bloquear.button_down.connect(func() -> void:
		_bloqueando = true)
	_b_bloquear.button_up.connect(func() -> void:
		_bloqueando = false)
	_b_tosquiar = _botao_real("Tosquiar", "tosquiar")
	_b_tosquiar.pressed.connect(func() -> void:
		if ovelhas != null:
			ovelhas.tentar_tosquiar())
	_botao_voltar = _botao_real("Voltar", "cancelar")
	_botao_voltar.visible = false
	_botao_voltar.pressed.connect(_voltar_vilarejo)
	_botao_mina = _botao_real("Entrar", "falar")
	_botao_mina.visible = false
	_botao_mina.pressed.connect(_entrar_mina)
	# Rotulos antigos ficam escondidos (texto p/ auditorias);
	# moedas/relogio vivem nas pilulas transitorias do enxuto.
	_rotulo_moedas = Label.new()
	_rotulo_moedas.visible = false
	_hud_real.add_child(_rotulo_moedas)
	_rotulo_relogio = Label.new()
	_rotulo_relogio.visible = false
	_hud_real.add_child(_rotulo_relogio)
	_atualizar_hud_furtivo()
	_atualizar_hud_real()


func _vestuario_hud_tocado(id: String) -> void:
	# Aba Vestuario: equipa/desequipa, reaplica o visual
	# no Nino da zona e grava (chave opcional no save v4).
	var Vestuario := preload("res://scripts/vestuario.gd")
	_ez().vestuario_estado = Vestuario.alternar_equipar(
		_ez().get("vestuario_estado"), id)
	if referencia != null:
		Vestuario.aplicar_visual(referencia,
			_ez().get("vestuario_estado"))
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	hud_enxuto.abrir_vestuario()

func _abrir_mochila_hud() -> void:
	_sincronizar_estado_zona()
	hud_enxuto.abrir_mochila_grade(HudEnxuto.itens_grade(
		_ez().inventario, String(_ez().item_equipado),
		bool(_ez().escudo_equipado)),
		"Moedas %d · Vida %d · Energia %d\nToque: equipar/comer." % [
			int(jogador.get("moedas", 0)),
			int(ceil(float(jogador.get("vida", 0.0)))),
			int(ceil(float(jogador.get("energia", 0.0))))])


func _item_hud_tocado(id: String) -> void:
	var inv: Dictionary = _ez().inventario
	if int(inv.get(id, 0)) <= 0:
		return
	if id.begins_with("kit_"):
		if id == "kit_escudo":
			_ez().escudo_equipado = not bool(_ez().escudo_equipado)
		else:
			_ez().item_equipado = "" \
				if String(_ez().item_equipado) == id else id
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	elif id in ["pao", "maca", "fruta"]:
		inv[id] = int(inv[id]) - 1
		_ez().inventario = inv
		jogador["vida"] = minf(100.0, float(jogador["vida"]) + 25.0)
		jogador["energia"] = minf(100.0,
			float(jogador["energia"]) + 25.0)
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	elif id in ["trigo", "tesoura"]:
		_ez().item_equipado = "" \
			if String(_ez().item_equipado) == id else id
		_sincronizar_estado_zona()
		_ez().gravar_no_save()
	_abrir_mochila_hud()
	_atualizar_hud_real()


func _inimigo_perto(raio := 14.0) -> bool:
	if referencia == null:
		return false
	for ent in _alvos_vivos():
		if String(ent["tipo"]) == "cervo" \
				or String(ent["tipo"]) == "ovelha":
			continue
		var no := ent["ent"]["no"] as Node3D
		if no != null and referencia.position.distance_to(
				no.position) <= raio:
			return true
	return false


func _rocha_perto() -> bool:
	if referencia == null:
		return false
	for r in rochas:
		if str(r["estado"]) != "intacto":
			continue
		var rp: Vector3 = r["pos"]
		if Vector2(referencia.position.x - rp.x,
				referencia.position.z - rp.z).length() \
				< ROCHA_ALCANCE:
			return true
	return false


func _atualizar_hud_real() -> void:
	if _rotulo_moedas == null or jogador.is_empty():
		return
	_rotulo_moedas.text = "%d moedas" % int(jogador["moedas"])
	var h := int(floor(fmod(ciclo_hora, 24.0)))
	var m := int(floor(fmod(ciclo_hora, 1.0) * 60.0))
	_rotulo_relogio.text = "Floresta · Dia %d · %02d:%02d" \
		% [ciclo_dia, h, m]
	if hud_enxuto == null:
		return
	hud_enxuto.atualizar_estado(float(jogador["vida"]),
		float(jogador["energia"]), int(jogador["moedas"]),
		ciclo_dia, ciclo_hora)
	hud_enxuto.set_joystick(_joystick, _joystick_ativo)
	# Primaria contextual substitui (nao soma): portal/tosquia/
	# coleta perto; senao Atacar. Secundarias: Agachar sempre
	# na floresta + Bloquear/Esquiva com inimigo perto ou arma
	# equipada, senao Arco.
	var primaria: Button = _b_atacar
	var nome_ctx := ""
	if _botao_voltar.visible:
		primaria = _botao_voltar
		nome_ctx = "Voltar ao vilarejo"
	elif _botao_mina.visible:
		primaria = _botao_mina
		nome_ctx = "Entrar na mina"
	elif ovelhas != null and not ovelhas.tosquiavel_perto().is_empty():
		primaria = _b_tosquiar
		nome_ctx = "Tosquiar a ovelha"
	elif _rocha_perto():
		primaria = _b_picareta
		nome_ctx = "Coletar da rocha"
	hud_enxuto.set_nome_contexto(nome_ctx)
	var secundarias: Array = [hud_botao]
	if _inimigo_perto() and bool(_ez().escudo_equipado):
		secundarias.append(_b_bloquear)
	elif _inimigo_perto() or String(_ez().item_equipado) != "":
		secundarias.append(_b_esquiva)
	else:
		secundarias.append(_b_arco)
	for b in [_b_atacar, _b_esquiva, _b_arco, _b_picareta,
			_b_bloquear, _b_tosquiar, _botao_voltar, _botao_mina,
			hud_botao]:
		if b != null:
			b.visible = b == primaria or b in secundarias
	hud_enxuto.definir_slot(primaria, 0)
	for i in secundarias.size():
		hud_enxuto.definir_slot(secundarias[i], i + 1)
	# Cooldowns reais -> varredura radial (HUD itens 1-3);
	# bloquear e segurar (sem cooldown, custa energia).
	hud_enxuto.set_cooldown(_b_atacar,
		float(jogador.get("espada_cd", 0.0)),
		float(COMB["espada_cooldown"]))
	hud_enxuto.set_cooldown(_b_arco,
		float(jogador.get("arco_cd", 0.0)),
		float(COMB["arco_cooldown"]))
	hud_enxuto.set_cooldown(_b_esquiva,
		float(jogador.get("esquiva_cd", 0.0)),
		float(COMB["esquiva_cooldown"]))
	hud_enxuto.set_cooldown(_b_picareta,
		float(jogador.get("picareta_cd", 0.0)), 0.55)


func _capturar(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/floresta-" + nome)
	print("captura floresta-", nome)


func _foto_jogo(nome: String, pos_nino: Vector3, rot_y: float,
		hora: float) -> void:
	referencia.position = pos_nino
	referencia.rotation_degrees.y = rot_y
	ciclo_hora = hora
	_periodo_atual = ""
	_aplicar_hora_visual()
	cam.size = 15.2
	cam.position = pos_nino + Vector3(17, 16, 17)
	cam.look_at(pos_nino + Vector3(0, 0.9, 0), Vector3.UP)
	if hud_banner != null:
		hud_banner.visible = false
	for p in popups:
		(p["no"] as Label3D).visible = false
	_atualizar_hud_combate()
	_atualizar_hud_real()
	await _capturar(nome)


func _auditoria_integracao() -> void:
	# Auditoria da integracao (VM/Xvfb, nao S24): checks novos
	# + capturas entrada/covil/camp/cervos/furtivo/combate/
	# noite/rocha/mina. Falhas contam em relatorio["falhas"].
	var checks: Array = []
	var ok := func(nome: String, cond: bool, detalhe: String) -> void:
		checks.append({"nome": nome, "ok": cond,
			"detalhe": detalhe})
		print(("OK  " if cond else "FALHA  "), nome, " | ", detalhe)
	ok.call("alcateia_5", alcateia.size() == 5,
		"%d lobos no covil" % alcateia.size())
	ok.call("bandidos_3", bandidos.size() == 3,
		"%d bandidos no acampamento" % bandidos.size())
	ok.call("cervos_2_grupos", grupos_cervos.size() == 2
		and cervos.size() == 6,
		"%d grupos, %d cervos" % [grupos_cervos.size(),
			cervos.size()])
	ok.call("rochas_17", rochas.size() == 17,
		"%d nos coletaveis" % rochas.size())
	ok.call("nino_real", referencia.name == "Nino"
		and absf(referencia.scale.x - 1.3) < 0.01,
		"Nino de producao escala 1.3")
	ok.call("hud_botoes", hud_botao != null
		and _botao_voltar != null, "agachar + voltar reais")
	ok.call("skybox_vilarejo", _ceu_mat != null
		and _ceu_mat.shader != null, "shader skybox_vilarejo")
	ok.call("setores_culling", _setores_nos.size() >= 9,
		"%d malhas de setor fundidas" % _setores_nos.size())
	# Furtivo: botao real alterna e ruido cai p/ 4 m.
	hud_botao.pressed.emit()
	ok.call("furtivo_botao", ref_modo == "agachado"
		and absf(_raio_ruido() - 4.0) < 0.01,
		"agachado ruido %.0f m" % _raio_ruido())
	hud_botao.pressed.emit()
	# Combate: dano pelo equipado + bloqueio escudo.
	jogador["energia"] = 100.0
	var dano_antes := float(jogador["vida"])
	_bloqueando = true
	_ez().escudo_equipado = true
	referencia.rotation_degrees.y = 180.0
	_dano_jogador(20.0, referencia.position + Vector3(0, 0, -3),
		"auditoria")
	_bloqueando = false
	ok.call("escudo_bloqueio",
		absf((dano_antes - float(jogador["vida"])) - 6.0) < 0.01,
		"20 frontal bloqueado -> %.0f" % (dano_antes
			- float(jogador["vida"])))
	jogador["vida"] = dano_antes
	# Coleta: sem picareta recusa; com picareta coleta pedra.
	var tinha_picareta := bool(jogador["picareta"])
	jogador["picareta"] = false
	var rocha_alvo: Dictionary = {}
	for r in rochas:
		if str(r["estado"]) == "intacto":
			rocha_alvo = r
			break
	var rp: Vector3 = rocha_alvo["pos"]
	referencia.position = rp + Vector3(0, 0, 1.8)
	ok.call("coleta_sem_picareta_recusa",
		not _golpe_picareta(), "sem kit_picareta nao coleta")
	jogador["picareta"] = true
	jogador["picareta_cd"] = 0.0
	var pedra_antes := int(jogador["pedra"])
	var coletou := _golpe_picareta()
	# +1 com picareta de ferro, +2 com a lendaria da mina.
	var ganho_esperado := 2 if bool(
		jogador.get("lendaria", false)) else 1
	ok.call("coleta_picareta", coletou
		and int(jogador["pedra"])
			== pedra_antes + ganho_esperado,
		"pedra %d -> %d" % [pedra_antes, int(jogador["pedra"])])
	jogador["picareta"] = tinha_picareta
	# Auditoria idempotente: devolve a pedra e limpa o estado
	# persistido do no testado (nao polui o save entre runs).
	jogador["pedra"] = pedra_antes
	var esg: Dictionary = \
		_ez().floresta_estado["rochas_esgotadas"]
	esg.erase(str(int(rocha_alvo["id"])))
	_sincronizar_estado_zona()
	_ez().gravar_no_save()
	# Portal da mina ABERTO (Fase 2): vao livre ate ao
	# fundo do tunel; laterais do macico seguem bloqueadas.
	ok.call("mina_portal_aberto",
		not _bloqueado(Vector2(0, -29.5), 0.45)
		and _bloqueado(Vector2(5, -29.5), 0.45),
		"vao livre p/ entrar na mina, ombro bloqueado")
	# Rotas BFS da previa (entrada->covil/camp/mina).
	var bfs := _auditar_bfs()
	var rotas: Dictionary = bfs.get("rotas", {})
	var rotas_ok := true
	for nome_rota in rotas:
		# Fase 2: portal_mina aberto, todas as rotas
		# alcancaveis incluindo o interior do tunel.
		var esperado := true
		if bool(rotas[nome_rota].get("alcancavel", false)) \
				!= esperado:
			rotas_ok = false
	ok.call("rotas_bfs", rotas_ok,
		"rotas %s celulas %d" % [str(rotas),
			int(bfs.get("celulas_alcancaveis", 0))])
	# Save: sincroniza e grava por merge sem apagar chaves.
	_sincronizar_estado_zona()
	ok.call("save_espelho", _ez().moedas
		== int(jogador["moedas"])
		and int(_ez().inventario.get("pedra_comum", -1))
		== int(jogador["pedra"]), "espelho EstadoZona coerente")
	# Capturas (camera de gameplay 15,2 m).
	hud_furtivo.visible = true
	hud_combate.visible = true
	_hud_real.visible = true
	await _foto_jogo("01-entrada.png", Vector3(0, 0, 31.5), 180, 9.5)
	_posicionar_alcateia(Vector3(-19, 0, -8), 180, "caminhada", 0.4)
	await _foto_jogo("02-covil.png", Vector3(-19, 0, -4), 180, 10.0)
	await _foto_jogo("03-acampamento.png", Vector3(19, 0, -8), 180, 10.5)
	await _foto_jogo("04-cervos.png", Vector3(-13, 0, 14), 180, 11.0)
	_definir_modo_ref("agachado", "auditoria")
	await _foto_jogo("05-furtivo.png", Vector3(15, 0, -6), 180, 11.5)
	_definir_modo_ref("normal", "auditoria")
	_ataque_espada()
	await _foto_jogo("06-combate.png", Vector3(19, 0, -12), 180, 12.0)
	await _foto_jogo("07-rocha.png", Vector3(5.5, 0, 24.2), 0, 12.5)
	await _foto_jogo("08-mina-portal.png", Vector3(0, 0, -22), 180, 13.0)
	await _foto_jogo("09-noite.png", Vector3(0, 0, 20), 180, 21.5)
	ciclo_hora = 9.5
	_periodo_atual = ""
	_aplicar_hora_visual()
	var falhas := 0
	for c in checks:
		if not bool(c["ok"]):
			falhas += 1
	relatorio["integracao_checks"] = checks
	relatorio["falhas"] = falhas
	relatorio["desenhos_estaticos"] = relatorio.get(
		"desenhos_estaticos", 0)
	print("FLORESTA checks=", checks.size(), " falhas=", falhas,
		" desenhos_estaticos=", relatorio["desenhos_estaticos"],
		" colisores=", relatorio.get("colisores", 0))


# ------------------------------------------------ corvo pet --
func _corvo_pet_criar() -> void:
	# So existe depois de conquistado no vilarejo (estado no
	# EstadoZona/save v4); --corvo-pet forca so p/ auditoria,
	# sem gravar save. Atravessa o loading com o Nino.
	var pet := bool(_ez().corvo_estado.get("pet", false)) \
		or "--corvo-pet" in OS.get_cmdline_user_args()
	if not pet or corvo_pet != null or referencia == null:
		return
	corvo_pet = CorvoPet.new()
	corvo_pet.name = "CorvoPetFloresta"
	add_child(corvo_pet)
	corvo_pet.setup(referencia, "seguir")


func _auditoria_corvo_pet() -> void:
	# VM/Xvfb, nao S24: segue o Nino pela trilha e pousa ao
	# lado quando ele para. Sem dano/colisao/objetivo.
	var contagem := [0]  # [contagem[0]] (lambda captura)
	var ok := func(nome: String, cond: bool, detalhe: String) -> void:
		if not cond:
			contagem[0] += 1
		print(("OK  " if cond else "FALHA  "), nome, " | ", detalhe)
	ok.call("corvo_pet_floresta_existe", corvo_pet != null
		and int(corvo_pet.corvo_info.get("tris", 0)) == 828,
		"pet=%s tris=%s" % [corvo_pet != null,
			str(corvo_pet.corvo_info.get("tris", 0))
			if corvo_pet != null else "-"])
	if corvo_pet == null:
		print("CORVO PET FLORESTA falhas=", contagem[0])
		get_tree().quit(1)
		return
	referencia.position = Vector3(0, 0, 30.0)
	for i in 30:
		corvo_pet.passo(0.1, false, false)
	# Nino anda 14 m para norte; pet voa/caminha atras.
	for i in 70:
		referencia.position.z -= 0.2
		corvo_pet.passo(0.1, false, false)
	var dist_andando := Vector2(corvo_pet.pos.x,
		corvo_pet.pos.z).distance_to(Vector2(
			referencia.position.x, referencia.position.z))
	ok.call("corvo_pet_floresta_segue", dist_andando < 7.0,
		"dist=%.2f estado=%s" % [dist_andando, corvo_pet.estado])
	# Nino para: pet pousa ao lado (chao, ~2,3 m).
	for i in 60:
		corvo_pet.passo(0.1, false, false)
	var dist_parado := Vector2(corvo_pet.pos.x,
		corvo_pet.pos.z).distance_to(Vector2(
			referencia.position.x, referencia.position.z))
	ok.call("corvo_pet_floresta_pousa_perto",
		corvo_pet.estado == "chao" and dist_parado > 1.2
		and dist_parado < 3.6,
		"dist=%.2f estado=%s clip=%s" % [dist_parado,
			corvo_pet.estado, corvo_pet.clip_atual])
	await _foto_jogo("corvo-pet.png", referencia.position,
		180.0, 10.0)
	print("CORVO PET FLORESTA checks=3 contagem[0]=", contagem[0])
	get_tree().quit(1 if contagem[0] > 0 else 0)


# ------------------------------------------------ ovelhas --
func _ovelhas_criar() -> void:
	# Rebanho selvagem da clareira + a que segue com trigo
	# (ovelhas.gd). Estado no EstadoZona/save v4 opcional.
	if ovelhas != null:
		ovelhas.queue_free()
		ovelhas = null
	if referencia == null:
		return
	ovelhas = Ovelhas.new()
	ovelhas.name = "OvelhasFloresta"
	add_child(ovelhas)
	ovelhas.setup("floresta", referencia, _ez())
	ovelhas.dia_fn = func() -> int: return ciclo_dia
	ovelhas.modo_fn = func() -> String: return ref_modo
	ovelhas.bloqueado_fn = func(p: Vector2) -> bool:
		return _bloqueado(p, 0.42)
	ovelhas.banner_fn = func(t: String) -> void: _banner(t)
	ovelhas.somar_item_fn = func(item: String, delta: int) -> void:
		# Couro espelha no jogador (como cervo); la/carne de
		# cordeiro vao direto ao inventario do EstadoZona.
		if item == "couro":
			jogador["couro"] = int(jogador.get("couro", 0)) + delta
		else:
			_ez().inventario[item] = maxi(0,
				int(_ez().inventario.get(item, 0)) + delta)
	ovelhas.gravar_fn = func() -> void:
		if not _ovelhas_auditando:
			_sincronizar_estado_zona()
			_ez().gravar_no_save()
	ovelhas.lobos = alcateia
	ovelhas.alc_estado_fn = func() -> String: return alc_estado
	ovelhas.lobo_clip_fn = func(i: int, c: String) -> void:
		_alc_clip(i, c)
	ovelhas.montar()


func _auditoria_ovelhas() -> void:
	# VM/Xvfb, nao S24: rebanho/coesao, fuga ao correr vs
	# furtivo/trigo, seguir, tosquia+crescimento, abate+
	# drops+respawn, lobo caca selvagem, save antigo.
	# Estado real restaurado no fim; save nao e tocado.
	_ovelhas_auditando = true
	var contagem := [0]  # [falhas] (lambda captura)
	var ok := func(nome: String, cond: bool, detalhe: String) -> void:
		if not cond:
			contagem[0] += 1
		print(("OK  " if cond else "FALHA  "), nome, " | ", detalhe)
	var estado_antes: Dictionary = \
		_ez().ovelhas_estado.duplicate(true)
	var inv_antes: Dictionary = _ez().inventario.duplicate(true)
	var equipado_antes := String(_ez().item_equipado)
	var dia_antes := ciclo_dia
	var couro_antes := int(jogador.get("couro", 0))
	_ez().ovelhas_estado = Ovelhas.normalizar_estado({})
	_ez().inventario["trigo"] = 2
	_ez().inventario["tesoura"] = 1
	_ez().inventario["la"] = 0
	_ez().inventario["carne_cordeiro"] = 0
	_ez().item_equipado = ""
	ciclo_dia = 5
	referencia.position = Vector3(0, 0, 31.5)
	_definir_modo_ref("normal", "auditoria ovelhas")
	_ovelhas_criar()
	var cores := {}
	for ov in ovelhas.ovelhas:
		cores[String(ov["cor"])] = true
	ok.call("rebanho_5_variantes",
		ovelhas.contar("selvagem") == 5 and cores.size() == 4,
		"%d selvagens, cores %s" % [
			ovelhas.contar("selvagem"), str(cores.keys())])
	ok.call("asset_baseline",
		int(ovelhas.info.get("superficies", 0)) == 11
		and int(ovelhas.info.get("materiais", 0)) == 1
		and int(ovelhas.info.get("tris", 0)) == 444
		and int(ovelhas.info.get("emissivos", -1)) == 0,
		"11 sup/1 mat/444 tris/emissivo 0: %s" % str(ovelhas.info))
	var audio := _audio()
	ok.call("balido_evento", audio != null
		and audio.tem_evento("ovelha_balido"),
		"evento ovelha_balido no AudioLume")
	# Coesao: 20 s de pasto com o Nino longe.
	for i in 200:
		ovelhas.passo(0.1)
	var lider: Dictionary = ovelhas.primeira("selvagem")
	var max_coesao := 0.0
	for ov in ovelhas.ovelhas:
		max_coesao = maxf(max_coesao,
			(ov["no"] as Node3D).position.distance_to(
				(lider["no"] as Node3D).position))
	ok.call("coesao_rebanho", max_coesao < 7.0,
		"distancia maxima ao lider %.1f m" % max_coesao)
	await _foto_jogo("ovelhas-clareira.png",
		Vector3(-2.5, 0, 20.5), 215.0, 10.0)
	# Fuga ao correr ate elas.
	referencia.position = (lider["no"] as Node3D).position \
		+ Vector3(0, 0, 4.0)
	_definir_modo_ref("correndo", "auditoria ovelhas")
	var dist_antes := referencia.position.distance_to(
		(lider["no"] as Node3D).position)
	var fugiu := false
	for i in 30:
		ovelhas.passo(0.1)
		if String(lider["estado"]) == "fuga":
			fugiu = true
	ok.call("fuga_ao_correr", fugiu
		and referencia.position.distance_to(
			(lider["no"] as Node3D).position) > dist_antes,
		"lider fugiu devagar (%.1f -> %.1f m)" % [dist_antes,
			referencia.position.distance_to(
				(lider["no"] as Node3D).position)])
	# Furtivo aceita aproximacao (sem fuga).
	_ovelhas_criar()
	lider = ovelhas.primeira("selvagem")
	referencia.position = (lider["no"] as Node3D).position \
		+ Vector3(0, 0, 3.2)
	_definir_modo_ref("agachado", "auditoria ovelhas")
	var fugiu_furtivo := false
	for i in 30:
		ovelhas.passo(0.1)
		if String(lider["estado"]) == "fuga":
			fugiu_furtivo = true
	ok.call("furtivo_aceita", not fugiu_furtivo,
		"agachado a 3,2 m sem espantar")
	# Trigo equipado: atrai e segue; sem trigo, espera.
	_definir_modo_ref("normal", "auditoria ovelhas")
	_ez().item_equipado = "trigo"
	for i in 10:
		ovelhas.passo(0.1)
	var seg: Dictionary = ovelhas.primeira("seguindo")
	ok.call("trigo_atrai", not seg.is_empty(),
		"ovelha %s seguindo" % str(seg.get("cor", "-")))
	for i in 60:
		referencia.position += Vector3(0.12, 0, 0.28)
		ovelhas.passo(0.1)
	for i in 40:
		ovelhas.passo(0.1)
	var dist_segue := referencia.position.distance_to(
		(seg["no"] as Node3D).position)
	ok.call("segue_nino", dist_segue < 4.0,
		"distancia apos andar %.1f m" % dist_segue)
	referencia.position = Vector3(-1, 0, 25)
	for i in 25:
		ovelhas.passo(0.1)
	await _foto_jogo("ovelhas-seguindo-trigo.png",
		referencia.position, 180.0, 10.5)
	_ez().item_equipado = ""
	var pos_espera: Vector3 = (seg["no"] as Node3D).position
	for i in 30:
		referencia.position += Vector3(0, 0, 0.3)
		ovelhas.passo(0.1)
	ok.call("sem_trigo_espera",
		pos_espera.distance_to(
			(seg["no"] as Node3D).position) < 0.6
		and not ovelhas.primeira("seguindo").is_empty(),
		"parou e pastou, estado seguindo mantido")
	_ez().item_equipado = "trigo"
	# Tosquia: +1 la, variante tosquiada, cresce em 3 dias.
	referencia.position = (seg["no"] as Node3D).position \
		+ Vector3(0, 0, 1.8)
	var tosquiou: bool = ovelhas.tentar_tosquiar()
	ok.call("tosquia_gera_la", tosquiou
		and int(_ez().inventario.get("la", 0)) == 1
		and not Ovelhas.tem_la(int(seg["tosquia_dia"]), ciclo_dia),
		"+1 la, tosquia_dia=%d" % int(seg["tosquia_dia"]))
	await _foto_jogo("ovelhas-tosquiada.png",
		referencia.position, 180.0, 11.0)
	ciclo_dia += Ovelhas.CRESCIMENTO_DIAS
	ovelhas.passo(0.1)
	ok.call("la_cresce_dias", int(seg["tosquia_dia"]) == -1,
		"la de volta apos %d dias" % Ovelhas.CRESCIMENTO_DIAS)
	# Abate selvagem: drops + lugar renasce no dia seguinte.
	var vitima: Dictionary = ovelhas.primeira("selvagem")
	var vitima_id := int(vitima["id"])
	_aplicar_dano_alvo("ovelha", vitima, 44.0, "espada")
	ok.call("abate_drops", float(vitima["vida"]) <= 0.0
		and int(_ez().inventario.get("carne_cordeiro", 0)) == 2
		and int(jogador.get("couro", 0)) == couro_antes + 1,
		"+2 carne de cordeiro +1 couro, sem gore")
	_ovelhas_criar()
	ok.call("lugar_ausente_no_dia",
		ovelhas.contar("selvagem") == 4
		and ovelhas.contar("seguindo") == 1,
		"selvagens=%d seguindo=%d (sem duplicar)" % [
			ovelhas.contar("selvagem"),
			ovelhas.contar("seguindo")])
	ciclo_dia += 1
	_ovelhas_criar()
	ok.call("respawn_dia_seguinte",
		ovelhas.contar("selvagem") == 5
		and ovelhas.contar("seguindo") == 1,
		"lugar %d renasceu; seguindo nao duplicou" % vitima_id)
	# Lobo caca selvagem proxima (patrulha, Nino a ~15 m).
	_ez().ovelhas_estado = Ovelhas.normalizar_estado({})
	_ez().item_equipado = ""
	_ovelhas_criar()
	alc_estado = "patrulha"
	lider = ovelhas.primeira("selvagem")
	referencia.position = Vector3(2, 0, 30)
	(alcateia[1]["no"] as Node3D).position = \
		(lider["no"] as Node3D).position + Vector3(-4.5, 0, -2.0)
	var vida_antes := 0.0
	for ov in ovelhas.ovelhas:
		vida_antes += float(ov["vida"])
	for i in 90:
		ovelhas.passo(0.1)
	var vida_depois := 0.0
	for ov in ovelhas.ovelhas:
		vida_depois += float(ov["vida"])
	ok.call("lobo_caca_selvagem", vida_depois < vida_antes,
		"vida do rebanho %.0f -> %.0f (mordida sem gore)"
		% [vida_antes, vida_depois])
	_posicionar_alcateia(Vector3(-19, 0, -8), 180,
		"caminhada", 0.4)
	# Save antigo sem a chave carrega normal.
	var antigo := Ovelhas.normalizar_estado({})
	ok.call("save_antigo_sem_chave",
		(antigo["residentes"] as Array).is_empty()
		and (antigo["seguindo"] as Dictionary).is_empty(),
		"rebanho intacto, sem residentes/seguindo")
	# Restaura estado real (save intocado na auditoria).
	_ez().ovelhas_estado = estado_antes
	_ez().inventario = inv_antes
	_ez().item_equipado = equipado_antes
	ciclo_dia = dia_antes
	jogador["couro"] = couro_antes
	_definir_modo_ref("normal", "auditoria ovelhas")
	referencia.position = Vector3(0, 0, 31.5)
	_ovelhas_criar()
	_ovelhas_auditando = false
	print("OVELHAS FLORESTA checks=16 falhas=", contagem[0],
		" (VM/Xvfb, nao S24)")
	get_tree().quit(1 if contagem[0] > 0 else 0)
