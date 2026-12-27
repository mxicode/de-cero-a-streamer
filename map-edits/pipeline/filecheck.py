"""File-level safety check: original (fresh download) vs edited place file.
Usage: python3 -I filecheck.py <original.rbxl> <edited.rbxl> [--terrain]
  --terrain: a terrain edit is planned (made with terrain.luau). Then the voxels must differ; every block is checked in
  game afterwards (TERRAIN lines of compare.luau). Without it, any terrain change stops the run.
Exits 1 if anything unsafe is found. Known, checked Lune (rbx_binary 3.0.1) behaviour is allowed:
  - Sound.RollOffMin/MaxDistance rewritten under legacy names (values verified in game).
  - Terrain.VoxelGridAssetContentMap (binary type 0x23) dropped: allowed ONLY while it is the
    known empty value below; otherwise terrain could depend on it.
"""
import struct, sys, hashlib, lz4.block, zstandard

KNOWN_DROPS = {('Sound', 'RollOffMaxDistance'), ('Sound', 'RollOffMinDistance'), ('Terrain', 'VoxelGridAssetContentMap')}
EMPTY_VGACM = bytes.fromhex('020000000000000000')
KNOWN_TYPES = set(range(0x01, 0x23))  # rbx_binary 3.0.1 knows type ids up to 0x22

def load(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'<roblox!', f'{path}: not a binary place'
    ninst = struct.unpack_from('<i', data, 20)[0]
    pos, classes, props = 32, {}, {}
    while True:
        name = data[pos:pos+4]; clen, ulen = struct.unpack_from('<II', data, pos+4); pos += 16
        raw = data[pos:pos+(clen or ulen)]; pos += clen or ulen
        if clen:
            raw = zstandard.ZstdDecompressor().decompress(raw, max_output_size=ulen) if raw[:4] == b'\x28\xb5\x2f\xfd' else lz4.block.decompress(raw, uncompressed_size=ulen)
        if name == b'END\0': break
        if name == b'INST':
            cid, sl = struct.unpack_from('<II', raw, 0); classes[cid] = raw[8:8+sl].decode()
        elif name == b'PROP':
            cid, sl = struct.unpack_from('<II', raw, 0)
            props[(classes[cid], raw[8:8+sl].decode())] = (raw[8+sl], raw[9+sl:])
    return ninst, props

def main(orig_path, edit_path, terrain_planned=False):
    ok = True
    def fail(msg):
        nonlocal ok; ok = False; print('FAIL', msg)
    n0, a = load(orig_path); n1, b = load(edit_path)
    print(f'instances: original {n0}, edited {n1} (delta {n1 - n0:+d})')
    unknown = sorted(k for k, (t, _) in a.items() if t not in KNOWN_TYPES)
    print('original properties with types unknown to the tool:', unknown or 'none')
    for k in unknown:
        if k not in KNOWN_DROPS: fail(f'{k} has unknown type 0x{a[k][0]:02x} and would be dropped')
    dropped = sorted(set(a) - set(b))
    print('properties missing in edited file:', dropped or 'none')
    for k in dropped:
        if k not in KNOWN_DROPS: fail(f'unexpected dropped property {k}')
    v = a.get(('Terrain', 'VoxelGridAssetContentMap'))
    if v is not None and v[1] != EMPTY_VGACM:
        fail(f'Terrain.VoxelGridAssetContentMap is not the known empty value ({v[1][:32].hex()}): terrain may depend on it')
    for k in [('Terrain', 'SmoothGrid'), ('Terrain', 'PhysicsGrid'), ('Terrain', 'MaterialColors')]:
        if k in a:
            same = a[k] == b.get(k)
            print(f'{k[1]} identical: {same}')
            if terrain_planned and k[1] != 'MaterialColors':
                if same and k[1] == 'SmoothGrid': fail('a terrain edit was planned, but the voxels are the same')
            elif not same: fail(f'{k} changed (only allowed for planned terrain edits)')
    added = sorted(set(b) - set(a))
    print('properties only in edited file:', added or 'none')
    print('RESULT:', 'OK' if ok else 'NOT SAFE - do not upload')
    return 0 if ok else 1

if __name__ == '__main__':
    sys.exit(main(sys.argv[1], sys.argv[2], '--terrain' in sys.argv[3:]))
