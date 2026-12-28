extends Node3D

## A fire. Heat is one of the senses that need no click: the flames show by themselves, everything
## that faces them glows, and whoever stands in front of them throws a shadow up the walls
## (shaders/fire_light.gdshaderinc). What it lights is measured once, by casting rays from the
## hearth at the empty house; people and their shadows are worked out every frame.

const FlameShader := preload("res://shaders/fire.gdshader")


const SoundSight := preload("res://scripts/sound_sight.gd")
const RES := 56                  # rays along one side of a cube face
const DOTS := 1500
const GLOWS := 60
const SPARKS := 70
const AIR := 26
const MEN := 6
var main: Node
var burn := 0.0                  # how strongly it burns (0: out, 0.15: embers, 1: a good fire)
var flare := 0.0                 # something fell into it: dies away by itself
var now := 0.0                   # how strong it is this very moment (warmth.gd)
var candle: Node3D = null        # a small flame, when that is all the light there is
var arm: Node = null             # whose raised left arm is to be seen on the walls (an npc)
var player: AudioStreamPlayer3D
var _heard: RefCounted             # its crackle, as sound_sight has it: what is in the way, and `hush`
var _mat: ShaderMaterial
var _light := Vector3.ZERO       # where its light comes from
var _seen := {}                  # figure -> how much of it gets to them (0..1)
var _t := 0.0
var _roll := 0


## "at": the middle of the hearth, on the grate. "out": the way it opens into the room.
func setup(m: Node, at: Vector3, out: Vector3) -> void:
	main = m
	position = at
	basis = Basis(Vector3.UP.cross(out), Vector3.UP, out)
	_light = at + out * 0.3 + Vector3(0, 0.16, 0)
	_mat = ShaderMaterial.new()
	_mat.shader = FlameShader
	add_child(flames(_mat, 1.0))
	player = main._ambient("res://audio/fire_loop.wav", at + Vector3(0, 0.2, 0), 0.0, 1.5, true)
	player.max_distance = 20.0
	_heard = main.sound_sight.add_light(player, 2.4, 0.35)
	_heard.base_db = -80.0
	_measure()


## A bed of flames: a MultiMesh for the flame shader ("much": how many dots, against a hearth's).
static func flames(mat: ShaderMaterial, much: float) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	var many := [int(DOTS * much), int(GLOWS * much), int(SPARKS * much), int(AIR * much)]
	mm.instance_count = many[0] + many[1] + many[2] + many[3]
	var i := 0
	for kind in 4:
		for k in many[kind]:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(randf(), kind, randf_range(-1, 1), randf_range(-1, 1)))
			i += 1
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	inst.layers = 1 << 11 # with the other senses that are not the echo
	inst.custom_aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 4, 5))
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst


## How far its light gets in every direction (a depth cube map, like an echo's).
func _measure() -> void:
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	q.exclude = main.scanner.exclude
	q.from = _light
	var img := Image.create(RES * 6, RES, false, Image.FORMAT_RF)
	for f in 6:
		var face: Array = main.scanner.FACES[f]
		for j in RES:
			var v := tan(((j + 0.5) / RES * 2.0 - 1.0) * PI / 4.0)
			for i in RES:
				var u := tan(((i + 0.5) / RES * 2.0 - 1.0) * PI / 4.0)
				q.to = _light + (face[0] * u - face[1] * v + face[2]).normalized() * 11.0
				var hit := space.intersect_ray(q)
				img.set_pixel(f * RES + i, j, Color(_light.distance_to(hit.position) if hit else 11.0, 0, 0))
	_give("fire_map", ImageTexture.create_from_image(img))


## It is not in the hearth any more: from now on its light comes from here.
func spread(at: Vector3) -> void:
	if _light.distance_to(at) > 0.05:
		_light = at
		_measure()


func throw_in(how_much := 1.0) -> void:
	flare = maxf(flare, how_much)
	main.law.happen("flare", global_position + Vector3(0, 0.2, 0), {"db": 0.0})


func _give(what: String, value: Variant) -> void:
	main.scanner._fixed_mat.set_shader_parameter(what, value)
	for fig in get_tree().get_nodes_in_group("figures"):
		fig._mat.live.set_shader_parameter(what, value)


func _process(delta: float) -> void:
	if _mat == null:
		return
	_t += delta
	flare = maxf(0.0, flare - delta * 0.55)
	visible = burn > 0.01
	_mat.set_shader_parameter("burn", burn)
	_mat.set_shader_parameter("flare", flare)
	_mat.set_shader_parameter("air", smoothstep(0.1, 0.6, burn))
	_heard.base_db = lerpf(-34.0, -5.0, clampf(sqrt(burn), 0.0, 1.0)) + 5.0 * flare # (sound_sight sets the player: the law of one house)
	player.stream_paused = burn <= 0.01
	# it never holds still, and so nothing it shows does
	var k := 0.84 + 0.1 * sin(_t * 9.1 + sin(_t * 3.7) * 2.0) + 0.06 * sin(_t * 23.0 + sin(_t * 5.3) * 3.0)
	var power := (minf(burn, 1.4) * k + 0.55 * flare) if burn > 0.01 else 0.0
	now = power
	var from := _light + Vector3(sin(_t * 6.3) * 0.02, 0.05 * minf(burn + flare, 1.5) + sin(_t * 8.7) * 0.015, cos(_t * 7.1) * 0.015)
	var fall := 0.13
	var free := 0.0
	if is_instance_valid(candle) and candle.burn > 0.0: # a match, before there is a fire
		var m := smoothstep(0.0, 0.35, burn)
		from = candle.global_position.lerp(from, m)
		power = lerpf(0.75 * candle.burn * k, power, m)
		fall = lerpf(2.6, 0.13, m)
		free = 1.0 if m < 0.5 else 0.0
	power *= 1.0 - smoothstep(9.0, 13.0, from.distance_to(main.player.global_position))
	_give("fire_at", Vector4(from.x, from.y, from.z, power))
	if power < 0.003:
		return
	_give("fire_fall", fall)
	_give("fire_free", free)
	var men: Array[Vector4] = []
	var heads: Array[Vector4] = []
	for p in main.people:
		var head: Vector3 = p.head.global_position
		var on: bool = p.visible and p.global_position.distance_to(from) < 11.0 and men.size() < MEN - 1
		p.figure._mat.live.set_shader_parameter("fire_me", men.size() if on else -1)
		if on:
			var big: bool = p == main.npc
			var shoulders: float = minf(p.shoulder_l.global_position.y, p.shoulder_r.global_position.y) + 0.05
			men.append(Vector4((p.global_position.x + head.x) * 0.5, (p.global_position.z + head.z) * 0.5, 0.33 if big else 0.185, shoulders))
			heads.append(Vector4(head.x, head.y + 0.08, head.z, 0.145 if big else 0.125))
	while men.size() < MEN - 1:
		men.append(Vector4.ZERO)
		heads.append(Vector4.ZERO)
	var eyes: Vector3 = main.player.camera.global_position # and you
	men.append(Vector4(main.player.global_position.x, main.player.global_position.z, 0.15, eyes.y - 0.24))
	heads.append(Vector4(eyes.x, eyes.y + 0.02, eyes.z, 0.11))
	_give("fire_men", men)
	_give("fire_heads", heads)
	var a := Vector4.ZERO
	var b := Vector3.ZERO
	if arm:
		var elbow: Vector3 = arm.elbow_l.global_position
		var hand: Vector3 = arm.hand_l.global_position
		a = Vector4(elbow.x, elbow.y, elbow.z, 0.055)
		b = hand + (hand - elbow).normalized() * 0.1
	_give("fire_arm_a", a)
	_give("fire_arm_b", b)
	# does it get to them? (one of them a frame)
	var figs := get_tree().get_nodes_in_group("figures")
	_roll += 1
	for i in figs.size():
		var fig: Node = figs[i]
		var s: Array = _seen.get_or_add(fig, [0.0, 0.0])
		if i == _roll % figs.size():
			var chest: Vector3 = fig.mouth - Vector3(0, 0.25, 0)
			var q := PhysicsRayQueryParameters3D.create(from, chest, 1, main.scanner.exclude)
			s[1] = 0.0 if chest.distance_to(from) > 10.5 or not get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1.0
		s[0] = move_toward(s[0], s[1], delta * 3.0)
		fig._mat.live.set_shader_parameter("fire_k", s[0])


## A small flame of its own: a match, a candle. (set where it is, and its "burn")
func small(wide: float, high: float, much := 0.06, air := 0.0) -> Node3D:
	var n := Flame.new()
	var mat := ShaderMaterial.new()
	mat.shader = FlameShader
	mat.set_shader_parameter("size", Vector2(wide, high))
	mat.set_shader_parameter("air", air)
	n.mat = mat
	n.add_child(flames(mat, much))
	add_sibling(n)
	return n


class Flame extends Node3D:
	var mat: ShaderMaterial
	var burn := 0.0:
		set(v):
			burn = v
			mat.set_shader_parameter("burn", v)
