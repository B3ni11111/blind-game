extends "res://scripts/figure.gd"
## What you have of your own body without looking for it: your hands and your sleeves (you.gd). An echo does
## not show them, and nobody hears them; they show while they do something (`shows`), and are gone
## again when they hang.

const YOU := 5                  # which of those about is you (fire.gd: the last one)
const ARMS := [6, 7, 8, 9, 10, 11, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29] # (the numbers of their bones)

static var _mine := {}

var blood := 0.0               # how much of somebody else's is on them (0..1)


func wear(body_name: String, js: Array, _solid := true) -> void:
	who = body_name
	joints = js
	body = load_body(body_name)
	if _mine.is_empty():
		_mine = _arms_of(body_name)
	add_to_group("figures")
	_rows.resize(102)
	_dots("live", _mine.dots, DOT_LAYER)
	_mat.live.shader = load("res://shaders/figure_own.gdshader")
	for way in ["black", "sighted"]:
		var mi := MeshInstance3D.new()
		mi.mesh = _mine.mesh
		_draw_with(way, mi, BLACK_LAYER if way == "black" else 1)
	_mat.black.shader = load("res://shaders/figure_own_black.gdshader")
	_mat.live.set_shader_parameter("fire_me", YOU)
	var c: Array = COLOURS[body_name]
	for k in 3:
		_mat.sighted.set_shader_parameter(["skin_col", "cloth_col", "hair_col"][k], Vector3(c[k].r, c[k].g, c[k].b))


## Only what hangs on the arms. Where the dirt of a dot would be written, it has how far up the arm it is.
static func _arms_of(body_name: String) -> Dictionary:
	var f := FileAccess.open("res://models/%s.body" % body_name, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var dots := f.get_buffer(int(head.dots) * 64).to_float32_array()
	var verts := f.get_buffer(int(head.verts) * 56).to_float32_array()
	var tris := f.get_buffer(int(head.tris) * 12).to_int32_array()
	var wrist := {}
	for i in [7, 8, 10, 11]:
		wrist[i] = Vector3(head.bind[i][9], head.bind[i][10], head.bind[i][11])
	var out := PackedFloat32Array()
	for i in range(0, dots.size(), 16):
		var a := dots[i + 2]
		var b := dots[i + 6]
		var c := 1.0 - a - b
		var bone := int((dots[i + 1] if a >= b and a >= c else (dots[i + 5] if b >= c else dots[i + 9])) + 0.5)
		if bone not in ARMS or dots[i + 13] > 1.5 and dots[i + 13] < 3.5:
			continue
		var up := 0.0
		var right := bone in [9, 10, 11]
		if bone in [7, 10]:
			var hand: Vector3 = wrist[bone + 1]
			up = Vector3(dots[i + 3], dots[i + 7], dots[i + 11]).distance_to(hand) / (wrist[bone] as Vector3).distance_to(hand)
		elif bone in [6, 9]:
			up = 1.0 + Vector3(dots[i + 3], dots[i + 7], dots[i + 11]).distance_to(wrist[10 if right else 7]) / 0.2
		var one := dots.slice(i, i + 16)
		one[15] = up
		out.append_array(one)
	var keep := PackedByteArray()
	keep.resize(verts.size() / 14)
	for i in keep.size():
		var o := i * 14
		var best := 0
		for k in 4:
			if verts[o + 10 + k] > verts[o + 10 + best]:
				best = k
		keep[i] = 1 if int(verts[o + 6 + best] + 0.5) in ARMS else 0
	var left := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		if keep[tris[t]] and keep[tris[t + 1]] and keep[tris[t + 2]]:
			left.append_array([tris[t], tris[t + 1], tris[t + 2]])
	return {"dots": _multimesh(out), "mesh": _mesh(verts, left)}


func _process(_delta: float) -> void:
	pass # (last of all in a frame, when your eyes are where they are: `show_now`)


func show_now(shows: Dictionary) -> void:
	_pose_rows()
	var k := Vector2(shows[false], shows[true])
	for way in _mat:
		_mat[way].set_shader_parameter("bones", _rows)
	for way in ["live", "black"]:
		_mat[way].set_shader_parameter("shows", k)
	_mat.live.set_shader_parameter("blood", blood)


# --- What the senses tell it --------------------------------------------------

func capture(_origin: Vector3, _basis: Basis, _depth: Texture2D, _t0: float, _c: Dictionary) -> void:
	pass


func tick(now: float, _fade: float, tremble: float) -> void:
	_clock = now
	_mat.live.set_shader_parameter("now", now)
	_mat.live.set_shader_parameter("tremble", tremble)


func set_voice(_level: float, _behind: float) -> void:
	pass


func set_smell(_level: float) -> void:
	pass
