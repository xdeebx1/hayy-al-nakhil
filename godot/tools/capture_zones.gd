extends Node3D
## Dev capture for the zone-materials demo: one frame from 1.7 m, plus a sidecar.

func _ready() -> void:
	var demo: Node = load("res://assets/materials/zones/scenes/zones_demo.tscn").instantiate()
	add_child(demo)
	await get_tree().process_frame
	var cam := Camera3D.new()
	cam.far = 5000.0
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	# stand on the demo strip and look along it so at least two materials are in frame
	cam.global_position = Vector3(-9.0, 1.7, 7.0)
	cam.look_at(Vector3(6.0, 1.4, -6.0), Vector3.UP)
	for i in 5:
		await get_tree().process_frame
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capture_zones.png")
	var meta := {
		"shot": "capture_zones.png",
		"area": "zone materials demo strip",
		"camera_position": [cam.global_position.x, cam.global_position.y, cam.global_position.z],
		"camera_rotation_deg": [cam.rotation_degrees.x, cam.rotation_degrees.y, cam.rotation_degrees.z],
		"fov_deg": cam.fov,
		"eye_height_m": 1.7,
		"resolution": [img.get_width(), img.get_height()],
		"materials_source": "parts/materials (zone materials agent), 512 px textures",
		"time_utc": Time.get_datetime_string_from_system(true)
	}
	FileAccess.open("res://capture_zones.json", FileAccess.WRITE).store_string(JSON.stringify(meta, "  "))
	print("SHOT ", img.get_width(), "x", img.get_height())
	get_tree().quit()
