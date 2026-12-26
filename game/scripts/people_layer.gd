class_name PeopleLayer
extends Node3D
## Places profile characters from data/people.json and reports who is in reach.

signal nearby_changed(person: Dictionary)

const DATA_PATH := "res://data/people.json"

var nearby: Dictionary = {}


func _ready() -> void:
	for person: Dictionary in load_people(DATA_PATH):
		_spawn(person)


## Only sample profiles, or verified ones with a recorded consent, are returned (FR-26, FR-27).
static func load_people(path: String) -> Array:
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary or not data.get("people") is Array:
		push_error("Could not read people from %s" % path)
		return []
	return data["people"].filter(is_publishable)


static func is_publishable(person: Variant) -> bool:
	if not person is Dictionary:
		return false
	for key: String in ["id", "name", "role", "bio", "spot", "status"]:
		if not person.has(key):
			return false
	if person["status"] == "sample":
		return true
	var consent: Variant = person.get("consent")
	return person["status"] == "verified" and consent is Dictionary and consent.has_all(["date", "scope", "expiry", "verifier"])


func _spawn(person: Dictionary) -> void:
	var area := Area3D.new()
	area.position = Vector3(person["spot"]["x"], 0, person["spot"]["z"])
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.5
	shape.shape = sphere
	shape.position.y = 1.0
	area.add_child(shape)

	var mesh := CapsuleMesh.new()
	mesh.radius = 0.3
	mesh.height = 1.7
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(person.get("look", {}).get("color", "#b5563c"))
	mesh.material = material
	var figure := MeshInstance3D.new()
	figure.mesh = mesh
	figure.position.y = 0.85
	area.add_child(figure)

	var label := Label3D.new()
	label.text = "%s\n%s" % [person["name"], person["status"].to_upper()]
	label.position.y = 2.3
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.006
	label.outline_size = 10
	area.add_child(label)

	area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			nearby = person
			nearby_changed.emit(person))
	area.body_exited.connect(func(body: Node3D) -> void:
		if body is Player and nearby == person:
			nearby = {}
			nearby_changed.emit({}))
	add_child(area)
