extends "res://scripts/story/her_song.gd"


const AT_YOUR_BACK := Vector3(15.12, UP, 1.45) # where he stands while you dance: at your back, by the records

# --- 7. Her room ----------------------------------------------------------------
# Who wants what:
#   Ruth         has a hand on her face that is not hers, and does not want it talked about. She has
#                had a plan since winter, and one thing is missing in it. She is making up her mind.
#   Danny        wants everybody to laugh again. He has saved what is left of his school bag.
#   you          want to be of use.
#   their father sits on the edge of his bath with the tap open, and listens through it. He does not
#                come into their rooms. Once: the song is so loud that nobody hears him, and he is
#                standing behind you, dripping.


var _spines: Array = []          # the records in their row: [x, the record]


var _spine := -1                 # the one under your finger
var _take := false               # (the bot: E)


## You run your finger along their backs: each one you touch shows, in the colour that is in it.
func _choose_a_record() -> StaticBody3D:
	_collect_spines()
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
			var at := Vector3(14.15 + 0.62 * sin(t * 0.9), UP + 0.5, main.house.RECORDS_Z)
			main.player.look_at(Vector3(at.x, main.player.global_position.y, at.z), Vector3.UP)
			main.player.camera.rotation.x = -0.58
			_take = t > 5.4
			if t > 2.6 and not shot:
				shot = true
				await _shot("42_the_records")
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
	if at.y < UP + 0.12 or at.y > UP + 0.86 or at.x < _spines[0][0] - 0.1 or at.x > _spines[-1][0] + 0.1:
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
	main.scanner.add_touch(Vector3(r.global_position.x, UP + 0.5, main.house.RECORDS_Z), 0.17, 0.6)
	if heard:
		_sfx("flick", r.global_position + Vector3(0, 0, 0.16), [], randf_range(-3.0, 2.0))


## Whichever you take, it is that one. Out of its sleeve, onto the plate, and the needle comes down.
func _play_it(record: StaticBody3D) -> void:
	var sleeve: Node3D = main.house.find_child("Sleeve", true, false)
	var disc: Node3D = main.house.find_child("Disc", true, false)
	var arm: Node3D = main.house.find_child("ToneArm", true, false)
	var tint := Color.from_hsv(fposmod(_hue_of(_spine), 1.0), 0.5, 1.0)
	main.song.hue = _hue_of(_spine)
	# you pull it out of the row, and it is in your hand
	sleeve.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), record.global_position)
	record.set_meta("home", record.global_position)
	main.live.forget(record) # (it is the same one)
	main.scanner.forget(record)
	record.global_position.y = -30.0
	main.player.hold_point.position = Vector3(0.04, -0.2, -0.46)
	get_tree().create_timer(0.55, false).timeout.connect(func(): _sfx("sleeve", sleeve.global_position, [], 3.0))
	main.live.touch(sleeve, 0.7, tint)
	await main.take(sleeve, {"at": Vector3(-0.15, 0.02, 0), "along": Vector3.RIGHT})
	main.live.forget(sleeve)
	await _wait(0.45)
	_walk(ruth, [Vector3(14.72, UP, 1.5)], 0.6)
	_look(Vector3(14.3, UP + 0.8, 1.3), 1.0)
	await _wait(1.1)
	await _shot("42b_that_one")
	# she takes it from you, by its edge
	_face(ruth, main.player.global_position.lerp(sleeve.global_position, 0.5))
	await _wait(0.3)
	var by_left := {"at": Vector3(0.15, -0.03, 0), "along": Vector3.LEFT}
	await _takes(ruth, sleeve, false, 0.7, by_left)
	_sfx("sleeve", sleeve.global_position, [], -4.0)
	_face(ruth, Vector3(14.6, UP, 0.9))
	var before_her := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(14.6, UP + 1.03, 1.2))
	ruth.hold_at[false] = ruth.with(sleeve, false, before_her)
	ruth.glance(sleeve, 3.0)
	await voice.say("r_thatone")
	await _wait(0.4)
	await voice.say("r_anna") # (the name he says at night, when he hears this song: story/night.gd)
	await _wait(0.5)
	await _look(_head(ruth), 0.8)
	await voice.say("r_booth")
	_face(danny, ruth.global_position)
	await voice.say("d_notallowed")
	await _wait(0.4)
	await voice.say("r_onesong")
	# out of the sleeve, by its rim; and Danny gets to hold the empty one
	_look(sleeve.global_position + Vector3(0.05, 0.0, 0), 0.8)
	_walk(danny, [Vector3(13.86, UP, 1.52)], 0.7)
	disc.global_transform = sleeve.global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	await _takes(ruth, disc, true, 0.6)
	_sfx("sleeve", disc.global_position, [], 5.0)
	var out: Array = ruth.with(disc, true, before_her * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.33, 0.03, 0.02)))
	out[1]["t"] = 0.75
	ruth.hold_at[true] = out
	await _wait(0.8)
	_look(main.house.DISC_AT + Vector3(-0.1, 0.0, 0), 1.0)
	_face(danny, sleeve.global_position)
	ruth.hold_at[false] = ruth.with(sleeve, false, Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(14.33, UP + 0.98, 1.24)))
	_hands_him_the_sleeve(sleeve)
	await _lays(ruth, disc, Transform3D(Basis(), main.house.DISC_AT + Vector3(0, 0.005, 0)), 1.1)
	_sfx("flick", main.house.DISC_AT, [disc], 6.0)
	# the arm: she lifts it by its head, over, and down
	var head := Vector3(0.0, 0.014, 0.214)
	ruth.hold_at[true] = [[arm, head], {"grip": "pinch", "tip": ruth.arms.pinch(true), "aim": Vector3.DOWN, "t": 0.6}]
	await _wait(0.7)
	_sfx("flick", arm.to_global(head), [arm.get_child(1)], 4.0)
	var tw := create_tween()
	tw.tween_property(arm, "rotation", Vector3(-0.1, 0.0, 0.0), 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arm, "rotation", Vector3(-0.1, -0.62, 0.0), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arm, "rotation", Vector3(0.0, -0.62, 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_sfx("needle_down", main.song.global_position, [arm.get_child(1)], 4.0)
	main.song.play(0.0, SOFT)
	ruth.hold_at = {}
	await _wait(0.8)


func _hands_him_the_sleeve(sleeve: Node3D) -> void:
	await _until(func(): return danny.nav_path.is_empty(), 3.0)
	await _takes(danny, sleeve, true, 0.7, {"at": Vector3(-0.15, 0.06, 0), "along": Vector3.RIGHT})
	ruth.hold_at.erase(false)
	await _wait(0.2)
	_face(danny, Vector3(13.8, UP, 0.9))
	await _wait(0.35)
	await _lays(danny, sleeve, Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, PI / 2), Vector3(13.95, UP + 0.775, 0.97)), 0.9)
	_sfx("sleeve", sleeve.global_position, [sleeve], -4.0)


# The telephone. Who wants what:
#   Ruth        wants a grown-up in this house tonight. She cannot call: he would hear her voice.
#   her father  cut the line when the storm began. He is at the table, humming, and he hears the
#               receiver leave its hook. He gets there without a sound, takes the other end, and waits.
#               Nothing shows him until he breathes out.
#   you         want your mother.
func _the_telephone() -> void:
	var receiver: Node3D = main.house.find_child("Receiver", true, false)
	var hook := receiver.global_transform
	main.set_tv(false)
	main.scanner.clear()
	main.place_player(Vector3(5.45, 0.05, -0.15), Vector3(6.3, 0, -0.1), true)
	main.fire.burn = 0.16
	_put(ruth, Vector3(6.25, 0, -0.1), Vector3(5.4, 0, -0.15))
	_put(father, Vector3(0.5, 0, -0.02), Vector3(1.5, 0, -1.4))
	ruth.life.hold = false
	hum.play()
	_hush(0.0, 0.5)
	await cinema.black(0.0, 1.4)
	_look(_head(ruth), 0.6)
	await voice.say("r_phone")
	ruth.foot_sound = "step_soft"
	_walk(ruth, [Vector3(10.0, 0, 0), Vector3(10.62, 0, 0.9), Vector3(10.75, 0, 2.6), Vector3(12.0, 0, 3.8), Vector3(14.8, 0, 3.9)], 1.25) # (round the chair in the kitchen)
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
			_press(KEY_SPACE)
			await _bot_go(Vector3(4.8, 0, -0.15))
			await _look(main.house.PHONE_AT, 0.4)
			await _wait(0.8)
			await _shot("27b_the_telephone")
			_press(KEY_E)
			await _wait(0.2)
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	main.scanner.start_fade()
	cinema.bars(true, 1.5)
	# to your ear
	_look(main.house.PHONE_AT + Vector3(0, -0.02, 0), 0.8)
	await main.you.takes(receiver)
	_sfx("phone_lift", receiver.global_position, [])
	main.you.at_your_head(true, Transform3D(Basis(Vector3.BACK, -0.22) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, -1.0), Vector3(0.17, -0.06, -0.24)), 0.8)
	await _wait(0.7)
	hum.stop() # he has heard it leave its hook
	_hush(1.0, 1.2)
	father.step_scale = 0.0 # (whoever clicks now, sees him come)
	smelt = 0.0
	var his := Vector3(3.93, 0.95, 0.36)
	_to_the_other_end(his)
	await _wait(0.4)
	await voice.say("n_firstring")
	await _wait(1.3)
	await voice.say("n_tone")
	await _wait(0.8)
	# the cord: down from the telephone, along the wall, and round the corner
	var bends: Array[Vector3] = [main.house.PHONE_AT + Vector3(-0.03, -0.13, -0.01), Vector3(4.68, 0.78, 0.5), Vector3(4.4, 0.66, 0.47), Vector3(4.14, 0.78, 0.42), his + Vector3(0.02, 0.0, 0.0)]
	var curve := Curve3D.new()
	for i in bends.size():
		var along: Vector3 = (bends[mini(i + 1, bends.size() - 1)] - bends[maxi(i - 1, 0)]) * 0.2
		curve.add_point(bends[i], -along, along)
	voice.say("n_cord")
	var finger := {"grip": "point", "tip": main.you.arms.tips(false), "palm": Vector3(0, -0.7, 0.4), "aim": Vector3(-0.5, -0.15, 0.6)}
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
		if i < 24: # (your finger goes no further than the corner. The cord does)
			main.you.hold_at[false] = [b + Vector3(0, 0.012, -0.006), finger.merged({"t": 0.5 if i == 0 else 0.16})]
		main.scanner.add_touch(b, 0.1, 0.5)
		if i % 4 == 0:
			_look(b, 0.5)
		if i % 9 == 4:
			_sfx("flick", b, [], -6.0)
		await _wait(0.13 if i < 30 else 0.2)
	await _shot("27c_the_cord")
	# and there it stops, in the air. Nothing. And then he has to breathe
	_dread(-14.0, 1.0)
	await _wait(1.5)
	_loud(breath, 3.0)
	smelt = 0.7
	_one_breath()
	_sting("sting_soft", -4.0)
	await _look(_head(father), 0.55)
	await _shot("27d_the_other_end")
	await _wait(1.2)
	father.watch = main.player.camera
	voice.say("f_late")
	await _wait(1.1)
	await _shot("27e_late")
	await _wait(1.6)
	_dread(-60.0, 0.6)
	await cinema.black(1.0, 0.5)
	_loud(breath, BREATH_DB)
	father.hold_at = {}
	smelt = 1.0
	main.you.let_go(receiver)
	main.you.stops()
	receiver.global_transform = hook
	await _wait(0.8)


func _to_the_other_end(his: Vector3) -> void:
	var there := Vector3(3.5, 0, 0.66)
	await _walk(father, main.stalker.way(father.global_position, there), 0.62)
	_face(father, Vector3(4.5, 0, 0.0))
	father.act = "still"
	father.hold_at = {true: [his, {"grip": 0.008, "tip": father.arms.fist(true, 0.008), "stay": true}]}


var _bath: AudioStreamPlayer3D    # the water: while it runs he cannot hear them, they think


func _collect_spines() -> void:
	_spines.clear()
	for r in main.house.find_children("Record*", "StaticBody3D", true, false):
		if r.has_meta("record"):
			if r.has_meta("home"): # (it was taken out, the last time)
				r.global_position = r.get_meta("home")
			_spines.append([r.global_position.x, r])
	_spines.sort_custom(func(a, b): return a[0] < b[0])


func _her_records() -> void:
	main.scanner.clear()
	danny.foot_sound = "step_soft"
	ruth.foot_sound = "step_soft"
	_turned_to(0.0)
	if from == "phone":
		await _the_telephone()
		await _then_we_go_ourselves()
		return
	if from == "yes":
		await _then_we_go_ourselves()
		return
	if from == "apple": # (pictures of that only)
		main.place_player(Vector3(12.25, UP + 0.05, 3.2), Vector3(11.2, UP, 3.4), true, 1.05)
		_put(ruth, Vector3(11.2, UP + 0.06, 3.45), Vector3(12.6, UP, 3.2), "sit")
		_put(danny, Vector3(12.45, UP, 1.1), Vector3(12.45, UP, 0.0))
		cinema.bars(true, 0.1)
		cinema.black(0.0, 0.3)
		await _what_is_left_of_the_bag()
		return
	_put(father, Vector3(5.4, 0, -2.75), Vector3(5.4, 0, -3.6))
	main.set_tv(false)
	if from in ["song", "trip", "petals", "face", "tunnel", "far", "needle"]:
		_put(danny, Vector3(13.2, UP, 2.4), Vector3(14.2, UP, 1.0))
		_put(ruth, Vector3(14.85, UP, 1.75), Vector3(14.5, UP, 0.9))
		main.place_player(BY_THE_RECORDS, main.house.DISC_AT, true)
		cinema.black(0.0, 0.3)
		_run_the_bath(true)
		main.song.hue = 0.58
		main.song.play(0.0 if from == "song" else main.song.AGAIN[1], SOFT)
		_turned_to(0.0 if from == "song" else 1.0)
		if from == "song":
			await _her_song()
		else:
			main.song.many = 1.0
			main.song._far = 9.0
			_put(ruth, RUG + Vector3(0.36, 0, 0), RUG)
			_put(danny, RUG - Vector3(0.36, 0, 0), RUG)
			ruth.partner = danny
			danny.partner = ruth
			_ring = [ruth, danny]
			for p in _ring:
				_to_the_song(p)
				p.become("dance", 0.1)
			_dancing = 3.0
			if from in ["trip", "petals", "face", "tunnel", "far"]:
				_look(RUG + Vector3(0, 1.0, 0), 0.4)
				await _wait(1.0)
				_begin_the_trip()
				await _the_trip()
			await _wait(1.0)
		await _the_needle()
		await _the_telephone()
		await _then_we_go_ourselves()
		return
	# Ruth on her bed, Danny with his ear on the door. The water runs in the wall
	main.place_player(Vector3(12.6, UP + 0.05, 2.9), Vector3(11.2, UP, 3.4), true, 1.05)
	_put(ruth, Vector3(11.2, UP + 0.06, 3.45), Vector3(12.6, UP, 3.2), "sit")
	_put(danny, Vector3(12.45, UP, 1.1), Vector3(12.45, UP, 0.0), "still")
	ruth.figure.strike(false, main.player.camera.global_position, 0.2)
	ruth.figure.hand_heat = 0.5
	ruth.life.act_out([{"t": 0.2, "look": Vector3(-0.35, 0.3, 0.0), "lean": 0.3}, {"t": 60.0, "look": Vector3(-0.35, 0.3, 0.0), "lean": 0.3}])
	_hush(0.3, 0.1)
	_prop("WetCloth").global_position = _prop("RuthBowl").global_position + Vector3(0, 0.07, 0)
	_prepare_the_trip()
	await cinema.card("TWENTY TO TEN", "HER ROOM", 1.8)
	cinema.bars(true, 0.1)
	_look(_head(ruth), 0.1)
	await cinema.black(0.0, 1.8)
	await _wait(1.2)
	await _shot("40_her_room")
	# the tap squeaks, far below, and then the water runs, up through the wall. You can hear the two of them breathe out
	_sfx("swing", Vector3(10.35, UP + 0.5, 0.95), [], -8.0)
	await _wait(0.5)
	_run_the_bath(true)
	hum.play()
	_hush(0.0, 3.0)
	await _look(Vector3(10.4, UP + 1.0, 1.0), 1.1)
	await _wait(0.8)
	danny.act = ""
	_face(danny, main.player.global_position)
	_look(_head(danny), 1.0)
	await voice.say("d_bath")
	_look(_head(ruth), 1.0)
	await voice.say("r_eleven")
	await _wait(0.6)
	if from != "hear": # (pictures of the records only)
		await _something_cold()
		await _what_is_left_of_the_bag()
	await _something_to_hear()
	var record: StaticBody3D = await _choose_a_record()
	await _play_it(record)
	await _her_song()
	await _the_needle()
	await _the_telephone()
	await _then_we_go_ourselves()
	_sfx("chair_scrape", main.player.global_position + Vector3(0, 0.3, 0.6), [], -6.0)
	await _wait(1.2)


func _run_the_bath(on: bool) -> void:
	if _bath == null:
		_bath = _player_3d(1.6, 12.0)
		_bath.stream = main.Weather._loop("res://audio/gutter_loop.wav")
		_bath.volume_db = -3.0
		_bath.global_position = Vector3(10.3, UP + 1.0, 0.95) # (the pipe goes up through the corner of her room)
		main.sound_sight.add_light(_bath, 2.2, 1.0)
	if on:
		_bath.play()
	else:
		_bath.stop()


## "Put something cold on that," he said. There is a bowl on her table. You are the one who can see
## where it hurts: the hand on her face still glows.
func _something_cold() -> void:
	await voice.say("r_bowl")
	var bowl := _prop("RuthBowl")
	var cloth := _prop("WetCloth")
	bowl.set_meta("tell", "bowl")
	main.release_player()
	cinema.bars(false)
	may_use = true
	_seen.clear()
	cinema.prompt("SPACE     CLICK, AND FIND THE BOWL")
	var t := 0.0
	while not _seen.has("bowl"):
		await get_tree().process_frame
		t += get_process_delta_time()
		if _seen.has("scan") and main.player.global_position.distance_to(bowl.global_position) < 2.2:
			cinema.prompt("E     THE WET CLOTH")
		if bot and t > 1.5:
			_press(KEY_SPACE)
			await _bot_go(Vector3(12.2, UP, 4.0))
			await _look(bowl.global_position, 0.4)
			await _wait(0.4)
			_press(KEY_E)
			await _wait(0.2)
			if not _seen.has("bowl"):
				print("ERROR: the bot could not reach the bowl")
				_seen["bowl"] = 1
	bowl.remove_meta("tell")
	_sfx("drop", bowl.global_position, [bowl], 6.0)
	_sfx("cloth", bowl.global_position, [cloth], 4.0)
	main.take(cloth)
	cinema.prompt("BRING IT TO RUTH")
	t = 0.0
	while main.player.global_position.distance_to(ruth.global_position) > 1.25:
		await get_tree().process_frame
		t -= get_process_delta_time()
		if t < 0.0: # it drips
			t = randf_range(0.5, 0.9)
			_sfx("drop", cloth.global_position - Vector3(0, 0.8, 0), [], -4.0)
		if bot:
			await _bot_go(Vector3(12.05, UP, 3.2))
	may_use = false
	cinema.bars(true, 1.0)
	main.scanner.start_fade()
	main.player.seated = true
	cinema.prompt("")
	_look(_head(ruth), 0.7)
	ruth.life.act_out([{"t": 0.5, "look": Vector3(-0.1, 0.0, 0.0), "lean": 0.1, "r": ruth.global_position + ruth.global_basis * Vector3(0.12, 0.95, -0.42)}, {"t": 1.6, "look": Vector3(-0.1, 0.0, 0.0), "lean": 0.1, "r": ruth.global_position + ruth.global_basis * Vector3(0.12, 0.95, -0.42)},
		{"t": 0.6, "r": "free", "look": Vector3(-0.05, 0.3, 0.0), "lean": 0.1}, {"t": 30.0, "look": Vector3(-0.05, 0.3, 0.0), "lean": 0.1}])
	await voice.say("r_give") # she holds out her hand for it, and takes it back
	await _wait(0.9)
	await voice.say("r_youdo")
	main.player.led_speed = 0.6
	main.player.led = PackedVector3Array([ruth.global_position + ruth.global_basis * Vector3(0.1, 0, -0.78)])
	await _until(func(): return main.player.led.is_empty(), 3.0)
	main.player.seated = true
	var cheek := func() -> Vector3: return ruth.head.global_transform * Vector3(0.075, 0.05, -0.06)
	_look(cheek.call(), 0.7)
	_zoom(48.0, 1.2)
	cinema.prompt("HOLD E     GENTLY, ON THE HAND")
	var on_it := 0.0
	var shot := false
	var still := 0.0
	var press := {"tip": main.you.in_hand(true).in_hand if main.you.in_hand(true) else Vector3.ZERO, "t": 0.5}
	while ruth.figure.hand_heat > 0.03 and still < 14.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		var down: bool = bot or Input.is_physical_key_pressed(KEY_E)
		still += 0.0 if down else d
		on_it = move_toward(on_it, 1.0 if down else 0.0, d * 2.0)
		if down and not main.you.hold_at.has(true):
			main.you.hold_at[true] = [[ruth.head, Vector3(0.088, 0.05, -0.066)], press.merged({"new": true, "palm": -(ruth.head.global_basis * Vector3(0.9, 0.1, -0.5))})]
		elif not down:
			main.you.hold_at.erase(true)
		if on_it > 0.95: # it goes out under your hand
			if ruth.figure.hand_heat >= 0.499:
				_sfx("cloth", cheek.call(), [], 0.0)
				_sfx("gasp", _head(ruth), [], -8.0)
				ruth.figure._mat.live.set_shader_parameter("touch_v", 0.07) # (your hand learns her face slowly, from there)
				ruth.figure._mat.live.set_shader_parameter("gain", 0.4)
				main.scanner.feel(ruth, cheek.call(), 12.0, false, 0.36)
			ruth.figure.hand_heat = maxf(0.0, ruth.figure.hand_heat - d * 0.12)
			if ruth.figure.hand_heat < 0.32 and not shot:
				shot = true
				await _shot("41_you_can_see_where")
				voice.say("n_goesout")
	ruth.figure.hand_heat = 0.0
	ruth.figure._mat.live.set_shader_parameter("touch_v", 5.0)
	ruth.figure._mat.live.set_shader_parameter("gain", 1.0)
	cinema.prompt("")
	main.you.hold_at.clear()
	_zoom(75.0, 1.2)
	ruth.life.act_out([{"t": 0.8, "look": Vector3(0.0, 0.0, 0.0), "lean": 0.0}, {"t": 20.0}])
	await _takes(ruth, cloth, true, 0.7) # she keeps it, beside her
	_sfx("cloth", cloth.global_position, [], -4.0)
	_lays(ruth, cloth, Transform3D(Basis(), Vector3(11.08, UP + 0.545, 3.86)), 0.9)
	await _wait(0.3)
	await voice.say("r_better")
	await _wait(0.7)


## He burnt it, and baked an apple in it. It is the first time that evening that somebody laughs.
## (An apple smells of nothing until somebody bites it. Then it is all over the room.)
func _what_is_left_of_the_bag() -> void:
	var apple := _prop("BakedApple")
	main.sound_sight.stop_smelling([apple]) # (a scene is played again)
	_look(_head(danny), 0.9)
	await _walk(danny, [Vector3(12.05, UP, 2.55)], 0.8)
	_face(danny, ruth.global_position)
	var shows := {"front": Vector3(0.05, 0.62, 0.38), "palm": Vector3(0, 1, -0.3)}
	await _out_of_pocket(danny, apple)
	danny.life.act_out([{"t": 0.6, "r": shows, "begin": ["cloth", -2.0, "r"]}, {"t": 0.45, "r": shows, "l": {"front": Vector3(0.0, 0.66, 0.36)}},
		{"t": 0.14, "r": shows, "l": {"front": Vector3(0.03, 0.665, 0.375)}, "hit": ["scratch", 6.0]}, {"t": 0.2, "r": shows, "l": {"front": Vector3(-0.02, 0.67, 0.34)}},
		{"t": 0.13, "r": shows, "l": {"front": Vector3(0.03, 0.665, 0.375)}, "hit": ["scratch", 6.0]}, {"t": 0.5, "r": shows, "l": "free"}, {"t": 20.0, "r": shows}]) # (he knocks on it. It is black all round)
	main.live.touch(apple, 0.4)
	await _wait(1.0)
	main.sound_sight.flash([apple], 0.9, Color.WHITE)
	await voice.say("d_apple")
	_look(_head(ruth), 0.7)
	await voice.say("r_donteat")
	_look(_head(danny), 0.6)
	danny.life.act_out([{"t": 0.6, "r": "mouth", "mouth": 0.5}, {"t": 0.35, "r": "mouth", "mouth": 0.0, "begin": ["slurp", 0.0, "mouth"], "chew": true},
		{"t": 0.6, "r": shows, "chew": true}, {"t": 1.6, "r": shows, "chew": true}, {"t": 20.0, "r": shows}])
	await _wait(0.75)
	var bitten := Color(1.0, 0.15, 0.09)
	main.sound_sight.add_smell([apple], bitten, 1.5)
	main.sound_sight.flash([apple], 1.0, bitten)
	var warm := Puff.let_out(main, [[apple.global_position, 0.0], [apple.global_position + Vector3(0.04, 0.2, 0.05), 0.8], [_head(ruth) + Vector3(0.25, 0.12, 0.0), 3.0], [Vector3(12.0, UP + 1.75, 2.9), 6.0], [Vector3(12.9, UP + 2.2, 3.4), 11.0]],
		bitten, 1.1, 0.4, 0.5)
	warm.of = apple
	warm.stream(1.6)
	await _shot("41a_the_first_bite")
	await _wait(1.6) # everybody waits
	await _shot("41b_it_is_good")
	await voice.say("d_itsgood")
	await _wait(0.5)
	voice.say("d_baked")
	await _wait(2.6)
	_look(_head(ruth), 0.7)
	ruth.life.act_out([{"t": 0.2, "look": Vector3(0.12, 0.0, 0.0), "mouth": 0.35, "lean": -0.05}, {"t": 0.5, "look": Vector3(0.2, 0.0, 0.05), "mouth": 0.4, "lean": -0.1}, {"t": 0.4, "look": Vector3(-0.1, 0.0, 0.0), "mouth": 0.2, "lean": 0.15}])
	_sfx("giggle", _head(ruth), [], 2.0)
	main.sound_sight.pulse(_head(ruth), 1.6, 3.4, 1.6)
	main.sound_sight.pulse(Vector3(12.2, UP + 2.4, 3.0), 1.3, 3.0, 2.4) # (all the way up to the ceiling)
	await _wait(1.0)
	_cannot_stop([ruth, danny, ruth, danny, ruth, ruth], 0.62)
	await _wait(0.75)
	await _shot("41c_she_laughs")
	await voice.say("n_laugh")
	# and there is a bite left for you
	_look(apple.global_position, 0.7)
	var you: Vector3 = main.player.camera.global_position
	var to_him: Vector3 = ((danny.global_position - you) * Vector3(1, 0, 1)).normalized()
	_face(danny, you)
	danny.hold_at = {true: danny.with(apple, true, you + to_him * 0.36 + Vector3(0, -0.2, 0))}
	await voice.say("d_bite")
	may_use = true
	await _wait_event("use", "E     TAKE A BITE", 7.0, func(): voice.say("d_goon"), 16.0)
	may_use = false
	cinema.prompt("")
	you = main.player.camera.global_position
	_you_hold(danny, true, true, 0.4, Vector3(0, 0.03, 0)) # (by his wrist, so that you know where it is)
	danny.hold_at = {true: danny.with(apple, true, you + to_him * 0.15 + Vector3(0, -0.13, 0))}
	await _wait(0.55)
	danny.life.act_out([{"t": 0.3}])
	main.you.hold_at.clear()
	if is_instance_valid(warm): # what was in the air goes in with it
		warm.turn([[main.player.camera.global_transform * Vector3(0, -0.12, -0.1), 0.6]])
		warm.fade(1.2)
	get_tree().create_timer(0.35, false).timeout.connect(func():
		main.sound_sight.stop_smelling([apple]) # (the core. He keeps everything)
		_into_pocket(danny, apple, 0.8))
	_look(Vector3(11.9, UP + 1.5, 3.3), 1.6)
	await _you_eat("apple", 9, [[1.3, "41d_smoke"], [3.4, "41e_and_sugar"], [5.2, "41f_the_best_one"]])
	await voice.say("n_best")
	await _wait(0.6)


func _cannot_stop(who: Array, every: float) -> void: # one sets off the other
	for p in who:
		_laughs(p)
		main.sound_sight.pulse(_head(p), 1.0, 2.6, 0.8)
		await _wait(every)


## She could leave it at that. She looks at the cabinet.
func _something_to_hear() -> void:
	_look(_head(ruth), 0.5)
	await _gets_up(ruth)
	await voice.say("r_hear")
	_face(danny, ruth.global_position)
	await voice.say("d_notallowed")
	_walk(ruth, [Vector3(12.6, UP, 2.9), Vector3(14.3, UP, 2.2), Vector3(14.92, UP, 1.6)], 1.0)
	_walk(danny, [Vector3(12.9, UP, 2.2), Vector3(13.2, UP, 2.1)], 0.7)
	main.player.led_speed = 1.0
	main.player.led = PackedVector3Array([Vector3(13.2, UP, 2.5), BY_THE_RECORDS])
	_look(Vector3(14.15, UP + 0.7, main.house.RECORDS_Z), 1.6)
	await _until(func(): return main.player.led.is_empty() and ruth.nav_path.is_empty(), 9.0)
	_face(ruth, Vector3(14.4, UP, 1.0))
	_face(danny, Vector3(14.2, UP, 1.0))
	main.player.seated = true
	create_tween().tween_property(main.player, "eye_height", 0.98, 1.0).set_trans(Tween.TRANS_SINE)
	await _look(Vector3(14.15, UP + 0.52, main.house.RECORDS_Z), 0.8)
	voice.say("r_moms")
	cinema.bars(false)


## The record goes on, and they go on dancing to it, and you have not moved since. So they shake you,
## until your own click comes back. You ask them something that nobody in there can answer. And all that
## time somebody has been standing behind you.
func _the_needle() -> void:
	var arm: Node3D = _prop("ToneArm")
	_hush(1.0, 1.0) # (you are not back: nothing of the house gets to you yet)
	# somewhere in this the water has stopped. Two of the stairs are hollow. Nobody notices
	_run_the_bath(false)
	hum.stop()
	main.player.frozen = true
	cinema.bars(true, 0.8)
	_look(RUG + Vector3(0, 1.05, 0), 0.9)
	await _wait(1.8)
	for tread in [4, 9]:
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 4.0, "tint": Color(0.8, 0.05, 0.03)})
		await _wait(1.3)
	await _shakes_you()
	await _what_is_a_mom()
	await _behind_you(arm)
	_sting("sting_soft", -12.0)
	# it is she who has to give it to him
	_look(_head(ruth), 0.6)
	await _wait(0.9)
	ruth.watch = father.head
	_walk(ruth, [Vector3(13.7, UP, 2.1), Vector3(14.5, UP, 1.72)], 0.62)
	_after(ruth, func(): return ruth.nav_path.is_empty(), 7.0)
	await _until(func(): return ruth.nav_path.is_empty(), 7.0)
	_face(ruth, main.house.DISC_AT)
	_face(father, ruth.global_position)
	_look(main.house.DISC_AT + Vector3(0, 0.1, 0), 0.8)
	await _wait(0.6)
	await voice.say("f_needle")
	main.fear.forced = -1.0
	var head := Vector3(0.0, 0.014, 0.214)
	ruth.hold_at = {true: [[arm, head], {"grip": "pinch", "tip": ruth.arms.pinch(true), "aim": Vector3.DOWN, "t": 0.9}]}
	await _wait(1.1)
	await _shot("49_her_hand")
	_sfx("flick", main.house.DISC_AT, [arm.get_child(1)], 14.0) # a very small sound, for that
	var needle := _prop("Needle")
	needle.global_transform = Transform3D(Basis(), arm.to_global(Vector3(0, -0.012, 0.222)))
	ruth.hold(needle, true)
	await _wait(1.0)
	# she gives it to him
	ruth.hold_at = {}
	await _wait(0.4)
	father.act = ""
	_face(ruth, father.global_position)
	var palm: Vector3 = father.global_position + ((ruth.global_position - father.global_position) * Vector3(1, 0, 1)).normalized() * 0.42 + Vector3(0, 0.98, 0)
	father.hold_at = {true: [palm, {"grip": "open", "tip": father.arms.palm(true), "palm": Vector3.UP, "t": 1.0}]}
	await _wait(0.8)
	ruth.hold_at = {true: ruth.with(needle, true, palm + Vector3(0, 0.03, 0.0))}
	_look(palm + Vector3(0, 0.12, 0), 0.8)
	_zoom(52.0, 1.4)
	await _wait(1.0)
	temper = 0.7
	# it lies in his hand; and his hand closes, with hers in it, and stays closed. You hear it: the skin
	_dread(-14.0, 1.2)
	ruth.let_go(needle)
	father.hold(needle, true, {"kind": "lies", "at": Vector3.ZERO})
	father.arms.keep(true, father.arms.round_it(0.026))
	var on_it := {"grip": 0.03, "tip": father.arms.fist(false, 0.03), "palm": Vector3.DOWN, "t": 0.35}
	father.hold_at = {true: [palm + Vector3(0, 0.02, 0.0), {"tip": father.arms.palm(true), "palm": Vector3.UP}], false: [[ruth.hand_r, Vector3(0, 0.035, 0)], on_it]}
	for i in 11:
		get_tree().create_timer(0.35 + 0.42 * i, false).timeout.connect(func(): _sfx("cloth", palm + Vector3(0, 0.03, 0), [], randf_range(1.0, 5.0)))
	ruth.life.act_out([{"t": 0.4, "look": Vector3(-0.3, 0.6, 0.1), "lean": 0.3}, {"t": 5.0, "look": Vector3(-0.35, 0.6, 0.1), "lean": 0.35}])
	await _wait(0.5)
	_sfx("gasp", _head(ruth), [], -4.0)
	await _wait(0.8)
	await _shot("50_he_holds_on")
	await voice.say("n_burnthand")
	await _wait(1.0)
	await voice.say("f_quiet")
	father.hold_at = {}
	ruth.hold_at = {}
	_into_pocket(father, needle, 0.9)
	temper = 0.2
	_dread(-60.0, 2.5)
	_zoom(75.0, 1.4)
	ruth.life.act_out([{"t": 0.8, "look": Vector3.ZERO, "lean": 0.1}])
	ruth.backwards = true
	_walk(ruth, [Vector3(13.2, UP, 2.2)], 0.6)
	_look(_head(father), 1.0)
	await _wait(1.6)
	ruth.backwards = false
	await voice.say("f_night")
	await _wait(0.4)
	_look(_head(danny), 0.6)
	await voice.say("d_night")
	_look(_head(ruth), 0.6)
	await _wait(0.6)
	await voice.say("r_night")
	# and he goes on standing there
	_look(_head(father), 0.9)
	_face(father, main.player.global_position)
	father.watch = main.player.camera
	await _wait(1.8)
	_one_breath()
	may_use = true
	await _wait_event("use", "E     SAY GOOD NIGHT", 8.0, func():
		father.life.act_out([{"t": 0.7, "look": Vector3(0.0, 0.0, 0.22), "lean": 0.12}, {"t": 6.0, "look": Vector3(0.0, 0.0, 0.22), "lean": 0.12}])
		voice.say("f_guest"), 20.0)
	may_use = false
	cinema.prompt("")
	await voice.say("m_night")
	await _wait(0.9)
	await _shot("50b_good_night")
	await voice.say("f_manners")
	await _wait(0.9)
	await voice.say("f_open")
	father.watch = null
	_hush(0.3, 2.0)
	_walk(father, [Vector3(13.4, UP, 1.45), Vector3(12.45, UP, 0.9), Vector3(12.45, UP, 0.0), Vector3(15.6, UP, 0.0), Vector3(16.7, UP, 0.8)], 0.8)
	await _wait(1.6)
	hum.play() # with her tune in his mouth
	await _until(func(): return father.nav_path.is_empty(), 12.0)
	_away(father)
	for tread in [9, 4]: # down he goes
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 6.0, "tint": Color(0.8, 0.05, 0.03)})
		await _wait(1.1)
	hum.stop()
	await _wait(0.8)
	_look(_head(danny), 0.9)
	_face(danny, main.house.DISC_AT)
	await voice.say("d_pin")
	_face(ruth, danny.global_position)
	await _wait(0.5)
	await voice.say("d_dark")
	await _wait(1.8)
	await cinema.black(1.0, 1.6)
	main.player.frozen = false
	_hush(0.0, 0.5)


## "Mara?" They have stopped dancing, and they have you by the shoulders. What brings you back is your
## own click: it is yours again.
func _shakes_you() -> void:
	var me: Vector3 = main.player.global_position
	var ahead: Vector3 = ((RUG - me) * Vector3(1, 0, 1)).normalized()
	var right := ahead.cross(Vector3.UP)
	var shoulders: Vector3 = me + Vector3(0, main.player.eye_height - 0.24, 0) + ahead * 0.06
	var door: Node3D = _prop("RuthDoor")
	if not door.get_meta("open"):
		main.house.toggle_door(door) # (she never hears that, and nor do you)
	_dancing = 0.0
	_ring = []
	for p in [danny, ruth]:
		p.partner = null
		p.become("", 0.6)
	main.fear.wander(1.0, 60.0, 2.0) # you are not all back yet
	var said := _saying("d_shake")
	_walk(danny, [me + ahead * 0.56 - right * 0.24], 1.0)
	await _wait(0.5)
	_walk(ruth, [me + ahead * 0.56 + right * 0.24], 0.9)
	_look(_head(danny), 1.0)
	await _until(func(): return danny.nav_path.is_empty() and ruth.nav_path.is_empty(), 5.0)
	for p in [danny, ruth]:
		_face(p, me)
		p.watch = main.player.camera
	danny.hold_at = {true: [shoulders - right * 0.17, {"grip": "cup", "tip": danny.arms.palm(true), "t": 0.35, "stay": true}]}
	ruth.hold_at = {false: [shoulders + right * 0.17, {"grip": "cup", "tip": ruth.arms.palm(false), "t": 0.45, "stay": true}]}
	_look(_head(danny), 0.5)
	await _wait(0.6)
	for i in 3:
		_sfx("cloth", shoulders + right * (0.17 if i % 2 else -0.17), [], 5.0)
		await _jolt(0.4, 0.024)
	await _shot("48_they_shake_you")
	await _until(func(): return said[0], 5.0)
	said = _saying("r_shake")
	_look(_head(ruth), 0.6)
	await _wait(0.8)
	for i in 3:
		_sfx("cloth", shoulders + right * (-0.17 if i % 2 else 0.17), [], 5.0)
		await _jolt(0.4, 0.024)
	await _until(func(): return said[0], 6.0)
	await _wait_event("scan", "SPACE     CLICK", 6.0, func(): voice.say("r_click"), 13.0)
	danny.hold_at = {}
	ruth.hold_at = {}
	main.fear.wander(0.0, 0.0, 0.45) # your own click: there the room is again
	await _wait(0.9)
	await _shot("48a_your_own_click")
	_look(_head(ruth), 0.6)
	await voice.say("m_sorry")
	_laughs(danny)
	await _wait(0.6)


## They remember it together: how she sang the end of it. You have nothing to put beside that.
func _what_is_a_mom() -> void:
	_face(danny, ruth.global_position)
	danny.watch = ruth.head
	_look(_head(danny), 0.7)
	await voice.say("d_twice")
	_face(ruth, danny.global_position)
	ruth.watch = danny.head
	_look(_head(ruth), 0.7)
	await voice.say("r_thrice")
	_laughs(danny)
	await _wait(1.4)
	# (each of them in their own colour, where they stand)
	main.fear.wander(0.8, 40.0, 0.25)
	for who in [[danny, "m_dannys"], [ruth, "m_ruths"]]:
		var p: Node3D = who[0]
		_look(_head(p) - Vector3(0, 0.25, 0), 0.7)
		main.law.happen("step_soft", p.global_position, {"db": 9.0, "tint": p.step_color, "ring": "soft"})
		await voice.say(who[1])
		await _wait(0.4)
	for p in [danny, ruth]:
		p.watch = main.player.camera
		p.life.hold = true
	await _wait(0.9)
	main.fear.wander(1.0, 40.0, 0.3)
	await voice.say("m_mom")
	await _shot("48b_what_colour")
	await _wait(2.8) # nobody has an answer


## Nobody heard him come up: beside her, at that loudness, there is nothing else to hear. What you find
## first is that the colour is going out, behind you; then what Danny is looking at; then their mother,
## standing up between him and them. Then the needle.
func _behind_you(arm: Node3D) -> void:
	_put(father, AT_YOUR_BACK, main.player.global_position, "still")
	smelt = 1.0
	temper = 0.8
	main.song.shadow = father
	main.song.shadow_r = 0.2
	create_tween().tween_property(main.song, "shadow_r", 2.5, 7.0)
	_dread(-16.0, 6.0)
	await _wait(1.6)
	for p in [danny, ruth]:
		p.life.hold = false
	danny.watch = father.head
	_face(danny, father.global_position)
	_look(_head(danny), 0.6)
	await _wait(1.1)
	main.fear.wander(0.0, 0.0, 3.0)
	main.fear.startle(0.55) # (the colour is going, behind you)
	ruth.watch = father.head
	_face(ruth, father.global_position)
	danny.backwards = true
	_walk(danny, [RUG + Vector3(-0.15, 0, 0.75)], 0.4)
	_look(_head(ruth), 0.7)
	await _wait(0.8)
	_is_her(RUG + Vector3(0.45, 0, -0.45), AT_YOUR_BACK)
	_ghost(1.0, 1.6)
	await _wait(0.5)
	_look(_head(main.mother), 1.1)
	await _wait(1.5)
	await _shot("48c_she_looks_past_you")
	await voice.say("r_dont")
	await _wait(0.9)
	# the needle, torn across all of it
	main.scanner.clear()
	_sfx("needle_off", main.song.global_position, [arm.get_child(1)], 12.0)
	_sting("sting_hit", -6.0)
	main.fear.forced = 0.75 # he is at your back, and stays there
	main.song.tear_off()
	create_tween().tween_property(arm, "rotation:y", 0.0, 0.12)
	_away(main.mother)
	main.mother.figure._mat.live.set_shader_parameter("ghost", 0.0)
	_hush(0.94, 0.05)
	_dread(-60.0, 0.1)
	await _jolt(0.35, 0.07)
	await _wait(0.5)
	await _shot("48d_black")
	# you are away from it, backwards, before you know which side it is
	danny.backwards = false
	main.player.led_speed = 1.1
	main.player.led = PackedVector3Array([RUG + Vector3(0.85, 0, -0.2)])
	await _wait(1.1)
	var toward: Vector3 = ((main.player.global_position - father.global_position) * Vector3(1, 0, 1)).normalized()
	for i in 3: # he came straight out of the water
		_sfx("drop", father.global_position + toward * (0.24 + 0.07 * i) + Vector3(0, 0.03, 0), [], 15.0)
		await _wait(0.62 - 0.1 * i)
	_one_breath()
	await _wait(0.4)
	_look(_head(father), 0.24) # you turn round
	_zoom(55.0, 0.24)
	await _wait(0.3)
	_drips_off(9)
	await _wait(0.5)
	await _shot("48e_there_he_is")
	await voice.say("f_water")
	_zoom(72.0, 2.4)
	await _wait(0.7)
	voice.say("n_behind")
	await _wait(3.4)
	await voice.say("f_only")
	await _wait(1.0)
	await voice.say("f_room")


func _drips_off(times: int) -> void: # off his hair and his hands, onto the floor and himself
	for i in times:
		get_tree().create_timer(0.25 + 0.75 * i + randf() * 0.3, false).timeout.connect(func():
			if father.visible:
				_sfx("drop", father.global_position + Vector3(randf_range(-0.24, 0.24), 0.03 if i % 3 else 1.35, randf_range(-0.24, 0.24)), [], 9.0))


## Somebody has you by the shoulders, or something bangs right beside you: the picture goes with it, as
## much as the settings let it.
func _jolt(seconds: float, by: float) -> void:
	var cam: Camera3D = main.player.camera
	var much := by * float(Settings.now.shake)
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		var fade := sin(PI * minf(t / seconds, 1.0))
		cam.h_offset = sin(t * 47.0) * much * fade
		cam.v_offset = sin(t * 71.0) * much * 0.6 * fade
	cam.h_offset = 0.0
	cam.v_offset = 0.0


## Upstairs again, in the dark. Whispers light only the lips.
func _then_we_go_ourselves() -> void:
	main.scanner.clear()
	main.player.camera.fov = 75.0
	_put(father, Vector3(0.5, 0, -0.02), Vector3(1.5, 0, -1.4))
	main.place_player(Vector3(12.6, UP + 0.05, 3.1), Vector3(11.7, UP, 3.1), true, 0.92)
	ruth.watch = main.player.camera
	_put(ruth, Vector3(11.72, UP, 3.05), Vector3(12.6, UP, 3.1), "kneel")
	_put(danny, Vector3(11.95, UP, 3.95), Vector3(12.5, UP, 3.2))
	for p in [ruth, danny]:
		p.life.hold = true
	_hush(0.75, 0.2)
	_look(_head(ruth), 0.1)
	await cinema.black(0.0, 1.6)
	await voice.say("r_whatsaid")
	await _wait(0.7)
	await voice.say("m_cut")
	await _wait(2.4) # nobody says anything
	await voice.say("r_ourselves")
	_look(_head(danny), 0.7)
	await voice.say("d_ruth")
	_look(_head(ruth), 0.7)
	await voice.say("r_winter")
	await _wait(0.4)
	await voice.say("m_what")
	ruth.watch = main.player.camera
	await _wait(0.9)
	await _shot("51_only_one_thing")
	await voice.say("r_dark")
	_hush(1.0, 0.8)
	await _wait_event("scan", "SPACE     SHOW HER", 8.0, func(): voice.say("r_canyou"))
	cinema.prompt("")
	await _wait(1.4)
	await _shot("52_always_dark")
	await voice.say("m_always")
	await _wait(1.6)
	ruth.watch = null
	for p in [ruth, danny]:
		p.life.hold = false
	await cinema.black(1.0, 1.4)
	_hush(0.0, 0.3)
