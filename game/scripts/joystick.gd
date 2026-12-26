class_name Joystick
extends Control
## On-screen touch joystick (FR-3).

const RADIUS := 70.0

var value := Vector2.ZERO
var _finger := -1


func _ready() -> void:
	custom_minimum_size = Vector2(RADIUS, RADIUS) * 2


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
			_move(event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			value = Vector2.ZERO
			queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag and event.index == _finger:
		_move(event.position)
		accept_event()
	elif event is InputEventMouse:
		accept_event() # keep emulated mouse events away from the camera


func _move(pos: Vector2) -> void:
	value = ((pos - size / 2) / RADIUS).limit_length(1.0)
	queue_redraw()


func _draw() -> void:
	draw_circle(size / 2, RADIUS, Color(0, 0, 0, 0.3))
	draw_circle(size / 2 + value * RADIUS, 28.0, Color(1, 1, 1, 0.75))
