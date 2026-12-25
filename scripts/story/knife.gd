extends "res://scripts/story/night.gd"

# --- 5. The knife -------------------------------------------------------------

func _the_knife() -> void:
	main.place_player(Vector3(-2.0, 0.05, 2.25), Vector3(-2.0, 0, 3.1), true)
	main.sound_sight.hush = 1.0
	main.power(false)
	danny.foot_sound = "step_soft"
	if main.again: # (you know how it began)
		main.hold_nothing()
		_on_the_floor(0.0)
		_put(danny, Vector3(4.42, 0, 0.4), Vector3(0, 0, 1.0))
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.1)
		await _wait(1.0)
		cinema.black(0.0, 0.6)
		await _the_struggle()
		return
	cinema.bars(true, 0.6)
	_dread(-60.0, 1.0)
	main.hold_nothing()
	if cinema._black.color.a > 0.5:
		await cinema.card("FIVE", "THE KNIFE", 1.4)
		await cinema.black(0.0, 0.8)
	live_touch(main.front_door, 6.0)
	_sfx("unlock", Vector3(-1.6, 1.0, 3.0), [main.front_door])
	await _wait(1.4)
	_sfx("door_creak", Vector3(-2, 1.0, 3.0), [main.front_door])
	_hush(0.0, 1.6) # the night outside: rain, and all the light it brings
	await _wait(2.3)
	await _shot("40_the_door_opens")
	# his hand
	main.sound_sight.hush = 1.0
	_put(father, Vector3(-1.75, 0, 1.2), Vector3(-2.0, 0, 2.3), "reach")
	await _wait(0.7)
	_sting("sting_hit", -2.0)
	father.watch = main.player.camera
	_look(_head(father), 0.16)
	main.scanner.feel(father, main.player.camera.global_position, 1.5)
	main._shock = 1.0
	await _wait(0.34)
	await _shot("41_his_hand")
	await _wait(0.9)
	await voice.say("f_there")
	# Ruth and Danny were on the stairs, waiting for that door. She heard him. She does not stop to think
	_put(ruth, Vector3(6.6, 0, 0), Vector3(0, 0, 0.8))
	ruth.step_scale = 2.2
	_look(Vector3(3.9, 1.1, 0.1), 0.7)
	await _walk(ruth, [Vector3(4.0, 0, 0.1), Vector3(-0.35, 0, 0.75)], 3.1)
	# she runs right into him. He has to let go of you
	ruth.step_scale = 1.0
	_sfx("body_fall", Vector3(-0.9, 0.9, 0.8), [], -2.0)
	main._shock = 1.0
	_put(father, Vector3(-1.3, 0, 0.95), Vector3(-0.3, 0, 0.7), "fight")
	_put(ruth, Vector3(-0.62, 0, 0.72), father.global_position, "fight")
	_look(_head(father), 0.25)
	voice.say("r_leave")
	# and Danny stands in the doorway, with his hands over his ears. He cannot move
	_put(danny, Vector3(6.4, 0, 0.3), Vector3(0, 0, 1.0))
	_walk(danny, [Vector3(4.42, 0, 0.4)], 1.5)
	await _the_struggle()


## Where they fight when he has thrown her down: her head is here, her feet are that way, and he
## kneels on the floor beside her head, between her and the room.
const FIGHT_HEAD := Vector3(-1.25, 0, 0.95)


const FIGHT_ALONG := Vector3(0.77, 0, 0.638)


func _on_the_floor(seconds: float) -> void:
	var side := Vector3.UP.cross(FIGHT_ALONG)
	var at := [[ruth, FIGHT_HEAD + FIGHT_ALONG * 0.64, FIGHT_ALONG, "down"], [father, FIGHT_HEAD + side * 0.62, -side, "pin"]]
	ruth.foe = father
	father.foe = ruth
	for a in at:
		var p: Node3D = a[0]
		var turn := atan2(-a[2].x, -a[2].z)
		if seconds <= 0.0:
			_put(p, a[1], a[1] + a[2], a[3])
			p.foe = ruth if p == father else father
			continue
		var slow: float = seconds * (1.5 if p == father else 1.0)
		p.become(a[3], slow)
		var tw := create_tween().set_parallel()
		tw.tween_property(p, "global_position", a[1], slow).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(turn - p.rotation.y, -PI, PI), slow * 0.8)
	_fight.global_position = FIGHT_HEAD + Vector3(0, 0.5, 0) + side * 0.1


func _the_struggle() -> void:
	_fight.play()
	if father.act == "fight": # they are on their feet, for as long as she can hold him. Then he throws her down
		await _wait(1.5)
		await _shot("42_struggle")
		await _wait(0.9)
		_on_the_floor(0.42)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.6)
		await _wait(0.38)
		_sfx("body_fall", ruth.global_position + Vector3(0, 0.05, 0))
		main._shock = 1.0
		await _wait(0.26)
		_sfx("body_fall", father.global_position + Vector3(0, 0.05, 0), [], -5.0) # and his knees
	await _wait(0.5)
	await _shot("42b_on_the_floor")
	await _until(func(): return father._fist(father._fight_t) > 0.95, 4.0)
	await _shot("42c_his_fist")
	await _until(func(): return father._fist(father._fight_t) < 0.02, 2.0)
	await _shot("42d_it_lands")
	await _wait(0.8)
	_face(danny, Vector3(0, 0, 1.0))
	danny.life.not_listening()
	danny.life.hold = true
	_hush(0.45, 2.0)
	tension.volume_db = -30.0
	_tension = 1.0
	main.release_player()
	cinema.bars(false)
	may_use = true
	voice.say("r_knife")
	_fight_left = 80.0
	cinema.prompt("THE KNIFE     KITCHEN COUNTER     SHIFT TO RUN")
	if bot:
		_bot_knife()
	await _until(func(): return _seen.has("knife"), 1.0e9)
	await _shot("43_knife_in_hand")
	cinema.prompt("GO BACK")
	await _until(func(): return main.player.global_position.distance_to(father.global_position) < 2.0, 1.0e9)
	cinema.prompt("E")
	await _until(func(): return _seen.has("stab"), 1.0e9)
	# --- it happens
	_fight_left = -1.0
	_tension = 0.0
	tension.volume_db = -80.0
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	main.sound_sight.hush = 1.0
	_fight.stop()
	voice.quiet()
	var wound: Vector3 = father.chest.global_position
	_look(wound + Vector3(0, 0.1, 0), 0.12)
	main.scanner.feel(father, wound, 1.5)
	_sting("stab", 4.0)
	main._shock = 1.0
	var b := Blood.new()
	main.add_child(b)
	var out: Vector3 = (main.player.global_position - father.global_position)
	out.y = 0.25
	b.spray(wound + out.normalized() * 0.2, out.normalized(), 0.0)
	main.live.held_tint = Color(1.0, 0.1, 0.07) # it is on your hands
	father.become("hit", 0.16)
	ruth.become("lying", 0.5)
	await _wait(0.34)
	await _shot("44_blood")
	await _wait(0.9)
	father.fall()
	await _wait(1.12)
	_sfx("body_fall", father.chest.global_position)
	main._shock = 1.0
	main.fear.forced = 0.75
	await _wait(1.2)
	var pool := Blood.new()
	main.add_child(pool)
	var lies: Vector3 = father.chest.global_position
	pool.pool(Vector3(lies.x, 0.012, lies.z) + out.normalized() * 0.2, 0.85, 9.0)
	await _look(Vector3(lies.x, 0.1, lies.z) + out.normalized() * 0.2, 1.4)
	await _wait(1.6)
	await _shot("45_silence")
	create_tween().tween_property(main.fear, "forced", 0.12, 7.0)
	await _wait(1.2)
	ruth.foe = null
	ruth.become("kneel", 1.3) # she gets up: first this far
	_sfx("cloth", ruth.global_position + Vector3(0, 0.3, 0), [], 4.0)
	await _wait(2.4)
	ruth.become("", 1.1)
	await _wait(1.0)
	await _walk(ruth, [main.player.global_position + (ruth.global_position - main.player.global_position).normalized() * 0.85], 0.7)
	_face(ruth, main.player.global_position)
	ruth.watch = main.player.camera
	ruth.act = "hand"
	_look(_head(ruth), 1.4)
	await voice.say("r_over")
	danny.life.hold = false # he can hear that it is quiet
	danny.act = ""
	var to_her: Vector3 = (ruth.global_position - main.player.global_position).normalized()
	_walk(danny, [Vector3(3.4, 0, 0.5), ruth.global_position + to_her.cross(Vector3.UP) * 0.55 - to_her * 0.1], 0.75)
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE HER HAND")
	main.hold_nothing()
	main.scanner.feel(ruth, ruth.hand_r.global_position, 6.0) # her hand, and then all of her
	_look(_head(ruth) - Vector3(0, 0.25, 0), 1.6)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), [], 4.0)
	_hush(0.0, 6.0)
	await _wait(1.0)
	await _shot("46_her_hand")
	await _until(func(): return danny.nav_path.is_empty(), 6.0)
	_face(danny, ruth.global_position)
	main.scanner.feel(danny, danny.hand_r.global_position, 5.0) # and he holds on to both of you
	_look((_head(ruth) + _head(danny)) * 0.5 - Vector3(0, 0.15, 0), 1.0)
	await _wait(1.3)
	await _shot("46b_the_three_of_you")
	await _wait(1.8)
	cinema.bars(true, 2.0)
	main.fear.forced = 0.0
	await cinema.black(1.0, 2.6)


func _bot_knife() -> void:
	await _wait(2.0)
	await _bot_go(Vector3(12.9, 0, 0.05))
	await _look(Vector3(13.4, 0.92, 0.05), 0.4)
	main._toggle_grab()
	await _wait(1.5)
	await _bot_go(Vector3(-1.9, 0, 1.9))
	await _look(_head(father), 0.4)
	await _wait(0.6)
	main._toggle_grab()
