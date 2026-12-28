extends Node3D
## Dumps the shader Terrain3D generates when shader_override_enabled is on and the
## override slot is empty. That generated shader is what the atlas patch must edit.
func _ready() -> void:
	var t := Terrain3D.new()
	t.vertex_spacing = 30.0
	add_child(t)
	var img := Image.create(324, 351, false, Image.FORMAT_RF)
	t.data.import_images([img, null, null], Vector3(-4860.0, 0.0, -5265.0), 0.0, 1.0)
	t.material.shader_override_enabled = true
	await get_tree().process_frame
	var sh = null
	if t.material.has_method("get_shader"):
		sh = t.material.get_shader()
	print("HAS get_shader: ", t.material.has_method("get_shader"), " got=", sh)
	if sh != null and sh is Shader:
		print("SHADER LEN ", sh.code.length())
		var f := FileAccess.open("res://data/materials/terrain3d_generated.gdshader", FileAccess.WRITE)
		if f:
			f.store_string(sh.code)
			f.close()
			print("WROTE data/materials/terrain3d_generated.gdshader")
	get_tree().quit()
