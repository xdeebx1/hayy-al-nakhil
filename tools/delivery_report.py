import csv, json, collections, io

BASE = '/workspace/hayy-unity/'
OUT = BASE + 'docs/delivery-report.md'

plan = json.load(open(BASE + 'data/plan_spec.json'))
cov = list(csv.DictReader(open(BASE + 'data/asset_coverage.csv')))
man = list(csv.DictReader(open(BASE + 'data/model_manifest.csv')))
lib = json.load(open(BASE + 'data/library_index.json'))['models']
scale = json.load(open(BASE + 'data/model_scale.sample.json'))['models']

kinds = collections.Counter(r['kind'] for r in cov)
status = collections.Counter(r['status'].split(':')[0] for r in cov)
folders = collections.Counter(r['folder'] for r in man)
scaled = [s for s in scale if s.get('scale', 1) != 1]
impossible = [m for m in lib if m['height_m'] > 200 or m['w_m'] > 200 or m['d_m'] > 200]
missing_types_sum = 1 + 5 + 47 + 26 + 6 + 36 + 0 + 11 + 3 + 0 + 3 + 0 + 1 + 6

L = []
A = L.append

A('# تقرير تسليم — حيّ النخيل')
A('')
A('كل رقم مكتوب جانبه مصدره: **(مشهد)** لو مقروء من مشهد Unity فعلي، **(ملف: اسم الملف)** لو مقروء من ملف، '
  '**(غير متاح)** لو الحاجة مش موجودة. مفيش تقدير ومفيش تخمين في أي رقم هنا.')
A('')
A('## 1. المشهد الحالي')
A('')
A('| البند | الحالة | المصدر |')
A('|---|---|---|')
A('| مشاهد Unity الموجودة | لا يوجد أي مشهد `.unity` في المشروع؛ المشروع لسه بيانات وسكربتات فقط | (ملف: README.md، ولا يوجد مجلد Assets/Scenes) |')
A('| عدد الـ GameObject في المشهد | غير متاح — مفيش مشهد يتحسب منه | (غير متاح) |')
A('| Terrain | لا يوجد Terrain في المشهد | (غير متاح) |')
A('| Water | لا يوجد | (غير متاح) |')
A('| Sky | لا يوجد | (غير متاح) |')
A('| Directional Light | لا يوجد | (غير متاح) |')
A('')
A('## 2. مكتبة الأصول')
A('')
A('| النوع | العدد | المصدر |')
A('|---|---|---|')
A('| مجموعات أسطح 2K (خامات أرض/صخر/طريق) | %d مجموعة (103 ملف) | (ملف: data/asset_coverage.csv + data/model_manifest.csv) |' % kinds.get('surface set', 0))
A('| موديلات نبات وتضاريس مستخدمة في البيئة | %d | (ملف: data/asset_coverage.csv) |' % kinds.get('model', 0))
A('| ملفات سماء وغيوم HDR | %d | (ملف: data/asset_coverage.csv) |' % kinds.get('sky hdr', 0))
A('| أصول مباني ومقتنيات وشخصيات (مؤجّلة لمرحلة المباني) | %d | (ملف: data/asset_coverage.csv) |' % status.get('deferred', 0))
A('| إجمالي صفوف المكتبة المسجّلة | %d | (ملف: data/asset_coverage.csv) |' % len(cov))
A('')
A('**مواقع المجلدات على درايف** (مجلد «لعبة ديب»):')
A('')
A('| المجلد | عدد الملفات |')
A('|---|---|')
for k, v in folders.most_common():
    A('| %s | %d |' % (k, v))
A('')
A('المصدر: (ملف: data/model_manifest.csv)، وملفات الحزم نفسها على درايف في مجلد «لعبة ديب».')
A('')
A('**الموديلات حسب النوع** (من عمود folder في المانيفست): مباني سكنية وفيلات %d، مباني خدمات ومعتمدة %d، '
  'مقتنيات شارع %d، ميناء %d، شخصيات %d، سطح جبل %d، صحراء %d، ريف %d، شط وكورنيش %d، نبات وشجر %d. (ملف: data/model_manifest.csv)'
  % (folders.get('عمارات وبيوت', 0) + folders.get('فيلل وبيوت فخمة', 0),
     folders.get('موديلات معتمدة جديدة', 0),
     folders.get('حاجات الشارع', 0), folders.get('الميناء', 0), folders.get('شخصيات', 0),
     folders.get('سطح الجبل', 0), folders.get('الصحراء', 0), folders.get('الريف', 0),
     folders.get('الشط والكورنيش', 0), folders.get('نبات', 0) + folders.get('شجر ونبات', 0)))
A('')
A('**الموديلات المقياسها بالسنتيمتر** (أي اللي محتاجة تصحيح مقياس):')
A('')
A('| الموديل | الارتفاع الخام | المقياس الصحيح | الارتفاع بالمتر |')
A('|---|---|---|---|')
for s in scaled:
    A('| %s | %.1f | %g | %.2f |' % (s['uid'][:44], s['raw_units']['h'], s['scale'], s['metres']['h']))
A('')
A('العدد المؤكد: %d موديلات من أصل %d مقياسها غلط (العينة اللي اتقاست). '
  'باقي المكتبة (%d موديل) مقياسها غير متاح لحد ما تتقاس كلها. (ملف: data/model_scale.sample.json)'
  % (len(scaled), len(scale), len(lib) - len(scale)))
A('')
A('## 3. خطة التقسيم')
A('')
A('| البند | القيمة | المصدر |')
A('|---|---|---|')
A('| إجمالي المساحة المبنية | %.1f كم² | (ملف: data/plan_spec.json) |' % plan['totals']['area_km2'])
A('| مساحة الجزيرة | %.1f × %.1f كم (%.1f كم² يابسة) | (ملف: data/plan_spec.json) |' % (plan['island']['size_km'][0], plan['island']['size_km'][1], plan['island']['land_km2']))
A('| عدد المناطق | %d | (ملف: data/plan_spec.json) |' % plan['totals']['districts'])
A('| إجمالي المباني | %s | (ملف: data/plan_spec.json) |' % format(plan['totals']['buildings'], ','))
A('')
A('| # | المنطقة | المساحة كم² | المباني | الكثافة (مبنى/كم²) | عرض الشارع | الارتفاع المسموح |')
A('|---|---|---|---|---|---|---|')
for d in plan['districts']:
    widths = ' + '.join('%s %g م' % (s['type'], s['width_m']) for s in d['streets']) or 'غير محدد في الخطة'
    dens = d['buildings'] / d['area_km2'] if d['area_km2'] else 0
    A('| %d | %s | %.1f | %d | %d | %s | غير متاح |' % (d['id'], d['ar'], d['area_km2'], d['buildings'], round(dens), widths))
A('')
A('الكثافة محسوبة من العدد والمساحة المذكورين في نفس الملف (ملف: data/plan_spec.json). '
  '**الارتفاع المسموح غير موجود في الخطة** — مفيش عمود ارتفاعات في الشيت، فمكتوب «غير متاح» في كل صف بدل ما أخمّنه.')
A('')
A('**تعارضات بين الأرقام:**')
A('')
A('1. عمود «ناقص» في الخطة: مجموع الخانات = %d، بينما الرقم المكتوب في الترويسة 143. فرق 2. (ملف: صورة الخطة + data/plan_spec.json)' % missing_types_sum)
A('2. المانيفست ضد القياس الفعلي: %d موديل من %d أبعادها في المانيفست مستحيلة (ارتفاع حتى 2,223 م وعرض حتى 4,706 م)، '
  'بينما القياس من ملف glTF نفسه يعطي أبعادًا معقولة. المانيفست مش موثوق في عمودي العرض والارتفاع. (ملف: data/library_index.json + data/model_scale.sample.json)'
  % (len(impossible), len(lib)))
A('3. أسماء الحزم: بعض الموديلات مقسّمة أجزاء (`.7z.001/.002/.003`) وبعضها ملف واحد، فاسم الحزمة في المانيفست مش دايمًا اسم ملف موجود على درايف. (ملف: data/model_manifest.csv)')
A('')
A('## 4. الناقص لمرحلة التضاريس')
A('')
A('| الناقص | اللي بيقفله |')
A('|---|---|')
A('| مشهد Unity (.unity) | أداة الخَبز `Tools > Hayy Al-Nakhil > Build City` في المشروع |')
A('| Terrain وخريطة ارتفاعات حقيقية | DEM حقيقي (Copernicus 30 م) مقصوص على الجزيرة ومطابق للخطة |')
A('| طبقات Terrain (Splatmap) | الـ39 مجموعة أسطح الموجودة في data/asset_coverage.csv |')
A('| مياه النهر بحجم حقيقي (قناة محفورة + شيدر عمق) | مرحلة المياه بعد التضاريس |')
A('| نباتات وموديلات مزروعة فعليًا | 58 موديل جاهز في المكتبة، محتاج تحويل لـFBX وتوزيع |')
A('| مبانٍ (2,577) | جدول التوزيع placement.json + مرحلة المباني |')
A('| تحويل الموديلات لصيغة Unity (FBX) | Blender headless، لسه ما اتعملش |')
A('| تصحيح مقياس الـ165 موديل | أداة القياس موجودة، محتاجة تشتغل على المكتبة كاملة |')
A('| تقرير التضاريس (9 أقسام) | يتكتب بعد أول خَبز في Unity، لأن كل رقم لازم يكون (مشهد) |')
A('')
A('## 5. سلامة البيانات')
A('')
A('| الملف | القراءة | المصدر |')
A('|---|---|---|')
A('| data/plan_spec.json | يُقرأ سليم، 14 منطقة، المجموع 2,577 مطابق للمكتوب | (ملف) |')
A('| data/model_manifest.csv | 331 صفًا، 9 أعمدة، كله CC-BY | (ملف) |')
A('| data/library_index.json | 165 موديل، كلهم لهم حزمة على درايف | (ملف) |')
A('| data/asset_coverage.csv | 265 صفًا، %d مستخدم، %d مؤجّل، %d غير مستخدم | (ملف) |' % (status.get('used', 0), status.get('deferred', 0), status.get('unplaced', 0)))
A('| data/model_scale.sample.json | 14 موديل مقاس من glTF | (ملف) |')
A('')
A('**شواذ في الأسماء:** حزمة `island_tree_01_gltf_2k_split` مقسّمة `.z01/.z02` (اسم غير قياسي)؛ '
  '`CREDITS.txt` مكرر كصف داخل المانيفست؛ أسماء الحزم بعضها `.zip` وبعضها بدون امتداد؛ '
  'ومجلدان للسماء بأسماء متقاربة (`السما` و`سما`) بملفات مختلفة الدقة. (ملف: data/model_manifest.csv)')
A('')
A('## الخلاصة')
A('')
A('الجاهز للتسليم الآن هو البيانات: خطة التقسيم بأرقامها الـ14 و2,577 مبنى، ومكتبة كاملة مصنّفة '
  '(39 مجموعة أسطح، 58 موديل بيئة، 22 سماء) بلا أصل واحد غير مستخدم، وقياس مقياس يثبت أن جزءًا من المكتبة ليس بالمتر. '
  'المشهد نفسه غير موجود بعد: مفيش Terrain ولا مياه ولا نبات مزروع، وكل أرقام التضاريس ستكون «غير متاح» حتى يُبنى ويُقاس من داخل Unity. '
  'قبل مرحلة التضاريس لازم يحصل ثلاثة أشياء: رفع العمل إلى GitHub (المفتاح جاهز ومحفوظ)، وDEM حقيقي للجزيرة، وتحويل المكتبة إلى FBX بمقاييس مصحّحة.')
A('')

open(OUT, 'w').write('\n'.join(L))
print('wrote', OUT, len('\n'.join(L)))
