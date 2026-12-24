extends Node3D
## The last thing you perceive when he gets you: his face, all of it at once, a hand's
## breadth from yours. Touch is visual, and he is touching you.
## Modelled as a height map (skull, brow, sunken eyes, nose, jowls, an open mouth with
## teeth), lit from below, and shown only as dots. It is a child of the camera.

const DOTS := 15000
const FaceShader := preload("res://shaders/scare_face.gdshader")
var _mat: ShaderMaterial


static func _bump(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> float:
	var a := (x - cx) / rx
	var b := (y - cy) / ry
	return exp(-(a * a + b * b))


## How far the face stands out at (x, y); x -1..1 across, y -1.35 (chin) .. 1.2 (crown).
static func _height(x: float, y: float) -> float:
	var w := 0.98 - 0.1 * smoothstep(-0.5, -1.35, y) + 0.12 * _bump(0, y, 0, -0.55, 1, 0.35) # heavy in the jaw
	var e := 1.0 - pow(absf(x) / w, 2.4) - pow(absf(y + 0.07) / 1.3, 2.8)
	if e <= 0.0:
		return -1.0
	var z := sqrt(e) * 0.95
	var ax := absf(x)
	z += 0.17 * _bump(ax, y, 0.36, 0.42, 0.3, 0.1)      # brow
	z -= 0.42 * _bump(ax, y, 0.37, 0.17, 0.2, 0.15)     # sunken eyes
	z += 0.13 * _bump(ax, y, 0.38, -0.02, 0.2, 0.07)    # bags under them
	z += 0.34 * _bump(x, y, 0.03, -0.12, 0.13, 0.13) + 0.2 * _bump(x, y, 0.02, 0.12, 0.08, 0.24) # nose
	z += 0.14 * _bump(ax, y, 0.62, -0.12, 0.2, 0.18)    # cheeks
	z -= 0.12 * _bump(ax, y, 0.45, -0.45, 0.07, 0.28)   # folds
	z += 0.12 * _bump(ax, y, 0.62, -0.8, 0.2, 0.2)      # jowls
	z += 0.03 * sin(y * 34.0) * smoothstep(0.5, 0.75, y) * (1.0 - ax) # forehead lines
	return z


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = DOTS
	var light := Vector3(-0.35, -0.72, 0.6).normalized()
	const S := 0.115
	var n := 0
	while n < DOTS:
		var x := rng.randf_range(-1.15, 1.15)
		var y := rng.randf_range(-1.4, 1.35)
		var z := _height(x, y)
		if z < 0.0:
			continue
		var b := 0.0
		var size := rng.randf_range(0.6, 1.25)
		var jaw := smoothstep(-0.4, -0.7, y)
		var mx := x / 0.33
		var my := (y + 0.66) / 0.3
		var inside := mx * mx + my * my
		var eye := Vector2((absf(x) - 0.37) / 0.13, (y - 0.17) / 0.085).length()
		if inside < 1.0: # the mouth: black, with a row of bad teeth along the top and a few below
			jaw = 0.0 if my > 0.0 else 1.0
			var edge := sqrt(1.0 - mx * mx)
			var tooth := absf(fposmod(x * 13.0 + 0.3, 1.0) - 0.5) < 0.36
			var gone := int(floor(x * 13.0 + 0.3)) in [-3, 1]
			if tooth and not gone and my > edge - 0.42 and my < edge - 0.05:
				b = 0.75
			elif tooth and my < -edge + 0.3 and int(floor(x * 13.0 + 0.3)) in [-2, 0, 2]:
				b = 0.5
			else:
				n += 1
				mm.set_instance_custom_data(n - 1, Color(0, 0, 0, 0))
				continue
		elif eye < 1.0: # milky eyes, looking at nothing
			b = 1.25 * (1.0 - 0.55 * smoothstep(0.75, 1.0, eye)) * (0.4 if eye < 0.3 else 1.0)
			z += 0.16
			size *= 0.8
		else:
			var g := Vector3(_height(x - 0.02, y) - _height(x + 0.02, y), _height(x, y - 0.02) - _height(x, y + 0.02), 0.04).normalized()
			b = pow(maxf(g.dot(light), 0.0), 1.5) * 1.05 + 0.02
			b += 0.5 * pow(1.0 - clampf(g.z, 0.0, 1.0), 3.0) * maxf(g.x, 0.0) # a cold edge on the far side
			if inside < 1.5:
				b *= 0.5
			if y < -0.75 and rng.randf() < 0.5: # stubble
				b *= 0.25
		mm.set_instance_transform(n, Transform3D(Basis(), Vector3(x * S, y * S, z * S * 0.85)))
		mm.set_instance_custom_data(n, Color(b, rng.randf(), jaw, size))
		n += 1
	_mat = ShaderMaterial.new()
	_mat.shader = FaceShader
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = _mat
	inst.layers = 1 << 10
	inst.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	visible = false


## He is on you. Ends with the face filling the view; whoever calls cuts to black.
func lunge(seconds := 0.95) -> void:
	visible = true
	position = Vector3(0.05, -0.06, -1.5)
	rotation = Vector3(0, 0, 0.12)
	_mat.set_shader_parameter("open", 0.0)
	_mat.set_shader_parameter("shake", 0.3)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", Vector3(0.0, 0.0, -0.4), 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("open", v), 0.0, 1.0, 0.22)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("shake", v), 0.6, 1.6, seconds)
	tw.tween_property(self, "position:z", -0.27, seconds - 0.13).set_delay(0.13)
	tw.tween_property(self, "rotation:z", -0.09, seconds)
	await tw.finished
	visible = false
