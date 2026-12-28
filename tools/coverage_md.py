import csv, collections, io

CSV = '/workspace/hayy-unity/data/asset_coverage.csv'
OUT = '/workspace/hayy-unity/docs/asset-coverage.md'

rows = list(csv.DictReader(open(CSV)))
by_kind = collections.Counter(r['kind'] for r in rows)
used = collections.Counter(r['status'] for r in rows)

def table(items, cols, heads):
    out = io.StringIO()
    out.write('| ' + ' | '.join(heads) + ' |\n')
    out.write('|' + '|'.join(['---'] * len(heads)) + '|\n')
    for it in items:
        out.write('| ' + ' | '.join(str(it[c]) for c in cols) + ' |\n')
    return out.getvalue()

surfaces = [r for r in rows if r['kind'] == 'surface set']
skies = [r for r in rows if r['kind'] == 'sky hdr']
models = [r for r in rows if r['kind'] == 'model']
deferred = [r for r in rows if r['status'].startswith('deferred')]

# vegetation grouped by use
veg = collections.defaultdict(list)
for m in models:
    veg[m['use']].append(m)

md = []
md.append('# جدول تغطية الأصول — حيّ النخيل\n')
md.append('كل مجموعة سطح وكل موديل نبات في المكتبة، والمكان الذي يُستخدم فيه. '
          'التصنيف اللوني لمجموعات ambientCG مأخوذ من قياس ألوان صورها المنشورة (`tools/classify_textures.py`)، '
          'مش من الاسم. أي أصل مش داخل الجدول بشكل صحيح مذكور بسببه في آخر الملف.\n')
md.append('## الحصيلة\n')
md.append('| النوع | العدد | مستخدم | مؤجّل لمرحلة المباني | غير مستخدم |')
md.append('|---|---|---|---|---|')
for kind in ('surface set', 'model', 'sky hdr', 'other', 'doc'):
    n = by_kind.get(kind, 0)
    u = sum(1 for r in rows if r['kind'] == kind and r['status'].startswith('used'))
    d = sum(1 for r in rows if r['kind'] == kind and r['status'].startswith('deferred'))
    x = sum(1 for r in rows if r['kind'] == kind and r['status'].startswith('unplaced'))
    md.append('| %s | %d | %d | %d | %d |' % (kind, n, u, d, x))
md.append('')
md.append('الإجمالي: %d صف، %d مستخدم الآن، %d مؤجّل لمرحلة المباني (مباني ومقتنيات وشخصيات — مش بيئة)، '
          '%d غير مستخدم.\n' % (len(rows), sum(1 for r in rows if r['status'].startswith('used')),
                                 len(deferred), sum(1 for r in rows if r['status'].startswith('unplaced'))))

md.append('## 1. مجموعات الأسطح (%d مجموعة، 103 ملف)\n' % len(surfaces))
md.append('كل مجموعة = خمس خرائط (diff / nor / rough / ao / disp) وتُركَّب كطبقة Terrain واحدة.\n')
md.append(table(surfaces, ['asset', 'measured_class', 'surface', 'districts', 'use'],
                ['المجموعة', 'التصنيف المقاس', 'السطح', 'المناطق', 'الاستخدام']))

md.append('\n## 2. النباتات والأشجار\n')
for use, items in sorted(veg.items()):
    md.append('\n**%s** — المناطق: %s\n' % (use, items[0]['districts']))
    md.append(table(items, ['asset'], ['الموديل']))

md.append('\n## 3. السماء والغيوم (%d ملف HDR)\n' % len(skies))
md.append(table(skies, ['asset', 'surface', 'use'], ['الملف', 'الدور', 'الاستخدام']))

md.append('\n## 4. المؤجّل لمرحلة المباني (%d)\n' % len(deferred))
md.append('مباني ومقتنيات الشارع والشخصيات — مش بيئة، فمش داخلة جدول تغطية البيئة. '
          'تُسنَد في مرحلة توزيع المباني على المناطق الـ14 حسب الجدول في `data/plan_spec.json`.\n')
md.append(table(deferred[:40], ['asset'], ['الأصل']))
if len(deferred) > 40:
    md.append('\n… و%d أصلًا آخر، كلها في `data/asset_coverage.csv`.\n' % (len(deferred) - 40))

md.append('\n## 5. غير مستخدم\n')
unp = [r for r in rows if r['status'].startswith('unplaced')]
if not unp:
    md.append('لا يوجد: كل أصل في المكتبة إما له مكان في البيئة أو مسجّل كمؤجّل لمرحلة المباني.\n')
else:
    md.append(table(unp, ['asset', 'kind', 'status'], ['الأصل', 'النوع', 'السبب']))

open(OUT, 'w').write('\n'.join(md))
print('wrote', OUT, len('\n'.join(md)), 'chars')
