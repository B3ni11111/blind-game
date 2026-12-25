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

const Figure := preload("res://scripts/figure.gd")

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

## What the body is doing besides walking: "" (walk / stand), "sit", "fight", "reach", "still"
## (standing dead still: no breath, no turning of the head), "kneel", or a fight on the floor
## (_floor_pose). It changes at once; `become` lets the body take its way there.
var act := "":
	set(v):
		act = v
		if v == "sit":
			_walk = 0.0
var step_scale := 1.0    # how loud the steps are (0 = he takes care not to be heard)
var talking := 0.0       # how open the mouth is (0..1): sound_sight sets it from the voice
var scream := 0.0        # act "lunge": how wide the jaw is torn open (0..1)
var watch: Node3D = null # who they turn their face to (whoever they talk to)
var backwards := false       # away from somebody, without taking your eyes off them
var quick := 1.0             # how fast the hands get to where `hold_at` wants them
var _glance: Node3D = null    # ...and who made a noise just now: that comes first, for a moment
var _glance_t := 0.0
var _gaze := Vector2.ZERO # where the face is turned (pitch, yaw), and how much of it is on
var _gaze_k := 0.0
var _lively := 0.0       # the head moves with the words

## A route to follow instead of the patrol waypoints (the stalker sets it). Empty: patrol.
var nav_path := PackedVector3Array()
var pace := 1.0          # speed multiplier (the stalker hurries when he has heard you)
var _nav_i := 0

## Where their hands are, if the story says so: {right?: the place}. They get there in a moment.
var hold_at := {}
var _held := {true: [0.0, Vector3.ZERO], false: [0.0, Vector3.ZERO]}
var partner: Node3D              # whoever they are dancing with (act "dance")
var foe: Node3D                  # whoever they are fighting on the floor
var hand_to: Node3D              # whoever they are leading by the hand
var _i := 0
var _dir := 1
var _pause := 0.0
var _phase := 0.0
var _walk := 0.0 # 0 standing .. 1 walking
var _t := 0.0
var _last_strike := 0
var _hip_y := 0.95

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


func setup(cfg: Dictionary) -> void:
	for k in cfg:
		set(k, cfg[k])


func _ready() -> void:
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
]

func _build_skeleton() -> void:
	var body := Figure.load_body(look)
	var made := {}
	var joints := []
	for i in BONES.size():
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
			made[b[1]].add_child(j)
			var from: Transform3D = body.bind[body.bones.find(b[1])]
			j.position = from.affine_inverse() * at.origin
		made[b[0]] = j
		joints.append(j)
		set(b[2], j)
	figure = Figure.new()
	add_child(figure)
	figure.wear(look, joints)


## From the pose they are in to another one, over `seconds`.
var _was: Array[Transform3D] = []
var _mix := 1.0
var _mix_time := 0.4
func become(what: String, seconds: float) -> void:
	_was.clear()
	for j in figure.joints:
		_was.append(j.transform)
	_mix = 0.0
	_mix_time = maxf(seconds, 0.01)
	act = what


## He goes down: the knees first, then backwards, all of him, and he does not get up. From his
## knees he tips over sideways.
var _fall := 0.0
func fall() -> void:
	nav_path = PackedVector3Array()
	waypoints.clear()
	var tw := create_tween().set_parallel()
	if act in ["pin", "hit"]:
		become("slump", 0.7)
		tw.tween_property(self, "_fall", 1.0, 1.3)
		tw.tween_property(self, "rotation:z", PI * 0.5, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.45)
		tw.tween_property(self, "position:y", position.y + 0.27, 0.75).set_delay(0.45)
		return
	act = "dead"
	tw.tween_property(self, "_fall", 1.0, 1.15)
	tw.tween_property(self, "rotation:x", PI * 0.5, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.5)
	tw.tween_property(self, "position:y", position.y + 0.24, 0.6).set_delay(0.5)


# --- Movement ---------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var moving := false
	if _pause > 0.0:
		_pause -= delta
	else:
		var on_path := not nav_path.is_empty()
		if not on_path and waypoints.is_empty(): # nowhere to go: he comes to rest
			_walk = move_toward(_walk, 0.32 if act == "dance" else 0.0, delta * 3.0)
			if act == "dance":
				_phase += delta * 2.6
			_pose()
			return
		var target := nav_path[_nav_i] if on_path else waypoints[_i]
		var to := target - position # includes height: routes go up and down the stairs
		if to.length() < 0.06:
			if on_path:
				_nav_i += 1
				if _nav_i >= nav_path.size():
					nav_path = PackedVector3Array()
					arrived.emit()
			else:
				_advance()
		else:
			moving = true
			var move := to.normalized() * speed * pace * delta
			if move.length() > to.length():
				move = to
			position += move
			# turn smoothly toward the walking direction
			if Vector2(move.x, move.z).length() > 0.0001:
				var want := atan2(-move.x, -move.z) + (PI if backwards else 0.0)
				rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 6.0))

	_walk = move_toward(_walk, 1.0 if moving else 0.0, delta * 3.0)
	if moving:
		# Limp: the half of the stride spent on the right leg (sin < 0) goes a little faster.
		var hurry := 1.0 + limp * maxf(0.0, -sin(_phase))
		_phase += delta * PI / step_interval * hurry * pace * (-1.0 if backwards else 1.0)
		# a footfall at each peak of the stride
		var strike := int(floor((_phase - PI * 0.5) / PI))
		if strike != _last_strike:
			_last_strike = strike
			var right := sin(_phase) < 0.0
			var foot := (ankle_r if right else ankle_l).global_position
			var at := Vector3(foot.x, global_position.y, foot.z)
			if step_scale > 0.02:
				stepped.emit(at, right) # (main.gd: heard, seen and felt)
	_pose()


## Walk cycle blended with an idle stance (breathing, slowly looking around).
func _pose() -> void:
	var w := _walk
	var s := sin(_phase)
	var c := cos(_phase)
	var fat := look == "father"
	for j in [knee_l, knee_r, ankle_l, ankle_r, jaw]:
		j.rotation = Vector3.ZERO
	hips.position.z = 0.0

	# the body dips and lurches over the peg while standing on it
	var dip := 1.0 if peg_leg else 0.3
	var on_peg := maxf(0.0, -s) * dip
	hips.position.y = _hip_y + w * (0.022 * absf(c) - 0.015 - 0.026 * on_peg)
	hips.position.x = w * s * (-0.035 if fat else -0.012) # weight goes from foot to foot
	hips.rotation = Vector3(0.0, w * 0.09 * s, w * 0.04 * dip * minf(0.0, s))
	spine.rotation = Vector3(-0.05 * w, -w * 0.12 * s, -w * 0.1 * on_peg)
	chest.rotation = Vector3(-stoop * 0.5, 0.0, 0.0)

	# legs: hip swing, knee bends while the leg swings forward, foot stays roughly level
	var hl := 0.45 * s * w
	var hr := -0.45 * s * w
	var kl := -(0.06 + 0.75 * maxf(0.0, c)) * w
	var kr := -(0.06 + 0.75 * maxf(0.0, -c)) * w
	hip_l.rotation = Vector3(hl, 0.0, 0.0)
	hip_r.rotation = Vector3(hr, 0.0, 0.0)
	if peg_leg:
		# the peg knee barely bends; the leg swings stiffly and a little outward instead
		kr = -(0.03 + 0.18 * maxf(0.0, -c)) * w
		hip_r.rotation = Vector3(hr * 0.9, 0.0, 0.09 * maxf(0.0, -c) * w)
	else:
		ankle_r.rotation.x = -(hr + kr) * 0.7
	knee_l.rotation.x = kl
	knee_r.rotation.x = kr
	ankle_l.rotation.x = -(hl + kl) * 0.7

	# arms swing opposite to the legs, elbows slightly bent, hanging a little outward
	var out := 0.42 if fat else 0.17 # his belly is in the way of his arms
	shoulder_l.rotation = Vector3(-0.38 * s * w + 0.03, 0.0, -out)
	shoulder_r.rotation = Vector3(0.38 * s * w + 0.03, 0.0, out)
	elbow_l.rotation = Vector3(0.2 + 0.25 * maxf(0.0, -s) * w, 0.0, out - 0.1)
	elbow_r.rotation = Vector3(0.2 + 0.25 * maxf(0.0, s) * w, 0.0, 0.1 - out)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO

	# head: steady while walking, slowly turns to look around while standing
	var face := Vector3(0.02 * w + stoop * 0.35, (1.0 - w) * 0.7 * sin(_t * 0.35), 0.0)
	var mouth := talking * 0.38
	var rate := 1.5 if fat else 2.0 # (he wheezes)
	figure.breath = sin(_t * rate) * (1.0 if act != "still" or fat else 0.0)
	match act:
		"sit":
			hips.position.y = {"father": 0.6, "danny": 0.55}.get(look, 0.57)
			for h in [hip_l, hip_r]:
				h.rotation = Vector3(PI * 0.47, 0, 0.1 if h == hip_r else -0.1)
			knee_l.rotation.x = -PI * 0.47
			knee_r.rotation.x = -PI * (0.3 if peg_leg else 0.47)
			ankle_l.rotation.x = 0.0
			ankle_r.rotation.x = 0.0
			shoulder_l.rotation = Vector3(0.6, 0, -out * 0.8)
			shoulder_r.rotation = Vector3(0.6, 0, out * 0.8)
			elbow_l.rotation = Vector3(1.0, 0, 0.35)
			elbow_r.rotation = Vector3(1.0, 0, -0.35)
			spine.rotation.x = -0.08
			face = Vector3(-0.26, 0.1 * sin(_t * 0.3), 0) # looking down at the plate
		"swing":
			hips.position.y = 0.55
			var kick := sin(_t * 2.15 + 0.6)
			for h in [hip_l, hip_r]:
				h.rotation = Vector3(PI * 0.45 + 0.12 * kick, 0, 0.07 if h == hip_r else -0.07)
			knee_l.rotation.x = -PI * 0.38 + 0.4 * kick
			knee_r.rotation.x = -PI * 0.38 + 0.36 * kick
			spine.rotation.x = 0.1
			face = Vector3(-0.3, 0.1 * sin(_t * 0.3), 0) # he looks at his shoes
		"dance":
			spine.rotation = Vector3(-0.04, 0.0, 0.07 * s)
			hips.rotation.z = -0.05 * s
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
			shoulder_l.rotation = Vector3(0.5 * k, 0, -out - 0.9 * _fall)
			shoulder_r.rotation = Vector3(0.9 * k * (1.0 - _fall), 0, out + 0.6 * _fall)
			face = Vector3(0.25 * _fall, 0.0, 0.45 * k)
			mouth = 0.3
			figure.breath = 0.0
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
				reach(true, here * Vector3(-0.1, -0.2, -0.46), 1.0, 0.7)
				reach(false, here * Vector3(0.34, -0.24, -0.62), 1.0, 0.7)
				hand_r.rotation = Vector3(0.95, 0, 0)
				hand_l.rotation = Vector3(0.75, 0, 0)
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
			shoulder_r.rotation = Vector3(1.0, 0.0, 0.05)
			elbow_r.rotation = Vector3(0.35, 0, 0)
			face = Vector3(-0.15, 0, 0)
		"fight":
			var j := sin(_t * 9.0) * 0.5 + sin(_t * 14.3) * 0.5
			spine.rotation = Vector3(-0.12 + 0.12 * j, 0.25 * sin(_t * 5.1), 0.1 * sin(_t * 7.7))
			shoulder_l.rotation = Vector3(1.3 + 0.35 * j, 0.3, 0.0)
			shoulder_r.rotation = Vector3(1.4 - 0.35 * j, -0.3, 0.0)
			elbow_l.rotation = Vector3(0.6 + 0.3 * j, 0, 0)
			elbow_r.rotation = Vector3(0.6 - 0.3 * j, 0, 0)
			face = Vector3(0.1 * j, 0.2 * j, 0)
			mouth = maxf(mouth, 0.16 + 0.1 * j)
	var low := act in FLOOR_ACTS
	if low:
		var f := _floor_pose(get_process_delta_time())
		face = Vector3(f.x, f.y, f.z)
		mouth = maxf(mouth, f.w)
	if is_instance_valid(hand_to): # they have you by the hand
		var arm := hand_to.global_position + Vector3(0, 0.74, 0)
		reach(true, arm + (shoulder_r.global_position - arm).normalized() * 0.16, 1.0, 0.2)
	if life:
		life.pose(get_process_delta_time())
		face += life.face
		mouth = maxf(mouth, life.jaw())
	if act == "dance" and is_instance_valid(partner): # both hands in both of theirs
		var mid := (global_position + partner.global_position) * 0.5 + Vector3(0, 0.8 + 0.03 * sin(_phase * 2.0), 0)
		for right in [true, false]:
			reach(right, mid + global_basis.x * (0.2 if right else -0.2) + global_basis.z * 0.05, 1.0, 0.7)
	for right in _held:
		var h: Array = _held[right]
		if hold_at.has(right):
			h[1] = hold_at[right] if h[0] < 0.01 else (h[1] as Vector3).lerp(hold_at[right], minf(1.0, get_process_delta_time() * 9.0 * quick))
		h[0] = move_toward(h[0], 1.0 if hold_at.has(right) else 0.0, get_process_delta_time() * 2.6 * quick)
		if h[0] > 0.0:
			reach(right, h[1], smoothstep(0.0, 1.0, h[0]), 0.5)
	if not low:
		face = _turned(face)
	neck.rotation = face * 0.4
	head.rotation = face * 0.6
	jaw.rotation.x = -maxf(mouth, 0.0)
	if _mix < 1.0:
		_mix = minf(1.0, _mix + get_process_delta_time() / _mix_time)
		var k := smoothstep(0.0, 1.0, _mix)
		for i in _was.size():
			figure.joints[i].transform = _was[i].interpolate_with(figure.joints[i].transform, k)


# --- A fight on the floor -----------------------------------------------------
# "down": she lies on her back and fights him off. "pin": he kneels on the floor beside her head
# and holds her down, and beats with his fist. One clock (his) for both, so that her arm goes up
# when his does. Then "hit" (a knife in the back), "slump" (tipping over), "lying" (she gets her
# breath), "kneel".

const FLOOR_ACTS := ["pin", "down", "hit", "slump", "lying", "kneel"]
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
		if left < 0.1:
			return left / 0.1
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
			var up := _fist(_fight_t)
			_kneel(0.82 - 0.3 * up + 0.02 * j)
			spine.rotation = Vector3(-0.45 + 0.25 * up, -0.3 * up, 0.04 * j)
			chest.rotation = Vector3(-stoop * 0.5 - 0.3 + 0.1 * up, -0.2 * up, 0.03 * j)
			if not against:
				return Vector4.ZERO
			var ahead := -global_basis.z
			var beside: Vector3 = Vector3(foe.head.global_position.x, ground + 0.1, foe.head.global_position.z) - ahead * 0.2
			var drawn := shoulder_r.global_position + Vector3(0, 0.44, 0) + global_basis.x * 0.16 - ahead * 0.08
			reach(true, beside.lerp(drawn, up), 1.0, 0.8)
			reach(false, foe.hand_l.global_position + Vector3(0.01 * j, 0.07, 0), 1.0, 0.7)
			if up < 0.02 and _fist_was >= 0.02:
				struck.emit(Vector3(beside.x, ground, beside.z), true)
			_fist_was = up
			var f := _face_at(foe.head.global_position)
			return Vector4(f.x, f.y, 0.06 * j, 0.22 + 0.1 * j + 0.14 * up)
		"down":
			var up := _fist(foe._fight_t) if against and foe.act == "pin" else 0.0
			_cover = move_toward(_cover, 1.0 if up > 0.2 else 0.0, delta * (7.0 if up > 0.2 else 2.0))
			_lie(0.2 * sin(_t * 3.9) + 0.1 * sin(_t * 7.1))
			spine.rotation = Vector3(-0.08 - 0.18 * maxf(0.0, sin(_t * 2.3)), 0.2 * sin(_t * 4.7), 0.07 * j)
			chest.rotation = Vector3(-0.06, 0.12 * sin(_t * 5.9), 0)
			for right in [false, true]: # her heels: one, the other, never in time
				var lift := pow(maxf(0.0, sin(_t * (5.3 if right else 4.1) + (0.0 if right else 1.9))), 2.0)
				_leg(right, 0.25 + 0.7 * lift, -0.5 - 1.15 * lift)
				if lift < 0.03 and _heel_was[int(right)] >= 0.03:
					var heel := (ankle_r if right else ankle_l).global_position
					struck.emit(Vector3(heel.x, ground, heel.z), false)
				_heel_was[int(right)] = lift
			if not against:
				return Vector4.ZERO
			var him: Vector3 = foe.head.global_position
			var to_feet := -global_basis.z
			var push := him + (chest.global_position - him).normalized() * 0.14 # her hand in his face
			var guard := head.global_position + Vector3(0, 0.2, 0) - to_feet * 0.08
			reach(true, push.lerp(guard, smoothstep(0.0, 1.0, _cover)) + Vector3(j, 0.0, -j) * 0.02, 1.0, 0.6)
			var held := shoulder_l.global_position + to_feet * 0.17 - global_basis.x * 0.2 # and the one he has
			reach(false, Vector3(held.x + 0.015 * j, ground + 0.08, held.z), 1.0, 0.6)
			var f := _face_at(him)
			return Vector4(f.x, f.y - 0.75 * _cover, 0.1 * j, 0.2 + 0.14 * j)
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
			return Vector4(-0.25 * _fall, 0, 0.35 * _fall, 0.3)
		"lying":
			_lie(0.0)
			spine.rotation = Vector3(-0.04, 0, 0)
			_leg(false, 0.7, -1.35)
			_leg(true, 0.14, -0.3)
			reach(true, chest.global_position + Vector3(0, 0.17, 0), 1.0, 0.8)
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
	_glance_t = seconds


## The face turns to `watch`, as far as a neck goes, and nods along with what they say.
func _turned(face: Vector3) -> Vector3:
	var delta := get_process_delta_time()
	_glance_t -= delta
	var watch := _glance if _glance_t > 0.0 and is_instance_valid(_glance) and act != "lunge" else self.watch
	_gaze_k = move_toward(_gaze_k, 1.0 if is_instance_valid(watch) else 0.0, delta * 1.8)
	_lively = move_toward(_lively, 1.0 if talking > 0.12 else 0.0, delta * (4.0 if talking > 0.12 else 1.2))
	if is_instance_valid(watch) and act == "lunge":
		_gaze_k = 1.0
	if is_instance_valid(watch):
		var to := global_transform.affine_inverse() * watch.global_position - global_transform.affine_inverse() * head.global_position
		var want := Vector2(atan2(to.y, Vector2(to.x, to.z).length()) - spine.rotation.x - chest.rotation.x, atan2(-to.x, -to.z))
		want = want.clamp(Vector2(-0.95, -1.1), Vector2(0.9, 1.1))
		_gaze = _gaze.lerp(want, minf(1.0, delta * 4.0)) if _gaze_k > 0.05 and act != "lunge" else want
	var k := smoothstep(0.0, 1.0, _gaze_k)
	face = face.lerp(Vector3(_gaze.x, _gaze.y, face.z), k)
	return face + Vector3(0.05 * sin(_t * 3.1) - 0.07 * talking, 0.06 * sin(_t * 1.9), 0.05 * sin(_t * 1.4)) * _lively


## Brings a hand to where it should be (its wrist, in the world): two bones, and the elbow goes
## where elbows go: down, back, and `out` to the side (over a table: up beside the body).
## `k` (0..1) mixes it with however the arm is held already.
func reach(right: bool, wrist: Vector3, k := 1.0, out := 0.45) -> void:
	var sh := shoulder_r if right else shoulder_l
	var el := elbow_r if right else elbow_l
	var ha := hand_r if right else hand_l
	var was := [sh.quaternion, el.quaternion]
	var from := sh.global_position
	var big := global_basis.get_scale().x
	var a := el.position.length() * big
	var b := ha.position.length() * big
	var far := clampf(from.distance_to(wrist), absf(a - b) + 0.02, (a + b) * 0.998)
	var dir := (wrist - from).normalized()
	var pole := global_basis * Vector3(out if right else -out, -0.75, 0.3)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var elbow := from + dir * (a * c) + pole * (a * sqrt(1.0 - c * c))
	var upper := (elbow - from).normalized()
	var fore := (from + dir * far - elbow).normalized()
	var hinge := upper.cross(fore)
	hinge = hinge.normalized() if hinge.length() > 0.02 else global_basis.x
	sh.global_basis = _along(upper, hinge) * _along(el.position.normalized(), Vector3.RIGHT).transposed()
	el.global_basis = _along(fore, hinge) * _along(ha.position.normalized(), Vector3.RIGHT).transposed()
	sh.quaternion = was[0].slerp(sh.basis.get_rotation_quaternion(), k)
	el.quaternion = was[1].slerp(el.basis.get_rotation_quaternion(), k)
	sh.scale = Vector3.ONE # (whoever is bigger than life has arms to match)
	el.scale = Vector3.ONE


static func _along(bone: Vector3, hinge: Vector3) -> Basis:
	var x := (hinge - bone * hinge.dot(bone)).normalized()
	return Basis(x, bone, x.cross(bone))


## Walk this route now (world points), instead of the patrol.
func follow(path: PackedVector3Array) -> void:
	nav_path = path
	_nav_i = 0
	_pause = 0.0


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
