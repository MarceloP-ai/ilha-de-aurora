extends Control
## Joystick virtual — canto inferior esquerdo.
## Funciona com toque (Android) e com o rato (teste no computador).
## Desenha dois círculos (base e botão) e devolve um Vector2
## em get_value(): X para os lados, Y para cima/baixo (Y para baixo é positivo).

const RADIUS := 110.0
const KNOB_RADIUS := 48.0

var _dragging := false
var _drag_id := -1
var _knob_offset := Vector2.ZERO

func get_value() -> Vector2:
	return _knob_offset / RADIUS

func _ready() -> void:
	custom_minimum_size = Vector2(240.0, 240.0)

func _draw() -> void:
	var center := size * 0.5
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
