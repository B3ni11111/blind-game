extends Node
## (Tests.) What can be seen of people without a picture, so also with --headless:
##  --motion=<file>  writes down, frame by frame, where everybody's hands and elbows are, so that
##                   tools/motion.mjs can say where somebody moves like a machine: the same stroke
##                   again and again, a jump, an arm that is always straight.
##  --poses=<file>   writes down at every picture a scene would take (and with --film=<picture> ten
##                   times a second for some seconds after that one) how everybody stands, what they
##                   hold and what is round them. tools/poses.mjs draws that, from any side.
##  --law            says (LAW ...) when the one law of all scenes is broken where the player could notice:
##                   somebody or something is suddenly somewhere else, turns on the spot without turning,
##                   is there or gone all at once, shows itself though nobody touches it, or a smell is
##                   left of what is not there any more. The black between scenes hides everything.

const Outline := preload("res://scripts/outline.gd")

var main: Node
var out: FileAccess
var poses: FileAccess
var film := ""
var film_secs := 6.0
var _t := 0.0
var _shot := ""
var _film_left := 0.0
var _next := 0.0
var _known := {}
var law := false
var _long := 0.0                 # how long this frame really was
var _smelt := {}                 # smell -> where its thing was a frame ago


func _ready() -> void:
	process_priority = 1000 # when everybody is where they will be drawn


func _process(delta: float) -> void:
	_t += delta
	var shot: String = main.story.last_shot if main.story else ""
	if out:
		_write_motion("%d %s" % [main.chapter, shot] if main.story else "")
	if law and main.story:
		_long = delta
		_keep_the_law(minf(delta, 0.2), shot)
	if poses == null:
		return
	if shot != _shot:
		_shot = shot
		_write_pose(shot)
		if shot == film:
			_film_left = film_secs
			_next = 0.1
	elif _film_left > 0.0:
		_film_left -= delta
		_next -= delta
		if _next <= 0.0:
			_next += 0.1
			_write_pose("%s+%.1f" % [shot, film_secs - _film_left])


var _were := {}                # somebody or something -> [where, turned how]
var _things: Array = []
var _look_again := 0.0
var _measure := 0.0
var _told := {}
var _you := Vector3.ZERO
var _put_there := 0.0
const NEAR := 14.0

func _tell(what: String, who: String, shot: String, note: String) -> void:
	var key := "%s %s %d %s" % [what, who, main.chapter, shot]
	if not _told.has(key):
		_told[key] = true
		print("LAW %-9s %-12s %2d after %-24s t=%6.1f  %s" % [what, who, main.chapter, shot, _t, note])


## In somebody's pocket, or in yours: there a thing is nowhere.
func _pocketed(at: Vector3) -> bool:
	if at.distance_to(main.player.global_position + Vector3(0, 0.7, 0)) < 0.75:
		return true
	for p in main.people:
		if p.visible and (at.distance_to(p.hips.global_position) < 0.5 or at.distance_to(p.head.global_position) < 0.25): # (or into a mouth)
			return true
	return false


## Nobody walks through anybody, or stands in the furniture.
func _room_for_everybody(shot: String, notices: Callable) -> void:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var there: Array = main.people.filter(func(p): return p.visible and p.global_position.y > -5.0 and notices.call(p.global_position, NEAR))
	for i in there.size():
		var p: Node3D = there[i]
		var chest: Vector3 = p.chest.global_position if "chest" in p else p.hips.global_position
		for q in there.slice(i + 1):
			if q in [p.foe, p.partner] or p in [q.foe, q.partner]:
				continue
			var other: Vector3 = q.chest.global_position if "chest" in q else q.hips.global_position
			if Vector2(chest.x - other.x, chest.z - other.z).length() < 0.2 and absf(chest.y - other.y) < 0.6:
				_tell("through", p.name, shot, "and %s are in each other at %.2v, acts '%s' '%s'" % [q.name, p.global_position, p.act, q.act])
		if p.act in p.FLOOR_ACTS:
			continue
		if _put_there <= 0.0 and p.act == "" and not p.nav_path.is_empty() and Vector2(chest.x - main.player.global_position.x, chest.z - main.player.global_position.z).length() < 0.2:
			_tell("through", p.name, shot, "and you are in each other at %.2v" % p.global_position)
		var ball := PhysicsShapeQueryParameters3D.new()
		ball.shape = SphereShape3D.new()
		ball.shape.radius = 0.07
		ball.transform.origin = chest
		ball.collision_mask = 1
		for hit in space.intersect_shape(ball, 4):
			var b: Node = hit.collider
			if b != main.player and b.name != "Wardrobe" and not b.has_meta("holder") and not main.people.any(func(o): return o.is_ancestor_of(b) or o == b):
				_tell("inside", p.name, shot, "in %s at %.2v (that is at %.2v), act '%s'" % [b.name, p.global_position, b.global_position, p.act])


func _keep_the_law(dt: float, shot: String) -> void:
	var cam: Vector3 = main.player.camera.global_position
	_put_there = maxf(_put_there - dt, 0.0)
	if main.player.global_position.distance_to(_you) > 0.5: # (the test player goes from place to place in one step)
		_put_there = 1.0
	_you = main.player.global_position
	var ears = main.sound_sight
	var dark: bool = main.cinema._black.color.a > 0.9 or main._ending != ""
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var notices := func(at: Vector3, how_near: float) -> bool:
		if at.y < -5.0 or cam.distance_to(at) > how_near or ears.occlusion(at + Vector3(0, 0.5, 0)) < 0.2:
			return false
		if cam.distance_to(at) > 4.5 and ears.light_at(at + Vector3(0, 0.9, 0)) < 0.04: # (no click goes that far, and nothing sounds there)
			return false
		var q := PhysicsRayQueryParameters3D.create(cam, at + Vector3(0, 0.9, 0), 1) # (a wall between you hides it)
		q.exclude = [main.player.get_rid()]
		var hit := space.intersect_ray(q)
		return hit.is_empty() or hit.position.distance_to(at + Vector3(0, 0.9, 0)) < 0.35
	for p in main.people:
		if p == main.me: # (that is you, seen from outside)
			continue
		var here: bool = p.visible and p.global_position.y > -5.0
		var at: Vector3 = p.global_position
		var ahead: Vector3 = p.hips.global_basis.z
		var yaw := atan2(ahead.x, ahead.z)
		var was = _were.get(p)
		if was != null and not dark:
			var by: float = at.distance_to(was[0])
			var turned := absf(angle_difference(was[1], yaw))
			if here and was[2]:
				if by > maxf(0.3, 7.0 * dt) and (notices.call(at, NEAR) or notices.call(was[0], NEAR)):
					_tell("jump", p.name, shot, "%.1f m, %.1f m from you, act '%s'" % [by, cam.distance_to(at), p.act])
				elif turned > maxf(0.45, 10.0 * _long) and not p.act in p.FLOOR_ACTS and absf(ahead.normalized().y) < 0.8 and notices.call(at, NEAR):
					_tell("spin", p.name, shot, "%d degrees, %.1f m from you, act '%s'" % [rad_to_deg(turned), cam.distance_to(at), p.act])
			elif here and notices.call(at, 7.0):
				_tell("appears", p.name, shot, "%.1f m from you" % cam.distance_to(at))
			elif was[2] and not here and notices.call(was[0], 7.0):
				_tell("vanishes", p.name, shot, "%.1f m from you" % cam.distance_to(was[0]))
		_were[p] = [at, yaw, here]
		if here and not dark and p.figure._touch_until > main.scanner.clock:
			var felt: Vector3 = p.figure._mat.live.get_shader_parameter("touch_at")
			if felt.distance_to(main.player.global_position + Vector3(0, 0.95, 0)) > 1.75 and _put_there <= 0.0:
				_tell("felt", p.name, shot, "%.1f m from you" % felt.distance_to(cam))
	_look_again -= dt
	if _look_again <= 0.0:
		_look_again = 1.0
		_things = get_tree().get_nodes_in_group("grabbable") + get_tree().get_nodes_in_group("interactive")
		for p in main.people:
			for h in p.things:
				if not h.thing in _things:
					_things.append(h.thing)
	for n: Node3D in _things:
		var at := n.global_position
		var was = _were.get(n)
		var held = n.get_meta("holder") if n.has_meta("holder") else null
		var hand: Vector3 = (held.who.hand_r if held.right else held.who.hand_l).global_position if held else Vector3.ZERO
		_were[n] = [at, hand]
		if was == null or dark or n == main.held:
			continue
		var by := at.distance_to(was[0])
		if by < 0.25 or n.name.begins_with("WoodWhole") or n.name.begins_with("WoodPiece") or n.name.begins_with("Match") or n.name in ["Sleeve", "Needle"]: # (one becomes two, and then they burn; a sleeve comes out of the row)
			continue
		if at.y > -5.0 and was[0].y > -5.0:
			if by > maxf(0.25, 14.0 * dt) and (notices.call(at, NEAR) or notices.call(was[0], NEAR)):
				_tell("jump", n.name, shot, "%.1f m in %.2f s, %.1f m from you%s" % [by, dt, cam.distance_to(at), ", held by %s ('%s', turned %d deg, hand moved %.2f m)" % [held.who.name, held.who.act, rad_to_deg(held.who._lag), hand.distance_to(was[1])] if held else ""])
		elif at.y > -5.0 and notices.call(at, 6.0) and not _pocketed(at):
			_tell("appears", n.name, shot, "%.1f m from you" % cam.distance_to(at))
		elif at.y < -5.0 and notices.call(was[0], 6.0) and not _pocketed(was[0]):
			_tell("vanishes", n.name, shot, "%.1f m from you" % cam.distance_to(was[0]))
	if dark:
		return
	_measure -= dt
	if _measure <= 0.0:
		_measure = 0.25
		_room_for_everybody(shot, notices)
	for t in main.live._touched:
		if is_instance_valid(t.obj) and not t.obj.has_meta("door") and cam.distance_to(t.obj.global_position) > 2.4:
			_tell("shown", t.obj.name, shot, "touched, but %.1f m from you" % cam.distance_to(t.obj.global_position))
	for s in ears._sources:
		# (a smell is put where its thing is at the very end of a frame, main.gd::_last: this looks at the last one)
		var was: Vector3 = _smelt.get(s, Vector3.INF)
		if s.smell and is_instance_valid(s.of):
			_smelt[s] = s.of.global_position
		if s.smell and s.haze.visible and (not is_instance_valid(s.of) or minf(s.of.global_position.distance_to(s.pos), was.distance_to(s.pos)) > (0.25 if is_instance_valid(s.of) and s.of.global_position.y < -5.0 else 0.05)): # (just eaten: the hand still moved after this last looked)
			_tell("smell", s.of.name if is_instance_valid(s.of) else "nothing", shot, "%.1f m away from what smells" % (s.of.global_position.distance_to(s.pos) if is_instance_valid(s.of) else 0.0))
	for p in get_tree().get_nodes_in_group("puffs"):
		if p._streams and not p._going and not p.has_meta("smoke") and (p.of == null or not is_instance_valid(p.of) or p.of.global_position.y < -5.0):
			_tell("smell", "a puff", shot, "nothing it comes from")


func _write_motion(scene: String) -> void:
	for p in main.people:
		if not p.visible or p.process_mode == Node.PROCESS_MODE_DISABLED or p.figure == null:
			continue
		var from: Transform3D = p.global_transform.affine_inverse() # (their own space: walking about does not count)
		var row := [snappedf(_t, 0.0001), p.name, p.act if p.act != "" else "-", 1 if p.life and p.life.speaking else 0, snappedf(p._walk, 0.01)]
		for right in [true, false]:
			var sh: Vector3 = from * (p.shoulder_r if right else p.shoulder_l).global_position
			var el: Vector3 = from * (p.elbow_r if right else p.elbow_l).global_position
			var ha: Vector3 = from * (p.hand_r if right else p.hand_l).global_position
			row.append_array([snappedf(ha.x, 0.0001), snappedf(ha.y, 0.0001), snappedf(ha.z, 0.0001),
				snappedf(rad_to_deg((el - sh).angle_to(ha - el)), 0.1)])
		row.append(scene)
		out.store_line("\t".join(row.map(func(v): return str(v))))


func _write_pose(shot: String) -> void:
	var who := []
	var near: Array[Vector3] = [main.player.camera.global_position]
	for p in main.people + ([main.mother] if main.mother else []):
		if not p.visible or p.figure == null or p.figure.joints.is_empty():
			continue
		p.figure._pose_rows()
		var rows := []
		for i in p.figure.joints.size() * 3:
			var v: Vector4 = p.figure._rows[i]
			rows.append_array([snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001), snappedf(v.w, 0.0001)])
		var holds := []
		for h in p.things:
			holds.append(_thing(h.thing))
		who.append({"name": p.name, "look": p.look, "at": _v(p.global_position), "yaw": snappedf(p.global_rotation.y, 0.001), "rows": rows, "holds": holds,
			"hands": [_v(p.hand_r.global_position), _v(p.hand_l.global_position)], "head": _v(p.head.global_position)})
		near.append(p.global_position + Vector3(0, 0.8, 0))
	var lines := []
	for b in get_tree().root.find_children("*", "StaticBody3D", true, false):
		if b.collision_layer & 1 == 0 or not b.is_visible_in_tree() or b.get_child_count() > 12:
			continue
		if near.slice(1).any(func(n): return n.distance_to(b.global_position) < 1.5):
			for e in Outline.edges(b):
				if e[3] == null or (e[2] as Vector3).dot(e[3]) < 0.7:
					lines.append(_v(b.global_transform * (e[0] as Vector3)) + _v(b.global_transform * (e[1] as Vector3)))
	var c: Transform3D = main.player.camera.global_transform
	poses.store_line(JSON.stringify({"shot": shot, "t": snappedf(_t, 0.01), "cam": _v(c.origin) + _v(-c.basis.z), "who": who, "lines": lines}))
	poses.flush()


func _thing(n: Node3D) -> Dictionary:
	var key := String(n.name)
	if not _known.has(key):
		_known[key] = true
		var buf: PackedFloat32Array = preload("res://scripts/held.gd")._looks_of(n)[2]
		var dots := []
		for i in range(0, buf.size(), 16):
			dots.append_array([snappedf(buf[i + 3], 0.0001), snappedf(buf[i + 7], 0.0001), snappedf(buf[i + 11], 0.0001), snappedf(buf[i], 0.01), snappedf(buf[i + 4], 0.01), snappedf(buf[i + 8], 0.01)])
		poses.store_line(JSON.stringify({"thing": key, "dots": dots}))
	var t := n.global_transform
	return {"key": key, "xf": _v(t.basis.x) + _v(t.basis.y) + _v(t.basis.z) + _v(t.origin)}


func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001)]


var _busy := [0.0, 0.0, 0]
func _physics_process(_delta: float) -> void:
	_busy[0] += Performance.get_monitor(Performance.TIME_PROCESS)
	_busy[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	_busy[2] += 1


func _exit_tree() -> void:
	print("MOTION: a frame takes %.1f ms, a physics step %.1f ms, memory %d MB" % [_busy[0] / _busy[2] * 1000.0, _busy[1] / _busy[2] * 1000.0, OS.get_static_memory_usage() / 1048576])
