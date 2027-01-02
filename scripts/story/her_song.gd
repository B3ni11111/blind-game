extends "res://scripts/story/hearth.gd"

# --- 7. Her room: the song ------------------------------------------------------
# Their mother's voice, off the only record there is of it, and a music box behind her. It begins as
# the scratch of a needle and one colour, softly, because of him; they talk about her for the first
# time in a year; and then they want it louder, and the big knob is under your hand. The more you
# turn it, the more of her there is, until she is not in the box any more but all round you, and the
# room lets go. Your clicks go into the song: every one comes back on the beat, smeared, and weaker,
# and then you have none. Nobody says a word about what happens then, because it only happens to
# you: you see her. They do not. (And it is loud now. It was you who turned it up.)

const Trip := preload("res://scripts/trip.gd")
const UP := 2.7                                     # the floor of the upper storey
const RUG := Vector3(12.75, UP, 2.75)               # the middle of Ruth's room
const BY_THE_RECORDS := Vector3(14.15, UP + 0.05, 1.82)
const HER_ROOM := [Vector3(10.1, UP, 0.7), Vector3(15.5, UP + 2.6, 5.1)]
const SOFT := -13.0                                 # dB: so that he does not hear it
const FULL := 7.0

var trip: Trip
var _dancing := 0.0              # how long they have been turning round each other (0: they are not)
var _ring: Array = []            # who is in it: two of them hold both hands; with her it is three, hand in hand
var _ring_a := 0.0
var _ring_k := 5.0               # how quickly each of them is where they belong in it
var _spin := 0.4                 # rad/s
var _whirl := 0.0                # she goes round once by herself, and her skirt opens
var _smiles := false             # she has stopped singing, to look at you
var _beat := -1


func _dances(delta: float) -> void:
	var m: Node3D = main.mother
	if trip and trip.on: # slowly, and it does not get any deeper
		trip.slow = letters.held()
		letters.clear = ["Music"]
	else:
		letters.clear = []
	if m.visible:
		m.figure._mat.live.set_shader_parameter("foot", m.global_position.y)
		var loud: float = 0.0 if _smiles else main.song.note_now()[1] # it is she who sings
		m.talking = lerpf(m.talking, clampf(loud * 1.1, 0.0, 1.0), minf(1.0, delta * 12.0))
		m.figure._mat.live.set_shader_parameter("voice", m.talking)
	if _dancing <= 0.0 or _ring.is_empty():
		return
	_dancing += delta
	_ring_a += _spin * delta * smoothstep(0.0, 2.0, _dancing)
	var n := _ring.size()
	for k in n:
		var p: Node3D = _ring[k]
		var a := _ring_a + TAU * k / n
		p.global_position = p.global_position.lerp(RUG + Vector3(sin(a), 0, cos(a)) * (0.36 if n == 2 else 0.56), minf(1.0, delta * _ring_k))
		if p == m and _whirl != 0.0:
			p.rotation.y = a + _whirl
		else:
			_face(p, RUG)
		if n > 2: # hand in hand in hand
			for other in [_ring[(k + 1) % n], _ring[(k + n - 1) % n]]:
				var to: Vector3 = other.global_position - p.global_position
				var right := to.dot(p.global_basis.x) > 0.0
				p.hold_at[right] = [p.global_position + to * 0.5 + Vector3(0, 0.84 + 0.05 * sin(TAU * main.song.beat() / 3.0), 0), {"grip": 0.02, "tip": p.arms.fist(right, 0.015), "out": 0.6, "stay": true}]
	# their feet: one, and all of them; two, three, and one of them each
	var b := floori(main.song.beat())
	if b != _beat:
		_beat = b
		for k in n:
			if b % 3 == 0 or b % n == k:
				main.law.happen("step_soft", _ring[k].global_position, {"db": -4.0 if b % 3 == 0 else -9.0, "ring": "soft"})


## From one foot to the other, a bar each: two of them to the same side, three of them round.
func _to_the_song(p: Node3D) -> void:
	var other := PI if _ring.size() == 2 and _ring[1] == p else 0.0
	p.in_time = func() -> float: return PI * main.song.beat() / 3.0 + other


func _many(to: float, seconds: float) -> void: # how many colours there are at once
	create_tween().tween_property(main.song, "many", to, seconds)


func _upto(to: float, seconds := 0.0) -> void: # there is this much of her, from the ground up (m)
	var m: ShaderMaterial = main.mother.figure._mat.live
	if seconds <= 0.0:
		m.set_shader_parameter("upto", to)
	else:
		create_tween().tween_method(func(v: float): m.set_shader_parameter("upto", v), float(m.get_shader_parameter("upto")), to, seconds).set_trans(Tween.TRANS_SINE)


func _ghost(to: float, seconds: float) -> void: # their mother, as far as the song can make her
	var m: ShaderMaterial = main.mother.figure._mat.live
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("ghost", v), float(m.get_shader_parameter("ghost") if m.get_shader_parameter("ghost") != null else 0.0), to, maxf(seconds, 0.01))
	if to <= 0.0:
		tw.tween_callback(func(): _away(main.mother))


func _she_is(big: float) -> void: # how big she is: a memory can be any size
	main.mother.scale = Vector3.ONE * big
	main.mother.figure._mat.live.set_shader_parameter("big", big)


func _is_her(at: Vector3, face: Vector3, act := "") -> void:
	_put(main.mother, at, face, act)
	_upto(9.0)
	main.mother.scale = main.mother.scale # (being put somewhere does not change her size)


## Her voice. First it is only colour. Then they begin to talk about her, for the first time in a
## year, and with everything they remember there are more colours.
func _her_song() -> void:
	main.song.many = 0.1
	await _wait(2.4)
	await _shot("43_the_first_notes")
	await voice.say("n_colour")
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 1.6).set_trans(Tween.TRANS_SINE)
	_walk(ruth, [Vector3(14.62, UP, 2.35), Vector3(13.8, UP, 2.5), RUG + Vector3(0.36, 0, 0)], 0.8) # (behind you)
	_walk(danny, [RUG + Vector3(-0.36, 0, 0)], 0.8)
	_look(RUG + Vector3(0, 1.0, 0), 1.6)
	_many(0.4, 5.0)
	await _until(func(): return ruth.nav_path.is_empty(), 7.0)
	_face(ruth, danny.global_position)
	_face(danny, ruth.global_position)
	await voice.say("d_toast")
	_laughs(ruth)
	await voice.say("r_toast")
	_laughs(danny)
	await _shot("44_they_remember")
	_many(0.75, 6.0)
	await voice.say("d_voices")
	await _wait(0.3)
	create_tween().tween_property(main.song, "hue", 1.06, 2.0) # (oranges)
	await voice.say("r_oranges")
	await _wait(0.8)
	await voice.say("r_dance")
	_ring = [ruth, danny]
	for pair in [[ruth, danny], [danny, ruth]]:
		pair[0].partner = pair[1]
		_to_the_song(pair[0])
		pair[0].become("dance", 0.7)
	_ring_a = PI / 2
	_spin = 0.4
	_dancing = 0.001
	_many(1.0, 5.0)
	await _wait(4.4)
	await _shot("46_dancing")
	await _turn_it_up()
	await _the_trip()


## The knob, and everything that goes with it: how loud she is, and how much of her has left the box.
func _turned_to(k: float) -> void:
	_prop("LoudKnob").rotation.z = lerpf(2.0, -2.35, k)
	main.song.loud = lerpf(SOFT, FULL, k)
	main.song.player.unit_size = lerpf(main.song.UNIT, 6.0, k)
	if trip == null or not trip.on:
		return
	var e := smoothstep(0.2, 1.0, k)
	trip.turned = k
	trip.smear = k
	trip.level = smoothstep(0.12, 0.85, k)
	trip.open = 0.1 * e
	trip.eye({"stay": 0.86 * e, "zoom": 1.0 + 0.004 * e, "hue": 0.012 * e, "warp": 0.0005 * e, "vivid": 0.5 * e})
	_spin = lerpf(0.4, 0.9, e)


## "Louder!" The big knob is under your fingers. As long as you hold on to it, it goes on turning, and
## she comes out of the little box and into the room. At the end of it there is nothing else.
func _turn_it_up() -> void:
	var knob: Node3D = _prop("LoudKnob")
	var top: Node3D = _prop("LoudKnobTop")
	var said := _saying("d_louder")
	await _wait(0.6)
	await _look(knob.global_position, 1.2)
	await _until(func(): return said[0], 5.0)
	var ridge: Node3D = _prop("LoudKnobRidge")
	var feel := func(s: float) -> void:
		main.live.touch(top, s)
		main.live.touch(ridge, s)
	var click := func(db: float) -> void: # (you feel where it points)
		_sfx("flick", knob.to_global(Vector3(0, 0.045, 0.02)), [], db)
	feel.call(9.0)
	# finger and thumb round it. They turn as far as a hand turns, and it goes on under them
	var grasp := {"grip": "pinch", "tip": main.you.arms.pinch(true), "t": 0.6, "stay": true}
	var turned := func(k: float) -> void:
		grasp["turn"] = Basis(Vector3.BACK, lerpf(0.9, -1.2, k)) * Basis(Vector3.RIGHT, PI / 2)
	turned.call(0.0)
	main.you.hold_at[true] = [[knob, Vector3(0, 0, 0.018)], grasp]
	click.call(-8.0)
	create_tween().tween_property(main.player, "eye_height", 1.12, 1.8).set_trans(Tween.TRANS_SINE) # (closer)
	_zoom(58.0, 1.8)
	said = _saying("r_louder")
	await _wait(1.8)
	await _look(knob.global_position, 0.8)
	await _until(func(): return said[0], 9.0)
	await _shot("47_turn_it_up")
	_begin_the_trip()
	trip.shape(Trip.RIBBONS, 3.0)
	cinema.prompt("HOLD  E     TURN IT UP")
	if bot:
		_key(KEY_E, true)
	var up := 0.0
	var idle := 0.0          # since you last had your hand on it (s)
	var notch := 0
	var had := false
	var asked := false
	var lifted := false      # your face, to where the music is
	var helps := false       # Danny could not wait
	while up < 1.0 and trip.on:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var has := Input.is_physical_key_pressed(KEY_E)
		idle = 0.0 if has else idle + dt
		if has and not had:
			up += 0.03 # (a tap moves it, too)
		had = has
		if has or helps:
			up += dt / 7.5
		up = minf(up, 1.0)
		_turned_to(up)
		turned.call(up)
		if not helps:
			feel.call(0.6)
		if int(up * 11.0) > notch: # it is an old one: you feel every bit of the way
			notch = int(up * 11.0)
			click.call(-9.0)
			if notch == 4:
				voice.say("d_evenmore")
				_laughs(ruth)
				_shot("47b_half_way")
		if up > 0.55 and not lifted:
			lifted = true
			main.you.hold_at[true] = [[knob, Vector3(0, 0, 0.018)], grasp]
			create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 2.4).set_trans(Tween.TRANS_SINE)
			_zoom(75.0, 2.4)
			_look(RUG + Vector3(0, 1.1, 0), 2.4)
		if idle > 6.0 and not asked:
			asked = true
			voice.say("d_evenmore" if up > 0.0 else "d_louder")
		if idle > 14.0 and not helps:
			helps = true
			main.you.hold_at.clear()
			_danny_turns_it(knob)
	cinema.prompt("")
	if bot:
		_key(KEY_E, false)
	click.call(2.0) # it does not go any further
	main.you.hold_at.clear()
	trip.voices = 3
	trip.kick(main.house.DISC_AT, 1.0)
	_laughs(danny)
	_laughs(ruth)
	await _shot("47c_all_the_way_up")


func _danny_turns_it(knob: Node3D) -> void: # (you did not)
	_ring = []
	for p in [ruth, danny]:
		p.partner = null
		p.become("", 0.5)
	await _walk(danny, [Vector3(14.75, UP, 1.8)], 1.2)
	_face(danny, knob.global_position)
	danny.hold_at = {true: [[knob, Vector3(0, 0, 0.03)], {"grip": "pinch", "tip": danny.arms.pinch(true), "aim": Vector3.FORWARD, "t": 0.4}]}
	await _until(func(): return trip.turned >= 1.0, 9.0)
	await _wait(0.4)
	danny.hold_at = {}
	await _walk(danny, [RUG + Vector3(-0.36, 0, 0)], 1.2)
	_ring = [ruth, danny]
	for p in _ring:
		p.partner = danny if p == ruth else ruth
		_to_the_song(p)
		p.become("dance", 0.7)


func your_click() -> Vector2:
	return Vector2(trip.yours, trip.smear) if trip and trip.on else Vector2(1.0, 0.0)


## All that it takes, made in the black at the beginning of the chapter: it is a second in which nothing moves.
func _prepare_the_trip() -> void:
	if trip != null:
		return
	trip = Trip.new()
	main.add_child(trip)
	main.set_meta("trip", trip) # (stage.gd ends it, if the player leaves in the middle)
	trip.setup(main)
	main.song.paints(main.me.figure._mat.live)


func _begin_the_trip() -> void:
	_hush(1.0, 4.0) # the house is not there any more: no fire, no clock, no rain. Her, and them
	_prepare_the_trip()
	cinema.bars(true, 2.5)
	main.player.seated = true
	main.scanner.start_fade()
	trip.begin(RUG, HER_ROOM[0], HER_ROOM[1], main.house.DISC_AT)
	_it_takes_your_clicks()


func _it_takes_your_clicks() -> void: # each of them goes through it all, as strong as it still is
	var n := int(_seen.get("scan", 0))
	while trip.on:
		var now := int(_seen.get("scan", 0))
		if now > n:
			n = now
			trip.kick(main.player.camera.global_position, trip.yours)
		await get_tree().process_frame


func _the_trip() -> void:
	if from in ["petals", "face", "tunnel", "far"]: # (pictures of the later parts only)
		_turned_to(1.0)
		trip.voices = 3
		trip.yours = 0.0
		_put(main.me, main.player.global_position - Vector3(0, 0.05, 0), RUG)
		await trip.next_line()
	else:
		await _it_lets_go()
	if from == "face":
		_three_in_a_ring()
		_upto(9.0)
		trip.voices = 5
		await _here_she_is()
		return
	if not from in ["tunnel", "far"]:
		await _the_word()
		await _here_she_is()
	if from != "far":
		await _through_the_tune()
	await _who_holds_it()


func _it_lets_go() -> void:
	var t := trip
	var cam: Camera3D = main.player.camera
	var m: Node3D = main.mother
	var me: Node3D = main.me
	# Still in your own head. The tune is out of the box, in ribbons; and your clicks go with it: they
	# come back on the beat, and there is less of them every time, and then there are none
	if from == "trip":
		_turned_to(1.0)
		t.shape(Trip.RIBBONS, 2.0)
		t.voices = 3
	var n := 3
	while t.till(n) < 9.0:
		n += 1
	var out: int = t.lines + n
	var s: float = t.till(n)
	_your_last_clicks(s - 3.4)
	await _wait(s * 0.22)
	await _shot("50_ribbons")
	# The walls come down
	create_tween().tween_property(t, "open", 1.0, s * 0.66).set_trans(Tween.TRANS_SINE)
	_look(Vector3(11.0, UP + 1.6, 3.6), s * 0.6)
	await _wait(s * 0.4)
	await _shot("51_the_walls_come_down")
	while t.lines < out and t.on:
		await get_tree().process_frame
	# Out of your own head: there is a girl
	_put(me, main.player.global_position - Vector3(0, 0.05, 0), RUG)
	me.figure._mat.live.set_shader_parameter("gain", 1.0)
	s = t.till(2)
	var from: Vector3 = cam.global_position
	var ahead: Vector3 = from - cam.global_basis.z * 2.0
	t.see(func(k: float) -> Array:
		var e := smoothstep(0.0, 1.0, k)
		var at: Vector3 = from.lerp(RUG + Vector3(0.0, 7.6, 0.05), e) + Vector3(1.5, 0.5, -0.6) * sin(e * PI)
		return [at, ahead.lerp(RUG, smoothstep(0.0, 0.45, k)), 0.6 * e * e, lerpf(75.0, 60.0, e)], s)
	t.shape(Trip.RECORD, s * 0.7)
	voice.say("n_girl")
	await _wait(s * 0.36)
	await _shot("52_there_was_a_girl")
	t.eye({"folds": 6.0, "fold_turn": 0.0})
	t.eye({"fold_k": 1.0, "zoom": 1.01, "stay": 0.92, "hue": 0.02}, s * 0.3)
	await t.next_line(2)
	# From above: she goes round, and they go round in her
	s = t.till(3)
	t.voices = maxi(t.voices, 4)
	t.see(func(k: float) -> Array: return [RUG + Vector3(0, 7.6 - 3.1 * k, 0.05), RUG, 0.6 + 1.5 * k, 60.0], s)
	t.eye({"fold_turn": 1.9, "turn": 0.004}, s)
	await _wait(0.9)
	await _shot("53_the_record")
	await t.next_line()
	t.shape(Trip.FLOWER, 1.8)
	t.eye({"folds": 8.0})
	await t.next_line()
	await _shot("54_the_flower")
	await t.next_line()


func _your_last_clicks(seconds: float) -> void:
	create_tween().tween_property(trip, "yours", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cinema.prompt("SPACE     CLICK")
	var next := 0.3
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		if trip.yours < 0.12:
			cinema.prompt("")
		if bot and t > next:
			next += 1.5
			_press(KEY_SPACE)
	cinema.prompt("")
	trip.yours = 0.0
	await voice.say("n_noclick")


func _her_place() -> Vector3: # from the middle of the ring to where she is in it
	var a := _ring_a + TAU * 2.0 / 3.0
	return Vector3(sin(a), 0, cos(a))


func _her_next_line() -> int: # (or the one after it, if that one is nearly here)
	return trip.lines + (1 if trip.till(1) > 2.2 else 2)


## A moment before she sings that line: with the letter it is you who brings her.
func _just_before(line: int) -> void:
	while trip.on and (trip.lines < line - 1 or (trip.lines < line and trip.till(1) > 0.35)):
		await get_tree().process_frame


## Two of them, and they dance as they did when there were three: hand in hand, and a hand each for
## nobody. You write the word that nobody in this house says any more, and with every letter there is
## more of her: her feet and the white skirt, her hands in theirs, her face.
func _the_word() -> void:
	var t := trip
	var m: Node3D = main.mother
	var up: float = t.trails.fold_k
	_three_in_a_ring()
	_upto(-1.0)
	t.eye({"fold_k": 0.0, "zoom": 1.003, "turn": 0.0, "stay": 0.84, "hue": 0.01, "warp": 0.0002}, 0.6 if up > 0.0 else 0.0)
	var was: Transform3D = t.lens.global_transform
	var high := maxf(was.origin.y - UP, 2.0)
	var s: float = t.till(2)
	t.see(func(k: float) -> Array: # down to them, and there is a place left in the ring
		var e := smoothstep(0.0, 1.0, minf(k * 1.25, 1.0))
		var at: Vector3 = RUG - _her_place() * lerpf(0.05, 2.7, e) + Vector3(0, lerpf(high, 1.0, e), 0)
		return [at + _her_place() * 0.5 * smoothstep(0.7, 1.0, k), RUG + _her_place() * 0.5 * e + Vector3(0, 0.85 * e, 0), 2.1 * (1.0 - e) * (1.0 if up > 0.0 else 0.0), lerpf(60.0, 52.0, e)], s + 2.5)
	await _wait(s * 0.2)
	voice.say("n_word")
	await _wait(s * 0.55)
	await _shot("55_a_place_for_somebody")
	_ring_k = 5.0
	var line := t.lines + 1
	await _just_before(line)
	var sung: int = t.lines
	var there := func() -> Vector3: return m.global_position
	# M: bare feet, and a white skirt that comes round
	await _letter("M", {"goal": func(): return there.call() + Vector3(0, 0.5, 0), "wide": Vector2(0.34, 0.42), "hue": main.song.hue})
	t.kick(there.call() + Vector3(0, 0.5, 0))
	t.voices = 4
	_upto(1.12, 1.0)
	_whirl = -TAU * 1.25
	create_tween().tween_property(self, "_whirl", 0.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if t.lines == sung: # (she may have begun while the letter stood there)
		await t.next_line()
	main.me.visible = false # (you are where this is seen from)
	line = _her_next_line()
	s = t.till(line - t.lines)
	t.see(func(k: float) -> Array: # (these go on while a letter stands there)
		var e := smoothstep(0.0, 1.0, k)
		return [RUG - _her_place() * lerpf(1.5, 1.9, e) + Vector3(0, lerpf(0.24, 0.45, e), 0), RUG + _her_place() * 0.55 + Vector3(0, lerpf(0.4, 0.62, e), 0), 0.0, 50.0], s + 2.5)
	await _wait(s * 0.4)
	await _shot("55b_her_skirt")
	await _just_before(line)
	sung = t.lines
	# O: her sleeves, and she has each of them by the hand
	await _letter("O", {"goal": func(): return there.call() + Vector3(0, 1.15, 0), "wide": Vector2(0.4, 0.28), "hue": main.song.hue + 0.33})
	t.kick(there.call() + Vector3(0, 1.1, 0))
	_upto(1.62, 1.0)
	if t.lines == sung:
		await t.next_line()
	line = _her_next_line()
	s = t.till(line - t.lines)
	t.see(func(k: float) -> Array:
		var e := smoothstep(0.0, 1.0, k)
		return [RUG - _her_place() * lerpf(1.9, 1.75, e) + Vector3(0, lerpf(0.75, 1.15, e), 0), RUG + _her_place() * 0.55 + Vector3(0, lerpf(0.8, 1.05, e), 0), 0.0, 50.0], s + 2.5)
	await _wait(s * 0.5)
	await _shot("55c_her_hands")
	await _just_before(line)
	sung = t.lines
	# M: and her face
	await _letter("M", {"goal": func(): return _head(m), "wide": Vector2(0.14, 0.16), "hue": main.song.hue + 0.66})
	t.kick(_head(m))
	t.voices = 5
	_upto(9.0, 1.2)
	if t.lines == sung:
		await t.next_line()


func _three_in_a_ring() -> void:
	var m: Node3D = main.mother
	_she_is(1.0)
	_is_her(RUG + _her_place() * 0.56, RUG)
	_ghost(1.0, 0.1)
	_ring_k = 1.4
	_ring = [ruth, danny, m]
	for p in _ring:
		p.partner = null
		_to_the_song(p)
		p.become("dance", 0.8)
	_spin = 0.3


## All of her. She looks at Danny; and then at you, the only one who can see her.
func _here_she_is() -> void:
	var t := trip
	var m: Node3D = main.mother
	var s: float = t.till(2)
	m.watch = danny.head
	t.see(func(k: float) -> Array:
		var e := smoothstep(0.0, 1.0, k)
		return [RUG - _her_place() * lerpf(1.55, -0.02, e) + Vector3(0, lerpf(1.2, 1.66, e), 0), _head(m) - Vector3(0, lerpf(0.12, -0.02, e), 0), 0.0, lerpf(50.0, 37.0, e)], s)
	await _wait(s * 0.3)
	await _shot("55d_there_she_is")
	await _wait(s * 0.2)
	m.watch = t.lens # they do not see her. She sees you, and for as long as that everything else holds still
	_smiles = true
	t.eye({"stay": 0.0, "zoom": 1.0, "hue": 0.0, "warp": 0.0}, s * 0.14)
	await _wait(s * 0.38)
	await _shot("56_she_looks_at_you")
	await t.next_line()
	_smiles = false


func _through_the_tune() -> void:
	var t := trip
	var m: Node3D = main.mother
	var me: Node3D = main.me
	m.watch = null
	_ghost(0.0, 0.1)
	t.shape(Trip.TUNNEL, 0.0)
	t.bare = 1.0
	t.fly = 0.0
	t.flying = 3.2
	t.voices = 5
	var s: float = t.till(3)
	create_tween().tween_property(t, "flying", 6.5, s)
	t.eye({"stay": 0.88, "zoom": 1.016, "hue": 0.03, "folds": 5.0, "fold_turn": 0.4})
	t.see(func(k: float) -> Array: return [RUG + Trip.path(t.fly), RUG + Trip.path(t.fly + 3.0), 0.8 * sin(k * 5.0), 98.0], s)
	await _wait(1.6)
	await _shot("57_through_the_tune")
	await t.next_line()
	t.eye({"fold_k": 0.85, "fold_turn": 1.6}, 1.5)
	await _wait(1.9)
	await _shot("57b_deeper")
	await t.next_line(2)
	# Birds. And under them she has each of them by the hand: the three of them dance, as they used to.
	# You are not in it. You stand where you stood, and you have never heard so much at once
	t.eye({"fold_k": 0.0, "zoom": 1.002, "stay": 0.8, "hue": 0.008, "warp": 0.0})
	t.flying = 0.0
	t.bare = 0.0
	t.shape(Trip.BIRDS, 1.4)
	me.visible = true
	_she_is(1.0)
	_is_her(RUG + Vector3(0, 0, -0.6), RUG)
	_ghost(1.0, 1.4)
	_ring = [ruth, danny, m]
	for p in _ring:
		p.partner = null
		_to_the_song(p)
		p.become("dance", 0.1)
	_face(me, RUG)
	me.watch = m.head
	_spin = 0.55
	s = t.till(2)
	var behind: Vector3 = ((me.global_position - RUG) * Vector3(1, 0, 1)).normalized()
	t.see(func(k: float) -> Array: # (over your own shoulder)
		return [me.global_position + behind * (1.15 - 0.3 * k) + behind.cross(Vector3.UP) * (0.62 - 0.25 * k) + Vector3(0, 1.32 - 0.5 * k, 0), RUG + Vector3(0, 0.95 + 0.75 * k, 0), 0.0, 72.0], s)
	await _wait(s * 0.6)
	await _shot("58_birds")
	await t.next_line(2)
	# She smelled of oranges
	t.shape(Trip.GROVE, 2.2)
	s = t.till(3)
	t.see(func(k: float) -> Array:
		var a := 1.1 + 1.5 * k
		return [RUG + Vector3(cos(a) * (4.2 + 1.2 * k), 0.8 + 3.0 * k * k, sin(a) * (4.2 + 1.2 * k)), RUG + Vector3(0, 1.3, 0), 0.0, 62.0], s)
	await _wait(s * 0.62)
	await _shot("59_oranges")
	await t.next_line(2)
	t.eye({"folds": 10.0, "fold_turn": 0.2})
	t.eye({"fold_k": 1.0, "zoom": 1.03, "stay": 0.95, "hue": 0.05, "turn": 0.01, "fold_turn": 1.4}, t.till(1) * 0.7)
	await _wait(t.till(1) * 0.75)
	await _shot("60_all_of_it")
	await t.next_line()


## From far away: a room, lit, and small. And who holds it.
func _who_holds_it() -> void:
	var t := trip
	var cam: Camera3D = main.player.camera
	var m: Node3D = main.mother
	var me: Node3D = main.me
	t.voices = 1 # (she, and the music box)
	t.band = 1
	t.open = 0.0
	t.shape(Trip.DUST, 0.0)
	t.eye({"fold_k": 0.0, "zoom": 1.0, "turn": 0.0, "stay": 0.7, "hue": 0.0})
	_ring = [ruth, danny] # (in there it is the two of them)
	for p in _ring:
		p.hold_at = {}
		p.partner = danny if p == ruth else ruth
		_to_the_song(p)
	_she_is(8.0)
	_is_her(Vector3(RUG.x + 0.05, UP - 7.6, -1.35), RUG + Vector3(0, 0, 30))
	m.become("", 0.1)
	m.life.act_out([{"t": 2.5, "lean": 1.9, "look": Vector3(-0.45, 0, 0)}, {"t": 40.0, "lean": 1.9, "look": Vector3(-0.45, 0, 0)}])
	m.hold_at = {true: [Vector3(HER_ROOM[0].x - 0.3, UP + 0.5, 2.6), {"grip": "cup", "stay": true}], false: [Vector3(HER_ROOM[1].x + 0.3, UP + 0.5, 2.6), {"grip": "cup", "stay": true}]}
	_ghost(1.0, 3.0)
	var s: float = t.till(3)
	t.see(func(k: float) -> Array:
		var e := smoothstep(0.0, 1.0, k)
		return [Vector3(RUG.x + 3.0 - 3.0 * e, UP + 1.0 + 1.6 * e, 25.0 - 10.0 * e), Vector3(RUG.x, UP + 1.4 + 1.9 * e, 1.5), 0.0, 48.0 - 4.0 * e], s)
	await _wait(0.6)
	voice.say("n_her")
	await _wait(s * 0.4)
	await _shot("61_who_holds_it")
	await t.next_line(2)
	await _wait(t.till(1) * 0.6)
	await _shot("62_she_looks_in")
	await t.next_line()
	# And down again, into your own two eyes
	s = t.till(1)
	var was: Transform3D = t.lens.global_transform
	_look(RUG + Vector3(0, 1.0, 0), 0.1)
	await _wait(0.15)
	t.shape(Trip.NEEDLE, s * 0.8)
	_ghost(0.0, s * 0.8)
	t.see(func(k: float) -> Array:
		var e := k * k * (3.0 - 2.0 * k)
		var c: Vector3 = cam.global_position
		return [was.origin.lerp(c, e), (was.origin - was.basis.z * 14.0).lerp(c - cam.global_basis.z * 2.0, e), 0.0, lerpf(46.0, 75.0, e)], s - 0.15)
	await _wait(s * 0.75)
	_away(me)
	await t.next_line()
	t.home()
	t.voices = 0
	for p in [ruth, danny]:
		p.partner = danny if p == ruth else ruth
		p.hold_at = {}
	_ring = [ruth, danny]
	_spin = 0.4
	t.eye({"stay": 0.0, "warp": 0.0}, 2.0)
	create_tween().tween_property(t, "level", 0.0, 2.0)
	_she_is(1.0)
	await _wait(2.6)
	t.end()
	await voice.say("n_nevertold")
