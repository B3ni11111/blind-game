extends Node

## The story, chapter by chapter (see rules.md; what each scene is for: docs/story.md). main.gd builds
## the world and calls `event()` when the player does something; these scripts move the people, the
## sound and the picture. One file per part, each extending the one before it, so that they all share
## what is here: stage (this: staging, waiting, the test bot) < lesson < school < guest < supper < wood <
## hearth < records < night < knife < rain < story.gd (the order of the chapters, and what runs every frame).
##
##  0 The First Click      black, the narrator, your first click
##  1 School               the last lesson, blue steps, his bag in the dark storeroom, the knocks
##  2 The Guest            the garden in the rain, his father, the stairs that talk
##  3 Hide and Seek        the wardrobe
##  4 Supper               his glass, your click, the plate, the wall
##  5 The Wood             the axe, the logs, his back
##  6 The Fire             the coin, the school bag, the first No
##  7 Her Records          their mother's song, the needle, the telephone
##  8 The House at Night   the chair, the plan, the hollow board, his keys, his own click
##  9 The Axe              the front door, his hands, Ruth, his axe in the block
## 10 The Rain             the garden again, and him in it. Years later
##
## Every chapter sets up everything it needs, so any of them can be started from (being
## caught starts the chapter again). `bot` plays it by itself for tests (--story=<folder>;
## --from=<scene> begins in the middle of a chapter).

const KNIFE_HOME := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(13.45, 0.92, 0.05)) # (house.gd: on the kitchen counter)
const Blood := preload("res://scripts/blood.gd")
const Letters := preload("res://scripts/letters.gd")
const Rhythm := preload("res://scripts/rhythm.gd")
const Settings := preload("res://scripts/settings.gd")


const F := 2.7


## (The third: what he does there, while he still hums. night.gd `_at_his_place`.)
const NIGHT_ROUND := [
	[Vector3(12.8, 0.0, 0.05), 8.0, "knife"], # the kitchen
	[Vector3(7.0, 0.0, 0.0), 6.0],       # the hallway
	[Vector3(1.0, 0.0, 0.4), 5.0],       # the living room
	[Vector3(-7.55, 0.0, 1.0), 10.0, "shoes"], # the dining room, by the tall clock
	[Vector3(-1.7, 0.0, 2.3), 4.5, "door"], # the front door
	[Vector3(7.0, 0.0, 0.0), 3.0],
	[Vector3(12.0, 0.0, 3.8), 6.0],      # the back hall
	[Vector3(15.5, 0.0, 3.6), 5.0],      # the foot of the stairs: he listens up
]


const KEYS_AT := Vector3(13.84, 0.865, -4.16)  # on the washing machine, which makes them jingle
const TABLE := Vector3(1.5, 0.78, -1.4)
const BREATH_DB := -9.0
var main: Node
var cinema: Node
var voice: Node
var father: Node3D
var danny: Node3D
var ruth: Node3D
var hum: AudioStreamPlayer3D
var breath: AudioStreamPlayer3D
var dread: AudioStreamPlayer
var tension: AudioStreamPlayer
var once: AudioStreamPlayer
var letters: Letters
var bot := false
var only := false          # tests: this chapter, then stop
var shots := ""
var last_shot := ""           # (tests: the last picture that was taken, or would have been)
var may_use := false
var from := ""                # (tests: begin in the middle of a chapter, at this scene)
var may_leave_hide := true
var _seen := {}            # event -> how many times it has happened
var _night := ""           # chapter 3: "hum", "dark" (he is waiting), "hunt"
var _ambush_t := 0.0
var _line_wait := 0.0
var _jingle_t := 0.0
var _drip_danny := {}
var _fight_left := -1.0
var _stopped_once := false
var _tension := 0.0
var _fight: AudioStreamPlayer3D
var _fight_light


## Whoever talks turns their face to whoever they talk to: you, unless it is one of these.
func _someone_speaks(who: String, id: String, on: bool) -> void:
	main.song.under = on and main.Voice.stream_for(id) != null # (their record makes room for a voice)
	var p: Node3D = {"father": father, "danny": danny, "ruth": ruth}.get(who)
	if p == null:
		return
	var at: Node3D = {"f_plate": ruth.head, "f_room": ruth.head, "f_hear": danny.head, "r_slipped": father.head, "r_leave": father.head,
		"r_eleven": danny.head, "d_toast": ruth.head, "r_toast": danny.head, "d_voices": ruth.head, "r_oranges": null,
		"f_water": ruth.head, "f_only": ruth.head, "d_notallowed": ruth.head, "r_onesong": danny.head, "r_dance": danny.head, "f_tree": null, "f_fetch": danny.head, "f_give": danny.head, "f_no": ruth.head, "r_no": null, "f_two": danny.head, "f_cold": ruth.head, "d_car": null, "d_dog": null, "r_what": danny.head, "d_shecan": ruth.head, "r_kid": danny.head,
		"f_shoes": null, "f_weather": null, "f_stairs": null, "d_me": null, "f_glass": null, "f_drop": danny.head, "f_short": danny.head, "f_school": ruth.head, "r_thatone": null, "r_anna": null,
		"d_mom": null, "d_moms": ruth.head, "f_whose": danny.head, "f_pass": null, "f_hurt": ruth.head, "r_dessert": null, "d_count": null, "r_wake": null, "f_pipes": null}.get(id, main.player.camera)
	if on or p.watch == at: # (whoever has begun to look at someone else goes on doing that)
		p.watch = at if on else null
	p.life.speaking = on
	if on and (temper < 0.5 and randf() < 0.4 if who == "father" else randf() < 0.75): # (he looks at you, mostly)
		p.looks_away()
	if on and who == "father":
		temper = maxf(temper, float(ANGRY.get(id, 0.0)))


## Everyone stops, whatever their hands were doing. (Nobody at that table breathes.)
func _hold(on: bool) -> void:
	for p in [father, danny, ruth]:
		p.life.hold = on


func _player_3d(unit: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = unit
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	p.max_distance = far
	add_child(p)
	return p


func _bed(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = main.Weather._loop(path)
	p.volume_db = -80.0
	p.bus = &"Music"
	add_child(p)
	p.play()
	return p


# --- His breath ----------------------------------------------------------------
# You hear it only when he is close, and only now and then: once, and then nothing for a while.
var _breath_every := Vector2.ZERO  # how long nothing (s). Zero: not now


var _breath_t := 0.0


func _breathe(every := Vector2.ZERO, first := 0.0) -> void:
	_breath_every = every
	_breath_t = first
	if every == Vector2.ZERO:
		breath.stop()


func _one_breath() -> void:
	breath.stream = load("res://audio/breath_%d.wav" % randi_range(1, 2))
	breath.set_meta("mouth", main.SoundSight.loudness_of(breath.stream))
	breath.play()


func _breathes(delta: float) -> void:
	if _breath_every == Vector2.ZERO:
		return
	_breath_t -= delta
	if _breath_t <= 0.0 and not father.life.speaking and father.global_position.distance_to(main.player.global_position) < 2.4:
		_breath_t = randf_range(_breath_every.x, _breath_every.y)
		_one_breath()


func _wait_event(what: String, hint := "", every := 9.0, nag := Callable(), limit := 0.0) -> void:
	var from := int(_seen.get(what, 0))
	var t := 0.0
	var next := every
	var fooled := false # (a test player who plays badly has something else to do first)
	if hint != "":
		cinema.prompt(hint)
	_asked_for = what
	while int(_seen.get(what, 0)) == from:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > next and nag.is_valid():
			next = t + every
			nag.call()
		if bot and t > 1.6:
			if main.fool and not fooled:
				fooled = true
				await main.fool.about(true)
				continue
			_bot_do(what)
			t = 0.0
		if limit > 0.0 and t > limit:
			break
	_asked_for = ""
	cinema.prompt("")


var _goal_n := 0


## What you are out to do, until `done`. It shows, goes away, and comes back when you take long.
func _goal(text: String, done: Callable, shown := 8.0) -> void:
	_goal_n += 1
	var mine := _goal_n
	cinema.goal = text
	cinema.prompt(text)
	var t := 0.0
	while mine == _goal_n and not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > shown and cinema._prompt_text == text:
			cinema.prompt("")
		elif t > shown + 30.0 and cinema._prompt_text == "" and not cinema.shut:
			t = 0.0
			cinema.prompt(text)
	if mine == _goal_n:
		cinema.goal = ""
		if cinema._prompt_text == text:
			cinema.prompt("")


## (Not a timer: those ring when everybody has moved already, and what changes then is seen one frame
## before the hands, the smell and the shadow know about it.)
func _wait(seconds: float) -> void:
	var left := seconds
	while true:
		await get_tree().process_frame
		if not get_tree().paused:
			left -= get_process_delta_time()
		if left <= 0.0:
			return


func _until(cond: Callable, limit := 60.0) -> void:
	var t := 0.0
	while not cond.call() and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()


## Everything gets slow, and a letter stands in it. You press it, it bursts, and time runs on
## (letters.gd: `how`). Where its sparks go they light the place up.
func _letter(which: String, how := {}) -> bool:
	if bot:
		_finds_it(which, how.get("bot", OS.find_keycode_from_string(which)))
	if how.has("goes"):
		_meanwhile(how["goes"][0], how["goes"][1])
	var pressed: bool = await letters.hold(which, how)
	var at = how.get("goal")
	at = at.call() if at is Callable else at
	var eyes: Node3D = get_viewport().get_camera_3d()
	main.sound_sight.pulse(at if at is Vector3 else eyes.global_position - eyes.global_basis.z, (1.0 if pressed else 0.4) * float(how.get("light", 0.9)), float(how.get("far", 4.5)), 1.2)
	return pressed


## What goes on while a letter stands there: every so often, and as slowly as everything else.
func _meanwhile(every: float, what: Callable) -> void:
	await _wait(every * 0.2)
	var i := 0
	while letters.standing != "":
		what.call(i)
		i += 1
		await _wait(every)


func _finds_it(which: String, key: int) -> void: # (the test player needs a moment to find the key, and takes pictures: does it move?)
	var before := last_shot
	for i in 3:
		await get_tree().create_timer(0.9 if i == 0 else 0.7, true, false, true).timeout
		await _shot("%s_%s%d" % [before, which, i + 1])
	await get_tree().create_timer(0.2, true, false, true).timeout
	_press(key)
	await get_tree().create_timer(0.22, true, false, true).timeout
	await _shot("%s_%s_sparks" % [before, which])
	last_shot = before


func _shot(name: String) -> void:
	last_shot = name
	if main.timing:
		await main.timing.at(name)
		return
	if shots != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		print("shot %s, %d fps" % [name, Engine.get_frames_per_second()])
		get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))


# --- Staging ------------------------------------------------------------------

func _reset() -> void:
	_seen.clear()
	_night = ""
	_fight_left = -1.0
	may_use = false
	may_leave_hide = true
	main.stalker.enabled = false
	main.fear.npc = null
	main.fear.calm()
	voice.quiet()
	letters.drop()
	main.taste.stop()
	main.feast.stops()
	main.warmth.stops()
	hum.stop()
	_breathe()
	_fight.stop()
	_loud(breath, BREATH_DB)
	main.player.led = PackedVector3Array()
	main.player.careful = 1.0
	_put_down_the_glass()
	main.law.mend()
	_his_tune("hum_loop")
	main.front_door.set_meta("exit", true)
	main.prints = 0.0
	temper = 0.0
	smelt = 1.0
	for i in 8:
		_put_away("WoodPiece%d" % i)
		if i < 4:
			_put_away("WoodWhole%d" % i)
	for n in ["Axe", "Coin", "WoodBasket", "Match", "MatchBox", "Towel", "YourShoes", "HisKeys", "Orange", "SchoolBag", "DannysBag", "DannysNote", "WetCloth", "BakedApple", "OrangeSlice", "YourFork", "CakeDish", "Disc", "Sleeve", "Needle", "HollowBoard", "SmallShoesA", "SmallShoesB", "GateKey"]:
		_put_away(n)
	for n in ["FuseLever", "Bottle"]: # (these have a place of their own)
		var thing := _prop(n)
		if thing.has_meta("home"):
			thing.transform = thing.get_meta("home")
	_put_away("Knife") # (out of whatever hand or dish it was in, and back on the counter)
	_prop("Knife").global_transform = KNIFE_HOME
	main.fire.burn = 0.0
	main.scanner.hole(Vector3.ZERO, Vector2.ZERO)
	if main.has_meta("trip") and main.get_meta("trip").on:
		main.get_meta("trip").end()
	main.player.camera.fov = 75.0
	main.fire.arm = null
	get_tree().call_group("puffs", "queue_free") # (no smell of the last scene hangs in this one)
	ruth.hand_to = null
	main.power(true)
	_hold(false)
	main.set_tv(main.chapter in [2, 3])
	main.weather.reach = 30.0
	_away(main.mother)
	for c: Node3D in get_tree().get_nodes_in_group("chairs"):
		if c.has_meta("home"):
			c.transform = c.get_meta("home")
	_close_all_doors()
	for p in main.people:
		_away(p)
		p.figure.set_veil(0.0)
	_drip_danny.on = false
	_gate(false)
	_kerb(false)
	var theirs := _prop("NeighbourDoor")
	if theirs:
		theirs.rotation.y = 0.0
		for c in theirs.get_children():
			if c is StaticBody3D:
				c.collision_layer = int(c.get_meta("layer", 1))
			elif c.has_meta("dots"):
				c.global_transform = Transform3D.IDENTITY
	main.release_player()
	main.scanner.clear()
	main.scanner.set_loud(0.0)
	cinema.prompt("")


func _put(p: Node3D, at: Vector3, face: Vector3, act := "") -> void:
	if act == "sit": # (you may have pushed the chair away)
		var chair := _chair_of(at)
		if chair:
			chair.transform = chair.get_meta("home")
	p.own = null
	p.nav_path = PackedVector3Array()
	p.waypoints.clear()
	p.global_position = at
	p.rotation.y = atan2(at.x - face.x, at.z - face.z)
	p.act = act
	p._mix = 1.0
	p._fall = 0.0
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	p.foe = null
	p.partner = null
	p.choke = 0.0
	p.weak = 0.0
	p.writhe = 0.0
	p.hold_at = {}
	p.quick = 1.0
	p.backwards = false
	p.watch = null
	p.pace = 1.0
	p.step_scale = 1.0
	p.visible = true
	p.settle()
	p.process_mode = Node.PROCESS_MODE_INHERIT
	if p.life:
		p.life.process_mode = Node.PROCESS_MODE_INHERIT


## They turn to it: the head first, then the body, and the feet follow (npc.gd). Somebody who sits turns
## on the chair, as far as that goes.
func _face(p: Node3D, at: Vector3) -> void:
	var to: Vector3 = at - p.global_position
	var yaw := atan2(-to.x, -to.z)
	if p.act in ["sit", "swing"]:
		var was: float = p.rotation.y
		var by := angle_difference(was, yaw)
		create_tween().tween_method(func(k: float): p.rotation.y = was + by * Rhythm.quick(k), 0.0, 1.0, 0.75).set_delay(0.15)
	else:
		p.turn_to(yaw)


func _away(p: Node3D) -> void:
	p.nav_path = PackedVector3Array()
	for h in p.things.duplicate(): # (and whatever they have goes with them)
		var thing: Node3D = h.thing
		p.let_go(thing)
		if p.life and thing == p.life._cup:
			p.life.put_cup_back()
		elif p.life and thing in [p.life._fork, p.life._knife]:
			p.life._put_down_cutlery()
		else:
			_put_away(thing.name)
	p.visible = false
	p.act = ""
	p.hold_at = {}
	p.global_position = Vector3(0, -40, 0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	if p.life:
		p.life.process_mode = Node.PROCESS_MODE_DISABLED


func _walk(p: Node3D, points: Array, pace := 1.0) -> void:
	if p.act == "sit":
		await _gets_up(p, clampf(1.25 / pace, 0.7, 1.4))
	elif p.act in p.FLOOR_ACTS:
		p.become("", 0.7)
		await _wait(0.6)
	p.act = ""
	p.pace = pace
	p.follow(PackedVector3Array(_round_chairs(p, points)))
	await _until(func(): return p.nav_path.is_empty(), 40.0)


func _in_a_chair(at: Vector3) -> bool:
	return get_tree().get_nodes_in_group("chairs").any(func(n: Node3D):
		return absf(n.global_position.y - at.y) < 0.6 and Vector2(n.global_position.x - at.x, n.global_position.z - at.z).length() < 0.34)


## Nobody walks through the chair they have been sitting on, or through anybody else's: they go round
## it, on the side where there is room.
func _round_chairs(p: Node3D, points: Array) -> Array:
	var out := []
	var at: Vector3 = p.global_position
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in points.size():
		var to: Vector3 = points[i]
		if i < points.size() - 1 and _in_a_chair(to):
			continue # (his way through the house does not know about chairs)
		for n: Node3D in get_tree().get_nodes_in_group("chairs"):
			var c: Vector3 = n.global_position * Vector3(1, 0, 1) + Vector3(0, at.y, 0)
			var line := (to - at) * Vector3(1, 0, 1)
			if absf(n.global_position.y - at.y) > 0.6 or line.length() < 0.1 or c.distance_to(to * Vector3(1, 0, 1) + Vector3(0, at.y, 0)) < 0.36:
				continue
			var k := clampf((c - at).dot(line) / line.length_squared(), 0.0, 1.0)
			if (at + line * k).distance_to(c) > 0.34:
				continue
			var ahead: Vector3 = (n.global_basis * (n.get_meta("back") as Vector3)).normalized()
			if absf(ahead.dot(line.normalized())) < 0.7: # (past it, not through its back)
				ahead = ahead.cross(Vector3.UP)
			var from_ := signf((at - c).dot(ahead))
			var best := []
			var most := -1.0e9
			for s in [1.0, -1.0]:
				var side: Vector3 = ahead.cross(Vector3.UP) * s * 0.45
				var way := [c + side + ahead * from_ * 0.33, c + side - ahead * from_ * 0.33]
				var room := -(way[1] as Vector3).distance_to(to)
				for w: Vector3 in way:
					var ball := PhysicsShapeQueryParameters3D.new()
					ball.shape = SphereShape3D.new()
					ball.shape.radius = 0.15
					ball.transform.origin = w + Vector3(0, 0.6, 0)
					for hit in space.intersect_shape(ball, 6):
						if hit.collider != n and not p.is_ancestor_of(hit.collider):
							room -= 3.0
				if room > most:
					most = room
					best = way
			out += best
			at = best[1]
		out.append(to)
		at = to
	return out


const TREADS := [4, 9]           # two of the stairs creak

func _tread(t: int) -> Vector3:
	return Vector3(16.7, t * 0.18, 4.3 - (t - 0.5) * 0.21875)


## All the way there, through the doors, up or down the stairs, on their own feet. `each`: every frame.
func _goes(p: Node3D, to: Vector3, pace := 1.0, creaks := 8.0, tint := Color.WHITE, each := Callable()) -> void:
	var over := [false]
	var go := func() -> void:
		await _walk(p, Array(main.stalker.way(p.global_position, to)), pace)
		over[0] = true
	go.call()
	var trodden := []
	while not over[0]:
		for t in TREADS:
			if not t in trodden and p.global_position.distance_to(_tread(t)) < 0.35:
				trodden.append(t)
				main.law.happen("creak", _tread(t), {"db": creaks, "tint": tint})
		if each.is_valid():
			each.call()
		await get_tree().process_frame


func _how_far(from_at: Vector3, to: Vector3) -> float:
	var route: PackedVector3Array = main.stalker.way(from_at, to)
	var far := 0.0
	for i in route.size() - 1:
		far += route[i].distance_to(route[i + 1])
	return far


## The few steps to where the scene needs you: your own legs do them. (In the black you are simply there.)
func _you_go(at: Vector3, face: Vector3, pace := 1.1) -> void:
	if cinema._black.color.a > 0.95:
		main.place_player(at, face, true)
		return
	main.player.seated = true
	_look(Vector3(face.x, main.player.camera.global_position.y, face.z), 0.9)
	if ((at - main.player.global_position) * Vector3(1, 0, 1)).length() > 0.08:
		main.player.led_speed = pace
		main.player.led = PackedVector3Array([at])
		await _until(func(): return main.player.led.is_empty(), 5.0)


## Turns your head toward something: you heard it. It goes as heads go (rhythm.gd, `head_turn`): off quickly,
## on a big turn a little too far, and back. While you are on your way somewhere it stays on the thing, a moment
## late. What your mouse does meanwhile comes on top: this never holds it. A new look begins as fast as the
## last one was going.
var _looks := 0                  # only the last one counts
var _look_v := Vector2.ZERO      # how fast it goes (yaw, pitch)
var _look_cut := -1

func _look(at: Vector3, seconds := 0.9) -> void:
	var pl: Node3D = main.player
	_looks += 1
	var mine := _looks
	var cut: int = pl.cuts
	if cut != _look_cut:
		_look_v = Vector2.ZERO
	_look_cut = cut
	var from_ := Vector2(pl.rotation.y, pl.camera.rotation.x)
	var flying := _look_v
	var way: Vector2 = pl.towards(at)
	var s := {"k": 0.0, "was": from_, "to": Vector2(from_.x + angle_difference(from_.x, way.x), way.y)}
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if mine != _looks or pl.cuts != cut:
			return
		var dt: float = (k - s.k) * seconds
		s.k = k
		if (at - pl.camera.global_position).length() > 0.5:
			var now: Vector2 = pl.towards(at)
			now.x = s.to.x + angle_difference(s.to.x, now.x)
			s.to = (s.to as Vector2).lerp(now, 1.0 - exp(-dt * 6.0))
		var by: Vector2 = s.to - from_
		var much := float(Settings.now.shake)
		var even := 0.5 - 0.5 * cos(PI * k)
		var aim := from_ + Vector2(by.x * lerpf(even, Rhythm.head_turn(k, by.length()), much),
			by.y * lerpf(even, Rhythm.head_turn(k * 1.07 - 0.07, 0.0), much)) # (up and down a little later)
		var t := k * seconds
		aim += flying * t * exp(-t / 0.09) * (1.0 - k) * (1.0 - k)
		var go: Vector2 = aim - s.was
		s.was = aim
		pl.rotation.y += go.x
		pl.camera.rotation.x = clampf(pl.camera.rotation.x + go.y, deg_to_rad(-85), deg_to_rad(85))
		_look_v = go / dt if dt > 0.0 and k < 1.0 else Vector2.ZERO, 0.0, 1.0, seconds)
	await tw.finished


func _head(p: Node3D) -> Vector3:
	return p.head.global_transform * Vector3(0, 0.07, -0.08)


func _hush(to: float, seconds := 1.0) -> void:
	create_tween().tween_property(main.sound_sight, "hush", to, maxf(seconds, 0.001))


func _dread(db: float, seconds := 2.0) -> void:
	create_tween().tween_property(dread, "volume_db", db, seconds)


## What scares you does not only sound: every dot you see takes it (fear.gd).
const STARTLES := {"sting_hit": 1.0, "stab": 1.0, "sting_soft": 0.72, "riser": 0.5}

func _sting(file: String, db := 0.0) -> void:
	if STARTLES.has(file):
		main.fear.startle(STARTLES[file])
	once.stream = load("res://audio/%s.wav" % file)
	once.volume_db = db
	once.play()


## Your gate: standing open, as it is left, or shut and locked (story/rain.gd).
func _gate(shut: bool, through := false) -> void: # `through`: the road is open to you
	for g in [["GateOpen", not shut], ["GateShut", shut]]:
		var n := _prop(g[0])
		if n == null:
			continue
		n.visible = g[1]
		if g[0] == "GateShut":
			n.rotation.y = 0.0
		for c in n.get_children():
			if c is StaticBody3D:
				c.collision_layer = int(c.get_meta("layer", 1)) if g[1] else 0
			elif c.has_meta("dots"):
				c.global_transform = Transform3D.IDENTITY
	var stop := _prop("GateStop")
	if stop:
		stop.collision_layer = 0 if through else 0b100


## The kerb of the road, while nobody of yours will step off it (house_street.gd `KerbStop`).
func _kerb(shut: bool) -> void:
	var stop := _prop("KerbStop")
	if stop:
		for b in stop.get_children():
			b.collision_layer = 0b100 if shut else 0


## Something happens in the room (happen.gd): heard there, seen there, and it lights the place.
func _sfx(kind: String, at: Vector3, parts := [], db := 0.0) -> void:
	main.law.happen(kind, at, {"parts": parts, "db": db})


func _parts(names: Array) -> Array:
	return names.map(func(n): return main.house.find_child(n, true, false)).filter(func(n): return n != null)


## The chair someone sits on, if it is one that can be pushed.
func _chair_at(at: Vector3) -> Node3D:
	var best: Node3D = null
	for n: Node3D in get_tree().get_nodes_in_group("chairs"):
		if n.global_position.distance_to(at) < 0.45 and (best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = n
	return best


## The chair that belongs there, wherever it is now.
func _chair_of(at: Vector3) -> Node3D:
	for n: Node3D in get_tree().get_nodes_in_group("chairs"):
		if n.has_meta("home") and (n.get_meta("home") as Transform3D).origin.distance_to(at) < 0.45:
			return n
	return null


## It has been pushed to where nobody can sit down on it.
func _strayed(chair: Node3D) -> bool:
	var home: Transform3D = chair.get_meta("home")
	var back := (home.basis * (chair.get_meta("back") as Vector3)).normalized()
	var off := chair.global_position - home.origin
	var along := off.dot(back)
	return (off - back * along).length() > 0.06 or along < -0.06 or along > 0.5 or home.basis.x.normalized().dot(chair.global_basis.x.normalized()) < 0.985


## They fetch it: behind its back, both hands on it, and it goes ahead of them to where it belongs (pulled out a
## little). If something is in between, first to behind its place, and then straight in.
func _brings_back(p: Node3D, chair: Node3D) -> void:
	var home: Transform3D = chair.get_meta("home")
	var rest: Vector3 = chair.get_meta("back")
	var out := (home.basis * rest).normalized()
	var off: float = 0.3 + _wide(p)
	var back := (chair.global_basis * rest).normalized()
	p.own = chair
	await _walk(p, [chair.global_position + back * off], 1.0)
	_face(p, chair.global_position)
	await _wait(0.25)
	var rail := rest * 0.21 + Vector3(0, 0.86, 0)
	var across := Vector3.UP.cross(rest) # (from behind it: to the right)
	for right in [true, false]:
		p.hold_at[right] = [[chair, rail + across * (0.13 if right else -0.13)], {"grip": 0.018, "tip": p.arms.fist(right, 0.016), "palm": Vector3.DOWN, "t": 0.35}]
	await _wait(0.38)
	var to := home.origin + out * (0.32 if p == father else 0.27)
	var stops := [to]
	var q := PhysicsRayQueryParameters3D.create(chair.global_position + Vector3(0, 0.6, 0), to + Vector3(0, 0.6, 0), 1, [(chair as CollisionObject3D).get_rid()])
	if not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		stops = [home.origin + out * 0.75, to]
	for stop: Vector3 in stops:
		var at: Vector3 = p.global_position
		var from := chair.global_basis.orthonormalized()
		var was := (from * rest).normalized()
		var far := maxf(at.distance_to(stop + out * off), chair.global_position.distance_to(stop))
		var seconds := clampf(far / 0.75, 0.45, 2.4)
		create_tween().tween_method(func(k: float):
			var b := was.slerp(out, k) if was.dot(out) > -0.98 else out
			p.global_position = at.lerp(Vector3(stop.x, at.y, stop.z) + out * off, k)
			p.rotation.y = atan2(b.x, b.z)
			chair.global_transform = Transform3D(from.slerp(home.basis.orthonormalized(), k), Vector3(p.global_position.x, stop.y, p.global_position.z) - b * off), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
		var left := seconds
		while left > 0.0:
			_sfx("chair_scrape", chair.global_position + Vector3(0, 0.3, 0), [chair], -4.0)
			await _wait(minf(left, 0.5))
			left -= 0.5
	p.hold_at = {}
	p.own = null


func _wide(p: Node3D) -> float:
	return p.WIDE.get(p.look, 0.13) * p.scale.x


## To the front of their chair: past its side, and not through it. (`ahead`: where you look when you sit on it.)
func _past_its_side(p: Node3D, chair: Node3D, ahead: Vector3) -> Array:
	var c: Vector3 = chair.global_position
	var across := ahead.cross(Vector3.UP)
	var here: Vector3 = p.global_position - c
	var side := here.dot(across)
	var wide := 0.25 + _wide(p)
	if here.dot(ahead) > 0.16 or (here.dot(ahead) > 0.0 and absf(side) > wide):
		return []
	var out := []
	var s := 1.0 if side >= 0.0 else -1.0
	if absf(side) < 0.12 and not _room_at(p, c + across * s * wide, chair):
		s = -s
	if absf(side) < wide * 0.9:
		out.append(c + across * s * wide + ahead * minf(here.dot(ahead), -0.1))
	out.append(c + across * s * wide + ahead * p.lap() * 0.9)
	return out


## Nobody else, and nothing, is there.
func _room_at(p: Node3D, at: Vector3, but: Node3D = null) -> bool:
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.15
	ball.transform.origin = at + Vector3(0, 0.6, 0)
	return main.get_world_3d().direct_space_state.intersect_shape(ball, 6).all(func(hit): return hit.collider == but or p.is_ancestor_of(hit.collider))


# --- From one place to another ----------------------------------------------------
# As long as you can hear them, nobody is ever just somewhere else (`_put` is a cut: in the black, or
# where nobody hears it). They push the chair back, lean forward, get up, and walk from there.

## Up from their chair, and it scrapes. Then they stand between it and the table.
func _gets_up(p: Node3D, seconds := 1.25, db := 0.0) -> void:
	var back: Vector3 = p.global_basis.z.normalized()
	var chair := _chair_at(p.global_position)
	var far := 0.0
	p.hold_at = {}
	p.legs.rooted = 0.0
	if p.life:
		p.life.hands_off()
	if chair:
		back = (chair.global_basis * (chair.get_meta("back") as Vector3)).normalized() # (they may have turned on it)
		far = 0.36 if p == father else 0.27
		_sfx("chair_scrape", chair.global_position + Vector3(0, 0.3, 0), [chair], db)
		var tw := create_tween().set_parallel()
		for n in [p, chair]:
			tw.tween_property(n, "global_position", n.global_position + back * far, 0.42).set_trans(Tween.TRANS_SINE)
		await _wait(0.4)
	elif p == father:
		_sfx("chair_creak", p.global_position + Vector3(0, 0.4, 0), [], 6.0 + db)
	var to: Vector3 = p.global_position - p.global_basis.z.normalized() * p.lap()
	to.y = F if to.y > F - 0.5 else 0.0 # (a bed is a little higher than the floor)
	p.rise(to, seconds)
	_sfx("cloth", p.global_position + Vector3(0, 0.6, 0), [], 3.0)
	await _wait(seconds)


## They pull the chair out, step in front of it, and sit down. `seat`: where they sit, `face`: what they
## look at then.
func _sits_down(p: Node3D, seat: Vector3, face: Vector3, seconds := 1.2) -> void:
	var ahead := ((face - seat) * Vector3(1, 0, 1)).normalized()
	var chair := _chair_of(seat - ahead * 0.2)
	if chair and _strayed(chair):
		await _brings_back(p, chair)
	else:
		chair = _chair_at(seat - ahead * 0.2)
	p.own = chair
	var far := 0.0
	if chair:
		far = maxf((chair.get_meta("home").origin - chair.global_position).dot(ahead), 0.0)
		if far < 0.2: # (else it stands as it was left)
			var by := 0.32 if p == father else 0.27
			var right: bool = (chair.global_position - p.global_position).dot(p.global_basis.x) > 0.0
			var rail: Vector3 = (chair.get_meta("back") as Vector3) * 0.21 + Vector3(0, 0.86, 0)
			var near := chair.global_basis.transposed() * (p.global_position - chair.global_position)
			rail += Vector3(clampf(near.x, -0.16, 0.16), 0, 0) if absf(rail.z) > 0.1 else Vector3(0, -0.12, clampf(near.z, -0.13, 0.13))
			p.hold_at[right] = [[chair, rail], {"grip": 0.018, "tip": p.arms.fist(right, 0.016), "palm": Vector3.DOWN - ahead * 0.4, "t": 0.4}]
			await _wait(0.42)
			_sfx("chair_scrape", chair.global_position + Vector3(0, 0.3, 0), [chair], -4.0)
			create_tween().tween_property(chair, "global_position", chair.global_position - ahead * (by - far), 0.42).set_trans(Tween.TRANS_SINE)
			await _wait(0.45)
			p.hold_at.erase(right)
			far = by
	var here := seat - ahead * far
	var stand: Vector3 = here + ahead * p.lap()
	if chair:
		stand.y = chair.global_position.y
	if p.global_position.distance_to(stand) > 0.05:
		await _walk(p, (_past_its_side(p, chair, ahead) if chair else []) + [stand], 0.7)
	_face(p, p.global_position + ahead)
	await _wait(0.5)
	p.sit_down(here, seconds)
	_sfx("cloth", here + Vector3(0, 0.5, 0), [], 1.0)
	await _wait(seconds * 0.85)
	_sfx("chair_creak", here + Vector3(0, 0.45, 0), [chair] if chair else [], 2.0)
	await _wait(seconds * 0.15)
	p.own = null
	if far > 0.03:
		_sfx("chair_scrape", here + Vector3(0, 0.3, 0), [chair], -7.0)
		var tw := create_tween().set_parallel()
		for n in [p, chair]:
			tw.tween_property(n, "global_position", n.global_position + ahead * far, 0.4).set_trans(Tween.TRANS_SINE)
		await _wait(0.4)


## Somebody says it while something else goes on: it is true once they have.
func _saying(id: String) -> Array:
	var said := [false]
	_says(id, said)
	return said


func _says(id: String, said: Array) -> void:
	await voice.say(id)
	said[0] = true


## You push your chair back, and stand up.
func _you_get_up() -> void:
	var mine := _chair_at(main.player.global_position)
	if mine:
		var back: Vector3 = (mine.global_basis * (mine.get_meta("back") as Vector3)).normalized()
		_sfx("chair_scrape", mine.global_position + Vector3(0, 0.3, 0), [mine])
		create_tween().tween_property(mine, "global_position", mine.global_position + back * 0.32, 0.45).set_trans(Tween.TRANS_SINE)
		_hands_on_the_table(0.75)
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.7).set_trans(Tween.TRANS_SINE)


## Both of yours, flat on what is in front of you, if there is anything: you push yourself up.
func _hands_on_the_table(seconds: float) -> void:
	var pl: Node3D = main.player
	for right in [true, false]:
		var s := 1.0 if right else -1.0
		var over: Vector3 = pl.global_position + pl.global_basis * Vector3(0.19 * s, 1.12, -0.4)
		var hit: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(over, over - Vector3(0, 0.62, 0), 1, [pl.get_rid()]))
		if not hit.is_empty() and main.you.in_hand(right) == null:
			main.you.hold_at[right] = [hit.position + Vector3(0, 0.006, 0), {"grip": "flat", "tip": main.you.arms.palm(right), "palm": Vector3.DOWN, "aim": pl.global_basis * Vector3(-0.25 * s, 0, -1), "t": 0.3, "stay": true}]
	await _wait(seconds)
	main.you.hold_at.clear()


# --- What hands do ----------------------------------------------------------------

## They take it from where it is, and have it (how: held.gd).
func _takes(p: Node3D, thing: Node3D, right := true, seconds := 0.6, how := {}) -> void:
	var to: Array = p.reach_for(thing, right, how)
	if to[1] is Dictionary:
		to[1]["t"] = seconds
	p.hold_at[right] = to
	await _wait(seconds + 0.05)
	if main.held == thing: # out of your hand
		_you_let_go()
	p.hold(thing, right, how)
	p.hold_at.erase(right)
	if p == main.you:
		main.held = thing


## Out of a pocket.
func _out_of_pocket(p: Node3D, thing: Node3D, right := true, seconds := 0.55, how := {}) -> void:
	p.hold_at[right] = [[p.hips, _pocket(p, right)], {"grip": "cup", "t": seconds, "stay": true}]
	await _wait(seconds + 0.05)
	thing.global_position = (p.hand_r if right else p.hand_l).global_position
	var opts: Dictionary = how.duplicate()
	opts["at_once"] = true
	p.hold(thing, right, opts)
	p.hold_at.erase(right)


## ...and into it: there it is nowhere.
func _into_pocket(p: Node3D, thing: Node3D, seconds := 0.6) -> void:
	if not p.has_thing(thing):
		return
	var right: bool = thing.get_meta("holder").right
	p.hold_at[right] = [[p.hips, _pocket(p, right)], {"t": seconds, "stay": true}]
	await _wait(seconds + 0.05)
	_put_away(thing.name)
	p.hold_at.erase(right)


func _pocket(p: Node3D, right: bool) -> Vector3:
	return Vector3((0.25 if p == father else 0.15) * (1.0 if right else -1.0), 0.0, -0.1 if p == father else -0.05)


## You have it no longer: it is there, in the air, for whoever takes it.
func _you_let_go() -> void:
	var thing: Node3D = main.held
	main.held = null
	if thing:
		main.you.let_go(thing)
	main.you.hold_at.clear()
	main.player.hold_point.position = main.player.REST


## What you have in your hand, held out to somebody (a place, or a Transform3D). It stays there until it is taken.
func _you_hold_out(thing: Node3D, there: Variant, seconds := 0.6) -> void:
	if not main.you.has_thing(thing):
		return
	var right: bool = thing.get_meta("holder").right
	var to: Array = main.you.with(thing, right, there)
	to[1]["t"] = seconds
	main.you.hold_at[right] = to
	await _wait(seconds + 0.05)


## A hand of yours round one of theirs, for as long as it takes (`main.you.hold_at.clear()`).
func _you_hold(p: Node3D, theirs := true, right := true, seconds := 0.5, at := Vector3(0, -0.07, 0)) -> void:
	main.you.hold_at[right] = [[p.hand_r if theirs else p.hand_l, at],
		{"grip": 0.02, "tip": main.you.arms.fist(right, 0.018), "t": seconds, "stay": true}]


## They have you by the hand (null: nobody has).
func _by_the_hand(p: Node3D) -> void:
	for o in [danny, ruth]:
		o.hand_to = null
	main.you.hold_at.clear()
	if p:
		p.hand_to = main.player
		_you_hold(p, true, main.player.to_local(p.global_position).x > 0.0, 0.55)


## You put it there (a place, or a Transform3D), and your hand is free again.
func _you_lay(thing: Node3D, there: Variant, seconds := 0.0) -> void:
	await main.you.lays(thing, there, seconds)
	if main.held == thing:
		_you_let_go()


## Your fingers open, and it falls.
func _you_drop() -> void:
	if main.held:
		await main._drop()
	main.player.hold_point.position = main.player.REST


## A hand on the handle, and the door goes where it goes.
func _opens(p: Node3D, panel: Node3D, right := true) -> void:
	var size: Vector3 = panel.get_meta("size")
	var side := 1.0 if panel.to_local(p.global_position).z > 0.0 else -1.0
	var how := {"grip": 0.014, "tip": p.arms.fist(right, 0.012), "palm": Vector3.DOWN - panel.global_basis.z * side * 0.5, "t": 0.4}
	p.hold_at[right] = [[panel, Vector3(size.x / 2.0 - 0.14, -0.04, 0.07 * side)], how]
	await _wait(0.45)
	main.house.toggle_door(panel)
	_out_of_its_way(p, panel)
	await _wait(0.4)
	p.hold_at.erase(right)


## A door that swings towards them: they step back out of its way, with their eyes on it.
func _out_of_its_way(p: Node3D, panel: Node3D) -> void:
	var pivot := panel.get_parent() as Node3D
	var off: Vector3 = (p.global_position - pivot.global_position) * Vector3(1, 0, 1)
	var need: float = panel.get_meta("size").x + 0.06 + p.WIDE.get(p.look, 0.13)
	if off.length() > need - 0.02:
		return
	var swings: Array = main.house.doors.sweep(panel) # (from, to: degrees)
	var here := rad_to_deg(atan2(-off.z, off.x))
	var on := inverse_lerp(swings[0], swings[1], swings[0] + rad_to_deg(angle_difference(deg_to_rad(swings[0]), deg_to_rad(here))))
	if on < -0.1 or on > 1.25:
		return
	p.act = ""
	p.pace = 0.9
	p.backwards = off.normalized().dot(-p.global_basis.z) < 0.0
	p.follow(PackedVector3Array([pivot.global_position * Vector3(1, 0, 1) + Vector3(0, p.global_position.y, 0) + off.normalized() * need]))
	var mine: PackedVector3Array = p.nav_path
	await _until(func(): return p.nav_path != mine, 1.2)
	p.backwards = false


## They put what they have there (a place, or a Transform3D), and let go of it.
func _lays(p: Node3D, thing: Node3D, there: Variant, seconds := 0.6) -> void:
	if not p.has_thing(thing):
		return
	var right: bool = thing.get_meta("holder").right
	var to: Array = p.with(thing, right, there)
	to[1]["t"] = seconds
	p.hold_at[right] = to
	await _wait(seconds + 0.05)
	p.let_go(thing, there if there is Transform3D else null)
	p.hold_at.erase(right)


## Knuckles on something: you hear it when they hit it. `at`: there.
func _raps(p: Node3D, n: int, at: Vector3, kind := "locker_knock", parts := [], db := 0.0, right := true, hit := Callable()) -> void:
	var off: Vector3 = ((p.chest.global_position - at) * Vector3(1, 0, 1)).normalized()
	var fist := {"grip": "fist", "tip": Vector3(0, -0.078, 0.0) * p.arms.size, "aim": -off, "palm": Vector3(0, -1, 0) + off.cross(Vector3.UP) * (0.5 if right else -0.5), "out": 0.5}
	var go := func(there: Vector3, t: float) -> void:
		var how := fist.duplicate()
		how["t"] = t
		p.hold_at[right] = [there, how]
	go.call(at + off * 0.07, 0.34)
	await _wait(0.38)
	for i in n:
		go.call(at + off * 0.004, 0.09)
		await _wait(0.1)
		if hit.is_valid():
			hit.call()
		else:
			_sfx(kind, at, parts, db)
		go.call(at + off * 0.075, 0.17)
		await _wait(0.2)
	p.hold_at.erase(right)


## Someone pushes a plate off the table: it slides, tips, falls, breaks, and what was on it falls too.
func _push_off(plate: Node3D, to: Vector3, seconds: float) -> void:
	var on_it := get_tree().get_nodes_in_group("smell").filter(func(n): return n.global_position.distance_to(plate.global_position) < 0.17)
	main.scanner.forget(plate)
	main.sound_sight.stop_smelling(on_it)
	for n in on_it:
		main.scanner.forget(n)
		n.reparent(plate, true)
	var v: Vector3 = (to - plate.global_position) / seconds
	var tw := create_tween()
	tw.tween_property(plate, "global_position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	for n in on_it:
		n.reparent(main.house, true)
		main.law.let_go(n, v * randf_range(0.8, 1.5) + Vector3(0, randf_range(0.3, 1.2), randf_range(-0.6, 0.6)), "soft", false)
	main.law.let_go(plate, v * 1.6, "plate", false)


## Which of the ways he has it, her tune (tools/motif.mjs).
func _his_tune(which: String) -> void:
	var path := "res://audio/%s.wav" % which
	if hum.stream.resource_path == path:
		return
	var on := hum.playing
	hum.stop()
	hum.stream = load(path) if which == "hum_die" else main.Weather._loop(path) # (the end of it is heard once)
	for s in main.sound_sight._sources:
		if s.player == hum:
			s.env = main.sound_sight.loudness_of(hum.stream)
	if on:
		hum.play()


func _loud(p: AudioStreamPlayer3D, db: float) -> void:
	for s in main.sound_sight._sources:
		if s.player == p:
			s.base_db = db


func _close_all_doors() -> void:
	for d in main.house._doors.values():
		if d.get_meta("open"):
			main.house.toggle_door(d)


## You clicked, and this time it means something: they look at you.
func _they_look(who: Array, seconds: float) -> void:
	for p in who:
		p.glance(main.player.camera, seconds * randf_range(0.8, 1.15))


func live_touch(n: Node3D, seconds: float, only_top := false) -> void:
	main.live.touch(n, seconds, Color.WHITE, only_top)


# --- The bot: plays the game by itself so it can be tested --------------------------

## The test player presses the real keys: what it tests is what a player does.
func _press(k: Key) -> void:
	_key(k, true)
	_key(k, false)


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _bot_do(what: String) -> void:
	match what:
		"scan":
			_press(KEY_SPACE)
		"hide":
			main.player.global_position = Vector3(3.45, 0.05, -1.6)
			_look(Vector3(3.45, 1.0, -2.65), 0.2)
			get_tree().create_timer(0.35, false).timeout.connect(_press.bind(KEY_E))
		_:
			_press(KEY_E)


## The test player goes somewhere: at once, or (--walk) on its own feet, round the furniture, opening doors.
func _bot_go(to: Vector3) -> void:
	if main.fool:
		await main.fool.about(false)
	await _bot_walks(to)


func _bot_walks(to: Vector3) -> void:
	var pl: Node3D = main.player
	if "--walk" in OS.get_cmdline_user_args():
		var here: Vector3 = pl.global_position
		if pl.seated or pl.frozen:
			print("NOTE: the player is held, and the bot wants to go to ", to.snappedf(0.01))
		else:
			var still := 0.0
			var t := 0.0
			var tries := 0
			var by: Node3D = null
			var path := NavigationServer3D.map_get_path(main.stalker._map, here, to, true)
			for k in path.size():
				var p := path[k]
				while Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z).length() > 0.16 and t < 45.0 and still < 2.5 and not (pl.seated or pl.frozen):
					pl.autopilot = pl.global_basis.inverse() * Vector3(p.x - pl.global_position.x, 0, p.z - pl.global_position.z).normalized()
					await get_tree().physics_frame
					var dt := get_physics_process_delta_time()
					t += dt
					still = still + dt if Vector2(pl.velocity.x, pl.velocity.z).length() < 0.25 else 0.0
					for i in pl.get_slide_collision_count():
						if absf(pl.get_slide_collision(i).get_normal().y) < 0.5:
							by = pl.get_slide_collision(i).get_collider()
					if still > 0.8 and still - dt <= 0.8 and by and "Door" in by.name:
						_look(by.global_position, 0.2)
						await _wait(0.35)
						_press(KEY_E)
					if still > 1.5 and tries < 6: # round it, as anybody would: on one side, and then on the other
						tries += 1
						still = 0.0
						await _bot_goes_round(p, 0.5 * tries * (1.0 if tries % 2 else -1.0))
						if k < path.size() - 1: # (this point may lie in the very thing: on to the next one)
							break
			pl.autopilot = Vector3.ZERO
			if main._ending != "":
				print("NOTE: the bot was caught on its way to ", to.snappedf(0.01))
			elif pl.seated or pl.frozen:
				print("NOTE: the scene took hold of the bot on its way to ", to.snappedf(0.01))
				return
			elif Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length() > 0.45:
				print("ERROR: the bot could not walk from ", here.snappedf(0.01), " to ", to.snappedf(0.01), ": it stopped at ", pl.global_position.snappedf(0.01), " by ", "%s of %s at %s" % [by.name, by.get_parent().name, by.global_position.snappedf(0.01)] if by else "nothing",
					", next to ", [father, danny, ruth].filter(func(p): return p and p.global_position.distance_to(pl.global_position) < 0.9).map(func(p): return p.name))
			else:
				await _wait(0.3)
				return
	pl.global_position = to + Vector3(0, 0.05, 0)
	await _wait(0.3)


## Something stands in the way that the map does not know (a basket, a parked car, the leaf of an open door): a
## step back, and so many seconds to the side (+ right, - left).
func _bot_goes_round(to: Vector3, aside: float) -> void:
	var pl: Node3D = main.player
	var ahead: Vector3 = ((to - pl.global_position) * Vector3(1, 0, 1)).normalized()
	for step in [[-ahead, 0.3], [ahead.cross(Vector3.UP) * signf(aside), absf(aside)]]:
		if pl.seated or pl.frozen:
			break
		pl.autopilot = pl.global_basis.inverse() * (step[0] as Vector3)
		await _wait(step[1])
	pl.autopilot = Vector3.ZERO


# --- Something full to the brim, in your hand -----------------------------------
# Every step makes it lean a little more, and so does every turn of your head. Stand still, and
# it settles. (Every frame: _sways.)
var _full := {}              # {glass, sway (1: over the rim), a, dir, yaw, pitch, step, spilt, level}


func _carry_full(glass: Node3D) -> void:
	var pl: Node3D = main.player
	glass.set_meta("full", true)
	main.take(glass)
	pl.careful = 0.62
	_full = {"glass": glass, "sway": 0.3, "a": 0.0, "dir": Vector2(0.7, 0.7), "yaw": pl.rotation.y, "pitch": pl.camera.rotation.x,
		"step": floori(pl._step_phase), "spilt": 0, "level": 1.0}
	create_tween().tween_property(pl.hold_point, "position", Vector3(0.09, -0.2, -0.34), 0.5)
	await _until(func(): return main.you.has_thing(glass), 2.5)
	if main.you.has_thing(glass): # both hands, as you do with one that is too full
		main.you.hold_at[false] = [[glass, Vector3(0, 0.05, 0)], {"grip": 0.041, "tip": main.you.arms.fist(false, 0.041), "thumb": Vector3.UP, "t": 0.5, "stay": true, "glue": true}]


## The glass is where he always has it, and your hands are empty.
func _put_down_the_glass() -> void:
	var glass: Node3D = main.house.find_child("FatherGlass", true, false)
	if glass.has_meta("holder"):
		glass.get_meta("holder").who.let_go(glass)
	if main.held == glass:
		main.held = null
		main.you.stops()
	glass.global_position = father.life._cup_home
	glass.global_rotation = Vector3.ZERO
	glass.collision_layer = 1
	glass.remove_meta("full")
	main.live.liquid = {}
	main.player.careful = 1.0
	main.player.hold_point.position = main.player.REST
	_full = {}


func _sways(delta: float) -> void:
	if _full.is_empty():
		return
	var pl: Node3D = main.player
	var k: float = main.GLASS_SIZE
	var turned: float = absf(wrapf(pl.rotation.y - _full.yaw, -PI, PI)) + absf(pl.camera.rotation.x - _full.pitch) * 0.6
	_full.yaw = pl.rotation.y
	_full.pitch = pl.camera.rotation.x
	_full.sway += minf(turned, 0.6) * 0.32
	if floori(pl._step_phase) != _full.step:
		_full.step = floori(pl._step_phase)
		_full.sway += 0.7 if pl.running else 0.36
		_full.dir = Vector2(randf_range(-0.6, 0.6), 1.0).normalized()
	_full.sway *= exp(-delta / 1.7)
	_full.a += delta * 8.0
	if _full.sway > 1.0 + 1.6 * (1.0 - _full.level): # (the emptier, the safer)
		_full.sway = 0.35
		_full.spilt += 1
		_full.level = maxf(_full.level - 0.13, 0.5)
		_spilled(_full.glass.global_position, _full.spilt)
	var top := 0.11 * k
	var y: float = top * (0.9 * _full.level)
	var r := lerpf(0.026, 0.034, y / top) * k
	main.live.liquid = {"node": _full.glass, "y": y, "r": r, "tilt": _full.dir * minf(_full.sway, 1.0) * sin(_full.a) * (top - top * 0.9) / r, "tint": main.WHISKY}


## (supper.gd knows what that costs)
func _spilled(_at: Vector3, _times: int) -> void:
	pass


## How long your echo stays (0: till you move). You may click at any moment, but a cinematic one has
## to be enough by itself: there the echo is gone again after a breath, and what is left is the scene.
func echo_stays() -> float:
	if not cinema.shut:
		return 0.0
	return 4.5 if _asked_for == "scan" else 1.5


var _asked_for := ""         # what the player is being asked to do now (_wait_event)


## How much of a click is yours (1: all of it; 0: there is none), and how much of it is smeared into the
## music (0..1). Only one thing in the world can take it away from you, and only once: her_song.gd.
func your_click() -> Vector2:
	return Vector2(1.0, 0.0)


## The world gets smaller, round one thing.
func _zoom(to := 75.0, seconds := 1.2) -> void:
	create_tween().tween_property(main.player.camera, "fov", to, seconds).set_trans(Tween.TRANS_SINE)


## Your face goes where they go, until...
func _after(p: Node3D, until: Callable, limit := 8.0) -> void:
	var t := 0.0
	while not until.call() and t < limit:
		_look(_head(p), 0.3)
		await _wait(0.24)
		t += 0.24


# --- What he smells of --------------------------------------------------------
# In the beginning it is all you notice. Everybody gets used to it, you too; and then he loses his
# temper, and it comes out of him as if it had been waiting.
var temper := 0.0            # 0: a quiet man .. 1: shouting
var smelt := 1.0             # 0: he is there, and nothing gives him away


# When you meet him it is only his breath. Then, chapter by chapter, it is on his shirt, and then it is him.
const BREATH := [0.6, 0.6, 0.6, 0.6, 0.62, 0.65, 0.7, 0.78, 0.88, 1.0, 1.0, 0.85]
const SKIN := [0.0, 0.0, 0.0, 0.0, 0.05, 0.12, 0.22, 0.34, 0.52, 0.8, 0.8, 0.6]
const ANGRY := {"f_glass": 0.55, "f_plate": 0.8, "f_no": 0.7, "f_made": 1.0, "f_two": 0.9, "f_foundyou": 1.0, "f_there": 0.8, "f_mara": 0.0}


func _reeks(delta: float) -> void:
	if father.act in ["pin", "fight", "lunge"]:
		temper = move_toward(temper, 1.0, delta * 2.5)
	else:
		temper = move_toward(temper, 0.0, delta * 0.11)
	var c := mini(main.chapter, BREATH.size() - 1)
	var hot := smoothstep(0.0, 1.0, temper)
	father.figure.foul = smelt * lerpf(BREATH[c], 1.5, hot)
	father.figure.reek = smelt * (SKIN[c] + 0.7 * hot * smoothstep(3.0, 8.0, c))


func _prop(name: String) -> Node3D:
	return main.house.find_child(name, true, false)


## Out of the world, until a scene wants it.
func _put_away(name: String) -> void:
	var n := _prop(name)
	if n == null:
		return
	if n.has_meta("holder"):
		n.get_meta("holder").who.let_go(n)
	if main.held == n:
		main.held = null
	if n.get_parent() != main.house and not n.has_meta("in_bag"):
		n.reparent(main.house, true)
	n.collision_layer = 1
	main.live.forget(n)
	n.global_transform = Transform3D(Basis(), Vector3(0, -30, 0))


## Up to your mouth, and it is gone.
func _in_your_mouth(thing: Node3D, seconds := 0.45) -> void:
	_sfx("cloth", thing.global_position, [], -6.0)
	await main.you.eats(thing, seconds)
	_put_away(thing.name)


## So many times round with it, and down (taste.gd). `shots`: pictures of it, [when (s), name].
func _you_eat(what: String, chews := 6, shots := [], strong := 1.0) -> void:
	var long: float = main.taste.eat(what, chews, 0.6, strong)
	var t := 0.0
	for s in shots:
		await _wait(s[0] - t)
		t = s[0]
		await _shot(s[1])
	await _wait(long - t)


## Through the air to there, in a curve, `high` over the straight way: that says how long it takes.
func _flies(thing: Node3D, to: Vector3, high := 0.4, turn := Vector3.ZERO) -> void:
	var from_at: Vector3 = thing.global_position
	var was: Vector3 = thing.rotation
	var tw := create_tween()
	tw.tween_method(func(k: float):
		thing.global_position = from_at.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
		thing.rotation = was.lerp(turn, k), 0.0, 1.0, Rhythm.leaps(high))
	await tw.finished
