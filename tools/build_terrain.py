#!/usr/bin/env python3
"""Build the island terrain mesh (glTF) from the real DEM, clipped by the plan's
sea/land shapes. Elevations: Copernicus GLO-30. Coastline + island outline: the
zoning plan sheet. No procedural noise anywhere: every height is a DEM sample."""
import numpy as np, json, struct, sys
from PIL import Image

PLAN = '/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png'
HM   = 'data/dem/island_heightmap_16bit.png'
META = 'data/dem/island_heightmap.json'
OUT  = 'godot/assets/terrain/island_terrain.glb'
BBOX = {'x': (120, 1111), 'y': (130, 1130)}
SEA_COLOURS = [(10, 27, 46), (26, 72, 109)]     # deep sea + shallow/lagoon
TOL = 26
TAPER_CELLS = 3                                  # coast blend width, in cells

def plan_land_mask():
    img = np.array(Image.open(PLAN).convert('RGB'))
    crop = img[BBOX['y'][0]:BBOX['y'][1]+1, BBOX['x'][0]:BBOX['x'][1]+1].astype('int16')
    water = np.zeros(crop.shape[:2], bool)
    for c in SEA_COLOURS:
        d = np.abs(crop - np.array(c, dtype='int16')).sum(axis=2)
        water |= d <= TOL
    return ~water, crop.shape

def dist_to_water(water, cells):
    d = np.where(water, 0.0, 1e6)
    for _ in range(cells*2):
        p = np.pad(d, 1, constant_values=1e6)
        d = np.minimum.reduce([p[1:-1,1:-1], p[:-2,1:-1]+1, p[2:,1:-1]+1, p[1:-1,:-2]+1, p[1:-1,2:]+1])
    return d

def main():
    hm = np.array(Image.open(HM)).astype('float32')
    meta = json.load(open(META))
    hmax = meta['elevation_m']['max']
    z10 = hm / 65535.0 * hmax

    land_px, shape = plan_land_mask()
    NY, NX = z10.shape[0]//3, z10.shape[1]//3
    z = z10[::3, ::3]
    NY, NX = z.shape

    # land fraction per terrain cell, from the plan mask (box filter)
    frac = np.array(Image.fromarray((land_px*255).astype('uint8')).resize((NX, NY), Image.BOX)).astype('float32')/255.0
    land = frac >= 0.5

    W, H = meta['grid']['footprint_m']
    step_x, step_z = W/(NX-1), H/(NY-1)
    taper = np.clip(dist_to_water(~land, TAPER_CELLS)/TAPER_CELLS, 0.0, 1.0)
    h = np.where(land, z*taper, 0.0).astype('float32')

    xs = (np.arange(NX)-NX/2)*step_x
    zs = (H/2 - np.arange(NY)*step_z)
    X, Z = np.meshgrid(xs, zs)
    pos = np.stack([X, h, Z], -1).astype('float32').reshape(-1,3)
    gy, gx = np.gradient(h, step_z, step_x)
    n = np.stack([-gx, np.ones_like(h), -gy], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    nrm = n.astype('float32').reshape(-1,3)
    u = np.tile(np.linspace(0,1,NX), NY).astype('float32')
    v = np.repeat(np.linspace(0,1,NY), NX).astype('float32')
    uv = np.stack([u,v], -1).astype('float32')
    idx = []
    for r in range(NY-1):
        for c in range(NX-1):
            a = r*NX+c; b = a+1; d = a+NX; e = d+1
            idx.extend([a,d,b, b,d,e])
    ind = np.array(idx, dtype='uint32')

    buf = b''.join([pos.tobytes(), nrm.tobytes(), uv.tobytes(), ind.tobytes()])
    off_p, off_n = 0, pos.nbytes
    off_u = off_p + nrm.nbytes
    off_i = off_u + uv.nbytes
    buf += b'\x00'*((4-len(buf)%4)%4)
    g = {"asset":{"version":"2.0","generator":"hayy-al-nakhil terrain builder"},
         "scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0,"name":"island_terrain"}],
         "meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2},"indices":3,"material":0,"mode":4}],"name":"island_terrain"}],
         "materials":[{"name":"terrain_base","pbrMetallicRoughness":{"baseColorFactor":[0.62,0.58,0.42,1.0],"metallicFactor":0.0,"roughnessFactor":0.95}}],
         "buffers":[{"byteLength":len(buf)}],
         "bufferViews":[{"buffer":0,"byteOffset":off_p,"byteLength":pos.nbytes,"target":34962},
                        {"buffer":0,"byteOffset":off_n,"byteLength":nrm.nbytes,"target":34962},
                        {"buffer":0,"byteOffset":off_u,"byteLength":uv.nbytes,"target":34962},
                        {"buffer":0,"byteOffset":off_i,"byteLength":ind.nbytes,"target":34963}],
         "accessors":[{"bufferView":0,"componentType":5126,"count":int(pos.shape[0]),"type":"VEC3",
                       "min":[float(pos[:,0].min()),float(pos[:,1].min()),float(pos[:,2].min())],
                       "max":[float(pos[:,0].max()),float(pos[:,1].max()),float(pos[:,2].max())]},
                      {"bufferView":1,"componentType":5126,"count":int(nrm.shape[0]),"type":"VEC3"},
                      {"bufferView":2,"componentType":5126,"count":int(uv.shape[0]),"type":"VEC2"},
                      {"bufferView":3,"componentType":5125,"count":int(ind.size),"type":"SCALAR"}]}
    js = json.dumps(g, separators=(',',':')).encode()
    js += b' '*((4-len(js)%4)%4)
    glb = b'glTF'+struct.pack('<II',2,12+8+len(js)+8+len(buf))+struct.pack('<I',len(js))+b'JSON'+js+struct.pack('<I',len(buf))+b'BIN\x00'+buf
    open(OUT,'wb').write(glb)

    cell_m2 = step_x*step_z
    stats = {"grid":[int(NX),int(NY)],"metres_per_px":[round(step_x,3),round(step_z,3)],
             "land_cells":int(land.sum()),"water_cells":int((~land).sum()),
             "land_km2":round(float(land.sum()*cell_m2)/1e6,2),
             "water_km2":round(float((~land).sum()*cell_m2)/1e6,2),
             "elevation_max_m":round(float(h.max()),2),
             "elevation_max_before_taper_m":round(float(z[land].max()),2),
             "plan_mask_px":list(shape),
             "taper_cells":TAPER_CELLS,"glb_bytes":len(glb),
             "plan_bbox_px":BBOX,"sea_colours":SEA_COLOURS,"sea_tolerance":TOL}
    json.dump(stats, open('godot/assets/terrain/island_terrain.json','w'), indent=2)
    Image.fromarray((land*255).astype('uint8')).save('/downloads/terrain-mask.png')
    print(json.dumps(stats, indent=1))

main()
