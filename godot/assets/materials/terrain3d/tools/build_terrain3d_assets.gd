# Rebuilds the zone Terrain3DAssets .tres files from the DDS in ../textures.
# Godot 4: Script editor > File > Run.  Requires the Terrain3D addon enabled.
@tool
extends SceneTree

const BASE := "res://assets/materials/terrain3d"

# zone -> [[role, texture_set, tile_metres], ...]  (4 slots each, order = slot id)
const ZONES := {
	"downtown": [["paving", "Road007", 8], ["stone", "Ground092A", 6], ["kerb", "Ground093C", 6], ["park", "park_sand", 6]],
	"midtown": [["stone", "Ground093C", 6], ["paving", "Ground061", 6], ["street", "Road007", 8], ["park", "park_sand", 6]],
	"central_res": [["street", "Road009C", 8], ["park", "park_sand", 6], ["verge", "Ground068", 6], ["walk", "Ground092A", 6]],
	"west_res": [["street", "Road007", 8], ["park", "park_sand", 6], ["lane", "Road009C", 8], ["verge", "Ground068", 6]],
	"beach_strip": [["dry_sand", "sand_01", 6], ["wet_sand", "damp_beach_sand_02", 6], ["backshore", "sand_03", 6], ["dune", "sand_02", 6]],
	"city_hills": [["rock", "Rock051", 5], ["scree", "Ground031", 5], ["soil", "Rock029", 6], ["scrub", "Rock063", 5]],
	"suburbs": [["soil", "Ground068", 6], ["street", "Road009C", 8], ["park", "park_sand", 6], ["lane", "Road013A", 8]],
	"farmland": [["soil", "Ground104", 10], ["soil_dark", "Ground068", 10], ["track", "Road013A", 10], ["ridge", "Rock063", 8]],
	"port": [["apron", "Ground092A", 8], ["yard", "Ground061", 6], ["hardstanding", "Ground048", 10], ["lane", "Road009C", 8]],
	"industrial": [["hardstanding", "Ground048", 10], ["gravel", "Ground031", 6], ["paving", "Ground093C", 6], ["lane", "Road009C", 8]],
	"desert_village": [["sand", "Ground057", 8], ["rock", "Rock029", 6], ["soil", "Ground109", 8], ["road", "Road013A", 8]],
	"nw_coastal_town": [["sand", "Ground057", 8], ["road", "Road013A", 8], ["gravel", "Ground061", 6], ["beach", "sand_02", 8]],
	"coastal_hwy": [["gravel", "Ground061", 10], ["soil", "Ground111", 10], ["asphalt", "Asphalt025C", 10], ["ridge", "Rock063", 8]],
	"dirt_airstrip": [["hardstanding", "Ground048", 12], ["gravel", "Ground031", 10], ["verge", "Ground061", 10], ["soil", "Ground111", 10]],
}

func _init() -> void:
	for zone in ZONES:
		var assets := Terrain3DAssets.new()
		assets.resource_name = zone + "_terrain3d"
		var slots: Array = ZONES[zone]
		for i in slots.size():
			var role: String = slots[i][0]
			var set_name: String = slots[i][1]
			var tile: float = slots[i][2]
			var tex := Terrain3DTextureAsset.new()
			tex.set_asset_name(role + "_" + set_name)
			tex.set_id(i)
			var ap := BASE + "/textures/" + set_name + "_albedo_height.dds"
			var np := BASE + "/textures/" + set_name + "_normal_rough.dds"
			if not FileAccess.file_exists(ap) or not FileAccess.file_exists(np):
				print("MISSING DDS for ", set_name)
				continue
			tex.set_albedo_texture(load(ap))
			tex.set_normal_texture(load(np))
			tex.set_uv_scale(1.0 / tile)
			assets.set_texture_asset(i, tex)
		var out := BASE + "/assets/" + zone + ".tres"
		var err := assets.save(out)
		print(zone, " -> ", out, "  err=", err)
	quit()
