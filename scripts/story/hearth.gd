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
const WOOD_AT := Vector3(-1.52, 0, -1.42)      # the basket: at your side, where you put it down,
const CHIMNEY := Vector3(-1.16, 0, -2.62)      # and where it belongs
const WARM := [Color(1.0, 0.56, 0.12), Color(1.0, 0.86, 0.5), Color(1.0, 0.26, 0.04)]


func _the_fire() -> void:
	var bag := _prop("DannysBag")
	bag.global_transform = Transform3D(Basis(Vector3.UP, 0.5), Vector3(-3.35, 0, 2.05))
	_wood_stands(WOOD_AT if from in ["", "match", "logs"] else CHIMNEY)
	main.set_tv(false)
	main.warmth.prepare()
	main.place_player(BY_THE_FIRE, main.house.HEARTH, true, 0.98)
	_put(father, HIS_CHAIR, main.house.HEARTH, "sit")
	_put(danny, Vector3(-2.99, 0, -1.79), main.house.HEARTH, "kneel")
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
		_put(ruth, Vector3(-3.57, 0, -1.47), main.house.HEARTH)
		cinema.black(0.0, 0.5)
	father.life.hold = true
	for right in [true, false]: # his hands, held out to it
		var palm := Vector3(-2.72 if right else -2.95, 0.52, -2.06 if right else -2.12)
		danny.hold_at[right] = [palm, {"grip": "open", "tip": danny.arms.palm(right), "palm": (main.house.HEARTH - palm).normalized(), "aim": Vector3.UP + (main.house.HEARTH - palm) * 0.5}]
	if from in ["", "match", "logs"]:
		await _put_one_on()
	if from in ["", "match", "logs", "warm"]:
		await _like_being_warm()
	if from in ["", "coin"]:
		await _the_coin()
	await _the_bag(bag)


## It is black, and cold. She strikes a match, and one after the other they are there: her first.
func _a_match() -> void:
	var flame: Node3D = main.fire.small(0.012, 0.05)
	var at := Vector3(-2.36, 0.62, -2.3)
	var stick := _prop("Match")
	var box := _prop("MatchBox")
	for k in [[stick, true], [box, false]]:
		k[0].global_position = (ruth.hand_r if k[1] else ruth.hand_l).global_position
		ruth.hold(k[0], k[1], {"at_once": true})
	var strikes := func(off: Vector3, tilt: float, t: float) -> void: # (its head, seen from the box)
		var b := Basis(Vector3.BACK, tilt)
		var to: Array = ruth.with(stick, true, Transform3D(b, at + off - b.y * 0.024))
		to[1]["t"] = t
		ruth.hold_at[true] = to
	ruth.hold_at[false] = ruth.with(box, false, Transform3D(Basis(Vector3.UP, 0.3), at + Vector3(-0.045, -0.01, 0)))
	strikes.call(Vector3(-0.05, 0.012, 0.0), 0.9, 0.5)
	danny.watch = ruth.hand_r
	_look(at + Vector3(-0.05, 0.12, 0), 0.1)
	await cinema.black(0.0, 0.9)
	await _wait(1.0)
	strikes.call(Vector3(0.035, 0.022, 0.0), 0.5, 0.2)
	await _wait(0.12)
	_sfx("match", at, [stick, box], 4.0)
	await _wait(0.2)
	flame.burn = 1.0
	_burns_on(flame, stick)
	main.fire.candle = flame
	strikes.call(Vector3(0.05, 0.06, 0.02), 0.1, 0.6)
	await _wait(1.2)
	await _shot("28aa_a_match")
	await _wait(0.85)
	# into the wood
	var low: Vector3 = main.house.HEARTH + Vector3(0.0, 0.08, 0.1)
	var way := Vector3(0.1, -0.3, -0.95).normalized()
	var b2 := Basis(way.cross(Vector3.BACK).normalized(), way, way.cross(Vector3.BACK).normalized().cross(way))
	var into: Array = ruth.with(stick, true, Transform3D(b2, low - way * 0.024))
	into[1]["t"] = 1.1
	ruth.hold_at[true] = into
	_look(main.house.HEARTH + Vector3(-0.1, 0.35, 0), 2.0)
	await _wait(0.5)
	_lays(ruth, box, Transform3D(Basis(Vector3.UP, 0.7), Vector3(-2.78, 0.058, -2.18)), 0.7)
	await _wait(0.8)
	var up := create_tween()
	up.tween_property(main.fire, "burn", 0.2, 1.8)
	up.tween_property(main.fire, "burn", 0.62, 4.0).set_trans(Tween.TRANS_SINE)
	await _wait(1.4)
	ruth.let_go(stick) # (in it stays)
	ruth.hold_at = {}
	await _wait(1.0)
	main.fire.candle = null
	flame.queue_free()
	_put_away("Match")
	danny.watch = null
	ruth.become("", 0.7)
	await _wait(0.8)
	hum.play()
	_walk(ruth, [Vector3(-2.74, 0, -2.3), Vector3(-3.3, 0, -2.18), Vector3(-3.57, 0, -1.47)], 0.8) # (past him, on the side of the fire: behind him is the couch)
	await _wait(1.2)
	_face(ruth, main.house.HEARTH)
	voice.say("n_fire")
	await _wait(2.2)
	await _shot("28_a_fire")
	await _wait(1.85)
	_look(_head(danny), 1.6)
	await _wait(1.5)
	await _shot("28b_warm_hands")


func _wood_stands(at: Vector3) -> void:
	_prop("WoodBasket").global_position = at
	for i in 8:
		var log := _prop("WoodPiece%d" % i)
		if log.global_position.distance_to(main.house.HEARTH) > 0.6: # (not the two on the fire)
			log.global_transform = _in_the_basket(i, at)


## A flame is where its match is.
func _burns_on(flame: Node3D, stick: Node3D) -> void:
	while is_instance_valid(flame) and not flame.is_queued_for_deletion() and stick.global_position.y > -5.0:
		flame.global_position = stick.to_global(Vector3(0, 0.026, 0))
		await get_tree().process_frame


## The more there is on it, the more of the room there is. And the more there is to laugh about.
func _put_one_on() -> void:
	hum.stop()
	_look(_head(father), 1.2)
	await voice.say("f_on")
	for i in 2:
		var log := _prop("WoodPiece%d" % (7 - i))
		_look(WOOD_AT + Vector3(0, 0.22, 0), 0.7)
		may_use = true
		await _wait_event("use", "E     TAKE A LOG")
		await main.take(log)
		_sfx("log", WOOD_AT + Vector3(0, 0.2, 0), [log], -4.0)
		_look(main.house.HEARTH + Vector3(0, 0.25, 0), 0.8)
		await _wait(0.5)
		await _wait_event("use", "E     PUT IT ON THE FIRE")
		may_use = false
		_sfx("cloth", log.global_position, [], 0.0)
		await _onto_the_fire(log, main.house.HEARTH + Vector3(-0.08 + 0.12 * i, 0.12 + 0.05 * i, 0.02), Vector3(0, PI / 2 + 0.3 - 0.5 * i, 0.12))
		_sfx("log", log.global_position, [log], 4.0)
		main.fire.throw_in(0.8 + 0.5 * i)
		create_tween().tween_property(main.fire, "burn", 0.85 + 0.25 * i, 2.5)
		main.live.touch(log, 5.0, Color(1.0, 0.5, 0.15))
		await _wait(0.5)
		if i == 0:
			voice.say("f_tree")
			await _wait(2.2)
			await _shot("28c_the_old_apple_tree")
			await _wait(1.15)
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
	await _wait(1)
	danny.watch = ruth.head
	_look(_head(father), 0.8)
	father.life.act_out([{"t": 0.35, "lean": -0.35, "mouth": 0.7, "look": Vector3(0.25, 0, 0)}, {"t": 0.3, "lean": -0.1, "mouth": 0.4}, {"t": 0.3, "lean": -0.3, "mouth": 0.6, "hit": ["creak", 6.0, "floor"]}, {"t": 2.0, "lean": 0.0, "mouth": 0.0, "look": Vector3.ZERO}])
	await voice.say("f_ha")
	_look(Vector3(-3.3, 1.1, -1.6), 1.0)
	ruth.life.act_out([{"t": 0.4, "r": "mouth", "look": Vector3(-0.2, 0, 0)}, {"t": 2.2}, {"t": 0.5, "r": "free", "look": Vector3.ZERO}])
	await _wait(0.85)
	await _shot("28e_everybody_laughed")
	danny.watch = null
	await voice.say("n_laughed")
	_go_down()


## (That were they: they go down into the embers.)
func _go_down() -> void:
	for i in [6, 7]:
		var log := _prop("WoodPiece%d" % i)
		var down := create_tween()
		down.tween_property(log, "scale", Vector3(0.8, 0.12, 0.12), 14.0)
		down.tween_callback(func():
			log.scale = Vector3.ONE
			_put_away(log.name))


## On your knees to it, and over, as near as your face will have it; and let go. (warmth.gd: it gets hot)
func _onto_the_fire(log: Node3D, there: Vector3, turn: Vector3) -> void:
	var you: Node3D = main.you
	var from_you: Vector3 = (there - main.player.global_position) * Vector3(1, 0, 1)
	_shuffles(main.player.global_position + from_you.normalized() * maxf(from_you.length() - 0.95, 0.0), 0.9)
	await _wait(0.55)
	var hand := there - from_you.normalized() * 0.2 + Vector3(0, 0.16, 0)
	var to: Array = you.with(log, log.get_meta("holder").right, hand)
	to[1].merge({"t": 0.75, "palm": Vector3.DOWN})
	you.hold_at = {log.get_meta("holder").right: to}
	for i in 4: # (your face goes down, your eyes stay on it)
		_look(there + Vector3(0, 0.14, 0), 0.26)
		await _wait(0.21)
	await _shot("28b2_it_is_hot")
	_you_let_go()
	await _flies(log, there, 0.08, turn)
	you.hold_at = {}
	_shuffles(BY_THE_FIRE, 1.0)
	_look(main.house.HEARTH + Vector3(0, 0.3, 0), 1.0)


func _shuffles(to: Vector3, seconds: float) -> void:
	_sfx("cloth", main.player.global_position + Vector3(0, 0.3, 0), [], 0.0)
	main.player.steps_to(to, seconds, true)


## Ruth finds words for it, and what she says is how it is. Heat is the light that you have; and what it
## falls on is you. You write it, letter by letter, and with every one of them there is more of you.
## And then somebody gets up, and goes and stands in front of it. Nobody has to tell you who.
func _like_being_warm() -> void:
	var w: Node3D = main.warmth
	var fire: Vector3 = main.house.HEARTH
	main.fire.burn = maxf(main.fire.burn, 0.95)
	_look(_head(ruth), 1.0)
	await _wait(0.5)
	ruth.watch = main.player.camera
	await voice.say("r_light")
	ruth.watch = null
	await _wait(0.4)
	_look(fire + Vector3(0, 0.3, 0), 1.6)
	hum.play()
	await _wait(1.0)
	await cinema.black(1.0, 1.4)
	w.place = Vector3(0.0, -0.03, 0.72)
	w.face(true)
	await cinema.black(0.0, 0.3)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(w, "heat", 0.1, 3.5)
	tw.tween_property(w, "place", Vector3(-0.2, -0.02, 0.92), 9.0)
	await _wait(1.5)
	await voice.say("n_face")
	await _shot("28ea_where_my_face_is")
	await _wait(0.7)
	var on_it := [Vector2(0, -8.5), Vector2(0, -2.0), Vector2(0, 2.8), Vector2(0, -4.6)] # your chin, your cheeks, your brow, your mouth
	for i in 4:
		var how := {"at": Vector2(0.47, 0.05), "big": 0.4, "colours": WARM, "wide": Vector2(0.34, 0.1), "dim": 0.35, "beats": 58.0, "goal": func(): return w.spot(on_it[i])}
		var pressed := await _letter("WARM"[i], how)
		main.fire.throw_in(0.45 + 0.1 * i)
		var more := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		more.tween_property(w, "heat", [0.3, 0.52, 0.76, 1.0][i] if pressed else maxf(w.heat, [0.2, 0.32, 0.45, 0.6][i]), 1.4)
		more.tween_property(main.fire, "burn", 0.98 + 0.05 * i, 1.0)
		if i == 3:
			more.tween_property(w, "smile", 1.0 if pressed else 0.4, 2.2).set_delay(0.5)
		await _wait(1.15)
		await _shot("28e%s" % ["b_your_chin", "c_your_cheeks", "d_your_brow", "e_all_of_it"][i])
		await _wait(0.6)
	var near := create_tween().set_trans(Tween.TRANS_SINE)
	near.tween_property(w, "place", Vector3(0.0, -0.03, 1.16), 5.0)
	await _wait(2.25)
	await _shot("28ef_warm")
	await _wait(0.85)
	# he has been humming in his chair. And then he has not
	hum.stop()
	await _wait(1.1)
	_walk(father, [Vector3(-1.3, 0, -2.02), Vector3(-1.72, 0, -2.12), Vector3(-2.2, 0, -2.14)], 0.62)
	await _until(func(): return w._tongues.x + w._tongues.y < 0.5, 9.0)
	create_tween().tween_property(w, "smile", 0.0, 1.1)
	create_tween().tween_property(w, "heat", 0.55, 1.6)
	await _shot("28eg_somebody")
	voice.say("n_cold")
	await _until(func(): return father.nav_path.is_empty(), 6.0)
	_face(father, fire)
	await _wait(1.2)
	await _shot("28eh_in_front_of_it")
	await cinema.black(1.0, 0.7)
	w.face(false)
	main.fire.burn = 1.0
	_wood_stands(CHIMNEY)
	_look(father.global_position + Vector3(0, 1.2, 0), 0.05)
	await _wait(0.7)
	await cinema.black(0.0, 0.8)
	await _shot("28ei_his_back")


## His game. He is very good at it, and so are you.
func _the_coin() -> void:
	var coin := _prop("Coin")
	danny.become("", 0.6)
	danny.hold_at = {}
	voice.say("f_same")
	if father.act == "sit":
		_look(_head(father), 1.0)
		await _wait(1.6)
	else: # he says it into the fire, and goes back to his chair
		await _wait(1.75)
		var sits := [false]
		_after(father, func(): return sits[0], 12.0)
		var ahead: Vector3 = ((main.house.HEARTH - HIS_CHAIR) * Vector3(1, 0, 1)).normalized()
		await _walk(father, [Vector3(-1.72, 0, -2.12), HIS_CHAIR + ahead * father.lap()], 0.8)
		await _sits_down(father, HIS_CHAIR, main.house.HEARTH, 1.3)
		sits[0] = true
		await _wait(0.4)
		_look(_head(father), 0.6)
	await _out_of_pocket(father, coin)
	var hand: Vector3 = father.to_global(Vector3(0.24, 0.98, -0.5))
	var toss := func(up: float, t: float) -> void: # it lies on his thumb
		father.hold_at = {true: [hand + Vector3(0, up, 0), {"grip": "cup", "tip": father.arms.palm(true) * 1.2, "palm": Vector3.UP, "t": t}]}
	toss.call(0.0, 0.7)
	_look(hand + Vector3(0, 0.12, 0), 0.7)
	await _wait(1.2)
	hum.stop()
	_hush(1.0, 0.4)
	toss.call(-0.05, 0.2)
	await _wait(0.2)
	toss.call(0.07, 0.1)
	await _wait(0.07)
	father.let_go(coin)
	coin.global_position = hand + Vector3(0, 0.07, 0)
	_sfx("coin_flip", coin.global_position, [coin], 0.0)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		coin.global_position = hand + Vector3(0, 0.07 - 0.05 * k + 0.5 * 4.0 * k * (1.0 - k), 0)
		coin.rotation = Vector3(k * 38.0, 0, 0), 0.0, 1.0, Rhythm.leaps(0.5))
	await _wait(0.2)
	toss.call(0.0, 0.3)
	await _wait(0.14)
	await _shot("28f_listen")
	await tw.finished
	_sfx("slap", coin.global_position, [], -16.0)
	father.hold(coin, true)
	toss.call(-0.03, 0.1)
	await _wait(0.75)
	await voice.say("f_heads")
	await _wait(0.4)
	_look(_head(danny), 0.8)
	await voice.say("d_always")
	_look(_head(father), 0.8)
	father.watch = main.player.camera
	await voice.say("f_now")
	# over his shoulder, into the dark
	father.hold_at = {true: [father.to_global(Vector3(0.3, 0.95, -0.52)), {"t": 0.35}]}
	await _wait(0.36)
	father.hold_at = {true: [father.to_global(Vector3(0.36, 1.45, 0.02)), {"t": 0.22, "hard": 2.0}]}
	await _wait(0.2)
	father.watch = null
	father.let_go(coin)
	_sfx("cloth", father.hand_r.global_position, [], 2.0)
	main.law.let_go(coin, Vector3(3.1, 2.2, 2.9), "coin", false) # (past the table, where there is floor all round it)
	await _wait(0.12)
	father.hold_at = {}
	_look(Vector3(1.6, 0.4, 0.8), 0.7)
	await _wait(1.85)
	_seen.clear()
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.6).set_trans(Tween.TRANS_SINE)
	main.release_player()
	cinema.bars(false)
	may_use = true
	cinema.prompt("SPACE     CLICK      E     PICK UP THE COIN")
	if bot:
		_bot_coin(coin)
	var t := 0.0
	var told := false
	var says := 5.0
	var far := 100.0
	var said := {}
	while main.held != coin:
		await get_tree().process_frame
		t += get_process_delta_time()
		says -= get_process_delta_time()
		var at: Vector3 = main.player.global_position
		if not told and absf(at.x - 1.5) < 1.15 and absf(at.z + 1.4) < 0.8:
			told = true
			says = 4.0
			voice.say("f_table")
		elif says <= 0.0: # he hears every step you take, and he knows where it lies
			says = 4.5
			var d := Vector2(at.x - coin.global_position.x, at.z - coin.global_position.z).length()
			var id := "f_foot" if d < 0.85 else ("f_warm" if d < far - 0.25 else ("f_far" if d > far + 0.25 and far < 99.0 else ""))
			far = d
			if id in ["f_warm", "f_far"]:
				said[id] = mini(int(said.get(id, 0)) + 1, 2)
				id += str(said[id])
			if id != "":
				voice.say(id)
		if t > 75.0 or (bot and t > (60.0 if from == "coin" else 25.0)): # it is not fair to let somebody look for ever
			if bot:
				print("ERROR: the bot could not pick up the coin")
			main.take(coin)
	cinema.prompt("")
	await _until(func(): return main.you.has_thing(coin), 2.5)
	_sfx("coin", coin.global_position, [coin], -8.0)
	await _wait(1)
	_look(_head(father), 0.9)
	await voice.say("f_steps")
	await _wait(0.85)
	await _shot("28h_am_i_right")
	await voice.say("f_keep")
	voice.say("n_same")
	await main.you.pockets(coin)
	_put_away("Coin")
	main.coin = true
	cinema.prompt("GO BACK TO THE FIRE")
	hum.play()
	_hush(0.3, 2.0)
	if bot:
		await _wait(1.0)
		await _bot_go(BY_THE_FIRE + Vector3(0.45, 0, 0.05))
	await _until(func(): return main.player.global_position.distance_to(BY_THE_FIRE) < 1.0, 40.0)
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	cinema.bars(true, 0.8)
	main.player.steps_to(BY_THE_FIRE, 0.85)
	create_tween().tween_property(main.player, "eye_height", 0.98, 0.8).set_trans(Tween.TRANS_SINE)
	await _look(main.house.HEARTH + Vector3(0, 0.25, 0), 1.0)
	await _wait(1.2)


func _bot_coin(coin: Node3D) -> void:
	await _wait(0.5)
	await _bot_go(Vector3(0.9, 0, 0.3))
	_press(KEY_SPACE)
	await _wait(0.7)
	await _shot("28g_where_is_it")
	if from == "coin": # (a test: somebody who does not find it, and goes the wrong way first. He says warm and cold)
		for p in [Vector3(0.9, 0, 0.3), Vector3(-0.6, 0, 1.6), Vector3(-1.6, 0, 1.9), Vector3(1.2, 0, 1.6)]:
			await _bot_go(p)
			await _wait(4.0)
	var from_it: Vector3 = (main.player.global_position - coin.global_position) * Vector3(1, 0, 1)
	var beside: Vector3 = coin.global_position + from_it.normalized() * 0.55 # (where one can stand: it may lie by a wall)
	await _bot_go(NavigationServer3D.map_get_closest_point(main.stalker._map, Vector3(beside.x, 0, beside.z)) * Vector3(1, 0, 1))
	_look(coin.global_position, 0.2)
	await _wait(0.5)
	_press(KEY_E)


## And now that everybody is warm.
func _the_bag(bag: Node3D) -> void:
	danny.hold_at = {}
	if danny.act == "kneel":
		danny.become("", 0.4)
	hum.play()
	_look(_head(father), 1.3)
	await _wait(1.35)
	hum.stop()
	await voice.say("f_fetch")
	hum.play()
	_look(_head(danny), 0.8)
	await _wait(0.95) # it takes him a moment
	ruth.watch = father.head
	await _walk(danny, [Vector3(-2.75, 0, -1.2), Vector3(-2.62, 0, 1.1), Vector3(-3.1, 0, 1.75)], 1.35)
	_look(_head(ruth), 1.0)
	_face(danny, bag.global_position)
	await _takes(danny, bag, true, 0.55)
	_sfx("cloth", bag.global_position + Vector3(0, 0.3, 0), [], 3.0)
	_walk(danny, [Vector3(-2.62, 0, 1.1), Vector3(-2.7, 0, -1.0), Vector3(-2.05, 0, -1.75)], 1.1)
	await _wait(1.2)
	_look(_head(danny), 0.8)
	await _until(func(): return danny.nav_path.is_empty(), 7.0)
	_face(danny, father.global_position)
	await _wait(0.4)
	hum.stop()
	voice.say("f_give")
	await _wait(1.3)
	_look(_head(father), 0.7)
	await _wait(1.2)
	_look(_head(danny), 0.7)
	await _walk(danny, [Vector3(-2.18, 0, -1.6)], 0.8)
	_face(danny, main.player.global_position)
	danny.watch = main.player.camera
	await _wait(0.5)
	# into your arms. There is still an apple in it
	var arms: Vector3 = main.player.camera.global_position + (danny.global_position - main.player.global_position).normalized() * 0.5 - Vector3(0, 0.5, 0)
	var gives: Array = danny.with(bag, true, arms)
	gives[1]["t"] = 0.6
	danny.hold_at = {true: gives}
	await _wait(0.65)
	danny.hold_at = {}
	_sfx("cloth", main.player.global_position + Vector3(0, 0.7, 0), [bag], 5.0)
	await main.take(bag, IN_YOUR_ARMS)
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


## (held.gd) Against you, with both arms round it.
const IN_YOUR_ARMS := {"kind": "lead", "hands": [Vector3(0.13, 0.2, -0.1), Vector3(-0.13, 0.13, -0.1)], "out": 0.75, "t": 0.5,
	"local": Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0.985, -0.174), Vector3(0, 0.174, 0.985)), Vector3(0, 0.56, -0.27))}
const PALE := [Color(0.78, 0.88, 1.0), Color(0.42, 0.62, 1.0), Color(1.0, 1.0, 1.0)]

## Put it in, or stand there with it. Nobody helps you. (true: you did as you were told)
func _in_it_goes() -> bool:
	_seen.clear()
	may_use = true
	cinema.prompt("E     PUT IT IN THE FIRE")
	var t := 0.0
	while not _seen.has("use") and t < 5.5:
		await get_tree().process_frame
		t += get_process_delta_time()
	if not _seen.has("use"): # his chair creaks
		father.life.act_out([{"t": 0.9, "lean": 0.5, "hit": ["creak", 2.0, "floor"]}, {"t": 60.0, "lean": 0.5}])
		await voice.say("f_mara")
		await _shot("29b_he_waits")
	may_use = false
	cinema.prompt("")
	if _seen.has("use"):
		return true
	# there is a word for it. It is two letters long, and nobody in this house has got as far as the second
	await _wait(0.6)
	var how := {"colours": PALE, "wide": Vector2(0.26, 0.26), "or": KEY_E, "or_says": "E     PUT IT IN THE FIRE", "far": 2.6}
	how["goes"] = [0.42, func(i: int): # you hold it tighter, and he leans forward
		if i % 2 == 0:
			_sfx("cloth", main.player.camera.global_transform * Vector3(0, -0.4, -0.3), [_prop("DannysBag")], 5.0)
		else:
			_sfx("creak", father.global_position + Vector3(0, 0.4, 0), [], 0.0)]
	if from == "burn":
		how["bot"] = KEY_E
	if not await _letter("N", how.merged({"goal": func(): return _head(danny), "beats": 62.0})):
		return letters.other
	danny.glance(main.player.camera, 5.0)
	_one_breath()
	await _wait(1.1)
	if not await _letter("O", how.merged({"goal": func(): return _head(ruth), "beats": 84.0})): # (she will say it, too)
		return letters.other
	ruth.glance(main.player.camera, 2.5)
	await _wait(0.25)
	await voice.say("m_no")
	return false


func _it_burns(bag: Node3D, burnt: bool) -> void:
	var in_the_fire: Vector3 = main.house.HEARTH + Vector3(0, 0.03, 0.04)
	if not burnt:
		await _wait(0.7)
		await voice.say("f_no")
		_look(_head(father), 0.8)
		await _wait(0.5)
		# he gets up. The shoe, the knock
		await _walk(father, [Vector3(-1.55, 0, -1.55)], 0.55)
		_face(father, main.player.global_position)
		father.watch = main.player.camera
		_look(_head(father), 0.5)
		await _wait(0.7)
		_one_breath()
		await _takes(father, bag, true, 0.8)
		_sfx("cloth", bag.global_position + Vector3(0, 0.4, 0), [], 6.0)
		await _wait(0.2)
		await _shot("29c_he_takes_it")
		_face(father, in_the_fire)
		await _wait(0.4)
		var throws: Array = father.with(bag, true, father.global_position.lerp(in_the_fire, 0.45) + Vector3(0, 0.62, 0))
		throws[1]["t"] = 0.45
		father.hold_at = {true: throws}
		await _wait(0.4)
		father.let_go(bag)
	else: # away from you, as far as your arms go
		var h: Node3D = bag.get_meta("holder")
		create_tween().tween_property(h, "local:origin", h.local.origin + Vector3(0, 0.05, -0.2), 0.25).set_trans(Tween.TRANS_SINE)
		_sfx("cloth", bag.global_position, [], 6.0)
		await _wait(0.24)
		_you_let_go()
	_look(in_the_fire + Vector3(0, 0.25, 0), 0.5)
	await _flies(bag, in_the_fire + Vector3(0, -0.02, 0), 0.13, Vector3(-1.2, 0.3, 0.2))
	father.hold_at = {}
	_sfx("land_soft", in_the_fire, [bag], 4.0)
	main.fire.throw_in(1.3)
	main.live.touch(bag, 9.0, Color(1.0, 0.5, 0.15))
	danny.life.flinch()
	await _wait(0.6)
	await _shot("30_it_gives_more_light")
	_look(_head(danny), 0.7)
	await _wait(1)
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
	ruth.become("kneel", 0.3)
	await _wait(0.2)
	hum.stop()
	voice.say("r_no")
	_hush(1.0, 0.1)
	for right in [true, false]: # by both its sides
		ruth.hold_at[right] = [[bag, Vector3(0.17 if right else -0.17, 0.24, 0.0)], {"grip": "cup", "tip": ruth.arms.palm(right), "t": 0.3}]
	main.fire.throw_in(0.7)
	await _wait(0.5)
	await _shot("31_her_hands")
	_sfx("pain", ruth.figure.mouth, [], -4.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(bag, "global_position", stone, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bag, "rotation", Vector3(-PI / 2, 0.4, 0), 0.5)
	await tw.finished
	_sfx("land_soft", stone, [bag], 6.0)
	main.live.touch(bag, 7.0, Color(1.0, 0.42, 0.12))
	var beat := func(right: bool, up: float, t: float, hard: float) -> void:
		ruth.hold_at[right] = [stone + Vector3(0.09 if right else -0.09, 0.15 + up, 0.04), {"grip": "flat", "tip": ruth.arms.palm(right), "palm": Vector3.DOWN, "t": t, "hard": hard}]
	beat.call(true, 0.3, 0.16, 0.0)
	await _wait(0.16)
	for i in 6: # she beats it out: the one hand comes down, the other goes up
		var right := i % 2 == 0
		beat.call(right, 0.0, 0.12, 2.5)
		beat.call(not right, 0.3 if i < 5 else 0.05, 0.22, 0.0)
		await _wait(0.12)
		_sfx("cloth", stone, [bag], 9.0)
		await _wait(0.12)
	ruth.hold_at = {}


func _what_you_made_me_do(burnt: bool) -> void:
	await _wait(0.9)
	# he has not said a word. He gets up, and he is between you and the light
	father.life.hold = false
	father.watch = ruth.head
	_look(_head(father), 0.8)
	if father.act == "sit":
		await _gets_up(father, 1.5, 2.0)
	ruth.become("", 0.6)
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
	await _wait(1.2) # she is in his shadow, all of her
	await _shot("32b_in_his_shadow")
	main.fire.arm = father
	var up: Vector3 = father.global_position + father.global_basis * Vector3(-0.62, 1.62, 0.02)
	var cheek: Vector3 = ruth.head.global_position + ruth.global_basis * Vector3(0.07, 0.03, -0.05)
	var hits := {"grip": "flat", "tip": father.arms.palm(false), "palm": (cheek - up).normalized(), "aim": Vector3.UP, "t": 0.6}
	father.hold_at = {false: [up, hits]}
	await _wait(0.75)
	await _shot("33_his_arm")
	# his hand comes down
	hits = hits.duplicate()
	hits.merge({"t": 0.12, "hard": 6.0, "aim": Vector3.UP + (cheek - father.global_position) * 0.6}, true)
	temper = 1.3
	father.hold_at = {false: [cheek + (father.global_position - ruth.global_position).normalized() * 0.03, hits]}
	await _wait(0.12)
	_sfx("slap", cheek, [], 4.0)
	main._shock = 1.0
	ruth.figure.strike(false, main.player.camera.global_position, 0.45)
	ruth.watch = null
	ruth.life.act_out([{"t": 0.08, "look": Vector3(-0.2, 0.85, 0.1), "lean": 0.3}, {"t": 0.6, "look": Vector3(-0.3, 0.7, 0.05), "lean": 0.4},
		{"t": 16.0, "look": Vector3(-0.35, 0.45, 0.0), "lean": 0.35}])
	_sfx("bump", ruth.global_position + Vector3(-0.1, 1.0, 0), [], 10.0) # the wall
	father.hold_at = {false: [cheek + father.global_basis * Vector3(0.35, -0.12, 0.05), {"t": 0.22}]}
	danny.life.flinch()
	await _wait(0.3)
	father.hold_at = {}
	main.fire.arm = null
	_zoom(30.0, 1.7)
	await _look(ruth.head.global_position + Vector3(0, 0.03, 0), 0.7)
	await _wait(1.4) # the fire goes on by itself
	await _shot("34_his_hand_on_it")
	voice.say("n_hand")
	await _wait(3.6)
	_zoom(75.0, 1.6)
	# he rubs his hand. That hurt
	father.life.act_out([{"t": 0.6, "l": father.global_position + father.global_basis * Vector3(-0.05, 1.05, -0.42), "r": father.global_position + father.global_basis * Vector3(0.05, 1.05, -0.42)}]
		+ range(3).map(func(i): return {"t": 0.35, "l": father.global_position + father.global_basis * Vector3(-0.05, 1.05, -0.42), "r": father.global_position + father.global_basis * Vector3(0.02 + 0.06 * (i % 2), 1.06, -0.42), "begin": ["cloth", 3.0, "r"]})
		+ [{"t": 0.6, "l": "free", "r": "free"}])
	_look(_head(father), 1.0)
	await _wait(1.15)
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
	await _walk(danny, [Vector3(-2.68, 0, -1.25), Vector3(-3.0, 0, -1.6), Vector3(-3.36, 0, -1.74)], 0.75)
	_face(danny, father.global_position)
	_face(father, danny.global_position)
	danny.watch = father.head
	father.watch = danny.head
	await _wait(1)
	await _shot("35_two_of_you")
	_sfx("sniff", father.figure.mouth, [], 6.0)
	await _wait(0.6)
	await voice.say("f_two")
	await _wait(1.1)
	await voice.say("f_cold")
	father.watch = null
	_walk(father, [Vector3(-2.3, 0, -1.72), Vector3(-1.4, 0, -1.7), HIS_CHAIR + Vector3(-0.4, 0, 0.1)], 0.6)
	await _wait(1.85) # as he goes, the light comes back to them
	await _shot("36_the_light_comes_back")
	await _until(func(): return father.nav_path.is_empty(), 7.0)
	await _sits_down(father, HIS_CHAIR, main.house.HEARTH, 1.4)
	await _wait(0.4)
	hum.play()
	_look(main.house.HEARTH + Vector3(0, 0.2, 0), 1.6)
	await _wait(1.6)
	await voice.say("n_nicely" if burnt else "n_paid")
	await _wait(0.85)
