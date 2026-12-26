extends RefCounted
## A wide skirt (npc.gd): four panels that hang from the hips, front, back, left, right, each a heavy
## cloth on a hinge. It flares when she turns, trails when she walks, swings on when she stops, and
## her knees push it.

const DIRS := {"skF": Vector3(0, 0, -1), "skB": Vector3(0, 0, 1), "skL": Vector3(-1, 0, 0), "skR": Vector3(1, 0, 0)}
const LONG := 0.62               # from the hips to the hem (m)
const SLACK := 0.46              # how far a thigh goes before it finds the cloth

var _p: Node3D
var _a := {}                     # name -> how far that panel stands out (radians), and how fast it goes
var _v := {}
var _was := Vector3.ZERO
var _speed := Vector3.ZERO
var _yaw := 0.0
var _spin := 0.0
var hem := 0.0                   # how high it ends, where it is highest (m above the ground, as she was sculpted)


func setup(p: Node3D) -> void:
	_p = p
	snap()


func snap() -> void:
	for n in DIRS:
		_a[n] = 0.0
		_v[n] = 0.0
	_was = Vector3.INF


func move(delta: float) -> void:
	var hips: Node3D = _p.hips
	var size: float = maxf(_p.scale.y, 0.01)
	var at := hips.global_position / size # (as big as she is, she moves like herself)
	var yaw := hips.global_basis.get_euler().y
	if _was == Vector3.INF or delta <= 0.0 or at.distance_to(_was) > 0.8:
		_was = at
		_yaw = yaw
		_speed = Vector3.ZERO
		_spin = 0.0
	var dt := clampf(delta, 0.0001, 0.05)
	var speed := (at - _was) / maxf(delta, 0.0001)
	var push := ((speed - _speed) / dt).limit_length(14.0)
	_speed = _speed.lerp(speed, minf(1.0, dt * 18.0))
	_spin = lerpf(_spin, angle_difference(_yaw, yaw) / maxf(delta, 0.0001), minf(1.0, dt * 14.0))
	_was = at
	_yaw = yaw
	var into := hips.global_basis.orthonormalized().inverse()
	var down := into * Vector3.DOWN
	var go := into * _speed
	var jerk := into * push
	hem = 0.0
	for n in DIRS:
		var out: Vector3 = DIRS[n]
		var rest := atan2(down.dot(out), -down.y) + atan(_spin * _spin * 0.036) - go.dot(out) * 0.24
		for right in [true, false]: # the thigh behind it
			var knee: Vector3 = into * ((_p.knee_r if right else _p.knee_l).global_position - (_p.hip_r if right else _p.hip_l).global_position)
			rest = maxf(rest, atan2(knee.dot(out), -knee.y) - SLACK)
		_v[n] += ((rest - _a[n]) * 30.0 - _v[n] * 3.4 - jerk.dot(out) / LONG * 0.55) * dt
		_a[n] = clampf(_a[n] + _v[n] * dt, -0.13, 1.3)
		hem = maxf(hem, 0.955 - cos(_a[n]) * LONG)
		(_p.joint[n] as Node3D).basis = Basis(Vector3.DOWN.cross(out).normalized(), _a[n])
