from PIL import Image
import numpy as np
from scipy import ndimage as ndi

im = Image.open('/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png').convert('RGB')
a = np.array(im)
map_img = a[110:1180]
q = Image.fromarray(map_img).quantize(colors=28, method=Image.MEDIANCUT)
pal = np.array(q.getpalette()).reshape(-1, 3)[:28]
idx = np.array(q)
print('cluster  count     mean color          centroid x,y     bbox')
for i in range(28):
    m = idx == i
    n = int(m.sum())
    if n < 300:
        continue
    ys, xs = np.where(m)
    print('%2d %8d  (%3d,%3d,%3d)  (%4d,%4d)  x %4d-%4d y %4d-%4d' % (
        i, n, pal[i][0], pal[i][1], pal[i][2], int(xs.mean()), int(ys.mean()) + 110,
        xs.min(), xs.max(), ys.min() + 110, ys.max() + 110))
