# ملاحظات الأرض — قرارات وأخطاء اتحلت

## 1. Terrain3D مش بيشتغل على gl_compatibility
- على `gl_compatibility` (OpenGL/llvmpipe) الرندر بيتجمّد تمامًا بعد فريمين. مش بطء: التوقف حاصل بعد `await get_tree().process_frame` التاني، وأنا أثبتت ده بمطبوعات وقت في السكربت، وأعدت التجربة 4 مرات.
- الحل اللي بيشتغل: **Forward+ على Vulkan بمشغّل lavapipe** (سوفتوير Vulkan موجود في البيئة).
  `--rendering-driver vulkan --rendering-method forward_plus`
- الزمن: الفريم بيخلص في حدود 15 ثانية على 1280×720. رندر صورتين كامل = ~73 ثانية.
- **متعملش رندر Terrain3D على gl_compatibility تاني.**

## 2. أرضية اليابسة (land floor)
- القناع: من ألوان البحر في شيت الخطة (10,27,46 و26,72,109، سماحية 26)، مصغّر لـ324×351 خلية.
- الأرضية: 1.5 م عند الساحل، بتطلع خطيًا لـ8.0 م على مسافة 300 م للداخل.
- الارتفاع النهائي = max(DEM، الأرضية) على اليابسة، و0 على البحر.
- النتيجة: 51.43 كم² يابسة، أقل ارتفاع على اليابسة 2.15 م، أعلى 48.27 م، **صفر خلية على اليابسة عند 0.5 م أو أقل**.
- الشوارع على أرض صفرية: **19 شارعًا قبل → 2 بعد** (S059 في منطقة 3 بنسبة 73%، وS192 في منطقة 12 بنسبة 72%). نقاط الشوارع على الصفر: 9.4% → 1.9%.
- الملفات: data/terrain/island_floor_30m.raw + .json + land_floor.json

## 3. الـDEM مش جبال
أقصى ارتفاع 48.35 م وأغلب الميل تحت 15 درجة. الجبال والهضاب تيجي كموديلات من المكتبة، مش من الارتفاعات.

## 4. plan_masks.npy أقنعة جزئية — مش حدود مناطق
قِست مساحة كل قناع (102.8 م² للبكسل، والمقارنة بـplan_spec.json):
الميناء 0.00 من 1.0 · الصناعية 0.02 من 1.0 · وسط البلد 0.10 من 1.4 · الحي التجاري 0.00 من 0.5 · السكني الأوسط 0.09 من 0.3 · السكني الغربي 0.09 من 1.0 · الكورنيش 0.24 من 0.2 · تلال المدينة 0.39 من 2.4 · الضواحي 0.29 من 1.8 · الريف 4.73 من 8.7 · الطريق الساحلي 0.22 من 1.9 · القرية 0.84 من 0.7 · المطار الترابي 0.81 من 0.3 · البلدة الساحلية 0.84 من 0.9.
المجموع 8.66 كم² من 22.2 كم² = 39%.

**القاعدة:** القناع يحدد **لون** المنطقة (نواتها)، ومضلعات الشوارع (المكبّرة لحد المساحة المخططة) تحدد **حدودها**. متستخدمش القناع كحد نهائي لأي طبقة أو توزيع.

## 5. لا تُرفع الخامات ولا كاش المحرك
الخامات 2K بتتجاوز 20 ميجا للصورة. مرفوع في data/surfaces_manifest.json الـDrive IDs بس، والملفات نفسها في .gitignore. وgodot/.godot/ كذلك.

## 6. ترتيب الدمج على الارتفاعات (قاعدة ملزمة)
1. **كل الرفع الأول، بـmax()، بمفيش استبدال:** أرضية اليابسة، رفع الشط، skirt الجبال.
2. **كل الحفر بعدهم، بـmin():** القنوات والأحواض، وبعدها امتداد المصبات.
3. مفيش استبدال في أي خطوة.

الدليل: لما الرفع اتعمل بعد الحفر، 182,322 خلية اترفعت وفضل 17 خلية محفورة من 3,849. الرفع بعد الحفر بيدفن القناة.

## 7. أرضية اليابسة القديمة (≥2.15 م) **مرفوضة**
النسخة اللي كانت بتخلي كل خلية يابسة ≥2.15 م بتحوّل الشط لجرف. البديل المقبول: الشط عند 0.05–0.80 م (بروفايل حقيقي)، وأي خلية يابسة ≤0.05 م تترفع لـ0.05 بالظبط.
**المصدر الوحيد المعتمد للارتفاعات من دلوقتي:** `island_heightmap_final_30m.raw` (324×351 float32، صف 0 شمال) من وكيل أرضية اليابسة. لحد ما يوصل، الملف المركّب الحالي (commit 44adc7c) مؤقت ومش معتمد.

## 8. الرندر بطيء جدًا مع خامات المناطق
بعد تركيب `all_zones.tres` (22 سلوت DDS) على Terrain3D، الفريم على lavapipe (Vulkan سوفتوير) بقى ما يخلصش في 100 ثانية: PF0/PF1 بيعدّوا وبعدها بيتعلّق. قبل الخامات كان الفريم بيخلص في 65-70 ثانية.
**الخطوة المقترحة:** استخدم أصل منطقة واحدة (beach_strip.tres، 4 سلوتات) بدل الـ22، وقارن. لو الفريم رجع طبيعي، العيب في عدد السلوتات/تجميع الشيدر مش في Terrain3D.

## 9. Import orientation: verified by measurement, not by eye (28 Dec)

Method: `godot/tools/measure_heights.gd` (scene `scenes/measure.tscn`, runs headless,
never renders a frame) samples `terrain.data.get_height()` on a 15x17 grid plus three
named points; a Python pass compares each sample with the raw file's own values.

Result, on `data/terrain/island_heightmap_final_30m.raw` (324x351, 30 m):

| import | compared with | mean abs err | max |
|---|---|---|---|
| as-is | file at (x, -z) | 0.338 m | 15.72 m |
| as-is | file at (x, z) | 14.693 m | 46.97 m |
| `Image.flip_y()` before import | file at (x, z) | 0.607 m | 16.23 m |
| `Image.flip_y()` before import | file at (x, -z) | 14.699 m | 46.89 m |

So Terrain3D's `import_images` puts image row 0 at the minimum z, while the raw file is
north-row-first (row 0 = z = +5265 m). **Flip the image once at import.** Nothing in the
file changes; the flip belongs to the loader.

Three named points with the flip in place (get_height vs the same point in the raw):

| point | get_height | raw file | diff |
|---|---|---|---|
| (-1905, +1680) | 7.739 m | 7.754 m | 0.015 m |
| (789, -879) | 47.122 m | 44.622 m | 2.500 m (steep ridge) |
| (0, 0) | 10.589 m | 10.859 m | 0.270 m |

Two numbers quoted in the handoff do not match this 30 m file: 4.145 m at
(-1905, +1680) comes from the rivers agent's finer grid (their row formula uses a
9.9897 m cell, not 30 m), and the highest cell of this file is 48.355 m at row 350
col 8 (x -4620, z -5235), not at (789, -879), where the file holds 44.6 m.

A half-cell node offset (-15, +15) made the fit worse (mean 0.991 m), so no offset is
applied; the residual 0.6 m mean is the bilinear interpolation difference on slopes.

## 10. The render stall is the DDS texture slots, not their count (28 Dec)

`scenes/triage.tscn` (`tools/triage.gd`, args after `--`: `--tex=none|beach|all`,
`--sea=0|1`), 480x270, `--rendering-driver vulkan --rendering-method forward_plus`,
final heightmap, procedural sky, camera far 60,000.

| texture assets | result |
|---|---|
| none (Terrain3D default single material) | **frame completes**: PF1 at 25,703 ms, frame_post_draw at 37,495 ms, PNG 480x270 saved |
| `beach_strip.tres` (4 slots) | PF1 printed, then no frame until the 70 s timeout |
| `all_zones.tres` (22 slots) | same stall (earlier runs) |

So 4 slots hang exactly like 22: the cost is per-slot DDS sampling, not the slot count,
and the HDR sky was never the cause (the stall reproduces with a procedural sky and with
the environment background set to a flat colour).

## 11. Scope change, 28 Dec 14:07: environment only

Ahmed dropped the city from this phase: no roads, no asphalt, no buildings, no district
control map, and therefore no atlas and no DDS slots in the scene. What remains is
terrain + water + vegetation + mountain + sky and fog, with plain StandardMaterial3D.
`data/roads/`, `data/vegetation/scatter.json`, `data/materials/atlas/` stay in the repo
as files for later, but nothing in the scene uses them.
