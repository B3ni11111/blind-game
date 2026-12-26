extends CompositorEffect
## What the eye keeps for a moment after it has gone: every picture leaves a trace, and the traces
## come nearer, turn, swim and change colour while they fade; and mirrors round the middle, as in a
## kaleidoscope (shaders/trails.glsl). It works on the world alone, before any words are put on it.
## Only a song does this (scripts/trip.gd). Off, it costs nothing.

const Code := preload("res://shaders/trails.glsl")

var stay := 0.0          # how much is left of a picture a sixtieth of a second later
var zoom := 1.0          # (all of these: in a sixtieth of a second)
var turn := 0.0
var hue := 0.0
var warp := 0.0
var split := 0.0
var folds := 6.0         # how many mirrors
var fold_k := 0.0        # and how much of it they are (0..1)
var fold_turn := 0.0
var pace := 1.0          # how fast time goes (letters.gd): slowly, a trace stays as much longer
var amount := 1.0
var vivid := 0.0         # how much stronger the colours are than they were
var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _eye: RID
var _tex: Array[RID] = [RID(), RID()]
var _size := Vector2i.ZERO
var _new := 0
var _was := 0


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	enabled = false
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_make)


func _make() -> void:
	_shader = _rd.shader_create_from_spirv(Code.get_spirv())
	_pipe = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_eye = _rd.sampler_create(s)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r in [_tex[0], _tex[1], _eye, _shader]: # (the pipeline goes with its shader)
			if r.is_valid():
				_rd.free_rid(r)


func _blank(size: Vector2i) -> void:
	_size = size
	var f := RDTextureFormat.new()
	f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	f.width = size.x
	f.height = size.y
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	for i in 2:
		if _tex[i].is_valid():
			_rd.free_rid(_tex[i])
		_tex[i] = _rd.texture_create(f, RDTextureView.new())
		_rd.texture_clear(_tex[i], Color(0, 0, 0, 1), 0, 1, 0, 1)


func _bind(kind: int, binding: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = kind
	u.binding = binding
	for id in ids:
		u.add_id(id)
	return u


func _render_callback(_type: int, data: RenderData) -> void:
	if not _pipe.is_valid():
		return
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var size := buffers.get_internal_size() if buffers else Vector2i.ZERO
	if size.x < 8 or size.y < 8:
		return
	var ms := Time.get_ticks_msec()
	if size != _size or ms - _was > 500: # (it was off: nothing is left of then)
		_blank(size)
	var f := clampf((ms - _was) * 0.06, 0.25, 4.0) * pace
	_was = ms
	var picture := buffers.get_color_layer(0)
	for last in 2:
		if last == 1:
			_new = 1 - _new
		var push := PackedFloat32Array([size.x, size.y, last, folds, fold_k, fold_turn, pow(stay, f), pow(zoom, f), turn * f, hue * f, warp * f, ms * 0.001,
			amount, split * f, vivid, 0.0]).to_byte_array()
		var uniforms := UniformSetCacheRD.get_cache(_shader, 0, [
			_bind(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, [picture]),
			_bind(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, [_tex[1 - _new]]),
			_bind(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 2, [_eye, _tex[_new]])])
		var list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(list, _pipe)
		_rd.compute_list_bind_uniform_set(list, uniforms, 0)
		_rd.compute_list_set_push_constant(list, push, push.size())
		_rd.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
		_rd.compute_list_end()
