"""Scale normalisation for the Hayy al-Nakhil model library.

The library is not consistently in metres: some packages are centimetres, some
arbitrary units. The manifest's footprint/height columns are therefore unusable
for placement as they stand (59 of 165 rows are impossible: heights up to 2223 m).

This tool measures each model's real world-space bounding box from its glTF and
picks the power-of-ten scale that puts the model's HEIGHT inside the range that
is plausible for its type. Height is the most type-diagnostic dimension, and a
unit error is always a power of ten, so the search is over k in -3..+2 with the
smallest |k| that fits.

Usage:
  python3 tools/normalise_scale.py /path/to/models_dir > data/model_scale.json
Each sub-directory of models_dir is one model, named by its uid, containing the
unpacked glTF package.
"""
import json, os, sys, csv, glob

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from measure_gltf import main as measure_all

# plausible height in metres per library type (from game-models-inventory.csv 'type')
TYPE_RANGE = {
    'house': (5, 60), 'villa': (5, 60), 'apartment': (6, 120), 'tower': (15, 300),
    'office': (8, 250), 'school': (5, 60), 'shop': (3, 30), 'warehouse': (4, 40),
    'factory': (5, 60), 'mosque': (6, 60), 'hotel': (10, 150), 'hospital': (8, 80),
    'boat': (0.5, 40), 'ship': (2, 60), 'prop': (0.2, 15), 'street': (0.2, 20),
    'tree': (1, 30), 'plant': (0.2, 15), 'rock': (0.3, 40), 'mountain': (5, 900),
    'beach': (0.2, 15), 'sign': (0.3, 12), 'lamp': (1, 15), 'bench': (0.3, 5),
    'fence': (0.3, 6), 'railing': (0.3, 6), 'gate': (0.5, 8), 'car': (1, 6),
}
DEFAULT_RANGE = (1.0, 120.0)


def choose_scale(height_units, type_key):
    lo, hi = TYPE_RANGE.get((type_key or '').strip().lower(), DEFAULT_RANGE)
    best = None
    for k in (0, -1, 1, -2, 2, -3, 3):
        h = height_units * (10 ** k)
        if lo <= h <= hi:
            best = k
            break
    if best is None:
        # fall back: closest to the middle of the range on a log scale
        mid = (lo * hi) ** 0.5
        cands = [(abs((height_units * 10 ** k) - mid), k) for k in (-3, -2, -1, 0, 1, 2, 3)]
        best = min(cands)[1]
    return best


def main(models_dir, inventory_csv):
    types = {}
    if inventory_csv and os.path.exists(inventory_csv):
        for r in csv.DictReader(open(inventory_csv)):
            types[r['uid']] = r.get('type', '')
    measured = measure_all(models_dir)
    out = []
    for m in measured:
        uid = m['uid']
        if 'error' in m:
            out.append({'uid': uid, 'error': m['error'], 'type': types.get(uid, '')})
            continue
        k = choose_scale(m['h'], types.get(uid, ''))
        s = 10 ** k
        out.append({
            'uid': uid,
            'type': types.get(uid, ''),
            'raw_units': {'w': m['w'], 'h': m['h'], 'd': m['d']},
            'scale': s,
            'metres': {'w': round(m['w'] * s, 2), 'h': round(m['h'] * s, 2), 'd': round(m['d'] * s, 2)},
            'min_y_m': round(m['min_y'] * s, 3),
            'file': m.get('file', ''),
        })
    return {'count': len(out), 'models': out}


if __name__ == '__main__':
    models_dir = sys.argv[1]
    inv = sys.argv[2] if len(sys.argv) > 2 else '/downloads/game-models-inventory.csv'
    print(json.dumps(main(models_dir, inv), indent=1, ensure_ascii=False))
