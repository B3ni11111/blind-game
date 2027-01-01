extends Node
## He has you. In order:
##  1. everything stops. No sound, so nothing to see. Even he is not there.
##  2. his breath, beside your ear, on the side you are not facing: once. The smell of it drifts in.
##  3. your head turns to it. There is a hole in the green, the shape of a man, looking down.
##     Your tongue is still yours: click, and you see him that much sooner.
##  4. his face, in three cuts, each nearer, the jaw further open. He roars, straight at you, and
##     whatever sounds is seen: this close it is the sharpest thing you ever see.
##  5. black, in the middle of the sound.
## Whoever calls `run` decides what comes after the black.

const CUTS := [[0.60, 0.3, 0.085], [0.42, 0.7, 0.1], [0.27, 1.0, 0.46]] # how far, how wide open, how long
const GAP := 0.05               # black between them (s)

var main: Node
var _clicked := false


func run() -> void:
	var cam: Camera3D = main.player.camera
	var him: Node3D = main.npc
	main.sound_sight.hush = 1.0
	main.fear.forced = 0.0
	main.scanner.start_fade()
	create_tween().tween_property(main.you, "bright", 0.0, 0.4) # (you have forgotten that you have hands)
	him.nav_path = PackedVector3Array()
	him.waypoints.clear()
	him.visible = false
	var to: Vector3 = him.global_position - cam.global_position
	var right := cam.global_basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := -Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized()
	var side := right if to.dot(right) >= 0.0 else -right
	var beside := (side * 0.9 + fwd * 0.35).normalized()
	await _wait(0.75)
	him.global_position = Vector3(cam.global_position.x, main.player.global_position.y, cam.global_position.z) + beside * 0.62
	_face(him, cam.global_position)
	him.act = "still"
	him.watch = cam
	him.visible = true
	var ear := AudioStreamPlayer3D.new()
	ear.stream = load("res://audio/breath_1.wav")
	ear.volume_db = 0.0
	ear.unit_size = 1.0
	add_child(ear)
	ear.global_position = cam.global_position + side * 0.3
	ear.play()
	var t := 0.0
	var yaw0: float = main.player.rotation.y
	var pitch0 := cam.rotation.x
	_clicked = false
	while t < 2.0 and not (_clicked and t > 0.25): # the head turns, slowly, because it does not want to
		t += get_process_delta_time()
		him.figure.breathe_out(0.9 * (1.0 - smoothstep(1.2, 1.7, t)))
		var at: Vector3 = him.figure.mouth - cam.global_position
		var k := smoothstep(0.5, 1.9, t)
		main.player.rotation.y = lerp_angle(yaw0, atan2(-at.x, -at.z), k)
		cam.rotation.x = lerpf(pitch0, atan2(at.y, Vector2(at.x, at.z).length()) * 0.8, k)
		await get_tree().process_frame
	ear.stop()
	if _clicked:
		await _wait(0.07) # (there and back)
	var hit := AudioStreamPlayer.new()
	hit.stream = load("res://audio/sting_hit.wav")
	hit.volume_db = 5.0
	add_child(hit)
	hit.play()
	var roar := AudioStreamPlayer.new() # it does not stop when the picture does: the black does that
	roar.stream = load("res://audio/roar.wav")
	roar.volume_db = 3.0
	add_child(roar)
	roar.play()
	him.act = "lunge"
	him.figure.steady = true
	him.figure.horror(1.0)
	var black: ColorRect = main.cinema._black
	for c in CUTS:
		him.scream = c[1]
		main.scanner.feel(him, him.figure.mouth, 2.0, true, 4.0)
		await get_tree().process_frame
		_bring(him, cam, c[0], 0.0)
		await get_tree().process_frame
		black.color.a = 0.0
		var left: float = c[2]
		while left > 0.0:
			left -= get_process_delta_time()
			main._shock = 0.0
			_bring(him, cam, c[0] - (0.035 * (1.0 - left / c[2]) if c[1] >= 1.0 else 0.0), 0.012 if c[1] >= 1.0 else 0.0)
			await get_tree().process_frame
			if c[1] >= 1.0 and left < c[2] * 0.6 and main.shot_folder() != "" and not _taken:
				_taken = true
				var seen := get_viewport().get_texture().get_image()
				if seen: # (nothing is drawn without a window)
					seen.save_png(main.shot_folder().path_join("s02_caught.png"))
		black.color.a = 1.0
		await _wait(GAP)
	him.figure.horror(0.0)
	him.figure.steady = false
	him.visible = false
	hit.stop()
	roar.stop()


## You clicked. It is the last thing you do.
func click() -> void:
	_clicked = true


var _taken := false

## Puts his face `d` metres in front of yours, wherever his body has to be for that.
func _bring(him: Node3D, cam: Camera3D, d: float, shake: float) -> void:
	_face(him, cam.global_position)
	him.figure._pose_rows()
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * shake
	var want := cam.global_position - cam.global_basis.z * d + cam.global_basis * (jitter + Vector3(0, -0.05, 0))
	him.global_position += want - him.figure.mouth


func _face(him: Node3D, at: Vector3) -> void:
	him.rotation.y = atan2(-(at.x - him.global_position.x), -(at.z - him.global_position.z))


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
