extends "res://scripts/story/lesson.gd"

# --- 0. The first click ---------------------------------------------------------
# It is told from here: the last room (house_last.gd). You will come back to it.

const Last := preload("res://scripts/house_last.gd")


func _prologue() -> void:
	main.place_player(Last.SEAT, Last.DISC, true, 1.12)
	await cinema.card("", "This story is about violence at home\nand a man who is feared by his children.", 3.6, 25)
	cinema.bars(true, 0.1)
	_hush(0.25, 0.5)
	await _wait(0.7)
	await voice.say("n_dark")
	cinema._black.color.a = 0.0
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE")
	await _wait(0.7)
	_shot("00_first_click")
	await voice.say("n_clicked")
	cinema.prompt("MOUSE     LOOK AROUND")
	await _wait(3.75)
	cinema.prompt("")
	await voice.say("n_starts")
	await cinema.black(1.0, 1.0)


var _crowd: Array = []            # [player, its light]: everybody at once
var _bell: AudioStreamPlayer3D
var _knocked := 0                 # how many times you have just knocked


func _school() -> void:
	main.scanner.clear()
	danny.foot_sound = "step_soft"
	var store: StaticBody3D = main.house.find_child("StoreDoor", true, false)
	if not from in ["bell", "blue", "bag", "knocks"]:
		await _the_lesson()
	_bag_to(School.BAG)
	if not from in ["blue", "bag", "knocks"]:
		await _the_bell()
	if not from in ["bag", "knocks"]:
		await _blue_steps(store)
	if from != "knocks":
		await _his_bag(store)
	else:
		main.place_player(Vector3(71.4, 0.05, -0.8), Vector3(69.0, 0, -0.4), true)
		_put(danny, Vector3(71.5, 0, -0.2), Vector3(70.0, 0, -0.4))
		cinema.black(0.0, 0.3)
	await _the_knocks()


## Ten past three. A loud place is a bright place, and then it goes home.
func _the_bell() -> void:
	_class_door(true)
	main.place_player(Vector3(64.6, 0.05, 0.95), Vector3(70.0, 0, -0.5), true)
	_hush(0.0, 0.5)
	_everybody(true)
	for c in _crowd:
		c[0].volume_db = -80.0
	_yard_doors(true)
	# two of them are still talking, by the lockers
	_put(main.kids[3], Vector3(66.75, 0, -0.62), Vector3(67.6, 0, -0.5))
	_put(main.kids[4], Vector3(67.5, 0, -0.5), Vector3(66.7, 0, -0.6))
	main.scanner.set_loud(1.0)
	if from == "bell":
		await cinema.card("FRIDAY, TEN PAST THREE", "SCHOOL", 1.8)
		await _wait(0.6)
	cinema.bars(true, 0.1)
	_the_bell_rings()
	_rings() # and all of the corridor answers it
	cinema.black(0.0, 0.08)
	for c in _crowd:
		c[1].base_db = 5.0
	_runs(0, 0.0, School.ROUND + [Vector3(61.2, 0, 0.1), Vector3(66, 0, 0.12), Vector3(75.8, 0, -0.3), Vector3(80, 0, -0.5)], 2.3)
	_runs(1, 2.0, [Vector3(61.5, 0, 2.15), Vector3(62.5, 0, 2.1), Vector3(62.7, 0, 1.1), Vector3(63.9, 0, 0.1), Vector3(75.8, 0, 0.35), Vector3(80, 0, 0.6)], 2.25)
	_runs(2, 2.3, School.ROUND + [Vector3(61.2, 0, 0.3), Vector3(64.0, 0, 0.25), Vector3(75.8, 0, 0.1), Vector3(80, 0, 0.0)], 2.5)
	await _wait(0.75)
	await _shot("01a_the_bell")
	await _wait(1.3)
	_sfx("locker", Vector3(67.1, 1.2, -1.05), [main.kids[4]], 2.0)
	await _wait(0.2)
	await _shot("01b_a_loud_place_is_a_bright_place")
	voice.say("n_loud")
	await _wait(2.4)
	for k in [[4, -0.35, 1.05], [3, 0.2, 0.9]]:
		_runs(k[0], 0.8 * (4 - k[0]), [main.kids[k[0]].global_position, Vector3(69.5, 0, k[1]), Vector3(75.8, 0, k[1]), Vector3(80, 0, k[1])], k[2])
	await _wait(2.25)
	_runs(0, 0.0, School.ROUND + [Vector3(61.2, 0, 0.0), Vector3(66, 0, -0.2), Vector3(75.8, 0, -0.35), Vector3(80, 0, -0.5)], 2.4)
	_runs(1, 0.6, School.ROUND + [Vector3(61.2, 0, 0.4), Vector3(66, 0, 0.1), Vector3(75.8, 0, 0.35), Vector3(80, 0, 0.6)], 2.4)
	# and out they go, and the light goes with them
	_look(Vector3(75.0, 1.3, 0.0), 1.6)
	for i in _crowd.size():
		var tw := create_tween()
		tw.tween_interval(0.5 * (3 - i))
		tw.tween_property(_crowd[i][0], "global_position", Vector3(83.0 + i, 1.2, 0.0), 8.0 - i).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _wait(4.35)
	await _shot("01c_out_they_go")
	await _wait(2.4)
	create_tween().tween_method(main.scanner.set_loud, 1.0, 0.0, 1.4)
	await _wait(1.0)
	_everybody(false)


## Every stroke of the bell goes down the corridor as a ring of light.
func _rings() -> void:
	for i in 5:
		main.scanner.scan(School.BELL, 15.0, 1.0)
		await _wait(0.8)


func _runs(k: int, wait: float, way: Array, pace: float) -> void:
	await _wait(wait)
	var kid: Node3D = main.kids[k]
	await _until(func(): return kid.nav_path.is_empty(), 5.0) # (not before the last one who looked like that has gone)
	if not kid.visible or kid.global_position.distance_to(way[0]) > 0.1:
		_put(kid, way[0], way[1])
	kid.watch = null
	kid.hold_at = {}
	await _walk(kid, way.slice(1), pace)
	_away(kid)


func _everybody(on: bool) -> void:
	if _crowd.is_empty():
		for i in 4:
			var p := _player_3d(3.0, 24.0)
			p.stream = main.Weather._loop("res://audio/school_crowd.wav")
			p.pitch_scale = [1.0, 1.07, 0.94, 1.12][i]
			_crowd.append([p, main.sound_sight.add_light(p, 5.5, 1.5)])
	for i in _crowd.size():
		var p: AudioStreamPlayer3D = _crowd[i][0]
		p.global_position = Vector3(61.6 + 4.1 * i, 1.2, 0.4 - 0.35 * (i % 3))
		_crowd[i][1].base_db = -60.0
		if on:
			p.play(4.4 * i)
		else:
			p.stop()


## (Every frame: they carry their light with them.)
func _crowd_moves() -> void:
	for c in _crowd:
		if c[0].playing:
			c[1].pos = c[0].global_position


func _yard_doors(open: bool) -> void:
	for n in ["SchoolDoorL", "SchoolDoorR"]:
		var d: StaticBody3D = main.house.find_child(n, true, false)
		if bool(d.get_meta("open")) != open:
			main.house.toggle_door(d)


func _class_door(open: bool) -> void:
	var d := _prop("ClassDoor")
	if bool(d.get_meta("open")) != open:
		main.house.toggle_door(d)


func _knocks(n: int, at: Vector3, kind := "locker_knock", parts := [], db := 0.0) -> void:
	for i in n:
		_sfx(kind, at, parts, db)
		await _wait(0.3)


## Your bag is in there, and it is dark.
func _his_bag(store: StaticBody3D) -> void:
	_hush(0.35, 1.0)
	_put(danny, Vector3(70.15, 0, -0.45), School.LAST_LOCKER)
	var dummy: Node3D = main.kids[1]
	_put(dummy, School.DUMMY, School.DOOR, "still")
	var ball := _prop("GymBall")
	ball.global_transform = Transform3D(Basis(), School.BALL)
	dummy.scale = Vector3.ONE * 1.12
	await _wait(0.1)
	dummy.process_mode = Node.PROCESS_MODE_DISABLED # (not even a breath)
	dummy.life.process_mode = Node.PROCESS_MODE_DISABLED
	if from == "bag":
		main.place_player(Vector3(67.5, 0.05, 0.3), Vector3(70.0, 0, -0.5), true)
	_class_door(false)
	await _wait(0.7)
	cinema.black(0.0, 0.4)
	await _raps(danny, 2, School.LAST_LOCKER, "locker_knock", [], 3.0)
	await _look(_head(danny), 1.0)
	await _wait(0.5)
	await _raps(danny, 2, School.LAST_LOCKER, "locker_knock", [], 3.0)
	voice.say("d_here")
	await _shot("02_danny_knocks")
	main.release_player()
	cinema.bars(false)
	cinema.prompt("W A S D     WALK TO DANNY")
	var t := 0.0
	while main.player.global_position.distance_to(danny.global_position) > 1.9:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 4.0:
			t = 0.0
			_raps(danny, 2, School.LAST_LOCKER, "locker_knock", [], 3.0)
			if bot:
				await _bot_go(Vector3(69.0, 0, 0.3))
	cinema.prompt("")
	danny.hold_at = {}
	_face(danny, main.player.global_position)
	await _look(_head(danny), 0.8)
	await voice.say("d_bag")
	await _wait(0.3)
	_walk(danny, [Vector3(72.35, 0, -0.75)], 0.9)
	await _look(School.DOOR + Vector3(0.47, 1.2, 0), 1.0)
	await voice.say("d_light")
	await _shot("03_the_storeroom")
	may_use = true
	cinema.prompt("E     OPEN THE DOOR")
	voice.say("n_wolf")
	if bot:
		await _wait(1.5)
		await _bot_go(Vector3(71.5, 0, -0.75))
		await _look(School.DOOR + Vector3(0.6, 1.1, 0), 0.4)
		_press(KEY_E)
	await _until(func(): return store.get_meta("open"), 600.0)
	may_use = false
	cinema.prompt("")
	await _wait(0.6)
	cinema.prompt("SPACE     CLICK, AND FIND HIS BAG")
	# in there, at the end of the room, somebody is standing
	var clicks: int = _seen.get("scan", 0)
	if bot:
		await _bot_go(Vector3(71.7, 0, -2.5))
		await _look(School.DUMMY + Vector3(0, 1.3, 0), 0.3)
		_press(KEY_SPACE)
	await _until(func(): return main.player.global_position.z < -1.9 and int(_seen.get("scan", 0)) > clicks, 600.0)
	await _wait(main.player.global_position.distance_to(School.DUMMY) / 12.0 + 0.1)
	_sting("sting_soft", -7.0)
	_look(School.DUMMY + Vector3(0, 1.45, 0), 0.5)
	await _wait(0.95)
	await _shot("04_somebody_is_standing_there")
	await _wait(0.7)
	await voice.say("d_somebody")
	await _wait(0.95)
	await voice.say("n_breathe")
	may_use = true
	await _find_his_bag()
	may_use = false
	await _wait(0.5)
	# feet, in the corridor. Somebody thinks this is funny
	var door_at := School.DOOR + Vector3(0.47, 1.1, 0.0)
	var yard: StaticBody3D = _prop("SchoolDoorL")
	_put(main.kids[2], Vector3(77.2, 0, 0.45), Vector3(71.5, 0, 0.45))
	_put(main.kids[0], Vector3(78.1, 0, 0.45), Vector3(71.5, 0, 0.45))
	main.house.toggle_door(yard) # they come in out of the rain
	get_tree().create_timer(2.0, false).timeout.connect(func(): main.house.toggle_door(yard))
	await _wait(0.5)
	_walk(main.kids[0], [Vector3(75.6, 0, 0.45), Vector3(72.2, 0, 0.1)], 2.1)
	_walk(danny, [Vector3(70.6, 0, 0.3)], 1.8)
	await _walk(main.kids[2], [Vector3(75.4, 0, 0.4), Vector3(71.9, 0, -0.95)], 2.2)
	_look(door_at, 0.35)
	main.house.toggle_door(store)
	await _wait(0.35)
	_sfx("slam", door_at, [store], -3.0)
	store.set_meta("locked", "knock")
	await _wait(0.5)
	_sfx("unlock", door_at, [store], 4.0)
	await voice.say("k_dark")
	for k in [[2, 2.4], [0, 2.2]]:
		_walk(main.kids[k[0]], [Vector3(66.0, 0, 0.1), School.ROUND[1], School.ROUND[0]], k[1])
	voice.say("d_hey")
	_hush(0.75, 2.0)
	await _wait(1.75)
	_walk(danny, [Vector3(64.0, 0, -0.2), School.ROUND[1]], 2.2) # after them, as far as the corner
	await _wait(2.4)
	for k in [0, 2]:
		_away(main.kids[k])
	await voice.say("n_frighten")
	# nothing happens. Then something rolls
	await _wait(2.25)
	await _rolls()
	await _wait(1.2)
	await _walk(danny, [Vector3(62.0, 0, 0.1), Vector3(70.0, 0, 0.1), Vector3(71.45, 0, -0.75)], 2.3)
	_face(danny, door_at)
	await _raps(danny, 2, door_at, "knock", [store], 2.0)
	_look(door_at, 0.8)
	await voice.say("d_key")
	may_use = true
	_seen.erase("use")
	cinema.prompt("E     KNOCK ON THE DOOR")
	t = 0.0
	while true: # he waits until you knock back
		await get_tree().process_frame
		t += get_process_delta_time()
		if _seen.has("use") or _seen.has("locked"):
			_seen.erase("use")
			_seen.erase("locked")
			if main.player.global_position.distance_to(School.DOOR + Vector3(0.47, 0, 0)) < 1.9:
				break
		if t > 7.0:
			t = 0.0
			_raps(danny, 2, door_at, "knock", [store], 2.0)
		if bot and t > 1.5:
			await _bot_go(Vector3(71.5, 0, -2.4))
			await _look(door_at, 0.3)
			_press(KEY_E)
	may_use = false
	cinema.prompt("")
	await _shot("06_knock_back")
	await _wait(0.5)
	store.remove_meta("locked")
	_sfx("unlock", door_at, [store], 4.0)
	await _wait(0.7)
	main.house.toggle_door(store)
	_hush(0.35, 1.5)
	cinema.bars(true, 1.0)
	main.player.led_speed = 1.1
	main.player.led = PackedVector3Array([Vector3(71.48, 0.05, -1.75), Vector3(71.45, 0.05, -0.75)])
	_walk(danny, [Vector3(71.5, 0, 0.1)], 0.8)
	await _until(func(): return main.player.led.is_empty(), 6.0)


func _find_his_bag() -> void:
	var bag: Node3D = main.house.find_child("SchoolBag", true, false)
	var apple: Node3D = main.house.find_child("BagApple", true, false)
	if bag.global_position.y < -10.0: # (you have been here before)
		return
	cinema.prompt("SPACE     CLICK, AND FIND HIS BAG")
	_seen.erase("bag")
	var near := false
	var t := 0.0
	while not _seen.has("bag"):
		await get_tree().process_frame
		t += get_process_delta_time()
		if not near and main.player.global_position.distance_to(bag.global_position) < 1.5:
			near = true
			cinema.prompt("E     PICK IT UP")
		if bot and t > 0.8:
			await _bot_go(Vector3(73.6, 0, -5.8))
			await _look(bag.global_position + Vector3(0, 0.3, 0), 0.3)
			_press(KEY_SPACE)
			await _wait(0.85)
			await _shot("05_his_bag")
			_press(KEY_E)
			await _wait(0.2)
			if not _seen.has("bag"):
				print("ERROR: the bot could not pick up the bag")
				_seen["bag"] = 1
	cinema.prompt("")
	# up it comes, and it stays at your side until he has it again
	await main.take(bag)
	_sfx("cloth", bag.global_position + Vector3(0, 0.4, 0), [bag], 4.0)
	main.live.touch(apple, 2.6) # (through the cloth)
	await _wait(0.7)
	await voice.say("n_apple")


## A ball comes off the rack behind you, by itself. (Somebody has slammed a door.)
func _rolls() -> void:
	var ball: Node3D = main.house.find_child("GymBall", true, false)
	var at: Vector3 = main.player.global_position
	var x := clampf(at.x - 0.2, 70.9, 72.9)
	var stops := Vector3(x, 0.0, clampf(at.z - 0.75, -5.6, -2.4))
	var a := School.BALL + Vector3(0.34, 0, 0)
	_sfx("land_soft", ball.global_position, [ball], -6.0) # (something has let go of it)
	var off := create_tween().set_parallel()
	off.tween_property(ball, "global_position", a, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	off.tween_property(ball, "rotation:z", -0.34 / 0.12, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await off.finished
	for hop in [[Vector3(70.95, 0, -4.2), 3.0, 0.0], [Vector3(71.15, 0, -4.1), 1.5, 0.22], [Vector3(71.25, 0, -4.05), -1.0, 0.08]]:
		var from_: Vector3 = a
		var high: float = hop[2]
		var tw := create_tween()
		tw.tween_method(func(k: float):
			var on := from_.lerp(hop[0], k)
			on.y = on.y + high * 4.0 * k * (1.0 - k) if high > 0.0 else lerpf(from_.y, hop[0].y, k * k)
			ball.global_position = on, 0.0, 1.0, Rhythm.leaps(high) if high > 0.0 else Rhythm.falls(from_.y - hop[0].y))
		await tw.finished
		_sfx("land_ball", ball.global_position, [ball], hop[1])
		a = hop[0]
	_look(a, 0.7)
	var roll := create_tween().set_parallel()
	roll.tween_property(ball, "global_position", stops, 3.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	roll.tween_property(ball, "rotation:z", ball.rotation.z - (stops - a).length() / 0.12, 3.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	for i in 9: # (it is there for as long as it can be heard)
		_sfx("land_soft", ball.global_position, [ball], 0.0 - 1.5 * i)
		await _wait(0.34)


## What he wanted to know, and what he teaches you for it.
func _the_knocks() -> void:
	_face(danny, main.player.global_position)
	await _look(_head(danny), 0.8)
	# you give him the bag. His hand comes back too quickly
	var bag := _prop("SchoolBag")
	if main.held != bag: # (tests)
		_bag_to(School.BAG)
		main.take(bag)
	var between: Vector3 = main.player.global_position.lerp(danny.global_position, 0.5) + Vector3(0, 0.78, 0)
	var gives: Array = main.you.with(bag, bag.get_meta("holder").right, between)
	gives[1]["t"] = 0.6
	main.you.hold_at = {bag.get_meta("holder").right: gives}
	_sfx("cloth", between, [bag], 2.0)
	await _wait(0.45)
	await _takes(danny, bag, true, 0.5)
	main.you.hold_at = {}
	main.scanner.feel(danny, danny.hand_r.global_position, 1.8, false, 0.42) # your fingers, and his wrist
	await _wait(0.45)
	danny.hold(bag, false)
	danny.life.flinch()
	await _shot("07_his_wrist")
	await _wait(0.5)
	await voice.say("d_fell")
	await _wait(0.85)
	await voice.say("d_scared")
	await voice.say("d_listen")
	await _wait(1)
	await voice.say("d_anyhouse")
	await _wait(0.4)
	await voice.say("n_compliment")
	# the lockers
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(69.55, 0.05, -0.35)])
	_walk(danny, [Vector3(70.75, 0, -0.1), Vector3(70.7, 0, -0.45)], 0.8)
	await _until(func(): return main.player.led.is_empty() and danny.nav_path.is_empty(), 6.0)
	main.player.seated = true
	_face(danny, main.player.global_position)
	_look(_head(danny), 0.8)
	await voice.say("d_code")
	for k in [["d_one", 1], ["d_two", 2], ["d_three", 3]]:
		_face(danny, School.LAST_LOCKER)
		_look(School.LAST_LOCKER, 0.5)
		await _wait(0.3)
		await _raps(danny, k[1], School.LAST_LOCKER, "locker_knock", [], 3.0)
		_face(danny, main.player.global_position)
		_look(_head(danny), 0.5)
		if k[1] == 3:
			get_tree().create_timer(0.55, false).timeout.connect(_shot.bind("08_three_knocks"))
		await voice.say(k[0])
		await _wait(0.35)
	danny.hold_at = {}
	await _you_knock(2, "d_younow", "d_two")
	await _you_knock(3, "d_andhide", "d_three")
	_laughs(danny)
	await voice.say("d_good")
	await _wait(0.6)
	await voice.say("n_who")
	await _wait(0.4)
	_look(_head(danny), 0.8)
	await voice.say("d_over")
	await voice.say("d_nice")
	await _wait(0.5)
	voice.say("n_danny")
	await _wait(6.4)
	await cinema.black(1.0, 2.0)
	_away(main.kids[1])
	main.kids[1].scale = Vector3.ONE * 0.84
	await _wait(0.4)
	danny.watch = null
	main.player.seated = false
	await voice.say("d_five")
	await _wait(0.7)


## Knock `n` times on the locker (E), and then leave it at that. If it is another number, he says it again.
## You can begin while he is still asking: your fist is there already, and a knock is heard as you press.
func _you_knock(n: int, asks: String, again: String) -> void:
	var door := School.LAST_LOCKER + Vector3(-0.36, 0, 0)
	var said := [false]
	var ask := func():
		await voice.say(asks)
		said[0] = true
	may_use = true
	ask.call()
	while true:
		main.you.poise(door, Vector3.BACK)
		cinema.prompt("E     KNOCK")
		_look(School.LAST_LOCKER + Vector3(-0.35, 0, 0), 0.5)
		_seen.erase("use")
		var count := 0
		var quiet := 0.0
		if bot:
			for i in n: # (quickly: none of them may get lost)
				get_tree().create_timer(0.5 + 0.14 * i, false).timeout.connect(_press.bind(KEY_E))
		while count == 0 or quiet < (0.7 if count >= n else 1.2):
			await get_tree().process_frame
			quiet += get_process_delta_time()
			var presses := int(_seen.get("use", 0))
			if presses == 0:
				continue
			_seen.erase("use")
			quiet = 0.0
			for i in presses:
				count += 1
				main.you.rap(func():
					_sfx("locker_knock", door, [], 1.0)
					main.scanner.add_touch(door + Vector3(0, 0, -0.01), 0.5, 1.0))
			if count >= n:
				cinema.prompt("")
		if bot: # (a test counts them)
			print("knock: %d of %d" % [count, n])
		main.you.unpoise()
		_look(_head(danny), 0.5)
		if count == n:
			break
		danny.life.shake_head()
		await _wait(0.4)
		await _raps(danny, n, School.LAST_LOCKER, "locker_knock", [], 3.0)
		await voice.say(again)
	cinema.prompt("")
	may_use = false
	await _until(func(): return said[0], 4.0)


func _the_bell_rings() -> void:
	if _bell == null:
		_bell = _player_3d(3.4, 26.0)
		_bell.stream = load("res://audio/school_bell.wav")
		_bell.global_position = School.BELL
		main.sound_sight.add_light(_bell, 7.0, 1.6)
	_bell.play()


func _the_bell_stops() -> void:
	_bell.stop()


# --- 1b. Blue steps ------------------------------------------------------------------
# Danny wants to win, once. What it teaches: everybody's steps are white, and his are not. It is
# how you will know, tonight, who is coming.

func _blue_steps(store: StaticBody3D) -> void:
	var bag := _prop("SchoolBag")
	var lily: Node3D = main.kids[LILY]
	var sam: Node3D = main.kids[SAM]
	_hush(0.15, 0.6)
	create_tween().tween_method(main.scanner.set_loud, 0.0, 0.26, 1.5) # (they are still out there, in the yard)
	main.prints = 3.2
	_yard_doors(true)
	cinema.bars(true)
	if from == "blue":
		main.place_player(Vector3(64.6, 0.05, 0.95), Vector3(70.0, 0, 0), true)
		cinema.black(0.0, 0.3)
	main.player.led_speed = 1.0
	main.player.led = PackedVector3Array([Vector3(66.0, 0.05, 0.1)])
	# the last of them go by
	_runs(BEN, 0.0, School.ROUND + [Vector3(61.0, 0, -0.7), Vector3(66.0, 0, -0.74), Vector3(75.8, 0, -0.35), Vector3(81.0, 0, -0.6)], 1.7)
	_runs(TOM, 0.7, School.ROUND + [Vector3(61.0, 0, 0.8), Vector3(66.0, 0, 1.05), Vector3(75.8, 0, 0.35), Vector3(81.0, 0, 0.7)], 1.65)
	await _wait(1.2)
	_look(Vector3(69.5, 0.35, 0.0), 1.4)
	await voice.say("n_steps")
	await _shot("01d_white_steps")
	main.player.seated = true
	# and three who think you don't know. One of them is on his toes
	danny.step_scale = 0.8
	for p in [[lily, 58.95, -2.5], [sam, 58.5, -3.0], [danny, 59.0, -3.5]]:
		_put(p[0], Vector3(p[1], 0, p[2]), School.ROUND[1])
	danny.hold(bag, true, {"kind": "back", "at_once": true})
	main.prints = 4.5
	_walk(lily, [School.ROUND[1], Vector3(61.4, 0, 0.8), Vector3(65.8, 0, 1.1), Vector3(68.2, 0, 0.9)], 1.7)
	_walk(sam, [School.ROUND[1], Vector3(61.2, 0, -0.65), Vector3(66.0, 0, -0.74), Vector3(68.2, 0, -0.74)], 1.7)
	_walk(danny, [School.ROUND[1], Vector3(61.4, 0, -0.5), Vector3(65.4, 0, -0.72), Vector3(67.2, 0, -0.45), Vector3(68.7, 0, 0.0)], 1.35)
	await _wait(2.4)
	await voice.say("n_except")
	await _until(func(): return danny.nav_path.is_empty() and sam.nav_path.is_empty() and lily.nav_path.is_empty(), 9.0)
	await _shot("01e_blue_steps")
	# round they go
	_walk(danny, [Vector3(68.0, 0, 0.45), Vector3(67.8, 0, 1.0)], 1.1)
	await _walk(lily, [Vector3(68.9, 0, 0.6), Vector3(68.5, 0, 0.0)], 1.6)
	_walk(sam, [Vector3(67.4, 0, -0.5), Vector3(67.5, 0, 0.3), Vector3(67.9, 0, 1.0)], 1.7)
	await _walk(danny, [Vector3(68.9, 0, 0.8), Vector3(69.0, 0, -0.5), Vector3(68.0, 0, -0.76)], 1.35)
	await _until(func(): return sam.nav_path.is_empty(), 4.0)
	for p in [danny, lily, sam]:
		_face(p, main.player.global_position)
		p.life.act_out([{"t": 0.3, "l": "mouth"}, {"t": 30.0, "l": "mouth"}])
	await _wait(0.5)
	await voice.say("v_principal")
	_giggles(LILY)
	var said := {}
	while true:
		var i := await _turn_to(func(): return [_head(danny), _head(lily), _head(sam)], "MOUSE     WHICH ONE IS DANNY?", 0.8, 9.0, said)
		if i == 0:
			break
		said[i] = true
		_giggles([0, LILY, SAM][i])
		await voice.say(["", "l_nope", "s_nope"][i])
		for k in 3: # he cannot stand still either
			_on_his_spot(danny)
			await _wait(0.35)
	for p in [danny, lily, sam]:
		p.life.act_out([{"t": 0.3, "l": "free", "r": "free"}])
	await voice.say("m_know")
	await _shot("01f_i_know_your_steps")
	voice.say("l_again")
	await _wait(0.6)
	_giggles(LILY)
	_giggles(SAM)
	await _wait(1.3)
	for k in [[lily, 1.0], [sam, 0.4]]:
		_runs(LILY if k[0] == lily else SAM, 0.2, [k[0].global_position, Vector3(71.0, 0, k[1]), Vector3(75.8, 0, k[1] * 0.35), Vector3(81.0, 0, k[1])], 1.5)
	danny.step_scale = 1.0
	_walk(danny, [Vector3(67.5, 0, -0.35)], 1.0)
	_after(danny, func(): return danny.nav_path.is_empty(), 3.0)
	await voice.say("d_toes")
	_face(danny, main.player.global_position)
	await voice.say("m_blue")
	await voice.say("d_hop")
	for k in 3:
		await _hops(danny, danny.global_position + Vector3(0.12, 0, 0.3))
	voice.say("m_silly")
	await _shot("01g_blue_and_silly")
	await _wait(1.4)
	await voice.say("d_limp")
	await _he_limps()
	await voice.say("m_limp")
	await _wait(0.3)
	await voice.say("n_limp")
	await _wait(0.6)
	await _they_take_his_bag(store, bag)
	main.prints = 0.0


func _on_his_spot(p: Node3D) -> void:
	main._on_step(p.global_position + p.global_basis * Vector3(randf_range(-0.12, 0.12), 0, 0), randf() < 0.5, p)


func _hops(p: Node3D, to: Vector3) -> void:
	await p.hop(to, 0.24)
	for right in [true, false]:
		main._on_step(to + p.global_basis * Vector3(0.08 if right else -0.08, 0, 0), right, p)
	await _wait(0.16)


## One foot, and then the other one, dragged after it. Down the corridor and back.
func _he_limps() -> void:
	var limp: float = danny.limp
	danny.limp = 0.6
	_after(danny, func(): return danny.nav_path.is_empty(), 7.0)
	for to in [Vector3(69.2, 0, -0.5), Vector3(67.8, 0, -0.1)]:
		while danny.global_position.distance_to(to) > 0.3:
			var step: Vector3 = (to - danny.global_position).normalized() * 0.34
			danny.life.lean = 0.5
			await _walk(danny, [danny.global_position + step], 0.75)
			await _wait(0.16)
			_sfx("knock", danny.global_position, [], -9.0) # (his heel: he does it very well)
			await _wait(0.2)
	danny.limp = limp
	_face(danny, main.player.global_position)
	await _shot("01h_what_if_i_limp")


## Tom has been laughed at, and Danny asked the question.
func _they_take_his_bag(store: StaticBody3D, bag: Node3D) -> void:
	var tom: Node3D = main.kids[TOM]
	var ben: Node3D = main.kids[BEN]
	_put(tom, School.ROUND[0], School.ROUND[1])
	_put(ben, School.ROUND[0] + Vector3(-0.4, 0, -0.8), School.ROUND[1])
	_walk(ben, [School.ROUND[1], Vector3(61.2, 0, 0.4), Vector3(66.4, 0, 1.1), Vector3(71.0, 0, 0.3)], 2.3)
	voice.say("tm_fetch")
	await _walk(tom, [School.ROUND[1], Vector3(61.0, 0, -0.5), Vector3(65.6, 0, -0.74), danny.global_position + Vector3(-0.35, 0, -0.35)], 2.3)
	_face(tom, danny.global_position)
	await _takes(tom, bag, true, 0.32)
	_sfx("cloth", danny.global_position + Vector3(0, 0.8, 0), [], 6.0)
	danny.life.flinch()
	_after(tom, func(): return tom.nav_path.is_empty(), 5.0)
	main.house.toggle_door(store)
	get_tree().create_timer(0.7, false).timeout.connect(func(): voice.say("d_giveit"))
	await _walk(tom, [Vector3(69.5, 0, -0.3), Vector3(70.9, 0, -0.25), Vector3(71.4, 0, -0.7)], 2.3) # (round the open door)
	_face(tom, Vector3(72.0, 0, -5.0))
	_walk(danny, [Vector3(69.0, 0, -0.1), Vector3(70.5, 0, -0.4)], 2.0)
	tom.hold_at[true] = [tom.global_position + Vector3(-0.35, 0.75, 0.3), {"t": 0.3}] # he swings it back, and lets go
	await _wait(0.3)
	tom.hold_at[true] = [tom.global_position + Vector3(0.1, 1.1, -0.6), {"t": 0.2, "hard": 2.0}]
	await _wait(0.2)
	tom.let_go(bag)
	tom.hold_at = {}
	await _flies(bag, School.BAG + Vector3(-0.7, 0.12, 0.6), 0.35, Vector3(1.2, 2.2, 0.0))
	_sfx("land_soft", bag.global_position, [bag], 8.0)
	await _flies(bag, School.BAG, 0.06, Vector3(0, deg_to_rad(24.0), 0))
	_sfx("bump", School.BAG + Vector3(0, 0.2, 0), [bag], 8.0)
	await _shot("01i_fetch")
	_bag_to(School.BAG)
	main.house.toggle_door(store)
	await _wait(0.3)
	_sfx("slam", School.DOOR + Vector3(0.47, 1.1, 0.0), [store], -5.0)
	for k in [[TOM, 0.3], [BEN, -0.2]]:
		_giggles(k[0])
		_runs(k[0], 0.25, [main.kids[k[0]].global_position, Vector3(75.8, 0, k[1]), Vector3(82.0, 0, k[1])], 2.3)
	await _wait(1.2)
	create_tween().tween_method(main.scanner.set_loud, 0.26, 0.0, 2.6)
	_look(Vector3(75.0, 1.2, 0.0), 1.5)
	await _wait(1.2)
	await cinema.black(1.0, 0.9)
	_yard_doors(false)
	await voice.say("n_home")
	main.place_player(Vector3(66.0, 0.05, 0.1), Vector3(75.0, 0, 0), true)
