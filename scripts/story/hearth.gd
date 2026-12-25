extends "res://scripts/story/wood.gd"

# --- 6. The fire --------------------------------------------------------------
# Who wants what:
#   the father  is in a good mood. He has a guest, a fire, and wood that he has chopped himself. He
#               likes to be listened to. And then he wants everybody to understand something, the
#               guest too, and he wants it done by hand: whoever has helped him once does not go and
#               tell. He is not angry. Not yet.
#   Danny       is happy, for half an hour. Then he hands over what he is told to hand over.
#   you         are good at this: fires, coins. You are a polite guest, holding somebody else's bag.
#               You can do as you are told, or stand there. It makes no difference to the bag.
#   Ruth        has run out of accidents. This time she says it, out loud. She knows what it costs.
const BY_THE_FIRE := Vector3(-2.15, 0.02, -0.98)
const HIS_CHAIR := Vector3(-0.72, 0, -1.95)
const WOOD_AT := Vector3(-1.16, 0, -2.62)      # the basket, by the chimney


func _the_fire() -> void:
	var bag := _prop("DannysBag")
	bag.global_transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-3.35, 0, 2.05))
	bag.set_meta("carried", true)
	_prop("WoodBasket").global_position = WOOD_AT
	for i in 3:
		_prop("WoodPiece%d" % i).global_transform = Transform3D(Basis(Vector3.UP, PI / 2 + 0.15 * i), WOOD_AT + Vector3(0.03 * i, 0.04 + 0.062 * i, 0.05 - 0.05 * i))
	main.set_tv(false)
	main.place_player(BY_THE_FIRE, main.house.HEARTH, true, 0.98)
	_put(father, HIS_CHAIR, main.house.HEARTH, "sit")
	_put(danny, Vector3(-3.05, 0, -1.7), main.house.HEARTH, "kneel")
	_put(ruth, Vector3(-2.52, 0, -1.92), main.house.HEARTH, "kneel")
	for p in [danny, ruth]:
		p.foot_sound = "step_soft"
	_hush(0.75, 0.2)
	cinema.bars(true, 0.1)
	if from in ["", "match"]:
		if from == "":
			await cinema.card("HALF PAST EIGHT", "THE FIRE", 1.8)
			await voice.say("f_light")
			await _wait(0.3)
		await _a_match()
	else:
		main.fire.burn = 0.95
		_put(ruth, Vector3(-3.45, 0, -1.5), main.house.HEARTH)
		cinema.black(0.0, 0.5)
	father.life.hold = true
	danny.hold_at = {true: Vector3(-2.72, 0.5, -2.05), false: Vector3(-2.95, 0.5, -2.12)} # his hands, held out to it
	if from in ["", "match", "logs"]:
		await _put_one_on()
	if from in ["", "coin"]:
		await _the_coin()
	await _the_bag(bag)


## It is black, and cold. She strikes a match, and one after the other they are there: her first.
func _a_match() -> void:
	var flame: Node3D = main.fire.small(0.012, 0.05)
	var at := Vector3(-2.36, 0.66, -2.3)
	ruth.hold_at = {true: at + Vector3(-0.02, -0.07, 0.08), false: at + Vector3(-0.17, -0.06, 0.06)}
	danny.watch = ruth.hand_r
	_look(at + Vector3(-0.05, 0.12, 0), 0.1)
	await cinema.black(0.0, 0.9)
	await _wait(1.2)
	_sfx("match", at, [], 4.0)
	await _wait(0.25)
	flame.global_position = at
	flame.burn = 1.0
	main.fire.candle = flame
	await _wait(1.6)
	await _shot("28aa_a_match")
	await _wait(1.0)
	# into the wood
	var low: Vector3 = main.house.HEARTH + Vector3(0.0, 0.08, 0.1)
	ruth.hold_at = {true: low + Vector3(-0.05, 0.08, 0.16)}
	create_tween().tween_property(flame, "global_position", low, 1.1).set_trans(Tween.TRANS_SINE)
	_look(main.house.HEARTH + Vector3(-0.1, 0.35, 0), 2.0)
	await _wait(1.3)
	var up := create_tween()
	up.tween_property(main.fire, "burn", 0.2, 1.8)
	up.tween_property(main.fire, "burn", 0.62, 4.0).set_trans(Tween.TRANS_SINE)
	await _wait(1.4)
	ruth.hold_at = {}
	await _wait(1.0)
	main.fire.candle = null
	flame.queue_free()
	danny.watch = null
	ruth.become("", 0.7)
	await _wait(0.8)
	hum.play()
	_walk(ruth, [Vector3(-3.0, 0, -1.25), Vector3(-3.45, 0, -1.5)], 0.8)
	await _wait(1.6)
	_face(ruth, main.house.HEARTH)
	voice.say("n_fire")
	await _wait(2.2)
	await _shot("28_a_fire")
	await _wait(2.6)
	_look(_head(danny), 1.6)
	await _wait(2.0)
	await _shot("28b_warm_hands")


## The more there is on it, the more of the room there is. And the more there is to laugh about.
func _put_one_on() -> void:
	hum.stop()
	_look(_head(father), 1.2)
	await voice.say("f_on")
	for i in 2:
		var log := _prop("WoodPiece%d" % (2 - i))
		_look(WOOD_AT + Vector3(0, 0.22, 0), 0.7)
		live_touch(_prop("WoodBasket"), 2.0)
		may_use = true
		await _wait_event("use", "E     TAKE A LOG")
		main.take(log)
		_sfx("log", WOOD_AT + Vector3(0, 0.2, 0), [log], -4.0)
		main.player.hold_point.position = Vector3(0.12, -0.3, -0.48)
		_look(main.house.HEARTH + Vector3(0, 0.25, 0), 0.8)
		await _wait(0.5)
		await _wait_event("use", "E     PUT IT ON THE FIRE")
		may_use = false
		main.held = null
		main.live.set_held(null)
		log.reparent(main.house, true)
		main.player.hold_point.position = Vector3(0.21, -0.19, -0.5)
		_sfx("cloth", log.global_position, [], 0.0)
		await _flies(log, main.house.HEARTH + Vector3(-0.08 + 0.12 * i, 0.12 + 0.05 * i, 0.02), 0.4, 0.12, Vector3(0, PI / 2 + 0.3 - 0.5 * i, 0.12))
		_sfx("log", log.global_position, [log], 4.0)
		main.fire.throw_in(0.8 + 0.5 * i)
		create_tween().tween_property(main.fire, "burn", 0.85 + 0.25 * i, 2.5)
		main.live.touch(log, 5.0, Color(1.0, 0.5, 0.15))
		await _wait(0.5)
		if i == 0:
			voice.say("f_tree")
			await _wait(2.2)
			await _shot("28c_the_old_apple_tree")
			await _wait(1.5)
			_look(_head(danny), 0.8)
			danny.watch = main.player.camera
			await voice.say("d_more")
			danny.watch = null
		else:
			_shot("28d_a_big_one")
	_look(_head(danny), 0.9)
	await voice.say("d_lamp")
	await _wait(0.7)
	await voice.say("m_light")
	await _wait(1.3)
	danny.watch = ruth.head
	_look(_head(father), 0.8)
	father.life.act_out([{"t": 0.35, "lean": -0.35, "mouth": 0.7, "look": Vector3(0.25, 0, 0)}, {"t": 0.3, "lean": -0.1, "mouth": 0.4}, {"t": 0.3, "lean": -0.3, "mouth": 0.6, "hit": ["creak", 6.0, "floor"]}, {"t": 2.0, "lean": 0.0, "mouth": 0.0, "look": Vector3.ZERO}])
	await voice.say("f_ha")
	_look(Vector3(-3.3, 1.1, -1.6), 1.0)
	ruth.life.act_out([{"t": 0.4, "r": "mouth", "look": Vector3(-0.2, 0, 0)}, {"t": 2.2}, {"t": 0.5, "r": "free", "look": Vector3.ZERO}])
	await _wait(1.0)
	await _shot("28e_everybody_laughed")
	danny.watch = null
	await voice.say("n_laughed")
	_prop("WoodPiece1").global_position = Vector3(0, -30, 0)
	_prop("WoodPiece2").global_position = Vector3(0, -30, 0)


## His game. He is very good at it, and so are you.
func _the_coin() -> void:
	var coin := _prop("Coin")
	danny.become("", 0.5)
	danny.hold_at = {}
	_look(_head(father), 1.0)
	voice.say("f_same")
	await _wait(3.6)
	var hand: Vector3 = father.to_global(Vector3(0.24, 0.98, -0.5))
	father.hold_at = {true: hand}
	_look(hand + Vector3(0, 0.12, 0), 0.7)
	await _wait(1.1)
	hum.stop()
	_hush(1.0, 0.4)
	coin.global_position = hand + Vector3(0, 0.07, 0)
	_sfx("coin_flip", coin.global_position, [coin], 0.0)
	live_touch(coin, 1.4)
	father.hold_at = {true: hand + Vector3(0, 0.06, 0)}
	var tw := create_tween()
	tw.tween_method(func(k: float):
		coin.global_position = hand + Vector3(0, 0.07 + 0.5 * 4.0 * k * (1.0 - k), 0)
		coin.rotation = Vector3(k * 38.0, 0, 0), 0.0, 1.0, 0.72)
	await _wait(0.34)
	await _shot("28f_listen")
	await tw.finished
	_sfx("slap", coin.global_position, [], -16.0)
	coin.global_position = Vector3(0, -30, 0)
	await _wait(0.9)
	await voice.say("f_heads")
	await _wait(0.4)
	_look(_head(danny), 0.8)
	await voice.say("d_always")
	_look(_head(father), 0.8)
	father.watch = main.player.camera
	await voice.say("f_now")
	# over his shoulder, into the dark
	hand = father.to_global(Vector3(0.3, 1.25, 0.05))
	father.hold_at = {true: hand}
	await _wait(0.5)
	father.watch = null
	coin.global_position = hand + Vector3(0.1, 0.1, 0.1)
	_sfx("cloth", hand, [], 2.0)
	main.law.let_go(coin, Vector3(3.3, 2.3, 3.9), "coin", false)
	father.hold_at = {}
	_look(Vector3(1.6, 0.4, 0.8), 0.7)
	await _wait(2.6)
	_seen.clear()
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.6).set_trans(Tween.TRANS_SINE)
	main.release_player()
	cinema.bars(false)
	may_use = true
	cinema.prompt("SPACE     CLICK      E     PICK UP THE COIN")
	if bot:
		await _wait(0.5)
		await _bot_go(Vector3(0.9, 0, 0.3))
		_press(KEY_SPACE)
		await _wait(0.8)
		await _shot("28g_where_is_it")
		await _bot_go(Vector3(coin.global_position.x - 0.5, 0, coin.global_position.z + 0.3))
		_look(coin.global_position, 0.2)
		await _wait(0.5)
		_press(KEY_E)
	var t := 0.0
	var told := false
	var rang := 0
	while main.held != coin:
		await get_tree().process_frame
		t += get_process_delta_time()
		var at: Vector3 = main.player.global_position
		if not told and absf(at.x - 1.5) < 1.15 and absf(at.z + 1.4) < 0.8:
			told = true
			voice.say("f_table")
		if t > 13.0: # it is not fair to let somebody look for ever
			t = 0.0
			_sfx("coin", coin.global_position, [coin], 2.0)
			live_touch(coin, 2.5)
			rang += 1
			if bot:
				print("ERROR: the bot could not pick up the coin")
			if bot or rang > 3:
				main.take(coin)
	cinema.prompt("")
	_sfx("coin", main.player.camera.global_position + Vector3(0, -0.3, 0), [coin], -8.0)
	await _wait(1.3)
	_look(_head(father), 0.9)
	await voice.say("f_steps")
	await _wait(1.0)
	await _shot("28h_am_i_right")
	await voice.say("f_keep")
	voice.say("n_same")
	main.hold_nothing()
	_put_away("Coin")
	main.coin = true
	cinema.prompt("GO BACK TO THE FIRE")
	hum.play()
	_hush(0.3, 2.0)
	if bot:
		await _wait(1.0)
		await _bot_go(BY_THE_FIRE + Vector3(0.3, 0, 0.5))
	await _until(func(): return main.player.global_position.distance_to(BY_THE_FIRE) < 1.0, 40.0)
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	cinema.bars(true, 0.8)
	create_tween().tween_property(main.player, "global_position", BY_THE_FIRE, 0.6).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(main.player, "eye_height", 0.98, 0.8).set_trans(Tween.TRANS_SINE)
	await _look(main.house.HEARTH + Vector3(0, 0.25, 0), 1.0)
	await _wait(1.6)


## And now that everybody is warm.
func _the_bag(bag: Node3D) -> void:
	danny.hold_at = {}
	if danny.act == "kneel":
		danny.become("", 0.4)
	hum.play()
	_look(_head(father), 1.3)
	await _wait(1.8)
	hum.stop()
	await voice.say("f_fetch")
	hum.play()
	_look(_head(danny), 0.8)
	await _wait(1.2) # it takes him a moment
	ruth.watch = father.head
	await _walk(danny, [Vector3(-2.75, 0, -1.2), Vector3(-2.62, 0, 1.1), Vector3(-3.1, 0, 1.75)], 1.35)
	_look(_head(ruth), 1.0)
	_sfx("cloth", bag.global_position + Vector3(0, 0.3, 0), [bag], 3.0)
	_carried[bag] = [danny, Vector3(-0.17, -0.18, -0.12)]
	_walk(danny, [Vector3(-2.62, 0, 1.1), Vector3(-2.7, 0, -1.0), Vector3(-2.05, 0, -1.75)], 1.1)
	await _wait(1.6)
	_look(_head(danny), 0.8)
	await _until(func(): return danny.nav_path.is_empty(), 7.0)
	_face(danny, father.global_position)
	await _wait(0.4)
	hum.stop()
	voice.say("f_give")
	await _wait(1.3)
	_look(_head(father), 0.7)
	await _wait(1.6)
	_look(_head(danny), 0.7)
	await _walk(danny, [Vector3(-2.18, 0, -1.6)], 0.8)
	_face(danny, main.player.global_position)
	danny.watch = main.player.camera
	await _wait(0.5)
	# into your arms. There is still an apple in it
	_carried.clear()
	_sfx("cloth", main.player.global_position + Vector3(0, 0.7, 0), [bag], 5.0)
	main.player.hold_point.position = Vector3(0.0, -0.5, -0.56)
	main.take(bag)
	await _wait(0.5)
	await _shot("29_your_arms")
	danny.watch = null
	_walk(danny, [Vector3(-2.6, 0, -1.3), Vector3(-2.75, 0, -0.6), Vector3(-2.7, 0, -0.35)], 0.9)
	_look(_head(father), 0.9)
	voice.say("f_in")
	await _wait(3.6)
	_look(main.house.HEARTH + Vector3(0, 0.25, 0), 0.9)
	_hush(1.0, 1.0)
	_breathe(Vector2(5.0, 8.0), 1.5)
	var burnt := await _in_it_goes()
	_breathe()
	await _it_burns(bag, burnt)
	await _she_says_no(bag)
	await _what_you_made_me_do(burnt)
	await cinema.black(1.0, 1.4)
	father.life.hold = false


## Put it in, or stand there with it. Nobody helps you. (true: you did as you were told)
func _in_it_goes() -> bool:
	_seen.clear()
	may_use = true
	cinema.prompt("E     PUT IT IN THE FIRE")
	var t := 0.0
	var said := false
	while not _seen.has("use") and t < 13.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 5.5 and not said: # his chair creaks
			said = true
			father.life.act_out([{"t": 0.9, "lean": 0.5, "hit": ["creak", 2.0, "floor"]}, {"t": 9.0, "lean": 0.5}])
			await voice.say("f_mara")
			await _shot("29b_he_waits")
			if bot and from == "burn":
				_press(KEY_E)
	may_use = false
	cinema.prompt("")
	return _seen.has("use")


func _it_burns(bag: Node3D, burnt: bool) -> void:
	var in_the_fire: Vector3 = main.house.HEARTH + Vector3(0, 0.03, 0.04)
	if not burnt:
		await _wait(0.8)
		await voice.say("f_no")
		_look(_head(father), 0.8)
		await _wait(0.5)
		# he gets up. The shoe, the knock
		father.act = ""
		_sfx("chair_creak", father.global_position + Vector3(0, 0.4, 0), [], 6.0)
		await _walk(father, [Vector3(-1.55, 0, -1.55)], 0.55)
		_face(father, main.player.global_position)
		father.watch = main.player.camera
		_look(_head(father), 0.5)
		await _wait(0.8)
		_one_breath()
		var at: Vector3 = bag.global_position + Vector3(0, 0.42, 0)
		father.hold_at = {true: at, false: at + Vector3(0.1, -0.1, 0.05)}
		await _wait(0.8)
		await _shot("29c_he_takes_it")
	var hand: Vector3 = bag.global_position
	main.held = null
	main.live.set_held(null)
	bag.reparent(main.house, true)
	main.player.hold_point.position = Vector3(0.21, -0.19, -0.5)
	_sfx("cloth", hand, [], 6.0)
	father.hold_at = {}
	_look(in_the_fire + Vector3(0, 0.25, 0), 0.5)
	var tw := create_tween().set_parallel()
	tw.tween_property(bag, "global_position", in_the_fire + Vector3(0, -0.02, 0), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(bag, "rotation", Vector3(-1.2, 0.3, 0.2), 0.45)
	await _wait(0.45)
	_sfx("land_soft", in_the_fire, [bag], 4.0)
	main.fire.throw_in(1.3)
	main.live.touch(bag, 9.0, Color(1.0, 0.5, 0.15))
	danny.life.flinch()
	await _wait(0.6)
	await _shot("30_it_gives_more_light")
	_look(_head(danny), 0.7)
	await _wait(1.3)
	if burnt:
		_look(_head(father), 0.8)
		await voice.say("f_good")
		hum.play() # that is that
		await _wait(0.7)


## She goes in after it, with her hands.
func _she_says_no(bag: Node3D) -> void:
	var stone := Vector3(-2.72, 0.05, -2.2)
	danny.nav_path = PackedVector3Array()
	ruth.watch = null
	_walk(ruth, [Vector3(-2.6, 0, -1.72)], 2.4)
	await _wait(0.25)
	_look(Vector3(-2.5, 0.7, -2.1), 0.5)
	await _until(func(): return ruth.nav_path.is_empty(), 2.0)
	_face(ruth, main.house.HEARTH)
	ruth.become("kneel", 0.25)
	await _wait(0.2)
	hum.stop()
	voice.say("r_no")
	_hush(1.0, 0.1)
	ruth.hold_at = {true: bag.global_position + Vector3(0.1, 0.22, 0.12), false: bag.global_position + Vector3(-0.12, 0.2, 0.14)}
	main.fire.throw_in(0.7)
	await _wait(0.5)
	await _shot("31_her_hands")
	_sfx("pain", ruth.figure.mouth, [], -4.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(bag, "global_position", stone, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bag, "rotation", Vector3(-PI / 2, 0.4, 0), 0.5)
	for i in 6:
		await _wait(0.085)
		ruth.hold_at = {true: bag.global_position + Vector3(0.1, 0.16, 0.1), false: bag.global_position + Vector3(-0.12, 0.16, 0.12)}
	_sfx("land_soft", stone, [bag], 6.0)
	main.live.touch(bag, 7.0, Color(1.0, 0.42, 0.12))
	for i in 5: # she beats it out
		ruth.hold_at[i % 2 == 0] = stone + Vector3(0.1 if i % 2 == 0 else -0.1, 0.16, 0.05)
		_sfx("cloth", stone, [bag], 9.0)
		await _wait(0.13)
		ruth.hold_at[i % 2 == 0] = stone + Vector3(0.1 if i % 2 == 0 else -0.1, 0.42, 0.12)
		await _wait(0.11)
	ruth.hold_at = {}


func _what_you_made_me_do(burnt: bool) -> void:
	await _wait(0.9)
	# he has not said a word. He gets up, and he is between you and the light
	father.life.hold = false
	father.act = ""
	father.watch = ruth.head
	_look(_head(father), 0.8)
	if father.global_position.distance_to(HIS_CHAIR) < 0.4:
		_sfx("chair_creak", father.global_position + Vector3(0, 0.4, 0), [], 8.0)
		await _wait(0.8)
	ruth.become("", 0.5)
	ruth.watch = father.head
	_walk(father, [Vector3(-1.84, 0, -1.66), Vector3(-2.42, 0, -1.6), Vector3(-3.06, 0, -2.0)], 0.5)
	await _after(father, func(): return father.global_position.x < -1.72, 5.0)
	# she gets away from it, backwards, as far as there is a room
	ruth.backwards = true
	_walk(ruth, [Vector3(-3.2, 0, -1.66), Vector3(-3.77, 0, -1.7)], 0.62)
	await _after(father, func(): return father.global_position.x < -2.12, 5.0)
	await _shot("32_between_you_and_the_light")
	_look(Vector3(-3.5, 1.15, -1.8), 1.3)
	await _until(func(): return father.nav_path.is_empty(), 6.0)
	await _until(func(): return ruth.nav_path.is_empty(), 3.0)
	ruth.backwards = false
	_face(ruth, father.global_position)
	_face(father, ruth.global_position)
	_look(Vector3(-3.55, 1.3, -1.72), 0.9)
	await _wait(1.6) # she is in his shadow, all of her
	await _shot("32b_in_his_shadow")
	main.fire.arm = father
	father.quick = 1.4
	var up: Vector3 = father.global_position + father.global_basis * Vector3(-0.62, 1.62, 0.02)
	father.hold_at = {false: up}
	await _wait(0.75)
	await _shot("33_his_arm")
	# his hand comes down
	var cheek: Vector3 = ruth.head.global_position + ruth.global_basis * Vector3(0.07, 0.03, -0.05)
	father.quick = 5.0
	temper = 1.3
	father.hold_at = {false: cheek + (father.global_position - ruth.global_position).normalized() * 0.1}
	await _wait(0.1)
	_sfx("slap", cheek, [], 4.0)
	main._shock = 1.0
	ruth.figure.strike(false, main.player.camera.global_position, 0.45)
	ruth.watch = null
	ruth.life.act_out([{"t": 0.08, "look": Vector3(-0.2, 0.85, 0.1), "lean": 0.3}, {"t": 0.6, "look": Vector3(-0.3, 0.7, 0.05), "lean": 0.4},
		{"t": 16.0, "look": Vector3(-0.35, 0.45, 0.0), "lean": 0.35}])
	_sfx("bump", ruth.global_position + Vector3(-0.1, 1.0, 0), [], 10.0) # the wall
	father.hold_at = {false: cheek + father.global_basis * Vector3(0.35, -0.1, 0.1)}
	danny.life.flinch()
	await _wait(0.3)
	father.quick = 1.0
	father.hold_at = {}
	main.fire.arm = null
	_zoom(30.0, 1.7)
	await _look(ruth.head.global_position + Vector3(0, 0.03, 0), 0.7)
	await _wait(1.9) # the fire goes on by itself
	await _shot("34_his_hand_on_it")
	voice.say("n_hand")
	await _wait(3.6)
	_zoom(75.0, 1.6)
	# he rubs his hand. That hurt
	father.life.act_out([{"t": 0.6, "l": father.global_position + father.global_basis * Vector3(-0.05, 1.05, -0.42), "r": father.global_position + father.global_basis * Vector3(0.05, 1.05, -0.42)}]
		+ range(3).map(func(i): return {"t": 0.35, "l": father.global_position + father.global_basis * Vector3(-0.05, 1.05, -0.42), "r": father.global_position + father.global_basis * Vector3(0.02 + 0.06 * (i % 2), 1.06, -0.42), "begin": ["cloth", 3.0, "r"]})
		+ [{"t": 0.6, "l": "free", "r": "free"}])
	_look(_head(father), 1.0)
	await _wait(1.5)
	if not burnt: # he says it to you
		father.watch = main.player.camera
		_one_breath()
		await _wait(0.7)
	await voice.say("f_made")
	father.watch = ruth.head
	await _wait(0.7)
	# and Danny, who only ever looks at his plate, goes and stands in front of her
	_walk(father, [Vector3(-2.72, 0, -2.02)], 0.4)
	_look(Vector3(-3.2, 1.1, -1.6), 0.9)
	await _walk(danny, [Vector3(-2.95, 0, -1.2), Vector3(-3.36, 0, -1.74)], 0.75)
	_face(danny, father.global_position)
	_face(father, danny.global_position)
	danny.watch = father.head
	father.watch = danny.head
	await _wait(1.3)
	await _shot("35_two_of_you")
	_sfx("sniff", father.figure.mouth, [], 6.0)
	await _wait(0.6)
	await voice.say("f_two")
	await _wait(1.4)
	await voice.say("f_cold")
	father.watch = null
	_walk(father, [Vector3(-2.3, 0, -1.72), Vector3(-1.4, 0, -1.7), HIS_CHAIR + Vector3(-0.4, 0, 0.1)], 0.6)
	await _wait(2.6) # as he goes, the light comes back to them
	await _shot("36_the_light_comes_back")
	await _until(func(): return father.nav_path.is_empty(), 7.0)
	_put(father, HIS_CHAIR, main.house.HEARTH, "sit")
	_sfx("chair_creak", HIS_CHAIR + Vector3(0, 0.4, 0), [], 8.0)
	await _wait(0.8)
	hum.play()
	_look(main.house.HEARTH + Vector3(0, 0.2, 0), 1.6)
	await _wait(2.2)
	await voice.say("n_nicely" if burnt else "n_paid")
	await _wait(1.0)
