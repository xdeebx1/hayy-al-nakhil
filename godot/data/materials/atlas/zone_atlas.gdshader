shader_type spatial;
// Zone cover by atlas: the whole library in ONE albedo atlas + ONE normal atlas
// + one control map. 3 samplers total instead of 22 texture-array layers, which is
// what was hanging the software Vulkan path.
//
// control map, RGBA8, filter = Nearest, Repeat = Disabled:
//   R = base set index   (0..21, stored as index/255)
//   G = overlay set index
//   B = blend between them (0 = all base, 1 = all overlay)
//   A = reserved (roughness offset, 0.5 = no change)
// The index -> tile table is atlas_manifest.csv.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D atlas_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D control : filter_nearest, repeat_disable;

uniform vec2 grid = vec2(6.0, 4.0);          // atlas columns, rows
uniform float tile_metres : hint_range(0.5, 64.0) = 6.0;   // world metres per texture repeat
uniform float control_world_size : hint_range(10.0, 40000.0) = 9700.0;  // control map covers this many metres
uniform vec2 control_origin = vec2(0.0, 0.0); // world XZ of the control map's centre
uniform float normal_depth : hint_range(0.0, 3.0) = 1.0;
uniform float rough_base : hint_range(0.0, 1.0) = 0.85;

varying vec3 v_wpos;
varying vec3 v_wnrm;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 ctrl_uv(vec3 p) {
	// north-up: Godot's V=0 is the top row of the image, world +Z is north
	return (vec2(p.x, -p.z) - control_origin) / control_world_size + 0.5;
}

vec2 tile_uv(vec2 uv, float idx) {
	float col = mod(idx, grid.x);
	float row = floor(idx / grid.x + 0.001);
	vec2 t = fract(uv) * 0.996 + 0.002;          // inset so mips never bleed a neighbour tile
	return (vec2(col, row) + t) / grid;
}

void fragment() {
	vec3 wn = normalize(v_wnrm);
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= (w.x + w.y + w.z);

	vec4 c = texture(control, ctrl_uv(v_wpos));
	float idx_a = floor(c.r * 255.0 + 0.5);
	float idx_b = floor(c.g * 255.0 + 0.5);
	float blend = c.b;

	vec3 s = vec3(1.0 / tile_metres);
	vec3 pa = v_wpos * s;
	vec2 uvx = pa.zy, uvy = pa.xz, uvz = pa.xy;

	vec3 alb_a = texture(atlas_albedo, tile_uv(uvx, idx_a)).rgb * w.x
			+ texture(atlas_albedo, tile_uv(uvy, idx_a)).rgb * w.y
			+ texture(atlas_albedo, tile_uv(uvz, idx_a)).rgb * w.z;
	vec3 alb_b = texture(atlas_albedo, tile_uv(uvx, idx_b)).rgb * w.x
			+ texture(atlas_albedo, tile_uv(uvy, idx_b)).rgb * w.y
			+ texture(atlas_albedo, tile_uv(uvz, idx_b)).rgb * w.z;

	vec3 n_a = texture(atlas_normal, tile_uv(uvx, idx_a)).rgb * w.x
			+ texture(atlas_normal, tile_uv(uvy, idx_a)).rgb * w.y
			+ texture(atlas_normal, tile_uv(uvz, idx_a)).rgb * w.z;
	vec3 n_b = texture(atlas_normal, tile_uv(uvx, idx_b)).rgb * w.x
			+ texture(atlas_normal, tile_uv(uvy, idx_b)).rgb * w.y
			+ texture(atlas_normal, tile_uv(uvz, idx_b)).rgb * w.z;

	ALBEDO = mix(alb_a, alb_b, blend);
	vec3 tn = mix(n_a, n_b, blend) * 2.0 - 1.0;
	tn.xy *= normal_depth;
	NORMAL = normalize(vec3(tn.x, tn.z, tn.y) + wn);
	ROUGHNESS = clamp(rough_base + (c.a - 0.5) * 0.4, 0.0, 1.0);
	SPECULAR = 0.35;
	METALLIC = 0.0;
}
