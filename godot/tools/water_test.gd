extends Node3D
## Small test scene for parts/water/sea.gdshader.
##
## Builds a shore with the seabed profile measured from
## data/dem/island_heightmap_f32_30m.raw (-2.1 m at the first 30 m cell off the
## waterline, then -1.1 m per 30 m down to -12 m at 300 m), puts the camera at
## eye height 1.7 m in the shallows, renders one frame and writes a sidecar JSON
## with the area, the camera position, the direction and the FOV.
##
## Run:  godot --path <project> res://parts/water/water_test.tscn

const SHADER_PATH := "res://parts/water/sea.gdshader"
const OUT_PNG := "res://parts/water/render_eye_level.png"
const OUT_JSON := "res://parts/water/render_eye_level.json"
const SHOT_W := 1280
const SHOT_H := 720

# Seabed, measured from the island heightmap.
const FIRST_CELL_DEPTH := 2.1      # m, at 30 m from the waterline
const FIRST_CELL := 30.0           # m
const OFFSHORE_SLOPE := 11.0 / 300.0
const MAX_DEPTH := 12.0

# Mesh window around the camera.
const X_MIN := -240.0
const X_MAX := 780.0
const Z_MIN := -640.0
const Z_MAX := 640.0
const CELL := 4.0

const EYE_HEIGHT := 1.7
const CAM_OFFSHORE := 4.5          # m seaward of the waterline
const CAM_YAW_DEG := -14.0
const CAM_PITCH_DEG := -6.0
const CAM_FOV := 65.0
const TIME_S := 7.0                # fixed shader time so the shot is repeatable

var cam: Camera3D
var sea: MeshInstance3D


func _ready() -> void:
	get_window().size = Vector2i(SHOT_W, SHOT_H)
	_build_shore()
	_build_sea()
	_build_light_and_sky()
	_build_camera()
	await _settle()
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(OUT_PNG)
	print("SAVED ", OUT_PNG, " ", img.get_width(), "x", img.get_height(), " err=", err)
	_write_meta()
	get_tree().quit()


func shore_x(z: float) -> float:
	# The waterline. A gentle curve, so the foam strip is not a straight line.
	return 18.0 * sin(z * 0.006) + 6.0 * sin(z * 0.017 + 2.0)


func seabed_height(x: float, z: float) -> float:
	var d := x - shore_x(z)          # + is seaward
	if d >= 0.0:
		var depth: float
		if d <= FIRST_CELL:
			depth = FIRST_CELL_DEPTH * d / FIRST_CELL
		else:
			depth = min(FIRST_CELL_DEPTH + (d - FIRST_CELL) * OFFSHORE_SLOPE, MAX_DEPTH)
		var wobble := 0.22 * sin(z * 0.021) + 0.14 * sin(x * 0.013 + z * 0.007)
		depth += wobble * smoothstep(8.0, 60.0, d)
		return -depth
	var inland := -d
	return min(0.06 * inland, 7.0) + 0.35 * sin(z * 0.03) * smoothstep(4.0, 60.0, inland)


func _build_shore() -> void:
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
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + cols)
			st.add_index(i + 1)
			st.add_index(i + cols + 1)
			st.add_index(i + cols)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Seabed"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.60, 0.53, 0.40)
	mat.roughness = 0.92
	mi.material_override = mat
	add_child(mi)

	# Far seabed: the detailed mesh stops a few hundred metres out. Without a
	# floor under the rest of the sea the depth buffer jumps to the far plane at
	# that edge, and the shader reads the jump as a shore.
	var far_mi := MeshInstance3D.new()
	far_mi.name = "SeabedFar"
	var far_pm := PlaneMesh.new()
	far_pm.size = Vector2(40000, 40000)
	far_mi.mesh = far_pm
	far_mi.material_override = mat
	far_mi.position = Vector3(0, -12.5, 0)
	add_child(far_mi)
	print("SEABED ", cols, "x", rows, " verts")


func _build_sea() -> void:
	sea = MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(60000, 60000)
	# Subdivided so the varyings interpolate with usable precision near the
	# horizon; two giant triangles lose it and the far surface goes wrong.
	pm.subdivide_width = 96
	pm.subdivide_depth = 96
	sea.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = load(SHADER_PATH)
	wm.set_shader_parameter("time_override", TIME_S)
	sea.material_override = wm
	sea.position = Vector3(0, -0.05, 0)
	add_child(sea)


func _build_light_and_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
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
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)


func _build_camera() -> void:
	var x := shore_x(0.0) + CAM_OFFSHORE
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = CAM_FOV
	cam.near = 0.05
	cam.far = 40000.0
	add_child(cam)
	cam.global_position = Vector3(x, EYE_HEIGHT, 0.0)
	var yaw := deg_to_rad(CAM_YAW_DEG)
	var pitch := deg_to_rad(CAM_PITCH_DEG)
	var fwd := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	cam.look_at(cam.global_position + fwd * 60.0, Vector3.UP)
	cam.make_current()


func _settle() -> void:
	# The shader clock is pinned through time_override, so two runs of the
	# scene render exactly the same water.
	await get_tree().process_frame
	await get_tree().process_frame
	for i in 6:
		await get_tree().process_frame
	for i in 4:
		await RenderingServer.frame_post_draw


func _write_meta() -> void:
	var fwd := -cam.global_transform.basis.z
	var meta := {
		"shot": OUT_PNG,
		"area": "test shore: gentle beach with the island's measured seabed profile, camera standing in the shallows",
		"camera_position": [cam.global_position.x, cam.global_position.y, cam.global_position.z],
		"camera_position_note": "y = 1.7 m eye height above sea level (y = 0)",
		"camera_rotation_deg": [cam.rotation_degrees.x, cam.rotation_degrees.y, cam.rotation_degrees.z],
		"camera_forward": [fwd.x, fwd.y, fwd.z],
		"camera_yaw_deg": CAM_YAW_DEG,
		"camera_pitch_deg": CAM_PITCH_DEG,
		"fov_deg": cam.fov,
		"fov_axis": "vertical (keep height)",
		"resolution": [SHOT_W, SHOT_H],
		"near_far": [cam.near, cam.far],
		"sea_level_y": 0.0,
		"shader": SHADER_PATH,
		"shader_time_s": TIME_S,
		"seabed_profile": "-2.1 m at the first 30 m off the waterline, then -1.1 m per 30 m to -12 m at 300 m (measured from data/dem/island_heightmap_f32_30m.raw)",
		"renderer": RenderingServer.get_video_adapter_name(),
		"rendering_method": RenderingServer.get_current_rendering_method(),
		"time_utc": Time.get_datetime_string_from_system(true),
	}
	var f := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta, "  "))
	print("META ", OUT_JSON)
