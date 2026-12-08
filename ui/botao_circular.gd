extends Button
class_name BotaoCircular
## Botão circular reutilizável do HUD — Ilha de Aurora.
## Guia do utilizador, aplicado tal como escrito, com três
## correções de bugs reais (ver notas abaixo) e com o ícone
## desenhado do jogo ligado ao nó filho "Icone" (TextureRect):
## os ícones continuam a ser os desenhados em themed_buttons.gd
## (mão a pegar no tronco, martelo, seta, figura agachada,
## cama+lua, seta curva, X, mochila, engrenagem, certo) — não
## há Texture2D externo nem ícone genérico. Se um dia houver
## uma textura, basta pôr em "icone_textura" e ela vence.
## O estilo (madeira #5A3E28 + rebordo dourado #C8A165, raio
## 999, sombra) vive na cena BotaoCircular.tscn, como no guia.
## A ação do InputMap ("acao_input") é o ÚNICO disparo da
## ação do jogo: o toque simula a ação e o teclado dispara a
## mesma ação — nunca os dois ao mesmo tempo (sem duplo
## disparo). A simulação usa InputEventAction + parse_input_event
## (o Input.action_press do guia não despacha evento nenhum —
## ver _ao_pressionar). Por isso os botões convertidos NÃO ligam
## o sinal "pressed" ao jogo; o jogo ouve a ação em _unhandled_input.
## Exceção: Configurações não tem tecla — mantém o "pressed".

const ThemedButtons := preload("res://ui/themed_buttons.gd")

@export var icone_textura: Texture2D:
	set(valor):
		icone_textura = valor
		if is_node_ready() and has_node("Icone"):
			$Icone.texture = valor
			_aplicar_icone()

@export var icone_nome: String = "":
	set(valor):
		icone_nome = valor
		if is_node_ready():
			_aplicar_icone()

@export var acao_input: StringName = &""

var _tween: Tween
var _acao_premida := false


func _ready() -> void:
	if has_node("Icone") and icone_textura:
		$Icone.texture = icone_textura

	pivot_offset = size * 0.5
	resized.connect(func(): pivot_offset = size * 0.5)
	resized.connect(_ao_redimensionar)

	button_down.connect(_ao_pressionar)
	button_up.connect(_ao_soltar)
	_aplicar_icone()


func _ao_redimensionar() -> void:
	# O ícone desenhado escala com o círculo: redesenha-se
	# quando o botão muda de tamanho (ex.: 96 <-> 68 px).
	if icone_textura == null and icone_nome != "":
		_aplicar_icone()


func _aplicar_icone() -> void:
	# Ícone desenhado do jogo dentro do TextureRect "Icone"
	# (que já tem as margens de 14 px do guia): um Control
	# filho com o desenho à escala do interior do círculo.
	# Conversão para Texture2D foi descartada — desenhar os
	# ColorRects para uma imagem exigiria renderizar num
	# SubViewport e esperar um quadro por botão, com risco de
	# ícone em branco no primeiro quadro; o desenho direto é
	# imediato, exato e é o que o guia permite como alternativa.
	if not has_node("Icone"):
		return
	var icone := $Icone as TextureRect
	if icone_textura != null:
		icone.texture = icone_textura
		_limpar_icone_desenhado()
		return
	icone.texture = null
	_limpar_icone_desenhado()
	if icone_nome == "":
		return
	var holder := Control.new()
	holder.name = "IconeDesenhado"
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icone.add_child(holder)
	var lado := minf(icone.size.x, icone.size.y)
	if lado <= 0.0:
		lado = 40.0
	ThemedButtons._draw_icon(holder, icone_nome, Vector2.ZERO, lado)


func _limpar_icone_desenhado() -> void:
	if not has_node("Icone"):
		return
	for child in $Icone.get_children():
		if child.name == "IconeDesenhado":
			child.queue_free()


func _ao_pressionar() -> void:
	_animar_escala(Vector2(0.90, 0.90), 0.08)
	# CORREÇÃO 1 (bug do guia, provado por teste): o
	# Input.action_press() do guia NÃO despacha nenhum evento
	# — só muda o estado da ação (Input.is_action_pressed
	# fica true, mas _input/_unhandled_input nunca o veem).
	# Sem evento, o jogo nunca ouvia o toque. A simulação
	# correta é construir o InputEventAction e passá-lo por
	# Input.parse_input_event() — esse SIM chega ao
	# _unhandled_input (e também põe o estado a true).
	# Sem InputMap.has_action, uma ação com gralha rebentava
	# com erro ("Request for nonexistent InputMap action").
	if acao_input != &"" and InputMap.has_action(acao_input):
		var ev := InputEventAction.new()
		ev.action = acao_input
		ev.pressed = true
		Input.parse_input_event(ev)
		_acao_premida = true


func _ao_soltar() -> void:
	_animar_escala(Vector2.ONE, 0.14)
	_soltar_acao()


func _soltar_acao() -> void:
	# CORREÇÃO 2 (bug do guia): o _ao_soltar original largava
	# a ação sempre que o botão era solto, mesmo que a ação
	# tivesse sido premida pelo TECLADO e não por este botão.
	# Só se larga o que ESTE botão premia (flag própria).
	# CORREÇÃO 3 (bug do guia): se o botão for escondido ou
	# removido enquanto está premido, o button_up nunca dispara
	# e a ação ficava presa (ex.: Agachar preso). O
	# _notification liberta-a nesses casos.
	# CORREÇÃO 4 (toque rápido no mesmo quadro, achado na
	# auditoria do HUD compacto de 2026-12-08): a largada
	# antiga só despachava o evento de largar se
	# Input.is_action_pressed() já fosse true — mas o estado
	# da ação só é atualizado quando o evento é processado,
	# por isso um toque com premir+soltar dentro do MESMO
	# quadro lia o estado antigo (false), saltava a largada
	# e deixava a ação presa (o teste "5 toques rápidos em
	# Pular" media is_action_pressed("pular")==true depois).
	# A flag _acao_premida já prova que ESTE botão premiu a
	# ação — por isso a largada despacha-se sempre, sem ler o
	# estado. Largar uma ação que já não está premida é
	# inofensivo para o jogo.
	# A largada usa o mesmo InputEventAction por
	# parse_input_event (ver _ao_pressionar): o
	# Input.action_release() também não despacha evento.
	if _acao_premida and acao_input != &"" and InputMap.has_action(acao_input):
		var ev := InputEventAction.new()
		ev.action = acao_input
		ev.pressed = false
		Input.parse_input_event(ev)
		_acao_premida = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_soltar_acao()
		if _tween and _tween.is_valid():
			_tween.kill()
		scale = Vector2.ONE
	elif what == NOTIFICATION_EXIT_TREE:
		_soltar_acao()


func _animar_escala(destino: Vector2, duracao: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", destino, duracao)
