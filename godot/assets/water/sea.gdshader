shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// Sea surface for Hayy al-Nakhil. Colour comes from the water depth behind the
// surface (read from the depth buffer), plus a foam line where the water meets land.
// No texture, no generated art: the only inputs are the depth buffer and these
// constants, which are the values the design review asked for.

uniform vec3 shallow_color : source_color = vec3(0.16, 0.58, 0.60);
uniform vec3 mid_color : source_color = vec3(0.06, 0.30, 0.42);
uniform vec3 deep_color : source_color = vec3(0.015, 0.075, 0.16);
uniform float depth_shallow : hint_range(0.0, 20.0) = 3.0;
uniform float depth_deep : hint_range(0.0, 60.0) = 22.0;
uniform vec3 foam_color : source_color = vec3(0.92, 0.95, 0.96);
uniform float foam_shore_m : hint_range(0.0, 40.0) = 6.0;   // band width from the shoreline, metres
uniform float foam_softness_m : hint_range(0.0, 40.0) = 4.0;
uniform float surface_ripple : hint_range(0.0, 1.0) = 0.015;

uniform sampler2D depth_tex : hint_depth_texture;

float linear_depth_at(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).x;
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
	vec4 view = inv_proj * vec4(ndc, 1.0);
	return -(view.z / view.w);
}

void fragment() {
	float scene_depth = linear_depth_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float surface_depth = -VERTEX.z;
	float water_depth = max(scene_depth - surface_depth, 0.0);

	float t_shallow = smoothstep(0.0, depth_shallow, water_depth);
	float t_deep = smoothstep(depth_shallow, depth_deep, water_depth);
	vec3 col = mix(shallow_color, mid_color, t_shallow);
	col = mix(col, deep_color, t_deep);

	// gentle ripple on the surface normal so the sun catches it
	// two crossing wave trains at different scales; no single low-frequency term,
	// so the surface never reads as concentric rings
	float r1 = sin(VERTEX.x * 0.055 + TIME * 0.55) * sin(VERTEX.z * 0.061 - TIME * 0.42);
	float r2 = sin((VERTEX.x + VERTEX.z) * 0.021 - TIME * 0.27);
	float r3 = sin((VERTEX.x - VERTEX.z * 0.7) * 0.14 + TIME * 0.9);
	float ripple = (r1 * 0.5 + r2 * 0.35 + r3 * 0.15);
	// fade the ripple out with distance from the camera, or it aliases into stripes
	float cam_dist = length(VERTEX - CAMERA_POSITION_WORLD);
	float ripple_fade = 1.0 - smoothstep(120.0, 400.0, cam_dist);
	vec3 n = normalize(NORMAL + vec3(ripple, 0.0, ripple * 0.7) * surface_ripple * ripple_fade);

	// foam: a band measured from the shoreline itself. UV.x carries the distance
	// to the nearest land cell, normalised to 200 m, baked by tools/build_sea.py.
	float shore_m = UV.x * 200.0;
	float foam = 1.0 - smoothstep(foam_shore_m, foam_shore_m + foam_softness_m, shore_m);
	foam *= 0.75 + 0.25 * sin(TIME * 1.4 + VERTEX.x * 0.2 + VERTEX.z * 0.2);
	col = mix(col, foam_color, clamp(foam, 0.0, 1.0));

	ALBEDO = col;
	ROUGHNESS = mix(0.08, 0.55, t_shallow);
	METALLIC = 0.0;
	SPECULAR = 0.65;
	NORMAL = n;
	ALPHA = mix(0.94, 1.0, t_shallow);
}
