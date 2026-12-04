import struct, sys, collections, lz4.block, zstandard
data = open(sys.argv[1], 'rb').read()
assert data[:8] == b'<roblox!', 'not a binary place'
ver, ncls, ninst = struct.unpack_from('<Hii', data, 14)
print(f'header: format v{ver}, {ncls} classes, {ninst} instances')
pos = 32
def deinter(b, n, sz=4):
    return [int.from_bytes(bytes(b[j*n+i] for j in range(sz)), 'big') for i in range(n)]
def refs(b, n):
    out, acc = [], 0
    for x in deinter(b, n):
        acc += (x >> 1) ^ -(x & 1); out.append(acc)
    return out
classes, cls_of, names, parent, lod = {}, {}, {}, {}, {}
chunks = collections.Counter()
while True:
    name = data[pos:pos+4]; clen, ulen = struct.unpack_from('<II', data, pos+4); pos += 16
    raw = data[pos:pos+(clen or ulen)]; pos += clen or ulen
    if clen:
        raw = zstandard.ZstdDecompressor().decompress(raw, max_output_size=ulen) if raw[:4] == b'\x28\xb5\x2f\xfd' else lz4.block.decompress(raw, uncompressed_size=ulen)
    chunks[name.decode(errors='replace')] += 1
    if name == b'END\0': break
    if name == b'INST':
        cid, sl = struct.unpack_from('<II', raw, 0); cname = raw[8:8+sl].decode()
        n = struct.unpack_from('<I', raw, 9+sl)[0]
        rs = refs(raw[13+sl:13+sl+4*n], n); classes[cid] = (cname, rs)
        for r in rs: cls_of[r] = cname
    elif name == b'PROP':
        cid, sl = struct.unpack_from('<II', raw, 0); pname = raw[8:8+sl].decode(); t = raw[8+sl]; p = 9+sl
        rs = classes[cid][1]
        if pname == 'Name' and t == 1:
            for r in rs:
                l = struct.unpack_from('<I', raw, p)[0]; names[r] = raw[p+4:p+4+l].decode(errors='replace'); p += 4+l
        elif pname == 'LevelOfDetail' and t == 0x12:
            for r, v in zip(rs, deinter(raw[p:p+4*len(rs)], len(rs))): lod[r] = v
    elif name == b'PRNT':
        n = struct.unpack_from('<I', raw, 1)[0]
        for c, pr in zip(refs(raw[5:5+4*n], n), refs(raw[5+4*n:5+8*n], n)): parent[c] = pr
print('chunks:', dict(chunks))
print('instances parsed:', len(cls_of))
kids = collections.defaultdict(list)
for c, pr in parent.items(): kids[pr].append(c)
def child(p, nm): return [c for c in kids[p] if names.get(c) == nm]
def desc(r):
    out = []; st = list(kids[r])
    while st: x = st.pop(); out.append(x); st += kids[x]
    return out
ws = [r for r, c in cls_of.items() if c == 'Workspace']
print('Workspace instances:', len(ws))
w = ws[0]
print('workspace direct children:', len(kids[w]))
print('ZZ_ClaudeTest in workspace:', bool(child(w, 'ZZ_ClaudeTest')))
m = child(w, 'Map'); print('workspace.Map found:', len(m))
m = m[0]; print('Map class:', cls_of[m], '| direct children:', len(kids[m]), '| descendants:', len(desc(m)))
print('Map children:', sorted(f"{names.get(c)} ({cls_of[c]})" for c in kids[m]))
b = child(m, 'Border'); print('Map.Border found:', len(b))
b = b[0]; bd = desc(b); models = [x for x in bd if cls_of[x] == 'Model']
print('Border class:', cls_of[b], '| direct children:', len(kids[b]), '| descendants:', len(bd), '| models:', len(models))
print('Border models LevelOfDetail values (0=Automatic,1=StreamingMesh,2=Disabled):', dict(collections.Counter(lod.get(x) for x in models)))
