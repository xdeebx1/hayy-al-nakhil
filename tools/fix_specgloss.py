#!/usr/bin/env python3
"""Convert glTF packages that REQUIRE KHR_materials_pbrSpecularGlossiness into
metallic-roughness so Godot will import them.

Why: Godot refuses any glTF whose extensionsRequired lists an extension it does not
implement. KHR_materials_pbrSpecularGlossiness is one of those. The fix is to drop
the requirement and rewrite the materials as pbrMetallicRoughness, which is what
`gltf-transform metalrough` does.

Two hard lessons baked in here:
  * Every model must be converted into its OWN output directory. gltf-transform
    writes a file called scene.bin; converting two models into the same folder
    overwrites the first one's buffer and the result fails with
    "byteLength < buffer_data.size()".
  * Never edit the downloaded package. Work on a copy, always.

Usage:
  python3 tools/fix_specgloss.py scan   <archive> [<archive> ...]   # report only
  python3 tools/fix_specgloss.py fix    <archive> <outdir>          # convert
"""
import json, os, subprocess, sys, tempfile, zipfile, glob, shutil

GT = os.environ.get('GLTF_TRANSFORM', '/tmp/gt/node_modules/.bin/gltf-transform')
EXT = 'KHR_materials_pbrSpecularGlossiness'


def gltf_members(archive):
    """Yield (member_name, bytes) for every .gltf/.glb inside a zip archive."""
    with zipfile.ZipFile(archive) as z:
        for n in z.namelist():
            if n.lower().endswith(('.gltf', '.glb')):
                yield n, z.read(n)


def requirements(data, name):
    if name.lower().endswith('.glb'):
        import struct
        magic, ver, length = struct.unpack('<III', data[:12])
        off, js = 12, None
        while off < length:
            clen, ctype = struct.unpack('<II', data[off:off+8])
            if ctype == 0x4E4F534A:
                js = json.loads(data[off+8:off+8+clen].decode('utf-8'))
                break
            off += 8 + clen
        return js or {}
    return json.loads(data.decode('utf-8'))


def scan(archives):
    for a in archives:
        try:
            for n, data in gltf_members(a):
                js = requirements(data, n)
                req = js.get('extensionsRequired') or []
                if EXT in req:
                    print('NEEDS_CONVERSION', os.path.basename(a), n,
                          'meshes', len(js.get('meshes', [])),
                          'materials', len(js.get('materials', [])))
                    break
            else:
                print('OK', os.path.basename(a))
        except Exception as e:
            print('ERROR', os.path.basename(a), type(e).__name__, e)


def fix(archive, outdir):
    os.makedirs(outdir, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(archive) as z:
            z.extractall(tmp)
        src = glob.glob(tmp + '/**/*.gltf', recursive=True) + glob.glob(tmp + '/**/*.glb', recursive=True)
        if not src:
            print('NO_GLTF', archive)
            return 1
        dst = os.path.join(outdir, 'scene_mr.gltf')
        r = subprocess.run([GT, 'metalrough', src[0], dst], capture_output=True, text=True)
        if r.returncode != 0:
            print('CONVERT_FAIL', archive, r.stderr[-300:])
            return 1
        js = json.load(open(dst))
        print('CONVERTED', os.path.basename(archive),
              '| required', js.get('extensionsRequired'),
              '| meshes', len(js.get('meshes', [])),
              '| materials', len(js.get('materials', [])),
              '->', dst)
        return 0


if __name__ == '__main__':
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    cmd = sys.argv[1]
    if cmd == 'scan':
        scan(sys.argv[2:])
    elif cmd == 'fix':
        sys.exit(fix(sys.argv[2], sys.argv[3]))
    else:
        print(__doc__)
        sys.exit(2)
