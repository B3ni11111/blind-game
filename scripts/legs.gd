extends RefCounted
## How legs move: everybody's. A foot that is on the ground stays where it is, whatever the body
## over it does, until it is lifted, carried and put down again:
##  - walking: it lands ahead of the body with the heel first, the body goes over it, the heel comes
##    up, the toes leave the ground last. The strides are npc.gd's clock (`_phase`), so that a foot
##    comes down when its step is heard.
##  - standing: as soon as the body has turned or gone away from over it, it follows, one foot after
##    the other. That is also how they stop, how they turn where they stand, and how they dance.
##  - the knees give when the hips come down.
## His wooden one does not bend and has no heel: it swings round in a stiff arc.

const LIFT := 0.62               # of a stride a foot is on the ground


class Leg:
	var right := true
	var s := 1.0                   # 1: the right one, -1: the left one
	var hip: Node3D
	var knee: Node3D
	var ankle: Node3D
	var thigh := 0.45
	var shin := 0.42
	var st := Basis()              # how the bones lie in their joints
	var ss := Basis()
	var sole := 0.07               # how high the ankle is over the ground
	var ball := 0.12               # ...and how far in front of it the foot bends
	var under := Vector3.ZERO      # where it stands when they stand (their space)
	var wood := false
	var at := Vector3.ZERO         # the place on the ground under the ankle (world)
	var yaw := 0.0
	var from := Vector3.ZERO
	var from_yaw := 0.0
	var k := 1.0                   # how much of its step is done (1: it stands)
	var astray := Vector3.ZERO     # how far beside the place where it should be it comes down (their space)
	var lifts := 1.0               # how high it goes, this time
	var begin := 0.0               # the first step from where they stood is a short one: it begins here
	var secs := 0.3                # how long a step that is not a stride takes
	var high := 0.0                # off the ground
	var pitch := 0.0               # the heel up (< 0), the toes up (> 0)
	var out := 0.0                 # the wooden one: how far out it swings


signal landed(at: Vector3, right: bool) # a small step, where they stand

var who: Node3D
var r := Leg.new()
var l := Leg.new()
var _cut := true
var air := 0.0                   # how high they jump right now (m)
var rooted := 0.0                # so long (s) the feet stay where they are, whatever the body does
var _was := Vector3.ZERO         # where they were in the last frame, and how fast they go
var _vel := Vector3.ZERO


func setup(person: Node3D) -> void:
	who = person
	for g: Leg in [r, l]:
		g.right = g == r
		g.s = 1.0 if g.right else -1.0
		g.hip = who.hip_r if g.right else who.hip_l
		g.knee = who.knee_r if g.right else who.knee_l
		g.ankle = who.ankle_r if g.right else who.ankle_l
		g.wood = g.right and who.peg_leg
		g.thigh = g.knee.position.length()
		var bind: Vector3 = who.hips.position + g.hip.position + g.knee.position + g.ankle.position
		g.sole = bind.y
		g.ball = who._hip_y * 0.13
		var low := g.ankle.position + (Vector3(0, -g.sole, 0) if g.wood else Vector3.ZERO)
		g.shin = low.length()
		g.st = _along(g.knee.position.normalized(), Vector3.RIGHT).transposed()
		g.ss = _along(low.normalized(), Vector3.RIGHT).transposed()
		g.under = Vector3(bind.x, 0, bind.z)


## A cut: they stand where they have been put.
func snap() -> void:
	_cut = true


## The feet stand here, as if the body were over them, and stay so for a while: up from a chair, or
## down on one, it is the body that goes, and not the feet.
func plant(here: Transform3D, seconds: float) -> void:
	for g: Leg in [r, l]:
		g.at = here * g.under
		g.yaw = here.basis.get_euler().y
		g.k = 1.0
		g.high = 0.0
		g.pitch = 0.0
		g.out = 0.0
	_was = who.global_position
	_vel = Vector3.ZERO
	_cut = false
	rooted = seconds


## They set off: the foot that is further back goes first. The clock starts where it leaves the ground.
func set_off() -> void:
	var ahead := -who.global_basis.z
	var first := r if (r.at - l.at).dot(ahead) < 0.0 else l
	for g: Leg in [r, l]:
		if g.k < 1.0: # (in the air already: it goes on from there, or is down in a moment, and the other one goes)
			first = g if g.k < 0.6 else (l if g.right else r)
			g.from = g.at
			g.from_yaw = g.yaw
			g.k = 0.0001 if g.k < 0.6 else 1.0
	first.begin = 0.4
	who._phase = PI * 0.5 + TAU * (LIFT + (first.begin - 0.02) * (1.0 - LIFT)) - (PI if first.right else 0.0)
	who._last_strike = int(floor((who._phase - PI * 0.5) / PI))


## Where the feet go. `moving`: on their way somewhere, `left`: how far that still is.
func tread(delta: float, moving: bool, left := 100.0) -> void:
	var me := who.global_transform
	var big := me.basis.get_scale().x
	var yaw := who.global_rotation.y
	var now := me.origin
	if air > 0.001:
		for g: Leg in [r, l]:
			g.at = me * g.under
			g.yaw = yaw
			g.k = 1.0
			g.high = air
			g.pitch = 0.0 if g.wood else -minf(air * 3.0, 0.6)
			g.out = 0.0
		_was = now
		return
	if rooted > 0.0:
		rooted -= delta
		_was = now
		_vel = Vector3.ZERO
		return
	if _cut or now.distance_to(_was) > 0.6 * big:
		for g: Leg in [r, l]:
			g.at = me * g.under
			g.yaw = yaw
			g.k = 1.0
			g.high = 0.0
			g.pitch = 0.0
			g.out = 0.0
		_was = now
		_vel = Vector3.ZERO
		_cut = false
		return
	_vel = _vel.lerp((now - _was) / delta, 1.0 - exp(-delta * 12.0))
	_was = now
	if moving:
		_stride(delta, me, yaw, left)
	else: # (they turn: a foot that is lifted now comes down where they will stand by then, and not where they will stand in the end)
		var soon: float = clampf(who._turn_v * 0.15, -0.6, 0.6) if absf(who._turn_v) > 0.5 else who._lag - clampf(who._lag, -0.7, 0.7)
		_shuffle(delta, Transform3D(Basis(Vector3.UP, soon) * me.basis, now), yaw + soon, big)


func _stride(delta: float, me: Transform3D, yaw: float, left: float) -> void:
	var length: float = who.speed * who.step_interval
	var cycle: float = 2.0 * who.step_interval / who.pace
	var back: bool = who.backwards
	for g: Leg in [r, l]:
		var at := fposmod((who._phase - PI * 0.5) / TAU + (0.5 if g.right else 0.0), 1.0)
		var u := (at - LIFT) / (1.0 - LIFT)
		if back:
			u = 1.0 - u if u > 0.0 else -1.0
		if u > 0.0 and g.begin > 0.0:
			u = maxf((u - g.begin) / (1.0 - g.begin), 0.0)
			if u == 0.0: # (any moment now)
				continue
		if u <= 0.0: # on the ground
			if g.k < 1.0:
				g.k = 1.0
			g.begin = 0.0
			g.high = maxf(g.high - delta * 0.3, 0.0)
			g.out = 0.0
			var rolls := smoothstep(0.42, LIFT, at) if not back else 0.0
			g.pitch = 0.0 if g.wood else lerpf(0.3 * (1.0 - smoothstep(0.0, 0.1, at)), -0.75, rolls)
			continue
		if g.k >= 1.0: # (no two steps are alike: a little further, a little to the side)
			g.from = g.at
			g.from_yaw = g.yaw
			var tell := "right" if g.right else "left"
			g.astray = Vector3(0.018 * who.rhythm.next(tell + " side", 0.4), 0.0, -0.035 * length * who.rhythm.next(tell + " far", 0.6))
			g.lifts = 1.0 + 0.16 * who.rhythm.next(tell + " up", 0.5)
			if g.wood and who.drags:
				g.lifts = 0.12
		g.k = clampf(u, 0.0, 0.999)
		var ahead := minf(_vel.length() * (1.0 - u) * (1.0 - g.begin) * (1.0 - LIFT) * cycle + length * lerpf(1.0, who.step_short, 0.6) * (0.54 if g.begin == 0.0 else 0.4), left + 0.02)
		var there: Transform3D = who.further(ahead) # (round the corner, if there is one)
		var to := _on_the_ground(there * (g.under + g.astray * smoothstep(0.0, 0.5, left)), me.basis.get_scale().x)
		var e := smoothstep(0.0, 1.0, u)
		g.at = g.from.lerp(to, lerpf(u, e, 0.7))
		g.at.y = _over_the_edge(g.from.y, to.y, u)
		_past_the_other(g, me)
		g.yaw = lerp_angle(g.from_yaw, there.basis.get_euler().y, e)
		var arc := sin(PI * u)
		g.high = maxf((0.022 if g.wood else 0.05 * who._hip_y) * arc * g.lifts, g.high - delta * 0.3)
		g.out = (0.09 if g.wood else 0.0) * arc
		g.pitch = 0.0 if g.wood else (lerpf(-0.75, 0.3, smoothstep(0.0, 0.75, u)) if not back else -0.3 * arc)


## They stand: a foot that is not under them any more follows, one at a time.
func _shuffle(delta: float, me: Transform3D, yaw: float, big: float) -> void:
	for g: Leg in [r, l]:
		if g.k >= 1.0:
			g.pitch = lerpf(g.pitch, 0.0, 1.0 - exp(-delta * 14.0))
			g.high = 0.0
			continue
		g.k = minf(1.0, g.k + delta / g.secs)
		var to := _on_the_ground(me * g.under + _vel * g.secs * 0.6, big)
		var far := g.from.distance_to(to) / big
		var e := smoothstep(0.0, 1.0, g.k)
		g.at = g.from.lerp(to, e)
		g.at.y = _over_the_edge(g.from.y, to.y, g.k)
		_past_the_other(g, me)
		g.yaw = lerp_angle(g.from_yaw, yaw, e)
		g.high = (0.012 + 0.09 * minf(far, 0.5)) * sin(PI * g.k) * big
		g.pitch = 0.0 if g.wood else -0.35 * sin(PI * minf(g.k * 1.4, 1.0)) * clampf(far * 5.0, 0.3, 1.0)
		if g.k >= 1.0:
			landed.emit(g.at, g.right)
	if r.k < 1.0 or l.k < 1.0:
		return
	var worst: Leg = null
	var most := 1.0
	for g: Leg in [r, l]:
		var off := (me * g.under - g.at) / big
		off.y = 0.0
		var by := angle_difference(g.yaw, yaw)
		var need := maxf(off.length() / 0.07, absf(by) / 0.45)
		if need > 1.0 and (by * g.s < -0.1 or absf(by) < 0.1 and off.dot(me.basis.x) * g.s > 0.03):
			need *= 1.7 # (the foot on the side they turn to, or step to, opens the way: the other one would cross it)
		if need > most:
			most = need
			worst = g
	if worst:
		worst.from = worst.at
		worst.from_yaw = worst.yaw
		worst.k = 0.0001
		worst.secs = clampf(0.24 + 0.3 * ((me * worst.under - worst.at).length() / big), 0.24, 0.5)


## On the stairs a foot is on a step, wherever the body is by then.
var _steps := 0.0                # so long (s) they have been on something that is not level

func _on_the_ground(at: Vector3, big: float) -> Vector3:
	if absf(_vel.y) > 0.03:
		_steps = 1.0
	elif _steps <= 0.0:
		return at
	else:
		_steps -= who.get_process_delta_time()
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.34 * big, 0), at - Vector3(0, 0.4 * big, 0), 0b1)
	var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
	return Vector3(at.x, hit.position.y, at.z) if hit and hit.normal.y > 0.6 else at


## Up a step the foot is up before it is there; down one it is there first.
static func _over_the_edge(from: float, to: float, k: float) -> float:
	return lerpf(from, to, smoothstep(0.0, 0.55, k) if to > from else smoothstep(0.45, 1.0, k))


## One leg does not go through the other: the right foot goes past the left one on the right of it.
func _past_the_other(g: Leg, me: Transform3D) -> void:
	var o := l if g.right else r
	var off := me.basis.inverse() * (g.at - o.at)
	var least := absf(g.under.x) + absf(o.under.x) - 0.035
	var need := (least - off.x * g.s) * smoothstep(0.34, 0.16, absf(off.z))
	if need > 0.0:
		g.at += me.basis.x * (g.s * need)


## How much lower the hips are when a heel comes down, at a full step, than when they go over that leg.
func dip() -> float:
	var flat: float = who.speed * who.step_interval * 0.54 / who.scale.x
	var long := (l.thigh + l.shin) * 0.996
	return maxf(who._hip_y * 0.97 - (sqrt(maxf(long * long - flat * flat, long * long * 0.5)) + l.sole - l.hip.position.y), 0.0)


## How high the hips can be at most, so that the leg in front still reaches the ground.
func room() -> float:
	var inv := who.global_transform.affine_inverse()
	var most := 10.0
	for g: Leg in [r, l]:
		var to := inv * g.at - Vector3(who.hips.position.x + g.hip.position.x, 0, who.hips.position.z)
		if to.z > 0.0: # (behind them: there the heel comes up)
			continue
		var long := (g.thigh + g.shin) * 0.996
		var flat := Vector2(to.x, to.z).length() * sin(PI * 0.5 * clampf((g.k - 0.45) / 0.55, 0.0, 1.0)) # (they come down onto it, and do not drop)
		var up := sqrt(maxf(long * long - flat * flat, long * long * 0.5))
		most = minf(most, up + (0.0 if g.wood else g.sole) + to.y + (g.high if air > 0.001 else 0.0) - g.hip.position.y)
	return most


## The bones, once the hips are where they are.
func solve() -> void:
	var me := who.global_transform
	var inv := me.affine_inverse()
	var pelvis: Basis = (inv.basis * who.hips.global_basis).orthonormalized()
	for g: Leg in [r, l]:
		var from := inv * g.hip.global_position
		var ground := inv * g.at
		var turn := Basis(Vector3.UP, who._lag + clampf(angle_difference(who.global_rotation.y + who._lag, g.yaw), -1.2, 1.2))
		var big := me.basis.get_scale().x
		ground.y += g.high / big
		ground.x += g.s * g.out
		var long := g.thigh + g.shin
		var pitch := g.pitch
		var foot := ground if g.wood else _ankle(g, ground, turn, pitch)
		if not g.wood: # further than the leg is long: the heel comes up
			for i in 8:
				if from.distance_to(foot) < long * 0.997 or pitch < -1.1:
					break
				pitch -= 0.14
				foot = _ankle(g, ground, turn, pitch)
		var to := foot - from
		var far := clampf(to.length(), 0.12, long * 0.999)
		var dir := to.normalized()
		var pole := turn * Vector3(g.s * 0.1, 0.0, -1.0)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var c := clampf((g.thigh * g.thigh + far * far - g.shin * g.shin) / (2.0 * g.thigh * far), -1.0, 1.0)
		var knee := dir * (g.thigh * c) + pole * (g.thigh * sqrt(1.0 - c * c))
		var hinge := dir.cross(pole)
		var t := _along(knee / g.thigh, hinge) * g.st
		var s := _along((dir * far - knee).normalized(), hinge) * g.ss
		g.hip.basis = pelvis.transposed() * t
		g.knee.basis = t.transposed() * s
		g.ankle.basis = Basis() if g.wood else s.transposed() * turn * Basis(Vector3.RIGHT, pitch)


## Where the ankle is over this place on the ground: the heel comes up round the ball of the foot,
## the toes come up round the heel.
func _ankle(g: Leg, ground: Vector3, turn: Basis, pitch: float) -> Vector3:
	if pitch >= 0.0:
		return ground + Vector3(0, g.sole + g.ball * 0.25 * sin(pitch), 0)
	var a := -pitch
	var up := g.sole * cos(a) + g.ball * sin(a)
	var on := g.ball * (1.0 - cos(a)) + g.sole * sin(a)
	return ground + turn * Vector3(0, up, -on)


static func _along(bone: Vector3, hinge: Vector3) -> Basis:
	var x := (hinge - bone * hinge.dot(bone)).normalized()
	return Basis(x, bone, x.cross(bone))
