# mountain — final, with the library material wired in

| file | what |
|---|---|
| mountain_lod1.glb | 196,248 tris, 90 m cells, 40 x 20 km strip, peak 2,586.8 m, base 0 m |
| mountain_lod2.glb | 48,840 tris, 180 m cells, same strip |
| mountain_layers.gdshader | three layers: high rock, foothill sand, snow on the summit. Triplanar, no UVs |
| mountain_layers.tres | the material with the defaults used for the shots |
| apply_material.gd | loads one .glb and wires the material onto every MeshInstance3D |
| mountain_lod1.tscn / mountain_lod2.tscn | ready scenes: the script with the paths filled |
| tex/*.png | 1024 px copies of the library maps: Rock051 colour+roughness, Ground068 colour+roughness |

## Wiring
1. Drop the folder at `res://parts/mountains/`.
2. Add `mountain_lod1.tscn` or `mountain_lod2.tscn` to the scene; it loads its own .glb at runtime and assigns the material.
   If you would rather import the .glb through the editor, import it, then set `material_override` on the MeshInstance3D to `mountain_layers.tres` and point the four texture slots at the PNGs — same result.
3. Place it 25-40 km from the city centre. The mesh is centred on its own origin, base at y = 0.

## The layer settings
- rock (Rock051) one repeat per 667 m, sand (Ground068) one per 833 m. Larger repeats because the mesh is 40 km wide and the camera is 15-40 km away; smaller repeats alias into noise.
- rock takes over at slope 0.42 (1 - normal.y) with a 0.18 soft edge, so steep faces are rock and the gentle base is sand.
- snow above 2,350 m with a 120 m blend and only on faces gentler than 0.35, so the top 236 m of the 2,586.8 m peak carries snow and the vertical faces stay rock.

## Verified
Both scenes rendered under the gl_compatibility renderer (Mesa llvmpipe, OpenGL 4.5): shader compiled, no errors, material applied, 196,248 and 48,840 triangles. The .tres and the shader are plain Godot 4 resources, no Forward+ only features.
