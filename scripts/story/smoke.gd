extends "res://scripts/story/knife.gd"

# --- 10. The smoke -------------------------------------------------------------
# Who wants what:
#   Danny       went where nobody ever finds him, when the shouting began.
#   Ruth        thinks he is upstairs. She has eyes, and in smoke eyes are no good.
#   the father  wants to get out. He hears everything in this house. He hears this, too.
#   you         are the only one here who can do the dark. Now you count them.

const IN_THERE := Vector3(3.45, 0.0, -2.1)
const AT_THE_DOOR := Vector3(-2.0, 0.05, 2.25)
var _fires: Array = []            # [where, how near you can get to it, its flames]
var _hot := 0.0
var _in_hand: Array = []          # hand in hand behind you: each follows the one before
const AT_YOUR_SIDE := Vector3(-0.2, 0.68, 0.24)
var _joined := AT_YOUR_SIDE       # where your left hand has the first of them (as you stand)
var _hand_t := 0.0
var _smokes: Array = []


func _the_smoke() -> void:
	main.power(false)
	_hands_let_go()
	main.hold_nothing()
	main.place_player(AT_THE_DOOR, Vector3(0.6, 0, -0.6), true)
	_put(father, HIS_CHAIR, main.house.HEARTH, "sit")
	_away(ruth)
	_away(danny)
	_house_burns()
	_front(true)
	_hush(0.0, 0.1)
	var box: Node3D = main.house.find_child("Wardrobe", true, false)
	for n in main.house.find_children("*", "StaticBody3D", true, false):
		if n == box or n.has_meta("hide_ref") and n.get_meta("hide_ref") == box:
			n.remove_meta("hide_ref")
	box.remove_meta("hide") # (nobody hides in it now but him)
	if from != "ruth":
		_put(danny, IN_THERE + Vector3(0, 0, -0.5), IN_THERE + Vector3(0, 0, 3.0), "kneel")
		danny.life.hold = true
	else:
		_put(danny, Vector3(-1.4, 0, 1.6), AT_THE_DOOR)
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
	await _knock_her_home()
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
	await main.you.touches(Vector3(3.5, 1.08, -2.338), 0.7, {"grip": "flat", "tip": main.you.arms.palm(true), "palm": Vector3.FORWARD, "aim": Vector3(-0.2, 1, 0)})
	_sfx("wardrobe", IN_THERE + Vector3(0, 1.1, 0), _parts(["Wardrobe"]), 6.0)
	live_touch(_prop("Wardrobe"), 5.0)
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
	# behind you, a chair creaks
	_look(Vector3(-0.4, 1.3, -1.2), 0.9)
	await _gets_up(father, 1.6, 8.0)
	father.hold_at = {true: [[father.chest, Vector3(0.21, -0.16, -0.02)], {"grip": "flat", "tip": father.arms.palm(true), "palm": -father.global_basis.x, "out": 0.9, "t": 0.8, "stay": true}]}
	main.prints = 60.0
	await _walk(father, [Vector3(-0.9, 0, -0.2), Vector3(-1.7, 0, 1.4)], 0.75)
	_loud(voice._mouths["danny"], 12.0)
	father.pace = 0.6
	father.follow(PackedVector3Array([father.global_position, Vector3(-2.0, 0, 2.5)]))
	await voice.say("d_dad")
	father.nav_path = PackedVector3Array()
	father.act = "still"
	await _wait(0.85)
	await _shot("93_he_heard")
	await _wait(1.35)
	_loud(voice._mouths["danny"], 5.0)
	_out_into_the_rain()
	await _until(func(): return father.global_position.z > 5.0, 14.0)
	await voice.say("n_heard")
	_look(_head(danny), 0.8)
	may_use = true
	_seen.clear()
	danny.become("hand", 0.7)
	await _wait_event("use", "E     TAKE HIS HAND", 8.0, Callable(), 14.0)
	_you_hold(danny, true, false, 0.5)
	await _wait(0.5)
	main.scanner.feel(danny, danny.hand_r.global_position, 9.0, false, 0.45)
	_sfx("cloth", danny.hand_r.global_position, [], 5.0)
	danny.watch = null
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


## Out through the front door, and on, to the one place where the rain makes no sound (rain.gd).
func _out_into_the_rain() -> void:
	await _walk(father, [Vector3(-2.0, 0, 3.4), Vector3(-2.2, 0, 5.4), Vector3(-3.4, 0, 6.8), Vector3(-3.95, 0, 7.15)], 0.8)
	_face(father, Vector3(-4.7, 0, 7.15))
	await _wait(0.8)
	father.hold_at = {}
	father.become("kneel", 1.4)


## You are where the way out is. So make a noise.
func _knock_her_home() -> void:
	cinema.bars(true, 0.8)
	_you_go(AT_THE_DOOR, Vector3(1.6, 0, 0.4))
	_put(ruth, Vector3(13.9, F, 0.0), Vector3(16, F, 0))
	_loud(voice._mouths["ruth"], 16.0)
	await _until(func(): return danny.nav_path.is_empty(), 4.0)
	_walk(danny, [AT_THE_DOOR * Vector3(1, 0, 1) + Vector3(0.12, 0, -0.52)], 0.9) # (beside you: there has to be room for her)
	await voice.say("d_whereruth")
	_look(Vector3(4.0, 1.4, 0.0), 0.8)
	await voice.say("r_cantsee")
	await voice.say("m_listen")
	may_use = true
	ruth.step_scale = 2.4
	main.prints = 12.0
	var to_us := (AT_THE_DOOR + Vector3(0.66, -0.05, -0.08))
	var legs := [Vector3(16.0, F, 0.1), Vector3(13.0, 0, 3.9), Vector3(6.6, 0, 0.0), Vector3(4.2, 0, 0.05), to_us]
	for i in 5:
		_seen.clear()
		await _wait_event("use", "E     KNOCK, SO THAT SHE CAN FIND YOU", 5.0, func(): voice.say("r_again"), 12.0)
		cinema.prompt("")
		await main.you.knocks(Vector3(-2.5, 1.1, 2.94), Vector3.FORWARD, func():
			main.law.happen("knock", Vector3(-2.5, 1.1, 2.95), {"db": 8.0, "parts": [main.front_door]})
			main.sound_sight.pulse(Vector3(-2.4, 1.1, 2.7), 1.4, 3.2, 0.9), 2)
		if i == 4: # (round what fell from the ceiling)
			await _walk(ruth, [Vector3(3.2, 0, 1.0), Vector3(2.4, 0, 1.75), Vector3(-0.7, 0, 2.05), legs[4]], 1.5)
		else:
			await _goes(ruth, legs[i], 1.7, 14.0, YELLOW)
		if i == 3:
			_loud(voice._mouths["ruth"], 6.0)
			_look(Vector3(2.6, 1.2, 1.4), 0.8)
			get_tree().create_timer(1.2, false).timeout.connect(func(): _shot("94_out_of_the_smoke"))
	may_use = false
	ruth.step_scale = 1.0
	_face(ruth, main.player.global_position)
	_look(_head(ruth), 0.5)
	# one arm round each of you
	var you: Vector3 = main.player.global_position + Vector3(0, 0.95, 0)
	var arm: Vector3 = you + ((ruth.global_position - you) * Vector3(1, 0, 1)).normalized() * 0.15
	ruth.hold_at = {true: [arm, {"grip": "cup", "tip": ruth.arms.palm(true), "palm": you - arm, "t": 0.5}], false: [[danny.chest, Vector3(0, 0.02, 0.13)], {"grip": "flat", "tip": ruth.arms.palm(false), "t": 0.6}]}
	await _wait(0.5)
	main.scanner.feel(ruth, arm, 9.0, false, 0.45)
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


func _set_alight(at: Vector3, wide: float, high: float, near: float, seconds := 0.2) -> void:
	var f: Node3D = main.fire.small(wide, high, clampf(wide * high * 0.75, 0.15, 0.6), 0.5)
	f.global_position = at
	create_tween().tween_property(f, "burn", 1.15, seconds)
	_fires.append([at, near, f])


func _put_out() -> void:
	for f in _fires:
		f[2].queue_free()
	_fires.clear()
	for s in _smokes:
		if is_instance_valid(s):
			s.queue_free()
	_smokes.clear()
	main.scanner.set_smoke(0.0)
	main.fire.spread(main.house.HEARTH + Vector3(0, 0.16, 0.3))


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
	var ahead: Vector3 = main.player.global_position
	var arm := 0.0
	for p in _in_hand:
		var back: Vector3 = p.global_position - ahead
		back.y = 0.0
		arm = maxf(arm, back.length())
		if back.length() > 0.62:
			p.act = ""
			p.pace = clampf(1.0 + (back.length() - 0.6) * 3.0, 1.0, 2.4)
			var to := ahead + back.normalized() * 0.5
			p.follow(PackedVector3Array([Vector3(to.x, p.global_position.y, to.z)]))
		ahead = p.global_position
	main.player.careful = clampf(1.0 - (arm - 0.8) * 1.6, 0.3, 1.0) # (you go no faster than they can, or your arm tells you)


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


func _bot_smoke_back() -> void:
	for p in [Vector3(3.3, 0, 0.3), Vector3(2.5, 0, 1.75), Vector3(-0.6, 0, 1.95), Vector3(-1.9, 0, 2.2)]:
		await _bot_go(p)
		await _wait(0.5)
