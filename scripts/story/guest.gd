extends "res://scripts/story/school.gd"

# --- 2. The guest -------------------------------------------------------------
# Who wants what:
#   Danny       has sat on that swing in the rain for an hour. He has found somebody who can walk in
#               the dark, he has not asked his sister, and he has not told you.
#   Ruth        has a towel for whoever comes in wet. Then she hears who it is, and why.
#   the father  is the best of hosts. He wants your shoes, he wants the door locked, and he wants to
#               know at any moment who is where. A house that is quiet tells him that.
#   you         have never been asked to stay the night before.

const Outside := preload("res://scripts/house_outside.gd")


var _swing_k := 0.0        # how hard he swings (0..1)
var _on_swing := false


func _the_guest() -> void:
	main.scanner.clear()
	if from in ["door", "stairs"]: # (tests)
		main.player.global_position = Vector3(-2.0, 0.05, 2.1)
		danny.foot_sound = "step_wet"
		if from == "door":
			main.place_player(Vector3(-2.0, 0.05, 2.1), Vector3(-1.2, 0, 1.0), true)
			_put(danny, Vector3(-1.2, 0, 1.2), Vector3(-2.0, 0, 2.1))
			cinema.black(0.0, 0.5)
			await _come_in()
			await _shoes_off()
			await cinema.black(1.0, 1.0)
		await _the_stairs()
		await _the_nails()
		await cinema.black(1.0, 1.4)
		return
	main.place_player(Vector3(-2.0, 0.05, 12.7), Vector3(-2.0, 0, 5.0), true)
	_put(danny, Outside.SWING - Vector3(0, Outside.ROPE + 0.4, 0), Vector3(20, 0, 9.2), "swing")
	danny.foot_sound = "step_out"
	_on_swing = true
	_swing_k = 1.0
	main.weather.reach = 0.0
	if not main.front_door.get_meta("open"): # (he has run out, and left it open)
		main.house.toggle_door(main.front_door)
	await cinema.card("TWENTY PAST FIVE", "THE GUEST", 1.8)
	cinema.bars(true, 0.1)
	_hush(0.0, 4.0) # first you only hear it
	await cinema.black(0.0, 0.5)
	await _wait(1.6)
	create_tween().tween_property(main.weather, "reach", 22.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.85)
	voice.say("n_rain") # and then it draws, from your feet outward: the path, the car, the tree, the house
	await _wait(8.0)
	await _shot("10_the_rain_draws")
	main.release_player()
	cinema.bars(false)
	cinema.prompt("W A S D     WALK TO THE HOUSE")
	if bot:
		await _bot_go(Vector3(-2.0, 0, 9.6))
	await _until(func(): return main.player.global_position.z < 10.4, 45.0)
	cinema.prompt("")
	# he has heard you. He jumps off, and runs to you
	await _look(danny.global_position + Vector3(0, 1.0, 0), 0.8)
	await _shot("11_danny_on_the_swing")
	_on_swing = false
	danny.hold_at = {}
	danny.become("", 0.35)
	create_tween().tween_property(danny, "rotation:x", 0.0, 0.3)
	danny.watch = main.player.camera
	await danny.hop(Vector3(-4.45, 0, 9.2), 0.16)
	_sfx("step_out", danny.global_position, [], 5.0)
	await _wait(0.2)
	var here: Vector3 = main.player.global_position
	await _walk(danny, [Vector3(-4.0, 0, here.z - 0.8), Vector3(here.x - 0.75, 0, here.z - 0.75)], 2.3)
	_face(danny, here)
	_look(_head(danny), 0.6)
	await voice.say("d_came")
	await _shot("12_you_came")
	await _in_the_garden()
	_face(danny, Vector3(-1.8, 0, 3.0))
	await _wait(0.3)
	if not main.front_door.get_meta("open"):
		await _opens(danny, main.front_door)
	cinema.prompt("GO IN")
	await _wait(0.4)
	_walk(danny, [Vector3(-1.75, 0, 2.6), Vector3(-1.2, 0, 1.2)], 1.2)
	if bot:
		await _bot_go(Vector3(-2.0, 0, 5.0))
		await _wait(0.6)
		await _shot("13_the_open_door")
		await _bot_go(Vector3(-2.0, 0, 2.0))
	await _until(func(): return main.player.global_position.z < 2.4, 60.0)
	cinema.prompt("")
	main.house.toggle_door(main.front_door)
	main.player.seated = true
	cinema.bars(true, 0.8)
	danny.foot_sound = "step_wet"
	await _come_in()
	await _shoes_off()
	await cinema.black(1.0, 1.0)
	await _the_stairs()
	await _the_nails()
	await cinema.black(1.0, 1.4)


## The empty swing goes on for a while. (Every frame.)
func _swings(delta: float) -> void:
	var hang: Node3D = main.house.find_child("Swing", true, false) if _hang == null else _hang
	_hang = hang
	if not _on_swing:
		_swing_k = move_toward(_swing_k, 0.0, delta * 0.12)
	if _swing_k <= 0.0:
		return
	var before := hang.rotation.z
	_swing_t += delta
	hang.rotation.z = 0.2 * _swing_k * sin(_swing_t * 2.15)
	if signf(before) != signf(hang.rotation.z) and main.weather.outside > 0.2: # it creaks as it goes through the middle
		_sfx("swing", hang.global_position, hang.get_children(), linear_to_db(maxf(_swing_k, 0.05)) - 6.0)
	if _on_swing:
		danny.global_position = hang.to_global(Vector3(0, -Outside.ROPE - 0.42, 0))
		danny.rotation.x = -hang.rotation.z
		for right in [true, false]: # (he faces along x: his right hand is on the rope further from the house)
			danny.hold_at[right] = hang.to_global(Vector3(0.0, 0.78 - Outside.ROPE, 0.22 if right else -0.22))


var _hang: Node3D = null
var _swing_t := 0.0


# --- 3. Hide and Seek ---------------------------------------------------------

func _hide_and_seek() -> void:
	main.scanner.clear()
	main.place_player(Vector3(-0.85, 0.05, 2.0), Vector3(-1.4, 0, 0.9), true)
	_put(danny, Vector3(-1.45, 0, 1.0), Vector3(-0.85, 0, 2.0))
	_put(father, Vector3(11.4, 0, -1.0), Vector3(11.4, 0, -2.4)) # he cooks, and hums
	_drip_danny.on = true
	_hush(0.0, 2.5)
	hum.play()
	await cinema.card("TEN PAST SIX", "HIDE AND SEEK", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.6)
	await _wait(1.2) # he hums in the kitchen: it is a good day after all
	_face(danny, main.player.global_position)
	cinema.bars(false)
	await _look(_head(danny))
	await voice.say("d_thing")
	danny.step_scale = 0.0 # he creeps: nothing to hear, nothing to see
	await _walk(danny, [Vector3(-0.2, 0, 1.1), Vector3(0.45, 0, 0.5)], 1.0)
	danny.step_scale = 1.0
	_face(danny, main.player.global_position)
	main.scanner.clear()
	await _wait_event("scan", "SPACE     CLICK, AND FIND HIM")
	var facing := func() -> bool:
		var to: Vector3 = (_head(danny) - main.player.camera.global_position).normalized()
		return to.dot(-main.player.camera.global_transform.basis.z) > 0.965
	if bot:
		_look(_head(danny))
	await _until(facing, 9.0)
	await _wait(0.5)
	await _shot("13_found_danny")
	await voice.say("d_hide")
	main.release_player()
	may_use = true
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(2.75, 0, -1.6)], 1.3)
	cinema.prompt("W A S D     WALK")
	var knock := func():
		if danny.nav_path.is_empty(): # he knocks on it: if you can hear it, you can see it
			_face(danny, Vector3(3.2, 0, -2.65))
			await _wait(0.4)
			_raps(danny, 3, Vector3(3.1, 1.1, -2.345), "knock", _parts(["Wardrobe"]), -5.0)
	var from: Vector3 = main.player.global_position
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if from.distance_to(main.player.global_position) > 0.5 and not _seen.has("hide"):
			cinema.prompt("E     HIDE IN THE WARDROBE"))
	await _wait_event("hide", "", 4.0, knock)
	may_leave_hide = false
	_the_tally()
	# Danny goes to count against the far wall
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(0.3, 0, 1.0), Vector3(-0.6, 0, 2.2)], 1.3)
	await _wait(2.25)
	voice.say("d_count")
	await _wait(4.2)
	if bot and self.from == "click": # (a test)
		get_tree().create_timer(9.0, false).timeout.connect(func(): _press(KEY_SPACE))
	_hush(0.92, 4.0)
	_dread(-17.0, 4.0)
	await _wait(1.35)
	hum.stop()
	_seen.erase("scan") # (from now on he hears you)
	await _wait(1.4)
	# the counting stops: his father is standing in the doorway. Danny does not have to be told
	await _walk(father, [Vector3(10.4, 0, -0.2), Vector3(6.6, 0, 0), Vector3(4.55, 0, -0.1)], 0.95)
	await _wait(0.9)
	danny.watch = null
	_drip_danny.on = false
	# (he comes in, and Danny is out behind his back)
	_walk(danny, [Vector3(1.6, 0, 1.3), Vector3(3.1, 0, 0.8), Vector3(3.95, 0, 0.22), Vector3(5.3, 0, 0.03), Vector3(9.0, 0, 0.1), Vector3(11.0, 0, -0.6)], 1.7)
	await _wait(0.9)
	_dread(-14.0, 3.0)
	var straight := _seen.has("scan")
	if straight: # you clicked: he stands, and turns his head to it. Then he does not look anywhere else
		_face(father, Vector3(3.45, 0, -2.65))
		await _wait(1.5)
		await _walk(father, [Vector3(3.6, 0, -0.35), Vector3(3.4, 0, -1.62)], 0.85)
	else:
		await _walk(father, [Vector3(3.6, 0, -0.35), Vector3(3.05, 0, -0.65), Vector3(3.4, 0, -1.62)], 0.62)
	_face(father, Vector3(3.45, 0, -2.65))
	father.act = "still"
	_breathe(Vector2(3.6, 4.6), 1.0)
	_look(_head(father), 1.2)
	await _wait(0.85)
	await _shot("15_outside_the_wardrobe")
	await _wait(1.2 if straight else 2.4)
	var clicked := _seen.has("scan")
	_sting("sting_soft", -3.0)
	if clicked:
		await voice.say("f_noise")
		await _wait(0.9)
	await voice.say("f_found")
	_breathe()
	_dread(-60.0, 1.5)
	await cinema.black(1.0, 0.9)
	await _wait(0.5)
	await voice.say("n_heardme" if clicked else "n_nosound") # (what a click costs, once before the night)
	_away(danny)
	main.force_out_of_hiding()


## On the way to the door he tells you what there is, the way you would show somebody round a museum.
func _in_the_garden() -> void:
	# the wind moves a chain
	main.law.happen("keys_jingle", Vector3(-6.4, 0.05, 11.9), {"db": 3.0, "pitch": 0.45, "parts": main.house.find_children("ChainLink*", "StaticBody3D", true, false)})
	await _wait(0.4)
	_look(Vector3(-6.8, 0.2, 11.9), 0.8)
	danny.watch = null
	await _wait(0.75)
	await _shot("12b_a_chain")
	await voice.say("d_dog")
	await _wait(0.5)
	cinema.prompt("GO WITH HIM")
	var stops := [Vector3(-1.35, 0, 8.7), Vector3(-1.75, 0, 6.4), Vector3(-1.95, 0, 3.55)]
	await _walk(danny, [stops[0]], 1.15)
	_face(danny, Vector3(2.5, 0, 9.6))
	if bot:
		await _bot_go(Vector3(-2.1, 0, 9.0))
	await _until(func(): return main.player.global_position.distance_to(danny.global_position) < 1.7, 14.0)
	voice.say("d_car")
	_look(Vector3(2.2, 0.8, 9.4), 0.9)
	await _wait(1.2)
	await _shot("12c_moms_car")
	await _wait(0.85)
	await _the_puddle()
	_walk(danny, [stops[1]], 1.15)
	if bot:
		await _bot_go(Vector3(-2.1, 0, 7.6))
	await _until(func(): return main.player.global_position.z < 8.1, 14.0)
	# he goes round it, without looking. You would not have noticed, if it had not been so quiet
	_look(Vector3(-4.7, 0.0, 7.2), 1.1)
	voice.say("n_quiet")
	await _wait(1.8)
	await _shot("12d_a_quiet_place")
	_walk(danny, [stops[2]], 1.3)
	await _until(func(): return danny.nav_path.is_empty(), 9.0)


## Ruth has a towel for whoever comes in wet. Then she hears who it is.
func _come_in() -> void:
	ruth.foot_sound = "step_soft"
	_put(ruth, Vector3(5.8, 0, 0.1), Vector3(0, 0, 1))
	var towel := _prop("Towel")
	towel.global_position = ruth.global_position + Vector3(0, 0.8, 0)
	ruth.hold(towel, true, {"at_once": true})
	_put(father, Vector3(12.9, 0, 0.9), Vector3(13.6, 0, 0.9)) # he is cooking, and humming
	_drip_danny.on = true
	hum.play()
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(-2.35, 0, 1.25)])
	_walk(danny, [Vector3(-1.86, 0, 0.94)], 1.0)
	_look(Vector3(3.9, 1.0, 0.2), 1.2)
	await _walk(ruth, [Vector3(4.2, 0, 0.1), Vector3(0.2, 0, 0.8), Vector3(-1.42, 0, 1.02)], 1.4)
	_face(danny, ruth.global_position)
	_face(ruth, danny.global_position)
	_look(_head(ruth), 0.7)
	# over his head with it, and he is rubbed dry, whether he likes it or not
	voice.say("r_soaked")
	await _wait(0.3)
	await _lays(ruth, towel, danny.head.global_transform * Vector3(0, 0.21, 0.04), 0.55)
	_sfx("cloth", danny.head.global_position + Vector3(0, 0.15, 0), [towel], 5.0)
	danny.hold(towel, true, {"kind": "back", "on": danny.head, "up": 0.192, "off": 0.045, "tilt": 0.0})
	var worn: Node3D = towel.get_meta("holder")
	ruth.life.act_out([{"t": 0.35, "r": [danny.head, Vector3(0.108, 0.1, 0.0)], "l": [danny.head, Vector3(-0.108, 0.1, 0.0)]}]
		+ range(5).map(func(i): return {"t": 0.34, "r": [danny.head, Vector3(0.108, 0.07 + 0.06 * (i % 2), -0.03 + 0.05 * (i % 2))], "l": [danny.head, Vector3(-0.108, 0.13 - 0.06 * (i % 2), 0.02 - 0.05 * (i % 2))], "begin": ["cloth", 1.0, "r"]})
		+ [{"t": 0.6, "r": "free", "l": "free"}])
	var rub := create_tween()
	rub.tween_interval(0.35)
	for i in 5: # it goes with her hands
		rub.tween_method(func(k: float): worn.how.yaw = k, 0.11 * (1 if i % 2 else -1) * signf(i), 0.11 * (-1 if i % 2 else 1) * signf(4 - i), 0.34).set_trans(Tween.TRANS_SINE)
	await _wait(0.9)
	await _shot("13b_a_towel")
	await _wait(1.3)
	ruth.watch = main.player.camera
	await _wait(0.5)
	await voice.say("r_mara")
	await _wait(0.75) # and she understands what her brother has in mind
	await voice.say("r_what")
	await _wait(0.4)
	await voice.say("d_shecan")
	await _wait(0.6)
	voice.say("r_kid")
	await _wait(1.5)
	await _shot("13c_not_tonight")
	await _wait(0.85)
	hum.stop()
	_hush(1.0, 0.4)
	danny.life.hold = true
	ruth.life.hold = true
	await _wait(1.3) # and then all the way from the stove, as slowly as he likes
	get_tree().create_timer(2.2, false).timeout.connect(func():
		_look(Vector3(4.0, 1.5, 0.05), 1.1)
		_walk(ruth, [Vector3(-0.1, 0, 1.5), Vector3(0.35, 0, 1.95)], 1.0))
	await _walk(father, [Vector3(10.4, 0, 0.2), Vector3(4.6, 0, 0.0)], 1.0)
	_look(_head(father), 0.9)
	_walk(father, [Vector3(2.6, 0, 0.35), Vector3(-0.55, 0, 0.95)], 0.8)
	_face(ruth, Vector3(-1.0, 0, 1.0))
	while not father.nav_path.is_empty():
		_look(_head(father), 0.3)
		await _wait(0.25)
	_face(father, main.player.global_position)
	father.watch = main.player.camera
	await _look(_head(father), 0.5)
	voice.say("f_welcome")
	await _wait(1.6)
	await _shot("14_the_famous_mara")
	await _wait(2.4)
	await voice.say("f_leg")
	await _wait(0.3)
	await _his_hand()


## He takes everybody's shoes, and he locks the door. He is very nice about it.
func _shoes_off() -> void:
	voice.say("f_shoes")
	await _wait(1.4)
	danny.life.hold = false
	ruth.life.hold = false
	_danny_too()
	may_use = true
	await _wait_event("use", "E     TAKE OFF YOUR SHOES", 9.0)
	may_use = false
	var shoes := _prop("YourShoes")
	var pl: Node3D = main.player
	var feet: Vector3 = pl.global_position * Vector3(1, 0, 1) - pl.global_basis.z * 0.12
	# down to your own feet: one lace, the other lace, and out
	var hands: Dictionary = main.you.hold_at
	for right in [true, false]:
		var s := 1.0 if right else -1.0
		hands[right] = [feet + pl.global_basis * Vector3(0.05 * s, 0.1, -0.03), {"grip": "pinch", "tip": main.you.arms.pinch(right), "palm": Vector3(0, -0.6, 0) - pl.global_basis.x * s, "t": 0.6}]
	_look(feet, 0.6)
	await _wait(0.65)
	for i in 2:
		_sfx("cloth", feet + Vector3(0, 0.1, 0), [], 6.0)
		for right in [true, false]:
			hands[right] = [feet + pl.global_basis * Vector3((0.05 if right else -0.05) + (0.07 if i == 0 else 0.0) * (1.0 if right else -1.0), 0.1 + 0.05 * (1 - i), -0.03), (hands[right][1] as Dictionary).merged({"t": 0.3}, true)]
		await _wait(0.42)
	await _shot("14d_your_laces")
	shoes.global_transform = Transform3D(Basis(Vector3.UP, pl.rotation.y + PI), feet)
	hands.clear()
	await main.take(shoes)
	_look(_head(father), 0.9)
	_walk(father, [Vector3(-1.15, 0, 1.1)], 0.7)
	await _wait(0.9)
	_face(father, pl.global_position)
	await _you_hold_out(shoes, pl.camera.global_position + ((father.global_position - pl.global_position) * Vector3(1, 0, 1)).normalized() * 0.42 - Vector3(0, 0.3, 0), 0.5)
	_look(shoes.global_position + Vector3(0, 0.05, 0), 0.7)
	await _takes(father, shoes, true, 0.8, {"at": Vector3(0, 0.05, -0.085), "r": 0.03, "pitch": 1.1}) # by the toes: he does not come nearer than he has to
	_sfx("cloth", shoes.global_position, [], 5.0)
	await _wait(0.15)
	await _shot("15_your_shoes")
	await _wait(0.6)
	father.watch = null
	_look(_head(father), 0.7)
	# past you, to the front door: once, and once more. He has not put them down
	_walk(father, [Vector3(-1.05, 0, 1.9), Vector3(-1.75, 0, 2.52)], 0.8)
	_face(ruth, Vector3(-1.75, 0, 2.5))
	while not father.nav_path.is_empty():
		_look(_head(father), 0.3)
		await _wait(0.25)
	_face(father, Vector3(-1.7, 0, 3.1))
	var ring := _prop("HisKeys")
	father.hold_at = {false: [[father.hips, Vector3(-0.24, -0.02, -0.06)], {"grip": "cup", "t": 0.5, "stay": true}]} # out of his pocket
	await _wait(0.55)
	father.hold(ring, false, {"at_once": true})
	_sfx("keys_jingle", ring.global_position, [], -2.0)
	var lock := Vector3(-1.675, 0.93, 3.02)
	var turned := func(roll: float, t: float) -> void:
		var to: Array = father.with(ring, false, Transform3D(Basis(Vector3.BACK, roll) * Basis(Vector3.UP, -0.64), lock))
		to[1]["t"] = t
		father.hold_at = {false: to}
	turned.call(0.0, 0.5)
	await _wait(0.6)
	_look(Vector3(-1.65, 1.0, 3.0), 0.6)
	for i in 2:
		turned.call(1.2, 0.25)
		await _wait(0.2)
		_sfx("unlock", lock, [main.front_door], 9.0)
		await _wait(0.3)
		if i == 1:
			await _shot("16_twice")
		turned.call(0.0, 0.25)
		await _wait(0.35)
	father.hold_at = {false: [[father.hips, Vector3(-0.24, -0.02, -0.06)], {"t": 0.6, "stay": true}]}
	await _wait(0.65)
	_sfx("keys_jingle", ring.global_position, [], -2.0)
	_put_away("HisKeys")
	father.hold_at = {}
	await _wait(0.4)
	_face(father, Vector3(-1.0, 0, 1.0))
	_look(_head(father), 0.7)
	await voice.say("f_weather")
	_walk(father, [Vector3(-0.75, 0, 1.55), Vector3(1.9, 0, 0.3), Vector3(4.6, 0, 0.0), Vector3(9.8, 0, 0.0), Vector3(12.4, 0, 0.6)], 1.0)
	await _wait(1.2)
	hum.play()
	_hush(0.0, 3.0)
	await _wait(1.2)
	_look(_head(danny), 0.8)
	await voice.say("d_morning")
	await _wait(0.5)
	await voice.say("n_shoe")
	await _wait(0.4)


## They all do, before he has to say it twice.
func _danny_too() -> void:
	await _walk(danny, [Vector3(-1.86, 0, 0.94)], 1.0)
	danny.become("kneel", 0.55)
	await _wait(0.7)
	for i in 2:
		_sfx("cloth", danny.global_position + Vector3(0, 0.1, 0), [], 2.0)
		await _wait(0.55)
	danny.become("", 0.7)


# The stairs. Two of the treads are hollow, and complain. Whoever lives here knows which.
const TREAD := 0.21875       # how deep a step is (m): house_upstairs.gd


const TALKS := [4, 9]


func _tread_z(n: int) -> float: # the middle of the n-th, counted from the bottom
	return 4.3 - (n - 0.5) * TREAD


func _talking_treads() -> Dictionary:
	var out := {}
	for s in main.house.find_children("Step*", "StaticBody3D", true, false):
		for n in TALKS:
			if s.global_position.x > 16.0 and s.global_position.x < 17.5 and absf(s.global_position.z - _tread_z(n)) < 0.05:
				out[n] = s
	return out


func _the_stairs() -> void:
	var treads := _talking_treads()
	main.place_player(Vector3(16.42, 0.05, 4.76), Vector3(16.7, 0, 1.0), true)
	main.scanner.clear()
	_away(ruth)
	_put_away("Towel")
	_put_away("YourShoes")
	_put(danny, Vector3(16.95, 0, 4.52), Vector3(16.5, 0, 4.8))
	_put(father, Vector3(12.3, 0, 0.5), Vector3(13.6, 0, 0.5))
	hum.play()
	_hush(0.0, 0.3)
	await cinema.black(0.0, 1.0)
	_look(_head(danny), 0.8)
	await voice.say("d_upstairs")
	_look(Vector3(16.7, 0.7, 3.4), 0.9)
	await voice.say("d_talk")
	await _wait_event("scan", "SPACE     CLICK")
	await _wait(0.55)
	for n in TALKS:
		live_touch(treads[n], 6.0, true)
		await _wait(0.4)
	_look(Vector3(16.7, 1.0, 3.2), 0.7)
	await _wait(0.5)
	await _shot("17_two_of_them_are_hollow")
	await voice.say("d_thunder")
	main.weather.thunder(1.0, 1)
	await _wait(0.5)
	_walk(danny, [Vector3(16.7, 0, 4.4), Vector3(16.7, F, 0.86), Vector3(16.6, F, 0.1)], 1.9)
	await _wait(0.6)
	await _shot("17b_under_the_thunder")
	await _until(func(): return danny.nav_path.is_empty(), 7.0)
	_face(danny, Vector3(16.7, 0, 3.0))
	danny.watch = main.player.camera
	_loud(voice._mouths["danny"], 12.0)
	await voice.say("d_yourturn")
	main.release_player()
	cinema.bars(false)
	cinema.prompt("WAIT FOR THE THUNDER     THEN GO UP")
	if bot:
		_bot_stairs()
	var wait := 5.0
	var woke := 0
	var asking := [false] # he has stopped humming
	var was: Vector3 = main.player.global_position
	while true:
		await get_tree().process_frame
		wait -= get_process_delta_time()
		if wait <= 0.0 and not asking[0]:
			wait = 10.0
			main.weather.thunder(1.0, 1 if randf() < 0.6 else 3)
			if woke < 2:
				cinema.prompt("NOW")
				get_tree().create_timer(2.5, false).timeout.connect(func(): cinema.prompt(""))
		var at: Vector3 = main.player.global_position
		if at.y < 1.0: # (no wandering off: Danny is waiting)
			main.player.global_position = Vector3(maxf(at.x, 15.2), at.y, minf(at.z, 4.85))
			at = main.player.global_position
		for n in TALKS:
			var z := _tread_z(n)
			if at.x > 16.1 and at.y > 0.1 and at.z != was.z and (was.z - z) * (at.z - z) <= 0.0:
				if main.weather.rolling > 0.2:
					_sfx("creak", Vector3(at.x, at.y, z), [treads[n]], -4.0)
				elif not asking[0]:
					asking[0] = true
					woke += 1
					_it_talks(treads[n], Vector3(at.x, at.y, z), woke, asking)
		was = at
		if at.y > F - 0.12 and at.z < 0.72:
			break
	cinema.prompt("")
	await _until(func(): return not asking[0], 14.0)
	main.player.seated = true
	cinema.bars(true, 0.8)
	_walk(danny, [Vector3(15.9, F, -0.1)], 1.0)
	_look(_head(danny), 0.7)
	await _wait(0.6)
	_face(danny, main.player.global_position)
	_loud(voice._mouths["danny"], 5.0)
	await voice.say("d_everybody" if woke > 0 else "d_nobody")
	await _wait(0.3)
	voice.say("d_still")
	await _wait(1.4)
	await _shot("18_stand_still")
	await _wait(2.15)


## It creaks, all through the house. Downstairs the humming stops.
func _it_talks(tread: Node3D, at: Vector3, times: int, asking: Array) -> void:
	_sfx("creak", at, [tread], 10.0)
	live_touch(tread, 1.4, true)
	cinema.prompt("")
	await _wait(0.4)
	hum.stop()
	_hush(1.0, 0.25)
	if times == 1:
		await _wait(1.15)
		_loud(voice._mouths["father"], 16.0)
		await voice.say("f_stairs")
		await _wait(0.2)
		await voice.say("d_me")
		await _wait(1.75)
		_loud(voice._mouths["father"], 5.0)
	else:
		await _wait(2.4)
	hum.play()
	_hush(0.0, 1.5)
	asking[0] = false


## Along the corridor to his room, your hand on the wall.
func _the_nails() -> void:
	var on_it: Array = main.house.find_children("Frame*", "StaticBody3D", true, false).filter(func(f):
		return f.global_position.y > F + 1.0 and absf(f.global_position.z - 0.58) < 0.03 and f.global_position.x > 13.9)
	var nail: Node3D = main.house.find_child("Nail", true, false)
	on_it.append(nail)
	main.player.led_speed = 0.62
	main.player.led = PackedVector3Array([Vector3(16.3, F, 0.1), Vector3(15.6, F, 0.14), Vector3(13.95, F, 0.14)])
	_walk(danny, [Vector3(15.5, F, -0.2), Vector3(13.95, F, -0.32)], 0.9)
	var felt := {}
	var t := 0.0
	var over := {"grip": "flat", "tip": main.you.arms.palm(false), "palm": Vector3(0, 0, 1), "aim": Vector3(-0.8, 0.5, 0), "stay": true, "glue": true}
	while not main.player.led.is_empty():
		await get_tree().process_frame
		t += get_process_delta_time()
		var x: float = main.player.global_position.x - 0.42
		main.you.hold_at[false] = [Vector3(x + 0.08, F + 1.12 + 0.012 * sin(x * 9.0), 0.594), over] # (up and over every one of them)
		if x < 15.5:
			main.scanner.add_touch(Vector3(x, F + 1.15, 0.6), 0.12, 0.5)
		if fmod(t, 0.3) < get_process_delta_time():
			_look(Vector3(minf(x - 0.35, 15.2), F + 1.18, 0.58), 0.4)
		for f in on_it:
			if not felt.has(f) and x < f.global_position.x + 0.1:
				felt[f] = true
				live_touch(f, 3.4)
				_sfx("flick", f.global_position, [], 4.0)
				if felt.size() == 5:
					_shot("19_pictures")
	if not felt.has(nail):
		live_touch(nail, 3.4)
	main.you.hold_at[false] = [[nail, Vector3.ZERO], {"grip": "point", "tip": main.you.arms.tips(false), "palm": Vector3(0, 0, 1), "aim": Vector3(-0.5, 0.35, 0.6), "t": 0.6, "stay": true}]
	await _look(nail.global_position, 0.6)
	main.scanner.add_touch(nail.global_position, 0.16, 2.5)
	await _wait(0.3)
	voice.say("n_nails")
	await _wait(1.0)
	await _shot("19b_a_nail")
	await _wait(1.85)
	main.you.hold_at.clear()


## (first it wakes the fourth one, and then it does as it was told)
func _bot_stairs() -> void:
	var on := func(z: float) -> Vector3: return Vector3(16.7, (4.3 - z) / 3.5 * F, z)
	await _bot_go(on.call(4.1))
	await _bot_go(on.call(3.2))
	await _wait(0.7)
	await _shot("17c_it_talks")
	await _until(func(): return main.weather.rolling > 0.4, 25.0)
	await _bot_go(on.call(2.0))
	await _bot_go(Vector3(16.7, F, 0.6))


## What your fingers find on the inside of the door: four strokes and one across, and again, and again.
func _the_tally() -> void:
	await _wait(1.3)
	_look(Vector3(3.45, 1.1, -2.2), 0.8)
	await _wait(0.6)
	var many := 0
	var tip := {"grip": "point", "tip": main.you.arms.tips(true), "palm": Vector3(0, -0.35, 1), "aim": Vector3(-0.2, 0.6, 0.8), "t": 0.13, "stay": true}
	for row in 4:
		for k in 5 if row < 3 else 3:
			var at := Vector3(3.62 - k * 0.085, 1.235 - row * 0.062, -2.385)
			main.you.hold_at[true] = [at + Vector3(-0.02, -0.018, -0.004), tip.duplicate()]
			for i in 5:
				var a := at + Vector3(-0.0125 * i, randf_range(-0.003, 0.003), 0.0)
				var b := a + Vector3(randf_range(-0.002, 0.002), -0.036 + randf_range(-0.004, 0.004), 0.0)
				if i == 4:
					a = at + Vector3(0.008, -0.03, 0.0)
					b = at + Vector3(-0.046, -0.006, 0.0)
				main.live.feel_line(PackedVector3Array([a, a.lerp(b, 0.5) + Vector3(randf_range(-0.0015, 0.0015), 0, 0), b]), 7.5 - many * 0.12)
			if many % 2 == 0:
				_sfx("flick", at, [], -6.0)
			many += 1
			await _wait(0.12)
		if row == 1:
			voice.say("n_tally")
	await _shot("14_somebody_used_to_count")
	await _wait(0.7)
	main.you.hold_at.clear()


## It is a rule. (And a puddle is a click: it goes all the way to the porch, where the rain does not.)
func _the_puddle() -> void:
	var at: Vector3 = Outside.PUDDLE
	danny.watch = main.player.camera
	_look(_head(danny), 0.7)
	await voice.say("d_puddle")
	danny.watch = null
	await _walk(danny, [at + Vector3(0.75, 0, 0.55)], 1.2)
	_face(danny, at)
	main.player.seated = true
	main.player.led_speed = 1.2
	main.player.led = PackedVector3Array([at + Vector3(-0.35, 0, 1.05)])
	_look(at + Vector3(0.1, 0.35, 0), 0.7)
	await _wait(0.9)
	await _jumps(danny, at)
	await _wait(0.75)
	voice.say("d_yourturn")
	# (somebody has come to the door, to see what is so funny. In all this rain nobody hears him)
	_put(father, Vector3(1.2, 0, 0.3), Vector3(-1.75, 0, 2.35))
	father.step_scale = 0.0
	smelt = 0.0
	_walk(father, [Vector3(-1.4, 0, 1.3), Vector3(-1.75, 0, 2.35)], 0.8)
	may_use = true
	var mine := Callable(self, "_you_jump").bind(at)
	await _wait_event("use", "E     JUMP", 9.0)
	voice.say("n_puddle")
	await mine.call()
	await _wait(1)
	voice.say("d_again")
	await _wait_event("use", "E     JUMP", 9.0, Callable(), 14.0)
	may_use = false
	# he has been standing there for a while. He does not know what a splash can do
	_face(father, Vector3(-1.2, 0, 8.6))
	father.watch = main.player.camera
	_look(Vector3(-1.75, 1.15, 3.0), 0.55)
	await mine.call()
	await _wait(0.34)
	_sting("sting_soft", -7.0)
	_hush(1.0, 0.15)
	await _shot("12e_under_the_porch")
	await _wait(1.4)
	await voice.say("n_coat")
	await _wait(0.3)
	await _opens(father, main.front_door)
	await _wait(0.7)
	_away(father) # (behind it)
	father.step_scale = 1.0
	smelt = 1.0
	await voice.say("n_coat2")
	await _wait(0.7)
	_hush(0.0, 2.0)
	main.player.led = PackedVector3Array()
	main.player.seated = false


func _jumps(p: Node3D, at: Vector3) -> void:
	var here: Vector3 = p.global_position
	await p.hop(at + Vector3(0.12, 0, 0.05), 0.3)
	_splash(at, 4.5, 0.9, p.step_color)
	p.watch = main.player.camera # (did you see?)
	_look(p.global_position + Vector3(0, 0.92, 0), 0.45)
	await _wait(0.5)
	await _shot("12da_it_is_a_rule")
	await _wait(0.5)
	p.watch = null
	_walk(p, [here + Vector3(0.1, 0, -0.35)], 1.3)
	_look(here + Vector3(0.1, 0.9, -0.35), 0.9)


func _you_jump(at: Vector3) -> void:
	var pl: Node3D = main.player
	var eyes: float = pl.eye_height
	var here: Vector3 = pl.global_position
	pl.led = PackedVector3Array()
	_look(at + Vector3(0.1, 0.35, 0), 0.3)
	var tw := create_tween()
	tw.tween_property(pl, "eye_height", eyes - 0.16, 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pl, "eye_height", eyes + 0.28, Rhythm.falls(0.44)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pl, "eye_height", eyes, Rhythm.falls(0.28)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(pl, "eye_height", eyes - 0.2, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # (the knees take it)
	tw.tween_property(pl, "eye_height", eyes, 0.4).set_trans(Tween.TRANS_SINE)
	var air := Rhythm.falls(0.44) + Rhythm.falls(0.28)
	create_tween().tween_property(pl, "global_position", Vector3(lerpf(here.x, at.x, 0.7), here.y, lerpf(here.z, at.z, 0.7)), air).set_delay(0.16)
	await _wait(0.16 + air)
	main._shock = 0.35
	_splash(at, 8.5, 1.5, Color.WHITE)


## Everything within reach hears it, and so do you: water flies, and the ring runs out over the garden.
func _splash(at: Vector3, far: float, hold: float, tint: Color) -> void:
	_sfx("splash", at + Vector3(0, 0.05, 0), [], 0.0)
	main.live.add_ripple(at + Vector3(0, 0.02, 0), false, tint, 1.0)
	for i in 22:
		var a := randf() * TAU
		var to := at + Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 1.25)
		main.live.add_drop(at + Vector3(cos(a), 0, sin(a)) * 0.2 + Vector3(0, randf_range(0.2, 0.75), 0), to, randf_range(0.0, 0.15))
	main.scanner.scan(at + Vector3(0, 0.55, 0), far, hold)


## He has heard that you are blind, and he wants to know if it is true. He tells you that he is holding
## out his hand. He is not: they are both in his pockets. (A click tells you so, and then he knows
## something about you, too.) Nobody touches anybody.
func _his_hand() -> void:
	for right in [true, false]:
		father.hold_at[right] = [[father.hips, _pocket(father, right)], {"grip": "cup", "t": 0.7, "stay": true}]
	await _wait(0.7)
	await voice.say("f_hand")
	_seen.clear()
	may_use = true
	cinema.prompt("E     HOLD OUT YOUR HAND")
	var t := 0.0
	var clicked := false
	while not _seen.has("use") and t < (7.0 if clicked else 16.0):
		await get_tree().process_frame
		var before := t
		t += get_process_delta_time()
		if not clicked and _seen.has("scan"):
			clicked = true
			t = 0.0
			_look(_head(father) + Vector3(0, -0.55, 0), 0.5)
			await _wait(0.75)
			await _shot("14b_there_is_no_hand")
			voice.say("n_nohand")
		elif not clicked and before < 7.0 and t >= 7.0:
			voice.say("f_rude")
		if bot and (t > 1.2 if not clicked else t > 4.0):
			_press(KEY_SPACE if not clicked else KEY_E)
	may_use = false
	cinema.prompt("")
	if _seen.has("use"):
		_sfx("cloth", main.player.global_position + Vector3(0, 0.95, 0) - main.player.global_basis.z * 0.3, [], 5.0)
		main.you.hold_at = {true: [[main.player.camera, Vector3(0.09, -0.27, -0.46)], {"grip": "open", "aim": -main.player.global_basis.z, "palm": Vector3(0, 0.35, 0) - main.player.global_basis.x, "t": 0.7, "stay": true}]}
		await voice.say("n_held")
		await _shot("14ba_nobody_takes_it")
		await _wait(1.2)
		main.you.hold_at.clear()
		await _look(_head(father), 0.9)
		await voice.say("f_checking")
		await _wait(0.5)
		_sfx("keys_jingle", father.hand_l.global_position, [], 1.0) # (that is where he keeps them)
		_look(father.hand_l.global_position, 0.6)
		await _wait(0.5)
		await _shot("14c_in_his_pockets")
		await voice.say("n_pockets")
	else:
		await _look(_head(father), 0.9)
		await voice.say("f_sharp")
	father.hold_at = {}
	await _wait(0.5)
