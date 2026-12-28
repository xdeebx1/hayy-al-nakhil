extends RefCounted
class_name HayySky
## Sky, distance fog and sun rig for Hayy al-Nakhil — the deliverable of the
## sky/fog/lighting pass. Values and where they come from: parts/sky/README.md.
## Every number here is either measured from the HDR itself or chosen against the
## 10 km visibility target; nothing is left at an engine default.
##
## Usage:
##   var env := HayySky.build_environment("noon")
##   $WorldEnvironment.environment = env
##   HayySky.apply_sun($Sun, "noon")

const HDR_DIR := "res://assets/sky/"

const PRESETS := {
	"sunset": {
		"hdr": "kiara_8_sunset_2k.hdr",
		"sun_dir": Vector3(-0.6673, 0.0609, 0.7423),
		"sun_color": Color(1.0, 0.692, 0.148),
		"sun_energy": 1.5,
		"sun_angle_deg": 0.6,
		"sky_energy": 1.0,
		"exposure": 0.5,
		"fog_color": Color(0.477, 0.254, 0.098),
		"fog_energy": 1.0,
		"fog_begin": 300.0,
		"fog_end": 45000.0,
		"fog_curve": 1.0,
		"fog_sky_affect": 0.30,
		"fog_aerial": 0.90,
		"fog_sun_scatter": 0.15,
		"glow": true,
		"views": [{"name": "sun", "az": -144.0}, {"name": "west", "az": -90.0}, {"name": "coast", "az": 60.0}],
	},
	"noon": {
		"hdr": "qwantani_noon_puresky_2k.hdr",
		"sun_dir": Vector3(-0.3799, 0.7643, 0.5211),
		"sun_color": Color(1.0, 0.969, 0.935),
		"sun_energy": 1.7,
		"sun_angle_deg": 0.5,
		"sky_energy": 1.0,
		"exposure": 0.9,
		"fog_color": Color(0.199, 0.232, 0.275),
		"fog_energy": 1.0,
		"fog_begin": 300.0,
		"fog_end": 45000.0,
		"fog_curve": 1.0,
		"fog_sky_affect": 0.30,
		"fog_aerial": 0.90,
		"fog_sun_scatter": 0.08,
		"glow": false,
		"views": [{"name": "west", "az": -90.0}, {"name": "coast", "az": 60.0}],
	},
	"night": {
		"hdr": "qwantani_night_puresky_2k.hdr",
		"sun_dir": Vector3(-0.6696, 0.1311, 0.7311),
		"sun_color": Color(0.784, 1.0, 0.985),
		"sun_energy": 0.15,
		"sun_angle_deg": 1.0,
		"sky_energy": 1.0,
		"exposure": 0.25,
		"fog_color": Color(0.371, 0.344, 0.330),
		"fog_energy": 1.0,
		"fog_begin": 300.0,
		"fog_end": 45000.0,
		"fog_curve": 1.0,
		"fog_sky_affect": 0.25,
		"fog_aerial": 0.90,
		"fog_sun_scatter": 0.05,
		"glow": false,
		"views": [{"name": "moon", "az": 78.0}, {"name": "west", "az": -90.0}],
	},
}


static func build_environment(preset_name: String) -> Environment:
	var p: Dictionary = PRESETS[preset_name]
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load(HDR_DIR + str(p["hdr"]))
	pano.filter = true
	pano.energy_multiplier = p["sky_energy"]

	var sky := Sky.new()
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = p["exposure"]

	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = p["fog_color"]
	e.fog_light_energy = p["fog_energy"]
	e.fog_depth_begin = p["fog_begin"]
	e.fog_depth_end = p["fog_end"]
	e.fog_depth_curve = p["fog_curve"]
	e.fog_sky_affect = p["fog_sky_affect"]
	e.fog_aerial_perspective = p["fog_aerial"]
	e.fog_sun_scatter = p["fog_sun_scatter"]

	if p["glow"]:
		e.glow_enabled = true
		e.glow_intensity = 0.35
		e.glow_strength = 1.0
		e.glow_bloom = 0.02
		e.glow_hdr_threshold = 1.0
	return e


static func apply_sun(sun: DirectionalLight3D, preset_name: String) -> void:
	var p: Dictionary = PRESETS[preset_name]
	sun.light_color = p["sun_color"]
	sun.light_energy = p["sun_energy"]
	sun.light_angular_distance = p["sun_angle_deg"]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 4000.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var d: Vector3 = p["sun_dir"]
	sun.look_at_from_position(Vector3.ZERO, -d, Vector3.UP)
