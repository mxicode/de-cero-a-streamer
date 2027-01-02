"""world.py: the live map around the plaza, without what would go away. WORLD(cut, move) fills mock's lists; also hands out copies of things of the map"""
from mock import *
WANT = {'Name','Position','Size','CFrame','size','Color3uint8','Material','Transparency','shape','SolidMeshHolder','InitialSize','UsePartColor','Text','TextColor3','BackgroundColor3','BackgroundTransparency','Face','Enabled','Visible','TextTransparency','Range','Brightness','Color','Tags','AttributesSerialize'}
import os
NIGHT = os.environ.get('NIGHT') == '1' # (the windows of the church shine at night)
KINDS = ('Part','WedgePart','MeshPart','PartOperation','Seat','VehicleSeat','TrussPart','CornerWedgePart','SpawnLocation')
def load(path): return rbx.Place(path, WANT)
def tri(P, r):
    """-> triangles, normals, colors of one part, in the world"""
    q = P.props[r]; c = P.cls[r]; R, pos = q['CFrame']; size = np.array(q['size'], np.float64); col = np.array(q['Color3uint8'], np.float32)/255
    T = N = C = None
    if c == 'PartOperation':
        k = q['SolidMeshHolder']
        if k not in CACHE:
            try: CACHE[k] = solid(P.sstr[k])
            except Exception: CACHE[k] = None
        if CACHE[k]:
            T, N, C = CACHE[k]; sc = size/np.maximum(np.array(q['InitialSize'], np.float64), 1e-6)
            T = T*sc; N = N/np.maximum(sc, 1e-6); N = N/np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
            if q.get('UsePartColor'): C = np.broadcast_to(col, C.shape)
    if T is None:
        sh = q.get('shape', 1); T = (CYL if sh == 2 else BALL if sh == 0 else BOX) if c == 'Part' else W if c == 'WedgePart' else BOX
        T = T*size; N = flat(T); C = np.broadcast_to(col, T.shape)
    return T @ R.T + pos, N @ R.T, C, (1. if q.get('Material') == 288 or (NIGHT and q.get('Name') == b'Vitrales') else 0.), q.get('Transparency', 0)
def labels(P, r):
    q = P.props[r]; R, pos = q['CFrame']; out = []
    for k in P.kids[r]:
        if P.cls[k] == 'SurfaceGui' and P.props[k].get('Enabled', True):
            l_ = []
            for l in P.below(k):
                if P.cls[l] == 'TextLabel' and P.props[l].get('Visible', True):
                    a = P.props[l]; l_.append({'t': a['Text'].decode(errors='replace'), 'c': [float(x) for x in a['TextColor3']], 'b': [float(x) for x in a['BackgroundColor3']], 'bt': a['BackgroundTransparency'], 'tt': a.get('TextTransparency', 0),
                        'r': [float(a[k][i]) for k in ('Position', 'Size') for i in (0, 1)] if 'Position' in a and 'Size' in a else [0., 0., 1., 1.]})
            if l_: out.append({'m': R, 'p': pos, 's': [float(x) for x in q['size']], 'f': int(P.props[k].get('Face', 5)), 'l': l_})
    return out
def extent(P, r):
    q = P.props[r]; R, pos = q['CFrame']; h = np.abs(R) @ np.array(q['size'], np.float64) / 2; return pos-h, pos+h
def add(T, N, C, glow, tr):
    (glass if tr > .05 else opaque).append((T.astype(np.float32), N.astype(np.float32), np.broadcast_to(C, T.shape).astype(np.float32), np.full(len(T), 1-tr if tr > .05 else glow, np.float32)))
class Thing:
    """a model of the map to put down elsewhere: its triangles around the middle of its foot"""
    def __init__(s, P, r, foot=None, yaw=0):
        s.p, s.t = [], []
        parts = [x for x in [r, *P.below(r)] if P.cls[x] in KINDS]
        lo = np.min([extent(P, x)[0] for x in parts], 0); hi = np.max([extent(P, x)[1] for x in parts], 0)
        o = np.array([(lo[0]+hi[0])/2, lo[1], (lo[2]+hi[2])/2]) if foot is None else np.array(foot, float); s.size = hi-lo; R = rot(yaw)
        for x in parts:
            T, N, C, g, tr = tri(P, x)
            if tr <= .97: s.p.append(((T-o) @ R.T, N @ R.T, C, g, tr))
            for l in labels(P, x): s.t.append({**l, 'm': R @ l['m'], 'p': R @ (l['p']-o)})
    def put(s, x, y, z, yaw=0, size=1):
        R, P = At.now; M = R @ rot(yaw); o = R @ np.array([x, y, z], float) + P
        for T, N, C, g, tr in s.p: add(T*size @ M.T + o, N @ M.T, C, g, tr)
        for l in s.t: texts.append({'m': [float(v) for v in (M @ l['m']).reshape(-1)], 'p': [float(v) for v in M @ l['p'] * size + o], 's': [v*size for v in l['s']], 'f': l['f'], 'l': l['l']})
def WORLD(P, X0, X1, Z0, Z1, cut, terrain=None, sand=None):
    ws = next(r for r, c in P.cls.items() if c == 'Workspace'); n = gone = 0
    for r in P.below(ws): # the lamps, for the night
        if P.cls[r] not in ('PointLight', 'SpotLight', 'SurfaceLight') or not P.props[r].get('Enabled', True): continue
        p = P.parent.get(r)
        if p is None or 'CFrame' not in P.props[p]: continue
        q, at = P.props[r], P.props[p]['CFrame'][1]
        if X0-60 < at[0] < X1+60 and Z0-60 < at[2] < Z1+60: lights.append([*map(float, at), float(q['Range']), *[float(x)*float(q['Brightness']) for x in q['Color']]])
    for r in P.below(ws):
        if P.cls[r] not in KINDS: continue
        lo, hi = extent(P, r)
        if hi[0] < X0 or lo[0] > X1 or hi[2] < Z0 or lo[2] > Z1: continue
        if cut(P.path(r), lo, hi): gone += 1; continue
        T, N, C, g, tr = tri(P, r)
        for l in labels(P, r): texts.append({'m': [float(v) for v in l['m'].reshape(-1)], 'p': [float(v) for v in l['p']], 's': l['s'], 'f': l['f'], 'l': l['l']})
        if tr <= .97: add(T, N, C, g, tr); n += 1
    if terrain is not None:
        a = np.loadtxt(terrain, dtype=np.float32, ndmin=2); H = {}
        for x, z, y, cr, cg, cb in a:
            x, z = int(x), int(z)
            if not (X0-4 <= x < X1+4 and Z0-4 <= z < Z1+4): continue
            v = (float(y), (cr, cg, cb)); v = sand(x, z, *v) if sand else v
            if v: H[(x, z)] = v
        T, C = [], []
        def corner(x, z):
            v = [H[k][0] for k in ((x-4, z-4), (x, z-4), (x-4, z), (x, z)) if k in H]; return sum(v)/len(v)
        for (x, z), (y, c) in H.items():
            h = {(i, j): corner(x+4*i, z+4*j) for i in (0, 1) for j in (0, 1)}
            T += [[[x, h[0,0], z], [x, h[0,1], z+4], [x+4, h[1,1], z+4]], [[x, h[0,0], z], [x+4, h[1,1], z+4], [x+4, h[1,0], z]]]; C += [c]*2
            # where nothing is beside it: down to the ground, or one could look through under it
            for (dx, dz), (p, q) in {(-4, 0): ((0,0),(0,1)), (4, 0): ((1,1),(1,0)), (0, -4): ((1,0),(0,0)), (0, 4): ((0,1),(1,1))}.items():
                if (x+dx, z+dz) not in H:
                    A, B_ = [x+4*p[0], h[p], z+4*p[1]], [x+4*q[0], h[q], z+4*q[1]]; A0, B0 = [A[0], -2, A[2]], [B_[0], -2, B_[2]]
                    T += [[A, B0, A0], [A, B_, B0]]; C += [c]*2
        T = np.array(T, np.float32); put(T, np.repeat(np.array(C, np.float32)[:, None, :], 3, 1)/255)
    return n, gone
