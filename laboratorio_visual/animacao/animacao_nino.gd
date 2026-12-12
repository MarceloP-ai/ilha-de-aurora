extends Node3D
## Protótipo de laboratório: AnimationTree do Nino (Parado / Andar / Pular).
##
## Ferramenta escolhida: AnimationTree + AnimationNodeStateMachine.
## Porquê: é a ferramenta nativa do Godot para misturar animações com
## transições suaves — o AnimationPlayer sozinho troca de animação com
## um corte seco, e o código atual do Nino (scripts/nino.gd::_animate)
## interpola tudo à mão, sem máquina de estados.
##
## O Nino é o REAL (res://scenes/nino.tscn instanciado, escala 1.3
## como na main.tscn). O script nino.gd só anima dentro de move(),
## que ninguém chama aqui — por isso não há luta entre o _animate
## em código e a árvore. O _ready do Nino aplica a pose deitado da
## intro, mas a árvore escreve a pose do Parado no primeiro quadro.
##
## Animações (construídas em runtime, sem assets novos, a partir dos
## pivôs reais do Nino — ver scenes/nino.tscn):
## - Parado (2,0 s, loop): respiração (CorpoGrupo scale.y 1,00-1,02),
##   olhar ao redor (CabecaGrupo rotation.y até 0,25), piscar
##   (olhos scale.y 0,15 por 0,12 s), braços quase parados.
## - Andar (0,8 s, loop): pernas ±0,55 rad em oposição, braços
##   ∓0,55 em oposição, tronco inclinado 0,07 rad, balanço vertical
##   0,05 m — os mesmos valores do _animate atual (swing 0.55,
##   body_rot 0.07, body_y |sin|*0.05).
## - Pular (0,7 s, sem loop): salto com física de mentira — Nino
##   sobe 0,45 m (position.y), pernas encolhidas a -0,9 rad e braços
##   a -0,6 rad (os mesmos valores do _animate no ar), estica ao
##   aterrar (scale.y 1,06) e volta.
##
## Máquina de estados: Parado <-> Andar <-> Pular, com transições
## por travel() do AnimationNodeStateMachinePlayback. Condução
## automática em ciclo para demonstração headless (ver _CICLO).
## Modo manual (set_modo_manual + passo) existe para a sonda medir
## o blend com passos fixos de 1/60 s.

const CICLO: Array = [
	["Parado", 2.5],
	["Andar", 4.0],
	["Pular", 1.2],
	["Andar", 3.0],
]

# Tempos de mistura (xfade) das transições, em segundos.
const XFADE_PARADO_ANDAR := 0.20
const XFADE_ANDAR_PARADO := 0.20
const XFADE_ANDAR_PULAR := 0.15
const XFADE_PULAR_ANDAR := 0.20
const XFADE_PULAR_PARADO := 0.25
const XFADE_PARADO_PULAR := 0.15

const ANDAR_VEL := 2.0
const ANDAR_LIMITE_X := 1.6

var _player: AnimationPlayer
var _tree: AnimationTree
var _playback: AnimationNodeStateMachinePlayback
var _nino: CharacterBody3D
var _rotulo: Label3D

var _ciclo_idx := 0
var _tempo_estado := 0.0
var _tempo_total := 0.0
var _andar_dir := 1.0
var _manual := false
var _transicoes: Array = []


func _ready() -> void:
	_nino = $Nino as CharacterBody3D
	_rotulo = $RotuloEstado as Label3D
	_player = AnimationPlayer.new()
	_player.name = "AnimationPlayer"
	_player.root_node = NodePath("..")
	add_child(_player)
	var lib := AnimationLibrary.new()
	lib.add_animation("Parado", _fazer_parado())
	lib.add_animation("Andar", _fazer_andar())
	lib.add_animation("Pular", _fazer_pular())
	_player.add_animation_library("", lib)
	_tree = AnimationTree.new()
	_tree.name = "AnimationTree"
	add_child(_tree)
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
	# Na 4.7 não há propriedade start_node: o estado inicial é a
	# transição do pseudo-estado "Start" para o primeiro estado.
	_adicionar_transicao(sm, "Start", "Parado", 0.0)
	_adicionar_transicao(sm, "Parado", "Andar", XFADE_PARADO_ANDAR)
	_adicionar_transicao(sm, "Andar", "Parado", XFADE_ANDAR_PARADO)
	_adicionar_transicao(sm, "Andar", "Pular", XFADE_ANDAR_PULAR)
	_adicionar_transicao(sm, "Pular", "Andar", XFADE_PULAR_ANDAR)
	_adicionar_transicao(sm, "Pular", "Parado", XFADE_PULAR_PARADO)
	_adicionar_transicao(sm, "Parado", "Pular", XFADE_PARADO_PULAR)
	_tree.tree_root = sm
	_tree.anim_player = NodePath("../AnimationPlayer")
	_tree.active = true
	_playback = _tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	# A transição Start -> Parado não dispara sozinha: a pose do
	# Parado já é aplicada, mas get_current_node() fica em "Start".
	# start() coloca a máquina explicitamente no estado inicial.
	_playback.start("Parado")


func _adicionar_transicao(sm: AnimationNodeStateMachine, de: String, para: String, xfade: float) -> void:
	var tr := AnimationNodeStateMachineTransition.new()
	tr.xfade_time = xfade
	sm.add_transition(de, para, tr)


func _chave(anim: Animation, caminho: String, tempos: Array, valores: Array) -> void:
	var tr := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(caminho))
	for i in range(tempos.size()):
		anim.track_insert_key(tr, float(tempos[i]), valores[i])


func _fazer_parado() -> Animation:
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_LINEAR
	_chave(a, "Nino/PernaEsquerda:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_chave(a, "Nino/PernaDireita:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_chave(a, "Nino/BracoEsquerdo:rotation:x", [0.0, 1.0, 2.0], [0.0, 0.05, 0.0])
	_chave(a, "Nino/BracoDireito:rotation:x", [0.0, 1.0, 2.0], [0.0, 0.05, 0.0])
	_chave(a, "Nino/CorpoGrupo:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_chave(a, "Nino/CorpoGrupo:position:y", [0.0, 2.0], [0.52, 0.52])
	_chave(a, "Nino/CorpoGrupo:scale:y", [0.0, 1.0, 2.0], [1.0, 1.02, 1.0])
	_chave(a, "Nino/CabecaGrupo:rotation:x", [0.0, 2.0], [0.0, 0.0])
	_chave(a, "Nino/CabecaGrupo:rotation:y", [0.0, 1.0, 2.0], [0.0, 0.25, 0.0])
	_chave(a, "Nino/CabecaGrupo/OlhoEsquerdo:scale:y", [0.0, 1.5, 1.56, 1.62, 2.0], [1.0, 1.0, 0.15, 1.0, 1.0])
	_chave(a, "Nino/CabecaGrupo/OlhoDireito:scale:y", [0.0, 1.5, 1.56, 1.62, 2.0], [1.0, 1.0, 0.15, 1.0, 1.0])
	_chave(a, "Nino:position:y", [0.0, 2.0], [0.0, 0.0])
	return a


func _fazer_andar() -> Animation:
	var a := Animation.new()
	a.length = 0.8
	a.loop_mode = Animation.LOOP_LINEAR
	var t := [0.0, 0.2, 0.4, 0.6, 0.8]
	_chave(a, "Nino/PernaEsquerda:rotation:x", t, [0.0, 0.55, 0.0, -0.55, 0.0])
	_chave(a, "Nino/PernaDireita:rotation:x", t, [0.0, -0.55, 0.0, 0.55, 0.0])
	_chave(a, "Nino/BracoEsquerdo:rotation:x", t, [0.0, -0.55, 0.0, 0.55, 0.0])
	_chave(a, "Nino/BracoDireito:rotation:x", t, [0.0, 0.55, 0.0, -0.55, 0.0])
	_chave(a, "Nino/CorpoGrupo:rotation:x", [0.0, 0.8], [0.07, 0.07])
	_chave(a, "Nino/CorpoGrupo:position:y", t, [0.52, 0.57, 0.52, 0.57, 0.52])
	_chave(a, "Nino/CorpoGrupo:scale:y", [0.0, 0.8], [1.0, 1.0])
	_chave(a, "Nino/CabecaGrupo:rotation:x", [0.0, 0.8], [0.0, 0.0])
	_chave(a, "Nino/CabecaGrupo:rotation:y", [0.0, 0.8], [0.0, 0.0])
	_chave(a, "Nino/CabecaGrupo/OlhoEsquerdo:scale:y", [0.0, 0.8], [1.0, 1.0])
	_chave(a, "Nino/CabecaGrupo/OlhoDireito:scale:y", [0.0, 0.8], [1.0, 1.0])
	_chave(a, "Nino:position:y", [0.0, 0.8], [0.0, 0.0])
	return a


func _fazer_pular() -> Animation:
	var a := Animation.new()
	a.length = 0.7
	a.loop_mode = Animation.LOOP_NONE
	_chave(a, "Nino:position:y", [0.0, 0.25, 0.5, 0.7], [0.0, 0.45, 0.25, 0.0])
	_chave(a, "Nino/PernaEsquerda:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.9, -0.9, -0.2])
	_chave(a, "Nino/PernaDireita:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.9, -0.9, -0.2])
	_chave(a, "Nino/BracoEsquerdo:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.6, -0.6, -0.1])
	_chave(a, "Nino/BracoDireito:rotation:x", [0.0, 0.15, 0.5, 0.7], [0.0, -0.6, -0.6, -0.1])
	_chave(a, "Nino/CorpoGrupo:rotation:x", [0.0, 0.25, 0.7], [0.05, 0.12, 0.0])
	_chave(a, "Nino/CorpoGrupo:position:y", [0.0, 0.7], [0.52, 0.52])
	_chave(a, "Nino/CorpoGrupo:scale:y", [0.0, 0.1, 0.7], [1.0, 1.06, 1.0])
	_chave(a, "Nino/CabecaGrupo:rotation:x", [0.0, 0.7], [0.0, 0.0])
	_chave(a, "Nino/CabecaGrupo:rotation:y", [0.0, 0.7], [0.0, 0.0])
	_chave(a, "Nino/CabecaGrupo/OlhoEsquerdo:scale:y", [0.0, 0.7], [1.0, 1.0])
	_chave(a, "Nino/CabecaGrupo/OlhoDireito:scale:y", [0.0, 0.7], [1.0, 1.0])
	return a


func _process(delta: float) -> void:
	if _manual:
		return
	_tick(delta)


func _tick(delta: float) -> void:
	_tempo_total += delta
	_tempo_estado += delta
	var estado := get_estado_atual()
	# Avanço do ciclo: ao fim da duração, viaja para o próximo estado.
	var dur: float = CICLO[_ciclo_idx][1]
	if _tempo_estado >= dur:
		var prox_idx := (_ciclo_idx + 1) % CICLO.size()
		var prox: String = CICLO[prox_idx][0]
		_transicoes.append({"de": estado, "para": prox, "tempo": _tempo_total})
		_playback.travel(prox)
		_ciclo_idx = prox_idx
		_tempo_estado = 0.0
		estado = prox
	# Andar: desloca-se em pingue-pongue em X e vira para o movimento.
	if estado == "Andar":
		var nx := _nino.position.x + _andar_dir * ANDAR_VEL * delta
		if nx > ANDAR_LIMITE_X:
			nx = ANDAR_LIMITE_X
			_andar_dir = -1.0
		elif nx < -ANDAR_LIMITE_X:
			nx = -ANDAR_LIMITE_X
			_andar_dir = 1.0
		_nino.position.x = nx
		var alvo_yaw := PI * 0.5 * _andar_dir
		_nino.rotation.y = lerp_angle(_nino.rotation.y, alvo_yaw, minf(delta * 8.0, 1.0))
	if _rotulo != null:
		_rotulo.text = estado.to_upper()
	if _manual:
		_tree.advance(delta)


# --- Interface para sondas e capturas ---

func get_estado_atual() -> String:
	if _playback == null:
		return ""
	return String(_playback.get_current_node())


func get_rotacao_perna_esquerda() -> float:
	return (_nino.get_node("PernaEsquerda") as Node3D).rotation.x


func get_rotacao_perna_direita() -> float:
	return (_nino.get_node("PernaDireita") as Node3D).rotation.x


func get_tempo_estado() -> float:
	return _tempo_estado


func get_transicoes() -> Array:
	return _transicoes.duplicate()


func forcar_transicao(estado: String) -> void:
	var atual := get_estado_atual()
	_transicoes.append({"de": atual, "para": estado, "tempo": _tempo_total})
	_playback.travel(estado)
	_tempo_estado = 0.0
	# Alinha o ciclo com o estado forçado, para o piloto automático
	# não viajar logo a seguir para outro estado.
	for i in range(CICLO.size()):
		if CICLO[i][0] == estado:
			_ciclo_idx = i
			break


func set_modo_manual(v: bool) -> void:
	_manual = v
	_tree.active = not v
	if v:
		_tree.advance(0.0)


func passo(dt: float) -> void:
	_tick(dt)
