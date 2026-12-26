class_name PathFinder
extends RefCounted
## Routes tap-to-walk around buildings and water. A grid is built only for the patch
## between the two points, so there is no town-wide navigation mesh to store.

const STEP := 1.0 # grid cell in metres
const MARGIN := 30.0 # room to go round things at the edges of the patch
const CLEARANCE := 0.45 # player radius plus a little
const BUCKET := 40.0

var _buckets: Dictionary = {} # Vector2i -> Array of [grown ring, bounds]


func _init(town: Dictionary) -> void:
	for shape: Dictionary in town["buildings"] + town["water"]:
		if shape.get("flat", false):
			continue
		var ring := PackedVector2Array()
		for p: Array in shape["points"]:
			ring.append(Vector2(p[0], p[1]))
		add_obstacle(ring)


func add_obstacle(ring: PackedVector2Array) -> void:
	for grown: PackedVector2Array in Geometry2D.offset_polygon(ring, CLEARANCE):
		var box := Rect2(grown[0], Vector2.ZERO)
		for p in grown:
			box = box.expand(p)
		var entry := [grown, box]
		var low := Vector2i((box.position / BUCKET).floor())
		var high := Vector2i((box.end / BUCKET).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				_buckets.get_or_add(Vector2i(x, y), []).append(entry)


## Waypoints from `from` to as near `to` as can be reached; empty if there is no way.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var area := Rect2(from, Vector2.ZERO).expand(to).grow(MARGIN)
	var origin := area.position
	var size := Vector2i((area.size / STEP).ceil())
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2(STEP, STEP)
	grid.offset = origin + Vector2(STEP, STEP) / 2
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

	var done := {}
	var low := Vector2i((area.position / BUCKET).floor())
	var high := Vector2i((area.end / BUCKET).floor())
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for entry: Array in _buckets.get(Vector2i(x, y), []):
				if not done.has(entry):
					done[entry] = true
					_block(grid, origin, size, entry[0], entry[1])

	var start := Vector2i(((from - origin) / STEP).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var goal := Vector2i(((to - origin) / STEP).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	grid.set_point_solid(start, false) # the player is standing there
	var cells := grid.get_id_path(start, goal, true)
	var out := PackedVector2Array()
	if cells.size() < 2:
		return out
	# Keep only the corners that are needed: skip ahead while the way is clear.
	var here := 0
	while here < cells.size() - 1:
		var next := here + 1
		while next + 1 < cells.size() and _clear(grid, cells[here], cells[next + 1]):
			next += 1
		out.append(grid.get_point_position(cells[next]))
		here = next
	if cells[-1] == goal and not grid.is_point_solid(goal):
		out[-1] = to
	return out


func _block(grid: AStarGrid2D, origin: Vector2, size: Vector2i, ring: PackedVector2Array, box: Rect2) -> void:
	var low := Vector2i(((box.position - origin) / STEP).floor()).clamp(Vector2i.ZERO, size)
	var high := Vector2i(((box.end - origin) / STEP).ceil()).clamp(Vector2i.ZERO, size)
	for x in range(low.x, high.x):
		for y in range(low.y, high.y):
			var cell := Vector2i(x, y)
			if Geometry2D.is_point_in_polygon(grid.get_point_position(cell), ring):
				grid.set_point_solid(cell, true)


func _clear(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var steps := int(Vector2(a).distance_to(Vector2(b)) * 2.0) + 1
	for i in steps + 1:
		if grid.is_point_solid(Vector2i(Vector2(a).lerp(Vector2(b), float(i) / steps).round())):
			return false
	return true
