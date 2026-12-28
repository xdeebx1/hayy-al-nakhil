shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// Sea surface for Hayy al-Nakhil.
//
// Second pass, after the review of the first one. What changed and why:
//   1. No sine product on the surface. The ripple is a four-octave value-noise
//      height field in world space, drifting in different directions, so the
//      surface cannot produce concentric rings.
//   2. Foam is a metric strip at the waterline, not a depth threshold. The
//      distance from the waterline is measured in metres from the depth field
//      (water depth / local seabed slope), so the strip stays 1.5-3 m wide on a
//      gentle beach and on a steep one. A 2 m depth threshold painted the whole
//      near shore because the seabed is already 2.1 m down at the first cell.
//   3. Every octave is faded out once a pixel is too small to resolve it
//      (footprint from dFdx/dFdy), and the whole ripple fades to zero between
//      300 m and 400 m, so the surface is smooth where it used to alias into
//      longitudinal stripes. Short octaves live only near the camera.
//   4. Depth colour starts at 3.5 m, the palette is darker and the foam no
//      longer covers the sea, so the water reads as water instead of white.
//
// The only inputs are the depth buffer and these constants.

// --- colour -------------------------------------------------------------
uniform vec3 shallow_color : source_color = vec3(0.090, 0.330, 0.345);
uniform vec3 mid_color : source_color = vec3(0.020, 0.100, 0.150);
uniform vec3 deep_color : source_color = vec3(0.140, 0.260, 0.360);
uniform float depth_shallow : hint_range(0.0, 30.0) = 3.5;
uniform float depth_deep : hint_range(1.0, 80.0) = 26.0;

// --- foam ---------------------------------------------------------------
uniform vec3 foam_color : source_color = vec3(0.80, 0.85, 0.86);
uniform float foam_width : hint_range(0.5, 8.0) = 3.0;
uniform float foam_softness : hint_range(0.1, 3.0) = 1.5;
uniform float foam_amount : hint_range(0.0, 1.0) = 0.75;

// --- waves --------------------------------------------------------------
uniform float wave_strength : hint_range(0.0, 3.0) = 1.0;
uniform float wave_fade_start : hint_range(50.0, 2000.0) = 300.0;
uniform float wave_fade_end : hint_range(60.0, 3000.0) = 400.0;

// --- sky ----------------------------------------------------------------
uniform vec3 sky_tint : source_color = vec3(0.42, 0.55, 0.68);
// Far water has to melt into the horizon instead of ending on a dark band.
uniform vec3 horizon_color : source_color = vec3(0.58, 0.70, 0.80);
uniform float haze_distance : hint_range(200.0, 20000.0) = 900.0;
uniform float sky_reflection : hint_range(0.0, 0.5) = 0.08;

// Test hook: any value >= 0 pins the animation clock, so a capture is
// repeatable frame for frame. Leave at -1 in the game.
uniform float time_override = -1.0;

uniform sampler2D depth_tex : hint_depth_texture;

// Positions come from the vertex stage. The compatibility renderer does not
// hand the fragment stage a view-space VERTEX, so the surface position, the
// distance and the world position are interpolated from the vertex stage
// instead, which behaves the same on both renderers.
varying vec3 v_view;
varying vec3 v_world;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v_view = view.xyz;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Value noise with its analytic gradient: x = value, yz = d/dp.
// The analytic derivative is exact, so the surface normal does not depend on a
// finite-difference step that would have to fight the shortest wavelength.
vec3 value_noise_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	float k1 = b - a;
	float k2 = c - a;
	float k4 = a - b - c + d;
	return vec3(a + k1 * u.x + k2 * u.y + k4 * u.x * u.y,
			vec2(k1 + k4 * u.y, k2 + k4 * u.x) * du);
}

// How much of one octave survives at this pixel: nothing once the pixel is
// bigger than a fraction of the wavelength (that is the aliasing fix), nothing
// past the far fade, and the short octaves only near the viewer.
float octave_weight(float len_m, float footprint, float dist_cam, bool near_only) {
	float aa = 1.0 - smoothstep(len_m * 0.10, len_m * 0.35, footprint);
	float far_fade = 1.0 - smoothstep(wave_fade_start, wave_fade_end, dist_cam);
	float near_fade = 1.0;
	if (near_only) {
		near_fade = 1.0 - smoothstep(70.0, 170.0, dist_cam);
	}
	return aa * far_fade * near_fade;
}

// One octave: adds height * w and its world-space gradient * w.
void wave_octave(inout vec3 acc, vec2 p, float len_m, vec2 dir, float speed, float amp, float w, float t) {
	if (w < 0.001) {
		return;
	}
	vec2 uv = p / len_m + dir * (t * speed / len_m);
	vec3 n = value_noise_d(uv);
	acc.x += amp * w * n.x;
	acc.yz += amp * w * n.yz / len_m;
}

vec3 waves(vec2 p, float footprint, float dist_cam, float t) {
	vec3 acc = vec3(0.0);
	wave_octave(acc, p, 26.0, vec2(0.93, 0.36), 0.50, 0.55, octave_weight(26.0, footprint, dist_cam, false), t);
	wave_octave(acc, p, 11.0, vec2(-0.55, 0.83), 0.80, 0.22, octave_weight(11.0, footprint, dist_cam, false), t);
	wave_octave(acc, p, 4.2, vec2(0.35, -0.94), 1.30, 0.24, octave_weight(4.2, footprint, dist_cam, true), t);
	wave_octave(acc, p, 1.7, vec2(-0.87, -0.49), 2.00, 0.18, octave_weight(1.7, footprint, dist_cam, true), t);
	return acc;
}

void fragment() {
	float t = time_override >= 0.0 ? time_override : TIME;
	vec3 surf_v = v_view;                                   // view space
	float surf_dist = max(-surf_v.z, 0.001);                // along the view axis
	vec3 surf_w = v_world;
	float cam_dist = surf_dist;

	// Water depth as a true vertical distance. The first pass used the
	// difference of view-space z, which shrinks with camera pitch.
	// Depth conventions differ per renderer: OpenGL (compatibility) maps
	// [0,1] depth onto NDC z in [-1,1]; Vulkan (Forward+/Mobile) keeps NDC z
	// in [0,1] and reverses it.
	float depth_raw = texture(depth_tex, SCREEN_UV).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 depth_ndc = vec3(SCREEN_UV, depth_raw) * 2.0 - 1.0;
#else
	vec3 depth_ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
#endif
	vec4 scene_view = INV_PROJECTION_MATRIX * vec4(depth_ndc, 1.0);
	float scene_d = clamp(-(scene_view.z / scene_view.w), 0.0, 20000.0);
	vec3 seabed_v = surf_v * (scene_d / surf_dist);
	vec3 seabed_w = (INV_VIEW_MATRIX * vec4(seabed_v, 1.0)).xyz;
	// At the horizon the depth buffer is cleared, the reconstruction divides by
	// a vanishing w and the depth comes back as NaN. NaN would run through the
	// colour ramp and paint a black band under the horizon, so it is caught here
	// by a comparison that is false for NaN, and treated as open sea.
	float wd = surf_w.y - seabed_w.y;
	if (!(wd > -0.5)) {          // false for NaN and for nonsense negatives
		wd = 400.0;
	}
	float water_depth = clamp(wd, 0.0, 400.0);

	// Horizontal distance from the waterline, in metres: water depth divided by
	// the local seabed slope, with the slope read from the screen-space
	// derivative of the depth field.
	vec2 dwx = vec2(dFdx(surf_w.x), dFdy(surf_w.x));
	vec2 dwz = vec2(dFdx(surf_w.z), dFdy(surf_w.z));
	vec2 dh = vec2(dFdx(water_depth), dFdy(water_depth));
	float det = dwx.x * dwz.y - dwz.x * dwx.y;
	float dist_shore = 1000.0;
	if (abs(det) > 1e-9) {
		vec2 g = vec2(dwz.y * dh.x - dwz.x * dh.y, dwx.x * dh.y - dwx.y * dh.x) / det;
		float slope = length(g);
		// A real beach is never steeper than 45 degrees. A bigger slope means a
		// depth discontinuity (the edge of the seabed, the mask), not a shore.
		if (slope > 1e-5 && slope < 1.5) {
			dist_shore = water_depth / slope;
		}
	}

	// Depth colour: flat shallow tint until depth_shallow (3.5 m), then down to
	// the deep colour.
	float t_shallow = smoothstep(0.0, depth_shallow, water_depth);
	float t_deep = smoothstep(depth_shallow, depth_deep, water_depth);
	vec3 col = mix(shallow_color, mid_color, t_shallow);
	col = mix(col, deep_color, t_deep);

	// Ripple normal from the noise height field, using its analytic gradient.
	float fp = max(length(dFdx(surf_w.xz)), length(dFdy(surf_w.xz)));
	vec3 wv = waves(surf_w.xz, fp, cam_dist, t);
	vec2 grad = wv.yz * wave_strength;
	// Guard: at the horizon the noise coordinates get so large that the
	// gradient can come back as NaN, and a NaN normal lights the surface black.
	// The comparison is false for NaN, so this catches it too.
	if (!(dot(grad, grad) < 4.0)) {
		grad = vec2(0.0);
	}
	vec3 world_n = normalize(vec3(-grad.x, 1.0, -grad.y));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);

	// Foam strip on the waterline, broken up by two noise fields.
	float band = 1.0 - smoothstep(foam_width - foam_softness, foam_width, dist_shore);
	float wash = value_noise_d(surf_w.xz * 0.42 + vec2(t * 0.10, t * 0.06)).x;
	float lace = value_noise_d(surf_w.xz * 1.70 - vec2(t * 0.25, -t * 0.18)).x;
	float foam = band * (0.55 + 0.45 * wash) * (0.55 + 0.45 * lace);
	foam = max(foam, 0.75 * (1.0 - smoothstep(0.0, 0.12, water_depth)));
	foam *= step(water_depth, 20.0);   // foam belongs to the shore, not to open sea
	foam *= foam_amount;
	foam *= 1.0 - smoothstep(300.0, 800.0, cam_dist);

	col = mix(col, foam_color, clamp(foam, 0.0, 1.0));

	float fres = pow(1.0 - clamp(dot(view_n, normalize(-surf_v)), 0.0, 1.0), 5.0);
	col = mix(col, sky_tint, fres * sky_reflection);

	// Aerial perspective: with distance the surface goes to the horizon colour,
	// so the far sea dissolves into the sky instead of darkening to a hard edge.
	float haze = 1.0 - exp(-cam_dist / haze_distance);
	col = mix(col, horizon_color, clamp(haze, 0.0, 1.0) * 0.92);

	ALBEDO = col;
	ROUGHNESS = mix(0.35, 0.55, smoothstep(0.0, 260.0, cam_dist));
	METALLIC = 0.0;
	SPECULAR = 0.08;
	NORMAL = view_n;
	ALPHA = mix(mix(0.90, 0.98, t_shallow), 1.0, clamp(foam, 0.0, 1.0));
}
