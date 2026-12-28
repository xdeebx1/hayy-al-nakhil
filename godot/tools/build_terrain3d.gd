extends Node3D
## Dev tool: build the phase-1 ground and render two verification shots.
## Height source: data/dem/island_heightmap_f32_30m.raw (Copernicus GLO-30, 30 m grid).
## No water, no buildings, no props. Renders two PNGs and quits.

const RAW := "res://data/dem/island_heightmap_f32_30m.raw"
const META := "res://data/dem/island_heightmap_f32_30m.json"

var terrain: Terrain3D

func _ready() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META))
	var w: int = int(meta["width"])
	var h: int = int(meta["height"])
	var mpp: float = float(meta["metres_per_px"])

	var bytes := FileAccess.get_file_as_bytes(RAW)
	print("RAW bytes=", bytes.size(), " expected=", w * h * 4)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, bytes)
	print("IMG ", img.get_width(), "x", img.get_height(), " fmt=", img.get_format())

	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.vertex_spacing = mpp
	add_child(terrain)
	terrain.owner = self
	terrain.free_editor_textures = false

	# PREVIEW ONLY: plain earth albedo so the landform reads. Real downloaded PBR
	# layers replace this in the next step; nothing here is a finished material.
	var flat := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	flat.fill(Color(0.42, 0.35, 0.26))
	flat.generate_mipmaps()
	var earth: Terrain3DTextureAsset = Terrain3DTextureAsset.new()
	earth.name = "preview_earth"
	earth.albedo_texture = ImageTexture.create_from_image(flat)
	earth.uv_scale = 0.05
	print("T1 ", Time.get_ticks_msec())
	terrain.assets.set_texture_asset(0, _tex("sand_03_diff_2k.png", 0.02, "sand_03_nor_gl_2k.png"))
	terrain.assets.set_texture_asset(1, _tex("dirt_aerial_02_diff_2k.png", 0.02))
	terrain.assets.set_texture_asset(2, _tex("mud_cracked_dry_03_diff_2k.png", 0.02))
	print("T2 ", Time.get_ticks_msec())
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader_enabled = true
	terrain.material.set_shader_param("auto_slope", 10)
	print("T3 ", Time.get_ticks_msec())

	var world_w: float = w * mpp
	var world_h: float = h * mpp
	var ctrl: Image = Image.load_from_file("res://assets/surfaces/control_district_3_7.png")
	ctrl.resize(w, h, Image.INTERPOLATE_NEAREST)
	terrain.data.import_images([img, ctrl, null], Vector3(-world_w * 0.5, 0.0, -world_h * 0.5), 0.0, 1.0)
	print("REGIONS ", terrain.data.get_region_count(), " world=", world_w, "x", world_h)

	# --- sea: one plane at y=0 with the depth/foam shader ---
	var water := MeshInstance3D.new()
	water.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(60000, 60000)
	water.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = load("res://assets/water/sea.gdshader")
	water.material_override = wm
	water.position = Vector3(0, -0.05, 0)
	add_child(water)

	var cam := Camera3D.new()
	cam.far = 40000.0
	cam.fov = 60.0
	add_child(cam)
	cam.make_current()

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 8000.0
	add_child(sun)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.65, 0.78)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.7)
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color(0.68, 0.75, 0.82)
	e.fog_density = 0.00002
	e.fog_sky_affect = 0.2
	env.environment = e
	add_child(env)

	# shot 1: top down over the whole island
	cam.global_position = Vector3(0, 16000, 0.1)
	cam.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	print("T4 ", Time.get_ticks_msec())
	_write_capture_meta("res://capture_topdown.png", "whole island, top down", cam)
	await _shoot("res://capture_topdown.png")

	# shot 2: low angle from the south-west, looking across the island
	cam.global_position = Vector3(-1200, 90, -2200)
	cam.look_at(Vector3(-500, 30, -1200), Vector3.UP)
	_write_capture_meta("res://capture_lowangle.png", "downtown/corniche low angle", cam)
	await _shoot("res://capture_lowangle.png")

	print("CAM_LOW ", cam.global_position)
	get_tree().quit()

func _tex(fname: String, uv: float, nor: String = "", rough: String = "") -> Terrain3DTextureAsset:
	var t: Terrain3DTextureAsset = Terrain3DTextureAsset.new()
	t.name = fname.get_basename()
	var img: Image = Image.load_from_file("res://assets/surfaces/" + fname)
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	t.albedo_texture = ImageTexture.create_from_image(img)
	if nor != "":
		var n: Image = Image.load_from_file("res://assets/surfaces/" + nor)
		n.convert(Image.FORMAT_RGBA8)
		n.generate_mipmaps()
		t.normal_texture = ImageTexture.create_from_image(n)
	t.uv_scale = uv
	return t

func _write_capture_meta(shot_path: String, area: String, cam: Camera3D) -> void:
	var meta := {
		"shot": shot_path,
		"area": area,
		"camera_position": [cam.global_position.x, cam.global_position.y, cam.global_position.z],
		"camera_rotation_deg": [cam.rotation_degrees.x, cam.rotation_degrees.y, cam.rotation_degrees.z],
		"camera_looking_at": [-cam.global_transform.basis.z.x, -cam.global_transform.basis.z.y, -cam.global_transform.basis.z.z],
		"fov_deg": cam.fov,
		"resolution": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"world": {"island_m": [9720.0, 10530.0], "metres_per_heightmap_px": 30.0, "sea_level_y": 0.0},
		"terrain_source": "data/dem/island_heightmap_16bit_carved.png (Copernicus GLO-30, carved) + land floor from the plan mask",
		"time_utc": Time.get_datetime_string_from_system(true)
	}
	var f := FileAccess.open(shot_path.get_basename() + ".json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(meta, "  "))

func _shoot(path: String) -> void:
	for i in 4:
		print("PF ", i, " ", Time.get_ticks_msec())
		await get_tree().process_frame
	for i in 3:
		print("FP ", i, " ", Time.get_ticks_msec())
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
