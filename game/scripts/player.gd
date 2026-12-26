class_name Player
extends CharacterBody3D
## Third-person controller: keyboard, mouse drag, wheel zoom, tap-to-walk, touch joystick.

const HEIGHT := 1.72 # PRD FR-8
const WALK_SPEED := 2.8
const RUN_SPEED := 6.0
const DRAG_THRESHOLD := 10.0

var ui: UILayer
var _yaw := 0.0
var _pitch := -0.3
var _zoom := 6.0
var _pivot: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _body: Node3D
var _target: Variant = null # Vector3 while walking to a clicked point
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

	_body = Node3D.new()
	add_child(_body)
	_part(CapsuleMesh.new(), Vector3(0, 0.72, 0), Vector3(0.6, 0.72, 0.6), Color("#2f5d8c"))
	_part(SphereMesh.new(), Vector3(0, 1.57, 0), Vector3(0.3, 0.3, 0.3), Color("#8a5a3c"))
	_part(BoxMesh.new(), Vector3(0, 1.57, -0.16), Vector3(0.18, 0.06, 0.04), Color("#222222")) # face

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


func respawn(pos: Vector3, yaw := 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_target = null
	_yaw = yaw
	_pitch = -0.3
	_apply_camera()


func _physics_process(delta: float) -> void:
	var input := _keyboard_vector()
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	if ui and ui.joystick.value != Vector2.ZERO:
		input = ui.joystick.value
		running = input.length() > 0.95

	var direction := Vector3.ZERO
	if input != Vector2.ZERO:
		_target = null
		direction = Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y).limit_length(1.0)
	elif _target != null:
		var offset: Vector3 = _target - global_position
		offset.y = 0
		if offset.length() < 0.2:
			_target = null
		else:
			direction = offset.normalized()

	var speed := RUN_SPEED if running else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	var before := global_position
	move_and_slide()

	if direction != Vector3.ZERO:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-direction.x, -direction.z), 12.0 * delta)
	if _target != null: # give up when a wall is in the way; there is no pathfinding yet
		_stuck_time = _stuck_time + delta if before.distance_to(global_position) < speed * delta * 0.25 else 0.0
		if _stuck_time > 0.5:
			_target = null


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
	if hit and (hit["normal"] as Vector3).y > 0.7:
		_target = hit["position"]
		_stuck_time = 0.0


func _apply_camera() -> void:
	_pivot.rotation = Vector3(_pitch, _yaw, 0)
	_arm.spring_length = _zoom


func _part(mesh: PrimitiveMesh, pos: Vector3, size: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	# Primitive meshes are 1 m wide; capsules are 2 m tall by default.
	instance.scale = size
	_body.add_child(instance)
