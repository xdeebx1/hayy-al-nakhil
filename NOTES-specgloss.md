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
