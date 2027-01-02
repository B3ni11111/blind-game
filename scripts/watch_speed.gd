extends Node
## (Tests, `--times=<seconds>`: after that it says what it found, and ends.) How long a picture takes, moment
## by moment: the graphics chip by itself, the processor by itself, and both as they come. A moment is named
## after the picture a scene would take there; none is taken, because to save one takes longer than to draw
## ten. The slowest are said at the end, and every single jerk where it was.
## `--at=<moment>,<moment>`: these stand still, and it says what every layer of the picture costs there.
## `--ab=<folder>`: every moment (or only those) stands still and is drawn by turns as it is and with the
## shaders in that folder (whole ones, without #include): are they faster, and is it still the same picture?
## (Folders in that folder: one after the other. With `--layers` it also says what every layer costs.)

const SHOWN := 14
const JERK := 70.0               # a picture that stands still for so long is seen (ms)
var seconds := 55.0
var other := ""                  # (--ab)
var only: PackedStringArray = [] # (--at)
var main: Node3D
var _all := {}                   # moment -> [chip, processor, whole], a list of milliseconds each
var _rid: RID
var _was := 0
var _was_still := true           # it stood still for a measure (or has only begun)
var _theirs := {}                # a shader of ours -> theirs


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _was) / 1000.0
	_was = now
	if now > seconds * 1000000.0:
		set_process(false)
		_say()
		OS.kill(OS.get_process_id())
		return
	if get_tree().paused:
		return
	var moment: String = main.story.last_shot if main.story else ""
	if took > JERK and _was_still == false and main.cinema._black.color.a < 0.98:
		print("JERK %5d ms, %s, at %.1f s" % [took, moment if moment else "(at first)", now / 1000000.0])
	_was_still = false
	if took > 1000.0: # (a chapter being built)
		return
	if not _all.has(moment):
		_all[moment] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var l: Array = _all[moment]
	l[0].append(RenderingServer.viewport_get_measured_render_time_gpu(_rid))
	l[1].append(RenderingServer.viewport_get_measured_render_time_cpu(_rid) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	l[2].append(took)


func _exit_tree() -> void:
	if is_processing(): # (the chapter was shorter)
		_say()


func _say() -> void:
	var rows := []
	for m in _all:
		var l: Array = _all[m]
		if l[2].size() < 5:
			continue
		var of := []
		for a: PackedFloat32Array in l:
			a.sort()
			of.append_array([a[a.size() / 2], a[int(a.size() * 0.95)]])
		rows.append([of[4], "SPEED %-34s a picture %5.1f ms (slow ones %5.1f)   chip %5.1f (%5.1f)   processor %5.1f (%5.1f)   %d pictures" % [m if m else "(at first)", of[4], of[5], of[0], of[1], of[2], of[3], l[2].size()]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, SHOWN):
		print(r[1])


## A scene has come to the moment of a picture.
func at(moment: String) -> void:
	if (only.is_empty() and other == "") or (not only.is_empty() and not moment in only):
		return
	var speed := Engine.time_scale
	get_tree().paused = true
	Engine.time_scale = 0.0
	if other == "" or "--layers" in OS.get_cmdline_user_args():
		await _layers(moment)
	if other:
		var several := DirAccess.get_directories_at(other)
		for d in several:
			await _with_others(moment, other.path_join(d))
		if several.is_empty():
			await _with_others(moment, other)
	Engine.time_scale = speed
	_was_still = true
	get_tree().paused = false


## By turns with and without, so that it does not matter whether the chip is just getting slower.
func _by_turns(on: Callable, off: Callable) -> Array:
	var ms := [PackedFloat32Array(), PackedFloat32Array()]
	for i in 8:
		(on if i % 2 else off).call()
		for k in 10:
			await RenderingServer.frame_post_draw
			if k >= 4: # (it says how long it took a few pictures later)
				ms[i % 2].append(RenderingServer.viewport_get_measured_render_time_gpu(_rid))
	off.call()
	for l in ms:
		l.sort()
	return [ms[0][ms[0].size() / 2], ms[1][ms[1].size() / 2]]


func _drawn_with() -> Dictionary: # shader -> what is drawn with it
	var out := {}
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m := n.material_override as ShaderMaterial
		if m and m.shader and n.is_visible_in_tree():
			if not out.has(m.shader):
				out[m.shader] = []
			out[m.shader].append(n)
	return out


func _layers(moment: String) -> void:
	var env: Environment = main.world_env.environment
	var rows := []
	var glow := await _by_turns(func(): env.glow_enabled = false, func(): env.glow_enabled = true)
	rows.append([glow[0] - glow[1], "the glow", 1, 0])
	var with := _drawn_with()
	var all := []
	for s: Shader in with:
		var l: Array = with[s]
		var on: Array = l.map(func(n): return n.layers)
		all.append_array(l)
		var r := await _by_turns(func(): l.map(func(n): n.layers = 0), func():
			for i in l.size():
				l[i].layers = on[i])
		rows.append([r[0] - r[1], s.resource_path.get_file() if s.resource_path else s.code.get_slice("\n", 0) + " ...", l.size(), l.reduce(func(sum, n): return sum + _dots_of(n), 0)])
	var were: Array = all.map(func(n): return n.layers)
	var rest := await _by_turns(func(): all.map(func(n): n.layers = 0), func():
		for i in all.size():
			all[i].layers = were[i])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("LAYERS %s: %.1f ms. Without any of them: %.1f" % [moment, rest[0], rest[1]])
	for r in rows:
		if absf(r[0]) > 0.08:
			print("LAYERS %s: %6.2f ms   %s (%d, %d dots)" % [moment, r[0], r[1], r[2], r[3]])


static func _dots_of(n: GeometryInstance3D) -> int:
	if n is MultiMeshInstance3D:
		return n.multimesh.instance_count if n.multimesh else 0
	var m := (n as MeshInstance3D).mesh as ArrayMesh if n is MeshInstance3D else null
	return m.surface_get_array_len(0) if m and m.get_surface_count() and m.surface_get_primitive_type(0) == Mesh.PRIMITIVE_POINTS else 0


static func _one() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a)
	return m


static func _three(size: Vector2) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, size.y, 0), Vector3(size.x * 0.8660254, -size.y * 0.5, 0), Vector3(-size.x * 0.8660254, -size.y * 0.5, 0)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.5, -0.5), Vector2(1.3660254, 1.0), Vector2(-0.3660254, 1.0)])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _with_others(moment: String, where: String) -> void:
	_theirs.clear()
	var swap := []               # [material, ours, theirs]
	var seen := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m == null or m.shader == null or seen.has(m):
			continue
		seen[m] = true
		var file := where.path_join(m.shader.resource_path.get_file())
		if not _theirs.has(m.shader):
			_theirs[m.shader] = null
			if m.shader.resource_path and FileAccess.file_exists(file):
				_theirs[m.shader] = Shader.new()
				_theirs[m.shader].code = FileAccess.get_file_as_string(file)
		if _theirs[m.shader]:
			swap.append([m, m.shader, _theirs[m.shader]])
	var meshes := []             # (a folder called "tri": every dot three corners instead of four; "points...": one)
	if where.get_file().begins_with("points"):
		var theirs := swap.map(func(s): return s[0])
		for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			if n.multimesh and n.multimesh.mesh is QuadMesh and n.material_override in theirs and not meshes.any(func(q): return q[0] == n.multimesh):
				meshes.append([n.multimesh, n.multimesh.mesh, _one()])
	if where.get_file() == "tri":
		for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = n.multimesh
			if mm and mm.mesh is QuadMesh and not meshes.any(func(q): return q[0] == mm):
				meshes.append([mm, mm.mesh, _three(mm.mesh.size)])
	var on := func():
		for s in swap: s[0].shader = s[2]
		for q in meshes: q[0].mesh = q[2]
	var off := func():
		for s in swap: s[0].shader = s[1]
		for q in meshes: q[0].mesh = q[1]
	on.call()
	for i in 30: # (until whatever has to be made ready is)
		await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	off.call()
	for i in 4:
		await RenderingServer.frame_post_draw
	var a := get_viewport().get_texture().get_image()
	var ms := await _by_turns(on, off)
	var d: Dictionary = a.compute_image_metrics(b, false)
	print("AB %-26s %-16s chip %5.1f ms, with the others %5.1f   the picture differs by %.4f, at most %d" % [moment, where.get_file(), ms[0], ms[1], d.mean, d.max])
	if d.max > 2:
		a.save_png(where.path_join(moment + "_a.png"))
		b.save_png(where.path_join(moment + "_b.png"))
