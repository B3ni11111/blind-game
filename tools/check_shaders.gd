extends SceneTree
## Every shader, compiled: headless too (it says SHADER ERROR where one will not build).
##   godot --headless --path . --script res://tools/check_shaders.gd

const Dots := preload("res://scripts/dots.gd")

func _init() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://shaders"):
		if f.ends_with(".gdshader"):
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/" + f)
			m.shader.get_shader_uniform_list()
			n += 1
			if "dot.gdshaderinc" in m.shader.code: # (and as it is drawn with squares)
				var q := ShaderMaterial.new()
				q.shader = Dots.squares(m.shader)
				q.shader.get_shader_uniform_list()
				n += 1
	print("compiled ", n, " shaders")
	quit()
