extends Control

signal axis_changed(x_value: float)

const OUTER_RADIUS := 68.0
const KNOB_RADIUS := 26.0

var _dragging: bool = false
var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var output_x: float = 0.0

func _gui_input(event: InputEvent) -> void:
	var center: Vector2 = size * 0.5
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			_dragging = true
			_update_knob(te.position - center)
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			_reset_knob()
			accept_event()
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event
		if de.index == _touch_index:
			_update_knob(de.position - center)
			accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_update_knob(mb.position - center)
			else:
				_reset_knob()
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_update_knob((event as InputEventMouseMotion).position - center)
		accept_event()

func _update_knob(delta: Vector2) -> void:
	var max_dist: float = OUTER_RADIUS - KNOB_RADIUS * 0.45
	if delta.length() > max_dist:
		_knob_offset = delta.normalized() * max_dist
	else:
		_knob_offset = delta
	var nx: float = clampf(_knob_offset.x / max_dist, -1.0, 1.0)
	output_x = nx if absf(nx) > 0.16 else 0.0
	axis_changed.emit(output_x)
	queue_redraw()

func _reset_knob() -> void:
	_dragging = false
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output_x = 0.0
	axis_changed.emit(0.0)
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	# Outer soft translucent cyan ring
	draw_circle(c, OUTER_RADIUS, Color(0.04, 0.16, 0.24, 0.34))
	draw_arc(c, OUTER_RADIUS, 0.0, TAU, 48, Color(0.45, 0.9, 1.0, 0.72), 2.5, true)
	draw_arc(c, OUTER_RADIUS - 8.0, 0.0, TAU, 48, Color(0.35, 0.8, 0.95, 0.32), 1.5, true)

	# 4 subtle directional chevrons
	var ch_col := Color(0.75, 0.96, 1.0, 0.78)
	var d: float = OUTER_RADIUS - 16.0
	draw_polyline(PackedVector2Array([c + Vector2(-7, -d+6), c + Vector2(0, -d), c + Vector2(7, -d+6)]), ch_col, 2.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-7, d-6), c + Vector2(0, d), c + Vector2(7, d-6)]), ch_col, 2.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-d+6, -7), c + Vector2(-d, 0), c + Vector2(-d+6, 7)]), ch_col, 2.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(d-6, -7), c + Vector2(d, 0), c + Vector2(d-6, 7)]), ch_col, 2.0, true)

	# Inner glowing knob
	var kc: Vector2 = c + _knob_offset
	draw_circle(kc, KNOB_RADIUS + 4.0, Color(0.28, 0.88, 1.0, 0.24))
	draw_circle(kc, KNOB_RADIUS, Color(0.18, 0.42, 0.56, 0.78))
	draw_arc(kc, KNOB_RADIUS, 0.0, TAU, 32, Color(0.78, 0.97, 1.0, 0.92), 2.0, true)
