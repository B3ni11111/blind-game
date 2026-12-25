extends "res://scripts/story/guest.gd"

# --- 3. Supper ----------------------------------------------------------------
# Who wants what (rules.md, "People act for a reason"):
#   the father  is the good host, and the table is his. He does not get up: people come to him.
#   Danny       wants supper to be over without trouble. He eats, and looks at nothing but his plate.
#   Ruth        watches him all evening. She may not say no to him, so she needs an accident, and
#               she waits with it until you really are on your way to him.
#   you         are a polite guest. When a grown man calls you, you go.

func _supper() -> void:
	main.place_player(Vector3(1.05, 0.02, -0.62), Vector3(1.05, 0, -2.2), true, 1.06)
	_put(father, Vector3(1.05, 0, -2.2), Vector3(1.05, 0, 0), "sit")
	_put(danny, Vector3(1.95, 0, -0.62), Vector3(1.95, 0, -2.2), "sit")
	_put(ruth, Vector3(1.95, 0, -2.2), Vector3(1.95, 0, 0), "sit")
	main.scanner.clear()
	_hush(0.3, 2.0)
	await cinema.card("THREE", "SUPPER", 1.6)
	cinema.bars(true, 0.1)
	main.player.camera.rotation.x = -0.42
	await cinema.black(0.0, 2.0)
	await _wait(5.0) # forks, a knife, his mouth: the table draws itself, a touch at a time
	await _shot("20_supper_plates")
	_look(_head(father), 1.6)
	await voice.say("f_eat")
	await _wait(3.2)
	await _shot("20b_he_eats")
	_look((_head(father) + _head(danny)) * 0.5, 1.4)
	if bot:
		main._do_scan()
	await _wait(1.6)
	await _shot("21_supper_people")
	await _wait(1.0)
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
	await _wait(4.9)
	_sfx("burp", father.figure.mouth)
	for i in 5:
		father.figure.breathe_out(1.0)
		await _wait(0.09)
	await _wait(0.7)
	await voice.say("f_hear") # (this one is for his children)
	danny.life.hold = false # so they eat
	ruth.life.hold = false
	await _shot("21b_he_hears_everything")
	await _wait(3.4)
	_hold(true) # and then he says your name
	father.life.act_out([{"t": 0.4, "r": father.life._side(0.13, -0.02, 0.02), "hit": ["fork", 3.0]},
		{"t": 0.9, "r": father.life._side(0.2, 0.06, 0.06), "l": father.life._side(-0.16, 0.1, 0.06), "lean": 0.25}])
	_hush(1.0, 0.5)
	_dread(-15.0, 3.0)
	_breathe(Vector2(9.0, 13.0), 1.0)
	await voice.say("f_come")
	await _wait(1.6)
	await voice.say("n_table")
	await _called()
	# --- you go to him
	cinema.prompt("")
	var mine := _chair_at(main.player.global_position)
	_sfx("chair_scrape", main.player.global_position + Vector3(0, 0.3, 0), mine)
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.7)
	father.watch = main.player.camera
	create_tween().tween_property(father, "rotation:y", father.rotation.y - 0.7, 1.6).set_trans(Tween.TRANS_SINE) # he turns on his chair, to you
	await _wait(1.0)
	_look(_head(father), 1.0)
	main.player.led_speed = 0.55
	main.player.led = PackedVector3Array([Vector3(0.52, 0, -0.42), Vector3(0.16, 0, -0.85), Vector3(0.14, 0, -1.45)])
	await _wait(0.5)
	_sting("riser", -9.0)
	_look(_head(father), 1.2)
	await _wait(1.3)
	_look(_head(father), 1.0)
	_shot("21d_on_your_way_to_him")
	await _wait(1.0)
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
	ruth.act = ""
	ruth.global_position = Vector3(2.0, 0, -2.42)
	_look(_head(ruth), 0.7)
	await _wait(1.9)
	# he knows. He heard it slide
	father.watch = ruth.head
	_look(_head(father), 0.9)
	_one_breath()
	await _wait(1.1)
	await voice.say("f_plate")
	await _shot("23_he_knows")
	_sfx("chair_scrape", father.global_position + Vector3(0, 0.3, 0), _chair_at(father.global_position), 3.0)
	father.act = ""
	father.global_position = Vector3(1.05, 0, -2.36)
	_face(father, Vector3(1.6, 0, -1.4))
	father.life.act_out([{"t": 0.7, "r": Vector3(0.86, 0.82, -1.76), "l": Vector3(1.3, 0.82, -1.7), "lean": 0.85, "hit": ["creak", 3.0, "floor"]}])
	father.watch = ruth.head
	_hush(0.55, 2.5)
	# Danny has a plate of his own to look at. He eats: nothing has happened
	danny.life.hold = false
	# and Ruth keeps the table between her and him, all the way round to you
	_walk(ruth, [Vector3(2.62, 0, -2.2), Vector3(2.74, 0, -1.3), Vector3(2.45, 0, -0.24), Vector3(0.75, 0, -0.12), Vector3(0.2, 0, -0.62), Vector3(0.12, 0, -0.86)], 1.75)
	await _wait(1.5)
	_look(_head(father), 0.8)
	await _until(func(): return ruth.nav_path.is_empty(), 5.0)
	_face(ruth, main.player.global_position)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 5.0) # her hand, round yours
	_sfx("cloth", main.player.global_position + Vector3(0, 0.8, 0), [], 3.0)
	_look(_head(ruth), 0.5)
	await _wait(0.3)
	await _shot("24_her_hand")
	await voice.say("r_broom")
	ruth.hand_to = main.player
	_walk(ruth, [Vector3(0.1, 0, -0.3), Vector3(0.7, 0, 0.12), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(5.2, 0, 0.0)], 1.25)
	await _wait(0.55)
	main.player.led_speed = 1.35
	main.player.led = PackedVector3Array([Vector3(0.1, 0, -0.5), Vector3(0.6, 0, 0.08), Vector3(2.7, 0, 0.12), Vector3(3.8, 0, 0.0), Vector3(4.6, 0, 0.0)])
	_look(Vector3(3.6, 1.0, 0.1), 0.9)
	await _wait(1.7)
	await _look(_head(father), 0.8) # you look back
	await _shot("25_looking_back")
	await _wait(0.9)
	cinema._black.color.a = 1.0
	main.player.led = PackedVector3Array()
	ruth.hand_to = null
	_breathe()
	await _the_bathroom()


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
			ruth.life.shake_head()
			await _wait(1.3)
			t += 1.3
			if clicks == 1:
				await _shot("21c_ruth_says_no")
				voice.say("f_mara")
		elif before < 7.0 and t >= 7.0:
			voice.say("f_mara")
		if bot and clicks == 0 and t > 1.5:
			main._do_scan()
		elif bot and t > 5.0:
			_seen["use"] = 1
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
	await _wait(2.0)
	_hush(0.0, 3.0)
	await _look(_head(ruth), 0.8)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 9.0) # she holds on to you
	await _wait(0.6)
	voice.say("r_warn")
	await _wait(3.6)
	await _shot("27_never_alone_with_him")
	await _wait(4.6)
	await cinema.black(1.0, 1.2)
