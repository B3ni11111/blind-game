extends Node
## The story, chapter by chapter (see rules.md). main.gd builds the world and calls `event()`
## when the player does something; this script moves the people, the sound and the picture.
##
##  0 prologue       black, the narrator, your first click
##  1 The Guest      the garden in the rain, Danny on the swing, the front door
##  2 Hide and Seek  afternoon: his father, the click, walking, hiding
##  3 Supper         at the table: you can only listen, look and click
##  4 The House at Night   find his keys while he hums; then the power goes, and the humming
##  5 The Knife      the front door, his hand, Ruth, the counter, the end
##
## What each scene is for: docs/story.md.
##
## Every chapter sets up everything it needs, so any of them can be started from (being
## caught starts the chapter again). `bot` plays it by itself for tests (--story=<folder>).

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


func begin(chapter: int) -> void:
	dread = _bed("res://audio/dread_loop.wav")
	tension = _bed("res://audio/tension_loop.wav")
	once = AudioStreamPlayer.new()
	once.bus = &"Music"
	add_child(once)
	_fight = _player_3d(4.0, 40.0)
	_fight.stream = main.Weather._loop("res://audio/struggle_loop.wav")
	_fight.volume_db = 5.0
	_fight.global_position = Vector3(-0.7, 1.0, 1.0)
	_fight_light = main.sound_sight.add_light(_fight, 5.0, 1.4)
	_fight_light.hushes = false
	_fight_light.reach = 30.0 # you can follow it back from the kitchen
	voice.speaking.connect(_someone_speaks)
	cinema._black.color.a = 1.0
	main.sound_sight.hush = 1.0
	_run(chapter)


## Whoever talks turns their face to whoever they talk to: you, unless it is one of these.
func _someone_speaks(who: String, id: String, on: bool) -> void:
	var p: Node3D = {"father": father, "danny": danny, "ruth": ruth}.get(who)
	if p == null:
		return
	var at: Node3D = {"f_plate": ruth.head, "f_room": ruth.head, "f_hear": danny.head, "r_slipped": father.head, "r_leave": father.head,
		"d_notallowed": ruth.head, "r_onesong": danny.head, "r_dance": danny.head, "d_hum": null, "d_okay": null, "r_thatone": null,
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


func _run(c: int) -> void:
	while c <= 5:
		main.checkpoint(c)
		_reset()
		print("story: chapter %d at t=%.1f" % [c, main._t])
		match c:
			0: await _prologue()
			1: await _the_guest()
			2: await _hide_and_seek()
			3: await _supper()
			4: await _at_night()
			5: await _the_knife()
		c += 1
		if only:
			get_tree().quit()
			return
	main.checkpoint(0)
	print("story: finished at t=%.1f" % main._t)
	if shots != "" and DisplayServer.get_name() != "headless":
		get_tree().quit()
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- What the player did ------------------------------------------------------

func event(what: String) -> void:
	_seen[what] = int(_seen.get(what, 0)) + 1
	if what != "scan":
		return
	if _night == "dark":
		_ambush_seen()
	# whoever is with you hears it. They know by now what it is, and still they look
	for p in [father, danny, ruth]:
		if p.visible and p.act in ["", "sit", "hand"] and p.global_position.distance_to(main.player.global_position) < 5.0 \
				and main.sound_sight.occlusion(p.head.global_position) > 0.6:
			p.glance(main.player.camera, randf_range(1.1, 1.9))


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
	main.set_tv(main.chapter <= 2)
	main.weather.reach = 30.0
	_close_all_doors()
	for p in [father, danny, ruth]:
		_away(p)
	_drip_danny.on = false
	main.release_player()
	main.scanner.clear()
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


func _face(p: Node3D, at: Vector3) -> void:
	var to: Vector3 = at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


func _away(p: Node3D) -> void:
	p.nav_path = PackedVector3Array()
	p.act = ""
	p.global_position = Vector3(0, -40, 0)
	p.visible = false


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


# --- 0. Prologue --------------------------------------------------------------

func _prologue() -> void:
	main.place_player(Vector3(13.1, F + 0.05, -1.5), Vector3(12.6, F, -4.0), true)
	await cinema.card("", "This story is about violence at home\nand a man who is feared by his children.", 3.6, 25)
	cinema.bars(true, 0.1)
	await _wait(0.8)
	await voice.say("n_dark")
	cinema._black.color.a = 0.0
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE")
	await _wait(0.8)
	_shot("00_first_click")
	await voice.say("n_clicked")
	cinema.prompt("MOUSE     LOOK AROUND")
	await _wait(5.0)
	cinema.prompt("")
	main.weather.thunder(0.5)
	await voice.say("n_danny")
	await cinema.black(1.0, 1.4)


# --- 1. The guest -------------------------------------------------------------
# Who wants what:
#   Danny       has sat on that swing in the rain for an hour. It is better than inside, and when
#               there is a guest, his father is nice.
#   you         have never been asked to stay the night before.

const Outside := preload("res://scripts/house_outside.gd")
var _swing_k := 0.0        # how hard he swings (0..1)
var _on_swing := false

func _the_guest() -> void:
	if from in ["records", "song"]:
		await _ruths_records()
		return
	main.scanner.clear()
	main.place_player(Vector3(-2.0, 0.05, 12.7), Vector3(-2.0, 0, 5.0), true)
	_put(danny, Outside.SWING - Vector3(0, Outside.ROPE + 0.4, 0), Vector3(20, 0, 9.2), "swing")
	danny.foot_sound = "step_out"
	_on_swing = true
	_swing_k = 1.0
	main.weather.reach = 0.0
	await cinema.card("ONE", "THE GUEST", 1.8)
	cinema.bars(true, 0.1)
	_hush(0.0, 4.0) # first you only hear it
	await cinema.black(0.0, 0.5)
	await _wait(2.2)
	create_tween().tween_property(main.weather, "reach", 22.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(1.0)
	voice.say("n_rain") # and then it draws, from your feet outward: the path, the car, the tree, the house
	await _wait(8.0)
	await _shot("10_the_rain_draws")
	main.release_player()
	cinema.bars(false)
	cinema.prompt("W A S D     WALK TO THE HOUSE")
	if bot:
		_bot_go(Vector3(-2.0, 0, 9.6))
	await _until(func(): return main.player.global_position.z < 10.4, 45.0)
	cinema.prompt("")
	# he has heard you. He jumps off, and runs to you
	await _look(danny.global_position + Vector3(0, 1.0, 0), 0.8)
	await _shot("11_danny_on_the_swing")
	_on_swing = false
	danny.rotation.x = 0.0
	danny.act = ""
	danny.hold_at = {}
	danny.global_position = Vector3(-4.85, 0, 9.2)
	_sfx("step_out", danny.global_position, [], 5.0)
	danny.watch = main.player.camera
	var here: Vector3 = main.player.global_position
	await _walk(danny, [Vector3(-4.0, 0, here.z - 0.8), Vector3(here.x - 0.75, 0, here.z - 0.75)], 2.3)
	_face(danny, here)
	_look(_head(danny), 0.6)
	await voice.say("d_came")
	await _shot("12_you_came")
	# nobody answers. Somewhere behind the house a man is humming, and Danny knows what that means
	await _wait(0.8)
	_walk(danny, [Vector3(-2.0, 0, 6.2), Vector3(-2.0, 0, 3.75)], 1.5)
	await _until(func(): return danny.nav_path.is_empty(), 9.0)
	_face(danny, Vector3(-2.0, 0, 3.0))
	await _wait(0.3)
	if not main.front_door.get_meta("open"):
		main.house.toggle_door(main.front_door)
	live_touch(main.front_door, 2.5)
	cinema.prompt("GO IN")
	await _wait(0.7)
	_walk(danny, [Vector3(-1.75, 0, 2.6), Vector3(-1.2, 0, 1.2)], 1.2)
	if bot:
		_bot_go(Vector3(-2.0, 0, 5.0))
		await _wait(0.6)
		await _shot("13_the_open_door")
		_bot_go(Vector3(-2.0, 0, 2.0))
	await _until(func(): return main.player.global_position.z < 2.4, 60.0)
	cinema.prompt("")
	main.house.toggle_door(main.front_door)
	await _wait(1.6)
	await cinema.black(1.0, 1.0)
	danny.foot_sound = "step_wet"
	await _ruths_records()


# Ruth's records. Who wants what:
#   Ruth         wants to give this girl something. There is one thing in the house that is worth
#                giving, she has not dared to touch it since their mother went, and he is busy.
#   Danny        wants to hear it as much as she does. He is the one who listens for the humming,
#                and for the length of one song he forgets to.
#   their father hears his wife's voice through two walls.
const BY_THE_RECORDS := Vector3(-2.15, 0.05, -1.98)
var _spines: Array = []          # the records in their row: [x, the record]
var _spine := -1                 # the one under your finger
var _take := false               # (the bot: E)

func _ruths_records() -> void:
	main.scanner.clear()
	main.set_tv(false)
	main.place_player(Vector3(-1.9, 0.05, 2.1), Vector3(-0.8, 0, 0.0), true)
	_put(danny, Vector3(-2.7, 0, 1.6), Vector3(-1.0, 0, 0.3))
	_put(ruth, Vector3(2.6, 0, 0.35), Vector3(-1.5, 0, 1.4))
	_put(father, Vector3(5.4, 0, -2.75), Vector3(5.4, 0, -3.6))
	_drip_danny.on = true
	_hush(0.0, 2.0)
	hum.play()
	if from == "song":
		danny.global_position = Vector3(-0.35, 0, -0.9)
		ruth.global_position = Vector3(-1.12, 0, -2.15)
		main.place_player(BY_THE_RECORDS, Vector3(-2.15, 0, -3), true, 0.98)
		cinema.black(0.0, 0.3)
		main.song.hue = 0.58
		main.song.play()
		await _the_needle()
		return
	cinema.bars(true, 0.1)
	_sfx("door_close", Vector3(-2, 1, 3.0), [main.front_door], 4.0)
	await cinema.black(0.0, 1.4)
	await _look(danny.global_position + Vector3(0, 0.55, 0), 1.4) # inside, it is his clothes that rain
	if shots != "":
		await _until(func(): return main.weather._falling.any(func(f): return f.from.distance_to(danny.global_position) < 1.0 and f.t > f.time * 0.7), 5.0)
		await _shot("14_dripping")
	await _wait(1.8)
	_walk(ruth, [Vector3(0.2, 0, 0.75), Vector3(-0.95, 0, 1.0)], 0.95)
	await _look(Vector3(0.4, 1.25, 0.7), 1.0)
	await _until(func(): return ruth.nav_path.is_empty(), 6.0)
	_face(ruth, main.player.global_position)
	_look(_head(ruth), 0.6)
	await voice.say("r_soaked")
	_face(danny, main.player.global_position)
	await voice.say("d_ruth")
	await voice.say("r_finally")
	await _shot("15_ruth")
	# the humming is what everybody in this house listens for, all the time
	await _look(Vector3(5.4, 1.2, -0.7), 1.2)
	danny.life.act_out([{"t": 0.4, "look": Vector3(-0.1, -0.5, 0), "lean": 0.1}])
	await voice.say("d_hum")
	await _wait(1.2)
	_look(_head(ruth), 0.9)
	await voice.say("r_comehere")
	# she takes you by the hand
	main.scanner.feel(ruth, ruth.hand_r.global_position, 3.4)
	main.player.led_speed = 0.95
	main.player.led = PackedVector3Array([Vector3(-0.95, 0, 0.95), Vector3(-0.95, 0, -1.2), BY_THE_RECORDS])
	_walk(danny, [Vector3(-2.75, 0, -0.9 + 2.3), Vector3(-0.75, 0, 1.3), Vector3(-0.35, 0, -0.9)], 0.9)
	_walk(ruth, [Vector3(-0.4, 0, 0.6), Vector3(-0.5, 0, -1.4), Vector3(-1.12, 0, -2.15)], 1.02)
	await _until(func(): return main.player.led.is_empty(), 9.0)
	main.player.seated = true
	_face(ruth, Vector3(-2.0, 0, -2.5))
	_look(Vector3(-2.15, 0.52, main.house.RECORDS_Z), 1.3)
	create_tween().tween_property(main.player, "eye_height", 0.98, 1.1).set_trans(Tween.TRANS_SINE)
	await _wait(1.0)
	voice.say("r_moms")
	cinema.bars(false)
	var record: StaticBody3D = await _choose_a_record()
	await _play_it(record)
	await _the_needle()


## You run your finger along their backs: each one you touch shows, in the colour that is in it.
func _choose_a_record() -> StaticBody3D:
	_spines.clear()
	for r in main.house.find_children("Record*", "StaticBody3D", true, false):
		if r.has_meta("record"):
			_spines.append([r.global_position.x, r])
	_spines.sort_custom(func(a, b): return a[0] < b[0])
	cinema.prompt("MOUSE     RUN YOUR HAND ALONG THEM")
	_spine = -1
	_take = false
	var felt := {}
	var t := 0.0
	var asked := false
	var shot := false
	while true:
		await get_tree().process_frame
		t += get_process_delta_time()
		if bot: # its hand goes there and back
			var at := Vector3(-2.15 + 0.62 * sin(t * 0.9), 0.5, main.house.RECORDS_Z)
			main.player.look_at(Vector3(at.x, main.player.global_position.y, at.z), Vector3.UP)
			main.player.camera.rotation.x = -0.58
			_take = t > 5.4
			if t > 2.6 and not shot:
				shot = true
				await _shot("16_the_records")
		var i := _under_your_finger()
		if i >= 0 and i != _spine:
			var way := 1 if i > _spine else -1
			for k in range(_spine + way if _spine >= 0 else i, i + way, way):
				_feel_spine(k, 0.75 - 0.05 * absi(i - k), felt.size() < 400 and absi(i - k) < 3)
				felt[k] = true
			_spine = i
		if felt.size() >= 9 and not asked:
			asked = true
			cinema.prompt("E     TAKE THIS ONE")
		if asked and _spine >= 0 and (_take or Input.is_physical_key_pressed(KEY_E)):
			break
		if t > 40.0 and not asked: # (whoever does not look for the row is handed one)
			_spine = _spines.size() / 2
			break
	cinema.prompt("")
	return _spines[_spine][1]


func _under_your_finger() -> int:
	var cam: Camera3D = main.player.camera
	var ahead := -cam.global_basis.z
	if ahead.z > -0.1:
		return -1
	var at: Vector3 = cam.global_position + ahead * ((main.house.RECORDS_Z - cam.global_position.z) / ahead.z)
	if at.y < 0.12 or at.y > 0.86 or at.x < _spines[0][0] - 0.1 or at.x > _spines[-1][0] + 0.1:
		return -1
	var best := 0
	for i in _spines.size():
		if absf(_spines[i][0] - at.x) < absf(_spines[best][0] - at.x):
			best = i
	return best


func _hue_of(i: int) -> float: # along the row they go round from the cold side to the warm
	return 0.5 + 0.55 * float(i) / maxf(_spines.size() - 1, 1.0)


func _feel_spine(i: int, seconds: float, heard: bool) -> void:
	var r: StaticBody3D = _spines[i][1]
	main.live.touch(r, maxf(seconds, 0.3), Color.from_hsv(fposmod(_hue_of(i), 1.0), 0.62, 1.0))
	main.scanner.add_touch(Vector3(r.global_position.x, 0.5, main.house.RECORDS_Z), 0.17, 0.6)
	if heard:
		_sfx("flick", r.global_position + Vector3(0, 0, 0.16), [], randf_range(-3.0, 2.0))


## Whichever you take, it is that one. Out of its sleeve, onto the plate, and the needle comes down.
func _play_it(record: StaticBody3D) -> void:
	var sleeve: Node3D = main.house.find_child("Sleeve", true, false)
	var disc: Node3D = main.house.find_child("Disc", true, false)
	var arm: Node3D = main.house.find_child("ToneArm", true, false)
	var tint := Color.from_hsv(fposmod(_hue_of(_spine), 1.0), 0.5, 1.0)
	main.song.hue = _hue_of(_spine)
	sleeve.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), record.global_position)
	record.global_position.y = -30.0
	_sfx("sleeve", sleeve.global_position, [sleeve], 3.0)
	main.live.touch(sleeve, 5.2, tint)
	var tw := create_tween()
	tw.tween_property(sleeve, "global_position", sleeve.global_position + Vector3(0, 0.03, 0.34), 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sleeve, "global_transform", Transform3D(Basis(Vector3.UP, 0.25), Vector3(lerpf(sleeve.global_position.x, -2.0, 0.6), 0.84, -2.42)), 1.0).set_trans(Tween.TRANS_SINE)
	_look(Vector3(-1.95, 0.8, -2.45), 1.6)
	await _wait(2.1)
	await _shot("17_that_one")
	ruth.hold_at = {true: sleeve.global_position + Vector3(0.17, 0.0, 0.0), false: sleeve.global_position + Vector3(0.1, -0.16, 0.02)}
	await _wait(0.8)
	await voice.say("r_thatone")
	await _wait(0.5)
	await _look(_head(ruth), 0.8)
	await voice.say("r_booth")
	_face(danny, ruth.global_position)
	await voice.say("d_notallowed")
	await _wait(0.4)
	await voice.say("r_onesong")
	# out of the sleeve
	_look(main.house.DISC_AT + Vector3(-0.1, 0.0, 0), 1.0)
	disc.global_transform = Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(), sleeve.global_position)
	_sfx("sleeve", disc.global_position, [disc, sleeve], 5.0)
	ruth.hold_at[true] = disc.global_position + Vector3(0.16, 0, 0.02)
	tw = create_tween()
	tw.tween_property(disc, "global_position", disc.global_position + Vector3(0.2, 0.2, 0.05), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(disc, "global_transform", Transform3D(Basis(), main.house.DISC_AT + Vector3(0, 0.005, 0)), 1.0).set_trans(Tween.TRANS_SINE)
	main.live.touch(disc, 2.6)
	for i in 9:
		await _wait(0.18)
		ruth.hold_at[true] = disc.global_position + Vector3(0.13, 0.03, 0.06)
	create_tween().tween_property(sleeve, "global_transform", Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, PI / 2), Vector3(-2.45, 0.775, -2.84)), 0.9)
	ruth.hold_at = {true: arm.to_global(Vector3(0.02, 0.05, 0.22))}
	main.live.touch(arm, 2.6)
	await _wait(0.8)
	tw = create_tween()
	tw.tween_property(arm, "rotation:y", -0.62, 0.9).set_trans(Tween.TRANS_SINE)
	for i in 5:
		await _wait(0.18)
		ruth.hold_at[true] = arm.to_global(Vector3(0.02, 0.05, 0.22))
	_sfx("needle_down", main.song.global_position, [arm.get_child(1)], 4.0)
	main.song.play()
	ruth.hold_at = {}
	await _wait(0.8)


## One song. Then the needle.
func _the_needle() -> void:
	await _wait(2.4)
	await _shot("18_the_first_notes")
	await voice.say("n_colour")
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 1.6).set_trans(Tween.TRANS_SINE)
	danny.watch = ruth.head
	_walk(ruth, [Vector3(-0.5, 0, -1.2), Vector3(-0.15, 0, 0.55)], 0.9)
	_walk(danny, [Vector3(-0.15, 0, 1.25)], 0.9)
	main.release_player()
	await _until(func(): return ruth.nav_path.is_empty(), 7.0)
	_face(ruth, danny.global_position)
	_face(danny, ruth.global_position)
	await voice.say("r_dance")
	for pair in [[ruth, danny], [danny, ruth]]:
		pair[0].partner = pair[1]
		pair[0].become("dance", 0.7)
	_dancing = 0.001
	if bot:
		_bot_go(Vector3(-1.9, 0, 2.2))
		await _look(Vector3(-0.3, 0.9, -0.6), 0.6)
	await _until(func(): return main.song.player.get_playback_position() > 20.0, 12.0)
	hum.stop() # nobody notices
	await _shot("19_colour")
	if bot:
		await _look(Vector3(-0.1, 1.0, 0.9), 0.4)
		await _shot("19b_dancing")
		await _bot_go(Vector3(0.7, 0, 2.3))
		await _look(Vector3(-1.9, 1.0, -2.8), 0.4)
		await _shot("19c_the_room")
	await _until(func(): return main.song.player.get_playback_position() > 28.5, 12.0)
	main.house.toggle_door(main.house.find_child("BathroomDoor", true, false))
	await _wait(1.3)
	_put(father, Vector3(5.45, 0, -0.75), Vector3(5.45, 0, 1))
	_walk(father, [Vector3(5.3, 0, -0.05), Vector3(4.25, 0, 0.0)], 0.8)
	await _wait(0.9)
	# Danny hears it first. He lets go of her
	_dancing = 0.0
	for p in [danny, ruth]:
		p.partner = null
		p.become("", 0.4)
	danny.watch = father.head
	main.player.frozen = true
	cinema.bars(true, 1.0)
	_look(Vector3(4.2, 1.5, 0.0), 1.1)
	await _wait(0.9)
	ruth.watch = father.head
	main.scanner.feel(danny, danny.hand_l.global_position, 1.6) # and pulls you out of the way
	main.player.led_speed = 1.5
	main.player.led = PackedVector3Array([Vector3(-0.9, 0, 1.6)])
	_walk(danny, [Vector3(-0.3, 0, 1.95)], 1.5)
	main.song.shadow = father
	main.song.shadow_r = 1.0
	await _until(func(): return father.nav_path.is_empty(), 6.0)
	_face(father, main.song.global_position)
	father.act = "still" # he listens to her
	_look(_head(father), 0.8)
	await _wait(2.6)
	await _shot("20_he_listens")
	_walk(father, [Vector3(1.9, 0, 0.0), Vector3(-0.35, 0, -0.9), Vector3(-1.45, 0, -2.2)], 0.72)
	create_tween().tween_property(main.song, "shadow_r", 2.3, 8.0) # and where he walks, it goes out
	_walk(ruth, [Vector3(0.55, 0, 0.6)], 0.8) # she gives way
	var seen := false
	while not father.nav_path.is_empty(): # nobody moves but their eyes
		_look(_head(father), 0.3)
		await _wait(0.3)
		if not seen and father.global_position.x < 0.6:
			seen = true
			await _shot("21_where_he_walks")
	_face(father, main.song.global_position)
	father.hold_at = {true: main.house.DISC_AT + Vector3(0.12, 0.08, 0.08)}
	await _look(main.house.DISC_AT + Vector3(0, 0.2, 0), 0.7)
	await _wait(0.9)
	await _shot("21b_his_hand")
	_sfx("needle_off", main.song.global_position, [], 2.0)
	main.song.tear_off()
	_hush(0.93, 0.12)
	father.hold_at = {}
	create_tween().tween_property(main.house.find_child("ToneArm", true, false), "rotation:y", 0.0, 0.25)
	await _wait(3.4)
	# and then his steps, in the dark, coming up to you
	_look(Vector3(-0.95, 1.3, 0.3), 1.0)
	await _walk(father, [Vector3(-0.85, 0, -1.3), Vector3(-0.95, 0, 0.5)], 0.6)
	_face(father, main.player.global_position)
	await _wait(0.5)
	_one_breath()
	_look(_head(father), 0.9)
	await _wait(2.0)
	voice.say("f_famous")
	await _wait(1.5)
	await _shot("22_the_famous_mara")
	await _wait(2.2)
	_hush(0.4, 2.0)
	_look(father.knee_r.global_position, 1.2)
	await voice.say("f_leg")
	await _wait(0.7)
	_face(father, ruth.global_position)
	await _look(_head(father), 0.8)
	await voice.say("f_room")
	await _wait(1.9) # that was all he said
	_walk(ruth, [Vector3(1.9, 0, 0.45), Vector3(4.6, 0, 0.3), Vector3(10.6, 0, 0.0), Vector3(11.4, 0, 1.0)], 1.0)
	# the record goes with him
	await _walk(father, [Vector3(-0.85, 0, -1.3), Vector3(-1.45, 0, -2.2)], 0.8)
	_face(father, main.song.global_position)
	await _wait(0.3)
	var sleeve: Node3D = main.house.find_child("Sleeve", true, false)
	var disc: Node3D = main.house.find_child("Disc", true, false)
	_sfx("sleeve", disc.global_position, [sleeve, disc], 5.0)
	await _wait(0.9)
	for part in [sleeve, disc]:
		part.global_position.y = -30.0
	main.player.led_speed = 0.7
	main.player.led = PackedVector3Array([Vector3(0.1, 0, 1.5)]) # (you both make room)
	_walk(danny, [Vector3(0.6, 0, 1.75)], 0.8)
	_walk(father, [Vector3(-0.7, 0, -1.0), Vector3(-0.95, 0, 1.0), Vector3(-1.75, 0, 2.45)], 0.85)
	while not father.nav_path.is_empty():
		_look(_head(father), 0.3)
		await _wait(0.3)
	_face(father, main.front_door.global_position)
	_sfx("keys_jingle", father.hand_r.global_position)
	await _wait(0.8)
	for i in 2: # twice
		_sfx("unlock", main.front_door.global_position + Vector3(0.35, 0, 0), [main.front_door], 1.0 + 2.0 * i)
		await _wait(0.75)
	await _shot("23_twice")
	await _wait(0.7)
	hum.play() # and he goes back to his tap, with the tune in his mouth
	_walk(father, [Vector3(-0.4, 0, 0.7), Vector3(1.9, 0, 0.1), Vector3(4.6, 0, 0.0), Vector3(9.6, 0, 0.0)], 0.95)
	await _until(func(): return father.global_position.x > 2.2, 9.0)
	_look(_head(danny), 0.9)
	await voice.say("d_okay")
	await _wait(1.6)
	await cinema.black(1.0, 1.6)
	main.player.frozen = false
	for i in _spines.size(): # (the gap in the row is his doing now)
		if _spines[i][1].global_position.y < -10.0:
			_spines[i][1].global_position.y = -30.0


var _dancing := 0.0              # how long they have been turning round each other (0: they are not)

func _dances(delta: float) -> void:
	if _dancing <= 0.0:
		return
	_dancing += delta
	var a := 0.4 * _dancing * smoothstep(0.0, 2.0, _dancing)
	var mid := Vector3(-0.15, 0, 0.9)
	for k in [0, 1]:
		var p: Node3D = [danny, ruth][k]
		var to := Vector3(sin(a + PI * k), 0, cos(a + PI * k)) * 0.36
		p.global_position = p.global_position.lerp(mid + to, minf(1.0, delta * 5.0))
		_face(p, mid)
		if fmod(_dancing + 0.35 * k, 1.21) < delta: # their feet, on the beat
			main.law.happen("step_soft" if k == 1 else "step_wet", p.global_position, {"db": -2.0, "ring": "soft"})


## The empty swing goes on for a while. (Every frame.)
func _swings(delta: float) -> void:
	var hang: Node3D = main.house.find_child("Swing", true, false) if _hang == null else _hang
	_hang = hang
	if not _on_swing:
		_swing_k = move_toward(_swing_k, 0.0, delta * 0.12)
	if _swing_k <= 0.0:
		return
	var before := hang.rotation.z
	_swing_t += delta
	hang.rotation.z = 0.2 * _swing_k * sin(_swing_t * 2.15)
	if signf(before) != signf(hang.rotation.z) and main.weather.outside > 0.2: # it creaks as it goes through the middle
		_sfx("swing", hang.global_position, hang.get_children(), linear_to_db(maxf(_swing_k, 0.05)) - 6.0)
	if _on_swing:
		danny.global_position = hang.to_global(Vector3(0, -Outside.ROPE - 0.42, 0))
		danny.rotation.x = -hang.rotation.z
		for right in [true, false]: # (he faces along x: his right hand is on the rope further from the house)
			danny.hold_at[right] = hang.to_global(Vector3(0.0, 0.78 - Outside.ROPE, 0.22 if right else -0.22))

var _hang: Node3D = null
var _swing_t := 0.0


# --- 2. Hide and Seek ---------------------------------------------------------

func _hide_and_seek() -> void:
	main.scanner.clear()
	main.place_player(Vector3(-0.85, 0.05, 2.0), Vector3(-1.4, 0, 0.9), true)
	_put(danny, Vector3(-1.45, 0, 1.0), Vector3(-0.85, 0, 2.0))
	_put(father, Vector3(11.4, 0, -1.0), Vector3(11.4, 0, -2.4)) # he cooks, and hums
	_drip_danny.on = true
	_hush(0.0, 2.5)
	hum.play()
	await cinema.card("TWO", "HIDE AND SEEK", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.6)
	await _wait(1.6) # he hums in the kitchen: it is a good day after all
	_face(danny, main.player.global_position)
	cinema.bars(false)
	await _look(_head(danny))
	await voice.say("d_thing")
	danny.step_scale = 0.0 # he creeps: nothing to hear, nothing to see
	await _walk(danny, [Vector3(-0.2, 0, 1.1), Vector3(0.45, 0, 0.5)], 1.0)
	danny.step_scale = 1.0
	_face(danny, main.player.global_position)
	main.scanner.clear()
	await _wait_event("scan", "SPACE     CLICK, AND FIND HIM")
	var facing := func() -> bool:
		var to: Vector3 = (_head(danny) - main.player.camera.global_position).normalized()
		return to.dot(-main.player.camera.global_transform.basis.z) > 0.965
	if bot:
		_look(_head(danny))
	await _until(facing, 9.0)
	await _wait(0.5)
	await _shot("13_found_danny")
	await voice.say("d_hide")
	main.release_player()
	may_use = true
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(2.75, 0, -1.6)], 1.3)
	cinema.prompt("W A S D     WALK")
	var knock := func():
		if danny.nav_path.is_empty(): # he knocks on it: if you can hear it, you can see it
			_face(danny, Vector3(3.45, 0, -2.65))
			for i in 3:
				get_tree().create_timer(i * 0.28, false).timeout.connect(func():
					_sfx("knock", Vector3(3.2, 1.1, -2.3), _parts(["Wardrobe"]), -5.0))
	var from: Vector3 = main.player.global_position
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if from.distance_to(main.player.global_position) > 0.5 and not _seen.has("hide"):
			cinema.prompt("E     HIDE IN THE WARDROBE"))
	await _wait_event("hide", "", 4.0, knock)
	may_leave_hide = false
	await _wait(0.8)
	_shot("14_in_the_wardrobe")
	# Danny goes to count against the far wall
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(0.3, 0, 1.0), Vector3(-0.6, 0, 2.2)], 1.3)
	await _wait(3.2)
	voice.say("d_count")
	await _wait(4.2)
	_hush(0.92, 4.0)
	_dread(-17.0, 4.0)
	await _wait(2.6)
	# the counting stops: his father is standing in the doorway. Danny does not have to be told
	_put(father, Vector3(6.6, 0, 0), Vector3(3, 0, 0))
	await _walk(father, [Vector3(4.55, 0, -0.1)], 0.8)
	await _wait(0.9)
	danny.watch = null
	_drip_danny.on = false
	_walk(danny, [Vector3(1.6, 0, 1.3), Vector3(3.5, 0, 0.45), Vector3(4.6, 0, 0.45), Vector3(9.0, 0, 0.1), Vector3(11.0, 0, -0.6)], 1.7)
	await _wait(3.4)
	_dread(-14.0, 3.0)
	await _walk(father, [Vector3(3.6, 0, -0.1), Vector3(3.05, 0, -0.6), Vector3(3.4, 0, -1.62)], 0.62)
	_face(father, Vector3(3.45, 0, -2.65))
	father.act = "still"
	_breathe(Vector2(3.6, 4.6), 1.0)
	_look(_head(father), 1.2)
	await _wait(1.0)
	await _shot("15_outside_the_wardrobe")
	await _wait(3.4)
	_sting("sting_soft", -3.0)
	await voice.say("f_found")
	_breathe()
	_dread(-60.0, 1.5)
	await cinema.black(1.0, 0.9)
	_away(danny)
	main.force_out_of_hiding()


# --- 3. Supper ----------------------------------------------------------------
# Who wants what (rules.md, "People act for a reason"):
#   the father  is the good host, and the table is his. He does not get up: people come to him.
#   Danny       wants supper to be over without trouble. He eats, and looks at nothing but his plate.
#   Ruth        watches him all evening. She may not say no to him, so she needs an accident, and
#               she waits with it until you really are on your way to him.
#   you         are a polite guest. When a grown man calls you, you go.

func _supper() -> void:
	if from == "phone":
		await _the_telephone()
		return
	main.place_player(Vector3(1.05, 0.02, -0.62), Vector3(1.05, 0, -2.2), true, 1.06)
	_put(father, Vector3(1.05, 0, -2.2), Vector3(1.05, 0, 0), "sit")
	_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
	_put(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0), "sit")
	main.scanner.clear()
	_hush(0.3, 2.0)
	await cinema.card("THREE", "SUPPER", 1.6)
	cinema.bars(true, 0.1)
	main.player.camera.rotation.x = -0.42
	await cinema.black(0.0, 2.0)
	await _wait(5.0) # forks, a knife, his mouth: the table draws itself, a touch at a time
	await _shot("20_supper_plates")
	_look(_head(father), 1.6)
	await voice.say("f_eat")
	await _wait(3.2)
	await _shot("20b_he_eats")
	_look((_head(father) + _head(danny)) * 0.5, 1.4)
	if bot:
		main._do_scan()
	await _wait(1.6)
	await _shot("21_supper_people")
	await _wait(1.0)
	_look(_head(father), 1.2)
	ruth.watch = father.head # she knows where this is going before he has said it
	await voice.say("f_chair")
	await _wait(0.5)
	await _look(_head(danny), 0.9)
	await voice.say("d_mom")
	# he should not have said that. He and Ruth stop. Their father does not: he finishes his mouthful
	danny.life.hold = true
	ruth.life.hold = true
	_hush(0.8, 0.6)
	await _wait(1.2)
	father.life.act_out([{"t": 1.6, "chew": true, "mouth": 0.2}] + father.life._drink(3.0, "slurp", 1.1))
	_look(_head(father), 1.2)
	await _wait(4.9)
	_sfx("burp", father.figure.mouth)
	for i in 5:
		father.figure.breathe_out(1.0)
		await _wait(0.09)
	await _wait(0.7)
	await voice.say("f_hear") # (this one is for his children)
	danny.life.hold = false # so they eat
	ruth.life.hold = false
	await _shot("21b_he_hears_everything")
	await _wait(3.4)
	_hold(true) # and then he says your name
	father.life.act_out([{"t": 0.4, "r": father.life._side(0.13, -0.02, 0.02), "hit": ["fork", 3.0]},
		{"t": 0.9, "r": father.life._side(0.2, 0.06, 0.06), "l": father.life._side(-0.16, 0.1, 0.06), "lean": 0.25}])
	_hush(1.0, 0.5)
	_dread(-15.0, 3.0)
	_breathe(Vector2(9.0, 13.0), 1.0)
	await voice.say("f_come")
	await _wait(1.6)
	await voice.say("n_table")
	await _called()
	# --- you go to him
	cinema.prompt("")
	var mine := _chair_at(main.player.global_position)
	_sfx("chair_scrape", main.player.global_position + Vector3(0, 0.3, 0), mine)
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.7)
	father.watch = main.player.camera
	create_tween().tween_property(father, "rotation:y", father.rotation.y - 0.7, 1.6).set_trans(Tween.TRANS_SINE) # he turns on his chair, to you
	await _wait(1.0)
	_look(_head(father), 1.0)
	main.player.led_speed = 0.55
	main.player.led = PackedVector3Array([Vector3(0.52, 0, -0.42), Vector3(0.16, 0, -0.85), Vector3(0.14, 0, -1.45)])
	await _wait(0.5)
	_sting("riser", -9.0)
	_look(_head(father), 1.2)
	await _wait(1.3)
	_look(_head(father), 1.0)
	_shot("21d_on_your_way_to_him")
	await _wait(1.0)
	# now, before you get there. Ruth's hand comes out of her lap, and her plate goes over the edge
	var plate: Node3D = main.house.find_child("RuthPlate", true, false)
	ruth.life.act_out([{"t": 0.12, "l": plate.global_position + Vector3(-0.1, 0.03, 0.0)}, {"t": 0.34, "l": Vector3(2.32, 0.82, -1.76)}, {"t": 0.5, "l": "free", "r": "free"}])
	await _wait(0.12)
	_sfx("scrape", plate.global_position, [plate], 8.0)
	_look(Vector3(2.35, 0.6, -1.8), 0.4)
	_push_off(plate, Vector3(2.42, plate.global_position.y, -1.76), 0.34)
	await _wait(0.34)
	once.stop()
	_breathe()
	_dread(-60.0, 0.1)
	await _until(func(): return not plate.visible, 2.0)
	danny.life.flinch()
	await _wait(0.12)
	await _shot("22_plate")
	await _wait(0.75)
	voice.say("r_slipped") # quickly: it has to have been an accident
	ruth.act = ""
	ruth.global_position = Vector3(2.0, 0, -2.42)
	_look(_head(ruth), 0.7)
	await _wait(1.9)
	# he knows. He heard it slide
	father.watch = ruth.head
	_look(_head(father), 0.9)
	_one_breath()
	await _wait(1.1)
	await voice.say("f_plate")
	await _shot("23_he_knows")
	_sfx("chair_scrape", father.global_position + Vector3(0, 0.3, 0), _chair_at(father.global_position), 3.0)
	father.act = ""
	father.global_position = Vector3(1.05, 0, -2.36)
	_face(father, Vector3(1.6, 0, -1.4))
	father.life.act_out([{"t": 0.7, "r": Vector3(0.86, 0.82, -1.76), "l": Vector3(1.3, 0.82, -1.7), "lean": 0.85, "hit": ["creak", 3.0, "floor"]}])
	father.watch = ruth.head
	_hush(0.55, 2.5)
	# Danny has a plate of his own to look at. He eats: nothing has happened
	danny.life.hold = false
	# and Ruth keeps the table between her and him, all the way round to you
	_walk(ruth, [Vector3(2.62, 0, -2.2), Vector3(2.74, 0, -1.3), Vector3(2.45, 0, -0.24), Vector3(0.75, 0, -0.12), Vector3(0.2, 0, -0.62), Vector3(0.12, 0, -0.86)], 1.75)
	await _wait(1.5)
	_look(_head(father), 0.8)
	await _until(func(): return ruth.nav_path.is_empty(), 5.0)
	_face(ruth, main.player.global_position)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 5.0) # her hand, round yours
	_sfx("cloth", main.player.global_position + Vector3(0, 0.8, 0), [], 3.0)
	_look(_head(ruth), 0.5)
	await _wait(0.3)
	await _shot("24_her_hand")
	await voice.say("r_broom")
	ruth.hand_to = main.player
	_walk(ruth, [Vector3(0.1, 0, -0.3), Vector3(0.7, 0, 0.12), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(5.2, 0, 0.0)], 1.25)
	await _wait(0.55)
	main.player.led_speed = 1.35
	main.player.led = PackedVector3Array([Vector3(0.1, 0, -0.5), Vector3(0.6, 0, 0.08), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(4.6, 0, 0.0)])
	_look(Vector3(3.6, 1.0, 0.1), 0.9)
	await _wait(1.7)
	await _look(_head(father), 0.8) # you look back
	await _shot("25_looking_back")
	await _wait(0.9)
	cinema._black.color.a = 1.0
	main.player.led = PackedVector3Array()
	ruth.hand_to = null
	_breathe()
	await _the_bathroom()


## He has called you. Go, or look for a way out: there is none, only Ruth's face.
func _called() -> void:
	_seen.clear()
	may_use = true
	cinema.prompt("E     GO TO HIM")
	await _shot("21c_go_to_him")
	var t := 0.0
	var clicks := 0
	while not _seen.has("use") and t < 15.0:
		await get_tree().process_frame
		var before := t
		t += get_process_delta_time()
		if int(_seen.get("scan", 0)) > clicks: # you clicked, at that table, in that silence
			clicks = _seen.scan
			ruth.watch = main.player.camera
			ruth.life.shake_head()
			await _wait(1.3)
			t += 1.3
			if clicks == 1:
				await _shot("21c_ruth_says_no")
				voice.say("f_mara")
		elif before < 7.0 and t >= 7.0:
			voice.say("f_mara")
		if bot and clicks == 0 and t > 1.5:
			main._do_scan()
		elif bot and t > 5.0:
			_seen["use"] = 1
	may_use = false
	ruth.watch = father.head


## A door between you and him, a dripping tap, and what she could not say at the table.
func _the_bathroom() -> void:
	var door: Node3D = main.house._doors["BathroomDoor"]
	main.place_player(Vector3(5.45, 0.02, -1.75), Vector3(5.45, 0, -2.6), true, 1.2)
	_put(ruth, Vector3(5.45, 0, -2.5), Vector3(5.45, 0, -1.75))
	ruth.watch = main.player.camera
	ruth.life.hold = true
	_hush(0.0, 0.2)
	_sfx("door_close", door.global_position, [door], -3.0)
	await _wait(0.7)
	await cinema.black(0.0, 0.8)
	await _wait(1.4) # the tap. Then his fist comes down on a table laid for four
	_sfx("slam", Vector3(1.4, 0.8, -1.6), _parts(["TableTop"]), 14.0)
	_hush(1.0, 0.05)
	main._shock = 1.0
	ruth.life.hold = false
	ruth.life.flinch()
	_look(Vector3(4.42, 1.25, -2.0), 0.28) # it is the same wall: what hangs and stands on this side of it jumps
	for i in 3:
		_sfx("bump", Vector3(4.42, 1.5 - i * 0.2, -2.0), _parts(["Mirror", "SinkCabinet", "Basin"]), 9.0 - i * 5.0)
		_sfx("cup", Vector3(4.75, 0.95, -2.2), _parts(["Toothbrushes", "SinkTap"]), 9.0 - i * 4.0)
		await _wait(0.13)
	await _shot("26_his_fist")
	await _wait(2.0)
	_hush(0.0, 3.0)
	await _look(_head(ruth), 0.8)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 9.0) # she holds on to you
	await _wait(0.6)
	voice.say("r_warn")
	await _wait(3.6)
	await _shot("27_never_alone_with_him")
	await _wait(4.6)
	await cinema.black(1.0, 1.2)
	await _the_telephone()
	# that night you did as she said
	_sfx("chair_scrape", main.player.global_position + Vector3(0, 0.3, 0.6), [], -6.0)
	await _wait(1.9)


# The telephone. Who wants what:
#   Ruth        wants a grown-up in this house tonight. She cannot call: he would hear her voice.
#   her father  cut the line when the storm began. He is at the table, humming, and he hears the
#               receiver leave its hook. He takes the other end, and waits.
#   you         want your mother.
func _the_telephone() -> void:
	var receiver: Node3D = main.house.find_child("Receiver", true, false)
	var hook := receiver.global_transform
	main.set_tv(false)
	main.place_player(Vector3(5.45, 0.05, -0.15), Vector3(6.3, 0, -0.1), true)
	_put(ruth, Vector3(6.25, 0, -0.1), Vector3(5.4, 0, -0.15))
	_put(father, Vector3(0.75, 0, -0.5), Vector3(1.5, 0, -1.4))
	ruth.life.hold = false
	hum.play()
	_hush(0.0, 0.5)
	await cinema.black(0.0, 1.4)
	_look(_head(ruth), 0.6)
	await voice.say("r_phone")
	ruth.foot_sound = "step_soft"
	_walk(ruth, [Vector3(10.0, 0, 0), Vector3(11.2, 0, 1.4), Vector3(12.0, 0, 3.8), Vector3(14.8, 0, 3.9)], 1.25)
	main.release_player()
	cinema.bars(false)
	may_use = true
	cinema.prompt("SPACE     CLICK, AND FIND THE TELEPHONE")
	var t := 0.0
	while not _seen.has("phone"):
		await get_tree().process_frame
		t += get_process_delta_time()
		main.player.global_position.x = maxf(main.player.global_position.x, 4.35) # (you do not go in there, where he is)
		if t > 7.0 and _seen.has("scan"):
			cinema.prompt("E     LIFT THE RECEIVER")
		if bot and t > 3.0:
			main._do_scan()
			await _bot_go(Vector3(4.8, 0, -0.15))
			await _look(main.house.PHONE_AT, 0.4)
			await _wait(0.8)
			await _shot("27b_the_telephone")
			main._toggle_grab()
			await _wait(0.2)
			_seen["phone"] = 1
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	main.scanner.start_fade()
	cinema.bars(true, 1.5)
	# to your ear
	_sfx("phone_lift", receiver.global_position, [receiver])
	main.live.touch(receiver, 30.0)
	_look(main.house.PHONE_AT + Vector3(0, -0.02, 0), 0.8)
	var ear := func(k: float) -> void:
		var by: Transform3D = main.player.camera.global_transform * Transform3D(Basis(Vector3.BACK, 0.35) * Basis(Vector3.UP, 0.7), Vector3(0.2, -0.03, -0.3))
		receiver.global_transform = hook.interpolate_with(by, k)
	create_tween().tween_method(ear, 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	await _wait(0.7)
	hum.stop() # he has heard it leave its hook
	_hush(1.0, 1.2)
	father.step_scale = 0.0
	await _wait(3.2)
	await voice.say("n_tone")
	await _wait(0.8)
	# the cord: down from the telephone, along the wall, and round the corner
	_put(father, Vector3(3.5, 0, 0.66), Vector3(4.5, 0, 0.0))
	father.act = "still"
	var his := Vector3(3.93, 0.95, 0.36)
	father.hold_at = {true: his}
	var bends: Array[Vector3] = [main.house.PHONE_AT + Vector3(-0.03, -0.13, -0.01), Vector3(4.68, 0.78, 0.5), Vector3(4.4, 0.66, 0.47), Vector3(4.14, 0.78, 0.42), his + Vector3(0.02, 0.0, 0.0)]
	var curve := Curve3D.new()
	for i in bends.size():
		var along: Vector3 = (bends[mini(i + 1, bends.size() - 1)] - bends[maxi(i - 1, 0)]) * 0.2
		curve.add_point(bends[i], -along, along)
	voice.say("n_cord")
	main.player.led_speed = 0.2
	main.player.led = PackedVector3Array([Vector3(4.42, 0, -0.05)])
	for i in 40:
		var b := curve.sample_baked(curve.get_baked_length() * (i + 1) / 40.0)
		var coil := PackedVector3Array() # it is one of those that curl
		for k in 15:
			var on := curve.sample_baked(curve.get_baked_length() * (i + k / 14.0) / 40.0)
			var a := (i + k / 14.0) * TAU * 1.35
			coil.append(on + Vector3(0.3 * cos(a), sin(a), 0.6 * cos(a)) * 0.013)
		main.live.feel_line(coil, 4.2)
		main.scanner.add_touch(b, 0.1, 0.5)
		if i % 4 == 0:
			_look(b, 0.5)
		if i % 9 == 4:
			_sfx("flick", b, [], -6.0)
		await _wait(0.13 if i < 30 else 0.2)
	await _shot("27c_the_cord")
	# he has the other end
	father.figure._mat.live.set_shader_parameter("touch_v", 0.8)
	main.scanner.feel(father, his, 6.0)
	_dread(-14.0, 1.0)
	await _wait(0.55)
	_sting("sting_soft", -4.0)
	await _look(_head(father), 1.1)
	await _shot("27d_the_other_end")
	_one_breath()
	await _wait(1.7)
	father.watch = main.player.camera
	voice.say("f_late")
	await _wait(1.1)
	await _shot("27e_late")
	await _wait(1.6)
	_dread(-60.0, 0.6)
	await cinema.black(1.0, 0.5)
	father.figure._mat.live.set_shader_parameter("touch_v", 5.0)
	father.hold_at = {}
	receiver.global_transform = hook
	await _wait(0.8)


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


# --- 4. The house at night ----------------------------------------------------
# Who wants what:
#   the father  tries your door: he wants to know whether anyone is awake. He hums while all is
#               well. The keys jingle on the washing machine all night, and when that stops, he
#               knows. He hears better than he sees, so he turns the whole house off, and listens.
#   Ruth        has waited for years for someone to come along who can walk through this house in
#               the dark. She fetches Danny; the keys are yours.
#   you         were told what to do if anything happens: hide, and not a sound.

const FUSE_BOX := Vector3(5.75, 1.55, 0.55)   # on the hallway wall
const AT_THE_BOX := Vector3(5.75, 0.0, 0.08)

func _at_night() -> void:
	_close_all_doors()
	main.keys.global_position = KEYS_AT
	main.keys.rotation = Vector3.ZERO
	danny.foot_sound = "step_soft" # (he is dry, and in his socks)
	if not main.again:
		await _the_door()
	else:
		main.house.door_chair.global_position = Vector3(7.45, F, -1.45)
		main.house.toggle_door(main.house._doors["GuestDoor"])
		main.place_player(Vector3(6.4, F + 0.05, -2.2), Vector3(6.45, F, -0.7), true)
		if main.had_keys: # (caught on the way out: from the moment you had them)
			main.place_player(Vector3(13.2, 0.05, -3.5), Vector3(12.05, 0, -2.6), true)
			main.house.toggle_door(main.house._doors["LaundryDoor"])
	main.release_player()
	cinema.bars(false)
	may_use = true
	if main.had_keys:
		main.take(main.keys)
	else:
		_on_his_round()
	if cinema._black.color.a > 0.0:
		_hush(0.0, 1.0)
		await cinema.black(0.0, 1.2)
	if not main.had_keys:
		if not main.again:
			await _wait(3.0)
			voice.say("n_hums")
			await _wait(7.0)
			voice.say("n_jingle")
		cinema.prompt("HIS KEYS     FOLLOW THE JINGLING")
		get_tree().create_timer(9.0, false).timeout.connect(func(): cinema.prompt(""))
		if bot:
			_bot_night()
		await _until(func(): return _seen.has("keys"), 1.0e9)
		await _shot("31_keys")
		main.had_keys = true
		await voice.say("n_keys")
	await _lights_out()
	await _until(func(): return _seen.has("exit"), 1.0e9)
	_night = ""


## The chair is under the handle, as Ruth said. Then you hear why.
func _the_door() -> void:
	var door: Node3D = main.house._doors["GuestDoor"]
	var hinge: Node3D = door.get_parent()
	var chair: Node3D = main.house.door_chair
	var there := Vector3(6.66, F, -1.0)
	chair.global_position = there
	main.place_player(Vector3(5.95, F + 0.05, -2.75), Vector3(6.6, F, -0.7), true, 0.95) # on the edge of the bed
	_put(father, Vector3(11.6, F, 0), Vector3(0, F, 0))
	_hush(0.0, 3.0)
	main.weather.thunder(0.9)
	await cinema.card("FOUR", "THE HOUSE AT NIGHT", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	live_touch(chair, 3.0) # you put it there yourself. You feel that it still stands
	await _wait(1.6)
	await _shot("30_the_chair")
	hum.play()
	await _walk(father, [Vector3(6.55, F, -0.02)], 1.0)
	_face(father, Vector3(6.5, F, -0.7))
	hum.stop()
	_seen.clear()
	_hush(1.0, 0.8)
	_dread(-19.0, 2.5)
	_look(door.global_position + Vector3(0.3, -0.05, 0), 0.8)
	await _wait(1.9)
	_loud(breath, 6.0)
	_breathe(Vector2(3.4, 4.6), 0.0)
	await _wait(1.7)
	# the handle. The door gives a finger's width, and meets the chair
	_push_door(hinge, chair, 1.6, 0.0)
	_sfx("door_locked", door.global_position + Vector3(0.3, 0, 0), [door], -8.0)
	await _wait(1.5)
	_push_door(hinge, chair, 4.0, 0.035)
	_sfx("chair_creak", there + Vector3(0, 0.5, 0), [chair, door], 6.0)
	await _wait(0.25)
	await _shot("30b_the_handle")
	await _wait(1.7)
	_loud(voice._mouths["father"], 14.0)
	if _seen.has("scan"): # you clicked, with him at the door
		await voice.say("f_canhear")
		_push_door(hinge, chair, 7.0, 0.07)
		_sfx("chair_scrape", there + Vector3(0, 0.4, 0), [chair, door], -9.0)
		await _wait(1.9)
	else:
		await voice.say("f_mara")
		await _wait(2.6)
	_breathe()
	_dread(-60.0, 4.0)
	await _wait(0.5)
	_loud(breath, BREATH_DB)
	_loud(voice._mouths["father"], 5.0)
	_walk(father, [Vector3(9.0, F, 0), Vector3(15.8, F, 0.0), Vector3(16.6, F, 0.4)], 1.0)
	await _wait(2.4)
	hum.play()
	_hush(0.15, 5.0)
	await _wait(3.2)
	await cinema.black(1.0, 1.6)
	hum.stop()
	_away(father)
	chair.global_position = there
	# much later. Two knocks, so soft that they are nearly not there
	_put(ruth, Vector3(6.5, F, -0.12), Vector3(6.5, F, -0.7))
	await _wait(1.6)
	await cinema.black(0.0, 1.0)
	may_use = true
	var knock := func():
		for i in 2:
			_sfx("knock", door.global_position + Vector3(0.1, 0.0, 0.0), [door], -7.0)
			await _wait(0.3)
	await knock.call()
	await _wait(0.5)
	_loud(voice._mouths["ruth"], 14.0)
	await voice.say("r_wake")
	await _wait_event("use", "E     MOVE THE CHAIR", 7.0, knock)
	_loud(voice._mouths["ruth"], 5.0)
	_sfx("chair_scrape", there + Vector3(0, 0.3, 0), [chair], -9.0)
	create_tween().tween_property(chair, "global_position", Vector3(7.45, F, -1.45), 1.2).set_trans(Tween.TRANS_SINE)
	await _wait(1.3)
	main.house.toggle_door(door)
	await _wait(0.8)
	await _walk(ruth, [Vector3(6.4, F, -0.95), Vector3(6.3, F, -1.75)], 0.9)
	_face(ruth, main.player.global_position)
	ruth.watch = main.player.camera
	_look(_head(ruth), 0.8)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 7.0) # her hand on your arm
	await _wait(0.7)
	_shot("30c_ruth_wakes_you")
	await voice.say("r_tried")
	await voice.say("r_tonight")
	_ruth_fetches_danny()


## She goes along the corridor to his room, and stays there with him until the front door opens.
func _ruth_fetches_danny() -> void:
	await _walk(ruth, [Vector3(6.45, F, -0.95), Vector3(6.6, F, 0.0), Vector3(13.9, F, 0.0)], 1.15)
	var kids: Node3D = main.house._doors["KidsDoor"]
	if not kids.get_meta("open"):
		main.house.toggle_door(kids)
	await _wait(0.8)
	await _walk(ruth, [Vector3(13.95, F, -0.8), Vector3(13.3, F, -3.0)], 1.0)
	main.house.toggle_door(kids)
	await _wait(1.0)
	if _night != "":
		_away(ruth)


## Someone leans on the other side of a door that has a chair under its handle.
func _push_door(hinge: Node3D, chair: Node3D, degrees: float, slide: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(hinge, "rotation_degrees:y", degrees, 0.16)
	tw.parallel().tween_property(chair, "position:z", chair.position.z - slide, 0.18)
	tw.tween_interval(0.5)
	tw.tween_property(hinge, "rotation_degrees:y", 0.0, 0.35)


func _loud(p: AudioStreamPlayer3D, db: float) -> void:
	for s in main.sound_sight._sources:
		if s.player == p:
			s.base_db = db


func _on_his_round() -> void:
	_put(father, NIGHT_ROUND[0][0], Vector3(7, 0, 0))
	main.stalker.start_round(NIGHT_ROUND, 6.0)
	main.fear.npc = father
	_night = "hum"
	hum.play()


## The jingling has stopped. He noticed. He walks to the fuse box, and turns the house off.
func _lights_out() -> void:
	main.stalker.enabled = false
	father.nav_path = PackedVector3Array()
	hum.stop()
	_hush(0.6, 3.0)
	_dread(-16.0, 7.0)
	if main.again and main.stalker.state != 0 or father.global_position.y < -5.0:
		_put(father, AT_THE_BOX, FUSE_BOX)
	else:
		await _wait(1.3)
		if not _stopped_once:
			_stopped_once = true
			voice.say("n_stopped")
		await _wait(1.5)
		_night = "box"
		father.pace = 1.2
		father.act = ""
		father._pause = 0.0
		father.follow(main.stalker.way(father.global_position, AT_THE_BOX))
		var t := 0.0
		while not father.nav_path.is_empty() and t < 16.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if bot and t > 1.0:
				break
			if main.stalker.at_you():
				main._caught()
				return
		_put(father, AT_THE_BOX, FUSE_BOX)
		await _wait(0.7)
	_sfx("power_cut", FUSE_BOX, _parts(["FuseBox"]), 4.0)
	main.power(false)
	_hush(1.0, 0.7)
	_night = "dark"
	_ambush_t = 0.0
	main.fear.npc = null
	_face(father, Vector3(12, 0, 0))
	father.act = "still" # with his head on one side. Only a click will show him
	await _wait(2.0)
	await voice.say("n_off")
	await _shot("32_dark")
	if _night == "dark":
		cinema.prompt("THE FRONT DOOR")
		await _wait(5.0)
		cinema.prompt("")


func _close_all_doors() -> void:
	for d in main.house._doors.values():
		if d.get_meta("open"):
			main.house.toggle_door(d)


## You clicked in the dark. If he is where the echo reached, there he is.
func _ambush_seen() -> void:
	var d: float = father.global_position.distance_to(main.player.global_position)
	if d > 4.3 or absf(father.global_position.y - main.player.global_position.y) > 1.0 or main.sound_sight.occlusion(father.global_position) < 0.9:
		return # (he may have heard it all the same: `noise`)
	_night = "seen"
	await _wait(0.42) # the ring has to reach him
	_sting("sting_soft", 3.0)
	_look(_head(father), 0.3)
	_shot("33_standing_there")
	_ambush_over(1.5, "f_there", main.player.global_position)


## A noise, while he stands and listens. If he heard it, he goes there without a word: so
## throw something, if you want him somewhere else.
func noise(pos: Vector3, radius: float) -> void:
	if _night == "dark" and _ambush_t > 1.0 and main.stalker.can_hear(pos, radius):
		_ambush_over(1.2, "", pos)


func _ambush_over(delay: float, line: String, heard: Vector3) -> void:
	_night = "seen"
	await _wait(delay)
	if line != "":
		voice.say(line)
		await _wait(0.7)
	father.act = ""
	main.fear.npc = father
	main.stalker.start_round(NIGHT_ROUND, 3.0, 1)
	_night = "hunt"
	main.stalker.hear(heard, 60.0)


## He pulls the door of your hiding place open.
func found_you() -> void:
	main.sound_sight.hush = 1.0
	hum.stop()
	_one_breath()
	await _wait(0.5)
	voice.say("f_foundyou")
	await _wait(1.25)


## What he does with what he hears (stalker.gd's signals).
func he_heard() -> void:
	if not _night in ["hum", "hunt"]:
		return
	hum.stop()
	if not _stopped_once and _night == "hum":
		_stopped_once = true
		voice.say("n_stopped")
		_line_wait = 9.0
	elif _line_wait <= 0.0:
		_line_wait = 15.0
		voice.say(["f_canhear", "f_mara"].pick_random())


func he_gave_up() -> void:
	if not _night in ["hum", "hunt"]:
		return
	if randf() < 0.6:
		await voice.say("f_pipes")
	if _night in ["hum", "hunt"] and main.stalker.state == 0 and main._ending == "":
		hum.play()


# --- 5. The knife -------------------------------------------------------------

func _the_knife() -> void:
	main.place_player(Vector3(-2.0, 0.05, 2.25), Vector3(-2.0, 0, 3.1), true)
	main.sound_sight.hush = 1.0
	main.power(false)
	danny.foot_sound = "step_soft"
	if main.again: # (you know how it began)
		main.hold_nothing()
		_on_the_floor(0.0)
		_put(danny, Vector3(4.42, 0, 0.4), Vector3(0, 0, 1.0))
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.1)
		await _wait(1.0)
		cinema.black(0.0, 0.6)
		await _the_struggle()
		return
	cinema.bars(true, 0.6)
	_dread(-60.0, 1.0)
	main.hold_nothing()
	if cinema._black.color.a > 0.5:
		await cinema.card("FIVE", "THE KNIFE", 1.4)
		await cinema.black(0.0, 0.8)
	live_touch(main.front_door, 6.0)
	_sfx("unlock", Vector3(-1.6, 1.0, 3.0), [main.front_door])
	await _wait(1.4)
	_sfx("door_creak", Vector3(-2, 1.0, 3.0), [main.front_door])
	_hush(0.0, 1.6) # the night outside: rain, and all the light it brings
	await _wait(2.3)
	await _shot("40_the_door_opens")
	# his hand
	main.sound_sight.hush = 1.0
	_put(father, Vector3(-1.75, 0, 1.2), Vector3(-2.0, 0, 2.3), "reach")
	await _wait(0.7)
	_sting("sting_hit", -2.0)
	father.watch = main.player.camera
	_look(_head(father), 0.16)
	main.scanner.feel(father, main.player.camera.global_position, 1.5)
	main._shock = 1.0
	await _wait(0.34)
	await _shot("41_his_hand")
	await _wait(0.9)
	await voice.say("f_there")
	# Ruth and Danny were on the stairs, waiting for that door. She heard him. She does not stop to think
	_put(ruth, Vector3(6.6, 0, 0), Vector3(0, 0, 0.8))
	ruth.step_scale = 2.2
	_look(Vector3(3.9, 1.1, 0.1), 0.7)
	await _walk(ruth, [Vector3(4.0, 0, 0.1), Vector3(-0.35, 0, 0.75)], 3.1)
	# she runs right into him. He has to let go of you
	ruth.step_scale = 1.0
	_sfx("body_fall", Vector3(-0.9, 0.9, 0.8), [], -2.0)
	main._shock = 1.0
	_put(father, Vector3(-1.3, 0, 0.95), Vector3(-0.3, 0, 0.7), "fight")
	_put(ruth, Vector3(-0.62, 0, 0.72), father.global_position, "fight")
	_look(_head(father), 0.25)
	voice.say("r_leave")
	# and Danny stands in the doorway, with his hands over his ears. He cannot move
	_put(danny, Vector3(6.4, 0, 0.3), Vector3(0, 0, 1.0))
	_walk(danny, [Vector3(4.42, 0, 0.4)], 1.5)
	await _the_struggle()


## Where they fight when he has thrown her down: her head is here, her feet are that way, and he
## kneels on the floor beside her head, between her and the room.
const FIGHT_HEAD := Vector3(-1.25, 0, 0.95)
const FIGHT_ALONG := Vector3(0.77, 0, 0.638)

func _on_the_floor(seconds: float) -> void:
	var side := Vector3.UP.cross(FIGHT_ALONG)
	var at := [[ruth, FIGHT_HEAD + FIGHT_ALONG * 0.64, FIGHT_ALONG, "down"], [father, FIGHT_HEAD + side * 0.62, -side, "pin"]]
	ruth.foe = father
	father.foe = ruth
	for a in at:
		var p: Node3D = a[0]
		var turn := atan2(-a[2].x, -a[2].z)
		if seconds <= 0.0:
			_put(p, a[1], a[1] + a[2], a[3])
			p.foe = ruth if p == father else father
			continue
		var slow: float = seconds * (1.5 if p == father else 1.0)
		p.become(a[3], slow)
		var tw := create_tween().set_parallel()
		tw.tween_property(p, "global_position", a[1], slow).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(turn - p.rotation.y, -PI, PI), slow * 0.8)
	_fight.global_position = FIGHT_HEAD + Vector3(0, 0.5, 0) + side * 0.1


func _the_struggle() -> void:
	_fight.play()
	if father.act == "fight": # they are on their feet, for as long as she can hold him. Then he throws her down
		await _wait(1.5)
		await _shot("42_struggle")
		await _wait(0.9)
		_on_the_floor(0.42)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.6)
		await _wait(0.38)
		_sfx("body_fall", ruth.global_position + Vector3(0, 0.05, 0))
		main._shock = 1.0
		await _wait(0.26)
		_sfx("body_fall", father.global_position + Vector3(0, 0.05, 0), [], -5.0) # and his knees
	await _wait(0.5)
	await _shot("42b_on_the_floor")
	await _until(func(): return father._fist(father._fight_t) > 0.95, 4.0)
	await _shot("42c_his_fist")
	await _until(func(): return father._fist(father._fight_t) < 0.02, 2.0)
	await _shot("42d_it_lands")
	await _wait(0.8)
	_face(danny, Vector3(0, 0, 1.0))
	danny.life.not_listening()
	danny.life.hold = true
	_hush(0.45, 2.0)
	tension.volume_db = -30.0
	_tension = 1.0
	main.release_player()
	cinema.bars(false)
	may_use = true
	voice.say("r_knife")
	_fight_left = 80.0
	cinema.prompt("THE KNIFE     KITCHEN COUNTER     SHIFT TO RUN")
	if bot:
		_bot_knife()
	await _until(func(): return _seen.has("knife"), 1.0e9)
	await _shot("43_knife_in_hand")
	cinema.prompt("GO BACK")
	await _until(func(): return main.player.global_position.distance_to(father.global_position) < 2.0, 1.0e9)
	cinema.prompt("E")
	await _until(func(): return _seen.has("stab"), 1.0e9)
	# --- it happens
	_fight_left = -1.0
	_tension = 0.0
	tension.volume_db = -80.0
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	main.sound_sight.hush = 1.0
	_fight.stop()
	voice.quiet()
	var wound: Vector3 = father.chest.global_position
	_look(wound + Vector3(0, 0.1, 0), 0.12)
	main.scanner.feel(father, wound, 1.5)
	_sting("stab", 4.0)
	main._shock = 1.0
	var b := Blood.new()
	main.add_child(b)
	var out: Vector3 = (main.player.global_position - father.global_position)
	out.y = 0.25
	b.spray(wound + out.normalized() * 0.2, out.normalized(), 0.0)
	main.live.held_tint = Color(1.0, 0.1, 0.07) # it is on your hands
	father.become("hit", 0.16)
	ruth.become("lying", 0.5)
	await _wait(0.34)
	await _shot("44_blood")
	await _wait(0.9)
	father.fall()
	await _wait(1.12)
	_sfx("body_fall", father.chest.global_position)
	main._shock = 1.0
	main.fear.forced = 0.75
	await _wait(1.2)
	var pool := Blood.new()
	main.add_child(pool)
	var lies: Vector3 = father.chest.global_position
	pool.pool(Vector3(lies.x, 0.012, lies.z) + out.normalized() * 0.2, 0.85, 9.0)
	await _look(Vector3(lies.x, 0.1, lies.z) + out.normalized() * 0.2, 1.4)
	await _wait(1.6)
	await _shot("45_silence")
	create_tween().tween_property(main.fear, "forced", 0.12, 7.0)
	await _wait(1.2)
	ruth.foe = null
	ruth.become("kneel", 1.3) # she gets up: first this far
	_sfx("cloth", ruth.global_position + Vector3(0, 0.3, 0), [], 4.0)
	await _wait(2.4)
	ruth.become("", 1.1)
	await _wait(1.0)
	await _walk(ruth, [main.player.global_position + (ruth.global_position - main.player.global_position).normalized() * 0.85], 0.7)
	_face(ruth, main.player.global_position)
	ruth.watch = main.player.camera
	ruth.act = "hand"
	_look(_head(ruth), 1.4)
	await voice.say("r_over")
	danny.life.hold = false # he can hear that it is quiet
	danny.act = ""
	var to_her: Vector3 = (ruth.global_position - main.player.global_position).normalized()
	_walk(danny, [Vector3(3.4, 0, 0.5), ruth.global_position + to_her.cross(Vector3.UP) * 0.55 - to_her * 0.1], 0.75)
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE HER HAND")
	main.hold_nothing()
	main.scanner.feel(ruth, ruth.hand_r.global_position, 6.0) # her hand, and then all of her
	_look(_head(ruth) - Vector3(0, 0.25, 0), 1.6)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), [], 4.0)
	_hush(0.0, 6.0)
	await _wait(1.0)
	await _shot("46_her_hand")
	await _until(func(): return danny.nav_path.is_empty(), 6.0)
	_face(danny, ruth.global_position)
	main.scanner.feel(danny, danny.hand_r.global_position, 5.0) # and he holds on to both of you
	_look((_head(ruth) + _head(danny)) * 0.5 - Vector3(0, 0.15, 0), 1.0)
	await _wait(1.3)
	await _shot("46b_the_three_of_you")
	await _wait(1.8)
	cinema.bars(true, 2.0)
	main.fear.forced = 0.0
	await cinema.black(1.0, 2.6)
	await _epilogue()


func live_touch(n: Node3D, seconds: float) -> void:
	main.live.touch(n, seconds)


func _epilogue() -> void:
	for p in [father, danny, ruth]:
		_away(p)
	for b in main.get_children():
		if b is Blood:
			b.queue_free()
	await _wait(1.6)
	await voice.say("n_saw")
	await _wait(1.6)
	await voice.say("n_road")
	_hush(1.0, 6.0)
	await _wait(3.0)
	# years later: a room, a click, and nothing in it
	main.place_player(Vector3(5.2, F + 0.05, 0.0), Vector3(12, F, 0), true, 1.6)
	main.scanner.clear()
	cinema._black.color.a = 0.0
	voice.say("n_listen")
	await _wait(1.7)
	main.scanner._last_scan = -100.0
	main.click_player.play()
	main.scanner.scan()
	await _wait(1.2)
	await _shot("50_years_later")
	await _wait(6.5)
	await cinema.black(1.0, 3.0)
	await cinema.card("", "ECHO", 3.0, 76)
	await cinema.card("", "If home is not safe, tell someone you trust.\nIf they don't listen, tell someone else.", 5.0, 24)


# --- Every frame --------------------------------------------------------------

func _process(delta: float) -> void:
	_line_wait -= delta
	_breathes(delta)
	_swings(delta)
	_dances(delta)
	if main._ending != "":
		for p in [dread, tension]:
			p.volume_db = -80.0
		return
	if _night != "":
		_keys_jingle(delta)
		var hunting: bool = main.stalker.enabled and main.stalker.state == 1
		_tension = move_toward(_tension, clampf(main.fear.level * 1.3, 0.0, 1.0) if hunting else 0.0, delta * 0.9)
		if _night == "dark":
			_ambush_t += delta
			var d: float = father.global_position.distance_to(main.player.global_position)
			if d < 1.25 and absf(father.global_position.y - main.player.global_position.y) < 1.0 and not main._hide:
				_one_breath() # you walked right up to him
				_ambush_over(0.9, "f_mara", main.player.global_position)
			elif _ambush_t > 45.0: # you waited him out
				father.act = ""
				main.fear.npc = father
				main.stalker.start_round(NIGHT_ROUND, 0.5, 4)
				_night = "hunt"
				hum.play()
	tension.volume_db = linear_to_db(maxf(_tension * 0.35, 0.0001))
	if _fight_left > 0.0:
		_fight_left -= delta
		if _fight_left <= 0.0: # too late
			_away(ruth)
			main._caught()


## The keys lie on the running washing machine and jingle: that is how you find them.
func _keys_jingle(delta: float) -> void:
	if _seen.has("keys"):
		return
	_jingle_t -= delta
	if _jingle_t <= 0.0:
		_jingle_t = randf_range(2.2, 3.4)
		_sfx("keys_jingle", KEYS_AT, [main.keys])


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


func _bot_night() -> void:
	await _bot_go(Vector3(13.6, 0, -3.3))
	await _look(KEYS_AT, 0.4)
	await _shot("30b_washer_and_keys")
	main._toggle_grab()
	await _until(func(): return _night == "dark", 30.0)
	await _bot_go(Vector3(9.3, 0, 0))
	await _look(Vector3(5.0, 1.0, 0), 0.4)
	await _wait(1.0)
	main._do_scan()
	await _until(func(): return _night == "hunt", 12.0)
	await _bot_go(Vector3(8.8, 0, 2.7))
	print("bot: hunted, state=%d, %.1f m away" % [main.stalker.state, father.global_position.distance_to(main.player.global_position)])
	await _wait(2.0)
	await _bot_go(Vector3(-2.0, 0, 2.3))
	await _look(Vector3(-2.0, 1.1, 3.1), 0.3)
	main._toggle_grab()


func _bot_knife() -> void:
	await _wait(2.0)
	await _bot_go(Vector3(12.9, 0, 0.05))
	await _look(Vector3(13.4, 0.92, 0.05), 0.4)
	main._toggle_grab()
	await _wait(1.5)
	await _bot_go(Vector3(-1.9, 0, 1.9))
	await _look(_head(father), 0.4)
	await _wait(0.6)
	main._toggle_grab()
