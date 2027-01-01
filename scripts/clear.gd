extends RefCounted
## What keeps arms out of things. arms.gd knows where a hand should be, and how people move it there; this
## knows what is in the way.
##  - Before it sets out (`way_round`): with a table in between, a hand goes over its edge, not through it.
##  - When the arm is where it would be (`go`), it is held against everything that is there: their own body
##    and everybody else's (flesh.gd: round, so there is always a way out along the skin), and the house and
##    its things. The elbow gives way to what the forearm meets, the wrist to what the hand and the thing in
##    it meet, and the bones stay as long as they are. So a palm lies on a table, a forearm on its edge, and
##    an elbow finds its place beside a big belly.
##  - Where the hand should be does not change by it: nothing swings up, and nothing drifts.

const Held := preload("res://scripts/held.gd")
const Flesh := preload("res://scripts/flesh.gd")

const WORLD := 0b1
const PEOPLE := 0b10
const GIVES := 0.003             # so deep is only touching
const MOST := 0.26               # further than that something else is wrong
const FAR := 8.0                 # who is further away than that is a few dots
const QUICK := 3.5               # how fast an arm is pushed (m/s)
## How thick they are, sleeve and all, pressed against something: elbow, wrist, hand.
const THICK := {"father": [0.058, 0.040, 0.034], "danny": [0.044, 0.034, 0.022], "ruth": [0.050, 0.038, 0.030],
	"mother": [0.031, 0.022, 0.026], "mara": [0.034, 0.027, 0.021]}
const BODY := ["hips", "spine", "chest", "neck", "head", "hipL", "knL", "hipR", "knR", "shL", "elL", "haL", "shR", "elR", "haR"]

static var never: Array[RID] = [] # what is no obstacle to anybody (the player's own capsule)
static var on := true


class One:
	var m: RefCounted              # arms.gd, its Arm
	var e := Vector3.ZERO          # how far the elbow keeps out of the way (their space)...
	var h := Vector3.ZERO          # ...and the hand
	var free := false              # nothing was near it when it was last looked at
	var to_e := Vector3.ZERO       # what that asked of them
	var to_h := Vector3.ZERO
	var looked := 0.0              # when


## Something round that is near an arm.
class Near:
	var at: Transform3D
	var inv: Transform3D
	var tube: Flesh.Tube
	var x := 0.0                   # which way out of it, if one is deep in it
	var z := -1.0
	var big := 1.0
	var trunk := false             # (the upper arm hangs on it)
	var held := false              # the hand is round it: only the forearm keeps out of it


var who: Node3D
var yours := false
var _arms: Array[One] = []
var _mine: Array[RID] = []
var _body: Array = []            # [the joint, its Tube, its name] of what they are made of
var _n := randi() % 3
var _spared := {}                # a thing they have just let go of -> until when it does not push the hand away
var _t := 0.0
var _q := PhysicsShapeQueryParameters3D.new()
var _wide := CapsuleShape3D.new()
var _fore := CapsuleShape3D.new()
var _hand := CapsuleShape3D.new()
var _thick: Array
var _rids := {}                  # a thing -> its bodies
var _names := {}                 # a joint -> which bone it is


func setup(person: Node3D) -> void:
	who = person
	yours = "yours" in who
	var bones: Array = who.figure.body.bones
	for i in who.figure.joints.size():
		var j: Node3D = who.figure.joints[i]
		if String(bones[i]) in BODY and Flesh.tube(who.figure, i):
			_body.append([j, Flesh.tube(who.figure, i), String(bones[i])])
		for c in j.get_children():
			if c.has_meta("bone"):
				_mine.append(c.get_rid())
	for m: RefCounted in [who.arms.r, who.arms.l]:
		var s := One.new()
		s.m = m
		_arms.append(s)
	_thick = THICK.get(who.look, THICK.danny)
	_fore.radius = (_thick[0] + _thick[1]) * 0.5
	_hand.radius = _thick[2]


## They let go of this just now: the hand is still round it.
func spare(thing: Node3D) -> void:
	_spared[thing] = _t + 0.45


# --- Every frame ----------------------------------------------------------------

func go(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	_n += 1
	var me: Transform3D = who.arms.space()
	var cam := who.get_viewport().get_camera_3d()
	var near := on and who.visible and me.origin.y > -10.0 and cam != null and me.origin.distance_squared_to(cam.global_position) < FAR * FAR
	for s in _arms:
		if near:
			_arm(s, delta, me)
		else:
			s.e = Vector3.ZERO
			s.h = Vector3.ZERO


func _arm(s: One, delta: float, me: Transform3D) -> void:
	var m := s.m
	var in_it: Held = who.in_hand(m.right)
	if in_it and in_it._k < 1.0:
		in_it = null
	if s.free and m.loose > 0.99 and in_it == null and (_n + int(m.right)) % 3 != 0: # (it hangs, and there was nothing)
		return
	var from: Vector3 = m.sh.global_position
	var elbow: Vector3 = m.el.global_position
	var wrist: Vector3 = m.ha.global_position
	var hand: Basis = m.ha.global_basis
	var big := me.basis.get_scale().x
	var reach := hand.orthonormalized() * Vector3(0, -0.072 * who.arms.size * big, 0)
	var inv := me.basis.inverse()
	if not yours and (_n + int(m.right)) % 2 == 0 and _t - s.looked < 0.045: # (every other time will do)
		_keeps(s, delta, me, from, elbow, wrist, hand)
		return
	s.looked = _t
	var a := from.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	var skip := _not_for(m)
	var space := who.get_world_3d().direct_space_state
	var there := Transform3D()
	var beads: Array = []
	if in_it:
		there = in_it.would_be()
		beads = in_it.beads()
	# What is near it at all?
	var near: Array[Near] = []
	_own(near, m, from, elbow, wrist + reach, big, there, beads)
	_wide.radius = _thick[0] * big + 0.05
	_wide.height = elbow.distance_to(wrist + reach) + _wide.radius * 2.0
	_q.collision_mask = WORLD | PEOPLE
	_q.exclude = skip
	_q.shape = _wide
	_q.transform = _stick(elbow, wrist + reach)
	var solid := _others(near, space.intersect_shape(_q, 12), from)
	if in_it:
		for one in in_it.solid():
			_q.shape = one[0]
			_q.transform = there * (one[1] as Transform3D)
			solid = _others(near, space.intersect_shape(_q, 6), from) or solid
	s.free = near.is_empty() and not solid
	# Out of all of it. Every time round, the bones are as long again as they are.
	var e := elbow
	var w := wrist
	if not s.free:
		for again in 4:
			var de := Vector3.ZERO
			var dw := Vector3.ZERO
			for k: float in [0.62, 0.86]: # the upper arm: there is only the trunk to keep out of
				de += _out(near, from.lerp(e, k) + de * k, _thick[0] * big, true) / k
			for k: float in [0.08, 0.4, 0.7, 1.0]:
				var d := _out(near, e.lerp(w, k) + de * (1.0 - k) + dw * k, lerpf(_thick[0], _thick[1], k) * big, false, k > 0.8)
				var c := (1.0 - k) * (1.0 - k) + k * k
				de += d * ((1.0 - k) / c)
				dw += d * (k / c)
			for k: float in [0.5, 1.0]:
				dw += _out(near, w + reach * k + dw, _thick[2] * big, false, true)
			for one in beads:
				dw += _out(near, there * (one[0] as Vector3) + (w - wrist) + dw, one[1], false)
			if solid:
				var at := e + de
				var along := w + dw - at
				_fore.height = along.length() * 0.75 + _fore.radius * 2.0
				var asks := _off(space, _fore, _stick(at + along * 0.25, at + along), at, along)
				de += asks[0]
				dw += asks[1]
				_hand.height = reach.length() + _hand.radius * 2.0
				dw += _off(space, _hand, _stick(w + dw, w + dw + reach), Vector3.ZERO, Vector3.ZERO)[1]
				if in_it:
					for one in in_it.solid():
						var to := there * (one[1] as Transform3D)
						to.origin += w - wrist + dw
						dw += _off(space, one[0], to, Vector3.ZERO, Vector3.ZERO)[1]
			if de.length_squared() + dw.length_squared() < 1.0e-6:
				break
			w = from + (w + dw - from).limit_length((a + b) * 0.998)
			e = _knee(from, a, b, w, e + de, elbow)
	s.to_e = (inv * (e - elbow)).limit_length(MOST)
	s.to_h = (inv * (w - wrist)).limit_length(MOST)
	_keeps(s, delta, me, from, elbow, wrist, hand)


## Out of it at once, back again without haste.
func _keeps(s: One, delta: float, me: Transform3D, from: Vector3, elbow: Vector3, wrist: Vector3, hand: Basis) -> void:
	s.e = _ease(s.e, s.to_e, delta)
	s.h = _ease(s.h, s.to_h, delta)
	if s.e.length_squared() + s.h.length_squared() > 1.0e-6:
		_bend(s.m, from, elbow, wrist, hand, elbow + me.basis * s.e, wrist + me.basis * s.h)


static func _ease(is_at: Vector3, to: Vector3, delta: float) -> Vector3:
	if to.length() < is_at.length() * 0.98:
		return is_at.lerp(to, 1.0 - exp(-delta * 12.0))
	return is_at.move_toward(to, QUICK * delta)


## Which of their own bones are near. Not the ones this arm is made of, and not what the hand is round.
func _own(near: Array[Near], m: RefCounted, from: Vector3, elbow: Vector3, tip: Vector3, big: float, there: Transform3D, beads: Array) -> void:
	var side := "R" if m.right else "L"
	var grips := _grips(m)
	var chest: Node3D = who.chest
	var behind: bool = (chest.global_transform.affine_inverse() * tip).z > 0.06 # (a hand on the back)
	var along := tip - elbow
	var long := maxf(along.length_squared(), 1.0e-6)
	for one in _body:
		var n: String = one[2]
		if n in ["sh" + side, "el" + side, "ha" + side]:
			continue
		var j: Node3D = one[0]
		var t: Flesh.Tube = one[1]
		var at := j.global_transform
		var mid := at * t.mid
		var far: float = (t.far + _thick[0]) * big + 0.02
		var close := elbow + along * clampf((mid - elbow).dot(along) / long, 0.0, 1.0)
		var is_near: bool = close.distance_squared_to(mid) < far * far or from.lerp(elbow, 0.75).distance_squared_to(mid) < far * far
		if not is_near:
			for bead in beads:
				if mid.distance_to(there * (bead[0] as Vector3)) < t.far * big + bead[1] + 0.02:
					is_near = true
					break
		if not is_near:
			continue
		var o := Near.new()
		o.at = at
		o.inv = at.affine_inverse()
		o.tube = t
		o.big = big
		o.trunk = n in ["spine", "chest", "neck", "head"]
		o.held = j in grips
		o.x = 0.4 * m.s
		o.z = 1.0 if behind and n in ["hips", "spine", "chest"] else -1.0
		near.append(o)


## Of everybody else and of the house. Is there anything solid?
func _others(near: Array[Near], hits: Array[Dictionary], from: Vector3) -> bool:
	var solid := false
	for hit in hits:
		var c: Node3D = hit.collider
		if not c.has_meta("bone"):
			solid = true
			continue
		var t := Flesh.tube(c.get_meta("figure"), c.get_meta("bone"))
		if t == null:
			continue
		var o := Near.new()
		o.at = (c.get_parent() as Node3D).global_transform
		o.inv = o.at.affine_inverse()
		o.tube = t
		o.big = o.at.basis.get_scale().x
		var mine := o.inv * from - t.mid # (out on my side of them)
		var way := Vector2(mine.x, mine.z).normalized()
		o.x = way.x
		o.z = way.y
		near.append(o)
	return solid


func _out(near: Array[Near], p: Vector3, thick: float, trunk: bool, hand := false) -> Vector3:
	var all := Vector3.ZERO
	for o in near:
		if trunk and not o.trunk or hand and o.held:
			continue
		var d := Flesh.out(o.tube, o.inv * (p + all), thick / o.big, o.x, o.z)
		if d != Vector3.ZERO:
			all += o.at.basis * d
	return all if all.length_squared() > GIVES * GIVES else Vector3.ZERO


## Out of the house and its things: what that asks of the elbow, and of the wrist.
func _off(space: PhysicsDirectSpaceState3D, shape: Shape3D, at: Transform3D, elbow: Vector3, along: Vector3) -> Array[Vector3]:
	_q.shape = shape
	_q.transform = at
	_q.collision_mask = WORLD
	var pts := space.collide_shape(_q, 6)
	var de := Vector3.ZERO
	var dw := Vector3.ZERO
	for i in range(0, pts.size() - 1, 2):
		var d := pts[i + 1] - pts[i]
		var deep := d.length()
		if deep < GIVES:
			continue
		var n := d / deep
		var k := 1.0 if along == Vector3.ZERO else clampf((pts[i] - elbow).dot(along) / along.length_squared(), 0.0, 1.0)
		var need := deep - (de * (1.0 - k) + dw * k).dot(n)
		if need > 0.0:
			var c := (1.0 - k) * (1.0 - k) + k * k
			de += n * (need * (1.0 - k) / c)
			dw += n * (need * k / c)
	return [de, dw]


## Not in the way: all of themselves (that is seen to apart), what the hand is about to take or has just put
## down, and you, who are not really there.
func _not_for(m: RefCounted) -> Array[RID]:
	var out: Array[RID] = _mine + never
	if m.place is Array and m.place[0] is Node3D and is_instance_valid(m.place[0]):
		var grips := _grips(m)
		if grips.is_empty() and _bone_of(m.place[0]) == "":
			out.append_array(_bodies(m.place[0]))
		for j in grips:
			for c in j.get_children():
				if c is CollisionObject3D:
					out.append(c.get_rid())
	for t in _spared.keys():
		if _t > _spared[t] or not is_instance_valid(t):
			_spared.erase(t)
		else:
			out.append_array(_bodies(t))
	return out


## A hand round somebody's arm (or their own) is not pushed off it: that joint, and the ones next to it.
func _grips(m: RefCounted) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if not m.led or not m.place is Array or not m.place[0] is Node3D or not is_instance_valid(m.place[0]):
		return out
	var j: Node3D = m.place[0]
	if _bone_of(j).left(2) in ["sh", "el", "ha"]:
		out.append(j)
		if _bone_of(j.get_parent()).left(2) in ["sh", "el"]:
			out.append(j.get_parent())
		for c in j.get_children():
			if _bone_of(c).left(2) in ["el", "ha"]:
				out.append(c)
	return out


## Which bone of somebody this joint is ("" if it is something else).
func _bone_of(n: Node) -> String:
	var id := n.get_instance_id()
	if not _names.has(id):
		_names[id] = ""
		for c in n.get_children():
			if c.has_meta("bone"):
				_names[id] = String(c.get_meta("figure").body.bones[c.get_meta("bone")])
		for one in _body: # (you have no hulls)
			if one[0] == n:
				_names[id] = one[2]
	return _names[id]


func _bodies(thing: Node3D) -> Array[RID]:
	var id := thing.get_instance_id()
	if not _rids.has(id):
		var out: Array[RID] = []
		if thing is CollisionObject3D:
			out.append(thing.get_rid())
		elif thing.get_parent() is CollisionObject3D:
			out.append(thing.get_parent().get_rid())
		for c in thing.find_children("*", "CollisionObject3D", true, false):
			out.append(c.get_rid())
		_rids[id] = out
	return _rids[id]


## Where the elbow is, with the wrist there: as near as it gets to where it should be.
static func _knee(from: Vector3, a: float, b: float, wrist: Vector3, should: Vector3, was: Vector3) -> Vector3:
	var to := wrist - from
	var far := clampf(to.length(), absf(a - b) + 0.02, (a + b) * 0.998)
	var dir := to.normalized()
	var pole := should - from
	pole -= dir * pole.dot(dir)
	if pole.length_squared() < 0.0001:
		pole = was - from
		pole -= dir * pole.dot(dir)
		if pole.length_squared() < 1.0e-6:
			pole = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	return from + dir * (a * c) + pole.normalized() * (a * sqrt(1.0 - c * c))


## The joints, so that the elbow and the wrist are there. The hand stays turned as it was.
static func _bend(m: RefCounted, from: Vector3, elbow: Vector3, wrist: Vector3, hand: Basis, elbow_to: Vector3, wrist_to: Vector3) -> void:
	var a := from.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	var e := _knee(from, a, b, wrist_to, elbow_to, elbow)
	var to := wrist_to - from
	to = from + to.normalized() * clampf(to.length(), absf(a - b) + 0.02, (a + b) * 0.998)
	# (Turned, and nothing else. Whatever is not quite a turn would be there again in the next frame, and a
	# little bigger: after a minute their hand was as big as the house.)
	var up: Basis = (m.sh.get_parent() as Node3D).global_basis.orthonormalized()
	var one := Basis(_arc(elbow - from, e - from))
	var s: Basis = one * m.sh.global_basis.orthonormalized()
	var f: Basis = Basis(_arc(one * (wrist - elbow), to - e)) * one * m.el.global_basis.orthonormalized()
	m.sh.basis = (up.transposed() * s).orthonormalized()
	m.el.basis = (s.transposed() * f).orthonormalized()
	m.ha.basis = (f.transposed() * hand.orthonormalized()).orthonormalized()


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized()
	b = b.normalized()
	return Quaternion.IDENTITY if a.dot(b) > 0.9999995 or a.dot(b) < -0.9995 else Quaternion(a, b)


static func _stick(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)


# --- Before it sets out -----------------------------------------------------------

## From here to there (world), with something under the hand (`below`: how far what it holds hangs down): what
## has to be added halfway (as sin² over the time it takes) so that it goes round an edge that is in between.
func way_round(m: RefCounted, from: Vector3, to: Vector3) -> Vector3:
	if not on or from.distance_squared_to(to) < 0.01:
		return Vector3.ZERO
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD, _not_for(m))
	var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider is Node3D:
		return Vector3.ZERO
	var box := _box(hit.collider)
	var top := box.end.y
	var body: Vector3 = who.chest.global_position
	if box.size.y > 1.2 or top > body.y + 0.35 or (from.y > top - 0.01) == (to.y > top - 0.01):
		return Vector3.ZERO # (a wall; or both ends are on the same side of it: `go` sees to that)
	# the edge that is nearest to them: there it has to be out, and over it
	var near := Vector3(clampf(body.x, box.position.x, box.end.x), 0, clampf(body.z, box.position.z, box.end.z))
	var out := Vector3(body.x - near.x, 0, body.z - near.z)
	if out.length() < 0.02: # (they stand in it, or over it)
		return Vector3.ZERO
	var below := 0.0
	var h: Held = who.in_hand(m.right)
	if h:
		below = h.hangs_down()
	var edge := near
	if absf(out.x) > absf(out.z): # along that edge: where the hand is anyway
		edge.z = clampf(lerpf(from.z, to.z, 0.5), box.position.z, box.end.z)
		edge.x += signf(out.x) * 0.045
	else:
		edge.x = clampf(lerpf(from.x, to.x, 0.5), box.position.x, box.end.x)
		edge.z += signf(out.z) * 0.045
	edge.y = top + 0.05 + _hand.radius + below
	var way := (to - from) * Vector3(1, 0, 1)
	var f := clampf((edge - from).dot(way) / maxf(way.length_squared(), 0.0001), 0.0, 1.0)
	var at := 0.5
	var step := 0.25
	for i in 6: # when is it there?
		at += step * signf(f - at * at * at * (10.0 + at * (-15.0 + 6.0 * at)))
		step *= 0.5
	at = clampf(at, 0.25, 0.75)
	var e := at * at * at * (10.0 + at * (-15.0 + 6.0 * at))
	var s := sin(PI * at)
	return ((edge - from.lerp(to, e)) / (s * s)).limit_length(0.5)


static func _box(body: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in body.get_children():
		if c is CollisionShape3D and c.shape:
			var one: AABB = c.global_transform * c.shape.get_debug_mesh().get_aabb()
			out = one if first else out.merge(one)
			first = false
	return out
