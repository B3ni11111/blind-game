extends SceneTree
## Every small thing in the house is dropped, thrown at a wall, thrown down the stairs and kicked, with nobody
## watching, and what comes of it is measured (docs/temporary/realism.md, 4). Run:
##   godot --headless --fixed-fps 60 --path . --script res://tools/check_things.gd [-- --part=0/4 --seed=2]
## and what happens where things, people and doors meet:
##   ... check_things.gd -- --acts
## An ERROR where one ends in the air, in the floor (or anything else), out of the room, or never lies still.

const Loose := preload("res://scripts/loose.gd")
const F := 2.7
## [what, from where, how fast (m/s), where it has to stay (a box: from, to)]
var THROWS := [
	["dropped", Vector3(2.6, 1.0, 1.2), Vector3(0.1, 0, 0.3), AABB(Vector3(-4, -0.05, -3), Vector3(8, 2.6, 6))],
	["on the table", Vector3(1.5, 1.0, -1.0), Vector3(0.0, 0, -0.5), AABB(Vector3(-4, -0.05, -3), Vector3(8, 2.6, 6))],
	["at the wall", Vector3(2.0, 1.3, 1.6), Vector3(-7.2, 1.6, -0.6), AABB(Vector3(-4, -0.05, -3), Vector3(8, 2.6, 6))],
	["on the couch", Vector3(-2.2, 1.2, 0.6), Vector3(-2.2, 0.8, 0.0), AABB(Vector3(-4, -0.05, -3), Vector3(8, 2.6, 6))],
]
const THINGS := ["Mug", "WaterGlass", "Bottle", "Hammer", "Iron", "Remote", "Soap", "Ball", "Coin", "Knife", "Keys", "WoodPiece0", "Axe", "Orange"]
var main: Node3D
var bad := 0
var extra := ""                  # (other throws)


func _initialize() -> void:
	var acts := "--acts" in OS.get_cmdline_user_args()
	if acts:
		load("res://scripts/main.gd").level = "level1"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	if acts:
		_acts()
	else:
		_go()


func _go() -> void:
	for i in 12:
		await physics_frame
	var law = main.law
	print("%-12s %-14s %6s %6s %6s %7s %7s  %s" % ["thing", "", "secs", "went", "top", "gap cm", "in cm", "heard"])
	var list := []
	for n in THINGS:
		var thing: Node3D = main.house.find_child(n, true, false)
		if thing == null:
			print("ERROR no such thing: ", n)
			bad += 1
			continue
		for t in THROWS:
			list.append([thing, t])
	var part := [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = Array(a.substr(7).split("/")).map(func(s): return int(s))
		elif a.begins_with("--seed="):
			extra = a
	for j in list.size():
		if j % int(part[1]) != int(part[0]):
			continue
		var job: Array = list[j]
		var thing: Node3D = job[0]
		var t: Array = job[1]
		thing.global_transform = Transform3D(Basis.from_euler(Vector3(0, randf() * TAU, 0)), t[1])
		await physics_frame
		await physics_frame
		seed(hash(String(thing.name) + String(t[0]) + extra))
		var before: int = law._id
		law.let_go(thing, t[2], main.stuff_of(thing), false)
		var secs := 0.0
		var top := 0.0
		while law.loose.has(thing) and secs < 20.0:
			await physics_frame
			secs += 1.0 / Engine.physics_ticks_per_second
			top = maxf(top, thing.global_position.y)
		if thing in law.broken:
			print("%-12s %-14s %6.1f   broke" % [thing.name, t[0], secs])
			law.mend()
			continue
		await physics_frame
		await physics_frame
		var at := thing.global_position
		var d := _lies(thing)
		var wrong := ""
		if secs >= 14.0: wrong += " NEVER STILL"
		if d[0] > 1.0: wrong += " IN THE AIR"
		if d[1] > 1.0: wrong += " IN SOMETHING (%s)" % d[2]
		if not (t[3] as AABB).has_point(at + Vector3(0, 0.03, 0)): wrong += " OUT OF THE ROOM %s" % at
		if wrong != "":
			bad += 1
		print("%-12s %-14s %6.1f %6.2f %6.2f %7.2f %7.2f  %3d%s" % [thing.name, t[0], secs, Vector2(at.x - t[1].x, at.z - t[1].z).length(), top, d[0], d[1], law._id - before, ("   ERROR" + wrong) if wrong != "" else ""])
	print("check_things: %d wrong" % bad)
	quit(1 if bad else 0)


## [how far it is above what is under it, how deep it is in something (cm), in what]
func _lies(thing: Node3D) -> Array:
	var space := main.get_world_3d().direct_space_state
	var gap := 100.0
	var deep := 0.0
	var where := ""
	for one in Loose.shapes_of(thing)[0]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = one[0]
		q.transform = thing.global_transform * (one[1] as Transform3D)
		q.exclude = [thing.get_rid(), main.player.get_rid()]
		q.collision_mask = 1
		q.margin = 0.0
		var pts := space.collide_shape(q, 8)
		for i in range(0, pts.size(), 2):
			var by := pts[i].distance_to(pts[i + 1]) * 100.0
			if by > deep:
				deep = by
				var h := space.intersect_shape(q, 1)
				where = h[0].collider.name if h else "?"
		q.motion = Vector3(0, -0.5, 0)
		var far := space.cast_motion(q)
		gap = minf(gap, far[0] * 50.0 if pts.is_empty() else 0.0)
	return [gap, deep, where]


# --- Where things, people and doors meet ----------------------------------------

func _acts() -> void:
	for i in 12:
		await physics_frame
	var law = main.law
	var p = main.player
	var house = main.house
	var father = main.npc
	main.stalker.enabled = false
	for who in main.people:
		who.nav_path = PackedVector3Array()
		who.waypoints.clear()
		who.global_position = Vector3(30, 0, 30)
	var chair: Node3D = house.find_child("SeatMara", true, false)
	var mug: Node3D = house.find_child("Mug", true, false)

	# you walk into a chair that has room behind it, and into one that has not
	await _stand(Vector3(-0.5, 0.05, 1.4), Vector3(3, 0, 1.4))
	chair.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.3, 0, 1.4))
	await _frames(3)
	var from := chair.global_position
	var before: int = law._id
	p.autopilot = Vector3(0, 0, -1)
	var least := 9.0
	for i in 100:
		await physics_frame
		least = minf(least, _apart(p.global_position, chair))
	p.autopilot = Vector3.ZERO
	await _frames(60)
	_told("you push a chair", chair.global_position.x - from.x > 0.7 and least > 0.25, "it went %.2f m, you were %.2f m from it (0.28), heard %d" % [chair.global_position.distance_to(from), least, law._id - before])
	chair.transform = chair.get_meta("home")
	await _stand(Vector3(1.05, 0.05, 0.4), Vector3(1.05, 0, -3))
	p.autopilot = Vector3(0, 0, -1)
	least = 9.0
	for i in 130:
		await physics_frame
		least = minf(least, _apart(p.global_position, chair))
	p.autopilot = Vector3.ZERO
	_told("...against the table", least > 0.25 and chair.global_position.z > -1.25, "chair z %.2f, you %.2f m from it" % [chair.global_position.z, least])
	chair.transform = chair.get_meta("home")

	# what lies there gets a kick
	await _stand(Vector3(-0.5, 0.05, 1.4), Vector3(3, 0, 1.4))
	mug.global_transform = Transform3D(Basis(), Vector3(0.3, 0.0, 1.4))
	await _frames(3)
	p.autopilot = Vector3(0, 0, -1)
	await _frames(70)
	p.autopilot = Vector3.ZERO
	var went: float = mug.global_position.x - 0.3
	await _rest(mug)
	_told("you kick a mug", went > 0.2 and p.global_position.x > 0.35 and p.global_position.y < 0.09, "it went %.2f m, you %.2f m, your feet at %.3f" % [mug.global_position.x - 0.3, p.global_position.x + 0.5, p.global_position.y])

	# he walks into one
	chair.global_transform = Transform3D(Basis(), Vector3(0.6, 0, 1.4))
	await _stand(Vector3(-3.0, 0.05, -2.3), Vector3(0, 0, 0))
	father.global_position = Vector3(-0.8, 0, 1.4)
	father.visible = true
	await _frames(3)
	father.follow(PackedVector3Array([Vector3(2.4, 0, 1.4)]))
	least = 9.0
	from = chair.global_position
	before = law._id
	for i in 260:
		await physics_frame
		least = minf(least, _apart(father.global_position, chair))
	_told("he walks into a chair", chair.global_position.distance_to(from) > 0.3 and least > 0.16 and father.global_position.x > 2.2, "it went %.2f m, he was %.2f m from it, heard %d" % [chair.global_position.distance_to(from), least, law._id - before])
	chair.transform = chair.get_meta("home")

	# you throw a mug at him
	father.nav_path = PackedVector3Array()
	father.global_position = Vector3(1.6, 0, 1.4)
	father.look_at(Vector3(-2, 0, 1.4))
	await _frames(20)
	var hit := []
	law.hit_somebody.connect(func(_a, _b, at, hard, _c): hit.append([at, hard]))
	mug.global_transform = Transform3D(Basis(), Vector3(-0.8, 1.2, 1.4))
	await _frames(2)
	law.let_go(mug, Vector3(7, 0.8, 0), "mug", true)
	await _rest(mug)
	var d := _lies(mug)
	_told("you throw a mug at him", not hit.is_empty() and mug.global_position.x < 1.7 and d[0] < 1.0 and d[1] < 1.0, "hit %s, it lies at %s" % [hit.slice(0, 1), mug.global_position])
	father.global_position = Vector3(30, 0, 30)

	# a hammer meets a bottle
	var bottle: Node3D = house.find_child("Bottle", true, false)
	var hammer: Node3D = house.find_child("Hammer", true, false)
	mug.global_position = Vector3(3.2, 0, 2.0)
	bottle.global_transform = Transform3D(Basis(), Vector3(-1.75, 0.451, 0.3))
	hammer.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.6, 0.78, 0.3)) # (high enough not to meet the table first)
	await _frames(3)
	law.let_go(hammer, Vector3(-5, 0.6, 0), "metal", true)
	await _rest(hammer)
	await _rest(bottle)
	d = _lies(bottle)
	_told("a hammer hits a bottle", bottle.global_position.distance_to(Vector3(-1.75, 0.451, 0.3)) > 0.1 and d[0] < 1.0 and d[1] < 1.0, "it is at %s" % bottle.global_position)

	# down the stairs
	mug.global_transform = Transform3D(Basis(), Vector3(16.7, 3.3, 0.7))
	await _frames(3)
	before = law._id
	law.let_go(mug, Vector3(0, 0, 1.8), "mug", true)
	var secs := await _rest(mug)
	d = _lies(mug)
	_told("a mug down the stairs", mug.global_position.y < 2.3 and d[0] < 1.0 and d[1] < 1.0, "%.1f s, heard %d times, it lies at %s" % [secs, law._id - before, mug.global_position])

	# a door, and you in it
	var door: Node3D = house._doors["BathroomDoor"]
	if not door.get_meta("open"):
		house.toggle_door(door)
	await _stand(Vector3(3.0, 0.05, 0.0), Vector3(5, 0, 0))
	await _frames(80)
	p.global_position = Vector3(5.5, 0.05, -0.72)
	p.seated = true
	house.toggle_door(door)
	least = 9.0
	for i in 120:
		await physics_frame
		least = minf(least, _from_door(p.global_position, door))
	_told("a door closes on you", least > 0.27, "it stops %.2f m from you (0.28)" % least)
	p.seated = false
	p.autopilot = Vector3(0, 0, -1)
	p.look_at(Vector3(5.5, 0.05, 3))
	await _frames(90)
	p.autopilot = Vector3.ZERO
	await _frames(60)
	_told("...and you go on", absf((door.get_parent() as Node3D).rotation_degrees.y) < 0.5, "it is %.1f degrees open" % (door.get_parent() as Node3D).rotation_degrees.y)

	# a chair behind a door
	var guest: Node3D = house._doors["GuestDoor"]
	var stands: Node3D = house.door_chair
	for turned in [0.0, 0.7]:
		stands.global_transform = Transform3D(Basis(Vector3.UP, turned), Vector3(6.66, 2.712, -1.18))
		await _frames(3)
		from = stands.global_position
		before = law._id
		house.toggle_door(guest)
		var deep := 0.0
		for i in 150:
			await physics_frame
			if i % 3 == 0:
				deep = maxf(deep, _in(guest, stands))
		_told("a door meets a chair", stands.global_position.distance_to(from) > 0.15 and deep < 2.5, "the chair went %.2f m, the door is %.0f degrees open, %.1f cm in it at the most, heard %d" % [stands.global_position.distance_to(from), (guest.get_parent() as Node3D).rotation_degrees.y, deep, law._id - before])
		house.toggle_door(guest)
		await _frames(100)
	print("check_things: %d wrong" % bad)
	quit(1 if bad else 0)


func _told(what: String, good: bool, how: String) -> void:
	if not good:
		bad += 1
	print("%-24s %s   %s" % [what, "good " if good else "ERROR", how])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _stand(at: Vector3, to: Vector3) -> void:
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
	main.player.look_at(Vector3(to.x, at.y, to.z), Vector3.UP)
	await _frames(3)


func _rest(thing: Node3D) -> float:
	var secs := 0.0
	while main.law.loose.has(thing) and secs < 16.0:
		await physics_frame
		secs += 1.0 / Engine.physics_ticks_per_second
	await _frames(2)
	return secs


## From the middle of somebody to the edge of the seat (m), seen from above.
func _apart(who: Vector3, chair: Node3D) -> float:
	var here := chair.global_transform.affine_inverse() * who
	return Vector2(here.x - clampf(here.x, -0.225, 0.225), here.z - clampf(here.z, -0.225, 0.225)).length()


func _from_door(who: Vector3, door: Node3D) -> float:
	var here := door.global_transform.affine_inverse() * who
	var half: float = door.get_meta("size").x * 0.5
	return Vector2(here.x - clampf(here.x, -half, half), here.z - clampf(here.z, -0.025, 0.025)).length()


func _in(door: Node3D, chair: Node3D) -> float:
	var space := main.get_world_3d().direct_space_state
	var deep := 0.0
	for one in Loose.shapes_of(chair)[0]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = one[0]
		q.transform = chair.global_transform * (one[1] as Transform3D)
		q.collision_mask = 1
		var not_these := [chair.get_rid(), main.player.get_rid()]
		for hit in space.intersect_shape(q, 12):
			if hit.collider != door:
				not_these.append(hit.rid)
		q.exclude = not_these
		var pts := space.collide_shape(q, 4)
		for i in range(0, pts.size(), 2):
			deep = maxf(deep, pts[i].distance_to(pts[i + 1]) * 100.0)
	return deep
