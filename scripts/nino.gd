extends CharacterBody3D
## Nino — personagem de blocos, original. Visual da folha de
## referência do Marcelo (2026-12-13, expressão determinada):
## explorador voxel de cabeça grande, cabelo castanho escuro com
## volume, camisa azul clara, lenço laranja, mochila castanha
## sempre nas costas, calça cargo, botas e relógio — construído
## em scripts/nino_visual.gd sobre os mesmos pivôs, no _ready.
## Pivôs de verdade nos braços e nas pernas, leve inclinação para
## a frente ao andar, olhar ao redor parado e piscar.
## Física igual: cápsula r=0.25 h=1.7 em (0, 0.85, 0), SPEED 5.0,
## velocity + move_and_slide(), gravidade. Sem combate, sem inventário.
## Com tocha equipada (set_torch_equipped), o braço direito fica
## levantado para a frente a segurar a tocha (~57°) e não balança.
## Com FERRAMENTA equipada vale a MESMA regra (correção do machado
## "grudado" na foto do telemóvel): o braço direito fica levantado
## a segurar a ferramenta e a ferramenta fica vertical no mundo
## (ver tools.gd, que compensa a rotação do braço como a tocha) —
## nunca a pender ao longo do antebraço. A tocha passa então para
## a mão esquerda, também levantada. Cada ferramenta tem o seu
## golpe (ver play_swing), que parte da pose de segurar e volta a ela.
## Animações novas (todas por interpolação de rotação/escala/
## posição dos pivôs que já existiam, sem assets novos):
## - ACORDAR (intro): começa deitado no bote salva-vidas a cada sessão nova;
##   ao mexer o joystick/teclado levanta-se devagar (~1,5 s).
## - PEGAR: ao Coletar, inclina-se para a frente e estende os
##   braços para baixo (~0,6 s); o nó some no ponto mais baixo.
## - COLOCAR: ao Confirmar uma construção, ajoelha-se e estende
##   os braços para a frente (~0,8 s); a construção sólida surge
##   no momento em que as mãos chegam ao chão.
## - EMPURRAR (bloco do puzzle, 2026-12-14): pose em código nos
##   pivôs existentes — entra no lado de contato, mãos no bloco,
##   tronco inclinado, pernas firmes a dar passos curtos e
##   tremor leve de esforço enquanto desliza sincronizado com o
##   bloco (~0,95 s: aproximação, empurrão e soltar).
## - DEITAR/DORMIR: ao Dormir, deita-se na cama (olhos fechados)
##   e só depois vem o fade; ao amanhecer levanta-se devagar.
## - AGACHAR: botão "Agachar" (segurar) ou tecla Q/Ctrl — o corpo
##   TODO baixa ~24% (tronco, cabeça e braços descem com os
##   quadris), velocidade cai para 2,5 (agachar a andar também).
## - PULAR: botão "Pular" ou Espaço — salto com física de verdade
##   (velocidade vertical 7,5, gravidade 20), pernas encolhidas e
##   um pequeno "squash" ao aterrar. Não pula agachado, deitado,
##   a colocar, nem a acordar. A água continua bloqueada pela
##   colisão — não dá para pular por cima dela.
## - IDLE LONGO (2026-12-20): parado e livre, olha ao redor
##   com amplitude maior aos 8 s, alonga aos 12 s, boceja aos
##   15,2 s e senta no chão a partir dos 21 s. É só pose visual:
##   não bloqueia input, física, coleta nem construção; qualquer
##   movimento/ação desfaz a pose depressa. Com ferramenta/tocha
##   ou Reduzir movimento, fica só o olhar calmo.
## AnimationTree (Onda 2 item 3, faseado — só Parado/Andar/Pular):
## a árvore SÓ mistura as poses de locomoção e SÓ é dona das
## pernas e do tronco (rotação/posição/escala do CorpoGrupo). O
## CÓDIGO decide o estado (travel a partir de move_direction /
## is_on_floor) e continua dono dos braços (balanço e segurar a
## -1,0 rad), da cabeça (olhar/piscar), dos pivôs (seguem o
## tronco) e de todos os estados especiais (deitar/acordar/
## dormir, pegar, colocar, golpes, agachar, tremer, squash). O
## PIVÔ NO QUADRIL (correção do levantar desconectado): o
## CorpoGrupo pivota em (0, 0,52, 0) — o MESMO ponto dos pivôs
## das pernas — e os filhos do tronco estão deslocados -0,52.
## Antes o pivô era a origem (pés): ao levantar/pegar/colocar,
## a base do tronco varria para longe dos quadris (excesso
## medido 0,52 ao levantar, 0,22 ao pegar, em unidades locais)
## e o tronco lia-se descolado das pernas. Com o pivô no
## quadril, tronco e pernas rodam em torno do mesmo ponto em
## todas as poses; a altura do quadril (body_y) é um desvio a
## partir de HIP_Y e os pivôs das pernas ficam sempre nela.
## _animate original fica como FALLBACK: com a árvore desligada
## (_usar_arvore = false) ou a ceder (estado especial), ele volta
## a animar pernas e tronco como antes — nada dele foi apagado.
## A árvore só assume quando a pose do código já está perto da
## pose da árvore (pernas/tronco ~0), via playback.start() — sem
## salto a partir de pose parada obsoleta. Pular NÃO anima a
## posição Y do Nino (a física é dona do salto). Braços livres
## com a árvore ativa seguem as pernas reais em oposição, para
## o balanço continuar sincronizado; no ar ficam a -0,6.

const SPEED := 5.0
const CROUCH_SPEED := 2.5
const GRAVITY := 20.0
const JUMP_VELOCITY := 7.5
const ACELERACAO := 18.0
const DESACELERACAO := 24.0
const CONTROLO_AR := 10.0
const JANELA_BUFFER_SALTO := 0.15
const JANELA_COYOTE := 0.12
# Segurança: fora da água (a água bloqueia antes, em |x|,|z| ~ 29.5).
# Exportado (Tarefa 5D): a ilha principal usa 30.5 em todos os
# lados (Fase 1, ilha 60x60: era 12.5); a cena de exploração
# liberta só o leste com island_limit_east (-1.0 = usa
# island_limit). Fase 2: o setor foi re-medido (offset +46 X) e
# main.gd define island_limit_east = 55,0 em produção; o valor
# 35,0 da exploração (offset +26) ficou dentro da ilha nova e
# já não se usa.
@export var island_limit := 23.5
@export var island_limit_east := -1.0

var move_direction := Vector3.ZERO
var _walk_phase := 0.0
# Andar corrigido (2026-12-22, "Nino não anda ele flutua"):
# no vilarejo o movimento é externo (sem move_and_slide),
# por isso is_on_floor() era sempre false: o código punha as
# pernas encolhidas de salto (-0,9) e a AnimationTree nunca
# assumia (esperava pernas ~0) — Nino deslizava a flutuar
# com os pés 7-11 cm acima do chão. Agora o modo externo
# conta como chão (_no_chao) e a passada é do código,
# sincronizada com a DISTÂNCIA real percorrida (fase avança
# por metros, não por relógio): amplitude cresce com a
# velocidade, joelho dobra no balanço e o quadril segue a
# extensão da bota plantada. A árvore fica com Parado/Pular.
var _pos_anterior := Vector3.ZERO
var _velocidade_andar := 0.0
var _gait_amount := 0.0
var _canela_esq: Node3D
var _canela_dir: Node3D
var _tornozelo_esq: Node3D
var _tornozelo_dir: Node3D
# Vilarejo: diálogo/pesca/mira bloqueiam o idle longo
# (sentar a pescar ou a meio de um diálogo lia errado).
var idle_bloqueado_externo := false
var _idle_time := 0.0
var _blink_timer := 3.0
var _blink_t := 0.0
# Idle longo: quantidades 0..1 de cada gesto. São estado
# próprio (não só função do relógio) para a pose sair suave
# quando o jogador mexe, sem estalo nem atraso de controlo.
const IDLE_OLHAR_LONGO_INICIO := 8.0
const IDLE_ALONGAR_INICIO := 12.0
const IDLE_ALONGAR_FIM := 15.2
const IDLE_BOCEJAR_INICIO := 15.2
const IDLE_BOCEJAR_FIM := 18.4
const IDLE_SENTAR_INICIO := 21.0
const IDLE_SENTADO_EM := 24.0
var _olhar_longo_amount := 0.0
var _alongar_amount := 0.0
var _bocejar_amount := 0.0
var _sentado_amount := 0.0
var _reduzir_movimento := false
var _boca_bocejo: MeshInstance3D
# Tocha equipada: o braço direito segura-a levantada (ver _animate).
var _has_torch := false
# Ferramenta equipada: vai para a mão direita; a tocha passa para
# a mão esquerda (ver tools.gd). Sem ferramenta, a tocha volta à direita.
var _torch_left := false
var _tool_equipped := false
# Animação de ferramenta: golpe com a ferramenta equipada.
var _swing_t := 0.0
var _swing_kind := ""
const SWING_DUR := 0.55

# Braço direito levantado para a frente a segurar a tocha:
# rotation.x = -1.0 rad (~57°) leva a mão para a frente e para cima.
const TORCH_ARM_ROT_X := -1.0

# AnimationTree (Onda 2 item 3): tempos de mistura (xfade) das
# transições, em segundos — os mesmos do protótipo do laboratório
# (laboratorio_visual/animacao/animacao_nino.gd), já medidos lá
# (maior salto de perna 0,188 rad/passo durante o blend).
const XFADE_PARADO_ANDAR := 0.20
const XFADE_ANDAR_PARADO := 0.20
const XFADE_ANDAR_PULAR := 0.15
const XFADE_PULAR_ANDAR := 0.20
const XFADE_PULAR_PARADO := 0.25
const XFADE_PARADO_PULAR := 0.15

# AnimationTree: nós construídos em _ready; a árvore começa
# desligada e só assume por _animate (ver o bloco da árvore lá).
var _usar_arvore := true
var _anim_player: AnimationPlayer
var _arvore: AnimationTree
var _playback: AnimationNodeStateMachinePlayback
var _arvore_ativa := false
var _estado_arvore := ""

# Durações das animações novas.
const WAKE_DUR := 1.5
const PICKUP_DUR := 0.6
const PLACE_DUR := 0.8
const LIE_ROT := 1.45  # ~83°: corpo deitado na horizontal.
# Pernas deitadas a ~87° (quase planas no chão). O SINAL é o
# mesmo do tronco (-): a cabeça vai para -Z local e os pés
# para +Z local, lados opostos. Com sinal trocado (+LIE_ROT,
# como estava) os pés apontavam para -Z e as pernas ficavam
# dobradas por baixo do tronco, escondidas (screenshot do
# S24, 2026-12-12: "Onde estão as pernas do personagem?").
const LIE_LEG_ROT := 1.52
# Pivô do tronco = quadril (mesmo ponto dos pivôs das pernas).
const HIP_Y := 0.52
# Altura do quadril deitado: com as pernas a 87°, o fundo
# das pernas/sapatos fica a ~0,004 acima da origem e o do
# tronco a ~0,006 abaixo — ambos a descansar no chão/cama
# sem atravessar (medido na sonda auditar_pernas_deitado).
const LIE_HIP_Y := 0.19

# Estados: deitado na intro, a acordar, a dormir na cama,
# a pegar, a colocar, agachado, a pedir salto, squash ao aterrar.
var _intro_lying := true
var modo_externo := false  # vilarejo: movimento externo, animação aqui
# Intro do cruzeiro: Nino acorda deitado dentro do bote
# salva-vidas e, ao levantar, desliza para este alvo livre
# ao lado do bote (main.gd define; ZERO = levantar no sitio).
var intro_wake_to := Vector3.ZERO
var _waking := false
var _wake_t := 0.0
var _sleeping := false
var _lie_amount := 1.0
var _pickup_t := 0.0
var _place_t := 0.0
var _crouch_held := false
var _jump_requested := false
var _buffer_salto_t := 0.0
var _coyote_t := 0.0
var _squash_t := 0.0
var _was_on_floor := true
# Subir para a cama: deslize suave (0,7 s) da posição atual até
# ao lugar de dormir NA cama (não um teleporte seco, e não a
# andar — a colisão da cama bloquearia o caminho até ao centro).
var _going_to_bed := false
# Tremer de frio (calor da noite, warmth.gd): só animação — o
# corpo vibra levemente quando o calor está a 25 ou menos.
var _shivering := false
var _shiver_phase := 0.0
# Coleta do Livro da Luz (livro_templo.gd): API pública
# begin_book_pickup/set_book_arms/end_book_pickup. Bloqueia o
# movimento, vira para o altar e levanta os dois braços a
# -1,18 rad (tocha na esquerda / ferramenta na direita
# acompanham os pivôs e ficam verticais, como sempre — a
# compensação de rotação da tocha/ferramenta já existe).
# _book_amount interpola a pose em _animate; o tronco continua
# a pivotar no quadril, ligado às pernas.
var _book_block := false
var _book_yaw := 0.0
var _book_arms := false
var _book_amount := 0.0
# Empurrar o bloco do puzzle (livro_templo.gd): API pública
# begin_push/is_pushing/get_push_amount/cancel_push. O livro
# sincroniza os tweens de posição (Nino + bloco) com esta
# linha do tempo; a pose (braços/trono/pernas) é daqui.
var _push_block := false
var _push_yaw := 0.0
var _push_t := 0.0
var _push_amount := 0.0
const PUSH_DUR := 0.95
const PUSH_APPROACH := 0.18
const PUSH_SLIDE_END := 0.73


func set_shivering(v: bool) -> void:
	_shivering = v


func set_reduzir_movimento(v: bool) -> void:
	# Acessibilidade: sem gestos grandes nem sentar sozinho;
	# o olhar calmo e o respiro continuam.
	_reduzir_movimento = v


func get_idle_longo_fase() -> String:
	if _sentado_amount > 0.65:
		return "sentado"
	if _bocejar_amount > 0.35:
		return "bocejar"
	if _alongar_amount > 0.35:
		return "alongar"
	if _olhar_longo_amount > 0.35:
		return "olhar"
	return "parado"


func get_sentado_amount() -> float:
	return _sentado_amount
var _bed_t := 0.0
const BED_CLIMB_DUR := 0.7
var _bed_from := Vector3.ZERO
var _bed_to := Vector3.ZERO
var _bed_yaw_from := 0.0
var _bed_yaw_to := 0.0
# Acordar: deslizar do lugar de dormir até ao lado da cama.
var _wake_from := Vector3.ZERO
var _wake_to := Vector3.ZERO
var _wake_has_target := false
# Altura do corpo deitado sobre a cama: o topo da cama está a
# y=1,22 (corpo a y=1,0 + 0,22); com a origem a 1,23 o fundo
# do tronco (LIE_HIP_Y - 0,006, x escala 1,3) descansa sobre
# a cama, as pernas ficam logo acima dela e a cabeça sobre
# o travesseiro.
const SLEEP_Y := 0.23 # acima do chão da cama (migração: cama na altura do terreno)


func set_torch_equipped(v: bool) -> void:
	_has_torch = v


func set_torch_left(v: bool) -> void:
	# Tocha na mão esquerda (quando há ferramenta na direita).
	_torch_left = v


func set_tool_equipped(v: bool) -> void:
	_tool_equipped = v


func begin_book_pickup(yaw: float) -> bool:
	# Começa a coleta do livro: parado, virado para o altar,
	# braços levantados. Devolve false se estiver deitado/a
	# acordar/a dormir/a subir para a cama/a colocar.
	if _intro_lying or _sleeping or _waking or _going_to_bed or _place_t > 0.0 or _push_block:
		return false
	_book_block = true
	_book_yaw = yaw
	_book_arms = true
	_crouch_held = false
	_jump_requested = false
	_buffer_salto_t = 0.0
	velocity = Vector3.ZERO
	move_direction = Vector3.ZERO
	return true


func set_book_arms(v: bool) -> void:
	# Levanta/baixa os braços da coleta (o livro volta ao altar
	# com os braços a descer; o movimento só volta no fim).
	_book_arms = v


func end_book_pickup() -> void:
	# Fim da coleta: movimento devolvido, braços descem.
	_book_block = false
	_book_arms = false


func is_book_pickup() -> bool:
	return _book_block


func get_book_amount() -> float:
	return _book_amount


func begin_push(yaw: float) -> bool:
	# Começa o empurrão do bloco: bloqueia o controlo, vira
	# para o bloco e entra na pose de esforço. Devolve false
	# se estiver ocupado (deitado/livro/colocar/outro empurrão)
	# — o livro cancela o empurrão sem mover o bloco.
	if _intro_lying or _sleeping or _waking or _going_to_bed or _place_t > 0.0 or _book_block or _push_block:
		return false
	_push_block = true
	_push_yaw = yaw
	_push_t = 0.0
	_crouch_held = false
	_jump_requested = false
	_buffer_salto_t = 0.0
	velocity = Vector3.ZERO
	move_direction = Vector3.ZERO
	return true


func cancel_push() -> void:
	_push_block = false
	_push_t = 0.0


func is_pushing() -> bool:
	return _push_block


func get_push_amount() -> float:
	return _push_amount


func play_swing(kind: String) -> void:
	# Golpe com a ferramenta (~0,55 s): machado/picareta (por cima),
	# facão (golpe lateral) ou pá (cavar). Não bloqueia o movimento,
	# mas bloqueia outra coleta até acabar (ver is_swinging).
	if _intro_lying or _sleeping or _waking or _place_t > 0.0 or _book_block or _push_block:
		return
	_swing_kind = kind
	_swing_t = SWING_DUR


func is_swinging() -> bool:
	return _swing_t > 0.0


func is_busy() -> bool:
	# Ocupado: não pode andar, coletar nem criar.
	return _intro_lying or _waking or _sleeping or _going_to_bed or _place_t > 0.0 or _book_block or _push_block


func is_lying() -> bool:
	return _intro_lying or _sleeping or _waking


func is_sleeping() -> bool:
	return _sleeping


func is_going_to_bed() -> bool:
	return _going_to_bed


func climb_into_bed(bed_pos: Vector3, bed_rot: float) -> bool:
	# Subir para a cama ANTES de deitar: deslize suave (0,7 s) até
	# ao lugar de dormir, alinhado com a cama — cabeça no travesseiro.
	# A cama tem 2,7 de comprimento ao longo do seu eixo X local e
	# o travesseiro está no extremo -X (local x=-0,90). O corpo
	# deitado estende-se ~1,83 (cabeça, já com a escala 1,3) a
	# partir do quadril, ao longo do -Z local do Nino; com
	# yaw = rot + 90°, o -Z local aponta para o -X da cama, por
	# isso a origem fica a +0,58 do centro (cabeça sobre o
	# travesseiro, pés dentro da ponta da cama) e a y=SLEEP_Y,
	# com o tronco a descansar sobre a cama. (Antes do pivô no
	# quadril a origem ficava a +1,20: o corpo deitado esticava
	# 0,52 locais a mais, que era o descolamento.) A colisão desliga-se durante
	# a subida e o sono (o corpo está sobre a cama, não no chão) e
	# volta a ligar-se quando o acordar termina, ao lado da cama.
	if _intro_lying or _waking or _sleeping or _going_to_bed or _place_t > 0.0 or _book_block or _push_block:
		return false
	var bed_x := Vector3(cos(bed_rot), 0.0, -sin(bed_rot))
	_bed_from = position
	_bed_to = Vector3(bed_pos.x, bed_pos.y + SLEEP_Y, bed_pos.z) + bed_x * 0.58
	_bed_yaw_from = rotation.y
	_bed_yaw_to = bed_rot + PI * 0.5
	_bed_t = 0.0
	_going_to_bed = true
	if _collision != null:
		_collision.set_deferred("disabled", true)
	return true


func lie_down_for_sleep() -> void:
	# Deitar na cama para dormir: olhos fechados, corpo na horizontal.
	_sleeping = true


func wake_up_slow() -> void:
	# Acordar devagar (dormir ou intro): levantar em ~1,5 s, no
	# mesmo sítio (a intro sai do bote pelo alvo do main.gd).
	wake_up_to(Vector3(position.x, _chao_y(position.x, position.z), position.z))


func wake_up_to(target: Vector3) -> void:
	# Acordar devagar e sair da cama: durante a subida (~1,5 s) o
	# Nino desliza do lugar de dormir até ao lado da cama (o alvo
	# é um sítio livre, sem paredes nem cama por perto) e desce
	# de y=SLEEP_Y para o chão (y=1,0) — como quem se senta, vira as
	# pernas para o lado e se levanta. A colisão só volta a ligar
	# quando a subida termina, já no alvo livre.
	_sleeping = false
	_intro_lying = false
	_waking = true
	_wake_t = 0.0
	_wake_from = position
	_wake_to = Vector3(target.x, target.y, target.z)
	_wake_has_target = true


func play_pickup() -> void:
	# Pegar item (~0,6 s). Pode tocar a andar — não bloqueia.
	if _intro_lying or _sleeping or _waking or _book_block or _push_block:
		return
	_pickup_t = PICKUP_DUR


func play_place() -> void:
	# Colocar construção (~0,8 s). Bloqueia o movimento enquanto dura.
	if _intro_lying or _sleeping or _waking or _book_block or _push_block:
		return
	_place_t = PLACE_DUR


func set_crouch(v: bool) -> void:
	_crouch_held = v


func try_jump() -> void:
	# Buffer curto: tocar um instante antes de aterrar ja nao
	# perde o salto. O pedido expira depressa para nunca virar
	# salto atrasado sem intencao.
	if _intro_lying or _waking or _sleeping or _crouch_held or _place_t > 0.0 or _book_block or _push_block:
		return
	_jump_requested = true
	_buffer_salto_t = JANELA_BUFFER_SALTO


@onready var leg_left: Node3D = $PernaEsquerda
@onready var leg_right: Node3D = $PernaDireita
@onready var arm_left: Node3D = $BracoEsquerdo
@onready var arm_right: Node3D = $BracoDireito
@onready var body_group: Node3D = $CorpoGrupo
@onready var head_group: Node3D = $CabecaGrupo
@onready var eye_left: MeshInstance3D = $CabecaGrupo/OlhoEsquerdo
@onready var eye_right: MeshInstance3D = $CabecaGrupo/OlhoDireito
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _shadow: MeshInstance3D = $SombraContato

const NinoVisual := preload("res://scripts/nino_visual.gd")
const Vestuario := preload("res://scripts/vestuario.gd")
const Terreno := preload("res://scripts/terreno_migracao.gd")


func _chao_y(x: float, z: float) -> float:
	return Terreno.altura(x, z)

func _ready() -> void:
	# Subida às ruínas (2026-12-16): a grelha de colisão
	# do terreno (0,5 m) cria triângulos locais de
	# 45-47 graus na rampa em zigue-zague mesmo com o
	# declive do eixo a 29-57%; com o limite por omissão
	# de 45 graus a cápsula encravava a meio da subida.
	# 52 graus dá margem à rampa sem abrir paredes
	# verticais (escadas do monolito, muros, portão
	# continuam parede) nem a face sul do platô (~54
	# graus). Velocidade, salto e snap inalterados.
	floor_max_angle = deg_to_rad(52.0)
	# Visual novo (folha de referência, expressão determinada):
	# caixas fundidas por pivô/cor sobre os pivôs da cena; as
	# malhas antigas ficam escondidas. Vale também para a
	# instância da Mochila (pedestal), que entra na árvore antes
	# de o script ser retirado.
	NinoVisual.aplicar(self)
	# Vestuario equipado (Mercador/Mochila): le o estado
	# do autoload EstadoZona; sem autoload (auditorias
	# --script) veste nada. Trocar na Mochila reaplica.
	var ez := get_node_or_null("/root/EstadoZona")
	if ez != null:
		Vestuario.aplicar_visual(self,
			ez.get("vestuario_estado"))
	_canela_esq = get_node_or_null("PernaEsquerda/CanelaEsquerda") as Node3D
	_canela_dir = get_node_or_null("PernaDireita/CanelaDireita") as Node3D
	_tornozelo_esq = get_node_or_null(
		"PernaEsquerda/CanelaEsquerda/TornozeloEsquerdo") as Node3D
	_tornozelo_dir = get_node_or_null(
		"PernaDireita/CanelaDireita/TornozeloDireito") as Node3D
	_pos_anterior = position
	# Boca do bocejo: sobreposição escondida sobre a boca reta
	# fundida no visual; só abre no gesto de idle longo. Um nó,
	# sem custo quando escondida e sem tocar no modelo aprovado.
	_boca_bocejo = MeshInstance3D.new()
	_boca_bocejo.name = "BocaBocejo"
	var boca_mesh := BoxMesh.new()
	boca_mesh.size = Vector3(0.11, 0.13, 0.018)
	var boca_mat := StandardMaterial3D.new()
	boca_mat.albedo_color = Color(0.24, 0.045, 0.05)
	boca_mat.roughness = 0.85
	boca_mesh.material = boca_mat
	_boca_bocejo.mesh = boca_mesh
	_boca_bocejo.position = Vector3(0.0, 0.065, 0.296)
	_boca_bocejo.scale = Vector3(0.55, 0.08, 1.0)
	_boca_bocejo.visible = false
	_boca_bocejo.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	head_group.add_child(_boca_bocejo)
	# O Nino é dinâmico, não pode ser assado na posição de spawn.
	# As malhas agora vivem dentro de grupos (CorpoGrupo, CabecaGrupo,
	# pivôs de braços/pernas), por isso o gi_mode é desligado de
	# forma recursiva e não só nos filhos diretos.
	_disable_gi(self)
	# INTRO: começa deitado — aplica a pose deitado logo no _ready,
	# sem lerp, para a primeira imagem já ser o Nino deitado no
	# bote (antes, o tronco começava de pé e rodava para baixo
	# nos primeiros quadros, com os braços a ficarem para trás).
	if _intro_lying:
		body_group.rotation.x = -LIE_ROT
		body_group.position.y = LIE_HIP_Y
		leg_left.rotation.x = -LIE_LEG_ROT
		leg_right.rotation.x = -LIE_LEG_ROT
		arm_left.rotation.x = -LIE_ROT
		arm_right.rotation.x = -LIE_ROT
		head_group.rotation.x = -LIE_ROT
		_lie_amount = 1.0
		_seguir_tronco()
	# AnimationTree (Onda 2 item 3): constrói a biblioteca e a
	# máquina de estados; a árvore fica DESLIGADA até o _animate
	# a ativar (o Nino começa deitado — a árvore não pode escrever
	# a pose de Parado por cima da intro).
	_construir_arvore_animacao()

func _disable_gi(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		_disable_gi(child)

# --- AnimationTree (Onda 2 item 3, faseado) ---
# Construção em runtime, como no protótipo do laboratório
# (laboratorio_visual/animacao/animacao_nino.gd): AnimationPlayer
# com a raiz no próprio Nino (faixas "PernaEsquerda:rotation:x",
# etc.) + AnimationTree com AnimationNodeStateMachine Parado /
# Andar / Pular. Diferenças para o protótipo (produção):
# - a árvore NÃO tem faixas de braços (o código continua dono
#   dos braços: balanço, segurar a -1,0, golpes, pegar/colocar);
# - NÃO tem faixas de cabeça nem de olhos (olhar/piscar no código);
# - Pular NÃO anima "Nino:position:y" (o salto é física de verdade:
#   velocity.y 7,5 / gravidade 20 — a árvore só faz pernas/tronco).
# - Sem start_node (não existe na 4.7.2 — atribuir dá SCRIPT ERROR):
#   a transição Start -> Parado existe, mas só dispara com
#   playback.start("Parado") depois de active = true (ver _animate:
#   a árvore só é ativada quando assume, já no estado desejado).
func _construir_arvore_animacao() -> void:
	_anim_player = $AnimationPlayer as AnimationPlayer
	_arvore = $AnimationTree as AnimationTree
	if _anim_player == null or _arvore == null:
		push_warning("nino: AnimationPlayer/AnimationTree em falta — _animate assume tudo")
		_usar_arvore = false
		return
	_anim_player.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	lib.add_animation("Parado", _anim_arvore_parado())
	lib.add_animation("Andar", _anim_arvore_andar())
	lib.add_animation("Pular", _anim_arvore_pular())
	_anim_player.add_animation_library("", lib)
	var sm := AnimationNodeStateMachine.new()
	var n_parado := AnimationNodeAnimation.new()
	n_parado.animation = "Parado"
	var n_andar := AnimationNodeAnimation.new()
	n_andar.animation = "Andar"
	var n_pular := AnimationNodeAnimation.new()
	n_pular.animation = "Pular"
	sm.add_node("Parado", n_parado)
	sm.add_node("Andar", n_andar)
	sm.add_node("Pular", n_pular)
	_arvore_transicao(sm, "Start", "Parado", 0.0)
	_arvore_transicao(sm, "Parado", "Andar", XFADE_PARADO_ANDAR)
	_arvore_transicao(sm, "Andar", "Parado", XFADE_ANDAR_PARADO)
	_arvore_transicao(sm, "Andar", "Pular", XFADE_ANDAR_PULAR)
	_arvore_transicao(sm, "Pular", "Andar", XFADE_PULAR_ANDAR)
	_arvore_transicao(sm, "Pular", "Parado", XFADE_PULAR_PARADO)
	_arvore_transicao(sm, "Parado", "Pular", XFADE_PARADO_PULAR)
	_arvore.tree_root = sm
	_arvore.anim_player = NodePath("../AnimationPlayer")
	_arvore.active = false
	_playback = _arvore.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _playback == null:
		push_warning("nino: playback da AnimationTree nulo — _animate assume tudo")
		_usar_arvore = false


func _arvore_transicao(sm: AnimationNodeStateMachine, de: String, para: String, xfade: float) -> void:
	var tr := AnimationNodeStateMachineTransition.new()
	tr.xfade_time = xfade
	sm.add_transition(de, para, tr)


func _arvore_chave(anim: Animation, caminho: String, tempos: Array, valores: Array) -> void:
	var tr := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(caminho))
	for i in range(tempos.size()):
		anim.track_insert_key(tr, float(tempos[i]), valores[i])


func _anim_arvore_parado() -> Animation:
	# Parado (2,0 s, loop): respiração (CorpoGrupo scale.y
	# 1,00-1,02 — os mesmos valores do _animate), pernas e tronco
	# parados. Sem braços/cabeça/olhos (ficam no código).
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	_arvore_chave(a, "PernaEsquerda:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_arvore_chave(a, "PernaDireita:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_arvore_chave(a, "CorpoGrupo:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_arvore_chave(a, "CorpoGrupo:position:y", [0.0, 2.0], [HIP_Y, HIP_Y])
	_arvore_chave(a, "CorpoGrupo:scale:y", [0.0, 1.0, 2.0], [1.0, 1.02, 1.0])
	return a


func _anim_arvore_andar() -> Animation:
	# Andar (0,8 s, loop): referência da passada do código a
	# amplitude 0,62 — seno amostrado (antes triângulo linear
	# ±0,55 com reversão seca) e quadril a seguir a extensão
	# da bota plantada (0,52·cos|a| + 0,19·sin|a|). A passada
	# em jogo é do código, sincronizada com a distância real
	# (ver _animate); este clipe fica coerente com ela.
	var a := Animation.new()
	a.length = 0.8
	a.loop_mode = Animation.LOOP_LINEAR
	var t := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]
	_arvore_chave(a, "PernaEsquerda:rotation:x", t,
		[0.0, 0.438, 0.62, 0.438, 0.0, -0.438, -0.62, -0.438, 0.0])
	_arvore_chave(a, "PernaDireita:rotation:x", t,
		[0.0, -0.438, -0.62, -0.438, 0.0, 0.438, 0.62, 0.438, 0.0])
	_arvore_chave(a, "CorpoGrupo:rotation:x", [0.0, 0.8], [0.09, 0.09])
	_arvore_chave(a, "CorpoGrupo:position:y", t,
		[0.52, 0.551, 0.534, 0.551, 0.52, 0.551, 0.534, 0.551, 0.52])
	_arvore_chave(a, "CorpoGrupo:scale:y", [0.0, 0.8], [1.0, 1.0])
	return a


func _anim_arvore_pular() -> Animation:
	# Pular (0,7 s, sem loop): pernas encolhidas a -0,9 rad e
	# tronco a esticar ao aterrar (scale.y 1,06) — os mesmos
	# valores do _animate no ar. SEM "position:y" do Nino: o salto
	# é física (velocity.y/gravidade no move()), a árvore não
	# pode escrever a altura. Sem braços (o código põe-nos a -0,6
	# no ar, como antes).
	var a := Animation.new()
	a.length = 0.7
	a.loop_mode = Animation.LOOP_NONE
	_arvore_chave(a, "PernaEsquerda:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.9, -0.9, -0.2])
	_arvore_chave(a, "PernaDireita:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.9, -0.9, -0.2])
	_arvore_chave(a, "CorpoGrupo:rotation:x", [0.0, 0.25, 0.7], [0.05, 0.12, 0.0])
	_arvore_chave(a, "CorpoGrupo:position:y", [0.0, 0.7], [HIP_Y, HIP_Y])
	_arvore_chave(a, "CorpoGrupo:scale:y", [0.0, 0.1, 0.7], [1.0, 1.06, 1.0])
	return a


# Chão para animação: no vilarejo quem move é o código da
# zona (posição posta na superfície, sem física), por isso
# is_on_floor() nunca é true lá — sem isto o Nino ficava
# para sempre na pose de salto a deslizar ("flutua").
func _no_chao() -> bool:
	return modo_externo or is_on_floor()


# Estado que o CÓDIGO quer (a árvore só mistura): no ar é
# Pular, parado é Parado. A andar a passada é do código
# (distância real), a árvore cede — ver _animate.
func _estado_arvore_desejado(_moving: bool) -> String:
	if not _no_chao():
		return "Pular"
	return "Parado"


# A árvore só assume quando a pose do código já está perto da
# pose da árvore (pernas e tronco ~0, escala ~1): o _animate
# interpola a partir da pose atual, mas a árvore aplica a pose
# do estado — entregar longe do zero seria um salto (a perna a
# -1,0 do agachar para 0 do Parado, por exemplo). A andar, a
# entrega espera pelo zero do balanço (duas vezes por ciclo).
func _arvore_pronta_para_assumir() -> bool:
	return absf(leg_left.rotation.x) < 0.08 and absf(leg_right.rotation.x) < 0.08 and absf(body_group.rotation.x) < 0.08 and absf(body_group.position.y - HIP_Y) < 0.08 and body_group.scale.y > 0.97


# Interruptor do FALLBACK: com a árvore desligada, o _animate
# volta a animar pernas e tronco como antes (nada dele foi
# apagado). Usado pelas sondas de auditoria e, se a integração
# regredir, para voltar ao código só.
func set_usar_arvore(v: bool) -> void:
	_usar_arvore = v
	if not v and _arvore_ativa:
		if _arvore != null:
			_arvore.active = false
		_arvore_ativa = false
		_estado_arvore = ""


# --- Interface para sondas e auditoria ---
func get_estado_arvore() -> String:
	return _estado_arvore


func is_arvore_ativa() -> bool:
	return _arvore_ativa


func is_usando_arvore() -> bool:
	return _usar_arvore


func get_rotacao_perna_esquerda() -> float:
	return leg_left.rotation.x


func get_rotacao_perna_direita() -> float:
	return leg_right.rotation.x


func get_rotacao_braco_direito() -> float:
	return arm_right.rotation.x


func get_rotacao_braco_esquerdo() -> float:
	return arm_left.rotation.x

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	# Um só caminho: a ação do InputMap — o toque no botão
	# circular simula-a (botao_circular.gd) e o teclado
	# dispara-a; os dois chegam aqui uma só vez cada.
	# Agachar enquanto a ação está premida (botão segurado ou
	# tecla Q/Ctrl premida). Não usa a tecla C — é a tecla do
	# painel Criar.
	if event.is_action_pressed("pular"):
		try_jump()
	elif event.is_action_pressed("agachar"):
		set_crouch(true)
	elif event.is_action_released("agachar"):
		set_crouch(false)

func comecar_de_pe_externo() -> void:
	# Zona inicial medieval: sem pose de naufrágio; o
	# vilarejo move a posição e este nó só anima.
	_intro_lying = false
	_waking = false
	_sleeping = false
	_lie_amount = 0.0
	if body_group != null:
		body_group.rotation.x = 0.0
		# Quadril em HIP_Y (antes 0,0: tronco/pernas afundados
		# 0,52 locais até o primeiro lerp corrigir).
		body_group.position.y = HIP_Y
	if leg_left != null:
		leg_left.rotation.x = 0.0
	if leg_right != null:
		leg_right.rotation.x = 0.0
	if _canela_esq != null:
		_canela_esq.rotation.x = 0.0
	if _canela_dir != null:
		_canela_dir.rotation.x = 0.0
	if _tornozelo_esq != null:
		_tornozelo_esq.rotation.x = 0.0
	if _tornozelo_dir != null:
		_tornozelo_dir.rotation.x = 0.0
	if arm_left != null:
		arm_left.rotation.x = 0.0
	if arm_right != null:
		arm_right.rotation.x = 0.0
	if head_group != null:
		head_group.rotation.x = 0.0
	_gait_amount = 0.0
	_velocidade_andar = 0.0
	_pos_anterior = position
	modo_externo = true
	_seguir_tronco()
	velocity = Vector3.ZERO
	move_direction = Vector3.ZERO
	set_physics_process(false)
	set_process(true)


func _process(delta: float) -> void:
	if modo_externo:
		_animate(delta)


func move(input_direction: Vector2, delta: float) -> void:
	# O joystick devolve X (esquerda/direita) e Y (cima/baixo, Y para baixo é positivo).
	# No mundo 3D, Y do joystick vira Z; inverter para "para cima" andar para longe da câmara.
	var direction := Vector3(input_direction.x, 0.0, input_direction.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	# SUBIR PARA A CAMA: deslize suave até ao lugar de dormir, com
	# as pernas a mexer-se como a andar; ao chegar, deita-se. Sem
	# física aqui (a posição é interpolada e a colisão está desligada
	# para atravessar a beira da cama sem ficar preso nela).
	if _going_to_bed:
		_bed_t += delta
		var s := clampf(_bed_t / BED_CLIMB_DUR, 0.0, 1.0)
		var se := s * s * (3.0 - 2.0 * s)
		var to_dir := Vector3(_bed_to.x - _bed_from.x, 0.0, _bed_to.z - _bed_from.z)
		move_direction = to_dir.normalized() if to_dir.length() > 0.05 else Vector3.ZERO
		position = _bed_from.lerp(_bed_to, se)
		rotation.y = lerp_angle(_bed_yaw_from, _bed_yaw_to, se)
		velocity = Vector3.ZERO
		if s >= 1.0:
			_going_to_bed = false
			move_direction = Vector3.ZERO
			lie_down_for_sleep()
		_animate(delta)
		return
	# INTRO — acordar no bote: deitado até o jogador mexer o
	# analógico/teclado. Não há temporizador — só o input acorda.
	if _intro_lying:
		if direction.length() > 0.05:
			_intro_lying = false
			_waking = true
			_wake_t = 0.0
			_wake_from = position
			_wake_to = intro_wake_to if intro_wake_to != Vector3.ZERO else Vector3(position.x, _chao_y(position.x, position.z), position.z)
			_wake_has_target = true
		else:
			# Deitado no bote: sem gravidade, senao afundava
			# atraves do fundo ate a areia.
			move_direction = Vector3.ZERO
			velocity = Vector3.ZERO
			_animate(delta)
			return
		direction = Vector3.ZERO
	# A acordar (~1,5 s): sem controlo até estar de pé. Desliza do
	# lugar de dormir até ao lado da cama e desce para o chão —
	# sem gravidade aqui, senão caía 0,38 enquanto ainda deitado.
	if _waking:
		_wake_t += delta
		var ws := clampf(_wake_t / WAKE_DUR, 0.0, 1.0)
		var we := ws * ws * (3.0 - 2.0 * ws)
		if _wake_has_target:
			position = _wake_from.lerp(_wake_to, we)
			position.y = lerpf(_wake_from.y, _wake_to.y, we)
		if _wake_t >= WAKE_DUR:
			_waking = false
			_wake_has_target = false
			position.y = _wake_to.y
			if _collision != null:
				_collision.set_deferred("disabled", false)
		direction = Vector3.ZERO
		velocity = Vector3.ZERO
		move_direction = Vector3.ZERO
		_animate(delta)
		return
	# A dormir: parado, sem gravidade (está sobre a cama).
	if _sleeping:
		move_direction = Vector3.ZERO
		velocity = Vector3.ZERO
		_animate(delta)
		return
	# A colocar: parado (a física normal continua — está no chão).
	if _place_t > 0.0:
		direction = Vector3.ZERO
	# Coleta do livro: parado e virado para o altar (a física
	# normal continua — gravidade/chão; só o controlo é que não
	# manda). Sem pausar a física da ilha.
	if _book_block:
		direction = Vector3.ZERO
		rotation.y = lerp_angle(rotation.y, _book_yaw, minf(delta * 8.0, 1.0))
	# Empurrar o bloco: sem controlo, virado para o bloco; a
	# posição é conduzida pelo tween sincronizado do livro
	# (aproximação ao contato + deslize de 1 m com o bloco).
	if _push_block:
		direction = Vector3.ZERO
		rotation.y = lerp_angle(rotation.y, _push_yaw, minf(delta * 12.0, 1.0))
	move_direction = direction
	var speed := CROUCH_SPEED if (_crouch_held and _lie_amount < 0.05 and _place_t <= 0.0) else SPEED
	# Aceleracao/desaceleracao exponenciais independentes da taxa
	# de quadros: arranque e paragem deixam de ser instantaneos,
	# sem baixar a velocidade maxima nem criar deslize longo.
	var alvo_horizontal := Vector2(direction.x, direction.z) * speed
	var atual_horizontal := Vector2(velocity.x, velocity.z)
	var taxa := ACELERACAO if direction.length() > 0.01 else DESACELERACAO
	if not is_on_floor():
		taxa = CONTROLO_AR
	var peso := 1.0 - exp(-taxa * delta)
	var novo_horizontal := atual_horizontal.lerp(alvo_horizontal, peso)
	if direction.length() <= 0.01 and novo_horizontal.length() < 0.03:
		novo_horizontal = Vector2.ZERO
	velocity.x = novo_horizontal.x
	velocity.z = novo_horizontal.y
	# Salto com buffer + coyote: tolera tocar antes de aterrar e
	# sair de uma beira por poucos centesimos, sem salto duplo.
	var on_floor := is_on_floor()
	if on_floor:
		_coyote_t = JANELA_COYOTE
	else:
		_coyote_t = maxf(_coyote_t - delta, 0.0)
	_buffer_salto_t = maxf(_buffer_salto_t - delta, 0.0)
	if _buffer_salto_t <= 0.0:
		_jump_requested = false
	if on_floor or _coyote_t > 0.0:
		if _jump_requested and not _crouch_held:
			velocity.y = JUMP_VELOCITY
			_jump_requested = false
			_buffer_salto_t = 0.0
			_coyote_t = 0.0
		elif on_floor:
			velocity.y = -0.5
		else:
			velocity.y -= GRAVITY * delta
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	# Aterragem: squash curto ao tocar no chão depois de um salto.
	if not _was_on_floor and is_on_floor():
		_squash_t = 0.18
	_was_on_floor = is_on_floor()
	# Segurança: se por algum motivo sair da ilha, volta para dentro.
	# island_limit_east >= 0 liberta só o leste (exploração).
	if island_limit_east >= 0.0:
		position.x = clamp(position.x, -island_limit,
			island_limit_east)
		position.z = clamp(position.z, -island_limit,
			island_limit)
	else:
		# Mapa em L: 48x48 + anexo leste do bosque
		# (x ate 39,5 so com z -23,5..-0,5).
		var limitado := Terreno.limitar_posicao(
			position.x, position.z)
		position.x = limitado.x
		position.z = limitado.y
	# Virar de frente para a direção do movimento, com giro suave.
	if direction.length() > 0.1:
		var target_yaw := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-10.0 * delta))
	_animate(delta)

# Altura do quadril para os pés ficarem PLANTADOS com as
# pernas rodadas `a` (deitar/levantar): o fundo da perna
# (malha a -0,25 do pivô, caixa 0,5x0,32) e do sapato
# (a -0,47/+0,02, caixa 0,1x0,36) toca a origem. Sem isto,
# o quadril a descer em linha reta fazia os pés atravessarem
# o chão a meio do levantar (fundo a -0,13 local).
func _quadril_para_pernas(a: float) -> float:
	var c := absf(cos(a))
	var s := absf(sin(a))
	var fundo_perna := -0.25 * cos(a) - (0.25 * c + 0.16 * s)
	var fundo_sapato := -0.47 * cos(a) - 0.02 * sin(a) - (0.05 * c + 0.18 * s)
	return clampf(-minf(fundo_perna, fundo_sapato), LIE_HIP_Y, HIP_Y + 0.03)


func _suave01(v: float) -> float:
	var x := clampf(v, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _envelope_idle(inicio: float, sobe_ate: float,
		desce_desde: float, fim: float) -> float:
	if _idle_time <= inicio or _idle_time >= fim:
		return 0.0
	if _idle_time < sobe_ate:
		return _suave01((_idle_time - inicio)
			/ maxf(sobe_ate - inicio, 0.001))
	if _idle_time > desce_desde:
		return 1.0 - _suave01((_idle_time - desce_desde)
			/ maxf(fim - desce_desde, 0.001))
	return 1.0


func _animate(delta: float) -> void:
	# Timers das animações curtas.
	if _pickup_t > 0.0:
		_pickup_t = maxf(_pickup_t - delta, 0.0)
	if _place_t > 0.0:
		_place_t = maxf(_place_t - delta, 0.0)
	if _squash_t > 0.0:
		_squash_t = maxf(_squash_t - delta, 0.0)
	if _swing_t > 0.0:
		_swing_t = maxf(_swing_t - delta, 0.0)
	if _push_block:
		_push_t += delta
		if _push_t >= PUSH_DUR:
			_push_block = false
			_push_t = 0.0
	# Quantidade da pose de empurrar: sobe na aproximação,
	# segura durante o deslize e desce ao soltar (smoothstep
	# nas pontas, sem estalo).
	var push_target := 0.0
	if _push_block:
		if _push_t < PUSH_APPROACH:
			push_target = _push_t / PUSH_APPROACH
		elif _push_t < PUSH_SLIDE_END:
			push_target = 1.0
		else:
			push_target = 1.0 - (_push_t - PUSH_SLIDE_END) / (PUSH_DUR - PUSH_SLIDE_END)
	push_target = clampf(push_target, 0.0, 1.0)
	_push_amount = push_target * push_target * (3.0 - 2.0 * push_target)
	# Quantidade de "deitado" (0 = de pé, 1 = deitado): na intro e
	# a dormir é 1; a acordar desce de 1 para 0 em WAKE_DUR.
	var lie_target := 0.0
	if _intro_lying or _sleeping:
		lie_target = 1.0
	elif _waking:
		lie_target = clampf(1.0 - _wake_t / WAKE_DUR, 0.0, 1.0)
	_lie_amount = move_toward(_lie_amount, lie_target, delta * 2.5)
	var lie := _lie_amount
	var moving := move_direction.length() > 0.1 and lie < 0.05
	# --- Passada sincronizada com a distância real ---
	# Mede o deslocamento horizontal deste quadro (vale para
	# a física da ilha e para o movimento externo do
	# vilarejo). Salto de posição >0,35 m num quadro é
	# teleporte (descanso/diálogo), não passo.
	var dist_frame := Vector2(position.x - _pos_anterior.x,
		position.z - _pos_anterior.z).length()
	_pos_anterior = position
	if dist_frame > 1.5 or (dist_frame > 0.35
			and move_direction.length() <= 0.1):
		dist_frame = 0.0
	var vel_inst := dist_frame / maxf(delta, 0.001)
	_velocidade_andar = lerpf(_velocidade_andar,
		minf(vel_inst, 11.0), 1.0 - exp(-12.0 * delta))
	var gait_livre := lie < 0.05 and _no_chao() \
		and not _intro_lying and not _waking \
		and not _sleeping and not _going_to_bed \
		and _place_t <= 0.0 and not _book_block \
		and _book_amount <= 0.01 and not _push_block \
		and _push_amount <= 0.01 \
		and _sentado_amount <= 0.02
	var gait_alvo := 0.0
	if gait_livre and (moving or _velocidade_andar > 0.45):
		gait_alvo = clampf((_velocidade_andar - 0.2) / 0.9,
			0.0, 1.0)
	if _gait_amount < 0.02 and gait_alvo > 0.0:
		# Arranca da pose de passagem (pés sob o corpo), não
		# de um extremo congelado do ciclo anterior.
		_walk_phase = 0.0
	_gait_amount = lerpf(_gait_amount, gait_alvo,
		1.0 - exp(-8.0 * delta))
	if gait_alvo <= 0.0 and _gait_amount < 0.01:
		_gait_amount = 0.0
	# Amplitude e joelho crescem com a velocidade: andar
	# curto e calmo, correr largo com joelho alto. O passo
	# (m) fecha com a geometria: 2·(0,52·escala)·sin(amp);
	# a fase avança por metros percorridos, por isso o pé
	# plantado não patina a nenhuma velocidade do joystick.
	var vel_norm := clampf((_velocidade_andar - 0.6) / 4.8,
		0.0, 1.0)
	var amp := lerpf(0.40, 0.80, vel_norm)
	if _crouch_held:
		amp *= 0.45
	var joelho_amp := lerpf(0.45, 0.95, vel_norm)
	var passo_m := 2.0 * 0.52 * maxf(absf(scale.y), 0.5) \
		* sin(amp)
	if _gait_amount > 0.01 and dist_frame > 0.0:
		_walk_phase = fmod(_walk_phase
			+ dist_frame * PI / maxf(passo_m, 0.2), TAU)
	var sin_f := sin(_walk_phase)
	var cos_f := cos(_walk_phase)
	var leg_l_gait := amp * sin_f * _gait_amount
	var leg_r_gait := -amp * sin_f * _gait_amount
	# Joelho só dobra no balanço (perna a avançar): esquerda
	# balança quando cos<0, direita quando cos>0. No apoio
	# fica esticado e o pé planta.
	var joelho_l := joelho_amp \
		* pow(maxf(0.0, -cos_f), 1.15) * _gait_amount
	var joelho_r := joelho_amp \
		* pow(maxf(0.0, cos_f), 1.15) * _gait_amount
	# Tornozelo: no apoio a sola rola do calcanhar (contato)
	# para a biqueira (saída) com pitch 0,8·a; no balanço
	# fica quase nivelada (-0,08) para a biqueira não cavar
	# o chão com o joelho dobrado.
	var pitch_l := leg_l_gait * 0.8 if cos_f > 0.0 \
		else -0.08 * _gait_amount
	var pitch_r := leg_r_gait * 0.8 if cos_f < 0.0 \
		else -0.08 * _gait_amount
	var tornozelo_l := pitch_l - leg_l_gait - joelho_l
	var tornozelo_r := pitch_r - leg_r_gait - joelho_r
	# Quadril segue a extensão real da bota plantada
	# (ajuste medido sobre as caixas da bota: penetração
	# <=1 cm, pé de apoio <=2,1 cm do chão a correr).
	var a_abs := absf(amp * sin_f)
	var a_apoio := amp * sin_f if cos_f > 0.0 else -amp * sin_f
	var body_y_gait := (0.12 * sin(a_abs)
		- 0.20 * sin(a_abs) * sin(a_abs)
		+ 0.015 * sin(a_apoio)) * _gait_amount
	# Idle longo só conta parado, no chão e sem outro estado a
	# mandar na pose. Qualquer interrupção zera o relógio; as
	# quantidades abaixo desfazem a pose sem bloquear o input.
	var idle_livre := not moving and _gait_amount <= 0.02 \
		and lie < 0.05 \
		and _no_chao() and not _intro_lying and not _waking \
		and not _sleeping and not _going_to_bed \
		and _pickup_t <= 0.0 and _place_t <= 0.0 \
		and _swing_t <= 0.0 and not _book_block \
		and _book_amount <= 0.01 and not _push_block \
		and _push_amount <= 0.01 and not _crouch_held \
		and not _shivering and _squash_t <= 0.0 \
		and not idle_bloqueado_externo
	var maos_livres := not _tool_equipped and not _has_torch \
		and not _reduzir_movimento
	if moving or _gait_amount > 0.02:
		_idle_time = 0.0
	elif idle_livre:
		_idle_time += delta
	else:
		_idle_time = 0.0
	var olhar_alvo := 0.0
	var alongar_alvo := 0.0
	var bocejar_alvo := 0.0
	var sentado_alvo := 0.0
	if idle_livre:
		olhar_alvo = _suave01((_idle_time
			- IDLE_OLHAR_LONGO_INICIO) / 1.2)
		if maos_livres:
			alongar_alvo = _envelope_idle(IDLE_ALONGAR_INICIO,
				12.8, 14.35, IDLE_ALONGAR_FIM)
			bocejar_alvo = _envelope_idle(IDLE_BOCEJAR_INICIO,
				16.0, 17.55, IDLE_BOCEJAR_FIM)
			sentado_alvo = _suave01((_idle_time
				- IDLE_SENTAR_INICIO)
				/ (IDLE_SENTADO_EM - IDLE_SENTAR_INICIO))
	# Entrar acompanha o envelope; sair é mais rápido (mas
	# ainda suave), para andar/coletar nunca esperar a pose.
	var peso_idle := 1.0 - exp(-3.2 * delta)
	_olhar_longo_amount = lerpf(_olhar_longo_amount,
		olhar_alvo, peso_idle)
	_alongar_amount = lerpf(_alongar_amount,
		alongar_alvo, peso_idle)
	_bocejar_amount = lerpf(_bocejar_amount,
		bocejar_alvo, peso_idle)
	if sentado_alvo >= _sentado_amount:
		_sentado_amount = lerpf(_sentado_amount,
			sentado_alvo, 1.0 - exp(-2.4 * delta))
	else:
		_sentado_amount = move_toward(_sentado_amount,
			0.0, delta * 3.6)
	var idle_longo_ativo := _alongar_amount > 0.02 \
		or _bocejar_amount > 0.02 or _sentado_amount > 0.02
	var swing := leg_l_gait
	var t := minf(delta * 10.0, 1.0)
	# --- AnimationTree (Onda 2 item 3): o CÓDIGO decide, a
	# árvore só mistura. A árvore só conduz em locomoção pura
	# (de pé, sem pegar/colocar/golpe/agachar/tremer/squash nem
	# deitado/a acordar/a dormir/a subir para a cama): em tudo o
	# resto ela cede (active = false) e o _animate abaixo volta a
	# ser dono de pernas e tronco como antes (FALLBACK intacto).
	# Ao assumir, usa playback.start() no estado desejado — nunca
	# travel() a partir da pose parada obsoleta — e só assume com
	# a pose do código perto da pose da árvore (sem salto).
	# A andar quem conduz é a passada do código (distância
	# real); a árvore só assume parado/no ar.
	var arvore_pode := _usar_arvore and _playback != null and _gait_amount <= 0.02 and not moving and lie < 0.05 and not _intro_lying and not _waking and not _sleeping and not _going_to_bed and _pickup_t <= 0.0 and _place_t <= 0.0 and _swing_t <= 0.0 and not _book_block and _book_amount <= 0.01 and not _push_block and _push_amount <= 0.01 and not _crouch_held and not _shivering and _squash_t <= 0.0 and not idle_longo_ativo
	if arvore_pode:
		var desejado := _estado_arvore_desejado(moving)
		if not _arvore_ativa:
			if _arvore_pronta_para_assumir():
				_arvore.active = true
				_arvore_ativa = true
				_playback.start(desejado)
				_estado_arvore = desejado
		elif desejado != _estado_arvore:
			_playback.travel(desejado)
			_estado_arvore = desejado
	elif _arvore_ativa:
		_arvore.active = false
		_arvore_ativa = false
		_estado_arvore = ""
	# Alvos base (andar / parado).
	var leg_l := leg_l_gait
	var leg_r := leg_r_gait
	# Braços livres em oposição à perna do mesmo lado, com
	# amplitude menor que a da perna; com a árvore ativa
	# (parado/no ar) seguem as pernas reais.
	var livre_l := -leg_l_gait * 0.72
	var livre_r := -leg_r_gait * 0.72
	if _arvore_ativa:
		if _estado_arvore == "Pular":
			livre_l = -0.6
			livre_r = -0.6
		else:
			livre_l = -leg_left.rotation.x
			livre_r = -leg_right.rotation.x
	# SEGURAR COMO A TOCHA: com ferramenta equipada, o braço
	# direito fica LEVANTADO a -1,0 rad a segurá-la — como o braço
	# da tocha — e NÃO balança ao andar. Antes o braço balançava
	# e a ferramenta, filha do pivô, pendia ao longo do antebraço,
	# paralela a ele, e lia-se como grudada (foto 09:19). A tocha
	# na esquerda (quando há ferramenta) mantém o braço esquerdo
	# levantado, como já era; sem ferramenta, a tocha fica na direita.
	# (Com a árvore ativa, livre_l/livre_r vêm das pernas reais;
	# sem ela, vêm do balanço do _walk_phase — o segurar é igual.)
	var arm_l := TORCH_ARM_ROT_X if _torch_left else livre_l
	var arm_r := TORCH_ARM_ROT_X if (_tool_equipped or (_has_torch and not _torch_left)) else livre_r
	var arm_l_z := -0.12
	var arm_r_z := 0.12
	# Inclinação para a frente cresce com a velocidade
	# (andar 0,05, correr 0,15), misturada pela passada.
	var body_rot := lerpf(0.05, 0.15, vel_norm) * _gait_amount
	var body_twist := 0.0
	# Tremer de frio: vibração leve do tronco (só de pé, parado
	# ou a andar — nunca deitado, a dormir ou a acordar).
	if _shivering and lie < 0.05:
		_shiver_phase += delta * 28.0
		body_rot += sin(_shiver_phase) * 0.05
	var body_y := body_y_gait
	var body_scale := Vector3.ONE
	# Respiração idle: o peito sobe e desce levemente quando parado.
	if _gait_amount <= 0.02 and lie < 0.05:
		var breath := 1.0 + sin(_idle_time * 2.2) * 0.02
		body_scale = Vector3(1.0, breath, 1.0)
	# PEGAR (~0,6 s): inclina para a frente e estende os braços
	# para baixo; o nó some no ponto mais baixo (ver resources.gd,
	# que usa dying = 0,30 = meio da animação).
	if _pickup_t > 0.0:
		var p := 1.0 - _pickup_t / PICKUP_DUR
		var env := sin(p * PI)
		body_rot = 0.6 * env
		arm_l = -1.1 * env
		if not _tool_equipped and (not _has_torch or _torch_left):
			arm_r = -1.1 * env
	# COLOCAR (~0,8 s): ajoelha-se (corpo baixa, pernas dobram)
	# e estende os braços para a frente; a construção sólida surge
	# no meio da animação (ver placement.gd, que espera 0,4 s).
	# Dobra -1.0 com o corpo a -0,26: os pés ficam no chão
	# (0,26 - 0,52·cos(1,0) ≈ 0) em vez de flutuarem ou afundarem.
	if _place_t > 0.0:
		var p2 := 1.0 - _place_t / PLACE_DUR
		var env2 := sin(p2 * PI)
		body_rot = 0.5 * env2
		body_y = -0.26 * env2
		leg_l = -1.0 * env2
		leg_r = -1.0 * env2
		joelho_l = 0.0
		joelho_r = 0.0
		tornozelo_l = 0.0
		tornozelo_r = 0.0
		arm_l = -1.0 * env2
		arm_r = TORCH_ARM_ROT_X if (_has_torch and not _torch_left) else -1.0 * env2
	# GOLPE COM FERRAMENTA (~0,55 s): cada ferramenta tem o seu, e
	# todos PARTEM da pose de segurar (braço levantado) e VOLTAM
	# a ela: o alvo do golpe é interpolado a partir da pose base
	# (arm_l/arm_r já calculados acima), nunca a partir do zero —
	# antes o golpe punha o braço a 0 no início/fim do envelope e
	# a ferramenta caía para o lado do corpo entre golpes.
	# Machado: golpe por cima com as duas mãos; Picareta: golpe
	# por cima mais curto e seco, com o corpo a afundar mais
	# (a picareta "prende" na rocha); Facão: golpe lateral com
	# torção do tronco; Pá: cavar — inclina e desce como o pegar.
	if _swing_t > 0.0:
		var p3 := 1.0 - _swing_t / SWING_DUR
		var env3 := sin(p3 * PI)
		match _swing_kind:
			"machado":
				# Golpe por cima: os dois braços sobem ACIMA da
				# cabeça (-2,2 rad) e descem a cortar — a -1,5
				# (só à horizontal) lia-se como um empurrão.
				arm_l = lerpf(arm_l, -2.2, env3)
				arm_r = lerpf(arm_r, -2.2, env3)
				body_rot = 0.4 * env3
				body_y = -0.08 * env3
			"picareta":
				# Golpe por cima mais curto e seco: sobe menos
				# (-1,9), afunda mais o corpo e o envelope é mais
				# rápido (o golpe "chega" mais cedo e fica preso
				# um instante em baixo — a picareta na rocha).
				var envp := sin(minf(p3 * 1.3, 1.0) * PI)
				arm_l = lerpf(arm_l, -1.9, envp)
				arm_r = lerpf(arm_r, -1.9, envp)
				body_rot = 0.25 * envp
				body_y = -0.14 * envp
			"facao":
				arm_l = lerpf(arm_l, 0.6, env3)
				arm_r = lerpf(arm_r, -1.4, env3)
				body_rot = 0.1 * env3
				body_twist = 0.9 * env3
			"pa":
				body_rot = 0.6 * env3
				body_y = -0.18 * env3
				arm_l = lerpf(arm_l, -1.1, env3)
				arm_r = lerpf(arm_r, -1.1, env3)
			_:
				arm_l = lerpf(arm_l, -1.1, env3)
				arm_r = lerpf(arm_r, -1.1, env3)
	# AGACHAR (segurar): o corpo TODO baixa ~24% — tronco, cabeça
	# e braços descem juntos com os quadris (ver o bloco dos pivôs
	# no fim de _animate); pernas dobradas a -1.0 para os pés
	# ficarem no chão com o quadril a -0,24.
	if _crouch_held and lie < 0.05 and _place_t <= 0.0 and _pickup_t <= 0.0 and _swing_t <= 0.0:
		body_y = -0.24
		body_rot = 0.25
		leg_l = -1.0 + swing * 0.3
		leg_r = -1.0 - swing * 0.3
		joelho_l *= 0.3
		joelho_r *= 0.3
		tornozelo_l *= 0.3
		tornozelo_r *= 0.3
		# Agachado, a ferramenta/tocha continua SEGURADA levantada
		# (antes o braço caía para -0,3 e a ferramenta voltava a
		# colar ao braço); só o braço livre baixa para -0,3.
		arm_l = TORCH_ARM_ROT_X if _torch_left else -0.3
		arm_r = TORCH_ARM_ROT_X if (_tool_equipped or (_has_torch and not _torch_left)) else -0.3
	# PULAR (no ar): pernas encolhidas, braços ligeiramente erguidos.
	# A ferramenta/tocha continua segurada levantada, como a agachar.
	if not _no_chao() and lie < 0.05 and _place_t <= 0.0 and _swing_t <= 0.0:
		leg_l = -0.9
		leg_r = -0.9
		joelho_l = 0.0
		joelho_r = 0.0
		tornozelo_l = 0.0
		tornozelo_r = 0.0
		arm_l = TORCH_ARM_ROT_X if _torch_left else -0.6
		arm_r = TORCH_ARM_ROT_X if (_tool_equipped or (_has_torch and not _torch_left)) else -0.6
	# Squash ao aterrar: achata-se um instante e volta.
	if _squash_t > 0.0:
		body_scale = Vector3(1.08, 0.85, 1.08)
	# IDLE LONGO: gestos por cima da pose parada. Alongar leva
	# os dois braços acima da cabeça e arqueia de leve; bocejar
	# traz a mão direita à boca; sentar baixa o quadril, estica
	# as pernas para a frente e apoia as mãos atrás, ao lado do
	# corpo. Sem joelho articulado, a perna reta sentada é a
	# leitura toy-diorama certa e não atravessa o chão.
	if _alongar_amount > 0.001:
		var a := _alongar_amount
		arm_l = lerpf(arm_l, -2.98, a)
		arm_r = lerpf(arm_r, -2.98, a)
		arm_l_z = lerpf(arm_l_z, -0.30, a)
		arm_r_z = lerpf(arm_r_z, 0.30, a)
		body_rot = lerpf(body_rot, -0.13, a)
		body_y = lerpf(body_y, 0.045, a)
		body_scale.y = lerpf(body_scale.y, 1.035, a)
	if _bocejar_amount > 0.001:
		var b := _bocejar_amount
		arm_r = lerpf(arm_r, -1.62, b)
		arm_r_z = lerpf(arm_r_z, -0.46, b)
		arm_l = lerpf(arm_l, 0.16, b)
		body_rot = lerpf(body_rot, -0.055, b)
		body_y = lerpf(body_y, 0.018, b)
	if _sentado_amount > 0.001:
		var s := _sentado_amount
		var balanco_pernas := sin(_idle_time * 1.7) * 0.035 \
			if idle_livre else 0.0
		leg_l = lerpf(leg_l, -1.28 + balanco_pernas, s)
		leg_r = lerpf(leg_r, -1.28 - balanco_pernas, s)
		joelho_l = lerpf(joelho_l, 0.0, s)
		joelho_r = lerpf(joelho_r, 0.0, s)
		tornozelo_l = lerpf(tornozelo_l, 0.0, s)
		tornozelo_r = lerpf(tornozelo_r, 0.0, s)
		arm_l = lerpf(arm_l, 0.58, s)
		arm_r = lerpf(arm_r, 0.58, s)
		arm_l_z = lerpf(arm_l_z, -0.34, s)
		arm_r_z = lerpf(arm_r_z, 0.34, s)
		body_rot = lerpf(body_rot, -0.07, s)
		body_y = lerpf(body_y, -0.315, s)
	# EMPURRAR O BLOCO: mãos na face do bloco (braços a -0,78
	# rad, ligeiramente para dentro), tronco inclinado 0,40
	# rad sobre o quadril, quadril baixo e pernas firmes —
	# uma à frente, outra atrás — a dar passos curtos durante
	# o deslize, com tremor leve de esforço no tronco/braços.
	# A geometria fecha: ombro + tronco + braço põem as mãos
	# ~0,78 m à frente do centro e a ~0,75 m do chão (face do
	# bloco de 0,92 m), sem o corpo atravessar o bloco.
	if _push_amount > 0.001:
		var deslize := 0.0
		if _push_block and _push_t >= PUSH_APPROACH and _push_t < PUSH_SLIDE_END:
			deslize = (_push_t - PUSH_APPROACH) / (PUSH_SLIDE_END - PUSH_APPROACH)
		var passo := sin(deslize * PI * 2.0) if deslize > 0.0 else 0.0
		var esforco := sin(_push_t * 34.0) * 0.018 if deslize > 0.0 else 0.0
		leg_l = lerpf(leg_l, -0.48 + passo * 0.26, _push_amount)
		leg_r = lerpf(leg_r, 0.42 - passo * 0.26, _push_amount)
		joelho_l = lerpf(joelho_l, 0.0, _push_amount)
		joelho_r = lerpf(joelho_r, 0.0, _push_amount)
		tornozelo_l = lerpf(tornozelo_l, 0.0, _push_amount)
		tornozelo_r = lerpf(tornozelo_r, 0.0, _push_amount)
		arm_l = lerpf(arm_l, -0.78 + esforco, _push_amount)
		arm_r = lerpf(arm_r, -0.78 - esforco, _push_amount)
		body_rot = lerpf(body_rot, 0.40 + esforco * 1.6, _push_amount)
		body_y = lerpf(body_y, -0.07 + absf(passo) * 0.015, _push_amount)
		body_twist = lerpf(body_twist, 0.0, _push_amount)
	# LIVRO DA LUZ: os dois braços levantados a -1,18 rad com
	# abertura lateral, interpolados por _book_amount. A
	# tocha/ferramenta acompanham os pivôs e a compensação de
	# rotação existente mantém-nas verticais no mundo. O tronco
	# não inclina: pivota no quadril, ligado às pernas.
	_book_amount = move_toward(_book_amount, 1.0 if _book_arms else 0.0, delta * 2.2)
	if _book_amount > 0.001:
		arm_l = lerpf(arm_l, -1.18, _book_amount)
		arm_r = lerpf(arm_r, -1.18, _book_amount)
		body_rot = lerpf(body_rot, 0.0, _book_amount)
	# DEITADO: mistura todas as poses para a pose deitado — corpo
	# na horizontal (rotação -83° sobre o pivô no quadril), cabeça
	# para -Z local, pernas estendidas no chão para +Z local
	# (lado OPOSTO à cabeça, rotação -87°) e braços ao lado do
	# corpo, mãos junto aos quadris.
	# Smoothstep na pose: o levantar/deitar arranca e assenta
	# sem estalo (a velocidade da pose é zero nas pontas).
	var lie_pose := lie * lie * (3.0 - 2.0 * lie)
	leg_l = lerpf(leg_l, -LIE_LEG_ROT, lie_pose)
	leg_r = lerpf(leg_r, -LIE_LEG_ROT, lie_pose)
	joelho_l = lerpf(joelho_l, 0.0, lie_pose)
	joelho_r = lerpf(joelho_r, 0.0, lie_pose)
	tornozelo_l = lerpf(tornozelo_l, 0.0, lie_pose)
	tornozelo_r = lerpf(tornozelo_r, 0.0, lie_pose)
	arm_l = lerpf(arm_l, -LIE_ROT, lie_pose)
	arm_r = lerpf(arm_r, -LIE_ROT, lie_pose)
	body_rot = lerpf(body_rot, -LIE_ROT, lie_pose)
	# body_y é desvio a partir do quadril (HIP_Y): o quadril
	# segue o arco das pernas (_quadril_para_pernas) para os
	# pés ficarem plantados sem atravessar o chão, e assenta
	# em LIE_HIP_Y deitado. Tronco/pernas rodam em torno do
	# quadril — ligados do princípio ao fim do levantar.
	if lie_pose > 0.001:
		var quadril_alvo := _quadril_para_pernas(-LIE_LEG_ROT * lie_pose)
		body_y = lerpf(body_y, quadril_alvo - HIP_Y, minf(lie_pose * 3.0, 1.0))
	# Aplicar (lerp rápido — o _lie_amount já é gradual).
	# Com a árvore ATIVA, pernas e tronco são dela (rotação.x e
	# posição.y do CorpoGrupo, escala): o código NÃO os escreve —
	# escrever os dois seria uma luta a cada quadro. Braços e
	# torção do tronco são sempre do código (a árvore não tem
	# essas faixas). Sem árvore ativa, tudo como antes (FALLBACK).
	# Na passada os alvos já são suaves (seno + quantidade da
	# passada); aplicar direto evita o lerp achatar a
	# amplitude e atrasar o contato a correr (filtro de
	# 10/s contra fase de ~17 rad/s cortava metade).
	var passada_direta := _gait_amount > 0.02 \
		and _place_t <= 0.0 and not _crouch_held \
		and lie < 0.05 and _push_amount <= 0.01 \
		and _sentado_amount <= 0.02 and _no_chao()
	if not _arvore_ativa:
		if passada_direta:
			leg_left.rotation.x = leg_l
			leg_right.rotation.x = leg_r
			body_group.rotation.x = body_rot
			body_group.position.y = HIP_Y + body_y
		else:
			leg_left.rotation.x = lerpf(leg_left.rotation.x, leg_l, t)
			leg_right.rotation.x = lerpf(leg_right.rotation.x, leg_r, t)
			body_group.rotation.x = lerpf(body_group.rotation.x, body_rot, t)
			body_group.position.y = lerpf(body_group.position.y, HIP_Y + body_y, t)
		body_group.scale = body_scale
	if passada_direta:
		arm_left.rotation.x = arm_l
		arm_right.rotation.x = arm_r
	else:
		arm_left.rotation.x = lerpf(arm_left.rotation.x, arm_l, t)
		arm_right.rotation.x = lerpf(arm_right.rotation.x, arm_r, t)
	# Repouso com bracos ligeiramente abertos: a mao nao entra
	# na bolsa do cinto; livro/empurrar fecham por cima.
	arm_left.rotation.z = lerpf(arm_left.rotation.z, arm_l_z + 0.28 * _book_amount + 0.24 * _push_amount, t)
	arm_right.rotation.z = lerpf(arm_right.rotation.z, arm_r_z - 0.28 * _book_amount - 0.24 * _push_amount, t)
	body_group.rotation.y = lerpf(body_group.rotation.y, body_twist, t)
	# Joelhos e balanço lateral do tronco: sempre do código
	# (a árvore não tem estas faixas). Fora da passada o
	# joelho volta a 0 e a geometria é a aprovada.
	if _canela_esq != null:
		_canela_esq.rotation.x = joelho_l if passada_direta \
			else lerpf(_canela_esq.rotation.x, joelho_l, t)
	if _canela_dir != null:
		_canela_dir.rotation.x = joelho_r if passada_direta \
			else lerpf(_canela_dir.rotation.x, joelho_r, t)
	if _tornozelo_esq != null:
		_tornozelo_esq.rotation.x = tornozelo_l \
			if passada_direta else lerpf(
				_tornozelo_esq.rotation.x, tornozelo_l, t)
	if _tornozelo_dir != null:
		_tornozelo_dir.rotation.x = tornozelo_r \
			if passada_direta else lerpf(
				_tornozelo_dir.rotation.x, tornozelo_r, t)
	body_group.rotation.z = sin_f * 0.04 * _gait_amount \
		if passada_direta else lerpf(body_group.rotation.z,
			sin_f * 0.04 * _gait_amount, t)
	# PIVÔS SEGUEM O TRONCO: braços, cabeça e pernas são
	# filhos diretos do Nino, NÃO do CorpoGrupo; cada pivô é o
	# seu ponto de fixação, transformado pela rotação/altura
	# REAL do tronco (já com lerp / escrita pela árvore).
	_seguir_tronco()
	# Cabeça: rotação de deitado (olhar ao redor só de pé, abaixo).
	var head_pitch := 0.18 * _push_amount
	head_pitch = lerpf(head_pitch, -0.20, _alongar_amount)
	head_pitch = lerpf(head_pitch, -0.16, _bocejar_amount)
	head_pitch = lerpf(head_pitch, 0.05, _sentado_amount)
	head_group.rotation.x = lerpf(head_pitch, -LIE_ROT, lie_pose)
	# Olhar ao redor parado (só depois de 2 s parado e de pé).
	# No idle longo a varredura abre para ~37° para cada lado,
	# com pausa natural nas pontas (seno achatado); sentado,
	# continua a olhar em volta sem levantar.
	var head_target := 0.0
	if not moving and _idle_time > 2.0 and lie < 0.05:
		var varredura := sin(_idle_time * 0.45)
		varredura = signf(varredura) \
			* pow(absf(varredura), 0.72)
		head_target = varredura * lerpf(0.3, 0.65,
			_olhar_longo_amount)
	head_target = lerpf(head_target, 0.0,
		maxf(_alongar_amount, _bocejar_amount))
	head_group.rotation.y = lerpf(head_group.rotation.y, head_target, minf(delta * 3.0, 1.0))
	# Balanco de cabeca + respiro (2026-12-20): parado, a
	# cabeca inclina de leve e sobe/desce com a respiracao;
	# ao andar, balanca no ritmo dos passos. Some deitado e
	# nas poses de esforco (empurrar/livro tem a sua pose).
	var balanco := 0.0
	var respiro_y := 0.0
	if lie < 0.05 and _push_amount <= 0.01 and _book_amount <= 0.01:
		if moving:
			balanco = sin(_walk_phase) * 0.045
		else:
			balanco = sin(_idle_time * 1.1) * 0.035
			respiro_y = sin(_idle_time * 2.2) * 0.008
	head_group.rotation.z = lerpf(head_group.rotation.z,
		balanco, minf(delta * 6.0, 1.0))
	head_group.position.y += respiro_y
	# Piscar: a cada 2,5-4,5 s os olhos fecham por 0,12 s,
	# com fecho/abertura suaves (sem estalo de escala).
	# Deitado (a dormir ou a acordar), os olhos ficam fechados.
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_t = 0.12
		_blink_timer = randf_range(2.5, 4.5)
	var eye_target := 0.15 if (_blink_t > 0.0 or lie > 0.5) else 1.0
	# Bocejo fecha os olhos no pico, sem apagar o piscar normal.
	eye_target = minf(eye_target,
		lerpf(1.0, 0.12, _bocejar_amount))
	if _blink_t > 0.0:
		_blink_t -= delta
	var eye_scale := lerpf(eye_left.scale.y, eye_target,
		minf(delta * 28.0, 1.0))
	eye_left.scale.y = eye_scale
	eye_right.scale.y = eye_scale
	if _boca_bocejo != null:
		_boca_bocejo.visible = _bocejar_amount > 0.03 \
			and lie < 0.05
		_boca_bocejo.scale = Vector3(
			lerpf(0.55, 1.0, _bocejar_amount),
			lerpf(0.08, 1.0, _bocejar_amount), 1.0)
	# Sombra de contato: só no chão. Deitado (na areia ou na cama),
	# a sombra ficava a flutuar como um quadrado escuro sobre a
	# cama — esconde-se enquanto ele está deitado e volta ao levantar.
	if _shadow != null:
		_shadow.visible = lie < 0.5


# Braços/cabeça/pernas seguem o tronco (pivô no quadril):
# os ombros ficam a (±0,43, +0,58) do quadril e a cabeça a
# (0, +0,64); os pivôs das pernas ficam EXATAMENTE na altura
# do quadril — é essa igualdade que mantém o tronco ligado
# às pernas ao levantar, pegar, colocar e agachar. A torção
# em Y (golpe do facão) roda os pivôs com o tronco (Euler
# YXZ: Ry·Rx), senão os ombros desalinhavam durante o golpe.
func _seguir_tronco() -> void:
	var br := body_group.rotation.x
	var bt := body_group.rotation.y
	var hip_y := body_group.position.y
	var bc := cos(br)
	var bs := sin(br)
	var btc := cos(bt)
	var bts := sin(bt)
	arm_left.position = Vector3(-0.43 * btc + 0.58 * bs * bts, hip_y + 0.58 * bc, 0.43 * bts + 0.58 * bs * btc)
	arm_right.position = Vector3(0.43 * btc + 0.58 * bs * bts, hip_y + 0.58 * bc, -0.43 * bts + 0.58 * bs * btc)
	head_group.position = Vector3(0.64 * bs * bts, hip_y + 0.64 * bc, 0.64 * bs * btc)
	leg_left.position.y = hip_y
	leg_right.position.y = hip_y
