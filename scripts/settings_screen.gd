extends Control
## The settings: a row each, changed with the arrow keys or the mouse. Opened from the main menu
## and from the pause (pause.gd), which put it away again when it says `closed`.

signal closed

const Settings := preload("res://scripts/settings.gd")
const Cinema := preload("res://scripts/cinema.gd")
const ROWS := [ # a heading, or [what it says, the setting, from, to]. Without from and to it is on or off
	["SOUND"], ["Everything", "volume", 0.0, 1.0], ["Voices", "voices", 0.0, 1.0], ["The house", "world", 0.0, 1.0], ["Dread", "music", 0.0, 1.0],
	["MOUSE"], ["Speed", "mouse", 0.2, 3.0], ["Up is down", "invert"],
	["PICTURE"], ["Brightness", "bright", 0.5, 2.0], ["Sharpness", "sharp", 0.5, 1.0], ["Shaking", "shake", 0.0, 1.0], ["Full screen", "full"],
	["WORDS"], ["Subtitles", "subtitles"], ["Size", "text", 0.8, 1.6],
]
const KEYS := [
	["SPACE  /  LEFT BUTTON", "click your tongue"], ["MOUSE", "look around"], ["W A S D", "walk"], ["SHIFT", "run"],
	["E", "doors, hiding, take, put down"], ["RIGHT BUTTON", "throw what you hold"], ["ESC", "pause"],
]

var _back: Button
var _try: AudioStreamPlayer      # how loud is that now?


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0.8)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.position = Vector2(104, 196)
	add_child(box)
	for r in ROWS:
		if r.size() == 1:
			box.add_child(_small(r[0], 38))
			continue
		var row := Row.new(r)
		row.changed.connect(_hear)
		box.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	box.add_child(gap)
	_back = Cinema.menu_button("Back", box)
	_back.pressed.connect(closed.emit)
	var keys := VBoxContainer.new()
	keys.add_theme_constant_override("separation", 2)
	keys.position = Vector2(930, 196)
	add_child(keys)
	keys.add_child(_small("KEYS", 38))
	for k in KEYS:
		var line := HBoxContainer.new()
		var a := _small(k[0], 34)
		a.custom_minimum_size.x = 268
		line.add_child(a)
		var b := _small(k[1], 34)
		b.add_theme_font_override("font", Cinema.serif(1))
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
		line.add_child(b)
		keys.add_child(line)
	_try = AudioStreamPlayer.new()
	add_child(_try)
	open()


func open() -> void:
	visible = true
	(find_children("*", "Control", true, false).filter(func(n): return n is Row)[0] as Row).grab_focus.call_deferred()


func _small(text: String, tall: float) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.y = tall
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.add_theme_font_override("font", Cinema.serif(4))
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0, 0.45))
	return l


## You hear what you have just set: him, or a click.
func _hear(key: String) -> void:
	if not key in ["volume", "voices", "world"] or _try.playing:
		return
	_try.stream = load("res://audio/voice/f_mara.mp3" if key == "voices" else "res://audio/tongue_click.wav")
	_try.bus = &"Voices" if key == "voices" else &"World"
	_try.volume_db = 0.0 if key == "voices" else -6.0
	_try.play()


## One setting: what it is, and a line of dots, lit as far as it is turned up.
class Row extends Control:
	signal changed(key: String)
	const DOTS := 27
	const X := 210.0             # the dots begin here...
	const W := 338.0             # ...and are this wide
	const STEPS := 20.0
	var says: String
	var key: String
	var from := 0.0
	var to := 1.0
	var flag: bool
	var _held := false
	static var _font: Font

	func _init(r: Array) -> void:
		says = r[0]
		key = r[1]
		flag = r.size() == 2
		if not flag:
			from = r[2]
			to = r[3]
		custom_minimum_size = Vector2(X + W + 80.0, 33.0)
		focus_mode = Control.FOCUS_ALL
		mouse_entered.connect(grab_focus)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _part() -> float:
		return inverse_lerp(from, to, float(Settings.now[key]))

	func _set_part(k: float) -> void:
		k = snappedf(clampf(k, 0.0, 1.0), 1.0 / STEPS)
		if not is_equal_approx(k, _part()):
			_change(lerpf(from, to, k))

	func _change(v: Variant) -> void:
		Settings.change(key, v)
		queue_redraw()
		changed.emit(key)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_held = e.pressed
			if e.pressed and flag:
				_change(not Settings.now[key])
			elif e.pressed and e.position.x > X - 16.0:
				_set_part((e.position.x - X) / W)
		elif e is InputEventMouseMotion and _held and not flag:
			_set_part((e.position.x - X) / W)
		elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
			if flag:
				_change(not Settings.now[key])
			else:
				_set_part(_part() + (1.0 if e.is_action_pressed("ui_right", true) else -1.0) / STEPS)
		elif flag and e.is_action_pressed("ui_accept"):
			_change(not Settings.now[key])
		else:
			return
		accept_event()

	func _draw() -> void:
		var ink := 1.0 if has_focus() else 0.45
		if _font == null:
			_font = Cinema.serif(1)
		var f := _font
		draw_string(f, Vector2(0, 23), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, ink))
		if flag:
			var on: bool = Settings.now[key]
			draw_string(f, Vector2(X - 4.0, 23), "on", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, ink if on else 0.16))
			draw_string(f, Vector2(X + 52.0, 23), "off", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.16 if on else ink))
			return
		var k := _part()
		for i in DOTS:
			var at := i / float(DOTS - 1)
			var lit := at <= k + 0.001 and k > 0.0
			var h := fposmod(sin(i * 12.9898 + key.hash() % 97) * 43758.5, 1.0) # no two dots alike
			var r := (2.0 + 1.1 * h) if lit else 1.3
			draw_circle(Vector2(X + at * W, 16.5 + (h - 0.5) * 2.4), r, Color(0.82, 0.9, 1.0, ink * (0.65 + 0.35 * h) if lit else 0.2))
