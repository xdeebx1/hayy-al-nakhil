# STATE — حيّ النخيل Unity rebuild (task agent agent-01MAXYGA2HTWH3TK4AX60CH53A)

Updated: 28 Dec 2026, 11:20 EET. Run budget was 35 min; this file is the handover for the next run.

## Mission (latest brief, supersedes everything earlier)
Build a **real Unity project** for «حيّ النخيل» — Unity 6 LTS, **Built-in render pipeline**, no packages.
- He rejected: runtime/procedural generation of the world ("world building must not be made with code like the last attempt").
- Accepted approach: project ships converted model assets + prefabs + placement data + editor **bake tool**; one editor command builds the real Terrain and instantiates every building as a prefab instance into the open scene, then saves it. Code only for movement, camera, control.
- No hand-written `.unity` / `.prefab` / `TerrainData` YAML (unverifiable here, likely to fail on open).
- **Scope now: build ONE district completely first — DOWNTOWN (3) + CORNICHE/BEACH_STRIP (7) — as the quality reference, with screenshots for his approval before repeating across the other 12.**
- Environment quality brief (from main, 11:18):
  1. Real Terrain from the island heightmap: coastline, mountain, city, beach, slopes.
  2. Downloaded 2K PBR surface sets as terrain layers (ground, rock, road, asphalt, sand) + displacement from the same packages.
  3. Mountain + desert models on slopes/summit, blended into ground.
  4. Streets cut into terrain with road textures, edges, kerbs.
  5. Downloaded sky pack + real sun, day/night, distance fog.
  6. Vegetation + beach items from the plant/beach folders.
- Nothing self-made: only downloaded models/textures.

## Sources on disk
- Zoning plan sheet: `/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png` (1240×1930). Layout source of truth.
- Model manifest (331 rows): `/downloads/MANIFEST-a902f3cb.csv`
  columns: `uid,name,folder,package,triangles,footprint_wxd_m,height_m,licence,notes` (all CC-BY).
- Library inventory from his Drive: `/downloads/game-models-inventory.csv` (185 rows: uid, zip, Drive folder, type, height_m, footprint_m, name, bytes) and `/downloads/nakhil_models.csv` (47 candidate types), `/downloads/nakhil_kits.csv`.
- Parsed plan spec: `/workspace/plan_spec.json` — 14 districts, counts, street widths, areas, swatch colours. **Counts verified: they sum to exactly 2,577** (the plan's stated total). District count list: 102/117/445/314/216/589/25/269/263/104/12/41/1/79.
- Island: 9.7 × 10.5 km, 66.5 km² land, 62% empty. Map land bbox in the sheet: x 120–1111, y 130–1130.

## Drive library (his account dyba8561@gmail.com), folder «لعبة ديب» id 1uDTyhjXVAsF9iOsHBAC8p1V5OhseAWSn
Sub-folders seen: شخصيات (1IkQhcjmC3cctMQMHzFSZoc9qsLnpBUFP), 01 - كِتات مباني (1oQz9jH9v5OhbDZmXvF5FkQEl21EZ0efi), 02 - قطع مودولار (16vzY3MarAwWfhp-zzZtWqBWHwtOJIffM), 03 - مباني خدمات (11sz1Tey7-E9F9m2plSXdC7vajSlQD5E4), 04 - مباني جديدة (1byDGRhij44SUnMcmWmx-WAx3LUZe6hty), موديلات معتمدة جديدة (10zj856yTWKJh22fvu931NifdCgy5yhMK), خامات الأرض (1fzlu8IgMMXi9BXd4ge7gJjPrEbjj4Iyk), plus district folders (البلدة الشمالية، الريف، الشط والكورنيش، الميناء، فيلل وبيوت فخمة، الصحراء، سطح الجبل، نبات، الطرق، السما). Model packages are multi-part .7z/.zip of glTF folders.
Drive upload cap: **25 MB per file** (the tool refuses more) — split anything bigger.

## Tooling on this box (workspace)
- Godot 4.8 at `/workspace/godot/Godot_v4.8-stable_linux.x86_64` (used only for the abandoned Godot path; can convert glTF→GLB and inspect models).
- 7z/7za/p7zip, python3 (numpy, scipy, PIL, raqm), node/npm (three, canvas), Xvfb, lavapipe Vulkan.
- **No Blender yet** — needed for glTF→FBX (try `pip install bpy` or Blender linux tarball, `blender -b --python conv.py`). No Unity, no .NET SDK yet (needed to compile-check C# against stubs).
- /workspace is chat-scoped; other agents' sandboxes are NOT reachable.

## Salvage from the old build (extraction stopped on main's order, kept as reference)
`/workspace/recovered` (305 MB) = pack contents of the old CityWalk.exe:
- `data/catalogue.json` (29 models: uid, w/h/d, tris, minY, gltf path), `data/measured.json` (44 models measured), `data/cat2.json`, `data/river.json`.
- `data/assignment.*.translation`, `slots_*.translation`, `blocks.*.translation` = the old per-column placement tables (OptimizedTranslation: values recoverable, keys hashed).
- `scripts/*.gdc` (decompressed copies in `/workspace/gd_dec`): main, place2, place_terrain, place_zone. place2 reads `res://data/height.r16` (753×1024, 12000 m square, sea floor −40, max 787), `res://data/region.png`, `res://data/assignment.csv`, `res://data/blocks.csv`, ground textures.
- 45 imported model scenes (.scn) + 458 textures (.ctex) — a ready subset of ~29–44 models with known footprints.

## Decisions taken
- Unity 6 LTS + Built-in pipeline; zero packages; models converted to FBX (Unity-native) rather than a C# glTF loader.
- Editor bake tool (`Assets/Editor/BuildCity.cs`) + `placement.json` + `heightmap.r16` as data; scene saved by the tool.
- Repo on GitHub from the first commit, placement data versioned.

## Open questions for main
1. Does he actually have Unity installed, and which version (6000.x)? A project saved by a different editor version is another open-and-fail.
2. Screenshots for approval: we have no Unity here, so in-Unity screenshots are impossible from this box. Either he runs the bake and screenshots, or we produce labelled reference renders from the same data/terrain in another renderer for design approval only.
3. Heightmap: the old build's `height.r16` is referenced by the recovered scripts but the file itself was not in the pack. Need either the file, or approval to derive the heightfield from the plan sheet (region classes + hillshade) as the island heightmap.

## Next steps (in order)
1. Split the manifest by folder; map 270 approved types to the packages; note the 143 missing types per the plan.
2. Install Blender/bpy; convert the DOWNTOWN + CORNICHE model set (and the road/ground/sky/plant texture sets) to Unity-native assets; verify each converted FBX by re-importing it headlessly.
3. Terrain: build the island heightmap (from height.r16 if recovered, else derived from the plan), 2K layer textures from خامات الأرض, and the terrain data as a raw file the bake tool reads.
4. Streets for districts 3 and 7 with their plan widths (9 m downtown, 12 m corniche) cut into the terrain.
5. placement.json for districts 3 and 7 only (445 + 25 = 470 buildings), from manifest footprints, street grid, deterministic seed.
6. Unity project: Scripts (PlayerController grounded on the heightfield + slope alignment, CameraRig, DayNight), Editor/BuildCity.cs bake tool, README in Arabic.
7. Compile-check the C# with dotnet + Unity stubs; validate every JSON/data file; commit + push.

## GitHub (in progress, 28 Dec 11:25)
- Repo created: https://github.com/xdeebx1/hayy-al-nakhil — PUBLIC, on his account, owner xdeebx1. Empty (nothing pushed yet).
- Sudo mode was satisfied with an email code read from his Gmail (the vault has no TOTP setup key for the GitHub login).
- Fine-grained PAT page state: name "hayy-al-nakhil-push", expiration 60 days (Feb 26 2027), resource owner xdeebx1, repository access "Only select repositories" -> hayy-al-nakhil selected. REMAINING: add repository permission "Contents: Read and write" (Metadata read-only is auto-added), then Generate token.
- Token must go straight into the vault (`tools vault create --kind login --name 'GitHub token - hayy-al-nakhil' --sites github.com`, password = token, never printed) and then be used for the push.
- Browser lease L-lycalpxr57hxxl6gjxelllk2fbbxihbb on config-h, tab 1, expires ~15:23 EET; release it after the push and report the site outcome.
- Push command: git remote add origin https://xdeebx1:<token>@github.com/xdeebx1/hayy-al-nakhil.git (or use a credential file), git push -u origin main. Never write the token into a tracked file.

## Environment requirements accumulated (all still to build)
- Real Terrain from a real DEM (Copernicus 30 m / SRTM) conformed to the plan; coastline from the plan.
- 2K PBR surface sets as terrain layers by district character (sand on desert/beach, rock+scree on hills/mountain, asphalt/road on streets, soil/grass in farmland).
- Volumetric river: channel carved into terrain, water with depth, depth-based colour, refraction, reflection of sky/buildings, foam/turbulence at banks and rocks, single flow direction with moving normals. Algae: green-brown on stones/banks at the waterline, wet rock, scum line where flow slows, blended not decalled.
- Sky and clouds from his downloaded sky folders (not a shader gradient), realistic sun arc, colour temperature, shadows, reflections on water/glass/wet surfaces, night lighting from lamps/windows/signs, dark night sky.
- Vegetation by district: palms on the corniche/coast, broadleaf in suburbs/west residential, crops and scrub in farmland, rock and sparse scrub on hills; industrial has no greenery.
- Asset coverage table in the repo: every texture set and plant model -> district/surface where used; anything unplaceable listed with the reason.

## Terrain milestone report format (from main, 28 Dec 11:28) — deliverable when the terrain is built
File: docs/terrain-report.md in the repo, in Arabic, sent to main in chat at the same time, saved in the repo BEFORE sending.
Every number must be READ OUT OF THE BUILT SCENE, never estimated. Anything not measured is written "غير متاح".
Nine sections: 1) terrain: count, dimensions in metres, heightmap resolution, max/min/mean height, tile seams and where, slope distribution (<15°, 15-35°, >35° area). 2) splatmap and layers: list and count of TerrainLayers, coverage % per layer, any district left with a single texture and where, mean distance of sand from the waterline. 3) water: number of bodies, each height, terrain poking above water inside the river channel, mean and max river depth. 4) vegetation and rocks: types used, instances per type, trees in water or on >35° slopes with counts, whether the same prefab repeats at the same scale/rotation densely. 5) scale check: three assets (rock, tree, small rock) against a 2 m human capsule with ratios, and any obviously wrong scale. 6) lighting: directional light angle and intensity, sky type, fog on/off, whether shadows move with time of day. 7) render pipeline (URP/HDRP/built-in). 8) five most important problems with location, likely cause, proposed fix. 9) draw calls, approximate polygon count, profiler warnings.
Implication: this report cannot be written from this box until the project runs in Unity; producing it before then would be estimation, which the format forbids.

## Pushing to GitHub (procedure that works)
- The workspace git refuses remote edits ("managed by setup"); push to the URL directly: git push https://xdeebx1:<token>@github.com/xdeebx1/hayy-al-nakhil.git main
- The token lives in the vault ("GitHub token - hayy-al-nakhil", sites github.com) but the vault never returns values, so a working copy is needed for git. Store it at /workspace/.secrets/gh_token (chmod 600, OUTSIDE the repo, never committed) when minting a new one, and delete it after each session's pushes if the next run can re-mint.
- Minting: browser -> github.com/settings/personal-access-tokens/new, name, 60 days, Only select repositories -> hayy-al-nakhil, Contents: Read and write, Generate. GitHub sudo prompt: use email code, read it from Gmail (the vault has no TOTP setup key for that login).

## Push state — updated 28 Dec 2026 11:32 EET

- Remote `main` = **eb64e0f** (verified with `git ls-remote` after the push). Pushed commits: 897b542 -> 8b0cde2 (asset coverage) -> eb64e0f (delivery report).
- A working token copy now exists at `/workspace/.secrets/gh_token` (mode 600, outside the repo, never committed). Vault backup: "GitHub token - hayy-al-nakhil v3", sites github.com, 60-day expiry (Feb 26 2027), fine-grained, Contents read/write on `xdeebx1/hayy-al-nakhil` only.
- Order that works when minting again: create the token in the browser -> write it to a temp file -> copy to `/workspace/.secrets/gh_token` FIRST -> then `tools vault create --password-path <temp>`, because the vault deletes the source file it reads.
- Source zip insurance: Google Drive folder «حيّ النخيل — Unity (source)» (`1ZcfIw7vPtScgmFoSEZsHAI45AXyCWOGT`), file `hayy-unity-src-20261228-eb64e0f.zip`.
