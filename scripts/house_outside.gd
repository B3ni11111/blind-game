extends RefCounted
## In front of the house: the porch, and the garden you come through once, in the rain.
## The rain draws all of it (shaders/echo_fixed.gdshader, `rain_out`): what faces the sky is hit
## the most, and what is hollow drums. Uses the house's builders. The gate is south (z 13.4), the
## front door north (z 3.1). The house's own floor and roof reach out to z 5.4: that is the porch.

const House := preload("res://scripts/house.gd")
const GATE := Vector3(-2.0, 0.0, 13.4)
const SWING := Vector3(-5.2, 2.45, 9.2)   # where it hangs from
const ROPE := 1.97
const PUDDLE := Vector3(-0.95, 0.0, 8.35)
const BLOCK := Vector3(1.5, 0.0, 7.0)

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	h.paint(House.C_GREEN)
	h.box(Vector3(-2.3, -0.05, 9.95), Vector3(13.4, 0.1, 9.1), House.SOLID, "Ground")
	for x in [-8.9, 4.35]:
		h.box(Vector3(x, 0.55, 9.4), Vector3(0.5, 1.1, 8.0), House.SOLID, "Hedge")
	h.paint(House.C_TILE)
	for i in 9: # stepping stones to the door
		h.box(Vector3(-2.0 + 0.12 * sin(i * 2.4), 0.006, 12.9 - i * 0.86), Vector3(0.78, 0.012, 0.52), House.SOLID, "PathStone")
	# puddles, where the ground gives
	for p in [[PUDDLE, 0.62], [Vector3(-3.3, 0, 11.4), 0.34], [Vector3(0.9, 0, 10.6), 0.42]]:
		h.cyl(p[0] + Vector3(0, 0.004, 0), p[1], 0.006, House.GLASS, "Puddle")
	# where he chops the wood: a block, and what is left of an apple tree
	h.paint(House.C_WOOD)
	h.cyl(BLOCK + Vector3(0, 0.21, 0), 0.23, 0.42, House.SOLID, "ChoppingBlock")
	for i in 5:
		h.cyl(Vector3(2.75 + 0.02 * (i % 2), 0.1 + 0.17 * (i / 3), 6.3 + 0.2 * (i % 3) + 0.1 * (i / 3)), 0.095, 1.5 - 0.12 * i, House.SOLID, "AppleTrunk").rotation_degrees.z = 90
	h.cyl(Vector3(3.3, 0.14, 8.3), 0.16, 0.28, House.SOLID, "AppleStump")
	_fence()
	_tree()
	_car()
	_kennel()
	_washing()
	_beds()
	# the roof's edge: a gutter, and the pipe it empties through
	h.paint(House.C_METAL)
	h.cyl(Vector3(0.0, 2.52, 5.46), 0.06, 8.6, House.HOLLOW, "Gutter").rotation_degrees.z = 90
	h.cyl(Vector3(-4.25, 1.28, 5.46), 0.045, 2.5, House.HOLLOW, "Downpipe")
	for x in [-3.6, 3.6]:
		h.box(Vector3(x, 1.27, 5.25), Vector3(0.12, 2.54, 0.12), House.SOLID, "PorchPost")


func _fence() -> void:
	h.paint(House.C_WHITE)
	for part in [[-8.65, -2.62], [-1.38, 4.1]]:
		var w: float = part[1] - part[0]
		for y in [0.3, 0.78]:
			h.box(Vector3((part[0] + part[1]) / 2.0, y, 13.42), Vector3(w, 0.06, 0.03), House.SOLID, "FenceRail")
		for i in int(w / 0.24):
			h.box(Vector3(part[0] + 0.12 + i * 0.24, 0.5, 13.39), Vector3(0.075, 1.0, 0.02), House.SOLID, "Picket")
	for x in [-2.6, -1.4]:
		h.box(Vector3(x, 0.62, 13.4), Vector3(0.12, 1.24, 0.12), House.SOLID, "GatePost")
		h.sph(Vector3(x, 1.3, 13.4), 0.07, House.SOLID, "GatePostTop")
	_gate("GateOpen", 98.0)  # it stands open...
	_gate("GateShut", 0.0)   # ...except on the night you leave by it (story/rain.gd)
	var stop := StaticBody3D.new() # (nobody squeezes between its bars)
	stop.name = "GateStop"
	stop.position = Vector3(-2.0, 0.6, 13.34)
	stop.collision_layer = 0
	stop.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.2, 0.06)
	shape.shape = box
	stop.add_child(shape)
	h.add_child(stop)
	h.paint(House.C_METAL)
	h.cyl(Vector3(-0.95, 0.5, 13.0), 0.03, 1.0, House.SOLID, "LetterboxPost")
	h.box(Vector3(-0.95, 1.1, 13.0), Vector3(0.2, 0.22, 0.38), House.HOLLOW, "Letterbox")


## One leaf of your gate, hung on its left post: dots of its own, so it can be there or not.
func _gate(label: String, yaw: float) -> void:
	var gate: Node3D = h.group(Vector3(-2.52, 0, 13.32), yaw)
	gate.name = label
	gate.add_to_group("own_dots")
	var parts: Array[StaticBody3D] = []
	for y in [0.25, 0.85]:
		parts.append(h.box(Vector3(0.5, y, 0), Vector3(1.0, 0.05, 0.03), House.SOLID, "GateRail", gate))
	for i in 5:
		parts.append(h.box(Vector3(0.06 + i * 0.22, 0.55, 0), Vector3(0.06, 0.9, 0.02), House.SOLID, "GateBar", gate))
	for b in parts:
		b.set_meta("own", true)
		b.set_meta("layer", b.collision_layer)
	if label == "GateShut":
		gate.visible = false
		for b in parts:
			b.collision_layer = 0


## A bare tree, and a child's swing on its lowest branch.
func _tree() -> void:
	h.paint(House.C_DARKWOOD)
	h.cyl(Vector3(-6.5, 1.4, 9.2), 0.17, 2.8, House.SOLID, "TreeTrunk")
	# from where, which way (degrees round, degrees up), how long, how thick
	for b in [[2.5, 0.0, 2.0, 2.3, 0.07], [2.7, 150.0, 38.0, 1.6, 0.06], [2.75, 80.0, 48.0, 1.5, 0.055], [2.75, 250.0, 42.0, 1.7, 0.055], [2.8, 20.0, 66.0, 1.4, 0.05]]:
		var dir := Vector3(cos(deg_to_rad(b[1])) * cos(deg_to_rad(b[2])), sin(deg_to_rad(b[2])), sin(deg_to_rad(b[1])) * cos(deg_to_rad(b[2])))
		var at := Vector3(-6.5, b[0], 9.2)
		_stick(at, at + dir * b[3], b[4], "Branch")
		for k in 3: # twigs
			var from: Vector3 = at + dir * b[3] * (0.5 + 0.22 * k)
			_stick(from, from + (dir + Vector3(sin(k * 2.1 + b[1]), 0.6, cos(k * 3.3 + b[1])) * 0.8).normalized() * 0.55, 0.016, "Twig")
	var hang := Node3D.new()
	hang.name = "Swing"
	hang.position = SWING
	h.add_child(hang)
	for x in [-0.22, 0.22]:
		h.interactive(h.cyl(Vector3(x, -ROPE / 2.0, 0), 0.012, ROPE, House.SOLID, "SwingRope", hang))
	h.interactive(h.box(Vector3(0, -ROPE, 0), Vector3(0.52, 0.03, 0.2), House.SOLID, "SwingSeat", hang))
	for part in hang.get_children(): # (you can walk through it: it would only push you about)
		part.collision_layer = 0


func _stick(a: Vector3, b: Vector3, r: float, label: String) -> void:
	var c: Node3D = h.cyl((a + b) / 2.0, r, a.distance_to(b), House.SOLID, label)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	c.basis = Basis(x, y, x.cross(y))


func _car() -> void:
	h.paint(House.C_BLUEGREY)
	h.box(Vector3(2.5, 0.58, 9.6), Vector3(1.7, 0.56, 4.1), House.HOLLOW, "CarBody")
	h.box(Vector3(2.5, 1.1, 9.8), Vector3(1.48, 0.5, 2.1), House.HOLLOW, "CarRoof")
	h.paint(House.C_BLACK)
	for x in [1.72, 3.28]:
		for z in [8.35, 10.9]:
			h.cyl(Vector3(x, 0.32, z), 0.32, 0.2, House.SOLID, "CarWheel").rotation_degrees.z = 90


## Sheets that somebody forgot to take in. In the rain they drum.
func _washing() -> void:
	h.paint(House.C_METAL)
	for x in [-8.3, -5.5]:
		h.cyl(Vector3(x, 1.0, 6.5), 0.03, 2.0, House.SOLID, "LinePost")
	h.cyl(Vector3(-6.9, 1.96, 6.5), 0.006, 2.8, House.SOLID, "WashingLine").rotation_degrees.z = 90
	h.paint(House.C_WHITE)
	for s in [[-7.65, 1.0, 1.35], [-6.6, 0.75, 1.2], [-5.9, 0.34, 0.6]]:
		h.box(Vector3(s[0], 1.95 - s[2] / 2.0, 6.5), Vector3(s[1], s[2], 0.012), House.HOLLOW, "Sheet")


## Under the dining room's window: a bed with beans on sticks, gone wild. And what the roof empties into.
func _beds() -> void:
	h.paint(House.C_DARKWOOD)
	h.box(Vector3(-6.6, 0.11, 4.0), Vector3(2.9, 0.22, 0.9), House.SOLID, "GardenBed")
	h.paint(House.C_WOOD)
	for i in 6:
		var x := -7.8 + i * 0.48
		var top := Vector3(x + 0.02 * (i % 3), 1.5, 4.0)
		_stick(Vector3(x - 0.1, 0.2, 3.72), top, 0.011, "BeanStick")
		_stick(Vector3(x + 0.1, 0.2, 4.28), top, 0.011, "BeanStick")
	h.cyl(Vector3(-4.62, 0.4, 5.86), 0.28, 0.8, House.HOLLOW, "RainBarrel")


## Somebody had a dog here once.
func _kennel() -> void:
	h.paint(House.C_WOOD)
	h.box(Vector3(-7.7, 0.32, 12.1), Vector3(0.8, 0.64, 0.9), House.HOLLOW, "Kennel")
	for s in [-1, 1]:
		h.box(Vector3(-7.7 + s * 0.24, 0.76, 12.1), Vector3(0.62, 0.03, 1.0), House.HOLLOW, "KennelRoof").rotation_degrees.z = -38.0 * s
	h.paint(House.C_METAL)
	for i in 16: # and its chain, which leads to nothing
		h.sph(Vector3(-7.2 + i * 0.2, 0.02, 11.9 - 0.25 * sin(i * 0.5)), 0.018, House.SOLID, "ChainLink")
