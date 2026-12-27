extends Control
## The main menu: the title over a corridor (menu_scene.gd). Begin / Continue, Chapters, Quit.
## The test runs (--autotest, --story, ...) skip it and go straight into the game.

const Main := preload("res://scripts/main.gd")
const Cinema := preload("res://scripts/cinema.gd")
const Scene := preload("res://scripts/menu_scene.gd")
const Settings := preload("res://scripts/settings.gd")
const SettingsScreen := preload("res://scripts/settings_screen.gd")
const GAME := "res://scenes/main.tscn"
const TEST_ARGS := ["--autotest=", "--model=", "--features=", "--tour=", "--perf", "--stalker=", "--hands=", "--story="]
const CHAPTERS := ["The First Click", "School", "The Guest", "Hide and Seek", "Supper", "The Wood", "The Fire", "Her Records", "The House at Night", "The Knife", "The Smoke", "The Rain"]

var _main_box: VBoxContainer
var _chapter_box: VBoxContainer
var _black: ColorRect
var _going := false
var _settings_button: Button
var _settings: Control = null


## A test run (tools/test.mjs) shows itself small, in the corner of the screen, so that whoever
## is there can see that it goes on. The pictures it takes stay full size.
func _little_window() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slot=") and DisplayServer.get_name() != "headless":
			var w := get_window()
			w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			w.content_scale_size = Vector2i(1600, 900)
			var room := DisplayServer.screen_get_usable_rect(DisplayServer.get_primary_screen())
			w.size = Vector2i(16, 9) * int(room.size.x * 0.3 / 16.0)
			w.position = room.end - Vector2i((w.size.x + 10) * (int(a.trim_prefix("--slot=")) % 3 + 1), w.size.y + 10)
			w.title = "Echo: a check is running (no sound)"


func _ready() -> void:
	_little_window()
	# test runs go straight into the game (the free hunt, or the story with --story=)
	for a in OS.get_cmdline_user_args():
		for t in TEST_ARGS:
			if a.begins_with(t):
				Main.testing = true
				Settings.setup(get_tree(), false)
				Main.level = "story" if t == "--story=" else "level1"
				get_tree().change_scene_to_file.call_deferred(GAME)
				return
	# The window opens without taking the keyboard, so that a test run never does (tools/test.mjs).
	# This is somebody who came to play: take it.
	var played := not Array(OS.get_cmdline_user_args()).any(func(a): return a.begins_with("--menu-shot="))
	Settings.setup(get_tree(), played)
	if played:
		get_window().unfocusable = false
		get_window().grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var scene := Scene.new()
	add_child(scene)
	var hum := AudioStreamPlayer.new()
	hum.stream = Main.Weather._loop("res://audio/dread_loop.wav")
	hum.volume_db = -20.0
	hum.bus = &"Music"
	add_child(hum)
	hum.play()

	var title := Label.new()
	title.text = "ECHO"
	title.add_theme_font_override("font", Cinema.serif(34))
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_outline_size", 24)
	title.position = Vector2(104, 92)
	add_child(title)

	var saved := 0
	var f := ConfigFile.new()
	if f.load(Main.SAVE) == OK:
		saved = clampi(int(f.get_value("story", "chapter", 0)), 0, CHAPTERS.size() - 1)
	_main_box = Cinema.menu_box(self)
	if saved > 0:
		var kept := bool(f.get_value("story", "coin", false))
		Cinema.menu_button("Continue", _main_box).pressed.connect(func():
			_play("story", saved)
			Main.coin = kept)
	Cinema.menu_button("Begin", _main_box).pressed.connect(_play.bind("story", 0))
	Cinema.menu_button("Chapters", _main_box).pressed.connect(_show_chapters.bind(true))
	_settings_button = Cinema.menu_button("Settings", _main_box)
	_settings_button.pressed.connect(_open_settings)
	Cinema.menu_button("Quit", _main_box).pressed.connect(get_tree().quit)
	_chapter_box = Cinema.menu_box(self)
	_chapter_box.visible = false
	for i in CHAPTERS.size():
		Cinema.menu_button(CHAPTERS[i], _chapter_box).pressed.connect(_play.bind("story", i))
	Cinema.menu_button("Free hunt", _chapter_box).pressed.connect(_play.bind("level1", 0))
	Cinema.menu_button("Back", _chapter_box).pressed.connect(_show_chapters.bind(false))
	for b in _chapter_box.get_children(): # (there are many: smaller, and higher up)
		b.custom_minimum_size.y = 34
		b.add_theme_font_size_override("font_size", 21)
	_chapter_box.position.y = 226
	(_main_box.get_child(0) as Button).grab_focus()

	var note := Label.new()
	note.text = "HEADPHONES.   LIGHTS OFF."
	note.add_theme_font_override("font", Cinema.serif(5))
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	note.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	note.position = Vector2(110, -64)
	add_child(note)
	# which version this is, bottom right (only the copy that play.bat makes has this file: tools/play.mjs)
	if FileAccess.file_exists("res://built.txt"):
		var built := Label.new()
		built.text = FileAccess.get_file_as_string("res://built.txt").strip_edges()
		built.add_theme_font_size_override("font_size", 14)
		built.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
		built.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		built.anchor_left = 1.0
		built.anchor_right = 1.0
		built.anchor_top = 1.0
		built.anchor_bottom = 1.0
		built.offset_left = -620.0
		built.offset_right = -110.0
		built.offset_top = -64.0
		built.offset_bottom = -40.0
		add_child(built)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	for a in OS.get_cmdline_user_args(): # screenshots of the menu
		if a.begins_with("--menu-shot="):
			_shots(a.substr("--menu-shot=".length()), scene)


func _open_settings() -> void:
	_main_box.visible = false
	if _settings:
		_settings.open()
		return
	_settings = SettingsScreen.new()
	_settings.closed.connect(_close_settings)
	add_child(_settings)
	move_child(_settings, _black.get_index())


func _close_settings() -> void:
	_settings.visible = false
	_main_box.visible = true
	_settings_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if _settings and _settings.visible:
			_close_settings()
		elif _chapter_box and _chapter_box.visible:
			_show_chapters(false)


func _show_chapters(on: bool) -> void:
	_main_box.visible = not on
	_chapter_box.visible = on
	((_chapter_box if on else _main_box).get_child(0) as Button).grab_focus()


func _play(which: String, chapter: int) -> void:
	if _going:
		return
	_going = true
	Main.level = which
	Main.coin = false
	Main.chapter = chapter
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.9)
	tw.tween_callback(func(): get_tree().change_scene_to_file(GAME))


func _shots(folder: String, scene: Node) -> void:
	scene._t = 0.0
	scene._n = 4
	await get_tree().create_timer(1.6).timeout
	get_viewport().get_texture().get_image().save_png(folder.path_join("menu_main.png"))
	_show_chapters(true)
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(folder.path_join("menu_levels.png"))
	_show_chapters(false)
	_open_settings()
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(folder.path_join("menu_settings.png"))
	get_tree().quit()
