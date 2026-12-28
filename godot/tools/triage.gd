extends Node3D
## Render triage: build the terrain with a chosen amount of texture assets and
## try to get one frame out. Args after `--`:  --tex=none|beach|all  --sea=0|1  --shot=<res path>

var terrain: Terrain3D

func _ready() -> void:
	var tex := "none"
	var sea := "0"
	var shot := "res://capture_triage.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tex="): tex = a.substr(6)
		elif a.begins_with("--sea="): sea = a.substr(6)
		elif a.begins_with("--shot="): shot = a.substr(7)
	print("TRIAGE tex=", tex, " sea=", sea, " shot=", shot)

	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/island_heightmap_final_30m.json"))
	var w: int = int(meta["width"])
	var h: int = int(meta["height"])
	var mpp: float = float(meta["metres_per_px"])
	var bytes := FileAccess.get_file_as_bytes("res://data/terrain/island_heightmap_final_30m.raw")
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, bytes)
	# import orientation: the raw is north-row-first (row 0 = z = +5265 m); Terrain3D
	# puts row 0 at the minimum z, so flip once here. Verified by tools/measure_heights.gd.
	img.flip_y()

	terrain = Terrain3D.new()
	terrain.vertex_spacing = mpp
	add_child(terrain)
	terrain.free_editor_textures = true
	if tex == "beach":
		terrain.assets = load("res://assets/materials/terrain3d/assets/beach_strip.tres")
	elif tex == "all":
		terrain.assets = load("res://assets/materials/terrain3d/assets/all_zones.tres")
	terrain.material.world_background = Terrain3DMaterial.NONE
	print("ASSETS set: ", tex, " assets=", terrain.assets)

	var world_w: float = w * mpp
	var world_h: float = h * mpp
	terrain.data.import_images([img, null, null], Vector3(-world_w * 0.5, 0.0, -world_h * 0.5), 0.0, 1.0)
	print("REGIONS ", terrain.data.get_region_count())

	if sea == "1":
		var sea_mesh: Mesh = load("res://assets/water/sea_surface.obj")
		if sea_mesh:
			var sea_mi := MeshInstance3D.new()
			sea_mi.mesh = sea_mesh
			var wm := ShaderMaterial.new()
			wm.shader = load("res://assets/water/sea.gdshader")
			sea_mi.material_override = wm
			add_child(sea_mi)

	var cam := Camera3D.new()
	cam.far = 60000.0
	cam.fov = 60.0
	add_child(cam)
	cam.make_current()
	cam.global_transform = Transform3D(Basis(Vector3(0.8846, -0.0124, 0.4661), Vector3(0.0, 0.9996, 0.0266), Vector3(-0.4663, -0.0235, 0.8843)), Vector3(-3432.90, 2.55, 1885.50))

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sun)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.65, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.7)
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)

	print("PRE ", Time.get_ticks_msec())
	await get_tree().process_frame
	print("PF1 ", Time.get_ticks_msec())
	await RenderingServer.frame_post_draw
	print("FPD ", Time.get_ticks_msec())
	var out := get_viewport().get_texture().get_image()
	out.save_png(shot)
	print("SHOT ", shot, " ", out.get_width(), "x", out.get_height())
	get_tree().quit()
