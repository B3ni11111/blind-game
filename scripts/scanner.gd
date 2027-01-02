extends Node3D
## The echo: a 360 degree snapshot of the house, sent out from where you stand.
##
## The house has fixed dots (world_dots.gd): every surface carries its own dots, always in
## the same place, with close bright lines of dots on every sharp edge and corner. A click
## decides which of them light up. The rays are cast in every direction from your head (an
## equi-angular cube map, FACE_RES x FACE_RES per face) and only measure how far they went:
## a small depth cube map. The GPU then lights each fixed dot that was the nearest thing in
## its direction (a shadow-map test), when the wave reaches it (distance / WAVE_SPEED: one
## ring going out from you), as bright as its distance from you allows.
##
## Scans add up: the last SLOTS scans are all kept, so scanning again from the same place
## just scans again. They hold while you stand still; the moment you press a movement key
## they fade (gone FADE_TIME later). What you scanned is hidden behind walls once you have
## walked away (main.gd gives the blind view black occluders of the house).
##
## The capture is instant: at the click every person and every door is frozen (a still copy
## of its collision shapes on SNAP_LAYER) and the rays are cast against those copies, so a
## walking person shows in one pose even though the rays take a few ticks to cast.
##
## Things you can interact with (doors, the TV, the clock, anything you can pick up) get a
## detail pass (dots along their edges, rims and corners), and people show their own dots
## (figure.gd), in the pose they had at the click. Both go through the same depth test, so
## only what the wave reached shows. People show only from the latest scan.
##
## Shadows: surfaces hidden behind things (from where you stood) are not left black. The
## wave bounces: a few extra vantage points about a metre around you cast a thinner set of
## rays, and what they see that you could not shows up as smaller, much dimmer dots.

const FixedShader := preload("res://shaders/echo_fixed.gdshader")
const DetailShader := preload("res://shaders/echo_detail.gdshader")
const Outline := preload("res://scripts/outline.gd")
const WorldDots := preload("res://scripts/world_dots.gd")
const Dots := preload("res://scripts/dots.gd")
const NEAR := 2.2           # what is nearer than this in front of you lies flat on its surface (m, echo_fixed.gdshader)

const FACE_RES := 60            # rays per cube face side (6 * 60 * 60 = 21,600 rays)
const BUDGET_USEC := 6000       # raycasting time per physics tick (all rays done in ~0.2 s)
const WAVE_SPEED := 12.0        # metres per second: fast like sound (the 4 m edge in about 0.35 s)
const WAVE_DELAY := 0.05        # the click leaves you; the first rays are ahead of the ring by then
const COOLDOWN := 0.45
const MEMORY := 0.08            # what you remember of a click once its picture is gone (the walls, not the people)
const MAX_RANGE := 4.0          # how far your echo reaches (3.5 m + 15%)
const FADE_TIME := 0.6          # seconds from the first movement key press until a scan is gone
const NEVER := 1.0e9
const TOUCHES := 12             # touch patches at once (0 = the reaching hand)
const HAND_RADIUS := 0.75       # how wide the patch under your hand is
const SLOTS := 4                # scans kept at once (they add up)
const DOT_LAYER := 11           # visual layer the dots live on (blind mode renders only these)
const OCCLUDER_LAYER := 13      # visual layer of the black house that hides what is behind it
const LIVE_MASK := 0b11         # world (1) and people (2); not the player-only stair ramps (3)
const SNAP_LAYER := 4           # the frozen copies of people and doors
const RAY_MASK := 0b1001        # what the scan rays hit: the world and the frozen copies
const DETAIL_PER_OBJECT := 540
const DETAIL_MAX := 9000
const SHADOW_ORIGINS := 6       # extra vantage points that see round the things in the way
const SHADOW_RAYS := 2025       # rays from each
const SHADOW_MAX := 12150

## Cube faces as columns (right, up, forward). The shaders have the same table.
const FACES := [
	[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],   # front
	[Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)],   # left
	[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],   # right
	[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],   # back
	[Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],    # up
	[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)],  # down
]

var camera: Camera3D
var reach := MAX_RANGE           # (the menu's corridor is seen from further away)
var brief := 0.0                 # seconds until your own echo goes out by itself (0: it stays till you move)
var loud := 1.0                  # how much of it there is (0..1)
var _far := MAX_RANGE            # how far the one that is being cast carries
var _far_of := PackedFloat32Array([4.0, 4.0, 4.0, 4.0])
var exclude: Array[RID] = []
var _left_out: Array[RID] = []
var clock := 0.0

var _fixed: Array = []                           # the house's fixed dots, in blocks: [where (Vector3i), its points, its squares, its middle, half its size]
var outdoors := false                            # the rain is drawing the garden (weather.gd)
var _fixed_mat: Both
var _imgs: Array[Image] = []                     # per slot: the depth cube map
var _texs: Array[ImageTexture] = []
var _d_clouds: Array[MultiMeshInstance3D] = []   # per slot: detail dots of interactive things
var _d_mats: Array[ShaderMaterial] = []
var _s_clouds: Array[MultiMeshInstance3D] = []   # per slot: the dim dots that fill shadows
var _s_mats: Array[ShaderMaterial] = []
var _tremble := 0.0
var _dbuf := PackedFloat32Array()
var _sbuf := PackedFloat32Array()
var _detail_pts := {}                            # instance id -> points in the object's own space
var _d_ranges: Array[Dictionary] = []            # per slot: instance id -> [its first dot, how many]
var _s_origins: Array[Vector3] = []
var _s_k := 0
var _s_r := 0
var _s_count := 0
var _cur := 0
var _dirs := PackedVector3Array()   # unit ray directions in scan space, indexed by ray id
var _order := PackedInt32Array()    # cast order: coarse subset first, randomly scattered

# per slot, as the fixed shader takes them
var _origins := PackedVector3Array()
var _bx := PackedVector3Array()
var _bz := PackedVector3Array()
var _t0s := PackedFloat32Array()
var _fades := PackedFloat32Array()
var _wet := Vector4.ZERO                # whose click each slot is (1: his)
var _slot_fade := PackedFloat32Array()  # when each slot started to fade (NEVER: holding)
var _slot_loud := PackedFloat32Array()  # how much there was of it to begin with
var _slot_used: Array[bool] = []

var _scanning := false
var _scan_start := -100.0
var _next := 0
var _origin := Vector3.ZERO
var _basis := Basis()
var _last_scan := -100.0
var _query := PhysicsRayQueryParameters3D.new()       # scan rays: world + frozen copies
var _live := PhysicsRayQueryParameters3D.new()        # checks made at the click: the live world
var _frozen: Array[RID] = []
var _touches: Array[Vector4] = []
var _touch_r := PackedFloat32Array()
var _touch_fall := PackedFloat32Array()


## `house` is the root of the level: its static bodies get the fixed dots.


## The house's dots have two materials, for the points and for what lies flat right in front of you.
class Both:
	var far := ShaderMaterial.new()
	var near := ShaderMaterial.new()
	func set_shader_parameter(what: StringName, value: Variant) -> void:
		far.set_shader_parameter(what, value)
		near.set_shader_parameter(what, value)



func setup(cam: Camera3D, exclude_rids: Array[RID], house: Node) -> void:
	add_to_group("scanner")
	camera = cam
	exclude = exclude_rids
	_build_dirs()
	_build_order()
	for i in TOUCHES:
		_touches.append(Vector4.ZERO)
		_touch_r.append(HAND_RADIUS)
		_touch_fall.append(1.0)
	_dbuf = _identity_buffer(DETAIL_MAX)
	_sbuf = _identity_buffer(SHADOW_MAX)
	for k in SLOTS:
		var img := Image.create(FACE_RES * 6, FACE_RES, false, Image.FORMAT_RGBAH)
		img.fill(Color(0, 0, 0, 0))
		_imgs.append(img)
		_texs.append(ImageTexture.create_from_image(img))
		_origins.append(Vector3.ZERO)
		_bx.append(Vector3.RIGHT)
		_bz.append(Vector3.BACK)
		_t0s.append(-100.0)
		_fades.append(0.0)
		_slot_fade.append(NEVER)
		_slot_loud.append(1.0)
		_slot_used.append(false)
		var dmat := _detail_mat(k, 1.0, 1.0, true)
		_d_clouds.append(_instance(_cloud(DETAIL_MAX), dmat))
		_d_mats.append(dmat)
		_d_ranges.append({})
		var smat := _detail_mat(k, 0.2, 0.7, false)
		_s_clouds.append(_instance(_cloud(SHADOW_MAX), smat))
		_s_mats.append(smat)
	# the fixed dots of the house
	var began := Time.get_ticks_msec()
	var dots := {"parts": {}, "count": 0}
	if DisplayServer.get_name() != "headless": # (nobody will see them: a test)
		dots = WorldDots.build(house, func(b: Node) -> bool:
			return b.is_in_group("interactive") or _is_person(b) or b.has_meta("own"))
	_fixed_mat = Both.new()
	_fixed_mat.far.shader = FixedShader
	_fixed_mat.near.shader = Dots.squares(FixedShader)
	for k in SLOTS:
		_fixed_mat.set_shader_parameter("scan%d" % k, _texs[k])
	_fixed_mat.set_shader_parameter("face_res", FACE_RES)
	_fixed_mat.set_shader_parameter("wave_speed", WAVE_SPEED)
	_fixed_mat.set_shader_parameter("texel_angle", deg_to_rad(90.0 / FACE_RES))
	_push_slots()
	for part: Vector3i in dots.parts:
		var both := _block(dots.parts[part])
		var box := AABB(Vector3(part.x * WorldDots.BLOCK, -0.3 if part.y == 0 else 2.5, part.z * WorldDots.BLOCK), Vector3(WorldDots.BLOCK, 3.2, WorldDots.BLOCK)).grow(0.25)
		for i: GeometryInstance3D in both:
			i.custom_aabb = box
		_fixed.append([part, both[0], both[1], box.get_center(), box.size * 0.5])
	print("echo: %d fixed dots (%.1f s)" % [dots.count, (Time.get_ticks_msec() - began) / 1000.0])
	for g in get_tree().get_nodes_in_group("own_dots"):
		_own_dots(g)

	_query.collision_mask = RAY_MASK
	_query.exclude = exclude
	_live.collision_mask = LIVE_MASK
	_live.exclude = exclude
	# Work out the structure dots of everything interactive now, not on the first click.
	for node in get_tree().get_nodes_in_group("interactive"):
		_object_points(node)


## Things that can go away, or move (your gate): fixed dots of their own, which are theirs to hide.
func _own_dots(root: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var dots := WorldDots.build(root, func(_b: Node) -> bool: return false)
	for part: Vector3i in dots.parts:
		for i: GeometryInstance3D in _block(dots.parts[part]):
			i.reparent(root, false)
			i.global_transform = Transform3D.IDENTITY
			i.set_meta("dots", true) # (they go where it goes: story/stage.gd, story/rain.gd)


## The dots of one part of the house: all of them as points, and those on a surface once more as squares.
func _block(p: WorldDots.Part) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p.at
	a[Mesh.ARRAY_NORMAL] = p.out
	a[Mesh.ARRAY_CUSTOM0] = p.mat
	var far := MeshInstance3D.new()
	far.mesh = ArrayMesh.new()
	far.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Dots.square()
	mm.instance_count = p.flat.size() / 4
	if mm.instance_count:
		mm.buffer = p.flat.to_byte_array().to_float32_array()
	return [_shows(far, _fixed_mat.far), _instance(mm, _fixed_mat.near)]


## The echo goes through these (the wardrobe you are in) until it is told otherwise.
func leave_out(more: Array[RID]) -> void:
	_left_out = more
	_query.exclude = exclude + more
	_live.exclude = exclude + more


func _is_person(n: Node) -> bool:
	for p in get_tree().get_nodes_in_group("people"):
		if (p as Node).is_ancestor_of(n):
			return true
	return false


func _identity_buffer(n: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n * 16)
	for i in n:
		b[i * 16] = 1.0
		b[i * 16 + 5] = 1.0
		b[i * 16 + 10] = 1.0
	return b


func _cloud(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Dots.point()
	mm.instance_count = n
	mm.visible_instance_count = 0
	return mm


## A material for detail / shadow / people dots of slot k. `depth_test`: only dots the
## wave reached from where you stood (the slot's depth cube map) light up.
func _detail_mat(k: int, strength: float, size_mul: float, depth_test: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DetailShader
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("size_mul", size_mul)
	m.set_shader_parameter("fade", 0.0)
	m.set_shader_parameter("depth_test", depth_test)
	m.set_shader_parameter("scan_data", _texs[k])
	m.set_shader_parameter("face_res", FACE_RES)
	m.set_shader_parameter("texel_angle", deg_to_rad(90.0 / FACE_RES))
	m.set_shader_parameter("max_dist", reach)
	return m


func _instance(mm: MultiMesh, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	return _shows(inst, mat)


func _shows(inst: GeometryInstance3D, mat: ShaderMaterial) -> GeometryInstance3D:
	inst.material_override = mat
	inst.layers = 1 << (DOT_LAYER - 1)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.top_level = true
	inst.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
	add_child(inst)
	return inst


func _push_slots() -> void:
	_fixed_mat.set_shader_parameter("origin", _origins)
	_fixed_mat.set_shader_parameter("max_dist", _far_of)
	_fixed_mat.set_shader_parameter("wet", _wet)
	_fixed_mat.set_shader_parameter("basis_x", _bx)
	_fixed_mat.set_shader_parameter("basis_z", _bz)
	_fixed_mat.set_shader_parameter("t0", _t0s)
	_fixed_mat.set_shader_parameter("fade", _fades)


## Equi-angular cube map: rays are spread almost evenly over the sphere.
## Ray id = face * R*R + j * R + i (the data texture uses x = face * R + i, y = j).
func _build_dirs() -> void:
	_dirs.resize(6 * FACE_RES * FACE_RES)
	for f in 6:
		var right: Vector3 = FACES[f][0]
		var up: Vector3 = FACES[f][1]
		var fwd: Vector3 = FACES[f][2]
		for j in FACE_RES:
			var v := tan(((j + 0.5) / FACE_RES * 2.0 - 1.0) * PI / 4.0)
			for i in FACE_RES:
				var u := tan(((i + 0.5) / FACE_RES * 2.0 - 1.0) * PI / 4.0)
				_dirs[(f * FACE_RES + j) * FACE_RES + i] = (right * u - up * v + fwd).normalized()


## The wave goes out in all directions at once, so rays are cast in a random scatter, a
## coarse subset (1 in 16) first, then 1 in 4, then the rest. By the time the wave has
## reached a few metres the whole sphere already has a thin layer of dots, and it fills in.
func _build_order() -> void:
	var passes: Array = [[], [], []]
	for f in 6:
		for j in FACE_RES:
			for i in FACE_RES:
				var id := (f * FACE_RES + j) * FACE_RES + i
				var p := 2
				if i % 4 == 0 and j % 4 == 0:
					p = 0
				elif i % 2 == 0 and j % 2 == 0:
					p = 1
				passes[p].append(id)
	seed(7)
	_order = PackedInt32Array()
	for p in passes:
		p.shuffle()
		for id in p:
			_order.append(id)



## Wipe every scan (used by tests).
func clear() -> void:
	_scanning = false
	_thaw()
	for k in SLOTS:
		_slot_used[k] = false
		_fades[k] = 0.0
	_push_slots()


func can_scan() -> bool:
	return clock - _last_scan >= COOLDOWN


## Your click. Or, with `from`, the echo of something else: from there, `far` metres round, and only
## for `hold` seconds. (What it throws a shadow of includes you.)
func scan(from := Vector3.INF, far := 0.0, hold := 0.0, his := 0.0) -> bool:
	var yours := from == Vector3.INF
	if not can_scan() if yours else _scanning:
		return false
	# Scans add up: this one takes the oldest slot; the others stay as they are.
	_cur = (_cur + 1) % SLOTS
	if yours:
		_last_scan = clock
	_scan_start = clock
	_scanning = true
	_next = 0
	_origin = camera.global_position if yours else from
	_far = reach if yours else far
	_far_of[_cur] = _far
	_wet[_cur] = his
	# Yaw only: the cube is aligned with the body, so "front" is where you face.
	_basis = Basis(Vector3.UP, camera.global_rotation.y)
	_freeze()
	if not yours:
		_freeze_you()
	_query.from = _origin
	_live.from = _origin
	_imgs[_cur].fill(Color(0, 0, 0, 0))
	_texs[_cur].update(_imgs[_cur])
	_origins[_cur] = _origin
	_bx[_cur] = _basis.x
	_bz[_cur] = _basis.z
	_t0s[_cur] = _wave_t0()
	_slot_fade[_cur] = clock + (brief if yours else hold) if brief > 0.0 or not yours else NEVER
	_slot_used[_cur] = true
	_slot_loud[_cur] = loud if yours else 1.0
	_fades[_cur] = _slot_loud[_cur]
	_push_slots()
	for m in [_d_mats[_cur], _s_mats[_cur]]:
		m.set_shader_parameter("origin", _origin)
		m.set_shader_parameter("max_dist", _far)
		m.set_shader_parameter("basis_x", _basis.x)
		m.set_shader_parameter("basis_z", _basis.z)
	for fig in get_tree().get_nodes_in_group("figures"):
		fig.capture(_origin, _basis, _texs[_cur], _wave_t0(), {"max_dist": _far, "wave_speed": WAVE_SPEED,
			"face_res": FACE_RES, "texel_angle": deg_to_rad(90.0 / FACE_RES)})
	_build_detail()
	_build_shadow_origins()
	_s_k = 0
	_s_r = 0
	_s_count = 0
	_s_clouds[_cur].multimesh.visible_instance_count = 0
	return true


## The extra vantage points: about a metre to each side, in front and behind, and two
## diagonals, pulled in if a wall or person is in the way.
func _build_shadow_origins() -> void:
	_s_origins.clear()
	var space := get_world_3d().direct_space_state
	var right := _basis.x
	var fwd := -_basis.z
	var offsets: Array[Vector3] = [right * 1.1, -right * 1.1, fwd * 1.1, -fwd * 1.1,
		(right + fwd) * 1.3, -(right + fwd) * 1.3]
	for off in offsets:
		var arm := off.length()
		_live.to = _origin + off
		var hit := space.intersect_ray(_live)
		if not hit.is_empty():
			arm = maxf(_origin.distance_to(hit.position) - 0.25, 0.2)
		_s_origins.append(_origin + off.normalized() * arm)


## Detail pass: dots along the structure of each interactive thing in range. The shader
## keeps only the dots the wave actually reached.
func _build_detail() -> void:
	var n := 0
	var t0 := _wave_t0()
	_d_ranges[_cur].clear()
	for node in get_tree().get_nodes_in_group("interactive"):
		var body := node as CollisionObject3D
		if body == null or body.collision_layer == 0: # (held things have no layer)
			continue
		var xf := body.global_transform
		if xf.origin.distance_to(_origin) > _far + 1.0:
			continue
		var mat_id := float(body.get_meta("echo_material", 1))
		var first := n
		for w in xf * _object_points(body):
			var dist := _origin.distance_to(w)
			if dist > _far:
				continue
			if n >= DETAIL_MAX:
				break
			var o := n * 16 # (as in _put: here it is thousands of them, on every click)
			_dbuf[o + 3] = w.x
			_dbuf[o + 7] = w.y
			_dbuf[o + 11] = w.z
			_dbuf[o + 12] = t0 + dist / WAVE_SPEED
			_dbuf[o + 13] = mat_id
			_dbuf[o + 14] = randf()
			_dbuf[o + 15] = dist
			n += 1
		_d_ranges[_cur][body.get_instance_id()] = [first, n - first, xf, []]
	var mm := _d_clouds[_cur].multimesh
	mm.buffer = _dbuf
	mm.visible_instance_count = n


## This thing is not where the echo found it any more (a door that swings, something you picked
## up): what the echo showed of it goes out. You feel or hear where it went.
func forget(body: Node) -> void:
	for k in SLOTS:
		_forget_in(k, body.get_instance_id())


func _forget_in(k: int, id: int) -> void:
	if not _d_ranges[k].has(id):
		return
	var r: Array = _d_ranges[k][id]
	for i in r[1]:
		_d_clouds[k].multimesh.set_instance_custom_data(r[0] + i, Color(NEVER, 1, 0, 0))
	for i in r[3]: # (and what came back round the corner from it)
		_s_clouds[k].multimesh.set_instance_custom_data(i, Color(NEVER, 1, 0, 0))
		if k == _cur:
			_sbuf[i * 16 + 12] = NEVER
	_d_ranges[k].erase(id)


## Whatever moves, whoever moves it: its light does not stay behind.
func _what_has_moved() -> void:
	for k in SLOTS:
		if not _slot_used[k]:
			continue
		for id: int in _d_ranges[k].keys():
			var b := instance_from_id(id) as Node3D
			var was: Transform3D = _d_ranges[k][id][2]
			if b == null or not b.is_visible_in_tree() or b.global_position.distance_squared_to(was.origin) > 0.00015 or b.global_basis.x.dot(was.basis.x) < 0.9985 * was.basis.x.length_squared() \
					or b.global_basis.y.dot(was.basis.y) < 0.9985 * was.basis.y.length_squared():
				_forget_in(k, id)


## Something is in a hand from now on (held.gd): what the last echo showed of it goes with it.
func hand_over(fig: Node) -> void:
	forget(fig.thing)
	if _slot_used[_cur]:
		fig.capture(_origins[_cur], Basis(_bx[_cur], Vector3.UP, _bz[_cur]), _texs[_cur], _t0s[_cur], {"max_dist": _far_of[_cur], "wave_speed": WAVE_SPEED,
			"face_res": FACE_RES, "texel_angle": deg_to_rad(90.0 / FACE_RES)})
		fig.tick(clock, _fades[_cur], _tremble)


func _put(buf: PackedFloat32Array, n: int, w: Vector3, dist: float, mat_id: float) -> void:
	var o := n * 16
	buf[o + 3] = w.x
	buf[o + 7] = w.y
	buf[o + 11] = w.z
	buf[o + 12] = _wave_t0() + dist / WAVE_SPEED
	buf[o + 13] = mat_id
	buf[o + 14] = randf()
	buf[o + 15] = dist


## You are touching this person (or they are touching you): touch is visual, so for `seconds` you have
## what is near that, in dots, spreading over the body from there. Their face, only they can show you:
## with their voice.
func feel(person: Node3D, touch_at: Vector3, seconds: float, at_once := false, far := 0.8) -> void:
	person.figure.feel(touch_at, clock - (2.0 if at_once else 0.0), seconds, far)
	person.figure._touch_until = clock + seconds


# --- The frozen moment ------------------------------------------------------
# Every person and every door is copied, as it is at the click, into still bodies on
# SNAP_LAYER. The scan rays hit only the world and these copies, so nothing that moves
# while the rays are being cast can smear. A copy carries the original node's id, so a hit
# reads the original's echo material. The copies are removed once the scan is cast.

func _freeze() -> void:
	_thaw()
	var space_rid := get_world_3d().space
	var ex: Array[RID] = exclude + _left_out
	var movers: Array = []
	for person in get_tree().get_nodes_in_group("people"):
		movers.append_array((person as Node).find_children("*", "StaticBody3D", true, false))
	for node in get_tree().get_nodes_in_group("interactive"):
		if node is StaticBody3D and node.has_meta("open_deg"): # a door panel
			movers.append(node)
	for m in movers:
		var body := m as CollisionObject3D
		if body.collision_layer == 0:
			continue
		var xf := body.global_transform
		var inv := xf.affine_inverse()
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_collision_layer(b, 1 << (SNAP_LAYER - 1))
		PhysicsServer3D.body_set_collision_mask(b, 0)
		PhysicsServer3D.body_attach_object_instance_id(b, body.get_instance_id())
		for c in body.get_children():
			var cs := c as CollisionShape3D
			if cs and cs.shape and not cs.disabled:
				PhysicsServer3D.body_add_shape(b, cs.shape.get_rid(), inv * cs.global_transform)
		PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
		PhysicsServer3D.body_set_space(b, space_rid)
		_frozen.append(b)
		if body.collision_layer & 1:
			ex.append(body.get_rid()) # the live door: its frozen copy stands in for it
	_query.exclude = ex


func _thaw() -> void:
	for b in _frozen:
		PhysicsServer3D.free_rid(b)
	_frozen.clear()
	_query.exclude = exclude + _left_out




## Fear: every dot shakes (0 = still .. 1 = terror).
func set_tremble(v: float) -> void:
	_tremble = v
	_fixed_mat.set_shader_parameter("tremble", v)
	for k in SLOTS:
		_d_mats[k].set_shader_parameter("tremble", v)
		_s_mats[k].set_shader_parameter("tremble", v)


## What is making noise right now, as light on the dots round it (sound_sight.gd, every frame).
func set_ambient(pos: Array[Vector4], radius: PackedFloat32Array, lo: PackedVector3Array, hi: PackedVector3Array) -> void:
	_fixed_mat.set_shader_parameter("amb", pos)
	_fixed_mat.set_shader_parameter("amb_r", radius)
	_fixed_mat.set_shader_parameter("amb_lo", lo)
	_fixed_mat.set_shader_parameter("amb_hi", hi)
	for fig in get_tree().get_nodes_in_group("figures"):
		fig.set_ambient(pos, radius, lo, hi)


## Your reaching hand: the patch of surface around `pos` shows (strength 0..1).
func set_touch(pos: Vector3, strength: float) -> void:
	_touches[0] = Vector4(pos.x, pos.y, pos.z, strength)


## A touch that is over at once (a footfall, something you bumped into): the patch of
## surface `radius` wide around `pos` shows, then dies away over `seconds`.
func add_touch(pos: Vector3, radius: float, seconds: float) -> void:
	var k := 1
	for i in range(1, TOUCHES): # the weakest slot
		if _touches[i].w < _touches[k].w:
			k = i
	_touches[k] = Vector4(pos.x, pos.y, pos.z, 1.0)
	_touch_r[k] = radius
	_touch_fall[k] = 1.0 / maxf(seconds, 0.05)


## A loud place is a bright place: how much of a light its noise is (0..1).
func set_loud(k: float) -> void:
	_fixed_mat.set_shader_parameter("loud", k)
	for fig in get_tree().get_nodes_in_group("figures"):
		fig._mat.live.set_shader_parameter("loud", k)


## You stand in the way of somebody else's echo: a girl with two bunches, as far as it can tell.
var _you: Array = []
func _freeze_you() -> void:
	var me: Node3D = camera.get_parent()
	var up := camera.global_position.y - me.global_position.y
	_you = [[_ball(0.1), Vector3(0, up + 0.02, 0)], [_ball(0.055), Vector3(-0.135, up + 0.01, 0.03)], [_ball(0.055), Vector3(0.135, up + 0.01, 0.03)],
		[_rod(0.042, 0.2), Vector3(0, up - 0.12, 0)], [_rod(0.062, 0.34), Vector3(0, up - 0.24, 0), PI / 2.0], [_rod(0.125, 0.52), Vector3(0, up - 0.42, 0)]]
	if up > 1.1:
		for s in [-1, 1]:
			_you.append([_rod(0.055, up - 0.55), Vector3(s * 0.07, (up - 0.55) / 2.0, 0)])
			_you.append([_rod(0.036, 0.5), Vector3(s * 0.2, up - 0.45, 0)])
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(b, 1 << (SNAP_LAYER - 1))
	PhysicsServer3D.body_set_collision_mask(b, 0)
	PhysicsServer3D.body_attach_object_instance_id(b, me.get_instance_id())
	for s in _you:
		PhysicsServer3D.body_add_shape(b, s[0].get_rid(), Transform3D(Basis(Vector3.BACK, s[2] if s.size() > 2 else 0.0), s[1]))
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(Vector3.UP, me.global_rotation.y), me.global_position))
	PhysicsServer3D.body_set_space(b, get_world_3d().space)
	_frozen.append(b)


static func _ball(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


static func _rod(r: float, long: float) -> CapsuleShape3D:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = maxf(long, r * 2.0)
	return s


func _wave_t0() -> float:
	return _scan_start + WAVE_DELAY


# --- Holding the picture ----------------------------------------------------
# Scans hold while you stand still (looking around is fine). The moment you press a
# movement key they start to fade, and are gone FADE_TIME later, however far you walk.

## Start fading every scan now (a movement key was pressed). `only_finished`: only scans
## whose wave is already out (used while a movement key is held: a scan made on the move
## still shows once, then fades).
func start_fade(only_finished := false) -> void:
	for k in SLOTS:
		if not _slot_used[k] or _slot_fade[k] < NEVER:
			continue
		if only_finished and clock < _t0s[k] + _far_of[k] / WAVE_SPEED:
			continue
		_slot_fade[k] = clock


## A room comes apart, and there is nothing else in the world (scripts/trip.gd). `from`, `to`: its
## corners (the same twice: it is over).
var _trip_box := AABB()

func comes_apart(from: Vector3, to: Vector3) -> void:
	_trip_box = AABB(from, to - from)
	_fixed_mat.set_shader_parameter("trip_lo", from)
	_fixed_mat.set_shader_parameter("trip_hi", to)
	_fixed_mat.set_shader_parameter("trip_on", 1.0 if from != to else 0.0)


## A board is out of the floor: there is nothing there. (No length: it is back.)
func hole(at: Vector3, half: Vector2) -> void:
	_fixed_mat.set_shader_parameter("hole_at", at)
	_fixed_mat.set_shader_parameter("hole", half)


## The whole house at once, seen from outside it: its edges, very faintly, and nothing is hidden by a wall.
var _whole := 0.0

func set_whole(k: float) -> void:
	_whole = k
	_fixed_mat.set_shader_parameter("whole", k)


## Smoke hides everything you hear and feel the warmth of, more the further away it is. An echo goes through.
func set_smoke(k: float) -> void:
	_fixed_mat.set_shader_parameter("smoke", k)


func let_go(open: float, bare: float, beat: float) -> void:
	_fixed_mat.set_shader_parameter("trip", open)
	_fixed_mat.set_shader_parameter("trip_bare", bare)
	_fixed_mat.set_shader_parameter("trip_beat", beat)


## Only the blocks that could be in view are drawn: another floor only from the stairs (or its
## walls from the garden), the garden only when you can be in it.
func _choose_blocks() -> void:
	_choose_far()
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		eye = camera
	var from := eye.global_position
	var ahead := -eye.global_basis.z.normalized()
	var wide := ahead.abs()
	for f in _fixed: # (flat on their surface: only where something of the block is so near. A room that lets go comes near by itself)
		f[2].visible = f[1].visible and (_trip_box.size.x > 0.0 or ahead.dot(f[3] - from) - wide.dot(f[4]) < NEAR)


func _choose_far() -> void:
	var at := camera.global_position
	var out := at.z > 3.2
	var far := roundi(at.x / 60.0) # (the house, the school, and the last room are a long way from each other)
	var away := at.z > 15.0 and far == 0 # out on the road: only what is near
	for f in _fixed:
		var part: Vector3i = f[0]
		if away and _whole <= 0.0 and _trip_box.size.x <= 0.0:
			var mid := (Vector2(part.x, part.z) + Vector2(0.5, 0.5)) * WorldDots.BLOCK
			f[1].visible = roundi(mid.x / 60.0) == 0 and mid.distance_to(Vector2(at.x, at.z)) < (22.0 if part.z >= 2 and part.y == 0 else 15.0)
			continue
		if _trip_box.size.x > 0.0:
			var a := Vector3(part.x, 0, part.z) * WorldDots.BLOCK
			f[1].visible = part.y == (1 if _trip_box.position.y > 2.0 else 0) and a.x < _trip_box.end.x + 0.2 and a.x + WorldDots.BLOCK > _trip_box.position.x - 0.2 \
				and a.z < _trip_box.end.z + 0.2 and a.z + WorldDots.BLOCK > _trip_box.position.z - 0.2
			continue
		if _whole > 0.0:
			f[1].visible = roundi(part.x * WorldDots.BLOCK / 60.0) == 0 and not (part.y == 0 and part.z >= 2)
			continue
		if roundi(part.x * WorldDots.BLOCK / 60.0) != far:
			f[1].visible = false
			continue
		if far > 0:
			f[1].visible = true
			continue
		var garden := part.y == 0 and part.z >= 2 # (z 7.2 and on: nothing of the house reaches there)
		var show := outdoors or out or at.z > 2.0 if garden else true
		if part.y == 1 and at.y < 2.6:
			show = outdoors or out or at.x > 9.5
		elif part.y == 0 and at.y > 3.0:
			show = at.x > 9.5 and part.x >= 2
		f[1].visible = show


func _process(delta: float) -> void:
	clock += delta
	_what_has_moved()
	_choose_blocks()
	for i in range(1, TOUCHES):
		_touches[i].w = maxf(0.0, _touches[i].w - delta * _touch_fall[i])
	_fixed_mat.set_shader_parameter("touches", _touches)
	_fixed_mat.set_shader_parameter("touch_r", _touch_r)
	var kept := PackedFloat32Array()
	for k in SLOTS:
		var f := 0.0
		if _slot_used[k]:
			f = 1.0 - smoothstep(_slot_fade[k], _slot_fade[k] + FADE_TIME, clock)
			f *= _slot_loud[k]
		kept.append(maxf(f, MEMORY * _slot_loud[k]) if _slot_used[k] else 0.0)
		_fades[k] = f
		_d_mats[k].set_shader_parameter("fade", f)
		_s_mats[k].set_shader_parameter("fade", f)
		_d_mats[k].set_shader_parameter("now", clock)
		_s_mats[k].set_shader_parameter("now", clock)
	for fig in get_tree().get_nodes_in_group("figures"):
		fig.tick(clock, _fades[_cur], _tremble)
	_fixed_mat.set_shader_parameter("fade", kept)
	_fixed_mat.set_shader_parameter("now", clock)


func _physics_process(_delta: float) -> void:
	if not _scanning:
		return
	var space := get_world_3d().direct_space_state
	var img := _imgs[_cur]
	var t0 := Time.get_ticks_usec()
	var total := _order.size()
	var r := FACE_RES
	while _next < total:
		var id := _order[_next]
		_next += 1
		var dir := _basis * _dirs[id]
		_query.to = _origin + dir * _far
		var hit := space.intersect_ray(_query)
		var f := id / (r * r)
		var rem := id % (r * r)
		var px := f * r + rem % r
		var py := rem / r
		if hit.is_empty():
			img.set_pixel(px, py, Color(0, 0, 0, 1)) # cast, nothing came back
		else:
			img.set_pixel(px, py, Color(_origin.distance_to(hit.position), 0, 0, 1))
		if (_next & 31) == 0 and Time.get_ticks_usec() - t0 > BUDGET_USEC:
			break
	_texs[_cur].update(img)
	if _next >= total:
		_cast_shadow(space, t0)


## Rays from the extra vantage points. Each uses its own slice of the scattered ray list,
## so together they cover the sphere; hits become dim dots lit when the bounced wave arrives.
func _cast_shadow(space: PhysicsDirectSpaceState3D, t0: int) -> void:
	var p1_start := 6 * (FACE_RES / 4) * (FACE_RES / 4)  # where the "1 in 4" pass starts in _order
	var p2_start := 6 * (FACE_RES / 2) * (FACE_RES / 2)  # where the rest starts
	var slice1 := (p2_start - p1_start) / SHADOW_ORIGINS
	var changed := false
	var mm := _s_clouds[_cur].multimesh
	while _s_k < _s_origins.size():
		var o: Vector3 = _s_origins[_s_k]
		_query.from = o
		var path0 := _origin.distance_to(o)
		while _s_r < SHADOW_RAYS:
			var r := _s_r
			_s_r += 1
			var slot := p1_start + _s_k * slice1 + r if r < slice1 else p2_start + _s_k * 1350 + (r - slice1)
			var dir := _basis * _dirs[_order[slot]]
			_query.to = o + dir * _far
			var hit := space.intersect_ray(_query)
			if not hit.is_empty() and _s_count < SHADOW_MAX and hit.collider.get_meta("echo_material", 1) != 4:
				var p: Vector3 = hit.position
				var w := _s_count * 16
				_sbuf[w + 3] = p.x
				_sbuf[w + 7] = p.y
				_sbuf[w + 11] = p.z
				_sbuf[w + 12] = _wave_t0() + (path0 + o.distance_to(p)) / WAVE_SPEED + 0.04
				_sbuf[w + 13] = 1.0
				_sbuf[w + 14] = randf()
				_sbuf[w + 15] = _origin.distance_to(p)
				if _d_ranges[_cur].has(hit.collider_id):
					_d_ranges[_cur][hit.collider_id][3].append(_s_count)
				_s_count += 1
				changed = true
			if (_s_r & 31) == 0 and Time.get_ticks_usec() - t0 > BUDGET_USEC:
				if changed:
					mm.buffer = _sbuf
					mm.visible_instance_count = _s_count
				_query.from = _origin
				return
		_s_k += 1
		_s_r = 0
	if changed:
		mm.buffer = _sbuf
		mm.visible_instance_count = _s_count
	_query.from = _origin
	_scanning = false
	_thaw()


## The blind view draws the house in plain black (depth only, in effect), so echo dots
## behind a wall from where you are now are hidden: once you walk into another room you no
## longer see the room you scanned through the wall. Not for things you can pick up (you
## carry them). People hide what is behind them too, with their own black body (figure.gd):
## in front of a wall the rain or the TV lights, a silent man is a hole in the light.
static func build_occluders(root: Node) -> void:
	var black := ShaderMaterial.new()
	black.shader = preload("res://shaders/occluder.gdshader")
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var body := mi.get_parent()
		if body.is_in_group("grabbable") or body.get_parent().is_in_group("grabbable"):
			continue
		var occ := MeshInstance3D.new()
		occ.mesh = mi.mesh
		occ.material_override = black
		occ.layers = 1 << (OCCLUDER_LAYER - 1)
		occ.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(occ)


## The structure dots of a thing, in its own space, cached (see outline.gd).
func _object_points(body: Node3D) -> PackedVector3Array:
	var key := body.get_instance_id()
	if _detail_pts.has(key):
		return _detail_pts[key]
	var pts := Outline.structure_points(body, DETAIL_PER_OBJECT)
	_detail_pts[key] = pts
	return pts


