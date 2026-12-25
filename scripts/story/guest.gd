extends "res://scripts/story/school.gd"

# --- 1. The guest -------------------------------------------------------------
# Who wants what:
#   Danny       has sat on that swing in the rain for an hour. It is better than inside, and when
#               there is a guest, his father is nice.
#   you         have never been asked to stay the night before.

const Outside := preload("res://scripts/house_outside.gd")


var _swing_k := 0.0        # how hard he swings (0..1)
var _on_swing := false


func _the_guest() -> void:
	main.scanner.clear()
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
		_bot_go(Vector3(-2.0, 0, 9.6))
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
	# nobody answers. Somewhere behind the house a man is humming, and Danny knows what that means
	await _wait(0.8)
	_walk(danny, [Vector3(-2.0, 0, 6.2), Vector3(-2.0, 0, 3.75)], 1.5)
	await _until(func(): return danny.nav_path.is_empty(), 9.0)
	_face(danny, Vector3(-2.0, 0, 3.0))
	await _wait(0.3)
	if not main.front_door.get_meta("open"):
		main.house.toggle_door(main.front_door)
	live_touch(main.front_door, 2.5)
	cinema.prompt("GO IN")
	await _wait(0.7)
	_walk(danny, [Vector3(-1.75, 0, 2.6), Vector3(-1.2, 0, 1.2)], 1.2)
	if bot:
		_bot_go(Vector3(-2.0, 0, 5.0))
		await _wait(0.6)
		await _shot("13_the_open_door")
		_bot_go(Vector3(-2.0, 0, 2.0))
	await _until(func(): return main.player.global_position.z < 2.4, 60.0)
	cinema.prompt("")
	main.house.toggle_door(main.front_door)
	await _wait(1.6)
	await cinema.black(1.0, 1.0)
	danny.foot_sound = "step_wet"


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


# --- 2. Hide and Seek ---------------------------------------------------------

func _hide_and_seek() -> void:
	main.scanner.clear()
	main.place_player(Vector3(-0.85, 0.05, 2.0), Vector3(-1.4, 0, 0.9), true)
	_put(danny, Vector3(-1.45, 0, 1.0), Vector3(-0.85, 0, 2.0))
	_put(father, Vector3(11.4, 0, -1.0), Vector3(11.4, 0, -2.4)) # he cooks, and hums
	_drip_danny.on = true
	_hush(0.0, 2.5)
	hum.play()
	await cinema.card("TWO", "HIDE AND SEEK", 1.8)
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
	await _wait(0.8)
	_shot("14_in_the_wardrobe")
	# Danny goes to count against the far wall
	_walk(danny, [Vector3(2.75, 0, 0.0), Vector3(0.3, 0, 1.0), Vector3(-0.6, 0, 2.2)], 1.3)
	await _wait(3.2)
	voice.say("d_count")
	await _wait(4.2)
	_hush(0.92, 4.0)
	_dread(-17.0, 4.0)
	await _wait(2.6)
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
