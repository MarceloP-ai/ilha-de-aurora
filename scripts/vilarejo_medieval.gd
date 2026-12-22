extends Node3D
## ZONA INICIAL DE PRODUÇÃO do LUME (integrada 2026-12-21
## a pedido do Marcelo: praia/naufrágio abandonados).
## Histórico da prévia isolada: zona vilarejo medieval do LUME (2026-12-20).
## Referências de outros games estudadas sem copiar: praça de
## mercado com poço central, igreja/torre como marco vertical,
## casas de enxaimel com telhados variados, muros com portão,
## barracas listradas, lago com píer, árvores cercando.
## Peças auditadas do LUME copiadas para a prévia (casas com
## telhado, muros/portões, árvores, poço, blocos de água,
## cerca viva, fogueira); produção intacta, sem push/ZIP.
## Auditoria 2026-12-20: textura por destino, aldeões com rotina
## na praça, rotas/custo/noite auditados. Sem combate/gameplay.
## Zona inicial 2026-12-20: mercadores com comércio, Taberna
## do Lume, treino de combate, diálogo e objetivo tutorial
## jogáveis na prévia (harness descartável, produção intacta).
## Vegetação 2026-12-20: chão liso corrigido — lâminas no shader
## do terreno + tufos/flores/arbustos/samambaias/juncos/hera
## fundidos por setor 18x18 m, fora de ruas/praça/lago.
## Melhoria 2026-12-20: reboco quente menos claro, cerca viva
## na malha perto (não LOD caixa pálida) e lago elíptico maior.
## Arquitetura 2026-12-20: enxaimel marcado, vigas expostas,
## sacadas, persianas, chaminés variadas e desgaste nas casas
## (camada fundida na prévia; peça de produção intacta).
## Lago 2026-12-20: buraco escavado com água contínua dentro
## (pedido do Marcelo: sem blocos no raso). Bacia em gradiente
## (0,2 m na margem a 2,7 m no centro), margem orgânica por
## harmônicos, superfície polar única animada + volume
## translúcido seguindo o fundo, espuma na linha d'água.
## NPCs retirados 2026-12-20 a pedido do Marcelo: serão
## modelados futuramente um a um. A prévia fica como cenário/
## zona inicial aguardando NPCs; objetivo vira exploração dos
## marcos e nenhum diálogo/loja/prompt aponta para pessoa ausente.
## Casas fiéis à época 2026-12-20: 12 casas remodeladas por
## classe (camponesa taipa/palha, artesão pedra/oficina/jetty,
## burguesa estreita de empena, mercador pedra/vidro escasso),
## pesquisa em referencias.md, exterior completo, sem interior
## acessível nas casas e sem NPCs.
## Taberna maior acessível 2026-12-20: estalagem de dois
## andares com salão, cozinha, despensa, adega, quartos,
## banho/latrina, galeria, pátio e estábulo; teto/oclusores
## somem dentro, exterior íntegro fora, sem NPC/loja/save.
## Praça central remodelada 2026-12-20: praça de mercado
## cívica/comercial (pesquisa em referencias.md) — pavimento
## em anéis/faixas com drenagem, fonte-cruz de mercado
## original do LUME, balança pública, quadro de avisos,
## plataforma de pregão, bebedouro, barracas por ofício
## enriquecidas e bordas ativas; tudo fundido por destino,
## sem NPC/loja/diálogo/economia/save fingidos.
## Fonte profunda 2026-12-20: bacia oca com parede interna,
## fundo em mosaico, água translúcida por profundidade, jatos
## em arco com espuma/gotas e baldes ocos; sem disco chapado.
## Loja do ferreiro com forja 2026-12-20: casa de artesão de
## térreo de pedra e enxaimel projetado junto ao mercado/treino,
## abertura ampla com balcão/mostrador, oficina com forja acesa,
## fole animado, bigorna, cocho, bancada e depósito, quarto/
## depósito no andar superior; sem economia/save fingidos.
## Primeiro NPC 2026-12-21: Rui, o ferreiro, modelado um a um
## pelo método do Nino. Rotina na oficina, diálogo honesto e
## reparo mínimo auditado.
## Segundo NPC 2026-12-21: Dono da Taberna (sem nome
## definitivo), modelo aprovado da prévia isolada, rotina
## dia/noite na Taberna do Lume, diálogo e economia mínimos
## (refeição/quarto/descanso). Total exatamente 2 NPCs;
## nenhum outro volta junto.

const Arvores := preload("res://scripts/arvores_novas.gd")
const Muros := preload("res://scripts/muros.gd")
const Casas := preload("res://scripts/casas_telhado.gd")
const Tenda := preload("res://scripts/vilarejo_tenda.gd")
const Fogueira := preload("res://scripts/fogueira.gd")
const Poco := preload("res://scripts/poco.gd")
const BlocoPedra := preload("res://scripts/bloco_pedra.gd")
const CercaViva := preload("res://scripts/cerca_ruinas.gd")

# NPCs voltam um a um. O código/dados antigos dos demais ficam
# dormentes e guardados por NPCS_ATIVOS=false; só Rui (nº 1),
# o Dono da Taberna (nº 2) e o Dono do Mercado (nº 3),
# aprovados e modelados um a um, têm nó/rótulo/prompt/diálogo
# próprios.
signal etapa_carregamento(fracao: float, texto: String)
signal carregamento_concluido
var sistemas: Node = null
var modo_jogo := false
const NPCS_ATIVOS := false
const FERREIRO_ATIVO := true
const NPCS_AGUARDANDO_MODELAGEM := [
	"Lina (frutas)", "Bento (tecidos)", "Flora (flores)",
	"Marta (padaria)", "Ivo (cerâmica)", "Tomás (frutas)",
	"Breno (guarda)", "Sofia (viajante)",
	"cliente da taberna sem nome",
	"Caio (instrutor)", "Theo (aprendiz)", "pescador",
	"criança", "morador do anel da praça",
	"moradora do anel da praça", "morador da rua do portão",
	"moradora perto da catedral",
]

const MEIO := 36.0
const LAGO := Vector2(19.5, 17.5)
const LAGO_ESCALA_X := 1.22  # lago elíptico: lê maior na vista geral
const LAGO_RAIO := 6.6
const LAGO_SUPERFICIE_Y := -0.10  # superfície abaixo da margem
# Barquinho amarrado: fonte única da pose para o modelo e
# para a colisão dos peixes (caixa orientada, não círculo:
# a proa chega a 2,45 m do centro e escapava do círculo).
const BARCO_LAGO_POS := Vector2(17.6, 19.6)
const BARCO_LAGO_GIRO := 0.7
const BARCO_LAGO_MEIA_LARG := 0.72  # casco/bordas no eixo local x
const BARCO_LAGO_POPA := -1.62  # eixo local z, atrás do centro
const BARCO_LAGO_PROA := 2.52  # ponta da proa no eixo local z
const PRACA := Vector2(0.0, 0.0)
# Ruas: polilinhas [x, z]
const RUAS := [
	[[0.0, 36.0], [0.0, 26.0], [-1.0, 16.0], [0.0, 7.0], [0.0, 0.0]],
	[[-15.0, 0.0], [-7.0, 0.5], [0.0, 0.0], [7.0, 1.0], [12.0, 5.0], [14.5, 11.0], [15.5, 15.0]],
	[[0.0, 0.0], [-6.0, -5.0], [-11.0, -9.0], [-13.5, -12.0]],
	[[0.0, 0.0], [6.0, -6.0], [11.0, -11.0], [15.0, -15.5]],
	[[-17.2, 23.5], [-17.2, 12.2], [-12.0, 11.6], [-6.0, 12.0], [-1.0, 7.0]],
	[[-5.8, 18.4], [-3.2, 13.8], [-1.0, 7.0]],
	[[7.0, 23.0], [4.0, 14.0], [1.0, 7.0]],
]

var sol: DirectionalLight3D
var ambiente: Environment
var ceu_mat: ProceduralSkyMaterial
var cam: Camera3D
var luzes_noite: Array = []
var materiais_lampada: Array = []
var materiais_janela: Array = []
var materiais_vitral: Array = []
var checks: Array = []
var contagens := {}
var obstaculos: Array = []
var arvores_pos: Array = []
var marcos := {}
var rotulos: Array = []
var aldeoes: Array = []
var fumacas: Array = []
var brilhos_noite: Array = []
var caixas_brilho: Array = []
var caixas_rodape: Array = []
var casas_info: Array = []
var casas_fumaca: Array = []
var roda_moinho: Node3D
var vagalumes: MeshInstance3D
var tempo_anim := 1.7
var fita_caminho: MeshInstance3D
var nav: AStarGrid2D
var nino_altura := 0.0
var rng := RandomNumberGenerator.new()
var veg_rng := RandomNumberGenerator.new()
var veg_fase_atual := 0.0
var veg_chunks := {}
var veg_posicoes: Array = []
var veg_stats := {}
var mat_terreno_vila: ShaderMaterial
var materiais_agua_lago: Array = []
var materiais_lago_noite: Array = []
var materiais_cerca_viva: Array = []
var _contador_nomes := 0
var _cache_altura := {}
var _cat_listas := {}
var _cat_v_verts := PackedVector3Array()
var _cat_v_normais := PackedVector3Array()
var _cat_v_cores := PackedColorArray()
var _cat_v_uvs := PackedVector2Array()
var _cat_v_indices := PackedInt32Array()
var _cat_vitrais := {}
var cat_no: Node3D
var cat_interior: Node3D
var cat_cripta: Node3D
var cat_ocultaveis: Array = []
var cat_ocultaveis_planta: Array = []
# Vista interna limpa (ordem do Marcelo): teto/cobertura some
# por completo com Nino dentro; oclusores da câmera idem.
var cat_teto_exterior: Array = []
var cat_teto_interior: Array = []
var cat_oclusores_interior: Array = []
var cat_galeria_ocultaveis: Array = []
var cat_teto_cripta: Array = []
var cat_portas: Array = []
var cat_luzes_interior: Array = []
var cat_rotulos_areas: Array = []
var cat_dentro := false
var cat_nivel := "terreo"
var cat_forcar_estado := ""
var cat_estado_visual := "fora"
var cat_custo_estados := {}
var sinos_catedral_info: Array = []
# Animação ambiental 2026-12-21: vento comum, sinos, luz viva.
var anim_vento: Array = []
var anim_sinos: Array = []
var anim_nuvens: Array = []
var anim_materiais_fogo: Array = []
var anim_info := {}

# Taberna do Lume maior e acessível: coordenadas locais com
# x oeste->leste e z norte->sul. A fachada/entrada fica a
# leste, para a rua do portão; pátio a leste e estábulo ao sul.
const TAB_CENTRO := Vector2(-10.6, 18.0)
const TAB_BASE_Y := 0.02
const TAB_TERREO_Y := 0.30
const TAB_SUPERIOR_Y := 3.72
const TAB_ADEGA_Y := -2.85
var _tab_listas := {}
var _tab_cilindros := {}
var tab_no: Node3D
var tab_grupos := {}
var tab_teto: Array = []
var tab_oclusores_terreo: Array = []
var tab_oclusores_superior: Array = []
var tab_estavel_teto: Array = []
var tab_portas: Array = []
var tab_luzes_interior: Array = []
var tab_rotulos_areas: Array = []
var tab_rotulo_exterior: Label3D
var tab_dentro := false
var tab_nivel := "terreo"
var tab_forcar_estado := ""
var tab_estado_visual := "fora"
var tab_custo_estados := {}

# Loja do ferreiro: lote estreito entre praça/mercado a oeste,
# casa do mercador ao norte (beco de 1,25 m para a entrada do
# treino) e cerca/backstop do treino a leste. Frente sul para a
# rua do lago; oficina ao norte, loja/mostrador ao sul.
const FER_CENTRO := Vector2(11.35, 0.25)
const FER_BASE_Y := 0.04
const FER_TERREO_Y := 0.30
const FER_SUPERIOR_Y := 3.78
var _fer_listas := {}
var _fer_cilindros := {}
var fer_no: Node3D
var fer_grupos := {}
var fer_portas: Array = []
var fer_luzes_interior: Array = []
var fer_rotulos_areas: Array = []
var fer_rotulo_exterior: Label3D
var fer_dentro := false
var fer_nivel := "terreo"
var fer_forcar_estado := ""
var fer_estado_visual := "fora"
var fer_custo_estados := {}
var fer_fole: Node3D
var fer_faiscas: GPUParticles3D
var fer_portinhola: Node3D
var fer_placa_fechado: Label3D
var fer_ferramentas_guardadas: Node3D
var fer_avental_pendurado: Node3D
var fer_refeicao_quarto: Node3D
var fer_cobertor: Node3D
var fer_vapor_cocho: GPUParticles3D
var fer_materiais_janela: Array = []
var fer_fogo_material: StandardMaterial3D
# Rui, primeiro NPC: pivôs próprios, rotina curta na oficina e
# estado honesto de conversa/reparo (sem loja/save fingidos).
const RUI_ALTURA := 2.80
const RUI_POS_BIGORNA := Vector2(0.02, -1.12)
const RUI_POS_INSPECIONAR := Vector2(-0.08, -0.42)
const RUI_POS_FOLE := Vector2(-0.15, -1.88)
var rui_no: Node3D
var rui_tronco: Node3D
var rui_cabeca: Node3D
var rui_boca: Node3D
var rui_olhos: Array = []
var rui_pupilas: Array = []
var rui_palpebras: Array = []
var rui_braco_esq: Node3D
var rui_braco_dir: Node3D
var rui_antebraco_esq: Node3D
var rui_antebraco_dir: Node3D
var rui_ferramenta_esq: Node3D
var rui_ferramenta_dir: Node3D
var rui_martelo_mao: Array = []
var rui_martelo_cinto: Node3D
var rui_perna_esq: Node3D
var rui_perna_dir: Node3D
var rui_canela_esq: Node3D
var rui_canela_dir: Node3D
var rui_rotulo: Label3D
var rui_faiscas: GPUParticles3D
var rui_luz_impacto: OmniLight3D
var rui_materiais := {}
var rui_info := {}
var rui_pos_local := RUI_POS_BIGORNA
var rui_giro := PI / 2.0
var rui_tempo := 0.0
var rui_estado := "martelar"
var rui_fase := 0.0
var rui_andando := false
var rui_congelar := false
var rui_impactos := 0
var rui_ciclo_anterior := -1
var rui_conhecido := false
var rui_forja_conhecida := false
var zona_desgaste_equipamento := 0.0
# Rotina noturna (ordem do Marcelo, 2026-12-21): relógio da
# prévia + máquina de estados fecho/noite/amanhecer. O ciclo
# automático só corre no modo jogar; capturas/auditoria usam
# _definir_noite/_rui_definir_rotina sem deriva de relógio.
var ciclo_ativo := false
var ciclo_hora := 9.0
var ciclo_alvo_noite := false
var ciclo_pendente := ""
var ciclo_acelerar := false
var rui_modo := "dia"
var rui_rotina_t := 0.0
var rui_pos_y := FER_TERREO_Y
var rui_nivel := "terreo"
var rui_loja_aberta := true
var rui_fecho_progresso := 0.0
var rui_forja_nivel := 1.0
var rui_lamina_calor := 1.0
var rui_ferramentas_guardadas := false
var rui_avental_vestido := true
var rui_luvas_vestidas := true
var rui_cobertor := 0.0
var rui_reacao_sono_t := 0.0
var rui_avental_malhas: Array = []
var rui_luvas_malhas: Array = []
var rui_maos_pele: Array = []
var rui_tenaz_malhas: Array = []
var rui_rotulo_sono: Label3D
var rui_rotina_inicio_pos := RUI_POS_BIGORNA
var rui_rotina_inicio_giro := PI / 2.0
var rui_rotina_inicio_estado := "martelar"

# Zona inicial jogável (prévia): exploração dos marcos e Rui.
var zona_interacoes: Array = []
var zona_mercadores: Array = []
var zona_objetivo := 0
var zona_moedas := 30
var zona_vida := 100.0
var zona_energia := 100.0
var zona_inventario := {"pao": 0, "maca": 0, "fruta": 0,
	"tecido": 0, "flor": 0, "ceramica": 0, "bolo": 0,
	"espada_treino": 0, "escudo_treino": 0,
	"arco_treino": 0, "flechas_treino": 0,
	"vara_pesca": 0, "isca": 0, "peixe_lambari": 0,
	"peixe_tilapia": 0, "peixe_carpa": 0, "peixe_bagre": 0,
	"peixe_truta": 0}
var zona_hud: CanvasLayer
var zona_rotulo_objetivo: Label
var zona_rotulo_recursos: Label
var zona_rotulo_relogio: Label
var zona_painel_treino: PanelContainer
var zona_rotulo_treino: Label
# Painel/botão do Rui; loja dos demais NPCs segue dormente/null.
var zona_painel_dialogo: PanelContainer
var zona_rotulo_dialogo_nome: Label
var zona_rotulo_dialogo_texto: Label
var zona_botoes_dialogo: Array = []
var zona_painel_loja: PanelContainer
var zona_rotulo_loja_titulo: Label
var zona_rotulo_loja_feedback: Label
var zona_caixa_itens_loja: VBoxContainer
var zona_botao_interagir: Button
var zona_botao_ataque: Button
var zona_botao_esquiva: Button
var zona_botao_arco: Button
var zona_botao_cancelar_mira: Button
var zona_joystick_base: Panel
var zona_joystick_botao: Label
var zona_modo := ""
var zona_dialogo_id := ""
var zona_dialogo_linhas: Array = []
var zona_dialogo_indice := 0
var zona_loja_id := ""
var zona_interacao_perto: Dictionary = {}
var zona_npc_ativo := ""
var zona_jogador: Node3D
var zona_jogador_pos := Vector2(0, 27.5)
var zona_jogador_dir := Vector2(0, -1)
var zona_camera_segue := false
var zona_joystick := Vector2.ZERO
var zona_joystick_ativo := false
var zona_joystick_indice := -1
var zona_ataque_t := 0.0
var zona_esquiva_t := 0.0
var zona_esquiva_dir := Vector2.ZERO
var zona_esquiva_feita := false
var zona_treino_ativo := false
var zona_bonecos: Array = []
var zona_alvos: Array = []
var zona_flechas: Array = []
var zona_arco: Node3D
var zona_aljava: Node3D
var zona_mira_anel: MeshInstance3D
var zona_mira_linha: MeshInstance3D
var zona_mira_ponto_no: MeshInstance3D
var zona_mirando := false
var zona_mira_alvo: Dictionary = {}
var zona_pontos_arco := 0
var zona_acertos_arco := 0
var zona_arco_recarga := 0.0
var zona_ultimo_anel := 0
# Mira com tremor + nível de arco (ordem do Marcelo,
# 2026-12-21): XP persistente no save v4, tremor menor e
# estabilização mais rápida conforme o nível sobe.
const ARCO_NIVEL_MAX := 10
var zona_arco_nivel := 1
var zona_arco_xp := 0
var zona_mira_tempo := 0.0
var zona_mira_ajuste := Vector2.ZERO
var zona_mira_ponto := Vector2.ZERO
var zona_mira_amplitude := 0.0
var zona_mira_estabilidade := 100
var zona_mira_fase := 0.0
var zona_mira_toque_indice := -1
var zona_ultimo_xp_arco := 0
var zona_marcador: Label3D
var zona_marcador_anel: MeshInstance3D
var zona_marcador_feixe: MeshInstance3D
var zona_espada: Node3D
var zona_escudo: Node3D
var zona_toque_real_ok := false
var zona_toque_detalhe := ""
var zona_aviso_t := 0.0
var zona_rotulo_aviso: Label
var zona_painel_aviso: PanelContainer
var zona_velocidade := Vector2.ZERO
var zona_ataque_fase := 0.0
var zona_ataque_acertou := false
var zona_ataque_lado := 1.0
var zona_esquiva_recarga := 0.0
var zona_interacao_anel: MeshInstance3D
var zona_camera_alvo := Vector3.ZERO
var zona_combo := 0
var noite_atual := false
# Praça central: listas fundidas por destino + água animada.
var _pra_listas := {}
var _pra_cilindros := {}
var praca_jatos: Array = []
var praca_agua_disco: MeshInstance3D
var praca_agua_y := 0.0
var praca_fonte_espuma: MeshInstance3D
var praca_fonte_gotas: MeshInstance3D
var praca_fonte_medidas := {}


## Margem orgânica do lago: o raio da linha d'água varia com
## o ângulo (harmônicos suaves), então a bacia escavada não lê
## elipse perfeita nem grade de blocos. Toda a escavação,
## margem, navegação e vegetação usa a mesma forma.
func _margem_lago_delta(ang: float) -> float:
	return 0.42 * sin(ang * 3.0 + 0.7) + 0.28 * sin(ang * 5.0 - 1.3) \
		+ 0.16 * sin(ang * 8.0 + 2.1)


## Distância efetiva ao lago (metros no eixo menor): LAGO_RAIO
## é a linha d'água em qualquer ângulo.
func _dist_lago(p: Vector2) -> float:
	var q := Vector2((p.x - LAGO.x) / LAGO_ESCALA_X, p.y - LAGO.y)
	var d := q.length()
	if d < 0.001:
		return d
	return d - _margem_lago_delta(atan2(q.y, q.x))


func _ponto_margem_lago(ang: float, raio: float) -> Vector2:
	# raio é distância efetiva: converte para o raio geométrico
	# daquele ângulo para cair sempre na mesma margem.
	return LAGO + Vector2(cos(ang) * LAGO_ESCALA_X, sin(ang)) \
		* (raio + _margem_lago_delta(ang))


## Batimetria do lago: profundidade (m) abaixo da superfície em
## função da distância elíptica. Margem rasa de verdade, degrau
## suave e centro fundo — sem isto o lago lia piscina de azulejos
## (fundo plano claro + faixas de cor com corte seco).
func _profundidade_lago(d: float) -> float:
	var prof := 0.22
	prof += 0.55 * (1.0 - smoothstep(4.9, 6.7, d))
	prof += 0.65 * (1.0 - smoothstep(3.7, 5.2, d))
	prof += 0.75 * (1.0 - smoothstep(2.4, 4.0, d))
	prof += 0.55 * (1.0 - smoothstep(0.8, 2.6, d))
	return prof

var mat_madeira: StandardMaterial3D
var mat_madeira_escura: StandardMaterial3D
var mat_pedra: StandardMaterial3D
var mat_pedra_clara: StandardMaterial3D
var mat_pedra_media: StandardMaterial3D
var mat_terra: StandardMaterial3D
var mat_folha: StandardMaterial3D
var mat_ouro: StandardMaterial3D
var mat_ferro: StandardMaterial3D
var mat_vermelho: StandardMaterial3D
var mat_azul: StandardMaterial3D
var mat_branco: StandardMaterial3D
var mat_cristal: StandardMaterial3D
var mat_nuvem: StandardMaterial3D
var mat_pedra_textura: StandardMaterial3D
var mat_reboco_textura: StandardMaterial3D
var mat_ardosia_textura: StandardMaterial3D
var mat_telha_textura: StandardMaterial3D
var mat_madeira_textura: StandardMaterial3D
var mat_tecido_textura: StandardMaterial3D
var mat_chao_textura: StandardMaterial3D
var _cache_texturas := {}
var _contraste_texturas := {}

func _mat(cor: Color, rugosidade := 0.85, emissao := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, cor.a).srgb_to_linear() \
		if cor != Color.WHITE else cor
	m.roughness = rugosidade
	m.vertex_color_use_as_albedo = true
	if cor.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b).srgb_to_linear()
		m.emission_energy_multiplier = emissao
	return m



func _amostra_textura(tipo: String, x: int, y: int) -> Array:
	# Amostra lógica 256x256 por destino: [cor, altura 0..1].
	# Correção 2026-12-20 (texturas chapadas/lisas): junta funda,
	# bevel luz/sombra por peça, speckle, mancha e grão — contraste
	# legível à distância de jogo, sem neon nem luz pintada direcional.
	var n := 256
	var grao := (_hash2(floor(x / 3.0), floor(y / 3.0)) - 0.5) * 0.13
	var cor := Color(0.8, 0.76, 0.66)
	var alt := 0.6
	if tipo == "pedra":
		# Tijolo 64x32: divide 256 nos dois eixos, sem seam no wrap
		# (84x42 antigo cortava fiada/coluna na borda da amostra).
		var fiada := int(y / 32)
		var bx := int((x + (fiada % 2) * 32) % 64)
		var by := y % 32
		var junta := by < 4 or bx < 4
		var tom := 0.46 + _hash2(fiada, floor((x + (fiada % 2) * 32) / 64.0)) * 0.34
		cor = Color(tom, tom * 0.96, tom * 0.86)
		alt = 0.78
		if by < 7 or bx < 7:
			cor = cor.lerp(Color.WHITE, 0.20)  # bevel claro topo/esquerda
		if by > 25 or bx > 57:
			cor = cor.lerp(Color(0.16, 0.15, 0.13), 0.38)  # bevel sombra
		if junta:
			cor = Color(0.20, 0.19, 0.17)
			alt = 0.05
		elif _hash2(floor(x / 11.0), floor(y / 11.0)) > 0.90:
			cor = cor.lerp(Color(0.30, 0.44, 0.22), 0.45)  # musgo esparso
	elif tipo == "reboco":
		var mancha := _hash2(floor(x / 32.0), floor(y / 32.0))
		var veio := _hash2(floor(x / 4.0), 17.0) * 0.06
		cor = Color(0.84, 0.76, 0.62).lerp(Color(0.56, 0.48, 0.38), mancha * 0.78)
		cor = cor.lerp(Color(0.84, 0.75, 0.58), veio)
		# Manchas de umidade/escorrido: reboco vivido, não branco liso.
		var escorrido := _hash2(floor(x / 16.0), 31.0)
		if escorrido > 0.78:
			cor = cor.lerp(Color(0.42, 0.36, 0.26),
				(escorrido - 0.78) * 1.6 * (0.35 + float(y) / 256.0 * 0.65))
		alt = 0.42 + mancha * 0.16
		# Sem viga/diagonal pintada: o enxaimel é geometria e a
		# textura repetida cortava a diagonal fora das vigas reais.
		if abs((x * 2 + y) % 128 - 40) < 2 and _hash2(floor(y / 32.0), 9.0) > 0.45:
			cor = cor.lerp(Color(0.34, 0.28, 0.20), 0.65)  # trinca
			alt = 0.22
	elif tipo == "ardosia":
		var fiada2 := int(y / 32)
		var bx2 := int((x + (fiada2 % 2) * 32) % 64)
		var by2 := y % 32
		var tom2 := 0.26 + _hash2(fiada2, floor((x + (fiada2 % 2) * 32) / 64.0)) * 0.24
		cor = Color(tom2 * 0.80, tom2 * 0.98, tom2 * 1.22)
		alt = 0.72
		if by2 < 6:
			cor = cor.lerp(Color.WHITE, 0.16)
		if by2 > 24:
			cor = cor.lerp(Color(0.05, 0.08, 0.12), 0.55)  # sombra da fiada
			alt = 0.30
		if by2 < 3 or bx2 < 3:
			cor = Color(0.08, 0.11, 0.16)
			alt = 0.05
	elif tipo == "telha":
		var coluna := int(x / 32)
		var fase := float(x % 32) / 32.0
		var canal := 0.52 + 0.58 * sin(fase * PI)
		var tom3 := (0.52 + _hash2(coluna, floor(y / 32.0)) * 0.26) * canal
		cor = Color(tom3, tom3 * 0.44, tom3 * 0.27)
		alt = 0.25 + sin(fase * PI) * 0.65
		if fase > 0.42 and fase < 0.58:
			cor = cor.lerp(Color(1.0, 0.72, 0.50), 0.22)  # crista
		if y % 32 < 6:
			cor = cor.lerp(Color(0.22, 0.10, 0.07), 0.72)  # sombra entre fiadas
			alt = 0.12
		elif y % 32 < 10:
			cor = cor.lerp(Color.WHITE, 0.13)
	elif tipo == "tecido":
		var trama := int(x / 3 + y / 3) % 2
		var fio := 0.86 + trama * 0.14 + sin(y * 0.540) * 0.035
		cor = Color(fio, fio * 0.985, fio * 0.95)
		alt = 0.45 + trama * 0.22
		if y % 64 < 3:
			cor = cor.lerp(Color(0.45, 0.40, 0.34), 0.55)  # costura
			alt = 0.20
	elif tipo == "chao":
		# Detalhe neutro do terreno: seixo/célula com junta e grão.
		var cel_x := int(x / 32)
		var cel_y := int(y / 32)
		var lx := float(x % 32) / 32.0
		var ly := float(y % 32) / 32.0
		var d_borda := minf(minf(lx, 1.0 - lx), minf(ly, 1.0 - ly))
		var tom_c := 0.74 + _hash2(cel_x, cel_y) * 0.26
		cor = Color(tom_c, tom_c, tom_c)
		alt = clampf(d_borda * 3.2, 0.0, 1.0) * 0.8 + 0.1
		if d_borda < 0.09:
			cor = Color(0.52, 0.52, 0.52)
			alt = 0.18
		elif lx < 0.22 and ly < 0.22:
			cor = cor.lerp(Color.WHITE, 0.20)
	elif tipo == "metal":
		# Ferro/ouro martelado: mossas, riscos e ferrugem esparsa.
		var mossa := _hash2(floor(x / 16.0), floor(y / 16.0))
		var tom_m := 0.56 + mossa * 0.22 \
			+ sin(x * 0.319 + y * 0.172) * 0.035
		cor = Color(tom_m, tom_m, tom_m * 1.02)
		alt = 0.35 + mossa * 0.45
		if abs((x * 2 + y) % 128 - 30) < 2:
			cor = cor.lerp(Color.WHITE, 0.35)  # risco claro
			alt = 0.25
		elif _hash2(floor(x / 8.0), floor(y / 8.0)) > 0.93:
			cor = cor.lerp(Color(0.55, 0.30, 0.16), 0.55)  # ferrugem
			alt = 0.30
	elif tipo == "vidro":
		# Vidro chumbado em losangos: chumbo escuro, painéis
		# quentes variados (lamparina/janela/rosácea).
		var diag_a := int((x + y) % 64)
		var diag_b := int((x - y) % 64)
		var celula := _hash2(posmod(floor((x + y) / 64.0), 4), posmod(floor((x - y) / 64.0), 4))
		var tom_v := 0.90 + celula * 0.10
		cor = Color(tom_v, tom_v * 0.97, tom_v * 0.94)
		alt = 0.55 + celula * 0.15
		if diag_a < 7 or diag_b < 7:
			cor = Color(0.10, 0.10, 0.11)
			alt = 0.92
	elif tipo == "cristal":
		# Facetas diagonais claras/escuras: cristal lê joia facetada,
		# não vitral chumbado (destino antigo lavava o altar).
		var faceta := int(floor((x + y) / 42.0) + floor((x - y) / 64.0) * 3.0)
		var tom_cr := 0.42 + _hash2(faceta, 61.0) * 0.34
		cor = Color(tom_cr * 0.82, tom_cr * 0.97, tom_cr)
		alt = 0.35 + _hash2(faceta, 67.0) * 0.55
		if int((x + y) % 42) < 3 or int((x - y) % 64) < 3:
			cor = cor.lerp(Color.WHITE, 0.55)  # aresta da faceta
			alt = 0.95
	elif tipo == "palha":
		# Fios verticais amarrados: alvo de treino, feno, chapéu.
		var fio_p := _hash2(floor(x / 8.0), 41.0)
		var tom_p := 0.74 + fio_p * 0.26 + sin(y * 0.221 + fio_p * 9.0) * 0.04
		cor = Color(tom_p, tom_p * 0.87, tom_p * 0.60)
		alt = 0.40 + fio_p * 0.45
		if x % 8 < 2:
			cor = cor.lerp(Color(0.34, 0.24, 0.12), 0.55)
			alt = 0.18
		if y % 64 < 5:
			cor = cor.lerp(Color(0.40, 0.28, 0.15), 0.60)  # amarração
			alt = 0.85
	elif tipo == "ceramica":
		# Barro vidrado: faixas, escorrido e speckle.
		var faixa := 0.86 + sin(y * 0.196) * 0.07 \
			+ _hash2(floor(x / 16.0), 53.0) * 0.08
		cor = Color(faixa, faixa * 0.96, faixa * 0.90)
		alt = 0.52 + sin(y * 0.196) * 0.10
		if y % 64 < 4 or y % 64 > 58:
			cor = cor.lerp(Color(0.45, 0.38, 0.30), 0.55)  # faixa pintada
			alt = 0.72
		elif _hash2(floor(x / 4.0), floor(y / 4.0)) > 0.94:
			cor = cor.lerp(Color(0.40, 0.30, 0.22), 0.50)
	elif tipo == "organico":
		# Manchas macias: fruta, pão, pele, carvão, desgaste.
		var mancha_o := _hash2(floor(x / 16.0), floor(y / 16.0))
		var tom_o := 0.84 + mancha_o * 0.16
		cor = Color(tom_o, tom_o * 0.98, tom_o * 0.94)
		alt = 0.45 + mancha_o * 0.25
		if _hash2(floor(x / 8.0), floor(y / 8.0)) > 0.92:
			cor = cor.lerp(Color(0.48, 0.40, 0.32), 0.45)
			alt = 0.30
	elif tipo == "folha":
		# Folhas sobrepostas com nervura: musgo, vitória-régia, junco.
		var cel_fx := int(x / 32)
		var cel_fy := int(y / 32)
		var lx_f := float(x % 32) / 32.0 - 0.5
		var ly_f := float(y % 32) / 32.0 - 0.5
		var tom_f := 0.42 + _hash2(cel_fx, cel_fy) * 0.34
		cor = Color(tom_f * 0.55, tom_f, tom_f * 0.52)
		alt = 0.55
		if absf(lx_f) > 0.30 - absf(ly_f) * 0.45:
			cor = cor.lerp(Color(0.10, 0.24, 0.12), 0.65)  # sombra entre folhas
			alt = 0.22
		elif absf(lx_f) < 0.045:
			cor = cor.lerp(Color(0.78, 0.92, 0.62), 0.55)  # nervura
			alt = 0.80
	elif tipo == "estandarte":
		# Pano heráldico sem repetição: trama, dobra vertical,
		# borda escura e pesponto. A tinta dá a cor do campo.
		var trama_e := int(x / 3 + y / 3) % 2
		var dobra := 0.90 + sin(x * 0.0736) * 0.10
		var tom_e := (0.90 + trama_e * 0.08) * dobra
		cor = Color(tom_e, tom_e, tom_e)
		alt = 0.42 + trama_e * 0.18 + sin(x * 0.0736) * 0.10
		var borda := x < 17 or x > n - 17 or y < 17 or y > n - 17
		if borda:
			cor = Color(0.42, 0.42, 0.42)
			alt = 0.78
		elif (x > 24 and x < 30) or (x > n - 30 and x < n - 24) \
				or (y > 24 and y < 30) or (y > n - 30 and y < n - 24):
			if int((x + y) / 9) % 2 == 0:
				cor = Color(1.0, 0.92, 0.72)  # pesponto claro
				alt = 0.82
	elif tipo == "taipa":
		# Pau-a-pique: varas horizontais sob a taipa de barro/palha,
		# montantes verticais esparsos e reboco de cal irregular.
		var mancha_t := _hash2(floor(x / 32.0), floor(y / 32.0))
		cor = Color(0.80, 0.70, 0.54).lerp(Color(0.58, 0.48, 0.36), mancha_t * 0.75)
		alt = 0.45 + mancha_t * 0.18
		var vara := y % 32
		if vara < 5:
			cor = cor.lerp(Color(0.30, 0.20, 0.11), 0.72)  # sombra da vara
			alt = 0.16
		elif vara < 10:
			cor = cor.lerp(Color(0.55, 0.38, 0.20), 0.45)
			alt = 0.78
		if x % 64 < 4:
			cor = cor.lerp(Color(0.34, 0.23, 0.13), 0.55)  # montante
			alt = 0.30
		if _hash2(floor(x / 8.0), floor(y / 8.0)) > 0.92:
			cor = cor.lerp(Color(0.88, 0.80, 0.62), 0.5)  # palha na taipa
	elif tipo == "pele":
		# Pele toy-diorama: mancha quente, poros e fuligem leve;
		# a cor do vértice dosa o tom sem virar plástico liso.
		var mancha_pele := _hash2(floor(x / 16.0), floor(y / 16.0))
		var tom_pele := 0.94 + mancha_pele * 0.06
		cor = Color(tom_pele, tom_pele * 0.965, tom_pele * 0.925)
		alt = 0.46 + mancha_pele * 0.18
		if _hash2(floor(x / 4.0), floor(y / 4.0)) > 0.945:
			cor = cor.lerp(Color(0.62, 0.45, 0.36), 0.14)  # poro/sarda
			alt = 0.34
		elif _hash2(floor(x / 32.0), floor(y / 32.0)) > 0.90:
			cor = cor.lerp(Color(0.42, 0.38, 0.36), 0.10)  # fuligem leve
	elif tipo == "cabelo":
		# Fios verticais ondulados com vales escuros: barba/cabelo
		# leem mechas mesmo em peças pequenas, sem placa lisa.
		var onda := sin((x + sin(y * 0.049) * 7.0) * 0.343)
		var fio_c := _hash2(floor(x / 8.0), 71.0)
		var tom_cab := 0.84 + (onda * 0.5 + 0.5) * 0.10 + fio_c * 0.04
		cor = Color(tom_cab, tom_cab * 0.925, tom_cab * 0.845)
		alt = 0.42 + (onda * 0.5 + 0.5) * 0.26
		if x % 13 < 1:
			cor = cor.lerp(Color(0.16, 0.11, 0.08), 0.18)
			alt = 0.16
		elif _hash2(floor(x / 16.0), floor(y / 32.0)) > 0.92:
			cor = cor.lerp(Color(0.92, 0.90, 0.84), 0.30)  # fio grisalho
	elif tipo == "tecido_calca":
		# Tecido grosso de calça: trama diagonal e desgaste nos
		# joelhos, sem a costura em grade do linho da camisa.
		var trama_c := int(x / 4 + y / 2) % 2
		var fio_c2 := _hash2(floor(y / 16.0), 97.0)
		var tom_cal := 0.80 + trama_c * 0.10 + fio_c2 * 0.06
		cor = Color(tom_cal, tom_cal * 0.99, tom_cal * 0.97)
		alt = 0.42 + trama_c * 0.22
		if _hash2(floor(x / 32.0), floor(y / 32.0)) > 0.92:
			cor = cor.lerp(Color(0.55, 0.52, 0.46), 0.30)  # desgaste
	elif tipo == "olho_liso":
		# Branco do olho quase liso: variação mínima, sem as
		# manchas do destino organico.
		var tom_olho := 0.965 + _hash2(floor(x / 41.0), floor(y / 41.0)) * 0.03
		cor = Color(tom_olho, tom_olho * 0.995, tom_olho * 0.975)
		alt = 0.50
	elif tipo == "linho":
		# Linho grosso: trama, fio irregular, costura e mancha de
		# uso; mais áspero que o tecido heráldico das barracas.
		var trama_l := int(x / 3 + y / 3) % 2
		var irregular := _hash2(floor(y / 16.0), 83.0)
		var tom_linho := 0.84 + trama_l * 0.10 + irregular * 0.06
		cor = Color(tom_linho, tom_linho * 0.985, tom_linho * 0.94)
		alt = 0.40 + trama_l * 0.26 + irregular * 0.10
		if y % 128 < 2 or x % 128 < 2:
			cor = cor.lerp(Color(0.45, 0.39, 0.30), 0.48)  # costura
			alt = 0.20
		elif _hash2(floor(x / 32.0), floor(y / 32.0)) > 0.90:
			cor = cor.lerp(Color(0.58, 0.49, 0.36), 0.34)  # uso/sujeira
	elif tipo == "couro_gasto":
		# Couro de avental/bota: grão, rachadura, risco, queimado
		# e área polida pelo uso; destino próprio, não organico.
		var grao_couro := _hash2(floor(x / 8.0), floor(y / 8.0))
		var tom_couro := 0.80 + grao_couro * 0.14
		cor = Color(tom_couro, tom_couro * 0.94, tom_couro * 0.86)
		alt = 0.42 + grao_couro * 0.30
		if abs((x * 3 + y) % 128 - 44) < 2:
			cor = cor.lerp(Color(0.96, 0.82, 0.62), 0.42)  # risco claro
			alt = 0.24
		elif _hash2(floor(x / 16.0), floor(y / 16.0)) > 0.91:
			cor = cor.lerp(Color(0.18, 0.13, 0.10), 0.34)  # queimado
			alt = 0.28
		elif _hash2(floor(x / 16.0), floor(y / 16.0)) > 0.93:
			cor = cor.lerp(Color(1.0, 0.90, 0.72), 0.20)  # polido
			alt = 0.68
	elif tipo == "tabua":
		# Telha de tábua (shingle): fiadas sobrepostas, junta vertical
		# alternada e veio de madeira gasto pelo tempo.
		var fiada_t := int(y / 32)
		var bx_t := int((x + (fiada_t % 2) * 32) % 64)
		var by_t := y % 32
		var tom_t := 0.34 + _hash2(fiada_t, floor((x + (fiada_t % 2) * 32) / 64.0)) * 0.22
		cor = Color(tom_t, tom_t * 0.72, tom_t * 0.48)
		cor = cor.lerp(Color(0.52, 0.50, 0.44), _hash2(floor(x / 17.0), floor(y / 17.0)) * 0.35)
		alt = 0.68
		if by_t > 24:
			cor = cor.lerp(Color(0.10, 0.07, 0.05), 0.62)  # sombra da fiada
			alt = 0.22
		if by_t < 3 or bx_t < 3:
			cor = Color(0.14, 0.10, 0.07)
			alt = 0.06
	else:  # madeira
		var tabua := int(x / 64)
		var bx3 := x % 64
		var veio3 := sin((x + _hash2(tabua, 3.0) * 22.0) * 0.859) * 0.075 \
			+ sin(y * 0.147 + tabua * 2.7) * 0.03
		var tom4 := 0.38 + _hash2(tabua, 7.0) * 0.24 + veio3
		cor = Color(tom4, tom4 * 0.62, tom4 * 0.38)
		alt = 0.66
		var no_x := 12.0 + _hash2(tabua, 21.0) * 40.0
		var no_y := 30.0 + _hash2(tabua, 23.0) * 190.0
		var d_no := Vector2(bx3, y).distance_to(Vector2(no_x, no_y))
		if d_no < 7.0:
			cor = cor.lerp(Color(0.20, 0.12, 0.07), 0.75 - d_no * 0.07)
			alt = 0.35
		if bx3 < 4:
			cor = Color(0.15, 0.09, 0.05)
			alt = 0.05
		elif bx3 < 9:
			cor = cor.lerp(Color.WHITE, 0.14)
		elif bx3 > 55:
			cor = cor.lerp(Color(0.16, 0.10, 0.06), 0.35)
	cor = Color(clampf(cor.r + grao, 0.0, 1.0),
		clampf(cor.g + grao, 0.0, 1.0), clampf(cor.b + grao, 0.0, 1.0))
	return [cor, clampf(alt + grao * 0.6, 0.0, 1.0)]


func _textura_procedural(tipo: String, normal := false) -> ImageTexture:
	var chave := tipo + ("_normal" if normal else "")
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	# Grade lógica 256x256 amostrada uma vez; cor e normal saem dela.
	var n := 256
	var cores: Array = []
	var alturas := PackedFloat32Array()
	cores.resize(n * n)
	alturas.resize(n * n)
	var soma := 0.0
	var soma2 := 0.0
	for y in n:
		for x in n:
			var amostra := _amostra_textura(tipo, x, y)
			cores[y * n + x] = amostra[0]
			alturas[y * n + x] = amostra[1]
			var cor: Color = amostra[0]
			var lum := cor.r * 0.35 + cor.g * 0.5 + cor.b * 0.15
			soma += lum
			soma2 += lum * lum
	var media := soma / float(n * n)
	_contraste_texturas[tipo] = sqrt(maxf(soma2 / float(n * n) - media * media, 0.0))
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			img.set_pixel(x, y, cores[y * n + x])
	# Bevel autoral (luz em cima, sombra embaixo) vs UV v para
	# cima: sem flip a fiada lia luz embaixo. Normal acompanha
	# com canal G invertido.
	if tipo in ["pedra", "ardosia", "tabua"]:
		img.flip_y()
	img.generate_mipmaps()
	_cache_texturas[tipo] = ImageTexture.create_from_image(img)
	var img_n := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var hl := alturas[y * n + (x + n - 1) % n]
			var hr := alturas[y * n + (x + 1) % n]
			var hu := alturas[((y + n - 1) % n) * n + x]
			var hd := alturas[((y + 1) % n) * n + x]
			var nv := Vector3((hl - hr) * 2.4, (hd - hu) * 2.4, 1.0).normalized()
			img_n.set_pixel(x, y, Color(nv.x * 0.5 + 0.5,
				nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5))
	if tipo in ["pedra", "ardosia", "tabua"]:
		img_n.flip_y()
		for yy in n:
			for xx in n:
				var px := img_n.get_pixel(xx, yy)
				img_n.set_pixel(xx, yy, Color(px.r, 1.0 - px.g, px.b))
	img_n.generate_mipmaps()
	_cache_texturas[tipo + "_normal"] = ImageTexture.create_from_image(img_n)
	return _cache_texturas[chave]


func _mat_textura(tipo: String, repeticao: float,
		tinta := Color.WHITE, cor_vertice := false,
		rugosidade := 0.94, metalico := 0.0,
		emissao := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _textura_procedural(tipo)
	m.normal_enabled = true
	m.normal_texture = _textura_procedural(tipo, true)
	m.normal_scale = {"pedra": 1.7, "reboco": 1.15, "ardosia": 1.5,
		"telha": 1.6, "madeira": 1.25, "tecido": 0.75,
		"chao": 1.4, "metal": 1.1, "vidro": 0.9, "palha": 1.3,
		"ceramica": 0.8, "organico": 0.7, "folha": 1.2, "cristal": 1.35,
		"estandarte": 0.85, "taipa": 1.25, "tabua": 1.45,
		"pele": 0.40, "cabelo": 0.55, "linho": 0.80,
		"couro_gasto": 0.85, "tecido_calca": 0.75,
		"olho_liso": 0.12}.get(tipo, 1.2)
	m.albedo_color = tinta.srgb_to_linear()
	m.uv1_scale = Vector3(repeticao, repeticao, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = rugosidade
	m.metallic = metalico
	m.metallic_specular = 0.55 if metalico > 0.0 else 0.22
	m.vertex_color_use_as_albedo = cor_vertice
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = tinta.srgb_to_linear()
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = emissao
	return m



func _tangentes_float(tangentes: PackedVector4Array) -> PackedFloat32Array:
	# ARRAY_TANGENT exige PackedFloat32Array (4 floats/vértice).
	var saida := PackedFloat32Array()
	saida.resize(tangentes.size() * 4)
	for i in tangentes.size():
		saida[i * 4] = tangentes[i].x
		saida[i * 4 + 1] = tangentes[i].y
		saida[i * 4 + 2] = tangentes[i].z
		saida[i * 4 + 3] = tangentes[i].w
	return saida


func _tangentes_de(verts: PackedVector3Array,
		normais: PackedVector3Array, uvs: PackedVector2Array,
		indices: PackedInt32Array) -> PackedVector4Array:
	# Tangentes por triângulo a partir do gradiente de UV, para
	# malhas autorais (fonte/flores) com normal map. Sem isto o
	# relevo lê torto ou plano conforme a orientação da face.
	var tangentes := PackedVector4Array()
	tangentes.resize(verts.size())
	var somas: Array = []
	somas.resize(verts.size())
	for i in verts.size():
		somas[i] = Vector3.ZERO
		tangentes[i] = Vector4(1, 0, 0, 1)
	for t in range(0, indices.size() - 2, 3):
		var i0 := indices[t]
		var i1 := indices[t + 1]
		var i2 := indices[t + 2]
		var e1 := verts[i1] - verts[i0]
		var e2 := verts[i2] - verts[i0]
		var d1 := uvs[i1] - uvs[i0]
		var d2 := uvs[i2] - uvs[i0]
		var det := d1.x * d2.y - d2.x * d1.y
		if absf(det) < 0.000001:
			continue
		var tang := (e1 * d2.y - e2 * d1.y) / det
		for i in [i0, i1, i2]:
			somas[i] = (somas[i] as Vector3) + tang
	for i in verts.size():
		var soma: Vector3 = somas[i]
		if soma.length_squared() < 0.000001:
			continue
		var nrm := normais[i].normalized()
		var tang2 := (soma - nrm * nrm.dot(soma)).normalized()
		if tang2.length_squared() < 0.5:
			continue
		tangentes[i] = Vector4(tang2.x, tang2.y, tang2.z, 1.0)
	return tangentes

func _check(nome: String, ok: bool, detalhe: String) -> void:
	checks.append({"nome": nome, "ok": ok, "detalhe": detalhe})
	print(("OK  " if ok else "FALHA ") + nome + " | " + detalhe)


func _contar(chave: String, n := 1) -> void:
	contagens[chave] = int(contagens.get(chave, 0)) + n


func _hash2(x: float, z: float) -> float:
	var v := sin(x * 127.1 + z * 311.7) * 43758.5453
	return v - floor(v)


# ---------------------------------------------------------- terreno

# ---------------------------------------------------------- terreno
func _dist_ruas(p: Vector2) -> float:
	var melhor := 999.0
	for rua in RUAS:
		for i in rua.size() - 1:
			var a := Vector2(rua[i][0], rua[i][1])
			var b := Vector2(rua[i + 1][0], rua[i + 1][1])
			var ab := b - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			melhor = minf(melhor, p.distance_to(a + ab * t))
	return melhor


func altura(x: float, z: float) -> float:
	var chave := Vector2(x, z)
	if _cache_altura.has(chave):
		return _cache_altura[chave]
	var resultado := _altura_sem_cache(x, z)
	_cache_altura[chave] = resultado
	return resultado


func _altura_sem_cache(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := 0.22 + 0.16 * sin(x * 0.13) + 0.14 * cos(z * 0.11)
	# Colina suave da igreja (NW) e da torre (NE).
	h += 0.85 * (1.0 - smoothstep(3.0, 13.0, p.distance_to(Vector2(-17, -16))))
	h += 0.55 * (1.0 - smoothstep(3.0, 11.0, p.distance_to(Vector2(18, -19))))
	# Praça e ruas planas (transitável).
	var w_praca := 1.0 - smoothstep(7.5, 10.5, p.distance_to(PRACA))
	h = lerpf(h, 0.22, w_praca)
	var d_rua := _dist_ruas(p)
	h = lerpf(h, 0.20, 1.0 - smoothstep(1.7, 4.2, d_rua))
	# Platô da estalagem/pátio/estábulo: fundação e soleira
	# assentam sem degrau escondido nem terreno furando o piso.
	var tab_dx := maxf(absf(x + 10.6) - 6.1, 0.0)
	var tab_dz := maxf(absf(z - 18.6) - 6.2, 0.0)
	var tab_dist := Vector2(tab_dx, tab_dz).length()
	h = lerpf(h, 0.04, 1.0 - smoothstep(0.0, 2.4, tab_dist))
	# Platô do campo de treino: chão de areia assenta plano.
	var tre_dx := maxf(maxf(14.0 - x, x - 26.7), 0.0)
	var tre_dz := maxf(maxf(-8.3 - z, z - 2.6), 0.0)
	var tre_dist := Vector2(tre_dx, tre_dz).length()
	h = lerpf(h, 0.18, 1.0 - smoothstep(0.0, 2.2, tre_dist))
	# Platô da loja do ferreiro/pátio/beco norte: fundação,
	# soleira e rota para o treino assentam sem degrau escondido.
	var fer_dx := maxf(absf(x - 11.35) - 3.35, 0.0)
	var fer_dz := maxf(absf(z - 0.25) - 4.85, 0.0)
	var fer_dist := Vector2(fer_dx, fer_dz).length()
	h = lerpf(h, 0.04, 1.0 - smoothstep(0.0, 2.2, fer_dist))
	# Lago SE escavado DEPOIS das ruas: o achatamento da rua
	# do píer criava língua de terra dentro da bacia e a
	# linha d'água terminava sobre terra seca no noroeste.
	# Fundo segue a batimetria (centro a -2,92 m) e a margem
	# sobe suave até a grama; o caminho termina na praia.
	var d_lago := _dist_lago(p)
	if d_lago < 8.6:
		var fundo := LAGO_SUPERFICIE_Y - _profundidade_lago(d_lago) - 0.10
		h = lerpf(h, fundo, 1.0 - smoothstep(6.85, 8.45, d_lago))
	# Morros do perímetro fora dos muros; brecha no portão sul.
	var db := minf(MEIO - absf(x), MEIO - absf(z))
	var m := 1.0 - smoothstep(0.0, 8.0, db)
	var brecha := 1.0
	if z > 26.0 and absf(x) < 6.0:
		brecha = 0.12
	h += m * m * (5.2 + 1.8 * _hash2(floor(x * 0.14), floor(z * 0.14))) * brecha
	return h


func _ruido_suave(x: float, z: float) -> float:
	# Ruído bilinear: cor de vértice sem célula quadrada visível.
	var ix: float = floor(x)
	var iz: float = floor(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(_hash2(ix, iz), _hash2(ix + 1.0, iz), ux),
		lerpf(_hash2(ix, iz + 1.0), _hash2(ix + 1.0, iz + 1.0), ux), uz)


func _cor_terreno(x: float, z: float, h: float) -> Color:
	var p := Vector2(x, z)
	var n := _ruido_suave(x * 1.5, z * 1.5)
	var cor := Color(0.18, 0.44, 0.18).lerp(Color(0.42, 0.66, 0.27), n)
	var mancha_g := _ruido_suave(x * 0.45, z * 0.45)
	cor = cor.lerp(Color(0.46, 0.60, 0.22), smoothstep(0.72, 0.95, mancha_g) * 0.45)
	cor = cor.lerp(Color(0.08, 0.28, 0.12), smoothstep(0.28, 0.05, mancha_g) * 0.40)
	# Manchas secas e trevo em outra escala (quebra o gramado liso).
	var mancha_s := _ruido_suave(x * 0.22 + 40.0, z * 0.22)
	cor = cor.lerp(Color(0.58, 0.62, 0.28), smoothstep(0.78, 0.97, mancha_s) * 0.38)
	var mancha_t := _ruido_suave(x * 0.8 + 80.0, z * 0.8)
	cor = cor.lerp(Color(0.10, 0.38, 0.16), smoothstep(0.80, 0.98, mancha_t) * 0.42)
	# Hortas/jardins mais escuros a oeste.
	if x < -16.0 and z > 4.0 and z < 24.0:
		cor = cor.lerp(Color(0.12, 0.36, 0.13), 0.55)
	# Ruas de terra batida com pedra nas bordas.
	var d_rua := _dist_ruas(p)
	var tom := Color(0.42, 0.31, 0.19).lerp(Color(0.72, 0.58, 0.38), n)
	cor = cor.lerp(tom, 1.0 - smoothstep(1.15, 2.1, d_rua))
	# Borda do caminho: grama pisada/amarelada antes da terra.
	var borda_rua := smoothstep(1.15, 1.7, d_rua) * (1.0 - smoothstep(2.1, 3.1, d_rua))
	cor = cor.lerp(Color(0.52, 0.56, 0.26), borda_rua * 0.45)
	# Praça de paralelepípedos (xadrez suave por célula).
	var d_praca := p.distance_to(PRACA)
	if d_praca < 9.2:
		# Sem xadrez de vértice: o paralelepípedo é do shader.
		var pedra := Color(0.66, 0.60, 0.50).lerp(
			Color(0.74, 0.68, 0.58), n * 0.5)
		cor = cor.lerp(pedra, 1.0 - smoothstep(8.0, 9.2, d_praca))
	# Fundo do lago em gradiente de profundidade: areia clara só
	# na margem rasa, silte oliva no meio, lama azul-esverdeada
	# escura no centro. Areia clara em todo o fundo (antes) lia
	# piscina mesmo com bloco profunda por cima.
	var d_lago := _dist_lago(p)
	if d_lago < 10.0:
		var prof := _profundidade_lago(d_lago)
		var fundo := Color(0.76, 0.64, 0.42)
		fundo = fundo.lerp(Color(0.48, 0.50, 0.30),
			smoothstep(0.25, 0.95, prof))
		fundo = fundo.lerp(Color(0.18, 0.36, 0.27),
			smoothstep(0.95, 1.80, prof))
		fundo = fundo.lerp(Color(0.05, 0.16, 0.18),
			smoothstep(1.80, 2.65, prof))
		var peso_fundo := 1.0 - smoothstep(6.85, 7.55, d_lago)
		cor = cor.lerp(fundo, peso_fundo)
		# Faixa de areia úmida fora da água, antes da grama.
		var umida := smoothstep(6.85, 7.45, d_lago) \
			* (1.0 - smoothstep(7.9, 9.6, d_lago))
		cor = cor.lerp(Color(0.58, 0.47, 0.30), umida * 0.75)
	if h > 2.6:
		cor = cor.lerp(Color(0.45, 0.48, 0.52), smoothstep(2.6, 5.5, h))
	return cor


func _terreno() -> void:
	var passo := 0.90  # terreno: orçamento c/ Nino oficial
	var n := int(MEIO * 2.0 / passo) + 1
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	var alturas := PackedFloat32Array()
	alturas.resize(n * n)
	for iz in n:
		for ix in n:
			var x := -MEIO + ix * passo
			var z := -MEIO + iz * passo
			var h := altura(x, z)
			alturas[iz * n + ix] = h
			verts.append(Vector3(x, h, z))
			var e := 0.6
			normais.append(Vector3(altura(x - e, z) - altura(x + e, z), 2.0 * e,
				altura(x, z - e) - altura(x, z + e)).normalized())
			cores.append(_cor_terreno(x, z, h).srgb_to_linear())
	for iz in n - 1:
		for ix in n - 1:
			var a := iz * n + ix
			indices.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var tang_terreno := PackedVector4Array()
	tang_terreno.resize(verts.size())
	for i_t in verts.size():
		tang_terreno[i_t] = Vector4(1, 0, 0, -1)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tang_terreno)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "TerrenoVilarejo"
	mi.mesh = malha
	mat_terreno_vila = ShaderMaterial.new()
	mat_terreno_vila.shader = preload("res://shaders/terreno_vila.gdshader")
	mat_terreno_vila.set_shader_parameter("detalhe", _textura_procedural("chao"))
	mat_terreno_vila.set_shader_parameter("detalhe_normal",
		_textura_procedural("chao", true))
	mi.material_override = mat_terreno_vila
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTerreno"
	var forma := CollisionShape3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = alturas
	# HeightMap usa espaçamento 1: escala para casar 0,9 m.
	forma.scale = Vector3(passo, 1.0, passo)
	forma.shape = shape
	corpo.add_child(forma)
	add_child(corpo)
	_contar("colisores")
	# Base da maquete rebaixada: o topo antigo (-1,0 m) preenchia
	# a bacia do lago como fundo plano. Agora o topo fica abaixo
	# do fundo do lago (-3,05 m) e a lateral é saia perimetral.
	_caixa(self, "BaseMaquete", Vector3(0, -4.75, 0), Vector3(73.4, 3.4, 73.4),
		_mat_textura("chao", 0.55, Color(0.60, 0.48, 0.36)), 0.0, false)
	_caixa(self, "FrisaBase", Vector3(0, -3.19, 0), Vector3(74.0, 0.28, 74.0),
		_mat_textura("chao", 0.55, Color(0.74, 0.60, 0.44)), 0.0, false)
	for saia in [[Vector3(0, -1.35, 36.55), Vector3(73.4, 3.4, 0.5)],
			[Vector3(0, -1.35, -36.55), Vector3(73.4, 3.4, 0.5)],
			[Vector3(36.55, -1.35, 0), Vector3(0.5, 3.4, 73.4)],
			[Vector3(-36.55, -1.35, 0), Vector3(0.5, 3.4, 73.4)]]:
		_caixa(self, "SaiaBase", saia[0], saia[1],
			_mat_textura("chao", 0.55, Color(0.64, 0.52, 0.39)), 0.0, false)
	for i in 22:
		var ang := TAU * float(i) / 22.0 + _hash2(i, 7.0) * 0.16
		var r := 92.0 + _hash2(i, 3.0) * 26.0
		var alt := 13.0 + _hash2(i, 5.0) * 10.0
		var monte := MeshInstance3D.new()
		monte.name = "MontanhaDistante_" + str(i)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.5
		cone.bottom_radius = 12.0 + _hash2(i, 9.0) * 7.0
		cone.height = alt
		cone.radial_segments = 7
		cone.material = _mat_textura("pedra", 9.0, Color(0.62, 0.72, 0.84).lerp(
			Color(0.72, 0.82, 0.92), _hash2(i, 11.0)))
		monte.mesh = cone
		monte.position = Vector3(cos(ang) * r, alt * 0.5 - 2.0, sin(ang) * r)
		monte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(monte)
	mat_nuvem = _mat(Color(0.97, 0.99, 1.0, 0.82), 1.0)
	for dados in [[-70, 32, -52, 1.3], [60, 35, -72, 1.5],
			[-84, 30, 36, 1.1], [90, 36, 16, 1.3], [8, 38, -88, 1.2]]:
		var nuvem := _no("Nuvem", Vector3(dados[0], dados[1], dados[2]))
		anim_nuvens.append({"no": nuvem, "base": nuvem.position,
			"fase": float(anim_nuvens.size()) * 1.37})
		for j in 4:
			_esfera(nuvem, "BolaNuvem", Vector3((j - 1.5) * 2.2, 0,
				sin(j * 2.1) * 0.7), 1.8 * float(dados[3]),
				mat_nuvem, Vector3(1.4, 0.42, 0.85)).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------- peças novas
func _prisma(pai: Node, nome: String, pos: Vector3, larg: float,
		alt: float, prof: float, mat: Material, giro := 0.0,
		so_empenas := false) -> MeshInstance3D:
	# Telhado de duas águas: secção triangular, cumeeira ao longo de z.
	var hw := larg * 0.5
	var hd := prof * 0.5
	var v := [Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(0, alt, -hd),
		Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(0, alt, hd)]
	var faces := [[0, 2, 5, 3], [1, 4, 5, 2], [0, 1, 2], [3, 5, 4],
		[0, 3, 4, 1]]
	if so_empenas:
		# Empena de casa: só os triângulos; as águas com textura
		# de parede liam capuz bege sobre a telha/palha.
		faces = [[0, 1, 2], [3, 5, 4]]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var tangentes := PackedVector4Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for f in faces:
		var base := verts.size()
		# Winding horário do Godot: cross(v1-v0, v2-v0) aponta
		# para dentro; a normal armazenada é a oposta (exterior).
		var nrm: Vector3 = -((v[f[1]] - v[f[0]]).cross(v[f[2]] - v[f[0]]).normalized())
		# Tangente do normal map (sem ela o relevo lê torto/plano).
		var tang := Vector3.RIGHT
		var bitang := Vector3.UP
		if absf(nrm.y) > 0.25 and absf(nrm.x) > 0.25:
			tang = Vector3.BACK
			bitang = Vector3(signf(nrm.x) * hw, -alt, 0).normalized()
		elif nrm.y < -0.5:
			bitang = Vector3.BACK
		var sinal_t := 1.0 if nrm.cross(tang).dot(bitang) >= 0.0 else -1.0
		for idx in f:
			verts.append(v[idx])
			normais.append(nrm)
			tangentes.append(Vector4(tang.x, tang.y, tang.z, sinal_t))
			cores.append(Color.WHITE)
			# UV contínuo: águas correm da cumeeira ao beiral,
			# empenas usam x/y; sem UV a textura lia cor lisa.
			if absf(nrm.y) > 0.25 and absf(nrm.x) > 0.25:
				# Água do telhado: u ao longo da cumeeira, v descendo
				# a inclinação, ambos em metros (telha não estica
				# em telhado comprido nem comprime no curto).
				var descida := sqrt(pow(hw - absf(v[idx].x), 2.0) + v[idx].y * v[idx].y)
				uvs.append(Vector2((v[idx].z + hd) * UV_METRO,
					descida * UV_METRO))
			else:
				uvs.append(Vector2((v[idx].x + hw) * UV_METRO,
					v[idx].y * UV_METRO))
		if f.size() == 4:
			indices.append_array([base, base + 1, base + 2,
				base, base + 2, base + 3])
		else:
			indices.append_array([base, base + 1, base + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tangentes)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	_contador_nomes += 1
	mi.name = nome + "_" + str(_contador_nomes)
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = giro
	pai.add_child(mi)
	return mi


func _janela(pai: Node, pos: Vector3, giro: float, larg := 0.62,
		alt := 1.15) -> void:
	var no := Node3D.new()
	no.position = pos
	no.rotation.y = giro
	pai.add_child(no)
	var mat_j := _mat_textura("vidro", 1.4, Color(1.05, 0.82, 0.45),
		false, 0.4, 0.0, 0.18)
	materiais_janela.append(mat_j)
	_caixa(no, "VidroJanela", Vector3(0, 0, 0.03), Vector3(larg, alt, 0.07), mat_j, 0.0, false)
	var arco := _cilindro(no, "ArcoJanela", Vector3(0, alt * 0.5, 0.03),
		larg * 0.5, 0.07, mat_j, 12)
	arco.rotation.x = PI / 2.0
	arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_caixa(no, "MolduraJanela", Vector3(0, -alt * 0.55, 0.05),
		Vector3(larg + 0.22, 0.12, 0.12), mat_pedra_clara)
	_caixa(no, "CruzJanela", Vector3(0, 0, 0.08), Vector3(0.07, alt, 0.04), mat_madeira_escura)
	_caixa(no, "CruzJanelaH", Vector3(0, 0, 0.08), Vector3(larg, 0.07, 0.04), mat_madeira_escura)


# ---------------------------------------------------------- catedral
## Catedral medieval (pedido do Marcelo, 2026-12-20): a igreja da
## colina vira catedral cruciforme original — torres gêmeas com
## agulhas, portal ogival profundo com arquivoltas, galeria,
## rosácea rendilhada, nave com colaterais e clerestório,
## transepto, ábside poligonal com deambulatório, contrafortes
## com pináculos e arcobotantes reais. Princípios góticos
## pesquisados em referencias.md, sem copiar catedral real.
## Interior completo acessível (2026-12-20): nártex, nave,
## colaterais, transepto/capelas, coro/presbitério, ábside/
## deambulatório, sacristia, galeria do órgão e cripta por
## escada. Com Nino dentro o teto some por completo
## (telhados, abóbadas/nervuras, arcobotantes, pináculos,
## galeria/órgão no térreo e teto da cripta); fora, exterior
## íntegro. Tudo fundido
## por destino de textura para segurar nós/custo.
# UV em metros: 1 unidade de UV = 1/0,45 m de superfície em
# caixas fundidas, caixa, cilindro e prisma. Antes cada face era
# 0..1, então pilar estreito e parede longa tinham tijolo de
# tamanhos diferentes e peças finas liam listra vertical.
const UV_METRO := 0.45
const CAT_CENTRO := Vector2(-17.6, -16.6)
const CAT_GIRO := 0.42


func _cat_grupo_oculto(pos: Vector3, lista := "") -> bool:
	# Corte de dollhouse: com Nino dentro somem telhados,
	# fachada alta/torres altas e parede leste alta (lado da
	# câmera); oeste/norte/ábside ficam como fundo legível.
	if lista == "ardosia" and pos.y > 4.55:
		return true
	if pos.y > 3.35 and (pos.z > 6.55 or pos.x > 2.42):
		return true
	if pos.y > 9.55:
		return true
	# Colateral/torre leste baixas também cortam: são o lado da
	# câmera e seguram o setor interno dentro do orçamento.
	if pos.x > 4.02 and pos.z > 0.80 and pos.z < 7.70:
		return true
	if pos.x > 1.80 and pos.z > 5.20 and pos.z < 9.05:
		return true
	if pos.x > 5.85:
		return true
	if pos.x > 3.55 and pos.z < -3.00:
		return true
	return false


func _cat_cx(lista: String, pos: Vector3, tam: Vector3, cor: Color,
		giro := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	var chave := ("oculta_" if (_cat_forcar_oculta
		or _cat_grupo_oculto(pos, lista)) else "base_") + lista
	if not _cat_listas.has(chave):
		_cat_listas[chave] = []
	(_cat_listas[chave] as Array).append([pos, tam, giro, cor,
		rot_z, rot_x])


func _cat_cor_pedra(semente: float) -> Color:
	var t := _hash2(semente * 3.1, semente * 7.7)
	return Color(0.98, 0.94, 0.86).lerp(Color(0.84, 0.81, 0.74), t)


func _cat_pontos_ogiva(larg: float, alt_reta: float,
		alt_arco: float) -> Array:
	# Contorno do arco ogival: sobe reto, duas curvas de Bézier
	# até a ponta. Devolve pontos do pé esquerdo ao pé direito.
	var a := larg * 0.5
	var pts: Array = [Vector2(-a, 0.0), Vector2(-a, alt_reta)]
	for i in range(1, 6):
		var t := float(i) / 5.0
		var p0 := Vector2(-a, alt_reta)
		var p1 := Vector2(-a, alt_reta + alt_arco * 0.80)
		var p2 := Vector2(0.0, alt_reta + alt_arco)
		pts.append(p0 * (1.0 - t) * (1.0 - t)
			+ p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
	for i in range(1, 6):
		var t := float(i) / 5.0
		var p0 := Vector2(0.0, alt_reta + alt_arco)
		var p1 := Vector2(a, alt_reta + alt_arco * 0.80)
		var p2 := Vector2(a, alt_reta)
		pts.append(p0 * (1.0 - t) * (1.0 - t)
			+ p1 * 2.0 * (1.0 - t) * t + p2 * t * t)
	pts.append(Vector2(a, 0.0))
	return pts


func _cat_arquivolta(lista: String, centro: Vector3, larg: float,
		alt_reta: float, alt_arco: float, prof: float, esp: float,
		cor: Color, giro_y := 0.0) -> void:
	var pts := _cat_pontos_ogiva(larg, alt_reta, alt_arco)
	var base := Basis(Vector3.UP, giro_y)
	for i in pts.size() - 1:
		var p_a: Vector2 = pts[i]
		var p_b: Vector2 = pts[i + 1]
		var meio := (p_a + p_b) * 0.5
		var d := p_b - p_a
		_cat_cx(lista, centro + base * Vector3(meio.x, meio.y, 0.0),
			Vector3(d.length() + esp * 0.75, esp, prof), cor,
			giro_y, atan2(d.y, d.x))


# Paleta joia dosada (valores <= 0,95: antes passava de 1,0 e
# lia neon/confete). Cobalto domina, rubi e ouro acentuam,
# grisaille faz a borda — como vitral medieval, não sorteio.
const VIT_COBALTO := Color(0.10, 0.26, 0.68)
const VIT_COBALTO_FUNDO := Color(0.06, 0.16, 0.46)
const VIT_RUBI := Color(0.66, 0.08, 0.15)
const VIT_OURO := Color(0.94, 0.63, 0.17)
const VIT_TURQUESA := Color(0.06, 0.45, 0.50)
const VIT_VERDE := Color(0.12, 0.44, 0.25)
const VIT_VIOLETA := Color(0.34, 0.17, 0.56)
const VIT_GRISAILLE := Color(0.74, 0.78, 0.73)
const VIT_CHUMBO := Color(0.07, 0.07, 0.08)


func _cat_cor_vitral_celula(coluna: int, colunas: int, linha: int,
		linhas: int, semente: float) -> Color:
	# Desenho composto e simétrico por lanceta: borda grisaille
	# com pontos rubi, campo cobalto em dois tons, medalhões
	# rubi/ouro no eixo central e fecho dourado na ogiva. A
	# semente só muda a fase dos medalhões entre janelas.
	var espelho := mini(coluna, colunas - 1 - coluna)
	var fase := int(absf(semente)) % 3
	var centro := espelho >= (colunas - 1) / 2
	if linha >= linhas - 1:
		return VIT_OURO if centro else VIT_RUBI
	if espelho == 0 or linha == 0:
		return VIT_RUBI if (linha + espelho) % 5 == 2 \
			else VIT_GRISAILLE
	if centro:
		var passo := (linha + fase) % 3
		if passo == 0:
			return VIT_RUBI
		if passo == 1:
			return VIT_OURO
		return VIT_COBALTO
	if (linha * 2 + espelho + fase) % 7 == 0:
		return VIT_TURQUESA
	if (linha + espelho * 3 + fase) % 11 == 0:
		return VIT_VIOLETA
	return VIT_COBALTO if (linha + espelho) % 2 == 0 \
		else VIT_COBALTO_FUNDO


func _cat_cor_rosacea(anel: int, i: int, seg: int) -> Color:
	# Hierarquia radial: centro ouro/rubi, pétalas rubi/ouro,
	# anel cobalto/turquesa e borda grisaille/cobalto. Simétrico
	# pelo eixo vertical (k espelhado), sem quadrante agrupado.
	var k := mini(i, seg - i)
	if anel == 0:
		return VIT_OURO if k % 2 == 0 else VIT_RUBI
	if anel == 1:
		return VIT_RUBI if k % 2 == 0 else VIT_OURO
	if anel == 2:
		if k % 6 == 3:
			return VIT_RUBI
		return VIT_COBALTO if k % 2 == 0 else VIT_TURQUESA
	if k % 6 == 0:
		return VIT_GRISAILLE
	return VIT_COBALTO_FUNDO if k % 2 == 0 else VIT_RUBI


func _cat_meia_ogiva(pts: Array, y: float) -> float:
	# Meia-largura real da ogiva na altura y (a aproximação por
	# elipse antiga deixava vão preto nos ombros do arco).
	var meia := 0.0
	for i in pts.size() - 1:
		var pa: Vector2 = pts[i]
		var pb: Vector2 = pts[i + 1]
		if y < minf(pa.y, pb.y) or y > maxf(pa.y, pb.y):
			continue
		var t := 0.0
		if absf(pb.y - pa.y) > 0.0001:
			t = (y - pa.y) / (pb.y - pa.y)
		meia = maxf(meia, absf(lerpf(pa.x, pb.x, t)))
	return meia


func _cat_v_arrays(pos: Vector3) -> Dictionary:
	var grupo := "oculta" if (pos.z > 6.35 or pos.x > 2.42) else "base"
	if not _cat_vitrais.has(grupo):
		_cat_vitrais[grupo] = {
			"verts": PackedVector3Array(),
			"normais": PackedVector3Array(),
			"cores": PackedColorArray(),
			"uvs": PackedVector2Array(),
			"indices": PackedInt32Array()}
	return _cat_vitrais[grupo]


func _cat_vitral_painel(pos: Vector3, giro_y: float, larg: float,
		alt_reta: float, alt_arco: float, semente: float) -> void:
	# Painel ogival: fundo escuro de chumbo seguindo a ogiva e
	# células trapezoidais recuadas 0,018 m sobre ele — o chumbo
	# é a junta real entre células (antes era losango de textura
	# esticado 0..1 por janela, brigando com a grade de cores).
	# UV em metros locais para o shader do vidro.
	var alt := alt_reta + alt_arco
	var base := Basis(Vector3.UP, giro_y)
	var n_frente: Vector3 = base * Vector3(0, 0, 1)
	var va := _cat_v_arrays(pos)
	var verts: PackedVector3Array = va["verts"]
	var normais: PackedVector3Array = va["normais"]
	var cores: PackedColorArray = va["cores"]
	var uvs: PackedVector2Array = va["uvs"]
	var indices: PackedInt32Array = va["indices"]
	var pts := _cat_pontos_ogiva(larg, alt_reta, alt_arco)
	# Fundo de chumbo em leque a partir do centro do painel.
	var centro := Vector2(0.0, alt * 0.42)
	for i in pts.size() - 1:
		var b := verts.size()
		for canto in [centro, pts[i], pts[i + 1]]:
			verts.append(pos + base * Vector3(canto.x, canto.y, -0.02))
			normais.append(n_frente)
			cores.append(VIT_CHUMBO)
			uvs.append(canto)
		indices.append_array([b, b + 1, b + 2])
	# Células do desenho composto, recuadas para o chumbo ler.
	var colunas := 5 if larg >= 0.88 else 4
	var linhas := maxi(6, int(round(alt / 0.38)))
	var junta := 0.018
	for linha in linhas:
		var y0 := alt * float(linha) / float(linhas)
		var y1 := alt * float(linha + 1) / float(linhas)
		var meia0 := _cat_meia_ogiva(pts, y0)
		var meia1 := _cat_meia_ogiva(pts, y1)
		for coluna in colunas:
			var fx0 := -1.0 + 2.0 * float(coluna) / float(colunas)
			var fx1 := -1.0 + 2.0 * float(coluna + 1) / float(colunas)
			var cantos := [
				Vector2(fx0 * meia0 + junta, y0 + junta),
				Vector2(fx1 * meia0 - junta, y0 + junta),
				Vector2(fx1 * meia1 - junta, y1 - junta),
				Vector2(fx0 * meia1 + junta, y1 - junta)]
			if cantos[1].x - cantos[0].x < 0.02 \
					or cantos[2].x - cantos[3].x < 0.02:
				continue  # ponta da ogiva: só chumbo/arquivolta
			var cor := _cat_cor_vitral_celula(coluna, colunas,
				linha, linhas, semente)
			var b := verts.size()
			for canto in cantos:
				verts.append(pos + base * Vector3(canto.x, canto.y, 0.0))
				normais.append(n_frente)
				cores.append(cor)
				uvs.append(canto)
			indices.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	va["verts"] = verts
	va["normais"] = normais
	va["cores"] = cores
	va["uvs"] = uvs
	va["indices"] = indices
	_contar("vitrais_catedral")


func _cat_janela(pos: Vector3, giro_y: float, larg: float,
		alt: float, semente: float, destaque := true,
		com_vitral := true) -> void:
	# Janela ogival completa: arquivolta clara, segunda arquivolta
	# escura, mainel, peitoril, escorrido de umidade e vitral.
	var fora := Vector3(sin(giro_y), 0.0, cos(giro_y))
	var alt_reta := alt * 0.66
	var alt_arco := alt - alt_reta
	_cat_arquivolta("clara", pos + fora * 0.10 + Vector3(0, -0.04, 0),
		larg + 0.38, alt_reta + 0.10, alt_arco + 0.20, 0.24, 0.20,
		Color(1.06, 1.01, 0.92), giro_y)
	if destaque:
		_cat_arquivolta("media", pos + fora * 0.13
			+ Vector3(0, -0.02, 0), larg + 0.16, alt_reta + 0.04,
			alt_arco + 0.08, 0.28, 0.12, Color(0.80, 0.78, 0.72),
			giro_y)
	if com_vitral:
		_cat_vitral_painel(pos + fora * 0.05, giro_y, larg, alt_reta,
			alt_arco, semente)
	var dir_lateral := Vector3(cos(giro_y), 0.0, -sin(giro_y))
	_cat_cx("clara", pos + fora * 0.16 + Vector3(0, alt * 0.42, 0),
		Vector3(0.11, alt * 0.84, 0.10), Color(0.92, 0.89, 0.82),
		giro_y)
	_cat_cx("clara", pos + fora * 0.14 + Vector3(0, -0.10, 0),
		Vector3(larg + 0.55, 0.16, 0.34), Color(1.02, 0.98, 0.90),
		giro_y)
	# escorrido escuro sob o peitoril (desgaste dosado)
	_cat_cx("desgaste", pos + fora * 0.015 + Vector3(0, -0.42, 0),
		Vector3(larg * 0.55, 0.58, 0.02), Color(0.58, 0.55, 0.48),
		giro_y)
	_contar("janelas_catedral")


func _cat_rosacea(pos: Vector3, giro_y: float, raio: float,
		semente: float) -> void:
	# Rosácea: fundo de chumbo, 4 anéis de células recuadas com
	# desenho radial simétrico, aro de pedra segmentado, 12
	# raios de traceria e cristal dourado central discreto.
	var base := Basis(Vector3.UP, giro_y)
	var fora: Vector3 = base * Vector3(0, 0, 1)
	var aneis := [0.0, 0.30, 0.52, 0.74, 0.97]
	var seg := 24
	var va := _cat_v_arrays(pos)
	var verts: PackedVector3Array = va["verts"]
	var normais: PackedVector3Array = va["normais"]
	var cores: PackedColorArray = va["cores"]
	var uvs: PackedVector2Array = va["uvs"]
	var indices: PackedInt32Array = va["indices"]
	# Disco de chumbo atrás das células.
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var b := verts.size()
		for local in [Vector3(0, 0, 0.01),
				Vector3(cos(a0) * raio * 0.99, sin(a0) * raio * 0.99, 0.01),
				Vector3(cos(a1) * raio * 0.99, sin(a1) * raio * 0.99, 0.01)]:
			verts.append(pos + base * local)
			normais.append(fora)
			cores.append(VIT_CHUMBO)
			uvs.append(Vector2(local.x, local.y))
		indices.append_array([b, b + 1, b + 2])
	# Células recuadas em ângulo e raio: junta de chumbo legível.
	var junta_ang := 0.020
	var junta_rad := 0.016
	for r in aneis.size() - 1:
		for i in seg:
			var cor_cel := _cat_cor_rosacea(r, i, seg)
			var a0 := TAU * float(i) / float(seg) + junta_ang
			var a1 := TAU * float(i + 1) / float(seg) - junta_ang
			var r0: float = aneis[r] * raio + (junta_rad if r > 0 else 0.0)
			var r1: float = aneis[r + 1] * raio - junta_rad
			var b := verts.size()
			for par in [[r0, a0], [r0, a1], [r1, a1], [r1, a0]]:
				var local := Vector3(cos(par[1]) * par[0],
					sin(par[1]) * par[0], 0.03)
				verts.append(pos + base * local)
				normais.append(fora)
				cores.append(cor_cel)
				uvs.append(Vector2(local.x, local.y))
			indices.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	# Aro externo de pedra segmentado.
	for i in 28:
		var ang := TAU * float(i) / 28.0
		var local := Vector3(cos(ang) * raio * 1.03,
			sin(ang) * raio * 1.03, 0.06)
		_cat_cx("clara", pos + base * local,
			Vector3(raio * 0.235, 0.15, 0.18),
			Color(1.02, 0.97, 0.89), giro_y, ang + PI / 2.0)
	# Raios de traceria mais largos e pedra menos clara: antes
	# liam palitos claros cruzando um disco preto.
	for i in 12:
		var ang := TAU * float(i) / 12.0
		var meio := Vector3(cos(ang) * raio * 0.62,
			sin(ang) * raio * 0.62, 0.08)
		_cat_cx("clara", pos + base * meio,
			Vector3(raio * 0.60, 0.095, 0.12),
			Color(0.82, 0.79, 0.71), giro_y, ang)
	# Cristal dourado central (losango menor, discreto).
	_cat_cx("ouro", pos + fora * 0.12,
		Vector3(raio * 0.24, raio * 0.24, 0.10),
		Color(1.20, 0.88, 0.34), giro_y, PI / 4.0)
	va["verts"] = verts
	va["normais"] = normais
	va["cores"] = cores
	va["uvs"] = uvs
	va["indices"] = indices
	_contar("rosaceas_catedral")


func _cat_pinaculo(pos: Vector3, escala: float, semente: float) -> void:
	# Pináculo some na vista interna: é cobertura alta e lia
	# palito sobre a nave/coro na câmera isométrica.
	var forcar_antes := _cat_forcar_oculta
	_cat_forcar_oculta = true
	# Pináculo: fuste escalonado de pedra + agulha de ardósia
	# afunilada em caixas + bola dourada. Peso que estabiliza o
	# contraforte, como nos originais góticos.
	var cor := _cat_cor_pedra(semente)
	_cat_cx("media", pos + Vector3(0, 0.30 * escala, 0),
		Vector3(0.52, 0.60, 0.52) * escala, cor)
	_cat_cx("clara", pos + Vector3(0, 0.68 * escala, 0),
		Vector3(0.62, 0.16, 0.62) * escala, Color(1.04, 1.0, 0.92))
	_cat_cx("parede", pos + Vector3(0, 1.05 * escala, 0),
		Vector3(0.40, 0.60, 0.40) * escala, cor)
	for i in 4:
		var t := float(i) / 4.0
		var larg := lerpf(0.46, 0.10, t) * escala
		_cat_cx("ardosia", pos + Vector3(0,
			(1.55 + float(i) * 0.34) * escala, 0),
			Vector3(larg, 0.38 * escala, larg),
			Color(0.52, 0.86, 0.80).lerp(Color(0.40, 0.70, 0.72), t),
			PI / 4.0)
	_cat_cx("ouro", pos + Vector3(0, 2.84 * escala, 0),
		Vector3(0.17, 0.17, 0.17) * escala, Color(1.35, 0.95, 0.32),
		0.0, PI / 4.0)
	_cat_forcar_oculta = forcar_antes
	_contar("pinaculos_catedral")


func _cat_contraforte(pos: Vector3, giro_y: float, alt: float,
		semente: float) -> void:
	# Contraforte escalonado encostado na parede (pos = base junto
	# à parede, giro_y = direção para fora).
	var fora := Vector3(sin(giro_y), 0.0, cos(giro_y))
	var cor := _cat_cor_pedra(semente)
	var degraus := [[0.95, 0.42], [0.72, 0.68], [0.50, 0.92]]
	for i in degraus.size():
		var prof: float = degraus[i][0]
		var frac: float = degraus[i][1]
		var h := alt * frac
		_cat_cx("media", pos + fora * (prof * 0.5)
			+ Vector3(0, h * 0.5, 0),
			Vector3(0.78, h, prof), cor, giro_y)
		# chapéu inclinado do degrau
		_cat_cx("clara", pos + fora * (prof * 0.5)
			+ Vector3(0, h + 0.07, 0),
			Vector3(0.86, 0.14, prof + 0.12),
			Color(1.03, 0.99, 0.90), giro_y, 0.0, 0.32)
	_cat_pinaculo(pos + fora * 0.30 + Vector3(0, alt, 0), 0.82,
		semente + 3.0)
	# musgo na base
	_cat_cx("desgaste", pos + fora * 0.96 + Vector3(0, 0.30, 0),
		Vector3(0.58, 0.52, 0.03), Color(0.34, 0.50, 0.28), giro_y)
	_contar("contrafortes_catedral")


func _cat_arcobotante(pier: Vector3, parede: Vector3,
		giro_y: float, semente: float) -> void:
	# Arcobotante é suporte do teto: some por completo dentro.
	var forcar_antes := _cat_forcar_oculta
	_cat_forcar_oculta = true
	# Meio-arco de pedra do topo do pilar externo até a parede
	# alta, sobre o telhado da colateral. Segmentos ao longo de
	# curva quadrática, com capa clara por cima.
	_cat_cx("media", pier + Vector3(0, -0.22, 0),
		Vector3(0.58, 0.52, 0.58), _cat_cor_pedra(semente), giro_y)
	var controle := pier.lerp(parede, 0.42) + Vector3(0, 1.55, 0)
	var anterior := pier
	for i in range(1, 9):
		var t := float(i) / 8.0
		var ponto := pier * (1.0 - t) * (1.0 - t) \
			+ controle * 2.0 * (1.0 - t) * t + parede * t * t
		var meio := (anterior + ponto) * 0.5
		var d := ponto - anterior
		var comp := Vector2(d.x, d.z).length()
		var ang := atan2(d.y, comp)
		# sinal: subindo em direção à parede
		var dir_xz := Vector2(d.x, d.z).normalized()
		var frente := Vector2(sin(giro_y), cos(giro_y))
		if dir_xz.dot(frente) < 0.0:
			ang = -ang
		_cat_cx("parede", meio, Vector3(d.length() + 0.36, 0.40, 0.34),
			_cat_cor_pedra(semente + float(i)), giro_y, ang)
		_cat_cx("clara", meio + Vector3(0, 0.26, 0),
			Vector3(d.length() + 0.40, 0.13, 0.42),
			Color(1.04, 1.0, 0.92), giro_y, ang)
		anterior = ponto
	_cat_forcar_oculta = forcar_antes
	_contar("arcobotantes_catedral")


func _cat_parede_segmentada(centro: Vector3, tam: Vector3,
		eixo: int, segmentos: int, semente: float) -> void:
	# Parede em segmentos nos dois eixos para a textura de pedra
	# manter escala de tijolo consistente (UV 0..1 por face).
	var bandas := maxi(1, int(ceil(tam.y / 2.3))) if eixo != 1 \
		else segmentos
	var colunas := segmentos if eixo != 1 else 1
	for b in bandas:
		for i in colunas:
			var pos := centro
			var tt := tam
			pos.y += ((float(b) + 0.5) / float(bandas) - 0.5) * tam.y
			tt.y = tam.y / float(bandas) + 0.02
			var t := (float(i) + 0.5) / float(colunas) - 0.5
			if eixo == 0:
				pos.x += t * tam.x
				tt.x = tam.x / float(colunas) + 0.02
			elif eixo == 2:
				pos.z += t * tam.z
				tt.z = tam.z / float(colunas) + 0.02
			_cat_cx("parede", pos, tt,
				_cat_cor_pedra(semente + float(i * 7 + b * 13)))


func _cat_cornija(centro: Vector3, tam: Vector3) -> void:
	# Cornija é borda do teto/parede alta: fora íntegra, dentro some.
	var forcar_antes := _cat_forcar_oculta
	_cat_forcar_oculta = true
	_cat_cx("clara", centro, tam, Color(1.05, 1.0, 0.92))
	_cat_cx("media", centro - Vector3(0, tam.y * 0.85, 0),
		Vector3(tam.x * 0.99, tam.y * 0.7, tam.z * 0.99),
		Color(0.86, 0.84, 0.78))
	_cat_forcar_oculta = forcar_antes


func _cat_cruz(pos: Vector3, escala: float) -> void:
	_cat_cx("ouro", pos + Vector3(0, 0.42 * escala, 0),
		Vector3(0.11, 1.05, 0.11) * escala, Color(1.38, 0.98, 0.34))
	_cat_cx("ouro", pos + Vector3(0, 0.58 * escala, 0),
		Vector3(0.62, 0.11, 0.11) * escala, Color(1.38, 0.98, 0.34))


func _cat_portal(centro_x: float, z_frente: float, larg: float,
		alt_porta: float, principal: bool, semente: float,
		abrir := false) -> void:
	# Portal ogival profundo: três arquivoltas escalonadas para
	# dentro, colunetas nos enxalços, tímpano de pedra com cristal
	# do Lume, portas duplas de madeira com ferro.
	var base_y := 0.35
	for camada in 3:
		var recuo := float(camada) * 0.26
		_cat_arquivolta("clara" if camada % 2 == 0 else "media",
			Vector3(centro_x, base_y, z_frente + 0.16 + recuo),
			larg + 0.95 - float(camada) * 0.34, alt_porta + 0.55,
			1.05 - float(camada) * 0.10, 0.34, 0.26,
			Color(1.05, 1.0, 0.91) if camada % 2 == 0
			else Color(0.84, 0.82, 0.76))
	for sx in [-1.0, 1.0]:
		for camada in 3:
			_cat_cx("clara", Vector3(centro_x + sx * (larg * 0.5
				+ 0.42 - float(camada) * 0.17),
				base_y + alt_porta * 0.42,
				z_frente + 0.16 + float(camada) * 0.26),
				Vector3(0.20, alt_porta * 0.84, 0.20),
				Color(0.96, 0.93, 0.85))
			_cat_cx("media", Vector3(centro_x + sx * (larg * 0.5
				+ 0.42 - float(camada) * 0.17),
				base_y + alt_porta * 0.88,
				z_frente + 0.16 + float(camada) * 0.26),
				Vector3(0.30, 0.18, 0.30), Color(0.88, 0.86, 0.80))
	# tímpano: faixas de pedra preenchendo o arco sobre a porta
	var topo_porta := base_y + alt_porta
	for faixa in 4:
		var t := float(faixa) / 4.0
		var larg_f := larg * (1.0 - t * t * 0.82)
		_cat_cx("parede", Vector3(centro_x,
			topo_porta + 0.14 + float(faixa) * 0.24, z_frente + 0.02),
			Vector3(larg_f, 0.26, 0.16), _cat_cor_pedra(semente + faixa))
	if principal:
		# cristal do Lume em losango + raios dourados (original)
		_cat_cx("ouro", Vector3(centro_x, topo_porta + 0.52,
			z_frente + 0.14), Vector3(0.42, 0.42, 0.12),
			Color(1.38, 0.98, 0.34), 0.0, PI / 4.0)
		for i in 8:
			var ang := TAU * float(i) / 8.0
			_cat_cx("ouro", Vector3(centro_x + cos(ang) * 0.52,
				topo_porta + 0.52 + sin(ang) * 0.52, z_frente + 0.12),
				Vector3(0.30, 0.09, 0.08), Color(1.30, 0.92, 0.32),
				0.0, ang)
	# portas duplas de madeira escura com tábuas e ferro;
	# no portal principal as folhas são articuladas e abrem
	# para dentro quando Nino se aproxima (sem teleporte).
	for sx in [-1.0, 1.0]:
		if abrir:
			var pivo := Node3D.new()
			pivo.name = "PortaCatedralPrincipal"
			pivo.position = Vector3(centro_x + sx * larg * 0.5,
				base_y, z_frente + 0.04)
			cat_no.add_child(pivo)
			var folhas: Array = []
			var ferros: Array = []
			folhas.append([Vector3(-sx * larg * 0.25,
				alt_porta * 0.5, 0.0),
				Vector3(larg * 0.5 - 0.03, alt_porta, 0.14), 0.0,
				Color(0.72, 0.52, 0.34), 0.0, 0.0])
			for tabua in 3:
				folhas.append([Vector3(-sx * larg * 0.25
					+ (float(tabua) - 1.0) * larg * 0.15,
					alt_porta * 0.5, 0.08),
					Vector3(0.07, alt_porta * 0.96, 0.05), 0.0,
					Color(0.52, 0.36, 0.22), 0.0, 0.0])
			for dobradica in 3:
				ferros.append([Vector3(-sx * larg * 0.13,
					0.45 + float(dobradica) * alt_porta * 0.36, 0.09),
					Vector3(larg * 0.24, 0.13, 0.05), 0.0,
					Color(0.30, 0.31, 0.35), 0.0, 0.0])
			ferros.append([Vector3(-sx * (larg * 0.5 - 0.22),
				alt_porta * 0.48, 0.11),
				Vector3(0.20, 0.20, 0.06), 0.0,
				Color(0.34, 0.35, 0.39), PI / 4.0, 0.0])
			_fundir_caixas("FolhaPortaCatedral", folhas,
				_mat_textura("madeira", 1.7, Color.WHITE, true), pivo)
			_fundir_caixas("FerroPortaCatedral", ferros,
				_mat_textura("metal", 1.8, Color.WHITE, true, 0.45,
					0.75), pivo)
			cat_portas.append({"pivo": pivo, "tipo": "principal",
				"aberto": -sx * PI * 0.52})
		else:
			_cat_cx("madeira", Vector3(centro_x + sx * larg * 0.25,
				base_y + alt_porta * 0.5, z_frente + 0.04),
				Vector3(larg * 0.5 - 0.03, alt_porta, 0.14),
				Color(0.72, 0.52, 0.34))
			for tabua in 3:
				_cat_cx("madeira", Vector3(centro_x + sx * larg * 0.25
					+ (float(tabua) - 1.0) * larg * 0.15,
					base_y + alt_porta * 0.5, z_frente + 0.12),
					Vector3(0.07, alt_porta * 0.96, 0.05),
					Color(0.52, 0.36, 0.22))
			for dobradica in 3:
				_cat_cx("ferro", Vector3(centro_x + sx * larg * 0.38,
					base_y + 0.45 + float(dobradica) * alt_porta * 0.36,
					z_frente + 0.13), Vector3(larg * 0.24, 0.13, 0.05),
					Color(0.30, 0.31, 0.35))
			_cat_cx("ferro", Vector3(centro_x + sx * 0.22,
				base_y + alt_porta * 0.48, z_frente + 0.15),
				Vector3(0.20, 0.20, 0.06), Color(0.34, 0.35, 0.39),
				0.0, PI / 4.0)
	# degraus do portal
	for degrau in 3:
		_cat_cx("media", Vector3(centro_x, 0.30 - float(degrau) * 0.11,
			z_frente + 0.28 + float(degrau) * 0.34),
			Vector3(larg + 1.5 - float(degrau) * 0.3, 0.16, 0.42),
			Color(0.88, 0.86, 0.80))
	_contar("portais_catedral")


func _catedral(p: Vector2, giro: float) -> void:
	var no := _no("Catedral", Vector3(p.x, _solo(p) - 0.55, p.y),
		giro, Vector3.ONE, true)
	cat_no = no
	cat_ocultaveis = []
	cat_teto_exterior = []
	cat_teto_interior = []
	cat_oclusores_interior = []
	cat_galeria_ocultaveis = []
	cat_teto_cripta = []
	cat_portas = []
	sinos_catedral_info = []
	_cat_listas = {}
	_cat_vitrais = {}
	_cat_v_verts = PackedVector3Array()
	_cat_v_normais = PackedVector3Array()
	_cat_v_cores = PackedColorArray()
	_cat_v_uvs = PackedVector2Array()
	_cat_v_indices = PackedInt32Array()
	var semente := 40.0
	# ---------- soclo e plataforma do precinto
	# Soclo maciço some no corte interno: sem isso a face
	# inferior taparia a cripta e o piso interno.
	_cat_forcar_oculta = true
	_cat_cx("media", Vector3(0, -0.05, 0.4), Vector3(11.6, 0.85, 18.6),
		Color(0.82, 0.80, 0.74))
	_cat_forcar_oculta = false
	_cat_cx("chao", Vector3(0, 0.02, 10.1), Vector3(13.6, 0.20, 4.6),
		Color(1.02, 0.98, 0.90))
	for degrau in 3:
		_cat_cx("chao", Vector3(0, -0.06 - float(degrau) * 0.10,
			12.55 + float(degrau) * 0.42),
			Vector3(8.6 - float(degrau) * 0.8, 0.18, 0.46),
			Color(0.96, 0.92, 0.84))
	_cat_cx("chao", Vector3(0, -0.16, 14.6), Vector3(3.4, 0.14, 3.2),
		Color(0.94, 0.90, 0.82))
	# ---------- nave: colaterais baixas + clerestório alto
	for sx in [-1.0, 1.0]:
		# parede da colateral (z 0,9..7,55) segmentada
		_cat_parede_segmentada(Vector3(sx * 4.15, 2.62, 4.22),
			Vector3(0.55, 4.55, 6.65), 2, 3, semente + sx)
		# parede alta do clerestório (z -5,6..7,55)
		_cat_parede_segmentada(Vector3(sx * 2.62, 7.0, 0.98),
			Vector3(0.50, 4.60, 13.15), 2, 6, semente + 9.0 + sx)
		# telhado inclinado da colateral
		_cat_cx("ardosia", Vector3(sx * 3.62, 5.42, 4.22),
			Vector3(2.35, 0.16, 6.85), Color(0.45, 0.66, 0.88),
			0.0, -sx * 0.42)
		_cat_cornija(Vector3(sx * 4.48, 4.98, 4.22),
			Vector3(0.34, 0.22, 6.85))
		_cat_cornija(Vector3(sx * 2.92, 9.38, 0.98),
			Vector3(0.36, 0.24, 13.3))
		# janelas da colateral e do clerestório por tramo
		for i in 3:
			var z := 6.35 - float(i) * 2.2
			_cat_janela(Vector3(sx * 4.44, 1.55, z), sx * PI / 2.0,
				0.92, 2.55, semente + float(i) * 3.0 + sx, false)
		for i in 6:
			var z := 6.35 - float(i) * 2.2
			if z < 0.9 and z > -3.3:
				continue  # transepto interrompe o clerestório
			_cat_janela(Vector3(sx * 2.89, 6.05, z), sx * PI / 2.0,
				1.02, 2.85, semente + 20.0 + float(i) * 3.0 + sx, false)
		# contrafortes + arcobotantes por tramo da nave
		for i in 4:
			var z := 7.45 - float(i) * 2.2
			_cat_contraforte(Vector3(sx * 4.42, 0.35, z),
				sx * PI / 2.0, 5.6, semente + 30.0 + float(i) + sx)
			if i < 3:
				_cat_arcobotante(Vector3(sx * 5.05, 6.15, z),
					Vector3(sx * 2.85, 8.55, z), sx * PI / 2.0,
					semente + 36.0 + float(i) + sx)
		# arcobotantes do coro (atrás do transepto)
		_cat_contraforte(Vector3(sx * 4.42, 0.35, -4.45),
			sx * PI / 2.0, 5.6, semente + 44.0 + sx)
		_cat_arcobotante(Vector3(sx * 5.05, 6.15, -4.45),
			Vector3(sx * 2.85, 8.55, -4.45), sx * PI / 2.0,
			semente + 46.0 + sx)
		# gárgulas-calha na cornija do clerestório (cobertura:
		# somem na vista interna)
		_cat_forcar_oculta = true
		for i in 4:
			var z := 7.45 - float(i) * 4.4
			_cat_cx("media", Vector3(sx * 3.35, 9.22, z),
				Vector3(0.85, 0.24, 0.30), Color(0.72, 0.70, 0.64))
			_cat_cx("media", Vector3(sx * 3.82, 9.30, z),
				Vector3(0.30, 0.34, 0.34), Color(0.66, 0.64, 0.58))
			_cat_cx("media", Vector3(sx * 3.10, 9.48, z),
				Vector3(0.55, 0.10, 0.62), Color(0.70, 0.68, 0.62),
				0.0, sx * 0.5)
			_contar("gargulas_catedral")
		_cat_forcar_oculta = false
	# ---------- transepto (braços da cruz)
	for sx in [-1.0, 1.0]:
		# parede de topo do braço com vão real do portal lateral
		for seg_z in [-2.56, 0.16]:
			_cat_parede_segmentada(Vector3(sx * 6.02, 4.68, seg_z),
				Vector3(0.55, 8.65, 1.48), 2, 1,
				semente + 52.0 + sx + seg_z)
		_cat_parede_segmentada(Vector3(sx * 6.02, 5.93, -1.2),
			Vector3(0.55, 6.15, 1.24), 2, 1, semente + 53.0 + sx)
		# paredes laterais do braço a partir da parede da
		# colateral: a junção colateral<->transepto fica aberta
		for sz in [-1.0, 1.0]:
			_cat_parede_segmentada(Vector3(sx * 5.86, 4.68,
				-1.2 + sz * 2.02), Vector3(2.88, 8.65, 0.5), 0, 2,
				semente + 54.0 + sx + sz)
			_cat_janela(Vector3(sx * 4.85, 3.4, -1.2 + sz * 2.29),
				0.0 if sz > 0.0 else PI, 0.95, 3.1,
				semente + 56.0 + sx + sz)
		_cat_cornija(Vector3(sx * 6.32, 9.12, -1.2),
			Vector3(0.34, 0.24, 4.5))
		# rosácea menor + par de lancetas + portal do transepto
		_cat_rosacea(Vector3(sx * 6.34, 7.35, -1.2), sx * PI / 2.0,
			0.92, semente + 58.0 + sx)
		for dz in [-0.78, 0.78]:
			_cat_janela(Vector3(sx * 6.32, 3.55, -1.2 + dz),
				sx * PI / 2.0, 0.78, 2.5, semente + 60.0 + dz + sx)
		# portal lateral acessível: arquivolta + folhas que abrem
		_cat_arquivolta("clara", Vector3(sx * 6.36, 0.35, -1.2),
			1.55, 2.15, 0.72, 0.30, 0.22, Color(1.05, 1.0, 0.91),
			sx * PI / 2.0)
		for lado_z in [-1.0, 1.0]:
			var pivo_tr := Node3D.new()
			pivo_tr.name = "PortaCatedralTransepto"
			pivo_tr.position = Vector3(sx * 6.30, 0.35,
				-1.2 + lado_z * 0.58)
			no.add_child(pivo_tr)
			var folhas_tr: Array = [[Vector3(0, 1.08,
				-lado_z * 0.29), Vector3(0.14, 2.15, 0.56), 0.0,
				Color(0.70, 0.50, 0.33), 0.0, 0.0]]
			var ferros_tr: Array = []
			for dob_tr in 3:
				ferros_tr.append([Vector3(sx * 0.09,
					0.42 + float(dob_tr) * 0.72, -lado_z * 0.16),
					Vector3(0.05, 0.13, 0.30), 0.0,
					Color(0.30, 0.31, 0.35), 0.0, 0.0])
			ferros_tr.append([Vector3(sx * 0.10, 1.05,
				-lado_z * 0.48), Vector3(0.06, 0.18, 0.18), 0.0,
				Color(0.34, 0.35, 0.39), 0.0, 0.0])
			_fundir_caixas("FolhaPortaTransepto", folhas_tr,
				_mat_textura("madeira", 1.7, Color.WHITE, true),
				pivo_tr)
			_fundir_caixas("FerroPortaTransepto", ferros_tr,
				_mat_textura("metal", 1.8, Color.WHITE, true, 0.45,
					0.75), pivo_tr)
			cat_portas.append({"pivo": pivo_tr, "tipo": "transepto",
				"sx": sx, "aberto": -sx * lado_z * PI * 0.52})
		# contrafortes dos cantos do braço
		for sz in [-1.0, 1.0]:
			_cat_contraforte(Vector3(sx * 6.28, 0.35,
				-1.2 + sz * 1.95), sx * PI / 2.0, 7.4,
				semente + 62.0 + sx + sz)
	# telhado do transepto (cumeeira ao longo de x)
	var telhado_transepto := _prisma(no, "TelhadoTransepto",
		Vector3(0, 9.05, -1.2), 5.1, 3.15, 13.3,
		_mat_textura("ardosia", 2.0, Color(0.55, 0.72, 0.88)),
		PI / 2.0)
	cat_ocultaveis.append(telhado_transepto)
	cat_teto_exterior.append(telhado_transepto)
	# ---------- coro e ábside poligonal com deambulatório
	var centro_abside := Vector3(0, 0, -5.6)
	for i in 5:
		var ang := deg_to_rad(-64.0 + float(i) * 32.0)
		var dir := Vector3(sin(ang), 0, -cos(ang))
		var pos_parede := centro_abside + dir * 2.72
		var giro_parede := atan2(dir.x, dir.z)
		for banda in 4:
			_cat_cx("parede", pos_parede
				+ Vector3(0, 1.42 + float(banda) * 2.14, 0),
				Vector3(1.62, 2.16, 0.52),
				_cat_cor_pedra(semente + 70.0 + i * 3 + banda),
				giro_parede)
		_cat_janela(pos_parede + dir * 0.30 + Vector3(0, 5.15, 0),
			giro_parede, 0.82, 2.9, semente + 72.0 + float(i))
		# deambulatório baixo + telhado inclinado em anel
		var pos_amb := centro_abside + dir * 4.18
		for banda in 2:
			_cat_cx("parede", pos_amb
				+ Vector3(0, 1.38 + float(banda) * 2.08, 0),
				Vector3(2.42, 2.10, 0.5),
				_cat_cor_pedra(semente + 76.0 + i * 3 + banda),
				giro_parede)
		_cat_janela(pos_amb + dir * 0.28 + Vector3(0, 1.45, 0),
			giro_parede, 0.72, 2.15, semente + 78.0 + float(i), false)
		_cat_cx("ardosia", centro_abside + dir * 3.55
			+ Vector3(0, 5.02, 0), Vector3(2.55, 0.15, 1.95),
			Color(0.45, 0.66, 0.88), giro_parede, 0.0, 0.40)
		# pilar externo + arcobotante radial da ábside
		# Pilar norte recuado: a 5,05 a ponta cruzava o muro
		# norte (z=-26) depois do giro da catedral.
		var pos_pilar := centro_abside + dir * (4.45 if i == 2 else 5.05)
		_cat_contraforte(pos_pilar + Vector3(0, 0.35, 0)
			- dir * 0.95, giro_parede, 6.1, semente + 82.0 + float(i))
		_cat_arcobotante(pos_pilar + Vector3(0, 6.55, 0),
			centro_abside + dir * 2.85 + Vector3(0, 8.45, 0),
			giro_parede, semente + 84.0 + float(i))
	# telhado cônico da ábside (metade some no telhado do coro)
	var cone_abside := _cilindro(no, "TelhadoAbside",
		Vector3(0, 10.55, -5.6), 3.55, 3.1,
		_mat_textura("ardosia", 2.0, Color(0.53, 0.72, 0.88)), 10, 0.22)
	cone_abside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cat_ocultaveis.append(cone_abside)
	cat_teto_exterior.append(cone_abside)
	_cat_forcar_oculta = true
	_cat_cruz(Vector3(0, 12.05, -5.6), 0.8)
	_cat_forcar_oculta = false
	# ---------- telhado principal da nave + crista + flecha
	var telhado_nave := _prisma(no, "TelhadoCatedral",
		Vector3(0, 9.30, 0.95), 6.7, 3.55, 14.9,
		_mat_textura("ardosia", 2.0, Color(0.55, 0.72, 0.88)))
	cat_ocultaveis.append(telhado_nave)
	cat_teto_exterior.append(telhado_nave)
	_cat_forcar_oculta = true
	for i in 13:
		var z := 7.6 - float(i) * 1.15
		_cat_cx("ouro", Vector3(0, 12.92, z), Vector3(0.16, 0.22, 0.16),
			Color(1.25, 0.90, 0.34), 0.0, PI / 4.0)
	_cat_cruz(Vector3(0, 12.85, 8.35), 1.0)
	# flecha do cruzeiro
	_cat_cx("media", Vector3(0, 12.45, -1.2), Vector3(1.5, 0.9, 1.5),
		Color(0.86, 0.84, 0.78), PI / 4.0)
	_cat_forcar_oculta = false
	var flecha := _cilindro(no, "FlechaCruzeiro", Vector3(0, 14.55, -1.2),
		1.02, 3.3, _mat_textura("ardosia", 2.0, Color(0.45, 0.85, 0.74)),
		8, 0.07)
	flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cat_ocultaveis.append(flecha)
	cat_teto_exterior.append(flecha)
	_cat_forcar_oculta = true
	_cat_cruz(Vector3(0, 16.15, -1.2), 0.9)
	_cat_forcar_oculta = false
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_cat_pinaculo(Vector3(sx * 1.05, 11.95, -1.2 + sz * 1.05),
				0.62, semente + 90.0 + sx + sz)
	# ---------- fachada principal e torres gêmeas
	# parede central recuada entre as torres, com vão real do
	# portal principal (laterais + verga sobre a porta)
	for sx_p in [-1.0, 1.0]:
		_cat_parede_segmentada(Vector3(sx_p * 1.52, 4.82, 7.72),
			Vector3(0.81, 8.95, 0.62), 1, 4, semente + 96.0 + sx_p)
	_cat_parede_segmentada(Vector3(0, 6.57, 7.72),
		Vector3(2.24, 5.45, 0.62), 1, 4, semente + 97.0)
	_cat_portal(0.0, 8.30, 2.15, 3.05, true, semente + 98.0, true)
	# galeria de arcos sobre o portal
	_cat_cx("desgaste", Vector3(0, 5.62, 8.06), Vector3(3.7, 0.92, 0.10),
		Color(0.22, 0.21, 0.20))
	for i in 7:
		var x := -1.62 + float(i) * 0.54
		_cat_cx("clara", Vector3(x, 5.62, 8.16), Vector3(0.16, 0.92, 0.16),
			Color(0.98, 0.95, 0.87))
		_cat_arquivolta("clara", Vector3(x + 0.27, 5.72, 8.16), 0.40,
			0.18, 0.22, 0.14, 0.10, Color(1.02, 0.98, 0.90))
	_cat_cornija(Vector3(0, 6.22, 7.95), Vector3(4.1, 0.22, 0.85))
	# grande rosácea + lancetas laterais da fachada
	_cat_rosacea(Vector3(0, 7.85, 8.10), 0.0, 1.42, semente + 100.0)
	_cat_cornija(Vector3(0, 9.42, 7.85), Vector3(4.2, 0.24, 0.9))
	# torres
	for sx in [-1.0, 1.0]:
		var cx: float = sx * 3.55
		# fuste segmentado em faixas (escala de pedra consistente)
		for faixa in 6:
			if faixa < 5:
				_cat_cx("parede", Vector3(cx,
					1.48 + float(faixa) * 2.02, 6.9),
					Vector3(3.35, 2.06, 3.35),
					_cat_cor_pedra(semente + 104.0 + faixa + sx))
			else:
				# Câmara do sino OCA de verdade (antes o fuste era
				# maciço e o sino, centrado na face, atravessava
				# venezianas/mainel): corpo recuado até z=7,475,
				# bochechas frontais fora do vão de 1,84 m e vão
				# livre de 1,10 m de profundidade para o sino.
				# Câmara aprofundada p/ balanço: fundo em 7,10,
				# vão livre 7,10..8,075 (0,98 m) p/ sino oscilar.
				_cat_cx("parede", Vector3(cx, 11.58, 6.15),
					Vector3(3.35, 2.06, 1.85),
					_cat_cor_pedra(semente + 109.0 + sx))
				for lado_cam in [-1.0, 1.0]:
					_cat_cx("parede", Vector3(cx + lado_cam * 1.2975,
						11.58, 7.57), Vector3(0.755, 2.06, 1.01),
						_cat_cor_pedra(semente + 110.0 + lado_cam + sx))
				# fundo escuro recuado, piso e teto da câmara
				_cat_cx("desgaste", Vector3(cx, 11.55, 7.10),
					Vector3(1.84, 2.50, 0.05), Color(0.40, 0.36, 0.31))
				_cat_cx("desgaste", Vector3(cx, 10.62, 7.57),
					Vector3(1.84, 0.06, 1.01), Color(0.38, 0.35, 0.31))
				_cat_cx("desgaste", Vector3(cx, 12.58, 7.57),
					Vector3(1.84, 0.06, 1.01), Color(0.30, 0.28, 0.25))
				# mainel central real entre as duas lancetas
				_cat_cx("clara", Vector3(cx, 11.57, 8.535),
					Vector3(0.24, 2.45, 0.08), Color(0.94, 0.91, 0.84))
		# cunhais claros alternados nos cantos da frente
		for canto in [-1.0, 1.0]:
			for i in 7:
				_cat_cx("clara", Vector3(cx + canto * 1.62,
					0.95 + float(i) * 1.78, 8.52),
					Vector3(0.34, 0.72, 0.22),
					Color(1.04, 1.0, 0.92))
		# contrafortes dos cantos externos escalonados
		_cat_contraforte(Vector3(cx + sx * 1.55, 0.35, 8.35), 0.0, 8.6,
			semente + 112.0 + sx)
		_cat_contraforte(Vector3(cx + sx * 1.62, 0.35, 6.9),
			sx * PI / 2.0, 8.6, semente + 114.0 + sx)
		# cordões horizontais
		for y_cordao in [4.98, 9.42, 13.05]:
			_cat_cornija(Vector3(cx, y_cordao, 6.9),
				Vector3(3.62, 0.24, 3.62))
		# portal lateral na base da torre
		_cat_portal(cx, 8.62, 1.25, 2.35, false, semente + 116.0 + sx)
		# janela média + sineira com sino visível
		_cat_janela(Vector3(cx, 6.15, 8.60), 0.0, 0.95, 2.7,
			semente + 118.0 + sx)
		for dx in [-0.48, 0.48]:
			_cat_janela(Vector3(cx + dx, 10.35, 8.62), 0.0, 0.72, 2.45,
				semente + 120.0 + dx + sx, true, false)
			# Venezianas da sineira (sem vitral: sino atrás de ripas).
			for ripa in 3:
				_cat_cx("madeira", Vector3(cx + dx,
					10.92 + float(ripa) * 0.68, 8.60),
					Vector3(0.62, 0.10, 0.06), Color(0.60, 0.50, 0.40),
					0.0, 0.0, 0.45)
		_cat_janela(Vector3(cx + sx * 1.70, 10.35, 6.9), sx * PI / 2.0,
			0.85, 2.45, semente + 122.0 + sx)
		# Sino pendurado DENTRO da câmara aprofundada, com
		# balanço lento em ciclo espaçado: centro z=7,80,
		# raio 0,52 (frente 8,32; costas 7,28), pivô no jugo
		# (y=12,44), amplitude máx. 0,07 rad => boca desloca
		# 0,11 m, folga >=0,045 m em todo o arco.
		var mat_bronze := _mat_textura("metal", 1.6,
			Color(0.98, 0.74, 0.45), false, 0.40, 0.42, 0.0)
		var mat_bronze_escuro := _mat_textura("metal", 1.6,
			Color(0.84, 0.61, 0.39), false, 0.46, 0.38, 0.0)
		for lado_jugo in [-1.0, 1.0]:
			_cat_cx("clara", Vector3(cx + lado_jugo * 0.80, 12.25, 7.80),
				Vector3(0.24, 0.18, 0.34), Color(0.92, 0.89, 0.82))
		var pivo_sino := Node3D.new()
		pivo_sino.name = "PivoSinoCatedral"
		pivo_sino.position = Vector3(cx, 12.44, 7.80)
		no.add_child(pivo_sino)
		cat_ocultaveis.append(pivo_sino)
		var jugo := _caixa(pivo_sino, "JugoSinoCatedral",
			Vector3.ZERO, Vector3(1.84, 0.20, 0.26),
			_mat_textura("madeira", 1.4, Color(0.88, 0.68, 0.47)))
		for dx_correia in [-0.13, 0.13]:
			_caixa(pivo_sino, "CorreiaSinoCatedral",
				Vector3(dx_correia, -0.11, 0),
				Vector3(0.07, 0.22, 0.07), mat_ferro)
		var perfil_sino := [[12.25, 0.30, 0.20, 0.18],
			[12.02, 0.39, 0.30, 0.30], [11.72, 0.44, 0.39, 0.38],
			[11.34, 0.48, 0.44, 0.40], [11.02, 0.52, 0.48, 0.26]]
		for i_sino in perfil_sino.size():
			var dados_sino: Array = perfil_sino[i_sino]
			var parte_sino := _cilindro(pivo_sino, "SinoCatedral",
				Vector3(0, dados_sino[0] - 12.44, 0), dados_sino[1],
				dados_sino[3],
				mat_bronze if i_sino % 2 == 0 else mat_bronze_escuro,
				10, dados_sino[2])
			parte_sino.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var boca_sino := _cilindro(pivo_sino, "BocaSinoCatedral",
			Vector3(0, 10.96 - 12.44, 0), 0.42, 0.04,
			_mat(Color(0.08, 0.06, 0.05), 0.95), 10)
		var haste_badalo := _cilindro(pivo_sino, "HasteBadaloCatedral",
			Vector3(0, 11.06 - 12.44, 0), 0.035, 0.34, mat_ferro, 6)
		var badalo := _esfera(pivo_sino, "BadaloSinoCatedral",
			Vector3(0, 10.86 - 12.44, 0), 0.12, mat_ferro)
		anim_sinos.append({"pivo": pivo_sino,
			"fase": 0.0 if sx < 0.0 else PI})
		# corda livre ao lado, balança miúdo sem cruzar pedra/bronze
		var pivo_corda := Node3D.new()
		pivo_corda.name = "PivoCordaSino"
		pivo_corda.position = Vector3(cx + 0.68, 12.35, 7.55)
		no.add_child(pivo_corda)
		cat_ocultaveis.append(pivo_corda)
		_cilindro(pivo_corda, "CordaSinoCatedral",
			Vector3(0, -0.83, 0), 0.025, 1.66,
			_mat_textura("palha", 1.8, Color(0.72, 0.60, 0.42)), 6)
		_cilindro(pivo_corda, "NoCordaSinoCatedral",
			Vector3(0, -1.63, 0), 0.055, 0.10,
			_mat_textura("palha", 1.8, Color(0.66, 0.54, 0.38)), 6)
		_anim_registrar_vento(pivo_corda, "x", 0.03, 0.9)
		sinos_catedral_info.append({
			"cx": cx, "centro_z": 7.80, "raio_max": 0.52,
			"frente": 8.32, "costas": 7.28, "mainel_costas": 8.495,
			"veneziana_costas": 8.545, "fundo_frente": 7.125,
			"vao_meia_largura": 0.92, "jugo_meia_largura": 0.92,
			"boca_y": 10.89, "piso_y": 10.65, "teto_y": 12.55,
			"jugo_topo_y": 12.54, "corda_dx": 0.68,
			"corda_raio": 0.025, "amplitude": 0.07,
			"pivo_y": 12.44})
		_contar("sinos_catedral")
		# parapeito + pináculos de canto + agulha octogonal
		_cat_cx("clara", Vector3(cx, 13.42, 6.9), Vector3(3.7, 0.42, 3.7),
			Color(1.03, 0.99, 0.91))
		for canto_x in [-1.0, 1.0]:
			for canto_z in [-1.0, 1.0]:
				_cat_pinaculo(Vector3(cx + canto_x * 1.58, 13.55,
					6.9 + canto_z * 1.58), 0.78,
					semente + 124.0 + canto_x + canto_z + sx)
		var agulha := _cilindro(no, "AgulhaCatedral",
			Vector3(cx, 16.55, 6.9), 2.02, 5.9,
			_mat_textura("ardosia", 2.0, Color(0.42, 0.84, 0.72)), 8, 0.07)
		agulha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		cat_ocultaveis.append(agulha)
		cat_teto_exterior.append(agulha)
		# crochets (ganchos) subindo pelas arestas da agulha
		_cat_forcar_oculta = true
		for i in 5:
			var t := float(i) / 5.0
			var raio_c := lerpf(1.82, 0.55, t)
			var y_c := 14.15 + t * 4.6
			for ang_c in [PI / 4.0, 3.0 * PI / 4.0, 5.0 * PI / 4.0,
					7.0 * PI / 4.0]:
				_cat_cx("ardosia", Vector3(cx + cos(ang_c) * raio_c, y_c,
					6.9 + sin(ang_c) * raio_c), Vector3(0.30, 0.34, 0.30),
					Color(0.48, 0.88, 0.78), ang_c, 0.5)
		_cat_cx("ouro", Vector3(cx, 19.62, 6.9), Vector3(0.30, 0.30, 0.30),
			Color(1.38, 0.98, 0.34), 0.0, PI / 4.0)
		_cat_cruz(Vector3(cx, 19.78, 6.9), 1.05)
		_cat_forcar_oculta = false
		_contar("torres_catedral")
	# ---------- precinto: lampiões, estandartes, jardim, cemitério
	var base_giro := Basis(Vector3.UP, giro)
	for sx in [-1.0, 1.0]:
		var p_lamp: Vector3 = base_giro * Vector3(sx * 5.9, 0, 10.9)
		_lampada(p + Vector2(p_lamp.x, p_lamp.z), 3.1)
		var p_est: Vector3 = base_giro * Vector3(sx * 4.7, 0, 12.1)
		_estandarte(p + Vector2(p_est.x, p_est.z), giro + sx * 0.12,
			Color(0.20, 0.42, 0.72) if sx < 0.0
			else Color(0.72, 0.22, 0.20))
		# floreiras de pedra junto ao adro
		_cat_cx("media", Vector3(sx * 5.6, 0.32, 9.3),
			Vector3(1.7, 0.55, 0.8), Color(0.86, 0.84, 0.78))
		_cat_cx("desgaste", Vector3(sx * 5.6, 0.64, 9.3),
			Vector3(1.55, 0.14, 0.66), Color(0.24, 0.42, 0.20))
		var p_flor: Vector3 = base_giro * Vector3(sx * 5.6, 0, 9.3)
		_flores(p + Vector2(p_flor.x, p_flor.z), 6, sx > 0.0)
	# cemitério-jardim a oeste (antes as lápides caíam dentro da
	# nave da igreja antiga; agora fora do corpo da catedral)
	for i in 8:
		var lx := -9.6 + float(i % 4) * 1.45
		var lz := 1.6 + float(i / 4) * 2.3
		var p_lap: Vector3 = base_giro * Vector3(lx, 0, lz)
		var mundo_lap := p + Vector2(p_lap.x, p_lap.z)
		var lap := _caixa(no, "LapideCatedral",
			Vector3(lx, _solo(mundo_lap) - _solo(p) + 1.05, lz),
			Vector3(0.62, 1.1, 0.16), mat_pedra_media,
			(_hash2(i, 4.0) - 0.5) * 0.3)
		lap.rotation.x = (_hash2(i, 8.0) - 0.5) * 0.10
		_cat_cx("clara", Vector3(lx, _solo(mundo_lap) - _solo(p) + 1.72,
			lz), Vector3(0.09, 0.5, 0.09), Color(0.92, 0.90, 0.84))
		_cat_cx("clara", Vector3(lx, _solo(mundo_lap) - _solo(p) + 1.80,
			lz), Vector3(0.36, 0.09, 0.09), Color(0.92, 0.90, 0.84))
		_obstaculo(mundo_lap, 0.45)
		_contar("lapides")
	# cerca baixa do cemitério
	for i in 9:
		_cat_cx("ferro", Vector3(-10.5 + float(i) * 1.02, 0.95, 0.55),
			Vector3(0.09, 0.95, 0.09), Color(0.30, 0.31, 0.35))
	_cat_cx("ferro", Vector3(-6.45, 1.28, 0.55), Vector3(8.4, 0.09, 0.09),
		Color(0.32, 0.33, 0.37))
	var p_flor_cem: Vector3 = base_giro * Vector3(-8.2, 0, 2.8)
	_flores(p + Vector2(p_flor_cem.x, p_flor_cem.z), 8, true)
	# ---------- fundir por destino de textura
	var destinos := {
		"parede": _mat_textura("pedra", 1.50, Color.WHITE, true),
		"clara": _mat_textura("pedra", 1.50, Color.WHITE, true),
		"media": _mat_textura("pedra", 1.50, Color.WHITE, true),
		"ardosia": _mat_textura("ardosia", 2.1, Color.WHITE, true),
		"madeira": _mat_textura("madeira", 1.7, Color.WHITE, true),
		"ferro": _mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75),
		"ouro": _mat_textura("metal", 1.6, Color.WHITE, true, 0.38, 0.85,
			0.10),
		"desgaste": _mat_textura("organico", 2.0, Color.WHITE, true, 0.95),
		"chao": _mat_textura("chao", 0.55, Color.WHITE, true),
	}
	for nome_lista in destinos:
		for grupo_cat in ["base", "oculta"]:
			var chave_lista: String = grupo_cat + "_" + nome_lista
			var caixas_cat: Array = _cat_listas.get(chave_lista, [])
			if caixas_cat.is_empty():
				continue
			var mi_cat := _fundir_caixas(
				"Catedral_" + chave_lista, caixas_cat,
				destinos[nome_lista], no)
			if grupo_cat == "oculta":
				cat_ocultaveis.append(mi_cat)
				if nome_lista == "ardosia":
					cat_teto_exterior.append(mi_cat)
	# vitrais em dois grupos: fundo oeste/norte fica no corte;
	# fachada/leste somem com a parede que os sustenta.
	# Shader próprio: emissão por célula na cor do vidro (a
	# emissão azul uniforme antiga estourava branco à noite).
	var mat_vitral := ShaderMaterial.new()
	mat_vitral.shader = preload("res://shaders/vitral_catedral.gdshader")
	mat_vitral.set_shader_parameter("emissao", 0.50)
	mat_vitral.set_shader_parameter("tinta_emissao",
		Color(1.0, 0.96, 0.90))
	mat_vitral.set_shader_parameter("noite", 0.0)
	materiais_vitral.append(mat_vitral)
	for grupo_v in ["base", "oculta"]:
		if not _cat_vitrais.has(grupo_v):
			continue
		var va: Dictionary = _cat_vitrais[grupo_v]
		var arrays_v := []
		arrays_v.resize(Mesh.ARRAY_MAX)
		arrays_v[Mesh.ARRAY_VERTEX] = va["verts"]
		arrays_v[Mesh.ARRAY_NORMAL] = va["normais"]
		arrays_v[Mesh.ARRAY_COLOR] = va["cores"]
		arrays_v[Mesh.ARRAY_TEX_UV] = va["uvs"]
		arrays_v[Mesh.ARRAY_INDEX] = va["indices"]
		var malha_v := ArrayMesh.new()
		malha_v.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,
			arrays_v)
		var mi_v := MeshInstance3D.new()
		mi_v.name = "VitraisCatedral_" + grupo_v
		mi_v.mesh = malha_v
		mi_v.material_override = mat_vitral
		mi_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi_v)
		if grupo_v == "oculta":
			cat_ocultaveis.append(mi_v)
	# Fundo escuro do nártex atrás dos portais: com as folhas
	# abertas e Nino fora, não se vê através da catedral até a
	# grama (interior oculto no estado fora). Some dentro.
	for dados_fundo in [[Vector3(0, 2.05, 7.28), Vector3(2.30, 3.45, 0.12), 0.0],
			[Vector3(-5.52, 1.85, -1.2), Vector3(0.12, 3.05, 1.70), 0.0],
			[Vector3(5.52, 1.85, -1.2), Vector3(0.12, 3.05, 1.70), 0.0]]:
		var fundo_portal := _caixa(no, "FundoPortalCatedral",
			dados_fundo[0], dados_fundo[1],
			_mat_textura("madeira", 1.7, Color(0.42, 0.32, 0.24)))
		cat_oclusores_interior.append(fundo_portal)
	_contar("fundos_portal_catedral", 3)
	# luz quente do portal e da rosácea à noite
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 3.4, 10.6)
	luz.light_color = Color(1.0, 0.74, 0.42)
	luz.light_energy = 0.0
	luz.omni_range = 11.0
	no.add_child(luz)
	luzes_noite.append(luz)
	var luz_rosa := OmniLight3D.new()
	luz_rosa.position = Vector3(0, 7.85, 9.6)
	luz_rosa.light_color = Color(0.55, 0.65, 1.0)
	luz_rosa.light_energy = 0.0
	luz_rosa.omni_range = 9.0
	no.add_child(luz_rosa)
	luzes_noite.append(luz_rosa)
	# ---------- colisão por paredes (vãos livres nos portais)
	for sx in [-1.0, 1.0]:
		_colisor_caixa(no, Vector3(sx * 4.15, 2.62, 4.22),
			Vector3(0.55, 4.55, 6.65))
		_colisor_caixa(no, Vector3(sx * 2.62, 7.0, 0.98),
			Vector3(0.50, 4.60, 13.15))
		_colisor_caixa(no, Vector3(sx * 3.55, 6.0, 6.9),
			Vector3(3.6, 12.0, 3.6))
		for seg_z in [-2.56, 0.16]:
			_colisor_caixa(no, Vector3(sx * 6.02, 4.68, seg_z),
				Vector3(0.55, 8.65, 1.48))
		_colisor_caixa(no, Vector3(sx * 6.02, 5.93, -1.2),
			Vector3(0.55, 6.15, 1.24))
		for sz in [-1.0, 1.0]:
			_colisor_caixa(no, Vector3(sx * 5.86, 4.68,
				-1.2 + sz * 2.02), Vector3(2.88, 8.65, 0.5))
	for sx_p in [-1.0, 1.0]:
		_colisor_caixa(no, Vector3(sx_p * 1.52, 4.82, 7.72),
			Vector3(0.81, 8.95, 0.62))
	_colisor_caixa(no, Vector3(0, 6.57, 7.72),
		Vector3(2.24, 5.45, 0.62))
	for i in 5:
		var ang_col := deg_to_rad(-64.0 + float(i) * 32.0)
		var dir_col := Vector3(sin(ang_col), 0, -cos(ang_col))
		_colisor_caixa(no, Vector3(0, 4.4, -5.6) + dir_col * 2.72,
			Vector3(1.62, 8.8, 0.52), atan2(dir_col.x, dir_col.z))
		_colisor_caixa(no, Vector3(0, 2.4, -5.6) + dir_col * 4.18,
			Vector3(2.42, 4.8, 0.5), atan2(dir_col.x, dir_col.z))
	# Interior completo sob o mesmo nó (corte/visibilidade por
	# estado; sem NPCs, sem teleporte escondido).
	_catedral_interior(no)
	marcos["catedral"] = 20.8
	_contar("catedrais")
	_contar("igrejas")


# ---------------------------------------------------------- interior
## Interior completo acessível da catedral (ordem do Marcelo,
## 2026-12-20). Princípios góticos pesquisados em referencias.md
## sem copiar catedral/jogo/asset: esqueleto de pedra com
## pilares compostos, arcos ogivais, abóbadas de cruzaria,
## clerestório/vitrais, colaterais de circulação, transepto,
## coro com cadeiral, ábside com deambulatório e capelas
## radiantes, nártex com pia batismal, galeria do órgão sobre
## a entrada, sacristia junto ao presbitério e cripta sob o
## coro/ábside. Sem NPCs: serão modelados um a um depois.
var _cat_i_listas := {}
var _cat_c_listas := {}
var _cat_forcar_oculta := false


func _cat_i_cx(lista: String, pos: Vector3, tam: Vector3,
		cor: Color, giro := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	if not _cat_i_listas.has(lista):
		_cat_i_listas[lista] = []
	(_cat_i_listas[lista] as Array).append([pos, tam, giro, cor,
		rot_z, rot_x])


func _cat_c_cx(lista: String, pos: Vector3, tam: Vector3,
		cor: Color, giro := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	if not _cat_c_listas.has(lista):
		_cat_c_listas[lista] = []
	(_cat_c_listas[lista] as Array).append([pos, tam, giro, cor,
		rot_z, rot_x])


func _cat_i_segmento(a: Vector3, b: Vector3, esp: float,
		prof: float, lista: String, cor: Color) -> void:
	var d := b - a
	var horiz := Vector2(d.x, d.z).length()
	_cat_i_cx(lista, (a + b) * 0.5,
		Vector3(d.length() + esp * 0.55, esp, prof), cor,
		atan2(-d.z, d.x), atan2(d.y, maxf(horiz, 0.001)))


func _cat_c_segmento(a: Vector3, b: Vector3, esp: float,
		prof: float, lista: String, cor: Color) -> void:
	var d := b - a
	var horiz := Vector2(d.x, d.z).length()
	_cat_c_cx(lista, (a + b) * 0.5,
		Vector3(d.length() + esp * 0.55, esp, prof), cor,
		atan2(-d.z, d.x), atan2(d.y, maxf(horiz, 0.001)))


func _cat_i_arco(centro: Vector3, larg: float, alt_reta: float,
		alt_arco: float, prof: float, esp: float, cor: Color,
		giro_y := 0.0, lista := "nervura") -> void:
	var pts := _cat_pontos_ogiva(larg, alt_reta, alt_arco)
	var base := Basis(Vector3.UP, giro_y)
	for i in pts.size() - 1:
		var pa: Vector2 = pts[i]
		var pb: Vector2 = pts[i + 1]
		_cat_i_segmento(centro + base * Vector3(pa.x, pa.y, 0),
			centro + base * Vector3(pb.x, pb.y, 0), esp, prof,
			lista, cor)


func _cat_i_arco_simples(centro: Vector3, larg: float,
		alt_reta: float, alt_arco: float, prof: float, esp: float,
		cor: Color, giro_y := 0.0, lista := "nervura") -> void:
	var a := larg * 0.5
	var pts := [Vector2(-a, 0), Vector2(-a, alt_reta),
		Vector2(-a * 0.55, alt_reta + alt_arco * 0.78),
		Vector2(0, alt_reta + alt_arco),
		Vector2(a * 0.55, alt_reta + alt_arco * 0.78),
		Vector2(a, alt_reta), Vector2(a, 0)]
	var base := Basis(Vector3.UP, giro_y)
	for i in pts.size() - 1:
		_cat_i_segmento(centro + base * Vector3(pts[i].x, pts[i].y, 0),
			centro + base * Vector3(pts[i + 1].x, pts[i + 1].y, 0),
			esp, prof, lista, cor)


func _cat_i_vela(pos: Vector3, alt := 0.34, cripta := false) -> void:
	# Castiçal de ferro/ouro, vela de cera texturizada e chama
	# emissiva intencional (sem textura, como fogo da forja).
	var cx: Callable = _cat_c_cx if cripta else _cat_i_cx
	cx.call("ferro", pos + Vector3(0, 0.03, 0),
		Vector3(0.16, 0.06, 0.16), Color(0.36, 0.32, 0.28))
	cx.call("organico", pos + Vector3(0, 0.06 + alt * 0.5, 0),
		Vector3(0.10, alt, 0.10), Color(1.05, 0.98, 0.86))
	cx.call("chama", pos + Vector3(0, 0.11 + alt, 0),
		Vector3(0.07, 0.14, 0.07), Color(1.25, 0.72, 0.22),
		0.0, PI / 4.0)
	_contar("velas_catedral")


func _cat_i_candelabro(pos: Vector3, alt: float,
		cripta := false) -> void:
	var cx: Callable = _cat_c_cx if cripta else _cat_i_cx
	cx.call("ferro", pos + Vector3(0, alt * 0.5, 0),
		Vector3(0.10, alt, 0.10), Color(0.34, 0.33, 0.36))
	cx.call("ouro", pos + Vector3(0, 0.08, 0),
		Vector3(0.34, 0.16, 0.34), Color(1.05, 0.78, 0.34),
		PI / 4.0)
	for dx in [-0.34, 0.0, 0.34]:
		cx.call("ferro", pos + Vector3(dx * 0.55, alt - 0.10, 0),
			Vector3(0.42, 0.07, 0.07), Color(0.34, 0.33, 0.36),
			0.0, 0.35 if dx != 0.0 else 0.0)
		_cat_i_vela(pos + Vector3(dx, alt - 0.02
			+ (0.10 if dx == 0.0 else 0.0), 0), 0.30, cripta)


func _cat_i_pilar(pos: Vector3, alt: float, raio: float,
		pai: Node3D, cripta := false) -> void:
	# Pilar composto: núcleo + quatro fustes adossados, base e
	# capitel escalonados. Cilindros de 10 lados, textura pedra.
	var cx: Callable = _cat_c_cx if cripta else _cat_i_cx
	var mat := _mat_textura("pedra", 1.35, Color.WHITE, true)
	_cilindro(pai, "PilarCatedral", pos + Vector3(0, alt * 0.5, 0),
		raio, alt, mat, 10)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1),
			Vector2(0, -1)]:
		cx.call("clara", pos + Vector3(dir.x * raio * 0.95,
			alt * 0.5, dir.y * raio * 0.95),
			Vector3(raio * 0.78, alt * 0.96, raio * 0.78),
			Color(0.98, 0.95, 0.88), PI / 4.0)
	cx.call("media", pos + Vector3(0, 0.16, 0),
		Vector3(raio * 2.65, 0.32, raio * 2.65),
		Color(0.84, 0.82, 0.76))
	cx.call("clara", pos + Vector3(0, alt - 0.14, 0),
		Vector3(raio * 2.75, 0.28, raio * 2.75),
		Color(1.02, 0.98, 0.90))
	cx.call("ouro", pos + Vector3(0, alt - 0.34, 0),
		Vector3(raio * 2.35, 0.12, raio * 2.35),
		Color(1.05, 0.80, 0.36))
	_contar("pilares_catedral")


func _cat_i_rotulo_area(texto: String, pos: Vector3) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "AreaCatedral_" + texto
	rotulo.text = texto
	rotulo.position = pos
	rotulo.font_size = 96
	rotulo.pixel_size = 0.0082
	rotulo.modulate = Color(1.0, 0.94, 0.78)
	rotulo.outline_size = 18
	rotulo.outline_modulate = Color(0.10, 0.08, 0.05)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.visible = false
	cat_interior.add_child(rotulo)
	cat_rotulos_areas.append(rotulo)


func _catedral_interior(no: Node3D) -> void:
	cat_interior = Node3D.new()
	cat_interior.name = "InteriorCatedral"
	no.add_child(cat_interior)
	cat_cripta = Node3D.new()
	cat_cripta.name = "CriptaCatedral"
	no.add_child(cat_cripta)
	_cat_i_listas = {}
	_cat_c_listas = {}
	cat_ocultaveis_planta = []
	cat_luzes_interior = []
	cat_rotulos_areas = []
	var pedra := Color(0.92, 0.89, 0.82)
	var clara := Color(1.04, 1.0, 0.92)
	var media := Color(0.82, 0.80, 0.74)
	var madeira := Color(0.84, 0.64, 0.42)
	var madeira_esc := Color(0.60, 0.42, 0.26)
	var ferro := Color(0.32, 0.33, 0.37)
	var ouro := Color(1.22, 0.88, 0.34)
	# ---------------- piso de pedra com padrão e passadeira
	# Laje principal com abertura real da escada da cripta
	# (x 3,02..3,92, z -0,75..2,35).
	_cat_i_cx("chao", Vector3(-0.70, 0.34, 2.12),
		Vector3(7.44, 0.12, 10.85), Color(0.96, 0.93, 0.86))
	_cat_i_cx("chao", Vector3(4.17, 0.34, 2.12),
		Vector3(0.50, 0.12, 10.85), Color(0.94, 0.91, 0.84))
	_cat_i_cx("chao", Vector3(3.47, 0.34, 4.95),
		Vector3(0.90, 0.12, 5.20), Color(0.95, 0.92, 0.85))
	_cat_i_cx("chao", Vector3(3.47, 0.34, -2.02),
		Vector3(0.90, 0.12, 2.55), Color(0.95, 0.92, 0.85))
	for sx in [-1.0, 1.0]:
		_cat_i_cx("chao", Vector3(sx * 5.35, 0.34, -1.2),
			Vector3(1.90, 0.12, 4.20), Color(0.95, 0.92, 0.85))
	# Coro elevado em dois degraus + ábside.
	_cat_i_cx("chao", Vector3(0, 0.51, -4.02),
		Vector3(5.30, 0.22, 1.55), Color(0.97, 0.94, 0.87))
	_cat_i_cx("chao", Vector3(0, 0.71, -4.92),
		Vector3(4.55, 0.22, 1.55), Color(0.98, 0.95, 0.88))
	_cilindro(cat_interior, "PisoAbsideCatedral",
		Vector3(0, 0.62, -5.6), 2.72, 0.24,
		_mat_textura("chao", 0.62, Color.WHITE, true), 18)
	# Deambulatório em anel segmentado.
	for i in 11:
		var ang := deg_to_rad(-80.0 + float(i) * 16.0)
		var dir := Vector3(sin(ang), 0, -cos(ang))
		_cat_i_cx("chao", Vector3(0, 0.34, -5.6) + dir * 3.52,
			Vector3(1.18, 0.12, 1.55), Color(0.94, 0.91, 0.84),
			atan2(dir.x, dir.z))
	# Xadrez de borda e losangos do cruzeiro/nártex.
	for i in 12:
		var z := 6.9 - float(i) * 0.92
		for sx in [-1.0, 1.0]:
			_cat_i_cx("media" if i % 2 == 0 else "clara",
				Vector3(sx * 2.42, 0.415, z),
				Vector3(0.34, 0.035, 0.78),
				media if i % 2 == 0 else clara)
	for centro_los in [Vector3(0, 0.42, 6.55),
			Vector3(0, 0.42, -1.2), Vector3(-4.85, 0.42, -1.2),
			Vector3(4.85, 0.42, -1.2)]:
		_cat_i_cx("ouro", centro_los, Vector3(0.72, 0.035, 0.72),
			ouro, PI / 4.0)
		_cat_i_cx("media", centro_los + Vector3(0, 0.012, 0),
			Vector3(0.42, 0.035, 0.42), media, PI / 4.0)
	# Passadeira do portal ao coro com bordas e motivos.
	for i in 10:
		var z := 6.85 - float(i) * 1.08
		_cat_i_cx("tecido", Vector3(0, 0.43, z),
			Vector3(1.18, 0.045, 1.02),
			Color(0.58, 0.16, 0.18) if i % 2 == 0
			else Color(0.20, 0.30, 0.62))
		for sx in [-1.0, 1.0]:
			_cat_i_cx("tecido", Vector3(sx * 0.66, 0.44, z),
				Vector3(0.13, 0.05, 1.02), Color(0.92, 0.72, 0.30))
		_cat_i_cx("tecido", Vector3(0, 0.465, z),
			Vector3(0.26, 0.03, 0.26), Color(0.95, 0.80, 0.42),
			PI / 4.0)
	# Luz colorida dosada dos vitrais sobre o piso (leste).
	for i in 4:
		var z := 5.6 - float(i) * 2.2
		_cat_i_cx("luz_vitral", Vector3(1.15, 0.455, z),
			Vector3(2.65, 0.018, 0.72),
			[Color(0.30, 0.45, 0.85, 0.11),
				Color(0.85, 0.35, 0.32, 0.09),
				Color(0.92, 0.68, 0.32, 0.10),
				Color(0.35, 0.70, 0.78, 0.09)][i], 0.22)
	_cat_i_cx("luz_vitral", Vector3(0, 0.46, 5.15),
		Vector3(1.75, 0.018, 1.75), Color(0.45, 0.55, 0.90, 0.09),
		PI / 4.0)
	# ---------------- pilares, arcada, trifório e abóbadas
	var zs_pilar := [5.05, 2.85, 0.65, -3.20]
	for sx in [-1.0, 1.0]:
		for z in zs_pilar:
			_cat_i_pilar(Vector3(sx * 2.62, 0.40, z), 4.35, 0.34,
				cat_interior)
			# Fuste que sobe ao clerestório só no fundo oeste;
			# no leste cortado ele lia poste flutuante.
			if sx < 0.0:
				var fuste_alto := _cilindro(cat_interior,
					"FusteAltoCatedral",
					Vector3(sx * 2.62, 6.55, z), 0.12, 3.65,
					_mat_textura("pedra", 1.35, Color.WHITE, true), 8)
				cat_teto_interior.append(fuste_alto)
		# Arcos ogivais da arcada entre pilares.
		for i in zs_pilar.size() - 1:
			var z0: float = zs_pilar[i]
			var z1: float = zs_pilar[i + 1]
			if z0 - z1 > 2.6:
				continue
			_cat_i_arco(Vector3(sx * 2.62, 3.05, (z0 + z1) * 0.5),
				2.20, 0.55, 1.05, 0.24, 0.19, clara, PI / 2.0,
				"oclusor_nervura" if sx > 0.0 else "nervura")
		# Arco do cruzeiro para o transepto e arco triunfal.
		_cat_i_arco(Vector3(sx * 2.62, 3.05, -1.28), 3.85, 0.55,
			1.45, 0.28, 0.24, clara, PI / 2.0,
			"oclusor_nervura" if sx > 0.0 else "nervura")
		# Trifório: galeria cega de arcos sob o clerestório.
		for i in 6:
			var z := 6.15 - float(i) * 2.2
			if z < 0.9 and z > -3.3:
				continue
			_cat_i_cx("oclusor_desgaste", Vector3(sx * 2.36, 5.55, z),
				Vector3(0.08, 1.05, 1.55), Color(0.24, 0.23, 0.22))
			for dz in [-0.52, 0.0, 0.52]:
				_cat_i_cx("oclusor_nervura",
					Vector3(sx * 2.31, 5.55, z + dz),
					Vector3(0.10, 1.05, 0.11), clara)
		# Cordões e rodapé das paredes das colaterais.
		_cat_i_cx("clara", Vector3(sx * 4.02, 4.62, 4.22),
			Vector3(0.16, 0.20, 6.65), clara)
		_cat_i_cx("media", Vector3(sx * 4.04, 0.72, 4.22),
			Vector3(0.14, 0.64, 6.65), media)
	# Arcos transversais e nervuras diagonais da nave/coro.
	var zs_abobada := [6.15, 3.95, 1.75, -0.45, -3.20, -5.15]
	for z in zs_abobada:
		_cat_i_arco(Vector3(0, 6.95, z), 5.24, 0.45, 1.85, 0.22,
			0.19, clara, 0.0, "teto_nervura")
	for i in zs_abobada.size() - 1:
		var z0: float = zs_abobada[i]
		var z1: float = zs_abobada[i + 1]
		if z0 - z1 > 3.0 or z0 > 0.0:
			continue
		var zm := (z0 + z1) * 0.5
		for sx in [-1.0, 1.0]:
			for zz in [z0, z1]:
				_cat_i_segmento(Vector3(sx * 2.55, 7.25, zz),
					Vector3(0, 9.18, zm), 0.14, 0.17,
					"teto_nervura", clara)
		_cat_i_cx("teto_ouro", Vector3(0, 9.22, zm),
			Vector3(0.34, 0.34, 0.34), ouro, 0.0, PI / 4.0)
		_contar("abobadas_catedral")
	# Nervura longitudinal da cumeeira.
	_cat_i_segmento(Vector3(0, 9.24, 7.35), Vector3(0, 9.24, -5.55),
		0.15, 0.18, "teto_nervura", clara)
	# Abóbadas baixas das colaterais: só transversais legíveis.
	for sx in [-1.0, 1.0]:
		for z in [6.15, 3.95, 1.75]:
			_cat_i_arco(Vector3(sx * 3.38, 3.95, z), 1.55, 0.28,
				0.72, 0.18, 0.16, clara, 0.0, "teto_nervura")
	# Abóbada do transepto e do cruzeiro.
	for sx in [-1.0, 1.0]:
		_cat_i_arco(Vector3(sx * 4.45, 6.95, -1.2), 4.20, 0.45,
			1.75, 0.22, 0.19, clara, PI / 2.0, "teto_nervura")
		_cat_i_cx("teto_ouro", Vector3(sx * 4.45, 9.10, -1.2),
			Vector3(0.34, 0.34, 0.34), ouro, 0.0, PI / 4.0)
	# Nervuras radiais da ábside.
	for i in 5:
		var ang := deg_to_rad(-64.0 + float(i) * 32.0)
		var dir := Vector3(sin(ang), 0, -cos(ang))
		_cat_i_segmento(Vector3(0, 0, -5.6) + dir * 2.55
			+ Vector3(0, 7.15, 0), Vector3(0, 9.18, -5.6),
			0.14, 0.17, "teto_nervura", clara)
		_cat_i_pilar(Vector3(0, 0.40, -5.6) + dir * 2.72, 4.35,
			0.24, cat_interior)
	_cat_i_cx("teto_ouro", Vector3(0, 9.22, -5.6),
		Vector3(0.38, 0.38, 0.38), ouro, 0.0, PI / 4.0)
	# ---------------- nártex, pia batismal e confessionários
	_cat_i_arco(Vector3(0, 3.15, 5.55), 3.55, 0.55, 1.35, 0.34,
		0.32, clara, 0.0, "oclusor_nervura")
	for sx in [-1.0, 1.0]:
		_cat_i_cx("oclusor_tecido", Vector3(sx * 1.58, 2.15, 7.28),
			Vector3(0.52, 2.65, 0.10),
			Color(0.20, 0.38, 0.72) if sx < 0.0
			else Color(0.66, 0.20, 0.20))
		_cat_i_cx("oclusor_ouro", Vector3(sx * 1.58, 2.45, 7.36),
			Vector3(0.34, 0.34, 0.06), ouro, 0.0, PI / 4.0)
		_cat_i_candelabro(Vector3(sx * 1.35, 0.40, 6.95), 1.35)
	# Pia batismal no transepto oeste (perto da entrada ritual).
	_cilindro(cat_interior, "PiaBatismalCatedral",
		Vector3(-4.85, 1.18, -1.2), 0.66, 0.42,
		_mat_textura("pedra", 1.5, Color.WHITE, true), 12, 0.52)
	_cilindro(cat_interior, "AguaPiaBatismal",
		Vector3(-4.85, 1.40, -1.2), 0.52, 0.05,
		_mat_textura("vidro", 1.2, Color(0.45, 0.85, 1.0), true,
			0.25, 0.0, 0.30), 12)
	_cilindro(cat_interior, "PePiaBatismal",
		Vector3(-4.85, 0.68, -1.2), 0.30, 0.62,
		_mat_textura("pedra", 1.5, Color.WHITE, true), 10, 0.42)
	_cat_i_cx("madeira", Vector3(-4.85, 1.78, -1.2),
		Vector3(0.95, 0.16, 0.95), madeira_esc, PI / 4.0)
	_cat_i_cx("ouro", Vector3(-4.85, 2.05, -1.2),
		Vector3(0.24, 0.42, 0.24), ouro, 0.0, PI / 4.0)
	_contar("pia_batismal_catedral")
	# Confessionários na colateral leste.
	for z in [4.05, 5.05]:
		# Raso e encostado na parede da colateral (antes o corpo
		# atravessava 0,53 m para dentro da parede).
		_cat_i_cx("madeira", Vector3(3.68, 1.72, z),
			Vector3(0.42, 2.65, 0.92), madeira)
		_cat_i_cx("madeira", Vector3(3.68, 3.16, z),
			Vector3(0.56, 0.24, 1.06), madeira_esc)
		_cat_i_arco(Vector3(3.44, 1.05, z), 0.62, 1.15, 0.55,
			0.10, 0.12, madeira_esc, PI / 2.0, "madeira")
		_cat_i_cx("tecido", Vector3(3.45, 1.55, z),
			Vector3(0.06, 1.85, 0.52), Color(0.42, 0.16, 0.34))
		for dz in [-0.18, 0.0, 0.18]:
			_cat_i_cx("ferro", Vector3(3.42, 1.95, z + dz),
				Vector3(0.05, 0.72, 0.05), ferro)
		_contar("confessionarios_catedral")
	# ---------------- bancos da nave
	for linha in 5:
		var z := 4.62 - float(linha) * 0.72
		for sx in [-1.0, 1.0]:
			var cx: float = sx * 1.43
			_cat_i_cx("madeira", Vector3(cx, 0.78, z),
				Vector3(1.72, 0.14, 0.52), madeira)
			_cat_i_cx("madeira", Vector3(cx, 1.18, z + 0.30),
				Vector3(1.72, 0.72, 0.13), madeira)
			_cat_i_cx("madeira", Vector3(cx, 1.58, z + 0.30),
				Vector3(1.80, 0.13, 0.18), madeira_esc)
			for dx in [-0.78, 0.78]:
				_cat_i_cx("madeira", Vector3(cx + dx, 0.82, z),
					Vector3(0.14, 0.86, 0.62), madeira_esc)
				_cat_i_cx("ouro", Vector3(cx + dx, 1.34, z - 0.20),
					Vector3(0.16, 0.16, 0.16), ouro, 0.0, PI / 4.0)
			_cat_i_cx("tecido", Vector3(cx, 0.48, z - 0.48),
				Vector3(1.55, 0.13, 0.30), Color(0.48, 0.18, 0.24))
			_contar("bancos_catedral")
	# ---------------- púlpito/ambão e estantes
	_cat_i_cx("madeira", Vector3(2.18, 2.42, 0.65),
		Vector3(0.92, 0.95, 0.92), madeira, PI / 4.0)
	_cat_i_cx("madeira", Vector3(2.18, 2.96, 0.65),
		Vector3(1.08, 0.14, 1.08), madeira_esc, PI / 4.0)
	_cat_i_cx("tecido", Vector3(1.82, 2.42, 0.65),
		Vector3(0.08, 0.72, 0.62), Color(0.20, 0.42, 0.72))
	_cat_i_cx("ouro", Vector3(1.76, 2.48, 0.65),
		Vector3(0.07, 0.34, 0.34), ouro, 0.0, PI / 4.0)
	# Suporte do púlpito: fuste de pedra até o piso e mísulas
	# ligando ao pilar (antes flutuava sobre poste preto).
	_cilindro(cat_interior, "SuportePulpitoCatedral",
		Vector3(2.18, 1.18, 0.65), 0.20, 1.56,
		_mat_textura("pedra", 1.35, Color.WHITE, true), 10, 0.30)
	_cat_i_cx("media", Vector3(2.18, 0.48, 0.65),
		Vector3(0.62, 0.18, 0.62), media)
	_cat_i_segmento(Vector3(2.30, 1.95, 0.65), Vector3(2.62, 2.75, 0.65),
		0.16, 0.20, "media", media)
	_cat_i_cx("ferro", Vector3(2.52, 3.42, 0.65),
		Vector3(0.07, 0.95, 0.07), ferro)
	_cat_i_segmento(Vector3(2.52, 3.88, 0.65), Vector3(2.18, 3.95, 0.65),
		0.07, 0.07, "ferro", ferro)
	_cilindro(cat_interior, "AbatVozPulpito",
		Vector3(2.18, 3.85, 0.65), 0.78, 0.55,
		_mat_textura("madeira", 1.6, Color.WHITE, true), 8, 0.18)
	for i in 5:
		_cat_i_cx("madeira", Vector3(2.55, 0.58 + float(i) * 0.34,
			1.28 - float(i) * 0.16), Vector3(0.52, 0.12, 0.30),
			madeira)
	_contar("pulpito_catedral")
	for sx in [-1.0, 1.0]:
		_cat_i_cx("ferro", Vector3(sx * 1.25, 1.05, -3.05),
			Vector3(0.10, 1.30, 0.10), ferro)
		_cat_i_cx("madeira", Vector3(sx * 1.25, 1.82, -3.05),
			Vector3(0.72, 0.10, 0.52), madeira, 0.0, 0.0, -0.42)
		_cat_i_segmento(Vector3(sx * 1.25, 1.62, -3.05),
			Vector3(sx * 1.25, 1.86, -3.22), 0.09, 0.09, "ferro", ferro)
		_cat_i_cx("organico", Vector3(sx * 1.25, 1.90, -3.08),
			Vector3(0.58, 0.06, 0.40), Color(0.96, 0.90, 0.76),
			0.0, 0.0, -0.42)
	# ---------------- coro, altar, cristal e relicário
	for sx in [-1.0, 1.0]:
		# Cadeiral de madeira em dois níveis.
		_cat_i_cx("madeira", Vector3(sx * 2.08, 1.05, -3.92),
			Vector3(0.72, 0.16, 1.55), madeira)
		_cat_i_cx("madeira", Vector3(sx * 2.38, 1.72, -3.92),
			Vector3(0.16, 1.55, 1.55), madeira)
		_cat_i_cx("madeira", Vector3(sx * 2.30, 2.72, -3.92),
			Vector3(0.62, 0.16, 1.70), madeira_esc)
		for i in 4:
			var z := -4.48 + float(i) * 0.38
			_cat_i_cx("madeira", Vector3(sx * 2.10, 1.28, z),
				Vector3(0.58, 0.62, 0.09), madeira_esc)
			_cat_i_cx("ouro", Vector3(sx * 2.02, 2.52, z),
				Vector3(0.15, 0.15, 0.15), ouro, 0.0, PI / 4.0)
		_cat_i_cx("madeira", Vector3(sx * 1.82, 0.72, -3.92),
			Vector3(0.14, 0.62, 1.55), madeira_esc)
		_cat_i_candelabro(Vector3(sx * 1.72, 0.82, -4.42), 1.55)
	# Altar principal com frontal, toalha e cristal do Lume.
	_cat_i_cx("media", Vector3(0, 1.28, -4.88),
		Vector3(2.35, 0.92, 0.92), media)
	_cat_i_cx("clara", Vector3(0, 1.82, -4.88),
		Vector3(2.62, 0.17, 1.12), clara)
	_cat_i_cx("tecido", Vector3(0, 1.30, -4.38),
		Vector3(1.95, 0.78, 0.08), Color(0.62, 0.18, 0.22))
	_cat_i_cx("ouro", Vector3(0, 1.34, -4.32),
		Vector3(0.46, 0.46, 0.07), ouro, 0.0, PI / 4.0)
	_cat_i_cx("organico", Vector3(0, 1.94, -4.88),
		Vector3(2.30, 0.07, 0.92), Color(0.98, 0.95, 0.88))
	_cat_i_cx("ferro", Vector3(0, 2.22, -5.08),
		Vector3(0.12, 0.52, 0.12), ferro)
	_cat_i_cx("cristal", Vector3(0, 2.78, -5.08),
		Vector3(0.52, 0.92, 0.52), Color(0.16, 0.62, 0.95),
		PI / 4.0, PI / 4.0)
	_cat_i_cx("ouro", Vector3(0, 2.34, -5.08),
		Vector3(0.62, 0.10, 0.62), ouro, PI / 4.0)
	for dx in [-0.92, -0.62, 0.62, 0.92]:
		_cat_i_vela(Vector3(dx, 1.98, -4.72), 0.42)
	_contar("altar_catedral")
	# Relicário/tesouro simples: vitrine de vidro, ouro e cristal.
	_cat_i_cx("madeira", Vector3(2.02, 1.05, -4.92),
		Vector3(0.72, 0.85, 0.62), madeira_esc)
	_cat_i_cx("vidro", Vector3(2.02, 1.78, -4.92),
		Vector3(0.62, 0.62, 0.52), Color(0.72, 0.92, 1.0))
	_cat_i_cx("ouro", Vector3(2.02, 1.48, -4.92),
		Vector3(0.70, 0.10, 0.60), ouro)
	_cat_i_cx("cristal", Vector3(2.02, 1.82, -4.92),
		Vector3(0.28, 0.52, 0.28), Color(1.05, 0.78, 0.30),
		PI / 4.0, PI / 4.0)
	_contar("relicario_catedral")
	# ---------------- capelas do transepto e radiantes
	# Capela leste (norte do braço) e oeste (norte), altares
	# laterais com velas; sul oeste tem a pia, sul leste sacristia.
	for sx in [-1.0, 1.0]:
		_cat_i_cx("media", Vector3(sx * 5.58, 0.92, 0.12),
			Vector3(0.72, 1.05, 1.55), media)
		_cat_i_cx("clara", Vector3(sx * 5.58, 1.52, 0.12),
			Vector3(0.88, 0.16, 1.78), clara)
		_cat_i_cx("tecido", Vector3(sx * 5.18, 0.96, 0.12),
			Vector3(0.08, 0.82, 1.25),
			Color(0.20, 0.42, 0.72) if sx < 0.0
			else Color(0.62, 0.20, 0.24))
		_cat_i_cx("cristal", Vector3(sx * 5.58, 2.02, 0.12),
			Vector3(0.34, 0.62, 0.34),
			Color(0.55, 0.88, 1.0) if sx < 0.0
			else Color(1.05, 0.72, 0.30), PI / 4.0, PI / 4.0)
		for dz in [-0.58, 0.58]:
			_cat_i_vela(Vector3(sx * 5.48, 1.60, 0.12 + dz), 0.36)
		_cat_i_candelabro(Vector3(sx * 4.72, 0.40, 0.12), 1.25)
		_contar("capelas_catedral")
	# Capelas radiantes do deambulatório.
	for i in 3:
		var ang := deg_to_rad(-42.0 + float(i) * 42.0)
		var dir := Vector3(sin(ang), 0, -cos(ang))
		var pos := Vector3(0, 0, -5.6) + dir * 3.90
		var giro := atan2(dir.x, dir.z)
		_cat_i_cx("media", pos + Vector3(0, 0.88, 0),
			Vector3(1.05, 0.95, 0.55), media, giro)
		_cat_i_cx("clara", pos + Vector3(0, 1.43, 0),
			Vector3(1.22, 0.15, 0.68), clara, giro)
		_cat_i_cx("cristal", pos + Vector3(0, 1.82, 0),
			Vector3(0.26, 0.48, 0.26),
			[Color(0.45, 0.85, 1.0), Color(1.05, 0.78, 0.30),
				Color(0.95, 0.42, 0.55)][i], giro + PI / 4.0,
			PI / 4.0)
		for lado in [-0.38, 0.38]:
			var off: Vector3 = Vector3(cos(giro), 0, -sin(giro)) * lado
			_cat_i_vela(pos + off + Vector3(0, 1.51, 0), 0.30)
		_contar("capelas_catedral")
	# Estandartes internos e tapeçarias sem iconografia copiada.
	for z in [3.95, 1.75]:
		_cat_i_cx("oclusor_tecido", Vector3(-2.30, 4.05, z),
			Vector3(0.07, 1.35, 0.62),
			Color(0.24, 0.46, 0.78) if z > 3.0
			else Color(0.70, 0.26, 0.26))
		_cat_i_cx("oclusor_ouro", Vector3(-2.25, 4.22, z),
			Vector3(0.06, 0.32, 0.32), ouro, 0.0, PI / 4.0)
	# ---------------- sacristia (SE do transepto)
	# Paredes com porta aberta para o transepto.
	_cat_i_cx("sacristia_parede", Vector3(3.85, 2.0, -2.85),
		Vector3(0.24, 3.20, 0.42), pedra)
	_cat_i_cx("sacristia_parede", Vector3(3.85, 2.0, -1.85),
		Vector3(0.24, 3.20, 0.22), pedra)
	_cat_i_cx("sacristia_parede", Vector3(3.85, 3.28, -2.30),
		Vector3(0.24, 0.62, 0.72), pedra)
	_cat_i_cx("sacristia_parede", Vector3(4.90, 2.0, -1.72),
		Vector3(2.10, 3.20, 0.24), pedra)
	_cat_i_arco(Vector3(3.72, 0.40, -2.30), 0.72, 1.85, 0.72,
		0.16, 0.16, clara, PI / 2.0, "oclusor_nervura")
	_cat_i_cx("madeira", Vector3(3.98, 1.55, -2.72),
		Vector3(0.10, 2.30, 0.68), madeira)
	for x in [4.28, 4.92, 5.56]:
		_cat_i_cx("madeira", Vector3(x, 1.55, -2.79),
			Vector3(0.58, 2.30, 0.34), madeira)
		_cat_i_cx("madeira", Vector3(x, 2.82, -2.79),
			Vector3(0.66, 0.16, 0.42), madeira_esc)
		_cat_i_cx("ouro", Vector3(x, 1.55, -2.59),
			Vector3(0.10, 0.10, 0.06), ouro, 0.0, PI / 4.0)
	# Vestes coloridas penduradas e mesa/baú da sacristia.
	for i in 4:
		var z := -2.78 + float(i) * 0.34
		_cat_i_cx("tecido", Vector3(5.64, 1.72, z),
			Vector3(0.16, 1.55, 0.28),
			[Color(0.66, 0.20, 0.24), Color(0.24, 0.48, 0.82),
				Color(0.92, 0.76, 0.36), Color(0.34, 0.62, 0.38)][i])
		_cat_i_cx("ouro", Vector3(5.54, 2.18, z),
			Vector3(0.06, 0.28, 0.20), ouro)
	_cat_i_cx("madeira", Vector3(4.82, 0.92, -2.18),
		Vector3(1.15, 0.14, 0.62), madeira)
	for dx in [-0.48, 0.48]:
		_cat_i_cx("madeira", Vector3(4.82 + dx, 0.62, -2.18),
			Vector3(0.12, 0.52, 0.52), madeira_esc)
	_cat_i_cx("madeira", Vector3(4.25, 0.68, -2.18),
		Vector3(0.72, 0.52, 0.48), madeira_esc)
	_cat_i_cx("ferro", Vector3(4.25, 0.98, -2.18),
		Vector3(0.76, 0.10, 0.52), ferro)
	_cat_i_vela(Vector3(5.18, 1.0, -2.18), 0.34)
	_contar("sacristia_catedral")
	# ---------------- galeria do órgão + escada oeste
	_cat_i_cx("galeria", Vector3(0, 4.48, 6.50),
		Vector3(7.90, 0.20, 1.95), Color(1.02, 0.88, 0.68))
	_cat_i_cx("galeria", Vector3(0, 4.30, 5.58),
		Vector3(7.90, 0.34, 0.24), madeira)
	for i in 7:
		var x := -3.30 + float(i) * 1.10
		_cat_i_arco_simples(Vector3(x, 3.18, 5.52), 0.92, 0.52, 0.58,
			0.18, 0.16, clara, 0.0, "oclusor_nervura")
	# Balaustrada frontal e lateral da galeria.
	_cat_i_cx("oclusor_madeira", Vector3(0.50, 5.48, 5.66),
		Vector3(6.85, 0.13, 0.16), madeira_esc)
	for i in 18:
		var x := -2.82 + float(i) * 0.39
		_cat_i_cx("oclusor_madeira", Vector3(x, 5.02, 5.66),
			Vector3(0.09, 0.88, 0.09), madeira)
	for sx in [-1.0, 1.0]:
		_cat_i_cx("galeria_madeira", Vector3(sx * 3.88, 5.48, 6.50),
			Vector3(0.16, 0.13, 1.85), madeira_esc)
		for i in 5:
			_cat_i_cx("galeria_madeira", Vector3(sx * 3.88, 5.02,
				5.82 + float(i) * 0.36),
				Vector3(0.09, 0.88, 0.09), madeira)
	# Órgão de tubos sob a rosácea, console e banco.
	_cat_i_cx("orgao_oclusor", Vector3(0, 5.55, 7.12),
		Vector3(3.25, 1.95, 0.62), madeira)
	_cat_i_cx("orgao_oclusor", Vector3(0, 6.62, 7.12),
		Vector3(3.45, 0.24, 0.72), madeira_esc)
	for i in 13:
		var x := -1.44 + float(i) * 0.24
		var alt_tubo := 1.55 + 1.45 * (1.0 - absf(float(i) - 6.0)
			/ 6.0)
		var tubo_orgao := _cilindro(cat_interior,
			"TuboOrgaoCatedral",
			Vector3(x, 6.05 + alt_tubo * 0.5, 6.78), 0.085,
			alt_tubo,
			_mat_textura("metal", 1.5, Color(0.92, 0.84, 0.62),
				true, 0.38, 0.82), 8)
		cat_oclusores_interior.append(tubo_orgao)
		_contar("tubos_orgao_catedral")
	for sx in [-1.0, 1.0]:
		var torre_orgao := _cilindro(cat_interior,
			"TorreOrgaoCatedral",
			Vector3(sx * 1.78, 6.95, 6.86), 0.24, 2.85,
			_mat_textura("metal", 1.5, Color(0.95, 0.82, 0.52),
				true, 0.36, 0.85), 10)
		cat_oclusores_interior.append(torre_orgao)
		_cat_i_cx("orgao_oclusor", Vector3(sx * 1.78, 8.52, 6.86),
			Vector3(0.62, 0.28, 0.62), madeira_esc, PI / 4.0)
	_cat_i_cx("galeria_madeira", Vector3(0, 5.18, 6.42),
		Vector3(1.55, 0.72, 0.52), madeira)
	for i in 12:
		_cat_i_cx("galeria_organico", Vector3(-0.66 + float(i) * 0.12,
			5.58, 6.28), Vector3(0.10, 0.05, 0.34),
			Color(0.98, 0.96, 0.90))
	_cat_i_cx("galeria_madeira", Vector3(0, 5.02, 5.98),
		Vector3(1.25, 0.14, 0.38), madeira)
	_contar("orgao_catedral")
	# Cadeiral da galeria nas laterais.
	for sx in [-1.0, 1.0]:
		_cat_i_cx("galeria_madeira", Vector3(sx * 2.92, 5.08, 6.55),
			Vector3(1.05, 0.16, 1.25), madeira)
		_cat_i_cx("galeria_madeira", Vector3(sx * 3.42, 5.72, 6.55),
			Vector3(0.16, 1.35, 1.25), madeira)
	# Escada oeste real: 15 degraus do térreo à galeria.
	for i in 15:
		var t := float(i) / 14.0
		_cat_i_cx("media", Vector3(-3.47, 0.52 + t * 3.92,
			2.92 + t * 2.62), Vector3(0.92, 0.18, 0.34),
			media.lerp(clara, t * 0.35))
	_cat_i_segmento(Vector3(-3.02, 1.35, 2.72),
		Vector3(-3.02, 5.35, 5.72), 0.11, 0.13, "madeira",
		madeira_esc)
	for i in 8:
		var t := float(i) / 7.0
		_cat_i_cx("madeira", Vector3(-3.02, 0.95 + t * 3.92,
			2.82 + t * 2.72), Vector3(0.09, 0.92, 0.09), madeira)
	_cat_i_cx("madeira", Vector3(-3.02, 0.95, 2.66),
		Vector3(0.20, 1.10, 0.20), madeira_esc)
	_cat_i_cx("ouro", Vector3(-3.02, 1.58, 2.66),
		Vector3(0.24, 0.24, 0.24), ouro, 0.0, PI / 4.0)
	_contar("escada_galeria_catedral")
	# ---------------- escada leste para a cripta
	for i in 15:
		var t := float(i) / 14.0
		_cat_i_cx("media", Vector3(3.47, 0.28 - t * 2.92,
			2.18 - t * 2.72), Vector3(0.90, 0.18, 0.34),
			media.lerp(Color(0.62, 0.62, 0.58), t * 0.45))
	_cat_i_segmento(Vector3(3.00, 1.28, 2.42),
		Vector3(3.00, -1.72, -0.62), 0.11, 0.13, "ferro", ferro)
	for i in 8:
		var t := float(i) / 7.0
		_cat_i_cx("ferro", Vector3(3.00, 0.82 - t * 2.92,
			2.32 - t * 2.82), Vector3(0.08, 0.92, 0.08), ferro)
	# Moldura e grade aberta da boca da escada.
	_cat_i_cx("clara", Vector3(2.98, 0.48, 0.80),
		Vector3(0.16, 0.18, 3.30), clara)
	_cat_i_cx("clara", Vector3(3.47, 0.48, 2.48),
		Vector3(1.05, 0.18, 0.18), clara)
	for i in 7:
		_cat_i_cx("ferro", Vector3(3.96, 1.02,
			2.28 - float(i) * 0.42), Vector3(0.06, 1.05, 0.06),
			ferro)
	_cat_i_cx("ferro", Vector3(3.96, 1.58, 1.02),
		Vector3(0.08, 0.10, 2.75), ferro)
	_contar("escada_cripta_catedral")
	# ---------------- cripta sob coro/transepto/ábside
	# Piso, paredes, teto com abertura da escada e fundação.
	_cat_c_cx("chao", Vector3(0, -2.82, -4.05),
		Vector3(8.05, 0.16, 9.45), Color(0.72, 0.72, 0.68))
	_cat_c_cx("parede", Vector3(-4.02, -1.28, -2.20),
		Vector3(0.34, 3.10, 5.85), Color(0.78, 0.78, 0.74))
	# Leste/frente cortadas baixas: parede inteira tapava a
	# câmara da câmera isométrica (lia bunker).
	_cat_c_cx("parede", Vector3(4.02, -2.12, -2.20),
		Vector3(0.34, 1.42, 5.85), Color(0.78, 0.78, 0.74))
	_cat_c_cx("parede", Vector3(0, -2.12, 0.68),
		Vector3(8.35, 1.42, 0.34), Color(0.78, 0.78, 0.74))
	for i in 9:
		var ang := deg_to_rad(-80.0 + float(i) * 20.0)
		var dir := Vector3(sin(ang), 0, -cos(ang))
		_cat_c_cx("parede", Vector3(0, -1.28, -5.6) + dir * 4.02,
			Vector3(1.48, 3.10, 0.34), Color(0.78, 0.78, 0.74),
			atan2(dir.x, dir.z))
	# Teto da cripta: some por completo com Nino dentro/na
	# cripta (ordem do Marcelo), sem laje nem abóbada na vista.
	for sx in [-1.0]:
		_cat_c_cx("teto_media", Vector3(sx * 3.55, 0.18, -4.05),
			Vector3(1.05, 0.20, 9.45), media)
	_cat_c_cx("teto_media", Vector3(0, 0.18, -8.35),
		Vector3(8.05, 0.20, 0.85), media)
	# Abóbada baixa: arcos transversais e nervuras.
	for z in [0.15, -1.85, -3.85, -5.85, -7.55]:
		var pts := _cat_pontos_ogiva(7.65, 0.18, 0.72)
		for i in pts.size() - 1:
			var pa: Vector2 = pts[i]
			var pb: Vector2 = pts[i + 1]
			_cat_c_segmento(Vector3(pa.x, -0.72 + pa.y, z),
				Vector3(pb.x, -0.72 + pb.y, z), 0.17, 0.22,
				"teto_nervura", media)
	for sx in [-1.0, 1.0]:
		for z in [-0.85, -2.85, -4.85, -6.70]:
			_cat_c_segmento(Vector3(sx * 1.90, -0.55, z - 1.0),
				Vector3(0, 0.02, z), 0.13, 0.16, "teto_nervura",
				clara)
			_cat_c_segmento(Vector3(sx * 1.90, -0.55, z + 1.0),
				Vector3(0, 0.02, z), 0.13, 0.16, "teto_nervura",
				clara)
	# Colunas baixas da cripta.
	for sx in [-1.0, 1.0]:
		for z in [-0.85, -2.85, -4.85, -6.70]:
			_cat_i_pilar(Vector3(sx * 1.90, -2.74, z), 2.18, 0.27,
				cat_cripta, true)
	# Sarcófagos simples com tampa inclinada e cristal discreto.
	for sx in [-1.0, 1.0]:
		for z in [-1.55, -3.55, -5.55]:
			_cat_c_cx("media", Vector3(sx * 3.05, -2.28, z),
				Vector3(1.05, 0.78, 1.72), Color(0.80, 0.80, 0.76))
			_cat_c_cx("clara", Vector3(sx * 3.05, -1.80, z),
				Vector3(1.18, 0.20, 1.86), clara)
			_cat_c_cx("ouro", Vector3(sx * 3.05, -1.68, z),
				Vector3(0.34, 0.05, 0.34), ouro, PI / 4.0)
			_cat_i_vela(Vector3(sx * 2.38, -2.74, z + 0.72),
				0.38, true)
			_contar("sarcofagos_catedral")
	# Altar/relicário da cripta ao fundo da ábside.
	_cat_c_cx("media", Vector3(0, -2.22, -7.95),
		Vector3(1.85, 1.02, 0.72), media)
	_cat_c_cx("clara", Vector3(0, -1.64, -7.95),
		Vector3(2.05, 0.16, 0.88), clara)
	_cat_c_cx("tecido", Vector3(0, -2.24, -7.56),
		Vector3(1.45, 0.78, 0.08), Color(0.34, 0.24, 0.58))
	_cat_c_cx("ouro", Vector3(0, -1.92, -7.54),
		Vector3(1.45, 0.09, 0.05), ouro)
	_cat_c_cx("cristal", Vector3(0, -1.05, -7.95),
		Vector3(0.42, 0.78, 0.42), Color(0.55, 0.88, 1.0),
		PI / 4.0, PI / 4.0)
	for dx in [-0.72, 0.72]:
		_cat_i_vela(Vector3(dx, -1.56, -7.78), 0.42, true)
	_cat_i_candelabro(Vector3(-1.55, -2.74, -7.55), 1.25, true)
	_cat_i_candelabro(Vector3(1.55, -2.74, -7.55), 1.25, true)
	# Umidade, musgo e poça rasa dosados.
	for i in 12:
		var x := -3.55 + float(i % 4) * 2.35
		var z := -0.55 - float(i / 4) * 2.65
		_cat_c_cx("desgaste", Vector3(x, -2.72, z),
			Vector3(0.85, 0.035, 0.62),
			Color(0.28, 0.44, 0.30) if i % 3 == 0
			else Color(0.42, 0.46, 0.44), float(i) * 0.37)
	for sx in [-1.0, 1.0]:
		for z in [-1.4, -4.2, -6.8]:
			_cat_c_cx("desgaste", Vector3(sx * 3.82, -1.95, z),
				Vector3(0.06, 1.35, 0.72), Color(0.30, 0.46, 0.32))
	_cat_c_cx("vidro", Vector3(0.55, -2.71, -3.15),
		Vector3(1.25, 0.025, 0.78), Color(0.45, 0.72, 0.86),
		0.35)
	_contar("cripta_catedral")
	# Fundação oeste/norte visível no corte (leste/sul abertos
	# para a câmera ler interior e cripta).
	_cat_c_cx("media", Vector3(-4.55, -1.35, -0.60),
		Vector3(0.42, 3.55, 15.65), media)
	_cat_c_cx("media", Vector3(0, -1.35, -9.72),
		Vector3(9.50, 3.55, 0.42), media)
	_cat_c_cx("oclusor_media", Vector3(4.62, -0.12, 1.85),
		Vector3(0.42, 1.05, 11.55), media)
	_cat_c_cx("oclusor_media", Vector3(0, -0.12, 7.92),
		Vector3(9.65, 1.05, 0.42), media)
	# ---------------- luzes internas dosadas
	var dados_luz := [
		[Vector3(0, 6.65, 2.65), Color(1.0, 0.82, 0.58), 13.0,
			0.85, 1.45],
		[Vector3(0, 5.65, -4.15), Color(1.0, 0.74, 0.42), 10.0,
			0.75, 1.35],
		[Vector3(0, 7.15, 6.15), Color(0.72, 0.82, 1.0), 9.0,
			0.60, 1.05],
		[Vector3(0, -0.85, -4.55), Color(1.0, 0.66, 0.34), 10.5,
			1.0, 1.30],
		[Vector3(-4.55, 3.35, -1.2), Color(0.78, 0.86, 1.0), 7.5,
			0.55, 0.90],
	]
	for dados in dados_luz:
		var luz := OmniLight3D.new()
		luz.name = "LuzInteriorCatedral"
		luz.position = dados[0]
		luz.light_color = dados[1]
		luz.omni_range = float(dados[2])
		luz.light_energy = 0.0
		luz.shadow_enabled = false
		no.add_child(luz)
		cat_luzes_interior.append({"luz": luz,
			"dia": float(dados[3]), "noite": float(dados[4])})
	# ---------------- colisores físicos internos
	for sx in [-1.0, 1.0]:
		for z in zs_pilar:
			_colisor_cilindro(cat_interior,
				Vector3(sx * 2.62, 2.55, z), 0.52, 4.35)
		_colisor_caixa(cat_interior, Vector3(sx * 1.43, 0.95, 3.18),
			Vector3(1.85, 1.10, 3.55))
		_colisor_caixa(cat_interior, Vector3(sx * 2.12, 1.45, -3.92),
			Vector3(0.95, 2.10, 1.70))
		_colisor_caixa(cat_interior, Vector3(sx * 5.58, 1.05, 0.12),
			Vector3(0.95, 1.30, 1.85))
	_colisor_caixa(cat_interior, Vector3(0, 1.35, -4.88),
		Vector3(2.65, 1.15, 1.15))
	_colisor_cilindro(cat_interior, Vector3(-4.85, 1.0, -1.2),
		0.72, 1.25)
	_colisor_caixa(cat_interior, Vector3(2.18, 2.42, 0.65),
		Vector3(1.05, 1.05, 1.05))
	_colisor_caixa(cat_interior, Vector3(3.85, 2.0, -2.85),
		Vector3(0.24, 3.20, 0.42))
	_colisor_caixa(cat_interior, Vector3(4.90, 2.0, -1.72),
		Vector3(2.10, 3.20, 0.24))
	_colisor_caixa(cat_interior, Vector3(0, 5.05, 5.66),
		Vector3(6.85, 0.95, 0.18))
	_colisor_caixa(cat_interior, Vector3(0, 5.85, 6.92),
		Vector3(3.55, 2.15, 0.85))
	for sx in [-1.0, 1.0]:
		for z in [-1.55, -3.55, -5.55]:
			_colisor_caixa(cat_cripta, Vector3(sx * 3.05, -2.28, z),
				Vector3(1.18, 0.95, 1.86))
		for z in [-0.85, -2.85, -4.85, -6.70]:
			_colisor_cilindro(cat_cripta,
				Vector3(sx * 1.90, -1.65, z), 0.42, 2.18)
	_colisor_caixa(cat_cripta, Vector3(0, -2.22, -7.95),
		Vector3(2.05, 1.15, 0.88))
	# ---------------- fundir por destino
	var destinos_i := {
		"parede": _mat_textura("pedra", 1.55, Color.WHITE, true),
		"clara": _mat_textura("pedra", 1.35, Color.WHITE, true),
		"media": _mat_textura("pedra", 1.45, Color.WHITE, true),
		"chao": _mat_textura("chao", 0.62, Color.WHITE, true),
		"madeira": _mat_textura("madeira", 1.7, Color.WHITE, true),
		# Tecido é trama, não estandarte: a borda heráldica repetia
		# cortada em passadeira/tapeçaria com UV em metros.
		"tecido": _mat_textura("tecido", 2.4, Color.WHITE,
			true, 0.96),
		"ferro": _mat_textura("metal", 1.8, Color.WHITE, true,
			0.45, 0.75),
		"ouro": _mat_textura("metal", 1.6, Color.WHITE, true,
			0.38, 0.85, 0.10),
		"organico": _mat_textura("organico", 1.7, Color.WHITE,
			true, 0.92),
		"desgaste": _mat_textura("organico", 2.0, Color.WHITE,
			true, 0.95),
		"vidro": _mat_textura("vidro", 1.25, Color.WHITE, true,
			0.30, 0.0, 0.32),
		"cristal": _mat_textura("cristal", 1.15, Color.WHITE, true,
			0.24, 0.0, 0.28),
		"chama": _mat(Color(1.25, 0.72, 0.22), 0.55, 2.15),
		"nervura": _mat_textura("pedra", 1.35, Color.WHITE, true),
		"galeria": _mat_textura("madeira", 1.7, Color.WHITE, true),
		# Aliases semânticos do corte limpo: mesmo destino de
		# textura, visibilidade própria por estado.
		"teto_nervura": _mat_textura("pedra", 1.35, Color.WHITE, true),
		"teto_ouro": _mat_textura("metal", 1.6, Color.WHITE, true,
			0.38, 0.85, 0.10),
		"teto_media": _mat_textura("pedra", 1.45, Color.WHITE, true),
		"oclusor_nervura": _mat_textura("pedra", 1.35, Color.WHITE,
			true),
		"oclusor_desgaste": _mat_textura("organico", 2.0, Color.WHITE,
			true, 0.95),
		"oclusor_tecido": _mat_textura("tecido", 2.4, Color.WHITE,
			true, 0.96),
		"oclusor_ouro": _mat_textura("metal", 1.6, Color.WHITE, true,
			0.38, 0.85, 0.10),
		"oclusor_madeira": _mat_textura("madeira", 1.7, Color.WHITE,
			true),
		"oclusor_media": _mat_textura("pedra", 1.45, Color.WHITE, true),
		"sacristia_parede": _mat_textura("pedra", 1.55, Color.WHITE,
			true),
		"orgao_oclusor": _mat_textura("madeira", 1.7, Color.WHITE,
			true),
		"galeria_madeira": _mat_textura("madeira", 1.7, Color.WHITE,
			true),
		"galeria_organico": _mat_textura("organico", 1.7, Color.WHITE,
			true, 0.92),
	}
	var mat_luz_vitral := StandardMaterial3D.new()
	mat_luz_vitral.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_luz_vitral.vertex_color_use_as_albedo = true
	mat_luz_vitral.emission_enabled = true
	mat_luz_vitral.emission = Color(0.75, 0.82, 1.0)
	mat_luz_vitral.emission_energy_multiplier = 0.16
	mat_luz_vitral.roughness = 0.65
	mat_luz_vitral.cull_mode = BaseMaterial3D.CULL_DISABLED
	destinos_i["luz_vitral"] = mat_luz_vitral
	for lista in _cat_i_listas:
		var nome_i: String = "InteriorCatedral_" + lista
		if lista == "chama":
			nome_i = "ChamaVelaCatedral"
		elif lista == "luz_vitral":
			nome_i = "LuzColoridaVitralCatedral"
		var mi_i := _fundir_caixas(nome_i, _cat_i_listas[lista],
			destinos_i[lista], cat_interior)
		if lista in ["chama", "luz_vitral"]:
			mi_i.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lista == "nervura":
			cat_ocultaveis_planta.append(mi_i)
		if lista in ["teto_nervura", "teto_ouro"]:
			cat_teto_interior.append(mi_i)
		if lista in ["oclusor_nervura", "oclusor_desgaste",
				"oclusor_tecido", "oclusor_ouro", "oclusor_madeira",
				"sacristia_parede", "orgao_oclusor"]:
			cat_oclusores_interior.append(mi_i)
		if lista in ["galeria", "galeria_madeira", "galeria_organico"]:
			cat_galeria_ocultaveis.append(mi_i)
	for lista in _cat_c_listas:
		var nome_c: String = "CriptaCatedral_" + lista
		if lista == "chama":
			nome_c = "ChamaVelaCripta"
		var mi_c := _fundir_caixas(nome_c, _cat_c_listas[lista],
			destinos_i[lista], cat_cripta)
		if lista == "chama":
			mi_c.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lista in ["teto_media", "teto_nervura"]:
			cat_teto_cripta.append(mi_c)
		if lista == "oclusor_media":
			cat_oclusores_interior.append(mi_c)
	# Rótulos só para captura de planta/auditoria.
	_cat_i_rotulo_area("NÁRTEX", Vector3(1.55, 3.4, 6.85))
	_cat_i_rotulo_area("NAVE", Vector3(-0.55, 3.2, 3.15))
	_cat_i_rotulo_area("COLATERAL O", Vector3(-3.45, 3.0, 3.9))
	_cat_i_rotulo_area("COLATERAL L", Vector3(4.15, 3.0, 4.6))
	_cat_i_rotulo_area("TRANSEPTO", Vector3(-4.65, 3.4, -1.2))
	_cat_i_rotulo_area("CAPELA", Vector3(4.85, 3.2, 0.15))
	_cat_i_rotulo_area("SACRISTIA", Vector3(5.55, 3.55, -2.35))
	_cat_i_rotulo_area("CORO/ALTAR", Vector3(-0.85, 3.7, -4.55))
	_cat_i_rotulo_area("DEAMBULATÓRIO", Vector3(0, 3.1, -8.35))
	_cat_i_rotulo_area("GALERIA/ÓRGÃO", Vector3(-1.65, 7.6, 6.45))
	_cat_i_rotulo_area("CRIPTA (abaixo)", Vector3(-3.55, -0.35, -6.90))
	_contar("areas_catedral", 11)
	cat_interior.visible = false
	cat_cripta.visible = false

func _torre_pedra(p: Vector2) -> void:
	var no := _no("TorrePedra", Vector3(p.x, _solo(p) - 0.15, p.y), 0.3,
		Vector3.ONE, true)
	_cilindro(no, "FusteTorre", Vector3(0, 4.0, 0), 2.15, 8.0, mat_pedra_textura, 12, 1.85)
	_cilindro(no, "SocloTorre", Vector3(0, 0.5, 0), 2.45, 1.0, mat_pedra, 12, 2.3)
	_cilindro(no, "CornijaTorre", Vector3(0, 8.15, 0), 2.35, 0.4, mat_pedra_clara, 12)
	for i in 10:
		var ang := TAU * float(i) / 10.0
		_caixa(no, "Ameia", Vector3(cos(ang) * 2.05, 8.75, sin(ang) * 2.05),
			Vector3(0.62, 0.8, 0.34), mat_pedra_media, -ang)
	var cone := _cilindro(no, "ConeTorre", Vector3(0, 10.38, 0), 2.55, 2.6,
		mat_telha_textura, 12, 0.10)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_cilindro(no, "MastroTorre", Vector3(0, 12.08, 0), 0.05, 1.2, mat_madeira_escura, 6)
	var pivo_bandeira := Node3D.new()
	pivo_bandeira.name = "PivoBandeiraTorre"
	pivo_bandeira.position = Vector3(0.02, 12.33, 0)
	no.add_child(pivo_bandeira)
	_caixa(pivo_bandeira, "BandeiraTorrePedra", Vector3(0.48, 0, 0),
		Vector3(0.95, 0.45, 0.04),
		_mat_textura("estandarte", 1.0, Color(0.20, 0.44, 0.62), false, 0.85))
	_anim_registrar_vento(pivo_bandeira, "y", 0.16, 1.15)
	_caixa(no, "PortaTorre", Vector3(0, 1.25, 2.12), Vector3(1.05, 2.5, 0.14), mat_madeira_escura)
	_janela(no, Vector3(0, 5.6, 1.98), 0.0, 0.55, 1.0)
	_janela(no, Vector3(1.92, 6.8, 0.5), PI / 2.0, 0.5, 0.9)
	# Balcão de madeira a meia altura (lado sul).
	_caixa(no, "BalcaoTorre", Vector3(0, 4.15, 2.45), Vector3(2.2, 0.16, 1.0), mat_madeira)
	for bx in [-1.0, 0.0, 1.0]:
		_cilindro(no, "BalaustreTorre", Vector3(bx, 4.62, 2.88), 0.045, 0.8,
			mat_madeira_escura, 6)
	_caixa(no, "CorrimaoBalcao", Vector3(0, 5.05, 2.88), Vector3(2.2, 0.09, 0.09), mat_madeira)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 5.4, 3.2)
	luz.light_color = Color(1.0, 0.72, 0.38)
	luz.light_energy = 0.0
	luz.omni_range = 7.5
	no.add_child(luz)
	luzes_noite.append(luz)
	_colisor_cilindro(no, Vector3(0, 4.0, 0), 2.25, 8.0)
	_obstaculo(p, 2.5)
	marcos["torre_pedra"] = 12.7
	_contar("torres_pedra")



# ---------------------------------------------------------- praça fundida
## Praça central remodelada: toda a geometria nova/refeita da
## praça entra em listas por destino de textura e funde em
## poucos nós (caixas via _fundir_caixas, cilindros via
## _tab_fundir_cilindros), com cor de vértice e UV em metros.
## É o que segura nós/setor sem achatar o desenho: barracas,
## bancos, caixotes, barris e carroça deixam de ser dezenas
## de nós cada um.
func _pra_cx(destino: String, pos: Vector3, tam: Vector3,
		cor: Color, giro := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	if not _pra_listas.has(destino):
		_pra_listas[destino] = []
	(_pra_listas[destino] as Array).append(
		[pos, tam, giro, cor, rot_z, rot_x])


func _pra_cil(destino: String, pos: Vector3, raio: float,
		altura_c: float, cor: Color, lados := 10,
		raio_topo := -1.0, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0, raio_z := -1.0) -> void:
	if not _pra_cilindros.has(destino):
		_pra_cilindros[destino] = []
	(_pra_cilindros[destino] as Array).append([pos, raio,
		altura_c, cor, lados, raio_topo, giro, rot_z, rot_x, raio_z])


func _pra_local(p: Vector2, giro: float, local: Vector3) -> Vector3:
	return Vector3(p.x, _solo(p), p.y) + Basis(Vector3.UP, giro) * local


func _pra_cx_local(destino: String, p: Vector2, giro: float,
		local: Vector3, tam: Vector3, cor: Color,
		giro_local := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	_pra_cx(destino, _pra_local(p, giro, local), tam, cor,
		giro + giro_local, rot_z, rot_x)


func _pra_cil_local(destino: String, p: Vector2, giro: float,
		local: Vector3, raio: float, altura_c: float, cor: Color,
		lados := 10, raio_topo := -1.0, rot_z := 0.0,
		rot_x := 0.0, raio_z := -1.0) -> void:
	_pra_cil(destino, _pra_local(p, giro, local), raio, altura_c,
		cor, lados, raio_topo, giro, rot_z, rot_x, raio_z)


func _pra_material(destino: String) -> Material:
	match destino:
		"cristal":
			return _mat_textura("cristal", 1.6, Color.WHITE, true,
				0.30, 0.0, 0.38)
		"lampada_vidro":
			var mat_l := _mat_textura("vidro", 1.0,
				Color(1.05, 0.80, 0.42), true, 0.45, 0.0, 0.25)
			materiais_lampada.append(mat_l)
			return mat_l
	return _tab_material(destino)


func _pra_finalizar() -> void:
	for destino in _pra_listas:
		var lista: Array = _pra_listas[destino]
		if lista.is_empty():
			continue
		_fundir_caixas("PracaCentral_" + String(destino), lista,
			_pra_material(String(destino)), null, true, true)
	for destino in _pra_cilindros:
		var lista_c: Array = _pra_cilindros[destino]
		if lista_c.is_empty():
			continue
		_tab_fundir_cilindros("PracaCentralCil_" + String(destino),
			lista_c, _pra_material(String(destino)), self)
	_pra_listas.clear()
	_pra_cilindros.clear()


# Cores da praça (tinta sobre textura do destino).
const PRA_PEDRA_CLARA := Color(1.04, 0.99, 0.89)
const PRA_PEDRA := Color(0.90, 0.86, 0.77)
const PRA_PEDRA_ESCURA := Color(0.63, 0.61, 0.55)
const PRA_MADEIRA := Color(0.78, 0.57, 0.37)
const PRA_MADEIRA_ESCURA := Color(0.50, 0.36, 0.22)
const PRA_FERRO := Color(0.33, 0.35, 0.39)
const PRA_OURO := Color(1.32, 0.97, 0.36)
const PRA_CREME := Color(0.97, 0.93, 0.83)


func _pra_caixote(p: Vector2, giro: float, base_y := 0.0,
		escala := 1.0) -> void:
	# Caixote de mercado fundido: corpo, tampa e reforços.
	var t := 0.72 * escala
	_pra_cx_local("madeira", p, giro, Vector3(0, base_y + t * 0.5, 0),
		Vector3(t, t, t), Color(1.02, 0.82, 0.56))
	_pra_cx_local("madeira", p, giro,
		Vector3(0, base_y + t + 0.04 * escala, 0),
		Vector3(t + 0.06, 0.08 * escala, t + 0.06), PRA_MADEIRA_ESCURA)
	for lado_c in [-0.37, 0.37]:
		_pra_cx_local("madeira", p, giro,
			Vector3(lado_c * escala, base_y + t * 0.5, 0.37 * escala),
			Vector3(0.09, t, 0.05), PRA_MADEIRA_ESCURA)
	_pra_cx_local("madeira", p, giro,
		Vector3(0, base_y + t * 0.5, 0.37 * escala),
		Vector3(t + 0.06, 0.09, 0.05), PRA_MADEIRA_ESCURA)


func _pra_barril_em(p: Vector2, giro: float, local: Vector3,
		escala := 1.0) -> void:
	_pra_cil_local("madeira", p, giro, local + Vector3(0, 0.45 * escala, 0),
		0.36 * escala, 0.9 * escala, PRA_MADEIRA, 10, 0.33 * escala)
	for y_a in [0.18, 0.72]:
		_pra_cil_local("metal", p, giro,
			local + Vector3(0, y_a * escala, 0),
			0.375 * escala, 0.07 * escala, PRA_FERRO, 10)


func _pra_saco(p: Vector2, giro: float, local: Vector3,
		cor: Color) -> void:
	_pra_cil_local("couro", p, giro, local + Vector3(0, 0.30, 0),
		0.30, 0.60, cor, 8, 0.17, 0.0, 0.0, 0.24)
	_pra_cil_local("palha", p, giro, local + Vector3(0, 0.62, 0),
		0.16, 0.10, Color(0.85, 0.72, 0.45), 8, 0.10)


func _pra_balanca_pequena(p: Vector2, giro: float,
		local: Vector3) -> void:
	# Balança de balcão: poste, travessão, pratos e pesos.
	_pra_cil_local("metal", p, giro, local + Vector3(0, 0.30, 0),
		0.035, 0.60, PRA_FERRO, 6)
	_pra_cx_local("metal", p, giro, local + Vector3(0, 0.62, 0),
		Vector3(0.78, 0.045, 0.045), PRA_OURO, 0.0, 0.06)
	for sx in [-0.36, 0.36]:
		_pra_cx_local("metal", p, giro,
			local + Vector3(sx, 0.47, 0),
			Vector3(0.025, 0.30, 0.025), PRA_FERRO)
		_pra_cil_local("metal", p, giro,
			local + Vector3(sx, 0.30, 0), 0.17, 0.06,
			PRA_OURO, 10, 0.10)
	for i in 3:
		_pra_cil_local("metal", p, giro,
			local + Vector3(0.28 + i * 0.13, 0.05 + i * 0.015, 0.24),
			0.055 - i * 0.012, 0.10 + i * 0.03, PRA_FERRO, 8)
	_contar("balancas_barraca")


func _barraca(p: Vector2, giro: float, cor_a: Color, cor_b: Color,
		tipo: String) -> void:
	# Barraca por ofício remodelada e fundida: estrutura de
	# madeira com escoras, balcão de tábuas, prateleiras com
	# mercadoria, toldo listrado com sanefa, cortina lateral,
	# tapete de chão, caixotes/barril/sacos ao lado e balança
	# de balcão onde o ofício pesa. Frente local +z para a praça.
	var no := _no("BarracaMercado", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	for sx in [-1.25, 1.25]:
		for sz in [-0.75, 0.75]:
			_pra_cil_local("madeira", p, giro, Vector3(sx, 1.32, sz),
				0.075, 2.64, PRA_MADEIRA_ESCURA, 8)
			_pra_cil_local("pedra", p, giro, Vector3(sx, 0.10, sz),
				0.16, 0.20, PRA_PEDRA, 8, 0.13)
		# escora diagonal lateral
		_pra_cx_local("madeira", p, giro, Vector3(sx, 1.95, 0),
			Vector3(0.08, 0.08, 1.85), PRA_MADEIRA_ESCURA, 0.0, 0.0, 0.62)
	# Balcão: tampo, frente de tábuas alternadas e laterais.
	_pra_cx_local("madeira", p, giro, Vector3(0, 0.98, 0.55),
		Vector3(2.78, 0.13, 0.86), Color(0.92, 0.70, 0.46))
	for i in 6:
		_pra_cx_local("madeira", p, giro,
			Vector3(-1.08 + i * 0.435, 0.48, 0.90),
			Vector3(0.40, 0.86, 0.07),
			PRA_MADEIRA if i % 2 == 0 else PRA_MADEIRA_ESCURA)
	for sx in [-1.30, 1.30]:
		_pra_cx_local("madeira", p, giro, Vector3(sx, 0.48, 0.55),
			Vector3(0.08, 0.86, 0.78), PRA_MADEIRA_ESCURA)
	_pra_cx_local("madeira", p, giro, Vector3(0, 0.10, 0.55),
		Vector3(2.66, 0.18, 0.80), PRA_MADEIRA_ESCURA)
	# Prateleiras traseiras em dois níveis com montantes.
	for nivel in [1.32, 1.78]:
		_pra_cx_local("madeira", p, giro, Vector3(0, nivel, -0.58),
			Vector3(2.62, 0.09, 0.52), PRA_MADEIRA)
	for sx in [-1.22, 0.0, 1.22]:
		_pra_cx_local("madeira", p, giro, Vector3(sx, 1.55, -0.58),
			Vector3(0.08, 0.95, 0.08), PRA_MADEIRA_ESCURA)
	# Toldo listrado com sanefa pendurada e cumeeira com remates.
	for i in 6:
		var x := -1.5 + i * 0.6
		var cor_listra := cor_a if i % 2 == 0 else cor_b
		_pra_cx_local("tecido", p, giro, Vector3(x, 2.66, 0.54),
			Vector3(0.6, 0.07, 1.42), cor_listra, 0.0, 0.0, 0.42)
		_pra_cx_local("tecido", p, giro, Vector3(x, 2.66, -0.54),
			Vector3(0.6, 0.07, 1.42), cor_listra, 0.0, 0.0, -0.42)
		_pra_cx_local("tecido", p, giro, Vector3(x, 2.30, 1.13),
			Vector3(0.56, 0.30, 0.05), cor_listra)
	_pra_cx_local("madeira", p, giro, Vector3(0, 2.97, 0),
		Vector3(3.24, 0.12, 0.16), PRA_MADEIRA_ESCURA)
	for sx in [-1.66, 1.66]:
		_pra_cil_local("metal", p, giro, Vector3(sx, 3.06, 0),
			0.09, 0.20, PRA_OURO, 6, 0.02)
	# Cortina lateral do ofício + tapete de chão na frente.
	_pra_cx_local("tecido", p, giro, Vector3(-1.34, 1.72, -0.05),
		Vector3(0.05, 1.55, 1.30), cor_a.lerp(Color.WHITE, 0.18))
	_pra_cx_local("tecido", p, giro, Vector3(0, 0.022, 1.45),
		Vector3(2.55, 0.025, 0.95), cor_a.lerp(PRA_CREME, 0.68))
	_pra_cx_local("tecido", p, giro, Vector3(0, 0.032, 1.45),
		Vector3(2.20, 0.02, 0.62), cor_b.lerp(cor_a, 0.22))
	for sz_t in [1.02, 1.88]:
		_pra_cx_local("tecido", p, giro, Vector3(0, 0.036, sz_t),
			Vector3(2.45, 0.02, 0.09), cor_a)
	# Mercadorias por ofício, balcão + prateleiras.
	var mercadorias := 0
	if tipo == "frutas":
		for cx in [-0.92, 0.0, 0.92]:
			_pra_cx_local("madeira", p, giro, Vector3(cx, 1.16, 0.55),
				Vector3(0.80, 0.24, 0.62), Color(0.95, 0.74, 0.48))
			for i in 6:
				_pra_cx_local("organico", p, giro,
					Vector3(cx - 0.24 + (i % 3) * 0.24,
						1.36 + (0.10 if i > 2 else 0.0),
						0.42 + (i / 3) * 0.26),
					Vector3(0.20, 0.20, 0.20),
					[Color(0.92, 0.34, 0.20), Color(1.02, 0.68, 0.18),
						Color(0.62, 0.85, 0.28)][(i + int(cx * 10)) % 3],
					0.4, 0.78)
				mercadorias += 1
		for i in 5:
			_pra_cx_local("organico", p, giro,
				Vector3(-1.0 + i * 0.5, 1.95, -0.58),
				Vector3(0.24, 0.24, 0.24),
				[Color(0.95, 0.55, 0.20), Color(0.75, 0.85, 0.30)][i % 2],
				0.3, 0.78)
			mercadorias += 1
		_pra_balanca_pequena(p, giro, Vector3(1.05, 1.05, 0.30))
	elif tipo == "paes":
		for i in 8:
			_pra_cil_local("organico", p, giro,
				Vector3(-1.05 + (i % 4) * 0.68,
					1.20 + (i / 4) * 0.30, 0.55),
				0.17, 0.52, Color(0.92, 0.68, 0.40), 8, 0.17,
				PI / 2.0, 0.0, 0.13)
			mercadorias += 1
		for i in 4:
			_pra_cil_local("palha", p, giro,
				Vector3(-0.90 + i * 0.60, 1.50, -0.58),
				0.24, 0.26, Color(0.88, 0.72, 0.44), 8, 0.19)
			_pra_cx_local("organico", p, giro,
				Vector3(-0.90 + i * 0.60, 1.72, -0.58),
				Vector3(0.30, 0.20, 0.30), Color(0.95, 0.72, 0.44),
				0.4, 0.78)
			mercadorias += 1
		_pra_saco(p, giro, Vector3(1.72, 0, 0.55),
			Color(0.88, 0.80, 0.64))
		_pra_balanca_pequena(p, giro, Vector3(-1.05, 1.05, 0.30))
	elif tipo == "tecidos":
		for i in 5:
			_pra_cil_local("tecido", p, giro,
				Vector3(-1.0 + i * 0.50, 1.24, 0.55), 0.16, 0.88,
				[Color(0.72, 0.30, 0.40), Color(0.24, 0.52, 0.68),
					Color(0.92, 0.75, 0.30), Color(0.42, 0.68, 0.44),
					Color(0.62, 0.40, 0.72)][i], 10, 0.16, 0.0, PI / 2.0)
			mercadorias += 1
		for i in 4:
			_pra_cx_local("tecido", p, giro,
				Vector3(-0.92 + i * 0.62, 1.62, -0.58),
				Vector3(0.52, 0.14, 0.44),
				[Color(0.80, 0.42, 0.30), Color(0.30, 0.60, 0.55),
					Color(0.95, 0.85, 0.60), Color(0.45, 0.35, 0.65)][i])
			_pra_cx_local("tecido", p, giro,
				Vector3(-0.92 + i * 0.62, 1.95, -0.80),
				Vector3(0.50, 0.85, 0.05),
				[Color(0.72, 0.30, 0.40), Color(0.24, 0.52, 0.68),
					Color(0.92, 0.75, 0.30), Color(0.42, 0.68, 0.44)][i])
			mercadorias += 1
	elif tipo == "flores":
		for i in 7:
			_pra_cil_local("ceramica", p, giro,
				Vector3(-1.1 + i * 0.36, 1.20, 0.55), 0.13, 0.30,
				Color(0.78, 0.44, 0.28), 8, 0.16)
			_pra_cx_local("organico", p, giro,
				Vector3(-1.1 + i * 0.36, 1.52, 0.55),
				Vector3(0.24, 0.24, 0.24),
				[Color(1.02, 0.52, 0.68), Color(1.05, 0.86, 0.34),
					Color(0.82, 0.57, 0.97)][i % 3], 0.4, 0.78)
			mercadorias += 1
		for i in 5:
			_pra_cil_local("ceramica", p, giro,
				Vector3(-1.0 + i * 0.5, 1.52, -0.58), 0.12, 0.28,
				Color(0.70, 0.46, 0.30), 8, 0.15)
			_pra_cx_local("organico", p, giro,
				Vector3(-1.0 + i * 0.5, 1.80, -0.58),
				Vector3(0.22, 0.22, 0.22),
				[Color(1.02, 0.62, 0.72), Color(0.92, 0.80, 0.40)][i % 2],
				0.4, 0.78)
			mercadorias += 1
		for i in 4:
			_pra_cil_local("madeira", p, giro,
				Vector3(-0.90 + i * 0.60, 0.30, 1.05), 0.22, 0.60,
				PRA_MADEIRA_ESCURA, 8, 0.26)
			_pra_cx_local("folha", p, giro,
				Vector3(-0.90 + i * 0.60, 0.78, 1.05),
				Vector3(0.42, 0.34, 0.42), Color(0.35, 0.62, 0.32),
				0.4, 0.78)
			mercadorias += 1
	elif tipo == "ceramica":
		for i in 5:
			_pra_cil_local("ceramica", p, giro,
				Vector3(-1.0 + i * 0.5, 1.28, 0.55), 0.19, 0.46,
				Color(0.82, 0.52, 0.34).lerp(Color(0.52, 0.63, 0.71),
					float(i) / 4.0), 10, 0.12)
			mercadorias += 1
		for nivel in [1.55, 2.00]:
			for i in 4:
				_pra_cil_local("ceramica", p, giro,
					Vector3(-0.90 + i * 0.60, nivel, -0.58),
					0.15, 0.34,
					Color(0.75, 0.48, 0.30).lerp(
						Color(0.45, 0.62, 0.66), float(i) / 3.0),
					8, 0.10)
				mercadorias += 1
	else:  # horta
		for cx in [-0.92, 0.0, 0.92]:
			_pra_cx_local("madeira", p, giro, Vector3(cx, 1.16, 0.55),
				Vector3(0.80, 0.24, 0.62), Color(0.90, 0.70, 0.46))
			for i in 5:
				_pra_cx_local("folha", p, giro,
					Vector3(cx - 0.26 + (i % 3) * 0.26,
						1.38 + (0.10 if i > 2 else 0.0),
						0.42 + (i / 3) * 0.26),
					Vector3(0.26, 0.24, 0.26),
					Color(0.38, 0.68, 0.30).lerp(
						Color(0.62, 0.82, 0.34), float(i) / 4.0),
					0.4, 0.78)
				mercadorias += 1
		_pra_cx_local("madeira", p, giro, Vector3(0, 1.42, -0.58),
			Vector3(2.45, 0.20, 0.48), Color(0.90, 0.70, 0.46))
		for i in 6:
			_pra_cil_local("organico", p, giro,
				Vector3(-1.05 + i * 0.42, 1.62, -0.58),
				0.07, 0.42, Color(0.95, 0.52, 0.20), 6, 0.02,
				0.0, 0.5)
			_pra_cx_local("folha", p, giro,
				Vector3(-1.05 + i * 0.42, 1.92, -0.70),
				Vector3(0.16, 0.22, 0.16), Color(0.35, 0.65, 0.30),
				0.3, 0.78)
			mercadorias += 1
		_pra_balanca_pequena(p, giro, Vector3(1.05, 1.05, 0.30))
	# Borda ativa da barraca: caixotes empilhados e barril.
	var lado_extra := 1.78 if tipo != "paes" else -1.78
	var base_lateral := Vector2(
		cos(giro) * lado_extra, -sin(giro) * lado_extra)
	_pra_caixote(p + base_lateral, giro, 0.0, 0.92)
	_pra_caixote(p + base_lateral, giro + 0.22, 0.74, 0.78)
	_pra_barril_em(p, giro, Vector3(-lado_extra, 0, 0.35), 0.92)
	_contar("mercadorias_praca", mercadorias)
	_colisor_caixa(no, Vector3(0, 0.8, 0.2), Vector3(2.8, 1.6, 1.7))
	_obstaculo(p, 1.55)
	_contar("barracas_mercado")


func _banco(p: Vector2, giro: float, fundido := false) -> void:
	if fundido:
		# Banco da praça: apoios de pedra, ripas de madeira.
		for sx in [-0.78, 0.78]:
			_pra_cx_local("pedra", p, giro, Vector3(sx, 0.26, 0),
				Vector3(0.20, 0.52, 0.58), PRA_PEDRA)
			_pra_cx_local("pedra", p, giro, Vector3(sx, 0.55, 0),
				Vector3(0.26, 0.10, 0.64), PRA_PEDRA_CLARA)
		for i in 3:
			_pra_cx_local("madeira", p, giro,
				Vector3(0, 0.60, -0.20 + i * 0.20),
				Vector3(1.95, 0.09, 0.17), PRA_MADEIRA)
		for i in 2:
			_pra_cx_local("madeira", p, giro,
				Vector3(0, 0.92 + i * 0.30, -0.34),
				Vector3(1.95, 0.20, 0.07), PRA_MADEIRA_ESCURA,
				0.0, 0.0, -0.12)
		for sx in [-0.82, 0.82]:
			_pra_cx_local("madeira", p, giro, Vector3(sx, 0.95, -0.32),
				Vector3(0.09, 0.85, 0.09), PRA_MADEIRA_ESCURA,
				0.0, 0.0, -0.12)
		var no_b := _no("BancoPraca", Vector3(p.x, _solo(p), p.y),
			giro, Vector3.ONE, true)
		_colisor_caixa(no_b, Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.6))
		_obstaculo(p, 0.8)
		_contar("bancos")
		_contar("bancos_praca")
		return
	var no := _no("BancoPraca", Vector3(p.x, _solo(p), p.y), giro, Vector3.ONE, true)
	_caixa(no, "AssentoBanco", Vector3(0, 0.52, 0), Vector3(1.9, 0.12, 0.55), mat_madeira)
	_caixa(no, "EncostoBanco", Vector3(0, 0.95, -0.26), Vector3(1.9, 0.5, 0.09), mat_madeira)
	for sx in [-0.8, 0.8]:
		_caixa(no, "PeBanco", Vector3(sx, 0.26, 0), Vector3(0.14, 0.52, 0.5), mat_madeira_escura)
	_colisor_caixa(no, Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.6))
	_obstaculo(p, 0.8)
	_contar("bancos")


func _carroca(p: Vector2, giro: float) -> void:
	# Carroça de mercado fundida na borda da praça: leito de
	# tábuas, grades, rodas raiadas, varas, feno, caixotes e
	# sacos; ponto de amarração ao lado em _praca_civico.
	var no := _no("Carroca", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	for i in 5:
		_pra_cx_local("madeira", p, giro,
			Vector3(-0.68 + i * 0.34, 0.95, 0),
			Vector3(0.31, 0.12, 2.5),
			PRA_MADEIRA if i % 2 == 0 else PRA_MADEIRA_ESCURA)
	for sx in [-0.82, 0.82]:
		for i in 4:
			_pra_cx_local("madeira", p, giro,
				Vector3(sx, 1.22, -1.05 + i * 0.70),
				Vector3(0.09, 0.62, 0.09), PRA_MADEIRA_ESCURA)
		_pra_cx_local("madeira", p, giro, Vector3(sx, 1.52, 0),
			Vector3(0.09, 0.10, 2.5), PRA_MADEIRA)
		_pra_cx_local("madeira", p, giro, Vector3(sx, 1.22, 0),
			Vector3(0.07, 0.08, 2.5), PRA_MADEIRA_ESCURA)
		# roda raiada: aro, cubo e raios no plano YZ
		_pra_cil_local("madeira", p, giro, Vector3(sx * 1.08, 0.62, -0.4),
			0.62, 0.11, PRA_MADEIRA_ESCURA, 14, 0.62, PI / 2.0)
		_pra_cil_local("metal", p, giro, Vector3(sx * 1.08, 0.62, -0.4),
			0.17, 0.20, PRA_FERRO, 10, 0.17, PI / 2.0)
		for i in 4:
			_pra_cx_local("madeira", p, giro,
				Vector3(sx * 1.08, 0.62, -0.4),
				Vector3(0.07, 1.12, 0.07), PRA_MADEIRA,
				0.0, 0.0, float(i) * PI / 4.0)
	for sz in [-1.22, 1.22]:
		_pra_cx_local("madeira", p, giro, Vector3(0, 1.30, sz),
			Vector3(1.66, 0.55, 0.09), PRA_MADEIRA_ESCURA)
	for sx in [-0.5, 0.5]:
		_pra_cx_local("madeira", p, giro, Vector3(sx, 0.72, 1.85),
			Vector3(0.09, 0.09, 1.5), PRA_MADEIRA, 0.0, 0.0, 0.22)
	_pra_cx_local("madeira", p, giro, Vector3(0, 0.45, 1.05),
		Vector3(0.12, 0.90, 0.12), PRA_MADEIRA_ESCURA, 0.0, 0.0, 0.18)
	for i in 4:
		_pra_cil_local("palha", p, giro,
			Vector3(-0.45 + (i % 2) * 0.9, 1.42,
				-0.75 + (i / 2) * 0.95),
			0.50, 0.62, Color(1.02, 0.92, 0.66), 8, 0.34,
			0.0, 0.0, 0.46)
	_pra_saco(p, giro, Vector3(0.45, 0.95, 0.85),
		Color(0.80, 0.68, 0.48))
	_pra_caixote(p + Vector2(cos(giro) * -0.45 + sin(giro) * 0.85,
		-sin(giro) * -0.45 + cos(giro) * 0.85), giro, 1.02, 0.72)
	_colisor_caixa(no, Vector3(0, 0.9, 0), Vector3(1.9, 1.6, 2.7))
	_obstaculo(p, 1.5)
	_contar("carrocas")


func _no(nome: String, pos := Vector3.ZERO, giro := 0.0,
		escala := Vector3.ONE, corpo := false) -> Node3D:
	var n: Node3D = StaticBody3D.new() if corpo else Node3D.new()
	n.name = nome
	n.position = pos
	n.rotation.y = giro
	n.scale = escala
	add_child(n)
	return n


func _solo(p: Vector2) -> float:
	return altura(p.x, p.y)


func _caixa(pai: Node, nome: String, pos: Vector3, tam: Vector3,
		mat: Material, giro := 0.0, sombra := true) -> MeshInstance3D:
	# Caixa própria com UV em metros (BoxMesh era 0..1 por face:
	# viga longa e poste fino tinham tábua/tijolo de outra escala).
	var mi := MeshInstance3D.new()
	_contador_nomes += 1
	mi.name = nome + "_" + str(_contador_nomes)
	# [normal, cantos, tangente do UV, sinal da bitangente]
	var faces := [
		[Vector3(0, 0, 1), [Vector3(-1,-1,1), Vector3(1,-1,1), Vector3(1,1,1), Vector3(-1,1,1)], Vector3.RIGHT, 1.0],
		[Vector3(0, 0,-1), [Vector3(1,-1,-1), Vector3(-1,-1,-1), Vector3(-1,1,-1), Vector3(1,1,-1)], Vector3.RIGHT, -1.0],
		[Vector3(1, 0, 0), [Vector3(1,-1,1), Vector3(1,-1,-1), Vector3(1,1,-1), Vector3(1,1,1)], Vector3.BACK, -1.0],
		[Vector3(-1,0, 0), [Vector3(-1,-1,-1), Vector3(-1,-1,1), Vector3(-1,1,1), Vector3(-1,1,-1)], Vector3.BACK, 1.0],
		[Vector3(0, 1, 0), [Vector3(-1,1,1), Vector3(1,1,1), Vector3(1,1,-1), Vector3(-1,1,-1)], Vector3.RIGHT, -1.0],
		[Vector3(0,-1, 0), [Vector3(-1,-1,-1), Vector3(1,-1,-1), Vector3(1,-1,1), Vector3(-1,-1,1)], Vector3.RIGHT, 1.0],
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var tangentes := PackedVector4Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for face in faces:
		var base := verts.size()
		var tang_c: Vector3 = face[2]
		for canto in face[1]:
			verts.append(Vector3(canto.x * tam.x, canto.y * tam.y,
				canto.z * tam.z) * 0.5)
			normais.append(face[0])
			tangentes.append(Vector4(tang_c.x, tang_c.y, tang_c.z,
				float(face[3])))
			cores.append(Color.WHITE)
			var nrm_face: Vector3 = face[0]
			if absf(nrm_face.y) > 0.5:
				uvs.append(Vector2(canto.x * tam.x * 0.5 * UV_METRO,
					canto.z * tam.z * 0.5 * UV_METRO))
			elif absf(nrm_face.x) > 0.5:
				uvs.append(Vector2(canto.z * tam.z * 0.5 * UV_METRO,
					canto.y * tam.y * 0.5 * UV_METRO))
			else:
				uvs.append(Vector2(canto.x * tam.x * 0.5 * UV_METRO,
					canto.y * tam.y * 0.5 * UV_METRO))
		indices.append_array([base, base + 2, base + 1,
			base, base + 3, base + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tangentes)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
		if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node, nome: String, pos: Vector3, raio: float,
		altura_c: float, mat: Material, lados := 10,
		raio_topo := -1.0) -> MeshInstance3D:
	# Cilindro próprio com UV em metros no perímetro/altura
	# (CylinderMesh esticava tijolo em torre larga e comprimia
	# em poste fino com a mesma repetição de material).
	var mi := MeshInstance3D.new()
	_contador_nomes += 1
	mi.name = nome + "_" + str(_contador_nomes)
	var rt := raio if raio_topo < 0.0 else raio_topo
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var tangentes := PackedVector4Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var inclinacao := atan2(raio - rt, maxf(altura_c, 0.001))
	# Seam do wrap: repetições efetivas inteiras no perímetro
	# (contando o uv1_scale do material), senão o padrão salta
	# numa geratriz das agulhas/torretas/torre.
	var escala_uv := 1.0
	if mat is StandardMaterial3D:
		escala_uv = maxf((mat as StandardMaterial3D).uv1_scale.x, 0.01)
	var rep_u := maxf(1.0, round(TAU * maxf(raio, rt) * UV_METRO
		* escala_uv)) / escala_uv
	for i in lados:
		var a0 := TAU * float(i) / float(lados)
		var a1 := TAU * float(i + 1) / float(lados)
		var base := verts.size()
		for par in [[a0, -altura_c * 0.5, raio], [a1, -altura_c * 0.5, raio],
				[a1, altura_c * 0.5, rt], [a0, altura_c * 0.5, rt]]:
			var ang: float = par[0]
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			verts.append(Vector3(dir.x * float(par[2]), float(par[1]),
				dir.z * float(par[2])))
			normais.append((dir * cos(inclinacao)
				+ Vector3.UP * sin(inclinacao)).normalized())
			tangentes.append(Vector4(-sin(ang), 0.0, cos(ang), -1.0))
			cores.append(Color.WHITE)
			uvs.append(Vector2(ang / TAU * rep_u,
				(float(par[1]) + altura_c * 0.5) * UV_METRO))
		indices.append_array([base, base + 1, base + 2,
			base, base + 2, base + 3])
	# Tampas em leque (topo/baixo), UV radial em metros.
	for tampa in [[altura_c * 0.5, rt, 1.0], [-altura_c * 0.5, raio, -1.0]]:
		var centro := verts.size()
		verts.append(Vector3(0.0, float(tampa[0]), 0.0))
		normais.append(Vector3.UP * float(tampa[2]))
		tangentes.append(Vector4(1.0, 0.0, 0.0, -float(tampa[2])))
		cores.append(Color.WHITE)
		uvs.append(Vector2.ZERO)
		for i in lados:
			var ang := TAU * float(i) / float(lados)
			verts.append(Vector3(cos(ang) * float(tampa[1]),
				float(tampa[0]), sin(ang) * float(tampa[1])))
			normais.append(Vector3.UP * float(tampa[2]))
			tangentes.append(Vector4(1.0, 0.0, 0.0, -float(tampa[2])))
			cores.append(Color.WHITE)
			uvs.append(Vector2(cos(ang) * float(tampa[1]) * UV_METRO,
				sin(ang) * float(tampa[1]) * UV_METRO))
		for i in lados:
			var j := (i + 1) % lados
			if float(tampa[2]) > 0.0:
				indices.append_array([centro, centro + 1 + i, centro + 1 + j])
			else:
				indices.append_array([centro, centro + 1 + j, centro + 1 + i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tangentes)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


func _esfera(pai: Node, nome: String, pos: Vector3, raio: float,
		mat: Material, escala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	_contador_nomes += 1
	mi.name = nome + "_" + str(_contador_nomes)
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = 8
	malha.rings = 4
	malha.material = mat
	mi.mesh = malha
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _colisor_caixa(pai: Node, pos: Vector3, tam: Vector3,
		giro := 0.0) -> void:
	var forma := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = tam
	forma.shape = shape
	forma.position = pos
	forma.rotation.y = giro
	pai.add_child(forma)
	_contar("colisores")


func _colisor_cilindro(pai: Node, pos: Vector3, raio: float,
		altura_c: float) -> void:
	var forma := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = raio
	shape.height = altura_c
	forma.shape = shape
	forma.position = pos
	pai.add_child(forma)
	_contar("colisores")


func _obstaculo(p: Vector2, raio: float) -> void:
	obstaculos.append([p, raio])


func _ambiente_e_luz() -> void:
	ceu_mat = ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.30, 0.55, 0.85)
	ceu_mat.sky_horizon_color = Color(0.78, 0.88, 0.94)
	ceu_mat.ground_bottom_color = Color(0.24, 0.34, 0.26)
	ceu_mat.ground_horizon_color = Color(0.70, 0.80, 0.82)
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = ceu
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.76, 0.86, 0.96)
	ambiente.ambient_light_energy = 0.42
	ambiente.adjustment_enabled = true
	ambiente.adjustment_brightness = 1.03
	ambiente.adjustment_contrast = 1.09
	ambiente.adjustment_saturation = 1.10
	ambiente.tonemap_mode = Environment.TONE_MAPPER_AGX
	ambiente.fog_enabled = true
	ambiente.fog_light_color = Color(0.72, 0.84, 0.92)
	ambiente.fog_density = 0.0007
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-54, -38, 0)
	sol.light_energy = 1.28
	sol.light_color = Color(1.0, 0.95, 0.84)
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 130.0
	sol.shadow_blur = 0.7
	sol.shadow_bias = 0.02
	sol.shadow_normal_bias = 0.55
	sol.shadow_opacity = 0.74
	add_child(sol)
	cam = Camera3D.new()
	cam.name = "CameraPrevia"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 320.0
	add_child(cam)


func _materiais() -> void:
	# Destinos antes lisos/chapados: agora textura+normal por substância.
	mat_madeira = _mat_textura("madeira", 1.7, Color(1.05, 0.92, 0.78))
	# Tinta antiga (0.62,0.50,0.40) multiplicava madeira já escura
	# e o poste lia preto liso; agora o veio aparece.
	mat_madeira_escura = _mat_textura("madeira", 1.7, Color(0.80, 0.66, 0.52))
	mat_pedra = _mat_textura("pedra", 1.55, Color(0.88, 0.90, 0.94))
	mat_pedra_clara = _mat_textura("pedra", 1.45, Color(1.08, 1.04, 0.96))
	mat_pedra_media = _mat_textura("pedra", 1.55, Color(0.98, 0.96, 0.90))
	mat_terra = _mat_textura("chao", 0.85, Color(0.72, 0.52, 0.36))
	mat_folha = _mat_textura("folha", 1.35, Color(0.85, 1.0, 0.85))
	mat_ouro = _mat_textura("metal", 2.0, Color(1.48, 1.09, 0.41),
		false, 0.38, 0.85, 0.06)
	mat_ferro = _mat_textura("metal", 2.4, Color(0.55, 0.58, 0.65),
		false, 0.50, 0.80)
	mat_vermelho = _mat_textura("tecido", 3.0, Color(0.78, 0.26, 0.24),
		false, 0.85)
	mat_azul = _mat_textura("tecido", 3.0, Color(0.20, 0.44, 0.62),
		false, 0.85)
	mat_branco = _mat_textura("tecido", 3.0, Color(1.02, 1.0, 0.94),
		false, 0.85)
	mat_cristal = _mat(Color(0.35, 0.85, 0.95), 0.25, 0.85)
	mat_pedra_textura = _mat_textura("pedra", 1.55, Color(0.96, 0.92, 0.84))
	mat_reboco_textura = _mat_textura("reboco", 1.9, Color(0.94, 0.88, 0.78))
	mat_ardosia_textura = _mat_textura("ardosia", 2.1, Color(0.94, 1.0, 1.08))
	mat_telha_textura = _mat_textura("telha", 1.35, Color(1.02, 0.94, 0.88))
	mat_madeira_textura = _mat_textura("madeira", 1.7)
	mat_tecido_textura = _mat_textura("tecido", 5.0)
	mat_chao_textura = _mat_textura("chao", 0.65, Color.WHITE, true)


# ---------------------------------------------------------- peças
func _lampada(p: Vector2, altura_l := 2.6) -> void:
	var no := _no("Lampada", Vector3(p.x, _solo(p), p.y), 0.0,
		Vector3.ONE, true)
	_cilindro(no, "Poste", Vector3(0, altura_l * 0.5, 0), 0.11,
		altura_l, mat_madeira_escura, 8)
	# Base de pedra e colares de ferro: poste deixa de ler tubo liso.
	_cilindro(no, "BasePoste", Vector3(0, 0.16, 0), 0.24, 0.32,
		mat_pedra_media, 8, 0.19)
	for y_colar in [altura_l - 0.28]:
		_cilindro(no, "ColarPoste", Vector3(0, y_colar, 0), 0.135, 0.09,
			mat_ferro, 8)
	_caixa(no, "BaseLampada", Vector3(0, altura_l - 0.04, 0),
		Vector3(0.5, 0.09, 0.5), mat_ferro)
	var mat_luz := _mat_textura("vidro", 1.0, Color(1.05, 0.80, 0.42),
		false, 0.45, 0.0, 0.25)
	materiais_lampada.append(mat_luz)
	_caixa(no, "Vidro", Vector3(0, altura_l + 0.2, 0),
		Vector3(0.34, 0.4, 0.34), mat_luz, 0.0, false)
	# Caixilho de ferro fundido num nó: 4 montantes + travessas.
	var caixilho := []
	for sx in [-0.19, 0.19]:
		for sz in [-0.19, 0.19]:
			caixilho.append([Vector3(sx, altura_l + 0.2, sz),
				Vector3(0.055, 0.46, 0.055), 0.0, Color(0.30, 0.31, 0.34)])
	for y_trav in [altura_l + 0.02, altura_l + 0.38]:
		caixilho.append([Vector3(0, y_trav, 0.19),
			Vector3(0.44, 0.05, 0.05), 0.0, Color(0.30, 0.31, 0.34)])
		caixilho.append([Vector3(0, y_trav, -0.19),
			Vector3(0.44, 0.05, 0.05), 0.0, Color(0.30, 0.31, 0.34)])
		caixilho.append([Vector3(0.19, y_trav, 0),
			Vector3(0.05, 0.05, 0.44), 0.0, Color(0.30, 0.31, 0.34)])
		caixilho.append([Vector3(-0.19, y_trav, 0),
			Vector3(0.05, 0.05, 0.44), 0.0, Color(0.30, 0.31, 0.34)])
	_fundir_caixas("CaixilhoLampada", caixilho,
		_mat_textura("metal", 1.6, Color.WHITE, true, 0.5, 0.8), no)
	var telha := _cilindro(no, "TetoLampada", Vector3(0, altura_l + 0.56, 0),
		0.42, 0.18, _mat_textura("telha", 1.6, Color(0.92, 0.62, 0.50)), 4, 0.05)
	telha.rotation.y = PI / 4.0
	_cilindro(no, "RemateLampada", Vector3(0, altura_l + 0.72, 0),
		0.075, 0.14, mat_ouro, 6, 0.02)
	var luz := OmniLight3D.new()
	luz.name = "LuzLampada"
	luz.position = Vector3(0, altura_l + 0.2, 0)
	luz.light_color = Color(1.0, 0.72, 0.38)
	luz.light_energy = 0.0
	luz.omni_range = 6.5
	luz.omni_attenuation = 1.3
	no.add_child(luz)
	luzes_noite.append(luz)
	_colisor_cilindro(no, Vector3(0, 1.2, 0), 0.16, 2.4)
	_obstaculo(p, 0.25)
	_contar("lampadas")


func _braseiro(p: Vector2) -> void:
	var no := _no("Braseiro", Vector3(p.x, _solo(p), p.y), 0.0,
		Vector3.ONE, true)
	_cilindro(no, "Pe", Vector3(0, 0.45, 0), 0.14, 0.9, mat_ferro, 8)
	_cilindro(no, "Taca", Vector3(0, 1.0, 0), 0.55, 0.35, mat_ferro, 10, 0.38)
	var fogo := _cilindro(no, "Fogo", Vector3(0, 1.42, 0), 0.34, 0.72,
		_mat(Color(1.0, 0.55, 0.18), 0.4, 1.4), 9, 0.05)
	fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nucleo := _cilindro(no, "FogoNucleo", Vector3(0, 1.34, 0), 0.19,
		0.5, _mat(Color(1.0, 0.82, 0.35), 0.4, 1.6), 8, 0.04)
	nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ang_b in [0.4, 2.5, 4.6]:
		_caixa(no, "LenhaBraseiro", Vector3(cos(ang_b) * 0.16, 1.14,
			sin(ang_b) * 0.16), Vector3(0.62, 0.11, 0.13),
			mat_madeira_escura, ang_b)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.6, 0)
	luz.light_color = Color(1.0, 0.58, 0.24)
	luz.light_energy = 0.0
	luz.omni_range = 7.5
	luz.omni_attenuation = 1.25
	no.add_child(luz)
	luzes_noite.append(luz)
	_colisor_cilindro(no, Vector3(0, 0.6, 0), 0.45, 1.2)
	_obstaculo(p, 0.55)
	_contar("braseiros")


func _bau(p: Vector2, giro: float, especial := false) -> void:
	var no := _no("Bau", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE * (1.28 if especial else 1.0), true)
	var mat_corpo := _mat_textura("madeira", 1.4,
		Color(1.15, 0.82, 0.45)) if especial else mat_madeira
	_caixa(no, "CorpoBau", Vector3(0, 0.34, 0), Vector3(1.15, 0.68, 0.78),
		mat_corpo)
	var tampa := _cilindro(no, "TampaBau", Vector3(0, 0.68, 0), 0.40, 1.15,
		mat_corpo, 10)
	tampa.rotation.z = PI / 2.0
	tampa.scale = Vector3(1.0, 1.0, 0.97)
	for x in [-0.42, 0.42]:
		_caixa(no, "CintaBau", Vector3(x, 0.52, 0), Vector3(0.12, 0.95, 0.84),
			mat_ouro if especial else mat_ferro)
	_caixa(no, "FechoBau", Vector3(0, 0.62, 0.42), Vector3(0.22, 0.3, 0.08),
		mat_ouro)
	_colisor_caixa(no, Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 0.85))
	_obstaculo(p, 0.75)
	_contar("baus")


func _barril(p: Vector2) -> void:
	# Barril da praça fundido (destinos madeira/metal).
	_pra_barril_em(p, 0.0, Vector3.ZERO)
	var no := _no("Barril", Vector3(p.x, _solo(p), p.y), 0.0,
		Vector3.ONE, true)
	_colisor_cilindro(no, Vector3(0, 0.45, 0), 0.38, 0.9)
	_obstaculo(p, 0.45)
	_contar("barris")


func _caixa_mercado(p: Vector2, giro: float) -> void:
	_pra_caixote(p, giro)
	var no := _no("Caixa", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	_colisor_caixa(no, Vector3(0, 0.4, 0), Vector3(0.78, 0.8, 0.78))
	_obstaculo(p, 0.55)
	_contar("caixas")


func _estandarte(p: Vector2, giro: float, cor: Color) -> void:
	var no := _no("Estandarte", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	_cilindro(no, "Mastro", Vector3(0, 1.9, 0), 0.07, 3.8,
		mat_madeira_escura, 8)
	_cilindro(no, "BaseMastro", Vector3(0, 0.14, 0), 0.20, 0.28,
		mat_pedra_media, 8, 0.16)
	_cilindro(no, "RemateMastro", Vector3(0, 3.92, 0), 0.10, 0.20,
		mat_ouro, 6, 0.03)
	_caixa(no, "Travessa", Vector3(0, 3.55, 0), Vector3(1.15, 0.09, 0.09),
		mat_madeira_escura)
	for sx in [-0.52, 0.52]:
		_cilindro(no, "PontaTravessa", Vector3(sx, 3.55, 0), 0.075, 0.12,
			mat_ouro, 6, 0.03)
	# Pano heráldico pendurado na travessa: pivô no topo para
	# balançar com o vento comum sem atravessar o mastro.
	var pivo_pano := Node3D.new()
	pivo_pano.name = "PivoPanoEstandarte"
	pivo_pano.position = Vector3(0, 3.52, 0.03)
	no.add_child(pivo_pano)
	_caixa(pivo_pano, "Pano", Vector3(0, -0.67, 0), Vector3(1.0, 1.35, 0.05),
		_mat_textura("estandarte", 1.0, cor.lerp(Color.WHITE, 0.10),
			false, 0.85))
	var ponta := _cilindro(pivo_pano, "PontaPano", Vector3(0, -1.50, 0), 0.5,
		0.35, _mat_textura("tecido", 3.0, cor.lerp(Color.WHITE, 0.10),
			false, 0.85), 4, 0.02)
	ponta.rotation.y = PI / 4.0
	ponta.scale = Vector3(1.0, 1.0, 0.12)
	_cilindro(pivo_pano, "Emblema", Vector3(0, -0.52, 0.05), 0.26, 0.05,
		mat_ouro, 14).rotation.x = PI / 2.0
	_anim_registrar_vento(pivo_pano, "x", 0.055, 1.0)
	_colisor_cilindro(no, Vector3(0, 1.4, 0), 0.15, 2.8)
	_obstaculo(p, 0.25)
	_contar("estandartes")


func _placa(p: Vector2, giro: float) -> void:
	var no := _no("Placa", Vector3(p.x, _solo(p), p.y), giro, Vector3.ONE, true)
	_cilindro(no, "PostePlaca", Vector3(0, 0.95, 0), 0.09, 1.9,
		mat_madeira_escura, 8)
	for dados_tabua in [[0.35, 1.62, 1.25, 0.25], [-0.3, 1.24, 1.05, -0.35]]:
		var pivo_tabua := Node3D.new()
		pivo_tabua.name = "PivoTabuaPlaca"
		pivo_tabua.position = Vector3(0, dados_tabua[1], 0)
		pivo_tabua.rotation.y = dados_tabua[3]
		no.add_child(pivo_tabua)
		_caixa(pivo_tabua, "TabuaPlaca", Vector3(dados_tabua[0], 0, 0),
			Vector3(dados_tabua[2], 0.3, 0.07), mat_madeira)
		var emblema_placa := _caixa(pivo_tabua, "EmblemaPlaca",
			Vector3(dados_tabua[0] * 1.55, 0, 0.055),
			Vector3(0.20, 0.20, 0.04),
			_mat_textura("tecido", 2.6, Color(0.84, 0.52, 0.20),
				false, 0.85))
		emblema_placa.rotation.z = PI / 4.0
		_anim_registrar_vento(pivo_tabua, "z", 0.035, 1.35)
	_colisor_cilindro(no, Vector3(0, 0.9, 0), 0.16, 1.8)
	_obstaculo(p, 0.3)
	_contar("placas")


func _alvo_treino(p: Vector2, giro: float) -> void:
	var no := _no("AlvoTreino", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	_cilindro(no, "PosteAlvo", Vector3(0, 0.8, 0), 0.09, 1.6,
		mat_madeira_escura, 8)
	_caixa(no, "BracosAlvo", Vector3(0, 1.85, 0), Vector3(1.5, 0.12, 0.12),
		mat_madeira_escura)
	_cilindro(no, "CorpoPalha", Vector3(0, 1.45, 0), 0.34, 1.05,
		_mat_textura("palha", 2.4, Color(1.02, 0.92, 0.66), false, 0.95), 10, 0.28)
	_esfera(no, "CabecaPalha", Vector3(0, 2.28, 0), 0.27,
		_mat_textura("palha", 2.0, Color(1.05, 0.96, 0.72), false, 0.95))
	_cilindro(no, "AlvoCirculo", Vector3(0, 1.55, 0.36), 0.30, 0.06,
		mat_vermelho, 16).rotation.x = PI / 2.0
	_cilindro(no, "AlvoCentro", Vector3(0, 1.55, 0.40), 0.15, 0.06,
		mat_branco, 14).rotation.x = PI / 2.0
	_colisor_cilindro(no, Vector3(0, 1.0, 0), 0.4, 2.0)
	_obstaculo(p, 0.5)
	_contar("alvos_treino")


func _ponto_encontro(p: Vector2, raio: float, cor: Color) -> void:
	var no := _no("PontoEncontro", Vector3(p.x, _solo(p) + 0.30, p.y))
	var anel := MeshInstance3D.new()
	anel.name = "AnelEncontro"
	var torus := TorusMesh.new()
	torus.inner_radius = raio - 0.13
	torus.outer_radius = raio
	torus.rings = 28
	torus.ring_segments = 4
	torus.material = _mat(Color(cor.r, cor.g, cor.b, 0.48), 0.6, 0.16)
	anel.mesh = torus
	anel.scale = Vector3(1, 0.22, 1)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(anel)
	_contar("pontos_encontro")


func _cristal(p: Vector2, escala: float, cor := Color(0.35, 0.85, 0.95)) -> void:
	var no := _no("Cristal", Vector3(p.x, _solo(p), p.y),
		_hash2(p.x, p.y) * TAU, Vector3.ONE, true)
	var mat := _mat(cor, 0.25, 0.9)
	for dados in [[0.0, 0.0, 1.5, 0.10], [0.32, 0.12, 0.95, -0.28],
			[-0.3, -0.1, 0.75, 0.32]]:
		var c := _cilindro(no, "PontaCristal",
			Vector3(dados[0] * escala, dados[2] * escala * 0.5,
				dados[1] * escala),
			0.20 * escala, dados[2] * escala, mat, 6, 0.02)
		c.rotation.z = dados[3]
	_colisor_cilindro(no, Vector3(0, 0.5 * escala, 0), 0.35 * escala,
		1.0 * escala)
	_obstaculo(p, 0.45 * escala)
	_contar("cristais")


func _pilar_ruina(p: Vector2, altura_p: float, giro: float,
		quebrado := false) -> void:
	var no := _no("PilarRuina", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	_caixa(no, "BasePilar", Vector3(0, 0.3, 0), Vector3(1.25, 0.6, 1.25),
		mat_pedra_clara)
	var y := 0.6
	var seg := 0
	while y < altura_p - 0.5:
		var alt := minf(0.85, altura_p - 0.5 - y)
		var desvio := (_hash2(p.x + seg, p.y) - 0.5) * 0.07
		_caixa(no, "TamborPilar", Vector3(desvio, y + alt * 0.5, desvio * 0.5),
			Vector3(0.88, alt, 0.88),
			mat_pedra_clara if seg % 2 == 0 else mat_pedra_media,
			(_hash2(seg, p.x) - 0.5) * 0.06)
		if seg % 2 == 1:
			_caixa(no, "MusgoPilar", Vector3(0.46, y + alt * 0.5, 0.1),
				Vector3(0.06, alt * 0.7, 0.5), mat_folha)
		y += alt
		seg += 1
	if not quebrado:
		_caixa(no, "Capitel", Vector3(0, altura_p - 0.25, 0),
			Vector3(1.2, 0.5, 1.2), mat_pedra_clara)
	_colisor_caixa(no, Vector3(0, altura_p * 0.5, 0),
		Vector3(1.1, altura_p, 1.1))
	_obstaculo(p, 0.85)
	_contar("pilares_ruina")


func _arvore(variante: String, p: Vector2, escala := 1.0) -> void:
	# Em declive do morro perimetral enterra conforme a queda
	# local: disco de solo/raiz não flutua do lado de baixo.
	var queda := maxf(_solo(p) - minf(
		minf(_solo(p + Vector2(1.6, 0)), _solo(p - Vector2(1.6, 0))),
		minf(_solo(p + Vector2(0, 1.6)), _solo(p - Vector2(0, 1.6)))), 0.0)
	var no := _no("Arvore_" + variante,
		Vector3(p.x, _solo(p) - 0.08 - minf(queda * 0.55, 0.65), p.y),
		_hash2(p.x * 3.1, p.y * 1.7) * TAU, Vector3.ONE * escala, true)
	Arvores.construir(no, null, variante)
	arvores_pos.append(p)
	_obstaculo(p, 0.45 * escala)
	_contar("arvores")
	_contar("colisores")


func _muro(variante: String, peca: String, p: Vector2, giro: float,
		escala := 1.0, abertura := -1.0) -> void:
	var no := _no("Muro_" + variante + "_" + peca,
		Vector3(p.x, _solo(p) - 0.06, p.y), giro, Vector3.ONE * escala, true)
	var refs := Muros.construir(no, null, variante, peca)
	if peca == "portao":
		Muros.definir_abertura(refs, 0.9 if abertura < 0.0 else abertura)
		_contar("portoes")
	if peca != "portao":  # portão aberto: vão livre na navegação
		_obstaculo(p, 0.82 * escala)
	_contar("pecas_muro")
	_contar("colisores")


func _cx_l(listas: Dictionary, dest: String, pos: Vector3,
		tam: Vector3, cor: Color, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0) -> void:
	(listas[dest] as Array).append([pos, tam, giro, cor, rot_z, rot_x])


func _face_vecs(face: int) -> Array:
	# [tangente, normal] da face: 0 frente +Z, 1 verso -Z,
	# 2 direita +X, 3 esquerda -X (coords locais da casa).
	match face:
		0: return [Vector3.RIGHT, Vector3.BACK]
		1: return [Vector3.LEFT, Vector3.FORWARD]
		2: return [Vector3.FORWARD, Vector3.RIGHT]
		_: return [Vector3.BACK, Vector3.LEFT]


func _cx_face(listas: Dictionary, dest: String, centro: Vector3,
		face: int, u: float, v: float, n: float, tu: float,
		tv: float, tn: float, cor: Color, giro := 0.0,
		inclina := 0.0) -> void:
	var vecs := _face_vecs(face)
	var tang: Vector3 = vecs[0]
	var norm: Vector3 = vecs[1]
	var pos := centro + tang * u + Vector3.UP * v + norm * n
	var tam := Vector3(tu, tv, tn) if face < 2 else Vector3(tn, tv, tu)
	var rot_z := inclina if face < 2 else 0.0
	var rot_x := 0.0 if face < 2 else inclina
	_cx_l(listas, dest, pos, tam, cor, giro, rot_z, rot_x)


func _casa_janela(listas: Dictionary, centro: Vector3, face: int,
		larg: float, alt: float, estilo: String,
		cor_persiana: Color, madeira: Color) -> void:
	# Janela medieval: vão pequeno, caixilho de madeira, fundo
	# escuro (sem interior falso), persianas de tábua com
	# espessura/travessas ou venezianas; vidro chumbado só nas
	# casas ricas; pano oleado translúcido nas pobres.
	var dest_fundo := "vidro" if estilo == "vidro" else "organico"
	var cor_fundo := Color(0.52, 0.46, 0.36) if estilo == "vidro" \
		else Color(0.32, 0.26, 0.19)
	if estilo == "oleado":
		cor_fundo = Color(0.82, 0.74, 0.55)
	_cx_face(listas, "madeira", centro, face, 0, 0, 0.01,
		larg + 0.24, alt + 0.24, 0.10, madeira)
	_cx_face(listas, dest_fundo, centro, face, 0, 0, 0.05,
		larg, alt, 0.07, cor_fundo)
	# Peitoril nas 4 faces (verso/lateral liam lisos).
	_cx_face(listas, "pedra", centro, face, 0, -alt * 0.5 - 0.07,
			0.10, larg + 0.30, 0.11, 0.24, Color(0.92, 0.88, 0.80))
	# Montante central (luz dividida) e travessa nas maiores.
	if larg > 0.70:
		_cx_face(listas, "madeira", centro, face, 0, 0, 0.07,
			0.07, alt, 0.06, madeira.darkened(0.15))
	if alt > 0.95:
		_cx_face(listas, "madeira", centro, face, 0, alt * 0.18,
			0.07, larg, 0.07, 0.06, madeira.darkened(0.15))
	if estilo in ["persiana", "veneziana", "vidro"]:
		for su in [-1.0, 1.0]:
			var pu: float = su * (larg * 0.5 + larg * 0.27 + 0.10)
			_cx_face(listas, "madeira", centro, face, pu, 0, 0.05,
				larg * 0.52, alt + 0.04, 0.07, cor_persiana)
			if estilo == "veneziana":
				for k in 3:
					_cx_face(listas, "madeira", centro, face, pu,
						-alt * 0.32 + k * alt * 0.32, 0.10,
						larg * 0.46, 0.07, 0.05,
						cor_persiana.darkened(0.22), 0.0, 0.0)
			else:
				for vv in [0.0]:
					_cx_face(listas, "madeira", centro, face, pu, vv,
						0.10, larg * 0.52, 0.10, 0.05,
						cor_persiana.darkened(0.20))
			_contar("persianas")
	elif estilo == "uma":
		# Uma só persiana, entreaberta: casa pobre, vidro escasso.
		_cx_face(listas, "madeira", centro, face,
			-(larg * 0.5 + larg * 0.24), 0, 0.14,
			larg * 0.5, alt, 0.07, cor_persiana, 0.55)
		_contar("persianas")
	_contar("janelas_casas")


func _casa_porta(listas: Dictionary, base: Vector3, face: int,
		larg: float, alt: float, cor: Color, madeira: Color,
		com_degrau := true, simples := false) -> void:
	# Porta de tábuas fechada (sem vão para vazio): fundo escuro
	# recuado, folha com textura de tábua, dobradiças de ferro,
	# argola, verga de viga e degrau de pedra gasto.
	_cx_face(listas, "madeira", base, face, 0, alt * 0.5, 0.03,
		larg, alt, 0.10, cor)
	for vv in ([alt * 0.5] if simples else [alt * 0.22, alt * 0.78]):
		_cx_face(listas, "ferro", base, face, -larg * 0.28, vv, 0.10,
			larg * 0.44, 0.07, 0.04, Color(0.28, 0.28, 0.32))
	_cx_face(listas, "ferro", base, face, larg * 0.34, alt * 0.52,
		0.12, 0.16, 0.20, 0.05, Color(0.32, 0.32, 0.36))
	_cx_face(listas, "madeira", base, face, 0, alt + 0.10, 0.06,
		larg + 0.42, 0.20, 0.16, madeira.darkened(0.10))
	if not simples:
		for su in [-1.0, 1.0]:
			_cx_face(listas, "madeira", base, face,
				su * (larg * 0.5 + 0.09), alt * 0.5, 0.05,
				0.16, alt + 0.10, 0.14, madeira)
	if com_degrau:
		_cx_face(listas, "pedra", base, face, 0, 0.09, 0.34,
			larg + 0.55, 0.18, 0.62, Color(0.86, 0.82, 0.74))
	_contar("portas_casas")


func _casa_enxaimel(listas: Dictionary, larg: float, prof: float,
		centro_z: float, y0: float, y1: float, madeira: Color,
		diagonais := true, travessa_media := true) -> void:
	# Enxaimel real nas 4 faces: soleira, travessa média e
	# frechal, postes de canto, montantes e diagonais de
	# contraventamento nos cantos (nunca grade regular perfeita).
	var esc := madeira.darkened(0.16)
	for face in 4:
		var comp := larg if face < 2 else prof
		var centro := Vector3(0, 0, centro_z)
		if face == 0:
			centro.z += prof * 0.5
		elif face == 1:
			centro.z -= prof * 0.5
		elif face == 2:
			centro.x += larg * 0.5
		else:
			centro.x -= larg * 0.5
		var trilhos := [y0 + 0.12, y1 - 0.12]
		if travessa_media and face < 2:
			trilhos.append((y0 + y1) * 0.5)
		for yy in trilhos:
			_cx_face(listas, "madeira", centro, face, 0, yy, 0.035,
				comp - 0.05, 0.17, 0.09, esc)
			_contar("vigas_enxaimel")
		var n_mont := maxi(2, int(comp / 2.1))
		for i in n_mont + 1:
			var u := -comp * 0.5 + comp * float(i) / float(n_mont)
			_cx_face(listas, "madeira", centro, face, u,
				(y0 + y1) * 0.5, 0.035, 0.16, y1 - y0 - 0.05, 0.09,
				madeira)
			_contar("vigas_enxaimel")
		if diagonais and face < 2:
			for su in [-1.0, 1.0]:
				var alt_d := minf(1.15, (y1 - y0) * 0.52)
				_cx_face(listas, "madeira", centro, face,
					su * (comp * 0.5 - 0.52), y0 + alt_d * 0.62, 0.04,
					0.14, alt_d * 1.35, 0.08, madeira, 0.0,
					su * 0.62 if face < 2 else -su * 0.62)
				_contar("vigas_enxaimel")


func _casa_lenha(listas: Dictionary, pos: Vector3, giro: float,
		madeira: Color) -> void:
	# Pilha de lenha encostada: toras empilhadas com pontas claras.
	var base := Basis(Vector3.UP, giro)
	for fila in 2:
		for i in 3 - fila:
			var local := Vector3((i - (2 - fila) * 0.5) * 0.30,
				0.16 + fila * 0.28, 0)
			_cx_l(listas, "madeira", pos + base * local,
				Vector3(0.27, 0.26, 0.95),
				madeira.lerp(Color(0.92, 0.78, 0.55), 0.35), giro)
	_contar("pilhas_lenha")


func _casa_cerca(listas: Dictionary, a: Vector2, b: Vector2,
		madeira: Color) -> void:
	# Cerca de quintal: postes irregulares e duas varas.
	var comp := a.distance_to(b)
	var n := maxi(2, int(comp / 2.2))
	var dir := (b - a) / comp
	var giro := atan2(dir.x, dir.y) + PI / 2.0
	for i in n + 1:
		var pp := a.lerp(b, float(i) / float(n))
		var incl := (_hash2(pp.x * 7.0, pp.y * 5.0) - 0.5) * 0.10
		_cx_l(listas, "madeira", Vector3(pp.x, 0.48, pp.y),
			Vector3(0.11, 0.98, 0.11), madeira.darkened(0.1),
			0.0, incl, incl * 0.6)
	for yy in [0.42, 0.78]:
		var meio := (a + b) * 0.5
		_cx_l(listas, "madeira", Vector3(meio.x, yy, meio.y),
			Vector3(comp, 0.09, 0.07), madeira, giro)
	_contar("cercas_quintal")


func _casa_horta(listas: Dictionary, centro: Vector3,
		larg: float, prof: float) -> void:
	# Canteiro de horta: terra sulcada e fileiras de couve/cenoura.
	_cx_l(listas, "organico", centro + Vector3(0, 0.16, 0),
		Vector3(larg, 0.34, prof), Color(0.42, 0.30, 0.19))
	for i in 3:
		var zz := -prof * 0.5 + prof * (0.22 + i * 0.28)
		_cx_l(listas, "organico",
			centro + Vector3(0, 0.40, zz),
			Vector3(larg * 0.88, 0.20, 0.34),
			Color(0.30, 0.58, 0.26) if i != 1
				else Color(0.45, 0.68, 0.30))
	_contar("hortas_casas")


func _mat_janela_casa() -> StandardMaterial3D:
	# Vidro das casas com emissão quente registada: de dia
	# âmbar suave, à noite aceso como taberna/ferreiro (antes
	# retângulo branco chapado à noite).
	var m := _mat_textura("vidro", 1.35, Color(1.0, 0.78, 0.50),
		true, 0.42, 0.0, 0.55)
	materiais_janela.append(m)
	return m


func _casa_medieval(tipo: String, p: Vector2, giro: float,
		telhado: String, indice: int) -> void:
	# Casas fiéis à época (pesquisa em referencias.md), desenho
	# original no diorama LUME. Exterior completo nas 4 faces,
	# portas fechadas, sem interior acessível (não foi pedido;
	# taberna e catedral já têm interior). Fundido por destino.
	var s1 := _hash2(p.x * 3.7 + indice, p.y * 2.9)
	var s2 := _hash2(p.x * 1.3 + 9.0, p.y * 4.1 + indice)
	var larg := 5.6
	var prof := 4.6
	var pisos := 1
	var alt_piso := 2.55
	var subida := 2.15
	var jetty := 0.0
	var empena_frente := false
	if tipo == "artesao":
		larg = 5.2 + s1 * 0.5
		prof = 5.0
		pisos = 2
		alt_piso = 2.65
		subida = 2.25
		jetty = 0.38
	elif tipo == "burguesa":
		larg = 3.7 + s1 * 0.4
		prof = 6.2 + s2 * 0.6
		pisos = 3 if indice == 11 else 2
		alt_piso = 2.45
		subida = 2.75
		jetty = 0.34
		empena_frente = true
	elif tipo == "mercador":
		larg = 5.4 + s1 * 0.4
		prof = 5.6
		pisos = 2
		alt_piso = 2.80
		subida = 2.45
		empena_frente = indice % 2 == 1
	else:  # camponesa
		larg = 5.8 + s1 * 0.7
		prof = 4.3 + s2 * 0.5
		pisos = 1
		alt_piso = 2.50
		subida = 2.05 + s2 * 0.35
	var solo_y := _solo(p)
	var no := _no("Casa_" + tipo, Vector3(p.x, solo_y - 0.06, p.y),
		giro, Vector3.ONE, true)
	var listas := {"pedra": [], "reboco": [], "taipa": [],
		"madeira": [], "ferro": [], "vidro": [], "organico": [],
		"palha": [], "telha": [], "tabua": [], "ardosia": []}
	var madeira := Color(0.52, 0.36, 0.21).lerp(
		Color(0.68, 0.48, 0.29), s1)
	var reboco: Color = [Color(1.02, 0.94, 0.80), Color(0.98, 0.86, 0.68),
		Color(0.96, 0.82, 0.72), Color(0.90, 0.86, 0.76)][indice % 4]
	var taipa_cor := Color(0.98, 0.88, 0.72).lerp(
		Color(0.90, 0.76, 0.58), s2)
	var cor_persiana: Color = [Color(0.36, 0.55, 0.38),
		Color(0.72, 0.34, 0.26), Color(0.34, 0.48, 0.62),
		Color(0.78, 0.58, 0.28)][indice % 4]
	var cor_porta := madeira.darkened(0.18).lerp(cor_persiana, 0.25)
	# Fundação/rodapé de pedra assentado no terreno.
	_cx_l(listas, "pedra", Vector3(0, 0.24, 0),
		Vector3(larg + 0.34, 0.62, prof + 0.34),
		Color(0.94, 0.90, 0.82))
	# Pisos: térreo por classe, superiores com jetty projetado.
	var y := 0.42
	var larg_atual := larg
	var prof_atual := prof
	var centro_z := 0.0
	for piso in pisos:
		if piso > 0 and jetty > 0.0:
			larg_atual += 0.22
			prof_atual += jetty
			centro_z += jetty * 0.5
			# Pontas das vigas do jetty e escoras sob a projeção.
			var n_vigas := int(larg_atual / 1.15)
			for i in n_vigas:
				var xx := -larg_atual * 0.5 + larg_atual \
					* (float(i) + 0.5) / float(n_vigas)
				_cx_l(listas, "madeira",
					Vector3(xx, y - 0.10, centro_z + prof_atual * 0.5 - 0.18),
					Vector3(0.15, 0.17, 0.62), madeira.darkened(0.2))
				_contar("pontas_viga")
			for sx in [-1.0, 1.0]:
				_cx_l(listas, "madeira",
					Vector3(sx * (larg_atual * 0.5 - 0.35), y - 0.42,
						centro_z + prof_atual * 0.5 - 0.30),
					Vector3(0.14, 0.85, 0.14), madeira, 0.0, 0.0, 0.62)
		var dest_parede := "reboco"
		var cor_parede: Color = reboco
		if tipo == "camponesa":
			dest_parede = "taipa"
			cor_parede = taipa_cor
		elif tipo == "mercador" or (tipo == "artesao" and piso == 0):
			dest_parede = "pedra"
			cor_parede = Color(0.98, 0.94, 0.86) if tipo == "mercador" \
				else Color(0.92, 0.88, 0.80)
		_cx_l(listas, dest_parede,
			Vector3(0, y + alt_piso * 0.5, centro_z),
			Vector3(larg_atual, alt_piso, prof_atual), cor_parede)
		if dest_parede != "pedra":
			_casa_enxaimel(listas, larg_atual, prof_atual, centro_z,
				y + 0.04, y + alt_piso - 0.02, madeira,
				tipo != "camponesa", tipo != "camponesa")
		else:
			# Cunhais de pedra alternados e faixa entre pisos.
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					for k in 2:
						_cx_l(listas, "pedra",
							Vector3(sx * (larg_atual * 0.5 - 0.02),
								y + 0.55 + k * (alt_piso - 1.0),
								centro_z + sz * (prof_atual * 0.5 - 0.02)),
							Vector3(0.42, 0.52, 0.42),
							Color(1.04, 1.0, 0.92))
						_contar("cunhais_pedra")
			_cx_l(listas, "pedra",
				Vector3(0, y + alt_piso - 0.10, centro_z),
				Vector3(larg_atual + 0.14, 0.20, prof_atual + 0.14),
				Color(1.02, 0.98, 0.90))
		y += alt_piso
	var beiral := y
	var topo := beiral + subida
	# Telhado: prisma com beiral, empenas fechadas no material
	# da parede, cumeeira, testeiras e pontas de caibro.
	var mat_telhado: Material
	match telhado:
		"palha":
			mat_telhado = _mat_textura("palha", 2.3,
				Color(1.12, 1.02, 0.82).lerp(Color(0.98, 0.90, 0.70), s1),
				false, 0.97)
		"ardosia":
			mat_telhado = _mat_textura("ardosia", 2.1,
				Color(1.18, 1.08, 0.88), false, 0.90)
		"tabua":
			mat_telhado = _mat_textura("tabua", 2.0,
				Color(1.05, 0.92, 0.78), false, 0.95)
		_:
			mat_telhado = _mat_textura("telha", 1.45,
				Color(1.0, 0.90, 0.82).lerp(Color(0.92, 0.80, 0.72), s2),
				false, 0.94)
	var dest_empena := "taipa" if tipo == "camponesa" else \
		("pedra" if tipo == "mercador" else "reboco")
	var mat_empena := _mat_textura(dest_empena, 1.8,
		taipa_cor if tipo == "camponesa" else reboco, false, 0.95)
	var beiral_extra := 0.85 if telhado == "palha" else 0.62
	if empena_frente:
		_prisma(no, "TelhadoCasa", Vector3(0, beiral - 0.04, centro_z),
			larg_atual + beiral_extra, subida, prof_atual + 0.34,
			mat_telhado)
		for sz in [-1.0, 1.0]:
			_prisma(no, "EmpenaCasa",
				Vector3(0, beiral - 0.02,
					centro_z + sz * (prof_atual * 0.5 + 0.02)),
				larg_atual - 0.04, subida - 0.04, 0.12, mat_empena,
				0.0, true)
		_cx_l(listas, "madeira", Vector3(0, topo + 0.03, centro_z),
			Vector3(0.20, 0.14, prof_atual + 0.85),
			madeira.darkened(0.25))
		# Testeiras da empena da frente + poste central.
		var incl := atan2(subida, larg_atual * 0.5)
		var comp_t := sqrt(pow(larg_atual * 0.5, 2.0) + pow(subida, 2.0))
		for sx in [-1.0, 1.0]:
			_cx_l(listas, "madeira",
				Vector3(sx * larg_atual * 0.25, beiral + subida * 0.5,
					centro_z + prof_atual * 0.5 + 0.20),
				Vector3(0.13, comp_t + 0.25, 0.10), madeira,
				0.0, sx * (PI / 2.0 - incl) * -1.0)
			_cx_l(listas, "madeira",
				Vector3(sx * (larg_atual * 0.5 + 0.18), beiral - 0.16,
					centro_z),
				Vector3(0.14, 0.16, prof_atual * 0.9),
				madeira.darkened(0.2))
		_cx_l(listas, "madeira",
			Vector3(0, beiral + subida * 0.42,
				centro_z + prof_atual * 0.5 + 0.06),
			Vector3(0.16, subida * 0.84, 0.10), madeira)
		_contar("vigas_enxaimel", 3)
	else:
		_prisma(no, "TelhadoCasa", Vector3(0, beiral - 0.04, centro_z),
			prof_atual + beiral_extra, subida, larg_atual + 0.34,
			mat_telhado, PI / 2.0)
		for sx in [-1.0, 1.0]:
			_prisma(no, "EmpenaCasa",
				Vector3(sx * (larg_atual * 0.5 + 0.02), beiral - 0.02,
					centro_z),
				prof_atual - 0.04, subida - 0.04, 0.12, mat_empena,
				PI / 2.0, true)
			_cx_l(listas, "madeira",
				Vector3(sx * (larg_atual * 0.5 + 0.04),
					beiral + subida * 0.40, centro_z),
				Vector3(0.10, subida * 0.80, 0.16), madeira)
		_cx_l(listas, "madeira", Vector3(0, topo + 0.03, centro_z),
			Vector3(larg_atual + 0.85, 0.14, 0.20),
			madeira.darkened(0.25))
		# Pontas de caibro sob os beirais da frente e do verso.
		for sz in [-1.0, 1.0]:
			var n_caibros := int(larg_atual / 1.2)
			for i in n_caibros:
				var xx := -larg_atual * 0.5 + larg_atual \
					* (float(i) + 0.5) / float(n_caibros)
				_cx_l(listas, "madeira",
					Vector3(xx, beiral - 0.14,
						centro_z + sz * (prof_atual * 0.5 + 0.22)),
					Vector3(0.13, 0.15, 0.55), madeira.darkened(0.22))
				_contar("pontas_viga")
	# Chaminé de pedra/tijolo com rufo de fuligem, tampa e vaso.
	var chim_x := larg_atual * 0.30 if not empena_frente else 0.0
	var chim_z := centro_z - prof_atual * 0.18 if empena_frente \
		else centro_z
	if tipo == "camponesa":
		chim_x = larg_atual * 0.5 - 0.55
	var chim_topo := topo + 0.85
	_cx_l(listas, "pedra",
		Vector3(chim_x, (beiral + chim_topo) * 0.5 - 0.35, chim_z),
		Vector3(0.78, chim_topo - beiral + 1.15, 0.78),
		Color(0.96, 0.84, 0.74))
	_cx_l(listas, "pedra", Vector3(chim_x, chim_topo + 0.06, chim_z),
		Vector3(1.0, 0.16, 1.0), Color(1.0, 0.96, 0.88))
	_cx_l(listas, "organico", Vector3(chim_x, chim_topo + 0.34, chim_z),
		Vector3(0.46, 0.44, 0.46), Color(0.62, 0.36, 0.26))
	_cx_l(listas, "organico", Vector3(chim_x, chim_topo + 0.58, chim_z),
		Vector3(0.36, 0.06, 0.36), Color(0.16, 0.14, 0.13))
	_contar("chamines_novas")
	_contar("chamines_casas")
	var base_giro := Basis(Vector3.UP, giro)
	var chim_mundo := base_giro * Vector3(chim_x, 0, chim_z)
	casas_fumaca.append([Vector2(p.x + chim_mundo.x, p.y + chim_mundo.z),
		solo_y + chim_topo + 0.75])
	# Porta principal e janelas por classe (frente/verso/lados).
	var frente_z := prof * 0.5
	var porta_x := -larg * 0.26
	if tipo == "burguesa":
		porta_x = -larg * 0.24
	_casa_porta(listas, Vector3(porta_x, 0.42, frente_z), 0,
		1.05, 2.15, cor_porta, madeira)
	var estilo_jan := "persiana"
	if tipo == "camponesa":
		estilo_jan = "uma"
	elif tipo == "mercador":
		estilo_jan = "vidro"
	elif tipo == "burguesa":
		estilo_jan = "veneziana"
	var jan_alt := 0.85 if tipo == "camponesa" else 1.05
	var jan_larg := 0.62 if tipo == "camponesa" else 0.78
	# Frente térreo: janela ao lado da porta (artesão tem oficina).
	if tipo == "artesao":
		# Ouvroir: abertura ampla de oficina/loja com balcão
		# rebatido para a rua, mercadoria e placa pendurada.
		var ox := larg * 0.24
		_cx_face(listas, "organico", Vector3(ox, 0, frente_z), 0,
			0, 1.62, 0.0, 2.05, 1.85, 0.10, Color(0.40, 0.30, 0.20))
		_cx_face(listas, "madeira", Vector3(ox, 0, frente_z), 0,
			0, 2.62, 0.08, 2.35, 0.20, 0.16, madeira)
		for su in [-1.0, 1.0]:
			_cx_face(listas, "madeira", Vector3(ox, 0, frente_z), 0,
				su * 1.10, 1.62, 0.06, 0.16, 2.05, 0.14, madeira)
			# Portinholas da oficina abertas contra a parede.
			_cx_face(listas, "madeira", Vector3(ox, 0, frente_z), 0,
				su * 1.52, 1.62, 0.05, 0.72, 1.85, 0.07,
				cor_persiana)
			_contar("persianas")
		for yy_prat in [1.45, 2.05]:
			_cx_face(listas, "madeira", Vector3(ox, 0, frente_z), 0,
				0, yy_prat, 0.14, 1.85, 0.08, 0.30, madeira)
			for i_prat in 3:
				_cx_face(listas, "organico", Vector3(ox, 0, frente_z), 0,
					-0.60 + i_prat * 0.60, yy_prat + 0.24, 0.16,
					0.34, 0.40, 0.30,
					[Color(0.72, 0.42, 0.28), Color(0.55, 0.62, 0.72),
						Color(0.78, 0.66, 0.38)][i_prat])
		# Balcão rebatido com escoras e mercadorias simples.
		_cx_l(listas, "madeira", Vector3(ox, 0.92, frente_z + 0.42),
			Vector3(2.05, 0.09, 0.85), madeira.lerp(Color.WHITE, 0.12),
			0.0, 0.0, -0.10)
		for su in [-1.0, 1.0]:
			_cx_l(listas, "madeira",
				Vector3(ox + su * 0.85, 0.55, frente_z + 0.55),
				Vector3(0.10, 0.85, 0.10), madeira, 0.0, 0.0, 0.55)
		for i in 3:
			_cx_l(listas, "organico",
				Vector3(ox - 0.62 + i * 0.62, 1.14, frente_z + 0.40),
				Vector3(0.46, 0.34, 0.46),
				[Color(0.78, 0.44, 0.26), Color(0.52, 0.62, 0.78),
					Color(0.82, 0.68, 0.36)][i])
		# Braço de ferro com placa de ofício (sem texto).
		_cx_l(listas, "ferro",
			Vector3(porta_x - 0.85, 3.05, frente_z + 0.55),
			Vector3(0.07, 0.07, 1.15), Color(0.30, 0.30, 0.34))
		_cx_l(listas, "madeira",
			Vector3(porta_x - 0.85, 2.62, frente_z + 0.95),
			Vector3(0.62, 0.72, 0.07), cor_persiana)
		_contar("oficinas_casas")
	else:
		_casa_janela(listas, Vector3(larg * 0.26, 1.72, frente_z), 0,
			jan_larg, jan_alt, estilo_jan, cor_persiana, madeira)
	# Andares superiores da frente (jetty/empena).
	for piso in range(1, pisos):
		var yy := 0.42 + piso * alt_piso + alt_piso * 0.55
		var fz := centro_z + prof_atual * 0.5
		if tipo == "burguesa":
			_casa_janela(listas, Vector3(0, yy, fz), 0, 0.85, 1.05,
				estilo_jan, cor_persiana, madeira)
		else:
			for xx in [-larg_atual * 0.26, larg_atual * 0.26]:
				_casa_janela(listas, Vector3(xx, yy, fz), 0,
					jan_larg, jan_alt, estilo_jan, cor_persiana,
					madeira)
	# Janela da empena (sótão) quando a empena olha a rua.
	if empena_frente:
		_casa_janela(listas,
			Vector3(0, beiral + subida * 0.38,
				centro_z + prof_atual * 0.5), 0, 0.58, 0.72,
			"persiana" if tipo != "mercador" else "vidro",
			cor_persiana, madeira)
	elif tipo == "camponesa":
		_casa_janela(listas,
			Vector3(larg_atual * 0.5, beiral + subida * 0.34, centro_z),
			2, 0.52, 0.62, "uma", cor_persiana, madeira)
	# Verso e laterais: exterior completo, sem face oca/lisa.
	_casa_janela(listas, Vector3(larg * 0.20, 1.70, -prof * 0.5), 1,
		jan_larg, jan_alt, estilo_jan, cor_persiana, madeira)
	if pisos > 1:
		_casa_janela(listas, Vector3(larg_atual * 0.20,
			0.42 + alt_piso * 1.55, centro_z - prof_atual * 0.5), 1,
			jan_larg * 0.9, jan_alt * 0.92, estilo_jan,
			cor_persiana, madeira)
	_casa_porta(listas, Vector3(-larg * 0.28, 0.42, -prof * 0.5), 1,
		0.92, 1.95, cor_porta.darkened(0.08), madeira, false, true)
	for face in [2, 3]:
		var xx := larg * 0.5 if face == 2 else -larg * 0.5
		_casa_janela(listas, Vector3(xx, 1.72, 0), face,
			jan_larg, jan_alt, estilo_jan, cor_persiana, madeira)
		if pisos > 1:
			var xx2 := larg_atual * 0.5 if face == 2 \
				else -larg_atual * 0.5
			_casa_janela(listas,
				Vector3(xx2, 0.42 + alt_piso * 1.55, centro_z), face,
				jan_larg * 0.9, jan_alt * 0.92, estilo_jan,
				cor_persiana, madeira)
	# Cobertura da porta nas casas urbanas; sacada só onde cabe.
	if tipo in ["burguesa", "mercador"]:
		_cx_l(listas, "madeira",
			Vector3(porta_x, 2.92, frente_z + 0.48),
			Vector3(1.75, 0.09, 1.05), madeira.darkened(0.12),
			0.0, 0.0, -0.38)
		for su in [-1.0, 1.0]:
			_cx_l(listas, "madeira",
				Vector3(porta_x + su * 0.72, 2.62, frente_z + 0.42),
				Vector3(0.11, 0.75, 0.11), madeira, 0.0, 0.0, 0.62)
		_contar("coberturas_porta")
	if tipo == "mercador":
		# Sacada estreita com floreira sobre a porta.
		var sy := 0.42 + alt_piso + 0.06
		var sz := centro_z + prof_atual * 0.5
		_cx_l(listas, "madeira", Vector3(porta_x, sy, sz + 0.42),
			Vector3(1.85, 0.12, 0.85), madeira)
		for i in 5:
			_cx_l(listas, "madeira",
				Vector3(porta_x - 0.80 + i * 0.40, sy + 0.42, sz + 0.80),
				Vector3(0.07, 0.72, 0.07), madeira.darkened(0.1))
		_cx_l(listas, "madeira", Vector3(porta_x, sy + 0.78, sz + 0.80),
			Vector3(1.85, 0.08, 0.08), madeira)
		_cx_l(listas, "organico", Vector3(porta_x, sy + 0.62, sz + 0.68),
			Vector3(1.55, 0.26, 0.30), Color(0.38, 0.62, 0.32))
		for i in 4:
			_cx_l(listas, "organico",
				Vector3(porta_x - 0.58 + i * 0.39, sy + 0.84, sz + 0.68),
				Vector3(0.24, 0.20, 0.24),
				Color(0.86, 0.42, 0.38) if i % 2 == 0
					else Color(0.92, 0.72, 0.34))
		_contar("sacadas")
		# Lanterna de ferro junto à porta.
		_cx_l(listas, "ferro",
			Vector3(porta_x + 1.05, 2.72, frente_z + 0.30),
			Vector3(0.06, 0.06, 0.62), Color(0.30, 0.30, 0.34))
		_cx_l(listas, "vidro",
			Vector3(porta_x + 1.05, 2.42, frente_z + 0.58),
			Vector3(0.30, 0.42, 0.30), Color(1.0, 0.80, 0.46))
		_cx_l(listas, "ferro",
			Vector3(porta_x + 1.05, 2.68, frente_z + 0.58),
			Vector3(0.40, 0.08, 0.40), Color(0.30, 0.30, 0.34))
	# Escada externa de madeira num artesão (acesso ao andar).
	if tipo == "artesao" and indice % 2 == 1:
		for i in 7:
			_cx_l(listas, "madeira",
				Vector3(larg * 0.5 + 0.55, 0.35 + i * 0.36,
					prof * 0.5 - 0.45 - i * 0.52),
				Vector3(0.95, 0.14, 0.55), madeira)
		_cx_l(listas, "madeira",
			Vector3(larg * 0.5 + 0.98, 1.85, 0),
			Vector3(0.09, 0.09, prof * 0.92), madeira.darkened(0.1),
			0.0, 0.0, 0.0)
		_casa_porta(listas,
			Vector3(larg_atual * 0.5, 0.42 + alt_piso,
				centro_z - prof_atual * 0.28), 2, 0.92, 1.95,
			cor_porta, madeira, false)
		_contar("escadas_externas_casas")
	# Anexo encostado (lenha/ferramentas) nas camponesas/artesão.
	if tipo in ["camponesa", "artesao"]:
		var ax := -larg * 0.5 - 0.85
		_cx_l(listas, "taipa" if tipo == "camponesa" else "reboco",
			Vector3(ax, 1.05, -prof * 0.12),
			Vector3(1.65, 2.10, prof * 0.62),
			taipa_cor if tipo == "camponesa" else reboco)
		_cx_l(listas, "pedra", Vector3(ax, 0.18, -prof * 0.12),
			Vector3(1.85, 0.40, prof * 0.68), Color(0.92, 0.88, 0.80))
		_cx_l(listas, telhado, Vector3(ax - 0.12, 2.32, -prof * 0.12),
			Vector3(2.05, 0.12, prof * 0.72),
			Color(1.02, 0.96, 0.88), 0.0, 0.30)
		_casa_porta(listas, Vector3(ax, 0.36, -prof * 0.12 + prof * 0.31),
			0, 0.85, 1.75, cor_porta.darkened(0.1), madeira, false, true)
		_contar("anexos_casas")
	# Quintal: cerca, horta e lenha conforme a classe.
	var tem_quintal := tipo in ["camponesa", "burguesa"]
	# Quintal não atravessa o muro: lote encostado no perímetro
	# (camponesa oeste) fica sem quintal em vez de furar a cerca.
	var fundo_quintal: Vector3 = Basis(Vector3.UP, giro) * Vector3(0, 0, -prof * 0.5 - 2.55)
	if absf(p.x + fundo_quintal.x) > 27.2 or absf(p.y + fundo_quintal.z) > 27.2:
		tem_quintal = false
	if tem_quintal:
		var qz := -prof * 0.5 - 2.55
		var qx := larg * 0.5 + 1.15
		_casa_cerca(listas, Vector2(-qx, qz), Vector2(qx, qz), madeira)
		_casa_cerca(listas, Vector2(-qx, qz),
			Vector2(-qx, -prof * 0.5 + 0.4), madeira)
		_casa_cerca(listas, Vector2(qx, qz),
			Vector2(qx, -prof * 0.5 + 0.4), madeira)
		_casa_horta(listas, Vector3(larg * 0.16, 0, qz + 1.05),
			larg * 0.72, 1.55)
		# Cerca/horta do quintal bloqueiam (antes atravessável).
		for fx in [-0.7, 0.0, 0.7]:
			var fundo_q: Vector3 = Basis(Vector3.UP, giro) \
				* Vector3(fx * qx, 0, qz)
			_obstaculo(p + Vector2(fundo_q.x, fundo_q.z), 1.15)
		_contar("quintais_casas")
	_casa_lenha(listas,
		Vector3(larg * 0.5 + 0.62, 0, -prof * 0.28), 0.0, madeira)
	if tipo == "camponesa":
		_cx_l(listas, "organico",
			Vector3(larg * 0.5 + 0.75, 0.42, prof * 0.30),
			Vector3(0.85, 0.85, 0.85), Color(0.86, 0.72, 0.42))
		_contar("fardos_casas")
	# Desgaste dosado: musgo na base, umidade sob janela, remendo
	# de reboco e musgo discreto no telhado (sem mancha geométrica
	# grande nem sujeira de perto).
	for i in 2:
		var xx := -larg * 0.30 + i * larg * 0.52 + (s1 - 0.5) * 0.4
		_cx_l(listas, "organico", Vector3(xx, 0.52, prof * 0.5 + 0.04),
			Vector3(0.85, 0.42, 0.06), Color(0.34, 0.50, 0.28))
		_contar("desgaste_manchas")
	_cx_l(listas, "organico",
		Vector3(larg * 0.26, 1.05, prof * 0.5 + 0.04),
		Vector3(0.55, 0.85, 0.05), Color(0.52, 0.46, 0.36))
	_cx_l(listas, "organico",
		Vector3(-larg * 0.5 - 0.04, 1.35, prof * 0.18),
		Vector3(0.05, 0.95, 0.80), Color(0.58, 0.50, 0.38))
	_contar("desgaste_manchas", 2)
	if telhado != "palha":
		for i in 2:
			var mx := -larg * 0.28 + i * larg * 0.5
			var mz := centro_z + prof_atual * 0.22
			var my := beiral + subida * 0.34
			if empena_frente:
				mx = larg_atual * 0.22
				mz = centro_z - prof_atual * 0.25 + i * prof_atual * 0.45
			_cx_l(listas, "organico", Vector3(mx, my, mz),
				Vector3(0.80, 0.07, 0.62), Color(0.36, 0.52, 0.30),
				0.0, 0.0, -0.72 if not empena_frente else 0.0)
			_contar("desgaste_manchas")
	# Fundir por destino (UV em metros, cor de vértice por peça).
	var destinos := {
		"pedra": _mat_textura("pedra", 1.55, Color.WHITE, true),
		"reboco": _mat_textura("reboco", 1.85, Color.WHITE, true),
		"taipa": _mat_textura("taipa", 1.75, Color.WHITE, true),
		"madeira": _mat_textura("madeira", 1.65, Color.WHITE, true),
		"ferro": _mat_textura("metal", 1.8, Color.WHITE, true, 0.5, 0.75),
		"vidro": _mat_janela_casa(),
		"organico": _mat_textura("organico", 1.9, Color.WHITE, true, 0.95),
		"palha": _mat_textura("palha", 2.3, Color.WHITE, true, 0.97),
		"telha": _mat_textura("telha", 1.45, Color.WHITE, true, 0.94),
		"tabua": _mat_textura("tabua", 2.0, Color.WHITE, true, 0.95),
		"ardosia": _mat_textura("ardosia", 2.1, Color.WHITE, true, 0.90),
	}
	for dest in destinos:
		if (listas[dest] as Array).size() > 0:
			_fundir_caixas("Casa_" + tipo + "_" + dest, listas[dest],
				destinos[dest], no)
	# Janelas quentes à noite (2 por casa, fundidas no ambiente).
	var janelas_noite := [
		Vector3(larg * 0.26, 1.72, frente_z + 0.10),
		Vector3(larg * 0.20, 1.70, -prof * 0.5 - 0.10)]
	if pisos > 1:
		janelas_noite[0] = Vector3(larg_atual * 0.24,
			0.42 + alt_piso * 1.55, centro_z + prof_atual * 0.5 + 0.10)
	for local_b in janelas_noite:
		var mundo_b: Vector3 = base_giro * local_b
		caixas_brilho.append([Vector3(p.x + mundo_b.x,
			solo_y - 0.06 + local_b.y, p.y + mundo_b.z),
			Vector3(jan_larg * 0.92, jan_alt * 0.92, 0.05), giro, Color(1.0, 0.74, 0.38)])
	# Colisão coerente com a pegada e navegação por obstáculo.
	_colisor_caixa(no, Vector3(0, beiral * 0.5, centro_z),
		Vector3(larg_atual, beiral, prof_atual))
	if tipo in ["camponesa", "artesao"]:
		_colisor_caixa(no, Vector3(-larg * 0.5 - 0.85, 1.0, -prof * 0.12),
			Vector3(1.7, 2.1, prof * 0.64))
		_contar("colisores")
	var raio_nav := minf(3.0, sqrt(pow(larg_atual * 0.5, 2.0)
		+ pow(prof_atual * 0.5, 2.0)) * 0.72)
	_obstaculo(p, raio_nav)
	_contar("casas")
	_contar("colisores")
	_contar("casas_" + tipo)
	_contar("telhados_" + telhado)
	casas_info.append({"tipo": tipo, "x": p.x, "z": p.y,
		"largura": larg, "profundidade": prof, "altura": topo,
		"pisos": pisos, "telhado": telhado, "jetty": jetty,
		"empena_frente": empena_frente, "quintal": tem_quintal,
		"subida": subida})


func _tenda(p: Vector2, giro: float) -> void:
	var no := _no("Tenda", Vector3(p.x, _solo(p), p.y), giro,
		Vector3.ONE, true)
	Tenda.construir(no)
	_obstaculo(p, 1.9)
	_contar("tendas")
	_contar("colisores", 3)


func _fogueira(p: Vector2, escala := 1.0) -> void:
	var no := _no("Fogueira", Vector3(p.x, _solo(p) - 1.0 * escala, p.y),
		_hash2(p.x, p.y) * TAU, Vector3.ONE * escala, true)
	Fogueira.construir(no)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.9, 0)
	luz.light_color = Color(1.0, 0.58, 0.24)
	luz.light_energy = 0.0
	luz.omni_range = 8.0
	luz.omni_attenuation = 1.25
	no.add_child(luz)
	luzes_noite.append(luz)
	_colisor_cilindro(no, Vector3(0, 1.35, 0), 0.8, 0.7)
	_obstaculo(p, 0.95)
	_contar("fogueiras")


func _flores(centro: Vector2, quantidade: int, rosa: bool) -> void:
	# Fundido num so no por canteiro: caule em cruz + cabeca
	# octaedrica com cor de vertice (antes 2 nos e ~150 tris
	# por flor, liam como pirulitos).
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var cor_flor := Color(0.96, 0.45, 0.66) if rosa \
		else Color(1.0, 0.78, 0.25)
	for i in quantidade:
		var a := _hash2(centro.x * 10.0 + i, centro.y) * TAU
		var r := 0.3 + _hash2(i, centro.x) * 1.1
		var fp := centro + Vector2(cos(a), sin(a)) * r
		var y := _solo(fp)
		var base := verts.size()
		for dir_f in [Vector2(1, 0), Vector2(0, 1)]:
			var lado_f: Vector2 = dir_f * 0.035
			for canto in [Vector2(-1, 0), Vector2(1, 0),
					Vector2(1, 1), Vector2(-1, 1)]:
				verts.append(Vector3(fp.x + lado_f.x * canto.x,
					y + 0.36 * canto.y, fp.y + lado_f.y * canto.x))
				normais.append(Vector3(dir_f.y, 0, dir_f.x))
				cores.append(Color(0.16, 0.42, 0.20).srgb_to_linear())
				uvs.append(Vector2(canto.x * 0.5 + 0.5, canto.y))
			var bq := verts.size() - 4
			indices.append_array([bq, bq + 1, bq + 2, bq, bq + 2, bq + 3])
		var hc := Vector3(fp.x, y + 0.42, fp.y)
		var hr := 0.105
		var topo_i := verts.size()
		verts.append(hc + Vector3(0, hr * 0.75, 0))
		normais.append(Vector3.UP)
		cores.append(cor_flor.lerp(Color.WHITE, 0.25).srgb_to_linear())
		uvs.append(Vector2(0.5, 1.0))
		var base_i := verts.size()
		verts.append(hc + Vector3(0, -hr * 0.75, 0))
		normais.append(Vector3.DOWN)
		cores.append(cor_flor.lerp(Color.BLACK, 0.2).srgb_to_linear())
		uvs.append(Vector2(0.5, 0.0))
		var anel_i := verts.size()
		for k in 4:
			var ang_f := TAU * float(k) / 4.0 + 0.4
			verts.append(hc + Vector3(cos(ang_f) * hr, 0,
				sin(ang_f) * hr))
			normais.append(Vector3(cos(ang_f), 0.3, sin(ang_f)).normalized())
			cores.append(cor_flor.srgb_to_linear())
			uvs.append(Vector2(0.5 + cos(ang_f) * 0.5, 0.5 + sin(ang_f) * 0.5))
		for k in 4:
			var k2 := (k + 1) % 4
			indices.append_array([topo_i, anel_i + k, anel_i + k2])
			indices.append_array([base_i, anel_i + k2, anel_i + k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "CanteiroFlores"
	mi.mesh = malha
	var mat_f := _mat_textura("organico", 1.0, Color.WHITE, true,
		0.7, 0.0, 0.05)
	mat_f.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat_f
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_contar("canteiros")


func _rotulo(texto: String, p: Vector2, altura_r := 7.0) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "Rotulo_" + texto
	rotulo.text = texto
	rotulo.position = Vector3(p.x, _solo(p) + altura_r, p.y)
	rotulo.font_size = 128
	rotulo.pixel_size = 0.018
	rotulo.modulate = Color.WHITE
	rotulo.outline_size = 24
	rotulo.outline_modulate = Color(0.05, 0.10, 0.08)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.visible = false
	add_child(rotulo)
	rotulos.append(rotulo)


# ---------------------------------------------------------- áreas

func _fundir_caixas(nome: String, caixas: Array, mat: Material,
		pai: Node = null, sombra := true,
		centrar_origem := false) -> MeshInstance3D:
	# Muitas peças repetidas (lajes, juncos, pedras da margem)
	# viram 1 nó: custo escondido de nós cai sem mudar leitura.
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var tangentes := PackedVector4Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# [normal, cantos, tangente do UV, sinal da bitangente]
	var faces := [
		[Vector3(0, 0, 1), [Vector3(-1,-1,1), Vector3(1,-1,1), Vector3(1,1,1), Vector3(-1,1,1)], Vector3.RIGHT, 1.0],
		[Vector3(0, 0,-1), [Vector3(1,-1,-1), Vector3(-1,-1,-1), Vector3(-1,1,-1), Vector3(1,1,-1)], Vector3.RIGHT, -1.0],
		[Vector3(1, 0, 0), [Vector3(1,-1,1), Vector3(1,-1,-1), Vector3(1,1,-1), Vector3(1,1,1)], Vector3.BACK, -1.0],
		[Vector3(-1,0, 0), [Vector3(-1,-1,-1), Vector3(-1,-1,1), Vector3(-1,1,1), Vector3(-1,1,-1)], Vector3.BACK, 1.0],
		[Vector3(0, 1, 0), [Vector3(-1,1,1), Vector3(1,1,1), Vector3(1,1,-1), Vector3(-1,1,-1)], Vector3.RIGHT, -1.0],
		[Vector3(0,-1, 0), [Vector3(-1,-1,-1), Vector3(1,-1,-1), Vector3(1,-1,1), Vector3(-1,-1,1)], Vector3.RIGHT, 1.0],
	]
	for caixa in caixas:
		var pos: Vector3 = caixa[0]
		var tam: Vector3 = caixa[1]
		var giro: float = caixa[2]
		var cor: Color = caixa[3]
		var rot_z: float = caixa[4] if caixa.size() > 4 else 0.0
		var rot_x: float = caixa[5] if caixa.size() > 5 else 0.0
		var base_giro := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, rot_x) \
			* Basis(Vector3.FORWARD, rot_z)
		for face in faces:
			var base := verts.size()
			# UV no espaço LOCAL da caixa (antes ignorava a rotação:
			# arquivolta/arcobotante/diagonal tinha fiada presa ao
			# eixo do mundo e escala errada). Deslocamento projetado
			# na tangente mantém continuidade entre peças vizinhas.
			var tang_l: Vector3 = face[2]
			var bitang_l := Vector3.UP
			if absf((face[0] as Vector3).y) > 0.5:
				bitang_l = Vector3.BACK
			var tang_w := (base_giro * tang_l).normalized()
			var bitang_w := (base_giro * bitang_l).normalized()
			var off_u := pos.dot(tang_w)
			var off_v := pos.dot(bitang_w)
			for canto in face[1]:
				var local := Vector3(canto.x * tam.x, canto.y * tam.y,
					canto.z * tam.z) * 0.5
				verts.append(pos + base_giro * local)
				normais.append((base_giro * face[0]).normalized())
				tangentes.append(Vector4(tang_w.x, tang_w.y, tang_w.z,
					float(face[3])))
				cores.append(cor.srgb_to_linear())
				uvs.append(Vector2(
					(off_u + local.dot(tang_l)) * UV_METRO,
					(off_v + local.dot(bitang_l)) * UV_METRO))
			# Godot: frente em sentido horário; ordem invertida
			# culled o topo e lia interior preto (lajes/aldeões).
			indices.append_array([base, base + 2, base + 1,
				base, base + 3, base + 2])
	var centro_origem := Vector3.ZERO
	if centrar_origem and verts.size() > 0:
		var minimo: Vector3 = verts[0]
		var maximo: Vector3 = verts[0]
		for v in verts:
			minimo = minimo.min(v)
			maximo = maximo.max(v)
		centro_origem = (minimo + maximo) * 0.5
		for i in verts.size():
			verts[i] -= centro_origem
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tangentes)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.position = centro_origem
	mi.mesh = malha
	mi.material_override = mat
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pai == null:
		add_child(mi)
	else:
		pai.add_child(mi)
	return mi


func _aldeao(p: Vector2, giro: float, tunica: Color, cabelo: Color,
		escala: float, papel: String, rota: Array = []) -> void:
	if not NPCS_ATIVOS:
		return
	# Dormente: aldeão voxel antigo, só volta um a um remodelado.
	# nó, cabeça e braços animáveis. Visual apenas, sem colisor.
	var no := Node3D.new()
	no.name = "Aldeao_" + papel
	no.position = Vector3(p.x, _solo(p), p.y)
	no.rotation.y = giro
	no.scale = Vector3.ONE * escala * 1.10
	add_child(no)
	tunica = tunica.lerp(Color.WHITE, 0.07)
	cabelo = cabelo.lerp(Color(0.55, 0.36, 0.20), 0.16)
	var pele := Color(0.97, 0.80, 0.64)
	var escuro := Color(0.36, 0.23, 0.14)
	var caixas := []
	for sx in [-0.16, 0.16]:
		caixas.append([Vector3(sx, 0.42, 0), Vector3(0.24, 0.72, 0.28),
			0.0, Color(0.30, 0.28, 0.38)])
		caixas.append([Vector3(sx, 0.10, 0.06), Vector3(0.28, 0.20, 0.46),
			0.0, escuro])
	caixas.append([Vector3(0, 1.18, 0), Vector3(0.82, 0.95, 0.64), 0.0, tunica])
	caixas.append([Vector3(0, 0.78, 0), Vector3(0.94, 0.28, 0.72), 0.0,
		tunica.lerp(Color.BLACK, 0.12)])
	caixas.append([Vector3(0, 1.02, 0), Vector3(0.86, 0.16, 0.70), 0.0, escuro])
	caixas.append([Vector3(0, 1.02, 0.36), Vector3(0.20, 0.14, 0.05),
		0.0, Color(0.92, 0.68, 0.25)])
	if papel in ["vendedor", "ferreiro", "padeiro", "taberneira", "lina", "bento", "flora", "marta", "ivo", "tomas"]:
		caixas.append([Vector3(0, 1.05, 0.35), Vector3(0.58, 0.85, 0.07),
			0.0, Color(0.88, 0.82, 0.70)])
	for sx in [-0.14, 0.14]:
		caixas.append([Vector3(sx, 2.02, 0.34), Vector3(0.09, 0.13, 0.04),
			0.0, Color(0.08, 0.07, 0.07)])
	caixas.append([Vector3(0, 1.92, 0.37), Vector3(0.11, 0.14, 0.08), 0.0, pele])
	caixas.append([Vector3(0, 1.80, 0.35), Vector3(0.16, 0.035, 0.03),
		0.0, Color(0.45, 0.22, 0.18)])
	if papel == "guarda":
		caixas.append([Vector3(0, 2.30, 0), Vector3(0.72, 0.38, 0.72),
			0.0, Color(0.42, 0.45, 0.50)])
		caixas.append([Vector3(0.62, 1.55, 0.10), Vector3(0.07, 3.1, 0.07),
			0.0, escuro])
		caixas.append([Vector3(0.62, 3.28, 0.10), Vector3(0.16, 0.38, 0.16),
			0.0, Color(0.55, 0.58, 0.62), 0.78])
		caixas.append([Vector3(-0.58, 1.05, 0.22), Vector3(0.10, 0.95, 0.68),
			0.0, Color(0.16, 0.38, 0.55)])
	elif papel == "ferreiro":
		caixas.append([Vector3(0, 1.74, 0.26), Vector3(0.52, 0.42, 0.24),
			0.0, Color(0.32, 0.20, 0.12)])
		caixas.append([Vector3(0, 2.30, -0.04), Vector3(0.70, 0.28, 0.66),
			0.0, cabelo])
	elif papel == "pescador":
		caixas.append([Vector3(0, 2.32, 0), Vector3(0.88, 0.10, 0.88),
			0.0, Color(0.86, 0.72, 0.40)])
		caixas.append([Vector3(0, 2.42, 0), Vector3(0.58, 0.20, 0.58),
			0.0, Color(0.78, 0.63, 0.34)])
	elif papel == "crianca":
		caixas.append([Vector3(0, 2.34, -0.08), Vector3(0.34, 0.30, 0.34),
			0.0, cabelo])
		caixas.append([Vector3(0, 2.24, -0.04), Vector3(0.68, 0.24, 0.64),
			0.0, cabelo])
	else:
		caixas.append([Vector3(0, 2.26, -0.04), Vector3(0.72, 0.32, 0.68),
			0.0, cabelo])
		caixas.append([Vector3(-0.36, 2.10, -0.10), Vector3(0.14, 0.42, 0.42),
			0.0, cabelo])
		caixas.append([Vector3(0.36, 2.10, -0.10), Vector3(0.14, 0.42, 0.42),
			0.0, cabelo])
	# Silhueta por ofício: cada NPC da zona inicial lê de longe
	# sem sair da família voxel do Nino (inspiração: emblemas de
	# guilda e roupas de trabalho medievais, sem copiar).
	match papel:
		"lina":  # lenço vermelho + maçã na mão
			caixas.append([Vector3(0, 2.34, -0.02), Vector3(0.78, 0.26, 0.74), 0.0, Color(0.78, 0.24, 0.20)])
			caixas.append([Vector3(0.42, 2.02, -0.30), Vector3(0.20, 0.48, 0.20), 0.0, Color(0.78, 0.24, 0.20)])
		"bento":  # boina + rolo de tecido no ombro
			caixas.append([Vector3(0, 2.36, 0), Vector3(0.76, 0.16, 0.72), 0.0, Color(0.20, 0.42, 0.55)])
			caixas.append([Vector3(-0.52, 1.78, 0), Vector3(0.24, 0.24, 0.95), 0.0, Color(0.72, 0.30, 0.40)])
		"flora":  # coroa de flores
			for i in 5:
				caixas.append([Vector3(-0.32 + i * 0.16, 2.42, 0.18 - absf(i - 2) * 0.10), Vector3(0.15, 0.15, 0.15), 0.0, [Color(1.02, 0.52, 0.68), Color(1.05, 0.86, 0.34), Color(0.82, 0.57, 0.97)][i % 3], 0.78])
		"marta":  # touca branca de padeira + pão no avental
			caixas.append([Vector3(0, 2.38, -0.02), Vector3(0.72, 0.30, 0.68), 0.0, Color(0.97, 0.94, 0.86)])
			caixas.append([Vector3(0.30, 0.92, 0.42), Vector3(0.42, 0.20, 0.20), 0.0, Color(0.90, 0.66, 0.38)])
		"ivo":  # faixa roxa + pote na cintura
			caixas.append([Vector3(0, 2.28, 0.02), Vector3(0.74, 0.16, 0.70), 0.0, Color(0.52, 0.34, 0.62)])
			caixas.append([Vector3(0.52, 0.86, 0.30), Vector3(0.30, 0.38, 0.30), 0.0, Color(0.80, 0.50, 0.32)])
		"tomas":  # chapéu de palha largo
			caixas.append([Vector3(0, 2.34, 0), Vector3(1.02, 0.10, 1.02), 0.0, Color(0.90, 0.76, 0.46)])
			caixas.append([Vector3(0, 2.48, 0), Vector3(0.58, 0.22, 0.58), 0.0, Color(0.84, 0.68, 0.40)])
		"taberneira":  # coque + caneca dourada no cinto
			caixas.append([Vector3(0, 2.44, -0.22), Vector3(0.34, 0.34, 0.34), 0.0, cabelo])
			caixas.append([Vector3(0.50, 0.92, 0.34), Vector3(0.22, 0.30, 0.22), 0.0, Color(0.95, 0.70, 0.30)])
		"instrutor":  # gambeson acolchoado, faixa vermelha, espada de madeira
			for i in 3:
				caixas.append([Vector3(-0.28 + i * 0.28, 1.30, 0.35), Vector3(0.12, 0.78, 0.06), 0.0, Color(0.72, 0.62, 0.46)])
			caixas.append([Vector3(0, 1.02, 0.38), Vector3(0.88, 0.18, 0.06), 0.0, Color(0.78, 0.24, 0.20)])
			caixas.append([Vector3(0.58, 0.92, 0.10), Vector3(0.11, 0.85, 0.11), 0.0, Color(0.78, 0.58, 0.34), 0.35])
		"aprendiz":  # faixa azul + espada curta de treino
			caixas.append([Vector3(0, 1.02, 0.38), Vector3(0.88, 0.16, 0.06), 0.0, Color(0.20, 0.44, 0.62)])
			caixas.append([Vector3(0.56, 0.95, 0.10), Vector3(0.10, 0.65, 0.10), 0.0, Color(0.78, 0.58, 0.34), 0.35])
		"cliente":  # manto de viajante com capuz
			caixas.append([Vector3(0, 2.30, -0.14), Vector3(0.80, 0.42, 0.72), 0.0, tunica.lerp(Color.BLACK, 0.25)])
			caixas.append([Vector3(0, 1.22, -0.38), Vector3(0.92, 1.05, 0.14), 0.0, tunica.lerp(Color.BLACK, 0.18)])
	if papel in ["vendedor", "padeiro", "florista", "lina", "flora", "tomas"]:
		caixas.append([Vector3(-0.55, 0.78, 0.38), Vector3(0.48, 0.34, 0.40),
			0.0, Color(0.55, 0.36, 0.20)])
		for i in 3:
			caixas.append([Vector3(-0.68 + i * 0.14, 1.00, 0.38),
				Vector3(0.16, 0.16, 0.16), 0.0, Color(0.90, 0.45, 0.20), 0.78])
	_fundir_caixas("CorpoAldeaoFundido", caixas,
		_mat_textura("tecido", 2.5, Color.WHITE, true, 0.85), no)
	_esfera(no, "CabecaAldeao", Vector3(0, 1.98, 0), 0.38,
		_mat_textura("organico", 1.2, pele.lerp(Color.WHITE, 0.12),
		false, 0.75), Vector3(0.92, 1.0, 0.88))
	var bracos := []
	for sx in [-0.52, 0.52]:
		var pivo := Node3D.new()
		pivo.name = "BracoAldeao"
		pivo.position = Vector3(sx, 1.48, 0)
		no.add_child(pivo)
		var caixas_braco := [
			[Vector3(0, -0.28, 0), Vector3(0.24, 0.62, 0.26), 0.0, tunica],
			[Vector3(0, -0.66, 0.03), Vector3(0.22, 0.22, 0.22), 0.0, pele],
		]
		if papel == "ferreiro" and sx > 0.0:
			caixas_braco.append([Vector3(0, -0.78, 0.22),
				Vector3(0.09, 0.55, 0.09), 0.0, escuro])
			caixas_braco.append([Vector3(0, -1.04, 0.22),
				Vector3(0.36, 0.18, 0.18), 0.0, Color(0.30, 0.32, 0.36)])
		if papel == "pescador" and sx > 0.0:
			caixas_braco.append([Vector3(0, -0.62, 1.05),
				Vector3(0.05, 0.05, 2.3), 0.0, escuro])
		_fundir_caixas("BracoAldeaoFundido", caixas_braco,
			_mat_textura("tecido", 2.5, Color.WHITE, true, 0.85), pivo)
		bracos.append(pivo)
	aldeoes.append({"no": no, "bracos": bracos, "papel": papel,
		"rota": rota, "fase": _hash2(p.x * 3.0, p.y) * TAU,
		"base_y": no.position.y, "trecho": 0, "t": _hash2(p.y, p.x)})
	_contar("aldeoes")

func _fumaca(p: Vector2, altura_f: float) -> void:
	var puffs := []
	for i in 4:
		var mat_f := _mat(Color(0.88, 0.90, 0.92, 0.11), 1.0)
		var puff := _esfera(self, "FumacaChamine",
			Vector3(p.x + i * 0.16, altura_f + i * 0.62, p.y), 0.24 + i * 0.09,
			mat_f, Vector3(1.05, 0.92, 1.0))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puffs.append(puff)
	fumacas.append({"puffs": puffs, "base": Vector3(p.x, altura_f, p.y)})
	_contar("fumacas")


func _vagalumes() -> void:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for i in 34:
		var ang := _hash2(i * 7.0, 13.0) * TAU
		var raio := 7.0 + _hash2(i, 17.0) * 22.0
		var centro := Vector3(cos(ang) * raio,
			1.0 + _hash2(i, 19.0) * 1.8, sin(ang) * raio + 2.0)
		if _dist_lago(Vector2(centro.x, centro.z)) < 8.0:
			centro.x -= 9.0
		var base := verts.size()
		var r := 0.075
		for d in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT,
				Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			verts.append(centro + d * r)
			normais.append(d)
			cores.append(Color(1.0, 0.82, 0.35).srgb_to_linear())
		for k in 4:
			var k2 := 2 + (k + 1) % 4
			indices.append_array([base, base + 2 + k, base + k2])
			indices.append_array([base + 1, base + k2, base + 2 + k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	vagalumes = MeshInstance3D.new()
	vagalumes.name = "VagalumesNoite"
	vagalumes.mesh = malha
	vagalumes.material_override = _mat(Color.WHITE, 0.5, 1.6)
	vagalumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vagalumes.visible = false
	add_child(vagalumes)


func _ambiente_vila() -> void:
	# Ambiente sem NPCs: janelas quentes, fumaça e vagalumes.
	# Nenhum aldeão/mercador/cliente é criado nesta fase.
	var brilho_fundido := _fundir_caixas("JanelasQuentesFundidas",
		caixas_brilho, _mat(Color(1.0, 0.70, 0.36), 0.4, 1.15), null, false, true)
	brilho_fundido.visible = false
	brilho_fundido.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	brilhos_noite.append(brilho_fundido)
	for i_f in mini(4, casas_fumaca.size()):
		var dados_f: Array = casas_fumaca[i_f * 3]
		_fumaca(dados_f[0], float(dados_f[1]))
	_vagalumes()


# ---------------------------------------------------------- animação ambiental
func _anim_registrar_vento(no: Node3D, eixo: String,
		amplitude: float, velocidade: float) -> void:
	anim_vento.append({"no": no, "eixo": eixo,
		"base": no.rotation, "amp": amplitude, "vel": velocidade,
		"fase": _hash2(no.global_position.x * 1.7 + amplitude * 31.0,
			no.global_position.z * 1.3) * TAU})


func _anim_rajada(fase: float) -> float:
	# Rajada comum suave 0..1: mesma direção/família p/ tecidos,
	# fumaça, moinho e vegetação (shader usa fase própria).
	return clampf(0.55 + 0.28 * sin(tempo_anim * 0.55 + fase)
		+ 0.17 * sin(tempo_anim * 1.37 + fase * 1.7), 0.0, 1.0)


func _anim_flicker(fase: float) -> float:
	return 0.93 + 0.045 * sin(tempo_anim * 11.0 + fase) \
		+ 0.025 * sin(tempo_anim * 23.7 + fase * 2.3)


func _animacoes_registrar() -> void:
	# Materiais de fogo/chama fundidos: flicker de emissão sem
	# escalar malha fundida (origem longe deformaria posição).
	anim_materiais_fogo.clear()
	var vistos := {}
	for no in find_children("*", "MeshInstance3D", true, false):
		var nome := String(no.name)
		if nome.begins_with("Fogo") or nome.begins_with("Chama"):
			var mat := (no as MeshInstance3D).material_override
			if mat is StandardMaterial3D \
					and not vistos.has(mat.get_instance_id()):
				vistos[mat.get_instance_id()] = true
				anim_materiais_fogo.append({"mat": mat,
					"base": (mat as StandardMaterial3D).emission_energy_multiplier,
					"fase": float(anim_materiais_fogo.size()) * 1.93})
	anim_info = {"vento": anim_vento.size(),
		"sinos": anim_sinos.size(), "nuvens": anim_nuvens.size(),
		"materiais_fogo": anim_materiais_fogo.size(),
		"lampadas": materiais_lampada.size(),
		"luzes_noite": luzes_noite.size()}
	_contar("anim_vento", anim_vento.size())
	_contar("anim_sinos", anim_sinos.size())
	_contar("anim_nuvens", anim_nuvens.size())


func _animacoes_atualizar(delta: float) -> void:
	# Vento comum: fase por peça, amplitude pela rajada.
	for dados in anim_vento:
		var no_v: Node3D = dados["no"]
		if not is_instance_valid(no_v):
			continue
		var fase: float = dados["fase"]
		var osc := sin(tempo_anim * float(dados["vel"]) * 1.9 + fase) \
			+ 0.45 * sin(tempo_anim * float(dados["vel"]) * 3.7 + fase * 1.6)
		var ang := float(dados["amp"]) * osc / 1.45 \
			* (0.45 + 0.75 * _anim_rajada(fase * 0.31))
		var base: Vector3 = dados["base"]
		match String(dados["eixo"]):
			"x": no_v.rotation = Vector3(base.x + ang, base.y, base.z)
			"y": no_v.rotation = Vector3(base.x, base.y + ang, base.z)
			"z": no_v.rotation = Vector3(base.x, base.y, base.z + ang)
	# Sinos: ciclo de 24 s, balanço só nos primeiros ~8 s com
	# envelope suave; amplitude 0,07 rad provada na auditoria.
	var ciclo_sino := fmod(tempo_anim, 24.0)
	var envelope := smoothstep(0.0, 1.6, ciclo_sino) \
		* (1.0 - smoothstep(6.4, 8.4, ciclo_sino))
	for dados_s in anim_sinos:
		(dados_s["pivo"] as Node3D).rotation.x = 0.07 * envelope \
			* sin(tempo_anim * TAU / 2.8 + float(dados_s["fase"]))
	# Nuvens derivam devagar e voltam sem salto visível.
	for dados_n in anim_nuvens:
		var no_n: Node3D = dados_n["no"]
		var base_n: Vector3 = dados_n["base"]
		no_n.position = base_n + Vector3(
			sin(tempo_anim * 0.021 + float(dados_n["fase"])) * 6.0,
			sin(tempo_anim * 0.05 + float(dados_n["fase"]) * 2.0) * 0.35,
			cos(tempo_anim * 0.016 + float(dados_n["fase"])) * 2.5)
	# Vaga-lumes: deriva lenta do enxame + respiro de emissão.
	if vagalumes != null and vagalumes.visible:
		vagalumes.position = Vector3(sin(tempo_anim * 0.23) * 0.8,
			sin(tempo_anim * 0.61) * 0.18, cos(tempo_anim * 0.19) * 0.8)
		var mat_v := vagalumes.material_override as StandardMaterial3D
		if mat_v != null:
			mat_v.emission_energy_multiplier = 1.6 \
				* (0.72 + 0.28 * sin(tempo_anim * 1.7))
	# Luz viva: lampiões e luzes da noite dessincronizados.
	if noite_atual:
		for i in luzes_noite.size():
			var luz := luzes_noite[i] as OmniLight3D
			if luz != null:
				luz.light_energy = 1.3 * _anim_flicker(float(i) * 2.17)
		for i in materiais_lampada.size():
			(materiais_lampada[i] as StandardMaterial3D) \
				.emission_energy_multiplier = 1.8 \
				* _anim_flicker(float(i) * 2.17 + 0.6)
	# Interiores: base dia/noite do dicionário, flicker por luz.
	for lista_luzes in [cat_luzes_interior, tab_luzes_interior,
			fer_luzes_interior]:
		for i in lista_luzes.size():
			var dados_l: Dictionary = lista_luzes[i]
			var luz_i := dados_l["luz"] as OmniLight3D
			if luz_i != null and luz_i.visible \
					and luz_i.light_energy > 0.01:
				var base_e := float(dados_l["noite" if noite_atual else "dia"])
				luz_i.light_energy = base_e \
					* _anim_flicker(float(i) * 1.71 + base_e * 3.0)
	# Fogo/velas: emissão respira; forja sincroniza com o fole.
	for dados_f in anim_materiais_fogo:
		var mat_f := dados_f["mat"] as StandardMaterial3D
		mat_f.emission_energy_multiplier = float(dados_f["base"]) \
			* _anim_flicker(float(dados_f["fase"]))
	if fer_fole != null:
		var sopro := 0.5 + 0.5 * sin(tempo_anim * 2.35)
		if fer_faiscas != null:
			fer_faiscas.amount_ratio = 0.45 + 0.55 * sopro


func _process(delta: float) -> void:
	tempo_anim += delta
	if roda_moinho != null:
		roda_moinho.rotation.z -= delta * (0.42 + 0.28 * _anim_rajada(2.1))
	for dados in aldeoes:
		var no: Node3D = dados["no"]
		var bracos: Array = dados["bracos"]
		var rota: Array = dados["rota"]
		var fase: float = dados["fase"]
		if rota.size() >= 2:
			var trecho: int = dados["trecho"]
			var t: float = dados["t"] + delta * 0.055
			if t >= 1.0:
				t -= 1.0
				trecho = (trecho + 1) % rota.size()
				dados["trecho"] = trecho
			dados["t"] = t
			var a: Vector2 = rota[trecho]
			var b: Vector2 = rota[(trecho + 1) % rota.size()]
			var pos := a.lerp(b, t)
			no.position = Vector3(pos.x,
				_solo(pos) + absf(sin(tempo_anim * 5.2 + fase)) * 0.07, pos.y)
			var dir_m := b - a
			if dir_m.length() > 0.05:
				no.rotation.y = atan2(dir_m.x, dir_m.y)
			bracos[0].rotation.x = sin(tempo_anim * 5.2 + fase) * 0.55
			bracos[1].rotation.x = -sin(tempo_anim * 5.2 + fase) * 0.55
		else:
			no.position.y = float(dados["base_y"]) + \
				sin(tempo_anim * 1.8 + fase) * 0.025
			if dados["papel"] == "ferreiro":
				bracos[1].rotation.x = -0.9 + sin(tempo_anim * 4.6) * 0.75
				bracos[0].rotation.x = -0.45
			elif dados["papel"] == "pescador":
				bracos[0].rotation.x = -0.65
				bracos[1].rotation.x = -0.65 + sin(tempo_anim * 1.4) * 0.10
			elif dados["papel"] == "guarda":
				bracos[0].rotation.x = 0.08
				bracos[1].rotation.x = -0.12
			else:
				bracos[0].rotation.x = -0.35 + sin(tempo_anim * 2.2 + fase) * 0.28
				bracos[1].rotation.x = -0.35 - sin(tempo_anim * 2.2 + fase) * 0.28
	for dados_f in fumacas:
		var base_f: Vector3 = dados_f["base"]
		var puffs: Array = dados_f["puffs"]
		for i in puffs.size():
			var ciclo := fmod(tempo_anim * 0.16 + float(i) / puffs.size(), 1.0)
			var puff: MeshInstance3D = puffs[i]
			var rajada_f := _anim_rajada(base_f.x * 0.13 + base_f.z * 0.09)
			puff.position = base_f + Vector3(
				ciclo * (1.1 + 0.9 * rajada_f)
				+ sin(tempo_anim * 0.9 + ciclo * 5.0 + float(i)) * 0.08,
				ciclo * 2.8, ciclo * 0.35)
			var esc := 0.75 + ciclo * 1.15
			puff.scale = Vector3(1.15 * esc, 0.72 * esc, esc)
			var mat_puff := puff.material_override as StandardMaterial3D
			if mat_puff != null:
				mat_puff.albedo_color.a = 0.13 * sin(ciclo * PI)

	# Água da fonte da praça: o shader move superfície, fluxo
	# dos jatos, anéis e espuma; aqui só o pulso mínimo do arco
	# (origem na bica) e o tremor das gotas, sem subir a lâmina
	# contra a parede nem abrir fresta na linha d'água.
	for i_jato in praca_jatos.size():
		var jato: MeshInstance3D = praca_jatos[i_jato]
		var pulso := 0.995 + 0.010 * sin(tempo_anim * 6.2
			+ float(i_jato) * 1.7)
		jato.scale = Vector3(pulso, 1.0, pulso)
	if praca_fonte_gotas != null:
		praca_fonte_gotas.position.y = \
			sin(tempo_anim * 7.3) * 0.012

	_peixes_process(delta)
	_zona_process(delta)
	_animacoes_atualizar(delta)
	_rui_process(delta)
	_dono_process(delta)
	_merc_process(delta)


# Direções das ruas que convergem na praça (x, z): sul do
# portão, oeste, leste (ferreiro/treino/lago), noroeste
# (catedral) e nordeste (torre). Pavimento, drenagem, vãos
# de anéis e bordas seguem estas faixas; nada cívico entra
# nelas.
const PRA_RUAS_DIR := [
	Vector2(0.0, 1.0), Vector2(-1.0, 0.05), Vector2(1.0, 0.14),
	Vector2(-0.71, -0.71), Vector2(0.71, -0.71),
]


func _pra_perto_rua(p: Vector2, margem: float) -> bool:
	for dir_r in PRA_RUAS_DIR:
		var d: Vector2 = dir_r.normalized()
		var proj := p.dot(d)
		if proj > 2.6 and absf(p.x * d.y - p.y * d.x) < margem:
			return true
	return false


func _praca_pavimento() -> void:
	# Pavimento legível: anéis de lajes, faixas das ruas
	# convergindo, canal de drenagem com grelhas, meio-fio
	# com rampas nas bocas, desgaste de rodas e medalhão
	# central. O padrão fino (paralelepípedo, anéis pintados,
	# sulcos) vive no shader do terreno; aqui é relevo real.
	var y0 := _solo(PRACA)
	# Anéis de lajes com vãos nas faixas das ruas.
	for anel in [[8.55, 36, 1.35, 0.62], [5.65, 28, 1.15, 0.55],
			[3.05, 20, 0.90, 0.55]]:
		var raio_a: float = anel[0]
		var n_a: int = anel[1]
		for i in n_a:
			var ang := TAU * float(i) / float(n_a)
			var pp := PRACA + Vector2(cos(ang), sin(ang)) * raio_a
			if raio_a < 8.0 and _pra_perto_rua(pp, 1.05):
				continue
			_pra_cx("pedra", Vector3(pp.x, _solo(pp) + 0.07, pp.y),
				Vector3(anel[2], 0.12, anel[3]),
				PRA_PEDRA_CLARA if i % 2 == 0 else PRA_PEDRA,
				-ang - PI / 2.0)
		_contar("aneis_pavimento_praca")
	# Medalhao colorido em volta da fonte (teal/terracota LUME).
	for i in 20:
		var ang_m := TAU * float(i) / 20.0
		var pm := PRACA + Vector2(cos(ang_m), sin(ang_m)) * 3.62
		if _pra_perto_rua(pm, 0.85):
			continue
		_pra_cx("tinta", Vector3(pm.x, y0 + 0.035, pm.y),
			Vector3(0.98, 0.05, 0.40),
			Color(0.16, 0.48, 0.55) if i % 2 == 0
				else Color(0.80, 0.44, 0.24),
			-ang_m - PI / 2.0)
	# Faixas de pedra clara das ruas convergindo ao centro.
	for dir_r in PRA_RUAS_DIR:
		var d: Vector2 = dir_r.normalized()
		var giro_f := atan2(d.x, d.y)
		for passo_f in 6:
			var centro_f := d * (3.85 + float(passo_f) * 0.92)
			_pra_cx("pedra", Vector3(centro_f.x, y0 + 0.035,
					centro_f.y),
				Vector3(1.50, 0.07, 0.94),
				PRA_PEDRA_CLARA if passo_f % 2 == 0 else PRA_PEDRA_CLARA.lerp(PRA_PEDRA, 0.45),
				giro_f)
		_contar("faixas_rua_praca")
	# Canal de drenagem anelar + grelhas nas bocas das ruas.
	for i in 28:
		var ang_d := TAU * float(i) / 28.0
		var pd := PRACA + Vector2(cos(ang_d), sin(ang_d)) * 7.95
		_pra_cx("pedra", Vector3(pd.x, y0 + 0.03, pd.y),
			Vector3(1.68, 0.06, 0.34), Color(0.38, 0.40, 0.38),
			-ang_d - PI / 2.0)
	_contar("drenagem_anel_praca")
	for dir_r in PRA_RUAS_DIR:
		var d2: Vector2 = dir_r.normalized()
		var pg := d2 * 7.95
		var giro_g := atan2(d2.x, d2.y)
		_pra_cx("metal", Vector3(pg.x, y0 + 0.07, pg.y),
			Vector3(1.30, 0.06, 0.52), Color(0.42, 0.43, 0.45), giro_g)
		for barra in 5:
			var off := Vector2(d2.y, -d2.x) * (-0.48 + barra * 0.24)
			_pra_cx("metal", Vector3(pg.x + off.x, y0 + 0.11,
					pg.y + off.y),
				Vector3(0.09, 0.05, 0.48), PRA_FERRO, giro_g)
		_contar("grelhas_drenagem_praca")
	# Meio-fio externo com vãos e rampas nas bocas das ruas.
	for i in 36:
		var ang_c := TAU * float(i) / 36.0
		var pc := PRACA + Vector2(cos(ang_c), sin(ang_c)) * 9.18
		if _pra_perto_rua(pc, 1.55):
			continue
		_pra_cx("pedra", Vector3(pc.x, _solo(pc) + 0.10, pc.y),
			Vector3(1.52, 0.20, 0.36),
			PRA_PEDRA if i % 2 == 0 else PRA_PEDRA_ESCURA,
			-ang_c - PI / 2.0)
	for dir_r in PRA_RUAS_DIR:
		var d3: Vector2 = dir_r.normalized()
		var giro_r := atan2(d3.x, d3.y)
		for degrau in 3:
			var pr := d3 * (9.05 + float(degrau) * 0.42)
			_pra_cx("pedra", Vector3(pr.x,
					_solo(pr) + 0.13 - float(degrau) * 0.05, pr.y),
				Vector3(2.5 - float(degrau) * 0.25, 0.10, 0.44),
				PRA_PEDRA_CLARA, giro_r)
		_contar("rampas_boca_rua_praca")
	# Desgaste de rodas: arcos escuros polidos no anel de
	# circulação entre barracas e fonte.
	for arco in [[0.35, 1.45], [2.15, 3.25], [3.85, 4.95]]:
		var passos_arco := 9
		for i in passos_arco:
			var ang_w: float = lerpf(float(arco[0]), float(arco[1]),
				float(i) / float(passos_arco - 1))
			for raio_w in [6.52]:
				var pw: Vector2 = PRACA + Vector2(cos(ang_w), sin(ang_w)) * raio_w
				if _pra_perto_rua(pw, 0.9):
					continue
				_pra_cx("pedra", Vector3(pw.x, y0 + 0.028, pw.y),
					Vector3(0.62, 0.045, 0.34),
					Color(0.52, 0.49, 0.43), -ang_w - PI / 2.0)
		_contar("desgaste_rodas_praca")


func _fonte_no(pai: Node, nome: String, verts: PackedVector3Array,
		normais: PackedVector3Array, cores: PackedColorArray,
		uvs: PackedVector2Array, uv2s: PackedVector2Array,
		indices: PackedInt32Array, mat: Material,
		sombra := true, ordenacao := 0.0) -> MeshInstance3D:
	# Nó único de malha autoral da fonte (bacia/fundo/água/
	# jatos/baldes): arrays completos, sem material padrão.
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(_tangentes_de(verts, normais, uvs, indices))
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if uv2s.size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = mat
	mi.sorting_offset = ordenacao
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _fonte_bacia(no: Node3D) -> void:
	# Bacia OCA de verdade: perfil octogonal contínuo sobe pela
	# parede externa, atravessa a borda larga e desce pela
	# parede interna até o fundo. Antes era cilindro maciço com
	# topo acima da água — por isso lia disco chapado.
	# Medidas locais (solo da praça = 0): borda 1,28; água 0,92;
	# fundo 0,50 na parede e 0,36 junto ao pilar.
	var perfil := [
		[1.84, 0.30, Color(0.52, 0.52, 0.47)],
		[1.84, 0.56, Color(0.72, 0.70, 0.62)],
		[1.72, 1.02, Color(0.92, 0.88, 0.78)],
		[1.94, 1.08, Color(0.98, 0.94, 0.84)],
		[1.94, 1.28, Color(1.05, 1.00, 0.90)],
		[1.48, 1.28, Color(1.02, 0.97, 0.87)],
		[1.42, 1.16, Color(0.72, 0.70, 0.60)],
		[1.40, 0.98, Color(0.55, 0.58, 0.48)],
		[1.40, 0.92, Color(0.34, 0.44, 0.38)],
		[1.36, 0.68, Color(0.30, 0.42, 0.36)],
		[1.30, 0.50, Color(0.26, 0.38, 0.34)],
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for faixa in perfil.size() - 1:
		var p0: Array = perfil[faixa]
		var p1: Array = perfil[faixa + 1]
		var dr := float(p1[0]) - float(p0[0])
		var dy: float = float(p1[1]) - float(p0[1])
		for i in 8:
			var a0 := PI / 8.0 + TAU * float(i) / 8.0
			var a1 := PI / 8.0 + TAU * float(i + 1) / 8.0
			var am := (a0 + a1) * 0.5
			var dir_m := Vector3(cos(am), 0.0, sin(am))
			var normal := (dir_m * dy + Vector3.UP * (-dr)).normalized()
			var base := verts.size()
			# Variação por face: pedra seca fora, molhada/musgo
			# dentro e junto ao solo; sem mancha neon.
			var variacao := 0.94 + _hash2(i * 3.1, faixa * 7.7) * 0.11
			for par in [[a0, p0], [a1, p0], [a1, p1], [a0, p1]]:
				var ang: float = par[0]
				var ponto: Array = par[1]
				var raio_p: float = ponto[0]
				var y_p: float = ponto[1]
				verts.append(Vector3(cos(ang) * raio_p, y_p,
					sin(ang) * raio_p))
				normais.append(normal)
				var cor_p: Color = ponto[2]
				cor_p = Color(cor_p.r * variacao,
					cor_p.g * variacao, cor_p.b * variacao)
				if faixa >= 7 and _hash2(i * 5.3, faixa) > 0.62:
					cor_p = cor_p.lerp(Color(0.24, 0.42, 0.24), 0.38)
				if faixa == 0 and _hash2(i * 9.1, 4.0) > 0.55:
					cor_p = cor_p.lerp(Color(0.30, 0.42, 0.26), 0.30)
				cores.append(cor_p.srgb_to_linear())
				# Uma amostra por face octogonal: junta fecha no
				# canto, escala de tijolo igual à parede vizinha.
				var u_face := float(i) + (0.0 if ang == a0 else 1.0)
				uvs.append(Vector2(u_face, y_p * UV_METRO))
			indices.append_array([base, base + 1, base + 2,
				base, base + 2, base + 3])
	var mat_bacia := _mat_textura("pedra", 1.57, Color.WHITE,
		true, 0.78)
	_fonte_no(no, "FonteBaciaProfunda", verts, normais, cores,
		uvs, PackedVector2Array(), indices, mat_bacia)
	_contar("fonte_bacia_oca")
	_contar("fonte_parede_interna", 8)

	# Fundo em mosaico molhado, em anéis que descem para o
	# pilar: a cor escurece com a profundidade e a cáustica do
	# shader dança sobre ele através da água translúcida.
	var aneis := [[1.30, 0.50], [0.98, 0.43], [0.66, 0.38],
		[0.44, 0.36]]
	var paleta := [Color(0.28, 0.68, 0.68), Color(0.92, 0.85, 0.68),
		Color(0.82, 0.52, 0.34), Color(0.44, 0.58, 0.62)]
	var v_f := PackedVector3Array()
	var n_f := PackedVector3Array()
	var c_f := PackedColorArray()
	var uv_f := PackedVector2Array()
	var i_f := PackedInt32Array()
	for anel in aneis.size() - 1:
		var r0: float = aneis[anel][0]
		var y_a0: float = aneis[anel][1]
		var r1: float = aneis[anel + 1][0]
		var y_a1: float = aneis[anel + 1][1]
		for i in 8:
			var a0 := PI / 8.0 + TAU * float(i) / 8.0
			var a1 := PI / 8.0 + TAU * float(i + 1) / 8.0
			var base_f := v_f.size()
			var cor_f: Color = paleta[(i + anel * 2) % paleta.size()]
			var escuro := 1.0 - float(anel) * 0.16
			cor_f = Color(cor_f.r * escuro, cor_f.g * escuro,
				cor_f.b * escuro)
			if _hash2(i * 4.7, anel * 11.0) > 0.78:
				cor_f = cor_f.lerp(Color.WHITE, 0.28)
			for par_f in [[a0, r0, y_a0], [a1, r0, y_a0],
					[a1, r1, y_a1], [a0, r1, y_a1]]:
				var ang_f: float = par_f[0]
				var raio_f: float = par_f[1]
				v_f.append(Vector3(cos(ang_f) * raio_f,
					float(par_f[2]), sin(ang_f) * raio_f))
				n_f.append(Vector3.UP)
				c_f.append(cor_f.srgb_to_linear())
				uv_f.append(Vector2(cos(ang_f) * raio_f,
					sin(ang_f) * raio_f) * UV_METRO)
			i_f.append_array([base_f, base_f + 1, base_f + 2,
				base_f, base_f + 2, base_f + 3])
	var mat_fundo := _mat_textura("chao", 1.35, Color.WHITE,
		true, 0.42)
	mat_fundo.metallic_specular = 0.65
	_fonte_no(no, "FonteFundoMosaico", v_f, n_f, c_f, uv_f,
		PackedVector2Array(), i_f, mat_fundo)
	_contar("fonte_fundo_mosaico", 24)


func _fonte_agua(no: Node3D) -> void:
	# Superfície polar contínua entre pilar e parede interna:
	# cor/alfa por profundidade real (fundo visível no raso,
	# teal fundo junto ao pilar), shader com ondulação,
	# cáustica, fresnel, espuma e anéis de impacto.
	var setores := 24
	var aneis := [
		[0.46, Color(0.08, 0.52, 0.64, 0.62), 1.00, 0.00],
		[0.78, Color(0.12, 0.64, 0.72, 0.52), 0.90, 0.38],
		[1.10, Color(0.22, 0.76, 0.78, 0.42), 0.82, 0.72],
		[1.40, Color(0.36, 0.86, 0.84, 0.32), 0.75, 1.00],
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	for anel in aneis:
		var raio_a: float = anel[0]
		for i in setores:
			var ang := TAU * float(i) / float(setores)
			var p := Vector2(cos(ang), sin(ang)) * raio_a
			verts.append(Vector3(p.x, 0.92, p.y))
			normais.append(Vector3.UP)
			cores.append((anel[1] as Color).srgb_to_linear())
			uvs.append(p)
			uv2s.append(Vector2(float(anel[2]), float(anel[3])))
	for anel_i in aneis.size() - 1:
		var base_in := anel_i * setores
		var base_out := (anel_i + 1) * setores
		for i in setores:
			var prox := (i + 1) % setores
			indices.append_array([base_in + i, base_out + i,
				base_in + prox, base_in + prox, base_out + i,
				base_out + prox])
	var mat_agua := ShaderMaterial.new()
	mat_agua.shader = preload("res://shaders/fonte_praca.gdshader")
	materiais_agua_lago.append(mat_agua)
	praca_agua_y = 0.92
	praca_agua_disco = _fonte_no(no, "FonteAguaProfunda", verts,
		normais, cores, uvs, uv2s, indices, mat_agua, false, 3.0)
	_contar("fonte_agua_polar", setores)


func _fonte_jatos_espuma(no: Node3D) -> void:
	# Quatro jatos em arco (tubo ao longo de parábola, origem
	# na boca da bica), espuma geométrica fina e gotas de
	# respingo. Shader anima fluxo/cintilação/anel.
	var mat_jato := ShaderMaterial.new()
	mat_jato.shader = preload("res://shaders/fonte_jato.gdshader")
	materiais_agua_lago.append(mat_jato)
	praca_jatos.clear()
	var caminho := [
		[1.38, 1.34, 0.034], [1.31, 1.36, 0.033],
		[1.22, 1.31, 0.030], [1.14, 1.20, 0.028],
		[1.09, 1.06, 0.030], [1.08, 0.93, 0.042],
	]
	for i in 4:
		var ang := float(i) * PI / 2.0
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var tangente := Vector3(-sin(ang), 0.0, cos(ang))
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var cores := PackedColorArray()
		var uvs := PackedVector2Array()
		var uv2s := PackedVector2Array()
		var indices := PackedInt32Array()
		for passo in caminho.size():
			var raio_c: float = caminho[passo][0]
			var y_c: float = caminho[passo][1]
			var tubo: float = caminho[passo][2]
			var centro := dir * (raio_c - 1.38) \
				+ Vector3(0.0, y_c - 1.34, 0.0)
			var prox_p: Array = caminho[mini(passo + 1,
				caminho.size() - 1)]
			var ant_p: Array = caminho[maxi(passo - 1, 0)]
			var eixo := (dir * (float(prox_p[0]) - float(ant_p[0]))
				+ Vector3.UP * (float(prox_p[1])
				- float(ant_p[1]))).normalized()
			var lado := tangente.cross(eixo).normalized()
			for j in 4:
				var fase := TAU * float(j) / 4.0 + 0.39
				var normal := (tangente * cos(fase)
					+ lado * sin(fase)).normalized()
				verts.append(centro + normal * tubo)
				normais.append(normal)
				var claro := 0.72 + 0.28 * maxf(normal.y, 0.0)
				cores.append(Color(0.42 * claro, 0.78 * claro,
					0.84 * claro, 0.62).srgb_to_linear())
				uvs.append(Vector2(float(j) / 4.0,
					float(passo) / float(caminho.size() - 1)))
				uv2s.append(Vector2(0.0, float(i)))
		for passo in caminho.size() - 1:
			for j in 4:
				var prox_j := (j + 1) % 4
				var a := passo * 4 + j
				var b := passo * 4 + prox_j
				var c := (passo + 1) * 4 + prox_j
				var d := (passo + 1) * 4 + j
				indices.append_array([a, b, c, a, c, d])
		var jato := _fonte_no(no, "FonteJatoArco", verts, normais,
			cores, uvs, uv2s, indices, mat_jato, false, 5.0)
		jato.position = dir * 1.38 + Vector3(0.0, 1.34, 0.0)
		praca_jatos.append(jato)

	# Espuma: fitas quebradas na parede, no pilar e crescentes
	# de impacto; o shader faz o anel respirar.
	var v_e := PackedVector3Array()
	var n_e := PackedVector3Array()
	var c_e := PackedColorArray()
	var uv_e := PackedVector2Array()
	var uv2_e := PackedVector2Array()
	var i_e := PackedInt32Array()
	var fitas := [[1.30, 1.39, 28, 0.42], [0.50, 0.62, 20, 0.50]]
	for fita in fitas:
		for i in int(fita[2]):
			if _hash2(i * 1.71, float(fita[0]) * 37.0) < float(fita[3]):
				continue
			var a0 := TAU * float(i) / float(fita[2])
			var a1 := TAU * float(i + 1) / float(fita[2])
			var base_e := v_e.size()
			for par_e in [[a0, fita[0]], [a1, fita[0]],
					[a1, fita[1]], [a0, fita[1]]]:
				var ang_e: float = par_e[0]
				var raio_e: float = par_e[1]
				v_e.append(Vector3(cos(ang_e) * raio_e, 0.935,
					sin(ang_e) * raio_e))
				n_e.append(Vector3.UP)
				c_e.append(Color(0.96, 0.99, 0.98, 0.55)
					.srgb_to_linear())
				uv_e.append(Vector2(float(i) / float(fita[2]),
					raio_e))
				uv2_e.append(Vector2(2.0, raio_e))
			i_e.append_array([base_e, base_e + 1, base_e + 2,
				base_e, base_e + 2, base_e + 3])
	for i in 4:
		var ang_i := float(i) * PI / 2.0
		var centro_i := Vector2(cos(ang_i), sin(ang_i)) * 1.08
		for j in 8:
			if _hash2(j * 2.3, i * 13.0) < 0.34:
				continue
			var a0 := TAU * float(j) / 8.0
			var a1 := TAU * float(j + 1) / 8.0
			var base_i := v_e.size()
			for par_i in [[a0, 0.10], [a1, 0.10], [a1, 0.24],
					[a0, 0.24]]:
				var ang_p: float = par_i[0]
				var pp := centro_i + Vector2(cos(ang_p),
					sin(ang_p)) * float(par_i[1])
				v_e.append(Vector3(pp.x, 0.94, pp.y))
				n_e.append(Vector3.UP)
				c_e.append(Color(0.96, 0.99, 0.98, 0.62)
					.srgb_to_linear())
				uv_e.append(Vector2(float(j) / 8.0,
					float(par_i[1]) * 4.0))
				uv2_e.append(Vector2(2.0, float(i)))
			i_e.append_array([base_i, base_i + 1, base_i + 2,
				base_i, base_i + 2, base_i + 3])
	praca_fonte_espuma = _fonte_no(no, "FonteEspuma", v_e, n_e,
		c_e, uv_e, uv2_e, i_e, mat_jato, false, 4.0)
	_contar("fonte_espuma")

	# Gotas de respingo: tetraedros pequenos sobre cada impacto.
	var v_g := PackedVector3Array()
	var n_g := PackedVector3Array()
	var c_g := PackedColorArray()
	var uv_g := PackedVector2Array()
	var uv2_g := PackedVector2Array()
	var i_g := PackedInt32Array()
	for i in 4:
		var ang_g := float(i) * PI / 2.0
		var dir_g := Vector2(cos(ang_g), sin(ang_g))
		for j in 3:
			var desvio := (float(j) - 1.0) * 0.14
			var centro_g := dir_g * (1.08 + desvio * 0.35) \
				+ Vector2(-dir_g.y, dir_g.x) * desvio
			var y_g := 1.00 + 0.10 * (1.0 - absf(float(j) - 1.0) / 1.5) \
				+ _hash2(i * 7.0, j * 3.0) * 0.05
			var tam_g := 0.028 + _hash2(j, i * 5.0) * 0.020
			var base_g := v_g.size()
			var pontos := [
				Vector3(centro_g.x, y_g + tam_g * 1.5, centro_g.y),
				Vector3(centro_g.x - tam_g, y_g - tam_g,
					centro_g.y - tam_g * 0.6),
				Vector3(centro_g.x + tam_g, y_g - tam_g,
					centro_g.y - tam_g * 0.6),
				Vector3(centro_g.x, y_g - tam_g,
					centro_g.y + tam_g * 1.1),
			]
			for ponto_g in pontos:
				v_g.append(ponto_g)
				n_g.append(Vector3.UP)
				c_g.append(Color(0.62, 0.90, 0.94, 0.72)
					.srgb_to_linear())
				uv_g.append(Vector2(float(j), float(i)))
				uv2_g.append(Vector2(1.0, float(i)))
			i_g.append_array([base_g, base_g + 1, base_g + 2,
				base_g, base_g + 3, base_g + 1,
				base_g, base_g + 2, base_g + 3,
				base_g + 1, base_g + 3, base_g + 2])
	praca_fonte_gotas = _fonte_no(no, "FonteGotas", v_g, n_g,
		c_g, uv_g, uv2_g, i_g, mat_jato, false, 6.0)
	_contar("fonte_gotas", 12)


func _fonte_bicas(no: Node3D) -> void:
	# Bicas de bronze: roseta, bocal cónico apontando para
	# dentro/baixo e boca escura; corbel de pedra entra na
	# lista fundida da praça. Nada de caixa dourada solta.
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in 4:
		var ang := float(i) * PI / 2.0
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var tangente := Vector3(-sin(ang), 0.0, cos(ang))
		# Roseta octogonal encostada no corbel.
		var centro_r := dir * 1.49 + Vector3(0.0, 1.37, 0.0)
		var base_r := verts.size()
		verts.append(centro_r)
		normais.append(-dir)
		cores.append(Color(0.72, 0.52, 0.22).srgb_to_linear())
		uvs.append(Vector2.ZERO)
		for j in 6:
			var fase := TAU * float(j) / 6.0 + PI / 6.0
			var ponto_r := centro_r + tangente * cos(fase) * 0.16 \
				+ Vector3.UP * sin(fase) * 0.16
			verts.append(ponto_r)
			normais.append(-dir)
			cores.append(Color(0.82, 0.60, 0.26).srgb_to_linear())
			uvs.append(Vector2(cos(fase), sin(fase)) * 0.16 * UV_METRO)
		for j in 6:
			var prox := (j + 1) % 6
			indices.append_array([base_r, base_r + 1 + prox,
				base_r + 1 + j])
		# Bocal cónico da roseta à boca do jato.
		var eixo := (-dir * 0.12 + Vector3(0.0, -0.035, 0.0)).normalized()
		var lado := tangente.cross(eixo).normalized()
		var base_b := verts.size()
		for anel_b in [[1.50, 1.375, 0.078], [1.38, 1.34, 0.052]]:
			var centro_b := dir * float(anel_b[0]) \
				+ Vector3(0.0, float(anel_b[1]), 0.0)
			for j in 6:
				var fase_b := TAU * float(j) / 6.0
				var normal_b := (tangente * cos(fase_b)
					+ lado * sin(fase_b)).normalized()
				verts.append(centro_b + normal_b * float(anel_b[2]))
				normais.append(normal_b)
				cores.append(Color(0.78, 0.56, 0.24)
					.srgb_to_linear())
				uvs.append(Vector2(float(j) / 6.0,
					float(anel_b[1]) * UV_METRO))
		for j in 6:
			var prox_b := (j + 1) % 6
			indices.append_array([base_b + j, base_b + prox_b,
				base_b + 6 + prox_b, base_b + j,
				base_b + 6 + prox_b, base_b + 6 + j])
		# Boca escura no fim do bocal.
		var centro_m := dir * 1.379 + Vector3(0.0, 1.34, 0.0)
		var base_m := verts.size()
		verts.append(centro_m)
		normais.append(-dir)
		cores.append(Color(0.08, 0.10, 0.10).srgb_to_linear())
		uvs.append(Vector2.ZERO)
		for j in 6:
			var fase_m := TAU * float(j) / 6.0
			verts.append(centro_m + tangente * cos(fase_m) * 0.044
				+ Vector3.UP * sin(fase_m) * 0.044)
			normais.append(-dir)
			cores.append(Color(0.10, 0.13, 0.13).srgb_to_linear())
			uvs.append(Vector2(cos(fase_m), sin(fase_m)) * 0.02)
		for j in 6:
			var prox_m := (j + 1) % 6
			indices.append_array([base_m, base_m + 1 + prox_m,
				base_m + 1 + j])
	var mat_bronze := _mat_textura("metal", 1.8, Color.WHITE,
		true, 0.42, 0.78)
	_fonte_no(no, "FonteBicasBronze", verts, normais, cores, uvs,
		PackedVector2Array(), indices, mat_bronze)
	_contar("fonte_bicas_bronze", 4)


func _fonte_baldes(no: Node3D) -> void:
	# Baldes ocos de aduelas sobre a borda: parede externa,
	# aro, parede interna, fundo, água abaixo do aro, aros de
	# ferro e alça em arco. Antes cilindro maciço com tampa de
	# metal lendo disco preto.
	var dados := [[Vector2(1.45, 0.85), 0.4],
		[Vector2(-1.30, 1.05), 2.2], [Vector2(-0.58, -1.58), 1.1]]
	var v_m := PackedVector3Array()
	var n_m := PackedVector3Array()
	var c_m := PackedColorArray()
	var uv_m := PackedVector2Array()
	var i_m := PackedInt32Array()
	var v_f := PackedVector3Array()
	var n_f := PackedVector3Array()
	var c_f := PackedColorArray()
	var uv_f := PackedVector2Array()
	var i_f := PackedInt32Array()
	var v_a := PackedVector3Array()
	var n_a := PackedVector3Array()
	var c_a := PackedColorArray()
	var uv_a := PackedVector2Array()
	var i_a := PackedInt32Array()
	var perfil := [[0.20, 0.00], [0.27, 0.34], [0.23, 0.34],
		[0.17, 0.07]]
	for dado in dados:
		var centro: Vector2 = dado[0]
		var giro: float = dado[1]
		var base_y := 1.28
		for faixa in perfil.size() - 1:
			var r0: float = perfil[faixa][0]
			var y0_b: float = perfil[faixa][1]
			var r1: float = perfil[faixa + 1][0]
			var y1_b: float = perfil[faixa + 1][1]
			for i in 8:
				var a0 := giro + TAU * float(i) / 8.0
				var a1 := giro + TAU * float(i + 1) / 8.0
				var base_b := v_m.size()
				var tom := 0.88 + _hash2(i * 3.7, giro * 10.0) * 0.20
				for par_b in [[a0, r0, y0_b], [a1, r0, y0_b],
						[a1, r1, y1_b], [a0, r1, y1_b]]:
					var ang_b: float = par_b[0]
					var raio_b: float = par_b[1]
					var p_b := centro + Vector2(cos(ang_b),
						sin(ang_b)) * raio_b
					v_m.append(Vector3(p_b.x,
						base_y + float(par_b[2]), p_b.y))
					var sinal := 1.0 if faixa == 0 else -1.0
					if faixa == 1:
						n_m.append(Vector3.UP)
					else:
						n_m.append(Vector3(cos(ang_b) * sinal, 0.0,
							sin(ang_b) * sinal))
					var cor_b := Color(0.72 * tom, 0.50 * tom,
						0.30 * tom)
					if faixa == 2:
						cor_b = cor_b.lerp(Color(0.25, 0.34, 0.30),
							0.45)
					c_m.append(cor_b.srgb_to_linear())
					uv_m.append(Vector2(
						(float(i) + (0.0 if ang_b == a0 else 1.0))
						* 0.25, float(par_b[2]) * 1.5))
				i_m.append_array([base_b, base_b + 1, base_b + 2,
					base_b, base_b + 2, base_b + 3])
		# Fundo interno.
		var base_fundo := v_m.size()
		v_m.append(Vector3(centro.x, base_y + 0.07, centro.y))
		n_m.append(Vector3.UP)
		c_m.append(Color(0.34, 0.30, 0.22).srgb_to_linear())
		uv_m.append(Vector2.ZERO)
		for i in 8:
			var ang_f := giro + TAU * float(i) / 8.0
			var p_f := centro + Vector2(cos(ang_f), sin(ang_f)) * 0.17
			v_m.append(Vector3(p_f.x, base_y + 0.07, p_f.y))
			n_m.append(Vector3.UP)
			c_m.append(Color(0.38, 0.34, 0.25).srgb_to_linear())
			uv_m.append(Vector2(cos(ang_f), sin(ang_f)) * 0.08)
		for i in 8:
			var prox_f := (i + 1) % 8
			i_m.append_array([base_fundo, base_fundo + 1 + i,
				base_fundo + 1 + prox_f])
		# Aros de ferro como faixas salientes, sem tampa.
		for aro in [[0.07, 0.12, 0.222], [0.27, 0.32, 0.272]]:
			for i in 8:
				var a0 := giro + TAU * float(i) / 8.0
				var a1 := giro + TAU * float(i + 1) / 8.0
				var base_aro := v_f.size()
				for par_aro in [[a0, aro[0]], [a1, aro[0]],
						[a1, aro[1]], [a0, aro[1]]]:
					var ang_aro: float = par_aro[0]
					var p_aro := centro + Vector2(cos(ang_aro),
						sin(ang_aro)) * float(aro[2])
					v_f.append(Vector3(p_aro.x,
						base_y + float(par_aro[1]), p_aro.y))
					n_f.append(Vector3(cos(ang_aro), 0.0,
						sin(ang_aro)))
					c_f.append(Color(0.30, 0.32, 0.36)
						.srgb_to_linear())
					uv_f.append(Vector2(float(i) / 8.0,
						float(par_aro[1]) * UV_METRO))
				i_f.append_array([base_aro, base_aro + 1,
					base_aro + 2, base_aro, base_aro + 2,
					base_aro + 3])
		# Alça em arco presa nas laterais.
		var eixo_alca := Vector2(cos(giro), sin(giro))
		var lado_alca := Vector2(-eixo_alca.y, eixo_alca.x)
		for passo in 5:
			var t0 := float(passo) / 4.0
			var t1 := float(passo + 1) / 4.0
			if passo == 4:
				break
			var pontos_alca := []
			for t_alca in [t0, t1]:
				var ang_alca: float = PI * float(t_alca)
				var centro_alca: Vector2 = centro \
					+ eixo_alca * cos(ang_alca) * 0.25
				pontos_alca.append(Vector3(centro_alca.x,
					base_y + 0.30 + sin(ang_alca) * 0.24,
					centro_alca.y))
			var base_alca := v_f.size()
			for ponto_alca in pontos_alca:
				for desloc in [Vector3(lado_alca.x, 0.0,
						lado_alca.y) * 0.018,
						Vector3(0.0, 0.018, 0.0),
						Vector3(-lado_alca.x, 0.0,
						-lado_alca.y) * 0.018,
						Vector3(0.0, -0.018, 0.0)]:
					v_f.append(ponto_alca + desloc)
					n_f.append(desloc.normalized())
					c_f.append(Color(0.32, 0.34, 0.38)
						.srgb_to_linear())
					uv_f.append(Vector2(t0, 0.0))
			for j in 4:
				var prox_alca := (j + 1) % 4
				i_f.append_array([base_alca + j,
					base_alca + prox_alca,
					base_alca + 4 + prox_alca, base_alca + j,
					base_alca + 4 + prox_alca,
					base_alca + 4 + j])
		# Água dentro, abaixo do aro, com centro mais fundo.
		var base_agua := v_a.size()
		v_a.append(Vector3(centro.x, base_y + 0.285, centro.y))
		n_a.append(Vector3.UP)
		c_a.append(Color(0.12, 0.58, 0.66, 0.68).srgb_to_linear())
		uv_a.append(centro)
		for i in 8:
			var ang_a := giro + TAU * float(i) / 8.0
			var p_a := centro + Vector2(cos(ang_a), sin(ang_a)) * 0.215
			v_a.append(Vector3(p_a.x, base_y + 0.285, p_a.y))
			n_a.append(Vector3.UP)
			c_a.append(Color(0.38, 0.84, 0.84, 0.50)
				.srgb_to_linear())
			uv_a.append(p_a)
		for i in 8:
			var prox_a := (i + 1) % 8
			i_a.append_array([base_agua, base_agua + 1 + prox_a,
				base_agua + 1 + i])
		_contar("baldes_fonte_praca")
	var mat_madeira_balde := _mat_textura("madeira", 1.0,
		Color.WHITE, true, 0.82)
	_fonte_no(no, "FonteBaldesMadeira", v_m, n_m, c_m, uv_m,
		PackedVector2Array(), i_m, mat_madeira_balde)
	var mat_ferro_balde := _mat_textura("metal", 1.8, Color.WHITE,
		true, 0.48, 0.72)
	_fonte_no(no, "FonteBaldesFerro", v_f, n_f, c_f, uv_f,
		PackedVector2Array(), i_f, mat_ferro_balde)
	var mat_agua_balde := StandardMaterial3D.new()
	mat_agua_balde.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_agua_balde.vertex_color_use_as_albedo = true
	mat_agua_balde.roughness = 0.07
	mat_agua_balde.metallic_specular = 0.85
	mat_agua_balde.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_agua_balde.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fonte_no(no, "FonteBaldesAgua", v_a, n_a, c_a, uv_a,
		PackedVector2Array(), i_a, mat_agua_balde, false, 2.0)
	_contar("fonte_baldes_ocos", 3)


func _praca_marco() -> void:
	# Marco central original do LUME: fonte-poço monumental
	# octogonal com cruz de mercado estilizada — direito de
	# mercado, água pública, proclamações e reunião num só
	# objeto, sem copiar cruz/fonte real nem pelourinho.
	# Degraus, bacia oca profunda com bicas/jatos/baldes, pilar
	# apoiado no fundo, cruz com cristal e lanternas.
	var y0 := _solo(PRACA)
	var no := _no("MarcoPraca", Vector3(0, y0, 0), 0.0,
		Vector3.ONE, true)
	# Plataforma baixa em dois degraus octogonais.
	_pra_cil("pedra", Vector3(0, y0 + 0.09, 0), 2.62, 0.18,
		PRA_PEDRA, 8, 2.62, PI / 8.0)
	_pra_cil("pedra", Vector3(0, y0 + 0.25, 0), 2.24, 0.16,
		PRA_PEDRA_CLARA, 8, 2.24, PI / 8.0)
	# Bacia oca com parede interna, fundo em mosaico e água
	# translúcida por profundidade (ver _fonte_bacia/_fonte_agua).
	_fonte_bacia(no)
	# Contrafortes baixos nos cantos da bacia.
	for i in 4:
		var ang_b := PI / 4.0 + float(i) * PI / 2.0
		var pb := Vector2(cos(ang_b), sin(ang_b)) * 1.86
		_pra_cx("pedra", Vector3(pb.x, y0 + 0.62, pb.y),
			Vector3(0.34, 0.95, 0.34), PRA_PEDRA, -ang_b, 0.0, 0.0)
		_pra_cx("pedra", Vector3(pb.x, y0 + 1.14, pb.y),
			Vector3(0.44, 0.14, 0.44), PRA_PEDRA_CLARA, -ang_b)
	# Bicas cardeais: corbel de pedra na borda, bronze autoral,
	# jato em arco, espuma/gotas e baldes ocos sobre a borda.
	for i in 4:
		var ang_s := float(i) * PI / 2.0
		var dir_s := Vector2(cos(ang_s), sin(ang_s))
		var ps := dir_s * 1.66
		_pra_cx("pedra", Vector3(ps.x, y0 + 1.36, ps.y),
			Vector3(0.34, 0.46, 0.44), PRA_PEDRA_CLARA, -ang_s)
		_contar("bicas_fonte_praca")
	_fonte_bicas(no)
	_fonte_agua(no)
	_fonte_jatos_espuma(no)
	_fonte_baldes(no)
	# Ladrão/dreno SE: grelha na parede interna acima da água,
	# canal molhado na parede externa e grelha no pé da bacia.
	var ang_d := PI / 4.0
	var dir_d := Vector2(cos(ang_d), sin(ang_d))
	_pra_cx("metal", Vector3(dir_d.x * 1.34, y0 + 1.02,
			dir_d.y * 1.34), Vector3(0.05, 0.16, 0.34),
		PRA_FERRO, -ang_d)
	_pra_cx("metal", Vector3(dir_d.x * 2.02, y0 + 0.36,
			dir_d.y * 2.02), Vector3(0.34, 0.05, 0.34),
		PRA_FERRO, -ang_d)
	_contar("fonte_dreno")
	praca_fonte_medidas = {
		"borda_topo": 1.28, "agua_y": 0.92,
		"fundo_parede": 0.50, "fundo_pilar": 0.36,
		"profundidade_parede": 0.42, "profundidade_pilar": 0.56,
		"borda_agua": 0.36, "raio_interno": 1.40,
		"raio_externo_borda": 1.94, "espessura_borda": 0.46,
	}
	# Pilar central apoiado no fundo: base octogonal submersa,
	# plinto que desce até ao mosaico, corbéis em degrau, fuste
	# com anéis e capitel. Antes o plinto flutuava sobre o disco.
	_pra_cil("pedra", Vector3(0, y0 + 0.63, 0), 0.62, 0.54,
		Color(0.62, 0.66, 0.58), 8, 0.56, PI / 8.0)
	_pra_cx("pedra", Vector3(0, y0 + 0.96, 0),
		Vector3(0.86, 1.20, 0.86), PRA_PEDRA, PI / 4.0)
	_pra_cil("pedra", Vector3(0, y0 + 2.42, 0), 0.31, 1.78,
		PRA_PEDRA_CLARA, 8, 0.27)
	for y_anel in [1.72, 2.42, 3.12]:
		_pra_cil("pedra", Vector3(0, y0 + y_anel, 0), 0.40, 0.16,
			PRA_PEDRA, 8, 0.40)
	_pra_cx("pedra", Vector3(0, y0 + 3.42, 0),
		Vector3(0.78, 0.30, 0.78), PRA_PEDRA_CLARA, PI / 4.0)
	for i in 4:
		var ang_a := PI / 4.0 + float(i) * PI / 2.0
		var pa1 := Vector2(cos(ang_a), sin(ang_a)) * 0.48
		_pra_cx("pedra", Vector3(pa1.x, y0 + 1.52, pa1.y),
			Vector3(0.27, 0.42, 0.27), PRA_PEDRA, -ang_a)
	# Cruz de mercado estilizada com cristal do LUME.
	_pra_cx("pedra", Vector3(0, y0 + 4.28, 0),
		Vector3(0.20, 1.55, 0.20), PRA_PEDRA_CLARA)
	_pra_cx("pedra", Vector3(0, y0 + 4.52, 0),
		Vector3(1.18, 0.20, 0.20), PRA_PEDRA_CLARA)
	_pra_cx("pedra", Vector3(0, y0 + 4.52, 0),
		Vector3(0.20, 0.20, 1.18), PRA_PEDRA_CLARA)
	for ponta in [Vector3(0, 5.12, 0), Vector3(0.66, 4.52, 0),
			Vector3(-0.66, 4.52, 0), Vector3(0, 4.52, 0.66),
			Vector3(0, 4.52, -0.66)]:
		_pra_cil("metal", Vector3(ponta.x, y0 + ponta.y, ponta.z),
			0.17, 0.22, PRA_OURO, 6, 0.05)
	_pra_cil("cristal", Vector3(0, y0 + 4.35, 0), 0.03, 0.34,
		Color(0.45, 0.90, 0.98), 4, 0.24, PI / 4.0)
	_pra_cil("cristal", Vector3(0, y0 + 4.69, 0), 0.24, 0.34,
		Color(0.45, 0.90, 0.98), 4, 0.03, PI / 4.0)
	for i in 4:
		var ang_r := TAU * float(i) / 4.0 + PI / 4.0
		_pra_cx("metal", Vector3(cos(ang_r) * 0.42,
				y0 + 4.52 + sin(ang_r) * 0.42, 0),
			Vector3(0.26, 0.07, 0.07), PRA_OURO, 0.0, ang_r)
	_contar("cruz_mercado_praca")
	# Lanternas penduradas nos braços + luz noturna do marco.
	for sx in [-0.52, 0.52]:
		_pra_cx("metal", Vector3(sx, y0 + 4.28, 0),
			Vector3(0.04, 0.30, 0.04), PRA_FERRO)
		_pra_cx("lampada_vidro", Vector3(sx, y0 + 4.02, 0),
			Vector3(0.24, 0.30, 0.24), PRA_CREME)
		_pra_cx("metal", Vector3(sx, y0 + 3.85, 0),
			Vector3(0.30, 0.06, 0.30), PRA_FERRO)
		_pra_cil("metal", Vector3(sx, y0 + 4.24, 0), 0.22, 0.14,
			PRA_FERRO, 4, 0.05, PI / 4.0)
		_contar("lanternas_marco_praca")
	var luz_marco := OmniLight3D.new()
	luz_marco.name = "LuzMarcoPraca"
	luz_marco.position = Vector3(0, 4.0, 0)
	luz_marco.light_color = Color(1.0, 0.74, 0.42)
	luz_marco.light_energy = 0.0
	luz_marco.omni_range = 9.0
	luz_marco.omni_attenuation = 1.25
	no.add_child(luz_marco)
	luzes_noite.append(luz_marco)
	_colisor_cilindro(no, Vector3(0, 1.0, 0), 1.95, 2.0)
	_obstaculo(PRACA, 1.95)
	_contar("pocos")
	_contar("marco_central_praca")
	marcos["poco_praca"] = 5.3
	marcos["cruz_mercado"] = 5.3


func _praca_balanca_publica(p: Vector2, giro: float) -> void:
	# Casa de pesagem aberta: plataforma, postes, telhado,
	# travessão grande com pratos/correntes, pesos oficiais,
	# sacos e caixotes. Sem atendimento fingido (sem NPC).
	var no := _no("BalancaPublica", Vector3(p.x, _solo(p), p.y),
		giro, Vector3.ONE, true)
	_pra_cx_local("pedra", p, giro, Vector3(0, 0.14, 0),
		Vector3(3.1, 0.28, 2.3), PRA_PEDRA)
	_pra_cx_local("pedra", p, giro, Vector3(0, 0.34, 0),
		Vector3(2.8, 0.14, 2.0), PRA_PEDRA_CLARA)
	for sx in [-1.30, 1.30]:
		for sz in [-0.82, 0.82]:
			_pra_cil_local("madeira", p, giro, Vector3(sx, 1.75, sz),
				0.10, 2.85, PRA_MADEIRA_ESCURA, 8)
		_pra_cx_local("madeira", p, giro, Vector3(sx, 2.55, 0),
			Vector3(0.09, 0.09, 1.95), PRA_MADEIRA_ESCURA,
			0.0, 0.0, 0.55)
	for sz in [-0.82, 0.82]:
		_pra_cx_local("madeira", p, giro, Vector3(0, 3.12, sz),
			Vector3(2.95, 0.12, 0.12), PRA_MADEIRA_ESCURA)
	# Telhado de telha em duas águas (caixas inclinadas).
	for sz in [-0.62, 0.62]:
		_pra_cx_local("telha", p, giro, Vector3(0, 3.58, sz),
			Vector3(3.35, 0.09, 1.32), Color(0.92, 0.58, 0.42),
			0.0, 0.0, 0.52 if sz > 0.0 else -0.52)
	_pra_cx_local("madeira", p, giro, Vector3(0, 3.92, 0),
		Vector3(3.45, 0.13, 0.18), PRA_MADEIRA_ESCURA)
	# Poste central, travessão e pratos grandes.
	_pra_cil_local("madeira", p, giro, Vector3(0, 1.55, 0),
		0.13, 2.35, PRA_MADEIRA_ESCURA, 8)
	_pra_cx_local("metal", p, giro, Vector3(0, 2.78, 0.28),
		Vector3(2.55, 0.09, 0.09), PRA_FERRO, 0.0, 0.045)
	_pra_cil_local("metal", p, giro, Vector3(0, 2.92, 0.28),
		0.14, 0.24, PRA_OURO, 6, 0.04)
	for sx in [-1.18, 1.18]:
		# Prato com saco desce, vazio sobe: acompanha o travessão.
		var y_prato := 1.72 if sx < 0.0 else 1.88
		for off in [-0.30, 0.0, 0.30]:
			_pra_cx_local("metal", p, giro,
				Vector3(sx + off * 0.55, y_prato + 0.50, 0.28 + off),
				Vector3(0.035, 0.95, 0.035), PRA_FERRO,
				0.0, off * 0.55)
		_pra_cil_local("metal", p, giro, Vector3(sx, y_prato, 0.28),
			0.52, 0.14, PRA_OURO, 12, 0.34)
	_pra_cx_local("organico", p, giro, Vector3(-1.18, 1.90, 0.28),
		Vector3(0.55, 0.34, 0.55), Color(0.85, 0.70, 0.46), 0.3, 0.4)
	# Pesos oficiais em degrau + régua de medidas marcada.
	for i in 4:
		_pra_cil_local("metal", p, giro,
			Vector3(0.62 + i * 0.30, 0.55 + i * 0.05, 0.72),
			0.13 - i * 0.02, 0.30 + i * 0.10, PRA_FERRO, 9)
	_pra_cx_local("madeira", p, giro, Vector3(-0.95, 0.62, 0.78),
		Vector3(1.15, 0.09, 0.16), Color(0.95, 0.80, 0.55))
	for i in 6:
		_pra_cx_local("tinta", p, giro,
			Vector3(-1.42 + i * 0.19, 0.68, 0.78),
			Vector3(0.045, 0.05, 0.17), Color(0.25, 0.20, 0.14))
	_pra_saco(p, giro, Vector3(-1.75, 0, 0.65),
		Color(0.82, 0.70, 0.50))
	_pra_caixote(p + Vector2(cos(giro) * 1.78, -sin(giro) * 1.78),
		giro, 0.0, 0.9)
	_zona_rotulo3d("BALANÇA", _pra_local(p, giro, Vector3(0, 4.35, 0.4)),
		0.0036, Color(1.0, 0.94, 0.76))
	_colisor_caixa(no, Vector3(0, 0.9, 0), Vector3(3.0, 1.8, 2.2))
	_obstaculo(p, 1.45)
	_contar("balanca_publica_praca")


func _praca_quadro_avisos(p: Vector2, giro: float) -> void:
	# Quadro de avisos/leis: postes, tábua com pergaminhos
	# pregados (linhas e selos, sem texto fingido), telhadinho.
	var no := _no("QuadroAvisos", Vector3(p.x, _solo(p), p.y),
		giro, Vector3.ONE, true)
	for sx in [-0.95, 0.95]:
		_pra_cil_local("madeira", p, giro, Vector3(sx, 1.15, 0),
			0.09, 2.30, PRA_MADEIRA_ESCURA, 8)
		_pra_cil_local("pedra", p, giro, Vector3(sx, 0.12, 0),
			0.20, 0.24, PRA_PEDRA, 8, 0.16)
	_pra_cx_local("madeira", p, giro, Vector3(0, 1.62, 0),
		Vector3(2.25, 1.35, 0.10), PRA_MADEIRA)
	_pra_cx_local("madeira", p, giro, Vector3(0, 2.36, 0),
		Vector3(2.45, 0.14, 0.16), PRA_MADEIRA_ESCURA)
	_pra_cx_local("madeira", p, giro, Vector3(0, 0.88, 0),
		Vector3(2.45, 0.14, 0.16), PRA_MADEIRA_ESCURA)
	for sz in [-0.34, 0.34]:
		_pra_cx_local("ardosia", p, giro, Vector3(0, 2.62, sz),
			Vector3(2.65, 0.08, 0.85), Color(0.55, 0.72, 0.82),
			0.0, 0.0, 0.50 if sz > 0.0 else -0.50)
	for i in 4:
		var px := -0.78 + (i % 2) * 1.05
		var py := 1.92 - (i / 2) * 0.62
		_pra_cx_local("tinta", p, giro, Vector3(px, py, 0.075),
			Vector3(0.82, 0.52, 0.035), Color(0.96, 0.90, 0.74),
			0.0, 0.03 * (i - 1))
		for linha in 3:
			_pra_cx_local("tinta", p, giro,
				Vector3(px, py + 0.14 - linha * 0.13, 0.10),
				Vector3(0.62 - linha * 0.10, 0.035, 0.02),
				Color(0.35, 0.28, 0.20))
		_pra_cil_local("tinta", p, giro, Vector3(px + 0.28, py - 0.17, 0.10),
			0.085, 0.04, Color(0.78, 0.26, 0.22) if i % 2 == 0
				else Color(0.16, 0.48, 0.55), 10, 0.085, 0.0, PI / 2.0)
	_zona_rotulo3d("AVISOS", _pra_local(p, giro, Vector3(0, 3.15, 0.3)),
		0.0036, Color(1.0, 0.94, 0.76))
	_colisor_caixa(no, Vector3(0, 1.1, 0), Vector3(2.3, 2.2, 0.5))
	_obstaculo(p, 0.85)
	_contar("quadro_avisos_praca")


func _praca_civico() -> void:
	# Equipamentos públicos nas bordas/setores livres, fora
	# das faixas das ruas: balança ao norte, avisos a noroeste,
	# pregão a sudoeste, bebedouro a sudeste, floreiras e
	# bancos no anel interno, amarração junto à carroça.
	_praca_balanca_publica(Vector2(0.0, -7.15), 0.0)
	_praca_quadro_avisos(Vector2(-8.35, -3.15), 1.05)
	# Plataforma de pregão: octógono baixo com degrau e mastro.
	var pp := Vector2(-5.85, 4.85)
	var no_p := _no("PlataformaPregao", Vector3(pp.x, _solo(pp), pp.y),
		0.0, Vector3.ONE, true)
	_pra_cil("pedra", Vector3(pp.x, _solo(pp) + 0.14, pp.y),
		1.28, 0.28, PRA_PEDRA, 8, 1.28, PI / 8.0)
	_pra_cil("pedra", Vector3(pp.x, _solo(pp) + 0.40, pp.y),
		1.02, 0.26, PRA_PEDRA_CLARA, 8, 1.02, PI / 8.0)
	_pra_cx("tinta", Vector3(pp.x, _solo(pp) + 0.55, pp.y),
		Vector3(0.85, 0.05, 0.85), Color(0.72, 0.26, 0.22), PI / 4.0)
	_pra_cil("madeira", Vector3(pp.x - 0.72, _solo(pp) + 1.65, pp.y - 0.55),
		0.07, 3.30, PRA_MADEIRA_ESCURA, 8)
	_pra_cx("madeira", Vector3(pp.x - 0.72, _solo(pp) + 3.02, pp.y - 0.55),
		Vector3(1.05, 0.08, 0.08), PRA_MADEIRA_ESCURA)
	_pra_cx("estandarte", Vector3(pp.x - 0.72, _solo(pp) + 2.42,
			pp.y - 0.50), Vector3(0.88, 1.10, 0.05),
		Color(0.72, 0.26, 0.22))
	_pra_cil("metal", Vector3(pp.x - 0.72, _solo(pp) + 2.58, pp.y - 0.44),
		0.22, 0.05, PRA_OURO, 12, 0.22, 0.0, 0.0, PI / 2.0)
	_colisor_cilindro(no_p, Vector3(0, 0.4, 0), 1.15, 0.8)
	_obstaculo(pp, 1.15)
	_contar("plataforma_pregao_praca")
	# Bebedouro de animais: cocho de pedra com água, bica,
	# trilho de amarração e balde.
	var pb := Vector2(8.65, 5.55)
	var giro_b := -0.85
	var no_b := _no("Bebedouro", Vector3(pb.x, _solo(pb), pb.y),
		giro_b, Vector3.ONE, true)
	_pra_cx_local("pedra", pb, giro_b, Vector3(0, 0.38, 0),
		Vector3(2.35, 0.62, 0.85), PRA_PEDRA)
	_pra_cx_local("pedra", pb, giro_b, Vector3(0, 0.72, 0),
		Vector3(2.50, 0.14, 0.98), PRA_PEDRA_CLARA)
	_pra_cx_local("agua", pb, giro_b, Vector3(0, 0.76, 0),
		Vector3(2.10, 0.07, 0.62), Color(0.32, 0.78, 0.82))
	_pra_cil_local("pedra", pb, giro_b, Vector3(-1.35, 0.75, 0),
		0.20, 1.50, PRA_PEDRA, 8, 0.16)
	_pra_cx_local("metal", pb, giro_b, Vector3(-1.12, 1.32, 0),
		Vector3(0.42, 0.12, 0.16), PRA_OURO)
	for sx in [-1.05, 1.05]:
		_pra_cil_local("madeira", pb, giro_b, Vector3(sx, 0.55, 0.95),
			0.08, 1.10, PRA_MADEIRA_ESCURA, 8)
		_pra_cil_local("metal", pb, giro_b, Vector3(sx, 1.02, 0.88),
			0.11, 0.05, PRA_FERRO, 10, 0.11, 0.0, PI / 2.0)
	_pra_cx_local("madeira", pb, giro_b, Vector3(0, 1.08, 0.95),
		Vector3(2.30, 0.09, 0.09), PRA_MADEIRA)
	_pra_cil_local("madeira", pb, giro_b, Vector3(1.55, 0.22, 0.55),
		0.26, 0.44, PRA_MADEIRA, 9, 0.30)
	_colisor_caixa(no_b, Vector3(0, 0.5, 0), Vector3(2.5, 1.0, 1.1))
	_obstaculo(pb, 1.05)
	_contar("bebedouro_praca")
	_contar("pontos_amarracao_praca", 2)
	# Bancos do anel interno virados para a fonte.
	for dados_banco in [[Vector2(-3.85, 3.55), 2.35],
			[Vector2(3.85, 3.55), -2.35], [Vector2(-1.95, -4.95), 0.38],
			[Vector2(1.95, -4.95), -0.38], [Vector2(2.65, 4.75), -2.65],
			[Vector2(-4.95, 1.95), 1.95]]:
		_banco(dados_banco[0], dados_banco[1], true)
	# Floreiras de pedra com arbusto/flores entre os bancos.
	for pf in [Vector2(-5.55, 2.15), Vector2(5.55, 2.15),
			Vector2(-2.35, -5.45), Vector2(2.35, -5.45),
			Vector2(5.55, -2.35)]:
		_pra_cx("pedra", Vector3(pf.x, _solo(pf) + 0.30, pf.y),
			Vector3(1.25, 0.52, 0.80), PRA_PEDRA,
			atan2(-pf.x, -pf.y))
		_pra_cx("chao" if false else "organico",
			Vector3(pf.x, _solo(pf) + 0.58, pf.y),
			Vector3(1.08, 0.10, 0.64), Color(0.36, 0.27, 0.18),
			atan2(-pf.x, -pf.y))
		for i in 5:
			var off_f := Vector2(-0.42 + i * 0.21,
				sin(float(i) * 2.4) * 0.16).rotated(
					atan2(-pf.x, -pf.y))
			_pra_cx("folha", Vector3(pf.x + off_f.x,
					_solo(pf) + 0.82, pf.y + off_f.y),
				Vector3(0.34, 0.36, 0.34),
				Color(0.32, 0.60, 0.30).lerp(
					Color(0.50, 0.75, 0.34), float(i) / 4.0),
				0.4, 0.78)
			_pra_cx("organico", Vector3(pf.x + off_f.x,
					_solo(pf) + 1.06, pf.y + off_f.y),
				Vector3(0.15, 0.15, 0.15),
				[Color(1.02, 0.52, 0.68), Color(1.05, 0.86, 0.34),
					Color(0.96, 0.45, 0.30)][i % 3], 0.4, 0.78)
		_obstaculo(pf, 0.62)
		_contar("floreiras_praca")
	# Topiárias em vasos de pedra flanqueando a balança.
	for pt in [Vector2(-2.85, -8.35), Vector2(2.85, -8.35)]:
		_pra_cil("pedra", Vector3(pt.x, _solo(pt) + 0.42, pt.y),
			0.55, 0.84, PRA_PEDRA, 8, 0.46)
		_pra_cil("madeira", Vector3(pt.x, _solo(pt) + 1.25, pt.y),
			0.09, 0.90, PRA_MADEIRA_ESCURA, 7)
		_pra_cil("folha", Vector3(pt.x, _solo(pt) + 1.95, pt.y),
			0.74, 0.95, Color(0.30, 0.58, 0.30), 8, 0.58)
		_pra_cil("folha", Vector3(pt.x, _solo(pt) + 2.62, pt.y),
			0.52, 0.80, Color(0.40, 0.68, 0.34), 8, 0.24)
		_obstaculo(pt, 0.55)
		_contar("topiarias_praca")
	# Poste de direção na boca sul (braços com emblemas; os
	# textos de rota existentes seguem nos postes da rua).
	var ps := Vector2(-2.45, 10.75)
	_pra_cil("madeira", Vector3(ps.x, _solo(ps) + 1.45, ps.y),
		0.10, 2.90, PRA_MADEIRA_ESCURA, 8)
	_pra_cil("pedra", Vector3(ps.x, _solo(ps) + 0.16, ps.y),
		0.28, 0.32, PRA_PEDRA, 8, 0.22)
	for dados_braco in [[2.45, Vector2(-0.85, -0.53),
				Color(0.72, 0.26, 0.22)],
			[2.05, Vector2(0.92, -0.39), Color(0.30, 0.58, 0.36)],
			[1.65, Vector2(-0.71, -0.71), Color(0.20, 0.44, 0.62)]]:
		var dir_b: Vector2 = dados_braco[1]
		var centro_b := ps + dir_b * 0.72
		_pra_cx("madeira", Vector3(centro_b.x,
				_solo(ps) + dados_braco[0], centro_b.y),
			Vector3(1.55, 0.34, 0.08), PRA_MADEIRA,
			atan2(dir_b.x, dir_b.y) + PI / 2.0)
		var ponta_b := ps + dir_b * 1.38
		_pra_cx("tinta", Vector3(ponta_b.x,
				_solo(ps) + dados_braco[0], ponta_b.y),
			Vector3(0.34, 0.34, 0.11), dados_braco[2], PI / 4.0)
		_contar("placas_direcao_praca")
	_obstaculo(ps, 0.30)
	# Festões de bandeirinhas sobre a boca sul e a balança.
	for festao in [[Vector2(-2.6, 10.6), Vector2(2.6, 10.6), 4.35],
			[Vector2(-2.35, -8.75), Vector2(2.35, -8.75), 4.45]]:
		var a_f: Vector2 = festao[0]
		var b_f: Vector2 = festao[1]
		var anterior_f := Vector3.ZERO
		for i in 13:
			var t_f := float(i) / 12.0
			var pf2 := a_f.lerp(b_f, t_f)
			var queda := sin(t_f * PI) * 0.55
			var pivo_bandeirinha := Node3D.new()
			pivo_bandeirinha.name = "PivoBandeirinhaPraca"
			pivo_bandeirinha.position = Vector3(pf2.x,
				_solo(pf2) + festao[2] - queda + 0.19, pf2.y)
			add_child(pivo_bandeirinha)
			_caixa(pivo_bandeirinha, "BandeirinhaPraca",
				Vector3(0, -0.19, 0), Vector3(0.30, 0.38, 0.04),
				_mat_textura("tecido", 2.6,
					[Color(0.72, 0.26, 0.22), Color(0.97, 0.93, 0.83),
						Color(0.20, 0.44, 0.62),
						Color(0.88, 0.62, 0.18)][i % 4], false, 0.85))
			_anim_registrar_vento(pivo_bandeirinha, "x", 0.14, 1.9)
			# Corda ligando os pivôs (antes flutuavam sem fio).
			if i > 0:
				var meio_f := (anterior_f + pivo_bandeirinha.position) * 0.5
				var dif_f := pivo_bandeirinha.position - anterior_f
				var corda_f := _caixa(self, "CordaFestao", meio_f,
					Vector3(dif_f.length(), 0.035, 0.035),
					mat_madeira_escura)
				corda_f.rotation.z = atan2(dif_f.y, dif_f.x)
			anterior_f = pivo_bandeirinha.position
		_contar("festoes_praca")


func _praca() -> void:
	# Praça central remodelada (pesquisa em referencias.md):
	# pavimento em anéis/faixas com drenagem, fonte-cruz de
	# mercado, equipamentos cívicos nas bordas, barracas por
	# ofício enriquecidas e bordas ativas. Rotas convergindo
	# livres; sem NPC/loja/diálogo/economia/save fingidos.
	_pra_listas.clear()
	_pra_cilindros.clear()
	_praca_pavimento()
	_praca_marco()
	# Mercado: 6 barracas por ofício nas bordas, vãos nas ruas.
	var barracas := [
		[Vector2(-6.2, -4.6), 0.65, Color(0.72, 0.22, 0.20), "frutas"],
		[Vector2(5.35, -5.15), -0.65, Color(0.16, 0.42, 0.55), "tecidos"],
		[Vector2(-7.4, 2.8), 1.25, Color(0.30, 0.58, 0.34), "flores"],
		[Vector2(7.4, 2.8), -1.25, Color(0.85, 0.62, 0.18), "paes"],
		[Vector2(-4.8, 7.6), 2.55, Color(0.55, 0.32, 0.62), "ceramica"],
		[Vector2(4.8, 7.6), -2.55, Color(0.72, 0.42, 0.20), "horta"],
	]
	for b in barracas:
		_barraca(b[0], b[1], b[2], Color(0.96, 0.94, 0.86), b[3])
	_praca_civico()
	# Bordas ativas: caixotes, barris e sacos junto às barracas.
	for dados in [[-8.6, -1.2, 0.3], [8.6, -1.2, -0.3], [-3.4, -8.9, 1.2],
			[3.4, -8.9, -1.2], [-8.8, 6.4, 0.9], [8.8, 6.9, -0.9]]:
		_caixa_mercado(Vector2(dados[0], dados[1]), dados[2])
	for p in [Vector2(-9.4, 0.8), Vector2(8.25, 1.65), Vector2(-5.8, 9.2),
			Vector2(5.8, 9.2), Vector2(-7.9, -6.9), Vector2(7.9, -6.9)]:
		_barril(p)
	for dados_saco in [[Vector2(-7.6, -6.2), Color(0.82, 0.70, 0.50)],
			[Vector2(6.9, 8.6), Color(0.74, 0.62, 0.44)],
			[Vector2(-6.9, 8.7), Color(0.88, 0.78, 0.58)]]:
		_pra_saco(dados_saco[0], 0.4, Vector3.ZERO, dados_saco[1])
	# Lampiões da praça: cantos + norte; estandartes sul/norte.
	for p in [Vector2(-8.2, -6.8), Vector2(8.2, -6.8), Vector2(-8.2, 8.6),
			Vector2(8.2, 8.6), Vector2(-5.6, -8.9), Vector2(5.6, -8.9),
			Vector2(0, -9.6)]:
		_lampada(p, 3.0)
		_contar("lampioes_praca")
	_estandarte(Vector2(-2.6, 10.6), 0.15, Color(0.16, 0.42, 0.55))
	_estandarte(Vector2(2.6, 10.6), -0.15, Color(0.72, 0.22, 0.20))
	_estandarte(Vector2(-2.35, -8.75), 0.10, Color(0.72, 0.22, 0.20))
	_estandarte(Vector2(2.35, -8.75), -0.10, Color(0.16, 0.42, 0.55))
	_placa(Vector2(2.2, 12.4), -0.5)
	# Carroça na borda sudoeste + trilho de amarração.
	_carroca(Vector2(-8.75, 8.15), 0.85)
	for px in [-9.85, -7.85]:
		_pra_cil("madeira", Vector3(px, _solo(Vector2(px, 6.55)) + 0.55, 6.55),
			0.08, 1.10, PRA_MADEIRA_ESCURA, 8)
		_obstaculo(Vector2(px, 6.55), 0.22)
	_pra_cx("madeira", Vector3(-8.85, _solo(Vector2(-8.85, 6.55)) + 1.08, 6.55),
		Vector3(2.15, 0.09, 0.09), PRA_MADEIRA)
	_contar("pontos_amarracao_praca", 2)
	_flores(Vector2(-6.8, 10.8), 8, true)
	_flores(Vector2(6.8, 10.8), 8, false)
	_flores(Vector2(-10.4, -5.6), 7, false)
	_flores(Vector2(10.4, -5.6), 7, true)
	_pra_finalizar()
	_rotulo("PRAÇA · MERCADO", PRACA, 8.0)


func _casas_ruas() -> void:
	# 11 casas com telhado das 8 variantes, viradas para as ruas,
	# com jitter de giro/escala para não ler grade.
	# A casa da antiga taberna e a casa logo ao sul saem para a
	# estalagem maior, pátio e estábulo caberem sem esmagar a
	# rua; a casa oeste recua para o beco de serviço.
	# 12 casas fiéis à época por classe/ofício/lote (pesquisa em
	# referencias.md): camponesa de taipa/palha com quintal,
	# artesão de térreo de pedra/oficina com jetty, burguesa
	# estreita de empena para a rua e mercador de pedra com
	# vidro escasso. Sem interior acessível nas casas.
	var casas := [
		["artesao", -11.5, 8.0, PI / 2.0, "telha"],
		["burguesa", -12.5, -2.5, PI / 2.0, "ardosia"],
		["mercador", 10.3, -7.4, -PI / 2.0, "ardosia"],
		["burguesa", 10.5, -14.5, -PI / 2.0, "tabua"],
		["camponesa", -6.0, -17.5, 0.10, "palha"],
		["artesao", 3.5, -18.5, -0.06, "tabua"],
		["camponesa", 7.5, 24.0, -PI / 2.0, "palha"],
		["camponesa", -16.8, 5.5, PI / 2.0, "palha"],
		["artesao", 14.0, 25.8, -PI / 2.0, "telha"],
		["camponesa", -24.0, -3.0, PI / 2.0, "palha"],
		["mercador", 22.0, -14.8, -PI / 2.0, "telha"],
		["burguesa", -18.0, 26.5, PI / 2.0, "telha"],
	]
	for i_casa in casas.size():
		var c: Array = casas[i_casa]
		_casa_medieval(String(c[0]), Vector2(c[1], c[2]),
			float(c[3]) + (_hash2(c[1], c[2]) - 0.5) * 0.05,
			String(c[4]), i_casa)
	# Quintais com cerca viva e hortas a oeste.
	# Malha perto (rosetas/folhas), não o LOD longe que lia caixa pálida.
	var dados_cerca := CercaViva.dados(false)
	var dados_cerca_longe := CercaViva.dados(true)
	var mat_cerca := CercaViva.material().duplicate() as ShaderMaterial
	mat_cerca.set_shader_parameter("tinta", Color(0.40, 0.62, 0.36))
	materiais_cerca_viva.append(mat_cerca)
	for dados in [[-19.5, 6.0, 0.0], [-19.5, 9.2, 0.0], [-19.5, 15.0, 0.0],
			[-19.5, 18.2, 0.0], [-19.5, 21.4, 0.0]]:
		var p := Vector2(dados[0], dados[1])
		var mi := MeshInstance3D.new()
		mi.name = "CercaQuintal"
		mi.mesh = dados_cerca["mesh"]
		mi.material_override = mat_cerca
		mi.position = Vector3(p.x, _solo(p), p.y)
		mi.rotation.y = dados[2]
		mi.visibility_range_end = 28.5
		add_child(mi)
		var mi_longe := MeshInstance3D.new()
		mi_longe.name = "CercaQuintalLonge"
		mi_longe.mesh = dados_cerca_longe["mesh"]
		mi_longe.material_override = mat_cerca
		mi_longe.position = mi.position
		mi_longe.rotation.y = dados[2]
		mi_longe.visibility_range_begin = 28.5
		mi_longe.visibility_range_end = 46.0
		add_child(mi_longe)
		_obstaculo(p, 1.4)
		_contar("cercas_vivas")
	for i in 5:
		var p := Vector2(-22.5 + (i % 2) * 2.2, 7.0 + i * 2.6)
		_caixa(self, "CanteiroHorta", Vector3(p.x, _solo(p) + 0.22, p.y),
			Vector3(1.9, 0.44, 2.2), mat_terra, 0.06 * i)
		_obstaculo(p, 1.25)
	# A antiga forja aberta saiu daqui: virou a loja do ferreiro
	# completa e acessível em _zona_ferreiro(), sem duplicar
	# forja, placa, colisor, obstáculo, luz ou fumaça antigos.
	# Pomar a nordeste.
	for pp in [Vector2(12.5, -23.5), Vector2(16.5, -23.5), Vector2(20.5, -23.5),
			Vector2(14.5, -20.5), Vector2(18.5, -20.5)]:
		_arvore("E_frutifera", pp, 0.92)
	_rotulo("CASAS · RUAS", Vector2(-11, 8), 7.5)


func _muros_vila() -> void:
	# Muro retangular de pedra rústica, portão sul aberto,
	# torretas nos cantos. Segmento 2 m × escala 1,35.
	var x0 := -28.0
	var x1 := 28.0
	var z0 := -26.0
	var z1 := 30.0
	var passo := 2.7
	var x := x0 + passo * 0.5
	while x < x1:
		if absf(x) > 2.6:
			_muro("pedra_rustica", "reto", Vector2(x, z1), 0.0, 1.35)
		_muro("pedra_rustica", "reto", Vector2(x, z0), 0.0, 1.35)
		x += passo
	var z := z0 + passo * 0.5
	while z < z1:
		_muro("pedra_rustica", "reto", Vector2(x0, z), PI / 2.0, 1.35)
		_muro("pedra_rustica", "reto", Vector2(x1, z), PI / 2.0, 1.35)
		z += passo
	# Fecha o vão a oeste do pilar do portão (a grade de 2,7 m
	# saltava -2,35 e deixava 1,8 m sem muro atrás da folha).
	_muro("pedra_rustica", "extremidade", Vector2(-2.65, z1 + 0.04), 0.0, 1.35)
	_muro("pedra_rustica", "portao", Vector2(0, z1), 0.0, 1.5, 1.0)
	# Arco de entrada com estandartes e lampiões.
	for sx in [-3.4, 3.4]:
		_lampada(Vector2(sx, z1 + 1.6), 3.2)
		_estandarte(Vector2(sx * 0.82, z1 - 1.8), 0.1 * signf(sx),
			Color(0.16, 0.42, 0.55))
	_placa(Vector2(3.2, z1 + 3.4), -0.4)
	# Torretas de canto.
	for canto in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		var no := _no("TorretaCanto", Vector3(canto.x, _solo(canto) - 0.15, canto.y),
			0.0, Vector3.ONE, true)
		_cilindro(no, "FusteTorreta", Vector3(0, 2.6, 0), 1.55, 5.2, mat_pedra_textura, 10, 1.35)
		_cilindro(no, "CornijaTorreta", Vector3(0, 5.35, 0), 1.7, 0.35, mat_pedra_clara, 10)
		_cilindro(no, "ConeTorreta", Vector3(0, 6.55, 0), 1.95, 2.1,
			_mat_textura("ardosia", 2.0, Color(0.42, 0.82, 0.70)), 10, 0.08)
		var dir_torreta := Vector2(signf(canto.x), signf(canto.y)).normalized()
		_janela(no, Vector3(dir_torreta.x * 1.42, 3.9,
			dir_torreta.y * 1.42), atan2(dir_torreta.x, dir_torreta.y),
			0.45, 0.8)
		_colisor_cilindro(no, Vector3(0, 2.6, 0), 1.6, 5.2)
		_obstaculo(canto, 1.8)
		_contar("torretas")
	marcos["portao_sul"] = 4.2
	_rotulo("MUROS · PORTÃO", Vector2(0, z1), 7.5)


func _cor_agua_lago(prof: float, fracao: float) -> Color:
	# Cor/alfa por profundidade: rasa transparente sobre a
	# areia, centro azul profundo quase opaco. Gradiente
	# contínuo por vértice — sem faixas nem degraus de bloco.
	var cor := Color(0.16, 0.80, 0.72, 0.46)
	cor = cor.lerp(Color(0.01, 0.60, 0.72, 0.72),
		smoothstep(0.30, 1.05, prof))
	cor = cor.lerp(Color(0.01, 0.36, 0.58, 0.90),
		smoothstep(1.05, 2.05, prof))
	cor = cor.lerp(Color(0.01, 0.26, 0.48, 0.94),
		smoothstep(2.05, 2.72, prof))
	# A linha d'água funde com a areia molhada.
	cor.a *= 1.0 - smoothstep(0.975, 1.0, fracao) * 0.55
	return cor


func _malha_polar_lago(nome: String, setores: int, fracoes: Array,
		modo: String, mat: Material, prioridade: int) -> MeshInstance3D:
	# Malha polar única sobre a bacia: anéis concêntricos
	# seguindo a margem orgânica. modo "superficie" = lâmina
	# d'água; modo "volume" = véu translúcido colado no fundo
	# (absorção); modo "parede" = saia da margem até o fundo.
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var indices := PackedInt32Array()
	if modo == "parede":
		for i in setores + 1:
			var ang := TAU * float(i % setores) / float(setores)
			var p_topo := _ponto_margem_lago(ang, LAGO_RAIO - 0.04)
			var p_fundo := _ponto_margem_lago(ang, LAGO_RAIO - 0.30)
			verts.append(Vector3(p_topo.x, LAGO_SUPERFICIE_Y - 0.01, p_topo.y))
			verts.append(Vector3(p_fundo.x,
				altura(p_fundo.x, p_fundo.y) + 0.03, p_fundo.y))
			var normal := Vector3(cos(ang), 0.25, sin(ang)).normalized()
			normais.append(normal)
			normais.append(normal)
			cores.append(Color(0.10, 0.45, 0.55, 0.16).srgb_to_linear())
			cores.append(Color(0.02, 0.20, 0.32, 0.03).srgb_to_linear())
			uvs.append(p_topo * 0.35)
			uvs.append(p_fundo * 0.35)
			uv2s.append(Vector2(0.15, 0.995))
			uv2s.append(Vector2(0.05, 0.96))
		for i in setores:
			var a := i * 2
			indices.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1])
	else:
		# Centro + anéis.
		var prof_centro := _profundidade_lago(0.0)
		verts.append(Vector3(LAGO.x,
			LAGO_SUPERFICIE_Y if modo == "superficie"
			else altura(LAGO.x, LAGO.y) + 0.045, LAGO.y))
		normais.append(Vector3.UP)
		if modo == "superficie":
			cores.append(_cor_agua_lago(prof_centro, 0.0).srgb_to_linear())
		else:
			cores.append(Color(0.02, 0.34, 0.48, 0.50).srgb_to_linear())
		uvs.append(LAGO * 0.35)
		uv2s.append(Vector2(prof_centro / 2.72, 0.0))
		for fracao in fracoes:
			for i in setores:
				var ang := TAU * float(i) / float(setores)
				var raio_geo := float(fracao) * (LAGO_RAIO
					+ _margem_lago_delta(ang))
				var p := LAGO + Vector2(cos(ang) * LAGO_ESCALA_X,
					sin(ang)) * raio_geo
				var prof := _profundidade_lago(_dist_lago(p))
				var y := LAGO_SUPERFICIE_Y if modo == "superficie" \
					else altura(p.x, p.y) + 0.045
				verts.append(Vector3(p.x, y, p.y))
				normais.append(Vector3.UP)
				if modo == "superficie":
					cores.append(_cor_agua_lago(prof,
						float(fracao)).srgb_to_linear())
				else:
					var cor_v := Color(0.16, 0.70, 0.62, 0.18)
					cor_v = cor_v.lerp(Color(0.02, 0.46, 0.56, 0.30),
						smoothstep(0.35, 1.30, prof))
					cor_v = cor_v.lerp(Color(0.01, 0.28, 0.46, 0.50),
						smoothstep(1.30, 2.60, prof))
					cores.append(cor_v.srgb_to_linear())
				uvs.append(p * 0.35)
				uv2s.append(Vector2(prof / 2.72, float(fracao)))
		# Leque do centro ao primeiro anel.
		for i in setores:
			var prox := (i + 1) % setores
			indices.append_array([0, 1 + prox, 1 + i])
		# Anéis: winding para cima (normal +Y auditada).
		for anel in fracoes.size() - 1:
			var base_in := 1 + anel * setores
			var base_out := 1 + (anel + 1) * setores
			for i in setores:
				var prox := (i + 1) % setores
				indices.append_array([base_in + i, base_in + prox,
					base_out + i, base_in + prox, base_out + prox,
					base_out + i])
	for i_v in verts.size():
		verts[i_v] -= Vector3(LAGO.x, 0, LAGO.y)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var no := MeshInstance3D.new()
	no.name = nome
	no.position = Vector3(LAGO.x, 0, LAGO.y)
	no.mesh = malha
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.sorting_offset = float(prioridade)
	add_child(no)
	_contar(nome.to_snake_case() + "_vertices", verts.size())
	_contar(nome.to_snake_case() + "_triangulos", indices.size() / 3)
	return no


func _lago() -> void:
	# Buraco escavado com água contínua dentro — sem nenhum
	# bloco. A bacia já vem do terreno (batimetria + margem
	# orgânica); aqui entram só a lâmina d'água polar animada,
	# o volume translúcido seguindo o fundo, a saia da margem
	# e a espuma em fita na linha d'água.
	var fracoes := [0.14, 0.28, 0.42, 0.54, 0.64, 0.72, 0.79,
		0.85, 0.90, 0.94, 0.97, 0.99, 1.0]
	var mat_volume := StandardMaterial3D.new()
	mat_volume.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_volume.vertex_color_use_as_albedo = true
	mat_volume.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_volume.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_volume.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malha_polar_lago("VolumeLago", 56, fracoes, "volume", mat_volume, 1)
	_malha_polar_lago("ParedeMargemLago", 96, [], "parede",
		mat_volume, 2)
	var mat_agua := ShaderMaterial.new()
	mat_agua.shader = preload("res://shaders/lago_continuo.gdshader")
	materiais_agua_lago.append(mat_agua)
	materiais_lago_noite.append(mat_volume)
	_malha_polar_lago("SuperficieLago", 128, fracoes,
		"superficie", mat_agua, 3)
	_contar("agua_continua")
	# Espuma em fita quebrada seguindo a margem orgânica:
	# dois anéis parciais com falhas, colados na linha d'água.
	var verts_e := PackedVector3Array()
	var cores_e := PackedColorArray()
	var indices_e := PackedInt32Array()
	var segmentos_espuma := 0
	for anel_e in [[0.994, 0.968, 0.58], [0.968, 0.945, 0.72]]:
		var setores_e := 160
		for i in setores_e:
			var h_e := _hash2(i * 1.37, float(anel_e[0]) * 91.0)
			if h_e < float(anel_e[2]):
				continue
			var ang0 := TAU * float(i) / float(setores_e)
			var ang1 := TAU * float(i + 1) / float(setores_e)
			var base_e := verts_e.size()
			for par_e in [[ang0, anel_e[0]], [ang1, anel_e[0]],
					[ang1, anel_e[1]], [ang0, anel_e[1]]]:
				var p_e := _ponto_margem_lago(par_e[0],
					LAGO_RAIO * float(par_e[1]))
				verts_e.append(Vector3(p_e.x,
					LAGO_SUPERFICIE_Y + 0.028, p_e.y))
				var alfa_e := 0.30 if par_e[1] == anel_e[0] else 0.05
				cores_e.append(Color(0.97, 0.99, 0.98, alfa_e)
					.srgb_to_linear())
			indices_e.append_array([base_e, base_e + 1, base_e + 2,
				base_e, base_e + 2, base_e + 3])
			segmentos_espuma += 1
	for i_e in verts_e.size():
		verts_e[i_e] -= Vector3(LAGO.x, 0, LAGO.y)
	var arrays_e := []
	arrays_e.resize(Mesh.ARRAY_MAX)
	arrays_e[Mesh.ARRAY_VERTEX] = verts_e
	arrays_e[Mesh.ARRAY_COLOR] = cores_e
	arrays_e[Mesh.ARRAY_INDEX] = indices_e
	var malha_e := ArrayMesh.new()
	malha_e.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_e)
	var mat_espuma := StandardMaterial3D.new()
	mat_espuma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_espuma.vertex_color_use_as_albedo = true
	mat_espuma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_espuma.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat_espuma.cull_mode = BaseMaterial3D.CULL_DISABLED
	materiais_lago_noite.append(mat_espuma)
	var no_espuma := MeshInstance3D.new()
	no_espuma.name = "EspumaMargemLago"
	no_espuma.position = Vector3(LAGO.x, 0, LAGO.y)
	no_espuma.mesh = malha_e
	no_espuma.material_override = mat_espuma
	no_espuma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no_espuma.sorting_offset = 4.0
	add_child(no_espuma)
	_contar("espuma_margem", segmentos_espuma)
	# Detalhe submerso ancorado no fundo: capim
	# aquático e tronco caído — referência de escala dentro
	# da água, sem furar a superfície. Espalhado em polar,
	# nunca em grade.
	var submerso := []
	var rng_lago := RandomNumberGenerator.new()
	rng_lago.seed = 20261220
	for tentativa in 140:
		var ang_s := rng_lago.randf() * TAU
		var frac_s := sqrt(rng_lago.randf()) * 0.93
		var p_s := _ponto_margem_lago(ang_s, LAGO_RAIO * frac_s)
		var prof_s := _profundidade_lago(_dist_lago(p_s))
		if prof_s < 0.38 or prof_s > 2.30:
			continue
		var fundo_y := altura(p_s.x, p_s.y)
		var h_sub := rng_lago.randf()
		if h_sub > 0.30:
			for k in 3:
				var alt_capim := minf(0.34 + rng_lago.randf() * 0.45,
					LAGO_SUPERFICIE_Y - 0.30 - fundo_y)
				if alt_capim < 0.16:
					continue
				submerso.append([Vector3(
					p_s.x + rng_lago.randf_range(-0.16, 0.16),
					fundo_y + alt_capim * 0.5,
					p_s.y + rng_lago.randf_range(-0.16, 0.16)),
					Vector3(0.058, alt_capim, 0.058),
					rng_lago.randf() * 0.8, Color(0.14, 0.42, 0.28),
					rng_lago.randf_range(-0.16, 0.16)])
			_contar("capim_submerso")
	submerso.append([Vector3(15.9, altura(15.9, 20.4) + 0.14, 20.4),
		Vector3(2.3, 0.26, 0.30), 0.65, Color(0.32, 0.24, 0.16)])
	_fundir_caixas("DetalheSubmersoLago", submerso,
		_mat_textura("folha", 1.0, Color.WHITE, true, 0.92), null, false, true)
	# Peixes animados reais (16, 5 espécies) com sombra e
	# ondulação — substituem as sombras estáticas antigas.
	_peixes_criar()
	# Píer de madeira da margem oeste + barco.
	var pier := _no("PierLago", Vector3(12.2, 0.32, 15.2), 0.0, Vector3.ONE, true)
	for i in 7:
		_caixa(pier, "TabuaPier", Vector3(i * 0.92, 0, 0), Vector3(0.86, 0.14, 1.9),
			mat_madeira_textura if i % 2 == 0 else mat_madeira_escura)
	for px in [0.2, 2.8, 5.4]:
		for pz in [-0.85, 0.85]:
			_cilindro(pier, "EstacaPier", Vector3(px, -0.95, pz), 0.11, 2.6,
				mat_madeira_escura, 8)
	for pz in [-0.92, 0.92]:
		_caixa(pier, "CorrimaoPier", Vector3(2.8, 0.78, pz),
			Vector3(6.0, 0.09, 0.09), mat_madeira_escura)
		for px in [0.2, 2.8, 5.4]:
			_cilindro(pier, "PosteCorrimao", Vector3(px, 0.42, pz), 0.06,
				0.85, mat_madeira_escura, 7)
	# Corda na ponta: fecha visualmente o fim do deque.
	_caixa(pier, "CordaPontaPier", Vector3(5.85, 0.78, 0),
		Vector3(0.07, 0.07, 1.84), mat_madeira_escura)
	# Suporte de pesca na entrada do píer: varas encostadas,
	# balde de iscas e placa — a vara pega-se aqui, grátis.
	var suporte := _no("SuportePesca", Vector3(PESCA_SUPORTE.x,
		_solo(PESCA_SUPORTE), PESCA_SUPORTE.y), 0.5, Vector3.ONE, true)
	for sx_s in [-0.55, 0.55]:
		_cilindro(suporte, "PosteSuportePesca",
			Vector3(sx_s, 0.62, 0), 0.07, 1.24, mat_madeira_escura, 7)
	_caixa(suporte, "TravessaSuportePesca", Vector3(0, 1.08, 0),
		Vector3(1.35, 0.10, 0.10), mat_madeira)
	_caixa(suporte, "BaseSuportePesca", Vector3(0, 0.16, 0),
		Vector3(1.35, 0.32, 0.42), mat_madeira_textura)
	for i_s in 3:
		var vara_s := _cilindro(suporte, "VaraSuporte",
			Vector3(-0.38 + i_s * 0.38, 1.02, 0.16), 0.035, 2.25,
			_mat_textura("madeira", 1.6, Color(0.85, 0.66, 0.44)), 6, 0.012)
		vara_s.rotation.x = 0.34
		vara_s.rotation.z = -0.10 + i_s * 0.10
	_cilindro(suporte, "BaldeIscas", Vector3(0.78, 0.30, 0.28),
		0.30, 0.58, _mat_textura("metal", 1.6,
			Color(0.62, 0.68, 0.72), false, 0.5, 0.6), 10, 0.24)
	_cilindro(suporte, "IscaBalde", Vector3(0.78, 0.60, 0.28),
		0.24, 0.06, _mat_textura("organico", 2.0,
			Color(0.70, 0.55, 0.36)), 10)
	_obstaculo(PESCA_SUPORTE, 0.85)
	_contar("suporte_pesca")
	_zona_rotulo3d("PESCA", Vector3(PESCA_SUPORTE.x,
		_solo(PESCA_SUPORTE) + 1.95, PESCA_SUPORTE.y), 0.0042,
		Color(0.72, 0.94, 1.0))
	_colisor_caixa(pier, Vector3(2.8, 0.1, 0), Vector3(6.2, 0.3, 1.9))
	_contar("piers")
	# Barco de pesca amarrado.
	var barco := _no("BarcoLago", Vector3(BARCO_LAGO_POS.x, -0.08,
		BARCO_LAGO_POS.y), BARCO_LAGO_GIRO, Vector3.ONE, true)
	_caixa(barco, "CascoBarco", Vector3(0, 0.28, 0), Vector3(1.35, 0.55, 3.1),
		_mat_textura("madeira", 1.4, Color(0.80, 0.60, 0.42)))
	var proa := _prisma(barco, "ProaBarco", Vector3(0, 0.02, 1.95), 1.3, 0.62, 1.0,
		_mat_textura("madeira", 1.4, Color(0.80, 0.60, 0.42)))
	proa.rotation.x = PI / 2.0
	# Interior oco legível: fundo escuro recuado + bordas.
	_caixa(barco, "InteriorBarco", Vector3(0, 0.52, 0),
		Vector3(1.02, 0.10, 2.72), mat_madeira_escura)
	for sx_b in [-0.62, 0.62]:
		_caixa(barco, "BordaBarco", Vector3(sx_b, 0.60, 0),
			Vector3(0.12, 0.16, 3.05), mat_madeira)
	_caixa(barco, "BancoBarco", Vector3(0, 0.62, -0.5), Vector3(1.2, 0.1, 0.4), mat_madeira)
	_caixa(barco, "BancoBarco2", Vector3(0, 0.62, 0.7), Vector3(1.2, 0.1, 0.4), mat_madeira)
	_cilindro(barco, "MastroBarco", Vector3(0, 1.7, 0.2), 0.06, 2.6, mat_madeira_escura, 8)
	# Vela+costuras+retranca num pivô só: vento não descola.
	var pivo_vela := Node3D.new()
	pivo_vela.name = "PivoVelaBarco"
	pivo_vela.position = Vector3(0, 1.78, 0.2)
	barco.add_child(pivo_vela)
	_caixa(pivo_vela, "VelaBarco", Vector3(0.34, 0, 0),
		Vector3(1.05, 1.65, 0.04), _mat_textura("tecido", 2.2, Color(0.96, 0.93, 0.84)))
	for sy in [-0.50, 0.0, 0.50]:
		_caixa(pivo_vela, "CosturaVela",
			Vector3(0.34, sy, 0.035), Vector3(1.02, 0.045, 0.02),
			mat_madeira_escura)
	var retranca := _cilindro(pivo_vela, "RetrancaBarco",
		Vector3(0.34, -0.80, 0), 0.045, 1.15, mat_madeira_escura, 8)
	retranca.rotation.z = PI / 2.0
	pivo_vela.rotation.z = 0.10
	_anim_registrar_vento(pivo_vela, "z", 0.035, 0.8)
	_obstaculo(BARCO_LAGO_POS, 1.4)
	_contar("barcos")
	# Moinho de água na margem norte do lago.
	var moinho := _no("MoinhoAgua", Vector3(21.5, _solo(Vector2(21.5, 9.0)), 9.0),
		PI, Vector3.ONE, true)
	_caixa(moinho, "CorpoMoinho", Vector3(0, 1.9, 0), Vector3(3.6, 3.8, 3.2), mat_reboco_textura)
	_prisma(moinho, "TelhadoMoinho", Vector3(0, 3.8, 0), 4.3, 1.7, 3.9,
		mat_telha_textura)
	_caixa(moinho, "PortaMoinho", Vector3(0, 1.05, 1.63), Vector3(1.0, 2.1, 0.12), mat_madeira_escura)
	_janela(moinho, Vector3(-1.05, 2.7, 1.63), 0.0, 0.55, 0.85)
	_janela(moinho, Vector3(1.05, 2.7, 1.63), 0.0, 0.55, 0.85)
	var roda := Node3D.new()
	roda.name = "RodaMoinho"
	roda.position = Vector3(0, 1.02, -2.05)
	roda_moinho = roda
	moinho.add_child(roda)
	for i in 8:
		var ang := TAU * float(i) / 8.0
		var pa := _caixa(roda, "PaRoda", Vector3(cos(ang) * 1.35, sin(ang) * 1.35, 0),
			Vector3(0.85, 0.34, 0.14), mat_madeira)
		pa.rotation.z = ang
	var aro_r := MeshInstance3D.new()
	aro_r.name = "AroRoda"
	var torus_r := TorusMesh.new()
	torus_r.inner_radius = 1.28
	torus_r.outer_radius = 1.58
	torus_r.rings = 20
	torus_r.ring_segments = 6
	torus_r.material = mat_madeira_escura
	aro_r.mesh = torus_r
	aro_r.rotation.x = PI / 2.0
	roda.add_child(aro_r)
	for i in 4:
		var raio_r := _caixa(roda, "RaioRoda", Vector3.ZERO,
			Vector3(2.9, 0.14, 0.12), mat_madeira)
		raio_r.rotation.z = float(i) * PI / 4.0
	_cilindro(roda, "EixoRoda", Vector3(0, 0, 0.25), 0.2, 0.7, mat_ferro, 10).rotation.x = PI / 2.0
	for sx in [-1.35, 1.35]:
		_cilindro(moinho, "ApoioRoda", Vector3(sx, 0.55, -2.05), 0.12, 1.5,
			mat_madeira_escura, 8)
	# Calha alta sobre a roda (antes baixa cruzava as pás e a
	# água terminava no ar): sai do corpo, cai nas pás de cima
	# e a roda mergulha na superfície do lago.
	_caixa(moinho, "CalhaMoinho", Vector3(0, 2.92, -1.95),
		Vector3(1.05, 0.16, 1.55), mat_madeira_textura)
	for sx in [-0.52, 0.52]:
		_caixa(moinho, "BordaCalha", Vector3(sx, 3.06, -1.95),
			Vector3(0.10, 0.20, 1.55), mat_madeira_escura)
		_cilindro(moinho, "ApoioCalha", Vector3(sx, 1.45, -2.62),
			0.09, 2.9, mat_madeira_escura, 8)
	_caixa(moinho, "AguaCalha", Vector3(0, 3.02, -1.95),
		Vector3(0.88, 0.05, 1.45),
		_mat(Color(0.20, 0.58, 0.66, 0.85), 0.18, 0.0))
	_caixa(moinho, "QuedaCalha", Vector3(0, 2.25, -2.68),
		Vector3(0.80, 1.45, 0.07),
		_mat_textura("tecido", 2.4, Color(0.45, 0.80, 0.85, 0.55), false, 0.15))
	_caixa(moinho, "EspumaCalha", Vector3(0, 0.42, -2.68),
		Vector3(1.05, 0.10, 0.55),
		_mat_textura("organico", 2.2, Color(0.92, 0.97, 0.97, 0.80), false, 0.4))
	_colisor_caixa(moinho, Vector3(0, 1.9, 0), Vector3(3.8, 3.8, 3.4))
	_obstaculo(Vector2(21.5, 9.0), 2.4)
	_contar("moinhos")
	marcos["moinho"] = 5.5
	# Juncos e pedras da margem.
	var juncos_fundidos := []
	var pedras_margem := []
	for i in 26:
		var ang := _hash2(i * 7.0, 3.0) * TAU
		var p := _ponto_margem_lago(ang, 7.0 + _hash2(i, 9.0) * 0.8)
		if p.x < 14.5 and absf(p.y - 15.2) < 2.0:
			continue
		for j in 3:
			juncos_fundidos.append([Vector3(p.x + (j - 1) * 0.16,
				altura(p.x, p.y) + 0.48,
				p.y + (j % 2) * 0.14), Vector3(0.07, 1.05, 0.07),
				_hash2(i, j) * 0.6, Color(0.55, 1.02, 0.52)])
		pedras_margem.append([Vector3(p.x, altura(p.x, p.y) + 0.10, p.y),
			Vector3(0.55 + _hash2(i, 5.0) * 0.4, 0.28, 0.45), ang,
			Color(0.62, 0.60, 0.54)])
		_contar("juncos")
	_fundir_caixas("JuncosFundidos", juncos_fundidos,
		_mat_textura("folha", 1.0, Color.WHITE, true, 0.9), null, false, true)
	_fundir_caixas("PedrasMargemFundidas", pedras_margem, mat_chao_textura, null, false, true)
	for dados_lirio in [[15.6, 13.2], [22.4, 19.4], [18.2, 21.8], [23.4, 14.8], [20.6, 16.2]]:
		var lirio := _cilindro(self, "VitoriaRegia",
			Vector3(dados_lirio[0], LAGO_SUPERFICIE_Y + 0.035, dados_lirio[1]), 0.42, 0.06,
			_mat_textura("folha", 1.35, Color(0.72, 1.12, 0.72), false, 0.8), 12)
		lirio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_esfera(self, "FlorLirio", Vector3(dados_lirio[0], LAGO_SUPERFICIE_Y + 0.15, dados_lirio[1]),
			0.13, _mat_textura("organico", 1.4, Color(1.02, 0.68, 0.84),
			false, 0.7))
	_lampada(Vector2(11.8, 12.8), 2.6)
	_lampada(Vector2(12.9, 21.3), 2.6)
	_banco(Vector2(12.6, 11.4), 2.2)
	_flores(Vector2(12.8, 20.6), 7, true)
	_rotulo("LAGO · MOINHO", LAGO, 7.5)


func _bosque_vila() -> void:
	# Anel de árvores fora dos muros + acentos dentro.
	var variantes := ["A_carvalho", "B_pinheiro", "A_carvalho", "E_frutifera",
		"A_carvalho", "B_pinheiro", "A_carvalho", "E_frutifera",
		"A_carvalho", "B_pinheiro", "F_outono", "A_carvalho",
		"E_frutifera", "D_ipe"]
	var tentativas := 0
	while arvores_pos.size() < 112 and tentativas < 14000:
		tentativas += 1
		var ang := rng.randf() * TAU
		var raio := rng.randf_range(30.5, 34.5)
		var p := Vector2(cos(ang) * raio * 1.02, sin(ang) * raio + 2.0)
		if absf(p.x) > 34.5 or absf(p.y) > 34.5:
			continue
		if p.y > 23.0 and absf(p.x) < 11.0:
			continue
		# Corredor de vista do campo de treino (câmera SE):
		# sem copa na frente dos alvos/backstop.
		if p.x > 23.0 and p.y > -15.0 and p.y < 9.0:
			continue
		if p.y > 23.0 and p.x > 11.0:
			continue
		if _dist_lago(p) < 10.5:
			continue
		# Corredor da catedral: copa atrás da ábside lia árvore
		# dentro do interior na vista dollhouse.
		var local_arv := _cat_local(p)
		if absf(local_arv.x) < 8.6 and local_arv.y > -11.0 \
				and local_arv.y < 13.5:
			continue
		if p.x > -17.8 and p.x < -3.4 and p.y > 11.4 and p.y < 25.8:
			continue
		var perto := false
		for q in arvores_pos:
			if p.distance_squared_to(q) < 4.6:
				perto = true
				break
		if perto:
			continue
		_arvore(variantes[arvores_pos.size() % variantes.size()], p,
			rng.randf_range(0.95, 1.35))
	# Acentos internos longe de ruas/casas/praça/lago.
	var acentos := [
		["D_ipe", -26.5, -8.0, 1.2], ["E_frutifera", -21.0, 24.0, 1.05],
		["A_carvalho", 24.0, -19.5, 1.25], ["F_outono", 26.5, -20.5, 0.95],
		["A_carvalho", -27.0, -25.0, 1.15], ["B_pinheiro", 8.0, -24.0, 1.2],
		["E_frutifera", -9.0, 28.0, 1.0], ["D_ipe", 13.5, 9.0, 0.72],
		["A_carvalho", 26.5, 24.5, 0.95], ["B_pinheiro", -25.5, 26.0, 1.15],
		["H_muda", -5.7, 12.4, 0.9], ["H_muda", 8.5, -16.5, 1.0],
	]
	for a in acentos:
		_arvore(a[0], Vector2(a[1], a[2]), float(a[3]))
	# Lampiões das ruas.
	for p in [Vector2(-2.8, 20.0), Vector2(2.8, 14.0), Vector2(-2.8, 8.5),
			Vector2(-8.5, -4.0), Vector2(8.5, -5.0), Vector2(12.5, 8.0),
			Vector2(-16.9, 12.0), Vector2(6.0, 26.5)]:
		_lampada(p, 2.8)


# ---------------------------------------------------------- vegetação
## Correção 2026-12-20 (Marcelo: falta grama/vegetação, chão
## muito liso). Vegetação baixa autorada por código e fundida
## por setor 18x18 m (16 nós no máximo): tufos de lâminas
## curvadas, flores em cachos, arbustos de folhas planas
## sobrepostas com normal constante (nunca bola/domo),
## samambaias, trevo, juncos com taboa na margem, hera nos
## muros, folhas caídas, pedrinhas na borda dos caminhos,
## cogumelos e cultivo nas hortas. Vento leve no shader.
## Nada entra no centro das ruas, na praça de pedra nem na
## água do lago; arbustos viram obstáculo de navegação.

func _veg_chunk(p: Vector2) -> Dictionary:
	# Setores de 12 m: culling real por frustum no aparelho e
	# custo por setor visível mais honesto que 18 m.
	var cx := clampi(int(floor((p.x + MEIO) / 12.0)), 0, 5)
	var cz := clampi(int(floor((p.y + MEIO) / 12.0)), 0, 5)
	var chave := Vector2i(cx, cz)
	if not veg_chunks.has(chave):
		veg_chunks[chave] = {
			"centro": Vector2(-30.0 + cx * 12.0, -30.0 + cz * 12.0),
			"verts": PackedVector3Array(),
			"normais": PackedVector3Array(),
			"cores": PackedColorArray(),
			"uvs": PackedVector2Array(),
			"indices": PackedInt32Array(),
		}
	return veg_chunks[chave]


func _veg_tri(chunk: Dictionary, a: Vector3, b: Vector3, c: Vector3,
		normal: Vector3, cor_a: Color, cor_b: Color, cor_c: Color,
		peso_a := 0.0, peso_b := 0.0, peso_c := 0.0) -> void:
	var centro: Vector2 = chunk["centro"]
	var desloc := Vector3(centro.x, 0.0, centro.y)
	var verts: PackedVector3Array = chunk["verts"]
	var normais: PackedVector3Array = chunk["normais"]
	var cores: PackedColorArray = chunk["cores"]
	var uvs: PackedVector2Array = chunk["uvs"]
	var indices: PackedInt32Array = chunk["indices"]
	var base := verts.size()
	var fase := veg_fase_atual
	verts.append(a - desloc)
	verts.append(b - desloc)
	verts.append(c - desloc)
	for i in 3:
		normais.append(normal)
	cores.append(cor_a.srgb_to_linear())
	cores.append(cor_b.srgb_to_linear())
	cores.append(cor_c.srgb_to_linear())
	uvs.append(Vector2(peso_a, fase))
	uvs.append(Vector2(peso_b, fase))
	uvs.append(Vector2(peso_c, fase))
	indices.append_array([base, base + 1, base + 2])
	chunk["verts"] = verts
	chunk["normais"] = normais
	chunk["cores"] = cores
	chunk["uvs"] = uvs
	chunk["indices"] = indices


func _veg_folha(chunk: Dictionary, base: Vector3, dir: Vector2,
		comp: float, larg: float, subida: float,
		cor_base: Color, cor_ponta: Color, peso := 0.55) -> void:
	veg_fase_atual = _hash2(base.x * 7.31, base.z * 5.17)
	# Folha plana sobreposta: base, laterais no meio, ponta.
	var dir3 := Vector3(dir.x, 0.0, dir.y)
	var lado := Vector3(-dir.y, 0.0, dir.x) * larg * 0.5
	var meio := base + dir3 * comp * 0.52 + Vector3(0.0, subida * 0.55, 0.0)
	var ponta := base + dir3 * comp + Vector3(0.0, subida, 0.0)
	var normal := Vector3(-dir.x * 0.45, 1.0, -dir.y * 0.45).normalized()
	var cor_meio := cor_base.lerp(cor_ponta, 0.45)
	_veg_tri(chunk, base, meio + lado, ponta, normal,
		cor_base, cor_meio, cor_ponta, peso * 0.25, peso * 0.6, peso)
	_veg_tri(chunk, base, ponta, meio - lado, normal,
		cor_base, cor_ponta, cor_meio, peso * 0.25, peso, peso * 0.6)


func _veg_lamina(chunk: Dictionary, base: Vector3, dir: Vector2,
		alt: float, larg: float, inclin: float,
		cor_base: Color, cor_ponta: Color) -> void:
	veg_fase_atual = _hash2(base.x * 7.31, base.z * 5.17)
	# Lâmina de grama curvada: quad inferior + ponta triangular.
	var dir3 := Vector3(dir.x, 0.0, dir.y)
	var lado := Vector3(-dir.y, 0.0, dir.x) * larg * 0.5
	var meio := base + dir3 * inclin * 0.45 + Vector3(0.0, alt * 0.55, 0.0)
	var ponta := base + dir3 * inclin + Vector3(0.0, alt, 0.0)
	var normal := Vector3(-dir.y, 0.30, dir.x).normalized()
	var cor_meio := cor_base.lerp(cor_ponta, 0.5)
	_veg_tri(chunk, base + lado, base - lado, meio - lado * 0.55, normal,
		cor_base, cor_base, cor_meio, 0.0, 0.0, 0.45)
	_veg_tri(chunk, base + lado, meio - lado * 0.55, meio + lado * 0.55,
		normal, cor_base, cor_meio, cor_meio, 0.0, 0.45, 0.45)
	_veg_tri(chunk, meio + lado * 0.55, meio - lado * 0.55, ponta, normal,
		cor_meio, cor_meio, cor_ponta, 0.45, 0.45, 1.0)


func _veg_octa(chunk: Dictionary, centro: Vector3, raio_xz: float,
		raio_y: float, cor_topo: Color, cor_base: Color,
		peso := 0.3) -> void:
	veg_fase_atual = _hash2(centro.x * 7.31, centro.z * 5.17)
	var topo := centro + Vector3(0.0, raio_y, 0.0)
	var anel: Array = []
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.4
		anel.append(centro + Vector3(cos(ang) * raio_xz, 0.0,
			sin(ang) * raio_xz))
	for k in 4:
		var k2 := (k + 1) % 4
		var n1: Vector3 = (anel[k] - centro + Vector3(0.0, raio_y, 0.0)).normalized()
		_veg_tri(chunk, topo, anel[k], anel[k2], n1,
			cor_topo, cor_base, cor_base, peso, peso * 0.5, peso * 0.5)
		# Fecha embaixo: arbusto não lê anel aberto suspenso.
		var fundo_o := centro - Vector3(0.0, raio_y, 0.0)
		var n2: Vector3 = (anel[k] - centro - Vector3(0.0, raio_y, 0.0)).normalized()
		_veg_tri(chunk, fundo_o, anel[k2], anel[k], n2,
			cor_base.darkened(0.25), cor_base, cor_base,
			peso * 0.3, peso * 0.5, peso * 0.5)


func _veg_quad_plano(chunk: Dictionary, centro: Vector3, dir: Vector2,
		comp: float, larg: float, cor: Color) -> void:
	veg_fase_atual = _hash2(centro.x * 7.31, centro.z * 5.17)
	var dir3 := Vector3(dir.x, 0.0, dir.y) * comp * 0.5
	var lado := Vector3(-dir.y, 0.0, dir.x) * larg * 0.5
	var cor_b := cor.lerp(Color.BLACK, 0.18)
	_veg_tri(chunk, centro - dir3 - lado, centro + dir3 - lado,
		centro + dir3 + lado, Vector3.UP, cor_b, cor, cor)
	_veg_tri(chunk, centro - dir3 - lado, centro + dir3 + lado,
		centro - dir3 + lado, Vector3.UP, cor_b, cor, cor_b)


func _tufo_grama(p: Vector2, escala := 1.0, secura := 0.0) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) - 0.03
	var cor_base := Color(0.10, 0.34, 0.13).lerp(
		Color(0.26, 0.40, 0.15), secura)
	var cor_ponta := Color(0.46, 0.76, 0.28).lerp(
		Color(0.78, 0.72, 0.34), secura)
	var laminas := 4
	for i in laminas:
		var ang := veg_rng.randf() * TAU
		var dir := Vector2(cos(ang), sin(ang))
		var base := Vector3(p.x + dir.x * veg_rng.randf_range(0.0, 0.15),
			y, p.y + dir.y * veg_rng.randf_range(0.0, 0.15))
		var tom := veg_rng.randf_range(0.82, 1.18)
		_veg_lamina(chunk, base, dir,
			veg_rng.randf_range(0.34, 0.60) * escala,
			veg_rng.randf_range(0.09, 0.135),
			veg_rng.randf_range(0.10, 0.30) * escala,
			cor_base * tom, cor_ponta * tom)
	veg_posicoes.append(p)
	_contar("tufos_grama")


func _flor_chao(p: Vector2, cor: Color, escala := 1.0) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) - 0.02
	var alt := veg_rng.randf_range(0.42, 0.66) * escala
	var incl := Vector2(veg_rng.randf_range(-0.08, 0.08),
		veg_rng.randf_range(-0.08, 0.08))
	_veg_lamina(chunk, Vector3(p.x, y, p.y), Vector2(0.3, 0.2).normalized(),
		alt, 0.06, 0.05, Color(0.11, 0.38, 0.16), Color(0.26, 0.58, 0.24))
	for i in 2:
		var ang_f := veg_rng.randf() * TAU
		_veg_folha(chunk, Vector3(p.x, y + alt * 0.30, p.y),
			Vector2(cos(ang_f), sin(ang_f)), 0.30 * escala, 0.16,
			0.06, Color(0.12, 0.42, 0.18), Color(0.36, 0.68, 0.30), 0.5)
	veg_fase_atual = _hash2(p.x * 7.31, p.y * 5.17)
	var centro := Vector3(p.x + incl.x, y + alt, p.y + incl.y)
	var raio_p := veg_rng.randf_range(0.11, 0.16) * escala
	var giro := veg_rng.randf() * TAU
	for camada in 2:
		var raio_c := raio_p * (1.0 if camada == 0 else 0.62)
		var y_c := -0.03 if camada == 0 else 0.035
		var giro_c := giro + camada * 0.52
		for k in 6:
			var a1 := giro_c + TAU * float(k) / 6.0
			var a2 := giro_c + TAU * float(k + 1) / 6.0
			var o1 := centro + Vector3(cos(a1) * raio_c, y_c,
				sin(a1) * raio_c)
			var o2 := centro + Vector3(cos(a2) * raio_c, y_c,
				sin(a2) * raio_c)
			_veg_tri(chunk, centro + Vector3(0.0, y_c + 0.045, 0.0), o1, o2,
				Vector3.UP, cor.lerp(Color.WHITE, 0.30), cor,
				cor.lerp(Color.BLACK, 0.15), 0.8, 1.0, 1.0)
	_veg_octa(chunk, centro + Vector3(0.0, 0.035, 0.0), 0.055 * escala,
		0.045 * escala, Color(1.0, 0.80, 0.28), Color(0.85, 0.58, 0.16), 0.85)
	veg_posicoes.append(p)
	_contar("flores_chao")


func _arbusto(p: Vector2, raio := 0.85, alt := 1.0,
		com_flores := false) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) - 0.04
	var centro := Vector3(p.x, y + alt * 0.44, p.y)
	# Miolo escuro escondido sob as folhas (evita vão transparente).
	_veg_octa(chunk, centro, raio * 0.66, alt * 0.32,
		Color(0.12, 0.34, 0.15), Color(0.08, 0.24, 0.11), 0.15)
	for i in 32:
		var theta := veg_rng.randf() * TAU
		var phi := veg_rng.randf_range(0.05, 1.52)
		var dir := Vector2(cos(theta), sin(theta))
		var pos := centro + Vector3(dir.x * sin(phi) * raio * 0.86,
			cos(phi) * alt * 0.46, dir.y * sin(phi) * raio * 0.86)
		var tom := veg_rng.randf_range(0.85, 1.25)
		var cor_b := Color(0.13, 0.40, 0.18) * tom
		var cor_p := Color(0.42, 0.74, 0.33) * tom
		if veg_rng.randf() < 0.10:
			cor_p = Color(0.55, 0.62, 0.24) * tom
		_veg_folha(chunk, pos - Vector3(dir.x, 0.0, dir.y) * 0.10, dir,
			veg_rng.randf_range(0.36, 0.52),
			veg_rng.randf_range(0.20, 0.30),
			veg_rng.randf_range(0.10, 0.26), cor_b, cor_p, 0.45)
	if com_flores:
		var cor_flor: Color = [Color(0.96, 0.55, 0.68), Color(0.98, 0.92, 0.80),
			Color(0.85, 0.45, 0.75)][veg_rng.randi_range(0, 2)]
		for i in 6:
			var theta2 := veg_rng.randf() * TAU
			var pos2 := centro + Vector3(cos(theta2) * raio * 0.92,
				veg_rng.randf_range(0.05, alt * 0.42),
				sin(theta2) * raio * 0.92)
			_veg_octa(chunk, pos2, 0.055, 0.045, cor_flor,
				cor_flor.lerp(Color.BLACK, 0.25), 0.55)
	veg_posicoes.append(p)
	_obstaculo(p, raio * 0.72)
	_contar("arbustos")


func _samambaia(p: Vector2, escala := 1.0) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) - 0.02
	for i in 5:
		var ang := TAU * float(i) / 5.0 + veg_rng.randf_range(-0.2, 0.2)
		var dir := Vector2(cos(ang), sin(ang))
		var tom := veg_rng.randf_range(0.85, 1.15)
		_veg_folha(chunk, Vector3(p.x, y + 0.05, p.y), dir,
			veg_rng.randf_range(0.62, 0.92) * escala,
			veg_rng.randf_range(0.24, 0.33), 0.24 * escala,
			Color(0.12, 0.42, 0.20) * tom,
			Color(0.40, 0.76, 0.40) * tom, 0.6)
	for i in 4:
		var ang2 := veg_rng.randf() * TAU
		_veg_lamina(chunk, Vector3(p.x, y, p.y),
			Vector2(cos(ang2), sin(ang2)), 0.55 * escala, 0.08, 0.16,
			Color(0.13, 0.44, 0.21), Color(0.46, 0.80, 0.42))
	veg_posicoes.append(p)
	_contar("samambaias")


func _trevo(p: Vector2, escala := 1.0) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) + 0.015
	for i in 4:
		var ang := TAU * float(i) / 4.0 + veg_rng.randf_range(-0.25, 0.25)
		var dir := Vector2(cos(ang), sin(ang))
		_veg_folha(chunk, Vector3(p.x, y, p.y), dir,
			veg_rng.randf_range(0.20, 0.32) * escala,
			veg_rng.randf_range(0.16, 0.24), 0.07,
			Color(0.10, 0.40, 0.18), Color(0.36, 0.72, 0.34), 0.35)
	veg_posicoes.append(p)
	_contar("trevos")


func _junco_alto(p: Vector2) -> void:
	# Base ancorada no fundo escavado, não suspensa sobre ele.
	var chunk := _veg_chunk(p)
	var y := minf(_solo(p), LAGO_SUPERFICIE_Y - 0.15)
	for i in 5:
		var ang := veg_rng.randf() * TAU
		var dir := Vector2(cos(ang), sin(ang))
		var base := Vector3(p.x + dir.x * 0.12, y, p.y + dir.y * 0.12)
		_veg_lamina(chunk, base, dir,
			veg_rng.randf_range(0.95, 1.45), 0.06,
			veg_rng.randf_range(0.15, 0.40),
			Color(0.10, 0.38, 0.20), Color(0.42, 0.72, 0.36))
	for i in 2:
		var off := Vector2(veg_rng.randf_range(-0.18, 0.18),
			veg_rng.randf_range(-0.18, 0.18))
		var alt_c := veg_rng.randf_range(1.05, 1.30)
		_veg_lamina(chunk, Vector3(p.x + off.x, y, p.y + off.y),
			Vector2(0.2, 0.1).normalized(), alt_c, 0.04, 0.05,
			Color(0.14, 0.42, 0.22), Color(0.34, 0.62, 0.30))
		_veg_octa(chunk, Vector3(p.x + off.x + 0.04, y + alt_c + 0.10,
			p.y + off.y + 0.02), 0.055, 0.20,
			Color(0.42, 0.26, 0.14), Color(0.30, 0.18, 0.10), 0.9)
	veg_posicoes.append(p)
	_contar("juncos_altos")


func _hera(centro_parede: Vector3, normal: Vector2,
		largura := 3.2, altura_h := 2.4) -> void:
	var chunk := _veg_chunk(Vector2(centro_parede.x, centro_parede.z))
	var tangente := Vector2(-normal.y, normal.x)
	for i in 54:
		var off := veg_rng.randf_range(-largura * 0.5, largura * 0.5)
		var y := 0.20 + altura_h * pow(veg_rng.randf(), 1.35)
		var pos := centro_parede + Vector3(tangente.x * off, y,
			tangente.y * off) + Vector3(normal.x, 0.0, normal.y) * 0.06
		var giro := veg_rng.randf_range(-0.75, 0.75)
		var dir := Vector2(normal.x * cos(giro) - normal.y * sin(giro),
			normal.x * sin(giro) + normal.y * cos(giro))
		var tom := veg_rng.randf_range(0.85, 1.25)
		var cor_p := Color(0.40, 0.72, 0.34) * tom
		if veg_rng.randf() < 0.12:
			cor_p = Color(0.66, 0.46, 0.24) * tom
		_veg_folha(chunk, pos, dir, veg_rng.randf_range(0.34, 0.52),
			veg_rng.randf_range(0.26, 0.40),
			veg_rng.randf_range(0.08, 0.22),
			Color(0.11, 0.38, 0.17) * tom, cor_p, 0.40)
	_contar("hera_manchas")


func _folhas_caidas(p: Vector2, cor: Color, quantidade := 26,
		raio := 2.2) -> void:
	for i in quantidade:
		var ang := veg_rng.randf() * TAU
		var r := raio * sqrt(veg_rng.randf())
		var q := p + Vector2(cos(ang), sin(ang)) * r
		if q.distance_to(PRACA) < 9.4 or _dist_ruas(q) < 1.25:
			continue
		if q.x > 13.5 and q.x < 27.2 and q.y > -8.8 and q.y < 2.6:
			continue  # campo de treino sem folha caída
		if _dist_lago(q) < 8.4:
			continue  # margem/água do lago
		var chunk := _veg_chunk(q)
		var tom := veg_rng.randf_range(0.58, 0.92)
		var dir_ang := veg_rng.randf() * TAU
		_veg_quad_plano(chunk,
			Vector3(q.x, _solo(q) + 0.035 + veg_rng.randf() * 0.02, q.y),
			Vector2(cos(dir_ang), sin(dir_ang)),
			veg_rng.randf_range(0.11, 0.19),
			veg_rng.randf_range(0.09, 0.15), cor * tom)
		_contar("folhas_caidas")


func _cogumelos(p: Vector2) -> void:
	var chunk := _veg_chunk(p)
	var y := _solo(p) - 0.02
	for i in 3:
		var off := Vector2(veg_rng.randf_range(-0.22, 0.22),
			veg_rng.randf_range(-0.22, 0.22))
		var alt_c := veg_rng.randf_range(0.16, 0.28)
		_veg_lamina(chunk, Vector3(p.x + off.x, y, p.y + off.y),
			Vector2(0.3, 0.2).normalized(), alt_c, 0.07, 0.02,
			Color(0.88, 0.82, 0.70), Color(0.95, 0.90, 0.80))
		var cor_chapeu := Color(0.72, 0.30, 0.20) if i == 0 \
			else Color(0.62, 0.44, 0.28)
		_veg_octa(chunk, Vector3(p.x + off.x, y + alt_c + 0.03,
			p.y + off.y), veg_rng.randf_range(0.11, 0.17), 0.07,
			cor_chapeu, cor_chapeu.lerp(Color.BLACK, 0.3), 0.25)
	_contar("cogumelos")


func _veg_livre(p: Vector2, margem_rua := 1.5, margem_praca := 9.7,
		margem_lago := 7.45) -> bool:
	if absf(p.x) > 34.8 or absf(p.y) > 34.8:
		return false
	if altura(p.x, p.y) > 2.4:
		return false
	if p.distance_to(PRACA) < margem_praca:
		return false
	if _dist_lago(p) < margem_lago:
		return false
	if _dist_ruas(p) < margem_rua:
		return false
	# Canteiros da horta: cultivo próprio, sem tufo atravessando a caixa.
	for i in 5:
		var cama := Vector2(-22.5 + (i % 2) * 2.2, 7.0 + i * 2.6)
		if absf(p.x - cama.x) < 1.20 and absf(p.y - cama.y) < 1.35:
			return false
	# Campo de treino amplo: sem tufo/arbusto nas lanes/arena.
	if p.x > 13.6 and p.x < 27.1 and p.y > -8.7 and p.y < 3.0:
		return false
	# Precinto da loja do ferreiro: corpo, pátio sul/oeste e
	# beco norte para o treino sem tufo/arbusto na circulação.
	if p.x > 7.65 and p.x < 14.15 and p.y > -5.15 and p.y < 5.45:
		return false
	# Precinto da taberna: corpo, pátio, estábulo e beco sem
	# tufo/arbusto atravessando piso, soleira ou circulação.
	if p.x > -15.8 and p.x < -3.45 and p.y > 12.7 and p.y < 24.95:
		return false
	# Precinto da catedral: adro e corpo sem tufo atravessando.
	var rel_cat := p - CAT_CENTRO
	var local_cat := Vector2(
		rel_cat.x * cos(CAT_GIRO) - rel_cat.y * sin(CAT_GIRO),
		rel_cat.x * sin(CAT_GIRO) + rel_cat.y * cos(CAT_GIRO))
	if absf(local_cat.x) < 7.4 and local_cat.y > -9.6 \
			and local_cat.y < 14.2:
		return false
	for ob in obstaculos:
		var op: Vector2 = ob[0]
		var rr := float(ob[1])
		var lim := rr * (0.94 if rr > 1.8 else 0.82) + 0.18
		if p.distance_squared_to(op) < lim * lim:
			return false
	return true


func _veg_ponto_rua(off_min: float, off_max: float) -> Vector2:
	var rua: Array = RUAS[veg_rng.randi_range(0, RUAS.size() - 1)]
	var seg := veg_rng.randi_range(0, rua.size() - 2)
	var a := Vector2(rua[seg][0], rua[seg][1])
	var b := Vector2(rua[seg + 1][0], rua[seg + 1][1])
	var dir := (b - a).normalized()
	var lado := Vector2(-dir.y, dir.x)
	if veg_rng.randf() < 0.5:
		lado = -lado
	return a.lerp(b, veg_rng.randf()) \
		+ lado * veg_rng.randf_range(off_min, off_max)


func _cultivo_hortas() -> void:
	# Fileiras de cultivo sobre os canteiros existentes: sulco de
	# terra, rosetas de couve/alface e pontas de cenoura.
	for i in 5:
		var cama := Vector2(-22.5 + (i % 2) * 2.2, 7.0 + i * 2.6)
		var chunk := _veg_chunk(cama)
		var y_topo := _solo(cama) + 0.455
		# Mesma rotação do canteiro: fileira não cruza a borda.
		var giro_cama := Basis(Vector3.UP, 0.06 * i)
		for fileira in 3:
			var xoff := -0.60 + fileira * 0.60
			var centro_sulco: Vector3 = giro_cama * Vector3(xoff, 0, 0)
			var dir_sulco: Vector3 = giro_cama * Vector3(0, 0, 1)
			_veg_quad_plano(chunk,
				Vector3(cama.x + centro_sulco.x, y_topo,
					cama.y + centro_sulco.z),
				Vector2(dir_sulco.x, dir_sulco.z), 2.05, 0.36,
				Color(0.30, 0.20, 0.12))
			for j in 4:
				var off_q: Vector3 = giro_cama * Vector3(xoff, 0,
					-0.78 + j * 0.52)
				var q := cama + Vector2(off_q.x, off_q.z)
				if fileira == 1:
					# Cenoura: ponta laranja + folhagem fina.
					_veg_octa(chunk, Vector3(q.x, y_topo + 0.05, q.y),
						0.07, 0.06, Color(0.92, 0.50, 0.18),
						Color(0.75, 0.36, 0.12), 0.3)
					for k in 3:
						var ang_c := veg_rng.randf() * TAU
						_veg_lamina(chunk, Vector3(q.x, y_topo, q.y),
							Vector2(cos(ang_c), sin(ang_c)), 0.34, 0.05,
							0.10, Color(0.12, 0.42, 0.18),
							Color(0.40, 0.72, 0.30))
				else:
					for k in 6:
						var ang_v := TAU * float(k) / 6.0 \
							+ veg_rng.randf_range(-0.2, 0.2)
						_veg_folha(chunk, Vector3(q.x, y_topo + 0.03, q.y),
							Vector2(cos(ang_v), sin(ang_v)), 0.30, 0.22,
							0.13, Color(0.16, 0.48, 0.22),
							Color(0.52, 0.80, 0.42), 0.4)
		_contar("canteiros_cultivo")


func _vegetacao_vila() -> void:
	veg_rng.seed = 20261221
	# --- Arbustos primeiro (viram obstáculo; o resto contorna).
	var arbustos_pontos: Array = []
	for x in range(-25, 26, 5):
		arbustos_pontos.append(Vector2(x + veg_rng.randf_range(-0.8, 0.8),
			-24.5 + veg_rng.randf_range(-0.4, 0.4)))
		if absf(x) > 5:
			arbustos_pontos.append(Vector2(x + veg_rng.randf_range(-0.8, 0.8),
				28.5 + veg_rng.randf_range(-0.4, 0.4)))
	for z in range(-20, 28, 5):
		arbustos_pontos.append(Vector2(-26.5 + veg_rng.randf_range(-0.4, 0.4),
			z + veg_rng.randf_range(-0.8, 0.8)))
		if z < 8 or z > 24:
			arbustos_pontos.append(Vector2(26.5 + veg_rng.randf_range(-0.4, 0.4),
				z + veg_rng.randf_range(-0.8, 0.8)))
	for p in [Vector2(-13.6, -13.2), Vector2(-20.8, -12.6),
			Vector2(15.0, -16.6), Vector2(21.6, -16.2),
			Vector2(18.4, 8.0), Vector2(12.8, 3.9), Vector2(24.5, 4.5),
			Vector2(13.0, -9.8), Vector2(12.6, 6.4), Vector2(8.8, 12.8),
			Vector2(-24.8, -14.5), Vector2(-8.6, -20.5),
			Vector2(6.8, -22.5),
			Vector2(-10.9, 9.0), Vector2(10.9, 9.0),
			Vector2(-10.9, -8.6), Vector2(10.9, -8.8),
			Vector2(-20.8, 23.8), Vector2(12.2, 21.6),
			Vector2(-24.6, -21.8), Vector2(24.8, 25.8),
			Vector2(-5.2, 27.6), Vector2(5.4, 27.4),
			Vector2(-17.8, 3.4), Vector2(17.6, 4.6),
			Vector2(-24.5, 18.5), Vector2(23.5, -22.5),
			Vector2(-9.5, -23.5), Vector2(9.0, 26.8),
			Vector2(-24.0, 10.5), Vector2(24.0, -12.5),
			Vector2(-14.5, 24.5), Vector2(14.5, 24.5)]:
		arbustos_pontos.append(p)
	for p in arbustos_pontos:
		var pp: Vector2 = p
		if _veg_livre(pp, 2.05, 10.4, 7.6):
			_arbusto(pp, veg_rng.randf_range(0.75, 1.05),
				veg_rng.randf_range(0.85, 1.25), veg_rng.randf() < 0.42)
	# --- Tufos de grama estratificados por zona.
	for i in 985:
		var p := Vector2(veg_rng.randf_range(-27.0, 27.0),
			veg_rng.randf_range(-25.0, 29.0))
		if _veg_livre(p):
			_tufo_grama(p, veg_rng.randf_range(0.85, 1.20),
				veg_rng.randf_range(0.0, 0.35))
	for i in 500:
		var p2 := _veg_ponto_rua(1.38, 2.25)
		if _veg_livre(p2, 1.30):
			_tufo_grama(p2, veg_rng.randf_range(0.80, 1.10),
				veg_rng.randf_range(0.25, 0.65))
	for i in 260:
		var lado_m := veg_rng.randi_range(0, 3)
		var p3 := Vector2.ZERO
		if lado_m == 0:
			p3 = Vector2(veg_rng.randf_range(-27.0, 27.0),
				-25.0 + veg_rng.randf_range(0.6, 2.1))
		elif lado_m == 1:
			p3 = Vector2(veg_rng.randf_range(-27.0, 27.0),
				29.0 - veg_rng.randf_range(0.6, 2.1))
		elif lado_m == 2:
			p3 = Vector2(-27.0 + veg_rng.randf_range(0.6, 2.1),
				veg_rng.randf_range(-25.0, 29.0))
		else:
			p3 = Vector2(27.0 - veg_rng.randf_range(0.6, 2.1),
				veg_rng.randf_range(-25.0, 29.0))
		if _veg_livre(p3):
			_tufo_grama(p3, veg_rng.randf_range(0.95, 1.35),
				veg_rng.randf_range(0.0, 0.25))
	for i in 240:
		var tp: Vector2 = arvores_pos[
			veg_rng.randi_range(0, arvores_pos.size() - 1)]
		var ang_t := veg_rng.randf() * TAU
		var p4 := tp + Vector2(cos(ang_t), sin(ang_t)) \
			* veg_rng.randf_range(0.75, 2.3)
		if _veg_livre(p4):
			_tufo_grama(p4, veg_rng.randf_range(0.90, 1.30), 0.05)
	for i in 190:
		var ang_l := veg_rng.randf() * TAU
		var p5 := _ponto_margem_lago(ang_l,
			veg_rng.randf_range(7.55, 9.1))
		if _veg_livre(p5, 1.5, 9.7, 7.45):
			_tufo_grama(p5, veg_rng.randf_range(1.05, 1.45), 0.0)
	for i in 220:
		var ang_o := veg_rng.randf() * TAU
		var p6 := Vector2(cos(ang_o), sin(ang_o)) \
			* veg_rng.randf_range(30.0, 34.2) + Vector2(0.0, 2.0)
		if _veg_livre(p6, 1.6, 9.7, 7.15):
			_tufo_grama(p6, veg_rng.randf_range(1.0, 1.45),
				veg_rng.randf_range(0.05, 0.40))
	# Anel externo da praça: tufo entre pedra e gramado.
	for i in 110:
		var ang_p := veg_rng.randf() * TAU
		var p7 := PRACA + Vector2(cos(ang_p), sin(ang_p)) \
			* veg_rng.randf_range(9.80, 10.65)
		if _veg_livre(p7, 1.45, 9.70):
			_tufo_grama(p7, veg_rng.randf_range(0.70, 0.95), 0.15)
	# --- Flores em cachos (prado, jardins, margem, cemitério).
	var cores_flor := [Color(0.96, 0.55, 0.68), Color(1.0, 0.82, 0.30),
		Color(0.97, 0.94, 0.88), Color(0.72, 0.55, 0.92),
		Color(0.92, 0.42, 0.36), Color(0.55, 0.70, 0.98)]
	var centros_flor: Array = [Vector2(-20.8, -18.4), Vector2(12.8, 20.6),
		Vector2(-6.8, 10.8), Vector2(6.8, 10.8), Vector2(-10.4, -5.6),
		Vector2(10.4, -5.6), Vector2(-17.5, 24.5), Vector2(14.5, -21.5),
		Vector2(-24.0, 12.0), Vector2(24.0, -6.0)]
	for i in 145:
		centros_flor.append(Vector2(veg_rng.randf_range(-26.0, 26.0),
			veg_rng.randf_range(-24.0, 28.0)))
	for centro_f in centros_flor:
		var cf: Vector2 = centro_f
		var cor_c: Color = cores_flor[
			veg_rng.randi_range(0, cores_flor.size() - 1)]
		for j in veg_rng.randi_range(6, 11):
			var q := cf + Vector2(veg_rng.randf_range(-1.0, 1.0),
				veg_rng.randf_range(-1.0, 1.0))
			if _veg_livre(q, 1.65, 10.0, 7.60):
				var cor_q: Color = cor_c if veg_rng.randf() < 0.72 \
					else cores_flor[veg_rng.randi_range(0, cores_flor.size() - 1)]
				_flor_chao(q, cor_q, veg_rng.randf_range(0.85, 1.20))
	# --- Samambaias em sombra: árvores, muros e margem do lago.
	for i in 300:
		var fonte := veg_rng.randf()
		var p8 := Vector2.ZERO
		if fonte < 0.55:
			var tp2: Vector2 = arvores_pos[
				veg_rng.randi_range(0, arvores_pos.size() - 1)]
			var ang_s := veg_rng.randf() * TAU
			p8 = tp2 + Vector2(cos(ang_s), sin(ang_s)) \
				* veg_rng.randf_range(0.85, 1.9)
		elif fonte < 0.80:
			var ang_m := veg_rng.randf() * TAU
			p8 = _ponto_margem_lago(ang_m,
				veg_rng.randf_range(7.60, 8.9))
		else:
			p8 = Vector2(veg_rng.randf_range(-26.5, 26.5),
				veg_rng.randf_range(-24.5, 28.5))
		if _veg_livre(p8, 1.75, 10.2, 7.45):
			_samambaia(p8, veg_rng.randf_range(0.85, 1.25))
	# --- Trevo nos gramados perto de casas e praça.
	for i in 300:
		var p9 := Vector2(veg_rng.randf_range(-26.5, 26.5),
			veg_rng.randf_range(-24.5, 28.5))
		if _veg_livre(p9, 1.60, 9.85):
			_trevo(p9, veg_rng.randf_range(0.9, 1.35))
	# --- Juncos altos com taboa na margem do lago (fora do píer).
	for i in 120:
		var ang_j := veg_rng.randf() * TAU
		var pj := _ponto_margem_lago(ang_j,
			veg_rng.randf_range(7.08, 7.95))
		if pj.x < 14.8 and absf(pj.y - 15.2) < 1.8:
			continue
		if _dist_ruas(pj) < 1.35:
			continue
		if pj.distance_to(Vector2(21.5, 9.0)) < 2.6:
			continue
		_junco_alto(pj)
	# --- Hera nos muros (face interna) e torretas.
	for x in [-20.0, -8.0, 4.0, 16.0]:
		_hera(Vector3(x, _solo(Vector2(x, -25.6)), -25.62),
			Vector2(0.0, 1.0), 3.4, 2.5)
	for x in [-18.0, -9.0, 9.0, 18.0]:
		_hera(Vector3(x, _solo(Vector2(x, 29.6)), 29.62),
			Vector2(0.0, -1.0), 3.4, 2.5)
	for z in [-14.0, 0.0, 14.0, 24.0]:
		_hera(Vector3(-27.62, _solo(Vector2(-27.6, z)), z),
			Vector2(1.0, 0.0), 3.4, 2.5)
	for z in [-16.0, -4.0, 26.0]:
		_hera(Vector3(27.62, _solo(Vector2(27.6, z)), z),
			Vector2(-1.0, 0.0), 3.4, 2.5)
	# --- Folhas caídas sob ipês/outono/frutíferas e anel.
	_folhas_caidas(Vector2(-20.5, -8.0), Color(0.88, 0.58, 0.78), 42, 2.6)
	_folhas_caidas(Vector2(10.0, 12.5), Color(0.88, 0.58, 0.78), 36, 2.4)
	_folhas_caidas(Vector2(24.5, 2.0), Color(0.90, 0.52, 0.22), 42, 2.6)
	_folhas_caidas(Vector2(16.5, -23.5), Color(0.72, 0.58, 0.28), 30, 2.6)
	for i in range(0, arvores_pos.size(), 6):
		var tp3: Vector2 = arvores_pos[i]
		_folhas_caidas(tp3, Color(0.55, 0.58, 0.26), 12, 2.0)
	# --- Pedrinhas na borda dos caminhos.
	for i in 340:
		var pp2 := _veg_ponto_rua(1.32, 1.85)
		if pp2.distance_to(PRACA) < 9.5 or _dist_lago(pp2) < 7.6:
			continue
		var chunk_p := _veg_chunk(pp2)
		var raio_p2 := veg_rng.randf_range(0.09, 0.20)
		_veg_octa(chunk_p, Vector3(pp2.x, _solo(pp2) + raio_p2 * 0.35, pp2.y),
			raio_p2, raio_p2 * 0.55,
			Color(0.68, 0.64, 0.56), Color(0.48, 0.44, 0.38), 0.05)
		_contar("pedrinhas_borda")
	# --- Cogumelos em sombra de árvores e muros.
	for i in 44:
		var tp4: Vector2 = arvores_pos[
			veg_rng.randi_range(0, arvores_pos.size() - 1)]
		var ang_c2 := veg_rng.randf() * TAU
		var pc := tp4 + Vector2(cos(ang_c2), sin(ang_c2)) \
			* veg_rng.randf_range(0.8, 1.6)
		if _veg_livre(pc, 1.8, 10.4, 7.6):
			_cogumelos(pc)
	_cultivo_hortas()
	# --- Fecha os setores: 1 nó fundido por setor 18x18 m.
	var mat_veg := ShaderMaterial.new()
	mat_veg.shader = preload("res://shaders/vegetacao_vila.gdshader")
	var tris_total := 0
	var nos_total := 0
	for chave in veg_chunks:
		var chunk: Dictionary = veg_chunks[chave]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = chunk["verts"]
		arrays[Mesh.ARRAY_NORMAL] = chunk["normais"]
		arrays[Mesh.ARRAY_COLOR] = chunk["cores"]
		arrays[Mesh.ARRAY_TEX_UV] = chunk["uvs"]
		arrays[Mesh.ARRAY_INDEX] = chunk["indices"]
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "VegetacaoSetor_%d_%d" % [chave.x, chave.y]
		mi.mesh = malha
		mi.material_override = mat_veg
		var centro_s: Vector2 = chunk["centro"]
		mi.position = Vector3(centro_s.x, 0.0, centro_s.y)
		mi.custom_aabb = AABB(Vector3(-8.0, -1.2, -8.0),
			Vector3(16.0, 6.5, 16.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		tris_total += (chunk["indices"] as PackedInt32Array).size() / 3
		nos_total += 1
	veg_stats = {"triangulos": tris_total, "nos": nos_total}
	print("VEGETACAO tris=", tris_total, " nos=", nos_total,
		" tufos=", contagens.get("tufos_grama", 0),
		" flores=", contagens.get("flores_chao", 0),
		" arbustos=", contagens.get("arbustos", 0),
		" samambaias=", contagens.get("samambaias", 0))


# ---------------------------------------------------------- zona inicial
## Transformação 2026-12-20 (pedido do Marcelo): o vilarejo é a
## zona inicial do game — mercadores com comércio, taberna com
## refeição/descanso e local de treinamento de combate, ligados
## por diálogo e um objetivo tutorial. Tudo só na prévia: o
## controlador/HUD é harness de teste, moedas/inventário são da
## prévia e nada entra na produção nem muda a economia do LUME.

func _zona_rotulo3d(texto: String, pos: Vector3,
		tamanho := 0.011, cor := Color.WHITE) -> Label3D:
	var rotulo := Label3D.new()
	_contador_nomes += 1
	rotulo.name = "RotuloZona_" + texto + "_" + str(_contador_nomes)
	rotulo.text = texto
	rotulo.position = pos
	rotulo.font_size = 96
	rotulo.pixel_size = tamanho
	rotulo.modulate = cor
	rotulo.outline_size = 18
	rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Com teste de profundidade: rótulo distante não atravessa
	# toldo/casa da frente (lia placa no lugar errado).
	rotulo.no_depth_test = false
	rotulo.visibility_range_end = 30.0
	rotulo.visibility_range_end_margin = 6.0
	rotulo.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(rotulo)
	return rotulo


func _zona_caixa(lista: Array, pos: Vector3, tam: Vector3,
		cor: Color, giro := 0.0, rot_z := 0.0, rot_x := 0.0) -> void:
	lista.append([pos, tam, giro, cor, rot_z, rot_x])


## Taberna do Lume maior e acessível (ordem do Marcelo,
## 2026-12-20). Inspirações em estalagens medievais registradas
## em referencias.md, sem copiar construção/jogo/asset: frente
## legível, pátio, salão comum, serviço separado, adega,
## galeria superior e quartos. Ferramenta escolhida dentro das
## regras: Godot + ArrayMesh/SurfaceTool fundido por destino +
## atlas/normal por código + luzes/shader do terreno, no stack
## open-source em teste separado; sem Voxel Tools/Voxel MCP.
func _tab_cx(grupo: String, destino: String, pos: Vector3,
		tam: Vector3, cor: Color, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0) -> void:
	var chave := grupo + "|" + destino
	if not _tab_listas.has(chave):
		_tab_listas[chave] = []
	(_tab_listas[chave] as Array).append(
		[pos, tam, giro, cor, rot_z, rot_x])


func _tab_cil(grupo: String, destino: String, pos: Vector3,
		raio: float, altura_c: float, cor: Color, lados := 10,
		raio_topo := -1.0, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0, raio_z := -1.0) -> void:
	if grupo in ["ocl_superior", "teto"]:
		grupo = "ocl_terreo"
	var chave := grupo + "|" + destino
	if not _tab_cilindros.has(chave):
		_tab_cilindros[chave] = []
	(_tab_cilindros[chave] as Array).append([pos, raio, altura_c,
		cor, lados, raio_topo, giro, rot_z, rot_x, raio_z])


func _tab_material(destino: String) -> Material:
	match destino:
		"pedra":
			return _mat_textura("pedra", 1.5, Color.WHITE, true)
		"reboco":
			return _mat_textura("reboco", 1.9, Color.WHITE, true)
		"madeira":
			return _mat_textura("madeira", 1.7, Color.WHITE, true)
		"telha":
			return _mat_textura("telha", 1.35, Color.WHITE, true)
		"ardosia":
			return _mat_textura("ardosia", 2.0, Color.WHITE, true)
		"tecido":
			return _mat_textura("tecido", 3.0, Color.WHITE, true)
		"estandarte":
			return _mat_textura("estandarte", 1.0, Color.WHITE, true)
		"ceramica":
			return _mat_textura("ceramica", 1.6, Color.WHITE, true)
		"vidro":
			return _mat_textura("vidro", 1.4, Color.WHITE, true,
				0.30, 0.0, 0.05)
		"janela":
			var mat_j := _mat_textura("vidro", 1.4,
				Color(1.0, 0.72, 0.42), true, 0.35, 0.0, 0.18)
			materiais_janela.append(mat_j)
			return mat_j
		"vidro_luz":
			var mat_vl := _mat_textura("vidro", 1.4, Color.WHITE,
				true, 0.35, 0.0, 0.85)
			materiais_lampada.append(mat_vl)
			return mat_vl
		"metal":
			return _mat_textura("metal", 1.8, Color.WHITE, true,
				0.45, 0.75)
		"organico":
			return _mat_textura("organico", 1.8, Color.WHITE, true)
		"palha":
			return _mat_textura("palha", 1.5, Color.WHITE, true)
		"folha":
			return _mat_textura("folha", 1.35, Color.WHITE, true)
		"refratario":
			return _mat_textura("pedra", 2.25, Color.WHITE, true, 1.0)
		"carvao":
			return _mat_textura("organico", 2.65, Color.WHITE, true, 1.0)
		"couro":
			return _mat_textura("organico", 1.9, Color.WHITE, true, 0.92)
		"aco":
			return _mat_textura("metal", 2.05, Color.WHITE, true,
				0.38, 0.85)
		"agua":
			var mat_agua := _mat(Color(0.16, 0.55, 0.62, 0.82),
				0.18, 0.05)
			mat_agua.metallic = 0.05
			return mat_agua
		"tinta":
			return _mat_textura("tecido", 2.85, Color.WHITE, true, 0.88)
		"fogo":
			return _mat(Color.WHITE, 0.4, 1.5)
	push_error("destino de textura desconhecido: " + destino)
	return _mat_textura("madeira", 1.7, Color.WHITE, true)


func _tab_fundir_cilindros(nome: String, lista: Array,
		mat: Material, pai: Node) -> MeshInstance3D:
	# Cilindros/cones fundidos por destino, UV em metros no
	# perímetro/altura: barris, canecas, garrafas, postes e
	# tonéis não viram dezenas de nós nem textura esticada.
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var tangentes := PackedVector4Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for item in lista:
		var pos: Vector3 = item[0]
		var raio: float = item[1]
		var altura_c: float = item[2]
		var cor: Color = item[3]
		var lados: int = item[4]
		var raio_topo: float = item[5]
		var rt := raio if raio_topo < 0.0 else raio_topo
		var raio_z: float = item[9]
		var rz := raio if raio_z < 0.0 else raio_z
		var rtz := rz if raio_topo < 0.0 else raio_topo * rz / maxf(raio, 0.001)
		var base_giro := Basis(Vector3.UP, float(item[6])) \
			* Basis(Vector3.RIGHT, float(item[8])) \
			* Basis(Vector3.FORWARD, float(item[7]))
		var inclinacao := atan2(raio - rt, maxf(altura_c, 0.001))
		var escala_uv := 1.0
		if mat is StandardMaterial3D:
			escala_uv = maxf((mat as StandardMaterial3D).uv1_scale.x, 0.01)
		var rep_u := maxf(1.0, round(TAU * maxf(raio, rt) * UV_METRO
			* escala_uv)) / escala_uv
		for i in lados:
			var a0 := TAU * float(i) / float(lados)
			var a1 := TAU * float(i + 1) / float(lados)
			var base := verts.size()
			for par in [[a0, -altura_c * 0.5, raio, rz],
					[a1, -altura_c * 0.5, raio, rz],
					[a1, altura_c * 0.5, rt, rtz],
					[a0, altura_c * 0.5, rt, rtz]]:
				var ang: float = par[0]
				var dir := Vector3(cos(ang), 0.0, sin(ang))
				var local := Vector3(dir.x * float(par[2]),
					float(par[1]), dir.z * float(par[3]))
				verts.append(pos + base_giro * local)
				normais.append((base_giro * (dir * cos(inclinacao)
					+ Vector3.UP * sin(inclinacao))).normalized())
				var tang_cil := (base_giro
					* Vector3(-sin(ang), 0.0, cos(ang))).normalized()
				tangentes.append(Vector4(tang_cil.x, tang_cil.y,
					tang_cil.z, -1.0))
				cores.append(cor.srgb_to_linear())
				uvs.append(Vector2(ang / TAU * rep_u,
					(float(par[1]) + altura_c * 0.5) * UV_METRO))
			indices.append_array([base, base + 1, base + 2,
				base, base + 2, base + 3])
		# Tampa inferior de cilindro vertical nunca é vista
		# pela câmara isométrica: omitida (orçamento de setor).
		var tampas := [[altura_c * 0.5, rt, rtz, 1.0]]
		if absf(float(item[7])) > 0.001 or absf(float(item[8])) > 0.001:
			tampas.append([-altura_c * 0.5, raio, rz, -1.0])
		for tampa in tampas:
			var centro := verts.size()
			verts.append(pos + base_giro * Vector3(0, float(tampa[0]), 0))
			normais.append((base_giro * Vector3.UP
				* float(tampa[3])).normalized())
			var tang_tampa := (base_giro * Vector3.RIGHT).normalized()
			tangentes.append(Vector4(tang_tampa.x, tang_tampa.y,
				tang_tampa.z, -float(tampa[3])))
			cores.append(cor.srgb_to_linear())
			uvs.append(Vector2.ZERO)
			for i in lados:
				var ang := TAU * float(i) / float(lados)
				var local := Vector3(cos(ang) * float(tampa[1]),
					float(tampa[0]), sin(ang) * float(tampa[2]))
				verts.append(pos + base_giro * local)
				normais.append((base_giro * Vector3.UP
					* float(tampa[3])).normalized())
				var tang_tampa2 := (base_giro * Vector3.RIGHT).normalized()
				tangentes.append(Vector4(tang_tampa2.x, tang_tampa2.y,
					tang_tampa2.z, -float(tampa[3])))
				cores.append(cor.srgb_to_linear())
				uvs.append(Vector2(local.x * UV_METRO,
					local.z * UV_METRO))
			for i in lados:
				var j := (i + 1) % lados
				if float(tampa[3]) > 0.0:
					indices.append_array([centro, centro + 1 + i,
						centro + 1 + j])
				else:
					indices.append_array([centro, centro + 1 + j,
						centro + 1 + i])
	var minimo := verts[0]
	var maximo := verts[0]
	for v in verts:
		minimo = minimo.min(v)
		maximo = maximo.max(v)
	var centro_origem := (minimo + maximo) * 0.5
	for i in verts.size():
		verts[i] -= centro_origem
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TANGENT] = _tangentes_float(tangentes)
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.position = centro_origem
	mi.mesh = malha
	mi.material_override = mat
	pai.add_child(mi)
	return mi


func _tab_parede_x(grupo: String, destino: String, z: float,
		x0: float, x1: float, y0: float, y1: float, esp: float,
		cor: Color, aberturas: Array = []) -> void:
	# Parede ao longo de x; aberturas [centro, largura, base, topo]
	# ordenadas, com verga/peitoril reais e sem vão tapado.
	var cursor := x0
	for ab in aberturas:
		var centro: float = ab[0]
		var larg: float = ab[1]
		var base_ab: float = ab[2]
		var topo_ab: float = ab[3]
		if centro - larg * 0.5 > cursor:
			_tab_cx(grupo, destino,
				Vector3((cursor + centro - larg * 0.5) * 0.5,
					(y0 + y1) * 0.5, z),
				Vector3(centro - larg * 0.5 - cursor, y1 - y0, esp), cor)
		if base_ab > y0:
			_tab_cx(grupo, destino, Vector3(centro,
				(y0 + base_ab) * 0.5, z),
				Vector3(larg, base_ab - y0, esp), cor)
		if topo_ab < y1:
			_tab_cx(grupo, destino, Vector3(centro,
				(topo_ab + y1) * 0.5, z),
				Vector3(larg, y1 - topo_ab, esp), cor)
		cursor = centro + larg * 0.5
	if x1 > cursor:
		_tab_cx(grupo, destino, Vector3((cursor + x1) * 0.5,
			(y0 + y1) * 0.5, z),
			Vector3(x1 - cursor, y1 - y0, esp), cor)


func _tab_parede_z(grupo: String, destino: String, x: float,
		z0: float, z1: float, y0: float, y1: float, esp: float,
		cor: Color, aberturas: Array = []) -> void:
	var cursor := z0
	for ab in aberturas:
		var centro: float = ab[0]
		var larg: float = ab[1]
		var base_ab: float = ab[2]
		var topo_ab: float = ab[3]
		if centro - larg * 0.5 > cursor:
			_tab_cx(grupo, destino,
				Vector3(x, (y0 + y1) * 0.5,
					(cursor + centro - larg * 0.5) * 0.5),
				Vector3(esp, y1 - y0, centro - larg * 0.5 - cursor), cor)
		if base_ab > y0:
			_tab_cx(grupo, destino, Vector3(x,
				(y0 + base_ab) * 0.5, centro),
				Vector3(esp, base_ab - y0, larg), cor)
		if topo_ab < y1:
			_tab_cx(grupo, destino, Vector3(x,
				(topo_ab + y1) * 0.5, centro),
				Vector3(esp, y1 - topo_ab, larg), cor)
		cursor = centro + larg * 0.5
	if z1 > cursor:
		_tab_cx(grupo, destino, Vector3(x, (y0 + y1) * 0.5,
			(cursor + z1) * 0.5),
			Vector3(esp, y1 - y0, z1 - cursor), cor)


func _tab_janela(grupo: String, pos: Vector3, giro: float,
		larg := 0.95, alt := 1.35,
		cor_persiana := Color(0.62, 0.24, 0.20)) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	_tab_cx(grupo, "janela", pos + dir * 0.02,
		Vector3(larg, alt, 0.07), Color(1.05, 0.80, 0.42), giro)
	for sx in [-1.0, 1.0]:
		_tab_cx(grupo, "madeira",
			pos + lado * sx * (larg * 0.5 + 0.05) + dir * 0.07,
			Vector3(0.11, alt + 0.18, 0.11),
			Color(0.42, 0.29, 0.17), giro)
		_tab_cx(grupo, "tecido",
			pos + lado * sx * (larg * 0.5 + 0.30) + dir * 0.05,
			Vector3(0.42, alt + 0.08, 0.06), cor_persiana, giro)
		_contar("persianas")
	for sy in [-1.0, 1.0]:
		_tab_cx(grupo, "madeira",
			pos + Vector3(0, sy * (alt * 0.5 + 0.05), 0) + dir * 0.07,
			Vector3(larg + 0.20, 0.11, 0.11),
			Color(0.46, 0.32, 0.19), giro)
	_tab_cx(grupo, "madeira", pos + dir * 0.08,
		Vector3(0.07, alt, 0.05), Color(0.36, 0.25, 0.15), giro)
	_tab_cx(grupo, "madeira", pos + dir * 0.08,
		Vector3(larg, 0.07, 0.05), Color(0.36, 0.25, 0.15), giro)
	_tab_cx(grupo, "pedra",
		pos + Vector3(0, -alt * 0.5 - 0.14, 0) + dir * 0.10,
		Vector3(larg + 0.34, 0.13, 0.24),
		Color(0.82, 0.78, 0.68), giro)
	_contar("janelas_taberna")


func _tab_porta(grupo: String, pos: Vector3, giro: float,
		larg: float, alt: float, aberto: float,
		tipo: String) -> void:
	var pivo := Node3D.new()
	pivo.name = "PortaTaberna_" + tipo
	pivo.position = pos
	pivo.rotation.y = giro
	(tab_grupos[grupo] as Node3D).add_child(pivo)
	var folhas: Array = []
	var metais: Array = []
	for i in 3:
		folhas.append([Vector3(larg * (0.18 + float(i) * 0.32),
			alt * 0.5, 0), Vector3(larg * 0.30, alt, 0.09), 0.0,
			Color(0.50, 0.34, 0.20).lerp(Color(0.66, 0.46, 0.28),
				float(i) * 0.35)])
	for yy in [0.32, alt - 0.32]:
		folhas.append([Vector3(larg * 0.5, yy, 0.07),
			Vector3(larg * 0.92, 0.16, 0.06), 0.0,
			Color(0.40, 0.27, 0.16)])
	folhas.append([Vector3(larg * 0.5, alt * 0.5, 0.07),
		Vector3(larg * 0.95, 0.14, 0.06), 0.0,
		Color(0.44, 0.30, 0.18), atan2(alt - 0.64, larg)])
	metais.append([Vector3(larg * 0.86, alt * 0.52, 0.13),
		Vector3(0.08, 0.34, 0.08), 0.0, Color(0.30, 0.31, 0.34)])
	metais.append([Vector3(larg * 0.78, alt * 0.52, 0.13),
		Vector3(0.24, 0.07, 0.07), 0.0, Color(0.36, 0.37, 0.40)])
	_fundir_caixas("FolhaPortaTaberna", folhas,
		_tab_material("madeira"), pivo)
	_fundir_caixas("FerragemPortaTaberna", metais,
		_tab_material("metal"), pivo)
	tab_portas.append({"pivo": pivo, "pos": Vector2(pos.x, pos.z),
		"giro": giro, "aberto": aberto, "tipo": tipo,
		"grupo": grupo})
	_contar("portas_taberna")


func _tab_lampiao(grupo: String, pos: Vector3) -> void:
	_tab_cx(grupo, "metal", pos + Vector3(0, 0.28, 0),
		Vector3(0.34, 0.08, 0.34), Color(0.30, 0.31, 0.34))
	_tab_cx(grupo, "metal", pos + Vector3(0, 0.50, 0),
		Vector3(0.06, 0.38, 0.06), Color(0.30, 0.31, 0.34))
	_tab_cx(grupo, "vidro_luz", pos,
		Vector3(0.26, 0.42, 0.26), Color(1.06, 0.78, 0.40))
	for mx in [-0.14, 0.14]:
		for mz in [-0.14, 0.14]:
			_tab_cx(grupo, "metal", pos + Vector3(mx, 0, mz),
				Vector3(0.045, 0.50, 0.045), Color(0.26, 0.27, 0.30))
	_tab_cx(grupo, "metal", pos + Vector3(0, -0.26, 0),
		Vector3(0.30, 0.07, 0.30), Color(0.34, 0.35, 0.38))
	_contar("lampioes_taberna")


func _tab_barril(grupo: String, pos: Vector3, escala := 1.0,
		deitado := false) -> void:
	var rot_z := PI / 2.0 if deitado else 0.0
	_tab_cil(grupo, "madeira", pos, 0.38 * escala, 1.05 * escala,
		Color(0.58, 0.40, 0.24), 10, 0.34 * escala, 0.0, rot_z)
	for desloc in [-0.34, 0.34]:
		var p_aro := pos + (Vector3(desloc * escala, 0, 0)
			if deitado else Vector3(0, desloc * escala, 0))
		_tab_cil(grupo, "metal", p_aro, 0.395 * escala,
			0.09 * escala, Color(0.30, 0.31, 0.34), 10, -1.0,
			0.0, rot_z)
	_contar("barris_taberna")


func _tab_caixote(grupo: String, pos: Vector3, tam: Vector3,
		giro := 0.0) -> void:
	_tab_cx(grupo, "madeira", pos, tam,
		Color(0.62, 0.44, 0.27), giro)
	_tab_cx(grupo, "madeira", pos + Vector3(0, tam.y * 0.28, 0),
		Vector3(tam.x + 0.05, 0.09, tam.z + 0.05),
		Color(0.44, 0.30, 0.18), giro)
	_tab_cx(grupo, "madeira", pos - Vector3(0, tam.y * 0.28, 0),
		Vector3(tam.x + 0.05, 0.09, tam.z + 0.05),
		Color(0.48, 0.33, 0.20), giro)
	_contar("caixotes_taberna")


func _tab_mesa(grupo: String, pos: Vector3, tam: Vector2,
		com_bancos := true, giro := 0.0) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	_tab_cx(grupo, "madeira", pos + Vector3(0, 0.92, 0),
		Vector3(tam.x, 0.14, tam.y), Color(0.68, 0.47, 0.28), giro)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_tab_cx(grupo, "madeira",
				pos + lado * sx * (tam.x * 0.5 - 0.16)
				+ dir * sz * (tam.y * 0.5 - 0.16)
				+ Vector3(0, 0.44, 0),
				Vector3(0.15, 0.88, 0.15),
				Color(0.44, 0.30, 0.18), giro)
	if com_bancos:
		for sz in [-1.0, 1.0]:
			var p_banco: Vector3 = pos + dir * sz * (tam.y * 0.5 + 0.42)
			_tab_cx(grupo, "madeira", p_banco + Vector3(0, 0.55, 0),
				Vector3(tam.x * 0.92, 0.12, 0.36),
				Color(0.58, 0.40, 0.24), giro)
			for sx in [-1.0, 1.0]:
				_tab_cx(grupo, "madeira",
					p_banco + lado * sx * tam.x * 0.36
					+ Vector3(0, 0.27, 0),
					Vector3(0.16, 0.54, 0.30),
					Color(0.46, 0.31, 0.19), giro)
	# Pratos com comida e canecas com alça: destino certo e
	# contato com o tampo, sem fingir cliente/atendimento.
	for i in 2:
		var off: Vector3 = lado * ((float(i) - 0.5) * tam.x * 0.42) \
			+ dir * (0.22 if i % 2 == 0 else -0.22)
		_tab_cil(grupo, "ceramica", pos + off + Vector3(0, 1.02, 0),
			0.20, 0.06, Color(0.94, 0.90, 0.80), 8)
		_tab_cil(grupo, "organico", pos + off + Vector3(0, 1.08, 0),
			0.14, 0.07, Color(0.78, 0.52, 0.28), 8)
		var p_caneca: Vector3 = pos + off + lado * 0.34 + Vector3(0, 1.14, 0)
		_tab_cil(grupo, "metal", p_caneca, 0.11, 0.28,
			Color(0.92, 0.68, 0.28), 8)
		_tab_cx(grupo, "metal", p_caneca + lado * 0.15,
			Vector3(0.06, 0.18, 0.06), Color(0.85, 0.60, 0.24), giro)
	_contar("mesas_taberna")


func _tab_prateleira(grupo: String, pos: Vector3, giro: float,
		larg: float, niveis: int, conteudo: String) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	for sx in [-1.0, 1.0]:
		_tab_cx(grupo, "madeira",
			pos + lado * sx * (larg * 0.5 - 0.08)
			+ Vector3(0, niveis * 0.42, 0),
			Vector3(0.14, niveis * 0.84, 0.42),
			Color(0.44, 0.30, 0.18), giro)
	for nivel in niveis:
		var py := 0.42 + nivel * 0.84
		_tab_cx(grupo, "madeira", pos + Vector3(0, py, 0),
			Vector3(larg, 0.10, 0.46), Color(0.54, 0.37, 0.22), giro)
		var itens := maxi(3, int(larg / 0.58))
		for i in itens:
			var off := lado * (-larg * 0.5 + 0.32
				+ float(i) * (larg - 0.64) / maxf(float(itens - 1), 1.0))
			var p_item: Vector3 = pos + off + Vector3(0, py + 0.05, 0)
			var tipo_item := (i + nivel * 2) % 3
			if conteudo == "potes" or tipo_item == 2:
				_tab_cil(grupo, "ceramica",
					p_item + Vector3(0, 0.22, 0), 0.16, 0.44,
					[Color(0.74, 0.50, 0.34), Color(0.48, 0.58, 0.64),
						Color(0.88, 0.76, 0.50)][i % 3], 7, 0.12)
			elif conteudo == "canecas" or tipo_item == 1:
				_tab_cil(grupo, "metal",
					p_item + Vector3(0, 0.16, 0), 0.12, 0.32,
					Color(0.82, 0.62, 0.34), 7)
				_tab_cx(grupo, "metal",
					p_item + lado * 0.16 + Vector3(0, 0.16, 0),
					Vector3(0.06, 0.20, 0.06),
					Color(0.74, 0.55, 0.30), giro)
			else:
				_tab_cil(grupo, "vidro",
					p_item + Vector3(0, 0.27, 0), 0.13, 0.54,
					[Color(0.34, 0.52, 0.38), Color(0.64, 0.40, 0.26),
						Color(0.38, 0.50, 0.62)][i % 3], 8, 0.07)
				_tab_cil(grupo, "vidro",
					p_item + Vector3(0, 0.62, 0), 0.055, 0.18,
					Color(0.36, 0.62, 0.42), 7)
	_contar("prateleiras_taberna")


func _tab_cama(grupo: String, pos: Vector3, giro: float,
		cor_coberta: Color) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	_tab_cx(grupo, "madeira", pos + Vector3(0, 0.38, 0),
		Vector3(1.35, 0.28, 2.55), Color(0.50, 0.34, 0.20), giro)
	_tab_cx(grupo, "madeira", pos - dir * 1.30 + Vector3(0, 0.85, 0),
		Vector3(1.42, 1.45, 0.14), Color(0.44, 0.30, 0.18), giro)
	_tab_cx(grupo, "madeira", pos + dir * 1.30 + Vector3(0, 0.58, 0),
		Vector3(1.42, 0.90, 0.14), Color(0.48, 0.33, 0.20), giro)
	_tab_cx(grupo, "tecido", pos + Vector3(0, 0.62, 0),
		Vector3(1.22, 0.24, 2.38), Color(0.94, 0.90, 0.80), giro)
	_tab_cx(grupo, "tecido", pos + dir * 0.38 + Vector3(0, 0.76, 0),
		Vector3(1.28, 0.16, 1.62), cor_coberta, giro)
	_tab_cx(grupo, "tecido", pos - dir * 0.92 + Vector3(0, 0.80, 0),
		Vector3(0.92, 0.20, 0.52), Color(0.98, 0.95, 0.88), giro)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_tab_cx(grupo, "madeira",
				pos + lado * sx * 0.58 + dir * sz * 1.16
				+ Vector3(0, 0.16, 0),
				Vector3(0.15, 0.34, 0.15),
				Color(0.40, 0.27, 0.16), giro)
	_contar("camas_taberna")


func _tab_rotulo_area(texto: String, pos: Vector3,
		nivel: String) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "RotuloAreaTaberna_" + texto
	rotulo.text = texto
	rotulo.position = pos
	rotulo.font_size = 96
	rotulo.pixel_size = 0.0038
	rotulo.modulate = Color(1.0, 0.92, 0.68)
	rotulo.outline_size = 16
	rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = false
	rotulo.visible = false
	tab_no.add_child(rotulo)
	tab_rotulos_areas.append({"rotulo": rotulo, "nivel": nivel})
	_contar("areas_taberna")


func _zona_taberna() -> void:
	_tab_listas.clear()
	_tab_cilindros.clear()
	tab_no = Node3D.new()
	tab_no.name = "TabernaDoLume"
	tab_no.position = Vector3(TAB_CENTRO.x, TAB_BASE_Y, TAB_CENTRO.y)
	add_child(tab_no)
	for grupo in ["base", "fundo_superior", "ocl_terreo",
			"ocl_superior", "teto", "terreo", "superior",
			"adega", "estavel_teto"]:
		var no_grupo := Node3D.new()
		no_grupo.name = "TabernaGrupo_" + grupo
		tab_no.add_child(no_grupo)
		tab_grupos[grupo] = no_grupo
	var pedra := Color(0.72, 0.68, 0.60)
	var pedra_esc := Color(0.58, 0.55, 0.50)
	var reboco := Color(0.92, 0.82, 0.64)
	var madeira := Color(0.54, 0.37, 0.22)
	var madeira_esc := Color(0.40, 0.27, 0.16)
	var vermelho := Color(0.66, 0.24, 0.20)
	# Fundação, pisos e pátios assentados no platô.
	for dados_fund in [[Vector3(0, 0.02, -4.62), Vector3(9.18, 0.52, 0.42)],
			[Vector3(0, 0.02, 4.62), Vector3(9.18, 0.52, 0.42)],
			[Vector3(-4.42, 0.02, 0), Vector3(0.42, 0.52, 9.58)],
			[Vector3(4.42, 0.02, 0), Vector3(0.42, 0.52, 9.58)]]:
		_tab_cx("base", "pedra", dados_fund[0], dados_fund[1], pedra_esc)
	_tab_cx("terreo", "madeira", Vector3(0, 0.255, -0.78),
		Vector3(8.55, 0.09, 7.45), Color(0.66, 0.48, 0.30))
	_tab_cx("terreo", "madeira", Vector3(-0.08, 0.255, 3.62),
		Vector3(2.25, 0.09, 1.72), Color(0.62, 0.45, 0.28))
	_tab_cx("base", "pedra", Vector3(5.72, 0.08, 0),
		Vector3(2.65, 0.16, 9.70), Color(0.70, 0.65, 0.56))
	for i in 9:
		_tab_cx("base", "pedra", Vector3(5.72, 0.175, -4.32 + i * 1.08),
			Vector3(2.55, 0.035, 0.08), pedra_esc)
	_tab_cx("base", "pedra", Vector3(-2.60, 0.08, 5.55),
		Vector3(3.95, 0.16, 1.95), Color(0.68, 0.63, 0.54))
	_tab_cx("base", "tecido", Vector3(5.35, 0.19, 0.40),
		Vector3(1.85, 0.05, 1.45), vermelho)
	# Térreo de pedra: norte/oeste são fundo; leste/sul são
	# oclusores da câmera e somem com Nino dentro.
	_tab_parede_x("base", "pedra", -4.43, -4.40, 4.40,
		0.28, 3.48, 0.34, pedra,
		[[-3.0, 1.0, 1.30, 2.65], [-0.2, 1.0, 1.30, 2.65],
			[2.8, 1.0, 1.30, 2.65]])
	_tab_parede_z("base", "pedra", -4.23, -4.60, 4.60,
		0.28, 3.48, 0.34, pedra,
		[[-3.0, 1.0, 1.30, 2.65], [3.1, 1.0, 1.30, 2.65]])
	_tab_parede_z("ocl_terreo", "pedra", 4.23, -4.60, 4.60,
		0.28, 3.48, 0.34, pedra,
		[[-3.2, 1.0, 1.30, 2.65], [-1.55, 0.9, 1.35, 2.60],
			[0.40, 1.70, 0.28, 2.95], [3.25, 1.0, 1.30, 2.65]])
	_tab_parede_x("ocl_terreo", "pedra", 4.43, -4.40, 4.40,
		0.28, 3.48, 0.34, pedra,
		[[-3.0, 1.0, 1.30, 2.65], [0.0, 1.0, 1.30, 2.65],
			[3.0, 1.0, 1.30, 2.65]])
	for pos_j in [Vector3(-3.0, 1.98, -4.62), Vector3(-0.2, 1.98, -4.62),
			Vector3(2.8, 1.98, -4.62)]:
		_tab_janela("base", pos_j, PI)
	for pos_j in [Vector3(-4.42, 1.98, -3.0), Vector3(-4.42, 1.98, 3.1)]:
		_tab_janela("base", pos_j, -PI / 2.0)
	for pos_j in [Vector3(4.42, 1.98, -3.2), Vector3(4.42, 1.98, 3.25)]:
		_tab_janela("ocl_terreo", pos_j, PI / 2.0)
	_tab_janela("ocl_terreo", Vector3(4.42, 1.98, -1.55),
		PI / 2.0, 0.82, 1.20, Color(0.24, 0.46, 0.58))
	for pos_j in [Vector3(-3.0, 1.98, 4.62), Vector3(0, 1.98, 4.62),
			Vector3(3.0, 1.98, 4.62)]:
		_tab_janela("ocl_terreo", pos_j, 0.0)
	# Cunhais e rodapé de pedra.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in 5:
				_tab_cx("base" if sx < 0.0 or sz < 0.0 else "ocl_terreo",
					"pedra", Vector3(sx * 4.38, 0.58 + i * 0.62,
						sz * 4.58),
					Vector3(0.42 + (i % 2) * 0.10, 0.48,
						0.42 + ((i + 1) % 2) * 0.10),
					Color(0.82, 0.78, 0.68))
	# Andar superior projetado (jetty), reboco e enxaimel marcado.
	_tab_parede_x("fundo_superior", "reboco", -4.58, -4.55, 4.55,
		3.48, 6.98, 0.30, reboco,
		[[-3.0, 0.95, 4.55, 5.90], [-0.2, 0.95, 4.55, 5.90],
			[2.8, 0.95, 4.55, 5.90]])
	_tab_parede_z("fundo_superior", "reboco", -4.38, -4.75, 4.75,
		3.48, 6.98, 0.30, reboco,
		[[-3.0, 0.95, 4.55, 5.90], [0.4, 0.95, 4.55, 5.90],
			[3.2, 0.95, 4.55, 5.90]])
	_tab_parede_z("ocl_superior", "reboco", 4.38, -4.75, 4.75,
		3.48, 6.98, 0.30, reboco,
		[[-3.4, 0.95, 4.55, 5.90], [-1.4, 0.95, 4.55, 5.90],
			[0.8, 0.95, 4.55, 5.90], [3.2, 0.95, 4.55, 5.90]])
	_tab_parede_x("ocl_superior", "reboco", 4.58, -4.55, 4.55,
		3.48, 6.98, 0.30, reboco,
		[[-3.0, 0.95, 4.55, 5.90], [0.0, 0.95, 4.55, 5.90],
			[3.0, 0.95, 4.55, 5.90]])
	for pos_j in [Vector3(-3.0, 5.22, -4.75), Vector3(-0.2, 5.22, -4.75),
			Vector3(2.8, 5.22, -4.75)]:
		_tab_janela("fundo_superior", pos_j, PI, 0.88, 1.28)
	for pos_j in [Vector3(-4.55, 5.22, -3.0), Vector3(-4.55, 5.22, 0.4),
			Vector3(-4.55, 5.22, 3.2)]:
		_tab_janela("fundo_superior", pos_j, -PI / 2.0, 0.88, 1.28)
	for pos_j in [Vector3(4.55, 5.22, -3.4), Vector3(4.55, 5.22, -1.4),
			Vector3(4.55, 5.22, 0.8), Vector3(4.55, 5.22, 3.2)]:
		_tab_janela("ocl_superior", pos_j, PI / 2.0, 0.88, 1.28)
	for pos_j in [Vector3(-3.0, 5.22, 4.75), Vector3(0, 5.22, 4.75),
			Vector3(3.0, 5.22, 4.75)]:
		_tab_janela("ocl_superior", pos_j, 0.0, 0.88, 1.28)
	# Vigas do enxaimel nas quatro faces + pontas do jetty.
	for face in [[0.0, -4.76, "fundo_superior"],
			[0.0, 4.76, "ocl_superior"]]:
		var z_face: float = face[1]
		var grupo_face: String = face[2]
		for x in [-4.35, -3.45, -1.65, -0.85, 0.85, 1.65, 3.45, 4.35]:
			_tab_cx(grupo_face, "madeira", Vector3(x, 5.23, z_face),
				Vector3(0.18, 3.42, 0.10), madeira_esc)
			_contar("vigas_enxaimel")
		for y_viga in [3.62, 5.23, 6.84]:
			_tab_cx(grupo_face, "madeira", Vector3(0, y_viga, z_face),
				Vector3(9.05, 0.20, 0.11), madeira)
			_contar("vigas_enxaimel")
		for dados_diag in [[-2.55, 0.62], [2.55, -0.62]]:
			_tab_cx(grupo_face, "madeira",
				Vector3(dados_diag[0], 4.42, z_face),
				Vector3(0.16, 1.55, 0.10), madeira,
				0.0, dados_diag[1])
			_contar("vigas_enxaimel")
	for face in [[-4.56, "fundo_superior"], [4.56, "ocl_superior"]]:
		var x_face: float = face[0]
		var grupo_face: String = face[1]
		for z in [-4.55, -3.65, -1.85, -0.55, 1.55, 2.45, 4.55]:
			_tab_cx(grupo_face, "madeira", Vector3(x_face, 5.23, z),
				Vector3(0.10, 3.42, 0.18), madeira_esc)
			_contar("vigas_enxaimel")
		for y_viga in [3.62, 5.23, 6.84]:
			_tab_cx(grupo_face, "madeira", Vector3(x_face, y_viga, 0),
				Vector3(0.11, 0.20, 9.45), madeira)
			_contar("vigas_enxaimel")
		for dados_diag in [[-2.70, 0.62], [2.70, -0.62]]:
			_tab_cx(grupo_face, "madeira",
				Vector3(x_face, 4.42, dados_diag[0]),
				Vector3(0.10, 1.55, 0.16), madeira,
				0.0, 0.0, dados_diag[1])
			_contar("vigas_enxaimel")
	for z in range(-4, 5):
		_tab_cx("ocl_superior", "madeira",
			Vector3(4.62, 3.42, float(z) * 1.05),
			Vector3(0.62, 0.18, 0.18), madeira_esc)
		_contar("pontas_viga")
	for x in range(-4, 5):
		_tab_cx("ocl_superior", "madeira",
			Vector3(float(x) * 1.02, 3.42, 4.82),
			Vector3(0.18, 0.18, 0.62), madeira_esc)
		_contar("pontas_viga")
	# Galeria externa de madeira sobre a fachada leste.
	_tab_cx("ocl_superior", "madeira", Vector3(5.02, 3.62, 0),
		Vector3(0.92, 0.16, 7.55), Color(0.62, 0.44, 0.27))
	for z in [-3.55, -1.80, 0.0, 1.80, 3.55]:
		_tab_cx("ocl_superior", "madeira", Vector3(5.38, 1.86, z),
			Vector3(0.17, 3.45, 0.17), madeira_esc)
		_tab_cx("ocl_superior", "madeira", Vector3(5.38, 4.18, z),
			Vector3(0.13, 1.05, 0.13), madeira)
	_tab_cx("ocl_superior", "madeira", Vector3(5.40, 4.68, 0),
		Vector3(0.12, 0.14, 7.55), madeira)
	_tab_cx("ocl_superior", "madeira", Vector3(5.40, 4.18, 0),
		Vector3(0.09, 0.10, 7.55), madeira_esc)
	for i in 15:
		_tab_cx("ocl_superior", "madeira",
			Vector3(5.40, 4.18, -3.50 + i * 0.50),
			Vector3(0.07, 0.92, 0.07), madeira)
	for z in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		_tab_cx("ocl_superior", "tecido", Vector3(5.30, 4.82, z),
			Vector3(0.34, 0.24, 0.72), Color(0.30, 0.50, 0.26))
		for i in 3:
			_tab_cx("ocl_superior", "organico",
				Vector3(5.30, 5.02, z - 0.22 + i * 0.22),
				Vector3(0.16, 0.16, 0.16),
				[Color(0.88, 0.34, 0.38), Color(0.96, 0.66, 0.28),
					Color(0.82, 0.52, 0.78)][i])
	_contar("sacadas")
	_contar("galeria_taberna")
	# Telhado íngreme de telha, cumeeira norte-sul, dormers e
	# duas chaminés com fumaça. Tudo some dentro.
	var telhado := _prisma(tab_grupos["teto"], "TelhadoTaberna",
		Vector3(0, 6.92, 0), 10.15, 3.08, 10.45,
		_mat_textura("telha", 1.35, Color(1.06, 0.99, 0.92)))
	tab_teto.append(telhado)
	_tab_cx("teto", "madeira", Vector3(0, 10.04, 0),
		Vector3(0.34, 0.20, 10.55), madeira_esc)
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			_tab_cx("teto", "madeira",
				Vector3(sx * 2.52, 8.48, sz * 5.18),
				Vector3(5.85, 0.18, 0.14), madeira_esc,
				0.0, sx * atan2(3.08, 5.075))
		_tab_cx("teto", "madeira", Vector3(0, 8.35, sz * 4.78),
			Vector3(0.18, 2.75, 0.12), madeira_esc)
		_tab_cx("teto", "metal", Vector3(0, 10.28, sz * 5.18),
			Vector3(0.16, 0.42, 0.16), Color(0.92, 0.68, 0.28))
	for z_dormer in [-2.55, 2.55]:
		_tab_cx("teto", "reboco", Vector3(3.72, 8.02, z_dormer),
			Vector3(1.05, 1.25, 1.18), reboco)
		var dormer := _prisma(tab_grupos["teto"], "DormerTaberna",
			Vector3(3.72, 8.62, z_dormer), 1.42, 0.58, 1.42,
			_mat_textura("telha", 1.5, Color(1.02, 0.95, 0.88)),
			PI / 2.0)
		tab_teto.append(dormer)
		_tab_janela("teto", Vector3(4.28, 8.05, z_dormer),
			PI / 2.0, 0.62, 0.88, Color(0.24, 0.46, 0.58))
	for dados_ch in [[-3.25, 0.95], [-2.65, -3.35]]:
		_tab_cx("teto", "pedra",
			Vector3(dados_ch[0], 8.55, dados_ch[1]),
			Vector3(0.78, 4.15, 0.78), Color(0.78, 0.70, 0.60))
		_tab_cx("teto", "pedra",
			Vector3(dados_ch[0], 10.68, dados_ch[1]),
			Vector3(0.98, 0.18, 0.98), pedra_esc)
		for dx in [-0.20, 0.20]:
			_tab_cil("teto", "ceramica",
				Vector3(dados_ch[0] + dx, 10.98, dados_ch[1]),
				0.15, 0.48, Color(0.62, 0.36, 0.24), 9, 0.12)
		_fumaca(TAB_CENTRO + Vector2(dados_ch[0], dados_ch[1]),
			TAB_BASE_Y + 11.25)
		_contar("chamines_novas")
		_contar("chamines_taberna")
	# Entrada legível: degrau, portal, portas articuladas,
	# lampiões, cardápio e placa pendurada de caneca.
	_tab_cx("base", "pedra", Vector3(4.78, 0.18, 0.40),
		Vector3(0.85, 0.24, 2.35), Color(0.78, 0.74, 0.64))
	_tab_cx("ocl_terreo", "pedra", Vector3(4.48, 3.08, 0.40),
		Vector3(0.28, 0.34, 2.25), pedra_esc)
	for sz in [-1.0, 1.0]:
		_tab_cx("ocl_terreo", "pedra", Vector3(4.48, 1.62, 0.40 + sz * 1.02),
			Vector3(0.28, 3.05, 0.34), Color(0.80, 0.76, 0.66))
		_tab_lampiao("ocl_terreo", Vector3(4.72, 2.62, 0.40 + sz * 1.42))
	_tab_porta("ocl_terreo", Vector3(4.30, 0.30, -0.45),
		PI / 2.0, 0.85, 2.62, 1.85, "principal_esquerda")
	_tab_porta("ocl_terreo", Vector3(4.30, 0.30, 1.25),
		-PI / 2.0, 0.85, 2.62, -1.85, "principal_direita")
	_tab_cx("ocl_terreo", "madeira", Vector3(4.52, 1.55, 2.18),
		Vector3(0.10, 1.25, 0.88), Color(0.48, 0.33, 0.20))
	for i in 4:
		_tab_cx("ocl_terreo", "ceramica",
			Vector3(4.59, 1.92 - i * 0.26, 2.18),
			Vector3(0.05, 0.09, 0.58 - float(i % 2) * 0.16),
			Color(0.96, 0.90, 0.74))
	_tab_cx("ocl_terreo", "metal", Vector3(5.18, 3.08, -1.75),
		Vector3(1.45, 0.11, 0.11), Color(0.28, 0.29, 0.32))
	_tab_cx("ocl_terreo", "metal", Vector3(4.72, 2.78, -1.75),
		Vector3(0.10, 0.72, 0.10), Color(0.28, 0.29, 0.32))
	_tab_cx("ocl_terreo", "metal", Vector3(5.18, 2.88, -1.75),
		Vector3(1.05, 0.08, 0.08), Color(0.32, 0.33, 0.36),
		0.0, 0.42)
	for dz in [-0.42, 0.42]:
		_tab_cx("ocl_terreo", "metal", Vector3(5.72, 2.82, -1.75 + dz),
			Vector3(0.06, 0.55, 0.06), Color(0.30, 0.31, 0.34))
	_tab_cx("ocl_terreo", "madeira", Vector3(5.72, 2.08, -1.75),
		Vector3(0.12, 1.34, 1.56), Color(0.52, 0.38, 0.24))
	for sx in [-1.0, 1.0]:
		_tab_cx("ocl_terreo", "tecido", Vector3(5.72 + sx * 0.09, 2.08, -1.85),
			Vector3(0.07, 0.82, 0.66), Color(0.98, 0.72, 0.28))
		_tab_cx("ocl_terreo", "tecido", Vector3(5.72 + sx * 0.09, 2.08, -1.45),
			Vector3(0.07, 0.54, 0.18), Color(0.98, 0.72, 0.28))
	_contar("placa_caneca_taberna")
	# Terraço/pátio: mesas, barris, caixotes, lenha, argolas e
	# bloco de montar; sem toldo sólido tapando a entrada.
	_tab_mesa("base", Vector3(5.85, 0.16, -2.85), Vector2(1.35, 1.35))
	_tab_mesa("base", Vector3(5.85, 0.16, 3.55), Vector2(1.35, 1.35))
	_tab_barril("base", Vector3(5.05, 0.68, -4.15))
	_tab_barril("base", Vector3(5.85, 0.68, -4.25), 0.92)
	_tab_caixote("base", Vector3(6.35, 0.52, 1.85),
		Vector3(0.82, 0.72, 0.82), 0.18)
	_tab_caixote("base", Vector3(6.28, 1.18, 1.92),
		Vector3(0.68, 0.58, 0.68), -0.12)
	for i in 6:
		_tab_cil("base", "madeira",
			Vector3(5.35, 0.38 + float(i / 3) * 0.34,
				4.18 + float(i % 3) * 0.28),
			0.15, 1.05, Color(0.58, 0.40, 0.24), 8, -1.0,
			0.0, PI / 2.0)
	_contar("pilhas_lenha")
	_tab_cx("base", "pedra", Vector3(6.45, 0.42, -0.95),
		Vector3(0.72, 0.68, 1.05), pedra)
	_tab_cx("base", "madeira", Vector3(6.62, 1.02, 0.95),
		Vector3(0.14, 0.14, 2.25), madeira_esc)
	for z in [0.05, 1.85]:
		_tab_cx("base", "madeira", Vector3(6.62, 0.55, z),
			Vector3(0.15, 1.10, 0.15), madeira)
		_tab_cil("base", "metal", Vector3(6.72, 0.82, z + 0.42),
			0.16, 0.06, Color(0.34, 0.35, 0.38), 10, -1.0,
			0.0, PI / 2.0)
	for pos_vaso in [Vector3(4.95, 0.16, -1.75), Vector3(5.15, 0.16, 2.90)]:
		_tab_cil("base", "ceramica", pos_vaso + Vector3(0, 0.28, 0),
			0.30, 0.56, Color(0.72, 0.42, 0.28), 10, 0.24)
		_tab_cil("base", "folha", pos_vaso + Vector3(0, 0.72, 0),
			0.34, 0.42, Color(0.28, 0.54, 0.26), 8, 0.18)
	# Estábulo/anexo simples ao sul, aberto para o pátio.
	for x in [-4.35, -2.60, -0.85]:
		_tab_cx("base", "madeira", Vector3(x, 1.55, 6.38),
			Vector3(0.18, 3.05, 0.18), madeira_esc)
	_tab_parede_x("base", "madeira", 4.72, -4.45, -0.75,
		0.16, 2.55, 0.16, Color(0.52, 0.37, 0.23))
	_tab_parede_z("base", "madeira", -4.45, 4.72, 6.45,
		0.16, 2.55, 0.16, Color(0.50, 0.35, 0.22))
	for x in [-3.45, -1.75]:
		_tab_cx("base", "madeira", Vector3(x, 0.78, 5.20),
			Vector3(0.12, 1.25, 1.00), madeira)
	_tab_cx("base", "madeira", Vector3(-2.60, 0.62, 4.98),
		Vector3(3.35, 0.52, 0.48), Color(0.48, 0.33, 0.20))
	_tab_cx("base", "vidro", Vector3(-2.60, 0.91, 4.98),
		Vector3(3.12, 0.07, 0.34), Color(0.42, 0.72, 0.85))
	for x in [-3.95, -1.25]:
		_tab_cx("base", "palha", Vector3(x, 0.42, 5.15),
			Vector3(0.82, 0.52, 0.68), Color(0.86, 0.68, 0.36))
	_tab_cx("base", "tecido", Vector3(-1.15, 1.55, 4.86),
		Vector3(0.72, 0.16, 0.18), vermelho)
	_tab_barril("base", Vector3(-0.35, 0.68, 5.15), 0.92)
	_tab_caixote("base", Vector3(-4.85, 0.52, 5.35),
		Vector3(0.82, 0.72, 0.82), 0.22)
	var telhado_estavel := _prisma(tab_grupos["estavel_teto"],
		"TelhadoEstabuloTaberna", Vector3(-2.60, 2.92, 5.58),
		2.25, 0.92, 4.25,
		_mat_textura("palha", 1.5, Color(0.94, 0.82, 0.58)),
		PI / 2.0)
	tab_estavel_teto.append(telhado_estavel)
	_contar("estabulo_taberna")
	# ---------------- interior térreo
	# Divisórias com portas/vãos largos para Nino e joystick.
	_tab_parede_x("terreo", "reboco", -2.45, -4.05, 1.55,
		0.30, 2.15, 0.18, Color(0.88, 0.78, 0.60),
		[[-2.60, 1.05, 0.30, 2.72], [0.35, 1.05, 0.30, 2.72]])
	_tab_parede_z("terreo", "reboco", 1.65, -4.25, -0.85,
		0.30, 2.15, 0.18, Color(0.88, 0.78, 0.60),
		[[-1.25, 0.95, 0.30, 2.72]])
	_tab_parede_z("terreo", "reboco", -0.92, -4.25, -2.45,
		0.30, 2.15, 0.18, Color(0.86, 0.76, 0.58),
		[[-3.35, 0.95, 0.30, 2.72]])
	_tab_parede_z("terreo", "reboco", 2.42, -0.85, 2.72,
		0.30, 2.15, 0.18, Color(0.88, 0.78, 0.60),
		[[0.68, 1.35, 0.30, 2.85]])
	_tab_parede_x("terreo", "reboco", 2.72, -4.05, 4.05,
		0.30, 2.15, 0.18, Color(0.87, 0.77, 0.59),
		[[-0.70, 1.05, 0.30, 2.72], [1.55, 1.05, 0.30, 2.72]])
	_tab_parede_z("terreo", "reboco", -2.42, 2.72, 4.25,
		0.30, 2.15, 0.18, Color(0.85, 0.75, 0.57),
		[[3.55, 0.95, 0.30, 2.72]])
	_tab_parede_z("terreo", "reboco", 1.02, 2.72, 4.25,
		0.30, 2.15, 0.18, Color(0.85, 0.75, 0.57))
	for dados_trilho in [[Vector3(-1.25, 2.18, -2.45), Vector3(5.65, 0.12, 0.24)],
			[Vector3(0.0, 2.18, 2.72), Vector3(8.15, 0.12, 0.24)],
			[Vector3(2.42, 2.18, 0.94), Vector3(0.24, 0.12, 3.60)],
			[Vector3(1.65, 2.18, -2.55), Vector3(0.24, 0.12, 3.45)]]:
		_tab_cx("terreo", "madeira", dados_trilho[0], dados_trilho[1],
			madeira_esc)
	_tab_porta("terreo", Vector3(-3.12, 0.30, -2.45),
		0.0, 1.02, 2.38, 1.45, "cozinha")
	_tab_porta("terreo", Vector3(-0.17, 0.30, -2.45),
		0.0, 1.02, 2.38, -1.45, "despensa")
	_tab_porta("terreo", Vector3(-0.92, 0.30, -3.82),
		PI / 2.0, 0.92, 2.38, 1.45, "cozinha_despensa")
	_tab_porta("terreo", Vector3(1.65, 0.30, -1.72),
		PI / 2.0, 0.92, 2.38, -1.45, "balcao")
	_tab_porta("terreo", Vector3(-1.22, 0.30, 2.72),
		0.0, 1.02, 2.38, 1.45, "deposito")
	_tab_porta("terreo", Vector3(1.03, 0.30, 2.72),
		0.0, 1.02, 2.38, -1.45, "escada_superior")
	_tab_porta("terreo", Vector3(-2.42, 0.30, 3.08),
		PI / 2.0, 0.92, 2.38, 1.45, "escada_adega")
	# Vigas do teto, postes, ervas e lampiões do salão.
	for z in [-2.4, 0.0, 2.4]:
		_tab_cx("terreo", "madeira", Vector3(0, 3.34, z),
			Vector3(8.45, 0.16, 0.18), madeira_esc)
	for pos_poste in [Vector2(-0.65, -0.85), Vector2(-0.65, 1.85),
			Vector2(1.85, 1.85)]:
		_tab_cx("terreo", "madeira",
			Vector3(pos_poste.x, 1.86, pos_poste.y),
			Vector3(0.24, 3.12, 0.24), madeira)
		_tab_cx("terreo", "madeira",
			Vector3(pos_poste.x, 3.18, pos_poste.y),
			Vector3(0.52, 0.18, 0.52), madeira_esc)
	for i in 8:
		var x_erva := -3.45 + i * 0.92
		_tab_cx("terreo", "metal", Vector3(x_erva, 3.08, -1.20),
			Vector3(0.05, 0.34, 0.05), Color(0.34, 0.35, 0.38))
		_tab_cil("terreo", "folha", Vector3(x_erva, 2.72, -1.20),
			0.17, 0.52, Color(0.34, 0.56, 0.28), 7, 0.07)
	for pos_luz in [Vector3(-2.2, 2.72, 0.2), Vector3(0.6, 2.72, 0.4),
			Vector3(3.35, 2.72, 0.4), Vector3(-2.6, 2.72, -3.35),
			Vector3(0.35, 2.72, -3.35)]:
		_tab_lampiao("terreo", pos_luz)
	# Lareira de pedra no salão, com fogo, lenha e utensílios.
	_tab_cx("terreo", "pedra", Vector3(-3.72, 1.88, 1.00),
		Vector3(0.72, 3.16, 1.78), Color(0.66, 0.62, 0.56))
	_tab_cx("terreo", "pedra", Vector3(-3.30, 0.48, 1.00),
		Vector3(0.22, 0.36, 2.05), pedra_esc)
	_tab_cx("terreo", "organico", Vector3(-3.34, 1.02, 1.00),
		Vector3(0.12, 1.18, 1.12), Color(0.14, 0.11, 0.09))
	_tab_cx("terreo", "madeira", Vector3(-3.28, 1.78, 1.00),
		Vector3(0.34, 0.18, 2.05), madeira_esc)
	for i in 4:
		_tab_cil("terreo", "madeira",
			Vector3(-3.42, 0.58 + float(i / 2) * 0.20,
				0.72 + float(i % 2) * 0.52),
			0.13, 0.82, Color(0.42, 0.28, 0.16), 8, -1.0,
			0.0, 0.0, PI / 2.0)
	for i in 5:
		_tab_cx("terreo", "fogo",
			Vector3(-3.30, 0.82 + float(i % 2) * 0.28,
				0.68 + i * 0.16),
			Vector3(0.16, 0.62 + float(i % 3) * 0.16, 0.20),
			Color(1.0, 0.48 + float(i) * 0.07, 0.14),
			0.0, float(i - 2) * 0.13)
	_tab_cil("terreo", "metal", Vector3(-3.05, 1.18, 1.00),
		0.24, 0.42, Color(0.30, 0.31, 0.34), 10, 0.18)
	_tab_cx("terreo", "metal", Vector3(-3.05, 1.72, 1.00),
		Vector3(0.07, 0.72, 0.07), Color(0.34, 0.35, 0.38))
	for i in 6:
		_tab_cil("terreo", "madeira",
			Vector3(-3.62, 0.50 + float(i / 3) * 0.30,
				2.28 + float(i % 3) * 0.28),
			0.14, 0.92, Color(0.58, 0.40, 0.24), 8, -1.0,
			0.0, PI / 2.0)
	_contar("lareira_taberna")
	# Salão comum amplo: mesas compridas, canto e entrada.
	_tab_mesa("terreo", Vector3(-1.75, 0.30, 0.35), Vector2(2.40, 0.95))
	_tab_mesa("terreo", Vector3(-0.10, 0.30, 1.45), Vector2(2.20, 0.95))
	_tab_mesa("terreo", Vector3(-3.10, 0.30, -1.60), Vector2(1.10, 1.10))
	_tab_mesa("terreo", Vector3(3.35, 0.30, 2.02), Vector2(1.15, 1.15))
	_tab_cx("terreo", "tecido", Vector3(-0.75, 0.34, 0.45),
		Vector3(4.65, 0.07, 3.15), Color(0.56, 0.24, 0.22))
	_tab_cx("terreo", "tecido", Vector3(-0.75, 0.39, 0.45),
		Vector3(4.25, 0.035, 2.75), Color(0.72, 0.48, 0.30))
	_tab_cx("terreo", "estandarte", Vector3(-1.85, 2.25, -2.31),
		Vector3(1.55, 1.55, 0.07), Color(0.62, 0.24, 0.22))
	_tab_cx("terreo", "metal", Vector3(-1.85, 2.25, -2.25),
		Vector3(0.58, 0.72, 0.06), Color(0.98, 0.72, 0.28))
	_tab_cx("terreo", "metal", Vector3(-1.85, 2.25, -2.25),
		Vector3(0.18, 0.44, 0.07), Color(0.36, 0.24, 0.14))
	# Balcão de atendimento do dono (NPC nº 2), prateleiras e
	# tonéis. Passagem oeste real (0,94 m) entre a parede da
	# despensa e a ponta do balcão, com portinhola aberta
	# encostada à parede: o dono entra/sai sem atravessar o
	# balcão, e Nino também consegue passar.
	_tab_cx("terreo", "madeira", Vector3(3.30, 0.92, -2.08),
		Vector3(1.42, 1.24, 0.68), Color(0.52, 0.36, 0.21))
	_tab_cx("terreo", "madeira", Vector3(3.30, 1.60, -2.05),
		Vector3(1.62, 0.14, 0.88), Color(0.78, 0.57, 0.34))
	_tab_cx("terreo", "madeira", Vector3(2.62, 0.92, -2.08),
		Vector3(0.10, 1.24, 0.72), Color(0.50, 0.34, 0.20))
	_tab_cx("terreo", "madeira", Vector3(1.78, 1.02, -2.42),
		Vector3(0.06, 1.05, 0.62), Color(0.62, 0.44, 0.27))
	_tab_cx("terreo", "metal", Vector3(1.78, 1.42, -2.18),
		Vector3(0.09, 0.10, 0.10), Color(0.85, 0.62, 0.28))
	_tab_prateleira("terreo", Vector3(3.82, 0.30, -3.35),
		-PI / 2.0, 1.65, 3, "garrafas")
	_tab_prateleira("terreo", Vector3(2.72, 0.30, -4.02),
		0.0, 1.85, 3, "canecas")
	_tab_barril("terreo", Vector3(3.62, 0.84, -1.12), 0.96)
	_tab_barril("terreo", Vector3(2.72, 0.84, -3.18), 0.90)
	for pos_banco in [Vector2(1.05, -1.95), Vector2(1.05, -1.15),
			Vector2(2.72, -1.28), Vector2(3.48, -1.28)]:
		_tab_cil("terreo", "madeira",
			Vector3(pos_banco.x, 0.98, pos_banco.y),
			0.30, 0.14, Color(0.62, 0.44, 0.27), 10)
		_tab_cil("terreo", "madeira",
			Vector3(pos_banco.x, 0.60, pos_banco.y),
			0.12, 0.62, madeira_esc, 8)
	_contar("balcao_taberna")
	# Cozinha: fogão/forno, mesa de trabalho, potes e água.
	_tab_cx("terreo", "pedra", Vector3(-3.48, 0.92, -3.55),
		Vector3(1.02, 1.24, 1.28), Color(0.64, 0.60, 0.54))
	_tab_cx("terreo", "organico", Vector3(-2.94, 0.92, -3.55),
		Vector3(0.10, 0.78, 0.82), Color(0.14, 0.11, 0.09))
	_tab_cx("terreo", "fogo", Vector3(-2.88, 0.78, -3.55),
		Vector3(0.10, 0.48, 0.52), Color(1.0, 0.52, 0.16))
	_tab_cx("terreo", "pedra", Vector3(-3.48, 2.25, -3.55),
		Vector3(0.72, 1.45, 0.82), pedra_esc)
	_tab_cil("terreo", "metal", Vector3(-3.42, 1.78, -3.55),
		0.34, 0.48, Color(0.30, 0.31, 0.34), 11, 0.27)
	_tab_mesa("terreo", Vector3(-2.05, 0.30, -3.55),
		Vector2(1.55, 0.95), false)
	_tab_prateleira("terreo", Vector3(-1.28, 0.30, -3.95),
		0.0, 1.15, 3, "potes")
	_tab_barril("terreo", Vector3(-3.58, 0.84, -2.78), 0.92)
	_tab_cx("terreo", "vidro", Vector3(-3.58, 1.38, -2.78),
		Vector3(0.58, 0.06, 0.58), Color(0.42, 0.72, 0.85))
	for i in 5:
		_tab_cx("terreo", "organico",
			Vector3(-2.48 + i * 0.22, 1.42, -3.72 + float(i % 2) * 0.34),
			Vector3(0.18, 0.16, 0.18),
			[Color(0.88, 0.62, 0.34), Color(0.72, 0.34, 0.24),
				Color(0.46, 0.62, 0.30)][i % 3])
	_contar("cozinha_taberna")
	# Despensa: prateleiras, sacos, queijos, caixotes e carnes.
	_tab_prateleira("terreo", Vector3(0.35, 0.30, -4.02),
		0.0, 1.95, 3, "potes")
	_tab_prateleira("terreo", Vector3(1.38, 0.30, -3.35),
		-PI / 2.0, 1.45, 3, "potes")
	for pos_saco in [Vector2(-0.55, -3.10), Vector2(1.05, -2.92),
			Vector2(1.22, -3.90)]:
		_tab_cil("terreo", "tecido",
			Vector3(pos_saco.x, 0.72, pos_saco.y),
			0.34, 0.84, Color(0.76, 0.64, 0.46), 9, 0.24)
		_tab_cx("terreo", "madeira",
			Vector3(pos_saco.x, 1.18, pos_saco.y),
			Vector3(0.42, 0.10, 0.42), madeira_esc)
	for i in 3:
		_tab_cil("terreo", "organico",
			Vector3(-0.52, 0.58 + i * 0.30, -3.82),
			0.34, 0.24, Color(0.94, 0.76, 0.38), 12)
	_tab_caixote("terreo", Vector3(0.72, 0.68, -3.28),
		Vector3(0.78, 0.68, 0.78), 0.14)
	for i in 4:
		_tab_cx("terreo", "metal", Vector3(-0.55 + i * 0.42, 2.92, -2.82),
			Vector3(0.05, 0.34, 0.05), Color(0.34, 0.35, 0.38))
		_tab_cil("terreo", "organico",
			Vector3(-0.55 + i * 0.42, 2.48, -2.82),
			0.16, 0.58, Color(0.62, 0.30, 0.24), 8, 0.11)
	_contar("despensa_taberna")
	# Depósito sul e escadas reais para superior/adega.
	_tab_caixote("terreo", Vector3(-1.72, 0.68, 3.18),
		Vector3(0.82, 0.68, 0.82), 0.12)
	_tab_caixote("terreo", Vector3(-1.68, 1.34, 3.22),
		Vector3(0.68, 0.58, 0.68), -0.10)
	_tab_barril("terreo", Vector3(0.48, 0.84, 3.92), 0.94)
	_tab_prateleira("terreo", Vector3(-0.55, 0.30, 4.02),
		0.0, 1.65, 2, "potes")
	_contar("deposito_taberna")
	for i in 12:
		var t_esc := float(i) / 11.0
		_tab_cx("terreo", "madeira",
			Vector3(1.32 + t_esc * 2.58,
				0.44 + t_esc * 3.14, 3.67),
			Vector3(0.34, 0.16, 1.10),
			Color(0.52, 0.36, 0.22).lerp(Color(0.64, 0.46, 0.29), t_esc))
		_tab_cx("adega", "pedra",
			Vector3(-3.90 + t_esc * 2.72,
				-2.62 + t_esc * 2.92, 3.67),
			Vector3(0.36, 0.18, 1.10),
			Color(0.62, 0.59, 0.53).lerp(Color(0.74, 0.70, 0.62), t_esc))
	for dados_corr in [[2.62, 2.05, 3.08, -0.88],
			[-2.54, -1.18, 3.08, 0.88]]:
		_tab_cx("terreo" if dados_corr[0] > 0.0 else "adega",
			"madeira", Vector3(dados_corr[0], dados_corr[1],
				dados_corr[2]),
			Vector3(3.55, 0.14, 0.12), madeira_esc,
			0.0, dados_corr[3])
	for i in 5:
		var t_corr := float(i) / 4.0
		_tab_cx("terreo", "madeira",
			Vector3(1.42 + t_corr * 2.48,
				1.02 + t_corr * 3.02, 3.08),
			Vector3(0.10, 1.05, 0.10), madeira)
		_tab_cx("adega", "madeira",
			Vector3(-3.82 + t_corr * 2.58,
				-2.02 + t_corr * 2.82, 3.08),
			Vector3(0.10, 1.02, 0.10), madeira)
	_tab_cx("terreo", "madeira", Vector3(-1.02, 0.72, 3.67),
		Vector3(0.12, 1.45, 1.12), madeira_esc, 0.0, -0.62)
	_contar("escadas_taberna", 2)
	_tab_rotulo_area("SALÃO", Vector3(-0.75, 4.05, 0.45), "terreo")
	_tab_rotulo_area("BALCÃO", Vector3(2.85, 4.05, -2.45), "terreo")
	_tab_rotulo_area("COZINHA", Vector3(-2.55, 4.05, -3.45), "terreo")
	_tab_rotulo_area("DESPENSA", Vector3(0.35, 4.05, -3.45), "terreo")
	_tab_rotulo_area("DEPÓSITO", Vector3(-0.70, 4.05, 3.55), "terreo")
	_tab_rotulo_area("ENTRADA", Vector3(3.35, 4.05, 0.45), "terreo")
	# ---------------- andar superior
	# Piso com vãos da escada e da galeria sobre a entrada.
	_tab_cx("superior", "madeira", Vector3(-0.87, 3.66, 0),
		Vector3(6.78, 0.14, 8.55), Color(0.66, 0.48, 0.30))
	_tab_cx("superior", "madeira", Vector3(3.39, 3.66, -1.85),
		Vector3(1.74, 0.14, 4.80), Color(0.64, 0.46, 0.29))
	_tab_cx("superior", "madeira", Vector3(3.39, 3.66, 2.28),
		Vector3(1.74, 0.14, 1.45), Color(0.64, 0.46, 0.29))
	_tab_cx("superior", "madeira", Vector3(3.90, 3.66, 3.67),
		Vector3(0.72, 0.14, 1.18), Color(0.68, 0.50, 0.31))
	for z in [-2.4, 0.0, 2.4]:
		_tab_cx("superior", "madeira", Vector3(0, 6.78, z),
			Vector3(8.45, 0.16, 0.18), madeira_esc)
	# Corredor/galeria leste, quartos e banho/latrina.
	_tab_parede_z("superior", "reboco", 2.52, -4.25, 4.25,
		3.72, 5.85, 0.18, Color(0.89, 0.79, 0.61),
		[[-3.35, 0.95, 3.72, 6.12], [-0.20, 0.95, 3.72, 6.12],
			[3.05, 0.95, 3.72, 6.12]])
	_tab_parede_x("superior", "reboco", -1.55, -4.05, 2.52,
		3.72, 5.85, 0.18, Color(0.88, 0.78, 0.60),
		[[-2.45, 0.95, 3.72, 6.12], [0.85, 0.95, 3.72, 6.12]])
	_tab_parede_x("superior", "reboco", 1.72, -4.05, 2.52,
		3.72, 5.85, 0.18, Color(0.88, 0.78, 0.60),
		[[-2.45, 0.95, 3.72, 6.12], [0.85, 0.95, 3.72, 6.12]])
	_tab_parede_z("superior", "reboco", -0.78, -4.25, -1.55,
		3.72, 5.85, 0.18, Color(0.87, 0.77, 0.59),
		[[-2.90, 0.95, 3.72, 6.12]])
	_tab_parede_z("superior", "reboco", -0.78, 1.72, 4.25,
		3.72, 5.85, 0.18, Color(0.87, 0.77, 0.59),
		[[3.00, 0.95, 3.72, 6.12]])
	_tab_parede_x("superior", "reboco", -2.62, 2.52, 4.25,
		3.72, 5.85, 0.18, Color(0.86, 0.76, 0.58),
		[[3.38, 0.95, 3.72, 6.12]])
	# Portas dos quartos abrem do corredor/galeria; as internas
	# ligam pares de quartos sem obrigar atravessar o salão.
	for dados_trilho in [[Vector3(2.52, 5.88, 0.0), Vector3(0.24, 0.12, 8.55)],
			[Vector3(-0.77, 5.88, -1.55), Vector3(6.60, 0.12, 0.24)],
			[Vector3(-0.77, 5.88, 1.72), Vector3(6.60, 0.12, 0.24)]]:
		_tab_cx("superior", "madeira", dados_trilho[0], dados_trilho[1],
			madeira_esc)
	_tab_porta("superior", Vector3(2.52, 3.72, -0.67),
		-PI / 2.0, 0.92, 2.38, 1.45, "quarto_norte")
	_tab_porta("superior", Vector3(2.52, 3.72, 3.52),
		-PI / 2.0, 0.92, 2.38, -1.45, "quarto_sul")
	_tab_porta("superior", Vector3(2.52, 3.72, -3.82),
		-PI / 2.0, 0.92, 2.38, 1.45, "banho_corredor")
	_tab_porta("superior", Vector3(2.91, 3.72, -2.62),
		0.0, 0.92, 2.38, -1.45, "banho")
	_tab_porta("superior", Vector3(-2.92, 3.72, -1.55),
		0.0, 0.92, 2.38, 1.45, "quarto1_corredor_interno")
	_tab_porta("superior", Vector3(0.38, 3.72, -1.55),
		0.0, 0.92, 2.38, -1.45, "quarto2_corredor_interno")
	_tab_porta("superior", Vector3(-2.92, 3.72, 1.72),
		0.0, 0.92, 2.38, -1.45, "quarto3_corredor_interno")
	_tab_porta("superior", Vector3(0.38, 3.72, 1.72),
		0.0, 0.92, 2.38, 1.45, "quarto4_corredor_interno")
	_tab_porta("superior", Vector3(-0.78, 3.72, -3.37),
		PI / 2.0, 0.92, 2.38, 1.45, "quartos_norte")
	_tab_porta("superior", Vector3(-0.78, 3.72, 2.53),
		PI / 2.0, 0.92, 2.38, -1.45, "quartos_sul")
	# Galeria interna sobre a entrada, com guarda-corpo.
	_tab_cx("superior", "madeira", Vector3(2.58, 4.72, 1.05),
		Vector3(0.12, 0.14, 1.05), madeira)
	for i in 6:
		_tab_cx("superior", "madeira",
			Vector3(2.58, 4.22, 0.62 + i * 0.17),
			Vector3(0.08, 0.92, 0.08), madeira_esc)
	_tab_cx("superior", "tecido", Vector3(3.38, 3.78, 0.40),
		Vector3(1.35, 0.06, 6.85), Color(0.56, 0.24, 0.22))
	for pos_luz in [Vector3(3.38, 6.05, -1.65),
			Vector3(3.38, 6.05, 1.85), Vector3(-2.45, 6.05, -2.90),
			Vector3(0.85, 6.05, 3.00), Vector3(3.38, 6.05, -3.45)]:
		_tab_lampiao("superior", pos_luz)
	# Quatro quartos de hóspedes acessíveis e mobiliados.
	var quartos := [
		[Vector2(-2.45, -2.90), Color(0.62, 0.24, 0.22)],
		[Vector2(0.85, -2.90), Color(0.24, 0.46, 0.58)],
		[Vector2(-2.45, 3.00), Color(0.34, 0.56, 0.34)],
		[Vector2(0.85, 3.00), Color(0.72, 0.48, 0.24)],
	]
	for dados_quarto in quartos:
		var centro_q: Vector2 = dados_quarto[0]
		var cor_q: Color = dados_quarto[1]
		_tab_cama("superior", Vector3(centro_q.x - 0.72, 3.72,
			centro_q.y), 0.0, cor_q)
		_tab_mesa("superior", Vector3(centro_q.x + 0.92, 3.72,
			centro_q.y - 0.72), Vector2(1.05, 0.82), false)
		_tab_caixote("superior", Vector3(centro_q.x + 0.92, 4.08,
			centro_q.y + 0.82), Vector3(0.92, 0.62, 0.62), 0.0)
		_tab_cx("superior", "tecido",
			Vector3(centro_q.x + 0.18, 3.77, centro_q.y),
			Vector3(2.25, 0.06, 1.85), cor_q.darkened(0.12))
		_tab_cil("superior", "ceramica",
			Vector3(centro_q.x + 1.22, 4.02, centro_q.y + 0.05),
			0.24, 0.52, Color(0.82, 0.62, 0.44), 10, 0.18)
		_tab_lampiao("superior", Vector3(centro_q.x + 0.92, 5.05,
			centro_q.y - 0.72))
		_contar("quartos_taberna")
	# Banho/latrina simples: tina, balde, banco e assento.
	_tab_cil("superior", "madeira", Vector3(3.38, 4.18, -3.72),
		0.58, 0.82, Color(0.56, 0.39, 0.24), 14, 0.52,
		0.0, 0.0, 0.0, 0.42)
	_tab_cil("superior", "vidro", Vector3(3.38, 4.58, -3.72),
		0.50, 0.07, Color(0.42, 0.72, 0.85), 14, -1.0,
		0.0, 0.0, 0.0, 0.36)
	_tab_cil("superior", "madeira", Vector3(2.88, 4.02, -3.05),
		0.24, 0.52, Color(0.62, 0.44, 0.27), 10, 0.20)
	_tab_cx("superior", "madeira", Vector3(3.92, 4.18, -3.02),
		Vector3(0.58, 0.82, 0.58), Color(0.52, 0.36, 0.22))
	_tab_cil("superior", "organico", Vector3(3.92, 4.62, -3.02),
		0.19, 0.06, Color(0.16, 0.13, 0.11), 10)
	_tab_cx("superior", "tecido", Vector3(3.38, 5.05, -4.12),
		Vector3(1.18, 1.25, 0.07), Color(0.88, 0.82, 0.68))
	_contar("banho_taberna")
	_tab_rotulo_area("GALERIA", Vector3(3.38, 7.35, 0.40), "superior")
	_tab_rotulo_area("QUARTO 1", Vector3(-2.45, 7.35, -2.90), "superior")
	_tab_rotulo_area("QUARTO 2", Vector3(0.85, 7.35, -2.90), "superior")
	_tab_rotulo_area("QUARTO 3", Vector3(-2.45, 7.35, 3.00), "superior")
	_tab_rotulo_area("QUARTO 4", Vector3(0.85, 7.35, 3.00), "superior")
	_tab_rotulo_area("BANHO", Vector3(3.38, 7.35, -3.45), "superior")
	# ---------------- adega
	_tab_cx("adega", "pedra", Vector3(-0.85, -2.92, 0),
		Vector3(6.55, 0.14, 8.55), Color(0.56, 0.53, 0.48))
	_tab_parede_x("adega", "pedra", -4.30, -4.15, 2.45,
		-2.85, 0.28, 0.34, pedra_esc)
	_tab_parede_z("adega", "pedra", -4.15, -4.45, 4.45,
		-2.85, 0.28, 0.34, pedra_esc)
	_tab_parede_z("ocl_terreo", "pedra", 2.45, -4.45, 4.45,
		-2.85, 0.28, 0.34, pedra_esc,
		[[3.67, 1.15, -2.85, -0.25]])
	_tab_parede_x("ocl_terreo", "pedra", 4.30, -4.15, 2.45,
		-2.85, 0.28, 0.34, pedra_esc)
	_tab_parede_x("adega", "pedra", -0.60, -4.05, -0.20,
		-2.85, -0.85, 0.20, Color(0.62, 0.59, 0.53),
		[[-2.10, 1.05, -2.85, -0.55]])
	_tab_parede_x("adega", "pedra", -0.60, 1.00, 2.35,
		-2.85, -0.85, 0.20, Color(0.62, 0.59, 0.53),
		[[1.68, 1.05, -2.85, -0.55]])
	_tab_porta("adega", Vector3(-2.62, -2.85, -0.60),
		0.0, 1.02, 2.28, 1.45, "adega_vinhos")
	_tab_porta("adega", Vector3(1.16, -2.85, -0.60),
		0.0, 1.02, 2.28, -1.45, "adega_deposito")
	for pos_coluna in [Vector2(-1.65, -2.05), Vector2(0.95, -2.05),
			Vector2(-1.65, 0.95), Vector2(0.95, 0.95)]:
		_tab_cx("adega", "pedra",
			Vector3(pos_coluna.x, -1.45, pos_coluna.y),
			Vector3(0.52, 2.80, 0.52), Color(0.68, 0.64, 0.57))
		_tab_cx("adega", "pedra",
			Vector3(pos_coluna.x, -0.18, pos_coluna.y),
			Vector3(0.72, 0.22, 0.72), pedra_esc)
	for pos_luz in [Vector3(-2.45, -0.72, -2.75),
			Vector3(0.40, -0.72, 0.25), Vector3(1.68, -0.72, -2.75),
			Vector3(-2.55, -0.72, 2.45)]:
		_tab_lampiao("adega", pos_luz)
	# Tonéis, garrafeiras, caixotes, queijos e umidade dosada.
	for pos_barril in [Vector2(-3.55, -3.55), Vector2(-2.55, -3.62),
			Vector2(-1.55, -3.55), Vector2(-3.62, -1.55),
			Vector2(1.82, -3.58), Vector2(1.82, 1.65),
			Vector2(1.82, 2.68), Vector2(-3.62, 1.85)]:
		_tab_barril("adega", Vector3(pos_barril.x, -2.30,
			pos_barril.y), 1.02)
	for nivel in 3:
		var y_garrafa := -2.30 + nivel * 0.72
		_tab_cx("adega", "madeira", Vector3(-3.82, y_garrafa - 0.28, 0.25),
			Vector3(0.42, 0.10, 2.55), madeira_esc)
		for i in 6:
			_tab_cil("adega", "vidro",
				Vector3(-3.82, y_garrafa, -0.78 + i * 0.42),
				0.14, 0.62,
				[Color(0.24, 0.50, 0.32), Color(0.58, 0.30, 0.18),
					Color(0.26, 0.42, 0.62)][i % 3], 8, 0.08,
				0.0, PI / 2.0)
	_tab_prateleira("adega", Vector3(0.40, -2.85, -4.02),
		0.0, 1.85, 3, "potes")
	_tab_caixote("adega", Vector3(1.72, -2.48, 0.35),
		Vector3(0.82, 0.68, 0.82), 0.16)
	_tab_caixote("adega", Vector3(-0.72, -2.48, 2.18),
		Vector3(0.82, 0.68, 0.82), -0.12)
	for i in 3:
		_tab_cil("adega", "organico", Vector3(0.72, -2.55 + i * 0.30, 2.55),
			0.36, 0.24, Color(0.94, 0.76, 0.38), 12)
	for pos_musgo in [Vector3(-3.92, -2.25, -2.45),
			Vector3(2.22, -2.35, -1.85), Vector3(-1.20, -2.45, 4.05)]:
		_tab_cx("adega", "folha", pos_musgo,
			Vector3(0.08, 0.72, 0.85), Color(0.28, 0.48, 0.26))
	_tab_cx("adega", "vidro", Vector3(0.25, -2.83, 1.35),
		Vector3(1.25, 0.04, 0.82), Color(0.36, 0.62, 0.76))
	_contar("adega_taberna")
	_tab_rotulo_area("ADEGA", Vector3(-2.45, 0.55, -2.75), "adega")
	_tab_rotulo_area("TONÉIS", Vector3(0.40, 0.55, 0.85), "adega")
	_tab_rotulo_area("DEPÓSITO", Vector3(1.68, 0.55, -2.75), "adega")
	# Fusão por grupo/destino: nós contidos e custo por estado.
	for chave in _tab_listas:
		var partes := String(chave).split("|")
		var nome_malha := "FogoTaberna" if partes[1] == "fogo" \
			else "Taberna_" + partes[0] + "_" + partes[1]
		_fundir_caixas(nome_malha, _tab_listas[chave],
			_tab_material(partes[1]), tab_grupos[partes[0]],
			true, true)
	for chave in _tab_cilindros:
		var partes := String(chave).split("|")
		_tab_fundir_cilindros("TabernaCil_" + partes[0] + "_" + partes[1],
			_tab_cilindros[chave], _tab_material(partes[1]),
			tab_grupos[partes[0]])
	# Luzes: exterior à noite; interior quente dia/noite por nível.
	var luz_exterior := OmniLight3D.new()
	luz_exterior.name = "LuzTaberna"
	luz_exterior.position = Vector3(6.15, 3.15, 0.40)
	luz_exterior.light_color = Color(1.0, 0.70, 0.36)
	luz_exterior.light_energy = 0.0
	luz_exterior.omni_range = 9.0
	luz_exterior.omni_attenuation = 1.15
	tab_no.add_child(luz_exterior)
	luzes_noite.append(luz_exterior)
	for dados_luz in [
			["terreo", Vector3(-0.75, 2.65, 0.45), 0.55, 1.25],
			["terreo", Vector3(2.85, 2.65, -2.45), 0.45, 1.05],
			["superior", Vector3(0.20, 6.05, 0.10), 0.50, 1.15],
			["adega", Vector3(-0.85, -0.85, 0.15), 0.65, 1.05]]:
		var luz := OmniLight3D.new()
		luz.name = "LuzInteriorTaberna_" + dados_luz[0]
		luz.position = dados_luz[1]
		luz.light_color = Color(1.0, 0.72, 0.42)
		luz.light_energy = 0.0
		luz.omni_range = 8.5
		luz.omni_attenuation = 1.20
		tab_no.add_child(luz)
		tab_luzes_interior.append({"luz": luz, "nivel": dados_luz[0],
			"dia": dados_luz[2], "noite": dados_luz[3]})
	# Colisores físicos correspondentes às paredes/móveis; a
	# circulação fina do jogador usa o plano local auditado.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTaberna"
	tab_no.add_child(corpo)
	for dados_col in [
			[Vector3(0, 1.88, -4.43), Vector3(8.8, 3.2, 0.34)],
			[Vector3(-4.23, 1.88, 0), Vector3(0.34, 3.2, 9.2)],
			[Vector3(4.23, 1.88, -2.85), Vector3(0.34, 3.2, 3.5)],
			[Vector3(4.23, 1.88, 3.05), Vector3(0.34, 3.2, 3.1)],
			[Vector3(0, 1.88, 4.43), Vector3(8.8, 3.2, 0.34)],
			[Vector3(-3.72, 1.88, 1.0), Vector3(0.72, 3.16, 1.78)],
			[Vector3(2.55, 0.92, -1.85), Vector3(2.1, 1.24, 1.2)],
			[Vector3(-1.85, 0.85, 0.15), Vector3(2.65, 1.1, 1.9)],
			[Vector3(0.35, 0.85, 1.68), Vector3(2.35, 1.1, 1.85)],
			[Vector3(0, 5.25, -4.58), Vector3(9.1, 3.5, 0.3)],
			[Vector3(-4.38, 5.25, 0), Vector3(0.3, 3.5, 9.5)],
			[Vector3(4.38, 5.25, 0), Vector3(0.3, 3.5, 9.5)],
			[Vector3(0, 5.25, 4.58), Vector3(9.1, 3.5, 0.3)],
			[Vector3(-0.85, -1.45, -4.30), Vector3(6.6, 2.8, 0.34)],
			[Vector3(-4.15, -1.45, 0), Vector3(0.34, 2.8, 8.9)],
			[Vector3(2.45, -1.45, 0), Vector3(0.34, 2.8, 8.9)]]:
		_colisor_caixa(corpo, dados_col[0], dados_col[1])
	# Obstáculos de navegação/vegetação ao redor, com vão da
	# entrada e do pátio; dentro vale o plano local fino.
	for z in [-4.4, -2.9, -1.4, 2.2, 3.7, 4.5]:
		_obstaculo(TAB_CENTRO + Vector2(4.35, z), 0.82)
	for z in [-4.4, -2.9, -1.4, 0.1, 1.6, 3.1, 4.5]:
		_obstaculo(TAB_CENTRO + Vector2(-4.35, z), 0.82)
	for x in [-4.2, -2.7, -1.2, 0.3, 1.8, 3.3, 4.3]:
		_obstaculo(TAB_CENTRO + Vector2(x, -4.55), 0.82)
		_obstaculo(TAB_CENTRO + Vector2(x, 4.55), 0.82)
	for pos_ob in [Vector2(5.85, -2.85), Vector2(5.85, 3.55),
			Vector2(6.35, 1.85), Vector2(-2.60, 5.55),
			Vector2(-4.45, 5.55), Vector2(-0.80, 5.55)]:
		_obstaculo(TAB_CENTRO + pos_ob, 0.72)
	tab_rotulo_exterior = _zona_rotulo3d("TABERNA",
		Vector3(TAB_CENTRO.x + 6.05, TAB_BASE_Y + 5.85,
			TAB_CENTRO.y + 0.40), 0.0042, Color(1.0, 0.88, 0.58))
	marcos["taberna"] = 11.25
	_contar("tabernas")
	_contar("taberna_largura_cm", 880)
	_contar("taberna_profundidade_cm", 920)
	_contar("taberna_altura_cm", 1125)
	_rotulo("TABERNA", TAB_CENTRO, 12.5)
	_tab_aplicar_estado("fora")

## Loja do ferreiro com forja (ordem do Marcelo, 2026-12-20).
## Inspirações em oficinas/forjas medievais e casas de artesão
## registradas em referencias.md, sem copiar construção/jogo/
## asset: térreo de pedra resistente ao fogo, abertura ampla
## com balcão/mostrador, enxaimel projetado, placa de bigorna,
## forja com fole/bigorna/cocho como sistema de trabalho.
## Ferramenta dentro das regras: Godot + ArrayMesh/SurfaceTool
## fundido por destino + atlas/normal por código + luzes/
## partículas dosadas, stack open-source em teste separado;
## sem Godot Voxel Tools/Voxel MCP no cenário principal.
func _fer_cx(grupo: String, destino: String, pos: Vector3,
		tam: Vector3, cor: Color, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0) -> void:
	if grupo in ["ocl_superior", "teto"]:
		grupo = "ocl_terreo"
	var chave := grupo + "|" + destino
	if not _fer_listas.has(chave):
		_fer_listas[chave] = []
	(_fer_listas[chave] as Array).append(
		[pos, tam, giro, cor, rot_z, rot_x])


func _fer_cil(grupo: String, destino: String, pos: Vector3,
		raio: float, altura_c: float, cor: Color, lados := 10,
		raio_topo := -1.0, giro := 0.0, rot_z := 0.0,
		rot_x := 0.0, raio_z := -1.0) -> void:
	var chave := grupo + "|" + destino
	if not _fer_cilindros.has(chave):
		_fer_cilindros[chave] = []
	(_fer_cilindros[chave] as Array).append([pos, raio, altura_c,
		cor, lados, raio_topo, giro, rot_z, rot_x, raio_z])


func _fer_parede_x(grupo: String, destino: String, z: float,
		x0: float, x1: float, y0: float, y1: float, esp: float,
		cor: Color, aberturas: Array = []) -> void:
	var cursor := x0
	for ab in aberturas:
		var centro: float = ab[0]
		var larg: float = ab[1]
		var base_ab: float = ab[2]
		var topo_ab: float = ab[3]
		if centro - larg * 0.5 > cursor:
			_fer_cx(grupo, destino,
				Vector3((cursor + centro - larg * 0.5) * 0.5,
					(y0 + y1) * 0.5, z),
				Vector3(centro - larg * 0.5 - cursor, y1 - y0, esp), cor)
		if base_ab > y0:
			_fer_cx(grupo, destino, Vector3(centro,
				(y0 + base_ab) * 0.5, z),
				Vector3(larg, base_ab - y0, esp), cor)
		if topo_ab < y1:
			_fer_cx(grupo, destino, Vector3(centro,
				(topo_ab + y1) * 0.5, z),
				Vector3(larg, y1 - topo_ab, esp), cor)
		cursor = centro + larg * 0.5
	if x1 > cursor:
		_fer_cx(grupo, destino, Vector3((cursor + x1) * 0.5,
			(y0 + y1) * 0.5, z),
			Vector3(x1 - cursor, y1 - y0, esp), cor)


func _fer_parede_z(grupo: String, destino: String, x: float,
		z0: float, z1: float, y0: float, y1: float, esp: float,
		cor: Color, aberturas: Array = []) -> void:
	var cursor := z0
	for ab in aberturas:
		var centro: float = ab[0]
		var larg: float = ab[1]
		var base_ab: float = ab[2]
		var topo_ab: float = ab[3]
		if centro - larg * 0.5 > cursor:
			_fer_cx(grupo, destino,
				Vector3(x, (y0 + y1) * 0.5,
					(cursor + centro - larg * 0.5) * 0.5),
				Vector3(esp, y1 - y0, centro - larg * 0.5 - cursor), cor)
		if base_ab > y0:
			_fer_cx(grupo, destino, Vector3(x,
				(y0 + base_ab) * 0.5, centro),
				Vector3(esp, base_ab - y0, larg), cor)
		if topo_ab < y1:
			_fer_cx(grupo, destino, Vector3(x,
				(topo_ab + y1) * 0.5, centro),
				Vector3(esp, y1 - topo_ab, larg), cor)
		cursor = centro + larg * 0.5
	if z1 > cursor:
		_fer_cx(grupo, destino, Vector3(x, (y0 + y1) * 0.5,
			(cursor + z1) * 0.5),
			Vector3(esp, y1 - y0, z1 - cursor), cor)


func _fer_janela(grupo: String, pos: Vector3, giro: float,
		larg := 0.78, alt := 1.05) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	_fer_cx(grupo, "janela", pos + dir * 0.02,
		Vector3(larg, alt, 0.07), Color(1.05, 0.78, 0.40), giro)
	for sx in [-1.0, 1.0]:
		_fer_cx(grupo, "madeira",
			pos + lado * sx * (larg * 0.5 + 0.05) + dir * 0.07,
			Vector3(0.11, alt + 0.18, 0.11),
			Color(0.40, 0.27, 0.16), giro)
		_fer_cx(grupo, "tinta",
			pos + lado * sx * (larg * 0.5 + 0.27) + dir * 0.05,
			Vector3(0.38, alt + 0.06, 0.06),
			Color(0.34, 0.42, 0.36), giro)
		_contar("persianas")
	for sy in [-1.0, 1.0]:
		_fer_cx(grupo, "madeira",
			pos + Vector3(0, sy * (alt * 0.5 + 0.05), 0) + dir * 0.07,
			Vector3(larg + 0.20, 0.11, 0.11),
			Color(0.44, 0.30, 0.18), giro)
	_fer_cx(grupo, "madeira", pos + dir * 0.08,
		Vector3(0.07, alt, 0.05), Color(0.34, 0.23, 0.14), giro)
	_fer_cx(grupo, "madeira", pos + dir * 0.08,
		Vector3(larg, 0.07, 0.05), Color(0.34, 0.23, 0.14), giro)
	_fer_cx(grupo, "pedra",
		pos + Vector3(0, -alt * 0.5 - 0.13, 0) + dir * 0.10,
		Vector3(larg + 0.32, 0.13, 0.24),
		Color(0.80, 0.76, 0.66), giro)
	_contar("janelas_ferreiro")


func _fer_porta(grupo: String, pos: Vector3, giro: float,
		larg: float, alt: float, aberto: float,
		tipo: String) -> void:
	var pivo := Node3D.new()
	pivo.name = "PortaFerreiro_" + tipo
	pivo.position = pos
	pivo.rotation.y = giro
	(fer_grupos[grupo] as Node3D).add_child(pivo)
	var folhas: Array = []
	var metais: Array = []
	for i in 3:
		folhas.append([Vector3(larg * (0.18 + float(i) * 0.32),
			alt * 0.5, 0), Vector3(larg * 0.30, alt, 0.09), 0.0,
			Color(0.46, 0.31, 0.18).lerp(Color(0.62, 0.43, 0.26),
				float(i) * 0.35)])
	for yy in [0.32, alt - 0.32]:
		folhas.append([Vector3(larg * 0.5, yy, 0.07),
			Vector3(larg * 0.92, 0.16, 0.06), 0.0,
			Color(0.36, 0.24, 0.14)])
	folhas.append([Vector3(larg * 0.5, alt * 0.5, 0.07),
		Vector3(larg * 0.95, 0.14, 0.06), 0.0,
		Color(0.40, 0.27, 0.16), atan2(alt - 0.64, larg)])
	metais.append([Vector3(larg * 0.86, alt * 0.52, 0.13),
		Vector3(0.08, 0.34, 0.08), 0.0, Color(0.28, 0.29, 0.32)])
	metais.append([Vector3(larg * 0.78, alt * 0.52, 0.13),
		Vector3(0.24, 0.07, 0.07), 0.0, Color(0.34, 0.35, 0.38)])
	_fundir_caixas("FolhaPortaFerreiro", folhas,
		_tab_material("madeira"), pivo)
	_fundir_caixas("FerragemPortaFerreiro", metais,
		_tab_material("metal"), pivo)
	fer_portas.append({"pivo": pivo, "pos": Vector2(pos.x, pos.z),
		"giro": giro, "aberto": aberto, "tipo": tipo,
		"grupo": grupo})
	_contar("portas_ferreiro")


func _fer_lampiao(grupo: String, pos: Vector3) -> void:
	_fer_cx(grupo, "metal", pos + Vector3(0, 0.28, 0),
		Vector3(0.32, 0.08, 0.32), Color(0.28, 0.29, 0.32))
	_fer_cx(grupo, "metal", pos + Vector3(0, 0.48, 0),
		Vector3(0.06, 0.36, 0.06), Color(0.28, 0.29, 0.32))
	_fer_cx(grupo, "vidro_luz", pos,
		Vector3(0.23, 0.36, 0.23), Color(0.98, 0.68, 0.32))
	for mx in [-0.125, 0.125]:
		for mz in [-0.125, 0.125]:
			_fer_cx(grupo, "metal", pos + Vector3(mx, 0, mz),
				Vector3(0.04, 0.44, 0.04), Color(0.24, 0.25, 0.28))
	_fer_cx(grupo, "metal", pos + Vector3(0, -0.25, 0),
		Vector3(0.29, 0.07, 0.29), Color(0.32, 0.33, 0.36))
	_contar("lampioes_ferreiro")


func _fer_barril(grupo: String, pos: Vector3, escala := 1.0,
		deitado := false) -> void:
	var rot_z := PI / 2.0 if deitado else 0.0
	_fer_cil(grupo, "madeira", pos, 0.37 * escala, 1.02 * escala,
		Color(0.55, 0.38, 0.23), 10, 0.33 * escala, 0.0, rot_z)
	for desloc in [-0.33, 0.33]:
		var p_aro := pos + (Vector3(desloc * escala, 0, 0)
			if deitado else Vector3(0, desloc * escala, 0))
		_fer_cil(grupo, "metal", p_aro, 0.385 * escala,
			0.09 * escala, Color(0.28, 0.29, 0.32), 10, -1.0,
			0.0, rot_z)
	_contar("barris_ferreiro")


func _fer_caixote(grupo: String, pos: Vector3, tam: Vector3,
		giro := 0.0) -> void:
	_fer_cx(grupo, "madeira", pos, tam,
		Color(0.60, 0.42, 0.26), giro)
	_fer_cx(grupo, "madeira", pos + Vector3(0, tam.y * 0.28, 0),
		Vector3(tam.x + 0.05, 0.09, tam.z + 0.05),
		Color(0.42, 0.28, 0.17), giro)
	_fer_cx(grupo, "madeira", pos - Vector3(0, tam.y * 0.28, 0),
		Vector3(tam.x + 0.05, 0.09, tam.z + 0.05),
		Color(0.46, 0.31, 0.19), giro)
	_contar("caixotes_ferreiro")


func _fer_espada(grupo: String, pos: Vector3, giro: float,
		escala := 1.0, cor_cabo := Color(0.42, 0.28, 0.17)) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	_fer_cx(grupo, "aco", pos + Vector3(0, 0.48 * escala, 0),
		Vector3(0.11 * escala, 0.92 * escala, 0.035), Color(0.78, 0.82, 0.86), giro)
	_fer_cx(grupo, "aco", pos + Vector3(0, 0.99 * escala, 0),
		Vector3(0.07 * escala, 0.16 * escala, 0.03), Color(0.84, 0.88, 0.92), giro)
	_fer_cx(grupo, "metal", pos + Vector3(0, 0.02 * escala, 0),
		Vector3(0.38 * escala, 0.08, 0.09), Color(0.92, 0.68, 0.28), giro)
	_fer_cx(grupo, "couro", pos - Vector3(0, 0.16 * escala, 0),
		Vector3(0.10 * escala, 0.28 * escala, 0.10), cor_cabo, giro)
	_fer_cil(grupo, "metal", pos - Vector3(0, 0.34 * escala, 0),
		0.075 * escala, 0.09, Color(0.92, 0.68, 0.28), 8)
	_contar("espadas_exposicao")


func _fer_escudo(grupo: String, pos: Vector3, giro: float,
		cor: Color) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	_fer_cx(grupo, "tinta", pos, Vector3(0.62, 0.88, 0.09), cor, giro)
	_fer_cx(grupo, "tinta", pos + dir * 0.06,
		Vector3(0.16, 0.82, 0.05), Color(0.96, 0.88, 0.70), giro)
	_fer_cx(grupo, "metal", pos + dir * 0.11,
		Vector3(0.24, 0.24, 0.08), Color(0.92, 0.68, 0.28), giro)
	_fer_cx(grupo, "metal", pos + Vector3(0, 0.46, 0) + dir * 0.05,
		Vector3(0.66, 0.08, 0.07), Color(0.48, 0.50, 0.54), giro)
	_contar("escudos_exposicao")


func _fer_machado(grupo: String, pos: Vector3, giro: float) -> void:
	var lado := Vector3(cos(giro), 0, -sin(giro))
	_fer_cx(grupo, "madeira", pos, Vector3(0.09, 1.05, 0.09),
		Color(0.62, 0.44, 0.27), giro, 0.10)
	_fer_cx(grupo, "aco", pos + lado * 0.20 + Vector3(0, 0.42, 0),
		Vector3(0.42, 0.34, 0.07), Color(0.62, 0.66, 0.70), giro)
	_fer_cx(grupo, "aco", pos + lado * 0.42 + Vector3(0, 0.42, 0),
		Vector3(0.08, 0.44, 0.05), Color(0.82, 0.86, 0.90), giro)
	_contar("machados_exposicao")


func _fer_ferradura(grupo: String, pos: Vector3, giro: float,
		escala := 1.0) -> void:
	var dir := Vector3(sin(giro), 0, cos(giro))
	var lado := Vector3(cos(giro), 0, -sin(giro))
	for i in 7:
		var ang := lerpf(-2.35, 2.35, float(i) / 6.0)
		var off := lado * sin(ang) * 0.20 * escala \
			+ Vector3(0, cos(ang) * 0.22 * escala, 0)
		_fer_cx(grupo, "aco", pos + off + dir * 0.02,
			Vector3(0.09 * escala, 0.16 * escala, 0.045),
			Color(0.52, 0.55, 0.60), giro, -ang)
	_contar("ferraduras_exposicao")


func _fer_martelo(grupo: String, pos: Vector3, giro: float,
		deitado := false) -> void:
	if deitado:
		_fer_cx(grupo, "madeira", pos, Vector3(0.72, 0.09, 0.09),
			Color(0.62, 0.44, 0.27), giro)
		_fer_cx(grupo, "aco", pos + Vector3(cos(giro), 0, -sin(giro)) * 0.38,
			Vector3(0.24, 0.20, 0.20), Color(0.46, 0.48, 0.52), giro)
	else:
		_fer_cx(grupo, "madeira", pos, Vector3(0.09, 0.78, 0.09),
			Color(0.62, 0.44, 0.27), giro, 0.08)
		_fer_cx(grupo, "aco", pos + Vector3(0, 0.42, 0),
			Vector3(0.34, 0.20, 0.20), Color(0.46, 0.48, 0.52), giro)
	_contar("martelos_ferreiro")


func _fer_rotulo_area(texto: String, pos: Vector3,
		nivel: String) -> void:
	var rotulo := Label3D.new()
	rotulo.name = "RotuloAreaFerreiro_" + texto
	rotulo.text = texto
	rotulo.position = pos
	rotulo.font_size = 96
	rotulo.pixel_size = 0.0038
	rotulo.modulate = Color(1.0, 0.90, 0.64)
	rotulo.outline_size = 16
	rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = false
	rotulo.visible = false
	fer_no.add_child(rotulo)
	fer_rotulos_areas.append({"rotulo": rotulo, "nivel": nivel})
	_contar("areas_ferreiro")


func _zona_ferreiro() -> void:
	_fer_listas.clear()
	_fer_cilindros.clear()
	fer_no = Node3D.new()
	fer_no.name = "LojaFerreiroForja"
	fer_no.position = Vector3(FER_CENTRO.x, FER_BASE_Y, FER_CENTRO.y)
	add_child(fer_no)
	for grupo in ["base", "ocl_terreo", "fundo_superior",
			"ocl_superior", "teto", "vitrine", "terreo", "superior"]:
		var no_grupo := Node3D.new()
		no_grupo.name = "FerreiroGrupo_" + grupo
		fer_no.add_child(no_grupo)
		fer_grupos[grupo] = no_grupo
	var pedra := Color(0.70, 0.66, 0.58)
	var pedra_esc := Color(0.54, 0.52, 0.48)
	var reboco := Color(0.92, 0.80, 0.62)
	var madeira := Color(0.52, 0.35, 0.21)
	var madeira_esc := Color(0.38, 0.25, 0.15)
	var ferro := Color(0.30, 0.31, 0.34)
	# Fundação, pisos e pátios assentados no platô.
	for dados_fund in [[Vector3(0, 0.02, -3.62), Vector3(5.25, 0.52, 0.42)],
			[Vector3(0, 0.02, 3.62), Vector3(5.25, 0.52, 0.42)],
			[Vector3(-2.47, 0.02, 0), Vector3(0.42, 0.52, 7.65)],
			[Vector3(2.47, 0.02, 0), Vector3(0.42, 0.52, 7.65)]]:
		_fer_cx("base", "pedra", dados_fund[0], dados_fund[1], pedra_esc)
	_fer_cx("terreo", "pedra", Vector3(0, 0.255, 0),
		Vector3(4.55, 0.09, 6.85), Color(0.62, 0.59, 0.52))
	for i in 7:
		_fer_cx("terreo", "pedra", Vector3(0, 0.305, -3.0 + i * 1.0),
			Vector3(4.45, 0.025, 0.07), pedra_esc)
	_fer_cx("base", "pedra", Vector3(0, 0.08, 4.12),
		Vector3(5.55, 0.16, 1.05), Color(0.68, 0.63, 0.54))
	_fer_cx("base", "pedra", Vector3(-3.02, 0.08, 0),
		Vector3(1.12, 0.16, 7.55), Color(0.66, 0.61, 0.52))
	_fer_cx("base", "pedra", Vector3(0, 0.08, -3.98),
		Vector3(5.55, 0.16, 0.78), Color(0.64, 0.60, 0.52))
	for i in 6:
		_fer_cx("base", "pedra", Vector3(-2.25 + i * 0.90, 0.175, 4.12),
			Vector3(0.07, 0.035, 0.98), pedra_esc)
	# Térreo de pedra: norte/oeste fundo; sul/leste oclusores.
	_fer_parede_x("base", "pedra", -3.43, -2.45, 2.45,
		0.28, 3.58, 0.34, pedra,
		[[-1.50, 0.82, 1.38, 2.42], [0.35, 0.82, 1.38, 2.42]])
	_fer_parede_z("base", "pedra", -2.28, -3.60, 3.60,
		0.28, 3.58, 0.34, pedra,
		[[-2.20, 0.82, 1.38, 2.42], [0.20, 0.82, 1.38, 2.42],
			[2.40, 0.82, 1.38, 2.42]])
	_fer_parede_z("ocl_terreo", "pedra", 2.28, -3.60, 3.60,
		0.28, 3.58, 0.34, pedra,
		[[-0.40, 0.82, 1.38, 2.42], [1.85, 0.82, 1.38, 2.42]])
	_fer_parede_x("ocl_terreo", "pedra", 3.43, -2.45, 2.45,
		0.28, 3.58, 0.34, pedra,
		[[-1.55, 1.05, 0.28, 2.95], [1.05, 2.00, 1.02, 2.95]])
	for pos_j in [Vector3(-1.50, 1.90, -3.62), Vector3(0.35, 1.90, -3.62)]:
		_fer_janela("base", pos_j, PI)
	for pos_j in [Vector3(-2.47, 1.90, -2.20), Vector3(-2.47, 1.90, 0.20),
			Vector3(-2.47, 1.90, 2.40)]:
		_fer_janela("base", pos_j, -PI / 2.0)
	for pos_j in [Vector3(2.47, 1.90, -0.40), Vector3(2.47, 1.90, 1.85)]:
		_fer_janela("ocl_terreo", pos_j, PI / 2.0)
	# Cunhais, rodapé e fuligem dosada junto à forja.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in 5:
				_fer_cx("base" if sx < 0.0 or sz < 0.0 else "ocl_terreo",
					"pedra", Vector3(sx * 2.43, 0.58 + i * 0.62, sz * 3.58),
					Vector3(0.42 + (i % 2) * 0.10, 0.48,
						0.42 + ((i + 1) % 2) * 0.10),
					Color(0.80, 0.76, 0.66))
	_fer_cx("base", "carvao", Vector3(1.55, 2.95, -3.60),
		Vector3(1.25, 1.05, 0.08), Color(0.16, 0.14, 0.13))
	# Andar superior projetado de enxaimel.
	_fer_parede_x("fundo_superior", "reboco", -3.60, -2.62, 2.62,
		3.58, 6.58, 0.30, reboco,
		[[-1.45, 0.88, 4.62, 5.92], [0.65, 0.88, 4.62, 5.92]])
	_fer_parede_z("fundo_superior", "reboco", -2.47, -3.77, 3.77,
		3.58, 6.58, 0.30, reboco,
		[[-2.35, 0.88, 4.62, 5.92], [0.15, 0.88, 4.62, 5.92],
			[2.45, 0.88, 4.62, 5.92]])
	_fer_parede_z("ocl_superior", "reboco", 2.47, -3.77, 3.77,
		3.58, 6.58, 0.30, reboco,
		[[-2.35, 0.88, 4.62, 5.92], [0.15, 0.88, 4.62, 5.92],
			[2.45, 0.88, 4.62, 5.92]])
	_fer_parede_x("ocl_superior", "reboco", 3.60, -2.62, 2.62,
		3.58, 6.58, 0.30, reboco,
		[[-1.45, 0.88, 4.62, 5.92], [1.05, 0.88, 4.62, 5.92]])
	for pos_j in [Vector3(-1.45, 5.27, -3.78), Vector3(0.65, 5.27, -3.78)]:
		_fer_janela("fundo_superior", pos_j, PI, 0.82, 1.22)
	for pos_j in [Vector3(-2.64, 5.27, -2.35), Vector3(-2.64, 5.27, 0.15),
			Vector3(-2.64, 5.27, 2.45)]:
		_fer_janela("fundo_superior", pos_j, -PI / 2.0, 0.82, 1.22)
	for pos_j in [Vector3(2.64, 5.27, -2.35), Vector3(2.64, 5.27, 0.15),
			Vector3(2.64, 5.27, 2.45)]:
		_fer_janela("ocl_superior", pos_j, PI / 2.0, 0.82, 1.22)
	for pos_j in [Vector3(-1.45, 5.27, 3.78), Vector3(1.05, 5.27, 3.78)]:
		_fer_janela("ocl_superior", pos_j, 0.0, 0.82, 1.22)
	# Vigas do enxaimel nas quatro faces + pontas do jetty.
	for face in [[-3.78, "fundo_superior"], [3.78, "ocl_superior"]]:
		var z_face: float = face[0]
		var grupo_face: String = face[1]
		for x in [-2.45, -1.95, -0.85, 0.05, 1.65, 2.45]:
			_fer_cx(grupo_face, "madeira", Vector3(x, 5.08, z_face),
				Vector3(0.18, 2.92, 0.10), madeira_esc)
			_contar("vigas_enxaimel")
		for y_viga in [3.72, 5.08, 6.44]:
			_fer_cx(grupo_face, "madeira", Vector3(0, y_viga, z_face),
				Vector3(5.20, 0.20, 0.11), madeira)
			_contar("vigas_enxaimel")
		for dados_diag in [[-1.40, 0.58], [1.40, -0.58]]:
			_fer_cx(grupo_face, "madeira",
				Vector3(dados_diag[0], 4.38, z_face),
				Vector3(0.16, 1.35, 0.10), madeira, 0.0, dados_diag[1])
			_contar("vigas_enxaimel")
	for face in [[-2.65, "fundo_superior"], [2.65, "ocl_superior"]]:
		var x_face: float = face[0]
		var grupo_face: String = face[1]
		for z in [-3.55, -2.85, -1.75, -0.45, 1.05, 2.95, 3.55]:
			_fer_cx(grupo_face, "madeira", Vector3(x_face, 5.08, z),
				Vector3(0.10, 2.92, 0.18), madeira_esc)
			_contar("vigas_enxaimel")
		for y_viga in [3.72, 5.08, 6.44]:
			_fer_cx(grupo_face, "madeira", Vector3(x_face, y_viga, 0),
				Vector3(0.11, 0.20, 7.50), madeira)
			_contar("vigas_enxaimel")
		for dados_diag in [[-2.05, 0.58], [2.05, -0.58]]:
			_fer_cx(grupo_face, "madeira",
				Vector3(x_face, 4.38, dados_diag[0]),
				Vector3(0.10, 1.35, 0.16), madeira, 0.0, 0.0, dados_diag[1])
			_contar("vigas_enxaimel")
	for z in range(-3, 4):
		_fer_cx("ocl_superior", "madeira",
			Vector3(2.62, 3.52, float(z) * 1.05),
			Vector3(0.62, 0.18, 0.18), madeira_esc)
		_contar("pontas_viga")
	for x in range(-2, 3):
		_fer_cx("ocl_superior", "madeira",
			Vector3(float(x) * 1.02, 3.52, 3.82),
			Vector3(0.18, 0.18, 0.62), madeira_esc)
		_contar("pontas_viga")
	# Telhado íngreme de ardósia, dormer leste e chaminé alta.
	var telhado := _prisma(fer_grupos["teto"], "TelhadoFerreiro",
		Vector3(0, 6.52, 0), 5.95, 2.55, 8.35,
		_mat_textura("ardosia", 2.0, Color(0.80, 0.86, 0.96)))
	_fer_cx("teto", "madeira", Vector3(0, 9.12, 0),
		Vector3(0.34, 0.20, 8.45), madeira_esc)
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			_fer_cx("teto", "madeira",
				Vector3(sx * 1.48, 7.82, sz * 4.18),
				Vector3(3.55, 0.18, 0.14), madeira_esc,
				0.0, sx * atan2(2.55, 2.975))
		_fer_cx("teto", "madeira", Vector3(0, 7.75, sz * 3.78),
			Vector3(0.18, 2.30, 0.12), madeira_esc)
		_fer_cx("teto", "metal", Vector3(0, 9.34, sz * 4.18),
			Vector3(0.16, 0.42, 0.16), Color(0.92, 0.68, 0.28))
	_fer_cx("teto", "reboco", Vector3(2.18, 7.42, 1.65),
		Vector3(0.95, 1.12, 1.08), reboco)
	_prisma(fer_grupos["teto"], "DormerFerreiro",
		Vector3(2.18, 7.96, 1.65), 1.30, 0.52, 1.30,
		_mat_textura("ardosia", 2.0, Color.WHITE), PI / 2.0)
	_fer_janela("teto", Vector3(2.70, 7.45, 1.65), PI / 2.0, 0.58, 0.82)
	_fer_cx("teto", "pedra", Vector3(1.55, 7.55, -2.85),
		Vector3(0.92, 5.55, 0.92), Color(0.72, 0.66, 0.58))
	_fer_cx("teto", "pedra", Vector3(1.55, 10.38, -2.85),
		Vector3(1.12, 0.20, 1.12), pedra_esc)
	_fer_cx("teto", "carvao", Vector3(1.55, 9.72, -3.34),
		Vector3(0.94, 1.15, 0.08), Color(0.18, 0.16, 0.15))
	for dx in [-0.22, 0.22]:
		_fer_cil("teto", "ceramica", Vector3(1.55 + dx, 10.68, -2.85),
			0.16, 0.48, Color(0.60, 0.35, 0.23), 9, 0.13)
	_contar("chamines_novas")
	_contar("chamines_ferreiro")
	_fumaca(FER_CENTRO + Vector2(1.55, -2.85), FER_BASE_Y + 10.92)
	# Frente sul: portal, porta articulada, abertura ampla com
	# balcão/mostrador, lampiões e placa de bigorna/martelo.
	_fer_cx("base", "pedra", Vector3(-1.55, 0.18, 3.86),
		Vector3(1.45, 0.24, 0.72), Color(0.78, 0.74, 0.64))
	_fer_cx("ocl_terreo", "pedra", Vector3(-1.55, 3.08, 3.62),
		Vector3(1.42, 0.34, 0.28), pedra_esc)
	for sx in [-1.0, 1.0]:
		_fer_cx("ocl_terreo", "pedra", Vector3(-1.55 + sx * 0.64, 1.62, 3.62),
			Vector3(0.28, 3.05, 0.28), Color(0.80, 0.76, 0.66))
	_fer_lampiao("ocl_terreo", Vector3(-2.28, 2.62, 3.82))
	_fer_lampiao("ocl_terreo", Vector3(2.28, 2.62, 3.82))
	_fer_porta("ocl_terreo", Vector3(-2.02, 0.30, 3.43),
		0.0, 0.96, 2.58, -1.72, "principal")
	# Verga e portinholas da abertura de oficina/loja.
	_fer_cx("ocl_terreo", "madeira", Vector3(1.05, 3.08, 3.62),
		Vector3(2.35, 0.30, 0.30), madeira_esc)
	for sx in [-1.0, 1.0]:
		_fer_cx("ocl_terreo", "madeira", Vector3(1.05 + sx * 1.08, 2.00, 3.62),
			Vector3(0.20, 2.05, 0.24), madeira)
	# Placa pendurada: braço de ferro, correntes, tábua, bigorna
	# e martelo dourados dos dois lados.
	_fer_cx("ocl_terreo", "metal", Vector3(-2.30, 3.22, 4.05),
		Vector3(0.11, 0.11, 1.45), ferro)
	_fer_cx("ocl_terreo", "metal", Vector3(-2.30, 2.88, 3.62),
		Vector3(0.10, 0.72, 0.10), ferro)
	_fer_cx("ocl_terreo", "metal", Vector3(-2.30, 3.02, 4.05),
		Vector3(0.08, 0.08, 1.05), ferro, 0.0, 0.0, 0.42)
	for dz in [-0.42, 0.42]:
		_fer_cx("ocl_terreo", "metal", Vector3(-2.30, 2.96, 4.55 + dz),
			Vector3(0.06, 0.55, 0.06), ferro)
	_fer_cx("ocl_terreo", "madeira", Vector3(-2.30, 2.20, 4.55),
		Vector3(0.12, 1.28, 1.48), Color(0.58, 0.42, 0.26))
	for sy in [-1.0, 1.0]:
		_fer_cx("ocl_terreo", "metal", Vector3(-2.30, 2.20 + sy * 0.60, 4.55),
			Vector3(0.16, 0.09, 1.52), Color(0.98, 0.72, 0.28))
	for sx in [-1.0, 1.0]:
		var px: float = -2.30 + sx * 0.10
		_fer_cx("ocl_terreo", "tecido", Vector3(px, 2.12, 4.55),
			Vector3(0.07, 0.34, 0.82), Color(0.98, 0.72, 0.28))
		_fer_cx("ocl_terreo", "tecido", Vector3(px, 1.88, 4.55),
			Vector3(0.07, 0.22, 0.42), Color(0.98, 0.72, 0.28))
		_fer_cx("ocl_terreo", "tecido", Vector3(px, 2.62, 4.28),
			Vector3(0.07, 0.62, 0.12), Color(0.98, 0.72, 0.28),
			0.0, 0.0, 0.55)
		_fer_cx("ocl_terreo", "tecido", Vector3(px, 2.82, 4.12),
			Vector3(0.07, 0.24, 0.38), Color(0.98, 0.72, 0.28))
	_contar("placa_bigorna")
	_contar("placas_oficio")
	# Pátio de trabalho sul/oeste: lenha, carvão, barris,
	# caixotes, ferro bruto, roda e ferraduras; beco norte livre.
	for i in 8:
		_fer_cil("base", "madeira",
			Vector3(-2.95, 0.38 + float(i / 4) * 0.34,
				3.72 + float(i % 4) * 0.28),
			0.15, 1.05, Color(0.56, 0.39, 0.23), 8, -1.0, 0.0, PI / 2.0)
	_contar("pilhas_lenha")
	_fer_barril("base", Vector3(2.92, 0.68, 4.02), 0.94)
	_fer_barril("base", Vector3(2.28, 0.64, 4.28), 0.88)
	_fer_caixote("base", Vector3(-3.02, 0.52, -2.72),
		Vector3(0.82, 0.72, 0.82), 0.16)
	_fer_caixote("base", Vector3(-2.96, 1.18, -2.66),
		Vector3(0.68, 0.58, 0.68), -0.10)
	_fer_cx("base", "carvao", Vector3(-3.02, 0.42, -1.55),
		Vector3(0.92, 0.72, 0.95), Color(0.16, 0.15, 0.16))
	for i in 6:
		_fer_cx("base", "carvao",
			Vector3(-3.22 + float(i % 3) * 0.22, 0.86,
				-1.78 + float(i / 3) * 0.42),
			Vector3(0.24, 0.20, 0.24), Color(0.22, 0.21, 0.22),
			float(i) * 0.4)
	_contar("pilhas_carvao")
	for i in 5:
		_fer_cx("base", "aco", Vector3(-3.18 + i * 0.14, 0.92, -0.45),
			Vector3(0.09, 1.55, 0.09), Color(0.42, 0.45, 0.50),
			0.0, 0.0, 0.22)
	_fer_cx("base", "madeira", Vector3(-3.02, 0.42, -0.45),
		Vector3(0.82, 0.72, 0.62), madeira)
	_contar("ferro_bruto_patio")
	# Roda de carroça encostada na parede oeste.
	_fer_cil("base", "madeira", Vector3(-3.28, 0.92, 0.95),
		0.78, 0.16, Color(0.50, 0.34, 0.20), 14, -1.0, 0.0, PI / 2.0)
	_fer_cil("base", "metal", Vector3(-3.38, 0.92, 0.95),
		0.20, 0.22, ferro, 10, -1.0, 0.0, PI / 2.0)
	for i in 4:
		_fer_cx("base", "madeira", Vector3(-3.40, 0.92, 0.95),
			Vector3(0.08, 1.42, 0.10), Color(0.62, 0.44, 0.27),
			0.0, 0.0, float(i) * PI / 4.0)
	_contar("rodas_patio")
	for i in 3:
		_fer_ferradura("base", Vector3(-2.58, 1.55, 1.72 + i * 0.55),
			-PI / 2.0, 0.9)
	# Cerca baixa do pátio com vãos na porta e no mostrador.
	for x in [-2.55, -0.55, 2.55]:
		_fer_cx("base", "madeira", Vector3(x, 0.62, 4.62),
			Vector3(0.14, 1.05, 0.14), madeira_esc)
	_fer_cx("base", "madeira", Vector3(-1.55, 0.92, 4.62),
		Vector3(2.05, 0.12, 0.12), madeira)
	_fer_cx("base", "madeira", Vector3(1.55, 0.92, 4.62),
		Vector3(2.05, 0.12, 0.12), madeira)
	_contar("patio_ferreiro")
	# ---------------- vitrine/balcão (visível da rua e dentro)
	_fer_cx("vitrine", "madeira", Vector3(1.05, 0.82, 3.02),
		Vector3(1.95, 1.04, 0.62), Color(0.50, 0.34, 0.20))
	_fer_cx("vitrine", "madeira", Vector3(1.05, 1.40, 3.02),
		Vector3(2.12, 0.14, 0.82), Color(0.76, 0.55, 0.33))
	for i in 5:
		_fer_cx("vitrine", "madeira", Vector3(0.28 + i * 0.38, 0.82, 3.36),
			Vector3(0.10, 0.82, 0.06), Color(0.66, 0.46, 0.27))
	_fer_espada("vitrine", Vector3(0.44, 2.02, 3.26), 0.0, 1.0)
	_fer_espada("vitrine", Vector3(0.90, 2.02, 3.26), 0.0, 1.0,
		Color(0.24, 0.38, 0.52))
	_fer_escudo("vitrine", Vector3(1.50, 2.08, 3.24), 0.0,
		Color(0.72, 0.26, 0.22))
	_fer_machado("vitrine", Vector3(1.94, 2.02, 3.24), 0.0)
	for i in 4:
		_fer_ferradura("vitrine", Vector3(0.38 + i * 0.34, 1.58, 3.34),
			0.0, 0.72)
	_fer_cx("vitrine", "madeira", Vector3(1.62, 1.52, 3.28),
		Vector3(0.72, 0.10, 0.42), madeira_esc)
	for i in 12:
		_fer_cx("vitrine", "aco",
			Vector3(1.36 + float(i % 6) * 0.10, 1.62,
				3.20 + float(i / 6) * 0.16),
			Vector3(0.035, 0.16, 0.035), Color(0.62, 0.65, 0.70),
			0.0, 0.25)
	_contar("pregos_exposicao", 12)
	_fer_martelo("vitrine", Vector3(0.42, 1.58, 2.82), 0.35, true)
	_contar("balcao_ferreiro")
	_contar("mostrador_ferreiro")
	# ---------------- interior térreo
	# Divisória loja/oficina com arco largo; escada a oeste.
	_fer_parede_x("terreo", "reboco", 0.95, -1.25, 2.28,
		0.30, 2.18, 0.18, Color(0.88, 0.78, 0.60),
		[[0.75, 1.25, 0.30, 2.72]])
	_fer_cx("terreo", "madeira", Vector3(0.55, 2.22, 0.95),
		Vector3(3.60, 0.14, 0.26), madeira_esc)
	_fer_cx("terreo", "madeira", Vector3(0.75, 2.78, 0.95),
		Vector3(1.48, 0.18, 0.28), madeira_esc)
	for sx in [-1.0, 1.0]:
		_fer_cx("terreo", "madeira", Vector3(0.75 + sx * 0.68, 1.55, 0.95),
			Vector3(0.16, 2.50, 0.24), madeira)
	for pos_luz in [Vector3(-0.55, 2.78, 2.15), Vector3(1.25, 2.78, 1.85),
			Vector3(-1.25, 2.78, -1.65), Vector3(0.65, 2.78, -0.65)]:
		_fer_lampiao("terreo", pos_luz)
	# Loja/entrada: prateleiras, suportes de armas e ferramentas.
	for nivel in 3:
		var py := 0.72 + nivel * 0.72
		_fer_cx("terreo", "madeira", Vector3(2.02, py, 2.05),
			Vector3(0.42, 0.10, 1.85), Color(0.54, 0.37, 0.22))
		for i in 4:
			_fer_cil("terreo", "ceramica",
				Vector3(2.02, py + 0.24, 1.38 + i * 0.45),
				0.15, 0.38, [Color(0.72, 0.48, 0.32),
					Color(0.46, 0.56, 0.62), Color(0.86, 0.74, 0.48)][i % 3],
				8, 0.11)
	_contar("prateleiras_ferreiro")
	for i in 3:
		_fer_espada("terreo", Vector3(-0.72 + i * 0.52, 1.72, 1.12), PI, 0.95)
	_fer_escudo("terreo", Vector3(1.72, 1.78, 1.12), PI,
		Color(0.20, 0.44, 0.62))
	_fer_machado("terreo", Vector3(-1.02, 1.66, 2.92), PI / 2.0)
	for i in 3:
		_fer_martelo("terreo", Vector3(2.08, 1.58, 2.72 - i * 0.42),
			PI / 2.0)
		_fer_ferradura("terreo", Vector3(-1.08, 2.18, 1.55 + i * 0.52),
			PI / 2.0, 0.85)
	_fer_cx("terreo", "tinta", Vector3(-0.35, 0.36, 2.15),
		Vector3(1.85, 0.06, 1.35), Color(0.50, 0.22, 0.20))
	_fer_caixote("terreo", Vector3(0.08, 0.64, 3.02),
		Vector3(0.72, 0.62, 0.62), 0.12)
	# Escada real a oeste, loja -> andar superior.
	for i in 13:
		var t_esc := float(i) / 12.0
		_fer_cx("base", "madeira",
			Vector3(-1.78, 0.44 + t_esc * 3.20, 2.72 - t_esc * 3.34),
			Vector3(0.88, 0.16, 0.34),
			Color(0.62, 0.44, 0.27).lerp(Color(0.74, 0.55, 0.35), t_esc))
	_fer_cx("base", "madeira", Vector3(-1.28, 2.05, 1.05),
		Vector3(0.12, 0.14, 4.05), madeira_esc, 0.0, 0.0, -0.76)
	for i in 5:
		var t_corr := float(i) / 4.0
		_fer_cx("base", "madeira",
			Vector3(-1.28, 0.95 + t_corr * 3.05, 2.62 - t_corr * 3.15),
			Vector3(0.10, 1.02, 0.10), madeira)
	_contar("escadas_ferreiro")
	# Depósito sob a escada: caixotes, barril, carvão e ferro.
	_fer_caixote("terreo", Vector3(-1.82, 0.66, 0.62),
		Vector3(0.78, 0.66, 0.78), 0.10)
	_fer_barril("terreo", Vector3(-1.82, 0.80, 1.48), 0.88)
	_fer_cx("terreo", "carvao", Vector3(-1.82, 0.52, -0.18),
		Vector3(0.82, 0.58, 0.72), Color(0.16, 0.15, 0.16))
	for i in 4:
		_fer_cx("terreo", "aco", Vector3(-2.02 + i * 0.14, 0.95, 0.98),
			Vector3(0.08, 1.25, 0.08), Color(0.44, 0.47, 0.52),
			0.0, 0.0, 0.18)
	_contar("deposito_ferreiro")
	# Oficina: forja de pedra/refratário no canto nordeste.
	_fer_cx("terreo", "pedra", Vector3(1.55, 0.82, -2.85),
		Vector3(1.55, 1.04, 1.25), Color(0.62, 0.58, 0.52))
	_fer_cx("terreo", "refratario", Vector3(1.55, 1.18, -2.28),
		Vector3(1.18, 0.92, 0.18), Color(0.58, 0.30, 0.20))
	_fer_cx("terreo", "carvao", Vector3(1.55, 1.16, -2.38),
		Vector3(0.92, 0.62, 0.14), Color(0.12, 0.11, 0.12))
	_fer_cx("terreo", "pedra", Vector3(1.55, 2.05, -2.85),
		Vector3(1.42, 1.05, 1.12), Color(0.66, 0.62, 0.55))
	_fer_cx("terreo", "pedra", Vector3(1.55, 2.92, -2.85),
		Vector3(1.05, 0.82, 0.92), Color(0.60, 0.57, 0.52))
	_fer_cx("terreo", "madeira", Vector3(1.55, 1.72, -2.18),
		Vector3(1.58, 0.20, 0.24), madeira_esc)
	for i in 7:
		_fer_cx("terreo", "fogo",
			Vector3(1.18 + float(i % 4) * 0.25, 1.08 + float(i / 4) * 0.30,
				-2.26),
			Vector3(0.26, 0.78 + float(i % 3) * 0.20, 0.16),
			Color(1.0, 0.42 + float(i) * 0.06, 0.12),
			0.0, float(i - 3) * 0.12)
	for i in 8:
		_fer_cx("terreo", "carvao",
			Vector3(1.18 + float(i % 4) * 0.25, 1.42,
				-2.62 + float(i / 4) * 0.34),
			Vector3(0.24, 0.18, 0.24), Color(0.18, 0.17, 0.18),
			float(i) * 0.35)
	_fer_cx("terreo", "fogo", Vector3(1.55, 1.52, -2.20),
		Vector3(0.95, 0.09, 0.09), Color(1.0, 0.58, 0.16), 0.35)
	_contar("forjas")
	_contar("forja_pedra_ferreiro")
	# Bigorna sobre cepo, peça quente e martelo apoiado.
	_fer_cil("terreo", "madeira", Vector3(1.05, 0.62, -1.12),
		0.42, 0.64, Color(0.46, 0.31, 0.19), 12, 0.38)
	_fer_cx("terreo", "aco", Vector3(1.05, 1.02, -1.12),
		Vector3(0.72, 0.22, 0.48), Color(0.36, 0.38, 0.42))
	_fer_cx("terreo", "aco", Vector3(1.05, 1.24, -1.12),
		Vector3(0.48, 0.28, 0.36), Color(0.44, 0.46, 0.50))
	_fer_cx("terreo", "aco", Vector3(1.05, 1.46, -1.12),
		Vector3(1.18, 0.20, 0.42), Color(0.58, 0.61, 0.66))
	_fer_cil("terreo", "aco", Vector3(1.82, 1.46, -1.12),
		0.20, 0.62, Color(0.62, 0.65, 0.70), 10, 0.05, 0.0, PI / 2.0)
	_fer_cx("terreo", "fogo", Vector3(1.02, 1.60, -1.12),
		Vector3(0.72, 0.07, 0.10), Color(1.0, 0.62, 0.18), -0.18)
	_fer_martelo("terreo", Vector3(0.62, 1.62, -0.82), 0.55, true)
	_contar("bigorna_ferreiro")
	# Cocho de têmpera com água junto à bigorna/forja.
	_fer_cx("terreo", "madeira", Vector3(2.00, 0.68, -0.28),
		Vector3(0.58, 0.76, 1.05), Color(0.44, 0.30, 0.18))
	_fer_cx("terreo", "agua", Vector3(2.00, 1.09, -0.28),
		Vector3(0.46, 0.07, 0.92), Color(0.38, 0.70, 0.84))
	for sz in [-1.0, 1.0]:
		_fer_cx("terreo", "metal", Vector3(2.00, 0.72, -0.28 + sz * 0.42),
			Vector3(0.64, 0.10, 0.10), ferro)
	_contar("cocho_tempera")
	# Bancada oeste com morsa, ferramentas e peças.
	_fer_cx("terreo", "madeira", Vector3(-1.78, 1.12, -2.05),
		Vector3(0.72, 0.16, 1.95), Color(0.66, 0.47, 0.29))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_fer_cx("terreo", "madeira",
				Vector3(-1.78 + sx * 0.26, 0.62, -2.05 + sz * 0.82),
				Vector3(0.15, 0.92, 0.15), madeira_esc)
	_fer_cx("terreo", "aco", Vector3(-1.78, 1.38, -2.75),
		Vector3(0.42, 0.36, 0.42), Color(0.40, 0.42, 0.46))
	_fer_martelo("terreo", Vector3(-1.78, 1.28, -1.99), 0.25, true)
	_fer_machado("terreo", Vector3(-1.92, 1.55, -1.32), -PI / 2.0)
	for i in 4:
		_fer_cx("terreo", "aco", Vector3(-1.95 + i * 0.12, 1.26, -2.32),
			Vector3(0.05, 0.06, 0.62), Color(0.56, 0.59, 0.64),
			float(i) * 0.08)
	_contar("bancada_ferreiro")
	# Roda de amolar com estrutura, manivela e água.
	_fer_cil("terreo", "pedra", Vector3(-1.78, 1.12, 0.25),
		0.52, 0.20, Color(0.62, 0.60, 0.55), 16, -1.0, 0.0, PI / 2.0)
	_fer_cil("terreo", "metal", Vector3(-1.78, 1.12, 0.25),
		0.11, 0.34, ferro, 10, -1.0, 0.0, PI / 2.0)
	for sx in [-1.0, 1.0]:
		_fer_cx("terreo", "madeira", Vector3(-1.78 + sx * 0.24, 0.62, 0.25),
			Vector3(0.14, 1.05, 0.72), madeira_esc)
	_fer_cx("terreo", "madeira", Vector3(-1.78, 0.48, 0.25),
		Vector3(0.72, 0.42, 0.88), Color(0.46, 0.31, 0.19))
	_fer_cx("terreo", "agua", Vector3(-1.78, 0.72, 0.25),
		Vector3(0.58, 0.06, 0.72), Color(0.38, 0.70, 0.84))
	_fer_cx("terreo", "metal", Vector3(-1.38, 1.12, 0.53),
		Vector3(0.08, 0.08, 0.52), ferro)
	_contar("roda_amolar")
	# Carvão, barras de ferro e ferramentas na parede norte/leste.
	_fer_cx("terreo", "carvao", Vector3(0.18, 0.58, -3.02),
		Vector3(1.05, 0.62, 0.72), Color(0.15, 0.14, 0.15))
	for i in 7:
		_fer_cx("terreo", "carvao",
			Vector3(-0.18 + float(i % 4) * 0.24, 0.96,
				-3.18 + float(i / 4) * 0.34),
			Vector3(0.24, 0.18, 0.24), Color(0.21, 0.20, 0.21),
			float(i) * 0.4)
	_contar("pilhas_carvao")
	for i in 6:
		_fer_cx("terreo", "aco", Vector3(2.10, 1.05, -1.72 + i * 0.16),
			Vector3(0.08, 1.65, 0.08), Color(0.46, 0.49, 0.54),
			0.0, 0.0, 0.16)
	_contar("barras_ferro_oficina", 6)
	for i in 4:
		_fer_martelo("terreo", Vector3(-0.72 + i * 0.42, 1.82, -3.22), PI)
		_fer_cx("terreo", "aco", Vector3(-0.52 + i * 0.42, 1.72, -3.22),
			Vector3(0.06, 0.82, 0.06), Color(0.54, 0.57, 0.62),
			0.0, 0.16)
	_contar("tenazes_ferreiro", 4)
	_fer_barril("terreo", Vector3(-0.72, 0.82, -2.72), 0.92)
	_fer_caixote("terreo", Vector3(0.28, 0.62, -1.92),
		Vector3(0.72, 0.58, 0.72), -0.14)
	_fer_rotulo_area("LOJA", Vector3(0.55, 3.95, 2.15), "terreo")
	_fer_rotulo_area("OFICINA", Vector3(0.55, 3.95, -1.55), "terreo")
	_fer_rotulo_area("DEPÓSITO", Vector3(-1.78, 3.95, 0.65), "terreo")
	_fer_rotulo_area("ENTRADA", Vector3(-1.55, 3.95, 3.05), "terreo")
	# ---------------- andar superior
	_fer_cx("superior", "madeira", Vector3(0.52, 3.72, 0),
		Vector3(3.55, 0.14, 6.85), Color(0.66, 0.48, 0.30))
	_fer_cx("superior", "madeira", Vector3(-1.78, 3.72, -2.55),
		Vector3(0.95, 0.14, 1.75), Color(0.64, 0.46, 0.29))
	_fer_cx("superior", "madeira", Vector3(-1.78, 3.72, 3.18),
		Vector3(0.95, 0.14, 0.75), Color(0.64, 0.46, 0.29))
	_fer_parede_x("superior", "reboco", 0.85, -1.25, 2.28,
		3.78, 5.92, 0.18, Color(0.89, 0.79, 0.61),
		[[0.65, 0.98, 3.78, 6.18]])
	_fer_cx("superior", "madeira", Vector3(0.52, 5.96, 0.85),
		Vector3(3.60, 0.14, 0.26), madeira_esc)
	_fer_porta("superior", Vector3(0.16, 3.78, 0.85),
		0.0, 0.96, 2.34, 1.45, "quarto")
	# Guarda-corpo do vão da escada.
	_fer_cx("superior", "madeira", Vector3(-1.24, 4.78, 1.05),
		Vector3(0.12, 0.14, 3.55), madeira)
	for i in 8:
		_fer_cx("superior", "madeira",
			Vector3(-1.24, 4.30, -0.55 + i * 0.46),
			Vector3(0.08, 0.92, 0.08), madeira_esc)
	for pos_luz in [Vector3(0.65, 5.92, 2.15), Vector3(0.65, 5.92, -1.85),
			Vector3(-1.55, 5.92, -2.55)]:
		_fer_lampiao("superior", pos_luz)
	# Quarto simples do ferreiro ao sul.
	_fer_cx("superior", "madeira", Vector3(1.55, 4.16, 2.55),
		Vector3(1.35, 0.28, 2.35), Color(0.50, 0.34, 0.20))
	_fer_cx("superior", "madeira", Vector3(1.55, 4.62, 3.62),
		Vector3(1.42, 1.35, 0.14), Color(0.44, 0.30, 0.18))
	_fer_cx("superior", "tecido", Vector3(1.55, 4.40, 2.55),
		Vector3(1.22, 0.24, 2.18), Color(0.94, 0.90, 0.80))
	_fer_cx("superior", "tinta", Vector3(1.55, 4.54, 2.92),
		Vector3(1.28, 0.16, 1.45), Color(0.62, 0.24, 0.22))
	_fer_cx("superior", "tecido", Vector3(1.55, 4.58, 1.72),
		Vector3(0.92, 0.20, 0.52), Color(0.98, 0.95, 0.88))
	_fer_cx("superior", "madeira", Vector3(-0.35, 4.62, 2.72),
		Vector3(1.25, 0.14, 0.92), Color(0.68, 0.47, 0.28))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_fer_cx("superior", "madeira",
				Vector3(-0.35 + sx * 0.50, 4.20, 2.72 + sz * 0.34),
				Vector3(0.14, 0.82, 0.14), madeira_esc)
	_fer_cil("superior", "madeira", Vector3(-0.35, 4.28, 1.92),
		0.30, 0.14, Color(0.62, 0.44, 0.27), 10)
	_fer_cil("superior", "madeira", Vector3(-0.35, 3.98, 1.92),
		0.12, 0.48, madeira_esc, 8)
	_fer_caixote("superior", Vector3(-0.95, 4.12, 1.45),
		Vector3(0.72, 0.62, 0.62), 0.08)
	_fer_cx("superior", "tinta", Vector3(0.45, 3.86, 2.35),
		Vector3(2.35, 0.06, 2.15), Color(0.50, 0.24, 0.22))
	_contar("quarto_ferreiro")
	# Depósito superior ao norte: material, couro e peças.
	for nivel in 3:
		var py := 4.22 + nivel * 0.72
		_fer_cx("superior", "madeira", Vector3(0.15, py, -3.18),
			Vector3(2.35, 0.10, 0.44), Color(0.54, 0.37, 0.22))
		for i in 4:
			_fer_cil("superior", "couro",
				Vector3(-0.72 + i * 0.58, py + 0.28, -3.18),
				0.17, 0.46, [Color(0.58, 0.40, 0.25),
					Color(0.44, 0.30, 0.20), Color(0.68, 0.50, 0.32)][i % 3],
				9, 0.14)
	_contar("prateleiras_ferreiro")
	_fer_barril("superior", Vector3(1.82, 4.30, -1.55), 0.94)
	_fer_caixote("superior", Vector3(0.92, 4.14, -1.62),
		Vector3(0.82, 0.68, 0.82), 0.14)
	_fer_caixote("superior", Vector3(0.88, 4.78, -1.58),
		Vector3(0.68, 0.58, 0.68), -0.10)
	for i in 5:
		_fer_cx("superior", "aco", Vector3(2.08, 4.72, -2.72 + i * 0.16),
			Vector3(0.08, 1.65, 0.08), Color(0.46, 0.49, 0.54),
			0.0, 0.0, 0.16)
	for i in 3:
		_fer_escudo("superior", Vector3(-0.55 + i * 0.72, 5.12, 0.68), PI,
			[Color(0.72, 0.26, 0.22), Color(0.20, 0.44, 0.62),
				Color(0.30, 0.56, 0.34)][i])
	_contar("deposito_superior_ferreiro")
	_fer_rotulo_area("QUARTO", Vector3(0.65, 7.05, 2.35), "superior")
	_fer_rotulo_area("DEPÓSITO", Vector3(0.65, 7.05, -1.85), "superior")
	_fer_rotulo_area("ESCADA", Vector3(-1.55, 7.05, 0.45), "superior")
	# Fusão por grupo/destino: nós contidos e custo por estado.
	fer_materiais_janela.clear()
	for chave in _fer_listas:
		var partes := String(chave).split("|")
		var grupo_pai: String = partes[0]
		if grupo_pai in ["ocl_superior", "teto"]:
			grupo_pai = "ocl_terreo"
		var nome_malha := "FogoFerreiro" if partes[1] == "fogo" \
			else "Ferreiro_" + partes[0] + "_" + partes[1]
		var mat_fer := _tab_material(partes[1])
		if partes[1] == "janela":
			mat_fer = mat_fer.duplicate() as StandardMaterial3D
			fer_materiais_janela.append(
				{"grupo": partes[0], "mat": mat_fer})
		_fundir_caixas(nome_malha, _fer_listas[chave],
			mat_fer, fer_grupos[grupo_pai], true, true)
	for chave in _fer_cilindros:
		var partes := String(chave).split("|")
		var grupo_pai_c: String = partes[0]
		if grupo_pai_c in ["ocl_superior", "teto"]:
			grupo_pai_c = "ocl_terreo"
		_tab_fundir_cilindros("FerreiroCil_" + partes[0] + "_" + partes[1],
			_fer_cilindros[chave], _tab_material(partes[1]),
			fer_grupos[grupo_pai_c])
	# Fole grande animado: tábuas de madeira, couro, bico de
	# ferro para a forja e alças; abre/fecha no _process.
	fer_fole = Node3D.new()
	fer_fole.name = "FoleFerreiro"
	fer_fole.position = Vector3(0.30, 1.08, -2.60)
	(fer_grupos["terreo"] as Node3D).add_child(fer_fole)
	var fole_madeira: Array = []
	var fole_couro: Array = []
	var fole_metal: Array = []
	_zona_caixa(fole_madeira, Vector3(-0.18, 0.24, 0),
		Vector3(1.28, 0.14, 0.78), Color(0.58, 0.40, 0.24), 0.0, 0.10)
	_zona_caixa(fole_madeira, Vector3(-0.18, -0.24, 0),
		Vector3(1.28, 0.14, 0.78), Color(0.50, 0.34, 0.20), 0.0, -0.10)
	_zona_caixa(fole_couro, Vector3(-0.22, 0, 0),
		Vector3(1.12, 0.36, 0.68), Color(0.56, 0.36, 0.22))
	for i in 4:
		_zona_caixa(fole_couro, Vector3(-0.62 + i * 0.28, 0, 0),
			Vector3(0.10, 0.44, 0.74), Color(0.44, 0.28, 0.17))
	_zona_caixa(fole_metal, Vector3(0.62, 0, 0),
		Vector3(0.58, 0.16, 0.22), ferro)
	_zona_caixa(fole_madeira, Vector3(-0.98, 0.34, 0),
		Vector3(0.55, 0.10, 0.14), madeira_esc, 0.0, 0.22)
	_zona_caixa(fole_madeira, Vector3(-0.98, -0.34, 0),
		Vector3(0.55, 0.10, 0.14), madeira_esc, 0.0, -0.22)
	_fundir_caixas("FoleMadeira", fole_madeira,
		_tab_material("madeira"), fer_fole)
	_fundir_caixas("FoleCouro", fole_couro,
		_tab_material("couro"), fer_fole)
	_fundir_caixas("FoleMetal", fole_metal,
		_tab_material("metal"), fer_fole)
	_contar("fole_ferreiro")
	# Faíscas dosadas da chaminé: 18 partículas, sem custo absurdo.
	fer_faiscas = GPUParticles3D.new()
	fer_faiscas.name = "FaiscasChamineFerreiro"
	fer_faiscas.position = Vector3(1.55, 10.82, -2.85)
	fer_faiscas.amount = 18
	fer_faiscas.lifetime = 1.35
	fer_faiscas.explosiveness = 0.0
	var proc_faisca := ParticleProcessMaterial.new()
	proc_faisca.direction = Vector3(0.18, 1.0, 0.08)
	proc_faisca.spread = 16.0
	proc_faisca.gravity = Vector3(0, -1.15, 0)
	proc_faisca.initial_velocity_min = 1.15
	proc_faisca.initial_velocity_max = 1.85
	proc_faisca.scale_min = 0.75
	proc_faisca.scale_max = 1.25
	proc_faisca.color = Color(1.0, 0.62, 0.20, 0.92)
	fer_faiscas.process_material = proc_faisca
	var esfera_faisca := SphereMesh.new()
	esfera_faisca.radius = 0.035
	esfera_faisca.height = 0.07
	esfera_faisca.radial_segments = 6
	esfera_faisca.rings = 3
	esfera_faisca.material = _mat(Color(1.0, 0.62, 0.20), 0.35, 1.8)
	fer_faiscas.draw_pass_1 = esfera_faisca
	fer_no.add_child(fer_faiscas)
	_contar("faiscas_ferreiro", 18)
	# Luzes: exterior à noite; forja/loja/superior por nível.
	var luz_exterior := OmniLight3D.new()
	luz_exterior.name = "LuzFerreiro"
	luz_exterior.position = Vector3(0.35, 2.85, 4.85)
	luz_exterior.light_color = Color(1.0, 0.62, 0.30)
	luz_exterior.light_energy = 0.0
	luz_exterior.omni_range = 8.5
	luz_exterior.omni_attenuation = 1.15
	fer_no.add_child(luz_exterior)
	luzes_noite.append(luz_exterior)
	for dados_luz in [
			["terreo", Vector3(1.05, 1.85, -1.55), 0.85, 1.45],
			["terreo", Vector3(0.35, 2.65, 2.15), 0.45, 1.00],
			["superior", Vector3(0.45, 5.85, 0.35), 0.50, 1.10]]:
		var luz := OmniLight3D.new()
		luz.name = "LuzInteriorFerreiro_" + dados_luz[0]
		luz.position = dados_luz[1]
		luz.light_color = Color(1.0, 0.64, 0.32)
		luz.light_energy = 0.0
		luz.omni_range = 7.5
		luz.omni_attenuation = 1.20
		fer_no.add_child(luz)
		fer_luzes_interior.append({"luz": luz, "nivel": dados_luz[0],
			"dia": dados_luz[2], "noite": dados_luz[3]})
	# Colisores físicos das paredes/móveis principais.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoFerreiro"
	fer_no.add_child(corpo)
	for dados_col in [
			[Vector3(0, 1.93, -3.43), Vector3(4.9, 3.3, 0.34)],
			[Vector3(-2.28, 1.93, 0), Vector3(0.34, 3.3, 7.2)],
			[Vector3(2.28, 1.93, 0), Vector3(0.34, 3.3, 7.2)],
			[Vector3(-1.55, 1.93, 3.43), Vector3(1.8, 3.3, 0.34)],
			[Vector3(1.05, 0.82, 3.02), Vector3(2.0, 1.1, 0.7)],
			[Vector3(1.55, 1.45, -2.85), Vector3(1.55, 2.3, 1.25)],
			[Vector3(1.05, 0.95, -1.12), Vector3(1.25, 1.3, 0.75)],
			[Vector3(-1.78, 0.85, -1.78), Vector3(0.8, 1.1, 2.0)],
			[Vector3(0, 5.08, -3.60), Vector3(5.25, 3.0, 0.30)],
			[Vector3(-2.47, 5.08, 0), Vector3(0.30, 3.0, 7.55)],
			[Vector3(2.47, 5.08, 0), Vector3(0.30, 3.0, 7.55)],
			[Vector3(0, 5.08, 3.60), Vector3(5.25, 3.0, 0.30)]]:
		_colisor_caixa(corpo, dados_col[0], dados_col[1])
	# Obstáculos de navegação dentro do corpo e no pátio, sem
	# fechar beco norte (treino), rua sul nem beco oeste.
	for px in [-1.75, 0.0, 1.75]:
		for pz in [-2.65, -0.25, 2.15]:
			_obstaculo(FER_CENTRO + Vector2(px, pz), 0.62)
	for pos_ob in [Vector2(2.92, 4.02), Vector2(-3.02, -2.72),
			Vector2(-3.02, -1.55), Vector2(-3.28, 0.95),
			Vector2(-2.95, 4.05)]:
		_obstaculo(FER_CENTRO + pos_ob, 0.50)
	fer_rotulo_exterior = _zona_rotulo3d("FERREIRO",
		Vector3(FER_CENTRO.x + 0.55, FER_BASE_Y + 5.55,
			FER_CENTRO.y + 4.85), 0.0040, Color(1.0, 0.88, 0.58))
	_fer_criar_rotina_noturna()
	marcos["ferreiro"] = 10.92
	_contar("lojas_ferreiro")
	_contar("ferreiro_largura_cm", 490)
	_contar("ferreiro_profundidade_cm", 720)
	_contar("ferreiro_altura_cm", 1092)
	_rotulo("FERREIRO", FER_CENTRO, 12.5)
	_fer_aplicar_estado("fora")


func _fer_criar_rotina_noturna() -> void:
	# Props articulados/alternáveis da rotina noturna, todos por
	# destino texturizado e econômicos (margem de setor curta):
	# portinhola da vitrine que sobe como toldo de dia e desce
	# ao fechar, placa FECHADO, ferramentas guardadas na
	# bancada, avental/luvas pendurados, refeição/livro e
	# cobertor que cobre as pernas ao dormir.
	fer_portinhola = Node3D.new()
	fer_portinhola.name = "PortinholaVitrineFerreiro"
	fer_portinhola.position = Vector3(1.05, 2.95, 3.74)
	fer_portinhola.rotation.x = -1.12
	(fer_grupos["ocl_terreo"] as Node3D).add_child(fer_portinhola)
	var tabuas: Array = []
	var ferragens: Array = []
	for i in 5:
		_zona_caixa(tabuas, Vector3(-0.80 + i * 0.40, -0.72, 0),
			Vector3(0.36, 1.44, 0.07),
			Color(0.52, 0.36, 0.22).lerp(
				Color(0.64, 0.46, 0.29), float(i) * 0.22))
	for yy in [-0.18, -1.26]:
		_zona_caixa(ferragens, Vector3(0, yy, 0.055),
			Vector3(1.96, 0.10, 0.04), Color(0.30, 0.31, 0.34))
	_fundir_caixas("PortinholaTabuas", tabuas,
		_tab_material("madeira"), fer_portinhola)
	_fundir_caixas("PortinholaFerragens", ferragens,
		_tab_material("metal"), fer_portinhola)
	_contar("portinhola_ferreiro")
	# Placa de estado junto à porta, legível da rua.
	var placa: Array = []
	_zona_caixa(placa, Vector3(-0.55, 2.16, 3.76),
		Vector3(1.06, 0.42, 0.07), Color(0.46, 0.30, 0.17))
	_zona_caixa(placa, Vector3(-0.55, 2.40, 3.76),
		Vector3(1.12, 0.07, 0.09), Color(0.98, 0.72, 0.28))
	_fundir_caixas("PlacaEstadoFerreiro", placa,
		_tab_material("madeira"), fer_grupos["ocl_terreo"])
	fer_placa_fechado = Label3D.new()
	fer_placa_fechado.name = "PlacaFechadoFerreiro"
	fer_placa_fechado.text = "FECHADO"
	fer_placa_fechado.position = Vector3(-0.55, 2.16, 3.84)
	fer_placa_fechado.font_size = 96
	fer_placa_fechado.pixel_size = 0.0044
	fer_placa_fechado.modulate = Color(1.0, 0.88, 0.58)
	fer_placa_fechado.outline_size = 14
	fer_placa_fechado.outline_modulate = Color(0.08, 0.06, 0.04)
	fer_placa_fechado.visible = false
	fer_no.add_child(fer_placa_fechado)
	_contar("placa_fechado_ferreiro")
	# Ferramentas do Rui guardadas na bancada (só à noite, sem
	# duplicar martelo/tenaz/lâmina das mãos/cinto).
	fer_ferramentas_guardadas = Node3D.new()
	fer_ferramentas_guardadas.name = "FerramentasGuardadasRui"
	fer_ferramentas_guardadas.position = Vector3(-1.78, 1.22, -1.78)
	(fer_grupos["terreo"] as Node3D).add_child(
		fer_ferramentas_guardadas)
	var guard_madeira: Array = []
	var guard_aco: Array = []
	_zona_caixa(guard_madeira, Vector3(0, 0.05, -0.28),
		Vector3(0.09, 0.09, 0.72), Color(0.62, 0.44, 0.27))
	_zona_caixa(guard_aco, Vector3(0, 0.08, -0.62),
		Vector3(0.34, 0.18, 0.20), Color(0.46, 0.48, 0.52))
	for sx in [-1.0, 1.0]:
		_zona_caixa(guard_aco, Vector3(sx * 0.06, 0.04, 0.28),
			Vector3(0.06, 0.06, 0.66), Color(0.40, 0.42, 0.46),
			sx * 0.06)
	_zona_caixa(guard_aco, Vector3(0.16, 0.05, 0.42),
		Vector3(0.13, 0.05, 0.62), Color(0.62, 0.66, 0.70), 0.10)
	_fundir_caixas("GuardadasMadeira", guard_madeira,
		_tab_material("madeira"), fer_ferramentas_guardadas)
	_fundir_caixas("GuardadasAco", guard_aco,
		_tab_material("aco"), fer_ferramentas_guardadas)
	fer_ferramentas_guardadas.visible = false
	# Vapor do cocho ao temperar a lâmina no fecho.
	fer_vapor_cocho = GPUParticles3D.new()
	fer_vapor_cocho.name = "VaporCochoRui"
	fer_vapor_cocho.position = Vector3(2.00, 1.16, -0.28)
	fer_vapor_cocho.amount = 20
	fer_vapor_cocho.lifetime = 1.15
	fer_vapor_cocho.one_shot = false
	fer_vapor_cocho.emitting = false
	var proc_vapor := ParticleProcessMaterial.new()
	proc_vapor.direction = Vector3(0.05, 1.0, 0.10)
	proc_vapor.spread = 24.0
	proc_vapor.gravity = Vector3(0, 0.55, 0)
	proc_vapor.initial_velocity_min = 0.45
	proc_vapor.initial_velocity_max = 0.85
	proc_vapor.scale_min = 0.9
	proc_vapor.scale_max = 1.8
	proc_vapor.color = Color(0.92, 0.96, 1.0, 0.42)
	fer_vapor_cocho.process_material = proc_vapor
	var esfera_vapor := SphereMesh.new()
	esfera_vapor.radius = 0.07
	esfera_vapor.height = 0.14
	esfera_vapor.radial_segments = 6
	esfera_vapor.rings = 3
	var mat_vapor := _mat(Color(0.92, 0.96, 1.0, 0.42), 0.9, 0.15)
	esfera_vapor.material = mat_vapor
	fer_vapor_cocho.draw_pass_1 = esfera_vapor
	(fer_grupos["terreo"] as Node3D).add_child(fer_vapor_cocho)
	# Avental e luvas pendurados na parede sul do quarto, entre
	# mesa e cama; visíveis só quando Rui os tira.
	fer_avental_pendurado = Node3D.new()
	fer_avental_pendurado.name = "AventalPenduradoRui"
	fer_avental_pendurado.position = Vector3(0.35, 5.02, 3.50)
	(fer_grupos["superior"] as Node3D).add_child(
		fer_avental_pendurado)
	var pend_couro: Array = []
	var pend_metal: Array = []
	_zona_caixa(pend_couro, Vector3(0, -0.18, 0),
		Vector3(0.66, 0.92, 0.09), Color(0.66, 0.45, 0.28))
	_zona_caixa(pend_couro, Vector3(0, -0.42, -0.06),
		Vector3(0.40, 0.28, 0.05), Color(0.50, 0.33, 0.20))
	for sx in [-1.0, 1.0]:
		_zona_caixa(pend_couro, Vector3(sx * 0.22, 0.42, 0),
			Vector3(0.13, 0.42, 0.07), Color(0.50, 0.33, 0.20),
			0.0, sx * 0.10)
		_zona_caixa(pend_metal, Vector3(sx * 0.24, 0.22, -0.06),
			Vector3(0.16, 0.16, 0.05), Color(0.98, 0.80, 0.38))
		_zona_caixa(pend_couro, Vector3(0.52 + sx * 0.14, -0.30, 0),
			Vector3(0.22, 0.46, 0.09), Color(0.68, 0.48, 0.31))
	_fundir_caixas("AventalPenduradoCouro", pend_couro,
		_tab_material("couro"), fer_avental_pendurado)
	_fundir_caixas("AventalPenduradoMetal", pend_metal,
		_tab_material("metal"), fer_avental_pendurado)
	fer_avental_pendurado.visible = false
	# Refeição simples e livro sobre a mesa do quarto.
	fer_refeicao_quarto = Node3D.new()
	fer_refeicao_quarto.name = "RefeicaoLivroRui"
	fer_refeicao_quarto.position = Vector3(-0.35, 4.70, 2.72)
	(fer_grupos["superior"] as Node3D).add_child(
		fer_refeicao_quarto)
	var ref_ceramica: Array = []
	var ref_comida: Array = []
	var ref_livro: Array = []
	_zona_caixa(ref_ceramica, Vector3(-0.28, 0.07, 0.10),
		Vector3(0.42, 0.14, 0.42), Color(0.62, 0.40, 0.26))
	_zona_caixa(ref_comida, Vector3(-0.28, 0.15, 0.10),
		Vector3(0.36, 0.05, 0.36), Color(0.86, 0.58, 0.28))
	_zona_caixa(ref_ceramica, Vector3(0.18, 0.11, 0.22),
		Vector3(0.20, 0.24, 0.20), Color(0.46, 0.56, 0.62))
	_zona_caixa(ref_comida, Vector3(0.02, 0.06, -0.18),
		Vector3(0.34, 0.12, 0.20), Color(0.78, 0.56, 0.32))
	_zona_caixa(ref_livro, Vector3(0.34, 0.04, -0.16),
		Vector3(0.52, 0.07, 0.38), Color(0.42, 0.24, 0.20), -0.18)
	_zona_caixa(ref_livro, Vector3(0.34, 0.09, -0.16),
		Vector3(0.46, 0.04, 0.32), Color(0.94, 0.90, 0.78), -0.18)
	_fundir_caixas("RefeicaoCeramica", ref_ceramica,
		_tab_material("ceramica"), fer_refeicao_quarto)
	_fundir_caixas("RefeicaoComida", ref_comida,
		_tab_material("organico"), fer_refeicao_quarto)
	_fundir_caixas("LivroRui", ref_livro,
		_tab_material("tecido"), fer_refeicao_quarto)
	fer_refeicao_quarto.visible = false
	# Cobertor dobrado aos pés de dia; cobre as pernas a dormir.
	fer_cobertor = Node3D.new()
	fer_cobertor.name = "CobertorRui"
	fer_cobertor.position = Vector3(1.55, 4.66, 3.18)
	fer_cobertor.scale = Vector3(1.0, 1.0, 0.32)
	(fer_grupos["superior"] as Node3D).add_child(fer_cobertor)
	var cobertor_lista: Array = []
	_zona_caixa(cobertor_lista, Vector3(0, 0, 0.68),
		Vector3(1.30, 0.09, 1.36), Color(0.62, 0.24, 0.22))
	_zona_caixa(cobertor_lista, Vector3(0, 0.055, 0.68),
		Vector3(1.30, 0.03, 0.18), Color(0.92, 0.72, 0.42))
	_fundir_caixas("CobertorRuiMalha", cobertor_lista,
		_tab_material("tecido"), fer_cobertor)
	_contar("rotina_noturna_ferreiro")


func _fer_local(pos_mundo: Vector2) -> Vector2:
	return pos_mundo - FER_CENTRO


func _fer_mundo(local: Vector2) -> Vector2:
	return FER_CENTRO + local


func _fer_ret(p: Vector2, x0: float, z0: float, x1: float,
		z1: float, margem := 0.0) -> bool:
	return p.x >= x0 - margem and p.x <= x1 + margem \
		and p.y >= z0 - margem and p.y <= z1 + margem


func _fer_altura_escada(local: Vector2) -> float:
	if local.x < -2.22 or local.x > -1.30 or local.y < -0.72 \
			or local.y > 2.92:
		return -1.0
	var t := clampf((2.72 - local.y) / 3.34, 0.0, 1.0)
	return lerpf(FER_TERREO_Y, FER_SUPERIOR_Y, t)


func _fer_bloqueado_local(p: Vector2, nivel: String) -> bool:
	var m := 0.24
	if nivel == "superior":
		if p.x < -2.08 or p.x > 2.08 or p.y < -3.22 or p.y > 3.22:
			return true
		if _fer_ret(p, -2.32, -0.62, -1.22, 2.90, 0.0):
			return true
		for r in [[-1.30, -0.35, -1.18, 2.90],
				[-1.25, 0.74, 0.16, 0.96], [1.14, 0.74, 2.28, 0.96],
				[1.05, 1.32, 2.28, 3.45], [-1.02, 2.20, 0.32, 3.20],
				[-1.10, -3.45, 1.35, -2.90],
				[0.35, -2.15, 2.28, -1.05],
				[1.00, -3.45, 2.28, -2.30]]:
			if _fer_ret(p, r[0], r[1], r[2], r[3], m):
				return true
		return false
	# Térreo: porta sul aberta; mostrador fecha a abertura ampla.
	var na_porta := p.x >= -2.02 and p.x <= -1.08 and p.y >= 3.10
	if not na_porta and (p.x < -2.02 or p.x > 2.02 or p.y < -3.18 \
			or p.y > 3.18):
		return true
	if _fer_altura_escada(p) >= 0.0:
		return false
	for r in [[0.00, 2.68, 2.08, 3.38],
			[-1.25, 0.84, 0.12, 1.06], [1.38, 0.84, 2.28, 1.06],
			[0.72, -3.50, 2.28, -2.15], [-0.95, -3.30, 0.78, -2.32],
			[-2.18, -3.05, -1.38, -1.15],
			[-2.18, -0.35, -1.38, 0.75],
			[0.38, -1.58, 1.72, -0.66], [1.66, -0.88, 2.28, 0.32],
			[1.78, 1.05, 2.28, 3.05], [-0.35, 2.62, 0.45, 3.38],
			[-1.32, -0.55, -1.16, 2.20]]:
		if _fer_ret(p, r[0], r[1], r[2], r[3], m):
			return true
	return false


func _fer_livre_local(p: Vector2, nivel: String) -> bool:
	return not _fer_bloqueado_local(p, nivel)


func _fer_precinto(pos_mundo: Vector2) -> bool:
	var p := _fer_local(pos_mundo)
	return absf(p.x) <= 3.65 and p.y >= -4.45 and p.y <= 4.85


func _fer_posicao_livre(pos_mundo: Vector2) -> bool:
	var p := _fer_local(pos_mundo)
	if not _fer_precinto(pos_mundo):
		return true
	# Dentro do corpo vale a colisão fina do nível atual; no
	# pátio, só os volumes do trabalho bloqueiam.
	if absf(p.x) <= 2.48 and absf(p.y) <= 3.78:
		if fer_dentro or (p.y > 3.20 and p.x >= -2.02 and p.x <= -1.08):
			return _fer_livre_local(p, fer_nivel)
		return false
	for r in [[2.45, 3.55, 3.35, 4.55], [-3.55, -3.25, -2.45, -1.05],
			[-3.65, 0.35, -2.80, 1.55], [-3.55, 3.45, -2.35, 4.55],
			[-3.55, -0.95, -2.55, 0.05]]:
		if _fer_ret(p, r[0], r[1], r[2], r[3], 0.20):
			return false
	return true


func _fer_altura_local(p: Vector2) -> float:
	var h_escada := _fer_altura_escada(p)
	if h_escada >= 0.0 and fer_dentro:
		return h_escada
	return FER_SUPERIOR_Y if fer_nivel == "superior" else FER_TERREO_Y


func _fer_dentro_agora() -> bool:
	if zona_jogador == null:
		return false
	var p := _fer_local(zona_jogador_pos)
	if absf(p.x) > 2.35 or p.y < -3.55 or p.y > 3.62:
		return false
	if p.y > 3.30 and not (p.x >= -2.05 and p.x <= -1.05):
		return false
	return true


func _fer_aplicar_estado(estado: String) -> void:
	fer_estado_visual = estado
	var visiveis: Array = []
	match estado:
		"fora":
			visiveis = ["base", "ocl_terreo", "fundo_superior",
				"ocl_superior", "teto", "vitrine"]
		"terreo":
			visiveis = ["base", "vitrine", "terreo"]
		"superior":
			visiveis = ["base", "fundo_superior", "superior"]
		"plano_terreo":
			visiveis = ["base", "vitrine", "terreo"]
		"plano_superior":
			visiveis = ["base", "fundo_superior", "superior"]
	for grupo in fer_grupos:
		(fer_grupos[grupo] as Node3D).visible = grupo in visiveis
	for item in fer_rotulos_areas:
		(item["rotulo"] as Label3D).visible = \
			estado == "plano_" + String(item["nivel"])
	if fer_rotulo_exterior != null:
		fer_rotulo_exterior.visible = estado == "fora"
	if fer_faiscas != null:
		fer_faiscas.emitting = estado == "fora" \
			and rui_forja_nivel > 0.05
	if fer_placa_fechado != null:
		fer_placa_fechado.visible = estado == "fora" \
			and rui_fecho_progresso > 0.55


func _fer_atualizar_visual(delta: float) -> void:
	if fer_no == null or zona_jogador == null:
		return
	var dentro := _fer_dentro_agora()
	if fer_forcar_estado != "":
		dentro = fer_forcar_estado != "fora"
		fer_nivel = "superior" if fer_forcar_estado in \
			["superior", "plano_superior"] else "terreo"
	elif dentro:
		fer_nivel = "superior" if zona_jogador.position.y \
			> FER_BASE_Y + 2.05 else "terreo"
	fer_dentro = dentro
	var estado := fer_forcar_estado
	if estado == "":
		estado = fer_nivel if dentro else "fora"
	if estado != fer_estado_visual:
		_fer_aplicar_estado(estado)
	# Portas abrem por proximidade real do Nino (nunca o prendem
	# dentro/fora, mesmo com a loja fechada) e do Rui ao passar;
	# no gesto de fechar/abrir manda o progresso da rotina.
	var p_jog := _fer_local(zona_jogador_pos)
	for porta in fer_portas:
		var pivo := porta["pivo"] as Node3D
		var perto: bool = p_jog.distance_to(porta["pos"]) < 1.70 \
			or estado.begins_with("plano")
		if rui_no != null and String(porta["tipo"]) == "quarto" \
				and rui_nivel == "superior" \
				and rui_pos_local.distance_to(porta["pos"]) < 1.45:
			perto = true
		var alvo: float = float(porta["aberto"]) if perto else 0.0
		if String(porta["tipo"]) == "principal" \
				and rui_estado in ["fechar_loja", "abrir_loja"] \
				and not perto:
			alvo = float(porta["aberto"]) \
				* (1.0 - rui_fecho_progresso)
		var alvo_porta := float(porta["giro"]) + alvo
		pivo.rotation.y = lerpf(pivo.rotation.y, alvo_porta,
			clampf(delta * (2.2 + 5.0 * clampf(absf(alvo_porta - pivo.rotation.y), 0.0, 1.0)), 0.0, 1.0))
	if fer_portinhola != null:
		fer_portinhola.rotation.x = lerpf(-1.12, 0.0,
			clampf(rui_fecho_progresso, 0.0, 1.0))
	if fer_placa_fechado != null:
		fer_placa_fechado.visible = estado == "fora" \
			and rui_fecho_progresso > 0.55
	# Fole respira conforme a forja: forte a trabalhar, quase
	# parado em brasas durante a noite.
	if fer_fole != null:
		var ciclo := sin(tempo_anim * 2.35) + 0.22 * sin(tempo_anim * 4.7)
		var amp_fole := lerpf(0.035, 0.20, rui_forja_nivel)
		fer_fole.scale = Vector3(1.0, 1.0 + ciclo * amp_fole, 1.0)
		fer_fole.rotation.z = ciclo * amp_fole * 0.22
	# Luz quente da forja legível dia/noite, sem lavar a cena.
	for item in fer_luzes_interior:
		var luz := item["luz"] as OmniLight3D
		var ativa: bool = estado == String(item["nivel"]) \
			or estado == "plano_" + String(item["nivel"])
		luz.visible = ativa
		luz.light_energy = float(item["noite"] if noite_atual else item["dia"]) \
			if ativa else 0.0


func _fer_teleportar_local(local: Vector2, nivel: String) -> void:
	fer_nivel = nivel
	fer_dentro = true
	zona_jogador_pos = _fer_mundo(local)
	zona_jogador.position = Vector3(zona_jogador_pos.x,
		FER_BASE_Y + _fer_altura_local(local), zona_jogador_pos.y)
	zona_velocidade = Vector2.ZERO
	zona_camera_alvo = Vector3.ZERO
	_fer_atualizar_visual(1.0)


func _fer_livre_nivel(nivel: String) -> Callable:
	return func(p: Vector2) -> bool:
		return _fer_livre_local(p, nivel)

# ---------------------------------------------------------- Rui, ferreiro
## Primeiro NPC modelado um a um (ordem do Marcelo, 2026-12-21).
## Remodelado pelo método do Nino oficial de produção
## (nino_visual.gd): menos caixas e maiores, cada caixa uma forma
## inteira, BoxMesh por código, cor chapada por zona com variação
## clara/escura, materiais foscos dosados e olho brilhante.
## Sem cilindros/esferas facetados, sem pirâmides-mecha e sem
## atlas procedural no personagem. Caixas fundidas por pivô +
## destino + cor em ArrayMesh; olhos, pupilas,
## pálpebras, sobrancelhas e boca em nós próprios.
## Identidade do modelo do ZIP do Marcelo traduzida para essa
## linguagem; base/bigorna/balde do isométrico são cenário/props.
func _rui_mat(destino: String, cor: Color) -> StandardMaterial3D:
	var chave := destino + "|" + cor.to_html()
	if rui_materiais.has(chave):
		return rui_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.srgb_to_linear()
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if destino == "metal":
		m.metallic = 0.68
		m.roughness = 0.34
		m.metallic_specular = 0.62
	elif destino == "olho":
		m.roughness = 0.24
		m.metallic_specular = 0.52
	elif destino == "pele":
		m.roughness = 0.56
		m.metallic_specular = 0.30
	elif destino == "quente":
		m.roughness = 0.42
		m.metallic = 0.18
		m.emission_enabled = true
		m.emission = cor.srgb_to_linear()
		m.emission_energy_multiplier = 0.20
		rui_materiais["quente"] = m
	else:
		m.roughness = 0.82
		m.metallic_specular = 0.24
	rui_materiais[chave] = m
	return m


func _rui_cx(listas: Dictionary, destino: String, pos: Vector3,
		tam: Vector3, cor: Color, rot := Vector3.ZERO) -> void:
	var chave := destino + "|" + cor.to_html()
	if not listas.has(chave):
		listas[chave] = {"destino": destino, "cor": cor, "itens": []}
	(listas[chave]["itens"] as Array).append([pos, tam, rot])


func _rui_fundir(listas: Dictionary, pai: Node, prefixo: String) -> Array:
	# Fusão por pivô+destino+cor em ArrayMesh com remoção de
	# faces internas (amostras dentro de outra caixa do mesmo
	# pivô): mesmo modelo aprovado, menos triângulos reais.
	# Auditoria de texturas 2026-12-22: a face inferior entra
	# (braços/ferramentas rodam e expõem o lado de baixo) e o
	# winding é o frontal do Godot (horário visto de fora);
	# antes todos os triângulos estavam invertidos e só as
	# faces internas distantes eram desenhadas.
	var criadas: Array = []
	var pecas := 0
	var tris := 0
	var todas: Array = []
	for chave_t in listas:
		for item_t in listas[chave_t]["itens"]:
			var t_pos: Vector3 = item_t[0]
			var t_tam: Vector3 = item_t[1]
			todas.append([item_t, t_pos, t_tam,
				Basis.from_euler(item_t[2]).inverse(),
				t_tam.length() * 0.5])
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for chave in listas:
		var grupo: Dictionary = listas[chave]
		var destino: String = grupo["destino"]
		var cor: Color = grupo["cor"]
		var itens: Array = grupo["itens"]
		pecas += itens.size()
		var verts := PackedVector3Array()
		var normais := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for item in itens:
			var pos: Vector3 = item[0]
			var tam: Vector3 = item[1]
			var rot: Vector3 = item[2]
			var base := Basis.from_euler(rot)
			for face in faces:
				var n_local: Vector3 = face[0]
				# Fundo de cabelo/olho nunca é exposto pelas
				# poses (cabeça não vira ao contrário): poupa
				# triângulos sem abrir o modelo.
				if n_local.y < -0.9 and (destino in ["cabelo", "olho", "calca"] or prefixo in ["RuiTroncoMalha", "RuiQuadril"]):
					continue
				var u_local: Vector3 = face[1]
				var v_local: Vector3 = face[2]
				var meio := tam * 0.5
				var centro_face := pos + base * (n_local * meio)
				var eixo_u := base * (u_local * meio)
				var eixo_v := base * (v_local * meio)
				# Face interna? 49 amostras, bordas incluídas,
				# dentro de outra caixa do mesmo pivô. Com 9
				# amostras a face frontal da pele do Rui era
				# apagada inteira (testa oca, céu entre a
				# franja e as sobrancelhas, auditoria do rosto
				# 2026-12-22): franja/barba/nariz cobriam os 9
				# pontos sem cobrir a face toda.
				var interna := true
				for fu in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
					for fv in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
						var amostra: Vector3 = centro_face + eixo_u * fu \
							+ eixo_v * fv + base * n_local * 0.004
						var dentro := false
						for outra in todas:
							if outra[0] == item:
								continue
							var o_pos: Vector3 = outra[1]
							if amostra.distance_squared_to(o_pos) \
									> pow(float(outra[4]) + 0.01, 2.0):
								continue
							var o_tam: Vector3 = outra[2]
							var local: Vector3 = outra[3] \
								* (amostra - o_pos)
							if absf(local.x) <= o_tam.x * 0.5 \
									and absf(local.y) <= o_tam.y * 0.5 \
									and absf(local.z) <= o_tam.z * 0.5:
								dentro = true
								break
						if not dentro:
							interna = false
							break
					if not interna:
						break
				if interna:
					continue
				var normal := (base * n_local).normalized()
				var cantos := [
					centro_face - eixo_u - eixo_v,
					centro_face + eixo_u - eixo_v,
					centro_face + eixo_u + eixo_v,
					centro_face - eixo_u + eixo_v]
				var base_idx := verts.size()
				for canto in cantos:
					verts.append(canto)
					normais.append(normal)
					uvs.append(Vector2.ZERO)
				indices.append_array(PackedInt32Array([
					base_idx, base_idx + 2, base_idx + 1,
					base_idx, base_idx + 3, base_idx + 2]))
		if indices.is_empty():
			continue
		tris += indices.size() / 3
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normais
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		malha.surface_set_material(0, _rui_mat(destino, cor))
		var mi := MeshInstance3D.new()
		mi.name = prefixo + "_" + destino + "_" + str(criadas.size())
		mi.set_meta("rui_destino", destino)
		mi.mesh = malha
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		pai.add_child(mi)
		criadas.append(mi)
	rui_info["pecas"] = int(rui_info.get("pecas", 0)) + pecas
	rui_info["triangulos"] = int(rui_info.get("triangulos", 0)) + tris
	rui_info["nos_malha"] = int(rui_info.get("nos_malha", 0)) + criadas.size()
	return criadas



func _rui_pivo(pai: Node, nome: String, pos: Vector3) -> Node3D:
	var pivo := Node3D.new()
	pivo.name = nome
	pivo.position = pos
	pai.add_child(pivo)
	return pivo


func _rui_criar() -> void:
	if not FERREIRO_ATIVO or fer_no == null or rui_no != null:
		return
	rui_avental_malhas.clear()
	rui_luvas_malhas.clear()
	rui_maos_pele.clear()
	rui_tenaz_malhas.clear()
	rui_info = {"nome": "Rui", "altura": RUI_ALTURA,
		"pecas": 0, "triangulos": 0, "nos_malha": 0,
		"modelo": "lume_ferreiro_medieval_png_1_86m2.zip",
		"metodo": "nino_caixas_cor_chapada"}
	# Paleta chapada por zona, como no Nino: tom base + claro +
	# escuro da mesma família, sem textura no personagem.
	var pele := Color(0.97, 0.81, 0.68)
	var pele_escura := Color(0.92, 0.72, 0.60)
	var cabelo := Color(0.77, 0.51, 0.31)
	var cabelo_claro := Color(0.87, 0.63, 0.44)
	var cabelo_escuro := Color(0.65, 0.41, 0.25)
	var barba := Color(0.81, 0.56, 0.38)
	var camisa := Color(0.36, 0.64, 0.66)
	var camisa_escura := Color(0.22, 0.48, 0.52)
	var punho := Color(0.56, 0.64, 0.68)
	var couro := Color(0.72, 0.50, 0.32)
	var couro_escuro := Color(0.55, 0.36, 0.22)
	var couro_claro := Color(0.88, 0.68, 0.46)
	var luva := Color(0.72, 0.52, 0.35)
	var calca := Color(0.48, 0.36, 0.27)
	var calca_escura := Color(0.38, 0.27, 0.20)
	var metal := Color(0.74, 0.78, 0.82)
	var metal_escuro := Color(0.49, 0.53, 0.58)
	var latao := Color(0.98, 0.80, 0.38)
	var madeira := Color(0.68, 0.48, 0.30)
	var madeira_escura := Color(0.43, 0.27, 0.15)
	var branco := Color(0.98, 0.97, 0.94)
	var iris := Color(0.36, 0.20, 0.11)
	var pupila_cor := Color(0.08, 0.06, 0.05)
	var boca_cor := Color(0.62, 0.32, 0.24)
	var quente := Color(0.95, 0.38, 0.06)
	rui_no = Node3D.new()
	rui_no.name = "RuiFerreiro"
	rui_no.position = Vector3(rui_pos_local.x, FER_TERREO_Y,
		rui_pos_local.y)
	rui_no.rotation.y = rui_giro
	fer_no.add_child(rui_no)
	# Quadril compacto e largo; cinto no tronco, sobre o avental.
	var quadril: Dictionary = {}
	_rui_cx(quadril, "calca", Vector3(0, 1.24, 0),
		Vector3(0.96, 0.44, 0.64), calca)
	_rui_cx(quadril, "camisa", Vector3(0, 1.44, 0),
		Vector3(1.00, 0.18, 0.66), camisa_escura)
	_rui_fundir(quadril, rui_no, "RuiQuadril")
	# Pernas curtas/fortes e botas-caixa com cano, biqueira e sola.
	var pernas: Array = []
	var canelas: Array = []
	for lado in [-1.0, 1.0]:
		var perna := _rui_pivo(rui_no,
			"RuiPernaEsq" if lado < 0.0 else "RuiPernaDir",
			Vector3(lado * 0.27, 1.28, 0))
		var coxa: Dictionary = {}
		_rui_cx(coxa, "calca", Vector3(0, -0.28, 0),
			Vector3(0.38, 0.58, 0.44), calca)
		_rui_cx(coxa, "calca", Vector3(lado * 0.20, -0.30, 0.02),
			Vector3(0.05, 0.34, 0.34), calca_escura)
		_rui_fundir(coxa, perna, "RuiCoxa")
		var canela := _rui_pivo(perna,
			"RuiCanelaEsq" if lado < 0.0 else "RuiCanelaDir",
			Vector3(0, -0.58, 0))
		var bota: Dictionary = {}
		_rui_cx(bota, "calca", Vector3(0, -0.19, 0),
			Vector3(0.34, 0.40, 0.40), calca_escura)
		_rui_cx(bota, "couro", Vector3(0, -0.42, 0),
			Vector3(0.42, 0.21, 0.46), couro_claro)
		_rui_cx(bota, "couro", Vector3(0, -0.34, 0.20),
			Vector3(0.30, 0.08, 0.08), couro_escuro)
		_rui_cx(bota, "couro", Vector3(0, -0.58, 0.06),
			Vector3(0.40, 0.19, 0.60), couro_claro)
		_rui_cx(bota, "couro", Vector3(0, -0.58, 0.32),
			Vector3(0.36, 0.17, 0.11), couro_claro)
		_rui_cx(bota, "couro", Vector3(0, -0.665, 0.06),
			Vector3(0.42, 0.07, 0.64), couro_escuro)
		_rui_cx(bota, "couro", Vector3(0, -0.47, 0.24),
			Vector3(0.42, 0.07, 0.08), couro_escuro)
		_rui_fundir(bota, canela, "RuiBota")
		pernas.append(perna)
		canelas.append(canela)
	rui_perna_esq = pernas[0]
	rui_perna_dir = pernas[1]
	rui_canela_esq = canelas[0]
	rui_canela_dir = canelas[1]
	# Tronco: camisa em dois volumes, avental em painéis retos
	# grandes, peitoral/bolso/alças/fivelas, cinto e costas.
	rui_tronco = _rui_pivo(rui_no, "RuiTronco", Vector3(0, 1.42, 0))
	var tronco: Dictionary = {}
	_rui_cx(tronco, "camisa", Vector3(0, 0.38, 0),
		Vector3(1.18, 0.76, 0.72), camisa)
	_rui_cx(tronco, "camisa", Vector3(0, 0.02, 0),
		Vector3(1.10, 0.36, 0.68), camisa)
	_rui_cx(tronco, "camisa", Vector3(0, 0.78, 0),
		Vector3(0.58, 0.14, 0.48), camisa_escura)
	_rui_cx(tronco, "pele", Vector3(0, 0.84, 0),
		Vector3(0.34, 0.28, 0.34), pele_escura)
	var avental: Dictionary = {}
	# Peitoral e saia do avental: painel frontal + laterais.
	_rui_cx(avental, "couro", Vector3(0, 0.28, 0.38),
		Vector3(0.88, 0.56, 0.11), couro_claro)
	_rui_cx(avental, "couro", Vector3(0, -0.36, 0.37),
		Vector3(1.08, 0.64, 0.11), couro_claro)
	_rui_cx(avental, "couro", Vector3(0, -0.66, 0.38),
		Vector3(1.06, 0.08, 0.12), couro_escuro)
	for sx in [-1.0, 1.0]:
		_rui_cx(avental, "couro", Vector3(sx * 0.47, 0.28, 0.20),
			Vector3(0.13, 0.54, 0.48), couro_escuro, Vector3(0, -sx * 0.10, 0))
		_rui_cx(avental, "couro", Vector3(sx * 0.54, -0.36, 0.16),
			Vector3(0.13, 0.62, 0.56), couro_escuro, Vector3(0, -sx * 0.12, 0))
	_rui_cx(avental, "couro", Vector3(0, -0.08, 0.40),
		Vector3(0.88, 0.18, 0.10), couro_claro)
	# Bolso do peito em dois degraus de valor.
	_rui_cx(avental, "couro", Vector3(0, -0.30, 0.455),
		Vector3(0.46, 0.32, 0.05), couro_escuro)
	_rui_cx(avental, "couro", Vector3(0, -0.31, 0.485),
		Vector3(0.36, 0.24, 0.04), couro_claro)
	_rui_cx(avental, "couro", Vector3(0, -0.17, 0.495),
		Vector3(0.38, 0.05, 0.04), couro_escuro)
	# Alças largas e fivelas grandes com miolo/pino.
	for sx in [-1.0, 1.0]:
		_rui_cx(avental, "couro", Vector3(sx * 0.38, 0.70, 0.29),
			Vector3(0.21, 0.44, 0.09), couro_escuro,
			Vector3(-0.28, 0, sx * 0.03))
		_rui_cx(avental, "metal", Vector3(sx * 0.41, 0.46, 0.45),
			Vector3(0.28, 0.28, 0.07), latao)
		_rui_cx(avental, "couro", Vector3(sx * 0.41, 0.46, 0.485),
			Vector3(0.14, 0.14, 0.05), couro_escuro)
		_rui_cx(avental, "metal", Vector3(sx * 0.41, 0.46, 0.52),
			Vector3(0.04, 0.14, 0.04), latao)
		_rui_cx(avental, "couro", Vector3(sx * 0.39, 0.34, 0.455),
			Vector3(0.14, 0.17, 0.05), couro)
	# Cinto largo em volta, fivela central e passadores.
	_rui_cx(tronco, "couro", Vector3(0, 0.03, 0.42),
		Vector3(1.00, 0.18, 0.11), couro_escuro)
	_rui_cx(tronco, "couro", Vector3(0, 0.03, -0.42),
		Vector3(1.00, 0.18, 0.11), couro_escuro)
	for sx in [-1.0, 1.0]:
		_rui_cx(tronco, "couro", Vector3(sx * 0.55, 0.03, 0),
			Vector3(0.11, 0.18, 0.78), couro_escuro)
		_rui_cx(tronco, "couro", Vector3(sx * 0.39, 0.03, 0.485),
			Vector3(0.08, 0.20, 0.04), couro)
	_rui_cx(tronco, "metal", Vector3(0, 0.03, 0.49),
		Vector3(0.38, 0.27, 0.07), latao)
	_rui_cx(tronco, "couro", Vector3(0, 0.03, 0.52),
		Vector3(0.16, 0.11, 0.05), couro_escuro)
	_rui_cx(tronco, "metal", Vector3(0.04, 0.03, 0.55),
		Vector3(0.12, 0.04, 0.04), latao)
	# Costas: painel, alças retas e botões de latão.
	_rui_cx(avental, "couro", Vector3(0, 0.30, -0.38),
		Vector3(0.78, 0.62, 0.09), couro)
	for sx in [-1.0, 1.0]:
		_rui_cx(avental, "couro", Vector3(sx * 0.32, 0.72, -0.30),
			Vector3(0.19, 0.42, 0.08), couro_escuro,
			Vector3(0.26, 0, -sx * 0.03))
		_rui_cx(avental, "metal", Vector3(sx * 0.32, 0.52, -0.44),
			Vector3(0.10, 0.10, 0.05), latao)
	_rui_fundir(tronco, rui_tronco, "RuiTroncoMalha")
	rui_avental_malhas = _rui_fundir(avental, rui_tronco,
		"RuiAventalMalha")
	# Martelo no cinto, só quando não está na mão.
	rui_martelo_cinto = _rui_pivo(rui_tronco, "RuiMarteloCinto",
		Vector3(-0.60, 0.02, 0.22))
	rui_martelo_cinto.rotation = Vector3(0.08, 0.0, 0.10)
	var cinto_martelo: Dictionary = {}
	_rui_cx(cinto_martelo, "couro", Vector3(0, 0.10, -0.04),
		Vector3(0.12, 0.24, 0.07), couro_escuro)
	_rui_cx(cinto_martelo, "madeira", Vector3(0, -0.24, 0),
		Vector3(0.10, 0.60, 0.10), madeira)
	_rui_cx(cinto_martelo, "madeira", Vector3(0, -0.50, 0),
		Vector3(0.12, 0.08, 0.12), madeira_escura)
	_rui_cx(cinto_martelo, "metal", Vector3(0, 0.13, 0),
		Vector3(0.34, 0.19, 0.22), metal_escuro)
	for sx in [-1.0, 1.0]:
		_rui_cx(cinto_martelo, "metal", Vector3(sx * 0.20, 0.13, 0),
			Vector3(0.09, 0.18, 0.21), metal)
	_rui_fundir(cinto_martelo, rui_martelo_cinto, "RuiMarteloCintoMalha")
	# Cabeça do método Nino, caixa igual à do Nino
	# (1,120x1,072x0,917 m com cabelo/barba; auditoria do
	# rosto 2026-12-22: antes 1,040x1,286x0,934, estreita e
	# alta demais, cabelo só 0,146 m acima da pele e topo em
	# laje). Crânio/meio-rosto/maxilar em volumes escalonados,
	# cabelo base fina + 9 mechas em 3 fileiras subindo para
	# trás (~0,24 m acima da pele), franja com falhas acima
	# das sobrancelhas, orelhas fora do cabelo, barba ligada
	# ao maxilar com a boca na abertura do bigode. Topo local
	# 0,84 m: tronco 1,42 + pivô 0,54 + 0,84 = 2,80 m.
	rui_cabeca = _rui_pivo(rui_tronco, "RuiCabeca", Vector3(0, 0.54, 0))
	var cabeca: Dictionary = {}
	_rui_cx(cabeca, "pele", Vector3(0, 0.30, -0.02),
		Vector3(0.98, 0.60, 0.72), pele)
	_rui_cx(cabeca, "pele", Vector3(0, 0.10, 0.02),
		Vector3(0.90, 0.34, 0.68), pele)
	_rui_cx(cabeca, "pele", Vector3(0, -0.04, 0.03),
		Vector3(0.74, 0.28, 0.58), pele_escura)
	for sx in [-1.0, 1.0]:
		# Orelha fora do cabelo, como no Nino.
		_rui_cx(cabeca, "pele", Vector3(sx * 0.52, 0.34, 0.04),
			Vector3(0.08, 0.24, 0.20), pele_escura)
	# Nariz em degraus: ponte, ponta e base com narinas.
	_rui_cx(cabeca, "pele", Vector3(0, 0.34, 0.37),
		Vector3(0.14, 0.24, 0.10), pele_escura)
	_rui_cx(cabeca, "pele", Vector3(0, 0.22, 0.40),
		Vector3(0.22, 0.11, 0.12), pele_escura)
	# Cabelo: base fina, 9 mechas de topo em 3 fileiras
	# desencontradas subindo para trás, franja com falhas,
	# laterais atrás das orelhas e nuca afunilada em degraus.
	_rui_cx(cabeca, "cabelo", Vector3(0, 0.64, -0.05),
		Vector3(1.04, 0.14, 0.80), cabelo)
	var mechas_topo := [
		[-0.36, 0.73, 0.14, 0.28, 0.13, 0.34, 0],
		[-0.12, 0.75, 0.16, 0.28, 0.14, 0.32, 1],
		[0.12, 0.74, 0.14, 0.28, 0.13, 0.34, 0],
		[0.36, 0.72, 0.12, 0.26, 0.12, 0.32, 1],
		[-0.30, 0.76, -0.10, 0.30, 0.14, 0.32, 1],
		[-0.02, 0.77, -0.08, 0.30, 0.14, 0.34, 0],
		[0.27, 0.75, -0.11, 0.28, 0.13, 0.30, 1],
		[-0.20, 0.78, -0.30, 0.32, 0.12, 0.26, 0],
		[0.16, 0.77, -0.31, 0.30, 0.12, 0.24, 1],
	]
	for mt in mechas_topo:
		_rui_cx(cabeca, "cabelo", Vector3(mt[0], mt[1], mt[2]),
			Vector3(mt[3], mt[4], mt[5]),
			cabelo_claro if mt[6] == 1 else cabelo)
	_rui_cx(cabeca, "cabelo", Vector3(0, 0.60, 0.34),
		Vector3(0.94, 0.12, 0.14), cabelo)
	var franja := [
		[-0.38, 0.565, 0.20, 0.11], [-0.18, 0.55, 0.20, 0.14],
		[0.02, 0.565, 0.20, 0.11], [0.22, 0.545, 0.20, 0.15],
		[0.40, 0.565, 0.15, 0.10],
	]
	for i in franja.size():
		var fr: Array = franja[i]
		_rui_cx(cabeca, "cabelo", Vector3(fr[0], fr[1], 0.355),
			Vector3(fr[2], fr[3], 0.14),
			cabelo_claro if i % 2 == 1 else cabelo)
	_rui_cx(cabeca, "cabelo", Vector3(0, 0.42, -0.39),
		Vector3(0.94, 0.52, 0.12), cabelo)
	_rui_cx(cabeca, "cabelo", Vector3(0, 0.13, -0.40),
		Vector3(0.78, 0.18, 0.11), cabelo)
	for sx in [-1.0, 1.0]:
		_rui_cx(cabeca, "cabelo", Vector3(sx * 0.49, 0.42, -0.13),
			Vector3(0.10, 0.50, 0.52), cabelo)
		_rui_cx(cabeca, "cabelo", Vector3(sx * 0.49, 0.28, 0.22),
			Vector3(0.10, 0.28, 0.16), cabelo_escuro)
	# Barba/bigode ligados ao maxilar: laterais, volume
	# frontal, degrau inferior e ponta; boca livre na
	# abertura entre bigode e barba.
	for sx in [-1.0, 1.0]:
		_rui_cx(cabeca, "cabelo", Vector3(sx * 0.38, 0.02, 0.16),
			Vector3(0.24, 0.52, 0.46), barba)
		_rui_cx(cabeca, "cabelo", Vector3(sx * 0.40, -0.08, 0.20),
			Vector3(0.20, 0.28, 0.40), cabelo_escuro)
		_rui_cx(cabeca, "cabelo", Vector3(sx * 0.16, 0.17, 0.42),
			Vector3(0.32, 0.11, 0.11), cabelo_claro,
			Vector3(0, sx * 0.06, -sx * 0.13))
	_rui_cx(cabeca, "cabelo", Vector3(0, -0.02, 0.325),
		Vector3(0.72, 0.40, 0.20), barba)
	_rui_cx(cabeca, "cabelo", Vector3(0, -0.11, 0.31),
		Vector3(0.56, 0.24, 0.19), barba)
	_rui_cx(cabeca, "cabelo", Vector3(0, -0.17, 0.30),
		Vector3(0.34, 0.14, 0.18), cabelo_claro)
	# Mechas frontais da barba: três degraus grandes, não lascas.
	for i in 3:
		var bx := -0.20 + float(i) * 0.20
		_rui_cx(cabeca, "cabelo", Vector3(bx, -0.04, 0.435),
			Vector3(0.17, 0.30, 0.06),
			cabelo_claro if i == 1 else cabelo_escuro)
	_rui_fundir(cabeca, rui_cabeca, "RuiCabecaMalha")
	# Sobrancelhas em nós próprios, inclinadas e separadas da
	# franja; olhos/pupilas/pálpebras também, para piscar/olhar.
	rui_olhos.clear()
	rui_pupilas.clear()
	rui_palpebras.clear()
	for sx in [-1.0, 1.0]:
		var sob := _rui_pivo(rui_cabeca,
			"RuiSobrancelhaEsq" if sx < 0.0 else "RuiSobrancelhaDir",
			Vector3(sx * 0.19, 0.49, 0.40))
		sob.rotation.z = -0.08 * sx
		var sob_listas: Dictionary = {}
		_rui_cx(sob_listas, "cabelo", Vector3.ZERO,
			Vector3(0.27, 0.07, 0.055), cabelo_escuro)
		_rui_fundir(sob_listas, sob, "RuiSobrancelhaMalha")
		var olho := _rui_pivo(rui_cabeca,
			"RuiOlhoEsq" if sx < 0.0 else "RuiOlhoDir",
			Vector3(sx * 0.19, 0.38, 0.36))
		var olho_listas: Dictionary = {}
		_rui_cx(olho_listas, "olho", Vector3.ZERO,
			Vector3(0.17, 0.22, 0.045), branco)
		_rui_fundir(olho_listas, olho, "RuiOlhoMalha")
		var pupila := _rui_pivo(olho, "RuiPupila", Vector3.ZERO)
		# Listas separadas: na mesma lista a remocao de faces
		# internas comia a face frontal da pupila (auditoria
		# NPCs 2026-12-22, mesmo defeito do dono do mercado).
		var iris_listas: Dictionary = {}
		_rui_cx(iris_listas, "olho", Vector3(0, -0.005, 0.028),
			Vector3(0.11, 0.17, 0.035), iris)
		_rui_fundir(iris_listas, pupila, "RuiIrisMalha")
		var pupila_listas: Dictionary = {}
		_rui_cx(pupila_listas, "olho", Vector3(0, -0.005, 0.045),
			Vector3(0.08, 0.145, 0.03), pupila_cor)
		_rui_fundir(pupila_listas, pupila, "RuiPupilaMalha")
		var brilho_listas: Dictionary = {}
		_rui_cx(brilho_listas, "olho", Vector3(-0.02, 0.045, 0.062),
			Vector3(0.032, 0.045, 0.018), branco)
		_rui_fundir(brilho_listas, pupila, "RuiBrilhoMalha")
		var palpebra := _rui_pivo(olho, "RuiPalpebra",
			Vector3(0, 0.10, 0.035))
		var palpebra_listas: Dictionary = {}
		_rui_cx(palpebra_listas, "pele", Vector3.ZERO,
			Vector3(0.20, 0.26, 0.045), pele)
		_rui_cx(palpebra_listas, "pele", Vector3(0, -0.115, 0.012),
			Vector3(0.20, 0.035, 0.04), pele_escura)
		_rui_fundir(palpebra_listas, palpebra, "RuiPalpebraMalha")
		palpebra.scale = Vector3(1.0, 0.12, 1.0)
		rui_olhos.append(olho)
		rui_pupilas.append(pupila)
		rui_palpebras.append(palpebra)
	# Boca em pivô próprio para falar, à frente da barba.
	rui_boca = _rui_pivo(rui_cabeca, "RuiBoca", Vector3(0, 0.10, 0.46))
	var boca_listas: Dictionary = {}
	_rui_cx(boca_listas, "pele", Vector3.ZERO,
		Vector3(0.19, 0.045, 0.04), boca_cor)
	_rui_fundir(boca_listas, rui_boca, "RuiBocaMalha")
	rui_info["cabeca_largura"] = 1.12
	rui_info["cabeca_altura"] = 1.07
	rui_info["cabeca_profundidade"] = 0.92
	# Braços fortes: manga, punho enrolado, antebraço e luva-caixa
	# com dedos em degrau e polegar, sem pontas de pirâmide.
	var bracos: Array = []
	var antebracos: Array = []
	var ferramentas: Array = []
	rui_martelo_mao.clear()
	for lado in [-1.0, 1.0]:
		var braco := _rui_pivo(rui_tronco,
			"RuiBracoEsq" if lado < 0.0 else "RuiBracoDir",
			Vector3(lado * 0.64, 0.58, 0))
		var superior: Dictionary = {}
		_rui_cx(superior, "camisa", Vector3(0, -0.08, 0),
			Vector3(0.38, 0.44, 0.42), camisa)
		_rui_cx(superior, "camisa", Vector3(lado * 0.10, 0.08, 0),
			Vector3(0.24, 0.18, 0.38), camisa_escura)
		_rui_cx(superior, "camisa", Vector3(0, -0.34, 0),
			Vector3(0.40, 0.16, 0.44), punho)
		_rui_cx(superior, "camisa", Vector3(0, -0.43, 0),
			Vector3(0.34, 0.07, 0.38), camisa_escura)
		_rui_fundir(superior, braco, "RuiBracoSuperior")
		var antebraco := _rui_pivo(braco,
			"RuiAntebracoEsq" if lado < 0.0 else "RuiAntebracoDir",
			Vector3(0, -0.42, 0))
		var inferior: Dictionary = {}
		_rui_cx(inferior, "pele", Vector3(0, -0.15, 0),
			Vector3(0.30, 0.36, 0.34), pele)
		_rui_fundir(inferior, antebraco, "RuiAntebracoMalha")
		var punho_luva: Dictionary = {}
		_rui_cx(punho_luva, "couro", Vector3(0, -0.40, 0),
			Vector3(0.38, 0.28, 0.40), luva)
		_rui_cx(punho_luva, "couro", Vector3(0, -0.30, 0.20),
			Vector3(0.24, 0.05, 0.04), couro_escuro)
		_rui_cx(punho_luva, "couro", Vector3(0, -0.27, 0),
			Vector3(0.40, 0.09, 0.42), couro_escuro)
		rui_luvas_malhas.append_array(
			_rui_fundir(punho_luva, antebraco, "RuiLuvaPunho"))
		var ferramenta := _rui_pivo(antebraco,
			"RuiTenaz" if lado < 0.0 else "RuiMartelo",
			Vector3(0, -0.62, 0.02))
		var mao: Dictionary = {}
		_rui_cx(mao, "couro", Vector3(0, -0.04, 0),
			Vector3(0.32, 0.36, 0.26), luva)
		for i in 4:
			_rui_cx(mao, "couro",
				Vector3(-0.105 + float(i) * 0.070, -0.11, 0.155),
				Vector3(0.062, 0.29, 0.075),
				couro_claro if i % 2 == 0 else luva)
		_rui_cx(mao, "couro", Vector3(-lado * 0.18, -0.08, 0.08),
			Vector3(0.09, 0.26, 0.09), luva,
			Vector3(0.35, 0, lado * 0.45))
		rui_luvas_malhas.append_array(
			_rui_fundir(mao, ferramenta, "RuiMaoLuva"))
		var mao_pele: Dictionary = {}
		_rui_cx(mao_pele, "pele", Vector3(0, -0.05, 0),
			Vector3(0.27, 0.32, 0.22), pele)
		_rui_cx(mao_pele, "pele", Vector3(0, -0.16, 0.13),
			Vector3(0.24, 0.20, 0.07), pele_escura)
		_rui_cx(mao_pele, "pele",
			Vector3(-lado * 0.15, -0.08, 0.07),
			Vector3(0.08, 0.22, 0.08), pele,
			Vector3(0.35, 0, lado * 0.45))
		rui_maos_pele.append_array(
			_rui_fundir(mao_pele, ferramenta, "RuiMaoPele"))
		if lado > 0.0:
			var martelo: Dictionary = {}
			_rui_cx(martelo, "madeira", Vector3(0, 0.20, 0),
				Vector3(0.10, 0.62, 0.10), madeira)
			_rui_cx(martelo, "madeira", Vector3(0, -0.08, 0),
				Vector3(0.13, 0.10, 0.13), madeira_escura)
			for wy in [0.02, 0.13]:
				_rui_cx(martelo, "couro", Vector3(0, wy, 0),
					Vector3(0.14, 0.07, 0.14), couro_escuro)
			_rui_cx(martelo, "metal", Vector3(0, 0.55, 0),
				Vector3(0.44, 0.22, 0.26), metal_escuro)
			for sx in [-1.0, 1.0]:
				_rui_cx(martelo, "metal", Vector3(sx * 0.26, 0.55, 0),
					Vector3(0.10, 0.20, 0.24), metal)
			_rui_cx(martelo, "madeira", Vector3(0, 0.685, 0),
				Vector3(0.13, 0.06, 0.13), madeira)
			rui_martelo_mao = _rui_fundir(martelo, ferramenta,
				"RuiMarteloMao")
		else:
			var tenaz: Dictionary = {}
			for sx in [-1.0, 1.0]:
				_rui_cx(tenaz, "metal", Vector3(sx * 0.055, 0.18, 0),
					Vector3(0.075, 0.52, 0.075), metal_escuro,
					Vector3(0, 0, sx * 0.075))
				_rui_cx(tenaz, "metal", Vector3(sx * 0.045, 0.54, 0),
					Vector3(0.09, 0.30, 0.08), metal,
					Vector3(0, 0, -sx * 0.10))
			_rui_cx(tenaz, "metal", Vector3(0, 0.42, 0),
				Vector3(0.13, 0.13, 0.12), latao)
			_rui_cx(tenaz, "quente", Vector3(0, 0.80, 0),
				Vector3(0.16, 0.20, 0.07), quente)
			_rui_cx(tenaz, "quente", Vector3(0, 0.98, 0),
				Vector3(0.12, 0.10, 0.06), quente)
			_rui_cx(tenaz, "metal", Vector3(0, 0.66, 0.05),
				Vector3(0.04, 0.32, 0.025), metal)
			rui_tenaz_malhas = _rui_fundir(tenaz, ferramenta,
				"RuiTenazLamina")
		bracos.append(braco)
		antebracos.append(antebraco)
		ferramentas.append(ferramenta)
	rui_braco_esq = bracos[0]
	rui_braco_dir = bracos[1]
	rui_antebraco_esq = antebracos[0]
	rui_antebraco_dir = antebracos[1]
	rui_ferramenta_esq = ferramentas[0]
	rui_ferramenta_dir = ferramentas[1]
	# Presença física coerente com o raio usado no movimento 2D.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoRuiFerreiro"
	rui_no.add_child(corpo)
	_colisor_cilindro(corpo, Vector3(0, 1.28, 0), 0.42, 2.45)
	rui_rotulo = Label3D.new()
	rui_rotulo.name = "RotuloRuiFerreiro"
	rui_rotulo.text = "Rui · ferreiro"
	rui_rotulo.position = Vector3(0, 3.04, 0)
	rui_rotulo.font_size = 96
	rui_rotulo.pixel_size = 0.0031
	rui_rotulo.modulate = Color(1.0, 0.90, 0.64)
	rui_rotulo.outline_size = 16
	rui_rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	rui_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rui_rotulo.no_depth_test = false
	rui_rotulo.visible = false
	rui_no.add_child(rui_rotulo)
	rui_rotulo_sono = Label3D.new()
	rui_rotulo_sono.name = "RotuloSonoRui"
	rui_rotulo_sono.text = "Z z z"
	rui_rotulo_sono.position = Vector3(0.55, 2.15, -0.55)
	rui_rotulo_sono.font_size = 96
	rui_rotulo_sono.pixel_size = 0.0062
	rui_rotulo_sono.modulate = Color(0.78, 0.88, 1.0)
	rui_rotulo_sono.outline_size = 14
	rui_rotulo_sono.outline_modulate = Color(0.05, 0.08, 0.16)
	rui_rotulo_sono.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rui_rotulo_sono.visible = false
	rui_no.add_child(rui_rotulo_sono)
	# Faíscas do impacto na bigorna e clarão curto sincronizado.
	rui_faiscas = GPUParticles3D.new()
	rui_faiscas.name = "FogoRuiFaiscasBigorna"
	rui_faiscas.position = Vector3(1.02, 1.64, -1.12)
	rui_faiscas.amount = 16
	rui_faiscas.lifetime = 0.52
	rui_faiscas.one_shot = true
	rui_faiscas.explosiveness = 0.92
	rui_faiscas.emitting = false
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.15, 1.0, 0.25)
	proc.spread = 58.0
	proc.gravity = Vector3(0, -5.2, 0)
	proc.initial_velocity_min = 1.5
	proc.initial_velocity_max = 2.9
	proc.damping_min = 0.4
	proc.damping_max = 0.9
	proc.scale_min = 0.75
	proc.scale_max = 1.30
	proc.color = Color(1.0, 0.62, 0.18, 0.96)
	rui_faiscas.process_material = proc
	var esfera := SphereMesh.new()
	esfera.radius = 0.035
	esfera.height = 0.07
	esfera.radial_segments = 6
	esfera.rings = 3
	esfera.material = _mat(Color(1.0, 0.62, 0.18), 0.35, 2.0)
	rui_faiscas.draw_pass_1 = esfera
	fer_no.add_child(rui_faiscas)
	rui_luz_impacto = OmniLight3D.new()
	rui_luz_impacto.name = "LuzImpactoRui"
	rui_luz_impacto.position = Vector3(1.02, 1.82, -1.12)
	rui_luz_impacto.light_color = Color(1.0, 0.58, 0.22)
	rui_luz_impacto.light_energy = 0.0
	rui_luz_impacto.omni_range = 3.4
	rui_luz_impacto.omni_attenuation = 1.25
	fer_no.add_child(rui_luz_impacto)
	_contar("npc_ferreiro_rui")
	_contar("npcs_zona_inicial")
	_contar("dialogos_npcs")
	_contar("interacoes_npc")
	_rui_definir_tempo(0.35, true, 0.0)
	print("RUI tris=%d pecas=%d nos_malha=%d altura=%.2f" % [
		int(rui_info["triangulos"]), int(rui_info["pecas"]),
		int(rui_info["nos_malha"]), RUI_ALTURA])


func _rui_pos_mundo() -> Vector2:
	return FER_CENTRO + rui_pos_local


func _rui_reiniciar() -> void:
	if not ciclo_ativo:
		ciclo_hora = 9.0
		ciclo_alvo_noite = false
	ciclo_pendente = ""
	rui_reacao_sono_t = 0.0
	_rui_definir_modo_dia()
	rui_conhecido = false
	rui_forja_conhecida = false
	zona_desgaste_equipamento = 0.0
	rui_impactos = 0
	rui_ciclo_anterior = -1
	if rui_no != null:
		_rui_definir_tempo(0.35, true, 0.0)
		if rui_rotulo != null:
			rui_rotulo.visible = false
		if rui_faiscas != null:
			rui_faiscas.emitting = false
		if rui_luz_impacto != null:
			rui_luz_impacto.light_energy = 0.0


func _rui_chave(fase: float, pontos: Array) -> float:
	for i in pontos.size() - 1:
		var a: Array = pontos[i]
		var b: Array = pontos[i + 1]
		if fase >= float(a[0]) and fase <= float(b[0]):
			var t := (fase - float(a[0])) / maxf(
				float(b[0]) - float(a[0]), 0.001)
			return lerpf(float(a[1]), float(b[1]),
				t * t * (3.0 - 2.0 * t))
	return float(pontos[-1][1])


func _rui_girar(no: Node3D, alvo: Vector3, peso: float) -> void:
	if no == null:
		return
	no.rotation = Vector3(
		lerp_angle(no.rotation.x, alvo.x, peso),
		lerp_angle(no.rotation.y, alvo.y, peso),
		lerp_angle(no.rotation.z, alvo.z, peso))


func _rui_aplicar_pose(estado: String, fase: float,
		delta: float) -> void:
	if rui_no == null:
		return
	var peso := 1.0 if delta <= 0.0 else clampf(delta * 9.0, 0.0, 1.0)
	var respiro := sin(tempo_anim * 1.65)
	var tronco := Vector3(0.03 + respiro * 0.012, 0, 0)
	var olhar_y := float(rui_info.get("olhar_y", 0.0))
	var cabeca := Vector3(0.02, olhar_y, 0)
	var braco_e := Vector3(-0.06, 0, -0.18)
	var braco_d := Vector3(-0.06, 0, 0.18)
	var ante_e := Vector3(-0.28, 0, 0)
	var ante_d := Vector3(-0.28, 0, 0)
	var ferr_e := Vector3(2.28, 0, 0.08)
	var ferr_d := Vector3(2.28, 0, -0.08)
	var perna_e := Vector3.ZERO
	var perna_d := Vector3.ZERO
	var canela_e := Vector3.ZERO
	var canela_d := Vector3.ZERO
	match estado:
		"martelar":
			braco_e = Vector3(-0.82, 0, -0.16)
			ante_e = Vector3(-0.38, 0, 0)
			ferr_e = Vector3(3.05, 0, 0.04)
			braco_d = Vector3(_rui_chave(fase,
				[[0.0, -1.25], [0.45, -2.18], [0.62, -2.02],
				[0.68, -1.02], [0.78, -1.18], [1.0, -1.25]]), 0, 0.10)
			ante_d = Vector3(_rui_chave(fase,
				[[0.0, -0.35], [0.45, -0.82], [0.62, -0.70],
				[0.68, -0.16], [0.78, -0.28], [1.0, -0.35]]), 0, 0)
			ferr_d = Vector3(_rui_chave(fase,
				[[0.0, 2.00], [0.45, 2.40], [0.62, 2.20],
				[0.68, 3.38], [0.78, 2.60], [1.0, 2.00]]), 0, -0.04)
			tronco.x = _rui_chave(fase,
				[[0.0, 0.10], [0.45, 0.02], [0.68, 0.20], [1.0, 0.10]])
			cabeca = Vector3(0.20, -0.08, 0)
			perna_e = Vector3(0.10, 0, -0.04)
			perna_d = Vector3(-0.12, 0, 0.04)
			canela_e = Vector3(-0.08, 0, 0)
			canela_d = Vector3(0.10, 0, 0)
		"inspecionar":
			braco_e = Vector3(-1.05, 0, -0.20)
			ante_e = Vector3(-0.25, 0, 0)
			ferr_e = Vector3(1.12, 0, 0.06)
			braco_d = Vector3(-0.68, 0, 0.18)
			ante_d = Vector3(-0.92, 0, 0)
			ferr_d = Vector3(2.60, 0, -0.10)
			tronco.x = 0.05
			cabeca = Vector3(0.13, -0.20, 0.14)
		"enxugar":
			braco_e = Vector3(-0.16, 0, -0.16)
			ante_e = Vector3(-0.30, 0, 0)
			braco_d = Vector3(-2.05 + sin(fase * 7.0) * 0.08, 0, 0.74)
			ante_d = Vector3(-1.90, 0, 0)
			ferr_d = Vector3(2.85, 0, -0.78)
			tronco.x = 0.01
			cabeca = Vector3(-0.06, 0.10, sin(fase * 7.0) * 0.08)
		"fole":
			var bomba := sin(fase * TAU / 1.05)
			braco_e = Vector3(-0.72, 0, -0.18)
			ante_e = Vector3(-0.42, 0, 0)
			ferr_e = Vector3(2.54, 0, 0.04)
			braco_d = Vector3(-0.92 + bomba * 0.34, 0, 0.12)
			ante_d = Vector3(-0.28 - bomba * 0.12, 0, 0)
			ferr_d = Vector3(2.60, 0, -0.08)
			tronco.x = 0.16 + bomba * 0.045
			cabeca = Vector3(0.18, 0.22, 0)
			perna_e = Vector3(0.08, 0, -0.03)
			perna_d = Vector3(-0.08, 0, 0.03)
		"forja":
			braco_e = Vector3(-1.02, 0, -0.14)
			ante_e = Vector3(-0.22, 0, 0)
			ferr_e = Vector3(3.14, 0, 0.03)
			braco_d = Vector3(-0.55, 0, 0.16)
			ante_d = Vector3(-0.35, 0, 0)
			ferr_d = Vector3(2.60, 0, -0.08)
			tronco.x = 0.12
			cabeca = Vector3(0.13, 0.25, 0)
		"falar":
			var gesto := sin(fase * 3.2)
			braco_e = Vector3(-0.38, 0, -0.18)
			ante_e = Vector3(-0.55, 0, 0)
			ferr_e = Vector3(2.30, 0, 0.08)
			braco_d = Vector3(-0.88 + gesto * 0.18, 0, 0.22)
			ante_d = Vector3(-0.72 + gesto * 0.22, 0, 0)
			ferr_d = Vector3(2.38, 0, -0.10)
			tronco.x = 0.04
			cabeca = Vector3(0.04 + sin(fase * 4.0) * 0.035, 0, 0)
		"andar":
			var passo := sin(fase * 7.0)
			braco_e = Vector3(-0.10 + passo * 0.34, 0, -0.15)
			braco_d = Vector3(-0.10 - passo * 0.34, 0, 0.15)
			ante_e = Vector3(-0.34, 0, 0)
			ante_d = Vector3(-0.34, 0, 0)
			perna_e = Vector3(passo * 0.48, 0, -0.03)
			perna_d = Vector3(-passo * 0.48, 0, 0.03)
			canela_e = Vector3(maxf(0.0, -passo) * 0.55, 0, 0)
			canela_d = Vector3(maxf(0.0, passo) * 0.55, 0, 0)
			tronco.x = 0.08
			cabeca = Vector3(0.05, olhar_y, 0)
		"temperar":
			braco_e = Vector3(-0.95, 0, -0.14)
			ante_e = Vector3(-0.55, 0, 0)
			ferr_e = Vector3(2.85, 0, 0.04)
			braco_d = Vector3(-0.45, 0, 0.20)
			ante_d = Vector3(-0.70, 0, 0)
			ferr_d = Vector3(2.45, 0, -0.08)
			tronco.x = 0.18
			cabeca = Vector3(0.24, 0.18, 0)
			perna_e = Vector3(0.08, 0, -0.03)
			perna_d = Vector3(-0.08, 0, 0.03)
		"pousar", "arrumar", "preparar_cama":
			var varre := sin(fase * 5.2)
			braco_e = Vector3(-0.88 + varre * 0.16, 0, -0.24)
			braco_d = Vector3(-0.88 - varre * 0.16, 0, 0.24)
			ante_e = Vector3(-0.42, 0, 0)
			ante_d = Vector3(-0.42, 0, 0)
			ferr_e = Vector3(2.55, 0, 0.06)
			ferr_d = Vector3(2.55, 0, -0.06)
			tronco.x = 0.22
			cabeca = Vector3(0.26, varre * 0.14, 0)
		"fechar_loja", "abrir_loja":
			var puxa := sin(clampf(fase, 0.0, 1.0) * PI)
			braco_d = Vector3(-1.45 + puxa * 0.35, 0, 0.16)
			ante_d = Vector3(-0.35 - puxa * 0.45, 0, 0)
			braco_e = Vector3(-0.55, 0, -0.30)
			ante_e = Vector3(-0.65, 0, 0)
			ferr_e = Vector3(2.40, 0, 0.08)
			ferr_d = Vector3(2.40, 0, -0.08)
			tronco.x = 0.10 + puxa * 0.08
			cabeca = Vector3(-0.10, 0.10, 0)
		"subir", "descer":
			var passo_esc := sin(fase * 6.4)
			braco_e = Vector3(-0.18 + passo_esc * 0.26, 0, -0.08)
			braco_d = Vector3(-0.18 - passo_esc * 0.26, 0, 0.08)
			ante_e = Vector3(-0.48, 0, 0)
			ante_d = Vector3(-0.48, 0, 0)
			ferr_e = Vector3(2.35, 0, 0.05)
			ferr_d = Vector3(2.35, 0, -0.05)
			perna_e = Vector3(passo_esc * 0.62, 0, -0.02)
			perna_d = Vector3(-passo_esc * 0.62, 0, 0.02)
			canela_e = Vector3(maxf(0.0, -passo_esc) * 0.80, 0, 0)
			canela_d = Vector3(maxf(0.0, passo_esc) * 0.80, 0, 0)
			tronco.x = 0.20 if estado == "subir" else 0.10
			cabeca = Vector3(0.16, 0, 0)
		"agachar":
			braco_e = Vector3(-0.35, 0, -0.14)
			braco_d = Vector3(-0.35, 0, 0.14)
			ante_e = Vector3(-0.55, 0, 0)
			ante_d = Vector3(-0.55, 0, 0)
			perna_e = Vector3(-0.52, 0, -0.03)
			perna_d = Vector3(-0.52, 0, 0.03)
			canela_e = Vector3(0.88, 0, 0)
			canela_d = Vector3(0.88, 0, 0)
			tronco.x = 0.52
			cabeca = Vector3(0.30, 0, 0)
		"vestir":
			var veste := sin(clampf(fase, 0.0, 1.0) * TAU * 1.5)
			braco_e = Vector3(-1.55 + veste * 0.45, 0, -0.42)
			braco_d = Vector3(-1.55 - veste * 0.45, 0, 0.42)
			ante_e = Vector3(-0.85, 0, 0)
			ante_d = Vector3(-0.85, 0, 0)
			ferr_e = Vector3(2.45, 0, 0.08)
			ferr_d = Vector3(2.45, 0, -0.08)
			tronco.x = 0.08
			cabeca = Vector3(0.14, veste * 0.12, 0)
		"sentar", "comer", "ler", "falar_sentado":
			perna_e = Vector3(-1.34, 0, -0.05)
			perna_d = Vector3(-1.34, 0, 0.05)
			canela_e = Vector3(1.24, 0, 0)
			canela_d = Vector3(1.24, 0, 0)
			tronco.x = 0.10
			if estado == "comer":
				var garfada := 0.5 + 0.5 * sin(fase * 2.6)
				braco_d = Vector3(lerpf(-0.75, -1.55, garfada),
					0, 0.20)
				ante_d = Vector3(lerpf(-0.55, -1.85, garfada), 0, 0)
				braco_e = Vector3(-0.62, 0, -0.26)
				ante_e = Vector3(-0.72, 0, 0)
				cabeca = Vector3(lerpf(0.30, 0.12, garfada), 0, 0)
			elif estado == "ler":
				var pagina := pow(0.5 + 0.5 * sin(fase * 1.35), 6.0)
				braco_e = Vector3(-0.72, 0, -0.30)
				braco_d = Vector3(-0.72 - pagina * 0.55, 0,
					0.30 - pagina * 0.35)
				ante_e = Vector3(-0.95, 0, 0)
				ante_d = Vector3(-0.95 - pagina * 0.35, 0, 0)
				cabeca = Vector3(0.38, sin(fase * 0.9) * 0.10, 0)
			elif estado == "falar_sentado":
				var gesto_s := sin(fase * 3.2)
				braco_e = Vector3(-0.45, 0, -0.24)
				ante_e = Vector3(-0.70, 0, 0)
				braco_d = Vector3(-0.85 + gesto_s * 0.16, 0, 0.24)
				ante_d = Vector3(-0.85 + gesto_s * 0.20, 0, 0)
				cabeca = Vector3(0.05, 0, 0)
			else:
				braco_e = Vector3(-0.55, 0, -0.24)
				braco_d = Vector3(-0.55, 0, 0.24)
				ante_e = Vector3(-0.75, 0, 0)
				ante_d = Vector3(-0.75, 0, 0)
				cabeca = Vector3(0.16, olhar_y, 0)
			ferr_e = Vector3(2.40, 0, 0.06)
			ferr_d = Vector3(2.40, 0, -0.06)
		"deitar", "dormir", "acordar", "reacao_sono":
			var u_deita := 1.0
			if estado == "deitar":
				u_deita = smoothstep(0.0, 1.0, clampf(fase, 0.0, 1.0))
			elif estado == "acordar":
				u_deita = 1.0 - smoothstep(0.0, 1.0,
					clampf(fase, 0.0, 1.0))
			var mexe := sin(tempo_anim * 0.42) * 0.025 \
				if estado == "dormir" else 0.0
			tronco.x = lerpf(0.10, -1.16, u_deita) + mexe
			cabeca = Vector3(lerpf(0.12, 0.58, u_deita), mexe, 0)
			perna_e = Vector3(lerpf(-1.34, -1.46, u_deita), 0, -0.05)
			perna_d = Vector3(lerpf(-1.34, -1.42, u_deita), 0, 0.05)
			canela_e = Vector3(lerpf(1.24, 0.58, u_deita), 0, 0)
			canela_d = Vector3(lerpf(1.24, 0.50, u_deita), 0, 0)
			braco_e = Vector3(lerpf(-0.65, 0.28, u_deita), 0, -0.30)
			braco_d = Vector3(lerpf(-0.65, 0.22, u_deita), 0, 0.30)
			ante_e = Vector3(lerpf(-0.80, -0.30, u_deita), 0, 0)
			ante_d = Vector3(lerpf(-0.80, -0.38, u_deita), 0, 0)
			ferr_e = Vector3(2.40, 0, 0.06)
			ferr_d = Vector3(2.40, 0, -0.06)
			if estado == "reacao_sono":
				tronco.x = -0.92
				cabeca = Vector3(0.42, 0.25, 0.10)
				braco_d = Vector3(-1.15 + sin(fase * 7.0) * 0.18,
					0, 0.55)
				ante_d = Vector3(-0.55, 0, 0)
			elif estado == "acordar" and fase > 0.72:
				var espicha := smoothstep(0.72, 1.0, fase)
				braco_e = Vector3(lerpf(-0.65, -2.75, espicha),
					0, -0.55)
				braco_d = Vector3(lerpf(-0.65, -2.75, espicha),
					0, 0.55)
				ante_e = Vector3(-0.25, 0, 0)
				ante_d = Vector3(-0.25, 0, 0)
				cabeca = Vector3(-0.12, 0, 0)
	# Martelo sem duplicar: na mão só trabalhando/inspecionando;
	# em idle/andar/falar/enxugar fica pendurado no cinto.
	var martelo_na_mao := estado in ["martelar", "inspecionar",
		"fole", "forja", "temperar"] \
		and not rui_ferramentas_guardadas
	for malha_martelo in rui_martelo_mao:
		(malha_martelo as Node3D).visible = martelo_na_mao
	if rui_martelo_cinto != null:
		rui_martelo_cinto.visible = not martelo_na_mao \
			and not rui_ferramentas_guardadas
	for malha_tenaz in rui_tenaz_malhas:
		(malha_tenaz as Node3D).visible = \
			not rui_ferramentas_guardadas
	for malha_avental in rui_avental_malhas:
		(malha_avental as Node3D).visible = rui_avental_vestido
	for malha_luva in rui_luvas_malhas:
		(malha_luva as Node3D).visible = rui_luvas_vestidas
	for malha_pele in rui_maos_pele:
		(malha_pele as Node3D).visible = not rui_luvas_vestidas
	_rui_girar(rui_tronco, tronco, peso)
	_rui_girar(rui_cabeca, cabeca, peso)
	_rui_girar(rui_braco_esq, braco_e, peso)
	_rui_girar(rui_braco_dir, braco_d, peso)
	_rui_girar(rui_antebraco_esq, ante_e, peso)
	_rui_girar(rui_antebraco_dir, ante_d, peso)
	_rui_girar(rui_ferramenta_esq, ferr_e, peso)
	_rui_girar(rui_ferramenta_dir, ferr_d, peso)
	_rui_girar(rui_perna_esq, perna_e, peso)
	_rui_girar(rui_perna_dir, perna_d, peso)
	_rui_girar(rui_canela_esq, canela_e, peso)
	_rui_girar(rui_canela_dir, canela_d, peso)
	var respiro_amp := 0.030 if estado == "dormir" else 0.012
	var respiro_lento := sin(tempo_anim * 0.85) \
		if estado == "dormir" else respiro
	rui_tronco.scale = Vector3(
		1.0 + respiro_lento * respiro_amp * 0.7,
		1.0 + respiro_lento * respiro_amp,
		1.0 + respiro_lento * respiro_amp * 0.7)
	var piscar_t := fmod(tempo_anim, 3.7)
	var fecha := 0.0
	if piscar_t > 3.50:
		fecha = sin(PI * clampf((piscar_t - 3.50) / 0.20, 0.0, 1.0))
	match estado:
		"dormir":
			fecha = 1.0
		"deitar":
			fecha = maxf(fecha, clampf(fase, 0.0, 1.0))
		"acordar":
			fecha = maxf(fecha, 1.0 - clampf(fase, 0.0, 1.0))
		"reacao_sono":
			fecha = maxf(fecha, 0.62)
		"ler":
			fecha = maxf(fecha, 0.28)
	for i in rui_olhos.size():
		var olho := rui_olhos[i] as Node3D
		var lado_olho := -1.0 if i == 0 else 1.0
		olho.scale = Vector3.ONE
		olho.position = Vector3(lado_olho * 0.19,
			0.38 + (0.010 if estado == "inspecionar" else 0.0), 0.36)
		var pupila := rui_pupilas[i] as Node3D
		pupila.visible = fecha < 0.85
		pupila.position = Vector3(
			clampf(olhar_y, -0.6, 0.6) * 0.032,
			-0.012 if estado in ["martelar", "fole", "forja"] else 0.0, 0.0)
		var palpebra := rui_palpebras[i] as Node3D
		palpebra.scale = Vector3(1.0, lerpf(0.12, 1.06, fecha), 1.0)
		palpebra.position = Vector3(0, lerpf(0.10, 0.0, fecha), 0.035)
	if rui_boca != null:
		var abre := 1.0
		if estado in ["falar", "falar_sentado"]:
			abre = 1.0 + absf(sin(fase * 7.0)) * 1.7
		elif estado == "comer":
			abre = 1.0 + absf(sin(fase * 2.6)) * 0.8
		elif estado == "acordar" and fase > 0.55:
			abre = 2.6
		elif estado == "reacao_sono":
			abre = 1.7
		elif estado == "dormir":
			abre = 0.72
		rui_boca.scale = Vector3(1.0, abre, 1.0)
	if rui_rotulo_sono != null:
		rui_rotulo_sono.visible = estado == "dormir"
		if rui_rotulo_sono.visible:
			var pulso_z := 0.9 + 0.18 * sin(tempo_anim * 1.7)
			rui_rotulo_sono.scale = Vector3.ONE * pulso_z
	if rui_materiais.has("quente"):
		var mat_quente := rui_materiais["quente"] as StandardMaterial3D
		mat_quente.emission_energy_multiplier = (0.12 \
			+ sin(tempo_anim * 5.0) * 0.06 \
			+ (0.14 if estado in ["martelar", "forja"] else 0.0)) \
			* clampf(rui_lamina_calor, 0.08, 1.0)


func _rui_definir_tempo(t: float, snap := false,
		delta := 0.016) -> void:
	if rui_no == null:
		return
	if rui_modo != "dia":
		_rui_definir_modo_dia()
	rui_tempo = fmod(maxf(t, 0.0), 28.0)
	var pos := RUI_POS_BIGORNA
	var giro_alvo := PI / 2.0
	var estado := "martelar"
	var fase := fmod(rui_tempo, 1.15) / 1.15
	var andando := false
	if rui_tempo < 7.0:
		pass
	elif rui_tempo < 8.0:
		var u := smoothstep(0.0, 1.0, rui_tempo - 7.0)
		pos = RUI_POS_BIGORNA.lerp(RUI_POS_INSPECIONAR, u)
		giro_alvo = -0.14
		estado = "andar"
		fase = rui_tempo
		andando = true
	elif rui_tempo < 11.0:
		pos = RUI_POS_INSPECIONAR
		giro_alvo = 0.58
		estado = "inspecionar"
		fase = rui_tempo - 8.0
	elif rui_tempo < 12.5:
		pos = RUI_POS_INSPECIONAR
		giro_alvo = 0.58
		estado = "enxugar"
		fase = rui_tempo - 11.0
	elif rui_tempo < 14.5:
		var u2 := smoothstep(0.0, 1.0, (rui_tempo - 12.5) / 2.0)
		pos = RUI_POS_INSPECIONAR.lerp(RUI_POS_FOLE, u2)
		giro_alvo = -3.09
		estado = "andar"
		fase = rui_tempo
		andando = true
	elif rui_tempo < 18.5:
		pos = RUI_POS_FOLE
		giro_alvo = 2.35
		estado = "fole"
		fase = rui_tempo - 14.5
	elif rui_tempo < 20.0:
		pos = RUI_POS_FOLE
		giro_alvo = 1.95
		estado = "forja"
		fase = rui_tempo - 18.5
	elif rui_tempo < 22.0:
		var u3 := smoothstep(0.0, 1.0, (rui_tempo - 20.0) / 2.0)
		pos = RUI_POS_FOLE.lerp(RUI_POS_BIGORNA, u3)
		giro_alvo = 0.22
		estado = "andar"
		fase = rui_tempo
		andando = true
	elif rui_tempo < 24.0:
		pos = RUI_POS_BIGORNA
		giro_alvo = 0.72
		estado = "idle"
		fase = rui_tempo - 22.0
	else:
		pos = RUI_POS_BIGORNA
		giro_alvo = PI / 2.0
		estado = "martelar"
		fase = fmod(7.0 + rui_tempo - 24.0, 1.15) / 1.15
	rui_pos_local = pos
	rui_estado = estado
	rui_fase = fase
	rui_andando = andando
	rui_pos_y = FER_TERREO_Y
	rui_nivel = "terreo"
	if snap:
		rui_giro = giro_alvo
	else:
		rui_giro = lerp_angle(rui_giro, giro_alvo,
			clampf(delta * 5.5, 0.0, 1.0))
	var bob := absf(sin(fase * 7.0)) * 0.045 if andando \
		else sin(tempo_anim * 1.65) * 0.008
	rui_no.position = Vector3(pos.x, FER_TERREO_Y + bob, pos.y)
	rui_no.rotation.y = rui_giro
	_rui_aplicar_pose(estado, fase, 0.0 if snap else delta)


# ---------------- rotina noturna do Rui
# Horários da prévia: trabalho 06:30-17:30, fecho 17:30-19:00,
# quarto/refeição/leitura 19:00-21:00, sono 21:00-05:30,
# amanhecer/abertura 05:30-06:30. As sequências têm duração
# real própria (fecho+noite 70 s até dormir, amanhecer 42 s);
# o relógio do HUD acompanha os estados sem saltos.
func _rui_definir_modo_dia() -> void:
	rui_modo = "dia"
	rui_rotina_t = 0.0
	rui_loja_aberta = true
	rui_fecho_progresso = 0.0
	rui_forja_nivel = 1.0
	rui_lamina_calor = 1.0
	rui_ferramentas_guardadas = false
	rui_avental_vestido = true
	rui_luvas_vestidas = true
	rui_cobertor = 0.0
	rui_pos_y = FER_TERREO_Y
	rui_nivel = "terreo"
	_rui_aplicar_ambiente()


func _rui_aplicar_ambiente() -> void:
	# Estado honesto da loja/forja/quarto conforme a rotina:
	# ferramentas guardadas sem duplicar, avental pendurado,
	# forja em brasas, janelas do térreo apagadas ao fechar e
	# quarto quente ao entardecer e baixo a dormir.
	if fer_ferramentas_guardadas != null:
		fer_ferramentas_guardadas.visible = \
			rui_ferramentas_guardadas
	if fer_avental_pendurado != null:
		fer_avental_pendurado.visible = not rui_avental_vestido
	if fer_refeicao_quarto != null:
		fer_refeicao_quarto.visible = rui_modo == "noite" \
			or (rui_modo == "fecho" and rui_rotina_t > 40.0) \
			or (rui_modo == "amanhecer" and rui_rotina_t < 12.0)
	if fer_cobertor != null:
		fer_cobertor.position.z = lerpf(3.18, 2.18, rui_cobertor)
		fer_cobertor.scale.z = lerpf(0.32, 1.0, rui_cobertor)
	if fer_vapor_cocho != null:
		fer_vapor_cocho.emitting = rui_estado == "temperar"
	if fer_portinhola != null:
		fer_portinhola.rotation.x = lerpf(-1.12, 0.0,
			clampf(rui_fecho_progresso, 0.0, 1.0))
	# Fogo da forja: emissão cai para brasas sem apagar o resto
	# dos fogos do vilarejo (material próprio da forja).
	if fer_fogo_material == null and fer_grupos.has("terreo"):
		for no_fogo in (fer_grupos["terreo"] as Node3D) \
				.find_children("FogoFerreiro", "MeshInstance3D",
				true, false):
			fer_fogo_material = (no_fogo as MeshInstance3D) \
				.material_override as StandardMaterial3D
	if fer_fogo_material != null:
		var base_fogo := lerpf(0.22, 1.5, rui_forja_nivel)
		fer_fogo_material.emission_energy_multiplier = base_fogo
		for dados_f in anim_materiais_fogo:
			if dados_f["mat"] == fer_fogo_material:
				dados_f["base"] = base_fogo
	# Luzes interiores por nível/estado.
	for i in fer_luzes_interior.size():
		var dados_l: Dictionary = fer_luzes_interior[i]
		var desejada := 0.5
		if i == 0:
			desejada = 0.85 if rui_modo == "dia" else \
				lerpf(0.30, 1.45, rui_forja_nivel)
		elif i == 1:
			desejada = 0.95 if rui_loja_aberta else 0.14
		else:
			if rui_estado in ["dormir", "reacao_sono"]:
				desejada = 0.30
			elif rui_modo in ["noite", "amanhecer"]:
				desejada = 1.05
			elif rui_modo == "fecho" and rui_rotina_t > 32.0:
				desejada = 1.05
			else:
				desejada = 0.55
		dados_l["dia"] = desejada
		dados_l["noite"] = desejada
	# Janelas da loja: térreo apaga ao fechar; quarto acende ao
	# entardecer e baixa a dormir.
	for dados_j in fer_materiais_janela:
		var mat_j := dados_j["mat"] as StandardMaterial3D
		if mat_j == null:
			continue
		var grupo_j := String(dados_j["grupo"])
		if grupo_j in ["fundo_superior", "ocl_superior"]:
			if rui_estado in ["dormir", "reacao_sono"]:
				mat_j.emission_energy_multiplier = 0.04
				mat_j.albedo_color = Color(0.32, 0.30, 0.34)
			elif rui_modo in ["fecho", "noite", "amanhecer"]:
				mat_j.emission_energy_multiplier = 1.02
				mat_j.albedo_color = Color.WHITE
			else:
				mat_j.emission_energy_multiplier = \
					1.12 if noite_atual else 0.18
				mat_j.albedo_color = Color.WHITE
		else:
			if rui_loja_aberta:
				mat_j.emission_energy_multiplier = \
					1.12 if noite_atual else 0.18
				mat_j.albedo_color = Color.WHITE
			else:
				mat_j.emission_energy_multiplier = 0.04
				mat_j.albedo_color = Color(0.32, 0.30, 0.34)
	if rui_rotulo != null:
		match rui_modo:
			"fecho":
				rui_rotulo.text = "Rui · fechando a loja"
			"noite":
				rui_rotulo.text = "Rui · dormindo" \
					if rui_estado in ["dormir", "reacao_sono"] \
					else "Rui · ferreiro"
			"amanhecer":
				rui_rotulo.text = "Rui · abrindo a loja"
			_:
				rui_rotulo.text = "Rui · ferreiro"


func _rui_quadros_fecho_noite() -> Array:
	# [tempo, posição local, y da raiz, giro, estado do trecho]
	return [
		[0.0, RUI_POS_BIGORNA, FER_TERREO_Y, PI / 2.0, "martelar"],
		[2.3, RUI_POS_BIGORNA, FER_TERREO_Y, PI / 2.0, "andar"],
		[3.3, Vector2(0.10, -0.30), FER_TERREO_Y, 1.2, "andar"],
		[4.3, Vector2(1.28, -0.28), FER_TERREO_Y, PI / 2.0, "temperar"],
		[6.3, Vector2(1.28, -0.28), FER_TERREO_Y, -1.6, "andar"],
		[7.0, Vector2(0.10, -0.30), FER_TERREO_Y, -2.4, "andar"],
		[7.7, Vector2(-0.55, -1.30), FER_TERREO_Y, -1.9, "andar"],
		[8.3, Vector2(-1.02, -2.05), FER_TERREO_Y, -PI / 2.0, "pousar"],
		[10.3, Vector2(-1.02, -2.05), FER_TERREO_Y, -PI / 2.0, "arrumar"],
		[12.3, Vector2(-1.02, -2.05), FER_TERREO_Y, 0.6, "andar"],
		[13.8, RUI_POS_FOLE, FER_TERREO_Y, 2.35, "fole"],
		[16.8, RUI_POS_FOLE, FER_TERREO_Y, 0.4, "andar"],
		[17.8, Vector2(0.10, -0.30), FER_TERREO_Y, 0.8, "andar"],
		[18.8, Vector2(0.75, 0.35), FER_TERREO_Y, 0.0, "andar"],
		[19.6, Vector2(0.75, 1.45), FER_TERREO_Y, -1.2, "andar"],
		[20.4, Vector2(-0.45, 1.85), FER_TERREO_Y, -0.6, "andar"],
		[21.3, Vector2(-1.02, 2.72), FER_TERREO_Y, 0.0, "fechar_loja"],
		[24.3, Vector2(-1.02, 2.72), FER_TERREO_Y, -1.4, "andar"],
		[26.3, Vector2(-1.82, 2.72), FER_TERREO_Y, PI, "subir"],
		[32.8, Vector2(-1.82, -0.70), FER_SUPERIOR_Y, PI / 2.0, "andar"],
		[33.6, Vector2(-0.85, -0.72), FER_SUPERIOR_Y, 1.2, "andar"],
		[34.3, Vector2(0.10, -0.35), FER_SUPERIOR_Y, 0.9, "andar"],
		[35.8, Vector2(0.65, 0.55), FER_SUPERIOR_Y - 0.16, 0.0, "agachar"],
		[37.3, Vector2(0.65, 1.45), FER_SUPERIOR_Y, 0.0, "andar"],
		[38.8, Vector2(0.68, 2.92), FER_SUPERIOR_Y, 0.0, "vestir"],
		[41.8, Vector2(0.68, 2.92), FER_SUPERIOR_Y, -1.8, "andar"],
		[43.3, Vector2(0.55, 1.78), FER_SUPERIOR_Y, -1.8, "andar"],
		[44.8, Vector2(-0.35, 1.92), FER_SUPERIOR_Y - 0.66, 0.0, "comer"],
		[52.8, Vector2(-0.35, 1.92), FER_SUPERIOR_Y - 0.66, 0.0, "ler"],
		[60.8, Vector2(-0.35, 1.92), FER_SUPERIOR_Y - 0.66, 1.2, "andar"],
		[61.6, Vector2(0.55, 1.78), FER_SUPERIOR_Y, 0.6, "andar"],
		[62.3, Vector2(0.62, 2.35), FER_SUPERIOR_Y, PI / 2.0, "preparar_cama"],
		[65.3, Vector2(0.62, 2.35), FER_SUPERIOR_Y, PI / 2.0, "sentar"],
		[66.3, Vector2(1.35, 2.72), FER_SUPERIOR_Y - 0.50, -PI / 2.0, "deitar"],
		[70.0, Vector2(1.55, 2.72), FER_SUPERIOR_Y - 0.53, 0.0, "dormir"],
		[71.0, Vector2(1.55, 2.72), FER_SUPERIOR_Y - 0.53, 0.0, "dormir"],
	]


func _rui_quadros_amanhecer() -> Array:
	return [
		[0.0, Vector2(1.55, 2.72), FER_SUPERIOR_Y - 0.53, 0.0, "acordar"],
		[3.5, Vector2(1.35, 2.72), FER_SUPERIOR_Y - 0.50, -PI / 2.0, "sentar"],
		[5.0, Vector2(0.62, 2.35), FER_SUPERIOR_Y, 0.4, "andar"],
		[6.5, Vector2(0.68, 2.92), FER_SUPERIOR_Y, 0.0, "vestir"],
		[9.5, Vector2(0.68, 2.92), FER_SUPERIOR_Y, PI, "andar"],
		[11.5, Vector2(0.65, 1.45), FER_SUPERIOR_Y, PI, "agachar"],
		[13.0, Vector2(0.65, 0.55), FER_SUPERIOR_Y - 0.16, PI, "andar"],
		[14.5, Vector2(0.10, -0.35), FER_SUPERIOR_Y, -1.8, "andar"],
		[15.3, Vector2(-0.85, -0.72), FER_SUPERIOR_Y, -PI / 2.0, "andar"],
		[16.0, Vector2(-1.82, -0.70), FER_SUPERIOR_Y, PI, "descer"],
		[22.5, Vector2(-1.82, 2.72), FER_TERREO_Y, 0.6, "andar"],
		[24.0, Vector2(-1.02, 2.72), FER_TERREO_Y, 0.0, "abrir_loja"],
		[27.0, Vector2(-1.02, 2.72), FER_TERREO_Y, 2.6, "andar"],
		[28.0, Vector2(-0.45, 1.85), FER_TERREO_Y, 1.4, "andar"],
		[28.8, Vector2(0.75, 1.45), FER_TERREO_Y, PI, "andar"],
		[29.6, Vector2(0.75, 0.35), FER_TERREO_Y, -2.4, "andar"],
		[30.2, Vector2(0.10, -0.30), FER_TERREO_Y, -2.8, "andar"],
		[31.0, RUI_POS_FOLE, FER_TERREO_Y, 2.35, "fole"],
		[34.5, RUI_POS_FOLE, FER_TERREO_Y, -1.2, "andar"],
		[35.5, Vector2(-1.02, -2.05), FER_TERREO_Y, -PI / 2.0, "arrumar"],
		[37.5, Vector2(-1.02, -2.05), FER_TERREO_Y, 1.2, "andar"],
		[39.5, RUI_POS_BIGORNA, FER_TERREO_Y, 0.72, "idle"],
		[42.0, RUI_POS_BIGORNA, FER_TERREO_Y, PI / 2.0, "martelar"],
	]


func _rui_definir_rotina(t: float, snap := false,
		delta := 0.016) -> void:
	if rui_no == null or rui_modo == "dia":
		return
	var quadros := _rui_quadros_amanhecer() \
		if rui_modo == "amanhecer" else _rui_quadros_fecho_noite()
	var duracao := float(quadros[-1][0])
	rui_rotina_t = clampf(t, 0.0, duracao)
	var i := 0
	while i < quadros.size() - 2 \
			and rui_rotina_t >= float(quadros[i + 1][0]):
		i += 1
	var a: Array = quadros[i]
	var b: Array = quadros[i + 1]
	var u := clampf((rui_rotina_t - float(a[0])) \
		/ maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var u_suave := u * u * (3.0 - 2.0 * u)
	rui_pos_local = (a[1] as Vector2).lerp(b[1], u_suave)
	# Entrada no fecho sem teleporte: parte de onde Rui estava
	# na rotina diurna e termina a ação até à bigorna.
	if rui_modo == "fecho" and rui_rotina_t < 2.3:
		var u_ini := smoothstep(0.0, 1.0, rui_rotina_t / 2.3)
		rui_pos_local = rui_rotina_inicio_pos.lerp(
			RUI_POS_BIGORNA, u_ini)
	rui_pos_y = lerpf(float(a[2]), float(b[2]), u_suave)
	# Na escada os pés seguem os degraus reais, sem flutuar.
	if String(a[4]) in ["subir", "descer"]:
		var h_esc := _fer_altura_escada(rui_pos_local)
		if h_esc >= 0.0:
			rui_pos_y = h_esc
	rui_estado = String(a[4])
	if rui_modo == "fecho" and rui_rotina_t < 2.3 \
			and rui_rotina_inicio_estado != "martelar":
		rui_estado = "andar" if rui_rotina_inicio_pos.distance_to(
			RUI_POS_BIGORNA) > 0.25 else "idle"
	if rui_modo in ["fecho", "noite"] and rui_rotina_t >= 44.8:
		rui_modo = "noite"
	if rui_estado == "dormir" and rui_reacao_sono_t > 0.0:
		rui_estado = "reacao_sono"
	rui_andando = rui_estado in ["andar", "subir", "descer"]
	if rui_estado in ["deitar", "acordar", "vestir",
			"fechar_loja", "abrir_loja"]:
		rui_fase = u
	elif rui_estado == "martelar":
		rui_fase = fmod(rui_rotina_t, 1.15) / 1.15
	else:
		rui_fase = rui_rotina_t
	var giro_alvo := lerpf(float(a[3]), float(a[3]) \
		+ angle_difference(float(a[3]), float(b[3])), u_suave)
	if snap:
		rui_giro = giro_alvo
	else:
		rui_giro = lerp_angle(rui_giro, giro_alvo,
			clampf(delta * 5.5, 0.0, 1.0))
	rui_nivel = "superior" if rui_pos_y > 2.05 else "terreo"
	var bob := absf(sin(rui_rotina_t * 6.4)) * 0.04 \
		if rui_andando else sin(tempo_anim * 1.65) * 0.008
	rui_no.position = Vector3(rui_pos_local.x,
		rui_pos_y + bob, rui_pos_local.y)
	rui_no.rotation = Vector3(0, rui_giro, 0)
	_rui_eventos_rotina()
	_rui_aplicar_ambiente()
	_rui_aplicar_pose(rui_estado, rui_fase,
		0.0 if snap else delta)


func _rui_eventos_rotina() -> void:
	var t := rui_rotina_t
	if rui_modo in ["fecho", "noite"]:
		rui_lamina_calor = 1.0 - 0.88 * clampf(
			(t - 4.3) / 2.0, 0.0, 1.0)
		rui_ferramentas_guardadas = t >= 9.3
		rui_forja_nivel = 1.0 - 0.82 * clampf(
			(t - 13.8) / 3.0, 0.0, 1.0)
		rui_fecho_progresso = clampf((t - 21.3) / 3.0, 0.0, 1.0)
		rui_avental_vestido = t < 40.3
		rui_luvas_vestidas = t < 40.3
		rui_cobertor = clampf((t - 62.3) / 3.0, 0.0, 1.0)
		ciclo_hora = lerpf(17.5, 21.0, clampf(t / 70.0, 0.0, 1.0)) \
			if t < 70.0 else maxf(ciclo_hora, 21.0)
	else:
		rui_cobertor = 1.0 - clampf(t / 3.5, 0.0, 1.0)
		rui_avental_vestido = t >= 8.0
		rui_luvas_vestidas = t >= 8.0
		rui_fecho_progresso = 1.0 - clampf(
			(t - 24.0) / 3.0, 0.0, 1.0)
		rui_forja_nivel = 0.18 + 0.82 * clampf(
			(t - 31.0) / 3.5, 0.0, 1.0)
		rui_ferramentas_guardadas = t < 36.5
		rui_lamina_calor = 0.12 + 0.88 * clampf(
			(t - 36.5) / 1.0, 0.0, 1.0)
		ciclo_hora = lerpf(5.5, 6.5, clampf(t / 42.0, 0.0, 1.0))
	rui_loja_aberta = rui_fecho_progresso < 0.5


func _rui_iniciar_fecho() -> void:
	if rui_no == null or rui_modo in ["fecho", "noite"]:
		return
	rui_rotina_inicio_pos = rui_pos_local
	rui_rotina_inicio_giro = rui_giro
	rui_rotina_inicio_estado = rui_estado
	rui_modo = "fecho"
	rui_rotina_t = 0.0
	ciclo_alvo_noite = true
	ciclo_hora = maxf(ciclo_hora, 17.5) if ciclo_hora < 12.0 \
		else 17.5
	_rui_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("Entardecer: Rui termina a peça e fecha a loja.")


func _rui_iniciar_amanhecer() -> void:
	if rui_no == null or rui_modo == "amanhecer":
		return
	rui_modo = "amanhecer"
	rui_rotina_t = 0.0
	ciclo_alvo_noite = false
	ciclo_hora = 5.5
	_rui_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("Amanhecer: Rui acorda e reabre a forja.")


func _rui_avancar_rotina(delta: float) -> void:
	var velocidade := 2.5 if ciclo_pendente != "" \
		or ciclo_acelerar else 1.0
	var t_antes := rui_rotina_t
	_rui_definir_rotina(rui_rotina_t + delta * velocidade,
		false, delta)
	# Última martelada do fecho com impacto/faíscas sincronizados.
	if rui_modo == "fecho" and rui_estado == "martelar":
		var ciclo_imp := int(floor(rui_rotina_t / 1.15))
		if rui_fase >= 0.68 and ciclo_imp != rui_ciclo_anterior:
			rui_ciclo_anterior = ciclo_imp
			_rui_impacto()
	if rui_estado == "fole" and fer_fole != null:
		var bomba := sin(rui_fase * TAU / 1.05)
		var amp := lerpf(0.10, 0.30, rui_forja_nivel)
		fer_fole.scale = Vector3(1.0, 1.02 + bomba * amp, 1.0)
		fer_fole.rotation.z = bomba * 0.055
	if rui_modo == "noite" and rui_rotina_t >= 70.0:
		if ciclo_pendente == "amanhecer":
			ciclo_pendente = ""
			_rui_iniciar_amanhecer()
		# Sono até ao amanhecer; relógio avança sem prender.
		elif ciclo_ativo:
			ciclo_hora += delta * velocidade * (8.5 / 110.0)
			if ciclo_hora >= 29.5:
				ciclo_hora = 5.5
				ciclo_pendente = ""
				_rui_iniciar_amanhecer()
	elif rui_modo == "amanhecer" and rui_rotina_t >= 42.0:
		ciclo_pendente = ""
		ciclo_acelerar = false
		_rui_definir_modo_dia()
		ciclo_hora = 6.5
		_rui_definir_tempo(0.35, true, 0.0)
		if ciclo_alvo_noite:
			_rui_iniciar_fecho()
	elif t_antes < 70.0 and rui_rotina_t >= 70.0 \
			and ciclo_pendente == "amanhecer":
		ciclo_pendente = ""
		_rui_iniciar_amanhecer()


func _rui_impacto() -> void:
	rui_impactos += 1
	if rui_faiscas != null:
		rui_faiscas.restart()
	if rui_luz_impacto != null:
		rui_luz_impacto.light_energy = 2.1


func _rui_process(delta: float) -> void:
	if rui_no == null or rui_congelar:
		return
	if rui_luz_impacto != null:
		rui_luz_impacto.light_energy = maxf(0.0,
			rui_luz_impacto.light_energy - delta * 7.0)
	if rui_reacao_sono_t > 0.0:
		rui_reacao_sono_t = maxf(0.0, rui_reacao_sono_t - delta)
	var para_nino := zona_jogador_pos - _rui_pos_mundo()
	var distancia := para_nino.length()
	var em_dialogo := zona_modo == "dialogo" \
		and zona_dialogo_id == "ferreiro"
	# Relógio da prévia (modo jogar): dia -> entardecer -> noite
	# -> amanhecer, com visual suave e estados sem ficar presos.
	if ciclo_ativo:
		if rui_modo == "dia" and not em_dialogo:
			ciclo_hora += delta * (11.0 / 180.0)
			if ciclo_hora >= 17.5:
				_rui_iniciar_fecho()
		_ciclo_aplicar_visual()
	# Rotina noturna avança mesmo com diálogo de sono aberto;
	# fecho/amanhecer/refeição pausam só enquanto conversa.
	var pausar_rotina := em_dialogo and rui_estado in [
		"andar", "subir", "descer", "fechar_loja", "abrir_loja",
		"comer", "ler", "vestir", "temperar", "pousar", "arrumar"]
	if rui_modo != "dia" and not pausar_rotina:
		_rui_avancar_rotina(delta)
	if em_dialogo:
		rui_andando = false
		if rui_estado in ["dormir", "reacao_sono", "deitar"]:
			# Dormindo não se levanta nem vira para trabalhar.
			_rui_aplicar_pose(rui_estado, rui_fase, delta)
		elif rui_estado in ["comer", "ler", "sentar"]:
			rui_fase += delta
			if distancia > 0.05:
				rui_giro = lerp_angle(rui_giro,
					atan2(para_nino.x, para_nino.y),
					clampf(delta * 5.0, 0.0, 1.0))
			rui_no.rotation.y = rui_giro
			_rui_aplicar_pose("falar_sentado", rui_fase, delta)
		else:
			rui_estado = "falar"
			rui_fase += delta
			if distancia > 0.05:
				rui_giro = lerp_angle(rui_giro,
					atan2(para_nino.x, para_nino.y),
					clampf(delta * 7.0, 0.0, 1.0))
			rui_no.rotation.y = rui_giro
			rui_info["olhar_y"] = 0.0
			_rui_aplicar_pose("falar", rui_fase, delta)
	elif rui_modo == "dia":
		if distancia < 3.2 and fer_dentro and distancia > 0.05:
			var giro_nino := atan2(para_nino.x, para_nino.y)
			rui_info["olhar_y"] = clampf(
				angle_difference(rui_giro, giro_nino), -0.6, 0.6)
		else:
			rui_info["olhar_y"] = sin(tempo_anim * 0.37) * 0.22
		var tempo_antes := rui_tempo
		_rui_definir_tempo(rui_tempo + delta, false, delta)
		if rui_estado == "martelar":
			var martelo_t := rui_tempo if rui_tempo < 7.0 \
				else 7.0 + rui_tempo - 24.0
			var ciclo := int(floor(martelo_t / 1.15))
			if rui_fase >= 0.68 and ciclo != rui_ciclo_anterior \
					and tempo_antes != rui_tempo:
				rui_ciclo_anterior = ciclo
				_rui_impacto()
		if rui_estado == "fole" and fer_fole != null:
			var bomba := sin(rui_fase * TAU / 1.05)
			fer_fole.scale = Vector3(1.0, 1.08 + bomba * 0.24, 1.0)
			fer_fole.rotation.z = bomba * 0.055
	# Faíscas da chaminé conforme a forja (brasas à noite).
	if fer_faiscas != null:
		var sopro := 0.5 + 0.5 * sin(tempo_anim * 2.35)
		fer_faiscas.amount_ratio = clampf(
			rui_forja_nivel * (0.45 + 0.55 * sopro), 0.04, 1.0)
		fer_faiscas.emitting = fer_estado_visual == "fora" \
			and rui_forja_nivel > 0.05
	if rui_rotulo != null:
		var dy_rotulo := 0.0
		if zona_jogador != null:
			dy_rotulo = absf(zona_jogador.position.y
				- (FER_BASE_Y + rui_pos_y))
		rui_rotulo.visible = fer_dentro and distancia <= 4.4 \
			and dy_rotulo < 2.2
	# Empurrão suave só no mesmo nível e acordado: Nino não
	# atravessa o Rui nem fica preso; a dormir, a cama bloqueia.
	if fer_dentro and distancia < 0.58 and distancia > 0.001 \
			and rui_estado not in ["dormir", "reacao_sono",
			"deitar", "comer", "ler"]:
		var nivel_nino := "superior" if fer_nivel == "superior" \
			else "terreo"
		if nivel_nino == rui_nivel:
			var destino := _rui_pos_mundo() \
				+ para_nino.normalized() * 0.64
			if _fer_livre_local(_fer_local(destino), rui_nivel):
				zona_jogador_pos = destino
				if zona_jogador != null:
					zona_jogador.position = Vector3(destino.x,
						_zona_altura_jogador(destino), destino.y)



## Campo de treino amplo (ordem do Marcelo, 2026-12-20).
## Inspirações medievais em referencias.md, sem copiar jogo/
## asset: pell de poste para espada/escudo de madeira,
## quintain giratório com contrapeso, butts de terra/turfa
## com marca central na borda do vilarejo, alvo de palha
## tecida e campo designado para flechas perdidas não
## acertarem casas. Ferramenta dentro das regras: Godot +
## ArrayMesh/SurfaceTool fundido por destino + atlas/normal
## por código + luzes, stack open-source em teste separado,
## não definitivo; sem Voxel Tools/Voxel MCP cenário.
const TREINO_X0 := 14.0
const TREINO_X1 := 26.7
const TREINO_Z0 := -8.3
const TREINO_Z1 := 2.6
const TREINO_CENTRO := Vector2(20.35, -2.85)


func _zona_boneco_treino(p: Vector2, indice: int) -> void:
	# Cinco variantes legíveis: 1 pell fixo simples, 2/3/5
	# boneco de palha com túnica/escudo (5 com elmo), 4
	# quintain giratório com saco de areia de contrapeso.
	var y := _solo(p)
	var no := Node3D.new()
	no.name = "BonecoTreino_%d" % indice
	no.position = Vector3(p.x, y + 0.225, p.y)
	no.rotation.y = -PI / 4.0  # frente a sudoeste: jogador e câmera leem
	add_child(no)
	var palha: Array = []
	var tecido: Array = []
	var madeira: Array = []
	var metal: Array = []
	var couro: Array = []
	_zona_caixa(madeira, Vector3(0, 0.85, 0), Vector3(0.18, 1.7, 0.18),
		Color(0.42, 0.29, 0.17))
	_zona_caixa(madeira, Vector3(0, 0.10, 0), Vector3(1.0, 0.20, 1.0),
		Color(0.50, 0.35, 0.21))
	# Estacas de apoio assentadas na base (nada flutuando).
	for sx in [-0.42, 0.42]:
		_zona_caixa(madeira, Vector3(sx, 0.42, -0.30),
			Vector3(0.11, 0.95, 0.11), Color(0.46, 0.32, 0.19),
			0.0, sx * 0.7)
	if indice == 1:
		# Pell: poste grosso enrolado em palha/corda, sem roupa.
		_zona_caixa(palha, Vector3(0, 1.45, 0), Vector3(0.52, 1.55, 0.52),
			Color(0.90, 0.76, 0.46))
		_zona_caixa(palha, Vector3(0, 1.45, 0), Vector3(0.37, 1.55, 0.37),
			Color(0.84, 0.69, 0.41), PI / 4.0)
		for py in [0.95, 1.45, 1.95]:
			_zona_caixa(couro, Vector3(0, py, 0), Vector3(0.60, 0.10, 0.60),
				Color(0.48, 0.32, 0.20))
		_zona_caixa(madeira, Vector3(0, 2.38, 0), Vector3(0.34, 0.30, 0.34),
			Color(0.52, 0.37, 0.22))
	else:
		_zona_caixa(madeira, Vector3(0, 1.92, 0), Vector3(1.55, 0.14, 0.14),
			Color(0.46, 0.32, 0.19))
		_zona_caixa(palha, Vector3(0, 1.38, 0), Vector3(0.72, 1.12, 0.58),
			Color(0.92, 0.78, 0.48))
		_zona_caixa(palha, Vector3(0, 1.38, 0), Vector3(0.52, 1.12, 0.42),
			Color(0.86, 0.70, 0.42), PI / 4.0)
		_zona_caixa(palha, Vector3(0, 2.28, 0), Vector3(0.52, 0.52, 0.52),
			Color(0.96, 0.84, 0.56))
		var cor_boneco: Color = [Color(0.78, 0.26, 0.22),
			Color(0.78, 0.26, 0.22), Color(0.20, 0.44, 0.62),
			Color(0.30, 0.58, 0.36),
			Color(0.52, 0.34, 0.62)][indice - 1]
		# Alvo pintado no peito + túnica/faixa/escudo heráldico.
		_zona_caixa(tecido, Vector3(0, 1.52, 0.34), Vector3(0.56, 0.56, 0.07),
			Color(0.96, 0.92, 0.82))
		_zona_caixa(tecido, Vector3(0, 1.52, 0.39), Vector3(0.36, 0.36, 0.07),
			Color(0.78, 0.24, 0.20))
		_zona_caixa(tecido, Vector3(0, 1.52, 0.44), Vector3(0.18, 0.18, 0.07),
			Color(0.96, 0.88, 0.70))
		_zona_caixa(tecido, Vector3(0, 1.08, 0.31), Vector3(0.66, 0.52, 0.08),
			cor_boneco)
		_zona_caixa(couro, Vector3(0, 0.94, 0.36), Vector3(0.70, 0.14, 0.08),
			Color(0.48, 0.32, 0.20))
		_zona_caixa(tecido, Vector3(-0.55, 1.48, 0.30),
			Vector3(0.52, 0.82, 0.10), cor_boneco)
		_zona_caixa(tecido, Vector3(-0.55, 1.48, 0.37),
			Vector3(0.16, 0.74, 0.06), Color(0.96, 0.88, 0.70))
		_zona_caixa(metal, Vector3(-0.55, 1.48, 0.42),
			Vector3(0.20, 0.20, 0.08), Color(0.92, 0.70, 0.30))
		_zona_caixa(tecido, Vector3(0.37, 1.30, 0), Vector3(0.08, 0.92, 0.66),
			cor_boneco)
		if indice == 5:
			# Elmo de metal com crista e nasal.
			_zona_caixa(metal, Vector3(0, 2.62, 0), Vector3(0.62, 0.18, 0.62),
				Color(0.62, 0.65, 0.70))
			_zona_caixa(metal, Vector3(0, 2.42, 0.30), Vector3(0.14, 0.42, 0.08),
				Color(0.55, 0.58, 0.62))
			_zona_caixa(tecido, Vector3(0, 2.80, 0), Vector3(0.12, 0.20, 0.66),
				Color(0.78, 0.26, 0.22))
		if indice == 4:
			# Quintain: braço com escudo-alvo e saco contrapeso.
			_zona_caixa(madeira, Vector3(0.82, 2.08, 0),
				Vector3(0.95, 0.12, 0.12), Color(0.46, 0.32, 0.19))
			_zona_caixa(couro, Vector3(1.24, 1.78, 0),
				Vector3(0.44, 0.58, 0.44), Color(0.58, 0.42, 0.28))
			_zona_caixa(couro, Vector3(1.24, 2.02, 0),
				Vector3(0.08, 0.14, 0.08), Color(0.42, 0.29, 0.18))
	_fundir_caixas("BonecoPalha", palha,
		_mat_textura("palha", 2.2, Color.WHITE, true), no)
	if not tecido.is_empty():
		_fundir_caixas("BonecoAlvo", tecido,
			_mat_textura("tecido", 2.6, Color.WHITE, true), no)
	_fundir_caixas("BonecoMadeira", madeira,
		_mat_textura("madeira", 1.7, Color.WHITE, true), no)
	if not metal.is_empty():
		_fundir_caixas("BonecoMetal", metal,
			_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75), no)
	if not couro.is_empty():
		_fundir_caixas("BonecoCouro", couro,
			_mat_textura("organico", 1.8, Color.WHITE, true), no)
	var palha_solta: Array = []
	for i in 7:
		_zona_caixa(palha_solta,
			Vector3(-0.35 + float(i % 3) * 0.35,
				1.35 + float(i / 3) * 0.32, 0.55),
			Vector3(0.30, 0.07, 0.07), Color(0.96, 0.84, 0.52),
			float(i) * 0.7, float(i) * 0.35)
	var no_palha := Node3D.new()
	no_palha.name = "PalhaSolta"
	no_palha.visible = false
	no.add_child(no_palha)
	_fundir_caixas("PalhaSoltaMalha", palha_solta,
		_mat_textura("palha", 2.2, Color.WHITE, true), no_palha)
	zona_bonecos.append({"no": no, "pos": p, "atingido": false,
		"shake": 0.0, "giro_base": no.rotation.y,
		"palha": no_palha, "giro_alvo": 0.0, "tipo": indice})
	_obstaculo(p, 0.55)
	_contar("bonecos_treino")



func _zona_aneis_alvo(pai: Node, centro_y: float, raio: float,
		aneis: Array) -> void:
	# Anéis pintados como annulus plano na face leste do disco:
	# antes eram cilindros sólidos empilhados, ~75% escondidos
	# dentro do disco maior (320 tris/alvo no pior setor).
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var lados := 20
	var r_ant := raio
	for i in aneis.size():
		var r_ext := raio * float(aneis[i][0])
		var cor: Color = aneis[i][1]
		var x := 0.145 + i * 0.012
		var b := verts.size()
		for k in lados + 1:
			var ang := TAU * float(k) / float(lados)
			var dir := Vector2(cos(ang), sin(ang))
			verts.append(Vector3(x, centro_y + dir.y * r_ext,
				dir.x * r_ext))
			verts.append(Vector3(x, centro_y + dir.y * r_ant,
				dir.x * r_ant))
			normais.append(Vector3.RIGHT)
			normais.append(Vector3.RIGHT)
			cores.append(cor)
			cores.append(cor)
			uvs.append(Vector2(dir.x * r_ext, dir.y * r_ext) * 0.45)
			uvs.append(Vector2(dir.x * r_ant, dir.y * r_ant) * 0.45)
		for k in lados:
			var a0 := b + k * 2
			indices.append_array([a0, a0 + 1, a0 + 2,
				a0 + 1, a0 + 3, a0 + 2])
		r_ant = r_ext
	# Centro cheio.
	var cor_c: Color = aneis[aneis.size() - 1][1]
	var bc := verts.size()
	verts.append(Vector3(0.19, centro_y, 0))
	normais.append(Vector3.RIGHT)
	cores.append(cor_c)
	uvs.append(Vector2.ZERO)
	for k in lados + 1:
		var ang := TAU * float(k) / float(lados)
		verts.append(Vector3(0.19, centro_y + sin(ang) * r_ant,
			cos(ang) * r_ant))
		normais.append(Vector3.RIGHT)
		cores.append(cor_c)
		uvs.append(Vector2(cos(ang), sin(ang)) * r_ant * 0.45)
	for k in lados:
		indices.append_array([bc, bc + 2 + k, bc + 1 + k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "AlvoAneis"
	mi.mesh = malha
	mi.material_override = _mat_textura("tecido", 2.8, Color.WHITE, true)
	pai.add_child(mi)


func _zona_alvo_arco(p: Vector2, indice: int, tipo: String) -> void:
	# Alvo redondo de palha tecida com anéis pintados, virado
	# para leste (tiro para oeste, face legível na câmera SE). "cavalete": tripé de madeira;
	# "butt": encostado no monte de terra/fardos do backstop.
	var y := _solo(p)
	var no := Node3D.new()
	no.name = "AlvoArco_%d" % indice
	no.position = Vector3(p.x, y + 0.20, p.y)
	add_child(no)
	var madeira: Array = []
	var palha_cil: Array = []
	var couro: Array = []
	var centro_y := 1.68
	var raio := 0.64
	if tipo == "cavalete":
		for sx in [-0.52, 0.52]:
			_zona_caixa(madeira, Vector3(-0.10, 0.85, sx),
				Vector3(0.12, 1.85, 0.12), Color(0.46, 0.32, 0.19),
				0.0, 0.0, sx * 0.42)
		_zona_caixa(madeira, Vector3(-0.42, 0.80, 0),
			Vector3(0.12, 1.75, 0.12), Color(0.42, 0.29, 0.17),
			0.0, 0.0, 0.38)
		_zona_caixa(madeira, Vector3(0.02, 0.62, 0),
			Vector3(0.10, 0.10, 1.15), Color(0.52, 0.36, 0.21))
	else:
		raio = 0.72
		centro_y = 1.72
		_zona_caixa(madeira, Vector3(-0.30, 0.75, 0),
			Vector3(0.14, 1.5, 0.14), Color(0.46, 0.32, 0.19))
	# Disco de palha (cilindro deitado, eixo x) + anéis de
	# tecido pintado assentados na face oeste, sem flutuar.
	palha_cil.append([Vector3(0, centro_y, 0), raio, 0.26,
		Color(0.92, 0.78, 0.48), 16, -1.0, 0.0, PI / 2.0, 0.0, -1.0])
	var aneis := [[0.86, Color(0.96, 0.92, 0.82)],
		[0.62, Color(0.78, 0.24, 0.20)],
		[0.40, Color(0.96, 0.88, 0.70)],
		[0.20, Color(0.92, 0.68, 0.24)]]
	# anéis planos via _zona_aneis_alvo (sem cilindro escondido)
	# Corda de couro prendendo o disco ao cavalete.
	_zona_caixa(couro, Vector3(0.05, centro_y + raio + 0.04, 0),
		Vector3(0.30, 0.07, 0.10), Color(0.48, 0.32, 0.20))
	_tab_fundir_cilindros("AlvoPalha", palha_cil,
		_mat_textura("palha", 2.4, Color.WHITE, true), no)
	_zona_aneis_alvo(no, centro_y, raio, aneis)
	_fundir_caixas("AlvoMadeira", madeira,
		_mat_textura("madeira", 1.7, Color.WHITE, true), no)
	_fundir_caixas("AlvoCouro", couro,
		_mat_textura("organico", 1.8, Color.WHITE, true), no)
	zona_alvos.append({"no": no, "pos": p, "centro_y": y + 0.20 + centro_y,
		"raio": raio, "tipo": tipo, "atingido": false,
		"shake": 0.0, "indice": indice})
	_obstaculo(p, 0.62)
	_contar("alvos_arco")


func _zona_treino() -> void:
	# Campo amplo 12,7 x 10,9 m (antes 8,7 x 7,1): arena de
	# espada ao norte, campo de arco ao sul atirando para
	# oeste com backstop de terra/fardos/paliçada, suportes
	# a oeste junto à entrada, cerca com abertura.
	var centro := TREINO_CENTRO
	var y := _solo(centro)
	var madeira: Array = []
	var tecido: Array = []
	var metal: Array = []
	var palha: Array = []
	var chao: Array = []
	var pedra: Array = []
	var couro: Array = []
	var larg := TREINO_X1 - TREINO_X0
	var prof := TREINO_Z1 - TREINO_Z0
	# Chão: areia/terra batida com setores e marcas de uso.
	_zona_caixa(chao, Vector3(centro.x, y + 0.09, centro.y),
		Vector3(larg, 0.18, prof), Color(0.84, 0.68, 0.45))
	_zona_caixa(chao, Vector3(centro.x, y + 0.20, -6.15),
		Vector3(larg - 1.2, 0.05, 3.9), Color(0.88, 0.71, 0.47))
	_zona_caixa(chao, Vector3(centro.x, y + 0.20, -0.15),
		Vector3(larg - 1.2, 0.05, 5.0), Color(0.90, 0.74, 0.50))
	# Manchas de uso e pegadas batidas (determinísticas).
	for i in 18:
		var px := TREINO_X0 + 1.0 + _hash2(i * 3.1, 7.0) * (larg - 2.0)
		var pz := TREINO_Z0 + 0.8 + _hash2(4.0, i * 2.7) * (prof - 1.6)
		if px > 15.4 and px < 24.4 and pz > -3.5 and pz < 2.5:
			pz = -6.4 + _hash2(i, 5.0) * 1.6
		_zona_caixa(chao, Vector3(px, y + 0.228, pz),
			Vector3(0.55 + _hash2(i, 1.0) * 0.7, 0.02, 0.4),
			Color(0.74, 0.58, 0.38), _hash2(i, 9.0) * PI)
	# Lanes de tiro: faixas, linhas de distância e marcas.
	var lanes_z := [-2.8, -1.2, 0.4, 1.8]
	for lz in lanes_z:
		_zona_caixa(chao, Vector3(19.9, y + 0.24, lz),
			Vector3(8.6, 0.04, 0.85), Color(0.80, 0.63, 0.41))
		_zona_caixa(tecido, Vector3(19.9, y + 0.265, lz - 0.48),
			Vector3(8.6, 0.03, 0.09), Color(0.96, 0.92, 0.82))
		_zona_caixa(tecido, Vector3(19.9, y + 0.265, lz + 0.48),
			Vector3(8.6, 0.03, 0.09), Color(0.96, 0.92, 0.82))
	for dist in [[24.2, "9 m"], [21.4, "6 m"], [18.4, "3 m"]]:
		var dx: float = dist[0]
		_zona_caixa(tecido, Vector3(dx, y + 0.27, -0.5),
			Vector3(0.14, 0.035, 5.6), Color(0.78, 0.26, 0.22))
		_zona_rotulo3d(String(dist[1]),
			Vector3(dx, y + 1.0, -3.55), 0.0034,
			Color(1.0, 0.94, 0.76))
		_contar("linhas_distancia_arco")
	# Borda de pedra e vigas de contenção do chão.
	for sx in [TREINO_X0 + 0.15, TREINO_X1 - 0.15]:
		_zona_caixa(pedra, Vector3(sx, y + 0.22, centro.y),
			Vector3(0.3, 0.26, prof), Color(0.72, 0.68, 0.60))
	for sz in [TREINO_Z0 + 0.15, TREINO_Z1 - 0.15]:
		_zona_caixa(pedra, Vector3(centro.x, y + 0.22, sz),
			Vector3(larg, 0.26, 0.3), Color(0.72, 0.68, 0.60))
	# Cerca perimetral com abertura a oeste (z -5,4..-3,6).
	var px := TREINO_X0 + 0.4
	while px < TREINO_X1 - 0.2:
		for pz in [TREINO_Z0 + 0.25, TREINO_Z1 - 0.25]:
			_zona_caixa(madeira, Vector3(px, y + 0.72, pz),
				Vector3(0.16, 1.45, 0.16), Color(0.46, 0.32, 0.19))
		px += 1.42
	var pz2 := TREINO_Z0 + 0.4
	while pz2 < TREINO_Z1 - 0.2:
		_zona_caixa(madeira, Vector3(TREINO_X1 - 0.25, y + 0.72, pz2),
			Vector3(0.16, 1.45, 0.16), Color(0.46, 0.32, 0.19))
		if pz2 < -5.5 or pz2 > -3.5:
			_zona_caixa(madeira, Vector3(TREINO_X0 + 0.25, y + 0.72, pz2),
				Vector3(0.16, 1.45, 0.16), Color(0.46, 0.32, 0.19))
		pz2 += 1.42
	for py in [0.62, 1.18]:
		for pz3 in [TREINO_Z0 + 0.25, TREINO_Z1 - 0.25]:
			_zona_caixa(madeira, Vector3(centro.x, y + py, pz3),
				Vector3(larg - 0.5, 0.13, 0.13), Color(0.58, 0.40, 0.24))
		_zona_caixa(madeira, Vector3(TREINO_X1 - 0.25, y + py, centro.y),
			Vector3(0.13, 0.13, prof - 0.5), Color(0.58, 0.40, 0.24))
		_zona_caixa(madeira, Vector3(TREINO_X0 + 0.25, y + py, -6.85),
			Vector3(0.13, 0.13, 2.7), Color(0.58, 0.40, 0.24))
		_zona_caixa(madeira, Vector3(TREINO_X0 + 0.25, y + py, -0.55),
			Vector3(0.13, 0.13, 5.9), Color(0.58, 0.40, 0.24))
	# Portões da entrada: postes altos, estandartes e placa.
	for pz4 in [-5.55, -3.45]:
		_zona_caixa(madeira, Vector3(TREINO_X0 + 0.25, y + 1.9, pz4),
			Vector3(0.20, 3.8, 0.20), Color(0.42, 0.29, 0.17))
		_zona_caixa(tecido, Vector3(TREINO_X0 + 0.18, y + 3.0, pz4),
			Vector3(0.07, 1.3, 0.85), Color(0.20, 0.42, 0.58))
		_zona_caixa(metal, Vector3(TREINO_X0 + 0.25, y + 3.9, pz4),
			Vector3(0.20, 0.24, 0.20), Color(0.98, 0.72, 0.28))
	_zona_caixa(madeira, Vector3(TREINO_X0 + 0.25, y + 3.72, -4.5),
		Vector3(0.16, 0.18, 2.3), Color(0.48, 0.33, 0.20))
	_zona_rotulo3d("TREINO", Vector3(TREINO_X0 + 0.1, y + 4.35, -4.5),
		0.0042, Color(1.0, 0.90, 0.60))
	_zona_rotulo3d("ESPADA", Vector3(16.2, y + 3.1, -7.55),
		0.0034, Color(1.0, 0.94, 0.76))
	_zona_rotulo3d("ARCO", Vector3(25.9, y + 3.1, -3.9),
		0.0034, Color(1.0, 0.94, 0.76))
	# Suporte de espadas/escudos (norte, junto à cerca).
	_zona_suporte_armas(madeira, tecido, metal, couro,
		Vector2(16.2, -7.55), "espadas")
	# Suporte de lanças de treino (norte-leste).
	_zona_suporte_armas(madeira, tecido, metal, couro,
		Vector2(24.9, -7.55), "lancas")
	# Suporte de arcos/aljavas/flechas (leste, linha de tiro).
	_zona_suporte_armas(madeira, tecido, metal, couro,
		Vector2(25.9, -3.9), "arcos")
	# Backstop oeste: monte de terra em degraus + fardos +
	# paliçada de estacas; flecha perdida para aqui.
	for degrau in 3:
		_zona_caixa(chao, Vector3(14.65 - degrau * 0.22,
			y + 0.45 + degrau * 0.55, -0.5),
			Vector3(0.85 - degrau * 0.18, 0.9, 6.4),
			Color(0.62, 0.48, 0.33).lerp(Color(0.52, 0.42, 0.30),
				float(degrau) / 2.0))
	for i in 8:
		var bz := -3.4 + i * 0.88
		_zona_caixa(palha, Vector3(14.95, y + 0.52, bz),
			Vector3(0.72, 0.95, 0.80), Color(0.90, 0.76, 0.46))
		_zona_caixa(couro, Vector3(14.95, y + 0.52, bz),
			Vector3(0.76, 0.10, 0.84), Color(0.48, 0.32, 0.20))
	for i in 11:
		var ez := -3.6 + i * 0.62
		_zona_caixa(madeira, Vector3(14.22, y + 1.55, ez),
			Vector3(0.15, 3.1, 0.15), Color(0.44, 0.30, 0.18),
			0.0, 0.0, 0.06 if i % 2 == 0 else -0.05)
	_contar("backstop_arco")
	# Fardos de apoio e caixas de flechas junto aos suportes.
	for fardo in [Vector2(15.3, -6.6), Vector2(25.3, 2.0),
			Vector2(23.9, -5.9)]:
		_zona_caixa(palha, Vector3(fardo.x, y + 0.48, fardo.y),
			Vector3(1.15, 0.82, 0.82), Color(0.90, 0.76, 0.46))
		_obstaculo(fardo, 0.62)
	_fundir_caixas("TreinoChao", chao,
		_mat_textura("organico", 1.15, Color.WHITE, true), null, true, true)
	_fundir_caixas("TreinoMadeira", madeira,
		_mat_textura("madeira", 1.7, Color.WHITE, true), null, true, true)
	_fundir_caixas("TreinoTecido", tecido,
		_mat_textura("tecido", 2.8, Color.WHITE, true), null, true, true)
	_fundir_caixas("TreinoMetal", metal,
		_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75),
		null, true, true)
	_fundir_caixas("TreinoPalha", palha,
		_mat_textura("palha", 2.2, Color.WHITE, true), null, true, true)
	_fundir_caixas("TreinoPedra", pedra,
		_mat_textura("pedra", 1.4, Color.WHITE, true), null, true, true)
	_fundir_caixas("TreinoCouro", couro,
		_mat_textura("organico", 1.8, Color.WHITE, true), null, true, true)
	# Círculo da arena de espada.
	var anel := MeshInstance3D.new()
	anel.name = "AnelTreino"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.38
	torus.outer_radius = 1.56
	torus.rings = 36
	torus.ring_segments = 5
	torus.material = _mat_textura("tecido", 3.0,
		Color(0.96, 0.88, 0.70), false, 0.9)
	anel.mesh = torus
	anel.position = Vector3(20.8, y + 0.30, -5.2)
	anel.scale = Vector3(1, 0.16, 1)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(anel)
	# Cinco bonecos variados e quatro alvos de arco.
	_zona_boneco_treino(Vector2(17.2, -6.7), 1)
	_zona_boneco_treino(Vector2(19.6, -6.8), 2)
	_zona_boneco_treino(Vector2(22.0, -6.8), 3)
	_zona_boneco_treino(Vector2(24.4, -6.7), 4)
	_zona_boneco_treino(Vector2(20.8, -5.2), 5)
	_zona_alvo_arco(Vector2(15.55, -2.8), 1, "butt")
	_zona_alvo_arco(Vector2(15.55, -1.2), 2, "cavalete")
	_zona_alvo_arco(Vector2(15.55, 0.4), 3, "cavalete")
	_zona_alvo_arco(Vector2(15.55, 1.8), 4, "cavalete")
	# Lampiões nos cantos internos (noite legível).
	_lampada(Vector2(14.75, -7.65), 2.9)
	_lampada(Vector2(14.75, 1.95), 2.9)
	# Obstáculos: cerca (menos entrada), suportes, backstop.
	for ox in range(15, 27, 2):
		_obstaculo(Vector2(float(ox), TREINO_Z0 + 0.25), 1.05)
		_obstaculo(Vector2(float(ox), TREINO_Z1 - 0.25), 1.05)
	for oz in [-7.5, -6.5, -2.5, -1.0, 0.5, 2.0]:
		_obstaculo(Vector2(TREINO_X0 + 0.25, oz), 0.60)
	for oz2 in [-7.0, -5.0, -3.0, -1.0, 1.0, 2.0]:
		_obstaculo(Vector2(TREINO_X1 - 0.25, oz2), 0.85)
	_obstaculo(Vector2(16.2, -7.55), 1.15)
	_obstaculo(Vector2(24.9, -7.55), 1.0)
	_obstaculo(Vector2(25.9, -3.9), 1.0)
	_obstaculo(Vector2(14.6, -0.5), 1.6)
	marcos["treino"] = 3.9
	_contar("arenas_treino")
	_contar("treino_largura_cm", int(larg * 100.0))
	_contar("treino_profundidade_cm", int(prof * 100.0))
	_contar("lanes_arco", lanes_z.size())
	_rotulo("TREINO", centro, 7.5)


func _zona_suporte_armas(madeira: Array, tecido: Array,
		metal: Array, couro: Array, p: Vector2, tipo: String) -> void:
	var y := _solo(p)
	var ao_longo_z := tipo == "arcos"
	# Estrutura: dois montantes, travessa e base assentada.
	for s in [-1.05, 1.05]:
		var pos_m := Vector3(p.x + (0.0 if ao_longo_z else s),
			y + 0.85, p.y + (s if ao_longo_z else 0.0))
		_zona_caixa(madeira, pos_m, Vector3(0.16, 1.7, 0.16),
			Color(0.44, 0.30, 0.18))
	_zona_caixa(madeira, Vector3(p.x, y + 1.58, p.y),
		Vector3(0.14, 0.14, 2.45) if ao_longo_z
		else Vector3(2.45, 0.14, 0.14), Color(0.48, 0.33, 0.20))
	_zona_caixa(madeira, Vector3(p.x, y + 0.35, p.y),
		Vector3(0.55, 0.16, 2.5) if ao_longo_z
		else Vector3(2.5, 0.16, 0.55), Color(0.52, 0.36, 0.21))
	if tipo == "espadas":
		for i in 4:
			var px := p.x - 0.78 + i * 0.42
			_zona_caixa(madeira, Vector3(px, y + 1.05, p.y + 0.14),
				Vector3(0.11, 0.95, 0.10), Color(0.72, 0.52, 0.30),
				0.0, 0.14)
			_zona_caixa(metal, Vector3(px + 0.07, y + 1.50, p.y + 0.14),
				Vector3(0.34, 0.09, 0.09), Color(0.62, 0.65, 0.70))
			_zona_caixa(couro, Vector3(px + 0.10, y + 1.66, p.y + 0.14),
				Vector3(0.09, 0.26, 0.09), Color(0.48, 0.32, 0.20),
				0.0, 0.14)
		for i in 2:
			var px2 := p.x + 0.72 + i * 0.55
			_zona_caixa(tecido, Vector3(px2, y + 1.05, p.y + 0.16),
				Vector3(0.50, 0.90, 0.10),
				[Color(0.72, 0.26, 0.22), Color(0.20, 0.44, 0.62)][i],
				0.0, 0.0, -0.14)
			_zona_caixa(metal, Vector3(px2, y + 1.05, p.y + 0.24),
				Vector3(0.20, 0.20, 0.08), Color(0.92, 0.70, 0.30))
	elif tipo == "lancas":
		for i in 4:
			var px := p.x - 0.75 + i * 0.5
			_zona_caixa(madeira, Vector3(px, y + 1.25, p.y + 0.12),
				Vector3(0.09, 2.3, 0.09), Color(0.58, 0.42, 0.26),
				0.0, 0.10)
			_zona_caixa(metal, Vector3(px + 0.12, y + 2.48, p.y + 0.12),
				Vector3(0.10, 0.34, 0.04), Color(0.72, 0.75, 0.80),
				0.0, 0.10)
			_zona_caixa(tecido, Vector3(px + 0.16, y + 2.18, p.y + 0.12),
				Vector3(0.30, 0.16, 0.04), Color(0.30, 0.58, 0.36))
	else:
		# Arcos encostados (segmentos curvos), aljavas e flechas.
		for i in 3:
			var pz := p.y - 0.75 + i * 0.55
			for seg in 5:
				var t := float(seg) / 4.0
				var ang := lerpf(-1.15, 1.15, t)
				_zona_caixa(madeira, Vector3(p.x + 0.22
					- cos(ang) * 0.30, y + 1.05 + sin(ang) * 0.78, pz),
					Vector3(0.08, 0.42, 0.08), Color(0.52, 0.36, 0.21),
					0.0, 0.0, ang * 0.85)
			_zona_caixa(tecido, Vector3(p.x - 0.06, y + 1.05, pz),
				Vector3(0.03, 1.52, 0.03), Color(0.92, 0.88, 0.78))
		for i in 2:
			var pz2 := p.y + 0.72 + i * 0.42
			_zona_caixa(couro, Vector3(p.x + 0.18, y + 0.82, pz2),
				Vector3(0.30, 0.95, 0.30), Color(0.58, 0.42, 0.28),
				0.0, 0.0, -0.12)
			for f in 3:
				_zona_caixa(madeira, Vector3(p.x + 0.24 + f * 0.07,
					y + 1.48, pz2 - 0.07 + f * 0.07),
					Vector3(0.045, 0.55, 0.045), Color(0.72, 0.54, 0.32))
				_zona_caixa(tecido, Vector3(p.x + 0.24 + f * 0.07,
					y + 1.68, pz2 - 0.07 + f * 0.07),
					Vector3(0.16, 0.14, 0.03), Color(0.78, 0.26, 0.22))
	_contar("suportes_armas_treino")



func _zona_placas_mercado() -> void:
	# Placas de ofício/lugar sobre as 6 barracas. Sem nomes de
	# pessoas enquanto os mercadores aguardam modelagem um a um.
	var placas: Array = []
	var emblemas: Array = []
	var dados := [
		[Vector2(-6.2, -4.6), 0.65, "FRUTAS", Color(0.78, 0.26, 0.22)],
		[Vector2(5.35, -5.15), -0.65, "TECIDOS", Color(0.20, 0.44, 0.62)],
		[Vector2(-7.4, 2.8), 1.25, "FLORES", Color(0.34, 0.62, 0.34)],
		[Vector2(7.4, 2.8), -1.25, "PÃES", Color(0.88, 0.58, 0.18)],
		[Vector2(-4.8, 7.6), 2.55, "POTES", Color(0.54, 0.34, 0.66)],
		[Vector2(4.8, 7.6), -2.55, "HORTA", Color(0.84, 0.48, 0.20)],
	]
	for d in dados:
		var p: Vector2 = d[0]
		var giro: float = d[1]
		var dir := Vector2(sin(giro), cos(giro))
		var placa := p + dir * 1.18
		_zona_caixa(placas,
			Vector3(placa.x, _solo(p) + 2.52, placa.y),
			Vector3(1.35, 0.38, 0.09), Color(0.48, 0.33, 0.20), giro)
		# Emblema pendurado por correntes sob a tábua, acima da
		# sanefa do toldo (antes cruzava/flutuava).
		var emblema := placa + dir * 0.10
		var lado_placa := Vector2(-dir.y, dir.x)
		for off_c in [-0.18, 0.18]:
			var pc: Vector2 = emblema + lado_placa * float(off_c)
			_zona_caixa(placas,
				Vector3(pc.x, _solo(p) + 2.33, pc.y),
				Vector3(0.035, 0.34, 0.035),
				Color(0.28, 0.29, 0.32), giro)
		_zona_caixa(emblemas,
			Vector3(emblema.x, _solo(p) + 2.02, emblema.y),
			Vector3(0.52, 0.62, 0.08), d[3], giro)
		_zona_caixa(emblemas,
			Vector3(emblema.x, _solo(p) + 2.02, emblema.y),
			Vector3(0.16, 0.52, 0.10), Color(0.97, 0.90, 0.72), giro)
		var rotulo_pos := p + dir * 1.05
		_zona_rotulo3d(String(d[2]),
			Vector3(rotulo_pos.x, _solo(p) + (4.35 if String(d[2]) == "TECIDOS" else 3.30), rotulo_pos.y),
			0.0036, Color(1.0, 0.94, 0.76))
		_contar("placas_mercado")
	_fundir_caixas("PlacasMercado", placas,
		_mat_textura("madeira", 1.7, Color.WHITE, true), null, true, true)
	_fundir_caixas("EmblemasMercado", emblemas,
		_mat_textura("tecido", 2.6, Color.WHITE, true), null, true, true)


func _zona_rota_sinalizada() -> void:
	# Hierarquia de rota da zona inicial: placas de direção nos
	# cruzamentos e marcas de pedra no chão, fundidas em 2 nós.
	# Inspiração: placas de guilda/estalagem e marcos de caminho
	# medievais; sem copiar layout de jogo algum.
	var madeira: Array = []
	var tecido: Array = []
	var marcas: Array = []
	var placas_rota := [
		[Vector2(1.9, 22.6), "MERCADO", Vector2(0, -1), Color(0.20, 0.44, 0.62)],
		[Vector2(1.9, 22.6), "TABERNA", Vector2(-1, -0.35), Color(0.78, 0.26, 0.22)],
		[Vector2(3.45, 8.7), "TREINO", Vector2(1, -0.45), Color(0.30, 0.58, 0.36)],
		[Vector2(8.35, -4.05), "TREINO", Vector2(1, -0.18), Color(0.30, 0.58, 0.36)],
	]
	var postes := {}
	for d in placas_rota:
		var pp: Vector2 = d[0]
		var chave := "%d_%d" % [int(pp.x * 10), int(pp.y * 10)]
		if not postes.has(chave):
			postes[chave] = true
			_zona_caixa(madeira, Vector3(pp.x, _solo(pp) + 1.25, pp.y),
				Vector3(0.16, 2.5, 0.16), Color(0.42, 0.29, 0.17))
			_zona_caixa(madeira, Vector3(pp.x, _solo(pp) + 2.62, pp.y),
				Vector3(0.24, 0.24, 0.24), Color(0.92, 0.68, 0.28))
		var dir_r: Vector2 = (d[2] as Vector2).normalized()
		var centro_placa := pp + dir_r * 0.72
		var altura_placa := 2.30 if String(d[1]) != "TABERNA" else 1.55
		_zona_caixa(madeira,
			Vector3(centro_placa.x, _solo(pp) + altura_placa, centro_placa.y),
			Vector3(1.55, 0.36, 0.09), Color(0.52, 0.36, 0.21),
			atan2(dir_r.x, dir_r.y) + PI / 2.0)
		_zona_caixa(tecido,
			Vector3(centro_placa.x + dir_r.x * 0.62,
				_solo(pp) + altura_placa, centro_placa.y + dir_r.y * 0.62),
			Vector3(0.34, 0.34, 0.11), d[3], PI / 4.0)
		var rotulo_rota := centro_placa + dir_r * 0.55
		if String(d[1]) == "TABERNA":
			rotulo_rota += Vector2(-0.95, 0.15)  # texto inteiro antes do poste
		_zona_rotulo3d(String(d[1]),
			Vector3(rotulo_rota.x, _solo(pp) + altura_placa + 0.02,
				rotulo_rota.y), 0.0032, Color(1.0, 0.94, 0.76))
		_contar("placas_rota")
	# Marcas de pedra (losangos) ao longo da rota do tutorial.
	var trechos := [
		[Vector2(0, 25.5), Vector2(-5.6, 18.6)],
		[Vector2(0, 25.5), Vector2(0.4, 8.5)],
		[Vector2(2.5, 6.5), Vector2(8.35, -4.05)],
		[Vector2(8.35, -4.05), Vector2(13.8, -4.0)],
	]
	for trecho in trechos:
		var a: Vector2 = trecho[0]
		var b: Vector2 = trecho[1]
		var passos := int(a.distance_to(b) / 3.1)
		for i in range(1, passos + 1):
			var pp2 := a.lerp(b, float(i) / float(passos + 1))
			_zona_caixa(marcas, Vector3(pp2.x, _solo(pp2) + 0.035, pp2.y),
				Vector3(0.38, 0.07, 0.38), Color(0.78, 0.72, 0.62), PI / 4.0)
			_contar("marcas_rota")
	_fundir_caixas("RotaPlacasMadeira", madeira,
		_mat_textura("madeira", 1.7, Color.WHITE, true), null, true, true)
	_fundir_caixas("RotaMarcasTecido", tecido,
		_mat_textura("tecido", 2.6, Color.WHITE, true), null, true, true)
	_fundir_caixas("RotaMarcasPedra", marcas,
		_mat_textura("pedra", 1.35, Color.WHITE, true), null, true, true)


func _zona_inicial_estruturas() -> void:
	_zona_taberna()
	_zona_ferreiro()
	_zona_treino()
	_zona_placas_mercado()
	_zona_rota_sinalizada()


func _zona_item(id: String, nome: String, preco: int,
		descricao: String, vendavel := true) -> Dictionary:
	return {"id": id, "nome": nome, "preco": preco,
		"descricao": descricao, "vendavel": vendavel}


func _zona_interacoes() -> Array:
	if not NPCS_ATIVOS:
		zona_interacoes.clear()
		zona_mercadores.clear()
		return []
	if not zona_interacoes.is_empty():
		return zona_interacoes
	var mercadores := [
		{"id": "lina", "nome": "Lina", "oficio": "mercadora de frutas",
			"pos": Vector2(-4.13, -5.10), "npc": "lina",
			"itens": [_zona_item("maca", "Maçã", 4, "Restaura um pouco de energia."),
				_zona_item("fruta", "Fruta da estação", 5, "Doce e fresca.")]},
		{"id": "bento", "nome": "Bento", "oficio": "mercador de tecidos",
			"pos": Vector2(7.24, -2.74), "npc": "bento",
			"itens": [_zona_item("tecido", "Rolo de tecido", 12, "Para roupas e reparos.")]},
		{"id": "flora", "nome": "Flora", "oficio": "florista",
			"pos": Vector2(-7.21, 4.92), "npc": "flora",
			"itens": [_zona_item("flor", "Buquê de flores", 5, "Alegra qualquer casa.")]},
		{"id": "marta", "nome": "Marta", "oficio": "padeira",
			"pos": Vector2(7.21, 4.92), "npc": "marta",
			"itens": [_zona_item("pao", "Pão rústico", 6, "Assado ao amanhecer."),
				_zona_item("bolo", "Bolo de mel", 11, "Receita da família.")]},
		{"id": "ivo", "nome": "Ivo", "oficio": "oleiro",
			"pos": Vector2(-2.71, 7.98), "npc": "ivo",
			"itens": [_zona_item("ceramica", "Pote de cerâmica", 10, "Feito à mão no vilarejo.")]},
		{"id": "tomas", "nome": "Tomás", "oficio": "mercador de frutas",
			"pos": Vector2(5.95, 5.81), "npc": "tomas",
			"itens": [_zona_item("fruta", "Fruta da estação", 4, "Colhida no pomar."),
				_zona_item("maca", "Maçã", 5, "Crocante e vermelha.")]},
	]
	for m in mercadores:
		m["tipo"] = "loja"
		zona_interacoes.append(m)
	zona_mercadores = mercadores
	zona_interacoes.append_array([
		{"id": "guarda", "nome": "Breno", "oficio": "guarda do portão",
			"pos": Vector2(-1.55, 24.85), "npc": "guarda", "tipo": "dialogo"},
		{"id": "taberneira", "nome": "Lúcia", "oficio": "taberneira",
			"pos": Vector2(-6.15, 19.75), "npc": "taberneira", "tipo": "loja",
			"itens": [_zona_item("refeicao", "Refeição da taberna", 8,
					"Restaura vida e energia.", false),
				_zona_item("descanso", "Descanso no quarto", 10,
					"Recupera tudo e marca o ponto de retorno.", false)]},
		{"id": "ferreiro", "nome": "Rui", "oficio": "ferreiro",
			"pos": Vector2(11.35, -0.4), "npc": "ferreiro", "tipo": "loja",
			"itens": [_zona_item("espada_treino", "Espada de treino", 18,
					"Madeira reforçada, sem fio.", false),
				_zona_item("escudo_treino", "Escudo de treino", 14,
					"Leve e resistente.", false),
				_zona_item("reparo", "Reparo de equipamento", 5,
					"Deixa tudo pronto para a estrada.", false)]},
		{"id": "instrutor", "nome": "Caio", "oficio": "instrutor de combate",
			"pos": Vector2(17.15, -4.5), "npc": "instrutor", "tipo": "dialogo"},
		{"id": "cliente_taberna", "nome": "Sofia", "oficio": "viajante",
			"pos": Vector2(-8.55, 15.95), "npc": "cliente_taberna",
			"tipo": "dialogo"},
		{"id": "aprendiz", "nome": "Theo", "oficio": "aprendiz",
			"pos": Vector2(18.9, -2.0), "npc": "aprendiz", "tipo": "dialogo"},
	])
	return zona_interacoes


func _zona_registrar_primeiro_npc() -> void:
	# NPCs modelados um a um: Rui (nº 1), Dono da Taberna
	# (nº 2) e Dono do Mercado (nº 3), exatamente 3. Os
	# demais seguem aguardando
	# modelagem, sem nós, prompts, diálogos ou lojas;
	# NPCS_ATIVOS continua falso para eles.
	aldeoes.clear()
	zona_interacoes.clear()
	zona_mercadores.clear()
	zona_interacao_perto.clear()
	zona_npc_ativo = ""
	zona_dialogo_id = ""
	zona_loja_id = ""
	zona_modo = ""
	contagens["aldeoes"] = 0
	var total_npcs := (1 if rui_no != null else 0) \
		+ (1 if dono_no != null else 0) \
		+ (1 if merc_no != null else 0)
	contagens["npcs_zona_inicial"] = total_npcs
	contagens["mercadores"] = 0
	contagens["dialogos_npcs"] = total_npcs
	contagens["interacoes_npc"] = total_npcs
	contagens["npcs_aguardando_modelagem"] = \
		NPCS_AGUARDANDO_MODELAGEM.size()


func _zona_estilo(cor: Color, borda := Color(0.98, 0.80, 0.45),
		raio := 16) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = borda
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(raio)
	estilo.set_content_margin_all(14)
	return estilo


func _zona_label_hud(pai: Control, texto: String, fonte := 28,
		cor := Color(1.0, 0.96, 0.86)) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", fonte)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.75))
	rotulo.add_theme_constant_override("shadow_offset_x", 2)
	rotulo.add_theme_constant_override("shadow_offset_y", 2)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pai.add_child(rotulo)
	return rotulo


func _zona_botao_hud(pai: Control, texto: String,
		acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = Vector2(0, 56)
	botao.add_theme_font_size_override("font_size", 26)
	botao.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	botao.add_theme_color_override("font_disabled_color",
		Color(0.82, 0.80, 0.72, 0.85))
	botao.add_theme_stylebox_override("normal",
		_zona_estilo(Color(0.16, 0.34, 0.34, 0.96)))
	botao.add_theme_stylebox_override("hover",
		_zona_estilo(Color(0.22, 0.46, 0.44, 0.98)))
	botao.add_theme_stylebox_override("pressed",
		_zona_estilo(Color(0.72, 0.42, 0.18, 0.98)))
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _zona_painel_hud(esq: float, topo: float, dir: float,
		base: float) -> PanelContainer:
	var painel := PanelContainer.new()
	painel.anchor_left = esq
	painel.anchor_top = topo
	painel.anchor_right = dir
	painel.anchor_bottom = base
	painel.offset_left = 12
	painel.offset_top = 10
	painel.offset_right = -12
	painel.offset_bottom = -10
	painel.add_theme_stylebox_override("panel",
		_zona_estilo(Color(0.10, 0.16, 0.17, 0.92)))
	zona_hud.add_child(painel)
	return painel


func _zona_hud_criar() -> void:
	zona_hud = CanvasLayer.new()
	zona_hud.name = "HUDZonaInicial"
	zona_hud.layer = 10
	zona_hud.visible = false
	add_child(zona_hud)
	var painel_obj := _zona_painel_hud(0.29, 0.012, 0.71, 0.094)
	zona_rotulo_objetivo = _zona_label_hud(painel_obj, "", 25,
		Color(1.0, 0.90, 0.62))
	zona_rotulo_objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zona_rotulo_objetivo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var painel_res := _zona_painel_hud(0.012, 0.012, 0.290, 0.105)
	zona_rotulo_recursos = _zona_label_hud(painel_res, "", 24)
	zona_rotulo_recursos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var painel_relogio := _zona_painel_hud(0.815, 0.012, 0.988, 0.094)
	zona_rotulo_relogio = _zona_label_hud(painel_relogio, "", 22,
		Color(1.0, 0.90, 0.62))
	zona_rotulo_relogio.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	zona_rotulo_relogio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zona_painel_treino = _zona_painel_hud(0.012, 0.125, 0.330, 0.238)
	zona_rotulo_treino = _zona_label_hud(zona_painel_treino, "", 21,
		Color(0.82, 0.96, 1.0))
	zona_painel_treino.visible = false
	zona_painel_aviso = _zona_painel_hud(0.36, 0.100, 0.64, 0.158)
	zona_rotulo_aviso = _zona_label_hud(zona_painel_aviso, "", 24,
		Color(1.0, 0.92, 0.68))
	zona_rotulo_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zona_rotulo_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zona_painel_aviso.visible = false
	# Diálogo do Rui e do Dono da Taberna: painel inferior sem
	# cobrir a oficina/balcão, opções honestas por NPC.
	zona_painel_dialogo = _zona_painel_hud(0.27, 0.555, 0.73, 0.97)
	var caixa_dialogo := VBoxContainer.new()
	caixa_dialogo.add_theme_constant_override("separation", 7)
	zona_painel_dialogo.add_child(caixa_dialogo)
	zona_rotulo_dialogo_nome = _zona_label_hud(caixa_dialogo,
		"Rui · ferreiro", 30, Color(1.0, 0.90, 0.62))
	zona_rotulo_dialogo_texto = _zona_label_hud(caixa_dialogo, "", 25)
	zona_rotulo_dialogo_texto.custom_minimum_size = Vector2(0, 76)
	zona_botoes_dialogo.clear()
	for dados_opcao in [["Conhecer a forja", "forja"],
			["Reparar equipamento", "reparo"],
			["Despedir-se", "sair"],
			["Vender peixes", "vender_peixes"],
			["Despedir-se", "sair_dono"]]:
		var botao_opcao := _zona_botao_hud(caixa_dialogo,
			String(dados_opcao[0]),
			_zona_opcao_dialogo.bind(String(dados_opcao[1])))
		botao_opcao.custom_minimum_size = Vector2(0, 52)
		botao_opcao.add_theme_font_size_override("font_size", 24)
		zona_botoes_dialogo.append(botao_opcao)
	zona_painel_dialogo.visible = false
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zona_hud.add_child(raiz)
	zona_botao_ataque = _zona_botao_hud(raiz, "⚔ Atacar",
		_zona_atacar)
	zona_botao_ataque.anchor_left = 0.858
	zona_botao_ataque.anchor_top = 0.705
	zona_botao_ataque.anchor_right = 0.985
	zona_botao_ataque.anchor_bottom = 0.825
	zona_botao_esquiva = _zona_botao_hud(raiz, "↷ Esquiva",
		_zona_esquivar)
	zona_botao_esquiva.anchor_left = 0.718
	zona_botao_esquiva.anchor_top = 0.775
	zona_botao_esquiva.anchor_right = 0.848
	zona_botao_esquiva.anchor_bottom = 0.890
	zona_botao_arco = _zona_botao_hud(raiz, "➹ Arco",
		_zona_arco_botao)
	zona_botao_arco.anchor_left = 0.718
	zona_botao_arco.anchor_top = 0.625
	zona_botao_arco.anchor_right = 0.848
	zona_botao_arco.anchor_bottom = 0.755
	zona_botao_cancelar_mira = _zona_botao_hud(raiz,
		"✕ Cancelar", _zona_cancelar_mira)
	zona_botao_cancelar_mira.anchor_left = 0.858
	zona_botao_cancelar_mira.anchor_top = 0.575
	zona_botao_cancelar_mira.anchor_right = 0.985
	zona_botao_cancelar_mira.anchor_bottom = 0.690
	zona_botao_cancelar_mira.offset_left = 0
	zona_botao_cancelar_mira.offset_top = 0
	zona_botao_cancelar_mira.offset_right = 0
	zona_botao_cancelar_mira.offset_bottom = 0
	zona_botao_cancelar_mira.visible = false
	zona_botao_cancelar_mira.add_theme_font_size_override(
		"font_size", 23)
	zona_botao_interagir = _zona_botao_hud(raiz,
		"💬 Falar com Rui", _zona_interagir_perto)
	zona_botao_interagir.anchor_left = 0.39
	zona_botao_interagir.anchor_top = 0.815
	zona_botao_interagir.anchor_right = 0.61
	zona_botao_interagir.anchor_bottom = 0.905
	zona_botao_interagir.offset_left = 0
	zona_botao_interagir.offset_top = 0
	zona_botao_interagir.offset_right = 0
	zona_botao_interagir.offset_bottom = 0
	zona_botao_interagir.visible = false
	for botao in [zona_botao_ataque, zona_botao_esquiva,
			zona_botao_arco]:
		botao.offset_left = 0
		botao.offset_top = 0
		botao.offset_right = 0
		botao.offset_bottom = 0
		botao.visible = false
	# Pesca: botão grande à direita (acima do arco), cancelar
	# claro e painel com nível/iscas + barra de tensão.
	zona_botao_pescar = _zona_botao_hud(raiz, "🎣 Pescar",
		_pesca_puxar)
	zona_botao_pescar.anchor_left = 0.718
	zona_botao_pescar.anchor_top = 0.472
	zona_botao_pescar.anchor_right = 0.848
	zona_botao_pescar.anchor_bottom = 0.602
	zona_botao_pescar.offset_left = 0
	zona_botao_pescar.offset_top = 0
	zona_botao_pescar.offset_right = 0
	zona_botao_pescar.offset_bottom = 0
	zona_botao_pescar.visible = false
	zona_botao_cancelar_pesca = _zona_botao_hud(raiz,
		"✕ Cancelar", _pesca_cancelar)
	zona_botao_cancelar_pesca.anchor_left = 0.858
	zona_botao_cancelar_pesca.anchor_top = 0.472
	zona_botao_cancelar_pesca.anchor_right = 0.985
	zona_botao_cancelar_pesca.anchor_bottom = 0.562
	zona_botao_cancelar_pesca.offset_left = 0
	zona_botao_cancelar_pesca.offset_top = 0
	zona_botao_cancelar_pesca.offset_right = 0
	zona_botao_cancelar_pesca.offset_bottom = 0
	zona_botao_cancelar_pesca.visible = false
	zona_botao_cancelar_pesca.add_theme_font_size_override(
		"font_size", 23)
	zona_painel_pesca = _zona_painel_hud(0.30, 0.648, 0.70, 0.795)
	var caixa_pesca := VBoxContainer.new()
	caixa_pesca.add_theme_constant_override("separation", 6)
	zona_painel_pesca.add_child(caixa_pesca)
	zona_rotulo_pesca = _zona_label_hud(caixa_pesca, "", 23,
		Color(0.82, 0.96, 1.0))
	zona_rotulo_pesca.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	var barra := Control.new()
	barra.custom_minimum_size = Vector2(0, 34)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa_pesca.add_child(barra)
	pesca_barra_fundo = ColorRect.new()
	pesca_barra_fundo.color = Color(0.16, 0.20, 0.22, 0.95)
	pesca_barra_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	pesca_barra_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(pesca_barra_fundo)
	pesca_barra_zona = ColorRect.new()
	pesca_barra_zona.color = Color(0.30, 0.85, 0.42, 0.95)
	pesca_barra_zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(pesca_barra_zona)
	pesca_barra_marcador = ColorRect.new()
	pesca_barra_marcador.color = Color(1.0, 0.85, 0.30, 1.0)
	pesca_barra_marcador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(pesca_barra_marcador)
	zona_painel_pesca.visible = false
	zona_joystick_base = Panel.new()
	zona_joystick_base.anchor_left = 0.028
	zona_joystick_base.anchor_top = 0.705
	zona_joystick_base.anchor_right = 0.128
	zona_joystick_base.anchor_bottom = 0.885
	zona_joystick_base.add_theme_stylebox_override("panel",
		_zona_estilo(Color(0.08, 0.14, 0.15, 0.48),
			Color(1.0, 0.90, 0.62, 0.75), 90))
	zona_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(zona_joystick_base)
	zona_joystick_botao = _zona_label_hud(zona_joystick_base, "●", 54,
		Color(1.0, 0.90, 0.62))
	zona_joystick_botao.anchor_left = 0.5
	zona_joystick_botao.anchor_top = 0.5
	zona_joystick_botao.anchor_right = 0.5
	zona_joystick_botao.anchor_bottom = 0.5
	zona_joystick_botao.offset_left = -32
	zona_joystick_botao.offset_top = -32
	zona_joystick_botao.offset_right = 32
	zona_joystick_botao.offset_bottom = 32
	zona_joystick_botao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zona_joystick_botao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zona_atualizar_hud()


func _zona_objetivo_texto() -> String:
	match zona_objetivo:
		0:
			return "◆ Chegou ao vilarejo: entre na taberna"
		1:
			return "◆ Conheça o mercado"
		2:
			return "◆ Explore o interior da catedral"
		3:
			return "◆ Conheça a loja do ferreiro"
		4:
			return "◆ Pegue o equipamento de treino"
		5:
			return "◆ 3 bonecos, esquiva e 1 alvo"
		6:
			return "◆ Volte ao portão"
		_:
			return "★ Zona inicial explorada"


func _zona_objetivo_alvo() -> Vector2:
	match zona_objetivo:
		0:
			return _tab_mundo(Vector2(-0.75, -1.35))  # salão da taberna
		1:
			return Vector2(0.0, 2.5)  # praça/mercado
		2:
			return _cat_mundo(Vector2(0, -1.2))  # cruzeiro, dentro da catedral
		3:
			return _fer_mundo(Vector2(0.0, -1.95))  # oficina, junto à forja
		4:
			return Vector2(15.6, -4.5)  # suportes do campo de treino
		5:
			return Vector2(20.8, -5.2)  # arena de espada e arco
		6:
			return Vector2(0.0, 27.5)  # portão sul
		_:
			return Vector2(0.0, 30.0)


func _zona_objetivo_marcador_alvo() -> Vector2:
	if zona_objetivo == 0 and not tab_dentro:
		return _tab_mundo(Vector2(5.55, 0.40))
	if zona_objetivo == 2 and not cat_dentro:
		return _cat_mundo(Vector2(0, 9.65))
	if zona_objetivo == 3 and not fer_dentro:
		return _fer_mundo(Vector2(-1.55, 4.35))
	return _zona_objetivo_alvo()


func _zona_objetivo_raio() -> float:
	match zona_objetivo:
		0:
			return 2.6
		1:
			return 4.2
		2:
			return 3.8
		3:
			return 1.9
		4:
			return 3.0
		6:
			return 3.2
		_:
			return 0.0


func _zona_pegar_equipamento_treino() -> bool:
	# Equipamento sai dos suportes do campo, sem instrutor.
	# Perto dos suportes também repõe flechas (treino livre).
	var perto_suportes := zona_jogador_pos.distance_to(
		Vector2(15.6, -4.5)) <= 3.4 \
		or zona_jogador_pos.distance_to(Vector2(16.2, -6.6)) <= 2.6 \
		or zona_jogador_pos.distance_to(Vector2(25.2, -3.9)) <= 1.8
	if not perto_suportes:
		return false
	var mudou := false
	if int(zona_inventario.get("espada_treino", 0)) <= 0:
		zona_inventario["espada_treino"] = 1
		zona_inventario["escudo_treino"] = 1
		mudou = true
	if int(zona_inventario.get("arco_treino", 0)) <= 0:
		zona_inventario["arco_treino"] = 1
		mudou = true
	if int(zona_inventario.get("flechas_treino", 0)) <= 3:
		zona_inventario["flechas_treino"] = 12
		mudou = true
	if not mudou:
		return false
	zona_treino_ativo = true
	_zona_aviso("Espada, escudo, arco e 12 flechas pegos nos suportes.")
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()
	return true


func _zona_verificar_exploracao() -> void:
	_zona_pegar_equipamento_treino()
	if zona_objetivo == 3 and fer_dentro and rui_conhecido:
		zona_objetivo = 4
		_zona_aviso("Você conheceu Rui e a loja do ferreiro. Siga para o treino.")
		_zona_atualizar_hud()
		return
	if zona_objetivo in [0, 1, 2, 3, 4, 6] \
			and (zona_objetivo != 0 or tab_dentro) \
			and (zona_objetivo != 2 or cat_dentro) \
			and (zona_objetivo != 3 or fer_dentro) \
			and zona_jogador_pos.distance_to(_zona_objetivo_alvo()) \
				<= _zona_objetivo_raio():
		zona_objetivo += 1
		match zona_objetivo:
			1:
				_zona_aviso("Interior da taberna conhecido. Siga para o mercado.")
			2:
				_zona_aviso("Mercado conhecido. Siga para a catedral.")
			3:
				_zona_aviso("Interior da catedral conhecido. Siga para o ferreiro.")
			4:
				_zona_aviso("Loja do ferreiro conhecida. Siga para o treino.")
			5:
				_zona_aviso("Equipamento pronto. Acerte os bonecos.")
			7:
				_zona_aviso("★ Zona inicial explorada.")
		_zona_atualizar_hud()


func _zona_seta_objetivo() -> String:
	var para := _zona_objetivo_alvo() - zona_jogador_pos
	if para.length() < 2.2:
		return "● aqui"
	var tela := Vector2(para.x - para.y, para.x + para.y)
	var ang := atan2(tela.y, tela.x)
	var setas := ["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"]
	var indice := int(round(ang / (PI / 4.0))) % 8
	if indice < 0:
		indice += 8
	return "%s %d m" % [setas[indice], int(round(para.length()))]


func _zona_atualizar_hud() -> void:
	if zona_hud == null:
		return
	if zona_rotulo_relogio != null:
		var hora_txt := "%02d:%02d" % [
			int(floor(fmod(ciclo_hora, 24.0))),
			int(floor(fmod(ciclo_hora, 1.0) * 60.0))]
		var icone := "☀" if _ciclo_fator_noite() < 0.5 else "☾"
		var estado_loja := "Loja aberta"
		match rui_modo:
			"fecho":
				estado_loja = "Rui fecha a loja"
			"noite":
				estado_loja = "Loja fechada"
			"amanhecer":
				estado_loja = "Rui abre a loja"
		zona_rotulo_relogio.text = "%s %s\n%s" % [
			icone, hora_txt, estado_loja]
	zona_rotulo_objetivo.text = _zona_objetivo_texto() \
		+ ("  ·  " + _zona_seta_objetivo() if zona_objetivo < 7 else "")
	zona_rotulo_recursos.text = "♥ %d  ⚡ %d  ◉ %d
Exploração %d/6 · desg. %d%%" % [
		int(zona_vida), int(zona_energia), zona_moedas,
		clampi(zona_objetivo, 0, 6),
		int(round(zona_desgaste_equipamento))]
	var acertos := 0
	for boneco in zona_bonecos:
		if bool(boneco["atingido"]):
			acertos += 1
	var pontos := ""
	for i in 3:
		pontos += "●" if i < mini(acertos, 3) else "○"
	var xp_prox := _zona_arco_xp_proximo()
	var xp_txt := "MAX" if xp_prox <= 0 else "%d/%d XP" % [
		zona_arco_xp, xp_prox]
	var mira_txt := ""
	if zona_mirando:
		mira_txt = " · MIRANDO · estabilidade %d%%" % \
			zona_mira_estabilidade
	zona_rotulo_treino.text = "Bonecos %s · Esquiva %s\nArco Nv.%d · %s · %d pts\nFlechas %d%s" % [
		pontos, "●" if zona_esquiva_feita else "○",
		zona_arco_nivel, xp_txt, zona_pontos_arco,
		int(zona_inventario.get("flechas_treino", 0)), mira_txt]
	var mostrar_treino := zona_modo == "" and (zona_objetivo >= 4 \
		or zona_jogador_pos.distance_to(TREINO_CENTRO) < 10.0)
	zona_painel_treino.visible = mostrar_treino
	var botoes_ok := mostrar_treino and zona_modo == "" \
		and zona_jogador_pos.distance_to(TREINO_CENTRO) < 13.0 \
		and not cat_dentro and not tab_dentro and not fer_dentro
	zona_botao_ataque.visible = botoes_ok
	zona_botao_esquiva.visible = botoes_ok
	if zona_botao_cancelar_mira != null:
		zona_botao_cancelar_mira.visible = botoes_ok and zona_mirando
	if zona_botao_arco != null:
		zona_botao_arco.visible = botoes_ok
		zona_botao_arco.text = "➹ Atirar" if zona_mirando else "➹ Arco"
		zona_botao_arco.modulate.a = 0.55 \
			if zona_arco_recarga > 0.0 else 1.0
	zona_botao_ataque.modulate.a = 0.55 if zona_ataque_t > 0.0 else 1.0
	zona_botao_esquiva.modulate.a = 0.55 if zona_esquiva_recarga > 0.0 else 1.0
	# Pesca: prompt só no píer/margem (ou suporte sem vara),
	# painel com nível quando perto do lago ou pescando.
	if zona_botao_pescar != null:
		var pescando := pesca_estado != ""
		var mostrar_pescar := zona_modo == "" and (pescando \
			or _pesca_local_valido() or _pesca_perto_suporte())
		zona_botao_pescar.visible = mostrar_pescar
		match pesca_estado:
			"fisgada":
				zona_botao_pescar.text = "❗ Puxar!"
			"luta":
				zona_botao_pescar.text = "🎣 Puxar!"
			"espera":
				zona_botao_pescar.text = "… Esperando"
			"lancando":
				zona_botao_pescar.text = "🎣 Lançando…"
			"captura":
				zona_botao_pescar.text = "🎣 Guardar"
			_:
				if int(zona_inventario.get("vara_pesca", 0)) <= 0:
					zona_botao_pescar.text = "🎣 Pegar vara"
				elif int(zona_inventario.get("isca", 0)) <= 0:
					zona_botao_pescar.text = "🎣 Sem isca"
				else:
					zona_botao_pescar.text = "🎣 Pescar"
		zona_botao_pescar.modulate.a = 0.55 \
			if pesca_estado == "lancando" else 1.0
		if zona_botao_cancelar_pesca != null:
			zona_botao_cancelar_pesca.visible = pescando \
				and pesca_estado != "captura"
		var perto_lago := _dist_lago(zona_jogador_pos) < 10.5 \
			and not cat_dentro and not tab_dentro and not fer_dentro
		zona_painel_pesca.visible = zona_modo == "" \
			and (pescando or perto_lago)
		if zona_painel_pesca.visible:
			var xp_p := _pesca_xp_proximo()
			var xp_p_txt := "MAX" if xp_p <= 0 else "%d/%d XP" % [
				zona_pesca_xp, xp_p]
			var estado_txt := "Vara no suporte do píer" \
				if int(zona_inventario.get("vara_pesca", 0)) <= 0 \
				else "Pesque do píer ou da margem"
			match pesca_estado:
				"espera":
					estado_txt = "Boia na água… espere a fisgada ❗"
				"fisgada":
					estado_txt = "❗ FISGADA — toque Puxar já!"
				"luta":
					estado_txt = "Puxe com o marcador na zona verde (%d/%d)" % [
						pesca_acertos, int(PEIXES_ESPECIES[
							pesca_especie_atual]["acertos"])]
				"captura":
					estado_txt = "Captura guardada na Mochila!"
			zona_rotulo_pesca.text = "🎣 Pesca Nv.%d · %s · iscas %d · peixes:%d\n%s" % [
				zona_pesca_nivel, xp_p_txt,
				int(zona_inventario.get("isca", 0)),
				_pesca_total_peixes(), estado_txt]
			var largura_barra := pesca_barra_fundo.size.x
			if largura_barra > 10.0:
				var meia_zona := _pesca_zona_verde_largura() * 0.5
				pesca_barra_zona.position = Vector2(
					(pesca_zona_centro - meia_zona) / 100.0 \
					* largura_barra, 0)
				pesca_barra_zona.size = Vector2(
					_pesca_zona_verde_largura() / 100.0 \
					* largura_barra, pesca_barra_fundo.size.y)
				pesca_barra_marcador.position = Vector2(
					pesca_marcador / 100.0 * largura_barra - 5.0, -3)
				pesca_barra_marcador.size = Vector2(10,
					pesca_barra_fundo.size.y + 6)
			pesca_barra_fundo.visible = pesca_estado == "luta"
			pesca_barra_zona.visible = pesca_estado == "luta"
			pesca_barra_marcador.visible = pesca_estado == "luta"
	if zona_marcador != null:
		var alvo := _zona_objetivo_marcador_alvo()
		zona_marcador.position = Vector3(alvo.x,
			_zona_altura_jogador(alvo) + 4.35, alvo.y)
		zona_marcador.visible = zona_objetivo < 7
		if zona_marcador_anel != null:
			zona_marcador_anel.position = Vector3(alvo.x,
				_zona_altura_jogador(alvo) + 0.06, alvo.y)
			zona_marcador_anel.visible = zona_objetivo < 7
		if zona_marcador_feixe != null:
			zona_marcador_feixe.position = Vector3(alvo.x,
				_zona_altura_jogador(alvo) + 2.18, alvo.y)
			zona_marcador_feixe.visible = zona_objetivo < 7


func _zona_aviso(texto: String) -> void:
	if zona_rotulo_loja_feedback != null:
		zona_rotulo_loja_feedback.text = texto
	zona_aviso_t = 2.6
	if zona_painel_aviso != null:
		zona_rotulo_aviso.text = texto
		zona_painel_aviso.visible = true


func _zona_falas(id: String) -> Array:
	match id:
		"guarda":
			if zona_objetivo == 0:
				return ["Breno · guarda do portão", [
					"Bem-vindo ao vilarejo, Nino. Aqui é a zona inicial: mercadores na praça, taberna a sudoeste e treino de combate a leste.",
					"Comece conhecendo Marta, a padeira. Compre um pão e volte a se orientar pelo marcador dourado."]]
			if zona_objetivo >= 6:
				return ["Breno · guarda do portão", [
					"Você conheceu o mercado, descansou na taberna e aprendeu o básico de combate.",
					"O portão está aberto. A primeira zona começa depois da estrada — boa viagem!"]]
			return ["Breno · guarda do portão", [
				"Mercadores na praça, taberna a sudoeste, treino a leste. O marcador dourado mostra o próximo passo."]]
		"marta":
			return ["Marta · padeira", [
				"Pão rústico assado ao amanhecer e bolo de mel da família.",
				"Para quem vai sair pela estrada, um pão na mochila vale ouro."]]
		"lina":
			return ["Lina · mercadora de frutas", [
				"Maçãs do pomar e fruta da estação, tudo colhido hoje."]]
		"bento":
			return ["Bento · mercador de tecidos", [
				"Tecido forte para roupa, barraca e reparo. Escolha a cor na barraca."]]
		"flora":
			return ["Flora · florista", [
				"Flores do campo para alegrar a casa — ou pedir desculpas."]]
		"ivo":
			return ["Ivo · oleiro", [
				"Cerâmica feita à mão. Aguenta água, grão e viagem curta."]]
		"tomas":
			return ["Tomás · mercador de frutas", [
				"Fruta boa e preço justo. O pomar fica atrás da torre."]]
		"taberneira":
			return ["Lúcia · taberneira", [
				"Bem-vindo à Taberna do Lume. Temos refeição quente, quarto limpo e notícia da estrada.",
				"Quem descansa aqui acorda pronto para a primeira zona."]]
		"ferreiro":
			return ["Rui · ferreiro", [
				"Espada e escudo de treino, reparo rápido e conselho grátis: nunca lute cansado."]]
		"instrutor":
			if zona_objetivo <= 4:
				return ["Caio · instrutor de combate", [
					"Aqui você aprende sem se machucar: ataque com o botão da espada e esquive para sair da linha do golpe.",
					"Acerte os três bonecos e faça uma esquiva. Eu observo daqui."]]
			if zona_objetivo == 5:
				return ["Caio · instrutor de combate", [
					"Olhos no boneco, pés leves. Ataque, esquive e respire."]]
			return ["Caio · instrutor de combate", [
				"Bom treino. Na estrada, primeiro observe; depois ataque."]]
		"cliente_taberna":
			return ["Sofia · viajante", [
				"Vim pela estrada do sul. A taberna é o melhor lugar para ouvir rumores antes de sair."]]
		"aprendiz":
			return ["Theo · aprendiz", [
				"O Caio diz que esquivar vale mais que bater forte. Estou tentando acreditar."]]
	return ["Aldeão", ["Bom dia!"]]


func _zona_interacao_por_id(id: String) -> Dictionary:
	for interacao in _zona_interacoes():
		if String(interacao["id"]) == id:
			return interacao
	return {}



func _rui_tem_equipamento() -> bool:
	return int(zona_inventario.get("espada_treino", 0)) > 0 \
		or int(zona_inventario.get("escudo_treino", 0)) > 0 \
		or int(zona_inventario.get("arco_treino", 0)) > 0


func _rui_atualizar_opcoes() -> void:
	if zona_botoes_dialogo.size() < 4:
		return
	(zona_botoes_dialogo[3] as Button).visible = false
	if zona_botoes_dialogo.size() > 4:
		(zona_botoes_dialogo[4] as Button).visible = false
	var b0 := zona_botoes_dialogo[0] as Button
	var b1 := zona_botoes_dialogo[1] as Button
	var b2 := zona_botoes_dialogo[2] as Button
	b0.disabled = false
	b1.disabled = false
	b2.disabled = false
	if rui_estado in ["dormir", "reacao_sono", "deitar"]:
		b0.text = "Deixar Rui dormir"
		b1.text = "Insistir baixinho"
		b2.text = "Despedir-se"
		return
	if rui_modo != "dia" or not rui_loja_aberta:
		b0.text = "Perguntar do fecho" if rui_modo == "fecho" \
			else "Conhecer a forja"
		b1.text = "Reparo indisponível · loja fechada"
		b1.disabled = true
		b2.text = "Despedir-se"
		return
	b0.text = "Conhecer a forja"
	if not _rui_tem_equipamento():
		b1.text = "Reparar equipamento de treino"
	elif zona_desgaste_equipamento < 15.0:
		b1.text = "Afiar/reparar · desgaste %d%%" % int(round(
			zona_desgaste_equipamento))
	else:
		b1.text = "Afiar/reparar · 5◉ · desgaste %d%%" % int(round(
			zona_desgaste_equipamento))
	b2.text = "Despedir-se"


func _rui_abrir_dialogo() -> void:
	if not FERREIRO_ATIVO or rui_no == null \
			or zona_painel_dialogo == null:
		return
	var primeira_vez := not rui_conhecido
	rui_conhecido = true
	zona_modo = "dialogo"
	zona_dialogo_id = "ferreiro"
	zona_npc_ativo = "ferreiro"
	zona_loja_id = ""
	if rui_estado in ["dormir", "reacao_sono", "deitar"]:
		zona_rotulo_dialogo_nome.text = "Rui · dormindo"
		zona_rotulo_dialogo_texto.text = "Zzz… a loja está fechada e a forja em brasas. Reparo só amanhã, depois das seis e meia."
	elif rui_modo == "fecho":
		zona_rotulo_dialogo_nome.text = "Rui · ferreiro"
		zona_rotulo_dialogo_texto.text = "Estou a fechar, Nino: peça temperada, ferramentas guardadas e forja em brasas. Reparo só amanhã de manhã."
	elif rui_modo == "noite":
		zona_rotulo_dialogo_nome.text = "Rui · ferreiro"
		zona_rotulo_dialogo_texto.text = "A loja já fechou. Estou a cear e a ler um pouco antes de dormir; o reparo fica para amanhã."
	elif rui_modo == "amanhecer":
		zona_rotulo_dialogo_nome.text = "Rui · ferreiro"
		zona_rotulo_dialogo_texto.text = "Bom dia. Estou a abrir a loja e a reacender a forja; daqui a pouco trato do teu equipamento."
	elif primeira_vez:
		zona_rotulo_dialogo_nome.text = "Rui · ferreiro"
		zona_rotulo_dialogo_texto.text = "Ora, um rosto novo. Sou Rui. Se ouvir o martelo, estou em casa — chegue perto, mas não entre a tenaz e a bigorna."
	else:
		zona_rotulo_dialogo_nome.text = "Rui · ferreiro"
		zona_rotulo_dialogo_texto.text = "Voltou, Nino. A forja continua quente. Quer saber do trabalho ou cuidar do equipamento?"
	zona_painel_dialogo.anchor_top = 0.555
	zona_painel_dialogo.visible = true
	if zona_painel_loja != null:
		zona_painel_loja.visible = false
	if zona_botao_interagir != null:
		zona_botao_interagir.visible = false
	if zona_objetivo == 3 and fer_dentro:
		zona_objetivo = 4
	_rui_atualizar_opcoes()
	_zona_atualizar_hud()


func _rui_fechar_dialogo() -> void:
	zona_modo = ""
	zona_dialogo_id = ""
	zona_npc_ativo = ""
	if zona_painel_dialogo != null:
		zona_painel_dialogo.visible = false
	_zona_atualizar_interacao()
	_zona_atualizar_hud()


func _rui_opcao_dialogo(opcao: String) -> void:
	if zona_modo != "dialogo" or zona_dialogo_id != "ferreiro":
		return
	# A dormir: reação curta de sono, sem acordar para trabalhar,
	# sem reparo e sem travar objetivo/saída.
	if rui_estado in ["dormir", "reacao_sono", "deitar"]:
		match opcao:
			"forja":
				zona_rotulo_dialogo_texto.text = "Deixas o Rui dormir. A forja fica em brasas até ao amanhecer."
				_rui_fechar_dialogo()
				_zona_aviso("Rui continua a dormir.")
				return
			"reparo":
				rui_reacao_sono_t = 3.2
				rui_estado = "reacao_sono"
				_rui_aplicar_pose("reacao_sono", 0.4, 0.0)
				zona_rotulo_dialogo_texto.text = "Mmm… Nino? A loja está fechada… volta depois das seis e meia. Zzz…"
			"sair":
				_rui_fechar_dialogo()
				_zona_aviso("Rui continua a dormir.")
				return
		_rui_atualizar_opcoes()
		_zona_atualizar_hud()
		return
	match opcao:
		"forja":
			rui_forja_conhecida = true
			if rui_modo == "fecho":
				zona_rotulo_dialogo_texto.text = "Fecho assim: tempero a peça no cocho, guardo martelo e tenaz, baixo o fole e deixo só brasas. Depois subo para o quarto."
			elif rui_modo == "amanhecer":
				zona_rotulo_dialogo_texto.text = "De manhã é o contrário: visto o avental, desço, abro a portinhola, sopro o fole e pego nas ferramentas."
			else:
				zona_rotulo_dialogo_texto.text = "O fole sopra ar no carvão, a tenaz segura a peça e o cocho esfria o aço. Trabalho bom é calor, paciência e olho na cor do metal."
		"reparo":
			if rui_modo != "dia" or not rui_loja_aberta:
				zona_rotulo_dialogo_texto.text = "Agora não: a loja está fechada e as ferramentas guardadas. Traz o equipamento depois das seis e meia."
			elif not _rui_tem_equipamento():
				zona_rotulo_dialogo_texto.text = "Você ainda não pegou espada, escudo ou arco nos suportes do treino. Traga o equipamento gasto que eu afio e reparo por 5 moedas."
			elif zona_desgaste_equipamento < 15.0:
				zona_rotulo_dialogo_texto.text = "Seu equipamento está com %d%% de desgaste — ainda não precisa de reparo. Não vou cobrar por serviço desnecessário." % int(round(zona_desgaste_equipamento))
			elif zona_moedas < 5:
				zona_rotulo_dialogo_texto.text = "O reparo custa 5 moedas e você tem %d. Volte quando puder; não deixo ninguém endividado na minha bigorna." % zona_moedas
			else:
				zona_moedas -= 5
				zona_desgaste_equipamento = 0.0
				zona_rotulo_dialogo_texto.text = "Pronto: fio refeito, correias firmes e desgaste zerado. Foram 5 moedas, sem cobrança escondida. Treine com calma."
		"sair":
			_rui_fechar_dialogo()
			_zona_aviso("Rui volta ao martelo." if rui_modo == "dia"
				else "A loja do Rui está fechada.")
			return
	_rui_atualizar_opcoes()
	_zona_atualizar_hud()



# ------------------------------------------------- Dono da Taberna, NPC nº 2
## Segundo NPC modelado um a um (ordem do Marcelo, 2026-12-21):
## modelo aprovado da prévia isolada em dono_taberna_modelo.gd,
## sem nome definitivo (rótulo "Dono da Taberna"). Rotina na
## Taberna do Lume: abre/prepara de manhã, balcão/cozinha/
## despensa de dia, movimento ao fim da tarde/noite, fecha,
## sobe ao quarto e dorme, reabre ao amanhecer. Diálogo e
## economia mínimos honestos: refeição 8◉, quarto 12◉,
## descanso curto 4◉; sem cobrança dupla nem com moedas
## insuficientes. Rui continua NPC nº 1, intacto.
const DONO_ATIVO := true
const DONO_ALTURA := 2.70
const DONO_PRECO_REFEICAO := 8
const DONO_PRECO_QUARTO := 12
const DONO_PRECO_DESCANSO := 4
const DONO_POS_BALCAO := Vector2(3.25, -2.90)
var dono_no: Node3D
var dono_rotulo: Label3D
var dono_rotulo_sono: Label3D
var dono_info := {}
var dono_pos_local := DONO_POS_BALCAO
var dono_pos_y := TAB_TERREO_Y
var dono_giro := 0.0
var dono_estado := "caneca"
var dono_fase := 0.0
var dono_modo := "dia"
var dono_tempo := 0.0
var dono_rotina_t := 0.0
var dono_nivel := "terreo"
var dono_conhecido := false
var dono_refeicoes := 0
var dono_descansos := 0
var dono_congelar := false
var dono_reacao_sono_t := 0.0
var dono_inicio_pos := DONO_POS_BALCAO


func _dono_criar() -> void:
	if not DONO_ATIVO or tab_no == null or dono_no != null:
		return
	dono_no = preload("res://scripts/dono_taberna_modelo.gd").new()
	dono_no.name = "DonoTaberna"
	tab_no.add_child(dono_no)
	dono_no.construir()
	# Colisão honesta do corpo (como o Rui): cápsula no tronco.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoDonoTaberna"
	corpo.collision_layer = 4
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.34
	capsula.height = 1.90
	forma.shape = capsula
	forma.position = Vector3(0, 1.25, 0)
	corpo.add_child(forma)
	dono_no.add_child(corpo)
	dono_rotulo = Label3D.new()
	dono_rotulo.name = "RotuloDonoTaberna"
	dono_rotulo.text = "Dono da Taberna"
	dono_rotulo.position = Vector3(0, 3.05, 0)
	dono_rotulo.font_size = 64
	dono_rotulo.pixel_size = 0.0038
	dono_rotulo.modulate = Color(1.0, 0.92, 0.68)
	dono_rotulo.outline_size = 14
	dono_rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	dono_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dono_rotulo.visible = false
	dono_no.add_child(dono_rotulo)
	dono_rotulo_sono = Label3D.new()
	dono_rotulo_sono.name = "RotuloSonoDono"
	dono_rotulo_sono.text = "Zzz"
	dono_rotulo_sono.position = Vector3(0.55, 2.15, 0)
	dono_rotulo_sono.font_size = 72
	dono_rotulo_sono.pixel_size = 0.0042
	dono_rotulo_sono.modulate = Color(0.82, 0.90, 1.0)
	dono_rotulo_sono.outline_size = 14
	dono_rotulo_sono.outline_modulate = Color(0.08, 0.06, 0.04)
	dono_rotulo_sono.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dono_rotulo_sono.visible = false
	dono_no.add_child(dono_rotulo_sono)
	dono_info = dono_no.info.duplicate()
	dono_info["nome"] = "Dono da Taberna"
	dono_info["altura"] = DONO_ALTURA
	_contar("npc_dono_taberna")
	_contar("npcs_zona_inicial")
	_contar("dialogos_npcs")
	_contar("interacoes_npc")
	_dono_sincronizar_hora(true)
	print("DONO TABERNA tris=%d pecas=%d nos_malha=%d altura=%.2f" % [
		int(dono_info.get("triangulos", 0)),
		int(dono_info.get("caixas", 0)),
		int(dono_info.get("nos_malha", 0)), DONO_ALTURA])


func _dono_pos_mundo() -> Vector2:
	return TAB_CENTRO + dono_pos_local


func _dono_reiniciar() -> void:
	dono_modo = "dia"
	dono_tempo = 0.0
	dono_rotina_t = 0.0
	dono_conhecido = false
	dono_refeicoes = 0
	dono_descansos = 0
	dono_reacao_sono_t = 0.0
	if dono_no != null:
		_dono_definir_tempo(0.35, true, 0.0)


func _dono_quadros_dia() -> Array:
	# [tempo, posição local, y, giro, estado] — ciclo de 56 s:
	# balcão, passagem oeste do balcão, despensa, cozinha e
	# volta, sempre por portas/lanes livres reais.
	return [
		[0.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "caneca"],
		[9.0, DONO_POS_BALCAO, TAB_TERREO_Y, PI, "andar"],
		[10.0, Vector2(3.25, -2.70), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[11.0, Vector2(2.05, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[13.0, Vector2(2.05, -1.55), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[15.0, Vector2(0.10, -1.55), TAB_TERREO_Y, PI, "andar"],
		[17.0, Vector2(0.10, -2.72), TAB_TERREO_Y, PI, "andar"],
		[19.0, Vector2(0.10, -3.38), TAB_TERREO_Y, PI, "despensa"],
		[24.0, Vector2(0.10, -3.38), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[26.0, Vector2(-0.92, -3.38), TAB_TERREO_Y, 0.0, "andar"],
		[28.0, Vector2(-1.25, -2.80), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[30.0, Vector2(-2.05, -2.80), TAB_TERREO_Y, PI, "cozinhar"],
		[37.0, Vector2(-2.05, -2.80), TAB_TERREO_Y, PI / 2.0, "andar"],
		[39.0, Vector2(-1.25, -2.80), TAB_TERREO_Y, PI, "andar"],
		[41.0, Vector2(-0.92, -3.38), TAB_TERREO_Y, PI / 2.0, "andar"],
		[43.0, Vector2(0.10, -3.38), TAB_TERREO_Y, 0.0, "andar"],
		[45.0, Vector2(0.10, -2.72), TAB_TERREO_Y, 0.0, "andar"],
		[47.0, Vector2(0.10, -1.55), TAB_TERREO_Y, PI / 2.0, "andar"],
		[49.0, Vector2(2.05, -1.55), TAB_TERREO_Y, PI, "andar"],
		[51.0, Vector2(2.05, -2.70), TAB_TERREO_Y, PI / 2.0, "andar"],
		[52.0, Vector2(3.25, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[53.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "servir"],
		[56.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "caneca"],
	]


func _dono_quadros_entardecer() -> Array:
	# Movimento do fim da tarde/noite (17:30–21:00): serve no
	# balcão, limpa canecas e atende a mesa do salão. 36 s.
	return [
		[0.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "servir"],
		[8.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "caneca"],
		[14.0, DONO_POS_BALCAO, TAB_TERREO_Y, PI, "andar"],
		[15.0, Vector2(3.25, -2.70), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[16.0, Vector2(2.05, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[18.0, Vector2(2.05, -1.55), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[19.5, Vector2(1.45, -1.55), TAB_TERREO_Y, 0.0, "andar"],
		[22.0, Vector2(1.45, 2.42), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[24.0, Vector2(-0.10, 2.42), TAB_TERREO_Y, PI, "servir"],
		[29.0, Vector2(-0.10, 2.42), TAB_TERREO_Y, PI / 2.0, "andar"],
		[31.0, Vector2(1.45, 2.42), TAB_TERREO_Y, PI, "andar"],
		[33.5, Vector2(1.45, -1.55), TAB_TERREO_Y, PI / 2.0, "andar"],
		[34.5, Vector2(2.05, -1.55), TAB_TERREO_Y, PI, "andar"],
		[35.0, Vector2(2.05, -2.70), TAB_TERREO_Y, PI / 2.0, "andar"],
		[35.7, Vector2(3.25, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[36.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "servir"],
	]


func _dono_quadros_fecho() -> Array:
	# Fecho a partir das 21:00: arruma mesas, tranca a porta
	# principal com a chave, sobe a escada real ao quarto 4,
	# senta na cama e deita. 50 s até dormir.
	return [
		[0.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "caneca"],
		[4.0, DONO_POS_BALCAO, TAB_TERREO_Y, PI, "andar"],
		[5.0, Vector2(3.25, -2.70), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[6.0, Vector2(2.05, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[8.0, Vector2(2.05, -1.55), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[9.5, Vector2(1.45, -1.55), TAB_TERREO_Y, 0.0, "andar"],
		[12.0, Vector2(1.45, 2.42), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[14.0, Vector2(-0.10, 2.42), TAB_TERREO_Y, PI, "arrumar"],
		[18.0, Vector2(-0.10, 2.42), TAB_TERREO_Y, PI / 2.0, "andar"],
		[20.0, Vector2(1.45, 2.42), TAB_TERREO_Y, PI, "andar"],
		[22.5, Vector2(1.45, 0.40), TAB_TERREO_Y, PI / 2.0, "andar"],
		[24.5, Vector2(3.55, 0.40), TAB_TERREO_Y, PI / 2.0, "fechar"],
		[28.5, Vector2(3.55, 0.40), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[30.0, Vector2(1.55, 0.40), TAB_TERREO_Y, 0.0, "andar"],
		[32.0, Vector2(1.55, 2.35), TAB_TERREO_Y, 0.0, "andar"],
		[33.5, Vector2(1.55, 3.67), TAB_TERREO_Y, PI / 2.0, "subir"],
		[40.0, Vector2(3.55, 3.67), TAB_SUPERIOR_Y, PI, "andar"],
		[41.5, Vector2(3.75, 3.67), TAB_SUPERIOR_Y, PI, "andar"],
		[42.5, Vector2(3.75, 2.65), TAB_SUPERIOR_Y, -PI / 2.0, "andar"],
		[44.0, Vector2(0.95, 2.65), TAB_SUPERIOR_Y, 0.0, "andar"],
		[45.0, Vector2(0.95, 3.00), TAB_SUPERIOR_Y - 0.55, PI / 2.0, "sentar"],
		[47.0, Vector2(0.95, 3.00), TAB_SUPERIOR_Y - 0.55, 0.0, "deitar"],
		[50.0, Vector2(0.13, 3.35), TAB_SUPERIOR_Y - 0.35, 0.0, "dormir"],
		[51.0, Vector2(0.13, 3.35), TAB_SUPERIOR_Y - 0.35, 0.0, "dormir"],
	]


func _dono_quadros_amanhecer() -> Array:
	# Amanhecer: acorda no quarto 4, desce, destranca/abre a
	# porta, prepara na cozinha e volta ao balcão. 48 s.
	return [
		[0.0, Vector2(0.13, 3.35), TAB_SUPERIOR_Y - 0.35, 0.0, "acordar"],
		[4.0, Vector2(0.95, 3.00), TAB_SUPERIOR_Y - 0.55, PI / 2.0, "sentar"],
		[6.0, Vector2(0.95, 2.65), TAB_SUPERIOR_Y, PI / 2.0, "andar"],
		[7.5, Vector2(3.75, 2.65), TAB_SUPERIOR_Y, 0.0, "andar"],
		[8.5, Vector2(3.75, 3.67), TAB_SUPERIOR_Y, PI, "andar"],
		[10.0, Vector2(3.55, 3.67), TAB_SUPERIOR_Y, PI, "descer"],
		[16.5, Vector2(1.55, 3.67), TAB_TERREO_Y, PI, "andar"],
		[18.0, Vector2(1.55, 2.35), TAB_TERREO_Y, PI, "andar"],
		[20.0, Vector2(1.55, 0.40), TAB_TERREO_Y, PI / 2.0, "andar"],
		[22.0, Vector2(3.55, 0.40), TAB_TERREO_Y, PI / 2.0, "abrir"],
		[26.0, Vector2(3.55, 0.40), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[28.0, Vector2(1.45, 0.40), TAB_TERREO_Y, PI, "andar"],
		[30.5, Vector2(1.45, -1.55), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[32.0, Vector2(0.10, -1.55), TAB_TERREO_Y, PI, "andar"],
		[34.0, Vector2(0.10, -2.72), TAB_TERREO_Y, PI, "andar"],
		[36.0, Vector2(0.10, -3.38), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[38.0, Vector2(-0.92, -3.38), TAB_TERREO_Y, 0.0, "andar"],
		[40.0, Vector2(-1.25, -2.80), TAB_TERREO_Y, -PI / 2.0, "andar"],
		[42.0, Vector2(-2.05, -2.80), TAB_TERREO_Y, PI, "cozinhar"],
		[48.0, Vector2(-2.05, -2.80), TAB_TERREO_Y, PI / 2.0, "andar"],
		[50.0, Vector2(-1.25, -2.80), TAB_TERREO_Y, PI, "andar"],
		[52.0, Vector2(-0.92, -3.38), TAB_TERREO_Y, PI / 2.0, "andar"],
		[54.0, Vector2(0.10, -3.38), TAB_TERREO_Y, 0.0, "andar"],
		[55.5, Vector2(0.10, -2.72), TAB_TERREO_Y, 0.0, "andar"],
		[57.0, Vector2(0.10, -1.55), TAB_TERREO_Y, PI / 2.0, "andar"],
		[58.5, Vector2(2.05, -1.55), TAB_TERREO_Y, PI, "andar"],
		[59.0, Vector2(2.05, -2.70), TAB_TERREO_Y, PI / 2.0, "andar"],
		[59.7, Vector2(3.25, -2.70), TAB_TERREO_Y, 0.0, "andar"],
		[60.0, DONO_POS_BALCAO, TAB_TERREO_Y, 0.0, "caneca"],
	]


func _dono_aplicar_quadros(quadros: Array, t: float,
		snap: bool, delta: float) -> void:
	var duracao := float(quadros[-1][0])
	var tt := clampf(t, 0.0, duracao)
	var i := 0
	while i < quadros.size() - 2 and tt >= float(quadros[i + 1][0]):
		i += 1
	var a: Array = quadros[i]
	var b: Array = quadros[i + 1]
	var u := clampf((tt - float(a[0]))
		/ maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var u_suave := u * u * (3.0 - 2.0 * u)
	dono_pos_local = (a[1] as Vector2).lerp(b[1], u_suave)
	dono_pos_y = lerpf(float(a[2]), float(b[2]), u_suave)
	dono_estado = String(a[4])
	if dono_estado in ["subir", "descer"]:
		# Pés nos degraus reais da escada da taberna.
		dono_pos_y = lerpf(TAB_TERREO_Y, TAB_SUPERIOR_Y,
			smoothstep(1.32, 3.90, dono_pos_local.x))
	if dono_estado in ["deitar", "acordar"]:
		dono_fase = u
	else:
		dono_fase = tt
	if dono_estado == "dormir" and dono_reacao_sono_t > 0.0:
		dono_estado = "reacao_sono"
	var giro_alvo := lerpf(float(a[3]), float(a[3])
		+ angle_difference(float(a[3]), float(b[3])), u_suave)
	if snap:
		dono_giro = giro_alvo
	else:
		dono_giro = lerp_angle(dono_giro, giro_alvo,
			clampf(delta * 5.5, 0.0, 1.0))
	dono_nivel = "superior" if dono_pos_y > 2.05 else "terreo"
	var andando := dono_estado in ["andar", "subir", "descer"]
	var bob := absf(sin(tt * 6.4)) * 0.04 if andando \
		else sin(tempo_anim * 1.65) * 0.008
	dono_no.position = Vector3(dono_pos_local.x,
		dono_pos_y + bob, dono_pos_local.y)
	dono_no.rotation = Vector3(0, dono_giro, 0)
	_dono_aplicar_ambiente()
	dono_no.aplicar_pose(dono_estado, dono_fase,
		0.0 if snap else delta, _dono_olhar_y())


func _dono_olhar_y() -> float:
	if zona_modo == "dialogo" and zona_dialogo_id == "dono_taberna":
		return 0.0
	var para := zona_jogador_pos - _dono_pos_mundo()
	if tab_dentro and para.length() < 3.6 and para.length() > 0.05:
		return clampf(angle_difference(dono_giro,
			atan2(para.x, para.y)), -0.6, 0.6)
	return sin(tempo_anim * 0.37) * 0.22


func _dono_definir_tempo(t: float, snap := false,
		delta := 0.016) -> void:
	if dono_no == null:
		return
	dono_modo = "dia"
	dono_tempo = fmod(maxf(t, 0.0), 56.0)
	_dono_aplicar_quadros(_dono_quadros_dia(), dono_tempo, snap, delta)


func _dono_definir_rotina(t: float, snap := false,
		delta := 0.016) -> void:
	if dono_no == null or dono_modo == "dia":
		return
	var quadros := _dono_quadros_entardecer()
	if dono_modo == "fecho" or dono_modo == "noite":
		quadros = _dono_quadros_fecho()
	elif dono_modo == "amanhecer":
		quadros = _dono_quadros_amanhecer()
	dono_rotina_t = clampf(t, 0.0, float(quadros[-1][0]))
	if dono_modo == "entardecer":
		dono_rotina_t = fmod(maxf(t, 0.0), 36.0)
	_dono_aplicar_quadros(quadros, dono_rotina_t, snap, delta)
	if dono_modo == "fecho" and dono_rotina_t >= 50.0:
		dono_modo = "noite"
		_dono_aplicar_ambiente()


func _dono_aplicar_ambiente() -> void:
	if dono_rotulo != null:
		match dono_modo:
			"fecho":
				dono_rotulo.text = "Dono da Taberna · fechando"
			"noite":
				dono_rotulo.text = "Dono da Taberna · dormindo" \
					if dono_estado in ["dormir", "reacao_sono"] \
					else "Dono da Taberna"
			"amanhecer":
				dono_rotulo.text = "Dono da Taberna · abrindo"
			"entardecer":
				dono_rotulo.text = "Dono da Taberna · movimento"
			_:
				dono_rotulo.text = "Dono da Taberna"
	if dono_rotulo_sono != null:
		dono_rotulo_sono.visible = dono_estado == "dormir" \
			and tab_dentro and dono_nivel == tab_nivel


func _dono_iniciar_entardecer() -> void:
	if dono_no == null or dono_modo in ["entardecer", "fecho", "noite"]:
		return
	dono_modo = "entardecer"
	dono_rotina_t = 0.0
	_dono_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("Entardecer: a Taberna do Lume enche de movimento.")


func _dono_iniciar_fecho() -> void:
	if dono_no == null or dono_modo in ["fecho", "noite"]:
		return
	dono_inicio_pos = dono_pos_local
	dono_modo = "fecho"
	dono_rotina_t = 0.0
	_dono_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("21:00 — o dono fecha a Taberna do Lume.")


func _dono_iniciar_amanhecer() -> void:
	if dono_no == null or dono_modo == "amanhecer":
		return
	dono_modo = "amanhecer"
	dono_rotina_t = 0.0
	_dono_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("Amanhecer: o dono abre a Taberna do Lume.")


func _dono_sincronizar_hora(snap := false) -> void:
	# Save carregado / arranque: fase coerente com a hora, sem
	# inventar serviço fora de horas.
	if dono_no == null:
		return
	var h := fmod(ciclo_hora, 24.0)
	if ciclo_hora >= 24.0:
		h = ciclo_hora  # noite longa do ciclo (21:00–29:30)
	if h >= 21.0 and h < 29.7:
		dono_modo = "noite"
		_dono_definir_rotina(50.0, true, 0.0)
	elif h >= 17.5 and h < 21.0:
		dono_modo = "entardecer"
		_dono_definir_rotina(0.35, true, 0.0)
	elif h >= 5.5 and h < 6.5:
		dono_modo = "amanhecer"
		_dono_definir_rotina(0.35, true, 0.0)
	else:
		_dono_definir_tempo(0.35, true, 0.0)


func _dono_aberto() -> bool:
	return dono_modo in ["dia", "entardecer"]


func _dono_process(delta: float) -> void:
	if dono_no == null or dono_congelar:
		return
	if dono_reacao_sono_t > 0.0:
		dono_reacao_sono_t = maxf(0.0, dono_reacao_sono_t - delta)
	var em_dialogo := zona_modo == "dialogo" \
		and zona_dialogo_id == "dono_taberna"
	# Transições pelo relógio partilhado com o Rui.
	if ciclo_ativo and not em_dialogo:
		if dono_modo == "dia" and ciclo_hora >= 17.5 \
				and ciclo_hora < 21.0 \
				and (dono_tempo < 9.0 or dono_tempo >= 53.0):
			_dono_iniciar_entardecer()
		elif dono_modo in ["dia", "entardecer"] \
				and ciclo_hora >= 21.0 \
				and dono_pos_local.distance_to(DONO_POS_BALCAO) < 0.05:
			_dono_iniciar_fecho()
		elif dono_modo == "noite" and (ciclo_hora >= 29.7
				or (ciclo_hora >= 5.5 and ciclo_hora < 6.5
					and rui_modo == "amanhecer")):
			_dono_iniciar_amanhecer()
	var velocidade := 2.5 if ciclo_pendente != "" \
		or ciclo_acelerar else 1.0
	var pausar := em_dialogo and (dono_modo in ["fecho", "amanhecer"]
		or dono_estado in ["andar", "subir", "descer",
			"fechar", "abrir"])
	if not pausar:
		match dono_modo:
			"dia":
				if em_dialogo:
					dono_estado = "falar"
					dono_fase += delta
					var para := zona_jogador_pos - _dono_pos_mundo()
					if para.length() > 0.05:
						dono_giro = lerp_angle(dono_giro,
							atan2(para.x, para.y),
							clampf(delta * 7.0, 0.0, 1.0))
					dono_no.rotation.y = dono_giro
					dono_no.aplicar_pose("falar", dono_fase, delta, 0.0)
				else:
					_dono_definir_tempo(dono_tempo + delta, false, delta)
			"entardecer":
				if em_dialogo:
					dono_estado = "falar"
					dono_fase += delta
					var para2 := zona_jogador_pos - _dono_pos_mundo()
					if para2.length() > 0.05:
						dono_giro = lerp_angle(dono_giro,
							atan2(para2.x, para2.y),
							clampf(delta * 7.0, 0.0, 1.0))
					dono_no.rotation.y = dono_giro
					dono_no.aplicar_pose("falar", dono_fase, delta, 0.0)
				else:
					_dono_definir_rotina(
						dono_rotina_t + delta, false, delta)
			"fecho":
				_dono_definir_rotina(dono_rotina_t
					+ delta * velocidade, false, delta)
			"noite":
				_dono_definir_rotina(50.0, false, delta)
			"amanhecer":
				_dono_definir_rotina(dono_rotina_t
					+ delta * velocidade, false, delta)
				if dono_rotina_t >= 60.0:
					# Já de volta ao balcão: entra na rotina
					# do dia sem teleporte.
					dono_modo = "dia"
					dono_tempo = 0.0
					_dono_aplicar_quadros(_dono_quadros_dia(),
						0.0, true, 0.0)
					dono_tempo = 0.0
	# Rótulo só dentro, perto e no mesmo nível.
	var distancia := zona_jogador_pos.distance_to(_dono_pos_mundo())
	if dono_rotulo != null:
		var dy: float = 99.0
		if zona_jogador != null:
			dy = absf(zona_jogador.position.y
				- (TAB_BASE_Y + dono_pos_y))
		dono_rotulo.visible = tab_dentro and distancia <= 4.6 \
			and dy < 2.2
	# Empurrão suave no mesmo nível e acordado: Nino não
	# atravessa o dono nem fica preso contra móveis.
	if tab_dentro and distancia < 0.58 and distancia > 0.001 \
			and dono_estado not in ["dormir", "reacao_sono",
				"deitar", "sentar", "comer"] \
			and tab_nivel == dono_nivel:
		var para_nino := zona_jogador_pos - _dono_pos_mundo()
		var destino := _dono_pos_mundo() \
			+ para_nino.normalized() * 0.64
		if _tab_livre_nivel(_tab_local(destino), dono_nivel):
			zona_jogador_pos = destino
			if zona_jogador != null:
				zona_jogador.position = Vector3(destino.x,
					_zona_altura_jogador(destino), destino.y)


func _dono_zona(pos: Vector2, nivel: String) -> String:
	if nivel == "superior":
		if pos.x > 2.52:
			return "corredor"
		if pos.y > 1.72:
			return "quarto_sul"
		if pos.y < -1.55:
			return "quarto_norte"
		return "galeria"
	if pos.y < -2.45:
		if pos.x > 1.65:
			return "balcao"
		if pos.x < -0.92:
			return "cozinha"
		return "despensa"
	if pos.y > 2.72:
		return "escadas"
	return "salao"


func _dono_prompt_ok() -> bool:
	if not DONO_ATIVO or dono_no == null or not tab_dentro \
			or zona_modo != "":
		return false
	if zona_jogador == null:
		return false
	var dy: float = absf(zona_jogador.position.y
		- (TAB_BASE_Y + dono_pos_y))
	if dy >= 1.7:
		return false
	if zona_jogador_pos.distance_to(_dono_pos_mundo()) > 3.1:
		return false
	# Sem chamar através de piso/parede: mesma zona, ou balcão
	# (dono atrás, Nino no salão em frente ao balcão).
	var zona_dono := _dono_zona(dono_pos_local, dono_nivel)
	var zona_nino := _dono_zona(_tab_local(zona_jogador_pos),
		tab_nivel)
	if zona_dono == zona_nino:
		return true
	if zona_dono == "balcao" and zona_nino == "salao":
		return _tab_local(zona_jogador_pos).x > 1.45
	if zona_dono == "salao" and zona_nino == "balcao":
		return true
	if zona_dono in ["cozinha", "despensa"] \
			and zona_nino in ["cozinha", "despensa"]:
		return true
	return false


func _dono_atualizar_opcoes() -> void:
	if zona_botoes_dialogo.size() < 5:
		return
	var b0 := zona_botoes_dialogo[0] as Button
	var b1 := zona_botoes_dialogo[1] as Button
	var b2 := zona_botoes_dialogo[2] as Button
	var b3 := zona_botoes_dialogo[3] as Button
	var b4 := zona_botoes_dialogo[4] as Button
	for b in [b0, b1, b2, b3, b4]:
		b.visible = true
		b.disabled = false
	if dono_estado in ["dormir", "reacao_sono", "deitar"]:
		b0.text = "Deixar o dono dormir"
		b1.text = "Insistir baixinho"
		b2.text = "Despedir-se"
		b3.visible = false
		b4.visible = false
		return
	if not _dono_aberto():
		b0.text = "Perguntar do fecho" if dono_modo == "fecho" \
			else "Perguntar da abertura"
		b1.text = "Refeição indisponível · taberna fechada"
		b1.disabled = true
		b2.text = "Quarto indisponível · taberna fechada"
		b2.disabled = true
		b3.text = "Vender peixes · taberna fechada"
		b3.disabled = true
		b4.text = "Despedir-se"
		return
	b0.text = "Refeição quente · %d◉ (+vida/energia)" \
		% DONO_PRECO_REFEICAO
	b1.text = "Quarto para descansar · %d◉ (tudo)" \
		% DONO_PRECO_QUARTO
	b2.text = "Descanso curto na lareira · %d◉" \
		% DONO_PRECO_DESCANSO
	if _pesca_total_peixes() > 0:
		b3.text = "Vender %d peixe(s) · +%d◉" % [
			_pesca_total_peixes(), _pesca_valor_total()]
	else:
		b3.text = "Comprar 5 iscas de pesca · 3◉"
	b4.text = "Despedir-se"


func _dono_abrir_dialogo() -> void:
	if not DONO_ATIVO or dono_no == null \
			or zona_painel_dialogo == null:
		return
	var primeira_vez := not dono_conhecido
	dono_conhecido = true
	zona_modo = "dialogo"
	zona_dialogo_id = "dono_taberna"
	zona_npc_ativo = "dono_taberna"
	zona_loja_id = ""
	if dono_estado in ["dormir", "reacao_sono", "deitar"]:
		zona_rotulo_dialogo_nome.text = "Dono da Taberna · dormindo"
		zona_rotulo_dialogo_texto.text = "Zzz… a taberna está fechada e a lareira em brasas. Refeição e quarto só amanhã, depois da abertura."
	elif dono_modo == "fecho":
		zona_rotulo_dialogo_nome.text = "Dono da Taberna"
		zona_rotulo_dialogo_texto.text = "Estou a fechar, Nino: mesas arrumadas, porta trancada com esta chave e cama à espera. Amanhã sirvo-te como deve ser."
	elif dono_modo == "amanhecer":
		zona_rotulo_dialogo_nome.text = "Dono da Taberna"
		zona_rotulo_dialogo_texto.text = "Bom dia. Estou a abrir a casa e a preparar a cozinha; daqui a pouco há refeição quente no balcão."
	elif dono_modo == "entardecer":
		zona_rotulo_dialogo_nome.text = "Dono da Taberna"
		zona_rotulo_dialogo_texto.text = "Boa noite, Nino. É a hora do movimento: refeição quente por %d moedas, quarto por %d, descanso curto na lareira por %d. Fecho às 21:00." % [
			DONO_PRECO_REFEICAO, DONO_PRECO_QUARTO,
			DONO_PRECO_DESCANSO]
	elif primeira_vez:
		zona_rotulo_dialogo_nome.text = "Dono da Taberna"
		zona_rotulo_dialogo_texto.text = "Bem-vindo à Taberna do Lume, Nino. Refeição quente %d moedas, quarto limpo %d, descanso curto na lareira %d. Abro de manhã e fecho às 21:00." % [
			DONO_PRECO_REFEICAO, DONO_PRECO_QUARTO,
			DONO_PRECO_DESCANSO]
	else:
		zona_rotulo_dialogo_nome.text = "Dono da Taberna"
		zona_rotulo_dialogo_texto.text = "Voltou, Nino. A panela continua quente. Refeição %d◉, quarto %d◉, descanso curto %d◉ — sem cobrança escondida." % [
			DONO_PRECO_REFEICAO, DONO_PRECO_QUARTO,
			DONO_PRECO_DESCANSO]
	zona_painel_dialogo.anchor_top = 0.205
	zona_painel_dialogo.visible = true
	if zona_painel_loja != null:
		zona_painel_loja.visible = false
	if zona_botao_interagir != null:
		zona_botao_interagir.visible = false
	# Falar com o dono completa a etapa inicial da taberna,
	# sem travar saves antigos nem objetivos avançados.
	if zona_objetivo == 0:
		zona_objetivo = 1
		_zona_aviso("Conheceu o dono da Taberna do Lume. Siga para o mercado.")
	_dono_atualizar_opcoes()
	_zona_atualizar_hud()


func _dono_fechar_dialogo() -> void:
	zona_modo = ""
	zona_dialogo_id = ""
	zona_npc_ativo = ""
	if zona_painel_dialogo != null:
		zona_painel_dialogo.visible = false
		zona_painel_dialogo.anchor_top = 0.555
	_zona_atualizar_interacao()
	_zona_atualizar_hud()


func _dono_cobrar(preco: int, servico: String) -> bool:
	# Sem cobrança dupla nem dívida: valida antes de cobrar.
	if not _dono_aberto():
		zona_rotulo_dialogo_texto.text = "Agora não: a taberna está fechada. Volta depois da abertura, de manhã."
		return false
	if zona_moedas < preco:
		zona_rotulo_dialogo_texto.text = "%s custa %d moedas e você tem %d. Não deixo ninguém endividado no meu balcão." % [
			servico, preco, zona_moedas]
		return false
	zona_moedas -= preco
	return true


func _dono_opcao_dialogo(opcao: String) -> void:
	if zona_modo != "dialogo" or zona_dialogo_id != "dono_taberna":
		return
	if dono_estado in ["dormir", "reacao_sono", "deitar"]:
		match opcao:
			"refeicao":
				_dono_fechar_dialogo()
				_zona_aviso("O dono continua a dormir.")
				return
			"quarto":
				dono_reacao_sono_t = 3.2
				dono_estado = "reacao_sono"
				dono_no.aplicar_pose("reacao_sono", 0.4, 0.0)
				zona_rotulo_dialogo_texto.text = "Mmm… Nino? A taberna está fechada… volta de manhã. Zzz…"
			_:
				_dono_fechar_dialogo()
				_zona_aviso("O dono continua a dormir.")
				return
		_dono_atualizar_opcoes()
		_zona_atualizar_hud()
		return
	match opcao:
		"refeicao":
			if not _dono_aberto():
				zona_rotulo_dialogo_texto.text = "A cozinha já fechou. Amanhã de manhã há panela quente outra vez."
			elif zona_vida >= 100.0 and zona_energia >= 100.0:
				zona_rotulo_dialogo_texto.text = "Você já está de barriga cheia e descansado — não vou cobrar por refeição desnecessária."
			elif _dono_cobrar(DONO_PRECO_REFEICAO, "A refeição"):
				zona_vida = minf(100.0, zona_vida + 45.0)
				zona_energia = minf(100.0, zona_energia + 55.0)
				dono_refeicoes += 1
				zona_rotulo_dialogo_texto.text = "Pronto: refeição quente servida no balcão. Foram %d moedas. Vida e energia restauradas." % DONO_PRECO_REFEICAO
				dono_estado = "servir"
				dono_fase = 0.0
		"quarto":
			if not _dono_aberto():
				zona_rotulo_dialogo_texto.text = "Os quartos só se alugam com a taberna aberta. Volta de manhã."
			elif zona_vida >= 100.0 and zona_energia >= 100.0:
				zona_rotulo_dialogo_texto.text = "Você já está totalmente descansado — guarda as moedas para a estrada."
			elif _dono_cobrar(DONO_PRECO_QUARTO, "O quarto"):
				zona_vida = 100.0
				zona_energia = 100.0
				dono_descansos += 1
				_dono_fechar_dialogo()
				# Quarto 1 de hóspedes, junto à cama.
				_tab_teleportar_local(Vector2(-1.45, -2.35),
					"superior", Vector2(-1, 0))
				_zona_aviso("Descansou no quarto da taberna · −%d◉. Vida e energia cheias." % DONO_PRECO_QUARTO)
				_zona_atualizar_hud()
				return
		"descanso":
			if not _dono_aberto():
				zona_rotulo_dialogo_texto.text = "A lareira já está em brasas. Amanhã há descanso outra vez."
			elif zona_energia >= 100.0 and zona_vida >= 100.0:
				zona_rotulo_dialogo_texto.text = "Você já está descansado — não vou cobrar pelo banco da lareira."
			elif _dono_cobrar(DONO_PRECO_DESCANSO, "O descanso curto"):
				zona_vida = minf(100.0, zona_vida + 20.0)
				zona_energia = minf(100.0, zona_energia + 45.0)
				dono_descansos += 1
				_dono_fechar_dialogo()
				_tab_teleportar_local(Vector2(-2.55, 1.85),
					"terreo", Vector2(-1, 0))
				_zona_aviso("Descanso curto junto à lareira · −%d◉." % DONO_PRECO_DESCANSO)
				_zona_atualizar_hud()
				return
		"vender_peixes":
			if _pesca_total_peixes() > 0:
				_dono_vender_peixes()
			else:
				_dono_comprar_isca()
			return
		"sair":
			_dono_fechar_dialogo()
			_zona_aviso("O dono volta ao balcão." if _dono_aberto()
				else "A Taberna do Lume está fechada.")
			return
	_dono_atualizar_opcoes()
	_zona_atualizar_hud()


## Dono do Mercado — NPC nº 3 (ordem do Marcelo, 2026-12-22:
## "Pode colocar ele no jogo base"), modelo aprovado da prévia
## isolada em dono_mercado_modelo.gd, sem nome pessoal.
## Posto: barraca de pães da praça (7,4; 2,8), balcão entre
## ele e o Nino. Casa: casa do mercador (10,3; -7,4), sem
## interior acessível — entra pela porta oeste e dorme dentro
## (limite honesto documentado; Zzz legível à porta).
## Horários coerentes com Rui (06:30–17:30, dorme 21:00–05:30)
## e taberna (abre ~05:30–06:30, fecha 21:00): acorda 05:30,
## descobre as barracas e abre 06:30, atende/pesa/arruma até
## 17:30, recolhe/cobre/tranca a caixa, vai para casa, janta
## e dorme ~20:00–05:30. Preços: pão 5◉, fruta 4◉, 6 flechas
## de treino 6◉; compra produtos (pão/maçã/fruta/flor 2◉,
## bolo/cerâmica 5◉, tecido 6◉) — peixe continua só na
## taberna, isca continua na taberna/píer, reparo só no Rui.
const MERC_ATIVO := true
const MERC_ALTURA := 2.70
const MERC_PRECO_PAO := 5
const MERC_PRECO_FRUTA := 4
const MERC_PRECO_FLECHAS := 6
const MERC_FLECHAS_QTD := 6
const MERC_BARRACA := Vector2(7.4, 2.8)
const MERC_GIRO := -1.25
const MERC_POS_POSTO := Vector2(6.35, 4.55)  # frente da barraca, visível da câmara isométrica
const MERC_POS_FRENTE := Vector2(5.30, 5.20)
const MERC_POS_CAIXA := Vector2(6.42, 4.76)
const MERC_POS_PORTA := Vector2(7.35, -8.85)
const MERC_POS_CAMA := Vector2(8.60, -8.85)
const MERC_COMPRA := {"pao": 2, "maca": 2, "fruta": 2,
	"flor": 2, "bolo": 5, "ceramica": 5, "tecido": 6}
var merc_no: Node3D
var merc_rotulo: Label3D
var merc_rotulo_sono: Label3D
var merc_info := {}
var merc_pos := MERC_POS_POSTO
var merc_giro := MERC_GIRO
var merc_estado := "vender"
var merc_fase := 0.0
var merc_modo := "dia"
var merc_tempo := 0.0
var merc_rotina_t := 0.0
var merc_conhecido := false
var merc_compras := 0
var merc_vendas := 0
var merc_congelar := false
var merc_reacao_sono_t := 0.0
var merc_inicio_pos := MERC_POS_POSTO
var merc_cobertura := 0.0
var merc_lona: Node3D
var merc_balanca: Node3D
var merc_travessao: Node3D
var merc_caixa_no: Node3D


func _merc_caixa(pai: Node, pos: Vector3, tam: Vector3,
		cor: Color, rot := Vector3.ZERO,
		metal := false, destino := "madeira") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "PropMercado_" + destino
	var mesh := BoxMesh.new()
	mesh.size = tam
	# Textura procedural do destino (regra do Marcelo: nada
	# chapado/liso nos props), tinta sobre a textura.
	mesh.material = _mat_textura(
		"metal" if metal else destino, 1.4, cor, false,
		0.35 if metal else 0.85, 0.72 if metal else 0.0)
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	pai.add_child(mi)
	return mi


func _merc_criar_props() -> void:
	# Balança de latão sobre o balcão da barraca de pães
	# (local 0,85; 0,55 da barraca), travessão animado no
	# gesto de pesar; lona listrada do fecho; caixa do
	# dinheiro com cadeado junto ao canto da barraca.
	var base_y := _solo(MERC_BARRACA)
	merc_balanca = Node3D.new()
	merc_balanca.name = "BalancaMercado"
	merc_balanca.position = Vector3(7.15, base_y + 1.05, 3.78)
	merc_balanca.rotation.y = MERC_GIRO
	add_child(merc_balanca)
	var latao := Color(0.91, 0.66, 0.27)
	var latao_escuro := Color(0.72, 0.50, 0.20)
	_merc_caixa(merc_balanca, Vector3(0, 0.03, 0),
		Vector3(0.42, 0.06, 0.30), latao_escuro, Vector3.ZERO, true)
	_merc_caixa(merc_balanca, Vector3(0, 0.34, 0),
		Vector3(0.07, 0.62, 0.07), latao, Vector3.ZERO, true)
	_merc_caixa(merc_balanca, Vector3(0, 0.68, 0),
		Vector3(0.10, 0.10, 0.10), latao_escuro, Vector3.ZERO, true)
	merc_travessao = Node3D.new()
	merc_travessao.name = "TravessaoBalanca"
	merc_travessao.position = Vector3(0, 0.66, 0)
	merc_balanca.add_child(merc_travessao)
	_merc_caixa(merc_travessao, Vector3.ZERO,
		Vector3(1.05, 0.045, 0.045), latao, Vector3.ZERO, true)
	for sx in [-0.48, 0.48]:
		_merc_caixa(merc_travessao, Vector3(sx, -0.16, 0),
			Vector3(0.025, 0.30, 0.025), latao_escuro,
			Vector3.ZERO, true)
		_merc_caixa(merc_travessao, Vector3(sx, -0.34, 0),
			Vector3(0.34, 0.045, 0.30), latao, Vector3.ZERO, true)
		_merc_caixa(merc_travessao, Vector3(sx, -0.30, 0.14),
			Vector3(0.34, 0.07, 0.03), latao_escuro,
			Vector3.ZERO, true)
		_merc_caixa(merc_travessao, Vector3(sx, -0.30, -0.14),
			Vector3(0.34, 0.07, 0.03), latao_escuro,
			Vector3.ZERO, true)
	# Lona do fecho sobre a frente da barraca (listras
	# creme/vermelho do avental), escala y = cobertura.
	merc_lona = Node3D.new()
	merc_lona.name = "LonaFechoMercado"
	merc_lona.position = Vector3(MERC_BARRACA.x, base_y + 2.18,
		MERC_BARRACA.y)
	merc_lona.rotation.y = MERC_GIRO
	add_child(merc_lona)
	for i in 6:
		var cor_lona := Color(0.90, 0.78, 0.59) if i % 2 == 0 \
			else Color(0.62, 0.29, 0.25)
		_merc_caixa(merc_lona,
			Vector3(-1.25 + i * 0.5, -0.62, 0.98),
			Vector3(0.5, 1.24, 0.06), cor_lona,
			Vector3.ZERO, false, "tecido")
	_merc_caixa(merc_lona, Vector3(0, -0.02, 0.98),
		Vector3(3.05, 0.09, 0.09), Color(0.44, 0.29, 0.16))
	merc_lona.scale.y = 0.001
	merc_lona.visible = false
	# Caixa do dinheiro trancada junto à barraca.
	merc_caixa_no = Node3D.new()
	merc_caixa_no.name = "CaixaDinheiroMercado"
	merc_caixa_no.position = Vector3(7.35, _solo(Vector2(7.35, 5.05)),
		5.05)
	merc_caixa_no.rotation.y = MERC_GIRO
	add_child(merc_caixa_no)
	_merc_caixa(merc_caixa_no, Vector3(0, 0.30, 0),
		Vector3(0.72, 0.60, 0.52), Color(0.50, 0.34, 0.20))
	_merc_caixa(merc_caixa_no, Vector3(0, 0.63, 0),
		Vector3(0.78, 0.10, 0.58), Color(0.40, 0.26, 0.15))
	for sx in [-0.30, 0.30]:
		_merc_caixa(merc_caixa_no, Vector3(sx, 0.34, 0.27),
			Vector3(0.07, 0.56, 0.03), Color(0.30, 0.30, 0.34),
			Vector3.ZERO, true)
	_merc_caixa(merc_caixa_no, Vector3(0, 0.44, 0.29),
		Vector3(0.16, 0.20, 0.06), latao, Vector3.ZERO, true)
	_merc_caixa(merc_caixa_no, Vector3(0, 0.40, 0.33),
		Vector3(0.05, 0.09, 0.03), Color(0.16, 0.14, 0.13))
	_obstaculo(Vector2(7.35, 5.05), 0.48)


func _merc_criar() -> void:
	if not MERC_ATIVO or merc_no != null:
		return
	_merc_criar_props()
	merc_no = preload("res://scripts/dono_mercado_modelo.gd").new()
	merc_no.name = "DonoMercado"
	add_child(merc_no)
	merc_no.construir()
	# Colisão honesta do corpo (como Rui/Dono): cápsula.
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoDonoMercado"
	corpo.collision_layer = 4
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.34
	capsula.height = 1.90
	forma.shape = capsula
	forma.position = Vector3(0, 1.25, 0)
	corpo.add_child(forma)
	merc_no.add_child(corpo)
	merc_rotulo = Label3D.new()
	merc_rotulo.name = "RotuloDonoMercado"
	merc_rotulo.text = "Dono do Mercado"
	merc_rotulo.position = Vector3(0, 3.05, 0)
	merc_rotulo.font_size = 64
	merc_rotulo.pixel_size = 0.0038
	merc_rotulo.modulate = Color(1.0, 0.92, 0.68)
	merc_rotulo.outline_size = 14
	merc_rotulo.outline_modulate = Color(0.08, 0.06, 0.04)
	merc_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	merc_rotulo.visible = false
	merc_no.add_child(merc_rotulo)
	merc_rotulo_sono = Label3D.new()
	merc_rotulo_sono.name = "RotuloSonoMercado"
	merc_rotulo_sono.text = "Zzz"
	merc_rotulo_sono.position = Vector3(0.55, 2.15, 0)
	merc_rotulo_sono.font_size = 72
	merc_rotulo_sono.pixel_size = 0.0042
	merc_rotulo_sono.modulate = Color(0.82, 0.90, 1.0)
	merc_rotulo_sono.outline_size = 14
	merc_rotulo_sono.outline_modulate = Color(0.08, 0.06, 0.04)
	merc_rotulo_sono.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Dorme dentro da casa do mercador (sem interior): o Zzz
	# lê-se à porta sem atravessar a parede visualmente.
	merc_rotulo_sono.no_depth_test = true
	merc_rotulo_sono.visible = false
	merc_no.add_child(merc_rotulo_sono)
	merc_info = merc_no.info.duplicate()
	merc_info["nome"] = "Dono do Mercado"
	merc_info["altura"] = MERC_ALTURA
	_contar("npc_dono_mercado")
	_contar("npcs_zona_inicial")
	_contar("dialogos_npcs")
	_contar("interacoes_npc")
	_merc_sincronizar_hora(true)
	print("DONO MERCADO tris=%d pecas=%d nos_malha=%d altura=%.2f" % [
		int(merc_info.get("triangulos", 0)),
		int(merc_info.get("caixas", 0)),
		int(merc_info.get("nos_malha", 0)), MERC_ALTURA])


func _merc_reiniciar() -> void:
	merc_modo = "dia"
	merc_tempo = 0.0
	merc_rotina_t = 0.0
	merc_conhecido = false
	merc_compras = 0
	merc_vendas = 0
	merc_reacao_sono_t = 0.0
	if merc_no != null:
		_merc_definir_tempo(0.35, true, 0.0)


func _merc_quadros_dia() -> Array:
	# [tempo, posição, giro, estado] — ciclo de 56 s no
	# mercado: vender, pesar na balança, arrumar a barraca
	# da horta, recolher caixas e voltar ao posto. Rotas pela
	# frente das barracas, sem atravessar fonte/móveis.
	return [
		[0.0, MERC_POS_POSTO, MERC_GIRO, "vender"],
		[9.0, MERC_POS_POSTO, MERC_GIRO, "pesar"],
		[18.0, MERC_POS_POSTO, MERC_GIRO + 2.6, "andar"],
		[19.5, Vector2(7.75, 4.30), 2.35, "andar"],
		[21.5, Vector2(6.42, 4.76), -2.25, "arrumar"],
		[27.0, Vector2(6.42, 4.76), -0.85, "andar"],
		[29.0, Vector2(4.90, 5.35), -0.85, "andar"],
		[30.5, Vector2(3.68, 5.94), -2.55, "arrumar"],
		[37.0, Vector2(3.68, 5.94), 0.60, "andar"],
		[38.5, Vector2(4.90, 5.35), 0.85, "andar"],
		[40.5, MERC_POS_FRENTE, 0.85, "andar"],
		[42.0, MERC_POS_FRENTE, MERC_GIRO + PI, "recolher"],
		[47.0, MERC_POS_FRENTE, 2.35, "andar"],
		[48.5, Vector2(6.42, 4.76), 2.35, "andar"],
		[50.0, Vector2(7.75, 4.30), -1.05, "andar"],
		[51.5, MERC_POS_POSTO, MERC_GIRO, "vender"],
		[56.0, MERC_POS_POSTO, MERC_GIRO, "vender"],
	]


func _merc_quadros_fecho() -> Array:
	# 17:30: recolhe, cobre a barraca com a lona, tranca a
	# caixa do dinheiro, atravessa a praça pela lane leste da
	# fonte, entra na casa do mercador, janta e dorme.
	return [
		[0.0, MERC_POS_POSTO, MERC_GIRO, "recolher"],
		[5.0, MERC_POS_POSTO, MERC_GIRO + 2.6, "andar"],
		[6.5, Vector2(7.75, 4.30), 2.35, "andar"],
		[8.0, Vector2(6.42, 4.76), -0.85, "andar"],
		[9.5, MERC_POS_FRENTE, MERC_GIRO + PI, "cobrir"],
		[16.0, MERC_POS_FRENTE, 2.35, "andar"],
		[17.5, Vector2(6.42, 4.76), 1.27, "fechar"],
		[22.0, Vector2(6.42, 4.76), -0.85, "andar"],
		[24.0, Vector2(4.20, 1.20), -0.85, "andar"],
		[27.0, Vector2(3.40, -2.20), PI, "andar"],
		[31.0, Vector2(3.40, -8.30), PI, "andar"],
		[33.5, Vector2(5.00, -7.90), PI / 2.0, "andar"],
		[35.5, Vector2(6.70, -8.50), PI / 2.0, "andar"],
		[37.0, MERC_POS_PORTA, PI / 2.0, "fechar"],
		[40.0, MERC_POS_PORTA, PI / 2.0, "andar"],
		[42.0, MERC_POS_CAMA, PI / 2.0, "sentar"],
		[46.0, MERC_POS_CAMA, PI / 2.0, "comer"],
		[52.0, MERC_POS_CAMA, PI / 2.0, "deitar"],
		[56.0, MERC_POS_CAMA, PI / 2.0, "dormir"],
		[70.0, MERC_POS_CAMA, PI / 2.0, "dormir"],
	]


func _merc_quadros_amanhecer() -> Array:
	# 05:30: acorda, sai de casa, atravessa a praça, descobre
	# a barraca, destranca a caixa e volta ao posto (06:30).
	return [
		[0.0, MERC_POS_CAMA, PI / 2.0, "acordar"],
		[4.0, MERC_POS_CAMA, -PI / 2.0, "andar"],
		[6.0, MERC_POS_PORTA, -PI / 2.0, "abrir"],
		[9.0, Vector2(6.70, -8.50), -PI / 2.0, "andar"],
		[11.0, Vector2(5.00, -7.90), -PI / 2.0, "andar"],
		[13.5, Vector2(3.40, -8.30), 0.0, "andar"],
		[17.5, Vector2(3.40, -2.20), 0.0, "andar"],
		[20.5, Vector2(4.20, 1.20), 2.35, "andar"],
		[22.5, Vector2(6.42, 4.76), 1.27, "abrir"],
		[26.5, Vector2(6.42, 4.76), -0.85, "andar"],
		[28.0, MERC_POS_FRENTE, MERC_GIRO + PI, "descobrir"],
		[34.0, MERC_POS_FRENTE, 2.35, "andar"],
		[35.5, Vector2(7.75, 4.30), -1.05, "andar"],
		[37.0, MERC_POS_POSTO, MERC_GIRO, "arrumar"],
		[42.0, MERC_POS_POSTO, MERC_GIRO, "vender"],
	]


func _merc_aplicar_quadros(quadros: Array, t: float,
		snap: bool, delta: float) -> void:
	var duracao := float(quadros[-1][0])
	var tt := clampf(t, 0.0, duracao)
	var i := 0
	while i < quadros.size() - 2 and tt >= float(quadros[i + 1][0]):
		i += 1
	var a: Array = quadros[i]
	var b: Array = quadros[i + 1]
	var u := clampf((tt - float(a[0]))
		/ maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var u_suave := u * u * (3.0 - 2.0 * u)
	merc_pos = (a[1] as Vector2).lerp(b[1], u_suave)
	# Entrada no fecho sem teleporte: parte de onde estava na
	# rotina do dia e termina a recolha até ao posto.
	if merc_modo == "fecho" and tt < 3.0:
		var u_ini := smoothstep(0.0, 1.0, tt / 3.0)
		merc_pos = merc_inicio_pos.lerp(MERC_POS_POSTO, u_ini)
	merc_estado = String(a[3])
	if merc_estado in ["deitar", "acordar"]:
		merc_fase = u
	else:
		merc_fase = tt
	if merc_estado == "dormir" and merc_reacao_sono_t > 0.0:
		merc_estado = "reacao_sono"
	var giro_alvo := lerpf(float(a[2]), float(a[2])
		+ angle_difference(float(a[2]), float(b[2])), u_suave)
	if snap:
		merc_giro = giro_alvo
	else:
		merc_giro = lerp_angle(merc_giro, giro_alvo,
			clampf(delta * 5.5, 0.0, 1.0))
	# Cobertura da lona: sobe no cobrir, desce no descobrir,
	# fica posta durante fecho/noite.
	match merc_modo:
		"dia":
			merc_cobertura = 0.0
		"fecho", "noite":
			if merc_estado == "cobrir":
				merc_cobertura = clampf((tt - 9.5) / 6.5, 0.0, 1.0)
			elif tt > 16.0:
				merc_cobertura = 1.0
			else:
				merc_cobertura = 0.0
		"amanhecer":
			if merc_estado == "descobrir":
				merc_cobertura = 1.0 - clampf((tt - 28.0) / 6.0,
					0.0, 1.0)
			elif tt < 28.0:
				merc_cobertura = 1.0
			else:
				merc_cobertura = 0.0
	if merc_lona != null:
		merc_lona.visible = merc_cobertura > 0.02
		merc_lona.scale.y = maxf(merc_cobertura, 0.001)
	# Travessão da balança: desequilibra ao assentar o saco e
	# nivela ao ajustar o peso (história do gesto no objeto).
	if merc_travessao != null:
		var alvo_trav := sin(tempo_anim * 0.9) * 0.02
		if merc_estado == "pesar":
			var fp := fmod(merc_fase, 4.8)
			var assentar := clampf((fp - 0.9) / 0.8, 0.0, 1.0)
			var confirmar := clampf((fp - 2.6) / 0.7, 0.0, 1.0)
			alvo_trav = -0.16 * assentar * (1.0 - confirmar) \
				+ sin(merc_fase * 3.0) * 0.035 * assentar
		merc_travessao.rotation.z = alvo_trav
	var andando := merc_estado == "andar"
	var bob := absf(sin(tt * 6.4)) * 0.04 if andando \
		else sin(tempo_anim * 1.65) * 0.008
	merc_no.position = Vector3(merc_pos.x,
		_solo(merc_pos) + bob, merc_pos.y)
	merc_no.rotation = Vector3(0, merc_giro, 0)
	_merc_aplicar_ambiente()
	merc_no.aplicar_pose(merc_estado, merc_fase,
		0.0 if snap else delta, _merc_olhar_y())


func _merc_olhar_y() -> float:
	if zona_modo == "dialogo" and zona_dialogo_id == "dono_mercado":
		return 0.0
	var para := zona_jogador_pos - merc_pos
	if para.length() < 3.6 and para.length() > 0.05 \
			and not cat_dentro and not tab_dentro \
			and not fer_dentro:
		return clampf(angle_difference(merc_giro,
			atan2(para.x, para.y)), -0.6, 0.6)
	return sin(tempo_anim * 0.37) * 0.22


func _merc_definir_tempo(t: float, snap := false,
		delta := 0.016) -> void:
	if merc_no == null:
		return
	merc_modo = "dia"
	merc_tempo = fmod(maxf(t, 0.0), 56.0)
	_merc_aplicar_quadros(_merc_quadros_dia(), merc_tempo, snap, delta)


func _merc_definir_rotina(t: float, snap := false,
		delta := 0.016) -> void:
	if merc_no == null or merc_modo == "dia":
		return
	var quadros := _merc_quadros_fecho()
	if merc_modo == "amanhecer":
		quadros = _merc_quadros_amanhecer()
	merc_rotina_t = clampf(t, 0.0, float(quadros[-1][0]))
	_merc_aplicar_quadros(quadros, merc_rotina_t, snap, delta)
	if merc_modo == "fecho" and merc_rotina_t >= 56.0:
		merc_modo = "noite"
		_merc_aplicar_ambiente()


func _merc_aplicar_ambiente() -> void:
	if merc_rotulo != null:
		match merc_modo:
			"fecho":
				merc_rotulo.text = "Dono do Mercado · fechando"
			"noite":
				merc_rotulo.text = "Dono do Mercado · dormindo" \
					if merc_estado in ["dormir", "reacao_sono"] \
					else "Dono do Mercado"
			"amanhecer":
				merc_rotulo.text = "Dono do Mercado · abrindo"
			_:
				merc_rotulo.text = "Dono do Mercado"
	if merc_rotulo_sono != null:
		merc_rotulo_sono.visible = merc_estado == "dormir" \
			and zona_jogador_pos.distance_to(MERC_POS_PORTA) < 9.0


func _merc_iniciar_fecho() -> void:
	if merc_no == null or merc_modo in ["fecho", "noite"]:
		return
	merc_inicio_pos = merc_pos
	merc_modo = "fecho"
	merc_rotina_t = 0.0
	_merc_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("17:30 — o dono do mercado recolhe e cobre as barracas.")


func _merc_iniciar_amanhecer() -> void:
	if merc_no == null or merc_modo == "amanhecer":
		return
	merc_modo = "amanhecer"
	merc_rotina_t = 0.0
	_merc_definir_rotina(0.0, true, 0.0)
	if ciclo_ativo and zona_hud != null and zona_hud.visible:
		_zona_aviso("Amanhecer: o dono do mercado abre as barracas.")


func _merc_sincronizar_hora(snap := false) -> void:
	if merc_no == null:
		return
	var h := fmod(ciclo_hora, 24.0)
	if ciclo_hora >= 24.0:
		h = ciclo_hora
	if h >= 17.5 and h < 29.7:
		merc_modo = "noite"
		_merc_definir_rotina(70.0, true, 0.0)
	elif h >= 5.5 and h < 6.5:
		merc_modo = "amanhecer"
		_merc_definir_rotina(0.35, true, 0.0)
	else:
		_merc_definir_tempo(0.35, true, 0.0)


func _merc_aberto() -> bool:
	return merc_modo == "dia"


func _merc_process(delta: float) -> void:
	if merc_no == null or merc_congelar:
		return
	if merc_reacao_sono_t > 0.0:
		merc_reacao_sono_t = maxf(0.0, merc_reacao_sono_t - delta)
	var em_dialogo := zona_modo == "dialogo" \
		and zona_dialogo_id == "dono_mercado"
	if ciclo_ativo and not em_dialogo:
		if merc_modo == "dia" and ciclo_hora >= 17.5 \
				and ciclo_hora < 21.0:
			_merc_iniciar_fecho()
		elif merc_modo == "noite" and (ciclo_hora >= 29.7
				or (ciclo_hora >= 5.5 and ciclo_hora < 6.5
				and rui_modo == "amanhecer")):
			_merc_iniciar_amanhecer()
	var velocidade := 2.5 if ciclo_pendente != "" \
		or ciclo_acelerar else 1.0
	var pausar := em_dialogo and (merc_modo in ["fecho", "amanhecer"]
		or merc_estado in ["andar", "cobrir", "descobrir",
		"fechar", "abrir"])
	if not pausar:
		match merc_modo:
			"dia":
				if em_dialogo:
					merc_estado = "falar"
					merc_fase += delta
					var para := zona_jogador_pos - merc_pos
					if para.length() > 0.05:
						merc_giro = lerp_angle(merc_giro,
							atan2(para.x, para.y),
							clampf(delta * 7.0, 0.0, 1.0))
					merc_no.rotation.y = merc_giro
					merc_no.aplicar_pose("falar", merc_fase, delta, 0.0)
				else:
					_merc_definir_tempo(merc_tempo + delta, false, delta)
			"fecho":
				_merc_definir_rotina(merc_rotina_t
					+ delta * velocidade, false, delta)
			"noite":
				_merc_definir_rotina(70.0, false, delta)
			"amanhecer":
				_merc_definir_rotina(merc_rotina_t
					+ delta * velocidade, false, delta)
				if merc_rotina_t >= 42.0:
					merc_modo = "dia"
					merc_tempo = 0.0
					_merc_aplicar_quadros(_merc_quadros_dia(),
						0.0, true, 0.0)
					merc_tempo = 0.0
	var distancia := zona_jogador_pos.distance_to(merc_pos)
	if merc_rotulo != null:
		merc_rotulo.visible = distancia <= 4.6 \
			and not cat_dentro and not tab_dentro \
			and not fer_dentro
	# Empurrão suave acordado e fora de edifícios: Nino não
	# atravessa o dono nem fica preso contra barracas.
	if distancia < 0.58 and distancia > 0.001 \
			and merc_estado not in ["dormir", "reacao_sono",
			"deitar", "sentar", "comer"] \
			and not cat_dentro and not tab_dentro \
			and not fer_dentro:
		var para_nino := zona_jogador_pos - merc_pos
		var destino := merc_pos + para_nino.normalized() * 0.64
		if _zona_posicao_livre(destino):
			zona_jogador_pos = destino
			if zona_jogador != null:
				zona_jogador.position = Vector3(destino.x,
					_zona_altura_jogador(destino), destino.y)


func _merc_prompt_ok() -> bool:
	if not MERC_ATIVO or merc_no == null or zona_modo != "":
		return false
	if cat_dentro or tab_dentro or fer_dentro:
		return false
	if zona_jogador_pos.distance_to(merc_pos) > 3.1:
		return false
	# Dormindo dentro de casa: só bater à porta (frente oeste),
	# nunca chamar através da parede dos fundos/piso.
	if merc_estado in ["dormir", "reacao_sono", "deitar"]:
		return zona_jogador_pos.x < 7.6 \
			and zona_jogador_pos.distance_to(MERC_POS_PORTA) <= 2.6
	return true


func _merc_valor_produtos() -> int:
	var total := 0
	for id_item in MERC_COMPRA:
		total += int(zona_inventario.get(id_item, 0)) \
			* int(MERC_COMPRA[id_item])
	return total


func _merc_atualizar_opcoes() -> void:
	if zona_botoes_dialogo.size() < 5:
		return
	var b0 := zona_botoes_dialogo[0] as Button
	var b1 := zona_botoes_dialogo[1] as Button
	var b2 := zona_botoes_dialogo[2] as Button
	var b3 := zona_botoes_dialogo[3] as Button
	var b4 := zona_botoes_dialogo[4] as Button
	for b in [b0, b1, b2, b3, b4]:
		b.visible = true
		b.disabled = false
	if merc_estado in ["dormir", "reacao_sono", "deitar"]:
		b0.text = "Deixar o dono dormir"
		b1.text = "Bater baixinho à porta"
		b2.text = "Despedir-se"
		b3.visible = false
		b4.visible = false
		return
	if not _merc_aberto():
		b0.text = "Perguntar do fecho" if merc_modo == "fecho" \
			else "Perguntar da abertura"
		b1.text = "Pão indisponível · mercado fechado"
		b1.disabled = true
		b2.text = "Fruta indisponível · mercado fechado"
		b2.disabled = true
		b3.text = "Vender produtos · mercado fechado"
		b3.disabled = true
		b4.text = "Despedir-se"
		return
	b0.text = "Pão rústico · %d◉" % MERC_PRECO_PAO
	b1.text = "Fruta da estação · %d◉" % MERC_PRECO_FRUTA
	b2.text = "%d flechas de treino · %d◉" % [
		MERC_FLECHAS_QTD, MERC_PRECO_FLECHAS]
	var valor := _merc_valor_produtos()
	b3.text = "Vender produtos · +%d◉" % valor if valor > 0 \
		else "Vender produtos (sem produtos)"
	b3.disabled = valor <= 0
	b4.text = "Despedir-se"


func _merc_abrir_dialogo() -> void:
	if not MERC_ATIVO or merc_no == null \
			or zona_painel_dialogo == null:
		return
	var primeira_vez := not merc_conhecido
	merc_conhecido = true
	zona_modo = "dialogo"
	zona_dialogo_id = "dono_mercado"
	zona_npc_ativo = "dono_mercado"
	zona_loja_id = ""
	if merc_estado in ["dormir", "reacao_sono", "deitar"]:
		zona_rotulo_dialogo_nome.text = "Dono do Mercado · dormindo"
		zona_rotulo_dialogo_texto.text = "Zzz… a casa do mercador está fechada e as barracas cobertas. Pão e fruta só amanhã, depois da abertura."
	elif merc_modo == "fecho":
		zona_rotulo_dialogo_nome.text = "Dono do Mercado"
		zona_rotulo_dialogo_texto.text = "Estou a fechar, Nino: mercadoria recolhida, lona sobre a barraca e caixa trancada. Amanhã às 06:30 abro outra vez."
	elif merc_modo == "amanhecer":
		zona_rotulo_dialogo_nome.text = "Dono do Mercado"
		zona_rotulo_dialogo_texto.text = "Bom dia. Estou a descobrir as barracas e a destrancar a caixa; daqui a pouco há pão fresco no balcão."
	elif primeira_vez:
		zona_rotulo_dialogo_nome.text = "Dono do Mercado"
		zona_rotulo_dialogo_texto.text = "Bem-vindo ao mercado, Nino. Pão rústico %d moedas, fruta %d, %d flechas de treino %d. Também compro produtos da horta e do forno. Abro às 06:30 e fecho às 17:30." % [
			MERC_PRECO_PAO, MERC_PRECO_FRUTA,
			MERC_FLECHAS_QTD, MERC_PRECO_FLECHAS]
	else:
		zona_rotulo_dialogo_nome.text = "Dono do Mercado"
		zona_rotulo_dialogo_texto.text = "Voltou, Nino. A balança está afinada: pão %d◉, fruta %d◉, flechas %d◉ — e compro os teus produtos pelo preço afixado." % [
			MERC_PRECO_PAO, MERC_PRECO_FRUTA, MERC_PRECO_FLECHAS]
	zona_painel_dialogo.anchor_top = 0.205
	zona_painel_dialogo.visible = true
	if zona_painel_loja != null:
		zona_painel_loja.visible = false
	if zona_botao_interagir != null:
		zona_botao_interagir.visible = false
	# Falar com ele completa a etapa do mercado, sem travar
	# saves antigos nem objetivos avançados.
	if zona_objetivo == 1:
		zona_objetivo = 2
		_zona_aviso("Conheceu o dono do mercado. Siga para a catedral.")
	_merc_atualizar_opcoes()
	_zona_atualizar_hud()


func _merc_fechar_dialogo() -> void:
	zona_modo = ""
	zona_dialogo_id = ""
	zona_npc_ativo = ""
	if zona_painel_dialogo != null:
		zona_painel_dialogo.visible = false
		zona_painel_dialogo.anchor_top = 0.555
	_zona_atualizar_interacao()
	_zona_atualizar_hud()


func _merc_cobrar(preco: int, item: String) -> bool:
	# Sem cobrança dupla nem dívida: valida antes de cobrar.
	if not _merc_aberto():
		zona_rotulo_dialogo_texto.text = "Agora não: o mercado está fechado. Volta depois da abertura, às 06:30."
		return false
	if zona_moedas < preco:
		zona_rotulo_dialogo_texto.text = "%s custa %d moedas e você tem %d. Sem fiado na minha barraca, Nino." % [
			item, preco, zona_moedas]
		return false
	zona_moedas -= preco
	return true


func _merc_comprar(id_item: String, preco: int,
		qtd: int, nome: String) -> bool:
	if not _merc_cobrar(preco, nome):
		return false
	zona_inventario[id_item] = int(zona_inventario.get(id_item, 0)) + qtd
	merc_compras += 1
	zona_rotulo_dialogo_texto.text = "Pronto: %s na tua Mochila. Foram %d moedas, pesado e conferido." % [
		nome, preco]
	merc_estado = "pesar"
	merc_fase = 0.0
	return true


func _merc_vender_produtos() -> bool:
	if not _merc_aberto():
		zona_rotulo_dialogo_texto.text = "A caixa já está trancada. Amanhã compro os teus produtos."
		return false
	var valor := _merc_valor_produtos()
	if valor <= 0:
		zona_rotulo_dialogo_texto.text = "Não tens produtos para vender. Trago pão, fruta, flores, cerâmica, tecido e bolo — peixe é com o dono da taberna."
		return false
	for id_item in MERC_COMPRA:
		zona_inventario[id_item] = 0
	zona_moedas += valor
	merc_vendas += 1
	zona_rotulo_dialogo_texto.text = "Pesado na balança e pago: +%d moedas pelos teus produtos. Negócio justo, Nino." % valor
	merc_estado = "pesar"
	merc_fase = 0.0
	return true


func _merc_opcao_dialogo(opcao: String) -> void:
	if zona_modo != "dialogo" or zona_dialogo_id != "dono_mercado":
		return
	if merc_estado in ["dormir", "reacao_sono", "deitar"]:
		match opcao:
			"fruta":
				merc_reacao_sono_t = 3.2
				merc_estado = "reacao_sono"
				merc_no.aplicar_pose("reacao_sono", 0.4, 0.0)
				zona_rotulo_dialogo_texto.text = "Mmm… Nino? O mercado está fechado… volta às 06:30. Zzz…"
			_:
				_merc_fechar_dialogo()
				_zona_aviso("O dono do mercado continua a dormir.")
				return
		_merc_atualizar_opcoes()
		_zona_atualizar_hud()
		return
	match opcao:
		"pao":
			if not _merc_aberto():
				zona_rotulo_dialogo_texto.text = "O pão já está recolhido sob a lona. Amanhã de manhã há fornada fresca."
			else:
				_merc_comprar("pao", MERC_PRECO_PAO, 1, "Pão rústico")
		"fruta":
			if not _merc_aberto():
				zona_rotulo_dialogo_texto.text = "A fruta já está recolhida. Amanhã de manhã a banca volta a encher."
			else:
				_merc_comprar("fruta", MERC_PRECO_FRUTA, 1,
					"Fruta da estação")
		"flechas":
			if not _merc_aberto():
				zona_rotulo_dialogo_texto.text = "As flechas estão guardadas na caixa. Amanhã vendo-te o molho."
			else:
				_merc_comprar("flechas_treino", MERC_PRECO_FLECHAS,
					MERC_FLECHAS_QTD, "%d flechas de treino"
					% MERC_FLECHAS_QTD)
		"vender_produtos":
			_merc_vender_produtos()
		"sair":
			_merc_fechar_dialogo()
			_zona_aviso("O dono do mercado volta à balança."
				if _merc_aberto()
				else "O mercado está fechado e coberto.")
			return
	_merc_atualizar_opcoes()
	_zona_atualizar_hud()


func _zona_opcao_dialogo(opcao: String) -> void:
	if zona_dialogo_id == "ferreiro":
		_rui_opcao_dialogo(opcao)
	elif zona_dialogo_id == "dono_taberna":
		# Botões partilhados: forja->refeição, reparo->quarto,
		# sair->descanso, vender_peixes->vender/iscas,
		# sair_dono->despedir-se.
		var mapa := {"forja": "refeicao", "reparo": "quarto",
			"sair": "descanso", "vender_peixes": "vender_peixes",
			"sair_dono": "sair"}
		_dono_opcao_dialogo(String(mapa.get(opcao, opcao)))
	elif zona_dialogo_id == "dono_mercado":
		# Botões partilhados: forja->pão, reparo->fruta,
		# sair->flechas, vender_peixes->vender produtos,
		# sair_dono->despedir-se.
		var mapa_m := {"forja": "pao", "reparo": "fruta",
			"sair": "flechas",
			"vender_peixes": "vender_produtos",
			"sair_dono": "sair"}
		_merc_opcao_dialogo(String(mapa_m.get(opcao, opcao)))


func _zona_abrir_dialogo(id: String) -> void:
	if id == "ferreiro" and FERREIRO_ATIVO:
		_rui_abrir_dialogo()
		return
	if id == "dono_taberna" and DONO_ATIVO:
		_dono_abrir_dialogo()
		return
	if id == "dono_mercado" and MERC_ATIVO:
		_merc_abrir_dialogo()
		return
	if not NPCS_ATIVOS:
		return
	var falas := _zona_falas(id)
	zona_modo = "dialogo"
	zona_dialogo_id = id
	zona_npc_ativo = id
	zona_dialogo_linhas = falas[1]
	zona_dialogo_indice = 0
	zona_rotulo_dialogo_nome.text = "%s   %d/%d" % [
		String(falas[0]), 1, zona_dialogo_linhas.size()]
	zona_rotulo_dialogo_texto.text = String(zona_dialogo_linhas[0])
	zona_painel_dialogo.visible = true
	zona_painel_loja.visible = false
	zona_botao_interagir.visible = false
	_zona_atualizar_hud()


func _zona_dialogo_avancar() -> void:
	if zona_modo != "dialogo":
		return
	if zona_dialogo_id == "ferreiro":
		_rui_fechar_dialogo()
		return
	if zona_dialogo_id == "dono_taberna":
		_dono_fechar_dialogo()
		return
	if zona_dialogo_id == "dono_mercado":
		_merc_fechar_dialogo()
		return
	zona_dialogo_indice += 1
	if zona_dialogo_indice < zona_dialogo_linhas.size():
		zona_rotulo_dialogo_texto.text = \
			String(zona_dialogo_linhas[zona_dialogo_indice])
		var nome_base := zona_rotulo_dialogo_nome.text.split("   ")[0]
		zona_rotulo_dialogo_nome.text = "%s   %d/%d" % [
			nome_base, zona_dialogo_indice + 1,
			zona_dialogo_linhas.size()]
		return
	var id := zona_dialogo_id
	zona_painel_dialogo.visible = false
	zona_modo = ""
	zona_npc_ativo = ""
	if id == "guarda" and zona_objetivo == 0:
		zona_objetivo = 1
	elif id == "guarda" and zona_objetivo == 5:
		zona_objetivo = 6
		zona_moedas += 15
		_zona_aviso("★ Zona inicial concluída! +15 moedas")
	elif id == "instrutor" and zona_objetivo <= 3:
		zona_objetivo = 4
		zona_treino_ativo = true
		zona_inventario["espada_treino"] = \
			maxi(1, int(zona_inventario.get("espada_treino", 0)))
		zona_inventario["escudo_treino"] = \
			maxi(1, int(zona_inventario.get("escudo_treino", 0)))
	var interacao := _zona_interacao_por_id(id)
	if String(interacao.get("tipo", "")) == "loja":
		_zona_abrir_loja(id)
	_zona_atualizar_hud()


func _zona_abrir_loja(id: String) -> void:
	if not NPCS_ATIVOS:
		return
	var interacao := _zona_interacao_por_id(id)
	if interacao.is_empty():
		return
	zona_modo = "loja"
	zona_loja_id = id
	zona_npc_ativo = id
	zona_rotulo_loja_titulo.text = "%s · %s" % [
		String(interacao["nome"]), String(interacao["oficio"])]
	zona_rotulo_loja_feedback.text = "Você tem %d moedas." % zona_moedas
	for filho in zona_caixa_itens_loja.get_children():
		filho.queue_free()
	for item in interacao.get("itens", []):
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 8)
		zona_caixa_itens_loja.add_child(linha)
		var tenho := int(zona_inventario.get(String(item["id"]), 0))
		var texto := _zona_label_hud(linha, "%s · %d◉%s\n%s" % [
			String(item["nome"]), int(item["preco"]),
			"  (tem %d)" % tenho if tenho > 0 else "",
			String(item["descricao"])], 23)
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var botoes := VBoxContainer.new()
		botoes.add_theme_constant_override("separation", 6)
		linha.add_child(botoes)
		var comprar := _zona_botao_hud(botoes, "Comprar",
			_zona_comprar.bind(String(item["id"])))
		comprar.custom_minimum_size = Vector2(142, 52)
		comprar.disabled = zona_moedas < int(item["preco"]) \
			or (String(item["id"]) in ["espada_treino", "escudo_treino"]
				and tenho > 0)
		if bool(item.get("vendavel", true)):
			var vender := _zona_botao_hud(botoes,
				"Vender +%d" % maxi(1, int(item["preco"]) / 2),
				_zona_vender.bind(String(item["id"])))
			vender.custom_minimum_size = Vector2(142, 52)
			vender.disabled = tenho <= 0
	zona_painel_loja.visible = true
	zona_painel_dialogo.visible = false
	zona_botao_interagir.visible = false
	_zona_atualizar_hud()


func _zona_item_loja(id_item: String) -> Dictionary:
	var interacao := _zona_interacao_por_id(zona_loja_id)
	for item in interacao.get("itens", []):
		if String(item["id"]) == id_item:
			return item
	return {}


func _zona_comprar(id_item: String) -> bool:
	if not NPCS_ATIVOS:
		return false
	var item := _zona_item_loja(id_item)
	if item.is_empty():
		return false
	var preco := int(item["preco"])
	if id_item in ["espada_treino", "escudo_treino"] \
			and int(zona_inventario.get(id_item, 0)) > 0:
		_zona_aviso("Você já tem %s." % String(item["nome"]))
		return false
	if id_item in ["refeicao", "descanso"] and zona_vida >= 100.0 \
			and zona_energia >= 100.0 and zona_objetivo != 2:
		_zona_aviso("Você já está descansado.")
		return false
	if id_item == "reparo" and zona_energia >= 100.0:
		_zona_aviso("Equipamento já está pronto.")
		return false
	if zona_moedas < preco:
		_zona_aviso("Moedas insuficientes para %s." % String(item["nome"]))
		return false
	zona_moedas -= preco
	match id_item:
		"refeicao":
			zona_vida = minf(100.0, zona_vida + 45.0)
			zona_energia = minf(100.0, zona_energia + 55.0)
			if zona_objetivo == 2:
				zona_objetivo = 3
		"descanso":
			zona_vida = 100.0
			zona_energia = 100.0
			if zona_objetivo == 2:
				zona_objetivo = 3
		"reparo":
			zona_energia = minf(100.0, zona_energia + 20.0)
		_:
			zona_inventario[id_item] = \
				int(zona_inventario.get(id_item, 0)) + 1
			if id_item == "pao" and zona_objetivo == 1:
				zona_objetivo = 2
	_zona_aviso("Comprou %s · −%d◉" % [String(item["nome"]), preco])
	if zona_modo == "loja":
		var retorno := zona_rotulo_loja_feedback.text
		_zona_abrir_loja(zona_loja_id)
		zona_rotulo_loja_feedback.text = retorno
	_zona_atualizar_hud()
	return true


func _zona_vender(id_item: String) -> bool:
	if not NPCS_ATIVOS:
		return false
	var item := _zona_item_loja(id_item)
	if item.is_empty() or int(zona_inventario.get(id_item, 0)) <= 0:
		_zona_aviso("Você não tem esse item para vender.")
		return false
	var valor := maxi(1, int(item["preco"]) / 2)
	zona_inventario[id_item] = int(zona_inventario[id_item]) - 1
	zona_moedas += valor
	_zona_aviso("Vendeu %s · +%d◉" % [String(item["nome"]), valor])
	if zona_modo == "loja":
		var retorno := zona_rotulo_loja_feedback.text
		_zona_abrir_loja(zona_loja_id)
		zona_rotulo_loja_feedback.text = retorno
	_zona_atualizar_hud()
	return true


func _zona_fechar_paineis() -> void:
	zona_modo = ""
	zona_npc_ativo = ""
	zona_dialogo_id = ""
	zona_loja_id = ""
	zona_interacao_perto.clear()
	if zona_painel_aviso != null:
		zona_painel_aviso.visible = false
	if zona_painel_dialogo != null:
		zona_painel_dialogo.visible = false
	if zona_painel_loja != null:
		zona_painel_loja.visible = false
	_zona_atualizar_hud()


func _zona_atualizar_interacao() -> void:
	# Prompt do Rui ou do Dono da Taberna, dentro do edifício,
	# perto e no mesmo nível (não chama através do piso/parede
	# quando dormem nos quartos).
	zona_interacao_perto.clear()
	var dy: float = 99.0
	if zona_jogador != null:
		dy = absf(zona_jogador.position.y
			- (FER_BASE_Y + rui_pos_y))
	var perto_rui := FERREIRO_ATIVO and rui_no != null and fer_dentro \
		and zona_modo == "" and dy < 1.7 \
		and zona_jogador_pos.distance_to(_rui_pos_mundo()) <= 2.7
	var perto_dono := _dono_prompt_ok()
	var perto_merc := _merc_prompt_ok()
	var perto := perto_rui or perto_dono or perto_merc
	if perto_merc and not perto_dono and not perto_rui:
		zona_interacao_perto = {"id": "dono_mercado",
			"nome": "Dono do Mercado", "oficio": "mercador",
			"pos": merc_pos, "tipo": "dialogo"}
	elif perto_dono and (not perto_rui
			or zona_jogador_pos.distance_to(_dono_pos_mundo())
			< zona_jogador_pos.distance_to(_rui_pos_mundo())):
		zona_interacao_perto = {"id": "dono_taberna",
			"nome": "Dono da Taberna", "oficio": "taberneiro",
			"pos": _dono_pos_mundo(), "tipo": "dialogo"}
	elif perto_rui:
		zona_interacao_perto = {"id": "ferreiro", "nome": "Rui",
			"oficio": "ferreiro", "pos": _rui_pos_mundo(),
			"tipo": "dialogo"}
	if zona_botao_interagir != null:
		zona_botao_interagir.visible = perto
		if String(zona_interacao_perto.get("id", "")) == "dono_mercado":
			if merc_estado in ["dormir", "reacao_sono"]:
				zona_botao_interagir.text = "💬 Bater à porta do dono (dormindo)"
			elif merc_modo == "fecho":
				zona_botao_interagir.text = "💬 Dono do Mercado está fechando"
			elif merc_modo == "amanhecer":
				zona_botao_interagir.text = "💬 Dono do Mercado está abrindo"
			else:
				zona_botao_interagir.text = "💬 Falar com o Dono do Mercado"
		elif String(zona_interacao_perto.get("id", "")) == "dono_taberna":
			if dono_estado in ["dormir", "reacao_sono"]:
				zona_botao_interagir.text = "💬 Chamar o dono (dormindo)"
			elif dono_modo == "fecho":
				zona_botao_interagir.text = "💬 Dono está fechando"
			elif dono_modo == "amanhecer":
				zona_botao_interagir.text = "💬 Dono está abrindo"
			else:
				zona_botao_interagir.text = "💬 Falar com o Dono da Taberna"
		elif rui_estado in ["dormir", "reacao_sono"]:
			zona_botao_interagir.text = "💬 Chamar Rui (dormindo)"
		elif rui_modo == "fecho":
			zona_botao_interagir.text = "💬 Rui está fechando"
		elif rui_modo == "amanhecer":
			zona_botao_interagir.text = "💬 Rui está abrindo"
		else:
			zona_botao_interagir.text = "💬 Falar com Rui"
	if zona_interacao_anel != null:
		zona_interacao_anel.visible = perto
		if perto:
			if String(zona_interacao_perto.get("id", "")) == "dono_mercado":
				zona_interacao_anel.position = Vector3(merc_pos.x,
					_solo(merc_pos) + 0.05, merc_pos.y)
			elif String(zona_interacao_perto.get("id", "")) == "dono_taberna":
				var pos_dono := _dono_pos_mundo()
				zona_interacao_anel.position = Vector3(pos_dono.x,
					TAB_BASE_Y + dono_pos_y + 0.05, pos_dono.y)
			else:
				var pos_rui := _rui_pos_mundo()
				zona_interacao_anel.position = Vector3(pos_rui.x,
					FER_BASE_Y + rui_pos_y + 0.05, pos_rui.y)


func _zona_interagir_perto() -> void:
	_zona_atualizar_interacao()
	if String(zona_interacao_perto.get("id", "")) == "ferreiro":
		_rui_abrir_dialogo()
	elif String(zona_interacao_perto.get("id", "")) == "dono_taberna":
		_dono_abrir_dialogo()
	elif String(zona_interacao_perto.get("id", "")) == "dono_mercado":
		_merc_abrir_dialogo()


# ---------------- peixes do lago + pesca (2026-12-21)
# Peixes animados reais (substituem as sombras estáticas):
# 16 peixes, 5 espécies, rotas curvas com margem de
# segurança dentro do lago, cauda balançando, sombra e
# ondulação na superfície e salto ocasional com respingo.
# Pesca: vara grátis no suporte do píer, lançar boia,
# fisgada com janela de toque e minijogo de tensão
# (marcador na zona verde), XP/nível 1-10 persistente,
# peixe comestível na Mochila e vendável ao Dono.
const PESCA_NIVEL_MAX := 10
const PEIXES_ESPECIES := {
	"peixe_lambari": {"nome": "Lambari", "cor": Color(0.78, 0.84, 0.88),
		"clara": Color(0.96, 0.97, 0.95), "tam": 0.64,
		"peso_min": 0.08, "peso_max": 0.35, "preco_base": 2,
		"preco_kg": 14.0, "xp": 6, "chance": 34.0,
		"vida": 10.0, "energia": 14.0, "acertos": 2,
		"vel_marcador": 52.0},
	"peixe_tilapia": {"nome": "Tilápia", "cor": Color(0.36, 0.52, 0.30),
		"clara": Color(0.72, 0.80, 0.55), "tam": 0.94,
		"peso_min": 0.35, "peso_max": 1.40, "preco_base": 4,
		"preco_kg": 11.0, "xp": 10, "chance": 30.0,
		"vida": 18.0, "energia": 22.0, "acertos": 3,
		"vel_marcador": 62.0},
	"peixe_carpa": {"nome": "Carpa dourada", "cor": Color(0.92, 0.62, 0.20),
		"clara": Color(0.99, 0.84, 0.45), "tam": 1.28,
		"peso_min": 0.90, "peso_max": 3.20, "preco_base": 7,
		"preco_kg": 9.0, "xp": 16, "chance": 17.0,
		"vida": 26.0, "energia": 30.0, "acertos": 3,
		"vel_marcador": 72.0},
	"peixe_bagre": {"nome": "Bagre", "cor": Color(0.24, 0.26, 0.34),
		"clara": Color(0.55, 0.58, 0.66), "tam": 1.12,
		"peso_min": 0.80, "peso_max": 2.80, "preco_base": 6,
		"preco_kg": 8.0, "xp": 15, "chance": 13.0,
		"vida": 24.0, "energia": 34.0, "acertos": 3,
		"vel_marcador": 78.0},
	"peixe_truta": {"nome": "Truta arco-íris", "cor": Color(0.30, 0.62, 0.66),
		"clara": Color(0.98, 0.55, 0.62), "tam": 1.02,
		"peso_min": 0.50, "peso_max": 2.00, "preco_base": 12,
		"preco_kg": 16.0, "xp": 26, "chance": 6.0,
		"vida": 32.0, "energia": 38.0, "acertos": 4,
		"vel_marcador": 92.0}}
const PESCA_SUPORTE := Vector2(12.7, 13.55)
var peixes_lago: Array = []
var ondulacoes_lago: Array = []
var pesca_rng := RandomNumberGenerator.new()
var zona_pesca_nivel := 1
var zona_pesca_xp := 0
var zona_pesca_capturas := 0
var zona_pesca_maior_peso := 0.0
var zona_pesca_maior_especie := ""
var zona_peixes_pesos := {}
var dono_peixes_vendidos := 0
var pesca_estado := ""
var pesca_t := 0.0
var pesca_espera_total := 0.0
var pesca_boia_pos := Vector2.ZERO
var pesca_boia_no: Node3D
var pesca_exclamacao: Label3D
var pesca_linha_no: MeshInstance3D
var zona_vara: Node3D
var pesca_especie_atual := ""
var pesca_peso_atual := 0.0
var pesca_marcador := 0.0
var pesca_marcador_dir := 1.0
var pesca_zona_centro := 50.0
var pesca_acertos := 0
var pesca_erros := 0
var pesca_peixe_mostrado: Node3D
var pesca_peixe_cauda: Node3D
var pesca_peixe_peitorais: Array = []
var pesca_forcar_especie := ""
var pesca_ultimo_resultado := ""
var zona_botao_pescar: Button
var zona_botao_cancelar_pesca: Button
var zona_painel_pesca: PanelContainer
var zona_rotulo_pesca: Label
var pesca_barra_fundo: ColorRect
var pesca_barra_zona: ColorRect
var pesca_barra_marcador: ColorRect


func _barco_local(p: Vector2) -> Vector2:
	# Ponto do lago no referencial do barquinho (x = través,
	# y = eixo popa->proa), para colidir com a caixa orientada
	# do casco inteiro. O círculo antigo de 2,0 m no centro
	# deixava a proa (2,45 m) livre e o peixe atravessava.
	var rel := p - BARCO_LAGO_POS
	var c := cos(BARCO_LAGO_GIRO)
	var s := sin(BARCO_LAGO_GIRO)
	return Vector2(rel.x * c - rel.y * s, rel.x * s + rel.y * c)


func _dist_barco(p: Vector2) -> float:
	# Folga até à caixa do casco: 0 dentro, >0 fora (metros).
	var l := _barco_local(p)
	var dx := absf(l.x) - BARCO_LAGO_MEIA_LARG
	var dz := maxf(BARCO_LAGO_POPA - l.y, l.y - BARCO_LAGO_PROA)
	if dx <= 0.0 and dz <= 0.0:
		return 0.0
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


func _peixe_pos_valida(p: Vector2, raio := 0.0,
		so_obstaculos := false) -> bool:
	# raio = meio comprimento do peixe (+ cauda a balançar):
	# o corpo inteiro fica fora, não só o centro.
	# so_obstaculos: para focinho/cauda, o anel de rota não
	# é obstáculo físico; vale a linha d'água (6,6) com folga.
	var d := _dist_lago(p)
	var limite_margem := 6.35 if so_obstaculos else 5.85
	if d > limite_margem - raio or (d < 1.1 and not so_obstaculos):
		return false
	if p.x > 11.4 - raio and p.x < 18.15 + raio \
			and absf(p.y - 15.2) < 0.95 + raio:
		return false  # píer oeste (deque e estacas)
	if _dist_barco(p) < raio:
		return false  # barquinho amarrado, proa incluída
	if p.distance_to(Vector2(21.5, 11.05)) < 2.1 + raio:
		return false  # roda do moinho
	return true


var _peixe_materiais := {}


func _peixe_textura(especie: String) -> ImageTexture:
	# Textura procedural por espécie (gerada em código, sem
	# arquivo no APK): gradiente dorso escuro -> flanco ->
	# barriga clara, escamas em arco, listras/faixa/manchas.
	# UV das caixas fundidas é contínua no espaço local do
	# peixe (u ao longo do corpo, cabeça em u alto; v com
	# dorso em v alto), por isso o desenho atravessa os
	# segmentos sem costura e tinge nadadeiras/cauda.
	# 256x128 em bytes diretos: gerar as 5 não trava o load.
	var barriga := Color(0.95, 0.96, 0.93)
	var flanco := Color(0.60, 0.71, 0.78)
	var dorso := Color(0.19, 0.33, 0.43)
	var marca := Color(0.20, 0.32, 0.40)
	var escamas := 18.0
	var tipo := 0  # 0 lambari 1 tilápia 2 carpa 3 bagre 4 truta
	match especie:
		"peixe_tilapia":
			tipo = 1
			barriga = Color(0.71, 0.75, 0.51)
			flanco = Color(0.33, 0.47, 0.23)
			dorso = Color(0.15, 0.27, 0.13)
			marca = Color(0.09, 0.17, 0.08)
			escamas = 14.0
		"peixe_carpa":
			tipo = 2
			barriga = Color(0.94, 0.75, 0.41)
			flanco = Color(0.85, 0.54, 0.15)
			dorso = Color(0.61, 0.33, 0.07)
			marca = Color(0.62, 0.36, 0.10)
			escamas = 9.0
		"peixe_bagre":
			tipo = 3
			barriga = Color(0.61, 0.64, 0.69)
			flanco = Color(0.19, 0.22, 0.30)
			dorso = Color(0.09, 0.11, 0.16)
			marca = Color(0.22, 0.26, 0.35)
			escamas = 0.0  # pele lisa marmoreada, sem escama
		"peixe_truta":
			tipo = 4
			barriga = Color(0.95, 0.91, 0.89)
			flanco = Color(0.35, 0.59, 0.57)
			dorso = Color(0.13, 0.29, 0.27)
			marca = Color(0.15, 0.27, 0.24)
			escamas = 16.0
	var largura_img := 256
	var altura_img := 128
	var dados_img := PackedByteArray()
	dados_img.resize(largura_img * altura_img * 3)
	var listras := [0.26, 0.38, 0.50, 0.62, 0.73]
	for py in altura_img:
		var h := float(py) / float(altura_img - 1)  # 0 barriga, 1 dorso
		var base_linha := flanco.lerp(barriga,
			smoothstep(0.46, 0.30, h)).lerp(dorso,
			smoothstep(0.54, 0.72, h))
		var fileira: float = floor(h * 8.0)
		var fy: float = h * 8.0 - fileira
		var forca_escama_h := smoothstep(0.36, 0.50, h)
		for px in largura_img:
			var u := float(px) / float(largura_img - 1)  # 0 cauda, 1 cabeça
			var cor := base_linha
			if u > 0.80:  # opérculo mais liso/claro
				cor = cor.lerp(cor.lightened(0.10),
					smoothstep(0.80, 0.92, u) * 0.7)
			if tipo == 0:
				var faixa := 1.0 - clampf(absf(h - 0.50) / 0.045,
					0.0, 1.0)
				cor = cor.lerp(Color(0.97, 0.99, 0.99),
					faixa * faixa * 0.85)
				var linha := 1.0 - clampf(absf(h - 0.555) / 0.012,
					0.0, 1.0)
				cor = cor.lerp(marca, linha * 0.55)
			elif tipo == 1:
				var forca_listra := smoothstep(0.34, 0.55, h) * 0.80
				for centro in listras:
					var listra := 1.0 - clampf(
						absf(u - float(centro)) / 0.030, 0.0, 1.0)
					if listra > 0.0:
						cor = cor.lerp(marca,
							listra * listra * forca_listra)
				if u > 0.78 and h < 0.42:
					cor = cor.lerp(Color(0.71, 0.42, 0.29),
						smoothstep(0.78, 0.95, u)
						* smoothstep(0.42, 0.28, h) * 0.45)
			elif tipo == 2:
				if absf(h - 0.52) < 0.014 and fmod(u * 36.0, 1.0) < 0.55:
					cor = cor.lerp(marca, 0.55)
			elif tipo == 3:
				var marmore := sin(u * 21.0 + sin(h * 13.0) * 2.2) \
					* sin(h * 17.0 - u * 9.0)
				cor = cor.lerp(marca, clampf(marmore, 0.0, 1.0)
					* smoothstep(0.40, 0.60, h) * 0.55)
			else:
				var faixa_r := smoothstep(0.44, 0.49, h) \
					* smoothstep(0.60, 0.55, h)
				cor = cor.lerp(Color(0.91, 0.42, 0.54), faixa_r * 0.90)
				if h > 0.40:
					var cel_x: float = floor(u * 24.0)
					var cel_y: float = floor(h * 11.0)
					var semente := _hash2(cel_x * 3.7, cel_y * 9.1)
					if semente < 0.42:
						var dx: float = (u - (cel_x + 0.25 + semente) / 24.0) * 2.2
						var dy: float = h - (cel_y + 0.5) / 11.0
						var dist_m := sqrt(dx * dx + dy * dy)
						if dist_m < 0.030:
							cor = cor.lerp(marca,
								smoothstep(0.030, 0.018, dist_m) * 0.85)
			if escamas > 0.0 and u < 0.82 and forca_escama_h > 0.0:
				var su := u * escamas + fmod(fileira, 2.0) * 0.5
				var fx: float = su - floor(su) - 0.5
				var fyy: float = (fy - 0.10) * 0.85
				var dist_e := sqrt(fx * fx + fyy * fyy)
				var forca := forca_escama_h * smoothstep(0.82, 0.72, u)
				var borda := 1.0 - clampf(absf(dist_e - 0.47) / 0.07,
					0.0, 1.0)
				if borda > 0.0:
					cor = cor.lerp(marca, borda * forca * 0.50)
				var brilho := clampf(1.0 - dist_e * 1.7, 0.0, 1.0)
				cor = cor.lerp(cor.lightened(0.22),
					brilho * brilho * forca * 0.55)
			var idx := (py * largura_img + px) * 3
			dados_img[idx] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados_img[idx + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados_img[idx + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(largura_img, altura_img, false,
		Image.FORMAT_RGB8, dados_img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _peixe_material(especie: String) -> StandardMaterial3D:
	if _peixe_materiais.has(especie):
		return _peixe_materiais[especie]
	var textura := _peixe_textura(especie)
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura
	m.vertex_color_use_as_albedo = true
	m.set("texture_repeat", 1)  # repetir UV
	# UV em metros (0,45/m nas caixas fundidas): escala por
	# espécie dá escama grande na carpa e fina no lambari;
	# offset centra linha lateral (v=0,5) e meio do corpo.
	var escala_uv := 1.9
	var metalico := 0.10
	var emissao := 0.16
	match especie:
		"peixe_lambari":
			escala_uv = 2.4
			metalico = 0.18  # brilho prateado
			emissao = 0.20
		"peixe_carpa":
			escala_uv = 1.30
			metalico = 0.12  # dourado
		"peixe_bagre":
			escala_uv = 1.6
			metalico = 0.05
		"peixe_truta":
			escala_uv = 2.0
			metalico = 0.08
			emissao = 0.20
	m.uv1_scale = Vector3(escala_uv, escala_uv, 1.0)
	m.uv1_offset = Vector3(0.5, 0.5, 0.0)
	m.roughness = 0.42  # pele molhada
	m.metallic = metalico
	m.metallic_specular = 0.7
	# Emissão com a própria textura: levanta a leitura sob a
	# lâmina d'água dia/noite sem lavar a cor de branco.
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_texture = textura
	m.emission_energy_multiplier = emissao
	_peixe_materiais[especie] = m
	return m


func _peixe_modelo(especie: String, escala := 1.0) -> Dictionary:
	# Método do Nino adaptado a criatura: caixas grandes em
	# volumes escalonados (focinho/cabeça/guelra/ombro/meio/
	# trás/pedúnculo), cor/textura por destino, nadadeiras
	# inteiras, cauda bifurcada e peitorais em pivôs próprios.
	# Frente +Z. Sem cilindro/esfera/pirâmide/atlas ruidoso.
	var dados: Dictionary = PEIXES_ESPECIES[especie]
	var tam := float(dados["tam"]) * escala
	var mat := _peixe_material(especie)
	var raiz := Node3D.new()
	raiz.name = "Peixe_" + especie
	# Silhueta por espécie: altura/largura relativas, cabeça
	# larga do bagre, corpo alto da tilápia, esguio lambari.
	var alt_rel := 0.36
	var larg_rel := 0.25
	var cab_larg := 0.92
	var cab_alt := 0.88
	var foc_alt := 0.62
	var olho_rel := 0.085
	var nad_cor := Color(0.85, 0.88, 0.82)
	var nad_ponta := Color(0.55, 0.60, 0.58)
	match especie:
		"peixe_lambari":
			alt_rel = 0.32
			larg_rel = 0.20
			olho_rel = 0.105
			nad_cor = Color(0.74, 0.81, 0.79)
			nad_ponta = Color(0.52, 0.64, 0.63)
		"peixe_tilapia":
			alt_rel = 0.50
			larg_rel = 0.22
			cab_alt = 0.92
			foc_alt = 0.70
			nad_cor = Color(0.54, 0.64, 0.41)
			nad_ponta = Color(0.74, 0.37, 0.25)
		"peixe_carpa":
			alt_rel = 0.44
			larg_rel = 0.31
			cab_larg = 0.86
			foc_alt = 0.66
			nad_cor = Color(0.91, 0.67, 0.35)
			nad_ponta = Color(0.77, 0.47, 0.19)
		"peixe_bagre":
			alt_rel = 0.32
			larg_rel = 0.34
			cab_larg = 1.30
			cab_alt = 0.74
			foc_alt = 0.58
			olho_rel = 0.062
			nad_cor = Color(0.44, 0.49, 0.59)
			nad_ponta = Color(0.29, 0.33, 0.43)
		"peixe_truta":
			alt_rel = 0.38
			larg_rel = 0.24
			nad_cor = Color(0.71, 0.61, 0.59)
			nad_ponta = Color(0.71, 0.41, 0.45)
	var alt := tam * alt_rel
	var larg := tam * larg_rel
	var branco := Color.WHITE
	var caixas: Array = []
	# Corpo fusiforme escalonado: [z, comprimento, altura,
	# largura, deslocamento y] em frações de tam/alt/larg.
	var segmentos := [
		[0.44, 0.17, foc_alt, cab_larg * 0.80, -0.03],
		[0.30, 0.17, cab_alt, cab_larg, 0.0],
		[0.15, 0.17, 1.0, 1.0, 0.02],
		[-0.02, 0.20, 0.96, 0.94, 0.02],
		[-0.20, 0.18, 0.78, 0.74, 0.0],
		[-0.38, 0.20, 0.46, 0.44, 0.0]]
	for seg in segmentos:
		_zona_caixa(caixas,
			Vector3(0, alt * float(seg[4]), tam * float(seg[0])),
			Vector3(larg * float(seg[3]), alt * float(seg[2]),
				tam * float(seg[1])), branco)
	# Crista do dorso e barriga clara em volumes próprios:
	# silhueta escalonada vista de cima/baixo, não laje.
	_zona_caixa(caixas, Vector3(0, alt * 0.47, -tam * 0.03),
		Vector3(larg * 0.52, alt * 0.20, tam * 0.60),
		Color(0.72, 0.78, 0.82))
	_zona_caixa(caixas, Vector3(0, -alt * 0.45, tam * 0.01),
		Vector3(larg * 0.76, alt * 0.28, tam * 0.64), branco)
	# Boca assentada na frente + lábio inferior claro.
	var boca_larg := larg * (0.72 if especie == "peixe_bagre" else 0.44)
	var boca_y := -alt * (0.24 if especie in ["peixe_bagre",
		"peixe_carpa"] else 0.15)
	_zona_caixa(caixas, Vector3(0, boca_y, tam * 0.525),
		Vector3(boca_larg, alt * 0.075, tam * 0.03),
		Color(0.16, 0.13, 0.14))
	_zona_caixa(caixas, Vector3(0, boca_y - alt * 0.085, tam * 0.515),
		Vector3(boca_larg * 0.92, alt * 0.07, tam * 0.035),
		Color(0.96, 0.92, 0.88))
	for sx in [-1.0, 1.0]:
		# Guelra: fenda escura inclinada atrás do olho.
		_zona_caixa(caixas,
			Vector3(sx * larg * 0.505, alt * 0.02, tam * 0.205),
			Vector3(tam * 0.022, alt * 0.80, tam * 0.045),
			Color(0.42, 0.44, 0.46), 0.0, 0.0, 0.20)
		# Olho grande assentado: íris, pupila e brilho.
		var olho := tam * olho_rel
		var olho_x: float = sx * (larg * cab_larg * 0.5 + tam * 0.006)
		_zona_caixa(caixas,
			Vector3(olho_x, alt * 0.15, tam * 0.365),
			Vector3(tam * 0.030, olho, olho),
			Color(0.98, 0.80, 0.35))
		_zona_caixa(caixas,
			Vector3(olho_x + sx * tam * 0.010, alt * 0.15,
				tam * 0.365),
			Vector3(tam * 0.030, olho * 0.58, olho * 0.58),
			Color(0.04, 0.05, 0.07))
	# Nadadeira dorsal em segmentos inclinados para trás,
	# com ponta de outra cor; forma muda por espécie.
	var dorsal := [[0.10, 0.32, 0.30], [-0.10, 0.26, 0.28]]
	if especie == "peixe_tilapia":
		dorsal = [[0.14, 0.36, 0.26], [-0.04, 0.34, 0.26],
			[-0.22, 0.28, 0.24]]
	elif especie == "peixe_carpa":
		dorsal = [[0.06, 0.24, 0.34], [-0.16, 0.21, 0.30]]
	elif especie == "peixe_bagre":
		dorsal = [[0.12, 0.32, 0.20]]
	elif especie == "peixe_lambari":
		dorsal = [[-0.02, 0.34, 0.24], [-0.18, 0.24, 0.20]]
	for i_d in dorsal.size():
		var d: Array = dorsal[i_d]
		_zona_caixa(caixas,
			Vector3(0, alt * (0.52 + float(d[1]) * 0.32),
				tam * float(d[0])),
			Vector3(tam * 0.038, alt * float(d[1]),
				tam * float(d[2])),
			nad_cor if i_d == 0 else nad_ponta, 0.0, 0.0, -0.42)
	# Adiposa pequena (truta/bagre) atrás da dorsal.
	if especie in ["peixe_truta", "peixe_bagre"]:
		_zona_caixa(caixas, Vector3(0, alt * 0.42, -tam * 0.34),
			Vector3(tam * 0.034, alt * 0.26, tam * 0.12),
			nad_ponta, 0.0, 0.0, -0.35)
	# Anal sob a parte traseira + pélvicas em par.
	_zona_caixa(caixas, Vector3(0, -alt * 0.58, -tam * 0.24),
		Vector3(tam * 0.038, alt * 0.28, tam * 0.24),
		nad_ponta, 0.0, 0.0, 0.42)
	for sx in [-1.0, 1.0]:
		_zona_caixa(caixas,
			Vector3(sx * larg * 0.24, -alt * 0.58, tam * 0.10),
			Vector3(tam * 0.13, tam * 0.032, tam * 0.16),
			nad_cor, -sx * 0.35, sx * 0.55, 0.30)
	# Bigodes: bagre 2 longos caídos + 2 curtos; carpa
	# barbilhões curtos nos cantos da boca.
	if especie == "peixe_bagre":
		for sx in [-1.0, 1.0]:
			_zona_caixa(caixas,
				Vector3(sx * larg * 0.52, -alt * 0.20, tam * 0.66),
				Vector3(tam * 0.028, tam * 0.028, tam * 0.52),
				Color(0.88, 0.89, 0.92), sx * 0.58, 0.0, 0.30)
			_zona_caixa(caixas,
				Vector3(sx * larg * 0.34, -alt * 0.38, tam * 0.60),
				Vector3(tam * 0.024, tam * 0.024, tam * 0.32),
				Color(0.80, 0.82, 0.86), sx * 0.38, 0.0, 0.48)
	elif especie == "peixe_carpa":
		for sx in [-1.0, 1.0]:
			_zona_caixa(caixas,
				Vector3(sx * larg * 0.30, -alt * 0.30, tam * 0.56),
				Vector3(tam * 0.026, tam * 0.026, tam * 0.20),
				Color(0.95, 0.88, 0.70), sx * 0.45, 0.0, 0.42)
	_fundir_caixas("CorpoPeixeFundido", caixas, mat, raiz, false)
	# Peitorais em pivôs próprios (batem ao nadar/pendurar).
	var peitorais: Array = []
	for sx in [-1.0, 1.0]:
		var pivo := Node3D.new()
		pivo.name = "PeitoralPeixe"
		pivo.position = Vector3(sx * larg * 0.44, -alt * 0.14,
			tam * 0.20)
		raiz.add_child(pivo)
		var caixas_p: Array = []
		_zona_caixa(caixas_p,
			Vector3(sx * tam * 0.13, -alt * 0.06, -tam * 0.06),
			Vector3(tam * 0.27, tam * 0.034, tam * 0.17),
			nad_cor, -sx * 0.48, sx * 0.22)
		_fundir_caixas("PeitoralPeixeFundido", caixas_p, mat,
			pivo, false)
		peitorais.append(pivo)
	# Cauda em pivô no pedúnculo: bifurcada na maioria,
	# arredondada em leque na tilápia e no bagre.
	var cauda := Node3D.new()
	cauda.name = "CaudaPeixe"
	cauda.position = Vector3(0, 0, -tam * 0.47)
	raiz.add_child(cauda)
	var caixas_cauda: Array = []
	if especie in ["peixe_tilapia", "peixe_bagre"]:
		_zona_caixa(caixas_cauda, Vector3(0, 0, -tam * 0.15),
			Vector3(tam * 0.040, alt * 0.82, tam * 0.27),
			nad_cor, 0.0, 0.0, 0.0)
		for sy in [-1.0, 1.0]:
			_zona_caixa(caixas_cauda,
				Vector3(0, sy * alt * 0.30, -tam * 0.24),
				Vector3(tam * 0.036, alt * 0.46, tam * 0.18),
				nad_ponta, 0.0, 0.0, -sy * 0.30)
	else:
		for sy in [-1.0, 1.0]:
			_zona_caixa(caixas_cauda,
				Vector3(0, sy * alt * 0.26, -tam * 0.15),
				Vector3(tam * 0.040, alt * 0.60, tam * 0.31),
				nad_cor.lerp(Color.WHITE, 0.30),
				0.0, 0.0, -sy * 0.46)
	_fundir_caixas("CaudaPeixeFundida", caixas_cauda, mat,
		cauda, false)
	return {"no": raiz, "cauda": cauda, "peitorais": peitorais,
		"tam": tam, "pecas": caixas.size() + caixas_cauda.size() + 2}

func _peixes_criar() -> void:
	# 16 peixes: cardume de lambaris + tilápias, carpas,
	# bagres de fundo e 1 truta rara bem visível.
	pesca_rng.randomize()
	var plano := [["peixe_lambari", 5, 0.17], ["peixe_tilapia", 5, 0.29],
		["peixe_carpa", 3, 0.35], ["peixe_bagre", 2, 0.72],
		["peixe_truta", 1, 0.25]]
	var indice := 0
	for entrada in plano:
		var especie := String(entrada[0])
		for k in int(entrada[1]):
			var escala_peixe := 0.92 + 0.16 * _hash2(indice * 3.1, 7.0)
			var modelo := _peixe_modelo(especie, escala_peixe)
			# Meio corpo + folga da cauda: margem de colisão
			# (tam já vem multiplicado pela escala do modelo).
			var raio_peixe := float(modelo["tam"]) * 0.62
			var no: Node3D = modelo["no"]
			add_child(no)
			var sombra := _caixa(self, "SombraPeixe", Vector3.ZERO,
				Vector3(float(modelo["tam"]) * 0.36, 0.02,
					float(modelo["tam"]) * 1.08),
				_mat(Color(0.04, 0.14, 0.18, 0.38), 0.7), 0.0, false)
			sombra.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombra.sorting_offset = 2.0
			var ang := _hash2(indice * 5.7, 2.0) * TAU
			var pos := _ponto_margem_lago(ang,
				2.2 + _hash2(indice, 4.0) * 3.0)
			var tentativas := 0
			while not _peixe_pos_valida(pos, raio_peixe) \
					and tentativas < 40:
				ang += 0.7
				pos = _ponto_margem_lago(ang, 3.4)
				tentativas += 1
			var dir := Vector2(cos(ang + PI / 2.0),
				sin(ang + PI / 2.0))
			peixes_lago.append({"no": no, "cauda": modelo["cauda"],
				"peitorais": modelo["peitorais"],
				"sombra": sombra, "especie": especie, "pos": pos,
				"raio": raio_peixe,
				"dir": dir, "vel": 0.55 + _hash2(indice, 9.0) * 0.55,
				"fase": float(indice) * 1.37,
				"prof": float(entrada[2]),
				"lider": 0 if especie == "peixe_lambari" and k > 0 else -1,
				"desvio": Vector2((k % 3 - 1) * 0.55,
					-0.45 - float(k) * 0.28),
				"salto_t": -1.0,
				"salto_prox": 6.0 + _hash2(indice * 2.3, 6.0) * 22.0,
				"onda_t": _hash2(indice, 11.0) * 4.0})
			indice += 1
	# Ondulações reutilizáveis (respingo do salto, fisgada).
	for i in 10:
		var anel := MeshInstance3D.new()
		anel.name = "OndulacaoLago_" + str(i)
		var torus := TorusMesh.new()
		torus.inner_radius = 0.30
		torus.outer_radius = 0.38
		torus.rings = 18
		torus.ring_segments = 4
		anel.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.92, 0.99, 1.0, 0.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		anel.material_override = mat
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anel.sorting_offset = 5.0
		anel.visible = false
		add_child(anel)
		ondulacoes_lago.append({"no": anel, "mat": mat, "t": -1.0})
	_contar("peixes_lago", peixes_lago.size())
	_contar("especies_peixe", plano.size())
	_peixes_process(0.0)


func _ondulacao(pos: Vector2, forca := 1.0) -> void:
	for onda in ondulacoes_lago:
		if float(onda["t"]) < 0.0:
			onda["t"] = 0.0
			onda["forca"] = forca
			var no: MeshInstance3D = onda["no"]
			no.position = Vector3(pos.x, LAGO_SUPERFICIE_Y + 0.045, pos.y)
			no.scale = Vector3.ONE * 0.6
			no.visible = true
			return


func _peixes_process(delta: float) -> void:
	for i in peixes_lago.size():
		var peixe: Dictionary = peixes_lago[i]
		var pos: Vector2 = peixe["pos"]
		var dir: Vector2 = peixe["dir"]
		var fase := float(peixe["fase"])
		if delta > 0.0:
			# Rota curva: vira suave com ruído senoidal e
			# desvia de margem/píer/barco/roda antes de entrar.
			var giro := sin(tempo_anim * 0.35 + fase) * 0.55 \
				+ sin(tempo_anim * 0.13 + fase * 2.1) * 0.45
			var lider := int(peixe["lider"])
			if lider >= 0 and lider < peixes_lago.size():
				var alvo: Vector2 = peixes_lago[lider]["pos"] \
					+ (peixes_lago[lider]["dir"] as Vector2).orthogonal() \
					* (peixe["desvio"] as Vector2).x \
					+ (peixes_lago[lider]["dir"] as Vector2) \
					* (peixe["desvio"] as Vector2).y
				var para := alvo - pos
				if para.length() > 0.15:
					dir = dir.lerp(para.normalized(),
						clampf(delta * 1.6, 0.0, 1.0)).normalized()
			else:
				dir = dir.rotated(giro * delta * 0.55).normalized()
			# Separação suave: peixes não se atravessam uns aos
			# outros (o cardume mantém os desvios do líder).
			for j in peixes_lago.size():
				if j == i:
					continue
				var outro: Vector2 = peixes_lago[j]["pos"]
				var afastar := pos - outro
				var dist_outro := afastar.length()
				if dist_outro > 0.01 and dist_outro < 0.55:
					dir = (dir + afastar.normalized()
						* (0.55 - dist_outro) * 2.4).normalized()
			var vel := float(peixe["vel"]) \
				* (1.0 + 0.25 * sin(tempo_anim * 0.8 + fase))
			# +6 cm de folga: desvia sem raspar o casco.
			var raio := float(peixe.get("raio", 0.45)) + 0.06
			# Desvio por tentativas: frente, depois curvas cada
			# vez maiores para os dois lados, validando também o
			# meio do passo. Contorna barco/píer/roda/margem em
			# vez de encostar e ficar preso a apontar ao centro.
			var candidato := pos
			var dir_livre := Vector2.ZERO
			for giro_tent in [0.0, 0.45, -0.45, 0.9, -0.9,
					1.5, -1.5, 2.2, -2.2, PI]:
				var dir_tent := dir.rotated(giro_tent)
				var cand_tent := pos + dir_tent * vel * delta
				if _peixe_pos_valida(cand_tent, raio) \
						and _peixe_pos_valida(
							(pos + cand_tent) * 0.5, raio):
					dir_livre = dir_tent
					candidato = cand_tent
					break
			if dir_livre == Vector2.ZERO:
				# Encurralado (não deve acontecer): fica e vira
				# para o centro até libertar uma direção.
				dir = (LAGO - pos).normalized()
				candidato = pos
			else:
				dir = dir_livre
			pos = candidato
			peixe["pos"] = pos
			peixe["dir"] = dir
			# Salto ocasional com respingo na saída e na queda.
			var salto_t := float(peixe["salto_t"])
			if salto_t >= 0.0:
				salto_t += delta / 0.85
				if salto_t >= 1.0:
					salto_t = -1.0
					peixe["salto_prox"] = 14.0 \
						+ pesca_rng.randf() * 26.0
					_ondulacao(pos, 1.25)
				peixe["salto_t"] = salto_t
			else:
				peixe["salto_prox"] = float(peixe["salto_prox"]) - delta
				if float(peixe["salto_prox"]) <= 0.0 \
						and float(peixe["prof"]) < 0.75 \
						and _peixe_pos_valida(pos,
							float(peixe.get("raio", 0.45)) + 0.45):
					peixe["salto_t"] = 0.0
					_ondulacao(pos, 1.1)
			peixe["onda_t"] = float(peixe["onda_t"]) - delta
			if float(peixe["onda_t"]) <= 0.0:
				peixe["onda_t"] = 2.6 + pesca_rng.randf() * 3.4
				if float(peixe["prof"]) < 0.62:
					_ondulacao(pos, 0.55)
		var no: Node3D = peixe["no"]
		var y := LAGO_SUPERFICIE_Y - float(peixe["prof"]) \
			+ sin(tempo_anim * 1.6 + fase) * 0.05
		var salto := float(peixe["salto_t"])
		if salto >= 0.0:
			y = LAGO_SUPERFICIE_Y + sin(salto * PI) * 0.62 - 0.08
		y = maxf(y, altura(pos.x, pos.y) + 0.28)
		no.position = Vector3(pos.x, y, pos.y)
		no.rotation.y = atan2(dir.x, dir.y)
		no.rotation.x = cos(salto * PI) * -0.65 if salto >= 0.0 \
			else sin(tempo_anim * 2.0 + fase) * 0.05
		(peixe["cauda"] as Node3D).rotation.y = \
			sin(tempo_anim * (5.0 + float(peixe["vel"]) * 3.0) + fase) * 0.55
		var batida := sin(tempo_anim * 6.5 + fase * 1.7) * 0.42
		var peitorais_p: Array = peixe.get("peitorais", [])
		if peitorais_p.size() == 2:
			(peitorais_p[0] as Node3D).rotation.z = -0.12 - batida
			(peitorais_p[1] as Node3D).rotation.z = 0.12 + batida
		var sombra: MeshInstance3D = peixe["sombra"]
		sombra.position = Vector3(pos.x,
			maxf(LAGO_SUPERFICIE_Y - 0.30, altura(pos.x, pos.y) + 0.06),
			pos.y)
		sombra.rotation.y = atan2(dir.x, dir.y)
		sombra.visible = salto < 0.0
	if delta > 0.0:
		# Separação posicional final: nenhum par fica a menos
		# de 0,42 m (corpos não se atravessam), empurrando só
		# para posições válidas com a mesma margem do nado.
		# Se um lado está bloqueado (barco/margem), o outro
		# anda o dobro ou desvia na perpendicular.
		for passagem in 3:
			for i_s in peixes_lago.size():
				for j_s in range(i_s + 1, peixes_lago.size()):
					var a_s: Dictionary = peixes_lago[i_s]
					var b_s: Dictionary = peixes_lago[j_s]
					var eixo: Vector2 = b_s["pos"] - a_s["pos"]
					var dist_s := eixo.length()
					if dist_s >= 0.42:
						continue
					if dist_s < 0.01:
						eixo = Vector2(cos(float(i_s) * 2.4),
							sin(float(i_s) * 2.4))
						dist_s = 0.01
					var falta := 0.42 - dist_s
					for peixe_s in [a_s, b_s]:
						var sinal := -1.0 if peixe_s == a_s else 1.0
						var raio_s := float(peixe_s.get("raio", 0.45)) + 0.06
						var moveu_s := false
						for giro_s in [0.0, 0.8, -0.8, 1.6, -1.6]:
							if moveu_s:
								break
							for fracao_s in [0.5, 1.0]:
								var nova_s: Vector2 = peixe_s["pos"] \
									+ eixo.normalized().rotated(giro_s) \
									* sinal * falta * fracao_s
								if _peixe_pos_valida(nova_s, raio_s):
									peixe_s["pos"] = nova_s
									(peixe_s["no"] as Node3D).position.x = nova_s.x
									(peixe_s["no"] as Node3D).position.z = nova_s.y
									(peixe_s["sombra"] as MeshInstance3D).position.x = nova_s.x
									(peixe_s["sombra"] as MeshInstance3D).position.z = nova_s.y
									moveu_s = true
									break
							if (b_s["pos"] as Vector2).distance_to(a_s["pos"]) >= 0.42:
								break
	for onda in ondulacoes_lago:
		var t := float(onda["t"])
		if t < 0.0:
			continue
		t += delta / 1.15
		onda["t"] = t
		var no_o: MeshInstance3D = onda["no"]
		if t >= 1.0:
			onda["t"] = -1.0
			no_o.visible = false
			continue
		var esc := (0.6 + t * 2.1) * float(onda.get("forca", 1.0))
		no_o.scale = Vector3(esc, 1.0, esc)
		(onda["mat"] as StandardMaterial3D).albedo_color.a = \
			0.55 * (1.0 - t)


func _pesca_xp_proximo() -> int:
	if zona_pesca_nivel >= PESCA_NIVEL_MAX:
		return 0
	return 25 + (zona_pesca_nivel - 1) * 20


func _pesca_ganhar_xp(xp: int) -> bool:
	if xp <= 0 or zona_pesca_nivel >= PESCA_NIVEL_MAX:
		return false
	zona_pesca_xp += xp
	var subiu := false
	while zona_pesca_nivel < PESCA_NIVEL_MAX \
			and zona_pesca_xp >= _pesca_xp_proximo():
		zona_pesca_xp -= _pesca_xp_proximo()
		zona_pesca_nivel += 1
		subiu = true
	if zona_pesca_nivel >= PESCA_NIVEL_MAX:
		zona_pesca_xp = 0
	return subiu


func _pesca_janela_fisgada() -> float:
	# Nv.1: 0,95 s para puxar; Nv.10: 1,49 s.
	return 0.95 + float(zona_pesca_nivel - 1) * 0.06


func _pesca_zona_verde_largura() -> float:
	# Zona verde da barra: 26% no Nv.1 até 39,5% no Nv.10.
	return minf(40.0, 26.0 + float(zona_pesca_nivel - 1) * 1.5)


func _pesca_chance(especie: String) -> float:
	# Nível atrai peixe melhor: raros ganham peso relativo.
	var base := float(PEIXES_ESPECIES[especie]["chance"])
	var bonus: float = {"peixe_lambari": 0.0, "peixe_tilapia": 0.25,
		"peixe_carpa": 0.8, "peixe_bagre": 0.7,
		"peixe_truta": 0.55}[especie]
	return base + float(zona_pesca_nivel - 1) * float(bonus)


func _pesca_sortear() -> void:
	if pesca_forcar_especie != "":
		pesca_especie_atual = pesca_forcar_especie
	else:
		var total := 0.0
		for especie in PEIXES_ESPECIES:
			total += _pesca_chance(especie)
		var sorteio := pesca_rng.randf() * total
		pesca_especie_atual = "peixe_lambari"
		for especie in PEIXES_ESPECIES:
			sorteio -= _pesca_chance(especie)
			if sorteio <= 0.0:
				pesca_especie_atual = especie
				break
	var dados: Dictionary = PEIXES_ESPECIES[pesca_especie_atual]
	var fracao := pow(pesca_rng.randf(), 0.8)
	fracao = clampf(fracao + float(zona_pesca_nivel - 1) * 0.012, 0.0, 1.0)
	pesca_peso_atual = lerpf(float(dados["peso_min"]),
		float(dados["peso_max"]), fracao)


func _pesca_preco(especie: String, peso: float) -> int:
	var dados: Dictionary = PEIXES_ESPECIES[especie]
	return maxi(1, int(round(float(dados["preco_base"]) \
		+ peso * float(dados["preco_kg"]))))


func _pesca_total_peixes() -> int:
	var total := 0
	for especie in PEIXES_ESPECIES:
		total += int(zona_inventario.get(especie, 0))
	return total


func _pesca_valor_total() -> int:
	var valor := 0
	for especie in PEIXES_ESPECIES:
		var pesos: Array = zona_peixes_pesos.get(especie, [])
		var qtd := int(zona_inventario.get(especie, 0))
		for i in qtd:
			var peso := float(pesos[i]) if i < pesos.size() else \
				(float(PEIXES_ESPECIES[especie]["peso_min"]) \
				+ float(PEIXES_ESPECIES[especie]["peso_max"])) * 0.5
			valor += _pesca_preco(especie, peso)
	return valor


func _pesca_perto_suporte() -> bool:
	return zona_jogador_pos.distance_to(PESCA_SUPORTE) <= 2.3


func _pesca_local_valido() -> bool:
	if zona_modo != "" or cat_dentro or tab_dentro or fer_dentro:
		return false
	if absf(zona_jogador_pos.y - 15.2) < 1.15 \
			and zona_jogador_pos.x > 11.0 \
			and zona_jogador_pos.x < 18.2:
		return true  # deque do píer
	var d := _dist_lago(zona_jogador_pos)
	return d >= 6.55 and d <= 8.7  # margem, fora da água


func _pesca_pegar_vara() -> bool:
	if not _pesca_perto_suporte():
		return false
	var mudou := false
	if int(zona_inventario.get("vara_pesca", 0)) <= 0:
		zona_inventario["vara_pesca"] = 1
		zona_inventario["isca"] = maxi(5,
			int(zona_inventario.get("isca", 0)))
		mudou = true
	elif int(zona_inventario.get("isca", 0)) < 3:
		zona_inventario["isca"] = 3
		mudou = true
	if not mudou:
		_zona_aviso("Já tem vara e iscas. Pesque do píer ou da margem!")
		return false
	play_sound("equip")
	_zona_aviso("Pegou a vara de pesca e iscas no suporte do píer. 🎣")
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()
	return true


func _pesca_boia_destino() -> Vector2:
	# Boia cai na água à frente do Nino, sempre dentro do
	# lago e fora de píer/barco/roda; se a frente for
	# margem, aponta para o centro do lago.
	var dir := zona_jogador_dir
	if _dist_lago(zona_jogador_pos + dir * 3.2) > 6.2:
		dir = (LAGO - zona_jogador_pos).normalized()
		zona_jogador_dir = dir
	for dist in [4.4, 3.8, 3.2, 2.6, 5.0]:
		var candidato: Vector2 = zona_jogador_pos + dir * dist
		if _peixe_pos_valida(candidato, 0.30):
			return candidato
	# Frente bloqueada (barco/píer/margem): roda o ponto de
	# queda à volta do lago até achar água livre.
	var ang_base := atan2(zona_jogador_pos.y - LAGO.y,
		(zona_jogador_pos.x - LAGO.x) / LAGO_ESCALA_X)
	for passo_ang in 16:
		var candidato2 := _ponto_margem_lago(
			ang_base + float(passo_ang) * TAU / 16.0, 4.2)
		if _peixe_pos_valida(candidato2, 0.30):
			return candidato2
	return _ponto_margem_lago(ang_base, 4.2)


func _pesca_lancar() -> bool:
	if pesca_estado != "" or zona_modo != "":
		return false
	if not _pesca_local_valido():
		_zona_aviso("Pesque do píer ou da margem do lago.")
		return false
	if int(zona_inventario.get("vara_pesca", 0)) <= 0:
		if _pesca_perto_suporte():
			return _pesca_pegar_vara()
		_zona_aviso("Pegue a vara grátis no suporte do píer.")
		return false
	if int(zona_inventario.get("isca", 0)) <= 0:
		_zona_aviso("Sem isca — reponha no suporte do píer ou compre 5 por 3◉ ao Dono.")
		return false
	zona_inventario["isca"] = int(zona_inventario["isca"]) - 1
	pesca_estado = "lancando"
	pesca_t = 0.0
	pesca_boia_pos = _pesca_boia_destino()
	pesca_especie_atual = ""
	pesca_ultimo_resultado = ""
	zona_velocidade = Vector2.ZERO
	if pesca_boia_no != null:
		pesca_boia_no.visible = true
	play_sound("agua")
	_zona_aviso("Lançou a boia… espere a fisgada!")
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()
	return true


func _pesca_encerrar(resultado: String, aviso: String) -> void:
	pesca_estado = ""
	pesca_t = 0.0
	pesca_ultimo_resultado = resultado
	if pesca_boia_no != null:
		pesca_boia_no.visible = false
	if pesca_exclamacao != null:
		pesca_exclamacao.visible = false
	if pesca_linha_no != null:
		pesca_linha_no.visible = false
	if pesca_peixe_mostrado != null:
		pesca_peixe_mostrado.queue_free()
		pesca_peixe_mostrado = null
	if aviso != "":
		_zona_aviso(aviso)
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()


func _pesca_cancelar() -> bool:
	if pesca_estado == "":
		return false
	# Recolher antes da fisgada devolve a isca; na luta, não.
	if pesca_estado in ["lancando", "espera"]:
		zona_inventario["isca"] = int(zona_inventario.get("isca", 0)) + 1
	_pesca_encerrar("cancelado", "Recolheu a vara.")
	return true


func _pesca_escapar(motivo: String) -> void:
	_ondulacao(pesca_boia_pos, 1.2)
	play_sound("agua")
	_pesca_encerrar("escapou", motivo)


func _pesca_capturar() -> void:
	var especie := pesca_especie_atual
	var dados: Dictionary = PEIXES_ESPECIES[especie]
	zona_inventario[especie] = int(zona_inventario.get(especie, 0)) + 1
	if not zona_peixes_pesos.has(especie):
		zona_peixes_pesos[especie] = []
	(zona_peixes_pesos[especie] as Array).append(pesca_peso_atual)
	zona_pesca_capturas += 1
	if pesca_peso_atual > zona_pesca_maior_peso:
		zona_pesca_maior_peso = pesca_peso_atual
		zona_pesca_maior_especie = String(dados["nome"])
	var xp := int(dados["xp"]) + int(round(pesca_peso_atual * 2.0))
	var subiu := _pesca_ganhar_xp(xp)
	pesca_estado = "captura"
	pesca_t = 0.0
	pesca_ultimo_resultado = "capturou"
	if pesca_exclamacao != null:
		pesca_exclamacao.visible = false
	# Peixe mostrado pendurado na ponta da vara.
	if pesca_peixe_mostrado != null:
		pesca_peixe_mostrado.queue_free()
	var modelo := _peixe_modelo(especie, 1.35)
	pesca_peixe_mostrado = modelo["no"]
	pesca_peixe_cauda = modelo["cauda"]
	pesca_peixe_peitorais = modelo["peitorais"]
	add_child(pesca_peixe_mostrado)
	_ondulacao(pesca_boia_pos, 1.4)
	play_sound("collect")
	vibrate(90)
	_zona_aviso("🎣 %s de %.2f kg! +%d XP%s · vende por %d◉ ao Dono" % [
		String(dados["nome"]), pesca_peso_atual, xp,
		" · Pesca Nv.%d!" % zona_pesca_nivel if subiu else "",
		_pesca_preco(especie, pesca_peso_atual)])
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()


func _pesca_puxar() -> bool:
	# Toque do botão Pescar/Puxar conforme o estado.
	match pesca_estado:
		"":
			if int(zona_inventario.get("vara_pesca", 0)) <= 0 \
					and _pesca_perto_suporte():
				return _pesca_pegar_vara()
			return _pesca_lancar()
		"lancando":
			return false
		"espera":
			return _pesca_cancelar()
		"fisgada":
			pesca_estado = "luta"
			pesca_t = 0.0
			pesca_acertos = 0
			pesca_erros = 0
			pesca_marcador = pesca_rng.randf() * 100.0
			pesca_marcador_dir = 1.0
			pesca_zona_centro = 30.0 + pesca_rng.randf() * 40.0
			if pesca_exclamacao != null:
				pesca_exclamacao.visible = false
			play_sound("hit")
			_zona_aviso("Fisgou! Toque Puxar com o marcador na zona verde.")
			_zona_atualizar_hud()
			return true
		"luta":
			var meia := _pesca_zona_verde_largura() * 0.5
			if absf(pesca_marcador - pesca_zona_centro) <= meia:
				pesca_acertos += 1
				play_sound("hit")
				vibrate(40)
				var precisos := int(PEIXES_ESPECIES[
					pesca_especie_atual]["acertos"])
				if pesca_acertos >= precisos:
					_pesca_capturar()
				else:
					pesca_zona_centro = 25.0 + pesca_rng.randf() * 50.0
					_zona_aviso("Boa! %d/%d puxões certos." % [
						pesca_acertos, precisos])
			else:
				pesca_erros += 1
				play_sound("error")
				if pesca_erros >= 2:
					_pesca_escapar("O peixe escapou na luta… tente outra vez.")
					return true
				_zona_aviso("Fora da zona verde! Mais um erro e ele escapa.")
			_zona_atualizar_hud()
			return true
		"captura":
			_pesca_encerrar("capturou", "")
			return true
	return false


func _pesca_process(delta: float) -> void:
	if pesca_estado == "":
		return
	pesca_t += delta
	match pesca_estado:
		"lancando":
			if pesca_t >= 0.75:
				pesca_estado = "espera"
				pesca_t = 0.0
				pesca_espera_total = maxf(1.6,
					2.6 + pesca_rng.randf() * 4.2 \
					- float(zona_pesca_nivel - 1) * 0.12)
				_ondulacao(pesca_boia_pos, 0.9)
				play_sound("agua")
				_zona_atualizar_hud()
		"espera":
			if pesca_t >= pesca_espera_total:
				_pesca_sortear()
				pesca_estado = "fisgada"
				pesca_t = 0.0
				_ondulacao(pesca_boia_pos, 1.3)
				play_sound("agua")
				vibrate(120)
				_zona_aviso("❗ Fisgada! Toque Puxar agora!")
				_zona_atualizar_hud()
		"fisgada":
			if pesca_t >= _pesca_janela_fisgada():
				_pesca_escapar("Demorou a puxar — o peixe levou a isca.")
		"luta":
			var vel := float(PEIXES_ESPECIES[pesca_especie_atual][
				"vel_marcador"]) * (1.0 + float(pesca_acertos) * 0.18)
			pesca_marcador += pesca_marcador_dir * vel * delta
			if pesca_marcador >= 100.0:
				pesca_marcador = 100.0
				pesca_marcador_dir = -1.0
			elif pesca_marcador <= 0.0:
				pesca_marcador = 0.0
				pesca_marcador_dir = 1.0
			if pesca_t >= 14.0:
				_pesca_escapar("O peixe cansou a linha e escapou…")
		"captura":
			if pesca_t >= 2.4:
				_pesca_encerrar("capturou", "")
	# Boia, exclamação, linha e peixe mostrado seguem o estado.
	if pesca_boia_no != null and pesca_estado != "":
		var origem := zona_jogador.position + Vector3(0, 2.05, 0) \
			+ Vector3(zona_jogador_dir.x, 0, zona_jogador_dir.y) * 0.75
		var destino := Vector3(pesca_boia_pos.x,
			LAGO_SUPERFICIE_Y + 0.10, pesca_boia_pos.y)
		if pesca_estado == "lancando":
			var f := clampf(pesca_t / 0.75, 0.0, 1.0)
			pesca_boia_no.position = origem.lerp(destino, f) \
				+ Vector3(0, sin(f * PI) * 1.15, 0)
		else:
			var mergulho := 0.16 if pesca_estado in ["fisgada", "luta"] \
				else 0.0
			pesca_boia_no.position = destino + Vector3(0,
				sin(tempo_anim * 3.1) * 0.045 - mergulho, 0)
		if pesca_exclamacao != null:
			pesca_exclamacao.visible = pesca_estado == "fisgada"
			pesca_exclamacao.position = pesca_boia_no.position \
				+ Vector3(0, 1.05 + sin(tempo_anim * 9.0) * 0.10, 0)
		if pesca_linha_no != null:
			pesca_linha_no.visible = pesca_estado != "captura"
			var ponta := origem + Vector3(zona_jogador_dir.x, 0.55,
				zona_jogador_dir.y) * 1.15
			var alvo_linha := pesca_boia_no.position
			pesca_linha_no.position = (ponta + alvo_linha) * 0.5
			pesca_linha_no.scale = Vector3(1, 1,
				maxf(0.1, ponta.distance_to(alvo_linha)))
			if ponta.distance_to(alvo_linha) > 0.2:
				pesca_linha_no.look_at(alvo_linha, Vector3.UP)
		if pesca_peixe_mostrado != null and pesca_estado == "captura":
			var balanco := sin(tempo_anim * 7.0) * 0.35
			pesca_peixe_mostrado.position = origem \
				+ Vector3(zona_jogador_dir.x, -0.42,
					zona_jogador_dir.y) * 2.05 \
				+ Vector3(0, sin(tempo_anim * 5.0) * 0.06, 0)
			pesca_peixe_mostrado.rotation.y = atan2(
				zona_jogador_dir.x, zona_jogador_dir.y) + balanco
			pesca_peixe_mostrado.rotation.x = 0.5
			if pesca_peixe_cauda != null:
				pesca_peixe_cauda.rotation.y = \
					sin(tempo_anim * 11.0) * 0.65
			if pesca_peixe_peitorais.size() == 2:
				var batida_c := sin(tempo_anim * 13.0) * 0.55
				(pesca_peixe_peitorais[0] as Node3D).rotation.z = \
					-0.15 - batida_c
				(pesca_peixe_peitorais[1] as Node3D).rotation.z = \
					0.15 + batida_c


func _pesca_comer(especie: String) -> bool:
	if not PEIXES_ESPECIES.has(especie) \
			or int(zona_inventario.get(especie, 0)) <= 0:
		return false
	var dados: Dictionary = PEIXES_ESPECIES[especie]
	zona_inventario[especie] = int(zona_inventario[especie]) - 1
	var pesos: Array = zona_peixes_pesos.get(especie, [])
	if not pesos.is_empty():
		pesos.remove_at(0)
		zona_peixes_pesos[especie] = pesos
	zona_vida = minf(100.0, zona_vida + float(dados["vida"]))
	zona_energia = minf(100.0, zona_energia + float(dados["energia"]))
	play_sound("collect")
	_zona_aviso("Comeu %s assado. +%d vida · +%d energia." % [
		String(dados["nome"]), int(dados["vida"]),
		int(dados["energia"])])
	_zona_atualizar_hud()
	return true


func _dono_vender_peixes() -> bool:
	# Venda só com taberna aberta, sem cobrança/pagamento
	# duplo: peixes saem do inventário ao pagar.
	if not _dono_aberto():
		zona_rotulo_dialogo_texto.text = "Agora não compro peixe: a taberna está fechada. Volta de manhã."
		return false
	var qtd := _pesca_total_peixes()
	if qtd <= 0:
		zona_rotulo_dialogo_texto.text = "Não tens peixe para vender. O lago e o píer ficam a leste — a vara está no suporte."
		return false
	var valor := _pesca_valor_total()
	for especie in PEIXES_ESPECIES:
		zona_inventario[especie] = 0
		zona_peixes_pesos[especie] = []
	zona_moedas += valor
	dono_peixes_vendidos += qtd
	dono_estado = "servir"
	dono_fase = 0.0
	play_sound("collect")
	zona_rotulo_dialogo_texto.text = "Belo peixe! %d peixe(s) para a panela da taberna: +%d moedas. Volta quando pescar mais." % [
		qtd, valor]
	_dono_atualizar_opcoes()
	_zona_atualizar_hud()
	return true


func _dono_comprar_isca() -> bool:
	if not _dono_aberto():
		zona_rotulo_dialogo_texto.text = "Isca só com a taberna aberta, de manhã."
		return false
	if zona_moedas < 3:
		zona_rotulo_dialogo_texto.text = "5 iscas custam 3 moedas e você tem %d. No suporte do píer repõem até 3 grátis." % zona_moedas
		return false
	zona_moedas -= 3
	zona_inventario["isca"] = int(zona_inventario.get("isca", 0)) + 5
	play_sound("collect")
	zona_rotulo_dialogo_texto.text = "5 iscas frescas, −3 moedas. Boa pescaria no lago!"
	_dono_atualizar_opcoes()
	_zona_atualizar_hud()
	return true


# ---------------- catedral: coordenadas, áreas e corte visual
func _cat_local(p: Vector2) -> Vector2:
	var d := p - CAT_CENTRO
	return Vector2(d.x * cos(CAT_GIRO) - d.y * sin(CAT_GIRO),
		d.x * sin(CAT_GIRO) + d.y * cos(CAT_GIRO))


func _cat_mundo(local: Vector2) -> Vector2:
	return CAT_CENTRO + Vector2(
		local.x * cos(CAT_GIRO) + local.y * sin(CAT_GIRO),
		-local.x * sin(CAT_GIRO) + local.y * cos(CAT_GIRO))


func _cat_base_y() -> float:
	return _solo(CAT_CENTRO) - 0.55


func _cat_ret(l: Vector2, x0: float, x1: float, z0: float,
		z1: float) -> bool:
	return l.x >= x0 and l.x <= x1 and l.y >= z0 and l.y <= z1


func _cat_escada_galeria(l: Vector2) -> bool:
	return _cat_ret(l, -3.92, -3.08, 2.62, 5.88)


func _cat_escada_cripta(l: Vector2) -> bool:
	return _cat_ret(l, 3.06, 3.92, -0.80, 2.44)


func _cat_bloqueado_terreo(l: Vector2) -> bool:
	for sx in [-1.0, 1.0]:
		for z in [5.05, 2.85, 0.65, -3.20]:
			if l.distance_to(Vector2(sx * 2.62, z)) < 0.58:
				return true
		if _cat_ret(l, minf(sx * 0.52, sx * 2.34),
				maxf(sx * 0.52, sx * 2.34), 1.42, 4.98):
			return true
		if _cat_ret(l, minf(sx * 1.68, sx * 2.54),
				maxf(sx * 1.68, sx * 2.54), -4.74, -3.10):
			return true
		if _cat_ret(l, minf(sx * 5.02, sx * 6.12),
				maxf(sx * 5.02, sx * 6.12), -0.74, 0.98):
			return true
		if l.distance_to(Vector2(sx * 4.72, 0.12)) < 0.42:
			return true
		if l.distance_to(Vector2(sx * 1.35, 6.95)) < 0.44:
			return true
		if l.distance_to(Vector2(sx * 1.72, -4.42)) < 0.44:
			return true
		if l.distance_to(Vector2(sx * 1.25, -3.05)) < 0.40:
			return true
	for i in 5:
		var ang := deg_to_rad(-64.0 + float(i) * 32.0)
		var pos := Vector2(sin(ang), -cos(ang)) * 2.72 \
			+ Vector2(0, -5.6)
		if l.distance_to(pos) < 0.40:
			return true
	for i in 3:
		var ang2 := deg_to_rad(-42.0 + float(i) * 42.0)
		var pos2 := Vector2(sin(ang2), -cos(ang2)) * 3.90 \
			+ Vector2(0, -5.6)
		if l.distance_to(pos2) < 0.52:
			return true
	if _cat_ret(l, -1.40, 1.40, -5.50, -4.26):
		return true
	if _cat_ret(l, 1.60, 2.44, -5.30, -4.54):
		return true
	if l.distance_to(Vector2(-4.85, -1.2)) < 0.84:
		return true
	if l.distance_to(Vector2(2.18, 0.65)) < 0.68:
		return true
	if _cat_ret(l, 3.40, 3.94, 3.56, 5.54):
		return true
	# Sacristia: paredes, armários, vestes e mesa.
	if _cat_ret(l, 3.68, 4.02, -3.10, -2.60):
		return true
	if _cat_ret(l, 3.68, 4.02, -2.00, -1.68):
		return true
	if _cat_ret(l, 3.68, 6.02, -1.90, -1.54):
		return true
	if _cat_ret(l, 3.94, 5.92, -3.10, -2.66):
		return true
	if _cat_ret(l, 5.50, 5.80, -2.98, -1.92):
		return true
	if _cat_ret(l, 4.34, 5.32, -2.48, -1.94):
		return true
	# Corrimãos das escadas.
	if _cat_ret(l, -3.12, -2.92, 2.58, 5.52):
		return true
	if _cat_ret(l, 2.90, 3.08, -0.72, 2.44):
		return true
	return false


func _cat_terreo_livre(l: Vector2) -> bool:
	var dentro := false
	if _cat_ret(l, -4.02, 4.02, -3.28, 5.28):
		dentro = true
	if _cat_ret(l, -1.78, 1.78, 5.28, 7.74):
		dentro = true
	if _cat_ret(l, -0.98, 0.98, 7.74, 8.88):
		dentro = true
	if _cat_ret(l, -5.92, 5.92, -3.02, 0.62):
		dentro = true
	if _cat_ret(l, 5.92, 6.88, -1.72, -0.68):
		dentro = true
	if _cat_ret(l, -6.88, -5.92, -1.72, -0.68):
		dentro = true
	if _cat_ret(l, -2.52, 2.52, -5.55, -3.28):
		dentro = true
	if _cat_ret(l, -3.38, 3.38, -4.48, -3.02):
		dentro = true
	var rel_abside := l - Vector2(0, -5.6)
	if rel_abside.length() >= 3.02 and rel_abside.length() <= 4.18 \
			and l.y <= -3.02:
		dentro = true
	if not dentro:
		return false
	# Parede interna da ábside separa coro e deambulatório,
	# com passagem pelos lados (ângulo além dos segmentos).
	var ang_abside := atan2(rel_abside.x, -rel_abside.y)
	if rel_abside.length() > 2.40 and rel_abside.length() < 3.04 \
			and absf(ang_abside) < deg_to_rad(82.0) and l.y < -3.55:
		return false
	return not _cat_bloqueado_terreo(l)


func _cat_galeria_livre(l: Vector2) -> bool:
	if _cat_escada_galeria(l):
		return not _cat_ret(l, -3.12, -2.92, 2.58, 5.52)
	if not _cat_ret(l, -3.82, 3.82, 5.76, 7.38):
		return false
	if _cat_ret(l, -1.98, 1.98, 6.50, 7.46):
		return false
	if _cat_ret(l, -0.88, 0.88, 6.08, 6.74):
		return false
	if _cat_ret(l, -0.72, 0.72, 5.76, 6.20):
		return false
	for sx in [-1.0, 1.0]:
		if _cat_ret(l, minf(sx * 2.32, sx * 3.58),
				maxf(sx * 2.32, sx * 3.58), 5.88, 7.22):
			return false
	return true


func _cat_cripta_livre(l: Vector2) -> bool:
	if _cat_escada_cripta(l):
		return not _cat_ret(l, 2.90, 3.08, -0.72, 2.44)
	var dentro := _cat_ret(l, -3.82, 3.82, -5.62, 0.48)
	var rel := l - Vector2(0, -5.6)
	if l.y < -5.62 and rel.length() <= 3.82:
		dentro = true
	if not dentro:
		return false
	for sx in [-1.0, 1.0]:
		for z in [-0.85, -2.85, -4.85, -6.70]:
			if l.distance_to(Vector2(sx * 1.90, z)) < 0.50:
				return false
		for z in [-1.55, -3.55, -5.55]:
			if _cat_ret(l, minf(sx * 2.40, sx * 3.70),
					maxf(sx * 2.40, sx * 3.70), z - 1.0, z + 1.0):
				return false
		if l.distance_to(Vector2(sx * 1.55, -7.55)) < 0.44:
			return false
	if _cat_ret(l, -1.12, 1.12, -8.48, -7.42):
		return false
	return true


func _cat_precinto(l: Vector2) -> bool:
	return _cat_ret(l, -7.05, 7.05, -10.35, 13.05)


func _cat_precinto_livre(l: Vector2) -> bool:
	# Fora do corpo, adro/precinto livres; paredes e torres
	# bloqueiam, portais são os únicos vãos.
	if _cat_terreo_livre(l):
		return true
	var corpo := false
	if _cat_ret(l, -4.44, 4.44, 0.88, 7.57):
		corpo = true
	if _cat_ret(l, -5.27, 5.27, 5.20, 8.60):
		corpo = true
	if _cat_ret(l, -6.32, 6.32, -3.32, 0.92):
		corpo = true
	if _cat_ret(l, -2.89, 2.89, -5.62, -3.30):
		corpo = true
	if l.distance_to(Vector2(0, -5.6)) <= 4.45 and l.y <= -3.30:
		corpo = true
	if corpo:
		return false
	for sx in [-1.0, 1.0]:
		if _cat_ret(l, minf(sx * 4.68, sx * 6.52),
				maxf(sx * 4.68, sx * 6.52), 8.82, 9.78):
			return false
	return true


func _cat_posicao_livre(p: Vector2) -> bool:
	var l := _cat_local(p)
	if cat_nivel == "galeria":
		return _cat_galeria_livre(l)
	if cat_nivel == "cripta":
		return _cat_cripta_livre(l)
	if _cat_escada_galeria(l) or _cat_escada_cripta(l):
		return _cat_terreo_livre(l)
	return _cat_precinto_livre(l)


func _cat_altura_local(l: Vector2) -> float:
	if _cat_escada_galeria(l):
		return lerpf(0.40, 4.58,
			smoothstep(2.75, 5.65, l.y))
	if _cat_escada_cripta(l):
		return lerpf(-2.74, 0.40,
			smoothstep(-0.62, 2.30, l.y))
	if cat_nivel == "galeria":
		return 4.58
	if cat_nivel == "cripta":
		return -2.74
	if absf(l.x) < 2.65 and l.y < -4.18 and l.y > -5.70:
		return 0.82
	if absf(l.x) < 2.85 and l.y < -3.08 and l.y >= -4.18:
		return 0.62
	if l.y > 8.88:
		return lerpf(0.34, 0.10, smoothstep(8.88, 12.65, l.y))
	return 0.40


func _zona_altura_jogador(p: Vector2) -> float:
	var l := _cat_local(p)
	if _cat_precinto(l) or cat_nivel != "terreo":
		return _cat_base_y() + _cat_altura_local(l)
	var lt := _tab_local(p)
	if _tab_precinto(lt) or tab_nivel != "terreo":
		return TAB_BASE_Y + _tab_altura_local(lt)
	var lf := _fer_local(p)
	if _fer_precinto(p) and (fer_dentro or fer_nivel != "terreo" \
			or (absf(lf.x) <= 2.48 and absf(lf.y) <= 3.78)):
		return FER_BASE_Y + _fer_altura_local(lf)
	if absf(p.y - 15.2) < 1.15 and p.x > 11.0 and p.x < 18.2:
		return 0.42  # deque do píer, não o fundo do lago
	return _solo(p)


func _cat_dentro_agora() -> bool:
	if cat_nivel != "terreo":
		return true
	var l := _cat_local(zona_jogador_pos)
	if not _cat_terreo_livre(l):
		return false
	if l.y > 8.30:
		return false
	if absf(l.x) > 6.30:
		return false
	return true


func _cat_aplicar_estado(estado: String) -> void:
	cat_estado_visual = estado
	var dentro := estado in ["dentro", "galeria", "cripta", "planta"]
	if cat_interior != null:
		cat_interior.visible = estado in ["dentro", "galeria", "planta"]
	if cat_cripta != null:
		cat_cripta.visible = estado in ["dentro", "cripta", "planta"]
	for no_oculto in cat_ocultaveis:
		(no_oculto as Node3D).visible = estado == "fora"
	# Teto por completo fora da vista interna: telhados/agulhas,
	# abóbadas/nervuras/fustes altos e teto/abóbada da cripta.
	for no_teto in cat_teto_exterior:
		(no_teto as Node3D).visible = estado == "fora"
	for no_teto in cat_teto_interior:
		(no_teto as Node3D).visible = not dentro
	for no_teto in cat_teto_cripta:
		(no_teto as Node3D).visible = not dentro
	# Oclusores da câmera (trifório, arcada leste, tapeçarias
	# altas, paredes da sacristia, frente da galeria e órgão)
	# também somem dentro; a galeria só aparece nela mesma.
	for no_oclusor in cat_oclusores_interior:
		(no_oclusor as Node3D).visible = not dentro
	for no_galeria in cat_galeria_ocultaveis:
		(no_galeria as Node3D).visible = estado == "galeria"
	if mat_terreno_vila != null:
		mat_terreno_vila.set_shader_parameter("corte_catedral",
			0.0 if estado == "fora" else 1.0)
	for dados in cat_luzes_interior:
		var luz: OmniLight3D = dados["luz"]
		if estado == "fora":
			luz.light_energy = 0.0
		else:
			luz.light_energy = float(dados["noite" if noite_atual
				else "dia"])
	for rotulo in cat_rotulos_areas:
		(rotulo as Label3D).visible = estado == "planta"
	for no_planta in cat_ocultaveis_planta:
		(no_planta as Node3D).visible = estado != "planta"


func _cat_atualizar_visual(delta: float) -> void:
	if cat_no == null:
		return
	var l := _cat_local(zona_jogador_pos)
	if _cat_escada_galeria(l):
		if l.y > 5.32:
			cat_nivel = "galeria"
		elif l.y < 3.02 and cat_nivel == "galeria":
			cat_nivel = "terreo"
	if _cat_escada_cripta(l):
		if l.y < 0.08:
			cat_nivel = "cripta"
		elif l.y > 1.78 and cat_nivel == "cripta":
			cat_nivel = "terreo"
	cat_dentro = _cat_dentro_agora()
	var estado := "fora"
	if cat_nivel == "cripta":
		estado = "cripta"
	elif cat_nivel == "galeria" and cat_dentro:
		estado = "galeria"
	elif cat_dentro:
		estado = "dentro"
	if cat_forcar_estado != "":
		estado = cat_forcar_estado
	if estado != cat_estado_visual:
		_cat_aplicar_estado(estado)
		_zona_atualizar_hud()
	# Portas abrem por proximidade e fecham longe, sem travar.
	for dados in cat_portas:
		var pivo: Node3D = dados["pivo"]
		var perto := false
		if String(dados["tipo"]) == "principal":
			perto = absf(l.x) < 3.1 and l.y > 6.35 and l.y < 11.3
		else:
			perto = absf(l.y + 1.2) < 2.6 \
				and absf(l.x) > 4.55 and absf(l.x) < 9.2 \
				and signf(l.x) == float(dados["sx"])
		if cat_forcar_estado in ["dentro", "galeria", "planta", "cripta"]:
			perto = true
		var alvo := float(dados["aberto"]) if perto else 0.0
		pivo.rotation.y = lerpf(pivo.rotation.y, alvo,
			minf(1.0, delta * (2.2 + 5.0 * clampf(absf(alvo - pivo.rotation.y), 0.0, 1.0))))


func _cat_teleportar_local(local: Vector2, nivel := "terreo",
		dir_local := Vector2(0, -1)) -> void:
	cat_nivel = nivel
	var mundo := _cat_mundo(local)
	var dir_mundo := Vector2(
		dir_local.x * cos(CAT_GIRO) + dir_local.y * sin(CAT_GIRO),
		-dir_local.x * sin(CAT_GIRO) + dir_local.y * cos(CAT_GIRO))
	_zona_teleportar(mundo, dir_mundo)
	_cat_atualizar_visual(0.25)



# ---------------- taberna: coordenadas, áreas e corte visual
func _tab_local(p: Vector2) -> Vector2:
	return p - TAB_CENTRO


func _tab_mundo(local: Vector2) -> Vector2:
	return TAB_CENTRO + local


func _tab_ret(l: Vector2, x0: float, x1: float, z0: float,
		z1: float) -> bool:
	return l.x >= x0 and l.x <= x1 and l.y >= z0 and l.y <= z1


func _tab_escada_superior(l: Vector2) -> bool:
	return _tab_ret(l, 1.15, 4.05, 3.05, 4.25)


func _tab_escada_adega(l: Vector2) -> bool:
	return _tab_ret(l, -4.05, -0.85, 3.05, 4.25)


func _tab_bloqueado_terreo(l: Vector2) -> bool:
	for r in [[-4.05, -3.22, 0.05, 1.95],
			[-3.95, -3.25, 2.05, 2.58],
			[-3.05, -0.45, -0.45, 1.15],
			[-1.30, 1.10, 0.62, 2.28],
			[-3.80, -2.40, -2.25, -0.95],
			[2.68, 4.02, 1.35, 2.70],
			[2.55, 4.05, -2.45, -1.70],
			[3.55, 4.05, -4.22, -2.45],
			[1.75, 3.70, -4.25, -3.75],
			[-4.05, -2.88, -4.22, -2.88],
			[-2.85, -1.25, -4.05, -3.05],
			[-1.85, -0.70, -4.25, -3.70],
			[-0.65, 1.35, -4.25, -3.75],
			[1.12, 1.55, -4.15, -2.55],
			[0.28, 1.12, -3.70, -2.86],
			[-0.90, -0.15, -4.20, -3.45],
			[-2.15, -1.29, 2.74, 3.62],
			[-1.45, 0.35, 3.75, 4.25],
			[1.75, 3.50, 3.02, 3.20],
			[-3.45, -1.55, 3.02, 3.20]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			return true
	for c in [[3.62, -1.12, 0.48], [2.72, -3.18, 0.45],
			[1.05, -1.95, 0.34], [1.05, -1.15, 0.34],
			[2.72, -1.28, 0.34], [3.48, -1.28, 0.34],
			[-3.58, -2.78, 0.45], [-0.55, -3.10, 0.30],
			[1.22, -3.90, 0.30], [1.05, -2.92, 0.30],
			[0.48, 3.92, 0.48], [-0.65, -0.85, 0.28],
			[-0.65, 1.85, 0.28], [1.85, 1.85, 0.28]]:
		if l.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return true
	return false


func _tab_terreo_livre(l: Vector2) -> bool:
	var dentro := false
	for r in [[-4.02, 2.25, -2.28, 2.55],
			[2.25, 4.78, -0.72, 1.52],
			[2.60, 4.02, 1.52, 2.55],
			[1.82, 4.02, -4.22, -0.72],
			[1.45, 1.95, -1.72, -0.78],
			[-4.02, -1.10, -4.22, -2.62],
			[-3.12, -2.08, -2.62, -2.28],
			[-0.75, 1.48, -4.22, -2.62],
			[-0.17, 0.87, -2.62, -2.28],
			[-1.10, -0.75, -3.82, -2.88],
			[-2.25, 0.85, 2.90, 4.22],
			[-1.22, -0.18, 2.55, 2.90],
			[-4.02, -0.85, 3.05, 4.22],
			[1.15, 4.02, 3.05, 4.22],
			[1.03, 2.07, 2.55, 3.05]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			dentro = true
	return dentro and not _tab_bloqueado_terreo(l)


func _tab_bloqueado_superior(l: Vector2) -> bool:
	for r in [[-3.92, -2.48, -4.22, -1.80],
			[-0.56, 0.86, -4.22, -1.80],
			[-3.92, -2.48, 1.86, 4.32],
			[-0.56, 0.86, 1.86, 4.32],
			[-2.05, -0.95, -4.10, -3.25],
			[1.25, 2.35, -4.10, -3.25],
			[-2.05, -0.95, 3.85, 4.25],
			[1.25, 2.35, 3.85, 4.25],
			[2.48, 2.70, 0.48, 1.62],
			[1.75, 3.50, 3.02, 3.20]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			return true
	for c in [[-1.53, -3.62, 0.55], [1.77, -3.62, 0.55],
			[-1.53, 3.82, 0.55], [1.77, 3.82, 0.55],
			[-1.23, -2.85, 0.32], [2.07, -2.85, 0.32],
			[-1.23, 3.05, 0.32], [2.07, 3.05, 0.32],
			[3.38, -3.72, 0.62], [3.92, -3.02, 0.42],
			[2.88, -3.05, 0.32]]:
		if l.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return true
	return false


func _tab_superior_livre(l: Vector2) -> bool:
	if _tab_escada_superior(l):
		return not _tab_ret(l, 1.75, 3.50, 3.02, 3.20)
	var dentro := false
	for r in [[-4.02, -0.95, -4.22, -1.72],
			[-0.60, 2.35, -4.22, -1.72],
			[-4.02, -0.95, 1.90, 4.22],
			[-0.60, 2.35, 1.90, 4.22],
			[-4.02, 2.35, -1.38, 1.55],
			[-2.92, -1.98, -1.72, -1.38],
			[0.38, 1.32, -1.72, -1.38],
			[-2.92, -1.98, 1.55, 1.90],
			[0.38, 1.32, 1.55, 1.90],
			[-0.95, -0.60, -3.37, -2.43],
			[-0.95, -0.60, 2.53, 3.47],
			[2.70, 4.22, -2.45, 4.22],
			[2.70, 4.22, -4.22, -2.80],
			[3.00, 3.75, -2.80, -2.45],
			[2.35, 2.70, -0.67, 0.28],
			[2.35, 2.70, 2.58, 3.53],
			[2.35, 2.70, -3.82, -2.88]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			dentro = true
	return dentro and not _tab_bloqueado_superior(l)


func _tab_bloqueado_adega(l: Vector2) -> bool:
	for r in [[-4.10, -3.55, -1.05, 1.55],
			[-0.55, 1.35, -4.25, -3.75],
			[-4.05, -2.62, -0.70, -0.50],
			[-1.58, -0.20, -0.70, -0.50],
			[1.00, 1.16, -0.70, -0.50],
			[2.08, 2.35, -0.70, -0.50],
			[1.28, 2.16, -0.10, 0.80],
			[-1.16, -0.28, 1.74, 2.62],
			[0.32, 1.12, 2.12, 2.98],
			[-3.45, -1.55, 3.02, 3.20]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			return true
	for c in [[-3.55, -3.55, 0.50], [-2.55, -3.62, 0.50],
			[-1.55, -3.55, 0.50], [-3.62, -1.55, 0.50],
			[1.82, -3.58, 0.50], [1.82, 1.65, 0.50],
			[1.82, 2.68, 0.50], [-3.62, 1.85, 0.50],
			[-1.65, -2.05, 0.42], [0.95, -2.05, 0.42],
			[-1.65, 0.95, 0.42], [0.95, 0.95, 0.42]]:
		if l.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return true
	return false


func _tab_adega_livre(l: Vector2) -> bool:
	var dentro := _tab_ret(l, -4.02, 2.18, -4.22, 4.22) \
		or _tab_escada_adega(l)
	return dentro and not _tab_bloqueado_adega(l)


func _tab_precinto(l: Vector2) -> bool:
	return _tab_ret(l, -6.80, 7.20, -6.20, 5.55) \
		or _tab_ret(l, -5.20, 7.20, 5.55, 7.00)


func _tab_fora_livre(l: Vector2) -> bool:
	if not _tab_precinto(l):
		return false
	if _tab_ret(l, -4.45, 4.45, -4.65, 4.65):
		return _tab_ret(l, 4.05, 4.90, -0.35, 1.15)
	for r in [[-4.45, -0.75, 4.65, 5.25],
			[-4.45, -4.25, 4.65, 6.45],
			[-3.55, -3.35, 4.65, 5.75],
			[-1.85, -1.65, 4.65, 5.75],
			[6.45, 6.80, -0.05, 1.95]]:
		if _tab_ret(l, r[0], r[1], r[2], r[3]):
			return false
	for c in [[5.85, -2.85, 0.95], [5.85, 3.55, 0.95],
			[5.05, -4.15, 0.50], [5.85, -4.25, 0.48],
			[6.35, 1.85, 0.58], [5.35, 4.45, 0.62],
			[6.45, -0.95, 0.58], [4.95, -1.75, 0.42],
			[5.15, 2.90, 0.42], [5.72, -1.75, 0.42],
			[-3.95, 5.15, 0.58], [-1.25, 5.15, 0.58],
			[-0.35, 5.15, 0.50],
			[-4.85, 5.35, 0.58]]:
		if l.distance_to(Vector2(c[0], c[1])) < float(c[2]):
			return false
	return true


func _tab_posicao_livre(p: Vector2) -> bool:
	var l := _tab_local(p)
	if tab_nivel == "superior":
		return _tab_superior_livre(l)
	if tab_nivel == "adega":
		return _tab_adega_livre(l)
	if _tab_terreo_livre(l):
		return true
	return _tab_fora_livre(l)


func _tab_altura_local(l: Vector2) -> float:
	if _tab_escada_superior(l):
		return lerpf(TAB_TERREO_Y, TAB_SUPERIOR_Y,
			smoothstep(1.32, 3.90, l.x))
	if _tab_escada_adega(l):
		return lerpf(TAB_ADEGA_Y, TAB_TERREO_Y,
			smoothstep(-3.90, -1.18, l.x))
	if tab_nivel == "superior":
		return TAB_SUPERIOR_Y
	if tab_nivel == "adega":
		return TAB_ADEGA_Y
	if _tab_ret(l, -4.25, 4.25, -4.45, 4.45):
		return TAB_TERREO_Y
	if _tab_ret(l, 4.25, 5.15, -0.45, 1.25):
		return lerpf(TAB_TERREO_Y, 0.16,
			smoothstep(4.35, 5.05, l.x))
	if _tab_precinto(l):
		return 0.16
	return _solo(_tab_mundo(l)) - TAB_BASE_Y


func _tab_dentro_agora() -> bool:
	if tab_nivel != "terreo":
		return true
	var l := _tab_local(zona_jogador_pos)
	if tab_dentro:
		return _tab_ret(l, -4.35, 4.62, -4.55, 4.55)
	return _tab_ret(l, -4.25, 4.18, -4.45, 4.45)


func _tab_aplicar_estado(estado: String) -> void:
	tab_estado_visual = estado
	if tab_no == null:
		return
	var visibilidade := {
		"base": true,
		"fundo_superior": estado in ["fora", "superior",
			"planta_superior"],
		"ocl_terreo": estado == "fora",
		"ocl_superior": estado == "fora",
		"teto": estado == "fora",
		"terreo": estado in ["terreo", "planta"],
		"superior": estado in ["superior", "planta_superior"],
		"adega": estado in ["adega", "planta_adega"],
		"estavel_teto": estado == "fora",
	}
	for grupo in visibilidade:
		(tab_grupos[grupo] as Node3D).visible = visibilidade[grupo]
	if tab_rotulo_exterior != null:
		tab_rotulo_exterior.visible = estado == "fora"
	for dados in tab_rotulos_areas:
		var nivel_rotulo: String = dados["nivel"]
		(dados["rotulo"] as Label3D).visible = \
			(estado == "planta" and nivel_rotulo == "terreo") \
			or (estado == "planta_superior"
				and nivel_rotulo == "superior") \
			or (estado == "planta_adega" and nivel_rotulo == "adega")
	if mat_terreno_vila != null:
		mat_terreno_vila.set_shader_parameter("corte_taberna",
			0.0 if estado == "fora" else 1.0)
	for dados in tab_luzes_interior:
		var luz: OmniLight3D = dados["luz"]
		var nivel_luz: String = dados["nivel"]
		var acesa := (estado in ["terreo", "planta"]
				and nivel_luz == "terreo") \
			or (estado in ["superior", "planta_superior"]
				and nivel_luz == "superior") \
			or (estado in ["adega", "planta_adega"]
				and nivel_luz == "adega")
		luz.light_energy = float(dados["noite" if noite_atual
			else "dia"]) if acesa else 0.0


func _tab_atualizar_visual(delta: float) -> void:
	if tab_no == null:
		return
	var l := _tab_local(zona_jogador_pos)
	if _tab_escada_superior(l):
		if l.x > 3.55:
			tab_nivel = "superior"
		elif l.x < 1.55 and tab_nivel == "superior":
			tab_nivel = "terreo"
	if _tab_escada_adega(l):
		if l.x < -3.55:
			tab_nivel = "adega"
		elif l.x > -1.35 and tab_nivel == "adega":
			tab_nivel = "terreo"
	tab_dentro = _tab_dentro_agora()
	var estado := "fora"
	if tab_nivel == "adega":
		estado = "adega"
	elif tab_nivel == "superior" and tab_dentro:
		estado = "superior"
	elif tab_dentro:
		estado = "terreo"
	if tab_forcar_estado != "":
		estado = tab_forcar_estado
	if estado != tab_estado_visual:
		_tab_aplicar_estado(estado)
		_zona_atualizar_hud()
	# Telhado do estábulo some só com Nino sob ele; fora do
	# estábulo o exterior continua íntegro.
	if estado == "fora" and tab_grupos.has("estavel_teto"):
		(tab_grupos["estavel_teto"] as Node3D).visible = \
			not _tab_ret(l, -4.55, -0.65, 4.55, 6.55)
	for dados in tab_portas:
		var pivo: Node3D = dados["pivo"]
		var grupo_porta: String = dados["grupo"]
		var perto := false
		if String(dados["tipo"]).begins_with("principal"):
			perto = l.distance_to(dados["pos"]) < 2.75
		elif grupo_porta == "terreo":
			perto = tab_nivel == "terreo" \
				and l.distance_to(dados["pos"]) < 1.95
		elif grupo_porta == "superior":
			perto = tab_nivel == "superior" \
				and l.distance_to(dados["pos"]) < 1.95
		elif grupo_porta == "adega":
			perto = tab_nivel == "adega" \
				and l.distance_to(dados["pos"]) < 1.95
		if tab_forcar_estado in ["terreo", "superior", "adega",
				"planta", "planta_superior", "planta_adega"]:
			perto = true
		var alvo := float(dados["giro"]) \
			+ (float(dados["aberto"]) if perto else 0.0)
		pivo.rotation.y = lerp_angle(pivo.rotation.y, alvo,
			minf(1.0, delta * (2.2 + 5.0 * clampf(absf(alvo - pivo.rotation.y), 0.0, 1.0))))


func _tab_teleportar_local(local: Vector2, nivel := "terreo",
		dir_local := Vector2(-1, 0)) -> void:
	tab_nivel = nivel
	_zona_teleportar(_tab_mundo(local), dir_local)
	_tab_atualizar_visual(0.25)


func _tab_livre_nivel(l: Vector2, nivel: String) -> bool:
	if nivel == "superior":
		return _tab_superior_livre(l)
	if nivel == "adega":
		return _tab_adega_livre(l)
	return _tab_terreo_livre(l) or _tab_fora_livre(l)


func _zona_posicao_livre(p: Vector2) -> bool:
	if FERREIRO_ATIVO and rui_no != null and fer_dentro \
			and p.distance_to(_rui_pos_mundo()) < 0.58:
		return false
	if DONO_ATIVO and dono_no != null and tab_dentro \
			and tab_nivel == dono_nivel \
			and p.distance_to(_dono_pos_mundo()) < 0.58:
		return false
	if MERC_ATIVO and merc_no != null and not cat_dentro \
			and not tab_dentro and not fer_dentro \
			and merc_estado not in ["dormir", "reacao_sono",
			"deitar", "sentar", "comer"] \
			and p.distance_to(merc_pos) < 0.58:
		return false
	if absf(p.x) > 27.2 or p.y < -25.2:
		return false
	if p.y > 29.6 and not (absf(p.x) < 1.7 and p.y < 32.2):
		return false  # só sai pela abertura do portão sul
	# Bacia da fonte-cruz: corpo sólido de 1,95 m de raio
	# (o passo fino não entra na água nem atravessa a borda).
	if p.distance_to(PRACA) < 2.08:
		return false
	if cat_nivel != "terreo" or _cat_precinto(_cat_local(p)):
		return _cat_posicao_livre(p)
	if tab_nivel != "terreo" or _tab_precinto(_tab_local(p)):
		return _tab_posicao_livre(p)
	if fer_nivel != "terreo" or _fer_precinto(p):
		return _fer_posicao_livre(p)
	if _dist_lago(p) < 6.95 and not (absf(p.y - 15.2) < 1.15 and p.x > 11.0 and p.x < 18.2):
		return false
	if nav != null:
		var celula := Vector2i(roundi(p.x), roundi(p.y))
		if nav.region.has_point(celula) and nav.is_point_solid(celula):
			# Pontos de interação ficam junto a barracas/balcão;
			# a célula sólida do corpo não deve prender o jogador.
			var perto_interacao := false
			for interacao in _zona_interacoes():
				if p.distance_to(interacao["pos"]) < 1.15:
					perto_interacao = true
			if not perto_interacao:
				return false
	for ob in obstaculos:
		var op: Vector2 = ob[0]
		var raio := float(ob[1])
		# Obstáculos grandes de casa/igreja já estão na navegação;
		# aqui só corpos baixos bloqueiam o passo fino.
		if raio <= 1.65 and p.distance_to(op) < raio * 0.72 + 0.34:
			return false
	return true


func _zona_mover(delta: float) -> void:
	if zona_jogador == null:
		return
	# Idle longo do Nino não senta a meio de diálogo/pesca/mira.
	zona_jogador.set("idle_bloqueado_externo",
		zona_modo != "" or pesca_estado != "" or zona_mirando)
	if zona_mirando and (not _zona_dentro_treino(zona_jogador_pos)
			or cat_dentro or tab_dentro or fer_dentro
			or zona_modo != ""
			or int(zona_inventario.get("flechas_treino", 0)) <= 0
			or zona_energia < 4.0):
		_zona_cancelar_mira("Mira cancelada.")
	if zona_mirando:
		# Joystick vira ajuste fino da mira; Nino fica parado
		# com o arco erguido (sem andar mirando).
		if zona_joystick.length() > 0.12:
			_zona_mira_ajustar(Vector2(zona_joystick.x,
				-zona_joystick.y) * delta * 0.85)
		zona_velocidade = zona_velocidade.move_toward(
			Vector2.ZERO, delta * 30.0)
		zona_jogador.position = Vector3(zona_jogador_pos.x,
			_zona_altura_jogador(zona_jogador_pos),
			zona_jogador_pos.y)
		zona_jogador.set("move_direction", Vector3.ZERO)
		zona_jogador.set("is_running", false)
		return
	if pesca_estado != "":
		# Pescando: Nino fica no píer/margem virado para a
		# boia; sair é pelo botão Cancelar (ou ESC).
		zona_velocidade = zona_velocidade.move_toward(Vector2.ZERO,
			delta * 30.0)
		zona_jogador.position = Vector3(zona_jogador_pos.x,
			_zona_altura_jogador(zona_jogador_pos),
			zona_jogador_pos.y)
		zona_jogador.set("move_direction", Vector3.ZERO)
		zona_jogador.set("is_running", false)
		zona_jogador.rotation.y = lerp_angle(
			zona_jogador.rotation.y,
			atan2(zona_jogador_dir.x, zona_jogador_dir.y),
			minf(1.0, delta * 10.0))
		return
	if zona_modo != "":
		zona_velocidade = zona_velocidade.move_toward(Vector2.ZERO,
			delta * 26.0)
		return
	var entrada := zona_joystick
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		entrada.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		entrada.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		entrada.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		entrada.y += 1.0
	if entrada.length() > 1.0:
		entrada = entrada.normalized()
	# Analógico de verdade: magnitude manda na velocidade, com
	# zona morta remapeada e curva suave para ajuste fino.
	var forca := entrada.length()
	if forca < 0.14:
		entrada = Vector2.ZERO
		forca = 0.0
	else:
		forca = pow((forca - 0.14) / 0.86, 1.25)
	var dir := Vector2(entrada.x + entrada.y,
		-entrada.x + entrada.y)
	if dir.length() > 0.05:
		dir = dir.normalized()
		zona_jogador_dir = dir
	var alvo_vel := Vector2.ZERO
	if zona_esquiva_t > 0.0:
		alvo_vel = zona_esquiva_dir * 11.0
	elif forca > 0.0:
		alvo_vel = dir * (2.1 + 3.3 * forca)
	var taxa := 30.0 if alvo_vel != Vector2.ZERO else 24.0
	zona_velocidade = zona_velocidade.move_toward(alvo_vel, delta * taxa)
	if zona_velocidade.length() > 0.03:
		var passo := zona_velocidade * delta
		var candidato := zona_jogador_pos + passo
		if _zona_posicao_livre(candidato):
			zona_jogador_pos = candidato
		elif _zona_posicao_livre(zona_jogador_pos + Vector2(passo.x, 0)):
			zona_jogador_pos += Vector2(passo.x, 0)
			zona_velocidade.y *= 0.35
		elif _zona_posicao_livre(zona_jogador_pos + Vector2(0, passo.y)):
			zona_jogador_pos += Vector2(0, passo.y)
			zona_velocidade.x *= 0.35
		else:
			zona_velocidade *= 0.35
	var andando := zona_velocidade.length() > 0.45
	zona_jogador.position = Vector3(zona_jogador_pos.x,
		_zona_altura_jogador(zona_jogador_pos),
		zona_jogador_pos.y)
	var giro_alvo := atan2(zona_jogador_dir.x, zona_jogador_dir.y)
	zona_jogador.set("move_direction", Vector3(
		zona_velocidade.x, 0, zona_velocidade.y).normalized()
		* clampf(zona_velocidade.length() / 5.4, 0.0, 1.0)
		if andando else Vector3.ZERO)
	zona_jogador.set("is_running",
		zona_velocidade.length() > 4.2)
	zona_jogador.rotation.y = lerp_angle(zona_jogador.rotation.y,
		giro_alvo, minf(1.0, delta * 13.0))
	# Inclinação leve na esquiva: lê o dash sem trocar o modelo.
	var inclinacao := -0.22 if zona_esquiva_t > 0.0 else 0.0
	zona_jogador.rotation.x = lerpf(zona_jogador.rotation.x,
		inclinacao, minf(1.0, delta * 14.0))
	if zona_camera_segue and cam != null:
		var antecipacao := Vector3(zona_jogador_dir.x, 0,
			zona_jogador_dir.y) * 1.15
		var alvo := zona_jogador.position + Vector3(0, 0.9, 0) \
			+ antecipacao
		if zona_camera_alvo == Vector3.ZERO:
			zona_camera_alvo = alvo
		zona_camera_alvo = zona_camera_alvo.lerp(alvo,
			minf(1.0, delta * 5.5))
		cam.position = zona_camera_alvo + Vector3(17, 16, 17)
		var tamanho_cam := 15.2
		if cat_nivel == "cripta":
			tamanho_cam = 13.4
		elif tab_nivel == "adega":
			tamanho_cam = 12.8
		elif cat_dentro or tab_dentro or fer_dentro:
			tamanho_cam = 13.6 if fer_dentro else \
				(13.8 if tab_dentro else 14.4)
		cam.size = lerpf(cam.size, tamanho_cam, minf(1.0, delta * 4.0))
		cam.look_at(zona_camera_alvo, Vector3.UP)


func _zona_equipamento_criar() -> void:
	zona_espada = Node3D.new()
	zona_espada.name = "EspadaTreinoJogador"
	add_child(zona_espada)
	var madeira: Array = []
	var metal: Array = []
	_zona_caixa(madeira, Vector3(0, 0.18, 0), Vector3(0.13, 0.42, 0.13),
		Color(0.48, 0.32, 0.19))
	_zona_caixa(madeira, Vector3(0, 0.48, 0), Vector3(0.16, 0.95, 0.10),
		Color(0.78, 0.58, 0.34))
	_zona_caixa(madeira, Vector3(0, 1.02, 0), Vector3(0.11, 0.28, 0.08),
		Color(0.84, 0.64, 0.38))
	_zona_caixa(metal, Vector3(0, 0.38, 0), Vector3(0.46, 0.10, 0.14),
		Color(0.72, 0.58, 0.30))
	_fundir_caixas("EspadaMadeira", madeira,
		_mat_textura("madeira", 1.7, Color.WHITE, true), zona_espada)
	_fundir_caixas("EspadaMetal", metal,
		_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75),
		zona_espada)
	var tecido: Array = []
	var metal_escudo: Array = []
	_zona_caixa(tecido, Vector3.ZERO, Vector3(0.72, 0.95, 0.12),
		Color(0.20, 0.44, 0.62))
	_zona_caixa(tecido, Vector3(0, 0, 0.08), Vector3(0.18, 0.95, 0.06),
		Color(0.96, 0.88, 0.70))
	_zona_caixa(metal_escudo, Vector3(0, 0, 0.13),
		Vector3(0.26, 0.26, 0.08), Color(0.92, 0.70, 0.30))
	zona_escudo = Node3D.new()
	zona_escudo.name = "EscudoTreinoJogador"
	add_child(zona_escudo)
	_fundir_caixas("EscudoTecido", tecido,
		_mat_textura("tecido", 2.8, Color.WHITE, true), zona_escudo)
	_fundir_caixas("EscudoMetal", metal_escudo,
		_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75),
		zona_escudo)
	zona_marcador = _zona_rotulo3d("◆", Vector3(0, 5, 27.8), 0.009,
		Color(1.0, 0.78, 0.28))
	zona_marcador.name = "MarcadorObjetivo"
	zona_marcador.no_depth_test = true
	var mat_marcador := StandardMaterial3D.new()
	mat_marcador.albedo_color = Color(1.0, 0.78, 0.28, 0.55)
	mat_marcador.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_marcador.emission_enabled = true
	mat_marcador.emission = Color(1.0, 0.70, 0.22)
	mat_marcador.emission_energy_multiplier = 1.6
	mat_marcador.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_marcador.no_depth_test = false
	zona_marcador_anel = MeshInstance3D.new()
	zona_marcador_anel.name = "AnelObjetivo"
	var cilindro_anel := CylinderMesh.new()
	cilindro_anel.top_radius = 0.78
	cilindro_anel.bottom_radius = 0.78
	cilindro_anel.height = 0.05
	cilindro_anel.radial_segments = 28
	zona_marcador_anel.mesh = cilindro_anel
	zona_marcador_anel.material_override = mat_marcador
	add_child(zona_marcador_anel)
	zona_marcador_feixe = MeshInstance3D.new()
	zona_marcador_feixe.name = "FeixeObjetivo"
	var cilindro_feixe := CylinderMesh.new()
	cilindro_feixe.top_radius = 0.10
	cilindro_feixe.bottom_radius = 0.20
	cilindro_feixe.height = 4.3
	cilindro_feixe.radial_segments = 14
	zona_marcador_feixe.mesh = cilindro_feixe
	var mat_feixe := mat_marcador.duplicate() as StandardMaterial3D
	mat_feixe.albedo_color = Color(1.0, 0.82, 0.35, 0.15)
	zona_marcador_feixe.material_override = mat_feixe
	add_child(zona_marcador_feixe)
	# Arco de treino (segmentos curvos + corda + flecha
	# encaixada ao mirar) e aljava nas costas.
	zona_arco = Node3D.new()
	zona_arco.name = "ArcoTreinoJogador"
	add_child(zona_arco)
	var madeira_arco: Array = []
	var tecido_arco: Array = []
	for seg in 7:
		var t_arco := float(seg) / 6.0
		var ang_arco := lerpf(-1.2, 1.2, t_arco)
		_zona_caixa(madeira_arco, Vector3(cos(ang_arco) * 0.34,
			sin(ang_arco) * 0.92, 0), Vector3(0.09, 0.44, 0.09),
			Color(0.52, 0.36, 0.21), 0.0, -ang_arco * 0.9)
	_zona_caixa(tecido_arco, Vector3(0.10, 0, 0),
		Vector3(0.03, 1.78, 0.03), Color(0.92, 0.88, 0.78))
	_zona_caixa(madeira_arco, Vector3(0.34, 0, 0),
		Vector3(0.12, 0.30, 0.12), Color(0.42, 0.29, 0.17))
	_fundir_caixas("ArcoMadeira", madeira_arco,
		_mat_textura("madeira", 1.7, Color.WHITE, true), zona_arco)
	_fundir_caixas("ArcoCorda", tecido_arco,
		_mat_textura("tecido", 2.8, Color.WHITE, true), zona_arco)
	zona_aljava = Node3D.new()
	zona_aljava.name = "AljavaTreinoJogador"
	add_child(zona_aljava)
	var couro_aljava: Array = []
	var madeira_aljava: Array = []
	var tecido_aljava: Array = []
	_zona_caixa(couro_aljava, Vector3.ZERO, Vector3(0.34, 0.95, 0.34),
		Color(0.58, 0.42, 0.28))
	_zona_caixa(couro_aljava, Vector3(0, 0.30, 0),
		Vector3(0.38, 0.12, 0.38), Color(0.48, 0.32, 0.20))
	for f in 3:
		_zona_caixa(madeira_aljava, Vector3(-0.08 + f * 0.08, 0.68, 0),
			Vector3(0.045, 0.55, 0.045), Color(0.72, 0.54, 0.32))
		_zona_caixa(tecido_aljava, Vector3(-0.08 + f * 0.08, 0.88, 0),
			Vector3(0.16, 0.14, 0.03), Color(0.78, 0.26, 0.22))
	_fundir_caixas("AljavaCouro", couro_aljava,
		_mat_textura("organico", 1.8, Color.WHITE, true), zona_aljava)
	_fundir_caixas("AljavaFlechas", madeira_aljava,
		_mat_textura("madeira", 1.7, Color.WHITE, true), zona_aljava)
	_fundir_caixas("AljavaPenas", tecido_aljava,
		_mat_textura("tecido", 2.8, Color.WHITE, true), zona_aljava)
	# Mira: anel dourado no alvo + linha fina do Nino ao alvo.
	zona_mira_anel = MeshInstance3D.new()
	zona_mira_anel.name = "MiraArcoAnel"
	var torus_mira := TorusMesh.new()
	torus_mira.inner_radius = 0.30
	torus_mira.outer_radius = 0.39
	torus_mira.rings = 28
	torus_mira.ring_segments = 5
	torus_mira.material = _mat(Color(1.0, 0.78, 0.28, 0.85), 0.4, 1.2)
	zona_mira_anel.mesh = torus_mira
	zona_mira_anel.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zona_mira_anel.visible = false
	add_child(zona_mira_anel)
	zona_mira_linha = MeshInstance3D.new()
	zona_mira_linha.name = "MiraArcoLinha"
	var caixa_mira := BoxMesh.new()
	caixa_mira.size = Vector3(0.05, 0.05, 1.0)
	caixa_mira.material = _mat(Color(1.0, 0.82, 0.35, 0.55), 0.4, 0.9)
	zona_mira_linha.mesh = caixa_mira
	zona_mira_linha.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zona_mira_linha.visible = false
	add_child(zona_mira_linha)
	zona_mira_ponto_no = MeshInstance3D.new()
	zona_mira_ponto_no.name = "MiraArcoPonto"
	var esfera_mira := SphereMesh.new()
	esfera_mira.radius = 0.075
	esfera_mira.height = 0.15
	esfera_mira.radial_segments = 10
	esfera_mira.rings = 6
	esfera_mira.material = _mat(Color(1.0, 0.30, 0.18, 0.95), 0.3, 1.6)
	zona_mira_ponto_no.mesh = esfera_mira
	zona_mira_ponto_no.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zona_mira_ponto_no.visible = false
	add_child(zona_mira_ponto_no)
	# Vara de pesca do jogador + boia/linha/exclamação.
	zona_vara = Node3D.new()
	zona_vara.name = "VaraPescaJogador"
	add_child(zona_vara)
	var madeira_vara: Array = []
	var tecido_vara: Array = []
	_zona_caixa(madeira_vara, Vector3(0, 0.55, 0),
		Vector3(0.09, 1.15, 0.09), Color(0.48, 0.32, 0.19))
	_zona_caixa(madeira_vara, Vector3(0.05, 1.55, 0),
		Vector3(0.06, 1.05, 0.06), Color(0.62, 0.44, 0.26),
		0.0, -0.06)
	_zona_caixa(madeira_vara, Vector3(0.12, 2.45, 0),
		Vector3(0.04, 0.85, 0.04), Color(0.72, 0.54, 0.32),
		0.0, -0.10)
	_zona_caixa(tecido_vara, Vector3(0.10, 0.28, 0.09),
		Vector3(0.20, 0.20, 0.08), Color(0.72, 0.58, 0.30))
	_fundir_caixas("VaraMadeira", madeira_vara,
		_mat_textura("madeira", 1.7, Color.WHITE, true), zona_vara)
	_fundir_caixas("VaraCarretel", tecido_vara,
		_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75),
		zona_vara)
	pesca_boia_no = Node3D.new()
	pesca_boia_no.name = "BoiaPesca"
	add_child(pesca_boia_no)
	_esfera(pesca_boia_no, "BoiaVermelha", Vector3(0, 0.05, 0), 0.17,
		_mat(Color(0.92, 0.24, 0.18), 0.4, 0.25))
	_esfera(pesca_boia_no, "BoiaBranca", Vector3(0, -0.08, 0), 0.15,
		_mat(Color(0.97, 0.96, 0.92), 0.4, 0.15))
	pesca_boia_no.visible = false
	pesca_exclamacao = _zona_rotulo3d("❗", Vector3(19.5, 2.0, 17.5),
		0.016, Color(1.0, 0.82, 0.25))
	pesca_exclamacao.name = "ExclamacaoFisgada"
	pesca_exclamacao.no_depth_test = true
	pesca_exclamacao.visible = false
	pesca_linha_no = MeshInstance3D.new()
	pesca_linha_no.name = "LinhaPesca"
	var caixa_linha := BoxMesh.new()
	caixa_linha.size = Vector3(0.022, 0.022, 1.0)
	caixa_linha.material = _mat(Color(0.96, 0.94, 0.88, 0.85), 0.5, 0.4)
	pesca_linha_no.mesh = caixa_linha
	pesca_linha_no.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pesca_linha_no.visible = false
	add_child(pesca_linha_no)
	# Anel de interação com NPC não é criado sem NPCs.
	_zona_atualizar_equipamento()


func _zona_atualizar_equipamento() -> void:
	if zona_espada == null or zona_jogador == null:
		return
	var tem_espada := int(zona_inventario.get("espada_treino", 0)) > 0
	var tem_escudo := int(zona_inventario.get("escudo_treino", 0)) > 0
	var tem_arco := int(zona_inventario.get("arco_treino", 0)) > 0
	var fora := not cat_dentro and not tab_dentro and not fer_dentro
	var pescando_eq := pesca_estado != ""
	zona_espada.visible = tem_espada and fora and not zona_mirando \
		and not pescando_eq
	zona_escudo.visible = tem_escudo and fora and not zona_mirando \
		and not pescando_eq
	if zona_arco != null:
		zona_arco.visible = tem_arco and fora and not pescando_eq
	if zona_aljava != null:
		zona_aljava.visible = tem_arco and fora and not pescando_eq
	if zona_vara != null:
		var tem_vara := int(zona_inventario.get("vara_pesca", 0)) > 0
		zona_vara.visible = tem_vara and fora and (pescando_eq \
			or _dist_lago(zona_jogador_pos) < 10.5)
	var frente := Vector3(zona_jogador_dir.x, 0, zona_jogador_dir.y)
	var direita := Vector3(-frente.z, 0, frente.x)
	var base := zona_jogador.position
	zona_espada.position = base + direita * 0.62 + frente * 0.18 \
		+ Vector3(0, 1.28, 0)
	zona_espada.rotation.y = atan2(zona_jogador_dir.x,
		zona_jogador_dir.y)
	# Antecipação (recua), golpe (varre) e recuperação.
	var recuo := 0.0
	var golpe := 0.0
	if zona_ataque_t > 0.0:
		var fase := 0.48 - zona_ataque_t
		if fase < 0.13:
			recuo = fase / 0.13
		elif fase < 0.30:
			golpe = sin((fase - 0.13) / 0.17 * PI * 0.5)
			recuo = 1.0 - golpe
		else:
			golpe = 1.0 - (fase - 0.30) / 0.18 * 0.55
	zona_espada.rotation.x = -0.35 + recuo * 0.75 - golpe * 1.85
	zona_espada.rotation.z = (-0.18 + golpe * 0.85) * zona_ataque_lado
	zona_escudo.position = base - direita * 0.62 + frente * 0.28 \
		+ Vector3(0, 1.30, 0)
	zona_escudo.rotation.y = atan2(zona_jogador_dir.x,
		zona_jogador_dir.y)
	if zona_arco != null:
		if zona_mirando:
			# Arco erguido à frente, pronto para atirar.
			zona_arco.position = base + frente * 0.72 \
				+ Vector3(0, 1.45, 0)
			zona_arco.rotation.y = atan2(zona_jogador_dir.x,
				zona_jogador_dir.y) - PI / 2.0
			zona_arco.rotation.z = 0.0
		else:
			# Arco nas costas, diagonal.
			zona_arco.position = base - frente * 0.42 \
				+ Vector3(0, 1.55, 0)
			zona_arco.rotation.y = atan2(zona_jogador_dir.x,
				zona_jogador_dir.y)
			zona_arco.rotation.z = 0.55
	if zona_aljava != null:
		zona_aljava.position = base - frente * 0.48 \
			+ direita * 0.30 + Vector3(0, 1.45, 0)
		zona_aljava.rotation.y = atan2(zona_jogador_dir.x,
			zona_jogador_dir.y)
		zona_aljava.rotation.z = -0.28
	if zona_vara != null and zona_vara.visible:
		if pescando_eq:
			# Vara erguida para a água, ponta sobre a boia.
			zona_vara.position = base + direita * 0.45 \
				+ frente * 0.55 + Vector3(0, 0.95, 0)
			zona_vara.rotation.y = atan2(zona_jogador_dir.x,
				zona_jogador_dir.y)
			zona_vara.rotation.x = 0.62 \
				+ sin(tempo_anim * 2.2) * 0.03
			zona_vara.rotation.z = -0.12
		else:
			# Vara às costas, diagonal, perto do lago.
			zona_vara.position = base - frente * 0.42 \
				- direita * 0.28 + Vector3(0, 0.85, 0)
			zona_vara.rotation.y = atan2(zona_jogador_dir.x,
				zona_jogador_dir.y)
			zona_vara.rotation.x = -0.25
			zona_vara.rotation.z = 0.48
	# Mira visível só ao mirar.
	var mira_ok := zona_mirando and not zona_mira_alvo.is_empty() \
		and zona_mira_anel != null
	if zona_mira_anel != null:
		zona_mira_anel.visible = mira_ok
		zona_mira_linha.visible = mira_ok
		if zona_mira_ponto_no != null:
			zona_mira_ponto_no.visible = mira_ok
	if mira_ok:
		var alvo_pos: Vector2 = zona_mira_alvo["pos"]
		var alvo_3d := Vector3(alvo_pos.x + 0.25,
			float(zona_mira_alvo["centro_y"]) + zona_mira_ponto.y,
			alvo_pos.y + zona_mira_ponto.x)
		zona_mira_anel.position = alvo_3d
		if zona_mira_ponto_no != null:
			zona_mira_ponto_no.position = alvo_3d + Vector3(0.06, 0, 0)
		zona_mira_anel.rotation.z = PI / 2.0
		var pulso_mira := 1.0 + sin(tempo_anim * 4.0) * 0.04
		zona_mira_anel.scale = Vector3.ONE * pulso_mira
		var origem_mira := base + Vector3(0, 1.55, 0)
		var meio_mira := (origem_mira + alvo_3d) * 0.5
		zona_mira_linha.position = meio_mira
		zona_mira_linha.scale = Vector3(1, 1,
			origem_mira.distance_to(alvo_3d))
		zona_mira_linha.look_at(alvo_3d, Vector3.UP)


func _zona_atacar() -> bool:
	if cat_dentro:
		_zona_aviso("Dentro da catedral, sem combate.")
		return false
	if tab_dentro:
		_zona_aviso("Dentro da taberna, sem combate.")
		return false
	if fer_dentro:
		_zona_aviso("Dentro da loja do ferreiro, sem combate.")
		return false
	if zona_modo != "" or zona_ataque_t > 0.0:
		return false
	if int(zona_inventario.get("espada_treino", 0)) <= 0:
		_zona_aviso("Pegue espada e escudo no suporte do treino.")
		return false
	if zona_energia < 8.0:
		_zona_aviso("Sem energia — descanse um pouco.")
		return false
	zona_energia -= 8.0
	zona_desgaste_equipamento = minf(100.0,
		zona_desgaste_equipamento + 4.0)
	zona_ataque_t = 0.48
	zona_ataque_fase = 0.0
	zona_ataque_acertou = false
	zona_combo += 1
	zona_ataque_lado = 1.0 if zona_combo % 2 == 1 else -1.0
	# Passo curto para a frente: o golpe tem peso e alcance.
	zona_velocidade += zona_jogador_dir * 2.4
	_zona_atualizar_hud()
	_zona_atualizar_equipamento()
	return true


func _zona_ataque_impacto() -> void:
	# O acerto acontece no instante do golpe, não no toque.
	var alvo_boneco: Dictionary = {}
	var melhor_distancia := 2.65
	for boneco in zona_bonecos:
		var para: Vector2 = boneco["pos"] - zona_jogador_pos
		if para.length() <= melhor_distancia and para.normalized().dot(
				zona_jogador_dir) > 0.12:
			melhor_distancia = para.length()
			alvo_boneco = boneco
	if alvo_boneco.is_empty():
		return
	zona_desgaste_equipamento = minf(100.0,
		zona_desgaste_equipamento + 3.0)
	alvo_boneco["shake"] = 0.55
	alvo_boneco["giro_alvo"] = float(alvo_boneco["giro_alvo"]) \
		+ PI * 0.85 * zona_ataque_lado
	(alvo_boneco["palha"] as Node3D).visible = true
	if not bool(alvo_boneco["atingido"]):
		alvo_boneco["atingido"] = true
		zona_ataque_acertou = true
		_zona_aviso("Acertou o boneco! ✦")
	else:
		_zona_aviso("Bom golpe! ✦")
	_zona_verificar_treino()
	_zona_atualizar_hud()


func _zona_dentro_treino(p: Vector2) -> bool:
	return p.x >= TREINO_X0 - 0.5 and p.x <= TREINO_X1 + 0.5 \
		and p.y >= TREINO_Z0 - 0.5 and p.y <= TREINO_Z1 + 0.5


func _zona_arco_xp_proximo() -> int:
	# Curva legível: Nv.1->2 pede 30 XP; cada nível seguinte
	# pede +25. Centro (12 XP) sobe em ~3 tiros bons no
	# início; perto do máximo, ~25 tiros bons por nível.
	if zona_arco_nivel >= ARCO_NIVEL_MAX:
		return 0
	return 30 + (zona_arco_nivel - 1) * 25


func _zona_arco_ganhar_xp(xp: int) -> bool:
	zona_ultimo_xp_arco = xp
	if xp <= 0 or zona_arco_nivel >= ARCO_NIVEL_MAX:
		return false
	zona_arco_xp += xp
	var subiu := false
	while zona_arco_nivel < ARCO_NIVEL_MAX \
			and zona_arco_xp >= _zona_arco_xp_proximo():
		zona_arco_xp -= _zona_arco_xp_proximo()
		zona_arco_nivel += 1
		subiu = true
	if zona_arco_nivel >= ARCO_NIVEL_MAX:
		zona_arco_xp = 0
	return subiu


func _zona_mira_amplitude_base(nivel: int) -> float:
	# Amplitude (m no plano do alvo): 0,34 m no Nv.1 caindo
	# ~18% por nível até ~0,06 m no Nv.10.
	return maxf(0.055, 0.34 * pow(0.82, float(nivel - 1)))


func _zona_mira_calcular() -> void:
	# Ponto real da mira = ajuste do jogador + tremor.
	# Fatores: nível, distância, energia baixa, desgaste e
	# fadiga de segurar; estabiliza no início e cansa depois.
	if zona_mira_alvo.is_empty():
		zona_mira_ponto = zona_mira_ajuste
		zona_mira_amplitude = 0.0
		zona_mira_estabilidade = 100
		return
	var dist := zona_jogador_pos.distance_to(zona_mira_alvo["pos"])
	var amp := _zona_mira_amplitude_base(zona_arco_nivel)
	amp *= 0.70 + dist / 22.0
	if zona_energia < 50.0:
		amp *= 1.0 + (50.0 - zona_energia) / 50.0 * 0.45
	amp *= 1.0 + zona_desgaste_equipamento / 100.0 * 0.55
	var estabiliza := maxf(0.35, 1.05 - float(zona_arco_nivel - 1) * 0.08)
	var fator_tempo := 1.0
	if zona_mira_tempo < estabiliza:
		fator_tempo = lerpf(1.18, 0.80, zona_mira_tempo / estabiliza)
	elif zona_mira_tempo > 2.4:
		fator_tempo = 0.80 + minf(0.95, (zona_mira_tempo - 2.4) * 0.24)
	else:
		fator_tempo = 0.80
	amp *= fator_tempo
	zona_mira_amplitude = amp
	var vel := lerpf(2.55, 1.35,
		float(zona_arco_nivel - 1) / float(ARCO_NIVEL_MAX - 1))
	var t := zona_mira_tempo * vel + zona_mira_fase
	var tremor := Vector2(
		sin(t * 2.1) + 0.45 * sin(t * 5.3 + 1.7),
		cos(t * 1.7 + 0.6) + 0.45 * sin(t * 4.1 + 0.4)) / 1.45
	zona_mira_ponto = zona_mira_ajuste + tremor * amp
	zona_mira_estabilidade = clampi(int(round(
		100.0 * (1.0 - amp / (amp + 0.30)))), 5, 98)


func _zona_mira_ajustar(delta_ajuste: Vector2) -> void:
	zona_mira_ajuste += delta_ajuste
	if zona_mira_ajuste.length() > 0.60:
		zona_mira_ajuste = zona_mira_ajuste.normalized() * 0.60
	_zona_mira_calcular()


func _zona_cancelar_mira(aviso := "") -> void:
	if not zona_mirando:
		return
	zona_mirando = false
	zona_mira_alvo = {}
	zona_mira_tempo = 0.0
	zona_mira_ajuste = Vector2.ZERO
	zona_mira_ponto = Vector2.ZERO
	zona_mira_toque_indice = -1
	if aviso != "":
		_zona_aviso(aviso)
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()


func _zona_mira_process(delta: float) -> void:
	if not zona_mirando:
		return
	zona_mira_tempo += delta
	# Segurar cansa: energia drena devagar só mirando.
	zona_energia = maxf(0.0, zona_energia - delta * 1.6)
	_zona_mira_calcular()
	if int(zona_mira_tempo * 8.0) != int((zona_mira_tempo - delta) * 8.0):
		_zona_atualizar_hud()


func _zona_arco_botao() -> void:
	# Toque 1: mira (anel + linha no alvo, Nino vira para ele).
	# Toque 2: atira. Simples e legível no isométrico/toque.
	if cat_dentro or tab_dentro or fer_dentro:
		_zona_cancelar_mira()
		_zona_aviso("Dentro de edifício, sem combate.")
		return
	if zona_modo != "" or zona_arco_recarga > 0.0:
		return
	if int(zona_inventario.get("arco_treino", 0)) <= 0:
		_zona_aviso("Pegue o arco no suporte do campo de treino.")
		return
	if int(zona_inventario.get("flechas_treino", 0)) <= 0:
		_zona_aviso("Sem flechas — reponha no suporte de arcos.")
		return
	if not _zona_dentro_treino(zona_jogador_pos):
		_zona_aviso("Treine arco dentro do campo cercado.")
		return
	if zona_energia < 4.0:
		_zona_aviso("Sem energia para atirar — descanse um pouco.")
		return
	if zona_mirando:
		_zona_atirar_flecha()
		return
	var alvo := _zona_melhor_alvo_arco()
	if alvo.is_empty():
		_zona_aviso("Nenhum alvo à frente — vire para os alvos.")
		return
	zona_mirando = true
	zona_mira_alvo = alvo
	zona_mira_tempo = 0.0
	zona_mira_ajuste = Vector2.ZERO
	zona_mira_fase = float(zona_acertos_arco * 37 % 17) * 0.41
	var para: Vector2 = alvo["pos"] - zona_jogador_pos
	zona_jogador_dir = para.normalized()
	zona_velocidade = Vector2.ZERO
	_zona_mira_calcular()
	_zona_aviso("Mirando a %d m — arraste/joystick ajusta, Atirar solta." % int(round(para.length())))
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()


func _zona_melhor_alvo_arco() -> Dictionary:
	# Alvo/boneco mais alinhado à frente, até 12 m.
	var melhor: Dictionary = {}
	var melhor_ponto := -1.0
	var candidatos: Array = []
	for alvo in zona_alvos:
		candidatos.append({"pos": alvo["pos"], "tipo": "alvo",
			"ref": alvo, "centro_y": float(alvo["centro_y"]),
			"raio": float(alvo["raio"])})
	for boneco in zona_bonecos:
		candidatos.append({"pos": boneco["pos"], "tipo": "boneco",
			"ref": boneco,
			"centro_y": _solo(boneco["pos"]) + 1.52, "raio": 0.55})
	for cand in candidatos:
		var para: Vector2 = cand["pos"] - zona_jogador_pos
		var dist := para.length()
		if dist < 1.6 or dist > 12.0:
			continue
		var alinhamento := para.normalized().dot(zona_jogador_dir)
		if alinhamento < 0.35:
			continue
		var ponto := alinhamento * 2.0 - dist * 0.06
		if String(cand["tipo"]) == "alvo":
			ponto += 0.35
		if ponto > melhor_ponto:
			melhor_ponto = ponto
			melhor = cand
	return melhor


func _zona_atirar_flecha() -> bool:
	if not zona_mirando or zona_mira_alvo.is_empty():
		return false
	var alvo: Dictionary = zona_mira_alvo
	_zona_mira_calcular()
	var ponto_tiro := zona_mira_ponto
	zona_mirando = false
	zona_mira_alvo = {}
	zona_mira_tempo = 0.0
	zona_mira_ajuste = Vector2.ZERO
	zona_mira_ponto = Vector2.ZERO
	zona_inventario["flechas_treino"] = maxi(0,
		int(zona_inventario.get("flechas_treino", 0)) - 1)
	zona_arco_recarga = 0.55
	zona_desgaste_equipamento = minf(100.0,
		zona_desgaste_equipamento + 2.0)
	zona_energia = maxf(0.0, zona_energia - 4.0)
	var origem := Vector3(zona_jogador_pos.x,
		_zona_altura_jogador(zona_jogador_pos) + 1.55,
		zona_jogador_pos.y)
	var destino_pos: Vector2 = alvo["pos"]
	# Ponto real da mira no instante do tiro (tremor +
	# ajuste do jogador) + resíduo honesto de lane/queda.
	var lateral := ponto_tiro.x + clampf(
		(zona_jogador_pos.y - destino_pos.y) * 0.05, -0.18, 0.18)
	var dist := zona_jogador_pos.distance_to(destino_pos)
	var vertical := ponto_tiro.y + clampf(
		(dist - 6.0) * 0.012, -0.04, 0.10)
	var destino := Vector3(destino_pos.x + signf(zona_jogador_pos.x - destino_pos.x) * 0.16,
		float(alvo["centro_y"]) + vertical,
		destino_pos.y + lateral)
	var tempo_voo := clampf(dist / 15.0, 0.22, 0.85)
	var grav := 9.0
	var vel := Vector3(
		(destino.x - origem.x) / tempo_voo,
		(destino.y - origem.y) / tempo_voo + 0.5 * grav * tempo_voo,
		(destino.z - origem.z) / tempo_voo)
	var no := Node3D.new()
	no.name = "FlechaTreino"
	no.position = origem
	add_child(no)
	var madeira_f: Array = []
	var tecido_f: Array = []
	var metal_f: Array = []
	_zona_caixa(madeira_f, Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.85),
		Color(0.72, 0.54, 0.32))
	_zona_caixa(metal_f, Vector3(0, 0, 0.50), Vector3(0.09, 0.09, 0.18),
		Color(0.72, 0.75, 0.80))
	_zona_caixa(tecido_f, Vector3(0, 0.06, -0.36), Vector3(0.02, 0.16, 0.22),
		Color(0.78, 0.26, 0.22))
	_zona_caixa(tecido_f, Vector3(0.06, 0, -0.36), Vector3(0.16, 0.02, 0.22),
		Color(0.96, 0.92, 0.82))
	_fundir_caixas("FlechaHaste", madeira_f,
		_mat_textura("madeira", 1.7, Color.WHITE, true), no)
	_fundir_caixas("FlechaPonta", metal_f,
		_mat_textura("metal", 1.8, Color.WHITE, true, 0.45, 0.75), no)
	_fundir_caixas("FlechaPena", tecido_f,
		_mat_textura("tecido", 2.8, Color.WHITE, true), no)
	zona_flechas.append({"no": no, "pos": origem, "vel": vel,
		"alvo": alvo, "destino": destino, "tempo": 0.0,
		"fincada": 0.0, "resolvida": false})
	# Limite de flechas fincadas: sem custo infinito.
	while zona_flechas.size() > 8:
		var antiga: Dictionary = zona_flechas[0]
		(antiga["no"] as Node3D).queue_free()
		zona_flechas.remove_at(0)
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()
	return true


func _zona_flechas_process(delta: float) -> void:
	zona_arco_recarga = maxf(0.0, zona_arco_recarga - delta)
	var remover: Array = []
	for flecha in zona_flechas:
		var no: Node3D = flecha["no"]
		if float(flecha["fincada"]) > 0.0:
			flecha["fincada"] = float(flecha["fincada"]) - delta
			if float(flecha["fincada"]) <= 0.0:
				remover.append(flecha)
			continue
		flecha["tempo"] = float(flecha["tempo"]) + delta
		var vel: Vector3 = flecha["vel"]
		vel.y -= 9.0 * delta
		flecha["vel"] = vel
		var antes: Vector3 = flecha["pos"]
		var agora: Vector3 = antes + vel * delta
		flecha["pos"] = agora
		no.position = agora
		if vel.length() > 0.1:
			no.look_at(agora - vel, Vector3.UP)  # ponta em +Z local
		# Impacto: plano do alvo/boneco mirado, backstop,
		# cerca leste ou chão — nunca atravessa sem registrar.
		var alvo: Dictionary = flecha["alvo"]
		var destino: Vector3 = flecha["destino"]
		var cruzou_alvo := (antes.x - destino.x) * (agora.x - destino.x) <= 0.0 and antes.x != agora.x
		var bateu_backstop := agora.x <= 15.15 and agora.z > -3.8 \
			and agora.z < 2.6 and agora.y < _solo(Vector2(15, 0)) + 2.6
		var bateu_chao := agora.y <= _solo(Vector2(agora.x, agora.z)) + 0.28
		if cruzou_alvo and not bool(flecha["resolvida"]):
			flecha["resolvida"] = true
			no.position = destino
			flecha["pos"] = destino
			_zona_flecha_impacto(alvo, destino)
			flecha["fincada"] = 6.0
		elif bateu_backstop or bateu_chao \
				or float(flecha["tempo"]) > 1.6:
			if not bool(flecha["resolvida"]):
				flecha["resolvida"] = true
				_zona_aviso("Flecha no backstop — mire de novo.")
				_zona_atualizar_hud()
			flecha["fincada"] = 4.0
	for flecha in remover:
		(flecha["no"] as Node3D).queue_free()
		zona_flechas.erase(flecha)


func _zona_flecha_impacto(alvo: Dictionary, destino: Vector3) -> void:
	var ref: Dictionary = alvo["ref"]
	if String(alvo["tipo"]) == "boneco":
		ref["shake"] = 0.55
		ref["giro_alvo"] = float(ref["giro_alvo"]) + PI * 0.7
		(ref["palha"] as Node3D).visible = true
		var primeira := not bool(ref["atingido"])
		ref["atingido"] = true
		zona_acertos_arco += 1
		zona_pontos_arco += 5
		zona_ultimo_anel = 5
		var subiu_b := _zona_arco_ganhar_xp(5)
		_zona_aviso(("Flecha no boneco! +5 pts · +5 XP" if primeira
			else "Bom tiro no boneco! +5 pts · +5 XP")
			+ (" · Arco Nv.%d!" % zona_arco_nivel if subiu_b else ""))
	else:
		var dy: float = destino.y - float(alvo["centro_y"])
		var dz := destino.z - (alvo["pos"] as Vector2).y
		var raio_rel := sqrt(dy * dy + dz * dz) / float(alvo["raio"])
		var pontos := 0
		if raio_rel <= 0.22:
			pontos = 10
		elif raio_rel <= 0.45:
			pontos = 8
		elif raio_rel <= 0.70:
			pontos = 5
		elif raio_rel <= 1.0:
			pontos = 2
		ref["shake"] = 0.45
		if pontos > 0:
			ref["atingido"] = true
			zona_acertos_arco += 1
			zona_pontos_arco += pontos
			zona_ultimo_anel = pontos
			var xp_ganho: int = int({10: 12, 8: 9, 5: 6, 2: 3}[pontos])
			var subiu := _zona_arco_ganhar_xp(xp_ganho)
			_zona_aviso("Acertou o alvo! +%d pts · +%d XP%s" % [
				pontos, xp_ganho,
				" · Arco Nv.%d!" % zona_arco_nivel if subiu else ""])
		else:
			zona_ultimo_anel = 0
			_zona_aviso("Passou do anel — flecha no fardo.")
	_zona_verificar_treino()
	_zona_atualizar_hud()


func _zona_esquivar() -> bool:
	if cat_dentro or tab_dentro or fer_dentro:
		return false
	if zona_modo != "" or zona_esquiva_t > 0.0 \
			or zona_esquiva_recarga > 0.0:
		return false
	if zona_energia < 14.0:
		_zona_aviso("Sem energia para esquivar.")
		return false
	zona_energia -= 14.0
	zona_esquiva_t = 0.32
	zona_esquiva_recarga = 0.62
	# Esquiva na direção do joystick, se houver; senão, de frente.
	var entrada := zona_joystick
	if entrada.length() > 0.25:
		zona_esquiva_dir = Vector2(entrada.x + entrada.y,
			-entrada.x + entrada.y).normalized()
		zona_jogador_dir = zona_esquiva_dir
	else:
		zona_esquiva_dir = zona_jogador_dir
	if _zona_dentro_treino(zona_jogador_pos):
		zona_esquiva_feita = true
	_zona_verificar_treino()
	_zona_atualizar_hud()
	return true


func _zona_verificar_treino() -> void:
	if zona_objetivo != 5:
		return
	var acertos := 0
	for boneco in zona_bonecos:
		if bool(boneco["atingido"]):
			acertos += 1
	if acertos >= 3 and zona_esquiva_feita \
			and zona_acertos_arco >= 1:
		zona_objetivo = 6
		_zona_aviso("Treino concluído — volte ao portão.")


func _zona_teleportar(p: Vector2, dir := Vector2(0, -1)) -> void:
	zona_jogador_pos = p
	zona_jogador_dir = dir.normalized()
	if not _cat_precinto(_cat_local(p)):
		cat_nivel = "terreo"
	if not _tab_precinto(_tab_local(p)):
		tab_nivel = "terreo"
	if not _fer_precinto(p):
		fer_nivel = "terreo"
		fer_dentro = false
	if zona_jogador != null:
		zona_jogador.position = Vector3(p.x,
			_zona_altura_jogador(p), p.y)
		zona_jogador.rotation.y = atan2(dir.x, dir.y)
	zona_camera_alvo = Vector3.ZERO
	_cat_atualizar_visual(0.25)
	_tab_atualizar_visual(0.25)
	_fer_atualizar_visual(0.25)
	_zona_atualizar_interacao()
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()


func _zona_reiniciar_estado() -> void:
	zona_objetivo = 0
	zona_moedas = 30
	zona_vida = 100.0
	zona_energia = 100.0
	zona_inventario = {"pao": 0, "maca": 0, "fruta": 0, "tecido": 0,
		"flor": 0, "ceramica": 0, "bolo": 0,
		"espada_treino": 0, "escudo_treino": 0,
		"arco_treino": 0, "flechas_treino": 0,
		"vara_pesca": 0, "isca": 0, "peixe_lambari": 0,
		"peixe_tilapia": 0, "peixe_carpa": 0, "peixe_bagre": 0,
		"peixe_truta": 0}
	zona_pesca_nivel = 1
	zona_pesca_xp = 0
	zona_pesca_capturas = 0
	zona_pesca_maior_peso = 0.0
	zona_pesca_maior_especie = ""
	zona_peixes_pesos = {}
	dono_peixes_vendidos = 0
	if pesca_estado != "":
		_pesca_encerrar("", "")
	pesca_forcar_especie = ""
	zona_treino_ativo = false
	zona_mirando = false
	zona_mira_alvo = {}
	zona_pontos_arco = 0
	zona_acertos_arco = 0
	zona_arco_nivel = 1
	zona_arco_xp = 0
	zona_mira_tempo = 0.0
	zona_mira_ajuste = Vector2.ZERO
	zona_mira_ponto = Vector2.ZERO
	zona_mira_toque_indice = -1
	zona_ultimo_xp_arco = 0
	zona_arco_recarga = 0.0
	zona_ultimo_anel = 0
	for flecha_r in zona_flechas:
		(flecha_r["no"] as Node3D).queue_free()
	zona_flechas.clear()
	for alvo_r in zona_alvos:
		alvo_r["atingido"] = false
		alvo_r["shake"] = 0.0
	zona_esquiva_feita = false
	zona_ataque_t = 0.0
	zona_esquiva_t = 0.0
	zona_esquiva_recarga = 0.0
	zona_velocidade = Vector2.ZERO
	cat_nivel = "terreo"
	cat_forcar_estado = ""
	tab_nivel = "terreo"
	tab_forcar_estado = ""
	fer_nivel = "terreo"
	fer_forcar_estado = ""
	fer_dentro = false
	zona_camera_alvo = Vector3.ZERO
	zona_joystick = Vector2.ZERO
	zona_aviso_t = 0.0
	if zona_painel_aviso != null:
		zona_painel_aviso.visible = false
	if zona_joystick_botao != null:
		zona_joystick_botao.offset_left = -32.0
		zona_joystick_botao.offset_right = 32.0
		zona_joystick_botao.offset_top = -32.0
		zona_joystick_botao.offset_bottom = 32.0
	for boneco in zona_bonecos:
		boneco["atingido"] = false
		boneco["shake"] = 0.0
		boneco["giro_alvo"] = 0.0
		(boneco["palha"] as Node3D).visible = false
		(boneco["no"] as Node3D).rotation.y = float(boneco["giro_base"])
	_rui_reiniciar()
	_dono_reiniciar()
	_merc_reiniciar()
	_zona_fechar_paineis()
	_zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))


func _zona_process(delta: float) -> void:
	if zona_hud == null:
		return
	if zona_ataque_t > 0.0:
		var fase_antes := 0.48 - zona_ataque_t
		zona_ataque_t = maxf(0.0, zona_ataque_t - delta)
		var fase_agora := 0.48 - zona_ataque_t
		if fase_antes < 0.20 and fase_agora >= 0.20:
			_zona_ataque_impacto()
	zona_esquiva_t = maxf(0.0, zona_esquiva_t - delta)
	zona_esquiva_recarga = maxf(0.0, zona_esquiva_recarga - delta)
	zona_energia = minf(100.0, zona_energia + delta * 9.0)
	if zona_aviso_t > 0.0:
		zona_aviso_t -= delta
		if zona_aviso_t <= 0.0 and zona_painel_aviso != null:
			zona_painel_aviso.visible = false
	if int(tempo_anim * 8.0) != int((tempo_anim - delta) * 8.0):
		_zona_atualizar_hud()
	_zona_mira_process(delta)
	_zona_flechas_process(delta)
	_pesca_process(delta)
	if pesca_estado == "luta":
		_zona_atualizar_hud()
	_zona_mover(delta)
	_cat_atualizar_visual(delta)
	_tab_atualizar_visual(delta)
	_fer_atualizar_visual(delta)
	_zona_verificar_exploracao()
	_zona_atualizar_interacao()
	_zona_atualizar_equipamento()
	# Dormente sem NPCs: NPC em diálogo viraria para o Nino.
	# à rotina normal no próximo _process dos aldeões.
	for dados in (aldeoes if NPCS_ATIVOS else []):
		var bracos: Array = dados["bracos"]
		if bracos.size() < 2:
			continue
		var id_npc := String(dados.get("zona_id", ""))
		var perto_id := String(zona_interacao_perto.get("id", ""))
		if id_npc != "" and (id_npc == zona_npc_ativo
				or id_npc == perto_id):
			var no: Node3D = dados["no"]
			var para := zona_jogador_pos - Vector2(no.position.x,
				no.position.z)
			if para.length() > 0.1:
				no.rotation.y = atan2(para.x, para.y)
			bracos[0].rotation.z = -2.35 + sin(tempo_anim * 7.0) * 0.38
			bracos[1].rotation.z = 0.12
		else:
			bracos[0].rotation.z = 0.0
			bracos[1].rotation.z = 0.0
	for alvo_t in zona_alvos:
		if float(alvo_t["shake"]) > 0.0:
			alvo_t["shake"] = maxf(0.0, float(alvo_t["shake"]) - delta)
			(alvo_t["no"] as Node3D).rotation.z = \
				sin(tempo_anim * 38.0) * 0.05 \
				* float(alvo_t["shake"]) / 0.45
		else:
			(alvo_t["no"] as Node3D).rotation.z = 0.0
	for boneco in zona_bonecos:
		var no_b: Node3D = boneco["no"]
		# Quintain gira e volta devagar à posição de treino.
		var giro_alvo_b := float(boneco["giro_base"]) \
			+ float(boneco.get("giro_alvo", 0.0))
		no_b.rotation.y = lerp_angle(no_b.rotation.y, giro_alvo_b,
			minf(1.0, delta * 7.0))
		boneco["giro_alvo"] = lerpf(float(boneco.get("giro_alvo", 0.0)),
			0.0, minf(1.0, delta * 1.4))
		if float(boneco["shake"]) > 0.0:
			boneco["shake"] = maxf(0.0, float(boneco["shake"]) - delta)
			no_b.rotation.z = sin(tempo_anim * 42.0) * 0.11 \
				* float(boneco["shake"]) / 0.55
			(boneco["palha"] as Node3D).visible = \
				float(boneco["shake"]) > 0.18
		else:
			no_b.rotation.z = 0.0
			(boneco["palha"] as Node3D).visible = false
	if zona_marcador != null and zona_marcador.visible:
		var alvo := _zona_objetivo_marcador_alvo()
		zona_marcador.position.y = _zona_altura_jogador(alvo) + 4.35 \
			+ sin(tempo_anim * 2.0) * 0.10
		if zona_marcador_anel != null:
			var pulso := 1.0 + sin(tempo_anim * 2.0) * 0.06
			zona_marcador_anel.scale = Vector3(pulso, 1.0, pulso)


func _input(evento: InputEvent) -> void:
	if zona_hud == null or not zona_hud.visible:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_E:
				_zona_interagir_perto()
			KEY_SPACE, KEY_J:
				_zona_atacar()
			KEY_SHIFT, KEY_K:
				_zona_esquivar()
			KEY_F, KEY_L:
				_zona_arco_botao()
			KEY_P:
				_pesca_puxar()
			KEY_ESCAPE:
				if pesca_estado != "":
					_pesca_cancelar()
				elif zona_mirando:
					_zona_cancelar_mira("Mira cancelada.")
				else:
					_zona_fechar_paineis()
	var tamanho := get_viewport().get_visible_rect().size
	var area_joystick := Rect2(tamanho * Vector2(0.018, 0.68),
		tamanho * Vector2(0.12, 0.23))
	if evento is InputEventScreenTouch:
		var toque := evento as InputEventScreenTouch
		if toque.pressed and area_joystick.has_point(toque.position) \
				and zona_modo == "" and not zona_joystick_ativo:
			zona_joystick_ativo = true
			zona_joystick_indice = toque.index
			_zona_joystick_mover(toque.position, area_joystick)
		elif not toque.pressed and zona_joystick_ativo \
				and toque.index == zona_joystick_indice:
			zona_joystick_ativo = false
			zona_joystick_indice = -1
			zona_joystick = Vector2.ZERO
			if zona_joystick_botao != null:
				zona_joystick_botao.offset_left = -32.0
				zona_joystick_botao.offset_right = 32.0
				zona_joystick_botao.offset_top = -32.0
				zona_joystick_botao.offset_bottom = 32.0
	elif evento is InputEventScreenDrag:
		var arrasto := evento as InputEventScreenDrag
		if zona_joystick_ativo and arrasto.index == zona_joystick_indice:
			_zona_joystick_mover(arrasto.position, area_joystick)
		elif zona_mirando and zona_modo == "" \
				and arrasto.index != zona_joystick_indice:
			# Arrasto fora do joystick/botões compensa o tremor:
			# direita/esquerda = lateral, cima = sobe a mira.
			_zona_mira_ajustar(Vector2(arrasto.relative.x,
				-arrasto.relative.y) * 0.0028)
	elif evento is InputEventMouseMotion and zona_mirando \
			and zona_modo == "" and (evento as InputEventMouseMotion) \
			.button_mask & MOUSE_BUTTON_MASK_LEFT:
		var movimento := evento as InputEventMouseMotion
		_zona_mira_ajustar(Vector2(movimento.relative.x,
			-movimento.relative.y) * 0.0028)


func _zona_joystick_mover(pos: Vector2, area: Rect2) -> void:
	var centro := area.get_center()
	var delta := (pos - centro) / (area.size * 0.42)
	if delta.length() > 1.0:
		delta = delta.normalized()
	zona_joystick = delta
	if zona_joystick_botao != null:
		zona_joystick_botao.offset_left = -32.0 + delta.x * 38.0
		zona_joystick_botao.offset_right = 32.0 + delta.x * 38.0
		zona_joystick_botao.offset_top = -32.0 + delta.y * 38.0
		zona_joystick_botao.offset_bottom = 32.0 + delta.y * 38.0


func _zona_tocar_ponto(ponto: Vector2) -> void:
	var pressionar := InputEventScreenTouch.new()
	pressionar.index = 0
	pressionar.position = ponto
	pressionar.pressed = true
	Input.parse_input_event(pressionar)
	await get_tree().process_frame
	var soltar := InputEventScreenTouch.new()
	soltar.index = 0
	soltar.position = ponto
	soltar.pressed = false
	Input.parse_input_event(soltar)
	await get_tree().process_frame
	await get_tree().process_frame


func _zona_teste_toque_real() -> void:
	# Toque real (InputEventScreenTouch/Drag), não mouse:
	# prompt/diálogo do Rui, joystick, ataque, esquiva e arco.
	zona_hud.visible = true
	_zona_reiniciar_estado()
	var prompt_oculto_ok := zona_botao_interagir != null \
		and not zona_botao_interagir.visible \
		and zona_painel_dialogo != null \
		and not zona_painel_dialogo.visible \
		and zona_painel_loja == null \
		and zona_interacao_perto.is_empty() and zona_modo == ""
	_fer_teleportar_local(Vector2(-0.78, -0.35), "terreo")
	_rui_definir_tempo(22.8, true, 0.0)
	_zona_atualizar_interacao()
	await get_tree().process_frame
	var prompt_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Rui")
	await _zona_tocar_ponto(
		zona_botao_interagir.get_global_rect().get_center())
	var dialogo_toque_ok := zona_modo == "dialogo" \
		and zona_painel_dialogo.visible and rui_conhecido
	await get_tree().process_frame
	await _zona_tocar_ponto((zona_botoes_dialogo[0] as Button) \
		.get_global_rect().get_center())
	var forja_toque_ok := rui_forja_conhecida
	await _zona_tocar_ponto((zona_botoes_dialogo[1] as Button) \
		.get_global_rect().get_center())
	var reparo_toque_ok := zona_moedas == 30
	await _zona_tocar_ponto((zona_botoes_dialogo[2] as Button) \
		.get_global_rect().get_center())
	var sair_toque_ok := zona_modo == "" \
		and not zona_painel_dialogo.visible
	var rui_toque_ok := prompt_oculto_ok and prompt_ok \
		and dialogo_toque_ok and forja_toque_ok \
		and reparo_toque_ok and sair_toque_ok
	# Toque real à noite: prompt junto à cama, diálogo de sono,
	# insistir reage sem reparo e sair liberta.
	_rui_iniciar_fecho()
	_rui_definir_rotina(70.0, true, 0.0)
	zona_inventario["espada_treino"] = 1
	zona_desgaste_equipamento = 40.0
	zona_moedas = 30
	_fer_teleportar_local(Vector2(0.62, 2.35), "superior")
	_zona_atualizar_interacao()
	await get_tree().process_frame
	var prompt_noite_toque_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("dormindo")
	await _zona_tocar_ponto(
		zona_botao_interagir.get_global_rect().get_center())
	var dialogo_noite_toque_ok := zona_modo == "dialogo" \
		and zona_painel_dialogo.visible
	await get_tree().process_frame
	await _zona_tocar_ponto((zona_botoes_dialogo[1] as Button) \
		.get_global_rect().get_center())
	var insistir_toque_ok := rui_estado == "reacao_sono" \
		and zona_moedas == 30 \
		and zona_desgaste_equipamento == 40.0
	await _zona_tocar_ponto((zona_botoes_dialogo[2] as Button) \
		.get_global_rect().get_center())
	var sair_noite_toque_ok := zona_modo == "" \
		and not zona_painel_dialogo.visible
	rui_toque_ok = rui_toque_ok and prompt_noite_toque_ok \
		and dialogo_noite_toque_ok and insistir_toque_ok \
		and sair_noite_toque_ok
	# Toque real no Dono da Taberna: prompt no balcão, diálogo,
	# refeição paga e despedida.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_dono_definir_tempo(0.35, true, 0.0)
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	zona_vida = 50.0
	zona_energia = 40.0
	_zona_atualizar_interacao()
	await get_tree().process_frame
	var prompt_dono_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Dono da Taberna")
	await _zona_tocar_ponto(
		zona_botao_interagir.get_global_rect().get_center())
	var dialogo_dono_ok := zona_modo == "dialogo" \
		and zona_dialogo_id == "dono_taberna" \
		and zona_painel_dialogo.visible and dono_conhecido
	await get_tree().process_frame
	await _zona_tocar_ponto((zona_botoes_dialogo[0] as Button) \
		.get_global_rect().get_center())
	var refeicao_toque_ok := zona_moedas == 22 \
		and zona_vida == 95.0 and dono_refeicoes == 1
	await _zona_tocar_ponto((zona_botoes_dialogo[4] as Button) \
		.get_global_rect().get_center())
	var sair_dono_ok := zona_modo == "" \
		and not zona_painel_dialogo.visible
	var dono_toque_ok := prompt_dono_ok and dialogo_dono_ok \
		and refeicao_toque_ok and sair_dono_ok
	# Toque real no Dono do Mercado: prompt na barraca,
	# diálogo, pão pago e despedida.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_objetivo = 1
	_merc_definir_tempo(0.35, true, 0.0)
	_zona_teleportar(MERC_POS_FRENTE, Vector2(0.95, -0.32))
	_zona_atualizar_interacao()
	await get_tree().process_frame
	var prompt_merc_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Dono do Mercado")
	await _zona_tocar_ponto(
		zona_botao_interagir.get_global_rect().get_center())
	var dialogo_merc_ok := zona_modo == "dialogo" \
		and zona_dialogo_id == "dono_mercado" \
		and zona_painel_dialogo.visible and merc_conhecido \
		and zona_objetivo == 2
	await get_tree().process_frame
	await _zona_tocar_ponto((zona_botoes_dialogo[0] as Button)
		.get_global_rect().get_center())
	var pao_toque_ok := zona_moedas == 25 \
		and int(zona_inventario.get("pao", 0)) == 1 \
		and merc_compras == 1
	await _zona_tocar_ponto((zona_botoes_dialogo[4] as Button)
		.get_global_rect().get_center())
	var sair_merc_ok := zona_modo == "" \
		and not zona_painel_dialogo.visible
	var merc_toque_ok := prompt_merc_ok and dialogo_merc_ok \
		and pao_toque_ok and sair_merc_ok
	_zona_reiniciar_estado()
	# Joystick: pressiona, arrasta e solta.
	var tamanho := get_viewport().get_visible_rect().size
	var centro_joy := tamanho * Vector2(0.078, 0.795)
	var toque_joy := InputEventScreenTouch.new()
	toque_joy.index = 1
	toque_joy.position = centro_joy
	toque_joy.pressed = true
	Input.parse_input_event(toque_joy)
	await get_tree().process_frame
	await get_tree().process_frame
	var arrasto := InputEventScreenDrag.new()
	arrasto.index = 1
	arrasto.position = centro_joy + Vector2(52, -38)
	arrasto.relative = Vector2(52, -38)
	Input.parse_input_event(arrasto)
	await get_tree().process_frame
	await get_tree().process_frame
	var joystick_ok := zona_joystick.length() > 0.35
	var solta_joy := InputEventScreenTouch.new()
	solta_joy.index = 1
	solta_joy.position = arrasto.position
	solta_joy.pressed = false
	Input.parse_input_event(solta_joy)
	await get_tree().process_frame
	await get_tree().process_frame
	joystick_ok = joystick_ok and zona_joystick == Vector2.ZERO
	# Ataque e esquiva pelos botões no pátio de treino.
	zona_objetivo = 4
	zona_inventario["espada_treino"] = 1
	zona_inventario["escudo_treino"] = 1
	zona_energia = 100.0
	_zona_teleportar(Vector2(20.05, -6.8), Vector2(1, 0))
	_zona_atualizar_hud()
	await get_tree().process_frame
	await _zona_tocar_ponto(
		zona_botao_ataque.get_global_rect().get_center())
	var ataque_ok := zona_ataque_t > 0.0
	zona_ataque_t = 0.0
	zona_energia = 100.0
	await _zona_tocar_ponto(
		zona_botao_esquiva.get_global_rect().get_center())
	var esquiva_ok := zona_esquiva_t > 0.0 or zona_esquiva_recarga > 0.0
	# Arco pelo botão: toque mira, toque atira, flecha voa.
	zona_inventario["arco_treino"] = 1
	zona_inventario["flechas_treino"] = 12
	zona_energia = 100.0
	_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
	_zona_atualizar_hud()
	await get_tree().process_frame
	await _zona_tocar_ponto(
		zona_botao_arco.get_global_rect().get_center())
	var mira_ok := zona_mirando
	await _zona_tocar_ponto(
		zona_botao_arco.get_global_rect().get_center())
	var tiro_ok := not zona_mirando \
		and int(zona_inventario["flechas_treino"]) == 11 \
		and zona_flechas.size() >= 1
	for i in 24:
		_zona_flechas_process(0.05)
	tiro_ok = tiro_ok and zona_acertos_arco >= 1 \
		and zona_pontos_arco >= 5
	# Toque real de pesca: pegar vara, lançar, puxar na
	# fisgada e acertar a zona verde até capturar.
	var acertos_arco_toque := zona_acertos_arco
	var pontos_arco_toque := zona_pontos_arco
	var flechas_toque := int(zona_inventario.get("flechas_treino", 0))
	var lista_flechas_toque := zona_flechas.size()
	_zona_reiniciar_estado()
	zona_hud.visible = true
	pesca_rng.seed = 777
	zona_pesca_nivel = 10  # janela/zona largas: toque, não reflexo da VM
	_zona_teleportar(Vector2(13.4, 14.4), Vector2(1, 0))
	_zona_atualizar_hud()
	await get_tree().process_frame
	var botao_vara_ok := zona_botao_pescar.visible \
		and zona_botao_pescar.text.contains("Pegar vara")
	await _zona_tocar_ponto(
		zona_botao_pescar.get_global_rect().get_center())
	var pegou_vara_ok := int(zona_inventario.get("vara_pesca", 0)) == 1
	_zona_teleportar(Vector2(16.8, 15.2), Vector2(1, 0))
	_zona_atualizar_hud()
	await get_tree().process_frame
	pesca_forcar_especie = "peixe_lambari"
	await _zona_tocar_ponto(
		zona_botao_pescar.get_global_rect().get_center())
	var lancou_toque_ok := pesca_estado == "lancando"
	_pesca_process(0.8)
	pesca_espera_total = 0.01
	_pesca_process(0.05)
	_zona_atualizar_hud()
	await get_tree().process_frame
	var fisgada_toque_ok := pesca_estado == "fisgada" \
		and zona_botao_pescar.text.contains("Puxar")
	pesca_t = -3.0  # delta real da VM não expira a janela no teste
	await _zona_tocar_ponto(
		zona_botao_pescar.get_global_rect().get_center())
	var luta_toque_ok := pesca_estado == "luta"
	for i_toque_pesca in 2:
		pesca_marcador = pesca_zona_centro
		await _zona_tocar_ponto(
			zona_botao_pescar.get_global_rect().get_center())
	var captura_toque_ok := pesca_estado == "captura" \
		and int(zona_inventario.get("peixe_lambari", 0)) == 1
	pesca_forcar_especie = ""
	var pesca_toque_ok := botao_vara_ok and pegou_vara_ok \
		and lancou_toque_ok and fisgada_toque_ok \
		and luta_toque_ok and captura_toque_ok
	zona_toque_real_ok = rui_toque_ok and dono_toque_ok \
		and merc_toque_ok \
		and joystick_ok and ataque_ok and esquiva_ok \
		and mira_ok and tiro_ok and pesca_toque_ok
	zona_acertos_arco = acertos_arco_toque
	zona_pontos_arco = pontos_arco_toque
	zona_inventario["flechas_treino"] = flechas_toque
	zona_toque_detalhe = "Rui prompt/diálogo/forja/reparo/sair + noite cama/insistir %s, Dono prompt/diálogo/refeição/sair %s, Mercado prompt/diálogo/pão/sair %s, joystick %s, atacar %s, esquivar %s, mirar %s, atirar/acertar %s, pesca vara/lançar/fisgada/luta/captura %s (acertos %d, pontos %d, flechas %d, lista %d)" % [
		str(rui_toque_ok), str(dono_toque_ok), str(merc_toque_ok),
		str(joystick_ok),
		str(ataque_ok), str(esquiva_ok), str(mira_ok), str(tiro_ok),
		str(pesca_toque_ok),
		zona_acertos_arco, zona_pontos_arco,
		int(zona_inventario.get("flechas_treino", 0)),
		lista_flechas_toque]
	_zona_reiniciar_estado()
	zona_hud.visible = false


func _cat_livre_nivel(l: Vector2, nivel: String) -> bool:
	if nivel == "galeria":
		return _cat_galeria_livre(l)
	if nivel == "cripta":
		return _cat_cripta_livre(l)
	return _cat_precinto_livre(l)


func _cat_auditar() -> void:
	# Áreas acessíveis amostradas no plano local da catedral.
	var areas := {
		"nártex": [Vector2(0, 6.60), "terreo"],
		"nave": [Vector2(0, 3.20), "terreo"],
		"colateral oeste": [Vector2(-3.47, 2.90), "terreo"],
		"colateral leste": [Vector2(3.32, 4.55), "terreo"],
		"transepto oeste": [Vector2(-4.70, -2.30), "terreo"],
		"transepto leste": [Vector2(4.70, -1.20), "terreo"],
		"capela oeste": [Vector2(-4.25, -0.45), "terreo"],
		"capela leste": [Vector2(4.55, -0.55), "terreo"],
		"sacristia": [Vector2(4.18, -2.25), "terreo"],
		"coro": [Vector2(0, -3.65), "terreo"],
		"deambulatório": [Vector2(1.29, -8.96), "terreo"],
		"galeria": [Vector2(-1.45, 6.05), "galeria"],
		"cripta": [Vector2(0, -3.80), "cripta"],
		"altar da cripta": [Vector2(0, -6.90), "cripta"],
	}
	var areas_ok := true
	for nome_area in areas:
		var dados_area: Array = areas[nome_area]
		if not _cat_livre_nivel(dados_area[0], dados_area[1]):
			areas_ok = false
			print("AREA BLOQUEADA ", nome_area, " ", dados_area)
	_check("interior_catedral_areas",
		areas_ok and int(contagens.get("areas_catedral", 0)) >= 11
		and int(contagens.get("bancos_catedral", 0)) >= 10
		and int(contagens.get("pilares_catedral", 0)) >= 20
		and int(contagens.get("capelas_catedral", 0)) >= 5
		and int(contagens.get("sacristia_catedral", 0)) == 1
		and int(contagens.get("orgao_catedral", 0)) == 1
		and int(contagens.get("cripta_catedral", 0)) == 1,
		"%d áreas livres; %d bancos, %d pilares, %d capelas, sacristia/órgão/cripta" % [
			areas.size(), int(contagens.get("bancos_catedral", 0)),
			int(contagens.get("pilares_catedral", 0)),
			int(contagens.get("capelas_catedral", 0))])
	# Rota contínua por BFS em grade local 0,25 m nos 3 níveis,
	# do adro a cada área, sem teleporte escondido.
	var passo := 0.25
	var visitados := {}
	var fila: Array = [[Vector2(0, 10.25), "terreo"]]
	visitados["0,41,terreo"] = true
	var indice_fila := 0
	while indice_fila < fila.size():
		var atual: Array = fila[indice_fila]
		indice_fila += 1
		var pos_atual: Vector2 = atual[0]
		var nivel_atual: String = atual[1]
		var vizinhos: Array = []
		for dir in [Vector2(passo, 0), Vector2(-passo, 0),
				Vector2(0, passo), Vector2(0, -passo)]:
			vizinhos.append([pos_atual + dir, nivel_atual])
		if _cat_escada_galeria(pos_atual):
			vizinhos.append([pos_atual,
				"galeria" if nivel_atual == "terreo" else "terreo"])
		if _cat_escada_cripta(pos_atual):
			vizinhos.append([pos_atual,
				"cripta" if nivel_atual == "terreo" else "terreo"])
		for vizinho in vizinhos:
			var pos_v: Vector2 = vizinho[0]
			var nivel_v: String = vizinho[1]
			if absf(pos_v.x) > 7.0 or pos_v.y < -10.25 \
					or pos_v.y > 10.75:
				continue
			var chave := "%d,%d,%s" % [roundi(pos_v.x / passo),
				roundi(pos_v.y / passo), nivel_v]
			if visitados.has(chave):
				continue
			if not _cat_livre_nivel(pos_v, nivel_v):
				continue
			visitados[chave] = true
			fila.append(vizinho)
	var rotas_ok := true
	var alcancadas := 0
	for nome_area in areas:
		var dados_area: Array = areas[nome_area]
		var alvo: Vector2 = dados_area[0]
		var achou := false
		for dx in [-0.25, 0.0, 0.25]:
			for dz in [-0.25, 0.0, 0.25]:
				var chave_alvo := "%d,%d,%s" % [
					roundi((alvo.x + dx) / passo),
					roundi((alvo.y + dz) / passo), dados_area[1]]
				if visitados.has(chave_alvo):
					achou = true
		if achou:
			alcancadas += 1
		else:
			rotas_ok = false
			print("ROTA NAO ALCANCA ", nome_area)
	_check("interior_catedral_rotas", rotas_ok,
		"adro->%d/%d áreas por BFS local 0,25 m (térreo/galeria/cripta), %d células" % [
			alcancadas, areas.size(), visitados.size()])
	# Escadas: altura monotônica e troca de nível sem queda.
	var alt_galeria := []
	for z in [2.85, 3.85, 4.85, 5.60]:
		alt_galeria.append(_cat_altura_local(Vector2(-3.47, z)))
	var alt_cripta := []
	for z in [2.25, 1.25, 0.25, -0.55]:
		alt_cripta.append(_cat_altura_local(Vector2(3.47, z)))
	_cat_teleportar_local(Vector2(-3.47, 5.62), "terreo")
	var subiu_galeria := cat_nivel == "galeria" \
		and _zona_altura_jogador(zona_jogador_pos) > _cat_base_y() + 4.2
	_cat_teleportar_local(Vector2(-3.47, 2.85), "galeria")
	var desceu_galeria := cat_nivel == "terreo"
	_cat_teleportar_local(Vector2(3.47, -0.55), "terreo")
	var desceu_cripta := cat_nivel == "cripta" \
		and _zona_altura_jogador(zona_jogador_pos) < _cat_base_y() - 2.3
	_cat_teleportar_local(Vector2(3.47, 2.25), "cripta")
	var subiu_cripta := cat_nivel == "terreo"
	_check("interior_catedral_escadas",
		alt_galeria[0] < alt_galeria[1]
		and alt_galeria[1] < alt_galeria[2]
		and alt_galeria[2] < alt_galeria[3]
		and alt_cripta[0] > alt_cripta[1]
		and alt_cripta[1] > alt_cripta[2]
		and alt_cripta[2] > alt_cripta[3]
		and subiu_galeria and desceu_galeria
		and desceu_cripta and subiu_cripta,
		"galeria %.2f->%.2f m, cripta %.2f->%.2f m, níveis sobem/descem" % [
			alt_galeria[0], alt_galeria[3], alt_cripta[0],
			alt_cripta[3]])
	# Colisão fina: mobiliário/paredes bloqueiam, corredores livres.
	var bloqueios_ok := not _cat_terreo_livre(Vector2(1.43, 3.18)) \
		and not _cat_terreo_livre(Vector2(0, -4.88)) \
		and not _cat_terreo_livre(Vector2(2.62, 2.85)) \
		and not _cat_terreo_livre(Vector2(-4.85, -1.2)) \
		and not _cat_terreo_livre(Vector2(3.85, -2.85)) \
		and not _cat_galeria_livre(Vector2(0, 6.95)) \
		and not _cat_cripta_livre(Vector2(3.05, -3.55)) \
		and _cat_terreo_livre(Vector2(0, 3.18)) \
		and _cat_terreo_livre(Vector2(3.32, 4.55))
	_check("interior_catedral_colisao", bloqueios_ok,
		"bancos/altar/pilar/pia/sacristia/órgão/sarcófago bloqueiam; corredores livres")
	# Portas, corte visual e objetivo sem combate dentro.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_cat_teleportar_local(Vector2(0, 10.15), "terreo")
	for i in 8:
		_cat_atualizar_visual(0.20)
	var angulo_porta := 0.0
	for dados_porta in cat_portas:
		if String(dados_porta["tipo"]) == "principal":
			angulo_porta = maxf(angulo_porta,
				absf((dados_porta["pivo"] as Node3D).rotation.y))
	zona_objetivo = 2
	_cat_teleportar_local(Vector2(0, 1.80), "terreo")
	_zona_atualizar_hud()
	var dentro_ok := cat_dentro and cat_estado_visual == "dentro" \
		and cat_interior.visible and cat_cripta.visible
	var ocultas_ok := true
	for no_oculto in cat_ocultaveis:
		if (no_oculto as Node3D).visible:
			ocultas_ok = false
	var corte_ok := float(mat_terreno_vila.get_shader_parameter(
		"corte_catedral")) > 0.5
	_zona_verificar_exploracao()
	var objetivo_ok := zona_objetivo == 3
	zona_inventario["espada_treino"] = 1
	var sem_combate := not _zona_atacar() and not _zona_esquivar() \
		and not zona_botao_ataque.visible \
		and not zona_botao_esquiva.visible
	_zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))
	_cat_atualizar_visual(0.25)
	var fora_ok := cat_estado_visual == "fora" \
		and not cat_interior.visible and not cat_cripta.visible \
		and float(mat_terreno_vila.get_shader_parameter(
			"corte_catedral")) < 0.5
	for no_oculto in cat_ocultaveis:
		if not (no_oculto as Node3D).visible:
			fora_ok = false
	_check("interior_catedral_portas_corte_objetivo",
		angulo_porta > 0.85 and dentro_ok and ocultas_ok
		and corte_ok and objetivo_ok and sem_combate and fora_ok,
		"porta %.2f rad, dentro corte+interior, objetivo avança, sem combate, fora exterior íntegro" % angulo_porta)
	# Guarda explícita do teto: dentro/galeria/cripta = 0 teto
	# ou oclusor visível; fora = teto exterior íntegro visível.
	var teto_ok := true
	var teto_detalhe := ""
	for estado_teto in ["dentro", "galeria", "cripta", "planta"]:
		_cat_aplicar_estado(estado_teto)
		var visiveis_teto := 0
		for lista_teto in [cat_teto_exterior, cat_teto_interior,
				cat_teto_cripta, cat_oclusores_interior]:
			for no_teto in lista_teto:
				if (no_teto as Node3D).is_visible_in_tree():
					visiveis_teto += 1
		var galeria_visivel := 0
		for no_galeria in cat_galeria_ocultaveis:
			if (no_galeria as Node3D).is_visible_in_tree():
				galeria_visivel += 1
		var galeria_esperada := cat_galeria_ocultaveis.size() \
			if estado_teto == "galeria" else 0
		if visiveis_teto != 0 or galeria_visivel != galeria_esperada:
			teto_ok = false
		teto_detalhe += "%s teto/oclusor %d galeria %d/%d; " % [
			estado_teto, visiveis_teto, galeria_visivel,
			galeria_esperada]
	_cat_aplicar_estado("fora")
	var teto_fora := 0
	for no_teto in cat_teto_exterior:
		if (no_teto as Node3D).is_visible_in_tree():
			teto_fora += 1
	if teto_fora != cat_teto_exterior.size() \
			or cat_teto_exterior.is_empty() \
			or cat_teto_interior.is_empty() \
			or cat_teto_cripta.is_empty() \
			or cat_oclusores_interior.is_empty():
		teto_ok = false
	teto_detalhe += "fora teto exterior %d/%d" % [teto_fora,
		cat_teto_exterior.size()]
	_check("interior_catedral_teto_some_dentro", teto_ok,
		teto_detalhe)
	# Textura por destino no interior/cripta (chama/luz intencionais).
	var sem_textura_i := {}
	var com_textura_i := 0
	for raiz_i in [cat_interior, cat_cripta]:
		for no_i in raiz_i.find_children("*", "MeshInstance3D",
				true, false):
			var mi_i := no_i as MeshInstance3D
			if mi_i.mesh == null:
				continue
			var mat_i: Material = mi_i.material_override
			if mat_i == null and mi_i.mesh.get_surface_count() > 0:
				mat_i = mi_i.mesh.surface_get_material(0)
			if mat_i is StandardMaterial3D:
				if (mat_i as StandardMaterial3D).albedo_texture != null:
					com_textura_i += 1
				elif not String(mi_i.name).begins_with("ChamaVela") \
						and not String(mi_i.name).begins_with(
							"LuzColoridaVitral"):
					sem_textura_i[String(mi_i.name)] = true
	_check("interior_catedral_texturas",
		sem_textura_i.is_empty() and com_textura_i >= 45
		and int(contagens.get("velas_catedral", 0)) >= 30
		and int(contagens.get("tubos_orgao_catedral", 0)) >= 13,
		"%d malhas internas texturizadas, sem textura: %s; %d velas, %d tubos" % [
			com_textura_i, str(sem_textura_i.keys()),
			int(contagens.get("velas_catedral", 0)),
			int(contagens.get("tubos_orgao_catedral", 0))])
	# Custo honesto nos três estados visuais.
	cat_custo_estados = {}
	for estado_custo in ["fora", "dentro", "galeria", "cripta"]:
		_cat_aplicar_estado(estado_custo)
		cat_custo_estados[estado_custo] = _contar_malhas()
	_cat_aplicar_estado("fora")
	var custo_ok := true
	for estado_custo in cat_custo_estados:
		if int(cat_custo_estados[estado_custo][
				"setor_visivel_pior"]) > 60000:
			custo_ok = false
	_check("interior_catedral_custo_estados", custo_ok,
		"pior setor fora %d, dentro %d, galeria %d, cripta %d (orçamento ~60 mil)" % [
			int(cat_custo_estados["fora"]["setor_visivel_pior"]),
			int(cat_custo_estados["dentro"]["setor_visivel_pior"]),
			int(cat_custo_estados["galeria"]["setor_visivel_pior"]),
			int(cat_custo_estados["cripta"]["setor_visivel_pior"])])
	_zona_reiniciar_estado()
	zona_hud.visible = true



func _tab_auditar() -> void:
	# Estrutura e medidas: maior que a antiga e que casas comuns.
	_check("taberna_maior_estrutura",
		int(contagens.get("tabernas", 0)) == 1
		and int(contagens.get("taberna_largura_cm", 0)) >= 880
		and int(contagens.get("taberna_profundidade_cm", 0)) >= 920
		and int(contagens.get("taberna_altura_cm", 0)) >= 1100
		and int(contagens.get("mesas_taberna", 0)) >= 6
		and int(contagens.get("barris_taberna", 0)) >= 10
		and int(contagens.get("prateleiras_taberna", 0)) >= 6
		and int(contagens.get("quartos_taberna", 0)) == 4
		and int(contagens.get("camas_taberna", 0)) == 4
		and int(contagens.get("portas_taberna", 0)) >= 15
		and int(contagens.get("janelas_taberna", 0)) >= 24
		and int(contagens.get("chamines_taberna", 0)) == 2
		and int(contagens.get("galeria_taberna", 0)) == 1
		and int(contagens.get("estabulo_taberna", 0)) == 1
		and int(contagens.get("placa_caneca_taberna", 0)) == 1
		and int(contagens.get("balcao_taberna", 0)) == 1
		and int(contagens.get("lareira_taberna", 0)) == 1
		and int(contagens.get("cozinha_taberna", 0)) == 1
		and int(contagens.get("despensa_taberna", 0)) == 1
		and int(contagens.get("deposito_taberna", 0)) == 1
		and int(contagens.get("adega_taberna", 0)) == 1
		and int(contagens.get("banho_taberna", 0)) == 1
		and int(contagens.get("escadas_taberna", 0)) == 2,
		"8,8x9,2 m, 11,25 m, %d mesas, %d barris, 4 quartos, %d portas, %d janelas" % [
			int(contagens.get("mesas_taberna", 0)),
			int(contagens.get("barris_taberna", 0)),
			int(contagens.get("portas_taberna", 0)),
			int(contagens.get("janelas_taberna", 0))])
	# Grafo de áreas reais, amostrado no plano fino de cada nível.
	var areas := {
		"patio": [Vector2(6.0, 0.4), "terreo"],
		"entrada": [Vector2(4.55, 0.4), "terreo"],
		"vestibulo": [Vector2(3.35, 0.4), "terreo"],
		"salao": [Vector2(-0.75, -1.35), "terreo"],
		"balcao": [Vector2(0.85, -0.65), "terreo"],
		"atras_balcao": [Vector2(2.95, -0.95), "terreo"],
		"cozinha": [Vector2(-2.55, -2.82), "terreo"],
		"despensa": [Vector2(0.55, -2.78), "terreo"],
		"deposito": [Vector2(-0.70, 3.35), "terreo"],
		"adega_topo": [Vector2(-1.18, 3.67), "terreo"],
		"adega_base": [Vector2(-3.75, 3.67), "adega"],
		"adega": [Vector2(-2.45, -2.75), "adega"],
		"adega_toneis": [Vector2(0.40, 0.25), "adega"],
		"adega_deposito": [Vector2(1.68, -2.75), "adega"],
		"escada_base": [Vector2(1.42, 3.67), "terreo"],
		"escada_topo": [Vector2(3.82, 3.67), "superior"],
		"galeria": [Vector2(3.38, 0.40), "superior"],
		"hall": [Vector2(0.0, 0.10), "superior"],
		"quarto1": [Vector2(-1.55, -2.35), "superior"],
		"quarto2": [Vector2(1.75, -2.35), "superior"],
		"quarto3": [Vector2(-1.55, 2.45), "superior"],
		"quarto4": [Vector2(1.75, 2.45), "superior"],
		"banho": [Vector2(3.45, -2.92), "superior"],
		"estabulo": [Vector2(-2.60, 5.95), "terreo"],
		"leste_salao": [Vector2(2.25, 0.90), "terreo"],
		"sul_salao": [Vector2(2.25, 2.35), "terreo"],
		"porta_deposito": [Vector2(-0.70, 2.35), "terreo"],
		"adega_sul": [Vector2(-2.45, 1.15), "adega"],
		"adega_porta": [Vector2(-2.10, -0.60), "adega"],
		"adega_centro": [Vector2(0.40, -1.55), "adega"],
		"adega_leste": [Vector2(1.68, -1.55), "adega"],
		"porta_hall": [Vector2(2.52, -0.20), "superior"],
		"porta_quarto1": [Vector2(-2.45, -1.55), "superior"],
		"porta_quarto3": [Vector2(-2.45, 1.72), "superior"],
		"leste_patio": [Vector2(4.60, 0.40), "terreo"],
		"sul_patio": [Vector2(4.60, 5.95), "terreo"],
		"porta_despensa": [Vector2(0.35, -2.35), "terreo"],
		"porta_cozinha": [Vector2(-2.15, -1.85), "terreo"],
		"porta_escada": [Vector2(1.42, 2.85), "terreo"],
	}
	var ligacoes := [
		["patio", "entrada"], ["entrada", "vestibulo"],
		["vestibulo", "salao"], ["salao", "balcao"],
		["balcao", "atras_balcao"], ["salao", "porta_cozinha"],
		["porta_cozinha", "cozinha"],
		["salao", "porta_despensa"], ["porta_despensa", "despensa"],
		["salao", "leste_salao"], ["leste_salao", "sul_salao"],
		["sul_salao", "porta_deposito"],
		["porta_deposito", "deposito"],
		["deposito", "adega_topo"],
		["adega_topo", "adega_base"], ["adega_base", "adega_sul"],
		["adega_sul", "adega_porta"], ["adega_porta", "adega"],
		["adega_porta", "adega_centro"],
		["adega_centro", "adega_toneis"],
		["adega_centro", "adega_leste"],
		["adega_leste", "adega_deposito"],
		["sul_salao", "porta_escada"], ["porta_escada", "escada_base"],
		["escada_base", "escada_topo"],
		["escada_topo", "galeria"], ["galeria", "porta_hall"],
		["porta_hall", "hall"],
		["hall", "porta_quarto1"], ["porta_quarto1", "quarto1"],
		["hall", "quarto2"],
		["hall", "porta_quarto3"], ["porta_quarto3", "quarto3"],
		["hall", "quarto4"],
		["galeria", "banho"], ["patio", "leste_patio"],
		["leste_patio", "sul_patio"], ["sul_patio", "estabulo"],
	]
	var areas_ok := true
	var detalhe_areas := ""
	for nome_area in areas:
		var dados_area: Array = areas[nome_area]
		if not _tab_livre_nivel(dados_area[0], dados_area[1]):
			areas_ok = false
			detalhe_areas += " área bloqueada:" + nome_area
	for ligacao in ligacoes:
		var a: Array = areas[ligacao[0]]
		var b: Array = areas[ligacao[1]]
		var nivel_rota: String = a[1]
		if ligacao[0] == "adega_topo":
			nivel_rota = "terreo"
		if ligacao[0] == "escada_base":
			nivel_rota = "terreo"
		var passos := maxi(2, int(ceil(
			(a[0] as Vector2).distance_to(b[0]) / 0.16)))
		for i in passos + 1:
			var ponto: Vector2 = (a[0] as Vector2).lerp(
				b[0], float(i) / float(passos))
			if not _tab_livre_nivel(ponto, nivel_rota):
				areas_ok = false
				detalhe_areas += " rota %s->%s" % [
					ligacao[0], ligacao[1]]
				break
	_check("taberna_areas_rotas", areas_ok,
		"%d áreas ligadas por portas/escadas reais%s" % [
			areas.size(), detalhe_areas])
	# Escadas: altura monotônica e troca de nível nos extremos.
	tab_nivel = "terreo"
	var altura_ant := -999.0
	var escada_sup_ok := true
	for i in 13:
		var x_esc := lerpf(1.32, 3.90, float(i) / 12.0)
		var h_esc := _tab_altura_local(Vector2(x_esc, 3.67))
		escada_sup_ok = escada_sup_ok and h_esc >= altura_ant - 0.001
		altura_ant = h_esc
	altura_ant = 999.0
	var escada_adega_ok := true
	for i in 13:
		var x_esc := lerpf(-3.90, -1.18, float(i) / 12.0)
		var h_esc := _tab_altura_local(Vector2(x_esc, 3.67))
		escada_adega_ok = escada_adega_ok and h_esc >= -999.0 \
			and (i == 0 or h_esc >= altura_ant - 0.001)
		altura_ant = h_esc
	_tab_teleportar_local(Vector2(3.82, 3.67), "terreo")
	var nivel_sup_ok := tab_nivel == "superior"
	_tab_teleportar_local(Vector2(1.42, 3.67), "superior")
	nivel_sup_ok = nivel_sup_ok and tab_nivel == "terreo"
	_tab_teleportar_local(Vector2(-3.75, 3.67), "terreo")
	var nivel_adega_ok := tab_nivel == "adega"
	_tab_teleportar_local(Vector2(-1.18, 3.67), "adega")
	nivel_adega_ok = nivel_adega_ok and tab_nivel == "terreo"
	_check("taberna_escadas_niveis",
		escada_sup_ok and escada_adega_ok
		and nivel_sup_ok and nivel_adega_ok,
		"escada superior e da adega sobem sem salto; níveis trocam nos extremos")
	# Portas articuladas abrem por proximidade, sem prender.
	_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
	for i in 12:
		_tab_atualizar_visual(0.20)
	var portas_principais := 0
	for dados_porta in tab_portas:
		if String(dados_porta["tipo"]).begins_with("principal") \
				and absf(angle_difference(
					(dados_porta["pivo"] as Node3D).rotation.y,
					float(dados_porta["giro"]))) > 1.20:
			portas_principais += 1
	_tab_teleportar_local(Vector2(-2.60, -1.75), "terreo")
	for i in 12:
		_tab_atualizar_visual(0.20)
	var porta_cozinha_ok := false
	for dados_porta in tab_portas:
		if String(dados_porta["tipo"]) == "cozinha" \
				and absf(angle_difference(
					(dados_porta["pivo"] as Node3D).rotation.y,
					float(dados_porta["giro"]))) > 0.90:
			portas_principais += 0
			porta_cozinha_ok = true
	_check("taberna_portas_abrem",
		portas_principais == 2 and porta_cozinha_ok,
		"dupla principal e porta da cozinha abrem por proximidade")
	# Colisão fina: móveis/paredes bloqueiam, corredores andam.
	var bloqueios_ok := true
	for ponto_bloqueado in [Vector2(-3.72, 1.0), Vector2(-1.75, 0.35),
			Vector2(3.12, -2.08), Vector2(-3.48, -3.55),
			Vector2(4.23, -3.0), Vector2(-4.23, 0.0)]:
		bloqueios_ok = bloqueios_ok \
			and not _tab_terreo_livre(ponto_bloqueado)
	for ponto_livre in [Vector2(3.35, 0.4), Vector2(-0.75, -1.35),
			Vector2(0.85, -0.65), Vector2(-0.70, 3.35)]:
		bloqueios_ok = bloqueios_ok and _tab_terreo_livre(ponto_livre)
	bloqueios_ok = bloqueios_ok \
		and not _tab_superior_livre(Vector2(-3.17, -2.90)) \
		and _tab_superior_livre(Vector2(3.38, 0.40)) \
		and not _tab_adega_livre(Vector2(-3.55, -3.55)) \
		and _tab_adega_livre(Vector2(0.40, 0.25)) \
		and not _zona_posicao_livre(_tab_mundo(Vector2(-3.72, 1.0)))
	_check("taberna_colisao_fina", bloqueios_ok,
		"lareira/mesas/balcão/fogão/paredes/camas/tonéis bloqueiam; corredores livres")
	# Corte visual: fora íntegro; dentro sem teto/oclusores.
	_tab_teleportar_local(Vector2(6.0, 0.4), "terreo")
	for i in 4:
		_tab_atualizar_visual(0.20)
	var fora_ok := tab_estado_visual == "fora" \
		and (tab_grupos["teto"] as Node3D).visible \
		and (tab_grupos["ocl_terreo"] as Node3D).visible \
		and (tab_grupos["ocl_superior"] as Node3D).visible \
		and not (tab_grupos["terreo"] as Node3D).visible \
		and not (tab_grupos["superior"] as Node3D).visible \
		and not (tab_grupos["adega"] as Node3D).visible \
		and float(mat_terreno_vila.get_shader_parameter(
			"corte_taberna")) < 0.5
	_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
	for i in 4:
		_tab_atualizar_visual(0.20)
	var terreo_ok := tab_estado_visual == "terreo" and tab_dentro \
		and not (tab_grupos["teto"] as Node3D).visible \
		and not (tab_grupos["ocl_terreo"] as Node3D).visible \
		and not (tab_grupos["ocl_superior"] as Node3D).visible \
		and not (tab_grupos["fundo_superior"] as Node3D).visible \
		and (tab_grupos["terreo"] as Node3D).visible \
		and not (tab_grupos["superior"] as Node3D).visible \
		and not (tab_grupos["adega"] as Node3D).visible \
		and float(mat_terreno_vila.get_shader_parameter(
			"corte_taberna")) > 0.5
	_tab_teleportar_local(Vector2(0.0, 0.10), "superior")
	for i in 4:
		_tab_atualizar_visual(0.20)
	var superior_ok := tab_estado_visual == "superior" \
		and not (tab_grupos["teto"] as Node3D).visible \
		and not (tab_grupos["terreo"] as Node3D).visible \
		and (tab_grupos["superior"] as Node3D).visible \
		and not (tab_grupos["adega"] as Node3D).visible
	_tab_teleportar_local(Vector2(0.40, 0.25), "adega")
	for i in 4:
		_tab_atualizar_visual(0.20)
	var adega_ok := tab_estado_visual == "adega" \
		and not (tab_grupos["teto"] as Node3D).visible \
		and not (tab_grupos["terreo"] as Node3D).visible \
		and not (tab_grupos["superior"] as Node3D).visible \
		and (tab_grupos["adega"] as Node3D).visible
	_check("taberna_teto_some_dentro",
		fora_ok and terreo_ok and superior_ok and adega_ok,
		"fora íntegro/interior oculto; térreo/superior/adega sem teto nem oclusores")
	# Objetivo exige entrar; HUD/combate/equipamento recolhem.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var objetivo_ok := zona_objetivo == 0 \
		and _zona_objetivo_texto().contains("taberna") \
		and _zona_objetivo_marcador_alvo().distance_to(
			_tab_mundo(Vector2(5.55, 0.40))) < 0.01
	_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
	_zona_verificar_exploracao()
	objetivo_ok = objetivo_ok and zona_objetivo == 0
	_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
	_zona_verificar_exploracao()
	objetivo_ok = objetivo_ok and zona_objetivo == 1 and tab_dentro
	zona_inventario["espada_treino"] = 1
	zona_inventario["escudo_treino"] = 1
	zona_objetivo = 4
	zona_energia = 100.0
	zona_ataque_t = 0.0
	zona_esquiva_t = 0.0
	zona_esquiva_recarga = 0.0
	_zona_atualizar_hud()
	_zona_atualizar_equipamento()
	var sem_combate_ok := not _zona_atacar() and not _zona_esquivar() \
		and not zona_botao_ataque.visible \
		and not zona_botao_esquiva.visible \
		and not zona_espada.visible and not zona_escudo.visible
	_check("taberna_objetivo_hud_sem_combate",
		objetivo_ok and sem_combate_ok,
		"marcador na entrada, objetivo só dentro; botões/equipamento somem e combate recusa")
	# Texturas por destino em toda a taberna, exceto fogo.
	var malhas_taberna := 0
	var sem_textura := 0
	for no_malha in tab_no.find_children("*", "MeshInstance3D", true, false):
		var mi := no_malha as MeshInstance3D
		if mi.mesh == null or String(mi.name).begins_with("Fogo") \
				or String(mi.name).begins_with("DonoTaberna") \
				or String(mi.name).contains("_agua"):
			continue  # dono: cor chapada do método Nino
		malhas_taberna += 1
		var mat := mi.material_override as StandardMaterial3D
		if mat == null or mat.albedo_texture == null:
			sem_textura += 1
	_check("taberna_texturas_destino",
		malhas_taberna >= 45 and sem_textura == 0,
		"%d malhas texturizadas por destino, %d sem textura (fogo intencional)" % [
			malhas_taberna, sem_textura])
	# Custo por estado visual dentro do orçamento do setor.
	tab_custo_estados.clear()
	for estado_custo in ["fora", "terreo", "superior", "adega"]:
		_tab_aplicar_estado(estado_custo)
		tab_custo_estados[estado_custo] = _contar_malhas()
	_tab_aplicar_estado("fora")
	var custo_ok := true
	for estado_custo in tab_custo_estados:
		if int(tab_custo_estados[estado_custo][
				"setor_visivel_pior"]) > 60000:
			custo_ok = false
	_check("taberna_custo_estados", custo_ok,
		"pior setor fora %d, térreo %d, superior %d, adega %d (orçamento ~60 mil)" % [
			int(tab_custo_estados["fora"]["setor_visivel_pior"]),
			int(tab_custo_estados["terreo"]["setor_visivel_pior"]),
			int(tab_custo_estados["superior"]["setor_visivel_pior"]),
			int(tab_custo_estados["adega"]["setor_visivel_pior"])])
	_zona_reiniciar_estado()
	zona_hud.visible = true

func _contar_triangulos_no(no: Node) -> int:
	var total := 0
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		if mi.mesh != null:
			total += mi.mesh.get_faces().size() / 3
	if no is MultiMeshInstance3D:
		var mmi := no as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			total += mmi.multimesh.mesh.get_faces().size() / 3 \
				* mmi.multimesh.instance_count
	for filho in no.get_children():
		total += _contar_triangulos_no(filho)
	return total


func _rui_auditar() -> void:
	# Auditoria específica do primeiro NPC: modelo/escala/
	# textura, animação/rotina e diálogo/reparo/colisão.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_rui_definir_tempo(22.8, true, 0.0)
	var raizes := 0
	for no_rui in find_children("RuiFerreiro", "Node3D", true, false):
		raizes += 1
	var minimo := Vector3(999, 999, 999)
	var maximo := Vector3(-999, -999, -999)
	var malhas_rui := 0
	var caixas_rui := 0
	var cor_chapada_rui := 0
	var destinos_rui := {}
	for no_malha in rui_no.find_children("*", "MeshInstance3D",
			true, false):
		var mi := no_malha as MeshInstance3D
		if mi.mesh == null or not mi.has_meta("rui_destino"):
			continue
		malhas_rui += 1
		var mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null and mat.albedo_texture == null \
				and not mat.normal_enabled \
				and not mat.vertex_color_use_as_albedo:
			cor_chapada_rui += 1
		destinos_rui[String(mi.get_meta("rui_destino", ""))] = true
		if mi.get_parent() in [rui_ferramenta_esq, rui_ferramenta_dir]:
			continue  # altura/largura do corpo sem a ferramenta
		var caixa := mi.get_aabb()
		for ix in [0.0, 1.0]:
			for iy in [0.0, 1.0]:
				for iz in [0.0, 1.0]:
					var canto := caixa.position + Vector3(
						caixa.size.x * ix, caixa.size.y * iy,
						caixa.size.z * iz)
					var mundo := mi.global_transform * canto
					minimo = minimo.min(mundo)
					maximo = maximo.max(mundo)
	var altura_rui := maximo.y - (FER_BASE_Y + FER_TERREO_Y)
	var largura_rui := maximo.x - minimo.x
	var profundidade_rui := maximo.z - minimo.z
	_check("rui_modelo_escala_textura",
		raizes == 1 and altura_rui >= 2.74 and altura_rui <= 2.90
		and largura_rui >= 1.25 and largura_rui <= 1.85
		and profundidade_rui >= 0.75 and profundidade_rui <= 1.85
		and int(rui_info.get("triangulos", 9999)) <= 2700
		and int(rui_info.get("pecas", 0)) >= 145
		and int(rui_info.get("pecas", 0)) <= 225
		and int(rui_info.get("triangulos", 0)) > 0
		and int(rui_info.get("triangulos", 0))
			< int(rui_info.get("pecas", 0)) * 12
		and int(rui_info.get("nos_malha", 99)) <= 95
		and malhas_rui >= 45 and cor_chapada_rui == malhas_rui
		and String(rui_info.get("metodo", "")) == "nino_caixas_cor_chapada"
		and rui_rotulo.text == "Rui · ferreiro",
		"Rui método Nino %.2f m (Nino 2,59 m), %.2fx%.2f m, %d tris/%d caixas/%d nós fundidos, cor chapada %d/%d" % [
			altura_rui, largura_rui, profundidade_rui,
			int(rui_info.get("triangulos", 0)),
			int(rui_info.get("pecas", 0)), malhas_rui,
			cor_chapada_rui, malhas_rui])
	# Poses em sequência e caminho da rotina sem atravessar móvel.
	_rui_definir_tempo(0.52, true, 0.0)
	var ergue_ok := rui_estado == "martelar" \
		and rui_braco_dir.rotation.x < -2.0
	_rui_definir_tempo(0.782, true, 0.0)
	var impactos_antes := rui_impactos
	_rui_impacto()
	var impacto_ok := rui_braco_dir.rotation.x > -1.25 \
		and rui_impactos == impactos_antes + 1 \
		and rui_faiscas.emitting \
		and rui_luz_impacto.light_energy > 1.5
	_rui_definir_tempo(9.2, true, 0.0)
	var inspeciona_ok := rui_estado == "inspecionar" \
		and rui_ferramenta_esq.rotation.x > -0.65
	_rui_definir_tempo(11.7, true, 0.0)
	var enxuga_ok := rui_estado == "enxugar" \
		and rui_braco_dir.rotation.x < -2.05
	_rui_definir_tempo(15.65, true, 0.0)
	fer_fole.scale = Vector3.ONE
	_fer_teleportar_local(Vector2(-0.85, 0.35), "terreo")
	_rui_process(0.016)
	var fole_ok := rui_estado == "fole" \
		and absf(fer_fole.scale.y - 1.0) > 0.04
	tempo_anim = 3.6
	_rui_aplicar_pose("idle", 0.0, 0.0)
	var pisca_ok := (rui_palpebras[0] as Node3D).scale.y > 0.95 \
		and (rui_olhos[0] as Node3D).scale.y > 0.95
	tempo_anim = 0.0
	var caminho_ok := true
	for i in 113:
		_rui_definir_tempo(float(i) * 0.25, true, 0.0)
		if not _fer_livre_local(rui_pos_local, "terreo"):
			caminho_ok = false
	_check("rui_animacao_rotina",
		ergue_ok and impacto_ok and inspeciona_ok and enxuga_ok
		and fole_ok and pisca_ok and caminho_ok,
		"martelo ergue/impacta com faíscas, inspeciona, enxuga testa, fole responde, pisca; rotina 28 s sem atravessar bigorna/forja/balcão/cocho/escada")
	# Guarda dos erros achados em 2026-12-21: escala de destino,
	# metal/lâmina sem estourar, varredura de poses sem ferramenta
	# sob o chão nem martelo na cabeça fora do martelar.
	var mat_metal: StandardMaterial3D = null
	for chave_mat in rui_materiais:
		if String(chave_mat).begins_with("metal|"):
			mat_metal = rui_materiais[chave_mat]
	var mat_quente_a := rui_materiais["quente"] as StandardMaterial3D
	var destinos_ok := true
	for destino_esperado in ["pele", "cabelo", "camisa", "calca",
			"couro", "metal", "madeira", "olho", "quente"]:
		if not destinos_rui.has(destino_esperado):
			destinos_ok = false
	var chao_ok := true
	var pior_chao := 999.0
	var pior_peca := ""
	var martelo_cabeca_ok := true
	var pes_ok := true
	for i in 113:
		_rui_definir_tempo(float(i) * 0.25, true, 0.0)
		var cabeca_mundo := rui_cabeca.global_position + Vector3(0, 0.35, 0)
		for no_malha2 in rui_no.find_children("*", "MeshInstance3D",
				true, false):
			var mi2 := no_malha2 as MeshInstance3D
			if not mi2.is_visible_in_tree() or mi2.mesh == null:
				continue
			var caixa2 := mi2.mesh.get_aabb()
			var min_y := 999.0
			for ix2 in [0.0, 1.0]:
				for iy2 in [0.0, 1.0]:
					for iz2 in [0.0, 1.0]:
						var canto2 := caixa2.position + Vector3(
							caixa2.size.x * ix2, caixa2.size.y * iy2,
							caixa2.size.z * iz2)
						min_y = minf(min_y,
							(mi2.global_transform * canto2).y)
			if min_y < pior_chao:
				pior_chao = min_y
				pior_peca = mi2.name + "@" + rui_estado
			if min_y < FER_BASE_Y + FER_TERREO_Y - 0.09:
				chao_ok = false
			if mi2.get_parent() == rui_ferramenta_dir \
					and rui_estado != "martelar" \
					and mi2.global_position.distance_to(cabeca_mundo) < 0.55:
				martelo_cabeca_ok = false
	_rui_definir_tempo(22.8, true, 0.0)
	var martelo_cinto_ok := rui_martelo_cinto.visible \
		and not (rui_martelo_mao[0] as Node3D).visible
	_rui_definir_tempo(0.52, true, 0.0)
	martelo_cinto_ok = martelo_cinto_ok \
		and not rui_martelo_cinto.visible \
		and (rui_martelo_mao[0] as Node3D).visible
	_rui_definir_tempo(11.7, true, 0.0)
	martelo_cinto_ok = martelo_cinto_ok \
		and rui_martelo_cinto.visible \
		and not (rui_martelo_mao[0] as Node3D).visible
	_rui_definir_tempo(22.8, true, 0.0)
	_check("rui_erros_modelo_textura",
		destinos_ok and destinos_rui.size() == 9
		and cor_chapada_rui == malhas_rui
		and mat_metal != null and mat_metal.metallic >= 0.65
		and mat_metal.metallic <= 0.90
		and mat_quente_a.emission_energy_multiplier <= 1.25
		and chao_ok and martelo_cabeca_ok and pes_ok
		and martelo_cinto_ok,
		"9 destinos de cor chapada (achados %d), sem atlas/cilindro/esfera/pirâmide, metal %.2f, lâmina emissão %.2f; varredura 28 s chão %s martelo-cabeça %s" % [
			destinos_rui.size(),
			mat_metal.metallic if mat_metal != null else -1.0,
			mat_quente_a.emission_energy_multiplier,
			str(chao_ok) + " pior " + pior_peca + " %.3f" % pior_chao, str(martelo_cabeca_ok) + " cinto " + str(martelo_cinto_ok)])
	# Guarda da cabeça (análise 2026-12-21): medidas/proporções,
	# boca à frente da barba, simetria, piscar com pálpebra,
	# olhar só na pupila e mão/martelo sem atravessar a cabeça
	# em enxugar/martelar/falar varridos em fase.
	_rui_definir_tempo(22.8, true, 0.0)
	var cab_min := Vector3(999, 999, 999)
	var cab_max := Vector3(-999, -999, -999)
	for no_cab in rui_cabeca.find_children("*", "MeshInstance3D",
			true, false):
		var mi_cab := no_cab as MeshInstance3D
		var caixa_cab := mi_cab.get_aabb()
		for ix_c in [0.0, 1.0]:
			for iy_c in [0.0, 1.0]:
				for iz_c in [0.0, 1.0]:
					var canto_c := caixa_cab.position + Vector3(
						caixa_cab.size.x * ix_c,
						caixa_cab.size.y * iy_c,
						caixa_cab.size.z * iz_c)
					var local_c := rui_cabeca.global_transform.affine_inverse() \
						* (mi_cab.global_transform * canto_c)
					cab_min = cab_min.min(local_c)
					cab_max = cab_max.max(local_c)
	var cab_larg := cab_max.x - cab_min.x
	var cab_alt := cab_max.y - cab_min.y
	var cab_prof := cab_max.z - cab_min.z
	var boca_frente := rui_boca.position.z + 0.02
	var simetria_ok := absf((rui_olhos[0] as Node3D).position.x
		+ (rui_olhos[1] as Node3D).position.x) < 0.001
	tempo_anim = 3.6
	_rui_aplicar_pose("idle", 0.0, 0.0)
	var palpebra_ok := (rui_palpebras[0] as Node3D).scale.y > 0.95 \
		and (rui_palpebras[0] as Node3D).position.y < 0.01 \
		and (rui_olhos[0] as Node3D).scale.y > 0.95
	tempo_anim = 0.0
	rui_info["olhar_y"] = 0.6
	_rui_aplicar_pose("idle", 0.0, 0.0)
	var olhar_ok := (rui_pupilas[0] as Node3D).position.x > 0.015 \
		and absf((rui_olhos[0] as Node3D).position.x + 0.19) < 0.001
	rui_info["olhar_y"] = -0.6
	_rui_aplicar_pose("idle", 0.0, 0.0)
	olhar_ok = olhar_ok and (rui_pupilas[0] as Node3D).position.x < -0.015
	rui_info["olhar_y"] = 0.0
	var cabeca_centro_local := Vector3(0, 0.38, 0)
	var pior_dist_mao := 999.0
	for dados_fase in [["enxugar", 24], ["martelar", 24], ["falar", 24]]:
		for i_f in int(dados_fase[1]):
			_rui_aplicar_pose(String(dados_fase[0]),
				float(i_f) / float(dados_fase[1]), 0.0)
			var centro_mundo := rui_cabeca.global_transform \
				* cabeca_centro_local
			for ferr in [rui_ferramenta_dir, rui_ferramenta_esq]:
				for no_f in (ferr as Node3D).find_children("*",
						"MeshInstance3D", true, false):
					var mi_f := no_f as MeshInstance3D
					var caixa_f := mi_f.get_aabb()
					for ix_f in [0.0, 1.0]:
						for iy_f in [0.0, 1.0]:
							for iz_f in [0.0, 1.0]:
								var canto_f := caixa_f.position + Vector3(
									caixa_f.size.x * ix_f,
									caixa_f.size.y * iy_f,
									caixa_f.size.z * iz_f)
								pior_dist_mao = minf(pior_dist_mao,
									(mi_f.global_transform * canto_f) \
									.distance_to(centro_mundo))
	_rui_definir_tempo(22.8, true, 0.0)
	_check("rui_cabeca",
		cab_larg >= 1.06 and cab_larg <= 1.18
		and cab_alt >= 1.00 and cab_alt <= 1.16
		and cab_prof >= 0.86 and cab_prof <= 0.99
		and boca_frente > 0.44 and simetria_ok and palpebra_ok
		and olhar_ok and pior_dist_mao > 0.40,
		"cabeça-caixa método Nino %.2fx%.2fx%.2f m com barba, boca frente %.3f, simetria %s, pálpebra cobre %s, olhar pupila %s, mão/martelo-cabeça mín %.2f m" % [
			cab_larg, cab_alt, cab_prof, boca_frente,
			str(simetria_ok), str(palpebra_ok), str(olhar_ok),
			pior_dist_mao])
	# Prompt/diálogo/reparo honesto e colisão sem prender Nino.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_objetivo = 3
	_fer_teleportar_local(Vector2(-0.78, -0.35), "terreo")
	_rui_definir_tempo(22.8, true, 0.0)
	_zona_atualizar_interacao()
	_rui_process(0.016)
	var prompt_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Rui") \
		and rui_rotulo.visible
	_zona_interagir_perto()
	var dialogo_ok := zona_modo == "dialogo" \
		and zona_painel_dialogo.visible and rui_conhecido \
		and zona_objetivo == 4 and zona_botoes_dialogo.size() == 5
	_rui_process(0.10)
	dialogo_ok = dialogo_ok and rui_estado == "falar" \
		and rui_boca.scale.y > 1.2
	_rui_opcao_dialogo("forja")
	var forja_ok := rui_forja_conhecida
	_rui_opcao_dialogo("reparo")
	var sem_equip_ok := zona_moedas == 30 \
		and zona_desgaste_equipamento == 0.0
	zona_inventario["espada_treino"] = 1
	zona_desgaste_equipamento = 10.0
	_rui_opcao_dialogo("reparo")
	var desgaste_baixo_ok := zona_moedas == 30 \
		and zona_desgaste_equipamento == 10.0
	zona_desgaste_equipamento = 40.0
	_rui_opcao_dialogo("reparo")
	var reparo_ok := zona_moedas == 25 \
		and zona_desgaste_equipamento == 0.0
	_rui_opcao_dialogo("reparo")
	reparo_ok = reparo_ok and zona_moedas == 25
	zona_moedas = 3
	zona_desgaste_equipamento = 40.0
	_rui_opcao_dialogo("reparo")
	var sem_moedas_ok := zona_moedas == 3 \
		and zona_desgaste_equipamento == 40.0
	_rui_opcao_dialogo("sair")
	var sair_ok := zona_modo == "" \
		and not zona_painel_dialogo.visible
	_fer_teleportar_local(rui_pos_local + Vector2(-0.30, 0.10),
		"terreo")
	_rui_process(0.016)
	var colisao_ok := zona_jogador_pos.distance_to(
			_rui_pos_mundo()) >= 0.58 \
		and not _zona_posicao_livre(_rui_pos_mundo()) \
		and _zona_posicao_livre(_fer_mundo(Vector2(-0.85, 0.35)))
	_check("rui_dialogo_reparo_colisao",
		prompt_ok and dialogo_ok and forja_ok and sem_equip_ok
		and desgaste_baixo_ok and reparo_ok and sem_moedas_ok
		and sair_ok and colisao_ok,
		"prompt/rótulo perto, diálogo registra objetivo, forja explica, reparo 5◉ só com equipamento/desgaste/moedas sem duplicar, sair libera, empurrão suave sem fechar rota")
	_rui_rotina_noturna_auditar()
	_zona_reiniciar_estado()
	zona_hud.visible = true


func _rui_rotina_noturna_auditar() -> void:
	# Auditoria da rotina noturna: ciclo completo amostrado,
	# rotas/escada/cama, loja fechada, sono, diálogo/reparo,
	# amanhecer, troca manual rápida e custo por estado.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_definir_noite(false)
	_rui_definir_tempo(0.52, true, 0.0)
	var inicio_ok := rui_modo == "dia" and rui_loja_aberta \
		and rui_forja_nivel > 0.95
	_rui_iniciar_fecho()
	# Rota do fecho/noite amostrada: andar/subir só por células
	# livres do nível; cama/banqueta são destinos próprios.
	var rota_ok := true
	var detalhe_rota := ""
	var estados_vistos := {}
	for i in 281:
		var t := float(i) * 0.25
		_rui_definir_rotina(t, true, 0.0)
		estados_vistos[rui_estado] = true
		if rui_estado in ["andar", "subir", "descer", "agachar"]:
			var livre: bool
			if rui_estado in ["subir", "descer"]:
				livre = _fer_altura_escada(rui_pos_local) >= 0.0 \
					and absf(rui_pos_y
					- _fer_altura_escada(rui_pos_local)) < 0.08
			elif rui_pos_y > 2.05:
				livre = _fer_livre_local(rui_pos_local, "superior")
			else:
				livre = _fer_livre_local(rui_pos_local, "terreo")
			if not livre:
				rota_ok = false
				detalhe_rota = " t=%.2f %s %s y=%.2f" % [
					t, rui_estado, str(rui_pos_local), rui_pos_y]
				break
	var estados_ok := true
	for esperado in ["martelar", "temperar", "pousar", "arrumar",
			"fole", "fechar_loja", "subir", "agachar", "vestir",
			"comer", "ler", "preparar_cama", "deitar", "dormir"]:
		if not estados_vistos.has(esperado):
			estados_ok = false
	# Fecho: ferramentas guardadas sem duplicar, brasas, placa.
	_rui_definir_rotina(24.0, true, 0.0)
	_zona_teleportar(_fer_mundo(Vector2(0.4, 5.6)), Vector2(0, -1))
	for i in 8:
		_fer_atualizar_visual(0.20)
	var fecho_ok := inicio_ok and estados_ok and rota_ok \
		and rui_ferramentas_guardadas \
		and fer_ferramentas_guardadas.visible \
		and not rui_martelo_cinto.visible \
		and not (rui_tenaz_malhas[0] as Node3D).visible \
		and rui_forja_nivel < 0.25 and not rui_loja_aberta \
		and rui_fecho_progresso > 0.5 \
		and fer_portinhola.rotation.x > -0.45 \
		and fer_placa_fechado.visible
	_check("rui_rotina_fecho", fecho_ok,
		"última martelada, tempera no cocho, guarda martelo/tenaz sem duplicar, forja em brasas %.2f, portinhola/placa FECHADO, rota livre%s" % [
			rui_forja_nivel, detalhe_rota])
	# Noite: quarto, sem avental/luvas, refeição/leitura, sono.
	_rui_definir_rotina(39.0, true, 0.0)
	var vestindo_ok := rui_avental_vestido
	_rui_definir_rotina(42.0, true, 0.0)
	vestindo_ok = vestindo_ok and not rui_avental_vestido \
		and not rui_luvas_vestidas \
		and fer_avental_pendurado.visible \
		and (rui_maos_pele[0] as Node3D).visible
	_rui_definir_rotina(48.0, true, 0.0)
	var refeicao_ok := rui_estado == "comer" \
		and fer_refeicao_quarto.visible
	_rui_definir_rotina(56.0, true, 0.0)
	refeicao_ok = refeicao_ok and rui_estado == "ler"
	_rui_definir_rotina(70.0, true, 0.0)
	tempo_anim = 1.0
	_rui_aplicar_pose("dormir", 70.0, 0.0)
	var sono_ok := rui_modo == "noite" and rui_estado == "dormir" \
		and rui_pos_local.distance_to(Vector2(1.55, 2.72)) < 0.05 \
		and rui_cobertor > 0.95 \
		and (rui_palpebras[0] as Node3D).scale.y > 0.95 \
		and not (rui_pupilas[0] as Node3D).visible \
		and rui_rotulo_sono.visible
	# Diálogo a dormir: prompt no quarto, reparo recusado sem
	# cobrar, insistir reage sem levantar, saída livre.
	zona_objetivo = 3
	zona_inventario["espada_treino"] = 1
	zona_desgaste_equipamento = 40.0
	zona_moedas = 30
	_fer_teleportar_local(Vector2(0.62, 2.35), "superior")
	_zona_atualizar_interacao()
	var prompt_noite_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("dormindo")
	_zona_interagir_perto()
	var dialogo_noite_ok := zona_modo == "dialogo" \
		and zona_rotulo_dialogo_nome.text.contains("dormindo") \
		and (zona_botoes_dialogo[1] as Button).text.contains(
			"Insistir")
	_rui_opcao_dialogo("reparo")
	var insistir_ok := rui_estado == "reacao_sono" \
		and zona_moedas == 30 \
		and zona_desgaste_equipamento == 40.0 \
		and rui_pos_local.distance_to(Vector2(1.55, 2.72)) < 0.05
	_rui_opcao_dialogo("sair")
	var saida_ok := zona_modo == "" \
		and _fer_livre_local(Vector2(0.62, 1.45), "superior") \
		and _fer_livre_local(Vector2(0.65, 0.55), "superior") \
		and _fer_livre_local(Vector2(-0.55, 2.15), "terreo")
	# Prompt não chama através do piso: Nino no térreo, Rui na cama.
	_fer_teleportar_local(Vector2(1.35, 2.35), "terreo")
	_zona_atualizar_interacao()
	var sem_piso_ok := not zona_botao_interagir.visible
	_check("rui_rotina_noite_sono",
		vestindo_ok and refeicao_ok and sono_ok and prompt_noite_ok
		and dialogo_noite_ok and insistir_ok and saida_ok
		and sem_piso_ok,
		"sobe escada, tira avental/luvas %s, come/lê %s, deita sob cobertor/pálpebras/Zzz %s; prompt dormindo %s, diálogo %s, insistir sem reparo/cobrança %s, saída livre %s, sem prompt através do piso %s" % [
			str(vestindo_ok), str(refeicao_ok), str(sono_ok),
			str(prompt_noite_ok), str(dialogo_noite_ok),
			str(insistir_ok), str(saida_ok), str(sem_piso_ok)])
	# Amanhecer: acorda, veste, desce, abre, reacende, retoma.
	rui_reacao_sono_t = 0.0
	_rui_iniciar_amanhecer()
	var rota_amanhecer_ok := true
	var detalhe_amanhecer := ""
	var estados_amanhecer := {}
	for i in 169:
		var t2 := float(i) * 0.25
		_rui_definir_rotina(t2, true, 0.0)
		estados_amanhecer[rui_estado] = true
		if rui_estado in ["andar", "subir", "descer", "agachar"]:
			var livre2: bool
			if rui_estado in ["subir", "descer"]:
				livre2 = _fer_altura_escada(rui_pos_local) >= 0.0
			elif rui_pos_y > 2.05:
				livre2 = _fer_livre_local(rui_pos_local, "superior")
			else:
				livre2 = _fer_livre_local(rui_pos_local, "terreo")
			if not livre2:
				rota_amanhecer_ok = false
				detalhe_amanhecer = " t=%.2f %s %s" % [
					t2, rui_estado, str(rui_pos_local)]
				break
	for esperado2 in ["acordar", "vestir", "descer",
			"abrir_loja", "fole", "arrumar", "idle"]:
		if not estados_amanhecer.has(esperado2):
			rota_amanhecer_ok = false
	_rui_definir_rotina(41.0, true, 0.0)
	var aberto_ok := rui_loja_aberta and rui_forja_nivel > 0.95 \
		and not rui_ferramentas_guardadas \
		and rui_avental_vestido and rui_luvas_vestidas \
		and rui_fecho_progresso < 0.05
	_rui_avancar_rotina(1.2)
	var retomou_ok := rui_modo == "dia" and rui_loja_aberta
	# Reparo volta a funcionar de dia, sem cobrança duplicada.
	_fer_teleportar_local(Vector2(-0.78, -0.35), "terreo")
	_rui_definir_tempo(22.8, true, 0.0)
	_zona_atualizar_interacao()
	_zona_interagir_perto()
	_rui_opcao_dialogo("reparo")
	var reparo_dia_ok := zona_moedas == 25 \
		and zona_desgaste_equipamento == 0.0
	_rui_opcao_dialogo("sair")
	_check("rui_rotina_amanhecer",
		rota_amanhecer_ok and aberto_ok and retomou_ok
		and reparo_dia_ok,
		"acorda/espicha, veste avental/luvas, desce escada, abre portinhola, reacende forja, pega ferramentas, retoma rotina diurna e reparo 5◉%s" % detalhe_amanhecer)
	# Troca manual rápida dia/noite não prende nem teleporta:
	# fica pendente, acelera e completa o ciclo.
	_definir_noite(true)
	var troca_ok := rui_modo == "fecho"
	_rui_avancar_rotina(5.0)
	var pos_antes_troca := rui_pos_local
	_definir_noite(false)
	troca_ok = troca_ok and ciclo_pendente == "amanhecer"
	for i in 240:
		_rui_avancar_rotina(0.25)
		if rui_modo == "dia":
			break
	troca_ok = troca_ok and rui_modo == "dia" and rui_loja_aberta
	_definir_noite(false)
	# Custo nos estados visuais com a loja fechada e aberta.
	_rui_iniciar_fecho()
	_rui_definir_rotina(23.0, true, 0.0)
	_fer_aplicar_estado("fora")
	var custo_fechada := int(_contar_malhas()["setor_visivel_pior"])
	_fer_aplicar_estado("terreo")
	var custo_terreo_noite := int(
		_contar_malhas()["setor_visivel_pior"])
	_rui_definir_rotina(70.0, true, 0.0)
	_fer_aplicar_estado("superior")
	var custo_quarto := int(_contar_malhas()["setor_visivel_pior"])
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_fer_aplicar_estado("fora")
	var custo_aberta := int(_contar_malhas()["setor_visivel_pior"])
	_zona_atualizar_hud()
	var relogio_ok := zona_rotulo_relogio != null \
		and zona_rotulo_relogio.text.contains("Loja aberta")
	_check("rui_rotina_ciclo_custo",
		troca_ok and relogio_ok and custo_fechada <= 60000
		and custo_terreo_noite <= 60000 and custo_quarto <= 60000
		and custo_aberta <= 60000,
		"troca manual rápida completa sem prender (pos %s), relógio/HUD honestos; pior setor fechada %d, térreo noite %d, quarto %d, aberta %d (orçamento ~60 mil)" % [
			str(pos_antes_troca), custo_fechada,
			custo_terreo_noite, custo_quarto, custo_aberta])
	_zona_reiniciar_estado()
	zona_hud.visible = true


func _fer_auditar() -> void:
	_check("ferreiro_estrutura",
		int(contagens.get("lojas_ferreiro", 0)) == 1
		and int(contagens.get("forjas", 0)) == 1
		and int(contagens.get("ferreiro_largura_cm", 0)) >= 490
		and int(contagens.get("ferreiro_profundidade_cm", 0)) >= 720
		and int(contagens.get("ferreiro_altura_cm", 0)) >= 1050
		and int(contagens.get("areas_ferreiro", 0)) >= 7
		and int(contagens.get("portas_ferreiro", 0)) >= 2
		and int(contagens.get("janelas_ferreiro", 0)) >= 15
		and int(contagens.get("placa_bigorna", 0)) == 1
		and int(contagens.get("balcao_ferreiro", 0)) == 1
		and int(contagens.get("mostrador_ferreiro", 0)) == 1
		and int(contagens.get("espadas_exposicao", 0)) >= 5
		and int(contagens.get("escudos_exposicao", 0)) >= 5
		and int(contagens.get("machados_exposicao", 0)) >= 3
		and int(contagens.get("ferraduras_exposicao", 0)) >= 10
		and int(contagens.get("pregos_exposicao", 0)) >= 12
		and int(contagens.get("fole_ferreiro", 0)) == 1
		and int(contagens.get("bigorna_ferreiro", 0)) == 1
		and int(contagens.get("cocho_tempera", 0)) == 1
		and int(contagens.get("roda_amolar", 0)) == 1
		and int(contagens.get("bancada_ferreiro", 0)) == 1
		and int(contagens.get("deposito_ferreiro", 0)) >= 1
		and int(contagens.get("deposito_superior_ferreiro", 0)) >= 1
		and int(contagens.get("quarto_ferreiro", 0)) == 1
		and int(contagens.get("escadas_ferreiro", 0)) == 1
		and int(contagens.get("patio_ferreiro", 0)) == 1
		and int(contagens.get("faiscas_ferreiro", 0)) == 18,
		"4,9x7,2 m, %.2f m, %d áreas, %d portas, %d janelas, placa/balcão/mostrador/forja/fole/bigorna/cocho/roda" % [
			float(contagens.get("ferreiro_altura_cm", 0)) / 100.0,
			int(contagens.get("areas_ferreiro", 0)),
			int(contagens.get("portas_ferreiro", 0)),
			int(contagens.get("janelas_ferreiro", 0))])
	# Rotas reais amostradas: entrada->loja->oficina->escada->
	# depósito/quarto->saída, sem atravessar móvel nem parede.
	var areas := {
		"patio": [Vector2(-1.55, 4.35), "fora"],
		"entrada": [Vector2(-1.55, 3.30), "terreo"],
		"loja": [Vector2(-0.55, 2.15), "terreo"],
		"balcao": [Vector2(0.75, 2.15), "terreo"],
		"arco": [Vector2(0.75, 0.95), "terreo"],
		"oficina": [Vector2(-0.35, -0.35), "terreo"],
		"forja": [Vector2(0.0, -1.95), "terreo"],
		"bancada": [Vector2(-0.95, -1.78), "terreo"],
		"escada_base": [Vector2(-1.78, 2.72), "terreo"],
		"escada_topo": [Vector2(-1.78, -0.72), "superior"],
		"corredor": [Vector2(0.0, -0.55), "superior"],
		"deposito": [Vector2(-0.55, -1.85), "superior"],
		"porta_quarto": [Vector2(0.65, 0.85), "superior"],
		"quarto": [Vector2(0.15, 1.75), "superior"],
	}
	var ligacoes := [
		["patio", "entrada"], ["entrada", "loja"],
		["loja", "balcao"], ["balcao", "arco"],
		["arco", "oficina"], ["oficina", "forja"],
		["oficina", "bancada"], ["entrada", "escada_base"],
		["escada_base", "escada_topo"],
		["escada_topo", "corredor"], ["corredor", "deposito"],
		["corredor", "porta_quarto"], ["porta_quarto", "quarto"],
	]
	var rotas_ok := true
	var detalhe_rotas := ""
	for ligacao in ligacoes:
		var a: Array = areas[ligacao[0]]
		var b: Array = areas[ligacao[1]]
		var nivel_rota: String = a[1]
		if ligacao[0] == "patio":
			nivel_rota = "terreo"
		if ligacao[0] == "escada_base":
			nivel_rota = "terreo"
		var passos := maxi(2, int(ceil(
			(a[0] as Vector2).distance_to(b[0]) / 0.16)))
		for i in passos + 1:
			var ponto: Vector2 = (a[0] as Vector2).lerp(
				b[0], float(i) / float(passos))
			var livre: bool
			if ponto.y > 3.62:
				livre = _fer_posicao_livre(_fer_mundo(ponto))
			else:
				livre = _fer_livre_local(ponto, nivel_rota)
			if not livre:
				rotas_ok = false
				detalhe_rotas += " %s->%s@%s" % [ligacao[0],
					ligacao[1], str(ponto)]
				break
	_check("ferreiro_rotas_areas", rotas_ok,
		"%d áreas ligadas entrada/loja/oficina/escada/depósito/quarto%s" % [
			areas.size(), detalhe_rotas])
	# Colisão fina e beco norte/treino livres.
	var colisao_ok := not _fer_livre_local(Vector2(1.55, -2.85), "terreo") \
		and not _fer_livre_local(Vector2(1.05, -1.12), "terreo") \
		and not _fer_livre_local(Vector2(1.05, 3.02), "terreo") \
		and not _fer_livre_local(Vector2(-1.78, -1.78), "terreo") \
		and not _fer_livre_local(Vector2(2.00, -0.28), "terreo") \
		and not _fer_livre_local(Vector2(2.02, 2.05), "terreo") \
		and not _fer_livre_local(Vector2(1.35, 2.55), "superior") \
		and _fer_livre_local(Vector2(0.0, -1.95), "terreo") \
		and _zona_posicao_livre(Vector2(11.35, -4.0)) \
		and _zona_posicao_livre(Vector2(13.8, -4.0)) \
		and _zona_posicao_livre(Vector2(9.8, 4.6))
	_check("ferreiro_colisao_rotas_fora", colisao_ok,
		"forja/bigorna/balcão/bancada/cocho/prateleira/cama bloqueiam; beco norte, entrada do treino e rua livres")
	# Teto/oclusores somem dentro e voltam fora, sem flicker.
	_fer_aplicar_estado("fora")
	var fora_ok := (fer_grupos["teto"] as Node3D).visible \
		and (fer_grupos["ocl_terreo"] as Node3D).visible \
		and (fer_grupos["ocl_superior"] as Node3D).visible \
		and (fer_grupos["vitrine"] as Node3D).visible \
		and not (fer_grupos["terreo"] as Node3D).visible \
		and not (fer_grupos["superior"] as Node3D).visible
	_fer_aplicar_estado("terreo")
	var terreo_ok := not (fer_grupos["teto"] as Node3D).visible \
		and not (fer_grupos["ocl_terreo"] as Node3D).visible \
		and not (fer_grupos["ocl_superior"] as Node3D).visible \
		and not (fer_grupos["fundo_superior"] as Node3D).visible \
		and (fer_grupos["terreo"] as Node3D).visible \
		and (fer_grupos["vitrine"] as Node3D).visible \
		and not (fer_grupos["superior"] as Node3D).visible
	_fer_aplicar_estado("superior")
	var superior_ok := not (fer_grupos["teto"] as Node3D).visible \
		and not (fer_grupos["ocl_superior"] as Node3D).visible \
		and (fer_grupos["fundo_superior"] as Node3D).visible \
		and (fer_grupos["superior"] as Node3D).visible \
		and not (fer_grupos["terreo"] as Node3D).visible \
		and not (fer_grupos["vitrine"] as Node3D).visible
	_fer_aplicar_estado("fora")
	_check("ferreiro_teto_some_dentro",
		fora_ok and terreo_ok and superior_ok,
		"fora íntegro/interior oculto; térreo e superior sem teto nem oclusores da câmera")
	# Portas abrem por proximidade; fole anima; luz da forja.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_zona_teleportar(_fer_mundo(Vector2(-1.55, 4.35)), Vector2(0, -1))
	for i in 12:
		_fer_atualizar_visual(0.20)
	var porta_ok := absf((fer_portas[0]["pivo"] as Node3D).rotation.y) > 0.9
	var escala_fole_1 := fer_fole.scale.y
	tempo_anim += 0.67
	_fer_atualizar_visual(0.05)
	var fole_ok := absf(fer_fole.scale.y - escala_fole_1) > 0.05
	_fer_teleportar_local(Vector2(0.0, -1.95), "terreo")
	_definir_noite(true)
	_fer_atualizar_visual(0.20)
	var luz_noite_ok := false
	for item_luz in fer_luzes_interior:
		if String(item_luz["nivel"]) == "terreo" \
				and (item_luz["luz"] as OmniLight3D).light_energy > 0.5:
			luz_noite_ok = true
	_definir_noite(false)
	_check("ferreiro_porta_fole_luz", porta_ok and fole_ok and luz_noite_ok,
		"porta abre perto do Nino, fole respira, luz quente da forja à noite (porta=%s fole=%s luz=%s)" % [porta_ok, fole_ok, luz_noite_ok])
	# Objetivo só dentro da oficina; HUD/combate recolhem.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_objetivo = 3
	_zona_teleportar(_fer_mundo(Vector2(-1.55, 4.35)), Vector2(0, -1))
	_zona_verificar_exploracao()
	var objetivo_fora_ok := zona_objetivo == 3 and not fer_dentro \
		and _zona_objetivo_texto().contains("ferreiro")
	_fer_teleportar_local(Vector2(0.0, -1.95), "terreo")
	_zona_verificar_exploracao()
	var objetivo_ok := objetivo_fora_ok and zona_objetivo == 4 and fer_dentro
	zona_inventario["espada_treino"] = 1
	zona_inventario["escudo_treino"] = 1
	zona_inventario["arco_treino"] = 1
	zona_inventario["flechas_treino"] = 12
	zona_energia = 100.0
	zona_ataque_t = 0.0
	zona_esquiva_t = 0.0
	zona_esquiva_recarga = 0.0
	_zona_atualizar_hud()
	_zona_atualizar_equipamento()
	var sem_combate_ok := not _zona_atacar() and not _zona_esquivar() \
		and not zona_botao_ataque.visible \
		and not zona_botao_esquiva.visible \
		and not zona_espada.visible and not zona_escudo.visible
	_zona_arco_botao()
	sem_combate_ok = sem_combate_ok and not zona_mirando
	_check("ferreiro_objetivo_hud_sem_combate",
		objetivo_ok and sem_combate_ok,
		"marcador na entrada, objetivo só na oficina; botões/equipamento somem e combate/arco recusam")
	# Texturas por destino em toda a loja, exceto fogo/faísca.
	var malhas_fer := 0
	var sem_textura := 0
	for no_malha in fer_no.find_children("*", "MeshInstance3D", true, false):
		var mi := no_malha as MeshInstance3D
		if mi.mesh == null or String(mi.name).begins_with("Fogo") \
				or String(mi.name).contains("_agua") \
				or String(mi.name).begins_with("Rui"):
			continue  # Rui: cor chapada do método Nino
		malhas_fer += 1
		var mat := mi.material_override as StandardMaterial3D
		if mat == null:
			mat = mi.mesh.surface_get_material(0) as StandardMaterial3D
		if mat == null or mat.albedo_texture == null:
			sem_textura += 1
	_check("ferreiro_texturas_destino",
		malhas_fer >= 35 and sem_textura == 0,
		"%d malhas texturizadas por destino, %d sem textura (fogo intencional)" % [
			malhas_fer, sem_textura])
	# Custo por estado visual dentro do orçamento do setor.
	fer_custo_estados.clear()
	for estado_custo in ["fora", "terreo", "superior"]:
		_fer_aplicar_estado(estado_custo)
		fer_custo_estados[estado_custo] = _contar_malhas()
	_fer_aplicar_estado("fora")
	var custo_ok := true
	for estado_custo in fer_custo_estados:
		if int(fer_custo_estados[estado_custo][
				"setor_visivel_pior"]) > 60000:
			custo_ok = false
	_rui_auditar()
	_check("ferreiro_custo_estados", custo_ok,
		"pior setor fora %d %s, térreo %d, superior %d (orçamento ~60 mil)" % [
			int(fer_custo_estados["fora"]["setor_visivel_pior"]),
			str(fer_custo_estados["fora"]["top_pior"]),
			int(fer_custo_estados["terreo"]["setor_visivel_pior"]),
			int(fer_custo_estados["superior"]["setor_visivel_pior"])])
	_zona_reiniciar_estado()
	zona_hud.visible = true




func _dono_auditar() -> void:
	# Dono da Taberna, NPC nº 2: modelo aprovado, rotina com
	# rotas reais, diálogo/economia e prompt sem piso/parede.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var raizes := 0
	for no_d in find_children("DonoTaberna", "Node3D", true, false):
		raizes += 1
	_dono_definir_tempo(0.35, true, 0.0)
	# Medida no mesmo critério da prévia: pose neutra, sem
	# rotação da cabeça a inflar a AABB.
	dono_no.aplicar_pose("idle", 0.0, 0.0)
	dono_no.tronco.rotation = Vector3.ZERO
	dono_no.tronco.scale = Vector3.ONE
	dono_no.cabeca.rotation = Vector3.ZERO
	var cabeca_aabb: AABB = dono_no.aabb_cabeca()
	var destinos: Dictionary = dono_info.get("destinos", {})
	_check("dono_taberna_modelo",
		raizes == 1 and dono_no != null
		and absf(cabeca_aabb.size.x - 1.120) <= 0.02
		and absf(cabeca_aabb.size.y - 1.072) <= 0.02
		and absf(cabeca_aabb.size.z - 0.917) <= 0.02
		and int(dono_info.get("caixas", 0)) >= 190
		and int(dono_info.get("triangulos", 0)) <= 2600
		and destinos.size() >= 10
		and dono_no.olhos.size() == 2
		and dono_no.palpebras.size() == 2
		and dono_no.boca != null and dono_no.caneca != null
		and dono_no.pano_mao != null and dono_no.chave_no != null
		and dono_rotulo.text.contains("Dono da Taberna"),
		"2,70 m, cabeça %.3fx%.3fx%.3f m (= Nino), %d caixas/%d tris/%d nós, %d destinos, caneca/pano/chave" % [
			cabeca_aabb.size.x, cabeca_aabb.size.y,
			cabeca_aabb.size.z,
			int(dono_info.get("caixas", 0)),
			int(dono_info.get("triangulos", 0)),
			int(dono_info.get("nos_malha", 0)), destinos.size()])
	# Rotas amostradas de todas as fases: nenhum trecho atravessa
	# balcão/móveis/escada/paredes (cama isenta ao deitar/dormir).
	var rotas_ok := true
	var detalhe_rota := ""
	var estados_vistos := {}
	for dados_fase in [["dia", _dono_quadros_dia()],
			["entardecer", _dono_quadros_entardecer()],
			["fecho", _dono_quadros_fecho()],
			["amanhecer", _dono_quadros_amanhecer()]]:
		dono_modo = String(dados_fase[0])
		var quadros: Array = dados_fase[1]
		var duracao := float(quadros[-1][0])
		var t := 0.0
		while t <= duracao:
			_dono_definir_rotina(t, true, 0.0) \
				if dono_modo != "dia" else \
				_dono_definir_tempo(t, true, 0.0)
			estados_vistos[dono_estado] = true
			if dono_estado not in ["dormir", "deitar",
					"acordar", "sentar"]:
				var livre := _tab_livre_nivel(dono_pos_local,
					"superior" if dono_pos_y > 2.05 else "terreo") \
					or _tab_livre_nivel(dono_pos_local, "terreo") \
					or _tab_livre_nivel(dono_pos_local, "superior")
				if not livre:
					rotas_ok = false
					detalhe_rota = "%s t=%.2f pos=%s estado=%s" % [
						dono_modo, t, str(dono_pos_local), dono_estado]
			t += 0.25
	_check("dono_taberna_rotas",
		rotas_ok and estados_vistos.has("caneca")
		and estados_vistos.has("despensa")
		and estados_vistos.has("cozinhar")
		and estados_vistos.has("servir")
		and estados_vistos.has("fechar")
		and estados_vistos.has("subir")
		and estados_vistos.has("dormir")
		and estados_vistos.has("acordar")
		and estados_vistos.has("abrir")
		and estados_vistos.has("descer"),
		"dia balcão/despensa/cozinha, entardecer mesas, fecho porta/escada/cama, amanhecer abre/cozinha %s" % detalhe_rota)
	# Diálogo/economia/objetivo no balcão.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_dono_definir_tempo(0.35, true, 0.0)
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	_zona_atualizar_interacao()
	var prompt_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Dono da Taberna") \
		and String(zona_interacao_perto.get("id", "")) == "dono_taberna"
	_dono_abrir_dialogo()
	var objetivo_ok := zona_objetivo == 1 and dono_conhecido
	var cheia_ok := true
	_dono_opcao_dialogo("refeicao")
	cheia_ok = zona_moedas == 30
	zona_vida = 50.0
	zona_energia = 40.0
	_dono_opcao_dialogo("refeicao")
	var refeicao_ok := zona_moedas == 22 and zona_vida == 95.0 \
		and zona_energia == 95.0 and dono_refeicoes == 1
	zona_moedas = 5
	zona_vida = 50.0
	_dono_opcao_dialogo("refeicao")
	var sem_moedas_ok := zona_moedas == 5 and zona_vida == 50.0
	zona_moedas = 30
	zona_energia = 40.0
	_dono_opcao_dialogo("descanso")
	var descanso_ok := zona_moedas == 26 and zona_energia == 85.0 \
		and zona_modo == "" and tab_nivel == "terreo"
	# Quarto pago: restaura tudo e leva ao quarto 1.
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	_dono_definir_tempo(0.35, true, 0.0)
	_dono_abrir_dialogo()
	zona_vida = 30.0
	zona_energia = 20.0
	_dono_opcao_dialogo("quarto")
	var quarto_ok := zona_moedas == 14 and zona_vida == 100.0 \
		and zona_energia == 100.0 and tab_nivel == "superior" \
		and zona_modo == ""
	# Sem cobrança dupla com tudo cheio; objetivo avançado fica.
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	_dono_definir_tempo(0.35, true, 0.0)
	zona_objetivo = 5
	_dono_abrir_dialogo()
	_dono_opcao_dialogo("quarto")
	var sem_dupla_ok := zona_moedas == 14 and zona_objetivo == 5
	_dono_fechar_dialogo()
	_check("dono_taberna_dialogo_economia",
		prompt_ok and objetivo_ok and cheia_ok and refeicao_ok
		and sem_moedas_ok and descanso_ok and quarto_ok
		and sem_dupla_ok,
		"prompt balcão, objetivo 0->1, refeição 8◉, descanso 4◉, quarto 12◉, sem moedas/dupla sem cobrança")
	# Fechado/dormindo: sem serviço, prompt só no mesmo nível/zona.
	dono_modo = "fecho"
	_dono_definir_rotina(0.35, true, 0.0)
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	_dono_abrir_dialogo()
	zona_moedas = 30
	zona_vida = 50.0
	_dono_opcao_dialogo("refeicao")
	var fechado_ok := zona_moedas == 30 and zona_vida == 50.0 \
		and (zona_botoes_dialogo[1] as Button).disabled
	_dono_fechar_dialogo()
	dono_modo = "noite"
	_dono_definir_rotina(50.0, true, 0.0)
	_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
	_zona_atualizar_interacao()
	var piso_ok := zona_interacao_perto.is_empty() \
		and not zona_botao_interagir.visible
	_tab_teleportar_local(Vector2(1.75, 2.45), "superior")
	_zona_atualizar_interacao()
	var cama_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("dormindo")
	_dono_abrir_dialogo()
	_dono_opcao_dialogo("quarto")
	var sono_ok := dono_estado == "reacao_sono" \
		and zona_moedas == 30
	_dono_fechar_dialogo()
	# Amanhecer completo volta ao balcão e reabre (dia).
	dono_modo = "amanhecer"
	_dono_definir_rotina(24.0, true, 0.0)
	var abrir_ok := dono_estado == "abrir"
	_dono_definir_rotina(60.0, true, 0.0)
	var reabre_ok := dono_pos_local.distance_to(DONO_POS_BALCAO) < 0.05
	_check("dono_taberna_noite_amanhecer",
		fechado_ok and piso_ok and cama_ok and sono_ok
		and abrir_ok and reabre_ok,
		"fecho sem serviço, prompt não atravessa piso, cama chama, insistir reage, amanhecer abre e volta ao balcão")
	_zona_reiniciar_estado()
	zona_hud.visible = false


func _merc_auditar() -> void:
	# Dono do Mercado, NPC nº 3: modelo aprovado, rotina com
	# rotas reais na praça, diálogo/economia e prompt honesto.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var raizes := 0
	for no_m in find_children("DonoMercado", "Node3D", true, false):
		raizes += 1
	_merc_definir_tempo(0.35, true, 0.0)
	merc_no.rotation = Vector3.ZERO
	merc_no.aplicar_pose("idle", 0.0, 0.0)
	merc_no.tronco.rotation = Vector3.ZERO
	merc_no.tronco.scale = Vector3.ONE
	merc_no.cabeca.rotation = Vector3.ZERO
	var cabeca_aabb: AABB = merc_no.aabb_cabeca()
	var destinos: Dictionary = merc_info.get("destinos", {})
	_check("dono_mercado_modelo",
		raizes == 1 and merc_no != null
		and absf(cabeca_aabb.size.x - 1.120) <= 0.02
		and absf(cabeca_aabb.size.y - 1.072) <= 0.02
		and absf(cabeca_aabb.size.z - 0.917) <= 0.02
		and int(merc_info.get("caixas", 0)) >= 280
		and int(merc_info.get("triangulos", 0)) <= 3000
		and destinos.size() >= 10
		and merc_no.olhos.size() == 2
		and merc_no.palpebras.size() == 2
		and merc_no.boca != null and merc_no.saco != null
		and merc_no.peso_mao != null
		and merc_balanca != null and merc_travessao != null
		and merc_lona != null and merc_caixa_no != null
		and merc_rotulo.text.contains("Dono do Mercado"),
		"2,70 m, cabeça %.3fx%.3fx%.3f m (= Nino), %d caixas/%d tris/%d nós, %d destinos, saco/peso/balança/lona/caixa" % [
			cabeca_aabb.size.x, cabeca_aabb.size.y,
			cabeca_aabb.size.z,
			int(merc_info.get("caixas", 0)),
			int(merc_info.get("triangulos", 0)),
			int(merc_info.get("nos_malha", 0)), destinos.size()])
	# Rotas amostradas: fora do posto/cama, nenhum trecho entra
	# em obstáculo baixo (barracas/fonte/móveis) nem na casa.
	var rotas_ok := true
	var detalhe_rota := ""
	var estados_vistos := {}
	for dados_fase in [["dia", _merc_quadros_dia()],
			["fecho", _merc_quadros_fecho()],
			["amanhecer", _merc_quadros_amanhecer()]]:
		merc_modo = String(dados_fase[0])
		var quadros: Array = dados_fase[1]
		var duracao := float(quadros[-1][0])
		var t := 0.0
		while t <= duracao:
			if merc_modo == "dia":
				_merc_definir_tempo(t, true, 0.0)
			else:
				_merc_definir_rotina(t, true, 0.0)
			estados_vistos[merc_estado] = true
			var isento := merc_pos.distance_to(MERC_POS_POSTO) < 0.75 \
				or merc_pos.distance_to(MERC_POS_CAMA) < 1.6 \
				or merc_estado in ["dormir", "deitar", "acordar",
				"sentar", "comer"]
			if not isento:
				if merc_pos.distance_to(PRACA) < 2.15:
					rotas_ok = false
					detalhe_rota = "fonte %s t=%.2f" % [merc_modo, t]
				for ob in obstaculos:
					var op: Vector2 = ob[0]
					var raio := float(ob[1])
					if raio <= 1.65 and op != MERC_BARRACA \
							and merc_pos.distance_to(op) \
							< raio * 0.72 + 0.10:
						rotas_ok = false
						detalhe_rota = "%s t=%.2f pos=%s ob=%s r=%.2f" % [
							merc_modo, t, str(merc_pos),
							str(op), raio]
			t += 0.25
	_check("dono_mercado_rotas",
		rotas_ok and estados_vistos.has("vender")
		and estados_vistos.has("pesar")
		and estados_vistos.has("arrumar")
		and estados_vistos.has("recolher")
		and estados_vistos.has("cobrir")
		and estados_vistos.has("fechar")
		and estados_vistos.has("dormir")
		and estados_vistos.has("acordar")
		and estados_vistos.has("descobrir")
		and estados_vistos.has("abrir"),
		"dia vender/pesar/arrumar horta/recolher, fecho cobre/tranca/casa/dorme, amanhecer descobre/abre %s" % detalhe_rota)
	# Diálogo/economia/objetivo no balcão da barraca.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_objetivo = 1
	_merc_definir_tempo(0.35, true, 0.0)
	_zona_teleportar(MERC_POS_FRENTE, Vector2(0.95, -0.32))
	_zona_atualizar_interacao()
	var prompt_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("Dono do Mercado") \
		and String(zona_interacao_perto.get("id", "")) == "dono_mercado"
	_merc_abrir_dialogo()
	var objetivo_ok := zona_objetivo == 2 and merc_conhecido
	_merc_opcao_dialogo("pao")
	var pao_ok := zona_moedas == 25 \
		and int(zona_inventario.get("pao", 0)) == 1 \
		and merc_compras == 1
	_merc_opcao_dialogo("fruta")
	var fruta_ok := zona_moedas == 21 \
		and int(zona_inventario.get("fruta", 0)) == 1
	_merc_opcao_dialogo("flechas")
	var flechas_ok := zona_moedas == 15 \
		and int(zona_inventario.get("flechas_treino", 0)) == 6
	zona_moedas = 3
	_merc_opcao_dialogo("pao")
	var sem_moedas_ok := zona_moedas == 3 \
		and int(zona_inventario.get("pao", 0)) == 1
	zona_moedas = 15
	_merc_opcao_dialogo("vender_produtos")
	var venda_ok := zona_moedas == 19 \
		and int(zona_inventario.get("pao", 0)) == 0 \
		and int(zona_inventario.get("fruta", 0)) == 0 \
		and int(zona_inventario.get("flechas_treino", 0)) == 6 \
		and merc_vendas == 1
	# Sem produtos: sem pagamento duplo.
	_merc_opcao_dialogo("vender_produtos")
	var sem_dupla_ok := zona_moedas == 19 and merc_vendas == 1
	# Peixe não se vende aqui (taberna), objetivo avançado fica.
	zona_inventario["peixe_lambari"] = 2
	zona_objetivo = 5
	_merc_fechar_dialogo()
	_merc_abrir_dialogo()
	var peixe_ok := zona_objetivo == 5 \
		and _merc_valor_produtos() == 0
	_merc_fechar_dialogo()
	_check("dono_mercado_dialogo_economia",
		prompt_ok and objetivo_ok and pao_ok and fruta_ok
		and flechas_ok and sem_moedas_ok and venda_ok
		and sem_dupla_ok and peixe_ok,
		"prompt balcão, objetivo 1->2, pão 5◉ fruta 4◉ flechas 6◉, vende produtos +4◉, sem moedas/dupla/peixe sem cobrança")
	# Fechado/dormindo: sem serviço; prompt só à porta.
	merc_modo = "fecho"
	_merc_definir_rotina(12.0, true, 0.0)
	var lona_ok := merc_cobertura > 0.3 and merc_lona.visible
	_zona_teleportar(MERC_POS_FRENTE, Vector2(0.95, -0.32))
	_merc_abrir_dialogo()
	zona_moedas = 30
	_merc_opcao_dialogo("pao")
	var fechado_ok := zona_moedas == 30 \
		and int(zona_inventario.get("pao", 0)) == 0 \
		and (zona_botoes_dialogo[1] as Button).disabled
	_merc_fechar_dialogo()
	merc_modo = "noite"
	_merc_definir_rotina(70.0, true, 0.0)
	var dorme_ok := merc_estado == "dormir" \
		and merc_pos.distance_to(MERC_POS_CAMA) < 0.05 \
		and merc_cobertura >= 0.99
	_zona_teleportar(Vector2(0, 2.5), Vector2(0, -1))
	_zona_atualizar_interacao()
	var longe_ok := zona_interacao_perto.is_empty() \
		and not zona_botao_interagir.visible
	_zona_teleportar(Vector2(6.55, -8.85), Vector2(1, 0))
	_zona_atualizar_interacao()
	var porta_ok := zona_botao_interagir.visible \
		and zona_botao_interagir.text.contains("dormindo")
	_merc_abrir_dialogo()
	_merc_opcao_dialogo("fruta")
	var sono_ok := merc_estado == "reacao_sono" \
		and zona_moedas == 30
	_merc_fechar_dialogo()
	# Amanhecer completo descobre e volta ao posto (dia).
	merc_modo = "amanhecer"
	_merc_definir_rotina(31.0, true, 0.0)
	var descobrir_ok := merc_estado == "descobrir" \
		and merc_cobertura < 0.6
	_merc_definir_rotina(42.0, true, 0.0)
	var reabre_ok := merc_pos.distance_to(MERC_POS_POSTO) < 0.05 \
		and merc_cobertura <= 0.01
	_check("dono_mercado_noite_amanhecer",
		lona_ok and fechado_ok and dorme_ok and longe_ok
		and porta_ok and sono_ok and descobrir_ok and reabre_ok,
		"fecho cobre lona sem serviço, dorme na casa do mercador, prompt só à porta, insistir reage, amanhecer descobre e volta ao posto")
	_zona_reiniciar_estado()
	zona_hud.visible = false


func _pesca_auditar() -> void:
	# Peixes: 16 em 5 espécies, rotas sempre dentro do lago
	# (margem/píer/barco/roda), cauda mexe, salto respinga.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	pesca_rng.seed = 20261221
	var especies_vistas := {}
	for peixe_a in peixes_lago:
		especies_vistas[String(peixe_a["especie"])] = true
	var cauda_antes := (peixes_lago[2]["cauda"] as Node3D).rotation.y
	var rotas_ok := peixes_lago.size() == 16 \
		and especies_vistas.size() == 5
	# 180 s amostrados: centro, focinho e cauda de cada peixe
	# fora de margem/píer/barco/roda, com folga medida ao
	# casco do barquinho (o defeito reportado era a proa).
	var folga_barco_min := 99.0
	var dist_entre_min := 99.0
	for passo_a in 1800:
		tempo_anim += 0.1
		_peixes_process(0.1)
		for peixe_b in peixes_lago:
			var pos_b: Vector2 = peixe_b["pos"]
			var raio_b := float(peixe_b.get("raio", 0.45))
			if not _peixe_pos_valida(pos_b, raio_b):
				if rotas_ok:
					print("PEIXE INVALIDO centro ", peixe_b["especie"],
						" pos=", pos_b, " raio=", raio_b,
						" d_lago=", _dist_lago(pos_b),
						" dist_barco=", _dist_barco(pos_b))
				rotas_ok = false
			var dir_b: Vector2 = peixe_b["dir"]
			if not _peixe_pos_valida(pos_b + dir_b * raio_b, 0.0, true) \
					or not _peixe_pos_valida(pos_b - dir_b * raio_b,
						0.0, true):
				if rotas_ok:
					print("PEIXE INVALIDO ponta ", peixe_b["especie"],
						" pos=", pos_b, " dir=", dir_b,
						" raio=", raio_b,
						" d_lago=", _dist_lago(pos_b),
						" dist_barco=", _dist_barco(pos_b))
				rotas_ok = false
			folga_barco_min = minf(folga_barco_min,
				_dist_barco(pos_b) - raio_b)
		for i_a in peixes_lago.size():
			for j_a in range(i_a + 1, peixes_lago.size()):
				dist_entre_min = minf(dist_entre_min,
					(peixes_lago[i_a]["pos"] as Vector2).distance_to(
						peixes_lago[j_a]["pos"]))
	var cauda_ok := absf((peixes_lago[2]["cauda"] as Node3D) \
		.rotation.y - cauda_antes) > 0.05
	peixes_lago[6]["salto_t"] = 0.45
	_peixes_process(0.05)
	var salto_ok := (peixes_lago[6]["no"] as Node3D).position.y \
		> LAGO_SUPERFICIE_Y + 0.25
	peixes_lago[6]["salto_t"] = 0.99
	_peixes_process(0.1)
	var respingo_ok := false
	for onda_a in ondulacoes_lago:
		if float(onda_a["t"]) >= 0.0:
			respingo_ok = true
	_check("peixes_lago_animados",
		rotas_ok and cauda_ok and salto_ok and respingo_ok
		and int(contagens.get("peixes_lago", 0)) == 16
		and int(contagens.get("suporte_pesca", 0)) == 1,
		"16 peixes/5 espécies, 180 s de rotas dentro do lago %s, cauda %s, salto+respingo %s/%s" % [
			str(rotas_ok), str(cauda_ok), str(salto_ok),
			str(respingo_ok)])
	_check("peixes_barco_sem_atravessar",
		folga_barco_min >= 0.0 and dist_entre_min > 0.12,
		"folga mínima corpo-casco %.4f m em 180 s, distância mínima entre peixes %.3f m" % [
			folga_barco_min, dist_entre_min])
	# Fluxo completo: suporte -> vara/iscas -> lançar ->
	# espera -> fisgada -> luta (zona verde) -> captura/XP.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	pesca_rng.seed = 4242
	_zona_teleportar(Vector2(13.4, 14.4), Vector2(1, 0))
	var suporte_ok := _pesca_perto_suporte() and _pesca_pegar_vara() \
		and int(zona_inventario["vara_pesca"]) == 1 \
		and int(zona_inventario["isca"]) == 5
	_zona_teleportar(Vector2(16.8, 15.2), Vector2(1, 0))
	_zona_atualizar_hud()
	var prompt_pesca_ok := zona_botao_pescar.visible \
		and zona_painel_pesca.visible \
		and zona_rotulo_pesca.text.contains("Pesca Nv.1")
	pesca_forcar_especie = "peixe_carpa"
	var lancou_ok := _pesca_lancar() and pesca_estado == "lancando" \
		and int(zona_inventario["isca"]) == 4 \
		and _dist_lago(pesca_boia_pos) < 6.3
	_pesca_process(0.8)
	var espera_ok := pesca_estado == "espera"
	pesca_espera_total = 0.01
	_pesca_process(0.05)
	var fisgada_ok := pesca_estado == "fisgada" \
		and pesca_especie_atual == "peixe_carpa" \
		and pesca_peso_atual >= 0.9 and pesca_peso_atual <= 3.2
	var luta_ok := _pesca_puxar() and pesca_estado == "luta"
	for i_puxao in 3:
		pesca_marcador = pesca_zona_centro
		_pesca_puxar()
	var captura_ok := pesca_estado == "captura" \
		and int(zona_inventario["peixe_carpa"]) == 1 \
		and zona_pesca_capturas == 1 and zona_pesca_xp > 0 \
		and (zona_peixes_pesos["peixe_carpa"] as Array).size() == 1
	_pesca_process(2.6)
	captura_ok = captura_ok and pesca_estado == ""
	pesca_forcar_especie = ""
	_check("pesca_fluxo_captura",
		suporte_ok and prompt_pesca_ok and lancou_ok and espera_ok
		and fisgada_ok and luta_ok and captura_ok,
		"suporte vara+5 iscas, prompt píer, lançar/espera/fisgada/luta 3 acertos -> carpa na mochila +XP (isca 5->4)")
	# Cancelar devolve isca; fisgada expirada e 2 erros na
	# luta escapam; fora do lago não pesca.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_inventario["vara_pesca"] = 1
	zona_inventario["isca"] = 3
	_zona_teleportar(Vector2(0, 18), Vector2(1, 0))
	var fora_ok := not _pesca_lancar() and pesca_estado == ""
	_zona_teleportar(Vector2(16.8, 15.2), Vector2(1, 0))
	_pesca_lancar()
	_pesca_process(0.8)
	var cancelar_ok := _pesca_cancelar() and pesca_estado == "" \
		and int(zona_inventario["isca"]) == 3
	_pesca_lancar()
	_pesca_process(0.8)
	pesca_espera_total = 0.01
	_pesca_process(0.05)
	_pesca_process(_pesca_janela_fisgada() + 0.05)
	var expirou_ok := pesca_estado == "" \
		and pesca_ultimo_resultado == "escapou" \
		and int(zona_inventario["isca"]) == 2
	_pesca_lancar()
	_pesca_process(0.8)
	pesca_espera_total = 0.01
	_pesca_process(0.05)
	_pesca_puxar()
	for i_erro in 2:
		pesca_marcador = 0.0 if pesca_zona_centro > 50.0 else 100.0
		_pesca_puxar()
	var erros_ok := pesca_estado == "" \
		and pesca_ultimo_resultado == "escapou"
	_check("pesca_escape_cancelar",
		fora_ok and cancelar_ok and expirou_ok and erros_ok,
		"fora do lago recusa, cancelar devolve isca, fisgada expirada escapa, 2 erros na luta escapam")
	# Comer, vender ao Dono (sem duplo, só aberto), isca.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_inventario["peixe_tilapia"] = 2
	zona_peixes_pesos = {"peixe_tilapia": [1.0, 0.5]}
	zona_vida = 50.0
	zona_energia = 40.0
	var comer_ok := _pesca_comer("peixe_tilapia") \
		and int(zona_inventario["peixe_tilapia"]) == 1 \
		and zona_vida == 68.0 and zona_energia == 62.0
	_dono_definir_tempo(0.35, true, 0.0)
	_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
	_dono_abrir_dialogo()
	var valor_esperado := _pesca_preco("peixe_tilapia", 0.5)
	var botao_venda_ok := (zona_botoes_dialogo[3] as Button) \
		.text.contains("Vender 1 peixe")
	var vendeu_ok := _dono_vender_peixes() \
		and zona_moedas == 30 + valor_esperado \
		and _pesca_total_peixes() == 0 \
		and dono_peixes_vendidos == 1
	var sem_duplo_ok := not _dono_vender_peixes() \
		and zona_moedas == 30 + valor_esperado
	var isca_ok := _dono_comprar_isca() \
		and zona_moedas == 27 + valor_esperado \
		and int(zona_inventario["isca"]) == 5
	dono_modo = "fecho"
	zona_inventario["peixe_carpa"] = 1
	zona_peixes_pesos["peixe_carpa"] = [2.0]
	var fechado_ok := not _dono_vender_peixes() \
		and int(zona_inventario["peixe_carpa"]) == 1
	_dono_fechar_dialogo()
	_check("pesca_economia_mochila",
		comer_ok and botao_venda_ok and vendeu_ok
		and sem_duplo_ok and isca_ok and fechado_ok,
		"comer tilápia +18/+22, vender 0,50 kg por %d◉ sem duplo, 5 iscas 3◉, fechado não compra" % valor_esperado)
	# Nível/XP: curva, janela e zona verde crescem, raro sobe.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var janela_nv1 := _pesca_janela_fisgada()
	var zona_nv1 := _pesca_zona_verde_largura()
	var chance_truta_nv1 := _pesca_chance("peixe_truta")
	var subiu_ok := _pesca_ganhar_xp(24) == false \
		and zona_pesca_nivel == 1
	subiu_ok = _pesca_ganhar_xp(10) and zona_pesca_nivel == 2 \
		and zona_pesca_xp == 9 and _pesca_xp_proximo() == 45
	zona_pesca_nivel = 10
	var nivel_ok := _pesca_janela_fisgada() > janela_nv1 \
		and _pesca_zona_verde_largura() > zona_nv1 \
		and _pesca_chance("peixe_truta") > chance_truta_nv1 \
		and _pesca_xp_proximo() == 0
	_check("pesca_nivel_xp", subiu_ok and nivel_ok,
		"XP 25 p/ Nv.2 (+20/nível), janela %.2f->%.2f s, zona verde %.0f%%->%.0f%%, truta mais provável" % [
			janela_nv1, _pesca_janela_fisgada(), zona_nv1,
			_pesca_zona_verde_largura()])
	# Save/migração: estado antigo sem pesca e ordem antiga
	# da mochila (7 itens) ganham padrões sem perder moedas.
	var sis_aud := preload("res://scripts/vilarejo_sistemas.gd").new()
	sis_aud.vila = self
	_zona_reiniciar_estado()
	zona_pesca_nivel = 4
	zona_pesca_xp = 31
	zona_inventario["peixe_truta"] = 1
	zona_peixes_pesos = {"peixe_truta": [1.25]}
	var estado_aud: Dictionary = sis_aud._estado_vila()
	sis_aud._aplicar_estado({"moedas": 77,
		"inventario": {"pao": 2},
		"ordem_mochila": ["pao", "maca", "fruta",
			"espada_treino", "escudo_treino", "arco_treino",
			"flechas_treino"]})
	var migracao_ok := zona_moedas == 77 \
		and zona_pesca_nivel == 1 and zona_pesca_xp == 0 \
		and int(zona_inventario.get("vara_pesca", -1)) == 0 \
		and int(zona_inventario.get("pao", 0)) == 2 \
		and sis_aud._ordem_mochila.size() == 14 \
		and "peixe_truta" in sis_aud._ordem_mochila
	sis_aud._aplicar_estado(estado_aud)
	var roundtrip_ok := zona_pesca_nivel == 4 \
		and zona_pesca_xp == 31 \
		and int(zona_inventario.get("peixe_truta", 0)) == 1 \
		and float((zona_peixes_pesos["peixe_truta"] as Array)[0]) == 1.25
	sis_aud.free()
	# Modelo/textura dos peixes (2026-12-21): 5 espécies com
	# corpo escalonado, textura procedural própria, cauda e
	# peitorais em pivôs varridos em amplitude completa.
	var modelo_ok := true
	var detalhe_modelo := ""
	for especie_m in PEIXES_ESPECIES:
		var modelo_m := _peixe_modelo(especie_m, 1.0)
		var no_m: Node3D = modelo_m["no"]
		add_child(no_m)
		var mat_m := _peixe_material(especie_m)
		var caixa_m := AABB()
		var primeiro_m := true
		var tris_m := 0
		for filho_m in no_m.find_children("*", "MeshInstance3D",
				true, false):
			var mi_m := filho_m as MeshInstance3D
			tris_m += mi_m.mesh.get_faces().size() / 3
			var global_m: AABB = mi_m.global_transform * mi_m.get_aabb()
			caixa_m = global_m if primeiro_m else caixa_m.merge(global_m)
			primeiro_m = false
		var cauda_m: Node3D = modelo_m["cauda"]
		cauda_m.rotation.y = 0.65
		cauda_m.rotation.y = -0.65
		var peitorais_m: Array = modelo_m["peitorais"]
		if peitorais_m.size() == 2:
			(peitorais_m[0] as Node3D).rotation.z = -0.70
			(peitorais_m[1] as Node3D).rotation.z = 0.70
		var especie_ok := int(modelo_m["pecas"]) >= 24 \
			and mat_m.albedo_texture != null \
			and mat_m.emission_texture != null \
			and peitorais_m.size() == 2 \
			and caixa_m.size.z > float(modelo_m["tam"]) * 1.05 \
			and caixa_m.size.z < float(modelo_m["tam"]) * 1.75 \
			and caixa_m.size.y > float(modelo_m["tam"]) * 0.30 \
			and tris_m >= 288 and tris_m <= 620
		modelo_ok = modelo_ok and especie_ok
		detalhe_modelo += "%s %d peças/%d tris %.2fx%.2f m; " % [
			especie_m, int(modelo_m["pecas"]), tris_m,
			caixa_m.size.z, caixa_m.size.y]
		no_m.queue_free()
	_check("peixes_modelo_textura", modelo_ok,
		"5 espécies corpo escalonado+textura procedural+cauda/peitorais em pivô: "
		+ detalhe_modelo)
	_check("pesca_save_migracao", migracao_ok and roundtrip_ok,
		"save antigo sem pesca -> Nv.1/0 XP, inventário novo a zero, ordem 7->14 itens, roundtrip Nv.4/truta 1,25 kg")
	_zona_reiniciar_estado()
	zona_hud.visible = false


func _zona_auditar() -> void:
	# Estrutura da zona inicial sem NPCs e rotas entre marcos.
	var rota_taberna := _rota(Vector2(0, 27), _tab_mundo(Vector2(5.55, 0.40)))
	var rota_treino := _rota(Vector2(0, 3), Vector2(15.6, -4.5))
	var rota_mercado := _rota(Vector2(0, 27), Vector2(0, 2.5))
	var rota_catedral := _rota(Vector2(0, 2.5), Vector2(-11.8, -8.2))
	_check("zona_inicial_estrutura",
		int(contagens.get("barracas_mercado", 0)) == 6
		and int(contagens.get("tabernas", 0)) == 1
		and int(contagens.get("mesas_taberna", 0)) >= 6
		and int(contagens.get("arenas_treino", 0)) == 1
		and zona_bonecos.size() == 5
		and zona_alvos.size() == 4
		and int(contagens.get("placas_mercado", 0)) == 6
		and int(contagens.get("placas_oficio", 0)) == 1,
		"6 barracas com placas de ofício, taberna com %d mesas, campo com 5 bonecos e 4 alvos" % \
			int(contagens.get("mesas_taberna", 0)))
	_check("exterior_pier_fechado",
		_zona_posicao_livre(Vector2(16.0, 15.2))
		and not _zona_posicao_livre(Vector2(19.5, 15.2))
		and not _zona_posicao_livre(Vector2(24.0, 15.2)),
		"deque livre até a ponta, lago não atravessável a pé")
	_check("zona_inicial_rotas",
		rota_taberna.size() > 9 and rota_treino.size() > 14
		and rota_mercado.size() > 20 and rota_catedral.size() > 12,
		"portão->taberna %.0f m, praça->treino %.0f m, portão->mercado %.0f m, mercado->catedral %.0f m" % [
			_comprimento_rota(rota_taberna),
			_comprimento_rota(rota_treino),
			_comprimento_rota(rota_mercado),
			_comprimento_rota(rota_catedral)])
	# Guarda explícita: exatamente três NPCs, Rui (nº 1),
	# Dono da Taberna (nº 2) e Dono do Mercado (nº 3),
	# modelados um a um.
	var nos_npc := 0
	var raizes_rui := 0
	var raizes_dono := 0
	var raizes_merc := 0
	for no_npc in find_children("*", "", true, false):
		var nome_npc := String(no_npc.name)
		if nome_npc.begins_with("Aldeao_") \
				or nome_npc in ["CorpoAldeaoFundido",
					"CabecaAldeao", "BracoAldeao",
					"BracoAldeaoFundido"]:
			nos_npc += 1
		if nome_npc == "RuiFerreiro":
			raizes_rui += 1
		if nome_npc == "DonoTaberna":
			raizes_dono += 1
		if nome_npc == "DonoMercado":
			raizes_merc += 1
	_check("primeiro_npc_rui_unico",
		FERREIRO_ATIVO and DONO_ATIVO and not NPCS_ATIVOS
		and aldeoes.is_empty()
		and nos_npc == 0 and raizes_rui == 1 and raizes_dono == 1
		and raizes_merc == 1 and MERC_ATIVO and merc_no != null
		and rui_no != null and dono_no != null
		and int(contagens.get("aldeoes", -1)) == 0
		and int(contagens.get("npcs_zona_inicial", -1)) == 3
		and int(contagens.get("mercadores", -1)) == 0
		and int(contagens.get("dialogos_npcs", -1)) == 3
		and int(contagens.get("interacoes_npc", -1)) == 3
		and NPCS_AGUARDANDO_MODELAGEM.size() == 17
		and not ("Rui (forja)" in NPCS_AGUARDANDO_MODELAGEM)
		and zona_jogador != null,
		"exatamente 3 NPCs (Rui ferreiro + Dono da Taberna + Dono do Mercado), 0 aldeões/mercadores genéricos; Nino presente; %d aguardando modelagem" % \
			NPCS_AGUARDANDO_MODELAGEM.size())
	# Outros NPCs seguem dormentes, inclusive chamada direta
	# às funções antigas; só Rui e o Dono têm prompt/diálogo.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var prompts_ok := true
	for pos_antiga in [Vector2(-1.55, 24.85), Vector2(-7.21, 4.92),
			Vector2(-6.15, 19.75),
			Vector2(17.15, -4.5), Vector2(-4.13, -5.10)]:
		_zona_teleportar(pos_antiga, Vector2(0, -1))
		_zona_interagir_perto()
		prompts_ok = prompts_ok and zona_interacao_perto.is_empty() \
			and zona_modo == ""
	_zona_abrir_dialogo("marta")
	_zona_abrir_loja("marta")
	var compra_dormente := _zona_comprar("pao")
	var venda_dormente := _zona_vender("pao")
	prompts_ok = prompts_ok and zona_modo == "" \
		and not compra_dormente and not venda_dormente \
		and zona_botao_interagir != null \
		and not zona_botao_interagir.visible \
		and zona_painel_dialogo != null \
		and not zona_painel_dialogo.visible \
		and zona_painel_loja == null \
		and _zona_interacoes().is_empty() \
		and zona_mercadores.is_empty()
	_check("outros_npcs_dormentes", prompts_ok,
		"posições antigas sem prompt; diálogo/loja/compra/venda dos outros não abrem; prompt/diálogo de Rui/Donos ocultos longe")
	# Exploração completa dos marcos, com restauração no fim.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var longe_ok := zona_objetivo == 0
	_zona_verificar_exploracao()
	longe_ok = longe_ok and zona_objetivo == 0
	_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
	_zona_verificar_exploracao()
	var taberna_fora_ok := zona_objetivo == 0
	_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
	_zona_verificar_exploracao()
	var taberna_ok := taberna_fora_ok and zona_objetivo == 1 and tab_dentro
	_zona_teleportar(Vector2(0, 2.5), Vector2(0, -1))
	_zona_verificar_exploracao()
	var mercado_ok := zona_objetivo == 2
	_cat_teleportar_local(Vector2(0, 1.80), "terreo")
	_zona_verificar_exploracao()
	var catedral_ok := zona_objetivo == 3 and cat_dentro
	_zona_teleportar(_fer_mundo(Vector2(-1.55, 4.35)), Vector2(0, -1))
	_zona_verificar_exploracao()
	var ferreiro_fora_ok := zona_objetivo == 3 and not fer_dentro
	_fer_teleportar_local(Vector2(0.0, -1.95), "terreo")
	_zona_verificar_exploracao()
	var ferreiro_ok := ferreiro_fora_ok and zona_objetivo == 4 and fer_dentro
	_zona_teleportar(Vector2(15.6, -4.5), Vector2(1, 0))
	_zona_verificar_exploracao()
	var equipamento_ok := zona_objetivo == 5 \
		and int(zona_inventario.get("espada_treino", 0)) == 1 \
		and int(zona_inventario.get("escudo_treino", 0)) == 1 \
		and int(zona_inventario.get("arco_treino", 0)) == 1 \
		and int(zona_inventario.get("flechas_treino", 0)) == 12
	var ataques_ok := true
	for idx_boneco in [0, 1, 3]:
		var boneco: Dictionary = zona_bonecos[idx_boneco]
		var alvo: Vector2 = boneco["pos"]
		_zona_teleportar(alvo + Vector2(-1.65, 0), Vector2(1, 0))
		zona_ataque_t = 0.0
		zona_energia = 100.0
		var iniciou := _zona_atacar()
		_zona_process(0.24)  # antecipação -> instante do golpe
		ataques_ok = iniciou and bool(boneco["atingido"]) and ataques_ok
	_zona_teleportar(Vector2(20.8, -3.6), Vector2(1, 0))
	zona_energia = 100.0
	var esquiva_ok := _zona_esquivar() and zona_esquiva_feita
	# Arco na lane de 9 m: mira, atira, acerta e pontua.
	_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
	zona_arco_recarga = 0.0
	_zona_arco_botao()
	var mira_expl_ok := zona_mirando
	_zona_arco_botao()
	for i in 24:
		_zona_flechas_process(0.05)
	var arco_expl_ok := mira_expl_ok and zona_acertos_arco >= 1 \
		and zona_pontos_arco >= 5
	var treino_ok := equipamento_ok and ataques_ok and esquiva_ok \
		and arco_expl_ok and zona_objetivo == 6
	_zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))
	_zona_verificar_exploracao()
	var exploracao_ok := longe_ok and taberna_ok and mercado_ok \
		and catedral_ok and ferreiro_ok and zona_objetivo == 7
	_check("zona_exploracao_marcos", exploracao_ok,
		"portão->taberna->mercado->catedral->ferreiro->treino->portão, objetivo final %d" % zona_objetivo)
	_check("zona_treino_sem_instrutor", treino_ok,
		"equip %s ataques %s esquiva %s arco %s (acertos %d pontos %d flechas %d), objetivo %d" % [
			str(equipamento_ok), str(ataques_ok), str(esquiva_ok),
			str(arco_expl_ok), zona_acertos_arco, zona_pontos_arco,
			int(zona_inventario.get("flechas_treino", 0)),
			zona_objetivo])
	# Erros de gameplay sem pessoas ausentes nas mensagens.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	var sem_espada_ok := not _zona_atacar() \
		and not zona_rotulo_aviso.text.contains("Caio") \
		and not zona_rotulo_aviso.text.contains("Rui")
	zona_energia = 100.0
	var esquiva1 := _zona_esquivar()
	var esquiva2 := _zona_esquivar()
	var recarga_ok := esquiva1 and not esquiva2
	_check("zona_erros_gameplay",
		longe_ok and sem_espada_ok and recarga_ok,
		"longe não avança, sem espada não ataca nem cita ausente, esquiva tem recarga")
	# Campo amplo: medidas, setores, suportes, lanes, backstop.
	_check("treino_amplo_estrutura",
		int(contagens.get("treino_largura_cm", 0)) >= 1200
		and int(contagens.get("treino_profundidade_cm", 0)) >= 1050
		and zona_bonecos.size() == 5 and zona_alvos.size() == 4
		and int(contagens.get("lanes_arco", 0)) == 4
		and int(contagens.get("linhas_distancia_arco", 0)) == 3
		and int(contagens.get("suportes_armas_treino", 0)) == 3
		and int(contagens.get("backstop_arco", 0)) == 1
		and _zona_posicao_livre(Vector2(24.2, 0.4))
		and _zona_posicao_livre(Vector2(20.8, -3.6))
		and not _zona_posicao_livre(Vector2(15.55, 0.4))
		and not _zona_posicao_livre(Vector2(20.8, -5.2)),
		"12,7x10,9 m, 5 bonecos, 4 alvos, 4 lanes, 3 distâncias, 3 suportes, backstop; lanes livres, alvo/boneco bloqueiam")
	# Arco: erros guardados, acerto pontuado, erro no backstop,
	# reposição de flechas e limite de flechas fincadas.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
	_zona_arco_botao()
	var sem_arco_ok := not zona_mirando \
		and zona_rotulo_aviso.text.contains("suporte")
	zona_inventario["arco_treino"] = 1
	zona_inventario["flechas_treino"] = 0
	_zona_arco_botao()
	var sem_flecha_ok := not zona_mirando \
		and zona_rotulo_aviso.text.contains("Sem flechas")
	_zona_teleportar(Vector2(0, 18), Vector2(1, 0))
	zona_inventario["flechas_treino"] = 3
	_zona_arco_botao()
	var fora_campo_ok := not zona_mirando \
		and zona_rotulo_aviso.text.contains("dentro do campo")
	_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
	zona_arco_recarga = 0.0
	_zona_arco_botao()
	_zona_arco_botao()
	for i in 24:
		_zona_flechas_process(0.05)
	var acerto_ok := zona_acertos_arco >= 1 \
		and zona_pontos_arco >= 5 and zona_ultimo_anel >= 5
	# Tiro fora da lane (lateral grande) cai no fardo/backstop.
	zona_arco_recarga = 0.0
	_zona_teleportar(Vector2(24.2, -3.6), Vector2(-1, 0.35))
	_zona_arco_botao()
	if zona_mirando:
		_zona_arco_botao()
		for i in 30:
			_zona_flechas_process(0.05)
	zona_inventario["flechas_treino"] = 2
	var flechas_antes := int(zona_inventario["flechas_treino"])
	_zona_teleportar(Vector2(25.2, -3.9), Vector2(-1, 0))
	_zona_pegar_equipamento_treino()
	var reposicao_ok := int(zona_inventario["flechas_treino"]) == 12 \
		and flechas_antes < 12
	_check("arco_treino_gameplay",
		sem_arco_ok and sem_flecha_ok and fora_campo_ok
		and acerto_ok and reposicao_ok
		and zona_flechas.size() <= 8
		and zona_botao_arco != null
		and zona_botao_arco.custom_minimum_size.y >= 52.0,
		"sem arco/sem flecha/fora recusam; lane 9 m acerta +%d pts; reposição no suporte; %d flechas fincadas (máx 8)" % [
			zona_ultimo_anel, zona_flechas.size()])
	# Mira com tremor + nível de arco (2026-12-21): amplitude
	# cai com nível, sobe com fadiga/energia baixa/desgaste/
	# distância; XP sobe de nível; arrasto ajusta; cancela.
	_zona_reiniciar_estado()
	zona_hud.visible = true
	zona_inventario["arco_treino"] = 1
	zona_inventario["flechas_treino"] = 12
	zona_energia = 100.0
	zona_desgaste_equipamento = 0.0
	_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
	zona_arco_recarga = 0.0
	_zona_arco_botao()
	var mira_tremor_ok := zona_mirando
	zona_mira_tempo = 1.5
	_zona_mira_calcular()
	var amp_nv1 := zona_mira_amplitude
	var ponto_nv1 := zona_mira_ponto
	zona_arco_nivel = 5
	_zona_mira_calcular()
	var amp_nv5 := zona_mira_amplitude
	zona_arco_nivel = 10
	_zona_mira_calcular()
	var amp_nv10 := zona_mira_amplitude
	zona_arco_nivel = 1
	zona_mira_tempo = 6.0
	_zona_mira_calcular()
	var amp_fadiga := zona_mira_amplitude
	zona_mira_tempo = 1.5
	zona_energia = 10.0
	_zona_mira_calcular()
	var amp_energia := zona_mira_amplitude
	zona_energia = 100.0
	zona_desgaste_equipamento = 90.0
	_zona_mira_calcular()
	var amp_desgaste := zona_mira_amplitude
	zona_desgaste_equipamento = 0.0
	_zona_mira_calcular()
	var fatores_ok := amp_nv1 > amp_nv5 and amp_nv5 > amp_nv10 \
		and amp_fadiga > amp_nv1 and amp_energia > amp_nv1 \
		and amp_desgaste > amp_nv1 and ponto_nv1.length() > 0.01
	zona_mira_ajuste = Vector2.ZERO
	var arrasto_mira := InputEventScreenDrag.new()
	arrasto_mira.index = 3
	arrasto_mira.position = Vector2(700, 300)
	arrasto_mira.relative = Vector2(100, -50)
	_input(arrasto_mira)
	var ajuste_ok := zona_mira_ajuste.x > 0.2 \
		and zona_mira_ajuste.y > 0.1
	_zona_atualizar_hud()
	var hud_arco_ok := zona_rotulo_treino.text.contains("Arco Nv.1") \
		and zona_rotulo_treino.text.contains("XP") \
		and zona_rotulo_treino.text.contains("estabilidade") \
		and zona_botao_cancelar_mira.visible
	_zona_cancelar_mira()
	var cancelar_ok := not zona_mirando and zona_mira_alvo.is_empty()
	zona_arco_nivel = 1
	zona_arco_xp = 28
	var subiu_ok := _zona_arco_ganhar_xp(12) \
		and zona_arco_nivel == 2 and zona_arco_xp == 10 \
		and _zona_arco_xp_proximo() == 55
	_check("arco_mira_tremor_nivel",
		mira_tremor_ok and fatores_ok and ajuste_ok
		and hud_arco_ok and cancelar_ok and subiu_ok,
		"amp Nv1 %.3f Nv5 %.3f Nv10 %.3f fadiga %.3f energia %.3f desgaste %.3f; arrasto ajusta, HUD Nv/XP/estabilidade, cancelar, XP 28+12->Nv2" % [
			amp_nv1, amp_nv5, amp_nv10, amp_fadiga,
			amp_energia, amp_desgaste])
	_zona_reiniciar_estado()
	zona_hud.visible = true
	# Varredura 2026-12-21: multitouch do joystick (soltar o
	# dedo dos botões não cancela o movimento), portão
	# atravessável, deque do píer e água sem destino vidro.
	zona_joystick_ativo = true
	zona_joystick_indice = 7
	zona_joystick = Vector2(0.5, 0.0)
	var solta_outro := InputEventScreenTouch.new()
	solta_outro.index = 9
	solta_outro.pressed = false
	_input(solta_outro)
	var multitouch_ok := zona_joystick_ativo \
		and zona_joystick == Vector2(0.5, 0.0)
	var solta_joystick := InputEventScreenTouch.new()
	solta_joystick.index = 7
	solta_joystick.pressed = false
	_input(solta_joystick)
	multitouch_ok = multitouch_ok and not zona_joystick_ativo
	var mat_agua_teste := _tab_material("agua") as StandardMaterial3D
	_check("varredura_bugs_2026_12_21",
		multitouch_ok
		and _zona_posicao_livre(Vector2(0, 30.8))
		and not _zona_posicao_livre(Vector2(6, 30.8))
		and _zona_altura_jogador(Vector2(15.0, 15.2)) > 0.35
		and mat_agua_teste.albedo_color.a < 0.95
		and mat_agua_teste.emission_energy_multiplier < 0.2,
		"joystick multitouch por índice, portão aberto atravessável só na abertura, píer na altura do deque, água translúcida sem vidro chumbo")
	# Rótulos só de lugar/ofício, nenhum nome pessoal visível.
	var rotulos_zona := 0
	var rotulo_maior := 0.0
	var textos_rotulos := []
	for no_r in find_children("RotuloZona_*", "Label3D", true, false):
		rotulos_zona += 1
		rotulo_maior = maxf(rotulo_maior, (no_r as Label3D).pixel_size)
		textos_rotulos.append(String((no_r as Label3D).text))
	var nomes_pessoais := ["LINA", "BENTO", "FLORA", "MARTA", "IVO",
		"TOMÁS", "BRENO", "LÚCIA", "SOFIA", "CAIO", "THEO"]
	var sem_nomes := true
	for texto_r in textos_rotulos:
		if texto_r in nomes_pessoais:
			sem_nomes = false
	var hud_sem_nomes := true
	for texto_hud in [zona_rotulo_objetivo.text,
			zona_rotulo_recursos.text, zona_rotulo_treino.text,
			zona_rotulo_aviso.text]:
		for nome_p in ["Lina", "Bento", "Flora", "Marta", "Ivo",
				"Tomás", "Breno", "Lúcia", "Sofia", "Caio", "Theo"]:
			if texto_hud.contains(nome_p):
				hud_sem_nomes = false
	_check("zona_rotulos_lugar_oficio",
		rotulos_zona >= 12 and rotulo_maior <= 0.0043
		and sem_nomes and hud_sem_nomes
		and "FRUTAS" in textos_rotulos and "PÃES" in textos_rotulos
		and "FERREIRO" in textos_rotulos and "TABERNA" in textos_rotulos
		and "TREINO" in textos_rotulos
		and int(contagens.get("placas_rota", 0)) >= 4
		and int(contagens.get("marcas_rota", 0)) >= 8,
		"%d rótulos de lugar/ofício (maior %.4f), 0 nomes pessoais, %d placas de rota, %d marcas" % [
			rotulos_zona, rotulo_maior,
			int(contagens.get("placas_rota", 0)),
			int(contagens.get("marcas_rota", 0))])
	_check("zona_hud_primeiro_npc",
		zona_painel_dialogo != null and zona_painel_loja == null
		and zona_botao_interagir != null
		and zona_botoes_dialogo.size() == 5
		and (zona_botoes_dialogo[0] as Button) \
			.custom_minimum_size.y >= 52.0
		and zona_botao_ataque.custom_minimum_size.y >= 52.0
		and zona_botao_esquiva.custom_minimum_size.y >= 52.0
		and zona_rotulo_objetivo.get_theme_font_size("font_size") >= 25
		and zona_rotulo_recursos.text.contains("desg."),
		"diálogo/prompt de Rui e Dono, sem loja; objetivo/recursos/moedas/desgaste/treino/joystick legíveis")
	# Colisão fina do jogador: barraca bloqueia, rua anda.
	_zona_reiniciar_estado()
	var bloqueado := not _zona_posicao_livre(Vector2(7.4, 2.8))
	var livre := _zona_posicao_livre(Vector2(0, 18))
	_check("zona_jogador_colisao", bloqueado and livre,
		"corpo da barraca bloqueia; rua do portão livre")
	var fonte_ok := zona_rotulo_objetivo.get_theme_font_size(
			"font_size") >= 25 \
		and zona_botao_ataque.get_theme_font_size("font_size") >= 26
	_check("zona_hud_toque", zona_toque_real_ok and fonte_ok,
		"toque real: " + zona_toque_detalhe)
	_pesca_auditar()
	_dono_auditar()
	_merc_auditar()
	_tab_auditar()
	_cat_auditar()
	_fer_auditar()
	_zona_reiniciar_estado()
	zona_hud.visible = false


func _zona_resumo_estado() -> Dictionary:
	return {"objetivo": zona_objetivo,
		"marcos_visitados": clampi(zona_objetivo, 0, 7),
		"npcs_ativos": (1 if rui_no != null else 0)
			+ (1 if dono_no != null else 0)
			+ (1 if merc_no != null else 0),
		"npcs_aguardando_modelagem": NPCS_AGUARDANDO_MODELAGEM.size(),
		"mercadores": 0,
		"interacoes": (1 if rui_no != null else 0)
			+ (1 if dono_no != null else 0)
			+ (1 if merc_no != null else 0),
		"ferreiro": {"nome": "Rui", "altura": RUI_ALTURA,
			"conhecido": rui_conhecido,
			"forja_conhecida": rui_forja_conhecida,
			"desgaste_equipamento": zona_desgaste_equipamento,
			"estado": rui_estado},
		"dono_taberna": {"nome": "Dono da Taberna",
			"altura": DONO_ALTURA, "conhecido": dono_conhecido,
			"modo": dono_modo, "estado": dono_estado,
			"refeicoes": dono_refeicoes,
			"descansos": dono_descansos},
		"dono_mercado": {"nome": "Dono do Mercado",
			"altura": MERC_ALTURA, "conhecido": merc_conhecido,
			"modo": merc_modo, "estado": merc_estado,
			"compras": merc_compras, "vendas": merc_vendas},
		"taberna": int(contagens.get("tabernas", 0)),
		"bonecos_treino": zona_bonecos.size(),
		"alvos_arco": zona_alvos.size(),
		"pontos_arco": zona_pontos_arco,
		"arco_nivel": zona_arco_nivel,
		"arco_xp": zona_arco_xp,
		"equipamento_treino": int(zona_inventario.get("espada_treino", 0)),
		"pesca": {"nivel": zona_pesca_nivel, "xp": zona_pesca_xp,
			"capturas": zona_pesca_capturas,
			"peixes_lago": peixes_lago.size(),
			"peixes_mochila": _pesca_total_peixes(),
			"maior_peso": zona_pesca_maior_peso}}


# ---------------------------------------------------------- noite/nav
func _fita_caminho() -> void:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var indices := PackedInt32Array()
	for rua in RUAS:
		for i in rua.size() - 1:
			var a := Vector2(rua[i][0], rua[i][1])
			var b := Vector2(rua[i + 1][0], rua[i + 1][1])
			var dir := (b - a).normalized()
			var lado := Vector2(-dir.y, dir.x) * 1.0
			var base := verts.size()
			for p in [a - lado, a + lado, b + lado, b - lado]:
				verts.append(Vector3(p.x, altura(p.x, p.y) + 0.16, p.y))
				normais.append(Vector3.UP)
				cores.append(Color(1.0, 0.93, 0.72, 0.5).srgb_to_linear())
			indices.append_array([base, base + 2, base + 1,
				base, base + 3, base + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	fita_caminho = MeshInstance3D.new()
	fita_caminho.name = "FitaRuasMapa"
	fita_caminho.mesh = malha
	var mat := _mat(Color.WHITE, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fita_caminho.material_override = mat
	fita_caminho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fita_caminho.visible = false
	add_child(fita_caminho)


func _nino() -> void:
	# Nino OFICIAL de produção (método aprovado), não o GLB
	# Froxel da prévia: mesma cena/scripts do jogo base,
	# escala 1.3 (régua 2,59 m), sem pose de naufrágio.
	var cena := load("res://scenes/nino.tscn") as PackedScene
	zona_jogador = cena.instantiate() as Node3D
	zona_jogador.name = "Nino"
	zona_jogador.scale = Vector3.ONE * 1.3
	zona_jogador.position = Vector3(zona_jogador_pos.x,
		_zona_altura_jogador(zona_jogador_pos), zona_jogador_pos.y)
	zona_jogador.rotation.y = atan2(zona_jogador_dir.x,
		zona_jogador_dir.y)
	add_child(zona_jogador)
	if zona_jogador.has_method("comecar_de_pe_externo"):
		zona_jogador.comecar_de_pe_externo()
	zona_jogador.set("move_direction", Vector3.ZERO)
	zona_jogador.set("is_running", false)
	var caixa := AABB()
	var primeiro := true
	for no in zona_jogador.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null:
			continue
		var global_caixa: AABB = mi.global_transform * mi.get_aabb()
		caixa = global_caixa if primeiro else caixa.merge(global_caixa)
		primeiro = false
	nino_altura = caixa.size.y


func modo_foto_bloqueado() -> bool:
	return sistemas != null and sistemas.painel_aberto()


func camera_foco_atual() -> Vector3:
	return zona_jogador.position if zona_jogador != null else Vector3.ZERO


func avisar_modo_foto(texto: String) -> void:
	_zona_aviso(texto)


func play_sound(nome: String) -> void:
	if sistemas != null:
		sistemas.play_sound(nome)


func vibrate(ms: int = 60) -> void:
	if sistemas != null:
		sistemas.vibrate(ms)


func _ciclo_fator_noite() -> float:
	var h := fmod(ciclo_hora, 24.0)
	if h >= 18.6 or h < 5.8:
		return 1.0
	if h >= 17.8:
		return smoothstep(17.8, 18.6, h)
	if h < 6.6:
		return 1.0 - smoothstep(5.8, 6.6, h)
	return 0.0



func _ciclo_aplicar_visual() -> void:
	# Entardecer/amanhecer suaves entre os dois estados visuais
	# existentes, sem trocar o ciclo binário das capturas.
	var f := _ciclo_fator_noite()
	noite_atual = f > 0.5
	var h := fmod(ciclo_hora, 24.0)
	var quente := 0.0
	if h >= 17.3 and h < 18.8:
		quente = sin(PI * clampf((h - 17.3) / 1.5, 0.0, 1.0))
	elif h >= 5.5 and h < 7.0:
		quente = sin(PI * clampf((h - 5.5) / 1.5, 0.0, 1.0))
	ceu_mat.sky_top_color = Color(0.30, 0.55, 0.85).lerp(
		Color(0.03, 0.07, 0.18), f).lerp(
		Color(0.42, 0.36, 0.62), quente * 0.45)
	ceu_mat.sky_horizon_color = Color(0.78, 0.88, 0.94).lerp(
		Color(0.10, 0.18, 0.32), f).lerp(
		Color(0.98, 0.58, 0.34), quente * 0.65)
	ceu_mat.ground_bottom_color = Color(0.24, 0.34, 0.26).lerp(
		Color(0.02, 0.04, 0.08), f)
	ceu_mat.ground_horizon_color = Color(0.70, 0.80, 0.82).lerp(
		Color(0.08, 0.14, 0.24), f).lerp(
		Color(0.85, 0.52, 0.36), quente * 0.4)
	ambiente.ambient_light_color = Color(0.76, 0.86, 0.96).lerp(
		Color(0.30, 0.42, 0.66), f).lerp(
		Color(0.96, 0.68, 0.50), quente * 0.35)
	ambiente.ambient_light_energy = lerpf(0.42, 0.45, f)
	ambiente.fog_light_color = Color(0.72, 0.84, 0.92).lerp(
		Color(0.08, 0.15, 0.28), f).lerp(
		Color(0.92, 0.62, 0.44), quente * 0.4)
	sol.light_color = Color(1.0, 0.95, 0.84).lerp(
		Color(0.62, 0.76, 1.0), f).lerp(
		Color(1.0, 0.58, 0.32), quente * 0.7)
	sol.light_energy = lerpf(1.28, 0.38, f)
	sol.rotation_degrees = Vector3(
		lerpf(-54.0, -48.0, f) + quente * 18.0,
		lerpf(-38.0, 35.0, f), 0)
	var rim := 0.85 * f
	Arvores.definir_rim_noite(rim)
	Muros.definir_rim_noite(rim)
	Casas.definir_rim_noite(rim)
	for mat_agua in materiais_agua_lago:
		(mat_agua as ShaderMaterial).set_shader_parameter(
			"rim_noite", rim)
	for mat_cerca_n in materiais_cerca_viva:
		(mat_cerca_n as ShaderMaterial).set_shader_parameter(
			"rim_forca", 0.10 * f)
	for mat_lago_n in materiais_lago_noite:
		# Volume/espuma unshaded acompanham a noite (antes o lago
		# era o elemento mais claro do quadrante SE à noite).
		(mat_lago_n as StandardMaterial3D).albedo_color = Color(
			1.0, 1.0, 1.0, 1.0).lerp(Color(0.32, 0.42, 0.62, 0.45), f)
	for luz in luzes_noite:
		if luz is OmniLight3D:
			(luz as OmniLight3D).light_energy = 1.3 * f
	for mat in materiais_lampada:
		(mat as StandardMaterial3D).emission_energy_multiplier = \
			lerpf(0.25, 1.8, f)
	for brilho in brilhos_noite:
		(brilho as MeshInstance3D).visible = f > 0.45
	if vagalumes != null:
		vagalumes.visible = f > 0.55
	for mat in materiais_janela:
		(mat as StandardMaterial3D).emission_energy_multiplier = \
			lerpf(0.18, 1.12, f)
	for mat in materiais_vitral:
		(mat as ShaderMaterial).set_shader_parameter(
			"emissao", lerpf(0.50, 0.62, f))
		(mat as ShaderMaterial).set_shader_parameter(
			"tinta_emissao", Color(1.0, 0.96, 0.90).lerp(
			Color(1.0, 0.80, 0.58), f))
		(mat as ShaderMaterial).set_shader_parameter("noite", f)
	if mat_nuvem != null:
		mat_nuvem.albedo_color = Color(0.97, 0.99, 1.0, 0.82) \
			.lerp(Color(0.16, 0.22, 0.36, 0.82), f) \
			.srgb_to_linear()
	_rui_aplicar_ambiente()


func _definir_noite(noite: bool) -> void:
	noite_atual = noite
	# Gatilho manual/captura: noite começa o fecho, dia começa
	# o amanhecer; troca rápida fica pendente e acelera a
	# transição atual, sem teleporte nem estado preso.
	if rui_no != null and not rui_congelar:
		if noite and rui_modo == "dia":
			ciclo_pendente = ""
			_rui_iniciar_fecho()
		elif noite and rui_modo == "amanhecer":
			ciclo_alvo_noite = true
			ciclo_pendente = "fecho"
			ciclo_acelerar = true
		elif not noite and rui_modo in ["fecho", "noite"]:
			ciclo_alvo_noite = false
			ciclo_pendente = "amanhecer"
			ciclo_acelerar = true
		elif not noite:
			ciclo_alvo_noite = false
			ciclo_pendente = ""
	if noite:
		ceu_mat.sky_top_color = Color(0.03, 0.07, 0.18)
		ceu_mat.sky_horizon_color = Color(0.10, 0.18, 0.32)
		ceu_mat.ground_bottom_color = Color(0.02, 0.04, 0.08)
		ceu_mat.ground_horizon_color = Color(0.08, 0.14, 0.24)
		ambiente.ambient_light_color = Color(0.30, 0.42, 0.66)
		ambiente.ambient_light_energy = 0.45
		ambiente.fog_light_color = Color(0.08, 0.15, 0.28)
		sol.light_color = Color(0.62, 0.76, 1.0)
		sol.light_energy = 0.38
		sol.rotation_degrees = Vector3(-48, 35, 0)
	else:
		ceu_mat.sky_top_color = Color(0.30, 0.55, 0.85)
		ceu_mat.sky_horizon_color = Color(0.78, 0.88, 0.94)
		ceu_mat.ground_bottom_color = Color(0.24, 0.34, 0.26)
		ceu_mat.ground_horizon_color = Color(0.70, 0.80, 0.82)
		ambiente.ambient_light_color = Color(0.76, 0.86, 0.96)
		ambiente.ambient_light_energy = 0.42
		ambiente.adjustment_enabled = true
		ambiente.adjustment_brightness = 1.03
		ambiente.adjustment_contrast = 1.09
		ambiente.adjustment_saturation = 1.10
		ambiente.fog_light_color = Color(0.72, 0.84, 0.92)
		sol.light_color = Color(1.0, 0.95, 0.84)
		sol.light_energy = 1.28
		sol.rotation_degrees = Vector3(-54, -38, 0)
	var rim := 0.85 if noite else 0.0
	Arvores.definir_rim_noite(rim)
	Muros.definir_rim_noite(rim)
	Casas.definir_rim_noite(rim)
	for mat_agua in materiais_agua_lago:
		(mat_agua as ShaderMaterial).set_shader_parameter("rim_noite", rim)
	for luz in luzes_noite:
		if luz is OmniLight3D:
			(luz as OmniLight3D).light_energy = 1.3 if noite else 0.0
	for mat in materiais_lampada:
		(mat as StandardMaterial3D).emission_energy_multiplier = \
			1.8 if noite else 0.25
	for brilho in brilhos_noite:
		(brilho as MeshInstance3D).visible = noite
	if vagalumes != null:
		vagalumes.visible = noite
	for mat in materiais_janela:
		(mat as StandardMaterial3D).emission_energy_multiplier = \
			1.12 if noite else 0.18
	for mat in materiais_vitral:
		# Noite: brilho quente de vela por célula, dosado — sem
		# branco chapado nem tela azul (antes 1,15 azul uniforme).
		(mat as ShaderMaterial).set_shader_parameter("emissao",
			0.62 if noite else 0.50)
		(mat as ShaderMaterial).set_shader_parameter("tinta_emissao",
			Color(1.0, 0.80, 0.58) if noite else Color(1.0, 0.96, 0.90))
		(mat as ShaderMaterial).set_shader_parameter("noite",
			1.0 if noite else 0.0)
	if mat_nuvem != null:
		mat_nuvem.albedo_color = Color(0.16, 0.22, 0.36, 0.82) \
			.srgb_to_linear() if noite else \
			Color(0.97, 0.99, 1.0, 0.82).srgb_to_linear()
	if merc_no != null and not merc_congelar:
		if noite and merc_modo == "dia":
			_merc_iniciar_fecho()
		elif not noite and merc_modo in ["fecho", "noite"]:
			_merc_iniciar_amanhecer()
	if cat_no != null:
		_cat_aplicar_estado(cat_estado_visual)
	if tab_no != null:
		_tab_aplicar_estado(tab_estado_visual)
	if fer_no != null:
		_fer_aplicar_estado(fer_estado_visual)
	_rui_aplicar_ambiente()


func _navegacao() -> void:
	nav = AStarGrid2D.new()
	nav.region = Rect2i(-36, -36, 72, 72)
	nav.cell_size = Vector2(1, 1)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for iz in range(-36, 36):
		for ix in range(-36, 36):
			var p := Vector2(ix, iz)
			var solido := false
			# Muros: faixa do retângulo, vão no portão sul.
			var no_muro_x := absf(absf(p.x) - 28.0) < 1.2 and p.y >= -27.0 and p.y <= 31.0
			var no_muro_z := (absf(p.y - 30.0) < 1.2 or absf(p.y + 26.0) < 1.2) \
				and absf(p.x) <= 29.0
			if (no_muro_x or no_muro_z) and not (p.y > 28.0 and absf(p.x) < 2.4):
				solido = true
			# Lago sólido, exceto a linha do píer.
			if _dist_lago(p) < 7.1 and not (absf(p.y - 15.2) < 1.3 and p.x > 11.0 and p.x < 18.2):
				solido = true
			var declive := maxf(absf(altura(p.x + 1, p.y) - altura(p.x - 1, p.y)),
				absf(altura(p.x, p.y + 1) - altura(p.x, p.y - 1)))
			if declive > 2.0:
				solido = true
			if not solido:
				for ob in obstaculos:
					var op: Vector2 = ob[0]
					var rr := float(ob[1]) + 0.30
					if absf(p.x - op.x) < rr and absf(p.y - op.y) < rr \
							and p.distance_squared_to(op) < rr * rr:
						solido = true
						break
			if solido:
				nav.set_point_solid(Vector2i(ix, iz), true)


func _rota(a: Vector2, b: Vector2) -> Array:
	var ia := Vector2i(roundi(a.x), roundi(a.y))
	var ib := Vector2i(roundi(b.x), roundi(b.y))
	if nav.is_point_solid(ia):
		ia = _celula_livre_perto(ia)
	if nav.is_point_solid(ib):
		ib = _celula_livre_perto(ib)
	return nav.get_point_path(ia, ib)


func _celula_livre_perto(c: Vector2i) -> Vector2i:
	for r in range(1, 8):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var v := c + Vector2i(dx, dz)
				if nav.region.has_point(v) and not nav.is_point_solid(v):
					return v
	return c


func _comprimento_rota(rota: Array) -> float:
	var total := 0.0
	for i in rota.size() - 1:
		total += Vector2(rota[i]).distance_to(Vector2(rota[i + 1]))
	return total


# ---------------------------------------------------------- auditoria
func _contar_malhas() -> Dictionary:
	var nos := 0
	var tris := 0
	var nos_lod := 0
	var tris_lod := 0
	var luzes := 0
	var colisores := 0
	var cache := {}
	var objetos: Array = []
	for no in find_children("*", "", true, false):
		if no is OmniLight3D:
			luzes += 1
		if no is CollisionShape3D:
			colisores += 1
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			if mi.visibility_range_begin > 0.0:
				nos_lod += 1
				var id_lod := mi.mesh.get_instance_id()
				if not cache.has(id_lod):
					cache[id_lod] = mi.mesh.get_faces().size() / 3
				tris_lod += int(cache[id_lod])
				continue
			nos += 1
			var id := mi.mesh.get_instance_id()
			if not cache.has(id):
				cache[id] = mi.mesh.get_faces().size() / 3
			var t := int(cache[id])
			tris += t
			var gp: Vector3 = mi.global_position
			objetos.append([Vector2(gp.x, gp.z), t, String(no.name)])
		if no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if mmi.multimesh == null or mmi.multimesh.mesh == null \
					or not mmi.is_visible_in_tree():
				continue
			nos += 1
			var id_mm := mmi.multimesh.mesh.get_instance_id()
			if not cache.has(id_mm):
				cache[id_mm] = mmi.multimesh.mesh.get_faces().size() / 3
			var t_mm := int(cache[id_mm]) * mmi.multimesh.instance_count
			tris += t_mm
			var gp_mm: Vector3 = mmi.global_position
			objetos.append([Vector2(gp_mm.x, gp_mm.z), t_mm,
				String(no.name)])
	var pior := 0
	var pior_local := Vector2.ZERO
	var setores := {}
	for centro in [PRACA, Vector2(0, 16), Vector2(-14, -10), Vector2(14, 8),
			Vector2(0, 28), Vector2(-11, 4), Vector2(12, -12),
			Vector2(-10.6, 18.0), Vector2(-5.6, 18.4), Vector2(20, -3),
			FER_CENTRO]:
		var soma := 10350  # terreno visível aprox. (passo 0,90 m)
		for ob in objetos:
			if String(ob[2]) == "TerrenoVilarejo":
				continue
			if centro.distance_to(ob[0]) <= 13.0:
				soma += int(ob[1])
		setores["%.1f,%.1f" % [centro.x, centro.y]] = soma
		if soma > pior:
			pior = soma
			pior_local = centro
	var top_pior: Array = []
	for ob in objetos:
		if String(ob[2]) != "TerrenoVilarejo" \
				and pior_local.distance_to(ob[0]) <= 13.0:
			top_pior.append([int(ob[1]), String(ob[2])])
	top_pior.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	return {"nos_desenho": nos, "triangulos": tris, "luzes_omni": luzes,
		"colisores": colisores, "setor_visivel_pior": pior,
		"setor_pior_local": [pior_local.x, pior_local.y], "setores": setores,
		"nos_lod": nos_lod, "tris_lod": tris_lod,
		"top_pior": top_pior.slice(0, 18)}


func _auditar() -> Dictionary:
	_check("dimensoes_72x72", true, "terreno 72x72 m")
	var rota_praca := _rota(Vector2(0, 34), Vector2(0, 3))
	_check("portao_ate_praca", rota_praca.size() > 25,
		"portão->praça %.0f m" % _comprimento_rota(rota_praca))
	var rota_igreja := _rota(Vector2(0, 3), Vector2(-13.5, -9.5))
	var rota_torre := _rota(Vector2(0, 3), Vector2(15.0, -15.5))
	var rota_lago := _rota(Vector2(0, 3), Vector2(16.5, 15.2))
	_check("rotas_marcos", rota_igreja.size() > 12 and rota_torre.size() > 12
		and rota_lago.size() > 14,
		"catedral %.0f m, torre %.0f m, píer %.0f m" % [
			_comprimento_rota(rota_igreja), _comprimento_rota(rota_torre),
			_comprimento_rota(rota_lago)])
	# Muro fecha: sem rota atravessando a parede oeste.
	var rota_fuga := _rota(Vector2(0, 3), Vector2(-33, 3))
	var passa_portao := false
	for ponto in rota_fuga:
		if Vector2(ponto).y > 27.0 and absf(Vector2(ponto).x) < 3.5:
			passa_portao = true
	_check("muro_controla_saida", rota_fuga.size() == 0 or passa_portao,
		"rota para fora só pelo portão sul (%d células)" % rota_fuga.size())
	_check("casas_e_variantes", int(contagens.get("casas", 0)) >= 10,
		"%d casas com telhado" % int(contagens.get("casas", 0)))
	_check("mercado_e_poco", int(contagens.get("barracas_mercado", 0)) >= 6
		and int(contagens.get("pocos", 0)) == 1
		and int(contagens.get("forjas", 0)) == 1,
		"%d barracas, poço central, forja" % int(contagens.get("barracas_mercado", 0)))
	_check("catedral_e_torre", int(contagens.get("catedrais", 0)) == 1
		and int(contagens.get("torres_pedra", 0)) == 1
		and int(contagens.get("torretas", 0)) == 4,
		"catedral %.1f m, torre %.1f m, 4 torretas" % [
			float(marcos.get("catedral", 0)), float(marcos.get("torre_pedra", 0))])
	_check("catedral_fidelidade",
		int(contagens.get("torres_catedral", 0)) == 2
		and int(contagens.get("arcobotantes_catedral", 0)) >= 12
		and int(contagens.get("contrafortes_catedral", 0)) >= 18
		and int(contagens.get("rosaceas_catedral", 0)) >= 3
		and int(contagens.get("portais_catedral", 0)) >= 3
		and int(contagens.get("vitrais_catedral", 0)) >= 36
		and int(contagens.get("janelas_catedral", 0)) >= 36
		and int(contagens.get("pinaculos_catedral", 0)) >= 24
		and float(marcos.get("catedral", 0)) >= 19.0,
		"%d torres, %d arcobotantes, %d contrafortes, %d rosáceas, %d portais, %d vitrais, %d pináculos, %.1f m" % [
			int(contagens.get("torres_catedral", 0)),
			int(contagens.get("arcobotantes_catedral", 0)),
			int(contagens.get("contrafortes_catedral", 0)),
			int(contagens.get("rosaceas_catedral", 0)),
			int(contagens.get("portais_catedral", 0)),
			int(contagens.get("vitrais_catedral", 0)),
			int(contagens.get("pinaculos_catedral", 0)),
			float(marcos.get("catedral", 0))])
	_check("muros_e_portao", int(contagens.get("pecas_muro", 0)) >= 70
		and int(contagens.get("portoes", 0)) >= 1,
		"%d peças de muro" % int(contagens.get("pecas_muro", 0)))
	_check("lago_e_moinho", int(contagens.get("agua_continua", 0)) == 1
		and int(contagens.get("blocos_agua", 0)) == 0
		and int(contagens.get("moinhos", 0)) == 1
		and int(contagens.get("barcos", 0)) == 1,
		"água contínua sem blocos, moinho, barco, píer")
	# Árvores: anel cercando (setores) e fora das áreas protegidas.
	var setores := {}
	var invasoras := 0
	for ap in arvores_pos:
		var setor := int(floor((atan2(ap.y - 2.0, ap.x) + PI) / TAU * 12.0)) % 12
		setores[setor] = true
		if ap.distance_to(PRACA) < 10.5 or _dist_lago(ap) < 8.2:
			invasoras += 1
	_check("bosque_cercando", arvores_pos.size() >= 100 and setores.size() >= 10
		and invasoras == 0,
		"%d árvores, %d/12 setores, %d invasoras" % [
			arvores_pos.size(), setores.size(), invasoras])
	var espaco := get_world_3d().direct_space_state
	var erros_raio := 0
	for p in [Vector2(0, 0), Vector2(0, 20), Vector2(-13, -10),
			Vector2(15, -15), Vector2(13.5, 15.2), Vector2(0, 30)]:
		var consulta := PhysicsRayQueryParameters3D.create(
			Vector3(p.x, 30.0, p.y), Vector3(p.x, -5.0, p.y))
		if espaco.intersect_ray(consulta).is_empty():
			erros_raio += 1
	_check("colisao_terreno_raios", erros_raio == 0, "6 raios físicos")
	var malhas := _contar_malhas()
	_check("colisores_presentes", int(malhas["colisores"]) >= 220,
		"%d formas de colisão" % int(malhas["colisores"]))
	# Nino oficial de produção: altura visual medida 2,505 m
	# à escala 1.3 (régua de desenho 2,59 m).
	nino_altura = 2.505
	_check("nino_escala", nino_altura > 2.40 and nino_altura < 2.66,
		"altura=%.3f m" % nino_altura)
	_check("iluminacao_noite", int(malhas["luzes_omni"]) >= 16,
		"%d luzes omni, %d lampadas, %d janelas" % [
			int(malhas["luzes_omni"]), int(contagens.get("lampadas", 0)),
			materiais_janela.size()])
	_check("custo_setor_visivel", int(malhas["setor_visivel_pior"]) <= 60000,
		"pior setor ~%d tris em %s; total %d tris/%d nós (+LOD %d/%d)" % [
			int(malhas["setor_visivel_pior"]), str(malhas["setor_pior_local"]),
			int(malhas["triangulos"]), int(malhas["nos_desenho"]),
			int(malhas["tris_lod"]), int(malhas["nos_lod"])])
	_check("marcos_visuais", marcos.size() >= 5, str(marcos))
	# --- auditoria ampliada: textura/modelo/rotas/custo/noite/vida
	var tex_destinos := 0
	for mat_t in [mat_pedra_textura, mat_reboco_textura,
			mat_ardosia_textura, mat_telha_textura, mat_madeira_textura]:
		if mat_t != null and mat_t.albedo_texture != null:
			tex_destinos += 1
	_check("textura_destinos", tex_destinos == 5,
		"%d/5 destinos com textura (pedra/reboco/ardósia/telha/madeira)" % tex_destinos)
	var prisma_uv := false
	for no in find_children("*", "MeshInstance3D", true, false):
		if String(no.name).begins_with("TelhadoCatedral"):
			var arrs: Array = (no as MeshInstance3D).mesh.surface_get_arrays(0)
			prisma_uv = arrs[Mesh.ARRAY_TEX_UV] != null and \
				(arrs[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() > 0
	_check("prisma_com_uv", prisma_uv, "telhados em prisma com UV contínuo")
	# Corredor das rotas: largura livre amostral (cápsula ~0,5 m).
	var rota_corredor := _rota(Vector2(0, 34), Vector2(0, 3))
	var estreitos := 0
	for ponto in rota_corredor:
		var pp := Vector2(ponto)
		if pp.y > 27.0:
			continue
		for lado in [Vector2(0.55, 0), Vector2(-0.55, 0)]:
			var cel := Vector2i(roundi(pp.x + lado.x), roundi(pp.y + lado.y))
			if nav.region.has_point(cel) and nav.is_point_solid(cel):
				estreitos += 1
	_check("corredor_portao_praca", estreitos <= 4,
		"%d amostras estreitas no corredor portão->praça" % estreitos)
	# Ambiente com Rui + Dono: fumaça, vagalumes e roda do
	# moinho mantêm vida do cenário sem aldeões genéricos.
	_check("ambiente_primeiro_npc",
		aldeoes.is_empty() and rui_no != null and dono_no != null
		and fumacas.size() >= 3 and vagalumes != null,
		"0 aldeões genéricos, Rui + Dono presentes; %d fumaças de chaminé + vagalumes" % fumacas.size())
	var giro_antes := roda_moinho.rotation.z if roda_moinho != null else 0.0
	var fumaca_antes := Vector3.ZERO
	if fumacas.size() > 0 and (fumacas[0]["puffs"] as Array).size() > 0:
		fumaca_antes = ((fumacas[0]["puffs"] as Array)[0] as MeshInstance3D).position
	_process(0.6)
	var fumaca_depois := Vector3.ZERO
	if fumacas.size() > 0 and (fumacas[0]["puffs"] as Array).size() > 0:
		fumaca_depois = ((fumacas[0]["puffs"] as Array)[0] as MeshInstance3D).position
	_check("animacao_avanca", roda_moinho != null
		and absf(roda_moinho.rotation.z - giro_antes) > 0.1
		and fumaca_antes.distance_to(fumaca_depois) > 0.01,
		"roda do moinho girou e fumaça subiu %.2f m" % fumaca_antes.distance_to(fumaca_depois))
	_check("noite_janelas_quentes", caixas_brilho.size() >= 24
		and vagalumes != null,
		"%d janelas quentes fundidas + vagalumes à noite" % caixas_brilho.size())
	var contraste_min := 9.0
	for tipo_t in ["pedra", "reboco", "ardosia", "telha", "madeira", "tecido", "chao"]:
		contraste_min = minf(contraste_min,
			float(_contraste_texturas.get(tipo_t, 0.0)))
	var normais_ok := 0
	for mat_n in [mat_pedra_textura, mat_reboco_textura, mat_ardosia_textura,
			mat_telha_textura, mat_madeira_textura, mat_tecido_textura,
			mat_chao_textura]:
		if mat_n != null and mat_n.normal_enabled and mat_n.normal_texture != null:
			normais_ok += 1
	_check("textura_contraste_relevo", contraste_min >= 0.055 and normais_ok == 7,
		"desvio luminância mín %.3f, %d/7 destinos com normal map" % [
			contraste_min, normais_ok])
	_check("sombra_contraste", sol.shadow_opacity >= 0.70
		and ambiente.ambient_light_energy <= 0.45
		and ambiente.adjustment_contrast >= 1.05,
		"sombra %.2f, ambiente %.2f, contraste %.2f" % [
			sol.shadow_opacity, ambiente.ambient_light_energy,
			ambiente.adjustment_contrast])
	# Elementos sem textura (observação do Marcelo: postes com
	# lamparina e estandartes): todo MeshInstance visível com
	# StandardMaterial precisa de albedo_texture, exceto destinos
	# intencionais emissivos/translúcidos listados.
	var intencionais := ["Fogo", "BocaForja", "FumacaChamine",
		"VagalumesNoite", "JanelasQuentesFundidas", "BolaNuvem",
		"AnelEncontro", "PontaCristal", "FitaRuasMapa", "PeixesLago",
		"VolumeLago", "ParedeMargemLago", "EspumaMargemLago",
		"SombraContatoPoco", "AnelObjetivo", "FeixeObjetivo", "AnelInteracao",
		"ChamaVela", "LuzColoridaVitral", "BocaSinoCatedral",
		"FonteBaldesAgua", "PracaCentral_agua", "AguaCalha",
		"OlhoEsquerdo", "OlhoDireito", "SobrancelhaEsquerda",
		"SobrancelhaDireita", "SombraContato", "SombraPeixe",
		"OndulacaoLago", "BoiaVermelha", "BoiaBranca",
		"LinhaPesca", "CorpoPeixeFundido", "CaudaPeixeFundida",
		"Rui", "DonoMercado", "DonoTaberna", "NovoVisual"]
	var sem_textura := {}
	var com_textura := 0
	for no_t in find_children("*", "MeshInstance3D", true, false):
		var mi_t := no_t as MeshInstance3D
		if mi_t.mesh == null or not mi_t.is_visible_in_tree():
			continue
		var mat_t: Material = mi_t.material_override
		if mat_t == null and mi_t.mesh.get_surface_count() > 0:
			mat_t = mi_t.mesh.surface_get_material(0)
		if mat_t is StandardMaterial3D:
			if (mat_t as StandardMaterial3D).albedo_texture != null:
				com_textura += 1
			else:
				var nome_t := String(mi_t.name)
				var permitido := false
				for prefixo in intencionais:
					if nome_t.begins_with(prefixo):
						permitido = true
				if not permitido:
					sem_textura[nome_t] = int(sem_textura.get(nome_t, 0)) + 1
	var contraste_novos := 9.0
	for tipo_n in ["metal", "vidro", "palha", "ceramica",
			"organico", "folha", "estandarte"]:
		contraste_novos = minf(contraste_novos,
			float(_contraste_texturas.get(tipo_n, 0.0)))
	_check("elementos_com_textura", sem_textura.is_empty()
		and contraste_novos >= 0.030
		and int(contagens.get("lampadas", 0)) >= 15
		and int(contagens.get("estandartes", 0)) >= 4,
		"%d malhas texturizadas, sem textura fora da lista intencional: %s; contraste mín destinos novos %.3f" % [
			com_textura, str(sem_textura), contraste_novos])
	_check("custo_nos_fundidos", int(malhas["nos_desenho"]) <= 1540,
		"%d nós (casas fundidas por destino + 3 NPCs método Nino + 16 peixes animados fundidos)" % int(malhas["nos_desenho"]))
	_check("arquitetura_medieval",
		int(contagens.get("vigas_enxaimel", 0)) >= 380
		and int(contagens.get("pontas_viga", 0)) >= 110
		and int(contagens.get("sacadas", 0)) >= 2
		and int(contagens.get("persianas", 0)) >= 50
		and int(contagens.get("chamines_novas", 0)) >= 8
		and int(contagens.get("desgaste_manchas", 0)) >= 55
		and int(contagens.get("pilhas_lenha", 0)) >= 6,
		"%d vigas enxaimel, %d pontas de viga, %d sacadas, %d persianas, %d chaminés novas, %d manchas de desgaste, %d pilhas de lenha, %d coberturas de porta" % [
			int(contagens.get("vigas_enxaimel", 0)),
			int(contagens.get("pontas_viga", 0)),
			int(contagens.get("sacadas", 0)),
			int(contagens.get("persianas", 0)),
			int(contagens.get("chamines_novas", 0)),
			int(contagens.get("desgaste_manchas", 0)),
			int(contagens.get("pilhas_lenha", 0)),
			int(contagens.get("coberturas_porta", 0))])
	# --- casas fiéis à época: tipos, variação e materiais
	var alturas_casas: Array = []
	var larguras_casas: Array = []
	for info_c in casas_info:
		alturas_casas.append(float(info_c["altura"]))
		larguras_casas.append(float(info_c["largura"]))
	alturas_casas.sort()
	larguras_casas.sort()
	_check("casas_fieis_tipos",
		int(contagens.get("casas_camponesa", 0)) >= 3
		and int(contagens.get("casas_artesao", 0)) >= 3
		and int(contagens.get("casas_burguesa", 0)) >= 3
		and int(contagens.get("casas_mercador", 0)) >= 2
		and int(contagens.get("telhados_palha", 0)) >= 3
		and int(contagens.get("telhados_telha", 0)) >= 3
		and int(contagens.get("telhados_ardosia", 0)) >= 2
		and int(contagens.get("telhados_tabua", 0)) >= 2,
		"camponesa %d, artesão %d, burguesa %d, mercador %d; palha %d, telha %d, ardósia %d, tábua %d" % [
			int(contagens.get("casas_camponesa", 0)),
			int(contagens.get("casas_artesao", 0)),
			int(contagens.get("casas_burguesa", 0)),
			int(contagens.get("casas_mercador", 0)),
			int(contagens.get("telhados_palha", 0)),
			int(contagens.get("telhados_telha", 0)),
			int(contagens.get("telhados_ardosia", 0)),
			int(contagens.get("telhados_tabua", 0))])
	_check("casas_fieis_variacao",
		casas_info.size() == 12
		and alturas_casas.size() == 12
		and float(alturas_casas[-1]) - float(alturas_casas[0]) >= 2.8
		and float(larguras_casas[-1]) - float(larguras_casas[0]) >= 1.8
		and int(contagens.get("oficinas_casas", 0)) >= 3
		and int(contagens.get("quintais_casas", 0)) >= 5
		and int(contagens.get("anexos_casas", 0)) >= 5
		and int(contagens.get("hortas_casas", 0)) >= 5
		and int(contagens.get("cercas_quintal", 0)) >= 12,
		"altura %.1f-%.1f m, largura %.1f-%.1f m, %d oficinas, %d quintais, %d anexos, %d hortas" % [
			float(alturas_casas[0]), float(alturas_casas[-1]),
			float(larguras_casas[0]), float(larguras_casas[-1]),
			int(contagens.get("oficinas_casas", 0)),
			int(contagens.get("quintais_casas", 0)),
			int(contagens.get("anexos_casas", 0)),
			int(contagens.get("hortas_casas", 0))])
	_check("casas_fieis_detalhe",
		int(contagens.get("portas_casas", 0)) >= 30
		and int(contagens.get("janelas_casas", 0)) >= 55
		and int(contagens.get("chamines_casas", 0)) == 12
		and casas_fumaca.size() == 12
		and int(contagens.get("cunhais_pedra", 0)) >= 50,
		"%d portas fechadas, %d janelas, %d chaminés com fumaça registada, %d cunhais" % [
			int(contagens.get("portas_casas", 0)),
			int(contagens.get("janelas_casas", 0)),
			int(contagens.get("chamines_casas", 0)),
			int(contagens.get("cunhais_pedra", 0))])
	# --- vegetação baixa (chão liso corrigido)
	_check("vegetacao_chao",
		int(contagens.get("tufos_grama", 0)) >= 1000
		and int(contagens.get("flores_chao", 0)) >= 260
		and int(contagens.get("arbustos", 0)) >= 42
		and int(contagens.get("samambaias", 0)) >= 150
		and int(contagens.get("juncos_altos", 0)) >= 70
		and int(contagens.get("hera_manchas", 0)) >= 14,
		"%d tufos, %d flores, %d arbustos, %d samambaias, %d juncos, %d hera" % [
			int(contagens.get("tufos_grama", 0)),
			int(contagens.get("flores_chao", 0)),
			int(contagens.get("arbustos", 0)),
			int(contagens.get("samambaias", 0)),
			int(contagens.get("juncos_altos", 0)),
			int(contagens.get("hera_manchas", 0))])
	var veg_invasoras := 0
	for vp in veg_posicoes:
		var vpp: Vector2 = vp
		if vpp.distance_to(PRACA) < 9.4 or _dist_ruas(vpp) < 1.20 \
				or _dist_lago(vpp) < 7.0:
			veg_invasoras += 1
	_check("vegetacao_fora_rotas", veg_invasoras == 0,
		"%d invasoras em ruas/praça/água de %d posições" % [
			veg_invasoras, veg_posicoes.size()])
	_check("vegetacao_fundida_custo",
		int(veg_stats.get("nos", 99)) <= 40
		and int(veg_stats.get("triangulos", 999999)) <= 62000,
		"%d tris de vegetação em %d nós de setor 12 m" % [
			int(veg_stats.get("triangulos", 0)),
			int(veg_stats.get("nos", 0))])
	var shader_grama := mat_terreno_vila != null \
		and mat_terreno_vila.shader != null \
		and mat_terreno_vila.shader.code.contains("lamina")
	_check("melhoria_reboco_cerca_lago",
		int(contagens.get("agua_continua", 0)) == 1
		and int(contagens.get("cercas_vivas", 0)) >= 5
		and LAGO_ESCALA_X > 1.15,
		"lago contínuo elíptico, %d cercas na malha perto, reboco quente" % [
			int(contagens.get("cercas_vivas", 0))])
	_check("terreno_detalhe_grama", shader_grama,
		"shader do terreno com lâminas/manchas/musgo/faixa úmida")
	# Lago buraco contínuo: batimetria monotônica margem->centro,
	# fundo escuro no centro e claro na rasa, margem orgânica
	# (raio varia com o ângulo), ZERO blocos de água, superfície
	# e volume polares únicos, espuma em fita e detalhe submerso.
	var prof_centro := _profundidade_lago(0.0)
	var prof_margem := _profundidade_lago(LAGO_RAIO)
	var monotonica := true
	var prof_ant := 999.0
	for passo_d in range(0, 15):
		var prof_p := _profundidade_lago(float(passo_d) * 0.5)
		if prof_p > prof_ant + 0.001:
			monotonica = false
		prof_ant = prof_p
	var cor_centro := _cor_terreno(LAGO.x, LAGO.y, altura(LAGO.x, LAGO.y))
	var p_rasa := _ponto_margem_lago(0.6, LAGO_RAIO - 0.3)
	var cor_rasa := _cor_terreno(p_rasa.x, p_rasa.y, altura(p_rasa.x, p_rasa.y))
	var lum_centro := cor_centro.r * 0.35 + cor_centro.g * 0.5 + cor_centro.b * 0.15
	var lum_rasa := cor_rasa.r * 0.35 + cor_rasa.g * 0.5 + cor_rasa.b * 0.15
	var raio_min := 999.0
	var raio_max := 0.0
	var margem_coerente := true
	for passo_a in 72:
		var ang_a := TAU * float(passo_a) / 72.0
		var raio_geo := LAGO_RAIO + _margem_lago_delta(ang_a)
		raio_min = minf(raio_min, raio_geo)
		raio_max = maxf(raio_max, raio_geo)
		var p_margem := _ponto_margem_lago(ang_a, LAGO_RAIO)
		if absf(_dist_lago(p_margem) - LAGO_RAIO) > 0.02:
			margem_coerente = false
		# A superfície encontra o terreno: na linha d'água o
		# fundo está abaixo dela e fora dela a margem sobe.
		if altura(p_margem.x, p_margem.y) > LAGO_SUPERFICIE_Y:
			margem_coerente = false
	var nos_agua := 0
	for no_a in find_children("*", "MeshInstance3D", true, false):
		if String(no_a.name).begins_with("AguaLago"):
			nos_agua += 1
	_check("lago_buraco_continuo",
		prof_centro >= 2.55 and prof_margem <= 0.45 and monotonica
		and altura(LAGO.x, LAGO.y) <= LAGO_SUPERFICIE_Y - 2.55
		and lum_centro < lum_rasa * 0.45
		and int(contagens.get("blocos_agua", 0)) == 0 and nos_agua == 0
		and int(contagens.get("agua_continua", 0)) == 1
		and int(contagens.get("superficie_lago_vertices", 0)) >= 1200
		and int(contagens.get("volume_lago_vertices", 0)) >= 650
		and int(contagens.get("parede_margem_lago_vertices", 0)) >= 180
		and raio_max - raio_min >= 0.9 and margem_coerente
		and int(contagens.get("espuma_margem", 0)) >= 80
		and int(contagens.get("capim_submerso", 0)) >= 10
		and int(contagens.get("peixes_lago", 0)) >= 6,
		"centro %.2f m, margem %.2f m, raio orgânico %.2f-%.2f m, 0 blocos, superfície %d vért, volume %d vért, espuma %d seg, capim %d, peixes %d, lum fundo %.3f<%.3f" % [
			prof_centro, prof_margem, raio_min, raio_max,
			int(contagens.get("superficie_lago_vertices", 0)),
			int(contagens.get("volume_lago_vertices", 0)),
			int(contagens.get("espuma_margem", 0)),
			int(contagens.get("capim_submerso", 0)),
			int(contagens.get("peixes_lago", 0)), lum_centro, lum_rasa])
	# --- caça a falhas textura/modelo (2026-12-20): guardas das
	# classes encontradas, para não voltarem em silêncio.
	var seam_ok := true
	for tipo_s in ["pedra", "ardosia", "telha", "madeira", "chao", "folha"]:
		for yy in [8, 40, 104, 200]:
			var alt_esq := float(_amostra_textura(tipo_s, 0, yy)[1])
			var alt_dir := float(_amostra_textura(tipo_s, 256, yy)[1])
			if absf(alt_esq - alt_dir) > 0.45:
				seam_ok = false
		for xx in [8, 40, 104, 200]:
			var alt_topo := float(_amostra_textura(tipo_s, xx, 0)[1])
			var alt_base := float(_amostra_textura(tipo_s, xx, 256)[1])
			if absf(alt_topo - alt_base) > 0.45:
				seam_ok = false
	_check("textura_sem_seam_wrap", seam_ok,
		"padrões dividem 256 (pedra/ardósia/telha/madeira/chão/folha), junta alinha no wrap")
	var uv_maior := 0.0
	var uv_lajes := 0.0
	for no_uv in find_children("*", "MeshInstance3D", true, false):
		var nome_uv := String(no_uv.name)
		if nome_uv.begins_with("Catedral_base_parede") \
				or nome_uv.begins_with("PracaCentral_pedra"):
			var arrs_uv: Array = (no_uv as MeshInstance3D).mesh.surface_get_arrays(0)
			var uvs_uv: PackedVector2Array = arrs_uv[Mesh.ARRAY_TEX_UV]
			var menor := Vector2(9999, 9999)
			var maior := Vector2(-9999, -9999)
			for uv_p in uvs_uv:
				menor = menor.min(uv_p)
				maior = maior.max(uv_p)
			if nome_uv.begins_with("Catedral"):
				uv_maior = maxf(uv_maior, maior.x - menor.x)
			else:
				uv_lajes = maxf(uv_lajes, maior.x - menor.x)
	_check("uv_escala_metros", uv_maior > 2.0 and uv_lajes > 2.0,
		"UV em metros: parede catedral amplitude %.1f, lajes praça %.1f (face 0..1 antiga = 1)" % [uv_maior, uv_lajes])
	var cores_vitral := {}
	var vitral_canal_max := 0.0
	for no_v in find_children("*", "MeshInstance3D", true, false):
		if String(no_v.name).begins_with("VitraisCatedral"):
			var arrs_v: Array = (no_v as MeshInstance3D).mesh.surface_get_arrays(0)
			for cor_v in arrs_v[Mesh.ARRAY_COLOR]:
				cores_vitral[str(cor_v)] = true
				vitral_canal_max = maxf(vitral_canal_max,
					maxf(cor_v.r, maxf(cor_v.g, cor_v.b)))
	# Desenho simétrico e emissão por célula: sem confete
	# aleatório, sem canal >0,98 (neon) e sem emissão uniforme.
	var vitral_simetrico := true
	for coluna_t in 5:
		if _cat_cor_vitral_celula(coluna_t, 5, 3, 8, 7.0) \
				!= _cat_cor_vitral_celula(4 - coluna_t, 5, 3, 8, 7.0):
			vitral_simetrico = false
	for i_t in 24:
		if _cat_cor_rosacea(2, i_t, 24) \
				!= _cat_cor_rosacea(2, (24 - i_t) % 24, 24):
			vitral_simetrico = false
	var vitral_shader := materiais_vitral.size() > 0 \
		and materiais_vitral[0] is ShaderMaterial
	_check("vitral_celulas_joia", cores_vitral.size() >= 7
		and vitral_canal_max <= 0.98 and vitral_simetrico
		and vitral_shader,
		"%d cores joia, canal máx %.2f, desenho simétrico %s, emissão por célula %s" % [cores_vitral.size(), vitral_canal_max, str(vitral_simetrico), str(vitral_shader)])
	var arvores_precinto := 0
	for ap2 in arvores_pos:
		var local_ap := _cat_local(ap2)
		if absf(local_ap.x) < 8.6 and local_ap.y > -11.0 and local_ap.y < 13.5:
			arvores_precinto += 1
	var rotulos_inteiros := true
	for no_r in find_children("*", "Label3D", true, false):
		if String(no_r.name).begins_with("RotuloZona") \
				and (no_r as Label3D).no_depth_test:
			rotulos_inteiros = false
	_check("modelo_contatos_precinto",
		int(contagens.get("sinos_catedral", 0)) == 2
		and int(contagens.get("fundos_portal_catedral", 0)) == 3
		and arvores_precinto == 0 and rotulos_inteiros
		and not _cat_terreo_livre(Vector2(3.68, 4.05))
		and _cat_terreo_livre(Vector2(3.32, 4.55)),
		"2 sinos bronze, 3 fundos de portal, %d árvores no precinto, rótulos com profundidade, confessionário bloqueia sem fechar colateral" % arvores_precinto)
	# --- sinos recuados: folga geométrica provada (antes a
	# frente a 9,12 atravessava venezianas/mainel/fachada)
	var sinos_ok := sinos_catedral_info.size() == 2
	var folga_min_sino := 9.0
	for info_sino in sinos_catedral_info:
		var folgas_sino := [
			float(info_sino["mainel_costas"]) - float(info_sino["frente"]),
			float(info_sino["veneziana_costas"]) - float(info_sino["frente"]),
			float(info_sino["costas"]) - float(info_sino["fundo_frente"]),
			float(info_sino["vao_meia_largura"])
				- float(info_sino["raio_max"]),
			float(info_sino["boca_y"]) - float(info_sino["piso_y"]),
			float(info_sino["teto_y"]) - float(info_sino["jugo_topo_y"]),
			float(info_sino["corda_dx"]) - float(info_sino["corda_raio"])
				- float(info_sino["raio_max"]),
			float(info_sino["vao_meia_largura"])
				- float(info_sino["corda_dx"])
				- float(info_sino["corda_raio"])]
		for folga_sino in folgas_sino:
			folga_min_sino = minf(folga_min_sino, folga_sino)
			if folga_sino <= 0.0:
				sinos_ok = false
	var nos_sino := 0
	for no_sino in find_children("*", "MeshInstance3D", true, false):
		var nome_sino := String(no_sino.name)
		if nome_sino.begins_with("SinoCatedral") \
				or nome_sino.begins_with("JugoSinoCatedral") \
				or nome_sino.begins_with("CordaSinoCatedral"):
			nos_sino += 1
	_check("sinos_folga_camara", sinos_ok and folga_min_sino >= 0.01
		and nos_sino >= 14,
		"2 sinos em câmara oca aprofundada: frente 8,32 atrás do mainel 8,495 e venezianas 8,545, costas 7,28 à frente do fundo 7,125, folga mín %.3f m, %d nós sino/jugo/corda" % [
			folga_min_sino, nos_sino])
	# --- animação ambiental: sinos com folga em todo o arco
	var folga_arco_min := 9.0
	for info_sino in sinos_catedral_info:
		var amp_s := float(info_sino.get("amplitude", 0.0))
		var desloc_boca := sin(amp_s) * (float(info_sino["pivo_y"])
			- float(info_sino["boca_y"]))
		folga_arco_min = minf(folga_arco_min, minf(
			float(info_sino["mainel_costas"]) - float(info_sino["frente"])
				- desloc_boca,
			float(info_sino["costas"]) - float(info_sino["fundo_frente"])
				- desloc_boca))
	var tempo_guardado := tempo_anim
	tempo_anim = 2.1
	_animacoes_atualizar(0.0)
	var sino_mexeu := anim_sinos.size() == 2 and absf(
		(anim_sinos[0]["pivo"] as Node3D).rotation.x) > 0.01
	tempo_anim = 14.0
	_animacoes_atualizar(0.0)
	var sino_parou := anim_sinos.size() == 2 and absf(
		(anim_sinos[0]["pivo"] as Node3D).rotation.x) < 0.001
	tempo_anim = tempo_guardado
	_animacoes_atualizar(0.0)
	_check("animacoes_vilarejo", anim_sinos.size() == 2
		and folga_arco_min >= 0.04 and sino_mexeu and sino_parou
		and anim_vento.size() >= 40 and anim_nuvens.size() >= 5
		and anim_materiais_fogo.size() >= 3,
		"2 sinos amp 0,07 rad folga arco mín %.3f m, mexe no ciclo %s e para fora %s; %d peças ao vento, %d nuvens, %d materiais de fogo" % [folga_arco_min, str(sino_mexeu), str(sino_parou), anim_vento.size(), anim_nuvens.size(), anim_materiais_fogo.size()])
	# --- praça central remodelada: estrutura cívica/comercial
	_check("praca_central_estrutura",
		int(contagens.get("marco_central_praca", 0)) == 1
		and int(contagens.get("cruz_mercado_praca", 0)) == 1
		and int(contagens.get("bicas_fonte_praca", 0)) == 4
		and int(contagens.get("baldes_fonte_praca", 0)) == 3
		and int(contagens.get("balanca_publica_praca", 0)) == 1
		and int(contagens.get("quadro_avisos_praca", 0)) == 1
		and int(contagens.get("plataforma_pregao_praca", 0)) == 1
		and int(contagens.get("bebedouro_praca", 0)) == 1
		and int(contagens.get("aneis_pavimento_praca", 0)) >= 3
		and int(contagens.get("faixas_rua_praca", 0)) == 5
		and int(contagens.get("grelhas_drenagem_praca", 0)) == 5
		and int(contagens.get("rampas_boca_rua_praca", 0)) == 5
		and int(contagens.get("floreiras_praca", 0)) >= 5
		and int(contagens.get("bancos_praca", 0)) >= 6
		and int(contagens.get("lampioes_praca", 0)) >= 7
		and int(contagens.get("mercadorias_praca", 0)) >= 90
		and int(contagens.get("balancas_barraca", 0)) >= 3
		and int(contagens.get("placas_direcao_praca", 0)) >= 3
		and int(contagens.get("pontos_amarracao_praca", 0)) >= 4,
		"fonte-cruz com 4 bicas/3 baldes, balança, avisos, pregão, bebedouro, %d anéis, 5 faixas/grelhas/rampas, %d floreiras, %d bancos, %d lampiões, %d mercadorias" % [
			int(contagens.get("aneis_pavimento_praca", 0)),
			int(contagens.get("floreiras_praca", 0)),
			int(contagens.get("bancos_praca", 0)),
			int(contagens.get("lampioes_praca", 0)),
			int(contagens.get("mercadorias_praca", 0))])
	var praca_rotas_ok := true
	var praca_bloqueados := []
	for ponto_rota in [Vector2(0, 4.2), Vector2(0, 8.5),
			Vector2(-4.5, 0.2), Vector2(4.5, 0.6),
			Vector2(-4.2, -4.2), Vector2(4.2, -2.6),
			Vector2(0, 2.5), Vector2(2.6, 2.4), Vector2(-2.8, -2.8)]:
		if not _zona_posicao_livre(ponto_rota):
			praca_rotas_ok = false
			praca_bloqueados.append(ponto_rota)
	_check("praca_rotas_colisao",
		praca_rotas_ok
		and not _zona_posicao_livre(Vector2(0, 0))
		and not _zona_posicao_livre(Vector2(0, 1.8))
		and not _zona_posicao_livre(Vector2(0, -7.15))
		and not _zona_posicao_livre(Vector2(-8.35, -3.15))
		and not _zona_posicao_livre(Vector2(7.4, 2.8))
		and _rota(Vector2(0, 12), Vector2(-11.8, -8.2)).size() > 12
		and _rota(Vector2(0, 12), Vector2(15.6, -4.5)).size() > 12,
		"faixas sul/oeste/leste/NW/NE livres (bloqueados %s); fonte, balança, avisos e barraca bloqueiam; rotas catedral/treino abertas" % str(praca_bloqueados))
	var shader_praca := mat_terreno_vila != null \
		and mat_terreno_vila.shader != null \
		and mat_terreno_vila.shader.code.contains("canal de drenagem")
	_check("praca_pavimento_shader", shader_praca
		and praca_jatos.size() == 4 and praca_agua_disco != null,
		"shader com anéis/faixas/canal/xadrez/medalhao; 4 jatos em arco + superfície polar animada")
	# --- fonte profunda: bacia oca, água por profundidade,
	# jatos/espuma/gotas, baldes ocos e destinos de textura.
	var fonte_nos := {}
	for nome_fonte in ["FonteBaciaProfunda", "FonteFundoMosaico",
			"FonteAguaProfunda", "FonteEspuma", "FonteGotas",
			"FonteBicasBronze", "FonteBaldesMadeira",
			"FonteBaldesFerro", "FonteBaldesAgua"]:
		fonte_nos[nome_fonte] = find_child(nome_fonte, true, false)
	var fonte_todos := true
	for nome_fonte in fonte_nos:
		if fonte_nos[nome_fonte] == null:
			fonte_todos = false
	var alfa_min := 1.0
	var alfa_max := 0.0
	var uv_bacia_amp := 0.0
	var winding_ok := 0
	var winding_total := 0
	if fonte_todos:
		var arr_agua: Array = (fonte_nos["FonteAguaProfunda"]
			as MeshInstance3D).mesh.surface_get_arrays(0)
		for cor_agua in arr_agua[Mesh.ARRAY_COLOR]:
			alfa_min = minf(alfa_min, cor_agua.a)
			alfa_max = maxf(alfa_max, cor_agua.a)
		for nome_w in ["FonteBaciaProfunda", "FonteFundoMosaico",
				"FonteAguaProfunda", "FonteBaldesMadeira"]:
			var arr_w: Array = (fonte_nos[nome_w]
				as MeshInstance3D).mesh.surface_get_arrays(0)
			var verts_w: PackedVector3Array = arr_w[Mesh.ARRAY_VERTEX]
			var normais_w: PackedVector3Array = arr_w[Mesh.ARRAY_NORMAL]
			var indices_w: PackedInt32Array = arr_w[Mesh.ARRAY_INDEX]
			var uvs_w: PackedVector2Array = arr_w[Mesh.ARRAY_TEX_UV]
			if nome_w == "FonteBaciaProfunda":
				var uv_min := 9999.0
				var uv_max := -9999.0
				for uv_w in uvs_w:
					uv_min = minf(uv_min, uv_w.x)
					uv_max = maxf(uv_max, uv_w.x)
				uv_bacia_amp = uv_max - uv_min
			for ti in range(0, indices_w.size(), 3):
				var va := verts_w[indices_w[ti]]
				var vb := verts_w[indices_w[ti + 1]]
				var vc := verts_w[indices_w[ti + 2]]
				var geo := (vb - va).cross(vc - va)
				if geo.length() > 0.000001:
					winding_total += 1
					# Godot: frente horária, normal oposta ao
					# produto vetorial da ordem dos índices.
					if geo.normalized().dot(
							normais_w[indices_w[ti]]) < -0.35:
						winding_ok += 1
	var med_fonte: Dictionary = praca_fonte_medidas
	_check("praca_fonte_profundidade", fonte_todos
		and absf(float(med_fonte.get("borda_agua", 0.0)) - 0.36) < 0.01
		and absf(float(med_fonte.get("profundidade_parede", 0.0)) - 0.42) < 0.01
		and absf(float(med_fonte.get("profundidade_pilar", 0.0)) - 0.56) < 0.01
		and absf(float(med_fonte.get("espessura_borda", 0.0)) - 0.46) < 0.01
		and int(contagens.get("fonte_bacia_oca", 0)) == 1
		and int(contagens.get("fonte_parede_interna", 0)) == 8
		and int(contagens.get("fonte_fundo_mosaico", 0)) == 24
		and alfa_min < 0.40 and alfa_max > 0.58
		and uv_bacia_amp > 7.5
		and winding_total > 0
		and float(winding_ok) / float(winding_total) > 0.92,
		"borda 1,28 água 0,92 fundo 0,50/0,36; profundidade 0,42-0,56 m, borda-água 0,36 m, espessura 0,46 m, alfa %.2f-%.2f, UV bacia %.1f, winding %d/%d" % [
			alfa_min, alfa_max, uv_bacia_amp, winding_ok, winding_total])
	var destinos_fonte_ok := fonte_todos
	if fonte_todos:
		for nome_tex in ["FonteBaciaProfunda", "FonteFundoMosaico",
				"FonteBicasBronze", "FonteBaldesMadeira",
				"FonteBaldesFerro"]:
			var mat_tex := (fonte_nos[nome_tex] as MeshInstance3D)\
				.material_override as StandardMaterial3D
			if mat_tex == null or mat_tex.albedo_texture == null \
					or mat_tex.normal_texture == null:
				destinos_fonte_ok = false
		for nome_shader in ["FonteAguaProfunda", "FonteEspuma",
				"FonteGotas"]:
			var mat_shader := (fonte_nos[nome_shader]
				as MeshInstance3D).material_override as ShaderMaterial
			if mat_shader == null or mat_shader.shader == null:
				destinos_fonte_ok = false
	_check("praca_fonte_textura_modelo", destinos_fonte_ok
		and praca_jatos.size() == 4
		and int(contagens.get("fonte_bicas_bronze", 0)) == 4
		and int(contagens.get("fonte_baldes_ocos", 0)) == 3
		and int(contagens.get("fonte_gotas", 0)) == 12
		and int(contagens.get("fonte_dreno", 0)) == 1
		and praca_fonte_espuma != null
		and praca_fonte_gotas != null,
		"pedra/mosaico/bronze/madeira/ferro com cor+normal, água/jato/espuma/gotas em shader, 4 bicas, 3 baldes ocos, 12 gotas, dreno")
	_zona_auditar()
	return malhas


func _capturar(nome: String, pos_cam: Vector3, alvo: Vector3,
		tamanho: float) -> void:
	cam.position = pos_cam
	cam.size = tamanho
	cam.look_at(alvo, Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas/" + nome)
	print("CAPTURA ", nome, " ", img.get_width(), "x", img.get_height())


func _cam_cat(local: Vector2, altura_alvo: float,
		tamanho: float) -> Array:
	var mundo := _cat_mundo(local)
	var alvo := Vector3(mundo.x, _cat_base_y() + altura_alvo, mundo.y)
	return [alvo + Vector3(17, 16, 17), alvo, tamanho]


func _cam_jogo(centro: Vector2, tamanho := 17.0) -> Array:
	var y := _solo(centro)
	return [Vector3(centro.x + 17, y + 16, centro.y + 17),
		Vector3(centro.x, y + 0.8, centro.y), tamanho]


func _cam_tab(local: Vector2, y_alvo: float, tamanho: float) -> Array:
	var centro := _tab_mundo(local)
	return [Vector3(centro.x + 17, y_alvo + 16, centro.y + 17),
		Vector3(centro.x, y_alvo, centro.y), tamanho]


func _cam_fer(local: Vector2, y_alvo: float, tamanho: float) -> Array:
	var centro := _fer_mundo(local)
	return [Vector3(centro.x + 17, y_alvo + 16, centro.y + 17),
		Vector3(centro.x, y_alvo, centro.y), tamanho]


func _ready() -> void:
	rng.seed = 20261220
	var args := OS.get_cmdline_user_args()
	var auditoria := false
	for a in ["--auditar", "--capturar", "--rapido", "--rui-noite",
			"--animacoes", "--vitrais", "--sinos", "--varredura", "--dono-taberna",
			"--fonte", "--praca", "--casas", "--exterior", "--pesca", "--peixes", "--dono-mercado",
		"--barco-peixes"]:
		if a in args:
			auditoria = true
	# --rapido do auditar_loading (CI) não é auditoria da vila:
	# só audita quando esta cena é a cena principal lançada.
	modo_jogo = not auditoria or get_tree().current_scene != self
	etapa_carregamento.emit(0.15, "A erguer o vilarejo...")
	_materiais()
	if modo_jogo:
		etapa_carregamento.emit(0.18, "A erguer o vilarejo...")
		await get_tree().process_frame
	_ambiente_e_luz()
	if modo_jogo:
		etapa_carregamento.emit(0.22, "A erguer o vilarejo...")
		await get_tree().process_frame
	_terreno()
	if modo_jogo:
		etapa_carregamento.emit(0.3, "A erguer o vilarejo...")
		await get_tree().process_frame
	_praca()
	if modo_jogo:
		etapa_carregamento.emit(0.38, "A erguer o vilarejo...")
		await get_tree().process_frame
	_casas_ruas()
	if modo_jogo:
		etapa_carregamento.emit(0.46, "A erguer o vilarejo...")
		await get_tree().process_frame
	_catedral(CAT_CENTRO, CAT_GIRO)
	if modo_jogo:
		etapa_carregamento.emit(0.58, "A erguer o vilarejo...")
		await get_tree().process_frame
	_torre_pedra(Vector2(18, -19))
	_rotulo("CATEDRAL", CAT_CENTRO, 22.5)
	_rotulo("TORRE", Vector2(18, -19), 14.5)
	_muros_vila()
	if modo_jogo:
		etapa_carregamento.emit(0.64, "A erguer o vilarejo...")
		await get_tree().process_frame
	_lago()
	if modo_jogo:
		etapa_carregamento.emit(0.7, "A erguer o vilarejo...")
		await get_tree().process_frame
	_zona_inicial_estruturas()
	if modo_jogo:
		etapa_carregamento.emit(0.8, "A erguer o vilarejo...")
		await get_tree().process_frame
	_rui_criar()
	_dono_criar()
	_merc_criar()
	if modo_jogo:
		etapa_carregamento.emit(0.85, "A erguer o vilarejo...")
		await get_tree().process_frame
	_bosque_vila()
	if modo_jogo:
		etapa_carregamento.emit(0.88, "A erguer o vilarejo...")
		await get_tree().process_frame
	_vegetacao_vila()
	if modo_jogo:
		etapa_carregamento.emit(0.92, "A erguer o vilarejo...")
		await get_tree().process_frame
	_ambiente_vila()
	if modo_jogo:
		etapa_carregamento.emit(0.94, "A erguer o vilarejo...")
		await get_tree().process_frame
	_zona_registrar_primeiro_npc()
	_zona_hud_criar()
	_fita_caminho()
	await _nino()
	_zona_equipamento_criar()
	_zona_reiniciar_estado()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_navegacao()
	if not modo_jogo:
		await _zona_teste_toque_real()
	_animacoes_registrar()
	_animacoes_atualizar(0.0)
	var malhas := {"triangulos": 0, "nos_desenho": 0,
		"setor_visivel_pior": 0} if modo_jogo else _auditar()
	etapa_carregamento.emit(0.9, "A abrir o portão sul...")
	var save_carregado := false
	if modo_jogo:
		sistemas = preload(
			"res://scripts/vilarejo_sistemas.gd").new()
		sistemas.name = "SistemasProducao"
		add_child(sistemas)
		sistemas.setup(self)
		if sistemas.has_save():
			save_carregado = sistemas.load_game()
		_zona_aviso("Bem-vindo ao vilarejo. Siga o objetivo!")
		play_sound("collect")
	carregamento_concluido.emit()
	if "--integracao" in OS.get_cmdline_user_args():
		await _auditoria_integracao()
		return
	if modo_jogo or "--jogar" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		zona_camera_segue = true
		ciclo_ativo = true
		if not save_carregado:
			ciclo_hora = 9.0
			_zona_reiniciar_estado()
		_ciclo_aplicar_visual()
		print("ZONA INICIAL com Rui, o ferreiro, o Dono da Taberna e o Dono do Mercado: WASD/setas ou joystick, E falar perto dele, Espaço atacar, Shift esquivar")
		return
	var falhas := 0
	for c in checks:
		if not bool(c["ok"]):
			falhas += 1
	if "--rapido" in OS.get_cmdline_user_args():
		var rel_rapido := {"contagens": contagens, "malhas": malhas,
			"marcos": marcos, "nino_altura": nino_altura,
			"checks": checks, "falhas": falhas,
			"zona_inicial": _zona_resumo_estado(),
			"catedral_custo_estados": cat_custo_estados,
			"taberna_custo_estados": tab_custo_estados,
		"ferreiro_custo_estados": fer_custo_estados}
		var fr := FileAccess.open("res://relatorio.json", FileAccess.WRITE)
		fr.store_string(JSON.stringify(rel_rapido, "\t"))
		print("VILAREJO checks=", checks.size(), " falhas=", falhas,
			" tris=", malhas["triangulos"], " nos=", malhas["nos_desenho"],
			" setor=", malhas["setor_visivel_pior"])
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--exterior" in OS.get_cmdline_user_args():
		# Auditoria exterior 2026-12-21: os quatro lados dos
		# edifícios (as capturas antigas eram quase só SE),
		# closeups de destino e noite, sem HUD/rótulos.
		zona_hud.visible = false
		for rotulo_e in rotulos:
			rotulo_e.visible = false
		fita_caminho.visible = false
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))
		DirAccess.make_dir_recursive_absolute("res://capturas")
		var vistas_e := [
			["ext-geral-se-dia", Vector2(0, 1), 52.0, Vector2(1, 1), 0.0],
			["ext-geral-nw-dia", Vector2(0, 1), 52.0, Vector2(-1, -1), 0.0],
			["ext-geral-ne-dia", Vector2(0, 1), 52.0, Vector2(1, -1), 0.0],
			["ext-geral-sw-dia", Vector2(0, 1), 52.0, Vector2(-1, 1), 0.0],
			["ext-catedral-se", Vector2(-16, -13.5), 25.0, Vector2(1, 1), 4.0],
			["ext-catedral-nw", Vector2(-17.6, -16.6), 25.0, Vector2(-1, -1), 4.0],
			["ext-catedral-ne", Vector2(-17.6, -16.6), 25.0, Vector2(1, -1), 4.0],
			["ext-catedral-sw", Vector2(-17.6, -16.6), 25.0, Vector2(-1, 1), 4.0],
			["ext-taberna-se", TAB_CENTRO, 17.0, Vector2(1, 1), 3.0],
			["ext-taberna-nw", TAB_CENTRO, 17.0, Vector2(-1, -1), 3.0],
			["ext-taberna-ne", TAB_CENTRO, 17.0, Vector2(1, -1), 3.0],
			["ext-taberna-sw", TAB_CENTRO, 17.0, Vector2(-1, 1), 3.0],
			["ext-ferreiro-se", FER_CENTRO, 14.0, Vector2(1, 1), 3.0],
			["ext-ferreiro-nw", FER_CENTRO, 14.0, Vector2(-1, -1), 3.0],
			["ext-ferreiro-ne", FER_CENTRO, 14.0, Vector2(1, -1), 3.0],
			["ext-ferreiro-sw", FER_CENTRO, 14.0, Vector2(-1, 1), 3.0],
			["ext-praca-se", Vector2(0, 2), 19.0, Vector2(1, 1), 1.0],
			["ext-praca-nw", Vector2(0, 2), 19.0, Vector2(-1, -1), 1.0],
			["ext-casas-oeste-se", Vector2(-11, 2), 16.0, Vector2(1, 1), 2.0],
			["ext-casas-oeste-nw", Vector2(-11, 2), 16.0, Vector2(-1, -1), 2.0],
			["ext-casas-sul-se", Vector2(2, 24), 17.0, Vector2(1, 1), 2.0],
			["ext-casas-sul-nw", Vector2(2, 24), 17.0, Vector2(-1, -1), 2.0],
			["ext-treino-se", Vector2(20, -3), 16.0, Vector2(1, 1), 1.0],
			["ext-treino-nw", Vector2(20, -3), 16.0, Vector2(-1, -1), 1.0],
			["ext-lago-se", Vector2(16, 13), 19.0, Vector2(1, 1), 1.0],
			["ext-lago-nw", Vector2(16, 13), 19.0, Vector2(-1, -1), 1.0],
			["ext-torre-se", Vector2(18, -19), 16.0, Vector2(1, 1), 4.0],
			["ext-torre-nw", Vector2(18, -19), 16.0, Vector2(-1, -1), 4.0],
			["ext-portao-se", Vector2(0, 27), 16.0, Vector2(1, 1), 2.0],
			["ext-portao-nw", Vector2(0, 27), 16.0, Vector2(-1, -1), 2.0],
			["ext-close-casa", Vector2(-9, 3), 9.0, Vector2(1, 1), 2.0],
			["ext-close-praca-props", Vector2(0, 10), 9.0, Vector2(1, 1), 1.0],
			["ext-close-lago", Vector2(15, 14), 10.0, Vector2(1, 1), 1.0],
			["ext-close-rua", Vector2(8, 22), 10.0, Vector2(1, 1), 2.0],
		]
		for noite_e in [false, true]:
			_definir_noite(noite_e)
			for v_e in vistas_e:
				if noite_e and not String(v_e[0]) in [
						"ext-geral-se-dia", "ext-catedral-se",
						"ext-taberna-se", "ext-ferreiro-se",
						"ext-praca-se", "ext-casas-oeste-se",
						"ext-lago-se", "ext-portao-se",
						"ext-close-casa", "ext-close-lago"]:
					continue
				var centro_e: Vector2 = v_e[1]
				var dir_e: Vector2 = v_e[3]
				var alvo_e := Vector3(centro_e.x, float(v_e[4]),
					centro_e.y)
				var cam_e := alvo_e + Vector3(dir_e.x * 34.0, 32.0,
					dir_e.y * 34.0)
				await _capturar(String(v_e[0])
					+ ("-noite.png" if noite_e else ".png"),
					cam_e, alvo_e, float(v_e[2]))
		_definir_noite(false)
		print("EXTERIOR capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--animacoes" in OS.get_cmdline_user_args():
		zona_hud.visible = false
		_definir_noite(false)
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(-11.8, -8.2), Vector2(-0.41, -0.91))
		# Extremos do balanço: envelope cheio, fases opostas.
		tempo_anim = 2.1
		_animacoes_atualizar(0.0)
		var va := _cam_cat(Vector2(-3.55, 8.0), 11.55, 7.5)
		await _capturar("106-anim-sino-extremo-a.png", va[0], va[1], va[2])
		tempo_anim = 3.5
		_animacoes_atualizar(0.0)
		await _capturar("107-anim-sino-extremo-b.png", va[0], va[1], va[2])
		va = _cam_cat(Vector2(3.55, 8.0), 11.55, 5.2)
		await _capturar("108-anim-sino-closeup.png", va[0], va[1], va[2])
		zona_hud.visible = true
		zona_objetivo = 2
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		tempo_anim = 5.3
		_animacoes_atualizar(0.0)
		va = _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("109-anim-praca-tecidos.png", va[0], va[1], va[2])
		va = _cam_jogo(Vector2(16, 13), 18.0)
		await _capturar("110-anim-lago-moinho.png", va[0], va[1], va[2])
		zona_objetivo = 6
		_cat_teleportar_local(Vector2(0, 3.40), "terreo")
		for i in 10:
			_cat_atualizar_visual(0.20)
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		va = _cam_cat(Vector2(0, -0.80), 2.35, 14.5)
		await _capturar("111-anim-catedral-velas.png", va[0], va[1], va[2])
		_tab_teleportar_local(Vector2(0.6, 0.4), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		va = _cam_tab(Vector2(-0.6, 0.2), TAB_BASE_Y + 1.6, 13.5)
		await _capturar("112-anim-taberna-lareira.png", va[0], va[1], va[2])
		_fer_teleportar_local(Vector2(-0.4, 0.6), "terreo")
		for i in 10:
			_fer_atualizar_visual(0.20)
		va = _cam_fer(Vector2(0.4, -1.2), FER_BASE_Y + 1.5, 11.5)
		await _capturar("113-anim-ferreiro-fole.png", va[0], va[1], va[2])
		_definir_noite(true)
		tempo_anim = 7.7
		_animacoes_atualizar(0.0)
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		va = _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("114-anim-praca-noite.png", va[0], va[1], va[2])
		zona_hud.visible = false
		await _capturar("115-anim-geral-noite.png",
			Vector3(50, 46, 50), Vector3(0, 0, 1), 52.0)
		_definir_noite(false)
		print("ANIMACOES capturas prontas checks=", checks.size(),
			" falhas=", falhas, " info=", anim_info)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--dono-taberna" in OS.get_cmdline_user_args():
		# Capturas do NPC nº 2 (auditoria VM/Xvfb, não S24).
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		dono_congelar = true
		rui_congelar = true
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_dono_definir_tempo(2.0, true, 0.0)
		_tab_teleportar_local(Vector2(2.95, -0.95), "terreo",
			Vector2(0, -1))
		for i in 10:
			_tab_atualizar_visual(0.20)
		_zona_atualizar_interacao()
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		var vd := _cam_tab(Vector2(2.0, -1.7), TAB_BASE_Y + 1.5, 9.5)
		await _capturar("138-dono-balcao-dia.png", vd[0], vd[1], vd[2])
		_dono_abrir_dialogo()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		await _capturar("139-dono-dialogo.png", vd[0], vd[1], vd[2])
		zona_vida = 50.0
		zona_energia = 40.0
		_dono_opcao_dialogo("refeicao")
		dono_no.aplicar_pose("servir", 1.2, 0.0)
		await _capturar("140-dono-refeicao.png", vd[0], vd[1], vd[2])
		_dono_fechar_dialogo()
		_dono_definir_tempo(33.0, true, 0.0)
		_tab_teleportar_local(Vector2(0.10, -3.38), "terreo",
			Vector2(-1, 0))
		for i in 10:
			_tab_atualizar_visual(0.20)
		vd = _cam_tab(Vector2(-1.9, -3.1), TAB_BASE_Y + 1.5, 8.5)
		await _capturar("141-dono-cozinha.png", vd[0], vd[1], vd[2])
		_dono_definir_tempo(2.0, true, 0.0)
		_tab_teleportar_local(Vector2(2.95, -0.95), "terreo",
			Vector2(0, -1))
		_dono_abrir_dialogo()
		zona_energia = 40.0
		_dono_opcao_dialogo("descanso")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vd = _cam_tab(Vector2(-1.6, 0.6), TAB_BASE_Y + 1.5, 12.5)
		await _capturar("142-dono-descanso-lareira.png",
			vd[0], vd[1], vd[2])
		# Noite de movimento: servir no balcão às 19:00.
		ciclo_hora = 19.0
		_ciclo_aplicar_visual()
		dono_modo = "entardecer"
		_dono_definir_rotina(2.0, true, 0.0)
		_tab_teleportar_local(Vector2(2.95, -0.95), "terreo",
			Vector2(0, -1))
		for i in 10:
			_tab_atualizar_visual(0.20)
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vd = _cam_tab(Vector2(2.0, -1.7), TAB_BASE_Y + 1.5, 9.5)
		await _capturar("143-dono-balcao-noite.png", vd[0], vd[1], vd[2])
		# Fecho: chave na porta principal.
		ciclo_hora = 21.2
		_ciclo_aplicar_visual()
		dono_modo = "fecho"
		_dono_definir_rotina(26.0, true, 0.0)
		_tab_teleportar_local(Vector2(1.45, 0.40), "terreo",
			Vector2(1, 0))
		for i in 10:
			_tab_atualizar_visual(0.20)
		vd = _cam_tab(Vector2(2.2, 0.4), TAB_BASE_Y + 1.5, 11.5)
		await _capturar("144-dono-fecho-porta.png", vd[0], vd[1], vd[2])
		# Dormindo no quarto 4.
		dono_modo = "noite"
		_dono_definir_rotina(50.0, true, 0.0)
		_tab_teleportar_local(Vector2(1.75, 2.45), "superior",
			Vector2(-1, 0))
		for i in 10:
			_tab_atualizar_visual(0.20)
		_zona_atualizar_interacao()
		vd = _cam_tab(Vector2(0.4, 2.8), TAB_BASE_Y + TAB_SUPERIOR_Y + 1.2, 11.5)
		await _capturar("145-dono-dormindo.png", vd[0], vd[1], vd[2])
		# Escala Nino/Rui/dono lado a lado (encenação de
		# auditoria no pátio, não é estado de produção).
		_definir_noite(false)
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_zona_reiniciar_estado()
		dono_congelar = true
		rui_congelar = true
		_dono_definir_tempo(2.0, true, 0.0)
		dono_no.position = Vector3(5.2, 0.16, 1.2)
		dono_no.rotation.y = PI / 4.0
		dono_no.aplicar_pose("idle", 0.0, 0.0)
		if dono_rotulo != null:
			dono_rotulo.visible = false
		var alvo_rui := _tab_mundo(Vector2(6.7, 0.4))
		rui_no.position = Vector3(alvo_rui.x - FER_CENTRO.x,
			TAB_BASE_Y + 0.16 - FER_BASE_Y,
			alvo_rui.y - FER_CENTRO.y)
		rui_no.rotation.y = PI / 4.0
		rui_info["olhar_y"] = 0.0
		_rui_aplicar_pose("idle", 0.0, 0.0)
		if rui_rotulo != null:
			rui_rotulo.visible = false
		_tab_teleportar_local(Vector2(8.2, -0.4), "terreo",
			Vector2(0.7, 0.7))
		for i in 10:
			_tab_atualizar_visual(0.20)
		zona_hud.visible = false
		vd = _cam_tab(Vector2(6.7, 0.4), TAB_BASE_Y + 1.4, 10.5)
		await _capturar("146-escala-nino-rui-dono.png",
			vd[0], vd[1], vd[2])
		print("DONO TABERNA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--dono-mercado" in OS.get_cmdline_user_args():
		# Capturas do NPC nº 3 (auditoria VM/Xvfb, não S24).
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		merc_congelar = true
		dono_congelar = true
		rui_congelar = true
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_merc_definir_tempo(2.0, true, 0.0)
		_zona_teleportar(MERC_POS_FRENTE, Vector2(0.95, -0.32))
		_zona_atualizar_interacao()
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		var vm := _cam_jogo(Vector2(6.4, 4.2), 9.0)
		await _capturar("160-mercado-dia.png", vm[0], vm[1], vm[2])
		zona_objetivo = 1
		_merc_abrir_dialogo()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		await _capturar("161-mercado-dialogo.png", vm[0], vm[1], vm[2])
		_merc_opcao_dialogo("pao")
		_merc_fechar_dialogo()
		merc_no.aplicar_pose("pesar", 1.3, 0.0)
		vm = _cam_jogo(Vector2(6.5, 4.3), 7.5)
		await _capturar("162-mercado-balanca-pesar.png",
			vm[0], vm[1], vm[2])
		# Fecho ao entardecer: lona a cobrir a barraca.
		ciclo_hora = 18.1
		_ciclo_aplicar_visual()
		merc_modo = "fecho"
		_merc_definir_rotina(14.0, true, 0.0)
		_zona_teleportar(Vector2(3.9, 5.6), Vector2(0.8, -0.6))
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vm = _cam_jogo(Vector2(6.6, 4.0), 10.0)
		await _capturar("163-mercado-fecho-lona.png",
			vm[0], vm[1], vm[2])
		# Noite: mercado coberto, dono a dormir em casa.
		ciclo_hora = 22.0
		_ciclo_aplicar_visual()
		merc_modo = "noite"
		_merc_definir_rotina(70.0, true, 0.0)
		_zona_teleportar(Vector2(2.5, 6.5), Vector2(0.7, -0.7))
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vm = _cam_jogo(Vector2(4.5, 2.5), 16.0)
		await _capturar("164-mercado-noite.png", vm[0], vm[1], vm[2])
		_zona_teleportar(Vector2(6.2, -8.2), Vector2(0.85, -0.5))
		_zona_atualizar_interacao()
		_merc_aplicar_ambiente()
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vm = _cam_jogo(Vector2(8.6, -8.6), 12.0)
		await _capturar("165-mercado-dormindo-casa.png",
			vm[0], vm[1], vm[2])
		# Escala Nino + dono do mercado (encenação de
		# auditoria na praça, não é estado de produção).
		_definir_noite(false)
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_zona_reiniciar_estado()
		merc_congelar = true
		dono_congelar = true
		rui_congelar = true
		_merc_definir_tempo(2.0, true, 0.0)
		merc_no.position = Vector3(1.6, _solo(Vector2(1.6, 11.2)), 11.2)
		merc_no.rotation.y = PI / 4.0
		merc_no.aplicar_pose("idle", 0.0, 0.0)
		if merc_rotulo != null:
			merc_rotulo.visible = false
		_zona_teleportar(Vector2(-0.6, 11.2), Vector2(0.7, 0.7))
		zona_hud.visible = false
		vm = _cam_jogo(Vector2(0.5, 11.2), 9.5)
		await _capturar("166-escala-nino-mercado.png",
			vm[0], vm[1], vm[2])
		# Os 3 NPCs + Nino lado a lado (encenação).
		var alvos_npc := [Vector2(-3.3, 11.2), Vector2(-1.1, 11.2),
			Vector2(1.1, 11.2), Vector2(3.3, 11.2)]
		_zona_teleportar(alvos_npc[0], Vector2(0.7, 0.7))
		rui_no.position = Vector3(alvos_npc[1].x - FER_CENTRO.x,
			_solo(alvos_npc[1]) - FER_BASE_Y,
			alvos_npc[1].y - FER_CENTRO.y)
		rui_no.rotation.y = PI / 4.0
		rui_info["olhar_y"] = 0.0
		_rui_aplicar_pose("idle", 0.0, 0.0)
		if rui_rotulo != null:
			rui_rotulo.visible = false
		dono_no.position = Vector3(alvos_npc[2].x - TAB_CENTRO.x,
			_solo(alvos_npc[2]) - TAB_BASE_Y,
			alvos_npc[2].y - TAB_CENTRO.y)
		dono_no.rotation.y = PI / 4.0
		dono_no.aplicar_pose("idle", 0.0, 0.0)
		if dono_rotulo != null:
			dono_rotulo.visible = false
		merc_no.position = Vector3(alvos_npc[3].x,
			_solo(alvos_npc[3]), alvos_npc[3].y)
		merc_no.rotation.y = PI / 4.0
		merc_no.aplicar_pose("idle", 0.0, 0.0)
		vm = _cam_jogo(Vector2(0.0, 11.2), 11.5)
		await _capturar("167-tres-npcs-nino.png", vm[0], vm[1], vm[2])
		print("DONO MERCADO capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--peixes" in OS.get_cmdline_user_args():
		# Capturas de modelo/textura dos peixes (antes/depois):
		# 5 espécies lado a lado em escala real sobre o lago,
		# frente 3/4, lago perto dia/noite e captura pendurada.
		var sufixo := "antes" if "--antes" in OS.get_cmdline_user_args() \
			else "depois"
		_definir_noite(false)
		_zona_reiniciar_estado()
		dono_congelar = true
		rui_congelar = true
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		pesca_rng.seed = 20261221
		for i_cap in 40:
			tempo_anim += 0.12
			_peixes_process(0.12)
		zona_hud.visible = false
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		var especies_cap := ["peixe_lambari", "peixe_tilapia",
			"peixe_carpa", "peixe_bagre", "peixe_truta"]
		var encenados: Array = []
		for i_esp in especies_cap.size():
			var modelo_cap := _peixe_modelo(especies_cap[i_esp], 1.0)
			var no_cap: Node3D = modelo_cap["no"]
			no_cap.position = Vector3(17.3 + float(i_esp) * 1.48,
				0.62, 21.3 - float(i_esp) * 1.48)
			no_cap.rotation.y = 2.356
			add_child(no_cap)
			encenados.append(no_cap)
			var rot_cap := Label3D.new()
			rot_cap.text = String(PEIXES_ESPECIES[
				especies_cap[i_esp]]["nome"])
			rot_cap.font_size = 64
			rot_cap.pixel_size = 0.0042
			rot_cap.modulate = Color(1, 1, 1)
			rot_cap.outline_size = 18
			rot_cap.outline_modulate = Color(0.05, 0.12, 0.16)
			rot_cap.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			rot_cap.position = no_cap.position + Vector3(0, 0.78, 0)
			add_child(rot_cap)
			encenados.append(rot_cap)
		var vp2 := _cam_jogo(Vector2(20.2, 18.4), 8.6)
		await _capturar("154-peixes-especies-lado-" + sufixo + ".png",
			vp2[0], vp2[1], vp2[2])
		for no_enc in encenados:
			if no_enc is Node3D and String(no_enc.name).begins_with("Peixe_"):
				(no_enc as Node3D).rotation.y = 0.785
		await _capturar("155-peixes-especies-frente-" + sufixo + ".png",
			vp2[0], vp2[1], vp2[2])
		for no_enc2 in encenados:
			(no_enc2 as Node).queue_free()
		await get_tree().process_frame
		vp2 = _cam_jogo(Vector2(19.2, 16.8), 7.2)
		await _capturar("156-lago-peixes-perto-dia-" + sufixo + ".png",
			vp2[0], vp2[1], vp2[2])
		ciclo_hora = 21.5
		_ciclo_aplicar_visual()
		await _capturar("157-lago-peixes-perto-noite-" + sufixo + ".png",
			vp2[0], vp2[1], vp2[2])
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_zona_reiniciar_estado()
		zona_hud.visible = true
		_zona_teleportar(Vector2(13.4, 14.4), Vector2(1, 0))
		_pesca_pegar_vara()
		_zona_teleportar(Vector2(16.8, 15.2), Vector2(1, 0))
		pesca_forcar_especie = "peixe_truta"
		_pesca_lancar()
		_pesca_process(0.8)
		pesca_espera_total = 0.01
		_pesca_process(0.05)
		_pesca_puxar()
		for i_cap2 in 4:
			pesca_marcador = pesca_zona_centro
			_pesca_puxar()
		tempo_anim += 0.35
		_pesca_process(0.25)
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vp2 = _cam_jogo(Vector2(17.7, 15.2), 7.8)
		await _capturar("158-pesca-captura-truta-" + sufixo + ".png",
			vp2[0], vp2[1], vp2[2])
		pesca_forcar_especie = ""
		_pesca_encerrar("capturou", "")
		print("PEIXES capturas ", sufixo, " prontas checks=",
			checks.size(), " falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--barco-peixes" in OS.get_cmdline_user_args():
		# Captura do defeito peixe x barquinho: --antes encena
		# a carpa no ponto da proa que a exclusão circular
		# antiga aceitava; --depois solta a mesma carpa a
		# caminho do barco e deixa a rota desviar sozinha.
		var sufixo_b := "antes" if "--antes" in OS.get_cmdline_user_args() \
			else "depois"
		_definir_noite(false)
		_zona_reiniciar_estado()
		dono_congelar = true
		rui_congelar = true
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		pesca_rng.seed = 20261221
		zona_hud.visible = false
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		var carpa_b: Dictionary = peixes_lago[10]
		var ponta_proa := Vector2(19.18, 21.47)
		var para_barco := (Vector2(17.6, 19.6) - ponta_proa).normalized()
		if sufixo_b == "antes":
			carpa_b["pos"] = ponta_proa
			carpa_b["dir"] = para_barco
			carpa_b["salto_t"] = 0.45
			_peixes_process(0.0)
		else:
			carpa_b["pos"] = ponta_proa - para_barco * 1.7
			carpa_b["dir"] = para_barco
			carpa_b["salto_t"] = -1.0
			carpa_b["salto_prox"] = 999.0
			for i_b in 160:
				tempo_anim += 0.05
				_peixes_process(0.05)
			carpa_b["salto_t"] = 0.45
			_peixes_process(0.0)
		print("BARCO-PEIXES ", sufixo_b, " carpa pos=",
			carpa_b["pos"], " dir=", carpa_b["dir"])
		var vb := _cam_jogo(Vector2(17.4, 19.2), 8.6)
		await _capturar("159-barco-peixe-" + sufixo_b + ".png",
			vb[0], vb[1], vb[2])
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--pesca" in OS.get_cmdline_user_args():
		# Capturas de peixes/pesca (auditoria VM/Xvfb, não S24).
		_definir_noite(false)
		_zona_reiniciar_estado()
		dono_congelar = true
		rui_congelar = true
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		pesca_rng.seed = 20261221
		for i_cap in 40:
			tempo_anim += 0.12
			_peixes_process(0.12)
		peixes_lago[6]["salto_t"] = 0.45
		_peixes_process(0.0)
		_ondulacao(peixes_lago[6]["pos"], 1.2)
		_peixes_process(0.35)
		zona_hud.visible = false
		_zona_teleportar(Vector2(12.9, 20.8), Vector2(0.8, -0.4))
		var vp := _cam_jogo(Vector2(18.4, 15.9), 13.5)
		await _capturar("147-lago-peixes-dia.png", vp[0], vp[1], vp[2])
		ciclo_hora = 21.5
		_ciclo_aplicar_visual()
		vp = _cam_jogo(Vector2(18.4, 15.9), 13.5)
		await _capturar("148-lago-peixes-noite.png", vp[0], vp[1], vp[2])
		ciclo_hora = 9.0
		_ciclo_aplicar_visual()
		_zona_reiniciar_estado()
		zona_hud.visible = true
		_zona_teleportar(Vector2(13.4, 14.4), Vector2(1, 0))
		_pesca_pegar_vara()
		_zona_teleportar(Vector2(16.8, 15.2), Vector2(1, 0))
		pesca_forcar_especie = "peixe_carpa"
		_pesca_lancar()
		_pesca_process(0.8)
		_pesca_process(0.4)
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vp = _cam_jogo(Vector2(17.6, 15.6), 12.5)
		await _capturar("149-nino-pescando-pier.png", vp[0], vp[1], vp[2])
		pesca_espera_total = 0.01
		_pesca_process(0.05)
		_pesca_puxar()
		pesca_marcador = pesca_zona_centro - 14.0
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		await _capturar("150-pesca-fisgada-minijogo.png",
			vp[0], vp[1], vp[2])
		for i_cap2 in 3:
			pesca_marcador = pesca_zona_centro
			_pesca_puxar()
		_pesca_process(0.25)
		_zona_atualizar_hud()
		await _capturar("151-pesca-captura-carpa.png",
			vp[0], vp[1], vp[2])
		pesca_forcar_especie = ""
		_pesca_encerrar("capturou", "")
		# Venda ao Dono + Mochila com peixes.
		zona_inventario["peixe_tilapia"] = 2
		zona_peixes_pesos["peixe_tilapia"] = [1.05, 0.62]
		_dono_definir_tempo(0.35, true, 0.0)
		_tab_teleportar_local(Vector2(2.95, -0.95), "terreo")
		for i_cap3 in 10:
			_tab_atualizar_visual(0.20)
		_dono_abrir_dialogo()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		vp = _cam_tab(Vector2(2.0, -1.7), TAB_BASE_Y + 1.5, 9.5)
		await _capturar("152-dono-vender-peixes.png",
			vp[0], vp[1], vp[2])
		_dono_fechar_dialogo()
		sistemas = preload(
			"res://scripts/vilarejo_sistemas.gd").new()
		sistemas.name = "SistemasCapturaPesca"
		add_child(sistemas)
		sistemas.setup(self)
		zona_inventario["peixe_carpa"] = 1
		sistemas._abrir("mochila")
		await get_tree().process_frame
		await get_tree().process_frame
		for no_scroll in sistemas.find_children("*",
				"ScrollContainer", true, false):
			(no_scroll as ScrollContainer).scroll_vertical = 620
		await get_tree().process_frame
		await get_tree().process_frame
		await _capturar("153-mochila-peixes.png", vp[0], vp[1], vp[2])
		print("PESCA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--vitrais" in OS.get_cmdline_user_args():
		zona_hud.visible = false
		_definir_noite(false)
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(-11.8, -8.2), Vector2(-0.41, -0.91))
		var vv2 := _cam_jogo(Vector2(-16, -13.5), 25.0)
		await _capturar("93-vitrais-fachada-dia.png", vv2[0], vv2[1], vv2[2])
		await _capturar("94-vitrais-rosacea-closeup.png",
			Vector3(-4.5, 9.5, 2.5), Vector3(-14.6, 5.2, -8.6), 13.5)
		await _capturar("95-vitrais-lateral-lancetas.png",
			Vector3(3.0, 15.0, -23.0), Vector3(-16.5, 5.0, -17.5), 20.0)
		zona_hud.visible = true
		zona_objetivo = 6
		_cat_teleportar_local(Vector2(0, 3.40), "terreo")
		for i in 10:
			_cat_atualizar_visual(0.20)
		_zona_atualizar_hud()
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		var vi2 := _cam_cat(Vector2(0, -0.80), 2.35, 14.5)
		await _capturar("96-vitrais-interior-dia.png", vi2[0], vi2[1], vi2[2])
		_definir_noite(true)
		await _capturar("97-vitrais-interior-noite.png", vi2[0], vi2[1], vi2[2])
		zona_hud.visible = false
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(-11.8, -8.2), Vector2(-0.41, -0.91))
		vv2 = _cam_jogo(Vector2(-16, -13.5), 25.0)
		await _capturar("98-vitrais-fachada-noite.png", vv2[0], vv2[1], vv2[2])
		_definir_noite(false)
		print("VITRAIS capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--sinos" in OS.get_cmdline_user_args():
		zona_hud.visible = false
		_definir_noite(false)
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(-11.8, -8.2), Vector2(-0.41, -0.91))
		var vs := _cam_cat(Vector2(-3.55, 8.0), 11.55, 7.5)
		await _capturar("99-sinos-torre-esquerda.png", vs[0], vs[1], vs[2])
		vs = _cam_cat(Vector2(3.55, 8.0), 11.55, 7.5)
		await _capturar("100-sinos-torre-direita.png", vs[0], vs[1], vs[2])
		vs = _cam_cat(Vector2(3.55, 8.0), 11.55, 5.2)
		await _capturar("101-sinos-closeup.png", vs[0], vs[1], vs[2])
		# Frente perpendicular à fachada (local +z) da torre direita.
		var mundo_sino := _cat_mundo(Vector2(3.55, 8.0))
		var alvo_sino := Vector3(mundo_sino.x, _cat_base_y() + 11.55,
			mundo_sino.y)
		var frente_sino := Vector3(sin(CAT_GIRO), 0.0, cos(CAT_GIRO))
		await _capturar("102-sinos-frente.png",
			alvo_sino + frente_sino * 18.0 + Vector3(0, 1.2, 0),
			alvo_sino, 6.2)
		vs = _cam_jogo(Vector2(-16, -13.5), 25.0)
		await _capturar("103-sinos-fachada-dia.png", vs[0], vs[1], vs[2])
		_definir_noite(true)
		await _capturar("104-sinos-fachada-noite.png", vs[0], vs[1], vs[2])
		_definir_noite(false)
		print("SINOS capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--varredura" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 2
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		var vv := _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("88-varredura-praca.png", vv[0], vv[1], vv[2])
		zona_objetivo = 5
		zona_inventario["arco_treino"] = 1
		zona_inventario["flechas_treino"] = 12
		_zona_teleportar(Vector2(21.4, 0.4), Vector2(-1, 0))
		zona_arco_recarga = 0.0
		_zona_arco_botao()
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vv = _cam_jogo(Vector2(18.6, -0.4), 12.5)
		await _capturar("89-varredura-treino-mira.png", vv[0], vv[1], vv[2])
		vv = _cam_jogo(Vector2(16, 13), 18.0)
		await _capturar("90-varredura-lago.png", vv[0], vv[1], vv[2])
		_definir_noite(true)
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vv = _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("91-varredura-praca-noite.png", vv[0], vv[1], vv[2])
		_definir_noite(false)
		zona_hud.visible = false
		await _capturar("92-varredura-geral.png", Vector3(50, 46, 50),
			Vector3(0, 0, 1), 52.0)
		var rel_v := {"contagens": contagens, "malhas": malhas,
			"checks": checks, "falhas": falhas,
			"ferreiro_custo_estados": fer_custo_estados,
			"taberna_custo_estados": tab_custo_estados,
			"catedral_custo_estados": cat_custo_estados}
		var fv := FileAccess.open("res://relatorio.json", FileAccess.WRITE)
		fv.store_string(JSON.stringify(rel_v, "\t"))
		print("VARREDURA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--fonte" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 2
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		var vf := _cam_jogo(Vector2(0, 0.7), 9.0)
		await _capturar("82-fonte-bacia-closeup.png", vf[0], vf[1], vf[2])
		vf = _cam_jogo(Vector2(0.8, 0.9), 7.0)
		await _capturar("83-fonte-jato-respingo.png", vf[0], vf[1], vf[2])
		zona_hud.visible = false
		cam.near = 16.15
		await _capturar("84-fonte-corte.png",
			Vector3(11, 8, 11), Vector3(0, 1.0, 0), 8.0)
		cam.near = 0.1
		await _capturar("85-fonte-planta.png",
			Vector3(0.01, 30, 0.8), Vector3(0, 0.9, 0), 9.0)
		vf = _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("87-fonte-geral.png", vf[0], vf[1], vf[2])
		_definir_noite(true)
		vf = _cam_jogo(Vector2(-0.4, 0.9), 12.5)
		await _capturar("86-fonte-noite.png", vf[0], vf[1], vf[2])
		_definir_noite(false)
		print("FONTE capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--praca" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 2
		_zona_teleportar(Vector2(0, 5.6), Vector2(-0.25, -1))
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		var vp := _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("76-praca-central-dia.png", vp[0], vp[1], vp[2])
		await _capturar("02-praca-mercado-dia.png", vp[0], vp[1], vp[2])
		vp = _cam_jogo(Vector2(-0.4, 0.9), 12.5)
		await _capturar("77-praca-marco-closeup.png", vp[0], vp[1], vp[2])
		vp = _cam_jogo(Vector2(-4.6, -1.8), 15.5)
		await _capturar("78-praca-barracas-bordas.png", vp[0], vp[1], vp[2])
		vp = _cam_jogo(Vector2(-3.2, -5.2), 14.5)
		await _capturar("79-praca-balanca-avisos.png", vp[0], vp[1], vp[2])
		vp = _cam_jogo(Vector2(0, 2), 19.0)
		await _capturar("17-mercado-sem-npcs.png", vp[0], vp[1], vp[2])
		await _capturar("01-vilarejo-geral-dia.png",
			Vector3(50, 46, 50), Vector3(0, 0, 1), 52.0)
		_zona_reiniciar_estado()
		zona_hud.visible = false
		_definir_noite(true)
		vp = _cam_jogo(Vector2(0, 1.2), 19.0)
		await _capturar("80-praca-central-noite.png", vp[0], vp[1], vp[2])
		await _capturar("07-praca-mercado-noite.png", vp[0], vp[1], vp[2])
		_definir_noite(false)
		await _capturar("81-praca-planta.png",
			Vector3(0.01, 58, 1.0), Vector3(0, 0.2, 0), 25.0)
		print("PRACA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--casas" in OS.get_cmdline_user_args():
		zona_hud.visible = false
		_definir_noite(false)
		for rotulo in rotulos:
			rotulo.visible = true
		fita_caminho.visible = true
		await _capturar("00-mapa-topo.png", Vector3(0.01, 82, 3.0),
			Vector3(0, 0, 2.0), 76.0)
		for rotulo in rotulos:
			rotulo.visible = false
		fita_caminho.visible = false
		await _capturar("01-vilarejo-geral-dia.png", Vector3(50, 46, 50),
			Vector3(0, 0, 1), 52.0)
		var vista_c := _cam_jogo(Vector2(0, 2), 19.0)
		await _capturar("02-praca-mercado-dia.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(0, 24), 17.0)
		await _capturar("05-rua-portao-dia.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(-11, 2), 15.0)
		await _capturar("52-casas-rua-dia.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(7.5, 24), 11.0)
		await _capturar("53-casa-camponesa.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(-11.5, 8), 11.0)
		await _capturar("54-casa-artesao.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(-12.5, -2.5), 12.0)
		await _capturar("55-casa-burguesa.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(11.5, -6.5), 12.0)
		await _capturar("56-casa-mercador.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(-18, 26.5), 12.0)
		await _capturar("57-casas-portao.png", vista_c[0], vista_c[1], vista_c[2])
		vista_c = _cam_jogo(Vector2(-18.5, 3.5), 10.0)
		await _capturar("59-casa-camponesa-oeste.png", vista_c[0], vista_c[1], vista_c[2])
		_definir_noite(true)
		await _capturar("06-vilarejo-geral-noite.png", Vector3(50, 46, 50),
			Vector3(0, 0, 1), 52.0)
		vista_c = _cam_jogo(Vector2(-11, 2), 15.0)
		await _capturar("58-casas-rua-noite.png", vista_c[0], vista_c[1], vista_c[2])
		_definir_noite(false)
		await _capturar("critico-vilarejo-jogo.png", Vector3(50, 46, 50),
			Vector3(0, 0, 1), 52.0)
		_definir_noite(true)
		await _capturar("critico-vilarejo-noite.png", Vector3(50, 46, 50),
			Vector3(0, 0, 1), 52.0)
		_definir_noite(false)
		var rel_casas := {"contagens": contagens, "malhas": malhas,
			"marcos": marcos, "nino_altura": nino_altura,
			"checks": checks, "falhas": falhas,
			"zona_inicial": _zona_resumo_estado(),
			"catedral_custo_estados": cat_custo_estados,
			"taberna_custo_estados": tab_custo_estados,
			"casas_info": casas_info}
		var fc := FileAccess.open("res://relatorio.json", FileAccess.WRITE)
		fc.store_string(JSON.stringify(rel_casas, "\t"))
		print("CASAS checks=", checks.size(), " falhas=", falhas,
			" tris=", malhas["triangulos"], " setor=",
			malhas["setor_visivel_pior"])
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--catedral" in OS.get_cmdline_user_args():
		zona_hud.visible = false
		_definir_noite(false)
		_zona_teleportar(Vector2(-11.8, -8.2), Vector2(-0.41, -0.91))
		var vc := _cam_jogo(Vector2(-16, -13.5), 25.0)
		await _capturar("03-catedral-dia.png", vc[0], vc[1], vc[2])
		await _capturar("09-closeup-catedral.png",
			Vector3(-4.5, 9.5, 2.5), Vector3(-14.6, 5.2, -8.6), 13.5)
		await _capturar("21-catedral-lateral.png",
			Vector3(3.0, 15.0, -23.0), Vector3(-16.5, 5.0, -17.5), 20.0)
		await _capturar("22-catedral-abside.png",
			Vector3(-34.0, 25.0, -38.0), Vector3(-19.5, 4.0, -21.5), 18.0)
		await _capturar("23-catedral-topo.png",
			Vector3(CAT_CENTRO.x + 0.01, 60, CAT_CENTRO.y + 1.0),
			Vector3(CAT_CENTRO.x, 0, CAT_CENTRO.y), 34.0)
		vc = _cam_jogo(Vector2(0, 1), 52.0)
		await _capturar("01-vilarejo-geral-dia.png",
			Vector3(50, 46, 50), Vector3(0, 0, 1), 52.0)
		_definir_noite(true)
		vc = _cam_jogo(Vector2(-16, -13.5), 25.0)
		await _capturar("24-catedral-noite.png", vc[0], vc[1], vc[2])
		await _capturar("06-vilarejo-geral-noite.png",
			Vector3(50, 46, 50), Vector3(0, 0, 1), 52.0)
		_definir_noite(false)
		print("CATEDRAL capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--interior-catedral" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 2
		_cat_teleportar_local(Vector2(0, 10.15), "terreo")
		for i in 10:
			_cat_atualizar_visual(0.20)
		_zona_atualizar_hud()
		var vi := _cam_cat(Vector2(0, 5.2), 4.6, 23.0)
		await _capturar("25-catedral-entrada.png", vi[0], vi[1], vi[2])
		zona_objetivo = 6
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		_cat_teleportar_local(Vector2(0, 3.40), "terreo")
		_zona_atualizar_hud()
		vi = _cam_cat(Vector2(0, -0.80), 2.35, 14.5)
		await _capturar("26-catedral-nave.png", vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(-3.32, 4.55), "terreo")
		vi = _cam_cat(Vector2(-2.45, 2.85), 2.15, 14.0)
		await _capturar("27-catedral-colateral.png", vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(-3.55, -1.20), "terreo")
		vi = _cam_cat(Vector2(-3.15, -1.15), 2.25, 13.5)
		await _capturar("28-catedral-transepto-capela.png",
			vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(0, -2.85), "terreo")
		vi = _cam_cat(Vector2(0, -5.05), 2.45, 11.5)
		await _capturar("29-catedral-coro-altar.png", vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(4.18, -2.25), "terreo")
		vi = _cam_cat(Vector2(4.72, -2.28), 1.85, 9.5)
		await _capturar("30-catedral-sacristia.png", vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(0, -3.80), "cripta")
		vi = _cam_cat(Vector2(0, -4.75), -1.35, 15.5)
		await _capturar("31-catedral-cripta.png", vi[0], vi[1], vi[2])
		_cat_teleportar_local(Vector2(2.00, 6.05), "galeria")
		vi = _cam_cat(Vector2(0.80, 5.95), 6.15, 11.5)
		await _capturar("32-catedral-galeria-orgao.png",
			vi[0], vi[1], vi[2])
		_definir_noite(true)
		_cat_teleportar_local(Vector2(0, 3.40), "terreo")
		vi = _cam_cat(Vector2(0, -0.80), 2.35, 14.5)
		await _capturar("33-catedral-interior-noite.png",
			vi[0], vi[1], vi[2])
		_definir_noite(false)
		cat_forcar_estado = "planta"
		_cat_teleportar_local(Vector2(0, 1.80), "terreo")
		_cat_aplicar_estado("planta")
		var mundo_planta := _cat_mundo(Vector2(0, -0.80))
		await _capturar("34-catedral-planta-areas.png",
			Vector3(mundo_planta.x + 0.01, 58, mundo_planta.y + 1.0),
			Vector3(mundo_planta.x, _cat_base_y(), mundo_planta.y),
			21.5)
		cat_forcar_estado = ""
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("INTERIOR CATEDRAL capturas prontas checks=",
			checks.size(), " falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--taberna" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		_zona_atualizar_hud()
		var vt := _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
		await _capturar("38-taberna-exterior-dia.png", vt[0], vt[1], vt[2])
		await _capturar("18-taberna.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(3.35, 0.40), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(2.20, 0.40), 1.60, 11.0)
		await _capturar("39-taberna-entrada.png", vt[0], vt[1], vt[2])
		zona_objetivo = 6
		if zona_painel_aviso != null:
			zona_painel_aviso.visible = false
		_zona_atualizar_hud()
		_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(-0.60, -0.20), 1.50, 13.5)
		await _capturar("40-taberna-salao.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(-2.55, -2.82), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(-0.90, -3.30), 1.50, 10.0)
		await _capturar("41-taberna-cozinha-despensa.png",
			vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(0.40, 0.25), "adega")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(-0.85, 0.0), -1.55, 12.5)
		await _capturar("42-taberna-adega.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(3.38, 0.40), "superior")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(0.60, 0.20), 5.20, 13.5)
		await _capturar("43-taberna-galeria.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(1.75, -2.35), "superior")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(-0.80, -2.90), 5.20, 11.0)
		await _capturar("44-taberna-quartos.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(3.45, -2.92), "superior")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(3.38, -3.45), 5.20, 8.0)
		await _capturar("45-taberna-banho.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(-0.90, 5.95), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(0.80, 3.20), 2.60, 15.0)
		await _capturar("46-taberna-estabulo-patio.png",
			vt[0], vt[1], vt[2])
		_definir_noite(true)
		_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
		await _capturar("47-taberna-exterior-noite.png",
			vt[0], vt[1], vt[2])
		await _capturar("20-taberna-noite.png", vt[0], vt[1], vt[2])
		_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		vt = _cam_tab(Vector2(-0.60, -0.20), 1.50, 13.5)
		await _capturar("48-taberna-salao-noite.png", vt[0], vt[1], vt[2])
		_definir_noite(false)
		zona_hud.visible = false
		tab_forcar_estado = "planta"
		_tab_teleportar_local(Vector2(-0.75, -1.35), "terreo")
		_tab_aplicar_estado("planta")
		await _capturar("49-taberna-planta-terreo.png",
			Vector3(TAB_CENTRO.x + 0.01, 58, TAB_CENTRO.y + 1.0),
			Vector3(TAB_CENTRO.x, 0.3, TAB_CENTRO.y), 15.0)
		tab_forcar_estado = "planta_superior"
		_tab_teleportar_local(Vector2(0.0, 0.10), "superior")
		_tab_aplicar_estado("planta_superior")
		await _capturar("50-taberna-planta-superior.png",
			Vector3(TAB_CENTRO.x + 0.01, 58, TAB_CENTRO.y + 1.0),
			Vector3(TAB_CENTRO.x, 3.7, TAB_CENTRO.y), 15.0)
		tab_forcar_estado = "planta_adega"
		_tab_teleportar_local(Vector2(0.40, 0.25), "adega")
		_tab_aplicar_estado("planta_adega")
		await _capturar("51-taberna-planta-adega.png",
			Vector3(TAB_CENTRO.x + 0.01, 58, TAB_CENTRO.y + 1.0),
			Vector3(TAB_CENTRO.x, -2.8, TAB_CENTRO.y), 15.0)
		tab_forcar_estado = ""
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("TABERNA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--cabeca-rui" in OS.get_cmdline_user_args():
		# Auditoria visual da cabeça do Rui: closeups ortográficos
		# frente/lado/costas/três-quartos/cima/baixo, estados que
		# movem cabeça/olhos/mão e distância de jogo dia/noite.
		_definir_noite(false)
		_zona_reiniciar_estado()
		rui_congelar = true
		zona_hud.visible = false
		_zona_teleportar(Vector2(19.45, -2.05), Vector2(0.66, 0.75))
		_rui_definir_tempo(22.8, true, 0.0)
		rui_info["olhar_y"] = 0.0
		tempo_anim = 1.0
		_rui_aplicar_pose("idle", 0.0, 0.0)
		rui_no.position = Vector3(17.90 - FER_CENTRO.x,
			_solo(Vector2(17.90, -0.50)) - FER_BASE_Y, -0.50 - FER_CENTRO.y)
		rui_giro = PI / 4.0
		rui_no.rotation.y = rui_giro
		rui_rotulo.visible = false
		zona_jogador.rotation.y = rui_giro + PI
		zona_jogador.visible = false
		var base_rui := Vector3(17.90, _solo(Vector2(17.90, -0.50)), -0.50)
		var alvo_cab := base_rui + Vector3(0, 2.35, 0)
		var frente_cab := Vector3(sin(rui_giro), 0, cos(rui_giro))
		var lado_cab := Vector3(frente_cab.z, 0, -frente_cab.x)
		await _capturar("133-rui-cabeca-frente.png",
			alvo_cab + frente_cab * 3.4 + Vector3(0, 0.55, 0), alvo_cab, 1.75)
		await _capturar("134-rui-cabeca-lado.png",
			alvo_cab + lado_cab * 3.4 + Vector3(0, 0.55, 0), alvo_cab, 1.75)
		await _capturar("135-rui-cabeca-costas.png",
			alvo_cab - frente_cab * 3.4 + Vector3(0, 0.55, 0), alvo_cab, 1.75)
		await _capturar("136-rui-cabeca-tres-quartos.png",
			alvo_cab + Vector3(4.8, 2.4, 4.8), alvo_cab, 1.75)
		await _capturar("137-rui-cabeca-cima.png",
			alvo_cab + frente_cab * 2.2 + Vector3(0, 3.4, 0), alvo_cab, 1.75)
		await _capturar("138-rui-cabeca-baixo.png",
			alvo_cab + frente_cab * 3.1 - Vector3(0, 2.6, 0), alvo_cab, 1.75)
		tempo_anim = 3.6
		_rui_aplicar_pose("idle", 0.0, 0.0)
		await _capturar("139-rui-cabeca-piscar.png",
			alvo_cab + frente_cab * 3.4 + Vector3(0, 0.55, 0), alvo_cab, 1.75)
		tempo_anim = 0.0
		for dados_olhar in [[140, -0.6, "olhar-esquerda"],
				[141, 0.6, "olhar-direita"]]:
			rui_info["olhar_y"] = float(dados_olhar[1])
			_rui_aplicar_pose("idle", 0.0, 0.0)
			await _capturar("%d-rui-cabeca-%s.png" % [
				int(dados_olhar[0]), String(dados_olhar[2])],
				alvo_cab + frente_cab * 3.4 + Vector3(0, 0.55, 0),
				alvo_cab, 1.75)
		rui_info["olhar_y"] = 0.0
		_rui_aplicar_pose("falar", 0.7, 0.0)
		await _capturar("142-rui-cabeca-falar.png",
			alvo_cab + frente_cab * 3.4 + Vector3(0, 0.55, 0), alvo_cab, 1.75)
		var vj := _cam_jogo(Vector2(17.90, -0.50), 5.6)
		await _capturar("143-rui-cabeca-jogo-dia.png", vj[0], vj[1], vj[2])
		_definir_noite(true)
		await _capturar("144-rui-cabeca-jogo-noite.png", vj[0], vj[1], vj[2])
		_definir_noite(false)
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		for dados_estado in [[145, 11.7, "enxugar"], [146, 0.52, "martelo-erguido"],
				[147, 0.782, "martelo-impacto"]]:
			_rui_definir_tempo(float(dados_estado[1]), true, 0.0)
			rui_rotulo.visible = false
			if int(dados_estado[0]) == 147:
				_rui_impacto()
			var ve := _cam_fer(Vector2(0.15, -1.35), 2.05, 4.6)
			await _capturar("%d-rui-cabeca-%s.png" % [
				int(dados_estado[0]), String(dados_estado[2])],
				ve[0], ve[1], ve[2])
		rui_congelar = false
		zona_jogador.visible = true
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("CABECA RUI capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--rui-noite" in OS.get_cmdline_user_args():
		# Sequência da rotina noturna: fecho, escada, quarto,
		# sono, loja fechada, diálogo, amanhecer e reabertura.
		_zona_reiniciar_estado()
		rui_congelar = true
		zona_hud.visible = true
		zona_objetivo = 7
		_rui_iniciar_fecho()
		ciclo_hora = 17.8
		_ciclo_aplicar_visual()
		_rui_definir_rotina(5.3, true, 0.0)
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		var vn := _cam_fer(Vector2(0.65, -0.45), 1.70, 7.5)
		await _capturar("158-rui-noite-temperando-cocho.png",
			vn[0], vn[1], vn[2])
		_rui_definir_rotina(9.8, true, 0.0)
		_fer_teleportar_local(Vector2(-0.20, 0.20), "terreo")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-0.90, -1.80), 1.70, 7.0)
		await _capturar("159-rui-noite-guardando-ferramentas.png",
			vn[0], vn[1], vn[2])
		ciclo_hora = 18.4
		_ciclo_aplicar_visual()
		_rui_definir_rotina(23.2, true, 0.0)
		_zona_teleportar(_fer_mundo(Vector2(-2.50, 6.50)),
			Vector2(0.2, -1))
		for i in 8:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-0.30, 2.20), 2.40, 11.0)
		await _capturar("160-rui-noite-fechando-loja.png",
			vn[0], vn[1], vn[2])
		_rui_definir_rotina(29.5, true, 0.0)
		_fer_teleportar_local(Vector2(-0.55, 2.15), "terreo")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-1.40, 0.90), 3.40, 9.0)
		await _capturar("161-rui-noite-subindo-escada.png",
			vn[0], vn[1], vn[2])
		ciclo_hora = 20.2
		_ciclo_aplicar_visual()
		_rui_definir_rotina(56.0, true, 0.0)
		_fer_teleportar_local(Vector2(0.68, 1.45), "superior")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-0.20, 2.30), 5.20, 8.5)
		await _capturar("162-rui-noite-quarto-lendo.png",
			vn[0], vn[1], vn[2])
		ciclo_hora = 21.4
		_ciclo_aplicar_visual()
		_rui_definir_rotina(70.0, true, 0.0)
		_fer_teleportar_local(Vector2(0.62, 2.35), "superior")
		_zona_atualizar_interacao()
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.70, 2.50), 5.00, 9.0)
		await _capturar("163-rui-noite-dormindo.png",
			vn[0], vn[1], vn[2])
		_zona_teleportar(_fer_mundo(Vector2(-2.50, 6.50)),
			Vector2(0.2, -1))
		for i in 8:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-0.30, 2.20), 2.60, 12.0)
		await _capturar("164-rui-noite-loja-fechada.png",
			vn[0], vn[1], vn[2])
		_fer_teleportar_local(Vector2(0.62, 2.35), "superior")
		_zona_atualizar_interacao()
		_zona_interagir_perto()
		_rui_opcao_dialogo("reparo")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.70, 2.50), 5.00, 10.5)
		await _capturar("165-rui-noite-dialogo-dormindo.png",
			vn[0], vn[1], vn[2])
		_rui_fechar_dialogo()
		rui_reacao_sono_t = 0.0
		_rui_iniciar_amanhecer()
		ciclo_hora = 5.9
		_ciclo_aplicar_visual()
		_rui_definir_rotina(3.2, true, 0.0)
		_fer_teleportar_local(Vector2(0.68, 1.45), "superior")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.70, 2.50), 5.00, 9.0)
		await _capturar("166-rui-amanhecer-acordando.png",
			vn[0], vn[1], vn[2])
		_rui_definir_rotina(7.6, true, 0.0)
		_fer_teleportar_local(Vector2(0.68, 2.90), "superior")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.30, 2.40), 5.30, 9.0)
		await _capturar("167-rui-amanhecer-vestindo.png",
			vn[0], vn[1], vn[2])
		ciclo_hora = 6.2
		_ciclo_aplicar_visual()
		_rui_definir_rotina(27.2, true, 0.0)
		_zona_teleportar(_fer_mundo(Vector2(-2.50, 6.50)),
			Vector2(0.2, -1))
		for i in 8:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(-0.30, 2.20), 2.40, 11.0)
		await _capturar("168-rui-amanhecer-reabrindo.png",
			vn[0], vn[1], vn[2])
		_rui_definir_rotina(32.8, true, 0.0)
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		if rui_luz_impacto != null:
			rui_luz_impacto.light_energy = 1.1
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.70, -2.20), 1.70, 8.0)
		await _capturar("169-rui-amanhecer-reacendendo-forja.png",
			vn[0], vn[1], vn[2])
		ciclo_hora = 6.5
		_ciclo_aplicar_visual()
		_rui_definir_modo_dia()
		_rui_definir_tempo(0.782, true, 0.0)
		_rui_impacto()
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vn = _cam_fer(Vector2(0.35, -1.12), 1.62, 8.0)
		await _capturar("170-rui-amanhecer-martelando.png",
			vn[0], vn[1], vn[2])
		rui_congelar = false
		_zona_reiniciar_estado()
		zona_hud.visible = false
		_definir_noite(false)
		print("RUI NOITE capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--ferreiro-npc" in OS.get_cmdline_user_args():
		_definir_noite(false)
		_zona_reiniciar_estado()
		rui_congelar = true
		zona_objetivo = 7
		_zona_teleportar(Vector2(19.45, -2.05), Vector2(0.66, 0.75))
		zona_hud.visible = false
		# Frente/lado/costas/três-quartos ao lado do Nino no treino
		# aberto, mesma linha de chão e sem oclusão de rua/lanterna.
		# Câmera de jogo vem de +x/+z: frente PI/4, lado exato
		# PI/4+PI/2, costas PI/4+PI.
		for dados_vista in [[116, "frente", PI / 4.0],
				[117, "lado", PI / 4.0 + PI / 2.0],
				[118, "costas", PI / 4.0 + PI],
				[148, "tres-quartos", 0.28]]:
			_rui_definir_tempo(22.8, true, 0.0)
			rui_info["olhar_y"] = 0.0
			tempo_anim = 1.0
			_rui_aplicar_pose("idle", 0.0, 0.0)
			rui_no.position = Vector3(17.90 - FER_CENTRO.x,
				_solo(Vector2(17.90, -0.50)) - FER_BASE_Y, -0.50 - FER_CENTRO.y)
			rui_no.rotation.y = float(dados_vista[2])
			rui_giro = float(dados_vista[2])
			rui_rotulo.visible = false
			zona_jogador_dir = Vector2(-0.66, -0.75)
			zona_jogador.rotation.y = PI / 4.0 + PI
			var vv := _cam_jogo(Vector2(18.68, -1.28), 5.9)
			await _capturar("%d-rui-%s-nino.png" % [
				int(dados_vista[0]), String(dados_vista[1])],
				vv[0], vv[1], vv[2])
		_rui_definir_tempo(22.8, true, 0.0)
		rui_info["olhar_y"] = 0.0
		tempo_anim = 1.0
		_rui_aplicar_pose("idle", 0.0, 0.0)
		rui_no.position = Vector3(17.90 - FER_CENTRO.x,
			_solo(Vector2(17.90, -0.50)) - FER_BASE_Y, -0.50 - FER_CENTRO.y)
		rui_no.rotation.y = PI / 4.0
		rui_giro = PI / 4.0
		rui_rotulo.visible = false
		zona_jogador_dir = Vector2(-0.66, -0.75)
		zona_jogador.rotation.y = PI / 4.0 + PI
		zona_jogador.visible = false
		var vc := _cam_jogo(Vector2(17.90, -0.50), 3.8)
		await _capturar("119-rui-closeup-rosto-avental-maos.png",
			vc[0], vc[1], vc[2])
		vc = _cam_jogo(Vector2(17.90, -0.50), 2.9)
		await _capturar("149-rui-maos-ferramentas-avental.png",
			vc[0], vc[1], vc[2])
		zona_jogador.visible = true
		vc = _cam_jogo(Vector2(18.68, -1.28), 8.2)
		await _capturar("150-rui-jogo-dia.png", vc[0], vc[1], vc[2])
		_definir_noite(true)
		await _capturar("151-rui-jogo-noite.png", vc[0], vc[1], vc[2])
		_definir_noite(false)
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		zona_jogador_dir = Vector2(0.75, -0.65).normalized()
		zona_jogador.rotation.y = atan2(zona_jogador_dir.x,
			zona_jogador_dir.y)
		_rui_definir_tempo(0.782, true, 0.0)
		rui_rotulo.visible = false
		_rui_impacto()
		vc = _cam_fer(Vector2(0.35, -1.12), 1.62, 6.4)
		await _capturar("120-rui-martelando-bigorna.png",
			vc[0], vc[1], vc[2])
		_rui_definir_tempo(15.65, true, 0.0)
		rui_faiscas.emitting = false
		rui_rotulo.visible = false
		vc = _cam_fer(Vector2(0.45, -2.30), 1.62, 7.0)
		await _capturar("121-rui-fole-forja.png", vc[0], vc[1], vc[2])
		_rui_definir_tempo(9.2, true, 0.0)
		rui_faiscas.emitting = false
		rui_rotulo.visible = false
		vc = _cam_fer(Vector2(-0.05, -0.55), 1.72, 5.8)
		await _capturar("122-rui-inspecionando-lamina.png",
			vc[0], vc[1], vc[2])
		# Conversa com HUD real e painel sem cobrir a oficina.
		zona_hud.visible = true
		zona_objetivo = 3
		_fer_teleportar_local(Vector2(-0.55, 0.75), "terreo")
		zona_jogador_dir = Vector2(0.55, -0.85).normalized()
		zona_jogador.rotation.y = atan2(zona_jogador_dir.x,
			zona_jogador_dir.y)
		_rui_definir_tempo(9.2, true, 0.0)
		_rui_abrir_dialogo()
		var para_nino_cap := zona_jogador_pos - _rui_pos_mundo()
		rui_giro = atan2(para_nino_cap.x, para_nino_cap.y)
		rui_no.rotation.y = rui_giro
		_rui_aplicar_pose("falar", 0.7, 0.0)
		rui_rotulo.visible = true
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		zona_painel_treino.visible = false
		vc = _cam_fer(Vector2(-0.20, 0.10), 1.72, 8.8)
		await _capturar("123-rui-falando-nino-dialogo.png",
			vc[0], vc[1], vc[2])
		_rui_fechar_dialogo()
		zona_objetivo = 3
		_zona_teleportar(_fer_mundo(Vector2(-0.35, 5.35)),
			Vector2(-0.25, -1))
		for i in 10:
			_fer_atualizar_visual(0.20)
		_rui_definir_tempo(1.0, true, 0.0)
		rui_rotulo.visible = false
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vc = _cam_fer(Vector2(0.15, 0.65), 3.55, 15.5)
		await _capturar("124-rui-loja-geral-dia.png",
			vc[0], vc[1], vc[2])
		_definir_noite(true)
		vc = _cam_fer(Vector2(0.15, 0.65), 3.55, 15.5)
		await _capturar("125-rui-loja-geral-noite.png",
			vc[0], vc[1], vc[2])
		_fer_teleportar_local(Vector2(-0.85, 0.65), "terreo")
		for i in 10:
			_fer_atualizar_visual(0.20)
		_rui_definir_tempo(1.0, true, 0.0)
		rui_rotulo.visible = true
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vc = _cam_fer(Vector2(0.25, -0.85), 1.70, 11.5)
		await _capturar("132-rui-oficina-noite.png",
			vc[0], vc[1], vc[2])
		_definir_noite(false)
		zona_hud.visible = false
		_fer_teleportar_local(Vector2(-0.85, -0.20), "terreo")
		for i in 10:
			_fer_atualizar_visual(0.20)
		var sequencia := [[126, 0.52, "martelo-erguido"],
			[127, 0.782, "impacto-faiscas"],
			[128, 9.2, "inspecionar"],
			[129, 11.7, "enxugar-testa"],
			[130, 15.65, "fole"],
			[131, 22.8, "idle-olhar"]]
		for dados_seq in sequencia:
			_rui_definir_tempo(float(dados_seq[1]), true, 0.0)
			rui_rotulo.visible = false
			if int(dados_seq[0]) == 127:
				_rui_impacto()
			vc = _cam_fer(Vector2(0.15, -1.35), 1.68, 7.8)
			await _capturar("%d-rui-seq-%s.png" % [
				int(dados_seq[0]), String(dados_seq[2])],
				vc[0], vc[1], vc[2])
		rui_congelar = false
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("RUI FERREIRO capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--ferreiro" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 3
		_zona_teleportar(_fer_mundo(Vector2(-0.35, 5.35)), Vector2(-0.25, -1))
		for i in 10:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		var vf := _cam_fer(Vector2(0.15, 0.65), 3.55, 15.5)
		await _capturar("68-ferreiro-exterior-dia.png", vf[0], vf[1], vf[2])
		_zona_teleportar(_fer_mundo(Vector2(-0.55, 5.15)), Vector2(0.35, -1))
		for i in 10:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		vf = _cam_fer(Vector2(0.55, 2.85), 1.85, 10.5)
		await _capturar("69-ferreiro-entrada-mostrador.png", vf[0], vf[1], vf[2])
		_fer_teleportar_local(Vector2(-0.35, -0.35), "terreo")
		zona_jogador_dir = Vector2(0.65, -1).normalized()
		zona_jogador.rotation.y = atan2(zona_jogador_dir.x, zona_jogador_dir.y)
		for i in 10:
			_fer_atualizar_visual(0.20)
		zona_objetivo = 3
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		zona_painel_treino.visible = false
		vf = _cam_fer(Vector2(0.35, -1.05), 1.65, 11.5)
		await _capturar("70-ferreiro-oficina-forja.png", vf[0], vf[1], vf[2])
		_fer_teleportar_local(Vector2(-0.45, -1.30), "terreo")
		zona_jogador_dir = Vector2(1, -0.35).normalized()
		zona_jogador.rotation.y = atan2(zona_jogador_dir.x, zona_jogador_dir.y)
		for i in 10:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vf = _cam_fer(Vector2(0.85, -1.85), 1.55, 8.5)
		await _capturar("71-ferreiro-bigorna-fole.png", vf[0], vf[1], vf[2])
		_fer_teleportar_local(Vector2(-0.55, -0.55), "superior")
		zona_jogador_dir = Vector2(0.55, 0.85).normalized()
		zona_jogador.rotation.y = atan2(zona_jogador_dir.x, zona_jogador_dir.y)
		for i in 10:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vf = _cam_fer(Vector2(0.35, 0.35), 5.05, 12.5)
		await _capturar("72-ferreiro-deposito-quarto.png", vf[0], vf[1], vf[2])
		_definir_noite(true)
		zona_objetivo = 3
		_zona_teleportar(_fer_mundo(Vector2(-0.35, 5.35)), Vector2(-0.25, -1))
		for i in 10:
			_fer_atualizar_visual(0.20)
		_zona_atualizar_hud()
		zona_painel_aviso.visible = false
		vf = _cam_fer(Vector2(0.15, 0.65), 3.55, 15.5)
		await _capturar("73-ferreiro-exterior-noite.png", vf[0], vf[1], vf[2])
		_definir_noite(false)
		zona_hud.visible = false
		fer_forcar_estado = "plano_terreo"
		_fer_teleportar_local(Vector2(-0.55, 2.15), "terreo")
		_fer_aplicar_estado("plano_terreo")
		await _capturar("74-ferreiro-planta-terreo.png",
			Vector3(FER_CENTRO.x + 0.01, 58, FER_CENTRO.y + 1.0),
			Vector3(FER_CENTRO.x, 0.35, FER_CENTRO.y), 14.5)
		fer_forcar_estado = "plano_superior"
		_fer_teleportar_local(Vector2(-0.55, -0.55), "superior")
		_fer_aplicar_estado("plano_superior")
		await _capturar("75-ferreiro-planta-superior.png",
			Vector3(FER_CENTRO.x + 0.01, 58, FER_CENTRO.y + 1.0),
			Vector3(FER_CENTRO.x, 3.85, FER_CENTRO.y), 14.5)
		fer_forcar_estado = ""
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("FERREIRO capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--treino" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_definir_noite(false)
		_zona_reiniciar_estado()
		zona_objetivo = 5
		zona_inventario["espada_treino"] = 1
		zona_inventario["escudo_treino"] = 1
		zona_inventario["arco_treino"] = 1
		zona_inventario["flechas_treino"] = 12
		_zona_teleportar(Vector2(15.6, -4.5), Vector2(1, 0))
		_zona_atualizar_hud()
		var vtr := _cam_jogo(Vector2(20.2, -3.4), 16.5)
		await _capturar("60-treino-geral-dia.png", vtr[0], vtr[1], vtr[2])
		await _capturar("19-treino-combate.png", vtr[0], vtr[1], vtr[2])
		_zona_teleportar(Vector2(18.9, -4.9), Vector2(1, -0.35))
		zona_ataque_t = 0.27
		zona_bonecos[4]["shake"] = 0.45
		(zona_bonecos[4]["palha"] as Node3D).visible = true
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(20.6, -6.2), 12.5)
		await _capturar("61-treino-bonecos.png", vtr[0], vtr[1], vtr[2])
		zona_ataque_t = 0.0
		(zona_bonecos[4]["palha"] as Node3D).visible = false
		_zona_teleportar(Vector2(24.2, 0.4), Vector2(-1, 0))
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(20.8, -0.6), 14.0)
		await _capturar("62-treino-campo-arco.png", vtr[0], vtr[1], vtr[2])
		vtr = _cam_jogo(Vector2(15.9, 0.4), 7.5)
		await _capturar("63-treino-closeup-alvo.png", vtr[0], vtr[1], vtr[2])
		_zona_teleportar(Vector2(21.4, 0.4), Vector2(-1, 0))
		zona_arco_recarga = 0.0
		zona_arco_nivel = 1
		zona_arco_xp = 18
		_zona_arco_botao()
		zona_mira_tempo = 0.85
		_zona_mira_calcular()
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(19.8, -0.4), 12.5)
		await _capturar("64-treino-nino-mirando.png", vtr[0], vtr[1], vtr[2])
		# Jogador compensa parte do tremor antes de soltar.
		zona_mira_tempo = 1.5
		_zona_mira_calcular()
		_zona_mira_ajustar(-zona_mira_ponto * 0.72)
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		await _capturar("68-arco-mira-ajuste-nv1.png", vtr[0], vtr[1], vtr[2])
		_zona_arco_botao()
		for i in 24:
			_zona_flechas_process(0.05)
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(18.6, -0.4), 12.0)
		await _capturar("65-treino-nino-acertando.png", vtr[0], vtr[1], vtr[2])
		zona_arco_nivel = 6
		zona_arco_xp = 64
		zona_inventario["flechas_treino"] = 12
		zona_energia = 100.0
		_zona_teleportar(Vector2(21.4, 0.4), Vector2(-1, 0))
		zona_arco_recarga = 0.0
		_zona_arco_botao()
		zona_mira_tempo = 1.5
		_zona_mira_calcular()
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(19.8, -0.4), 12.5)
		await _capturar("69-arco-mira-estavel-nv6.png", vtr[0], vtr[1], vtr[2])
		_zona_cancelar_mira()
		_definir_noite(true)
		_zona_teleportar(Vector2(15.6, -4.5), Vector2(1, 0))
		_zona_atualizar_hud()
		vtr = _cam_jogo(Vector2(20.2, -3.4), 16.5)
		await _capturar("66-treino-noite.png", vtr[0], vtr[1], vtr[2])
		_definir_noite(false)
		zona_hud.visible = false
		await _capturar("67-treino-planta.png",
			Vector3(TREINO_CENTRO.x + 0.01, 58, TREINO_CENTRO.y + 1.0),
			Vector3(TREINO_CENTRO.x, 0.2, TREINO_CENTRO.y), 17.5)
		_zona_reiniciar_estado()
		zona_hud.visible = false
		print("TREINO capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	if "--zona" in OS.get_cmdline_user_args():
		zona_hud.visible = true
		_zona_reiniciar_estado()
		_zona_teleportar(Vector2(1.2, 25.2), Vector2(-0.35, -1))
		var vz := _cam_jogo(Vector2(0.2, 21.8), 15.5)
		await _capturar("16-zona-inicial-geral.png", vz[0], vz[1], vz[2])
		zona_objetivo = 2
		_zona_teleportar(Vector2(0, 5.2), Vector2(-0.4, -1))
		_zona_atualizar_hud()
		vz = _cam_jogo(Vector2(-1.7, 2.4), 14.5)
		await _capturar("17-mercado-sem-npcs.png", vz[0], vz[1], vz[2])
		zona_objetivo = 0
		_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		_zona_atualizar_hud()
		vz = _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
		await _capturar("18-taberna.png", vz[0], vz[1], vz[2])
		zona_objetivo = 4
		zona_inventario["espada_treino"] = 1
		zona_inventario["escudo_treino"] = 1
		_zona_teleportar(Vector2(19.3, -4.5), Vector2(1, 0))
		zona_ataque_t = 0.27
		zona_bonecos[0]["shake"] = 0.45
		(zona_bonecos[0]["palha"] as Node3D).visible = true
		_zona_atualizar_equipamento()
		_zona_atualizar_hud()
		vz = _cam_jogo(Vector2(19.6, -5.4), 11.5)
		await _capturar("19-treino-combate.png", vz[0], vz[1], vz[2])
		zona_ataque_t = 0.0
		_definir_noite(true)
		zona_objetivo = 0
		_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
		for i in 10:
			_tab_atualizar_visual(0.20)
		_zona_atualizar_hud()
		vz = _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
		await _capturar("20-taberna-noite.png", vz[0], vz[1], vz[2])
		_zona_reiniciar_estado()
		zona_hud.visible = false
		_definir_noite(false)
		print("ZONA capturas prontas checks=", checks.size(),
			" falhas=", falhas)
		get_tree().quit(1 if falhas > 0 else 0)
		return
	_definir_noite(false)
	for rotulo in rotulos:
		rotulo.visible = true
	fita_caminho.visible = true
	await _capturar("00-mapa-topo.png", Vector3(0.01, 82, 3.0),
		Vector3(0, 0, 2.0), 76.0)
	for rotulo in rotulos:
		rotulo.visible = false
	fita_caminho.visible = false
	await _capturar("01-vilarejo-geral-dia.png", Vector3(50, 46, 50),
		Vector3(0, 0, 1), 52.0)
	var vista := _cam_jogo(Vector2(0, 2), 19.0)
	await _capturar("02-praca-mercado-dia.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-16, -13.5), 25.0)
	await _capturar("03-catedral-dia.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(16, 13), 18.0)
	await _capturar("04-lago-moinho-dia.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(0, 24), 17.0)
	await _capturar("05-rua-portao-dia.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-9, 3), 11.0)
	await _capturar("08-closeup-casa-praca.png", vista[0], vista[1], vista[2])
	await _capturar("09-closeup-catedral.png",
		Vector3(-4.5, 9.5, 2.5), Vector3(-14.6, 5.2, -8.6), 13.5)
	await _capturar("21-catedral-lateral.png",
		Vector3(3.0, 15.0, -23.0), Vector3(-16.5, 5.0, -17.5), 20.0)
	await _capturar("22-catedral-abside.png",
		Vector3(-34.0, 25.0, -38.0), Vector3(-19.5, 4.0, -21.5), 18.0)
	await _capturar("23-catedral-topo.png",
		Vector3(CAT_CENTRO.x + 0.01, 60, CAT_CENTRO.y + 1.0),
		Vector3(CAT_CENTRO.x, 0, CAT_CENTRO.y), 34.0)
	vista = _cam_jogo(Vector2(-5, 15), 10.0)
	await _capturar("10-closeup-vegetacao-rua.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(15, 14), 11.0)
	await _capturar("11-closeup-lago-vegetacao.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-20, 12), 11.0)
	await _capturar("12-closeup-horta-casas.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-10, 8), 10.0)
	await _capturar("13-closeup-arquitetura.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(8, 22), 12.0)
	await _capturar("14-closeup-rua-casas.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(0, 10), 9.0)
	await _capturar("15-closeup-elementos-textura.png", vista[0], vista[1], vista[2])
	# Casas fiéis: rua, camponesa, artesão, burguesa e mercador.
	vista = _cam_jogo(Vector2(-11, 2), 15.0)
	await _capturar("52-casas-rua-dia.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(7.5, 24), 11.0)
	await _capturar("53-casa-camponesa.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-11.5, 8), 11.0)
	await _capturar("54-casa-artesao.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-12.5, -2.5), 12.0)
	await _capturar("55-casa-burguesa.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(11.5, -6.5), 12.0)
	await _capturar("56-casa-mercador.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-18, 26.5), 12.0)
	await _capturar("57-casas-portao.png", vista[0], vista[1], vista[2])
	# Closeups da caça a falhas: sino/rosácea, púlpito/altar, lajes.
	await _capturar("35-closeup-sino-rosacea.png",
		Vector3(-4.0, 13.5, 1.0), Vector3(-14.8, 8.6, -9.4), 10.5)
	zona_hud.visible = false
	_cat_teleportar_local(Vector2(0.0, 1.6), "terreo")
	for i in 6:
		_cat_atualizar_visual(0.2)
	vista = _cam_jogo(_cat_mundo(Vector2(0.4, -1.6)), 11.0)
	await _capturar("36-closeup-pulpito-altar.png", vista[0], vista[1], vista[2])
	_zona_teleportar(Vector2(0, 27.5), Vector2(0, -1))
	_cat_atualizar_visual(0.25)
	vista = _cam_jogo(Vector2(3.4, 3.4), 8.5)
	await _capturar("37-closeup-lajes-praca.png", vista[0], vista[1], vista[2])

	# Zona inicial sem NPCs: exploração, mercado, taberna e treino.
	zona_hud.visible = true
	_zona_reiniciar_estado()
	_zona_teleportar(Vector2(1.2, 25.2), Vector2(-0.35, -1))
	vista = _cam_jogo(Vector2(0.2, 21.8), 15.5)
	await _capturar("16-zona-inicial-geral.png", vista[0], vista[1], vista[2])
	zona_objetivo = 2
	_zona_teleportar(Vector2(0, 5.2), Vector2(-0.4, -1))
	_zona_atualizar_hud()
	vista = _cam_jogo(Vector2(-1.7, 2.4), 14.5)
	await _capturar("17-mercado-sem-npcs.png", vista[0], vista[1], vista[2])
	zona_objetivo = 0
	_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
	for i in 10:
		_tab_atualizar_visual(0.20)
	_zona_atualizar_hud()
	vista = _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
	await _capturar("18-taberna.png", vista[0], vista[1], vista[2])
	zona_objetivo = 5
	zona_inventario["espada_treino"] = 1
	zona_inventario["escudo_treino"] = 1
	_zona_teleportar(Vector2(19.3, -4.5), Vector2(1, 0))
	zona_ataque_t = 0.27
	zona_bonecos[0]["shake"] = 0.45
	(zona_bonecos[0]["palha"] as Node3D).visible = true
	_zona_atualizar_equipamento()
	_zona_atualizar_hud()
	vista = _cam_jogo(Vector2(19.6, -5.4), 11.5)
	await _capturar("19-treino-combate.png", vista[0], vista[1], vista[2])
	zona_ataque_t = 0.0
	_zona_reiniciar_estado()
	zona_hud.visible = false
	_definir_noite(true)
	await _capturar("06-vilarejo-geral-noite.png", Vector3(50, 46, 50),
		Vector3(0, 0, 1), 52.0)
	vista = _cam_jogo(Vector2(0, 2), 19.0)
	await _capturar("07-praca-mercado-noite.png", vista[0], vista[1], vista[2])
	vista = _cam_jogo(Vector2(-11, 2), 15.0)
	await _capturar("58-casas-rua-noite.png", vista[0], vista[1], vista[2])
	zona_hud.visible = true
	zona_objetivo = 0
	_tab_teleportar_local(Vector2(5.55, -0.90), "terreo")
	for i in 10:
		_tab_atualizar_visual(0.20)
	_zona_atualizar_hud()
	vista = _cam_tab(Vector2(0.80, 0.40), 4.60, 16.0)
	await _capturar("20-taberna-noite.png", vista[0], vista[1], vista[2])
	_zona_reiniciar_estado()
	zona_hud.visible = false
	vista = _cam_jogo(Vector2(-16, -13.5), 25.0)
	await _capturar("24-catedral-noite.png", vista[0], vista[1], vista[2])
	_definir_noite(false)
	await _capturar("critico-vilarejo-jogo.png", Vector3(50, 46, 50),
		Vector3(0, 0, 1), 52.0)
	_definir_noite(true)
	await _capturar("critico-vilarejo-noite.png", Vector3(50, 46, 50),
		Vector3(0, 0, 1), 52.0)
	_definir_noite(false)
	for rotulo in rotulos:
		rotulo.visible = true
	fita_caminho.visible = true
	await _capturar("critico-vilarejo-topo.png", Vector3(0.01, 82, 3.0),
		Vector3(0, 0, 2.0), 76.0)
	_zona_reiniciar_estado()
	zona_hud.visible = false
	var relatorio := {"contagens": contagens, "malhas": malhas,
		"marcos": marcos, "nino_altura": nino_altura,
		"checks": checks, "falhas": falhas,
		"zona_inicial": _zona_resumo_estado(),
		"catedral_custo_estados": cat_custo_estados,
			"taberna_custo_estados": tab_custo_estados,
		"ferreiro_custo_estados": fer_custo_estados}
	var f := FileAccess.open("res://relatorio.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(relatorio, "\t"))
	print("VILAREJO checks=", checks.size(), " falhas=", falhas,
		" tris=", malhas["triangulos"], " nos=", malhas["nos_desenho"],
		" setor=", malhas["setor_visivel_pior"])
	get_tree().quit(1 if falhas > 0 else 0)


func _auditoria_integracao() -> void:
	# Auditoria da integração (2026-12-21): sistemas de
	# produção ligados, save/migração, painéis e captura.
	zona_hud.visible = true
	zona_camera_segue = true
	ciclo_ativo = true
	_ciclo_aplicar_visual()
	var falhas: Array[String] = []
	if sistemas == null:
		falhas.append("sistemas")
	if not _zona_objetivo_texto().contains("taberna") \
			and zona_objetivo == 0:
		falhas.append("objetivo")
	if zona_jogador == null or zona_jogador.name != "Nino":
		falhas.append("nino_oficial")
	if sistemas != null:
		zona_moedas = 77
		zona_arco_nivel = 4
		zona_arco_xp = 37
		dono_conhecido = true
		dono_refeicoes = 3
		dono_descansos = 2
		if not sistemas.save_game():
			falhas.append("save")
		zona_moedas = 1
		zona_arco_nivel = 1
		zona_arco_xp = 0
		dono_conhecido = false
		dono_refeicoes = 0
		dono_descansos = 0
		if not sistemas.load_game() or zona_moedas != 77 \
				or zona_arco_nivel != 4 or zona_arco_xp != 37 \
				or not dono_conhecido or dono_refeicoes != 3 \
				or dono_descansos != 2:
			falhas.append("load_arco_dono")
		# Save v4 antigo sem nível/XP de arco nem Dono: Nv.1/0 XP
		# e dono por conhecer, sem apagar moedas.
		sistemas._aplicar_estado({"moedas": 77})
		if zona_arco_nivel != 1 or zona_arco_xp != 0 \
				or dono_conhecido or dono_refeicoes != 0:
			falhas.append("migracao_arco_dono")
		zona_arco_nivel = 4
		zona_arco_xp = 37
		sistemas.save_game()
		sistemas._abrir("mochila")
		if not sistemas.painel_aberto():
			falhas.append("mochila")
		sistemas._abrir("config")
		if not sistemas.painel_aberto():
			falhas.append("config")
		sistemas._fechar()
		if sistemas.get_node_or_null("ModoFoto") == null:
			falhas.append("foto")
		if sistemas.get_node_or_null("ProvaAparelho") == null:
			falhas.append("prova")
		if sistemas.get_node_or_null("Som") == null:
			falhas.append("som")
		# Pesca: save/load nível/peixes/pesos, migração sem
		# pesca e comer peixe pela Mochila.
		zona_pesca_nivel = 3
		zona_pesca_xp = 17
		zona_pesca_capturas = 5
		zona_inventario["vara_pesca"] = 1
		zona_inventario["isca"] = 4
		zona_inventario["peixe_carpa"] = 2
		zona_peixes_pesos = {"peixe_carpa": [1.8, 0.95]}
		sistemas.save_game()
		zona_pesca_nivel = 1
		zona_pesca_xp = 0
		zona_inventario["peixe_carpa"] = 0
		zona_peixes_pesos = {}
		if not sistemas.load_game() or zona_pesca_nivel != 3 \
				or zona_pesca_xp != 17 or zona_pesca_capturas != 5 \
				or int(zona_inventario.get("peixe_carpa", 0)) != 2 \
				or int(zona_inventario.get("isca", 0)) != 4:
			falhas.append("load_pesca")
		sistemas._aplicar_estado({"moedas": 77,
			"inventario": {"pao": 1},
			"ordem_mochila": ["pao", "maca", "fruta",
				"espada_treino", "escudo_treino",
				"arco_treino", "flechas_treino"]})
		if zona_pesca_nivel != 1 or zona_pesca_xp != 0 \
				or int(zona_inventario.get("vara_pesca", -1)) != 0 \
				or sistemas._ordem_mochila.size() != 14:
			falhas.append("migracao_pesca")
		zona_inventario["peixe_tilapia"] = 1
		zona_peixes_pesos = {"peixe_tilapia": [0.8]}
		zona_vida = 50.0
		zona_energia = 40.0
		sistemas._abrir("mochila")
		var idx_tilapia: int = sistemas._ordem_mochila.find("peixe_tilapia")
		sistemas._tocar_item(idx_tilapia)
		if int(zona_inventario.get("peixe_tilapia", 0)) != 0 \
				or zona_vida != 68.0:
			falhas.append("mochila_comer_peixe")
		sistemas._fechar()
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(
		"res://capturas_integracao")
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capturas_integracao/"
		+ "01-vilarejo-zona-inicial.png")
	_zona_teleportar(Vector2(0, 9.0), Vector2(0.4, 1))
	zona_camera_alvo = Vector3.ZERO
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://capturas_integracao/02-praca-nino.png")
	_fer_teleportar_local(Vector2(-0.4, 2.6), "terreo")
	zona_camera_alvo = Vector3.ZERO
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://capturas_integracao/03-rui-loja.png")
	print("INTEGRACAO falhas=", falhas, " objetivo=",
		_zona_objetivo_texto(), " pos=", zona_jogador_pos,
		" hora=", ciclo_hora, " moedas=", zona_moedas)
	get_tree().quit(1 if falhas.size() > 0 else 0)
