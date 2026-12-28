extends Node3D
## Plain-material sea: StandardMaterial3D, scrolling normal map, distance fade.
## No custom shader, no distance maths in a shader, no varyings.
const OUT_PNG := "res://parts/water/std_sea.png"
const FIRST_CELL_DEPTH := 2.1
const FIRST_CELL := 30.0
const OFFSHORE_SLOPE := 11.0 / 300.0
const MAX_DEPTH := 12.0
const X_MIN := -240.0
const X_MAX := 780.0
const Z_MIN := -640.0
const Z_MAX := 640.0
const CELL := 4.0
var cam: Camera3D
var mat: StandardMaterial3D

func shore_x(z: float) -> float:
	return 18.0 * sin(z * 0.006) + 6.0 * sin(z * 0.017 + 2.0)

func seabed_height(x: float, z: float) -> float:
	var d := x - shore_x(z)
	if d >= 0.0:
		var depth: float
		if d <= FIRST_CELL:
			depth = FIRST_CELL_DEPTH * d / FIRST_CELL
		else:
			depth = min(FIRST_CELL_DEPTH + (d - FIRST_CELL) * OFFSHORE_SLOPE, MAX_DEPTH)
		depth += (0.22 * sin(z * 0.021) + 0.14 * sin(x * 0.013 + z * 0.007)) * smoothstep(8.0, 60.0, d)
		return -depth
	var inland := -d
	return min(0.06 * inland, 7.0) + 0.35 * sin(z * 0.03) * smoothstep(4.0, 60.0, inland)

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	var cols := int((X_MAX - X_MIN) / CELL) + 1
	var rows := int((Z_MAX - Z_MIN) / CELL) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		var z := Z_MIN + r * CELL
		for c in cols:
			var x := X_MIN + c * CELL
			st.add_vertex(Vector3(x, seabed_height(x, z), z))
	for r in rows - 1:
		for c in cols - 1:
			var i := r * cols + c
			st.add_index(i); st.add_index(i + 1); st.add_index(i + cols)
			st.add_index(i + 1); st.add_index(i + cols + 1); st.add_index(i + cols)
	st.generate_normals()
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.60, 0.53, 0.40)
	sand.roughness = 0.92
	var bed := MeshInstance3D.new()
	bed.name = "Seabed"
	bed.mesh = st.commit()
	bed.material_override = sand
	add_child(bed)
	var far_bed := MeshInstance3D.new()
	far_bed.name = "SeabedFar"
	var fpm := PlaneMesh.new()
	fpm.size = Vector2(40000, 40000)
	far_bed.mesh = fpm
	far_bed.material_override = sand
	far_bed.position = Vector3(0, -12.5, 0)
	add_child(far_bed)

	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(60000, 60000)
	pm.subdivide_width = 96
	pm.subdivide_depth = 96
	sea.mesh = pm
	mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0x2b / 255.0, 0x86 / 255.0, 0x92 / 255.0)
	mat.roughness = 0.08
	mat.metallic = 0.0
	mat.metallic_specular = 0.6
	mat.normal_enabled = true
	mat.normal_texture = load("res://parts/water/water_normal.png")
	mat.normal_scale = 1.4
	mat.uv1_scale = Vector3(400, 400, 1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_begin = 8000.0
	mat.distance_fade_length = 12000.0
	sea.material_override = mat
	sea.position = Vector3(0, -0.05, 0)
	add_child(sea)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 122.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.86)
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.33, 0.56)
	sky_mat.sky_horizon_color = Color(0.58, 0.70, 0.80)
	sky_mat.ground_bottom_color = Color(0.20, 0.22, 0.24)
	sky_mat.ground_horizon_color = Color(0.66, 0.70, 0.72)
	sky_mat.sun_angle_max = 5.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.70, 0.76, 0.82)
	env.fog_density = 0.00022
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	cam = Camera3D.new()
	cam.fov = 65.0
	cam.near = 0.05
	cam.far = 60000.0
	add_child(cam)
	cam.global_position = Vector3(shore_x(0.0) + 4.5, 1.7, 0.0)
	var yaw := deg_to_rad(-14.0)
	var pitch := deg_to_rad(-6.0)
	cam.look_at(cam.global_position + Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)) * 60.0, Vector3.UP)
	cam.make_current()
	print("CAMERA near=", cam.near, " far=", cam.far)

	await get_tree().process_frame
	for i in 6: await get_tree().process_frame
	for i in 4: await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT_PNG)
	print("SAVED ", OUT_PNG, " ", img.get_width(), "x", img.get_height())
	get_tree().quit()
