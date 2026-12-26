class_name UILayer
extends CanvasLayer
## HUD: help text, meet prompt, profile card, met list, joystick and FPS readout.

signal meet_requested
signal respawn_requested
signal time_requested
signal sound_toggled(on: bool)

var joystick: Joystick
var _prompt: Button
var _card: PanelContainer
var _card_text: Label
var _card_link: Button
var _card_page := ""
var _met: Label
var _stats: Label
var _stats_clock := 0.0
var _time: Button
var _slow: Button
var _slow_seconds := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var touch := DisplayServer.is_touchscreen_available()
	if touch: # phones shrink the 720 px design height, so enlarge the UI
		get_window().content_scale_factor = 1.5
	var help := _text("Streets © OpenStreetMap contributors (ODbL). Buildings are placeholders.\n" + ("Joystick to walk, drag to look, tap the ground to go there." if touch else "WASD or arrows to walk, Shift to run, drag to look, wheel to zoom, click to go. E meet, R restart, F3 stats."))
	help.custom_minimum_size.x = 460 if touch else 560
	var notes := VBoxContainer.new()
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes.position = Vector2(16, 12)
	root.add_child(notes)
	notes.add_child(help)

	_met = _text("")
	_met.custom_minimum_size.x = 400
	notes.add_child(_met)

	var bar := VBoxContainer.new()
	root.add_child(bar)
	_button(bar, "Return to start").pressed.connect(func() -> void: respawn_requested.emit())
	_time = _button(bar, "Time: Afternoon")
	_time.pressed.connect(func() -> void: time_requested.emit())
	var sound := _button(bar, "Sound: off")
	sound.toggle_mode = true
	sound.toggled.connect(func(on: bool) -> void:
		sound.text = "Sound: on" if on else "Sound: off"
		sound_toggled.emit(on))
	_slow = _button(bar, "Running slowly? Open the directory")
	_slow.visible = false
	_slow.pressed.connect(func() -> void: JavaScriptBridge.eval("location.href = 'directory/'"))
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	_stats = _text("")
	root.add_child(_stats)
	_stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_stats.offset_top = 170
	_stats.offset_left = -220
	_stats.visible = OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("stats")

	_prompt = Button.new()
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.visible = false
	_prompt.custom_minimum_size = Vector2(260, 56)
	_prompt.pressed.connect(func() -> void: meet_requested.emit())
	root.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH

	joystick = Joystick.new()
	joystick.visible = touch
	root.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 32)

	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card = PanelContainer.new()
	_card.visible = false
	centre.add_child(_card)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	_card.add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_card_text = _text("")
	_card_text.custom_minimum_size.x = 380
	scroll.add_child(_card_text)
	_card_link = Button.new()
	_card_link.text = "Open full page"
	_card_link.focus_mode = Control.FOCUS_NONE
	_card_link.custom_minimum_size.y = 44
	_card_link.pressed.connect(func() -> void: OS.shell_open(str(JavaScriptBridge.eval("new URL('%s', location.href).href" % _card_page))))
	column.add_child(_card_link)
	var close := Button.new()
	close.text = "Close"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size.y = 44
	close.pressed.connect(close_card)
	column.add_child(close)


## Shows the action button, or hides it and any open card when nothing is in reach.
func set_prompt(action: String) -> void:
	_prompt.visible = not action.is_empty()
	close_card()
	var verb := "Tap" if DisplayServer.is_touchscreen_available() else "Press E"
	_prompt.text = "%s to %s" % [verb, action]


func show_card(person: Dictionary) -> void:
	var badge := "SAMPLE PROFILE, not a real person" if person["status"] == "sample" else "Verified, published with consent"
	_open_card("%s\n%s · %s\n[ %s ]\n\n%s" % [person["name"], person["role"], person.get("affiliation", ""), badge, person["bio"]], "")


func show_landmark(landmark: Dictionary) -> void:
	var sources := PackedStringArray()
	for source: Dictionary in landmark["sources"]:
		sources.append("%s (%s)" % [source["title"], source["licence"]])
	var check := "" if landmark["verified"] else "[ UNVERIFIED: not yet checked by a local historian ]\n\n"
	_open_card("%s\n\n%s%s\n\n%s\n\n%s\n\nSources: %s" % [landmark["name"], check, landmark["description"],
		landmark["history"], landmark.get("notes", ""), "; ".join(sources)], "directory/landmark-%s.html" % landmark["id"])


func _open_card(body: String, page: String) -> void:
	_card_text.text = body
	_card_page = page
	_card_link.visible = not page.is_empty() and OS.has_feature("web")
	_card.visible = true


func close_card() -> void:
	_card.visible = false


func set_met(names: Array) -> void:
	_met.text = "Met: " + ", ".join(PackedStringArray(names))


func toggle_stats() -> void:
	_stats.visible = not _stats.visible


func set_time(name: String) -> void:
	_time.text = "Time: " + name


func _button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 40
	parent.add_child(button)
	return button


func _process(delta: float) -> void:
	# After ten slow seconds in a browser, point to the directory (PRD section 11.6).
	if OS.has_feature("web") and not _slow.visible:
		_slow_seconds = _slow_seconds + delta if Engine.get_frames_per_second() < 24 else 0.0
		_slow.visible = _slow_seconds > 10.0
	_stats_clock += delta
	if _stats.visible and _stats_clock > 0.5:
		_stats_clock = 0.0
		_stats.text = "%d fps\n%d draw calls" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		]


func _text(content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	return label
