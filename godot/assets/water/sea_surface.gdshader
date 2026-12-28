shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Water surface clipped to the coastline: the mesh only exists where the terrain is
// below sea level, so the shoreline is the terrain's own 0 m contour and nothing can
// z-fight. Depth comes from the scene depth buffer, not from a second texture.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : source_color, filter_linear_mipmap, repeat_enable;

uniform vec3 shallow_color : source_color = vec3(0.36, 0.62, 0.65);
uniform vec3 deep_color : source_color = vec3(0.03, 0.17, 0.25);
uniform float shallow_depth_m = 1.6;
uniform float deep_depth_m = 14.0;
uniform float shallow_alpha = 0.35;
uniform float deep_alpha = 0.96;
uniform vec3 foam_color : source_color = vec3(0.94, 0.95, 0.94);
uniform float foam_width_m = 1.4;
uniform float foam_amount = 1.0;
uniform float normal_uv_per_m = 0.09;
uniform float normal_scale = 0.35;
uniform float scroll_speed = 0.03;
uniform float reflect_strength : hint_range(0.0, 1.0) = 0.25;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world.xz * normal_uv_per_m;
	vec3 n1 = texture(normal_tex, uv + vec2(TIME * scroll_speed, TIME * scroll_speed * 0.6)).rgb;
	vec3 n2 = texture(normal_tex, uv * 1.9 - vec2(TIME * scroll_speed * 0.7, TIME * scroll_speed * 0.4)).rgb;
	vec3 n = normalize(mix(n1, n2, 0.45) * 2.0 - 1.0);

	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, raw) * 2.0 - 1.0, 1.0);
	view.xyz /= view.w;
	float thickness = max(-view.z - (-VERTEX.z), 0.0);

	float t = clamp(thickness / deep_depth_m, 0.0, 1.0);
	vec3 col = mix(shallow_color, deep_color, smoothstep(0.0, 1.0, t));
	float a = mix(shallow_alpha, deep_alpha, smoothstep(0.0, 0.45, thickness / shallow_depth_m));

	float foam = 1.0 - smoothstep(0.0, foam_width_m, thickness);
	foam *= 0.65 + 0.35 * sin(uv.x * 7.0 + TIME * 1.4) * sin(uv.y * 6.3 - TIME * 1.1);
	foam = clamp(foam, 0.0, 1.0) * foam_amount;
	col = mix(col, foam_color, foam * 0.9);
	a = max(a, foam * 0.95);

	// far water must dissolve into the fog, never end in a hard strip at the far plane
	float cam_dist = length(v_world - CAMERA_POSITION_WORLD);
	a *= 1.0 - smoothstep(1800.0, 4600.0, cam_dist);

	ALBEDO = col;
	ALPHA = a;
	ROUGHNESS = mix(0.06, 0.30, foam);
	METALLIC = reflect_strength;
	SPECULAR = 0.6;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_scale;
}
