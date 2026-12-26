extends Node3D
## The best thing you ever ate (story/supper.gd). You see it where you have it, like every taste (taste.gd);
## but this one does not stay down there. Everything round you goes out, and
##   half an orange   comes out of your mouth, as big as a sun: rind, pith, pieces, every drop lit from
##                    behind (shaders/feast.gdshader). When it bursts, the white skins between the pieces are
##   a tree           the one it came from: it grows out of your plate, over you, with oranges like lamps,
##                    and it flowers (tools/gen_tree.mjs, shaders/orchard.gdshader)
## You swallow, and all of it goes back to where it came from.

const SunLook := preload("res://shaders/feast.gdshader")
const TreeLook := preload("res://shaders/orchard.gdshader")
const SoundSight := preload("res://scripts/sound_sight.gd")
const DOWN := 1.5                # how long it takes to go down (s)

static var _grown: MultiMesh

var main: Node3D
var showing := false
var dark := 0.0                  # how much of everything else is gone (0..1)
var wide := 0.0                  # how big the orange is (1: half as high as the picture)
var lit := 0.0                   # how many of its pieces there are (0..1)
var burst := 0.0                 # the drops go, one after another
var wood := 0.0                  # how far the tree has grown...
var fruit := 0.0                 # ...how many of its oranges there are
var bloom := 0.0
var falling := 0.0               # petals
var _t := 0.0
var _bit := [-99.0, -99.0, -99.0, -99.0] # when you bit, the last four times
var _went := -1.0                # when you swallowed
var _sun: MeshInstance3D
var _tree: MultiMeshInstance3D
var _look: ShaderMaterial
var _leaf: ShaderMaterial
var _saw := 0                    # what your camera sees when it is not this


func setup(m: Node3D) -> void:
	main = m
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_sun = MeshInstance3D.new()
	_sun.mesh = quad
	_look = _wear(_sun, SunLook, 10)
	_tree = MultiMeshInstance3D.new()
	_leaf = _wear(_tree, TreeLook, 11)


func _wear(i: GeometryInstance3D, look: Shader, first: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = look
	m.render_priority = first
	i.material_override = m
	i.layers = 1 << (SoundSight.LAYER - 1)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-300, -300, -300), Vector3(600, 600, 600))
	i.visible = false
	add_child(i)
	return m


## It takes a moment to read: in the black at the beginning of the chapter.
static func prepare() -> void:
	if _grown:
		return
	var f := FileAccess.open("res://models/orange.tree", FileAccess.READ)
	if f == null:
		push_error("no tree: node tools/gen_tree.mjs")
		return
	var n := f.get_32()
	var raw := f.get_buffer(f.get_length() - 4).decompress(n * 64, FileAccess.COMPRESSION_DEFLATE)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_grown = MultiMesh.new()
	_grown.transform_format = MultiMesh.TRANSFORM_3D
	_grown.use_custom_data = true
	_grown.mesh = quad
	_grown.instance_count = n
	_grown.buffer = raw.to_float32_array()


## Now it may begin. `root`: where the tree will stand.
func opens(root: Vector3, turned := 0.0) -> void:
	prepare()
	stops()
	_tree.multimesh = _grown
	_leaf.set_shader_parameter("root", root)
	_leaf.set_shader_parameter("turned", turned)
	showing = true
	_t = 0.0


## A bite goes through all of it.
func bites() -> void:
	_bit.push_front(_t)
	_bit.resize(4)


## Down it goes. Returns how long that takes (s).
func goes_down() -> float:
	_went = _t
	create_tween().tween_property(self, "wide", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	return DOWN


## A cut: nothing of it is left.
func stops() -> void:
	showing = false
	for k in ["dark", "wide", "lit", "burst", "wood", "fruit", "bloom", "falling"]:
		set(k, 0.0)
	_bit = [-99.0, -99.0, -99.0, -99.0]
	_went = -1.0
	_sun.visible = false
	_tree.visible = false
	_only_this(false)


## (There is nothing else to see: then nothing else has to be drawn.)
func _only_this(on: bool) -> void:
	if on == (_saw != 0):
		return
	var cam: Camera3D = main.player.camera
	main.live.visible = not on
	if on:
		_saw = cam.cull_mask
		cam.cull_mask = 1 << (SoundSight.LAYER - 1)
	else:
		cam.cull_mask = _saw
		_saw = 0


func _process(delta: float) -> void:
	if not showing:
		return
	_t += delta
	_only_this(dark > 0.995)
	_sun.visible = dark > 0.002 or wide > 0.002
	_look.set_shader_parameter("dark", dark)
	_look.set_shader_parameter("wide", wide * (1.0 + 0.012 * sin(_t * 1.5)))
	_look.set_shader_parameter("lit", lit)
	_look.set_shader_parameter("burst", burst)
	_look.set_shader_parameter("lip", -0.86 if main.cinema.shut else -1.02)
	_look.set_shader_parameter("t", _t)
	_look.set_shader_parameter("bite", Vector4(_t - _bit[0], _t - _bit[1], _t - _bit[2], _t - _bit[3]))
	var gone := _t - _went if _went >= 0.0 else 0.0
	_tree.visible = wood > 0.002 and gone < DOWN + 0.3
	if not _tree.visible:
		return
	var mouth: Vector3 = main.player.camera.global_transform * Vector3(0, -0.12, -0.06)
	var waves := PackedVector4Array()
	for i in 4:
		waves.append(Vector4(mouth.x, mouth.y, mouth.z, _t - _bit[i]))
	_leaf.set_shader_parameter("wood", wood)
	_leaf.set_shader_parameter("fruit", fruit)
	_leaf.set_shader_parameter("bloom", bloom)
	_leaf.set_shader_parameter("falling", falling)
	_leaf.set_shader_parameter("mouth", mouth)
	_leaf.set_shader_parameter("gone", gone)
	_leaf.set_shader_parameter("t", _t)
	_leaf.set_shader_parameter("wave", waves)
