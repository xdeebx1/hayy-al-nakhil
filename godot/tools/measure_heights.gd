extends Node3D
## Dev tool: sample Terrain3D get_height() and print it, so the import orientation
## and the half-cell vertex offset can be checked against the raw file in Python.
## Runs headless, never renders a frame, quits in _ready.

const RAW := "res://data/terrain/island_heightmap_final_30m.raw"
const META := "res://data/terrain/island_heightmap_final_30m.json"

func _ready() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META))
	var w: int = int(meta["width"])
	var h: int = int(meta["height"])
	var mpp: float = float(meta["metres_per_px"])
	var bytes := FileAccess.get_file_as_bytes(RAW)
	var world_w: float = w * mpp
	var world_h: float = h * mpp
	print("META ", w, "x", h, " mpp=", mpp, " world=", world_w, "x", world_h)

	for flip in [false, true]:
		var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, bytes)
		if flip:
			img.flip_y()
		var t := Terrain3D.new()
		t.vertex_spacing = mpp
		add_child(t)
		t.data.import_images([img, null, null], Vector3(-world_w * 0.5, 0.0, -world_h * 0.5), 0.0, 1.0)
		var tag := "flip" if flip else "raw"
		print("REGIONS ", tag, " ", t.data.get_region_count())
		for p in [[-1905.0, 1680.0], [789.0, -879.0], [0.0, 0.0]]:
			print("M %s %.1f %.1f %.3f" % [tag, p[0], p[1], t.data.get_height(Vector3(p[0], 0.0, p[1]))])
		for iz in range(-8, 9):
			for ix in range(-7, 8):
				var x: float = float(ix) * 600.0
				var z: float = float(iz) * 600.0
				print("G %s %.1f %.1f %.3f" % [tag, x, z, t.data.get_height(Vector3(x, 0.0, z))])
		remove_child(t)
		t.free()
	get_tree().quit()
