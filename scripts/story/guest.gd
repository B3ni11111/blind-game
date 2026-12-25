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
	await cinema.card("TWENTY PAST FIVE", "THE GUEST", 1.8)
	cinema.bars(true, 0.1)
	_hush(0.0, 4.0) # first you only hear it
	await cinema.black(0.0, 0.5)
	await _wait(2.2)
	create_tween().tween_property(main.weather, "reach", 22.0, 9.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(1.0)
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
	danny.rotation.x = 0.0
	danny.act = ""
	danny.hold_at = {}
	danny.global_position = Vector3(-4.85, 0, 9.2)
	_sfx("step_out", danny.global_position, [], 5.0)
	danny.watch = main.player.camera
	var here: Vector3 = main.player.global_position
	await _walk(danny, [Vector3(-4.0, 0, here.z - 0.8), Vector3(here.x - 0.75, 0, here.z - 0.75)], 2.3)
	_face(danny, here)
	_look(_head(danny), 0.6)
	await voice.say("d_came")
	await _shot("12_you_came")
	await _in_the_garden()
	_face(danny, Vector3(-2.0, 0, 3.0))
	await _wait(0.3)
	if not main.front_door.get_meta("open"):
		main.house.toggle_door(main.front_door)
	live_touch(main.front_door, 2.5)
	cinema.prompt("GO IN")
	await _wait(0.7)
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
	await _wait(1.6) # he hums in the kitchen: it is a good day after all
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
			_face(danny, Vector3(3.45, 0, -2.65))
			for i in 3:
				get_tree().create_timer(i * 0.28, false).timeout.connect(func():
					_sfx("knock", Vector3(3.2, 1.1, -2.3), _parts(["Wardrobe"]), -5.0))
	var from: Vector3 = main.player.global_position
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if from.distance_to(main.player.global_position) > 0.5 and not _seen.has("hide"):
			cinema.prompt("E     HIDE IN THE WARDROBE"))
	await _wait_event("hide", "", 4.0, knock)
	may_leave_hide = false
	_the_tally()
	# Danny goes to count against the far wall
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(0.3, 0, 1.0), Vector3(-0.6, 0, 2.2)], 1.3)
	await _wait(3.2)
	voice.say("d_count")
	await _wait(4.2)
	_hush(0.92, 4.0)
	_dread(-17.0, 4.0)
	await _wait(1.8)
	hum.stop()
	await _wait(1.4)
	# the counting stops: his father is standing in the doorway. Danny does not have to be told
	_put(father, Vector3(6.6, 0, 0), Vector3(3, 0, 0))
	await _walk(father, [Vector3(4.55, 0, -0.1)], 0.8)
	await _wait(0.9)
	danny.watch = null
	_drip_danny.on = false
	_walk(danny, [Vector3(1.6, 0, 1.3), Vector3(3.5, 0, 0.45), Vector3(4.6, 0, 0.45), Vector3(9.0, 0, 0.1), Vector3(11.0, 0, -0.6)], 1.7)
	await _wait(3.4)
	_dread(-14.0, 3.0)
	await _walk(father, [Vector3(3.6, 0, -0.1), Vector3(3.05, 0, -0.6), Vector3(3.4, 0, -1.62)], 0.62)
	_face(father, Vector3(3.45, 0, -2.65))
	father.act = "still"
	_breathe(Vector2(3.6, 4.6), 1.0)
	_look(_head(father), 1.2)
	await _wait(1.0)
	await _shot("15_outside_the_wardrobe")
	await _wait(3.4)
	_sting("sting_soft", -3.0)
	await voice.say("f_found")
	_breathe()
	_dread(-60.0, 1.5)
	await cinema.black(1.0, 0.9)
	_away(danny)
	main.force_out_of_hiding()


## On the way to the door he tells you what there is, the way you would show somebody round a museum.
func _in_the_garden() -> void:
	# the wind moves a chain
	main.law.happen("keys_jingle", Vector3(-6.4, 0.05, 11.9), {"db": 3.0, "pitch": 0.45, "parts": main.house.find_children("ChainLink*", "StaticBody3D", true, false)})
	await _wait(0.4)
	_look(Vector3(-6.8, 0.2, 11.9), 0.8)
	danny.watch = null
	await _wait(0.9)
	await _shot("12b_a_chain")
	await voice.say("d_dog")
	await _wait(0.5)
	cinema.prompt("GO WITH HIM")
	var stops := [Vector3(-1.35, 0, 8.7), Vector3(-1.75, 0, 6.4), Vector3(-2.0, 0, 3.75)]
	await _walk(danny, [stops[0]], 1.15)
	_face(danny, Vector3(2.5, 0, 9.6))
	if bot:
		await _bot_go(Vector3(-2.1, 0, 9.0))
	await _until(func(): return main.player.global_position.distance_to(danny.global_position) < 1.7, 14.0)
	voice.say("d_car")
	_look(Vector3(2.2, 0.8, 9.4), 0.9)
	await _wait(1.6)
	await _shot("12c_moms_car")
	await _wait(1.0)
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
	_put(father, Vector3(12.9, 0, 0.9), Vector3(13.6, 0, 0.9)) # he is cooking, and humming
	_drip_danny.on = true
	hum.play()
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(-2.35, 0, 1.25)])
	_walk(danny, [Vector3(-1.95, 0, 0.5)], 1.0)
	_look(Vector3(3.9, 1.0, 0.2), 1.2)
	await _walk(ruth, [Vector3(4.2, 0, 0.1), Vector3(0.2, 0, 0.7), Vector3(-1.52, 0, 0.6)], 1.4)
	_face(danny, ruth.global_position)
	_face(ruth, danny.global_position)
	_look(_head(ruth), 0.7)
	ruth.life.act_out([{"t": 0.5, "r": [danny.head, Vector3(0.08, 0.1, 0.0)], "l": [danny.head, Vector3(-0.08, 0.1, 0.0)]}]
		+ range(6).map(func(i): return {"t": 0.28, "r": [danny.head, Vector3(0.09, 0.06 + 0.07 * (i % 2), -0.02)], "l": [danny.head, Vector3(-0.09, 0.13 - 0.07 * (i % 2), 0.02)], "begin": ["cloth", 0.0, "r"]})
		+ [{"t": 0.6, "r": "free", "l": "free"}])
	await _wait(0.4)
	voice.say("r_soaked")
	await _wait(1.2)
	await _shot("13b_a_towel")
	await _wait(1.9)
	ruth.watch = main.player.camera
	await _wait(0.5)
	await voice.say("r_mara")
	await _wait(0.9) # and she understands what her brother has in mind
	await voice.say("r_what")
	await _wait(0.4)
	await voice.say("d_shecan")
	await _wait(0.6)
	voice.say("r_kid")
	await _wait(1.5)
	await _shot("13c_not_tonight")
	await _wait(1.0)
	hum.stop()
	_hush(1.0, 0.4)
	danny.life.hold = true
	ruth.life.hold = true
	_put(father, Vector3(9.0, 0, 0), Vector3(0, 0, 0))
	await _wait(1.3)
	_walk(ruth, [Vector3(-0.1, 0, 1.5), Vector3(0.35, 0, 1.95)], 1.0)
	_look(Vector3(4.0, 1.5, 0.05), 1.1)
	await _walk(father, [Vector3(4.6, 0, 0.0)], 0.8)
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
	await _wait(3.4)
	await voice.say("f_leg")
	await _wait(0.3)
	await _his_handshake()


## He takes everybody's shoes, and he locks the door. He is very nice about it.
func _shoes_off() -> void:
	voice.say("f_shoes")
	await _wait(1.4)
	danny.life.hold = false
	ruth.life.hold = false
	_walk(danny, [Vector3(-1.95, 0, 0.5)], 1.0)
	may_use = true
	await _wait_event("use", "E     TAKE OFF YOUR SHOES", 9.0)
	may_use = false
	var shoes: Node3D = main.house.find_child("YourShoes", true, false)
	create_tween().tween_property(main.player, "eye_height", 0.72, 0.6).set_trans(Tween.TRANS_SINE)
	_look(main.player.global_position + (-main.player.global_basis.z) * 0.35, 0.6)
	await _wait(0.6)
	for i in 2:
		_sfx("cloth", main.player.global_position + Vector3(0, 0.1, 0), [], 6.0)
		await _wait(0.45)
	main.take(shoes)
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.7).set_trans(Tween.TRANS_SINE)
	_look(_head(father), 0.9)
	_walk(father, [Vector3(-1.15, 0, 1.1)], 0.7)
	await _wait(0.9)
	_face(father, main.player.global_position)
	var at: Vector3 = shoes.global_position + Vector3(0, 0.05, 0)
	father.hold_at = {true: at + (father.global_position - at).normalized() * 0.12}
	_look(at, 0.7)
	await _wait(0.75)
	main.scanner.feel(father, at, 1.4)
	await _wait(0.3)
	await _shot("15_your_shoes")
	main.held = null
	main.live.set_held(null)
	shoes.reparent(main.house, true)
	_sfx("cloth", at, [], 3.0)
	main.live.touch(shoes, 0.9)
	father.hold_at = {true: at + (father.global_position - at).normalized() * 0.3 + Vector3(0, -0.15, 0)}
	create_tween().tween_property(shoes, "global_position", at.lerp(father.global_position + Vector3(0, 0.75, 0), 0.8), 0.7)
	await _wait(0.9)
	shoes.global_position = Vector3(0, -30, 0)
	father.hold_at = {}
	father.watch = null
	_look(_head(father), 0.7)
	# past you, to the front door: once, and once more
	_walk(father, [Vector3(-1.05, 0, 1.9), Vector3(-1.75, 0, 2.5)], 0.8)
	_face(ruth, Vector3(-1.75, 0, 2.5))
	while not father.nav_path.is_empty():
		_look(_head(father), 0.3)
		await _wait(0.25)
	_face(father, Vector3(-1.95, 0, 3.1))
	father.hold_at = {true: Vector3(-1.62, 1.02, 2.95)}
	await _wait(0.4)
	_look(Vector3(-1.65, 1.05, 3.0), 0.6)
	for i in 2:
		_sfx("unlock", Vector3(-1.6, 1.0, 2.9), [main.front_door], 9.0)
		live_touch(main.front_door, 1.1)
		await _wait(0.8)
	await _shot("16_twice")
	_sfx("keys_jingle", father.global_position + Vector3(0.2, 0.8, 0), [], -2.0)
	father.hold_at = {}
	await _wait(0.6)
	_face(father, Vector3(-1.0, 0, 1.0))
	_look(_head(father), 0.7)
	await voice.say("f_weather")
	_walk(father, [Vector3(-0.75, 0, 1.55), Vector3(1.9, 0, 0.3), Vector3(4.6, 0, 0.0), Vector3(9.8, 0, 0.0), Vector3(12.4, 0, 0.6)], 1.0)
	await _wait(1.2)
	hum.play()
	_hush(0.0, 3.0)
	await _wait(1.6)
	_look(_head(danny), 0.8)
	await voice.say("d_morning")
	await _wait(0.5)
	await voice.say("n_shoe")
	await _wait(0.4)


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
	await _wait(3.0)


## It creaks, all through the house. Downstairs the humming stops.
func _it_talks(tread: Node3D, at: Vector3, times: int, asking: Array) -> void:
	_sfx("creak", at, [tread], 10.0)
	live_touch(tread, 1.4, true)
	cinema.prompt("")
	await _wait(0.4)
	hum.stop()
	_hush(1.0, 0.25)
	if times == 1:
		await _wait(1.5)
		_loud(voice._mouths["father"], 16.0)
		await voice.say("f_stairs")
		await _wait(0.2)
		await voice.say("d_me")
		await _wait(2.4)
		_loud(voice._mouths["father"], 5.0)
	else:
		await _wait(3.4)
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
	while not main.player.led.is_empty():
		await _wait(0.05)
		t += 0.05
		var x: float = main.player.global_position.x - 0.42
		if x < 15.5:
			main.scanner.add_touch(Vector3(x, F + 1.15, 0.6), 0.12, 0.5)
		if fmod(t, 0.3) < 0.05:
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
	await _look(nail.global_position, 0.6)
	main.scanner.add_touch(nail.global_position, 0.16, 2.5)
	await _wait(0.3)
	voice.say("n_nails")
	await _wait(1.0)
	await _shot("19b_a_nail")
	await _wait(2.6)


## (first it wakes the fourth one, and then it does as it was told)
func _bot_stairs() -> void:
	var on := func(z: float) -> Vector3: return Vector3(16.7, (4.3 - z) / 3.5 * F, z)
	await _bot_go(on.call(4.1))
	await _bot_go(on.call(3.2))
	await _wait(0.8)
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
	for row in 4:
		for k in 5 if row < 3 else 3:
			var at := Vector3(3.62 - k * 0.085, 1.235 - row * 0.062, -2.385)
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
	may_use = true
	var mine := Callable(self, "_you_jump").bind(at)
	await _wait_event("use", "E     JUMP", 9.0)
	voice.say("n_puddle")
	await mine.call()
	await _wait(1.3)
	voice.say("d_again")
	await _wait_event("use", "E     JUMP", 9.0, Callable(), 14.0)
	may_use = false
	# he has been standing there all the time. He does not know what a splash can do
	_put(father, Vector3(0.55, 0, 4.72), Vector3(-0.9, 0, 9.0), "still")
	father.watch = main.player.camera
	smelt = 0.0
	_look(Vector3(-0.1, 0.95, 5.4), 0.55)
	await mine.call()
	await _wait(0.34)
	_sting("sting_soft", -7.0)
	_hush(1.0, 0.15)
	await _shot("12e_under_the_porch")
	await _wait(1.9)
	voice.say("n_coat")
	await _wait(1.4)
	_away(father)
	smelt = 1.0
	_sfx("door_close", Vector3(-2.0, 1.0, 3.1), [main.front_door], -8.0)
	await _wait(2.6)
	_hush(0.0, 2.0)
	main.player.led = PackedVector3Array()
	main.player.seated = false


func _jumps(p: Node3D, at: Vector3) -> void:
	var here: Vector3 = p.global_position
	var tw := create_tween()
	tw.tween_method(func(k: float): p.global_position = here.lerp(at + Vector3(0.12, 0, 0.05), k) + Vector3(0, 0.42 * 4.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.5)
	await tw.finished
	_splash(at, 4.5, 0.9, p.step_color)
	p.become("", 0.1)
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
	tw.tween_property(pl, "eye_height", eyes + 0.42, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pl, "eye_height", eyes - 0.2, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(pl, "eye_height", eyes, 0.35).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(pl, "global_position", Vector3(lerpf(here.x, at.x, 0.7), here.y, lerpf(here.z, at.z, 0.7)), 0.5).set_delay(0.1)
	await _wait(0.6)
	main._shock = 0.35
	_splash(at, 8.5, 1.5, Color.WHITE)


## Everything within reach hears it, and so do you: water flies, and the ring runs out over the garden.
func _splash(at: Vector3, far: float, hold: float, tint: Color) -> void:
	_sfx("splash", at + Vector3(0, 0.05, 0), [], 0.0)
	main.live.add_ripple(at + Vector3(0, 0.02, 0), false, tint, 1.0)
	for i in 22:
		var a := randf() * TAU
		var to := at + Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 1.25)
		main.live.add_drop(at + Vector3(cos(a), 0, sin(a)) * 0.2 + Vector3(0, randf_range(0.2, 0.75), 0), to, randf_range(0.3, 0.6))
	main.scanner.scan(at + Vector3(0, 0.55, 0), far, hold)


## He is the host. He holds out his hand, and somebody has to take it.
func _his_handshake() -> void:
	var pl: Node3D = main.player
	var ahead: Vector3 = (father.global_position - pl.global_position)
	ahead.y = 0.0
	ahead = ahead.normalized()
	var at: Vector3 = pl.global_position + ahead * 0.52 + Vector3(0, 0.98, 0)
	if father.global_position.distance_to(pl.global_position) > 1.15:
		await _walk(father, [pl.global_position + ahead * 1.08 - Vector3(0, pl.global_position.y, 0)], 0.6)
		_face(father, pl.global_position)
		father.watch = pl.camera
	father.hold_at = {true: at}
	_look(at + Vector3(0, 0.12, 0), 0.8)
	_seen.clear()
	may_use = true
	await _wait(0.5)
	await _wait_event("use", "E     SHAKE HIS HAND", 6.5, func(): voice.say("f_hand"))
	may_use = false
	_sfx("cloth", at, [], 4.0)
	main.scanner.feel(father, at, 8.5) # from his fingers up, all the way to his face
	for i in 2:
		create_tween().tween_property(pl.camera, "rotation:x", pl.camera.rotation.x + (0.035 if i == 0 else -0.035), 0.16)
		father.hold_at = {true: at + Vector3(0, 0.035 if i == 0 else -0.035, 0)}
		await _wait(0.2)
	_look(at.lerp(_head(father), 0.42), 0.7) # his hand, and him behind it
	await _wait(0.5)
	voice.say("n_grip")
	await _wait(1.2)
	await _shot("14b_there_was_some_left_over")
	await _wait(1.9)
	await _look(_head(father), 1.0)
	await voice.say("f_letgo")
	await _wait(1.3)
	await voice.say("n_letgo")
	father.hold_at = {}
	await _wait(0.4)
