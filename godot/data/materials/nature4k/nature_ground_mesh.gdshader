// For MeshInstance3D planes. Not for Terrain3D - use the material override patch for that.
shader_type spatial;
// Natural ground by atlas: 6 Poly Haven 4K PBR sets in ONE albedo atlas + ONE normal atlas
// + one control map + one detail grain map. Four samplers, no texture array. Ground only.
//
//   nature_albedo : RGB = albedo (sRGB),  A = ambient occlusion
//   nature_normal : RGB = normal (OpenGL +Y), A = roughness
//   control       : R = base index / 255, G = second index / 255, B = blend, A = 255 on land, 0 on water
//                   (the shader paints ground only; the sea is a separate mesh)
// Index -> tile table: nature_manifest.json. Grid is 3 x 2.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D nature_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D nature_normal : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D control : filter_nearest, repeat_disable;
// centimetre-scale detail: a 1K grain set repeated every detail_metres. One extra sampler.
uniform sampler2D nature_detail : hint_normal, filter_linear_mipmap, repeat_enable;

uniform vec2 grid = vec2(3.0, 2.0);
uniform float tile_metres : hint_range(0.5, 64.0) = 3.0;
uniform float control_world_size : hint_range(10.0, 40000.0) = 9700.0;
uniform vec2 control_origin = vec2(0.0, 0.0);
uniform float normal_depth : hint_range(0.0, 3.0) = 1.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.85;
// Atlas mipmaps average across tile borders. Clamping the LOD keeps distant ground from
// turning into a mush of all six materials: at 2048 px tiles use 8.0, at 1024 px use 7.0.
uniform float max_lod : hint_range(0.0, 12.0) = 7.0;

// --- macro variation: the same atlas sampled again at a very large scale, so the ground is
// not one uniform carpet. One extra texture fetch, no extra sampler and no extra texture.
uniform float macro_metres : hint_range(50.0, 3000.0) = 450.0;
uniform float macro_strength : hint_range(0.0, 0.8) = 0.30;   // brightness spread
uniform float macro_rough : hint_range(0.0, 0.5) = 0.18;      // roughness spread
uniform float tint_strength : hint_range(0.0, 1.0) = 0.45;    // dry grass colour spread
uniform vec3 tint_a : source_color = vec3(0.86, 0.90, 0.72);  // pale green
uniform vec3 tint_b : source_color = vec3(1.04, 0.96, 0.72);  // pale yellow

// detail grain (normal RGB, roughness A)
uniform float detail_metres : hint_range(0.1, 4.0) = 1.5;
uniform float detail_normal : hint_range(0.0, 2.0) = 1.0;
uniform float detail_albedo : hint_range(0.0, 0.4) = 0.08;
uniform float detail_rough : hint_range(0.0, 0.3) = 0.05;
uniform float detail_fade_near : hint_range(0.0, 100.0) = 10.0;
uniform float detail_fade_far : hint_range(0.0, 200.0) = 30.0;

varying vec3 v_wpos;
varying vec3 v_wnrm;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 ctrl_uv(vec3 p) {
	return (vec2(p.x, -p.z) - control_origin) / control_world_size + 0.5;
}

vec2 tile_uv(vec2 uv, float idx) {
	float col = mod(idx, grid.x);
	float row = floor(idx / grid.x + 0.001);
	vec2 t = fract(uv) * 0.996 + 0.002;          // inset so the filter never reaches a neighbour
	return (vec2(col, row) + t) / grid;
}

vec4 tex_tile(sampler2D s, vec2 uv, float idx) {
	vec2 t = tile_uv(uv, idx);
	vec2 dx = dFdx(t);
	vec2 dy = dFdy(t);
	float lod = 0.5 * log2(max(dot(dx, dx), dot(dy, dy)));
	return textureLod(s, t, clamp(lod, 0.0, max_lod));
}

void fragment() {
	vec4 c = texture(control, ctrl_uv(v_wpos));
	vec3 wn = normalize(v_wnrm);
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= (w.x + w.y + w.z);

	float idx_a = floor(c.r * 255.0 + 0.5);
	float idx_b = floor(c.g * 255.0 + 0.5);
	float blend = c.b;

	vec3 s = vec3(1.0 / tile_metres);
	vec3 pa = v_wpos * s;
	vec2 uvx = pa.zy;
	vec2 uvy = pa.xz;
	vec2 uvz = pa.xy;

	vec4 A = tex_tile(nature_albedo, uvx, idx_a) * w.x
		   + tex_tile(nature_albedo, uvy, idx_a) * w.y
		   + tex_tile(nature_albedo, uvz, idx_a) * w.z;
	vec4 B = tex_tile(nature_albedo, uvx, idx_b) * w.x
		   + tex_tile(nature_albedo, uvy, idx_b) * w.y
		   + tex_tile(nature_albedo, uvz, idx_b) * w.z;

	vec4 NA = tex_tile(nature_normal, uvx, idx_a) * w.x
			+ tex_tile(nature_normal, uvy, idx_a) * w.y
			+ tex_tile(nature_normal, uvz, idx_a) * w.z;
	vec4 NB = tex_tile(nature_normal, uvx, idx_b) * w.x
			+ tex_tile(nature_normal, uvy, idx_b) * w.y
			+ tex_tile(nature_normal, uvz, idx_b) * w.z;

	ALBEDO = mix(A.rgb, B.rgb, blend);
	AO = mix(mix(A.a, B.a, blend), 1.0, 1.0 - ao_strength);
	AO_LIGHT_AFFECT = 0.35;

	vec3 tn = mix(NA.rgb, NB.rgb, blend) * 2.0 - 1.0;
	tn.xy *= normal_depth;
	NORMAL = normalize(vec3(tn.x, tn.z, tn.y) + wn);

	ROUGHNESS = mix(NA.a, NB.a, blend);

	// macro variation, driven by the same atlas at macro_metres scale
	vec4 M = tex_tile(nature_albedo, v_wpos.xz / macro_metres, idx_a);
	float mv = dot(M.rgb, vec3(0.299, 0.587, 0.114));
	vec3 macro_col = mix(vec3(1.0 - macro_strength), vec3(1.0 + macro_strength), mv);
	float grass = step(4.5, idx_a);
	vec3 tint = mix(vec3(1.0), mix(tint_a, tint_b, M.b), grass * tint_strength);
	ALBEDO = ALBEDO * macro_col * tint;
	ROUGHNESS = clamp(ROUGHNESS + (M.a - 0.5) * macro_rough * 2.0, 0.05, 1.0);

	// detail grain: full strength up close, gone by detail_fade_far so it never aliases
	float dcam = distance(v_wpos, CAMERA_POSITION_WORLD);
	float fade = 1.0 - smoothstep(detail_fade_near, detail_fade_far, dcam);
	if (fade > 0.001) {
		vec4 D = texture(nature_detail, v_wpos.xz / detail_metres);
		vec2 dn = D.rg * 2.0 - 1.0;                     // RG = detail normal xy (contrast boosted on build)
		NORMAL = normalize(NORMAL + vec3(dn.x, 0.0, dn.y) * detail_normal * fade);
		float grain = D.b;                              // B = grain for albedo breakup
		ALBEDO *= 1.0 + (grain - 0.5) * 2.0 * detail_albedo * fade;
		ROUGHNESS = clamp(ROUGHNESS + (D.a - 0.5) * 2.0 * detail_rough * fade, 0.05, 1.0);
	}

	SPECULAR = 0.35;
	METALLIC = 0.0;
}
