extends SceneTree
## Loads every script of the game, and says which of them does not load (tools/play.mjs, before it
## hands a new version to whoever plays). Exit code 1 if any.
##   godot --headless --path . --script res://tools/check_load.gd


func _init() -> void:
	var broken: Array[String] = []
	for path in _scripts("res://scripts"):
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			broken.append(path)
	for path in broken:
		print("BROKEN ", path)
	quit(0 if broken.is_empty() else 1)


func _scripts(dir: String) -> Array[String]:
	var found: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			found.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir.path_join(d)))
	return found
