extends "res://scripts/story/stage.gd"

# --- 1a. The last lesson ----------------------------------------------------------
# The world as it was before. Nothing here is a hint of anything. Who wants what:
#   the teacher  wants bats in their heads by Monday. She likes Mara, and does not say so.
#   Danny        is hungry, and bored, and forgets that you are blind. That is what you like about him.
#   Tom          wants nobody to know.
#   you          would like some more afternoons like this one.
# What it teaches: a sound draws what makes it, a click draws everything, a smell has a colour, and
# a colour can be followed back to where it came from.

const School := preload("res://scripts/house_school.gd")


const Puff := preload("res://scripts/puff.gd")


const Chalk := preload("res://scripts/chalk.gd")


const TOM := 0


const TEACHER := 1


const BEN := 2


const LILY := 3


const SAM := 4


const FART := Color(0.62, 0.82, 0.1)


const QUITE := 0.34               # how loud (and so how bright) a class is that is being quiet


var _board: Node3D                # what the chalk writes


var _cloud: Node3D


var _scent: Node3D


func _the_lesson() -> void:
	_class_sits_down()
	main.scanner.set_loud(0.0)
	main.sound_sight.hush = 0.0
	if _board:
		_board.queue_free()
	_board = Chalk.new()
	var words: Array = Chalk.words("HOW A BAT SEES", Vector2(-1.62, 0.4), 0.19)
	var all: Array = words + Chalk.bat(Vector2(-0.5, -0.26), 1.12)
	_board.setup(all, Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), School.BOARD))
	main.add_child(_board)
	main.place_player(School.YOURS, School.BOARD, true, 1.12)
	_smell_strength(0.0, 0.0)
	var up := create_tween() # a class is never quite quiet
	up.tween_method(main.scanner.set_loud, 0.0, QUITE, 5.0)
	if not from in ["fart", "orange"]:
		await _how_a_bat_sees(words.size())
	else:
		_board.head = _board.length
		cinema.black(0.0, 0.3)
		cinema.bars(true, 0.1)
	if from != "fart":
		await _who_has_an_orange()
	await _somebody_did()
	await _the_window()
	await voice.say("n_tell")
	await _wait(0.4)
	# and then it is over
	_the_bell_rings()
	await _wait(0.45)
	voice.say("t_monday")
	for i in [LILY, BEN, SAM, TOM]:
		var kid: Node3D = main.kids[i]
		_sfx("chair_scrape", kid.global_position + Vector3(0.1, 0.05, 0), [], 0.0)
		kid.life.hold = false
		_walk(kid, [Vector3(kid.global_position.x + 0.1, 0, lerpf(kid.global_position.z, 4.6, 0.45)), Vector3(63.4, 0, 3.9), Vector3(62.6, 0, 2.2)], 1.9)
		await _wait(0.16)
	await _wait(1.5)
	await cinema.black(1.0, 0.35)
	_the_bell_stops()
	main.scanner.set_loud(0.0)
	_board.queue_free()
	_board = null
	for c in [_cloud, _scent]:
		if is_instance_valid(c):
			c.queue_free()
	for p in main.kids + [danny]:
		p.life.hold = false
		_away(p)
	main.kids[TEACHER].scale = Vector3.ONE * 0.84


func _the_bell_rings() -> void: # (school.gd: it hangs in the corridor)
	pass


func _the_bell_stops() -> void:
	pass


# --- Who sits where -----------------------------------------------------------

func _class_sits_down() -> void:
	var seats := {TOM: [1, 0], BEN: [1, 2], LILY: [0, 2], SAM: [0, 0]}
	for i in seats:
		var kid: Node3D = main.kids[i]
		var x: float = School.ROWS[seats[i][0]] + School.BEHIND
		_put(kid, Vector3(x, {LILY: 0.075, SAM: 0.045}.get(i, 0.0), School.AISLES[seats[i][1]]), Vector3(x - 1.0, 0, School.AISLES[seats[i][1]]), "sit")
	_put(danny, Vector3(School.YOURS.x, 0, 3.9), Vector3(60, 0, 3.9), "sit")
	var she: Node3D = main.kids[TEACHER]
	she.scale = Vector3.ONE * 1.1
	_put(she, Vector3(60.82, 0, 5.4), Vector3(60, 0, 5.4))
	for who in {"tom": TOM, "teacher": TEACHER, "ben": BEN, "lily": LILY, "sam": SAM}:
		if not voice._mouths.has(who):
			var mouth: AudioStreamPlayer3D = main._speaker(5.0, 3.0)
			voice.add_mouth(who, mouth)
			main.sound_sight.add_voice(main.kids[{"tom": TOM, "teacher": TEACHER, "ben": BEN, "lily": LILY, "sam": SAM}[who]], mouth)
	_bag_to(Vector3(66.75, 0, 3.42), 70.0)


## Danny's school bag, with the apple on top.
func _bag_to(at: Vector3, turn := 24.0) -> void:
	var bag := _prop("SchoolBag")
	var apple := _prop("BagApple")
	if not apple.has_meta("in_bag"):
		apple.reparent(bag, true)
		apple.set_meta("in_bag", apple.transform)
		apple.set_meta("carried", true) # (its smell goes where it goes)
	_carried.erase(bag)
	main.scanner.forget(bag)
	main.scanner.forget(apple)
	bag.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	apple.transform = apple.get_meta("in_bag")
	apple.get_meta("smell_source").gain = 1.0


# --- How a bat sees -----------------------------------------------------------

func _how_a_bat_sees(words: int) -> void:
	await cinema.card("FRIDAY, TEN TO THREE", "SCHOOL", 1.8)
	cinema.bars(true, 0.1)
	await _wait(0.4)
	cinema.black(0.0, 0.2)
	await _writes(0, words, 1.9)
	await _wait(0.3)
	get_tree().create_timer(2.6, false).timeout.connect(_shot.bind("00a_chalk"))
	_writes(words, _board.marks.size(), 1.5)
	await voice.say("t_notblind")
	await _until(func(): return main.kids[TEACHER].hold_at.is_empty(), 12.0)
	await _wait(0.5)
	_face(main.kids[TEACHER], main.player.global_position)
	await _shot("00b_a_bat")
	voice.say("b_likemara")
	await _wait(0.5)
	_giggles(LILY)
	await _wait(0.9)
	await voice.say("t_exactly")
	for i in [BEN, LILY, SAM, TOM]:
		main.kids[i].glance(main.player.camera, 6.0)
	voice.say("b_doit")
	await _wait(1.0)
	await _wait_event("scan", "SPACE     CLICK YOUR TONGUE")
	await _wait(0.9)
	await _shot("00c_do_it")
	voice.say("all_whoa")
	await _wait(1.4)
	await voice.say("n_doit")
	_face(main.kids[TEACHER], Vector3(60, 0, main.kids[TEACHER].global_position.z))
	await _wait(0.4)


## The chalk goes on, from one stroke to another. She is left-handed, so she never hides what she has
## written; her feet follow her arm.
func _writes(first: int, last: int, speed: float) -> void:
	var she: Node3D = main.kids[TEACHER]
	for i in range(first, last):
		var a: float = _board.marks[i][0]
		var b: float = _board.marks[i][1]
		_sfx("chalk", _board.point(a), [], 0.0 if b - a > 0.14 else -5.0)
		var tw := create_tween()
		tw.tween_method(func(h: float):
			_board.head = h
			var at: Vector3 = _board.point(h)
			she.hold_at = {false: at + Vector3(0.07, 0, 0)}
			she.global_position.z = lerpf(she.global_position.z, at.z - 0.62, 0.06), a, b, maxf((b - a) / speed, 0.05))
		await tw.finished
		await _wait(0.055)
	she.hold_at = {}


# --- Smells have colours -----------------------------------------------------------

const SMELLS := {"Orange": 5.0, "TeacherMug": 24.0, "BagApple": 1.2}


## How much you notice what the room smells of (0: you were not paying attention).
func _smell_strength(to: float, seconds: float) -> void:
	for n in SMELLS:
		var s = _prop(n).get_meta("smell_source")
		if seconds <= 0.0:
			s.gain = to * SMELLS[n]
		else:
			create_tween().tween_property(s, "gain", to * SMELLS[n], seconds).set_trans(Tween.TRANS_SINE)


func _who_has_an_orange() -> void:
	var note := _prop("DannysNote")
	note.global_position = Vector3(65.72, 0.724, 4.02)
	_look(_head(danny), 0.9)
	danny.hold_at = {false: note.global_position}
	await _wait(0.5)
	_sfx("cloth", note.global_position, [note], 2.0)
	create_tween().tween_property(note, "global_position", Vector3(65.78, 0.724, 4.42), 0.7).set_trans(Tween.TRANS_SINE)
	_look(Vector3(65.78, 0.72, 4.42), 0.8)
	main.live.touch(note, 5.0)
	await _wait(0.8)
	danny.hold_at = {}
	may_use = true
	await _wait_event("use", "E     TAKE THE NOTE")
	may_use = false
	var cam: Camera3D = main.player.camera
	_sfx("cloth", note.global_position, [note], 0.0)
	main.live.touch(note, 30.0)
	await _flies(note, cam.global_position + Vector3(-0.42, -0.17, -0.02), 0.45, 0.03, Vector3(1.0, 0.3, 0.2))
	_look(_head(danny), 0.8)
	await voice.say("d_note")
	await voice.say("m_note")
	await _wait(0.5)
	await voice.say("d_oh")
	await _shot("00d_a_note")
	await voice.say("d_says")
	_put_away("DannysNote")
	_look(Vector3(62.5, 1.1, 5.0), 1.6)
	_smell_strength(1.0, 3.0)
	var o: Vector3 = School.ORANGE
	_scent = Puff.let_out(main, [[o, 0.0], [o + Vector3(0.12, 0.3, -0.1), 1.6], [Vector3(63.75, 1.15, 5.45), 4.0], [Vector3(64.5, 1.42, 4.95), 6.6],
		[Vector3(65.2, 1.36, 4.5), 9.0], [Vector3(65.75, 1.22, 4.15), 11.2], [_head(danny) + Vector3(-0.1, 0, 0), 13.5]], Color(1.0, 0.42, 0.03), 0.9, 0.2, 0.0)
	_scent.stream(2.5)
	await voice.say("n_smells")
	await _shot("00e_smells_have_colours")
	# whatever you turn to tells you what it is. Only one of them is an orange
	var lines := ["", "n_coffee", "n_danapple"]
	var known := {}
	_peels()
	while true:
		var i := await _turn_to(func(): return [School.ORANGE + Vector3(0, 0.12, 0), School.COFFEE + Vector3(0, 0.15, 0), _prop("BagApple").global_position + Vector3(0, 0.08, 0)],
			"MOUSE     FIND THE ORANGE", 0.55, 8.0, known)
		if i == 0:
			break
		known[i] = true
		await voice.say(lines[i])
	await _shot("00f_an_orange")
	await voice.say("m_lily")
	voice.say("d_psst")
	await _wait(1.1)
	main.kids[LILY].glance(danny.head, 2.5)
	await _wait(0.5)
	await voice.say("l_shh")
	_smell_strength(0.3, 3.0)
	_scent.fade(4.0)


## Under her desk, with one thumb.
func _peels() -> void:
	var lily: Node3D = main.kids[LILY]
	for k in 7:
		if _seen.has("fart"):
			return
		lily.life.act_out([{"t": 0.5, "r": School.ORANGE + Vector3(0.03, 0, 0), "l": School.ORANGE + Vector3(-0.03, 0, 0), "look": Vector3(-0.3, -0.3, 0)},
			{"t": 0.45, "r": School.ORANGE + Vector3(0.05, 0.04, 0.02), "l": School.ORANGE + Vector3(-0.03, 0, 0), "begin": ["scratch", -2.0]}])
		await _wait(1.6)


# --- Somebody did ----------------------------------------------------------------

func _somebody_did() -> void:
	_seen["fart"] = 1
	var tom: Node3D = main.kids[TOM]
	# she has asked for quiet, and for once she gets it
	for p in main.kids + [danny]:
		p.life.hold = true
	create_tween().tween_method(main.scanner.set_loud, QUITE, 0.12, 0.8)
	_look(Vector3(64.3, 1.0, 3.6), 1.6)
	await _wait(2.0)
	var from_: Vector3 = tom.global_position + Vector3(0.13, 0.5, 0.0)
	tom.life.act_out([{"t": 0.45, "sway": 0.055, "lean": 0.35, "look": Vector3(0, 0, 0.1)}, {"t": 1.1, "lean": 0.3}, {"t": 0.35, "sway": 0.0, "lean": 0.0, "look": Vector3(0.12, 0, 0)}])
	await _wait(0.5)
	main.law.happen("fart", from_, {"db": 0.0, "tint": FART})
	main.sound_sight.pulse(from_ + Vector3(0.2, 0.1, 0), 1.0, 1.7, 1.5)
	_cloud = Puff.let_out(main, [[from_, 0.0], [from_ + Vector3(0.42, 0.06, 0.05), 0.8], [Vector3(65.75, 0.82, 3.25), 2.6], [Vector3(66.0, 1.08, 3.75), 6.0],
		[Vector3(65.75, 1.2, 4.25), 11.0], [Vector3(65.3, 1.3, 4.75), 18.0], [Vector3(64.9, 1.35, 5.0), 40.0], [Vector3(64.5, 1.4, 5.2), 90.0]], FART)
	await _wait(0.55)
	await _shot("00g_somebody_did")
	await _wait(1.9) # nobody moves
	await _shot("00h_it_spreads")
	_sfx("sniff", _head(danny), [], 4.0)
	await _wait(0.8)
	danny.life.act_out([{"t": 0.35, "l": "mouth", "lean": -0.5, "look": Vector3(0.25, 0, 0.12)}, {"t": 6.0}])
	await voice.say("d_ohno")
	_giggles(LILY)
	await _wait(0.5)
	_giggles(BEN)
	await voice.say("n_fart")
	main.kids[BEN].glance(main.kids[SAM].head, 3.0)
	await voice.say("d_who")
	var faces := func(): return [_head(tom), _head(main.kids[BEN]), _head(main.kids[LILY]), _head(main.kids[SAM]), _head(danny), _head(main.kids[TEACHER])]
	var said := {}
	while true:
		var i := await _turn_to(faces, "MOUSE     LOOK AT WHOEVER IT WAS", 0.9, 7.0, said)
		if i == 0:
			break
		said[i] = true # no. But it is a nice thought
		await voice.say(["", "b_notme", "l_notme", "s_notme", "d_notme", "t_notme"][i])
		_giggles([0, SAM, BEN, LILY, LILY, BEN][i])
		await _wait(0.6)
	await _wait(0.25)
	await voice.say("m_tom")
	tom.glance(main.player.camera, 2.5)
	await _wait(0.7)
	_everybody_laughs(false)
	await _wait(1.1)
	await _shot("00i_tom")
	voice.say("tm_chair")
	await _wait(1.7)
	# and once more, very small
	for p in main.kids + [danny]:
		p.life.act_out([{"t": 0.1, "lean": 0.1, "mouth": 0.1, "look": Vector3.ZERO}])
	main.scanner.set_loud(0.14)
	await _wait(0.75)
	main.law.happen("fart_small", from_, {"db": 0.0, "tint": FART})
	main.sound_sight.pulse(from_ + Vector3(0.2, 0.1, 0), 0.8, 1.2, 0.7)
	Puff.let_out(main, [[from_, 0.0], [from_ + Vector3(0.3, 0.05, 0.02), 0.6], [from_ + Vector3(0.45, 0.4, 0.1), 3.5], [from_ + Vector3(0.4, 0.8, 0.4), 8.0]], FART, 0.22, 0.3, 0.2)
	await _wait(1.0)
	await voice.say("tm_chair2")
	_everybody_laughs(true)
	await _wait(1.2)
	await _shot("00j_everybody")
	await _wait(1.6)


## She opens the little window. You are the only one who can watch what that does.
func _the_window() -> void:
	var she: Node3D = main.kids[TEACHER]
	var ben: Node3D = main.kids[BEN]
	_look(_head(she), 1.0)
	await voice.say("t_window")
	_after(she, func(): return she.nav_path.is_empty(), 7.0)
	await _walk(she, [Vector3(61.0, 0, 7.15), Vector3(64.9, 0, 7.2)], 1.25)
	_face(she, School.VENT + Vector3(-0.3, 0, 0))
	she.hold_at = {true: School.VENT + Vector3(-0.35, 0.1, -0.08)}
	await _wait(0.6)
	_sfx("door_creak", School.VENT, [], -5.0)
	create_tween().tween_property(_prop("ClassVent"), "rotation:x", -0.6, 0.8).set_trans(Tween.TRANS_SINE)
	main.scanner.forget(_prop("VentPane"))
	await _wait(0.8)
	she.hold_at = {}
	_cloud.turn([[Vector3(65.1, 1.42, 5.1), 1.5], [ben.global_position + Vector3(0.25, 1.25, -0.25), 4.2], [ben.global_position + Vector3(0.1, 1.3, 0.1), 7.0],
		[Vector3(65.2, 1.85, 7.0), 9.6], [Vector3(65.4, 2.42, 7.72), 11.4], [Vector3(65.5, 2.7, 8.8), 13.2]])
	_look(ben.global_position + Vector3(0, 1.3, 0), 2.0)
	await _wait(0.8)
	voice.say("n_warn")
	await _wait(3.4)
	await _shot("00k_i_could_have_warned_him")
	_sfx("sniff", _head(ben), [], 4.0)
	await _wait(0.5)
	ben.life.hold = false
	ben.life.act_out([{"t": 0.25, "r": "mouth", "l": "mouth", "lean": 1.0, "look": Vector3(-0.5, 0, 0)}, {"t": 2.2, "lean": 1.0}, {"t": 0.6, "r": "free", "l": "free", "lean": 0.1, "look": Vector3.ZERO}])
	voice.say("b_ew")
	await _wait(0.5)
	_everybody_laughs(false)
	await _wait(1.6)
	_look(School.VENT, 2.2)
	await _wait(3.2)
	await _shot("00l_out_it_goes")
	await _wait(1.6)


# --- Laughing ------------------------------------------------------------------

func _laughs(p: Node3D) -> void: # with the shoulders, and hardly a sound
	var out := []
	for i in 4:
		out += [{"t": 0.13, "lean": 0.2, "mouth": 0.3}, {"t": 0.14, "lean": 0.06, "mouth": 0.12}]
	p.life.act_out(out + [{"t": 0.4, "lean": 0.0, "mouth": 0.0}])


func _giggles(i: int) -> void:
	var kid: Node3D = main.kids[i]
	_sfx("giggle", _head(kid), [], 0.0)
	_laughs(kid)


## A loud place is a bright place: for as long as they laugh, you can see all of them.
func _everybody_laughs(much: bool) -> void:
	main.law.happen("class_laugh", Vector3(64.3, 1.1, 4.4), {"db": 1.0 if much else -4.0})
	var who: Array = [main.kids[TOM], main.kids[BEN], main.kids[LILY], main.kids[SAM], danny]
	for p in who:
		p.life.hold = false
		var out := [{"t": randf_range(0.02, 0.2)}]
		for i in randi_range(6, 8) if much else randi_range(3, 5):
			out += [{"t": randf_range(0.11, 0.15), "mouth": 1.0, "lean": -0.15, "look": Vector3(0.35, 0, randf_range(-0.1, 0.1))}, {"t": 0.13, "mouth": 0.45, "lean": 0.45 if much else 0.2, "look": Vector3(-0.05, 0, 0)}]
			if much and randf() < 0.35:
				out[-1]["hit"] = ["bump", 4.0, "r"]
		p.life.act_out(out + [{"t": 0.6, "lean": 0.0, "mouth": 0.1, "look": Vector3.ZERO}])
	var loud := create_tween()
	loud.tween_method(main.scanner.set_loud, QUITE, 1.0 if much else 0.7, 0.18)
	loud.tween_interval(1.3 if much else 0.6)
	loud.tween_method(main.scanner.set_loud, 1.0 if much else 0.7, QUITE, 2.4 if much else 1.4)
	for i in 13 if much else 8:
		for p in who:
			if randf() < 0.55:
				main.sound_sight.pulse(_head(p), (1.5 if much else 1.1) * (1.0 - i / 15.0), 2.0 if much else 1.5, 0.32)
		await _wait(0.2)


# --- Turning to something --------------------------------------------------------

## Which of these places is in the middle of what you face (-1: none of them), within so many degrees.
func _facing(places: Array, within: float) -> int:
	var cam: Camera3D = main.player.camera
	var best := -1
	var least := deg_to_rad(within)
	for i in places.size():
		var a: float = (-cam.global_basis.z).angle_to(places[i] - cam.global_position)
		if a < least:
			least = a
			best = i
	return best


## You turn to one of these places and stay with it: which one? (`places`: a function, people move.
## The first of them is the right one: the bot goes for that.) `but`: these have had their turn.
func _turn_to(places: Callable, hint: String, seconds := 0.6, within := 8.0, but := {}) -> int:
	cinema.prompt(hint)
	var on := -1
	var t := 0.0
	var waited := 0.0
	while true:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		waited += delta
		if bot and waited > 1.3:
			waited = -60.0
			_look(places.call()[0], 0.7)
		var i := _facing(places.call(), within)
		if but.has(i):
			i = -1
		t = t + delta if i == on and i >= 0 else 0.0
		on = i
		if t > seconds:
			break
	cinema.prompt("")
	return on
