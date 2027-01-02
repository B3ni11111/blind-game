extends "res://scripts/story/guest.gd"

# --- 4. Supper: what it tastes of ----------------------------------------------
# Who wants what:
#   the father  takes everything that is good in this house: first her cake, then her chair, then your click.
#   Ruth        has made it the way their mother did, and hums while she carries it. For once somebody is to
#               have something good at this table. She does not ask him.
#   Danny       smells it, and says it out loud before he has thought.
#   you         eat what is on your plate. Then you have the best thing you ever ate, for as long as it takes
#               to swallow it. Then you hand it over, because you are told to.

const Feast := preload("res://scripts/feast.gd")
const DISH_AT := Vector3(1.40, 0.776, -1.06)      # between you and Danny
const HIS_NOW := Vector3(1.05, 0.776, -1.40)      # before him
const ORANGE := Color(1.0, 0.42, 0.02)
const FORK_AT := Vector3(1.225, 0.781, -1.08)


var _her_hum: AudioStreamPlayer3D


func _your_fork() -> Node3D:
	var fork := _prop("YourFork")
	fork.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.12), FORK_AT)
	return fork


## What he gives you to eat. It never gets any further than your mouth.
func _his_dinner() -> void:
	var fork := _your_fork()
	var food: Node3D = null
	for n: Node3D in get_tree().get_nodes_in_group("smell"):
		if String(n.name).begins_with("Potato") and n.global_position.distance_to(Vector3(1.05, 0.8, -1.08)) < 0.17:
			if food == null or n.global_position.z > food.global_position.z:
				food = n
	_look(Vector3(1.05, 0.8, -1.08), 0.9)
	_seen.clear()
	may_use = true
	await _wait_event("use", "E     EAT", 9.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	await main.you.takes(fork)
	_sfx("fork", FORK_AT, [fork], -4.0)
	if food:
		await main.you.forks(fork, food, Vector3(0, 0.012, 0), 0.55)
		_sfx("fork", food.global_position, [], -2.0)
		await main.you.lifts(fork, 0.0, 0.8)
		await _shot("20d_on_your_fork")
		await main.you.lifts(fork, 1.0, 0.35)
		_off_the_fork(food)
	_rests(fork)
	_look((_head(father) + _head(danny)) * 0.5 - Vector3(0, 0.3, 0), 1.4)
	await _you_eat("dinner", 4, [[1.2, "20e_his_dinner"]])
	await voice.say("n_dull")
	await _wait(0.5)


## It is in your mouth: there it is nowhere.
func _off_the_fork(food: Node3D) -> void:
	main.you.let_go(food)
	main.sound_sight.stop_smelling([food])
	food.global_position = Vector3(0, -30, 0)


## Your hand, with the fork in it, on the edge of the table.
func _rests(fork: Node3D) -> void:
	main.you.stops()
	if main.you.has_thing(fork):
		var to: Array = main.you.with(fork, true, Transform3D(Basis(Vector3.RIGHT, -PI * 0.42), Vector3(1.27, 0.80, -0.98)))
		to[1]["t"] = 0.6
		main.you.hold_at[true] = to


func _hers(on: bool) -> void:
	if _her_hum == null:
		_her_hum = main._speaker(-3.0, 3.2)
		_her_hum.stream = main.Weather._loop("res://audio/hum_ruth.wav")
		main.sound_sight.add_voice(ruth, _her_hum, 3.4, 0.12)
	if on:
		_her_hum.play()
	else:
		_her_hum.stop()


func _her_cake() -> void:
	var fork := _prop("YourFork")
	if not main.you.has_thing(fork):
		await main.you.takes(_your_fork())
		_rests(fork)
	var dish := _prop("CakeDish")
	var seat := Vector3(1.95, 0, -2.2)
	_look(_head(ruth), 0.9)
	await voice.say("r_dessert")
	ruth.life.hold = false
	await _walk(ruth, [Vector3(2.5, 0, -2.25), Vector3(2.74, 0, -1.3), Vector3(2.45, 0, -0.18), Vector3(4.6, 0, 0.0), Vector3(6.9, 0, 0.0)], 1.35)
	father.watch = null
	_put_away("Knife") # (she takes it along; you are too far away to know)
	await _wait(0.9)
	# she comes back with it. What is in her hands is here before she is
	dish.global_position = ruth.global_position + Vector3(0, 0.98, 0)
	ruth.hold(dish, true, {"at_once": true, "local": Transform3D(Basis(), Vector3(0, 0.98, -0.36))})
	var knife := _prop("Knife") # (it lies on the rim of the dish)
	knife.reparent(dish, false)
	knife.transform = Transform3D(Basis(), Vector3(-0.04, 0.018, 0.126))
	var pieces: Array = []
	for i in 6:
		pieces.append(_prop("CakePiece%d" % i))
	var bite := _prop("CakeBite")
	for n in pieces + [bite]:
		main.sound_sight.add_smell([n], ORANGE, 1.8)
	var scent := Puff.let_out(main, [[Vector3(6, 1.1, 0), 0.0], [Vector3(4.1, 1.25, 0.05), 1.2], [Vector3(2.9, 1.2, -0.3), 2.4], [Vector3(1.7, 1.12, -0.55), 3.6], [Vector3(1.15, 1.1, -0.72), 4.6], [Vector3(1.0, 1.35, -0.9), 6.0]], ORANGE, 1.0, 0.3, 0.3)
	scent.of = dish
	scent.stream(3.0)
	_look(Vector3(3.6, 1.2, 0.0), 1.1)
	_hers(true)
	_hush(0.0, 1.0)
	await _wait(1.2)
	_shot("20f_before_she_is_here")
	voice.say("n_first")
	await _wait(1.4)
	_walk(ruth, [Vector3(4.1, 0, 0.0), Vector3(2.6, 0, -0.05), Vector3(1.5, 0, -0.06), Vector3(1.5, 0, -0.46)], 0.85)
	await _wait(0.3)
	var t := 0.0
	while not ruth.nav_path.is_empty() and t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		_looks_after(ruth)
	_face(ruth, DISH_AT)
	_look(DISH_AT + Vector3(0, 0.1, 0), 0.9)
	scent.fade(2.5)
	await _wait(0.35)
	await _sets_down(ruth, dish, Transform3D(Basis(), DISH_AT), 0.8)
	_sfx("land_mug", DISH_AT, [dish], -8.0)
	knife.reparent(main.house, true)
	main.you.Held.forget(dish)
	await _takes(ruth, knife, true, 0.5)
	for turn in [-0.5, 0.5]: # two cuts, all the way through
		var cut: Array = ruth.with(knife, true, Transform3D(Basis(Vector3.UP, PI * 0.5 + turn), DISH_AT + Vector3(0, 0.06, 0.02)))
		cut[1]["t"] = 0.35
		ruth.hold_at[true] = cut
		await _wait(0.4)
		_sfx("scrape", DISH_AT, [dish], -6.0)
		await _wait(0.25)
	ruth.hold_at.erase(true)
	await _wait(0.2)
	await _shot("20g_her_cake")
	await voice.say("r_cake")
	_hers(false)
	_seen.clear()
	may_use = true
	await _wait_event("use", "E     EAT", 9.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	main.you.hold_at.clear()
	_hers(true) # (she hums it standing there, all the while)
	await main.you.forks(fork, bite, Vector3(0, 0.01, 0), 0.6)
	_sfx("fork", DISH_AT, [dish], -4.0)
	_look(Vector3(1.2, 1.12, -2.0), 1.2)
	await main.you.lifts(fork, 0.0, 0.8)
	await _wait(0.5)
	await main.you.lifts(fork, 1.0, 0.35)
	_off_the_fork(bite)
	main.you.Held.forget(dish)
	_rests(fork)
	await _the_best_thing()
	await _it_was_moms(dish, pieces, seat)


## The head follows somebody who walks by, as heads do: not every frame, and never quite.
var _after_t := 0.0

func _looks_after(p: Node3D) -> void:
	_after_t -= get_process_delta_time()
	if _after_t <= 0.0:
		_after_t = 0.75
		_look(p.global_position + Vector3(0, 1.05, 0), 0.8)


## It does not stay down there, like the others. Everything else goes out, and there is only this.
func _the_best_thing() -> void:
	var feast: Node3D = main.feast
	feast.opens(DISH_AT)
	_hush(0.85, 1.5)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(feast, "dark", 1.0, 1.3) # (all the way: then nothing else has to be drawn)
	for i in 3:
		main.taste.chew("cake", i / 2.0)
		feast.bites()
		var grows := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		grows.tween_property(feast, "wide", [0.55, 0.95, 1.35][i], 0.9)
		grows.tween_property(feast, "lit", [0.45, 0.8, 1.0][i], 0.9)
		await _wait(0.75)
		if i == 1:
			_shot("20h_an_orange")
		await _wait(0.45)
	await _letter("M", {"goal": func(): return main.player.camera.global_transform * Vector3(0, -0.4, -0.9), "hue": 0.07, "wide": Vector2(0.3, 0.3), "patience": 9.0, "dim": 0.5})
	feast.bites()
	_sting("riser", -14.0)
	var goes := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	goes.tween_property(feast, "dark", 1.0, 0.3)
	goes.tween_property(feast, "burst", 1.0, 2.6)
	goes.tween_property(feast, "wide", 3.4, 2.6)
	goes.tween_property(feast, "wood", 1.0, 3.4)
	goes.tween_property(feast, "fruit", 1.0, 2.4).set_delay(1.6)
	goes.tween_property(feast, "bloom", 1.0, 2.6).set_delay(2.2)
	goes.tween_property(feast, "falling", 1.0, 2.0).set_delay(3.2)
	_look(main.player.camera.global_position + Vector3(0.15, 0.55, -1.1), 2.6)
	await _wait(1.3)
	_shot("20i_it_bursts")
	await _wait(2.5)
	_shot("20j_the_tree")
	await voice.say("n_orange")
	await _wait(1.2)
	main.taste.swallow()
	await _wait(feast.goes_down())
	var back := create_tween()
	back.tween_property(feast, "dark", 0.0, 0.9)
	_look(DISH_AT + Vector3(0, 0.25, 0), 1.0)
	_hush(0.3, 1.0)
	await _wait(1.0)
	feast.stops()
	main.taste.stop()


## And then somebody says whose it is.
func _it_was_moms(dish: Node3D, pieces: Array, seat: Vector3) -> void:
	_look(_head(danny), 0.7)
	await voice.say("d_moms")
	_hers(false) # (she had not noticed that she was doing it)
	danny.life.hold = true
	ruth.life.hold = true
	_hush(1.0, 0.3)
	father.watch = danny.head
	await _wait(1.3)
	_look(_head(father), 0.9)
	await voice.say("f_whose")
	await _wait(1.1)
	father.watch = main.player.camera
	await voice.say("f_pass")
	_look(DISH_AT + Vector3(0, 0.03, 0), 0.9)
	_seen.clear()
	may_use = true
	await _wait_event("use", "E     PASS IT TO HIM", 7.0, func(): voice.say("f_mara"), 16.0)
	may_use = false
	cinema.prompt("")
	var fork := _prop("YourFork")
	main.you.stops()
	if main.you.has_thing(fork): # (both hands for the dish)
		main.you.let_go(fork, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.12), FORK_AT))
		await _wait(0.35)
	main.you.hold(dish, true, {"t": 0.5})
	await _wait(0.6)
	await _sets_down(main.you, dish, Transform3D(Basis(), HIS_NOW), 1.1)
	_sfx("scrape", HIS_NOW, [dish], 0.0)
	await _shot("20k_you_give_it_to_him")
	_look(_head(father), 0.9)
	# he does not ask who wants some
	father.watch = null
	father.life.hold = false
	_the_knife(seat)
	for i in [3, 2, 4, 1, 5, 0]:
		var piece: Node3D = pieces[i]
		# with his fingers, and all of it at once
		father.hold_at[true] = father.reach_for(piece, true)
		father.life.act_out([{"t": 0.45, "lean": 0.5}, {"t": 0.45, "mouth": 0.6, "lean": 0.3}, {"t": 0.8, "chew": true, "mouth": 0.15}])
		await _wait(0.45)
		_sfx("fork", dish.global_position, [dish], -3.0)
		father.hold(piece, true)
		var to: Array = father.with(piece, true, [father.head, Vector3(0, -0.06, -0.12)])
		to[1]["t"] = 0.4
		father.hold_at[true] = to
		await _wait(0.44)
		father.let_go(piece)
		main.sound_sight.stop_smelling([piece])
		piece.global_position = Vector3(0, -30, 0)
		father.figure.breathe_out(0.6)
		if i == 4:
			_shot("20l_all_of_it")
		await _wait(0.35)
	father.hold_at.erase(true)
	main.you.Held.forget(dish)
	for i in 3:
		_sfx("scratch", dish.global_position, [dish], 2.0)
		await _wait(0.4)
	hum.play() # and then he hums what she has been humming
	_his_tune("hum_ruth")
	await _wait(0.8)
	await voice.say("n_ate")
	await _until(func(): return ruth.act == "sit", 24.0) # (he hums until she sits where he wants her)
	await _wait(0.6)
	hum.stop()
	_his_tune("hum_loop")
	danny.life.hold = false
	ruth.life.hold = false
	_hush(0.3, 1.0)


## She is standing behind you, and she still has it in her hand. Everybody can hear that she does not move.
func _the_knife(seat: Vector3) -> void:
	var knife := _prop("Knife")
	await _wait(1.6)
	await voice.say("f_hurt")
	_look(_head(ruth), 0.8)
	main.live.touch(knife, 2.4)
	await _wait(1.5)
	await voice.say("n_toolong")
	ruth.life.hold = false
	await _walk(ruth, [Vector3(1.5, 0, -0.06), Vector3(4.6, 0, 0.0), Vector3(10.4, 0, 0.0), Vector3(12.3, 0, 0.05), Vector3(12.92, 0, 0.05)], 1.8)
	_face(ruth, KNIFE_HOME.origin)
	await _lays(ruth, knife, KNIFE_HOME, 0.5)
	knife.global_transform = KNIFE_HOME
	_sfx("land_metal", KNIFE_HOME.origin, [knife], 6.0) # (you hear where)
	await _walk(ruth, [Vector3(12.3, 0, 0.05), Vector3(10.4, 0, 0.0), Vector3(4.6, 0, 0.0), Vector3(2.45, 0, -0.18)], 1.8)
	await _walk_back(seat)


## Ruth goes back to her place.
func _walk_back(seat: Vector3) -> void:
	ruth.life.hold = false
	await _walk(ruth, [Vector3(2.45, 0, -0.18), Vector3(2.74, 0, -1.3), Vector3(2.5, 0, -2.2)], 0.9)
	await _sits_down(ruth, seat, Vector3(1.95, 0, 0))


## What somebody carries in both hands: down with it, and both hands go along.
func _sets_down(p: Node3D, thing: Node3D, there: Transform3D, seconds: float) -> void:
	var h = thing.get_meta("holder")
	var from_at: Transform3D = h.local
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var to: Transform3D = p.frame().affine_inverse() * there
		var on := from_at.interpolate_with(to, k)
		on.origin.y += 0.07 * sin(PI * k)
		h.local = on, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished
	p.let_go(thing)
	thing.global_transform = there
