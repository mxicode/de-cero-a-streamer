"""medidas: the measures of the plaza that several pieces share, in studs of the map (x east, z south). They are those of the drawing that
Eze said yes to (../drawing/parts.py). Shapes are made around ORIGIN, so that the numbers stay small; the edit puts them back there."""
import math, json, os
from shapely.geometry import Polygon, Point, LineString, MultiPolygon, box
from shapely.ops import unary_union
ORIGIN = (670., 0., 200.)
Y = .62                                                    # the floor of the plaza = the sidewalks around it
X0, X1, Z0, Z1 = 546, 800, 52, 352
AX = 670                                                   # the middle of the main walk and of the church
KX, KZ, RK = 670, 172, 35                                  # kiosko
FX, FZ, RF = 748, 172, 23                                  # fountain
TX, TZ = 592, 172                                          # the big old tree with the carts
CZ = 264                                                   # front of the church
DON, TOP, MERC, FLAG = (600, 99), (742, 99), (560, 220, 619, 338), (755, 288)
ATRIO = (AX-49, 224, AX+49, CZ+2)
def rect(x0, z0, x1, z1): return box(x0, z0, x1, z1)
def circle(x, z, r, n=64): return Point(x, z).buffer(r, quad_segs=n//4)
def line(*p, w=8, cap='flat'): return LineString(p).buffer(w/2, cap_style=cap)
def octo(x, z, r): return Polygon([(x+r*math.cos(math.pi/8+i*math.pi/4), z+r*math.sin(math.pi/8+i*math.pi/4)) for i in range(8)])
def ring(a, b): return a.difference(b)
def polys(g): return [g] if g.geom_type == 'Polygon' else [q for q in getattr(g, 'geoms', []) if q.geom_type == 'Polygon']
walk_ns, walk_we = rect(AX-15, 52, AX+15, 232), rect(X0, KZ-13, X1, KZ+13)
prom = ring(rect(X0, Z0, X1, Z1), rect(X0+12, Z0+12, X1-12, Z1-12))
rooms = [circle(KX, KZ, RK), circle(FX, FZ, RF), circle(TX, TZ, RF), rect(*ATRIO).buffer(3), rect(569, 73, 632, 126), rect(708, 73, 787, 126), rect(*MERC).buffer(3), circle(*FLAG, 20), rect(AX-43, CZ, AX+50, 352)]
paths = [walk_ns, walk_we] + [line((KX, KZ), q, w=9) for q in ((556, 222), (790, 226))] + [line(FLAG, q, w=8) for q in ((714, 230), (790, 230), (716, 340), (790, 340))] + [
    line((AX, 99), (620, 99), w=17), line((AX, 99), (712, 99), w=17), line((600, 120), (TX, TZ), w=8), line((745, 120), (FX, FZ), w=8), line((FX, FZ), FLAG, w=8), line((TX, TZ), (588, 222), w=8)]
beds = rect(X0+13, Z0+13, X1-13, Z1-13).difference(unary_union(rooms+paths)).buffer(-3).buffer(3, quad_segs=3)
beds = [b.simplify(.05) for b in polys(beds) if b.area > 90]
