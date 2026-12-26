extends Node3D
## Their mother's record, and what music is to someone who sees sounds: colour. Every note has its
## own (low ones deep, high ones warm), it leaves the needle with the note and travels through the
## room over everything it meets (shaders/song.gdshaderinc: walls, things, people) and through the
## air (shaders/song_cloud.gdshader). It is the only time the whole house has colour.
##
## `play()` puts the needle down, `tear_off()` lifts it: the colour is sucked back and it is black.
## The notes come from audio/song.json (node tools/gen_song.mjs, after replacing audio/song.*): hers,
## and while she draws breath those of the box that plays behind her.
## `hue`: the colour of the record you chose turns the whole song.

const PAST := 256                # how many moments back it remembers...
const RATE := 10.0               # ...at this many a second
const SPREAD := 0.5             # m/s: how fast the paint spreads, at first
const Shader_ := preload("res://shaders/song_cloud.gdshader")
const GRAINS := 2000
const WISPS := 38
const AGAIN := [49.5, 17.64]     # the last verse is over: on from the second one (s)
const LOUD := 2.0                # dB
const UNIT := 2.6                # m: how far it carries
const UNDER := -8.0              # dB: how much room it makes for a voice

var player: AudioStreamPlayer3D
var hue := 0.62
var on := false
var loud := LOUD                 # how far it is turned up (dB)...
var from_the_box := 1.0          # ...and how much of it still comes out of the record player (trip.gd)
var under := false               # somebody is talking
var _under := 0.0
var many := 0.15                 # how many colours at once (0..1): the more they remember, the more there are
var shadow: Node3D               # whoever puts the colour out where they walk...
var shadow_r := 0.0              # ...and how far round them
var _mats: Array[ShaderMaterial] = []
var _place := {}                 # the rooms it gets to
var _past := PackedFloat32Array()
var _tex: ImageTexture
var _i := 0                      # the newest moment in _past
var _clock := 0.0
var _far := 0.0
var _k := 0.0
var _torn := false
var _notes: Array = []           # hers: [which, how loud]
var _seen := PackedVector2Array() # what there is to see: hers, and in between those of the box (0 low .. 1 high, how loud)
var _beats := PackedFloat32Array() # when every beat of it falls (s)
var _low := 50.0
var _high := 64.0
var _note_rate := 20.0
var _cloud: MultiMeshInstance3D
var _live := false
var tune: ImageTexture           # all of it, before and after now: r = note (0 low .. 1 high), g = how loud
var tune_len := 1.0              # s


func setup() -> void:
	add_to_group("song")
	player = AudioStreamPlayer3D.new()
	for kind in ["ogg", "mp3", "wav"]:
		if ResourceLoader.exists("res://audio/song.%s" % kind):
			player.stream = load("res://audio/song.%s" % kind)
			break
	player.volume_db = LOUD
	player.unit_size = UNIT
	player.max_distance = 24.0
	player.bus = &"Music"
	add_child(player)
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://audio/song.json"))
	if j:
		_notes = j.notes
		_low = j.low
		_high = j.high
		_note_rate = j.rate
		_beats = PackedFloat32Array(j.get("beats", []))
	for n in _notes:
		_seen.append(Vector2(clampf((n[0] - _low) / maxf(_high - _low, 1.0), 0.0, 1.0), pow(float(n[1]), 0.7)))
	for b in (j.get("bells", []) if j else []): # a stroke, and then it rings
		for i in range(ceili(b[0] * _note_rate), mini(int((b[0] + 1.4) * _note_rate), _seen.size())):
			var rings := 0.62 * exp((b[0] - i / _note_rate) / 0.5)
			if rings > _seen[i].y:
				_seen[i] = Vector2(clampf((b[1] - 70.0) / 17.0, 0.0, 1.0), rings)
	var row := PackedFloat32Array()
	for n in _seen:
		row.append_array([n.x, n.y])
	tune = ImageTexture.create_from_image(Image.create_from_data(_notes.size(), 1, false, Image.FORMAT_RGF, row.to_byte_array()))
	tune_len = _notes.size() / _note_rate
	_past.resize(PAST * 4)
	_tex = ImageTexture.create_from_image(_image())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	mm.instance_count = GRAINS + WISPS
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		var wisp := i >= GRAINS
		mm.set_instance_custom_data(i, Color(float(i - GRAINS) / WISPS if wisp else randf(), randf(), 1.0 if wisp else 0.0, 0.0))
	var mat := ShaderMaterial.new()
	mat.shader = Shader_
	var smoke := Image.create(128, 128, false, Image.FORMAT_RGB8) # three noises in one picture
	var layers: Array[Image] = []
	for i in 3:
		var noise := FastNoiseLite.new()
		noise.seed = 3 + i
		noise.frequency = 0.03
		noise.fractal_octaves = 3
		layers.append(noise.get_seamless_image(128, 128))
	for y in 128:
		for x in 128:
			smoke.set_pixel(x, y, Color(layers[0].get_pixel(x, y).r, layers[1].get_pixel(x, y).r, layers[2].get_pixel(x, y).r))
	mat.set_shader_parameter("noise", ImageTexture.create_from_image(smoke))
	_cloud = MultiMeshInstance3D.new()
	_cloud.multimesh = mm
	_cloud.material_override = mat
	_cloud.layers = 1 << 11
	_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 6, 18))
	_cloud.visible = false
	add_child(_cloud)
	paints(mat)


## Something the colour falls on. (What nobody else has any more is forgotten.)
func paints(mat: ShaderMaterial) -> void:
	_mats = _mats.filter(func(m): return m.get_reference_count() > 1)
	_mats.append(mat)
	for k in _place:
		mat.set_shader_parameter(k, _place[k])
	mat.set_shader_parameter("song_past", _tex)
	mat.set_shader_parameter("song_span", PAST / RATE)


func _image() -> Image:
	return Image.create_from_data(PAST, 1, false, Image.FORMAT_RGBAF, _past.to_byte_array())


## The colour of a note, 0 (the lowest) .. 1: from the hue of the record round to the warm side. (Every
## colour there is but one: where it would be green it is gold, or turquoise. Green is what he smells of.)
func colour(n: float) -> Color:
	var h := fposmod(hue + 0.46 * n, 1.0)
	if h > 0.13 and h < 0.5:
		h = 0.13 + (h - 0.13) * 0.21 if h < 0.32 else 0.5 - (0.5 - h) * 0.22
	return Color.from_hsv(h, lerpf(0.86, 0.68, n), 1.0)


func play(from := 0.0, how_loud := LOUD) -> void:
	_past.fill(0.0)
	player.pitch_scale = 1.0
	player.unit_size = UNIT
	player.stream_paused = false
	loud = how_loud
	from_the_box = 1.0
	_under = 0.0
	player.volume_db = loud
	_far = 0.0
	_torn = false
	shadow = null
	on = true
	_live = true
	_cloud.visible = true
	player.play(from)


## The needle is lifted: all of it goes back where it came from.
func tear_off() -> void:
	player.stop()
	_torn = true
	on = false


func note_now() -> Array: # hers: [which, how loud]
	var i := int(player.get_playback_position() * _note_rate)
	return _notes[i] if player.playing and i >= 0 and i < _notes.size() else [_low, 0.0]


func seen_now() -> Vector2: # what there is to see of it: (which, 0 low .. 1 high; how loud)
	var i := int(player.get_playback_position() * _note_rate)
	return _seen[i] if player.playing and i >= 0 and i < _seen.size() else Vector2.ZERO


## Which beat it is on, counted from the first she sings on (2.5: half way from the third to the fourth;
## three to a bar). A song nobody has counted has a slow, even one.
func beat() -> float:
	var at := player.get_playback_position()
	if _beats.size() < 2:
		return at / 0.6
	var i := clampi(_beats.bsearch(at, false) - 1, 0, _beats.size() - 1)
	var long := (_beats[i + 1] if i + 1 < _beats.size() else _beats[i] + 0.531) - _beats[i]
	return i + minf((at - _beats[i]) / long, 0.999)


## Where it can be played: where the disc is, then the rooms the colour gets to from there:
## [a corner, the other corner, where it comes in, from which room]
const PLACES := {
	# (from her room, out through her door, along the corridor, down the stairs, and all through the house below)
	"last": [Vector3(119.9, 0.95, -1.62),
		[Vector3(117.9, 0.0, -2.1), Vector3(122.1, 2.6, 2.1)],
		[Vector3(117.9, 0.0, 2.1), Vector3(122.1, 2.6, 3.4), Vector3(118.97, 1.1, 2.1), 0]],
	"night": [Vector3(14.58, 3.6, 1.0),
		[Vector3(10.1, 2.7, 0.72), Vector3(15.48, 5.3, 5.08)],
		[Vector3(4.3, 2.7, -0.72), Vector3(15.5, 5.3, 0.72), Vector3(12.45, 3.7, 0.7), 0],
		[Vector3(15.5, 2.7, -0.75), Vector3(17.5, 5.3, 5.1), Vector3(15.5, 3.7, 0.0), 1],
		[Vector3(10.1, 0.0, 0.7), Vector3(17.5, 2.7, 5.1), Vector3(16.7, 2.7, 2.4), 2],
		[Vector3(4.1, 0.0, -3.0), Vector3(14.1, 2.7, 0.72), Vector3(12.0, 1.2, 0.7), 3],
		[Vector3(-4.1, 0.0, -3.1), Vector3(4.1, 2.7, 3.1), Vector3(4.1, 1.2, 0.0), 4]],
	"ruths": [Vector3(14.58, 3.6, 1.0),
		[Vector3(10.1, 2.7, 0.72), Vector3(15.48, 5.3, 5.08)],
		[Vector3(4.3, 2.7, -0.72), Vector3(15.5, 5.3, 0.72), Vector3(12.45, 3.7, 0.7), 0],
		[Vector3(15.5, 2.7, -0.75), Vector3(17.5, 5.3, 5.1), Vector3(15.5, 3.7, 0.0), 1],
		[Vector3(14.1, 0.0, 0.7), Vector3(17.5, 2.7, 5.1), Vector3(16.7, 2.7, 2.4), 2]],
}

## How fast its colours grow weak with distance. (At three in the morning nothing else makes a sound.)
var carry := 0.02

func play_in(place: String) -> void:
	var p: Array = PLACES[place]
	carry = 0.0008 if place == "night" else 0.02
	global_position = p[0]
	var lo := PackedVector4Array()
	var hi := PackedVector4Array()
	var way_in := PackedVector4Array()
	for i in 7:
		var r: Array = p[i + 1] if i + 1 < p.size() else [Vector3.ZERO, Vector3.ZERO]
		var from: Vector3 = r[2] if r.size() > 2 else p[0]
		var way := 0.0
		if r.size() > 2:
			var was := way_in[int(r[3])]
			way = lo[int(r[3])].w + from.distance_to(Vector3(was.x, was.y, was.z))
		lo.append(Vector4(r[0].x, r[0].y - 0.1, r[0].z, way))
		hi.append(Vector4(r[1].x, r[1].y + 0.15, r[1].z, 0.0))
		way_in.append(Vector4(from.x, from.y, from.z, 0.0))
	_place = {"song_lo": lo, "song_hi": hi, "song_in": way_in}
	for m in _mats:
		for k in _place:
			m.set_shader_parameter(k, _place[k])


func _process(delta: float) -> void:
	if not _live:
		return
	if player.playing and player.get_playback_position() > AGAIN[0]:
		player.seek(player.get_playback_position() - AGAIN[0] + AGAIN[1])
	_under = move_toward(_under, 1.0 if under else 0.0, delta * (4.0 if under else 1.3))
	player.volume_db = loud + UNDER * _under + linear_to_db(maxf(from_the_box, 0.001))
	_clock += delta
	while _clock > 1.0 / RATE:
		_clock -= 1.0 / RATE
		_i = (_i + 1) % PAST
		var now := seen_now()
		var c := colour(now.x).srgb_to_linear()
		for k in 3:
			_past[_i * 4 + k] = c[k]
		_past[_i * 4 + 3] = now.y
		_tex.update(_image())
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam else 0.0
	if _torn:
		_far = move_toward(_far, 0.0, delta * maxf(9.0, _far * 6.0))
		if _far <= 0.0:
			_live = false
			_cloud.visible = false
	else:
		_far += SPREAD * delta * (1.0 + 0.5 * minf(_far, 4.0))
	_k = 1.0 / (1.0 + d * d * carry)
	var dark := Vector4()
	if is_instance_valid(shadow):
		dark = Vector4(shadow.global_position.x, shadow.global_position.y, shadow.global_position.z, shadow_r)
	for m in _mats:
		m.set_shader_parameter("song_dark", dark)
		m.set_shader_parameter("song_src", Vector4(global_position.x, global_position.y, global_position.z, (_i + 0.5 + _clock * RATE) / PAST))
		m.set_shader_parameter("song_far", _far)
		m.set_shader_parameter("song_many", many)
		m.set_shader_parameter("song_k", _k if _live else 0.0)
