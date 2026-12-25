extends "res://scripts/story/her_song.gd"

# --- 7. Her room ----------------------------------------------------------------
# Who wants what:
#   Ruth         has a hand on her face that is not hers, and does not want it talked about. She has
#                had a plan since winter, and one thing is missing in it. She is making up her mind.
#   Danny        wants everybody to laugh again. He has saved what is left of his school bag.
#   you          want to be of use.
#   their father sits on the edge of his bath with the tap open, and listens through it. He does not
#                come into their rooms. He stands at the door, and what he wants is brought to him.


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
	sleeve.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), record.global_position)
	record.global_position.y = -30.0
	_sfx("sleeve", sleeve.global_position, [sleeve], 3.0)
	main.live.touch(sleeve, 5.2, tint)
	var tw := create_tween()
	tw.tween_property(sleeve, "global_position", sleeve.global_position + Vector3(0, 0.03, 0.34), 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sleeve, "global_transform", Transform3D(Basis(Vector3.UP, 0.25), Vector3(lerpf(sleeve.global_position.x, 14.3, 0.6), UP + 0.84, 1.38)), 1.0).set_trans(Tween.TRANS_SINE)
	_look(Vector3(14.35, UP + 0.8, 1.35), 1.6)
	await _wait(2.1)
	await _shot("42b_that_one")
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
	create_tween().tween_property(sleeve, "global_transform", Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, PI / 2), Vector3(13.85, UP + 0.775, 0.96)), 0.9)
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


# The telephone. Who wants what:
#   Ruth        wants a grown-up in this house tonight. She cannot call: he would hear her voice.
#   her father  cut the line when the storm began. He is at the table, humming, and he hears the
#               receiver leave its hook. He takes the other end, and waits.
#   you         want your mother.
func _the_telephone() -> void:
	var receiver: Node3D = main.house.find_child("Receiver", true, false)
	var hook := receiver.global_transform
	main.set_tv(false)
	main.scanner.clear()
	main.place_player(Vector3(5.45, 0.05, -0.15), Vector3(6.3, 0, -0.1), true)
	main.fire.burn = 0.16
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


var _bath: AudioStreamPlayer3D    # the water: while it runs he cannot hear them, they think


func _collect_spines() -> void:
	_spines.clear()
	for r in main.house.find_children("Record*", "StaticBody3D", true, false):
		if r.has_meta("record"):
			_spines.append([r.global_position.x, r])
	_spines.sort_custom(func(a, b): return a[0] < b[0])


func _her_records() -> void:
	main.scanner.clear()
	danny.foot_sound = "step_soft"
	ruth.foot_sound = "step_soft"
	if from == "phone":
		await _the_telephone()
		await _then_we_go_ourselves()
		return
	if from == "yes":
		await _then_we_go_ourselves()
		return
	_put(father, Vector3(5.4, 0, -2.75), Vector3(5.4, 0, -3.6))
	main.set_tv(false)
	if from in ["song", "trip", "petals", "tunnel", "far", "needle"]:
		_put(danny, Vector3(13.2, UP, 2.4), Vector3(14.2, UP, 1.0))
		_put(ruth, Vector3(14.85, UP, 1.75), Vector3(14.5, UP, 0.9))
		main.place_player(BY_THE_RECORDS, main.house.DISC_AT, true)
		cinema.black(0.0, 0.3)
		_run_the_bath(true)
		main.song.hue = 0.58
		main.song.play()
		if from == "song":
			await _her_song()
		else:
			main.song.many = 1.0
			main.song._far = 9.0
			_put(ruth, RUG + Vector3(0.36, 0, 0), RUG)
			_put(danny, RUG - Vector3(0.36, 0, 0), RUG)
			ruth.partner = danny
			danny.partner = ruth
			for p in [ruth, danny]:
				p.become("dance", 0.1)
			_ring = [ruth, danny]
			_dancing = 3.0
			if from in ["trip", "petals", "tunnel", "far"]:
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
	cloth.global_position = bowl.global_position + Vector3(0, 0.07, 0)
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
			main._do_scan()
			await _bot_go(Vector3(12.2, UP, 4.0))
			await _look(bowl.global_position, 0.4)
			await _wait(0.4)
			main._toggle_grab()
			await get_tree().process_frame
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
			_sfx("drop", main.player.hold_point.global_position - Vector3(0, 0.8, 0), [], -4.0)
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
	main.player.hold_point.set_meta("was", main.player.hold_point.position)
	while ruth.figure.hand_heat > 0.03 and still < 14.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		var down: bool = bot or Input.is_physical_key_pressed(KEY_E)
		still += 0.0 if down else d
		on_it = move_toward(on_it, 1.0 if down else 0.0, d * 2.2)
		var rest: Vector3 = main.player.hold_point.get_meta("was")
		main.player.hold_point.position = rest.lerp(main.player.camera.to_local(cheek.call()), on_it * 0.93)
		if on_it > 0.95: # it goes out under your hand
			if ruth.figure.hand_heat >= 0.499:
				_sfx("cloth", cheek.call(), [], 0.0)
				_sfx("gasp", _head(ruth), [], -8.0)
				ruth.figure._mat.live.set_shader_parameter("touch_v", 0.07) # (your hand learns her face slowly, from there)
				ruth.figure._mat.live.set_shader_parameter("gain", 0.4)
				main.scanner.feel(ruth, cheek.call(), 12.0)
			ruth.figure.hand_heat = maxf(0.0, ruth.figure.hand_heat - d * 0.12)
			if ruth.figure.hand_heat < 0.32 and not shot:
				shot = true
				await _shot("41_you_can_see_where")
				voice.say("n_goesout")
	ruth.figure.hand_heat = 0.0
	ruth.figure._mat.live.set_shader_parameter("touch_v", 5.0)
	ruth.figure._mat.live.set_shader_parameter("gain", 1.0)
	cinema.prompt("")
	main.player.hold_point.position = main.player.hold_point.get_meta("was")
	_zoom(75.0, 1.2)
	_put_away("WetCloth")
	ruth.life.act_out([{"t": 0.8, "look": Vector3(0.0, 0.0, 0.0), "lean": 0.0}])
	await _wait(0.9)
	await voice.say("r_better")
	await _wait(0.7)


## He burnt it, and baked an apple in it. It is the first time that evening that somebody laughs.
func _what_is_left_of_the_bag() -> void:
	var apple := _prop("BakedApple")
	_look(_head(danny), 0.9)
	_carried[apple] = [danny, Vector3(0.0, -0.02, -0.05), true]
	await _walk(danny, [Vector3(12.05, UP, 2.55)], 0.8)
	_face(danny, ruth.global_position)
	danny.life.act_out([{"t": 0.5, "r": danny.global_position + danny.global_basis * Vector3(0.05, 0.92, -0.34)}, {"t": 6.0, "r": danny.global_position + danny.global_basis * Vector3(0.05, 0.92, -0.34)}])
	await _wait(0.7)
	main.sound_sight.add_smell([apple], Color(1.0, 0.4, 0.08), 1.5)
	var warm := Puff.let_out(main, [[apple.global_position, 0.0], [apple.global_position + Vector3(0.05, 0.22, 0.05), 1.4], [_head(ruth) + Vector3(0.25, 0.12, 0.0), 4.2], [Vector3(12.0, UP + 1.75, 2.9), 7.5], [Vector3(12.9, UP + 2.2, 3.4), 12.0]],
		Color(1.0, 0.42, 0.07), 0.9, 0.4, 0.12)
	warm.stream(7.0)
	await voice.say("d_apple")
	_look(_head(ruth), 0.7)
	await voice.say("r_donteat")
	_look(_head(danny), 0.6)
	danny.life.act_out([{"t": 0.5, "r": _head(danny) + danny.global_basis * Vector3(0, -0.04, -0.07), "mouth": 0.3}, {"t": 0.35, "r": _head(danny) + danny.global_basis * Vector3(0, -0.04, -0.06), "mouth": 0.0, "begin": ["slurp", 0.0, "mouth"], "chew": true},
		{"t": 0.5, "r": danny.global_position + danny.global_basis * Vector3(0.05, 0.92, -0.34), "chew": true}, {"t": 1.6, "r": danny.global_position + danny.global_basis * Vector3(0.05, 0.92, -0.34), "chew": true}])
	await _wait(2.4) # everybody waits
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
	_laughs(ruth)
	_laughs(danny)
	await voice.say("n_laugh")
	await _shot("41c_she_laughs")
	# and there is a bite left for you
	_look(apple.global_position, 0.7)
	danny.life.act_out([{"t": 0.6, "r": main.player.camera.global_position + Vector3(-0.32, -0.3, -0.02)}, {"t": 20.0, "r": main.player.camera.global_position + Vector3(-0.32, -0.3, -0.02)}])
	await voice.say("d_bite")
	may_use = true
	await _wait_event("use", "E     TAKE A BITE", 7.0, func(): voice.say("d_goon"), 16.0)
	may_use = false
	cinema.prompt("")
	_sfx("slurp", main.player.camera.global_position + Vector3(0, -0.1, 0), [], -4.0)
	_carried.erase(apple)
	main.sound_sight.stop_smelling([apple])
	_put_away("BakedApple")
	danny.life.act_out([{"t": 0.6, "r": "free"}])
	await _wait(0.8)
	await voice.say("n_best")
	await _wait(0.6)


## She could leave it at that. She looks at the cabinet.
func _something_to_hear() -> void:
	ruth.become("", 0.9)
	_look(_head(ruth), 0.5)
	await _wait(0.8)
	await voice.say("r_hear")
	_face(danny, ruth.global_position)
	await voice.say("d_notallowed")
	_walk(ruth, [Vector3(12.6, UP, 2.9), Vector3(14.3, UP, 2.2), Vector3(14.88, UP, 1.8)], 1.0)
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


## He does not come in. He never does. He stands where the door was, and what he wants is brought to him.
func _the_needle() -> void:
	var door: Node3D = _prop("RuthDoor")
	# somewhere in this the water has stopped. Two of the stairs are hollow. Nobody notices
	_run_the_bath(false)
	hum.stop()
	await _wait(2.4)
	for tread in [4, 9]:
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 4.0, "tint": Color(0.8, 0.05, 0.03)})
		await _wait(1.7)
	_put(father, Vector3(12.45, UP, 0.42), Vector3(12.7, UP, 3.0))
	father.act = "still"
	father.figure._mat.live.set_shader_parameter("rim", 1.0)
	smelt = 0.7
	if not door.get_meta("open"):
		_sfx("door_creak", door.global_position, [door], 0.0)
		main.house.toggle_door(door)
	await _wait(0.7)
	# Danny hears it first. He lets go of her
	_dancing = 0.0
	_ring = []
	for p in [danny, ruth]:
		p.partner = null
		p.become("", 0.4)
	main.player.frozen = true
	cinema.bars(true, 0.8)
	main.song.shadow = father
	main.song.shadow_r = 0.6
	create_tween().tween_property(main.song, "shadow_r", 1.7, 6.0) # where he stands, it goes out
	main.player.led_speed = 0.7
	main.player.led = PackedVector3Array([Vector3(13.45, UP, 3.25)])
	_look(Vector3(12.45, UP + 1.45, 0.4), 0.9)
	danny.watch = father.head
	ruth.watch = father.head
	_walk(danny, [Vector3(12.75, UP, 3.55)], 1.2)
	_walk(ruth, [Vector3(13.35, UP, 2.1)], 0.9)
	# and somebody stands between him and them. Nobody sees her
	_her = ""
	_she_is(1.0)
	_put(main.mother, Vector3(12.1, UP, 1.45), father.global_position)
	_ghost(1.0, 1.6)
	await _wait(2.8)
	_face(ruth, father.global_position)
	_face(danny, father.global_position)
	await _shot("48_he_listens")
	await _wait(1.6)
	await voice.say("f_water")
	await _wait(0.9)
	voice.say("n_threshold")
	await _wait(2.8)
	await voice.say("f_only")
	await _wait(1.2)
	await voice.say("f_room")
	_sting("sting_soft", -12.0)
	# it is she who has to do it
	_look(_head(ruth), 0.6)
	await _wait(0.9)
	_walk(ruth, [Vector3(13.8, UP, 2.4), Vector3(14.75, UP, 1.72)], 0.62)
	_after(ruth, func(): return ruth.nav_path.is_empty(), 6.0)
	await _until(func(): return ruth.nav_path.is_empty(), 6.0)
	_face(ruth, main.house.DISC_AT)
	var arm: Node3D = _prop("ToneArm")
	_look(main.house.DISC_AT + Vector3(0, 0.1, 0), 0.8)
	ruth.hold_at = {true: arm.to_global(Vector3(0.02, 0.05, 0.22))}
	main.live.touch(arm, 4.0)
	await _wait(1.1)
	await _shot("49_her_hand")
	_sfx("needle_off", main.song.global_position, [], 0.0)
	main.song.tear_off()
	_ghost(0.0, 0.5)
	_hush(0.93, 0.12)
	create_tween().tween_property(arm, "rotation:y", 0.0, 0.25)
	await _wait(2.6)
	await voice.say("f_needle")
	await _wait(1.5)
	_sfx("flick", main.house.DISC_AT, [arm], 14.0) # a very small sound, for that
	main.live.touch(ruth.hand_r if ruth.hand_r is MeshInstance3D else arm, 0.6)
	await _wait(1.4)
	# she brings it to him
	ruth.hold_at = {true: ruth.global_position + ruth.global_basis * Vector3(0.1, 0.98, -0.35)}
	father.act = ""
	var palm := Vector3(12.5, UP + 0.98, 0.92)
	father.hold_at = {true: palm}
	ruth.hold_at = {}
	_walk(ruth, [Vector3(13.7, UP, 1.75), Vector3(12.75, UP, 1.5), Vector3(12.55, UP, 1.42)], 0.55)
	await _after(ruth, func(): return ruth.global_position.x < 13.1, 7.0)
	main.player.led_speed = 0.5 # you go with her, as far as you dare
	main.player.led = PackedVector3Array([Vector3(13.3, UP, 2.3)])
	await _after(ruth, func(): return ruth.nav_path.is_empty(), 5.0)
	_face(ruth, father.global_position)
	ruth.hold_at = {true: palm + Vector3(0, 0.03, 0.02)}
	_look(palm + Vector3(0, 0.12, 0), 0.8)
	_zoom(52.0, 1.4)
	await _wait(1.0)
	temper = 0.7
	main.scanner.feel(ruth, palm, 7.0)
	main.scanner.feel(father, palm, 7.0)
	_dread(-14.0, 1.2)
	father.hold_at = {true: palm + Vector3(0, 0.05, 0.0), false: palm + Vector3(0.02, -0.04, 0.02)}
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
	temper = 0.2
	_dread(-60.0, 2.5)
	_zoom(75.0, 1.4)
	ruth.life.act_out([{"t": 0.8, "look": Vector3.ZERO, "lean": 0.1}])
	ruth.backwards = true
	_walk(ruth, [Vector3(12.75, UP, 2.55)], 0.6)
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
	_walk(father, [Vector3(12.45, UP, 0.0), Vector3(15.6, UP, 0.0), Vector3(16.7, UP, 0.8)], 0.8)
	await _wait(1.6)
	hum.play() # with her tune in his mouth
	await _until(func(): return father.nav_path.is_empty(), 8.0)
	hum.stop()
	_away(father)
	await _wait(1.2)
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


## Upstairs again, in the dark. Whispers light only the lips.
func _then_we_go_ourselves() -> void:
	main.scanner.clear()
	main.player.camera.fov = 75.0
	_put(father, Vector3(0.75, 0, -0.5), Vector3(1.5, 0, -1.4))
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
