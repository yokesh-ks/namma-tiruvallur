extends SceneTree
## Headless check: godot --headless --path game -s ../tools/check_game.gd

var _failures := 0


func _initialize() -> void:
	var layer: GDScript = load("res://scripts/people_layer.gd")
	var base := {"id": "a", "name": "A", "role": "r", "bio": "b", "spot": {"x": 0, "z": 0}}
	var consent := {"date": "d", "scope": "s", "expiry": "e", "verifier": "v"}
	_expect(layer.is_publishable(base.merged({"status": "sample"})), "sample is shown")
	_expect(not layer.is_publishable(base.merged({"status": "verified"})), "verified without consent is hidden")
	_expect(layer.is_publishable(base.merged({"status": "verified", "consent": consent})), "verified with consent is shown")
	_expect(not layer.is_publishable(base.merged({"status": "archived", "consent": consent})), "archived is hidden")
	_expect(layer.load_people("res://data/people.json").size() > 0, "at least one profile loads")
	var town: Dictionary = load("res://scripts/town.gd").load_data()
	_expect(town.get("roads", []).size() > 0 and town.get("buildings", []).size() > 0, "town has roads and buildings")
	_expect(str(town.get("attribution", "")).contains("OpenStreetMap"), "map data is credited")
	_expect(town.get("buildings", []).all(func(b: Dictionary) -> bool: return not str(b["osm"]).is_empty()), "no satellite-detected buildings load")
	var marks: Array = load("res://scripts/landmarks.gd").load_all(town)
	var listed: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/landmarks.json"))["landmarks"]
	_expect(marks.size() == listed.size(), "every landmark has a mapped outline")
	_expect(marks.all(func(m: Dictionary) -> bool: return not m["sources"].is_empty() and not m["history"].is_empty()), "every landmark has a history note and sources")
	var square := {"buildings": [{"points": [[-5, -5], [5, -5], [5, 5], [-5, 5]]}], "water": []}
	var route: PackedVector2Array = load("res://scripts/path_finder.gd").new(square).route(Vector2(-12, 0), Vector2(12, 0))
	_expect(route.size() > 1 and route[-1] == Vector2(12, 0), "tap-to-walk goes round a building")
	quit(1 if _failures else 0)


func _expect(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
