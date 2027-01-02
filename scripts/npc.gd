extends Node3D
## A person walking through the house. One script for everyone; `setup()` decides who:
## which sculpted body they wear (`look`: a file in models/), gait (speed, step rate, limp),
## footstep sounds, the colour their steps show in, their route, and whether the right leg
## is a wooden peg.
##
## The people (see main.gd):
##  - the father: huge, filthy, a wooden right leg, a limp: shoe thud + peg knock. His peg
##    and its steps show red.
##  - Danny, ten: thin, in soaked clothes too big for him; quick steps, light green.
##  - Ruth, sixteen: hides in a big sweater and long hair; light steps, pale blue.
##
## The joints here are the skeleton; figure.gd puts the body on it and shows it to the ears,
## the hand, the nose and the echo. Hulls round the bones are on collision layer 2: scan rays
## hit them, the player walks through.

signal stepped(world_pos: Vector3, right: bool)
signal struck(world_pos: Vector3, fist: bool) # in a fight on the floor: a fist, or a heel, hits it
signal arrived   # the end of `nav_path` was reached
signal meets(what: Node3D, at: Vector3, way: Vector3, fast: float) # they have walked into a chair

const Figure := preload("res://scripts/figure.gd")
const Arms := preload("res://scripts/arms.gd")
const Legs := preload("res://scripts/legs.gd")
const Held := preload("res://scripts/held.gd")
const Skirt := preload("res://scripts/skirt.gd")
const Clear := preload("res://scripts/clear.gd")
const Weight := preload("res://scripts/weight.gd")
const Rhythm := preload("res://scripts/rhythm.gd")

# --- who this is (set with setup() before adding to the tree) ---
var who := "person"
var peg_leg := false
var speed := 1.05
var step_interval := 0.6
var limp := 0.0         # 0 = even gait; the bad person 0.16
var pause_at_ends := 4.0
var foot_sound := "step_soft" # what their steps are (happen.gd), and how much louder than usual (dB)
var foot_db := 0.0
var peg_sound := "step_peg"
var peg_db := 0.0
var life: Node = null         # what they do when nobody told them to do anything (alive.gd)
var step_color := Color.WHITE       # tint of footstep visuals
var peg_color := Color(1.0, 0.18, 0.12)
var waypoints: Array[Vector3] = []
var look := "danny"      # the body: "father", "danny", "ruth"
var stoop := 0.0         # how far the back is bent and the head hangs forward

## What the body is doing besides walking: "" (walk / stand), "sit", "fight" (on their feet, with
## `foe`), "reach", "still" (standing dead still: no breath, no turning of the head), "kneel", or a
## fight on the floor (_floor_pose). The body takes its way there, from the pose it is in (`become`: in how many seconds).
var act := "":
	set(v):
		if v != act and visible and _t_cut > 0.05 and figure and v != "lunge":
			_remember(0.4)
		act = v
		if v == "sit":
			_walk = 0.0
			_look_down = 0.0
var step_scale := 1.0    # how loud the steps are (0 = he takes care not to be heard)
var soft := 1.0          # ...this one: a small step where they stand is not a stride
var talking := 0.0       # how open the mouth is (0..1): sound_sight sets it from the voice
var scream := 0.0        # act "lunge": how wide the jaw is torn open (0..1)
var watch: Node3D = null # who they turn their face to (whoever they talk to)
var backwards := false       # away from somebody, without taking your eyes off them
var quick := 1.0             # how fast the hands get to where `hold_at` wants them
var _glance: Node3D = null    # ...and who made a noise just now: that comes first, for a moment
var _glance_t := 0.0
var rhythm: Rhythm       # no two steps, and no two looks, are alike
var step_long := 1.0     # this step: how long it takes (and so how far it goes)
var step_short := 1.0    # ...shorter ones, before they turn a sharp corner
var _faster := 1.0       # how fast they go, for these few steps
var _swing_to := Vector2.ONE # how far the arms swing (left, right)
var _swing_k := Vector2.ONE
var _bob_to := 1.0
var _bob_k := 1.0
var drags := false       # the peg is not lifted, this time
var _gaze := Vector2.ZERO # where the face is turned (pitch, yaw), and how much of it is on
var _gaze_k := 0.0
var _lively := 0.0       # the head moves with the words
var _nods := []

## A route to follow instead of the patrol waypoints (the stalker sets it). Empty: patrol.
var nav_path := PackedVector3Array()
var pace := 1.0          # speed multiplier (the stalker hurries when he has heard you)
var _nav_i := 0

## Where their hands are, if the story says so: {right?: the place, or [the place, how] (arms.gd)}.
var hold_at := {}
var arms := Arms.new()           # how hands get to where they should be
var legs := Legs.new()           # how feet stay where they are
var clear := Clear.new()         # what keeps arms out of tables, and out of people
var weight := Weight.new()       # what the rest of them does when they set off, stop, turn
var skirt: Skirt                 # (whoever wears one)
var things: Array = []           # what they have in their hands, or on their back (held.gd)
var partner: Node3D              # whoever they are dancing with (act "dance")
var foe: Node3D                  # whoever they are fighting on the floor
var hand_to: Node3D              # whoever they are leading by the hand
var _i := 0
var _dir := 1
var _pause := 0.0
var _phase := 0.0
var in_time := Callable()        # what they dance to: where they are between one foot and the other (rad)
var _walk := 0.0 # 0 standing .. 1 walking
var _t := 0.0
var _t_cut := 0.0                # how long ago they were put here
var _last_strike := 0
var _hip_y := 0.95
var _arm_a := 0.0                # the arms: a pendulum that the walk pushes, and how fast it goes
var _arm_v := 0.0
var _arm_e := 0.0                # ...and the elbows, a little behind it
var _yaw_was := 0.0
var _turn_v := 0.0
var _go_v := Vector3.ZERO        # how they go, this moment (nobody stops or turns from one moment to the next)
var _on_the_spot := false        # they turn where they stand, and only then set off
var _ahead := 0.0                # the eyes are already where they are going to turn
var _lag := 0.0                  # how far the body still has to turn to face where they face
var _lag_v := 0.0

var figure: Figure
var hips: Node3D
var spine: Node3D
var chest: Node3D
var neck: Node3D
var head: Node3D
var jaw: Node3D
var hip_l: Node3D
var hip_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var ankle_l: Node3D
var ankle_r: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var hand_l: Node3D
var hand_r: Node3D
var joint := {}                  # name in the file -> the joint


func setup(cfg: Dictionary) -> void:
	for k in cfg:
		set(k, cfg[k])


func _ready() -> void:
	rhythm = Rhythm.new(String(name) + look)
	_nods = [Rhythm.Drift.new(rhythm, 0.42), Rhythm.Drift.new(rhythm, 0.6), Rhythm.Drift.new(rhythm, 0.75)]
	if not waypoints.is_empty():
		position = waypoints[0]
	_build_skeleton()


# --- The skeleton -------------------------------------------------------------
# Faces -Z. Their left = -X, back = +Z. The joints sit where the sculptor put the bones.

const BONES := [ # name in the file, the joint it hangs from, the variable here
	["hips", "", "hips"], ["spine", "hips", "spine"], ["chest", "spine", "chest"], ["neck", "chest", "neck"],
	["head", "neck", "head"], ["jaw", "head", "jaw"],
	["shL", "chest", "shoulder_l"], ["elL", "shL", "elbow_l"], ["haL", "elL", "hand_l"],
	["shR", "chest", "shoulder_r"], ["elR", "shR", "elbow_r"], ["haR", "elR", "hand_r"],
	["hipL", "hips", "hip_l"], ["knL", "hipL", "knee_l"], ["anL", "knL", "ankle_l"],
	["hipR", "hips", "hip_r"], ["knR", "hipR", "knee_r"], ["anR", "knR", "ankle_r"],
	# the fingers: the index, the other three together, the thumb
	["ixL1", "haL", ""], ["ixL2", "ixL1", ""], ["fiL1", "haL", ""], ["fiL2", "fiL1", ""], ["thL1", "haL", ""], ["thL2", "thL1", ""],
	["ixR1", "haR", ""], ["ixR2", "ixR1", ""], ["fiR1", "haR", ""], ["fiR2", "fiR1", ""], ["thR1", "haR", ""], ["thR2", "thR1", ""],
	["skF", "hips", ""], ["skB", "hips", ""], ["skL", "hips", ""], ["skR", "hips", ""], # a skirt (who has one)
]
const HAND := {"father": 1.09, "danny": 0.76, "ruth": 0.87, "mother": 0.92, "mara": 0.74} # how big they are (tools/gen_people.mjs)

func _build_skeleton() -> void:
	var body := Figure.load_body(look)
	var joints := []
	for i in body.bones.size():
		var b: Array = BONES[i]
		assert(body.bones[i] == b[0])
		var j := Node3D.new()
		j.name = b[0]
		var at: Transform3D = body.bind[i]
		if b[1] == "":
			add_child(j)
			j.position = at.origin
			_hip_y = at.origin.y
		else:
			joint[b[1]].add_child(j)
			var from: Transform3D = body.bind[body.bones.find(b[1])]
			j.position = from.affine_inverse() * at.origin
		joint[b[0]] = j
		joints.append(j)
		if b[2] != "":
			set(b[2], j)
	figure = _new_figure()
	add_child(figure)
	figure.wear(look, joints)
	arms.setup(self, HAND[look])
	for m: Arms.Arm in [arms.r, arms.l]:
		for n in ["ix", "fi", "th"]:
			for k in ["1", "2"]:
				m.joints.append(joint[n + ("R" if m.right else "L") + k])
	arms.tempo = {"father": 1.16, "danny": 0.92, "mara": 0.92}.get(look, 1.0)
	arms.belly = 0.3 if look == "father" else 0.0
	legs.setup(self)
	legs.landed.connect(_small_step)
	if joint.has("skF"):
		skirt = Skirt.new()
		skirt.setup(self)
	clear.setup(self)
	weight.setup(look == "father")
	_yaw_was = rotation.y


func _new_figure() -> Figure: # (you have your own: you.gd)
	return Figure.new()


## A cut: they are here now, and stand here as if they always had.
func settle() -> void:
	arms.snap()
	legs.snap()
	if skirt:
		skirt.snap()
	_t_cut = 0.0
	_yaw_was = rotation.y
	_lag = 0.0
	_lag_v = 0.0
	_walk = 0.0
	_arm_a = 0.0
	_arm_v = 0.0
	_go_v = Vector3.ZERO
	_turn_v = 0.0
	_on_the_spot = false
	weight.rests()


func _small_step(at: Vector3, right: bool) -> void:
	if step_scale > 0.02 and act != "dance": # (a dance has its own steps, on the beat)
		soft = 0.4
		stepped.emit(at, right)
		soft = 1.0


# --- What they hold -----------------------------------------------------------

## They have this from now on (how: held.gd). It comes along, and is seen when they are.
func hold(thing: Node3D, right := true, how := {}) -> Held:
	if thing.has_meta("holder"):
		thing.get_meta("holder").who.let_go(thing)
	var h := Held.new()
	h.name = "Held" + String(thing.name)
	add_child(h)
	h.take(thing, self, right, how)
	things.append(h)
	if h.in_one_hand():
		arms.keep(right, h.fingers)
	get_tree().call_group("scanner", "hand_over", h)
	get_tree().call_group("song", "paints", h._mat.live)
	return h


## They let go of it: it stays where it is, or is laid down there (from the hand to `to`, in a moment).
func let_go(thing: Node3D, to: Variant = null) -> void:
	for h: Held in things:
		if h.thing == thing:
			things.erase(h)
			if h.in_one_hand():
				arms.keep(h.right, [])
			h.leave(to)
			clear.spare(thing)
			return


func has_thing(thing: Node3D) -> bool:
	return thing != null and things.any(func(h): return h.thing == thing)


func in_hand(right: bool) -> Held:
	for h: Held in things:
		if h.right == right and h.in_one_hand():
			return h
	return null


## Where that hand has to be to take this, as it lies there: for arms.gd.
func reach_for(thing: Node3D, right := true, how := {}) -> Array:
	return Held.reach(arms, thing, right, how, global_transform)


## Where the hand has to be for this thing, which it holds, to be there (a place, or a Transform3D).
func with(thing: Node3D, right: bool, there: Variant) -> Array:
	for h: Held in things:
		if h.thing == thing:
			return h.at_place(there, right)
	return []


## From the pose they are in to another one, over `seconds`.
var _was: Array[Transform3D] = []
var _gap := []                   # what every joint had still to turn and to go, then: [Quaternion, Vector3]
var _mix := 1.0
var _mix_time := 0.4
var _drops := false               # ...their own weight does it: faster and faster, and the floor stops it
func become(what: String, seconds: float, drops := false) -> void:
	act = what
	_remember(seconds)
	_drops = drops


func _remember(seconds: float) -> void:
	_was.clear()
	_gap.clear()
	for j in figure.joints:
		_was.append(j.transform)
	_mix = 0.0
	_drops = false
	_mix_time = maxf(seconds, 0.01)


## Up from a chair, to `to`, where their feet are already: first the chest goes forward over them, then
## the knees push. Down on it: the same, the other way round. (The chair: story/stage.gd.)
var _bow := 0.0
func rise(to: Vector3, seconds: float) -> void:
	nav_path = PackedVector3Array()
	var feet := Transform3D(Basis(Vector3.UP, rotation.y).scaled(scale), to)
	become("", seconds)
	legs.plant(feet, seconds)
	_bow = 0.62 if look != "father" else 0.75
	create_tween().tween_property(self, "position", to, seconds * 0.86).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(seconds * 0.08)


func sit_down(seat: Vector3, seconds: float) -> void:
	nav_path = PackedVector3Array()
	var feet := Transform3D(Basis(Vector3.UP, rotation.y).scaled(scale), position)
	become("sit", seconds)
	legs.plant(feet, seconds)
	_bow = 0.45
	create_tween().tween_property(self, "position", seat, seconds * 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Off the ground with both feet, and down again there: the knees give before it, and after it.
var _dip := 0.0
func hop(to: Vector3, high: float) -> void:
	var tw := create_tween()
	var secs := Rhythm.leaps(high)
	tw.tween_property(self, "_dip", 0.13, 0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_dip", 0.0, 0.05)
	tw.tween_method(func(k: float): legs.air = high * 4.0 * k * (1.0 - k), 0.0, 1.0, secs)
	tw.parallel().tween_property(self, "position", to, secs)
	tw.tween_property(self, "_dip", 0.14, 0.07)
	tw.tween_property(self, "_dip", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.2 + secs, false).timeout


## How far in front of the seat the feet of somebody who sits are.
func lap() -> float:
	return knee_l.position.length() * scale.x * 0.96


## He goes down, backwards, all of him, and he does not get up: a pole that tips. Slowly at first, then
## faster and faster, and the floor stops him. He comes up a little from it, and down, and lies still. The
## knees give on the way; his arms and his head are there a moment after him. From his knees he tips over sideways.
signal hits_floor(hard: float)   # (1: all of him. Then once more, less)
var _tips := {}                  # while he falls: how far he has tipped (rad), how fast, how long he is
var _flop := 0.0                 # how far his arms and his head have fallen
var _flop_v := 0.0
var _fall := 0.0:
	set(v):
		_fall = v
		if _tips.is_empty():
			_flop = v
			_flop_v = 0.0

func fall() -> void:
	nav_path = PackedVector3Array()
	waypoints.clear()
	var kneels := act in ["pin", "hit"]
	_tips = {"a": 0.03, "v": 0.25, "long": (1.0 if kneels else 1.8) * scale.y, "round": "z" if kneels else "x", "y": position.y, "up": 0.27 if kneels else 0.24, "knocks": 0}
	if kneels:
		become("slump", 0.7)
	else:
		act = "dead"


func _falls(delta: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0 and not _tips.is_empty(): # (the same at any frame rate)
		var h := minf(left, 0.004)
		left -= h
		if _tips.knocks < 3:
			_tips.v += 1.5 * 9.8 / _tips.long * sin(_tips.a) * h
			_tips.a += _tips.v * h
			if _tips.a >= PI * 0.5:
				_tips.a = PI * 0.5
				_tips.knocks += 1
				_tips.v *= -0.15
				hits_floor.emit([1.0, 0.25, 0.0][_tips.knocks - 1])
		_fall = _tips.a / (PI * 0.5)
		_flop_v += ((_fall - _flop) * 150.0 - _flop_v * 11.0) * h
		_flop = _flop + _flop_v * h
		if _flop > 1.0: # (the floor is there for them, too)
			_flop = 1.0
			_flop_v *= -0.25
		rotation[_tips.round] = _tips.a
		position.y = _tips.y + _tips.up * (1.0 - cos(_tips.a))
		if _tips.knocks >= 3 and _flop > 0.997 and absf(_flop_v) < 0.05:
			_tips = {}
			_fall = 1.0


# --- Movement ---------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_t_cut += delta
	_bump_wait -= delta
	_crowd -= delta
	if not _tips.is_empty():
		_falls(delta)
	var moving := false
	var left := 100.0 # how far it is to where they stop
	var most := (3.0 if look == "father" else 4.4) * clampf(pace, 0.7, 1.35) # how fast a body turns (rad/s)
	# nobody is at full speed with the first step, or until the last
	var go := lerpf(0.35, 1.0, smoothstep(0.0, 1.0, _walk))
	if _pause > 0.0:
		_pause -= delta
		_on_the_spot = false
	else:
		var on_path := not nav_path.is_empty()
		if not on_path and waypoints.is_empty(): # nowhere to go: he comes to rest
			_walk = move_toward(_walk, 0.0, delta * 3.0)
			_comes_to_rest(delta)
			if act == "dance":
				_phase = in_time.call() if in_time.is_valid() else _phase + delta * 2.6
			elif _t_cut > 0.3:
				position += _room_for(delta, 0.4) + _steps_aside(delta)
			_turn_after(delta)
			_feels(delta)
			_tread(delta, false)
			_pose()
			return
		var target := nav_path[_nav_i] if on_path else waypoints[_i]
		var to := target - position # includes height: routes go up and down the stairs
		left = to.length() if (not on_path or _nav_i == nav_path.size() - 1) else 100.0
		var far := _no_further(to, delta, nav_path[-1] if on_path else target)
		if to.length() < 0.06 or far > 0:
			_stuck = 0.0
			_least = 1.0e9
			if on_path:
				_nav_i = nav_path.size() if far == 2 else _nav_i + 1
				if _nav_i >= nav_path.size():
					nav_path = PackedVector3Array()
					arrived.emit()
			else:
				_advance()
		else:
			moving = true
			go *= clampf(0.35 + left / 0.4, 0.5, 1.0) * _faster
			# a sharp corner: slower, and with shorter steps
			var bend := absf(angle_difference(rotation.y, further(0.5).basis.get_euler().y)) if _walk > 0.5 and not backwards else 0.0
			step_short = lerpf(step_short, 1.0 - 0.28 * smoothstep(0.35, 0.8, bend), 1.0 - exp(-delta * 7.0))
			go *= lerpf(1.0, step_short, 0.7)
			# they turn to where they are going, and only then do they really go
			var flat := Vector2(to.x, to.z).length()
			if flat > 0.0001:
				var off := angle_difference(rotation.y, atan2(-to.x, -to.z) + (PI if backwards else 0.0))
				if _walk < 0.2 and _go_v.length() < 0.3:
					_on_the_spot = absf(off) > (0.5 if _on_the_spot else 0.95)
				else:
					_on_the_spot = false
				_turn_v = move_toward(_turn_v, clampf(off * 7.0, -most, most), 34.0 * delta) # (nobody spins from one moment to the next)
				rotation.y += _turn_v * delta if absf(_turn_v * delta) < absf(off) else off
				go *= lerpf(0.12, 1.0, smoothstep(0.1, 0.85, cos(off)))
				# and they look there first: where they turn to now, and soon round the next corner
				var to_next := off
				if on_path and flat < 0.7 and _nav_i + 1 < nav_path.size():
					var next := nav_path[_nav_i + 1] - position
					if Vector2(next.x, next.z).length() > 0.3:
						to_next = lerp_angle(off, angle_difference(rotation.y, atan2(-next.x, -next.z) + (PI if backwards else 0.0)), smoothstep(0.7, 0.15, flat))
				_ahead = lerpf(_ahead, clampf(to_next * 0.8, -0.85, 0.85), 1.0 - exp(-delta * 9.0))
			if _on_the_spot: # (small steps, round on their heels)
				moving = false
				_into = ""
				_go_v = Vector3.ZERO
			elif _walk <= 0.0:
				legs.set_off()
			if moving:
				_go_v = _go_v.move_toward(to.normalized() * speed * pace * go, (3.6 if look == "father" else 5.2) * maxf(pace, 1.0) * delta)
			var move := _go_v * delta
			if move.length() > to.length() and move.dot(to) > 0.0:
				move = to
			var step: Vector3 = _past_them(move) + _makes_way(delta) + _room_for(delta, 1.0)
			position += step
			_into_chairs(step, delta)
			_along_things(step, delta)

	_walk = move_toward(_walk, 1.0 if moving else 0.0, delta * 3.0)
	if not moving and not _on_the_spot:
		_turn_v = 0.0
		_comes_to_rest(delta)
	if moving:
		# Limp: the half of the stride spent on the right leg (sin < 0) goes a little faster.
		var hurry := 1.0 + limp * maxf(0.0, -sin(_phase))
		_phase += delta * PI / step_interval * hurry / (step_long * lerpf(1.0, step_short, 0.6)) * maxf(_go_v.length() / speed, 0.3 * pace) * (-1.0 if backwards else 1.0)
		# a footfall at each peak of the stride
		var strike := int(floor((_phase - PI * 0.5) / PI))
		if strike != _last_strike:
			_last_strike = strike
			var right := sin(_phase) < 0.0
			_next_step(right)
			var foot: Vector3 = (legs.r if right else legs.l).at
			var at := Vector3(foot.x, global_position.y, foot.z)
			if step_scale > 0.02:
				stepped.emit(at, right) # (main.gd: heard, seen and felt)
	_turn_after(delta)
	_feels(delta)
	_tread(delta, moving, left)
	_pose()


## Every step is a little different from the last one, and more like it than like any other.
func _next_step(right: bool) -> void:
	var uneven := 0.062 if look in ["danny", "mara"] else (0.045 if look == "father" else 0.037)
	if pace < 0.7 or pace > 1.6: # (who is careful, or in a hurry)
		uneven *= 1.15
	step_long = 1.0 + uneven * rhythm.next("step")
	_faster = 1.0 + uneven * 0.35 * rhythm.next("speed", 0.8)
	_swing_to = Vector2(1.0 + 0.14 * rhythm.next("left arm"), 1.0 + 0.14 * rhythm.next("right arm"))
	_bob_to = 1.0 + 0.16 * rhythm.next("bob")
	if peg_leg and not right: # (the next one is the peg)
		drags = rhythm.between(0.0, 1.0) < 0.12
		if drags:
			step_long += 0.07


## They are there; the last bit of it their own weight does.
func _comes_to_rest(delta: float) -> void:
	_on_the_spot = false
	_ahead = lerpf(_ahead, 0.0, 1.0 - exp(-delta * 5.0))
	if _go_v == Vector3.ZERO:
		return
	if act != "" or _t_cut < 0.1 or _go_v.length() < 0.03:
		_go_v = Vector3.ZERO
		return
	_go_v = _go_v.move_toward(Vector3.ZERO, (3.6 if look == "father" else 5.2) * maxf(pace, 1.0) * delta)
	position += _go_v * delta
	_along_things(_go_v * delta, delta)


## What their weight does to the rest of them.
func _feels(delta: float) -> void:
	if act in FLOOR_ACTS or act in SEATED or act == "dead" or _t_cut < 0.06:
		weight.rests()
		return
	weight.step(delta, global_basis.orthonormalized().inverse() * _go_v, _turn_v, _go_v.y)


## Somebody walks into them: they give, and look who it was.
signal bumped(at: Vector3, hard: float) # (that was you)
var _bump_wait := 0.0

func pushed(way: Vector3, how: float, by: Node3D = null) -> void:
	weight.push(global_basis.orthonormalized().inverse() * way, how)
	if by and _glance_t <= 0.0 and act in ON_THEIR_FEET:
		glance(by, 1.3)


func _tread(delta: float, moving: bool, left := 100.0) -> void:
	if act in SEATED and legs.rooted > 0.0:
		legs.tread(delta, false)
	elif act in FLOOR_ACTS or act in SEATED: # (not on their feet: they will stand where they get up)
		legs.snap()
	else:
		legs.tread(delta, moving, left)


## Where the body really is and faces: while they turn, it has not got there yet.
func frame() -> Transform3D:
	return global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, _lag), Vector3.ZERO)


## Whoever is told to face somewhere faces it at once; their body takes its time: the head is there
## first, then the shoulders, and the feet follow.
func turn_to(yaw: float) -> void:
	var by := angle_difference(rotation.y, yaw)
	rotation.y = yaw
	_yaw_was = yaw
	if act not in SEATED:
		_keep_facing(by)
		hips.rotation.y -= by # (they have their pose for this frame already)
		if absf(by) > 0.25 and _walk < 0.1 and _lag_v == 0.0:
			_answers = rhythm.between(0.1, 0.24) # (the face goes first)


## What is above the feet has not turned yet: not the body, not the arms, not the pose they come from.
func _keep_facing(by: float) -> void:
	_lag = wrapf(_lag - by, -PI, PI)
	arms.lag = _lag
	if _mix < 1.0 and not _was.is_empty():
		var i: int = figure.joints.find(hips)
		var back := Quaternion(Vector3.UP, -by)
		_was[i] = Transform3D(Basis(back), Vector3.ZERO) * (_was[i] as Transform3D)
		if not _gap.is_empty():
			_gap[i] = [(back * (_gap[i][0] as Quaternion) * back.inverse()).normalized(), back * (_gap[i][1] as Vector3)]


var _answers := 0.0
func _turn_after(delta: float) -> void:
	_answers -= delta
	var by := angle_difference(_yaw_was, rotation.y)
	_yaw_was = rotation.y
	if absf(by) > maxf(0.06, 11.0 * delta) and act not in SEATED:
		_keep_facing(by)
	var most := 3.4 if look == "father" else 4.6
	var dt := minf(delta, 0.05)
	_lag_v = move_toward(_lag_v, clampf(-_lag * 4.5, -most, most) if _answers <= 0.0 or _walk > 0.1 else 0.0, 24.0 * dt)
	_lag += _lag_v * dt
	if absf(_lag) < 0.002 and absf(_lag_v) < 0.02:
		_lag = 0.0
		_lag_v = 0.0


## Their hips come down by this much; the knees take it, and the seat goes back.
func squat(by: float) -> void:
	hips.position.y -= by
	hips.position.z += by * 0.38
	hips.rotation.x -= by * 0.9


## The walk, or how they stand (breathing, slowly looking around), and then what they are doing.
func _pose() -> void:
	var delta := get_process_delta_time()
	var w := _walk
	var s := sin(_phase)
	var c := cos(_phase)
	var fat := look == "father"
	for j in [knee_l, knee_r, ankle_l, ankle_r, jaw, hip_l, hip_r]:
		j.rotation = Vector3.ZERO

	# The weight goes over the leg that stands (left: c < 0), the other side of the hips hangs a
	# little, and what the hips turn the shoulders turn back. Over the peg all of him lurches.
	var on_peg := maxf(0.0, c) if peg_leg else 0.0
	hips.position = Vector3(w * c * (0.045 if fat else 0.02), _hip_y * (0.992 - 0.022 * w) - 0.02 * w * on_peg, 0.0)
	_bob_k = lerpf(_bob_k, _bob_to, 1.0 - exp(-delta * 7.0))
	hips.position.y -= w * _bob_k * legs.dip() * (0.5 - 0.5 * cos(2.0 * _phase - 0.25)) # (lowest when a heel comes down)
	hips.rotation = Vector3(0.0, _lag - 0.09 * w * s, 0.065 * w * c)
	var on: Vector2 = weight.lean
	hips.position.z += on.x * 0.09 * _hip_y
	spine.rotation = Vector3(-0.045 * w - on.x * 0.6, 0.15 * w * s - _lag * 0.12, -0.05 * w * c - 0.1 * w * on_peg - on.y * 0.6)
	chest.rotation = Vector3(-stoop * 0.5 - on.x * 0.4, -_lag * 0.12, -on.y * 0.4)

	# The arms swing against the legs: two pendulums, so they swing on when the legs stop. The
	# elbows are never straight, and come a little after the shoulders.
	var swing := (0.2 + 0.16 * minf(pace * speed, 2.0)) * w * s * (0.7 if fat else 1.0)
	var dt := minf(delta, 0.033)
	_arm_v += ((swing - _arm_a) * 230.0 - _arm_v * 13.0 - _lag_v * 6.0) * dt
	_arm_a += _arm_v * dt
	_arm_e = lerpf(_arm_e, _arm_a, 1.0 - exp(-delta * 9.0))
	var run := clampf((pace * speed - 1.9) / 1.2, 0.0, 1.0) * w
	var out := 0.42 if fat else 0.17 # his belly is in the way of his arms
	var bend := 0.34 + 0.12 * w + 0.85 * run
	_swing_k = _swing_k.lerp(_swing_to, 1.0 - exp(-delta * 5.0))
	shoulder_l.rotation = Vector3(-_arm_a * _swing_k.x - 0.06 - 0.25 * run + weight.arms, 0.0, -out)
	shoulder_r.rotation = Vector3(_arm_a * _swing_k.y - 0.06 - 0.25 * run + weight.arms, 0.0, out)
	elbow_l.rotation = Vector3(bend + maxf(-0.18, -_arm_e * 0.85), 0.0, out - 0.1)
	elbow_r.rotation = Vector3(bend + maxf(-0.18, _arm_e * 0.85), 0.0, 0.1 - out)
	hand_l.rotation = Vector3(0.0, -0.25, 0.0)
	hand_r.rotation = Vector3(0.0, 0.25, 0.0)

	# head: steady while walking; standing, it looks here, rests, and looks there
	_looks_about(delta)
	var face := Vector3(0.02 * w + stoop * 0.35 + on.x * 0.7 + (1.0 - w) * _roam.x, (1.0 - w) * (1.0 - minf(absf(_ahead) * 3.0, 1.0)) * _roam.y + _ahead, on.y * 0.7)
	var mouth := talking * 0.38
	var rate := 1.5 if fat else 2.0 # (he wheezes)
	figure.breath = sin(_t * rate) * (1.0 if act != "still" or fat else 0.0)
	match act:
		"sit":
			_sits(delta)
			hips.position.y = _seat
			for h in [hip_l, hip_r]:
				h.rotation = Vector3(PI * 0.5 - _slope, 0, 0.1 if h == hip_r else -0.1)
			knee_l.rotation.x = _slope - PI * 0.5
			knee_r.rotation.x = (_slope - PI * 0.5) * (0.64 if peg_leg else 1.0)
			ankle_l.rotation.x = -_dangle
			ankle_r.rotation.x = -_dangle
			shoulder_l.rotation = Vector3(0.6, 0, -out * 0.8)
			shoulder_r.rotation = Vector3(0.6, 0, out * 0.8)
			elbow_l.rotation = Vector3(1.0, 0, 0.35)
			elbow_r.rotation = Vector3(1.0, 0, -0.35)
			spine.rotation.x = -0.08
			face = Vector3(-0.26 + 0.3 * _roam.x, 0.22 * _roam.y, 0) # looking down at the plate
		"swing":
			hips.position.y = 0.55
			var kick := sin(_t * 2.15 + 0.6)
			for h in [hip_l, hip_r]:
				h.rotation = Vector3(PI * 0.45 + 0.12 * kick, 0, 0.07 if h == hip_r else -0.07)
			knee_l.rotation.x = -PI * 0.38 + 0.4 * kick
			knee_r.rotation.x = -PI * 0.38 + 0.36 * kick
			spine.rotation.x = 0.1
			face = Vector3(-0.3, 0.1 * sin(_t * 0.3), 0) # he looks at his shoes
		"dance": # from one foot to the other, and the shoulders answer
			hips.position.x = 0.045 * s
			hips.position.y -= 0.018 * (1.0 - absf(s))
			hips.rotation.z = 0.075 * s
			spine.rotation = Vector3(-0.03, 0.1 * s - _lag * 0.12, -0.13 * s)
			face = Vector3(0.06, 0.0, 0.1 * s)
		"still":
			spine.rotation.x = 0.0
			face = Vector3(-0.1, 0.0, 0.3) # his head on one side: listening
			mouth = maxf(mouth, 0.07)
		"dead":
			var k := smoothstep(0.0, 0.45, _fall)
			hips.position.y = lerpf(_hip_y, _hip_y * 0.62, k)
			for h in [hip_l, hip_r]:
				h.rotation = Vector3(0.9 * k, 0, 0.25 * k * (1.0 if h == hip_r else -1.0))
			knee_l.rotation.x = -1.5 * k
			knee_r.rotation.x = -0.9 * k
			spine.rotation.x = -0.35 * k * (1.0 - _fall)
			shoulder_l.rotation = Vector3(0.5 * k, 0, -out - 0.9 * _flop)
			shoulder_r.rotation = Vector3(0.9 * k * (1.0 - _flop), 0, out + 0.6 * _flop)
			face = Vector3(-0.45 * k * (1.0 - _flop) + 0.25 * _flop, 0.0, 0.45 * k * _flop)
			mouth = 0.3
			figure.breath = 0.0
			if writhe > 0.0:
				var a := sin(_t * 3.1) * writhe
				var b := sin(_t * 4.7 + 1.3) * writhe
				shoulder_l.rotation += Vector3(0.45 * a, 0, -0.3 * b)
				shoulder_r.rotation += Vector3(0.4 * b, 0, 0.3 * a)
				elbow_l.rotation = Vector3(0.6 + 0.5 * b, 0, 0)
				elbow_r.rotation = Vector3(0.6 - 0.5 * a, 0, 0)
				knee_l.rotation.x += 0.22 * b
				face += Vector3(0.12 * a, 0.28 * b, 0.1 * a)
		"reach":
			shoulder_l.rotation = Vector3(1.35, 0.25, 0.0)
			shoulder_r.rotation = Vector3(1.5, -0.25, 0.0)
			elbow_l.rotation = Vector3(0.25, 0, 0)
			elbow_r.rotation = Vector3(0.15, 0, 0)
			hand_r.rotation.x = 0.5
			hand_l.rotation.x = 0.4
			spine.rotation.x = -0.12
			face = Vector3(-0.12, 0, 0.12)
			mouth = maxf(mouth, 0.12)
			if is_instance_valid(watch): # one hand is already there, right in front of your face; the other is coming
				var here := watch.global_transform
				var at_you := here.origin
				arms.want(true, here * Vector3(-0.1, -0.2, -0.46), {"out": 0.7, "grip": "open", "stay": true, "palm": at_you - here * Vector3(-0.1, -0.2, -0.46), "aim": Vector3(0, 1, 0)})
				arms.want(false, here * Vector3(0.34, -0.24, -0.62), {"out": 0.7, "grip": "cup", "stay": true, "palm": at_you - here * Vector3(0.34, -0.24, -0.62), "aim": Vector3(0, 1, 0)})
		"lunge": # he has you: both hands, and the face comes down with the mouth as wide as it goes
			var j := sin(_t * 47.0) * 0.5 + sin(_t * 71.0) * 0.5
			spine.rotation = Vector3(-0.3, 0.0, 0.03 * j)
			chest.rotation.x = -stoop * 0.5 - 0.25
			shoulder_l.rotation = Vector3(1.25, 0.55, -0.35)
			shoulder_r.rotation = Vector3(1.25, -0.55, 0.35)
			elbow_l.rotation = Vector3(0.75, 0, 0.25)
			elbow_r.rotation = Vector3(0.75, 0, -0.25)
			hand_l.rotation.x = 0.7
			hand_r.rotation.x = 0.7
			face = Vector3(0.05 * j, 0.03 * j, 0.09 * sin(_t * 31.0))
			mouth = 0.62 * scream
		"hand": # a hand held out to you
			arms.want(true, global_transform * Vector3(0.07, _hip_y * 1.06, -0.24 - _hip_y * 0.24), {"grip": "open", "tip": arms.palm(true), "palm": Vector3.UP, "aim": -global_basis.z})
			face = Vector3(-0.15, 0, 0)
		"fight": # on their feet, and neither gives way: he has her by the arms, she pushes him off with all she has
			if fat:
				_fight_t += delta
			var clock: float = _fight_t if fat or not is_instance_valid(foe) else foe._fight_t
			var gains := (0.6 * sin(clock * 3.1) + 0.4 * sin(clock * 5.3 + 1.0)) * (1.0 if fat else -1.0) # now he does, now she does
			var j := 0.5 * sin(_t * 8.3) + 0.5 * sin(_t * 13.7)
			hips.position += Vector3(0.0, -0.04, 0.03 - 0.05 * gains)
			spine.rotation = Vector3(-0.2 - 0.07 * gains, 0.12 * sin(clock * 2.3) - _lag * 0.12, 0.04 * j)
			chest.rotation.x -= 0.1
			face = Vector3(0.1 * j, 0.0, 0.08 * j)
			mouth = maxf(mouth, 0.15 + 0.08 * j)
			figure.breath = sin(_t * 5.2) * 1.4
			if is_instance_valid(foe):
				var from_them: Vector3 = ((global_position - foe.global_position) * Vector3(1, 0, 1)).normalized()
				for right in [true, false]:
					if fat:
						var up: Vector3 = (foe.shoulder_l if right else foe.shoulder_r).global_position
						var down: Vector3 = (foe.elbow_l if right else foe.elbow_r).global_position
						arms.want(right, up.lerp(down, 0.5), {"glue": true, "grip": 0.036, "tip": arms.fist(right, 0.034), "palm": global_basis.x * (-1.0 if right else 1.0), "out": 0.6, "stay": true})
					else: # both palms on his chest; and one of them goes for his face
						var at_him: Vector3 = foe.chest.global_position + from_them * 0.24 + global_basis.x * (0.13 if right else -0.13)
						if right:
							at_him = at_him.lerp(foe.head.global_position + from_them * 0.12, smoothstep(0.2, 0.8, sin(clock * 2.1)))
						arms.want(right, at_him, {"glue": true, "grip": "open", "tip": arms.palm(right), "palm": -from_them, "aim": Vector3.UP, "out": 0.6, "stay": true})
	var low := act in FLOOR_ACTS
	if low:
		var f := _floor_pose(delta)
		face = Vector3(f.x, f.y, f.z)
		mouth = maxf(mouth, f.w)
	if is_instance_valid(hand_to): # they have you by the hand
		var arm := hand_to.global_position + Vector3(0, 0.74, 0)
		var behind := smoothstep(-0.05, 0.25, to_local(arm).z) # (then the elbow goes out, and not into their back)
		var at := to_local(arm + (shoulder_r.global_position - arm).normalized() * 0.1)
		at.x = lerpf(at.x, maxf(at.x, 0.3), behind) # (beside them: your hand comes to theirs)
		at.z = minf(at.z, 0.26)
		arms.want(true, to_global(at), {"out": lerpf(0.2, 1.1, behind), "grip": 0.022, "tip": arms.fist(true, 0.02), "stay": true})
	if life:
		life.pose(delta)
		face += life.face
		mouth = maxf(mouth, life.jaw())
	if act == "dance" and is_instance_valid(partner): # both hands in both of theirs
		var mid := (global_position + partner.global_position) * 0.5 + Vector3(0, 0.8 + 0.03 * sin(_phase * 2.0), 0)
		for right in [true, false]:
			arms.want(right, mid + global_basis.x * (0.2 if right else -0.2), {"out": 0.7, "grip": 0.02, "tip": arms.fist(right, 0.015), "stay": true})
	for right in hold_at:
		if hold_at[right] is Array and hold_at[right][1] is Dictionary:
			arms.want(right, hold_at[right][0], hold_at[right][1])
		else:
			arms.want(right, hold_at[right])
	for h: Held in things: # what is too big for a hand goes its own way, and the hands with it
		h.lead(delta)
	arms.lag = 0.0 if low else _lag
	if not low:
		arms.brace(delta)
		if _dip > 0.001:
			squat(_dip * _hip_y)
		hips.position.y += legs.air
		if act not in SEATED:
			hips.position.y = minf(hips.position.y, legs.room())
			legs.solve()
		face = _turned(face)
	neck.rotation = face * 0.4
	head.rotation = face * 0.6
	jaw.rotation.x = -maxf(mouth, 0.0)
	arms.solve(delta)
	if _mix < 1.0:
		_mix = minf(1.0, _mix + delta / _mix_time)
		var k := _mix * _mix if _drops else smoothstep(0.0, 1.0, _mix)
		_goes_over(1.0 - k)
		if legs.rooted > 0.0:
			var over := sin(PI * minf(_mix * 1.15, 1.0))
			spine.rotation.x -= _bow * over * 0.75
			chest.rotation.x -= _bow * over * 0.25
			head.rotation.x += _bow * over * 0.45 # (the eyes stay up)
			legs.solve()
	clear.go(delta)
	for h: Held in things:
		h.place(delta)
	if skirt:
		skirt.move(delta)
		figure._mat.live.set_shader_parameter("hem", skirt.hem)


## From what they did into what they do: they do it already, and what was missing at the beginning gets less.
## (Not halfway between the two: with an arm that moves, the shortest way from one to the other changes sides.)
func _goes_over(left: float) -> void:
	var first := _gap.is_empty()
	for i in _was.size():
		var j: Node3D = figure.joints[i]
		var now := j.basis.get_rotation_quaternion()
		if first:
			var gap := (_was[i].basis.get_rotation_quaternion() * now.inverse()).normalized()
			_gap.append([-gap if gap.w < 0.0 else gap, _was[i].origin - j.position])
		j.transform = Transform3D(Basis((Quaternion.IDENTITY.slerp(_gap[i][0], left) * now).normalized()), j.position + (_gap[i][1] as Vector3) * left)


# --- On a chair ---------------------------------------------------------------
# What they sit on carries them, as high as it is, and their feet are on the floor if they get down to it.
const SQUEEZE := 0.03            # so far flesh gives
var _seat := 0.57                # how high the hips are
var _slope := 0.1                # how far the thighs go down to the knees
var _dangle := 0.0               # ...and the toes, where the floor is too far away
var _sat := Vector3(0.57, 0.1, 0.0) # the same, as it was measured last
var _look_down := 0.0            # until that is done again

func _sits(delta: float) -> void:
	_look_down -= delta
	if _look_down <= 0.0:
		_look_down = 0.3
		_measure_seat()
	var k := 1.0 if _t_cut < 0.4 else 1.0 - exp(-delta * 7.0)
	_seat = lerpf(_seat, _sat.x, k)
	_slope = lerpf(_slope, _sat.y, k)
	_dangle = lerpf(_dangle, _sat.z, k)


func _measure_seat() -> void:
	var up := scale.y
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.95 * up, 0), global_position + Vector3(0, 0.15 * up, 0), 0b1)
	for h: Held in things:
		if h.thing is CollisionObject3D:
			q.exclude = q.exclude + [h.thing.get_rid()]
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(q)
	if hit.is_empty(): # (on their way there)
		_look_down = 0.0
		return
	var flesh: Clear.Flesh.Tube = Clear.Flesh.tube(figure, 0)
	var thigh: Clear.Flesh.Tube = Clear.Flesh.tube(figure, figure.body.bones.find("hipL"))
	var low := maxf(-flesh.y0, thigh.at[Clear.Flesh.SLICES * 2 + 3] - hip_l.position.y if thigh else 0.0)
	_sat.x = (hit.position.y - global_position.y) / up + low - SQUEEZE
	if _t_cut < 0.3: # (the chair may only just have been put here too)
		_look_down = 0.0
	var long := knee_l.position.length()
	var knee := ankle_l.position.length() + legs.l.sole
	q.from = global_transform * Vector3(0, 0.3, -long * 1.05)
	q.to = q.from - Vector3(0, 0.7, 0) * up
	hit = space.intersect_ray(q)
	var ground: float = (hit.position.y - global_position.y) / up if hit else 0.0
	var fall: float = _sat.x + hip_l.position.y - (ground if ground < 0.2 else 0.0) - knee
	_sat.y = asin(clampf(fall / long, -0.1, 0.21))
	_sat.z = clampf((fall / long - 0.24) * 2.0, 0.0, 0.5)


# --- A fight on the floor -----------------------------------------------------
# "down": she lies on her back and fights him off. "pin": he kneels on the floor beside her head
# and holds her down, and beats with his fist. One clock (his) for both, so that her arm goes up
# when his does. Then "hit" (a knife in the back), "slump" (tipping over), "lying" (she gets her
# breath), "kneel".

const FLOOR_ACTS := ["pin", "down", "hit", "slump", "lying", "kneel"]
var choke := 0.0                 # (him, "pin") 0: he beats her .. 1: both his hands are on her throat
var weak := 0.0                  # (her, "down") 0: she fights .. 1: nothing of her moves any more
var writhe := 0.0                # ("dead") he is not: it hurts
var _kick_t := 0.0
const SEATED := ["sit", "swing", "dead"] # their legs are not what carries them
const BLOWS := [1.5, 3.1, 5.2]   # when his fist comes down (seconds)...
const ROUND := 6.4               # ...and round again
var _fight_t := 0.0
var _fist_was := 0.0
var _heel_was := [0.0, 0.0]
var _cover := 0.0                # her arm over her face (0..1)


## His fist: 0 = on the floor beside her head, 1 = drawn back as far as it goes.
static func _fist(t: float) -> float:
	for b in BLOWS:
		var left := fposmod(b - t, ROUND) # until that blow
		if left < 0.16:
			return 1.0 - pow(1.0 - left / 0.16, 1.5)
		if left < 0.75:
			return smoothstep(0.0, 1.0, (0.75 - left) / 0.42)
	return 0.0


## Returns how the face is turned and, in w, how open the mouth is.
func _floor_pose(delta: float) -> Vector4:
	var j := sin(_t * 8.3) * 0.5 + sin(_t * 13.7) * 0.5 # the strain of it
	var ground := global_position.y
	var against := is_instance_valid(foe)
	figure.breath = sin(_t * 5.2) * 1.4
	match act:
		"pin":
			_fight_t += delta
			var up := _fist(_fight_t) * (1.0 - choke)
			_kneel(0.82 - 0.3 * up + 0.02 * j + 0.05 * choke)
			spine.rotation = Vector3(-0.45 + 0.25 * up - 0.12 * choke, -0.3 * up, 0.04 * j)
			chest.rotation = Vector3(-stoop * 0.5 - 0.3 + 0.1 * up - 0.08 * choke, -0.2 * up, 0.03 * j)
			if not against:
				return Vector4.ZERO
			var ahead := -global_basis.z
			var beside: Vector3 = Vector3(foe.head.global_position.x, ground + 0.1, foe.head.global_position.z) - ahead * 0.2
			var drawn := shoulder_r.global_position + Vector3(0, 0.44, 0) + global_basis.x * 0.16 - ahead * 0.08
			var right_to := beside.lerp(drawn, up)
			var left_to: Vector3 = foe.hand_l.global_position + Vector3(0.01 * j, 0.07, 0)
			if choke > 0.0: # both of them, on her throat
				var throat: Vector3 = foe.head.global_position.lerp(foe.chest.global_position, 0.34) + Vector3(0, 0.03, 0)
				right_to = right_to.lerp(throat + global_basis.x * 0.045, choke)
				left_to = left_to.lerp(throat - global_basis.x * 0.045, choke)
			var closed := choke > 0.5
			var right_how := {"out": 0.8, "glue": true, "grip": "fist"}
			if closed:
				right_how.merge({"grip": 0.05, "palm": Vector3.DOWN}, true)
			arms.want(true, right_to, right_how)
			arms.want(false, left_to, {"out": 0.7, "glue": true, "grip": 0.05 if closed else 0.03, "palm": Vector3.DOWN})
			if up < 0.02 and _fist_was >= 0.02 and not closed:
				struck.emit(Vector3(beside.x, ground, beside.z), true)
			_fist_was = up
			var f := _face_at(foe.head.global_position)
			return Vector4(f.x, f.y, 0.06 * j, 0.22 + 0.1 * j + 0.14 * up)
		"down":
			var choked: float = foe.choke if against and foe.act == "pin" else 0.0
			var up := _fist(foe._fight_t) * (1.0 - choked) if against and foe.act == "pin" else 0.0
			var alive := 1.0 - weak
			_kick_t += delta * (0.35 + 0.65 * alive)
			figure.breath *= alive
			_cover = move_toward(_cover, 1.0 if up > 0.2 else 0.0, delta * (7.0 if up > 0.2 else 2.0))
			_lie((0.2 * sin(_t * 3.9) + 0.1 * sin(_t * 7.1)) * alive)
			spine.rotation = Vector3(-0.08 - 0.18 * maxf(0.0, sin(_t * 2.3)) * alive, 0.2 * sin(_t * 4.7) * alive, 0.07 * j * alive)
			chest.rotation = Vector3(-0.06, 0.12 * sin(_t * 5.9) * alive, 0)
			for right in [false, true]: # her heels: one, the other, never in time
				var lift := pow(maxf(0.0, sin(_kick_t * (5.3 if right else 4.1) + (0.0 if right else 1.9))), 2.0) * alive
				_leg(right, 0.25 + 0.7 * lift, -0.5 - 1.15 * lift)
				if lift < 0.03 and _heel_was[int(right)] >= 0.03 and alive > 0.2:
					var heel := (ankle_r if right else ankle_l).global_position
					struck.emit(Vector3(heel.x, ground, heel.z), false)
				_heel_was[int(right)] = lift
			if not against:
				return Vector4.ZERO
			var him: Vector3 = foe.head.global_position
			var to_feet := -global_basis.z
			var push := him + (chest.global_position - him).normalized() * 0.14 # her hand in his face
			var guard := head.global_position + Vector3(0, 0.2, 0) - to_feet * 0.08
			var right_to := push.lerp(guard, smoothstep(0.0, 1.0, _cover)) + Vector3(j, 0.0, -j) * 0.012
			var held := shoulder_l.global_position + to_feet * 0.17 - global_basis.x * 0.2 # and the one he has
			var left_to := Vector3(held.x + 0.01 * j, ground + 0.08, held.z)
			if choked > 0.0: # her hands on his wrists, until they let go and lie
				var slack := smoothstep(0.55, 0.9, weak)
				var flat := chest.global_position + global_basis.x * 0.24
				flat.y = ground + 0.04
				right_to = right_to.lerp((foe.hand_r.global_position + Vector3(0, 0.02, 0)).lerp(flat, slack), choked)
				left_to = left_to.lerp((foe.hand_l.global_position + Vector3(0, 0.02, 0)).lerp(flat - global_basis.x * 0.48, slack), choked)
			arms.want(true, right_to, {"out": 0.6, "glue": true, "grip": "open" if choked < 0.5 else 0.02, "palm": Vector3.UP})
			arms.want(false, left_to, {"out": 0.6, "glue": true, "grip": "fist" if j > -0.2 and choked < 0.5 else "cup"})
			var f := _face_at(him)
			return Vector4(f.x, f.y - 0.75 * _cover, 0.1 * j * alive, (0.2 + 0.14 * j + 0.2 * choked) * alive)
		"hit": # he stops. He does not understand yet
			_kneel(-0.04)
			spine.rotation = Vector3(0.12, 0, 0)
			chest.rotation = Vector3(0.1, 0, 0)
			shoulder_l.rotation = Vector3(-0.35, 0, -0.8)
			shoulder_r.rotation = Vector3(-0.3, 0, 0.8)
			elbow_l.rotation = Vector3(1.0, 0, 0.3)
			elbow_r.rotation = Vector3(1.0, 0, -0.3)
			figure.breath = 0.0
			return Vector4(0.35, 0, 0.1, 0.5)
		"slump":
			_kneel(0.3 * _fall)
			spine.rotation = Vector3(-0.3 * _fall, 0, 0)
			chest.rotation = Vector3(-0.2 * _fall, 0, 0)
			shoulder_l.rotation = Vector3(0.7 * _fall, 0, -0.25)
			shoulder_r.rotation = Vector3(1.0 * _fall, 0, 0.12)
			elbow_l.rotation = Vector3(0.5, 0, 0)
			elbow_r.rotation = Vector3(0.6, 0, 0)
			figure.breath = 0.0
			return Vector4(-0.25 * _flop, 0, 0.35 * _flop, 0.3)
		"lying":
			_lie(0.0)
			spine.rotation = Vector3(-0.04, 0, 0)
			_leg(false, 0.7, -1.35)
			_leg(true, 0.14, -0.3)
			arms.want(true, chest.global_position + Vector3(0, 0.17, 0), {"out": 0.8, "palm": Vector3.DOWN})
			var f := _face_at(foe.head.global_position) if against else Vector3.ZERO
			return Vector4(f.x, f.y, 0, 0.12)
	_kneel(0.12) # "kneel"
	spine.rotation = Vector3(-0.16, 0, 0)
	chest.rotation = Vector3(-0.1, 0, 0)
	shoulder_l.rotation = Vector3(0.4, 0, -0.14)
	shoulder_r.rotation = Vector3(0.4, 0, 0.14)
	elbow_l.rotation = Vector3(0.5, 0, 0)
	elbow_r.rotation = Vector3(0.5, 0, 0)
	return Vector4(-0.3, 0, 0, 0.1)


## Down on the knees, the body leaning forward by `lean`.
func _kneel(lean: float) -> void:
	hips.position = Vector3(0, knee_l.position.length() - hip_l.position.y + 0.07, 0)
	hips.rotation = Vector3(-lean, 0, 0)
	for right in [false, true]:
		_leg(right, lean, -PI * 0.5)
		(hip_r if right else hip_l).rotation.z = 0.16 if right else -0.16
		(ankle_r if right else ankle_l).rotation.x = -1.2


## Flat on the back, head behind, rolled by `roll`.
func _lie(roll: float) -> void:
	hips.position = Vector3(0, 0.12, 0)
	hips.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, roll)


func _leg(right: bool, thigh: float, knee: float) -> void:
	(hip_r if right else hip_l).rotation = Vector3(thigh, 0, 0)
	(knee_r if right else knee_l).rotation.x = knee
	(ankle_r if right else ankle_l).rotation.x = -0.3


## How the neck has to turn for the face to look at this place, as far as a neck goes.
func _face_at(at: Vector3) -> Vector3:
	var to := (chest.global_basis.orthonormalized().inverse() * (at - head.global_position)).normalized()
	return Vector3(clampf(asin(clampf(to.y, -1.0, 1.0)), -1.0, 0.9), clampf(atan2(-to.x, -to.z), -1.2, 1.2), 0)


## They heard something there: they look, for a moment.
func glance(at: Node3D, seconds: float) -> void:
	_glance = at
	_glance_t = seconds + 0.25 # (it takes them a moment: `_turned`)


## Whoever begins to say something looks away for a moment: then the words come, and then the eyes.
func looks_away() -> void:
	if is_instance_valid(watch) and _gaze_k > 0.5:
		_avert = rhythm.between(0.5, 1.1)
		_avert_to = Vector3(rhythm.between(0.35, 0.65) * (1.0 if rhythm.between(-1.0, 1.0) > 0.0 else -1.0), rhythm.between(-0.3, 0.05), 0.0)


## Nobody's head sweeps to and fro: it looks at something, rests there, and looks at something else.
var _roam := Vector2.ZERO
var _roam_from := Vector2.ZERO
var _roam_to := Vector2.ZERO
var _roam_k := 1.0
var _roam_rest := 0.0

func _looks_about(delta: float) -> void:
	if _roam_k < 1.0:
		_roam_k = minf(1.0, _roam_k + delta / (0.2 + 0.45 * absf(_roam_to.y - _roam_from.y)))
		_roam = _roam_from.lerp(_roam_to, Rhythm.quick(_roam_k))
		return
	_roam_rest -= delta
	if _roam_rest > 0.0:
		return
	_roam_rest = rhythm.between(0.7, 3.5) if rhythm.between(0.0, 1.0) < 0.75 else rhythm.between(4.0, 9.0) # (now and then they just stand there)
	_roam_from = _roam
	_roam_to = Vector2(0.05 * rhythm.next("up", 0.2), clampf(0.34 * rhythm.next("about", 0.1), -0.7, 0.7))
	_roam_k = 0.0


## Which way their neck turns to look at this (pitch, yaw), as they stand now.
func _way_to(at: Vector3) -> Vector2:
	var inv := global_transform.affine_inverse()
	var to := inv * at - inv * head.global_position
	var yaw := atan2(-to.x, -to.z)
	if absf(yaw) > 2.4 and yaw * _gaze.y < 0.0: # (right behind them: not over the one shoulder and then the other)
		yaw = -yaw
	var want := Vector2(atan2(to.y, Vector2(to.x, to.z).length()) - spine.rotation.x - chest.rotation.x, yaw)
	want.y -= _lag * 0.76 # (the body has not turned there yet: the face has)
	return want.clamp(Vector2(-0.95, -1.1), Vector2(0.9, 1.1))


var _sees: Node3D                # who they look at, now that they have noticed
var _notices: Node3D             # ...and who they are only just about to look at
var _notice_t := 0.0
var _avert := 0.0
var _avert_to := Vector3.ZERO
var _look_from := Vector3.ZERO   # a look goes from this place to that one,
var _look_to := Vector3.ZERO
var _look_k := 1.0               # so much of it is done
var _look_t := 0.3
var _look_rest := 0.0            # ...and then the head is still for so long

## It takes people a moment until they look.
func _who_they_see(now: Node3D, delta: float) -> Node3D:
	if act == "lunge" or _t_cut < 0.06:
		_sees = now
		_notices = now
		return now
	if not is_instance_valid(_sees):
		_sees = null
	if now != _notices:
		_notices = now
		_notice_t = rhythm.between(0.15, 0.4)
	_notice_t -= delta
	if _notice_t <= 0.0:
		_sees = now
	return _sees


## The face turns to `watch`, as far as a neck goes, and nods along with what they say.
func _turned(face: Vector3) -> Vector3:
	var delta := get_process_delta_time()
	_glance_t -= delta
	var watch := _who_they_see(_glance if _glance_t > 0.0 and is_instance_valid(_glance) and act != "lunge" else (self.watch if is_instance_valid(self.watch) else null), delta)
	_gaze_k = move_toward(_gaze_k, 1.0 if is_instance_valid(watch) else 0.0, delta * 2.2)
	_lively = move_toward(_lively, 1.0 if talking > 0.12 else 0.0, delta * (4.0 if talking > 0.12 else 1.2))
	if is_instance_valid(watch) and act == "lunge":
		_gaze_k = 1.0
	if is_instance_valid(watch):
		var at := watch.global_position
		_avert -= delta
		if _avert > 0.0:
			var off := at - head.global_position
			at += (off.cross(Vector3.UP).normalized() * _avert_to.x + Vector3(0, _avert_to.y, 0)) * off.length()
		if _gaze_k <= 0.05 or act == "lunge":
			_look_from = at
			_look_to = at
			_look_k = 1.0
			_look_rest = 0.25
			_gaze = _way_to(at)
		else: # in quick moves with rests between them: also after somebody who walks
			if _look_k < 1.0:
				_look_k = minf(1.0, _look_k + delta / _look_t)
				if _look_k >= 1.0:
					_look_rest = rhythm.between(0.27, 0.5)
			else:
				_look_rest -= delta
				var far := _way_to(_look_to).distance_to(_way_to(at))
				if _look_rest <= 0.0 and far > 0.1:
					_look_from = _look_to
					_look_to = at
					_look_k = 0.0
					_look_t = 0.17 + 0.24 * far
			_gaze = _gaze.lerp(_way_to(_look_from).lerp(_way_to(_look_to), Rhythm.quick(_look_k)), 1.0 - exp(-delta * 22.0))
	var k := smoothstep(0.0, 1.0, _gaze_k)
	face = face.lerp(Vector3(_gaze.x, _gaze.y, face.z), k)
	return face + Vector3(0.075 * _nods[0].step(delta) - 0.07 * talking, 0.085 * _nods[1].step(delta), 0.07 * _nods[2].step(delta)) * _lively


## Walk this route now (world points), instead of the patrol.
func follow(path: PackedVector3Array) -> void:
	if path.is_empty() or nav_path.is_empty() or path[-1].distance_to(nav_path[-1]) > 0.5:
		_least = 1.0e9
		_stuck = 0.0
	nav_path = _round_corners(path)
	_nav_i = 0
	_pause = 0.0


## Nobody walks to the very corner and turns there: they are on their way round it before that. (Not on the stairs.)
func _round_corners(path: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var was := position
	for i in path.size():
		var at := path[i]
		var a := was - at
		var b := path[i + 1] - at if i + 1 < path.size() else Vector3.ZERO
		was = at
		var r := minf(0.3, minf(a.length(), b.length()) * 0.45)
		var bend := a.normalized().dot(b.normalized()) # (-1: straight on, 1: back the way they came)
		if r < 0.1 or absf(a.y) > 0.02 or absf(b.y) > 0.02 or bend < -0.94 or bend > 0.2:
			out.append(at)
			continue
		var from := at + a.normalized() * r
		var to := at + b.normalized() * r
		for k in [0.0, 0.33, 0.67, 1.0]:
			out.append(from.lerp(at, k).lerp(at.lerp(to, k), k))
	return out


## Where they will stand when they are this much further on their way, and face.
func further(far: float) -> Transform3D:
	var way := nav_path if not nav_path.is_empty() else PackedVector3Array([waypoints[_i]] if _i < waypoints.size() else [])
	var i := _nav_i if not nav_path.is_empty() else 0
	var at := position
	var face := rotation.y
	while i < way.size() and far > 0.0:
		var on := way[i] - at
		var long := on.length()
		if Vector2(on.x, on.z).length() > 0.03:
			face = atan2(-on.x, -on.z) + (PI if backwards else 0.0)
		at = way[i] if long <= far else at + on * (far / long)
		far -= long
		i += 1
	return Transform3D(Basis(Vector3.UP, rotation.y + clampf(angle_difference(rotation.y, face), -0.8, 0.8)).scaled(scale), at)


## Somebody is coming towards them, or stands in their way: each goes a little to their own right.
var _aside := 0.0
## Nobody stands in anybody: whoever is on his feet and has somebody else's belly in his own gives way, and
## who walks into somebody gives way more than who stands there (`share`).
const WIDE := {"father": 0.3, "danny": 0.125, "ruth": 0.145, "mother": 0.14, "mara": 0.12}
const ON_THEIR_FEET := ["", "still", "hand", "fight"]

const NEARLY := 0.06             # (m) so much before they touch they begin to give way

## Whoever they touch now, or nearly: [who, the way out, how deep they are in each other (less than 0: not yet)].
func _touching() -> Array:
	var found := []
	if act not in ON_THEIR_FEET:
		return found
	for o: Node3D in get_tree().get_nodes_in_group("bodies"):
		if o == self or o.global_position.distance_squared_to(global_position) > 0.8 or not o.is_visible_in_tree():
			continue
		var there := o.global_position
		var wide := 0.13 # (you)
		if "chest" in o and "act" in o:
			if o.act in FLOOR_ACTS or o.act == "dead":
				continue
			there = o.chest.global_position
			wide = WIDE.get(o.look, 0.13) * o.scale.x
		var off := (chest.global_position - there) * Vector3(1, 0, 1)
		var need: float = WIDE.get(look, 0.13) * scale.x + wide - off.length()
		if need > -NEARLY:
			found.append([o, off.normalized() if off.length() > 0.02 else global_basis.x.normalized(), need])
	return found


## Nobody walks into anybody: what is left of their step goes past them, on the side where they are already.
func _past_them(move: Vector3) -> Vector3:
	for t in _touching():
		var way: Vector3 = t[1]
		var into := -move.dot(way)
		if into > 0.0:
			var past := Vector3.UP.cross(way)
			if past.dot(move) < 0.0:
				past = -past
			move += (way + past * 0.7) * into * minf(1.0 + t[2] / NEARLY, 1.0)
	return move


func _room_for(delta: float, share: float) -> Vector3:
	var out := Vector3.ZERO
	for t in _touching():
		var o: Node3D = t[0]
		var way: Vector3 = t[1]
		if "wants" in o: # (you. You stop just before you are in them, so this is where you walk into somebody)
			var hard: float = (o.wants as Vector3).dot(way)
			if hard > 0.6 and t[2] > -NEARLY * 0.6:
				if _bump_wait <= 0.0:
					pushed(way, clampf(hard * 0.4, 0.3, 1.0), o)
					bumped.emit(chest.global_position - way * WIDE.get(look, 0.13) * scale.x, hard)
				_bump_wait = 0.8 # (whoever goes on pushing bumps into them once)
		if t[2] <= 0.0:
			continue
		out += way * t[2]
	if out == Vector3.ZERO:
		return out
	_crowd = 0.25
	out = (out * share * minf(1.0, delta * 9.0)).limit_length(1.1 * delta)
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 0.6, 0) + out.normalized() * 0.3, 1)
	for h: Held in things:
		if h.thing is CollisionObject3D:
			q.exclude = q.exclude + [h.thing.get_rid()]
	return out if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else Vector3.ZERO # (not into the wall)


var _asked := 0.0                # so long (s) you have been trying to get by

## You want to go where they stand: after a moment they step aside, on the side where they are already, or where
## there is room. He does not: nobody pushes him.
func _steps_aside(delta: float) -> Vector3:
	var you: Node3D = null
	var way := Vector3.ZERO
	if look != "father" and hold_at.is_empty():
		for t in _touching():
			if "wants" in t[0] and (t[0].wants as Vector3).dot(t[1]) > 0.35:
				you = t[0]
				way = t[1]
	_asked = minf(_asked + delta, 1.0) if you else maxf(_asked - delta, 0.0)
	if you == null or _asked < 0.35:
		return Vector3.ZERO
	var side := (you.wants as Vector3).normalized().cross(Vector3.UP)
	if side.dot(way) < 0.0:
		side = -side
	if not _free_there(side):
		side = -side
		if not _free_there(side):
			return Vector3.ZERO
	_crowd = 0.25
	return (side + way * 0.35).normalized() * 0.6 * smoothstep(0.35, 0.7, _asked) * delta


## Room for one more step that way?
func _free_there(way: Vector3) -> bool:
	var from := global_position + Vector3(0, 0.35, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + way * (0.24 + WIDE.get(look, 0.13) * scale.x), 1)
	q.exclude = get_tree().get_nodes_in_group("bodies").filter(func(o): return o is CollisionObject3D).map(func(o): return o.get_rid())
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


var _crowd := 0.0                # (> 0: somebody is as close to them as people get)

## Nobody walks through a chair. If they do not go round it, it gives way, and that is heard. (`own`: the one
## they are on their way to, or have just got up from.)
var own: Node3D

func _into_chairs(step: Vector3, delta: float) -> void:
	if step.length() < 0.0001 or act not in ON_THEIR_FEET:
		return
	var wide: float = WIDE.get(look, 0.13) * scale.x * 0.8
	for c: Node3D in get_tree().get_nodes_in_group("chairs"):
		var off := global_position - c.global_position
		if c == own or absf(off.y) > 0.5 or absf(off.x) + absf(off.z) > 1.0:
			continue
		var turned := c.global_basis.orthonormalized()
		var here := turned.inverse() * (off * Vector3(1, 0, 1))
		var edge := Vector3(clampf(here.x, -0.22, 0.22), 0, clampf(here.z, -0.22, 0.22))
		var way := (turned * (edge - here) if here.distance_to(edge) > 0.01 else step).normalized()
		var deep := wide - here.distance_to(edge)
		if deep <= 0.0:
			continue
		if way.dot(step) > -0.3 * step.length(): # it goes ahead of them, and they round it
			meets.emit(c, c.global_position + turned * edge + Vector3(0, 0.3, 0), way, clampf(step.dot(way) / delta + deep * 7.0, 0.35, 2.4))
		var by := -way * minf(deep * 0.5, 1.3 * delta)
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 0.6, 0) - way * (wide + 0.06), 1, [(c as CollisionObject3D).get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty(): # (not into the wall)
			position += by


## Nor does anybody walk through a table, or a wall: they go along it, to where they were going. (A scene says
## where somebody goes, not what is in between.)
signal blocked(by: String, there: bool)    # they cannot get any further (`there`: near enough)
var _core: CylinderShape3D
var _into := ""                  # what they are up against
var _least := 1.0e9              # how near they have come to where they go now...
var _stuck := 0.0                # ...and so long (s) they have not come any nearer
var _through := 0.0              # nothing may stop a scene: so long they go as if nothing were there

func _along_things(step: Vector3, delta: float) -> void:
	_into = ""
	_through -= delta
	if _through > 0.0 or act not in ON_THEIR_FEET or absf(step.y) > 0.3 * step.length():
		return
	if _core == null:
		_core = CylinderShape3D.new()
		_core.radius = WIDE.get(look, 0.13) * (0.66 if look == "father" else 0.9) * scale.x
		_core.height = 0.85 * scale.x
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _core
	q.collision_mask = 0b1
	q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.34 * scale.x + _core.height * 0.5, 0))
	var not_these: Array[RID] = []
	for o in get_tree().get_nodes_in_group("bodies"): # (you)
		if o is CollisionObject3D:
			not_these.append(o.get_rid())
	var mine := []
	for k in hold_at:
		if hold_at[k][0] is Array:
			mine.append(hold_at[k][0][0])
	q.exclude = not_these
	var space := get_world_3d().direct_space_state
	var found := false
	for hit in space.intersect_shape(q, 12):
		var n: Node = hit.collider
		while n and n != get_tree().current_scene:
			if n.is_in_group("chairs") or n.is_in_group("grabbable") or n.has_meta("door") or n.has_meta("holder") or n.has_meta("hide") or n in mine or String(n.name).contains("Wardrobe"):
				not_these.append(hit.rid)
				if n.is_in_group("grabbable") and not n.has_meta("holder") and n.global_position.y < global_position.y + 0.25: # (what leans there falls over)
					meets.emit(n, global_position + Vector3(0, 0.4, 0), step.normalized(), 0.6)
				break
			n = n.get_parent()
		if n == null or n == get_tree().current_scene:
			found = true
			_into = String(hit.collider.name)
	if not found:
		return
	q.exclude = not_these
	var out := Vector3.ZERO
	var pts := space.collide_shape(q, 8)
	for i in range(0, pts.size() - 1, 2):
		var by := (pts[i + 1] - pts[i]) * Vector3(1, 0, 1)
		if by.length() > out.length():
			out = by
	position += out.limit_length(step.length() + 0.5 * delta)


## They cannot get any nearer. If they are as good as there, that will do (2). If somebody stands just where they
## have to go by, it will do as well, and they go on from here (1). If not, they go through it after all.
func _no_further(to: Vector3, delta: float, end: Vector3) -> int:
	if to.length() < _least - 0.004:
		_least = to.length()
		_stuck = 0.0
		return 0
	if to.length() > _least + 1.0: # (another place)
		_least = to.length()
	_stuck += delta if _into != "" or _crowd > 0.0 else 0.0
	if _stuck > 0.25 and end.distance_to(position) < (0.42 if _into != "" else 0.5):
		if _into != "":
			blocked.emit(_into, true)
		return 2
	if _stuck > 0.25 and _crowd > 0.0 and to.length() < 0.6:
		return 1
	if _stuck > 0.9 and _into != "":
		blocked.emit(_into, false)
		_stuck = 0.0
		_through = 1.0
	return 0


func _makes_way(delta: float) -> Vector3:
	var ahead := -global_basis.z.normalized()
	var right := global_basis.x.normalized()
	var want := 0.0
	var goal := nav_path[-1] if not nav_path.is_empty() else global_position
	for o: Node3D in get_tree().get_nodes_in_group("bodies"): # (you are one of them)
		if o == self or not o.is_visible_in_tree() or o.global_position.y < -5.0 or ("act" in o and (o in [foe, partner, hand_to] or self in [o.foe, o.partner, o.hand_to])):
			continue
		var to: Vector3 = o.global_position - global_position
		if absf(to.y) > 1.0 or (goal.distance_to(o.global_position) < 0.95 and goal.distance_to(global_position) < to.length() + 0.25): # (it is them they are going to)
			continue
		var far := to.dot(ahead)
		var off := to.dot(right)
		if far > -0.1 and far < 1.1 and absf(off) < 0.44: # two who meet both keep to the right. Round somebody who stands they go the short way
			var meet: bool = "nav_path" in o and not o.nav_path.is_empty() and ahead.dot(o.global_basis.z) > 0.3
			var side := 1.0 if meet or off <= 0.0 else -1.0
			var need := (0.44 + side * off) * smoothstep(1.1, 0.5, far)
			if need > absf(want):
				want = need * side
	_aside = move_toward(_aside, clampf(want * 2.4, -0.7, 0.7), delta * 3.0)
	if absf(_aside) < 0.01:
		return Vector3.ZERO
	var by := right * _aside * delta
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 0.6, 0) + right * 0.34 * signf(_aside), 1)
	return by if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else Vector3.ZERO # (not into the wall)


func _advance() -> void:
	var next := _i + _dir
	if next < 0 or next >= waypoints.size():
		_dir = -_dir
		_pause = pause_at_ends
		next = _i + _dir
	_i = next


## The colour a footstep shows in: the peg's knock is red, everything else the person's colour.
func step_tint(right: bool) -> Color:
	return peg_color if right and peg_leg else step_color
