extends Control
## The main menu: the title over a corridor (menu_scene.gd). Begin / Continue, Chapters, Quit.
## The test runs (--autotest, --story, ...) skip it and go straight into the game.

const Main := preload("res://scripts/main.gd")
const Cinema := preload("res://scripts/cinema.gd")
const Scene := preload("res://scripts/menu_scene.gd")
const GAME := "res://scenes/main.tscn"
const TEST_ARGS := ["--autotest=", "--model=", "--features=", "--tour=", "--perf", "--stalker=", "--story="]
const CHAPTERS := ["Prologue", "One.  Hide and Seek", "Two.  Supper", "Three.  The House at Night", "Four.  The Knife"]

var _main_box: VBoxContainer
var _chapter_box: VBoxContainer
var _black: ColorRect
var _going := false


func _ready() -> void:
	# test runs go straight into the game (the free hunt, or the story with --story=)
	for a in OS.get_cmdline_user_args():
		for t in TEST_ARGS:
			if a.begins_with(t):
				Main.level = "story" if t == "--story=" else "level1"
				get_tree().change_scene_to_file.call_deferred(GAME)
				return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var scene := Scene.new()
	add_child(scene)
	var hum := AudioStreamPlayer.new()
	hum.stream = Main.Weather._loop("res://audio/dread_loop.wav")
	hum.volume_db = -20.0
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
	_main_box = _box()
	if saved > 0:
		_button("Continue", _main_box).pressed.connect(_play.bind("story", saved))
	_button("Begin", _main_box).pressed.connect(_play.bind("story", 0))
	_button("Chapters", _main_box).pressed.connect(_show_chapters.bind(true))
	_button("Quit", _main_box).pressed.connect(get_tree().quit)
	_chapter_box = _box()
	_chapter_box.visible = false
	for i in CHAPTERS.size():
		_button(CHAPTERS[i], _chapter_box).pressed.connect(_play.bind("story", i))
	_button("Free hunt", _chapter_box).pressed.connect(_play.bind("level1", 0))
	_button("Back", _chapter_box).pressed.connect(_show_chapters.bind(false))
	(_main_box.get_child(0) as Button).grab_focus()

	var note := Label.new()
	note.text = "HEADPHONES.   LIGHTS OFF."
	note.add_theme_font_override("font", Cinema.serif(5))
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	note.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	note.position = Vector2(110, -64)
	add_child(note)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)

	for a in OS.get_cmdline_user_args(): # screenshots of the menu
		if a.begins_with("--menu-shot="):
			_shots(a.substr("--menu-shot=".length()), scene)


func _box() -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 6)
	b.position = Vector2(100, 290)
	add_child(b)
	return b


func _button(text: String, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, 46)
	b.add_theme_font_override("font", Cinema.serif(2))
	b.add_theme_font_size_override("font_size", 25)
	for s in ["normal", "pressed", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.42))
	for s in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(s, Color(1, 1, 1, 1))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	b.add_theme_constant_override("shadow_outline_size", 12)
	b.mouse_entered.connect(b.grab_focus)
	parent.add_child(b)
	return b


func _show_chapters(on: bool) -> void:
	_main_box.visible = not on
	_chapter_box.visible = on
	((_chapter_box if on else _main_box).get_child(0) as Button).grab_focus()


func _play(which: String, chapter: int) -> void:
	if _going:
		return
	_going = true
	Main.level = which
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
	get_tree().quit()
