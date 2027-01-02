"""kiosko: the kiosko with the floor the banda stands on, the fountain, the bench around the big old tree"""
from taller import *
from medidas import Y, KX, KZ, FX, FZ, TX, TZ, octo, polys
from iglesia import bx, one, mold
WHITE, STONE, STONE2, RED, GREEN, GOLD, CLAY, CREAM, BLUE, YELLOW = c3(244, 242, 236), c3(214, 200, 172), c3(120, 106, 98), c3(188, 58, 44), c3(34, 104, 70), c3(222, 172, 66), c3(184, 96, 72), c3(226, 212, 184), c3(34, 88, 162), c3(240, 190, 60)
def down(l, k, x, z):
    for s in l:
        for b in s.bodies: b['P'] = np.asarray(b['P'], float)*k+np.array([x-ORIGIN[0], Y, z-ORIGIN[2]])
    return l
def eight(r, y, i): a = math.pi/8+i*math.pi/4; return np.array([r*math.cos(a), y, r*math.sin(a)])
def tiles(w, h, k):
    """a strip of talavera tiles: white squares with a blue lozenge and a yellow middle, a blue rim; stands up, looks to -z, middle of its foot at 0"""
    L = [(box2(-w/2, 0, w/2, h), BLUE), (box2(-w/2+.18, .18, w/2-.18, h-.18), WHITE)]; n = max(1, round((w-.36)/k)); m = max(1, round((h-.36)/k)); a, b = (w-.36)/n, (h-.36)/m; lo, mi = [], []
    for i in range(n):
        for j in range(m): x, y = -w/2+.18+a*(i+.5), .18+b*(j+.5); d = lambda r: Polygon([(x-a*r, y), (x, y-b*r), (x+a*r, y), (x, y+b*r)]); lo.append(d(.44)); mi.append(d(.2))
    L += [(MultiPolygon(lo), BLUE), (MultiPolygon(mi), YELLOW)]; P, F, pal, CI = mosaic(L[0][0], L, 0, .14); return np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1), F, pal, CI
def spin(P, yaw, at):
    c, s = math.cos(yaw), math.sin(yaw); return np.stack([P[:, 0]*c+P[:, 2]*s, P[:, 1], -P[:, 0]*s+P[:, 2]*c], 1)+np.array(at, float)
def kiosko():
    base = Cosa('Basamento', 'Limestone', smooth=24, solid='Hull', fine=True); tile = Cosa('Azulejos', 'SmoothPlastic', smooth=24, shadow=False, shine=.08); floor = Cosa('PisoKiosko', 'Pavement', smooth=20, shadow=False, fine=True)
    O = lambda r: octo(0, 0, r)
    base.add(up(O(17.2), 0, .7)[0], STONE2); base.add(one(up(O(15.5), .6, 3.3), up(O(15.8), .6, 1.1)), STONE); base.add(one(up(O(15.9), 3.2, 3.5), up(O(16.3), 3.45, 3.86)), WHITE)
    for i in range(8):
        if i in (1, 5): continue                                 # north and south: the steps
        a = math.pi/4*(i+1); n = np.array([math.cos(a), 0, math.sin(a)]); d = 15.5*math.cos(math.pi/8); P, F, pal, CI = tiles(8.4, 1.5, 1.35); add_colored(tile, spin(P, math.atan2(-n[0], -n[2]), n*d+np.array([0, 1.4, 0])), F, pal, CI)
    star = Polygon([((11.6 if i % 2 == 0 else 5.4)*math.cos(i*math.pi/8), (11.6 if i % 2 == 0 else 5.4)*math.sin(i*math.pi/8)) for i in range(16)]); L = [(O(14.9), CLAY), (O(13.9), CREAM), (O(13.4), CLAY), (star, CREAM), (star.buffer(-.7, join_style='mitre'), c3(168, 74, 54)), (Point(0, 0).buffer(3.2, quad_segs=6), CREAM), (Point(0, 0).buffer(2.4, quad_segs=6), BLUE)]
    add_colored(floor, *mosaic(L[0][0], L, 3.5, 3.87)); out = [base, tile, floor]
    for n, s in (('GradasS', 1), ('GradasN', -1)):
        g = Cosa(n, 'Limestone', smooth=20, solid='Hull', fine=True)
        for k in range(5): z0, z1 = 14.3, 15.9+1.15*k; g.add(bx(-4.6, 4.6, 0, 3.855-.77*k-(0 if k else .0), min(s*z0, s*z1), max(s*z0, s*z1)), STONE if k % 2 else STONE*1.05)
        out.append(g)
        for d in (-1, 1): base.add(hull((d*4.6, 0, s*14), (d*5.5, 0, s*14), (d*4.6, 0, s*21), (d*5.5, 0, s*21), (d*4.6, 4.5, s*14), (d*5.5, 4.5, s*14), (d*4.6, .9, s*21), (d*5.5, .9, s*21)), WHITE)
    # the iron: columns, railings, lace under the roof
    col = Cosa('Columnas', 'SmoothPlastic', smooth=36, solid='Precise'); lace = Cosa('Encaje', 'SmoothPlastic', smooth=30)
    for i in range(8):
        p = eight(13.7, 3.8, i); col.add(lathe([(.85, 0), (.85, .5), (.62, .7), (.62, 1.5), (.42, 1.7), (.34, 2.2), (.3, 6), (.28, 8.6), (.44, 8.8), (.36, 9), (.62, 9.7), (.8, 9.8), (.8, 10.2)], 10, p), WHITE)
        q = eight(13.7, 3.8, i+1); mid, L_, d = (p+q)/2, np.linalg.norm(q-p), (q-p)/np.linalg.norm(q-p); a = math.atan2(-d[2], d[0]); put = lambda m: m.rotate((0, math.degrees(a), 0)).translate(tuple(mid))
        if i not in (1, 5):
            r = Cosa('Barandal', 'Metal', smooth=30, solid='Hull'); H = L_/2-.6
            for y in (.35, 2.35, 2.95): r.add(put(M.cube((2*H, .18, .2), True).translate((0, y, 0))), GREEN)
            for k in range(13): x = -H+(k+.5)*2*H/13; r.add(put(M.cylinder(2.0, .075, .075, 5).rotate((-90, 0, 0)).translate((x, .35, 0))), GREEN)
            for k in range(7): x = -H+(k+.5)*2*H/7; ring_ = disk(x, 2.65, .28, 10).difference(disk(x, 2.65, .17, 10)); r.add(put(front(ring_, -.06, .06)[0]), GREEN)
            out.append(r)
        # an arch of iron lace between two columns: a flat rib with loops hanging from the beam
        w = L_-1.3; beam_ = box2(-L_/2, 9.5, L_/2, 10.2); curve = [(x, 9.5-1.9*(2*abs(x)/w)**2.6) for x in np.linspace(-w/2, w/2, 25)]; rib = LineString(curve).buffer(.11, cap_style='flat')
        loops = []
        for k in range(12):
            x = -w/2+(k+.5)*w/12; y = 9.5-1.9*(2*abs(x)/w)**2.6; g = 9.55-y
            if g > .55: loops.append(disk(x, 9.55-g/2, min(.42, g/2+.02), 10).difference(disk(x, 9.55-g/2, min(.42, g/2+.02)-.12, 10)))
        for m in front(unary_union([rib, *loops]), -.07, .07): lace.add(put(m), GREEN)
        lace.add(put(front(beam_, -.22, .22)[0]), WHITE)
        for k in range(11): x = -L_/2+(k+.5)*L_/11; lace.add(put(front(Polygon([(x-.5, 9.55), (x+.5, 9.55), (x+.36, 9.1), (x, 8.85), (x-.36, 9.1)]), .2, .3)[0]), GREEN)
    out += [col, lace]
    # the roof: eight hollow-curved faces, white ribs, a small lantern with its own round top
    roof, trim = Cosa('Techo', 'SmoothPlastic', smooth=26, shine=.03), Cosa('Molduras', 'SmoothPlastic', smooth=30)
    R8 = [(17.0, 15.05), (14.4, 15.95), (12.0, 17.15), (9.8, 18.75), (7.8, 20.9), (6.1, 23.4)]; pts = [eight(r, y, i) for r, y in R8 for i in range(8)]+[eight(r, y-.45, i) for r, y in R8 for i in range(8)]; F_ = []; n = len(R8)
    for k in range(n-1):
        for i in range(8):
            j = (i+1) % 8; a, b, c, d = 8*k+i, 8*k+j, 8*(k+1)+j, 8*(k+1)+i; F_ += [[a, d, c], [a, c, b]]; o = 8*n; F_ += [[o+a, o+c, o+d], [o+a, o+b, o+c]]
    for i in range(8): j = (i+1) % 8; o = 8*n; F_ += [[i, j, o+j], [i, o+j, o+i], [8*(n-1)+i, o+8*(n-1)+j, 8*(n-1)+j], [8*(n-1)+i, o+8*(n-1)+i, o+8*(n-1)+j]]
    P, F_ = np.array(pts), np.array(F_); F_ = F_ if volume(P, F_) > 0 else F_[:, ::-1]; CI = [(t//2//1 % 8) % 2 if False else 0 for t in range(len(F_))]; C = [RED]; roof.bodies.append(dict(P=P, F=F_, C=RED))
    for i in range(8):
        for k in range(n-1): p, q = eight(R8[k][0]+.05, R8[k][1]+.12, i), eight(R8[k+1][0]+.05, R8[k+1][1]+.12, i); trim.add(bar(p, q, .26, 6), WHITE)
    trim.add(one(up(O(17.5).difference(O(13)), 14.0, 14.5), up(O(17.9).difference(O(16.2)), 14.4, 15.2)), WHITE)
    sc = []                                                        # a cut edge all around under the eaves
    for i in range(8):
        p, q = eight(17.75, 14.45, i), eight(17.75, 14.45, i+1); d = (q-p)/np.linalg.norm(q-p); L_ = np.linalg.norm(q-p); a = math.degrees(math.atan2(-d[2], d[0])); m = [(-L_/2, 0)]
        for k in range(14): x = -L_/2+k*L_/14; m += [(x+L_/56, -.55), (x+L_/28, -.7), (x+3*L_/56, -.55), (x+L_/14, -.12)]
        trim.add(front(Polygon(m+[(L_/2, 0)]), -.07, .07)[0].rotate((0, a, 0)).translate(tuple((p+q)/2)), GREEN)
    ceil = Cosa('CieloKiosko', 'Wood', smooth=20, shadow=False); ceil.add(up(O(16.4), 13.7, 14.05)[0], c3(206, 178, 132)); [ceil.add(beam((0, 13.62, 0), eight(15.8, 13.62, i), .4, .3), c3(150, 110, 70)) for i in range(8)]
    trim.add(one(up(O(6.5), 23.1, 23.6), up(O(4.6), 23.5, 26.3), up(O(5.9), 26.1, 26.55)), WHITE)
    for i in range(8): a = math.pi/4*(i+1); m = front(arc(0, 23.9, 1.7, 1.9, 6), -.1, .1)[0]; trim.add(m.rotate((0, 90-math.degrees(a)+180, 0)).translate((4.6*math.cos(math.pi/8)*math.cos(a), 0, 4.6*math.cos(math.pi/8)*math.sin(a))), c3(64, 92, 120))
    roof.add(lathe([(5.5, 26.5), (5.3, 27.1), (4.6, 28.2), (3.3, 29.3), (1.7, 30.0), (.5, 30.4)], 16, (0, 0, 0)), RED); gold = Cosa('Remate', 'Metal', smooth=40); gold.add(lathe([(.5, 30.2), (.8, 30.6), (.3, 31.0), (.25, 31.8), (.75, 32.3), (.85, 32.8), (.5, 33.3), (.14, 33.7), (.06, 35)], 12), GOLD)
    bulb = Cosa('Bulb', 'Neon', paint=True, smooth=60, shadow=False)
    for i in range(8):
        for k in range(5): p, q = eight(17.1, 13.75, i), eight(17.1, 13.75, i+1); bulb.add(ball(*(p+(q-p)*(k+.5)/5), .46, n=6), c3(255, 222, 158))
    bulb.add(ball(0, 12.6, 0, 1.5, 1.5, n=10), c3(255, 222, 158)); gold.add(bar((0, 13.7, 0), (0, 13.2, 0), .12, 6), GOLD); gold.add(lathe([(.9, 0), (.3, .5)], 12, (0, 12.95, 0)), GOLD)
    return down(out+[roof, trim, ceil, gold, bulb], .84, KX, KZ)
def fountain():
    """three bowls one over the other; the water in the basin is its own part, so are the falling veils"""
    pool = Cosa('Pila', 'Limestone', smooth=34, solid='Precise'); mid = Cosa('Tazas', 'Limestone', smooth=36, solid='Hull'); tile = Cosa('AzulejosFuente', 'SmoothPlastic', smooth=24, shadow=False, shine=.1)
    N = 40; pool.add((lathe([(13.4, 0), (13.4, .55), (12.0, .58), (12.0, 2.5), (12.45, 2.7), (12.45, 3.1)], N)-lathe([(10.6, .35), (10.6, 3.2)], N)), STONE); pool.add(lathe([(12.6, 3.0), (12.6, 3.2), (12.3, 3.36), (10.6, 3.36), (10.35, 3.2), (10.35, 2.95)], N)-lathe([(10.34, 2.9), (10.34, 3.5)], N), WHITE)
    for i in range(20):
        a = 2*math.pi*(i+.5)/20; n = np.array([math.cos(a), 0, math.sin(a)]); P, F, pal, CI = tiles(3.3, 1.5, 1.5); add_colored(tile, spin(P, math.atan2(-n[0], -n[2]), n*(12.0*math.cos(math.pi/N)+.03)+np.array([0, .8, 0])), F, pal, CI)
    mid.add(lathe([(3.0, .3), (3.0, 1.0), (2.2, 1.5), (1.5, 2.6), (1.9, 3.6), (1.5, 4.4), (1.7, 4.8)], 16), STONE); mid.add(lathe([(1.5, 4.6), (3.8, 5.1), (5.7, 5.9), (6.3, 6.6), (6.3, 6.9), (5.9, 6.95), (5.5, 6.6), (1.0, 6.4)], 28), WHITE); mid.add(lathe([(1.5, 6.3), (1.0, 7.0), (.8, 8.0), (1.1, 8.7), (.9, 9.2)], 14), STONE)
    mid.add(lathe([(.8, 9.0), (2.3, 9.4), (3.4, 10.0), (3.6, 10.4), (3.6, 10.6), (3.3, 10.65), (3.0, 10.35), (.7, 10.2)], 22), WHITE); mid.add(lathe([(.9, 10.1), (.55, 10.7), (.8, 11.3), (1.0, 11.9), (.75, 12.5), (.3, 12.9), (.1, 13.3)], 12), WHITE)
    for i in range(8): a = i*math.pi/4; mid.add(ball(6.2*math.cos(a), 6.35, 6.2*math.sin(a), .95, .75, n=8), STONE)   # eight spouts on the big bowl
    water = Cosa('Agua', 'Glass', paint=True, smooth=60, shadow=False, clear=.25, shine=.15)
    for r, y, n in ((10.45, 2.45, 40), (5.75, 6.72, 28), (3.1, 10.45, 20)): water.add(lathe([(r, y-.08), (r, y+.05)], n), c3(70, 166, 196))
    veil = Cosa('Velos', 'Glass', paint=True, smooth=60, shadow=False, clear=.4)
    def threads(r0, y0, r1, y1, n, w):                              # water falling over the edge of a bowl: one thread beside the other, each a flat ribbon
        for k in range(n):
            a = 2*math.pi*(k+.5)/n; c, t = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)]); q = [(r0+(r1-r0)*u**.8, y0-(y0-y1)*u**1.7, w*(.8+.5*u)*(1+.25*math.sin(k*2.4))) for u in np.linspace(0, 1, 5)]
            for (ra, ya, wa), (rb, yb, wb) in zip(q, q[1:]): veil.add(hull(*[c*(r+d)+t*e*v/2+np.array([0, y, 0]) for r, y, v in ((ra, ya, wa), (rb, yb, wb)) for d in (0, .1) for e in (-1, 1)]), c3(206, 236, 246))
    threads(3.55, 10.68, 4.7, 6.75, 16, .62); threads(6.25, 6.98, 7.7, 2.45, 24, .78)
    for i in range(12):                                            # twelve jets from the edge of the basin to the middle
        a = 2*math.pi*(i+.5)/12; p = [np.array([(9.9-3.5*t)*math.cos(a), 2.4+13.2*t*(1-t)+.9*t, (9.9-3.5*t)*math.sin(a)]) for t in np.linspace(0, 1, 9)]
        for u, v in zip(p, p[1:]): veil.add(bar(u, v, .11, 5), c3(214, 240, 250))
    for i in range(6): a = i*math.pi/3; p = [np.array([2.2*t*math.cos(a), 13.1+4*t*(1-t)-2.5*t*t, 2.2*t*math.sin(a)]) for t in np.linspace(0, 1, 6)]; [veil.add(bar(u, v, .08, 4), c3(214, 240, 250)) for u, v in zip(p, p[1:])]
    return down([pool, tile, mid, water, veil], .94, FX, FZ)
def tree_bench():
    s = Cosa('BancaRedonda', 'Limestone', smooth=30, solid='Hull'); s.add(lathe([(7.0, 0), (7.0, .4), (6.7, .5), (6.7, 1.35), (7.3, 1.45), (7.3, 1.75), (5.5, 1.75), (5.5, 1.2)], 32), WHITE); g = Cosa('Tierra', 'Grass', smooth=40, shadow=False); g.add(lathe([(5.55, 1.1), (5.5, 1.35), (3.5, 1.7), (1.5, 2.0)], 20), c3(96, 142, 70)); t = Cosa('AzulejosArbol', 'SmoothPlastic', smooth=24, shadow=False, shine=.08)
    for i in range(16): a = 2*math.pi*(i+.5)/16; n = np.array([math.cos(a), 0, math.sin(a)]); P, F, pal, CI = tiles(1.9, .8, .8); add_colored(t, spin(P, math.atan2(-n[0], -n[2]), n*6.62+np.array([0, .48, 0])), F, pal, CI)
    return down([s, g, t], 1, TX, TZ)
THINGS = dict(Kiosko=kiosko, Fuente=fountain, BancaDelArbol=tree_bench)
if __name__ == '__main__':
    for n, f in THINGS.items():
        for s in f(): print(n, s.name, s.tris(), len(s.bodies), 'open' if any(closed(b['P'], b['F']) for b in s.bodies) else '')
