extends Node3D
## The senses that aren't the echo: hearing and smell, both shown as faint visuals.
##
## Hearing ("if you can hear it, you can see it"): everything that makes a sound shows up
## as a weak, blurry, drifting cloud of dots on its surface. Brightness follows how loud
## it is right now at the listener: volume, distance, the sound's own loudness over time
## (a clock flickers per tick, the TV goes dark between ads), and walls: a sound from a
## sealed room (every door shut between it and you) is almost gone, and is muffled in the
## speakers too. Only very loud sounds still show through. Short sounds (footsteps, doors)
## leave a brief flash of whatever made them, tinted by who made it.
##
## Sound also lights its surroundings: whatever makes noise throws a weak light on the house's
## dots round it (`light`), so a noisy house is never quite black. `hush` takes it all away.
##
## Smell: food shows in its own colour (an orange, fried chicken, an apple as soon as somebody has bitten it),
## clearer than sound but only up close, and not out of a sealed room.

const BlurShader := preload("res://shaders/sound_blur.gdshader")
const SmellShader := preload("res://shaders/smell.gdshader")
const Dots := preload("res://scripts/dots.gd")
const Outline := preload("res://scripts/outline.gd")
const LAYER := 12               # visual layer (rendered only in blind mode)
const GLOW_UP := 13.0           # the light of a voice: there in a quarter of a second
const GLOW_DOWN := 5.0          # ...and gone in a little more than half a one
const ENV_RATE := 40.0          # loudness envelope samples per second
const FLASHES := 36             # things that show for a moment, at once
const FLOOR_BORNE := 0.2        # footsteps carried by the floor itself from another storey
const HEAR_RANGE := 14.0        # beyond this nothing is heard or seen
const SMELL_RANGE := 5.0
const SMELL_THREADS := 5         # threads of haze that rise from each piece of food

var listener: Camera3D
var listener_body: Node3D      # whose feet decide which room the listener is in
var house: Node                # has room_at(pos) and connected(a, b)

class Source:
	var player: AudioStreamPlayer3D
	var env: PackedFloat32Array
	var mat: ShaderMaterial
	var gain: float
	var base_db: float
	var pos: Vector3
	var occ := 1.0
	var smell := false
	var of: Node3D             # (a smell) what smells: wherever that is, and however it is turned...
	var home := Transform3D()  # ...so is the smell, which was made in the world, when it was here
	var haze: Node3D
	var reach := HEAR_RANGE    # how far it can be heard at all (m)
	var light := 0.0           # how far (m) it lights the dots round it; 0 = not at all
	var person: Node3D = null  # whose voice this is: it comes out of their mouth
	var mouth := 0.0           # how far this sound opens it (talking 1, humming hardly)
	var hushes := true         # goes quiet when the house does (`hush`)
	var on := true
	var lit := 0.0             # what shows of it now: it is there at once, and it does not go out at once

const LIGHTS := 14          # sounds that light the dots round them at once (echo_fixed.gdshader)

## 0 = the house as it is .. 1 = dead silent: every background noise dies away, and with it
## everything it let you see. (The story uses it for the moments that should frighten.)
var hush := 0.0
var whole := false            # so quiet that you hear the whole house at once (story/night.gd): nothing is in the way
var scanner: Node             # its fixed dots are what the sounds light
var extra: Array = []         # one more light [level, pos, radius] (weather.gd: rain on the roof)
var events: Array = []        # what is happening right now, each [level, pos, radius] (happen.gd)
var _pulses: Array = []       # short sounds that light a patch: [pos, level, radius, left, seconds]
var _l_pos: Array[Vector4] = []
var _l_r := PackedFloat32Array()
var _l_lo := PackedVector3Array()
var _l_hi := PackedVector3Array()
var _sources: Array[Source] = []
var _stench: Array = []       # people you can smell
var _flashes: Array = []      # each {show: MultiMeshInstance3D, mat, of, born}
var _grains := {}             # what has flashed -> its grains, in its own space
var _clock := 0.0
var _lit := {}                # person -> how much light their voice gives now (_glow)
var _samples_cache := {} # "mesh instance id:kind" -> PackedVector3Array (local)
var _quad: QuadMesh
var _listener_room := ""


func _ready() -> void:
	_quad = QuadMesh.new()
	_quad.size = Vector2(2, 2)
	for i in FLASHES:
		var m := _make_mat()
		m.set_shader_parameter("transient", true)
		var show := _add_instance(null, m)
		show.visible = false
		_flashes.append({"show": show, "mat": m, "of": null, "born": -1.0e6})


## A continuous sound source: `bodies` are the parts that make it (their surfaces are
## what you "see"), `player` is the sound. `gain` scales how visible it is.
## `light` = how many metres round it the sound shows the room.
func add_source(bodies: Array, player: AudioStreamPlayer3D, gain := 1.0, light := 3.0) -> Source:
	var s := _new_source(bodies, 0)
	if s == null:
		return null
	s.light = light
	s.player = player
	s.env = loudness_of(player.stream)
	s.gain = gain
	s.base_db = player.volume_db
	s.pos = player.global_position
	return s


## A sound with no shape of its own (rain on the house, a gutter): it only lights the room.
func add_light(player: AudioStreamPlayer3D, light: float, gain := 1.0) -> Source:
	var s := Source.new()
	s.player = player
	s.env = loudness_of(player.stream)
	s.gain = gain
	s.light = light
	s.base_db = player.volume_db
	s.pos = player.global_position
	_sources.append(s)
	return s


## Someone's voice (or humming, or breath). It comes out of their mouth: that lights the face
## and moves the jaw (`mouth`: how far this sound opens it), and if there is a wall between you,
## their body still shows as a soft shape (figure.gd). Whatever is near is lit weakly too.
func add_voice(person: Node3D, player: AudioStreamPlayer3D, light := 2.6, mouth := 1.0) -> Source:
	var s := Source.new()
	s.player = player
	s.env = loudness_of(player.stream)
	s.gain = 1.0
	s.light = light
	s.base_db = player.volume_db
	s.person = person
	s.mouth = mouth
	s.hushes = false
	_sources.append(s)
	return s


## Someone who does not wash: near them you smell them, whatever they do and however quiet.
func add_stench(person: Node3D) -> void:
	_stench.append(person)


## A short sound that lights the dots round it for a moment (a step, a thump, a plate).
func pulse(at: Vector3, level: float, radius := 1.6, seconds := 0.5) -> void:
	if level > 0.02:
		_pulses.append([at, minf(level, 1.6), radius, seconds, seconds])


## Food you can smell: its shape in grains of its smell colour, and threads of haze rising off
## it (shaders/smell.gdshader). Only up close.
func add_smell(bodies: Array, color: Color, strength := 1.0) -> void:
	if bodies[0].has_meta("smell_source"): # it smelled before (a scene is played again)
		var s: Source = bodies[0].get_meta("smell_source")
		s.gain = strength
		s.mat.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
		return
	var food := []             # [place, normal]
	for b in bodies:
		for mi in _meshes(b):
			food.append_array(_skin_of(mi))
	if food.is_empty():
		return
	var top_y := -1.0e9
	for p in food:
		top_y = maxf(top_y, p[0].y)
	var tops := food.filter(func(p): return p[0].y > top_y - 0.03)
	var buf := PackedFloat32Array()
	for p in food:
		buf.append_array([p[1].x, 0, 0, p[0].x, p[1].y, 1, 0, p[0].y, p[1].z, 0, 1, p[0].z, randf(), 0, 0, 0])
	for t in SMELL_THREADS:
		var at: Vector3 = tops[randi() % tops.size()][0]
		var id := randf()
		for k in 34:
			buf.append_array([1, 0, 0, at.x, 0, 1, 0, at.y, 0, 0, 1, at.z, randf(), k / 34.0 + randf() * 0.02, id, 2.0 if k % 5 == 0 else 1.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	var s := Source.new()
	s.smell = true
	s.gain = strength
	s.pos = (bodies[0] as Node3D).global_position
	s.mat = ShaderMaterial.new()
	s.mat.shader = SmellShader
	s.mat.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	s.haze = _add_instance(mm, s.mat)
	s.of = bodies[0]
	s.home = s.of.global_transform.affine_inverse()
	s.occ = 0.0
	_sources.append(s)
	for b in bodies:
		b.set_meta("smell_source", s)


## There is nothing left of these to smell.
func stop_smelling(bodies: Array) -> void:
	for b in bodies:
		if b.has_meta("smell_source"):
			b.get_meta("smell_source").gain = 0.0


## A thing, its shape and its smell are one: where it is now, and how it lies now, there is its
## smell, in the same moment. Put away, eaten or hidden, it does not smell. (Last of all in a frame, when
## everything is where it will be drawn: main.gd, _last.)
func keep_together(delta: float) -> void:
	for s in _sources:
		if not s.smell:
			continue
		var there: bool = s.gain > 0.0 and is_instance_valid(s.of) and s.of.is_visible_in_tree() and s.of.global_position.y > -5.0
		var level := 0.0
		if there:
			s.pos = s.of.global_position
			var near := clampf(1.2 - listener.global_position.distance_to(s.pos) / SMELL_RANGE, 0.0, 1.0)
			if near > 0.0:
				s.haze.global_transform = s.of.global_transform * s.home
				s.haze.force_update_transform()
				s.occ = move_toward(s.occ, 1.0 if occlusion(s.pos) >= 1.0 else 0.0, delta * 1.6) # (not out of another room)
				level = near * near * s.gain * s.occ
		else:
			s.occ = 0.0
		s.haze.visible = level > 0.002
		if s.haze.visible:
			s.mat.set_shader_parameter("level", level)
			s.mat.set_shader_parameter("now", _clock)
	for f in _flashes:
		if not f.show.visible:
			continue
		if _clock - f.born > 1.6 or not is_instance_valid(f.of) or not f.of.is_visible_in_tree():
			f.show.visible = false
			continue
		f.show.global_transform = f.of.global_transform
		f.show.force_update_transform()
		f.mat.set_shader_parameter("now", _clock)


## Points spread over a mesh (world), each with its outward normal.
func _skin_of(mi: MeshInstance3D) -> Array:
	var xf := mi.global_transform
	var f := mi.mesh.get_faces()
	var out := []
	for i in range(0, f.size(), 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		var n := (c - a).cross(b - a)
		var want := n.length() * 0.5 * 26000.0
		for k in int(want) + (1 if randf() < fposmod(want, 1.0) else 0):
			var u := sqrt(randf())
			var v := randf()
			out.append([a * (1.0 - u) + b * (u * (1.0 - v)) + c * (u * v), n.normalized()])
	return out


func _new_source(bodies: Array, kind: int) -> Source:
	var pts := PackedVector3Array()
	var tremble := PackedFloat32Array()
	for b in bodies:
		for mi in _meshes(b):
			var xf: Transform3D = mi.global_transform
			for p in _sample(mi, kind):
				pts.append(xf * p)
				tremble.append(_tremble_of(mi))
	if pts.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Dots.point()
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
		mm.set_instance_custom_data(i, Color(-1.0, 1.0, randf(), tremble[i])) # always / strength 1 / random / how far it trembles
	var s := Source.new()
	s.mat = _make_mat()
	s.haze = _add_instance(mm, s.mat) # (moved by whoever moves the thing: a passing car)
	_sources.append(s)
	return s


## A sound that is over for good (a car that has gone by).
func forget(s: Source) -> void:
	_sources.erase(s)
	if s.haze:
		s.haze.queue_free()


## A short sound: a brief blurry flash of these parts, tinted (white for most things; the people's
## steps have their own colours). It is on them, not where they were: what moves takes it along.
func flash(parts: Array, loudness: float, tint := Color.WHITE) -> void:
	if loudness <= 0.01:
		return
	for b: Node3D in parts:
		if b.has_meta("holder") or b.is_in_group("people"): # in somebody's hand, or somebody: the light of the sound falls on it there (held.gd, figure.gd)
			continue
		var grains := _grains_of(b)
		if grains == null:
			continue
		var f: Dictionary = _flashes[0] # the oldest, or this one again if it has only just flashed
		for q in _flashes:
			if q.of == b and q.show.visible and _clock - q.born < 0.05:
				f = q
				break
			if q.born < f.born:
				f = q
		f.of = b
		f.born = _clock
		f.show.multimesh = grains
		f.show.global_transform = b.global_transform
		f.show.visible = true
		f.mat.set_shader_parameter("born", _clock)
		f.mat.set_shader_parameter("level", loudness)
		f.mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))


func _grains_of(b: Node3D) -> MultiMesh:
	var key := b.get_instance_id()
	if _grains.has(key):
		return _grains[key]
	var inv := b.global_transform.affine_inverse()
	var buf := PackedFloat32Array()
	var o := 0
	for mi in _meshes(b):
		var xf: Transform3D = inv * mi.global_transform
		var far := _tremble_of(mi)
		var at := xf * _sample(mi, 1)
		buf.resize(buf.size() + at.size() * 16)
		for w in at:
			buf[o] = 1.0
			buf[o + 5] = 1.0
			buf[o + 10] = 1.0
			buf[o + 3] = w.x
			buf[o + 7] = w.y
			buf[o + 11] = w.z
			buf[o + 12] = -1.0
			buf[o + 13] = 1.0
			buf[o + 14] = randf()
			buf[o + 15] = far
			o += 16
	var mm: MultiMesh = null
	if not buf.is_empty():
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Dots.point()
		mm.instance_count = buf.size() / 16
		mm.buffer = buf
	_grains[key] = mm
	return mm


## How loud a sound (at its normal volume) is at the listener, before walls (0..~1).
## You only hear things well when you are close: the level falls with the square of the
## distance, and past HEAR_RANGE there is nothing.
func loudness_at(base_db: float, unit_size: float, at: Vector3, reach := HEAR_RANGE) -> float:
	if listener == null:
		return 0.0
	var d := listener.global_position.distance_to(at)
	if whole:
		d = minf(d, 3.0)
	var k := minf(1.0, unit_size / maxf(d, 0.01))
	return db_to_linear(base_db) * k * k * (1.0 - smoothstep(reach - 4.0, reach, d))


## The fraction of a sound that reaches the listener from `at`, after the best route
## through the house: 1 in the same room or down a clear opening; every closed door,
## wall and floor on the way cuts it down (house.transmission).
func occlusion(at: Vector3) -> float:
	if house == null or whole:
		return 1.0
	var r: String = house.room_at(at)
	if r == "" or _listener_room == "":
		return 1.0
	return house.transmission(_listener_room, r)


func floors_differ(at: Vector3) -> bool:
	if listener_body == null:
		return false
	return (at.y > 2.5) != (listener_body.global_position.y > 2.5)


## Footsteps also travel through the floor itself: from another storey you still feel and
## hear them, weakly (and dull, but the knock of a wooden leg survives).
func step_occlusion(at: Vector3) -> float:
	var o := occlusion(at)
	if floors_differ(at):
		o = maxf(o, FLOOR_BORNE)
	return o


## Brightness on screen for a loudness. Quiet is quiet: no boost for faint sounds.
static func visibility(loud: float) -> float:
	return clampf(pow(loud, 0.7) * 2.0, 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	if listener_body and house:
		var r: String = house.room_at(listener_body.global_position + Vector3(0, 0.3, 0))
		if r != "":
			_listener_room = r
	var k := minf(1.0, delta * 6.0)
	var lights: Array = [] # [level, pos, radius]
	var heard := {}        # person -> [how loud they are to you, how open the mouth is, behind a wall, how far their voice lights the room]
	for p in _stench:
		var d := listener.global_position.distance_to(p.head.global_position)
		var k_smell := clampf(1.15 - d / SMELL_RANGE, 0.0, 1.0) * (1.0 if occlusion(p.head.global_position) > 0.9 else 0.0)
		p.figure.set_smell(k_smell if p.visible else 0.0)
	for s in _sources:
		if s.smell: # (keep_together)
			continue
		if s.mat:
			s.mat.set_shader_parameter("now", _clock)
		if s.person:
			s.pos = s.person.figure.mouth
			s.player.global_position = s.pos
		s.occ = lerpf(s.occ, occlusion(s.pos), k)
		# what you hear: much quieter and duller through a wall or a floor
		var quiet := 1.0 - hush if s.hushes else 1.0
		s.player.volume_db = s.base_db + linear_to_db(maxf(s.occ * quiet, 0.0001))
		s.player.attenuation_filter_cutoff_hz = lerpf(450.0, 20500.0, pow(clampf(s.occ, 0.0, 1.0), 0.5))
		var level := 0.0
		if s.player.playing:
			var e := _env_now(s)
			if s.person:
				e = 0.25 + 0.75 * e
			level = loudness_at(s.base_db, s.player.unit_size, s.pos, s.reach) * e * s.gain * s.occ * quiet
		var seen := visibility(level)
		s.lit = lerpf(s.lit, seen, 1.0 - exp(-delta * (30.0 if seen > s.lit else 7.0)))
		if s.mat:
			s.mat.set_shader_parameter("level", s.lit)
		if s.person:
			var h: Array = heard.get_or_add(s.person, [0.0, 0.0, false, 0.0])
			h[0] = maxf(h[0], seen)
			h[2] = s.occ < 0.85
			if s.player.playing:
				h[1] = maxf(h[1], _env_now(s) * s.mouth)
			if s.light > 0.0:
				h[3] = maxf(h[3], s.light)
		elif s.light > 0.0 and s.lit > 0.01:
			lights.append([s.lit, s.pos, s.light])
	for p in heard:
		_glow(p, heard[p], delta)
		if heard[p][3] > 0.0 and _lit[p][1] > 0.01:
			lights.append([_lit[p][1], p.figure.mouth, heard[p][3]])
		p.figure.breathe_out(heard[p][1])
		p.talking = lerpf(p.talking, heard[p][1], minf(1.0, delta * 24.0))
	for p in _pulses:
		p[3] -= delta
		lights.append([p[1] * pow(clampf(p[3] / p[4], 0.0, 1.0), 1.5), p[0], p[2]])
	_pulses = _pulses.filter(func(p): return p[3] > 0.0)
	for e in events:
		if e[0] > 0.02:
			lights.append(e)
	if not extra.is_empty() and extra[0] > 0.01:
		lights.append(extra)
	_push_lights(lights)


## The light of a voice. The mouth follows every syllable, but the light does not: it comes up softly when
## somebody begins to speak, stays between the words, and goes down the same way. Never on and off like a lamp.
func _glow(p: Node, h: Array, delta: float) -> void:
	var l: Array = _lit.get_or_add(p, [0.0, 0.0, float(h[2])]) # [on its way, what shows, how much of a wall is between]
	var pace := 1.0 - exp(-delta * (GLOW_UP if h[0] > l[0] else GLOW_DOWN))
	l[0] = lerpf(l[0], h[0], pace)
	l[1] = lerpf(l[1], l[0], 1.0 - exp(-delta * (GLOW_UP if l[0] > l[1] else GLOW_DOWN)))
	l[2] = move_toward(l[2], float(h[2]), delta * 4.0)
	p.figure.set_voice(l[1] if l[1] > 0.004 else 0.0, l[2])


## The loudness of a source over time. A mouth says a different line each time: voice.gd puts
## that line's own rise and fall on the player.
func _env(s: Source) -> PackedFloat32Array:
	return s.player.get_meta("mouth", s.env) if s.person else s.env


func _env_now(s: Source) -> float:
	var env := _env(s)
	var t := s.player.get_playback_position()
	if env.is_empty(): # a recording we know nothing about: the rise and fall of someone talking
		return clampf(0.5 + 0.5 * sin(t * 21.0) * sin(t * 7.3 + 1.0), 0.0, 1.0)
	return loud_at(env, t)


## The loudest things right now light the dots round them, each inside its own room.
func _push_lights(lights: Array) -> void:
	if scanner == null or house == null:
		return
	if lights.size() > LIGHTS:
		lights.sort_custom(func(a, b): return a[0] > b[0])
	_l_pos.resize(LIGHTS)
	_l_r.resize(LIGHTS)
	_l_lo.resize(LIGHTS)
	_l_hi.resize(LIGHTS)
	for i in LIGHTS:
		if i >= lights.size():
			_l_pos[i] = Vector4.ZERO
			continue
		var p: Vector3 = lights[i][1]
		_l_pos[i] = Vector4(p.x, p.y, p.z, lights[i][0])
		_l_r[i] = lights[i][2]
		var r: String = house.room_at(p)
		var box: AABB = house.rooms[r].grow(0.12) if r != "" else AABB(p - Vector3.ONE * 6.0, Vector3.ONE * 12.0)
		_l_lo[i] = box.position
		_l_hi[i] = box.end
	scanner.set_ambient(_l_pos, _l_r, _l_lo, _l_hi)


# --- helpers ----------------------------------------------------------------

func _make_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BlurShader
	m.set_shader_parameter("seed", randf() * 50.0)
	return m


func _add_instance(mm: MultiMesh, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.layers = 1 << (LAYER - 1)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.top_level = true
	inst.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(inst)
	return inst


func _meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


## How far the grains of a thing tremble off its surface (m): a mug a little, a door a lot.
func _tremble_of(mi: MeshInstance3D) -> float:
	return clampf((mi.global_basis * mi.mesh.get_aabb().size).length() * 0.045, 0.006, 0.04)


## How much light the sounds round here throw on this point right now (0..1).
func light_at(at: Vector3) -> float:
	var sum := 0.0
	for i in _l_pos.size():
		var q := _l_pos[i]
		if q.w > 0.01:
			var k := clampf(1.0 - at.distance_to(Vector3(q.x, q.y, q.z)) / maxf(_l_r[i], 0.01), 0.0, 1.0)
			sum += q.w * k * k
	return minf(sum, 1.0)


## Points on a mesh (its own space), cached: close along its sharp edges, so that you can tell
## what it is, and thin over the rest of it. kind 0: a source, 1: a flash (made anew each time: fewer).
func _sample(mi: MeshInstance3D, kind: int) -> PackedVector3Array:
	var key := str(mi.get_instance_id(), ":", kind)
	if _samples_cache.has(key):
		return _samples_cache[key]
	var faces := mi.mesh.get_faces()
	var out := PackedVector3Array()
	if faces.size() >= 3:
		var sc := mi.global_transform.basis.get_scale()
		var as_big := Transform3D(Basis.from_scale(sc), Vector3.ZERO) * faces
		var areas := PackedFloat32Array()
		areas.resize(faces.size() / 3)
		var total := 0.0
		for i in areas.size():
			var a := as_big[i * 3]
			total += (as_big[i * 3 + 1] - a).cross(as_big[i * 3 + 2] - a).length() * 0.5
			areas[i] = total
		var ends := Outline.sharp_of(mi.mesh)
		var long := PackedFloat32Array()
		long.resize(ends.size() / 2)
		var length := 0.0
		for i in long.size():
			long[i] = ((ends[i * 2 + 1] - ends[i * 2]) * sc).length()
			length += long[i]
		var gap := maxf([0.011, 0.02][kind], length / [900.0, 380.0][kind])
		for i in long.size():
			for n in int(long[i] / gap + randf()):
				out.append(ends[i * 2].lerp(ends[i * 2 + 1], randf()))
		var density: float = [1100.0, 500.0][kind]
		var count := clampi(int(total * density), 30, [800, 300][kind])
		for n in count:
			var tri := mini(areas.bsearch(randf() * total), areas.size() - 1) * 3
			var a := faces[tri]
			var u := randf()
			var v := randf()
			if u + v > 1.0:
				u = 1.0 - u
				v = 1.0 - v
			out.append(a + (faces[tri + 1] - a) * u + (faces[tri + 2] - a) * v)
	_samples_cache[key] = out
	return out


static var _loudness := {}     # recording -> how loud it is from moment to moment (0..1)
static var _written := {}      # audio/loudness.json

## How loud a recording is from moment to moment, one value per 1/ENV_RATE s
## (tools/gen_mouths.mjs listens to all of them and writes audio/loudness.json).
static func loudness_of(stream: AudioStream) -> PackedFloat32Array:
	if stream == null or stream.resource_path == "":
		return PackedFloat32Array()
	var name := stream.resource_path.get_file().get_basename()
	if not _loudness.has(name):
		if _written.is_empty():
			_written = JSON.parse_string(FileAccess.get_file_as_string("res://audio/loudness.json"))
		var out := PackedFloat32Array()
		for c in str(_written.get(name, "")).to_ascii_buffer():
			out.append((c - 48 if c < 58 else c - 87) / 35.0)
		_loudness[name] = out
	return _loudness[name]


static func loud_at(env: PackedFloat32Array, t: float) -> float:
	return env[clampi(int(t * ENV_RATE), 0, env.size() - 1)] if not env.is_empty() else 0.0
