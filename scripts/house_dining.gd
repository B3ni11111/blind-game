extends RefCounted
## The dining room, west of the living room: the big table of a family that no longer eats here. They eat
## at the small one. A cloth over the table, chairs pushed in, a tall clock that somebody still winds,
## and along the wall what he has emptied. At night your shoes stand by the clock (story/night.gd).

const House := preload("res://scripts/house.gd")
const X0 := -8.6
const X1 := -4.1
const Z0 := -3.1
const Z1 := 3.1
const DOOR_Z := -2.75            # its hinge, in the wall beside the hearth (0.85 wide, opens away from you)
const CLOCK := Vector3(-8.28, 1.05, 0.2)
const WHISKY := Color(1.0, 0.56, 0.12)

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	var H: float = House.H
	var T: float = House.T
	var mid := (X0 + X1) * 0.5
	h.paint(House.C_FLOOR)
	h.box(Vector3(-6.7, -0.05, 1.0), Vector3(4.6, 0.1, 8.8), House.SOLID, "Floor")
	h.paint(House.C_CEIL)
	h.box(Vector3(-6.55, H + 0.05, 0), Vector3(4.3, 0.1, 6.6), House.SOLID, "Ceiling")
	h.paint(House.C_WALL)
	h.box(Vector3(X0, H / 2, 0), Vector3(T, H, 6.4))
	h.box(Vector3(mid, H / 2, Z0), Vector3(X1 - X0, H, T))
	h.box(Vector3(-7.95, H / 2, Z1), Vector3(1.3, H, T))
	h.box(Vector3(-4.95, H / 2, Z1), Vector3(1.5, H, T))
	h.box(Vector3(-6.5, 0.45, Z1), Vector3(1.6, 0.9, T))
	h.box(Vector3(-6.5, 2.3, Z1), Vector3(1.6, 0.6, T))
	h.box(Vector3(-6.5, 1.45, Z1), Vector3(1.6, 1.1, 0.03), House.GLASS, "DiningWindow")
	h.paint(House.C_GREEN)
	h.box(Vector3(-8.9, 0.55, 4.3), Vector3(0.5, 1.1, 2.3), House.SOLID, "Hedge")
	# (a door stands along x: this one is turned with what it hangs on)
	var turned: Node3D = h.group(Vector3(X1, 0, DOOR_Z), -90)
	h.door(Vector3.ZERO, 0.85, "DiningDoor", 1)
	h.find_child("DiningDoorHinge", true, false).reparent(turned, false)

	h.ceiling_light(Vector3(mid, 0, 0), 5.0, 0.6)
	h.rug(Vector3(-6.3, 0, 0.2), 2.6, 3.6, House.C_RED)
	h.table(Vector3(-6.3, 0.75, 0.2), Vector3(1.1, 0.05, 2.5), House.C_DARKWOOD)
	h.paint(House.C_WHITE) # the cloth, and how it hangs
	var cloth: StaticBody3D = h.interactive(h.box(Vector3(-6.3, 0.781, 0.2), Vector3(1.16, 0.012, 2.56), House.SOLID, "TableCloth"))
	cloth.set_meta("hide", "bed") # (under it there is room for a child)
	cloth.set_meta("hide_down", 0.78)
	for side in [-1, 1]:
		for b: StaticBody3D in [h.box(Vector3(-6.3 + side * 0.576, 0.66, 0.2), Vector3(0.008, 0.24, 2.56), House.SOLID, "ClothSide"),
				h.box(Vector3(-6.3, 0.66, 0.2 + side * 1.276), Vector3(1.16, 0.24, 0.008), House.SOLID, "ClothSide")]:
			b.set_meta("hide_ref", cloth)
	for z in [-0.6, 0.2, 1.0]:
		h.chair(Vector3(-5.5, 0, z), 90, House.C_DARKWOOD)
		h.chair(Vector3(-7.1, 0, z), -90, House.C_DARKWOOD)
	h.paint(House.C_METAL)
	h.cyl(Vector3(-6.3, 0.795, 0.2), 0.05, 0.016, House.SOLID, "CandleFoot")
	h.cyl(Vector3(-6.3, 0.89, 0.2), 0.012, 0.18, House.SOLID, "CandleStick")

	# the tall clock
	h.paint(House.C_DARKWOOD)
	h.box(CLOCK, Vector3(0.34, 2.1, 0.46), House.HOLLOW, "TallClock")
	h.paint(House.C_WHITE)
	h.cyl(CLOCK + Vector3(0.175, 0.76, 0), 0.16, 0.012, House.GLASS, "TallClockFace").rotation_degrees.z = 90

	# the sideboard, with the good glasses
	h.paint(House.C_DARKWOOD)
	h.box(Vector3(-6.4, 0.45, -2.75), Vector3(1.7, 0.9, 0.45), House.HOLLOW, "Sideboard")
	for i in 5:
		h.cyl(Vector3(-7.0 + i * 0.13, 0.96, -2.8 + 0.05 * (i % 2)), 0.033, 0.12, House.GLASS, "Glass")
	h.picture(Vector3(-6.4, 1.65, -2.98), 0.9, 0.6, "z")

	# what he has emptied, in a row, where nobody is meant to look
	h.paint(House.C_GREEN)
	for i in 9:
		var at := Vector3(-8.35 + 0.05 * (i % 2), 0.0, 1.0 + i * 0.13)
		var bottle: StaticBody3D = h.cyl(at + Vector3(0, 0.1, 0), 0.037, 0.2, House.GLASS, "EmptyBottle")
		h.cyl(at + Vector3(0, 0.25, 0), 0.014, 0.1, House.GLASS, "BottleNeck")
		if i % 4 == 0:
			h.food(bottle, WHISKY)


static func register_rooms(house: Node3D) -> void:
	house.add_room("dining", X0, X1, Z0, Z1)
	house.link("living", "dining", "DiningDoor")
