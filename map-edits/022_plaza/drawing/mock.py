"""mock.py: shapes for drawings on top of the live map (nothing of this is in the game). Triangles like the parts of the map in triangles.py."""
import sys, struct, json, math
import numpy as np, rbx, shapely, shapely.affinity as aff
from shapely.geometry import Polygon, Point, LineString, box as rect
from shapely.ops import unary_union
import mapbox_earcut as earcut
from triangles import solid, CACHE, box, flat, ball, BOX, W, CYL, BALL
opaque, glass, texts = [], [], []
lights = []
def rgb(c): return np.array(c, np.float32) / 255
def put(T, C, glow=0, tr=0, N=None):
    T = np.asarray(T, np.float32)
    N = flat(T) if N is None else np.asarray(N, np.float32)
    C = np.broadcast_to(np.asarray(C, np.float32), T.shape)
    (glass if tr > 0.05 else opaque).append((T, N, C.astype(np.float32), np.full(len(T), 1 - tr if tr > 0.05 else glow, np.float32)))
def rot(yaw=0, pitch=0, roll=0):
    cy, sy, cx, sx, cz, sz = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]); X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]); Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z
class At:
    """a place to build at: everything in here is turned and moved together"""
    now = (np.eye(3), np.zeros(3))
    def __init__(s, x=0, y=0, z=0, yaw=0, size=1): s.r, s.p = rot(yaw)*size, np.array([x, y, z], float)
    def __enter__(s):
        s.old = At.now; R, P = At.now; At.now = (R @ s.r, R @ s.p + P); return s
    def __exit__(s, *a): At.now = s.old
def go(T): R, P = At.now; return np.asarray(T, np.float64) @ R.T + P
def B(x, y, z, sx, sy, sz, c, yaw=0, pitch=0, roll=0, glow=0, tr=0):
    put(go(BOX * np.array([sx, sy, sz]) @ rot(yaw, pitch, roll).T + np.array([x, y, z])), rgb(c), glow, tr)
def BB(x0, x1, y0, y1, z0, z1, c, **k): B((x0+x1)/2, (y0+y1)/2, (z0+z1)/2, x1-x0, y1-y0, z1-z0, c, **k)
def WEDGE(x, y, z, sx, sy, sz, c, yaw=0, pitch=0, roll=0): put(go(W * np.array([sx, sy, sz]) @ rot(yaw, pitch, roll).T + np.array([x, y, z])), rgb(c))
def CONE(x, y0, z, r0, r1, h, c, n=20, glow=0, tr=0, turn=0):
    a = np.linspace(0, 2*np.pi, n+1) + turn; f = []
    for i in range(n):
        p = [(math.cos(a[i+k]), math.sin(a[i+k])) for k in (0, 1)]
        A, B_ = [r0*p[0][0], 0, r0*p[0][1]], [r0*p[1][0], 0, r0*p[1][1]]; D, E = [r1*p[0][0], h, r1*p[0][1]], [r1*p[1][0], h, r1*p[1][1]]
        if r0 > 0: f += [[A, E, B_]]
        if r1 > 0: f += [[A, D, E]]
        if r0 <= 0: f += [[[0, 0, 0], D, E]]
        if r1 > 0: f.append([[0, h, 0], E, D])
        if r1 <= 0: f += [[A, [0, h, 0], B_]]
    put(go(np.array(f) + np.array([x, y0, z])), rgb(c), glow, tr)
def CY(x, y0, z, r, h, c, **k): CONE(x, y0, z, r, r, h, c, **k)
def BALLS(x, y, z, sx, sy, sz, c, glow=0, tr=0, yaw=0):
    T = BALL * np.array([sx, sy, sz]) @ rot(yaw).T; N = BALL / np.array([sx, sy, sz]); N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9) @ rot(yaw).T
    put(go(T + np.array([x, y, z])), rgb(c), glow, tr, N @ At.now[0].T)
FINE = ball(24, 14)
def DOME(x, y, z, r, h, c, n=24, m=7, glow=0, ribs=None):
    f, q = [], lambda i, j: [r*math.cos(j*math.pi/2/m)*math.cos(2*math.pi*i/n), h*math.sin(j*math.pi/2/m), r*math.cos(j*math.pi/2/m)*math.sin(2*math.pi*i/n)]
    col = []
    for i in range(n):
        for j in range(m):
            f += [[q(i, j), q(i, j+1), q(i+1, j+1)], [q(i, j), q(i+1, j+1), q(i+1, j)]]
            k = rgb(ribs if ribs is not None and i % 3 == 0 else c); col += [[k]*3]*2
    put(go(np.array(f) + np.array([x, y, z])), np.array(col), glow)
def ROD(p, q, r, c, glow=0, tr=0):
    p, q = np.array(p, float), np.array(q, float); d = q-p; l = np.linalg.norm(d); d /= max(l, 1e-9)
    u = np.cross(d, [0, 1, 0]) if abs(d[1]) < .95 else np.cross(d, [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(d, u); M = np.stack([d, u, v], 1)
    T = (CYL if r > .25 else BOX) * np.array([l, 2*r, 2*r]) @ M.T + (p+q)/2; put(go(T), rgb(c), glow, tr)
def polys(g): return [] if g.is_empty else [g] if g.geom_type == 'Polygon' else [p for x in g.geoms for p in polys(x)] if hasattr(g, 'geoms') else []
def SLAB(g, y0, y1, c, glow=0, tr=0, both=False):
    """a flat shape (x, z) as a plate from y0 to y1"""
    for p in polys(g):
        rings = [np.array(r.coords)[:-1] for r in [p.exterior, *p.interiors]]
        V = np.concatenate(rings).astype(np.float64); ends = np.cumsum([len(r) for r in rings]).astype(np.uint32)
        I = earcut.triangulate_float64(V, ends).reshape(-1, 3)
        top = np.stack([V[I][:, :, 0], np.full(I.shape, y1), V[I][:, :, 1]], 2)
        n = np.cross(top[:, 1]-top[:, 0], top[:, 2]-top[:, 0]); top[n[:, 1] < 0] = top[n[:, 1] < 0][:, ::-1]
        f = [top]
        if both: low = top[:, ::-1].copy(); low[:, :, 1] = y0; f.append(low)
        if y1-y0 > .02:
            for r in rings:
                s = np.roll(r, -1, 0); q = np.empty((len(r)*2, 3, 3))
                q[0::2] = np.stack([np.c_[r[:, 0], np.full(len(r), y0), r[:, 1]], np.c_[r[:, 0], np.full(len(r), y1), r[:, 1]], np.c_[s[:, 0], np.full(len(r), y1), s[:, 1]]], 1)
                q[1::2] = np.stack([np.c_[r[:, 0], np.full(len(r), y0), r[:, 1]], np.c_[s[:, 0], np.full(len(r), y1), s[:, 1]], np.c_[s[:, 0], np.full(len(r), y0), s[:, 1]]], 1)
                f.append(q)
        put(go(np.concatenate(f)), rgb(c), glow, tr)
def FACE(g, z0, z1, c, glow=0, tr=0):
    """a shape that stands upright (x, y), as thick as z0 to z1"""
    for p in polys(g):
        n0 = len(opaque), len(glass); old = At.now
        # plate in (x, y) -> stand it up: (x, h, y) -> (x, y, z)
        R, P = old; M = np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0]], float); At.now = (R @ M, P)
        SLAB(p, z0, z1, c, glow, tr, True); At.now = old
def arch(x, y0, w, h, n=14):
    """doors and windows with a round top: middle x, from y0, w wide, h high"""
    r = w/2; pts = [(x-r, y0), (x+r, y0)] + [(x+r*math.cos(t), y0+h-r+r*math.sin(t)) for t in np.linspace(0, math.pi, n)]
    return Polygon(pts)
def SIGN(x, y, z, w, h, lines, face='N', d=.2, bg=None):
    """lines: [(text, color, background or None)]. face: which way it looks (N S E W or U for lying on the floor)"""
    yaw = {'N': 0, 'S': math.pi, 'E': -math.pi/2, 'W': math.pi/2, 'U': 0}[face] if isinstance(face, str) else face
    R, P = At.now; M = R @ rot(yaw) if face != 'U' else R; p = R @ np.array([x, y, z]) + P
    if bg is not None and face != 'U': B(x, y, z, w, h, d, bg, yaw=yaw)
    texts.append({'m': [float(v) for v in M.reshape(-1)], 'p': [float(v) for v in p], 's': [w, h, d] if face != 'U' else [w, d, h], 'f': 5 if face != 'U' else 1,
        'l': [{'t': t, 'c': [v/255 for v in c], 'b': [v/255 for v in (b or (0, 0, 0))], 'bt': 0 if b else 1, 'tt': 0} for t, c, b in lines]})
def save(out):
    n = {}
    for name, l in (('solid', opaque), ('glass', glass)):
        if not l: open(out+'.'+name, 'wb').write(b''); n[name] = 0; continue
        T, N, C, G = (np.concatenate([a[i] for a in l]) for i in range(4))
        with open(out+'.'+name, 'wb') as f:
            f.write(T.astype('<f4').tobytes()); f.write(N.astype('<f4').tobytes()); f.write((np.clip(C, 0, 1)*255).astype(np.uint8).tobytes()); f.write(np.repeat((G*255).astype(np.uint8), 3).tobytes())
        n[name] = len(T)
    json.dump({'solid': n['solid'], 'glass': n['glass'], 'texts': texts, 'lights': lights}, open(out+'.json', 'w')); return n
