extends Node3D
func _ready() -> void:
	var t := Terrain3D.new()
	t.vertex_spacing = 30.0
	add_child(t)
	var img := Image.create(64, 64, false, Image.FORMAT_RF)
	t.data.import_images([img, null, null], Vector3(-960.0, 0.0, -960.0), 0.0, 1.0)
	t.material.shader_override_enabled = true
	await get_tree().process_frame
	var sh = t.material.shader_override
	print("OVERRIDE=", sh, " type=", typeof(sh))
	if sh is Shader:
		print("CODE LEN ", sh.code.length())
		var f := FileAccess.open("res://data/materials/terrain3d_generated.gdshader", FileAccess.WRITE)
		if f:
			f.store_string(sh.code)
			f.close()
			print("WROTE generated shader")
	else:
		print("shader_override empty/null: addon keeps the generated shader internally")
	get_tree().quit()
