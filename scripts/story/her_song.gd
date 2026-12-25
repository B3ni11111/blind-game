extends "res://scripts/story/hearth.gd"

# --- 7. Her room: the song ------------------------------------------------------
# Their mother's voice, off the only record there is of it. It begins as the scratch of a needle and
# one colour; they talk about her for the first time in a year; then Danny pushes the wrong lever,
# and when it comes back to the right speed, the room lets go. Nobody says a word about what happens
# then, because it only happens to you: you see her. They do not.

const Trip := preload("res://scripts/trip.gd")
const UP := 2.7                                     # the floor of the upper storey
const RUG := Vector3(12.75, UP, 2.75)               # the middle of Ruth's room
const BY_THE_RECORDS := Vector3(14.15, UP + 0.05, 1.82)
const HER_ROOM := [Vector3(10.1, UP, 0.7), Vector3(15.5, UP + 2.6, 5.1)]

var trip: Trip
var _dancing := 0.0              # how long they have been turning round each other (0: they are not)
var _ring: Array = []            # who is in it: two of them hold both hands, three make a ring
var _ring_a := 0.0
var _spin := 0.4                 # rad/s
var _her := ""                   # what she is doing: "" (the story moves her), "round", "hair"


func _dances(delta: float) -> void:
	var m: Node3D = main.mother
	if m.visible:
		m.figure._mat.live.set_shader_parameter("foot", m.global_position.y)
		var loud: float = main.song.note_now()[1] # it is she who sings
		m.talking = lerpf(m.talking, clampf(loud * 1.1, 0.0, 1.0), minf(1.0, delta * 12.0))
		m.figure._mat.live.set_shader_parameter("voice", m.talking)
		if _her == "hair": # she stands behind him, and strokes his hair
			var out: Vector3 = (danny.global_position - RUG) * Vector3(1, 0, 1)
			var by: Vector3 = danny.global_position + (out.normalized() if out.length() > 0.05 else Vector3.RIGHT) * 0.52
			m.global_position = m.global_position.lerp(by, minf(1.0, delta * 1.6))
			_face(m, danny.global_position)
			m.hold_at = {true: danny.head.global_transform * Vector3(0.02 + 0.05 * sin(Time.get_ticks_msec() * 0.0016), 0.19, 0.03)}
	if _dancing <= 0.0 or _ring.is_empty():
		return
	delta *= main.song.player.pitch_scale
	_dancing += delta
	_ring_a += _spin * delta * smoothstep(0.0, 2.0, _dancing)
	var n := _ring.size()
	for k in n:
		var p: Node3D = _ring[k]
		var a := _ring_a + TAU * k / n
		p.global_position = p.global_position.lerp(RUG + Vector3(sin(a), 0, cos(a)) * (0.36 if n == 2 else 0.64), minf(1.0, delta * 5.0))
		_face(p, RUG)
		if n > 2: # hand in hand in hand
			for other in [_ring[(k + 1) % n], _ring[(k + n - 1) % n]]:
				var to: Vector3 = other.global_position - p.global_position
				p.hold_at[to.dot(p.global_basis.x) > 0.0] = p.global_position + to * 0.5 + Vector3(0, 0.82 + 0.1 * sin(_dancing * 2.6), 0)
		if fmod(_dancing + 0.35 * k, 1.21) < delta: # their feet, on the beat
			main.law.happen("step_soft", p.global_position, {"db": -4.0, "ring": "soft"})
	if _her == "round": # and she goes round the two of them
		var b := PI + 0.45 - 0.3 * _dancing
		m.global_position = m.global_position.lerp(RUG + Vector3(sin(b), 0, cos(b)) * 1.3, minf(1.0, delta * 1.4))
		_face(m, RUG)


func _many(to: float, seconds: float) -> void: # how many colours there are at once
	create_tween().tween_property(main.song, "many", to, seconds)


func _ghost(to: float, seconds: float) -> void: # their mother, as far as the song can make her
	var m: ShaderMaterial = main.mother.figure._mat.live
	var tw := create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("ghost", v), float(m.get_shader_parameter("ghost") if m.get_shader_parameter("ghost") != null else 0.0), to, maxf(seconds, 0.01))
	if to <= 0.0:
		tw.tween_callback(func(): _away(main.mother))


func _she_is(big: float) -> void: # how big she is: a memory can be any size
	main.mother.scale = Vector3.ONE * 1.05 * big
	main.mother.figure._mat.live.set_shader_parameter("big", big)


func _is_her(at: Vector3, face: Vector3, act := "") -> void:
	_put(main.mother, at, face, act)
	main.mother.scale = main.mother.scale # (being put somewhere does not change her size)


## Her voice. First it is only colour. Then they begin to talk about her, for the first time in a
## year, and with everything they remember there are more colours.
func _her_song() -> void:
	main.song.many = 0.1
	await _wait(2.4)
	await _shot("43_the_first_notes")
	await voice.say("n_colour")
	create_tween().tween_property(main.player, "eye_height", main.player.EYE_HEIGHT, 1.6).set_trans(Tween.TRANS_SINE)
	_walk(ruth, [Vector3(13.9, UP, 2.2), RUG + Vector3(0.36, 0, 0)], 0.8)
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
	for pair in [[ruth, danny], [danny, ruth]]:
		pair[0].partner = pair[1]
		pair[0].become("dance", 0.7)
	_ring = [ruth, danny]
	_ring_a = PI / 2
	_spin = 0.4
	_dancing = 0.001
	_many(1.0, 5.0)
	await _wait(4.4)
	await _shot("46_dancing")
	# the little lever: forty-five instead of thirty-three
	var plate: Node3D = _prop("Platter")
	plate.set_meta("tell", "lever")
	_seen.erase("lever")
	may_use = true
	await voice.say("d_lever")
	cinema.prompt("E     THE LITTLE LEVER, BESIDE THE RECORD")
	if bot:
		await _look(plate.global_position, 0.4)
		main._toggle_grab()
	await _until(func(): return _seen.has("lever"), 14.0) # (if you don't, he does it himself)
	cinema.prompt("")
	plate.remove_meta("tell")
	may_use = false
	_sfx("flick", main.song.global_position, [plate], 8.0)
	create_tween().tween_property(main.song.player, "pitch_scale", 1.5, 0.6)
	_look(RUG + Vector3(0, 1.0, 0), 1.2)
	await _wait(0.9)
	_laughs(ruth)
	_laughs(danny)
	await voice.say("r_chipmunk")
	await _wait(1.6)
	await _shot("47_the_wrong_speed")
	_sfx("flick", main.song.global_position, [plate], 8.0)
	# and on its way back down to the right speed, everything goes with it
	_begin_the_trip()
	create_tween().tween_property(main.song.player, "pitch_scale", 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	await _the_trip()


func _begin_the_trip() -> void:
	if trip == null:
		trip = Trip.new()
		main.add_child(trip)
		main.set_meta("trip", trip) # (stage.gd ends it, if the player leaves in the middle)
		trip.setup(main)
		main.song.paints(main.kids[3].figure._mat.live)
	cinema.bars(true, 2.5)
	main.player.seated = true
	main.scanner.start_fade()
	trip.begin(RUG, HER_ROOM[0], HER_ROOM[1], main.house.DISC_AT)
	_she_sings_along()


func _she_sings_along() -> void: # every click of yours goes through it all, and is one more of her
	var n := int(_seen.get("scan", 0))
	while trip.on:
		var now := int(_seen.get("scan", 0))
		if now > n:
			n = now
			trip.kick(main.player.camera.global_position if main.player.camera.current else RUG + Vector3(0, 0.8, 0))
			if trip.voices == 3:
				cinema.prompt("")
		await get_tree().process_frame


func _the_trip() -> void:
	if from in ["petals", "tunnel", "far"]: # (pictures of the later parts only)
		trip.level = 1.0
		trip.voices = 3
		trip.eye({"vivid": 0.5})
		_put(main.kids[3], main.player.global_position - Vector3(0, 0.05, 0), RUG)
		await trip.next_line()
	else:
		await _it_lets_go()
	if not from in ["tunnel", "far"]:
		await _somebody()
	if from != "far":
		await _through_the_tune()
	await _who_holds_it()


func _it_lets_go() -> void:
	var t := trip
	var cam: Camera3D = main.player.camera
	var m: Node3D = main.mother
	var me: Node3D = main.kids[3]
	# Still in your own head. The tune comes out of the needle in ribbons
	create_tween().tween_property(t, "level", 1.0, 4.0)
	t.shape(Trip.RIBBONS, 6.0)
	t.eye({"stay": 0.86, "zoom": 1.004, "hue": 0.012, "warp": 0.0005, "vivid": 0.5}, 5.0)
	create_tween().tween_property(t, "open", 0.1, 5.0)
	cinema.prompt("SPACE     SING WITH HER")
	var waited := 0.0
	while t.voices < 3 and waited < 15.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if bot and int(waited * 0.55) > int((waited - get_process_delta_time()) * 0.55):
			main._do_scan()
	cinema.prompt("")
	t.voices = maxi(t.voices, 3)
	await t.next_line()
	await _shot("50_ribbons")
	# The walls come down
	var s: float = t.till(2)
	create_tween().tween_property(t, "open", 1.0, s * 0.85).set_trans(Tween.TRANS_SINE)
	_look(Vector3(11.0, UP + 1.6, 3.6), s * 0.7)
	await _wait(s * 0.45)
	await _shot("51_the_walls_come_down")
	await t.next_line(2)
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


## Among the petals somebody walks who was not there.
func _somebody() -> void:
	var t := trip
	var m: Node3D = main.mother
	t.eye({"fold_k": 0.0, "zoom": 1.003, "turn": 0.0, "stay": 0.84, "hue": 0.01, "warp": 0.0002})
	var s: float = t.till(2)
	_her = ""
	_she_is(1.0)
	_is_her(RUG + Vector3(-2.3, 0, -1.3), RUG)
	m.become("dance", 0.1)
	_ghost(1.0, 1.6)
	_spin = 0.16
	t.see(func(k: float) -> Array:
		var a := 0.5 + 1.25 * k
		return [RUG + Vector3(cos(a) * 3.4, 0.75 + 0.5 * k, sin(a) * 3.4), RUG + Vector3(0, 0.95, 0), 0.05 * sin(k * 3.0), 55.0], s)
	_her = "hair"
	await _wait(s * 0.72)
	await _shot("55_somebody_among_the_petals")
	await t.next_line(2)
	# She is looking at you
	s = t.till(1)
	_her = ""
	m.hold_at = {}
	m.become("", 0.4)
	m.life.act_out([{"t": 0.9, "look": Vector3(0.0, 0.0, 0.0)}, {"t": 1.2, "look": Vector3(-0.06, 0.0, 0.2)}, {"t": 20.0, "look": Vector3(-0.06, 0.0, 0.2)}])
	var side: Vector3 = ((m.global_position - RUG) * Vector3(1, 0, 1)).normalized()
	_face(m, m.global_position + side.rotated(Vector3.UP, 0.5) * 2.0)
	m.watch = t.lens
	t.see(func(k: float) -> Array:
		var h: Vector3 = _head(m)
		return [h + side.rotated(Vector3.UP, 0.5) * (1.05 - 0.4 * k) + Vector3(0, -0.03, 0), h + Vector3(0, -0.03, 0), 0.0, 40.0], s)
	await _wait(s * 0.66)
	await _shot("56_she_looks_at_you")
	await t.next_line()


func _through_the_tune() -> void:
	var t := trip
	var m: Node3D = main.mother
	var me: Node3D = main.kids[3]
	_her = ""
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
	# Birds. And the three of you go round, under them
	t.eye({"fold_k": 0.0, "zoom": 1.002, "stay": 0.8, "hue": 0.008, "warp": 0.0})
	t.flying = 0.0
	t.bare = 0.0
	t.shape(Trip.BIRDS, 1.4)
	for p in [ruth, danny, me]:
		p.partner = null
		p.become("dance", 0.1)
	_ring = [ruth, danny, me]
	_spin = 0.55
	s = t.till(2)
	t.see(func(k: float) -> Array:
		var a := 2.2 + 0.9 * k
		return [RUG + Vector3(cos(a) * 2.5, 0.22, sin(a) * 2.5), RUG + Vector3(0, 1.25 + 0.5 * k, 0), 0.08 * sin(k * 4.0), 82.0], s)
	await _wait(s * 0.6)
	await _shot("58_birds")
	await t.next_line(2)
	# She smelled of oranges
	t.shape(Trip.GROVE, 2.2)
	s = t.till(3)
	_she_is(1.0)
	_is_her(RUG + Vector3(0.3, 0, -2.1), RUG)
	m.become("dance", 0.1)
	_ghost(1.0, 2.0)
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
	var me: Node3D = main.kids[3]
	t.voices = 1
	t.open = 0.0
	t.shape(Trip.DUST, 0.0)
	t.eye({"fold_k": 0.0, "zoom": 1.0, "turn": 0.0, "stay": 0.7, "hue": 0.0})
	_she_is(8.0)
	_is_her(Vector3(RUG.x + 0.05, UP - 7.6, -1.35), RUG + Vector3(0, 0, 30))
	m.become("", 0.1)
	m.life.act_out([{"t": 2.5, "lean": 1.9, "look": Vector3(-0.45, 0, 0)}, {"t": 40.0, "lean": 1.9, "look": Vector3(-0.45, 0, 0)}])
	m.hold_at = {true: Vector3(HER_ROOM[0].x - 0.3, UP + 0.5, 2.6), false: Vector3(HER_ROOM[1].x + 0.3, UP + 0.5, 2.6)}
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
