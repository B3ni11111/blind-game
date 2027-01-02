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
const LOGS := [Vector3(2.32, 0.515, 6.4), Vector3(2.36, 0.515, 6.6), Vector3(2.54, 0.515, 6.42)] # on what is left of the tree


func _the_wood() -> void:
	var axe := _prop("Axe")
	var basket := _prop("WoodBasket")
	basket.global_position = BASKET
	main.weather.reach = 22.0
	danny.foot_sound = "step_soft"
	main.place_player(Vector3(0.75, 0.05, 8.25), BLOCK, true)
	_put(father, HE_CHOPS, BLOCK)
	father.life.hold = true
	for i in 3:
		_prop("WoodWhole%d" % i).global_transform = Transform3D(Basis(Vector3.UP, i), LOGS[i])
	_prop("WoodWhole3").global_transform = Transform3D(Basis(), ON_THE_BLOCK)
	axe.global_transform = father.global_transform * AXE_RESTS
	father.hold(axe, true, {"local": AXE_RESTS, "at_once": true})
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
	await _axe_up()
	await _axe_down(-1, _prop("WoodWhole3"))
	await _wait(0.22)
	await _shot("26_the_axe")
	_hush(0.0, 3.0)
	await _wait(0.3)
	await _wait(1.4)
	for i in 3:
		if from == "back" and i < 2: # (tests)
			_prop("WoodPiece%d" % i).global_transform = _in_the_basket(i)
			_prop("WoodWhole%d" % i).global_position.y = -30.0
			continue
		await _one_log(i, basket)
	await _his_back(axe, basket)
	await _one_basket(basket)
	await cinema.black(1.0, 1.0)
	father.life.hold = false


# The axe, as he sees it: where its lower end is, which way the handle points, where the blade looks.
# Both his hands are on it, and go where it goes (held.gd, "lead").
const ON_THE_BLOCK := Vector3(1.5, 0.57, 7.0)
var AXE_RESTS := _axe_is(Vector3(-0.2, 0.78, -0.46), Vector3(0.66, 0.7, -0.08), Vector3(0, -0.2, -1))
var AXE_LOW := _axe_is(Vector3(-0.27, 0.8, -0.44), Vector3(1.0, 0.1, -0.05), Vector3(0, -1, -0.2))
var _axe_tw: Tween


static func _axe_is(low: Vector3, up: Vector3, blade: Vector3) -> Transform3D:
	var y := up.normalized()
	var x := (blade - y * blade.dot(y)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), low)


## From behind his head (0), over it, and down into the wood (1).
static func _axe_swung(k: float) -> Transform3D:
	var from := Vector3(-0.04, 1.8, -0.32) # (the handle is over his head, not in it)
	var over := Vector3(-0.02, 1.82, -0.95)
	var to := Vector3(-0.02, 0.7, -0.36)
	var a := lerpf(-1.05, 1.68, k)
	return _axe_is(from * (1.0 - k) * (1.0 - k) + over * 2.0 * k * (1.0 - k) + to * k * k, Vector3(0, cos(a), -sin(a)), Vector3(0, -sin(a), -cos(a)))


func _axe_in_hand() -> Node3D:
	var axe := _prop("Axe")
	return axe.get_meta("holder") if axe.has_meta("holder") else null


## It goes there, in `seconds`; `slide`, `low`: how far up the handle his hands are.
func _axe_to(there: Transform3D, seconds: float, slide := 0.62, low := 0.1) -> void:
	var it := _axe_in_hand()
	if it == null or it.how.kind != "lead":
		return
	if _axe_tw:
		_axe_tw.kill()
	var was: Transform3D = it.local
	var hands: Array = it.how.hands.duplicate()
	it.how.hands = hands
	var high: float = hands[0].y
	var deep: float = hands[1].y
	_axe_tw = create_tween()
	_axe_tw.tween_method(func(k: float):
		it.local = was.interpolate_with(there, k)
		hands[0] = Vector3(0, lerpf(high, slide, k), 0)
		hands[1] = Vector3(0, lerpf(deep, low, k), 0), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


func _axe_rests() -> void:
	_axe_to(AXE_RESTS, 0.9)
	father.life.act_out([{"t": 0.9, "lean": 0.0, "begin": ["cloth", 0.0, "seat"]}, {"t": 60.0}])


func _axe_up() -> void:
	_axe_to(_axe_swung(0.0), 1.05, 0.3)
	father.life.act_out([{"t": 1.0, "lean": -0.35, "begin": ["cloth", 0.0, "seat"]}, {"t": 60.0, "lean": -0.35}])
	await _wait(1.15)


## It comes down. (which: the piece that flies off, -1 none. whole: what it hits)
func _axe_down(which: int, whole: Node3D) -> void:
	var it := _axe_in_hand()
	_axe_tw.kill()
	_axe_tw = create_tween()
	_axe_tw.tween_method(func(k: float):
		it.local = _axe_swung(k)
		it.how.hands[0] = Vector3(0, lerpf(0.3, 0.22, k), 0), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	father.life.act_out([{"t": 0.32, "lean": 1.5}, {"t": 60.0, "lean": 1.5}])
	await _axe_tw.finished
	cinema.black(0.0, 0.02)
	_sfx("chop", BLOCK + Vector3(0, 0.55, 0), _parts(["ChoppingBlock"]) + [_prop("Axe")], 0.0)
	main.scanner.scan(BLOCK + Vector3(0, 0.66, 0), 9.0, 0.9) # (the whole yard hears it, and so it is there)
	main._shock = 0.45
	if which == 0:
		get_tree().create_timer(0.12, false).timeout.connect(_shot.bind("26ab_and_down"))
	whole.global_position = Vector3(0, -30, 0)
	# two halves: his falls at his feet, and yours flies
	_falls("WoodPiece%d" % (which + 4), Vector3(1.86, 0.005, 6.62), 0.1)
	if which >= 0: # (not under the car: nobody reaches it there)
		_falls("WoodPiece%d" % which, [Vector3(0.3, 0.005, 9.05), Vector3(1.22, 0.005, 8.5), Vector3(1.12, 0.005, 6.5)][which], 0.35)
	get_tree().create_timer(0.8, false).timeout.connect(_axe_rests)


## Half a log: through the air, and down. It rocks on its round side until it lies still.
func _falls(name: String, to: Vector3, high: float) -> void:
	var piece := _prop(name)
	var from_here: Vector3 = BLOCK + Vector3(0, 0.5, 0)
	piece.global_position = from_here
	piece.rotation = Vector3(PI / 2, 0, 0)
	var yaw := atan2(to.x - from_here.x, to.z - from_here.z) + 0.9
	await _flies(piece, to, high, Vector3(0, yaw, 0))
	_sfx("log", to + Vector3(0, 0.05, 0), [piece], 2.0)
	var tw := create_tween()
	for k in 5:
		tw.tween_property(piece, "rotation:z", 0.3 * pow(-0.62, k), 0.13 + 0.015 * k).set_trans(Tween.TRANS_SINE)
	tw.tween_property(piece, "rotation:z", 0.0, 0.12)
	for k in 3:
		await _wait(0.27)
		if piece.has_meta("holder") or main.held == piece:
			return
		_sfx("bump", to + Vector3(0, 0.05, 0), [piece], -4.0 - 5.0 * k)


func _in_the_basket(n: int, basket := BASKET) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI / 2 + 0.12 * (n % 3) - 0.1), basket + Vector3(0.01 * n - 0.03, 0.025 + 0.064 * (n / 3), 0.1 - 0.1 * (n % 3)))


## The axe stands on its head at his right, like a stick to lean on: he has a hand free.
func _axe_aside() -> void:
	var axe := _prop("Axe")
	if _axe_tw:
		_axe_tw.kill()
	father.hold(axe, true, {"kind": "bar", "at": Vector3(0, 0.07, 0), "along": Vector3.DOWN, "edge": Vector3.RIGHT, "r": 0.017})
	var to: Array = father.with(axe, true, father.global_transform.orthonormalized() * Transform3D(Basis(Vector3.FORWARD, Vector3.DOWN, Vector3.LEFT), Vector3(0.4, 0.81, -0.2)))
	to[1]["t"] = 0.6
	father.hold_at[true] = to
	father.life.act_out([{"t": 0.6, "lean": 0.0, "hit": ["bump", -8.0, "floor"]}, {"t": 60.0}])
	await _wait(0.65)


## ...and into both his hands again.
func _axe_again() -> void:
	father.hold_at = {}
	var it: Node3D = father.hold(_prop("Axe"), true, {"t": 0.5})
	it.how.hands = [Vector3(0, 0.62, 0), Vector3(0, 0.1, 0)]
	_axe_to(AXE_RESTS, 0.7)
	await _wait(0.5)


## The next one, from the pile at his left, up on the block.
func _stand_a_log(i: int) -> void:
	var whole := _prop("WoodWhole%d" % i)
	await _axe_aside()
	_face(father, LOGS[i])
	await _wait(0.45)
	await _takes(father, whole, false, 0.8)
	_sfx("log", whole.global_position, [], -14.0)
	_face(father, BLOCK)
	await _wait(0.4)
	await _lays(father, whole, Transform3D(Basis(), ON_THE_BLOCK), 0.9)
	_sfx("log", whole.global_position, [whole], -4.0)
	await _axe_again()


## His own half: he need not see it, it lies where it fell. Into the basket with it, from where he stands.
## (And so you know where the basket is.)
func _his_half(n: int) -> void:
	var piece := _prop("WoodPiece%d" % n)
	await _axe_aside()
	_face(father, piece.global_position)
	await _wait(0.4)
	await _takes(father, piece, false, 0.85)
	_sfx("log", piece.global_position, [], -14.0)
	_face(father, BASKET)
	father.hold_at[false] = [[father.chest, Vector3(-0.3, -0.5, -0.1)], {"t": 0.5}]
	await _wait(0.75)
	father.hold_at[false] = [father.global_position + (BASKET - father.global_position).normalized() * 0.62 + Vector3(0, 1.1, 0), {"t": 0.26, "hard": 1.6}]
	await _wait(0.24)
	father.let_go(piece)
	father.hold_at.erase(false)
	var to := _in_the_basket(n)
	await _flies(piece, to.origin, 0.45, to.basis.get_euler())
	_sfx("log", piece.global_position, [piece, _prop("WoodBasket")], 0.0)
	_face(father, BLOCK)
	await _wait(0.3)
	await _axe_again()


func _one_log(i: int, basket: Node3D) -> void:
	if i == 0:
		await _his_half(3)
	if main.player.seated:
		main.release_player()
		cinema.bars(false)
	await _stand_a_log(i)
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
	await _axe_down(i, _prop("WoodWhole%d" % i))
	await _wait(1.0)
	if i == 0:
		voice.say("f_planted")
	elif i == 1:
		hum.play()
	get_tree().create_timer(0.9, false).timeout.connect(_his_half.bind(i + 4))
	await _fetch(_prop("WoodPiece%d" % i), basket, i)
	await _until(func(): return father.in_hand(false) == null and father.hold_at.is_empty(), 8.0) # (his is in the basket, too)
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
		if t > 7.0: # (a click finds it)
			t = 0.0
			told += 1
			cinema.prompt("SPACE     CLICK" if told % 2 == 1 else "E     PICK IT UP")
			if bot:
				print("ERROR: the bot could not pick up the wood")
			if bot or told > 4:
				main.take(piece)
	await _until(func(): return main.you.has_thing(piece), 2.5)
	cinema.prompt("E     PUT IT IN THE BASKET")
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
			cinema.prompt("SPACE     CLICK" if told % 2 == 1 else "E     PUT IT IN THE BASKET")
			if bot:
				print("ERROR: the bot missed the basket")
			if bot or told > 5:
				_seen["basket"] = 1
	may_use = false
	cinema.prompt("")
	await _you_lay(piece, _in_the_basket(n))
	await _wait(0.12)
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
	await _wait(1.55)
	await _shot("26c_you_of_all_people")
	await voice.say("f_nod")
	await _wait(0.75)
	await voice.say("m_nice")
	await _wait(1.2)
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
	_axe_to(AXE_LOW, 0.8)
	father.life.act_out([{"t": 0.5, "lean": 0.0}, {"t": 60.0}])
	await _walk(father, [Vector3(0.8, 0, 6.15), Vector3(0.1, 0, 6.72)], 0.7)
	_face(father, main.player.global_position)
	await _wait(0.5)
	# he holds it out to you, the handle first
	var at: Vector3 = main.player.camera.global_position + main.player.global_basis * Vector3(0.05, -0.34, -0.6)
	var me: Transform3D = father.global_transform.orthonormalized().affine_inverse()
	_axe_to(me * Transform3D(_axe_is(Vector3.ZERO, Vector3(0, 1, 0), main.player.global_basis.x).basis, at + Vector3(0, -0.42, 0)), 1.0, 0.68, 0.56) # (all the rest of the handle is for you)
	voice.say("f_hold")
	_look(at + Vector3(0, 0.15, 0), 0.9)
	await _wait(1.75)
	may_use = true
	await _wait_event("use", "E     TAKE THE AXE")
	may_use = false
	_sfx("cloth", at, [axe], 2.0)
	main.take(axe, {"t": 0.6, "hands": [Vector3(0, 0.3, 0), Vector3(0, 0.06, 0)], "local": Transform3D(_axe_is(Vector3.ZERO, Vector3(0.62, 0.72, -0.3), Vector3(0.6, -0.4, -0.5)).basis, Vector3(-0.23, 0.48, -0.24))})
	create_tween().tween_property(main.player.camera, "rotation:x", main.player.camera.rotation.x - 0.1, 0.3).set_trans(Tween.TRANS_BACK) # it is heavy
	await _wait(0.8)
	father.watch = null
	await _walk(father, [Vector3(-0.12, 0, 6.72)], 0.5)
	_face(father, BASKET + Vector3(-0.05, 0, -0.6))
	_look(father.global_position + Vector3(0.02, 1.12, -0.3), 1.0)
	# (he puts it straight, piece by piece: it has to go through the door)
	father.life.act_out([{"t": 1.2, "lean": 1.3}, {"t": 0.8, "lean": 1.5, "r": BASKET + Vector3(0.12, 0.3, 0), "l": BASKET + Vector3(-0.12, 0.3, 0), "hit": ["log", -8.0, "r"]},
		{"t": 1.6, "lean": 1.5, "r": BASKET + Vector3(0.05, 0.24, 0.05), "l": BASKET + Vector3(-0.1, 0.26, 0), "hit": ["log", -9.0, "l"]}, {"t": 1.9, "lean": 1.5, "r": BASKET + Vector3(0.14, 0.24, 0.05), "hit": ["log", -9.0, "r"]},
		{"t": 14.0, "lean": 1.5}])
	_hush(0.15, 2.0)
	_dread(-14.0, 4.0)
	await _wait(1.2)
	voice.say("n_back")
	await _wait(2.0)
	await _shot("26d_his_back")
	await _wait(1.5)
	_zoom(56.0, 4.0)
	main.weather.thunder(0.6, 1)
	await _wait(0.5)
	await _shot("26da_nobody_would_have_seen")
	may_use = true
	var asked := int(_seen.get("use", 0))
	await _wait_event("use", "E     LIFT IT", 99.0, Callable(), 5.5) # (or do not)
	may_use = false
	if int(_seen.get("use", 0)) > asked:
		await _you_lift_it(axe)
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
	await _wait(0.3)
	father.hold_at = {true: [at + Vector3(0, 0.05, 0) + (father.global_position - main.player.global_position).normalized() * 0.16, {"grip": "open", "tip": father.arms.palm(true), "palm": Vector3.UP, "t": 0.7}]}
	_look(_head(father), 0.8)
	may_use = true
	await _wait_event("use", "E     GIVE IT BACK")
	may_use = false
	await _takes(father, axe, true, 0.45, {"kind": "bar", "at": Vector3(0, 0.6, 0), "along": Vector3.UP, "edge": Vector3.RIGHT})
	_sfx("cloth", axe.global_position, [], 2.0)
	await _wait(0.5)


## Nobody would have seen it. But he has heard your sleeves, and his hands stop. He does not even turn round.
func _you_lift_it(axe: Node3D) -> void:
	if not axe.has_meta("holder"):
		return
	var it = axe.get_meta("holder")
	var low: Transform3D = it.local
	var high := _axe_is(Vector3(-0.17, 0.66, -0.28), Vector3(0.4, 0.78, -0.42), Vector3(-1.0, 0.2, -0.5)) # (so that you have the blade before you, over his back)
	var goes := func(from: Transform3D, to: Transform3D, seconds: float):
		_sfx("cloth", main.player.camera.global_position + Vector3(0, -0.3, 0), [axe], 3.0)
		create_tween().tween_method(func(k: float): it.local = from.interpolate_with(to, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	goes.call(low, high, 1.2)
	_hush(0.92, 0.9)
	await _wait(0.45)
	father.life.act_out([{"t": 30.0, "lean": 1.5}])
	await _wait(1.6)
	await _shot("26db_up")
	await voice.say("f_heavy")
	_hush(0.15, 2.0)
	await _wait(0.5)
	goes.call(high, low, 1.0)
	await _wait(0.9)
	father.life.act_out([{"t": 0.9, "lean": 1.5, "r": BASKET + Vector3(0.12, 0.26, 0.03), "hit": ["log", -9.0, "r"]}, {"t": 30.0, "lean": 1.5}])
	await _wait(0.8)
	await voice.say("n_lifted")
	await _wait(0.4)


## He lets the block have it, with one hand. It stays there until somebody needs it.
func _into_the_block(axe: Node3D) -> void:
	father.watch = null
	await _walk(father, [Vector3(0.86, 0, 6.62)], 0.75)
	_face(father, BLOCK)
	await _wait(0.4)
	var toward: Vector3 = ((BLOCK - father.global_position) * Vector3(1, 0, 1)).normalized()
	var up := (toward.rotated(Vector3.UP, 0.6) - Vector3(0, 0.36, 0)).normalized() # (the handle comes past him on his right, not through him)
	var stuck := _axe_is(BLOCK + Vector3(0, 0.525, 0) - up * 0.745, up, Vector3.DOWN)
	var high := (toward * 0.35 + Vector3.UP).normalized()
	var to: Array = father.with(axe, true, _axe_is(father.global_position + toward * 0.3 + Vector3(0, 1.2, 0), high, toward))
	to[1]["t"] = 0.55
	father.hold_at = {true: to}
	await _wait(0.6)
	to = father.with(axe, true, stuck)
	to[1]["t"] = 0.2
	to[1]["hard"] = 5.0
	father.hold_at = {true: to}
	await _wait(0.19)
	father.let_go(axe, stuck)
	_sfx("chop", BLOCK + Vector3(0, 0.42, 0), _parts(["ChoppingBlock"]) + [axe], -5.0)
	await _wait(0.25)
	father.hold_at = {}


## Danny opens the door, and gets out of the way of it.
func _he_lets_you_in() -> void:
	if not main.front_door.get_meta("open"):
		await _opens(danny, main.front_door, false)
	await _walk(danny, [Vector3(-0.8, 0, 2.2)], 1.2)
	_face(danny, Vector3(-1.9, 0, 3.3))


## You take that side. Down to it, both of you, and up with it between you.
func _one_basket(basket: Node3D) -> void:
	await _into_the_block(_prop("Axe"))
	voice.say("f_side")
	_put(danny, Vector3(-1.42, 0, 2.5), Vector3(-1.9, 0, 3.1)) # (he has been listening behind the door)
	var pieces: Array[Node3D] = []
	for i in 8:
		var p := _prop("WoodPiece%d" % i)
		if p.global_position.y > -5.0:
			p.reparent(basket, true)
			pieces.append(p)
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(-0.2, 0, 7.2), Vector3(-0.92, 0, 6.62)])
	_look(BASKET + Vector3(0, 0.3, 0), 1.2)
	await _walk(father, [Vector3(0.3, 0, 6.1), Vector3(0.22, 0, 6.06)], 0.75)
	_face(father, Vector3(-0.35, 0, 5.2))
	await _until(func(): return main.player.led.is_empty(), 4.0)
	var pl: Node3D = main.player
	var far := 0.285 + 0.02
	father.hold_at = {false: [[basket, Vector3(far, 0.31, 0)], {"grip": 0.012, "tip": father.arms.fist(false, 0.012), "aim": Vector3.DOWN, "t": 0.7}]}
	var mine := [[basket, Vector3(-far, 0.31, 0)], {"grip": 0.012, "tip": main.you.arms.fist(true, 0.012), "aim": Vector3.DOWN, "palm": pl.global_basis.x * -1.0, "t": 0.7}]
	main.you.hold_at = {true: mine}
	_look(BASKET + Vector3(-0.2, 0.25, 0), 0.6)
	await _wait(0.85)
	mine[1]["stay"] = true # (up with it, and you too)
	mine[1]["glue"] = true
	_sfx("log", BASKET, [basket], 0.0)
	live_touch(basket, 0.4)
	hum.play()
	_walk(father, [Vector3(-0.35, 0, 5.4), Vector3(-1.66, 0, 4.5), Vector3(-1.66, 0, 3.5)], 0.62) # (two do not fit through a door side by side: that is in the black)
	pl.led_speed = 0.62
	pl.led = PackedVector3Array([Vector3(-1.25, 0, 5.75), Vector3(-2.3, 0, 4.8), Vector3(-2.3, 0, 3.6)])
	_look(Vector3(-1.9, 0.75, 3.6), 1.4)
	var t := 0.0
	var opens := false
	var shown := false
	while t < 5.9: # between the two of you
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		live_touch(basket, 0.13)
		var mid: Vector3 = (father.global_position + pl.global_position) * 0.5
		var there := Vector3(mid.x, 0.41 + 0.016 * sin(t * 4.2), mid.z) - pl.global_basis.z * 0.16
		basket.global_position = basket.global_position.lerp(there, 1.0 - exp(-dt * 7.0 * smoothstep(0.0, 0.9, t)))
		var between: Vector3 = father.global_position - pl.global_position
		basket.rotation.y = lerp_angle(basket.rotation.y, atan2(-between.z, between.x), 1.0 - exp(-dt * 5.0 * smoothstep(0.0, 0.9, t)))
		if t > 2.2 and not opens:
			opens = true
			_he_lets_you_in()
		if t > 3.0 and not shown:
			shown = true
			_shot("26e_one_basket")
	await cinema.black(1.0, 0.8)
	hum.stop()
	father.hold_at = {}
	for p in pieces:
		p.reparent(main.house, true)
	if main.front_door.get_meta("open"):
		main.house.toggle_door(main.front_door)
