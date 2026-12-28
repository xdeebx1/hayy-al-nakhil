extends Node3D
## Loads one mountain LOD and wires the three-layer library material onto it.
## Drop this node in a scene, point glb_path at the .glb, and the texture slots
## at the library maps. Works on gl_compatibility and Forward+ (tested on both paths).

@export_file("*.glb") var glb_path := "res://parts/mountains/mountain_lod2.glb"
@export_file("*.png") var rock_albedo := "res://parts/mountains/tex/rock_albedo_1024.png"
@export_file("*.png") var rock_rough := "res://parts/mountains/tex/rock_rough_1024.png"
@export_file("*.png") var sun_albedo := "res://parts/mountains/tex/sun_albedo_1024.png"
@export_file("*.png") var sun_rough := "res://parts/mountains/tex/sun_rough_1024.png"
@export_file("*.png") var sand_albedo := "res://parts/mountains/tex/sand_albedo_1024.png"
@export_file("*.png") var sand_rough := "res://parts/mountains/tex/sand_rough_1024.png"
@export var snow_line_m := 2350.0
@export var snow_blend_m := 120.0
@export var sun_uv_per_m := 0.0018
@export var sand_top_m := 220.0
@export var rock_uv_per_m := 0.0015
@export var sand_uv_per_m := 0.0012

func _tex(p: String) -> Texture2D:
	# imported texture when the project has imported it, otherwise read the PNG directly
	var t = load(p)
	if t is Texture2D:
		return t
	var im := Image.load_from_file(ProjectSettings.globalize_path(p))
	if im == null:
		push_error("mountain: missing texture " + p)
		return null
	if not im.has_mipmaps():
		im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://parts/mountains/mountain_layers.gdshader")
	mat.set_shader_parameter("rock_albedo", _tex(rock_albedo))
	mat.set_shader_parameter("rock_rough", _tex(rock_rough))
	mat.set_shader_parameter("sun_albedo", _tex(sun_albedo))
	mat.set_shader_parameter("sun_rough", _tex(sun_rough))
	mat.set_shader_parameter("sand_albedo", _tex(sand_albedo))
	mat.set_shader_parameter("sand_rough", _tex(sand_rough))
	mat.set_shader_parameter("snow_line_m", snow_line_m)
	mat.set_shader_parameter("snow_blend_m", snow_blend_m)
	mat.set_shader_parameter("rock_uv_per_m", rock_uv_per_m)
	mat.set_shader_parameter("sand_uv_per_m", sand_uv_per_m)
	mat.set_shader_parameter("sun_uv_per_m", sun_uv_per_m)
	mat.set_shader_parameter("sand_top_m", sand_top_m)

	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(glb_path, st) != OK:
		push_error("mountain: could not read " + glb_path)
		return
	var scn := doc.generate_scene(st)
	if scn == null:
		push_error("mountain: empty scene from " + glb_path)
		return
	add_child(scn)
	var tris := 0
	for mi in scn.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	print("mountain: ", glb_path.get_file(), " applied, triangles ", tris)
