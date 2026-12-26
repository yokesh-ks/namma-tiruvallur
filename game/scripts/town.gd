extends Node3D
## Graybox town. The layout is invented: it is not to scale and not real geography.
## It exists to prove movement, collision, lighting and the web export.

const HALF := 70.0 # playable area is 140 m x 140 m

var _materials: Dictionary = {}


func _ready() -> void:
	_light_and_sky()
	_box(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("#b59a78")) # ground
	_box(Vector3(0, 0.01, 10), Vector3(9, 0.02, 120), Color("#4b4846"), false) # main street
	_box(Vector3(0, 0.02, -8), Vector3(120, 0.02, 7), Color("#4b4846"), false) # cross street
	_shops()
	_temple(Vector3(24, 0, -34))
	_tank(Vector3(-28, 0, -34))
	_boundary()


func _light_and_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -55, 0)
	sun.light_color = Color("#ffe3b8")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#7fa9d6")
	sky_material.sky_horizon_color = Color("#ecd9bd")
	sky_material.ground_horizon_color = Color("#ecd9bd")
	sky_material.ground_bottom_color = Color("#8a7760")
	var sky := Sky.new()
	sky.sky_material = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("#e6d3b3")
	env.fog_density = 0.006
	env.fog_sky_affect = 0.2
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _shops() -> void:
	var colors: Array[Color] = [Color("#d9b48f"), Color("#c98d73"), Color("#e3d3ae"), Color("#9fb3a3"), Color("#c7a96b")]
	var i := 0
	for z in range(4, 66, 9):
		for side: int in [-1, 1]:
			var height := 4.0 + (i * 7 % 3) * 1.6
			var pos := Vector3(side * 10.5, height / 2, z)
			_box(pos, Vector3(8, height, 7.5), colors[i % colors.size()])
			_box(pos + Vector3(-side * 4.3, 2.6 - height / 2, 0), Vector3(0.8, 0.15, 6.5), Color("#7d3f32"), false) # awning
			i += 1


func _temple(origin: Vector3) -> void:
	# Five-tier gateway massing over an east-west passage.
	var granite := Color("#8d877f")
	_box(origin + Vector3(0, 3, -4.5), Vector3(7, 6, 4), granite)
	_box(origin + Vector3(0, 3, 4.5), Vector3(7, 6, 4), granite)
	_box(origin + Vector3(0, 6.5, 0), Vector3(7, 1, 13), granite)
	var y := 7.0
	for tier in 5:
		var shrink := 1.0 - tier * 0.13
		_box(origin + Vector3(0, y + 1.2, 0), Vector3(6.5 * shrink, 2.4, 12 * shrink), Color("#cdb89a") if tier % 2 == 0 else Color("#b9a284"), false)
		y += 2.4
	_box(origin + Vector3(0, y + 0.5, 0), Vector3(1.8, 1.0, 5), Color("#c58a3d"), false)
	_box(origin + Vector3(-9, 1.5, -10), Vector3(20, 3, 0.8), granite) # compound walls
	_box(origin + Vector3(-9, 1.5, 10), Vector3(20, 3, 0.8), granite)
	_box(origin + Vector3(-19, 1.5, 0), Vector3(0.8, 3, 20.8), granite)
	_label("Temple gateway (placeholder)", origin + Vector3(5, 5, 0))


func _tank(origin: Vector3) -> void:
	# A flat reflective plane, not simulated water (PRD section 7.3).
	var water := _box(origin + Vector3(0, 0.03, 0), Vector3(26, 0.04, 26), Color("#3f6b66"), false)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#3f6b66")
	mat.metallic = 0.4
	mat.roughness = 0.1
	water.material_override = mat
	for side: int in [-1, 1]:
		_box(origin + Vector3(side * 13.5, 0.4, 0), Vector3(1, 0.8, 28), Color("#9a938a"))
		_box(origin + Vector3(0, 0.4, side * 13.5), Vector3(26, 0.8, 1), Color("#9a938a"))
	_label("Temple tank (placeholder)", origin + Vector3(0, 3, 13))


func _boundary() -> void:
	for side: int in [-1, 1]:
		_box(Vector3(side * (HALF + 0.5), 1, 0), Vector3(1, 2, HALF * 2 + 2), Color("#7a6a55"))
		_box(Vector3(0, 1, side * (HALF + 0.5)), Vector3(HALF * 2 + 2, 2, 1), Color("#7a6a55"))


func _box(pos: Vector3, size: Vector3, color: Color, solid := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		_materials[color] = material
	mesh.material = _materials[color]
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		instance.add_child(body)
	return instance


func _label(text: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.012
	label.outline_size = 10
	add_child(label)
