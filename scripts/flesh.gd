extends RefCounted
## A body as something round. Every bone of it is a stack of ellipses along the bone, measured on its hull
## (figure.gd). Hulls have corners and seams: who is pushed out of the ribs goes into the belly. Out of
## something round there is always a way, and it is the one a hand would take: round it, along the skin.
## Everything is in the bone's own space.

const SLICES := 7

static var _all := {}


class Tube:
	var y0 := 0.0
	var y1 := 0.0
	var at := PackedFloat32Array() # of every slice: its middle (x, z), and half of its width and its depth
	var mid := Vector3.ZERO        # a ball round all of it
	var far := 0.0


## That bone of a body like that, or null (fingers have none).
static func tube(figure: Node3D, bone: int) -> Tube:
	var key := "%s%d" % [figure.who, bone]
	if not _all.has(key):
		var pts: PackedVector3Array = figure.body.hulls[bone]
		_all[key] = _measure(pts) if pts.size() > 5 else null
	return _all[key]


static func _measure(pts: PackedVector3Array) -> Tube:
	var t := Tube.new()
	t.y0 = INF
	t.y1 = -INF
	for p in pts:
		t.y0 = minf(t.y0, p.y)
		t.y1 = maxf(t.y1, p.y)
		t.mid += p / pts.size()
	for p in pts:
		t.far = maxf(t.far, p.distance_to(t.mid))
	for i in SLICES:
		var y := lerpf(t.y0, t.y1, (i + 0.35) / (SLICES - 0.3)) # (the very ends are only a point)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for a in pts:
			if a.y > y:
				continue
			for b in pts:
				if b.y <= y:
					continue
				var c := a.lerp(b, (y - a.y) / (b.y - a.y))
				low = low.min(Vector2(c.x, c.z))
				high = high.max(Vector2(c.x, c.z))
		var m := (low + high) * 0.5
		var h := (high - low) * 0.5
		t.at.append_array([m.x, m.y, maxf(h.x, 0.005), maxf(h.y, 0.005)])
	return t


## How something round (its middle, how thick it is) gets out of it; zero if it is not in it. Near the
## skin that is straight out. The deeper it is, the more it goes where it is meant to go (`x`, `z`).
static func out(t: Tube, p: Vector3, thick: float, x: float, z: float) -> Vector3:
	if p.y < t.y0 - thick * 0.4 or p.y > t.y1 + thick * 0.4:
		return Vector3.ZERO
	var f := clampf((p.y - t.y0) / (t.y1 - t.y0), 0.0, 1.0) * (SLICES - 1)
	var i := mini(int(f), SLICES - 2)
	f -= i
	i *= 4
	var a := lerpf(t.at[i + 2], t.at[i + 6], f) + thick
	var b := lerpf(t.at[i + 3], t.at[i + 7], f) + thick
	var u := (p.x - lerpf(t.at[i], t.at[i + 4], f)) / a
	var v := (p.z - lerpf(t.at[i + 1], t.at[i + 5], f)) / b
	var k := u * u + v * v
	if k >= 1.0:
		return Vector3.ZERO
	k = sqrt(k)
	var nx := (u + x * (1.0 - k) * 1.5) / a
	var nz := (v + z * (1.0 - k) * 1.5) / b
	var l := sqrt(nx * nx + nz * nz)
	if l < 0.0001:
		return Vector3.ZERO
	nx /= l
	nz /= l
	var aa := nx * nx / (a * a) + nz * nz / (b * b)
	var bb := u * nx / a + v * nz / b
	var d := (sqrt(bb * bb - aa * (k * k - 1.0)) - bb) / aa
	return Vector3(nx * d, 0.0, nz * d)
