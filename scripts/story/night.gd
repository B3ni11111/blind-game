extends "res://scripts/story/records.gd"

# --- 8. The house at night ----------------------------------------------------
# Who wants what:
#   the father  counts them: a knock on every door, at half past ten and again at three. Somebody left
#               once. He hums while all is well; the keys jingle on the washing machine all night, and
#               when that stops, he knows. He turns the whole house off, and looks for you with his tongue.
#   Ruth        has everything ready but somebody who can walk through this house in the dark. She does
#               not know what is under the hollow board. She thinks their mother went without them.
#   Danny       is to be asleep. He answers for all of them, and when that is not enough, he plays the song.
#   you         said yes.

const FUSE_BOX := Vector3(5.75, 1.55, 0.55)   # on the hallway wall


const AT_THE_BOX := Vector3(5.75, 0.0, 0.08)


func _at_night() -> void:
	_close_all_doors()
	if main.keys.get_parent() != main.house:
		main.keys.reparent(main.house, true)
	main.keys.global_position = KEYS_AT
	main.keys.rotation = Vector3.ZERO
	_his_shelf()
	_what_is_left()
	danny.foot_sound = "step_soft" # (he is dry, and in his socks)
	ruth.foot_sound = "step_soft"
	_click_t = 9.0
	main.coin = true # (he gave it to you by the fire)
	if from == "three": # (the end of it only)
		main.power(false)
		main.place_player(Vector3(-1.9, 0.05, 1.95), Vector3(-1.75, 0, 3.0), true)
		main.take(main.keys)
		_put(father, Vector3(1.0, 0, 0.4), Vector3(-1.9, 0, 1.9))
		cinema.black(0.0, 0.5)
		await _three_o_clock()
		_night = ""
		return
	if from == "dark":
		main.had_keys = true
	if not main.again and not from in ["keys", "dark", "shoes", "knocks", "left", "round"]:
		_under_the_board()
		if not from in ["two", "board"]:
			await _the_count()
		await _ruth_wakes_you()
		await _the_hollow_board()
	else:
		main.house.door_chair.global_position = Vector3(7.45, F, -1.45)
		main.house.toggle_door(main.house._doors["GuestDoor"])
		main.place_player(Vector3(6.4, F + 0.05, -2.2), Vector3(6.45, F, -0.7), true)
		if main.had_keys: # (caught on the way out: from the moment you had them)
			main.place_player(Vector3(13.2, 0.05, -3.5), Vector3(12.05, 0, -2.6), true)
			main.house.toggle_door(main.house._doors["LaundryDoor"])
	if from in ["shoes", "knocks", "round"]: # (a test: you are down there already)
		main.place_player(Vector3(-1.9, 0.05, 1.6), Vector3(-3.5, 0, -2.3), true)
	main.release_player()
	cinema.bars(false)
	may_use = true
	if main.had_keys:
		main.take(main.keys)
	else:
		_on_his_round()
	if cinema._black.color.a > 0.0:
		_hush(0.0, 1.0)
		await cinema.black(0.0, 1.2)
	if not main.had_keys:
		if not main.again:
			await _wait(0.85)
			voice.say("n_hums")
			await _wait(6.0)
			voice.say("n_jingle")
		_goal("HIS KEYS     ON THE WASHING MACHINE" + ("" if main.had_shoes else "          YOUR SHOES     BY THE TALL CLOCK"), func(): return _seen.has("keys"), 9.0)
		if bot:
			_bot_night()
		await _until(func(): return _seen.has("keys"), 1.0e9)
		await _shot("73_keys")
		main.had_keys = true
		await voice.say("n_keys")
	elif bot:
		_bot_dark()
	await _lights_out()
	while true:
		await _until(func(): return _seen.has("exit"), 1.0e9)
		if main.had_shoes:
			break
		_seen.erase("exit")
		voice.say("n_noshoes")
	_looking = false # (from here on there is no time for that)
	for n in LEFT:
		_prop(n).remove_meta("tell")
	await _three_o_clock()
	_night = ""


## Your shoes, which he keeps "till morning": by the tall clock, in the room nobody eats in. He has cleaned
## them. You find them by the slow ticking, and then by the polish. The keys or these first: as you like.
const SHOES_AT := Vector3(-7.95, 0.0, 0.6)

func _his_shelf() -> void:
	if main.had_shoes or from == "three":
		main.had_shoes = true
		return
	var shoes := _prop("YourShoes")
	shoes.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), SHOES_AT)
	shoes.set_meta("tell", "shoes")
	main.sound_sight.add_smell([shoes], main.house.POLISH)
	await _until(func(): return _seen.has("shoes"), 1.0e9)
	main.had_shoes = true
	shoes.remove_meta("tell")
	main.sound_sight.stop_smelling([shoes])
	_sfx("cloth", shoes.global_position, [shoes], 2.0)
	await _shot("73b_your_shoes")
	_put_away("YourShoes") # (on your feet: you are quiet in them all the same)
	await voice.say("n_myshoes")


## Nobody sends you to these. Whoever lets a hand go along the wall finds them, and knows a little more of
## who lives here. Each of them once.
const LEFT := {"MarksDanny": "n_marks", "MarksRuth": "n_marks", "DogCollar": "n_collar", "RuthSchoolBag": "n_satchel"}
var _said := {}
var _looking := false

func _what_is_left() -> void:
	if from == "three":
		return
	_looking = true
	for n in LEFT:
		_prop(n).set_meta("tell", LEFT[n])
	_prop("MarksDanny").set_meta("touch_tint", BLUE)
	_prop("MarksRuth").set_meta("touch_tint", YELLOW)
	for id in ["n_marks", "n_collar", "n_satchel"]:
		if not _said.has(id):
			_found_one(id)


func _found_one(id: String) -> void:
	await _until(func(): return _seen.has(id) or not _looking, 1.0e9)
	if not _looking:
		return
	_said[id] = true
	if id == "n_marks": # (his in blue, hers in yellow)
		main.live.touch(_prop("MarksRuth"), 6.0, YELLOW)
		main.live.touch(_prop("MarksDanny"), 6.0, BLUE)
		_sfx("flick", _prop("MarksDanny").global_position, [], -6.0)
	else:
		var it := _prop("DogCollar" if id == "n_collar" else "RuthSchoolBag")
		live_touch(it, 5.0)
		_sfx("cloth", it.global_position, [it], -4.0)
	for n in LEFT:
		if LEFT[n] == id:
			_prop(n).remove_meta("tell")
	get_tree().create_timer(0.9, false).timeout.connect(func(): _shot("74_" + id))
	await voice.say(id)


## She goes along the corridor to his room, and stays there with him until the front door opens.
func _ruth_fetches_danny() -> void:
	await _walk(ruth, [Vector3(14.02, F, -0.1)], 1.15)
	var kids: Node3D = main.house._doors["KidsDoor"]
	_face(ruth, Vector3(14.05, F, -2.0))
	await _wait(0.4)
	if not kids.get_meta("open"):
		await _opens(ruth, kids)
	await _wait(0.4)
	await _walk(ruth, [Vector3(14.0, F, -0.9), Vector3(13.95, F, -1.5)], 1.0)
	_face(ruth, Vector3(13.9, F, 0.0))
	await _wait(0.5)
	if kids.get_meta("open"):
		await _opens(ruth, kids, false)
	await _wait(0.8)
	if _night != "":
		_away(ruth) # (behind a closed door)


## Someone leans on the other side of a door that has a chair under its handle.
func _push_door(hinge: Node3D, chair: Node3D, degrees: float, slide: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(hinge, "rotation_degrees:y", degrees, 0.16)
	tw.parallel().tween_property(chair, "position:z", chair.position.z - slide, 0.18)
	tw.tween_interval(0.5)
	tw.tween_property(hinge, "rotation_degrees:y", 0.0, 0.35)


func _on_his_round() -> void:
	_put(father, NIGHT_ROUND[0][0], Vector3(7, 0, 0))
	main.stalker.start_round(NIGHT_ROUND, 6.0)
	main.fear.npc = father
	_night = "hum"
	hum.play()


# What he does on his round. He cannot sleep, so he goes and sees that everything is where it belongs: the knife
# on its board, your shoes by the clock (he has cleaned them; he does it again), the front door shut. Each of
# these sounds like itself: you can hear where he is, and about how long he will be there. And what you have
# taken is not where it belongs.
const DOOR_LOCK := Vector3(-1.64, 0.97, 2.99)
var _knows := ""                 # what he has found out by himself (then he does not hum, until he has tried the door)
var _missed := {}                # what he has found gone: each of them once

## He is where his round has brought him, and nothing has come between.
func _in_peace() -> bool:
	return _night == "hum" and main._ending == "" and main.stalker.enabled and main.stalker.state == 0


func at_his_place(what: String) -> void:
	if not _in_peace():
		return
	match what:
		"knife":
			var knife := _prop("Knife")
			if knife.global_position.distance_to(KNIFE_HOME.origin) > 0.4:
				_it_is_gone(what, "THE KNIFE IS")
				return
			_face(father, knife.global_position)
			await _wait(0.9)
			if not _in_peace():
				return
			father.hold_at[true] = [knife.global_position + Vector3(-0.02, 0.05, 0), {"grip": 0.012, "palm": Vector3.DOWN, "t": 0.5}]
			await _wait(0.55)
			for i in 2: # it lay a little askew
				_sfx("fork", knife.global_position, [knife, _prop("CuttingBoard")], -3.0 - 4.0 * i)
				create_tween().tween_property(knife, "rotation:y", KNIFE_HOME.basis.get_euler().y + (0.16 if i == 0 else 0.0), 0.16)
				await _wait(0.5)
			father.hold_at.erase(true)
		"shoes":
			var shoes := _prop("YourShoes")
			if main.had_shoes:
				_it_is_gone(what, "YOUR SHOES ARE")
				return
			_face(father, shoes.global_position)
			await _wait(0.8)
			if not _in_peace() or main.had_shoes:
				return
			shoes.remove_meta("tell") # (you do not get them out of his hands)
			await _takes(father, shoes, true, 0.7)
			for i in 6: # with his sleeve. They are clean
				if not _in_peace():
					break
				father.hold_at[false] = [[shoes, Vector3(0.02, 0.1, -0.05 + 0.1 * (i % 2))], {"grip": "flat", "palm": Vector3.DOWN, "t": 0.3}]
				await _wait(0.3)
				_sfx("cloth", shoes.global_position, [shoes], -1.0)
				if i == 2:
					_shot("73c_clean_shoes")
				await _wait(0.45)
			father.hold_at.erase(false)
			var there := Transform3D(Basis(Vector3.UP, PI / 2), SHOES_AT)
			if _in_peace():
				await _lays(father, shoes, there, 0.8)
				_sfx("flick", shoes.global_position, [shoes], -6.0)
			else: # (there was something: down with them)
				father.let_go(shoes, there)
			shoes.set_meta("tell", "shoes")
		"door":
			_face(father, DOOR_LOCK)
			await _wait(0.8)
			if not _in_peace():
				return
			father.hold_at[true] = [DOOR_LOCK + Vector3(0.0, 0.0, -0.06), {"grip": 0.014, "palm": Vector3.DOWN, "t": 0.4}]
			await _wait(0.5)
			_sfx("door_locked", DOOR_LOCK, [main.front_door], 0.0)
			await _wait(0.7)
			father.hold_at.erase(true)
			if _knows != "" and _in_peace(): # it is shut, and the keys jingle. So nobody has gone
				_knows = ""
				hum.play()


## It is not there. He stands, and listens; then he looks where a child would hide, and then whether the door is shut.
func _it_is_gone(what: String, says: String) -> void:
	if _missed.has(what):
		return
	_missed[what] = true
	await _wait(1.0)
	if not _in_peace():
		return
	var told := _stopped_once
	_line_wait = 15.0 # (nothing else is said now)
	main.stalker.pricks_up()
	_knows = "HE HAS SEEN THAT %s GONE. STAND STILL" % says
	await _wait(1.2 if told else 3.0)
	if main._ending == "" and _knows != "":
		voice.say("f_mara")


## The jingling has stopped. He noticed. He walks to the fuse box, and turns the house off.
func _lights_out() -> void:
	main.stalker.enabled = false
	father.nav_path = PackedVector3Array()
	hum.stop()
	_has_looked = false
	_hush(0.6, 3.0)
	_dread(-16.0, 7.0)
	if main.again and main.stalker.state != 0 or father.global_position.y < -5.0:
		_put(father, AT_THE_BOX, FUSE_BOX)
	else:
		await _wait(1.3)
		if not _stopped_once:
			_stopped_once = true
			voice.say("n_stopped")
		await _wait(1.5)
		_night = "box"
		father.pace = 1.2
		father.act = ""
		father._pause = 0.0
		father.follow(main.stalker.way(father.global_position, AT_THE_BOX))
		var t := 0.0
		while not father.nav_path.is_empty() and t < 30.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if main.stalker.at_you():
				main._caught()
				return
		_face(father, FUSE_BOX)
		await _wait(0.6)
	var lever := _prop("FuseLever")
	if not lever.has_meta("home"):
		lever.set_meta("home", lever.transform)
	father.hold_at = {true: [[lever, Vector3(0, 0.03, -0.02)], {"grip": 0.024, "tip": father.arms.fist(true, 0.022), "aim": Vector3(0.2, 0.3, 1), "t": 0.55}]}
	await _wait(0.65)
	create_tween().tween_property(lever, "position:y", lever.position.y - 0.09, 0.09)
	await _wait(0.07)
	_sfx("power_cut", FUSE_BOX, _parts(["FuseBox", "FuseLever"]), 4.0)
	get_tree().create_timer(0.5, false).timeout.connect(func(): father.hold_at = {})
	main.power(false)
	_hush(1.0, 0.7)
	_night = "dark"
	_ambush_t = 0.0
	main.fear.npc = null
	_face(father, Vector3(12, 0, 0))
	father.act = "still" # with his head on one side. Only a click will show him
	await _wait(1.5)
	await voice.say("n_off")
	await _shot("32_dark")
	if _night == "dark":
		_goal(("" if main.had_shoes else "YOUR SHOES, BY THE TALL CLOCK.     THEN ") + "THE FRONT DOOR" + ("     RIGHT CLICK: THROW HIS COIN" if main.coin else ""), func(): return _seen.has("exit"), 7.0)


## You clicked in the dark. If he is where the echo reached, there he is.
func _ambush_seen() -> void:
	var d: float = father.global_position.distance_to(main.player.global_position)
	if d > 4.3 or absf(father.global_position.y - main.player.global_position.y) > 1.0 or main.sound_sight.occlusion(father.global_position) < 0.9:
		return # (he may have heard it all the same: `noise`)
	_night = "seen"
	await _wait(0.42) # the ring has to reach him
	_sting("sting_soft", 3.0)
	_look(_head(father), 0.3)
	_shot("33_standing_there")
	_ambush_over(1.5, "f_there", main.player.global_position)


## A noise, while he stands and listens. If he heard it, he goes there without a word: so
## throw something, if you want him somewhere else.
func noise(pos: Vector3, radius: float) -> void:
	if _night != "" and main.stalker.can_hear(pos, radius): # (for the line at the top: what it was)
		_heard_what = main.noise_was if pos.distance_to(main.player.global_position) < 2.0 else "SOMETHING OVER THERE"
	if _night == "dark" and _ambush_t > 1.0 and main.stalker.can_hear(pos, radius):
		_ambush_over(1.2, "", pos)


var _heard_what := "YOU"

## What he is doing, and what that asks of you: nobody should have to guess the rules of it.
func _how_he_is() -> void:
	var text := ""
	var warn := false
	if main._ending == "" and not cinema.shut:
		match _night:
			"hum", "hunt":
				warn = true
				if main._hide:
					text = "HIDDEN. WAIT UNTIL HE HAS GONE BY" if not _has_looked else "HE IS LISTENING FOR YOU. DON'T MOVE"
				elif _knows != "" and _night == "hum":
					text = _knows
				elif main.stalker.enabled and main.stalker.state != 0:
					text = "HE HEARD %s. STAND STILL" % _heard_what
				elif _night == "hunt":
					text = "HE IS LOOKING FOR YOU. WHEN HE BREATHES IN, HIDE"
				elif hum.playing:
					warn = false
					text = "HE IS HUMMING: HE HAS NOT HEARD YOU. WALK, DON'T RUN"
				else:
					text = "THE HUMMING STOPPED. STAND STILL"
			"box":
				warn = true
				text = "THE HUMMING STOPPED. STAND STILL"
			"dark":
				text = "NO LIGHT. HE HAS ONLY HIS EARS, AND YOUR CLICKS REACH THEM"
	cinema.status(text, warn)


func _ambush_over(delay: float, line: String, heard: Vector3) -> void:
	_night = "seen"
	await _wait(delay)
	if line != "":
		voice.say(line)
		await _wait(0.7)
	father.act = ""
	main.fear.npc = father
	main.stalker.start_round(NIGHT_ROUND, 3.0, 1)
	_night = "hunt"
	main.stalker.hear(heard, 60.0)


## He pulls the door of your hiding place open.
func found_you() -> void:
	main.sound_sight.hush = 1.0
	hum.stop()
	_one_breath()
	await _wait(0.5)
	voice.say("f_foundyou")
	await _wait(1.25)


## What he does with what he hears (stalker.gd's signals).
func he_heard() -> void:
	if not _night in ["hum", "hunt"]:
		return
	hum.stop()
	_has_looked = false
	_knows = "" # (a noise: now it is that)
	if not _stopped_once and _night == "hum":
		_stopped_once = true
		voice.say("n_stopped")
		_line_wait = 9.0
	elif _line_wait <= 0.0:
		_line_wait = 15.0
		voice.say(["f_canhear", "f_mara"].pick_random())


func he_gave_up() -> void:
	if not _night in ["hum", "hunt"]:
		return
	if not _has_looked and _looks_where_one_hides():
		return
	if _knows != "" and _night == "hum": # (no hum until he has tried the door)
		_knows = "HE IS GOING TO SEE IF THE FRONT DOOR IS SHUT"
		main.stalker.goes_on_to("door")
		return
	if randf() < 0.6:
		await voice.say("f_pipes")
	if _night in ["hum", "hunt"] and main.stalker.state == 0 and main._ending == "":
		hum.play()


var _has_looked := false

## Before he goes back to his round he tries the nearest place where a child would hide, and knocks on it.
## Whoever is in there and keeps still is not found. Whoever moves, is.
func _looks_where_one_hides() -> bool:
	var at: Vector3 = father.global_position
	var best: Node3D = null
	var near := 5.5
	for n: Node3D in get_tree().get_nodes_in_group("interactive"):
		if not (String(n.name).contains("Wardrobe") or n.name == "TableCloth") or not n.has_meta("hide"):
			continue
		var d := Vector2(n.global_position.x - at.x, n.global_position.z - at.z).length()
		if absf(n.global_position.y - at.y) < 1.5 and d < near and main.house.room_at(n.global_position) == main.house.room_at(at + Vector3(0, 0.3, 0)):
			near = d
			best = n
	if best == null:
		return false
	var table := best.name == "TableCloth"
	var front := best.global_position + (Vector3(0, 0, 1.28) if table else best.global_basis.z * 0.3)
	var out := (front - best.global_position).normalized()
	var stands := front + out * 0.42
	stands.y = at.y
	_has_looked = main.stalker.look_into(stands, _knocks_on.bind(best, front + Vector3(0, 0.0 if table else 0.2, 0)))
	return _has_looked


func _knocks_on(what: Node3D, at: Vector3) -> void:
	_face(father, what.global_position)
	await _wait(0.6)
	if not _night in ["hum", "hunt"] or main._ending != "" or main.stalker.state != main.stalker.LISTEN:
		return
	await _raps(father, 2, at, "knock", [what], 2.0)
	_shot("75c_he_knocks_on_it")
	if main._hide == what: # (you are in it. He has his ear on the wood)
		main._shock = maxf(main._shock, 0.6)
		_sting("sting_soft", -2.0)


## The keys lie on the running washing machine and jingle: that is how you find them.
func _keys_jingle(delta: float) -> void:
	if _seen.has("keys"):
		return
	_jingle_t -= delta
	if _jingle_t <= 0.0:
		_jingle_t = randf_range(2.2, 3.4)
		_sfx("keys_jingle", KEYS_AT, [main.keys])


func _bot_night() -> void:
	if from == "knocks": # (a test: you are in the wardrobe, and he has heard something in that room)
		await _bot_go(Vector3(3.45, 0, -1.6))
		await _look(Vector3(3.45, 1.1, -2.35), 0.3)
		_press(KEY_E)
		await _wait(1.5)
		_put(father, Vector3(2.4, 0, 0.6), Vector3(0, 0, 0))
		main.stalker.start_round(NIGHT_ROUND, 30.0)
		main.stalker.hear(Vector3(1.0, 0, 1.0), 60.0)
		for i in 9:
			await _wait(1.5)
			print("bot: hidden ", main._hide != null, ", he is at ", father.global_position.snappedf(0.01), " state ", main.stalker.state, " looked ", _has_looked, " ending [", main._ending, "]")
		return
	if from == "round": # (a test: you are under the big table, and he comes to your shoes. Then once more, and they are gone)
		await _bot_go(Vector3(-6.3, 0, 1.95))
		await _look(Vector3(-6.3, 0.7, 1.4), 0.3)
		_press(KEY_E)
		await _wait(1.2)
		for gone in [false, true]:
			if gone:
				_seen["shoes"] = 1
			_put(father, Vector3(-3.4, 0, -2.0), SHOES_AT)
			main.stalker.start_round(NIGHT_ROUND, 0.3, 3)
			for i in 52 if gone else 24:
				await _wait(1.0)
				if i in [7, 9, 11]:
					_look(Vector3(-7.5, 0.75, 1.0), 0.4)
				if gone and i == 40: # (and the knife)
					_put(father, Vector3(11.5, 0, 0.5), KNIFE_HOME.origin)
					main.stalker.start_round(NIGHT_ROUND, 0.3, 0)
				if i % 2 == 0:
					print("bot: hidden ", main._hide != null, ", he is at ", father.global_position.snappedf(0.1), " state ", main.stalker.state, ", he hums ", hum.playing, ", [", _knows, "], the shoes ", _prop("YourShoes").global_position.snappedf(0.01), " the knife ", snappedf(_prop("Knife").rotation.y, 0.01), " in his hand ", father.hold_at.size())
		return
	if from == "left": # (a test: what nobody sends you to)
		for a in [["MarksDanny", Vector3(13.45, F, 0.15), 1.2], ["RuthSchoolBag", Vector3(14.4, F, 2.1), 0.3], ["DogCollar", Vector3(12.35, 0, 4.1), 1.6]]:
			main.place_player(a[1] + Vector3(0, 0.05, 0), _prop(a[0]).global_position, true)
			main.release_player()
			await _look(_prop(a[0]).global_position + Vector3(0, 0.15 if a[0] == "RuthSchoolBag" else 0.0, 0), 0.4)
			await _wait(0.3)
			_press(KEY_E)
			await _wait(6.0)
		return
	if from == "shoes":
		await _bot_shoes()
		print("bot: shoes ", main.had_shoes)
	await _bot_go(Vector3(13.6, 0, -3.3))
	await _look(KEYS_AT, 0.4)
	_press(KEY_E)
	await _bot_dark()


const KIDS_DOOR := Vector3(13.95, 2.7, -0.7)
const HERS := Vector3(12.45, 2.7, 0.7)
const YOURS := Vector3(6.45, 2.7, -0.7)
const YELLOW := Color(1.0, 0.82, 0.25)
const BLUE := Color(0.35, 0.6, 1.0)
const RED := Color(1.0, 0.16, 0.1)

func _knock_at(door: Vector3, inside: float, tint: Color, db := 0.0) -> void: # `inside`: from which side of it
	_cover = 1.3
	main.law.happen("knock", door + Vector3(0.1, 1.15, inside), {"db": db, "tint": tint})
	main.sound_sight.flash([main.house._doors[{KIDS_DOOR: "KidsDoor", HERS: "RuthDoor", YOURS: "GuestDoor"}[door]]], 1.0, tint)
	var all: bool = main.sound_sight.whole # (seen from far away it has to be bigger)
	main.sound_sight.pulse(door + Vector3(0.1, 1.15, inside * 2.0), 1.6 if all else 1.3, 4.5 if all else 2.8, 1.8 if all else 1.2)
	main.sound_sight.pulse(door + Vector3(0.1, 1.15, -inside * 2.0), 1.4 if all else 0.7, 4.0 if all else 1.7, 1.8 if all else 0.9)


## Half past ten. One knock on every door, and he wants to hear one back.
func _the_count() -> void:
	var door: Node3D = main.house._doors["GuestDoor"]
	var hinge: Node3D = door.get_parent()
	var chair: Node3D = main.house.door_chair
	var there := Vector3(6.66, F, -1.0)
	chair.global_position = there
	main.place_player(Vector3(5.95, F + 0.05, -2.75), Vector3(6.6, F, -0.7), true, 0.95) # on the edge of the bed
	_put(father, Vector3(14.4, 0, 3.9), Vector3(16, 0, 4))
	_hush(0.0, 3.0)
	main.weather.thunder(0.9)
	await cinema.card("HALF PAST TEN", "THE COUNT", 1.8)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	_sfx("chair_creak", there + Vector3(0, 0.5, 0), [chair, door], 5.0) # you put it there yourself, as Ruth told you
	await _wait(0.3)
	await _shot("70_the_chair")
	await _wait(0.75)
	_look(door.global_position + Vector3(0.2, 0.1, 0), 1.2)
	father.step_scale = 1.6
	_hush(0.6, 5.0)
	await _goes(father, Vector3(15.9, F, 0.1), 1.2, 8.0, RED) # up the stairs, all of them
	_loud(voice._mouths["father"], 16.0)
	var stops := [[KIDS_DOOR, 0.62, "f_one", BLUE], [HERS, -0.62, "f_two_c", YELLOW], [YOURS, 0.62, "f_three", Color.WHITE]]
	for i in 3:
		var d: Vector3 = stops[i][0]
		await _walk(father, [Vector3(d.x, F, d.z + stops[i][1])], 1.05)
		_face(father, d)
		await _wait(0.5)
		var inside := signf(stops[i][1])
		await _raps(father, 1, d + Vector3(0.1, 1.15, inside * 0.03), "", [], 0.0, true, func():
			_knock_at(d, inside * 0.08, RED, 4.0)
			if i == 2:
				get_tree().create_timer(0.12, false).timeout.connect(func(): _shot("70a_a_knock_on_your_door")))
		await _wait(0.3)
		await voice.say(stops[i][2])
		await _wait(0.5)
		if i < 2:
			_knock_at(d, -signf(stops[i][1]) * 0.08, stops[i][3], -2.0)
			await _wait(0.9)
	_dread(-18.0, 3.0)
	may_use = true
	_seen.clear()
	if bot:
		await _wait(0.85)
	await _wait_event("use", "E     KNOCK BACK", 6.5, func(): voice.say("f_three2"), 26.0)
	may_use = false
	cinema.prompt("")
	# up, and to the door. Between you and him there is that, and a chair
	var knuckles := YOURS + Vector3(0.1, 1.15, -0.026)
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.8).set_trans(Tween.TRANS_SINE)
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(6.36, F, -1.46)])
	_look(knuckles, 1.1)
	await _until(func(): return main.player.led.is_empty(), 4.0)
	await _wait(0.3)
	get_tree().create_timer(0.62, false).timeout.connect(_shot.bind("70b_you_knock_back"))
	await main.you.knocks(knuckles, Vector3.FORWARD, func(): _knock_at(YOURS, -0.08, Color.WHITE, -2.0))
	await _wait(0.6)
	await voice.say("f_all")
	await _wait(1.35)
	# and then the handle. The door gives a finger's width, and meets the chair
	_look(door.global_position + Vector3(0.24, 0.0, 0), 0.5)
	_push_door(hinge, chair, 1.6, 0.0)
	_sfx("door_locked", door.global_position + Vector3(0.3, 0, 0), [door], -8.0)
	await _wait(1.3)
	_push_door(hinge, chair, 4.0, 0.035)
	_sfx("chair_creak", there + Vector3(0, 0.5, 0), [chair, door], 6.0)
	_loud(breath, 6.0)
	_breathe(Vector2(3.4, 4.6), 0.0)
	await _wait(0.25)
	await _shot("71_the_handle")
	await _wait(1.85)
	await voice.say("f_smart")
	_breathe()
	_dread(-60.0, 4.0)
	await _wait(0.6)
	_loud(breath, BREATH_DB)
	_walk(father, [Vector3(9.0, F, 0), Vector3(15.8, F, 0.0)], 1.0)
	await _wait(1.6)
	hum.play()
	await _wait(1.6)
	main.fear.wander(0.7, 7.0)
	await voice.say("n_counted")
	_loud(voice._mouths["father"], 5.0)
	await cinema.black(1.0, 1.6)
	father.step_scale = 1.0
	hum.stop()
	_away(father)
	chair.global_position = there
	await _wait(1.2)


## Two o'clock. Two knocks, so soft that they are nearly not there.
func _ruth_wakes_you() -> void:
	var door: Node3D = main.house._doors["GuestDoor"]
	var chair: Node3D = main.house.door_chair
	var there := Vector3(6.66, F, -1.0)
	chair.global_position = there
	main.place_player(Vector3(5.95, F + 0.05, -2.75), Vector3(6.6, F, -0.7), true, 0.95)
	_put(ruth, Vector3(6.5, F, -0.12), Vector3(6.5, F, -0.7))
	if from == "board":
		chair.global_position = Vector3(7.45, F, -1.45)
		main.house.toggle_door(door)
		_put(ruth, Vector3(6.3, F, -1.75), main.player.global_position)
		cinema.black(0.0, 0.4)
		_hush(0.15, 0.4)
		return
	await cinema.card("TEN PAST TWO", "", 1.4)
	_hush(0.15, 1.0)
	await cinema.black(0.0, 1.0)
	may_use = true
	var knock := func(): await _raps(ruth, 2, door.global_position + Vector3(0.1, 0.1, 0.03), "knock", [door], -7.0)
	await knock.call()
	await _wait(0.5)
	_loud(voice._mouths["ruth"], 14.0)
	await voice.say("r_wake")
	await _wait_event("use", "E     MOVE THE CHAIR", 7.0, knock)
	_loud(voice._mouths["ruth"], 5.0)
	# both hands on the back of it, and away from under the handle
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 0.8).set_trans(Tween.TRANS_SINE)
	main.player.led_speed = 1.1
	main.player.led = PackedVector3Array([Vector3(6.5, F, -1.62)])
	_look(there + Vector3(0, 0.8, 0), 0.9)
	await _until(func(): return main.player.led.is_empty(), 4.0)
	for right in [true, false]:
		var s := 1.0 if right else -1.0
		main.you.hold_at[right] = [[chair, Vector3(0.15 * s, 0.84, 0.17)], {"grip": 0.016, "tip": main.you.arms.fist(right, 0.014), "palm": Vector3(0, -0.7, 0.7), "t": 0.45}]
	await _wait(0.5)
	for right in [true, false]:
		main.you.hold_at[right][1]["glue"] = true
	_sfx("chair_scrape", there + Vector3(0, 0.3, 0), [chair], -9.0)
	create_tween().tween_property(chair, "global_position", Vector3(7.45, F, -1.45), 1.2).set_trans(Tween.TRANS_SINE)
	main.player.led_speed = 0.62
	main.player.led = PackedVector3Array([Vector3(7.05, F, -1.98)])
	await _wait(0.7)
	await _shot("71b_the_chair")
	await _wait(0.6)
	main.you.hold_at.clear()
	main.player.led_speed = 1.1
	main.player.led = PackedVector3Array([Vector3(6.1, F, -2.7)])
	_look(Vector3(6.45, F + 1.1, -0.7), 1.0)
	await _until(func(): return main.player.led.is_empty(), 4.0)
	await _opens(ruth, door)
	await _wait(0.4)
	ruth.watch = main.player.camera
	await _walk(ruth, [Vector3(6.45, F, -0.95), Vector3(6.28, F, -2.12)], 0.9)
	_face(ruth, main.player.global_position)
	_look(_head(ruth), 0.8)
	# her hand on your arm
	var you: Vector3 = main.player.global_position
	var arm: Vector3 = you + ((ruth.global_position - you) * Vector3(1, 0, 1)).normalized() * 0.15 + Vector3(0, 0.66, 0)
	ruth.hold_at = {true: [arm, {"grip": "cup", "tip": ruth.arms.palm(true), "palm": you + Vector3(0, 0.6, 0) - arm, "t": 0.6}]}
	await _wait(0.62)
	main.scanner.feel(ruth, arm, 5.0, false, 0.42)
	await _wait(0.4)
	_shot("72_ruth_wakes_you")
	await voice.say("r_tonight")
	await voice.say("r_three")
	await _wait(0.3)
	await voice.say("r_board")


## One of the boards out there sounds wrong. She has listened for it for a year. You knock, and hear it.
const BOARD := Vector3(9.35, 2.7, 0.18)
const HALF_BOARD := Vector2(0.31, 0.075)
const SHUT := Transform3D(Basis.IDENTITY, BOARD + Vector3(0, 0.0015, 0))


## What it has kept, between two floors, for longer than you have known Danny: two pairs of small
## shoes, with their heels to whoever opens it, and a key. As long as it is shut it is a piece of floor.
func _under_the_board() -> void:
	var board := _prop("HollowBoard")
	board.global_transform = SHUT
	board.collision_layer = 0
	var across := Basis(Vector3.UP, PI / 2)
	_prop("SmallShoesA").global_transform = Transform3D(across, BOARD + Vector3(-0.15, -0.086, 0.0))
	_prop("SmallShoesB").global_transform = Transform3D(across, BOARD + Vector3(0.09, -0.086, 0.0))
	_prop("GateKey").global_transform = Transform3D(Basis(Vector3.UP, 0.8), BOARD + Vector3(-0.272, -0.084, 0.02))


## Your fingers go round the edge of it, and down.
func _feel_the_hole(seconds: float) -> void:
	var c := [Vector3(-HALF_BOARD.x, 0.012, -HALF_BOARD.y), Vector3(HALF_BOARD.x, 0.012, -HALF_BOARD.y), Vector3(HALF_BOARD.x, 0.012, HALF_BOARD.y), Vector3(-HALF_BOARD.x, 0.012, HALF_BOARD.y)]
	for i in 4:
		main.live.feel_line(PackedVector3Array([BOARD + c[i], BOARD + c[(i + 1) % 4]]), seconds)
		main.live.feel_line(PackedVector3Array([BOARD + c[i], BOARD + c[i] - Vector3(0, 0.098, 0)]), seconds)

func _the_hollow_board() -> void:
	var parts := {}
	for n in ["HollowBoard", "SmallShoesA", "SmallShoesB", "GateKey"]:
		parts[n] = _prop(n)
	ruth.watch = null
	ruth.hold_at = {}
	_walk(ruth, [Vector3(6.45, F, -0.95), Vector3(6.9, F, 0.0), Vector3(10.9, F, 0.25)], 1.1)
	main.release_player()
	cinema.bars(false)
	may_use = true
	_seen.clear()
	cinema.prompt("E     KNOCK ON THE FLOOR OUTSIDE. LISTEN FOR THE HOLLOW BOARD")
	var knocks := 0
	var t := 0.0
	while not _seen.has("board"):
		await get_tree().process_frame
		t += get_process_delta_time()
		if int(_seen.get("use", 0)) > knocks:
			knocks = int(_seen["use"])
			if await _knock_on_the_floor():
				_seen["board"] = 1
			elif knocks == 3:
				cinema.prompt("LOWER, WIDER: YOU ARE CLOSER")
			elif knocks == 8:
				voice.say("r_closer")
		if bot and t > 1.6:
			t = 0.0
			var at: Vector3 = [Vector3(7.2, F, 0), Vector3(8.4, F, 0.1), Vector3(9.0, F, 0.0)][mini(knocks, 2)]
			await _bot_go(at)
			await _look(at.lerp(BOARD, 0.6) if knocks < 2 else BOARD, 0.3)
			_press(KEY_E)
			if knocks == 1:
				get_tree().create_timer(0.75, false).timeout.connect(func(): _shot("72b_knocking"))
	cinema.prompt("")
	may_use = false
	cinema.bars(true, 1.0)
	main.player.seated = true
	_face(ruth, BOARD)
	_walk(ruth, [Vector3(9.95, F, 0.3)], 1.0)
	main.player.led_speed = 0.9
	main.player.led = PackedVector3Array([Vector3(8.84, F, 0.12)])
	_look(BOARD + Vector3(0, 0.05, 0), 0.7)
	await _until(func(): return ruth.nav_path.is_empty(), 3.0)
	_face(ruth, BOARD)
	ruth.become("kneel", 0.8)
	var board: Node3D = parts.HollowBoard
	var beside := Transform3D(Basis(Vector3.UP, 0.12), BOARD + Vector3(0.0, 0.0235, -0.32))
	board.collision_layer = 1
	live_touch(board, 2.5)
	main.weather.thunder(0.8)
	await _wait(0.6)
	# she gets her fingers under the end of it
	var end := {"grip": "edge", "tip": ruth.arms.rim(true), "aim": Vector3(-1, -0.25, 0), "palm": Vector3.UP, "t": 0.5}
	ruth.hold_at = {true: [[board, Vector3(0.3, 0.0, 0.0)], end]}
	await _wait(0.55)
	_sfx("creak", BOARD, [board], -2.0)
	main.scanner.hole(BOARD + Vector3(0, 0.012, 0), HALF_BOARD)
	await _board_goes(board, beside)
	ruth.hold_at = {}
	may_use = true
	await _wait_event("use", "E     PUT YOUR HAND IN", 7.0, Callable(), 14.0)
	may_use = false
	cinema.prompt("")
	# shoes. Small ones. Two pairs
	_look(BOARD + Vector3(0, -0.04, 0), 0.8)
	var feels := {"grip": "cup", "tip": main.you.arms.tips(true), "palm": Vector3(0, -1, 0.3), "aim": Vector3(0.5, -0.8, 0.1), "t": 0.75}
	main.you.hold_at[true] = [BOARD + Vector3(-0.2, 0.0, 0.0), feels.duplicate()]
	await _wait(0.5)
	_feel_the_hole(16.0)
	await _wait(0.4)
	for n in ["SmallShoesA", "SmallShoesB"]:
		main.you.hold_at[true] = [[parts[n], Vector3(0, 0.05, 0.02)], feels.merged({"t": 0.45}, true)]
		await _wait(0.4)
		main.live.touch(parts[n], 16.0, BLUE if n == "SmallShoesA" else YELLOW)
		_sfx("cloth", parts[n].global_position, [parts[n]], 2.0)
		await _wait(1)
	main.fear.wander(0.6, 7.0) # (whose they are takes a moment to think)
	await voice.say("n_shoes")
	await _shot("72c_two_pairs")
	# one of them is hers. She takes it out, and has it in her lap
	var hers: Node3D = parts.SmallShoesB
	main.you.hold_at[true] = [BOARD + Vector3(-0.4, 0.008, 0.1), {"grip": "flat", "tip": main.you.arms.palm(true), "palm": Vector3.DOWN, "aim": Vector3(1, 0, 0.2), "t": 0.6}]
	_look(_head(ruth), 0.9)
	await _takes(ruth, hers, true, 0.9)
	_sfx("cloth", hers.global_position, [], 2.0)
	ruth.hold_at = {true: ruth.with(hers, true, ruth.global_transform * Vector3(0.03, 0.52, -0.3))}
	ruth.glance(hers, 9.0)
	await _wait(1.35)
	await voice.say("r_alone")
	await _wait(1.2)
	await voice.say("r_us")
	await _wait(0.6)
	# (she keeps them: under that big sweater there is room for four shoes. They are on a shelf, years later)
	await _into_pocket(ruth, hers, 0.8)
	_look(BOARD, 0.7)
	await _takes(ruth, parts.SmallShoesA, false, 0.7)
	_sfx("cloth", BOARD, [], 0.0)
	await _into_pocket(ruth, parts.SmallShoesA, 0.8)
	var key: Node3D = parts.GateKey
	live_touch(key, 4.0)
	_sfx("keys_jingle", key.global_position, [key], -10.0)
	await _wait(0.5)
	await _takes(ruth, key, true, 0.6)
	_sfx("keys_jingle", key.global_position, [], -12.0)
	voice.say("r_gate")
	await _into_pocket(ruth, key, 0.8)
	main.you.hold_at.clear()
	# and nobody has been here: the board goes back
	ruth.hold_at = {true: [[board, Vector3(0.3, 0.0, 0.0)], end]}
	await _wait(0.55)
	await _board_goes(board, SHUT)
	main.scanner.hole(Vector3.ZERO, Vector2.ZERO)
	board.collision_layer = 0
	_sfx("flick", BOARD, [board], 4.0)
	ruth.hold_at = {}
	ruth.become("", 0.8)
	await _wait(0.7)
	_look(_head(ruth), 0.6)
	await voice.say("r_eyes")
	await voice.say("r_walk")
	await voice.say("r_clicks")
	await voice.say("r_yours")
	await voice.say("r_go")
	_ruth_fetches_danny()


## One end of it up, over, and down.
func _board_goes(board: Node3D, there: Transform3D) -> void:
	var from_at := board.global_transform
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var up := sin(PI * k)
		board.global_transform = Transform3D(Basis(from_at.basis.get_rotation_quaternion().slerp(there.basis.get_rotation_quaternion(), k)) * Basis(Vector3.BACK, 0.34 * up),
			from_at.origin.lerp(there.origin, k) + Vector3(0, 0.115 * up, 0)), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Your knuckles, where you look. The nearer the hollow, the lower it sounds, and the wider it opens.
func _knock_on_the_floor() -> bool:
	var cam: Camera3D = main.player.camera
	var ahead := -cam.global_basis.z
	var out := Vector3(ahead.x, 0, ahead.z).normalized() * 0.7
	if ahead.y < -0.15:
		out = ahead * ((cam.global_position.y - F) / -ahead.y)
		out.y = 0.0
	var at: Vector3 = main.player.global_position + out.limit_length(1.15)
	at.y = F + 0.01
	var off := Vector2(at.x - BOARD.x, at.z - BOARD.z).length()
	var near := clampf(1.0 - off / 2.6, 0.0, 1.0)
	await main.you.knocks(at, Vector3.UP, func():
		main.law.happen("knock", at, {"db": lerpf(-9.0, 1.0, near), "pitch": lerpf(1.3, 0.55, near), "noise": 1.5})
		main.scanner.add_touch(at, lerpf(0.12, 0.75, near * near), lerpf(0.9, 3.2, near))
		main.sound_sight.pulse(at + Vector3(0, 0.05, 0), lerpf(0.9, 1.9, near), lerpf(1.2, 3.6, near), lerpf(0.7, 2.4, near)))
	return off < 0.42


## With the light off he is as blind as you are. So he does what you do. He has practised.
var _click_t := 9.0

func _he_looks(delta: float) -> void:
	_click_t -= delta
	if _click_t > 0.0 or main._ending != "" or father.global_position.y < -5.0:
		return
	_click_t = randf_range(8.0, 12.0)
	_one_breath() # (you have as long as it takes him to breathe in)
	await _wait(1.0)
	if _night != "hunt" or main._ending != "":
		return
	he_clicks(7.0, 1.7)
	main._shock = maxf(main._shock, 0.35)
	get_tree().create_timer(0.5, false).timeout.connect(func(): _shot("75_not_your_click"))
	if not _his_first:
		_his_first = true
		_sting("sting_soft", -4.0)
		voice.say("n_notmine")
	var from_at: Vector3 = father.head.global_position
	var you: Vector3 = main.player.camera.global_position
	var far := from_at.distance_to(you)
	if main._hide or far > 7.0 or absf(father.global_position.y - main.player.global_position.y) > 1.2:
		return
	var q := PhysicsRayQueryParameters3D.create(from_at, you, 1)
	q.exclude = [main.player.get_rid()]
	if not get_viewport().world_3d.direct_space_state.intersect_ray(q).is_empty():
		return # (something was in the way: to him you are a wall)
	await _wait(far / 12.0 + 0.35)
	if _night == "hunt" and main._ending == "":
		_sting("sting_soft", 2.0)
		voice.say("f_there")
		main.stalker.hear(main.player.global_position, 60.0)


var _his_first := false


var _cover := 0.0           # how long there is still noise enough to turn a key in (s)
var _pin := false           # Danny is playing it
var _far_eye: Camera3D      # when it is quiet enough, you hear a whole house at once


## Three o'clock. He has never missed a count. While he goes from door to door upstairs, you stand
## at the front door with three keys, and hear all of the house at once.
func _three_o_clock() -> void:
	main.stalker.enabled = false
	main.fear.npc = null
	_night = "count"
	hum.stop()
	_dread(-60.0, 2.0)
	father.act = ""
	father.nav_path = PackedVector3Array()
	cinema.bars(true, 1.0)
	may_use = false
	main.player.seated = true
	main.scanner.start_fade()
	_hush(0.85, 1.0)
	_look(Vector3(-1.6, 1.1, 3.0), 0.8)
	await _wait(0.85)
	voice.say("n_three")
	var lock := DOOR_LOCK
	_you_go(Vector3(-1.52, 0.05, 2.42), lock)
	await _wait(0.9)
	var into := {"tool": Vector3(-1, 0, 0), "aim": Vector3.BACK, "thumb": Vector3.UP, "t": 0.8}
	if main.you.in_hand(true):
		into["tip"] = main.you.in_hand(true).in_hand
	main.you.hold_at[true] = [lock - Vector3(0, 0, 0.05), into]
	_look(lock, 0.8)
	var turns := func(far: float) -> void: # round, and back
		for a in [far, 0.0]:
			into["thumb"] = Vector3(sin(a), cos(a), 0)
			await _wait(0.2)
	await _wait(1.3)
	await _shot("75b_the_first_key")
	_he_counts()
	_far_away()
	_seen.erase("use")
	may_use = true
	cinema.prompt("E     TRY A KEY, WHILE HE MAKES A NOISE")
	var tries := 0
	var used := 0
	var t := 0.0
	while true:
		await get_tree().process_frame
		var d := get_process_delta_time()
		_cover -= d
		t += d
		if bot and _cover > 0.5 and t > 5.0:
			t = 0.0
			_press(KEY_E)
		elif t > 26.0 and _pin and tries >= 2: # (in the end your hands do it by themselves)
			t = 0.0
			_seen["use"] = used + 1
		if int(_seen.get("use", 0)) <= used:
			continue
		used = int(_seen["use"])
		if tries >= 2 and _pin:
			break
		tries += 1
		turns.call(0.5)
		_sfx("keys_jingle", lock, [main.keys], -6.0)
		_sfx("door_locked", lock, [main.front_door], -4.0 if _cover > 0.0 else 4.0)
		main.sound_sight.pulse(lock - Vector3(0, 0, 0.2), 0.8, 1.6, 0.8)
		if _cover <= 0.0: # he heard that
			_wait_for_it = 2.6
			voice.say("f_who")
		elif tries == 2:
			voice.say("n_two")
	cinema.prompt("")
	may_use = false
	into["thumb"] = Vector3(sin(1.4), cos(1.4), 0) # (and there it stays)
	_sfx("unlock", lock, [main.front_door], 2.0)
	await _wait(0.8)
	main.song.tear_off() # and upstairs it stops, in the middle of a word
	_sfx("needle_off", main.house.DISC_AT, [], 8.0)
	main.sound_sight.pulse(main.house.DISC_AT, 1.4, 4.0, 0.5)
	_hush(1.0, 0.1)
	await _wait(1.75)
	_whole(false)
	main.sound_sight.hush = 1.0
	await _wait(0.6)
	father.step_scale = 2.2
	await _goes(father, Vector3(16.2, 0, 4.2), 2.1, 16.0, RED) # and down he comes
	_away(danny)
	_away(ruth)


## Out through the wall, until there is the whole of it: a doll's house in the dark, with nothing in
## it but what sounds.
func _far_away() -> void:
	if _far_eye == null:
		_far_eye = Camera3D.new()
		_far_eye.cull_mask = (1 << 10) | (1 << 11)
		_far_eye.far = 90.0
		main.add_child(_far_eye)
	var cam: Camera3D = main.player.camera
	_far_eye.global_transform = cam.global_transform
	_far_eye.fov = 75.0
	_far_eye.make_current()
	_whole(true)
	voice.say("n_whole")
	var was := cam.global_transform
	var to := Transform3D(Basis(), Vector3(2.6, 8.0, 18.5)).looking_at(Vector3(6.9, 2.5, 0.0), Vector3.UP)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float):
		_far_eye.global_transform = was.interpolate_with(to, k)
		_far_eye.fov = lerpf(75.0, 42.0, k)
		main.scanner.set_whole(maxf(0.001, k * 0.13)), 0.0, 1.0, 5.0)


## Nothing is in the way of a sound any more. (Your ears stay where you are.)
var _ears: AudioListener3D

func _whole(on: bool) -> void:
	main.sound_sight.whole = on
	if not on:
		main.scanner.set_whole(0.0)
		if _ears:
			_ears.queue_free()
			_ears = null
		main.player.camera.make_current()
		return
	_ears = AudioListener3D.new()
	main.player.camera.add_child(_ears)
	_ears.make_current()


var _wait_for_it := 0.0     # he has stopped, to listen

func _pause_if_heard(seconds: float) -> void:
	await _wait(seconds)
	while _wait_for_it > 0.0:
		var w := _wait_for_it
		_wait_for_it = 0.0
		await _wait(w)


func _he_counts() -> void:
	main.prints = 5.0
	father.step_scale = 1.8
	_loud(voice._mouths["father"], 30.0)
	_put(ruth, KIDS_DOOR + Vector3(0, 0, -0.7), KIDS_DOOR) # she is with Danny's bed, in case; and he is in hers
	_put(danny, HERS + Vector3(0.1, 0, 0.75), HERS)
	var top := Vector3(15.9, F, 0.05)
	var on := [false]
	await _goes(father, top, clampf(_how_far(father.global_position, top) / 9.5, 1.15, 2.3), 14.0, RED, func():
		for t in TREADS: # (while a tread creaks nobody hears a key)
			if father.global_position.distance_to(_tread(t)) < 0.35:
				if not on[0]:
					_cover = 1.3
					main.sound_sight.pulse(_tread(t) + Vector3(0, 0.4, 0), 1.2, 2.2, 0.9)
				on[0] = true
				return
		on[0] = false
		if _wait_for_it > 0.0:
			father._pause = _wait_for_it
			_wait_for_it = 0.0)
	var stops := [[KIDS_DOOR, 0.62, "f_one", YELLOW, ruth], [HERS, -0.62, "f_two_c", BLUE, danny], [YOURS, 0.62, "f_three", Color.WHITE, null]]
	for i in 3:
		var d: Vector3 = stops[i][0]
		await _walk(father, [Vector3(d.x, F, d.z + stops[i][1])], 1.35)
		_face(father, d)
		await _pause_if_heard(0.6)
		var inside := signf(stops[i][1])
		await _raps(father, 1, d + Vector3(0.1, 1.15, inside * 0.03), "", [], 0.0, true, _knock_at.bind(d, inside * 0.08, RED, 14.0))
		await _wait(0.4)
		_cover = 1.4
		await voice.say(stops[i][2])
		await _wait(0.7)
		if i < 2:
			await _raps(stops[i][4], 1, d + Vector3(0.1, 1.15, -inside * 0.03), "", [], 0.0, true, _knock_at.bind(d, -inside * 0.08, stops[i][3], 10.0))
			await _pause_if_heard(1.0)
			if i == 1:
				await _wait(0.12)
				_shot("76_the_whole_house")
				voice.say("n_wrong")
	await _wait(2.4)
	_cover = 1.2
	await voice.say("f_threeq") # nobody
	await _wait(1.1)
	var door: Node3D = main.house._doors["GuestDoor"]
	_cover = 1.2
	_sfx("door_creak", door.global_position, [door], 10.0)
	main.sound_sight.pulse(YOURS + Vector3(0, 1.0, -1.0), 1.2, 3.4, 1.6)
	await _wait(1.85)
	# and then, from Ruth's room, with a pin, and some paper
	main.song.hue = 0.58
	main.song.many = 0.9
	main.song.play_in("night")
	main.song.play(0.0, 6.0)
	main.song.player.unit_size = 14.0
	_cover = 1.0e6
	await _wait(2.4)
	_face(father, HERS)
	voice.say("f_anna")
	await _wait(1.6)
	_shot("77_anna")
	get_tree().create_timer(6.0, false).timeout.connect(func(): _shot("77b_down_the_stairs"))
	await _walk(father, [Vector3(9.4, F, 0.0), Vector3(11.3, F, 0.0)], 0.7)
	_face(father, HERS)
	_pin = true
	cinema.prompt("E     THE LAST KEY")


func _bot_dark() -> void:
	await _until(func(): return _night == "dark", 30.0)
	await _bot_go(Vector3(9.3, 0, 0))
	await _look(Vector3(5.0, 1.0, 0), 0.4)
	await _wait(1.0)
	_press(KEY_SPACE)
	await _until(func(): return _night == "hunt", 12.0)
	await _bot_go(Vector3(8.8, 0, 2.7))
	print("bot: hunted, state=%d, %.1f m away" % [main.stalker.state, father.global_position.distance_to(main.player.global_position)])
	_click_t = 0.6
	await _wait(2.25)
	await _bot_shoes()
	await _bot_go(Vector3(-2.0, 0, 2.3))
	await _look(Vector3(-2.0, 1.1, 3.1), 0.3)
	_press(KEY_E)


func _bot_shoes() -> void:
	if main.had_shoes:
		return
	await _bot_go(Vector3(-3.5, 0, -2.3))
	if not main.house._doors["DiningDoor"].get_meta("open"):
		await _look(main.house._doors["DiningDoor"].global_position, 0.3)
		_press(KEY_E)
		await _wait(1.0)
	await _bot_go(Vector3(-7.6, 0, 1.35))
	await _look(SHOES_AT + Vector3(0, 0.05, 0), 0.3)
	_press(KEY_E)
	await _wait(1.0)
