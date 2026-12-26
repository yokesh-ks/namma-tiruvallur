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
	_expect(layer.load_people("res://data/people.json").size() == 1, "one profile loads")
	quit(1 if _failures else 0)


func _expect(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
