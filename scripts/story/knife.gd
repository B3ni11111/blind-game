extends "res://scripts/story/night.gd"

func _the_knife() -> void:
	main.place_player(Vector3(-2.0, 0.05, 2.25), Vector3(-2.0, 0, 3.1), true)
	main.sound_sight.hush = 1.0
	main.power(false)
	main.fire.burn = 0.14 # what is left of the evening's
	_away(danny)
	if main.again or from in ["fight", "chair"]: # (you know how it began)
		main.hold_nothing()
		_on_the_floor(0.0)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.1)
		await _wait(1.0)
		cinema.black(0.0, 0.6)
		await _the_struggle()
		return
	cinema.bars(true, 0.6)
	_dread(-60.0, 1.0)
	main.hold_nothing()
	if cinema._black.color.a > 0.5: # (straight from the menu)
		await cinema.card("THREE O'CLOCK", "THE KNIFE", 1.4)
		await cinema.black(0.0, 0.8)
		_sfx("unlock", Vector3(-1.6, 1.0, 3.0), [main.front_door])
		await _wait(1.4)
	live_touch(main.front_door, 3.0)
	_front(true)
	_hush(0.0, 1.6) # the night outside: rain, and all the light it brings
	await _wait(2.8)
	await _shot("80_the_door_opens")
	# a hand on your shoulder. He is not even angry
	main.sound_sight.hush = 0.75
	_put(father, Vector3(-1.75, 0, 1.2), Vector3(-2.0, 0, 2.3), "reach")
	await _wait(0.7)
	_sting("sting_hit", -2.0)
	father.watch = main.player.camera
	_look(_head(father), 0.16)
	main.scanner.feel(father, main.player.camera.global_position, 3.5)
	main._shock = 1.0
	await _wait(0.34)
	await _shot("81_his_hand")
	await _wait(1.2)
	_loud(voice._mouths["father"], 10.0)
	await voice.say("f_leave2")
	_seen.clear()
	may_use = true
	await _wait_event("use", "E     SAY GOOD NIGHT", 6.0, func(): voice.say("f_waiting"), 21.0)
	may_use = false
	cinema.prompt("")
	if _seen.has("use"):
		await voice.say("m_night2")
	await _wait(0.5)
	# and he reaches past you, and shuts the door
	father.watch = null
	await _walk(father, [Vector3(-2.45, 0, 1.75), Vector3(-2.5, 0, 2.1)], 0.7)
	_face(father, Vector3(-1.9, 0, 3.0))
	_look(Vector3(-2.0, 1.1, 3.0), 0.6)
	_front(false)
	_hush(0.92, 1.0)
	await _wait(1.5)
	main.scanner.feel(father, father.hand_r.global_position, 6.0)
	_look(_head(father), 0.7)
	await voice.say("f_good")
	await _wait(1.2)
	# the same word, for the second time tonight
	_put(ruth, Vector3(4.5, 0, 0.1), Vector3(0, 0, 0.8))
	_loud(voice._mouths["ruth"], 12.0)
	await voice.say("r_no")
	_look(Vector3(3.9, 1.2, 0.1), 0.6)
	_face(father, Vector3(4.0, 0, 0.1))
	main.scanner.feel(ruth, ruth.head.global_position, 5.0)
	await _wait(1.4)
	await _shot("81b_no")
	await voice.say("f_bed")
	await _wait(1.1)
	ruth.step_scale = 2.2
	await _walk(ruth, [Vector3(4.0, 0, 0.1), Vector3(-0.55, 0, 1.1)], 3.1)
	# she runs right into him
	ruth.step_scale = 1.0
	_loud(voice._mouths["ruth"], 5.0)
	_loud(voice._mouths["father"], 5.0)
	_sfx("body_fall", Vector3(-0.9, 0.9, 0.8), [], -2.0)
	main._shock = 1.0
	_put(father, Vector3(-1.3, 0, 0.95), Vector3(-0.3, 0, 0.7), "fight")
	_put(ruth, Vector3(-0.62, 0, 0.72), father.global_position, "fight")
	_look(_head(father), 0.25)
	voice.say("r_leave")
	await _the_struggle()


## The front door, with its own noise.
func _front(open: bool) -> void:
	if main.front_door.get_meta("open") != open:
		main.house.toggle_door(main.front_door)
		_sfx("door_creak" if open else "door_close", Vector3(-2.0, 1.0, 3.0), [main.front_door], 3.0)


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
		await _shot("82_struggle")
		await _wait(0.9)
		_on_the_floor(0.42)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.6)
		await _wait(0.38)
		_sfx("body_fall", ruth.global_position + Vector3(0, 0.05, 0))
		main._shock = 1.0
		await _wait(0.26)
		_sfx("body_fall", father.global_position + Vector3(0, 0.05, 0), [], -5.0) # and his knees
	await _wait(0.5)
	await _until(func(): return father._fist(father._fight_t) > 0.95, 4.0)
	await _shot("82b_his_fist")
	await _until(func(): return father._fist(father._fight_t) < 0.02, 2.0)
	await _wait(0.8)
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
	await _shot("83_knife_in_hand")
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
	await _shot("84_blood")
	main.fear.forced = 0.75
	await _wait(2.2)
	cinema.bars(true, 1.0)
	main.scanner.feel(father, father.head.global_position, 14.0)
	_look(_head(father), 0.9)
	_loud(voice._mouths["father"], 13.0)
	await _wait(0.9)
	await voice.say("f_shake")
	await _wait(0.7)
	await voice.say("n_proud")
	create_tween().tween_property(main.fear, "forced", 0.2, 9.0)
	await _to_his_chair()
	await _whisky()
	# she gets up, and has your hand before you have hers
	ruth.foe = null
	ruth.become("kneel", 1.0)
	_sfx("cloth", ruth.global_position + Vector3(0, 0.3, 0), [], 4.0)
	await _wait(1.4)
	ruth.become("", 1.0)
	await _wait(0.9)
	await _walk(ruth, [main.player.global_position + (ruth.global_position - main.player.global_position).normalized() * 0.85], 0.8)
	_face(ruth, main.player.global_position)
	ruth.watch = main.player.camera
	ruth.act = "hand"
	_look(_head(ruth), 1.0)
	await voice.say("r_over")
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE HER HAND", 9.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	main.hold_nothing()
	main.scanner.feel(ruth, ruth.hand_r.global_position, 7.0)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), [], 4.0)
	await _wait(1.3)
	await _shot("87_her_hand")
	await voice.say("r_smell")
	_look(main.house.HEARTH + Vector3(0.9, 0.7, 0.8), 0.9)
	await _wait(1.9)
	await _shot("88_the_rug")
	_look(_head(ruth), 0.5)
	await voice.say("r_upstairs")
	ruth.act = ""
	ruth.watch = null
	ruth.step_scale = 1.8
	_walk(ruth, [Vector3(1.0, 0, 1.4), Vector3(3.9, 0, 0.1), Vector3(9.0, 0, 0)], 3.0)
	await _wait(1.8)
	main.fear.forced = 0.0
	await cinema.black(1.0, 1.4)
	ruth.step_scale = 1.0


const HIS_WAY := [Vector3(-1.0, 0, 0.35), Vector3(-0.35, 0, -0.5), Vector3(-0.75, 0, -1.15)]

## One shoe, one knock, as every evening, and slower. He goes to his chair and sits down.
func _to_his_chair() -> void:
	father.foe = null
	father.become("", 1.5)
	_sfx("creak", father.global_position, [], 8.0)
	await _wait(1.7)
	main.prints = 90.0
	father.step_scale = 1.4
	for p in HIS_WAY:
		_look(p + Vector3(0, 1.3, 0), 1.2)
		await _walk(father, [p], 0.5)
		_drip(p)
		await _wait(0.5)
	await _shot("85_he_goes_to_his_chair")
	_face(father, main.house.HEARTH)
	father.become("sit", 0.9)
	create_tween().tween_property(father, "global_position", HIS_CHAIR, 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(0.8)
	_sfx("chair_creak", HIS_CHAIR + Vector3(0, 0.4, 0), [], 9.0)
	_drip(HIS_CHAIR + Vector3(-0.45, 0, 0.2))
	father.step_scale = 1.0
	await _wait(1.2)


func _drip(at: Vector3) -> void:
	var b := Blood.new()
	main.add_child(b)
	b.pool(Vector3(at.x, 0.012, at.z), 0.17, 2.5, 420)


## He always has a bottle beside that chair.
func _whisky() -> void:
	await voice.say("f_coldin")
	await _wait(0.8)
	var at := HIS_CHAIR + Vector3(-0.55, 0.1, -0.1)
	_sfx("land_glass", at, [], 4.0)
	await _wait(0.35)
	_sfx("pour", at, [], 6.0)
	Puff.let_out(main, [[at, 0.0], [at + Vector3(-0.4, 0.05, -0.2), 1.0], [main.house.HEARTH + Vector3(0.3, 0.05, 0.5), 2.0], [main.house.HEARTH, 2.6]], Color(1.0, 0.62, 0.15), 0.6, 0.16, 0.3)
	_look(at, 0.5)
	await _wait(1.9)
	main.fire.throw_in(1.8)
	main._shock = 0.6
	create_tween().tween_property(main.fire, "burn", 1.25, 7.0)
	_look(main.house.HEARTH + Vector3(0.3, 0.6, 0.3), 0.4)
	await _wait(0.5)
	await _shot("86_whoosh")
	await voice.say("n_bottle")


func _bot_knife() -> void:
	await _wait(1.0)
	if from != "chair":
		await _bot_go(Vector3(12.9, 0, 0.05))
		await _look(Vector3(13.4, 0.92, 0.05), 0.4)
		main._toggle_grab()
		await _wait(1.5)
	else:
		main.take(main.house.find_child("Knife", true, false))
		_seen["knife"] = 1
		await _wait(0.6)
	await _bot_go(Vector3(-1.9, 0, 1.9))
	await _look(_head(father), 0.4)
	await _wait(0.6)
	main._toggle_grab()
