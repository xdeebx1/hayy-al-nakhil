# Terrain3D override patch for the nature atlas

Written against Terrain3D **v1.1.0-stable** (`src/shaders/main.glsl`).
Not compiled — there is no Godot on the machine this was written on.

Terrain3D's own shader already does the clipmap mesh, the heightmap displacement,
the terrain normals, the blend weights, the detiling and the autoshader. None of
that should be touched. The only thing that has to change is **where the ground
pixels come from**: Terrain3D reads two `sampler2DArray`s (albedo+AO and
normal+roughness), and we read two atlas `sampler2D`s instead.

That keeps the whole Terrain3D pipeline, including its painted control map: the
texture IDs 0..5 in the control map select tiles 0..5 of the atlas.

## 0. How to get the file to patch

In the Terrain3D material, tick `shader_override_enabled` and leave the shader
slot empty. The addon then generates its default shader in the slot. That
generated shader is the file to patch — it is the same code as
`src/shaders/main.glsl` with the `//INSERT:` markers resolved for the current
renderer and feature flags. Patching the generated file (not the upstream one)
is what keeps it working on Compatibility, Mobile and Forward+ alike.

If the version you run is 0.9.x, the include is `hex_grid.gdshaderinc` instead
and the generated file differs — send that file and this patch is re-cut against
it.

## 1. Uniforms — add next to the other uniforms

```glsl
// ---- nature atlas ----
uniform sampler2D nature_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nature_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nature_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2  nature_grid = vec2(3.0, 2.0);   // atlas is 3 x 2 tiles
uniform float nature_inset = 0.002;           // half-texel guard against tile bleeding
uniform float tile_metres = 3.0;              // metres per atlas tile
uniform float macro_metres = 450.0;           // macro variation repeat
uniform float macro_strength = 0.30;
uniform float macro_rough = 0.18;
uniform float tint_strength = 0.45;
uniform vec3  tint_a = vec3(0.86, 0.90, 0.72);
uniform vec3  tint_b = vec3(1.04, 0.96, 0.72);
uniform float detail_metres = 1.5;
uniform float detail_normal = 1.0;
uniform float detail_albedo = 0.08;
uniform float detail_rough = 0.05;
uniform float detail_fade_near = 10.0;
uniform float detail_fade_far = 30.0;
```

## 2. Helpers — add above `fragment()`

```glsl
vec2 nature_tile_uv(vec2 uv, float idx) {
	float col = mod(idx, nature_grid.x);
	float row = floor(idx / nature_grid.x + 0.001);   // tile 0 is the top-left of the atlas
	vec2 t = fract(uv) * (1.0 - 2.0 * nature_inset) + nature_inset;
	return (vec2(col, row) + t) / nature_grid;
}

// ddx/ddy are Terrain3D's own derivatives, scaled down into atlas space so
// anisotropic filtering and mip selection stay correct after tiling.
vec4 nature_tex(sampler2D s, vec2 uv, float idx, vec2 ddx, vec2 ddy) {
	vec2 t = nature_tile_uv(uv, idx);
	return textureGrad(s, t, ddx / (nature_grid * tile_metres), ddy / (nature_grid * tile_metres));
}
```

## 3. The two lookups — replace in both the 1st and the 2nd texture block

There are two identical pairs of lines, one inside `if (blend < 1.0)` and one
inside `if (blend > 0.0 && ...)`. Replace the pair in **both** places.

```glsl
// find
vec4 alb = textureGrad(_texture_array_albedo, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
vec4 nrm = textureGrad(_texture_array_normal, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
// replace with
vec4 alb = nature_tex(nature_albedo, id_uv / tile_metres, float(id), id_dd.xy, id_dd.zw);
vec4 nrm = nature_tex(nature_normal, id_uv / tile_metres, float(id), id_dd.xy, id_dd.zw);
```

## 4. Normal unpacking — one line, in both blocks

The atlas stores the tangent normal as `(x, y, z)` with +Y up in RGB. Terrain3D
expects `(x, z, y)` because it swizzles `.xzy` here. So drop the swizzle:

```glsl
// find
nrm.xyz = fma(nrm.xzy, vec3(2.0), vec3(-1.0));
// replace with
nrm.xyz = fma(nrm.xyz, vec3(2.0), vec3(-1.0));
```

Everything after this line keeps working as-is: `ao` comes from the normal's
length, `nrm.a` is roughness (the atlas stores roughness in A), and
`alb.a` is AO (the atlas stores AO in A).

## 5. Macro variation and the detail grain — add after the material block

The block ends with the closing `}` of the second texture `if`. Right after it:

```glsl
// ---- macro variation: one albedo tile every macro_metres ----
vec4  M  = texture(nature_albedo, nature_tile_uv(v_wpos.xz / macro_metres, 0.0));
float mv = dot(M.rgb, vec3(0.299, 0.587, 0.114));
vec3  macro_col = mix(vec3(1.0 - macro_strength), vec3(1.0 + macro_strength), mv);
mat.albedo_height.rgb *= macro_col;
mat.normal_rough.a = clamp(mat.normal_rough.a + (M.a - 0.5) * macro_rough * 2.0, 0.05, 1.0);
```

Then, just before the `//INSERT: OUTPUT_ALBEDO`-resolved lines at the end of
`fragment()`, add the detail grain:

```glsl
// ---- detail grain: visible 1-10 m, gone by 30 m ----
float dcam = distance(v_wpos, CAMERA_POSITION_WORLD);
float fade = 1.0 - smoothstep(detail_fade_near, detail_fade_far, dcam);
if (fade > 0.001) {
	vec4 D = texture(nature_detail, v_wpos.xz / detail_metres);
	vec2 dn = D.rg * 2.0 - 1.0;                                  // RG = detail normal xy
	NORMAL = normalize(NORMAL + vec3(dn.x, 0.0, dn.y) * detail_normal * fade);
	mat.albedo_height.rgb *= 1.0 + (D.b - 0.5) * 2.0 * detail_albedo * fade;  // B = grain
	mat.normal_rough.a = clamp(mat.normal_rough.a + (D.a - 0.5) * 2.0 * detail_rough * fade, 0.05, 1.0);
}
```

`v_wpos` is Terrain3D's world-space position variable in `fragment()`; if the
generated shader names it differently, use whatever it calls the world position
(the same variable the terrain normal code uses).

## 6. What this does NOT do

- It does not replace Terrain3D's control map. Texture IDs 0..5 in the painted
  control map select atlas tiles 0..5. The atlas order is: 0 dry sand, 1 wet
  sand, 2 rock, 3 gravel, 4 dirt, 5 dry grass.
- It does not touch the vertex code, the heightmap displacement, the clipmap,
  the normals, the detiling or the autoshader.
- `nature_control.png` (the 2048 world map) is **not** used by this shader. It
  was built for the standalone plane mesh. On Terrain3D the control map is
  painted per region at 1 m per vertex, so importing the 2048 map (4.74 m per
  texel over 9.7 km) would need a resample to region resolution first — a
  separate job, and the integrator's call whether to do it or repaint.

## 7. The check that matters

Load a scene with a real Terrain3D node with regions and height data. If the
terrain draws as a flat grid on y = 0, the override dropped the vertex code and
the patch was applied to the wrong file. Then look at the ground at 1.5 m: grain
visible, at 10 m still visible, gone at 30 m.
