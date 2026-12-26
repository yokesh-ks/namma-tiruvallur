class_name StreetProps
extends Node3D
## Palms, shade trees and street lamps beside the roads, generated in code. Their
## positions are decorative, not surveyed. Nothing is placed on buildings or water.

const CELL := 160.0
const BUCKET := 20.0

var _town: Dictionary
var _buckets: Dictionary = {} # Vector2i -> Array of building outlines
var _roads: Array = [] # [a, b, half_width]
var _lamp_glow: StandardMaterial3D


func _init(town: Dictionary) -> void:
	_town = town


func _ready() -> void:
	_index()
	var palms: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var lamps: Array[Transform3D] = []
	var random := RandomNumberGenerator.new()
	random.seed = 21
	for road: Dictionary in _town["roads"]:
		var line: Array = road["points"]
		var main: bool = road["class"] == "primary"
		for i in line.size() - 1:
			var a := Vector2(line[i][0], line[i][1])
			var b := Vector2(line[i + 1][0], line[i + 1][1])
			var along := (b - a).normalized()
			var side := along.orthogonal()
			var length := a.distance_to(b)
			for step in int(length / 9.0):
				var on_road := a + along * (step * 9.0 + 4.5)
				var way := 1.0 if random.randf() > 0.5 else -1.0
				var at: Vector2 = on_road + side * way * (float(road["width"]) / 2.0 + random.randf_range(1.0, 2.5))
				if not _free(at):
					continue
				var basis := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.8, 1.2))
				var here := Transform3D(basis, Vector3(at.x, 0, at.y))
				var pick := random.randf()
				if main and step % 3 == 0:
					lamps.append(Transform3D(Basis(Vector3.UP, atan2(side.x * way, side.y * way)), Vector3(at.x, 0, at.y)))
				elif pick < 0.16:
					palms.append(here)
				elif pick < 0.26:
					trees.append(here)
	_scatter(_palm_mesh(), palms)
	_scatter(_tree_mesh(), trees)
	_scatter(_lamp_mesh(), lamps)


## Lamp heads glow after dark.
func set_night(amount: float) -> void:
	if _lamp_glow:
		_lamp_glow.emission_energy_multiplier = amount * 3.0


func _index() -> void:
	for building: Dictionary in _town["buildings"]:
		var ring := PackedVector2Array()
		for p: Array in building["points"]:
			ring.append(Vector2(p[0], p[1]))
		_add(ring)
	for water: Dictionary in _town["water"]:
		var ring := PackedVector2Array()
		for p: Array in water["points"]:
			ring.append(Vector2(p[0], p[1]))
		_add(ring)
	for road: Dictionary in _town["roads"]:
		var line: Array = road["points"]
		for i in line.size() - 1:
			_roads.append([Vector2(line[i][0], line[i][1]), Vector2(line[i + 1][0], line[i + 1][1]), road["width"] / 2.0])


func _add(ring: PackedVector2Array) -> void:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	var low := Vector2i((box.position / BUCKET).floor())
	var high := Vector2i((box.end / BUCKET).floor())
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			_buckets.get_or_add(Vector2i(x, y), []).append(ring)


## Clear of every building, water body and carriageway.
func _free(at: Vector2) -> bool:
	if absf(at.x) > _town["half_size"] - 2.0 or absf(at.y) > _town["half_size"] - 2.0:
		return false
	for ring: PackedVector2Array in _buckets.get(Vector2i((at / BUCKET).floor()), []):
		if Geometry2D.is_point_in_polygon(at, ring):
			return false
	for road: Array in _roads:
		var a: Vector2 = road[0]
		if absf(a.x - at.x) < 300.0 and absf(a.y - at.y) < 300.0 and Geometry2D.get_closest_point_to_segment(at, a, road[1]).distance_to(at) < road[2] + 0.6:
			return false
	return true


## One MultiMesh per cell, so distant or unseen groups cost nothing.
func _scatter(mesh: Mesh, transforms: Array[Transform3D]) -> void:
	var cells: Dictionary = {}
	for t in transforms:
		cells.get_or_add(Vector2i((Vector2(t.origin.x, t.origin.z) / CELL).floor()), []).append(t)
	for group: Array in cells.values():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = group.size()
		for i in group.size():
			multi.set_instance_transform(i, group[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		instance.visibility_range_end = 320.0
		add_child(instance)


func _palm_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.2
	trunk.height = 6.0
	trunk.radial_segments = 6
	trunk.rings = 0
	_surface(mesh, [[trunk, Transform3D(Basis(), Vector3(0, 3, 0))]], Color("#8b6b4a"))
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.5, 0.05, 2.6)
	var fronds: Array = []
	for i in 7:
		var basis := Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, 0.45)
		fronds.append([leaf, Transform3D(basis, Vector3(0, 6.0, 0) + basis * Vector3(0, 0, 1.2))])
	_surface(mesh, fronds, Color("#4f7d35"))
	return mesh


func _tree_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.26
	trunk.height = 2.6
	trunk.radial_segments = 6
	trunk.rings = 0
	_surface(mesh, [[trunk, Transform3D(Basis(), Vector3(0, 1.3, 0))]], Color("#6e5138"))
	var crown := SphereMesh.new()
	crown.radius = 1.7
	crown.height = 2.6
	crown.radial_segments = 8
	crown.rings = 4
	_surface(mesh, [[crown, Transform3D(Basis(), Vector3(0, 3.5, 0))]], Color("#5c8a3c"))
	return mesh


func _lamp_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var pole := CylinderMesh.new()
	pole.top_radius = 0.06
	pole.bottom_radius = 0.09
	pole.height = 5.0
	pole.radial_segments = 6
	pole.rings = 0
	var arm := BoxMesh.new()
	arm.size = Vector3(0.08, 0.08, 1.0)
	_surface(mesh, [[pole, Transform3D(Basis(), Vector3(0, 2.5, 0))], [arm, Transform3D(Basis(), Vector3(0, 5.0, -0.45))]], Color("#4a4d50"))
	var head := BoxMesh.new()
	head.size = Vector3(0.22, 0.12, 0.4)
	_lamp_glow = _surface(mesh, [[head, Transform3D(Basis(), Vector3(0, 4.92, -0.95))]], Color("#d8d6cc"))
	_lamp_glow.emission_enabled = true
	_lamp_glow.emission = Color("#ffc773")
	_lamp_glow.emission_energy_multiplier = 0.0
	return mesh


## Merges primitive parts that share a colour into one surface.
func _surface(mesh: ArrayMesh, parts: Array, color: Color) -> StandardMaterial3D:
	var st := SurfaceTool.new()
	for part: Array in parts:
		st.append_from(part[0], 0, part[1])
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	st.set_material(material)
	st.commit(mesh)
	return material
