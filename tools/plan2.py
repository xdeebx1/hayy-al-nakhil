from PIL import Image
import numpy as np

im = Image.open('/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png').convert('RGB')
a = np.array(im).astype(int)
h, w, _ = a.shape

bg = np.array([10, 27, 46])
col = a[1150:h, 36]
dist = np.abs(col - bg).sum(axis=1)
runs = []
inrun = False
for i, d in enumerate(dist):
    if d > 40 and not inrun:
        start = i
        inrun = True
    elif d <= 40 and inrun:
        runs.append((1150 + start, 1150 + i - 1))
        inrun = False
if inrun:
    runs.append((1150 + start, h - 1))
print('swatch runs:', len(runs))
for r in runs:
    mid = (r[0] + r[1]) // 2
    print(r, tuple(int(v) for v in a[mid, 36]))
