from PIL import Image
import numpy as np

im = Image.open('/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png').convert('RGB')
a = np.array(im).astype(int)
h, w, _ = a.shape
print('image', w, h)

rows = []
for i, y in enumerate(range(1236, 1836, 40), 1):
    c = a[y, 36]
    rows.append((i, y, tuple(int(v) for v in c)))
for r in rows:
    print(r)

# background = dark navy
bg = np.array([10, 27, 46])
dist_bg = np.abs(a - bg).sum(axis=2)
land = dist_bg > 40
# restrict to map area (above legend, below title)
map_mask = np.zeros((h, w), bool)
map_mask[120:1180, :] = True
lm = land & map_mask
ys, xs = np.where(lm)
print('map bbox x', xs.min(), xs.max(), 'y', ys.min(), ys.max())
print('land px', lm.sum())
