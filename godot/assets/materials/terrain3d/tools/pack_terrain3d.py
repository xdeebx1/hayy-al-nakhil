#!/usr/bin/env python3
"""Rebuild Terrain3D channel-packed DDS from a folder of texture sets.

Usage: pack_terrain3d.py SRC_DIR OUT_DIR [--size 1024]
SRC_DIR holds one sub-folder per set, each with <Set>_Color.jpg (or _Diffuse),
<Set>_NormalDX.jpg (or _nor_gl), <Set>_Roughness.jpg (or _Rough) and
<Set>_Displacement.jpg (or _Disp). Output is <Set>_albedo_height.dds and
<Set>_normal_rough.dds, BC3/DXT5 with mipmaps, via ImageMagick.
"""
import argparse, os, subprocess
import numpy as np
from PIL import Image


def find(d, suffixes):
    for f in sorted(os.listdir(d)):
        for s in suffixes:
            if f.endswith(s):
                return os.path.join(d, f)
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src'); ap.add_argument('out'); ap.add_argument('--size', type=int, default=1024)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for s in sorted(os.listdir(a.src)):
        d = os.path.join(a.src, s)
        if not os.path.isdir(d):
            continue
        c = find(d, ['_Color.jpg', '_Diffuse.jpg'])
        n = find(d, ['_NormalDX.jpg', '_nor_gl.jpg'])
        r = find(d, ['_Roughness.jpg', '_Rough.jpg'])
        h = find(d, ['_Displacement.jpg', '_Disp.jpg'])
        if not all([c, n, r, h]):
            print('skip', s); continue
        load = lambda p, m='RGB': np.asarray(Image.open(p).convert(m).resize((a.size, a.size), Image.LANCZOS), np.uint8)
        pa = os.path.join(a.out, s + '_albedo_height.png')
        pn = os.path.join(a.out, s + '_normal_rough.png')
        Image.fromarray(np.dstack([load(c), load(h, 'L')]), 'RGBA').save(pa)
        Image.fromarray(np.dstack([load(n), load(r, 'L')]), 'RGBA').save(pn)
        for p in (pa, pn):
            subprocess.run(['convert', p, '-define', 'dds:compression=dxt5',
                            '-define', 'dds:mipmaps=10', p.replace('.png', '.dds')], check=True)
            os.remove(p)
        print('packed', s)


if __name__ == '__main__':
    main()
