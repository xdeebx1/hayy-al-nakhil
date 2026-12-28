import json, os, struct, glob, math, sys

def load_gltf(path):
    if path.endswith('.glb'):
        d = open(path, 'rb').read()
        magic, ver, length = struct.unpack('<III', d[:12])
        off = 12
        js = None
        while off < length:
            clen, ctype = struct.unpack('<II', d[off:off+8])
            chunk = d[off+8:off+8+clen]
            if ctype == 0x4E4F534A:
                js = json.loads(chunk.decode('utf-8'))
            off += 8 + clen
        return js
    return json.load(open(path))

def mat_mul(a, b):
    # column-major 4x4 as in glTF
    r = [0.0]*16
    for c in range(4):
        for rw in range(4):
            s = 0.0
            for k in range(4):
                s += a[k*4+rw] * b[c*4+k]
            r[c*4+rw] = s
    return r

def trs_matrix(node):
    if 'matrix' in node:
        return list(node['matrix'])
    t = node.get('translation', [0,0,0])
    q = node.get('rotation', [0,0,0,1])
    s = node.get('scale', [1,1,1])
    x,y,z,w = q
    xx,yy,zz = x*x, y*y, z*z
    xy,xz,yz = x*y, x*z, y*z
    wx,wy,wz = w*x, w*y, w*z
    m = [
        (1-2*(yy+zz))*s[0], (2*(xy+wz))*s[0], (2*(xz-wy))*s[0], 0.0,
        (2*(xy-wz))*s[1], (1-2*(xx+zz))*s[1], (2*(yz+wx))*s[1], 0.0,
        (2*(xz+wy))*s[2], (2*(yz-wx))*s[2], (1-2*(xx+yy))*s[2], 0.0,
        t[0], t[1], t[2], 1.0,
    ]
    return m

def transform_point(m, p):
    x,y,z = p
    return [
        m[0]*x + m[4]*y + m[8]*z + m[12],
        m[1]*x + m[5]*y + m[9]*z + m[13],
        m[2]*x + m[6]*y + m[10]*z + m[14],
    ]

def scene_bounds(js):
    lo = [1e30]*3
    hi = [-1e30]*3
    nodes = js.get('nodes', [])
    meshes = js.get('meshes', [])
    accessors = js.get('accessors', [])

    def walk(idx, parent):
        nonlocal lo, hi
        node = nodes[idx]
        world = mat_mul(parent, trs_matrix(node))
        if 'mesh' in node:
            for prim in meshes[node['mesh']].get('primitives', []):
                ai = prim['attributes'].get('POSITION')
                if ai is None:
                    continue
                acc = accessors[ai]
                mn = acc.get('min'); mx = acc.get('max')
                if not mn or not mx:
                    continue
                for cx in (mn[0], mx[0]):
                    for cy in (mn[1], mx[1]):
                        for cz in (mn[2], mx[2]):
                            p = transform_point(world, [cx, cy, cz])
                            for k in range(3):
                                lo[k] = min(lo[k], p[k]); hi[k] = max(hi[k], p[k])
        for ch in node.get('children', []):
            walk(ch, world)

    ident = [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]
    for si in js.get('scenes', [{}])[js.get('scene', 0)].get('nodes', []):
        walk(si, ident)
    if lo[0] > 1e29:
        return None
    return lo, hi

def main(root):
    out = []
    for d in sorted(os.listdir(root)):
        p = os.path.join(root, d)
        if not os.path.isdir(p):
            continue
        files = []
        for ext in ('*.gltf', '*.glb'):
            files += glob.glob(os.path.join(p, '**', ext), recursive=True)
        if not files:
            out.append({'uid': d, 'error': 'no gltf'})
            continue
        # prefer the largest file (main scene)
        files.sort(key=lambda f: -os.path.getsize(f))
        f = files[0]
        try:
            js = load_gltf(f)
            b = scene_bounds(js)
            if not b:
                out.append({'uid': d, 'error': 'no bounds', 'file': os.path.basename(f)})
                continue
            lo, hi = b
            size = [hi[i]-lo[i] for i in range(3)]
            out.append({'uid': d, 'file': os.path.basename(f),
                        'w': round(size[0], 3), 'h': round(size[1], 3), 'd': round(size[2], 3),
                        'min_y': round(lo[1], 3),
                        'meshes': len(js.get('meshes', [])), 'nodes': len(js.get('nodes', []))})
        except Exception as e:
            out.append({'uid': d, 'error': repr(e)[:120]})
    return out

if __name__ == '__main__':
    res = main(sys.argv[1])
    print(json.dumps(res, indent=1))
