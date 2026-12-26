extends Node3D
## A moment that goes slowly (story/stage.gd `_letter`). Nothing stops: everybody goes on with what
## they are doing, five times as long, and whatever sounds gets deep and long with them. Only a heart
## beats as before, and there is a letter, made of what was glowing round you a moment ago. You press
## it, and it bursts: its sparks fly to where something is about to be, and time runs on. The letters
## are never just any letters: you write a word (M-O-M, N-O), and what you write happens.
##
## Under it, small, stands the same letter as Mara's fingers know it: in braille.

signal over(pressed: bool)

const Look := preload("res://shaders/letter.gdshader")
const Cinema := preload("res://scripts/cinema.gd")
const SoundSight := preload("res://scripts/sound_sight.gd")
const SLOW := 0.2                # how fast time goes while it stands (tools/gen_song.mjs knows it, too)
const INTO := 0.5                # how long it takes to get that slow, and to run again (s)
const OUT := 0.32
const COMES := 0.5               # how long it takes to stand there (s)
const HINT := 2.4                # when it says in words what to do
const PATIENCE := 15.0           # it does not wait for ever: then it goes by itself, and is weaker
const SPARKS := 2.6              # how long they fly
const AWAY := 1.15               # how far in front of your eyes it stands (m)
const INSIDE := 2600             # dots in a letter
const EDGE := 0.0085             # and how close they are along its edge (it is 1 high)
const BRAILLE := {"A": [1], "B": [1, 2], "C": [1, 4], "D": [1, 4, 5], "E": [1, 5], "F": [1, 2, 4], "G": [1, 2, 4, 5], "H": [1, 2, 5],
	"I": [2, 4], "J": [2, 4, 5], "K": [1, 3], "L": [1, 2, 3], "M": [1, 3, 4], "N": [1, 3, 4, 5], "O": [1, 3, 5], "P": [1, 2, 3, 4],
	"Q": [1, 2, 3, 4, 5], "R": [1, 2, 3, 5], "S": [2, 3, 4], "T": [2, 3, 4, 5], "U": [1, 3, 6], "V": [1, 2, 3, 6], "W": [2, 4, 5, 6],
	"X": [1, 3, 4, 6], "Y": [1, 3, 4, 5, 6], "Z": [1, 3, 5, 6]}
const DULL := ["World", "Voices", "Music"]

static var _shapes := {}         # letter -> its dots
static var _bodies := {}         # letter -> its body: inside it the picture is dark
static var _filters := {}        # bus -> [its number, the place of its first effect, the low-pass, the volume]

var standing := ""               # the letter that is there now ("": none)
var other := false               # ...and the last one was answered with that other key (`or`)
var clear := []                  # which of the buses do not go dull with the rest
var _t := 0.0                    # how long it has been there (s, by your own watch)
var _clock := 0.0
var _base := 1.0                 # how fast time went before
var _how := {}
var _ones: Array = []            # three of them: one stands, the others may still be flying
var _i := 0
var _size := 0.0                 # it springs up...
var _size_v := 0.0
var _tilt := 0.0                 # ...and swings
var _tilt_v := 0.0
var _wrong := 0.0
var _beat_t := 0.0
var _beat := 0.0
var _hold := 0.0                 # how slow everything has got (0..1)
var _hint: Label
var _dim: MeshInstance3D
var _heart: AudioStreamPlayer
var _sound: AudioStreamPlayer


class One:
	var show: MultiMeshInstance3D
	var mat: ShaderMaterial
	var body: MeshInstance3D
	var dark: ShaderMaterial
	var gone := -1.0
	var goal := Callable()


func _ready() -> void:
	for i in 3:
		var o := One.new()
		o.mat = ShaderMaterial.new()
		o.mat.shader = Look
		o.mat.render_priority = 20
		o.show = MultiMeshInstance3D.new()
		o.show.material_override = o.mat
		o.show.layers = 1 << (SoundSight.LAYER - 1)
		o.show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.show.custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))
		o.show.visible = false
		add_child(o.show)
		o.dark = ShaderMaterial.new()
		o.dark.shader = Shader.new()
		o.dark.shader.code = "shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform mat4 stands;
uniform float k = 0.0;
void vertex() { POSITION = PROJECTION_MATRIX * VIEW_MATRIX * stands * vec4(VERTEX, 1.0); }
void fragment() { ALBEDO = vec3(1.0 - 0.86 * k); }"
		o.dark.render_priority = 19
		o.body = MeshInstance3D.new()
		o.body.material_override = o.dark
		o.body.layers = o.show.layers
		o.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.body.custom_aabb = o.show.custom_aabb
		o.body.visible = false
		add_child(o.body)
		_ones.append(o)
	_dim = MeshInstance3D.new() # everything else steps back
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_dim.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform float k = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy, 0.5, 1.0); }
void fragment() { ALBEDO = vec3(1.0 - k * mix(0.62, 0.2, smoothstep(0.1, 0.75, length((UV - 0.5) * vec2(1.8, 1.4))))); }"
	m.render_priority = 19
	_dim.material_override = m
	_dim.layers = 1 << (SoundSight.LAYER - 1)
	_dim.custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))
	_dim.visible = false
	add_child(_dim)
	var on_top := CanvasLayer.new()
	on_top.layer = 6
	add_child(on_top)
	_hint = Label.new()
	_hint.add_theme_font_override("font", Cinema.serif(4))
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -52
	_hint.offset_bottom = -20
	_hint.modulate.a = 0.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on_top.add_child(_hint)
	_heart = AudioStreamPlayer.new()
	_heart.stream = load("res://audio/heartbeat.wav")
	_heart.bus = &"Close"
	add_child(_heart)
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"Close"
	add_child(_sound)
	if _filters.is_empty():
		for b in DULL:
			var n := AudioServer.get_bus_index(b)
			if n < 0:
				continue
			var low := AudioEffectLowPassFilter.new()
			low.cutoff_hz = 20500.0
			var quiet := AudioEffectAmplify.new()
			var first := AudioServer.get_bus_effect_count(n)
			AudioServer.add_bus_effect(n, low)
			AudioServer.add_bus_effect(n, quiet)
			_filters[b] = [n, first, low, quiet]
	_deep(0.0)


## Its dots are worked out before they are needed (in the black at the beginning of a chapter).
static func prepare(word: String) -> void:
	for c in word:
		_shape(c)


## Everything goes slowly, until you press it. `how`:
##   goal     where the sparks go: a place, or a Callable that says it. wide: how wide that is (x sideways, y up)
##   colours  three of them, or none: all colours. hue: where they begin
##   beats    its heart (a minute). big: how high it is (of the picture). at: where it stands (0, 0: the middle)
##   dim      how far everything else steps back (1: as far as it does)
##   or       another key that is an answer, too, and or_says: what that one does
##   patience how long it stands there before it goes by itself (s)
##   goes     (stage.gd) what goes on meanwhile: [how often (s), a Callable(which time)]
func hold(letter: String, how := {}) -> bool:
	if standing != "":
		_burst(false)
	standing = letter
	other = false
	_how = how
	_t = 0.0
	_size = 0.0
	_size_v = 0.0
	_tilt = randf_range(0.25, 0.4) * (1.0 if randf() < 0.5 else -1.0)
	_tilt_v = 0.0
	_wrong = 0.0
	_beat_t = 0.55
	_base = Engine.time_scale / lerpf(1.0, SLOW, held())
	_i = (_i + 1) % _ones.size()
	var o: One = _ones[_i]
	o.gone = -1.0
	var to = how.get("goal")
	o.goal = to if to is Callable else (func(): return to)
	o.show.multimesh = _shape(letter)
	o.body.mesh = _bodies[letter]
	o.mat.set_shader_parameter("gone", -1.0)
	o.mat.set_shader_parameter("level", 1.0)
	o.mat.set_shader_parameter("hue", float(how.get("hue", randf())))
	var three: Array = how.get("colours", [])
	o.mat.set_shader_parameter("rainbow", 1.0 if three.is_empty() else 0.0)
	for k in three.size():
		var c: Color = three[k]
		o.mat.set_shader_parameter(["ink_a", "ink_b", "ink_c"][k], Vector3(c.r, c.g, c.b))
	o.mat.set_shader_parameter("wide", how.get("wide", Vector2(0.4, 0.4)))
	o.show.visible = true
	o.body.visible = true
	_play(_sound, "letter_in", -9.0)
	return await over


## It goes, and time with it: the scene is over, or you were caught.
func drop() -> void:
	standing = ""
	for o: One in _ones:
		o.show.visible = false
		o.body.visible = false
		o.gone = -1.0
	if _hold > 0.0:
		Engine.time_scale = _base
	_hold = 0.0
	_hint.modulate.a = 0.0
	_deep(0.0)


## How slow everything is now (0: as always .. 1: SLOW).
func held() -> float:
	return smoothstep(0.0, 1.0, _hold)


func _burst(pressed: bool) -> void:
	var o: One = _ones[_i]
	o.gone = 0.0
	o.mat.set_shader_parameter("level", 1.0 if pressed else 0.4)
	standing = ""
	_heart.stop()
	_play(_sound, "letter_out", 1.0 if pressed else -12.0)
	over.emit(pressed)


func _play(p: AudioStreamPlayer, what: String, db: float) -> void:
	p.stream = load("res://audio/%s.wav" % what)
	p.volume_db = db
	p.play()


func _input(event: InputEvent) -> void:
	if standing == "" or not event is InputEventKey or not event.pressed or event.echo or _t < 0.12:
		return
	var want := OS.find_keycode_from_string(standing)
	if event.keycode == want or event.physical_keycode == want:
		get_viewport().set_input_as_handled()
		_burst(true)
	elif _how.has("or") and (event.keycode == _how["or"] or event.physical_keycode == _how["or"]):
		get_viewport().set_input_as_handled()
		other = true
		_burst(false)
	elif event.physical_keycode >= KEY_A and event.physical_keycode <= KEY_Z:
		get_viewport().set_input_as_handled()
		_wrong = 1.0


func _process(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.0001), 0.1) * _base
	if standing == "" and _hold <= 0.0 and not _ones.any(func(o): return o.gone >= 0.0):
		return
	_clock += real
	if standing != "":
		_t += real
		_stand(real)
	_hold = move_toward(_hold, 1.0 if standing != "" else 0.0, real / (INTO if standing != "" else OUT))
	var e := held()
	Engine.time_scale = _base * lerpf(1.0, SLOW, e)
	_deep(e)
	_dim.visible = e > 0.01
	(_dim.material_override as ShaderMaterial).set_shader_parameter("k", e * float(_how.get("dim", 1.0)))
	var says := standing != "" and _t > HINT
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if says else 0.0, real * 2.5)
	for o: One in _ones:
		if not o.show.visible:
			continue
		o.mat.set_shader_parameter("t", _clock)
		var to = o.goal.call() if o.goal.is_valid() else null
		o.mat.set_shader_parameter("goal", Vector4(to.x, to.y, to.z, 1.0) if to is Vector3 else Vector4.ZERO)
		if o.gone >= 0.0:
			o.gone += real
			o.mat.set_shader_parameter("gone", o.gone)
			o.dark.set_shader_parameter("k", 1.0 - smoothstep(0.0, 0.22, o.gone))
			o.body.visible = o.gone < 0.22
			if o.gone > SPARKS:
				o.gone = -1.0
				o.show.visible = false


func _stand(real: float) -> void:
	var o: One = _ones[_i]
	if _t > float(_how.get("patience", PATIENCE)):
		_burst(false)
		return
	_hint.text = "PRESS     " + standing + ("               " + str(_how["or_says"]) if _how.has("or_says") else "")
	# it jumps up, a little too far, and settles
	var left := real
	while left > 0.0:
		var dt := minf(left, 0.008)
		left -= dt
		_size_v += (((1.0 if _t > 0.16 else 0.0) - _size) * 190.0 - _size_v * 13.0) * dt
		_size += _size_v * dt
		_tilt_v += (-_tilt * 120.0 - _tilt_v * 7.0) * dt
		_tilt += _tilt_v * dt
	_wrong = move_toward(_wrong, 0.0, real * 3.2)
	_beat = maxf(0.0, _beat - real * (3.0 + 5.0 * _beat))
	_beat_t -= real
	if _beat_t <= 0.0:
		_beat_t += 60.0 / float(_how.get("beats", 56.0))
		_beat = 1.0
		_play(_heart, "heartbeat", -7.0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var high := 2.0 * AWAY * tan(deg_to_rad(cam.fov) * 0.5) # (how much of the world the picture is high, there)
		var at: Vector2 = _how.get("at", Vector2(0.0, 0.03))
		var b := cam.global_basis.orthonormalized() * Basis(Vector3.BACK, _tilt) * Basis(Vector3.UP, 0.12 * sin(_clock * 0.9))
		var stands := Transform3D(b.scaled(Vector3.ONE * maxf(_size, 0.001) * high * float(_how.get("big", 0.46))), cam.global_transform * Vector3(at.x * high, at.y * high, -AWAY))
		o.mat.set_shader_parameter("stands", stands)
		o.dark.set_shader_parameter("stands", stands)
	o.mat.set_shader_parameter("come", clampf(_t / COMES, 0.0, 1.0))
	o.dark.set_shader_parameter("k", smoothstep(0.3, 0.8, _t / COMES))
	o.mat.set_shader_parameter("beat", _beat)
	o.mat.set_shader_parameter("wrong", _wrong)


## Every sound goes as slowly as what makes it, so it gets as deep as it is long. (The heart and the
## letter itself do not: they are by your own watch.)
func _deep(k: float) -> void:
	AudioServer.playback_speed_scale = lerpf(1.0, SLOW, k)
	for p in [_heart, _sound]:
		p.pitch_scale = 1.0 / AudioServer.playback_speed_scale
	for b in _filters:
		var f: Array = _filters[b]
		var d := 0.0 if b in clear else k
		for i in 2:
			if AudioServer.is_bus_effect_enabled(f[0], f[1] + i) != (d > 0.001):
				AudioServer.set_bus_effect_enabled(f[0], f[1] + i, d > 0.001)
		f[2].cutoff_hz = 20500.0 * pow(1500.0 / 20500.0, d)
		f[3].volume_db = -3.0 * d


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and _hold > 0.0: # (the pause screen has its own time)
		Engine.time_scale = _base
		_deep(0.0)
	elif what == NOTIFICATION_EXIT_TREE and is_node_ready():
		drop()


# --- Its dots -----------------------------------------------------------------

## A letter as dots, 1 high, round (0, 0): many along its edge, fewer inside, and the six of braille under it.
static func _shape(letter: String) -> MultiMesh:
	if _shapes.has(letter):
		return _shapes[letter]
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	font.font_weight = 700
	var text := TextMesh.new()
	text.font = font
	text.font_size = 96
	text.pixel_size = 0.01
	text.depth = 0.0
	text.curve_step = 1.0
	text.text = letter
	var a := text.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var mid := box.get_center()
	var k := 1.0 / box.size.y
	var pts := PackedVector2Array()
	for p in v:
		pts.append(Vector2(p.x - mid.x, p.y - mid.y) * k)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(Array(pts).map(func(p): return Vector3(p.x, p.y, 0.0)))
	var body := ArrayMesh.new()
	var bare := []
	bare.resize(Mesh.ARRAY_MAX)
	bare[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	bare[Mesh.ARRAY_INDEX] = tri
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bare)
	_bodies[letter] = body
	var out := PackedFloat32Array()
	# along the edge: the sides that belong to one triangle only
	var sides := {}
	var area := PackedFloat32Array()
	var sum := 0.0
	for i in range(0, tri.size(), 3):
		sum += absf((pts[tri[i + 1]] - pts[tri[i]]).cross(pts[tri[i + 2]] - pts[tri[i]]))
		area.append(sum)
		for s in 3:
			var p := (pts[tri[i + s]] * 2000.0).round()
			var q := (pts[tri[i + (s + 1) % 3]] * 2000.0).round()
			var key := [p, q] if p < q else [q, p]
			sides[key] = int(sides.get(key, 0)) + 1
	var rest := 0.0
	for key in sides:
		if sides[key] != 1:
			continue
		var p: Vector2 = key[0] / 2000.0
		var q: Vector2 = key[1] / 2000.0
		var far := p.distance_to(q)
		while rest < far:
			_dot(out, p.lerp(q, rest / far), 1.0)
			rest += EDGE * randf_range(0.8, 1.2)
		rest -= far
	# inside: nowhere two of them in the same place
	var taken := {}
	for tries in INSIDE * 4:
		if taken.size() >= INSIDE:
			break
		var t := area.bsearch(randf() * sum) * 3
		var x := randf()
		var y := randf()
		if x + y > 1.0:
			x = 1.0 - x
			y = 1.0 - y
		var p := pts[tri[t]] + (pts[tri[t + 1]] - pts[tri[t]]) * x + (pts[tri[t + 2]] - pts[tri[t]]) * y
		var cell := Vector2i((p / 0.0105).floor())
		if not taken.has(cell):
			taken[cell] = true
			_dot(out, p, 0.0)
	# and under it, the same for the fingers
	for i in 6:
		var at := Vector2(-0.032 if i < 3 else 0.032, -0.66 - 0.062 * (i % 3))
		var raised: bool = (i + 1) in BRAILLE.get(letter, [])
		for n in 46 if raised else 12:
			_dot(out, at + Vector2.from_angle(randf() * TAU) * (0.019 * sqrt(randf()) if raised else 0.017), 2.0 if raised else 3.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = out.size() / 16
	mm.buffer = out
	_shapes[letter] = mm
	return mm


static func _dot(out: PackedFloat32Array, p: Vector2, kind: float) -> void:
	out.append_array([1.0, 0.0, 0.0, p.x, 0.0, 1.0, 0.0, p.y, 0.0, 0.0, 1.0, 0.0, randf(), randf(), randf(), kind])
