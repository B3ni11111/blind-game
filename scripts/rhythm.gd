extends RefCounted
## Nothing anybody does is ever done twice in the same way. Numbers that wander round 0 (about 1 is a lot):
## each leans on the one before, as steps do, so that it is never a loop and never mere noise. Everybody
## has dice of their own. (steps: npc.gd, player.gd. hands: arms.gd. looks: alive.gd. your head: head.gd)

var _dice := RandomNumberGenerator.new()
var _now := {}                   # what -> the last one


func _init(whose: Variant = 0) -> void:
	_dice.seed = hash(whose)


## The next one of its kind.
func next(what: String, leans := 0.7) -> float:
	var n: float = leans * float(_now.get(what, 0.0)) + sqrt(1.0 - leans * leans) * _dice.randfn()
	n = clampf(n, -2.2, 2.2)
	_now[what] = n
	return n


func between(a: float, b: float) -> float:
	return _dice.randf_range(a, b)


## Something that is held and never quite still: it wanders off to somewhere near, stays for a moment, and
## wanders on. `at` is never more than about 1 from 0, and goes smoothly.
class Drift:
	var at := 0.0
	var _v := 0.0
	var _to := 0.0
	var _left := 0.0
	var _own: RefCounted
	var _slow := 1.0

	func _init(rhythm: RefCounted, slow := 1.0) -> void:
		_own = rhythm
		_slow = slow

	func step(dt: float) -> float:
		_left -= dt
		if _left <= 0.0:
			_left = _own.between(0.5, 2.1) * _slow
			_to = clampf(_to * 0.55 + _own._dice.randfn() * 0.45, -1.0, 1.0)
		var w := 3.2 / _slow
		_v += ((_to - at) * w * w - _v * 2.0 * w) * minf(dt, 0.05)
		at += _v * minf(dt, 0.05)
		return at


# --- How something gets from here to there ------------------------------------
# All of these go from 0 to 1 while `k` does.

## The least jerk there can be.
static func eased(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * k * (10.0 - 15.0 * k + 6.0 * k * k)


## A look: off quickly, and there slowly.
static func quick(k: float) -> float:
	return smoothstep(0.0, 1.0, pow(clampf(k, 0.0, 1.0), 0.82))


## A head turns by `far` (rad). A big turn goes a little too far and comes back; a very big one is two turns,
## the second of them under way before the first is over.
static func head_turn(k: float, far: float) -> float:
	far = absf(far)
	var over := deg_to_rad(remap(clampf(far, 0.7, 2.4), 0.7, 2.4, 2.0, 4.0)) / maxf(far, 0.01) * smoothstep(0.6, 0.8, far)
	var back := over * smoothstep(0.7, 1.0, k)
	var two := smoothstep(1.7, 2.0, far) # (the same way, a little bigger, never jumps from the one to the other)
	var one_go := (1.0 + over) * quick(k / 0.78)
	var in_two := 0.66 * quick(k / 0.52) + (0.34 + over) * smoothstep(0.38, 0.82, k)
	return lerpf(one_go, in_two, two) - back


## How long something takes to fall this far, and to go up this high and down again (s).
static func falls(down: float) -> float:
	return sqrt(maxf(down, 0.001) / 4.9)


static func leaps(high: float) -> float:
	return sqrt(maxf(high, 0.001) * 8.0 / 9.8)
