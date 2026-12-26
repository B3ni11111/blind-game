extends RefCounted
## The room it is all told from, years later (x 118 to 122): your own. The game begins in it, with the
## first click, and ends in it. What stands here means nothing the first time you see it.

const House := preload("res://scripts/house.gd")
const Props := preload("res://scripts/props.gd")
const SEAT := Vector3(121.0, 0.05, 0.55)            # your chair
const DISC := Vector3(119.9, 0.72, -1.62)          # what the record player stands on

var h: Node3D


func build(house: Node3D) -> void:
	h = house
	h.paint(House.C_FLOOR)
	h.box(Vector3(120, -0.05, 0.6), Vector3(4.4, 0.1, 5.6), House.SOLID, "LastFloor")
	h.paint(House.C_CEIL)
	h.box(Vector3(120, House.H + 0.05, 0.6), Vector3(4.4, 0.1, 5.6), House.SOLID, "LastCeiling")
	h.paint(House.C_WALL)
	h.box(Vector3(117.9, 1.3, 0.6), Vector3(0.2, 2.6, 5.6), House.SOLID, "LastWall")
	h.box(Vector3(122.1, 1.3, 0.6), Vector3(0.2, 2.6, 5.6), House.SOLID, "LastWall")
	h.box(Vector3(120, 1.3, -2.1), Vector3(4.4, 2.6, 0.2), House.SOLID, "LastWall")
	h.box(Vector3(120, 1.3, 3.3), Vector3(4.4, 2.6, 0.2), House.SOLID, "LastWall")
	h.box(Vector3(118.25, 1.3, 2.1), Vector3(0.5, 2.6, 0.2), House.SOLID, "LastWall")
	h.box(Vector3(120.72, 1.3, 2.1), Vector3(2.55, 2.6, 0.2), House.SOLID, "LastWall")
	h.box(Vector3(118.97, 2.35, 2.1), Vector3(0.95, 0.5, 0.2), House.SOLID, "LastWall")
	h.door(Vector3(118.5, 0, 2.1), 0.95, "LastDoor", -1)
	_window()
	# the record player under it, and the paper horn
	h.paint(House.C_WOOD)
	h.table(Vector3(120.15, DISC.y - 0.02, -1.62), Vector3(1.5, 0.04, 0.56))
	h.record_player(DISC, "2")
	var horn := Props.body(h, "PaperHorn", Vector3(120.62, DISC.y, -1.6), House.HOLLOW)
	horn.remove_from_group("grabbable")
	Props.add(horn, h, Props.lathe([Vector2(0.085, 0.0), Vector2(0.004, 0.23), Vector2(0.002, 0.23), Vector2(0.082, 0.0)]), House.C_WHITE)
	_chairs()
	_shelf()
	# a white cane by the door, and a coat
	h.paint(House.C_WHITE)
	h.cyl(Vector3(119.75, 0.64, 1.93), 0.009, 1.28, House.SOLID, "WhiteCane").rotation_degrees.x = -5.0
	h.paint(House.C_METAL)
	h.cyl(Vector3(120.2, 1.62, 1.96), 0.012, 0.09, House.SOLID, "CoatPeg").rotation_degrees.x = 80
	h.paint(House.C_FABRIC)
	h.box(Vector3(120.2, 1.2, 1.92), Vector3(0.42, 0.86, 0.11), House.SOLID, "RainCoat")


func _window() -> void:
	h.paint(House.C_WHITE)
	h.box(Vector3(120.15, 1.62, -1.985), Vector3(1.3, 1.05, 0.03), House.GLASS, "LastWindow")
	for s in [-1, 1]:
		h.box(Vector3(120.15 + s * 0.68, 1.62, -1.97), Vector3(0.07, 1.19, 0.06), House.SOLID, "LastFrame")
		h.box(Vector3(120.15, 1.62 + s * 0.56, -1.97), Vector3(1.43, 0.07, 0.06), House.SOLID, "LastFrame")


## Yours, with arms, and another one across from it that nobody sits in.
func _chairs() -> void:
	var g: Node3D = h.group(Vector3(119.0, 0, -0.55), 0.0)
	g.rotation.y = atan2(-(SEAT.x - 119.0), -(SEAT.z + 0.55))
	h.paint(House.C_FABRIC)
	h.box(Vector3(0, 0.27, 0), Vector3(0.62, 0.34, 0.6), House.SOLID, "EmptySeat", g)
	h.box(Vector3(0, 0.72, 0.3), Vector3(0.66, 0.68, 0.14), House.SOLID, "EmptyBack", g).rotation_degrees.x = 8
	for s in [-1, 1]:
		h.box(Vector3(s * 0.37, 0.4, 0.02), Vector3(0.13, 0.52, 0.62), House.SOLID, "EmptyArm", g)


## A shelf at hand height, with what she kept.
func _shelf() -> void:
	h.paint(House.C_WOOD)
	h.box(Vector3(118.13, 1.1, 0.35), Vector3(0.26, 0.03, 1.5), House.SOLID, "KeptShelf")
	for z in [-0.25, 0.95]:
		h.box(Vector3(118.08, 1.0, z), Vector3(0.16, 0.17, 0.03), House.SOLID, "ShelfBracket")
	# two pairs of small shoes
	for i in 4:
		var x := 118.12
		var z: float = [-0.2, -0.09, 0.1, 0.23][i]
		var long: float = 0.155 if i < 2 else 0.19
		h.paint(House.C_RED if i < 2 else House.C_BLUEGREY)
		h.box(Vector3(x, 1.123, z), Vector3(long, 0.016, 0.062), House.SOLID, "SmallShoe")
		h.box(Vector3(x - long * 0.27, 1.155, z), Vector3(long * 0.45, 0.055, 0.056), House.HOLLOW, "SmallShoe")
		h.box(Vector3(x + long * 0.24, 1.142, z), Vector3(long * 0.48, 0.028, 0.056), House.HOLLOW, "SmallShoe")
	var keys := Props.keys(h, "KeptKeys", Vector3(118.13, 1.116, 0.55))
	keys.remove_from_group("grabbable")
	h.paint(House.C_WHITE) # and a piece of a plate
	h.interactive(h.box(Vector3(118.13, 1.122, 0.78), Vector3(0.07, 0.012, 0.1), House.GLASS, "KeptPiece"))
