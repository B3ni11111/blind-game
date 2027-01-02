extends "res://scripts/story/rain.gd"

func begin(chapter: int) -> void:
	dread = _bed("res://audio/dread_loop.wav")
	tension = _bed("res://audio/tension_loop.wav")
	once = AudioStreamPlayer.new()
	once.bus = &"Music"
	add_child(once)
	letters = Letters.new()
	add_child(letters)
	_fight = _player_3d(4.0, 40.0)
	_fight.stream = main.Weather._loop("res://audio/struggle_loop.wav")
	_fight.volume_db = 5.0
	_fight.global_position = Vector3(-0.7, 1.0, 1.0)
	_fight_light = main.sound_sight.add_light(_fight, 5.0, 1.4)
	_fight_light.hushes = false
	_fight_light.reach = 30.0 # you can follow it back from the kitchen
	voice.speaking.connect(_someone_speaks)
	cinema._black.color.a = 1.0
	main.sound_sight.hush = 1.0
	_run(chapter)


const WRITTEN := {1: "HA", 4: "M", 6: "WARMNO", 7: "MO", 9: "NO"} # the letters each chapter writes with

func _run(c: int) -> void:
	while c <= 11:
		main.checkpoint(c)
		_reset()
		Letters.prepare(WRITTEN.get(c, ""))
		print("story: chapter %d at t=%.1f" % [c, main._t])
		match c:
			0: await _prologue()
			1: await _school()
			2: await _the_guest()
			3: await _hide_and_seek()
			4: await _supper()
			5: await _the_wood()
			6: await _the_fire()
			7: await _her_records()
			8: await _at_night()
			9: await _the_axe()
			10: await _the_smoke()
			11: await _the_rain()
		print("story: chapter %d done at t=%.1f" % [c, main._t])
		c += 1
		if only:
			get_tree().quit()
			return
	main.checkpoint(0)
	print("story: finished at t=%.1f" % main._t)
	if shots != "": # (a test run)
		get_tree().quit()
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- What the player did ------------------------------------------------------

## (A click turns no heads: they know by now what it is. Where the story wants them to look at you for it,
## the scene says so: stage.gd `_they_look`.)
func event(what: String) -> void:
	_seen[what] = int(_seen.get(what, 0)) + 1
	if what == "scan" and _night == "dark":
		_ambush_seen()


# --- Every frame --------------------------------------------------------------

func _process(delta: float) -> void:
	_line_wait -= delta
	_breathes(delta)
	_swings(delta)
	_sways(delta)
	_reeks(delta)
	_crowd_moves()
	_dances(delta)
	_how_he_is()
	if main._ending != "":
		letters.drop()
		for p in [dread, tension]:
			p.volume_db = -80.0
		return
	if _night != "":
		_keys_jingle(delta)
		if _night == "hunt":
			_he_looks(delta)
		var hunting: bool = main.stalker.enabled and main.stalker.state == 1
		_tension = move_toward(_tension, clampf(main.fear.level * 1.3, 0.0, 1.0) if hunting else 0.0, delta * 0.9)
		if _night == "dark":
			_ambush_t += delta
			var d: float = father.global_position.distance_to(main.player.global_position)
			if d < 1.25 and absf(father.global_position.y - main.player.global_position.y) < 1.0 and not main._hide:
				_one_breath() # you walked right up to him
				_ambush_over(0.9, "f_mara", main.player.global_position)
			elif _ambush_t > 45.0: # you waited him out
				father.act = ""
				main.fear.npc = father
				main.stalker.start_round(NIGHT_ROUND, 0.5, 4)
				_night = "hunt"
				hum.play()
	tension.volume_db = linear_to_db(maxf(_tension * 0.35, 0.0001))
	if _fight_left > 0.0:
		_fight_left -= delta
		if _fight_left <= 0.0: # too late
			_away(ruth)
			main._caught()
