extends Node
## The story, chapter by chapter (see rules.md). main.gd builds the world and calls `event()`
## when the player does something; this script moves the people, the sound and the picture.
##
##  0 prologue       black, the narrator, your first click
##  1 Hide and Seek  afternoon, rain: Danny, his father, the click, walking, hiding
##  2 Supper         at the table: you can only listen, look and click
##  3 The House at Night   find his keys while he hums; then the power goes, and the humming
##  4 The Knife      the front door, his hand, Ruth, the counter, the end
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

var main: Node
var cinema: Node
var voice: Node
var father: Node3D
var danny: Node3D
var ruth: Node3D
var hum: AudioStreamPlayer3D
var breath: AudioStreamPlayer3D
var scene_player: Array[AudioStreamPlayer3D] = []
var dread: AudioStreamPlayer
var tension: AudioStreamPlayer
var once: AudioStreamPlayer
var bot := false
var shots := ""

var may_click := false
var may_use := false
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
var _forks: AudioStreamPlayer3D
var _fight: AudioStreamPlayer3D
var _forks_light
var _fight_light


func begin(chapter: int) -> void:
	dread = _bed("res://audio/dread_loop.wav")
	tension = _bed("res://audio/tension_loop.wav")
	once = AudioStreamPlayer.new()
	add_child(once)
	for i in 4:
		scene_player.append(_player_3d(2.6, 16.0))
	_forks = _player_3d(2.6, 16.0)
	_forks.stream = main.Weather._loop("res://audio/cutlery_loop.wav")
	_forks.volume_db = -9.0
	_forks.global_position = TABLE
	_forks_light = main.sound_sight.add_light(_forks, 1.9, 1.2)
	_fight = _player_3d(4.0, 40.0)
	_fight.stream = main.Weather._loop("res://audio/struggle_loop.wav")
	_fight.volume_db = 5.0
	_fight.global_position = Vector3(-0.7, 1.0, 1.0)
	_fight_light = main.sound_sight.add_light(_fight, 5.0, 1.4)
	_fight_light.hushes = false
	_fight_light.reach = 30.0 # you can follow it back from the kitchen
	cinema._black.color.a = 1.0
	main.sound_sight.hush = 1.0
	_run(chapter)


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
	add_child(p)
	p.play()
	return p


func _run(c: int) -> void:
	while c <= 4:
		main.checkpoint(c)
		_reset()
		print("story: chapter %d at t=%.1f" % [c, main._t])
		match c:
			0: await _prologue()
			1: await _hide_and_seek()
			2: await _supper()
			3: await _at_night()
			4: await _the_knife()
		c += 1
	main.checkpoint(0)
	print("story: finished at t=%.1f" % main._t)
	if shots != "":
		get_tree().quit()
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- What the player did ------------------------------------------------------

func event(what: String) -> void:
	_seen[what] = int(_seen.get(what, 0)) + 1
	if what == "scan" and _night == "dark":
		_ambush_seen()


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
	await get_tree().create_timer(seconds).timeout


func _until(cond: Callable, limit := 60.0) -> void:
	var t := 0.0
	while not cond.call() and t < limit:
		await get_tree().process_frame
		t += get_process_delta_time()


func _shot(name: String) -> void:
	if shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))


# --- Staging ------------------------------------------------------------------

func _reset() -> void:
	_seen.clear()
	_night = ""
	_fight_left = -1.0
	may_click = false
	may_use = false
	may_leave_hide = true
	main.stalker.enabled = false
	main.fear.npc = null
	voice.quiet()
	hum.stop()
	breath.stop()
	_forks.stop()
	_fight.stop()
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
	return p.neck.global_position + Vector3(0, 0.1, 0)


func _hush(to: float, seconds := 1.0) -> void:
	create_tween().tween_property(main.sound_sight, "hush", to, maxf(seconds, 0.001))


func _dread(db: float, seconds := 2.0) -> void:
	create_tween().tween_property(dread, "volume_db", db, seconds)


func _sting(file: String, db := 0.0) -> void:
	once.stream = load("res://audio/%s.wav" % file)
	once.volume_db = db
	once.play()


## A sound that happens somewhere in the room: heard there, seen there, and it lights the place.
func _sfx(file: String, at: Vector3, db := 0.0, parts := [], light := 2.5) -> void:
	var p := scene_player[0]
	for s in scene_player:
		if not s.playing:
			p = s
			break
	var occ: float = main.sound_sight.occlusion(at)
	p.stream = load("res://audio/%s.wav" % file)
	p.volume_db = db + linear_to_db(maxf(occ, 0.001))
	p.global_position = at
	p.play()
	var loud: float = main.sound_sight.loudness_at(db, p.unit_size, at) * occ
	main.sound_sight.pulse(at, main.SoundSight.visibility(loud) * 1.3, light, 1.1)
	main.sound_sight.flash(parts, main.SoundSight.visibility(loud))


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
	may_click = true
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE")
	await _wait(0.8)
	_shot("00_first_click")
	await voice.say("n_clicked")
	cinema.prompt("MOUSE     LOOK AROUND")
	await _wait(5.0)
	cinema.prompt("")
	main.weather.thunder(0.5)
	await voice.say("n_danny")
	may_click = false
	await cinema.black(1.0, 1.4)


# --- 1. Hide and Seek ---------------------------------------------------------

func _hide_and_seek() -> void:
	main.scanner.clear()
	main.place_player(Vector3(-2.0, 0.05, 2.3), Vector3(-1.6, 0, 0.6), true)
	_put(danny, Vector3(-1.45, 0, 0.75), Vector3(-2.0, 0, 2.3))
	_drip_danny.on = true
	_hush(0.0, 2.5)
	await cinema.card("ONE", "HIDE AND SEEK", 1.8)
	cinema.bars(true, 0.1)
	_sfx("door_close", Vector3(-2, 1, 3.0), 2.0, [main.front_door], 4.0)
	await cinema.black(0.0, 1.6)
	await _wait(2.2) # the rain, the coat dripping beside you, his wet clothes
	await _shot("10_arrival")
	_look(danny.global_position + Vector3(0, 0.55, 0), 1.2)
	await _wait(2.6)
	if shots != "": # a picture with a drop in the air
		await _until(func(): return main.weather._falling.any(func(f): return f.from.distance_to(danny.global_position) < 1.0 and f.t > f.time * 0.7), 5.0)
	await _shot("11_danny_dripping")
	_look(_head(danny))
	await voice.say("d_came")
	_put(father, Vector3(8.6, 0, 0), Vector3(0, 0, 0))
	hum.play()
	await _look(Vector3(4.2, 1.2, 0.2), 1.4)
	await _walk(father, [Vector3(4.6, 0, 0), Vector3(1.4, 0, 0.75), Vector3(-0.4, 0, 1.25)], 1.15)
	hum.stop()
	_face(father, main.player.global_position)
	breath.play()
	await _look(_head(father), 0.8)
	may_click = true
	voice.say("f_welcome")
	await _wait(3.0)
	await _shot("12_father_speaks")
	await _wait(7.6 if voice.stream_for("f_welcome") else 2.0)
	_look(father.knee_r.global_position, 1.4)
	await voice.say("f_leg")
	breath.stop()
	_face(father, Vector3(4, 0, 0))
	hum.play()
	_walk(father, [Vector3(1.4, 0, 0.75), Vector3(4.6, 0, 0), Vector3(10.4, 0, 0), Vector3(11.4, 0, -1.0)], 1.1)
	await _wait(2.5)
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
				get_tree().create_timer(i * 0.28).timeout.connect(func():
					_sfx("step_peg", Vector3(3.2, 1.1, -2.3), -6.0, _parts(["Wardrobe"]), 1.8))
	var from: Vector3 = main.player.global_position
	get_tree().create_timer(5.0).timeout.connect(func():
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
	await _wait(4.2)
	_away(danny) # the counting has stopped
	_drip_danny.on = false
	_put(father, Vector3(5.4, 0, 0), Vector3(3, 0, 0))
	await _walk(father, [Vector3(3.6, 0, 0.0), Vector3(3.05, 0, -0.5), Vector3(3.4, 0, -1.62)], 0.62)
	_face(father, Vector3(3.45, 0, -2.65))
	father.act = "still"
	breath.play()
	_look(_head(father), 1.2)
	await _wait(1.0)
	await _shot("15_outside_the_wardrobe")
	await _wait(3.4)
	_sting("sting_soft", -3.0)
	await voice.say("f_found")
	may_click = false
	breath.stop()
	_dread(-60.0, 1.5)
	await cinema.black(1.0, 0.9)
	main.force_out_of_hiding()


# --- 2. Supper ----------------------------------------------------------------

func _supper() -> void:
	main.place_player(Vector3(1.05, 0.02, -0.62), Vector3(1.05, 0, -2.2), true, 1.06)
	_put(father, Vector3(1.05, 0, -2.2), Vector3(1.05, 0, 0), "sit")
	_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
	_put(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0), "sit")
	main.scanner.clear()
	_hush(0.25, 2.0)
	await cinema.card("TWO", "SUPPER", 1.6)
	cinema.bars(true, 0.1)
	_forks.play()
	main.player.camera.rotation.x = -0.42
	await cinema.black(0.0, 2.0)
	await _wait(2.4)
	await _shot("20_supper_plates")
	breath.play()
	_look(_head(father), 1.6)
	await voice.say("f_eat")
	may_click = true
	await _wait(1.0)
	if bot:
		main._do_scan()
	await _wait(1.4)
	await _shot("21_supper_people")
	await _look(_head(danny), 1.0)
	await voice.say("d_mom")
	_forks.stop() # nobody eats
	_hush(0.6, 0.6)
	await _wait(2.6)
	_look(_head(father), 1.2)
	await voice.say("f_hear")
	_forks.play()
	await _wait(3.0)
	_forks.stop()
	_hush(1.0, 1.6)
	_dread(-15.0, 3.0)
	await voice.say("f_come")
	_seen.clear()
	await _wait(2.0)
	await voice.say("n_table")
	if _seen.has("scan"): # you clicked, at that table, in that silence
		await voice.say("f_mara")
	_sfx("chair_scrape", father.global_position + Vector3(0, 0.3, 0), 0.0, _parts(["ChairSeat"]), 2.2)
	father.act = ""
	father.global_position.z = -2.3
	await _wait(1.0)
	_sting("riser", -9.0)
	await _wait(2.6)
	once.stop()
	_dread(-60.0, 0.1)
	_sfx("plate_smash", Vector3(2.4, 0.1, -1.9), 7.0, _parts(["RuthPlate"]), 6.5)
	_look(Vector3(2.4, 0.5, -1.9), 0.25)
	ruth.act = ""
	await _wait(0.12)
	await _shot("22_plate")
	_hush(0.35, 2.5)
	await _wait(0.9)
	await voice.say("r_sorry")
	await _look(_head(father), 0.7)
	await voice.say("f_plate")
	may_click = false
	breath.stop()
	await cinema.black(1.0, 1.0)
	_hush(1.0, 1.0)
	await _wait(1.6)
	_sfx("door_close", main.player.global_position + Vector3(0, 1, 1), -4.0)
	await _wait(1.2)
	await voice.say("r_warn")
	await _wait(1.0)


# --- 3. The house at night ----------------------------------------------------

func _at_night() -> void:
	main.place_player(Vector3(6.4, F + 0.05, -3.2), Vector3(6.4, F, -1.0), true, 1.0)
	_put(ruth, Vector3(6.3, F, -1.9), Vector3(6.4, 0, -3.2))
	_close_all_doors()
	main.keys.global_position = KEYS_AT
	main.keys.rotation = Vector3.ZERO
	_hush(0.0, 3.0)
	main.weather.thunder(0.9)
	await cinema.card("THREE", "THE HOUSE AT NIGHT", 1.8)
	cinema.bars(true, 0.1)
	may_click = true
	await cinema.black(0.0, 1.8)
	await _wait(1.0)
	await _shot("30_ruth_wakes_you")
	await voice.say("r_wake")
	main.house.toggle_door(main.house._doors["GuestDoor"])
	await _wait(0.9)
	_walk(ruth, [Vector3(6.45, F, -0.9), Vector3(6.5, F, 0), Vector3(12.0, F, 0)], 1.2)
	main.release_player()
	cinema.bars(false)
	may_use = true
	# he is downstairs, on his round, humming
	_put(father, NIGHT_ROUND[0][0], Vector3(7, 0, 0))
	main.stalker.start_round(NIGHT_ROUND, 6.0)
	main.fear.npc = father
	_night = "hum"
	hum.play()
	await _wait(3.5)
	_away(ruth)
	voice.say("n_hums")
	await _wait(7.0)
	voice.say("n_jingle")
	if bot:
		_bot_night()
	await _until(func(): return _seen.has("keys"), 1.0e9)
	await _shot("31_keys")
	await voice.say("n_keys")
	await _wait(1.2)
	# the power goes. The washing machine, the fridge, the rain: everything you could see by
	_sfx("power_cut", main.player.global_position + Vector3(0, 1.5, 0), 4.0, [], 5.0)
	_hush(1.0, 0.8)
	hum.stop()
	main.stalker.enabled = false
	main.tv_player.stop()
	_dread(-14.0, 5.0)
	await _wait(1.6)
	voice.say("n_stopped")
	await _shot("32_dark")
	# and he is standing in the hallway, with his head on one side. Only a click will show him
	_put(father, Vector3(5.9, 0, 0), Vector3(12, 0, 0), "still")
	main.fear.npc = null
	_night = "dark"
	_ambush_t = 0.0
	await _until(func(): return _seen.has("exit"), 1.0e9)
	_night = ""


func _close_all_doors() -> void:
	for d in main.house._doors.values():
		if d.get_meta("open"):
			main.house.toggle_door(d)


## You clicked in the dark. If he is where the echo reached, there he is.
func _ambush_seen() -> void:
	var d: float = father.global_position.distance_to(main.player.global_position)
	if d > 4.3 or absf(father.global_position.y - main.player.global_position.y) > 1.0:
		if d < 9.0 and main.sound_sight.occlusion(father.global_position) > 0.1:
			_ambush_over(2.5, "") # he heard it, and he comes, without a word
		return
	if main.sound_sight.occlusion(father.global_position) < 0.9:
		return
	_night = "seen"
	await _wait(0.42) # the ring has to reach him
	_sting("sting_soft", 3.0)
	_look(_head(father), 0.3)
	_shot("33_standing_there")
	_ambush_over(1.5, "f_there")


func _ambush_over(delay: float, line: String) -> void:
	_night = "seen"
	var heard: Vector3 = main.player.global_position
	await _wait(delay)
	if line != "":
		voice.say(line)
		await _wait(0.7)
	father.act = ""
	main.fear.npc = father
	main.stalker.start_round(NIGHT_ROUND, 3.0, 1)
	_night = "hunt"
	main.stalker.hear(heard, 60.0)


## What he does with what he hears (stalker.gd's signals).
func he_heard() -> void:
	if _night in ["", "dark", "seen"]:
		return
	hum.stop()
	if not _stopped_once and _night == "hum":
		_stopped_once = true
		voice.say("n_stopped")
		_line_wait = 9.0
	elif _line_wait <= 0.0:
		_line_wait = 15.0
		voice.say(["f_canhear", "f_late", "f_mara"].pick_random())


func he_gave_up() -> void:
	if _night in ["", "dark", "seen"]:
		return
	if randf() < 0.6:
		await voice.say("f_pipes")
	if _night != "" and main.stalker.state == 0 and main._ending == "":
		hum.play()


# --- 4. The knife -------------------------------------------------------------

func _the_knife() -> void:
	main.place_player(Vector3(-2.0, 0.05, 2.25), Vector3(-2.0, 0, 3.1), true)
	main.sound_sight.hush = 1.0
	cinema.bars(true, 0.6)
	_dread(-60.0, 1.0)
	main.hold_nothing()
	if cinema._black.color.a > 0.5:
		await cinema.card("FOUR", "THE KNIFE", 1.4)
		await cinema.black(0.0, 0.8)
	live_touch(main.front_door, 6.0)
	_sfx("unlock", Vector3(-1.6, 1.0, 3.0), 2.0, [main.front_door], 1.5)
	await _wait(1.4)
	_sfx("door_creak", Vector3(-2, 1.0, 3.0), 2.0, [main.front_door], 3.0)
	_hush(0.0, 1.6) # the night outside: rain, and all the light it brings
	await _wait(2.3)
	await _shot("40_the_door_opens")
	# his hand
	main.sound_sight.hush = 1.0
	_put(father, Vector3(-1.75, 0, 1.2), Vector3(-2.0, 0, 2.3), "reach")
	await _wait(0.7)
	_sting("sting_hit", -2.0)
	_look(_head(father), 0.16)
	main.scanner.feel(father, main.player.camera.global_position, 1.5)
	main._shock = 1.0
	await _wait(0.34)
	await _shot("41_his_hand")
	await _wait(0.9)
	await voice.say("f_there")
	# Ruth
	_put(ruth, Vector3(0.6, 0, 0.55), Vector3(-1.6, 0, 1.2), "fight")
	_sfx("body_fall", Vector3(-0.8, 0.5, 1.0), 4.0, _parts(["TableTop"]), 5.0)
	create_tween().tween_property(ruth, "global_position", Vector3(-0.35, 0, 0.95), 0.3)
	_put(father, Vector3(-1.0, 0, 1.1), Vector3(0.6, 0, 0.8), "fight")
	_fight.play()
	voice.say("r_leave")
	await _wait(1.4)
	await _shot("42_struggle")
	await _wait(1.8)
	_hush(0.45, 2.0)
	tension.volume_db = -30.0
	_tension = 1.0
	main.release_player()
	cinema.bars(false)
	may_click = true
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
	may_click = false
	may_use = false
	main.player.seated = true
	main.sound_sight.hush = 1.0
	_fight.stop()
	voice.quiet()
	var wound: Vector3 = father.spine.global_position
	_look(wound + Vector3(0, 0.15, 0), 0.12)
	main.scanner.feel(father, wound, 1.5)
	_sting("stab", 4.0)
	main._shock = 1.0
	var b := Blood.new()
	main.add_child(b)
	var out: Vector3 = (main.player.global_position - father.global_position)
	out.y = 0.25
	b.spray(wound + out.normalized() * 0.2, out.normalized(), 0.0)
	main.live.held_tint = Color(1.0, 0.1, 0.07) # it is on your hands
	father.act = "still"
	ruth.act = ""
	await _wait(0.34)
	await _shot("44_blood")
	await _wait(0.9)
	father.fall()
	await _wait(0.45)
	_sfx("body_fall", father.global_position + Vector3(0, 0.1, 0), 5.0, [], 3.5)
	main.fear.forced = 0.75
	await _wait(1.2)
	var pool := Blood.new()
	main.add_child(pool)
	pool.pool(Vector3(father.global_position.x, 0.012, father.global_position.z) + out.normalized() * 0.25, 0.85, 9.0)
	await _look(Vector3(wound.x, 0.05, wound.z) + out.normalized() * 0.5, 1.4)
	await _wait(1.6)
	await _shot("45_silence")
	create_tween().tween_property(main.fear, "forced", 0.12, 7.0)
	await _wait(3.0)
	_face(ruth, main.player.global_position)
	await _walk(ruth, [main.player.global_position + (ruth.global_position - main.player.global_position).normalized() * 0.85], 0.7)
	_face(ruth, main.player.global_position)
	ruth.act = "hand"
	_look(_head(ruth), 1.4)
	await voice.say("r_over")
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE HER HAND")
	main.hold_nothing()
	main.scanner.feel(ruth, ruth.elbow_r.global_transform * Vector3(0, -0.3, 0), 6.0) # her hand, and then all of her
	_look(_head(ruth) - Vector3(0, 0.25, 0), 1.6)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), -8.0)
	_hush(0.0, 6.0)
	await _wait(1.0)
	await _shot("46_her_hand")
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
				breath.play() # you walked right up to him
				_ambush_over(0.9, "f_mara")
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
		_sfx("keys_jingle", KEYS_AT, -4.0, [main.keys], 1.6)


# --- The bot: plays the game by itself so it can be tested --------------------------

func _bot_do(what: String) -> void:
	match what:
		"scan":
			main._do_scan()
		"hide":
			main.player.global_position = Vector3(3.45, 0.05, -1.6)
			_look(Vector3(3.45, 1.0, -2.65), 0.2)
			get_tree().create_timer(0.35).timeout.connect(main._toggle_grab)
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
