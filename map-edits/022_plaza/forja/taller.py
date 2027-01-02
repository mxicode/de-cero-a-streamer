"""taller: the tools for the shapes of the plaza, on top of the forge of the horse track (../../018_horse_track/forge.py).
   A Cosa is a Solid that also says how it stands in the game: material, whether one bumps into it, whether it throws a shadow."""
import os, sys, math, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
for d in ('019_arrancones', '018_horse_track', '017_horse'): sys.path.insert(0, os.path.join(HERE, '..', '..', d))
sys.path.insert(0, HERE)
from forge import *
import manifold3d as mf, shapely
from shapely.geometry import Polygon, Point, LineString, MultiPolygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union, polygonize
from medidas import polys, ORIGIN
M = mf.Manifold
class Cosa(Solid):
    """solid: '' = one walks through it, 'Box' | 'Hull' | 'Precise' = the shape one bumps into. fine = it never gets simpler in the distance.
    join = False: its bodies only get put side by side (fundir.py), which is less work for the phone when many thin things cross each other"""
    def __init__(o, name, material='SmoothPlastic', paint=False, smooth=32, solid='', shadow=True, fine=False, clear=0., shine=0., join=True):
        super().__init__(name, paint, smooth, material); o.solid, o.shadow, o.fine, o.clear, o.shine, o.join = solid, shadow, fine, clear, shine, join
def c3(*c): return np.array(c, float)/255
def up(poly, y0, y1):
    """an outline of the map (x, z), holes and all, standing from y0 to y1. -> list of bodies"""
    out = []
    for q in polys(poly):
        q = orient(q, 1.)
        m = mf.CrossSection([np.array(r.coords[:-1], 'f8') for r in (q.exterior, *q.interiors)]).extrude(y1-y0)   # (x, z, height)
        out.append(m.transform(np.array([[1, 0, 0, 0], [0, 0, 1, y0], [0, 1, 0, 0]], 'f8')))
    return out
def front(poly, z0, z1):
    """an outline (x, y) as a plate that stands between z0 and z1"""
    out = []
    for q in polys(poly):
        q = orient(q, 1.); out.append(mf.CrossSection([np.array(r.coords[:-1], 'f8') for r in (q.exterior, *q.interiors)]).extrude(z1-z0).translate((0, 0, z0)))
    return out
def lathe(rows, n=12, at=(0, 0, 0), turn=0.):
    """something turned on a lathe: rows = (radius, height) from below to above"""
    p = [(r, y) for r, y in rows]; q = [(0, p[0][1])]+p+[(0, p[-1][1])]; q = [a for i, a in enumerate(q) if i == 0 or abs(a[0]-q[i-1][0])+abs(a[1]-q[i-1][1]) > 1e-6]
    return M.revolve(mf.CrossSection([np.array(q, 'f8')]), n).rotate((-90, 0, 0)).rotate((0, turn, 0)).translate(tuple(map(float, at)))
def ball(x, y, z, sx, sy=None, sz=None, n=8):
    """sizes across"""
    sy, sz = sx if sy is None else sy, sx if sz is None else sz; return M.sphere(.5, n).scale((sx, sy, sz)).translate((x, y, z))
def bar(a, b, r, n=6, r2=None): return rod(a, b, r, n, r2)
def beam(a, b, w, h):
    """a straight bar with a flat section from a to b: w wide (level), h high"""
    a, b = np.asarray(a, float), np.asarray(b, float); d = (b-a)/np.linalg.norm(b-a); s = np.cross(d, (0, 1, 0)); s = s/np.linalg.norm(s) if np.linalg.norm(s) > 1e-6 else np.array([1., 0, 0]); u = np.cross(s, d)
    return M.hull_points(np.array([e+s*i*w/2+u*j*h/2 for e in (a, b) for i in (-1, 1) for j in (-1, 1)], 'f8'))
def arc(x, y, w, h, n=10):
    """outline of a door or window with a round top: middle of its foot (x, y), width, whole height"""
    r = w/2; return Polygon([(x-r, y), (x+r, y)]+[(x+r*math.cos(t), y+h-r+r*math.sin(t)) for t in np.linspace(0, math.pi, n+1)])
def disk(x, y, r, n=24): return Polygon([(x+r*math.cos(2*math.pi*i/n), y+r*math.sin(2*math.pi*i/n)) for i in range(n)])
def box2(x0, y0, x1, y1): return shapely.box(x0, y0, x1, y1)
def turned(m, q): return m.rotate((0, 90*q, 0))
def moved(list_, at=(0, 0, 0), yaw=0., size=1.):
    """the same bodies somewhere else: turned around y by `yaw` degrees"""
    return [m.scale((size, size, size)).rotate((0, yaw, 0)).translate(tuple(map(float, at))) for m in list_]
def put_in(s, bodies, color):
    for m in (bodies if isinstance(bodies, (list, tuple)) else [bodies]): s.add(m, color)
    return s
# ------------------------------------------------------------- a floor out of many colors, all of it on one level
def mosaic(outline, layers, y0, y1, snap=.01):
    """layers = [(outline, color)], the later ones on top. One closed body whose upper side shows the colors, without gaps and without one
    plate lying on another: nothing flickers in the distance"""
    P0 = [MultiPolygon(polys(shapely.set_precision(g, snap))) for g in [outline]+[g for g, c in layers]]
    lines = shapely.unary_union(np.array([g.boundary for g in P0], dtype=object), grid_size=snap)
    nodes = {}
    for l in getattr(lines, 'geoms', [lines]):
        for p in l.coords: nodes[(round(p[0], 4), round(p[1], 4))] = 1
    cells = {}; tree = P0; shapely.prepare(np.array(P0, dtype=object))
    for f in polygonize(lines):
        if f.area < 1e-5: continue
        p = f.representative_point()
        if not tree[0].contains(p): continue
        k = max((i for i, g in enumerate(tree) if i and g.contains(p)), default=None)
        if k is None: raise ValueError('a hole in the floor at %.1f %.1f' % (p.x, p.y))
        cells.setdefault(tuple(np.round(layers[k-1][1], 4)), []).append(f)
    N = np.array(list(nodes)); grid = {}
    for i, (x, z) in enumerate(N): grid.setdefault((int(x//8), int(z//8)), []).append(i)
    def whole(r): # the nodes of the neighbours on its edges: both sides use the same corners
        out = []; c = list(r.coords)
        for a, b in zip(c, c[1:]):
            a, b = np.array(a[:2]), np.array(b[:2]); L = np.linalg.norm(b-a); out.append(tuple(np.round(a, 4)))
            if L < 1e-6: continue
            d = (b-a)/L; near = []
            for gx in range(int(min(a[0], b[0])//8), int(max(a[0], b[0])//8)+1):
                for gz in range(int(min(a[1], b[1])//8), int(max(a[1], b[1])//8)+1): near += grid.get((gx, gz), [])
            if not near: continue
            q = N[near]-a; t = q@d; off = np.abs(q[:, 0]*d[1]-q[:, 1]*d[0]); s = (off < 2e-3) & (t > 1e-3) & (t < L-1e-3)
            out += [tuple(np.round(a+q[i], 4)) for i in np.argsort(t) if s[i]]
        return [p for i, p in enumerate(out) if i == 0 or p != out[i-1]]
    P, at, F, CI, pal = [], {}, [], [], []
    def v(x, z, y):
        k = (round(x, 3), round(z, 3), y)
        if k not in at: at[k] = len(P); P.append((k[0], y, k[1]))
        return at[k]
    def lay(q, y, color, down=False):
        q = Polygon(whole(q.exterior), [whole(r) for r in q.interiors])
        for t in shapely.constrained_delaunay_triangles(q).geoms:
            a, b, c = t.exterior.coords[:3]; cross = (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
            if (cross > 0) != down: b, c = c, b           # (x, z): seen from above the map runs the other way round
            F.append([v(a[0], a[1], y), v(b[0], b[1], y), v(c[0], c[1], y)]); CI.append(color)
    for c, fs in cells.items():
        pal.append(c)
        for q in polys(unary_union(fs)): lay(q, y1, len(pal)-1)
    for q in polys(P0[0]):
        lay(q, y0, 0, True)
        for r in (q.exterior, *q.interiors):
            w = whole(r); ccw = sum((b[0]-a[0])*(b[1]+a[1]) for a, b in zip(w, w[1:]+w[:1])) < 0; w = w if ccw else w[::-1]
            if r is not q.exterior: w = w[::-1]
            for a, b in zip(w, w[1:]+w[:1]):
                if a == b: continue
                A, B, C_, D = v(a[0], a[1], y0), v(b[0], b[1], y0), v(b[0], b[1], y1), v(a[0], a[1], y1); F += [[A, B, C_], [A, C_, D]]; CI += [0, 0]
    return np.array(P, float), np.array(F), np.array(pal), np.array(CI)
def closed(P, F):
    """every edge belongs to exactly two triangles that run against each other"""
    e = {}
    for a, b, c in F:
        for p, q in ((a, b), (b, c), (c, a)): e[(p, q)] = e.get((p, q), 0)+1
    return sum(1 for (p, q), n in e.items() if n != 1 or e.get((q, p), 0) != 1)
def volume(P, F): T = P[F]; return float(np.einsum('ij,ij->i', T[:, 0], np.cross(T[:, 1], T[:, 2])).sum()/6)
def add_colored(s, P, F, pal, CI): s.bodies.append(dict(P=P, F=F, C=np.asarray(pal, float), ci=CI)); return s
