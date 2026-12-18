class_name VirtualJoystick
extends Control
## Joystick virtual para toque/mouse. Emite `moved` com vetor normalizado (-1..1).

signal moved(vec: Vector2)

var active := false
var origin := Vector2.ZERO
var knob_offset := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				active = true
				origin = event.position
				_set_knob(event.position)
			else:
				active = false
				knob_offset = Vector2.ZERO
				emit_signal("moved", Vector2.ZERO)
				queue_redraw()
	elif event is InputEventMouseMotion and active:
		_set_knob(event.position)


func _set_knob(local_pos: Vector2) -> void:
	var v := local_pos - origin
	var r := minf(size.x, size.y) * 0.36
	if r < 10.0:
		r = 10.0
	if v.length() > r:
		v = v.normalized() * r
	knob_offset = v
	emit_signal("moved", Vector2(v.x / r, v.y / r))
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	draw_circle(center, r, Color(0.08, 0.08, 0.1, 0.45))
	draw_arc(center, r, 0.0, TAU, 48, Color(0.9, 0.8, 0.5, 0.6), 3.0, true)
	var knob := center + knob_offset
	draw_circle(knob, r * 0.42, Color(0.95, 0.8, 0.35, 0.85))
	draw_arc(knob, r * 0.42, 0.0, TAU, 32, Color(0.4, 0.3, 0.1, 0.9), 3.0, true)
