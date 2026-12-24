extends Control
## Behind the menu: a corridor you are clicking into. Each click sends a ring down it and the
## dots light as it passes, then die. At the far end something stands that a corridor does not
## have. With every click it is closer, and it never moves while you can see it.

const PERIOD := 4.6
const SPEED := 9.0
const STANDS := [0.0, 13.0, 10.5, 8.2, 6.2, 4.5, 0.0, 0.0] # how far away he is at each click (0 = nobody)

var _pts := PackedVector3Array()
var _bright := PackedFloat32Array()
const Npc := preload("res://scripts/npc.gd")
var _him := PackedVector3Array()       # z = how bright
var _peg := PackedVector3Array()
var _t := -1.2
var _n := 0
var _click: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 1500: # walls, floor, a little ceiling
		var z := rng.randf_range(0.8, 16.0)
		var s := rng.randf()
		if s < 0.4:
			_add(Vector3(-1.1 if rng.randf() < 0.5 else 1.1, rng.randf_range(-1.3, 1.2), z), 0.4)
		elif s < 0.9:
			_add(Vector3(rng.randf_range(-1.1, 1.1), -1.35, z), 0.45)
		else:
			_add(Vector3(rng.randf_range(-1.1, 1.1), 1.25, z), 0.2)
	for sx in [-1.1, 1.1]: # long edges
		for i in 230:
			_add(Vector3(sx, -1.35, 0.8 + i * 0.066), 1.0)
			_add(Vector3(sx, 1.25, 0.8 + i * 0.066), 0.6)
		for d in 4: # door frames
			var z0 := 2.6 + d * 3.3 + (0.9 if sx > 0 else 0.0)
			for i in 34:
				_add(Vector3(sx, -1.35 + i * 0.06, z0), 0.95)
				_add(Vector3(sx, -1.35 + i * 0.06, z0 + 0.9), 0.95)
			for i in 14:
				_add(Vector3(sx, 0.69, z0 + i * 0.065), 0.95)
	_catch_him(rng)
	_click = AudioStreamPlayer.new()
	_click.stream = load("res://audio/tongue_click.wav")
	_click.volume_db = -16.0
	add_child(_click)


## His real body (npc.gd), as an echo from the front would catch it: the outline, and a thin fill.
func _catch_him(rng: RandomNumberGenerator) -> void:
	var man := Npc.new()
	var cfg: Dictionary = load("res://scripts/main.gd").FATHER.duplicate()
	man.setup(cfg)
	man.act = "still"
	man.position = Vector3(0, -200, 0)
	add_child(man)
	for i in 3:
		await get_tree().physics_frame
	var eye := man.global_position + Vector3(0, 1.3, -5.0)
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 0b10
	q.from = eye
	for part in man.find_children("*", "StaticBody3D", true, false):
		var red := int(part.get_meta("echo_material")) == 5
		for mi in part.find_children("*", "MeshInstance3D", false, false):
			var f: PackedVector3Array = mi.mesh.get_faces()
			for k in range(0, f.size(), 3):
				var pa: Vector3 = mi.global_transform * f[k]
				var pb: Vector3 = mi.global_transform * f[k + 1]
				var pc: Vector3 = mi.global_transform * f[k + 2]
				var n := (pc - pa).cross(pb - pa)
				var tries := n.length() * 0.5 * 5200.0
				for j in int(tries) + (1 if rng.randf() < fposmod(tries, 1.0) else 0):
					var u := sqrt(rng.randf())
					var v := rng.randf()
					var p := pa * (1.0 - u) + pb * (u * (1.0 - v)) + pc * (u * v)
					var facing := n.normalized().dot((eye - p).normalized())
					if facing < -0.05:
						continue
					var rim := facing < 0.4
					if rim:
						q.to = eye + (p + n.normalized() * 0.03 - eye) * 1.15
						rim = space.intersect_ray(q).is_empty()
					if not rim and rng.randf() > 0.42 * clampf(facing * 1.4, 0.0, 1.0):
						continue
					var l := man.to_local(p)
					(_peg if red else _him).append(Vector3(-l.x, l.y - 1.35, 1.0 if rim else 0.4))
	man.queue_free()


func _add(p: Vector3, b: float) -> void:
	_pts.append(p)
	_bright.append(b)


func _process(delta: float) -> void:
	_t += delta
	if _t > PERIOD:
		_t = 0.0
		_n = (_n + 1) % STANDS.size()
		_click.play()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _t < 0.0:
		return
	var mid := size * Vector2(0.5, 0.47)
	var f := size.y * 0.72
	var fade := 1.0 - smoothstep(2.4, PERIOD - 0.5, _t)
	var him: float = STANDS[_n]
	for i in _pts.size():
		var p := _pts[i]
		var age := _t - p.z / SPEED
		if age < 0.0:
			continue
		if him > 0.0 and p.z > him and absf(p.x * him / p.z) < 0.3 and p.y * him / p.z < 0.3:
			continue # he is in the way
		var b := _bright[i] * exp(-p.z * 0.16) * fade * (1.0 + 1.2 * exp(-age * 9.0))
		if b > 0.02:
			draw_circle(mid + Vector2(p.x, -p.y) * f / p.z, clampf(5.2 / p.z, 0.8, 2.6), Color(0.8, 0.87, 1.0, minf(b, 1.0)))
	if him > 0.0 and _t > him / SPEED:
		var b := minf(exp(-him * 0.1) * fade * 1.5, 1.0)
		for p in _him:
			draw_circle(mid + Vector2(p.x, -p.y) * f / him, clampf(6.0 / him, 0.8, 1.5), Color(0.95, 0.97, 1.0, b * p.z))
		for p in _peg:
			draw_circle(mid + Vector2(p.x, -p.y) * f / him, clampf(6.0 / him, 0.8, 1.5), Color(1.0, 0.1, 0.07, b))
