extends MultiMeshInstance3D
## A cloud of smell that goes somewhere (shaders/puff.gdshader): it comes out at the first of its
## places, is at each of the others when its time comes, and is gone after the last.

const Shader_ := preload("res://shaders/puff.gdshader")
var now := 0.0
var _until_gone := true
var way: Array = []            # Vector4: place, and when (s)


## `path`: [[place, seconds], ...] (8 at the most).
static func let_out(where: Node, path: Array, color: Color, many := 1.0, spread := 0.55, gush := 0.9) -> MultiMeshInstance3D:
	var p = load("res://scripts/puff.gd").new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var haze := int(80 * many)
	mm.instance_count = haze + int(1300 * many)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), 1.0 if i < haze else 0.0))
	p.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Shader_
	m.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter("spread", spread)
	m.set_shader_parameter("gush", gush)
	p.material_override = m
	p.layers = 1 << 11 # with everything that is heard and smelled (sound_sight.gd)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	for s in path:
		p.way.append(Vector4(s[0].x, s[0].y, s[0].z, s[1]))
	while p.way.size() < 8: # (the last place again: it is still there, and thinner)
		p.way.append(p.way[-1] + Vector4(0, 0, 0, 0.01))
	m.set_shader_parameter("way", p.way)
	where.add_child(p)
	return p


## From now on it goes another way: a window was opened.
func turn(path: Array) -> void:
	var here := middle()
	way = [Vector4(here.x, here.y, here.z, now)]
	for s in path:
		way.append(Vector4(s[0].x, s[0].y, s[0].z, now + s[1]))
	while way.size() < 8:
		way.append(way[-1] + Vector4(0, 0, 0, 0.01))
	material_override.set_shader_parameter("way", way)


## It does not stop coming: a ribbon all along the way, drawn over so many seconds.
func stream(seconds: float) -> void:
	_until_gone = false
	material_override.set_shader_parameter("steady", 1.0)
	material_override.set_shader_parameter("level", 0.0)
	create_tween().tween_method(func(k: float): material_override.set_shader_parameter("level", k), 0.0, 1.0, seconds)


func fade(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float): material_override.set_shader_parameter("level", k), 1.0, 0.0, seconds)
	tw.tween_callback(queue_free)


## Where the middle of it is.
func middle() -> Vector3:
	var at: Vector4 = way[0]
	for i in 7:
		if now >= way[i].w:
			at = way[i].lerp(way[i + 1], clampf((now - way[i].w) / maxf(way[i + 1].w - way[i].w, 0.001), 0.0, 1.0))
	return Vector3(at.x, at.y, at.z)


func _process(delta: float) -> void:
	now += delta
	material_override.set_shader_parameter("now", now)
	if _until_gone and now > float(way[7].w) + 4.0:
		queue_free()
