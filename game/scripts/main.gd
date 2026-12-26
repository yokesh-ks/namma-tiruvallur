extends Node3D
## Bootstrap: builds the town, player, people and UI, and wires them together.

var player: Player
var _start := Vector3.ZERO
var _start_yaw := 0.0
var ui: UILayer
var people: PeopleLayer
var _met: Dictionary = {}
var _landmarks: Array = []
var _landmark: Dictionary = {} # landmark in reach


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
	player.finder = PathFinder.new(town.data)
	var sound := Soundscape.new()
	add_child(sound)
	player.sound = sound
	ui.sound_toggled.connect(sound.set_enabled)
	ui.time_requested.connect(func() -> void: ui.set_time(town.next_time()))

	_landmarks = Landmarks.load_all(town.data)
	_go_to_linked(town.data)

	people.nearby_changed.connect(func(_person: Dictionary) -> void: _refresh_prompt())
	ui.meet_requested.connect(_meet)
	ui.respawn_requested.connect(func() -> void: player.respawn(_start, _start_yaw))


## Puts the player next to the person or place named in ?at=, looking at it.
func _go_to_linked(data: Dictionary) -> void:
	if not OS.has_feature("web"):
		return
	var id := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('at') || ''"))
	if id.is_empty():
		return
	if id == "temple-arch": # on the main road, facing the arch down the approach street
		player.respawn(Vector3(213.0, 0.1, 18.6), atan2(Temple.ARCH_FACING.x, Temple.ARCH_FACING.y))
		return
	for person: Dictionary in PeopleLayer.load_people(PeopleLayer.DATA_PATH):
		if person["id"] == id:
			player.respawn(Vector3(person["spot"]["x"] + 4.0, 0.1, person["spot"]["z"]), PI / 2)
			return
	for landmark: Dictionary in _landmarks:
		if landmark["id"] == id:
			if landmark.get("view", "") != "start": # the start point already faces the temple gateway
				_look_at_from_road(data, landmark["centre"], landmark.get("view_distance", 22.0))
			return
	for place: Dictionary in data["places"]:
		if place["id"] == id:
			if _faces_from_start("way/" + id.trim_prefix("way-")):
				return
			_look_at_from_road(data, Vector2(place["x"], place["z"]), 22.0)
			return


func _faces_from_start(osm: String) -> bool:
	return _landmarks.any(func(mark: Dictionary) -> bool: return mark["osm"] == osm and mark.get("view", "") == "start")


func _look_at_from_road(data: Dictionary, target: Vector2, distance: float) -> void:
	var at := Town.road_point(data, target, distance)
	var toward := target - at
	player.respawn(Vector3(at.x, 0.1, at.y), atan2(-toward.x, -toward.y))


func _process(_delta: float) -> void:
	var found := Landmarks.near(_landmarks, Vector2(player.global_position.x, player.global_position.z))
	if found.get("id", "") != _landmark.get("id", ""):
		_landmark = found
		_refresh_prompt()


## A person in reach takes priority over a landmark.
func _refresh_prompt() -> void:
	if not people.nearby.is_empty():
		ui.set_prompt("meet %s" % people.nearby["name"])
	elif not _landmark.is_empty():
		ui.set_prompt("read about %s" % _landmark["name"])
	else:
		ui.set_prompt("")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E:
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
		if not _landmark.is_empty():
			ui.show_landmark(_landmark)
		return
	_met[person["id"]] = person["name"]
	ui.show_card(person)
	ui.set_met(_met.values())
