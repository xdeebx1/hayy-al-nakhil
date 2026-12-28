extends Node3D
## Environment-only frame: terrain (final heightmap, one sand material), the real
## coast sea mesh with a plain StandardMaterial3D, the mountain mesh on the horizon,
## golden-hour sky and fog. Args after `--`:
##   --q=low|high   --shot=<res path>   --cam=x,z   --yaw=<deg>   --pitch=<deg>

const RAW := "res://data/terrain/island_heightmap_final_30m.raw"
const META := "res://data/terrain/island_heightmap_final_30m.json"

var terrain: Terrain3D

func _ready() -> void:
	var q := "low"
	var shot := "res://capture_env.png"
	var cam_xz := Vector2(-3200.0, 900.0)
	var yaw := -95.0
	var pitch := -3.0
	var eye := 1.7
	var fogmode := "game"
	var sunside := "behind"
	var seafrom := "1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q="): q = a.substr(4)
		elif a.begins_with("--shot="): shot = a.substr(7)
		elif a.begins_with("--cam="):
			var p := a.substr(6).split(",")
			cam_xz = Vector2(float(p[0]), float(p[1]))
		elif a.begins_with("--yaw="): yaw = float(a.substr(6))
		elif a.begins_with("--pitch="): pitch = float(a.substr(8))
		elif a.begins_with("--eye="): eye = float(a.substr(6))
		elif a.begins_with("--fog="): fogmode = a.substr(6)
		elif a.begins_with("--sun="): sunside = a.substr(6)
		elif a.begins_with("--sea="): seafrom = a.substr(6)
	print("ENV q=", q, " shot=", shot, " cam=", cam_xz, " yaw=", yaw, " pitch=", pitch)

	_build_terrain()
	if seafrom != "0":
		_build_sea()
	if seafrom != "0":
		_build_palms(cam_xz)
	_build_light(q, fogmode)

	var cam := Camera3D.new()
	cam.far = 5000.0 if fogmode == "game" else 60000.0
	cam.fov = 62.0
	cam.near = 0.1
	add_child(cam)
	cam.make_current()
	var gy: float = terrain.data.get_height(Vector3(cam_xz.x, 0.0, cam_xz.y))
	cam.global_position = Vector3(cam_xz.x, gy + eye, cam_xz.y)
	cam.rotation_degrees = Vector3(pitch, yaw, 0.0)
	print("CAM pos=", cam.global_position, " ground=", gy, " eye=", eye)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-81.6, 90.0, 0.0) if sunside == "behind" else Vector3(-12.0, -95.0, 0.0)
	light.light_color = Color(1.000, 0.957, 0.851)   # Matruh 21 June 12:00, sun at 81.6 deg
	light.light_energy = 1.1   # sky agent: the panorama has no sun disc, so the sun energy stays at 1.1
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 400.0
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(light)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28.0, 78.0, 0.0)
	fill.light_color = Color(0.62, 0.72, 0.95)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)

	print("PRE ", Time.get_ticks_msec())
	await get_tree().process_frame
	print("PF1 ", Time.get_ticks_msec())
	await RenderingServer.frame_post_draw
	print("FPD ", Time.get_ticks_msec())
	var img := get_viewport().get_texture().get_image()
	img.save_png(shot)
	print("SHOT ", shot, " ", img.get_width(), "x", img.get_height())
	_write_meta(shot, cam, yaw, pitch)
	get_tree().quit()

func _build_terrain() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(META))
	var w: int = int(meta["width"])
	var h: int = int(meta["height"])
	var mpp: float = float(meta["metres_per_px"])
	var bytes := FileAccess.get_file_as_bytes(RAW)
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RF, bytes)
	img.flip_y()   # row 0 of the file is the north edge; Terrain3D puts row 0 at min z
	terrain = Terrain3D.new()
	terrain.vertex_spacing = mpp
	add_child(terrain)
	terrain.free_editor_textures = false
	terrain.assets = _atlas_assets()
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.macro_variation_enabled = false   # confirmed stall trigger, and the patch does its own macro
	terrain.material.dual_scaling_enabled = false      # Terrain3DTextureAsset has no uv2_scale in 1.1.0, so this cannot break the tiling
	var world_w: float = w * mpp
	var world_h: float = h * mpp
	terrain.data.import_images([img, null, null], Vector3(-world_w * 0.5, 0.0, -world_h * 0.5), 0.0, 1.0)
	print("TERRAIN regions=", terrain.data.get_region_count(), " world=", world_w, "x", world_h)

func _atlas_assets() -> Terrain3DAssets:
	var a: Terrain3DAssets = Terrain3DAssets.new()
	var arr: Array[Terrain3DTextureAsset] = []
	arr.resize(32)
	for i in 6:
		var t: Terrain3DTextureAsset = Terrain3DTextureAsset.new()
		t.name = "atlas_%d" % i
		t.id = i
		t.uv_scale = 1.0
		arr[i] = t
	a.texture_list = arr
	var sh: Shader = load("res://data/materials/nature4k/terrain3d_nature.gdshader")
	terrain.material.shader_override = sh
	terrain.material.shader_override_enabled = true
	var alb: Image = Image.load_from_file("res://data/materials/nature4k/nature_albedo_ao_1k.webp")
	alb.convert(Image.FORMAT_RGBA8)
	alb.generate_mipmaps()
	terrain.material.set_shader_param("nature_albedo", ImageTexture.create_from_image(alb))
	var nor: Image = Image.load_from_file("res://data/materials/nature4k/nature_normal_rough_1k.webp")
	nor.convert(Image.FORMAT_RGBA8)
	nor.generate_mipmaps()
	terrain.material.set_shader_param("nature_normal", ImageTexture.create_from_image(nor))
	var det: Image = Image.load_from_file("res://data/materials/nature4k/nature_detail.webp")
	det.convert(Image.FORMAT_RGBA8)
	det.generate_mipmaps()
	terrain.material.set_shader_param("nature_detail", ImageTexture.create_from_image(det))
	print("ATLAS shader override on, 6 slots, 3 atlas samplers set")
	return a

func _sand_assets() -> Terrain3DAssets:
	var a: Terrain3DAssets = Terrain3DAssets.new()
	var t: Terrain3DTextureAsset = Terrain3DTextureAsset.new()
	t.name = "sand_03"
	var alb: Image = Image.load_from_file("res://assets/surfaces/nature_sand_dry_1k.png")
	alb.convert(Image.FORMAT_RGBA8)
	alb.generate_mipmaps()
	t.albedo_texture = ImageTexture.create_from_image(alb)
	var nor: Image = Image.load_from_file("res://assets/surfaces/nature_sand_dry_nor_1k.png")
	nor.convert(Image.FORMAT_RGBA8)
	nor.generate_mipmaps()
	t.normal_texture = ImageTexture.create_from_image(nor)
	t.roughness = 0.88
	t.albedo_color = Color(1.10, 1.14, 1.22)   # atlas dry-sand albedo #a5956f sits 21-25% under #d1c8af; this closes part of it without touching exposure
	t.uv_scale = 3.0
	t.normal_depth = 0.22
	var arr: Array[Terrain3DTextureAsset] = []
	arr.resize(32)
	arr[0] = t
	a.texture_list = arr
	print("ASSETS list=", a.texture_list.size(), " slot0=", a.texture_list[0])
	print("SAND slot0 albedo ", alb.get_width(), "x", alb.get_height(), " count=", a.texture_list.size())
	return a

func _build_sea() -> void:
	var mesh: Mesh = load("res://data/terrain/sea_surface_approved.obj")
	if mesh == null:
		push_error("sea mesh missing")
		return
	var mi := MeshInstance3D.new()
	mi.name = "Sea"
	mi.mesh = mesh
	var wm := ShaderMaterial.new()
	wm.shader = load("res://assets/water/sea_surface.gdshader")
	wm.set_shader_parameter("normal_tex", load("res://assets/water/water_normal.png"))
	mi.material_override = wm
	var ring: Mesh = load("res://data/terrain/sea_ring_30km.obj")
	if ring:
		var rmi := MeshInstance3D.new()
		rmi.name = "SeaRing"
		rmi.mesh = ring
		rmi.material_override = wm
		rmi.position = Vector3(0.0, 0.0, 0.0)
		add_child(rmi)
	mi.position = Vector3(0.0, 0.0, 0.0)   # sea level 0: the mesh stops at the terrain 0 m contour
	add_child(mi)
	var aabb: AABB = mesh.get_aabb()
	print("SEA aabb=", aabb, " surfaces=", mesh.get_surface_count())

func _build_palms(around: Vector2) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation/scatter.json"))
	var species: Dictionary = data["instances"]
	var texes := ["B081", "B082", "B083"]
	var total := 0
	var radius := 1400.0
	for ti in texes.size():
		var key := "coconut_palm" if ti == 0 else ("tropical_palm" if ti == 1 else "island_tree_01")
		var list: Array = species.get(key, [])
		var picked: Array = []
		for p in list:
			var dx: float = float(p["x"]) - around.x
			var dz: float = float(p["z"]) - around.y
			if dx * dx + dz * dz <= radius * radius:
				picked.append(p)
		if picked.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 1.0)
		mm.mesh = quad
		mm.instance_count = picked.size()
		for i in picked.size():
			var p: Dictionary = picked[i]
			var h: float = 9.0 * float(p["scale"])
			var w: float = h * 0.95
			var gy: float = terrain.data.get_height(Vector3(float(p["x"]), 0.0, float(p["z"])))
			if gy < 1.0:
				continue
			var b := Basis(Vector3.UP, deg_to_rad(float(p["yaw"]))).scaled(Vector3(w, h, w))
			mm.set_instance_transform(i, Transform3D(b, Vector3(float(p["x"]), gy + h * 0.5, float(p["z"]))))
		mm.custom_aabb = AABB(Vector3(around.x - 2000.0, -100.0, around.y - 2000.0), Vector3(4000.0, 4000.0, 4000.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := StandardMaterial3D.new()
		var img: Image = Image.load_from_file("res://assets/vegetation/palms/" + texes[ti] + ".png")
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
		m.uv1_scale = Vector3(0.5, 1.0, 1.0)
		m.uv1_offset = Vector3(0.0 if ti % 2 == 0 else 0.5, 0.0, 0.0)
		m.roughness = 0.9
		mi.material_override = m
		add_child(mi)
		total += picked.size()
		print("PALMS ", key, " tex=", texes[ti], " instances=", picked.size())
	print("PALMS total=", total, " radius=", radius)

func _build_mountain() -> void:
	var ps: PackedScene = load("res://data/mountains/mountain_lod1.glb")
	if ps == null:
		push_error("mountain glb missing")
		return
	var m := ps.instantiate()
	add_child(m)
	m.position = Vector3(-30000.0, -60.0, 0.0)
	var alb: Image = Image.load_from_file("res://data/mountains/tex/rock_albedo_1024.png")
	alb.convert(Image.FORMAT_RGBA8)
	alb.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.albedo_color = Color(0.86, 0.82, 0.76)
	mat.roughness = 0.95
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.0015, 0.0015, 0.0015)
	for c in m.get_children():
		if c is MeshInstance3D:
			c.material_override = mat
	var aabb := _mesh_aabb(m)
	print("MOUNTAIN aabb=", aabb, " pos=", m.position)

func _mesh_aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh:
			var b: AABB = c.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		elif c.get_child_count() > 0:
			var b2 := _mesh_aabb(c)
			if b2.size != Vector3.ZERO:
				box = b2 if first else box.merge(b2)
				first = false
	return box

func _build_light(q: String, fogmode: String) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var pano := ProceduralSkyMaterial.new()
	pano.sky_top_color = Color(0.20, 0.38, 0.66)
	pano.sky_horizon_color = Color(0.78, 0.85, 0.93)
	pano.sky_curve = 0.12
	pano.ground_bottom_color = Color(0.30, 0.28, 0.24)
	pano.ground_horizon_color = Color(0.62, 0.60, 0.54)
	pano.sun_angle_max = 8.0
	pano.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = 1.0
	e.ambient_light_color = Color(0.58, 0.77, 0.98)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 0.72
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.06
	e.fog_enabled = true
	e.fog_light_color = Color(0.930, 0.890, 0.750)   # noon fog from the approved table
	e.fog_light_energy = 0.9
	e.fog_density = 0.0
	e.fog_aerial_perspective = 0.90
	e.fog_sky_affect = 0.25
	e.fog_sun_scatter = 0.15
	if fogmode == "game":
		e.fog_depth_begin = 50.0
		e.fog_depth_end = 500.0
	else:
		e.fog_depth_begin = 300.0
		e.fog_depth_end = 45000.0
	e.fog_depth_curve = 1.0
	e.fog_mode = Environment.FOG_MODE_DEPTH
	if q == "high":
		e.ssao_enabled = true
		e.ssao_radius = 2.0
		e.ssao_intensity = 0.4
		e.ssil_enabled = true
		e.ssr_enabled = true
		e.ssr_max_steps = 48
		e.ssr_fade_in = 0.15
		e.ssr_fade_out = 2.0
		e.sdfgi_enabled = true
		e.sdfgi_use_occlusion = true
		e.sdfgi_min_cell_size = 2.0
		e.sdfgi_cascades = 3
	env.environment = e
	add_child(env)

func _write_meta(shot: String, cam: Camera3D, yaw: float, pitch: float) -> void:
	var meta := {
		"shot": shot,
		"area": "environment frame: terrain + sea + mountain + golden hour sky",
		"camera_position": [cam.global_position.x, cam.global_position.y, cam.global_position.z],
		"camera_rotation_deg": [cam.rotation_degrees.x, cam.rotation_degrees.y, cam.rotation_degrees.z],
		"yaw_deg": yaw, "pitch_deg": pitch,
		"fov_deg": cam.fov,
		"resolution": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"world": {"island_m": [9720.0, 10530.0], "metres_per_heightmap_px": 30.0, "sea_level_y": 0.0},
		"terrain_source": "data/terrain/island_heightmap_final_30m.raw (north row first, flipped once at import)",
		"sun": {"elevation_deg": 12.0, "azimuth_deg": -95.0, "color": [1.0, 0.72, 0.42], "energy": 2.2},
		"time_utc": Time.get_datetime_string_from_system(true)
	}
	var f := FileAccess.open(shot.get_basename() + ".json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(meta, "  "))
