extends RefCounted
## A body has weight, everybody's: whoever sets off leans into it, whoever stops swings on and back again,
## whoever goes round a corner lies into it, up the stairs one bends over them, and whoever is pushed
## gives, and rights themself again. (npc.gd. What it does to your eyes: head.gd.)

var lean := Vector2.ZERO        # how far the back is from upright (ahead, to the right: rad)
var arms := 0.0                 # both arms at once: they stay behind, and swing on
var _lean_v := Vector2.ZERO
var _arms_v := 0.0
var _was := Vector3.ZERO        # how they went a moment ago (their space)
var _quick := 8.5               # how fast they right themselves (rad/s): what is big is slow
var _much := 1.0


func setup(big: bool) -> void:
	_quick = 6.4 if big else 8.5
	_much = 1.25 if big else 1.0


func rests() -> void:
	lean = Vector2.ZERO
	arms = 0.0
	_lean_v = Vector2.ZERO
	_arms_v = 0.0
	_was = Vector3.ZERO


## `v`: how they go (their space), `turn`: how fast they turn (rad/s, + left), `up`: how fast they climb.
func step(delta: float, v: Vector3, turn: float, up: float) -> void:
	var t := minf(delta, 0.1)
	var push := (v - _was) / maxf(delta, 0.001)
	_was = v
	var fast := Vector2(v.x, v.z).length()
	# ahead, whether they set off or stop: that way their weight goes
	var way := -signf(v.z) if absf(v.z) > 0.05 else (1.0 if push.z > 0.0 else -1.0)
	var to := Vector2(clampf(absf(push.z) * 0.032, 0.0, 0.17) * way + clampf(up * 0.13, -0.05, 0.11),
		clampf(push.x * 0.02, -0.08, 0.08) - clampf(turn * fast * 0.035, -0.12, 0.12)) * _much
	while t > 0.0: # (the same at any frame rate)
		var h := minf(t, 0.008)
		t -= h
		_lean_v += ((to - lean) * _quick * _quick - _lean_v * _quick * 0.78) * h
		lean += _lean_v * h
		_arms_v += (-arms * 58.0 - _arms_v * 5.5 + push.z * 0.85) * h
		arms += _arms_v * h
	lean = lean.limit_length(0.3)
	arms = clampf(arms, -0.5, 0.5)


## Somebody walks into them, or pushes them (`way`: their space, how hard: 1 is a good shove).
func push(way: Vector3, how: float) -> void:
	_lean_v += Vector2(-way.z, way.x).limit_length(1.0) * how * 1.5
	_arms_v += way.z * how * 1.2
