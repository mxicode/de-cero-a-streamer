#!/usr/bin/env python3
"""Puts the exact angles into a place file that a Lune script has edited.
Usage: python3 -I exact.py <edited.rbxl> <out.rbxl> <angles.txt>

Lune rounds every CFrame it sets to steps of 1/65536 (0.000015). For a position that is nothing, but a tilted part that was
only moved comes out turned by up to 0.000008, more than the 0.000001 the in-game check lets pass. So the edit script
writes down what it wanted: one line per CFrame that was rounded, 21 numbers (%.9g) with spaces between them: the 12 it
reads back after setting it, and the 9 of the rotation it should have (example: 014_wide_streets.luau). Nothing else in the
file changes; the result is read again to make sure.
"""
import struct, sys, lz4.block, zstandard
CFRAME, OPTIONAL = 0x10, 0x1e

def chunks(data):
    assert data[:8] == b'<roblox!', 'not a binary place'
    pos, out = 32, []
    while pos < len(data):
        name = data[pos:pos + 4]
        clen, ulen = struct.unpack_from('<II', data, pos + 4)
        size = clen or ulen
        raw = body = data[pos + 16:pos + 16 + size]
        if clen: raw = zstandard.ZstdDecompressor().decompress(body, max_output_size=ulen) if body[:4] == b'\x28\xb5\x2f\xfd' else lz4.block.decompress(body, uncompressed_size=ulen)
        out.append([name, raw, data[pos:pos + 16 + size]])
        pos += 16 + size
        if name == b'END\0': break
    return data[:32], out, data[pos:]

def floats(raw, at, n):
    """n numbers the way the format packs them: byte planes, highest first, the sign in the lowest bit"""
    planes = raw[at:at + 4 * n]
    out = []
    for i in range(n):
        v = planes[i] << 24 | planes[n + i] << 16 | planes[2 * n + i] << 8 | planes[3 * n + i]
        out.append(struct.unpack('<f', struct.pack('<I', v >> 1 | (v & 1) << 31))[0])
    return out

AXES = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (-1, 0, 0), (0, -1, 0), (0, 0, -1)]
def straight(number):
    """the 24 rotations that need no numbers: which way right and up point"""
    r, u = AXES[(number - 1) // 6], AXES[(number - 1) % 6]
    b = (r[1] * u[2] - r[2] * u[1], r[2] * u[0] - r[0] * u[2], r[0] * u[1] - r[1] * u[0])
    return tuple(float(v[k]) for k in range(3) for v in (r, u, b))

def frames(chunk_list):
    """every CFrame: index of the chunk, offset of the rotation (one byte, and 36 more if that is 0), 12 numbers"""
    count = {}
    for i, (kind, raw, _) in enumerate(chunk_list):
        if kind not in (b'INST', b'PROP'): continue
        cid, n = struct.unpack_from('<II', raw, 0)
        at = 8 + n
        if kind == b'INST': count[cid] = struct.unpack_from('<I', raw, at + 1)[0]; continue
        if raw[at] not in (CFRAME, OPTIONAL): continue
        at += 2 if raw[at] == OPTIONAL else 1
        m, spots = count[cid], []
        for _ in range(m):
            spots.append(at)
            at += 1 if raw[at] else 37
        xs, ys, zs = (floats(raw, at + 4 * m * j, m) for j in range(3))
        for k, spot in enumerate(spots):
            yield i, spot, (xs[k], ys[k], zs[k]) + (straight(raw[spot]) if raw[spot] else struct.unpack_from('<9f', raw, spot + 1))

def main(edited, output, angles):
    want = {}
    for l in open(angles):
        v = [struct.unpack('<f', struct.pack('<f', float(x)))[0] + 0.0 for x in l.split()]
        if v: want.setdefault(tuple(v[:12]), []).append(tuple(v[12:]))
    lines = sum(len(v) for v in want.values())
    head, b, tail = chunks(open(edited, 'rb').read())
    new, before = {}, list(frames(b))
    after = []
    for i, at, m in before:
        options = want.get(tuple(v + 0.0 for v in m))
        if options:
            new.setdefault(i, []).append((at, options.pop(0)))
            m = m[:3] + new[i][-1][1]
        after.append((i, m))
    left = [(k, m) for k, v in want.items() for m in v]
    for k, m in left[:10]: print('fits nothing in the file:', *('%.9g' % x for x in k), '->', *('%.9g' % x for x in m))
    data = [head]
    for i, c in enumerate(b):
        if i in new:
            raw = bytearray(c[1])
            for at, m in reversed(new[i]): raw[at:at + (1 if raw[at] else 37)] = b'\0' + struct.pack('<9f', *m)
            body = lz4.block.compress(bytes(raw), store_size=False)
            data.append(c[0] + struct.pack('<III', len(body), len(raw), 0) + body)
        else: data.append(c[2])
    data = b''.join(data) + tail
    # read it again: everything but those angles is as it was
    h2, c2, t2 = chunks(data)
    assert (h2, t2, len(c2)) == (head, tail, len(b))
    assert all(x[0] == y[0] and (i in new or x[1] == y[1]) for i, (x, y) in enumerate(zip(b, c2))), 'something else changed'
    assert [(i, m) for i, _, m in frames(c2)] == after, 'not what was wanted'
    print(f'{lines - len(left)} of {lines} angles put in, {len(before) - lines + len(left)} CFrames stay as they are; {len(data)} bytes')
    if left: sys.exit(1)
    open(output, 'wb').write(data)
main(*sys.argv[1:4])
