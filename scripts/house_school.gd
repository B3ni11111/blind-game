extends RefCounted
## School, a long way from the house (x 60 to 76): one corridor with lockers, and the storeroom of the
## gym behind the last of them. Uses the house's builders. West is a blank wall, east (x 76) are the
## doors to the yard, with the rain on the glass round them.

const House := preload("res://scripts/house.gd")
const Props := preload("res://scripts/props.gd")
const X0 := 60.0
const X1 := 76.0
const TALL := 3.0
const BELL := Vector3(66.2, 2.5, 1.43)
const LAST_LOCKER := Vector3(70.26, 1.12, -1.06)   # the one Danny knocks on
const DOOR := Vector3(71.0, 0.0, -1.6)             # the storeroom's (0.95 wide)
const DUMMY := Vector3(72.0, 0.0, -5.5)
const BAG := Vector3(74.9, 0.0, -5.72)
const BALL := Vector3(70.95, 0.12, -4.9)

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	_walls()
	_lockers()
	_corridor()
	_way_out()
	_storeroom()
	_his_bag()


func _wall(x0: float, x1: float, z0: float, z1: float, y0 := 0.0, y1 := TALL) -> void:
	h.box(Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0), Vector3(x1 - x0, y1 - y0, z1 - z0), House.SOLID, "SchoolWall")


func _walls() -> void:
	h.paint(House.C_TILE)
	h.box(Vector3(68, -0.05, 0), Vector3(16.4, 0.1, 3.4), House.SOLID, "SchoolFloor")
	h.box(Vector3(72.8, -0.05, -4.05), Vector3(5.6, 0.1, 4.7), House.SOLID, "StoreFloor")
	h.paint(House.C_CEIL)
	h.box(Vector3(68, TALL + 0.05, 0), Vector3(16.4, 0.1, 3.4), House.SOLID, "SchoolCeiling")
	h.box(Vector3(72.8, TALL + 0.05, -4.05), Vector3(5.6, 0.1, 4.7), House.SOLID, "StoreCeiling")
	h.paint(House.C_WALL)
	_wall(X0 - 0.2, DOOR.x, -1.7, -1.5)
	_wall(DOOR.x + 0.95, X1 + 0.2, -1.7, -1.5)
	_wall(DOOR.x, DOOR.x + 0.95, -1.7, -1.5, 2.1)
	_wall(X0 - 0.2, X1 + 0.2, 1.5, 1.7)
	_wall(X0 - 0.2, X0, -1.5, 1.5)
	_wall(70.0, 70.2, -6.2, -1.7)
	_wall(75.4, 75.6, -6.2, -1.7)
	_wall(70.0, 75.6, -6.4, -6.2)
	h.door(DOOR, 0.95, "StoreDoor", 1) # into the storeroom


func _lockers() -> void:
	for bank in 3:
		var x0 := 60.4 + bank * 3.4
		h.paint(House.C_BLUEGREY)
		h.box(Vector3(x0 + 1.62, 0.04, -1.3), Vector3(3.2, 0.08, 0.36), House.SOLID, "LockerPlinth")
		h.box(Vector3(x0 + 1.62, 1.01, -1.29), Vector3(3.24, 1.86, 0.42), House.HOLLOW, "Lockers")
		for i in 9:
			var x := x0 + 0.18 + i * 0.36
			h.paint(House.C_BLUEGREY)
			h.box(Vector3(x, 1.01, -1.073), Vector3(0.332, 1.78, 0.014), House.HOLLOW, "LockerDoor")
			for k in 3: # the slots it breathes through
				h.box(Vector3(x, 1.66 + k * 0.045, -1.064), Vector3(0.17, 0.01, 0.006), House.HOLLOW, "LockerSlot")
			h.paint(House.C_METAL)
			h.box(Vector3(x + 0.12, 1.02, -1.055), Vector3(0.022, 0.11, 0.024), House.SOLID, "LockerHandle")


func _corridor() -> void:
	for x in [62.6, 67.9]: # classrooms
		h.paint(House.C_WHITE)
		h.box(Vector3(x, 1.09, 1.485), Vector3(1.1, 2.18, 0.06), House.SOLID, "ClassFrame")
		h.paint(House.C_WOOD)
		h.box(Vector3(x, 1.04, 1.455), Vector3(0.94, 2.06, 0.05), House.HOLLOW, "ClassDoor")
		h.box(Vector3(x + 0.2, 1.52, 1.424), Vector3(0.24, 0.5, 0.015), House.GLASS, "ClassGlass")
		h.paint(House.C_METAL)
		h.box(Vector3(x - 0.36, 1.0, 1.41), Vector3(0.12, 0.024, 0.03), House.SOLID, "ClassHandle")
	h.paint(House.C_CARDBOARD)
	h.box(Vector3(64.9, 1.55, 1.485), Vector3(2.1, 1.05, 0.03), House.SOLID, "NoticeBoard")
	h.paint(House.C_WHITE)
	var at := [[-0.8, 0.2, 4.0], [-0.48, -0.12, -3.0], [-0.12, 0.17, 1.5], [0.2, -0.2, 7.0], [0.45, 0.2, -5.0], [0.82, 0.1, 2.0], [0.7, -0.28, -8.0]]
	for p in at:
		h.box(Vector3(64.9 + p[0], 1.55 + p[1], 1.466), Vector3(0.21, 0.3, 0.005), House.SOLID, "Notice").rotation_degrees.z = p[2]
	# a bench under the coat hooks, and what somebody forgot there
	h.paint(House.C_WOOD)
	h.box(Vector3(70.6, 0.44, 1.26), Vector3(2.5, 0.05, 0.34), House.SOLID, "BenchSeat")
	for x in [69.55, 70.6, 71.65]:
		for z in [1.14, 1.38]:
			h.box(Vector3(x, 0.21, z), Vector3(0.05, 0.42, 0.05), House.SOLID, "BenchLeg")
	h.box(Vector3(70.6, 1.5, 1.485), Vector3(2.5, 0.11, 0.03), House.SOLID, "HookRail")
	h.paint(House.C_METAL)
	for i in 9:
		h.cyl(Vector3(69.5 + i * 0.275, 1.49, 1.44), 0.01, 0.08, House.SOLID, "Hook").rotation_degrees.x = 80
	h.paint(House.C_FABRIC)
	h.box(Vector3(71.15, 1.14, 1.4), Vector3(0.36, 0.7, 0.1), House.SOLID, "ForgottenCoat")
	for s in [-1, 1]:
		h.box(Vector3(71.15 + s * 0.22, 1.13, 1.4), Vector3(0.1, 0.56, 0.09), House.SOLID, "CoatSleeve").rotation_degrees.z = s * 9.0
	h.paint(House.C_RED)
	h.cyl(Vector3(73.6, 0.75, 1.4), 0.075, 0.46, House.HOLLOW, "Extinguisher")
	h.paint(House.C_BLACK)
	h.cyl(Vector3(73.6, 1.01, 1.4), 0.025, 0.07, House.SOLID, "ExtinguisherNeck")
	h.box(Vector3(73.6, 1.06, 1.36), Vector3(0.03, 0.03, 0.14), House.SOLID, "ExtinguisherLever")
	# the bell: two cups and a hammer
	h.paint(House.C_METAL)
	for s in [-1, 1]:
		h.cyl(BELL + Vector3(s * 0.085, 0.03, 0.0), 0.075, 0.05, House.HOLLOW, "SchoolBell").rotation_degrees.x = 90
	h.box(BELL + Vector3(0, -0.09, 0.03), Vector3(0.12, 0.12, 0.07), House.SOLID, "BellBox")
	h.paint(House.C_WHITE)
	for i in 9:
		h.box(Vector3(60.09, 0.42, -0.5 + i * 0.125), Vector3(0.09, 0.62, 0.07), House.HOLLOW, "Radiator")
	h.cyl(Vector3(60.04, 2.25, 0.0), 0.2, 0.05, House.HOLLOW, "SchoolClock").rotation_degrees.z = 90
	for x in [62.5, 66.5, 70.5, 74.5]:
		h.box(Vector3(x, TALL - 0.03, 0), Vector3(1.25, 0.05, 0.16), House.SOLID, "TubeLight").collision_layer = 0
	# paper, that nobody will pick up before Monday
	for p in [[63.3, -0.4, 20.0], [65.8, 0.75, -35.0], [68.6, -0.7, 70.0], [72.7, 0.6, 12.0]]:
		h.box(Vector3(p[0], 0.004, p[1]), Vector3(0.21, 0.005, 0.3), House.SOLID, "Paper").rotation_degrees.y = p[2]


## Two doors to the yard, and glass beside and above them.
func _way_out() -> void:
	h.paint(House.C_WHITE)
	for k in [1, -1]:
		h.box(Vector3(X1 + 0.1, 0.25, k * 1.25), Vector3(0.12, 0.5, 0.5), House.SOLID, "SideSill")
		h.box(Vector3(X1 + 0.1, 1.32, k * 1.25), Vector3(0.03, 1.56, 0.42), House.GLASS, "SideWindow")
		h.paint(House.C_WHITE)
		h.box(Vector3(X1 + 0.1, 1.05, k * 0.99), Vector3(0.1, 2.1, 0.07), House.SOLID, "DoorPost")
	h.box(Vector3(X1 + 0.1, 2.16, 0), Vector3(0.1, 0.1, 3.0), House.SOLID, "Transom")
	h.box(Vector3(X1 + 0.1, 2.56, 0), Vector3(0.03, 0.66, 2.8), House.GLASS, "TopWindow")
	h.box(Vector3(X1 + 0.1, 2.95, 0), Vector3(0.1, 0.1, 3.0), House.SOLID, "TopRail")
	for k in [1, -1]:
		var label := "SchoolDoorL" if k > 0 else "SchoolDoorR"
		h.door(Vector3.ZERO, 0.95, label, k)
		var pivot: Node3D = h.find_child(label + "Hinge", true, false)
		pivot.reparent(h.group(Vector3(X1 + 0.1, 0, 0.95 * k), 90.0 * k), false)
		h.find_child(label, true, false).set_meta("locked", "door_locked") # (you are not going home yet)
	h.paint(House.C_TILE)
	h.box(Vector3(78.3, -0.09, 0), Vector3(4.2, 0.1, 5.0), House.SOLID, "YardStep")


## Where a school puts what it has no other place for.
func _storeroom() -> void:
	# a rack along the wall, with balls that nobody pumps up
	h.paint(House.C_METAL)
	for z in [-5.9, -4.0]:
		for x in [70.27, 70.57]:
			h.box(Vector3(x, 0.9, z), Vector3(0.04, 1.8, 0.04), House.SOLID, "RackPost")
	for y in [0.3, 0.95, 1.6]:
		h.box(Vector3(70.42, y, -4.95), Vector3(0.36, 0.03, 1.94), House.SOLID, "RackShelf")
	h.paint(House.C_RED)
	for b in [[0.95, -4.25, 0.12], [0.95, -4.55, 0.11], [0.95, -5.3, 0.12], [0.3, -4.4, 0.12], [0.3, -5.6, 0.11], [1.6, -5.0, 0.12]]:
		h.sph(Vector3(70.42, b[0] + 0.015 + b[2], b[1]), b[2], House.HOLLOW, "OldBall")
	# the vaulting horse: a box in five storeys, narrower and narrower
	h.paint(House.C_WOOD)
	for k in 5:
		h.box(Vector3(73.75, 0.1 + k * 0.2, -3.45), Vector3(0.78 - k * 0.075, 0.185, 1.5 - k * 0.05), House.HOLLOW, "VaultBox")
	h.paint(House.C_DARKWOOD)
	h.box(Vector3(73.75, 1.05, -3.45), Vector3(0.44, 0.09, 1.32), House.SOLID, "VaultTop")
	# thick mats
	h.paint(House.C_FABRIC)
	for k in 4:
		h.box(Vector3(74.4 + 0.03 * sin(k * 2.0), 0.11 + k * 0.21, -4.85), Vector3(1.85, 0.2, 1.0), House.SOLID, "GymMat").rotation_degrees.y = [0.0, 2.5, -2.0, 4.0][k]
	# the stands of the high jump, and the bar
	h.paint(House.C_METAL)
	for z in [-2.2, -3.9]:
		h.cyl(Vector3(75.2, 0.02, z), 0.14, 0.04, House.SOLID, "JumpFoot")
		h.cyl(Vector3(75.2, 0.95, z), 0.016, 1.86, House.SOLID, "JumpStand")
	h.cyl(Vector3(75.18, 1.45, -3.05), 0.013, 1.9, House.SOLID, "JumpBar").rotation_degrees.x = 90
	# a climbing rope, hung up out of the way and come down again
	h.paint(House.C_BEIGE)
	h.cyl(Vector3(72.75, 1.95, -4.15), 0.018, 2.1, House.SOLID, "ClimbingRope")
	h.sph(Vector3(72.75, 0.88, -4.15), 0.045, House.SOLID, "RopeKnot")
	h.chair(Vector3(70.7, 0, -2.75), 60.0)
	h.chair(Vector3(74.7, 0, -2.1), 200.0)
	h.paint(House.C_WHITE)
	h.cyl(Vector3(72.8, TALL - 0.09, -3.6), 0.05, 0.18, House.HOLLOW, "DeadBulb").collision_layer = 0


## His school bag, where it landed. There is an apple in it.
func _his_bag() -> void:
	var b := Props.body(h, "SchoolBag", BAG, House.SOLID)
	b.remove_from_group("grabbable")
	b.rotation_degrees = Vector3(0, 24, 0)
	Props.add(b, h, Props.box(Vector3(0.34, 0.4, 0.15)), House.C_BLUEGREY, Vector3(0, 0.2, 0))
	Props.add(b, h, Props.box(Vector3(0.26, 0.2, 0.06)), House.C_BLUEGREY, Vector3(0, 0.13, 0.1))
	Props.add(b, h, Props.box(Vector3(0.35, 0.03, 0.17)), House.C_DARKWOOD, Vector3(0, 0.4, 0))
	for s in [-1, 1]:
		Props.add(b, h, Props.torus(0.12, 0.012), House.C_DARKWOOD, Vector3(s * 0.09, 0.22, -0.08), Vector3(0, 0, 90))
	Props.add(b, h, Props.torus(0.035, 0.008), House.C_DARKWOOD, Vector3(0, 0.43, 0), Vector3(90, 0, 0))
	b.set_meta("tell", "bag")
	h.paint(House.C_RED)
	h.food(h.interactive(h.sph(BAG + Vector3(0.08, 0.47, 0.1), 0.037, House.SOLID, "BagApple")), Color(1.0, 0.16, 0.1))
	var ball := Props.ball(h, "GymBall", BALL - Vector3(0, 0.12, 0))
	ball.remove_from_group("grabbable")
	ball.collision_layer = 0


static func register_rooms(house: Node3D) -> void:
	house.add_room("school", X0, X1 + 0.05, -1.6, 1.6)
	house.add_room("store", 70.1, 75.5, -6.3, -1.6)
	house.add_room("yard", X1 + 0.05, X1 + 16.0, -7.0, 7.0)
	house.link("school", "store", "StoreDoor")
	house.link("school", "yard", "SchoolDoorL")
