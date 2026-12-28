extends SceneTree
func _init() -> void:
	for p in ["res://assets/water/sea_surface.obj",
			  "res://assets/materials/terrain3d/assets/all_zones.tres",
			  "res://assets/materials/terrain3d/assets/beach_strip.tres",
			  "res://assets/roads/road_S179.glb",
			  "res://assets/sky/qwantani_noon_puresky_2k.hdr"]:
		var r = load(p)
		print(("OK   " if r != null else "FAIL "), p, " -> ", r.get_class() if r else "null")
	quit()
