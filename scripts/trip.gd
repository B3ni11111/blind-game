extends Node3D
## Letting go (story/her_song.gd). For the length of a song the room is not a room: its walls open
## like a flower, the notes are a record, petals, a tunnel you fly through, birds, an orange grove
## (shaders/trip.gdshader); what the eye has seen stays, turns and is mirrored (trails.gd); and you
## are not in your own head (`lens`). Her voice comes off the old record and is all round you, in
## parts, one more with every click (audio/song_voice_N.ogg: tools/gen_song.mjs).

const Dots := preload("res://shaders/trip.gdshader")
const Trails := preload("res://scripts/trails.gd")
const Scanner := preload("res://scripts/scanner.gd")
const SoundSight := preload("res://scripts/sound_sight.gd")
const Song := preload("res://scripts/song.gd")
const COUNT := 52000
const PARTS := 5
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
var voices := 0                  # how many of her there are
var old := 1.0                   # how much of her still comes from the record itself
var clock := 0.0
var _mat: ShaderMaterial
var _inst: MultiMeshInstance3D
var _all: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var _loud := PackedFloat32Array()
var _ages := Vector2.ZERO
var _kick := PackedVector4Array()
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
	_sync.stream_count = PARTS
	for i in PARTS:
		var s: AudioStreamOggVorbis = load("res://audio/song_voice_%d.ogg" % (i + 1))
		s.loop = true
		_sync.set_sync_stream(i, s)
		_sync.set_sync_stream_volume(i, -60.0)
	_loud.resize(PARTS)
	_all = AudioStreamPlayer.new()
	_all.stream = _sync
	_all.bus = &"Music"
	_all.volume_db = 1.0
	add_child(_all)
	_kick.resize(4)


## `mid`: the middle of the room, on the floor; `from`, `to`: its corners; `needle`: where it comes from.
func begin(mid: Vector3, from: Vector3, to: Vector3, needle: Vector3) -> void:
	on = true
	clock = 0.0
	lines = 0
	_line = -1
	voices = 0
	old = 1.0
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
	_way = Callable()
	open = 0.0
	bare = 0.0
	main.scanner.comes_apart(Vector3.ZERO, Vector3.ZERO)
	main.scanner.let_go(0.0, 0.0, 0.0)
	main.player.camera.make_current()
	main.song.player.volume_db = main.song.LOUD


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


## A click: a ring through all of it, and one more of her.
func kick(at: Vector3) -> void:
	for i in [3, 2, 1]:
		_kick[i] = _kick[i - 1]
	_kick[0] = Vector4(at.x, at.y, at.z, 0.0)
	voices = mini(voices + 1, PARTS)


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
	delta *= p.pitch_scale
	clock += delta
	_ages += Vector2.ONE * delta
	fly += flying * delta
	for i in 4:
		_kick[i].w += delta
	var at: float = p.get_playback_position()
	var n := -1
	for i in LINES.size():
		if fposmod(at - 1.7, VERSE) > LINES[i]:
			n = i
	if n != _line and n >= 0:
		lines += 1
	_line = n if n >= 0 else _line
	for i in PARTS: # one after the other they come in
		_loud[i] = move_toward(_loud[i], 1.0 if voices > i else 0.0, delta * 0.5)
		_sync.set_sync_stream_volume(i, linear_to_db(maxf(_loud[i], 0.001)))
	_all.pitch_scale = p.pitch_scale
	old = move_toward(old, 0.0 if voices > 0 else 1.0, delta * 0.45)
	p.volume_db = song.LOUD + linear_to_db(maxf(old, 0.001))
	_mat.set_shader_parameter("at", at)
	_mat.set_shader_parameter("t", clock)
	_mat.set_shader_parameter("hue", song.hue)
	_mat.set_shader_parameter("age_a", _ages.x)
	_mat.set_shader_parameter("age_b", _ages.y)
	_mat.set_shader_parameter("level", level)
	_mat.set_shader_parameter("fly", fly)
	_mat.set_shader_parameter("kick", _kick)
	main.scanner.let_go(open, bare, song.note_now()[1])
	if _way.is_valid():
		_way_t += delta
		_look()
