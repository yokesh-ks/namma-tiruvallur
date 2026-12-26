class_name Player
extends CharacterBody3D
## Third-person controller: keyboard, mouse drag, wheel zoom, tap-to-walk, touch joystick.

const HEIGHT := 1.72 # PRD FR-8
const WALK_SPEED := 2.8
const RUN_SPEED := 6.0
const DRAG_THRESHOLD := 10.0
const ACCELERATION := 18.0 # metres per second, per second

var ui: UILayer
var sound: Soundscape
var _yaw := 0.0
var _pitch := -0.3
var _zoom := 6.0
var _pivot: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _body: Figure
var finder: PathFinder
var _route := PackedVector2Array() # waypoints while walking to a tapped point
var _stuck_time := 0.0
var _press: Dictionary = {} # pointer id -> {"start": Vector2, "dragged": bool}


func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = HEIGHT
	collider.shape = capsule
	collider.position.y = HEIGHT / 2
	add_child(collider)

	_body = Figure.new()
	add_child(_body)

	_pivot = Node3D.new()
	_pivot.position.y = 1.55
	add_child(_pivot)
	_arm = SpringArm3D.new() # pulls the camera in front of walls (FR-4)
	_arm.shape = SphereShape3D.new()
	(_arm.shape as SphereShape3D).radius = 0.25
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	_camera = Camera3D.new()
	_camera.fov = 65
	_camera.far = 300
	_arm.add_child(_camera)
	_apply_camera()


func respawn(pos: Vector3, yaw := 0.0, pitch := -0.3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_route.clear()
	_yaw = yaw
	_body.rotation.y = yaw
	_pitch = pitch
	_apply_camera()


func _physics_process(delta: float) -> void:
	var input := _keyboard_vector()
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	if ui and ui.joystick.value != Vector2.ZERO:
		input = ui.joystick.value
		running = input.length() > 0.95

	var direction := Vector3.ZERO
	if input != Vector2.ZERO:
		_route.clear()
		direction = Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y).limit_length(1.0)
	elif not _route.is_empty():
		var offset := _route[0] - Vector2(global_position.x, global_position.z)
		if offset.length() < 0.35:
			_route.remove_at(0)
		if offset.length() > 0.05:
			direction = Vector3(offset.x, 0, offset.y).normalized()

	var speed := RUN_SPEED if running else WALK_SPEED
	var wanted := Vector2(direction.x, direction.z) * speed
	var flat := Vector2(velocity.x, velocity.z).move_toward(wanted, ACCELERATION * delta)
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - 9.8 * delta, flat.y)
	var before := global_position
	move_and_slide()
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	_body.speed = moved / delta
	if sound and is_on_floor():
		sound.walked(moved)

	if direction != Vector3.ZERO:
		var heading := atan2(-direction.x, -direction.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, heading, 12.0 * delta)
		if not _route.is_empty() and _press.is_empty(): # ease the camera round behind
			_yaw = lerp_angle(_yaw, heading, 1.2 * delta)
			_apply_camera()
	if not _route.is_empty(): # give up if something unmapped is in the way
		_stuck_time = _stuck_time + delta if moved < speed * delta * 0.25 else 0.0
		if _stuck_time > 0.8:
			_route.clear()


func _keyboard_vector() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	return v.normalized()


func _unhandled_input(event: InputEvent) -> void:
	# Touch also produces emulated mouse events (for UI buttons); skip those here.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_pointer(-1, event.position, event.pressed)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = maxf(2.5, _zoom - 0.6)
			_apply_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = minf(14.0, _zoom + 0.6)
			_apply_camera()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(-1, event.position, event.relative)


func _pointer(id: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		_press[id] = {"start": pos, "dragged": false}
	elif _press.has(id):
		if not _press[id]["dragged"]:
			_walk_to(pos)
		_press.erase(id)


func _drag(id: int, pos: Vector2, relative: Vector2) -> void:
	if not _press.has(id):
		return
	if pos.distance_to(_press[id]["start"]) > DRAG_THRESHOLD:
		_press[id]["dragged"] = true
	if _press[id]["dragged"]:
		_yaw -= relative.x * 0.006
		_pitch = clampf(_pitch - relative.y * 0.004, -1.1, 0.25)
		_apply_camera()


func _walk_to(screen_pos: Vector2) -> void:
	var from := _camera.project_ray_origin(screen_pos)
	var to := from + _camera.project_ray_normal(screen_pos) * 200.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and finder:
		var point: Vector3 = hit["position"]
		_route = finder.route(Vector2(global_position.x, global_position.z), Vector2(point.x, point.z))
		_stuck_time = 0.0


func _apply_camera() -> void:
	_pivot.rotation = Vector3(_pitch, _yaw, 0)
	_arm.spring_length = _zoom

