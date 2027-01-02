extends "res://scripts/story/cake.gd"

# --- 4. Supper ----------------------------------------------------------------
# Who wants what (rules.md, "People act for a reason"):
#   the father  is the good host, and the table is his. He does not get up: people come to him. He
#               wants his glass full, and he wants what you have: to know where everything is.
#   Danny       wants supper to be over without trouble. He eats, and looks at nothing but his plate.
#               Whatever goes wrong, he says that it was him.
#   Ruth        watches him all evening. She has a plan that has been waiting since winter, for
#               somebody who can do the dark, and for a reason. Tonight she is given the reason. She
#               may not say no to him, so she needs an accident, and she waits with it until you
#               really are on your way to him.
#   you         are a polite guest. When a grown man calls you, you go.

func _supper() -> void:
	main.place_player(Vector3(1.05, 0.02, -0.62), Vector3(1.05, 0, -2.2), true, 1.06)
	_put(father, Vector3(1.05, 0, -2.2), Vector3(1.05, 0, 0), "sit")
	_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
	_put(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0), "sit")
	main.scanner.clear()
	_hush(0.3, 2.0)
	if from == "":
		await cinema.card("HALF PAST SEVEN", "SUPPER", 1.6)
	if from in ["", "glass"]:
		await _his_glass()
		main.place_player(Vector3(1.05, 0.02, -0.62), Vector3(1.05, 0, -2.2), true, 1.06)
		_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
		_put(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0), "sit")
	Feast.prepare() # (in the black)
	_put_down_the_glass()
	_hold(false)
	_hush(0.3, 0.5)
	cinema.bars(true, 0.1)
	main.player.camera.rotation.x = -0.42
	await cinema.black(0.0, 2.0)
	await _wait(3.45) # forks, a knife, his mouth: the table draws itself, a touch at a time
	await _shot("20_supper_plates")
	_look(_head(father), 1.6)
	await voice.say("f_eat")
	await _wait(2.25)
	await _shot("20b_he_eats")
	_look((_head(father) + _head(danny)) * 0.5, 1.4)
	if bot:
		_press(KEY_SPACE)
	await _wait(1.2)
	await _shot("21_supper_people")
	await _wait(0.85)
	if from in ["", "glass"]:
		await _his_dinner()
	if from in ["", "glass", "cake"]:
		await _her_cake()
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
	await _wait(3.35)
	_sfx("burp", father.figure.mouth)
	for i in 5:
		father.figure.breathe_out(1.0)
		await _wait(0.09)
	await _wait(0.7)
	await voice.say("f_hear") # (this one is for his children)
	danny.life.hold = false # so they eat
	ruth.life.hold = false
	await _shot("21b_he_hears_everything")
	await _wait(2.4)
	if from in ["", "glass", "cake", "trick"]:
		await _his_trick()
		await _wait(2.45) # forks
		await _not_on_monday()
		await _wait(1.0)
	_hold(true) # and then he says your name
	father.life.act_out([{"t": 0.4, "r": father.life._side(0.13, -0.02, 0.02), "hit": ["fork", 3.0]},
		{"t": 0.9, "r": father.life._side(0.2, 0.06, 0.06), "l": father.life._side(-0.16, 0.1, 0.06), "lean": 0.25}])
	_hush(1.0, 0.5)
	_dread(-15.0, 3.0)
	_breathe(Vector2(9.0, 13.0), 1.0)
	await voice.say("f_come")
	await _wait(1.2)
	await voice.say("n_table")
	await _called()
	# --- you go to him
	cinema.prompt("")
	_you_get_up()
	father.watch = main.player.camera
	create_tween().tween_property(father, "rotation:y", father.rotation.y - 0.7, 1.6).set_trans(Tween.TRANS_SINE) # he turns on his chair, to you
	await _wait(0.85)
	_look(_head(father), 1.0)
	main.player.led_speed = 0.55
	main.player.led = PackedVector3Array([Vector3(0.52, 0, -0.42), Vector3(0.16, 0, -0.85), Vector3(0.14, 0, -1.45)])
	await _wait(0.5)
	_sting("riser", -9.0)
	_look(_head(father), 1.2)
	await _wait(1)
	_look(_head(father), 1.0)
	_shot("21d_on_your_way_to_him")
	await _wait(0.85)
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
	_gets_up(ruth, 0.8)
	_look(_head(ruth), 0.7)
	await _wait(1.4)
	# he knows. He heard it slide
	father.watch = ruth.head
	_look(_head(father), 0.9)
	_one_breath()
	await _wait(0.9)
	await voice.say("f_plate")
	await _shot("23_he_knows")
	_he_gets_up()
	_hush(0.55, 2.5)
	# Danny has a plate of his own to look at. He eats: nothing has happened
	danny.life.hold = false
	# and Ruth keeps the table between her and him, all the way round to you
	_walk(ruth, [Vector3(2.62, 0, -2.12), Vector3(2.74, 0, -1.3), Vector3(2.45, 0, -0.18), Vector3(0.75, 0, -0.1), Vector3(0.2, 0, -0.62), Vector3(0.12, 0, -0.86)], 1.75)
	await _wait(1.15)
	_look(_head(father), 0.8)
	await _until(func(): return ruth.nav_path.is_empty(), 5.0)
	_face(ruth, main.player.global_position)
	_by_the_hand(ruth)
	await _wait(0.5)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 5.0) # her hand, round yours
	_sfx("cloth", main.player.global_position + Vector3(0, 0.8, 0), [], 3.0)
	_look(_head(ruth), 0.5)
	await _wait(0.3)
	await _shot("24_her_hand")
	await voice.say("r_broom")
	_walk(ruth, [Vector3(0.1, 0, -0.3), Vector3(0.7, 0, 0.12), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(5.2, 0, 0.0)], 1.25)
	await _wait(0.55)
	main.player.led_speed = 1.35
	main.player.led = PackedVector3Array([Vector3(0.1, 0, -0.5), Vector3(0.6, 0, 0.08), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(4.6, 0, 0.0)])
	_look(Vector3(3.6, 1.0, 0.1), 0.9)
	await _wait(1.3)
	await _look(_head(father), 0.8) # you look back
	await _shot("25_looking_back")
	await _wait(0.75)
	cinema._black.color.a = 1.0
	main.player.led = PackedVector3Array()
	_by_the_hand(null)
	_breathe()
	await _the_bathroom()


## All of him, over the table, on both his hands.
func _he_gets_up() -> void:
	await _gets_up(father, 1.15, 3.0)
	if father.act != "":
		return
	_face(father, Vector3(1.7, 0, -1.4))
	father.life.act_out([{"t": 0.8, "r": {"at": Vector3(1.32, 0.782, -1.74), "palm": Vector3(0, -1, 0.1), "grip": "flat", "tip": father.arms.palm(true)},
		"l": {"at": Vector3(0.8, 0.782, -1.7), "palm": Vector3(0, -1, 0.1), "grip": "flat", "tip": father.arms.palm(false)}, "lean": 0.85, "hit": ["creak", 3.0, "floor"]}])
	father.watch = ruth.head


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
			_they_look([danny, father], 2.4)
			ruth.life.shake_head()
			await _wait(1.3)
			t += 1.3
			if clicks == 1:
				await _shot("21c_ruth_says_no")
				voice.say("f_mara")
		elif before < 7.0 and t >= 7.0:
			voice.say("f_mara")
		if bot and clicks == 0 and t > 1.5:
			_press(KEY_SPACE)
		elif bot and t > 5.0:
			_press(KEY_E)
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
	await _wait(1.5)
	_hush(0.0, 3.0)
	await _look(_head(ruth), 0.8)
	_by_the_hand(ruth)
	await _wait(0.55)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 9.0) # she holds on to you
	await _wait(0.6)
	voice.say("r_warn")
	await _wait(3.6)
	await _shot("27_never_alone_with_him")
	await _wait(3.15)
	await cinema.black(1.0, 1.2)
	_by_the_hand(null)


# His glass. Full to the top, and all the way through the house: from the kitchen, past the
# telephone, to where he sits and waits for it. What you spill, somebody pays for.
const GLASS_AT := Vector3(13.44, 0.9, 0.62)


func _his_glass() -> void:
	var glass: Node3D = main.house.find_child("FatherGlass", true, false)
	glass.global_position = GLASS_AT
	main.scanner.clear()
	main.place_player(Vector3(12.72, 0.05, 0.35), GLASS_AT, true)
	_put(ruth, Vector3(12.95, 0, 0.98), GLASS_AT)
	var bottle := _prop("Bottle")
	bottle.global_position = ruth.global_position + Vector3(0, 0.9, 0)
	ruth.hold(bottle, true, {"at_once": true})
	_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
	_put(father, Vector3(1.05, 0, -2.2), Vector3(1.05, 0, 0), "sit")
	danny.life.hold = true # nobody begins before he does, and he does not begin without his glass
	father.life.hold = true
	ruth.foot_sound = "step_soft"
	danny.foot_sound = "step_soft"
	_hush(0.0, 0.5)
	hum.play()
	cinema.bars(true, 0.1)
	_look(GLASS_AT, 0.1)
	await cinema.black(0.0, 1.4)
	await _wait(0.6)
	hum.stop()
	_loud(voice._mouths["father"], 16.0)
	await voice.say("f_glass")
	_loud(voice._mouths["father"], 5.0)
	hum.play()
	# she fills it, right to the edge: one hand on the glass, and the neck of the bottle over it
	_look(GLASS_AT + Vector3(0, 0.05, 0), 0.7)
	var top: float = 0.11 * main.GLASS_SIZE
	var toward: Vector3 = ((GLASS_AT - ruth.global_position) * Vector3(1, 0, 1)).normalized()
	var neck := GLASS_AT + Vector3(0, top + 0.05, 0) - toward * 0.012
	var tips := func(steep: float, t: float) -> void: # (how far the bottle is tipped: 0 upright)
		var up := Vector3.UP.rotated(toward.cross(Vector3.DOWN).normalized(), steep)
		var side := up.cross(toward if absf(steep) < 0.5 else Vector3.UP).normalized()
		var to: Array = ruth.with(bottle, true, Transform3D(Basis(side, up, side.cross(up)), neck - up * 0.285))
		to[1]["t"] = t
		ruth.hold_at[true] = to
	ruth.hold_at[false] = ruth.reach_for(glass, false)
	tips.call(0.9, 0.55)
	await _wait(0.6)
	tips.call(2.0, 0.35)
	await _wait(0.3)
	_sfx("pour", GLASS_AT + Vector3(0, 0.1, 0), [glass], 6.0)
	for i in 46:
		get_tree().create_timer(i * 0.038, false).timeout.connect(func():
			main.live.add_pour(neck + Vector3(0, -0.01, 0), GLASS_AT + Vector3(0, top * lerpf(0.1, 0.9, i / 46.0), 0), main.WHISKY))
	var rises := func(k: float) -> void:
		var y := top * lerpf(0.12, 0.93, k)
		main.live.liquid = {"node": glass, "y": y, "r": lerpf(0.026, 0.034, y / top) * main.GLASS_SIZE, "tilt": Vector2(0.05 * sin(k * 60.0), 0.05 * cos(k * 47.0)), "tint": main.WHISKY}
	create_tween().tween_method(rises, 0.0, 1.0, 1.75)
	await _wait(1.15)
	await _shot("20_to_the_top")
	await _wait(0.25)
	tips.call(0.6, 0.3)
	await _wait(0.35)
	_look(_head(ruth), 0.7)
	var said := _saying("r_carry")
	await _wait(0.5)
	ruth.hold_at.erase(true)
	await _until(func(): return said[0], 9.0)
	# and she pushes it over to you
	_look(GLASS_AT + Vector3(0, 0.05, 0), 0.6)
	_sfx("scrape", GLASS_AT, [glass], -3.0)
	create_tween().tween_property(glass, "global_position", GLASS_AT + Vector3(-0.1, 0, -0.03), 0.5).set_trans(Tween.TRANS_SINE)
	await _wait(0.6)
	ruth.hold_at = {}
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE THE GLASS")
	may_use = false
	_sfx("cup", glass.global_position, [glass], -6.0)
	_carry_full(glass)
	main.release_player()
	cinema.bars(false)
	_goal("TAKE IT TO HIM     WALK SLOWLY, STAND STILL WHEN IT SWAYS", func(): return _full.is_empty(), 7.0)
	# she goes ahead with the bottle. Her steps are the way
	_she_goes_ahead(bottle)
	if bot:
		_bot_glass()
	var home: Vector3 = father.life._cup_home
	var near := false
	while not (near and _seen.has("use")):
		await get_tree().process_frame
		var by: bool = Vector2(home.x - main.player.global_position.x, home.z - main.player.global_position.z).length() < 1.35
		if by != near:
			near = by
			may_use = near
			_seen.erase("use")
			cinema.prompt("E     PUT IT DOWN" if near else "")
	may_use = false
	cinema.prompt("")
	var spilt: int = _full.spilt
	main.player.seated = true
	cinema.bars(true, 0.8)
	# down it goes, where it always stands. He has not said a word, and he has it before you have stepped back
	_look(home + Vector3(0, 0.06, 0), 0.6)
	main.you.hold_at.clear()
	await _you_lay(glass, Transform3D(Basis(), home), 0.7)
	_full.clear()
	_sfx("cup", glass.global_position, [glass], -4.0)
	await _wait(0.25)
	await _takes(father, glass, false, 0.6)
	hum.stop()
	_hush(0.9, 0.8)
	_look(_head(father), 0.8)
	await _wait(0.35)
	# all of it, in one go
	father.life.hold = false
	var gulps := [[0.62, 6.0, 0.3], [0.86, 7.0, 0.36], [1.12, 6.0, 0.42]].map(func(g): return {"t": 0.7, "l": {"drink": g[0]}, "mouth": 0.3, "begin": ["gulp", g[1], "mouth"], "look": Vector3(g[2], 0, 0), "keep": true})
	father.life.act_out([{"t": 0.85, "l": {"drink": 0.35}, "mouth": 0.3, "keep": true}] + gulps + [{"t": 0.45, "l": {"drink": 0.2}, "keep": true}] + father.life._set_down_the_cup(7.0) + [{"t": 0.6, "l": "free"}])
	var goes := create_tween()
	goes.tween_interval(0.9)
	goes.tween_method(rises, 1.0, -0.12, 2.0)
	goes.tween_callback(func(): main.live.liquid = {})
	await _wait(1.75)
	await _shot("20c_in_one_go")
	await _wait(1.6)
	father.life.hold = true
	father.watch = danny.head
	await _wait(0.6)
	if spilt == 0:
		await voice.say("f_drop")
		await _wait(0.7)
	else:
		voice.say("f_short")
		await _wait(1.4)
		_look(_head(danny), 0.8)
		danny.life.shake_head()
		danny.watch = father.head
		await _wait(1.85)
		await voice.say("n_fault")
	father.watch = null
	await cinema.black(1.0, 0.7)


## Round the table with it, to where he sits, and to her own place.
func _she_goes_ahead(bottle: Node3D) -> void:
	await _walk(ruth, [Vector3(12.1, 0, 0.2), Vector3(10.4, 0, 0.0), Vector3(7.4, 0, 0.0), Vector3(4.6, 0, 0.0), Vector3(2.95, 0, -0.35), Vector3(2.7, 0, -1.6), Vector3(2.4, 0, -2.32)], 0.72)
	if ruth.act == "sit" or not ruth.has_thing(bottle):
		return
	await _sits_down(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0))
	await _lays(ruth, bottle, Transform3D(Basis(), Vector3(1.5, 0.776, -1.66)), 0.9)
	_sfx("land_glass", bottle.global_position, [bottle], -12.0)
	ruth.life.hold = true


## Over the rim it goes, and onto his floor. He hears that. You get to hear nothing at all.
func _spilled(at: Vector3, times: int) -> void:
	var floor_at := Vector3(at.x, 0.01, at.z)
	for i in 7:
		var to := floor_at + Vector3(randf_range(-0.16, 0.16), 0, randf_range(-0.16, 0.16))
		main.live.add_drop(at + Vector3(randf_range(-0.03, 0.03), 0.08, randf_range(-0.03, 0.03)), to, 0.05 * i)
		get_tree().create_timer(Rhythm.falls(at.y + 0.08 - to.y) + 0.05 * i, false).timeout.connect(func(): _sfx("drop", to, [], 9.0))
	main.scanner.add_touch(floor_at, 0.4, 2.5)
	await _wait(0.6)
	hum.stop()
	_hush(1.0, 0.2)
	if times == 1:
		_shot("20b_spilt")
	await _wait(1.75)
	if _full.is_empty():
		return
	if times == 1: # Danny has a cloth in his hand before anybody has said a word
		var home := Vector3(1.95, 0, -0.62)
		danny.life.hold = false
		await _gets_up(danny, 0.7)
		if _full.is_empty():
			return
		var cloth := _prop("WetCloth")
		await _out_of_pocket(danny, cloth, true, 0.35) # (he always has one)
		if _full.is_empty():
			return
		var way := Array(main.stalker.way(danny.global_position, floor_at))
		way.resize(maxi(way.size() - 1, 0))
		way.append(floor_at + (danny.global_position - floor_at).normalized() * 0.55)
		await _walk(danny, way, 1.6)
		if _full.is_empty():
			return
		_face(danny, floor_at)
		danny.become("kneel", 0.5)
		voice.say("d_ill")
		await _wait(0.3)
		for i in 5:
			var to: Array = danny.with(cloth, true, floor_at + Vector3(0.11 * (1 if i % 2 == 0 else -1), 0.012, 0.03 * (i - 2)))
			to[1]["t"] = 0.5
			danny.hold_at = {true: to}
			_sfx("cloth", floor_at, [cloth], 4.0)
			await _wait(0.52)
		danny.hold_at = {}
		danny.become("", 0.6)
		await _wait(0.6)
		if _full.is_empty():
			return
		get_tree().create_timer(0.02, false).timeout.connect(func():
			await _walk(danny, Array(main.stalker.way(danny.global_position, Vector3(2.4, 0, -0.32))), 1.2)
			if not _full.is_empty() and danny.act == "":
				_put_away("WetCloth")
				_sits_down(danny, home, Vector3(1.95, 0, -2.2)))
	if not _full.is_empty():
		hum.play()
		_hush(0.0, 2.0)


func _bot_glass() -> void:
	await _wait(0.8)
	await _look(Vector3(8.0, 1.1, 0.1), 0.6)
	await _bot_go(Vector3(11.6, 0, 0.1))
	main.player.autopilot = Vector3(0, 0, -1) # it walks as people walk, and it does not stop in time
	var t := 0.0
	while _full.get("spilt", 1) == 0 and t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	main.player.autopilot = Vector3.ZERO
	print("bot: spilt after %.1f s, %.1f m" % [t, 11.6 - main.player.global_position.x])
	await _wait(5.05)
	await _shot("20b_danny_cleans_up")
	await _bot_go(Vector3(0.25, 0, -2.0))
	await _look(father.life._cup_home, 0.4)
	await _shot("20bb_full")
	await _wait(0.4)
	_press(KEY_E)


## He has heard about it, and he wants to see it. Then he wants to have it.
func _his_trick() -> void:
	father.watch = main.player.camera
	_look(_head(father), 1.0)
	danny.life.hold = true
	await voice.say("f_trick")
	ruth.life.hold = true
	_hush(0.8, 0.6)
	_seen.clear()
	await _wait_event("scan", "SPACE     CLICK")
	father.life.hold = true
	_they_look([danny, ruth], 2.6) # (you have shown him. They would rather you hadn't)
	await _wait(1.2)
	await _shot("21a_show_me")
	await _wait(0.7)
	await voice.say("f_again")
	main.scanner.clear()
	await _wait_event("scan", "SPACE     CLICK")
	await _wait(1.35)
	main.scanner.start_fade()
	_hush(1.0, 0.6)
	await _wait(1.3)
	# and then he opens his own mouth
	father.watch = null
	father.life.hold = false
	father.life.act_out([{"t": 0.8, "lean": 0.7, "mouth": 0.0, "look": Vector3(0.1, 0, 0)}, {"t": 0.5, "lean": 0.7, "mouth": 0.55, "begin": ["gulp", 0.0, "mouth"]},
		{"t": 0.09, "mouth": 0.12, "lean": 0.7}, {"t": 2.6, "lean": 0.7, "mouth": 0.1, "look": Vector3(0.05, 0.3, 0.0)}])
	await _wait(1.34)
	he_clicks(11.0, 6.5)
	danny.life.flinch()
	await _wait(0.55)
	await _shot("21aa_he_does_it_too")
	_look(Vector3(1.05, 1.5, 3.0), 0.75) # it has gone past you
	await _wait(1.15)
	danny.life.hold = true
	voice.say("n_tock")
	await _wait(0.6)
	await _shot("21ab_your_own_shadow")
	await _wait(1.85)
	_look(_head(father), 0.9)
	await _wait(0.85)
	father.watch = main.player.camera
	await voice.say("f_purpose")
	await _wait(0.6)
	father.watch = null
	_hold(false)
	_hush(0.3, 1.5)


## His click: the wave goes out from his mouth, and shows what he has in front of him. You stand in
## the way of it too: behind you there is your shadow.
func he_clicks(far: float, hold: float) -> void:
	var at: Vector3 = father.figure.mouth
	_sfx("tock", at)
	at.y = minf(at.y, main.player.camera.global_position.y - 0.1) # (so that yours is as tall as you)
	main.scanner.scan(at, far, hold, 1.0)


## Why it has to be tonight.
func _not_on_monday() -> void:
	_look(_head(father), 1.0)
	voice.say("f_school")
	await _wait(1.3)
	danny.life.hold = true
	await _look(_head(danny), 0.9)
	await _wait(1.55)
	ruth.life.hold = true
	await _look(_head(ruth), 1.0)
	await _wait(0.85)
	var plate: Node3D = main.house.find_child("RuthPlate", true, false)
	ruth.life.act_out([{"t": 0.7, "r": plate.global_position + Vector3(-0.17, 0.03, 0.02), "look": Vector3(0.1, 0.4, 0.0), "hit": ["fork", -4.0]}, {"t": 2.0}])
	await _wait(0.75)
	await _shot("21ab_she_puts_down_her_fork")
	await voice.say("n_fork")
	await _wait(0.7)
	danny.life.hold = false
	ruth.life.hold = false
	await _wait(1.75)
