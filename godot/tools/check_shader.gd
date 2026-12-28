extends Node
func _ready() -> void:
	var sh: Shader = load("res://data/materials/nature4k/terrain3d_nature.gdshader")
	print("LOADED ", sh)
	if sh:
		var u = sh.get_shader_uniform_list()
		print("UNIFORMS ", u.size())
		for x in u:
			var n := String(x["name"])
			if n.begins_with("nature") or n.begins_with("tile") or n.begins_with("detail") or n.begins_with("macro"):
				print("  ", n, " type=", x["type"])
	get_tree().quit()
