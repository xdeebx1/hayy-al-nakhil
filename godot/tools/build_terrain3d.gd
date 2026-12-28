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

	var world_w: float = w * mpp
	var world_h: float = h * mpp
	terrain.data.import_images([img, null, null], Vector3(-world_w * 0.5, 0.0, -world_h * 0.5), 0.0, 1.0)
	print("REGIONS ", terrain.data.get_region_count(), " world=", world_w, "x", world_h)

	var cam := Camera3D.new()
	cam.far = 40000.0
	cam.fov = 60.0
	add_child(cam)
	cam.make_current()

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8000.0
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

	# shot 1: top down over the whole island
	cam.global_position = Vector3(0, 16000, 0.1)
	cam.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	await _shoot("res://capture_topdown.png")

	# shot 2: low angle from the south-west, looking across the island
	cam.global_position = Vector3(-6000, 900, -7000)
	cam.look_at(Vector3(500, 200, 500), Vector3.UP)
	await _shoot("res://capture_lowangle.png")

	print("CAM_LOW ", cam.global_position)
	get_tree().quit()

func _shoot(path: String) -> void:
	for i in 10:
		await get_tree().process_frame
	for i in 40:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path, " ", img.get_width(), "x", img.get_height())
