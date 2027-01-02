extends Node3D

## The body a person wears (npc.gd): sculpted by tools/gen_people.mjs, stored in
## models/<name>.body, moved by the person's joints on the graphics card. One body is seen
## in five different ways, each its own shader over the same dots:
##   scan   what an echo caught, sharp: its light stays on them until they move off (figure_scan)
##   live   what the noise round them, a touch or the rain shows right now (figure_live)
##   heard  their voice and steps: a soft shape, even through a wall (figure_heard)
##   stink  the smell of someone who does not wash (figure_stink)
##   breath and of their mouth: a green cloud with every word (figure_breath)
##   black  they hide what is behind them, like anything solid (figure_black)
## and a plain one for the sighted view. The echo's rays hit simple hulls round each bone.

const DOT_LAYER := 11


const HEARD_LAYER := 12
const BLACK_LAYER := 13
const NEVER := -1.0e6
const PUFF_SLOTS := 48         # the last 3 seconds of breath...
const PUFF_RATE := 16.0        # ...this finely (per second): fine enough for syllables


const COLOURS := {
	"father": [Color(0.7, 0.5, 0.43), Color(0.46, 0.44, 0.38), Color(0.3, 0.28, 0.25)],
	"danny": [Color(0.78, 0.6, 0.5), Color(0.16, 0.24, 0.2), Color(0.16, 0.11, 0.08)],
	"ruth": [Color(0.8, 0.63, 0.54), Color(0.3, 0.32, 0.42), Color(0.2, 0.13, 0.09)],
	"mother": [Color(0.84, 0.68, 0.6), Color(0.94, 0.95, 0.97), Color(0.24, 0.16, 0.11)],
	"mara": [Color(0.8, 0.62, 0.53), Color(0.27, 0.33, 0.47), Color(0.3, 0.2, 0.13)],
}

const STRANDS := "mother"      # whose hair is drawn in strands (figure_live.gdshader, `ghost`)
const Dots := preload("res://scripts/dots.gd")


static var _cache := {}        # name -> what load_body returns

var who := ""


var body: Dictionary
var joints: Array = []         # Node3D, one per bone, in the file's order
var breath := 0.0              # the chest and the belly fill (-1..1)
var mouth := Vector3.ZERO      # where their mouth is now (world)
var _rows: PackedVector4Array
var _inst := {}                # way -> the node that draws it
var _strands: MultiMeshInstance3D # hair that is drawn in strands (STRANDS)
var _mat := {}                 # way -> its material
var _step := {false: Color(0, 0, 0, 0), true: Color(0, 0, 0, 0)} # right leg? -> colour, a = level
var _touch_until := NEVER
var _puff := PackedFloat32Array() # how hard they breathed out, slot by slot (a ring)
var _puff_slot := -1
var _captured := false
var _stood := [Vector3.ZERO, Vector3.ZERO] # where the hips and the head were at the click
var _reached := 0.0            # when the ring got to them
var _left := 1.0               # how much of the echo's light is still on them
var _leaving := false
var _clock := 0.0
var seen := 0.0                # how much of the echo's light is on them now (0..1)
var reek := 1.0                # how much of a smell there is on them (story/stage.gd)
var foul := 1.0                # ...and in their mouth
var steady := false            # fear does not shake what is this close (caught.gd)


## Reads a sculpted body once and keeps it: dots as a MultiMesh, the mesh, the bind pose.
static func load_body(body_name: String) -> Dictionary:
	if _cache.has(body_name):
		return _cache[body_name]
	var f := FileAccess.open("res://models/%s.body" % body_name, FileAccess.READ)
	var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var dots := f.get_buffer(int(head.dots) * 64).to_float32_array()
	var verts := f.get_buffer(int(head.verts) * 56).to_float32_array()
	var tris := f.get_buffer(int(head.tris) * 12).to_int32_array()
	var out := {"mouth": _v(head.mouth), "bones": head.bones, "hulls": [], "drips": [], "bind": [], "inv": []}
	for b in head.bind:
		var t := Transform3D(Basis(Vector3(b[0], b[3], b[6]), Vector3(b[1], b[4], b[7]), Vector3(b[2], b[5], b[8])), Vector3(b[9], b[10], b[11]))
		out.bind.append(t)
		out.inv.append(t.affine_inverse())
	for h in head.hulls:
		var pts := PackedVector3Array()
		for p in h:
			pts.append(_v(p))
		out.hulls.append(pts)
	for d in head.drips:
		out.drips.append([int(d[0]), _v(d[1])])
	if body_name == STRANDS:
		var hair := PackedFloat32Array()
		var rest := PackedFloat32Array()
		for i in range(0, dots.size(), 16):
			(hair if dots[i + 13] == 2.0 else rest).append_array(dots.slice(i, i + 16))
		out["strands"] = _multimesh(hair, true)
		dots = rest
	out["dots"] = _multimesh(dots)
	var dirty := [] # the smell comes off the dirtiest dots
	for i in range(0, dots.size(), 16):
		if dots[i + 15] > 0.35:
			dirty.append(i)
	out["stink"] = null
	out["breath"] = null
	if not dirty.is_empty():
		var threads := PackedFloat32Array()
		for t in 17: # from each of these a thread of haze rises
			var one := dots.slice(dirty[randi() % dirty.size()], 0x7fffffff).slice(0, 16)
			var id := randf()
			for k in 40:
				one[12] = id
				one[13] = k / 40.0 + randf() * 0.02
				one[14] = randf()
				one[15] = 1.0 if k % 5 == 0 else 0.0
				threads.append_array(one)
		out["stink"] = _multimesh(threads, true)
		var air := PackedFloat32Array()
		for k in 975:
			air.append_array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, randf(), randf(), randf(), 1.0 if k % 8 == 0 else 0.0])
		out["breath"] = _multimesh(air, true)
	out["mesh"] = _mesh(verts, tris)
	_cache[body_name] = out
	return out


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


# (which bones a corner goes with, and how much: four numbers each)
const FOUR_BONES := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


static func _multimesh(buffer: PackedFloat32Array, wide := false) -> MultiMesh: # wide: haze, or hair in strands (dots.gd)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Dots.square() if wide else Dots.point()
	mm.instance_count = buffer.size() / 16
	mm.buffer = buffer
	return mm


## Something that does not bend: three corners for every triangle, and which way it faces. All of it goes with the first bone.
static func plain_mesh(corners: PackedVector3Array, ways: PackedVector3Array) -> ArrayMesh:
	var nrm := PackedVector3Array()
	nrm.resize(corners.size())
	var bones := PackedFloat32Array()
	bones.resize(corners.size() * 4)
	var much := bones.duplicate()
	for i in corners.size():
		nrm[i] = ways[i / 3]
		much[i * 4] = 1.0
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = corners
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_CUSTOM0] = bones
	a[Mesh.ARRAY_CUSTOM1] = much
	var m := ArrayMesh.new()
	if corners.size():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FOUR_BONES)
	return m


static func _mesh(v: PackedFloat32Array, tris: PackedInt32Array) -> ArrayMesh:
	var n := v.size() / 14
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedFloat32Array()
	var wgt := PackedFloat32Array()
	for i in n:
		var o := i * 14
		pos.append(Vector3(v[o], v[o + 1], v[o + 2]))
		nrm.append(Vector3(v[o + 3], v[o + 4], v[o + 5]))
		idx.append_array(v.slice(o + 6, o + 10))
		wgt.append_array(v.slice(o + 10, o + 14))
	# Godot's front faces are clockwise
	var agree := 0
	for t in range(0, mini(tris.size(), 3000), 3):
		var c := (pos[tris[t + 1]] - pos[tris[t]]).cross(pos[tris[t + 2]] - pos[tris[t]])
		agree += 1 if c.dot(nrm[tris[t]]) > 0.0 else -1
	if agree > 0:
		for t in range(0, tris.size(), 3):
			var k := tris[t + 1]
			tris[t + 1] = tris[t + 2]
			tris[t + 2] = k
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_CUSTOM0] = idx
	a[Mesh.ARRAY_CUSTOM1] = wgt
	a[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FOUR_BONES)
	return m


## Put this body on these joints. `solid`: the echo's rays can hit it.
func wear(body_name: String, js: Array, solid := true) -> void:
	who = body_name
	joints = js
	body = load_body(body_name)
	add_to_group("figures")
	_rows.resize(102)
	_dots("scan", body.dots, DOT_LAYER)
	_dots("live", body.dots, DOT_LAYER)
	_dots("heard", body.dots, HEARD_LAYER)
	for way in ["stink", "breath"]:
		if body[way]:
			_dots(way, body[way], HEARD_LAYER)
	_puff.resize(PUFF_SLOTS)
	_dots("hair", body.get("strands", body.dots), 1)
	for way in ["black", "sighted"]:
		var mi := MeshInstance3D.new()
		mi.mesh = body.mesh
		_draw_with(way, mi, BLACK_LAYER if way == "black" else 1)
	var c: Array = COLOURS.get(body_name, COLOURS["danny"])
	for way in ["sighted", "hair"]:
		_mat[way].set_shader_parameter("skin_col", Vector3(c[0].r, c[0].g, c[0].b))
		_mat[way].set_shader_parameter("cloth_col", Vector3(c[1].r, c[1].g, c[1].b))
		_mat[way].set_shader_parameter("hair_col", Vector3(c[2].r, c[2].g, c[2].b))
	if solid:
		for b in joints.size():
			if body.hulls[b].size() > 5:
				_hull(joints[b], body.hulls[b], b)


func _dots(way: String, mm: MultiMesh, layer: int) -> void:
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	_draw_with(way, i, layer)
	if way == "live" and body.has("strands"): # her hair: long thin squares, so it needs a material of its own
		_strands = MultiMeshInstance3D.new()
		_strands.multimesh = body.strands
		_strands.material_override = ShaderMaterial.new()
		_strands.material_override.shader = Dots.squares(_mat.live.shader)
		_strands.layers = i.layers
		_strands.cast_shadow = i.cast_shadow
		_strands.top_level = true
		_strands.custom_aabb = i.custom_aabb
		i.add_child(_strands)
		RenderingServer.frame_pre_draw.connect(_hair_like_the_rest)


## Whatever has become of her in this frame, it is the same for her hair.
func _hair_like_the_rest() -> void:
	if _strands.is_visible_in_tree():
		for u in _mat.live.shader.get_shader_uniform_list():
			_strands.material_override.set_shader_parameter(u.name, _mat.live.get_shader_parameter(u.name))


func _draw_with(way: String, i: GeometryInstance3D, layer: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/figure_%s.gdshader" % way)
	i.material_override = m
	i.layers = 1 << (layer - 1)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.top_level = true # the dots are moved by the shader; the node stays at the origin
	i.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(i)
	_inst[way] = i
	_mat[way] = m


func _hull(joint: Node3D, pts: PackedVector3Array, bone: int) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 0b10 # people
	b.collision_mask = 0
	b.set_meta("echo_material", 4)
	b.set_meta("figure", self) # (whose it is, for who bumps into it: clear.gd)
	b.set_meta("bone", bone)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	b.add_child(cs)
	joint.add_child(b)


## Where every bone is now, as the shaders take it.
func _pose_rows() -> void:
	for i in joints.size():
		var t: Transform3D = joints[i].global_transform
		if i == 1 or i == 2: # breathing: the belly and the ribs fill, forward more than sideways
			t = t * Transform3D(Basis.from_scale(Vector3(1.0 + breath * 0.012, 1.0, 1.0 + breath * 0.03)), Vector3.ZERO)
		t = t * body.inv[i]
		var b := t.basis
		_rows[i * 3] = Vector4(b.x.x, b.y.x, b.z.x, t.origin.x)
		_rows[i * 3 + 1] = Vector4(b.x.y, b.y.y, b.z.y, t.origin.y)
		_rows[i * 3 + 2] = Vector4(b.x.z, b.y.z, b.z.z, t.origin.z)
	mouth = joints[4].global_transform * body.mouth


func _process(delta: float) -> void:
	if joints.is_empty() or not is_visible_in_tree():
		return
	_pose_rows()
	if hand_heat > 0.0:
		_mat.live.set_shader_parameter("hand_xf", (joints[4].global_transform * _hand).affine_inverse())
		_mat.live.set_shader_parameter("hand_k", hand_heat)
	for way in ["scan", "live", "heard", "stink", "black", "sighted", "hair"]: # (the breath hangs in the air)
		if _mat.has(way):
			_mat[way].set_shader_parameter("bones", _rows)
	for right in _step:
		_step[right].a = maxf(0.0, _step[right].a - delta * 2.6)
	_mat.heard.set_shader_parameter("step_l", _step[false])
	_mat.heard.set_shader_parameter("step_r", _step[true])
	for way in ["heard", "live", "breath"]:
		if _mat.has(way):
			_mat[way].set_shader_parameter("mouth", mouth)
			_mat[way].set_shader_parameter("blow", -joints[4].global_basis.z)
	for way in ["scan", "live"]:
		_mat[way].set_shader_parameter("jaw", -joints[5].rotation.x)


# --- What the senses tell it --------------------------------------------------

## The echo goes out: this is how they stood at that moment.
func capture(origin: Vector3, basis: Basis, depth: Texture2D, t0: float, c: Dictionary) -> void:
	_pose_rows()
	var m: ShaderMaterial = _mat.scan
	m.set_shader_parameter("bones", _rows)
	m.set_shader_parameter("caught", _rows.duplicate())
	m.set_shader_parameter("origin", origin)
	m.set_shader_parameter("basis_x", basis.x)
	m.set_shader_parameter("basis_z", basis.z)
	m.set_shader_parameter("scan_data", depth)
	m.set_shader_parameter("t0", t0)
	for k in c:
		m.set_shader_parameter(k, c[k])
	_captured = is_visible_in_tree() and global_position.distance_to(origin) < float(c.max_dist) + 1.2
	_stood = [joints[0].global_position, joints[4].global_position]
	_reached = t0 + global_position.distance_to(origin) / float(c.wave_speed)
	_left = 1.0
	_leaving = false


## Every frame, from the scanner: the echo's clock, how much of the last scan is left, fear.
func tick(now: float, fade: float, tremble: float) -> void:
	# The echo's light stays on them while they stay where it found them. When they get up or
	# walk off it slides off them: they are only what you hear of them again.
	if _captured and now > _reached + 0.4:
		if maxf(joints[0].global_position.distance_to(_stood[0]), joints[4].global_position.distance_to(_stood[1]) * 0.6) > 0.2:
			_leaving = true
		if _leaving:
			_left = maxf(0.0, _left - (now - _clock) / 0.7)
	fade *= _left
	seen = fade if _captured and now > _reached else 0.0
	if steady:
		tremble = 0.0
	_inst.scan.visible = _captured and fade > 0.0
	for way in ["scan", "live", "heard", "stink", "breath"]:
		if _mat.has(way):
			_mat[way].set_shader_parameter("now", now)
			_mat[way].set_shader_parameter("tremble", tremble)
	_clock = now
	_mat.scan.set_shader_parameter("fade", fade)
	_mat.live.set_shader_parameter("touch_k", clampf((_touch_until - now) / 0.5, 0.0, 1.0))


## You touch them, or they touch you: what is near that shows, spreading over the body from there.
func feel(at: Vector3, now: float, seconds: float, far := 0.8) -> void:
	_mat.live.set_shader_parameter("touch_at", at)
	_mat.live.set_shader_parameter("touch_far", far)
	_mat.live.set_shader_parameter("touch_t0", now)
	_touch_until = now + seconds


## The face as nobody should see it: lit from right under the chin.
func horror(on: float) -> void:
	_mat.live.set_shader_parameter("horror", on)


## What is making noise near them, as light (the same lights as the house's dots).
func set_ambient(pos: Array[Vector4], radius: PackedFloat32Array, lo: PackedVector3Array, hi: PackedVector3Array) -> void:
	_mat.live.set_shader_parameter("amb", pos)
	_mat.live.set_shader_parameter("amb_r", radius)
	_mat.live.set_shader_parameter("amb_lo", lo)
	_mat.live.set_shader_parameter("amb_hi", hi)


## How loud their voice is to you now (0..1). `behind`: there is a wall between you.
func set_voice(level: float, behind: bool) -> void:
	_mat.heard.set_shader_parameter("voice", level)
	_mat.heard.set_shader_parameter("behind", 1.0 if behind else 0.0)
	_mat.live.set_shader_parameter("voice", 0.0 if behind else level)


## How hard they breathe out right now (0..1): with a mouth like that, you see it.
func breathe_out(level: float) -> void:
	if not _mat.has("breath"):
		return
	var slot := int(floor(_clock * PUFF_RATE)) % PUFF_SLOTS
	if slot != _puff_slot:
		_puff_slot = slot
		_puff[slot] = 0.0
	_puff[slot] = maxf(_puff[slot], level)
	_mat.breath.set_shader_parameter("puff", _puff)


## How well you can smell them (0..1): the breath, the haze, and the colour of the dirt.
func set_smell(level: float) -> void:
	for way in ["scan", "live", "stink", "breath"]:
		if _mat.has(way):
			_mat[way].set_shader_parameter("smell", level * (foul if way == "breath" else reek))


## How much smoke there is between them and you.
func set_veil(thick: float) -> void:
	for way in ["live", "scan", "heard"]:
		if _mat.has(way):
			_mat[way].set_shader_parameter("veil", thick)


func set_rain(level: float) -> void:
	_mat.live.set_shader_parameter("rain", level)


## A step: the leg that made it shows, in the person's colour.
func flash_leg(right: bool, level: float, tint: Color) -> void:
	_step[right] = Color(tint.r, tint.g, tint.b, clampf(level * 1.6, 0.0, 1.5))


## A place on wet clothes where water gathers and lets go (world), or the chin's drool.
func drip_point(k: int) -> Vector3:
	var d: Array = body.drips[k % body.drips.size()]
	return joints[d[0]].global_transform * d[1]


# A hand has struck this face, flat. Heat is a thing you see: it stays there, and glows.
var hand_heat := 0.0            # how much of it is left (1: just now)


var _hand := Transform3D()      # the hand, as the head sees it


func strike(left_cheek: bool, eyes := Vector3.INF, turned := 0.0) -> void:
	var s := -1.0 if left_cheek else 1.0
	var flat := Vector3(s, 0.05, -0.3).normalized()
	if eyes != Vector3.INF: # as whoever watches will see it, when the head has turned
		var to: Vector3 = (joints[4].global_transform.affine_inverse() * eyes).normalized().rotated(Vector3.UP, -turned)
		flat = flat.lerp(to, 0.75).normalized()
	var along := Vector3(s * 0.1, 0.66, 0.75) # the fingers point back and up, past the ear
	along = (along - flat * along.dot(flat)).normalized()
	var across := along.cross(flat).normalized()
	_hand = Transform3D(Basis(across, along, across.cross(along)), body.mouth + Vector3(s * 0.058, 0.03, 0.062))
	hand_heat = 1.0
