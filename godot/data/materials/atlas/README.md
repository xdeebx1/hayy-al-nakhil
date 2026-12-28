# Zone cover by atlas — 3 samplers instead of 22 slots

The hang was the texture-array size: 22 layers of 512 DDS on the software Vulkan path.
This pack replaces the whole array with two textures and one control map:

    atlas_albedo.dds   3072 x 2048   BC3/DXT5, mipmaps, 6 x 4 grid of 512 tiles
    atlas_normal.dds   3072 x 2048   same grid
    control_demo.png   256 x 256      RGBA8, nearest, no repeat

That is 3 samplers total for every surface in the library, instead of one array layer per set.

## Control map format
    R = base set index    / 255   (index -> tile table in atlas_manifest.csv)
    G = overlay set index / 255
    B = blend between them, 0 = all base, 1 = all overlay
    A = roughness offset, 0.5 = no change
Import it with Filter = Nearest, Repeat = Disabled, and no mipmaps: a mipmapped
index map averages indices and lands on the wrong tile.

`control_world_size` and `control_origin` on the shader say which patch of world XZ the
control map covers; set them once and the map paints like a texture in the editor.

## Two ways to use it
1. Mesh path (what this shader is written for): assign the shader to any ground or terrain
   mesh as a ShaderMaterial. Verified on gl_compatibility rules: no screen texture, no depth
   texture, 3 samplers, triplanar sampling so steep faces do not stretch.
2. Terrain3D path: Terrain3D still wants its texture array, so the immediate fix there is the
   4-slot per-zone assets already delivered (assets/<zone>.tres). Use this atlas if the whole
   island is one terrain and you would rather paint indices than swap zone files.

## What is verified and what is not
- Verified: the tile addressing, the index decode and the two-tile blend, rendered outside
  Godot with the same maths (atlas_test.png — four quadrants, four different sets, no bleed).
- Not verified: the shader has not been compiled by Godot (no Godot on this machine). It uses
  only features gl_compatibility supports, but the first run in the editor is the real test.

## Rebuilding at full resolution
`../terrain3d/tools/pack_terrain3d.py` builds the DDS from his originals. For the atlas,
raise TILE to 1024 in the packing step and the grid becomes 6144 x 4096; the shader needs
`grid` left at (6,4) and nothing else changes.

# The real control map

`control_hayy.png` — 512 × 512 over the 9.7 × 10.5 km island, north up, world origin at the
island centre. Channel layout as above. `zone_control.csv` lists every district: base set,
base index, overlay set, overlay index, blend.

Built from the district table (`data/plan_spec.json`: area km², swatch colour) and the real
DEM, not from the zoning sheet's polygons, because the sheet image is not in the repo and I
had no access to it. The areas are exact (each district holds the plan's stated km², checked
in `control_report.json`); the shapes are a reconstruction:

- beach strip: the 45 m band along the waterline
- port / industrial: the eastern headland side
- downtown / midtown / central res: the flat ground around the bay centre
- hills: the highest ground, farmland: the flattest inland ground
- coastal highway: a 260 m corridor following the coast
- the 62% of land the plan leaves empty gets the countryside pair (Ground109 + Rock063)
- boundaries are broken up with two octaves of world-space noise so nothing reads as a ring

If you get the zoning sheet PNG (the plan_spec `_source` file, 1240 × 1930 with map bbox
x 120-1111, y 130-1130) or the district polygons, run `control_map.py` after replacing the
score functions with a lookup of the sheet's swatch colours (`swatch_rgb` in plan_spec) and
the shapes become the plan's own. Everything downstream — the atlas, the shader, the CSV —
stays the same.
