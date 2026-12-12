extends Control
## Joystick virtual — canto inferior esquerdo.
## Funciona com toque (Android) e com o rato (teste no computador).
## Desenha dois círculos (base e botão) e devolve um Vector2
## em get_value(): X para os lados, Y para cima/baixo (Y para baixo é positivo).

const RADIUS := 110.0
const KNOB_RADIUS := 48.0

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

var _dragging := false
var _drag_id := -1
var _knob_offset := Vector2.ZERO
var _base_art: Texture2D
var _knob_art: Texture2D

func get_value() -> Vector2:
	return _knob_offset / RADIUS

func _ready() -> void:
	custom_minimum_size = Vector2(240.0, 240.0)
	if USE_IMAGE_ART:
		if ResourceLoader.exists(BASE_ART_PATH):
			_base_art = load(BASE_ART_PATH)
		if ResourceLoader.exists(KNOB_ART_PATH):
			_knob_art = load(KNOB_ART_PATH)

func _draw() -> void:
	var center := size * 0.5
	if _base_art != null and _knob_art != null:
		var d := RADIUS * 2.0
		draw_texture_rect(_base_art, Rect2(center - Vector2(d, d) * 0.5, Vector2(d, d)), false)
		var knob := center + _knob_offset
		draw_texture_rect(_knob_art, Rect2(knob - Vector2(KNOB_ART_SIZE, KNOB_ART_SIZE) * 0.5, Vector2(KNOB_ART_SIZE, KNOB_ART_SIZE)), false)
		return
	# Base temática: pano de areia semitransparente com anel de
	# folha verde (era branco genérico). Botão: madeira quente
	# com rebordo de areia e uma folha pequena ao centro.
	draw_circle(center, RADIUS, Color(0.93, 0.86, 0.68, 0.20))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.32, 0.58, 0.18, 0.75), 4.0)
	draw_arc(center, RADIUS - 8.0, 0.0, TAU, 48, Color(0.93, 0.86, 0.68, 0.35), 2.0)
	# Marcas direcionais subtis (N/E/S/O) no anel exterior.
	for ang in [ -PI * 0.5, 0.0, PI * 0.5, PI ]:
		var d := Vector2(cos(ang), sin(ang))
		draw_line(center + d * (RADIUS - 14.0), center + d * (RADIUS - 2.0), Color(0.93, 0.86, 0.68, 0.55), 3.0)
	var knob := center + _knob_offset
	draw_circle(knob, KNOB_RADIUS, Color(0.55, 0.36, 0.18, 0.88))
	draw_arc(knob, KNOB_RADIUS, 0.0, TAU, 48, Color(0.93, 0.86, 0.68, 0.95), 3.0)
	draw_circle(knob, 12.0, Color(0.32, 0.58, 0.18, 0.9))

func _update_knob(global_pos: Vector2) -> void:
	var center := global_position + size * 0.5
	var offset := global_pos - center
	if offset.length() > RADIUS:
		offset = offset.normalized() * RADIUS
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
	if what == NOTIFICATION_MOUSE_EXIT:
		pass
