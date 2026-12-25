extends MultiMeshInstance3D
## Chalk on a blackboard. Somebody who listens well can read it by its sound: the line shows where the
## chalk is going, and what has been written stays for a while (shaders/chalk.gdshader).

const Shader_ := preload("res://shaders/chalk.gdshader")
## Capitals, each stroke a row of points (0..1 wide, 0..1 high).
const LETTERS := {
	"A": [[0, 0, .5, 1, 1, 0], [.2, .38, .8, .38]], "B": [[0, 0, 0, 1, .6, 1, .82, .8, .6, .54, 0, .54], [.6, .54, .95, .3, .65, 0, 0, 0]],
	"C": [[.95, .85, .5, 1, .08, .7, .08, .3, .5, 0, .95, .15]], "D": [[0, 0, 0, 1, .55, 1, .95, .6, .95, .4, .55, 0, 0, 0]],
	"E": [[.9, 1, 0, 1, 0, 0, .9, 0], [0, .52, .7, .52]], "H": [[0, 1, 0, 0], [1, 1, 1, 0], [0, .52, 1, .52]], "I": [[.5, 1, .5, 0]],
	"L": [[0, 1, 0, 0, .85, 0]], "N": [[0, 0, 0, 1, 1, 0, 1, 1]], "O": [[.5, 1, .05, .7, .05, .3, .5, 0, .95, .3, .95, .7, .5, 1]],
	"R": [[0, 0, 0, 1, .65, 1, .9, .77, .65, .52, 0, .52, .9, 0]], "S": [[.9, .85, .5, 1, .1, .8, .5, .54, .92, .25, .5, 0, .08, .14]],
	"T": [[0, 1, 1, 1], [.5, 1, .5, 0]], "W": [[0, 1, .25, 0, .5, .7, .75, 0, 1, 1]], "'": [[.4, 1, .3, .75]], "?": [[.1, .8, .5, 1, .88, .75, .5, .45, .5, .28], [.5, .05, .5, 0]],
}
var marks: Array = []          # where each stroke begins and ends, along the whole of the writing (m)
var length := 0.0
var _at: PackedVector3Array    # every bit of it...
var _along: PackedFloat32Array # ...and how far along that is
var head := 0.0:
	set(v):
		head = v
		material_override.set_shader_parameter("head", v)
var level := 1.0:
	set(v):
		level = v
		material_override.set_shader_parameter("level", v)


static func words(text: String, at: Vector2, tall: float) -> Array:
	var out := []
	var x := at.x
	for c in text:
		if LETTERS.has(c):
			for s in LETTERS[c]:
				var line := PackedVector2Array()
				for i in range(0, s.size(), 2):
					line.append(Vector2(x + s[i] * tall * 0.62 + randf_range(-.004, .004), at.y + s[i + 1] * tall + randf_range(-.004, .004)))
				out.append(line)
			x += tall * (0.88 if c != "I" else 0.7)
		else:
			x += tall * 0.5
	return out


## A bat as a teacher draws one: ears, fangs, and what it shouts at a moth.
static func bat(at: Vector2, size: float) -> Array:
	var out := []
	var both := [[-.08, .13, -.3, .3, -.55, .38, -.84, .3, -.78, .14, -.62, .0, -.56, .06, -.48, .02, -.4, -.12, -.33, -.04, -.27, -.07, -.2, -.22, -.13, -.12],
		[-.075, .25, -.1, .42, -.015, .29], [-.035, .13, -.022, .085, -.008, .13]]
	for s in both:
		out.append(_line(s, 1.0))
	for s in both:
		out.append(_line(s, -1.0))
	out.append(_ring(Vector2(0, .2), Vector2(.09, .09), 0.0, TAU))
	out.append(_ring(Vector2(0, -.06), Vector2(.09, .19), PI * .5, TAU + PI * .5))
	for x in [-.035, .035]:
		out.append(_ring(Vector2(x, .215), Vector2(.012, .014), 0.0, TAU))
	for r in [.98, 1.1, 1.22]: # what it shouts
		out.append(_ring(Vector2(0, .1), Vector2(r, r), .26, -.2))
	for s in [1.0, -1.0]: # the moth
		out.append(_ring(Vector2(1.44, .13 + .05 * s), Vector2(.075, .045), 0.0, TAU))
	out.append(PackedVector2Array([Vector2(1.36, .13), Vector2(1.52, .13)]))
	for line in out:
		for i in line.size():
			line[i] = at + line[i] * size
	return out


static func _line(s: Array, side: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in range(0, s.size(), 2):
		line.append(Vector2(s[i] * side, s[i + 1]))
	return line


static func _ring(mid: Vector2, r: Vector2, a: float, b: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 19:
		var t := lerpf(a, b, i / 18.0)
		line.append(mid + Vector2(cos(t) * r.x, sin(t) * r.y))
	return line


## `board`: the middle of the blackboard; its x is to the right as you read, its y is up.
func setup(strokes: Array, board: Transform3D) -> void:
	for s in strokes:
		var a := length
		for i in s.size() - 1:
			var d: float = s[i].distance_to(s[i + 1])
			for k in maxi(int(d / 0.0065), 1):
				var t := (k + randf()) / maxi(int(d / 0.0065), 1)
				_at.append(board * Vector3(lerpf(s[i].x, s[i + 1].x, t) + randf_range(-.004, .004), lerpf(s[i].y, s[i + 1].y, t) + randf_range(-.004, .004), 0))
				_along.append(length + d * t)
			length += d
		marks.append([a, length])
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = _at.size()
	for i in _at.size():
		mm.set_instance_transform(i, Transform3D(Basis(), _at[i]))
		mm.set_instance_custom_data(i, Color(_along[i], randf(), randf(), 0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Shader_
	material_override = m
	layers = 1 << 11
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the chalk is when this much has been written.
func point(along: float) -> Vector3:
	return _at[clampi(_along.bsearch(along), 0, _at.size() - 1)]
