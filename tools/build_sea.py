#!/usr/bin/env python3
"""Build the sea surface as real geometry clipped to the plan's sea mask.

A single 60x60 km plane floods every cell that sits at 0 m, which is what put water
on land and left a floating quad in the foreground. This emits one quad per SEA cell
of the plan mask at y = 0, and stores the distance to the nearest land cell in UV.x
(0 at the shore, 1 at 200 m out) so the shader can put the foam in a band at the
shoreline instead of guessing from a depth threshold.

Output: godot/assets/water/sea_plane.glb
"""
import json, struct, math
import numpy as np
from PIL import Image

PLAN = '/downloads/zoning-plan-hayy-al-nakhil-8cb6142d.png'
OUT = '/workspace/hayy-unity/godot/assets/water/sea_plane.glb'
NX, NY, MPP = 324, 351, 30.0


def land_mask():
    img = np.array(Image.open(PLAN).convert('RGB'))
    crop = img[130:1131, 120:1112].astype('int16')
    water = np.zeros(crop.shape[:2], bool)
    for c in [(10, 27, 46), (26, 72, 109)]:
        water |= np.abs(crop - np.array(c, dtype='int16')).sum(axis=2) <= 26
    frac = np.array(Image.fromarray(((~water) * 255).astype('uint8'))
                    .resize((NX, NY), Image.BOX)).astype('float32') / 255.0
    return frac >= 0.5


def main():
    land = land_mask()
    sea = ~land
    d = np.where(land, 0.0, 1e6).astype('float32')
    for _ in range(120):
        p = np.pad(d, 1, constant_values=0.0)
        d = np.minimum.reduce([p[1:-1, 1:-1], p[:-2, 1:-1] + 1, p[2:, 1:-1] + 1,
                               p[1:-1, :-2] + 1, p[1:-1, 2:] + 1])
    dist_m = d * MPP

    xs = (np.arange(NX + 1) - NX / 2) * MPP
    zs = (NY / 2 - np.arange(NY + 1)) * MPP
    pos, uv, idx = [], [], []
    for iy in range(NY):
        for ix in range(NX):
            if not sea[iy, ix]:
                continue
            x0, x1 = xs[ix], xs[ix + 1]
            z0, z1 = zs[iy], zs[iy + 1]
            base = len(pos)
            for (vx, vz) in ((x0, z0), (x1, z0), (x1, z1), (x0, z1)):
                pos.append((vx, 0.0, vz))
                uv.append((min(dist_m[iy, ix] / 200.0, 1.0), 0.0))
            idx += [base, base + 2, base + 1, base, base + 3, base + 2]

    pos = np.array(pos, dtype='float32')
    uv = np.array(uv, dtype='float32')
    idx = np.array(idx, dtype='uint32')
    nrm = np.tile(np.array([0.0, 1.0, 0.0], dtype='float32'), (len(pos), 1))
    buf = b''.join([pos.tobytes(), nrm.tobytes(), uv.tobytes(), idx.tobytes()])
    buf += b'\x00' * ((4 - len(buf) % 4) % 4)
    o_n = pos.nbytes
    o_u = o_n + nrm.nbytes
    o_i = o_u + uv.nbytes
    g = {"asset": {"version": "2.0", "generator": "hayy sea builder"},
         "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "sea"}],
         "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                     "indices": 3, "material": 0, "mode": 4}], "name": "sea"}],
         "materials": [{"name": "sea", "pbrMetallicRoughness": {
             "baseColorFactor": [0.1, 0.4, 0.5, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.1}}],
         "buffers": [{"byteLength": len(buf)}],
         "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": pos.nbytes, "target": 34962},
                         {"buffer": 0, "byteOffset": o_n, "byteLength": nrm.nbytes, "target": 34962},
                         {"buffer": 0, "byteOffset": o_u, "byteLength": uv.nbytes, "target": 34962},
                         {"buffer": 0, "byteOffset": o_i, "byteLength": idx.nbytes, "target": 34963}],
         "accessors": [{"bufferView": 0, "componentType": 5126, "count": int(len(pos)), "type": "VEC3",
                        "min": [float(pos[:, 0].min()), 0.0, float(pos[:, 2].min())],
                        "max": [float(pos[:, 0].max()), 0.0, float(pos[:, 2].max())]},
                       {"bufferView": 1, "componentType": 5126, "count": int(len(nrm)), "type": "VEC3"},
                       {"bufferView": 2, "componentType": 5126, "count": int(len(uv)), "type": "VEC2"},
                       {"bufferView": 3, "componentType": 5125, "count": int(idx.size), "type": "SCALAR"}]}
    js = json.dumps(g, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    glb = b'glTF' + struct.pack('<II', 2, 12 + 8 + len(js) + 8 + len(buf))
    glb += struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(buf)) + b'BIN\x00' + buf
    open(OUT, 'wb').write(glb)
    print(json.dumps({"sea_cells": int(sea.sum()), "triangles": int(idx.size // 3),
                      "vertices": int(len(pos)), "glb_bytes": len(glb),
                      "shore_cells_within_30m": int(((dist_m <= 30) & sea).sum()),
                      "file": OUT}))


main()
