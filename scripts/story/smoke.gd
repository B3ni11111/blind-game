extends "res://scripts/story/knife.gd"

# --- 10. The smoke -------------------------------------------------------------
# Who wants what:
#   Danny       went where nobody ever finds him, when the shouting began.
#   Ruth        thinks he is upstairs. She has eyes, and in smoke eyes are no good.
#   the father  lies where he fell, and burns, and hums her tune. He does not get to the end of it.
#   you         are the only one here who can do the dark. You find him, she finds you, and you count them.

const IN_THERE := Vector3(3.45, 0.0, -2.1)
const AT_THE_DOOR := Vector3(-2.0, 0.05, 2.25)
var _hot := 0.0
var _in_hand: Array = []          # hand in hand behind you: each follows the one before
const AT_YOUR_SIDE := Vector3(-0.2, 0.68, 0.24)
var _joined := AT_YOUR_SIDE       # where your left hand has the first of them (as you stand)
var _hand_t := 0.0


func _the_smoke() -> void:
	main.power(false)
	_hands_let_go()
	main.hold_nothing()
	main.place_player(AT_THE_DOOR, Vector3(0.6, 0, -0.6), true)
	_he_lies()
	_away(ruth)
	_away(danny)
	_house_burns()
	_his_fires(0.2)
	var one := _a_log()
	one.global_position = HE_FALLS + HIS_HEAD_WAY * 0.72 + Vector3(0.12, 0.4, 0.08)
	_front(true)
	if from != "ruth": # it is heard all over the house
		_his_tune("hum_burn")
		hum.play()
		_loud(hum, 4.0)
	else:
		father.writhe = 0.0
	_hush(0.0, 0.1)
	var box: Node3D = main.house.find_child("Wardrobe", true, false)
	for n in main.house.find_children("*", "StaticBody3D", true, false):
		if n == box or n.has_meta("hide_ref") and n.get_meta("hide_ref") == box:
			n.remove_meta("hide_ref")
	box.remove_meta("hide") # (nobody hides in it now but him)
	if from != "ruth":
		_put(danny, IN_THERE + Vector3(0, 0, -0.42), IN_THERE + Vector3(0, 0, 3.0), "kneel")
		danny.life.hold = true
	else:
		_put(danny, Vector3(-1.4, 0, 1.6), AT_THE_DOOR)
	if from == "hand": # (a test: you turn round in the narrow hallway, again and again, with him at your hand)
		await _bot_turns_round()
	await _wait(0.6)
	await cinema.card("TEN PAST THREE", "THE SMOKE", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	await _wait(0.7)
	await _shot("90_all_of_it_at_once")
	await voice.say("n_lit")
	_smoke(0.6, 7.0)
	if from != "ruth":
		await _where_is_he()
		await _found()
	else:
		_in_hand = [danny]
	await _click_her_home()
	_hands_let_go()
	main.fire.burn = 0.0


func _where_is_he() -> void:
	_loud(voice._mouths["ruth"], 14.0)
	_put(ruth, Vector3(13.0, F, 0.0), Vector3(4, F, 0))
	await voice.say("r_calls2")
	await voice.say("r_cantsee")
	await _wait(0.85)
	_two_knocks() # and that did not come from upstairs
	await _look(Vector3(2.6, 1.0, -1.6), 1.0)
	await _wait(0.6)
	await voice.say("n_inthere")
	main.release_player()
	cinema.bars(false)
	may_use = true
	var to_him := func() -> float: return Vector2(main.player.global_position.x - IN_THERE.x, main.player.global_position.z - IN_THERE.z).length()
	_goal("DANNY     A CLICK GOES THROUGH SMOKE", func(): return to_him.call() < 1.2)
	if bot:
		_bot_smoke()
	var t := 0.0
	var fell := false
	while to_him.call() > 1.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 6.0:
			t = 0.0
			_two_knocks()
		if not fell and main.player.global_position.distance_to(AT_THE_DOOR) > 1.1:
			fell = true
			_the_ceiling()


## His knock. All clear, it used to mean.
func _two_knocks() -> void:
	for i in 2:
		main.law.happen("knock", Vector3(3.25, 1.0, -2.3), {"parts": _parts(["Wardrobe"]), "tint": BLUE, "db": 6.0})
		main.sound_sight.pulse(Vector3(3.25, 1.0, -2.2), 1.3, 2.4, 0.9)
		await _wait(0.34)


## Where you would have walked.
func _the_ceiling() -> void:
	main._shock = 1.0
	_sfx("log", Vector3(0.9, 1.2, 0.3), [], 14.0)
	_sting("sting_soft", 2.0)
	for i in 4:
		_set_alight(Vector3(-0.1 + i * 0.62, 0.02, 0.0 + i * 0.22), 0.36, 0.75 + 0.25 * (i % 2), 0.52, 0.8)
	main.fire.flare = maxf(main.fire.flare, 1.0)
	_look(Vector3(0.9, 0.8, 0.3), 0.3)
	await _wait(0.9)
	_shot("91_the_ceiling")
	await _wait(0.6)
	cinema.prompt("GO ROUND IT")
	await _wait(2.8)
	cinema.prompt("")


## Nobody ever finds him in there.
func _found() -> void:
	_seen.clear()
	await _wait_event("use", "E     OPEN IT", 6.0, _two_knocks, 30.0)
	cinema.prompt("")
	may_use = false
	cinema.bars(true, 0.8)
	main.player.seated = true
	await _you_go(Vector3(3.45, 0.05, -1.8), Vector3(3.5, 1.1, -2.34), 1.0) # (as near as an arm is long)
	await main.you.touches(Vector3(3.5, 1.08, -2.338), 0.7, {"grip": "flat", "tip": main.you.arms.palm(true), "palm": Vector3.FORWARD, "aim": Vector3(-0.2, 1, 0)})
	_sfx("wardrobe", IN_THERE + Vector3(0, 1.1, 0), _parts(["Wardrobe"]), 6.0)
	live_touch(_prop("Wardrobe"), 5.0)
	_prop("Wardrobe").get_parent().swing(true, 0.6)
	for leaf in _prop("Wardrobe").get_parent().leaves:
		live_touch(leaf, 4.0)
	_you_go(Vector3(3.4, 0.05, -1.12), IN_THERE)
	await _wait(0.5)
	_look(_head(danny) + Vector3(0, 0.1, 0), 0.6)
	danny.life.hold = false
	_sfx("gasp", danny.head.global_position, [], 10.0) # he has held it for as long as he could
	danny.watch = main.player.camera
	await _wait(1.0)
	_loud(voice._mouths["danny"], 5.0)
	await _shot("92_found_him")
	await voice.say("d_found")
	await _walk(danny, [IN_THERE + Vector3(0, 0, 0.05)], 0.6)
	# and by the fire it has not stopped
	_look(Vector3(-0.4, 1.0, -1.2), 0.9)
	danny.watch = father.head
	_loud(hum, 8.0)
	await _wait(2.6)
	_loud(voice._mouths["danny"], 6.0)
	await voice.say("d_dadq")
	await _wait(0.5)
	# three notes, and the third gives way
	_his_tune("hum_die")
	_loud(hum, 10.0)
	_look(HE_FALLS + HIS_HEAD_WAY * 1.1 + Vector3(0, 0.3, 0), 1.6)
	await _wait(3.4)
	create_tween().tween_property(father, "writhe", 0.0, 1.6)
	await _wait(1.8)
	await _shot("93_the_third_note")
	await voice.say("n_unfinished")
	await _wait(0.5)
	_look(_head(danny), 0.8)
	danny.watch = main.player.camera
	may_use = true
	_seen.clear()
	danny.become("hand", 0.7)
	await _wait_event("use", "E     TAKE HIS HAND", 8.0, Callable(), 14.0)
	_you_hold(danny, true, false, 0.5)
	await _wait(0.5)
	danny.watch = null
	main.scanner.feel(danny, danny.hand_r.global_position, 9.0, false, 0.45)
	_sfx("cloth", danny.hand_r.global_position, [], 5.0)
	_in_hand = [danny]
	danny.step_scale = 1.4
	main.release_player()
	cinema.bars(false)
	cinema.prompt("THE FRONT DOOR     HE HOLDS ON TO YOU")
	if bot:
		_bot_smoke_back()
	var t := 0.0
	while Vector2(main.player.global_position.x - AT_THE_DOOR.x, main.player.global_position.z - AT_THE_DOOR.z).length() > 0.95:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 2.6:
			t = 0.0
			main.scanner.feel(danny, danny.hand_r.global_position, 3.2, false, 0.45)
	cinema.prompt("")


## How far she dares, each time.
const HER_STEPS := [Vector3(6.6, 0.0, 0.05), Vector3(4.4, 0.0, 0.1), Vector3(3.0, 0.0, 1.15), Vector3(1.35, 0.0, 1.85)]

## You are where the way out is, and she cannot see it. So: you click, she clicks back, and she comes as
## far as she dares. And again.
func _click_her_home() -> void:
	cinema.bars(true, 0.8)
	_you_go(AT_THE_DOOR, Vector3(1.6, 0, 0.4))
	_put(ruth, Vector3(13.9, F, 0.0), Vector3(16, F, 0))
	_loud(voice._mouths["ruth"], 16.0)
	await _until(func(): return danny.nav_path.is_empty(), 4.0)
	_walk(danny, [AT_THE_DOOR * Vector3(1, 0, 1) + Vector3(0.12, 0, -0.52)], 0.9) # (beside you: there has to be room for her)
	await voice.say("d_whereruth")
	_look(Vector3(4.0, 1.4, 0.0), 0.8)
	await voice.say("r_cantsee")
	_thicken()
	main.fear.wander(0.45, 120.0, 0.15) # the smoke gets into your head
	await voice.say("m_listen")
	await voice.say("m_click")
	may_use = true
	ruth.step_scale = 2.4 # (she stamps: you hear her come)
	main.prints = 12.0
	var to_us := (AT_THE_DOOR + Vector3(0.66, -0.05, -0.08))
	var clicks := int(_seen.get("scan", 0))
	for i in HER_STEPS.size() + 1:
		if int(_seen.get("scan", 0)) == clicks: # (one that you made while she was still walking counts)
			await _wait_event("scan", "SPACE     CLICK, AND SHE CLICKS BACK" if i == 0 else "SPACE     CLICK AGAIN", 6.0, func(): voice.say("r_again"), 14.0)
		cinema.prompt("")
		await _wait(0.45)
		_her_click()
		clicks = int(_seen.get("scan", 0))
		await _wait(0.45)
		if i == 0: # down the stairs, feeling for every one of them
			await _goes(ruth, HER_STEPS[0], 2.2, 10.0, YELLOW)
		elif i < HER_STEPS.size():
			await _walk(ruth, [HER_STEPS[i]], 1.2)
			if i == 2: # and what is left of the ceiling comes down, just in front of her
				await _something_falls()
		else: # she has found you
			_look(_head(ruth), 0.8)
			await _walk(ruth, [Vector3(-0.3, 0.0, 2.05), to_us], 1.3)
		if i == 3:
			_shot("94_out_of_the_smoke")
	may_use = false
	cinema.prompt("")
	ruth.step_scale = 1.0
	_loud(voice._mouths["ruth"], 6.0)
	_face(ruth, main.player.global_position)
	_look(_head(ruth), 0.5)
	# one arm round each of you
	var you: Vector3 = main.player.global_position + Vector3(0, 0.95, 0)
	var arm: Vector3 = you + ((ruth.global_position - you) * Vector3(1, 0, 1)).normalized() * 0.15
	ruth.hold_at = {true: [arm, {"grip": "cup", "tip": ruth.arms.palm(true), "palm": you - arm, "t": 0.5}], false: [[danny.chest, Vector3(0, 0.02, 0.13)], {"grip": "flat", "tip": ruth.arms.palm(false), "t": 0.6}]}
	await _wait(0.5)
	main.scanner.feel(ruth, arm, 9.0, false, 0.45)
	main.fear.wander(0.0, 0.0, 0.5) # she has you: it clears
	await voice.say("r_got")
	await _wait(0.5)
	# one knock, one hand; and now it is you who counts
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     COUNT", 8.0, Callable(), 12.0)
	may_use = false
	cinema.prompt("")
	var on := {"grip": "cup", "tip": main.you.arms.palm(true), "palm": Vector3.DOWN, "t": 0.5}
	main.you.hold_at[true] = [[danny.head, Vector3(0, 0.215, -0.02)], on.duplicate()] # (your hand, on each of them)
	_look(_head(danny), 0.4)
	await _wait(0.4)
	main.scanner.feel(danny, danny.head.global_position, 9.0, false, 0.4)
	await voice.say("m_one")
	main.you.hold_at[true] = [[ruth.head, Vector3(0.09, 0.1, -0.05)], on.merged({"palm": -ruth.global_basis.x}, true)]
	_look(_head(ruth), 0.4)
	await _wait(0.4)
	main.scanner.feel(ruth, ruth.head.global_position, 9.0, false, 0.4)
	await voice.say("m_two")
	main.you.hold_at.erase(true)
	_look((_head(ruth) + _head(danny)) * 0.5 - Vector3(0, 0.1, 0), 0.5)
	await voice.say("m_three")
	await _shot("94b_one_two_three")
	await voice.say("n_lastcount")
	await cinema.black(1.0, 1.6)


# --- what burns ----------------------------------------------------------------

func _house_burns() -> void:
	_put_out()
	main.fire.burn = 1.35
	main.fire.spread(Vector3(-1.35, 0.75, -1.35))
	_set_alight(Vector3(-1.5, 0.02, -1.5), 0.62, 1.15, 0.95)        # the rug
	_set_alight(Vector3(-0.95, 0.35, -2.45), 0.45, 1.25, 0.6)       # behind his chair
	_set_alight(Vector3(-3.3, 0.45, -0.6), 0.55, 1.0, 0.9)          # the couch
	_set_alight(Vector3(0.15, 0.9, -2.95), 0.5, 1.45, 0.5)          # the curtains
	_set_alight(Vector3(1.5, 0.78, -1.4), 0.4, 0.8, 0.9)            # the table


## Her answer: she clicks her tongue back at you. Badly. But you hear where it is, and there she is.
func _her_click() -> void:
	var m: AudioStreamPlayer3D = voice._mouths["ruth"]
	m.stream = load("res://audio/tongue_click.wav")
	m.pitch_scale = 0.86
	m.set_meta("mouth", main.sound_sight.loudness_of(m.stream))
	_loud(m, clampf(1.5 * ruth.global_position.distance_to(main.player.global_position), 6.0, 16.0))
	m.play()
	get_tree().create_timer(0.7, false).timeout.connect(func(): m.pitch_scale = 1.0)
	main.sound_sight.pulse(ruth.figure.mouth, 1.2, 2.2, 0.9)
	main.scanner.feel(ruth, ruth.figure.mouth, 1.3, false, 0.9)


## More of it, all the way down: she is in it, and you only just see her.
func _thicken() -> void:
	create_tween().tween_method(func(k: float): main.scanner.set_smoke(k), 0.6, 0.92, 4.0)
	for p in main.people:
		p.figure.set_veil(0.32)
	for way in [[Vector3(5.6, 1.5, 0.0), Vector3(3.6, 1.7, 0.5), Vector3(1.0, 1.7, 1.6), Vector3(-1.4, 1.6, 2.4), Vector3(-2.0, 2.0, 4.0)],
			[Vector3(3.6, 0.8, -0.5), Vector3(2.2, 1.1, 0.4), Vector3(0.4, 1.2, 1.0), Vector3(-0.6, 1.6, 2.6), Vector3(-2.2, 1.8, 4.2)]]:
		var path := []
		for i in way.size():
			path.append([way[i], i * 1.1])
		var cloud := Puff.let_out(main, path, Color(0.42, 0.34, 0.28), 1.6, 0.95, 0.5)
		cloud.stream(3.0)
		cloud.set_meta("smoke", true)
		_smokes.append(cloud)


## A piece of the ceiling, between you and her.
func _something_falls() -> void:
	main._shock = 0.9
	_sfx("log", Vector3(2.2, 1.4, 0.8), [], 14.0)
	_sting("sting_soft", 2.0)
	_set_alight(Vector3(2.15, 0.02, 0.7), 0.42, 0.8, 0.5, 0.6)
	main.fire.flare = maxf(main.fire.flare, 1.0)
	await _wait(0.4)
	_sfx("gasp", ruth.head.global_position, [ruth], 12.0)
	await _wait(0.9)
	await voice.say("r_again")


## It gathers under the ceiling and rolls toward the open door: follow it, and you are out.
func _smoke(thick: float, seconds: float) -> void:
	create_tween().tween_method(func(k: float): main.scanner.set_smoke(k), 0.0, thick, seconds)
	for way in [[Vector3(-1.4, 1.3, -1.4), Vector3(-0.6, 2.2, -0.6), Vector3(-1.2, 2.25, 1.0), Vector3(-2.0, 2.0, 2.6), Vector3(-2.0, 2.0, 3.6), Vector3(-1.8, 3.0, 5.4)],
			[Vector3(1.5, 1.4, -1.4), Vector3(2.0, 2.2, 0.2), Vector3(0.6, 2.3, 1.5), Vector3(-1.4, 2.0, 2.4), Vector3(-2.0, 1.9, 3.6), Vector3(-2.3, 2.9, 5.4)]]:
		var path := []
		for i in way.size():
			path.append([way[i], i * 1.7])
		var p := Puff.let_out(main, path, Color(0.42, 0.34, 0.28), 1.0, 0.75, 0.5)
		p.stream(seconds)
		p.set_meta("smoke", true)
		_smokes.append(p)


## Every frame: you cannot walk into a fire, and nobody lets go of your hand.
func _dances(delta: float) -> void:
	super(delta)
	_hot -= delta
	main.warmth.others = _fires.map(func(f): return [f[0] + Vector3(0, 0.5, 0), 1.3 * f[1]])
	for f in _fires:
		var off: Vector3 = main.player.global_position - f[0]
		off.y = 0.0
		var d := off.length()
		if d < f[1] and d > 0.01 and not main.player.seated:
			main.player.global_position += off / d * (f[1] - d)
			if _hot <= 0.0:
				_hot = 1.6
				main._shock = 0.7
				_sfx("gasp", main.player.camera.global_position, [], 2.0)
	if _in_hand.is_empty():
		return
	var hand := [main.player, _joined] # (yours, behind you)
	main.you.hold_at[false] = [hand, {"grip": 0.02, "tip": main.you.arms.fist(false, 0.016), "out": 0.3, "stay": true}]
	for p in _in_hand:
		p.hold_at[true] = [hand, {"grip": 0.02, "tip": p.arms.fist(true, 0.016), "out": 0.3, "stay": true}]
		hand = [p.hand_l, Vector3(0, -0.07, 0)]
	_hand_t -= delta
	if _hand_t > 0.0:
		return
	_hand_t = 0.2
	_keep_up()


## Behind you, each after the one before, no further than an arm.
func _keep_up() -> void:
	var ahead: Vector3 = main.player.global_position
	var arm := 0.0
	for p in _in_hand:
		var back: Vector3 = p.global_position - ahead
		back.y = 0.0
		arm = maxf(arm, back.length())
		if _lets_you_by(p):
			pass
		elif back.length() > 0.62:
			p.act = ""
			p.pace = clampf(1.0 + (back.length() - 0.6) * 3.0, 1.0, 2.4)
			var to := ahead + back.normalized() * 0.5
			p.follow(PackedVector3Array([Vector3(to.x, p.global_position.y, to.z)]))
		ahead = p.global_position
	main.player.careful = clampf(1.0 - (arm - 0.8) * 1.6, 0.3, 1.0) # (you go no faster than they can, or your arm tells you)


## You have turned round, and whoever holds on to you stands where you want to go: they come past you on the
## side where there is room, and are behind you again.
func _lets_you_by(p: Node3D) -> bool:
	var pl: Node3D = main.player
	var to: Vector3 = (p.global_position - pl.global_position) * Vector3(1, 0, 1)
	var way: Vector3 = pl.wants.normalized()
	if to.length() > 0.75 or pl.wants.length() < 0.3 or way.dot(to.normalized()) < 0.4:
		return false
	var side := way.cross(Vector3.UP)
	if side.dot(to) < 0.0:
		side = -side
	if not p._free_there(side):
		side = -side
	var there := pl.global_position + side * 0.5 + way * 0.12
	p.act = ""
	p.pace = 1.7
	p.follow(PackedVector3Array([Vector3(there.x, p.global_position.y, there.z)]))
	return true


func _hands_let_go() -> void:
	for p in _in_hand:
		p.hold_at.erase(true)
	if not _in_hand.is_empty():
		main.player.careful = 1.0
		main.you.hold_at.erase(false)
	_in_hand.clear()
	_joined = AT_YOUR_SIDE


func _bot_smoke() -> void:
	for p in [Vector3(-0.6, 0, 1.95), Vector3(2.5, 0, 1.75), Vector3(3.3, 0, 0.3), Vector3(3.35, 0, -1.0)]:
		await _bot_go(p)
		if p.x > 2.0 and p.z > 1.0:
			_press(KEY_SPACE)
			await _wait(0.6)
			await _look(Vector3(0.0, 1.0, -0.6), 0.3)
			_shot("91b_through_the_smoke")
			await _wait(0.6)
	await _look(IN_THERE + Vector3(0, 1.0, 0), 0.3)
	await _wait(0.8)
	_press(KEY_E)


func _bot_turns_round() -> void:
	danny.act = ""
	_put(danny, Vector3(5.1, 0, 0.04), Vector3(9, 0, 0))
	main.place_player(Vector3(5.6, 0.05, 0.04), Vector3(9, 0, 0), true)
	main.release_player()
	_in_hand = [danny]
	for x in [7.5, 4.7, 7.0, 4.4, 5.6, 4.8]:
		var was := Time.get_ticks_msec()
		await _bot_go(Vector3(x, 0, 0.04))
		print("bot: to ", x, " in ", (Time.get_ticks_msec() - was) / 1000.0, " s, he is at ", danny.global_position.snappedf(0.01), ", you at ", main.player.global_position.snappedf(0.01))
	# and now he stands in the way with nobody's hand in his
	_hands_let_go()
	danny.act = ""
	danny.bumped.connect(func(_at: Vector3, hard: float): print("bot: walked into him, ", hard))
	for z in [0.0, 0.2, -0.3]:
		_put(danny, Vector3(6.4, 0, z), Vector3(9, 0, 0))
		main.place_player(Vector3(5.6, 0.05, z), Vector3(9, 0, 0), true)
		main.release_player()
		await _bot_go(Vector3(7.4, 0, z))
		print("bot: past him at ", z, ": he is at ", danny.global_position.snappedf(0.01), ", you at ", main.player.global_position.snappedf(0.01))


func _bot_smoke_back() -> void:
	for p in [Vector3(3.3, 0, 0.3), Vector3(2.5, 0, 1.75), Vector3(-0.6, 0, 1.95), Vector3(-1.9, 0, 2.2)]:
		await _bot_go(p)
		await _wait(0.5)
