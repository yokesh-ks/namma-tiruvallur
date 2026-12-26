extends Node3D
## Bootstrap: builds the town, player, people and UI, and wires them together.

const START := Vector3(0, 0.1, 40)

var player: Player
var ui: UILayer
var people: PeopleLayer
var _met: Dictionary = {}


func _ready() -> void:
	add_child(preload("res://scenes/Town.tscn").instantiate())

	player = preload("res://scenes/Player.tscn").instantiate()
	player.position = START
	add_child(player)

	people = preload("res://scenes/PeopleLayer.tscn").instantiate()
	add_child(people)

	ui = preload("res://scenes/UILayer.tscn").instantiate()
	add_child(ui)
	player.ui = ui

	people.nearby_changed.connect(ui.set_nearby)
	ui.meet_requested.connect(_meet)
	ui.respawn_requested.connect(func() -> void: player.respawn(START))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E:
				if people.nearby:
					_meet()
			KEY_ESCAPE:
				ui.close_card()
			KEY_R:
				player.respawn(START)
			KEY_F3:
				ui.toggle_stats()


func _meet() -> void:
	var person := people.nearby
	if person.is_empty():
		return
	_met[person["id"]] = person["name"]
	ui.show_card(person)
	ui.set_met(_met.values())
