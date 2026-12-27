extends "res://scripts/story/night.gd"

# --- 9. The knife --------------------------------------------------------------
# Who wants what:
#   the father  has counted, and one is missing. He is not even angry. He is never angry with a guest.
#   Ruth        said no to him once tonight, and it changed nothing. This time she does not only say it.
#   you         are between a door that is open, and the only ones who ever knocked for you.

const AT_THE_LOCK := Vector3(-1.32, 0.05, 2.12) # (out of the way of the door, which opens into the room)
const BEHIND_YOU := Vector3(-2.14, 0.0, 1.56)

func _the_knife() -> void:
	main.sound_sight.hush = 1.0
	main.power(false)
	main.fire.burn = 0.14 # what is left of the evening's
	var bottle := _prop("Bottle")
	if not bottle.has_meta("home"):
		bottle.set_meta("home", bottle.transform)
	bottle.global_position = HIS_BOTTLE # he always has one beside that chair
	bottle.rotation = Vector3.ZERO
	_away(danny)
	if main.again or from in ["fight", "chair"]: # (you know how it began)
		main.place_player(AT_THE_LOCK, Vector3(-2.0, 0, 3.1), true)
		main.hold_nothing()
		_on_the_floor(0.0)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.1)
		await _wait(1.0)
		cinema.black(0.0, 0.6)
		await _the_struggle()
		return
	cinema.bars(true, 0.6)
	_dread(-60.0, 1.0)
	if main.held == main.keys and main.you.has_thing(main.keys): # it stays in the lock
		_you_let_go()
		main.keys.reparent(main.front_door, true)
	else:
		main.hold_nothing()
	_you_go(AT_THE_LOCK, Vector3(-2.0, 0, 3.1))
	if cinema._black.color.a > 0.5: # (straight from the menu)
		await cinema.card("THREE O'CLOCK", "THE KNIFE", 1.4)
		await cinema.black(0.0, 0.8)
		_sfx("unlock", Vector3(-1.6, 1.0, 3.0), [main.front_door])
		await _wait(1.4)
	live_touch(main.front_door, 3.0)
	_front(true)
	_hush(0.0, 1.6) # the night outside: rain, and all the light it brings
	# and behind you he comes through the house, one shoe, one knock. He does not hurry
	_put(father, Vector3(9.6, 0, 0.0), Vector3(0, 0, 0))
	father.step_scale = 1.7
	_goes(father, BEHIND_YOU, 1.55)
	await _wait(2)
	await _shot("80_the_door_opens")
	await _until(func(): return father.nav_path.is_empty(), 12.0)
	_face(father, Vector3(-2.0, 0, 3.2))
	father.step_scale = 1.0
	await _wait(0.9)
	_one_breath()
	await _wait(1.2)
	# a hand comes down on the door, higher than you can reach. He is not even angry
	main.sound_sight.hush = 0.75
	var door: Node3D = main.front_door
	var hinge: Node3D = door.get_parent()
	father.hold_at = {true: [[door, Vector3(0.43, 0.42, 0.0)], {"grip": 0.03, "tip": father.arms.fist(true, 0.026), "aim": Vector3(-0.5, 0.2, 1), "hard": 2.0, "t": 0.24}]}
	await _wait(0.26)
	_sfx("bump", door.global_position + Vector3(0, 0.42, -0.4), [door], 9.0)
	_sting("sting_hit", -2.0)
	create_tween().tween_property(hinge, "rotation_degrees:y", 86.0, 0.1)
	father.watch = main.player.camera
	_look(_head(father), 0.2)
	main._shock = 1.0
	_one_breath()
	await _wait(0.34)
	await _shot("81_his_hand")
	await _wait(0.95)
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
	# and he shuts it, past you, and the night with it
	father.watch = null
	_look(Vector3(-2.0, 1.1, 3.0), 0.6)
	_front(false)
	get_tree().create_timer(main.house.DOOR_TIME * 0.5, false).timeout.connect(func(): father.hold_at = {})
	_hush(0.92, 1.0)
	await _wait(1.15)
	father.watch = main.player.camera
	_look(_head(father), 0.7)
	_one_breath()
	await _wait(0.5)
	# somebody comes down the stairs, two at a time, in her socks
	_put(ruth, Vector3(9.8, 0, 0.0), Vector3(0, 0, 0.1))
	ruth.step_scale = 1.9
	_walk(ruth, [Vector3(4.35, 0, 0.1)], 2.4)
	await voice.say("f_good")
	await _wait(0.85)
	# the same word, for the second time tonight
	_loud(voice._mouths["ruth"], 12.0)
	await voice.say("r_no")
	_look(Vector3(3.9, 1.2, 0.1), 0.6)
	father.watch = ruth.head
	_face(father, Vector3(4.0, 0, 0.1))
	await _wait(1.1)
	await _shot("81b_no")
	_walk(father, [Vector3(-1.72, 0, 1.12), Vector3(-1.3, 0, 0.95)], 0.6)
	await voice.say("f_bed")
	await _until(func(): return father.nav_path.is_empty(), 3.0)
	_face(father, Vector3(4.0, 0, 0.1))
	await _wait(1.0)
	# she runs right into him
	ruth.watch = father.head
	ruth.step_scale = 2.2
	_walk(ruth, [Vector3(4.0, 0, 0.1), Vector3(-0.2, 0, 0.72), Vector3(-1.1, 0, 0.9)], 3.1)
	await _until(func(): return ruth.global_position.distance_to(father.global_position) < 0.95, 5.0)
	ruth.step_scale = 1.0
	_loud(voice._mouths["ruth"], 5.0)
	_loud(voice._mouths["father"], 5.0)
	_sfx("body_fall", Vector3(-0.9, 0.9, 0.8), [], -2.0)
	main._shock = 1.0
	_they_grapple()
	_look(_head(father), 0.25)
	voice.say("r_leave")
	await _the_struggle()


## Chest to chest, and round each other: he gives a step, and then she does.
func _they_grapple() -> void:
	father.foe = ruth
	ruth.foe = father
	for p in [father, ruth]:
		p.nav_path = PackedVector3Array()
		p.hold_at = {}
		p.become("fight", 0.24)
	var c0: Vector3 = (father.global_position + ruth.global_position) * 0.5
	var off: Vector3 = father.global_position - c0
	var end := _where_he_kneels()
	var c1 := end - (end - FIGHT_HEAD).normalized() * 0.36
	var a0 := atan2(off.z, off.x)
	var a1 := a0 + fposmod(atan2(end.z - c1.z, end.x - c1.x) - a0, TAU)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var a := lerpf(a0, a1, clampf(k + 0.05 * sin(k * 19.0) * (1.0 - k), 0.0, 1.0))
		var c := c0.lerp(c1, k)
		var r := lerpf(off.length(), 0.36, minf(k * 6.0, 1.0))
		var out := Vector3(cos(a), 0, sin(a))
		father.global_position = c + out * r
		ruth.global_position = c - out * r
		father.rotation.y = atan2(out.x, out.z)
		ruth.rotation.y = atan2(-out.x, -out.z), 0.0, 1.0, 2.5).set_trans(Tween.TRANS_SINE)


func _where_he_kneels() -> Vector3:
	return FIGHT_HEAD + Vector3.UP.cross(FIGHT_ALONG) * 0.62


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
	var at := [[ruth, FIGHT_HEAD + FIGHT_ALONG * 0.64, FIGHT_ALONG, "down"], [father, _where_he_kneels(), -side, "pin"]]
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
		await _wait(1.15)
		await _shot("82_struggle")
		await _wait(0.85)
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
	await _this_time()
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
	main.scanner.feel(father, wound, 1.5, true, 0.5)
	_sting("stab", 4.0)
	main._shock = 1.0
	var b := Blood.new()
	main.add_child(b)
	var out: Vector3 = (main.player.global_position - father.global_position)
	out.y = 0.25
	b.spray(wound + out.normalized() * 0.2, out.normalized(), 0.0)
	main.you.stain = Color(1.0, 0.1, 0.07) # it is on your hands
	create_tween().tween_property(main.you.figure, "blood", 0.85, 0.3)
	main.you.stabs(wound)
	father.become("hit", 0.16)
	ruth.become("lying", 0.5)
	await _wait(0.34)
	await _shot("84_blood")
	main.fear.forced = 0.75
	await _wait(1.6)
	cinema.bars(true, 1.0)
	_loud(voice._mouths["father"], 13.0)
	_one_breath()
	_look(_head(father), 0.9)
	await _wait(1)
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
	ruth.become("hand", 0.7)
	_look(_head(ruth), 1.0)
	await voice.say("r_over")
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     TAKE HER HAND", 9.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	var knife: Node3D = main.held # you need that hand
	if knife:
		await _you_drop()
		await _wait(0.8)
	_you_hold(ruth, true, true, 0.5)
	await _wait(0.45)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 7.0, false, 0.45)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), [], 4.0)
	await _wait(0.85)
	await _shot("87_her_hand")
	await voice.say("r_smell")
	_look(main.house.HEARTH + Vector3(0.9, 0.7, 0.8), 0.9)
	await _wait(1.4)
	await _shot("88_the_rug")
	_look(_head(ruth), 0.5)
	await voice.say("r_upstairs")
	ruth.become("", 0.5)
	main.you.hold_at.clear()
	ruth.watch = null
	ruth.step_scale = 1.8
	_walk(ruth, [Vector3(1.0, 0, 1.4), Vector3(3.9, 0, 0.1), Vector3(9.0, 0, 0)], 3.0)
	await _wait(1.35)
	main.fear.forced = 0.0
	await cinema.black(1.0, 1.4)
	ruth.step_scale = 1.0


const BLOOD := [Color(1.0, 0.97, 0.95), Color(1.0, 0.25, 0.14), Color(1.0, 0.08, 0.05)]

## That word has been said twice tonight: by you, and by her. He did not hear it. This time nobody says it.
func _this_time() -> void:
	var way := func(): return (main.player.global_position - father.global_position) * Vector3(1, 0, 1)
	while true:
		await _until(func(): return way.call().length() < 1.95, 1.0e9)
		cinema.prompt("")
		main.player.seated = true # (your feet have stopped)
		_look(father.chest.global_position + Vector3(0, 0.12, 0), 0.35)
		await _wait(0.35)
		await _until(func(): return father._fist(father._fight_t) > 0.9, 2.4)
		var how := {"colours": BLOOD, "goal": func(): return father.chest.global_position, "wide": Vector2(0.3, 0.3), "patience": 9.0, "far": 3.4}
		var done := await _letter("N", how.merged({"beats": 112.0}))
		if done: # one step more
			main.player.led_speed = 1.5
			main.player.led = PackedVector3Array([father.global_position + way.call().normalized() * maxf(1.18, way.call().length() - 0.6)])
			_look(father.chest.global_position + Vector3(0, 0.12, 0), 0.4)
			await _wait(0.5)
			done = await _letter("O", how.merged({"beats": 138.0, "big": 0.62}))
		main.player.led = PackedVector3Array()
		if done:
			return
		main.player.seated = false # he has gone on. So has she
		await _wait(1.4)


const HIS_WAY := [Vector3(-1.0, 0, 0.35), Vector3(-0.35, 0, -0.5), Vector3(-0.75, 0, -1.15)]

## One shoe, one knock, as every evening, and slower. He goes to his chair and sits down.
func _to_his_chair() -> void:
	father.foe = null
	father.become("", 1.5)
	_sfx("creak", father.global_position, [], 8.0)
	await _wait(1.0)
	father.hold_at = {true: [[father.chest, Vector3(0.21, -0.16, -0.02)], {"grip": "flat", "tip": father.arms.palm(true), "palm": -father.global_basis.x, "out": 0.9, "t": 0.8, "stay": true}]} # where it went in
	await _wait(0.7)
	main.prints = 90.0
	father.step_scale = 1.4
	for p in HIS_WAY:
		_look(p + Vector3(0, 1.3, 0), 1.2)
		await _walk(father, [p], 0.5)
		_drip(p)
		await _wait(0.5)
	await _shot("85_he_goes_to_his_chair")
	father.hold_at = {}
	await _sits_down(father, HIS_CHAIR, main.house.HEARTH, 1.5)
	_sfx("chair_creak", HIS_CHAIR + Vector3(0, 0.4, 0), [], 9.0)
	_drip(HIS_CHAIR + Vector3(-0.45, 0, 0.2))
	father.step_scale = 1.0
	await _wait(1.2)


func _drip(at: Vector3) -> void:
	var b := Blood.new()
	main.add_child(b)
	b.pool(Vector3(at.x, 0.012, at.z), 0.17, 2.5, 420)


const HIS_BOTTLE := Vector3(-1.04, 0.0, -1.55) # (beside his chair, where his left hand finds it)

## He always has a bottle beside that chair. He gets it as far as his knee.
func _whisky() -> void:
	await voice.say("f_coldin")
	await _wait(0.6)
	var bottle := _prop("Bottle")
	await _takes(father, bottle, false, 1.1)
	_sfx("flick", bottle.global_position, [], 6.0)
	_look(bottle.global_position, 0.6)
	father.hold_at = {false: father.with(bottle, false, HIS_CHAIR + Vector3(-0.62, 0.66, 0.02))}
	await _wait(1.15)
	father.hold_at = {}
	father.let_go(bottle) # and there his hand forgets it
	var to: Vector3 = main.house.HEARTH - bottle.global_position
	var lies := Vector3(bottle.global_position.x - 0.12, 0.034, bottle.global_position.z - 0.02)
	await _flies(bottle, lies, 0.36, 0.0, Vector3(PI / 2, atan2(to.x, to.z), 0))
	_sfx("land_glass", lies, [bottle], 4.0)
	await _wait(0.3)
	var neck: Vector3 = bottle.global_transform * Vector3(0, 0.29, 0)
	_sfx("pour", neck, [], 6.0)
	Puff.let_out(main, [[neck, 0.0], [neck.lerp(main.house.HEARTH + Vector3(0.3, 0.05, 0.5), 0.4) + Vector3(0, 0.04, 0), 1.0], [main.house.HEARTH + Vector3(0.3, 0.05, 0.5), 2.0], [main.house.HEARTH, 2.6]], Color(1.0, 0.62, 0.15), 0.6, 0.16, 0.3)
	_look(neck, 0.5)
	await _wait(1.4)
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
		_press(KEY_E)
		await _wait(1.15)
	else:
		main.take(main.house.find_child("Knife", true, false))
		_seen["knife"] = 1
		await _wait(0.6)
	await _bot_go(Vector3(-1.9, 0, 1.9))
