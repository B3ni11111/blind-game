extends RefCounted
## Past the gate: the road you run down at the end (story/rain.gd). A pavement, two lanes, another
## pavement, and houses across the way. All of it is drawn by the rain, and the further off, the
## fainter. You walk in it from x -4 to 26; the school is a long way east of that.

const House := preload("res://scripts/house.gd")
const NEAR := 14.5              # your pavement ends here: the kerb
const LANE_A := 17.05           # the lane by you: it comes from ahead
const LANE_B := 19.95           # the far lane: it comes from behind
const FAR := 21.6               # the other kerb
const FRONT := 23.9             # the fronts of the houses over the road
const NEIGHBOUR := Vector3(18.6, 0.0, 23.9) # their door: somebody there is still up
const PARKED := 6.4             # a car has been left half on your pavement, here (x)

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	_road()
	_near_side()
	for x in [-7.0, 2.5, 11.0, 18.6, 27.0]:
		_house(x, is_equal_approx(x, NEIGHBOUR.x))
	_things()
	_edges_of_it()
	_kerb_stop()


func _road() -> void:
	h.paint(Color(0.34, 0.35, 0.37))
	h.box(Vector3(9.0, -0.052, 20.1), Vector3(46.0, 0.1, 11.6), House.SOLID, "Street")
	h.paint(House.C_TILE)
	h.box(Vector3(9.0, 0.035, NEAR + 0.6), Vector3(46.0, 0.07, 0.14), House.SOLID, "Kerb")
	h.box(Vector3(9.0, 0.035, FAR), Vector3(46.0, 0.07, 0.14), House.SOLID, "Kerb")
	h.paint(House.C_WHITE)
	for i in 23: # the line down the middle
		h.box(Vector3(-12.0 + i * 2.0, 0.002, (LANE_A + LANE_B) / 2.0), Vector3(1.0, 0.004, 0.11), House.SOLID, "RoadLine")
	h.paint(House.C_METAL)
	for x in [3.6, 14.3]: # where the gutter goes down
		h.box(Vector3(x, 0.004, NEAR + 0.85), Vector3(0.5, 0.006, 0.3), House.HOLLOW, "Drain")
	for p in [[Vector3(1.2, 0.001, 15.9), 0.55], [Vector3(9.7, 0.001, 18.6), 0.75], [Vector3(15.4, 0.001, 15.5), 0.4], [Vector3(21.0, 0.001, 21.0), 0.5]]:
		h.cyl(p[0] + Vector3(0, 0.003, 0), p[1], 0.006, House.GLASS, "Puddle")


## East of your gate: other people's walls, and nothing of yours to go back to.
func _near_side() -> void:
	h.paint(House.C_WHITE)
	for i in 36:
		h.box(Vector3(4.6 + i * 0.6, 0.45, 13.4), Vector3(0.1, 0.9, 0.03), House.SOLID, "Picket")
	for y in [0.25, 0.72]:
		h.box(Vector3(15.2, y, 13.43), Vector3(21.4, 0.06, 0.03), House.SOLID, "FenceRail")
	h.paint(House.C_GREEN)
	h.box(Vector3(-9.6, 0.5, 13.55), Vector3(1.8, 1.0, 0.5), House.SOLID, "Hedge")


## A house over the road: its front, two windows, a door, and the slope of its roof.
func _house(x: float, up: bool) -> void:
	h.paint(House.C_BLUEGREY)
	if up: # (a doorway: you will see into it)
		for s in [-1.0, 1.0]:
			h.box(Vector3(x + s * 1.85, 1.55, FRONT + 0.25), Vector3(2.7, 3.1, 0.3), House.SOLID, "FrontWall")
		h.box(Vector3(x, 2.63, FRONT + 0.25), Vector3(1.0, 0.94, 0.3), House.SOLID, "FrontWall")
		h.box(Vector3(x, 0.01, FRONT + 0.9), Vector3(1.0, 0.02, 1.6), House.SOLID, "HallFloor")
		h.box(Vector3(x - 0.55, 1.1, FRONT + 1.0), Vector3(0.08, 2.2, 1.2), House.SOLID, "HallWall")
		h.box(Vector3(x + 0.55, 1.1, FRONT + 1.0), Vector3(0.08, 2.2, 1.2), House.SOLID, "HallWall")
	else:
		h.box(Vector3(x, 1.55, FRONT + 0.25), Vector3(6.4, 3.1, 0.3), House.SOLID, "FrontWall")
	h.paint(House.C_DARKWOOD)
	for s in [-1.0, 1.0]:
		h.box(Vector3(x, 3.55, FRONT + 0.25 + s * 0.75), Vector3(6.8, 0.07, 1.8), House.HOLLOW, "Roof").rotation_degrees.x = s * 32.0
	h.box(Vector3(x + 1.6, 4.05, FRONT + 0.6), Vector3(0.45, 0.8, 0.45), House.SOLID, "Chimney")
	h.paint(House.C_WHITE)
	for wx in [-2.0, 2.0]:
		h.box(Vector3(x + wx, 1.55, FRONT + 0.08), Vector3(1.3, 1.1, 0.04), House.GLASS, "StreetWindow")
		h.box(Vector3(x + wx, 0.97, FRONT + 0.04), Vector3(1.46, 0.07, 0.14), House.SOLID, "Sill")
		h.box(Vector3(x + wx, 1.55, FRONT + 0.05), Vector3(0.05, 1.1, 0.03), House.SOLID, "Bar")
	if up:
		_their_door(x)
	else:
		h.paint(House.C_DARKWOOD)
		h.box(Vector3(x, 1.05, FRONT + 0.07), Vector3(0.96, 2.1, 0.06), House.HOLLOW, "StreetDoor")
		h.paint(House.C_METAL)
		h.sph(Vector3(x + 0.34, 1.0, FRONT - 0.01), 0.04, House.SOLID, "Knob")
	h.paint(House.C_TILE)
	h.box(Vector3(x, 0.035, FRONT - 0.3), Vector3(1.4, 0.07, 0.6), House.SOLID, "Doorstep")
	if up: # a little roof over it, that the rain drums on
		h.paint(House.C_METAL)
		h.box(Vector3(x, 2.4, FRONT - 0.3), Vector3(1.6, 0.05, 0.75), House.HOLLOW, "PorchRoof")
		h.cyl(Vector3(x - 0.78, 1.18, FRONT - 0.62), 0.03, 2.36, House.SOLID, "PorchLeg")


## The one door that opens to you. It swings on its left, inward.
func _their_door(x: float) -> void:
	var leaf: Node3D = h.group(Vector3(x - 0.48, 0, FRONT + 0.12))
	leaf.name = "NeighbourDoor"
	leaf.add_to_group("own_dots")
	h.paint(House.C_WOOD)
	var panel: StaticBody3D = h.box(Vector3(0.48, 1.05, 0), Vector3(0.96, 2.1, 0.06), House.HOLLOW, "Panel", leaf)
	h.paint(House.C_METAL)
	var knob: StaticBody3D = h.sph(Vector3(0.82, 1.0, -0.08), 0.04, House.SOLID, "Knob", leaf)
	for b in [panel, knob]:
		b.set_meta("own", true)
		b.set_meta("layer", b.collision_layer)


func _things() -> void:
	h.paint(House.C_METAL)
	for x in [-1.0, 17.0]: # lamps, all of them out (none where you stop and listen: a post before your face is a black wall)
		h.box(Vector3(x, 1.7, NEAR + 0.3), Vector3(0.1, 3.4, 0.1), House.SOLID, "LampPost")
		h.box(Vector3(x, 3.42, NEAR + 0.5), Vector3(0.14, 0.1, 0.55), House.HOLLOW, "Lamp")
	for p in [Vector3(12.6, 0, 13.8), Vector3(13.2, 0, 13.82), Vector3(14.9, 0, 23.2), Vector3(23.4, 0, 23.15)]:
		h.cyl(p + Vector3(0, 0.5, 0), 0.26, 1.0, House.HOLLOW, "Bin")
		h.cyl(p + Vector3(0, 1.03, 0), 0.29, 0.06, House.HOLLOW, "BinLid")
	_parked(Vector3(PARKED, 0, 14.25), "Parked")        # half over the kerb: you have to go round it
	_parked(Vector3(-6.0, 0, 15.3), "Parked")
	_parked(Vector3(24.6, 0, 22.45), "Parked")


## A car that is going nowhere. It lies along the road.
func _parked(at: Vector3, label: String) -> void:
	h.paint(House.C_BLUEGREY)
	h.box(at + Vector3(0, 0.58, 0), Vector3(3.9, 0.56, 1.6), House.HOLLOW, label + "Body")
	h.box(at + Vector3(0.2, 1.08, 0), Vector3(2.0, 0.48, 1.44), House.HOLLOW, label + "Roof")
	h.paint(House.C_BLACK)
	for x in [-1.3, 1.3]:
		for z in [-0.75, 0.75]:
			h.cyl(at + Vector3(x, 0.3, z), 0.3, 0.2, House.SOLID, label + "Wheel").rotation_degrees.x = 90


## How far you can go. Nothing to see: only something that will not let you past (and that an echo
## goes straight through).
## Nobody of yours steps off the kerb until you say so (story/rain.gd). Off until then.
func _kerb_stop() -> void:
	var g := Node3D.new()
	g.name = "KerbStop"
	h.add_child(g)
	for w in [[Vector3(18.65, 1.0, 15.25), Vector3(18.7, 2.0, 0.1)], # the kerb, past the car left on it
			[Vector3(9.3, 1.0, 20.6), Vector3(0.1, 2.0, 10.8)], # no walking on up the road
			[Vector3(-0.35, 1.0, 18.0), Vector3(19.3, 2.0, 0.1)]]: # nor across it before you get there
		var body := StaticBody3D.new()
		body.position = w[0]
		body.collision_layer = 0
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w[1]
		shape.shape = box
		body.add_child(shape)
		g.add_child(body)


func _edges_of_it() -> void:
	for w in [[Vector3(-10.0, 1.0, 19.0), Vector3(0.2, 2.0, 12.0)], [Vector3(28.0, 1.0, 19.0), Vector3(0.2, 2.0, 12.0)],
			[Vector3(16.0, 1.0, 13.25), Vector3(24.0, 2.0, 0.1)], [Vector3(9.0, 1.0, FRONT + 0.1), Vector3(46.0, 2.0, 0.1)]]:
		var body := StaticBody3D.new()
		body.name = "NoFurther"
		body.position = w[0]
		body.collision_layer = 0b100 # (the player's own: rays and the dots pass it by)
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w[1]
		shape.shape = box
		body.add_child(shape)
		h.add_child(body)
