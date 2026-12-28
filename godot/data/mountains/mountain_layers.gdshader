shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Four library surfaces plus snow, blended by slope, height and sun side.
// Triplanar: no UVs needed, so the heightfield mesh stays untouched.
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;   // high rock
uniform sampler2D rock_rough  : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D sun_albedo  : source_color, filter_linear_mipmap, repeat_enable;   // sunward rock
uniform sampler2D sun_rough   : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_albedo : source_color, filter_linear_mipmap, repeat_enable;   // foothill sand
uniform sampler2D sand_rough  : hint_default_white, filter_linear_mipmap, repeat_enable;

uniform vec3 snow_color : source_color = vec3(1.0, 0.99, 0.97);
uniform float snow_roughness : hint_range(0.0, 1.0) = 0.92;

uniform float rock_uv_per_m = 0.0015;
uniform float sand_uv_per_m = 0.0012;
uniform float sun_uv_per_m  = 0.0018;
uniform float slope_rock = 0.42;
uniform float slope_soft = 0.18;
uniform float sand_top_m = 220.0;     // sand gives way to rock above this
uniform vec3 sun_dir = vec3(-0.55, 0.62, 0.55);
uniform float snow_line_m = 2350.0;
uniform float snow_blend_m = 120.0;
uniform float snow_max_slope = 0.35;
uniform float rock_tint = 1.0;
uniform float sand_tint = 1.0;

varying vec3 wpos;
varying vec3 wnorm;

// two scales mixed, so a single tiling does not read as a grid
vec3 tri2(sampler2D tex, vec3 p, vec3 n, float s) {
	vec3 b = abs(n);
	b = b / max(b.x + b.y + b.z, 0.0001);
	vec3 a1 = texture(tex, p.zy * s).rgb * b.x + texture(tex, p.xz * s).rgb * b.y + texture(tex, p.xy * s).rgb * b.z;
	vec3 a2 = texture(tex, p.zy * s * 3.7 + vec2(0.31, 0.17)).rgb * b.x
	        + texture(tex, p.xz * s * 3.7 + vec2(0.11, 0.53)).rgb * b.y
	        + texture(tex, p.xy * s * 3.7 + vec2(0.73, 0.29)).rgb * b.z;
	return mix(a1, a2, 0.35);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	float slope = 1.0 - clamp(n.y, 0.0, 1.0);

	vec3 rock = tri2(rock_albedo, wpos, n, rock_uv_per_m) * rock_tint;
	vec3 sand = tri2(sand_albedo, wpos, n, sand_uv_per_m) * sand_tint;
	vec3 sunr = tri2(sun_albedo, wpos, n, sun_uv_per_m) * rock_tint;
	float rr = tri2(rock_rough, wpos, n, rock_uv_per_m).r;
	float sr = tri2(sand_rough, wpos, n, sand_uv_per_m).r;
	float ur = tri2(sun_rough, wpos, n, sun_uv_per_m).r;

	// sand at the bottom, rock on the slopes and above the sand band
	float w_rock = smoothstep(slope_rock - slope_soft, slope_rock + slope_soft, slope);
	w_rock = max(w_rock, smoothstep(sand_top_m, sand_top_m * 2.2, wpos.y));
	vec3 col = mix(sand, rock, w_rock);
	float rough = mix(sr, rr, w_rock);

	// warm rock on the faces that look at the sun, above the shoreline
	float facing = clamp(dot(n, normalize(sun_dir)), 0.0, 1.0);
	float w_sun = pow(facing, 2.0) * smoothstep(120.0, 520.0, wpos.y) * 0.75;
	col = mix(col, sunr, w_sun);
	rough = mix(rough, ur, w_sun);

	// snow only high up and only where it can sit
	float w_snow = smoothstep(snow_line_m, snow_line_m + snow_blend_m, wpos.y)
	             * (1.0 - smoothstep(snow_max_slope, snow_max_slope + 0.25, slope));
	col = mix(col, snow_color, w_snow);
	rough = mix(rough, snow_roughness, w_snow);

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.35, 0.02, w_snow);        // snow must not mirror the sky
	AO = mix(1.0, 0.18, w_snow);               // and must not be tinted by the blue sky ambient
	EMISSION = snow_color * 0.55 * w_snow;     // snow keeps its own brightness
}
