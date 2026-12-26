extends Node3D
## Heat. It is the light that you have: you feel where it comes from, and what it falls on is you.
##   your skin       near a fire the side of the picture that is turned to it glows, like a cheek
##                   (shaders/skin.gdshader). Behind your back, too: so you can find a hearth without
##                   a click. Whoever stands between you and it keeps it off you: that you feel as well
##   your own face   as it feels by a fire (story/hearth.gd): black, and only where it is warm there is
##                   something. You have never seen it. (tools/gen_face.mjs, shaders/warmth.gdshader)

const FaceLook := preload("res://shaders/warmth.gdshader")
const EmberLook := preload("res://shaders/embers.gdshader")
const SkinLook := preload("res://shaders/skin.gdshader")
const SoundSight := preload("res://scripts/sound_sight.gd")
const Letters := preload("res://scripts/letters.gd")
const WIDE := 0.36               # how far the fire goes to both sides (m)
const EMBERS := 60
const TALL := 29.2               # how much of her was sculpted (cm)

static var _maps: Array = []     # her face, calm and glad

var main: Node3D
var others: Array = []           # more fires than the one in the hearth: [[where, how strong (1: a good hearth)], ...]
var showing := false             # your own face is there, and nothing else
var heat := 0.0                  # how warm it is (0..1)
var smile := 0.0
var place := Vector3(0, 0, 1)    # where the middle of it is (right, up; 1: the height of the picture), and how high it is
var on_you := 0.0                # how much heat there is on your skin now (0..1)
var _t := 0.0
var _side := Vector2(0, -1)
var _free := {}                  # a fire -> does it get to you (the house is in the way, or not)
var _roll := 0
var _tongues := Vector3.ZERO
var _face: MeshInstance3D
var _embers: MeshInstance3D
var _look: ShaderMaterial
var _fly: ShaderMaterial
var _skin: MeshInstance3D
var _glow: ShaderMaterial
var _saw := 0                    # what your camera sees when it does not see you


func setup(m: Node3D) -> void:
	main = m
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_look = _mat(FaceLook, 14)
	_face = _flat(quad, _look)
	_glow = _mat(SkinLook, 13)
	_skin = _flat(quad, _glow)
	_fly = _mat(EmberLook, 15)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = EMBERS
	for i in EMBERS:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), (i + 0.5) / EMBERS))
	var many := MultiMeshInstance3D.new()
	many.multimesh = mm
	_embers = MeshInstance3D.new()
	_embers.add_child(many)
	add_child(_embers)
	_wear(many, _fly)
	_embers.visible = false


func _mat(look: Shader, first: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = look
	m.render_priority = first
	return m


func _flat(mesh: Mesh, mat: ShaderMaterial) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	add_child(i)
	_wear(i, mat)
	i.visible = false
	return i


func _wear(i: GeometryInstance3D, mat: ShaderMaterial) -> void:
	i.material_override = mat
	i.layers = 1 << (SoundSight.LAYER - 1)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))


## It takes a moment to read: in the black at the beginning of the chapter.
static func prepare() -> void:
	if not _maps.is_empty():
		return
	var f := FileAccess.open("res://models/mara.face", FileAccess.READ)
	if f == null:
		push_error("no face: node tools/gen_face.mjs")
		return
	var w := f.get_32()
	var h := f.get_32()
	var one := w * h * 8
	var raw := f.get_buffer(f.get_length() - 8).decompress(one * 2, FileAccess.COMPRESSION_DEFLATE)
	for i in 2:
		_maps.append(ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBAH, raw.slice(i * one, (i + 1) * one))))


## Everything else is gone, and there is your face (`false`: the other way round). In the black, both.
func face(on: bool) -> void:
	if on == showing:
		return
	prepare()
	showing = on
	_face.visible = on
	_embers.visible = on
	main.live.visible = not on
	var cam: Camera3D = main.player.camera
	if on:
		_look.set_shader_parameter("calm", _maps[0])
		_look.set_shader_parameter("glad", _maps[1])
		heat = 0.0
		smile = 0.0
		_saw = cam.cull_mask
		cam.cull_mask = 1 << (SoundSight.LAYER - 1)
	elif _saw != 0:
		cam.cull_mask = _saw
		_saw = 0


## A place on your face (in cm from the middle of it) as a place in the world: as far away as the letters are.
func spot(on_it: Vector2) -> Vector3:
	var cam: Camera3D = main.player.camera
	var high := 2.0 * Letters.AWAY * tan(deg_to_rad(cam.fov) * 0.5)
	var p := Vector2(place.x, place.y) + on_it / TALL * place.z
	return cam.global_transform * Vector3(p.x * high, p.y * high, -Letters.AWAY)


func _process(delta: float) -> void:
	_t += delta
	if showing:
		_skin.visible = false
		_warms(delta)
	else:
		_feels(delta)


## Three tongues of the same fire. None of them ever burns as it did a moment ago, and between them and
## you there may be somebody.
func _warms(delta: float) -> void:
	var fire: Node3D = main.fire
	var eyes: Vector3 = main.player.camera.global_position
	var goes := []
	for i in 3:
		goes.append(0.62 + 0.38 * sin(_t * (0.63 + 0.21 * i) + 2.1 * i))
	var all: float = goes[0] + goes[1] + goes[2]
	for i in 3:
		var from: Vector3 = fire._light + fire.global_basis.x * WIDE * (1 - i)
		var licks := 0.86 + 0.09 * sin(_t * (7.3 + 2.2 * i) + 3.0 * sin(_t * 1.9 + i)) + 0.07 * sin(_t * (15.0 + 3.7 * i) + i)
		_tongues[i] = move_toward(_tongues[i], _between(eyes, from) * goes[i] / all * 2.0 * licks * (1.0 + 0.35 * fire.flare), delta * 4.0)
	_look.set_shader_parameter("tongues", _tongues)
	_look.set_shader_parameter("heat", heat)
	_look.set_shader_parameter("smile", smile)
	_look.set_shader_parameter("t", _t)
	_look.set_shader_parameter("turn", Vector2(0.05 * sin(_t * 0.37) + 0.02 * sin(_t * 0.91), 0.025 * sin(_t * 0.53 + 1.0)))
	var in_ := sin(_t * 1.45) # (you breathe)
	_look.set_shader_parameter("place", Vector3(place.x + 0.004 * sin(_t * 0.31), place.y + 0.0035 * in_, place.z * (1.0 + 0.004 * in_)))
	_fly.set_shader_parameter("t", _t)
	_fly.set_shader_parameter("much", clampf(heat + 0.5 * fire.flare, 0.0, 1.0) * maxf(_tongues.x, maxf(_tongues.y, _tongues.z)))


func _feels(delta: float) -> void:
	var cam: Camera3D = main.player.camera
	var eyes := cam.global_position
	var from := Vector3.ZERO
	var much := 0.0
	_roll += 1
	var all: Array = [[main.fire._light, main.fire.now]] + others
	for i in all.size():
		var to: Vector3 = all[i][0] - eyes
		var d := to.length()
		var h: float = all[i][1] * 0.62 / (0.3 + d * d)
		if h < 0.03:
			_free.erase(i)
			continue
		if not _free.has(i) or _roll % 7 == i % 7:
			var q := PhysicsRayQueryParameters3D.create(eyes, all[i][0], 1, main.scanner.exclude)
			_free[i] = 1.0 if main.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 0.0
		h *= _free[i] * _between(eyes, all[i][0])
		from += to / d * h
		much += h
	on_you = lerpf(on_you, smoothstep(0.08, 0.72, much), 1.0 - exp(-delta * (3.5 if much > on_you else 2.2))) # (skin is slow)
	_skin.visible = on_you > 0.01
	if not _skin.visible:
		return
	if much > 0.0:
		var d := cam.global_basis.inverse() * from.normalized()
		var to := Vector2(d.x * 1.3, d.y * 0.5 - 0.8 * maxf(-d.z, 0.0)) # (in front of you: from below, on both cheeks)
		if d.z > 0.0:
			to *= 1.0 - 0.45 * d.z # your neck does not know so well
		_side = _side.lerp(to.limit_length(1.0), 1.0 - exp(-delta * 9.0))
	_glow.set_shader_parameter("side", _side)
	_glow.set_shader_parameter("heat", on_you)
	_glow.set_shader_parameter("t", _t)
	_glow.set_shader_parameter("lip", 1.0 - 2.0 * main.cinema.bar_height() / maxf(get_viewport().get_visible_rect().size.y, 1.0))


## Is somebody standing in it? (1: nobody .. 0: right in it)
func _between(you: Vector3, there: Vector3) -> float:
	var free := 1.0
	var line := Vector2(there.x - you.x, there.z - you.z)
	for p in main.people:
		if not p.visible:
			continue
		var at := Vector2(p.global_position.x - you.x, p.global_position.z - you.z)
		var k := clampf(at.dot(line) / maxf(line.length_squared(), 0.0001), 0.0, 1.0)
		if k < 0.04 or k > 0.97 or lerpf(you.y, there.y, k) > p.head.global_position.y + 0.16:
			continue
		var r := 0.3 if p == main.npc else 0.17
		free *= smoothstep(r * 0.7, r * 1.5, at.distance_to(line * k))
	return free


## A cut: nothing of it is left.
func stops() -> void:
	face(false)
	others = []
	on_you = 0.0
	_free.clear()
