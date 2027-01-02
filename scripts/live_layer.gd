extends Control
## Things the player senses in real time (not part of the echo snapshot):
##  - floor vibrations from footsteps (expanding rings of dots on the floor, tinted by who
##    stepped: the bad person's peg red, the friend light green, others white)
##  - what you touch, "seen" by touch: a clean white outline for as long as you touch it.
##    A door you open is outlined while it swings; the TV when you press it. When you stop
##    touching it, it is gone. No colour. (What you have in your hand: you.gd, held.gd.)

const Outline := preload("res://scripts/outline.gd")

const RIPPLE_LIFE := 1.5
const RIPPLE_MAX_RADIUS := 1.1
const RIPPLE_POINTS := 28
const FEEL_RANGE := 8.0

var camera: Camera3D
var _touched: Array = []   # each: {obj, edges (each: [a, b, n1, n2 or null], in its own space), until}

var liquid := {}           # what stands in the glass you carry: {node, y, r, tilt (Vector2), tint}
var _wires: Array = []     # a line you follow with your hand: {pts, until}
var _drops: Array = []     # falling water: {from, to, time, t}
var _chips: Array = []     # splinters of something that broke: {pos, v, floor, t, seed}
var _ripples: Array = [] # each: {pos, t, seed, peg, tint, strength}
var _prints: Array = []  # each: {pos, yaw, t, life, tint, side}
var _time := 0.0


## Fear, on what you feel (as shaders/mind.gdshaderinc does it to the dots). Thought leaves this
## alone: what is under your hands stays where it is.
func shaken(fear: float) -> void:
	var k := floorf(_time * 22.0)
	position = Vector2(fposmod(sin(k * 12.9898) * 43758.5453, 1.0) - 0.5, fposmod(sin(k * 78.233) * 43758.5453, 1.0) - 0.5) * fear * 9.0


## peg = the wooden leg: a tighter, sharper ring with a hard bright point,
## instead of a shoe's wide, soft ring. `strength` < 1 when felt from a sealed room.
func add_ripple(world_pos: Vector3, peg := false, tint := Color.WHITE, strength := 1.0) -> void:
	_ripples.append({"pos": world_pos + Vector3(0, 0.01, 0), "t": 0.0, "seed": randf() * 10.0,
		"peg": peg, "tint": tint, "strength": strength})


## A footprint that stays for a while, in the colour of whoever left it.
const SOLE := [[0.0, 0.1], [-0.022, 0.082], [0.022, 0.082], [0.0, 0.062], [-0.026, -0.015], [0.004, -0.02], [0.03, -0.015], [-0.034, -0.052], [-0.004, -0.058],
	[0.03, -0.055], [-0.03, -0.09], [0.0, -0.098], [0.026, -0.088], [-0.012, -0.124], [0.012, -0.122]]

func add_print(pos: Vector3, yaw: float, tint: Color, seconds: float, right: bool) -> void:
	_prints.append({"pos": pos + Vector3(0, 0.008, 0), "yaw": yaw, "tint": tint, "life": seconds, "t": 0.0, "side": 1.0 if right else -1.0})


func _draw_prints() -> void:
	var cam_pos := camera.global_position
	for f in _prints:
		var far := cam_pos.distance_to(f.pos)
		if far > FEEL_RANGE:
			continue
		var a := pow(1.0 - float(f.t) / float(f.life), 1.3) * pow(1.0 - far / FEEL_RANGE, 0.5)
		var turn := Basis(Vector3.UP, f.yaw)
		for q in SOLE:
			_draw_world_dot(f.pos + turn * Vector3(q[0] * 1.15 * f.side, 0, q[1] * 1.15), clampf(5.2 / maxf(far, 0.8), 1.1, 3.4), a, f.tint)


## A drop of water that falls from `from` to `to`, as long as that takes: the drop on its way down,
## then a small crown and one thin ring where it meets the floor. `hangs`: so long before it lets go (s).
func add_drop(from: Vector3, to: Vector3, hangs := 0.35) -> void:
	_drops.append({"from": from, "to": to, "time": sqrt(maxf(from.y - to.y, 0.02) / 4.9), "t": -hangs})


## One of the many that are a stream: from a bottle, into a glass.
func add_pour(from: Vector3, to: Vector3, tint: Color) -> void:
	_drops.append({"from": from, "to": to, "time": sqrt(maxf(from.y - to.y, 0.001) / 4.9), "t": 0.0, "tint": tint})


## Something breaks at `at`: splinters fly, skip along the floor and lie there for a moment.
func add_chips(at: Vector3, n: Vector3, count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var v := (Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 2.6) + n * randf_range(0.6, 2.8))
		_chips.append({"pos": at + n * 0.03, "v": v, "floor": at.y, "t": randf_range(-0.2, 0.3), "seed": randf()})


## You touch something (a door, the TV, a clock): it shows as an outline for `seconds`.
func touch(obj: Node3D, seconds: float, tint := Color.WHITE, only_top := false) -> void:
	if obj == null:
		return
	for t in _touched:
		if t.obj == obj:
			t.until = maxf(t.until, _time + seconds)
			return
	var edges := _edges_for(obj)
	if only_top: # what a foot feels of it
		var top := -1.0e9
		for e in edges:
			top = maxf(top, maxf(e[0].y, e[1].y))
		edges = edges.filter(func(e): return e[0].y > top - 0.01 and e[1].y > top - 0.01)
	_touched.append({"obj": obj, "edges": edges, "until": _time + seconds, "tint": tint})


## It is not there any more, so there is nothing to feel.
func forget(obj: Node3D) -> void:
	_touched = _touched.filter(func(t): return t.obj != obj)


## A cord, a wire, a rope: this bit of it is under your fingers.
func feel_line(pts: PackedVector3Array, seconds: float, wide := 1.6) -> void:
	_wires.append({"pts": pts, "until": _time + seconds, "wide": wide})


func _edges_for(obj: Node3D) -> Array:
	return Outline.edges(obj)


func _process(delta: float) -> void:
	_time += delta
	for r in _ripples:
		r.t += delta
	_ripples = _ripples.filter(func(r): return r.t < RIPPLE_LIFE)
	for f in _prints:
		f.t += delta
	_prints = _prints.filter(func(f): return f.t < f.life)
	for d in _drops:
		d.t += delta
	_drops = _drops.filter(func(d): return d.t < d.time + 0.55)
	for c in _chips:
		c.t += delta
		c.v.y -= 9.8 * delta
		c.pos += c.v * delta
		if c.pos.y < c.floor + 0.006 and c.v.y < 0.0:
			c.pos.y = c.floor + 0.006
			c.v = Vector3(c.v.x * 0.45, -c.v.y * 0.3 if c.v.y < -0.6 else 0.0, c.v.z * 0.45)
	_chips = _chips.filter(func(c): return c.t < 1.9)
	_wires = _wires.filter(func(w): return w.until > _time)
	_touched = _touched.filter(func(t): return t.until > _time and is_instance_valid(t.obj)) # (drawn when everything is where it is: main.gd, _last)


func _draw() -> void:
	if camera == null:
		return
	_draw_prints()
	_draw_ripples()
	_draw_drops()
	for w in _wires:
		var on_screen := PackedVector2Array()
		for p in w.pts:
			if not camera.is_position_behind(p):
				on_screen.append(camera.unproject_position(p))
		if on_screen.size() > 1:
			draw_polyline(on_screen, Color(1, 1, 1, clampf((w.until - _time) / 1.2, 0.0, 1.0)), w.wide, true)
	for c in _chips: # each a small sharp sliver, turning as it flies
		var px := clampf(4.0 / maxf(camera.global_position.distance_to(c.pos), 0.6), 1.0, 5.0)
		var a: float = c.seed * TAU + (c.t * 14.0 if absf(c.v.y) > 0.01 else 0.0)
		if not camera.is_position_behind(c.pos):
			var s := camera.unproject_position(c.pos)
			var d: Vector2 = Vector2(cos(a), sin(a)) * px * (0.8 + c.seed)
			draw_line(s - d, s + d, Color(0.92, 0.95, 1.0, clampf((1.9 - c.t) / 1.2, 0.0, 1.0)), 1.6, true)
	_draw_held()
	_draw_liquid()


## The surface of what is in the glass in your hand: you feel it lean from side to side.
func _draw_liquid() -> void:
	if liquid.is_empty() or not is_instance_valid(liquid.node):
		return
	var xf: Transform3D = liquid.node.global_transform
	var rim := PackedVector2Array()
	for i in 29:
		var a := TAU * i / 28.0
		var p := Vector3(cos(a) * liquid.r, liquid.y + liquid.r * (cos(a) * liquid.tilt.x + sin(a) * liquid.tilt.y), sin(a) * liquid.r)
		if camera.is_position_behind(xf * p):
			return
		rim.append(camera.unproject_position(xf * p))
	var c: Color = liquid.tint
	draw_colored_polygon(rim.slice(0, 28), Color(c.r, c.g, c.b, 0.2))
	draw_polyline(rim, Color(c.r, c.g, c.b, 0.95), 2.0, true)


func _draw_ripples() -> void:
	var cam_pos := camera.global_position
	for r in _ripples:
		var k: float = r.t / RIPPLE_LIFE
		var dist := cam_pos.distance_to(r.pos)
		if dist > FEEL_RANGE:
			continue
		var near := pow(clampf(1.0 - dist / FEEL_RANGE, 0.0, 1.0), 0.6) * float(r.strength)
		var tint: Color = r.tint
		if r.peg:
			# wooden peg: fast, small, hard ring and a sharp point that lingers
			var kp := minf(k * 1.6, 1.0)
			var strength := (1.0 - kp) * (1.0 - kp) * near
			var radius := 0.03 + kp * RIPPLE_MAX_RADIUS * 0.5
			_draw_world_dot(r.pos, 3.4, (1.0 - k) * near * 1.2, tint)
			for i in RIPPLE_POINTS + 8:
				var a := TAU * float(i) / (RIPPLE_POINTS + 8)
				var p: Vector3 = r.pos + Vector3(cos(a), 0, sin(a)) * radius
				_draw_world_dot(p, 1.5, strength, tint)
		else:
			# shoe: wide, soft, slightly irregular ring
			var strength := (1.0 - k) * (1.0 - k) * near
			var radius := 0.08 + k * RIPPLE_MAX_RADIUS
			_draw_world_dot(r.pos, 3.0, strength, tint)
			for i in RIPPLE_POINTS:
				var a := TAU * float(i) / RIPPLE_POINTS
				var wobble := 1.0 + 0.12 * sin(a * 5.0 + r.seed + _time * 3.0)
				var p: Vector3 = r.pos + Vector3(cos(a), 0, sin(a)) * radius * wobble
				_draw_world_dot(p, 2.0, strength * 0.8, tint)


func _draw_drops() -> void:
	var water := Color(0.72, 0.85, 1.0)
	for d in _drops:
		var near := clampf(1.25 - camera.global_position.distance_to(d.to) / 5.0, 0.0, 1.0)
		var px := clampf(5.0 / maxf(camera.global_position.distance_to(d.to), 0.6), 1.2, 5.0)
		if d.has("tint"):
			if d.t < d.time:
				for k in 3:
					var tt := maxf(d.t - k * 0.012, 0.0)
					_draw_world_dot((d.from as Vector3).lerp(d.to, d.t / d.time) * Vector3(1, 0, 1) + Vector3.UP * (d.from.y - 4.9 * tt * tt), px * (0.8 - k * 0.15), near * (0.9 - k * 0.2), d.tint)
		elif d.t < 0.0: # it swells before it lets go
			_draw_world_dot(d.from, px * (0.4 + 0.6 * (1.0 + d.t / 0.35)), near * 0.8, water)
		elif d.t < d.time:
			for k in 5: # the drop, stretched by its own speed
				var tt := maxf(d.t - k * 0.012, 0.0)
				_draw_world_dot(d.from + Vector3.DOWN * 4.9 * tt * tt, px * (1.0 - k * 0.15), near * (0.95 - k * 0.18), water)
		else:
			var k: float = (d.t - d.time) / 0.55
			for i in 14: # the ring spreading on the floor
				var a: float = TAU * i / 14.0
				_draw_world_dot(d.to + Vector3(cos(a), 0.0, sin(a)) * (0.02 + 0.16 * sqrt(k)), px * 0.4, near * (1.0 - k) * 0.7, water)
			if k < 0.6:
				for i in 6: # the crown thrown up
					var a: float = TAU * i / 6.0 + d.to.x * 9.0
					var u := k / 0.6
					_draw_world_dot(d.to + Vector3(cos(a) * 0.09 * u, 0.28 * u * (1.0 - u), sin(a) * 0.09 * u), px * 0.45, near * (1.0 - u), water)


## What you touch, drawn as a clean white outline: its silhouette and its sharp
## edges, only the side facing you. You are touching it, so you know exactly what it is.
func _draw_held() -> void:
	for t in _touched:
		_draw_outline(t.obj, t.edges, clampf((t.until - _time) / 0.3, 0.0, 1.0), t.tint)


func _draw_outline(obj: Node3D, edges: Array, alpha: float, tint := Color.WHITE) -> void:
	var xf := obj.global_transform
	var cam_pos := camera.global_position
	for e in edges:
		var a: Vector3 = xf * e[0]
		var b: Vector3 = xf * e[1]
		if camera.is_position_behind(a) or camera.is_position_behind(b):
			continue
		var to_cam := cam_pos - (a + b) * 0.5
		var n1: Vector3 = e[2]
		var front1 := (xf.basis * n1).dot(to_cam) > 0.0
		var show := false
		var inside := false # a fold inside the shape: fainter than its outline
		if e[3] == null:
			show = front1
		else:
			var n2: Vector3 = e[3]
			var front2 := (xf.basis * n2).dot(to_cam) > 0.0
			if front1 != front2:
				show = true # silhouette
			elif front1 and n1.dot(n2) < 0.8:
				show = true # a sharp edge on the visible side
				inside = true
		if show:
			draw_line(camera.unproject_position(a), camera.unproject_position(b), Color(tint.r, tint.g, tint.b, (0.34 if inside else 0.85) * alpha), 1.1, true)


func _draw_world_dot(p: Vector3, size: float, alpha: float, tint := Color(0.92, 0.95, 1.0)) -> void:
	if alpha <= 0.01 or camera.is_position_behind(p):
		return
	var s := camera.unproject_position(p)
	draw_circle(s, size, Color(tint.r, tint.g, tint.b, clampf(alpha, 0.0, 1.0)))


static func _sample_surface(mesh: Mesh, count: int) -> PackedVector3Array:
	var faces := mesh.get_faces()
	var out := PackedVector3Array()
	if faces.size() < 3:
		return out
	var areas := PackedFloat32Array()
	var total := 0.0
	for i in range(0, faces.size(), 3):
		var area := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).length() * 0.5
		total += area
		areas.append(total)
	for n in count:
		var pick := randf() * total
		var tri := areas.bsearch(pick)
		tri = mini(tri, areas.size() - 1)
		var a := faces[tri * 3]
		var b := faces[tri * 3 + 1]
		var c := faces[tri * 3 + 2]
		var u := randf()
		var v := randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		out.append(a + (b - a) * u + (c - a) * v)
	return out
