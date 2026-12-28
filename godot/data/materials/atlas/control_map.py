import json, numpy as np, os
from PIL import Image

SRC = '/workspace/hn'
OUT = '/tmp/mat/parts/materials/atlas'
os.makedirs(OUT, exist_ok=True)

plan = json.load(open(f'{SRC}/data_plan_spec.json'))
dem_meta = json.load(open(f'{SRC}/data_dem_island_heightmap_f32_30m.json'))
W, H = dem_meta['width'], dem_meta['height']
MPP = dem_meta['metres_per_px']
h = np.fromfile(f'{SRC}/data_dem_island_heightmap_f32_30m.raw', dtype='<f4').reshape(H, W)

WORLD_W, WORLD_H = 9700.0, 10500.0
N = 512
# DEM pixel -> world
px = (np.arange(W) - (W - 1) / 2.0) * MPP
pz = ((H - 1) / 2.0 - np.arange(H)) * MPP

# resample DEM onto the control grid
gx = np.linspace(px.min(), px.max(), N)
gz = np.linspace(pz.min(), pz.max(), N)
X, Z = np.meshgrid(gx, gz)
ix = np.clip(((X - px.min()) / MPP).round().astype(int), 0, W - 1)
iz = np.clip(((pz.max() - Z) / MPP).round().astype(int), 0, H - 1)
Hh = h[iz, ix]
land = Hh > 0.8

def shore_z(x):
    col = ((x - px.min()) / MPP).round().astype(int)
    col = np.clip(col, 0, W - 1)
    out = []
    for c in np.atleast_1d(col):
        rows = np.where(h[:, c] > 0.8)[0]
        out.append(pz[rows[0]] if len(rows) else pz[0])
    return np.array(out) if np.ndim(x) else out[0]

def coast_dist(X, Z):
    """metres inland from the waterline, along z"""
    cols = np.clip(((X - px.min()) / MPP).round().astype(int), 0, W - 1)
    sz = np.array([shore_z(px[c]) for c in range(W)])[cols]
    return sz - Z

cd = coast_dist(X, Z)

BAY_X, BAY_Z = -320.0, 360.0
downtown_d = np.hypot(X - BAY_X, Z - (BAY_Z - 500.0))
headland_x = 700.0
port_d = np.hypot(X - headland_x, Z - (1400.0 - 300.0))

AREA = {d['key']: d['area_km2'] for d in plan['districts']}
cell_km2 = (WORLD_W / N) * (WORLD_H / N) / 1e6
quota = {k: int(round(v / cell_km2)) for k, v in AREA.items()}

# score: lower = more suitable. Each district is a rule, not a shape.
SCORE = {
    'BEACH_STRIP':   lambda: np.abs(cd - 45.0) + np.where(land, 0, 1e6),
    'PORT':          lambda: port_d + np.where(land & (cd < 900), 0, 1e6),
    'INDUSTRIAL':    lambda: np.hypot(X - (headland_x - 900), Z - 900) + np.where(land & (cd < 1200), 0, 1e6),
    'DOWNTOWN':      lambda: downtown_d + np.maximum(Hh - 18.0, 0) * 30 + np.where(land, 0, 1e6),
    'MIDTOWN':       lambda: np.abs(downtown_d - 1200) + np.maximum(Hh - 30, 0) * 20 + np.where(land, 0, 1e6),
    'CENTRAL_RES':   lambda: np.abs(downtown_d - 1900) + np.where(land, 0, 1e6),
    'WEST_RES':      lambda: np.hypot(X + 2500, Z - 200) + np.where(land, 0, 1e6),
    'SUBURBS':       lambda: np.abs(downtown_d - 3000) + np.where(land, 0, 1e6),
    'CITY_HILLS':    lambda: (60.0 - Hh) * 60 + np.where(land & (cd > 600), 0, 1e6),
    'FARMLAND':      lambda: cd * 0.6 + np.abs(Hh - 25.0) * 4 + np.where(land & (cd > 1800), 0, 1e6),
    'DESERT_VILLAGE': lambda: np.hypot(X + 3200, Z + 3800) + np.where(land, 0, 1e6),
    'NW_COASTAL_TOWN': lambda: np.hypot(X + 3600, Z - 3800) + np.where(land & (cd < 500), 0, 1e6),
    'COASTAL_HWY':   lambda: np.abs(cd - 260.0) + np.where(land, 0, 1e6),
    'DIRT_AIRSTRIP': lambda: np.hypot(X + 1800, Z + 2600) + np.abs(Hh - 30) * 6 + np.where(land, 0, 1e6),
}

ORDER = ['BEACH_STRIP', 'PORT', 'DOWNTOWN', 'INDUSTRIAL', 'MIDTOWN', 'CENTRAL_RES',
         'WEST_RES', 'SUBURBS', 'CITY_HILLS', 'NW_COASTAL_TOWN', 'DESERT_VILLAGE',
         'COASTAL_HWY', 'FARMLAND', 'DIRT_AIRSTRIP']

def smooth_noise(n, seed, cells=8):
    rng = np.random.default_rng(seed)
    lo = rng.random((cells, cells)).astype(np.float32)
    im = Image.fromarray((lo * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
    return np.asarray(im, np.float32) / 255.0

NOISE = smooth_noise(N, 11, 10) * 0.65 + smooth_noise(N, 12, 26) * 0.35
NOISE = (NOISE - NOISE.min()) / (NOISE.max() - NOISE.min())

assigned = np.full((N, N), -1, np.int8)
keys = [d['key'] for d in plan['districts']]
idx_of = {k: i for i, k in enumerate(keys)}

for k in ORDER:
    free = land & (assigned < 0)
    if not free.any():
        break
    base = SCORE[k]()
    # organic boundaries: the same rule, broken up by two octaves of noise
    sc = np.where(free, base * (0.65 + 0.7 * NOISE) + NOISE * 900.0, np.inf)
    flat = np.argsort(sc, axis=None)
    take = flat[:quota[k]]
    take = take[np.isfinite(sc.reshape(-1)[take])]
    assigned.reshape(-1)[take] = idx_of[k]

report = {}
for k in keys:
    n = int((assigned == idx_of[k]).sum())
    report[k] = dict(cells=n, km2=round(n * cell_km2, 2), plan_km2=AREA[k])

# --- control map: R primary index, G secondary index, B blend, A = 128
PRIMARY = {'DOWNTOWN': 'Road007', 'MIDTOWN': 'Ground093C', 'CENTRAL_RES': 'Road009C',
           'WEST_RES': 'Road007', 'BEACH_STRIP': 'sand_01', 'CITY_HILLS': 'Rock051',
           'SUBURBS': 'Ground068', 'FARMLAND': 'Ground104', 'PORT': 'Ground092A',
           'INDUSTRIAL': 'Ground048', 'DESERT_VILLAGE': 'Ground057',
           'NW_COASTAL_TOWN': 'Ground057', 'COASTAL_HWY': 'Asphalt025C',
           'DIRT_AIRSTRIP': 'Ground048'}
SECOND = {'DOWNTOWN': 'Ground092A', 'MIDTOWN': 'Road007', 'CENTRAL_RES': 'park_sand',
          'WEST_RES': 'park_sand', 'BEACH_STRIP': 'damp_beach_sand_02', 'CITY_HILLS': 'Ground031',
          'SUBURBS': 'park_sand', 'FARMLAND': 'Ground068', 'PORT': 'Ground061',
          'INDUSTRIAL': 'Ground031', 'DESERT_VILLAGE': 'Rock029',
          'NW_COASTAL_TOWN': 'Road013A', 'COASTAL_HWY': 'Ground061',
          'DIRT_AIRSTRIP': 'Ground061'}
BLEND = {k: 0.30 for k in keys}
BLEND['COASTAL_HWY'] = 0.15
BLEND['BEACH_STRIP'] = 0.45

man = {r['set']: r['index'] for r in json.load(open(f'{OUT}/atlas_manifest.json'))}
# the plan leaves 62% of the land empty: that ground still needs a material,
# so unassigned land gets the countryside pair instead of index 0
WILD = ('Ground109', 'Rock063', 0.5)
ctl = np.zeros((N, N, 4), np.uint8)
for k in keys:
    m = assigned == idx_of[k]
    if not m.any():
        continue
    ctl[m] = (man[PRIMARY[k]], man[SECOND[k]], int(BLEND[k] * 255), 128)
# unassigned land: the district it sits inside gets the nearest neighbour value already,
# water stays index 0 with zero blend (never seen: the water mesh covers it)

wild = land & (assigned < 0)
ctl[wild] = (man[WILD[0]], man[WILD[1]], int(WILD[2] * 255), 128)
Image.fromarray(ctl, 'RGBA').save(f'{OUT}/control_hayy.png')
json.dump(report, open(f'{OUT}/control_report.json', 'w'), indent=1)
print(json.dumps(report, indent=0))
print('control', f'{OUT}/control_hayy.png', N, 'x', N)
