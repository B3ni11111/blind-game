extends "res://scripts/npc.gd"
## You. You do not see yourself, but you always know where your hands are. This is the body they belong to:
## Mara's, under your eyes, with arms and hands like everybody's (npc.gd, arms.gd), and things are in
## them as they are in everybody's (held.gd). Of all this only the hands show (own.gd).
##
## What a hand of yours does is the first of these that there is:
##   hold_at   what a scene wants of it (as with everybody: npc.gd)
##   _does     what you are doing: taking something, a handle, a button, a throw
##   a thing   that you have: low in front of you (player.hold_point), a bag at your side
##   _on       the free one lies on the wall you stand at (main.gd, _update_reach)
## The rest of you goes along with it by itself (player.gd, `reach_to`): down to the floor and up again,
## a step nearer, over the table. (Not if the place goes along with you, like your mouth: `stay`.)

const Own := preload("res://scripts/own.gd")
const EYES := Vector3(0.0, 1.1935, -0.03)  # where they are over her feet
const THUMB := Vector3(0, -0.28, -0.96)    # where a handle comes out of a fist (held.gd)
const LONG := 0.47                         # how far from her shoulder a hand gets
const FAR := 3.2                           # a thing that is further away than that was nowhere: it is in your hand at once

var main: Node3D
var pl: CharacterBody3D
var yours := true
var busy := false                # a hand is on its way: E waits
var bright := 1.0                # how much of your hands there is to see (a scene may want less)
var stain := Color.WHITE         # what is on the thing in your hand (blood)
var room := 1.0                  # how far it is to the next wall in front of you (main.gd)
var _does := {}
var _on := {}
var _job := 0
var _room := 1.0
var _shows := {true: 0.0, false: 0.0}


func _new_figure() -> Figure:
	return Own.new()


func _ready() -> void:
	super()
	quick = 1.3
	var m: ShaderMaterial = figure._mat.live # (what you have in your hand, you feel, all of it: held.gd)
	m.set_shader_parameter("touch_at", Vector3.ZERO)
	m.set_shader_parameter("touch_far", 1.0e6)
	m.set_shader_parameter("touch_t0", -1.0e6)


func _process(_delta: float) -> void:
	pass # (last of all in a frame: `goes_along`)


## When everything has moved, your eyes too (main.gd, _last).
func goes_along(delta: float) -> void:
	var cam: Camera3D = pl.camera
	visible = cam.current
	_t += delta
	_room = lerpf(_room, room, 1.0 - exp(-delta * 9.0))
	figure._touch_until = figure._clock + 1.0
	basis = Basis(Vector3.UP, pl.global_rotation.y)
	position = pl.neck.to_global(Vector3(0, pl.Head.NECK.y, 0)) - basis * Vector3(0, EYES.y, 0) # (your body does not go along when you only look down)
	_hang()
	var two: bool = things.any(func(t): return t.how.kind == "lead")
	var to: Variant = null
	var far := 0.0
	for right: bool in [true, false]:
		var h := in_hand(right)
		var w := _both(hold_at.get(right, _does.get(right)), right)
		var acts := not w.is_empty()
		if not acts:
			w = _rest(h, right) if h else (_on.get(right, []) as Array)
		if not w.is_empty():
			if not acts and h == null or acts and not w[1].has("out"): # over the edge of a table, not through it
				var down: float = (shoulder_r if right else shoulder_l).global_position.y - arms._where(w[0]).y
				w[1]["out"] = lerpf(1.7, 0.35, smoothstep(0.22, 0.6, down))
			arms.want(right, w[0], w[1])
			if acts and not w[1].get("stay", false):
				var off := (shoulder_r if right else shoulder_l).global_position.distance_to(arms._where(w[0]))
				if off > far:
					far = off
					to = arms._where(w[0])
					pl.reach_side = 1.0 if right else -1.0
		var k := (1.0 if acts or not w.is_empty() and h == null else (0.72 if h or two else 0.0)) * bright
		_shows[right] = move_toward(_shows[right], k, delta / (0.14 if k > _shows[right] else 0.6))
	pl.reach_to = to
	for h: Held in things:
		h.lead(delta)
	arms.solve(delta)
	clear.go(delta)
	for h: Held in things:
		h.place(delta)
		h.show_now(lerpf(0.4, 1.0, _shows[h.right]) * bright, stain)
	figure.show_now(_shows)


## What a hand should do: a place, or [the place, how]; or what is in it stays where your eyes have it.
func _both(w: Variant, right: bool) -> Array:
	if w == null:
		return []
	if w is Dictionary:
		var h := in_hand(right)
		if h == null:
			return []
		var to := h.at_place(pl.camera.global_transform * (w.there as Transform3D), right)
		to[1].merge(w.how, true)
		w.how.erase("new")
		return to
	return w if w is Array and w[1] is Dictionary else [w, {}]


## As everybody's: they hang, a little bent, and swing against the legs.
func _hang() -> void:
	var s: float = sin(PI * pl._step_phase) * pl._bob
	hips.position = Vector3(0, _hip_y, 0)
	shoulder_l.rotation = Vector3(-0.06 - 0.26 * s, 0.0, -0.17)
	shoulder_r.rotation = Vector3(-0.06 + 0.26 * s, 0.0, 0.17)
	elbow_l.rotation = Vector3(0.4 + maxf(-0.18, -0.2 * s), 0.0, 0.07)
	elbow_r.rotation = Vector3(0.4 + maxf(-0.18, 0.2 * s), 0.0, -0.07)
	hand_l.rotation = Vector3(0.0, -0.25, 0.0)
	hand_r.rotation = Vector3(0.0, 0.25, 0.0)


## Where you carry it. It goes down with your eyes, but not up with them; and not into the wall.
func _rest(h: Held, right: bool) -> Array:
	var s := 1.0 if right else -1.0
	var cam: Camera3D = pl.camera
	var p: Vector3 = pl.hold_point.position
	var hangs: bool = h.how.kind == "hook"
	if hangs and p == pl.REST:
		p = Vector3(0.2, -0.47, -0.16)
	p.z = maxf(p.z, -maxf(_room - 0.14, 0.14))
	var b := basis if hangs else basis * Basis(Vector3.RIGHT, clampf(cam.rotation.x, -1.25, 0.1))
	var step: float = PI * pl._step_phase
	var at := cam.global_position + b * Vector3(p.x * s, p.y, p.z)
	at += basis * Vector3(0.006 * sin(step) * pl._bob, -0.009 * absf(sin(step)) * pl._bob + 0.003 * sin(_t * 1.7), 0.002 * sin(_t * 1.1))
	var how := {"tip": h.in_hand, "glue": true}
	var eyes := (b.z * 0.75 + Vector3.UP * 0.65).normalized()
	match h.how.kind:
		"cup":
			how["thumb"] = Vector3.UP
		"bar":
			if h.how.has("away"):
				how["palm"] = Vector3.DOWN
			else:
				how["tool"] = THUMB
				how["aim"] = b * Vector3(-0.12 * s, 0.72, -0.68)
		"ball", "lies":
			how["palm"] = (Vector3.UP - basis.x * 0.35 * s + basis.z * 0.3).normalized()
		"hook":
			how["aim"] = Vector3.DOWN
		"edge":
			how["turn"] = Held._match(h.how.get("along", Vector3.LEFT), h.how.get("flat", Vector3.UP), -b.x * s - b.z * 0.25, eyes) * h.turn.transposed()
	return [at, how]


# --- What you do ----------------------------------------------------------------
# Each of these takes as long as an arm takes for it (await them). Whatever you begin ends what you were
# doing; they return false if something else came between.

## A hand goes there, and the rest of you with it.
func _goes_to(right: bool, place: Variant, how: Dictionary, limit := 1.5, walk := true) -> bool:
	_job += 1
	var job := _job
	busy = true
	_does = {right: [place, how]}
	pl.reach_walk = walk
	var t := 0.0
	while true:
		await get_tree().process_frame
		if job != _job:
			return false
		t += get_process_delta_time()
		if t > limit or t > 0.12 and (_off(right) < 0.03 or t > 0.4 and arms.there(right) and pl.settled()):
			if main.testing and (_off(right) > 0.05 or "--hands=" in str(OS.get_cmdline_user_args())): # (a test wants to know)
				print("hand: there after %.2f s, %.1f cm off, eyes %.2f high" % [t, _off(right) * 100.0, pl.camera.global_position.y - pl.global_position.y])
			return true
	return true


## How far a hand still is from where it should be.
func _off(right: bool) -> float:
	var m: Arms.Arm = arms.r if right else arms.l
	if m.place == null or not m.led:
		return 1.0
	return (m.ha.global_transform * m.tip).distance_to(arms._where(m.place))


func _done(right: bool) -> void:
	_does.erase(right)
	busy = false


func _ends(right: bool, seconds: float) -> void:
	var job := _job
	await _wait(seconds)
	if job == _job:
		_done(right)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## Nothing any more: a cut, or somebody else decides now.
func stops() -> void:
	_job += 1
	_knocks = 0
	_poised = {}
	_does.clear()
	_on.clear()
	hold_at.clear()
	pl.reach_to = null
	busy = false


func free_hand() -> bool: # (true: the right one)
	return in_hand(true) == null


## You take it from where it is: your hand goes there, closes, and brings it back. What is too big for a
## hand comes into your arms.
func takes(thing: Node3D, how := {}, right := true) -> bool:
	var h := Held.how_of(thing).duplicate()
	h.merge(how, true)
	var far: bool = thing.global_position.distance_to((shoulder_r if right else shoulder_l).global_position) > FAR
	if far or h.kind == "lead":
		_job += 1
		var job := _job
		var opts: Dictionary = how.duplicate()
		if far:
			opts["at_once"] = true
		hold(thing, right, opts)
		if not far:
			busy = true
			await _wait(float(opts.get("t", 0.5)))
			if job != _job:
				return false
		busy = false
		return true
	var to := reach_for(thing, right, how)
	if not await _goes_to(right, to[0], to[1]):
		return false
	hold(thing, right, how) # (whoever had it lets go of it: npc.gd)
	_done(right)
	return true


## You bring it there (a place, or a Transform3D), and let go of it. It stays there.
func lays(thing: Node3D, there: Variant, seconds := 0.0) -> bool:
	if not has_thing(thing):
		return false
	var right: bool = thing.get_meta("holder").right
	var to := with(thing, right, there)
	if seconds > 0.0:
		to[1]["t"] = seconds
	if not await _goes_to(right, to[0], to[1], maxf(seconds, 1.0) + 0.5):
		return false
	let_go(thing, there if there is Transform3D else null)
	_done(right)
	return true


## Out in front of you, and your fingers open. It is out of your hand when this is over.
func drops(thing: Node3D) -> bool:
	if not has_thing(thing):
		return false
	_job += 1
	var job := _job
	busy = true
	var h: Held = thing.get_meta("holder")
	var out: Vector3 = pl.hold_point.position + Vector3(-0.03 if h.right else 0.03, 0.02, -0.1)
	_does = {h.right: [pl.camera.global_transform * out, {"t": 0.22, "tip": h.in_hand, "stay": true}]}
	await _wait(0.22)
	if job != _job:
		return false
	let_go(thing)
	_ends(h.right, 0.16)
	return true


## Back over your shoulder, and forward. It is out of your hand when this is over.
func throws(thing: Node3D) -> bool:
	if not has_thing(thing):
		return false
	_job += 1
	var job := _job
	busy = true
	var right: bool = thing.get_meta("holder").right
	var s := 1.0 if right else -1.0
	var back := {"t": 0.22, "out": 1.1, "stay": true, "tool": THUMB, "aim": basis * Vector3(0.12 * s, 0.8, 0.6)}
	_does = {right: [pl.camera.global_transform * Vector3(0.27 * s, 0.05, -0.04), back]}
	await _wait(0.2)
	if job != _job:
		return false
	_does = {right: [pl.camera.global_transform * Vector3(0.08 * s, 0.0, -0.44), {"t": 0.19, "hard": 2.5, "out": 0.7, "new": true, "grip": "open", "stay": true}]}
	await _wait(0.12)
	if job != _job:
		return false
	let_go(thing)
	_ends(right, 0.2)
	return true


## Up to your mouth, from below: there it is gone.
func eats(thing: Node3D, seconds := 0.45) -> void:
	if not has_thing(thing):
		await takes(thing)
	if not has_thing(thing):
		return
	var right: bool = thing.get_meta("holder").right
	var to := with(thing, right, [pl.camera, Vector3(0.0, -0.1, -0.12)])
	to[1].merge({"t": seconds, "stay": true, "glue": true}, true)
	await _goes_to(right, to[0], to[1], seconds + 0.15)
	let_go(thing)
	_ends(right, 0.1)


const END := Vector3(0, 0.13, 0.003)       # of a fork (alive.gd)

## The fork you have goes into that, and has it on its end when this is over.
func forks(fork: Node3D, food: Node3D, at := Vector3.ZERO, seconds := 0.6) -> bool:
	if not has_thing(fork):
		return false
	var h: Held = fork.get_meta("holder")
	var s := 1.0 if h.right else -1.0
	var into := {"tip": h.point(END), "tool": h.turn * Vector3.UP, "aim": basis * Vector3(-0.3 * s, -0.72, -0.62), "t": seconds, "arc": 0.03}
	if not await _goes_to(h.right, [food, at], into, seconds + 0.4):
		return false
	_job += 1 # (it stays there until you do something else with it)
	hold(food, h.right, {"kind": "back", "on": fork, "at_once": true, "local": fork.global_transform.orthonormalized().affine_inverse() * food.global_transform})
	busy = false
	return true


## What is on it comes up, and is there, in front of your mouth: you smell it. (`near`: 0 there, 1 in it.)
func lifts(fork: Node3D, near := 0.0, seconds := 0.9) -> bool:
	if not has_thing(fork):
		return false
	var h: Held = fork.get_meta("holder")
	var s := 1.0 if h.right else -1.0
	var there := Vector3(0.012 * s, -0.152, -0.285).lerp(Vector3(0.0, -0.13, -0.12), near)
	return await _goes_to(h.right, [pl.camera, there], {"tip": h.point(END), "tool": h.turn * Vector3.UP, "aim": basis * Vector3(-0.62 * s, 0.2, 0.62 + 0.2 * near),
		"t": seconds, "stay": true, "glue": true, "out": 0.5}, seconds + 0.2)


## Into your pocket: there it is nowhere.
func pockets(thing: Node3D) -> void:
	if not has_thing(thing):
		return
	var right: bool = thing.get_meta("holder").right
	await _goes_to(right, [hips, Vector3(0.13 if right else -0.13, 0.0, -0.05)], {"t": 0.5, "stay": true}, 0.6)
	let_go(thing)
	_done(right)


## Your hand is on the handle when this is over, and stays on it for as long as it goes along.
func handle(panel: Node3D) -> bool:
	var right := in_hand(true) == null
	if not right and in_hand(false) != null or things.any(func(t): return t.how.kind == "lead"):
		return true # (no hand is free. The door does not mind)
	var size: Vector3 = panel.get_meta("size")
	var side := 1.0 if panel.to_local(pl.global_position).z > 0.0 else -1.0
	var spot := Vector3(size.x / 2.0 - 0.14, -0.04, 0.07 * side)
	var how := {"grip": 0.014, "tip": arms.fist(right, 0.012), "palm": Vector3.DOWN - panel.global_basis.z * side * 0.5, "t": 0.32}
	if not await _goes_to(right, [panel, spot], how, 0.9):
		return false
	busy = false
	how["glue"] = true
	how["stay"] = true
	_along(right, [panel, spot])
	return true


func _along(right: bool, place: Array) -> void:
	var job := _job
	var t := 0.0
	while t < 1.2:
		await get_tree().process_frame
		if job != _job:
			return
		t += get_process_delta_time()
		if t > 0.2 and (shoulder_r if right else shoulder_l).global_position.distance_to(arms._where(place)) > LONG + 0.05:
			break
	_done(right)


## A finger on it, for a moment (a button, a key, somebody's sleeve). It is there when this is over.
func touches(at: Variant, seconds := 0.35, how := {}) -> bool:
	var right := in_hand(true) == null
	if not right and in_hand(false) != null:
		return true
	var full := {"grip": "point", "tip": arms.tips(right) + Vector3(0.012 if right else -0.012, 0.0, 0.0)}
	full.merge(how, true)
	if not await _goes_to(right, at, full, 1.0):
		return false
	busy = false
	_ends(right, seconds)
	return true


## What is in that hand stays there, as your eyes see it (a Transform3D), wherever you look: a receiver.
func at_your_head(right: bool, there: Transform3D, seconds := 0.7) -> void:
	hold_at[right] = {"there": there, "how": {"t": seconds, "new": true, "glue": true, "stay": true}}


var _knocks := 0                 # how often your knuckles still have to hit

## Your knuckles on it, so many times (`n`: the way it faces). `hit` is called whenever they are there. Again
## before they are done: so many more.
func knocks(at: Vector3, n: Vector3, hit: Callable, times := 1) -> void:
	if _knocks > 0:
		_knocks += times
		return
	_knocks = times
	var right := free_hand()
	var free: bool = in_hand(right) == null
	var how := _knuckles(right, n)
	if free and not await _goes_to(right, at + n * 0.07, how, 1.3):
		_knocks = 0
		return
	busy = false
	var job := _job
	while _knocks > 0:
		if free:
			_does = {right: [at + n * 0.004, how.merged({"t": 0.09, "new": true})]}
			await _wait(0.1)
		_knocks -= 1
		hit.call()
		if free and job == _job:
			_does = {right: [at + n * 0.07, how.merged({"t": 0.16, "new": true})]}
		await _wait(0.19)
		if job != _job:
			_knocks = 0
			return
	if free:
		_done(right)


func _knuckles(right: bool, n: Vector3) -> Dictionary:
	var level := absf(n.y) < 0.6
	return {"grip": "fist", "tip": Vector3(0, -0.078, 0.0) * arms.size, "aim": -n, "out": 0.5,
		"palm": (Vector3.DOWN if level else basis.z) + basis.x * (-0.5 if right else 0.5)}


# --- Knocking in a rhythm: your fist waits in front of it, and every knock is at once ----------

var _poised := {}                # {right, at, n, how} while it waits there
var _raps := 0


## The fist up in front of it (`n`: the way it faces). E is never held up by the hand (`busy`).
func poise(at: Vector3, n: Vector3) -> void:
	var right := free_hand()
	if in_hand(right) != null: # (your hands are full: you only hear it)
		return
	_job += 1
	pl.reach_walk = true
	_poised = {"right": right, "at": at, "n": n, "how": _knuckles(right, n)}
	_does = {right: [at + n * 0.05, _poised.how.duplicate()]}


## A knock, now: it is heard with the press itself, and the fist goes with it.
func rap(hit: Callable) -> void:
	hit.call()
	if _poised.is_empty():
		return
	_raps += 1
	var mine := _raps
	var job := _job
	var right: bool = _poised.right
	var at: Vector3 = _poised.at
	var n: Vector3 = _poised.n
	var how: Dictionary = _poised.how
	_does = {right: [at + n * 0.004, how.merged({"t": 0.06, "new": true})]}
	await _wait(0.11)
	if mine == _raps and job == _job:
		_does = {right: [at + n * 0.05, how.merged({"t": 0.1, "new": true})]}


func unpoise() -> void:
	if not _poised.is_empty():
		_does.erase(_poised.right)
		_poised = {}


## With all you have, forward, into that. (The knife is in your fist, the blade in front.)
func stabs(at: Vector3) -> void:
	_job += 1
	busy = true
	var h := in_hand(true)
	var dir: Vector3 = (at - pl.camera.global_position).normalized()
	_does = {true: [at - dir * 0.1, {"t": 0.1, "hard": 4.0, "tip": h.in_hand if h else Vector3.ZERO, "tool": THUMB, "aim": dir, "out": 0.5, "new": true}]}
	_ends(true, 0.55)


## The free hand lies there, on the wall or the table in front of you (or on nothing).
func leans_on(at: Variant, n := Vector3.ZERO) -> void:
	var right := in_hand(true) == null
	if at == null or in_hand(right) != null or things.any(func(t): return t.how.kind == "lead") \
			or (shoulder_r if right else shoulder_l).global_position.distance_to(at) > LONG + 0.02:
		_on.clear()
		return
	var up := Vector3.UP if absf(n.y) < 0.6 else -basis.z
	var how := {"grip": "flat", "tip": arms.palm(right) + Vector3(-0.006 if right else 0.006, 0.0, 0.0), "palm": -n,
		"aim": (up - n * up.dot(n) - basis.x * (0.16 if right else -0.16)).normalized()}
	_on = {right: [at, how]}
