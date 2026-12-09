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
var _icone_base_offsets := Vector4.ZERO
var _icone_base_guardado := false


func _ready() -> void:
	if has_node("Icone") and icone_textura:
		$Icone.texture = icone_textura
	if has_node("Icone"):
		var ic := $Icone as TextureRect
		_icone_base_offsets = Vector4(ic.offset_left, ic.offset_top, ic.offset_right, ic.offset_bottom)
		_icone_base_guardado = true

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
	# CORREÇÃO (bug real, provado por teste): o holder
	# "IconeDesenhado" é CRIADO UMA VEZ e REUTILIZADO em cada
	# redesenho — nunca destruído e recriado. A versão anterior
	# fazia queue_free() + add_child() a cada resize: quando o
	# place_arc_button mudava os offsets em dois passos, o
	# "resized" disparava 2x no mesmo quadro e o 2.º clear não
	# encontrava o holder recriado (o Godot renomeia o duplicado
	# para "@Control@NNNN" enquanto o antigo aguarda o free) —
	# Criar/Dormir/Cancelar/Rotacionar ficavam com DOIS holders
	# órfãos "@Control@" (ícone desenhado 2x) e sem nenhum
	# "IconeDesenhado" (o _mover_icone do pressionar não os
	# achava). Reutilizar o holder acaba com a corrida.
	if not has_node("Icone"):
		return
	var icone := $Icone as TextureRect
	if icone_textura != null:
		icone.texture = icone_textura
		_limpar_icone_desenhado()
		return
	icone.texture = null
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder == null:
		holder = Control.new()
		holder.name = "IconeDesenhado"
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.add_child(holder)
	_limpar_icone_desenhado()
	if icone_nome == "":
		return
	var lado := minf(icone.size.x, icone.size.y)
	if lado <= 0.0:
		lado = 40.0
	# Margem interna limpa: o "Icone" (TextureRect) já tem 14 px
	# de margem em cada lado no .tscn (botão 96 px -> área 68 px;
	# botão 68 px -> área 40 px) e o desenho ocupava quase toda
	# essa área (glifo a ~18/16 px da borda do botão). O desenho
	# passa a usar só 80% da área, centrado — caixa de desenho
	# 54 px no primário e 32 px no secundário, glifo a ~24 px /
	# ~20 px da borda do botão, sem nunca tocar no rebordo
	# dourado. O espaço livre (sombra de 1,3 u por glifo, ver
	# ThemedButtons._r) também cabe dentro da margem.
	var lado_desenho := lado * 0.80
	var origem := (Vector2(lado, lado) - Vector2(lado_desenho, lado_desenho)) * 0.5
	ThemedButtons._draw_icon(holder, icone_nome, origem, lado_desenho)


func _mover_icone(d: Vector2) -> void:
	# Deslocamento VISUAL do ícone ao pressionar (~2 px para
	# baixo/direita, volta ao soltar): só mexe na posição do
	# desenho, nunca na área de toque nem na ação — o disparo
	# continua a ser o InputEventAction de _ao_pressionar /
	# _soltar_acao (correção 4 do dd0811d, intacta). Se o botão
	# for escondido enquanto premido, o _notification repõe o
	# ícone em (0, 0) junto com a escala.
	if not has_node("Icone"):
		return
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder != null:
		holder.position = d
	if icone_textura != null and _icone_base_guardado:
		var ic := $Icone as TextureRect
		ic.offset_left = _icone_base_offsets.x + d.x
		ic.offset_top = _icone_base_offsets.y + d.y
		ic.offset_right = _icone_base_offsets.z + d.x
		ic.offset_bottom = _icone_base_offsets.w + d.y


func _limpar_icone_desenhado() -> void:
	# Limpa SÓ o conteúdo do holder canónico, com free()
	# imediato (nunca queue_free): o holder em si é reutilizado
	# por _aplicar_icone, por isso duas chamadas no mesmo quadro
	# não criam duplicados nem deixam órfãos "@Control@".
	# Só se libertam os ColorRects do desenho — nunca o botão
	# nem o emissor do sinal "resized" — por isso é seguro
	# chamar isto dentro do callback de resize.
	if not has_node("Icone"):
		return
	var holder := $Icone.get_node_or_null("IconeDesenhado") as Control
	if holder == null:
		return
	var filhos: Array[Node] = holder.get_children()
	for filho in filhos:
		filho.free()


func _ao_pressionar() -> void:
	_animar_escala(Vector2(0.90, 0.90), 0.08)
	_mover_icone(Vector2(2, 2))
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
	_mover_icone(Vector2.ZERO)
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
		_mover_icone(Vector2.ZERO)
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
