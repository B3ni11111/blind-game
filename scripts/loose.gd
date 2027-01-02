extends RigidBody3D
## A thing that nobody holds. From the moment it is let go it has a weight of its own and obeys nothing else:
## it falls, hits, topples over, rolls, drops down the stairs, and stays lying the way it has come to lie.
## This is the body the physics engine moves (Jolt); the thing itself goes along with it, and is what your hand
## and the echo find. Every knock on the way is as loud as it is hard (happen.gd), and what it meets counts:
## a mug on the boards rings out, the same mug on a bed is a thud, a plate is gone.
##
## A chair is the same, only that it stays on its legs, and that it takes somebody to move it (`push`).
##
## As soon as somebody has the thing, or the story puts it somewhere, this body is gone.

## How heavy (kg), how it grips, how much it bounces, how soon it stops turning, what is heard, how far he hears a
## hard knock of it (m), and what is too hard for it (m/s; 0: nothing is).
const STUFF := {
	"mug": [0.34, 0.42, 0.24, 1.3, "land_mug", 9.0, 0.0],
	"glass": [0.3, 0.3, 0.26, 1.0, "land_glass", 10.0, 7.5],
	"metal": [0.7, 0.42, 0.22, 1.3, "land_metal", 12.0, 0.0],
	"wood": [0.9, 0.55, 0.15, 1.6, "log", 8.0, 0.0],
	"coin": [0.03, 0.28, 0.45, 0.5, "coin", 13.0, 0.0],
	"plate": [0.45, 0.35, 0.1, 1.5, "plate_smash", 14.0, 1.1],
	"keys": [0.12, 0.5, 0.06, 5.0, "land_keys", 9.0, 0.0],
	"plastic": [0.15, 0.42, 0.34, 1.6, "land_plastic", 6.0, 0.0],
	"soft": [0.15, 0.75, 0.04, 5.0, "land_soft", 3.0, 0.0],
	"ball": [0.2, 0.6, 0.7, 0.45, "land_ball", 6.0, 0.0],
	"chair": [5.0, 0.42, 0.0, 4.0, "chair_scrape", 8.0, 0.0],
}
## What takes the sound out of a knock, and the bounce.
const SOFT := {"Couch": 1.0, "Cushion": 1.0, "Blanket": 1.0, "Bed": 1.0, "Mattress": 1.0, "Pillow": 1.0, "Armchair": 1.0, "Coat": 1.0,
	"Towel": 1.0, "BathTowel": 1.0, "Curtain": 1.0, "Rug": 0.5, "Ground": 0.6, "Lawn": 0.7, "Grass": 0.7, "Leaves": 0.8, "Hedge": 0.8}
const GRAVITY := 9.8
const LOOSE := 0b10000           # the layer of what is on its way: only the others on it, and people, meet it there
const THIN := 0.006              # the engine loses what is thinner than that
const ENOUGH := 14.0             # (s) by then everything has come to rest
const ROLLS := 0.3               # how far it rolls from one sound of it to the next (m)
const DRAG := {"ball": 0.28, "coin": 0.35} # what rolls is slowed down by the floor under it (m/s, every second), or by itself:
const LUMPY := 0.6

static var _shapes := {}         # a thing -> what it is made of, for this: [[a shape, where], ...], and how big it is

var law: Node3D
var thing: CollisionObject3D
var stuff := "plastic"
var yours := false               # you did it: he may have heard it
var is_chair := false
var from := Vector3.ZERO         # where it was let go
var size := 0.05                 # half as wide as it is
var _t := 0.0
var _v := Vector3.ZERO           # how it moved a moment ago
var _w := Vector3.ZERO
var _last := Transform3D()       # where it was put last (if it is not there any more, somebody has moved it)
var _still := 0.0
var _quiet := 0.0                # so long nothing softer than `_loud` is heard of it
var _loud := 0.0
var _way := 0.0                  # how far it has rolled, or been pushed, since it was heard last
var _out := false                # it is clear of whoever let go of it
var _riders: Array = []          # what stands on a chair goes with it: [a thing, where it stands on it]


## What it is made of, as far as the engine goes: what is round is really round, and what is hollow is filled in.
## [[[a shape, where], ...], the box round all of it]
static func shapes_of(what: Node3D) -> Array:
	var key := what.get_instance_id()
	if _shapes.has(key):
		return _shapes[key]
	var parts := [] # [a shape, where, the box round it]
	var inv := what.global_transform.affine_inverse()
	for c: CollisionShape3D in what.find_children("*", "CollisionShape3D", true, false):
		if c.shape == null:
			continue
		var at := inv * c.global_transform
		var one := _simple(c.get_meta("mesh") if c.has_meta("mesh") else c.shape)
		if one.is_empty():
			var pts := PackedVector3Array()
			if c.shape is ConcavePolygonShape3D:
				var met := {}
				for p: Vector3 in c.shape.get_faces():
					var q := p.snappedf(0.0005)
					if not met.has(q):
						met[q] = true
						pts.append(p)
			elif c.shape is ConvexPolygonShape3D:
				pts = c.shape.points
			if pts.size() < 4:
				continue
			one = _hull(pts)
		parts.append([one[0], at, at * (one[1] as AABB)])
	# what is hidden in a bigger part is nothing to anybody: the seam of a ball, the buttons on a remote
	parts.sort_custom(func(a, b): return a[2].get_volume() > b[2].get_volume())
	var out := []
	var all := AABB()
	for p in parts:
		if out.any(func(o): return (o[2] as AABB).grow(0.0045).encloses(p[2])):
			continue
		out.append(p)
		all = p[2] if out.size() == 1 else all.merge(p[2])
	_shapes[key] = [out, all]
	return _shapes[key]


## A box, a ball, a stick (from a mesh, or from a shape): [the shape, the box round it]. Else: [].
static func _simple(of: Object) -> Array:
	if of is BoxMesh or of is BoxShape3D:
		var s := BoxShape3D.new()
		s.size = (of.size as Vector3).max(Vector3.ONE * THIN)
		return [s, AABB(-s.size * 0.5, s.size)]
	if of is SphereMesh or of is SphereShape3D:
		var s := SphereShape3D.new()
		s.radius = maxf(of.radius, THIN * 0.5)
		return [s, AABB(-Vector3.ONE * s.radius, Vector3.ONE * s.radius * 2.0)]
	if of is CylinderShape3D or of is CylinderMesh and absf(of.top_radius - of.bottom_radius) < 0.0006:
		var s := CylinderShape3D.new()
		s.radius = maxf(of.radius if of is CylinderShape3D else of.top_radius, THIN * 0.5)
		s.height = maxf(of.height, THIN)
		var wide := Vector3(s.radius, s.height * 0.5, s.radius)
		return [s, AABB(-wide, wide * 2.0)]
	return []


static func _hull(pts: PackedVector3Array) -> Array:
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var mid := box.get_center()
	var wider := Vector3.ONE
	for k in 3:
		if box.size[k] < THIN:
			wider[k] = THIN / maxf(box.size[k], 0.0005)
	for i in pts.size():
		pts[i] = mid + (pts[i] - mid) * wider
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	return [s, AABB(mid - box.size * wider * 0.5, box.size * wider)]


## How soft that is: 0 (wood, stone) to 1 (a bed).
static func softness(what: Object) -> float:
	if not what is Node:
		return 0.0
	if what.has_meta("figure"): # somebody
		return 1.0
	for k: String in SOFT:
		if String(what.name).begins_with(k):
			return SOFT[k]
	return 0.0


func set_off(who: Node3D, what: CollisionObject3D, v: Vector3, spin: Vector3, of: String, by_you: bool) -> void:
	law = who
	thing = what
	stuff = of
	yours = by_you
	is_chair = of == "chair"
	from = what.global_position
	var s: Array = STUFF[stuff]
	mass = s[0]
	var m := PhysicsMaterial.new()
	m.friction = s[1]
	m.bounce = s[2]
	physics_material_override = m
	angular_damp = s[3]
	linear_damp = 0.05
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	collision_layer = LOOSE
	collision_mask = 0b1 | LOOSE
	var made := shapes_of(what)
	for one in made[0]:
		var c := CollisionShape3D.new()
		c.shape = one[0]
		c.transform = one[1]
		add_child(c)
	size = maxf((made[1] as AABB).size.length() * 0.35, 0.01)
	if is_chair:
		axis_lock_angular_x = true
		axis_lock_angular_z = true
		_out = true
		_what_stands_on_it()
	else:
		what.collision_layer = 0 # (until it is clear of you)
	add_collision_exception_with(what)
	for other in law.loose: # (two that are on their way meet each other's bodies, not what goes along with them)
		if other != what:
			law.loose[other].add_collision_exception_with(what)
			add_collision_exception_with(other)
	var you: Node3D = law.sound_sight.listener_body
	add_collision_exception_with(you)
	law.add_child(self)
	global_transform = what.global_transform.orthonormalized()
	if not is_chair and not _near(you): # (nobody had it: a mug that is hit by another)
		_is_clear()
	linear_velocity = v
	angular_velocity = spin
	_v = v
	_w = spin
	_last = what.global_transform


func _what_stands_on_it() -> void:
	for n: Node3D in thing.get_tree().get_nodes_in_group("interactive"):
		var off := n.global_position - thing.global_position
		if n != thing and off.y > 0.3 and off.y < 0.7 and Vector2(off.x, off.z).length() < 0.26 and not n.has_meta("holder") and n is CollisionObject3D and n.collision_layer & 1:
			_riders.append([n, thing.global_transform.affine_inverse() * n.global_transform])
			add_collision_exception_with(n)


## Nobody has taken it, and it is where this left it.
func ours() -> bool:
	if not is_instance_valid(thing) or not thing.is_inside_tree() or thing.has_meta("holder"):
		return false
	return thing.global_position.distance_squared_to(_last.origin) < 1.0e-6


func _physics_process(delta: float) -> void:
	if not ours():
		_over(false)
		return
	_t += delta
	_last = Transform3D(global_basis.scaled_local(thing.global_basis.get_scale()), global_position)
	thing.global_transform = _last
	for r in _riders:
		if is_instance_valid(r[0]) and not r[0].has_meta("holder"):
			r[0].global_transform = thing.global_transform * (r[1] as Transform3D)
	if not _out:
		_gets_clear()
	if yours and _t < 0.2 and not is_chair: # (it has only just left your fingers. In the air nothing can be heard of it, or seen)
		law.live.touch(thing, 0.12)
	var st := PhysicsServer3D.body_get_direct_state(get_rid())
	var met := st.get_contact_count() if st else 0
	_quiet -= delta
	if met > 0:
		if is_chair:
			_scrapes(st, delta)
		else:
			var dv := linear_velocity - _v - Vector3.DOWN * GRAVITY * delta
			var hard := maxf(dv.length() - GRAVITY * delta * 1.7, 0.0) + (angular_velocity - _w).length() * size * 0.3
			if hard > 0.35 and not _knock(st, met, hard):
				return
			_rolls(st, delta)
			var drag: float = DRAG.get(stuff, LUMPY) * (1.0 + 4.0 * softness(st.get_contact_collider_object(0))) * delta
			linear_velocity = (linear_velocity * Vector3(1, 0, 1)).move_toward(Vector3.ZERO, drag) + Vector3.UP * linear_velocity.y
			angular_velocity = angular_velocity.move_toward(Vector3.ZERO, drag / size)
	_v = linear_velocity
	_w = angular_velocity
	var slow := linear_velocity.length() < 0.05 and angular_velocity.length() * size < 0.05
	_still = _still + delta if slow and met > 0 else 0.0
	if sleeping or _still > 0.3 or _t > ENOUGH and not is_chair:
		_over(true)
	elif global_position.y < from.y - 9.0 or global_position.y < -3.0: # out of the world: never let a thing be lost
		global_position = law.sound_sight.listener_body.global_position + Vector3(0, 0.02, 0)
		_over(true)


## Away from the hand it was in, and from you, everything is in its way again: people as well.
func _gets_clear() -> void:
	if _t > 0.12 and (_t > 1.5 or not _near(law.sound_sight.listener_body)):
		_is_clear()


func _near(you: Node3D) -> bool:
	var off := global_position - you.global_position
	return Vector2(off.x, off.z).length() < 0.3 + size and off.y > -0.2 and off.y < 1.7


func _is_clear() -> void:
	_out = true
	collision_mask |= 0b10
	remove_collision_exception_with(law.sound_sight.listener_body)
	thing.collision_layer = 1


## It has hit something. (false: there is nothing left of it)
func _knock(st: PhysicsDirectBodyState3D, met: int, hard: float) -> bool:
	var i := 0
	for k in met:
		if st.get_contact_impulse(k).length() > st.get_contact_impulse(i).length():
			i = k
	var at := st.get_contact_local_position(i)
	var n := st.get_contact_local_normal(i)
	var other := st.get_contact_collider_object(i)
	var soft := softness(other)
	var s: Array = STUFF[stuff]
	if float(s[6]) > 0.0 and hard * (1.0 - 0.7 * soft) > float(s[6]):
		_breaks(at, n)
		return false
	if soft > 0.0: # it swallows the bounce
		linear_velocity -= n * maxf(linear_velocity.dot(n), 0.0) * soft * 0.85
		angular_velocity *= 1.0 - 0.45 * soft
	if other is Node and other.has_meta("figure"):
		law.hit_somebody.emit(thing, other.get_meta("figure"), at, hard, from if yours else Vector3.INF)
	elif other is Node3D and hard > 0.6 and other.is_in_group("grabbable"): # what it hits does not stay where it was
		var on: Vector3 = _v * Vector3(1, 0, 1) * mass / (mass + float(STUFF[law.stuff_of.call(other)][0]))
		if on.length() > 0.2: # (from above, the table has it)
			law.let_go(other, on * 0.9 + Vector3(0, 0.1 * on.length(), 0), law.stuff_of.call(other), yours)
	if _quiet > 0.0 and hard < _loud * 1.6:
		return true
	_quiet = 0.07
	_loud = hard
	_way = 0.0
	var how := {"db": clampf(20.0 * log(maxf(hard, 0.05) / 4.5) / log(10.0), -26.0, 3.0) - 7.0 * soft, "parts": [thing]}
	if n.y > 0.7:
		how["ring"] = "soft"
	if yours and hard > 0.5:
		how["noise"] = float(s[5]) * clampf(hard / 4.5, 0.2, 1.3) * (1.0 - 0.6 * soft)
	var kind: String = s[4]
	if stuff == "plate": # (it is still whole)
		kind = "land_mug"
	elif soft > 0.9 and stuff not in ["coin", "keys"]:
		kind = "land_soft"
	law.happen(kind, at, how)
	return true


## Along the floor it goes on being heard, softly, as long as it turns.
func _rolls(st: PhysicsDirectBodyState3D, delta: float) -> void:
	var fast := Vector2(linear_velocity.x, linear_velocity.z).length()
	if fast < 0.22 or angular_velocity.length() * size < 0.12:
		return
	_way += fast * delta
	if _way < ROLLS or _quiet > 0.0:
		return
	_way = 0.0
	var i := 0
	var how := {"db": clampf(20.0 * log(fast / 4.5) / log(10.0) - 3.0, -26.0, -6.0) - 6.0 * softness(st.get_contact_collider_object(i)), "parts": [thing], "ring": "soft"}
	if yours:
		how["noise"] = float(STUFF[stuff][5]) * 0.25
	law.happen("land_mug" if stuff == "plate" else String(STUFF[stuff][4]), st.get_contact_local_position(i), how)


func _breaks(at: Vector3, n: Vector3) -> void:
	law.happen("plate_smash", at, {"parts": [thing], "noise": float(STUFF[stuff][5]) * 1.3, "pitch": 1.0 if stuff == "plate" else 1.22} if yours
		else {"parts": [thing], "pitch": 1.0 if stuff == "plate" else 1.22})
	law.live.add_chips(at, n, 30)
	law.broken.append(thing)
	thing.visible = false
	thing.collision_layer = 0
	thing.global_position = Vector3(0, -30, 0)
	law.gone(self)


## Somebody leans on it, here, this way: it goes no faster than they do. (A chair.)
func push(at: Vector3, dir: Vector3, fast: float, by_you: bool) -> void:
	yours = by_you
	sleeping = false
	_still = 0.0
	var off := at - global_position
	var v := linear_velocity + angular_velocity.cross(off)
	var need := fast - v.dot(dir)
	if need > 0.0:
		apply_impulse(dir * need * mass * 0.6, off)


func _scrapes(st: PhysicsDirectBodyState3D, delta: float) -> void:
	for k in st.get_contact_count(): # (a cup that stood on the floor does not hold it up)
		var other := st.get_contact_collider_object(k)
		if other is Node3D and other.is_in_group("grabbable") and not law.loose.has(other) and linear_velocity.length() > 0.2:
			law.let_go(other, linear_velocity * 1.1, law.stuff_of.call(other), yours)
	var fast := Vector2(linear_velocity.x, linear_velocity.z).length() + absf(angular_velocity.y) * 0.2
	if fast < 0.12:
		_way = maxf(_way, 0.0)
		return
	_way += fast * delta
	if _quiet > 0.0 or (_loud > 0.0 and _way < 0.16):
		return
	_quiet = 0.42
	_way = 0.0
	_loud = 1.0
	var at := st.get_contact_local_position(0)
	var how := {"db": clampf(20.0 * log(fast / 1.1) / log(10.0), -16.0, 2.0) - 6.0 * softness(st.get_contact_collider_object(0)), "parts": [thing], "ring": "soft"}
	if yours:
		how["noise"] = float(STUFF.chair[5]) * clampf(fast / 0.9, 0.3, 1.2)
	law.happen("chair_scrape", Vector3(global_position.x, at.y, global_position.z), how)


## It lies (or somebody has it). Down to the last millimetre, it lies on what is under it.
func _over(rests: bool) -> void:
	if rests:
		var q := PhysicsTestMotionParameters3D.new()
		q.from = global_transform
		q.motion = Vector3(0, -0.03, 0)
		q.margin = 0.0005
		var r := PhysicsTestMotionResult3D.new()
		if PhysicsServer3D.body_test_motion(get_rid(), q, r) and absf(r.get_travel().y) < 0.03:
			thing.global_position += Vector3(0, r.get_travel().y, 0)
	if is_instance_valid(thing) and not thing.has_meta("holder"):
		thing.collision_layer = 1
	law.gone(self)
