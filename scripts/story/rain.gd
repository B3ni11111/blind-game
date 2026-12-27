extends "res://scripts/story/smoke.gd"

# --- 11. The rain --------------------------------------------------------------
# Who wants what:
#   the father  has counted. He says so to the only one who will not contradict him.
#   Danny       has answered for everybody, all his life. He hears his name.
#   Ruth        wants the gate.
#   you         have one hand on either side.

const GRAVE := Vector3(-4.7, 0.0, 7.15) # (Outside.QUIET: where the rain makes no sound)


func _the_rain() -> void:
	if from != "after":
		await _the_garden()
	await _years_later()


func _the_garden() -> void:
	main.power(false)
	main.hold_nothing()
	main.place_player(Vector3(-2.0, 0.05, 6.6), Vector3(-1.2, 0, 3.0), true)
	_put(danny, Vector3(-2.7, 0, 6.2), Vector3(-2.0, 0, 3.0))
	_put(ruth, Vector3(-1.35, 0, 6.15), Vector3(-2.0, 0, 3.0))
	_put(father, GRAVE + Vector3(0.75, 0, 0), GRAVE, "kneel")
	_put_out()
	main.fire.burn = 1.3
	main.fire.spread(Vector3(-1.9, 1.0, 1.9))
	_front(true)
	for f in [[Vector3(-2.0, 0.05, 2.7), 0.4, 1.7], [Vector3(0.0, 1.0, 3.2), 0.6, 1.3], [Vector3(-3.0, 2.6, 3.1), 0.7, 1.1], [Vector3(1.6, 2.65, 3.1), 0.9, 1.4]]:
		_set_alight(f[0], f[1], f[2], 0.6)
	_hush(0.0, 0.1)
	await _wait(0.8)
	await cinema.card("", "THE RAIN", 1.6)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	await _wait(1.8)
	await _shot("95_the_house")
	_look(Vector3(-2.0, 1.0, 13.4), 2.0)
	await voice.say("r_slow")
	main.scanner.feel(danny, danny.hand_r.global_position, 6.0, false, 0.45)
	_in_hand = [danny, ruth]
	main.release_player()
	main.player.careful = 0.62
	cinema.bars(false)
	may_use = true
	_goal("THE GATE", func(): return main.player.global_position.z > 12.0, 6.0)
	if bot:
		await _bot_go(Vector3(-2.0, 0, 7.4))
	await _until(func(): return main.player.global_position.z > 7.1, 1.0e9)
	# he is kneeling where the rain makes no sound
	_loud(voice._mouths["father"], 12.0)
	_look(_head(father), 1.0)
	main.player.careful = 0.4
	await _wait(1.2)
	_shot("96_they_are_all_in")
	await voice.say("f_allin")
	await _wait(1.2)
	await voice.say("n_neverleft")
	cinema.prompt("DON'T RUN. DON'T CLICK")
	get_tree().create_timer(6.0, false).timeout.connect(func(): cinema.prompt(""))
	_seen.clear()
	var warned := false
	if bot:
		await _bot_go(Vector3(-2.0, 0, 12.4))
	while main.player.global_position.z < 12.1:
		await get_tree().process_frame
		if not warned and (_seen.has("scan") or Vector2(main.player.velocity.x, main.player.velocity.z).length() > 1.7):
			warned = true
			father.glance(main.player.camera, 3.5)
			_sting("sting_soft", 0.0)
			voice.say("d_shh")
	# the gate has never been quiet
	main.player.seated = true
	cinema.bars(true, 1.0)
	_sfx("door_creak", Vector3(-2.0, 0.8, 13.4), [], 10.0)
	await _wait(0.8)
	father.become("", 1.4)
	await _wait(0.9)
	_face(father, Vector3(-2.0, 0, 12.5))
	_look(_head(father), 0.8)
	await _wait(1.2)
	await voice.say("f_dannyq")
	await _wait(0.6)
	_look(_head(danny), 0.8)
	_sfx("gasp", danny.head.global_position, [], 8.0) # he has breathed in, to answer
	may_use = false
	await _wait(0.5)
	await _into_his_hand()
	await _shot("96b_he_does_not_answer")
	await voice.say("n_noanswer")
	# behind you, by the swing, he begins it: her tune. Three notes of the four
	_look(_head(father), 1.4)
	_sfx("hum_last", father.head.global_position, [father], 14.0)
	await _wait(4.6)
	await _shot("96c_three_notes")
	await voice.say("n_unfinished")
	await _wait(0.8)
	_look(Vector3(-2.0, 1.1, 20.0), 1.2)
	main.player.led_speed = 1.0
	main.player.led = PackedVector3Array([Vector3(-2.0, 0, 14.6)])
	await _wait(1.6)
	# the tune he took from them. She takes it back, beginning with the note he never got to
	_sfx("hum_back", ruth.head.global_position, [ruth], 3.0)
	cinema.black(1.0, 4.0)
	await _wait(4.2)
	_hands_let_go()
	for p in [father, danny, ruth]:
		_away(p)
	for b in main.get_children():
		if b is Blood:
			b.queue_free()
	_put_out()
	main.fire.burn = 0.0
	main.player.careful = 1.0
	_hush(1.0, 5.0)
	await voice.say("n_road")
	await _wait(0.6)
	await voice.say("n_hum")
	await _wait(1.6)
	await voice.say("n_saw")
	await _wait(2.0)


const HIS_BLUE := [Color(0.35, 0.6, 1.0), Color(0.78, 0.9, 1.0), Color(0.16, 0.36, 1.0)]

## It is how the two of you talk where nobody may talk.
func _into_his_hand() -> void:
	var hand := func(): return danny.hand_r.global_position
	# you bring his hand round in front of you, and open it
	create_tween().tween_property(self, "_joined", Vector3(-0.1, 0.82, -0.3), 0.9).set_trans(Tween.TRANS_SINE)
	await _wait(0.5)
	main.scanner.feel(danny, hand.call(), 16.0, false, 0.5)
	_sfx("cloth", hand.call(), [], 5.0)
	main.you.hold_at[true] = [[danny.hand_r, Vector3(0, -0.075, 0)], {"grip": "point", "tip": main.you.arms.tips(true), "aim": Vector3(-0.3, -1.0, 0.2), "t": 0.7, "stay": true}]
	_look(hand.call(), 0.9)
	await voice.say("n_yours")
	var how := {"colours": HIS_BLUE, "goal": hand, "wide": Vector2(0.09, 0.05), "far": 1.6, "light": 0.7}
	await _letter("S", how.merged({"beats": 96.0}))
	_look(_head(father), 0.9) # one shoe, one knock. He is listening
	await _wait(0.4)
	father.step_scale = 1.5
	await _walk(father, [father.global_position + (Vector3(-2.0, 0, 11.0) - father.global_position).normalized() * 1.15], 0.5)
	await _wait(0.7)
	_look(hand.call(), 0.8)
	await _wait(0.8)
	await _letter("H", how.merged({"beats": 80.0, "goes": [0.55, func(_i: int): _sfx("sniff", father.figure.mouth, [], 8.0)]}))
	await _wait(0.5)
	_look(_head(father), 0.8)
	_sfx("sniff", father.figure.mouth, [], 10.0)
	await _wait(1.6)
	_look(_head(danny), 0.8)
	await _wait(0.9)
	await _letter("H", how.merged({"beats": 58.0, "goal": func(): return _head(danny) - Vector3(0, 0.04, 0), "wide": Vector2(0.14, 0.12)}))
	father.step_scale = 1.0
	main.you.hold_at.erase(true)
	create_tween().tween_property(self, "_joined", AT_YOUR_SIDE, 1.2).set_trans(Tween.TRANS_SINE)
	_walk(father, [GRAVE + Vector3(0.75, 0, 0)], 0.5) # nobody answers. So nobody is there
	await _wait(1.2)


## The room it was all told from.
func _years_later() -> void:
	main.scanner.clear()
	main.power(true)
	main.player.led = PackedVector3Array()
	main.place_player(Last.SEAT, Last.DISC, true, 1.12)
	if main.coin: # (you never threw it)
		_prop("Coin").global_position = Vector3(118.15, 1.117, 0.67)
	_hush(0.25, 0.5)
	await _wait(0.8)
	await cinema.card("", "YEARS LATER", 2.4, 30)
	cinema.bars(true, 0.1)
	cinema._black.color.a = 0.0
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE", 9.0, Callable(), 25.0)
	await _wait(1.0)
	_shot("97_years_later")
	await voice.say("n_listen")
	main.release_player()
	main.player.eye_height = 1.55 # (you have grown)
	cinema.bars(false)
	var arm: Node3D = main.house.find_child("ToneArm2", true, false)
	arm.rotation = Vector3.ZERO
	arm.add_to_group("interactive")
	arm.set_meta("tell", "needle")
	may_use = true
	if bot:
		_bot_needle(arm)
	await _wait_event("needle", "E     THE NEEDLE", 12.0, Callable(), 60.0)
	arm.remove_meta("tell")
	cinema.prompt("")
	var head := Vector3(0.0, 0.014, 0.214) # (as Ruth did, that evening)
	main.you.hold_at[true] = [[arm, head], {"grip": "pinch", "tip": main.you.arms.pinch(true), "aim": Vector3.DOWN, "t": 0.6}]
	await _wait(0.75)
	_sfx("flick", arm.to_global(head), [arm.get_child(1)], 4.0)
	var over := create_tween()
	over.tween_property(arm, "rotation", Vector3(-0.1, 0.0, 0.0), 0.25).set_trans(Tween.TRANS_SINE)
	over.tween_property(arm, "rotation", Vector3(-0.1, -0.62, 0.0), 0.9).set_trans(Tween.TRANS_SINE)
	over.tween_property(arm, "rotation", Vector3(0.0, -0.62, 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	await over.finished
	_sfx("needle_down", arm.global_position, [arm], 3.0)
	main.you.hold_at.clear()
	await _wait(1.4)
	main.song.hue = 0.08
	main.song.many = 1.0
	main.song.play_in("last")
	main.song.play()
	await _wait(3.0)
	_is_her(Vector3(119.0, 0, -0.55), Last.SEAT, "sit") # nobody sits in that chair
	await _wait(5.0)
	_look(Vector3(119.0, 1.0, -0.5), 2.5)
	await _wait(3.4)
	await _shot("98_nobody_sits_in_that_chair")
	await _wait(5.0)
	var door := Vector3(118.97, 1.1, 2.0)
	_put(danny, Vector3(118.74, 0, 2.72), Vector3(118.8, 0, 0))
	_put(ruth, Vector3(119.28, 0, 2.76), Vector3(119.2, 0, 0))
	danny.scale = Vector3.ONE * 1.27 # (so has he)
	for p in [danny, ruth]:
		p.watch = main.player.camera
		await _raps(p, 1, Vector3(118.92 if p == danny else 119.1, 1.24, 2.17), "", [], 0.0, true, func():
			main.law.happen("knock", door, {"db": 4.0, "tint": BLUE if p == danny else YELLOW, "parts": [main.house._doors["LastDoor"]]})
			main.sound_sight.pulse(door - Vector3(0, 0, 0.2), 1.4, 2.8, 1.4))
	_look(door, 1.2)
	await _wait(0.8)
	await voice.say("n_clear")
	_seen.clear()
	if bot:
		_bot_last_door()
	await _wait_event("door", "E     OPEN THE DOOR", 12.0, Callable(), 40.0)
	may_use = false
	cinema.prompt("")
	cinema.bars(true, 1.0)
	main.player.seated = true
	_look((_head(danny) + _head(ruth)) * 0.5 - Vector3(0, 0.12, 0), 1.0)
	await _wait(1.2)
	# it began with a click. You can say it now without a word: is somebody there?
	_seen.clear()
	await _wait_event("scan", "SPACE", 6.0, Callable(), 12.0)
	if not _seen.has("scan"):
		main.scanner.scan(main.player.camera.global_position)
	cinema.prompt("")
	await _wait(1.3)
	await _shot("99_all_clear")
	await _wait(2.4)
	cinema.black(1.0, 4.0)
	await _wait(4.5)
	await cinema.card("", "ECHO", 3.4, 76)
	main.song.tear_off()
	_away(main.mother)
	danny.scale = Vector3.ONE
	_away(danny)
	_away(ruth)
	await cinema.card("", "If home is not safe, tell someone you trust.\nIf they don't listen, tell someone else.", 5.0, 24)


func _bot_needle(arm: Node3D) -> void:
	await _bot_go(Vector3(119.9, 0, -0.85))
	await _look(arm.global_position, 0.4)
	await _wait(0.5)
	_press(KEY_E)


func _bot_last_door() -> void:
	await _bot_go(Vector3(119.0, 0, 1.0))
	await _look(Vector3(118.9, 1.1, 2.1), 0.4)
	await _wait(0.4)
	_press(KEY_E)
	await _wait(0.6)
	if not _seen.has("door"):
		print("ERROR: the bot could not open the last door")
		_seen["door"] = 1
