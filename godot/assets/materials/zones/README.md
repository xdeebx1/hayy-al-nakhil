# Zone materials — Hayy al-Nakhil

41 StandardMaterial3D resources, one per (district, surface) pair, built from the texture sets
Ahmed already downloaded. Each material carries albedo + normal + roughness from the same set,
triplanar world mapping, tiling in metres from the palette table.

## Where to put it
Copy into the Godot project so the res:// paths resolve:

    parts/materials/materials/  ->  assets/materials/zones/materials/
    parts/materials/textures/   ->  assets/materials/zones/textures/
    parts/materials/scenes/     ->  assets/materials/zones/scenes/

The .tres files reference `res://assets/materials/zones/textures/<Set>/<Set>_*.jpg`, so the
copy must land exactly there. Nothing else in the project is touched.

## Textures shipped here are 512 px previews
The 22 sets are downsampled to 512 px JPEG (3.9 MB total) so the package stays attachable.
His own 1K originals use the same file names in the same folders, so dropping the full-res
files over these, keeping the names, upgrades every material with no edits.

## Vegetation is not in here, on purpose
His library has no vegetation surface set: grass, palms and trees are glTF models
(grass_bermuda_01_2k, grass_medium_01/02_2k, coconut_palm_sketchfab, island_tree_01/02_2k,
jacaranda_tree_2k). Making a "grass texture" would mean inventing one. The ground under
planting uses the district's sand/soil material, and `city_hills_scrub` / `farmland_ridge`
use Rock063, which is the only set in the library that carries vegetation in its albedo.

## Scene
`scenes/zones_demo.tscn` — three 12 m ground strips side by side (beach sand, hills rock,
downtown paving), a 9°/258° sun, fog, and a Camera3D at 1.7 m. Open it and press F6.

## Mapping into Terrain3D
These are StandardMaterial3D for ground meshes. For Terrain3D the same 22 sets go into its
texture array in this order (albedo + normal, roughness folded into the shader):
beach: sand_01, damp_beach_sand_02, sand_03, sand_02
hills: Rock051, Ground031, Rock029, Rock063
urban: Ground092A, Ground093C, Ground061, Road007
rural: Ground104, Ground068, Ground109, Ground111, Ground057, Road013A
industrial: Ground048, Ground031, Road009C, Asphalt025C
