extends Node
## (Tests, `--pierce=<file>`.) What passes through what: the hulls round everybody's bones against their
## own body, against everybody else, and against the house; and what they hold against all of it. Works with
## --headless. Writes the worst of it into the file, over and over, so that a run may be cut short:
##   seconds it lasted, how deep it was at most (cm), who and what, and after which picture that was.
## With --poses=<file> as well it writes down how they stood then ("! who > what cm": tools/poses.mjs draws it).
## tools/pierce.mjs puts the files of several runs together.

const EVERY := 3                 # physics frames
const NEAR := 9.0                # (further off nobody can see it)
const OWN := 0.015               # so deep is nothing yet: flesh gives, and the hulls are a little too big
const REST := 0.02
const SEAT := 0.045              # ...what sits, sinks in
const LIMBS := ["shL", "elL", "haL", "shR", "elR", "haR", "hipL", "knL", "anL", "hipR", "knR", "anR"]
const TRUNK := ["hips", "spine", "chest", "neck", "head", "jaw"]
## What grows out of what is always in it.
const JOINED := {
	"shL": ["chest", "spine", "neck", "elL"], "elL": ["shL", "haL"], "haL": ["elL"],
	"shR": ["chest", "spine", "neck", "elR"], "elR": ["shR", "haR"], "haR": ["elR"],
	"hipL": ["hips", "spine", "knL", "hipR"], "knL": ["hipL", "anL"], "anL": ["knL"],
	"hipR": ["hips", "spine", "knR", "hipL"], "knR": ["hipR", "anR"], "anR": ["knR"],
}

var main: Node
var file := ""
var _n := 0
var _t := 0.0
var _write := 0.0
var _of := {}                    # a hull's RID -> [whose, which bone]
var _them := {}                  # somebody -> [{bone, node, shape, rid}]
var _all := {}                   # what -> [seconds, deepest, after which picture, when]
var _drawn := {}                 # what -> how deep it was when its pose was written down


func _bones(p: Node3D) -> Array:
	if _them.has(p):
		return _them[p]
	var out := []
	var called := "you" if "yours" in p else String(p.get("look"))
	for i in p.figure.joints.size():
		var j: Node3D = p.figure.joints[i]
		for c in j.get_children():
			if c is StaticBody3D and c.get_meta("echo_material", 0) == 4:
				var b := {"bone": String(p.figure.body.bones[i]), "node": c, "shape": (c.get_child(0) as CollisionShape3D).shape, "rid": c.get_rid()}
				out.append(b)
				_of[b.rid] = [called if called != "danny" or p == main.get("danny") else "danny:" + String(p.name), b.bone, p]
	if out.is_empty(): # (you: nothing of you is in anybody's way, but your hands should not be in anything either)
		for i in p.figure.joints.size():
			var n := String(p.figure.body.bones[i])
			if n in LIMBS and n[0] in ["s", "e", "h"] and not n.begins_with("hip") and p.figure.body.hulls[i].size() > 5:
				var shape := ConvexPolygonShape3D.new()
				shape.points = p.figure.body.hulls[i]
				out.append({"bone": n, "node": p.figure.joints[i], "shape": shape, "rid": RID()})
	_them[p] = out
	return out


func _physics_process(delta: float) -> void:
	_t += delta
	_n += 1
	_write -= delta / Engine.time_scale
	if _write <= 0.0:
		_write = 4.0
		_save()
	if _n % EVERY != 0 or (main.cinema and main.cinema._black.color.a > 0.9):
		return
	var dt := delta * EVERY
	var them: Array = get_tree().get_nodes_in_group("people")
	if main.you and not them.has(main.you):
		them.append(main.you)
	them = them.filter(func(p): return p.is_visible_in_tree() and p.figure and p.global_position.y > -10.0 and p.global_position.distance_to(main.player.global_position) < NEAR)
	for p in them:
		_bones(p)
	for p in them:
		_look_at(p, dt)


func _look_at(p: Node3D, dt: float) -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var rids := {}
	for b in _bones(p):
		rids[b.bone] = b.rid
	var me: String = "you" if "yours" in p else _of[rids.values()[0]][0]
	if me == "you":
		rids.clear()
	for b in _bones(p):
		var limb: bool = b.bone in LIMBS
		q.shape = b.shape
		q.transform = b.node.global_transform
		q.collision_mask = 3
		var mine: Array[RID] = [b.rid]
		if limb or me == "you" or p == main.me: # (through you nobody walks, but a hand may be on you)
			mine.append(main.player.get_rid())
		if limb and b.bone[0] in ["e", "h"]: # (what the hand is round)
			for j: Node3D in p.clear._grips(p.arms.r if b.bone.ends_with("R") else p.arms.l):
				for c in j.get_children():
					if c is CollisionObject3D:
						mine.append(c.get_rid())
		for other in rids:
			if not limb or other in JOINED[b.bone] or (other in LIMBS and LIMBS.find(other) < LIMBS.find(b.bone)): # (each pair once)
				mine.append(rids[other])
		_count(space, q, mine, me, b.bone, p, dt)
	for h in p.things:
		if not is_instance_valid(h.thing) or not h.thing is CollisionObject3D:
			continue
		var mine: Array[RID] = [h.thing.get_rid(), main.player.get_rid()]
		for c in h.thing.find_children("*", "CollisionObject3D", true, false):
			mine.append(c.get_rid())
		for s in ["L", "R"]:
			if h.how.kind == "lead" or s == ("R" if h.right else "L"):
				for n in ["sh", "el", "ha"]:
					if rids.has(n + s):
						mine.append(rids[n + s])
		if h.how.kind == "back":
			for n in TRUNK + ["shL", "shR"]:
				if rids.has(n):
					mine.append(rids[n])
		for c in h.thing.find_children("*", "CollisionShape3D", true, false):
			if c.shape:
				q.shape = c.shape
				q.transform = c.global_transform
				q.collision_mask = 3
				_count(space, q, mine, me, "[" + String(h.thing.name) + "]", p, dt)


func _count(space: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, mine: Array[RID], me: String, bone: String, p: Node3D, dt: float) -> void:
	q.exclude = mine
	var hits := space.intersect_shape(q, 16)
	for h in hits:
		var them: Array = _of.get(h.rid, [])
		var enough := REST
		var what := ""
		if not them.is_empty():
			if them[2] == p:
				enough = OWN
				what = "own " + String(them[1])
			else:
				what = "%s's %s" % [them[0], them[1]]
		else:
			if h.collider == null or not h.collider is Node:
				continue
			if _is_after(p, h.collider):
				continue
			what = String(h.collider.name).rstrip("0123456789")
			if what.contains("Wardrobe") or h.collider.has_meta("hide"): # (that is where one hides)
				continue
			if what.begins_with("Floor") or what.begins_with("Ground") or what.contains("Rug") or what.contains("Carpet"):
				enough = 0.045
			elif bone in ["hips", "hipL", "hipR", "spine", "chest"]:
				enough = SEAT
		var others: Array[RID] = mine.duplicate()
		for o in hits:
			if o.rid != h.rid:
				others.append(o.rid)
		q.exclude = others
		var deep := 0.0
		var pts := space.collide_shape(q, 8)
		for i in range(0, pts.size() - 1, 2):
			deep = maxf(deep, pts[i].distance_to(pts[i + 1]))
		if them.is_empty():
			deep = minf(deep, _out_of_a_box(q, h.collider))
		if deep < enough:
			continue
		var key := "%s %s > %s" % [me, bone, what]
		var now: Array = _all.get(key, [0.0, 0.0, "", 0.0])
		now[0] += dt
		if deep > now[1]:
			if deep > 0.08 and deep > _drawn.get(key, 0.05) + 0.03 and main._watcher and main._watcher.poses: # (with --poses=: what it looks like)
				_drawn[key] = deep
				main._watcher._write_pose("! %s %.0f" % [key, deep * 100.0])
			now[1] = deep
			var at := p.global_position
			var you: Vector3 = main.player.global_position
			now[2] = "%d after %s, '%s' at %.2f %.2f, you %.2f %.2f" % [main.chapter, main.story.last_shot if main.story else "", p.act, at.x, at.z, you.x, you.z]
			now[3] = _t
		_all[key] = now


## Out of a box the shortest way counts: a table top is thin (the engine may say: out at its end).
func _out_of_a_box(q: PhysicsShapeQueryParameters3D, thing: Node) -> float:
	var least := 100.0
	for c in thing.get_children():
		if c is CollisionShape3D:
			if not c.shape is BoxShape3D or least < 100.0:
				return 100.0 # (it is not one box)
			var half: Vector3 = c.shape.size * 0.5
			var me: AABB = (c.global_transform.affine_inverse() * q.transform) * q.shape.get_debug_mesh().get_aabb()
			for k in 3:
				least = minf(least, minf(me.end[k] + half[k], half[k] - me.position[k]))
	return least


## The thing a hand is on its way to, or lies on, is meant to be in that hand.
func _is_after(p: Node3D, thing: Node) -> bool:
	for m in [p.arms.r, p.arms.l]:
		if m.place is Array and m.place[0] is Node:
			var n: Node = m.place[0]
			if n == thing or n.is_ancestor_of(thing) or thing.is_ancestor_of(n):
				return true
	return false


func _save() -> void:
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("t %.1f" % _t)
	for k in _all:
		var a: Array = _all[k]
		f.store_line("%.2f\t%.1f\t%s\t%s (t=%.0f)" % [a[0], a[1] * 100.0, k, a[2], a[3]])
