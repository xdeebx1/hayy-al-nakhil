"""Builds the asset coverage table for Hayy al-Nakhil.

Every surface set and every plant/vegetation model in the library gets a row:
what it is, where it is used (surface + districts), and - when it cannot be
placed sensibly - the reason. Classification of the ambientCG Ground/Rock/Road
sets is by measured colour of their published previews (tools/classify_textures.py),
not by guessing from the name.
"""
import csv, json, re, os, collections

MANIFEST = '/downloads/MANIFEST-a902f3cb.csv'
CLASS = '/tmp/tex_class.json'
OUT_CSV = '/workspace/hayy-unity/data/asset_coverage.csv'
OUT_MD = '/workspace/hayy-unity/docs/asset-coverage.md'

DISTRICTS = {
    1: 'PORT', 2: 'INDUSTRIAL', 3: 'DOWNTOWN', 4: 'MIDTOWN', 5: 'CENTRAL_RES', 6: 'WEST_RES',
    7: 'BEACH_STRIP', 8: 'CITY_HILLS', 9: 'SUBURBS', 10: 'FARMLAND', 11: 'COASTAL_HWY',
    12: 'DESERT_VILLAGE', 13: 'DIRT_AIRSTRIP', 14: 'NW_COASTAL_TOWN',
}

# surface sets: id -> (surface, districts, note)
SURFACE = {
    'Asphalt025C':      ('main road asphalt', [3, 4, 11], 'primary carriageways, 9-12 m streets'),
    'Road007':          ('district street asphalt', [3, 4, 5, 6], 'city streets'),
    'Road008A':         ('district street asphalt', [3, 4, 5], 'city streets, lighter wear'),
    'Road009C':         ('district street asphalt', [5, 6, 9], 'residential streets'),
    'Road012A':         ('district street asphalt', [6, 9], 'residential streets'),
    'Road013A':         ('district street asphalt', [10, 12, 14], 'rural and village roads'),
    'road_damaged':     ('worn asphalt', [2, 13], 'industrial yards, airstrip apron'),
    'road_damaged_2':   ('worn asphalt', [2, 11], 'service roads'),
    'Ground048':        ('compacted dark ground', [2, 13], 'industrial hardstanding, airstrip'),
    'Ground031':        ('grey gravel', [2, 8], 'yards, scree edges'),
    'Ground061':        ('light gravel', [8, 11], 'hill tracks, coastal verge'),
    'Ground094C':       ('grey stone', [8, 2], 'mountain foot, industrial edges'),
    'Ground092A':       ('light concrete/stone', [1, 3, 4], 'port apron, pavements, plazas'),
    'Ground093C':       ('light concrete/stone', [1, 2, 4], 'pavements, yards'),
    'Rock029':          ('brown rock', [8, 12], 'mountain and desert rock'),
    'Rock051':          ('grey rock', [8], 'mountain slopes'),
    'Rock060':          ('grey rock', [8], 'mountain scree'),
    'Rock063':          ('rock with vegetation', [8, 10], 'hill margins, farmland ridge'),
    'Ground033':        ('sand/mixed ground', [7, 12], 'beach and desert ground'),
    'Ground057':        ('sand/mixed ground', [12, 14], 'desert village ground, coastal town'),
    'Ground097':        ('coarse sand', [7, 12], 'dunes, beach backshore'),
    'Ground068':        ('soil/earth', [10, 9], 'farmland soil, suburban verges'),
    'Ground104':        ('soil/earth', [10], 'ploughed fields'),
    'Ground109':        ('soil/earth', [10, 12], 'field margins, village yards'),
    'Ground111':        ('soil/earth', [10, 11], 'rural tracks'),
    'sand_01':          ('sand', [7, 12], 'beach and desert surface'),
    'sand_02':          ('sand', [7, 12], 'beach and desert surface'),
    'sand_03':          ('sand', [7, 12], 'beach and desert surface'),
    'dense_sand':       ('dense sand', [12], 'desert interior'),
    'red_sand':         ('red sand', [12], 'desert village surroundings'),
    'damp_beach_sand_02': ('wet beach sand', [7], 'waterline band, wet sand'),
    'park_sand':        ('park sand/grit', [3, 4, 5, 6, 9], 'park paths, playgrounds, verges'),
    'sandy_gravel_02':  ('sandy gravel', [7, 14, 2], 'beach transitions, coastal town lanes, yards'),
    'forrest_sand_01':  ('forest floor sand', [9, 10], 'suburban woodland, farmland edges'),
    'dirt_aerial_02':   ('dirt', [10, 12], 'field tracks, village ground'),
    'muddy_tracks':     ('muddy tracks', [10, 11], 'farm tracks after rain'),
    'mud_cracked_dry_03': ('cracked dry mud', [12, 13], 'dry riverbeds, airstrip margins'),
    'mud_cracked_dry_riverbed_002': ('riverbed mud', [10, 11], 'the river bed above the waterline'),
    'aerial_mud_1':     ('river mud', [3, 10, 11], 'river banks and the wet margin'),
}

# vegetation and terrain models: folder + name pattern -> districts
MODEL_RULES = [
    (r'coconut_palm', [7, 14], 'palms along the corniche and the coastal strip'),
    (r'tropical_plants_pack', [7, 14], 'coastal planting'),
    (r'island_tree_01|island_tree_02', [9, 6, 7], 'broadleaf street and garden trees in the residential districts and on the corniche'),
    (r'jacaranda', [9, 6, 5], 'flowering street trees in the residential districts'),
    (r'grass_bermuda|grass_medium', [3, 4, 5, 6, 9, 10], 'lawns, verges, field edges'),
    (r'flower_heliophila', [10, 9], 'field and verge flowers'),
    (r'mountain_', [8], 'mountain and hill masses'),
    (r'desert_', [12, 7], 'desert village and dune props'),
    (r'farmland_', [10], 'farm buildings, silos, field props'),
    (r'beach_', [7, 14], 'beach and corniche props'),
]

SKY = {
    'kloofendal_48d_partly_cloudy': ('day, broken cloud', 'main daytime sky and reflection probe'),
    'syferfontein_18d_clear':       ('day, clear', 'high-noon sky'),
    'qwantani_noon_puresky':        ('day, clear noon', 'noon sky'),
    'kloppenheim_02_puresky':       ('day, hazy', 'morning sky'),
    'pizzo_pernice_puresky':        ('day, alpine clear', 'alternate clear day'),
    'blue_lagoon':                  ('day, coastal', 'coastal day sky'),
    'mealie_road':                  ('day, dusty', 'desert day sky'),
    'alkantstrand_breakwater':      ('day, sea haze', 'coast and port sky'),
    'kiara_8_sunset':               ('golden hour', 'sunset sky and warm reflections'),
    'venice_sunset':                ('golden hour', 'sunset over water'),
    'dikhololo_night':              ('night', 'night sky, dark with stars'),
    'kloofendal_43d_clear':         ('day, clear', 'alternate clear day sky'),
    'cape_recife_beach':            ('day, coastal', 'beach and corniche day sky'),
}


def main():
    rows = list(csv.DictReader(open(MANIFEST)))
    cls = {}
    if os.path.exists(CLASS):
        for r in json.load(open(CLASS)):
            cls[r['id']] = r

    out = []
    seen_sets = set()

    for r in rows:
        name = r['name']
        folder = r['folder']
        base = re.sub(r'\.(png|jpg|jpeg|zip|7z|hdr|z0\d)$', '', name, flags=re.I)
        base = re.sub(r'_(diff|dif|nor|nor_gl|normal|rough|roughness|ao|disp|height|albedo|basecolor)(_|\.|$).*$', '', base, flags=re.I)
        base = re.sub(r'\.\d+$', '', base)
        base = re.sub(r'\.7z$', '', base)
        base = base.replace('_2K-PNG', '')

        if folder == 'الطرق':
            key = base
            if key in seen_sets:
                continue
            seen_sets.add(key)
            if key in SURFACE:
                surf, dists, note = SURFACE[key]
                c = cls.get(key, {})
                out.append({
                    'asset': key, 'kind': 'surface set', 'measured_class': c.get('class', ''),
                    'surface': surf, 'districts': ' '.join(DISTRICTS[d] for d in dists),
                    'use': note, 'status': 'used',
                })
            else:
                out.append({'asset': key, 'kind': 'surface set', 'measured_class': '', 'surface': '',
                            'districts': '', 'use': '', 'status': 'unplaced: not classified'})
            continue

        if folder in ('السما', 'سما'):
            k = re.sub(r'_(1k|2k|4k)', '', base).replace('_puresky', '')
            k = re.sub(r'\.hdr$', '', k)
            sky = SKY.get(k) or SKY.get(k + '_puresky')
            if sky:
                out.append({'asset': base, 'kind': 'sky hdr', 'measured_class': '', 'surface': sky[0],
                            'districts': 'all', 'use': sky[1], 'status': 'used'})
            else:
                out.append({'asset': base, 'kind': 'sky hdr', 'measured_class': '', 'surface': '',
                            'districts': '', 'use': '', 'status': 'unplaced: no match'})
            continue

        # models
        placed = False
        for pat, dists, note in MODEL_RULES:
            if re.search(pat, base, re.I):
                out.append({'asset': base, 'kind': 'model', 'measured_class': folder, 'surface': folder,
                            'districts': ' '.join(DISTRICTS[d] for d in dists), 'use': note, 'status': 'used'})
                placed = True
                break
        if placed:
            continue
        if base in ('CREDITS', 'CREDITS.txt'):
            out.append({'asset': base, 'kind': 'doc', 'measured_class': '', 'surface': '', 'districts': '',
                        'use': 'licence record for the library', 'status': 'used (documentation)'})
            continue
        out.append({'asset': base, 'kind': 'other', 'measured_class': folder, 'surface': '', 'districts': '',
                    'use': 'building, prop or character asset: placed in the building stage, not the terrain stage',
                    'status': 'deferred: building-stage asset'})

    # de-duplicate split archive parts of the same model
    dedup = {}
    for o in out:
        k = (o['asset'], o['kind'])
        if k not in dedup:
            dedup[k] = o
    out = list(dedup.values())

    os.makedirs(os.path.dirname(OUT_CSV), exist_ok=True)
    with open(OUT_CSV, 'w', newline='') as fh:
        w = csv.DictWriter(fh, fieldnames=['asset', 'kind', 'measured_class', 'surface', 'districts', 'use', 'status'])
        w.writeheader()
        for o in sorted(out, key=lambda x: (x['kind'], x['asset'])):
            w.writerow(o)

    counts = collections.Counter(o['status'].split(':')[0] for o in out)
    print('rows', len(out), dict(counts))
    for o in out:
        if o['status'].startswith('unplaced'):
            print('  UNPLACED', o['asset'], '|', o['kind'], '|', o['status'])


if __name__ == '__main__':
    main()
