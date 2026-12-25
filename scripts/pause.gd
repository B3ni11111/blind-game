extends CanvasLayer
## Esc: the house holds its breath. Nothing moves and nothing sounds until you go on.
## Continue, Settings, Main menu. (It also comes when the window is left.)

const Cinema := preload("res://scripts/cinema.gd")
const SettingsScreen := preload("res://scripts/settings_screen.gd")

var main: Node
var _box: VBoxContainer
var _settings: Control = null


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	if not main.testing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.72)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	_box = Cinema.menu_box(self)
	var goal: String = main.cinema.goal if main.cinema.goal != "" else main.cinema._prompt_text
	if goal != "": # what you were doing
		var now := Label.new()
		now.text = goal
		now.add_theme_font_override("font", Cinema.serif(3))
		now.add_theme_font_size_override("font_size", 17)
		now.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
		now.position = _box.position + Vector2(4, -74)
		add_child(now)
	Cinema.menu_button("Continue", _box).pressed.connect(go_on)
	Cinema.menu_button("Settings", _box).pressed.connect(_open_settings)
	Cinema.menu_button("Main menu", _box).pressed.connect(_leave)
	var note := Label.new()
	note.text = "THIS CHAPTER WILL START AGAIN FROM ITS BEGINNING."
	note.add_theme_font_override("font", Cinema.serif(3))
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	note.modulate.a = 0.0
	_box.add_child(note)
	var last := _box.get_child(2) as Button
	last.focus_entered.connect(func(): note.modulate.a = 1.0)
	last.focus_exited.connect(func(): note.modulate.a = 0.0)
	(_box.get_child(0) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _settings and _settings.visible:
			_close_settings()
		else:
			go_on()


func go_on() -> void:
	get_tree().paused = false
	if not main.testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


func _open_settings() -> void:
	_box.visible = false
	if _settings:
		_settings.open()
		return
	_settings = SettingsScreen.new()
	_settings.closed.connect(_close_settings)
	add_child(_settings)


func _close_settings() -> void:
	_settings.visible = false
	_box.visible = true
	(_box.get_child(1) as Button).grab_focus()


func _leave() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
