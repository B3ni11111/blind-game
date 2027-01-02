extends SceneTree
## Do people move like people? Measures what was asked for in docs/temporary/realism.md (round two): how uneven
## their steps are, how a hand gets somewhere, how they look, how he falls, and how still your head is. Run:
##   godot --headless --fixed-fps 240 --path . --script res://tools/check_rhythm.gd [-- --part=steps]
## (parts: steps, hands, looks, fall, head. They do not need each other: run them side by side.)
## An ERROR where a number is not what it should be.

const Rhythm := preload("res://scripts/rhythm.gd")
const Settings := preload("res://scripts/settings.gd")
const FAR := Vector3(300, 0, 0)  # (nothing is there)
const DT := 1.0 / 240.0
var main: Node3D
var bad := 0


func _initialize() -> void:
	load("res://scripts/main.gd").level = "level1"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_go()


func _say(ok: bool, text: String) -> void:
	print("  ok   " if ok else "ERROR  ", text)
	bad += 0 if ok else 1


func _stand(p: Node3D, at: Vector3) -> void:
	p.nav_path = PackedVector3Array()
	p.waypoints.clear()
	p.watch = null
	p.hold_at = {}
	p.act = ""
	p.pace = 1.0
	p.rotation = Vector3.ZERO
	p.global_position = at
	p.visible = true
	p.process_mode = Node.PROCESS_MODE_INHERIT
	p.settle()
	if p.life:
		p.life.hold = true


func _go() -> void:
	for i in 12:
		await process_frame
	if main.story: # (nobody tells them what to do)
		main.story.process_mode = Node.PROCESS_MODE_DISABLED
	main.stalker.enabled = false
	var three := [main.npc, main._person("Danny", {"who": "friend", "look": "danny", "speed": 1.2, "step_interval": 0.4, "waypoints": []}),
		main._person("Ruth", {"who": "sister", "look": "ruth", "speed": 1.15, "step_interval": 0.5, "waypoints": []})] # (as in the story: main.gd)
	for i in 3:
		_stand(three[i], FAR + Vector3(i * 8.0, 0, 0))
	var parts := {"steps": _steps.bind(three), "hands": _reaches.bind(three[1]), "looks": _looks.bind(three[2]), "fall": _falls.bind(three[0]), "head": _your_head}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			parts = {a.substr(7): parts[a.substr(7)]}
	for what in parts:
		await parts[what].call()
	print("all is well" if bad == 0 else "%d things are not as they should be" % bad)
	quit(0 if bad == 0 else 1)


func _steps(people: Array) -> void:
	var when := {}
	var slid := {}
	var t := [0.0]
	var on := func(_at: Vector3, right: bool, p: Node3D): when[p].append([t[0], right])
	for p in people:
		when[p] = []
		slid[p] = 0.0
		p.stepped.connect(on.bind(p))
		p.follow(PackedVector3Array([p.global_position + Vector3(0, 0, -200)]))
	var was := {}
	while t[0] < 50.0:
		await process_frame
		t[0] += DT
		for p in people:
			for g in [p.legs.r, p.legs.l]:
				if g.k >= 1.0 and was.has(g):
					slid[p] = maxf(slid[p], was[g].distance_to(g.at))
				if g.k >= 1.0:
					was[g] = g.at
				else:
					was.erase(g)
	for p in people:
		p.nav_path = PackedVector3Array()
		p.stepped.disconnect(on)
		var secs := {true: [], false: []}
		var all := []
		for i in range(4, when[p].size()):
			var s: float = when[p][i][0] - when[p][i - 1][0]
			secs[when[p][i][1]].append(s)
			all.append([s, when[p][i][1]])
		var mid := {}
		for r in secs:
			mid[r] = secs[r].reduce(func(a, b): return a + b, 0.0) / maxf(secs[r].size(), 1)
		var off := all.map(func(a): return a[0] / mid[a[1]] - 1.0) # (a limp is no unevenness)
		var sq := 0.0
		var next := 0.0
		var later := 0.0
		for i in off.size():
			sq += off[i] * off[i]
			next += off[i] * off[i - 1] if i > 0 else 0.0
			later += off[i] * off[i - 5] if i > 4 else 0.0
		var cv := 100.0 * sqrt(sq / off.size())
		var kid: bool = p.look == "danny"
		_say(cv >= (5.0 if kid else 3.0) and cv <= (8.0 if kid else (6.5 if p.peg_leg else 5.0)), "%s: %d steps, the time of a step varies by %.1f %%" % [p.name, off.size(), cv])
		_say(next / sq > 0.25 and next > later, "%s: a step is like the one before (%.2f), less like the fifth before (%.2f)" % [p.name, next / sq, later / sq])
		_say(slid[p] < 0.002, "%s: a foot on the ground slides %.2f cm at most" % [p.name, slid[p] * 100.0])


func _reaches(p: Node3D) -> void:
	_stand(p, FAR + Vector3(0, 0, 90))
	for i in 120:
		await process_frame
	var times := []
	var tops := []
	for n in 12:
		var there := p.to_global(Vector3(0.3, 1.05, -0.3) if n % 2 == 0 else Vector3(0.12, 0.72, -0.28))
		p.hold_at = {true: [there, {"new": true}]}
		var path := []
		var arm = p.arms.r
		var secs := 0.0
		await process_frame
		while secs < 3.0:
			path.append(arm.p)
			secs += DT
			if arm.left <= 0.0:
				break
			await process_frame
		if n == 0: # (from hanging: the body comes along)
			continue
		var all := (path[-1] as Vector3).distance_to(path[0])
		var top := 0.0
		var at := 0.0
		for i in range(1, path.size()):
			var v: float = path[i].distance_to(path[i - 1])
			if v > top:
				top = v
				at = (path[i] as Vector3).distance_to(path[0]) / all
		times.append(secs)
		tops.append(at)
		for i in 30:
			await process_frame
	var same := 0
	for i in range(2, times.size()):
		same += 1 if absf(times[i] - times[i - 2]) < DT * 1.5 else 0
	_say(tops.max() <= 0.47, "a hand is fastest after %.0f to %.0f %% of its way" % [tops.min() * 100.0, tops.max() * 100.0])
	_say(same <= 2, "the same reach takes %.2f to %.2f s (%d pairs the same)" % [times.min(), times.max(), same])
	p.hold_at = {}


func _looks(p: Node3D) -> void:
	_stand(p, FAR + Vector3(0, 0, 60))
	var it := Node3D.new()
	root.add_child(it)
	p.watch = it
	var was := Vector3.ZERO
	var still := 0.0
	var least := 99.0
	var moves := 0
	var moving := true
	var t := 0.0
	while t < 30.0:
		it.global_position = p.global_position + Vector3(1.9 * sin(t * 0.45), 1.3, -2.0) # somebody goes to and fro
		await process_frame
		t += DT
		var way: Vector3 = -p.head.global_basis.z.normalized()
		var v := was.angle_to(way) / DT
		was = way

		if t < 2.0:
			continue
		if v > 0.35:
			if not moving and still > 0.05:
				moves += 1
				least = minf(least, still)

			moving = true
			still = 0.0
		else:
			moving = false
			still += DT
	p.watch = null
	_say(moves > 8 and least >= 0.2, "after somebody who walks: %d looks, and at least %.2f s of rest between two" % [moves, least])


func _falls(him: Node3D) -> void:
	_stand(him, FAR + Vector3(0, 0, 120))
	for i in 60:
		await process_frame
	var knocks := []
	var t := [0.0]
	him.hits_floor.connect(func(hard): knocks.append([t[0], hard]))
	var tipped := []
	him.fall()
	while t[0] < 4.0:
		await process_frame
		t[0] += DT
		tipped.append(him.rotation.x)
	if knocks.is_empty():
		_say(false, "he never hits the floor")
		return
	var hit: float = knocks[0][0]
	var i := int(hit / DT)
	var before: float = tipped[maxi(i - int(0.4 / DT), 0)] / (PI * 0.5)
	var v: float = (tipped[i - 2] - tipped[i - 10]) / (8.0 * DT)
	var should := sqrt(3.0 * 9.8 / (1.8 * him.scale.y)) # (a pole that tips over: its height says how fast)
	_say(hit > 0.9 and hit < 1.45 and before < 0.45, "he falls for %.2f s, and %.0f %% of it in the last 0.4" % [hit, 100.0 * (1.0 - before)])
	_say(absf(v / should - 1.0) < 0.1, "he lands at %.2f rad/s; his height says %.2f" % [v, should])
	_say(knocks.size() == 3 and him._tips.is_empty() and absf(him.rotation.x - PI * 0.5) < 0.001, "%d knocks, and then he lies still" % knocks.size())


func _your_head() -> void:
	var pl: Node3D = main.player
	for much in [1.0, 0.0]:
		Settings.now.shake = much
		main.place_player(FAR + Vector3(0, 0, 40), FAR, true)
		for i in 240:
			await process_frame
		var most := 0.0
		for i in 240 * 20:
			await process_frame
			most = maxf(most, rad_to_deg((pl.neck.basis as Basis).get_rotation_quaternion().get_angle()))
		_say(most < (0.6 if much > 0.0 else 0.001) and (much == 0.0 or most > 0.1), "camera movement %.0f: your head drifts %.2f degrees at most" % [much, most])
	Settings.now.shake = 1.0
	for far in [25.0, 60.0, 90.0, 150.0]:
		var top := 0.0
		var fast := 0.0
		var at := 0.0
		for i in 1000:
			var a := Rhythm.head_turn(i / 1000.0, deg_to_rad(far))
			var b := Rhythm.head_turn((i + 1) / 1000.0, deg_to_rad(far))
			top = maxf(top, b)
			if b - a > fast:
				fast = b - a
				at = i / 1000.0
		var over: float = (top - 1.0) * far
		_say(at < 0.45 and (over < 0.1 if far < 30.0 else (over > 0.8 and over < 4.1)) and absf(Rhythm.head_turn(1.0, deg_to_rad(far)) - 1.0) < 0.001, "a turn of %.0f degrees: fastest after %.0f %% of the time, %.1f degrees too far" % [far, at * 100.0, over])
