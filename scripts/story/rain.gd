extends "res://scripts/story/smoke.gd"

# --- 11. The rain --------------------------------------------------------------
# Who wants what:
#   Ruth        wants out of it, for good. In this rain she sees nothing at all.
#   Danny       holds on, and asks what he cannot see.
#   a neighbour sits up late with the television on.
#   you         hear the road. Tonight they go where you go.

const Street := preload("res://scripts/house_street.gd")
const GRAVE := Vector3(-4.7, 0.0, 7.15) # (Outside.QUIET: where the rain makes no sound)
const LOCK := Vector3(-1.56, 0.68, 13.34) # the free end of your gate
const CAR_SPEED := 8.5
const DOOR_AT := Vector3(Street.NEIGHBOUR.x, 1.05, Street.FRONT + 0.1)
const KERB := Vector3(9.9, 0.05, 14.6) # where you stop, and they behind you

var _cars: Array = []             # {node, player, source, from, vx}
var _due := 0                     # cars that have not come round the corner yet
var _again := 0                   # how often you have been knocked down (what was coming then does not come)
var _road := 0                    # how far over it you are: 0 before the parked car, 1 past it, 2 at the kerb, 3 on your way, 4 over
var _on_road := false
var _struck_now := false
var _safe := Vector3.ZERO         # where you are put back
var _trail: Array = []            # where you have walked: they walk there too
var _warm := false                # their door stands open
var _tv := {}                     # {player, source}
var _bot_over := false           # (the test player is on the far pavement)
var _go := false                  # you have given them the two clicks
var _told := false                # (they have said how to)
var _tongues := 0                 # your clicks, counted as they come...
var _tongue_t := 9.0              # ...and how long since the last
var _scans := 0


func _the_rain() -> void:
	if from != "after":
		if from == "road":
			await _out_by_the_gate()
		else:
			await _the_garden()
		await _the_road()
		await _the_door()
	await _years_later()


func _the_house_behind() -> void:
	_put_out()
	main.fire.burn = 1.3
	main.fire.spread(Vector3(-1.9, 1.0, 1.9))
	_front(true)
	for f in [[Vector3(-2.0, 0.05, 2.7), 0.4, 1.7], [Vector3(0.0, 1.0, 3.2), 0.6, 1.3], [Vector3(-3.0, 2.6, 3.1), 0.7, 1.1], [Vector3(1.6, 2.65, 3.1), 0.9, 1.4]]:
		_set_alight(f[0], f[1], f[2], 0.6)
	_hush(0.0, 0.1)
	main.weather.reach = 26.0


func _the_garden() -> void:
	main.power(false)
	main.hold_nothing()
	_gate(true)
	main.place_player(Vector3(-2.0, 0.05, 4.4), Vector3(-2.0, 0, 13.4), true)
	_put(danny, Vector3(-2.5, 0, 3.9), Vector3(-2.0, 0, 13.4))
	_put(ruth, Vector3(-1.5, 0, 3.9), Vector3(-2.0, 0, 13.4))
	_the_house_behind()
	await _wait(0.8)
	await cinema.card("", "THE RAIN", 1.6)
	cinema.bars(true, 0.1)
	await cinema.black(0.0, 1.8)
	main.weather.thunder(1.0, 1)
	await _wait(1.8)
	await _shot("95_the_rain")
	await voice.say("r_blind")
	await voice.say("d_mara")
	_look(_head(danny), 0.6)
	await voice.say("m_hold")
	_look(Vector3(-2.0, 1.0, 13.4), 0.8)
	_take_them_along()
	_goal("THE GATE", func(): return main.player.global_position.z > 12.0, 6.0)
	if bot:
		await _bot_go(Vector3(-2.0, 0, 7.6))
	await _until(func(): return main.player.global_position.z > 7.0, 1.0e9)
	# the one place where it makes no sound
	_look(GRAVE + Vector3(0, 0.2, 0), 1.2)
	main.fear.wander(0.9, 9.0, 0.35) # her mother is under there: it does not go in at once
	await voice.say("n_neverleft")
	await voice.say("r_didntleave")
	if bot:
		await _bot_go(Vector3(-2.0, 0, 12.6))
	await _until(func(): return main.player.global_position.z > 12.2, 1.0e9)
	await _the_gate()


## (--from=road: out by the gate already)
func _out_by_the_gate() -> void:
	main.power(false)
	main.hold_nothing()
	_the_house_behind()
	main.place_player(Vector3(-2.0, 0.05, 13.9), Vector3(10.0, 0, 14.0))
	_put(danny, Vector3(-2.2, 0, 13.0), Vector3(-2.0, 0, 20.0))
	_put(ruth, Vector3(-2.0, 0, 12.3), Vector3(-2.0, 0, 20.0))
	_take_them_along()
	await cinema.black(0.0, 0.5)


func _take_them_along() -> void:
	_in_hand = [danny, ruth]
	main.scanner.feel(danny, danny.hand_r.global_position, 6.0, false, 0.45)
	main.release_player()
	cinema.bars(false)
	may_use = true


## Locked. Her mother's key, and your hands: she cannot see the lock.
func _the_gate() -> void:
	await voice.say("r_gatekey")
	_seen.clear()
	await _wait_event("use", "E     THE KEY IN THE LOCK", 8.0, Callable(), 20.0)
	may_use = false
	cinema.prompt("")
	cinema.bars(true, 0.6)
	main.player.seated = true
	await _you_go(Vector3(-1.75, 0.05, 12.85), LOCK)
	await main.you.touches(LOCK, 0.7, {"grip": "pinch", "tip": main.you.arms.pinch(true), "aim": Vector3(0, -0.3, 1).normalized(), "t": 0.6})
	var bars: Array = _prop("GateShut").get_children().filter(func(c): return c is StaticBody3D)
	_sfx("keys_jingle", LOCK, [], -4.0)
	await _wait(0.6)
	_sfx("unlock", LOCK, bars, 4.0)
	await _wait(0.5)
	_sfx("door_creak", LOCK, bars, 8.0)
	await _turns(_prop("GateShut"), deg_to_rad(98.0), 1.2)
	_gate(false, true)


## A leaf that turns on its hinge (the group's own place), and its dots with it.
func _turns(leaf: Node3D, to: float, seconds: float) -> void:
	var hinge := leaf.global_position
	var turn := func(a: float):
		leaf.rotation.y = a
		var b := Basis(Vector3.UP, a)
		for c in leaf.get_children():
			if c.has_meta("dots"):
				c.global_transform = Transform3D(b, hinge - b * hinge)
	var tw := create_tween()
	tw.tween_method(turn, 0.0, to, seconds).set_trans(Tween.TRANS_SINE)
	await tw.finished


## The road: it is drawn by the rain, and the cars by their own noise. You listen; they follow.
func _the_road() -> void:
	main.player.seated = false
	cinema.bars(false)
	main.release_player()
	may_use = false
	_a_television()
	_road = 0
	_safe = Vector3(1.4, 0.05, 14.1)
	_trail.clear()
	_on_road = true
	_go = false
	_told = false
	_kerb(true)
	await voice.say("m_tv")
	cinema.prompt("SHIFT TO RUN")
	get_tree().create_timer(4.0, false).timeout.connect(func(): cinema.prompt(""))
	if bot:
		_bot_road()
	while _road < 4:
		await get_tree().process_frame
		if _struck_now:
			continue
		var at: Vector3 = main.player.global_position
		match _road:
			0: # somebody has left a car half on the pavement: round it, by the road
				if at.x > 2.6 or at.z > 16.0:
					_road = 1
					_send(at.x + 31.0, Street.LANE_A, -CAR_SPEED)
					voice.say("m_car")
			1:
				if at.x > 9.6 and at.z < 15.3:
					_road = 2
					_safe = KERB
					_at_the_kerb()
			2: # they will not move without you, and you cannot be heard
				if _two_clicks():
					_away_you_go()
			3:
				if at.z > Street.FAR + 0.3:
					_road = 4
	_kerb(false)
	cinema.prompt("")


## The road proper. In this rain nothing you say reaches them: a click does.
func _at_the_kerb() -> void:
	_go = false
	_kerb(true)
	_tongues = int(_seen.get("tongue", 0))
	_scans = int(_seen.get("scan", 0))
	_tongue_t = 9.0
	_traffic()
	if not _told:
		_told = true
		await voice.say("d_now")
		await voice.say("r_twoclicks")
	if _road == 2:
		cinema.prompt("SPACE  SPACE     TWO QUICK CLICKS: ALL CLEAR. THEY FOLLOW YOU")


## Cars, as long as you are not over: three close on each other, and then it is quiet for a while.
func _traffic() -> void:
	var mine := _again
	await _wait(0.6)
	while mine == _again and _road in [2, 3]:
		var x: float = main.player.global_position.x
		_send(x + 31.0, Street.LANE_A, -CAR_SPEED)
		_send(x - 31.0, Street.LANE_B, CAR_SPEED, 1.1)
		_send(x + 31.0, Street.LANE_A, -CAR_SPEED, 2.3)
		if randf() < 0.5:
			main.weather.thunder(0.8, 1)
		await _wait(10.0)


## Two clicks close together. (The second may come too soon to sound: then it is sounded for you.)
func _two_clicks() -> bool:
	var n := int(_seen.get("tongue", 0))
	if n == _tongues:
		return false
	var twice := n - _tongues >= 2 or _tongue_t < 0.9
	if twice and int(_seen.get("scan", 0)) == _scans:
		main._play_click()
	_tongues = n
	_scans = int(_seen.get("scan", 0))
	_tongue_t = 0.0
	return twice


func _away_you_go() -> void:
	_go = true
	_road = 3
	_kerb(false)
	cinema.prompt("")
	# her hand closes on yours: they have it
	main.scanner.feel(ruth, ruth.hand_r.global_position, 2.5, false, 0.42)
	main.weather.thunder(1.0, 1)


## A car comes: from `x`, in the lane at `z`, at `vx`; after `after` seconds.
func _send(x: float, z: float, vx: float, after := 0.0) -> void:
	var mine := _again
	_due += 1
	if after > 0.0:
		await _wait(after)
	if mine != _again:
		return
	_due -= 1
	_cars.append(_a_car(x, z, vx))


func _a_car(x: float, z: float, vx: float) -> Dictionary:
	var car := Node3D.new()
	car.name = "PassingCar"
	main.add_child(car)
	car.global_position = Vector3(x, 0, z)
	for b in [[Vector3(0, 0.62, 0), Vector3(4.0, 0.56, 1.66)], [Vector3(-signf(vx) * 0.25, 1.14, 0), Vector3(2.1, 0.48, 1.5)]]:
		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		body.mesh = box
		body.position = b[0]
		car.add_child(body)
	for wx in [-1.35, 1.35]:
		for wz in [-0.75, 0.75]:
			var wheel := MeshInstance3D.new()
			var round := CylinderMesh.new()
			round.top_radius = 0.3
			round.bottom_radius = 0.3
			round.height = 0.2
			wheel.mesh = round
			wheel.position = Vector3(wx, 0.3, wz)
			wheel.rotation.x = PI / 2.0
			car.add_child(wheel)
	var noise := AudioStreamPlayer3D.new()
	noise.stream = main.Weather._loop("res://audio/car_loop.wav")
	noise.unit_size = 7.0
	noise.volume_db = 6.0
	noise.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	noise.max_distance = 45.0
	noise.pitch_scale = 1.08
	noise.position = Vector3(0, 0.7, 0)
	car.add_child(noise)
	noise.play()
	var source = main.sound_sight.add_source([car], noise, 1.3, 4.5)
	source.reach = 45.0
	return {"node": car, "player": noise, "source": source, "from": car.global_position, "vx": vx}


func _gone(c: Dictionary) -> void:
	_cars.erase(c)
	main.sound_sight.forget(c.source)
	c.node.queue_free()


## Every frame: the cars go by, and the warmth of their hall comes out to you.
func _dances(delta: float) -> void:
	super(delta)
	_tongue_t += delta
	if _warm:
		main.warmth.others.append([Vector3(DOOR_AT.x, 1.1, DOOR_AT.z + 0.5), 1.4])
	for c in _cars.duplicate():
		var car: Node3D = c.node
		car.global_position.x += c.vx * delta
		c.source.haze.global_position = car.global_position - c.from
		c.source.pos = car.global_position + Vector3(0, 0.7, 0)
		var off: Vector3 = main.player.global_position - car.global_position
		var coming: float = off.x * signf(c.vx) # (how far it still has to you)
		c.player.pitch_scale = lerpf(c.player.pitch_scale, 1.08 if coming > 0.0 else 0.9, minf(1.0, delta * 6.0))
		if _on_road and _road < 4 and not _struck_now and absf(off.x) < 2.3 and absf(off.z) < 1.13:
			_struck()
		elif coming < -28.0:
			_gone(c)


## It hits you. Black, and you are back where you stood, and it has not happened yet.
func _struck() -> void:
	_struck_now = true
	_again += 1
	_due = 0
	_sting("sting_hit", 0.0)
	main._shock = 1.0
	main.player.seated = true
	await cinema.black(1.0, 0.12)
	main.fear.wander(1.0, 6.0, 0.8) # (and your head is still ringing)
	for c in _cars.duplicate():
		_gone(c)
	await _wait(1.0)
	_road = 1 if _road >= 2 else 0
	_go = false
	if _road == 0:
		_safe = Vector3(1.4, 0.05, 14.1)
	_kerb(true)
	main.place_player(_safe, _safe + Vector3(4.0, 0, 0))
	_put(danny, _safe - Vector3(0.6, 0, 0), _safe)
	_put(ruth, _safe - Vector3(1.2, 0, 0), _safe)
	_trail.clear()
	main.release_player()
	await cinema.black(0.0, 0.8)
	voice.say("r_listen")
	_struck_now = false


## On the road they cannot see where you are taking them: they put their feet where yours were.
func _keep_up() -> void:
	if not _on_road:
		super()
		return
	var at: Vector3 = main.player.global_position
	if _trail.is_empty() or _trail[-1].distance_to(at) > 0.2:
		_trail.append(at)
		if _trail.size() > 40:
			_trail.pop_front()
	var ahead := at
	var arm := 0.0
	for k in _in_hand.size():
		var p: Node3D = _in_hand[k]
		var to := _back_along(0.6 * (k + 1), p.global_position)
		var gap: float = ((p.global_position - to) * Vector3(1, 0, 1)).length()
		if gap > 0.15:
			p.act = ""
			p.pace = clampf(1.0 + gap * 3.5, 1.0, 3.6)
			p.follow(PackedVector3Array([Vector3(to.x, p.global_position.y, to.z)]))
		arm = maxf(arm, ((p.global_position - ahead) * Vector3(1, 0, 1)).length())
		ahead = p.global_position
	main.player.careful = clampf(1.0 - (arm - 0.9) * 1.2, 0.45, 1.0)


## So far back along your own steps (and where those end, towards where they are).
func _back_along(far: float, from: Vector3) -> Vector3:
	var at: Vector3 = main.player.global_position
	for i in range(_trail.size() - 1, -1, -1):
		var step: float = at.distance_to(_trail[i])
		if step >= far:
			return at.lerp(_trail[i], far / step)
		far -= step
		at = _trail[i]
	var back := (from - at) * Vector3(1, 0, 1)
	return at + back.normalized() * far if back.length() > 0.05 else at + Vector3(0, 0, -far)


## Somebody is still up.
func _a_television() -> void:
	var tv := AudioStreamPlayer3D.new()
	var loop: AudioStreamWAV = load("res://audio/tv_ad.wav").duplicate() # (yours at home plays once)
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	tv.stream = loop
	tv.unit_size = 5.0
	tv.volume_db = 8.0
	tv.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	tv.max_distance = 45.0
	main.add_child(tv)
	tv.global_position = Vector3(DOOR_AT.x + 1.9, 1.4, Street.FRONT + 0.05)
	tv.play()
	var source = main.sound_sight.add_light(tv, 2.6, 1.0)
	source.reach = 45.0
	_tv = {"player": tv, "source": source}


func _tv_off() -> void:
	if _tv.is_empty():
		return
	main.sound_sight.forget(_tv.source)
	_tv.player.queue_free()
	_tv = {}


func _near_door() -> bool:
	return Vector2(main.player.global_position.x - DOOR_AT.x, main.player.global_position.z - DOOR_AT.z).length() < 1.45


## Somebody: their voice comes out of a mouth, and so there is a shape to it (main.kids has a grown woman).
func _their_neighbour() -> Node3D:
	var them: Node3D = main.kids[TEACHER]
	if not voice._mouths.has("neighbor"):
		var mouth: AudioStreamPlayer3D = main._speaker(5.0, 3.0)
		voice.add_mouth("neighbor", mouth)
		main.sound_sight.add_voice(them, mouth)
	them.scale = Vector3.ONE * 1.05
	_put(them, Vector3(DOOR_AT.x + 0.05, 0, Street.FRONT + 1.15), Vector3(DOOR_AT.x, 0, Street.FRONT - 1.0))
	return them


## Two knocks. It means all clear; and tonight somebody else hears it.
func _the_door() -> void:
	_goal("THEIR DOOR", _near_door, 6.0)
	if bot:
		await _until(func(): return _bot_over, 30.0) # (it is still on its way)
		await _bot_go(Vector3(DOOR_AT.x, 0, Street.FRONT - 0.9))
	await _until(_near_door, 1.0e9)
	may_use = true
	_seen.clear()
	await _wait_event("use", "E     KNOCK TWICE", 8.0, Callable(), 30.0)
	may_use = false
	cinema.prompt("")
	cinema.bars(true, 0.8)
	main.player.seated = true
	await _you_go(Vector3(DOOR_AT.x, 0.05, Street.FRONT - 0.45), DOOR_AT)
	var leaf := _prop("NeighbourDoor")
	var door: Array = leaf.get_children().filter(func(c): return c is StaticBody3D)
	await main.you.knocks(DOOR_AT + Vector3(0.12, 0.02, -0.04), Vector3(0, 0, -1), func():
		main.law.happen("knock", DOOR_AT, {"db": 8.0, "parts": door})
		main.sound_sight.pulse(DOOR_AT - Vector3(0, 0, 0.2), 1.4, 3.0, 1.2), 2)
	await _wait(1.8)
	_tv_off()
	var them := _their_neighbour()
	await _wait(0.9)
	await voice.say("w_who")
	for i in 4: # slippers, coming
		_sfx("step_soft", DOOR_AT + Vector3(0.6 - i * 0.18, -1.0, 1.7 - i * 0.36), [], 4.0)
		await _wait(0.45)
	_sfx("unlock", DOOR_AT, door, 4.0)
	await _wait(0.7)
	for b in door:
		b.collision_layer = 0
	_sfx("door_open", DOOR_AT, door, 6.0)
	await _turns(leaf, deg_to_rad(-95.0), 1.1)
	_warm = true
	await _wait(0.8)
	them.watch = main.player.camera
	_look(_head(them), 0.7)
	get_tree().create_timer(1.4, false).timeout.connect(func(): _shot("97_come_in"))
	await voice.say("w_in")
	_look((_head(ruth) + _head(danny)) * 0.5, 1.2)
	await _wait(0.8)
	# on their doorstep she hums it, beginning with the note he never got to
	_sfx("hum_back", ruth.head.global_position, [ruth], 3.0)
	cinema.black(1.0, 5.0)
	await _wait(5.2)
	_hands_let_go()
	_on_road = false
	_warm = false
	for p in [danny, ruth, them]:
		_away(p)
	them.watch = null
	for b in main.get_children():
		if b is Blood:
			b.queue_free()
	_put_out()
	main.fire.burn = 0.0
	main.player.careful = 1.0
	_hush(1.0, 5.0)
	await voice.say("n_road")
	await _wait(0.6)
	await voice.say("n_hum")
	await _wait(0.9)
	await voice.say("n_slippers")
	await _wait(1.6)
	await voice.say("n_saw")
	await _wait(2.0)


## Nothing coming.
func _quiet() -> bool:
	if _due > 0:
		return false
	for c in _cars:
		var node: Node3D = c.node
		if (main.player.global_position.x - node.global_position.x) * signf(c.vx) > -3.0:
			return false
	return true


func _bot_road() -> void:
	while _road < 4: # (struck: once more)
		await _until(func(): return not _struck_now, 9.0)
		if _road < 2:
			await _bot_to_the_kerb()
		await _bot_over_the_road()
	_bot_over = true


func _bot_to_the_kerb() -> void:
	var clear := func(): return _cars.is_empty() and _due == 0
	await _bot_go(Vector3(1.4, 0, 14.1))
	await _bot_go(Vector3(3.6, 0, 14.1))
	await _wait(2.2)
	await _look(Vector3(14.0, 1.0, 16.5), 0.4)
	_shot("96_a_car")
	await _until(clear, 20.0)
	await _bot_go(Vector3(4.2, 0, 15.7))
	await _bot_go(Vector3(8.7, 0, 15.7))
	await _bot_go(Vector3(8.7, 0, 14.5))
	await _bot_go(KERB)


func _bot_over_the_road() -> void:
	await _until(func(): return _road in [2, 3], 3.0)
	if _road == 2:
		await _wait(5.5)
		await _look(Vector3(20.0, 0.8, 19.0), 0.4)
		_shot("96b_at_the_kerb")
		await _until(func(): return _quiet(), 30.0)
		_press(KEY_SPACE)
		await _wait(0.5)
		_press(KEY_SPACE)
		await _until(func(): return _go, 3.0)
		if not _go and not _struck_now:
			print("ERROR: the bot could not give them the two clicks")
			_away_you_go()
	if _road == 3:
		await _bot_go(Vector3(12.0, 0, 22.4))
		await _bot_go(Vector3(15.0, 0, 22.6))
	await _wait(0.5)


## The room it was all told from.
func _years_later() -> void:
	main.scanner.clear()
	main.power(true)
	main.player.led = PackedVector3Array()
	main.place_player(Last.SEAT, Last.DISC, true, 1.12)
	if main.coin: # (you never threw it)
		_prop("Coin").global_position = Vector3(118.15, 1.117, 0.67)
	_hush(0.25, 0.5)
	await _wait(0.8)
	await cinema.card("", "YEARS LATER", 2.4, 30)
	cinema.bars(true, 0.1)
	cinema._black.color.a = 0.0
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE", 9.0, Callable(), 25.0)
	await _wait(1.0)
	_shot("97_years_later")
	await voice.say("n_listen")
	main.release_player()
	main.player.eye_height = 1.55 # (you have grown)
	cinema.bars(false)
	var arm: Node3D = main.house.find_child("ToneArm2", true, false)
	arm.rotation = Vector3.ZERO
	arm.add_to_group("interactive")
	arm.set_meta("tell", "needle")
	may_use = true
	if bot:
		_bot_needle(arm)
	await _wait_event("needle", "E     THE NEEDLE", 12.0, Callable(), 60.0)
	arm.remove_meta("tell")
	cinema.prompt("")
	var head := Vector3(0.0, 0.014, 0.214) # (as Ruth did, that evening)
	main.you.hold_at[true] = [[arm, head], {"grip": "pinch", "tip": main.you.arms.pinch(true), "aim": Vector3.DOWN, "t": 0.6}]
	await _wait(0.75)
	_sfx("flick", arm.to_global(head), [arm.get_child(1)], 4.0)
	var over := create_tween()
	over.tween_property(arm, "rotation", Vector3(-0.1, 0.0, 0.0), 0.25).set_trans(Tween.TRANS_SINE)
	over.tween_property(arm, "rotation", Vector3(-0.1, -0.62, 0.0), 0.9).set_trans(Tween.TRANS_SINE)
	over.tween_property(arm, "rotation", Vector3(0.0, -0.62, 0.0), 0.45).set_trans(Tween.TRANS_SINE)
	await over.finished
	_sfx("needle_down", arm.global_position, [arm], 3.0)
	main.you.hold_at.clear()
	await _wait(1.4)
	main.song.hue = 0.08
	main.song.many = 1.0
	main.song.play_in("last")
	main.song.play()
	await _wait(3.0)
	_is_her(Vector3(119.0, 0, -0.55), Last.SEAT, "sit") # nobody sits in that chair
	await _wait(5.0)
	_look(Vector3(119.0, 1.0, -0.5), 2.5)
	await _wait(3.4)
	await _shot("98_nobody_sits_in_that_chair")
	await _wait(5.0)
	var door := Vector3(118.97, 1.1, 2.0)
	_put(danny, Vector3(118.74, 0, 2.72), Vector3(118.8, 0, 0))
	_put(ruth, Vector3(119.28, 0, 2.76), Vector3(119.2, 0, 0))
	danny.scale = Vector3.ONE * 1.27 # (so has he)
	for p in [danny, ruth]:
		p.watch = main.player.camera
		await _raps(p, 1, Vector3(118.92 if p == danny else 119.1, 1.24, 2.17), "", [], 0.0, true, func():
			main.law.happen("knock", door, {"db": 4.0, "tint": BLUE if p == danny else YELLOW, "parts": [main.house._doors["LastDoor"]]})
			main.sound_sight.pulse(door - Vector3(0, 0, 0.2), 1.4, 2.8, 1.4))
	_look(door, 1.2)
	await _wait(0.8)
	await voice.say("n_clear")
	_seen.clear()
	if bot:
		_bot_last_door()
	await _wait_event("door", "E     OPEN THE DOOR", 12.0, Callable(), 40.0)
	may_use = false
	cinema.prompt("")
	cinema.bars(true, 1.0)
	main.player.seated = true
	_look((_head(danny) + _head(ruth)) * 0.5 - Vector3(0, 0.12, 0), 1.0)
	await _wait(1.2)
	# it began with a click. You can say it now without a word: is somebody there?
	_seen.clear()
	await _wait_event("scan", "SPACE", 6.0, Callable(), 12.0)
	if not _seen.has("scan"):
		main.scanner.scan(main.player.camera.global_position)
	cinema.prompt("")
	await _wait(1.3)
	await _shot("99_all_clear")
	await _wait(2.4)
	cinema.black(1.0, 4.0)
	await _wait(4.5)
	await cinema.card("", "ECHO", 3.4, 76)
	main.song.tear_off()
	_away(main.mother)
	danny.scale = Vector3.ONE
	_away(danny)
	_away(ruth)
	await cinema.card("", "If home is not safe, tell someone you trust.\nIf they don't listen, tell someone else.", 5.0, 24)


func _bot_needle(arm: Node3D) -> void:
	await _bot_go(Vector3(119.9, 0, -0.85))
	await _look(arm.global_position, 0.4)
	await _wait(0.5)
	_press(KEY_E)


func _bot_last_door() -> void:
	await _bot_go(Vector3(119.05, 0, 1.55)) # (the handle is as far as an arm is long)
	if not may_use: # (a press on the way has opened it)
		return
	await _look(Vector3(118.95, 1.1, 2.1), 0.4)
	await _wait(0.4)
	_press(KEY_E)
	await _until(func(): return not may_use or _seen.has("door"), 2.5)
	if may_use and not _seen.has("door"):
		print("ERROR: the bot could not open the last door")
		_seen["door"] = 1
