extends "res://scripts/story/supper.gd"

# --- 5. Her records -----------------------------------------------------------
# Who wants what:
#   Ruth         has just paid for a plate. She picks up every last piece of it, because the next
#                thing that is wrong in this room will be her fault too. She wants eleven minutes
#                without him, and then she wants to give this girl something. There is one thing in
#                the house worth giving.
#   Danny        wants nobody to be angry. For the length of one song he forgets to listen.
#   you          want to be of use.
#   their father sits on the edge of his bath with the tap open, and listens through it.
const BY_THE_RECORDS := Vector3(-2.15, 0.05, -1.98)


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
			var at := Vector3(-2.15 + 0.62 * sin(t * 0.9), 0.5, main.house.RECORDS_Z)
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


## Then the needle.
func _the_needle() -> void:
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
	var stands := Vector3(0.1, 0, -0.62) # she stands between him and the needle
	create_tween().tween_property(main.mother, "global_position", stands, 2.4).set_trans(Tween.TRANS_SINE)
	_face(main.mother, father.global_position)
	_look(_head(father), 0.8)
	await _wait(3.0)
	await _shot("48_he_listens")
	_walk(father, [Vector3(1.9, 0, 0.0), stands, Vector3(-0.35, 0, -0.9), Vector3(-1.45, 0, -2.2)], 0.72)
	create_tween().tween_property(main.song, "shadow_r", 2.3, 8.0) # and where he walks, it goes out
	_walk(ruth, [Vector3(0.55, 0, 0.75)], 0.8) # she gives way
	var through := false
	while not father.nav_path.is_empty(): # nobody moves but their eyes
		_look(_head(father), 0.3)
		await _wait(0.2)
		if not through and father.global_position.distance_to(stands) < 0.85: # he walks right through her
			through = true
			await _shot("48b_he_walks_through_her")
			_ghost(0.0, 0.7)
	_face(father, main.song.global_position)
	father.hold_at = {true: main.house.DISC_AT + Vector3(0.12, 0.08, 0.08)}
	await _look(main.house.DISC_AT + Vector3(0, 0.2, 0), 0.7)
	await _wait(0.9)
	await _shot("49_his_hand")
	_sfx("needle_off", main.song.global_position, [], 2.0)
	main.song.tear_off()
	_hush(0.93, 0.12)
	father.hold_at = {}
	create_tween().tween_property(main.house.find_child("ToneArm", true, false), "rotation:y", 0.0, 0.25)
	await _wait(3.4)
	# and then his steps, in the dark, coming up to Ruth
	_look(Vector3(-0.3, 1.3, 0.0), 1.0)
	await _walk(father, [Vector3(-0.85, 0, -1.3), Vector3(-0.1, 0, 0.15)], 0.6)
	_face(father, ruth.global_position)
	father.watch = ruth.head
	await _wait(0.5)
	_one_breath()
	_look(_head(father), 0.9)
	await _wait(2.0)
	voice.say("f_water")
	await _wait(1.5)
	await _shot("50_through_a_little_water")
	await _wait(2.4)
	await voice.say("f_only")
	_hush(0.4, 2.0)
	await _wait(1.0)
	await voice.say("f_room")
	await _wait(1.9) # that was all he said
	_walk(ruth, [Vector3(1.9, 0, 0.45), Vector3(4.6, 0, 0.3), Vector3(10.6, 0, 0.0), Vector3(11.4, 0, 1.0)], 1.0)
	# the record goes with him, and nobody could be more careful with it
	await _walk(father, [Vector3(-0.85, 0, -1.3), Vector3(-1.45, 0, -2.2)], 0.8)
	_face(father, main.song.global_position)
	await _wait(0.3)
	var sleeve: Node3D = main.house.find_child("Sleeve", true, false)
	var disc: Node3D = main.house.find_child("Disc", true, false)
	_look(main.house.DISC_AT + Vector3(0, 0.25, 0), 1.0)
	main.live.touch(disc, 4.0)
	for i in 3: # he wipes the dust off it with his sleeve
		_sfx("cloth", disc.global_position, [], 2.0)
		father.hold_at = {true: disc.global_position + Vector3(0.1 - 0.12 * (i % 2), 0.05, 0.05)}
		await _wait(0.55)
	voice.say("n_careful")
	await _wait(1.6)
	_sfx("sleeve", disc.global_position, [sleeve, disc], 5.0)
	await _wait(1.2)
	father.hold_at = {}
	for part in [sleeve, disc]:
		part.global_position.y = -30.0
	await _wait(1.0)
	_walk(father, [Vector3(-0.7, 0, -1.0), Vector3(1.9, 0, 0.1), Vector3(4.6, 0, 0.0), Vector3(9.6, 0, 0.0), Vector3(11.2, 0, 0.4)], 0.95)
	await _wait(1.4)
	hum.play() # with her tune in his mouth
	while father.global_position.x < 2.4:
		_look(_head(father), 0.3)
		await _wait(0.3)
	_look(_head(danny), 0.9)
	await voice.say("d_okay")
	await _until(func(): return father.nav_path.is_empty(), 9.0)
	danny.life.not_listening()
	danny.life.hold = true
	await _wait(1.2)
	_sfx("slam", Vector3(11.4, 0.8, 0.6), [], 2.0) # behind two walls
	await _wait(2.0)
	await voice.say("n_didnt")
	await _wait(0.6)
	await cinema.black(1.0, 1.6)
	main.player.frozen = false
	danny.life.hold = false


var _dancing := 0.0              # how long they have been turning round each other (0: they are not)


func _dances(delta: float) -> void:
	if main.mother.visible and _dancing <= 0.0:
		main.mother.rotation.z = 0.03 * sin(Time.get_ticks_msec() * 0.0011)
	if _dancing <= 0.0:
		return
	delta *= main.song.player.pitch_scale
	_dancing += delta
	var a := 0.4 * _dancing * smoothstep(0.0, 2.0, _dancing)
	var mid := Vector3(-0.15, 0, 0.9)
	for k in [0, 1]:
		var p: Node3D = [danny, ruth][k]
		var to := Vector3(sin(a + PI * k), 0, cos(a + PI * k)) * 0.36
		p.global_position = p.global_position.lerp(mid + to, minf(1.0, delta * 5.0))
		_face(p, mid)
		if fmod(_dancing + 0.35 * k, 1.21) < delta: # their feet, on the beat
			main.law.happen("step_soft", p.global_position, {"db": -2.0, "ring": "soft"})
	if main.mother.visible: # and she goes round the two of them
		var b := PI + 0.45 - 0.24 * _dancing
		var at := mid + Vector3(sin(b), 0, cos(b)) * 1.25
		main.mother.global_position = main.mother.global_position.lerp(at, minf(1.0, delta * 1.4))
		_face(main.mother, mid)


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


func _her_records() -> void:
	if from == "phone":
		await _the_telephone()
		return
	_no_plate()
	main.scanner.clear()
	danny.foot_sound = "step_soft"
	main.place_player(Vector3(0.35, 0.05, 0.9), Vector3(2.3, 0, -0.8), true)
	_put(danny, Vector3(-0.6, 0, 0.7), Vector3(-1.5, 0, 3.0))
	danny.life.not_listening()
	danny.life.hold = true
	_put(ruth, Vector3(2.55, 0, -0.45), Vector3(2.4, 0, -1.6), "kneel")
	_put(father, Vector3(5.4, 0, -2.75), Vector3(5.4, 0, -3.6))
	_hush(0.3, 1.5)
	if from in ["song", "needle"]:
		_put(danny, Vector3(-0.35, 0, -0.9), Vector3(-1.7, 0, -2.8))
		_put(ruth, Vector3(-1.12, 0, -2.15), Vector3(-1.7, 0, -2.8))
		main.place_player(BY_THE_RECORDS, Vector3(-2.15, 0, -3), true, 0.98)
		cinema.black(0.0, 0.3)
		_run_the_bath(true)
		main.song.hue = 0.58
		main.song.play()
		if from == "needle":
			main.song.many = 1.0
			main.song._far = 9.0
			_put(main.mother, Vector3(-1.0, 0, -1.3), Vector3(0, 0, 1.0))
			main.mother.figure._mat.live.set_shader_parameter("ghost", 1.0)
			_dancing = 6.0
			await _wait(1.0)
			_dancing = 0.0
		else:
			await _her_song()
		await _the_needle()
		return
	var bits := [Vector3(2.42, 0.03, -1.2), Vector3(2.66, 0.03, -1.05), Vector3(2.3, 0.03, -0.95), Vector3(2.55, 0.03, -1.3)]
	var sweep := func(n: int) -> void:
		for i in n:
			var at: Vector3 = bits[i % bits.size()]
			ruth.hold_at = {true: at + Vector3(0, 0.04, 0)}
			await _wait(0.42)
			_sfx("cup", at, [], -11.0)
			await _wait(0.4)
	await cinema.card("TWENTY TO TEN", "HER RECORDS", 1.8)
	cinema.bars(true, 0.1)
	sweep.call(5)
	await cinema.black(0.0, 1.6)
	await _look(Vector3(2.45, 0.35, -1.0), 1.2)
	await _wait(1.6)
	await _shot("40_the_pieces")
	# the tap squeaks, and then the water runs. You can hear the two of them breathe out
	_sfx("swing", Vector3(4.75, 0.9, -3.0), [], -4.0)
	await _wait(0.5)
	_run_the_bath(true)
	hum.play()
	_hush(0.0, 3.0)
	await _look(Vector3(4.2, 1.2, -1.9), 1.1)
	await _wait(0.7)
	danny.life.hold = false
	danny.life.act_out([{"t": 0.8, "r": "free", "l": "free", "lean": 0.1}])
	_face(danny, main.player.global_position)
	_look(_head(danny), 1.0)
	await voice.say("d_bath")
	ruth.hold_at = {}
	_look(_head(ruth), 1.0)
	await voice.say("r_eleven")
	await _wait(0.6)
	await voice.say("r_piece")
	await _find_the_piece()
	await _what_is_behind_it()
	var record: StaticBody3D = await _choose_a_record()
	await _play_it(record)
	await _her_song()
	await _the_needle()
	await _the_telephone()
	# that night you did as she said
	_sfx("chair_scrape", main.player.global_position + Vector3(0, 0.3, 0.6), [], -6.0)
	await _wait(1.9)


var _bath: AudioStreamPlayer3D    # the water: while it runs he cannot hear them, they think


func _run_the_bath(on: bool) -> void:
	if _bath == null:
		_bath = _player_3d(2.6, 24.0)
		_bath.stream = main.Weather._loop("res://audio/gutter_loop.wav")
		_bath.volume_db = 3.0
		_bath.global_position = Vector3(4.75, 0.6, -3.0)
		main.sound_sight.add_light(_bath, 2.8, 1.3)
	if on:
		_bath.play()
	else:
		_bath.stop()


## Ruth's plate is not on the table any more, and neither is what was on it.
func _no_plate() -> void:
	var plate: Node3D = main.house.find_child("RuthPlate", true, false)
	if plate == null or plate.global_position.y < -10.0:
		return
	var on_it := get_tree().get_nodes_in_group("smell").filter(func(n): return n.global_position.distance_to(plate.global_position) < 0.17)
	main.sound_sight.stop_smelling(on_it)
	for n in on_it + [plate]:
		main.scanner.forget(n)
		n.global_position.y = -30.0


## One piece is missing. Glass answers a click by itself, very high: that is how you find it.
func _find_the_piece() -> void:
	var piece: Node3D = main.house.find_child("PlatePiece", true, false)
	piece.global_position = Vector3(-1.85, 0.008, -2.36)
	piece.rotation.y = 0.6
	main.release_player()
	cinema.bars(false)
	may_use = true
	_seen.clear()
	cinema.prompt("SPACE     CLICK, AND FIND THE LAST PIECE")
	var clicks := 0
	var t := 0.0
	while not _seen.has("piece"):
		await get_tree().process_frame
		var before := t
		t += get_process_delta_time()
		if int(_seen.get("scan", 0)) > clicks:
			clicks = _seen.scan
			var d: float = main.player.global_position.distance_to(piece.global_position)
			await _wait(0.1 + d / 12.0)
			_sfx("cup", piece.global_position, [piece], -5.0)
			if clicks == 1:
				voice.say("n_glass")
			if d < 2.4:
				cinema.prompt("E     PICK IT UP")
		if before < 24.0 and t >= 24.0:
			voice.say("r_bywall")
		if bot and t > 1.2:
			main._do_scan()
			await _wait(2.5)
			await _bot_go(Vector3(-1.95, 0, -1.5))
			main._do_scan()
			await _look(piece.global_position, 0.4)
			await _wait(0.5)
			await _shot("41_the_last_piece")
			main._toggle_grab()
			await get_tree().process_frame
			if not _seen.has("piece"):
				print("ERROR: the bot could not pick up the piece")
				_seen["piece"] = 1
	may_use = false
	cinema.prompt("")
	piece.global_position.y = -30.0
	_sfx("cup", main.player.global_position + Vector3(0, 0.6, 0), [], -6.0)


## Your fingers are still there, and behind where the piece lay there is something else.
func _what_is_behind_it() -> void:
	cinema.bars(true, 1.0)
	main.player.led_speed = 0.8
	main.player.led = PackedVector3Array([BY_THE_RECORDS])
	_look(Vector3(-2.15, 0.5, main.house.RECORDS_Z), 1.0)
	await _until(func(): return main.player.led.is_empty(), 5.0)
	main.player.seated = true
	create_tween().tween_property(main.player, "eye_height", 0.98, 1.0).set_trans(Tween.TRANS_SINE)
	_collect_spines()
	voice.say("n_spines")
	for i in 7:
		_feel_spine(18 + i, 1.4, true)
		await _wait(0.2)
	ruth.become("", 0.9)
	_walk(ruth, [Vector3(1.6, 0, 0.1), Vector3(-0.4, 0, -0.5), Vector3(-0.5, 0, -1.4), Vector3(-1.12, 0, -2.15)], 1.02)
	_walk(danny, [Vector3(-0.5, 0, 0.1), Vector3(-0.35, 0, -0.9)], 0.7)
	await _until(func(): return ruth.nav_path.is_empty(), 9.0)
	_face(ruth, Vector3(-2.0, 0, -2.5))
	await _look(_head(ruth), 0.9)
	await _wait(1.0) # she could say: leave those
	_look(Vector3(-2.15, 0.52, main.house.RECORDS_Z), 1.0)
	voice.say("r_moms")
	cinema.bars(false)


func _collect_spines() -> void:
	_spines.clear()
	for r in main.house.find_children("Record*", "StaticBody3D", true, false):
		if r.has_meta("record"):
			_spines.append([r.global_position.x, r])
	_spines.sort_custom(func(a, b): return a[0] < b[0])


func _many(to: float, seconds: float) -> void: # how many colours there are at once
	create_tween().tween_property(main.song, "many", to, seconds)


func _ghost(to: float, seconds: float) -> void: # their mother, as far as the song can make her
	var m: ShaderMaterial = main.mother.figure._mat.live
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("ghost", v), float(m.get_shader_parameter("ghost") if m.get_shader_parameter("ghost") != null else 0.0), to, seconds)
	if to <= 0.0:
		tw.tween_callback(func(): _away(main.mother))


## Her voice. First it is only colour. Then they begin to talk about her, for the first time in a
## year, and with everything they remember there are more colours, until she is nearly there.
func _her_song() -> void:
	main.song.many = 0.1
	await _wait(2.4)
	await _shot("43_the_first_notes")
	await voice.say("n_colour")
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 1.6).set_trans(Tween.TRANS_SINE)
	_walk(ruth, [Vector3(-0.5, 0, -1.2), Vector3(-0.1, 0, 0.5)], 0.8)
	_walk(danny, [Vector3(-0.15, 0, 1.25)], 0.8)
	main.release_player()
	_many(0.4, 5.0)
	await _until(func(): return ruth.nav_path.is_empty(), 7.0)
	_face(ruth, danny.global_position)
	_face(danny, ruth.global_position)
	if bot:
		_bot_go(Vector3(-1.9, 0, 2.2))
		await _look(Vector3(-0.3, 0.9, -0.6), 0.6)
	await voice.say("d_toast")
	_laughs(ruth)
	await voice.say("r_toast")
	_laughs(danny)
	await _shot("44_they_remember")
	_many(0.75, 6.0)
	await voice.say("d_voices")
	await _wait(0.3)
	create_tween().tween_property(main.song, "hue", 1.06, 2.0) # (oranges)
	await voice.say("r_oranges")
	# and out of everything that hangs in the air, she comes together
	_put(main.mother, Vector3(-1.0, 0, -0.75), Vector3(-0.15, 0, 0.9))
	_ghost(1.0, 6.0)
	_many(1.0, 5.0)
	await _wait(2.5)
	if bot:
		await _look(Vector3(-0.8, 1.0, -0.6), 0.5)
	await voice.say("n_her")
	await _wait(1.0)
	await _shot("45_she_is_nearly_there")
	await voice.say("r_dance")
	for pair in [[ruth, danny], [danny, ruth]]:
		pair[0].partner = pair[1]
		pair[0].become("dance", 0.7)
	_dancing = 0.001
	await _wait(5.0)
	await _shot("46_dancing")
	if bot:
		await _bot_go(Vector3(1.0, 0, 2.3))
		await _look(Vector3(-1.6, 1.0, -2.0), 0.4)
		await _wait(1.0)
		await _shot("46b_the_whole_room")
	# the little lever: forty-five instead of thirty-three
	var plate: Node3D = main.house.find_child("Platter", true, false)
	plate.set_meta("tell", "lever")
	_seen.clear()
	may_use = true
	await voice.say("d_lever")
	cinema.prompt("E     THE LITTLE LEVER, BESIDE THE RECORD")
	if bot:
		await _bot_go(Vector3(-1.75, 0, -1.7))
		await _look(plate.global_position, 0.4)
		main._toggle_grab()
	await _until(func(): return _seen.has("lever"), 14.0) # (if you don't, he does it himself)
	cinema.prompt("")
	plate.remove_meta("tell")
	may_use = false
	_sfx("flick", main.song.global_position, [plate], 8.0)
	create_tween().tween_property(main.song.player, "pitch_scale", 1.5, 0.6)
	await _wait(0.9)
	_laughs(ruth)
	_laughs(danny)
	await voice.say("r_chipmunk")
	await _wait(2.2)
	await _shot("47_the_wrong_speed")
	_sfx("flick", main.song.global_position, [plate], 8.0)
	create_tween().tween_property(main.song.player, "pitch_scale", 1.0, 0.9)
	await _wait(3.0)
	# somewhere in this the water has stopped. Nobody notices
	_run_the_bath(false)
	hum.stop()
	await _wait(6.5)
