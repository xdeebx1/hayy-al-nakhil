from PIL import Image, ImageDraw, ImageFont
import numpy as np
from scipy import ndimage as ndi

im = Image.open('/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png').convert('RGB')
a = np.array(im).astype(int)
h, w, _ = a.shape

BG = np.array([10, 27, 46])
# map area only
Y0, Y1 = 110, 1180
X0, X1 = 0, w

swatches = {
    1: (78, 116, 190),
    2: (148, 108, 164),
    3: (203, 52, 46),
    4: (232, 116, 44),
    5: (243, 176, 82),
    6: (243, 176, 82),
    7: (252, 238, 196),
    8: (166, 198, 106),
    9: (247, 216, 152),
    10: (116, 162, 92),
    11: (138, 143, 154),
    12: (206, 148, 86),
    13: (186, 176, 156),
    14: (206, 148, 86),
}

names = {1:'PORT',2:'INDUSTRIAL',3:'DOWNTOWN',4:'MIDTOWN',5:'CENTRAL_RES',6:'WEST_RES',7:'BEACH_STRIP',
         8:'CITY_HILLS',9:'SUBURBS',10:'FARMLAND',11:'COASTAL_HWY',12:'DESERT_VILLAGE',13:'DIRT_AIRSTRIP',14:'NW_COASTAL_TOWN'}

tol = 22
masks = {}
for z, c in swatches.items():
    d = np.abs(a - np.array(c)).max(axis=2)
    m = (d <= tol)
    m[:Y0] = False
    m[Y1:] = False
    masks[z] = m

# land mask for world bbox
dist_bg = np.abs(a - BG).sum(axis=2)
land = dist_bg > 40
land[:Y0] = False
land[Y1:] = False
ys, xs = np.where(land)
print('land bbox x', xs.min(), xs.max(), 'y', ys.min(), ys.max())

# report per zone: pixel count and component count
for z in range(1, 15):
    m = masks[z]
    lab, n = ndi.label(m)
    sizes = ndi.sum(m, lab, range(1, n + 1))
    big = [(int(s), i + 1) for i, s in enumerate(sizes) if s > 400]
    big.sort(reverse=True)
    print(z, names[z], 'px', int(m.sum()), 'components>400px', len(big), big[:4])

np.save('/workspace/plan_masks.npy', np.array([masks[z] for z in range(1, 15)]))
print('saved masks')
