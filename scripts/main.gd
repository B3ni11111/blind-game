extends Node3D
## Wires the prototype together: house, player, scanner, people, senses (sound + smell
## sight), live layer, sound. The game's rules are written down in rules.md.
##
## Controls: WASD walk, mouse look around, Space / left click scan, E door / grab / drop /
## use, Tab switch between blind and sighted, Esc release mouse.

const House := preload("res://scripts/house.gd")
const Player := preload("res://scripts/player.gd")
const Scanner := preload("res://scripts/scanner.gd")
const Npc := preload("res://scripts/npc.gd")
const You := preload("res://scripts/you.gd")
const Clear := preload("res://scripts/clear.gd")
const Stalker := preload("res://scripts/stalker.gd")
const Fear := preload("res://scripts/fear.gd")
const LiveLayer := preload("res://scripts/live_layer.gd")
const SoundSight := preload("res://scripts/sound_sight.gd")
const Weather := preload("res://scripts/weather.gd")
const Fire := preload("res://scripts/fire.gd")
const Song := preload("res://scripts/song.gd")
const Happen := preload("res://scripts/happen.gd")
const Taste := preload("res://scripts/taste.gd")
const Warmth := preload("res://scripts/warmth.gd")
const Feast := preload("res://scripts/feast.gd")
const Alive := preload("res://scripts/alive.gd")
const Cinema := preload("res://scripts/cinema.gd")
const Voice := preload("res://scripts/voice.gd")
const Story := preload("res://scripts/story.gd")
const Caught := preload("res://scripts/caught.gd")
const Settings := preload("res://scripts/settings.gd")
const Rhythm := preload("res://scripts/rhythm.gd")
const Pause := preload("res://scripts/pause.gd")

const GRAB_RANGE := 2.0

var house: House
var player: Player
var you: You            # your body: of it you have your hands
var scanner: Scanner
var npc: Npc            # the bad person
var people: Array[Npc] = []
var kids: Array[Npc] = []        # the other children at school (story/school.gd)
var me: Npc                      # you, when you are seen from outside (story/her_song.gd)
var prints := 0.0                # how long a footprint goes on glowing (s): on a hard floor, when it matters whose it is
var live: LiveLayer
var sound_sight: SoundSight
var law: Happen          # everything that happens is heard, seen and overheard through this
var taste: Taste         # what is in your mouth
var warmth: Warmth       # and what is on your skin
var feast: Feast         # the best thing you ever ate
var world_env: WorldEnvironment
var env_sighted: Environment
var env_blind: Environment
var hint: Label
var mode_label: Label
var sighted := false
var held: StaticBody3D = null   # what you have in your hand, or are just taking

## What to play: "story", or "level1" (free hunt: just you, him and the keys). Set by the menu.
static var level := "story"
static var chapter := 0          # the story's chapter to start from (also where you go when caught)
static var again := false        # you were caught here: this time without the chapter's opening
static var had_shoes := false    # ...and your shoes
static var had_keys := false     # ...and you already had his keys
const SAVE := "user://story_3.cfg"
static var testing := false    # a test run (menu.gd): it leaves the mouse and the player's saved chapter alone
var story: Story = null
var weather: Weather
static var coin := false         # he gave you a coin (story/hearth.gd): it can be thrown
var fire: Fire                   # the hearth in the living room
var song: Song                   # their mother's record: music, and its colours
var mother: Npc                  # nobody: what her voice makes out of colour (story/records.gd)
var cinema: Cinema
var voice: Voice
var keys: StaticBody3D
var stalker: Stalker = null      # the bad person's mind (Level 1)
var front_door: StaticBody3D     # the way out: locked until you bring the key
var fear: Fear                   # breathing, heartbeat, how afraid you are
var _vignette: ShaderMaterial
var _ending := ""                # "caught" or "escaped": the level is over
var _end_t := 0.0
var _fade: ColorRect
var _stalker_test := false

var _autotest := ""
var _watcher: Node = null        # (tests: watch_motion.gd)
var timing: Node = null          # (tests: watch_speed.gd; no pictures meanwhile)
var fool: Node = null            # (tests: fool.gd, a test player who plays badly)
var _t := 0.0


func _ready() -> void:
	_build_world()
	_build_ui()
	create_tween().tween_method(func(_k): _last.call_deferred(), 0.0, 1.0, 1.0e7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			_autotest = a.substr("--autotest=".length())
		if a.begins_with("--model="):
			_autotest = a.substr("--model=".length())
			AUTOTEST_STEPS = _model_steps()
		if a == "--perf":
			# scans only, no screenshots: watch the fps lines
			_autotest = "."
			AUTOTEST_STEPS = [[1.0, "scan"], [3.0, "scan"], [5.0, "scan"], [7.0, "quit"]]
		if a.begins_with("--features="):
			_autotest = a.substr("--features=".length())
			AUTOTEST_STEPS = _feature_steps()
		if a.begins_with("--hands="):
			_autotest = a.substr("--hands=".length())
			AUTOTEST_STEPS = _hand_steps()
		if a.begins_with("--stalker="):
			_autotest = a.substr("--stalker=".length())
			AUTOTEST_STEPS = _stalker_steps()
			_stalker_test = true
		if a == "--catch": # with --stalker=<folder>: stand still after a click and get caught
			AUTOTEST_STEPS = [[0.4, "nav_up"], [0.5, "place", Vector3(7.0, 0.05, 0.0), Vector3(12.0, 0.05, 0.0)], [1.1, "lure"],
				[10.0, "report"], [18.0, "report"], [21.0, "report"], [21.05, "shot", "s03_fear_a"], [22.5, "report"], [22.55, "shot", "s03_fear_b"], [45.0, "quit"]]
		if a == "--patrol": # with --stalker=<folder>: nobody makes a sound; where does his round take him?
			AUTOTEST_STEPS = []
			for k in 13:
				AUTOTEST_STEPS.append([1.0 + k * 9.0, "report"])
			AUTOTEST_STEPS.append([112.0, "quit"])
		if a == "--hide": # with --stalker=<folder>: a closet, under a bed, then he hears you in there
			AUTOTEST_STEPS = [[0.5, "place", Vector3(3.45, 0.05, -1.5), Vector3(3.45, 0.05, -2.65)], [0.7, "e"], [1.5, "shot", "h01_closet"],
				[1.6, "click"], [2.2, "shot", "h02_closet_click"], [2.3, "report"], [2.4, "e"],
				[3.2, "place", Vector3(8.8, 0.05, 2.7), Vector3(8.8, 0.05, 4.0)], [3.25, "pitch", -35.0], [3.4, "e"], [4.2, "shot", "h03_under_bed"],
				[4.3, "click"], [4.9, "shot", "h04_under_bed_click"], [5.0, "report"], [5.1, "lure"], [15.0, "report"], [25.0, "report"], [60.0, "quit"]]
		if a.begins_with("--tour="):
			_autotest = a.substr("--tour=".length())
			AUTOTEST_STEPS = _tour_steps()
		if a.begins_with("--story="): # the story plays itself (add --chapter=N, --speed=N)
			_story_shots = a.substr("--story=".length())
		if a.begins_with("--chapter="):
			chapter = int(a.substr("--chapter=".length()))
		if a.begins_with("--speed="):
			Engine.time_scale = float(a.substr("--speed=".length()))
			Engine.physics_ticks_per_second = int(60 * maxf(Engine.time_scale, 1.0)) # (what falls, falls as it does at one)
			Engine.max_physics_steps_per_frame = 8 * ceili(Engine.time_scale)
		if (a.begins_with("--motion=") or a.begins_with("--poses=") or a == "--law") and _watcher == null:
			_watcher = preload("res://scripts/watch_motion.gd").new()
			_watcher.main = self
			add_child(_watcher)
		if a == "--law": # says so when somebody or something is suddenly somewhere else, or shows itself
			_watcher.law = true
		if a.begins_with("--motion=") or a.begins_with("--poses="): # write down how everybody moves, or stands
			_watcher.set("out" if a.begins_with("--motion=") else "poses", FileAccess.open(a.get_slice("=", 1), FileAccess.WRITE))
		if a.begins_with("--film="):
			_watcher.film = a.trim_prefix("--film=")
		if a.begins_with("--pierce="): # what passes through what
			var pierce := preload("res://scripts/pierce.gd").new()
			pierce.main = self
			pierce.file = a.trim_prefix("--pierce=")
			add_child(pierce)
		if a.begins_with("--times="): # how long a picture takes
			var speed := preload("res://scripts/watch_speed.gd").new()
			timing = speed
			speed.main = self
			speed.seconds = float(a.trim_prefix("--times="))
			add_child(speed)
		if a.begins_with("--ab="):
			timing.other = a.trim_prefix("--ab=")
		if a.begins_with("--at="):
			timing.only = a.trim_prefix("--at=").split(",")
		if a.begins_with("--fool="): # a test player who plays badly
			fool = preload("res://scripts/fool.gd").new()
			fool.main = self
			fool.begin(int(a.trim_prefix("--fool=")))
			add_child(fool)
		if a == "--through": # arms go through things, as they did (to compare)
			Clear.on = false
		if a == "--again": # as if he had caught you in this chapter before
			again = true
		if a == "--pause":
			_test_pause()
		if a == "--caught":
			get_tree().create_timer(3.0).timeout.connect(_caught)
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioServer.set_bus_volume_db(0, 0.0)
	_setup_goal()
	# The bad person hunts by ear (not in the look-and-feel test runs; the story wakes him when it is time).
	if npc and (_autotest == "" or _stalker_test):
		stalker = Stalker.new()
		stalker.npc = npc
		stalker.player = player
		stalker.house = house
		stalker.patrol = BAD_ROUND
		stalker.first_wait = BAD_FIRST_WAIT
		add_child(stalker)
		stalker.bake()
		stalker.caught.connect(_caught)
		if level == "story":
			stalker.enabled = false
	var gap := house.find_child("GateStop", true, false) as StaticBody3D
	if gap: # (after the walking mesh: the road is the last night's only, story/rain.gd)
		gap.collision_layer = 0b100
	fear = Fear.new()
	fear.npc = npc if (_autotest == "" or _stalker_test) else null
	fear.player = player
	fear.house = house
	fear.stalker = stalker
	add_child(fear)
	if level == "story":
		_start_story()


## Last of all in a frame, when everything is where it will be drawn, and your eyes too (a tween may be
## turning them, and tweens come after everything else): your hands and what is in them, what smells,
## and what you feel.
func _last() -> void:
	var delta := get_process_delta_time()
	you.goes_along(delta)
	sound_sight.keep_together(delta)
	live.queue_redraw()


# --- The story ----------------------------------------------------------------
var _story_shots := ""

func _start_story() -> void:
	voice = Voice.new()
	voice.cinema = cinema
	add_child(voice)
	story = Story.new()
	story.main = self
	story.cinema = cinema
	story.voice = voice
	story.father = npc
	story.danny = people[1]
	story.ruth = people[2]
	story.bot = _story_shots != ""
	story.only = "--only" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			story.from = a.trim_prefix("--from=")
	story.shots = _story_shots
	for who in [["father", npc], ["danny", people[1]], ["ruth", people[2]]]:
		var mouth := _speaker(5.0, 3.0)
		voice.add_mouth(who[0], mouth)
		sound_sight.add_voice(who[1], mouth)
	story.hum = _speaker(-3.0, 3.2)
	story.hum.stream = Weather._loop("res://audio/hum_loop.wav")
	sound_sight.add_voice(npc, story.hum, 3.4, 0.12) # (you hum with your mouth shut)
	story.breath = _speaker(Story.BREATH_DB, 0.9)
	sound_sight.add_voice(npc, story.breath, 1.0, 0.32)
	var chew := _speaker(-10.0, 1.0) # he eats with his mouth open
	chew.stream = Weather._loop("res://audio/chew_loop.wav")
	sound_sight.add_voice(npc, chew, 0.9, 0.42)
	npc.life.chew = chew
	people[1].life.wrung.connect(func(): weather.squeeze(story._drip_danny))
	# what drips: Danny's soaked clothes, your coat on the rack, the frame of the front door
	story._drip_danny = weather.add_drip(people[1], Vector3.ZERO, [], 0.45, 0.02)
	weather.add_drip(house.find_child("Coat", true, false), Vector3(0, -0.36, 0), [house.find_child("Coat", true, false)], 1.1, 0.12)
	weather.add_drip(house, Vector3(-2.62, 2.05, 2.93), [], 0.7, 0.03, 3.0)
	add_child(story)
	stalker.heard.connect(story.he_heard)
	stalker.gave_up.connect(story.he_gave_up)
	stalker.stands.connect(story.at_his_place)
	story.begin(chapter)


func _speaker(db: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.volume_db = db
	p.unit_size = unit
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	p.max_distance = 18.0
	add_child(p)
	return p


## Chapter `c` has begun: being caught, or Continue in the menu, starts from here.
func checkpoint(c: int) -> void:
	if c != chapter: # you got further
		again = false
		had_keys = false
		had_shoes = false
	chapter = c
	if _story_shots == "":
		var f := ConfigFile.new()
		f.set_value("story", "chapter", c)
		f.set_value("story", "coin", coin)
		f.save(SAVE)


## Puts you somewhere, looking at `at`. `held_still`: you can look and listen, not walk.
func place_player(pos: Vector3, at: Vector3, held_still := false, eyes := Player.EYE_HEIGHT) -> void:
	force_out_of_hiding()
	if _rise:
		_rise.kill() # (you may still be getting up from the last place)
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.look_at(Vector3(at.x, pos.y, at.z), Vector3.UP)
	player.camera.rotation.x = 0.0
	player.seated = held_still
	player.eye_height = eyes
	you.stops()
	player.straighten()
	you.settle()


func release_player() -> void:
	player.seated = false
	player.frozen = false
	_rise = create_tween()
	_rise.tween_property(player, "eye_height", Player.EYE_HEIGHT, 0.8)


func force_out_of_hiding() -> void:
	if _hide == null:
		return
	if _hide.get_meta("hide", "") == "closet":
		_hide.get_parent().look_out(false)
		scanner.leave_out([] as Array[RID])
	_hide = null
	_hide_busy = false
	player.hidden = false
	player.collision_mask = 0b101
	_hide_mask.set_shader_parameter("amount", 0.0)
	stalker.player_hidden = false
	stalker.knows_hide = false


func hold_nothing() -> void:
	if held:
		var thing := held
		held = null
		you.stops()
		you.let_go(thing)
		thing.global_position = Vector3(0, -30, 0)


# --- The goal: the key and the front door -----------------------------------

## Places the key could have been left (each is checked: it must rest on something).
const KEY_SPOTS := [Vector3(6.9, 0.8, -0.42), Vector3(8.7, 0.76, -3.0), Vector3(4.75, 0.9, -2.0),
	Vector3(12.1, 0.865, -4.05), Vector3(12.3, 0.77, 1.4), Vector3(16.85, 0.95, -2.0)]

func _setup_goal() -> void:
	keys = house.find_child("Keys", true, false)
	if keys == null:
		return
	keys.set_meta("key", true)
	var space := get_world_3d().direct_space_state
	var spots: Array[Vector3] = []
	for s in KEY_SPOTS:
		var q := PhysicsRayQueryParameters3D.create(s + Vector3(0, 0.12, 0), s - Vector3(0, 0.12, 0), 1)
		q.exclude = [keys.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and not (hit.collider as Node).is_in_group("grabbable"):
			spots.append(hit.position)
	if _autotest != "":
		print("key spots that hold a key: %d of %d" % [spots.size(), KEY_SPOTS.size()])
	elif level != "story" and not spots.is_empty(): # (tests: it stays on the hallway table; the story puts it where it wants)
		keys.global_position = spots.pick_random() + Vector3(0, 0.005, 0)


## E on the front door: with the key in your hand you are out; without it, it rattles (loudly).
func _try_exit() -> void:
	if not await you.handle(front_door):
		return
	live.touch(front_door, 1.2)
	if held and held.has_meta("key"):
		if story:
			story.event("exit")
		else:
			_escape()
		return
	law.happen("door_locked", front_door.global_position, {"parts": [front_door], "noise": 9.0})
	_say("Locked.", 2.5)


# --- Hiding ------------------------------------------------------------------
# E on a wardrobe gets you inside it, E on a bed gets you under it; E again and you are
# out, where you were. Hidden, you can look (through the crack) and click, not move.

var _hide: Node3D = null          # the wardrobe or bed frame you are hiding in / under
var _hide_back := Vector3.ZERO    # where you stood before
var _hide_mask: ShaderMaterial
var _hide_busy := false
var _rise: Tween            # getting up (release_player)

## Wardrobes and bed frames become hiding places (and show in detail in an echo).
func _setup_hiding() -> void:
	var frames: Array[Node3D] = []
	for n in house.find_children("*", "StaticBody3D", true, false):
		var nm := String(n.name)
		if nm.contains("Wardrobe") and not n.has_meta("leaf"):
			n.set_meta("hide", "closet")
			n.add_to_group("interactive")
		elif nm.begins_with("BedFrame"):
			n.set_meta("hide", "bed")
			n.add_to_group("interactive")
			frames.append(n)
	# pointing at the mattress, the duvet or a pillow means the bed
	for n in house.find_children("*", "StaticBody3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("Mattress") or nm.begins_with("Duvet") or nm.begins_with("Pillow") or nm.begins_with("Headboard"):
			for f in frames:
				if f.global_position.distance_to((n as Node3D).global_position) < 1.6:
					n.set_meta("hide_ref", f)


func _enter_hide(spot: Node3D) -> void:
	if _hide_busy or _ending != "":
		return
	var bed: bool = spot.get_meta("hide") == "bed"
	_hide = spot
	you.stops()
	_hide_busy = true
	_hide_back = player.global_position
	scanner.start_fade()
	player.hidden = true
	player.collision_mask = 0
	var c := spot.global_position
	var to := Vector3(c.x, c.y - float(spot.get_meta("hide_down", 0.35 if bed else 1.0)) + 0.02, c.z)
	var out := _hide_back - to
	_turns_to(Vector2(atan2(-out.x, -out.z), 0.0), 0.55) # face the way you came: the way out
	_hide_mask.set_shader_parameter("mode", 1 if bed else 0)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	player.steps_to(to, 0.5, true)
	tw.tween_property(player, "eye_height", 0.17 if bed else Player.EYE_HEIGHT, 0.5)
	tw.tween_method(func(v: float): _hide_mask.set_shader_parameter("amount", v), 0.0, 1.0, 0.5)
	tw.chain().tween_callback(func(): _hide_busy = false)
	_hide_sound(bed)
	if not bed:
		_wardrobe(spot, true)
	if stalker:
		stalker.player_hidden = true
	_noise(c, 2.0 if bed else 4.0) # if he hears you get in, hiding will not save you
	_say("E     GET OUT", 2.5)
	_tell("hide")
	if _autotest != "":
		print("hidden in ", spot.name)


## Your head, and you with it, turn there (yaw, pitch). What your mouse does meanwhile comes on top.
func _turns_to(to: Vector2, seconds: float) -> void:
	var by := Vector2(angle_difference(player.rotation.y, to.x), to.y - player.camera.rotation.x)
	var done := [0.0]
	var cut: int = player.cuts
	create_tween().tween_method(func(k: float):
		var now := Rhythm.head_turn(k, by.x * float(Settings.now.shake))
		if player.cuts == cut:
			player.rotation.y += by.x * (now - done[0])
			player.camera.rotation.x = clampf(player.camera.rotation.x + by.y * (now - done[0]), deg_to_rad(-85), deg_to_rad(85))
		done[0] = now, 0.0, 1.0, seconds)


func _leave_hide() -> void:
	if _hide_busy or _ending != "" or (story and not story.may_leave_hide):
		return
	var bed: bool = _hide.get_meta("hide") == "bed"
	_hide_busy = true
	_hide_sound(bed)
	if not bed:
		_wardrobe(_hide, false)
	_noise(_hide.global_position, 2.0 if bed else 4.0)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	player.steps_to(_hide_back, 0.5, true)
	tw.tween_property(player, "eye_height", Player.EYE_HEIGHT, 0.5)
	tw.tween_method(func(v: float): _hide_mask.set_shader_parameter("amount", v), 1.0, 0.0, 0.5)
	tw.chain().tween_callback(func():
		_hide = null
		_hide_busy = false
		player.hidden = false
		player.collision_mask = 0b101
		if stalker:
			stalker.player_hidden = false
			stalker.knows_hide = false)


## You get in, or out: its two leaves open, and shut behind you. From inside you look out between the slats.
func _wardrobe(spot: Node3D, get_in: bool) -> void:
	var w := spot.get_parent()
	w.swing(true, 0.3)
	await get_tree().create_timer(0.5, false).timeout
	w.swing(false, 0.4)
	if get_in and _hide != spot: # (fetched out of it already)
		return
	w.look_out(get_in)
	scanner.leave_out(w.rids() if get_in else ([] as Array[RID]))


func _hide_sound(bed: bool) -> void:
	if bed: # cloth, and a knee on the floor
		law.happen("cloth", player.global_position, {"db": 1.0})
		law.happen("bump", player.global_position, {"db": -5.0})
	else:
		law.happen("wardrobe", _hide.global_position, {"parts": [_hide]})


## A sound you made, for the bad person's ears: `radius` = how far it carries in open air.
func _noise(pos: Vector3, radius: float) -> void:
	radius *= 1.0 - 0.85 * smoothstep(0.12, 0.4, weather.rolling) # nobody hears you through thunder
	if story:
		story.noise(pos, radius)
	if stalker and stalker.hear(pos, radius) and _hide:
		stalker.knows_hide = true # it came from your hiding place


func _say(text: String, seconds := 3.0) -> void:
	cinema.prompt(text)
	get_tree().create_timer(seconds, false).timeout.connect(func():
		if cinema._prompt_text == text:
			cinema.prompt(""))
	if _autotest != "":
		print("say: ", text)


## He has you (caught.gd). Then black, and his breath, and the chapter begins again, without
## its opening: you know why you are here.
func _caught() -> void:
	if _ending != "":
		return
	_ending = "caught"
	player.frozen = true
	if stalker:
		stalker.enabled = false
	print("caught at t=%.1f" % _t)
	if story:
		voice.over = true
		voice.quiet()
		cinema.hush_subtitle()
		story.hum.stop()
		story.breath.stop()
		story._fight.stop()
	cinema.prompt("")
	if story and _hide:
		voice.over = false
		await story.found_you()
		voice.over = true
	force_out_of_hiding()
	_catch = Caught.new()
	_catch.main = self
	add_child(_catch)
	await _catch.run()
	_catch = null
	await get_tree().create_timer(1.1, false).timeout
	var ears := AudioStreamPlayer.new()
	add_child(ears)
	ears.stream = load("res://audio/breath_2.wav") # once, in the black
	ears.volume_db = -13.0
	ears.play()
	await get_tree().create_timer(2.6, false).timeout
	again = true
	if shot_folder() != "":
		get_tree().quit()
	else:
		get_tree().reload_current_scene()


## Where test pictures go ("" when someone is playing).
func shot_folder() -> String:
	return _story_shots if _story_shots != "" else _autotest


func _escape() -> void:
	if _ending != "":
		return
	_ending = "escaped"
	player.frozen = true
	if stalker:
		stalker.enabled = false
	_on_door(front_door, true)
	if _autotest != "":
		print("escaped")


## Out of the door (free hunt): black, then the menu.
func _update_ending(delta: float) -> void:
	_end_t += delta
	if _ending == "caught":
		return # _caught runs it
	var black_from := 0.4
	var k := clampf((_end_t - black_from) / 0.5, 0.0, 1.0)
	_fade.color.a = k
	AudioServer.set_bus_volume_db(0, lerpf(0.0, -60.0, k))
	if _end_t > black_from + 0.6 and _end_t - delta <= black_from + 0.6:
		cinema.card("", "You are out.", 1.0, 30)
	if _end_t > black_from + 3.0:
		AudioServer.set_bus_volume_db(0, 0.0)
		if _autotest != "":
			get_tree().quit()
		else:
			get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _build_world() -> void:
	# Sighted: real lighting. Blind: pure black, only echo dots and sound blobs, with a soft glow.
	world_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.025, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.78)
	e.ambient_light_energy = 0.7
	env_sighted = e
	env_blind = Environment.new()
	env_blind.background_mode = Environment.BG_COLOR
	env_blind.background_color = Color.BLACK
	env_blind.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env_blind.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env_blind.glow_enabled = true
	env_blind.glow_intensity = 0.5
	env_blind.glow_bloom = 0.05
	world_env.environment = env_blind
	add_child(world_env)
	Settings.env = env_blind
	env_blind.tonemap_exposure = Settings.now.bright

	# The sighted view is a debug view only: one flat light, no shadows, no lamps.
	var sun := DirectionalLight3D.new()
	sun.name = "DebugSun"
	sun.shadow_enabled = false
	sun.light_energy = 0.8
	sun.rotation_degrees = Vector3(-62, 35, 0)
	add_child(sun)

	house = House.new()
	house.name = "House"
	add_child(house)
	front_door = house.find_child("FrontDoor", true, false)
	front_door.add_to_group("interactive") # shows in detail in an echo, and as an outline under your hand
	front_door.set_meta("exit", true)
	_setup_hiding()
	if level == "story":
		_lay_the_table()

	player = Player.new()
	player.name = "Player"
	player.position = Vector3(-3.0, 0.05, -2.3)
	player.add_to_group("bodies") # (nobody walks through you)
	add_child(player)
	Clear.never = [player.get_rid()]
	player.look_at(Vector3(4.0, 0.05, 0.6), Vector3.UP)

	law = Happen.new()
	law.name = "Law"
	law.his_ears = _noise
	law.stuff_of = stuff_of
	add_child(law)
	_build_people()
	if level == "story":
		_seat_everyone()
	you = You.new()
	you.name = "You"
	you.main = self
	you.pl = player
	you.setup({"who": "you", "look": "mara", "step_scale": 0.0})
	add_child(you)

	sound_sight = SoundSight.new()
	sound_sight.name = "SoundSight"
	add_child(sound_sight)
	sound_sight.listener = player.camera
	sound_sight.listener_body = player
	sound_sight.house = house
	law.sound_sight = sound_sight
	taste = Taste.new()
	add_child(taste)
	taste.setup(self)
	warmth = Warmth.new()
	add_child(warmth)
	warmth.setup(self)
	feast = Feast.new()
	add_child(feast)
	feast.setup(self)

	_build_audio()
	sound_sight.add_stench(npc)


# --- People -----------------------------------------------------------------
# Same body script, different people: you tell them apart by build and by their steps.

## Real play (and the --stalker tests): Level 1 is simple. Only the bad person is in the
## house, and he starts far from you: upstairs, at the far end of the corridor. You hear him
## above you first. His round brings him down the stairs, through the back of the house to
## the kitchen and the hallway, and up again; he never comes into the living room (where
## you start, by the front door) unless he hears something.
const BAD_START := Vector3(5.5, House.FLOOR2, 0.0)
const BAD_ROUND := [
	[Vector3(16.4, House.FLOOR2, 0.2), 3.0],   # the landing, top of the stairs
	[Vector3(15.5, 0.0, 3.6), 4.0],            # the foot of the stairs
	[Vector3(11.0, 0.0, -1.0), 7.0],           # the kitchen
	[Vector3(7.0, 0.0, 0.0), 6.0],             # the hallway, outside the bedroom
	[Vector3(15.5, 0.0, 3.6), 1.0],            # back to the stairs
	[Vector3(5.5, House.FLOOR2, 0.0), 12.0],   # upstairs, the far end of the corridor
]
const BAD_FIRST_WAIT := 18.0

func _solo() -> bool:
	if level == "story":
		return true
	for a in OS.get_cmdline_user_args():
		for t in ["--autotest=", "--model=", "--features=", "--tour=", "--hands=", "--perf"]:
			if a.begins_with(t):
				return false
	return true


## Four places laid for supper (you smell what is on them).
const GLASS_SIZE := 1.3
const WHISKY := Color(1.0, 0.68, 0.16)

func _lay_the_table() -> void:
	for p in [["FatherPlate", 1.05, -1.72], ["RuthPlate", 1.95, -1.72], ["YourPlate", 1.05, -1.08], ["DannyPlate", 1.95, -1.08]]:
		house._dinner(Vector3(p[1], 0.783, p[2]))
		var plates := house.find_children("DinnerPlate*", "StaticBody3D", true, false)
		plates[-1].name = p[0]
		# and something to drink, on their left
		var left := -1.0 if p[2] > -1.4 else 1.0
		var at := Vector3(p[1] + 0.21 * left, 0.782, p[2] + 0.09 * left)
		if p[0] == "FatherPlate": # what he drinks smells
			house.food(House.Props.drinking_glass(house, "FatherGlass", at, GLASS_SIZE), WHISKY)
		else:
			House.Props.mug(house, String(p[0]).replace("Plate", "Mug"), at, Color(0.8, 0.78, 0.7))
	House.Props.fork(house, "YourFork", Vector3(0, -30, 0)) # (the others have theirs: alive.gd)
	House.Props.cake(house, Vector3(0, -30, 0))


## Everyone knows their place at the table (alive.gd: what they do there).
func _seat_everyone() -> void:
	npc.life.seat(house.find_child("FatherPlate", true, false), house.find_child("FatherGlass", true, false))
	people[1].life.seat(house.find_child("DannyPlate", true, false), house.find_child("DannyMug", true, false))
	people[2].life.seat(house.find_child("RuthPlate", true, false), house.find_child("RuthMug", true, false))


## Who he is: a huge man gone to seed (models/father.body). The belly, the beard, the leg, the smell.
const FATHER := {"who": "father", "look": "father", "peg_leg": true, "limp": 0.27, "step_interval": 0.74,
	"stoop": 0.3, "foot_sound": "step_bad"}

func _build_people() -> void:
	if level == "story":
		var f := FATHER.duplicate()
		f["waypoints"] = []
		npc = _person("BadPerson", f)
		_person("Danny", {"who": "friend", "look": "danny", "speed": 1.2, "step_interval": 0.4,
			"foot_sound": "step_wet", "step_color": Color(0.3, 0.6, 1.0), "waypoints": []})
		_person("Ruth", {"who": "sister", "look": "ruth", "speed": 1.15, "step_interval": 0.5,
			"step_color": Color(1.0, 0.84, 0.35), "waypoints": []})
		for k in [["danny", 0.94], ["ruth", 0.84], ["danny", 1.07], ["ruth", 0.76], ["danny", 0.87]]: # whoever else goes to school
			var kid := _person("Kid%d" % kids.size(), {"who": "kid", "look": k[0], "speed": 1.2, "step_interval": 0.4,
				"foot_sound": "step_own", "foot_db": 14.0, "step_color": Color(1.0, 1.0, 1.0), "waypoints": []})
			kid.scale = Vector3.ONE * float(k[1])
			kids.append(kid)
		me = _person("Me", {"who": "kid", "look": "mara", "speed": 1.2, "step_interval": 0.4, "foot_sound": "step_own", "waypoints": []})
		return
	if _solo():
		var solo := FATHER.duplicate()
		solo.merge({"position": BAD_START, "waypoints": []})
		npc = _person("BadPerson", solo)
		return
	var walker := FATHER.duplicate()
	walker["waypoints"] = [Vector3(12.6, 0, -1.2), Vector3(10.8, 0, -0.1), Vector3(7.0, 0, 0.1),
		Vector3(4.6, 0, 0.0), Vector3(2.8, 0, 0.8), Vector3(0.6, 0, 0.3)]
	npc = _person("BadPerson", walker)
	# Ruth upstairs: slow, soft steps. (Test runs only: everyone at once.)
	_person("Ruth", {
		"who": "sister", "look": "ruth", "speed": 0.85, "step_interval": 0.68,
		"foot_db": 8.0, "pause_at_ends": 5.0, "step_color": Color(0.6, 0.78, 1.0),
		"waypoints": [Vector3(5.0, House.FLOOR2, 0.05), Vector3(9.0, House.FLOOR2, -0.05),
			Vector3(14.6, House.FLOOR2, 0.0), Vector3(16.6, House.FLOOR2, 0.2)]})
	# Danny: thin and quick. Light green steps. Comes down the stairs, through the back hall
	# and kitchen to the living room, and back up.
	_person("Danny", {
		"who": "friend", "look": "danny", "speed": 1.35, "step_interval": 0.45,
		"foot_sound": "step_wet", "step_color": Color(0.55, 1.0, 0.55), "pause_at_ends": 3.0,
		"waypoints": [Vector3(16.7, House.FLOOR2, 0.3), Vector3(16.7, House.FLOOR2, 0.75),
			Vector3(16.7, 0.0, 4.4), Vector3(16.3, 0.0, 4.75), Vector3(14.6, 0.0, 3.8),
			Vector3(12.0, 0.0, 3.8), Vector3(10.8, 0.0, 3.3), Vector3(10.8, 0.0, 2.2),
			Vector3(10.6, 0.0, 0.0), Vector3(7.0, 0.0, -0.1), Vector3(4.6, 0.0, -0.2),
			Vector3(2.5, 0.0, -0.4)]})


func _person(node_name: String, cfg: Dictionary) -> Npc:
	var p := Npc.new()
	p.name = node_name
	var wp: Array[Vector3] = []
	wp.assign(cfg["waypoints"])
	cfg["waypoints"] = wp
	p.setup(cfg)
	p.add_to_group("bodies")
	p.add_to_group("people") # the scanner freezes them at the click and outlines them
	p.meets.connect(_gives_way.bind(false))
	p.bumped.connect(_on_bump_somebody.bind(p))
	if testing:
		p.blocked.connect(func(by: String, there: bool): print("BLOCKED %s by %s at %s, %s (%d after %s)" % [p.name, by, p.global_position.snappedf(0.01), "near enough" if there else "goes through it", chapter, story.last_shot if story else ""]))
	add_child(p)
	people.append(p)
	var life := Alive.new()
	life.p = p
	life.law = law
	add_child(life)
	p.life = life
	return p


## Your own footstep: heard, and seen as a faint ripple at your feet (running: louder, wider).
func _on_own_step(pos: Vector3, running: bool, soft := false) -> void:
	if pos.z > 3.2 and house.room_at(pos + Vector3(0, 0.5, 0)) in ["outside", "pavement", "street"]: # the wet path
		law.happen("step_out", pos, {"db": -2.0 if running else (-13.0 if soft else -7.0)})
		live.add_ripple(pos, false, Color.WHITE, 0.3 if soft else 0.6)
		return
	noise_was = "YOU RUNNING" if running else "YOUR STEPS"
	law.happen("step_own", pos, {"db": 10.0 if running else (-7.0 if soft else 0.0), "noise": 9.0 if running else (1.2 if soft else 2.5)})
	live.add_ripple(pos, false, Color.WHITE, 1.0 if running else (0.4 if soft else 0.75))
	if running and randf() < 0.25:
		law.happen("creak", pos, {"db": -4.0})
	scanner.add_touch(pos, 0.75 if running else 0.6, 1.3) # you feel the floor where you step


## You walked into something that is not fixed to the floor.
func _on_pushed(into: Node3D, at: Vector3, way: Vector3, fast: float) -> void:
	if into.is_in_group("chairs"):
		_gives_way(into, at, way, fast * 0.62, true)
	elif at.y - player.global_position.y < 0.35:
		_gives_way(into, at, way, fast * 1.2, true)


## You, somebody else or a door meets something loose. A chair gives way, unless somebody sits on it; what
## lies on the floor gets a kick.
func _gives_way(what: Node3D, at: Vector3, way: Vector3, fast: float, yours: bool) -> void:
	if what.is_in_group("chairs"):
		if not people.any(func(p): return p.act == "sit" and p.visible and p.global_position.distance_to(what.global_position) < 0.4):
			law.shove(what, at, way, fast, yours)
	elif not law.loose.has(what) and not what.has_meta("holder"):
		law.let_go(what, way * fast + Vector3(0, 0.18 * fast, 0), stuff_of(what), yours)


## You have thrown something at somebody. He does not have to look for where it came from.
func _on_hit_somebody(_thing: Node3D, figure: Node3D, at: Vector3, hard: float, came_from: Vector3) -> void:
	if hard < 1.0 or came_from == Vector3.INF:
		return
	if figure == npc.figure:
		noise_was = "WHAT YOU THREW AT HIM"
		_noise(came_from, 40.0)
	else:
		law.happen("gasp", at, {"db": 2.0})


## You walked into something: you feel it (the patch you hit shows; a thing you can use shows whole).
func _on_bump(pos: Vector3, into: Node) -> void:
	scanner.add_touch(pos, 0.85, 1.8)
	if into and into.is_in_group("interactive"):
		live.touch(into, 1.0)
	law.happen("bump", pos, {"parts": [into] if into and into.is_in_group("interactive") else [], "noise": 3.0})


## You walked into somebody: cloth on cloth, and both of you give a little (npc.gd::pushed).
func _on_bump_somebody(at: Vector3, hard: float, _who: Node3D) -> void:
	law.happen("cloth", at, {"db": 3.0 + 2.0 * minf(hard, 2.0), "noise": 1.5})
	player.head.jolt(clampf(hard * 0.22, 0.12, 0.45))


## The reaching hand: within arm's reach of a wall or furniture (where you face), your hand
## is on it and the patch under it shows. Things you can use show whole, as an outline.
const REACH := 0.75

func _update_reach(delta: float) -> void:
	if _hide or not player.led.is_empty() or player.frozen: # your hands are still
		you.leans_on(null)
		_touch = move_toward(_touch, 0.0, delta * 2.5)
		scanner.set_touch(_touch_pos, _touch)
		return
	var cam := player.camera
	var from := cam.global_position
	var ahead := -cam.global_basis.z
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead * REACH, 1, [player.get_rid()])
	var hit := space.intersect_ray(q)
	var on := false
	you.room = from.distance_to(hit.position) if not hit.is_empty() else 1.0
	if not hit.is_empty():
		var body := hit.collider as Node
		if body and body.is_in_group("interactive"):
			live.touch(body, 0.25)
		# your hand is a little lower than your eyes, and at its own side
		var side := 0.1 if you.free_hand() else -0.1
		q.from = from + you.global_basis * Vector3(side, -0.12, 0.0)
		q.to = q.from + (ahead + Vector3(0, -0.1, 0)).normalized() * REACH
		hit = space.intersect_ray(q)
		if not hit.is_empty() and not (hit.collider as Node).is_in_group("grabbable") and not player.seated \
				and not you.busy and (hit.normal.y < 0.6 or hit.position.y > player.global_position.y + 0.4): # (not the floor)
			you.leans_on(hit.position, hit.normal)
			on = not you._on.is_empty()
			_touch_pos = hit.position
	if not on:
		you.leans_on(null)
	_touch = move_toward(_touch, 1.0 if on else 0.0, delta * (4.0 if on else 2.5))
	scanner.set_touch(_touch_pos, _touch)


## A footstep: heard (quieter and duller from a sealed room), felt as a floor ripple, and
## the leg that made it shows for a moment as a blurry shape in the person's colour.
func _on_step(pos: Vector3, right: bool, who: Npc) -> void:
	var peg := right and who.peg_leg
	var tint := who.step_tint(right)
	var seen := law.happen(who.peg_sound if peg else who.foot_sound, pos + Vector3(0, 0.03, 0), {"floor": true, "tint": tint,
		"ring": "hard" if peg else "soft", "db": (who.peg_db if peg else who.foot_db) + linear_to_db(who.step_scale * who.soft)})
	who.figure.flash_leg(right, seen, tint)
	if peg and who.drags: # (he did not lift it, this time)
		law.happen("step_drag", pos + Vector3(0, 0.03, 0), {"floor": true, "tint": tint, "db": 2.0 + linear_to_db(who.step_scale * who.soft)})
	for n: Node3D in get_tree().get_nodes_in_group("grabbable"): # (what lies there gets a kick)
		if n.is_visible_in_tree() and absf(n.global_position.y - pos.y) < 0.1 and Vector2(n.global_position.x - pos.x, n.global_position.z - pos.z).length() < 0.14:
			_gives_way(n, pos, -who.global_basis.z.normalized(), 1.3 * who.speed * who.pace, false)
	if prints > 0.0:
		live.add_print(pos, who.global_rotation.y, tint, prints, right)
	var occ := sound_sight.step_occlusion(pos)
	if who == npc:
		if randf() < 0.14: # a board that has had enough of him
			law.happen("creak", pos, {"floor": true, "db": -1.0})
		# his weight comes through the floor: the dots jump with each of his steps, more the closer he is
		var near := clampf(1.0 - pos.distance_to(player.global_position) / 8.0, 0.0, 1.0)
		_shock = maxf(_shock, near * maxf(occ, 0.35) * (1.0 if right else 0.75))


## Two people fight on the floor: a fist or a heel hits it.
func _on_struck(pos: Vector3, fist: bool, who: Npc) -> void:
	law.happen("slam" if fist else "bump", pos + Vector3(0, 0.03, 0), {"floor": true, "tint": who.step_color,
		"ring": "hard" if fist else "soft", "db": -7.0 if fist else 3.0})
	if fist:
		_shock = maxf(_shock, 0.8 * clampf(1.0 - pos.distance_to(player.global_position) / 7.0, 0.0, 1.0))


# --- Sound ----------------------------------------------------------------
# Everything that makes a sound is positional, so it helps orientation. Rooms sealed off
# by closed doors let almost nothing through (sound_sight.gd handles that every frame).

var click_player: AudioStreamPlayer
var _shock := 0.0               # the jolt of the bad person's last step (0..1), dies away quickly
var _shock_was := 0.0
var _touch := 0.0               # how firmly the reaching hand is on a surface (0..1)
var _touch_pos := Vector3.ZERO
var tv_player: AudioStreamPlayer3D

func _build_audio() -> void:
	player.stepped.connect(_on_own_step)
	player.bumped.connect(_on_bump)
	player.pushed.connect(_on_pushed)
	law.hit_somebody.connect(_on_hit_somebody)
	law.startled.connect(func(at: Vector3, how: float): player.head.starts(player.global_basis.inverse() * (at - player.camera.global_position), how))

	click_player = AudioStreamPlayer.new()
	click_player.stream = load("res://audio/tongue_click.wav")
	click_player.volume_db = -3.0
	add_child(click_player)

	# Each source has its own loudness (dB) and carry (unit size). The TV is by far the
	# loudest thing in the house, the washer next, the clock barely a whisper.
	tv_player = _ambient("res://audio/tv_ad.wav", House.TV_POS, -2.0 if level != "story" else -13.0, 3.5, false)
	tv_player.finished.connect(func(): get_tree().create_timer(randf_range(2.5, 6.0), false).timeout.connect(_tv_replay))
	var fridge := _ambient("res://audio/fridge_loop.wav", House.FRIDGE_POS, -16.0, 1.2, true)
	var clock := _ambient("res://audio/clock_loop.wav", House.CLOCK_POS, -20.0, 1.0, true)
	var fan := _ambient("res://audio/fan_loop.wav", House.FAN_POS, -14.0, 1.5, true)
	var drip := _ambient("res://audio/drip_loop.wav", House.DRIP_POS, -11.0, 1.0, true)
	var washer := _ambient("res://audio/washer_loop.wav", House.WASHER_POS, -7.0, 2.5, true)
	# The rooms further off have one each as well, much softer. (Yours upstairs and Ruth's are the silent ones.)
	var freezer := _ambient("res://audio/fridge_loop.wav", House.Upstairs.FREEZER, -15.0, 1.2, true)
	freezer.pitch_scale = 0.72
	var computer := _ambient("res://audio/fan_loop.wav", Vector3(7.85, 0.95, -3.3), -22.0, 1.0, true)
	computer.pitch_scale = 1.45
	var shower := _ambient("res://audio/drip_loop.wav", Vector3(9.8, House.FLOOR2 + 0.1, -4.2), -15.0, 1.0, true)
	shower.pitch_scale = 0.78
	var tall_clock := _ambient("res://audio/clock_loop.wav", House.Dining.CLOCK, -15.0, 1.2, true)
	tall_clock.pitch_scale = 0.62
	var fountain := _ambient("res://audio/drip_loop.wav", House.School.FOUNTAIN + Vector3(0, 0.5, 0), -14.0, 1.0, true)
	fountain.pitch_scale = 1.2
	sound_sight.add_source(_parts(["FountainBasin", "FountainTap"]), fountain, 1.0)
	sound_sight.add_source(_parts(["TallClock"]), tall_clock, 1.0)
	sound_sight.add_source(_parts(["Freezer"]), freezer, 1.0)
	sound_sight.add_source(_parts(["ComputerCase"]), computer, 1.0)
	sound_sight.add_source(_parts(["ShowerTray"]), shower, 1.0)
	_electric = [fridge, fan, washer, freezer, computer]
	house.door_toggled.connect(_on_door)
	house.doors.shut.connect(_on_door_shut)
	house.doors.meets.connect(_gives_way)
	house.doors.you = player

	# Everything you hear, you also see (faintly): the parts that make each sound.
	sound_sight.add_source(_parts(["TV", "TVScreen"]), tv_player, 1.0)
	sound_sight.add_source(_parts(["Fridge"]), fridge, 1.0)
	sound_sight.add_source(_parts(["WallClock"]), clock, 1.0)
	sound_sight.add_source(_parts(["FanHead", "FanPole"]), fan, 1.0)
	sound_sight.add_source(_parts(["BathTap", "BathSpout", "BathTapPipe"]), drip, 1.0)
	sound_sight.add_source(_parts(["Washer", "WasherDoor"]), washer, 1.0)
	song = Song.new()
	add_child(song)
	song.setup()
	for p in people + [you]:
		song.paints(p.figure._mat.live)
	if level == "story":
		mother = Npc.new()
		mother.setup({"who": "mother", "look": "mother", "step_scale": 0.0})
		add_child(mother)
		mother.figure.remove_from_group("figures")
		mother.life = Alive.new()
		mother.life.p = mother
		mother.life.law = law
		mother.life.hold = true # (she does what a scene asks of her, and nothing else)
		add_child(mother.life)
		for way in mother.figure._inst:
			mother.figure._inst[way].visible = way == "live"
		for b in mother.find_children("*", "CollisionObject3D", true, false):
			b.collision_layer = 0
		song.paints(mother.figure._mat.live)
		mother.position = Vector3(0, -40, 0)
		mother.visible = false
	weather = Weather.new()
	weather.house = house
	weather.sound_sight = sound_sight
	weather.player = player
	weather.law = law
	add_child(weather)
	weather.setup()
	for p in people:
		p.stepped.connect(_on_step.bind(p))
		p.struck.connect(_on_struck.bind(p))

	# The alarm clock: E winds it, it ticks for a few seconds, then rings very loudly.
	alarm_body = house.find_child("AlarmClock", true, false)
	alarm_tick = _ambient("res://audio/alarm_tick.wav", alarm_body.global_position, -14.0, 1.2, true)
	alarm_tick.autoplay = false
	alarm_tick.stop()
	alarm_ring = _ambient("res://audio/alarm_ring.wav", alarm_body.global_position, 6.0, 6.0, false)
	alarm_ring.autoplay = false
	alarm_ring.stop()
	sound_sight.add_source([alarm_body], alarm_tick, 1.0)
	sound_sight.add_source([alarm_body], alarm_ring, 1.0)

	# Smell: food shows in its own colour, up close.
	for n in get_tree().get_nodes_in_group("smell"):
		sound_sight.add_smell([n], n.get_meta("smell_color"))


var tv_on := true


## E on the TV (or its stand): turn it off, or on again. Off, it makes no sound, so it
## also stops being seen as a sound.
func _toggle_tv() -> void:
	set_tv(not tv_on)


func set_tv(on: bool) -> void:
	tv_on = on
	if tv_on:
		tv_player.play()
	else:
		tv_player.stop()
	house.tv_screen_mat.emission_enabled = tv_on
	house.tv_screen_mat.albedo_color = Color(0.05, 0.08, 0.12) if tv_on else Color(0.02, 0.02, 0.025)


## The electricity. Off, everything that ran on it stops, and so does everything it let you see.
var _electric: Array[AudioStreamPlayer3D] = []

func power(on: bool) -> void:
	for p in _electric:
		if on != p.playing:
			p.playing = on
	if not on and tv_on:
		set_tv(false)


func _tv_replay() -> void:
	if tv_on:
		tv_player.play()


var alarm_body: Node3D
var alarm_tick: AudioStreamPlayer3D
var alarm_ring: AudioStreamPlayer3D
var _alarm_left := -1.0
const ALARM_DELAY := 6.0


func _arm_alarm() -> void:
	if _alarm_left > 0.0 or alarm_ring.playing:
		return
	_alarm_left = ALARM_DELAY
	alarm_tick.play()


func _update_alarm(delta: float) -> void:
	if _alarm_left <= 0.0:
		return
	_alarm_left -= delta
	if _alarm_left <= 0.0:
		alarm_tick.stop()
		alarm_ring.play()
		_noise(alarm_body.global_position, 16.0) # a lure: he comes to see what is ringing


## A door: the latch and the hinges when it opens, the thud when it is shut.
func _on_door(panel: StaticBody3D, open: bool) -> void:
	scanner.forget(panel) # it is not where the echo found it any more
	if open:
		law.happen("door_open", panel.global_position, {"parts": [panel]})


func _on_door_shut(panel: Node3D) -> void:
	law.happen("door_close", panel.global_position, {"parts": [panel]})


func _parts(names: Array) -> Array:
	var out := []
	for n in names:
		var node := house.find_child(n, true, false)
		if node:
			out.append(node)
		else:
			push_warning("sound source part not found: " + n)
	return out


func _ambient(path: String, pos: Vector3, vol_db: float, unit: float, loop: bool) -> AudioStreamPlayer3D:
	var stream: AudioStreamWAV = load(path)
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.position = pos
	p.volume_db = vol_db
	p.unit_size = unit
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE
	p.max_distance = 14.0 # noisy things are only heard when you are close
	p.autoplay = true
	add_child(p)
	return p


## Your click is yours, at every moment: while they talk, while you are led by the hand, on the
## floor of that room, and with him right beside you. What it brings about is another matter.
## (Once, a song takes it: story/her_song.gd.)
func _do_scan() -> void:
	if _catch:
		_play_click()
		_catch.click()
		return
	if _ending != "":
		return
	_tell("tongue") # (every try of it, too soon or not: a signal is made of them, story/rain.gd)
	var yours: Vector2 = story.your_click() if story else Vector2(1.0, 0.0)
	if yours.x < 0.03:
		_tell("no_click")
		return
	scanner.brief = story.echo_stays() if story else 0.0
	scanner.loud = yours.x
	if scanner.scan():
		_tell("scan")
		noise_was = "YOUR CLICK"
		_noise(player.global_position, 5.0 if _hide else 8.0) # muffled from inside a hiding place
		_play_click(yours)


var _catch: Node = null          # he has you (caught.gd)
var noise_was := "YOU"           # the last noise of your own, for the line at the top (story/night.gd)

func _play_click(yours := Vector2(1.0, 0.0)) -> void:
	click_player.bus = &"Smear" if yours.y > 0.0 else &"World"
	click_player.volume_db = -3.0 + linear_to_db(clampf(yours.x, 0.05, 1.0))
	click_player.pitch_scale = randf_range(0.92, 1.08) * lerpf(0.62, 1.0, yours.x) # (what you lose of it, it loses in height)
	click_player.play()


# --- UI -------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	live = LiveLayer.new()
	law.live = live
	weather.live = live
	live.set_anchors_preset(Control.PRESET_FULL_RECT)
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live.camera = player.camera
	layer.add_child(live)

	# Controls: on screen only in the free hunt (the story says what you need when you need it)
	hint = Label.new()
	hint.text = "SPACE / CLICK  echo     WASD  walk     SHIFT  run     MOUSE  look around     E  door / grab / use     TAB  blind / sighted     ESC  pause"
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.42))
	hint.add_theme_font_size_override("font_size", 14)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.offset_top = -34
	hint.offset_bottom = -12
	hint.visible = level != "story"
	layer.add_child(hint)
	cinema = Cinema.new()
	add_child(cinema)

	var hm := ColorRect.new()
	hm.set_anchors_preset(Control.PRESET_FULL_RECT)
	hm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_mask = ShaderMaterial.new()
	_hide_mask.shader = preload("res://shaders/hide_mask.gdshader")
	hm.material = _hide_mask
	layer.add_child(hm)

	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette = ShaderMaterial.new()
	_vignette.shader = preload("res://shaders/vignette.gdshader")
	vig.material = _vignette
	layer.add_child(vig)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

	mode_label = Label.new()
	mode_label.add_theme_font_size_override("font_size", 14)
	mode_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	mode_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mode_label.position = Vector2(-190, 16)
	mode_label.visible = level != "story"
	layer.add_child(mode_label)
	_set_sighted(false)

	scanner = Scanner.new()
	scanner.name = "Scanner"
	add_child(scanner)
	var excl: Array[RID] = [player.get_rid()]
	scanner.setup(player.camera, excl, house)
	sound_sight.scanner = scanner
	weather.scanner = scanner
	song.paints(scanner._fixed_mat.far)
	song.paints(scanner._fixed_mat.near)
	song.play_in("ruths")
	fire = Fire.new()
	fire.name = "Fire"
	add_child(fire)
	fire.setup(self, house.HEARTH, Vector3(0, 0, 1))
	Scanner.build_occluders(house)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				_do_scan()
			KEY_W, KEY_A, KEY_S, KEY_D:
				scanner.start_fade() # the moment you move, the echo starts to fade
				_tell("move")
			KEY_E:
				_toggle_grab()
			KEY_TAB, KEY_F1:
				_set_sighted(not sighted)
			KEY_ESCAPE:
				_pause()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_throw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_do_scan()


## Esc, or you left the window: everything stops (pause.gd).
func _pause() -> void:
	if get_tree().paused:
		return
	get_viewport().set_input_as_handled()
	var p := Pause.new()
	p.main = self
	add_child(p)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not testing and fear and is_inside_tree():
		_pause()


## Test (--pause): Esc, the settings, some changes with the keys, and back. Nothing may have moved.
func _test_pause() -> void:
	var wait := func(s: float): await get_tree().create_timer(s, true, false, true).timeout
	var press := func(k: Key):
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = k
			e.physical_keycode = k
			e.pressed = down
			Input.parse_input_event(e)
		await wait.call(0.15)
	await get_tree().create_timer(9.0, false).timeout
	await press.call(KEY_ESCAPE)
	var t := _t
	await wait.call(0.6)
	_pause_shot("p01_pause")
	await press.call(KEY_DOWN)
	await press.call(KEY_ENTER)
	await wait.call(0.3)
	for k in [KEY_LEFT, KEY_LEFT, KEY_LEFT, KEY_LEFT, KEY_DOWN, KEY_LEFT, KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_ENTER, KEY_DOWN, KEY_RIGHT]:
		await press.call(k)
	_pause_shot("p02_settings")
	print("pause: settings now ", Settings.now)
	print("pause: world bus %.1f dB, exposure %.2f, held still: %s" % [AudioServer.get_bus_volume_db(AudioServer.get_bus_index("World")), env_blind.tonemap_exposure, _t == t])
	await press.call(KEY_ESCAPE)
	await press.call(KEY_ESCAPE)
	await wait.call(0.5)
	print("pause: going on: ", not get_tree().paused and _t > t)


func _pause_shot(name: String) -> void:
	if DisplayServer.get_name() != "headless" and shot_folder() != "":
		get_viewport().get_texture().get_image().save_png(shot_folder().path_join(name + ".png"))


## Tells the story what you just did.
func _tell(what: String) -> void:
	if story:
		story.event(what)


func _moving_key_held() -> bool:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(k):
			return true
	return false


## Blind: black screen, echo dots, faint sound shapes, felt vibrations.
## Sighted: the house as a seeing person sees it.
const BLIND_LAYERS := (1 << (Scanner.DOT_LAYER - 1)) | (1 << (SoundSight.LAYER - 1)) | (1 << (Scanner.OCCLUDER_LAYER - 1))

func _set_sighted(on: bool) -> void:
	sighted = on
	live.visible = not on
	player.camera.cull_mask = (0xFFFFF & ~BLIND_LAYERS) if on else BLIND_LAYERS
	world_env.environment = env_sighted if on else env_blind
	mode_label.text = ("◉  SIGHTED" if on else "◌  BLIND") + "      [TAB]"


# --- Interaction ------------------------------------------------------------

## E: open/close a door you're facing, otherwise drop what you hold or pick something up.
func _toggle_grab() -> void:
	if _hide:
		_leave_hide()
		return
	if you.busy: # (one thing after the other)
		return
	if story:
		if not story.may_use:
			return
		_tell("use")
		if not player.seated and _touch_the_story():
			return
		if held and held.name == "Knife" and npc.act in ["fight", "pin"] and player.global_position.distance_to(npc.global_position) < 2.0:
			_tell("stab")
			return
		if player.seated or (held and held.has_meta("full")):
			return
	var cam := player.camera
	var from := cam.global_position
	var to := from + -cam.global_transform.basis.z * GRAB_RANGE
	var q := PhysicsRayQueryParameters3D.create(from, to, 1) # world only, not the presence
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var body: Object = null
	if not hit.is_empty():
		body = hit.collider
	if body is Node and body.has_meta("exit"):
		_try_exit()
		return
	if body is Node and body.has_meta("hide_ref"):
		body = body.get_meta("hide_ref")
	if body is Node and body.has_meta("hide"):
		_enter_hide(body)
		return
	if house.is_door(body):
		_use_door(body)
		return
	if body is Node and body.has_meta("phone"):
		live.touch(house.find_child("HallPhone", true, false), 2.0)
		_tell("phone")
		if not story:
			you.touches(hit.position)
		return
	if body is Node and body.has_meta("alarm"):
		if await you.touches(hit.position):
			_arm_alarm()
			live.touch(body, 1.6)
		return
	if body is Node and body.has_meta("tv_switch"):
		if await you.touches(hit.position):
			_toggle_tv()
			for n in ["TV", "TVScreen", "TVStand"]:
				live.touch(house.find_child(n, true, false), 1.4)
		return
	if held:
		if not held.has_meta("kept"): # (his axe: you do not let go of it)
			_drop()
		return
	if body == null or not (body is Node and body.is_in_group("grabbable")):
		# Nothing in front: feel around a bit (closest grabbable within reach of the view ray)
		body = _nearest_grabbable_along(from, -cam.global_transform.basis.z)
	if body:
		take(body)


## Your hand is on the handle, and only then does it move.
func _use_door(panel: Node3D) -> void:
	if panel.get_meta("locked", "") == "knock": # (somebody is on the other side of it)
		var out := signf(panel.to_local(player.global_position).z)
		var there := panel.to_global(Vector3(-0.08, 0.1, 0.025 * out))
		you.knocks(there, panel.global_basis.z * out, func():
			live.touch(panel, 1.2)
			law.happen("knock", there, {"parts": [panel], "noise": 7.0})
			_tell("locked"))
		return
	if not await you.handle(panel):
		return
	if panel.has_meta("locked"): # (meta: what you hear when you try it)
		live.touch(panel, 1.2)
		var at := panel.to_global(Vector3(0, 0, 0.07 * signf(panel.to_local(player.global_position).z)))
		law.happen(panel.get_meta("locked"), at, {"parts": [panel], "noise": 7.0})
		_tell("locked")
		return
	noise_was = "THE DOOR"
	_noise(panel.global_position, 7.0)
	house.toggle_door(panel, true)
	live.touch(panel, House.DOOR_TIME + 0.5) # you touch it: you see it swing, then it is gone
	_tell("door")


## Something the story put there (meta `tell`), near where you reach: all it does is go on with it.
func _touch_the_story() -> bool:
	var cam := player.camera
	var from := cam.global_position
	var best: Node3D = null
	var miss := 0.34
	for n in get_tree().get_nodes_in_group("interactive"):
		if not n.has_meta("tell") or (n as Node3D).global_position.y < -10.0:
			continue
		var to: Vector3 = n.global_position - from
		var along := to.dot(-cam.global_basis.z)
		if along > 0.1 and along < GRAB_RANGE and (to + cam.global_basis.z * along).length() < miss:
			miss = (to + cam.global_basis.z * along).length()
			best = n
	if best == null:
		return false
	live.touch(best, 1.2, best.get_meta("touch_tint", Color.WHITE))
	_tell(best.get_meta("tell"))
	return true


## You take it: your hand goes there, and the rest of you with it (you.gd). It is yours from now on, and it is
## in your hand when this is over (`how`: held.gd).
func take(body: Node3D, how := {}, right := true) -> void:
	held = body
	var got: bool = await you.takes(body, how, right and you.free_hand())
	if held != body:
		return
	if not got and not you.has_thing(body): # (a cut came between)
		you.hold(body, true, {"at_once": true})
	_tell("grab")
	if body.name == "Knife":
		_tell("knife")
	if body.has_meta("key"):
		_tell("keys")
		if not story:
			_say("The keys. Now the front door.", 3.5)


func _nearest_grabbable_along(from: Vector3, dir: Vector3) -> StaticBody3D:
	var best: StaticBody3D = null
	var best_d := 0.35 # max miss distance from the view ray
	for n in get_tree().get_nodes_in_group("grabbable"):
		if n == held:
			continue
		var p: Vector3 = n.global_position
		var along := (p - from).dot(dir)
		if along < 0.1 or along > GRAB_RANGE:
			continue
		var miss := (p - (from + dir * along)).length()
		if miss < best_d:
			best_d = miss
			best = n
	return best


## E with something in your hand: you let go of it, and it falls. (Over a table it lands on the table.)
func _drop() -> void:
	var thing := held
	if await you.drops(thing):
		_flies_off(thing, -player.camera.global_basis.z * 0.7 + _as_you_go())


## Right click: you throw it. Wherever it lands, that is where he goes to look.
func _throw() -> void:
	if coin and story and story.may_use and story._night != "" and (held == null or held.has_meta("key")):
		_throw_the_coin()
		return
	if held == null or held.has_meta("full") or held.has_meta("kept") or (story and not story.may_use):
		return
	if held.name == "Knife" or held.has_meta("key"):
		_say("Not this.", 1.5)
		return
	if you.busy:
		return
	var thing := held
	law.happen("cloth", player.camera.global_position, {"db": -4.0})
	if await you.throws(thing):
		_flies_off(thing, -player.camera.global_basis.z * 6.5 + Vector3(0, 1.6, 0) + _as_you_go())
		_tell("throw")


## The coin he gave you is in your pocket. It rings where it lands, and he goes to see.
func _throw_the_coin() -> void:
	if you.busy:
		return
	coin = false
	var thing: Node3D = house.find_child("Coin", true, false)
	you.hold(thing, you.free_hand(), {"at_once": true})
	law.happen("cloth", player.camera.global_position, {"db": -4.0})
	if not await you.throws(thing):
		you.let_go(thing)
	_flies_off(thing, -player.camera.global_basis.z * 7.5 + Vector3(0, 1.9, 0) + _as_you_go())
	story.event("coin")


func _as_you_go() -> Vector3: # (it was going along with you)
	return player.velocity * Vector3(1, 0, 1)


## It has left your hand, and goes where things go.
func _flies_off(thing: Node3D, v: Vector3) -> void:
	var from := player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, thing.global_position, 1) # (never through a wall)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if held == thing:
		held = null
	if not hit.is_empty() and hit.collider != thing:
		thing.global_position = from.lerp(hit.position, 0.6)
	law.let_go(thing, v, stuff_of(thing))


## What it is made of (loose.gd: how it lands).
static func stuff_of(thing: Node) -> String:
	var n := String(thing.name).rstrip("0123456789")
	if STUFF_OF.has(n):
		return STUFF_OF[n]
	for k: String in STUFF_OF:
		if n.ends_with(k):
			return STUFF_OF[k]
	return "plastic"


const STUFF_OF := {"Mug": "mug", "StudyMug": "mug", "FatherGlass": "glass", "DannyMug": "mug", "RuthMug": "mug", "YourMug": "mug",
	"Bottle": "glass", "WaterGlass": "glass", "JuiceGlass": "glass", "Hammer": "metal", "Iron": "metal", "Knife": "metal",
	"Keys": "keys", "Soap": "soft", "Ball": "ball", "Coin": "coin", "Axe": "metal", "WoodPiece": "wood"}


func _process(delta: float) -> void:
	_t += delta
	# Scans hold while you stand still; a movement key starts their fade (see _unhandled_input).
	# A scan made while a key is held shows once, then fades.
	if _moving_key_held() or player.autopilot != Vector3.ZERO:
		scanner.start_fade(true)
	_update_reach(delta)
	# fear shows: the dots shake and the edges of the view close in, pulsing with your heart
	if _shock > _shock_was: # (and it goes right through you)
		player.head.jolt(_shock)
	_shock = maxf(0.0, _shock - delta * 3.5)
	_shock_was = _shock
	var afraid := maxf(smoothstep(0.35, 1.0, fear.level), _shock * 0.9)
	scanner.set_tremble(afraid)
	RenderingServer.global_shader_parameter_set(&"mind_fear", afraid) # (every dot there is: mind.gdshaderinc)
	RenderingServer.global_shader_parameter_set(&"mind_drift", fear.drift)
	live.shaken(afraid)
	player.head.afraid = afraid
	_vignette.set_shader_parameter("fear", smoothstep(0.3, 1.0, fear.level))
	_vignette.set_shader_parameter("beat", fear.beat)
	if _ending != "":
		_update_ending(delta)
	_update_alarm(delta)
	if _autotest != "":
		if int(_t * 2.0) != int((_t - delta) * 2.0):
			print("t=%.1f fps=%d sighted=%s" % [_t, Engine.get_frames_per_second(), sighted])
		_run_autotest()


# --- Automated screenshot run (used for development) ---------------------
# godot --path . -- --autotest=<folder>
# Each step: [time, action, args...]. "goto" takes a position and a point to look at.
var AUTOTEST_STEPS := [
	[0.6, "scan"], [0.8, "shot", "01a_wave_0.2s"], [1.0, "shot", "01_wave_0.4s"], [1.25, "shot", "01b_wave_0.65s"], [1.6, "shot", "01c_wave_1.0s"], [1.6, "pitch", -35.0], [1.7, "scan"], [1.85, "shot", "01d_rings_floor_0.15s"], [1.95, "shot", "01e_rings_floor_0.25s"], [2.05, "shot", "01f_rings_floor_0.35s"], [2.2, "shot", "01g_rings_floor_0.5s"], [2.35, "pitch", 0.0], [2.4, "shot", "02_scan"],
	[2.5, "turn", 70.0], [2.6, "shot", "03_look_left"], [2.7, "turn", 110.0], [2.8, "shot", "03b_look_behind"], [2.9, "turn", 180.0],
	[6.0, "shot", "04_still_held_after_4s"], [6.05, "moved"],
	[7.0, "shot", "05_fading_after_walking"], [9.0, "shot", "06_faded"],
	# The presence walking toward you
	[9.1, "npc_close"], [9.3, "scan"], [10.3, "shot", "07_presence"],
	[10.35, "sighted", true], [10.4, "shot", "07s_presence_sighted"], [10.45, "sighted", false],
	# Bathroom
	[10.5, "goto", Vector3(5.45, 0.05, -0.05), Vector3(5.45, 0.05, -1.0)], [10.6, "e"],
	[11.6, "goto", Vector3(5.75, 0.05, -1.25), Vector3(5.1, 0.05, -3.1)], [11.7, "scan"],
	[12.7, "shot", "08_bathroom"], [12.75, "sighted", true], [12.8, "shot", "08s_bathroom"], [12.85, "sighted", false],
	# Study
	[12.9, "goto", Vector3(8.65, 0.05, -0.05), Vector3(8.65, 0.05, -1.0)], [13.0, "e"],
	[14.0, "goto", Vector3(8.95, 0.05, -1.15), Vector3(7.8, 0.05, -3.2)], [14.1, "scan"],
	[15.1, "shot", "09_study"], [15.15, "sighted", true], [15.2, "shot", "09s_study"], [15.25, "sighted", false],
	# Laundry
	[15.3, "goto", Vector3(12.05, 0.05, -1.7), Vector3(12.05, 0.05, -3.0)], [15.4, "e"],
	[16.4, "goto", Vector3(12.5, 0.05, -2.95), Vector3(13.5, 0.05, -4.4)], [16.5, "scan"],
	[17.5, "shot", "10_laundry"], [17.55, "sighted", true], [17.6, "shot", "10s_laundry"],
	# Sighted tour
	[17.65, "goto", Vector3(10.6, 0.05, -1.2), Vector3(13.5, 0.05, 1.2)], [17.75, "shot", "11s_kitchen"],
	[17.8, "goto", Vector3(-3.0, 0.05, -2.3), Vector3(4.0, 0.05, 0.6)], [17.9, "shot", "12s_living"],
	[17.95, "goto", Vector3(7.6, 0.05, -0.1), Vector3(7.05, 0.05, 0.7)], [18.0, "e"],
	[19.0, "goto", Vector3(7.0, 0.05, 1.3), Vector3(8.5, 0.05, 4.5)], [19.3, "shot", "13s_bedroom"],
	[19.4, "goto", Vector3(-3.0, 0.05, -2.3), Vector3(4.0, 0.05, 0.6)], [22.5, "shot", "14s_living_after_3s"],
	# The bad person walking toward you, seen with eyes, then caught by an echo
	[22.6, "npc_close"], [22.65, "goto", Vector3(-0.9, 0.05, 0.6), Vector3(1.0, 0.05, 0.3)], [23.5, "shot", "15s_bad_person"],
	[23.55, "sighted", false], [23.6, "scan"], [24.6, "shot", "15_bad_person_scan"],
	# Scans add up: a second click from the same place keeps the first (no reset, no flash)
	[24.7, "goto", Vector3(-3.0, 0.05, -2.3), Vector3(4.0, 0.05, 0.6)], [24.8, "scan"], [25.6, "scan"], [25.7, "shot", "16_second_scan_0.1s"],
	# Walk out (without fading) into the hall: the scanned living room is behind the wall now
	[26.6, "place", Vector3(7.1, 0.05, 1.2), Vector3(7.1, 0.05, -3.0)], [26.8, "shot", "17_hall_old_scan_hidden"],
	# The reaching hand: no echo, a wall at arm's length shows as a patch under your hand
	[26.9, "goto", Vector3(16.7, 2.75, 0.2), Vector3(18.0, 2.75, 0.2)], [27.7, "shot", "18_hand_on_wall"],
	# Walking into a wall: you feel it where you hit it
	[27.72, "place", Vector3(16.7, 2.75, 0.2), Vector3(18.0, 2.75, 0.2)], [27.74, "walk", Vector3(0, 0, -1)], [28.3, "shot", "18b_bumped_wall"], [28.32, "walk", Vector3.ZERO],
	# Walking: head bob, your own steps as ripples
	[28.4, "goto", Vector3(-3.0, 0.05, -2.3), Vector3(4.0, 0.05, 0.6)], [28.45, "pitch", -62.0], [28.5, "walk", Vector3(0, 0, -1)], [29.6, "shot", "19_walking_own_steps"], [29.65, "walk", Vector3.ZERO],
	[29.8, "quit"],
]
var _step := 0


## What your own hands do: from a table, from the floor, down again, away, a door, a wall; as you see
## it, and as anybody would (o...).   godot --path . -- --hands=<folder>
func _hand_steps() -> Array:
	var bench := Vector3(16.3, 0.05, -2.5)
	var out := [[0.5, "place", bench, Vector3(17.0, 0.05, -2.5)], [0.52, "pitch", -38.0]]
	var t := 1.0
	var film := func(name: String, from: float, n: int, every: float) -> void:
		for i in n:
			out.append([from + i * every, "shot", "%s_%d" % [name, i]])
	out.append([t, "e"])
	film.call("a_takes", t + 0.12, 6, 0.13)
	out.append_array([[t + 1.6, "pitch", 0.0], [t + 2.0, "shot", "b_has_it"], [t + 2.05, "report_held"], [t + 2.1, "sighted", true], [t + 2.15, "shot", "b_has_it_o"], [t + 2.2, "sighted", false]])
	t += 2.4 # back a step, let it fall, and get it again
	out.append_array([[t, "place", Vector3(15.6, 0.05, -2.2), Vector3(17.0, 0.05, -2.2)], [t + 0.3, "e"]])
	film.call("c_drops", t + 0.36, 4, 0.12)
	out.append_array([[t + 2.0, "look_at", "Hammer"], [t + 2.2, "e"]])
	film.call("d_from_the_floor", t + 2.32, 8, 0.14)
	out.append_array([[t + 4.4, "pitch", 0.0], [t + 4.6, "report_held"], [t + 4.7, "shot", "d_up_again"], [t + 4.8, "throw"]])
	film.call("e_throws", t + 4.86, 5, 0.07)
	t += 6.4
	out.append_array([[t, "place", Vector3(8.65, 0.05, -0.05), Vector3(8.65, 0.05, -1.0)], [t + 0.02, "pitch", -14.0], [t + 0.4, "e"]])
	film.call("f_door", t + 0.5, 8, 0.13)
	t += 2.4
	out.append_array([[t, "place", Vector3(16.95, 2.75, 0.2), Vector3(18.0, 2.75, 0.2)], [t + 0.9, "shot", "g_wall"], [t + 0.95, "turn", 35.0], [t + 1.5, "shot", "g_wall_turned"],
		[t + 1.55, "sighted", true], [t + 1.7, "shot", "g_wall_o"], [t + 1.8, "sighted", false], [t + 1.9, "quit"]])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out


## Sighted photo tour: every room from its middle in 4 directions, all doors open.
## godot --path . -- --tour=<folder>   (half-size PNGs, for checking object placement)
const TOUR_SPOTS := {
	"dining": Vector3(-4.75, 0.05, 2.3),
	"living_w": Vector3(-1.8, 0.05, 0.0), "living_e": Vector3(1.8, 0.05, 0.0),
	"hall": Vector3(7.1, 0.05, 0.0), "bath": Vector3(5.7, 0.05, -1.6),
	"study": Vector3(8.4, 0.05, -1.5), "bed": Vector3(7.1, 0.05, 2.6),
	"kitchen": Vector3(12.0, 0.05, 0.0), "laundry": Vector3(12.6, 0.05, -3.6),
	"backhall": Vector3(12.2, 0.05, 3.9), "stairhall": Vector3(15.2, 0.05, 3.2),
	"workshop": Vector3(15.6, 0.05, -2.2),
	"up_corridor": Vector3(9.0, 2.75, 0.0), "up_landing": Vector3(16.0, 2.75, 0.2),
	"guest": Vector3(6.4, 2.75, -2.5), "bath2": Vector3(9.8, 2.75, -2.2),
	"kids": Vector3(13.3, 2.75, -2.6), "storage": Vector3(16.5, 2.75, -2.6),
	"master": Vector3(7.2, 2.75, 2.8), "ruths": Vector3(12.8, 2.75, 2.6),
}


## New-feature checks: stairs, upstairs, sealed rooms + the alarm, smell, the hammer,
## the three people's steps.  godot --path . -- --features=<folder>
func _feature_steps() -> Array:
	return [
		# Food on the kitchen table: smelled in colour
		[0.5, "goto", Vector3(11.2, 0.05, 1.9), Vector3(11.75, 0.8, 1.0)], [0.55, "pitch", -30.0],
		[1.5, "shot", "f01_food_smell"], [1.55, "sighted", true], [1.7, "shot", "f01s_food"], [1.75, "sighted", false],
		# The hammer in hand
		[1.8, "goto", Vector3(16.3, 0.05, -2.5), Vector3(16.85, 0.95, -2.5)], [1.85, "pitch", -40.0], [1.9, "e"],
		[2.0, "pitch", 0.0], [2.5, "shot", "f02_hammer_held"], [2.55, "sighted", true], [2.7, "shot", "f02s_hammer_held"], [2.75, "sighted", false], [2.8, "e"],
		# The stairs: walk up them for real (physics), then look around upstairs
		[3.0, "goto", Vector3(16.7, 0.1, 4.8), Vector3(16.7, 0.1, 0.0)], [3.1, "walk", Vector3(0, 0, -1)],
		[7.5, "walk", Vector3.ZERO], [7.6, "report_y"], [7.7, "scan"], [9.0, "shot", "f03_upstairs_scan"],
		[9.05, "sighted", true], [9.2, "shot", "f03s_upstairs"], [9.25, "sighted", false],
		# Alarm: wind it in the living room, go to the bedroom and shut the door
		[9.5, "goto", Vector3(-0.8, 0.05, 0.5), Vector3(-1.65, 0.05, 0.5)], [9.55, "pitch", -50.0], [9.6, "e"],
		[9.7, "shot", "f04a_alarm_wound"],
		[9.8, "goto", Vector3(7.05, 0.05, 3.2), Vector3(-1.65, 0.05, 0.5)], [9.85, "close_door", "BedroomDoor"],
		[11.0, "shot", "f04_sealed_ticking"], [16.5, "shot", "f05_sealed_alarm_ringing"],
		[16.55, "goto", Vector3(5.0, 0.05, 0.0), Vector3(-1.65, 0.05, 0.5)], [17.6, "shot", "f06_open_hall_alarm_ringing"],
		[17.7, "open_door", "BedroomDoor"],
		# The three people's steps
		[19.0, "npc_close"], [19.1, "goto", Vector3(-0.7, 0.05, 0.3), Vector3(1.9, 0.05, 0.25)], [20.6, "shot", "f07_bad_person_steps"],
		[20.7, "scan"], [22.0, "shot", "f08_bad_person_scan"],
		[22.1, "people_close"], [23.6, "shot", "f09_friend_stranger_steps"], [23.7, "scan"], [25.0, "shot", "f10_friend_stranger_scan"],
		[25.1, "goto", Vector3(5.2, 0.05, 0.0), Vector3(9.0, 0.05, 0.0)], [25.2, "pitch", 0.0], [25.3, "scan"], [26.7, "shot", "f11_doors_scan"],
		# touch is visual: a door you open is outlined while it swings, then it is gone
		[26.9, "clear_scan"], [27.0, "goto", Vector3(7.05, 0.05, -0.1), Vector3(7.05, 0.05, 1.0)], [27.05, "pitch", 0.0],
		[27.1, "close_door", "BedroomDoor"], [28.3, "e"], [28.7, "shot", "f12_door_touch_swinging"], [30.6, "shot", "f13_door_touch_gone"],
		# the TV: touched (outlined), switched off, silent
		[30.7, "goto", Vector3(2.4, 0.05, 1.8), Vector3(3.9, 0.05, 1.8)], [30.75, "pitch", -20.0], [30.8, "e"],
		[31.1, "shot", "f14_tv_touch"], [32.6, "shot", "f15_tv_off"],
		# interactive things in detail: the workshop bench, the kitchen counter
		[32.7, "goto", Vector3(15.9, 0.05, -2.3), Vector3(16.9, 0.05, -2.2)], [32.75, "pitch", -20.0], [32.8, "scan"], [34.2, "shot", "f16_workshop_scan"],
		[34.3, "goto", Vector3(12.4, 0.05, 0.5), Vector3(13.4, 0.05, 0.05)], [34.35, "pitch", -25.0], [34.4, "scan"], [35.8, "shot", "f17_kitchen_scan"],
		# shadows filled with dim, small dots: someone close in the hallway
		[35.9, "npc_close"], [36.0, "goto", Vector3(-0.7, 0.05, 0.3), Vector3(1.9, 0.05, 0.25)], [36.1, "scan"], [37.6, "shot", "f18_shadow_fill"],
		[37.7, "quit"],
	]

## The bad person standing still in the living room, front / side / back, sighted and scanned.
## godot --path . -- --model=<folder>
func _model_steps() -> Array:
	var steps := [[0.1, "npc_stand", Vector3(0.0, 0, 0.6)]]
	var t := 1.0
	for v in [["front", Vector3(0.0, 0.05, -2.6)], ["side", Vector3(3.0, 0.05, 0.6)], ["back", Vector3(0.0, 0.05, 2.9)]]:
		steps.append([t, "goto", v[1], Vector3(0.0, 0.05, 0.6)])
		steps.append([t + 0.05, "pitch", -4.0])
		steps.append([t + 0.1, "sighted", true])
		steps.append([t + 0.4, "shot", "npc_%s_sighted" % v[0]])
		steps.append([t + 0.45, "sighted", false])
		steps.append([t + 0.5, "scan"])
		steps.append([t + 1.6, "shot", "npc_%s_scan" % v[0]])
		t += 1.7
	for k in 3: # and each face up close: sighted, echo, touch, and only by their own voice
		steps.append([t, "portrait", k])
		steps.append([t + 0.05, "sighted", true])
		steps.append([t + 0.3, "shot", "face_%d_sighted" % k])
		steps.append([t + 0.35, "sighted", false])
		steps.append([t + 0.4, "scan"])
		steps.append([t + 1.2, "shot", "face_%d_scan" % k])
		steps.append([t + 1.25, "clear_scan"])
		steps.append([t + 1.4, "shot", "face_%d_heard" % k])
		steps.append([t + 1.45, "feel", k])
		steps.append([t + 1.95, "shot", "face_%d_touch" % k])
		steps.append([t + 3.2, "speak", k])
		steps.append([t + 4.0, "mouth", k, 0.55, "face_%d_speaks_open" % k])
		steps.append([t + 5.0, "mouth", k, -0.12, "face_%d_speaks_shut" % k])
		t += 7.0
	steps.append([t, "quit"])
	return steps


## The hunt, the key and the door: watch the printed lines.
## godot --path . -- --stalker=<folder>
func _stalker_steps() -> Array:
	return [
		# a loud noise in the hallway: he is upstairs, hears it and comes down
		[0.5, "place", Vector3(7.0, 0.05, 0.0), Vector3(12.0, 0.05, 0.0)], [1.0, "report"], [1.1, "lure"], [1.3, "report"],
		[1.4, "place", Vector3(-3.0, 0.05, -2.3), Vector3(4.0, 0.05, 0.6)], # slip away, silent
		[8.0, "report"], [16.0, "report"], [24.0, "report"], [30.0, "report"], [40.0, "report"],
		# the locked front door, then the key, then out
		[40.1, "place", Vector3(-2.0, 0.05, 2.3), Vector3(-2.0, 0.05, 3.1)], [40.3, "e"], [40.5, "report"],
		[40.6, "place", Vector3(6.9, 0.05, 0.25), Vector3(6.9, 0.05, -0.42)], [40.65, "pitch", -50.0], [40.8, "e"], [40.9, "report_held"],
		[41.0, "place", Vector3(-2.0, 0.05, 2.3), Vector3(-2.0, 0.05, 3.1)], [41.05, "pitch", 0.0], [41.25, "shot", "s01_front_door_hand"], [41.3, "e"],
		[50.0, "quit"],
	]


func _tour_steps() -> Array:
	var steps := [[0.2, "sighted", true], [0.3, "open_doors"]]
	var t := 1.5
	for spot in TOUR_SPOTS:
		for i in 4:
			var yaw := i * 90.0
			steps.append([t, "pose", TOUR_SPOTS[spot], yaw, -12.0])
			steps.append([t + 0.25, "halfshot", "%s_%d" % [spot, int(yaw)]])
			t += 0.35
	steps.append([t, "quit"])
	return steps


func _run_autotest() -> void:
	while _step < AUTOTEST_STEPS.size() and _t >= AUTOTEST_STEPS[_step][0]:
		_autotest_action(AUTOTEST_STEPS[_step])
		_step += 1


func _autotest_action(s: Array) -> void:
	if people.is_empty() and s[1] in ["npc_close", "people_close", "npc_stand"]:
		return
	match s[1]:
		"shot":
			get_viewport().get_texture().get_image().save_png(_autotest.path_join(s[2] + ".png"))
		"scan":
			scanner.scan()
		"click":
			_do_scan()
		"report":
			if stalker:
				print("t=%.1f stalker state=%d pace=%.2f at %s (%s), %.1f m from you" % [_t, stalker.state, npc.pace,
					npc.global_position.snapped(Vector3(0.1, 0.1, 0.1)), house.room_at(npc.global_position + Vector3(0, 0.3, 0)),
					npc.global_position.distance_to(player.global_position)])
				print("   fear %.2f" % fear.level)
		"nav_up": # can he find a way upstairs?
			if stalker and stalker._go_to(Vector3(9.0, House.FLOOR2, 0.0)):
				var top := 0.0
				for p in npc.nav_path:
					top = maxf(top, p.y)
				print("path upstairs: %d points, highest %.2f, ends %s" % [npc.nav_path.size(), top, npc.nav_path[npc.nav_path.size() - 1]])
				npc.nav_path = PackedVector3Array()
			else:
				print("path upstairs: none")
		"lure": # a noise he cannot miss, from where you are
			_noise(player.global_position, 100.0)
		"report_held":
			print("held: ", held.name if held else "nothing")
		"turn":
			player.rotate_y(deg_to_rad(s[2]))
		"throw":
			_throw()
		"look_at":
			var it: Vector3 = (house.find_child(s[2], true, false) as Node3D).global_position
			player.look_at(Vector3(it.x, player.global_position.y, it.z), Vector3.UP)
			var d := it - player.camera.global_position
			player.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		"moved":
			scanner.start_fade() # as if a movement key was pressed
		"npc_close":
			npc.position = Vector3(1.9, 0, 0.25)
			npc._i = 5
			npc._dir = 1
			npc._pause = 0.0
			npc.rotation.y = PI * 0.5
			player.global_position = Vector3(-0.7, 0.05, 0.3)
			player.look_at(Vector3(1.9, 0.05, 0.25), Vector3.UP)
		"people_close":
			# the friend and the stranger walking toward you in the hallway
			var fr: Npc = people[2]
			var st: Npc = people[1]
			fr.position = Vector3(8.5, 0, -0.25)
			fr._i = 9
			fr._dir = 1
			fr._pause = 0.0
			st.position = Vector3(9.4, 0, 0.3)
			var wp: Array[Vector3] = [Vector3(9.4, 0, 0.3), Vector3(5.5, 0, 0.3)]
			st.waypoints = wp
			st._i = 1
			st._dir = 1
			st._pause = 0.0
			player.global_position = Vector3(4.6, 0.05, 0.0)
			player.look_at(Vector3(9.0, 0.05, 0.0), Vector3.UP)
		"walk":
			player.autopilot = s[2]
		"report_y":
			print("player y after the stairs: %.2f (room %s)" % [player.global_position.y, house.room_at(player.global_position + Vector3(0, 0.3, 0))])
		"close_door":
			var d: Node = house._doors[s[2]]
			if d.get_meta("open"):
				house.toggle_door(d)
		"open_door":
			var d2: Node = house._doors[s[2]]
			if not d2.get_meta("open"):
				house.toggle_door(d2)
		"goto":
			player.global_position = s[2]
			var look_to: Vector3 = s[3]
			look_to.y = player.global_position.y # turn the body only; the camera does the pitch
			player.look_at(look_to, Vector3.UP)
			player.camera.rotation.x = 0.0
			scanner.clear() # teleporting: old scans are gone
		"halfshot":
			var img := get_viewport().get_texture().get_image()
			img.resize(img.get_width() / 2, img.get_height() / 2)
			img.save_png(_autotest.path_join(s[2] + ".png"))
		"place": # move without it counting as walking (scans do not fade)
			player.global_position = s[2]
			var to2: Vector3 = s[3]
			to2.y = player.global_position.y
			player.look_at(to2, Vector3.UP)
			player.camera.rotation.x = 0.0
		"pose":
			player.global_position = s[2]
			player.rotation_degrees.y = s[3]
			player.camera.rotation_degrees.x = s[4]
		"npc_stand":
			# bad person, stranger, friend in a row, all standing still, facing the player (-z... +z)
			for k in people.size():
				people[k].position = s[2] + Vector3((k - 1) * 0.9, 0, 0)
				people[k]._pause = 1.0e6
				people[k].rotation.y = 0.0
		"portrait": # an arm's length from someone's face
			var who: Npc = people[s[2]]
			player.global_position = who.global_position + who.global_transform.basis * Vector3(0.12, 0.05, -0.95)
			player.look_at(Vector3(who.global_position.x, player.global_position.y, who.global_position.z), Vector3.UP)
			var to3: Vector3 = who.head.global_position + Vector3(0, 0.02, 0) - player.camera.global_position
			player.camera.rotation.x = atan2(to3.y, Vector2(to3.x, to3.z).length())
			scanner.clear()
		"speak":
			var line: String = {"father": "f_leg", "ruth": "r_wake", "danny": "d_came"}[people[s[2]].look]
			var v := Voice.new()
			v.cinema = cinema
			add_child(v)
			var m := _speaker(5.0, 3.0)
			v.add_mouth(Voice.LINES[line][0], m)
			sound_sight.add_voice(people[s[2]], m)
			people[s[2]].watch = player.camera
			v.say(line)
		"mouth": # a picture when the mouth is at least this open (negative: at most)
			var o: float = s[3]
			var until := _t + 0.9
			while _t < until and ((people[s[2]].talking < o) if o > 0.0 else (people[s[2]].talking > -o)):
				await get_tree().process_frame
			print("%s: mouth %.2f open" % [people[s[2]].look, people[s[2]].talking])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_autotest.path_join(s[4] + ".png"))
		"feel":
			scanner.feel(people[s[2]], people[s[2]].hand_l.global_position, 1.6)
		"pitch":
			player.camera.rotation_degrees.x = s[2]
		"open_doors":
			for n in house.find_children("*", "StaticBody3D", true, false):
				if house.is_door(n) and not n.get_meta("open"):
					house.toggle_door(n)
		"e":
			_toggle_grab()
		"clear_scan":
			scanner.clear()
		"toggle_tv":
			_toggle_tv()
		"sighted":
			_set_sighted(s[2])
		"quit":
			get_tree().quit()
