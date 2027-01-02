extends RefCounted
## How arms move: everybody's, always the same way, because it is how people do it.
## Whoever wants a hand somewhere says so, every frame (`want`). Nobody says how it gets there:
##  - It is a throw and a correction: most of the way in one go, fastest before the middle of it, then
##    almost nothing for a moment, and the last bit slowly. No two of them take the same time. If the
##    place moves, or something else is wanted in the middle of it, the way bends from where the hand
##    is, as fast as it is going: it never jumps and never stops dead.
##  - Far takes longer than near, but not by much. The way is never quite straight.
##  - The elbow hangs: behind you when the arm is down, under the hand at the waist, out to the side
##    at the face. It comes after the hand, not with it. The hand trails a little too.
##  - What is too far for the arm is reached with the shoulder, and then with the back (`brace`);
##    what is too low, with the knees.
##  - The hand opens on its way to a thing, and closes when it is there.
##  - A hand nobody wants goes back to the side, and hangs, and swings with the walk (npc.gd).
## Places are in the person's own space in here, so a hand that is led somewhere comes along when
## they walk.

# How the fingers are: the index finger (two joints), the other three (two), then the thumb: across
# the palm, its tip bent, lifted, rolled, its tip turned (radians; 0 is how they were sculpted).
const GRIPS := {
	"loose": [0.2, 0.28, 0.3, 0.38, 0.12, 0.1, 0.0, 0.0, 0.05],
	"open": [-0.12, -0.28, -0.14, -0.34, -0.28, -0.1, 0.0, 0.0, 0.0],
	"flat": [0.0, -0.1, 0.02, -0.12, 0.1, 0.05, 0.0, 0.0, 0.0],
	"cup": [0.32, 0.42, 0.4, 0.5, 0.35, 0.2, 0.05, 0.05, 0.1],
	"fist": [1.35, 1.6, 1.4, 1.65, 1.15, 0.2, 0.55, 0.1, 1.2],
	"point": [-0.1, -0.35, 1.25, 1.5, 1.0, 0.2, 0.6, 0.1, 1.1],
	"pinch": [0.85, 0.75, 1.05, 1.0, 1.15, 0.35, 0.25, 0.3, 0.0],
	"edge": [0.95, -0.05, 1.0, -0.05, 1.2, 0.05, 0.15, 0.3, 0.0], # a flat thing, by its edge
}
const Rhythm := preload("res://scripts/rhythm.gd")
const NOTHING := {}
const FAR := 0.93                # how much of its length an arm uses before the back helps


class Arm:
	var right := true
	var s := 1.0                   # 1: the right one, -1: the left one
	var sh: Node3D
	var el: Node3D
	var ha: Node3D
	var joints: Array[Node3D] = [] # of the fingers, in the order of GRIPS: 1, 2, 1, 2, thumb 1, 2
	var home := Vector3.ZERO       # where the shoulder sits in the chest
	var upper := 0.3               # how long the bones are
	var fore := 0.27
	var su := Basis()              # how they lie in their joints
	var sf := Basis()
	var asked := false             # somebody wants it somewhere, this frame
	var place: Variant = null
	var how := {}
	var led := false               # ...and did in the last one
	var just := false              # the place has only just changed: how fast it moves will show in the next frame
	var tip := Vector3.ZERO        # what of the hand it is that has to get there (hand space)
	var reach := Vector3.ZERO      # from the wrist to there, the way the hand is turned (see _bend)
	var p := Vector3.ZERO          # where that is now, how fast it goes, and how fast that changes
	var v := Vector3.ZERO
	var acc := Vector3.ZERO
	var goal := Vector3.ZERO
	var goal_v := Vector3.ZERO
	var left := 0.0                # seconds of this movement that are left, and all of it
	var whole := 1.0
	var after := 0.0               # so much of it is for the correction; until then it goes...
	var miss := Vector3.ZERO       # ...to here, beside the place
	var turn := 1.0                # (at this part of the time the correction begins)
	var bow := Vector3.ZERO        # how far round it goes
	var off := Vector3.ZERO
	var off_v := Vector3.ZERO
	var blow := Vector3.ZERO       # it is meant to hit: so fast it is when it gets there
	var loose := 1.0               # 1: it hangs by itself, 0: it is led
	var pole := Vector3(0.3, -0.5, 1.0) # where the elbow points
	var twist := 0.0               # the forearm turns the palm
	var swing := Quaternion.IDENTITY # the wrist bends
	var drag := Vector2.ZERO
	var hb := Basis()              # how the hand is held, in the person's space
	var hq := Quaternion.IDENTITY  # ...without the trailing
	var lift := Vector3.ZERO       # the shoulder goes with it
	var grip := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
	var kept: Array = []           # how the fingers are while it holds something (held.gd)
	var kept_how := {}             # ...and how the hand is


var who: Node3D
var tempo := 1.0                 # how long they take for everything
var lag := 0.0                   # how far the body still has to turn to face where they face (npc.gd)
var belly := 0.0                 # what the elbows have to go round
var size := 1.0                  # of the hand
var r := Arm.new()
var l := Arm.new()
var _cut := true                 # a cut: whatever is wanted, it is there already
var rhythm: Rhythm
var _lean_to := Vector3.ZERO     # (the chest is the last to go)
var _lean := Vector3.ZERO        # what the back adds: forward, turned, sideways
var _low := 0.0                  # ...and the knees
var _t := randf() * 100.0


func setup(person: Node3D, hand_size: float) -> void:
	who = person
	size = hand_size
	rhythm = Rhythm.new("hands %s %s" % [person.who, person.look])
	for m: Arm in [r, l]:
		m.right = m == r
		m.s = 1.0 if m.right else -1.0
		m.sh = who.shoulder_r if m.right else who.shoulder_l
		m.el = who.elbow_r if m.right else who.elbow_l
		m.ha = who.hand_r if m.right else who.hand_l
		m.home = m.sh.position
		m.upper = m.el.position.length()
		m.fore = m.ha.position.length()
		m.su = _along(m.el.position.normalized(), Vector3.RIGHT).transposed()
		m.sf = _along(m.ha.position.normalized(), Vector3.RIGHT).transposed()
		m.pole.x *= m.s


# Points of a hand, in its own space.
func palm(right: bool) -> Vector3:
	return Vector3(-0.014 if right else 0.014, -0.064, -0.006) * size

func fist(right: bool, radius := 0.012) -> Vector3: # the middle of what it is closed round
	return Vector3(-(0.013 * size + radius) if right else 0.013 * size + radius, -0.072 * size - radius * 0.35, -0.008 * size)

func tips(right: bool) -> Vector3:
	return Vector3(-0.03 if right else 0.03, -0.142, -0.012) * size

func pinch(right: bool) -> Vector3: # between the tips of finger and thumb
	return Vector3(-0.059 if right else 0.059, -0.075, -0.024) * size

func rim(right: bool) -> Vector3: # where the thumb holds a flat thing against the fingers
	return Vector3(-0.05 if right else 0.05, -0.083, -0.022) * size


## A hand should be there: a point in the world, or [a joint or a thing, a point on it].
##   t      how long it may take (else: as long as people take for that far)
##   new    this is a new movement, even if the place is the same
##   arc    how high it goes over the straight way (m)
##   tip    what of the hand has to get there (hand space; else its wrist)
##   aim    where the fingers point, or `tool`, what they hold (directions; `tool` in hand space)
##   palm   where the palm looks. `thumb`: where the thumb's side looks (a cup stays level)
##   turn   or all of it: how the hand is turned (a Basis in the world; so held.gd has things just so)
##   grip   the fingers: a name in GRIPS, or how thick the thing in them is (m), or how each of them is
##   out    how far out the elbow is (else: where elbows go)
##   glue   the place itself moves as it should (a fist coming down): stay on it
##   hard   it hits: so fast it still is when it gets there (m/s)
##   stay   the back does not help
func want(right: bool, place: Variant, how := NOTHING) -> void:
	var m := r if right else l
	m.asked = true
	m.place = place
	m.how = how


func is_led(right: bool) -> bool:
	return (r if right else l).led


func there(right: bool) -> bool: # has it got to where it was led?
	var m := r if right else l
	return m.led and m.left <= 0.0


## A cut: they are somewhere else, and everything about them is as it should be there.
func snap() -> void:
	_cut = true


## The body as it stands now, which is not always where they face: this is what elbows go by.
func space() -> Transform3D:
	return who.global_transform * Transform3D(Basis(Vector3.UP, lag), Vector3.ZERO)


## The fingers stay like this, and the hand turns like this, for as long as it holds something.
func keep(right: bool, grip: Array, how := NOTHING) -> void:
	var m := r if right else l
	m.kept = grip
	m.kept_how = how


## How fingers close round something this thick (its radius).
func round_it(radius: float) -> Array:
	var thick := radius + 0.0085 * size
	var one := 2.0 * atan(0.0165 * size / thick)
	var two := 2.0 * atan(0.0195 * size / thick)
	var small := clampf(1.0 - radius / 0.05, 0.0, 1.0)
	return [one * 0.92, two * 0.92, one, two, lerpf(0.75, 1.1, small), lerpf(0.25, 0.5, small), 0.2, 0.2, lerpf(0.0, 0.5, small)]


# --- The back and the knees ---------------------------------------------------

## Before the head is turned: what the arms cannot reach, the back does, and the knees.
func brace(delta: float) -> void:
	_t += delta
	var add := Vector3.ZERO
	var low := 0.0
	if who.act in ["", "sit", "hand", "kneel"]:
		var inv := space().affine_inverse()
		for m: Arm in [r, l]:
			if not m.asked or m.how.get("stay", false):
				continue
			var from: Vector3 = inv * m.sh.global_position
			var to := inv * _where(m.place) - m.hb * (m.how.get("tip", Vector3.ZERO) as Vector3) - from
			var long := m.upper + m.fore
			var lever := maxf(from.y - (inv * who.spine.global_position).y, 0.25)
			if who.act == "" and who._walk < 0.3:
				var down := -to.y - long * 0.82
				if down > 0.0:
					low = maxf(low, minf(down * 0.62, who._hip_y * (0.14 if who.peg_leg else 0.4)))
					add.x = maxf(add.x, minf(down * 1.0, 0.75))
			var need := to.length() - low * 0.8 - long * FAR
			if need > 0.0:
				var flat := Vector2(to.x, to.z)
				var way := flat.normalized() if flat.length() > 0.05 else Vector2.ZERO
				var k := clampf(need / lever, 0.0, 0.6)
				add.x = maxf(add.x, -way.y * k)
				add.y += m.s * k * 0.55 * maxf(-way.y, 0.0)
				add.z -= way.x * k * 0.7
	var e := 1.0 if _cut else 1.0 - exp(-delta * 11.0)
	_lean_to = _lean_to.lerp(add, e)
	_lean = _lean.lerp(_lean_to, e)
	e = 1.0 if _cut else 1.0 - exp(-delta * 6.5)
	_low = lerpf(_low, low, e)
	who.spine.rotation += Vector3(-_lean.x, _lean.y, _lean.z)
	if _low > 0.004:
		who.squat(_low)


# --- The arms -----------------------------------------------------------------

## After the body and the head are where they are.
func solve(delta: float) -> void:
	if delta <= 0.0:
		return
	delta = minf(delta, 0.1)
	var inv := space().affine_inverse()
	var chest: Basis = (inv.basis * who.chest.global_basis).orthonormalized()
	_arm(r, delta, inv, chest)
	_arm(l, delta, inv, chest)
	_cut = false


func _where(place: Variant) -> Vector3:
	if place is Array:
		return (place[0] as Node3D).global_transform * (place[1] as Vector3)
	return place


func _arm(m: Arm, dt: float, inv: Transform3D, chest: Basis) -> void:
	var led := m.asked
	m.asked = false
	m.sh.position = m.home + m.lift
	var hang := inv * m.ha.global_position # where it would be if nobody wanted it
	if not led and m.loose > 0.995 and m.left <= 0.0:
		if _cut or (hang - m.p - m.v * dt).length() < maxf(0.02, 36.0 * dt * dt):
			m.v = Vector3.ZERO if _cut else ((hang - m.p) / dt).limit_length(5.0)
			m.acc = Vector3.ZERO
			m.p = hang
			m.goal = hang
			m.tip = Vector3.ZERO
			m.reach = Vector3.ZERO
			m.led = false
			m.loose = 1.0
			m.lift = m.lift.lerp(Vector3.ZERO, 1.0 - exp(-dt * 8.0))
			m.twist = 0.0
			m.swing = Quaternion.IDENTITY
			m.hb = (inv.basis * m.ha.global_basis).orthonormalized()
			m.hq = m.hb.get_rotation_quaternion()
			m.pole = (inv * m.el.global_position - inv * m.sh.global_position).normalized()
			_fingers(m, NOTHING, dt)
			return
	var how: Dictionary = m.how if led else NOTHING
	var tip: Vector3 = how.get("tip", Vector3.ZERO)
	if tip != m.tip:
		m.p += m.hb * (tip - m.tip)
		m.reach += m.hb * (tip - m.tip)
		m.tip = tip
	var goal := inv * _where(m.place) if led else hang
	var moved := goal - m.goal
	var fresh: bool = led != m.led or how.get("new", false) or _cut
	if not fresh and not m.just: # (a fist is fast, but even what moves by itself is not all at once somewhere else)
		fresh = (moved - m.goal_v * dt).length() > (0.06 + 14.0 * dt if how.get("glue", false) else maxf(0.004, 14.0 * dt * dt))
	if fresh:
		_set_out(m, goal, how, led, inv)
		if how.has("new"): # (it is new only once)
			how.erase("new")
	else:
		m.goal_v = m.goal_v.lerp((moved / dt).limit_length(4.0), 1.0 if m.just else 1.0 - exp(-dt * 30.0))
	m.just = fresh
	m.goal = goal
	m.led = led
	_go_on(m, dt)
	if _cut:
		m.loose = 0.0 if led else 1.0
	else:
		m.loose = lerpf(m.loose, 0.0 if led or m.left > 0.14 else 1.0, 1.0 - exp(-dt * 13.0))
		if led and m.loose < 0.01:
			m.loose = 0.0
	_bend(m, how, dt, inv, chest)
	_fingers(m, how, dt)


## A new way, from where the hand is and as fast as it is going.
func _set_out(m: Arm, goal: Vector3, how: Dictionary, led: bool, inv: Transform3D) -> void:
	m.p += m.off
	m.v += m.off_v
	m.off = Vector3.ZERO
	m.off_v = Vector3.ZERO
	m.goal_v = Vector3.ZERO
	m.acc = m.acc.limit_length(25.0)
	var way := goal - m.p
	var far := way.length()
	var t: float = (0.24 + 0.6 * sqrt(far)) * tempo / maxf(who.quick, 0.1) * (1.0 if led else 1.2)
	if how.has("t"):
		var given := float(how.t) # (a scene counts on it: it may be a little early, but never late)
		if given >= 0.25:
			given *= clampf(0.95 + 0.04 * rhythm.next("reach", 0.3), 0.88, 1.0)
		t = maxf(given, t * 0.4) # (nobody is faster than that)
	elif m.left > 0.0:
		t = maxf(m.left, t * 0.8)
	else:
		t *= 1.0 + 0.08 * rhythm.next("reach", 0.3)
	var edge := Vector3.ZERO # (there is a table in between: over its edge)
	if not _cut:
		edge = inv.basis * who.clear.way_round(m, space() * m.p, space() * goal)
		if not how.has("t"):
			t *= 1.0 + 0.9 * edge.length()
	m.left = t
	m.whole = t
	m.blow = way.normalized() * float(how.get("hard", 0.0))
	m.after = 0.0
	m.miss = Vector3.ZERO
	if led and not _cut and far > 0.07 and t >= 0.28 and m.blow == Vector3.ZERO and not how.get("glue", false):
		m.after = t * clampf(0.36 + 0.03 * rhythm.next("correct", 0.3), 0.3, 0.42)
		m.turn = 1.0 - m.after / t
		var beside := way.cross(Vector3.UP).limit_length(1.0) * 0.022 * rhythm.next("beside", 0.3) * minf(far * 3.0, 1.0)
		m.miss = beside - way * clampf(0.125 + 0.015 * rhythm.next("short", 0.3), 0.1, 0.15)
	# round the body, not through it
	var mid: Vector3 = (m.p + goal) * 0.5 - inv * who.chest.global_position
	mid -= way * (mid.dot(way) / maxf(way.length_squared(), 1.0e-5))
	m.bow = mid.normalized() * far * 0.08 + Vector3(0, float(how.get("arc", 0.0)), 0) if edge == Vector3.ZERO else edge


## The way with the least jerk from here to there, looked at again in every frame.
func _go_on(m: Arm, dt: float) -> void:
	if m.left <= dt or _cut:
		m.left = 0.0
		m.v = m.goal_v
		m.acc = Vector3.ZERO
		m.p = m.goal
		m.off = Vector3.ZERO
		m.off_v = Vector3.ZERO
		return
	var t := m.left
	var goal := m.goal
	var vf := m.goal_v + m.blow
	if m.left - m.after <= dt: # (as good as there: now the last bit)
		m.after = 0.0
	if m.after > 0.0:
		t = m.left - m.after
		goal += m.miss
		vf -= m.miss * (0.35 / m.after) # (it never stops quite dead)
	var ahead := goal + m.goal_v * minf(t, 0.35) - m.p # (where it will be by then)
	var t2 := t * t
	var c3 := (20.0 * ahead - (8.0 * vf + 12.0 * m.v) * t - 3.0 * m.acc * t2) / (2.0 * t2 * t)
	var c4 := (-30.0 * ahead + (14.0 * vf + 16.0 * m.v) * t + 3.0 * m.acc * t2) / (2.0 * t2 * t2)
	var c5 := (12.0 * ahead - 6.0 * (vf + m.v) * t - m.acc * t2) / (2.0 * t2 * t2 * t)
	var d2 := dt * dt
	m.p += m.v * dt + m.acc * (0.5 * d2) + c3 * (d2 * dt) + c4 * (d2 * d2) + c5 * (d2 * d2 * dt)
	m.v += m.acc * dt + c3 * (3.0 * d2) + c4 * (4.0 * d2 * dt) + c5 * (5.0 * d2 * d2)
	m.acc += c3 * (6.0 * dt) + c4 * (12.0 * d2) + c5 * (20.0 * d2 * dt)
	m.left -= dt
	var was := m.off
	var done := 1.0 - m.left / m.whole
	if m.miss != Vector3.ZERO: # (the top of the bow belongs in the middle of the way, and not of the time)
		if done < m.turn:
			done /= m.turn
			done -= 0.28 * done * done * done
		else:
			done = 0.72 + 0.28 * pow((done - m.turn) / (1.0 - m.turn), 1.25)
	var k := sin(PI * done)
	m.off = m.bow * (k * k)
	m.off_v = (m.off - was) / dt


## Two bones, an elbow and a wrist.
func _bend(m: Arm, how: Dictionary, dt: float, inv: Transform3D, chest: Basis) -> void:
	var from := inv * m.sh.global_position
	var fk := [m.sh.quaternion, m.el.quaternion, m.ha.quaternion]
	var a := m.upper
	var b := m.fore
	var long := a + b
	# Where the wrist has to be hangs on how the hand is turned, and that on where the wrist is. With something
	# long in the hand (a fork) whoever believes the last answer goes from one wrong one to the next, a foot
	# away, in every frame. So a hand that is held some way is held that way in the air, whatever the forearm
	# does (`hq`), and the wrist goes halfway to where it should be, a few times over: that settles.
	var at := m.p + m.off
	var to := _before_the_shoulder(m, at - m.reach - from, long)
	var want := _elbow(m, to / long, how)
	m.pole = want if _cut else m.pole.lerp(want, 1.0 - exp(-dt * 9.0))
	var turn := _turned(m, how, inv)
	var s_basis: Basis
	var e_basis: Basis
	var ts: Basis
	for again in (1 if m.tip == Vector3.ZERO and m.reach == Vector3.ZERO else (8 if _cut else 3)):
		var dir := to.normalized()
		var far := clampf(to.length(), absf(a - b) + 0.02, long * 0.997)
		var pole := m.pole - dir * m.pole.dot(dir)
		pole = pole.normalized() if pole.length() > 0.04 else (Vector3(m.s, 0, 0.3) - dir * dir.dot(Vector3(m.s, 0, 0.3))).normalized()
		var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
		var elbow := dir * (a * c) + pole * (a * sqrt(1.0 - c * c))
		var hinge := pole.cross(dir)
		s_basis = _along(elbow / a, hinge) * m.su
		e_basis = _along((dir * far - elbow).normalized(), hinge) * m.sf
		if again == 0 or _cut:
			_wrist(m, turn, e_basis, dt)
		if not turn.is_empty():
			_held(m, e_basis)
		ts = Basis(Vector3.UP, m.twist)
		m.hb = e_basis * ts * Basis(Quaternion.from_euler(Vector3(m.drag.x, 0, m.drag.y)) * m.swing)
		m.reach = m.reach.lerp(m.hb * m.tip, 0.5)
		if m.tip == Vector3.ZERO and m.reach.length_squared() < 1.0e-6:
			m.reach = Vector3.ZERO
		to = _before_the_shoulder(m, at - m.reach - from, long)
	if turn.is_empty():
		m.hq = (e_basis * ts * Basis(m.swing)).get_rotation_quaternion()
	# (as bases, not as quaternions: those would keep the size the joint has)
	m.sh.basis = Basis((chest.transposed() * s_basis).get_rotation_quaternion().slerp(fk[0], m.loose))
	m.el.basis = Basis((s_basis.transposed() * e_basis * Basis(Vector3.UP, m.twist * 0.6)).get_rotation_quaternion().slerp(fk[1], m.loose))
	m.ha.basis = Basis((Basis(Vector3.UP, m.twist * 0.4) * Basis(Quaternion.from_euler(Vector3(m.drag.x, 0, m.drag.y)) * m.swing)).get_rotation_quaternion().slerp(fk[2], m.loose))
	if m.loose > 0.5:
		m.hb = (inv.basis * m.ha.global_basis).orthonormalized()
	# the shoulder goes with it: forward and up, the more the further it reaches
	var stretch := to.length() / long
	var up := to.normalized() * 0.04 * smoothstep(0.72, 1.0, stretch) + Vector3(0, 0.035 * smoothstep(-0.1, 0.6, to.y / long), 0)
	m.lift = m.lift.lerp(chest.transposed() * up * (long / 0.59) * (1.0 - m.loose), 1.0 if _cut else 1.0 - exp(-dt * 8.0))


## No arm folds so far that the wrist is in the shoulder. A hand that has to go by there goes by in front of it.
func _before_the_shoulder(m: Arm, to: Vector3, long: float) -> Vector3:
	var too_near := long * long * 0.075 - to.length_squared()
	if too_near <= 0.0:
		return to
	var ahead := Vector3(m.s * 0.25, 0.1, -1.0).normalized()
	var k := to.dot(ahead)
	return to + ahead * (sqrt(k * k + too_near) - k)


## Where elbows go, by where the hand is from the shoulder (in arms' lengths).
func _elbow(m: Arm, to: Vector3, how: Dictionary) -> Vector3:
	if how.has("out"):
		return Vector3(m.s * float(how.out), -0.75, 0.3).normalized()
	const AT := [[-0.95, Vector3(0.38, -0.2, 1.0)], [-0.45, Vector3(0.3, -0.9, 0.55)], [0.0, Vector3(0.42, -0.95, 0.2)], [0.35, Vector3(0.68, -0.75, 0.05)], [0.85, Vector3(1.0, -0.15, 0.1)]]
	var pole: Vector3 = AT[-1][1]
	if to.y <= AT[0][0]:
		pole = AT[0][1]
	else:
		for i in 4:
			if to.y < AT[i + 1][0]:
				pole = (AT[i][1] as Vector3).lerp(AT[i + 1][1], (to.y - AT[i][0]) / (AT[i + 1][0] - AT[i][0]))
				break
	pole.x += belly
	var over := -to.x * m.s # it has gone over to the other side: the elbow comes round in front
	if over > 0.0:
		pole = pole.lerp(Vector3(0.2, -0.85, -0.4), 0.85 * smoothstep(0.0, 0.6, over))
	pole.x *= m.s
	return pole.normalized()


## Which way the hand should be held, if anybody cares: [what of it, looks where], once or twice.
func _turned(m: Arm, how: Dictionary, inv: Transform3D) -> Array:
	var out := []
	var side := Vector3(-m.s, 0, 0)
	for h: Dictionary in [how, m.kept_how]:
		if h.has("turn"):
			return [inv.basis.orthonormalized() * (h.turn as Basis)]
		if h.has("aim"):
			out.append([h.get("tool", Vector3.DOWN), (inv.basis * (h.aim as Vector3)).normalized()])
		if h.has("palm"):
			out.append([side, (inv.basis * (h.palm as Vector3)).normalized()])
		if h.has("thumb"):
			out.append([Vector3.FORWARD, (inv.basis * (h.thumb as Vector3)).normalized()])
		if not out.is_empty():
			break
	return out


## The forearm turns the palm as far as it can, the wrist does the rest, as far as that goes.
func _wrist(m: Arm, turn: Array, e: Basis, dt: float) -> void:
	var e1 := 1.0 if _cut else 1.0 - exp(-dt * 11.0)
	if turn.is_empty(): # (nobody cares: in line with the forearm)
		m.twist = lerpf(m.twist, 0.0, e1)
		m.swing = m.swing.slerp(Quaternion.IDENTITY, e1).normalized()
	else:
		var h: Basis = turn[0] if turn[0] is Basis else Basis(_arc(e * (turn[0][0] as Vector3), turn[0][1])) * e
		if turn.size() > 1: # and round that, as near as possible to the second one
			var axis: Vector3 = turn[0][1]
			var now: Vector3 = h * (turn[1][0] as Vector3)
			var then: Vector3 = turn[1][1]
			now -= axis * now.dot(axis)
			then -= axis * then.dot(axis)
			if now.length() > 0.05 and then.length() > 0.05:
				h = Basis(axis, now.signed_angle_to(then, axis)) * h
		var q := (e.transposed() * h).get_rotation_quaternion()
		var twist := wrapf(2.0 * atan2(q.y, q.w), -PI, PI) if absf(q.y) + absf(q.w) > 0.01 else 0.0
		var swing := Quaternion(Vector3.UP, -twist) * q
		if swing.w < 0.0:
			swing = -swing
		twist = clampf(twist, -1.5, 1.5)
		var angle := swing.get_angle()
		if angle > 1.15:
			swing = Quaternion.IDENTITY.slerp(swing, 1.15 / angle)
		m.hq = m.hq.slerp((e * Basis(Vector3.UP, twist) * Basis(swing)).get_rotation_quaternion(), e1).normalized()
	# it trails behind the arm
	var hv := (e * Basis(Vector3.UP, m.twist)).transposed() * (m.v + m.off_v)
	var trail := (Vector2(hv.z, -hv.x) * 0.13).limit_length(0.3)
	m.drag = Vector2.ZERO if _cut else m.drag.lerp(trail, 1.0 - exp(-dt * 14.0))


## What the forearm and the wrist have to do, for the hand to be turned the way it is.
func _held(m: Arm, e: Basis) -> void:
	var q := (e.transposed() * Basis(m.hq)).get_rotation_quaternion()
	var twist := 2.0 * atan2(q.y, q.w) if absf(q.y) + absf(q.w) > 0.01 else m.twist
	var swing := Quaternion(Vector3.UP, -twist) * q
	if swing.w < 0.0:
		swing = -swing
	var angle := swing.get_angle()
	if angle > 1.4: # (on the way there it may go a little further than it would stay)
		swing = Quaternion.IDENTITY.slerp(swing, 1.4 / angle)
	m.twist = clampf(m.twist + wrapf(twist - m.twist, -PI, PI), -2.0, 2.0)
	m.swing = swing


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	if from.dot(to) < -0.9995:
		var any := from.cross(Vector3.UP)
		return Quaternion((any if any.length() > 0.1 else from.cross(Vector3.RIGHT)).normalized(), PI)
	return Quaternion(from, to)


static func _along(bone: Vector3, hinge: Vector3) -> Basis:
	var x := (hinge - bone * hinge.dot(bone)).normalized()
	return Basis(x, bone, x.cross(bone))


# --- The fingers --------------------------------------------------------------

func _fingers(m: Arm, how: Dictionary, dt: float) -> void:
	if m.joints.is_empty():
		return
	var to: Array = m.kept
	if to.is_empty():
		var g: Variant = how.get("grip", "loose")
		to = GRIPS[g] if g is String else (g if g is Array else round_it(float(g)))
	var e := 1.0 if _cut else 1.0 - exp(-dt * 14.0)
	var open := 0.0 if m.kept.is_empty() and how.has("grip") and m.left > 0.0 else 1.0
	if open == 0.0: # it opens on the way there, and closes when it is there
		open = 1.0 - smoothstep(0.05, 0.22, m.left)
	var ready: Array = GRIPS.cup
	var alive := 0.05 * sin(_t * 0.9 + m.s) if m.kept.is_empty() and not m.led else 0.0
	var g := m.grip
	var changed := false
	for i in 9:
		var want: float = lerpf(minf(float(ready[i]), float(to[i])), float(to[i]), open) + (alive * (1.0 + 0.3 * (i & 1)) if i < 4 else 0.0)
		var now := lerpf(g[i], want, e)
		if absf(now - g[i]) > 0.0005:
			g[i] = now
			changed = true
	if not changed:
		return
	var s := -m.s
	m.joints[0].rotation = Vector3(0, 0, s * g[0])
	m.joints[1].rotation = Vector3(0, 0, s * g[1])
	m.joints[2].rotation = Vector3(0, 0, s * g[2])
	m.joints[3].rotation = Vector3(0, 0, s * g[3])
	m.joints[4].rotation = Vector3(g[6], m.s * g[4], s * g[7])
	m.joints[5].rotation = Vector3(0, m.s * g[8], s * g[5])
