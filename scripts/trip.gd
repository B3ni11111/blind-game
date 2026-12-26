extends Node3D
## Letting go (story/her_song.gd). For the length of a song the room is not a room: its walls open
## like a flower, the notes are a record, petals, a tunnel you fly through, birds, an orange grove
## (shaders/trip.gdshader); what the eye has seen stays, turns and is mirrored (trails.gd); and you
## are not in your own head (`lens`). As the big knob is `turned` up, her voice comes off the old
## record and is all round you, in parts, and what plays behind her too (audio/song_voice_N.ogg,
## song_band_N.ogg: tools/gen_song.mjs). A click goes the way of the music: it is smeared, comes back
## on every beat, weaker, and is less and less `yours`.

const Dots := preload("res://shaders/trip.gdshader")
const Trails := preload("res://scripts/trails.gd")
const Scanner := preload("res://scripts/scanner.gd")
const SoundSight := preload("res://scripts/sound_sight.gd")
const Song := preload("res://scripts/song.gd")
const Letters := preload("res://scripts/letters.gd")
const COUNT := 52000
const PARTS := 5                 # of her...
const BAND := 3                  # ...and of what plays behind her
const COMES_IN := [0.08, 0.44, 0.7, 2.0, 2.0, 0.26, 0.8, 0.9] # how far it is turned up when each of them does
const KICKS := 8
const BEAT := 0.531              # s
const WEAKER := 0.58             # what a click has lost when it comes back
const VERSE := (49.5 - 17.64) / 2.0      # s
const LINES := [0.62, 5.82, 9.27, 11.92] # where in a verse her four lines begin
enum {DUST, RECORD, FLOWER, TUNNEL, RIBBONS, BIRDS, GROVE, NEEDLE}

var main: Node
var lens: Camera3D
var trails: Trails
var on := false
var level := 0.0                 # how bright the shapes are
var open := 0.0                  # how far the walls have come down
var bare := 0.0                  # 1: there is no room
var fly := 0.0                   # how far along the tune (m)
var flying := 0.0                # m/s
var turned := 1.0                # how far you have turned it up (0..1); then:
var voices := 0                  # how many of her there are
var band := BAND                 # how much of the band
var old := 1.0                   # how much of her still comes from the record itself
var smear := 0.0                 # how much of a click goes into the music...
var yours := 1.0                 # ...and how much of it is still yours
var clock := 0.0
var _mat: ShaderMaterial
var _inst: MultiMeshInstance3D
var _all: AudioStreamPlayer
var _slow: AudioStreamPlayer     # the same, five times as long and no deeper: while a letter stands there
var slow := 0.0                  # how much of that you hear (letters.gd `held`)
var _sync: AudioStreamSynchronized
var _loud := PackedFloat32Array()
var _ages := Vector2.ZERO
var _kick := PackedVector4Array()
var _kick_k := PackedFloat32Array()
var _again: Array = []           # [when, where, how strong]: your clicks, on the beats after them
var _echo: AudioEffectDelay
var _hall: AudioEffectReverb
var _way := Callable()
var _way_t := 0.0
var _way_len := 1.0
var _line := -1
var lines := 0                   # how many lines she has sung since it began


func setup(m: Node) -> void:
	main = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	mm.instance_count = COUNT
	var buf := PackedFloat32Array()
	buf.resize(COUNT * 16)
	for i in COUNT:
		var o := i * 16
		buf[o] = 1.0
		buf[o + 5] = 1.0
		buf[o + 10] = 1.0
		for k in 4:
			buf[o + 12 + k] = randf()
	mm.buffer = buf
	_mat = ShaderMaterial.new()
	_mat.shader = Dots
	_mat.set_shader_parameter("tune", main.song.tune)
	_mat.set_shader_parameter("tune_len", main.song.tune_len)
	_mat.set_shader_parameter("again", Vector2(Song.AGAIN[0], Song.AGAIN[1]))
	_inst = MultiMeshInstance3D.new()
	_inst.multimesh = mm
	_inst.material_override = _mat
	_inst.layers = 1 << (Scanner.DOT_LAYER - 1)
	_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inst.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(180, 60, 120))
	_inst.visible = false
	add_child(_inst)
	lens = Camera3D.new()
	lens.near = 0.05
	lens.far = 120.0
	lens.cull_mask = (1 << (Scanner.DOT_LAYER - 1)) | (1 << (SoundSight.LAYER - 1)) # (nothing is in the way of anything)
	add_child(lens)
	trails = Trails.new()
	var c := Compositor.new()
	c.compositor_effects = [trails]
	main.world_env.compositor = c
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = PARTS + BAND
	for i in PARTS + BAND:
		var s: AudioStreamOggVorbis = load("res://audio/song_voice_%d.ogg" % (i + 1) if i < PARTS else "res://audio/song_band_%d.ogg" % (i - PARTS + 1))
		s.loop = true
		_sync.set_sync_stream(i, s)
		_sync.set_sync_stream_volume(i, -60.0)
	_loud.resize(PARTS + BAND)
	_all = AudioStreamPlayer.new()
	_all.stream = _sync
	_all.bus = &"Music"
	_all.volume_db = LEVEL
	add_child(_all)
	_slow = AudioStreamPlayer.new()
	var long: AudioStreamOggVorbis = load("res://audio/song_slow.ogg")
	long.loop = true
	_slow.stream = long
	_slow.bus = &"Music"
	add_child(_slow)
	_kick.resize(KICKS)
	_kick_k.resize(KICKS)
	var bus := AudioServer.get_bus_index("Smear")
	_echo = AudioEffectDelay.new() # to the left on the next beat, to the right on the one after, and round again
	_echo.dry = 1.0
	_echo.tap1_delay_ms = BEAT * 1000.0
	_echo.tap1_pan = -0.85
	_echo.tap2_delay_ms = BEAT * 2000.0
	_echo.tap2_pan = 0.85
	_echo.feedback_active = true
	_echo.feedback_delay_ms = BEAT * 2000.0
	_echo.feedback_lowpass = 2600.0
	_hall = AudioEffectReverb.new()
	_hall.room_size = 0.94
	_hall.damping = 0.35
	_hall.spread = 1.0
	_hall.hipass = 0.15
	for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1): # (of the last time)
		AudioServer.remove_bus_effect(bus, i)
	AudioServer.add_bus_effect(bus, _echo)
	AudioServer.add_bus_effect(bus, _hall)
	_smears(0.0)


const LEVEL := 1.4               # dB: all of them together


func _smears(k: float) -> void:
	_echo.tap1_level_db = lerpf(-40.0, -3.5, sqrt(k))
	_echo.tap2_level_db = lerpf(-46.0, -7.0, sqrt(k))
	_echo.feedback_level_db = lerpf(-40.0, -6.5, sqrt(k))
	_hall.wet = 0.7 * k
	_hall.dry = 1.0 - 0.45 * k


## `mid`: the middle of the room, on the floor; `from`, `to`: its corners; `needle`: where it comes from.
func begin(mid: Vector3, from: Vector3, to: Vector3, needle: Vector3) -> void:
	on = true
	clock = 0.0
	lines = 0
	_line = -1
	turned = 0.0
	voices = 0
	band = BAND
	old = 1.0
	smear = 0.0
	yours = 1.0
	_again.clear()
	_loud.fill(0.0)
	open = 0.0
	bare = 0.0
	fly = 0.0
	flying = 0.0
	level = 0.0
	_kick.fill(Vector4(0, 0, 0, 99))
	_mat.set_shader_parameter("mid", mid)
	_mat.set_shader_parameter("needle", needle - mid)
	main.scanner.comes_apart(from, to)
	main.scanner.let_go(0.0, 0.0, 0.0)
	_inst.visible = true
	shape(NEEDLE, 0.0)
	trails.enabled = true
	trails.stay = 0.0
	trails.fold_k = 0.0
	trails.vivid = 0.0
	_all.play(fposmod(main.song.player.get_playback_position() - Song.AGAIN[1], VERSE * 2.0))


func end() -> void:
	on = false
	_inst.visible = false
	trails.enabled = false
	_all.stop()
	_slow.stop()
	slow = 0.0
	_way = Callable()
	open = 0.0
	bare = 0.0
	main.scanner.comes_apart(Vector3.ZERO, Vector3.ZERO)
	main.scanner.let_go(0.0, 0.0, 0.0)
	main.player.camera.make_current()
	main.song.from_the_box = 1.0
	_again.clear()


## From what they are to something else, in so many seconds.
func shape(what: int, seconds := 2.0) -> void:
	_mat.set_shader_parameter("form_a", _mat.get_shader_parameter("form_b"))
	_mat.set_shader_parameter("form_b", what)
	_ages = Vector2(_ages.y, 0.0)
	if seconds <= 0.0:
		_mat.set_shader_parameter("morph", 1.0)
		return
	_mat.set_shader_parameter("morph", 0.0)
	create_tween().tween_method(func(k: float): _mat.set_shader_parameter("morph", k), 0.0, 1.0, seconds)


## What the eye does with what it has seen (trails.gd): {"stay": .., "folds": ..}, in so many seconds.
func eye(to: Dictionary, seconds := 0.0) -> void:
	for k in to:
		if seconds <= 0.0:
			trails.set(k, to[k])
		else:
			create_tween().tween_property(trails, k, to[k], seconds).set_trans(Tween.TRANS_SINE)


## Out of your head: `way`.call(0..1) says where you are and what you look at: [from, at, roll, fov].
func see(way: Callable, seconds: float) -> void:
	_way = way
	_way_t = 0.0
	_way_len = seconds
	_look()
	if not lens.current:
		lens.make_current()


## Back in it.
func home() -> void:
	_way = Callable()
	main.player.camera.make_current()


## A ring through all of it, from there; and again on each of the next beats, weaker.
func kick(at: Vector3, strong := 1.0, times := 4) -> void:
	for i in range(KICKS - 1, 0, -1):
		_kick[i] = _kick[i - 1]
		_kick_k[i] = _kick_k[i - 1]
	_kick[0] = Vector4(at.x, at.y, at.z, 0.0)
	_kick_k[0] = strong
	for i in range(1, times):
		_again.append([clock + i * BEAT, at, strong * pow(WEAKER, i)])


## How long it is until she begins her next line, or the one after it (s).
func till(n := 1) -> float:
	var x := fposmod(main.song.player.get_playback_position() - 1.7, VERSE)
	var i := 0
	while i < LINES.size() and x >= LINES[i]:
		i += 1
	i += n - 1
	return LINES[i % LINES.size()] + VERSE * floorf(float(i) / LINES.size()) - x


func next_line(n := 1) -> void:
	var want := lines + n
	while lines < want and on:
		await get_tree().process_frame


static func path(s: float) -> Vector3: # where the tunnel runs (as in the shader), from `mid`
	return Vector3(s, 1.5 + 0.9 * sin(s * 0.23), 1.2 * sin(s * 0.17 + 1.0))


func _look() -> void:
	var w: Array = _way.call(clampf(_way_t / _way_len, 0.0, 1.0))
	var up := Vector3.UP
	var to: Vector3 = w[1] - w[0]
	if absf(to.normalized().y) > 0.995:
		up = Vector3.FORWARD
	lens.global_transform = Transform3D(Basis(), w[0]).looking_at(w[1], up)
	lens.rotate_object_local(Vector3.BACK, w[2] if w.size() > 2 else 0.0)
	lens.fov = w[3] if w.size() > 3 else 62.0


func _process(delta: float) -> void:
	if not on:
		return
	var song: Node = main.song
	var p: AudioStreamPlayer3D = song.player
	clock += delta
	_ages += Vector2.ONE * delta
	fly += flying * delta
	for i in KICKS:
		_kick[i].w += delta
	for k in _again.filter(func(a): return a[0] <= clock):
		kick(k[1], k[2], 1)
	_again = _again.filter(func(a): return a[0] > clock)
	_smears(smear)
	var at: float = p.get_playback_position()
	var n := -1
	for i in LINES.size():
		if fposmod(at - 1.7, VERSE) > LINES[i]:
			n = i
	if n != _line and n >= 0:
		lines += 1
	_line = n if n >= 0 else _line
	for i in PARTS + BAND: # one after the other they come in
		var there := 0.0
		if turned < 1.0:
			there = smoothstep(COMES_IN[i], COMES_IN[i] + 0.22, turned)
		elif i < PARTS:
			there = 1.0 if voices > i else 0.0
		else:
			there = 1.0 if voices > 0 and band > i - PARTS else 0.0
		_loud[i] = move_toward(_loud[i], there, delta * (0.5 if turned >= 1.0 else 4.0))
		_sync.set_sync_stream_volume(i, linear_to_db(maxf(_loud[i], 0.001)))
	_all.volume_db = LEVEL + 0.6 * song.UNDER * song._under + linear_to_db(maxf(1.0 - slow * slow, 0.001))
	if slow > 0.0 and not _slow.playing:
		_slow.play(fposmod(at - Song.AGAIN[1], VERSE * 2.0) / Letters.SLOW)
	elif slow <= 0.0 and _slow.playing:
		_slow.stop()
	_slow.pitch_scale = 1.0 / AudioServer.playback_speed_scale
	trails.pace = AudioServer.playback_speed_scale
	_slow.volume_db = LEVEL + linear_to_db(maxf(sqrt(slow) * (1.0 if voices > 0 else 0.0), 0.001))
	old = move_toward(old, 1.0 - smoothstep(0.3, 0.9, turned) if turned < 1.0 or voices > 0 else 1.0, delta * (0.45 if turned >= 1.0 else 4.0))
	song.from_the_box = old
	_mat.set_shader_parameter("at", at)
	_mat.set_shader_parameter("t", clock)
	_mat.set_shader_parameter("hue", song.hue)
	_mat.set_shader_parameter("age_a", _ages.x)
	_mat.set_shader_parameter("age_b", _ages.y)
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("fly", fly)
	_mat.set_shader_parameter("kick", _kick)
	_mat.set_shader_parameter("kick_k", _kick_k)
	main.scanner.let_go(open, bare, song.note_now()[1])
	if _way.is_valid():
		_way_t += delta
		_look()
