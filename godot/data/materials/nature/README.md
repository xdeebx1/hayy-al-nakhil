# Natural ground — 6 sets, no city surfaces

Scope changed: the environment only, no city. This pack covers the natural ground and
nothing else — no paving, no asphalt, no kerbs, no lane markings.

| # | role | texture set | source | tile |
|---|------|-------------|--------|------|
| 0 | dry sand | sand_01 | Poly Haven 1k | 6 m |
| 1 | wet sand | damp_beach_sand_02 | Poly Haven 1k | 6 m |
| 2 | rock | Rock051 | ambientCG 1K-JPG | 5 m |
| 3 | gravel | Ground109 | ambientCG 1K-JPG | 6 m |
| 4 | dirt | Ground104 | ambientCG 1K-JPG | 7 m |
| 5 | low scrub | Ground068 | ambientCG 1K-JPG | 5 m |

Every set is from Ahmed's own library. Nothing new was downloaded.

## Files

    nature_terrain.tres           Terrain3DAssets, 6 slots — one asset for the whole island
    textures/<set>_albedo_height.dds   RGBA: RGB albedo, A height     (BC3, 512, mipmaps)
    textures/<set>_normal_rough.dds    RGBA: RGB normal (OpenGL +Y), A roughness
    atlas/nature_albedo.dds       1536 x 1024, 3 x 2 grid of 512 tiles
    atlas/nature_normal.dds       same grid
    atlas/nature_control.png      512 x 512 RGBA, R base index, G second index, B blend, A 128
    atlas/nature_ground.gdshader  mesh path: 2 texture samplers + control map
    nature_sets.csv               index, role, set, tile metres, uv_scale
    nature_control_preview.png    how the classes land on the DEM

## Two ways to run it

1. **Terrain3D, 6 slots** (`nature_terrain.tres`) — drop it on the Terrain3D node. Six array
   layers instead of 22: the array is a quarter of the memory and well under the 32 limit.
   If the software Vulkan path still struggles with six, that is a shader/array problem, not
   a texture count problem, and the atlas path below removes the array completely.
2. **Atlas path** (`atlas/`) — the shader on any ground mesh, 2 samplers plus the control map,
   no texture array at all. `control_world_size = 9700`, `control_origin = (0,0)`.

## How the classes are distributed

The control map is generated from the real DEM (30 m, max 48.35 m), not painted by hand:

    wet sand    h < 1.5 m
    dry sand    h < 4.5 m
    rock        slope >= 8 deg
    gravel      slope >= 4 deg
    low scrub   h > 8 m and slope < 4.5 deg
    dirt        everything else, broken up with two octaves of noise

Land share: scrub 57%, dirt 29%, gravel 8%, wet sand 3%, rock 2%, dry sand 1%.
The DEM is a low coastal plain, so rock only appears on the few steep faces (wadi banks,
the shoreline cliffs); that is the terrain, not a missing texture. If you want more rock
inland, lower the slope threshold in `nature_control_report.json`'s rule and rerun.

With the Terrain3D path you do not need the control map at all — paint the six layers in the
editor, or drive them from the same height/slope rule in a `ShaderMaterial`.

## Verified / not verified

- Verified: the DDS files are valid BC3 with mipmaps, the tiles are addressed correctly
  (the atlas maths is the same code that produced `atlas_test.png`), the control map indexes
  match `nature_sets.csv`.
- Not verified: no Godot on this machine, so `nature_terrain.tres` and the shader have not
  been opened in the editor. First run there is the real test.
