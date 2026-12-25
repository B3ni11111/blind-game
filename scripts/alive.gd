extends Node
## Nobody is a statue. This is what someone does with their hands, their mouth and their
## weight while the story is about somebody else: at the table they eat, each in their own
## way; on their feet they scratch, shift, hug themselves, wring out a wet shirt. A hand that
## gets somewhere makes its sound there and then (happen.gd), so it is also what shows them.
## `hold` stops all of it at once, a fork in mid-air: a silence that everyone hears.
##
## One of these for each person (npc.gd calls `pose` once their body stands or sits).

signal wrung                     # wet clothes were squeezed: water comes out (weather.gd)

var p: Node3D                    # the person (npc.gd)
var law: Node3D                  # happen.gd
var chew: AudioStreamPlayer3D    # the sound of a mouth full of food (only the father's is that loud)
var hold := false
var speaking := false            # they are saying a line now
var wet := false

var face := Vector3.ZERO         # added to how the head is held
var mouth := 0.0                 # how far the jaw is open, besides talking
var lean := 0.0                  # how far they bend forward (0..1)

var _plan: Array = []            # the next few movements
var _step := {}
var _ended := false              # the last movement is over, and nothing came after it
var _ordered := false            # the story told them what to do now: they do it even if everyone else holds
var _t := 0.0
var _hands := {true: null, false: null} # right? -> {k: how far it is led, at, from, basis}
var _plate: Node3D
var _cup: Node3D
var _cup_home := Vector3.ZERO
var _carry := false
var _fork: Node3D
var _knife: Node3D
var _bites := 0
var _mouth_to := 0.0
var _mouth_from := 0.0
var _lean_from := 0.0
var _sway := 0.0
var _look := Vector3.ZERO
var _munch := 0.0                # chewing with the mouth shut
var _clock := 0.0


func _init() -> void:
	for right in _hands:
		_hands[right] = {"k": 0.0, "at": Vector3.ZERO, "from": Vector3.ZERO, "basis": Basis(), "led": false}


## A place at the table, with food and something to drink.
func seat(plate: Node3D, cup: Node3D) -> void:
	_plate = plate
	_cup = cup
	_cup_home = cup.global_position
	_fork = _cutlery(true)
	p.hand_r.add_child(_fork)
	if p.look == "danny":
		_knife = _cutlery(false)
		p.hand_l.add_child(_knife)


## Fist, then the thing in it: along the forearm and down, the way you hold a fork.
func _grip() -> Vector3:
	return Vector3(0, -0.115 if p.look == "father" else -0.08, 0)

const TINES := Vector3(0, -0.72, 0.69)

func _cutlery(fork: bool) -> Node3D:
	var n := Node3D.new()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.77, 0.8)
	var parts := [[Vector3(0, 0, 0), Vector3(0.012, 0.16, 0.004)]] # the handle, then the end that meets the food
	if fork:
		parts.append([Vector3(0, 0.09, 0), Vector3(0.022, 0.02, 0.004)])
		for i in 4:
			parts.append([Vector3(-0.0085 + i * 0.0057, 0.12, 0), Vector3(0.003, 0.045, 0.003)])
	else:
		parts.append([Vector3(0, 0.12, 0), Vector3(0.018, 0.09, 0.002)])
	for q in parts:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		mi.mesh = b
		mi.position = q[0]
		mi.material_override = steel
		n.add_child(mi)
	n.add_child(_dots_along(parts))
	var y := TINES.normalized()
	var x := Vector3.RIGHT
	n.transform = Transform3D(Basis(x, y, x.cross(y)), _grip() + y * 0.03)
	return n


const HeldDots := preload("res://shaders/held_dots.gdshader")
var _shine: ShaderMaterial

## The dots that show it in an echo or in the light of a noise.
func _dots_along(parts: Array) -> MultiMeshInstance3D:
	var at := PackedVector3Array()
	for q in parts:
		var size: Vector3 = q[1]
		for i in maxi(int(size.y / 0.0045), 2):
			for x in [-0.5, 0.5]:
				at.append(q[0] + Vector3(size.x * x, size.y * ((i + randf()) / maxi(int(size.y / 0.0045), 2) - 0.5), 0))
	if _shine == null:
		_shine = ShaderMaterial.new()
		_shine.shader = HeldDots
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis(), at[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _shine
	mi.layers = 1 << (p.figure.DOT_LAYER - 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	return mi


# --- Every frame --------------------------------------------------------------

## Called by the person's own `_pose`, when their body is where it should be and their arms are not yet.
func pose(delta: float) -> void:
	_clock += delta
	var sitting: bool = p.act == "sit"
	var idle: bool = sitting or (p.act == "" and p._walk < 0.05)
	for n in [_fork, _knife]:
		if n:
			n.visible = sitting
	if _shine and sitting:
		_shine.set_shader_parameter("level", clampf(p.figure.seen * 0.8 + law.sound_sight.light_at(p.hand_r.global_position) * 0.5, 0.0, 1.0))
	if not idle:
		if not (_ordered and p.act == "" and p.nav_path.is_empty()): # (told to, and only just come to a stop: in a moment)
			_drop_it(delta)
	elif not hold or _ordered:
		_t += delta
		if _step.is_empty() or _t >= float(_step.t):
			if not _ended:
				_finish()
			_ended = true
			if _plan.is_empty():
				_ordered = false
				if not hold:
					_plan = _next_at_table() if sitting and _plate else _next_standing()
			if not _plan.is_empty():
				_begin(_plan.pop_front())
	var k := smoothstep(0.0, 1.0, clampf(_t / maxf(float(_step.get("t", 1.0)), 0.001), 0.0, 1.0))
	if not hold or _ordered:
		mouth = lerpf(_mouth_from, _mouth_to, k)
		lean = lerpf(_lean_from, float(_step.get("lean", lean)), k) if _step.has("lean") else lean
		_munch = move_toward(_munch, 1.0 if _step.get("munch", false) else 0.0, delta * 4.0)
	face = face.lerp(_look, minf(1.0, delta * 3.0))
	p.spine.rotation.x -= lean * (0.34 if p.look == "father" else 0.2)
	if lean > 1.0 and not sitting: # further down than a back goes: from the hips, and those go back
		var more: float = (lean - 1.0) * 0.24
		p.hips.rotation.x -= more
		p.hips.position.z += 0.24 * more
		p.hip_l.rotation.x += more * 0.86
		p.hip_r.rotation.x += more * 0.86
	p.hips.position.x += _sway
	p.spine.rotation.z += _sway * 1.6
	for right in _hands:
		_lead(right, k, delta)
	if _carry and is_instance_valid(_cup): # it goes where the hand goes, and tips at the mouth
		var h: Node3D = p.hand_l
		var up: float = clampf((h.global_position.y - _cup_home.y - 0.1) / 0.25, 0.0, 1.0)
		_cup.global_position = h.global_transform * _grip() - Vector3(0, 0.05, 0)
		_cup.global_rotation = Vector3(0, p.global_rotation.y, 0)
		_cup.rotate_object_local(Vector3.RIGHT, 0.9 * up)


## How far the jaw is open by itself (npc.gd adds the talking).
func jaw() -> float:
	return mouth * 0.42 + _munch * (0.035 + 0.035 * absf(sin(_clock * 6.2)))


## The story wants this of them now (movements, as in the plans below). Then they go on being
## themselves, or stay like that if everyone holds.
func act_out(steps: Array) -> void:
	if _carry:
		_put_cup_back()
	_plan = steps.duplicate()
	_step = {}
	_ended = true
	_ordered = true


## No. Very small, so that he does not hear it.
func shake_head() -> void:
	var out := []
	for i in 5:
		out.append({"t": 0.3, "look": Vector3(0.0, 0.34 if i % 2 == 0 else -0.34, 0.0)})
	out.append({"t": 0.4, "look": Vector3.ZERO})
	act_out(out)


## Something loud, or his chair: the shoulders come up, the head goes down.
func flinch() -> void:
	act_out([{"t": 0.09, "lean": 0.75, "look": Vector3(-0.3, 0, 0), "begin": ["cloth", 0.0, "seat"]}, {"t": 0.5, "lean": 0.55}, {"t": 1.6, "lean": 0.3}])


## Both hands over the ears.
func not_listening() -> void:
	act_out([{"t": 0.35, "r": [p.head, Vector3(0.075, 0.04, 0.0)], "l": [p.head, Vector3(-0.075, 0.04, 0.0)], "lean": 0.7, "look": Vector3(-0.35, 0, 0), "hit": ["cloth", -4.0, "mouth"]}])


func _begin(s: Dictionary) -> void:
	_step = s
	_ended = false
	_t = 0.0
	_mouth_from = mouth
	_mouth_to = float(s.get("mouth", 0.0))
	_lean_from = lean
	for right in _hands:
		var h: Dictionary = _hands[right]
		var key := "r" if right else "l"
		h.from = h.at
		if s.has(key):
			h.led = not (s[key] is String and s[key] == "free")
	if s.has("look"):
		_look = s.look
	if s.has("begin"):
		_sound(s.begin)
	if chew and p.act == "sit":
		var on: bool = s.get("chew", false) and not speaking
		if on and not chew.playing:
			chew.play(randf() * chew.stream.get_length())
		elif not on and chew.playing:
			chew.stop()
	if s.has("sway"):
		create_tween().tween_property(self, "_sway", float(s.sway), float(s.t)).set_trans(Tween.TRANS_SINE)


func _finish() -> void:
	if _step.has("hit"):
		_sound(_step.hit)
	if _step.has("go"):
		_step.go.call()


## [kind, dB, where (a hand: "r" / "l", "floor", "seat")]
func _sound(s: Array) -> void:
	var where: String = s[2] if s.size() > 2 else "r"
	var at: Vector3 = p.global_position + Vector3(0, 0.03, 0)
	var parts := []
	match where:
		"r", "l":
			at = _tip(where == "r")
			if s[0] in ["fork", "scrape"]:
				parts = [_plate, _fork if where == "r" else _knife]
				at.y = _plate.global_position.y + 0.03
		"cup":
			at = _cup.global_position + Vector3(0, 0.05, 0)
			parts = [_cup]
		"mouth":
			at = p.figure.mouth
		"seat":
			at = p.global_position + Vector3(0, 0.45, 0)
	law.happen(s[0], at, {"db": s[1], "parts": parts.filter(func(n): return n != null), "floor": where == "floor"})


## They have something else to do (walk, fight): let the arms go.
func _drop_it(delta: float) -> void:
	_plan.clear()
	_step = {}
	_ended = true
	_ordered = false
	_look = Vector3.ZERO
	_mouth_to = 0.0
	mouth = move_toward(mouth, 0.0, delta * 3.0)
	lean = move_toward(lean, 0.0, delta * 2.0)
	_sway = move_toward(_sway, 0.0, delta * 0.2)
	if chew and chew.playing:
		chew.stop()
	if _carry:
		_put_cup_back()
	for right in _hands:
		_hands[right].led = false


func _put_cup_back() -> void:
	_carry = false
	_cup.global_position = _cup_home
	_cup.global_rotation = Vector3.ZERO


# --- Hands --------------------------------------------------------------------

func _tip(right: bool) -> Vector3:
	var h: Node3D = p.hand_r if right else p.hand_l
	return h.global_transform * _reach_of(right)


## What gets to the place the hand goes to (hand space): the end of the fork or knife, or the fist.
func _reach_of(right: bool) -> Vector3:
	var tool := _fork if right else _knife
	return _grip() + TINES.normalized() * 0.165 if tool and p.act == "sit" and not (not right and _carry) else _grip()


func _lead(right: bool, k: float, delta: float) -> void:
	var h: Dictionary = _hands[right]
	h.k = move_toward(h.k, 1.0 if h.led else 0.0, delta * 3.2)
	var key := "r" if right else "l"
	if h.k <= 0.0:
		h.at = _tip(right)
		h.from = h.at
		h.basis = (p.hand_r if right else p.hand_l).global_basis
		return
	if h.led and _step.has(key):
		var to := _place(_step[key])
		h.at = h.from.lerp(to, k) + Vector3(0, float(_step.get("arc", 0.0)) * sin(PI * k), 0)
	p.reach(right, h.at - h.basis * _reach_of(right), smoothstep(0.0, 1.0, h.k), 1.0 if p.act == "sit" else 0.45)
	h.basis = (p.hand_r if right else p.hand_l).global_basis


## A place is a point in the world, "mouth", or [a joint, a point on it] when it is on their own body.
func _place(s: Variant) -> Vector3:
	if s is Vector3:
		return s
	if s is Array:
		return s[0].global_transform * s[1]
	if s is String and s == "mouth":
		return p.figure.mouth - p.head.global_basis.z * 0.012
	return Vector3.ZERO


## The skin of one of their joints in some direction (joint space), a little under the surface.
func _skin(joint: Node3D, dir: Vector3) -> Array:
	var i: int = p.figure.joints.find(joint)
	var best := Vector3.ZERO
	var far := -1.0e9
	for q in p.figure.body.hulls[i]:
		var d: float = q.dot(dir)
		if d > far:
			far = d
			best = q
	return [joint, best * 0.97]


# --- At the table -------------------------------------------------------------

func _side(right: float, ahead: float, up := 0.0) -> Vector3: # from the plate, the way they sit
	return _plate.global_position + p.global_basis * Vector3(right, up, -ahead)


func _food() -> Vector3:
	return _side(randf_range(-0.06, 0.06), randf_range(-0.07, 0.03), 0.018)


func _next_at_table() -> Array:
	match p.look:
		"father":
			return _he_talks() if speaking else _he_eats()
		"danny":
			return _danny_eats()
	return _ruth_does_not()


## A boy who eats fast so that he can get up: he saws, stabs, chews, and chases the last bit round the plate.
func _danny_eats() -> Array:
	_bites += 1
	if _bites % 4 == 0:
		return _drink(-4.0, "gulp", 0.55)
	var f := _food()
	var cut := p.global_basis * Vector3(0.02, 0, 0)
	var out := [{"t": 0.24, "r": f, "l": f + cut, "arc": 0.02, "hit": ["fork", -3.0]}]
	for i in randi_range(3, 6):
		out.append({"t": randf_range(0.13, 0.19), "l": f + cut + p.global_basis * Vector3(0, 0, 0.03 if i % 2 == 0 else -0.03),
			"begin": ["scrape", randf_range(-5.0, 1.0), "l"]})
	out += [
		{"t": 0.15, "r": f + Vector3(0, 0.05, 0), "l": _side(-0.19, -0.05, 0.03)},
		{"t": 0.09, "r": f, "hit": ["fork", 0.0]},
		{"t": 0.42, "r": "mouth", "arc": 0.05, "mouth": 0.55},
		{"t": 0.13, "mouth": 0.0},
		{"t": 0.36, "r": _food(), "arc": 0.05, "munch": true, "hit": ["fork", randf_range(-8.0, -3.0)]}]
	for i in randi_range(2, 5):
		var s := {"t": randf_range(0.35, 0.8), "r": _food(), "munch": true}
		if randf() < 0.65:
			s["begin"] = ["scrape", randf_range(-9.0, -3.0)]
		if randf() < 0.3:
			s["hit"] = ["fork", randf_range(-10.0, -5.0)]
		out.append(s)
	return out


## The father shovels. The face goes down to the fork, the mouth does not close, the chair complains.
func _he_eats() -> Array:
	_bites += 1
	if _bites % 4 == 0:
		return _drink(3.0, "slurp", 1.1)
	var out := [
		{"t": 0.4, "r": _side(0.03, -0.07, 0.018), "lean": 0.55, "hit": ["fork", 2.0]},
		{"t": 0.5, "r": _side(-0.02, 0.05, 0.018), "begin": ["scrape", 4.0]},
		{"t": 0.55, "r": "mouth", "lean": 1.0, "mouth": 0.9, "arc": 0.03},
		{"t": 0.22, "mouth": 0.25},
		{"t": 0.8, "r": _side(0.1, -0.05, 0.05), "lean": 0.1, "chew": true, "mouth": 0.2, "hit": ["fork", -3.0]}]
	if randf() < 0.45:
		out[4]["begin"] = ["chair_creak", 0.0, "seat"]
	var full := randf_range(2.4, 4.2)
	if randf() < 0.35: # the back of the hand across the mouth
		out += [{"t": full * 0.5, "chew": true, "mouth": 0.2}, {"t": 0.45, "l": "mouth", "chew": true},
			{"t": 0.3, "l": [p.head, Vector3(0.1, 0.02, -0.12)], "chew": true, "begin": ["cloth", -4.0, "mouth"]}, {"t": 0.6, "l": "free", "chew": true}]
	else:
		out.append({"t": full, "chew": true, "mouth": 0.2})
	return out


## He talks with the fork: it goes up, it points, and when he is done it comes down on the plate.
func _he_talks() -> Array:
	var out := []
	for i in 3:
		out.append({"t": randf_range(0.35, 0.7), "r": _side(randf_range(-0.02, 0.12), randf_range(0.0, 0.14), randf_range(0.1, 0.2)), "lean": randf_range(0.15, 0.5)})
	out.append({"t": 0.22, "r": _side(0.05, 0.02, 0.018), "hit": ["fork", -1.0]})
	return out


## Ruth has not eaten at this table for years. She moves it round the plate, and watches him.
func _ruth_does_not() -> Array:
	var lap := [p.hips, Vector3(-0.09, 0.1, -0.26)]
	if randf() < 0.12:
		return [{"t": 0.6, "l": lap, "begin": ["chair_creak", -7.0, "seat"], "sway": randf_range(-0.02, 0.02)}]
	var out := [{"t": randf_range(1.2, 2.6), "l": lap, "r": _side(0.07, -0.08, 0.04), "look": Vector3(0.3, -0.25, 0)}]
	for i in randi_range(1, 2):
		out.append({"t": randf_range(0.5, 0.9), "r": _food(), "begin": ["scrape", randf_range(-8.0, -4.0)], "look": Vector3.ZERO})
	if randf() < 0.4:
		out[-1]["hit"] = ["fork", -9.0]
	return out


func _drink(db: float, sound: String, seconds: float) -> Array:
	return [
		{"t": 0.45, "l": _cup_home + Vector3(0, 0.05, 0), "arc": 0.04, "go": func(): _carry = true},
		{"t": 0.55, "l": "mouth", "arc": 0.02, "mouth": 0.3},
		{"t": seconds, "mouth": 0.3, "begin": [sound, 0.0, "mouth"], "look": Vector3(0.22, 0, 0)},
		{"t": 0.55, "l": _cup_home + Vector3(0, 0.05, 0), "arc": 0.02, "look": Vector3.ZERO, "hit": ["cup", db, "cup"], "go": _put_cup_back},
		{"t": 0.35, "l": _side(-0.2, -0.05, 0.03), "arc": 0.03, "munch": true}]


# --- On their feet ------------------------------------------------------------

func _next_standing() -> Array:
	var rest := {"t": randf_range(1.0, 3.6), "r": "free", "l": "free", "look": Vector3.ZERO}
	var weight := {"t": randf_range(0.7, 1.2), "sway": randf_range(0.02, 0.045) * (1.0 if _sway <= 0.0 else -1.0)}
	match p.look:
		"father":
			weight["hit"] = ["creak", randf_range(-6.0, 0.0), "floor"]
			return [rest] + [[weight], [weight], _scratch(p.spine, Vector3(0.45, -0.25, -1.0), 0.0), _wipe_nose(0.0), _hitch()].pick_random()
		"danny":
			var all := [[weight], [weight], _scratch(p.head, Vector3(0.7, 0.8, 0.2), -7.0), _wipe_nose(-5.0)]
			if wet:
				all += [_wring(), _wring()]
			rest.t *= 0.6
			return [rest] + all.pick_random()
	var hug := {"t": 0.7, "r": [p.shoulder_l, Vector3(0.03, -0.16, -0.06)], "l": [p.shoulder_r, Vector3(-0.03, -0.2, -0.05)], "hit": ["cloth", -6.0, "l"]}
	return [[weight, rest], [hug, {"t": randf_range(3.0, 7.0)}, rest],
		[hug, {"t": 1.4, "look": Vector3(0, 0.8, 0)}, {"t": 1.2, "look": Vector3.ZERO}, rest],
		[{"t": 0.5, "r": [p.head, Vector3(0.09, 0.05, -0.03)]}, {"t": 0.4, "r": [p.head, Vector3(0.1, -0.02, 0.05)]}, rest]].pick_random()


func _scratch(joint: Node3D, dir: Vector3, db: float) -> Array:
	var s := _skin(joint, dir)
	var out := [{"t": 0.65, "r": s, "arc": 0.03}]
	for i in randi_range(4, 7):
		out.append({"t": randf_range(0.11, 0.16), "r": [joint, s[1] + Vector3(0, 0.03 if i % 2 == 0 else -0.03, 0)]})
	out[1]["begin"] = ["scratch", db]
	return out


func _wipe_nose(db: float) -> Array:
	return [{"t": 0.45, "r": [p.head, p.figure.body.mouth + Vector3(0.03, 0.03, -0.01) - Vector3.ZERO], "hit": ["sniff", db, "mouth"]},
		{"t": 0.35, "r": [p.head, p.figure.body.mouth + Vector3(0.09, 0.02, 0.03)]}]


func _hitch() -> Array: # the trousers, over that belly
	var r := _skin(p.hips, Vector3(1.0, 0.3, -0.35))
	var l := _skin(p.hips, Vector3(-1.0, 0.3, -0.35))
	var up := Vector3(0, 0.06, 0)
	return [{"t": 0.6, "r": r, "l": l}, {"t": 0.22, "r": [r[0], r[1] + up], "l": [l[0], l[1] + up], "begin": ["cloth", 2.0]}, {"t": 0.3}]


func _wring() -> Array:
	var s := _skin(p.hips, Vector3(0.0, 0.2, -1.0))
	var a := Vector3(0.05, 0, 0)
	var out := [{"t": 0.5, "r": [s[0], s[1] + a], "l": [s[0], s[1] - a], "look": Vector3(-0.35, 0, 0)}]
	for i in 3:
		var turn := Vector3(0.0, 0.035 if i % 2 == 0 else -0.035, 0.0)
		out.append({"t": 0.32, "r": [s[0], s[1] + a * 0.5 + turn], "l": [s[0], s[1] - a * 0.5 - turn], "begin": ["cloth", -2.0], "go": func(): wrung.emit()})
	return out
