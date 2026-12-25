extends "res://scripts/story/records.gd"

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


## The keys lie on the running washing machine and jingle: that is how you find them.
func _keys_jingle(delta: float) -> void:
	if _seen.has("keys"):
		return
	_jingle_t -= delta
	if _jingle_t <= 0.0:
		_jingle_t = randf_range(2.2, 3.4)
		_sfx("keys_jingle", KEYS_AT, [main.keys])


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
