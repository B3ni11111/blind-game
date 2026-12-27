extends MultiMeshInstance3D
## What things taste of (shaders/taste.gdshader). You see it where you have it: it comes out of your
## mouth, below the middle of the picture, and grows from there.
##   the shape of it      is what kind of taste it is (see the shader)
##   the colour of it     is the colour the thing smells in
##   how far it comes     is how good it is. Dull food never leaves your mouth. The best thing you
##                        ever ate is the whole picture
## Every bite, and every time you chew, is a wave of its own. When you swallow, it goes down again.
## As long as your mouth is full of it, everything else is further away.

const Look := preload("res://shaders/taste.gdshader")
const SoundSight := preload("res://scripts/sound_sight.gd")
const WAVES := 8
const DOTS := 1300               # in a wave
const MIST := 14
const ASIDE := -5.0              # dB: how far everything else steps back
const SWEET := 0
const SOUR := 1
const SALT := 2
const BITTER := 3
const SMOKE := 4
const WARM := 5

## [what kind, its colour, what else is in it, from, to (0: the first bite, 1: before you swallow), how far it comes]
const OF := {
	"orange": [[SOUR, Color(1.0, 0.84, 0.16), Color(1.0, 0.95, 0.6), 0.0, 0.3, 0.66], [SWEET, Color(1.0, 0.42, 0.03), Color(1.0, 0.72, 0.2), 0.2, 1.0, 0.62]],
	"dinner": [[SALT, Color(0.62, 0.6, 0.56), Color(0.8, 0.78, 0.72), 0.0, 0.5, 0.13], [WARM, Color(0.46, 0.4, 0.31), Color(0.58, 0.5, 0.38), 0.2, 1.0, 0.17]],
	"cake": [[WARM, Color(1.0, 0.46, 0.07), Color(1.0, 0.78, 0.36), 0.0, 1.0, 0.8], [SOUR, Color(1.0, 0.8, 0.14), Color(1.0, 0.93, 0.6), 0.2, 0.6, 0.95], [SWEET, Color(1.0, 0.4, 0.03), Color(1.0, 0.7, 0.2), 0.6, 1.0, 1.0]],
	"apple": [[SMOKE, Color(0.6, 0.5, 0.78), Color(1.0, 0.5, 0.25), 0.0, 0.5, 0.75], [SWEET, Color(1.0, 0.14, 0.09), Color(1.0, 0.6, 0.16), 0.2, 1.0, 0.82], [SALT, Color(1.0, 0.8, 0.45), Color(1.0, 0.95, 0.8), 0.25, 0.75, 0.5]],
}

var main: Node3D
var much := 0.0                  # how much of it there is (0..1)
var _now := 0.0
var _waves: Array = []           # Vector4, as the shader has them
var _ink := PackedVector3Array()
var _ink2 := PackedVector3Array()
var _i := 0
var _down := -99.0
var _due: Array = []             # [when, what to do]
var _sway := Vector2.ZERO
var _was := Vector2.ZERO
var _mat: ShaderMaterial
var _mouth: AudioStreamPlayer
var _aside: Array = []           # what makes the others softer


func setup(m: Node3D) -> void:
	main = m
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = WAVES * (DOTS + MIST)
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		var w := i / (DOTS + MIST)
		multimesh.set_instance_custom_data(i, Color(randf(), randf(), randf(), w + (0.5 if i % (DOTS + MIST) < MIST else 0.0)))
	_mat = ShaderMaterial.new()
	_mat.shader = Look
	_mat.render_priority = 12
	material_override = _mat
	layers = 1 << (SoundSight.LAYER - 1)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))
	visible = false
	for w in WAVES:
		_waves.append(Vector4(-99, 0, 0, 0))
		_ink.append(Vector3.ONE)
		_ink2.append(Vector3.ONE)
	_mouth = AudioStreamPlayer.new()
	_mouth.bus = &"Close"
	add_child(_mouth)
	for b in ["World", "Music"]:
		var n := AudioServer.get_bus_index(b)
		if n >= 0:
			var softer := AudioEffectAmplify.new()
			AudioServer.add_bus_effect(n, softer)
			_aside.append(softer)


## One bite: in it goes, so many times round, and down. Returns how long that takes (s).
func eat(what: String, chews := 6, beat := 0.6, strong := 1.0) -> float:
	_hear("slurp", -15.0)
	if _down > 0.0: # (what you have swallowed does not come back)
		for w in WAVES:
			_waves[w].w = 0.0
	_down = -99.0
	var t := 0.3
	for i in chews:
		var k := float(i) / maxf(chews - 1, 1)
		_due.append([_now + t, func(): chew(what, k, strong)])
		t += beat * randf_range(0.92, 1.12)
	_due.append([_now + t + 0.25, swallow])
	return t + 1.0


## Once round with it. `k`: how far you have got with this bite (0..1).
func chew(what: String, k: float, strong := 1.0) -> void:
	_hear("chew", -11.0)
	for n in OF[what]:
		if k >= n[3] and k <= n[4]:
			var at: float = (k - n[3]) / maxf(n[4] - n[3], 0.01)
			var full := 0.55 + 0.45 * sin(PI * clampf(0.15 + 0.7 * at, 0.0, 1.0))
			_wave(n[0], n[1], n[2], n[5] * (0.7 + 0.3 * full) * lerpf(0.6, 1.0, strong), full * strong)


func swallow() -> void:
	_hear("gulp", -9.0)
	_down = _now + 0.12


## Your mouth is empty, at once (the scene is over).
func stop() -> void:
	_due.clear()
	_mouth.stop()
	for w in WAVES:
		_waves[w].w = 0.0
	much = 0.0
	visible = false
	for a in _aside:
		a.volume_db = 0.0


func _wave(kind: int, color: Color, other: Color, reach: float, strong: float) -> void:
	_waves[_i] = Vector4(_now, reach, kind, strong)
	_ink[_i] = Vector3(color.r, color.g, color.b)
	_ink2[_i] = Vector3(other.r, other.g, other.b)
	_i = (_i + 1) % WAVES
	visible = true


func _hear(kind: String, db: float) -> void: # (your own mouth: from inside)
	_mouth.stream = main.law._take(kind)
	_mouth.volume_db = db
	_mouth.pitch_scale = randf_range(0.94, 1.06)
	_mouth.play()


func _process(delta: float) -> void:
	_now += delta
	while not _due.is_empty() and _now >= _due[0][0]:
		_due.pop_front()[1].call()
	var full := 0.0
	for w in _waves:
		var t: float = _now - w.x
		if t < 4.6:
			full = maxf(full, w.w * minf(w.y, 1.0) * (1.0 - smoothstep(1.0, 3.2, t)))
	if _now > _down and _down > 0.0:
		full *= 1.0 - smoothstep(0.0, 0.8, _now - _down)
	much = lerpf(much, full, 1.0 - exp(-delta * 5.0))
	for a in _aside:
		a.volume_db = ASIDE * much
	if visible and much < 0.002 and _due.is_empty():
		visible = false
	if not visible:
		return
	var look: Vector3 = main.player.camera.global_rotation
	var to := Vector2(look.y, look.x)
	var turned := Vector2(wrapf(to.x - _was.x, -PI, PI), to.y - _was.y)
	_was = to
	_sway = (_sway + turned * Vector2(0.5, -0.5)).limit_length(0.25) * exp(-delta * 5.0)
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("wave", _waves)
	_mat.set_shader_parameter("ink", _ink)
	_mat.set_shader_parameter("ink2", _ink2)
	_mat.set_shader_parameter("down", _down if _down > 0.0 else 1.0e6)
	_mat.set_shader_parameter("sway", _sway)
	_mat.set_shader_parameter("lip", -0.86 if main.cinema.shut else -1.02)
