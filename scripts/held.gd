extends Node3D
## A thing in somebody's hand. Its shape, its dots, its smell and its outline are one: once a frame,
## when the arm is where it is, the thing is put between the fingers, and all you see of it hangs on
## that. The light on it is the light on whoever has it: an echo, a voice, a noise, a fire, the song.
##
## How a thing is held depends on what it is (HOW):
##   ball   it sits in the palm, with the fingers round it
##   bar    a handle goes through the fist: `along` comes out at the thumb, `edge` looks where the
##          knuckles do (or `out`: where the palm does)
##   pen    a handle lies between thumb and finger (`along`: its business end, `flat`: its upper side)
##   cup    it stands in the hand
##   pinch  a small thing between the tips of finger and thumb (`along`: from there, `flat`: its flat side)
##   edge   a flat thing, by its edge (`along`: from there into it, `flat`: the side that looks at you)
##   lies   on the open hand
##   hook   it hangs from the fingers, and swings (`pitch`: it tips forward)
##   back   on the back, by its straps, or on another part of them (`on`: a joint, `up`, `off`, `tilt`); or it is
##          stuck on something they hold, a bite on a fork (`on`: that, `local`: how it is stuck there)
##   lead   too big for a hand: it goes its own way, and the hands go with it (`hands`: where they are)
## Everything is in the thing's own space. `r`: how thick it is where it is held.

const Outline := preload("res://scripts/outline.gd")
const Figure := preload("res://scripts/figure.gd")
const Loose := preload("res://scripts/loose.gd")

const HOW := {
	"Orange": {"kind": "ball", "r": 0.036},
	"Apple": {"kind": "ball", "r": 0.04},
	"BagApple": {"kind": "ball", "r": 0.036},
	"BakedApple": {"kind": "ball", "r": 0.036},
	"Mug": {"kind": "cup", "r": 0.04, "at": Vector3(0, 0.046, 0)},
	"FatherGlass": {"kind": "cup", "r": 0.041, "at": Vector3(0, 0.068, 0)},
	"WaterGlass": {"kind": "cup", "r": 0.031, "at": Vector3(0, 0.055, 0)},
	"JuiceGlass": {"kind": "cup", "r": 0.031, "at": Vector3(0, 0.055, 0)},
	"Bottle": {"kind": "cup", "r": 0.034, "at": Vector3(0, 0.11, 0)},
	"Knife": {"kind": "bar", "r": 0.012, "at": Vector3(-0.066, 0.01, 0), "along": Vector3.RIGHT, "edge": Vector3.BACK},
	"Hammer": {"kind": "bar", "r": 0.018, "at": Vector3(-0.09, 0, 0), "along": Vector3.RIGHT, "edge": Vector3.FORWARD},
	"Axe": {"kind": "lead", "hands": [Vector3(0, 0.62, 0), Vector3(0, 0.1, 0)], "along": Vector3.UP, "edge": Vector3.RIGHT, "r": 0.017},
	"WoodPiece": {"kind": "bar", "r": 0.05, "at": Vector3(0, 0.05, 0), "along": Vector3.FORWARD, "away": Vector3.DOWN},
	"WoodWhole": {"kind": "cup", "at": Vector3(0, 0.07, 0), "r": 0.066},
	"WoodBasket": {"kind": "hook", "at": Vector3(0.285, 0.325, 0), "r": 0.011},
	"DannysBag": {"kind": "hook", "at": Vector3(0, 0.463, 0), "r": 0.01},
	"SchoolBag": {"kind": "hook", "at": Vector3(0, 0.463, 0), "r": 0.01},
	"OrangeSlice": {"kind": "pinch", "at": Vector3(0, 0, 0.004), "along": Vector3.FORWARD, "flat": Vector3.UP},
	"Coin": {"kind": "pinch", "at": Vector3(0, 0, 0.009), "along": Vector3.FORWARD, "flat": Vector3.UP},
	"DannysNote": {"kind": "pinch", "at": Vector3(0.036, 0, 0), "along": Vector3.LEFT, "flat": Vector3.UP},
	"Keys": {"kind": "pinch", "at": Vector3(0, 0.002, 0), "along": Vector3(0.6, 0, 0.8), "flat": Vector3.UP},
	"GateKey": {"kind": "pinch", "at": Vector3(0, 0.002, 0), "along": Vector3(0.6, 0, 0.8), "flat": Vector3.UP},
	"KeptKeys": {"kind": "pinch", "at": Vector3(0, 0.002, 0), "along": Vector3(0.6, 0, 0.8), "flat": Vector3.UP},
	"HisKeys": {"kind": "pinch", "at": Vector3(0, 0.002, 0), "along": Vector3(0.6, 0, 0.8), "flat": Vector3.UP},
	"Match": {"kind": "pinch", "at": Vector3(0, -0.017, 0), "along": Vector3.UP, "flat": Vector3.BACK},
	"MatchBox": {"kind": "pinch", "at": Vector3(0.02, 0, 0), "along": Vector3.LEFT, "flat": Vector3.UP},
	"Needle": {"kind": "pinch", "at": Vector3(0, 0, 0.007), "along": Vector3.FORWARD, "flat": Vector3.UP},
	"Towel": {"kind": "hook", "at": Vector3(0, 0.004, 0), "r": 0.013},
	"YourShoes": {"kind": "hook", "at": Vector3(0, 0.084, 0.1), "r": 0.02, "pitch": -1.1},
	"SmallShoesA": {"kind": "hook", "at": Vector3(0, 0.066, 0.078), "r": 0.017, "pitch": -1.1},
	"SmallShoesB": {"kind": "hook", "at": Vector3(0, 0.077, 0.092), "r": 0.019, "pitch": -1.1},
	"WetCloth": {"kind": "lies", "at": Vector3(0, -0.011, 0)},
	"Disc": {"kind": "edge", "at": Vector3(0.143, 0, 0), "along": Vector3.LEFT, "flat": Vector3.UP},
	"Sleeve": {"kind": "edge", "at": Vector3(0.15, 0, 0), "along": Vector3.LEFT, "flat": Vector3.BACK},
	"Receiver": {"kind": "bar", "r": 0.019, "along": Vector3.UP, "away": Vector3.BACK},
	"Plate": {"kind": "edge", "at": Vector3(0.128, 0, 0), "along": Vector3.LEFT, "flat": Vector3.UP},
	"Phone": {"kind": "edge", "at": Vector3(0.03, 0.004, 0.03), "along": Vector3.LEFT, "flat": Vector3.UP},
	"Remote": {"kind": "bar", "r": 0.014, "at": Vector3(0, 0.008, 0.03), "along": Vector3.FORWARD, "away": Vector3.DOWN},
	"YourFork": {"kind": "pen", "at": Vector3(0, 0.0, 0), "along": Vector3.UP, "flat": Vector3.BACK, "r": 0.004},
	"CakeDish": {"kind": "lead", "hands": [Vector3(0.146, 0.008, 0), Vector3(-0.146, 0.008, 0)]},
	"Fork": {"kind": "pen", "at": Vector3(0, 0.0, 0), "along": Vector3.UP, "flat": Vector3.BACK, "r": 0.004},
	"TableKnife": {"kind": "bar", "r": 0.006, "at": Vector3(0, -0.02, 0), "along": Vector3.UP, "edge": Vector3.RIGHT},
	"Spoon": {"kind": "pen", "at": Vector3(0, 0.0, 0), "along": Vector3.UP, "flat": Vector3.BACK, "r": 0.004},
}
const SETTLES := 0.16            # seconds until it lies in the fingers as it should
const NEVER := -1.0e6

static var _cache := {}          # a thing -> [its dots, its shape, the dots as numbers]

## It has lost a piece: look at it again the next time.
static func forget(what: Node3D) -> void:
	_cache.erase(what.get_instance_id() * 2)
	_cache.erase(what.get_instance_id() * 2 + 1)


var thing: Node3D
var who: Node3D                  # npc.gd
var right := true
var how := {}
var fingers: Array = []          # (arms.gd)
var held := true                 # false: it has been put down, and only the echo's light is still on it
var at := Vector3.ZERO           # the point of it that is held (its own space)
var in_hand := Vector3.ZERO      # where that is in the hand (hand space)
var turn := Basis()              # how it is turned in the hand
var mouth: Vector3:              # (fire.gd looks for people a hand's breadth under this)
	get: return thing.global_position + Vector3(0, 0.25, 0)
var _from := Transform3D()       # where it was, seen from the hand, when the fingers closed
var _k := 0.0
var _settles := SETTLES
var _fresh := false              # taken just now, and not yet put anywhere
var _swing := Vector2.ZERO       # what hangs, swings
var _swing_v := Vector2.ZERO
var _was := Vector3.ZERO
var _v := Vector3.ZERO
var _rows := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _mat := {}
var _inst := {}
var _caught := false
var _reached := 0.0
var _stood := Vector3.ZERO
var _left := 1.0
var _clock := 0.0
var _layer := 1
var _lands: Variant = null       # where it is being laid down (a Transform3D), from:
var _leaves := Transform3D()
var local := Transform3D()       # (lead) where it is, as they see it: the story moves this


## The fingers close: where it is now, seen from the hand.
func _closes() -> void:
	_from = _hand().affine_inverse() * thing.global_transform
	_settles = SETTLES + 0.09 * _from.basis.orthonormalized().get_rotation_quaternion().angle_to(turn.get_rotation_quaternion()) # (it is turned the right way up in the hand)


## How this thing is held.
static func how_of(thing: Node3D) -> Dictionary:
	if thing.has_meta("held"):
		return thing.get_meta("held")
	var n := String(thing.name).rstrip("0123456789")
	if HOW.has(n):
		return HOW[n]
	for k in ["Mug", "Plate", "Knife", "Glass", "Apple", "Bag", "Keys"]:
		if n.ends_with(k):
			return HOW.get({"Glass": "WaterGlass", "Bag": "SchoolBag"}.get(k, k), {})
	return {"kind": "ball", "r": 0.03}


## Two directions of a thing, and the two of the hand they go with: how it is turned.
static func _match(a: Vector3, b: Vector3, ha: Vector3, hb: Vector3) -> Basis:
	return _frame(ha, hb) * _frame(a, b).transposed()


static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := b - x * b.dot(x)
	if y.length() < 0.01:
		y = x.cross(Vector3.UP if absf(x.y) < 0.9 else Vector3.RIGHT)
	y = y.normalized()
	return Basis(x, y, x.cross(y))


## Where it is in this hand, how it is turned there, and what the fingers do: [at, in_hand, turn, fingers].
static func fit(arms: Object, is_right: bool, h: Dictionary) -> Array:
	var s := 1.0 if is_right else -1.0
	var out := Vector3(-s, 0, 0)       # out of the palm
	var thumb := Vector3(0, -0.28, -0.96)
	var ahead := Vector3.DOWN          # where the fingers point
	var r: float = h.get("r", 0.012)
	var p: Vector3 = h.get("at", Vector3.ZERO)
	var along: Vector3 = h.get("along", Vector3.UP)
	match h.kind:
		"ball":
			return [p, arms.fist(is_right, r), _match(Vector3.UP, Vector3.FORWARD, out, ahead), arms.round_it(r)]
		"cup":
			return [p, arms.fist(is_right, r), _match(Vector3.UP, Vector3.FORWARD, Vector3.FORWARD, ahead), arms.round_it(r)] # (full: `place` keeps it level)
		"bar", "lead":
			var t := _match(along, h.away, thumb, out) if h.has("away") else _match(along, h.get("edge", Vector3.RIGHT), thumb, ahead)
			return [p, arms.fist(is_right, r), t, arms.round_it(r)]
		"pen":
			return [p, arms.pinch(is_right), _match(along, h.get("flat", Vector3.BACK), Vector3(-0.82 * s, -0.56, -0.12), Vector3.FORWARD), arms.GRIPS.pinch]
		"pinch":
			return [p, arms.pinch(is_right), _match(along, h.get("flat", Vector3.UP), Vector3(-s, 0, 0), Vector3(0, -0.61, -0.79)), arms.GRIPS.pinch]
		"edge":
			return [p, arms.rim(is_right), _match(along, h.get("flat", Vector3.UP), Vector3(-0.81 * s, -0.59, 0), Vector3(-0.59 * s, 0.81, 0)), arms.GRIPS.edge]
		"lies":
			return [p, arms.palm(is_right) + out * 0.004, _match(Vector3.UP, Vector3.FORWARD, out, ahead), arms.GRIPS.flat]
	return [p, arms.fist(is_right, r), Basis(), arms.round_it(r)] # hook: it hangs


## It is in this hand from now on.
func take(what: Node3D, person: Node3D, is_right: bool, opts := {}) -> void:
	thing = what
	who = person
	right = is_right
	how = how_of(what).duplicate()
	how.merge(opts, true)
	_fit()
	top_level = true
	_layer = thing.get("collision_layer") if thing.get("collision_layer") else 1
	if thing is CollisionObject3D:
		thing.collision_layer = 0 # (the echo finds it in the hand, not in the world: scanner.gd)
	if how.kind == "lead":
		_from = thing.global_transform
		local = opts.get("local", person.frame().affine_inverse() * thing.global_transform)
	else:
		_closes()
		_fresh = true
	_k = 1.0 if opts.get("at_once", false) else 0.0
	_was = thing.global_position
	thing.set_meta("holder", self)
	_wear()


func _fit() -> void:
	var f := fit(who.arms, right, how)
	at = f[0]
	in_hand = f[1]
	turn = f[2]
	fingers = f[3]


func in_one_hand() -> bool:
	return how.kind not in ["back", "lead"]


## Nobody has it any more: it stays where it is, or is laid down there in a moment. What the echo
## showed of it stays on it for as long as it lies still.
func leave(to: Variant = null) -> void:
	held = false
	if thing is CollisionObject3D:
		thing.collision_layer = _layer
	thing.remove_meta("holder")
	_stood = thing.global_position
	if to is Transform3D:
		_lands = to
		_leaves = thing.global_transform
		_stood = to.origin
		_k = 0.0


## Where a hand has to be to take a thing, as it lies there: [place, how] for arms.gd.
static func reach(arms: Object, what: Node3D, is_right: bool, opts: Dictionary, me: Transform3D) -> Array:
	var h := how_of(what).duplicate()
	h.merge(opts, true)
	var f := fit(arms, is_right, h)
	var s := 1.0 if is_right else -1.0
	var to := (what.global_transform * (f[0] as Vector3) - me * Vector3(0.18 * s, 1.0, 0.0)) # from the shoulder, or about there
	var flat := Vector3(to.x, 0, to.z).normalized()
	var out := {"tip": f[1], "grip": f[3]}
	match h.kind:
		"cup":
			var up := what.global_basis.y.normalized()
			if absf(up.y) > 0.6:
				out["thumb"] = up if up.y > 0.0 else -up
			else: # it has fallen over: round it, from above
				out["tool"] = (f[2] as Basis) * Vector3.UP
				out["aim"] = up * (1.0 if up.dot((me.basis * Vector3(-s, 0, -0.4)).normalized()) > -0.75 else -1.0) # (whichever way round is easier for the wrist)
				out["palm"] = Vector3.DOWN + flat * 0.25
		"ball":
			out["palm"] = Vector3.DOWN + flat * 0.35
		"hook":
			out["aim"] = Vector3.DOWN + flat * 0.3
		"lies":
			out["palm"] = Vector3.DOWN
			out["tip"] = arms.fist(is_right, 0.02)
			out["grip"] = "cup"
		"lead":
			pass
		_: # by its long side, from above
			var along: Vector3 = what.global_basis.orthonormalized() * (h.get("along", Vector3.UP) as Vector3)
			if absf(along.y) < 0.75:
				out["tool"] = (f[2] as Basis) * (h.get("along", Vector3.UP) as Vector3)
				out["aim"] = along
			out["palm"] = Vector3.DOWN + flat * 0.25
	return [[what, f[0]], out] # (it may be moving)


## Where the hand has to be for the thing in it to be there: [place, how] for arms.gd. A place alone
## leaves it to them how they turn it, a Transform3D does not (but a cup or a ball is round).
func at_place(there: Variant, is_right := true) -> Array:
	if not there is Transform3D: # (or [a joint, a point on it])
		return [there, {"tip": in_hand}]
	var xf: Transform3D = there
	var out := {"tip": in_hand}
	match how.kind:
		"cup":
			out["thumb"] = xf.basis.y.normalized()
		"ball", "hook", "lies":
			out["palm"] = Vector3.DOWN
		_:
			out["turn"] = xf.basis.orthonormalized() * turn.transposed()
	return [xf * at, out]


## The hand, without its size (some people are smaller, what they hold is not).
func _hand() -> Transform3D:
	var h: Node3D = who.hand_r if right else who.hand_l
	return Transform3D(h.global_basis.orthonormalized(), h.global_transform * in_hand)


## A point of the thing, as the hand sees it (for arms.gd: what has to get there).
func point(p: Vector3) -> Vector3:
	return in_hand + turn * (p - at) / who.global_basis.get_scale().x


## Every frame, by whoever has it, when their arm is where it is.
func place(delta: float) -> void:
	if not held or how.kind == "lead":
		return
	if _fresh: # (only now is the arm where it is in this frame: it was taken while they were still being moved)
		_fresh = false
		if _k < 1.0:
			_closes()
	_k = minf(1.0, _k + delta / _settles)
	var h := _hand()
	var to: Transform3D
	match how.kind: # (what leads has gone ahead: `lead`)
		"back":
			var c: Node3D = how.get("on", who.chest)
			var b := c.global_basis.orthonormalized() * Basis(Vector3.UP, float(how.get("yaw", 0.0))) * Basis(Vector3.RIGHT, float(how.get("tilt", 0.12)))
			to = Transform3D(b, c.global_transform * Vector3(0, float(how.get("up", -0.27)), float(how.get("off", 0.2))))
			if how.has("local"):
				to = c.global_transform.orthonormalized() * (how.local as Transform3D)
		"hook":
			to = _hangs(h, delta)
		_:
			var b := Basis(Vector3.UP, who.global_rotation.y) if thing.has_meta("full") else h.basis * turn
			to = Transform3D(b, h.origin - b * at)
	if _k < 1.0:
		var k := smoothstep(0.0, 1.0, _k)
		to = (h * _from).interpolate_with(to, k) if how.kind != "back" else thing.global_transform.interpolate_with(to, k)
	if how.kind == "hook" and not how.has("pitch"): # (whoever bends down with a bag in his hand puts it on the floor)
		to.origin.y = maxf(to.origin.y, who.global_position.y - box().position.y + 0.004)
	thing.global_transform = to


## Before the arms move: it goes where the story has it, and both hands are on it.
func lead(delta: float) -> void:
	if not held or how.kind != "lead":
		return
	_k = minf(1.0, _k + delta / maxf(float(how.get("t", 0.5)), 0.01))
	var me: Transform3D = who.frame()
	var to := me * local
	if _k < 1.0: # (_from: where it was in the world)
		to = _from.interpolate_with(to, smoothstep(0.0, 1.0, _k))
	thing.global_transform = to
	var b := to.basis.orthonormalized()
	var hands: Array = how.hands
	for i in 2:
		var is_right: bool = (i == 0) == bool(how.get("right_first", true))
		var w := {"glue": true, "out": how.get("out", 0.55), "stay": how.get("stay", false)}
		var spot: Vector3 = to * (hands[i] as Vector3)
		if how.has("along"): # a handle
			w["tip"] = who.arms.fist(is_right, how.r)
			w["grip"] = how.r
			w["tool"] = Vector3(0, -0.28, -0.96)
			w["aim"] = b * (how.along as Vector3)
		else: # between two flat hands
			w["tip"] = who.arms.palm(is_right)
			w["grip"] = "flat"
			w["palm"] = b * -(hands[i] as Vector3)
		who.arms.want(is_right, spot, w)


## From two fingers, straight down, with the way they walk still in it.
func _hangs(h: Transform3D, delta: float) -> Transform3D:
	var p := h.origin
	var dt := clampf(delta, 0.001, 0.05)
	var v := (p - _was) / dt
	if v.length() > 6.0:
		v = Vector3.ZERO
	var a := ((v - _v) / dt).limit_length(12.0)
	_was = p
	_v = v
	if not how.has("yaw") and not how.has("pitch") and box().size.x > box().size.z * 1.4: # (a bag: across their front, if that is where the hand is; beside them it hangs along the leg)
		var mine := who.global_basis.orthonormalized().inverse() * (p - who.global_position)
		_yaw = move_toward(_yaw, PI * 0.5 if absf(mine.x) > 0.04 + maxf(-mine.z, 0.0) * 0.7 else 0.0, dt * 5.0)
	var push := Basis(Vector3.UP, who.global_rotation.y + _yaw).transposed() * a
	_swing_v += (Vector2(push.z, -push.x) * 1.1 - _swing * 30.0 - _swing_v * 3.2) * dt
	_swing = (_swing + _swing_v * dt).limit_length(0.5)
	var b := _upright()
	return Transform3D(b, p - b * at)


var _yaw := 0.0

func _upright() -> Basis:
	return Basis(Vector3.UP, who.global_rotation.y + float(how.get("yaw", _yaw))) * Basis.from_euler(Vector3(_swing.x, 0, _swing.y)) * Basis(Vector3.RIGHT, float(how.get("pitch", 0.0)))


## Its whole box, as it stands.
var _box: AABB

func box() -> AABB:
	if _box.size == Vector3.ZERO:
		_box = Loose.shapes_of(thing)[1]
	return _box


# --- What of it could be in something (clear.gd) ----------------------------------

var _solid: Array = []           # its shapes, and where they are in it


func solid() -> Array:
	if _solid.is_empty() and thing is CollisionObject3D:
		var inv := thing.global_transform.affine_inverse()
		for c in thing.find_children("*", "CollisionShape3D", true, false):
			if c.shape and _solid.size() < 3:
				_solid.append([c.shape, inv * c.global_transform])
	return _solid


## Where it is, with the hand where it is now.
func would_be() -> Transform3D:
	var h := _hand()
	var b := Basis(Vector3.UP, who.global_rotation.y) if thing.has_meta("full") else _upright() if how.kind == "hook" else h.basis * turn
	return Transform3D(b, h.origin - b * at)


## The same as a few balls in a row, for what is round itself (flesh.gd): where, how big.
var _beads: Array = []

func beads() -> Array:
	if _beads.is_empty():
		for one in solid():
			var box: AABB = (one[0] as Shape3D).get_debug_mesh().get_aabb()
			var ax := box.size.max_axis_index()
			var thick := (box.size.x + box.size.y + box.size.z - box.size[ax]) * 0.25
			var long := maxf(box.size[ax] * 0.5 - thick, 0.0)
			var n := clampi(ceili(long / maxf(thick, 0.02)) + 1, 1, 6)
			for i in n:
				var p := box.get_center()
				if n > 1:
					p[ax] += lerpf(-long, long, float(i) / (n - 1))
				_beads.append([(one[1] as Transform3D) * p, thick])
	return _beads


## How far it comes down under the hand.
func hangs_down() -> float:
	var low := 0.0
	var y := _hand().origin.y
	for one in solid():
		var box: AABB = (thing.global_transform * (one[1] as Transform3D)) * (one[0] as Shape3D).get_debug_mesh().get_aabb()
		low = maxf(low, y - box.position.y)
	return minf(low, 0.3)


# --- What you see of it ---------------------------------------------------------

func _wear() -> void:
	var yours: bool = "yours" in who # (so near, there have to be more of them)
	var looks := _looks_of(thing, 5200 if yours else 2100)
	for way in ["scan", "live"]:
		var i := MultiMeshInstance3D.new()
		i.multimesh = looks[0]
		_draw_with(way, i, Figure.DOT_LAYER)
	var b := MeshInstance3D.new()
	b.mesh = looks[1]
	_draw_with("black", b, Figure.BLACK_LAYER)
	add_to_group("figures")
	_mat.live.set_shader_parameter("fire_me", -1)
	if yours:
		_mat.live.set_shader_parameter("fire_me", 5) # (own.gd)
		_mat.live.set_shader_parameter("finest", 0.0038)
		_mat.black.set_shader_parameter("behind", 0.16)
		_mat.live.set_shader_parameter("touch_from", Vector3(0, 0.8, 0))


## (yours: last of all in a frame, when your eyes are where they are, and so is this)
func show_now(much: float, tint: Color) -> void:
	_pose_rows()
	for way in _mat:
		_mat[way].set_shader_parameter("bones", _rows)
	_mat.live.set_shader_parameter("gain", much)
	_mat.live.set_shader_parameter("wash", Vector3(tint.r, tint.g, tint.b))
	thing.force_update_transform()
	for c in thing.get_children():
		if c is Node3D:
			c.force_update_transform()


func _draw_with(way: String, i: GeometryInstance3D, layer: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/figure_%s.gdshader" % way)
	i.material_override = m
	i.layers = 1 << (layer - 1)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.top_level = true
	i.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(i)
	_inst[way] = i
	_mat[way] = m


## Dots all over it, closer along its edges, each with the way its surface faces; and its shape, black.
static func _looks_of(what: Node3D, many := 2100) -> Array:
	var key := what.get_instance_id() * 2 + (1 if many > 2100 else 0)
	if _cache.has(key):
		return _cache[key]
	var inv := what.global_transform.affine_inverse()
	var corners := PackedVector3Array() # three for every triangle
	var ways := PackedVector3Array()    # where it faces
	var areas := PackedFloat32Array()
	var all := 0.0
	for c in what.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.layers & 1 == 0: # (only what it is made of, not what hides or shows it)
			continue
		var f := inv * mi.global_transform * mi.mesh.get_faces()
		for i in range(0, f.size() - 2, 3):
			var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i])
			var twice := n.length()
			if twice > 2.0e-9:
				corners.append(f[i])
				corners.append(f[i + 1])
				corners.append(f[i + 2])
				ways.append(n / twice)
				areas.append(twice * 0.5)
				all += twice * 0.5
	var gap := clampf(sqrt(all / many), 0.0019 if many <= 2100 else 0.0014, 0.0085 if many <= 2100 else 0.0058)
	var at := PackedVector3Array() # the dots: where, which way out, how big, how plain
	var out_of := PackedVector3Array()
	var big := PackedFloat32Array()
	var plain := PackedFloat32Array()
	var due := 0.0
	var k := 0
	for t in areas.size():
		var flat := smoothstep(0.0009, 0.004, areas[t]) # (paper, cardboard: its edges tell you what it is)
		var g := gap * (1.0 + 1.1 * flat)
		due += areas[t] / (g * g)
		while due >= 1.0:
			due -= 1.0
			k += 1
			var u := sqrt(fposmod(0.5 + k * 0.7548776662, 1.0)) # evenly, not at random: no holes, no clumps
			var v := fposmod(0.5 + k * 0.5698402910, 1.0)
			at.append(corners[t * 3] * (1.0 - u) + corners[t * 3 + 1] * (u * (1.0 - v)) + corners[t * 3 + 2] * (u * v))
			out_of.append(ways[t])
			big.append(g / 0.012)
			plain.append(lerpf(0.82, 0.3 if many > 2100 else 0.45, flat))
	for e in Outline.edges(what): # its edges, so that you know at once what it is
		if e[3] != null and (e[2] as Vector3).dot(e[3]) > 0.8:
			continue
		var from: Vector3 = e[0]
		var to: Vector3 = e[1]
		var n: Vector3 = e[2] if e[3] == null else ((e[2] as Vector3) + (e[3] as Vector3)).normalized()
		var steps := maxi(int(from.distance_to(to) / (gap * 0.55)), 1)
		for i in steps:
			at.append(from.lerp(to, (i + 0.5) / steps))
			out_of.append(n)
			big.append(gap / 0.012)
			plain.append(1.0)
	var dots := PackedFloat32Array()
	dots.resize(at.size() * 16)
	var o := 0
	for i in at.size():
		var p := at[i]
		var n := out_of[i]
		dots[o] = n.x
		dots[o + 2] = 1.0
		dots[o + 3] = p.x
		dots[o + 4] = n.y
		dots[o + 7] = p.y
		dots[o + 8] = n.z
		dots[o + 10] = big[i]
		dots[o + 11] = p.z
		dots[o + 12] = randf()
		dots[o + 13] = 5.0
		dots[o + 14] = plain[i]
		o += 16
	var out := [Figure._multimesh(dots), Figure.plain_mesh(corners, ways), dots]
	_cache[key] = out
	return out


func _process(delta: float) -> void:
	if not is_instance_valid(thing):
		queue_free()
		return
	if _lands != null:
		_k = minf(1.0, _k + delta / SETTLES)
		thing.global_transform = _leaves.interpolate_with(_lands, smoothstep(0.0, 1.0, _k))
		if _k >= 1.0:
			_lands = null
	_pose_rows()
	for way in _mat:
		_mat[way].set_shader_parameter("bones", _rows)
	if not held:
		_inst.live.visible = false
		_inst.black.visible = false


func _pose_rows() -> void:
	var t := thing.global_transform
	var b := t.basis
	_rows[0] = Vector4(b.x.x, b.y.x, b.z.x, t.origin.x)
	_rows[1] = Vector4(b.x.y, b.y.y, b.z.y, t.origin.y)
	_rows[2] = Vector4(b.x.z, b.y.z, b.z.z, t.origin.z)


# What the senses tell it: as figure.gd, and with whoever holds it.

func capture(origin: Vector3, basis_: Basis, depth: Texture2D, t0: float, c: Dictionary) -> void:
	if not held and _lands == null: # (from here on it is a thing in the world again, and the echo finds it there)
		remove_from_group("figures")
		queue_free()
		return
	if held and "yours" in who: # (you have it in your hand: it shows anyway)
		return
	_pose_rows()
	var m: ShaderMaterial = _mat.scan
	m.set_shader_parameter("bones", _rows)
	m.set_shader_parameter("caught", _rows.duplicate())
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("basis_x", basis_.x)
	m.set_shader_parameter("basis_z", basis_.z)
	m.set_shader_parameter("scan_data", depth)
	m.set_shader_parameter("t0", t0)
	for k in c:
		m.set_shader_parameter(k, c[k])
	_caught = is_visible_in_tree() and thing.global_position.distance_to(origin) < float(c.max_dist) + 0.5
	_reached = t0 + thing.global_position.distance_to(origin) / float(c.wave_speed)
	_stood = thing.global_position
	_left = 1.0


func tick(now: float, fade: float, tremble: float) -> void:
	if held: # its light goes when theirs does
		_left = minf(_left, who.figure._left) if who.figure._captured else (_left if thing.global_position.distance_to(_stood) < 0.2 else maxf(0.0, _left - (now - _clock) / 0.7))
	elif _lands == null and thing.global_position.distance_to(_stood) > 0.05:
		_left = 0.0
	_clock = now
	fade *= _left
	_inst.scan.visible = _caught and fade > 0.0
	if not held and _lands == null and (not _caught or fade <= 0.0):
		remove_from_group("figures")
		queue_free()
		return
	for way in ["scan", "live"]:
		_mat[way].set_shader_parameter("now", now)
		_mat[way].set_shader_parameter("tremble", 0.0 if who and who.figure.steady else tremble)
	_mat.scan.set_shader_parameter("fade", fade)
	if held:
		_mat.live.set_shader_parameter("touch_k", clampf((who.figure._touch_until - now) / 0.5, 0.0, 1.0))
		for k in ["touch_at", "touch_far", "touch_t0"]: # (whatever touches them shows this too, if it is that near)
			_mat.live.set_shader_parameter(k, who.figure._mat.live.get_shader_parameter(k))


func set_ambient(pos: Array[Vector4], radius: PackedFloat32Array, lo: PackedVector3Array, hi: PackedVector3Array) -> void:
	_mat.live.set_shader_parameter("amb", pos)
	_mat.live.set_shader_parameter("amb_r", radius)
	_mat.live.set_shader_parameter("amb_lo", lo)
	_mat.live.set_shader_parameter("amb_hi", hi)


## Their voice lights what they have in front of their face.
func set_voice(level: float, from: Vector3, blow: Vector3) -> void:
	_mat.live.set_shader_parameter("voice", level)
	_mat.live.set_shader_parameter("mouth", from)
	_mat.live.set_shader_parameter("blow", blow)


func set_rain(level: float) -> void:
	_mat.live.set_shader_parameter("rain", level)
