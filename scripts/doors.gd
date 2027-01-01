extends Node3D
## A door swings on its hinge until something is in its way. Whoever stands there holds it up, and it goes on
## when they are through; you it pushes, gently, as long as there is somewhere for you to go. A chair in front
## of it is pushed along, and that is heard (whoever puts one behind a door will hear who comes in). What lies
## on the floor there gets a kick.

signal meets(what: Node3D, at: Vector3, way: Vector3, fast: float, by_you: bool) # a chair, a mug: it is in its way
signal shut(panel: Node3D)                 # it is really shut now

const TIME := 0.9                # from shut to open (s)
const PATIENCE := 2.5            # nobody holds it up for longer than that
const THICK := 0.025
const HEAVY := 0.8               # a door that has something in front of it goes no faster than this (m/s)
const HOLDS := ["hips", "spine", "chest", "head", "hipL", "knL", "hipR", "knR"] # (an arm may be on the handle)

var you: Node3D
var _swings := {}                # a door -> [from, to (degrees), how far it has come (0..1), how long it has been held up, by you]


func swing(panel: StaticBody3D, to: float, by_you: bool) -> void:
	var now: float = (panel.get_parent() as Node3D).rotation_degrees.y
	_swings[panel] = [now, to, 0.0, 0.0, by_you]


## From where to where it swings now (degrees, as its hinge stands).
func sweep(panel: StaticBody3D) -> Array:
	var now: float = (panel.get_parent() as Node3D).rotation_degrees.y
	return [now, _swings[panel][1]] if _swings.has(panel) else [now, now]


func _physics_process(delta: float) -> void:
	for panel: StaticBody3D in _swings.keys():
		var s: Array = _swings[panel]
		var pivot := panel.get_parent() as Node3D
		var full := maxf(absf(s[1] - s[0]) / 100.0, 0.12) # (the way back from halfway is shorter)
		var k := minf(s[2] + delta / (TIME * full), 1.0)
		var angle := lerpf(s[0], s[1], 0.5 - 0.5 * cos(PI * k))
		var was := pivot.rotation_degrees.y
		if absf(angle - was) > 0.0001 and s[3] < PATIENCE and _in_the_way(panel, pivot, angle, deg_to_rad(angle - was) / delta, s[4]):
			s[3] += delta
			continue
		pivot.rotation_degrees.y = angle
		var closes: bool = s[1] == 0.0 and s[2] < 0.86 and k >= 0.86
		s[2] = k
		if closes:
			shut.emit(panel)
		if k >= 1.0:
			_swings.erase(panel)


## Would the door be in somebody, or something, if it went on? (`turning`: how fast, rad/s)
func _in_the_way(panel: StaticBody3D, pivot: Node3D, angle: float, turning: float, by_you: bool) -> bool:
	var at := (pivot.get_parent() as Node3D).global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(angle)), pivot.position)
	var size: Vector3 = panel.get_meta("size")
	var stop := false
	if you and not you.hidden and absf(you.global_position.y - pivot.global_position.y) < 1.8:
		var p := at.affine_inverse() * you.global_position
		var near := Vector2(clampf(p.x, 0.0, size.x + 0.01), 0.0).distance_to(Vector2(p.x, p.z))
		var free: bool = not you.seated and not you.frozen and you.led.is_empty()
		if near < 0.28 + THICK - (0.04 if free else 0.0): # (4 cm: it is pushing you already, player.gd gives way)
			stop = true
	var shape := BoxShape3D.new()
	shape.size = size - Vector3(0.02, 0.04, 0.004)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = at * panel.transform
	q.collision_mask = 0b11
	var not_these: Array[RID] = [panel.get_rid()]
	for c in panel.get_children():
		if c is CollisionObject3D:
			not_these.append(c.get_rid())
	q.exclude = not_these
	for hit in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var what := hit.collider as Node3D
		if what == null:
			continue
		if what.has_meta("figure"):
			if what.is_visible_in_tree() and String(what.get_meta("figure").body.bones[what.get_meta("bone")]) in HOLDS:
				stop = true
		elif what.is_in_group("chairs") or what.is_in_group("grabbable"):
			var arm := (what.global_position - pivot.global_position) * Vector3(1, 0, 1)
			var way := Vector3(turning * arm.z, 0, -turning * arm.x)
			if way.length() > 0.05:
				meets.emit(what, what.global_position + Vector3(0, 0.3 if what.is_in_group("chairs") else 0.0, 0) - way.normalized() * 0.2, way.normalized(), minf(way.length(), HEAVY), by_you)
			stop = true
	return stop
