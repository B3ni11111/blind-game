extends Node3D
## Rain, and everything that drips. All of it is background noise, so all of it is seen:
##  - rain on the house: a soft hiss everywhere, and drops hitting and running down every
##    window pane (shaders/rain.gdshader), with a weak light on the room round the window.
##  - drips (`add_drip`): water falling from something: a wet coat, the lintel over the front
##    door, someone's soaked clothes. For each drop you see the small part it falls from, the
##    drop on its way, and the place where it meets the floor, and hear a very quiet tick.
##  - the garden (house_outside.gd): the rain falls on everything there, and so draws it.
##  - thunder: for a moment the whole house shows, as if it had been clicked from outside.
## `rain` (0..1) is how hard it rains; sound_sight.hush silences it with everything else.

const RainShader := preload("res://shaders/rain.gdshader")
const SoundSight := preload("res://scripts/sound_sight.gd")
const BEADS := 95           # drops that stand on a window of ordinary size
const RUNS := 9             # heavy ones that slip down it...
const LEFT := 9             # ...and the small beads each of them leaves behind
const GRAVITY := 9.8
const QUIET := Vector4(-5.2, 6.1, -4.2, 8.2) # by the swing: soft earth, and no sound (nobody says why: story/rain.gd)

var house: Node3D
var sound_sight: SoundSight
var scanner: Node
var live: Control
var player: Node3D
var law: Node3D             # happen.gd
var rain := 1.0
var reach := 30.0           # out there: how far from you it draws things (m)
var outside := 0.0          # how much of you is out in it (0..1)
var _bed_out: AudioStreamPlayer

var _panes: Array = []      # [ShaderMaterial, sound_sight source, position]
var _bed: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var rolling := 0.0          # how loud the thunder is right now (0..1): under it nobody hears you
var _drips: Array = []      # {parts, node, offset, every, next, spread, db}
var _falling: Array = []    # {from, floor, t, time, db}


func setup() -> void:
	_bed = AudioStreamPlayer.new()
	_bed.stream = _loop("res://audio/rain_loop.wav")
	_bed.volume_db = -26.0
	add_child(_bed)
	_bed.play()
	_bed_out = AudioStreamPlayer.new()
	_bed_out.stream = _loop("res://audio/rain_out_loop.wav")
	_bed_out.volume_db = -80.0
	add_child(_bed_out)
	_bed_out.play()
	_thunder = AudioStreamPlayer.new()
	add_child(_thunder)
	# where the gutter empties, and what runs over the edge of the porch
	var spout := AudioStreamPlayer3D.new()
	spout.stream = _loop("res://audio/gutter_loop.wav")
	spout.volume_db = -8.0
	spout.unit_size = 1.3
	spout.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	spout.max_distance = 14.0
	add_child(spout)
	spout.global_position = Vector3(-4.25, 0.1, 5.5)
	spout.play()
	sound_sight.add_light(spout, 1.5, 1.2)
	for i in 7:
		add_drip(house, Vector3(-3.4 + i * 0.85, 2.46, 5.47), [], 0.5, 0.1, 2.0)
	for n in house.find_children("*Window", "StaticBody3D", true, false):
		_pane(n)


static func _loop(path: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func _pane(glass: StaticBody3D) -> void:
	var size := (glass.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).mesh.get_aabb().size
	var along_x := size.x > size.z
	var w := size.x if along_x else size.z
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var share := clampf(w * size.y / 1.3, 0.3, 1.6)
	var dots: Array[Color] = [] # (shaders/rain.gdshader says what each number is)
	for d in int(BEADS * share):
		dots.append(Color(randf(), randf(), randf(), -1))
	for d in int(RUNS * share):
		var c := Color(randf(), randf(), randf())
		for k in LEFT + 1:
			dots.append(Color(c.r, c.g, c.b, k))
	mm.instance_count = dots.size()
	for i in dots.size():
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, dots[i])
	var mat := ShaderMaterial.new()
	mat.shader = RainShader
	mat.set_shader_parameter("pane", Vector2(w, size.y))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.layers = 1 << (SoundSight.LAYER - 1)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	add_child(inst)
	inst.global_transform = Transform3D(Basis() if along_x else Basis(Vector3.UP, PI / 2), glass.global_position)
	var p := AudioStreamPlayer3D.new()
	p.stream = _loop("res://audio/window_rain_loop.wav")
	p.volume_db = -9.0
	p.unit_size = 1.7
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	p.max_distance = 14.0
	add_child(p)
	p.global_position = glass.global_position
	p.play(randf() * 5.0)
	_panes.append([mat, sound_sight.add_light(p, 2.2, 1.5), p.global_position, 0.0]) # (the window, and what is right under it)


## Water falls from `node` (at `offset`, in its own space) every `every` seconds or so.
## `parts`: the bit of wet cloth or wood it falls from, which shows for a moment. A person in
## wet clothes drips from their own hem, cuffs, fingers and hair (figure.gd).
func add_drip(node: Node3D, offset: Vector3, parts: Array, every := 1.4, spread := 0.06, db := 0.0) -> Dictionary:
	var d := {"node": node, "offset": offset, "parts": parts, "every": every, "next": randf() * every, "spread": spread, "db": db, "on": true}
	_drips.append(d)
	return d


## Wet cloth is wrung: a handful of drops at once.
func squeeze(d: Dictionary) -> void:
	if d.is_empty() or not d.on:
		return
	for i in 6:
		get_tree().create_timer(randf() * 0.35, false).timeout.connect(_let_go.bind(d))


func thunder(strength := 1.0, which := 0) -> void: # (1 and 3 roll for longest)
	_thunder.stream = load("res://audio/thunder_%d.wav" % (which if which > 0 else randi_range(1, 4)))
	_thunder.volume_db = lerpf(-20.0, -5.0, strength)
	_thunder.play()
	_thunder.set_meta("strength", strength)
	for i in 3: # the windows light the rooms: a flicker, not a flash
		get_tree().create_timer(i * 0.11, false).timeout.connect(func():
			for p in _panes:
				sound_sight.pulse(p[2], strength * sound_sight.occlusion(p[2]), 6.5, 0.4 + 0.25 * i))


func _process(delta: float) -> void:
	var roar := 0.0
	if _thunder.playing:
		roar = SoundSight.loud_at(SoundSight.loudness_of(_thunder.stream), _thunder.get_playback_position()) * 2.4 * float(_thunder.get_meta("strength", 1.0))
	rolling = maxf(minf(roar, 1.0), rolling * exp(-delta * 0.75))
	var loud := rain * (1.0 - sound_sight.hush)
	var at := player.global_position
	var out := 1.0 if house.room_at(at + Vector3(0, 0.5, 0)) in ["outside", "pavement", "street"] else 0.0
	if out == 0.0 and sound_sight.occlusion(Vector3(-2.0, 1.0, 4.0)) > 0.9:
		out = 0.4 # the door stands open
	outside = move_toward(outside, out, delta * 1.6)
	_bed_out.volume_db = -13.0 + linear_to_db(maxf(loud * outside, 0.0001))
	_bed.volume_db = -22.0 + linear_to_db(maxf(loud * (1.0 - 0.7 * outside), 0.0001))
	if scanner == null:
		return # (the first moments: nothing is there yet to be drawn)
	scanner.outdoors = outside > 0.0
	scanner._fixed_mat.set_shader_parameter("rain_out", loud * outside)
	scanner._fixed_mat.set_shader_parameter("rain_reach", reach)
	scanner._fixed_mat.set_shader_parameter("rain_quiet", QUIET)
	for f in get_tree().get_nodes_in_group("figures"):
		var p3: Vector3 = f.global_position
		var wet: bool = (p3.z > 5.4 and p3.x < 4.6 or p3.z > 13.3) and p3.z < 26.0 and p3.y > -1.0
		f.set_rain(loud * outside * clampf(reach - p3.distance_to(at), 0.0, 1.0) if wet else 0.0)
	# rain on the roof: a breath of light round you, no more (a room is not seen until you click)
	# (but while it thunders, a good deal more: it comes through every wall there is)
	var flash := clampf(rolling * 2.0, 0.0, 1.0)
	sound_sight.extra = [0.07 * loud * (0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.0011)) + 0.6 * rolling, player.global_position + Vector3(0, 1.1, 0), lerpf(1.7, 5.5, flash)]
	for p in _panes:
		var s = p[1]
		s.gain = 1.5 * rain
		var d := player.global_position.distance_to(p[2])
		var k := loud * clampf(1.3 - d / 9.0, 0.0, 1.0) * clampf(s.occ * 1.5, 0.0, 1.0)
		p[3] = lerpf(p[3], k, minf(1.0, delta * 4.0))
		p[0].set_shader_parameter("level", p[3])
	for d in _drips:
		if not d.on or not is_instance_valid(d.node):
			continue
		d.next -= delta
		if d.next <= 0.0:
			d.next = d.every * randf_range(0.5, 1.5)
			_let_go(d)
	for f in _falling:
		f.t += delta
		if f.t >= f.time:
			_land(f)
	_falling = _falling.filter(func(f): return f.t < f.time)


func _let_go(d: Dictionary) -> void:
	var from: Vector3 = d.node.figure.drip_point(randi()) if "figure" in d.node else d.node.global_transform * d.offset
	if from.y < -5.0: # (someone who is not here now)
		return
	from += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * d.spread
	var dist := from.distance_to(player.global_position)
	if dist > 6.0 or sound_sight.occlusion(from) < 0.9 or sound_sight.hush > 0.9:
		return
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var time := sqrt(2.0 * maxf(from.y - hit.position.y, 0.02) / GRAVITY)
	_falling.append({"from": from, "floor": hit.position, "t": 0.0, "time": time, "db": d.db})
	live.add_drop(from, hit.position, time)
	var seen := clampf(1.2 - dist / 5.0, 0.0, 1.0)
	sound_sight.flash(d.parts, 2.4 * seen, Color(0.7, 0.82, 1.0)) # the small bit it hangs from
	var toward := (player.global_position + Vector3(0, 1.2, 0) - from).normalized()
	sound_sight.pulse(from + toward * 0.09, 1.5 * seen, 0.26, 0.9) # and the cloth or wood round it


func _land(f: Dictionary) -> void:
	law.happen("drop", f.floor + Vector3(0, 0.03, 0), {"db": f.db, "behind": true, "pitch": randf_range(0.85, 1.2)})
	sound_sight.pulse(f.floor + Vector3(0, 0.12, 0), 1.3 * (1.0 - sound_sight.hush), 0.6, 0.7) # the patch of floor it meets
