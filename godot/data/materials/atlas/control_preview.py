import json, numpy as np, os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Patch
from PIL import Image

SRC = '/workspace/hn'
A = '/tmp/mat/parts/materials/atlas'
plan = json.load(open(f'{SRC}/data_plan_spec.json'))
meta = json.load(open(f'{SRC}/data_dem_island_heightmap_f32_30m.json'))
W, H, MPP = meta['width'], meta['height'], meta['metres_per_px']
h = np.fromfile(f'{SRC}/data_dem_island_heightmap_f32_30m.raw', dtype='<f4').reshape(H, W)

ctl = np.asarray(Image.open(f'{A}/control_hayy.png').convert('RGBA'))
man = {r['index']: r['set'] for r in json.load(open(f'{A}/atlas_manifest.json'))}

keys = [d['key'] for d in plan['districts']]
col = {d['key']: np.array(d['swatch_rgb']) / 255 for d in plan['districts']}

N = ctl.shape[0]
img = np.zeros((N, N, 3))
r, g, b = ctl[..., 0].astype(int), ctl[..., 1].astype(int), ctl[..., 2].astype(int)
landmask = ~((r == 0) & (g == 0) & (b == 0))
for k in keys:
    pass
# paint by index pair -> district (unique pairs per district in our table)
pair2key = {}
import csv
for k, v in json.load(open(f'{A}/control_report.json')).items():
    pair2key[k] = v
uniq = np.unique(ctl.reshape(-1, 4), axis=0)
print('unique control values', len(uniq))
for u in uniq:
    if tuple(u[:3]) == (0, 0, 0):
        continue
    m = np.all(ctl == u, axis=-1)
    s1, s2 = man.get(int(u[0]), '?'), man.get(int(u[1]), '?')
    # colour by the base set's measured albedo
    ALU = {
        'Road007': (0.32, 0.31, 0.30), 'Ground092A': (0.89, 0.82, 0.70), 'Ground093C': (0.80, 0.73, 0.58),
        'park_sand': (0.56, 0.43, 0.33), 'Ground061': (0.79, 0.76, 0.67), 'Road009C': (0.25, 0.25, 0.24),
        'Ground068': (0.45, 0.37, 0.17), 'sand_01': (0.66, 0.60, 0.44), 'damp_beach_sand_02': (0.36, 0.33, 0.27),
        'sand_03': (0.43, 0.38, 0.31), 'sand_02': (0.38, 0.34, 0.28), 'Rock051': (0.47, 0.46, 0.40),
        'Ground031': (0.57, 0.55, 0.52), 'Rock029': (0.49, 0.33, 0.21), 'Rock063': (0.53, 0.49, 0.24),
        'Road013A': (0.23, 0.23, 0.22), 'Ground104': (0.52, 0.43, 0.27), 'Ground048': (0.36, 0.26, 0.20),
        'Ground057': (0.56, 0.54, 0.43), 'Ground109': (0.50, 0.44, 0.33), 'Ground111': (0.59, 0.49, 0.40),
        'Asphalt025C': (0.16, 0.16, 0.15),
    }
    img[m] = ALU.get(s1, (0.5, 0.5, 0.5))

fig, ax = plt.subplots(figsize=(11, 11.6), dpi=110, facecolor='#111214')
ax.set_facecolor('#0B1A24')
ax.imshow(img, extent=[-4850, 4850, -5250, 5250], origin='lower', alpha=1.0)
ax.contour(np.linspace(-4850, 4850, W), np.linspace(5250, -5250, H), h, levels=[0.8], colors='#4E7E96', linewidths=0.8)
ax.set_xticks([]); ax.set_yticks([])
for sp in ax.spines.values():
    sp.set_color('#2A2D31')
ax.set_title('CONTROL MAP  —  14 districts, 512 × 512 over 9.7 × 10.5 km\n'
             'colour = the atlas tile the ground actually shows', color='#F2EDE4', fontsize=12, loc='left', pad=12)
ax.text(0, -5100, 'R = base set index   G = secondary set index   B = blend   A = 128  ·  filter Nearest, no mipmaps',
        color='#8A9096', fontsize=9, ha='center')
fig.savefig(f'{A}/control_hayy_preview.png', facecolor='#111214', bbox_inches='tight')
print('preview ok')
