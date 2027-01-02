extends Node3D
## A wardrobe one can really get into: a hollow carcass, a rail with coats, and two leaves that swing.
## Its front is at +z of this node. The carcass is the body with the name ("Wardrobe", "GuestWardrobe"):
## it is what you hide in, what is knocked on, and what makes the sound.

const PLANK := 0.025
const WIDE := 85.0          # how far the leaves open (degrees; further, and they are in the wall beside it)

var carcass: StaticBody3D
var leaves: Array[StaticBody3D] = []
var _turn: Tween


static func put(h: Node3D, label: String, centre: Vector3, size: Vector3, yaw: float, coats: Array) -> Node3D:
	var w: Node3D = load("res://scripts/wardrobe.gd").new()
	w.position = centre
	w.rotation_degrees.y = yaw
	h.add_child(w)
	w._build(h, label, size, coats)
	return w


func _build(h: Node3D, label: String, size: Vector3, coats: Array) -> void:
	var half := size * 0.5
	var t := PLANK
	var deep := size.z - t                 # (the leaves are the rest of it)
	carcass = h._body(Vector3.ZERO, h.HOLLOW, label, self)
	h.paint(h.C_WOOD)
	for p in [
		[Vector3(0, 0, -half.z + t * 0.5), Vector3(size.x, size.y, t)],
		[Vector3(-half.x + t * 0.5, 0, -t * 0.5), Vector3(t, size.y, deep)],
		[Vector3(half.x - t * 0.5, 0, -t * 0.5), Vector3(t, size.y, deep)],
		[Vector3(0, half.y - t * 0.5, -t * 0.5), Vector3(size.x, t, deep)],
		[Vector3(0, -half.y + t * 0.5, -t * 0.5), Vector3(size.x, t, deep)],
		[Vector3(0, half.y - 0.27, -t), Vector3(size.x - 2 * t, 0.02, deep - 0.06)], # a shelf for hats
	]:
		_part(h, p[0], p[1])
	h.paint(h.C_METAL)
	_part(h, Vector3(0, half.y - 0.34, -t), Vector3(size.x - 2 * t, 0.022, 0.022))
	# the coats hang at both ends: in the middle there is room for a child
	for i in coats.size():
		h.paint(coats[i])
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (half.x - t - 0.05 - 0.075 * floorf(i / 2.0))
		var long := 0.95 - 0.13 * (i % 3)
		_part(h, Vector3(x, half.y - 0.37 - long * 0.5, -t), Vector3(0.05, long, deep * 0.72))
	for side in [-1, 1]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * half.x, 0, half.z - t * 0.5)
		add_child(hinge)
		h.paint(h.C_WOOD)
		var wide := half.x - 0.003
		var leaf: StaticBody3D = h.box(Vector3(-side * wide * 0.5, 0, 0), Vector3(wide, size.y - 0.01, t), h.HOLLOW, label + "Leaf", hinge)
		h.paint(h.C_METAL)
		var knob := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.016
		ball.height = 0.032
		ball.radial_segments = 40
		ball.rings = 20
		knob.mesh = ball
		knob.material_override = h._mat_for(h.SOLID)
		knob.position = Vector3(-side * (wide * 0.5 - 0.05), 0.02, t * 0.5 + 0.014)
		leaf.add_child(knob)
		leaf.set_meta("leaf", true)
		leaf.set_meta("hide_ref", carcass)
		leaf.add_to_group("interactive")
		leaves.append(leaf)


func _part(h: Node3D, at: Vector3, size: Vector3) -> void:
	var s := BoxShape3D.new()
	s.size = size
	var m := BoxMesh.new()
	m.size = size
	var n := carcass.get_child_count()
	h._finish(carcass, s, m, h.HOLLOW)
	for i in range(n, carcass.get_child_count()):
		(carcass.get_child(i) as Node3D).position = at


## Both leaves, open or shut. While they move they push nobody: you are on your way through them.
func swing(open: bool, seconds := 0.45) -> void:
	if _turn:
		_turn.kill()
	_turn = create_tween().set_parallel()
	for i in leaves.size():
		leaves[i].collision_layer = 0
		var side := -1.0 if i == 0 else 1.0
		var to := side * WIDE if open else 0.0
		# (one hand for each: the second leaf comes a moment after the first)
		_turn.tween_property(leaves[i].get_parent(), "rotation_degrees:y", to, seconds).set_delay(0.07 * i) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	_turn.chain().tween_callback(func():
		for l in leaves:
			l.collision_layer = 1)


## You are in it: its front is slats, you look (and hear) out between them.
func look_out(on: bool) -> void:
	for l in leaves:
		for occ in l.find_children("*", "MeshInstance3D", true, false):
			if occ.get_parent() is MeshInstance3D: # (the black in front of what is behind it: scanner.gd)
				occ.visible = not on


func rids() -> Array[RID]:
	var out: Array[RID] = [carcass.get_rid()]
	for l in leaves:
		out.append(l.get_rid())
	return out
