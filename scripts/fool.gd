extends Node
## Somebody who plays badly (a test: `node tools/check.mjs --fool=1`, any number: another one does other
## things; in a single run --fool=1 with --story and --walk). Before every task he wanders off, shouts,
## gropes at whatever is there, throws what he has in his hand, and only then goes and does it; and all
## the time he hits keys without any reason. Where a chapter does not get to its end like that, or the
## test player says ERROR, a player can get stuck.

var main: Node3D
var _by := RandomNumberGenerator.new()
var _at_it := false
var _next := 3.0


func begin(number: int) -> void:
	_by.seed = number * 7919


## He can go where he likes: nobody holds him, and he is not hiding.
func _free() -> bool:
	return is_inside_tree() and not main.player.frozen and not main.player.seated and main._ending == "" and main._hide == null


## Something else first. `back`: then he stands where he stood, and looks where he looked.
func about(back: bool) -> void:
	if _at_it or not _free():
		return
	_at_it = true
	var pl: Node3D = main.player
	var here: Vector3 = pl.global_position
	var yaw: float = pl.rotation.y
	var pitch: float = pl.camera.rotation.x
	for i in _by.randi_range(1, 3):
		var n := _by.randf()
		if n < 0.55:
			await _wanders(_by.randf_range(0.5, 3.0), _by.randf() < 0.3)
		elif n < 0.7:
			main.story._press(KEY_SPACE)
		elif n < 0.88:
			main.story._press(KEY_E)
		else:
			_throws()
		await main.story._wait(_by.randf_range(0.15, 0.9))
		if not _free():
			break
	if back and _free():
		await main.story._bot_walks(here - Vector3(0, 0.05, 0))
		pl.rotation.y = yaw
		pl.camera.rotation.x = pitch
	_at_it = false


func _wanders(seconds: float, runs: bool) -> void:
	main.player.rotate_y(_by.randf_range(-PI, PI))
	if runs:
		main.story._key(KEY_SHIFT, true)
	main.story._key(KEY_W, true)
	await main.story._wait(seconds)
	main.story._key(KEY_W, false)
	if runs:
		main.story._key(KEY_SHIFT, false)


func _throws() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = down
		Input.parse_input_event(e)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or main.story == null:
		return
	_next = _by.randf_range(1.5, 8.0)
	var n := _by.randf()
	if n < 0.45:
		main.story._press(KEY_SPACE)
	elif n < 0.75:
		main.story._press(KEY_E)
	elif n < 0.85:
		_throws()
	else:
		main.story._press([KEY_K, KEY_S, KEY_A, KEY_D][_by.randi_range(0, 3)])
