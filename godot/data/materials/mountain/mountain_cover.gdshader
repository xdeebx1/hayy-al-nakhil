shader_type spatial;
// Mountain cover for Hayy al-Nakhil. Works on gl_compatibility (GLES3):
// no screen texture, no depth texture, no compute. 4 library texture sets +
// a procedural snow branch. Blend is driven by world height and slope only,
// so the same shader works on any mountain mesh (it is not Terrain3D).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// ---- height frame (metres, world space)
uniform float base_height : hint_range(-500.0, 4000.0) = 40.0;
uniform float peak_height : hint_range(0.0, 4000.0) = 2586.8;

// ---- band edges, as a fraction of (peak - base)
uniform float band_gravel_end : hint_range(0.0, 1.0) = 0.16;
uniform float band_scree_end : hint_range(0.0, 1.0) = 0.44;
uniform float band_rock_end : hint_range(0.0, 1.0) = 0.78;
uniform float band_blend : hint_range(0.01, 0.30) = 0.10;

// ---- slope gates (0 = flat, 1 = vertical)
uniform float slope_steep : hint_range(0.0, 1.0) = 0.62;
uniform float slope_snow_max : hint_range(0.0, 1.0) = 0.50;
uniform float snowline : hint_range(0.0, 1.0) = 0.72;
uniform float snow_noise : hint_range(0.0, 0.30) = 0.10;

// ---- tiling, metres per repeat
uniform float scale_sand : hint_range(0.0, 1.0) = 0.10;
uniform float scale_scree : hint_range(0.0, 1.0) = 0.16;
uniform float scale_rock : hint_range(0.0, 1.0) = 0.14;

// ---- library sets
uniform sampler2D sand_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D scree_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D scree_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D darkrock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D darkrock_normal : hint_normal, filter_linear_mipmap, repeat_enable;

// ---- per-slot roughness and normal strength (Terrain3D-style single value per set)
uniform float rough_sand : hint_range(0.0, 1.0) = 0.92;
uniform float rough_scree : hint_range(0.0, 1.0) = 0.88;
uniform float rough_rock : hint_range(0.0, 1.0) = 0.80;
uniform float rough_darkrock : hint_range(0.0, 1.0) = 0.82;
uniform float rough_snow : hint_range(0.0, 1.0) = 0.45;
uniform float normal_depth : hint_range(0.0, 3.0) = 1.0;

uniform vec3 snow_color : source_color = vec3(0.93, 0.95, 0.98);
uniform vec3 snow_shade : source_color = vec3(0.72, 0.79, 0.90);

varying vec3 v_wpos;
varying vec3 v_wnrm;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// triplanar fetch: no UVs needed, no stretching on the steep faces
vec3 tri(sampler2D t, vec3 p, vec3 w, float s) {
	vec3 a = texture(t, p.zy * s).rgb;
	vec3 b = texture(t, p.xz * s).rgb;
	vec3 c = texture(t, p.xy * s).rgb;
	return a * w.x + b * w.y + c * w.z;
}

// world-space triplanar normal, whiteout blended with the geometric normal.
// Approximation on purpose: it stays correct on every face and costs one texture
// fetch per axis, which matters on gl_compatibility.
vec3 tri_n(sampler2D t, vec3 p, vec3 w, float s, vec3 wn) {
	vec3 nx = texture(t, p.zy * s).xyz * 2.0 - 1.0;
	vec3 ny = texture(t, p.xz * s).xyz * 2.0 - 1.0;
	vec3 nz = texture(t, p.xy * s).xyz * 2.0 - 1.0;
	nx.xy *= normal_depth; ny.xy *= normal_depth; nz.xy *= normal_depth;
	vec3 tn = nx.zyx * w.x + ny.xzy * w.y + nz.xyz * w.z;
	return normalize(vec3(tn.x, tn.z, tn.y) + wn);
}

// cheap value noise for the snow edge and the rock breakup
float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash(i);
	float n100 = hash(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void fragment() {
	vec3 wn = normalize(v_wnrm);
	vec3 w = abs(wn);
	w = pow(w, vec3(4.0));
	w /= (w.x + w.y + w.z);

	float rel = clamp((v_wpos.y - base_height) / max(peak_height - base_height, 1.0), 0.0, 1.0);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float n = vnoise(v_wpos * 0.0025) * 0.6 + vnoise(v_wpos * 0.011) * 0.4;

	// altitude bands, each edge jittered by the noise so the lines are not contours
	float j = (n - 0.5) * band_blend;
	float w_sand = 1.0 - smoothstep(band_gravel_end + j - band_blend, band_gravel_end + j + band_blend, rel);
	float w_scree = smoothstep(band_gravel_end + j - band_blend, band_gravel_end + j + band_blend, rel)
			* (1.0 - smoothstep(band_scree_end + j - band_blend, band_scree_end + j + band_blend, rel));
	float w_rock = smoothstep(band_scree_end + j - band_blend, band_scree_end + j + band_blend, rel)
			* (1.0 - smoothstep(band_rock_end + j - band_blend, band_rock_end + j + band_blend, rel));
	float w_dark = smoothstep(band_rock_end + j - band_blend, band_rock_end + j + band_blend, rel);

	// steep faces are bare rock at every altitude: this is what stops the mountain
	// from looking like a painted gradient
	float steep = smoothstep(slope_steep - 0.12, slope_steep + 0.12, slope);
	w_dark = mix(w_dark, max(w_dark, 0.85), steep);
	w_rock = mix(w_rock, max(w_rock, 0.55) * (1.0 - steep), steep);
	w_sand *= (1.0 - steep);
	w_scree *= (1.0 - steep * 0.7);

	// snow: above the snowline, on ground flat enough to hold it, patchy
	float snow_mask = smoothstep(snowline + (n - 0.5) * snow_noise * 2.0, snowline + 0.10 + (n - 0.5) * snow_noise * 2.0, rel)
			* (1.0 - smoothstep(slope_snow_max - 0.10, slope_snow_max + 0.10, slope));
	float w_snow = snow_mask;

	float total = w_sand + w_scree + w_rock + w_dark + w_snow + 0.0001;
	w_sand /= total; w_scree /= total; w_rock /= total; w_dark /= total; w_snow /= total;

	vec3 alb = vec3(0.0);
	vec3 nrm = vec3(0.0);
	float rough = 0.0;

	alb += tri(sand_albedo, v_wpos, w, scale_sand) * w_sand;
	nrm += tri_n(sand_normal, v_wpos, w, scale_sand, wn) * w_sand;
	rough += rough_sand * w_sand;

	alb += tri(scree_albedo, v_wpos, w, scale_scree) * w_scree;
	nrm += tri_n(scree_normal, v_wpos, w, scale_scree, wn) * w_scree;
	rough += rough_scree * w_scree;

	alb += tri(rock_albedo, v_wpos, w, scale_rock) * w_rock;
	nrm += tri_n(rock_normal, v_wpos, w, scale_rock, wn) * w_rock;
	rough += rough_rock * w_rock;

	alb += tri(darkrock_albedo, v_wpos, w, scale_rock * 0.8) * w_dark;
	nrm += tri_n(darkrock_normal, v_wpos, w, scale_rock * 0.8, wn) * w_dark;
	rough += rough_darkrock * w_dark;

	// snow: procedural, no texture in the library. Slight blue in the hollows.
	vec3 snow = mix(snow_shade, snow_color, clamp(n * 1.4, 0.0, 1.0));
	alb += snow * w_snow;
	rough += rough_snow * w_snow;

	ALBEDO = alb;
	NORMAL = normalize(nrm);
	ROUGHNESS = clamp(rough, 0.0, 1.0);
	SPECULAR = 0.35;
	METALLIC = 0.0;
}
