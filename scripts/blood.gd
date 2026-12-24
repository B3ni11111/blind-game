extends MultiMeshInstance3D
## Blood, in red: it has a smell, and it is on your hands. `spray` throws drops from `at`
## (roughly along `dir`) that land on the floor and stay; `pool` spreads slowly over the floor.

var _t := 0.0


func _fresh(count: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://shaders/blood.gdshader")
	layers = 1 << 11
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	top_level = true


func spray(at: Vector3, dir: Vector3, floor_y: float, count := 1500) -> void:
	_fresh(count)
	var side := dir.cross(Vector3.UP).normalized()
	var threads: Array = [] # blood comes in strings, not in a cloud
	for k in 13:
		threads.append((dir + side * randf_range(-0.75, 0.75) + Vector3.UP * randf_range(-0.1, 0.85)).normalized() * randf_range(1.2, 3.3))
	for i in count:
		var spurt := i % 3 # three beats of the heart, each weaker
		var th: Vector3 = threads[randi() % threads.size()]
		var v := th * (1.0 - spurt * 0.22) * randf_range(0.72, 1.05) + Vector3(randfn(0, 0.12), randfn(0, 0.14), randfn(0, 0.12))
		if i % 7 == 0: # and a fine mist
			v = (dir + Vector3(randfn(0, 0.5), randfn(0.15, 0.4), randfn(0, 0.5))) * randf_range(0.5, 2.4)
		_drop(i, at + Vector3(randfn(0, 0.012), randfn(0, 0.012), randfn(0, 0.012)), v, spurt * 0.42 + randf() * 0.2, floor_y, pow(randf(), 3.0))


func pool(at: Vector3, radius: float, seconds: float, count := 1700) -> void:
	_fresh(count)
	for i in count:
		var a := randf() * TAU
		var edge := radius * (0.78 + 0.13 * sin(a * 3.0 + 1.0) + 0.09 * sin(a * 5.0 + 2.0))
		var r := edge * sqrt(randf())
		_drop(i, at + Vector3(cos(a) * r, 0, sin(a) * r), Vector3.ZERO, seconds * pow(r / radius, 1.7) + randf() * 0.3, at.y, 0.25 * randf())


func _drop(i: int, at: Vector3, v: Vector3, when: float, floor_y: float, size: float) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis(), at))
	multimesh.set_instance_color(i, Color(v.x * 0.1 + 0.5, v.y * 0.1 + 0.5, v.z * 0.1 + 0.5))
	multimesh.set_instance_custom_data(i, Color(when, floor_y, size, randf()))


func _process(delta: float) -> void:
	_t += delta
	if material_override:
		material_override.set_shader_parameter("now", _t)
