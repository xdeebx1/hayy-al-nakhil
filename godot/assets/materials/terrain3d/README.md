# Terrain3D texture sets — Hayy al-Nakhil

Built to the Terrain3D 1.1.0 texture format (docs: Preparing Textures):
each set is 2 files, channel packed exactly as Terrain3D expects:

    <Set>_albedo_height.dds   RGB = albedo        A = height
    <Set>_normal_rough.dds    RGB = normal (OpenGL) A = roughness

22 sets, 512x512, DDS BC3/DXT5 with full mipmaps. DDS is the format Terrain3D
recommends: Godot uses the file directly, no import settings, no re-compression.
All albedo files are the same size and format, all normal files are the same size
and format, which is what the two Texture2DArrays require.

## Where to put it
    parts/materials/terrain3d/textures/  ->  assets/materials/terrain3d/textures/
    parts/materials/terrain3d/assets/    ->  assets/materials/terrain3d/assets/
    parts/materials/terrain3d/tools/     ->  assets/materials/terrain3d/tools/

The .tres files reference `res://assets/materials/terrain3d/textures/...`.

## Assets
- `assets/all_zones.tres` — one Terrain3DAssets with all 22 sets (under the 32 limit).
  Use this if the whole island is one terrain and zones are painted, not swapped.
- `assets/<zone>.tres` — 14 zone files, 4 slots each, ordered by importance.
  Assign the zone file to Terrain3D's `assets` property when working region by region.

## uv_scale
`uv_scale` is repeats per metre: 0.167 = one texture repeat every 6 m, 0.125 = every 8 m,
0.100 = every 10 m (the Terrain3D default). Every value in this pack comes from
`terrain3d_textures.csv`, which carries the metre figure next to it.

## If the .tres files do not open
Run `tools/build_terrain3d_assets.gd` from the Godot script editor. It rebuilds the same
asset files from the DDS in the folder, using the zone table at the top of the script.
This is the fallback if a Terrain3D version change alters the resource format.

## Rebuilding from his full-resolution originals
`tools/pack_terrain3d.py` takes a folder of texture sets (albedo, normal, roughness,
displacement) and rebuilds the DDS at any size. Run it with `--size 1024` once the full-res
sets are in the project; the file names and the .tres references stay the same.

## Not included, on purpose
No vegetation set: his vegetation is glTF models (grass_bermuda_01_2k, grass_medium_01/02_2k,
coconut_palm_sketchfab, island_tree_01/02_2k, jacaranda_tree_2k), not surface textures.
The ground under planting uses the zone's sand/soil slot; `Rock063` is the only set in his
library whose albedo carries vegetation, and it sits in city_hills and farmland.
