extends "res://scripts/story/night.gd"

# --- 9. The axe ----------------------------------------------------------------
# Who wants what:
#   the father  has counted, and one is missing. He is not even angry. He is never angry with a guest.
#   Ruth        said no to him once tonight, and it changed nothing. This time she does not only say it,
#               and he does to her what he did to her mother.
#   you         are between a door that is open, and the only ones who ever knocked for you.
#   his axe     is where you saw him leave it: in the block, until somebody needs it.

const AT_THE_LOCK := Vector3(-1.32, 0.05, 2.12) # (out of the way of the door, which opens into the room)
const BEHIND_YOU := Vector3(-2.14, 0.0, 1.56)
const SHE_HAS := 60.0                            # (s) from when his hands close
const HE_FALLS := Vector3(-1.84, 0.0, -1.5)      # between his chair and the fire (his legs are clear of the one, his arm of the stone round the other)...
const HIS_HEAD_WAY := Vector3(-0.74, 0.0, -0.67) # ...and his head on the stone of it
const HIS_BOTTLE := Vector3(-1.04, 0.0, -1.55)   # (beside his chair, where his left hand finds it)

var _fires: Array = []            # [where, how near you can get to it, its flames]
var _smokes: Array = []
var _wood_log: Node3D             # one that does not stay in the fire
var _axe_rain := {}               # the rain that taps on it

func _the_axe() -> void:
	main.sound_sight.hush = 1.0
	main.power(false)
	main.fire.burn = 0.14 # what is left of the evening's
	var bottle := _prop("Bottle")
	if not bottle.has_meta("home"):
		bottle.set_meta("home", bottle.transform)
	bottle.global_position = HIS_BOTTLE # he always has one beside that chair
	bottle.rotation = Vector3.ZERO
	_axe_in_the_block()
	main.weather.reach = 22.0 # (the rain shows you the garden, as far as that)
	_away(danny)
	if main.again or from in ["fight", "axe"]: # (you know how it began)
		main.place_player(AT_THE_LOCK, Vector3(-2.0, 0, 3.1), true)
		main.hold_nothing()
		_front(false)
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
		await cinema.card("THREE O'CLOCK", "THE AXE", 1.4)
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
	_walk(father, [Vector3(-1.5, 0, 1.15), Vector3(-0.3, 0, 1.12)], 0.85)
	await voice.say("f_bed")
	await _until(func(): return father.nav_path.is_empty(), 4.0)
	_face(father, Vector3(4.0, 0, 0.1))
	await _wait(1.0)
	# she runs right into him
	ruth.watch = father.head
	ruth.step_scale = 2.2
	_walk(ruth, [Vector3(4.0, 0, 0.1), Vector3(0.9, 0, 0.95), Vector3(-0.1, 0, 1.1)], 3.1)
	await _until(func(): return ruth.global_position.distance_to(father.global_position) < 0.95, 5.0)
	ruth.step_scale = 1.0
	_loud(voice._mouths["ruth"], 5.0)
	_loud(voice._mouths["father"], 5.0)
	_sfx("body_fall", Vector3(0.1, 0.9, 1.05), [], -2.0)
	main._shock = 1.0
	_they_grapple()
	_look(_head(father), 0.25)
	voice.say("r_leave")
	await _the_struggle()


var _round: Tween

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
	_round = create_tween()
	_round.tween_method(func(k: float):
		var a := lerpf(a0, a1, clampf(k + 0.05 * sin(k * 19.0) * (1.0 - k), 0.0, 1.0))
		var c := c0.lerp(c1, k)
		var r := lerpf(off.length(), 0.36, minf(k * 6.0, 1.0))
		var out := Vector3(cos(a), 0, sin(a))
		father.global_position = c + out * r
		ruth.global_position = c - out * r
		father.rotation.y = atan2(out.x, out.z)
		ruth.rotation.y = atan2(-out.x, -out.z), 0.0, 1.0, 2.5).set_trans(Tween.TRANS_SINE)


func _where_he_kneels() -> Vector3:
	return FIGHT_HEAD + _from_her() * 0.62


## Which way he is from her head: more behind the crown of it than beside her, so that whoever comes in
## from the yard sees all of it: both his hands, her throat, and hers on his wrists.
func _from_her() -> Vector3:
	return Vector3.UP.cross(FIGHT_ALONG).rotated(Vector3.UP, deg_to_rad(HIS_SIDE))


const HIS_SIDE := 55.0


## The front door, with its own noise.
func _front(open: bool) -> void:
	if main.front_door.get_meta("open") != open:
		main.house.toggle_door(main.front_door)
		_sfx("door_creak" if open else "door_close", Vector3(-2.0, 1.0, 3.0), [main.front_door], 3.0)


## Where they fight when he has thrown her down: her head is here, her feet are that way, and he
## kneels on the floor behind her head, and bends over it.
const FIGHT_HEAD := Vector3(0.12, 0, 0.5) # (on the open floor: her heels just miss the low table)


const FIGHT_ALONG := Vector3(-0.96, 0, -0.29)


func _on_the_floor(seconds: float) -> void:
	if _round:
		_round.kill() # (else it has them on their feet again)
	var side := _from_her()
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
		p.become(a[3], slow, true)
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
		_on_the_floor(0.39)
		_look(FIGHT_HEAD + Vector3(0.15, 0.45, 0), 0.6)
		await _wait(0.39)
		_sfx("body_fall", ruth.global_position + Vector3(0, 0.05, 0))
		main._shock = 1.0
		await _wait(0.2)
		_sfx("body_fall", father.global_position + Vector3(0, 0.05, 0), [], -5.0) # and his knees
	await _wait(0.5)
	await _until(func(): return father._fist(father._fight_t) > 0.95, 4.0)
	await _shot("82b_his_fist")
	await _until(func(): return father._fist(father._fight_t) < 0.02, 2.0)
	await _wait(0.6)
	_hush(0.45, 2.0)
	tension.volume_db = -30.0
	_tension = 1.0
	# and then it is not a beating any more. He says what it is
	_loud(voice._mouths["father"], 9.0)
	await voice.say("f_mother")
	_loud(voice._mouths["ruth"], 7.0)
	await voice.say("r_axe")
	await _his_hands_close()
	await _shot("82c_his_hands")
	main.release_player()
	cinema.bars(false)
	may_use = true
	_fight_left = SHE_HAS
	_she_chokes()
	main.front_door.remove_meta("exit") # (this once the door opens for you, keys or no keys)
	if bot:
		_bot_axe()
	await _pull_it_out()
	cinema.prompt("BACK TO HER")
	await _shot("83_axe_in_hand")
	await _this_time()
	# --- it happens
	_fight_left = -1.0
	_tension = 0.0
	tension.volume_db = -80.0
	cinema.prompt("")
	may_use = false
	main.player.seated = true
	main.sound_sight.hush = 1.0
	voice.quiet()
	var wound: Vector3 = father.chest.global_position + Vector3(0, 0.1, 0)
	await _swing(wound)
	_fight.stop()
	_look(wound + Vector3(0, 0.1, 0), 0.12)
	main.scanner.feel(father, wound, 1.5, true, 0.5)
	_sting("stab", 3.0)
	_sfx("body_fall", wound, [], 4.0)
	main._shock = 1.0
	var b := Blood.new()
	main.add_child(b)
	var out: Vector3 = (main.player.global_position - father.global_position)
	out.y = 0.25
	b.spray(wound + out.normalized() * 0.2, out.normalized(), 0.0)
	main.you.stain = Color(1.0, 0.1, 0.07) # it is on your hands
	create_tween().tween_property(main.you.figure, "blood", 0.85, 0.3)
	father.choke = 0.0
	father.become("hit", 0.16)
	ruth.weak = 0.0
	ruth.become("lying", 0.5)
	await _wait(0.34)
	await _shot("84_blood")
	await _it_slips()
	main.front_door.set_meta("exit", true)
	main.fear.forced = 0.75
	_sfx("gasp", ruth.head.global_position, [ruth], 10.0) # and she breathes
	await _wait(1.3)
	cinema.bars(true, 1.0)
	_loud(voice._mouths["father"], 13.0)
	_one_breath()
	_look(_head(father), 0.9)
	await _wait(1)
	await voice.say("f_shake")
	await _wait(0.7)
	await voice.say("n_proud")
	create_tween().tween_property(main.fear, "forced", 0.2, 9.0)
	await _into_the_fire()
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
	_you_hold(ruth, true, true, 0.5)
	await _wait(0.45)
	main.scanner.feel(ruth, ruth.hand_r.global_position, 7.0, false, 0.45)
	_sfx("cloth", main.player.global_position + Vector3(0, 1, 0), [], 4.0)
	await _wait(0.85)
	await _shot("87_her_hand")
	await voice.say("r_smell")
	_look(HE_FALLS + HIS_HEAD_WAY * 0.7 + Vector3(0, 0.35, 0), 0.9)
	await _wait(1.8)
	await _shot("88_he_burns")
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


# --- Her throat ----------------------------------------------------------------

func _his_hands_close() -> void:
	create_tween().tween_property(father, "choke", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	_sfx("cloth", ruth.head.global_position, [ruth, father], 4.0)
	await _wait(0.5)
	_sfx("gasp", ruth.head.global_position, [ruth, father], 6.0)
	await _wait(0.6)


## Less and less of her: her breath comes further apart, and her heels stop.
func _she_chokes() -> void:
	var was := _fight.volume_db
	while _fight_left > 0.0:
		var k := clampf(1.0 - _fight_left / SHE_HAS, 0.0, 1.0)
		ruth.weak = maxf(ruth.weak, minf(k * 1.2, 0.95))
		_fight.volume_db = was - 16.0 * k
		_sfx("gasp", ruth.head.global_position, [ruth, father], lerpf(2.0, -10.0, k))
		await _wait(lerpf(1.5, 4.2, k))
	_fight.volume_db = was


# --- His axe -------------------------------------------------------------------

## How it was left: its head in the block, the handle up toward where he stood. The rain taps on it.
func _axe_in_the_block() -> void:
	var axe := _prop("Axe")
	var toward: Vector3 = ((BLOCK - Vector3(0.86, 0, 6.62)) * Vector3(1, 0, 1)).normalized()
	var up := (toward - Vector3(0, 0.36, 0)).normalized()
	axe.global_transform = _axe_is(BLOCK + Vector3(0, 0.525, 0) - up * 0.745, up, Vector3.DOWN)
	axe.remove_from_group("grabbable") # (it is pulled out, or it stays: nobody picks it up)
	_axe_rain = main.weather.add_drip(axe, Vector3(0, 0.68, 0), [axe] + _parts(["ChoppingBlock"]), 0.3, 0.1, 6.0)


## Out of the door and into the rain, which shows you everything there is. And there is the block.
func _pull_it_out() -> void:
	var axe := _prop("Axe")
	var near := func() -> bool: return Vector2(main.player.global_position.x - BLOCK.x, main.player.global_position.z - BLOCK.z).length() < 1.35
	var presses := int(_seen.get("use", 0))
	var shown := ""
	var been_out := false
	while not _seen.has("axe"):
		var now := "E     PULL IT OUT" if near.call() else "HIS AXE     IN THE BLOCK, OUTSIDE     SHIFT TO RUN"
		if now != shown:
			shown = now
			cinema.prompt(now)
		await get_tree().process_frame
		var out: bool = main.player.global_position.z > 3.3
		main.sound_sight.hush = move_toward(main.sound_sight.hush, 0.1 if out else 0.45, get_process_delta_time()) # (out there it is all rain)
		if out and not been_out:
			been_out = true
			main.weather.thunder(0.8, 1) # and all of the yard at once
		if int(_seen.get("use", 0)) > presses:
			presses = int(_seen.get("use", 0))
			if near.call():
				break
	cinema.prompt("")
	_axe_rain["on"] = false
	_sfx("creak", BLOCK + Vector3(0, 0.5, 0), _parts(["ChoppingBlock"]) + [axe], 8.0)
	axe.add_to_group("grabbable")
	axe.set_meta("kept", true) # (you do not let go of it)
	main.held = axe
	main.you.hold(axe, true, {"t": 0.6, "hands": [Vector3(0, 0.3, 0), Vector3(0, 0.06, 0)], "local": Transform3D(_axe_is(Vector3.ZERO, Vector3(0.62, 0.72, -0.3), Vector3(0.6, -0.4, -0.5)).basis, Vector3(-0.23, 0.48, -0.24))})
	await _wait(0.7)


# Your swing, with the axe as you hold it (your own frame): from behind your head, over, and down onto
# `on`, where its head is to land.
static func _my_swing(k: float, on: Vector3) -> Transform3D:
	var from := Vector3(0.05, 1.32, 0.02)
	var over := Vector3(0.02, 1.55, -0.4)
	var to := Vector3(0.0, clampf(on.y, 0.5, 1.1) + 0.11, -(clampf(-on.z, 0.8, 1.4) - 0.737))
	var a := lerpf(-0.9, 1.72, k)
	return _axe_is(from * (1.0 - k) * (1.0 - k) + over * 2.0 * k * (1.0 - k) + to * k * k, Vector3(0, cos(a), -sin(a)), Vector3(0, -sin(a), -cos(a)))


## Up, with everything you have, and down into his back.
func _swing(at: Vector3) -> void:
	var axe := _prop("Axe")
	if not axe.has_meta("holder"):
		return
	var it = axe.get_meta("holder")
	it.how.hands = [Vector3(0, 0.26, 0), Vector3(0, 0.05, 0)]
	_look(at + Vector3(0, 0.35, 0), 0.4)
	await _wait(0.4)
	var on: Vector3 = main.you.frame().affine_inverse() * at
	var was: Transform3D = it.local
	_sfx("cloth", main.player.camera.global_position + Vector3(0, -0.2, 0), [axe], 4.0)
	var up := create_tween()
	up.tween_method(func(k: float): it.local = was.interpolate_with(_my_swing(0.0, on), k), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	await up.finished
	await _wait(0.2)
	await _shot("83b_over_your_head")
	_look(at, 0.2)
	on = main.you.frame().affine_inverse() * at
	var down := create_tween()
	down.tween_method(func(k: float): it.local = _my_swing(k, on), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await down.finished


## Your hands let go of it by themselves.
func _it_slips() -> void:
	await _wait(0.45)
	var axe := _prop("Axe")
	axe.remove_meta("kept")
	if not main.you.has_thing(axe):
		return
	main.held = null
	main.you.let_go(axe)
	if axe.get_parent() != main.house:
		axe.reparent(main.house, true)
	main.law.let_go(axe, -main.player.global_basis.z * 0.2 + Vector3(0, -0.4, 0), "metal", false)


const BLOOD := [Color(1.0, 0.97, 0.95), Color(1.0, 0.25, 0.14), Color(1.0, 0.08, 0.05)]

## That word has been said twice tonight: by you, and by her. He did not hear it. This time nobody says it.
func _this_time() -> void:
	var way := func(): return (main.player.global_position - father.global_position) * Vector3(1, 0, 1)
	while true:
		await _until(func(): return way.call().length() < 2.1, 1.0e9)
		cinema.prompt("")
		main.player.seated = true # (your feet have stopped)
		_look(father.chest.global_position + Vector3(0, 0.12, 0), 0.35)
		await _wait(0.55)
		var how := {"colours": BLOOD, "goal": func(): return father.chest.global_position, "wide": Vector2(0.3, 0.3), "patience": 9.0, "far": 3.4}
		var done := await _letter("N", how.merged({"beats": 112.0}))
		if done: # one step more
			main.player.led_speed = 1.5
			main.player.led = PackedVector3Array([father.global_position + way.call().normalized() * 1.15])
			_look(father.chest.global_position + Vector3(0, 0.12, 0), 0.4)
			await _wait(0.5)
			done = await _letter("O", how.merged({"beats": 138.0, "big": 0.62}))
		main.player.led = PackedVector3Array()
		if done:
			return
		main.player.seated = false # he has gone on. So has she
		await _wait(1.4)


## One shoe, one knock, as every evening, and slower: to his chair. He does not get there.
func _into_the_fire() -> void:
	father.foe = null
	father.become("", 1.5)
	_sfx("creak", father.global_position, [], 8.0)
	await _wait(1.0)
	father.hold_at = {true: [[father.chest, Vector3(0.2, -0.12, 0.12)], {"grip": "flat", "tip": father.arms.palm(true), "palm": -father.global_basis.x, "out": 0.9, "t": 0.8, "stay": true}]} # where it went in
	await _wait(0.5)
	main.prints = 90.0
	father.step_scale = 1.4
	for p in [Vector3(0.56, 0, 0.78), Vector3(0.42, 0, -0.25), Vector3(-0.75, 0, -1.08)]: # (round her)
		_look(p + Vector3(0, 1.3, 0), 1.2)
		await _walk(father, [p], 0.5)
		_drip(p)
		if p.z < 0.0 and p.z > -0.8:
			voice.say("f_coldin")
		await _wait(0.45)
	await _walk(father, [HE_FALLS], 0.4)
	_face(father, HE_FALLS - HIS_HEAD_WAY) # (his back to the fire)
	await _wait(0.9)
	_sfx("chair_creak", HIS_CHAIR + Vector3(0, 0.4, 0), [], 9.0) # he reaches for it
	await _wait(0.5)
	father.hold_at = {}
	_look(HE_FALLS + HIS_HEAD_WAY * 0.6 + Vector3(0, 0.3, 0), 0.8)
	father.fall()
	await father.hits_floor
	_sfx("body_fall", HE_FALLS + HIS_HEAD_WAY * 0.6, [father], 8.0)
	main._shock = 0.8
	_drip(HE_FALLS + Vector3(0.1, 0, 0.3))
	father.step_scale = 1.0
	await _wait(1.0)
	await _shot("85_by_the_fire")
	await _it_has_him()


func _drip(at: Vector3) -> void:
	var b := Blood.new()
	main.add_child(b)
	b.pool(Vector3(at.x, 0.012, at.z), 0.17, 2.5, 420)


## His arm takes the bottle with it, what is in it runs to the fire, something in the fire settles and
## rolls. And he lies there and hums her tune, and louder.
func _it_has_him() -> void:
	var hearth: Vector3 = main.house.HEARTH
	var bottle := _prop("Bottle")
	var lies := Vector3(-1.38, 0.034, -2.2)
	var to: Vector3 = hearth - lies
	await _flies(bottle, lies, 0.1, Vector3(PI / 2, atan2(to.x, to.z), 0))
	_sfx("land_glass", lies, [bottle], 4.0)
	var neck: Vector3 = bottle.global_transform * Vector3(0, 0.29, 0)
	_sfx("pour", neck, [], 6.0)
	Puff.let_out(main, [[neck, 0.0], [neck.lerp(hearth + Vector3(0.3, 0.05, 0.4), 0.5) + Vector3(0, 0.04, 0), 1.0], [hearth + Vector3(0.2, 0.05, 0.35), 2.0]], Color(1.0, 0.62, 0.15), 0.6, 0.16, 0.3)
	_look(neck, 0.6)
	voice.say("n_bottle")
	await _wait(2.4)
	_look(HE_FALLS + HIS_HEAD_WAY * 0.9 + Vector3(0, 0.25, 0), 0.9)
	hum.play()
	_loud(hum, 1.0)
	await _wait(3.2)
	var one := _a_log()
	one.global_position = hearth + Vector3(0.15, 0.03, 0.15)
	_sfx("log", one.global_position, [one], 8.0)
	await _flies(one, HE_FALLS + HIS_HEAD_WAY * 0.72 + Vector3(0.12, 0.4, 0.08), 0.3, Vector3(2.6, 0.9, 0.3))
	_sfx("log", one.global_position, [one], 4.0)
	_his_fires(1.2)
	main.fire.throw_in(1.8)
	main._shock = 0.7
	create_tween().tween_property(main.fire, "burn", 1.25, 7.0)
	await _wait(0.8)
	await _shot("86_it_has_him")
	_his_tune("hum_burn")
	create_tween().tween_method(func(db: float): _loud(hum, db), 1.0, 6.0, 14.0)
	create_tween().tween_property(father, "writhe", 1.0, 2.0)
	await _wait(3.0)
	await _shot("86b_and_he_hums")


## Him on the floor by the fire, as he fell: for what comes after.
func _he_lies() -> void:
	_put(father, HE_FALLS, HE_FALLS - HIS_HEAD_WAY, "dead")
	father._fall = 1.0
	father.rotation.x = PI * 0.5
	father.global_position.y += 0.24
	father.writhe = 1.0


## Along the whole length of him.
func _his_fires(seconds: float) -> void:
	for k in [[0.25, 0.24, 0.5], [0.75, 0.38, 0.75], [1.2, 0.26, 0.45]]:
		_set_alight(HE_FALLS + HIS_HEAD_WAY * k[0] + Vector3(0, 0.28, 0), k[1], k[2], 0.5, seconds)


func _a_log() -> Node3D:
	if _wood_log == null or not is_instance_valid(_wood_log):
		_wood_log = Node3D.new()
		_wood_log.name = "RolledLog"
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.05
		c.bottom_radius = 0.05
		c.height = 0.5
		m.mesh = c
		m.rotation.z = PI / 2
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.1, 0.05)
		m.material_override = mat
		_wood_log.add_child(m)
		main.house.add_child(_wood_log)
	_wood_log.visible = true
	return _wood_log


# --- what burns ----------------------------------------------------------------

func _set_alight(at: Vector3, wide: float, high: float, near: float, seconds := 0.2) -> void:
	var f: Node3D = main.fire.small(wide, high, clampf(wide * high * 0.75, 0.15, 0.6), 0.5)
	f.global_position = at
	create_tween().tween_property(f, "burn", 1.15, seconds)
	_fires.append([at, near, f])


func _put_out() -> void:
	for f in _fires:
		f[2].queue_free()
	_fires.clear()
	for s in _smokes:
		if is_instance_valid(s):
			s.queue_free()
	_smokes.clear()
	if is_instance_valid(_wood_log):
		_wood_log.visible = false
	main.scanner.set_smoke(0.0)
	main.fire.spread(main.house.HEARTH + Vector3(0, 0.16, 0.3))


# --- The test player -----------------------------------------------------------

func _bot_axe() -> void:
	await _wait(0.8)
	if from == "axe":
		_seen["axe"] = 1
		await _wait(0.9)
	else:
		await _bot_go(Vector3(-1.9, 0, 2.3))
		await _look(Vector3(-2.0, 1.0, 3.0), 0.4)
		_press(KEY_E) # the door
		await _wait(1.4)
		await _bot_go(Vector3(-2.0, 0, 4.4))
		await _look(BLOCK + Vector3(0, 0.6, 0), 0.5)
		await _wait(0.7)
		await _shot("82d_the_yard")
		await _bot_go(BLOCK + Vector3(-0.85, 0, -0.5))
		await _look(BLOCK + Vector3(0, 0.55, 0), 0.4)
		await _wait(0.4)
		await _shot("82e_the_block")
		_press(KEY_E)
		await _wait(1.4)
	await _bot_go(Vector3(-2.0, 0, 3.6))
	await _bot_go(Vector3(-1.7, 0, 2.4))
	await _bot_go(Vector3(-1.0, 0, 1.85))
