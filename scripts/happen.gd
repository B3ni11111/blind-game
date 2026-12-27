extends Node3D
## The one law of this house: whatever happens, happens somewhere, and is as loud as it is.
## Through whatever is in between, that much of it reaches you, and exactly that much you see:
## the thing that made it, the light it throws on what is round it for as long as it sounds,
## the ring where it met the floor. And if you did it, the father may have heard it too.
##
## Everything short goes through `happen`: a fork on a plate, a step, a door, a mug you let go
## of, a drop of water. (What never stops, the fridge or the rain, is a source in
## sound_sight.gd.) A kind has a few recordings, so nothing sounds twice the same:
## audio/<kind>.wav, or audio/<kind>_1.wav, _2.wav and so on.

const SoundSight := preload("res://scripts/sound_sight.gd")
const PLAYERS := 22
const AFTERGLOW := 5.0           # how fast the light of a sound dies away once it is over
const GRAVITY := 9.8

## kind -> [how loud it is (dB), up to how far away it is that loud (m), how far it lights the room (m)]
const KINDS := {
	# feet
	"step_own": [-19.0, 1.2, 0.0], "step_bad": [-1.0, 1.2, 1.4], "step_peg": [1.0, 1.2, 1.4],
	"step_wet": [-7.0, 1.2, 1.1], "step_soft": [-10.0, 1.2, 1.1], "creak": [-11.0, 1.2, 1.4],
	"step_drag": [-13.0, 1.2, 1.0], "step_out": [-10.0, 1.2, 1.3],
	# at the table
	"fork": [-14.0, 1.2, 0.55], "scrape": [-19.0, 1.2, 0.5], "cup": [-11.0, 1.2, 0.8], "slurp": [-13.0, 1.2, 0.7],
	"chop": [5.0, 2.6, 5.0], "log": [-3.0, 1.8, 1.6], "splash": [2.0, 2.6, 3.0], "coin": [-7.0, 2.0, 1.4], "coin_flip": [-9.0, 1.6, 0.9],
	"chalk": [-11.0, 1.8, 1.1], "giggle": [-9.0, 1.6, 1.3], "class_laugh": [3.0, 3.0, 5.5], "fart": [-3.0, 1.8, 1.7], "fart_small": [-9.0, 1.6, 1.0],
	"flare": [-6.0, 2.2, 0.0], "match": [-9.0, 1.4, 1.3], "slap": [3.0, 2.4, 2.6],
	"pour": [-9.0, 1.4, 1.1], "tock": [3.0, 2.6, 0.0], # (tock: he clicks)
	"gulp": [-17.0, 1.2, 0.6], "chair_creak": [-13.0, 1.2, 0.9], "chair_scrape": [0.0, 2.4, 2.2], "plate_smash": [6.0, 2.6, 6.5],
	"slam": [7.0, 2.6, 7.0], "burp": [-5.0, 1.4, 1.2],
	# a body
	"cloth": [-15.0, 1.2, 0.7], "scratch": [-17.0, 1.2, 0.5], "sniff": [-14.0, 1.2, 0.6], "bump": [-12.0, 1.2, 0.9],
	"gasp": [-12.0, 1.0, 0.6], "body_fall": [4.0, 2.6, 5.0], "stab": [2.0, 2.0, 1.2], "pain": [2.0, 2.6, 3.0],
	# doors
	"door_open": [-6.0, 2.0, 2.4], "door_close": [-3.0, 2.0, 2.8], "door_creak": [0.0, 2.4, 3.0], "door_locked": [-3.0, 2.0, 1.8],
	"unlock": [0.0, 2.2, 1.5], "knock": [-1.0, 2.0, 2.0], "locker_knock": [-3.0, 2.0, 2.0], "locker": [-2.0, 2.2, 2.6], "wardrobe": [-6.0, 2.0, 1.8],
	# things
	"phone_lift": [-9.0, 1.4, 0.8], "hum_ruth": [-7.0, 1.6, 0.8], "hum_back": [-7.0, 1.6, 0.8], "hum_last": [-7.0, 1.6, 0.8], "flick": [-20.0, 1.0, 0.35], "sleeve": [-13.0, 1.2, 0.6], "needle_down": [-8.0, 1.2, 0.7], "needle_off": [4.0, 2.4, 3.0],
	"keys_jingle": [-4.0, 2.6, 1.6], "power_cut": [3.0, 2.6, 5.0], "swing": [-3.0, 3.0, 2.0],
	"land_mug": [0.0, 1.8, 1.8], "land_glass": [0.0, 1.8, 1.8], "land_metal": [3.0, 2.0, 2.2], "land_keys": [0.0, 1.8, 1.6],
	"land_plastic": [-4.0, 1.6, 1.4], "land_soft": [-10.0, 1.4, 1.0], "land_ball": [-5.0, 1.6, 1.4],
	# water
	"drop": [-19.0, 1.0, 0.6],
}

## What things are made of, by how they land: [recording, how much they bounce, how far he hears it (m)]
const STUFF := {
	"mug": ["land_mug", 0.22, 9.0], "glass": ["land_glass", 0.25, 10.0], "metal": ["land_metal", 0.3, 12.0],
	"wood": ["log", 0.12, 8.0], "coin": ["coin", 0.42, 13.0],
	"plate": ["plate_smash", 0.0, 14.0], "keys": ["land_keys", 0.08, 9.0], "plastic": ["land_plastic", 0.38, 6.0], "soft": ["land_soft", 0.05, 3.0], "ball": ["land_ball", 0.72, 6.0],
}

var sound_sight: SoundSight
var live: Control
var his_ears := Callable()       # (where, how far it carries): stalker.gd

var _players: Array[AudioStreamPlayer3D] = []
var _now: Array = []             # what is sounding: {p, id, env, light, seen, level, parts, tint, wait}
var _flying: Array = []          # {thing, v, spin, stuff, whose, t}
var _takes := {}                 # kind -> its recordings
var _last := {}                  # kind -> which one was heard last
var _id := 0


func _ready() -> void:
	for i in PLAYERS:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
		add_child(p)
		_players.append(p)


## Something happens at `at`. `how`:
##   db      louder or softer than this kind usually is        parts   what made it (it shows)
##   tint    the colour it shows in                            ring    "soft" / "hard": it met the floor
##   floor   the floor carries it to other storeys (steps)     behind  background noise: `hush` takes it
##   noise   how far it carries to his ears (m), if you made it          pitch
## Returns how well you saw it (0..1).
func happen(kind: String, at: Vector3, how := {}) -> float:
	var k: Array = KINDS[kind]
	var take := _take(kind)
	if how.has("noise") and his_ears.is_valid():
		his_ears.call(at, float(how.noise))
	if take == null:
		return 0.0
	var on_floor: bool = how.get("floor", false)
	var db: float = k[0] + float(how.get("db", 0.0))
	var occ: float = sound_sight.step_occlusion(at) if on_floor else sound_sight.occlusion(at)
	if how.get("behind", false):
		occ *= 1.0 - sound_sight.hush
	var reach := SoundSight.HEAR_RANGE if db < 1.0 else 26.0
	var seen := SoundSight.visibility(sound_sight.loudness_at(db, k[1], at, reach) * occ)
	var p := _free_player()
	_id += 1
	p.set_meta("id", _id)
	p.stream = take
	p.unit_size = k[1]
	p.max_distance = reach
	p.pitch_scale = float(how.get("pitch", 1.0)) * randf_range(0.95, 1.05)
	p.volume_db = db + linear_to_db(maxf(occ, 0.0001))
	# open air: clear. Through a floor: dull, but a knock still carries. Through a wall: muffled.
	p.attenuation_filter_cutoff_hz = 20500.0 if occ > 0.9 else (1800.0 if on_floor and occ > 0.15 else lerpf(450.0, 9000.0, sqrt(occ)))
	p.global_position = at
	p.play()
	var tint: Color = how.get("tint", Color.WHITE)
	if how.has("ring"):
		live.add_ripple(at, how.ring == "hard", tint, maxf(seen, 0.3 if on_floor and occ > 0.01 else 0.0))
	if seen > 0.02:
		var light := [0.0, at, k[2]]
		sound_sight.events.append(light)
		_now.append({"p": p, "id": _id, "env": SoundSight.loudness_of(take), "light": light, "seen": seen, "level": 0.0,
			"parts": how.get("parts", []), "tint": tint, "wait": 0.0})
	return seen


## One of the recordings of this kind, not the one you heard last.
func _take(kind: String) -> AudioStream:
	if not _takes.has(kind):
		var all: Array[AudioStream] = []
		for f in ["%s.wav" % kind] + range(1, 9).map(func(i): return "%s_%d.wav" % [kind, i]):
			if ResourceLoader.exists("res://audio/" + f):
				all.append(load("res://audio/" + f))
		_takes[kind] = all
		if all.is_empty():
			push_warning("no recording of: " + kind)
	var takes: Array[AudioStream] = _takes[kind]
	if takes.is_empty():
		return null
	var i := randi() % takes.size()
	if takes.size() > 1 and i == int(_last.get(kind, -1)):
		i = (i + 1) % takes.size()
	_last[kind] = i
	return takes[i]


func _free_player() -> AudioStreamPlayer3D:
	var oldest := _players[0]
	for p in _players:
		if not p.playing:
			return p
		if p.get_meta("id", 0) < oldest.get_meta("id", 0):
			oldest = p
	return oldest


func _process(delta: float) -> void:
	for s in _now: # the light follows the sound, moment by moment
		var on: bool = s.p.playing and s.p.get_meta("id") == s.id
		var e := SoundSight.loud_at(s.env, s.p.get_playback_position()) if on else 0.0
		s.level = maxf(e, s.level * exp(-delta * AFTERGLOW))
		s.light[0] = s.level * s.seen
		s.wait -= delta
		if e > 0.42 and s.wait <= 0.0 and not s.parts.is_empty():
			s.wait = 0.15
			sound_sight.flash(s.parts.filter(func(n): return is_instance_valid(n)), s.seen * (0.5 + 0.5 * e), s.tint)
		if not on and s.level < 0.02:
			sound_sight.events.erase(s.light)
			s.id = -1
	_now = _now.filter(func(s): return s.id != -1)


# --- Things that fall ---------------------------------------------------------

## Lets go of a thing, with this speed: it flies, hits, bounces and comes to rest on whatever
## is under it, and every knock on the way is as loud as it is hard. `yours`: he may hear it.
func let_go(thing: Node3D, v: Vector3, stuff: String, yours := true) -> void:
	thing.set("collision_layer", 0)
	var spin := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * (1.5 + v.length() * 1.6)
	_flying.append({"thing": thing, "v": v, "spin": spin, "stuff": stuff, "yours": yours, "t": 0.0})


func _physics_process(delta: float) -> void:
	for f in _flying:
		if is_instance_valid(f.thing):
			_fly(f, delta)
		else:
			f.t = 1.0e9
	_flying = _flying.filter(func(f): return f.t < 1.0e8)


func _fly(f: Dictionary, delta: float) -> void:
	var o: Node3D = f.thing
	f.t += delta
	f.v += Vector3.DOWN * GRAVITY * delta
	var step: Vector3 = f.v * delta
	if f.yours and f.t < 0.2: # (it has only just left your fingers. In the air nothing can be heard of it, or seen)
		live.touch(o, 0.12)
	var q := PhysicsRayQueryParameters3D.create(o.global_position, o.global_position + step + step.normalized() * 0.03, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		o.global_position += step
		o.global_rotation += f.spin * delta
		if f.t > 6.0: # out of the world: never let a thing be lost
			_rest(f, sound_sight.listener_body.global_position + Vector3(0, 0.02, 0))
		return
	var n: Vector3 = hit.normal
	var hard: float = -f.v.dot(n)
	var s: Array = STUFF[f.stuff]
	o.global_position = hit.position + n * 0.02
	var how := {"db": clampf(20.0 * log(maxf(hard, 0.05) / 4.5) / log(10.0), -26.0, 3.0), "parts": [o]}
	if n.y > 0.7:
		how["ring"] = "soft"
	if f.yours:
		how["noise"] = s[2] * clampf(hard / 4.5, 0.25, 1.3)
	if f.stuff == "plate": # it does not bounce
		happen(s[0], hit.position, {"parts": [o]})
		live.add_chips(hit.position, n, 30)
		o.visible = false
		o.global_position = Vector3(0, -30, 0)
		f.t = 1.0e9
		return
	if hard > 0.35:
		happen(s[0], hit.position, how)
	f.v = (f.v + n * hard) * 0.55 + n * hard * float(s[1])
	f.spin *= 0.5
	if n.y > 0.7 and (hard * float(s[1]) < 0.5 or f.t > 3.0):
		_rest(f, hit.position)


func _rest(f: Dictionary, at: Vector3) -> void:
	var o: Node3D = f.thing
	o.global_position = at + Vector3(0, float(o.get_meta("half_height", 0.02)), 0)
	o.global_rotation = Vector3(0, o.global_rotation.y, 0)
	o.set("collision_layer", 1)
	f.t = 1.0e9
