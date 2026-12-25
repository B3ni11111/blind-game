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
##  9 The Knife            the front door, his hand, Ruth, the counter
## 10 The Rain             the garden again, and him in it. Years later
##
## Every chapter sets up everything it needs, so any of them can be started from (being
## caught starts the chapter again). `bot` plays it by itself for tests (--story=<folder>;
## --from=<scene> begins in the middle of a chapter).

const Blood := preload("res://scripts/blood.gd")


const F := 2.7


const NIGHT_ROUND := [
	[Vector3(11.0, 0.0, -1.0), 9.0],     # the kitchen
	[Vector3(7.0, 0.0, 0.0), 6.0],       # the hallway
	[Vector3(1.0, 0.0, 0.4), 7.0],       # the living room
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
var bot := false
var only := false          # tests: this chapter, then stop
var shots := ""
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
	var p: Node3D = {"father": father, "danny": danny, "ruth": ruth}.get(who)
	if p == null:
		return
	var at: Node3D = {"f_plate": ruth.head, "f_room": ruth.head, "f_hear": danny.head, "r_slipped": father.head, "r_leave": father.head,
		"r_eleven": danny.head, "d_toast": ruth.head, "r_toast": danny.head, "d_voices": ruth.head, "r_oranges": null, "r_chipmunk": danny.head,
		"f_water": ruth.head, "f_only": ruth.head, "d_notallowed": ruth.head, "r_onesong": danny.head, "r_dance": danny.head, "d_okay": null, "f_tree": null, "f_fetch": danny.head, "f_give": danny.head, "f_no": ruth.head, "r_no": null, "f_two": danny.head, "f_cold": ruth.head, "d_car": null, "d_dog": null, "r_what": danny.head, "d_shecan": ruth.head, "r_kid": danny.head,
		"f_shoes": null, "f_weather": null, "f_stairs": null, "d_me": null, "f_glass": null, "f_drop": danny.head, "f_short": danny.head, "f_school": ruth.head, "r_thatone": null,
		"d_mom": null, "d_count": null, "r_wake": null, "f_pipes": null}.get(id, main.player.camera)
	if on or p.watch == at: # (whoever has begun to look at someone else goes on doing that)
		p.watch = at if on else null
	p.life.speaking = on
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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _until(cond: Callable, limit := 60.0) -> void:
	var t := 0.0
	while not cond.call() and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()


func _shot(name: String) -> void:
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
	voice.quiet()
	hum.stop()
	_breathe()
	_fight.stop()
	_loud(breath, BREATH_DB)
	main.player.led = PackedVector3Array()
	main.player.careful = 1.0
	_put_down_the_glass()
	_carried.clear()
	main.prints = 0.0
	temper = 0.0
	smelt = 1.0
	for n in ["Axe", "Coin", "WoodBasket", "WoodPiece0", "WoodPiece1", "WoodPiece2", "WoodWhole", "DannysBag", "DannysNote", "WetCloth", "BakedApple", "Disc", "Sleeve"]:
		_put_away(n)
	main.fire.burn = 0.0
	if main.has_meta("trip") and main.get_meta("trip").on:
		main.get_meta("trip").end()
	main.player.camera.fov = 75.0
	main.fire.arm = null
	father.figure._mat.live.set_shader_parameter("rim", 0.0)
	ruth.hand_to = null
	main.power(true)
	_hold(false)
	main.set_tv(main.chapter in [2, 3])
	main.weather.reach = 30.0
	_away(main.mother)
	_close_all_doors()
	for p in main.people:
		_away(p)
	_drip_danny.on = false
	main.release_player()
	main.scanner.clear()
	main.scanner.set_loud(0.0)
	cinema.prompt("")


func _put(p: Node3D, at: Vector3, face: Vector3, act := "") -> void:
	p.nav_path = PackedVector3Array()
	p.waypoints.clear()
	p.global_position = at
	_face(p, face)
	p.act = act
	p._mix = 1.0
	p._fall = 0.0
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	p.foe = null
	p.partner = null
	p.hold_at = {}
	p.quick = 1.0
	p.backwards = false
	p.watch = null
	p.pace = 1.0
	p.step_scale = 1.0
	p.visible = true
	p.process_mode = Node.PROCESS_MODE_INHERIT
	if p.life:
		p.life.process_mode = Node.PROCESS_MODE_INHERIT


func _face(p: Node3D, at: Vector3) -> void:
	var to: Vector3 = at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


func _away(p: Node3D) -> void:
	p.nav_path = PackedVector3Array()
	p.act = ""
	p.global_position = Vector3(0, -40, 0)
	p.visible = false
	p.process_mode = Node.PROCESS_MODE_DISABLED
	if p.life:
		p.life.process_mode = Node.PROCESS_MODE_DISABLED


func _walk(p: Node3D, points: Array, pace := 1.0) -> void:
	p.act = ""
	p.pace = pace
	p.follow(PackedVector3Array(points))
	await _until(func(): return p.nav_path.is_empty(), 40.0)


## Turns your head toward something, gently: you heard it.
func _look(at: Vector3, seconds := 0.9) -> void:
	var pl: Node3D = main.player
	var to: Vector3 = at - pl.camera.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var y0: float = pl.rotation.y
	var p0: float = pl.camera.rotation.x
	var tw := create_tween()
	tw.tween_method(func(k: float):
		pl.rotation.y = lerp_angle(y0, yaw, k)
		pl.camera.rotation.x = lerpf(p0, pitch, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _head(p: Node3D) -> Vector3:
	return p.head.global_transform * Vector3(0, 0.07, -0.08)


func _hush(to: float, seconds := 1.0) -> void:
	create_tween().tween_property(main.sound_sight, "hush", to, maxf(seconds, 0.001))


func _dread(db: float, seconds := 2.0) -> void:
	create_tween().tween_property(dread, "volume_db", db, seconds)


func _sting(file: String, db := 0.0) -> void:
	once.stream = load("res://audio/%s.wav" % file)
	once.volume_db = db
	once.play()


## Something happens in the room (happen.gd): heard there, seen there, and it lights the place.
func _sfx(kind: String, at: Vector3, parts := [], db := 0.0) -> void:
	main.law.happen(kind, at, {"parts": parts, "db": db})


func _parts(names: Array) -> Array:
	return names.map(func(n): return main.house.find_child(n, true, false)).filter(func(n): return n != null)


## The chair someone sits on: what shows when it scrapes.
func _chair_at(at: Vector3) -> Array:
	var best: Node3D = null
	for n in main.house.find_children("ChairSeat*", "StaticBody3D", true, false):
		if best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = n
	return best.get_parent().get_children() if best else []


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


func _loud(p: AudioStreamPlayer3D, db: float) -> void:
	for s in main.sound_sight._sources:
		if s.player == p:
			s.base_db = db


func _close_all_doors() -> void:
	for d in main.house._doors.values():
		if d.get_meta("open"):
			main.house.toggle_door(d)


func live_touch(n: Node3D, seconds: float, only_top := false) -> void:
	main.live.touch(n, seconds, Color.WHITE, only_top)


# --- The bot: plays the game by itself so it can be tested --------------------------

## The test player presses the real keys: what it tests is what a player does.
func _press(k: Key) -> void:
	for down in [true, false]:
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
	var pl: Node3D = main.player
	if "--walk" in OS.get_cmdline_user_args():
		var here: Vector3 = pl.global_position
		if pl.seated or pl.frozen:
			print("NOTE: the player is held, and the bot wants to go to ", to.snappedf(0.01))
		else:
			var still := 0.0
			var t := 0.0
			var by: Node3D = null
			for p in NavigationServer3D.map_get_path(main.stalker._map, here, to, true):
				while Vector2(p.x - pl.global_position.x, p.z - pl.global_position.z).length() > 0.16 and t < 45.0 and still < 2.5:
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
			pl.autopilot = Vector3.ZERO
			if Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length() > 0.45:
				print("ERROR: the bot could not walk from ", here.snappedf(0.01), " to ", to.snappedf(0.01), ": it stopped at ", pl.global_position.snappedf(0.01), " by ", by.name if by else &"nothing")
			else:
				await _wait(0.3)
				return
	pl.global_position = to + Vector3(0, 0.05, 0)
	await _wait(0.3)


# --- Something full to the brim, in your hand -----------------------------------
# Every step makes it lean a little more, and so does every turn of your head. Stand still, and
# it settles. (Every frame: _sways.)
var _full := {}              # {glass, sway (1: over the rim), a, dir, yaw, pitch, step, spilt, level}


func _carry_full(glass: Node3D) -> void:
	var pl: Node3D = main.player
	glass.set_meta("full", true)
	glass.set_meta("carried", true)
	main.take(glass)
	pl.careful = 0.62
	_full = {"glass": glass, "sway": 0.3, "a": 0.0, "dir": Vector2(0.7, 0.7), "yaw": pl.rotation.y, "pitch": pl.camera.rotation.x,
		"step": floori(pl._step_phase), "spilt": 0, "level": 1.0}
	create_tween().tween_property(pl.hold_point, "position", Vector3(0.1, -0.24, -0.46), 0.5)


## The glass is where he always has it, and your hands are empty.
func _put_down_the_glass() -> void:
	var glass: Node3D = main.house.find_child("FatherGlass", true, false)
	if main.held == glass:
		main.held = null
		main.live.set_held(null)
		glass.reparent(main.house, true)
	glass.global_position = father.life._cup_home
	glass.global_rotation = Vector3.ZERO
	glass.collision_layer = 1
	glass.set_meta("carried", true)
	glass.remove_meta("full")
	main.live.liquid = {}
	main.player.careful = 1.0
	main.player.hold_point.position = Vector3(0.21, -0.19, -0.5)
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
	_full.glass.global_rotation = Vector3(0, pl.rotation.y, 0)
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


# --- Something in somebody's arms ----------------------------------------------
var _carried := {}           # a thing -> [who has it, how it hangs from their right hand, always seen?]


func _carry_things() -> void:
	for thing in _carried:
		var p: Node3D = _carried[thing][0]
		if _carried[thing][1] is String and _carried[thing][1] == "back": # a school bag
			thing.global_transform = Transform3D(Basis(Vector3.UP, p.rotation.y), p.shoulder_l.global_position.lerp(p.shoulder_r.global_position, 0.5) + p.global_basis.orthonormalized() * Vector3(0, -0.4, 0.17))
			if p.visible:
				main.live.touch(thing, 0.13, Color(0.32, 0.35, 0.42))
			continue
		if _carried[thing][1] is String: # a long handle, in both hands: the left one near its end
			var low: Vector3 = p.hand_l.global_position
			var up: Vector3 = (p.hand_r.global_position - low).normalized()
			var blade: Vector3 = up.cross(p.global_basis.x).normalized()
			thing.global_transform = Transform3D(Basis(blade, up, blade.cross(up)), low - up * 0.12)
			if thing.visible and p.visible:
				main.live.touch(thing, 0.13)
			continue
		thing.global_transform = Transform3D(Basis(Vector3.UP, p.rotation.y), p.hand_r.global_position + p.global_basis.orthonormalized() * _carried[thing][1])
		if _carried[thing].size() > 2 and p.visible: # (to be seen even when nothing sounds)
			main.live.touch(thing, 0.13, Color(0.45, 0.48, 0.55))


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


const REEK := [1.0, 1.0, 0.9, 0.62, 0.45, 0.3, 0.28, 0.25, 0.25, 0.25, 0.25, 0.25]
const ANGRY := {"f_glass": 0.55, "f_plate": 0.8, "f_no": 0.7, "f_made": 1.0, "f_two": 0.9, "f_foundyou": 1.0, "f_there": 0.8, "f_mara": 0.0}


func _reeks(delta: float) -> void:
	if father.act in ["pin", "fight", "lunge"]:
		temper = move_toward(temper, 1.0, delta * 2.5)
	else:
		temper = move_toward(temper, 0.0, delta * 0.11)
	father.figure.reek = smelt * lerpf(REEK[mini(main.chapter, REEK.size() - 1)], 1.5, smoothstep(0.0, 1.0, temper))


func _prop(name: String) -> Node3D:
	var n: Node3D = main.house.find_child(name, true, false)
	return n if n else main.player.find_child(name, true, false) # (it may be in your hand)


## Out of the world, until a scene wants it.
func _put_away(name: String) -> void:
	var n := _prop(name)
	if n == null:
		return
	if main.held == n:
		main.held = null
		main.live.set_held(null)
	if n.get_parent() != main.house:
		n.reparent(main.house, true)
	n.collision_layer = 1
	n.global_transform = Transform3D(Basis(), Vector3(0, -30, 0))


## Through the air to there, in a curve.
func _flies(thing: Node3D, to: Vector3, seconds: float, high := 0.4, turn := Vector3.ZERO) -> void:
	var from_at: Vector3 = thing.global_position
	var was: Vector3 = thing.rotation
	var tw := create_tween()
	tw.tween_method(func(k: float):
		thing.global_position = from_at.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
		thing.rotation = was.lerp(turn, k), 0.0, 1.0, seconds)
	await tw.finished
