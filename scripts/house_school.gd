extends RefCounted
## School, a long way from the house (x 60 to 76): one corridor with lockers, a classroom on its south
## side (x 60 to 68.4, z 1.7 to 7.7), and the storeroom of the gym behind the last of the lockers. Uses
## the house's builders. West is a blank wall, east (x 76) are the doors to the yard, with the rain on
## the glass round them.

const House := preload("res://scripts/house.gd")
const Props := preload("res://scripts/props.gd")
const X0 := 60.0
const X1 := 76.0
const TALL := 3.0
const BELL := Vector3(66.2, 2.5, 1.43)
const HIGH := 5.8                                  # the stairhall: two floors of it
const CLASS_DOOR := Vector3(62.13, 0.0, 1.6)       # yours (0.95 wide)
const ROUND := [Vector3(58.95, 0, -2.6), Vector3(59.45, 0, -0.85)] # from the stairs, round the corner
const LAST_LOCKER := Vector3(70.26, 1.12, -1.06)   # the one Danny knocks on
const DOOR := Vector3(71.0, 0.0, -1.6)             # the storeroom's (0.95 wide)
const DUMMY := Vector3(72.0, 0.0, -5.5)
const BAG := Vector3(74.9, 0.0, -5.72)
const APPLE := Vector3(0.08, 0.47, 0.1)            # on top of it (from the bag)
const BALL := Vector3(70.42, 0.965, -4.25)         # on the rack, with the others
const BOARD := Vector3(60.07, 1.62, 4.6)           # the middle of the blackboard, which everybody faces
const GUM := Vector3(64.32, 0.69, 4.58)            # under the empty desk in front of yours, since September
const ROWS := [62.75, 64.25, 65.75]                # the desks (x), from the board to the back
const AISLES := [3.0, 4.6, 6.2]                    # (z), from the corridor to the windows
const FOUNTAIN := Vector3(74.7, 0.45, 1.34)
const BEHIND := 0.58                               # from a desk to whoever sits at it
const YOURS := Vector3(66.33, 0.05, 4.6)
const VENT := Vector3(65.4, 2.32, 7.78)            # the little window at the top
const COFFEE := Vector3(61.36, 0.78, 5.72)
const ORANGE := Vector3(63.2, 0.56, 5.86)          # under a desk, where nobody can see it

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	_walls()
	_stairhall()
	_lockers()
	_corridor()
	_way_out()
	_storeroom()
	_his_bag()
	_classroom()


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
	_wall(X0, CLASS_DOOR.x, 1.5, 1.7)
	_wall(CLASS_DOOR.x + 0.95, X1 + 0.2, 1.5, 1.7)
	_wall(CLASS_DOOR.x, CLASS_DOOR.x + 0.95, 1.5, 1.7, 2.1)
	_wall(70.0, 70.2, -6.2, -1.7)
	_wall(75.4, 75.6, -6.2, -1.7)
	_wall(70.0, 75.6, -6.4, -6.2)
	h.door(DOOR, 0.95, "StoreDoor", 1) # into the storeroom
	h.door(CLASS_DOOR, 0.95, "ClassDoor", 1)
	h.box(Vector3(0.2, 0.48, 0), Vector3(0.24, 0.5, 0.056), House.GLASS, "ClassGlass", h.find_child("ClassDoor", true, false))


## Where the corridor goes round the corner: two doors that are always held open, the stairs up to the
## big ones, and the glass case with everything this school has ever won. Whoever comes, comes from here.
func _stairhall() -> void:
	var w := 54.6
	var e := X0 - 0.2
	h.paint(House.C_TILE)
	h.box(Vector3((w + e) / 2.0, -0.05, -2.5), Vector3(e - w, 0.1, 8.4), House.SOLID, "HallFloor")
	h.paint(House.C_CEIL)
	h.box(Vector3((w + e) / 2.0, HIGH + 0.05, -2.5), Vector3(e - w, 0.1, 8.4), House.SOLID, "HallCeiling")
	h.paint(House.C_WALL)
	_wall(w - 0.2, w, -6.7, 1.7, 0.0, HIGH)
	_wall(w, e, -6.7, -6.5, 0.0, HIGH)
	_wall(w, e, 1.5, 1.7, 0.0, HIGH)
	_wall(e, X0, -6.7, -1.45, 0.0, HIGH)
	_wall(e, X0, 1.45, 1.7, 0.0, HIGH)
	_wall(e, X0, -1.45, 1.45, 2.42, HIGH)
	# the doors: one back against the corner, the other along the wall
	h.paint(House.C_WHITE)
	for k in [1, -1]:
		h.box(Vector3(X0 - 0.1, 1.21, k * 1.43), Vector3(0.24, 2.42, 0.05), House.SOLID, "HallPost")
	for d in [[Vector3(59.05, 1.2, 1.46), 0.0], [Vector3(59.76, 1.2, -2.2), 90.0]]:
		var g: Node3D = h.group(d[0], d[1])
		h.paint(House.C_WOOD)
		for x in [-0.6, 0.6]:
			h.box(Vector3(x, 0, 0), Vector3(0.14, 2.3, 0.045), House.HOLLOW, "HallDoor", g)
		h.box(Vector3(0, -0.72, 0), Vector3(1.06, 0.86, 0.045), House.HOLLOW, "HallDoor", g)
		h.box(Vector3(0, 1.06, 0), Vector3(1.06, 0.18, 0.045), House.HOLLOW, "HallDoor", g)
		h.box(Vector3(0, 0.34, 0), Vector3(1.06, 1.26, 0.012), House.GLASS, "HallDoorGlass", g)
		h.paint(House.C_METAL)
		h.cyl(Vector3(0.0, -0.18, -0.05), 0.014, 1.0, House.SOLID, "HallDoorBar", g).rotation_degrees.z = 90
	# up to the landing, round, and up again
	h.paint(House.C_TILE)
	for i in 9:
		h.box(Vector3(55.32, (i + 1) * 0.0833, 0.45 - i * 0.29), Vector3(1.44, (i + 1) * 0.1667, 0.29), House.SOLID, "SchoolStep")
	h.box(Vector3(56.12, 1.41, -2.95), Vector3(3.04, 0.18, 1.62), House.SOLID, "SchoolLanding")
	for i in 9:
		h.box(Vector3(56.92, 1.58 + i * 0.1667, -2.0 + i * 0.29), Vector3(1.44, 0.1667, 0.31), House.SOLID, "SchoolStep")
	h.box(Vector3(56.12, 2.91, 1.02), Vector3(3.04, 0.18, 0.96), House.SOLID, "SchoolUpstairs")
	for x in [56.1, 57.6]:
		h.box(Vector3(x, 0.66, -3.7), Vector3(0.12, 1.32, 0.12), House.SOLID, "LandingPost")
	h.paint(House.C_WOOD)
	h.box(Vector3(55.4, 4.02, 1.46), Vector3(0.94, 2.04, 0.06), House.HOLLOW, "UpstairsDoor")
	h.paint(House.C_METAL)
	for r in [[Vector3(56.08, 1.62, -0.72), Vector3(0.05, 0.05, 2.98), -29.9], [Vector3(57.6, 3.18, -0.86), Vector3(0.05, 0.05, 2.98), 29.9]]:
		h.box(r[0], r[1], House.SOLID, "SchoolRail").rotation_degrees.x = r[2] * -1.0
	for i in 5:
		h.cyl(Vector3(56.08, 0.62 + i * 0.32, 0.36 - i * 0.56), 0.014, 0.86, House.SOLID, "SchoolBaluster")
		h.cyl(Vector3(57.6, 2.14 + i * 0.32, -1.94 + i * 0.56), 0.014, 0.86, House.SOLID, "SchoolBaluster")
	h.box(Vector3(57.6, 2.42, -2.95), Vector3(0.05, 0.05, 1.6), House.SOLID, "SchoolRail")
	h.box(Vector3(56.12, 2.42, -3.72), Vector3(3.0, 0.05, 0.05), House.SOLID, "SchoolRail")
	for i in 6:
		h.cyl(Vector3(54.9 + i * 0.52, 1.96, -3.72), 0.014, 0.92, House.SOLID, "SchoolBaluster")
	# what they have won: four cups and a ball that somebody has written on
	h.paint(House.C_DARKWOOD)
	h.box(Vector3(58.1, 0.42, -6.26), Vector3(2.3, 0.84, 0.44), House.HOLLOW, "CupCase")
	h.box(Vector3(58.1, 2.02, -6.26), Vector3(2.3, 0.05, 0.44), House.SOLID, "CupCaseTop")
	for x in [56.98, 59.22]:
		h.box(Vector3(x, 1.42, -6.26), Vector3(0.05, 1.16, 0.44), House.SOLID, "CupCaseSide")
	h.box(Vector3(58.1, 1.42, -6.045), Vector3(2.19, 1.16, 0.008), House.GLASS, "CupCaseGlass")
	h.box(Vector3(58.1, 1.4, -6.3), Vector3(2.19, 0.02, 0.32), House.GLASS, "CupShelf")
	h.paint(House.C_METAL)
	for c in [[57.3, 0.84, 1.0], [57.85, 0.84, 1.35], [58.9, 0.84, 0.9], [57.5, 1.41, 0.85], [58.6, 1.41, 1.1]]:
		var at := Vector3(c[0], c[1], -6.3)
		var s: float = c[2]
		h.cyl(at + Vector3(0, 0.02 * s, 0), 0.05 * s, 0.04 * s, House.SOLID, "CupFoot")
		h.cyl(at + Vector3(0, 0.08 * s, 0), 0.012 * s, 0.1 * s, House.SOLID, "CupStem")
		h.cyl(at + Vector3(0, 0.2 * s, 0), 0.06 * s, 0.15 * s, House.HOLLOW, "Cup")
		for k in [-1, 1]:
			h.box(at + Vector3(k * 0.085 * s, 0.2 * s, 0), Vector3(0.012, 0.09 * s, 0.012), House.SOLID, "CupEar")
	h.paint(House.C_RED)
	h.sph(Vector3(58.35, 0.955, -6.3), 0.11, House.HOLLOW, "SignedBall")
	# the heating, a bench beside it, and a rubber plant that has seen all of them leave
	h.paint(House.C_WHITE)
	for i in 12:
		h.box(Vector3(57.95 + i * 0.09, 0.42, 1.44), Vector3(0.07, 0.62, 0.09), House.HOLLOW, "Radiator")
	h.paint(House.C_CARDBOARD)
	h.cyl(Vector3(54.98, 0.2, -6.1), 0.2, 0.4, House.HOLLOW, "PlantPot")
	h.paint(House.C_GREEN)
	h.cyl(Vector3(54.98, 0.95, -6.1), 0.018, 1.1, House.SOLID, "PlantStem")
	for i in 11:
		var leaf: Node3D = h.group(Vector3(54.98, 0.62 + i * 0.088, -6.1), i * 137.5)
		h.box(Vector3(0, 0.05, -0.14), Vector3(0.1, 0.008, 0.24), House.SOLID, "PlantLeaf", leaf).rotation_degrees.x = 24.0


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
	for x in [CLASS_DOOR.x + 0.475, 67.9]: # classrooms: yours, and the one that is always locked
		h.paint(House.C_WHITE)
		for k in [-1, 1]:
			h.box(Vector3(x + k * 0.515, 1.09, 1.485), Vector3(0.08, 2.18, 0.06), House.SOLID, "ClassFrame")
		h.box(Vector3(x, 2.14, 1.485), Vector3(1.1, 0.08, 0.06), House.SOLID, "ClassFrame")
	h.paint(House.C_WOOD)
	h.box(Vector3(67.9, 1.04, 1.475), Vector3(0.94, 2.06, 0.05), House.HOLLOW, "OtherClassDoor")
	h.box(Vector3(68.1, 1.52, 1.446), Vector3(0.24, 0.5, 0.015), House.GLASS, "OtherClassGlass")
	h.paint(House.C_METAL)
	h.box(Vector3(67.54, 1.0, 1.43), Vector3(0.12, 0.024, 0.03), House.SOLID, "OtherClassHandle")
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
	h.cyl(Vector3(60.04, 2.7, 0.0), 0.2, 0.05, House.HOLLOW, "SchoolClock").rotation_degrees.z = 90
	for x in [62.5, 66.5, 70.5, 74.5]:
		h.box(Vector3(x, TALL - 0.03, 0), Vector3(1.25, 0.05, 0.16), House.SOLID, "TubeLight").collision_layer = 0
	# a fountain that never quite shuts
	h.box(FOUNTAIN, Vector3(0.42, 0.9, 0.3), House.HOLLOW, "Fountain")
	h.box(FOUNTAIN + Vector3(0, 0.465, 0), Vector3(0.46, 0.03, 0.34), House.SOLID, "FountainBasin")
	h.paint(House.C_METAL)
	h.cyl(FOUNTAIN + Vector3(0, 0.52, 0.08), 0.012, 0.09, House.SOLID, "FountainTap")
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
	for b in [[0.95, -4.55, 0.11], [0.95, -5.3, 0.12], [0.3, -4.4, 0.12], [0.3, -5.6, 0.11], [1.6, -5.0, 0.12]]:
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
	h.interactive(h.sph(BAG + APPLE, 0.037, House.SOLID, "BagApple")) # (a whole one: it keeps to itself)
	h.paint(House.C_WHITE)
	h.interactive(h.box(Vector3(64, -30, 4), Vector3(0.09, 0.012, 0.065), House.SOLID, "DannysNote")) # (school/lesson.gd)
	h.paint(House.C_WOOD)
	h.interactive(h.box(Vector3(65.95, 0.7185, 4.08), Vector3(0.007, 0.007, 0.15), House.SOLID, "DannysPencil")) # (on his desk)
	var ball := Props.ball(h, "GymBall", BALL)
	ball.remove_from_group("grabbable")
	ball.collision_layer = 0


## Nine desks, a blackboard, the rain on two long windows, and paper bats: this week it is bats.
func _classroom() -> void:
	h.paint(House.C_TILE)
	h.box(Vector3(64.2, -0.05, 4.75), Vector3(8.8, 0.1, 6.2), House.SOLID, "ClassFloor")
	h.paint(House.C_CEIL)
	h.box(Vector3(64.2, TALL + 0.05, 4.75), Vector3(8.8, 0.1, 6.2), House.SOLID, "ClassCeiling")
	h.paint(House.C_WALL)
	_wall(59.8, 60.0, 1.7, 7.9)
	_wall(68.4, 68.6, 1.7, 7.9)
	_wall(60.0, 68.4, 7.7, 7.9, 0.0, 0.95)
	_wall(60.0, 68.4, 7.7, 7.9, 2.58, TALL)
	for x in [[60.0, 61.0], [63.4, 64.2], [66.6, 68.4]]:
		_wall(x[0], x[1], 7.7, 7.9, 0.95, 2.58)
	h.box(Vector3(62.2, 1.765, 7.8), Vector3(2.4, 1.63, 0.03), House.GLASS, "ClassLeftWindow")
	h.box(Vector3(65.4, 1.5, 7.8), Vector3(2.4, 1.1, 0.03), House.GLASS, "ClassRightWindow")
	h.paint(House.C_WHITE)
	h.box(Vector3(65.4, 2.08, 7.8), Vector3(2.4, 0.06, 0.07), House.SOLID, "ClassTransom")
	h.box(Vector3(62.2, 1.765, 7.8), Vector3(0.05, 1.63, 0.06), House.SOLID, "ClassMullion")
	h.box(Vector3(65.4, 1.5, 7.8), Vector3(0.05, 1.1, 0.06), House.SOLID, "ClassMullion")
	h.box(Vector3(63.8, 0.96, 7.62), Vector3(5.9, 0.04, 0.2), House.SOLID, "ClassSill")
	var vent: Node3D = h.group(Vector3(VENT.x, 2.12, VENT.z))
	vent.name = "ClassVent"
	h.box(Vector3(0, 0.22, 0), Vector3(2.32, 0.42, 0.025), House.GLASS, "VentPane", vent)
	# the blackboard, and what is under it
	h.paint(House.C_DARKWOOD)
	h.box(Vector3(60.03, BOARD.y, BOARD.z), Vector3(0.06, 1.3, 3.6), House.SOLID, "Blackboard")
	h.paint(House.C_WOOD)
	h.box(Vector3(60.1, 0.94, BOARD.z), Vector3(0.12, 0.03, 3.6), House.SOLID, "ChalkTray")
	h.cyl(Vector3(60.04, 2.62, 4.6), 0.17, 0.05, House.HOLLOW, "ClassClock").rotation_degrees.z = 90
	h.table(Vector3(61.5, 0.75, 6.15), Vector3(0.7, 0.04, 1.35), House.C_WOOD)
	h.chair(Vector3(60.75, 0, 6.3), -90.0)
	var cup := Props.mug(h, "TeacherMug", COFFEE - Vector3(0, 0.005, 0), House.C_WHITE)
	cup.remove_from_group("grabbable")
	h.paint(House.C_WHITE)
	h.box(Vector3(61.5, 0.785, 6.5), Vector3(0.24, 0.03, 0.32), House.SOLID, "CopyBooks").rotation_degrees.y = 12
	for r in 3:
		for a in 3:
			_desk(Vector3(ROWS[r], 0, 3.9 if r == 2 and a == 0 else AISLES[a]), 0.505 if r == 1 and a == 2 else 0.45) # (Danny has moved his up to yours)
	# coats, and what every classroom has at the back
	h.paint(House.C_BEIGE)
	h.box(Vector3(68.1, 0.45, 6.7), Vector3(0.5, 0.9, 1.5), House.HOLLOW, "ClassCupboard")
	h.cyl(Vector3(68.08, 0.91, 6.95), 0.09, 0.02, House.SOLID, "GlobeFoot")
	h.cyl(Vector3(68.08, 0.96, 6.95), 0.012, 0.1, House.SOLID, "GlobeStem")
	h.sph(Vector3(68.08, 1.17, 6.95), 0.17, House.HOLLOW, "Globe")
	h.box(Vector3(68.37, 1.5, 3.6), Vector3(0.03, 0.1, 2.6), House.SOLID, "ClassHooks")
	h.paint(House.C_FABRIC)
	for z in [2.6, 3.05, 3.9, 4.45]:
		h.box(Vector3(68.3, 1.1, z), Vector3(0.12, 0.7 - 0.08 * sin(z * 5.0), 0.36), House.SOLID, "ClassCoat").rotation_degrees.x = 3.0 * sin(z * 9.0)
	# somebody cut them out on Wednesday, and stood on a table to hang them up
	for b in [[63.5, 2.28, 3.75, 20.0], [64.6, 2.42, 5.3, -35.0], [62.3, 2.38, 5.35, 65.0], [65.6, 2.33, 3.6, -10.0]]:
		var g: Node3D = h.group(Vector3(b[0], b[1], b[2]), b[3])
		h.paint(House.C_WHITE)
		h.cyl(Vector3(0, (TALL - b[1]) / 2.0, 0), 0.003, TALL - b[1], House.SOLID, "BatThread", g).collision_layer = 0
		h.box(Vector3.ZERO, Vector3(0.05, 0.03, 0.12), House.SOLID, "PaperBat", g)
		for s in [-1, 1]:
			h.box(Vector3(s * 0.11, 0.03, 0.01), Vector3(0.19, 0.008, 0.11), House.SOLID, "PaperWing", g).rotation_degrees.z = s * 22.0
	h.paint(Color(0.95, 0.5, 0.1))
	h.food(h.interactive(h.sph(ORANGE, 0.036, House.SOLID, "Orange")), Color(1.0, 0.42, 0.02))
	var slice := Props.body(h, "OrangeSlice", Vector3(64, -30, 4.4), House.SOLID)
	var moon: Array = range(9).map(func(i): return Vector2(cos(PI * i / 8.0), sin(PI * i / 8.0)) * 0.027)
	Props.add(slice, h, Props.prism(moon, 0.013), Color(0.95, 0.5, 0.1))
	slice.remove_from_group("grabbable")
	h.food(slice, Color(1.0, 0.42, 0.02))
	h.paint(House.C_BEIGE)
	h.food(h.sph(GUM, 0.011, House.SOLID, "OldGum"), Color(1.0, 0.36, 0.62))
	h.food(cup, Color(0.62, 0.3, 0.14))


## A desk for one, and its chair: open at the back, so that you see who sits in it, all of them.
func _desk(at: Vector3, seat: float) -> void:
	h.paint(House.C_WOOD)
	h.box(at + Vector3(0, 0.7, 0), Vector3(0.5, 0.03, 0.66), House.SOLID, "DeskTop")
	h.box(at + Vector3(-0.02, 0.57, 0), Vector3(0.42, 0.015, 0.58), House.SOLID, "DeskShelf")
	h.paint(House.C_METAL)
	for x in [-0.21, 0.21]:
		for z in [-0.29, 0.29]:
			h.box(at + Vector3(x, 0.343, z), Vector3(0.03, 0.686, 0.03), House.SOLID, "DeskLeg")
	Props.school_chair(h, "SchoolChair", at + Vector3(BEHIND, 0, 0), seat) # (they push it back when they get up)


static func register_rooms(house: Node3D) -> void:
	house.add_room("class", 59.9, 68.5, 1.6, 7.86)
	house.link("school", "class", "ClassDoor")
	house.add_room("school", X0 - 0.1, X1 + 0.05, -1.6, 1.6)
	house.add_room("stairs", 54.5, X0 - 0.1, -6.6, 1.6)
	house.link("school", "stairs")
	house.add_room("store", 70.1, 75.5, -6.3, -1.6)
	house.add_room("yard", X1 + 0.05, X1 + 16.0, -7.0, 7.0)
	house.link("school", "store", "StoreDoor")
	house.link("school", "yard", "SchoolDoorL")
