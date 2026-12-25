extends Node
## The story, chapter by chapter (see rules.md; what each scene is for: docs/story.md). main.gd builds
## the world and calls `event()` when the player does something; these scripts move the people, the
## sound and the picture. One file per part, each extending the one before it, so that they all share
## what is here: stage (this: staging, waiting, the test bot) < school < guest < supper < records <
## night < knife < rain < story.gd (the order of the chapters, and what runs every frame).
##
##  0 The First Click      black, the narrator, your first click
##  1 School               find Danny in the noise, his bag in the dark storeroom, the knocks
##  2 The Guest            the garden in the rain, his father, the stairs that talk
##  3 Hide and Seek        the wardrobe
##  4 Supper               his glass, your click, the plate, the wall
##  5 Her Records          their mother's song, the needle, the telephone
##  6 The House at Night   the chair, the plan, the hollow board, his keys, his own click
##  7 The Knife            the front door, his hand, Ruth, the counter
##  8 The Rain             the garden again, and him in it. Years later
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
		"f_water": ruth.head, "f_only": ruth.head, "d_notallowed": ruth.head, "r_onesong": danny.head, "r_dance": danny.head, "d_hum": null, "d_okay": null, "r_thatone": null,
		"d_mom": null, "d_count": null, "r_wake": null, "f_pipes": null}.get(id, main.player.camera)
	if on or p.watch == at: # (whoever has begun to look at someone else goes on doing that)
		p.watch = at if on else null
	p.life.speaking = on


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


func live_touch(n: Node3D, seconds: float) -> void:
	main.live.touch(n, seconds)


# --- The bot: plays the game by itself so it can be tested --------------------------

func _bot_do(what: String) -> void:
	match what:
		"scan":
			main._do_scan()
		"hide":
			main.player.global_position = Vector3(3.45, 0.05, -1.6)
			_look(Vector3(3.45, 1.0, -2.65), 0.2)
			get_tree().create_timer(0.35, false).timeout.connect(main._toggle_grab)
		_:
			main._toggle_grab()


func _bot_go(to: Vector3) -> void:
	main.player.global_position = to + Vector3(0, 0.05, 0)
	await _wait(0.3)
