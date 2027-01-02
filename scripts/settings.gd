extends RefCounted
## What the player has set for themselves, kept in user://settings.cfg. `setup` once, then
## `change` puts a new value to work at once. Whatever sounds goes through one of three buses:
## "Voices", "Music" (the dread under a scene), or "World": all the rest, unless it says so.

const FILE := "user://settings.cfg"
const START := {
	"volume": 1.0, "voices": 1.0, "world": 1.0, "music": 1.0,
	"mouse": 1.0, "invert": false,
	"bright": 1.0, "sharp": 1.0, "shake": 1.0, "full": false,
	"subtitles": true, "text": 1.0,
}
const BUSES := {"Voices": "voices", "World": "world", "Music": "music", "Close": "world", "Smear": "world"} # ("Close": what is in your own head, letters.gd; "Smear": what the song takes with it, trip.gd)

static var now := START.duplicate()
static var env: Environment = null       # the picture you see (main.gd): the brightness goes here
static var _tree: SceneTree = null
static var _keep := true                 # test runs always start from START, and save nothing


static func setup(tree: SceneTree, keep := true) -> void:
	if _tree:
		return
	_tree = tree
	_keep = keep
	for b in BUSES:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	tree.node_added.connect(_on_added)
	tree.root.close_requested.connect(leave)
	var f := ConfigFile.new()
	if keep and f.load(FILE) == OK:
		for k in START:
			var v = f.get_value("settings", k, START[k])
			if typeof(v) == typeof(START[k]):
				now[k] = v
	for k in START:
		_apply(k)


## Out of the game, at once. A scene that is cut off in the middle leaves its waiting functions behind, and
## the engine falls over them when it cleans up. Everything worth keeping is already written by then.
static func leave() -> void:
	OS.kill(OS.get_process_id())


static func change(key: String, to: Variant) -> void:
	now[key] = to
	_apply(key)
	if not _keep:
		return
	var f := ConfigFile.new()
	for k in now:
		f.set_value("settings", k, now[k])
	f.save(FILE)


static func _apply(key: String) -> void:
	match key:
		"volume", "voices", "world", "music":
			for b in BUSES:
				var v: float = float(now.volume) * float(now[BUSES[b]])
				var i := AudioServer.get_bus_index(b)
				AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.00001))) # (half way sounds half as loud)
				AudioServer.set_bus_mute(i, v < 0.01)
		"bright":
			if env:
				env.tonemap_exposure = now.bright
		"sharp":
			_tree.root.scaling_3d_scale = now.sharp
		"full":
			var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			if _keep and is_full != now.full:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if now.full else DisplayServer.WINDOW_MODE_WINDOWED)


static func _on_added(n: Node) -> void:
	if (n is AudioStreamPlayer or n is AudioStreamPlayer3D) and n.bus == &"Master":
		n.bus = &"World"
