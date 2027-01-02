"""Reads a binary place: instances with the properties one asks for. Only for looking at things, never for writing a place."""
import struct, collections, lz4.block, zstandard
import numpy as np
def chunks(path):
    d = open(path, 'rb').read()
    assert d[:8] == b'<roblox!'
    p = 32
    while True:
        name = d[p:p+4].rstrip(b'\0'); cl, ul, _ = struct.unpack('<III', d[p+4:p+16]); p += 16
        raw = d[p:p+(cl or ul)]; p += cl or ul
        if cl: raw = zstandard.ZstdDecompressor().decompress(raw, max_output_size=ul) if raw[:4] == b'\x28\xb5\x2f\xfd' else lz4.block.decompress(raw, uncompressed_size=ul)
        if name == b'END': return
        yield name, raw
def inter(b, n, size=4):
    a = np.frombuffer(b[:n*size], np.uint8).reshape(size, n).T
    return a
def u32(b, n): return inter(b, n).copy().view('>u4').reshape(n).astype(np.uint32)
def zz(v): return (v >> 1).astype(np.int64) ^ -(v & 1).astype(np.int64)
def i32(b, n): return zz(u32(b, n))
def refs(b, n): return np.cumsum(i32(b, n))
def f32(b, n):
    v = u32(b, n); v = (v >> 1) | (v << 31)
    return v.astype(np.uint32).view(np.float32)
ROT = {}
def rotation(i):
    # id of an axis-aligned rotation (rbxl format): right and up as normal ids
    i -= 1
    V = [(1,0,0),(0,1,0),(0,0,1),(-1,0,0),(0,-1,0),(0,0,-1)]
    r, u = np.array(V[i//6]), np.array(V[i%6]); b = np.cross(r, u)
    return np.stack([r, u, b], 1).astype(np.float64)
class Place:
    def __init__(self, path, want):
        self.cls, self.n, self.props, self.sstr, self.parent = {}, {}, collections.defaultdict(dict), [], {}
        ids = {}
        for name, raw in chunks(path):
            if name == b'SSTR':
                n = struct.unpack('<I', raw[4:8])[0]; p = 8
                for _ in range(n):
                    p += 16; l = struct.unpack('<I', raw[p:p+4])[0]; p += 4; self.sstr.append(raw[p:p+l]); p += l
            elif name == b'INST':
                cid, l = struct.unpack('<II', raw[:8]); cn = raw[8:8+l].decode(); n = struct.unpack('<I', raw[9+l:13+l])[0]
                ids[cid] = (cn, refs(raw[13+l:], n))
                for r in ids[cid][1]: self.cls[int(r)] = cn
            elif name == b'PROP':
                cid, l = struct.unpack('<II', raw[:8]); pn = raw[8:8+l].decode()
                if pn not in want: continue
                cn, rs = ids[cid]; n = len(rs); t = raw[8+l]; b = raw[9+l:]
                if t == 1:
                    vals, p = [], 0
                    for _ in range(n): k = struct.unpack('<I', b[p:p+4])[0]; vals.append(b[p+4:p+4+k]); p += 4+k
                elif t == 2: vals = [x != 0 for x in b[:n]]
                elif t == 3: vals = i32(b, n).tolist()
                elif t == 4: vals = f32(b, n).tolist()
                elif t == 0x12: vals = u32(b, n).tolist()
                elif t == 0x13: vals = refs(b, n).tolist()
                elif t == 0xe: vals = np.stack([f32(b[4*n*k:], n) for k in range(3)], 1)
                elif t == 0x1a: vals = np.stack([np.frombuffer(b[n*k:n*(k+1)], np.uint8) for k in range(3)], 1)
                elif t == 0xc: vals = np.stack([f32(b[4*n*k:], n) for k in range(3)], 1)
                elif t == 0x7: vals = np.stack([f32(b, n), f32(b[4*n:], n), i32(b[8*n:], n), i32(b[12*n:], n)], 1)
                elif t == 0x10:
                    rot, p = [], 0
                    for _ in range(n):
                        k = b[p]; p += 1
                        if k: rot.append(rotation(k))
                        else: rot.append(np.frombuffer(b[p:p+36], '<f4').reshape(3, 3).astype(np.float64)); p += 36
                    pos = np.stack([f32(b[p+4*n*k:], n) for k in range(3)], 1)
                    vals = list(zip(rot, pos))
                elif t == 0x1c: vals = u32(b, n).tolist()
                elif t == 0x1b: vals = [0]*n
                else: continue
                for r, v in zip(rs, vals): self.props[int(r)][pn] = v
            elif name == b'PRNT':
                n = struct.unpack('<I', raw[1:5])[0]
                for c, q in zip(refs(raw[5:], n), refs(raw[5+4*n:], n)): self.parent[int(c)] = int(q)
        self.kids = collections.defaultdict(list)
        for c, q in self.parent.items(): self.kids[q].append(c)
    def name(self, r): return self.props[r].get('Name', b'').decode(errors='replace')
    def path(self, r):
        out = []
        while r in self.cls: out.append(self.name(r)); r = self.parent.get(r, -1)
        return '/'.join(reversed(out))
    def find(self, path):
        cur = -1
        for s in path.split('/'):
            cur = next(c for c in self.kids[cur] if self.name(c) == s)
        return cur
    def below(self, r):
        st = [r]
        while st:
            x = st.pop(); yield x; st += self.kids[x]
