class_name Town
extends Node3D
## Builds the town from data/town.json: real OpenStreetMap streets and footprints (ODbL).
## Heights come from the map where it has them. Colours are invented placeholders.

const DATA_PATH := "res://data/town.json"
const FOOTPRINTS_PATH := "res://data/footprints.json"
const CELL := 160.0 # metres; meshes are split into cells so unseen ones are skipped
const GROUND := Color("#b59a78")
const ROAD := Color("#4b4846")
const WATER := Color("#3f6b66")
const STONE := Color("#9a938a")
const KERB := Color("#c9c2b4")
const TEMPLE_TANK_POINT := Vector2(-30, 105) # inside the mapped water beside the temple
const WALLS: Array[Color] = [Color("#d9b48f"), Color("#c98d73"), Color("#e3d3ae"), Color("#9fb3a3"), Color("#c7a96b")]

## Sun angle and colour, sky, ambient light and fog for each time of day (FR-7).
const TIMES := [
	{"name": "Afternoon", "pitch": -38.0, "sun": Color("#ffe3b8"), "energy": 0.8, "top": Color("#7fa9d6"), "horizon": Color("#ecd9bd"), "ambient": 0.55, "fog": Color("#e6d3b3"), "night": 0.0},
	{"name": "Evening", "pitch": -10.0, "sun": Color("#ff9a5a"), "energy": 0.7, "top": Color("#4c5f96"), "horizon": Color("#f0a46c"), "ambient": 0.45, "fog": Color("#c98f74"), "night": 0.4},
	{"name": "Night", "pitch": -55.0, "sun": Color("#8fa6d8"), "energy": 0.18, "top": Color("#0b1026"), "horizon": Color("#232a45"), "ambient": 0.9, "fog": Color("#1c2238"), "night": 1.0},
]

var data: Dictionary
var time_index := 0
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var _environment: Environment
var _solid := PackedVector3Array() # wall triangles for one shared collision shape
var _painted: SurfaceTool
var _cells: Dictionary = {} # Vector2i -> SurfaceTool
var _facade := ShaderMaterial.new()
var _photos: Dictionary = {} # path -> material
var _props: StreetProps
var _main_roads: Array = [] # segments whose frontage gets shops


static func load_data() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("Could not read %s" % DATA_PATH)
		return {}
	parsed["buildings"].append_array(_extra_buildings())
	return parsed


## Footprints missing from OpenStreetMap, packed by tools/build_town.py. Optional.
static func _extra_buildings() -> Array:
	var out: Array = []
	if not FileAccess.file_exists(FOOTPRINTS_PATH):
		return out
	var packed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOOTPRINTS_PATH))
	for row: Array in packed["rows"]:
		var points: Array = []
		var x := 0.0
		var z := 0.0
		for i in range(1, row.size(), 2):
			x += row[i] * 0.5
			z += row[i + 1] * 0.5
			points.append([x, z])
		out.append({"osm": "", "height": row[0] * 0.5, "points": points})
	return out


## Closest road point at least min_distance from the target, so links never drop
## the player inside a building or with the camera against a wall.
static func road_point(town: Dictionary, target: Vector2, min_distance := 22.0) -> Vector2:
	var best := target
	var best_distance := INF
	for road: Dictionary in town["roads"]:
		var line: Array = road["points"]
		for i in line.size() - 1:
			var a := Vector2(line[i][0], line[i][1])
			var b := Vector2(line[i + 1][0], line[i + 1][1])
			var steps := maxi(1, ceili(a.distance_to(b) / 3.0))
			for step in steps + 1:
				var p := a.lerp(b, float(step) / steps)
				var distance := p.distance_to(target)
				if distance >= min_distance and distance < best_distance:
					best = p
					best_distance = distance
	return best


func _ready() -> void:
	data = load_data()
	var half: float = data["half_size"]
	_light_and_sky()
	_ground(half)
	for road: Dictionary in data["roads"]:
		_road(_points(road["points"]), road["width"])
	_buildings()
	for water: Dictionary in data["water"]:
		_tank(_points(water["points"]))
	_boundary(half)
	_commit_painted()
	_props = StreetProps.new(data)
	add_child(_props)
	_collision()
	_place_labels()
	_apply_time()


## Moves to the next time of day and returns its name.
func next_time() -> String:
	time_index = (time_index + 1) % TIMES.size()
	_apply_time()
	return TIMES[time_index]["name"]


func _apply_time() -> void:
	var time: Dictionary = TIMES[time_index]
	_sun.rotation_degrees = Vector3(time["pitch"], -55, 0)
	_sun.light_color = time["sun"]
	_sun.light_energy = time["energy"]
	_sky.sky_top_color = time["top"]
	_sky.sky_horizon_color = time["horizon"]
	_sky.ground_horizon_color = time["horizon"]
	_environment.ambient_light_energy = time["ambient"]
	_environment.fog_light_color = time["fog"]
	_facade.set_shader_parameter("night", time["night"])
	for material: StandardMaterial3D in _photos.values():
		material.albedo_color = Color.WHITE.darkened(0.65 * time["night"])
	_props.set_night(time["night"])


## Unshaded, so a photograph looks as it was taken; dimmed with the time of day.
func photo_material(path: String) -> StandardMaterial3D:
	if not _photos.has(path):
		var image := Image.new()
		image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
		image.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.disable_fog = true
		_photos[path] = material
	return _photos[path]


func _buildings() -> void:
	var sacred := {} # outline id -> name, for structures that must not be invented
	var modelled := {} # outline id -> name, for the temple built from photos
	for landmark: Dictionary in Landmarks.load_all(data):
		if landmark.get("model", "") == "awaiting_reference":
			sacred[landmark["osm"]] = landmark["name"]
		elif landmark.get("model", "") == "partial_from_photos":
			modelled[landmark["osm"]] = landmark["name"]
	for road: Dictionary in data["roads"]:
		if road["class"] == "primary":
			var line := _points(road["points"])
			for s in line.size() - 1:
				_main_roads.append([line[s], line[s + 1]])
	var i := 0
	for building: Dictionary in data["buildings"]:
		var ring := _points(building["points"])
		if modelled.has(building["osm"]):
			_use_cell(ring[0])
			Temple.new(self).temple(ring, modelled[building["osm"]])
			continue
		if sacred.has(building["osm"]) or building.get("worship", false):
			_awaiting_reference(ring, building["height"], sacred.get(building["osm"], "Place of worship"))
			continue
		var paint := WALLS[i % WALLS.size()]
		paint.a = 1.0 if _fronts_main_road(ring[0]) else 0.5
		_prism(ring, 0.0, building["height"], paint, true)
		i += 1


func _fronts_main_road(at: Vector2) -> bool:
	for segment: Array in _main_roads:
		var a: Vector2 = segment[0]
		if absf(a.x - at.x) < 400.0 and Geometry2D.get_closest_point_to_segment(at, a, segment[1]).distance_to(at) < 18.0:
			return true
	return false


## Temples and other religious structures stay plain blocks until a reference is
## supplied: no entrances, tiers, pillars or deities (docs/accuracy-rules.md).
func _awaiting_reference(ring: PackedVector2Array, height: float, title: String) -> void:
	_prism(ring, 0.0, height, Color(STONE, 0.0), true) # alpha 0: no windows or doors
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var label := Label3D.new()
	label.text = "%s\nShape awaiting reference" % title
	label.position = Vector3(box.get_center().x, height + 3.0, box.get_center().y)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.03
	label.outline_size = 10
	label.visibility_range_end = 250.0
	add_child(label)


func _tank(ring: PackedVector2Array) -> void:
	# A flat reflective plane, not simulated water (PRD section 7.3). Only the temple tank has
	# anything built round or in it, from photographs (temple.gd).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices := Geometry2D.triangulate_polygon(ring)
	for i in range(0, indices.size(), 3):
		var a := ring[indices[i]]
		var b := ring[indices[i + 1]]
		var c := ring[indices[i + 2]]
		_tri(st, Vector3(a.x, 0.06, a.y), Vector3(b.x, 0.06, b.y), Vector3(c.x, 0.06, c.y), Vector3.UP)
	var material := StandardMaterial3D.new()
	material.albedo_color = WATER
	material.metallic = 0.4
	material.roughness = 0.1
	st.set_material(material)
	_instance(st.commit())
	if Geometry2D.is_point_in_polygon(TEMPLE_TANK_POINT, ring):
		Temple.new(self).tank(ring)
		return
	for i in ring.size():
		_barrier(ring[i], ring[(i + 1) % ring.size()])


func _road(line: PackedVector2Array, width: float) -> void:
	var lift := 0.02 + width * 0.001 # wider roads sit on top at junctions
	for i in line.size() - 1:
		var along := (line[i + 1] - line[i]).normalized()
		var side := along.orthogonal() * width / 2
		var a := line[i] - along * width / 4
		var b := line[i + 1] + along * width / 4
		_use_cell(a)
		_quad(Vector3(a.x - side.x, lift, a.y - side.y), Vector3(a.x + side.x, lift, a.y + side.y),
			Vector3(b.x + side.x, lift, b.y + side.y), Vector3(b.x - side.x, lift, b.y - side.y), Vector3.UP, ROAD)
		if width >= 5.5:
			for edge: float in [-1.0, 1.0]:
				var outer := side * edge
				var inner := side * edge * (1.0 - 0.6 / width)
				_quad(Vector3(line[i].x + inner.x, lift + 0.004, line[i].y + inner.y), Vector3(line[i].x + outer.x, lift + 0.004, line[i].y + outer.y),
					Vector3(line[i + 1].x + outer.x, lift + 0.004, line[i + 1].y + outer.y), Vector3(line[i + 1].x + inner.x, lift + 0.004, line[i + 1].y + inner.y), Vector3.UP, KERB)


## Extrudes a footprint from base to base + height: walls, flat roof and optional collision.
func _prism(ring: PackedVector2Array, base: float, height: float, color: Color, solid: bool) -> void:
	_use_cell(ring[0])
	var winding := 1.0 if _signed_area(ring) > 0 else -1.0
	var top := base + height
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var out := (b - a).normalized().orthogonal() * winding
		var normal := Vector3(out.x, 0, out.y)
		var corners: Array[Vector3] = [Vector3(a.x, base, a.y), Vector3(b.x, base, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)]
		var run := a.distance_to(b)
		_quad(corners[0], corners[1], corners[2], corners[3], normal, color,
			[Vector2(0, 0), Vector2(run, 0), Vector2(run, height), Vector2(0, height)], Vector2(run, height))
		if solid:
			for c: int in [0, 1, 2, 0, 2, 3]:
				_solid.append(corners[c])
	var indices := Geometry2D.triangulate_polygon(ring)
	_painted.set_color(Color(color.darkened(0.25), 0.0))
	_painted.set_uv(Vector2.ZERO)
	_painted.set_uv2(Vector2.ZERO)
	for i in range(0, indices.size(), 3):
		var p := [ring[indices[i]], ring[indices[i + 1]], ring[indices[i + 2]]]
		_tri(_painted, Vector3(p[0].x, top, p[0].y), Vector3(p[1].x, top, p[1].y), Vector3(p[2].x, top, p[2].y), Vector3.UP)


## An unseen wall that stops people walking into water.
func _barrier(a: Vector2, b: Vector2) -> void:
	var low_a := Vector3(a.x, 0, a.y)
	var low_b := Vector3(b.x, 0, b.y)
	var up := Vector3(0, 1.0, 0)
	_solid.append_array(PackedVector3Array([low_a, low_b, low_b + up, low_a, low_b + up, low_a + up]))


func _thick_wall(a: Vector2, b: Vector2, height: float, thickness: float, color: Color) -> void:
	var side := (b - a).normalized().orthogonal() * thickness / 2
	_prism(PackedVector2Array([a - side, b - side, b + side, a + side]), 0.0, height, color, true)


func _boundary(half: float) -> void:
	var corners := [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	for i in 4:
		_thick_wall(corners[i], corners[(i + 1) % 4], 2.0, 1.0, Color(Color("#7a6a55"), 0.0))


func _signed_area(ring: PackedVector2Array) -> float:
	var area := 0.0
	for i in ring.size():
		area += ring[i].cross(ring[(i + 1) % ring.size()])
	return area / 2


func _points(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in raw:
		out.append(Vector2(p[0], p[1]))
	return out


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color,
		uv := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], size := Vector2.ZERO) -> void:
	if size == Vector2.ZERO:
		color.a = 0.0 # flat surfaces are never facades
	_painted.set_color(color)
	_painted.set_uv2(size)
	_tri(_painted, a, b, c, normal, [uv[0], uv[1], uv[2]])
	_tri(_painted, a, c, d, normal, [uv[0], uv[2], uv[3]])


## Godot treats clockwise triangles as front faces, so order them by the wanted normal.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, uv := []) -> void:
	var flip := (b - a).cross(c - a).dot(normal) > 0
	var corners := [a, c, b] if flip else [a, b, c]
	var coords := uv
	if flip and not uv.is_empty():
		coords = [uv[0], uv[2], uv[1]]
	st.set_normal(normal)
	for i in 3:
		if not coords.is_empty():
			st.set_uv(coords[i])
		st.add_vertex(corners[i])


## Points _painted at the mesh for the cell holding this position.
func _use_cell(at: Vector2) -> void:
	var key := Vector2i((at / CELL).floor())
	if not _cells.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_cells[key] = st
	_painted = _cells[key]


func _commit_painted() -> void:
	_facade.shader = preload("res://scripts/facade.gdshader")
	for st: SurfaceTool in _cells.values():
		st.set_material(_facade)
		_instance(st.commit())
	_cells.clear()


func _collision() -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_solid)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	add_child(body)


func _ground(half: float) -> void:
	var size := Vector3(half * 2, 1, half * 2)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = GROUND
	material.roughness = 0.95
	mesh.material = material
	var instance := _instance(mesh)
	instance.position.y = -0.5
	var box := BoxShape3D.new()
	box.size = size
	var collider := CollisionShape3D.new()
	collider.shape = box
	var body := StaticBody3D.new()
	body.add_child(collider)
	instance.add_child(body)


func _instance(mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	return instance


## Names of mapped places, shown only up close to keep the view clear and draw calls low.
func _place_labels() -> void:
	for place: Dictionary in data["places"]:
		var at := Vector2(place["x"], place["z"])
		var height := 3.2
		for building: Dictionary in data["buildings"]:
			var first: Array = building["points"][0]
			if absf(first[0] - at.x) < 150.0 and absf(first[1] - at.y) < 150.0 and Geometry2D.is_point_in_polygon(at, _points(building["points"])):
				height = maxf(height, building["height"] + 0.8)
		var label := Label3D.new()
		label.text = place["name"]
		label.position = Vector3(at.x, height, at.y)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.008
		label.outline_size = 10
		label.visibility_range_end = 45.0
		add_child(label)


func _light_and_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -55, 0)
	sun.light_color = Color("#ffe3b8")
	sun.light_energy = 0.8
	sun.shadow_enabled = not DisplayServer.is_touchscreen_available() # phones skip shadows
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	_sun = sun

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#7fa9d6")
	sky_material.sky_horizon_color = Color("#ecd9bd")
	sky_material.ground_horizon_color = Color("#ecd9bd")
	sky_material.ground_bottom_color = Color("#8a7760")
	var sky := Sky.new()
	sky.sky_material = sky_material
	_sky = sky_material

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("#e6d3b3")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.2
	var world := WorldEnvironment.new()
	world.environment = env
	_environment = env
	add_child(world)
