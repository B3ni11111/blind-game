extends "res://scripts/story/supper.gd"

# --- 5. The wood --------------------------------------------------------------
# Who wants what:
#   the father  needs wood, and a pair of hands that are not his children's. He likes this girl: she
#               does what he does, only better. And he would like to know what his son says at school.
#   you         were told ten minutes ago never to be alone with him. But you are a guest, and he
#               said please.
#   his axe     is heavy, and he cannot see you. He has to be told when you are out of the way.

const BLOCK := Vector3(1.5, 0, 7.0)


const HE_CHOPS := Vector3(1.5, 0, 6.02)
const BASKET := Vector3(-0.35, 0, 6.35)


func _the_wood() -> void:
	var axe := _prop("Axe")
	var basket := _prop("WoodBasket")
	basket.global_position = BASKET
	main.weather.reach = 22.0
	danny.foot_sound = "step_soft"
	main.place_player(Vector3(0.75, 0.05, 8.25), BLOCK, true)
	_put(father, HE_CHOPS, BLOCK)
	father.life.hold = true
	_carried[axe] = [father, "both hands"]
	_axe_rests()
	_hush(0.6, 0.1)
	if from == "":
		await cinema.card("TEN PAST EIGHT", "THE WOOD", 1.8)
		_loud(voice._mouths["father"], 16.0)
		await voice.say("f_wood")
		_loud(voice._mouths["father"], 5.0)
		await _wait(0.5)
		await voice.say("n_please")
		await _wait(0.4)
	cinema.bars(true, 0.1)
	_look(BLOCK + Vector3(0, 0.95, -0.6), 0.1)
	# you hear it before you see it, and it shows you where you are
	_stand_a_log()
	await _axe_up()
	await _axe_down(-1)
	await _wait(0.22)
	await _shot("26_the_axe")
	_hush(0.0, 3.0)
	await _wait(0.3)
	await _wait(1.4)
	for i in 3:
		if from == "back" and i < 2: # (tests)
			_prop("WoodPiece%d" % i).global_transform = Transform3D(Basis(), BASKET + Vector3(0, 0.05 + 0.06 * i, 0))
			continue
		await _one_log(i, basket)
	await _his_back(axe, basket)
	await _one_basket(basket)
	await cinema.black(1.0, 1.0)
	father.life.hold = false


func _axe_rests() -> void:
	father.quick = 1.0
	father.hold_at = {false: father.to_global(Vector3(-0.1, 0.86, -0.5)), true: father.to_global(Vector3(0.16, 1.16, -0.52))}
	father.life.act_out([{"t": 0.9, "lean": 0.0, "begin": ["cloth", 0.0, "seat"]}, {"t": 60.0}])


func _axe_up() -> void:
	father.quick = 0.8
	father.hold_at = {false: father.to_global(Vector3(-0.04, 1.78, -0.36)), true: father.to_global(Vector3(0.06, 1.99, -0.06))}
	father.life.act_out([{"t": 0.9, "lean": -0.25, "begin": ["cloth", 0.0, "seat"]}, {"t": 60.0, "lean": -0.25}])
	await _wait(1.15)


## It comes down. (which: the piece that flies off, -1 none)
func _axe_down(which: int) -> void:
	father.quick = 5.0
	father.hold_at = {false: father.to_global(Vector3(-0.05, 0.72, -0.46)), true: father.to_global(Vector3(0.02, 0.7, -0.78))}
	father.life.act_out([{"t": 0.12, "lean": 3.2}, {"t": 60.0, "lean": 3.2}])
	await _wait(0.13)
	cinema.black(0.0, 0.02)
	_sfx("chop", BLOCK + Vector3(0, 0.55, 0), _parts(["ChoppingBlock"]) + [_prop("Axe")], 0.0)
	main.scanner.scan(BLOCK + Vector3(0, 0.66, 0), 9.0, 0.9) # (the whole yard hears it, and so it is there)
	main._shock = 0.45
	if which == 0:
		get_tree().create_timer(0.12, false).timeout.connect(_shot.bind("26ab_and_down"))
	var whole := _prop("WoodWhole")
	whole.global_position = Vector3(0, -30, 0)
	if which >= 0:
		var piece := _prop("WoodPiece%d" % which)
		piece.global_position = BLOCK + Vector3(0, 0.5, 0)
		piece.rotation = Vector3(PI / 2, 0, 0)
		var to: Vector3 = [Vector3(0.3, 0.005, 9.05), Vector3(1.22, 0.005, 8.5), Vector3(1.12, 0.005, 6.5)][which] # (not under the car: nobody reaches it there)
		_flies(piece, to, 0.5, 0.35, Vector3(0, 0.8 + which, 0))
		get_tree().create_timer(0.5, false).timeout.connect(func():
			_sfx("log", to + Vector3(0, 0.05, 0), [piece], 2.0)
			live_touch(piece, 2.0))
	get_tree().create_timer(0.9, false).timeout.connect(_axe_rests)


func _stand_a_log() -> void:
	var whole := _prop("WoodWhole")
	whole.global_transform = Transform3D(Basis(), BLOCK + Vector3(0, 0.57, 0))
	_sfx("log", whole.global_position, [whole], -4.0)
	live_touch(whole, 1.0)


func _one_log(i: int, basket: Node3D) -> void:
	_stand_a_log()
	await _wait(0.7)
	if main.player.seated:
		main.release_player()
		cinema.bars(false)
	await _axe_up()
	_look(_head(father), 0.7)
	await voice.say("f_clear" if i == 0 else "f_clear2")
	if i == 0:
		await _shot("26aa_the_axe_is_up")
	while true: # he has to hear that you are out of the way. He can hear when you are not, too
		await _wait_event("scan", "SPACE     CLICK, WHEN YOU ARE OUT OF THE WAY")
		var d: Vector3 = main.player.global_position - BLOCK
		if Vector2(d.x, d.z).length() > 1.2 and main.player.global_position.distance_to(HE_CHOPS) > 1.1:
			break
		await _wait(0.4)
		await voice.say("f_notclear")
	await _wait(0.7)
	hum.stop()
	await _axe_down(i)
	await _wait(1.0)
	if i == 0:
		voice.say("f_planted")
	elif i == 1:
		hum.play()
	await _fetch(_prop("WoodPiece%d" % i), basket, i)
	if i == 1:
		await _wait(0.4)
		hum.stop()
		await _what_danny_says()


## Find it, pick it up, and into the basket.
func _fetch(piece: Node3D, basket: Node3D, n: int) -> void:
	may_use = true
	cinema.prompt("E     PICK IT UP")
	if bot:
		await _wait(0.6)
		await _bot_go(Vector3(piece.global_position.x - 0.55, 0, piece.global_position.z + 0.35))
		_look(piece.global_position + Vector3(0, 0.05, 0), 0.2)
		await _wait(0.6)
		if n == 0:
			await _shot("26b_a_piece_of_it")
		_press(KEY_E)
	var t := 0.0
	var told := 0
	while main.held != piece:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 7.0: # there
			t = 0.0
			told += 1
			live_touch(piece, 2.0)
			if bot:
				print("ERROR: the bot could not pick up the wood")
			if bot or told > 4:
				main.take(piece)
	cinema.prompt("E     PUT IT IN THE BASKET")
	live_touch(basket, 3.0)
	_seen.erase("basket")
	if bot:
		await _bot_go(BASKET + Vector3(-0.2, 0, 1.0))
		_look(BASKET + Vector3(0, 0.1, 0), 0.2)
		await _wait(0.5)
		_press(KEY_E)
	t = 0.0
	told = 0
	while not _seen.has("basket"):
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 7.0:
			t = 0.0
			told += 1
			live_touch(basket, 2.0)
			if bot:
				print("ERROR: the bot missed the basket")
			if bot or told > 5:
				_seen["basket"] = 1
	may_use = false
	cinema.prompt("")
	main.held = null
	main.live.set_held(null)
	piece.reparent(main.house, true)
	await _flies(piece, BASKET + Vector3(0.03 * n, 0.04 + 0.062 * n, 0.05 - 0.05 * n), 0.3, 0.05, Vector3(0, PI / 2 + 0.15 * n, 0))
	_sfx("log", piece.global_position, [piece, basket], -2.0)


func _what_danny_says() -> void:
	main.player.seated = true
	cinema.bars(true, 0.8)
	_face(father, main.player.global_position)
	father.watch = main.player.camera
	_axe_rests()
	_look(_head(father), 1.0)
	await voice.say("f_says")
	may_use = true
	await _wait_event("use", "E     SHAKE YOUR HEAD")
	may_use = false
	var yaw: float = main.player.rotation.y
	var tw := create_tween()
	for a in [0.22, -0.22, 0.16, 0.0]:
		tw.tween_property(main.player, "rotation:y", yaw + a, 0.24).set_trans(Tween.TRANS_SINE)
	await _wait(2.1)
	await _shot("26c_you_of_all_people")
	await voice.say("f_nod")
	await _wait(0.9)
	await voice.say("m_nice")
	await _wait(1.6)
	await voice.say("n_rest")
	father.watch = null
	_face(father, BLOCK)
	_axe_rests()
	cinema.bars(false)
	main.release_player()


## He gives you the axe to hold. Then he bends down, and has his back to you.
func _his_back(axe: Node3D, basket: Node3D) -> void:
	main.player.seated = true
	cinema.bars(true, 0.8)
	hum.stop()
	main.player.led_speed = 1.0
	main.player.led = PackedVector3Array([Vector3(0.62, 0, 7.42)])
	_look(_head(father), 0.8)
	father.watch = main.player.camera
	father.hold_at = {}
	_axe_low()
	await _walk(father, [Vector3(0.8, 0, 6.15), Vector3(0.1, 0, 6.72)], 0.7)
	_face(father, main.player.global_position)
	await _wait(0.4)
	father.quick = 0.8
	var at: Vector3 = main.player.camera.global_position + main.player.global_basis * Vector3(0.05, -0.34, -0.6)
	father.hold_at = {false: at + Vector3(0, -0.05, 0), true: at + Vector3(0.06, 0.24, -0.04)}
	voice.say("f_hold")
	_look(at + Vector3(0, 0.15, 0), 0.9)
	await _wait(2.4)
	may_use = true
	await _wait_event("use", "E     TAKE THE AXE")
	may_use = false
	_carried.erase(axe)
	_sfx("cloth", at, [axe], 2.0)
	main.player.hold_point.position = Vector3(0.17, -0.62, -0.5)
	main.take(axe)
	father.hold_at = {}
	father.quick = 1.0
	create_tween().tween_property(main.player.camera, "rotation:x", main.player.camera.rotation.x - 0.1, 0.3).set_trans(Tween.TRANS_BACK) # it is heavy
	await _wait(0.8)
	father.watch = null
	await _walk(father, [Vector3(-0.12, 0, 6.72)], 0.5)
	_face(father, BASKET + Vector3(-0.05, 0, -0.6))
	_look(father.global_position + Vector3(0.02, 1.12, -0.3), 1.0)
	father.life.act_out([{"t": 1.2, "lean": 1.9}, {"t": 0.8, "lean": 1.9, "r": BASKET + Vector3(0.12, 0.3, 0), "l": BASKET + Vector3(-0.12, 0.3, 0), "hit": ["log", -8.0, "r"]},
		{"t": 1.6, "lean": 1.9, "r": BASKET + Vector3(0.05, 0.28, 0.05), "l": BASKET + Vector3(-0.1, 0.26, 0), "hit": ["log", -9.0, "l"]}, {"t": 1.9, "lean": 1.9, "r": BASKET + Vector3(0.14, 0.26, 0.05), "hit": ["log", -9.0, "r"]},
		{"t": 14.0, "lean": 1.9}])
	_hush(0.15, 2.0)
	_dread(-14.0, 4.0)
	await _wait(1.6)
	voice.say("n_back")
	await _wait(2.0)
	await _shot("26d_his_back")
	await _wait(2.0)
	_zoom(56.0, 4.0)
	main.weather.thunder(0.6, 1)
	await _wait(0.5)
	await _shot("26da_nobody_would_have_seen")
	await _wait(2.1)
	voice.say("n_minute")
	await _wait(4.6)
	# he has not turned round once
	await voice.say("f_steady")
	_zoom(75.0, 1.0)
	_dread(-60.0, 2.0)
	_hush(0.0, 2.0)
	father.life.act_out([{"t": 0.9, "lean": 0.0, "r": "free", "l": "free"}])
	await _wait(0.9)
	_face(father, main.player.global_position)
	father.watch = main.player.camera
	father.hold_at = {true: at + Vector3(0, 0.05, -0.1)}
	_look(_head(father), 0.8)
	may_use = true
	await _wait_event("use", "E     GIVE IT BACK")
	may_use = false
	main.held = null
	main.live.set_held(null)
	axe.reparent(main.house, true)
	main.player.hold_point.position = Vector3(0.21, -0.19, -0.5)
	_sfx("cloth", at, [axe], 2.0)
	_carried[axe] = [father, "both hands"]
	father.hold_at = {}
	_axe_low()
	await _wait(0.9)


## The axe hangs from his hands.
func _axe_low() -> void:
	father.quick = 1.0
	father.life.act_out([{"t": 0.5, "lean": 0.0, "l": [father.chest, Vector3(-0.12, -0.42, -0.42)], "r": [father.chest, Vector3(0.18, -0.2, -0.44)]}, {"t": 60.0}])


## You take that side.
func _one_basket(basket: Node3D) -> void:
	_put_away("Axe")
	_carried.erase(_prop("Axe"))
	_sfx("chop", BLOCK + Vector3(0, 0.42, 0), _parts(["ChoppingBlock"]), -5.0) # it stays in the block
	father.watch = null
	father.hold_at = {}
	voice.say("f_side")
	await _wait(1.3)
	var pieces: Array[Node3D] = []
	for i in 3:
		var p := _prop("WoodPiece%d" % i)
		p.reparent(basket, true)
		pieces.append(p)
	_sfx("log", BASKET, [basket], 0.0)
	_walk(father, [Vector3(-0.75, 0, 5.6), Vector3(-1.72, 0, 4.6), Vector3(-1.72, 0, 2.0)], 0.62)
	main.player.led_speed = 0.62
	main.player.led = PackedVector3Array([Vector3(-1.0, 0, 6.7), Vector3(-2.25, 0, 5.3), Vector3(-2.35, 0, 2.9)])
	_look(Vector3(-1.9, 0.75, 3.6), 1.4)
	hum.play()
	var t := 0.0
	while t < 6.5: # between the two of you
		await get_tree().process_frame
		t += get_process_delta_time()
		var mid: Vector3 = (father.global_position + main.player.global_position) * 0.5
		var k := smoothstep(0.0, 1.0, minf(t / 1.2, 1.0))
		basket.global_position = basket.global_position.lerp(Vector3(mid.x, 0.42 + 0.02 * sin(t * 4.2), mid.z) - main.player.global_basis.z * 0.28, minf(1.0, get_process_delta_time() * 6.0 * k))
		basket.rotation.y = lerp_angle(basket.rotation.y, atan2(-(father.global_position.z - main.player.global_position.z), father.global_position.x - main.player.global_position.x), 0.08)
		father.hold_at = {false: basket.to_global(Vector3(0.285, 0.29, 0))}
		if t > 1.0:
			live_touch(basket, 0.13)
		if t > 3.0 and t - get_process_delta_time() <= 3.0:
			_shot("26e_one_basket")
			if not main.front_door.get_meta("open"):
				main.house.toggle_door(main.front_door)
	await cinema.black(1.0, 0.8)
	hum.stop()
	for p in pieces:
		p.reparent(main.house, true)
	if main.front_door.get_meta("open"):
		main.house.toggle_door(main.front_door)
