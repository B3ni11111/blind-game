extends "res://scripts/story/knife.gd"

func _epilogue() -> void:
	for p in [father, danny, ruth]:
		_away(p)
	for b in main.get_children():
		if b is Blood:
			b.queue_free()
	await _wait(1.6)
	await voice.say("n_saw")
	await _wait(1.6)
	await voice.say("n_road")
	_hush(1.0, 6.0)
	await _wait(3.0)
	# years later: a room, a click, and nothing in it
	main.place_player(Vector3(5.2, F + 0.05, 0.0), Vector3(12, F, 0), true, 1.6)
	main.scanner.clear()
	cinema._black.color.a = 0.0
	voice.say("n_listen")
	await _wait(1.7)
	main.scanner._last_scan = -100.0
	main.click_player.play()
	main.scanner.scan()
	await _wait(1.2)
	await _shot("50_years_later")
	await _wait(6.5)
	await cinema.black(1.0, 3.0)
	await cinema.card("", "ECHO", 3.0, 76)
	await cinema.card("", "If home is not safe, tell someone you trust.\nIf they don't listen, tell someone else.", 5.0, 24)


func _the_rain() -> void:
	await _epilogue()
