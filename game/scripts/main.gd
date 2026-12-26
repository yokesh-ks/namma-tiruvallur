extends Node3D
## Bootstrap: builds the town, player, people and UI, and wires them together.

var player: Player
var _start := Vector3.ZERO
var _start_yaw := 0.0
var ui: UILayer
var people: PeopleLayer
var _met: Dictionary = {}


func _ready() -> void:
	var town: Town = preload("res://scenes/Town.tscn").instantiate()
	add_child(town)
	var start: Dictionary = town.data["start"]
	_start = Vector3(start["x"], 0.1, start["z"])
	_start_yaw = deg_to_rad(start["yaw_deg"])

	player = preload("res://scenes/Player.tscn").instantiate()
	player.position = _start
	add_child(player)
	player.respawn(_start, _start_yaw)

	people = preload("res://scenes/PeopleLayer.tscn").instantiate()
	add_child(people)

	ui = preload("res://scenes/UILayer.tscn").instantiate()
	add_child(ui)
	player.ui = ui

	_go_to_linked(town.data)

	people.nearby_changed.connect(ui.set_nearby)
	ui.meet_requested.connect(_meet)
	ui.respawn_requested.connect(func() -> void: player.respawn(_start, _start_yaw))


## Puts the player next to the person or place named in ?at=, looking at it.
func _go_to_linked(data: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	var id := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('at') || ''"))
	if id.is_empty():
		return
	for person: Dictionary in PeopleLayer.load_people(PeopleLayer.DATA_PATH):
		if person["id"] == id:
			player.respawn(Vector3(person["spot"]["x"] + 4.0, 0.1, person["spot"]["z"]), PI / 2)
			return
	for place: Dictionary in data["places"]:
		if place["id"] == id:
			if "way/" + id.trim_prefix("way-") == Town.TEMPLE: # the start point already faces the gateway
				return
			var at := Town.road_point(data, Vector2(place["x"], place["z"]))
			var toward := Vector2(place["x"], place["z"]) - at
			player.respawn(Vector3(at.x, 0.1, at.y), atan2(-toward.x, -toward.y))
			return


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E:
				if people.nearby:
					_meet()
			KEY_ESCAPE:
				ui.close_card()
			KEY_R:
				player.respawn(_start, _start_yaw)
			KEY_F3:
				ui.toggle_stats()


func _meet() -> void:
	var person := people.nearby
	if person.is_empty():
		return
	_met[person["id"]] = person["name"]
	ui.show_card(person)
	ui.set_met(_met.values())
