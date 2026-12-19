extends Control
## Joystick virtual — canto inferior esquerdo.
## Funciona com toque (Android) e com o rato (teste no computador).
## Desenha dois círculos (base e botão) e devolve um Vector2
## em get_value(): X para os lados, Y para cima/baixo (Y para baixo é positivo).

const RADIUS := 110.0
const KNOB_RADIUS := 48.0
const TAMANHO_BASE := 240.0
const ZONA_MORTA := 0.12
const EXPOENTE_RESPOSTA := 1.25

## TESTE (2026-12-12): arte do direcional enviada pelo Marcelo
## (anel castanho/dourado com octógono central). Base e manopla
## são PNGs separados; a manopla é o octógono recortado e o
## centro da base é transparente (o mundo vê-se ao mover).
## Para reverter ao desenho em código: pôr false aqui (um passo).
## Se os PNGs faltarem (clone antes do upload), cai para o
## desenho em código automaticamente.
const USE_IMAGE_ART := true
const BASE_ART_PATH := "res://ui/joystick_direcional.png"
const KNOB_ART_PATH := "res://ui/joystick_manopla.png"
## Lado da manopla desenhada: proporção do octógono na arte
## (433/973 do diâmetro da base de 220 px).
const KNOB_ART_SIZE := 98.0

## Escala do editor de HUD (ui/editar_hud.gd): o raio de
## arrasto, a manopla e o desenho acompanham o tamanho real
## do controlo — sem scale, para o toque e o desenho baterem
## sempre certo. 1.0 = tamanho aprovado (240 px, raio 110).
var _escala := 1.0
var _dragging := false
var _drag_id := -1
var _knob_offset := Vector2.ZERO
var _base_art: Texture2D
var _knob_art: Texture2D

static func processar_valor(bruto: Vector2) -> Vector2:
	# Zona morta reescalada + curva suave: toque leve nao faz o
	# Nino derivar, meio curso da controlo fino e a borda continua
	# a valer velocidade maxima (magnitude 1).
	var magnitude := clampf(bruto.length(), 0.0, 1.0)
	if magnitude <= ZONA_MORTA:
		return Vector2.ZERO
	var util := (magnitude - ZONA_MORTA) / (1.0 - ZONA_MORTA)
	return bruto.normalized() * pow(util, EXPOENTE_RESPOSTA)


func get_value() -> Vector2:
	return processar_valor(_knob_offset / (RADIUS * _escala))


func get_raw_value() -> Vector2:
	return _knob_offset / (RADIUS * _escala)


func is_dragging() -> bool:
	return _dragging


func set_escala(escala: float) -> void:
	_escala = clampf(escala, 0.65, 1.30)
	custom_minimum_size = Vector2(TAMANHO_BASE, TAMANHO_BASE) * _escala
	# Manopla dentro do novo raio (encolher a meio do arrasto
	# não pode deixar o valor acima de 1).
	var raio := RADIUS * _escala
	if _knob_offset.length() > raio:
		_knob_offset = _knob_offset.normalized() * raio
	queue_redraw()


func get_escala() -> float:
	return _escala

func _ready() -> void:
	custom_minimum_size = Vector2(TAMANHO_BASE, TAMANHO_BASE) * _escala
	if USE_IMAGE_ART:
		if ResourceLoader.exists(BASE_ART_PATH):
			_base_art = load(BASE_ART_PATH)
		if ResourceLoader.exists(KNOB_ART_PATH):
			_knob_art = load(KNOB_ART_PATH)

func _draw() -> void:
	var center := size * 0.5
	if _base_art != null and _knob_art != null:
		var d := RADIUS * _escala * 2.0
		draw_texture_rect(_base_art, Rect2(center - Vector2(d, d) * 0.5, Vector2(d, d)), false)
		var knob := center + _knob_offset
		var lado_manopla := KNOB_ART_SIZE * _escala
		draw_texture_rect(_knob_art, Rect2(knob - Vector2(lado_manopla, lado_manopla) * 0.5, Vector2(lado_manopla, lado_manopla)), false)
		return
	# Base temática: pano de areia semitransparente com anel de
	# folha verde (era branco genérico). Botão: madeira quente
	# com rebordo de areia e uma folha pequena ao centro.
	var raio := RADIUS * _escala
	draw_circle(center, raio, Color(0.93, 0.86, 0.68, 0.20))
	draw_arc(center, raio, 0.0, TAU, 48, Color(0.32, 0.58, 0.18, 0.75), maxf(2.0, 4.0 * _escala))
	draw_arc(center, raio - 8.0 * _escala, 0.0, TAU, 48, Color(0.93, 0.86, 0.68, 0.35), 2.0)
	# Marcas direcionais subtis (N/E/S/O) no anel exterior.
	for ang in [ -PI * 0.5, 0.0, PI * 0.5, PI ]:
		var d := Vector2(cos(ang), sin(ang))
		draw_line(center + d * (raio - 14.0 * _escala), center + d * (raio - 2.0 * _escala), Color(0.93, 0.86, 0.68, 0.55), 3.0)
	var knob := center + _knob_offset
	draw_circle(knob, KNOB_RADIUS * _escala, Color(0.55, 0.36, 0.18, 0.88))
	draw_arc(knob, KNOB_RADIUS * _escala, 0.0, TAU, 48, Color(0.93, 0.86, 0.68, 0.95), 3.0)
	draw_circle(knob, 12.0 * _escala, Color(0.32, 0.58, 0.18, 0.9))

func _update_knob(global_pos: Vector2) -> void:
	var center := global_position + size * 0.5
	var offset := global_pos - center
	var raio := RADIUS * _escala
	if offset.length() > raio:
		offset = offset.normalized() * raio
	_knob_offset = offset
	queue_redraw()

func _release() -> void:
	_dragging = false
	_drag_id = -1
	_knob_offset = Vector2.ZERO
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _dragging:
			_dragging = true
			_drag_id = event.index
			_update_knob(event.position)
			accept_event()
		elif not event.pressed and _dragging and event.index == _drag_id:
			_release()
			accept_event()
	elif event is InputEventScreenDrag:
		if _dragging and event.index == _drag_id:
			_update_knob(event.position)
			accept_event()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not _dragging:
				_dragging = true
				_update_knob(event.global_position)
				accept_event()
			elif not event.pressed and _dragging:
				_release()
				accept_event()
	elif event is InputEventMouseMotion:
		if _dragging:
			_update_knob(event.global_position)
			accept_event()

func _notification(what: int) -> void:
	# Esconder a meio do arrasto (Mochila/criar/desmaio) pode
	# engolir o evento de largar: sem isto a manopla ficava presa
	# e o Nino voltava a andar sozinho ao reabrir o HUD.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_release()
	elif what == NOTIFICATION_EXIT_TREE:
		_release()
