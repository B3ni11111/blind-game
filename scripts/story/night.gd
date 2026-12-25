extends "res://scripts/story/records.gd"

# --- 8. The house at night ----------------------------------------------------
# Who wants what:
#   the father  counts them: a knock on every door, at half past ten and again at three. Somebody left
#               once. He hums while all is well; the keys jingle on the washing machine all night, and
#               when that stops, he knows. He turns the whole house off, and looks for you with his tongue.
#   Ruth        has everything ready but somebody who can walk through this house in the dark. She does
#               not know what is under the hollow board. She thinks their mother went without them.
#   Danny       is to be asleep. He answers for all of them, and when that is not enough, he plays the song.
#   you         said yes.

const FUSE_BOX := Vector3(5.75, 1.55, 0.55)   # on the hallway wall


const AT_THE_BOX := Vector3(5.75, 0.0, 0.08)


func _at_night() -> void:
	_close_all_doors()
	main.keys.global_position = KEYS_AT
	main.keys.rotation = Vector3.ZERO
	danny.foot_sound = "step_soft" # (he is dry, and in his socks)
	ruth.foot_sound = "step_soft"
	_click_t = 9.0
	main.coin = true # (he gave it to you by the fire)
	if from == "three": # (the end of it only)
		main.power(false)
		main.place_player(Vector3(-1.9, 0.05, 1.95), Vector3(-1.75, 0, 3.0), true)
		main.take(main.keys)
		_put(father, Vector3(1.0, 0, 0.4), Vector3(-1.9, 0, 1.9))
		cinema.black(0.0, 0.5)
		await _three_o_clock()
		_night = ""
		return
	if from == "dark":
		main.had_keys = true
	if not main.again and not from in ["keys", "dark"]:
		if not from in ["two", "board"]:
			await _the_count()
		await _ruth_wakes_you()
		await _the_hollow_board()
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
			await _wait(1.0)
			voice.say("n_hums")
			await _wait(6.0)
			voice.say("n_jingle")
		cinema.prompt("HIS KEYS     FOLLOW THE JINGLING")
		get_tree().create_timer(9.0, false).timeout.connect(func(): cinema.prompt(""))
		if bot:
			_bot_night()
		await _until(func(): return _seen.has("keys"), 1.0e9)
		await _shot("73_keys")
		main.had_keys = true
		await voice.say("n_keys")
	elif bot:
		_bot_dark()
	await _lights_out()
	await _until(func(): return _seen.has("exit"), 1.0e9)
	await _three_o_clock()
	_night = ""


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
		cinema.prompt("THE FRONT DOOR" + ("     RIGHT CLICK: THROW HIS COIN" if main.coin else ""))
		await _wait(6.0)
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
	main._toggle_grab()
	await _bot_dark()


const KIDS_DOOR := Vector3(13.95, 2.7, -0.7)
const HERS := Vector3(12.45, 2.7, 0.7)
const YOURS := Vector3(6.45, 2.7, -0.7)
const YELLOW := Color(1.0, 0.82, 0.25)
const BLUE := Color(0.35, 0.6, 1.0)
const RED := Color(1.0, 0.16, 0.1)

func _knock_at(door: Vector3, inside: float, tint: Color, db := 0.0) -> void: # `inside`: from which side of it
	_cover = 1.3
	main.law.happen("knock", door + Vector3(0.1, 1.15, inside), {"db": db, "tint": tint})
	main.sound_sight.flash([main.house._doors[{KIDS_DOOR: "KidsDoor", HERS: "RuthDoor", YOURS: "GuestDoor"}[door]]], 1.0, tint)
	var all: bool = main.sound_sight.whole # (seen from far away it has to be bigger)
	main.sound_sight.pulse(door + Vector3(0.1, 1.15, inside * 2.0), 1.6 if all else 1.3, 4.5 if all else 2.8, 1.8 if all else 1.2)
	main.sound_sight.pulse(door + Vector3(0.1, 1.15, -inside * 2.0), 1.4 if all else 0.7, 4.0 if all else 1.7, 1.8 if all else 0.9)


## Half past ten. One knock on every door, and he wants to hear one back.
func _the_count() -> void:
	var door: Node3D = main.house._doors["GuestDoor"]
	var hinge: Node3D = door.get_parent()
	var chair: Node3D = main.house.door_chair
	var there := Vector3(6.66, F, -1.0)
	chair.global_position = there
	main.place_player(Vector3(5.95, F + 0.05, -2.75), Vector3(6.6, F, -0.7), true, 0.95) # on the edge of the bed
	_put(father, Vector3(15.9, F, 0.1), Vector3(12, F, 0))
	_hush(0.0, 3.0)
	main.weather.thunder(0.9)
	await cinema.card("HALF PAST TEN", "THE COUNT", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	live_touch(chair, 3.0) # you put it there yourself, as Ruth told you
	await _wait(1.2)
	await _shot("70_the_chair")
	_look(door.global_position + Vector3(0.2, 0.1, 0), 1.2)
	for tread in [4, 9]:
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 8.0, "tint": RED})
		await _wait(1.5)
	_hush(0.6, 1.5)
	_loud(voice._mouths["father"], 16.0)
	father.step_scale = 1.6
	var stops := [[KIDS_DOOR, 0.62, "f_one", BLUE], [HERS, -0.62, "f_two_c", YELLOW], [YOURS, 0.62, "f_three", Color.WHITE]]
	for i in 3:
		var d: Vector3 = stops[i][0]
		await _walk(father, [Vector3(d.x, F, d.z + stops[i][1])], 1.05)
		_face(father, d)
		await _wait(0.6)
		_knock_at(d, signf(stops[i][1]) * 0.08, RED, 4.0)
		await _wait(0.12)
		if i == 2:
			_shot("70a_a_knock_on_your_door")
		await _wait(0.5)
		await voice.say(stops[i][2])
		await _wait(0.5)
		if i < 2:
			_knock_at(d, -signf(stops[i][1]) * 0.08, stops[i][3], -2.0)
			await _wait(0.9)
	_dread(-18.0, 3.0)
	may_use = true
	_seen.clear()
	if bot:
		await _wait(1.0)
	await _wait_event("use", "E     KNOCK BACK", 6.5, func(): voice.say("f_three2"), 26.0)
	may_use = false
	cinema.prompt("")
	_knock_at(YOURS, -0.08, Color.WHITE, -2.0)
	await _wait(0.12)
	await _shot("70b_you_knock_back")
	await _wait(0.9)
	await voice.say("f_all")
	await _wait(1.8)
	# and then the handle. The door gives a finger's width, and meets the chair
	_push_door(hinge, chair, 1.6, 0.0)
	_sfx("door_locked", door.global_position + Vector3(0.3, 0, 0), [door], -8.0)
	await _wait(1.3)
	_push_door(hinge, chair, 4.0, 0.035)
	_sfx("chair_creak", there + Vector3(0, 0.5, 0), [chair, door], 6.0)
	_loud(breath, 6.0)
	_breathe(Vector2(3.4, 4.6), 0.0)
	await _wait(0.25)
	await _shot("71_the_handle")
	await _wait(2.6)
	await voice.say("f_smart")
	_breathe()
	_dread(-60.0, 4.0)
	await _wait(0.6)
	_loud(breath, BREATH_DB)
	_walk(father, [Vector3(9.0, F, 0), Vector3(15.8, F, 0.0)], 1.0)
	await _wait(2.2)
	hum.play()
	await _wait(1.6)
	await voice.say("n_counted")
	_loud(voice._mouths["father"], 5.0)
	await cinema.black(1.0, 1.6)
	father.step_scale = 1.0
	hum.stop()
	_away(father)
	chair.global_position = there
	await _wait(1.2)


## Two o'clock. Two knocks, so soft that they are nearly not there.
func _ruth_wakes_you() -> void:
	var door: Node3D = main.house._doors["GuestDoor"]
	var chair: Node3D = main.house.door_chair
	var there := Vector3(6.66, F, -1.0)
	chair.global_position = there
	main.place_player(Vector3(5.95, F + 0.05, -2.75), Vector3(6.6, F, -0.7), true, 0.95)
	_put(ruth, Vector3(6.5, F, -0.12), Vector3(6.5, F, -0.7))
	if from == "board":
		chair.global_position = Vector3(7.45, F, -1.45)
		main.house.toggle_door(door)
		_put(ruth, Vector3(6.3, F, -1.75), main.player.global_position)
		cinema.black(0.0, 0.4)
		_hush(0.15, 0.4)
		return
	await cinema.card("TEN PAST TWO", "", 1.4)
	_hush(0.15, 1.0)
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
	_shot("72_ruth_wakes_you")
	await voice.say("r_tonight")
	await voice.say("r_three")
	await _wait(0.3)
	await voice.say("r_board")


## One of the boards out there sounds wrong. She has listened for it for a year. You knock, and hear it.
const BOARD := Vector3(9.35, 2.7, 0.18)

func _the_hollow_board() -> void:
	var parts := {}
	for n in ["HollowBoard", "SmallShoesA", "SmallShoesB", "GateKey"]:
		parts[n] = _prop(n)
	ruth.watch = null
	_walk(ruth, [Vector3(6.45, F, -0.95), Vector3(6.9, F, 0.0), Vector3(10.9, F, 0.25)], 1.1)
	main.release_player()
	cinema.bars(false)
	may_use = true
	_seen.clear()
	cinema.prompt("E     KNOCK ON THE FLOOR OUTSIDE. LISTEN FOR THE HOLLOW BOARD")
	var knocks := 0
	var t := 0.0
	while not _seen.has("board"):
		await get_tree().process_frame
		t += get_process_delta_time()
		if int(_seen.get("use", 0)) > knocks:
			knocks = int(_seen["use"])
			if _knock_on_the_floor():
				_seen["board"] = 1
			elif knocks == 3:
				cinema.prompt("LOWER, WIDER: YOU ARE CLOSER")
			elif knocks == 8:
				voice.say("r_closer")
		if bot and t > 1.6:
			t = 0.0
			var at: Vector3 = [Vector3(7.2, F, 0), Vector3(8.4, F, 0.1), Vector3(9.0, F, 0.0)][mini(knocks, 2)]
			await _bot_go(at)
			await _look(at.lerp(BOARD, 0.6) if knocks < 2 else BOARD, 0.3)
			main._toggle_grab()
			if knocks == 1:
				_shot("72b_knocking")
	cinema.prompt("")
	may_use = false
	cinema.bars(true, 1.0)
	main.player.seated = true
	_face(ruth, BOARD)
	_walk(ruth, [Vector3(9.95, F, 0.3)], 1.0)
	_look(BOARD + Vector3(0, 0.05, 0), 0.7)
	await _until(func(): return ruth.nav_path.is_empty(), 3.0)
	_face(ruth, BOARD)
	ruth.become("kneel", 0.8)
	parts.HollowBoard.global_position = BOARD + Vector3(0, 0.012, 0)
	live_touch(parts.HollowBoard, 2.5)
	main.weather.thunder(0.8)
	await _wait(0.9)
	_sfx("creak", BOARD, [parts.HollowBoard], -2.0)
	await _flies(parts.HollowBoard, BOARD + Vector3(0, 0.03, -0.32), 0.9, 0.06, Vector3(0, 0.12, 0))
	may_use = true
	await _wait_event("use", "E     PUT YOUR HAND IN", 7.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	# shoes. Small ones. Two pairs
	for n in ["SmallShoesA", "SmallShoesB"]:
		var a: bool = n == "SmallShoesA"
		parts[n].global_position = BOARD + Vector3(-0.02 if a else 0.2, 0.04, 0.02)
		main.live.touch(parts[n], 16.0, BLUE if a else YELLOW)
		_sfx("cloth", parts[n].global_position, [parts[n]], 2.0)
		main.scanner.add_touch(parts[n].global_position, 0.22, 6.0)
		await _wait(1.3)
	await voice.say("n_shoes")
	await _shot("72c_two_pairs")
	_look(_head(ruth), 0.9)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 9.0)
	ruth.life.act_out([{"t": 0.8, "r": BOARD + Vector3(0.2, 0.12, 0.05), "look": Vector3(-0.35, 0, 0)}, {"t": 9.0, "r": BOARD + Vector3(0.2, 0.12, 0.05), "look": Vector3(-0.35, 0, 0)}])
	await _wait(1.8)
	await voice.say("r_alone")
	await _wait(1.6)
	await voice.say("r_us")
	await _wait(1.0)
	_look(BOARD, 0.7)
	parts.GateKey.global_position = BOARD + Vector3(-0.16, 0.03, 0.1)
	live_touch(parts.GateKey, 4.0)
	_sfx("keys_jingle", parts.GateKey.global_position, [parts.GateKey], -10.0)
	await voice.say("r_gate")
	for n in ["SmallShoesA", "SmallShoesB", "GateKey"]: # (she takes them with her)
		_put_away(n)
	ruth.become("", 0.8)
	await _wait(0.8)
	_look(_head(ruth), 0.6)
	await voice.say("r_go")
	_ruth_fetches_danny()


## Your knuckles, where you look. The nearer the hollow, the lower it sounds, and the wider it opens.
func _knock_on_the_floor() -> bool:
	var cam: Camera3D = main.player.camera
	var ahead := -cam.global_basis.z
	var out := Vector3(ahead.x, 0, ahead.z).normalized() * 0.7
	if ahead.y < -0.15:
		out = ahead * ((cam.global_position.y - F) / -ahead.y)
		out.y = 0.0
	var at: Vector3 = main.player.global_position + out.limit_length(1.15)
	at.y = F + 0.01
	var off := Vector2(at.x - BOARD.x, at.z - BOARD.z).length()
	var near := clampf(1.0 - off / 2.6, 0.0, 1.0)
	main.law.happen("knock", at, {"db": lerpf(-9.0, 1.0, near), "pitch": lerpf(1.3, 0.55, near), "noise": 1.5})
	main.scanner.add_touch(at, lerpf(0.12, 0.75, near * near), lerpf(0.9, 3.2, near))
	main.sound_sight.pulse(at + Vector3(0, 0.05, 0), lerpf(0.6, 1.6, near), lerpf(0.9, 3.4, near), lerpf(0.5, 2.4, near))
	return off < 0.42


## With the light off he is as blind as you are. So he does what you do. He has practised.
var _click_t := 9.0

func _he_looks(delta: float) -> void:
	_click_t -= delta
	if _click_t > 0.0 or main._ending != "" or father.global_position.y < -5.0:
		return
	_click_t = randf_range(8.0, 12.0)
	_one_breath() # (you have as long as it takes him to breathe in)
	await _wait(1.0)
	if _night != "hunt" or main._ending != "":
		return
	he_clicks(7.0, 1.7)
	main._shock = maxf(main._shock, 0.35)
	get_tree().create_timer(0.5, false).timeout.connect(func(): _shot("75_not_your_click"))
	if not _his_first:
		_his_first = true
		_sting("sting_soft", -4.0)
		voice.say("n_notmine")
	var from_at: Vector3 = father.head.global_position
	var you: Vector3 = main.player.camera.global_position
	var far := from_at.distance_to(you)
	if main._hide or far > 7.0 or absf(father.global_position.y - main.player.global_position.y) > 1.2:
		return
	var q := PhysicsRayQueryParameters3D.create(from_at, you, 1)
	q.exclude = [main.player.get_rid()]
	if not get_viewport().world_3d.direct_space_state.intersect_ray(q).is_empty():
		return # (something was in the way: to him you are a wall)
	await _wait(far / 12.0 + 0.35)
	if _night == "hunt" and main._ending == "":
		_sting("sting_soft", 2.0)
		voice.say("f_there")
		main.stalker.hear(main.player.global_position, 60.0)


var _his_first := false


var _cover := 0.0           # how long there is still noise enough to turn a key in (s)
var _pin := false           # Danny is playing it
var _far_eye: Camera3D      # when it is quiet enough, you hear a whole house at once


## Three o'clock. He has never missed a count. While he goes from door to door upstairs, you stand
## at the front door with three keys, and hear all of the house at once.
func _three_o_clock() -> void:
	main.stalker.enabled = false
	main.fear.npc = null
	_night = "count"
	hum.stop()
	_dread(-60.0, 2.0)
	father.act = ""
	father.nav_path = PackedVector3Array()
	cinema.bars(true, 1.0)
	may_use = false
	main.player.seated = true
	main.scanner.start_fade()
	_hush(0.85, 1.0)
	_look(Vector3(-1.6, 1.1, 3.0), 0.8)
	await _wait(1.0)
	voice.say("n_three")
	if father.global_position.distance_to(main.player.global_position) > 7.0:
		_put(father, Vector3(12.0, 0, 3.8), Vector3(15, 0, 3.9))
	await _wait(2.6)
	_he_counts()
	_far_away()
	_seen.erase("use")
	may_use = true
	cinema.prompt("E     TRY A KEY, WHILE HE MAKES A NOISE")
	var tries := 0
	var used := 0
	var t := 0.0
	while true:
		await get_tree().process_frame
		var d := get_process_delta_time()
		_cover -= d
		t += d
		if bot and _cover > 0.5 and t > 5.0 or t > 26.0 and _pin and tries >= 2: # (in the end your hands do it by themselves)
			t = 0.0
			_seen["use"] = used + 1
		if int(_seen.get("use", 0)) <= used:
			continue
		used = int(_seen["use"])
		if tries >= 2 and _pin:
			break
		tries += 1
		var lock := Vector3(-1.6, 1.0, 3.0)
		_sfx("keys_jingle", lock, [main.keys], -6.0)
		_sfx("door_locked", lock, [main.front_door], -4.0 if _cover > 0.0 else 4.0)
		main.sound_sight.pulse(lock - Vector3(0, 0, 0.2), 0.8, 1.6, 0.8)
		if _cover <= 0.0: # he heard that
			_wait_for_it = 2.6
			voice.say("f_who")
		elif tries == 2:
			voice.say("n_two")
	cinema.prompt("")
	may_use = false
	_sfx("unlock", Vector3(-1.6, 1.0, 3.0), [main.front_door], 2.0)
	await _wait(0.8)
	main.song.tear_off() # and upstairs it stops, in the middle of a word
	_sfx("needle_off", main.house.DISC_AT, [], 8.0)
	main.sound_sight.pulse(main.house.DISC_AT, 1.4, 4.0, 0.5)
	_hush(1.0, 0.1)
	await _wait(2.4)
	_whole(false)
	main.sound_sight.hush = 1.0
	await _wait(0.6)
	for tread in [9, 4]:
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 16.0, "tint": RED})
		await _wait(1.6)
	_away(danny)
	_away(ruth)


## Out through the wall, until there is the whole of it: a doll's house in the dark, with nothing in
## it but what sounds.
func _far_away() -> void:
	if _far_eye == null:
		_far_eye = Camera3D.new()
		_far_eye.cull_mask = (1 << 10) | (1 << 11)
		_far_eye.far = 90.0
		main.add_child(_far_eye)
	var cam: Camera3D = main.player.camera
	_far_eye.global_transform = cam.global_transform
	_far_eye.fov = 75.0
	_far_eye.make_current()
	_whole(true)
	voice.say("n_whole")
	var was := cam.global_transform
	var to := Transform3D(Basis(), Vector3(2.6, 8.0, 18.5)).looking_at(Vector3(6.9, 2.5, 0.0), Vector3.UP)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float):
		_far_eye.global_transform = was.interpolate_with(to, k)
		_far_eye.fov = lerpf(75.0, 42.0, k)
		main.scanner.set_whole(maxf(0.001, k * 0.13)), 0.0, 1.0, 5.0)


## Nothing is in the way of a sound any more. (Your ears stay where you are.)
var _ears: AudioListener3D

func _whole(on: bool) -> void:
	main.sound_sight.whole = on
	main.live.set_held(null if on else main.held)
	if not on:
		main.scanner.set_whole(0.0)
		if _ears:
			_ears.queue_free()
			_ears = null
		main.player.camera.make_current()
		return
	_ears = AudioListener3D.new()
	main.player.camera.add_child(_ears)
	_ears.make_current()


var _wait_for_it := 0.0     # he has stopped, to listen

func _pause_if_heard(seconds: float) -> void:
	await _wait(seconds)
	while _wait_for_it > 0.0:
		var w := _wait_for_it
		_wait_for_it = 0.0
		await _wait(w)


func _he_counts() -> void:
	main.prints = 5.0
	father.step_scale = 1.8
	_loud(voice._mouths["father"], 30.0)
	_put(ruth, KIDS_DOOR + Vector3(0, 0, -0.7), KIDS_DOOR) # she is with Danny's bed, in case; and he is in hers
	_put(danny, HERS + Vector3(0.1, 0, 0.75), HERS)
	await _walk(father, [Vector3(14.6, 0, 3.9), Vector3(16.0, 0, 4.0)], 1.5)
	for tread in [4, 9]:
		_cover = 1.2
		main.law.happen("creak", Vector3(16.7, tread * 0.18, 4.3 - (tread - 0.5) * 0.21875), {"db": 14.0, "tint": RED})
		main.sound_sight.pulse(Vector3(16.7, tread * 0.18 + 0.4, 4.3 - tread * 0.219), 1.2, 2.2, 0.9)
		await _pause_if_heard(1.4)
	_put(father, Vector3(15.9, F, 0.05), KIDS_DOOR)
	var stops := [[KIDS_DOOR, 0.62, "f_one", YELLOW], [HERS, -0.62, "f_two_c", BLUE], [YOURS, 0.62, "f_three", Color.WHITE]]
	for i in 3:
		var d: Vector3 = stops[i][0]
		await _walk(father, [Vector3(d.x, F, d.z + stops[i][1])], 1.35)
		_face(father, d)
		await _pause_if_heard(0.7)
		_knock_at(d, signf(stops[i][1]) * 0.08, RED, 14.0)
		await _wait(0.6)
		_cover = 1.4
		await voice.say(stops[i][2])
		await _wait(0.7)
		if i < 2:
			_knock_at(d, -signf(stops[i][1]) * 0.08, stops[i][3], 10.0)
			await _pause_if_heard(1.2)
			if i == 1:
				await _wait(0.12)
				_shot("76_the_whole_house")
				voice.say("n_wrong")
	await _wait(2.4)
	_cover = 1.2
	await voice.say("f_threeq") # nobody
	await _wait(1.4)
	var door: Node3D = main.house._doors["GuestDoor"]
	_cover = 1.2
	_sfx("door_creak", door.global_position, [door], 10.0)
	main.sound_sight.pulse(YOURS + Vector3(0, 1.0, -1.0), 1.2, 3.4, 1.6)
	await _wait(2.6)
	# and then, from Ruth's room, with a pin, and some paper
	main.song.hue = 0.58
	main.song.many = 0.9
	main.song.play_in("night")
	main.song.play()
	main.song.player.volume_db = 6.0
	main.song.player.unit_size = 14.0
	_cover = 1.0e6
	await _wait(3.4)
	_face(father, HERS)
	voice.say("f_anna")
	await _wait(1.6)
	_shot("77_anna")
	get_tree().create_timer(6.0, false).timeout.connect(func(): _shot("77b_down_the_stairs"))
	await _walk(father, [Vector3(9.4, F, 0.0), Vector3(11.3, F, 0.0)], 0.7)
	_face(father, HERS)
	_pin = true
	cinema.prompt("E     THE LAST KEY")


func _bot_dark() -> void:
	await _until(func(): return _night == "dark", 30.0)
	await _bot_go(Vector3(9.3, 0, 0))
	await _look(Vector3(5.0, 1.0, 0), 0.4)
	await _wait(1.0)
	main._do_scan()
	await _until(func(): return _night == "hunt", 12.0)
	await _bot_go(Vector3(8.8, 0, 2.7))
	print("bot: hunted, state=%d, %.1f m away" % [main.stalker.state, father.global_position.distance_to(main.player.global_position)])
	_click_t = 0.6
	await _wait(3.2)
	await _bot_go(Vector3(-2.0, 0, 2.3))
	await _look(Vector3(-2.0, 1.1, 3.1), 0.3)
	main._toggle_grab()
