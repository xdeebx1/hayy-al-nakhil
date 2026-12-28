# Mountain cover — altitude + slope blend, library sets only

For the separate mountain mesh (not Terrain3D). One ShaderMaterial, 8 samplers
(4 albedo + 4 normal), works on gl_compatibility.

    mountain_cover.gdshader   the blend
    mountain_cover.tres       ShaderMaterial already wired to the four sets
    textures/<Set>/           the 4 sets, 512 albedo + normal
    mountain_preview.png      the bands on a synthetic 2,586.8 m ridge

## The four sets (all his, nothing new)
    sand     Ground057   sand/mixed, pale warm grey   lower slopes, 40-430 m
    scree    Ground031   grey gravel                  mid slopes, 430-1150 m
    rock     Rock051     grey rock                    high slopes, 1150-2030 m
    darkrock Rock060     darker grey rock             summit rock, above 2030 m
    snow     procedural, no texture in the library

## How the blend works
Height is normalised against the mountain itself: rel = (y - base) / (peak - base) with
base 40 m and peak 2586.8 m, so the same shader survives a different peak by changing one number.

    rel 0.00-0.16   sand / gravel
    rel 0.16-0.44   scree
    rel 0.44-0.78   rock
    rel 0.78-1.00   dark rock
    rel > 0.72 and slope < 0.50   snow

Two things stop it reading as a painted gradient:
- every band edge is jittered by world-space noise, so the lines are not contours;
- slope wins over height: above slope 0.62 (about 52 degrees) the surface is bare rock at any
  altitude, and snow only holds below slope 0.50. That is what puts rock ribs through the
  snowfield instead of a white cap sitting on a cone.

## Snow
There is no snow texture anywhere in his library. Snow is a procedural branch: near-white
albedo with a blue shade in the hollows, roughness 0.45, no normal map. If a snow set is added
later it becomes a fifth slot and the branch is deleted.

## Tuning
peak_height, base_height, snowline, slope_snow_max, band_* and scale_* are all uniforms.
The preview used sun 35 deg from the south-east; the shader is lighting-agnostic.
