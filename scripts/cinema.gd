extends CanvasLayer
## Everything the story puts on the screen that is not the world: the black bars, subtitles,
## chapter cards, one-line prompts, the fade to black, and a little film grain over it all.
## There is no permanent interface: a prompt comes when you need it and goes when you did it.

const Settings := preload("res://scripts/settings.gd")
const GRAIN := "shader_type canvas_item;
uniform float amount = 0.05;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	float g = h(floor(FRAGCOORD.xy / 1.5) + fract(TIME * 7.0) * 311.0);
	float r = length((UV - 0.5) * vec2(1.0, 0.8)) * 2.0;
	float v = smoothstep(0.75, 1.5, r) * 0.75;
	float a = g * amount * (1.0 - v);
	COLOR = vec4(vec3(0.55, 0.6, 0.7) * a / max(a + v, 1e-4), a + v);
}"

const WHO := { # a name over a line only when it is someone new to the ear; the narrator has none
	"danny": Color(0.62, 0.8, 1.0), "ruth": Color(1.0, 0.9, 0.55), "mara": Color(1.0, 1.0, 1.0), "father": Color(1.0, 0.66, 0.6),
	"narrator": Color(0.9, 0.92, 0.96), "kid": Color(0.85, 0.85, 0.78)}

var _bars: Array[ColorRect] = []
var _black: ColorRect
var _sub: Label
var _prompt: Label
var _status: Label
var _status_text := ""
var _status_tw: Tween
var _title: Label
var _small: Label
var _sub_tw: Tween
var _prompt_tw: Tween
var _prompt_text := ""
var goal := ""                  # what you are out to do (story/stage.gd `_goal`). The pause screen says it, too


static func serif(spacing := 1, italic := false) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	f.font_italic = italic
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var v := FontVariation.new()
	v.base_font = f
	v.spacing_glyph = spacing
	return v


## A place for menu buttons, and a button: words that light up when you are on them.
static func menu_box(parent: Node) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 6)
	b.position = Vector2(100, 290)
	parent.add_child(b)
	return b


static func menu_button(text: String, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, 46)
	b.add_theme_font_override("font", serif(2))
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


func _ready() -> void:
	layer = 5
	var grain := ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = GRAIN
	grain.material = m
	_full(grain)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_full(_black)
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		add_child(b)
		_bars.append(b)
	_sub = _label(27, serif(1), Control.PRESET_BOTTOM_WIDE, -220, -92) # clear of the black bar
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_prompt = _label(17, serif(4), Control.PRESET_BOTTOM_WIDE, -52, -20)
	_status = _label(15, serif(4), Control.PRESET_TOP_WIDE, 22, 54)
	_small = _label(17, serif(9), Control.PRESET_HCENTER_WIDE, -84, -50)
	_title = _label(58, serif(12), Control.PRESET_HCENTER_WIDE, -44, 60)


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)


func _label(size: int, font: Font, preset: int, top: float, bottom: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("shadow_outline_size", 14)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_preset(preset)
	l.offset_left = 190
	l.offset_right = -190
	l.offset_top = top
	l.offset_bottom = bottom
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


var shut := false            # the bars are on: this is a moment to watch

func bars(on: bool, seconds := 1.2) -> void:
	shut = on
	var h := 74.0 if on else 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bars[0], "offset_bottom", h, seconds)
	tw.tween_property(_bars[1], "offset_top", -h, seconds)


func bar_height() -> float: # (how much of the picture is behind each of them)
	return _bars[0].offset_bottom


func black(to: float, seconds := 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(_black, "color:a", to, maxf(seconds, 0.001))
	await tw.finished


func subtitle(text: String, who := "narrator", seconds := 3.0) -> void:
	_sub.text = text
	_sub.add_theme_font_size_override("font_size", roundi(27 * float(Settings.now.text)))
	_sub.add_theme_font_override("font", serif(1, who == "narrator"))
	_sub.add_theme_color_override("font_color", WHO.get(who, Color.WHITE))
	if _sub_tw:
		_sub_tw.kill()
	_sub_tw = create_tween()
	_sub_tw.tween_property(_sub, "modulate:a", 1.0, 0.25)
	_sub_tw.tween_interval(maxf(seconds - 0.35, 0.3))
	_sub_tw.tween_property(_sub, "modulate:a", 0.0, 0.5)


func hush_subtitle() -> void:
	if _sub_tw:
		_sub_tw.kill()
	_sub.modulate.a = 0.0


func prompt(text: String) -> void:
	if text == _prompt_text:
		return
	_prompt_text = text
	if _prompt_tw:
		_prompt_tw.kill()
	_prompt.add_theme_font_size_override("font_size", roundi(17 * lerpf(1.0, Settings.now.text, 0.6)))
	_prompt_tw = create_tween()
	_prompt_tw.tween_property(_prompt, "modulate:a", 0.0, 0.25)
	if text != "":
		_prompt_tw.tween_callback(func(): _prompt.text = text)
		_prompt_tw.tween_property(_prompt, "modulate:a", 0.9, 0.8) # (it has to be read over whatever is in your hands)


## How things stand with him, at the top, while it matters (story/night.gd). Nothing: it goes.
func status(text: String, warn := false) -> void:
	if text == _status_text:
		return
	_status_text = text
	if _status_tw:
		_status_tw.kill()
	_status_tw = create_tween()
	_status_tw.tween_property(_status, "modulate:a", 0.0, 0.15)
	if text == "":
		return
	_status_tw.tween_callback(func():
		_status.text = text
		_status.add_theme_font_size_override("font_size", roundi(15 * lerpf(1.0, Settings.now.text, 0.6)))
		_status.add_theme_color_override("font_color", Color(1.0, 0.56, 0.44) if warn else Color(0.66, 0.72, 0.84)))
	_status_tw.tween_property(_status, "modulate:a", 1.0 if warn else 0.75, 0.3)


## A card on black: a small line over a big one.
func card(small: String, title: String, seconds := 3.4, size := 58) -> void:
	_small.text = small
	_title.text = title
	_title.add_theme_font_size_override("font_size", size)
	var tw := create_tween()
	tw.tween_property(_small, "modulate:a", 0.6, 0.7)
	tw.parallel().tween_property(_title, "modulate:a", 1.0, 1.2)
	tw.tween_interval(seconds * (0.8 if seconds < 5.0 else 1.0)) # (the last card is for reading)
	tw.tween_property(_small, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(_title, "modulate:a", 0.0, 0.7)
	await tw.finished
