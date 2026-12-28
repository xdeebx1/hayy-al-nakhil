#!/usr/bin/env python3
"""Build ONE road as real 3D geometry from the streets JSON, draped on the terrain.

The terrain grid is 30 m per cell, so a 9 m street can never be a carved channel.
This builds the corridor as a ribbon mesh instead: asphalt, a 0.15 m kerb and
pavements, following the street's own centreline and sitting on the height field.

Output: godot/assets/roads/road_<id>.glb  (POSITION + NORMAL, one material)
"""
import json, struct, sys, math
import numpy as np

STREETS = '/downloads/hayy-streets-9af675b9.json'
HEIGHT_RAW = '/workspace/hayy-unity/data/dem/island_heightmap_f32_30m.raw'
HEIGHT_JSON = '/workspace/hayy-unity/data/dem/island_heightmap_f32_30m.json'
OUT_DIR = '/workspace/hayy-unity/godot/assets/roads'

KERB_H = 0.15
KERB_W = 0.20
ASPHALT_LIFT = 0.06


def load_height():
    meta = json.load(open(HEIGHT_JSON))
    z = np.fromfile(HEIGHT_RAW, dtype='float32').reshape(meta['height'], meta['width'])
    return z, meta['metres_per_px'], meta['width'], meta['height']


def sample(z, mpp, nx, ny, x, y):
    """Bilinear height at world (x, y=z-north). Row 0 is the north edge."""
    fx = (x + nx * mpp * 0.5) / mpp
    fy = (ny * mpp * 0.5 - y) / mpp
    fx = min(max(fx, 0.0), nx - 1.001)
    fy = min(max(fy, 0.0), ny - 1.001)
    x0, y0 = int(fx), int(fy)
    tx, ty = fx - x0, fy - y0
    a = z[y0, x0] * (1 - tx) + z[y0, x0 + 1] * tx
    b = z[y0 + 1, x0] * (1 - tx) + z[y0 + 1, x0 + 1] * tx
    return a * (1 - ty) + b * ty


def build(street, z, mpp, nx, ny):
    pts = street['centreline']
    w = float(street['asphalt_m'])
    pw = float(street.get('pavement_m') or 2.5)
    half = w * 0.5
    offs = [-half - pw, -half - KERB_W, -half, half, half + KERB_W, half + pw]
    verts, idx = [], []
    for i, (x, y) in enumerate(pts):
        # tangent for the cross-section direction
        j = min(i + 1, len(pts) - 1)
        k = max(i - 1, 0)
        tx, ty = pts[j][0] - pts[k][0], pts[j][1] - pts[k][1]
        L = math.hypot(tx, ty) or 1.0
        nxv, nyv = -ty / L, tx / L
        t = sample(z, mpp, nx, ny, x, y)
        for o, lift in zip(offs, [KERB_H, KERB_H, ASPHALT_LIFT, ASPHALT_LIFT, KERB_H, KERB_H]):
            verts.append((x + nxv * o, t + lift, y + nyv * o))
    n = len(pts)
    for i in range(n - 1):
        for s in range(len(offs) - 1):
            a = i * 6 + s
            b = a + 1
            c = a + 6
            d = c + 1
            idx += [a, c, b, b, c, d]
    return np.array(verts, dtype='float32'), np.array(idx, dtype='uint32')


def write_glb(verts, idx, path, name):
    pos = verts.astype('float32')
    nrm = np.tile(np.array([0.0, 1.0, 0.0], dtype='float32'), (len(pos), 1))
    buf = b''.join([pos.tobytes(), nrm.tobytes(), idx.tobytes()])
    buf += b'\x00' * ((4 - len(buf) % 4) % 4)
    off_n = pos.nbytes
    off_i = off_n + nrm.nbytes
    g = {
        "asset": {"version": "2.0", "generator": "hayy road builder"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2,
                                    "material": 0, "mode": 4}], "name": name}],
        "materials": [{"name": "asphalt", "pbrMetallicRoughness": {
            "baseColorFactor": [0.11, 0.11, 0.12, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.92}}],
        "buffers": [{"byteLength": len(buf)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": pos.nbytes, "target": 34962},
            {"buffer": 0, "byteOffset": off_n, "byteLength": nrm.nbytes, "target": 34962},
            {"buffer": 0, "byteOffset": off_i, "byteLength": idx.nbytes, "target": 34963}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": int(len(pos)), "type": "VEC3",
             "min": [float(pos[:, 0].min()), float(pos[:, 1].min()), float(pos[:, 2].min())],
             "max": [float(pos[:, 0].max()), float(pos[:, 1].max()), float(pos[:, 2].max())]},
            {"bufferView": 1, "componentType": 5126, "count": int(len(nrm)), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5125, "count": int(idx.size), "type": "SCALAR"}]
    }
    js = json.dumps(g, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    glb = b'glTF' + struct.pack('<II', 2, 12 + 8 + len(js) + 8 + len(buf))
    glb += struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(buf)) + b'BIN\x00' + buf
    open(path, 'wb').write(glb)
    return len(glb)


def main():
    streets = json.load(open(STREETS))['streets']
    z, mpp, nx, ny = load_height()
    # pick the longest street whose centreline stays on land (height > 0.5 m)
    best = None
    for s in streets:
        pts = s['centreline']
        hs = [sample(z, mpp, nx, ny, x, y) for x, y in pts[::max(1, len(pts)//40)]]
        if min(hs) < 0.5:
            continue
        L = float(s.get('length_m') or 0)
        if best is None or L > best[1]:
            best = (s, L)
    if not best:
        print('NO_LAND_STREET')
        return
    s, L = best
    verts, idx = build(s, z, mpp, nx, ny)
    out = f"{OUT_DIR}/road_{s['id']}.glb"
    n = write_glb(verts, idx, out, 'road_' + s['id'])
    print(json.dumps({"street": s['id'], "district": s['district'], "type": s.get('type'),
                      "length_m": L, "asphalt_m": s['asphalt_m'], "corridor_m": s.get('corridor_m'),
                      "vertices": int(len(verts)), "triangles": int(idx.size // 3),
                      "glb_bytes": n, "file": out,
                      "centreline_first": s['centreline'][0], "centreline_last": s['centreline'][-1]},
                     ensure_ascii=False))


main()
