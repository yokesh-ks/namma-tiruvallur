class_name Landmarks
extends RefCounted
## Landmark records from data/landmarks.json, matched to their mapped outlines (FR-16, FR-17).

const DATA_PATH := "res://data/landmarks.json"
const REACH := 14.0 # metres from the outline at which the detail view is offered


static func load_all(town: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_error("Could not read %s" % DATA_PATH)
		return []
	var out: Array = []
	for record: Dictionary in parsed["landmarks"]:
		var ring := outline(town, record["osm"])
		if ring.is_empty():
			push_warning("Landmark %s has no outline in the town data" % record["id"])
			continue
		record["ring"] = ring
		var box := Rect2(ring[0], Vector2.ZERO)
		for p in ring:
			box = box.expand(p)
		record["centre"] = box.get_center()
		out.append(record)
	return out


static func outline(town: Dictionary, osm: String) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for shape: Dictionary in town["buildings"] + town["water"]:
		if shape["osm"] == osm:
			for p: Array in shape["points"]:
				ring.append(Vector2(p[0], p[1]))
	return ring


## The landmark within reach of a point, or an empty dictionary.
static func near(landmarks: Array, at: Vector2) -> Dictionary:
	for landmark: Dictionary in landmarks:
		var ring: PackedVector2Array = landmark["ring"]
		if Geometry2D.is_point_in_polygon(at, ring):
			return landmark
		for i in ring.size():
			if Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()]).distance_to(at) < REACH:
				return landmark
	return {}
