extends Node3D
## Dev-only helper: render the world and save one PNG so the build can be inspected
## without opening the editor. Not part of the shipped game.

func _ready() -> void:
	var cam: Camera3D = get_node_or_null("World/Camera3D")
	if cam: cam.make_current()
	for i in 8:
		await get_tree().process_frame
	for i in 60:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://capture.png")
	print("SHOT ", img.get_width(), "x", img.get_height())
	print("CAM ", cam.global_position, " -> ", -cam.global_transform.basis.z)
	print("RENDERER ", RenderingServer.get_video_adapter_name())
	get_tree().quit()
