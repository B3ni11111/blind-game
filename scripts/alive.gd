extends Node
## Nobody is a statue. This is what someone does with their hands, their mouth and their
## weight while the story is about somebody else: at the table they eat, each in their own
## way; on their feet they stand the way they stand (arms crossed, thumbs in the belt, a hand
## in the pouch of the sweater), change that now and then, and talk with their hands when they
## talk. A hand that gets somewhere makes its sound there and then (happen.gd), so it is also
## what shows them. How a hand gets anywhere is arms.gd, what it holds held.gd.
## `hold` stops all of it at once, a fork in mid-air: a silence that everyone hears.
##
## One of these for each person (npc.gd calls `pose` once their body stands or sits).
##
## A plan is a list of steps: {
##   t      how long it takes (s). `easy`: the hands take the time hands take, and then stay there
##   r, l   where that hand goes. Not named: it stays where it is. Else
##            "free"        nowhere: it hangs
##            "mouth"       to the mouth, with what is in it
##            a Vector3     there: what is in it, or the fist
##            [joint, p]    on their own body, the palm on it ([joint, p, n]: n looks out of the skin there)
##            {"front": v}  in front of them (v: right, up, ahead; up from 0 the hips to 1 the shoulders)
##            {"grab": x}   to that thing, to take it.  {"put": [x, where]}: with that thing, to there
##          and in a {}: `at` (one of these), and anything arms.gd's `want` takes (directions: their own space)
##   lag    the left hand comes this much later
##   arc, look, lean, mouth, sway, munch, chew
##   begin, hit   a sound, at once / when it is there.  go: a Callable, when it is there }

signal wrung                     # wet clothes were squeezed: water comes out (weather.gd)

const Held := preload("res://scripts/held.gd")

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
var _to := {true: null, false: null}   # right? -> where that hand is led (as in a step)
var _fresh := {true: {}, false: {}}    # ...and how it sets out, the first time
var _soon := {}                        # right? -> [in how many seconds, where, how it sets out]
var _plate: Node3D
var _cup: Node3D
var _cup_home := Vector3.ZERO
var _fork: Node3D
var _knife: Node3D
var _fork_home := Transform3D()
var _knife_home := Transform3D()
var _bites := 0
var _mouth_to := 0.0
var _mouth_from := 0.0
var _lean_from := 0.0
var _sway := 0.0
var _sway_from := 0.0
var _sway_to := 0.0
var _sway_t := 1.0               # how much of the way from the one foot to the other is done
var _sway_time := 1.0
var _next_sway := randf_range(2.0, 7.0)
var _look := Vector3.ZERO
var _munch := 0.0                # chewing with the mouth shut
var _clock := 0.0
var _fidget := randf_range(6.0, 20.0) # when they may scratch, or anything like it, again
var _stood := ""                 # how they stood last
var _talked := false


## A place at the table, with food and something to drink.
func seat(plate: Node3D, cup: Node3D) -> void:
	_plate = plate
	_cup = cup
	_cup_home = cup.global_position
	var way := 1.0 if plate.global_position.z < cup.global_position.z else -1.0 # (which way they sit)
	var flat := Basis(Vector3.UP, 0.0 if way < 0.0 else PI) * Basis(Vector3.RIGHT, -PI * 0.5)
	_fork = _cutlery(true)
	_fork_home = Transform3D(flat * Basis(Vector3.BACK, 0.12), plate.global_position + flat * Vector3(0.175, 0.0, 0.0) + Vector3(0, -0.002, 0))
	if p.look == "danny":
		_knife = _cutlery(false)
		_knife_home = Transform3D(flat * Basis(Vector3.BACK, -0.35), plate.global_position + flat * Vector3(-0.1, 0.0, 0.0) + Vector3(0, 0.012, 0))
	_put_down_cutlery()


func _cutlery(fork: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "Fork" if fork else "TableKnife"
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.77, 0.8)
	var parts := [[Vector3(0, 0, 0), Vector3(0.011, 0.13, 0.004)]] # the handle, then the end that meets the food
	if fork:
		parts.append([Vector3(0, 0.076, 0.001), Vector3(0.022, 0.022, 0.0035)])
		for i in 4:
			parts.append([Vector3(-0.0092 + i * 0.0061, 0.108, 0.003), Vector3(0.0032, 0.046, 0.0028)])
	else:
		parts.append([Vector3(0.002, 0.112, 0), Vector3(0.018, 0.096, 0.002)])
	for q in parts:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		mi.mesh = b
		mi.position = q[0]
		mi.material_override = steel
		n.add_child(mi)
	add_child(n)
	return n

const END := Vector3(0, 0.13, 0.003) # of a fork, and near enough of a knife


func _put_down_cutlery() -> void:
	for c in [[_fork, _fork_home], [_knife, _knife_home]]:
		if c[0] and p.has_thing(c[0]):
			p.let_go(c[0], c[1])


## They sit at their own plate.
func _dines() -> bool:
	return p.act == "sit" and _plate != null and _plate.visible and p.global_position.distance_to(Vector3(_plate.global_position.x, p.global_position.y, _plate.global_position.z)) < 0.8


# --- Every frame --------------------------------------------------------------

## Called by the person's own `_pose`, when their body is where it should be and their arms are not yet.
func pose(delta: float) -> void:
	_clock += delta
	var sitting: bool = p.act == "sit"
	var idle: bool = sitting or (p.act == "" and p._walk < 0.05)
	if _fork and p.has_thing(_fork) and not _dines():
		_put_down_cutlery()
	if not idle:
		if not (_ordered and p.act == "" and p.nav_path.is_empty()): # (told to, and only just come to a stop: in a moment)
			_drop_it(delta)
	elif not hold or _ordered:
		_fidget -= delta
		if speaking and not _talked and not _ordered and not _dines(): # they begin to say something: their hands do, too
			_plan = []
			_ended = true
			_step = {}
		_talked = speaking
		_t += delta
		if _step.is_empty() or (_t >= float(_step.t) and _is_there()):
			if not _ended:
				_finish()
			_ended = true
			if _plan.is_empty():
				_ordered = false
				if not hold:
					_plan = _what_next()
			if not _plan.is_empty():
				_begin(_plan.pop_front())
		_shift(delta, sitting)
	var k := smoothstep(0.0, 1.0, clampf(_t / maxf(minf(float(_step.get("t", 1.0)), 1.6), 0.001), 0.0, 1.0))
	if not hold or _ordered:
		mouth = lerpf(_mouth_from, _mouth_to, k)
		lean = lerpf(_lean_from, float(_step.get("lean", lean)), k) if _step.has("lean") else lean
		_munch = move_toward(_munch, 1.0 if _step.get("munch", false) else 0.0, delta * 4.0)
	face = face.lerp(_look, 1.0 - exp(-delta * 3.2))
	p.spine.rotation.x -= lean * (0.34 if p.look == "father" else 0.2)
	if lean > 1.0 and not sitting: # further down than a back goes: from the hips, and those go back
		var more: float = (lean - 1.0) * 0.24
		p.hips.rotation.x -= more
		p.hips.position.z += 0.3 * more
	# the weight on one leg: that side of the hips goes up, the shoulder over it comes down
	p.hips.position.x += _sway
	p.hips.rotation.z += _sway * 1.4
	p.spine.rotation.z -= _sway * 2.5
	for right in [true, false]:
		if _soon.has(right):
			_soon[right][0] -= delta
			if _soon[right][0] <= 0.0:
				_to[right] = _soon[right][1]
				_fresh[right] = _soon[right][2]
				_soon.erase(right)
		if _to[right] != null:
			_lead(right)


## A hand that something depends on has to get there first.
func _is_there() -> bool:
	if not (_step.has("hit") or _step.has("go")) or _t > float(_step.t) + 0.7:
		return true
	return (not _step.has("r") or _to[true] == null or p.arms.there(true)) and (not _step.has("l") or _to[false] == null or p.arms.there(false))


## Nobody stands on both legs for long.
func _shift(delta: float, sitting: bool) -> void:
	if _step.has("sway"):
		return
	_next_sway -= delta
	if _next_sway <= 0.0:
		_next_sway = randf_range(5.0, 13.0)
		var far := randf_range(0.008, 0.016) if sitting else randf_range(0.018, 0.04)
		_sway_from = _sway
		_sway_to = far * (1.0 if _sway <= 0.0 else -1.0)
		_sway_t = 0.0
		_sway_time = randf_range(0.8, 1.7)
		if p.look == "father":
			_sound(["chair_creak", randf_range(-8.0, -2.0), "seat"] if sitting else ["creak", randf_range(-8.0, -2.0), "floor"])
	if _sway_t < 1.0:
		_sway_t = minf(1.0, _sway_t + delta / _sway_time)
		_sway = lerpf(_sway_from, _sway_to, p.Rhythm.quick(_sway_t))


## How far the jaw is open by itself (npc.gd adds the talking).
func jaw() -> float:
	return mouth * 0.42 + _munch * (0.035 + 0.035 * absf(sin(_clock * 6.2)))


## The story wants this of them now (movements, as in the plans below). Then they go on being
## themselves, or stay like that if everyone holds.
func act_out(steps: Array) -> void:
	_plan = steps.duplicate()
	if _cup and p.has_thing(_cup) and not steps.any(func(s): return s.get("keep", false)): # (first it goes back, if that hand has to do something, or afterwards)
		var back: Dictionary = _set_down_the_cup(-4.0)[0].merged({"t": 0.42}, true)
		back.erase("look")
		if steps.any(func(s): return s.has("l")):
			_plan.push_front(back)
		else:
			_plan.append(back)
	_step = {}
	_ended = true
	_ordered = true


## No. Very small, so that he does not hear it.
func shake_head() -> void:
	var out := []
	for i in 4:
		out.append({"t": 0.34, "look": Vector3(0.0, (0.3 if i % 2 == 0 else -0.3) * (1.0 - i * 0.18), 0.0)})
	out.append({"t": 0.4, "look": Vector3.ZERO})
	act_out(out)


## Something loud, or his chair: the shoulders come up, the head goes down.
func flinch() -> void:
	var first := {"t": 0.12, "lean": 0.75, "look": Vector3(-0.3, 0, 0), "begin": ["cloth", 0.0, "seat"]}
	var last := {"t": 1.6, "lean": 0.3}
	if p.act == "" and _to[true] == null and _to[false] == null and p.hold_at.is_empty(): # (and the hands come up)
		first["r"] = {"front": Vector3(0.16, 0.72, 0.42), "palm": Vector3(-0.5, 0, -0.8), "grip": "cup"}
		first["l"] = {"front": Vector3(-0.14, 0.62, 0.38), "palm": Vector3(0.5, 0, -0.8), "grip": "cup"}
		last["r"] = "free"
		last["l"] = "free"
	act_out([first, {"t": 0.6, "lean": 0.55}, last])


## Both hands over the ears.
func not_listening() -> void:
	act_out([{"t": 0.4, "r": [p.head, Vector3(0.085, 0.035, 0.005)], "l": [p.head, Vector3(-0.085, 0.035, 0.005)], "lean": 0.7, "look": Vector3(-0.35, 0, 0), "hit": ["cloth", -4.0, "mouth"]}])


func _begin(s: Dictionary) -> void:
	_step = s
	_ended = false
	_t = 0.0
	_mouth_from = mouth
	_mouth_to = float(s.get("mouth", 0.0))
	_lean_from = lean
	# the eyes go first and the hand after them; and two hands never set out at the same moment
	var late: float = p.rhythm.between(0.05, 0.13) if s.has("look") and float(s.t) >= 0.5 else 0.0
	var second: float = p.rhythm.between(0.02, 0.08) if s.has("r") and s.has("l") and float(s.t) >= 0.4 else 0.0
	var after_it: bool = p.rhythm.between(0.0, 1.0) < 0.5 # (the right one)
	for right in [true, false]:
		var key := "r" if right else "l"
		if not s.has(key):
			continue
		var there: Variant = null if s[key] is String and s[key] == "free" else s[key]
		var first := {"new": true, "arc": float(s.get("arc", 0.0))}
		if not s.get("easy", false):
			first["t"] = float(s.t)
		var wait: float = late + (second if right == after_it else 0.0)
		if not right and s.has("lag"):
			_soon[right] = [float(s.lag), there, first]
		elif wait > 0.0:
			if first.has("t"):
				first.t -= wait
			_soon[right] = [wait, there, first]
		else:
			_soon.erase(right)
			_to[right] = there
			_fresh[right] = first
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
		_next_sway = maxf(_next_sway, float(s.t) + 3.0)
		_sway_t = 1.0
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
			if s[0] in ["fork", "scrape"] and _plate:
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
	_sway_t = 1.0
	_next_sway = maxf(_next_sway, 1.5)
	_talked = false
	if chew and chew.playing:
		chew.stop()
	if _cup and p.has_thing(_cup) and p.act != "sit":
		put_cup_back()
	_soon.clear()
	for right in _to:
		_to[right] = null


func put_cup_back() -> void:
	p.let_go(_cup, Transform3D(Basis(), _cup_home))


## They are about to get up: what they have in their hands goes back to where it was.
func hands_off() -> void:
	var s := {"t": 0.34}
	if _cup and p.has_thing(_cup):
		s.merge({"l": {"put": [_cup, Transform3D(Basis(), _cup_home)]}, "hit": ["cup", -4.0, "cup"]})
	elif _knife and p.has_thing(_knife):
		s["l"] = {"put": [_knife, _knife_home]}
	if _fork and p.has_thing(_fork):
		s["r"] = {"put": [_fork, _fork_home]}
		s.merge({"hit": ["fork", -6.0, "r"]})
	if s.size() == 1:
		return
	s["go"] = func():
		if _cup and p.has_thing(_cup):
			put_cup_back()
		_put_down_cutlery()
	_plan = [s]
	_step = {}
	_ended = true
	_ordered = true


# --- Hands --------------------------------------------------------------------

## Where that hand is: the end of what it holds, or the fist.
func _tip(right: bool) -> Vector3:
	var h: Node3D = p.hand_r if right else p.hand_l
	return h.global_transform * _reach_of(right)


func _reach_of(right: bool) -> Vector3:
	var it: Node3D = p.in_hand(right)
	if it and it.thing in [_fork, _knife]:
		return it.point(END)
	if it:
		return it.in_hand
	return p.arms.fist(right, 0.02)


func _lead(right: bool) -> void:
	var w := _where(right, _to[right])
	if w.is_empty():
		_to[right] = null
		return
	var how: Dictionary = w[1]
	how.merge(_fresh[right], true)
	_fresh[right] = {}
	if p.act == "sit" and not how.has("out") and w[0] is Vector3:
		how["out"] = 0.8 if p.look == "father" else 0.55 # (the elbows over the edge of the table)
	p.arms.want(right, w[0], how)


## [where, how] for arms.gd.
func _where(right: bool, e: Variant) -> Array:
	var s := 1.0 if right else -1.0
	var me: Basis = p.global_basis.orthonormalized()
	var it: Node3D = p.in_hand(right)
	if e is String: # "mouth"
		if it and it.thing in [_fork, _knife]:
			return [_mouth(0.006), {"tip": it.point(END), "tool": it.turn * Vector3.UP, "aim": me * Vector3(-0.55 * s, 0.12, 0.83), "out": 0.95 if p.look == "father" else 0.5}]
		if it: # (a bite of it)
			return [_mouth(0.02), {"tip": it.in_hand, "palm": me.z, "out": 0.4}]
		return [_mouth(0.004), {"tip": p.arms.tips(right) * 0.8, "palm": me.z, "grip": "cup", "out": 0.4}]
	if e is Vector3:
		if it and it.thing in [_fork, _knife]:
			return [e, {"tip": it.point(END), "tool": it.turn * Vector3.UP, "aim": me * (Vector3(-0.66 * s, -0.42, -0.62) if p.look == "father" else Vector3(-0.42 * s, -0.6, -0.68))}]
		return [e, {"tip": _reach_of(right)}]
	if e is Array:
		var out: Vector3 = e[2] if e.size() > 2 else (e[1] as Vector3) * Vector3(1, 0, 1)
		if e.size() < 3 and e[0] == p.hips and p.act == "sit":
			out = Vector3.UP # (the lap)
		return [[e[0], e[1]], {"tip": p.arms.palm(right), "palm": (e[0] as Node3D).global_basis * -out.normalized(), "grip": "flat", "stay": true}]
	var out := []
	if e.has("front"):
		var f: Vector3 = e.front
		var long: float = p.arms.r.upper + p.arms.r.fore
		var high: float = p.arms.r.home.y + p.chest.position.y + p.spine.position.y
		out = [p.global_transform * Vector3(f.x * long * s * signf(s), p._hip_y + f.y * high, -f.z * long), {"tip": _reach_of(right), "stay": true}]
	elif e.has("grab"):
		if not is_instance_valid(e.grab):
			return []
		out = p.reach_for(e.grab, right)
	elif e.has("put"):
		if not p.has_thing(e.put[0]):
			return []
		out = p.with(e.put[0], right, e.put[1])
	elif e.has("drink"):
		if it == null:
			return []
		var a: float = e.drink
		out = [_mouth(0.0) + me * Vector3(0, 0.004, -float(it.how.get("r", 0.035)) * (0.95 - 0.35 * sin(a))), {"tip": it.point(Vector3(0, float(it.how.get("h", 0.09)), 0)),
			"thumb": Vector3.UP * cos(a) + me.z * sin(a), "out": 0.7}]
	else:
		out = _where(right, e.at)
	for k in e:
		if k in ["palm", "aim", "thumb"]:
			out[1][k] = me * (e[k] as Vector3)
			if k == "palm":
				out[1].erase("turn")
		elif k not in ["at", "front", "grab", "put", "drink"]:
			out[1][k] = e[k]
	return out


## Just in front of the lips.
func _mouth(off: float) -> Vector3:
	return p.figure.mouth - p.head.global_basis.z.normalized() * off


## The skin of one of their joints in some direction (joint space): [joint, point, the way it faces].
func _skin(joint: Node3D, dir: Vector3) -> Array:
	var i: int = p.figure.joints.find(joint)
	var best := Vector3.ZERO
	var far := -1.0e9
	for q in p.figure.body.hulls[i]:
		var d: float = q.dot(dir)
		if d > far:
			far = d
			best = q
	return [joint, best * 0.97, dir.normalized()]


func _what_next() -> Array:
	if _dines():
		var out := []
		if not p.has_thing(_fork): # (sat down just now)
			var soon: bool = _clock < 0.4 or p._t_cut < 0.4
			if soon:
				p.hold(_fork, true, _grip_of_fork())
				if _knife:
					p.hold(_knife, false)
			else:
				out.append({"t": 0.75, "r": {"grab": _fork}, "hit": ["fork", -12.0], "go": func(): p.hold(_fork, true, _grip_of_fork())})
				if _knife:
					out.append({"t": 0.55, "l": {"grab": _knife}, "hit": ["fork", -14.0], "go": func(): p.hold(_knife, false)})
		return out + _next_at_table()
	if p.act == "sit":
		return _next_sitting()
	return _gesture() if speaking else _next_standing()


## He holds it like a shovel.
func _grip_of_fork() -> Dictionary:
	return {"kind": "bar", "r": 0.007, "at": Vector3(0, -0.02, 0), "along": Vector3.UP, "away": Vector3.FORWARD} if p.look == "father" else {}


# --- At the table -------------------------------------------------------------

func _side(right: float, ahead: float, up := 0.0) -> Vector3: # from the plate, the way they sit
	return _plate.global_position + p.global_basis.orthonormalized() * Vector3(right, up, -ahead)


func _food() -> Vector3:
	return _side(randf_range(-0.05, 0.05), randf_range(-0.05, 0.03), 0.02)


func _next_at_table() -> Array:
	match p.look:
		"father":
			return _he_talks() if speaking else _he_eats()
		"danny":
			return _danny_eats()
	return _ruth_does_not()


## A boy who eats fast so that he can get up: he holds it down and cuts it, stabs it, chews, looks who
## has seen it, and chases the last bit round the plate.
func _danny_eats() -> Array:
	_bites += 1
	if _bites % 4 == 0:
		return _drink(-4.0, "gulp", 0.6)
	var f := _food()
	var me: Basis = p.global_basis.orthonormalized()
	var cut := me * Vector3(0.022, 0, 0)
	var out := [{"t": 0.5, "r": f, "l": f - cut + me * Vector3(0, 0.0, 0.02), "lag": 0.12, "arc": 0.02, "hit": ["fork", -3.0]}]
	for i in randi_range(2, 3): # there and back
		out.append({"t": randf_range(0.3, 0.36), "l": f - cut + me * Vector3(0, 0, -0.028), "begin": ["scrape", randf_range(-6.0, -1.0), "l"]})
		out.append({"t": randf_range(0.28, 0.34), "l": f - cut + me * Vector3(0, 0, 0.024)})
	out += [
		{"t": 0.45, "l": _side(-0.17, -0.07, 0.03), "arc": 0.02},
		{"t": 0.6, "r": "mouth", "arc": 0.03, "mouth": 0.55, "lean": 0.35},
		{"t": 0.2, "mouth": 0.0, "lean": 0.35},
		{"t": 0.65, "r": _side(0.1, -0.07, 0.06), "arc": 0.02, "munch": true, "lean": 0.1},
		{"t": randf_range(1.0, 2.2), "munch": true, "look": Vector3(randf_range(0.02, 0.2), randf_range(-0.5, 0.5), 0)}]
	if randf() < 0.5:
		out += [{"t": 0.5, "r": _food(), "munch": true, "look": Vector3.ZERO}, {"t": randf_range(0.7, 1.0), "r": _food(), "munch": true, "begin": ["scrape", randf_range(-9.0, -4.0)]}]
	else:
		out.append({"t": randf_range(0.4, 0.9), "munch": true, "look": Vector3.ZERO})
	return out


## The father shovels. The face goes down to the fork, the mouth does not close, the chair complains.
func _he_eats() -> Array:
	_bites += 1
	if _bites % 4 == 0:
		return _drink(3.0, "slurp", 1.1)
	var fist := {"at": _side(-0.25, -0.04, 0.0), "palm": Vector3.DOWN, "grip": "cup", "tip": p.arms.palm(false)} # the other one lies beside the plate
	var out := [
		{"t": 0.5, "r": _side(0.03, -0.07, 0.02), "l": fist, "lean": 0.55, "hit": ["fork", 2.0]},
		{"t": 0.55, "r": _side(-0.02, 0.05, 0.02), "begin": ["scrape", 4.0]},
		{"t": 0.7, "r": "mouth", "lean": 1.0, "mouth": 0.9, "arc": 0.03},
		{"t": 0.26, "mouth": 0.25},
		{"t": 0.95, "r": _side(0.12, -0.05, 0.06), "lean": 0.1, "chew": true, "mouth": 0.2, "hit": ["fork", -3.0]}]
	var full := randf_range(2.4, 4.2)
	if randf() < 0.3: # the back of the hand across the mouth
		var wipe := {"at": [p.head, p.figure.body.mouth + Vector3(0.01, 0.0, -0.012), Vector3.FORWARD], "tip": Vector3(-0.012, -0.05, 0.0) * p.arms.size, "palm": Vector3(0.25, -0.2, -1.0), "grip": "cup", "out": 1.1}
		var off := wipe.duplicate()
		off["at"] = [p.head, p.figure.body.mouth + Vector3(0.09, 0.01, 0.02), Vector3.FORWARD]
		out += [{"t": full * 0.5, "chew": true, "mouth": 0.2}, {"t": 0.6, "l": wipe, "chew": true},
			{"t": 0.5, "l": off, "chew": true, "begin": ["cloth", -4.0, "mouth"]}, {"t": 0.9, "l": fist, "chew": true}]
	else:
		out.append({"t": full, "chew": true, "mouth": 0.2})
	return out


## He talks with the fork: it goes up, it makes its point, it stays there while you think about it,
## and when he is done it comes down on the plate.
func _he_talks() -> Array:
	var up := _side(randf_range(0.02, 0.12), randf_range(0.02, 0.1), randf_range(0.14, 0.2))
	var out := [{"t": 0.7, "r": up, "lean": randf_range(0.2, 0.45)}]
	for i in randi_range(1, 2):
		out += [{"t": 0.32, "r": up + p.global_basis.orthonormalized() * Vector3(randf_range(-0.02, 0.02), -0.055, -0.05)}, {"t": 0.5, "r": up}, {"t": randf_range(0.5, 1.4)}]
	if randf() < 0.5:
		out.append({"t": 0.5, "r": _side(0.06, 0.0, 0.02), "hit": ["fork", -1.0]})
	return out


## Ruth has not eaten at this table for years. She moves it round the plate, and watches him.
func _ruth_does_not() -> Array:
	var lap := [p.hips, Vector3(-0.09, 0.09, -0.26)]
	if randf() < 0.12:
		return [{"t": 1.4, "l": lap, "begin": ["chair_creak", -7.0, "seat"], "sway": randf_range(-0.015, 0.015)}]
	var out := [{"t": 0.9, "l": lap, "r": _side(0.09, -0.08, 0.045), "look": Vector3(0.3, -0.25, 0)}, {"t": randf_range(1.5, 3.5)}]
	for i in randi_range(1, 2):
		out.append({"t": randf_range(0.9, 1.4), "r": _food(), "begin": ["scrape", randf_range(-9.0, -5.0)], "look": Vector3.ZERO})
		out.append({"t": randf_range(0.4, 1.6)})
	return out


## They take it, it comes to the mouth, it tips, and it goes back where it was.
func _drink(db: float, sound: String, seconds: float) -> Array:
	var out := []
	if _knife and p.has_thing(_knife):
		out.append({"t": 0.5, "l": {"put": [_knife, _knife_home]}, "hit": ["fork", -10.0, "l"], "go": func(): p.let_go(_knife)})
	out += _lift_the_cup()
	out += [
		{"t": seconds, "l": {"drink": 0.95}, "mouth": 0.3, "begin": [sound, 0.0, "mouth"], "look": Vector3(0.24, 0, 0), "keep": true},
		{"t": 0.45, "l": {"drink": 0.2}, "look": Vector3(0.05, 0, 0), "keep": true}] + _set_down_the_cup(db)
	if _knife:
		out += [{"t": 0.55, "l": {"grab": _knife}, "munch": true, "go": func(): p.hold(_knife, false)}, {"t": 0.4, "l": _side(-0.17, -0.07, 0.03), "munch": true}]
	else:
		out.append({"t": 0.6, "l": {"at": _side(-0.25, -0.04, 0.0), "palm": Vector3.DOWN, "grip": "cup", "tip": p.arms.palm(false)}, "munch": true})
	return out


func _lift_the_cup() -> Array:
	return [{"t": 0.6, "l": {"grab": _cup}, "arc": 0.03, "go": func(): p.hold(_cup, false)},
		{"t": 0.8, "l": {"drink": 0.35}, "mouth": 0.3, "keep": true}]


func _set_down_the_cup(db: float) -> Array:
	return [{"t": 0.75, "l": {"put": [_cup, Transform3D(Basis(), _cup_home)]}, "look": Vector3.ZERO, "hit": ["cup", db, "cup"], "go": put_cup_back}]


# --- On their feet ------------------------------------------------------------
# They stand in some way, for a while, and then in some other way. Now and then a hand does
# something of its own; never the same thing twice in a row, and never for long.

func _next_standing() -> Array:
	if _fidget <= 0.0:
		_fidget = randf_range(18.0, 40.0)
		match p.look:
			"father":
				return [_scratch(p.spine, Vector3(0.45, -0.25, -1.0), -2.0), _wipe_nose(0.0), _hitch()].pick_random() + [_stands()]
			"danny":
				return (_wring() if wet else [_scratch(p.head, Vector3(0.75, 0.75, 0.25), -8.0), _wipe_nose(-5.0)].pick_random()) + [_stands()]
			"ruth":
				return _her_hair() + [_stands()]
	return [_stands()]


## Some way to stand.
func _stands() -> Dictionary:
	var a: Dictionary = p.arms.GRIPS
	var ways := {"hang": {"r": "free", "l": "free"}}
	var over := Vector3(0, 0, 0)
	match p.look:
		"father":
			ways["belt"] = {"r": _on_skin(p.hips, Vector3(0.62, 0.28, -0.75), {"grip": "cup", "out": 1.0}), "l": _on_skin(p.hips, Vector3(-0.62, 0.28, -0.75), {"grip": "cup", "out": 1.0})}
			ways["belly"] = {"r": _on_skin(p.spine, Vector3(0.35, 0.1, -1.0), {"out": 0.9}), "l": "free"}
			ways["hip"] = {"r": "free", "l": _on_skin(p.hips, Vector3(-1.0, 0.45, 0.1), {"grip": "cup", "out": 1.2})}
		"ruth", "mother":
			ways["arms"] = {"l": {"at": [p.shoulder_r, Vector3(-0.012, -0.2, -0.052), Vector3(-0.3, 0, -1)], "grip": 0.045}, "r": {"at": [p.shoulder_l, Vector3(0.012, -0.17, -0.055), Vector3(0.3, 0, -1)], "grip": 0.045}, "lag": 0.18}
			ways["elbow"] = {"r": "free", "l": {"at": [p.elbow_r, Vector3(-0.03, -0.02, 0.02), Vector3(-1, 0, 0.4)], "grip": 0.035}}
			ways["sleeves"] = _hands_together(0.06, 0.4)
		_:
			ways["pocket"] = {"r": _on_skin(p.spine, Vector3(0.42, -0.35, -1.0), {"out": 0.5}), "l": _on_skin(p.spine, Vector3(-0.42, -0.35, -1.0), {"out": 0.5}), "lag": 0.15}
			ways["wrist"] = _hands_together(-0.02, 0.34)
			ways["arm"] = {"l": "free", "r": {"at": [p.shoulder_l, Vector3(0.012, -0.17, -0.045), Vector3(0.3, 0, -1)], "grip": 0.04}}
	for h in p.things: # (what is in a hand stays by their side)
		if h.how.kind not in ["back", "lead"]:
			ways = {"hang": ways.hang}
	var way: String = ways.keys().pick_random()
	if way == _stood and ways.size() > 1:
		way = ways.keys().pick_random()
	_stood = way
	var s: Dictionary = ways[way].duplicate()
	s["t"] = randf_range(6.0, 16.0) if way != "hang" else randf_range(4.0, 10.0)
	s["easy"] = true
	s["look"] = Vector3(randf_range(-0.08, 0.06), 0, randf_range(-0.05, 0.05))
	if way != "hang" and randf() < 0.4:
		s["begin"] = ["cloth", randf_range(-14.0, -8.0), "l"]
	return s


func _on_skin(joint: Node3D, dir: Vector3, how: Dictionary) -> Dictionary:
	var out := {"at": _skin(joint, dir)}
	out.merge(how)
	return out


## One hand round the other's wrist, in front of them.
func _hands_together(up: float, ahead: float) -> Dictionary:
	return {"r": {"front": Vector3(0.05, up, ahead), "palm": Vector3(-0.4, -0.2, 0.9), "grip": "cup", "out": 0.35},
		"l": {"at": [p.hand_r, Vector3(-0.012, 0.012, -0.022), Vector3(0.3, 0.0, -1.0)], "grip": 0.024, "out": 0.35}, "lag": 0.22}


func _scratch(joint: Node3D, dir: Vector3, db: float) -> Array:
	var s := _skin(joint, dir)
	var how := {"tip": p.arms.tips(true), "grip": "cup", "out": 0.9}
	var out := [{"t": 0.85, "r": _on_skin(joint, dir, how), "arc": 0.02, "look": Vector3(-0.05, 0, 0.1) if joint == p.head else Vector3.ZERO}]
	for i in randi_range(2, 3):
		for y in [-0.032, 0.0]:
			var h := _on_skin(joint, dir, how)
			h["at"] = [joint, s[1] + Vector3(0, y, 0), s[2]]
			out.append({"t": randf_range(0.24, 0.32), "r": h})
	out[1]["begin"] = ["scratch", db]
	return out + [{"t": 0.25, "look": Vector3.ZERO}]


func _wipe_nose(db: float) -> Array:
	var at: Vector3 = p.figure.body.mouth + Vector3(0.012, 0.026, -0.008)
	var how := {"tip": Vector3(0.012, -0.045, -0.02) * p.arms.size, "palm": Vector3(-0.4, -0.5, -0.8), "grip": "cup", "out": 0.7}
	var from := how.duplicate()
	from["at"] = [p.head, at, Vector3.FORWARD]
	var to := how.duplicate()
	to["at"] = [p.head, at + Vector3(0.055, 0.0, 0.02), Vector3.FORWARD]
	return [{"t": 0.7, "r": from, "look": Vector3(-0.12, 0, 0), "hit": ["sniff", db, "mouth"]}, {"t": 0.45, "r": to, "look": Vector3.ZERO}]


func _her_hair() -> Array: # behind the ear with it
	var how := {"tip": p.arms.tips(true), "grip": "cup", "out": 0.6, "palm": Vector3(-0.9, 0, 0.3)}
	var from := how.duplicate()
	from["at"] = [p.head, Vector3(0.075, 0.045, -0.07), Vector3.RIGHT]
	var to := how.duplicate()
	to["at"] = [p.head, Vector3(0.09, 0.02, 0.02), Vector3.RIGHT]
	return [{"t": 0.8, "r": from, "look": Vector3(-0.08, -0.1, 0.05)}, {"t": 0.5, "r": to, "begin": ["cloth", -14.0, "r"]}, {"t": 0.15, "look": Vector3.ZERO}]


func _hitch() -> Array: # the trousers, over that belly
	var out := []
	for up in [0.0, 0.055]:
		var s := {"t": 0.8 if up == 0.0 else 0.4}
		for right in [true, false]:
			var h := _on_skin(p.hips, Vector3(1.0 if right else -1.0, 0.3, -0.35), {"grip": "fist", "out": 1.0})
			h["at"][1] += Vector3(0, up, 0)
			s["r" if right else "l"] = h
		out.append(s)
	out[1]["begin"] = ["cloth", 2.0]
	return out + [{"t": 0.35}]


func _wring() -> Array:
	var s := _skin(p.hips, Vector3(0.0, 0.2, -1.0))
	var hands := func(turn: float, up := 0.0) -> Dictionary:
		var out := {}
		for right in [true, false]:
			var x := 1.0 if right else -1.0
			out["r" if right else "l"] = {"at": [s[0], s[1] + Vector3(0.045 * x, 0.03 + up, -0.03), s[2]], "tip": p.arms.fist(right, 0.014), "grip": 0.014, "palm": Vector3(-0.5 * x, turn * x, 0.8)}
		return out
	var out := [{"t": 0.8, "look": Vector3(-0.35, 0, 0)}]
	out[0].merge(hands.call(0.0))
	for i in 2:
		var a := {"t": 0.6, "begin": ["cloth", -2.0], "go": func(): wrung.emit()}
		a.merge(hands.call(0.9, 0.02))
		var b := {"t": 0.5}
		b.merge(hands.call(-0.2))
		out += [a, b]
	return out + [{"t": 0.3, "look": Vector3.ZERO}]


# --- On a chair -----------------------------------------------------------------

## The table in front of them, if there is one: how high (or -1).
func _desk() -> float:
	var from: Vector3 = p.global_position + p.global_basis.orthonormalized() * Vector3(0, 1.15, -0.42)
	var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 0.75, 0), 1)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	return -1.0 if hit.is_empty() else hit.position.y


func _next_sitting() -> Array:
	if speaking and randf() < 0.6:
		return _gesture()
	var y := _desk()
	var s := {"t": randf_range(6.0, 15.0), "easy": true, "lag": 0.2}
	if y < 0.0: # the hands in the lap
		var far: float = p.hips.position.y * 0.42
		s["r"] = [p.hips, Vector3(0.1, 0.085, -far)]
		s["l"] = [p.hips, Vector3(-0.1, 0.085, -far * 0.9)]
		return [s]
	var me: Transform3D = p.global_transform.orthonormalized()
	var on := func(x: float, z: float) -> Vector3:
		var w := me * Vector3(x, 0, -z)
		return Vector3(w.x, y, w.z)
	var flat := {"palm": Vector3.DOWN, "grip": "cup", "out": 0.7}
	match randi() % 3:
		0: # one on the other
			s["r"] = {"at": on.call(0.03, 0.36), "tip": p.arms.palm(true) + Vector3(-0.012, 0, 0)}
			s["l"] = {"at": on.call(-0.03, 0.35) + Vector3(0, 0.03, 0), "tip": p.arms.palm(false)}
		1: # the chin in the hand
			s["r"] = {"at": [p.head, p.figure.body.mouth + Vector3(0.035, -0.04, 0.02), Vector3(0.4, -1, -0.4)], "tip": p.arms.palm(true), "palm": Vector3(-0.3, 1.0, 0.4), "out": 0.5}
			s["l"] = {"at": on.call(-0.05, 0.33), "tip": p.arms.palm(false)}
			s["lean"] = 0.8
			s["look"] = Vector3(0.05, 0, -0.12)
		_: # apart
			s["r"] = {"at": on.call(0.15, 0.34), "tip": p.arms.palm(true)}
			s["l"] = {"at": on.call(-0.13, 0.36), "tip": p.arms.palm(false)}
	if not s.has("lean"):
		s["lean"] = randf_range(0.1, 0.45)
		s["look"] = Vector3(randf_range(-0.05, 0.05), 0, 0)
	for k in ["r", "l"]:
		if not s[k].has("palm"):
			s[k].merge(flat)
	return [s]


# --- Talking with their hands ---------------------------------------------------
# A hand gets ready, says it on the word that matters, stays there for as long as the thought does,
# and only then goes back. (Kendon's phases; how often and how wide is who they are.)

func _gesture() -> Array:
	if p.in_hand(true) and p.in_hand(false):
		return [{"t": 1.0}]
	var wide: float = {"father": 1.15, "ruth": 0.78, "danny": 0.88}.get(p.look, 0.85)
	var slow: float = {"father": 1.25, "ruth": 1.05, "danny": 0.85}.get(p.look, 0.9)
	if randf() < {"father": 0.25, "ruth": 0.45, "danny": 0.25}.get(p.look, 0.35): # not every word needs a hand
		return [{"t": randf_range(0.8, 2.0)}]
	var right: bool = p.in_hand(true) == null and (p.in_hand(false) != null or randf() < 0.75)
	var keys := ["r" if right else "l"]
	if p.look != "ruth" and randf() < 0.3 and p.in_hand(not right) == null:
		keys = ["r", "l"]
	var x := randf_range(0.36, 0.5) * wide
	var y := randf_range(0.34, 0.5)
	var z := randf_range(0.5, 0.62) * wide
	var shape: Dictionary = [
		{"palm": Vector3(-0.45, 0.85, -0.1), "grip": "open"},   # here it is
		{"palm": Vector3(-1.0, 0.1, 0.1), "grip": "flat"},      # that much, no more
		{"palm": Vector3(-0.3, -0.9, -0.3), "grip": "cup"},     # calm down
	].pick_random()
	if p.look != "father" and randf() < 0.25: # me
		var me := {"at": _skin(p.chest, Vector3(0.2, 0.1, -1.0)), "grip": "flat"}
		return [{"t": 0.6 * slow, keys[0]: me, "easy": true}, {"t": randf_range(0.6, 1.3)}, {"t": 0.9, keys[0]: "free", "easy": true}]
	if is_instance_valid(p.watch) and randf() < (0.35 if p.look == "father" else 0.15): # you
		shape = {"grip": "point", "palm": Vector3(-0.5, -0.8, 0.0), "aim": Vector3(0.0, 0.05, -1.0)}
		x = 0.22
		z = 0.82 * wide
		y = 0.62
	var out := []
	var put := func(t: float, dy: float, dz: float, dx := 0.0) -> Dictionary:
		var s := {"t": t * slow}
		for k in keys:
			var side := 1.0 if k == "r" else -1.0
			var h := shape.duplicate()
			for d in ["palm", "aim"]:
				if h.has(d):
					h[d] = (h[d] as Vector3) * Vector3(side, 1, 1)
			h["front"] = Vector3((x + dx) * side, y + dy, z + dz)
			h["out"] = 0.4
			s[k] = h
		if keys.size() > 1:
			s["lag"] = 0.09
		return s
	out.append(put.call(randf_range(0.55, 0.7), 0.05, -0.05)) # it gets ready
	for i in randi_range(1, 2):
		out.append(put.call(randf_range(0.26, 0.34), -0.07, 0.05, 0.03 * i)) # the word
		out.append({"t": randf_range(0.45, 1.3)})                      # the thought
		if i == 0 and randf() < 0.5:
			out.append(put.call(randf_range(0.4, 0.55), 0.03, 0.0, 0.05))
	return out
