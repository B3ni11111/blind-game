extends RefCounted
## What the dots are drawn with. Nearly all of them are small and round: points, with one corner to work
## out where a little square has four (that makes the whole picture a third faster). Squares are only what
## is wide (haze), long (a hair, a streak), or lies slantwise on something (what is right in front of you).
## The shaders can do both (shaders/dot.gdshaderinc).

static var _point: ArrayMesh
static var _square: QuadMesh
static var _squares := {}        # a shader -> the same one, for squares


static func point() -> ArrayMesh:
	if _point == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO])
		_point = ArrayMesh.new()
		_point.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a)
	return _point


static func square() -> QuadMesh:
	if _square == null:
		_square = QuadMesh.new()
		_square.size = Vector2(2, 2)
	return _square


static func squares(shader: Shader) -> Shader:
	if not _squares.has(shader):
		var s := Shader.new()
		s.code = shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define SQUARES")
		_squares[shader] = s
	return _squares[shader]
