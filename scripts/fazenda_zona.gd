extends Node3D
## Fazenda / construcao livre — ZONA SEPARADA integrada ao
## LUME base (Fase 3, ordem expressa do Marcelo 2026-12-30:
## integrar tudo; esta fase e so fazenda/construcao).
##
## DECISAO DE LOCAL (documentada): zona separada via loading,
## NAO area anexa ao vilarejo. O vilarejo 72x72 tem muros,
## rotas de NPC e auditorias fechadas; anexar um lote 28x20
## quebraria muros/rotas/draw calls. Entrada pela bifurcacao
## OESTE do bolsao sul (fora do portao, placa "FAZENDA" em
## (-3,2, 32,8), andar ate x<=-5,4 na faixa z 30,8..34,4) —
## terra do Nino junto ao vilarejo, sem atravessar a floresta
## dos bandidos/lobos p/ construir a casa. A trilha sul do
## bolsao continua p/ a floresta (placa FLORESTA) e a mina
## continua no norte da floresta: fases 1/2 intactas.
## Volta pela placa da entrada do lote (E/botao ou andar p/
## sul do caminho) -> loading -> bolsao sul virado p/ leste.
## Sem objetivos/missoes/marcadores: construir, plantar e
## morar sao escolha livre.
##
## Origem: previa kit-fazenda-construcao (lote diorama 28x20,
## grade 2 m, catalogo/fantasma verde-vermelho/toque,
## MultiMesh por tipo, interacoes sentar/dormir/bau/bancada/
## forja, telhado some no interior). Adaptacoes:
## - Nino REAL (scenes/nino.tscn escala 1,3, modo externo,
##   play_swing/play_place, climb_into_bed/lie/wake reais) e
##   HUD real (vida/energia/moedas/relogio/joystick, fontes
##   MedievalSharp/Alegreya). Dois modos: ANDAR (joystick,
##   interagir E, cortar U, Construir B/botao) e CONSTRUIR
##   (catalogo, 1 dedo arrasta fantasma sem colocar, 2 dedos
##   pan/pinca, botoes grandes girar/colocar/demolir/desfazer).
## - Custo madeira/pedra do INVENTARIO REAL: pedra_comum ja
##   coletavel na floresta/mina; madeira NOVA (Mochila) das
##   arvores do entorno do lote com machadinha/machado do kit
##   (3 golpes, +2/golpe, renascem no dia seguinte). Lote com
##   lenha/pedra iniciais coletaveis (sem deadlock p/ quem
##   chega sem ferramenta: da p/ fundacao+bancada+machadinha).
## - Plantacao: solo arado -> plantar (1 semente, painel com
##   as 5 culturas) -> regar (E, solo seco->regado) -> estagio
##   avanca no virar do dia se regado -> colher no estagio 3
##   (+3 produto +1 semente). Produtos/semente/madeira novos
##   na Mochila (33->40 itens).
## - Bancada/forja com receitas REAIS do kit (machadinha/pa/
##   sementes; espada/picareta/machado com ferro+carvao da
##   mina/floresta; item do kit ja possuido e recusado, sem
##   duplicar o que Mercador/Rui vendem/forjam).
## - Save v4 compativel via EstadoZona (chave opcional
##   "fazenda" em vilarejo/estado: pecas/baus/plantacoes/
##   arvores cortadas/recursos iniciais; save antigo carrega
##   com o lote vazio). Autosave apos construir/plantar/
##   colher/bau/fabricar/dormir (merge, nunca apaga).
## - Performance: MultiMesh por tipo E quadrante (culling do
##   quadrante longe no modo andar), sombra OFF em chao/
##   cultura/prop baixo, luzes de interacao <=10 (1 sombra
##   spot), Nino sem passe de sombra (blob).
## VM/Xvfb nao e S24. Auditoria: --fazenda (capturas
## capturas/fazenda-*.png, checks no stdout).

const FontesLume := preload("res://ui/fontes_lume.gd")
const HudEnxuto := preload("res://ui/hud_enxuto.gd")  # HUD enxuto (2026-12-30)
const BannerZona := preload("res://ui/banner_zona.gd")  # banner nome zona (2026-12-30)
const IconesHud := preload("res://ui/icones_hud_dados.gd")
const CorvoPet := preload("res://scripts/corvo_pet.gd")  # corvo pet (2026-12-30)
const Visuais := preload("res://scripts/visuais_aproveitaveis.gd")  # 1+2+3+5 (2026-12-31)
const Ovelhas := preload("res://scripts/ovelhas.gd")  # ovelhas (2026-12-30)
const CameraContexto := preload("res://scripts/camera_contexto.gd")  # camera por contexto (2026-12-30)

signal etapa_carregamento(fracao: float, texto: String)
signal carregamento_concluido

const COLS := 14
const ROWS := 10

# tipo: chao (celula) | parede (aresta) | cerca (aresta) |
# telhado (aresta) | canto_telhado (canto) | cumeeira (celula) |
# prop (celula, exige fundacao) | prop_livre (celula, solo) |
# cultura (celula, exige solo arado) | lanterna_parede (aresta)
const PECAS := {
	"fundacao_piso_madeira": {"nome": "Fundação Madeira", "cat": "Casa", "tipo": "chao", "custo": [4, 0]},
	"fundacao_piso_pedra": {"nome": "Fundação Pedra", "cat": "Casa", "tipo": "chao", "custo": [0, 4]},
	"parede_enxaimel": {"nome": "Parede Enxaimel", "cat": "Casa", "tipo": "parede", "custo": [6, 1]},
	"parede_janela": {"nome": "Parede Janela", "cat": "Casa", "tipo": "parede", "custo": [6, 1]},
	"parede_porta": {"nome": "Parede Porta", "cat": "Casa", "tipo": "parede", "custo": [7, 1]},
	"canto_pilar": {"nome": "Canto/Pilar", "cat": "Casa", "tipo": "canto", "custo": [3, 1]},
	"telhado_inclinado": {"nome": "Telhado Inclinado", "cat": "Casa", "tipo": "telhado", "custo": [6, 0]},
	"telhado_canto_externo": {"nome": "Telhado Canto", "cat": "Casa", "tipo": "canto_telhado", "custo": [7, 0]},
	"cumeeira": {"nome": "Cumeeira", "cat": "Casa", "tipo": "cumeeira", "custo": [4, 0]},
	"chamine_pedra": {"nome": "Chaminé Pedra", "cat": "Casa", "tipo": "prop", "custo": [0, 6]},
	"cama": {"nome": "Cama", "cat": "Props", "tipo": "prop", "custo": [5, 0]},
	"bau": {"nome": "Baú", "cat": "Props", "tipo": "prop", "custo": [4, 0]},
	"bancada": {"nome": "Bancada", "cat": "Props", "tipo": "prop", "custo": [5, 1]},
	"forja": {"nome": "Forja", "cat": "Props", "tipo": "prop", "custo": [2, 8]},
	"mesa": {"nome": "Mesa", "cat": "Props", "tipo": "prop", "custo": [4, 0]},
	"cadeira": {"nome": "Cadeira", "cat": "Props", "tipo": "prop", "custo": [2, 0]},
	"lanterna_parede": {"nome": "Lanterna Parede", "cat": "Props", "tipo": "lanterna_parede", "custo": [1, 1]},
	"lanterna_caminho": {"nome": "Lanterna Caminho", "cat": "Props", "tipo": "prop_livre", "custo": [2, 1]},
	"cerca_reta": {"nome": "Cerca Reta", "cat": "Cerca", "tipo": "cerca", "custo": [2, 0]},
	"cerca_canto": {"nome": "Cerca Canto", "cat": "Cerca", "tipo": "canto_cerca", "custo": [2, 0]},
	"porteira": {"nome": "Porteira", "cat": "Cerca", "tipo": "cerca", "custo": [3, 0]},
	"cocho_agua": {"nome": "Cocho Água", "cat": "Cerca", "tipo": "prop_livre", "custo": [3, 0]},
	"cocho_feno": {"nome": "Cocho Feno", "cat": "Cerca", "tipo": "prop_livre", "custo": [3, 0]},
	"fardo_feno": {"nome": "Fardo de Feno", "cat": "Cerca", "tipo": "prop_livre", "custo": [2, 0]},
	"barris_caixotes": {"nome": "Barris/Caixotes", "cat": "Props", "tipo": "prop_livre", "custo": [3, 0]},
	"poco": {"nome": "Poço", "cat": "Props", "tipo": "prop_livre", "custo": [2, 6]},
	"espantalho_horta": {"nome": "Espantalho", "cat": "Horta", "tipo": "prop_livre", "custo": [3, 0]},
	"arvore_pequena": {"nome": "Árvore", "cat": "Horta", "tipo": "prop_livre", "custo": [0, 0]},
	"solo_arado_seco": {"nome": "Solo Arado Seco", "cat": "Horta", "tipo": "chao", "custo": [1, 0]},
	"solo_arado_regado": {"nome": "Solo Arado Regado", "cat": "Horta", "tipo": "chao", "custo": [1, 0]},
	"caminho_terra": {"nome": "Caminho Terra", "cat": "Horta", "tipo": "chao", "custo": [0, 1]},
	"trigo_1": {"nome": "Trigo Broto", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"trigo_2": {"nome": "Trigo Crescendo", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"trigo_3": {"nome": "Trigo Maduro", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"cenoura_1": {"nome": "Cenoura Broto", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"cenoura_2": {"nome": "Cenoura Crescendo", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"cenoura_3": {"nome": "Cenoura Maduro", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"abobora_1": {"nome": "Abóbora Broto", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"abobora_2": {"nome": "Abóbora Crescendo", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"abobora_3": {"nome": "Abóbora Maduro", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"girassol_1": {"nome": "Girassol Broto", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"girassol_2": {"nome": "Girassol Crescendo", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"girassol_3": {"nome": "Girassol Maduro", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"bagas_1": {"nome": "Bagas Broto", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"bagas_2": {"nome": "Bagas Crescendo", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
	"bagas_3": {"nome": "Bagas Maduro", "cat": "Horta", "tipo": "cultura", "custo": [0, 0]},
}
const ORDEM_CATALOGO := ["fundacao_piso_madeira", "fundacao_piso_pedra",
	"parede_enxaimel", "parede_janela", "parede_porta", "canto_pilar",
	"telhado_inclinado", "telhado_canto_externo", "cumeeira",
	"chamine_pedra", "cama", "bau", "bancada", "forja", "mesa", "cadeira",
	"lanterna_parede", "cerca_reta", "cerca_canto", "porteira",
	"cocho_agua", "cocho_feno", "fardo_feno", "solo_arado_seco",
	"caminho_terra", "espantalho_horta",
	"lanterna_caminho", "barris_caixotes", "poco", "arvore_pequena"]

var materiais := {"madeira": 0, "pedra": 0}  # espelho do inventario real
var colocadas: Array = []  # {id, peca, celula:Vector2i, rot:int, no}
var proximo_id := 1
var historico: Array = []  # {acao, dados} p/ desfazer
var selecionada := "fundacao_piso_madeira"
var cursor := Vector2i(5, 4)
var rotacao := 0
var fantasma: Node3D
var fantasma_valido := false
var fantasma_motivo := ""
var cam: Camera3D
var visuais: Node3D = null
var jogador: CharacterBody3D
var corvo_pet: Node3D  # pet conquistado: segue o Nino no lote
var ovelhas: Node3D  # residentes do curral + seguindo (ovelhas.gd)
var rotulo_topo: Label
var rotulo_estado: Label
var cache_glb := {}
var tex_atlas: Texture2D
var tex_emissivo: Texture2D
var destaque: MeshInstance3D
var relatorio := {}
# toque / camera
var toques := {}  # index -> Vector2
var arrastando_fantasma := false
var cursor_antes_toque := Vector2i(5, 4)
var ultimo_toque_msec := -10000
var feedback_ativo := true
var rolagem_catalogo: ScrollContainer
var pinca_dist := 0.0
var cam_alvo := Vector3(0, 0.6, -0.5)
var cam_desloc := Vector3(17, 16, 17)  # mesma direcao vilarejo/mina
var camera_contexto := "aberto"  # camera_contexto.gd
# feedback
var animacoes: Array = []  # {id, t, dur}
var poeiras_geradas := 0
var sons := {}
var tocadores: Array = []
var ultimo_som := ""
# desempenho: MultiMesh por tipo de peca
var usar_multimesh := true
var mm_por_peca := {}  # peca -> Array[MultiMeshInstance3D]
var malhas_fundidas := {}  # peca -> Array[{mesh, emissivo}]
var raiz_visuais: Node3D
# --- integracao Fase 3 ---
var modo_construcao := false
var auditando := false
# _ready assincrono: _process so depois da montagem
# (jogador ainda Nil -> SCRIPT ERROR, auditoria 2026-12-31).
var _montada := false
var carregando_layout := false
var _saindo := false
var _autosave_t := 0.0
var _culling_t := 0.0
var vida := 100.0
var moedas := 30
var plantacoes := {}  # "x,z" -> {cultura, estagio, regado_dia}
var arvores_lenha: Array = []  # {id,pos,no,golpes}
var recursos_iniciais: Array = []  # {id,tipo,pos,no,coletado}
var _joystick := Vector2.ZERO
var _joystick_ativo := false
var _joystick_indice := -1
var _sombra_blob: MeshInstance3D
var grade_mmi: MultiMeshInstance3D
var _hud_camada: CanvasLayer
var hud_vida_fill: ColorRect
var hud_energia_fill: ColorRect
var hud_vida_rotulo: Label
var hud_info_rotulo: Label
var hud_painel_vida: PanelContainer
var _rotulo_moedas: Label
var _rotulo_relogio: Label
var hud_banner: PanelContainer
var hud_banner_rotulo: Label
var banner_t := 0.0
var barra_construcao: HBoxContainer
var botao_catalogo_ref: Button
var botoes_andar: Array = []
var hud_enxuto: Control
var banner_zona: Control  # banner de nome da zona
var _b_construir: Button
var _b_cortar: Button
var _b_voltar_hud: Button
var prompt_texto := ""
var base_joy_ref: Panel
var _ez_cache: Node = null
var dormindo_fase := ""  # "" | subindo | dormindo | acordando
var _periodo_atual := ""
var _ceu_mat: ShaderMaterial
var rim_ref: DirectionalLight3D
const CULTURAS := {"trigo": "Trigo", "cenoura": "Cenoura",
	"abobora": "Abóbora", "girassol": "Girassol", "bagas": "Bagas"}
const ENTRADA_LOTE := Vector3(1, 0, 10.6)  # sul do lote, sem prompt imediato


func _ez() -> Node:
	if _ez_cache != null:
		return _ez_cache
	if is_inside_tree():
		_ez_cache = get_node_or_null("/root/EstadoZona")
	if _ez_cache == null:
		_ez_cache = preload("res://scripts/estado_zona.gd").new()
	return _ez_cache

func _exit_tree() -> void:
	for k in cache_glb:
		(cache_glb[k] as Node).free()
	cache_glb.clear()

func _audio() -> Node:
	# Autoload AudioLume (Fase 4) sem identificador global.
	return get_node_or_null("/root/AudioLume")


func _som_evento(nome: String, extra_db := 0.0) -> void:
	var audio := _audio()
	if audio != null:
		audio.tocar(nome, extra_db)


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	auditando = "--fazenda" in OS.get_cmdline_user_args() \
		or "--corvo-pet" in OS.get_cmdline_user_args() \
		or "--ovelhas" in OS.get_cmdline_user_args() \
		or "--camera-contexto" in OS.get_cmdline_user_args()
	_ez().carregar_do_save()
	etapa_carregamento.emit(0.35, "A abrir o lote...")
	await get_tree().process_frame
	_carregar_recursos_ui()
	_montar_cena()
	_montar_hud()
	if not auditando:
		_aplicar_estado_salvo()
	else:
		_reconstruir_visuais()
	visuais = Visuais.new()
	add_child(visuais)
	visuais.configurar("fazenda", jogador)
	_corvo_pet_criar()
	_ovelhas_criar()
	_definir_modo_construcao(false)
	if not auditando:
		banner_zona.mostrar_zona("fazenda", "Fazenda")
	_atualizar_hud()
	var audio := _audio()
	if audio != null:
		audio.definir_zona("fazenda", hora_dia)
	etapa_carregamento.emit(0.95, "A pendurar a placa...")
	carregamento_concluido.emit()
	_montada = true
	print("FAZENDA montada em %d ms (VM, nao S24); WASD/joystick andar, E interagir, U cortar lenha, B construir" % (Time.get_ticks_msec() - t0))
	if "--camera-contexto" in OS.get_cmdline_user_args():
		await _auditoria_fazenda()
		await _auditoria_camera_contexto()
	elif "--ovelhas" in OS.get_cmdline_user_args():
		await _auditoria_ovelhas()
	elif "--corvo-pet" in OS.get_cmdline_user_args():
		await _auditoria_corvo_pet()
	elif auditando:
		await _auditoria_fazenda()
		get_tree().quit(1 if int(relatorio.get("falhas", 0)) > 0 else 0)


# ---------- geometria da grade ----------
func centro(celula: Vector2i) -> Vector3:
	return Vector3(-13.0 + 2.0 * celula.x, 0, -9.0 + 2.0 * celula.y)

func dentro(celula: Vector2i) -> bool:
	return celula.x >= 0 and celula.x < COLS and celula.y >= 0 \
		and celula.y < ROWS

# rot 0=sul(+Z) 90=leste(+X) 180=norte 270=oeste (convencao do kit)
func direcao(rot: int) -> Vector2i:
	match rot:
		0: return Vector2i(0, 1)
		90: return Vector2i(1, 0)
		180: return Vector2i(0, -1)
		_: return Vector2i(-1, 0)

func chave_aresta(celula: Vector2i, rot: int) -> String:
	# aresta canonica: H:x,ez (ez 0..ROWS) ou V:ex,z (ex 0..COLS)
	match rot:
		0: return "H:%d,%d" % [celula.x, celula.y + 1]
		180: return "H:%d,%d" % [celula.x, celula.y]
		90: return "V:%d,%d" % [celula.x + 1, celula.y]
		_: return "V:%d,%d" % [celula.x, celula.y]

func chave_canto(celula: Vector2i, rot: int) -> String:
	# canto: rot0=SO 90=SE 180=NE 270=NO (montagem auditada)
	var cx := celula.x + (1 if rot == 90 or rot == 180 else 0)
	var cz := celula.y + (1 if rot == 0 or rot == 90 else 0)
	return "C:%d,%d" % [cx, cz]

func posicao_peca(peca: String, celula: Vector2i, rot: int) -> Vector3:
	var tipo: String = PECAS[peca]["tipo"]
	var c := centro(celula)
	var d := direcao(rot)
	match tipo:
		"parede":
			return c + Vector3(d.x, 0.3, d.y)
		"cerca":
			return c + Vector3(d.x, 0.0, d.y)
		"lanterna_parede":
			# rot = direcao p/ onde a lanterna olha; parede na
			# mesma aresta = externa, parede na aresta oposta =
			# interna (pivo junto a parede, nucleo p/ o comodo)
			if tem_parede(celula, (rot + 180) % 360) and \
					not tem_parede(celula, rot):
				return c + Vector3(-d.x * 0.82, 2.1, -d.y * 0.82)
			return c + Vector3(d.x * 0.82, 2.1, d.y * 0.82)
		"telhado":
			return c + Vector3(d.x * 1.65, 3.0, d.y * 1.65)
		"canto", "canto_cerca", "canto_telhado":
			var sx := 1.0 if rot == 90 or rot == 180 else -1.0
			var sz := 1.0 if rot == 0 or rot == 90 else -1.0
			if tipo == "canto":
				return c + Vector3(sx, 0.3, sz)
			if tipo == "canto_cerca":
				return c + Vector3(sx, 0.0, sz)
			return c + Vector3(sx * 1.65, 3.0, sz * 1.65)
		"cumeeira":
			return c + Vector3(d.x, 4.58, d.y)
		"cultura":
			return c + Vector3(0, 0.13, 0)
		"prop":
			return c + Vector3(0, 0.3, 0)
		_:
			return c

func camada(peca: String) -> String:
	match PECAS[peca]["tipo"]:
		"chao": return "chao"
		"parede", "cerca": return "aresta"
		"telhado": return "telhado_aresta"
		"canto": return "canto"
		"canto_cerca": return "canto_cerca"
		"canto_telhado": return "canto_telhado"
		"cumeeira": return "cumeeira"
		"cultura": return "cultura"
		"lanterna_parede": return "lanterna"
		_: return "prop"

func chave_ocupacao(peca: String, celula: Vector2i, rot: int) -> String:
	var cam_ := camada(peca)
	match cam_:
		"aresta", "telhado_aresta", "lanterna", "cumeeira":
			return cam_ + ":" + chave_aresta(celula, rot)
		"canto", "canto_cerca", "canto_telhado":
			return cam_ + ":" + chave_canto(celula, rot)
		_:
			return cam_ + ":%d,%d" % [celula.x, celula.y]

func ocupante(chave: String) -> Dictionary:
	for p in colocadas:
		if chave_ocupacao(p["peca"], p["celula"], p["rot"]) == chave:
			return p
	return {}

func peca_na_celula(celula: Vector2i, cam_: String) -> Dictionary:
	return ocupante(cam_ + ":%d,%d" % [celula.x, celula.y])

func tem_parede(celula: Vector2i, rot: int) -> bool:
	var p := ocupante("aresta:" + chave_aresta(celula, rot))
	return not p.is_empty() and PECAS[p["peca"]]["tipo"] == "parede"

# ---------- regras ----------
func validar(peca: String, celula: Vector2i, rot: int) -> String:
	# "" = valido; senao motivo legivel
	if not dentro(celula):
		return "fora do lote"
	if not ocupante(chave_ocupacao(peca, celula, rot)).is_empty():
		return "celula/aresta ocupada"
	var custo: Array = PECAS[peca]["custo"]
	if materiais["madeira"] < custo[0] or materiais["pedra"] < custo[1]:
		return "material insuficiente"
	var tipo: String = PECAS[peca]["tipo"]
	var chao := peca_na_celula(celula, "chao")
	match tipo:
		"parede", "canto":
			# fundacao na celula ou na vizinha do outro lado da aresta
			var viz := celula + direcao(rot) if tipo == "parede" \
				else celula
			var ok := _eh_fundacao(chao)
			if not ok and dentro(viz):
				ok = _eh_fundacao(peca_na_celula(viz, "chao"))
			if not ok:
				return "parede exige fundacao"
		"telhado":
			if not tem_parede(celula, rot):
				return "telhado exige parede de apoio"
		"canto_telhado":
			# duas paredes que se encontram no canto
			var r1 := rot
			var r2 := (rot + 90) % 360
			var viz := celula + direcao(r2)
			var ok := tem_parede(celula, r1) or tem_parede(celula, r2)
			if dentro(viz):
				ok = ok or tem_parede(viz, r1)
			if not ok:
				return "canto de telhado exige paredes"
		"cumeeira":
			var lados := 0
			for r in [0, 90, 180, 270]:
				if not ocupante("telhado_aresta:" +
						chave_aresta(celula, r)).is_empty():
					lados += 1
			if lados < 1 and ocupante("canto_telhado:" +
					chave_canto(celula, 0)).is_empty():
				return "cumeeira exige telhado"
		"prop":
			if not _eh_fundacao(chao):
				return "prop interno exige fundacao"
		"cultura":
			if chao.is_empty() or not chao["peca"].begins_with("solo_arado"):
				return "cultura exige solo arado"
		"lanterna_parede":
			if not tem_parede(celula, rot) and \
					not tem_parede(celula, (rot + 180) % 360):
				return "lanterna exige parede"
		"chao", "cerca", "canto_cerca", "prop_livre":
			pass
	return ""

func _eh_fundacao(chao: Dictionary) -> bool:
	return not chao.is_empty() and chao["peca"].begins_with("fundacao")

func dependentes(p: Dictionary) -> Array:
	# pecas que impedem demolir p (apoio/ocupacao acima)
	var deps: Array = []
	var celula: Vector2i = p["celula"]
	var tipo: String = PECAS[p["peca"]]["tipo"]
	for q in colocadas:
		if q["id"] == p["id"]:
			continue
		var qt: String = PECAS[q["peca"]]["tipo"]
		if tipo == "chao" and q["celula"] == celula and \
				qt in ["prop", "cultura", "cumeeira"]:
			deps.append(q)
		elif tipo == "chao" and qt in ["parede", "canto"] and \
				(q["celula"] == celula or q["celula"] +
				direcao(q["rot"]) == celula):
			deps.append(q)
		elif tipo == "parede" and qt == "telhado" \
				and chave_aresta(q["celula"], q["rot"]) == \
				chave_aresta(celula, p["rot"]):
			deps.append(q)
		elif tipo == "parede" and qt == "lanterna_parede" \
				and (chave_aresta(q["celula"], q["rot"]) == \
					chave_aresta(celula, p["rot"]) or \
					chave_aresta(q["celula"],
						(q["rot"] + 180) % 360) == \
					chave_aresta(celula, p["rot"])):
			deps.append(q)
	return deps

# ---------- colocar / demolir / desfazer ----------
func colocar(peca: String, celula: Vector2i, rot: int,
		registrar := true) -> Dictionary:
	var motivo := validar(peca, celula, rot)
	if motivo != "":
		return {"ok": false, "motivo": motivo}
	var custo: Array = PECAS[peca]["custo"]
	materiais["madeira"] -= custo[0]
	materiais["pedra"] -= custo[1]
	var dados := {"id": proximo_id, "peca": peca, "celula": celula,
		"rot": rot, "no": null, "colisao": null}
	proximo_id += 1
	colocadas.append(dados)
	var corpo := Node3D.new()
	corpo.position = posicao_peca(peca, celula, rot)
	corpo.rotation_degrees = Vector3(0, _rot_visual(peca, rot), 0)
	add_child(corpo)
	_adicionar_colisao(corpo, peca, rot)
	dados["colisao"] = corpo
	_reconstruir_visuais()
	if feedback_ativo:
		animacoes.append({"id": dados["id"], "t": 0.0, "dur": 0.45})
		_poeira(posicao_peca(peca, celula, rot) +
			Vector3(0, 0.25, 0), Color(0.82, 0.72, 0.55, 0.85))
		if peca == "parede_porta":
			_som_evento("porta_abrir")
		elif peca == "porteira":
			_som_evento("porteira")
		else:
			_tocar_som("pedra" if custo[1] > custo[0]
				else "madeira")
	if registrar:
		historico.append({"acao": "colocar", "dados": _serial(dados)})
	if jogador and jogador.has_method("play_place") and feedback_ativo:
		jogador.play_place()
	_apos_mudanca_layout()
	_atualizar_hud()
	_atualizar_fantasma()
	return {"ok": true, "id": dados["id"]}

func demolir_em(celula: Vector2i, registrar := true) -> Dictionary:
	# prioridade: telhado/cumeeira > parede/cerca/prop/cultura > chao
	var ordem := ["cumeeira", "telhado_aresta", "canto_telhado",
		"lanterna", "aresta", "canto", "canto_cerca", "prop",
		"cultura", "chao"]
	for cam_ in ordem:
		for p in colocadas:
			if camada(p["peca"]) != cam_:
				continue
			var alvo: bool = p["celula"] == celula or \
				(PECAS[p["peca"]]["tipo"] in ["parede", "cerca",
				"telhado"] and p["celula"] + direcao(p["rot"]) == celula)
			if alvo:
				return demolir(p, registrar)
	return {"ok": false, "motivo": "nada para demolir"}

func demolir(p: Dictionary, registrar := true) -> Dictionary:
	if p["peca"] == "bau" and not baus.get(chave_bau(p), {}).is_empty():
		return {"ok": false, "motivo": "esvazie o bau antes de demolir"}
	var deps := dependentes(p)
	if not deps.is_empty():
		return {"ok": false,
			"motivo": "demola antes: " + PECAS[deps[0]["peca"]]["nome"]}
	var custo: Array = PECAS[p["peca"]]["custo"]
	materiais["madeira"] += custo[0]
	materiais["pedra"] += custo[1]
	if registrar:
		historico.append({"acao": "demolir", "dados": _serial(p)})
	if feedback_ativo:
		_poeira(posicao_peca(p["peca"], p["celula"], p["rot"]) +
			Vector3(0, 0.4, 0), Color(0.62, 0.55, 0.45, 0.9), 22)
		_tocar_som("demolir")
		if visuais != null:
			visuais.disparar_shake(0.10)
	if p["colisao"]:
		(p["colisao"] as Node).queue_free()
	colocadas.erase(p)
	# demolir cultura/solo apaga a plantacao da celula
	var chave_pl := "%d,%d" % [p["celula"].x, p["celula"].y]
	if PECAS[p["peca"]]["tipo"] == "cultura" or p["peca"].begins_with("solo_arado"):
		plantacoes.erase(chave_pl)
	_reconstruir_visuais()
	_apos_mudanca_layout()
	_atualizar_hud()
	_atualizar_fantasma()
	return {"ok": true, "peca": p["peca"]}

func desfazer() -> Dictionary:
	if historico.is_empty():
		return {"ok": false, "motivo": "sem historico"}
	var ult: Dictionary = historico.pop_back()
	var d: Dictionary = ult["dados"]
	if ult["acao"] == "colocar":
		for p in colocadas:
			if p["id"] == d["id"]:
				# desfazer ignora dependencia: remove em cascata simples
				var r := demolir(p, false)
				if not r["ok"]:
					for dep in dependentes(p):
						demolir(dep, false)
					r = demolir(p, false)
				return r
	else:
		return colocar(d["peca"], Vector2i(d["celula"][0],
			d["celula"][1]), d["rot"], false)
	return {"ok": false, "motivo": "peca nao encontrada"}

func _rot_visual(peca: String, rot: int) -> int:
	return (rot + 90) % 360 if peca == "canto_pilar" else rot

func _serial(p: Dictionary) -> Dictionary:
	return {"id": p["id"], "peca": p["peca"],
		"celula": [p["celula"].x, p["celula"].y], "rot": p["rot"]}

func layout_canonico() -> String:
	var itens: Array = []
	for p in colocadas:
		itens.append("%s@%d,%d/%d" % [p["peca"], p["celula"].x,
			p["celula"].y, p["rot"]])
	itens.sort()
	return "\n".join(itens)

func _serial_estado() -> Dictionary:
	return {"pecas": colocadas.map(func(p): return _serial(p)),
		"baus": baus.duplicate(true),
		"plantacoes": plantacoes.duplicate(true),
		"arvores_cortadas": _ez().fazenda_estado.get(
			"arvores_cortadas", {}).duplicate(true),
		"recursos_coletados": recursos_iniciais.filter(
			func(r): return bool(r["coletado"])).map(
			func(r): return String(r["id"]))}


func _sincronizar_estado_zona() -> void:
	# materiais espelham o inventario real (madeira/pedra_comum)
	inventario["madeira"] = int(materiais["madeira"])
	inventario["pedra_comum"] = int(materiais["pedra"])
	_ez().vida = clampf(vida, 1.0, 100.0)
	_ez().energia = clampf(float(energia), 0.0, 100.0)
	_ez().moedas = maxi(0, moedas)
	_ez().ciclo_hora = hora_dia
	_ez().ciclo_dia = dia
	_ez().inventario = inventario
	_ez().fazenda_estado = _serial_estado()
	_ez().sincronizado = true


func _gravar() -> bool:
	if auditando:
		return false  # auditoria nunca toca o save real
	_sincronizar_estado_zona()
	return _ez().gravar_no_save()


func _apos_mudanca_layout() -> void:
	if carregando_layout or auditando:
		return
	_gravar()


func salvar() -> Dictionary:
	# compatibilidade com botoes/testes da previa: grava no
	# save v4 real (merge via EstadoZona), sem ficheiro proprio.
	var ok := _gravar()
	return {"ok": ok or auditando, "pecas": colocadas.size(),
		"motivo": "" if ok or auditando else "sem save do vilarejo ainda"}


func _aplicar_estado_salvo() -> void:
	# Jogador real do EstadoZona + layout/baus/plantacoes.
	vida = _ez().vida
	energia = int(round(_ez().energia))
	moedas = _ez().moedas
	hora_dia = _ez().ciclo_hora
	dia = _ez().ciclo_dia
	inventario = _ez().inventario
	materiais = {"madeira": int(inventario.get("madeira", 0)),
		"pedra": int(inventario.get("pedra_comum", 0))}
	var f: Dictionary = _ez().fazenda_estado
	baus = {}
	if f.get("baus") is Dictionary:
		for chave in f["baus"]:
			baus[chave] = {}
			if f["baus"][chave] is Dictionary:
				for item in f["baus"][chave]:
					baus[chave][item] = int(f["baus"][chave][item])
	plantacoes = {}
	if f.get("plantacoes") is Dictionary:
		for chave in f["plantacoes"]:
			if f["plantacoes"][chave] is Dictionary:
				plantacoes[chave] = (f["plantacoes"][chave] as Dictionary).duplicate(true)
	var coletados: Array = f.get("recursos_coletados", []) \
		if f.get("recursos_coletados") is Array else []
	for r in recursos_iniciais:
		if String(r["id"]) in coletados:
			r["coletado"] = true
			(r["no"] as Node3D).visible = false
	_aplicar_arvores_cortadas()
	carregando_layout = true
	feedback_ativo = false
	var materiais_reais := materiais.duplicate()
	materiais = {"madeira": 99999, "pedra": 99999}
	var falhas := 0
	var pecas_salvas: Array = f.get("pecas", []) \
		if f.get("pecas") is Array else []
	# ordem segura: chao/solo -> parede/cerca/prop -> telhado
	var ordem_tipo := {"chao": 0, "parede": 1, "cerca": 1,
		"canto": 1, "canto_cerca": 1, "prop": 2, "prop_livre": 2,
		"cultura": 2, "lanterna_parede": 3, "telhado": 4,
		"canto_telhado": 4, "cumeeira": 5}
	pecas_salvas.sort_custom(func(a, b):
		return int(ordem_tipo.get(String(PECAS.get(String(a.get("peca", "")), {}).get("tipo", "chao")), 2)) < int(ordem_tipo.get(String(PECAS.get(String(b.get("peca", "")), {}).get("tipo", "chao")), 2)))
	for d in pecas_salvas:
		if not (d is Dictionary) or not PECAS.has(String(d.get("peca", ""))):
			falhas += 1
			continue
		var cel: Array = d.get("celula", [0, 0])
		var r := colocar(String(d["peca"]),
			Vector2i(int(cel[0]), int(cel[1])), int(d.get("rot", 0)), false)
		if not r["ok"]:
			falhas += 1
	materiais = materiais_reais
	feedback_ativo = true
	carregando_layout = false
	historico.clear()
	if falhas > 0:
		push_warning("fazenda: %d pecas do save nao recolocadas" % falhas)
	_aplicar_horario_visual()
	_atualizar_hud()


func carregar() -> Dictionary:
	_limpar_colocadas()
	_aplicar_estado_salvo()
	return {"ok": true, "pecas": colocadas.size()}


# ---------- cena / HUD ----------
func _textura_b64(caminho: String) -> Texture2D:
	var arq := FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		return null
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _instanciar(peca: String) -> Node3D:
	if cache_glb.has(peca):
		return (cache_glb[peca] as Node3D).duplicate() as Node3D
	# GLB b64 do projeto (include_filter *.b64.txt no APK);
	# atlas/emissivo vem embutidos no GLB da previa.
	var caminho := "res://modelos/fazenda/" + peca + ".glb.b64.txt"
	if peca == "rocha_comum_a":
		caminho = "res://modelos/floresta/rocha_comum_a.glb.b64.txt"
	var arq := FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		push_error("fazenda: b64 nao encontrado " + caminho)
		return Node3D.new()
	var bytes := Marshalls.base64_to_raw(
		arq.get_as_text().replace("\n", "").replace("\r", ""))
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		push_error("fazenda: GLB falhou " + peca)
		return Node3D.new()
	var no := doc.generate_scene(state)
	var pilha: Array = [no]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for filho in n.get_children():
			pilha.append(filho)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var malha := (n as MeshInstance3D).mesh
			for si in malha.get_surface_count():
				var mat := malha.surface_get_material(si)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					bm.alpha_scissor_threshold = 0.5
					if tex_atlas == null and bm.albedo_texture:
						tex_atlas = bm.albedo_texture
					if tex_emissivo == null and bm.emission_enabled and bm.emission_texture:
						tex_emissivo = bm.emission_texture
	cache_glb[peca] = no
	return no.duplicate() as Node3D


func _caixa_colisao(pai: Node3D, tamanho: Vector3, pos: Vector3) -> void:
	var corpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	forma.position = pos
	corpo.add_child(forma)
	pai.add_child(corpo)

func _adicionar_colisao(no: Node3D, peca: String, rot: int) -> void:
	var tipo: String = PECAS[peca]["tipo"]
	match tipo:
		"parede":
			if peca == "parede_porta":
				# dois batentes + verga: vao livre de passagem
				_caixa_colisao(no, Vector3(0.5, 3.0, 0.34),
					Vector3(-0.74, 1.5, 0))
				_caixa_colisao(no, Vector3(0.5, 3.0, 0.34),
					Vector3(0.74, 1.5, 0))
				_caixa_colisao(no, Vector3(2.0, 0.4, 0.34),
					Vector3(0, 2.8, 0))
			else:
				_caixa_colisao(no, Vector3(2.0, 3.0, 0.34),
					Vector3(0, 1.5, 0))
		"cerca":
			if peca != "porteira":  # porteira ajard: passagem livre
				_caixa_colisao(no, Vector3(2.0, 1.5, 0.3),
					Vector3(0, 0.75, 0))
		"canto", "canto_cerca":
			_caixa_colisao(no, Vector3(0.7, 2.2, 0.7),
				Vector3(0, 1.1, 0))
		"prop", "prop_livre":
			if peca not in ["lanterna_caminho", "arvore_pequena"]:
				_caixa_colisao(no, Vector3(1.2, 1.2, 1.0),
					Vector3(0, 0.6, 0))
		_:
			pass  # chao/cultura/telhado/lanterna: sem bloqueio

func _limpar_colocadas() -> void:
	for p in colocadas:
		if p["colisao"]:
			(p["colisao"] as Node).queue_free()
	colocadas.clear()
	feedback_ativo = true
	animacoes.clear()
	_reconstruir_visuais()

func _malhas_da_peca(peca: String) -> Array:
	# funde as superficies do GLB por material (normal/emissivo):
	# 1-2 malhas por tipo, p/ MultiMesh (1 draw por tipo/material)
	if malhas_fundidas.has(peca):
		return malhas_fundidas[peca]
	var fonte := _instanciar(peca)
	var grupos := {false: SurfaceTool.new(), true: SurfaceTool.new()}
	var tem := {false: false, true: false}
	var pilha: Array = [[fonte, Transform3D.IDENTITY]]
	while not pilha.is_empty():
		var item: Array = pilha.pop_back()
		var n: Node = item[0]
		var tr: Transform3D = item[1]
		if n is Node3D and n != fonte:
			tr = tr * (n as Node3D).transform
		for filho in n.get_children():
			pilha.append([filho, tr])
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var malha := (n as MeshInstance3D).mesh
			for si in malha.get_surface_count():
				var mat := malha.surface_get_material(si)
				var emissivo: bool = mat is BaseMaterial3D and \
					(mat as BaseMaterial3D).emission_enabled
				if not tem[emissivo]:
					grupos[emissivo].begin(Mesh.PRIMITIVE_TRIANGLES)
					tem[emissivo] = true
				grupos[emissivo].append_from(malha, si, tr)
	var resultado: Array = []
	for emissivo in [false, true]:
		if tem[emissivo]:
			var arr: ArrayMesh = grupos[emissivo].commit()
			var mat2 := StandardMaterial3D.new()
			mat2.texture_filter = \
				BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			mat2.albedo_texture = tex_atlas
			mat2.vertex_color_use_as_albedo = true
			mat2.alpha_scissor_threshold = 0.5
			mat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			if emissivo:
				mat2.emission_enabled = true
				mat2.emission_texture = tex_emissivo
				mat2.emission = Color(1, 0.72, 0.3)
				mat2.emission_energy_multiplier = 1.6
			arr.surface_set_material(0, mat2)
			if peca in ["telhado_inclinado",
					"telhado_canto_externo", "cumeeira"]:
				materiais_telhado.append(mat2)
			resultado.append({"mesh": arr, "emissivo": emissivo})
	fonte.free()
	malhas_fundidas[peca] = resultado
	return resultado

func _transform_peca(p: Dictionary, escala := 1.0,
		dy := 0.0) -> Transform3D:
	var pos := posicao_peca(p["peca"], p["celula"], p["rot"])
	pos.y += dy
	var base := Basis(Vector3.UP,
		deg_to_rad(_rot_visual(p["peca"], p["rot"])))
	return Transform3D(base.scaled(Vector3.ONE * escala), pos)

func _reconstruir_visuais() -> void:
	if raiz_visuais == null:
		raiz_visuais = Node3D.new()
		add_child(raiz_visuais)
	for filho in raiz_visuais.get_children():
		raiz_visuais.remove_child(filho)
		filho.free()
	mm_por_peca.clear()
	for p in colocadas:
		p["no"] = null
	if usar_multimesh:
		# por tipo E quadrante 2x2: culling do quadrante longe
		# no modo andar sem perder 1 draw por tipo/quadrante.
		var por_tipo := {}
		for p in colocadas:
			if p["peca"] == "bau":
				# baú individual: a tampa tem pivô/dobradiça própria
				var no_bau := _instanciar("bau")
				no_bau.position = posicao_peca("bau", p["celula"], p["rot"])
				no_bau.rotation_degrees = Vector3(0,
					_rot_visual("bau", p["rot"]), 0)
				raiz_visuais.add_child(no_bau)
				p["no"] = no_bau
				continue
			var quad := "%d,%d" % [1 if p["celula"].x >= COLS / 2 else 0,
				1 if p["celula"].y >= ROWS / 2 else 0]
			var chave_mm: String = p["peca"] + "|" + quad
			if not por_tipo.has(chave_mm):
				por_tipo[chave_mm] = []
			por_tipo[chave_mm].append(p)
		for chave_mm in por_tipo:
			var peca: String = chave_mm.split("|")[0]
			var lista: Array = por_tipo[chave_mm]
			var instancias: Array = []
			for parte in _malhas_da_peca(peca):
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = parte["mesh"]
				mm.instance_count = lista.size()
				for i in lista.size():
					mm.set_instance_transform(i,
						_transform_peca(lista[i]))
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				if PECAS[peca]["tipo"] in ["chao", "cultura", "prop"]:
					mmi.cast_shadow = \
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.name = "MM_" + chave_mm.replace("|", "_").replace(",", "_")
				mmi.set_meta("quadrante", chave_mm.split("|")[1])
				raiz_visuais.add_child(mmi)
				instancias.append(mmi)
			if not mm_por_peca.has(peca):
				mm_por_peca[peca] = []
			(mm_por_peca[peca] as Array).append_array(instancias)
			for i in lista.size():
				lista[i]["mm_indice"] = i
				lista[i]["mm_instancias"] = instancias
	else:
		# modo individual: so p/ medir o antes/depois
		for p in colocadas:
			var no := _instanciar(p["peca"])
			no.position = posicao_peca(p["peca"], p["celula"], p["rot"])
			no.rotation_degrees = Vector3(0,
				_rot_visual(p["peca"], p["rot"]), 0)
			if PECAS[p["peca"]]["tipo"] in ["chao", "cultura", "prop"]:
				var pilha2: Array = [no]
				while not pilha2.is_empty():
					var n2: Node = pilha2.pop_back()
					for filho2 in n2.get_children():
						pilha2.append(filho2)
					if n2 is GeometryInstance3D:
						(n2 as GeometryInstance3D).cast_shadow = \
							GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			raiz_visuais.add_child(no)
			p["no"] = no
	_calcular_internas()
	_aplicar_alpha_telhado()
	_reconstruir_efeitos_interacao()

func _textura_fumaca() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a * 0.72))
	return ImageTexture.create_from_image(img)

func _reconstruir_efeitos_interacao() -> void:
	if raiz_efeitos_interacao == null:
		raiz_efeitos_interacao = Node3D.new()
		add_child(raiz_efeitos_interacao)
	for filho in raiz_efeitos_interacao.get_children():
		raiz_efeitos_interacao.remove_child(filho)
		filho.free()
	luzes_lanterna.clear()
	fumacas_forja.clear()
	tampas_bau.clear()
	# tampas dos baús colocados (nó individual, também no modo
	# individual de medição)
	for p in colocadas:
		if p["peca"] == "bau" and p.get("no"):
			var tampa := (p["no"] as Node).find_child(
				"tampa", true, false) as Node3D
			if tampa:
				tampas_bau[p["id"]] = tampa
				tampa.rotation.x = tampa_angulo \
					if p["id"] == bau_aberto_id else 0.0
	# luz contida: spot dirigido p/ dentro/down, sombra só na
	# lanterna interna prioritária (1 mapa de sombra; omni com
	# sombra explodia draw calls; cone + sombra não vaza parede)
	var candidatas: Array = []
	for p in colocadas:
		if p["peca"] in ["lanterna_parede", "lanterna_caminho", "forja"]:
			var prioridade := 2
			if p["peca"] == "lanterna_parede" and \
					celulas_internas.has(p["celula"]):
				prioridade = 0
			elif p["peca"] == "forja":
				prioridade = 1
			candidatas.append({"p": p, "prioridade": prioridade,
				"dist": posicao_peca(p["peca"], p["celula"], p["rot"]).distance_to(jogador.position) if jogador else 0.0})
	candidatas.sort_custom(func(a, b):
		if a["prioridade"] != b["prioridade"]:
			return a["prioridade"] < b["prioridade"]
		return a["dist"] < b["dist"])
	var sombras := 0
	for item in candidatas.slice(0, 10):
		var p: Dictionary = item["p"]
		var pos := posicao_peca(p["peca"], p["celula"], p["rot"])
		var base_yaw := Basis(Vector3.UP, deg_to_rad(p["rot"]))
		if p["peca"] == "forja":
			var omni := OmniLight3D.new()
			omni.light_color = Color(1.0, 0.52, 0.20)
			omni.omni_range = 3.4
			omni.omni_attenuation = 1.55
			omni.position = pos + base_yaw * Vector3(0, 0.78, 0.72)
			raiz_efeitos_interacao.add_child(omni)
			luzes_lanterna.append({"luz": omni, "tipo": "forja",
				"base": 0.85, "sombra": false, "id": p["id"]})
			var fumaca := GPUParticles3D.new()
			fumaca.amount = 30
			fumaca.lifetime = 3.1
			fumaca.local_coords = false
			fumaca.visibility_aabb = AABB(
				Vector3(-2, -0.5, -2), Vector3(4, 5, 4))
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.16
			pm.direction = Vector3(0.10, 1, 0.02)
			pm.spread = 13.0
			pm.initial_velocity_min = 0.42
			pm.initial_velocity_max = 0.78
			pm.gravity = Vector3(0.05, 0.16, 0)
			pm.damping_min = 0.08
			pm.damping_max = 0.18
			pm.scale_min = 0.55
			pm.scale_max = 1.05
			pm.color = Color(0.82, 0.84, 0.88, 0.30)
			fumaca.process_material = pm
			var quad := QuadMesh.new()
			quad.size = Vector2(0.98, 0.98)
			var qm := StandardMaterial3D.new()
			qm.albedo_texture = _textura_fumaca()
			qm.albedo_color = Color(0.82, 0.84, 0.88, 0.46)
			qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			qm.no_depth_test = false
			quad.material = qm
			fumaca.draw_pass_1 = quad
			fumaca.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fumaca.position = pos + base_yaw * Vector3(0, 2.68, -0.08)
			fumaca.amount_ratio = fumaca_forja_intensidade
			raiz_efeitos_interacao.add_child(fumaca)
			fumacas_forja[p["id"]] = fumaca
			continue
		var parede: bool = p["peca"] == "lanterna_parede"
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.68, 0.34)
		spot.spot_range = 5.2 if parede else 5.8
		spot.spot_angle = 66.0 if parede else 56.0
		spot.spot_attenuation = 1.35
		var local_luz := Vector3(0, -0.12, 0.52) if parede \
			else Vector3(0, 1.78, 0.50)
		spot.position = pos + base_yaw * local_luz
		raiz_efeitos_interacao.add_child(spot)
		var alvo_local := Vector3(0, -1.55, 3.4) if parede \
			else Vector3(0, -1.9, 0.85)
		spot.look_at(pos + base_yaw * alvo_local, Vector3.UP)
		var com_sombra := parede and sombras < 1 and \
			int(item["prioridade"]) == 0
		spot.shadow_enabled = com_sombra
		if com_sombra:
			sombras += 1
			spot.shadow_bias = 0.04
			spot.shadow_normal_bias = 0.03
		luzes_lanterna.append({"luz": spot,
			"tipo": "parede" if parede else "caminho",
			"base": 1.55 if parede else 1.35,
			"sombra": com_sombra, "id": p["id"],
			"direcao": -spot.global_transform.basis.z,
			"normal_parede": base_yaw * Vector3(0, 0, 1)})
	_atualizar_luzes_interacao(tempo_interacao)

func _atualizar_luzes_interacao(t: float) -> void:
	var n := _fator_noite()
	for item in luzes_lanterna:
		var luz := item["luz"] as Light3D
		if luz == null:
			continue
		var tremulacao := 1.0 + 0.035 * sin(t * 7.3 + float(item["id"]))
		if item["tipo"] == "forja":
			tremulacao = 1.0 + 0.10 * sin(t * 9.1) + \
				0.05 * sin(t * 23.7)
			luz.light_energy = float(item["base"]) * \
				(0.45 + 0.75 * n) * tremulacao * \
				(0.75 + 0.55 * fumaca_forja_intensidade)
		else:
			luz.light_energy = float(item["base"]) * \
				(0.16 + 0.94 * n) * tremulacao
			# sombra do cone so a noite (custo mobile contido)
			(luz as SpotLight3D).shadow_enabled = \
				bool(item["sombra"]) and n > 0.30
	for id in fumacas_forja:
		(fumacas_forja[id] as GPUParticles3D).amount_ratio = \
			clampf(fumaca_forja_intensidade, 0.08, 1.0)

func _poeira(pos: Vector3, cor: Color, qtd := 14) -> void:
	poeiras_geradas += 1
	var particulas := GPUParticles3D.new()
	particulas.amount = qtd
	particulas.lifetime = 0.65
	particulas.one_shot = true
	particulas.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 55.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.9
	pm.gravity = Vector3(0, -1.6, 0)
	pm.scale_min = 0.10
	pm.scale_max = 0.22
	pm.color = cor
	particulas.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var qm := StandardMaterial3D.new()
	qm.albedo_color = cor
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	particulas.draw_pass_1 = quad
	particulas.position = pos
	add_child(particulas)
	particulas.emitting = true
	get_tree().create_timer(1.0).timeout.connect(particulas.queue_free)

func _gerar_sons() -> void:
	# sons placeholder sintetizados, sem assets externos
	var taxa := 22050
	var receitas := {
		"madeira": [0.16, 165.0, 0.55],
		"pedra": [0.20, 92.0, 0.75],
		"demolir": [0.34, 64.0, 0.68],
		"invalido": [0.12, 130.0, 0.35],
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for nome in receitas:
		var dur: float = receitas[nome][0]
		var freq: float = receitas[nome][1]
		var vol: float = receitas[nome][2]
		var n := int(dur * taxa)
		var dados := PackedByteArray()
		dados.resize(n * 2)
		var pico := 0.0
		for i in n:
			var t := float(i) / taxa
			var env := exp(-t * (16.0 if nome != "demolir" else 8.0))
			var onda := sin(TAU * freq * t) * 0.75 + \
				sin(TAU * freq * 2.7 * t) * 0.25
			var ruido := rng.randf_range(-1.0, 1.0) * \
				(0.55 if nome == "demolir" else 0.22)
			var v := clampf((onda + ruido) * env * vol, -1.0, 1.0)
			pico = maxf(pico, absf(v))
			dados.encode_s16(i * 2, int(v * 32767.0))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = taxa
		stream.data = dados
		sons[nome] = {"stream": stream, "pico": pico,
			"amostras": n}
	for i in 4:
		var tocador := AudioStreamPlayer.new()
		add_child(tocador)
		tocadores.append(tocador)

func _tocar_som(nome: String) -> void:
	# Fase 4: madeira/pedra/demolir sao os eventos CC0
	# bloco_madeira/bloco_pedra; "invalido" fica no
	# sintetizador legado (sem evento equivalente).
	ultimo_som = nome
	match nome:
		"madeira":
			_som_evento("bloco_madeira")
			return
		"pedra":
			_som_evento("bloco_pedra")
			return
		"demolir":
			_som_evento("bloco_pedra", -3.0)
			return
	if sons.is_empty():
		_gerar_sons()
	for tocador in tocadores:
		if not tocador.playing:
			tocador.stream = sons[nome]["stream"]
			tocador.bus = "SFX"
			tocador.play()
			return

func _process(delta: float) -> void:
	if not _montada:
		return
	tempo_interacao += delta
	if ovelhas != null and not auditando:
		ovelhas.passo(delta)
	if corvo_pet != null and not auditando:
		# Segue no lote; dentro da casa construida espera
		# pousado la fora (dentro_de_casa do telhado alpha).
		corvo_pet.passo(delta, dentro_de_casa,
			hora_dia >= 18.2 or hora_dia < 6.2)
	if banner_t > 0.0:
		banner_t -= delta
		if banner_t <= 0.0 and hud_banner:
			hud_banner.visible = false
	if not auditando:
		hora_dia += delta * (11.0 / 660.0)
		if hora_dia >= 24.0:
			hora_dia -= 24.0
			dia += 1
			_virar_dia()
		_aplicar_horario_visual()
		var audio := _audio()
		if audio != null:
			audio.definir_zona("fazenda", hora_dia)
		_autosave_t += delta
		if _autosave_t >= 60.0:
			_autosave_t = 0.0
			_gravar()
	if jogador and dormindo_fase != "" and jogador.has_method("move"):
		# climb/lie/wake reais do Nino sao conduzidos por move()
		jogador.move(Vector2.ZERO, delta)
		if dormindo_fase == "subindo" and jogador.has_method("is_sleeping") and jogador.is_sleeping():
			dormindo_fase = "dormindo"
			fade_direcao = 1.0
		elif dormindo_fase == "acordando" and jogador.has_method("is_lying") and not jogador.is_lying():
			dormindo_fase = ""
			estado_interacao = ""
			jogador.position.y = _altura_chao(jogador.position)
			_atualizar_prompt()
	if cam and jogador and not modo_construcao:
		cam_alvo = cam_alvo.lerp(jogador.position + Vector3(0, 0.9, 0), minf(1.0, delta * 5.5))
		if not auditando:
			_camera_contexto_passo(delta)
		_aplicar_camera()
	if _sombra_blob and jogador:
		_sombra_blob.position = jogador.position + Vector3(0, 0.04, 0)
	_culling_t += delta
	if _culling_t >= 0.25:
		_culling_t = 0.0
		_aplicar_culling_quadrantes()
		_atualizar_hud()
	_atualizar_transicao_interacao(delta)
	_aplicar_respiracao()
	# tampa do baú aberto / fechando
	tampa_angulo = move_toward(tampa_angulo, tampa_alvo,
		delta * 3.4)
	for id in tampas_bau:
		(tampas_bau[id] as Node3D).rotation.x = \
			tampa_angulo if id == bau_aberto_id else \
			move_toward((tampas_bau[id] as Node3D).rotation.x,
				0.0, delta * 3.4)
	# fumaça da forja: forte em uso, fio fino em repouso
	var alvo_fumaca := 0.22
	if painel_aberto == "forja":
		alvo_fumaca = 0.62
	fumaca_forja_intensidade = move_toward(
		fumaca_forja_intensidade, alvo_fumaca, delta * 0.16)
	_atualizar_luzes_interacao(tempo_interacao)
	# telhado some/fade com o personagem no interior fechado
	dentro_de_casa = celulas_internas.has(_celula_jogador())
	var alvo_alpha := 0.94 if dentro_de_casa else 0.0
	if absf(telhado_alpha - alvo_alpha) > 0.001:
		telhado_alpha = move_toward(telhado_alpha, alvo_alpha,
			delta * 2.2)
		_aplicar_alpha_telhado()
	if fade_direcao != 0.0:
		fade_alpha = clampf(fade_alpha + fade_direcao * delta * 1.35,
			0.0, 1.0)
		fade_maximo_dormir = maxf(fade_maximo_dormir, fade_alpha)
		if fade_alpha >= 1.0 and fade_direcao > 0.0:
			if not dormir_aplicado:
				dormir_aplicado = true
				if hora_dia >= 12.0:
					dia += 1
					_virar_dia()
				hora_dia = 6.5
				energia = 100
				vida = minf(100.0, vida + 25.0)
				_aplicar_horario_visual(true)
				_atualizar_hud()
				_gravar()
			fade_direcao = -0.62
		elif fade_alpha <= 0.0 and fade_direcao < 0.0:
			fade_direcao = 0.0
		if fade_dormir:
			fade_dormir.color = Color(0, 0, 0, fade_alpha)
	_atualizar_prompt()
	if animacoes.is_empty():
		return
	var restantes: Array = []
	for anim in animacoes:
		anim["t"] += delta
		var k: float = clampf(anim["t"] / anim["dur"], 0.0, 1.0)
		# assentamento: cai 0,22 m e quica leve na escala
		var dy := 0.22 * (1.0 - k) * (1.0 - k)
		var escala := 1.0 + 0.10 * sin(k * PI) * (1.0 - k)
		for p in colocadas:
			if p["id"] != anim["id"]:
				continue
			if usar_multimesh and p.has("mm_instancias"):
				for mmi in p["mm_instancias"]:
					mmi.multimesh.set_instance_transform(
						p["mm_indice"],
						_transform_peca(p, escala, dy))
			elif p["no"]:
				(p["no"] as Node3D).scale = Vector3.ONE * escala
				(p["no"] as Node3D).position.y = \
					posicao_peca(p["peca"], p["celula"], p["rot"]).y + dy
		if k < 1.0:
			restantes.append(anim)
		else:
			for p in colocadas:
				if p["id"] == anim["id"] and usar_multimesh and \
						p.has("mm_instancias"):
					for mmi in p["mm_instancias"]:
						mmi.multimesh.set_instance_transform(
							p["mm_indice"], _transform_peca(p))
	animacoes = restantes

func _mat_simples(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


func _decor(peca: String, pos: Vector3, rot_graus: float,
		colisao := Vector3.ZERO) -> Node3D:
	var no := _instanciar(peca)
	no.position = pos
	no.rotation_degrees = Vector3(0, rot_graus, 0)
	add_child(no)
	if colisao != Vector3.ZERO:
		_caixa_colisao(no, colisao, Vector3(0, colisao.y * 0.5, 0))
	return no


func _montar_cena() -> void:
	# Ceu/luz coerentes com vilarejo/floresta/mina: mesmo
	# shader skybox_vilarejo, paleta pelo relogio do jogo.
	var ambiente := WorldEnvironment.new()
	ambiente_ref = ambiente
	var env := Environment.new()
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = load("res://shaders/skybox_vilarejo.gdshader")
	var ceu := Sky.new()
	ceu.sky_material = _ceu_mat
	ceu.radiance_size = Sky.RADIANCE_SIZE_64
	ceu.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.80)
	env.ambient_light_energy = 0.42
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.12
	env.glow_strength = 0.85
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.92
	env.fog_enabled = true
	env.fog_mode = 1
	env.fog_light_color = Color(0.66, 0.78, 0.82)
	env.fog_light_energy = 0.85
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 88.0
	env.fog_sky_affect = 0.3
	ambiente.environment = env
	add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol_ref = sol
	sol.rotation_degrees = Vector3(-50, -34, 0)
	sol.light_energy = 0.95
	sol.light_color = Color(1, 0.96, 0.9)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 1.2
	sol.shadow_blur = 1.4
	sol.shadow_opacity = 0.92
	add_child(sol)
	rim_ref = DirectionalLight3D.new()
	rim_ref.light_color = Color(0.62, 0.76, 1.0)
	rim_ref.light_energy = 0.55
	rim_ref.shadow_enabled = false
	rim_ref.visible = false
	rim_ref.position = Vector3(-12, 9, -10)
	add_child(rim_ref)
	rim_ref.look_at(Vector3(0, 1.2, 0), Vector3.UP)
	# entorno caminhavel (grama simples fora do lote diorama)
	var entorno := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(90, 90)
	plano.material = _mat_simples(Color(0.34, 0.52, 0.26))
	entorno.mesh = plano
	entorno.position.y = -0.24
	entorno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(entorno)
	var lote := _instanciar("lote_diorama")
	add_child(lote)
	# topo fatiado: 140 celulas de grama 2x2 em 1 MultiMesh
	for parte in _malhas_da_peca("celula_grama"):
		var mm_chao := MultiMesh.new()
		mm_chao.transform_format = MultiMesh.TRANSFORM_3D
		mm_chao.use_colors = true
		mm_chao.mesh = parte["mesh"]
		mm_chao.instance_count = COLS * ROWS
		var tons := [0.97, 1.0, 1.03, 0.99]
		for ix in COLS:
			for iz in ROWS:
				var i := ix * ROWS + iz
				var rot := ((ix * 3 + iz * 5 + (ix + iz) % 3) % 4) * 90
				mm_chao.set_instance_transform(i, Transform3D(
					Basis(Vector3.UP, deg_to_rad(rot)),
					Vector3(-13 + 2 * ix, 0, -9 + 2 * iz)))
				var tom: float = tons[(ix * 7 + iz * 11) % 4]
				mm_chao.set_instance_color(i, Color(tom, tom, tom))
		var mmi_chao := MultiMeshInstance3D.new()
		mmi_chao.multimesh = mm_chao
		mmi_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi_chao)
	# grade 2 m (so no modo construir)
	var mat_grade := StandardMaterial3D.new()
	mat_grade.albedo_color = Color(1, 1, 1, 0.16)
	mat_grade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_grade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var grade_mm := MultiMesh.new()
	grade_mm.transform_format = MultiMesh.TRANSFORM_3D
	var linha_mesh := BoxMesh.new()
	linha_mesh.size = Vector3(1, 0.012, 1)
	linha_mesh.material = mat_grade
	grade_mm.mesh = linha_mesh
	grade_mm.instance_count = COLS + ROWS + 2
	var gi := 0
	for i in range(COLS + 1):
		grade_mm.set_instance_transform(gi, Transform3D(
			Basis.from_scale(Vector3(0.04, 1, 20)),
			Vector3(-14 + 2 * i, 0.012, 0)))
		gi += 1
	for i in range(ROWS + 1):
		grade_mm.set_instance_transform(gi, Transform3D(
			Basis.from_scale(Vector3(28, 1, 0.04)),
			Vector3(0, 0.012, -10 + 2 * i)))
		gi += 1
	grade_mmi = MultiMeshInstance3D.new()
	grade_mmi.multimesh = grade_mm
	grade_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grade_mmi.visible = false
	add_child(grade_mmi)
	destaque = MeshInstance3D.new()
	var dq := BoxMesh.new()
	dq.size = Vector3(1.96, 0.03, 1.96)
	destaque.mesh = dq
	destaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	destaque.visible = false
	add_child(destaque)
	# entrada sul: caminho + placa FAZENDA (sem objetivo)
	_decor("caminho_terra", Vector3(1, 0, 11), 0)
	_decor("caminho_terra", Vector3(1, 0, 13), 90)
	var poste := MeshInstance3D.new()
	var poste_mesh := CylinderMesh.new()
	poste_mesh.top_radius = 0.09
	poste_mesh.bottom_radius = 0.11
	poste_mesh.height = 2.2
	poste_mesh.material = _mat_simples(Color(0.36, 0.24, 0.14))
	poste.mesh = poste_mesh
	poste.position = Vector3(3.4, 1.1, 11.6)
	add_child(poste)
	var tabua := MeshInstance3D.new()
	var tabua_mesh := BoxMesh.new()
	tabua_mesh.size = Vector3(2.0, 0.55, 0.09)
	tabua_mesh.material = _mat_simples(Color(0.55, 0.38, 0.22))
	tabua.mesh = tabua_mesh
	tabua.position = Vector3(3.4, 1.95, 11.6)
	tabua.rotation_degrees.y = -18.0
	add_child(tabua)
	var placa := Label3D.new()
	placa.text = "FAZENDA"
	placa.font = FontesLume.titulo()
	placa.font_size = 96
	placa.pixel_size = 0.006
	placa.modulate = Color(1.0, 0.94, 0.80)
	placa.outline_size = 16
	placa.outline_modulate = Color(0.16, 0.10, 0.05)
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.position = Vector3(3.4, 2.75, 11.6)
	add_child(placa)
	# arvores de lenha do entorno (madeira real, U p/ cortar)
	var pos_arvores := [Vector3(-16, 0, -8), Vector3(-16, 0, 0),
		Vector3(-16, 0, 8), Vector3(16, 0, -8), Vector3(16, 0, 0),
		Vector3(16, 0, 8), Vector3(-8, 0, -12.5), Vector3(8, 0, -12.5)]
	for i in pos_arvores.size():
		var no_arv := _decor("arvore_pequena", pos_arvores[i],
			float(i * 47 % 360), Vector3(0.8, 2.4, 0.8))
		arvores_lenha.append({"id": i, "pos": pos_arvores[i],
			"no": no_arv, "golpes": 3})
	# recursos iniciais do lote abandonado (1x, sem deadlock)
	var defs_iniciais := [
		["lenha_1", "madeira", Vector3(-12.5, 0, 11.5), "barris_caixotes"],
		["lenha_2", "madeira", Vector3(13.5, 0, 11.5), "barris_caixotes"],
		["lenha_3", "madeira", Vector3(-15.5, 0, -11.5), "fardo_feno"],
		["pedra_1", "pedra", Vector3(12.5, 0, -11.5), "rocha_comum_a"],
		["pedra_2", "pedra", Vector3(-15.5, 0, 4), "rocha_comum_a"],
		["pedra_3", "pedra", Vector3(15.5, 0, -4), "rocha_comum_a"]]
	for def in defs_iniciais:
		var no_r := _decor(String(def[3]), def[2], 20.0,
			Vector3(1.2, 1.2, 1.2))
		recursos_iniciais.append({"id": def[0], "tipo": def[1],
			"pos": def[2], "no": no_r, "coletado": false})
	# Nino REAL de producao (escala 1,3, modo externo)
	var cena_nino := load("res://scenes/nino.tscn") as PackedScene
	jogador = cena_nino.instantiate() as CharacterBody3D
	jogador.name = "Nino"
	jogador.scale = Vector3.ONE * 1.3
	jogador.position = ENTRADA_LOTE
	jogador.rotation_degrees.y = 180.0
	jogador.floor_snap_length = 0.4
	add_child(jogador)
	visual_jogador = jogador
	if jogador.has_method("comecar_de_pe_externo"):
		jogador.comecar_de_pe_externo()
	jogador.set("move_direction", Vector3.ZERO)
	jogador.set("is_running", false)
	_guardar_pose_base()
	var pilha_s: Array = [jogador]
	while not pilha_s.is_empty():
		var ns: Node = pilha_s.pop_back()
		for f in ns.get_children():
			pilha_s.append(f)
		if ns is MeshInstance3D:
			(ns as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra_blob = MeshInstance3D.new()
	var disco_b := CylinderMesh.new()
	disco_b.top_radius = 0.55
	disco_b.bottom_radius = 0.55
	disco_b.height = 0.02
	disco_b.radial_segments = 24
	var mat_blob := StandardMaterial3D.new()
	mat_blob.albedo_color = Color(0.05, 0.04, 0.03, 0.38)
	mat_blob.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_blob.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disco_b.material = mat_blob
	_sombra_blob.mesh = disco_b
	_sombra_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sombra_blob)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 15.2
	cam.far = 110.0
	add_child(cam)
	cam_alvo = jogador.position + Vector3(0, 0.9, 0)
	_aplicar_camera()
	cam.current = true
	_gerar_sons()
	_montar_cobertor()
	_aplicar_horario_visual(true)


func _montar_cobertor() -> void:
	# cobertor dedicado da pose deitada: cresce da cintura ao
	# pe da cama e tem drapeado sobre a pezeira (esconde o
	# excesso de comprimento do personagem toy na celula de 2 m)
	cobertor_interacao = Node3D.new()
	cobertor_interacao.visible = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.16, 0.13)
	mat.roughness = 0.92
	var mat_dobra := StandardMaterial3D.new()
	mat_dobra.albedo_color = Color(0.92, 0.78, 0.55)
	mat_dobra.roughness = 0.95
	var topo := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.18, 0.17, 1.20)
	caixa.material = mat
	topo.mesh = caixa
	topo.position = Vector3(0.50, 0.96, 0)
	topo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cobertor_interacao.add_child(topo)
	var dobra := MeshInstance3D.new()
	var caixa_dobra := BoxMesh.new()
	caixa_dobra.size = Vector3(0.18, 0.20, 1.22)
	caixa_dobra.material = mat_dobra
	dobra.mesh = caixa_dobra
	dobra.position = Vector3(-0.02, 0.98, 0)
	dobra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cobertor_interacao.add_child(dobra)
	var drapeado := MeshInstance3D.new()
	var caixa_drapeado := BoxMesh.new()
	caixa_drapeado.size = Vector3(0.16, 0.62, 1.08)
	caixa_drapeado.material = mat
	drapeado.mesh = caixa_drapeado
	drapeado.position = Vector3(1.08, 0.58, 0)
	drapeado.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cobertor_interacao.add_child(drapeado)
	add_child(cobertor_interacao)

func _fator_noite() -> float:
	var h := fmod(hora_dia, 24.0)
	if h >= 18.6 or h < 5.8:
		return 1.0
	if h >= 17.8:
		return smoothstep(17.8, 18.6, h)
	if h < 6.6:
		return 1.0 - smoothstep(5.8, 6.6, h)
	return 0.0


func _aplicar_horario_visual(forcar := false) -> void:
	if ambiente_ref == null or sol_ref == null:
		return
	var h := fmod(hora_dia, 24.0)
	var periodo := "dia"
	if h >= 18.6 or h < 5.8:
		periodo = "noite"
	elif h >= 17.3 and h < 18.6:
		periodo = "entardecer"
	if periodo != _periodo_atual or forcar:
		_periodo_atual = periodo
		var env := ambiente_ref.environment
		if periodo == "noite":
			env.ambient_light_color = Color(0.32, 0.40, 0.58)
			env.ambient_light_energy = 0.30
			env.fog_light_color = Color(0.07, 0.12, 0.24)
			sol_ref.light_energy = 0.16
			sol_ref.light_color = Color(0.6, 0.7, 1.0)
			if rim_ref: rim_ref.visible = true
		elif periodo == "entardecer":
			env.ambient_light_color = Color(0.82, 0.60, 0.58)
			env.ambient_light_energy = 0.32
			env.fog_light_color = Color(0.72, 0.46, 0.42)
			sol_ref.light_energy = 1.0
			sol_ref.light_color = Color(1.0, 0.62, 0.38)
			if rim_ref: rim_ref.visible = false
		else:
			env.ambient_light_color = Color(0.72, 0.74, 0.80)
			env.ambient_light_energy = 0.42
			env.fog_light_color = Color(0.66, 0.78, 0.82)
			sol_ref.light_energy = 0.95
			sol_ref.light_color = Color(1, 0.96, 0.9)
			if rim_ref: rim_ref.visible = false
	if _ceu_mat != null:
		var f := _fator_noite()
		var quente := 0.0
		if h >= 17.3 and h < 18.8:
			quente = sin(PI * clampf((h - 17.3) / 1.5, 0.0, 1.0))
		elif h >= 5.5 and h < 7.0:
			quente = sin(PI * clampf((h - 5.5) / 1.5, 0.0, 1.0))
		var topo := Color(0.30, 0.55, 0.85).lerp(Color(0.03, 0.07, 0.18), f).lerp(Color(0.42, 0.36, 0.62), quente * 0.45)
		var horizonte := Color(0.78, 0.88, 0.94).lerp(Color(0.10, 0.18, 0.32), f).lerp(Color(0.98, 0.58, 0.34), quente * 0.65)
		var tam := get_viewport().get_visible_rect().size
		if tam.x >= 1.0 and tam.y >= 1.0:
			_ceu_mat.set_shader_parameter("inv_resolucao", Vector2(1.0 / tam.x, 1.0 / tam.y))
			_ceu_mat.set_shader_parameter("aspeto", tam.x / tam.y)
		_ceu_mat.set_shader_parameter("cor_topo", topo)
		_ceu_mat.set_shader_parameter("cor_meio", topo.lerp(horizonte, 0.55))
		_ceu_mat.set_shader_parameter("cor_horizonte", horizonte)
		_ceu_mat.set_shader_parameter("cor_chao", Color(0.70, 0.80, 0.82).lerp(Color(0.08, 0.14, 0.24), f))
		_ceu_mat.set_shader_parameter("cor_nevoa", ambiente_ref.environment.fog_light_color)
		_ceu_mat.set_shader_parameter("cor_sol", Color(1.0, 0.86, 0.56).lerp(Color(1.0, 0.50, 0.24), quente))
		_ceu_mat.set_shader_parameter("fator_noite", f)
		_ceu_mat.set_shader_parameter("fator_quente", quente)
		_ceu_mat.set_shader_parameter("nublado", 0.0)
		_ceu_mat.set_shader_parameter("cobertura_nuvem", lerpf(0.48, 0.22, f))
		var t_sol := clampf((h - 6.0) / 12.0, 0.0, 1.0)
		_ceu_mat.set_shader_parameter("pos_sol", Vector2(lerpf(0.21, 0.12, t_sol), 0.09 + t_sol * t_sol * 0.15))
		_ceu_mat.set_shader_parameter("sol_visivel", clampf(1.0 - f * 1.7, 0.0, 1.0) * clampf((18.9 - h) / 0.9, 0.0, 1.0))
		var t_lua := clampf((h - 18.0) / 12.0, 0.0, 1.0)
		_ceu_mat.set_shader_parameter("pos_lua", Vector2(lerpf(0.74, 0.88, t_lua), 0.17 - sin(t_lua * PI) * 0.07))
		_ceu_mat.set_shader_parameter("lua_visivel", smoothstep(0.15, 0.65, f))
		_ceu_mat.set_shader_parameter("tempo", fmod(Time.get_ticks_msec() / 1000.0, 3600.0))
	Visuais.aplicar_grading(ambiente_ref.environment,
		"fazenda", hora_dia)
	if visuais != null:
		visuais.atualizar_hora(hora_dia)
	_atualizar_luzes_interacao(tempo_interacao)


func _aplicar_camera() -> void:
	cam.position = cam_alvo + cam_desloc \
		+ (visuais.deslocamento_shake() \
		if visuais != null else Vector3.ZERO)
	cam.look_at(cam_alvo, Vector3.UP)


func _camera_contexto_atual() -> String:
	# Interior da casa construida = mesma deteccao do
	# telhado que some (celulas_internas); lote aberto 15,2.
	if jogador != null:
		dentro_de_casa = celulas_internas.has(
			_celula_jogador())
	return "casa_construida" if dentro_de_casa else "aberto"


func _camera_contexto_passo(delta: float) -> void:
	# No modo construcao quem manda no size e o jogador
	# (pinca 11-30 m): o contexto nao mexe. Fora dele,
	# aproxima/restaura com ease-out lento, sem corte —
	# incluindo o regresso do zoom da construcao.
	if cam == null or modo_construcao:
		return
	camera_contexto = _camera_contexto_atual()
	cam.size = CameraContexto.passo(cam.size,
		CameraContexto.tamanho_alvo(camera_contexto), delta)

func _botao_hud(texto: String, ancora: int, esq: float,
		topo: float, dir: float, baixo: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.set_anchors_preset(ancora)
	b.offset_left = esq
	b.offset_top = topo
	b.offset_right = dir
	b.offset_bottom = baixo
	b.add_theme_font_override("font", FontesLume.texto())
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84))
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.15, 0.13, 0.11, 0.82)
	estilo.border_color = Color(0.85, 0.68, 0.38, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", estilo)
	b.add_theme_stylebox_override("hover", estilo)
	b.add_theme_stylebox_override("pressed", estilo)
	_hud_camada.add_child(b)
	return b


func _banner(texto: String, duracao := 3.2) -> void:
	if hud_banner_rotulo == null:
		return
	hud_banner_rotulo.text = texto
	hud_banner.visible = false
	banner_t = duracao
	if hud_enxuto != null:
		hud_enxuto.banner(texto, duracao)


func _definir_modo_construcao(ativo: bool) -> void:
	modo_construcao = ativo
	if grade_mmi: grade_mmi.visible = ativo
	if destaque: destaque.visible = ativo
	if rolagem_catalogo: rolagem_catalogo.visible = ativo
	if barra_construcao: barra_construcao.visible = ativo
	if botao_catalogo_ref: botao_catalogo_ref.visible = ativo
	for b in botoes_andar:
		(b as Button).visible = not ativo
	if base_joy_ref: base_joy_ref.visible = false
	if hud_enxuto != null:
		hud_enxuto.joystick_visivel(not ativo)
		hud_enxuto._placa.visible = not ativo
		hud_enxuto._botao_menu.visible = not ativo
	if ativo:
		cam_alvo = Vector3(0, 0.6, 0)
		cam.size = 23.0
		_aplicar_camera()
		_atualizar_fantasma()
	else:
		if fantasma: fantasma.visible = false
		# Sem salto de size: _camera_contexto_passo devolve
		# o zoom da construcao ao contexto (aberto/interior)
		# com easing, em vez do corte antigo p/ 15,2.
		_joystick = Vector2.ZERO
	_atualizar_hud()
	_atualizar_prompt()


func _montar_hud() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 12
	_hud_camada = camada
	add_child(camada)
	# painel vida/energia (HUD real, como mina/floresta)
	var painel := PanelContainer.new()
	hud_painel_vida = painel
	painel.position = Vector2(24, 24)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.14, 0.12, 0.10, 0.85)
	estilo.border_color = Color(0.85, 0.68, 0.38, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	estilo.set_content_margin_all(14)
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)
	painel.visible = false  # HUD enxuto substitui o painel
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)
	hud_vida_rotulo = Label.new()
	hud_vida_rotulo.add_theme_font_override("font", FontesLume.texto())
	hud_vida_rotulo.add_theme_font_size_override("font_size", 26)
	hud_vida_rotulo.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	caixa.add_child(hud_vida_rotulo)
	for par in [["vida", Color(0.72, 0.2, 0.16)], ["energia", Color(0.35, 0.62, 0.38)]]:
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
		if par[0] == "vida": hud_vida_fill = fill
		else: hud_energia_fill = fill
	hud_info_rotulo = Label.new()
	hud_info_rotulo.add_theme_font_override("font", FontesLume.texto())
	hud_info_rotulo.add_theme_font_size_override("font_size", 22)
	hud_info_rotulo.add_theme_color_override("font_color", Color(0.92, 0.89, 0.78))
	caixa.add_child(hud_info_rotulo)
	var ajuda := Label.new()
	ajuda.text = ""  # sem dicas de teclado no HUD de toque
	ajuda.custom_minimum_size = Vector2(360, 0)
	ajuda.add_theme_font_override("font", FontesLume.texto())
	ajuda.add_theme_font_size_override("font_size", 20)
	ajuda.add_theme_color_override("font_color", Color(0.85, 0.84, 0.74, 0.9))
	caixa.add_child(ajuda)
	rotulo_topo = Label.new()
	rotulo_topo.visible = false
	camada.add_child(rotulo_topo)
	rotulo_estado = Label.new()
	_aplicar_fonte(rotulo_estado, fonte_corpo, 21, Color(1, 1, 1))
	rotulo_estado.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	rotulo_estado.add_theme_constant_override("shadow_offset_x", 2)
	rotulo_estado.add_theme_constant_override("shadow_offset_y", 2)
	rotulo_estado.position = Vector2(272, 52)
	rotulo_estado.visible = false
	camada.add_child(rotulo_estado)
	hud_banner = PanelContainer.new()
	hud_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_banner.offset_left = -340
	hud_banner.offset_right = 340
	hud_banner.offset_top = 96
	hud_banner.offset_bottom = 164
	var estilo_b := StyleBoxFlat.new()
	estilo_b.bg_color = Color(0.35, 0.28, 0.12, 0.9)
	estilo_b.border_color = Color(0.98, 0.76, 0.36, 0.95)
	estilo_b.set_border_width_all(2)
	estilo_b.set_corner_radius_all(14)
	hud_banner.add_theme_stylebox_override("panel", estilo_b)
	hud_banner_rotulo = Label.new()
	hud_banner_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_banner_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_banner_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_banner_rotulo.add_theme_font_override("font", FontesLume.texto())
	hud_banner_rotulo.add_theme_font_size_override("font_size", 28)
	hud_banner_rotulo.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	hud_banner.add_child(hud_banner_rotulo)
	hud_banner.visible = false
	camada.add_child(hud_banner)
	_rotulo_moedas = Label.new()
	_rotulo_moedas.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_rotulo_moedas.offset_left = -340
	_rotulo_moedas.offset_top = 20
	_rotulo_moedas.offset_right = -24
	_rotulo_moedas.offset_bottom = 56
	_rotulo_moedas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rotulo_moedas.add_theme_font_override("font", FontesLume.texto())
	_rotulo_moedas.add_theme_font_size_override("font_size", 26)
	_rotulo_moedas.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66))
	_rotulo_moedas.visible = false
	camada.add_child(_rotulo_moedas)
	_rotulo_relogio = Label.new()
	_rotulo_relogio.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_rotulo_relogio.offset_left = -340
	_rotulo_relogio.offset_top = 58
	_rotulo_relogio.offset_right = -24
	_rotulo_relogio.offset_bottom = 92
	_rotulo_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rotulo_relogio.add_theme_font_override("font", FontesLume.texto())
	_rotulo_relogio.add_theme_font_size_override("font_size", 24)
	_rotulo_relogio.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
	_rotulo_relogio.visible = false
	camada.add_child(_rotulo_relogio)
	# joystick + botoes do modo andar
	base_joy_ref = Panel.new()
	base_joy_ref.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	base_joy_ref.offset_left = 36
	base_joy_ref.offset_top = -196
	base_joy_ref.offset_right = 196
	base_joy_ref.offset_bottom = -36
	var estilo_joy := StyleBoxFlat.new()
	estilo_joy.bg_color = Color(0.12, 0.10, 0.09, 0.45)
	estilo_joy.border_color = Color(0.85, 0.68, 0.38, 0.55)
	estilo_joy.set_border_width_all(2)
	estilo_joy.set_corner_radius_all(80)
	base_joy_ref.add_theme_stylebox_override("panel", estilo_joy)
	base_joy_ref.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_joy_ref.visible = false  # joystick do hud_enxuto
	camada.add_child(base_joy_ref)
	var b_construir := _botao_hud("Construir", Control.PRESET_BOTTOM_RIGHT, -264, -196, -24, -124)
	b_construir.icon = IconesHud.icone("construir")  # dedicado (HUD 1-3)
	b_construir.pressed.connect(func() -> void: _definir_modo_construcao(true))
	var b_cortar := _botao_hud("Cortar", Control.PRESET_BOTTOM_RIGHT, -504, -196, -284, -124)
	b_cortar.icon = IconesHud.icone("cortar")
	b_cortar.pressed.connect(func() -> void: _mostrar_resultado(cortar_lenha()))
	var b_voltar := _botao_hud("Vilarejo", Control.PRESET_BOTTOM_RIGHT, -264, -112, -24, -40)
	b_voltar.icon = IconesHud.icone("cancelar")
	b_voltar.pressed.connect(func() -> void: _voltar_vilarejo())
	botoes_andar = [b_construir, b_cortar, b_voltar]
	_b_construir = b_construir
	_b_cortar = b_cortar
	_b_voltar_hud = b_voltar
	# catalogo + barra do modo construir (previa)
	var botao_catalogo := Button.new()
	botao_catalogo_ref = botao_catalogo
	botao_catalogo.text = "Peças"
	botao_catalogo.custom_minimum_size = Vector2(150, 56)
	botao_catalogo.add_theme_font_size_override("font_size", 22)
	botao_catalogo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	botao_catalogo.offset_left = -162
	botao_catalogo.offset_right = -8
	botao_catalogo.offset_top = 96
	botao_catalogo.offset_bottom = 152
	botao_catalogo.pressed.connect(func() -> void:
		rolagem_catalogo.visible = not rolagem_catalogo.visible)
	camada.add_child(botao_catalogo)
	var rolagem := ScrollContainer.new()
	rolagem_catalogo = rolagem
	rolagem.position = Vector2(8, 240)
	rolagem.size = Vector2(252, 440)
	camada.add_child(rolagem)
	var lista := VBoxContainer.new()
	rolagem.add_child(lista)
	var cat_atual := ""
	for peca in ORDEM_CATALOGO:
		if PECAS[peca]["cat"] != cat_atual:
			cat_atual = PECAS[peca]["cat"]
			var titulo := Label.new()
			titulo.text = "— " + cat_atual + " —"
			titulo.add_theme_font_size_override("font_size", 18)
			lista.add_child(titulo)
		var botao := Button.new()
		var custo: Array = PECAS[peca]["custo"]
		botao.text = "%s  (%dM %dP)" % [PECAS[peca]["nome"], custo[0], custo[1]]
		botao.custom_minimum_size = Vector2(238, 48)
		botao.add_theme_font_size_override("font_size", 19)
		var peca_capturada: String = peca
		botao.pressed.connect(func() -> void:
			selecionada = peca_capturada
			_atualizar_fantasma())
		lista.add_child(botao)
	var barra := HBoxContainer.new()
	barra_construcao = barra
	barra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	barra.offset_top = -84
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	camada.add_child(barra)
	for acao in [["Girar", func() -> void: girar()],
			["Colocar", func() -> void:
				_mostrar_resultado(colocar(selecionada, cursor, rotacao))],
			["Demolir", func() -> void:
				_mostrar_resultado(demolir_em(cursor))],
			["Desfazer", func() -> void:
				_mostrar_resultado(desfazer())],
			["Fechar", func() -> void:
				_definir_modo_construcao(false)]]:
		var b := Button.new()
		b.text = acao[0]
		b.custom_minimum_size = Vector2(178, 76)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(acao[1])
		barra.add_child(b)
	_montar_hud_interacao(camada)
	# HUD enxuto por cima (placa/menu/transitorios/joystick);
	# paineis de interacao e catalogo ficam por baixo do menu
	# mas acima do mundo, como antes.
	hud_enxuto = HudEnxuto.new()
	hud_enxuto.name = "HudEnxuto"
	camada.add_child(hud_enxuto)
	hud_enxuto.setup("Fazenda")
	banner_zona = BannerZona.new()
	banner_zona.name = "BannerZona"
	camada.add_child(banner_zona)
	hud_enxuto.criar_joystick()
	hud_enxuto.menu_mochila.connect(_abrir_mochila_hud)
	hud_enxuto.menu_config.connect(func() -> void:
		hud_enxuto.abrir_config())
	hud_enxuto.item_tocado.connect(_item_hud_tocado)
	hud_enxuto.vestuario_tocado.connect(_vestuario_hud_tocado)
	_atualizar_hud()


func _mostrar_resultado(r: Dictionary) -> void:
	if r.get("ok", false):
		rotulo_estado.text = "OK"
		if r.has("banner"):
			_banner(String(r["banner"]))
	else:
		rotulo_estado.text = "Recusado: " + str(r.get("motivo", "?"))
		_banner("Recusado: " + str(r.get("motivo", "?")), 2.6)
		_tocar_som("invalido")
	_atualizar_hud()

func _atualizar_hud() -> void:
	if hud_vida_fill:
		hud_vida_fill.size.x = 280.0 * clampf(vida / 100.0, 0.0, 1.0)
		hud_energia_fill.size.x = 280.0 * clampf(float(energia) / 100.0, 0.0, 1.0)
		hud_vida_rotulo.text = "Vida %d/100" % int(ceil(maxf(vida, 0.0)))
		hud_info_rotulo.text = "Madeira %d · Pedra %d · Sementes %d\nPeças %d · %s" % [
			int(materiais["madeira"]), int(materiais["pedra"]),
			_qtd_item("semente"), colocadas.size(),
			"CONSTRUIR" if modo_construcao else "Fazenda"]
		_rotulo_moedas.text = "%d moedas" % moedas
		var h := int(floor(fmod(hora_dia, 24.0)))
		var m := int(floor(fmod(hora_dia, 1.0) * 60.0))
		_rotulo_relogio.text = "Fazenda · Dia %d · %02d:%02d" % [dia, h, m]
	if rotulo_estado:
		rotulo_estado.visible = modo_construcao
	if hud_painel_vida:
		hud_painel_vida.visible = false
	_atualizar_slots_hud()


func _vestuario_hud_tocado(id: String) -> void:
	# Aba Vestuario: equipa/desequipa, reaplica o visual
	# no Nino da zona e grava (chave opcional no save v4).
	var Vestuario := preload("res://scripts/vestuario.gd")
	_ez().vestuario_estado = Vestuario.alternar_equipar(
		_ez().get("vestuario_estado"), id)
	if jogador != null:
		Vestuario.aplicar_visual(jogador,
			_ez().get("vestuario_estado"))
	_gravar()
	hud_enxuto.abrir_vestuario()

func _abrir_mochila_hud() -> void:
	_sincronizar_estado_zona()
	hud_enxuto.abrir_mochila_grade(HudEnxuto.itens_grade(
		inventario, String(_ez().item_equipado),
		bool(_ez().escudo_equipado)),
		"Moedas %d · Vida %d · Energia %d\nToque: equipar/comer." % [
			moedas, int(ceil(vida)), int(energia)])


func _item_hud_tocado(id: String) -> void:
	if int(inventario.get(id, 0)) <= 0:
		return
	if id.begins_with("kit_"):
		if id == "kit_escudo":
			_ez().escudo_equipado = not bool(_ez().escudo_equipado)
		else:
			_ez().item_equipado = "" \
				if String(_ez().item_equipado) == id else id
		_gravar()
	elif id in ["pao", "maca", "fruta"]:
		inventario[id] = int(inventario[id]) - 1
		vida = minf(100.0, vida + 25.0)
		energia = mini(100, int(energia) + 25)
		_gravar()
	elif id in ["trigo", "tesoura"]:
		_ez().item_equipado = "" \
			if String(_ez().item_equipado) == id else id
		_gravar()
	_abrir_mochila_hud()
	_atualizar_hud()


func _atualizar_slots_hud() -> void:
	# Primaria contextual (prompt/construir) + ate 2
	# secundarias; prompt nunca sobrepoe Cortar (slots fixos).
	if hud_enxuto == null or _b_construir == null:
		return
	hud_enxuto.atualizar_estado(vida, float(energia), moedas,
		dia, hora_dia)
	hud_enxuto.set_joystick(_joystick, _joystick_ativo)
	if modo_construcao:
		for b in botoes_andar:
			(b as Button).visible = false
		if botao_prompt != null:
			botao_prompt.visible = false
		hud_enxuto.set_nome_contexto("")
		return
	var primaria: Button = _b_construir
	var secundarias: Array = [_b_cortar]
	if botao_prompt != null and botao_prompt.visible:
		primaria = botao_prompt
		secundarias = [_b_construir, _b_cortar]
	elif jogador != null and jogador.position.z > 9.0:
		secundarias.append(_b_voltar_hud)
	for b in [_b_construir, _b_cortar, _b_voltar_hud, botao_prompt]:
		if b != null:
			b.visible = b == primaria or b in secundarias
	hud_enxuto.definir_slot(primaria, 0)
	for i in secundarias.size():
		hud_enxuto.definir_slot(secundarias[i], i + 1)


func girar() -> void:
	rotacao = (rotacao + 90) % 360
	_atualizar_fantasma()

func _atualizar_fantasma() -> void:
	if fantasma:
		fantasma.queue_free()
		fantasma = null
	if not modo_construcao:
		return
	fantasma = _instanciar(selecionada)
	fantasma.position = posicao_peca(selecionada, cursor, rotacao)
	fantasma.rotation_degrees = Vector3(0,
		_rot_visual(selecionada, rotacao), 0)
	fantasma_motivo = validar(selecionada, cursor, rotacao)
	fantasma_valido = fantasma_motivo == ""
	var cor := Color(0.25, 0.95, 0.35, 0.55) if fantasma_valido \
		else Color(0.95, 0.25, 0.2, 0.55)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	var pilha: Array = [fantasma]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for filho in n.get_children():
			pilha.append(filho)
		if n is MeshInstance3D:
			(n as MeshInstance3D).material_override = mat
			(n as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fantasma)
	if destaque:
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(cor.r, cor.g, cor.b, 0.30)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		destaque.material_override = dm
		destaque.position = centro(cursor) + Vector3(0, 0.03, 0)
	if rotulo_estado:
		rotulo_estado.text = "%s em %s rot %d° — %s" % [
			PECAS[selecionada]["nome"], str(cursor), rotacao,
			"válido" if fantasma_valido else fantasma_motivo]

func _celula_do_mouse(pos_tela: Vector2) -> Vector2i:
	var origem := cam.project_ray_origin(pos_tela)
	var dir := cam.project_ray_normal(pos_tela)
	if absf(dir.y) < 0.0001:
		return cursor
	var t := -origem.y / dir.y
	var ponto := origem + dir * t
	return Vector2i(clampi(floori((ponto.x + 14.0) / 2.0), 0, COLS - 1),
		clampi(floori((ponto.z + 10.0) / 2.0), 0, ROWS - 1))

func _input(evento: InputEvent) -> void:
	# arrasto de item: o dedo sai da linha original; drag/release
	# precisam ser ouvidos globalmente, nao so no gui_input dela
	if painel_aberto == "bau" and not arrasto_item.is_empty():
		if evento is InputEventScreenDrag:
			_mover_arrasto_item(evento.position)
			get_viewport().set_input_as_handled()
		elif evento is InputEventScreenTouch and not evento.pressed:
			_soltar_arrasto_item(evento.position)
			get_viewport().set_input_as_handled()
		elif evento is InputEventMouseMotion:
			_mover_arrasto_item(evento.position)
		elif evento is InputEventMouseButton and \
				evento.button_index == MOUSE_BUTTON_LEFT and \
				not evento.pressed:
			_soltar_arrasto_item(evento.position)
			get_viewport().set_input_as_handled()

func _unhandled_input(evento: InputEvent) -> void:
	if auditando or painel_aberto != "" or not arrasto_item.is_empty():
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_B:
				_definir_modo_construcao(not modo_construcao)
				return
			KEY_E:
				if not modo_construcao:
					_mostrar_resultado(interagir())
				return
			KEY_U:
				if not modo_construcao:
					_mostrar_resultado(cortar_lenha())
				return
	if not modo_construcao:
		# joystick toque (area inferior esquerda, como mina)
		var tamanho := get_viewport().get_visible_rect().size
		var area := Rect2(tamanho * Vector2(0.018, 0.68),
			tamanho * Vector2(0.12, 0.23))
		if evento is InputEventScreenTouch:
			var toque := evento as InputEventScreenTouch
			if toque.pressed and area.has_point(toque.position) and not _joystick_ativo:
				_joystick_ativo = true
				_joystick_indice = toque.index
				_joystick_mover(toque.position, area)
			elif not toque.pressed and _joystick_ativo and toque.index == _joystick_indice:
				_joystick_ativo = false
				_joystick_indice = -1
				_joystick = Vector2.ZERO
		elif evento is InputEventScreenDrag and _joystick_ativo:
			var arrasto := evento as InputEventScreenDrag
			if arrasto.index == _joystick_indice:
				_joystick_mover(arrasto.position, area)
		return
	# --- modo construir (toque da previa) ---
	ultimo_toque_msec = Time.get_ticks_msec() if evento is InputEventScreenTouch or evento is InputEventScreenDrag else ultimo_toque_msec
	if evento is InputEventScreenTouch:
		if evento.pressed:
			toques[evento.index] = evento.position
			if toques.size() == 1:
				cursor_antes_toque = cursor
				arrastando_fantasma = true
				cursor = _celula_do_mouse(evento.position)
				_atualizar_fantasma()
			elif toques.size() == 2:
				arrastando_fantasma = false
				cursor = cursor_antes_toque
				_atualizar_fantasma()
				var pts: Array = toques.values()
				pinca_dist = pts[0].distance_to(pts[1])
		else:
			toques.erase(evento.index)
			if toques.is_empty():
				arrastando_fantasma = false
	elif evento is InputEventScreenDrag:
		if not toques.has(evento.index):
			return
		var anterior: Vector2 = toques[evento.index]
		toques[evento.index] = evento.position
		if toques.size() == 1 and arrastando_fantasma:
			var nova := _celula_do_mouse(evento.position)
			if nova != cursor:
				cursor = nova
				_atualizar_fantasma()
		elif toques.size() == 2:
			var pts: Array = toques.values()
			var dist: float = pts[0].distance_to(pts[1])
			if pinca_dist > 1.0 and dist > 1.0:
				cam.size = clampf(cam.size * pinca_dist / dist, 11.0, 30.0)
			pinca_dist = dist
			var delta_tela: Vector2 = evento.position - anterior
			var direita := Vector3(0.707, 0, -0.707)
			var frente := Vector3(-0.707, 0, -0.707)
			var escala := cam.size / 700.0
			cam_alvo -= direita * delta_tela.x * escala
			cam_alvo += frente * delta_tela.y * escala
			cam_alvo.x = clampf(cam_alvo.x, -12.0, 12.0)
			cam_alvo.z = clampf(cam_alvo.z, -8.0, 10.0)
			_aplicar_camera()
	elif evento is InputEventMouseMotion:
		if Time.get_ticks_msec() - ultimo_toque_msec < 600:
			return
		var nova := _celula_do_mouse(evento.position)
		if nova != cursor:
			cursor = nova
			_atualizar_fantasma()
	elif evento is InputEventMouseButton and evento.pressed:
		cursor = _celula_do_mouse(evento.position)
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_mostrar_resultado(colocar(selecionada, cursor, rotacao))
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			_mostrar_resultado(demolir_em(cursor))
		_atualizar_fantasma()
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_R: girar()
			KEY_Z: _mostrar_resultado(desfazer())
			KEY_DELETE: _mostrar_resultado(demolir_em(cursor))
			KEY_LEFT:
				cursor.x = maxi(0, cursor.x - 1)
				_atualizar_fantasma()
			KEY_RIGHT:
				cursor.x = mini(COLS - 1, cursor.x + 1)
				_atualizar_fantasma()
			KEY_UP:
				cursor.y = maxi(0, cursor.y - 1)
				_atualizar_fantasma()
			KEY_DOWN:
				cursor.y = mini(ROWS - 1, cursor.y + 1)
				_atualizar_fantasma()


func _joystick_mover(pos: Vector2, area: Rect2) -> void:
	var centro_area := area.get_center()
	var v := (pos - centro_area) / (area.size.x * 0.5)
	_joystick = v.limit_length(1.0) if v.length() > 0.14 else Vector2.ZERO


func _voltar_vilarejo() -> void:
	if _saindo:
		return
	_saindo = true
	_gravar()
	_ez().retorno_fazenda = true
	_ez().ir_para(_ez().CENA_VILAREJO, "vilarejo", "Vilarejo")


func _aplicar_culling_quadrantes() -> void:
	# Modo andar: quadrante cujo centro esta longe do Nino
	# nao desenha; construir ve o lote todo (camera aberta).
	if raiz_visuais == null or jogador == null:
		return
	for filho in raiz_visuais.get_children():
		if not filho.has_meta("quadrante"):
			continue
		if modo_construcao:
			(filho as Node3D).visible = true
			continue
		var quad: PackedStringArray = String(filho.get_meta("quadrante")).split(",")
		var centro_q := Vector3(-7.0 if quad[0] == "0" else 7.0, 0,
			-5.0 if quad[1] == "0" else 5.0)
		(filho as Node3D).visible = centro_q.distance_to(jogador.position) <= 18.0


func _altura_chao(pos: Vector3) -> float:
	var celula := Vector2i(clampi(floori((pos.x + 14.0) / 2.0), 0,
		COLS - 1), clampi(floori((pos.z + 10.0) / 2.0), 0, ROWS - 1))
	var chao := peca_na_celula(celula, "chao")
	if _eh_fundacao(chao):
		return 0.3
	if not chao.is_empty() and chao["peca"].begins_with("solo_arado"):
		return 0.13
	return 0.0

func _physics_process(delta: float) -> void:
	if jogador == null:
		return
	if modo_construcao or estado_interacao != "" or painel_aberto != "" or not transicao_interacao.is_empty() or dormindo_fase != "":
		jogador.velocity = Vector3.ZERO
		jogador.set("move_direction", Vector3.ZERO)
		jogador.set("is_running", false)
		return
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
		dir = Vector2(_joystick.x + _joystick.y, -_joystick.x + _joystick.y)
	var quer_correr := Input.is_key_pressed(KEY_SHIFT) or _joystick.length() > 0.92
	var vel := Vector3.ZERO
	if dir.length() > 0.01:
		dir = dir.normalized()
		vel = Vector3(dir.x, 0, dir.y) * (5.4 if quer_correr else 3.4)
		jogador.rotation_degrees.y = rad_to_deg(atan2(dir.x, dir.y))
	jogador.velocity = vel
	jogador.move_and_slide()
	jogador.position.x = clampf(jogador.position.x, -17.5, 17.5)
	jogador.position.z = clampf(jogador.position.z, -13.8, 14.8)
	jogador.position.y = lerpf(jogador.position.y,
		_altura_chao(jogador.position), 0.35)
	var andando := vel.length() > 0.1
	var audio := _audio()
	if audio != null and andando:
		var chao := peca_na_celula(_celula_jogador(), "chao")
		var superficie := "grama"
		if not chao.is_empty():
			if String(chao["peca"]) == "fundacao_piso_pedra":
				superficie = "pedra"
			elif String(chao["peca"]) != "":
				superficie = "terra"
		audio.registrar_movimento(
			vel.length() * delta, superficie, quer_correr)
	jogador.set("move_direction",
		Vector3(vel.x, 0, vel.z).normalized() * clampf(vel.length() / 5.4, 0.0, 1.0)
		if andando else Vector3.ZERO)
	jogador.set("is_running", quer_correr and andando)


# ---------- interacoes (sentar/deitar/bau/bancada/forja) ----------
# Previa: inventario/energia/hora placeholder, sem economia final.
const INTERAGIVEIS := {
	"cadeira": "Sentar", "cama": "Dormir", "bau": "Abrir baú",
	"bancada": "Usar bancada", "forja": "Usar forja"}
const NOMES_ITENS := {
	"madeira": "Madeira", "pedra": "Pedra comum",
	"pedra_comum": "Pedra comum", "semente": "Sementes",
	"trigo": "Trigo", "cenoura": "Cenoura", "abobora": "Abóbora",
	"girassol": "Girassol", "bagas": "Bagas",
	"carvao": "Carvão", "cobre": "Minério de cobre",
	"ferro": "Minério de ferro", "ouro": "Minério de ouro",
	"ambar": "Âmbar", "carne_cervo": "Carne de cervo",
	"couro": "Couro", "pao": "Pão", "maca": "Maçã",
	"fruta": "Fruta", "kit_espada": "Espada curta de ferro",
	"kit_machado": "Machado de lenhador",
	"kit_clava": "Clava de carvalho",
	"kit_arco": "Arco curto de madeira",
	"kit_aljava": "Aljava de costas",
	"kit_flecha": "Flechas de madeira",
	"kit_picareta": "Picareta de ferro",
	"kit_machadinha": "Machadinha de corte",
	"kit_pa": "Pá de ferreiro",
	"kit_escudo": "Escudo de carvalho",
	"kit_picareta_lendaria": "Picareta de Guerra do Minerador",
	"vara_pesca": "Vara de pesca", "isca": "Isca",
	"la": "Lã", "carne_cordeiro": "Carne de cordeiro",
	"tesoura": "Tesoura de tosquia"}
const RECEITAS := {
	"bancada": [
		{"id": "kit_machadinha", "nome": "Machadinha de corte", "custo": {"madeira": 3, "pedra": 2}},
		{"id": "kit_pa", "nome": "Pá de ferreiro", "custo": {"madeira": 2, "pedra": 1}},
		{"id": "semente", "nome": "Sementes ×3", "custo": {"madeira": 2}, "qtd": 3}],
	"forja": [
		{"id": "kit_espada", "nome": "Espada curta de ferro", "custo": {"ferro": 3, "carvao": 2}},
		{"id": "kit_picareta", "nome": "Picareta de ferro", "custo": {"ferro": 3, "madeira": 2, "carvao": 1}},
		{"id": "kit_machado", "nome": "Machado de lenhador", "custo": {"ferro": 3, "madeira": 3, "carvao": 1}},
		{"id": "tesoura", "nome": "Tesoura de tosquia", "custo": {"ferro": 2, "madeira": 1}}]}
const BAU_CAPACIDADE_PILHAS := 12

var inventario: Dictionary = {}  # referencia ao EstadoZona
var baus := {}  # chave peca@celula/rot -> {item: qtd}
var energia := 100
var hora_dia := 9.0
var dia := 1
var estado_interacao := ""  # "" | sentado | deitado
var alvo_interacao: Dictionary = {}
var pos_antes_interacao := Vector3.ZERO
var rot_antes_interacao := 0.0
var visual_jogador: Node3D
var pose_base := {}
var celulas_internas := {}
var dentro_de_casa := false
var telhado_alpha := 0.0  # 0 visivel, 1 sumido
var botao_prompt: Button
var painel: PanelContainer
var painel_lista: VBoxContainer
var painel_titulo: Label
var painel_aberto := ""  # "" | bau | bancada | forja
var painel_alvo: Dictionary = {}
var fade_dormir: ColorRect
var fade_alpha := 0.0
var materiais_telhado: Array = []
# itens 1-3 interacoes: poses dedicadas, interior vivo e UI do jogo
var ambiente_ref: WorldEnvironment
var sol_ref: DirectionalLight3D
var ceu_mat_ref: ProceduralSkyMaterial
var raiz_efeitos_interacao: Node3D
var luzes_lanterna: Array = []
var fumacas_forja := {}
var fumaca_forja_intensidade := 0.22
var tampas_bau := {}
var bau_aberto_id := -1
var tampa_angulo := 0.0
var tampa_alvo := 0.0
var cobertor_interacao: Node3D
var cobertor_progresso := 0.0
var cobertor_base_pos := Vector3.ZERO
var cobertor_rot := 0
var transicao_interacao := {}
var snapshot_antes_interacao := {}
var pose_alvo_interacao := {}
var tempo_interacao := 0.0
var fade_direcao := 0.0
var fade_maximo_dormir := 0.0
var dormir_aplicado := false
var fonte_titulo: Font
var fonte_corpo: Font
var fonte_corpo_negrito: Font
var atlas_icones: Texture2D
var cache_icones := {}
var camada_interacao: CanvasLayer
var painel_icone: TextureRect
var painel_subtitulo: Label
var painel_conteudo: VBoxContainer
var zonas_drop := {}
var arrasto_item := {}
var fantasma_item: PanelContainer
var suprimir_press_item_ate := 0
const ICONES_ITENS := {
    "madeira": 8, "pedra": 9, "pedra_comum": 9, "trigo": 16,
    "cenoura": 17, "abobora": 18, "bagas": 19, "girassol": 16,
    "semente": 16, "ferro": 10, "carvao": 20, "cobre": 10,
    "ouro": 10, "ambar": 20, "kit_machado": 3,
    "kit_machadinha": 3, "kit_pa": 6, "kit_espada": 5,
    "kit_picareta": 4, "kit_picareta_lendaria": 4}
const ICONES_ACOES := {
    "cadeira": 7, "cama": 1, "bau": 21, "bancada": 22,
    "forja": 23, "levantar": 13, "acordar": 1, "fechar": 14,
    "plantar": 16, "regar": 16, "colher": 16, "coletar": 8,
    "voltar": 13}

func chave_bau(p: Dictionary) -> String:
	return "%s@%d,%d/%d" % [p["peca"], p["celula"].x,
		p["celula"].y, p["rot"]]

const GRUPOS_NINO := {"tronco": "CorpoGrupo", "cabeca": "CabecaGrupo",
	"braco_esq": "BracoEsquerdo", "braco_dir": "BracoDireito",
	"perna_esq": "PernaEsquerda", "perna_dir": "PernaDireita"}


func _guardar_pose_base() -> void:
	pose_base.clear()
	for nome in GRUPOS_NINO:
		var n := visual_jogador.find_child(GRUPOS_NINO[nome], true, false)
		if n is Node3D:
			pose_base[nome] = (n as Node3D).transform


func _grupo(nome: String) -> Node3D:
	return visual_jogador.find_child(
		GRUPOS_NINO.get(nome, nome), true, false) as Node3D


func _restaurar_pose() -> void:
	for nome in pose_base:
		var n := _grupo(nome)
		if n:
			n.transform = pose_base[nome]
	if jogador.has_method("comecar_de_pe_externo"):
		jogador.comecar_de_pe_externo()


func _calcular_internas() -> void:
	# flood-fill a partir da borda; parede (incl. porta) bloqueia:
	# celula de fundacao nao alcancada = interior fechado
	var bloqueadas := {}
	for p in colocadas:
		if PECAS[p["peca"]]["tipo"] == "parede":
			bloqueadas[chave_aresta(p["celula"], p["rot"])] = true
	var vistos := {}
	var fila: Array = []
	for x in COLS:
		fila.append(Vector2i(x, 0))
		fila.append(Vector2i(x, ROWS - 1))
	for z in ROWS:
		fila.append(Vector2i(0, z))
		fila.append(Vector2i(COLS - 1, z))
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		if vistos.has(c) or not dentro(c):
			continue
		vistos[c] = true
		for rot in [0, 90, 180, 270]:
			if bloqueadas.has(chave_aresta(c, rot)):
				continue
			fila.append(c + direcao(rot))
	celulas_internas.clear()
	for p in colocadas:
		if _eh_fundacao(p) and not vistos.has(p["celula"]):
			celulas_internas[p["celula"]] = true

func _celula_jogador() -> Vector2i:
	return Vector2i(clampi(floori((jogador.position.x + 14.0) / 2.0),
		0, COLS - 1), clampi(floori((jogador.position.z + 10.0) / 2.0),
		0, ROWS - 1))

func _aplicar_alpha_telhado() -> void:
	# fade real: alpha do material (transparency da instancia nao
	# funciona com alpha-scissor no renderer de compatibilidade)
	for mat in materiais_telhado:
		var m := mat as StandardMaterial3D
		m.albedo_color.a = 1.0 - telhado_alpha
		if telhado_alpha > 0.01:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = \
				BaseMaterial3D.DEPTH_DRAW_DISABLED
		else:
			m.transparency = \
				BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	for peca in ["telhado_inclinado", "telhado_canto_externo",
			"cumeeira"]:
		if mm_por_peca.has(peca):
			for mmi in mm_por_peca[peca]:
				(mmi as GeometryInstance3D).transparency = \
					telhado_alpha
				(mmi as GeometryInstance3D).cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
					if telhado_alpha > 0.5 else \
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				(mmi as Node3D).visible = telhado_alpha < 0.97
		for p in colocadas:
			if p["peca"] == peca and p.get("no"):
				var pilha: Array = [p["no"]]
				while not pilha.is_empty():
					var n: Node = pilha.pop_back()
					for filho in n.get_children():
						pilha.append(filho)
					if n is GeometryInstance3D:
						(n as GeometryInstance3D).transparency = \
							telhado_alpha
						(n as GeometryInstance3D).visible = \
							telhado_alpha < 0.97

func _alvo_proximo() -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_dist := 2.9
	for p in colocadas:
		var acao := ""
		if INTERAGIVEIS.has(p["peca"]):
			acao = p["peca"]
		elif p["peca"] == "solo_arado_seco" and not plantacoes.has("%d,%d" % [p["celula"].x, p["celula"].y]):
			acao = "plantar"
		elif PECAS[p["peca"]]["tipo"] == "cultura":
			var pl: Dictionary = plantacoes.get("%d,%d" % [p["celula"].x, p["celula"].y], {})
			acao = "colher" if int(pl.get("estagio", 3)) >= 3 else "regar"
		if acao == "":
			continue
		var pos := posicao_peca(p["peca"], p["celula"], p["rot"])
		var d := Vector2(pos.x - jogador.position.x,
			pos.z - jogador.position.z).length()
		if d < melhor_dist:
			melhor_dist = d
			melhor = p.duplicate()
			melhor["acao"] = acao
	for r in recursos_iniciais:
		if bool(r["coletado"]):
			continue
		var d2 := Vector2(r["pos"].x - jogador.position.x,
			r["pos"].z - jogador.position.z).length()
		if d2 < melhor_dist:
			melhor_dist = d2
			melhor = {"peca": "recurso_inicial", "acao": "coletar",
				"recurso": r}
	if ovelhas != null:
		var ov: Dictionary = ovelhas.tosquiavel_perto()
		if not ov.is_empty():
			var pos_ov: Vector3 = (ov["no"] as Node3D).position
			var d_ov := Vector2(pos_ov.x - jogador.position.x,
				pos_ov.z - jogador.position.z).length()
			if d_ov < melhor_dist:
				melhor_dist = d_ov
				melhor = {"peca": "ovelha", "acao": "tosquiar"}
	if jogador.position.z > 11.2 and absf(jogador.position.x - 1.0) < 3.2:
		var d3 := Vector2(1.0 - jogador.position.x,
			12.6 - jogador.position.z).length()
		if d3 < melhor_dist:
			melhor = {"peca": "placa", "acao": "voltar"}
	return melhor


func _texto_prompt(alvo: Dictionary) -> String:
	match String(alvo.get("acao", "")):
		"plantar": return "E — Plantar (1 semente)"
		"regar":
			var pl: Dictionary = plantacoes.get("%d,%d" % [alvo["celula"].x, alvo["celula"].y], {})
			return "E — Regar %s (estágio %d/3)" % [CULTURAS.get(String(pl.get("cultura", "")), "cultura"), int(pl.get("estagio", 1))]
		"colher": return "E — Colher"
		"coletar":
			return "E — Coletar %s" % ("lenha (+8 madeira)" if alvo["recurso"]["tipo"] == "madeira" else "pedra (+6)")
		"voltar": return "E — Voltar ao vilarejo"
		"tosquiar": return "E — Tosquiar ovelha (+1 lã)"
		_:
			return "E — " + String(INTERAGIVEIS.get(alvo.get("peca", ""), "Interagir"))


func _atualizar_prompt() -> void:
	if botao_prompt == null:
		return
	var icone := -1
	if modo_construcao:
		botao_prompt.visible = false
		return
	if not transicao_interacao.is_empty() or dormindo_fase == "subindo":
		botao_prompt.text = "…"
		botao_prompt.visible = true
		icone = ICONES_ACOES["levantar"]
	elif estado_interacao == "sentado":
		botao_prompt.text = "Levantar"
		prompt_texto = "Levantar da cadeira"
		botao_prompt.visible = true
		icone = ICONES_ACOES["levantar"]
	elif estado_interacao == "deitado" or dormindo_fase == "dormindo":
		botao_prompt.text = "Acordar"
		prompt_texto = "Acordar"
		botao_prompt.visible = true
		icone = ICONES_ACOES["acordar"]
	elif painel_aberto != "":
		botao_prompt.text = "Fechar"
		prompt_texto = "Fechar painel"
		botao_prompt.visible = true
		icone = ICONES_ACOES["fechar"]
	else:
		alvo_interacao = _alvo_proximo()
		if alvo_interacao.is_empty():
			botao_prompt.visible = false
			prompt_texto = ""
		else:
			prompt_texto = _texto_prompt(alvo_interacao) \
				.trim_prefix("E — ")
			botao_prompt.text = prompt_texto.split(" ")[0]
			botao_prompt.visible = true
			icone = int(ICONES_ACOES.get(String(alvo_interacao.get("acao", alvo_interacao.get("peca", ""))), -1))
	if icone >= 0:
		botao_prompt.icon = _icone(icone)
	if hud_enxuto != null:
		hud_enxuto.set_nome_contexto(
			prompt_texto if botao_prompt.visible else "")
		_atualizar_slots_hud()


func interagir() -> Dictionary:
	if not transicao_interacao.is_empty():
		return _reverter_transicao()
	if dormindo_fase == "dormindo":
		return _acordar()
	if estado_interacao == "sentado":
		return _levantar()
	if painel_aberto != "":
		_fechar_painel()
		return {"ok": true, "acao": "fechar_painel"}
	var alvo := _alvo_proximo()
	if alvo.is_empty():
		return {"ok": false, "motivo": "nada por perto"}
	alvo_interacao = alvo
	match String(alvo.get("acao", "")):
		"cadeira":
			return _sentar(alvo)
		"cama":
			return _dormir(alvo)
		"bau", "bancada", "forja":
			_abrir_painel(alvo["peca"], alvo)
			return {"ok": true, "acao": "abrir_" + alvo["peca"]}
		"plantar":
			_abrir_painel("plantar", alvo)
			return {"ok": true, "acao": "abrir_plantar"}
		"regar":
			return regar(alvo)
		"colher":
			return colher(alvo)
		"coletar":
			return coletar_inicial(alvo["recurso"])
		"voltar":
			_voltar_vilarejo()
			return {"ok": true, "acao": "voltar_vilarejo"}
		"tosquiar":
			var tosquiou: bool = ovelhas.tentar_tosquiar()
			return {"ok": tosquiou, "acao": "tosquiar",
				"banner": "Tosquiou a ovelha · +1 lã" if tosquiou
				else "sem ovelha com lã por perto"}
	return {"ok": false, "motivo": "sem interacao"}


# --- plantacao / lenha / recursos iniciais ---
func plantar(celula: Vector2i, cultura: String) -> Dictionary:
	if not CULTURAS.has(cultura):
		return {"ok": false, "motivo": "cultura desconhecida"}
	var chave := "%d,%d" % [celula.x, celula.y]
	if plantacoes.has(chave):
		return {"ok": false, "motivo": "já há plantação aqui"}
	var solo := peca_na_celula(celula, "chao")
	if solo.is_empty() or solo["peca"] != "solo_arado_seco":
		return {"ok": false, "motivo": "plante em solo arado seco"}
	if _qtd_item("semente") < 1:
		return {"ok": false, "motivo": "falta semente (bancada: 2 madeira → 3)"}
	_somar_item("semente", -1)
	var r := colocar(cultura + "_1", celula, 0, false)
	if not r["ok"]:
		_somar_item("semente", 1)
		return r
	plantacoes[chave] = {"cultura": cultura, "estagio": 1,
		"regado_dia": -1}
	_som_evento("passos_terra", -6.0)
	_poeira(centro(celula) + Vector3(0, 0.3, 0), Color(0.45, 0.65, 0.30, 0.9), 10)
	_gravar()
	_atualizar_hud()
	return {"ok": true, "acao": "plantar", "cultura": cultura,
		"banner": "%s plantado — regue com E" % CULTURAS[cultura]}


func regar(alvo: Dictionary) -> Dictionary:
	var celula: Vector2i = alvo["celula"]
	var chave := "%d,%d" % [celula.x, celula.y]
	var pl: Dictionary = plantacoes.get(chave, {})
	if pl.is_empty():
		return {"ok": false, "motivo": "sem plantação aqui"}
	if int(pl.get("estagio", 1)) >= 3:
		return {"ok": false, "motivo": "maduro: colha com E"}
	if int(pl.get("regado_dia", -1)) == dia:
		return {"ok": false, "motivo": "já regado hoje; cresce ao virar o dia"}
	var solo := peca_na_celula(celula, "chao")
	if not solo.is_empty() and solo["peca"] == "solo_arado_seco":
		solo["peca"] = "solo_arado_regado"
		_reconstruir_visuais()
	pl["regado_dia"] = dia
	plantacoes[chave] = pl
	_som_evento("agua_regador")
	energia = maxi(0, energia - 2)
	_poeira(centro(celula) + Vector3(0, 0.4, 0), Color(0.35, 0.55, 0.85, 0.9), 12)
	_gravar()
	_atualizar_hud()
	return {"ok": true, "acao": "regar", "banner": "Regado — cresce ao virar o dia"}


func colher(alvo: Dictionary) -> Dictionary:
	var celula: Vector2i = alvo["celula"]
	var chave := "%d,%d" % [celula.x, celula.y]
	var pl: Dictionary = plantacoes.get(chave, {})
	if pl.is_empty() or int(pl.get("estagio", 1)) < 3:
		return {"ok": false, "motivo": "ainda não está maduro"}
	var cultura := String(pl["cultura"])
	var peca_cultura := peca_na_celula(celula, "cultura")
	plantacoes.erase(chave)
	if not peca_cultura.is_empty():
		demolir(peca_cultura, false)
	var solo := peca_na_celula(celula, "chao")
	if not solo.is_empty() and solo["peca"] == "solo_arado_regado":
		solo["peca"] = "solo_arado_seco"
		_reconstruir_visuais()
	_somar_item(cultura, 3)
	_somar_item("semente", 1)
	_som_evento("colheita")
	_som_evento("coleta_pickup")
	if jogador.has_method("play_pickup"):
		jogador.play_pickup()
	_gravar()
	_atualizar_hud()
	return {"ok": true, "acao": "colher", "cultura": cultura,
		"banner": "Colheu 3 %s + 1 semente" % CULTURAS[cultura]}


func _virar_dia() -> void:
	# crescimento: estagio+1 se regado no dia que passou;
	# solo volta a seco; arvores cortadas renascem.
	var mudou := false
	for chave in plantacoes.keys():
		var pl: Dictionary = plantacoes[chave]
		var partes: PackedStringArray = String(chave).split(",")
		var celula := Vector2i(int(partes[0]), int(partes[1]))
		if int(pl.get("regado_dia", -1)) == dia - 1 and int(pl.get("estagio", 1)) < 3:
			pl["estagio"] = int(pl["estagio"]) + 1
			var peca_cultura := peca_na_celula(celula, "cultura")
			if not peca_cultura.is_empty():
				peca_cultura["peca"] = String(pl["cultura"]) + "_" + str(int(pl["estagio"]))
			mudou = true
		var solo := peca_na_celula(celula, "chao")
		if not solo.is_empty() and solo["peca"] == "solo_arado_regado":
			solo["peca"] = "solo_arado_seco"
			mudou = true
		plantacoes[chave] = pl
	if mudou:
		_reconstruir_visuais()
	_aplicar_arvores_cortadas()
	_gravar()


func _aplicar_arvores_cortadas() -> void:
	var cortadas: Dictionary = _ez().fazenda_estado.get("arvores_cortadas", {})
	var mudou := false
	for chave in cortadas.keys():
		if dia > int(cortadas[chave]):
			cortadas.erase(chave)
			mudou = true
	if mudou:
		_ez().fazenda_estado["arvores_cortadas"] = cortadas
	for arv in arvores_lenha:
		var cortada := cortadas.has(str(int(arv["id"])))
		(arv["no"] as Node3D).visible = not cortada
		arv["golpes"] = 0 if cortada else 3


func cortar_lenha() -> Dictionary:
	# Abate de ovelha com o dano do kit equipado (U/botao
	# Cortar perto dela); sem arma, segue p/ a lenha.
	if ovelhas != null:
		var dano_item := {"kit_espada": 34.0, "kit_machado": 44.0,
			"kit_clava": 26.0, "kit_machadinha": 22.0,
			"kit_picareta": 18.0, "kit_picareta_lendaria": 36.0,
			"kit_pa": 16.0}
		var equipado := String(_ez().item_equipado)
		if dano_item.has(equipado):
			var ov_alvo: Dictionary = {}
			var ov_dist := 2.9
			for ov in ovelhas.ovelhas:
				if float(ov["vida"]) <= 0.0:
					continue
				var pos_ov: Vector3 = (ov["no"] as Node3D).position
				var d_ov := Vector2(
					pos_ov.x - jogador.position.x,
					pos_ov.z - jogador.position.z).length()
				if d_ov < ov_dist:
					ov_dist = d_ov
					ov_alvo = ov
			if not ov_alvo.is_empty():
				if jogador.has_method("play_swing"):
					jogador.play_swing("espada")
				var morreu: bool = ovelhas.aplicar_dano(
					ov_alvo, float(dano_item[equipado]), "kit")
				_atualizar_hud()
				return {"ok": true, "acao": "abater_ovelha",
					"banner": "Ovelha abatida · +2 carne de cordeiro · +1 couro"
					if morreu else "A ovelha se assustou"}
	var melhor: Dictionary = {}
	var melhor_dist := 3.2
	for arv in arvores_lenha:
		if int(arv["golpes"]) <= 0:
			continue
		var d := Vector2(arv["pos"].x - jogador.position.x,
			arv["pos"].z - jogador.position.z).length()
		if d < melhor_dist:
			melhor_dist = d
			melhor = arv
	if melhor.is_empty():
		return {"ok": false, "motivo": "nenhuma árvore do entorno por perto"}
	if _qtd_item("kit_machadinha") < 1 and _qtd_item("kit_machado") < 1:
		return {"ok": false, "motivo": "precisa de machadinha ou machado do kit"}
	if jogador.has_method("play_swing"):
		jogador.play_swing("machado")
	melhor["golpes"] = int(melhor["golpes"]) - 1
	_somar_item("madeira", 2)
	energia = maxi(0, energia - 3)
	_poeira(melhor["pos"] + Vector3(0, 1.2, 0), Color(0.62, 0.45, 0.28, 0.9), 10)
	_som_evento("machado_alvo")
	var caiu := int(melhor["golpes"]) <= 0
	if caiu:
		(melhor["no"] as Node3D).visible = false
		var cortadas: Dictionary = _ez().fazenda_estado.get("arvores_cortadas", {})
		cortadas[str(int(melhor["id"]))] = dia
		_ez().fazenda_estado["arvores_cortadas"] = cortadas
	_gravar()
	_atualizar_hud()
	return {"ok": true, "acao": "cortar", "madeira": _qtd_item("madeira"),
		"caiu": caiu,
		"banner": "Árvore caiu (+2 madeira); renasce amanhã" if caiu else "+2 madeira"}


func coletar_inicial(r: Dictionary) -> Dictionary:
	if bool(r["coletado"]):
		return {"ok": false, "motivo": "já coletado"}
	r["coletado"] = true
	(r["no"] as Node3D).visible = false
	if String(r["tipo"]) == "madeira":
		_somar_item("madeira", 8)
	else:
		_somar_item("pedra", 6)
	if jogador.has_method("play_pickup"):
		jogador.play_pickup()
	_som_evento("coleta_pickup")
	_gravar()
	_atualizar_hud()
	return {"ok": true, "acao": "coletar",
		"banner": "+8 madeira do lote" if String(r["tipo"]) == "madeira" else "+6 pedra do lote"}


func _snapshot_pose() -> Dictionary:
	var grupos := {}
	for nome in pose_base:
		var n := _grupo(nome)
		if n:
			grupos[nome] = n.transform
	return {"jogador_pos": jogador.position,
		"jogador_rot_y": jogador.rotation.y,
		"visual_pos": jogador.position,
		"visual_rot": jogador.rotation,
		"visual_escala": jogador.scale,
		"grupos": grupos}

func _aplicar_snapshot(snap: Dictionary) -> void:
	jogador.position = snap["jogador_pos"]
	jogador.rotation.y = snap["jogador_rot_y"]
	for nome in snap["grupos"]:
		var n := _grupo(nome)
		if n:
			n.transform = snap["grupos"][nome]

func _interpolar_snapshot(a: Dictionary, b: Dictionary,
		k: float) -> void:
	var suave := k * k * (3.0 - 2.0 * k)
	jogador.position = (a["jogador_pos"] as Vector3).lerp(
		b["jogador_pos"], suave)
	jogador.rotation.y = lerp_angle(a["jogador_rot_y"],
		b["jogador_rot_y"], suave)
	pass  # Nino e o corpo: posicao/rotacao ja interpoladas
	for nome in b["grupos"]:
		var n := _grupo(nome)
		if n == null or not a["grupos"].has(nome):
			continue
		var ta: Transform3D = a["grupos"][nome]
		var tb: Transform3D = b["grupos"][nome]
		var qa := ta.basis.get_rotation_quaternion()
		var qb := tb.basis.get_rotation_quaternion()
		var escala_a := ta.basis.get_scale()
		var escala_b := tb.basis.get_scale()
		n.transform = Transform3D(
			Basis(qa.slerp(qb, suave)).scaled(
				escala_a.lerp(escala_b, suave)),
			ta.origin.lerp(tb.origin, suave))

func _pose_alvo(tipo: String, p: Dictionary) -> Dictionary:
	var snap := _snapshot_pose()
	var pos := posicao_peca(p["peca"], p["celula"], p["rot"])
	var grupos: Dictionary = {}
	for nome in pose_base:
		grupos[nome] = pose_base[nome]
	snap["grupos"] = grupos
	if tipo == "sentado":
		snap["jogador_pos"] = pos + Vector3(0, 0.02, 0)
		snap["jogador_rot_y"] = deg_to_rad(p["rot"])
		snap["visual_pos"] = snap["jogador_pos"]
		snap["visual_rot"] = Vector3(0, deg_to_rad(p["rot"]), 0)
		snap["visual_escala"] = Vector3.ONE * 1.3
		_definir_grupo(snap, "perna_esq", -72.0, 0.0, 3.0)
		_definir_grupo(snap, "perna_dir", -72.0, 0.0, -3.0)
		_definir_grupo(snap, "tronco", 6.0, 0.0, 0.0)
		_definir_grupo(snap, "cabeca", -4.0, 0.0, 0.0)
		_definir_grupo(snap, "braco_esq", -34.0, 0.0, 7.0)
		_definir_grupo(snap, "braco_dir", -34.0, 0.0, -7.0)
	return snap


func _definir_grupo(snap: Dictionary, nome: String,
		graus_x: float, graus_y: float, graus_z: float) -> void:
	if not snap["grupos"].has(nome):
		return
	var base: Transform3D = snap["grupos"][nome]
	var euler := base.basis.get_euler()
	euler += Vector3(deg_to_rad(graus_x), deg_to_rad(graus_y),
		deg_to_rad(graus_z))
	snap["grupos"][nome] = Transform3D(
		Basis.from_euler(euler).scaled(base.basis.get_scale()),
		base.origin)

func _iniciar_transicao(tipo: String, p: Dictionary,
		entrar: bool) -> void:
	var de := _snapshot_pose()
	var para: Dictionary
	if entrar:
		snapshot_antes_interacao = de.duplicate(true)
		pose_alvo_interacao = _pose_alvo(tipo, p)
		para = pose_alvo_interacao
	else:
		para = snapshot_antes_interacao
	transicao_interacao = {"tipo": tipo, "entrar": entrar,
		"t": 0.0, "dur": 0.72 if entrar else 0.58,
		"de": de, "para": para, "alvo": p}
	if tipo == "deitado" and entrar:
		_posicionar_cobertor(p)
	_atualizar_prompt()

func _reverter_transicao() -> Dictionary:
	var tr := transicao_interacao
	transicao_interacao = {"tipo": tr["tipo"],
		"entrar": not tr["entrar"], "t": 0.0,
		"dur": 0.45, "de": _snapshot_pose(),
		"para": snapshot_antes_interacao if tr["entrar"] \
			else pose_alvo_interacao,
		"alvo": tr["alvo"]}
	if tr["entrar"]:
		estado_interacao = ""
		fade_direcao = 0.0
		fade_alpha = 0.0
		if fade_dormir:
			fade_dormir.color = Color(0, 0, 0, 0)
	_atualizar_prompt()
	return {"ok": true, "acao": "reverter_transicao"}

func _atualizar_transicao_interacao(delta: float) -> void:
	if transicao_interacao.is_empty():
		return
	transicao_interacao["t"] += delta
	var k := clampf(transicao_interacao["t"] /
		transicao_interacao["dur"], 0.0, 1.0)
	_interpolar_snapshot(transicao_interacao["de"],
		transicao_interacao["para"], k)
	if transicao_interacao["tipo"] == "deitado":
		cobertor_progresso = k if transicao_interacao["entrar"] \
			else 1.0 - k
		_aplicar_cobertor()
	if k < 1.0:
		return
	var tipo: String = transicao_interacao["tipo"]
	var entrar: bool = transicao_interacao["entrar"]
	transicao_interacao = {}
	if entrar:
		estado_interacao = tipo
		if tipo == "deitado":
			dormir_aplicado = false
			fade_direcao = 1.0
	else:
		estado_interacao = ""
		_restaurar_pose()
		jogador.set_process(true)
		if jogador.has_method("set_usar_arvore"):
			jogador.set_usar_arvore(true)
		jogador.position = pos_antes_interacao
		jogador.rotation.y = rot_antes_interacao
		cobertor_progresso = 0.0
		_aplicar_cobertor()
	_atualizar_prompt()

func _posicionar_cobertor(p: Dictionary) -> void:
	if cobertor_interacao == null:
		return
	cobertor_base_pos = posicao_peca(
		p["peca"], p["celula"], p["rot"])
	cobertor_rot = p["rot"]
	cobertor_interacao.position = cobertor_base_pos
	cobertor_interacao.rotation_degrees = Vector3(0, p["rot"], 0)
	cobertor_interacao.visible = true
	_aplicar_cobertor()

func _aplicar_cobertor() -> void:
	if cobertor_interacao == null:
		return
	var k := clampf(cobertor_progresso, 0.0, 1.0)
	cobertor_interacao.visible = k > 0.01
	# cresce da dobra (cintura) ate a pezeira, com respiro
	var respiro := 1.0 + 0.018 * sin(tempo_interacao * 1.7)
	cobertor_interacao.scale = Vector3(
		lerpf(0.18, 1.0, k), respiro, 1.0)
	# ancora a dobra na cintura enquanto o cobertor abre
	var desloc := Basis(Vector3.UP, deg_to_rad(cobertor_rot)) * \
		Vector3(lerpf(-0.44, 0.0, k), 0, 0)
	cobertor_interacao.position = cobertor_base_pos + desloc

func _aplicar_respiracao() -> void:
	if estado_interacao == "" or \
			not transicao_interacao.is_empty():
		return
	# reaplica a pose alvo + respiro sutil (tronco/cabeca/bracos)
	_aplicar_snapshot(pose_alvo_interacao)
	var fase := tempo_interacao * (1.55 if \
		estado_interacao == "deitado" else 1.9)
	var amp := 1.6 if estado_interacao == "deitado" else 1.1
	var tronco := _grupo("tronco")
	if tronco:
		tronco.rotation_degrees.x += amp * sin(fase)
	var cabeca := _grupo("cabeca")
	if cabeca:
		cabeca.rotation_degrees.x += amp * 0.45 * sin(fase + 0.5)
	for nome in ["braco_esq", "braco_dir"]:
		var braco := _grupo(nome)
		if braco:
			braco.rotation_degrees.x += amp * 0.55 * sin(fase)
	if estado_interacao == "deitado":
		_aplicar_cobertor()

func _sentar(p: Dictionary) -> Dictionary:
	pos_antes_interacao = jogador.position
	rot_antes_interacao = jogador.rotation.y
	if jogador.has_method("set_usar_arvore"):
		jogador.set_usar_arvore(false)  # arvore escreve as pernas
	jogador.set_process(false)  # pose manual nos pivos reais
	_iniciar_transicao("sentado", p, true)
	return {"ok": true, "acao": "sentar", "transicao_s": 0.72}

func _dormir(p: Dictionary) -> Dictionary:
	pos_antes_interacao = jogador.position
	rot_antes_interacao = jogador.rotation.y
	fade_maximo_dormir = 0.0
	dormir_aplicado = false
	var pos := posicao_peca(p["peca"], p["celula"], p["rot"])
	# cama do kit: comprimento ao longo de X local (rot), como
	# a cama do Nino espera (travesseiro -X); climb real 0,7 s.
	if jogador.has_method("climb_into_bed") and jogador.climb_into_bed(pos, deg_to_rad(p["rot"])):
		dormindo_fase = "subindo"
		estado_interacao = "deitado"
		_posicionar_cobertor(p)
		cobertor_progresso = 1.0
		_aplicar_cobertor()
	else:
		return {"ok": false, "motivo": "Nino ocupado"}
	_tocar_som("madeira")
	var dia_previsto := dia + (1 if hora_dia >= 12.0 else 0)
	_atualizar_prompt()
	return {"ok": true, "acao": "dormir",
		"dia_antes": dia, "dia": dia_previsto,
		"hora": 6.5, "energia": 100, "transicao_s": 0.72}


func _acordar() -> Dictionary:
	if jogador.has_method("wake_up_to"):
		jogador.wake_up_to(pos_antes_interacao)
	dormindo_fase = "acordando"
	fade_direcao = -0.62  # nunca prender o fade a preto
	cobertor_progresso = 0.0
	_aplicar_cobertor()
	_atualizar_prompt()
	return {"ok": true, "acao": "acordar", "transicao_s": 1.5}


func _levantar() -> Dictionary:
	var acao := "levantar" if estado_interacao == "sentado" else "acordar"
	var tipo := estado_interacao
	estado_interacao = ""
	fade_direcao = 0.0
	_iniciar_transicao(tipo, alvo_interacao, false)
	return {"ok": true, "acao": acao, "transicao_s": 0.58}


func _qtd_item(item: String) -> int:
	if item == "madeira":
		return int(materiais["madeira"])
	if item == "pedra":
		return int(materiais["pedra"])
	return int(inventario.get(item, 0))


func _somar_item(item: String, delta: int) -> void:
	if item == "madeira":
		materiais["madeira"] = maxi(0, int(materiais["madeira"]) + delta)
		inventario["madeira"] = int(materiais["madeira"])
	elif item in ["pedra", "pedra_comum"]:
		materiais["pedra"] = maxi(0, int(materiais["pedra"]) + delta)
		inventario["pedra_comum"] = int(materiais["pedra"])
	else:
		inventario[item] = maxi(0, int(inventario.get(item, 0)) + delta)


func depositar(p: Dictionary, item: String, qtd: int) -> Dictionary:
	if p["peca"] != "bau":
		return {"ok": false, "motivo": "nao e bau"}
	if item == String(_ez().item_equipado) or (item == "kit_escudo" and bool(_ez().escudo_equipado)):
		return {"ok": false, "motivo": "desequipe antes de guardar"}
	if _qtd_item(item) < qtd or qtd <= 0:
		return {"ok": false, "motivo": "item insuficiente"}
	var chave := chave_bau(p)
	if not baus.has(chave):
		baus[chave] = {}
	var conteudo: Dictionary = baus[chave]
	if not conteudo.has(item) and \
			conteudo.size() >= BAU_CAPACIDADE_PILHAS:
		return {"ok": false, "motivo": "bau cheio (12 pilhas)"}
	_somar_item(item, -qtd)
	_som_evento("coleta_pickup")
	conteudo[item] = int(conteudo.get(item, 0)) + qtd
	_gravar()
	_atualizar_hud()
	if painel_aberto == "bau":
		_montar_painel()
	return {"ok": true, "bau": chave, "item": item,
		"no_bau": conteudo[item]}

func retirar(p: Dictionary, item: String, qtd: int) -> Dictionary:
	var chave := chave_bau(p)
	var conteudo: Dictionary = baus.get(chave, {})
	if int(conteudo.get(item, 0)) < qtd or qtd <= 0:
		return {"ok": false, "motivo": "item nao esta no bau"}
	conteudo[item] = int(conteudo[item]) - qtd
	if conteudo[item] <= 0:
		conteudo.erase(item)
	_somar_item(item, qtd)
	_som_evento("coleta_pickup")
	_gravar()
	_atualizar_hud()
	if painel_aberto == "bau":
		_montar_painel()
	return {"ok": true, "bau": chave, "item": item,
		"no_inventario": _qtd_item(item)}

func fabricar(estacao: String, receita_id: String) -> Dictionary:
	for receita in RECEITAS.get(estacao, []):
		if receita["id"] != receita_id:
			continue
		if (receita_id.begins_with("kit_") or receita_id == "tesoura") and _qtd_item(receita_id) >= 1:
			return {"ok": false, "motivo": "já tem " + String(receita["nome"])}
		for item in receita["custo"]:
			if _qtd_item(item) < int(receita["custo"][item]):
				return {"ok": false,
					"motivo": "falta " + NOMES_ITENS.get(item, item)}
		for item in receita["custo"]:
			_somar_item(item, -int(receita["custo"][item]))
		_somar_item(receita_id, int(receita.get("qtd", 1)))
		if estacao == "forja":
			fumaca_forja_intensidade = 1.0
		_poeira(jogador.position + Vector3(0, 1.2, 0),
			Color(1.0, 0.72, 0.35, 0.9), 10)
		_som_evento("mineracao_metal" if estacao == "forja"
			else "bloco_madeira")
		_som_evento("ui_confirmacao")
		_gravar()
		_atualizar_hud()
		if painel_aberto == estacao:
			_montar_painel()
		return {"ok": true, "item": receita_id,
			"qtd": _qtd_item(receita_id),
			"banner": "Fabricou " + String(receita["nome"])}
	return {"ok": false, "motivo": "receita nao existe nesta estacao"}


func _custo_texto(custo: Dictionary) -> String:
	var partes: Array = []
	for item in custo:
		partes.append("%d %s" % [int(custo[item]),
			NOMES_ITENS.get(item, item).to_lower()])
	return " + ".join(partes)

func _carregar_recursos_ui() -> void:
	fonte_titulo = FontesLume.titulo()
	fonte_corpo = FontesLume.texto()
	fonte_corpo_negrito = FontesLume.texto_negrito()
	atlas_icones = _textura_b64("res://modelos/fazenda/icones_interacao.png.b64.txt")


func _icone(indice: int) -> Texture2D:
	if atlas_icones == null or indice < 0:
		return null
	if cache_icones.has(indice):
		return cache_icones[indice]
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = atlas_icones
	atlas_tex.region = Rect2((indice % 8) * 128,
		(indice / 8) * 128, 128, 128)
	cache_icones[indice] = atlas_tex
	return atlas_tex

func _icone_item(item: String) -> Texture2D:
	return _icone(int(ICONES_ITENS.get(item, 0)))

func _aplicar_fonte(controle: Control, fonte: Font,
		tamanho: int, cor: Color) -> void:
	if fonte:
		controle.add_theme_font_override("font", fonte)
	controle.add_theme_font_size_override("font_size", tamanho)
	controle.add_theme_color_override("font_color", cor)

func _estilo(cor: Color, borda: Color, raio := 14,
		largura_borda := 3) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = borda
	estilo.set_border_width_all(largura_borda)
	estilo.set_corner_radius_all(raio)
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 8
	estilo.shadow_offset = Vector2(0, 3)
	return estilo

func _estilizar_botao(b: Button, principal := false) -> void:
	b.add_theme_stylebox_override("normal", _estilo(
		Color(0.23, 0.16, 0.10, 0.94) if principal else
		Color(0.96, 0.88, 0.70, 0.96),
		Color(0.85, 0.64, 0.30), 12, 2))
	b.add_theme_stylebox_override("hover", _estilo(
		Color(0.32, 0.22, 0.13, 0.97) if principal else
		Color(1.0, 0.93, 0.76, 0.98),
		Color(0.98, 0.76, 0.38), 12, 3))
	b.add_theme_stylebox_override("pressed", _estilo(
		Color(0.16, 0.11, 0.07, 0.98) if principal else
		Color(0.88, 0.76, 0.54, 0.98),
		Color(0.98, 0.76, 0.38), 12, 3))
	b.add_theme_stylebox_override("disabled", _estilo(
		Color(0.72, 0.66, 0.56, 0.82),
		Color(0.55, 0.47, 0.36), 12, 2))
	b.add_theme_color_override("font_hover_color",
		Color(1.0, 0.94, 0.80) if principal else
		Color(0.20, 0.13, 0.07))
	b.add_theme_color_override("font_pressed_color",
		Color(1.0, 0.94, 0.80) if principal else
		Color(0.20, 0.13, 0.07))
	b.add_theme_color_override("font_disabled_color",
		Color(0.42, 0.36, 0.28))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 52)
	b.add_theme_constant_override("h_separation", 12)

func _montar_hud_interacao(camada: CanvasLayer) -> void:
	camada_interacao = camada
	botao_prompt = Button.new()
	botao_prompt.custom_minimum_size = Vector2(330, 72)
	_aplicar_fonte(botao_prompt, fonte_corpo_negrito, 26,
		Color(1.0, 0.94, 0.80))
	_estilizar_botao(botao_prompt, true)
	botao_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	botao_prompt.offset_left = -165
	botao_prompt.offset_right = 165
	botao_prompt.offset_top = -172
	botao_prompt.offset_bottom = -100
	botao_prompt.visible = false
	botao_prompt.pressed.connect(func() -> void:
		_mostrar_resultado(interagir()))
	camada.add_child(botao_prompt)
	painel = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(
		Color(0.16, 0.11, 0.07, 0.96),
		Color(0.85, 0.64, 0.30), 20, 4))
	painel.set_anchors_preset(Control.PRESET_CENTER)
	painel.offset_left = -420
	painel.offset_right = 420
	painel.offset_top = -330
	painel.offset_bottom = 330
	painel.visible = false
	camada.add_child(painel)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top",
			"margin_bottom"]:
		margem.add_theme_constant_override(lado, 20)
	painel.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	margem.add_child(caixa)
	var cabecalho := HBoxContainer.new()
	cabecalho.add_theme_constant_override("separation", 14)
	caixa.add_child(cabecalho)
	painel_icone = TextureRect.new()
	painel_icone.custom_minimum_size = Vector2(64, 64)
	painel_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painel_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cabecalho.add_child(painel_icone)
	var titulos := VBoxContainer.new()
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(titulos)
	painel_titulo = Label.new()
	_aplicar_fonte(painel_titulo, fonte_titulo, 38,
		Color(1.0, 0.90, 0.66))
	titulos.add_child(painel_titulo)
	painel_subtitulo = Label.new()
	_aplicar_fonte(painel_subtitulo, fonte_corpo, 20,
		Color(0.92, 0.84, 0.68))
	painel_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulos.add_child(painel_subtitulo)
	var separador := HSeparator.new()
	separador.add_theme_stylebox_override("separator", _estilo(
		Color(0.85, 0.64, 0.30, 0.75),
		Color(0.85, 0.64, 0.30, 0.0), 2, 0))
	caixa.add_child(separador)
	painel_conteudo = VBoxContainer.new()
	painel_conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	painel_conteudo.add_theme_constant_override("separation", 8)
	caixa.add_child(painel_conteudo)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.icon = _icone(ICONES_ACOES["fechar"])
	fechar.custom_minimum_size = Vector2(0, 62)
	_aplicar_fonte(fechar, fonte_corpo_negrito, 24,
		Color(1.0, 0.94, 0.80))
	_estilizar_botao(fechar, true)
	fechar.pressed.connect(func() -> void: _fechar_painel())
	caixa.add_child(fechar)
	fade_dormir = ColorRect.new()
	fade_dormir.color = Color(0, 0, 0, 0)
	fade_dormir.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_dormir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(fade_dormir)

func _abrir_painel(tipo: String, alvo: Dictionary) -> void:
	painel_aberto = tipo
	painel_alvo = alvo
	painel.visible = true
	if tipo == "bau":
		bau_aberto_id = int(alvo["id"])
		tampa_alvo = deg_to_rad(-104.0)
		_som_evento("inventario_abrir")
	else:
		_som_evento("ui_clique")
	_montar_painel()
	_atualizar_prompt()

func _fechar_painel() -> void:
	if painel_aberto == "bau":
		tampa_alvo = 0.0
	painel_aberto = ""
	painel_alvo = {}
	painel.visible = false
	_cancelar_arrasto_item()
	_atualizar_prompt()

func _linha_painel(texto: String, icone: Texture2D,
		acao: Callable, ativo := true,
		item_arrastavel := "", origem := "") -> Button:
	var b := Button.new()
	b.text = texto
	b.icon = icone
	b.custom_minimum_size = Vector2(0, 64)
	_aplicar_fonte(b, fonte_corpo_negrito, 22,
		Color(0.20, 0.13, 0.07))
	_estilizar_botao(b)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.disabled = not ativo
	b.pressed.connect(func() -> void:
		if Time.get_ticks_msec() < suprimir_press_item_ate:
			return
		acao.call())
	if item_arrastavel != "":
		b.gui_input.connect(func(evento: InputEvent) -> void:
			_gui_arrasto_item(evento, item_arrastavel, origem))
	return b

func _rotulo_painel(texto: String, pai: Container,
		icone_indice := -1) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	if icone_indice >= 0:
		var icone := TextureRect.new()
		icone.texture = _icone(icone_indice)
		icone.custom_minimum_size = Vector2(40, 40)
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		linha.add_child(icone)
	var l := Label.new()
	l.text = texto
	_aplicar_fonte(l, fonte_corpo_negrito, 22,
		Color(1.0, 0.90, 0.66))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(l)
	pai.add_child(linha)

func _secao_bau(titulo: String, icone_indice: int) -> Dictionary:
	var secao := PanelContainer.new()
	secao.add_theme_stylebox_override("panel", _estilo(
		Color(0.96, 0.88, 0.70, 0.14),
		Color(0.85, 0.64, 0.30, 0.65), 14, 2))
	secao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	secao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top",
			"margin_bottom"]:
		margem.add_theme_constant_override(lado, 12)
	secao.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 8)
	margem.add_child(caixa)
	_rotulo_painel(titulo, caixa, icone_indice)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caixa.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista)
	return {"secao": secao, "lista": lista}

func _montar_painel() -> void:
	for filho in painel_conteudo.get_children():
		painel_conteudo.remove_child(filho)
		filho.free()
	zonas_drop.clear()
	if painel_aberto == "bau":
		var conteudo: Dictionary = baus.get(
			chave_bau(painel_alvo), {})
		painel_icone.texture = _icone(ICONES_ACOES["bau"])
		painel_titulo.text = "Baú"
		painel_subtitulo.text = "%d/12 pilhas · toque ou arraste 1 item entre baú e mochila" % conteudo.size()
		var colunas := HBoxContainer.new()
		colunas.add_theme_constant_override("separation", 14)
		colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		painel_conteudo.add_child(colunas)
		var sec_bau := _secao_bau("No baú", ICONES_ACOES["bau"])
		var sec_inv := _secao_bau("Mochila", 0)
		colunas.add_child(sec_bau["secao"])
		colunas.add_child(sec_inv["secao"])
		zonas_drop["bau"] = sec_bau["secao"]
		zonas_drop["inventario"] = sec_inv["secao"]
		if conteudo.is_empty():
			_rotulo_painel("(vazio — arraste da mochila)",
				sec_bau["lista"])
		for item in conteudo:
			var it: String = item
			sec_bau["lista"].add_child(_linha_painel(
				"%s  × %d" % [NOMES_ITENS.get(it, it),
					int(conteudo[it])], _icone_item(it),
				func() -> void:
					_mostrar_resultado(retirar(painel_alvo, it, 1)),
				true, it, "bau"))
		var todos: Array = inventario.keys()
		for item in todos:
			if _qtd_item(item) <= 0:
				continue
			var it2: String = item
			sec_inv["lista"].add_child(_linha_painel(
				"%s  × %d" % [NOMES_ITENS.get(it2,
					it2.capitalize()), _qtd_item(it2)],
				_icone_item(it2),
				func() -> void:
					_mostrar_resultado(depositar(painel_alvo, it2, 1)),
				true, it2, "inventario"))
	elif painel_aberto == "plantar":
		painel_icone.texture = _icone(ICONES_ACOES["plantar"])
		painel_titulo.text = "Plantar"
		painel_subtitulo.text = "1 semente por canteiro · regue com E · colha no estágio 3 (você tem %d sementes)" % _qtd_item("semente")
		for cultura in CULTURAS:
			var c: String = cultura
			painel_conteudo.add_child(_linha_painel(
				"%s\n1 semente" % CULTURAS[c], _icone_item(c),
				func() -> void:
					var r := plantar(painel_alvo["celula"], c)
					_mostrar_resultado(r)
					if r["ok"]:
						_fechar_painel(),
				_qtd_item("semente") >= 1))
	elif painel_aberto in ["bancada", "forja"]:
		var bancada: bool = painel_aberto == "bancada"
		painel_icone.texture = _icone(ICONES_ACOES[painel_aberto])
		painel_titulo.text = "Bancada de trabalho" if bancada else "Forja"
		painel_subtitulo.text = "Receitas do kit · custo e falta legíveis antes de fabricar"
		var rolagem := ScrollContainer.new()
		rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rolagem.horizontal_scroll_mode = \
			ScrollContainer.SCROLL_MODE_DISABLED
		painel_conteudo.add_child(rolagem)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lista.add_theme_constant_override("separation", 9)
		rolagem.add_child(lista)
		for receita in RECEITAS[painel_aberto]:
			var rec: Dictionary = receita
			var pode := true
			for item in rec["custo"]:
				if _qtd_item(item) < int(rec["custo"][item]):
					pode = false
			lista.add_child(_linha_painel(
				"%s\n%s%s" % [rec["nome"],
					_custo_texto(rec["custo"]),
					"" if pode else "  · falta material"],
				_icone_item(rec["id"]),
				func() -> void:
					_mostrar_resultado(fabricar(painel_aberto,
						rec["id"])), pode))
		_rotulo_painel("Mochila: " + _inventario_texto(), lista, 0)

func _gui_arrasto_item(evento: InputEvent, item: String,
		origem: String) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed:
			_iniciar_arrasto_item(item, origem, evento.position)
		else:
			_soltar_arrasto_item(evento.position)
	elif evento is InputEventScreenDrag:
		_mover_arrasto_item(evento.position)
	elif evento is InputEventMouseButton and \
			evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			_iniciar_arrasto_item(item, origem, evento.position)
		else:
			_soltar_arrasto_item(evento.position)
	elif evento is InputEventMouseMotion and \
			not arrasto_item.is_empty():
		_mover_arrasto_item(evento.position)

func _iniciar_arrasto_item(item: String, origem: String,
		pos: Vector2) -> void:
	arrasto_item = {"item": item, "origem": origem,
		"inicio": pos, "pos": pos, "ativo": false}

func _mover_arrasto_item(pos: Vector2) -> void:
	if arrasto_item.is_empty():
		return
	arrasto_item["pos"] = pos
	if not arrasto_item["ativo"] and \
			pos.distance_to(arrasto_item["inicio"]) > 18.0:
		arrasto_item["ativo"] = true
		_mostrar_fantasma_item()
	if arrasto_item["ativo"] and fantasma_item:
		fantasma_item.position = pos - Vector2(92, 38)

func _mostrar_fantasma_item() -> void:
	_cancelar_fantasma_item()
	fantasma_item = PanelContainer.new()
	fantasma_item.add_theme_stylebox_override("panel", _estilo(
		Color(0.96, 0.88, 0.70, 0.96),
		Color(0.85, 0.64, 0.30), 14, 3))
	fantasma_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fantasma_item.custom_minimum_size = Vector2(184, 76)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fantasma_item.add_child(linha)
	var icone := TextureRect.new()
	icone.texture = _icone_item(arrasto_item["item"])
	icone.custom_minimum_size = Vector2(56, 56)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(icone)
	var rotulo := Label.new()
	rotulo.text = NOMES_ITENS.get(arrasto_item["item"],
		arrasto_item["item"]) + " ×1"
	_aplicar_fonte(rotulo, fonte_corpo_negrito, 21,
		Color(0.20, 0.13, 0.07))
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(rotulo)
	camada_interacao.add_child(fantasma_item)
	fantasma_item.position = arrasto_item["pos"] - Vector2(92, 38)

func _cancelar_fantasma_item() -> void:
	if fantasma_item:
		fantasma_item.queue_free()
		fantasma_item = null

func _cancelar_arrasto_item() -> void:
	arrasto_item = {}
	_cancelar_fantasma_item()

func _soltar_arrasto_item(pos: Vector2) -> Dictionary:
	if arrasto_item.is_empty():
		return {"ok": false, "motivo": "sem arrasto"}
	var dados := arrasto_item.duplicate()
	_cancelar_arrasto_item()
	if not dados["ativo"]:
		return {"ok": false, "motivo": "toque sem arrasto"}
	suprimir_press_item_ate = Time.get_ticks_msec() + 350
	var destino := ""
	for nome in zonas_drop:
		var zona := zonas_drop[nome] as Control
		if zona and zona.get_global_rect().has_point(pos):
			destino = nome
			break
	if destino == "" or destino == dados["origem"]:
		_mostrar_resultado({"ok": false,
			"motivo": "solte na outra coluna"})
		return {"ok": false, "motivo": "fora da zona de soltar",
			"destino": destino}
	var resultado: Dictionary
	if dados["origem"] == "bau" and destino == "inventario":
		resultado = retirar(painel_alvo, dados["item"], 1)
	elif dados["origem"] == "inventario" and destino == "bau":
		resultado = depositar(painel_alvo, dados["item"], 1)
	else:
		resultado = {"ok": false, "motivo": "destino invalido"}
	_mostrar_resultado(resultado)
	resultado["arrastado"] = true
	resultado["origem"] = dados["origem"]
	resultado["destino"] = destino
	return resultado

func _inventario_texto() -> String:
	var partes: Array = ["%d madeira" % materiais["madeira"],
		"%d pedra" % materiais["pedra"]]
	for item in inventario:
		if item in ["madeira", "pedra_comum"] or int(inventario[item]) <= 0:
			continue
		partes.append("%d %s" % [int(inventario[item]),
			String(NOMES_ITENS.get(item, item)).to_lower()])
	return ", ".join(partes)


# ---------- auditoria Fase 3 (VM/Xvfb, nao S24) ----------
func _foto(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"res://capturas/fazenda-" + nome)
	print("captura fazenda-", nome)


func _check(nome: String, ok: bool, detalhe := "") -> void:
	if not relatorio.has("checks"):
		relatorio["checks"] = []
		relatorio["falhas"] = 0
	relatorio["checks"].append({"nome": nome, "ok": ok,
		"detalhe": detalhe})
	if not ok:
		relatorio["falhas"] = int(relatorio["falhas"]) + 1
	print(("OK  " if ok else "FALHA  "), nome, " | ", detalhe)


func _auditoria_fazenda() -> void:
	relatorio = {"checks": [], "falhas": 0}
	# estado de teste em memoria (save real intocado)
	inventario = {"madeira": 0, "pedra_comum": 0, "semente": 0,
		"ferro": 6, "carvao": 4, "kit_machadinha": 1}
	materiais = {"madeira": 0, "pedra": 0}
	vida = 100.0
	energia = 55
	moedas = 30
	hora_dia = 10.0
	dia = 1
	_aplicar_horario_visual(true)
	_atualizar_hud()
	await get_tree().process_frame
	_check("nino real + lote 28x20 (140 celulas)",
		jogador != null and jogador.name == "Nino"
		and COLS * ROWS == 140,
		"spawn entrada sul, placa FAZENDA")
	await _foto("01-lote.png")
	# recursos iniciais sem deadlock
	var r_lenha := coletar_inicial(recursos_iniciais[0])
	var r_pedra := coletar_inicial(recursos_iniciais[3])
	_check("lenha/pedra iniciais coletaveis",
		r_lenha["ok"] and r_pedra["ok"]
		and int(materiais["madeira"]) == 8
		and int(materiais["pedra"]) == 6,
		"+8 madeira +6 pedra")
	# cortar lenha com machadinha real
	jogador.position = arvores_lenha[2]["pos"] + Vector3(2.2, 0, 0)
	var r_corte := cortar_lenha()
	_check("cortar arvore entorno (machadinha kit)",
		r_corte["ok"] and int(materiais["madeira"]) == 10,
		"+2 madeira/golpe")
	# invalidos de apoio/custo
	_check("parede sem fundacao recusada",
		not colocar("parede_enxaimel", Vector2i(5, 4), 0)["ok"])
	_check("telhado sem parede recusado",
		not colocar("telhado_inclinado", Vector2i(5, 4), 0)["ok"])
	# casa 3x2 por acoes do sistema (materiais de teste)
	materiais = {"madeira": 220, "pedra": 120}
	feedback_ativo = false
	var acoes := [0]
	var falhas_casa: Array = []
	var por := func(peca: String, x: int, z: int, rot: int) -> void:
		var res := colocar(peca, Vector2i(x, z), rot, false)
		if res["ok"]:
			acoes[0] += 1
		else:
			falhas_casa.append(peca + ": " + String(res["motivo"]))
	for x in range(4, 7):
		for z in range(3, 5):
			por.call("fundacao_piso_madeira", x, z, 0)
	por.call("parede_janela", 4, 4, 0)
	por.call("parede_porta", 5, 4, 0)
	por.call("parede_enxaimel", 6, 4, 0)
	por.call("parede_enxaimel", 4, 3, 180)
	por.call("parede_janela", 5, 3, 180)
	por.call("parede_enxaimel", 6, 3, 180)
	por.call("parede_janela", 4, 3, 270)
	por.call("parede_enxaimel", 4, 4, 270)
	por.call("parede_enxaimel", 6, 3, 90)
	por.call("parede_janela", 6, 4, 90)
	for canto in [[4, 4, 0], [6, 4, 90], [6, 3, 180], [4, 3, 270]]:
		por.call("canto_pilar", canto[0], canto[1], canto[2])
	por.call("telhado_inclinado", 5, 4, 0)
	por.call("telhado_inclinado", 5, 3, 180)
	for canto in [[4, 4, 0], [6, 4, 90], [6, 3, 180], [4, 3, 270]]:
		por.call("telhado_canto_externo", canto[0], canto[1], canto[2])
	por.call("cumeeira", 5, 3, 0)
	por.call("cama", 4, 3, 0)
	por.call("cadeira", 5, 3, 90)
	por.call("bau", 6, 3, 0)
	por.call("bancada", 4, 4, 0)
	por.call("lanterna_parede", 5, 4, 0)
	por.call("fundacao_piso_pedra", 8, 4, 0)
	por.call("forja", 8, 4, 0)
	por.call("cerca_reta", 9, 7, 0)
	por.call("cerca_reta", 10, 7, 0)
	por.call("porteira", 9, 6, 270)
	por.call("solo_arado_seco", 2, 7, 0)
	por.call("solo_arado_seco", 3, 7, 0)
	feedback_ativo = true
	_check("casa 3x2 + props por acoes do sistema",
		falhas_casa.is_empty() and acoes[0] >= 38,
		"%d acoes, falhas=%s" % [acoes[0], str(falhas_casa)])
	_check("ocupado recusado",
		not colocar("fundacao_piso_pedra", Vector2i(5, 4), 0)["ok"])
	var fund := peca_na_celula(Vector2i(5, 4), "chao")
	_check("demolir fundacao com dependentes recusado",
		not demolir(fund)["ok"])
	# modo construir: fantasma valido/invalido + toque arrasta
	_definir_modo_construcao(true)
	selecionada = "cerca_reta"
	cursor = Vector2i(11, 7)
	rotacao = 0
	_atualizar_fantasma()
	var fantasma_ok := fantasma_valido
	cursor = Vector2i(5, 4)
	selecionada = "fundacao_piso_madeira"
	_atualizar_fantasma()
	_check("fantasma verde valido / vermelho ocupado",
		fantasma_ok and not fantasma_valido,
		"motivo=" + fantasma_motivo)
	selecionada = "cerca_reta"
	cursor = Vector2i(11, 7)
	_atualizar_fantasma()
	await _foto("02-construcao.png")
	# toque real: 1 dedo arrasta sem colocar
	var pecas_antes := colocadas.size()
	var press := InputEventScreenTouch.new()
	press.index = 3
	press.pressed = true
	press.position = Vector2(700, 400)
	_unhandled_input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = Vector2(820, 460)
	_unhandled_input(drag)
	var solta := InputEventScreenTouch.new()
	solta.index = 3
	solta.pressed = false
	solta.position = Vector2(820, 460)
	_unhandled_input(solta)
	_check("toque arrasta fantasma sem colocar",
		colocadas.size() == pecas_antes and arrastando_fantasma == false)
	_definir_modo_construcao(false)
	# demolir devolve + desfazer recoloca
	var antes_dem := materiais.duplicate()
	var dem := demolir_em(Vector2i(10, 7))
	var devolveu := int(materiais["madeira"]) - int(antes_dem["madeira"])
	var desfez := desfazer()
	_check("demolir devolve material + desfazer recoloca",
		dem["ok"] and devolveu == 2 and desfez["ok"],
		"devolveu %d madeira" % devolveu)
	# colisao parede + rota porta (Nino real, move_and_slide)
	jogador.position = Vector3(-5, 0, 2.5)
	await get_tree().physics_frame
	var z_min := 99.0
	for i in 90:
		jogador.velocity = Vector3(0, 0, -3.4)
		jogador.move_and_slide()
		z_min = minf(z_min, jogador.position.z)
		await get_tree().physics_frame
	_check("colisao parede nao atravessa", z_min > 0.0,
		"z_min=%.2f parede z=0" % z_min)
	jogador.position = Vector3(-3, 0, 1.5)
	await get_tree().physics_frame
	for i in 120:
		jogador.velocity = Vector3(0, 0, -3.4)
		jogador.move_and_slide()
		await get_tree().physics_frame
	_check("rota pela porta entra + sobe fundacao",
		jogador.position.z < -1.0, "z=%.2f y=%.2f" % [
			jogador.position.z, jogador.position.y])
	# telhado some no interior, volta fora
	await get_tree().create_timer(0.8).timeout
	var alpha_dentro := telhado_alpha
	var dentro := dentro_de_casa
	jogador.position = Vector3(1, 0, 7)
	await get_tree().create_timer(0.8).timeout
	_check("telhado some dentro / volta fora",
		dentro and alpha_dentro > 0.9 and telhado_alpha < 0.1,
		"dentro alpha=%.2f fora=%.2f internas=%d" % [
			alpha_dentro, telhado_alpha, celulas_internas.size()])
	jogador.position = Vector3(-3, 0.3, -2)
	cam_alvo = Vector3(-3, 0.6, -2)
	cam.size = 11.0
	_aplicar_camera()
	await get_tree().create_timer(0.8).timeout
	await _foto("03-interior.png")
	cam.size = 15.2
	# sentar na cadeira colocada
	jogador.position = Vector3(-3, 0.3, -1.2)
	await get_tree().process_frame
	await get_tree().process_frame
	var r_sentar := interagir()
	await get_tree().create_timer(0.9).timeout
	var perna_sentado := _grupo("perna_esq").rotation_degrees.x
	var r_levantar := interagir()
	await get_tree().create_timer(0.75).timeout
	_check("sentar cadeira (pivos Nino) + levantar",
		r_sentar["ok"] and perna_sentado < -60.0
		and r_levantar["ok"] and estado_interacao == "",
		"perna=%.0f graus r=%s alvo=%s" % [perna_sentado, str(r_sentar), str(alvo_interacao.get("peca", "?"))])
	# bau: depositar/retirar inventario real + painel
	inventario["trigo"] = 6
	var bau_p := peca_na_celula(Vector2i(6, 3), "prop")
	var r_dep := depositar(bau_p, "trigo", 4)
	var r_ret := retirar(bau_p, "trigo", 1)
	_check("bau depositar/retirar real",
		r_dep["ok"] and r_ret["ok"]
		and _qtd_item("trigo") == 3
		and int(baus[chave_bau(bau_p)]["trigo"]) == 3)
	jogador.position = Vector3(-1, 0.3, -1.2)
	await get_tree().process_frame
	interagir()
	await get_tree().create_timer(0.4).timeout
	await _foto("04-bau.png")
	_fechar_painel()
	# bancada/forja receitas reais
	var r_semente := fabricar("bancada", "semente")
	var r_dup := fabricar("bancada", "kit_machadinha")
	var r_espada := fabricar("forja", "kit_espada")
	var r_errada := fabricar("bancada", "kit_espada")
	_check("bancada sementes + forja espada kit, duplicado/outra estacao recusados",
		r_semente["ok"] and _qtd_item("semente") == 3
		and not r_dup["ok"] and r_espada["ok"]
		and _qtd_item("kit_espada") == 1 and not r_errada["ok"],
		"ferro=%d carvao=%d" % [_qtd_item("ferro"), _qtd_item("carvao")])
	jogador.position = Vector3(3, 0, -1.2)
	await get_tree().process_frame
	interagir()
	await get_tree().create_timer(0.5).timeout
	await _foto("05-forja.png")
	_fechar_painel()
	# plantacao: plantar/regar/virar dia/colher
	var r_plantar := plantar(Vector2i(2, 7), "trigo")
	var alvo_regar := peca_na_celula(Vector2i(2, 7), "cultura").duplicate()
	alvo_regar["acao"] = "regar"
	var r_regar := regar(alvo_regar)
	var r_regar2 := regar(alvo_regar)
	dia += 1
	_virar_dia()
	var estagio2 := int(plantacoes["2,7"]["estagio"])
	regar(alvo_regar)
	dia += 1
	_virar_dia()
	var estagio3 := int(plantacoes["2,7"]["estagio"])
	var alvo_colher := peca_na_celula(Vector2i(2, 7), "cultura").duplicate()
	alvo_colher["acao"] = "colher"
	var trigo_antes := _qtd_item("trigo")
	var r_colher := colher(alvo_colher)
	_check("plantacao plantar/regar/estagios/colher",
		r_plantar["ok"] and r_regar["ok"] and not r_regar2["ok"]
		and estagio2 == 2 and estagio3 == 3 and r_colher["ok"]
		and _qtd_item("trigo") == trigo_antes + 3
		and not plantacoes.has("2,7"),
		"estagios 1->2->3, +3 trigo +1 semente")
	# dormir na cama (climb real) + acordar
	hora_dia = 21.5
	energia = 35
	_aplicar_horario_visual(true)
	jogador.position = Vector3(-5, 0.3, -2.2)
	# play_place do plantar (0,8 s) bloqueia o climb: esperar
	await get_tree().create_timer(1.0).timeout
	var r_dormir := interagir()
	# llvmpipe: delta capado a poucos fps; avancar o relogio
	# da zona manualmente (climb/fade sao conduzidos por delta)
	for i in 40:
		if dormindo_fase == "dormindo" and energia == 100:
			break
		_process(0.25)
		await get_tree().process_frame
	var dormindo := dormindo_fase == "dormindo"
	var energia_acordou := energia
	var dia_acordou := dia
	var r_acordar := interagir()
	for i in 40:
		if dormindo_fase == "" and fade_alpha <= 0.0:
			break
		_process(0.25)
		await get_tree().process_frame
	_check("dormir cama (climb Nino) fade/dia/energia + acordar",
		r_dormir["ok"] and dormindo and energia_acordou == 100
		and r_acordar["ok"] and dormindo_fase == "" and fade_alpha <= 0.0,
		"dia=%d hora=%.1f fade=%.2f dormindo=%s energia=%s acordar=%s fase=%s" % [dia_acordou, hora_dia, fade_maximo_dormir, str(dormindo), str(energia_acordou), str(r_acordar), dormindo_fase])
	# save espelho: serializar -> limpar -> reaplicar identico
	plantar(Vector2i(3, 7), "cenoura")
	var canonico := layout_canonico()
	var serial := _serial_estado()
	_ez().fazenda_estado = serial
	_limpar_colocadas()
	plantacoes.clear()
	baus.clear()
	_aplicar_estado_salvo()
	_check("save v4 espelho layout+bau+plantacao identico",
		layout_canonico() == canonico
		and plantacoes.has("3,7")
		and int(baus.get(chave_bau(bau_p), {}).get("trigo", 0)) == 3,
		"%d pecas" % colocadas.size())
	# noite + culling quadrantes + draw calls
	hora_dia = 21.5
	_aplicar_horario_visual(true)
	jogador.position = Vector3(1, 0, 7)
	telhado_alpha = 0.0
	_aplicar_alpha_telhado()
	_atualizar_prompt()
	cam_alvo = Vector3(0, 0.6, 0)
	cam.size = 19.0
	_aplicar_camera()
	_aplicar_culling_quadrantes()
	await get_tree().create_timer(0.6).timeout
	await _foto("06-noite.png")
	var draws := int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var mm_total := 0
	for peca_mm in mm_por_peca:
		mm_total += (mm_por_peca[peca_mm] as Array).size()
	_check("noite emissivo/luzes + MultiMesh quadrantes + draws",
		_fator_noite() > 0.9 and luzes_lanterna.size() <= 10
		and mm_total > 0 and draws < 220,
		"draws=%d mm=%d luzes=%d pecas=%d" % [
			draws, mm_total, luzes_lanterna.size(), colocadas.size()])
	print("FAZENDA checks=", relatorio["checks"].size(),
		" falhas=", relatorio["falhas"], " draws=", draws,
		" pecas=", colocadas.size(), " (VM, nao S24)")


# ------------------------------------------------ corvo pet --
func _corvo_pet_criar() -> void:
	# So existe depois de conquistado no vilarejo (estado no
	# EstadoZona/save v4); --corvo-pet forca so p/ auditoria,
	# sem gravar save. Atravessa o loading com o Nino.
	var pet := bool(_ez().corvo_estado.get("pet", false)) \
		or "--corvo-pet" in OS.get_cmdline_user_args()
	if not pet or corvo_pet != null or jogador == null:
		return
	corvo_pet = CorvoPet.new()
	corvo_pet.name = "CorvoPetFazenda"
	add_child(corvo_pet)
	corvo_pet.setup(jogador, "seguir")


func _auditoria_corvo_pet() -> void:
	# VM/Xvfb, nao S24: segue o Nino no lote, pousa ao lado
	# com ele parado e espera fora quando ele entra em casa.
	relatorio = {"checks": [], "falhas": 0}
	_check("corvo_pet_fazenda_existe", corvo_pet != null
		and int(corvo_pet.corvo_info.get("tris", 0)) == 828,
		"pet=%s" % (corvo_pet != null))
	if corvo_pet == null:
		print("CORVO PET FAZENDA falhas=",
			int(relatorio.get("falhas", 0)))
		get_tree().quit(1)
		return
	jogador.position = Vector3(-6, 0, 6)
	for i in 30:
		corvo_pet.passo(0.1, false, false)
	for i in 50:
		jogador.position.x += 0.2
		corvo_pet.passo(0.1, false, false)
	var dist_andando := Vector2(corvo_pet.pos.x,
		corvo_pet.pos.z).distance_to(Vector2(
			jogador.position.x, jogador.position.z))
	_check("corvo_pet_fazenda_segue", dist_andando < 7.0,
		"dist=%.2f estado=%s" % [dist_andando,
			corvo_pet.estado])
	for i in 60:
		corvo_pet.passo(0.1, false, false)
	var dist_parado := Vector2(corvo_pet.pos.x,
		corvo_pet.pos.z).distance_to(Vector2(
			jogador.position.x, jogador.position.z))
	_check("corvo_pet_fazenda_pousa_perto",
		corvo_pet.estado == "chao" and dist_parado > 1.2
		and dist_parado < 3.6,
		"dist=%.2f estado=%s" % [dist_parado,
			corvo_pet.estado])
	# Nino entra na casa: corvo espera fora, onde estava.
	var fora: Vector3 = corvo_pet.pos
	jogador.position = Vector3(8, 0, -6)
	for i in 40:
		corvo_pet.passo(0.1, true, false)
	_check("corvo_pet_fazenda_espera_fora",
		corvo_pet.pos.distance_to(fora) < 0.6
		and corvo_pet.estado == "pousado",
		"pos=%s estado=%s" % [str(corvo_pet.pos),
			corvo_pet.estado])
	# Nino sai: corvo volta a acompanhar.
	for i in 80:
		corvo_pet.passo(0.1, false, false)
	var dist_volta := Vector2(corvo_pet.pos.x,
		corvo_pet.pos.z).distance_to(Vector2(
			jogador.position.x, jogador.position.z))
	_check("corvo_pet_fazenda_reencontra", dist_volta < 3.6,
		"dist=%.2f estado=%s" % [dist_volta, corvo_pet.estado])
	cam_alvo = jogador.position + Vector3(0, 0.9, 0)
	_aplicar_camera()
	await _foto("corvo-pet.png")
	print("CORVO PET FAZENDA checks=",
		(relatorio["checks"] as Array).size(), " falhas=",
		int(relatorio.get("falhas", 0)))
	get_tree().quit(1 if int(relatorio.get("falhas", 0)) > 0 else 0)


# ------------------------------------------------ ovelhas --
func _curral_em(pos: Vector3) -> Dictionary:
	# Area cercada: flood-fill a partir da borda do lote
	# sem atravessar cerca/porteira/parede (porteira conta
	# como fecho; a passagem fisica dela continua livre).
	# Celula nao alcancada = dentro de curral/casa cercada.
	if pos.x < -14.0 or pos.x >= 14.0 \
			or pos.z < -10.0 or pos.z >= 10.0:
		return {"dentro": false}
	var bloqueadas := {}
	for p in colocadas:
		if PECAS[p["peca"]]["tipo"] in ["cerca", "parede"]:
			bloqueadas[chave_aresta(p["celula"], p["rot"])] = true
	var vistos := {}
	var fila: Array = []
	for x in COLS:
		fila.append(Vector2i(x, 0))
		fila.append(Vector2i(x, ROWS - 1))
	for z in ROWS:
		fila.append(Vector2i(0, z))
		fila.append(Vector2i(COLS - 1, z))
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		if vistos.has(c) or not dentro(c):
			continue
		vistos[c] = true
		for rot in [0, 90, 180, 270]:
			if bloqueadas.has(chave_aresta(c, rot)):
				continue
			fila.append(c + direcao(rot))
	var celula := Vector2i(
		clampi(floori((pos.x + 14.0) / 2.0), 0, COLS - 1),
		clampi(floori((pos.z + 10.0) / 2.0), 0, ROWS - 1))
	if vistos.has(celula):
		return {"dentro": false, "celula": celula}
	# Regiao: componente cercada desta celula.
	var regiao: Array = []
	var vistos_r := {}
	var fila_r: Array = [celula]
	while not fila_r.is_empty():
		var c2: Vector2i = fila_r.pop_back()
		if vistos_r.has(c2) or vistos.has(c2) or not dentro(c2):
			continue
		vistos_r[c2] = true
		regiao.append(c2)
		for rot in [0, 90, 180, 270]:
			if bloqueadas.has(chave_aresta(c2, rot)):
				continue
			fila_r.append(c2 + direcao(rot))
	return {"dentro": true, "celula": celula, "regiao": regiao}


func _ovelhas_criar() -> void:
	# Residentes do curral + a que segue com trigo
	# (ovelhas.gd). Lobos nao entram nesta zona: residente
	# cercada esta protegida por construcao.
	if ovelhas != null:
		ovelhas.queue_free()
		ovelhas = null
	if jogador == null:
		return
	ovelhas = Ovelhas.new()
	ovelhas.name = "OvelhasFazenda"
	add_child(ovelhas)
	ovelhas.prompt_proprio = false  # prompt nativo (E)
	ovelhas.setup("fazenda", jogador, _ez())
	ovelhas.dia_fn = func() -> int: return dia
	ovelhas.modo_fn = func() -> String:
		return "correndo" if jogador.get_meta("is_running", false) == true \
			else "normal"
	ovelhas.altura_fn = func(p: Vector3) -> float:
		return _altura_chao(p)
	ovelhas.banner_fn = func(t: String) -> void: _banner(t)
	ovelhas.somar_item_fn = func(item: String, delta: int) -> void:
		_somar_item(item, delta)
	ovelhas.gravar_fn = func() -> void: _gravar()
	ovelhas.curral_fn = func(p: Vector3) -> Dictionary:
		return _curral_em(p)
	ovelhas.centro_celula_fn = func(c: Vector2i) -> Vector3:
		return centro(c)
	ovelhas.montar()


func _auditoria_ovelhas() -> void:
	# VM/Xvfb, nao S24: seguir ate o curral cercado vira
	# residente salvo sem duplicar, pasta dentro, tosquia+
	# crescimento, receita da tesoura, abate com dano do
	# kit, curral fechado (sem lobos nesta zona).
	relatorio = {"checks": [], "falhas": 0}
	var estado_antes: Dictionary = \
		_ez().ovelhas_estado.duplicate(true)
	var inv_ez_antes: Dictionary = _ez().inventario.duplicate(true)
	var equipado_antes := String(_ez().item_equipado)
	var dia_antes := dia
	inventario = {"madeira": 0, "pedra_comum": 0, "trigo": 2,
		"tesoura": 0, "la": 0, "carne_cordeiro": 0, "couro": 0,
		"ferro": 4, "kit_espada": 1}
	_ez().inventario = inventario
	materiais = {"madeira": 999, "pedra": 999}
	dia = 5
	# Curral 3x3 celulas (9..11, 6..8) com porteira a sul.
	feedback_ativo = false
	for x in [9, 10, 11]:
		colocar("cerca_reta", Vector2i(x, 6), 180, false)
		if x == 10:
			colocar("porteira", Vector2i(x, 8), 0, false)
		else:
			colocar("cerca_reta", Vector2i(x, 8), 0, false)
	for y in [6, 7, 8]:
		colocar("cerca_reta", Vector2i(9, y), 270, false)
		colocar("cerca_reta", Vector2i(11, y), 90, false)
	feedback_ativo = true
	var dentro_curral := _curral_em(centro(Vector2i(10, 7)))
	var fora_curral := _curral_em(centro(Vector2i(10, 9)))
	_check("curral_fechado_protege",
		bool(dentro_curral.get("dentro", false))
		and (dentro_curral.get("regiao", []) as Array).size() == 9
		and not bool(fora_curral.get("dentro", true)),
		"regiao cercada 3x3 com porteira; sem lobos na fazenda")
	# Seguindo com trigo entra pela porteira e vira residente.
	_ez().ovelhas_estado = Ovelhas.normalizar_estado({
		"seguindo": {"id": 0, "cor": "creme", "tosquia_dia": -1}})
	_ez().item_equipado = "trigo"
	jogador.position = centro(Vector2i(10, 9)) + Vector3(0, 0, 1.2)
	jogador.rotation_degrees.y = 180.0
	_ovelhas_criar()
	_check("seguindo_chega_fazenda",
		ovelhas.contar("seguindo") == 1,
		"atravessou o loading atras do Nino")
	var destino := centro(Vector2i(10, 7))
	for i in 80:
		jogador.position = jogador.position.move_toward(
			destino, 0.22)
		ovelhas.passo(0.1)
		if ovelhas.contar("residente") == 1:
			break
	for i in 30:
		ovelhas.passo(0.1)
	_check("curral_vira_residente",
		ovelhas.contar("residente") == 1
		and ovelhas.contar("seguindo") == 0
		and (_ez().ovelhas_estado["residentes"] as Array).size() == 1,
		"residente salva no estado, seguindo limpo")
	cam_alvo = centro(Vector2i(10, 7)) + Vector3(0, 0.9, 0)
	_aplicar_camera()
	await _foto("ovelhas-curral.png")
	# Recarregar a zona: residente volta uma so vez.
	_ovelhas_criar()
	_check("residente_sem_duplicar",
		ovelhas.contar("residente") == 1
		and ovelhas.contar("seguindo") == 0,
		"1 residente apos recarregar")
	# Pasta dentro do curral (nunca sai da regiao cercada).
	var residente: Dictionary = ovelhas.primeira("residente")
	var saiu := false
	for i in 300:
		ovelhas.passo(0.1)
		if not bool(_curral_em(
				(residente["no"] as Node3D).position) \
				.get("dentro", false)):
			saiu = true
	_check("residente_pasta_no_curral", not saiu,
		"30 s de pasto dentro da cerca")
	# Tosquia pelo prompt nativo (E) + crescimento em dias.
	inventario["tesoura"] = 1
	jogador.position = (residente["no"] as Node3D).position \
		+ Vector3(0, 0, 1.8)
	var alvo_prompt := _alvo_proximo()
	var r_tosquia := interagir()
	_check("tosquia_prompt_fazenda",
		String(alvo_prompt.get("acao", "")) == "tosquiar"
		and bool(r_tosquia.get("ok", false))
		and int(inventario.get("la", 0)) == 1
		and not Ovelhas.tem_la(
			int(residente["tosquia_dia"]), dia),
		"prompt E tosquiar, +1 la")
	await _foto("ovelhas-tosquiada.png")
	dia += Ovelhas.CRESCIMENTO_DIAS
	ovelhas.passo(0.1)
	_check("la_cresce_dias_fazenda",
		int(residente["tosquia_dia"]) == -1,
		"la de volta apos %d dias" % Ovelhas.CRESCIMENTO_DIAS)
	# Receita da tesoura na forja (duplicada recusada).
	var r_dup := fabricar("forja", "tesoura")
	inventario["tesoura"] = 0
	materiais["madeira"] = 5
	var ferro_antes := int(inventario.get("ferro", 0))
	var r_tesoura := fabricar("forja", "tesoura")
	_check("tesoura_forja",
		not bool(r_dup.get("ok", true))
		and bool(r_tesoura.get("ok", false))
		and int(inventario.get("tesoura", 0)) == 1
		and int(inventario.get("ferro", 0)) == ferro_antes - 2,
		"2 ferro + 1 madeira, uma so")
	# Abate da residente com dano do kit (U/Cortar).
	_ez().item_equipado = "kit_espada"
	jogador.position = (residente["no"] as Node3D).position \
		+ Vector3(0, 0, 1.6)
	cortar_lenha()
	var r_abate := cortar_lenha()
	_check("abate_residente_drops",
		String(r_abate.get("acao", "")) == "abater_ovelha"
		and float(residente["vida"]) <= 0.0
		and int(inventario.get("carne_cordeiro", 0)) == 2
		and int(inventario.get("couro", 0)) == 1
		and (_ez().ovelhas_estado["residentes"] as Array).is_empty(),
		"+2 carne de cordeiro +1 couro, residente removida")
	_ovelhas_criar()
	_check("residente_morta_nao_volta",
		ovelhas.contar("residente") == 0,
		"sem residente apos recarregar")
	# Restaura estado real (save intocado na auditoria).
	_ez().ovelhas_estado = estado_antes
	_ez().inventario = inv_ez_antes
	_ez().item_equipado = equipado_antes
	dia = dia_antes
	print("OVELHAS FAZENDA checks=", relatorio["checks"].size(),
		" falhas=", relatorio["falhas"], " (VM/Xvfb, nao S24)")
	get_tree().quit(1 if int(relatorio["falhas"]) > 0 else 0)



# ------------------------------------------------ camera contexto --
func _auditoria_camera_contexto() -> void:
	# VM/Xvfb, nao S24: corre depois da auditoria --fazenda
	# (regressao; a casa 3x2 dela fica montada) e mede o
	# interior: antes 15,2 -> depois 10,8 com ease-out
	# lento; zoom da construcao respeitado e regresso sem
	# corte ate 15,2 exato no lote aberto.
	var contagem := [int(relatorio.get("falhas", 0))]
	var ok := func(nome: String, cond: bool,
			detalhe: String) -> void:
		if not cond:
			contagem[0] += 1
		print(("OK  " if cond else "FALHA  "), nome, " | ",
			detalhe)
	hora_dia = 10.0
	_aplicar_horario_visual(true)
	jogador.position = Vector3(-3, 0.3, -2)
	cam_alvo = jogador.position + Vector3(0, 0.9, 0)
	await get_tree().create_timer(0.8).timeout
	var ctx := _camera_contexto_atual()
	cam.size = 15.2
	_aplicar_camera()
	await _foto("camera-contexto-interior-antes.png")
	var med := CameraContexto.medir_transicao(15.2,
		CameraContexto.tamanho_alvo(ctx))
	var max_passo := 0.0
	var monotono := true
	for i in 360:
		var antes := cam.size
		_camera_contexto_passo(1.0 / 60.0)
		max_passo = maxf(max_passo, absf(cam.size - antes))
		if cam.size > antes:
			monotono = false
	_aplicar_camera()
	await _foto("camera-contexto-interior-depois.png")
	ok.call("camera_casa_construida_aproxima",
		ctx == "casa_construida" and absf(cam.size - 10.8) < 0.001
			and monotono and max_passo < 0.10
			and float(med["t90"]) > 1.0
			and float(med["t90"]) < 2.5,
		"contexto=%s 15.2->%.2f t90=%.2fs max_passo=%.3f"
			% [ctx, cam.size, float(med["t90"]), max_passo])
	# Zoom do jogador na construcao manda: passo nao mexe;
	# sair nao salta, devolve por easing ate ao aberto.
	jogador.position = Vector3(1, 0, 7)
	_definir_modo_construcao(true)
	cam.size = 20.0  # pinca do jogador simulada
	_camera_contexto_passo(1.0)
	var zoom_respeitado := absf(cam.size - 20.0) < 0.001
	_definir_modo_construcao(false)
	var sem_salto := absf(cam.size - 20.0) < 0.001
	for i in 360:
		_camera_contexto_passo(1.0 / 60.0)
	ok.call("camera_construcao_zoom_respeitado",
		zoom_respeitado and sem_salto
			and camera_contexto == "aberto"
			and absf(cam.size - 15.2) < 0.001,
		"pinca 20.0 intacta, regresso -> %.2f contexto=%s"
			% [cam.size, camera_contexto])
	print("CAMERA CONTEXTO FAZENDA falhas=", contagem[0],
		" (VM/Xvfb, nao S24)")
	get_tree().quit(1 if contagem[0] > 0 else 0)
