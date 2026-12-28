# فحص الـspec-gloss — سجل تقدّم (ما تعيدش من الأول)

## الحالة
- الهدف: معرفة كل باكدج بيطلب KHR_materials_pbrSpecularGlossiness كـrequired، وحالته بعد التحويل.
- الطريقة: تنزيل الباكدج → قراءة scene.gltf فقط → فحص extensionsRequired → حذف الأرشيف.
- التقدّم محفوظ في data/scan/ (JSON لكل باكدج مفحوص) عشان الجلسة لو قطعت نكمل من آخر صف.

## حقائق اتأكدت منها
1. عمود drive_ids في MANIFEST-1e5d2b8a.csv **فاضي في الـ185 صف كلهم** (18 عمود، صفر قيمة). البحث بالاسم عبر `tools google-drive search --query "name contains '<package>'"` هو الطريق اللي بيشتغل.
2. Godot بيرفض أي glTF بيطلب extension مش بينفذه، ومنها KHR_materials_pbrSpecularGlossiness.
3. `gltf-transform metalrough` بيحوّل spec-gloss لـmetal-rough وبيمسح المتطلب.
4. **كل موديل لازم مجلد ناتج لوحده**: gltf-transform بيكتب scene.bin، ولو حوّلت اتنين في نفس المجلد التاني بيدهس buffer الأول، وGodot يرفض بـ`byteLength < buffer_data.size()`.
5. الباكدجات اللي اتأكدت (اتحوّلت واتفتحت واتصورت في Godot 4.8): mountain_1c298364، mountain_92ef3a61، mountain_e78e91b2، mountain_eb4f6dc9.

## تقدّم الفحص (28 ديسمبر 2026)
- اتنشر فحص **188 من 189** باكدج (كل الـ185 في المانيفست + 4 زيادة).
- **13 باكدج** بيطلبوا KHR_materials_pbrSpecularGlossiness. القايمة الكاملة في data/scan/hits.txt.
- الفاضل: **port_0d416a9bcfc14978aa50e80281dfe9a5** (باكدج من 27 جزء، لسه ما اتنزّلش كامل).
- **island_tree_01_gltf_2k_split.zip**: الملف اللي عندي مقطوع (BadZipFile: Truncated file header) — محتاج تنزيل تاني.
- العدد اللي أحمد قاله 14؛ اللي لقيته 13 + باكدج واحد لسه. لو طلع 13 يبقى الرقم الصح 13.
- كل النتائج الخام في data/scan/scan.json (لكل باكدج: عدد ملفات gltf، الـextensionsRequired، عدد الميش والخامات، والحجم).
- ملاحظة تشغيلية: تنزيل 10 باكدجات `.7z` (42 ملف جزء) في نداء واحد بياخد أكتر من دقيقتين، والقرص بيمتلّي بسرعة. الأفضل 5 باكدجات في المرة.
- ملاحظة تانية: بعض الباكدجات بتتنزّل مرتين لو اتقطعت العملية، والملفات التانية بتاخد اسم `(1)` — امسحها قبل الفحص.

## النتيجة النهائية (28 ديسمبر 2026، 13:15)
- **13 من 13** باكدج مكتشفة اتحوّلت واتفتحت في Godot 4.8 واتعدّت واتصورت. التفاصيل في data/scan/converted_verified.json.
- الأرقام (ميش/خامات/أبعاد AABB بالمتر): mountain_1c298364 1/1/0.91×0.73×0.82 · mountain_92ef3a61 1/1/0.08×0.05×0.08 · mountain_e78e91b2 9/4/0.58×0.07×0.58 · mountain_eb4f6dc9 8/4/3.75×0.75×2.76 · residential_09dafab2 1082/23/29.9×28.3×33.9 · residential_19ad4676 521/20/62.3×39.9×36.3 · residential_6ddd4636 879/16/64.3×40.7×56.1 · residential_d4959af1 18/15/49.1×44.7×88.3 · residential_f0ed2eeb 1084/14/42.3×44.7×49.3 · shop_awning_e8720eef 1/1/4.01×0.41×1.22 · store_front_c1d1f4ca 24/13/32.9×9.2×20.4 · town_dab98033 (فنار) 7/2/24.7×40.0×22.5 · villa_1dff9af9 294/26/33.3×11.3×26.2
- **لسه واحد**: port_0d416a9bcfc14978aa50e80281dfe9a5 — 27 جزء (حوالي 675 ميجا). مش اتنزّل كامل بسبب حد المساحة (1 جيجا، منها 536 ميجا ملفات CityWalk.exe.part لشغل تاني).
