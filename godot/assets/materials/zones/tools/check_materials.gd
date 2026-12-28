# Run in the Godot editor: Script editor > File > Run (or `godot --headless -s res://.../check_materials.gd`).
# Prints every zone material whose textures are missing or whose paths do not resolve.
@tool
extends SceneTree

func _init() -> void:
	var dir := DirAccess.open("res://assets/materials/zones/materials")
	if dir == null:
		print("materials folder not found — did the copy land in assets/materials/zones/?")
		quit(1)
		return
	var n := 0
	var bad := 0
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		n += 1
		var m := load("res://assets/materials/zones/materials/" + f) as StandardMaterial3D
		if m == null:
			print("NOT A MATERIAL: ", f); bad += 1; continue
		var missing: Array[String] = []
		for t in [m.albedo_texture, m.normal_texture, m.roughness_texture]:
			if t == null:
				missing.append("null")
			elif t.resource_path != "" and not FileAccess.file_exists(t.resource_path):
				missing.append(t.resource_path)
		if missing.size() > 0:
			print("MISSING TEXTURES: ", f, " -> ", missing); bad += 1
	print("checked %d materials, %d with problems" % [n, bad])
	quit(0 if bad == 0 else 1)
