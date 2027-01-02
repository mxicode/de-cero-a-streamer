"""muebles: what stands on the plaza: benches, lamps, papel picado, food carts, market stalls, piggy banks, the two walls with the boards, podium, flag.
Every thing is made around its own foot (0, 0, 0); what has a face looks to -z. Letters: Montserrat Black (SIL Open Font License), file in the variable FONT"""
import random
from taller import *
from medidas import Y
from iglesia import bx, one, mold, baluster
from kiosko import tiles, spin
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
import clay
WHITE, IRON, GOLD, WOOD, WOOD2, STEEL, STONE, BLUE, YELLOW, RED, GREEN, INK = c3(244, 242, 236), c3(30, 56, 46), c3(222, 172, 66), c3(138, 92, 54), c3(92, 60, 36), c3(176, 180, 186), c3(214, 200, 172), c3(34, 88, 162), c3(244, 194, 60), c3(198, 48, 44), c3(44, 132, 80), c3(24, 30, 48)
PAPEL = [c3(*c) for c in ((232, 40, 130), (250, 130, 30), (250, 206, 44), (30, 176, 186), (66, 172, 84), (138, 66, 178), (222, 52, 48), (44, 108, 210))]
_g = (1+5**.5)/2; ICO = np.array([(a*i, b*j, 0) if k == 0 else (0, a*i, b*j) if k == 1 else (b*j, 0, a*i) for k in range(3) for i in (-1, 1) for j in (-1, 1) for a, b in ((1, _g),)], 'f8'); ICO /= np.linalg.norm(ICO[0])
def gem(x, y, z, sx, sy=None, sz=None):
    """a round thing with 20 faces; sizes across"""
    sy, sz = sx if sy is None else sy, sx if sz is None else sz; return M.hull_points(ICO*np.array([sx, sy, sz])/2+np.array([x, y, z]))
# ------------------------------------------------------------- letters
_F = None
def letters(text, h, z0, z1, gap=.06, thin=.35):
    """a word as solid letters, `h` high, its middle at x = 0, its foot at y = 0; one reads it looking to +z"""
    global _F
    if _F is None: f = TTFont(os.environ.get('FONT', os.path.join(HERE, 'Montserrat-900.ttf'))); _F = (f.getGlyphSet(), f.getBestCmap(), f['OS/2'].sCapHeight)
    gs, cmap, cap = _F; k = h/cap; x, out = 0., []
    for ch in text:
        if ch == ' ': x += 300*k; continue
        g = gs[cmap[ord(ch)]]; pen = DecomposingRecordingPen(gs); g.draw(pen); rings, cur = [], []
        for op, a in pen.value:
            if op == 'moveTo': cur = [a[0]]
            elif op == 'lineTo': cur.append(a[0])
            elif op == 'qCurveTo':
                p0 = cur[-1]; q = list(a); on = [((q[i][0]+q[i+1][0])/2, (q[i][1]+q[i+1][1])/2) for i in range(len(q)-2)]+[q[-1]]
                for c, e in zip(q[:-1], on): cur += [((1-t)**2*p0[0]+2*t*(1-t)*c[0]+t*t*e[0], (1-t)**2*p0[1]+2*t*(1-t)*c[1]+t*t*e[1]) for t in (.34, .67, 1.)]; p0 = e
            elif op == 'curveTo': p0 = cur[-1]; b, c, e = a; cur += [tuple((1-t)**3*p0[i]+3*t*(1-t)**2*b[i]+3*t*t*(1-t)*c[i]+t**3*e[i] for i in (0, 1)) for t in (.25, .5, .75, 1.)]
            elif op in ('closePath', 'endPath'): rings.append(cur); cur = []
        area = lambda r: sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(r, r[1:]+r[:1])); p = unary_union([Polygon(r).buffer(0) for r in rings if area(r) < 0]).difference(unary_union([Polygon(r).buffer(0) for r in rings if area(r) > 0]))
        out.append(shapely.affinity.affine_transform(p, [k, 0, 0, k, x, 0]).simplify(thin*h/20)); x += (g.width+gap*cap)*k
    g = MultiPolygon([q for p in out for q in polys(p)]); g = shapely.affinity.translate(g, -(g.bounds[0]+g.bounds[2])/2, 0); g = shapely.affinity.scale(g, -1, 1, origin=(0, 0)) ; return front(g, z0, z1)
# ------------------------------------------------------------- bench: white cast iron, two seats
def stroke(p, w, cap='round'): return LineString(p).buffer(w/2, cap_style=cap, join_style='round', quad_segs=2)
def curl(x, y, r, t=.16, n=12): return disk(x, y, r, n).difference(disk(x, y, r-t, n))
def side_plate(g, x0, x1): return [m.rotate((0, -90, 0)).translate((x1, 0, 0)) for m in front(g, 0, x1-x0)]   # outline (z, y), lying between x0 and x1
def taller_(s, k):
    """the same thing in another size (x, y, z)"""
    for o in (s if isinstance(s, list) else [s]): o.bodies = [dict(b, P=np.asarray(b['P'])*np.array(k), **({'ways': [(np.asarray(p)*np.array(k), f) for p, f in b['ways']]} if 'ways' in b else {})) for b in o.bodies]
    return s if isinstance(s, list) else [s]
def bench():
    """one sits looking to +z"""
    s = Cosa('Banca', 'SmoothPlastic', smooth=40, solid='Precise', join=False); st = lambda p, w: LineString(p).buffer(w/2, cap_style='flat', join_style='mitre', mitre_limit=2)
    leg = unary_union([st([(.98, 0), (.78, .5), (.72, 1.5)], .2), st([(-1.15, 0), (-.74, 1.45), (-.86, 2.3), (-1.24, 3.6)], .2), st([(-.8, 1.47), (.8, 1.47)], .16), st([(-.9, 2.5), (.5, 2.6), (.86, 2.35)], .18), st([(.72, 1.5), (.68, 2.45)], .15)])
    for x in (-3.05, 2.89):
        s.add(one(*side_plate(leg, x, x+.16)), WHITE); [s.add(m, WHITE) for m in side_plate(curl(.02, .84, .5, .14, 9), x+.03, x+.13)+side_plate(curl(.02, .84, .2, .12, 6), x+.03, x+.13)]
    for p, q in (((0, 0, .72), (0, 1.45, .72)), ((0, 0, -1.0), (0, 1.5, -.74)), ((0, 1.45, -.8), (0, 1.45, .75))): s.add(beam(p, q, .15, .15), WHITE)
    for i in range(6): s.add(bx(-2.95, 2.95, 1.5, 1.62, -.72+i*.27, -.72+i*.27+.2), WHITE)
    back = []; y = lambda x: 1.86+.34*math.cos(math.pi*x/5.9); top = [(x, y(x)) for x in np.linspace(-2.95, 2.95, 9)]; back += front(st(top, .2), -.07, .07)+[bx(-2.95, 2.95, 0, .14, -.06, .06)]
    for i in range(14):
        x = -2.72+i*5.44/13
        if abs(x) > .75: back.append(bx(x-.05, x+.05, .05, y(x), -.045, .045))
    for x in (-1.92, 1.92): back += front(curl(x, 1.05, .34, .09, 9), -.06, .06)
    o = lambda d, n: Polygon([((.76-d)*math.cos(t), 1.06+(.94-d)*math.sin(t)) for t in np.linspace(0, 2*math.pi, n+1)[:-1]]); back += front(o(0, 14).difference(o(.14, 14)), -.07, .07)+front(curl(0, 1.06, .36, .12, 8), -.06, .06)+[bx(-.05, .05, .1, .74, -.05, .05), bx(-.05, .05, 1.38, 2.1, -.05, .05)]
    for m in back: s.add(m.rotate((-14, 0, 0)).translate((0, 1.62, -.80)), WHITE)
    return taller_(s, (1, .77, 1.08)) # one sits 1.25 over the floor: people of this game have short legs
# ------------------------------------------------------------- lamp, mast
def lamp():
    p = Cosa('Poste', 'Metal', smooth=34, solid='Hull'); p.add(lathe([(.95, 0), (.92, .32), (.68, .48), (.6, 1.3), (.7, 1.5), (.3, 2.0), (.34, 2.4), (.19, 2.6), (.16, 6.6), (.28, 6.78), (.16, 6.95), (.15, 9.6), (.3, 9.8), (.14, 10.1), (.14, 10.9), (.42, 11.2)], 8), IRON); arm = Cosa('Brazos', 'Metal', smooth=34, join=False)
    for d in (-1, 1):
        [arm.add(m, IRON) for m in front(LineString([(0, 8.9), (.8*d, 8.75), (1.45*d, 9.05), (1.75*d, 9.7)]).buffer(.08, cap_style='flat', join_style='mitre'), -.07, .07)+front(curl(.6*d, 9.24, .36, .11, 8), -.06, .06)]; arm.add(lathe([(.12, 9.5), (.38, 9.95)], 7, (1.75*d, 0, 0)), IRON)
    g = Cosa('Globe', 'Neon', paint=True, smooth=60, shadow=False); g.add(ball(0, 12.05, 0, 1.75, 1.85, n=12), c3(255, 236, 196)); [g.add(ball(1.75*d, 10.62, 0, 1.4, 1.5, n=12), c3(255, 236, 196)) for d in (-1, 1)]; cap = [lathe([(.3, 0), (.03, .7)], 5, (x, y, 0)) for x, y in ((0, 12.9), (1.75, 11.3), (-1.75, 11.3))]; [arm.add(m, GOLD) for m in cap]; return [p, arm, g]
def mast(h):
    s = Cosa('Mastil', 'Metal', smooth=34, solid='Hull'); s.add(lathe([(.75, 0), (.75, .25), (.5, .4), (.42, 1.1), (.24, 1.3), (.2, h-1), (.3, h-.9), (.16, h-.7), (.16, h+.1)], 8), IRON); s.add(ball(0, h+.45, 0, .9, n=10), GOLD); return [s]
# ------------------------------------------------------------- papel picado: a string along x with its ends at y = 0
CUT = [lambda: [Polygon([(0, .46), (.3, 0), (0, -.46), (-.3, 0)]), Polygon([(-.72, .3), (-.46, .1), (-.72, -.1)]), Polygon([(.72, .3), (.46, .1), (.72, -.1)])], lambda: [Polygon([(.36*math.cos(t), .05+.36*math.sin(t)) for t in np.arange(6)*math.pi/3]), Polygon([(-.62, .45), (-.42, .25), (-.7, .2)]), Polygon([(.62, .45), (.42, .25), (.7, .2)])],
       lambda: [Polygon([(0, .1), (.34, .42), (.44, .1), (0, -.42), (-.44, .1), (-.34, .42)])]]
def string(L, sag, step=2.3, w=1.95, h=1.6, seed=0, holes=True, bulbs=True):
    f, c = Cosa('Papel', 'Fabric', smooth=10, clear=0.), Cosa('Cuerda', 'Fabric', smooth=40, shadow=False); r = random.Random(seed); k = int(L/step); at = lambda t: (L*(t-.5), -sag*4*t*(1-t)); n0 = r.randrange(8); b = Cosa('Bulb', 'Neon', paint=True, smooth=60, shadow=False)
    for i in range(10): p, q = at(i/10), at((i+1)/10); c.add(bar((*p, 0), (*q, 0), .05, 4), c3(226, 220, 204))
    for i in range(k):
        x, y = at((i+.5)/k); m = [(-w/2, h/2), (-w/2, -h/2+.28), (-w/3, -h/2), (-w/6, -h/2+.26), (0, -h/2-.04), (w/6, -h/2+.26), (w/3, -h/2), (w/2, -h/2+.28), (w/2, h/2)]; g = Polygon(m)
        if holes: g = g.difference(unary_union(CUT[(i+seed) % 3]()))
        a = math.degrees(math.atan2(-sag*4*(1-2*(i+.5)/k), L)); f.add(front(g, -.018, .018)[0].translate((0, -h/2, 0)).rotate((r.uniform(-9, 9), 0, a)).translate((x, y-.02, 0)), PAPEL[(i+n0) % 8])
    if bulbs:
        for i in range(k+1): x, y = at(min(max(i/k, .02), .98)); b.add(ball(x, y-.26, 0, .4, .5, n=4), c3(255, 218, 150))
    return [f, c]+([b] if bulbs else [])
# ------------------------------------------------------------- food carts
def shade_roof(s, x, z, y, r, a, b, pole=True, n=8):
    for i in range(n):
        p = [(math.cos(2*math.pi*(i+d)/n), math.sin(2*math.pi*(i+d)/n)) for d in (0, 1)]; c = a if i % 2 else b; top = (x, y+r*.42, z); rim = [(x+r*u, y, z+r*v) for u, v in p]; mid = [(x+r*.55*u, y+r*.27, z+r*.55*v) for u, v in p]; low = [(x+r*u, y-.45, z+r*v) for u, v in p]; t = .07; d = lambda q, e: (q[0], q[1]-e, q[2])
        s.add(hull(top, *mid, d(top, t), *[d(q, t) for q in mid]), c); s.add(hull(*mid, *rim, *[d(q, t) for q in mid+rim]), c); s.add(hull(*rim, *low, *[((q[0]-x)*.98+x, q[1], (q[2]-z)*.98+z) for q in rim+low]), b if i % 2 else a)
    if pole: s.add(bar((x, .9, z), (x, y+r*.42+.35, z), .09, 6), c3(232, 232, 232)); s.add(ball(x, y+r*.42+.4, z, .3, n=6), GOLD)
def spoked(s, x, y, z, r, c, n=10):
    """a wheel that turns around the x axis"""
    g = disk(0, 0, r, 20).difference(disk(0, 0, r-.17, 20)); g = unary_union([g, disk(0, 0, .2, 8)]+[stroke([(0, 0), ((r-.1)*math.cos(t), (r-.1)*math.sin(t))], .07, 'flat') for t in np.arange(n)*2*math.pi/n]); s.add(one(*side_plate(g, -.07, .07)).translate((x, y, z)), c)
def cart(kind):
    a, b = dict(elotes=(c3(206, 52, 42), c3(250, 204, 66)), raspados=(c3(34, 134, 196), WHITE), churros=(c3(168, 84, 42), c3(250, 226, 176)))[kind]; s = Cosa('Carro', 'SmoothPlastic', smooth=32, solid='Hull'); u = Cosa('Sombrilla', 'Fabric', smooth=16); g = Cosa('Comida', 'SmoothPlastic', smooth=38); v = Cosa('Cristales', 'Glass', paint=True, smooth=20, shadow=False, clear=.55)
    s.add(one(bx(-3, 3, 1.25, 3.5, -1.45, 1.45)), a); [s.add(bx(x-.28, x+.28, 1.3, 3.45, -1.49, 1.49), b) for x in (-2.1, -.7, .7, 2.1)] if kind != 'raspados' else [s.add(bx(-3.03, 3.03, y, y+.22, -1.48, 1.48), b) for y in (1.5, 3.1)]
    s.add(bx(-3.2, 3.2, 3.5, 3.72, -1.65, 1.65), STEEL); [spoked(s, x, 1.25, z, 1.25, c3(44, 44, 50)) for x in (-3.16, 3.16) for z in (.55,)]; s.add(bar((-3.1, 1.25, .55), (3.1, 1.25, .55), .1, 6), c3(70, 70, 76)); s.add(bar((-2.6, 0, -1.1), (-2.6, 1.3, -1.1), .1, 6), c3(70, 70, 76)); s.add(bar((2.6, 0, -1.1), (2.6, 1.3, -1.1), .1, 6), c3(70, 70, 76))
    for x in (-2.7, 2.7): s.add(bar((x, 3.2, 1.4), (x, 3.3, 2.7), .08, 6), STEEL)
    s.add(bar((-2.7, 3.3, 2.7), (2.7, 3.3, 2.7), .1, 6), WOOD)
    shade_roof(u, -2.55 if kind == 'elotes' else 0, .9, 9.0, 4.4, a, b)
    R = random.Random(4)
    if kind == 'elotes':
        g.add(lathe([(.95, 0), (1.0, .1), (1.0, 1.45), (1.12, 1.5), (1.12, 1.62), (.9, 1.62), (.9, 1.3)], 16, (1.75, 3.72, .1)), STEEL); g.add(lathe([(.88, 1.2), (.88, 1.3)], 14, (1.75, 3.72, .1)), c3(236, 214, 150)); g.add(bx(-2.5, .2, 3.72, 3.95, -1.1, .9), c3(52, 50, 52))
        for i in range(7):
            x = -2.25+i*.37; g.add(lathe([(.1, 0), (.19, .12), (.2, .8), (.13, 1.25), (.02, 1.42)], 7).rotate((90, 0, 0)).translate((x, 4.12, -.95)), c3(250, 206, 76) if i % 3 else c3(206, 140, 50)); g.add(bar((x, 4.12, .4), (x, 4.12, 1.05), .05, 5), WOOD)
        for i, c in enumerate((WHITE, c3(206, 44, 36), c3(246, 236, 200))): g.add(lathe([(.2, 0), (.2, .55), (.14, .65), (.14, .78), (.02, .8)], 8, (.55, 3.72, -.95+i*.52)), c)
        for i in range(5): t = i*1.256; g.add(lathe([(.1, 0), (.17, .2), (.16, .7), (.02, 1.0)], 6).rotate((18*math.sin(t), 0, 18*math.cos(t))).translate((1.75+.42*math.cos(t), 4.75, .1+.42*math.sin(t))), c3(250, 210, 84))
    elif kind == 'raspados':
        v.add(one(bx(-2.7, -.5, 3.74, 5.4, -1.1, 1.0)), c3(206, 234, 246)); g.add(bx(-2.45, -.75, 3.74, 4.75, -.8, .7), c3(226, 244, 252)); g.add(lathe([(.6, 0), (.45, .25), (.2, .4)], 10, (-1.6, 4.72, -.05)), c3(240, 250, 255)); s.add(bx(-2.75, -.45, 5.38, 5.5, -1.15, 1.05), STEEL)
        for i, c in enumerate((c3(214, 30, 52), c3(250, 150, 36), c3(70, 176, 76), c3(128, 54, 168), c3(40, 116, 220), c3(250, 214, 60), c3(226, 70, 140), c3(110, 58, 34))): x, z = .25+(i % 4)*.72, -.85+(i//4)*.75; g.add(lathe([(.25, 0), (.26, .8), (.1, 1.15), (.1, 1.4)], 9, (x, 3.72, z)), c); g.add(lathe([(.12, 1.38), (.12, 1.5), (.04, 1.56), (.04, 1.85)], 6, (x, 3.72, z)), c3(240, 240, 240))
        for i, c in enumerate((c3(214, 30, 52), c3(70, 176, 76), c3(250, 150, 36))): x = .5+i*.85; g.add(lathe([(.17, 0), (.28, .7), (.26, .72)], 9, (x, 3.72, .85)), WHITE); g.add(ball(x, 4.52, .85, .6, .62, n=8), c)
    else:
        v.add(one(bx(-2.8, .4, 3.74, 5.5, -1.1, 1.0)), c3(250, 240, 216)); s.add(bx(-2.86, .46, 5.48, 5.62, -1.16, 1.06), a)
        for l in range(3):
            for i in range(11-l): x = -2.55+l*.14+i*.27; g.add(bar((x, 3.9+l*.25, -.8), (x+R.uniform(-.06, .06), 3.9+l*.25, .75), .13, 6), c3(206, 138, 66) if (i+l) % 3 else c3(226, 168, 92))
        g.add(lathe([(.9, 0), (1.05, .35), (1.05, .5), (.9, .5), (.8, .2)], 16, (1.75, 3.72, -.1)), c3(60, 60, 64)); g.add(lathe([(.86, .28), (.86, .36)], 14, (1.75, 3.72, -.1)), c3(214, 160, 60))
        for i in range(3): g.add(bar((1.3+i*.4, 4.13, -.5), (1.4+i*.4, 4.13, .3), .12, 6), c3(226, 168, 92))
        g.add(lathe([(.35, 0), (.42, .5), (.38, .5)], 10, (1.0, 3.72, 1.05)), WHITE); g.add(ball(1.0, 4.2, 1.05, .7, .3, n=8), c3(252, 250, 244))
    return [s, u, g]+([v] if v.bodies else [])
def balloons():
    """a bunch over the head of who sells them; the strings end at (0, 3.4, 0)"""
    s, c = Cosa('Globos', 'SmoothPlastic', smooth=50, shine=.06), Cosa('Hilos', 'SmoothPlastic', smooth=40, shadow=False, join=False); r = random.Random(11); P = []
    while len(P) < 24:
        a, q, y = r.random()*6.283, 2.9*r.random()**.6, r.uniform(8.6, 13.2); q *= 1-abs(y-10.9)/5.2; p = (q*math.cos(a), y, q*math.sin(a))
        if all(math.dist(p, o) > 1.35 for o in P): P.append(p)
    for i, (x, y, z) in enumerate(P):
        if i % 6 == 5: st = Polygon([((1.15 if k % 2 == 0 else .55)*math.sin(k*math.pi/5), (1.15 if k % 2 == 0 else .55)*math.cos(k*math.pi/5)) for k in range(10)]); s.add(hull(*[(a, b, 0) for a, b in st.exterior.coords[:-1]][:0] or [(0, 0, .4), (0, 0, -.4), (.6, 0, 0), (-.6, 0, 0), (0, .6, 0)]).translate((x, y, z)), GOLD); s.add(front(st, -.16, .16)[0].rotate((0, r.uniform(-60, 60), 0)).translate((x, y, z)), GOLD)
        else: s.add(lathe([(.1, -1.12), (.03, -1.0), (.34, -.8), (.72, -.2), (.82, .25), (.66, .68), (.34, .94), (0, 1.02)], 9, (x, y, z)), PAPEL[(i*3) % 8])
        c.add(bar((x, y-1.0, z), (.1*math.cos(i), 3.4, .1*math.sin(i)), .02, 3), c3(236, 236, 236))
    return [s, c]
# ------------------------------------------------------------- market stalls: open to -z
def stall(kind, seed):
    R = random.Random(seed); s = Cosa('Puesto', 'Metal', smooth=40, join=False); t = Cosa('Lona', 'Fabric', paint=True, smooth=40); m = Cosa('Mesa', 'Wood', smooth=24, solid='Hull', join=False); g = Cosa('Mercancia', 'SmoothPlastic', smooth=38, join=False)
    for x in (-5, 5):
        for z, h in ((-4, 8.5), (4, 7.2)): s.add(bar((x, 0, z), (x, h, z), .12, 5), c3(150, 154, 160))
        s.add(bar((x, 8.5, -4), (x, 7.2, 4), .09, 4), c3(150, 154, 160))
    for z, h in ((-4, 8.5), (4, 7.2)): s.add(bar((-5, h, z), (5, h, z), .09, 4), c3(150, 154, 160))
    n = 6                                                          # the tarp hangs a little between its bars, its front edge is cut in waves
    for i in range(n):
        x0, x1 = -6+12*i/n, -6+12*(i+1)/n; d = lambda x, z: .45*(1-(x/6)**2)*(1-((z+.4)/5.2)**2)
        for z0, z1 in ((-5.4, -.4), (-.4, 5)): q = [(x, 8.72-(z+5.4)*.155-d(x, z), z) for x in (x0, x1) for z in (z0, z1)]; t.add(hull(*q, *[(a, b-.07, c) for a, b, c in q]), WHITE)
        t.add(front(Polygon([(x0, 8.72), (x1, 8.72), (x1, 7.9), (x1-.5, 7.6), (x0+.5, 7.6), (x0, 7.9)]), -5.43, -5.37)[0], WHITE)
    cloth = PAPEL[R.randrange(8)]; m.add(bx(-5, 5, 2.35, 2.6, -3.7, -.5), WOOD); m.add(bx(-5.04, 5.04, .35, 2.58, -3.76, -.6), cloth); [m.add(bx(-5.05, 5.05, y, y+.22, -3.79, -.7), WHITE) for y in (.6, 1.9)]; [m.add(bx(x-.15, x+.15, 0, .5, -3.3, -1.0), WOOD2) for x in (-4.6, 4.6)]
    if kind == 'frutas':
        kinds = [(c3(240, 130, 30), .34), (c3(204, 36, 40), .32), (c3(98, 164, 58), .36), (c3(252, 210, 64), .3), (c3(150, 60, 140), .28), (c3(232, 96, 60), .36), (c3(120, 78, 44), .32)]; R.shuffle(kinds)
        for i in range(5):
            x = -4.05+i*2.02; m.add(hull((x-.9, 2.62, -3.3), (x+.9, 2.62, -3.3), (x-.9, 2.62, -.8), (x+.9, 2.62, -.8), (x-.95, 3.0, -3.4), (x+.95, 3.0, -3.4), (x-.95, 3.5, -.7), (x+.95, 3.5, -.7))-hull((x-.8, 2.72, -3.2), (x+.8, 2.72, -3.2), (x-.8, 2.72, -.9), (x+.8, 2.72, -.9), (x-.85, 3.1, -3.3), (x+.85, 3.1, -3.3), (x-.85, 3.6, -.8), (x+.85, 3.6, -.8)), c3(186, 138, 84)); c, q = kinds[i]
            g.add(hull((x-.82, 2.8, -3.2), (x+.82, 2.8, -3.2), (x-.82, 3.3, -.85), (x+.82, 3.3, -.85), (x-.82, 2.7, -3.2), (x+.82, 2.7, -3.2), (x-.82, 2.7, -.85), (x+.82, 2.7, -.85)), c*.7)
            for a in range(3):
                for b in range(4): g.add(gem(x-.54+a*.54+R.uniform(-.05, .05)+(b % 2)*.06-.03, 3.0+b*.145+R.uniform(-.02, .07), -2.95+b*.62+R.uniform(-.06, .06), q*1.75), c*R.uniform(.92, 1.06))
        for x in (-3.4, 2.9):                                      # bananas hanging from the bar
            s.add(bar((x, 7.2, .4), (x, 7.9, .4), .04, 4), c3(150, 154, 160))
            for k in range(5): a = k*1.256; u = np.array([math.cos(a), 0, math.sin(a)]); p = [np.array([x, 7.2, .4])+u*(.12+.42*math.sin(t*2.4))-np.array([0, 1.25*t, 0]) for t in (0, .5, 1.)]; g.add(hull(*[q_+np.array(d)*w for q_, w in ((p[0], .07), (p[1], .15)) for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))]), c3(246, 208, 70)); g.add(hull(*[q_+np.array(d)*w for q_, w in ((p[1], .15), (p[2], .05)) for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))]), c3(246, 208, 70))
    elif kind == 'sombreros':
        for i in range(7):
            x, z, k = -4.1+i*1.37, -2.9+(i % 2)*1.3, 1+(i % 3); c = (c3(232, 214, 168), c3(150, 104, 62), WHITE, c3(66, 50, 44))[i % 4]; y = 2.62
            for j in range(k-1): g.add(lathe([(.8, 0), (1.06, .17), (.8, .09)], 9, (x, y, z)), c*(.9-.04*j)); y += .2
            g.add(lathe([(.72, 0), (1.08, .2), (.74, .09), (.47, .13), (.44, .58), (.3, .7)], 10, (x, y, z)), c); g.add(lathe([(.5, .12), (.49, .27)], 10, (x, y, z)), c3(60, 36, 30))
        for i in range(5):                                         # serapes hanging behind
            x = -4+i*2; cs = [PAPEL[(i+j) % 8] for j in range(4)]
            for j in range(8): g.add(bx(x-.8, x+.8, 3.4+j*.45, 3.4+(j+1)*.45, 1.0, 1.1), cs[j % 4] if j % 2 else WHITE)
        s.add(bar((-5, 7.05, 1.05), (5, 7.05, 1.05), .06, 5), c3(150, 154, 160))
    elif kind == 'barro':
        cs = (c3(190, 96, 62), c3(36, 92, 164), c3(244, 242, 236), c3(54, 136, 96), c3(232, 168, 60))
        for i in range(12): x, z = -4.3+(i % 6)*1.72, -3.0+(i//6)*1.35; c = cs[(i*2+i//6) % 5]; h = R.uniform(.9, 1.5); g.add(lathe([(.3, 0), (.58, h*.4), (.5, h*.7), (.26, h*.88), (.38, h)], 9, (x, 2.62, z)), c); g.add(lathe([(.585, h*.36), (.575, h*.5)], 9, (x, 2.62, z)), WHITE if i % 5 != 2 else BLUE)
        for i in range(5): x = -4+i*2; g.add(lathe([(.8, 0), (.8, .1)], 12).rotate((-90, 0, 0)).translate((x, 5.6, 1.1)), cs[i]); g.add(lathe([(.52, .08), (.52, .15)], 10).rotate((-90, 0, 0)).translate((x, 5.6, 1.1)), WHITE if i != 2 else BLUE); g.add(lathe([(.22, .13), (.22, .2)], 8).rotate((-90, 0, 0)).translate((x, 5.6, 1.1)), cs[(i+3) % 5])
        m.add(bx(-5, 5, 4.6, 4.75, 1.1, 1.5), WOOD); m.add(bx(-5, 5, 6.5, 6.62, 1.15, 1.3), WOOD)
    elif kind == 'dulces':
        for i in range(6):
            x = -4.2+i*1.68; g.add(one(bx(x-.72, x+.72, 2.62, 2.8, -3.4, -.8)), WHITE)
            for a in range(3):
                for b in range(3): c = PAPEL[(i+a*b) % 8] if i % 2 else (c3(250, 240, 236), c3(244, 150, 170), c3(160, 92, 48))[(a+b) % 3]; u, v = x-.46+a*.46, -2.95+b*.86; g.add(gem(u, 3.0, v, .46, .4, .62) if i % 2 else bx(u-.19, u+.19, 2.8, 3.06, v-.3, v+.3), c)
        for i in range(9): x = -4.4+i*1.1; g.add(bar((x, 5.4, .9), (x, 6.9, .9), .03, 3), WHITE); g.add(lathe([(.36, -.05), (.36, .05)], 9).rotate((90, 0, 0)).translate((x, 5.2, .9)), PAPEL[i % 8])
        s.add(bar((-5, 6.9, .9), (5, 6.9, .9), .06, 5), c3(150, 154, 160))
    else:                                                          # flowers in buckets
        for i in range(8):
            x, z = -4.2+(i % 4)*2.8, -3.0+(i//4)*1.5; c = PAPEL[(i*3) % 8]; g.add(lathe([(.42, 0), (.56, .8)], 9, (x, 2.62, z)), STEEL if i % 2 else c3(60, 120, 170))
            for k in range(7): a = k*.9; q = .42*(k > 0); g.add(bar((x+.1*math.cos(a), 3.3, z+.1*math.sin(a)), (x+q*math.cos(a), 4.1+.12*(k % 3), z+q*math.sin(a)), .04, 3), GREEN); g.add(gem(x+q*math.cos(a), 4.2+.12*(k % 3), z+q*math.sin(a), .5, .4), c if k % 3 else (c*.75+.25))
    return [s, t, m, g]
# ------------------------------------------------------------- piggy bank: painted clay, as one buys it at the market; looks to -z, 1 long
def pig(color, seed):
    V = lambda *a: np.array(a, float); egg = lambda p, c, r: (np.linalg.norm((p-V(*c))/V(*r), axis=1)-1)*min(r)
    def cap(p, a, b, r0, r1): a, b = V(*a), V(*b); d = b-a; t = np.clip(((p-a)@d)/(d@d), 0, 1); return np.linalg.norm(p-a-t[:, None]*d, axis=1)-(r0+(r1-r0)*t)
    def smin(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
    def f(p):
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); d = egg(p, (0, .5, .04), (.36, .33, .46)); d = smin(d, egg(p, (0, .55, -.38), (.235, .225, .22)), .09); snout = np.maximum(np.hypot(p[:, 0]/1.12, p[:, 1]-.515)-.125, np.abs(p[:, 2]+.6)-.085); d = smin(d, snout, .028)
        for z in (-.2, .26): d = smin(d, cap(q, (.19, .32, z), (.2, .06, z), .1, .085), .05)
        u = q.copy(); u[:, 2] = (u[:, 2]+.34)*2.1-.34+.35*(u[:, 1]-.78); d = smin(d, cap(u, (.15, .74, -.34), (.235, .98, -.34), .1, .008)*.62, .02); return np.maximum(d, -p[:, 1])
    P, N, F = clay.mesh(f, V(-.45, -.02, -.75), V(.45, .95, .6), .03, 1500, relax=2); P = P-np.array([0, P[:, 1].min(), 0]); s = Cosa('Cochinito', 'SmoothPlastic', smooth=60, solid='Hull', shine=.06); cols = np.tile(color, (len(F), 1)); mid = P[F].mean(1); cols[(mid[:, 2] < -.672)] = np.clip(color*1.14, 0, 1); add_colored(s, P, F, *(lambda u, i: (u, i.reshape(-1)))(*np.unique(np.round(cols, 4), axis=0, return_inverse=True)))
    from scipy.spatial import cKDTree
    d = Cosa('Pintura', 'SmoothPlastic', smooth=60, shadow=False, shine=.06); K = cKDTree(P); r = random.Random(seed)
    def dab(c, size, col, turn=0., long=1., lift=.0):              # a dot of paint that follows the skin
        i = K.query(c)[1]; n = N[i]; p = P[i]; u = np.cross(n, (0, 1, 0)) if abs(n[1]) < .95 else np.cross(n, (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(n, u); u, w = u*math.cos(turn)+w*math.sin(turn), -u*math.sin(turn)+w*math.cos(turn); T = np.array([u*size*long, n*.022, w*size]).T; d.add(M.hull_points(ICO@T.T+p+n*lift), col)
    for sx in (-1, 1):
        for cy, cz, q in ((.56, .0, .085), (.47, .27, .065), (.42, -.14, .055), (.68, .24, .05)):
            i = K.query((sx*.36, cy, cz))[1]; c = P[i]; n = N[i]; u = np.cross(n, (0, 1, 0)); u /= np.linalg.norm(u); w = np.cross(n, u); col = (WHITE, c3(250, 210, 70), c3(236, 60, 120), c3(60, 120, 210))[r.randrange(4)]
            for k in range(6): a = k*math.pi/3; e = c+(u*math.cos(a)+w*math.sin(a))*q; dab(e, q*.42, col, a, 1.25)
            dab(c, q*.34, c3(250, 196, 50) if not np.allclose(col, c3(250, 210, 70)) else RED, lift=.006)
            for a in (.5, 2.6): e = c+(u*math.cos(a)+w*math.sin(a))*q*1.9; dab(e, q*.3, c3(60, 150, 80), a, 2.0)
        dab((sx*.13, .63, -.56), .03, c3(24, 20, 22)); dab((sx*.2, .56, -.5), .035, np.clip(color*.55+c3(240, 90, 110)*.45, 0, 1)); dab((sx*.05, .515, -.72), .024, color*.42, math.pi/2, 1.5)
    s2 = d; s2.add(bx(-.035, .035, .84, .865, -.14, .14), c3(30, 22, 22)); tail = [(.02*k*math.cos(k*1.3)*.9, .6+.02*math.sin(k*1.3)*1.6, .49+.012*k) for k in range(9)]; [s2.add(bar(a, b, .02, 5), color*.95) for a, b in zip(tail, tail[1:])]
    coin = M.cylinder(.02, .1, .1, 18, True).rotate((0, 90, 0)).translate((0, .895, 0)); s2.add(coin, GOLD); return [s, d]
def pedestal():
    s = Cosa('Peana', 'Limestone', smooth=30, solid='Hull'); s.add(lathe([(.74, 0), (.74, .05), (.7, .06), (.7, .17), (.74, .18), (.74, .22)], 28), WHITE); t = Cosa('AzulejosPeana', 'SmoothPlastic', smooth=24, shadow=False, shine=.1)
    for i in range(14): a = 2*math.pi*(i+.5)/14; n = np.array([math.cos(a), 0, math.sin(a)]); P, F, pal, CI = tiles(2.6, .95, .95); add_colored(t, spin(P*.105, math.atan2(-n[0], -n[2]), n*.688+np.array([0, .062, 0])), F, pal, CI)
    return [s, t]
# ------------------------------------------------------------- donors' wall and the boards of the week
def wall(w=50, h=20, d=1.3):
    s = Cosa('Muro', 'Plaster', smooth=30, solid='Hull'); tr = Cosa('MuroCantera', 'Limestone', smooth=34); az = Cosa('MuroAzulejos', 'SmoothPlastic', smooth=24, shadow=False, shine=.08); le = Cosa('MuroLetras', 'SmoothPlastic', smooth=30, shine=.05)
    top = [(w/2-w*t, h+2.6*math.sin(math.pi*t)**.8*(1+.22*math.sin(math.pi*t*3))) for t in np.linspace(0, 1, 41)]; s.add(one(*front(Polygon([(-w/2, 0), (w/2, 0)]+top), 0, d)), c3(246, 240, 226))
    tr.add(one(*front(LineString(top).buffer(.38, cap_style='flat', quad_segs=2), -.3, d+.3)), c3(36, 92, 160)); tr.add(one(bx(-w/2, w/2, 0, .55, -.45, d+.45)), STONE)
    for f in (-1, 1):
        for i in range(8): P, F, pal, CI = tiles(w/8-.25, 1.7, 1.55); p = spin(P, 0 if f < 0 else math.pi, (-w/2+(i+.5)*w/8, .6, -.02 if f < 0 else d+.02)); add_colored(az, p, F, pal, CI)
    for x in (-w/2, w/2):
        tr.add(one(bx(x-1.5, x+1.5, 0, 1.6, -.9, d+.9), bx(x-1.2, x+1.2, 1.5, h+1.2, -.6, d+.6), bx(x-1.55, x+1.55, h+1.1, h+1.5, -.95, d+.95), bx(x-1.35, x+1.35, h+1.5, h+1.8, -.75, d+.75)), STONE); tr.add(lathe([(.5, 0), (1.1, .6), (1.35, 1.4), (1.1, 2.3), (.5, 2.9), (.2, 3.3), (.08, 4.0)], 14, (x, h+1.75, d/2)), c3(36, 92, 160))
    for m in letters('LA COOPERACHA', 2.15, -.28, .1): le.add(m.translate((0, 18.95, 0)), c3(190, 40, 48))
    for x in (-12.2, 12.2): tr.add(one(*front(box2(x-10.7, 5.8, x+10.7, 18.3).difference(box2(x-10.1, 6.4, x+10.1, 17.7)), -.42, .1)), c3(222, 172, 66))
    for x in (-7.5, 0, 7.5):                                       # hearts between the boards and the tiles
        h_ = Polygon([(x+.9*math.sin(t)**3, 4.0+.075*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0, 2*math.pi, 21)[:-1]]); le.add(front(h_, -.2, .1)[0], c3(190, 40, 48))
    return [s, tr, az, le]
def boards():
    s = Cosa('Marco', 'Metal', smooth=30); h_ = Cosa('Postes', 'Metal', smooth=30, solid='Precise'); le = Cosa('LetrasTop', 'Neon', smooth=30, shadow=False); b = Cosa('Bulb', 'Neon', paint=True, smooth=60, shadow=False)
    for x in (-27, 27): h_.add(bx(x-.8, x+.8, 0, 28, -.8, .8), c3(34, 40, 58)); h_.add(bx(x-1.5, x+1.5, 0, .6, -1.5, 1.5), c3(50, 56, 76)); s.add(bx(x-1.0, x+1.0, 27.9, 28.4, -1.0, 1.0), GOLD)
    for x in (-8.75, 8.75): h_.add(bx(x-.4, x+.4, 0, 22.4, -.4, .4), c3(34, 40, 58))
    s.add(bx(-26.4, 26.4, 22.2, 27.4, -.6, .6), INK); s.add(one(*front(box2(-26.6, 22.0, 26.6, 27.6).difference(box2(-26.0, 22.6, 26.0, 27.0)), -.8, .8)), GOLD)
    for x, c in ((-17.5, c3(226, 66, 66)), (0, c3(244, 190, 50)), (17.5, c3(60, 160, 226))):
        s.add(one(*front(box2(x-8.3, 8.3, x+8.3, 21.3).difference(box2(x-7.75, 8.85, x+7.75, 20.75)), -.5, .5)), c); s.add(bx(x-7.8, x+7.8, 8.8, 20.8, -.2, .4), INK)
    for m in letters('TOP DE LA SEMANA', 2.9, -.85, -.55): le.add(m.translate((0, 23.35, 0)), c3(255, 206, 84))
    for i in range(30): x = -26.3+i*52.6/29; b.add(gem(x, 27.3, -.95, .55), c3(255, 226, 160)); b.add(gem(x, 22.3, -.95, .55), c3(255, 226, 160))
    star = Polygon([((2.3 if k % 2 == 0 else .95)*math.sin(k*math.pi/5), 30.3+(2.3 if k % 2 == 0 else .95)*math.cos(k*math.pi/5)) for k in range(10)]); le.add(front(star, -.35, .35)[0], c3(255, 206, 84)); s.add(bx(-.25, .25, 27.5, 29.6, -.2, .2), GOLD); return [h_, s, le, b]
def podium(n):
    h, c = {1: (3.6, c3(232, 184, 62)), 2: (2.5, c3(196, 202, 212)), 3: (1.7, c3(192, 122, 72))}[n]; s = Cosa('Podio', 'SmoothPlastic', smooth=30, solid='Hull', fine=True); s.add(one(bx(-4.3, 4.3, 0, h-.28, -4.3, 4.3), bx(-4.5, 4.5, 0, .3, -4.5, 4.5)), c3(240, 236, 226)); s.add(bx(-4.5, 4.5, h-.3, h, -4.5, 4.5), c)
    for m in letters(str(n), h*.56, -4.42, -4.2): s.add(m.translate((0, h*.17, 0)), c*.92)
    return [s]
# ------------------------------------------------------------- bollards, horses' rail, flag, plants, small things
def bollards(n, step=5.2):
    """a row along x, the first one at 0"""
    s = Cosa('Bolardos', 'Metal', smooth=34, solid='Precise')
    for i in range(n): s.add(lathe([(.55, 0), (.42, .3), (.36, 2.05), (.48, 2.2), (.3, 2.36)], 7, (i*step, 0, 0)), IRON); s.add(gem(i*step, 2.62, 0, .76, .66), GOLD)
    return [s]
def horse_rail():
    s = Cosa('Amarradero', 'Wood', smooth=30, solid='Precise'); r = random.Random(3)
    for x in (-13, -4.5, 4.5, 13): s.add(lathe([(.42, 0), (.38, 3.7), (.3, 3.9), (.1, 3.95)], 8, (x, 0, 0)), c3(122, 84, 50))
    s.add(bar((-13.6, 3.25, 0), (13.6, 3.3, 0), .25, 8), c3(142, 100, 60)); i = Cosa('Argollas', 'Metal', smooth=40)
    for x in (-10.5, -6.5, -1.5, 2, 7, 10.5): i.add(one(*front(curl(x, 2.75, .3, .09, 10), -.05, .05)).translate((0, 0, -.3)), c3(70, 70, 74))
    return [s, i]
def trough():
    s = Cosa('Abrevadero', 'Limestone', smooth=30, solid='Hull'); s.add(bx(-1.7, 1.7, 0, 2, -4, 4)-bx(-1.35, 1.35, .5, 2.5, -3.65, 3.65), STONE); s.add(one(bx(-1.85, 1.85, 1.8, 2.05, -4.15, 4.15)-bx(-1.35, 1.35, 1, 2.5, -3.65, 3.65)), WHITE); w = Cosa('Agua', 'Glass', paint=True, smooth=60, shadow=False, clear=.25, shine=.15); w.add(bx(-1.36, 1.36, 1.55, 1.7, -3.66, 3.66), c3(70, 166, 196)); return [s, w]
def flagpole():
    s = Cosa('BaseBandera', 'Limestone', smooth=30, solid='Hull'); s.add(lathe([(8.4, 0), (8.4, .55), (7.9, .6), (7.9, 1.15), (8.1, 1.2), (8.1, 1.45)], 32)-lathe([(7.5, 1.0), (7.5, 2)], 32), STONE); s.add(lathe([(3.6, .5), (3.6, 1.9), (3.3, 2.0), (3.3, 2.6), (3.5, 2.7), (3.5, 2.95)], 24), WHITE)
    g = Cosa('JardinBandera', 'Grass', smooth=40, shadow=False); g.add(lathe([(7.5, .6), (7.5, 1.25), (3.5, 1.45)], 28), c3(96, 142, 70)); f = Cosa('FloresBandera', 'SmoothPlastic', smooth=30)
    for ring_, (r, n) in enumerate(((6.8, 42), (5.7, 36), (4.6, 28))):
        for i in range(n): a = 2*math.pi*(i+ring_*.5)/n; c = ((20, 120, 74), (246, 244, 238), (206, 30, 44))[ring_]; f.add(hull(*[(r*math.cos(a)+.36*math.cos(k*math.pi/2), 1.95, r*math.sin(a)+.36*math.sin(k*math.pi/2)) for k in range(4)], (r*math.cos(a), 2.3, r*math.sin(a)), (r*math.cos(a), 1.3, r*math.sin(a))), c3(*c))
    p = Cosa('Asta', 'Metal', smooth=40, solid='Hull'); p.add(lathe([(.9, 2.9), (.9, 3.3), (.55, 3.6), (.5, 5), (.3, 47.5), (.3, 48)], 12), c3(232, 234, 236)); p.add(lathe([(.35, 47.9), (.75, 48.4), (.75, 49.0), (.35, 49.5), (.1, 50.6)], 12), GOLD); return [s, g, f, p]
def flag():
    """nine strips of cloth, one beside the other along +x from the pole (x = 0); each its own part, so that the phone can make them wave. 21 x 12"""
    W, H, n = 21., 12., 9; cols = (c3(0, 104, 71), c3(250, 250, 250), c3(206, 17, 38)); out = []; cx, cy = W/2, 0.
    R = 2.55; wreath = unary_union([Point(cx+R*math.cos(t), cy+R*math.sin(t)).buffer(.42, quad_segs=2) for t in np.linspace(math.pi*1.02, math.pi*1.98, 11)]); ribbon = box2(cx-.55, cy-R-.5, cx+.55, cy-R+.15)
    eagle = Polygon([(cx+x, cy+y) for x, y in ((-.5, -1.2), (-.2, -.5), (-1.0, -.2), (-1.9, .5), (-2.1, 1.3), (-1.75, 2.0), (-1.2, 1.5), (-.9, 2.25), (-.55, 1.6), (-.2, 2.2), (.1, 1.45), (.55, 1.95), (1.05, 1.9), (1.5, 1.45), (1.25, 1.35), (1.05, 1.1), (.9, .5), (1.3, -.1), (.9, -.5), (.5, -1.2))]).buffer(0)
    nopal = unary_union([Point(cx+x, cy+y).buffer(r, quad_segs=3) for x, y, r in ((0, -1.65, .55), (-.75, -1.45, .38), (.75, -1.45, .38))]); snake = LineString([(cx+1.35, cy+1.5), (cx+1.8, cy+1.0), (cx+1.4, cy+.55), (cx+1.9, cy+.1), (cx+1.5, cy-.4)]).buffer(.14)
    for i in range(n):
        x0, x1 = W*i/n, W*(i+1)/n; o = box2(x0, -H/2, x1, H/2); L = [(o, cols[i//3])]
        if i//3 == 1:
            for g, c in ((wreath, c3(44, 120, 62)), (ribbon, c3(206, 30, 40)), (nopal, c3(60, 140, 70)), (eagle, c3(122, 84, 46)), (snake, c3(90, 150, 60))):
                q = MultiPolygon(polys(g.intersection(o)))
                if not q.is_empty: L.append((q, c))
        s = Cosa('Tela%d' % (i+1), 'Fabric', smooth=40)
        for back in (0, 1): P, F, pal, CI = mosaic(o, L, 0, .05); P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1); P = P if not back else np.stack([P[:, 0], P[:, 1], -P[:, 2]], 1); add_colored(s, P, F if not back else F[:, ::-1], pal, CI)
        out.append(s)
    return out
def agave(seed):
    s = Cosa('Agave', 'Grass', smooth=30, join=False); r = random.Random(seed)
    for ring_, (n, tilt, l) in enumerate(((7, 24, 2.3), (6, 46, 2.5), (4, 68, 2.4))):
        for i in range(n): a = 360*(i+ring_*.5)/n+r.uniform(-8, 8); m = hull((0, 0, -.3), (0, 0, .3), (0, .16, 0), (l*.45, .02, -.42), (l*.45, .02, .42), (l*.45, .2, 0), (l, .1, 0)); s.add(m.rotate((0, 0, tilt)).rotate((0, a, 0)).translate((0, .1, 0)), c3(104, 150, 128)*r.uniform(.88, 1.08))
    return [s]
def bougainvillea(seed, color=c3(214, 40, 122)):
    import jardin; r = np.random.default_rng(seed); E = [jardin.egg((1.3*math.cos(a), 1.7+.5*r.random(), 1.3*math.sin(a)), (1.5, 1.35, 1.5)) for a in np.arange(5)*1.257]+[jardin.egg((0, 2.6, 0), (1.6, 1.4, 1.6))]; f = jardin.union_of(E) if hasattr(jardin, 'union_of') else (lambda p: np.minimum.reduce([e(p) for e in E]))
    return [jardin.crown('Bugambilia', f, (-3.4, .1, -3.4), (3.4, 4.6, 3.4), .42, 420, (c3(50, 94, 44), c3(96, 146, 62)), seed, ([color, color*1.14, color*.86], .5, .25), rough=(.3, .22))]
def nopal(seed):
    s = Cosa('Nopal', 'Grass', smooth=50, solid='Hull'); r = random.Random(seed); pads = [((0, 0, 0), 0, 0, 1.25)]
    for d in (-1, 0, 1): pads.append(((d*.75, 2.0-.25*abs(d), 0), d*-34+r.uniform(-6, 6), r.uniform(-30, 30), 1.0)); pads.append(((d*1.5, 3.5-.3*abs(d), .1*d), d*-24+r.uniform(-14, 14), r.uniform(-40, 40), .78))
    for (x, y, z), t, w, k in pads:
        m = ball(0, k*.95, 0, k*1.35, k*2.0, k*.34, n=12).rotate((0, w, t)).translate((x, y, z)); s.add(m, c3(92, 148, 84)*r.uniform(.9, 1.08))
        if y > 3: [s.add(ball(q, k*1.9, 0, .3, .42, n=6).rotate((0, w, t)).translate((x, y, z)), c3(206, 50, 80)) for q in (-.28, .28)]
    return [s]
def plaque():
    """a low stone with a field of tiles; the name of the plaza stands on it as text"""
    s = Cosa('Lapida', 'Limestone', smooth=30, solid='Hull'); s.add(one(*front(Polygon([(-5, 0), (5, 0), (5, 3.6)]+[(5*math.cos(t), 3.6+1.1*math.sin(t)) for t in np.linspace(0, math.pi, 15)][1:-1]+[(-5, 3.6)]), 0, 1.1)), STONE); s.add(bx(-5.3, 5.3, 0, .5, -.3, 1.4), WHITE); a = Cosa('LapidaAzulejos', 'SmoothPlastic', smooth=24, shadow=False, shine=.1)
    for y in (.65, 3.0): P, F, pal, CI = tiles(9.4, .75, .75); add_colored(a, P+np.array([0, y, 0]), F, pal, CI)
    return [s, a]
def shoeshine():
    """the chair of the bolero: a seat up on a box with brass foot rests, a little roof; whoever sits looks to -z"""
    s = Cosa('SillaBolero', 'Wood', smooth=30, solid='Hull'); s.add(one(bx(-1.5, 1.5, 0, 1.5, -1.2, 1.6), bx(-1.5, 1.5, 0, .7, -2.2, -1.2)), c3(120, 44, 40)); s.add(one(bx(-1.3, 1.3, 1.5, 2.42, -.5, 1.4), bx(-1.3, 1.3, 2.42, 5.3, .45, 1.4), bx(-1.5, -1.2, 2.42, 3.3, -.5, 1.4), bx(1.2, 1.5, 2.42, 3.3, -.5, 1.4)), c3(112, 72, 46)); m = Cosa('Laton', 'Metal', smooth=40); [m.add(one(bx(x-.28, x+.28, .7, 1.25, -1.9, -1.7), bx(x-.3, x+.3, 1.2, 1.35, -2.1, -1.4)), GOLD) for x in (-.6, .6)]; r = Cosa('TechoBolero', 'Fabric', smooth=20); [r.add(bar((x, 1.5, 1.5), (x, 7.6, 1.5), .08, 6), STEEL) for x in (-1.4, 1.4)]
    for i in range(6): x0, x1 = -1.8+.6*i, -1.2+.6*i; r.add(hull((x0, 7.9, 1.9), (x1, 7.9, 1.9), (x0, 7.0, -2.0), (x1, 7.0, -2.0), (x0, 7.8, 1.9), (x1, 7.8, 1.9), (x0, 6.9, -2.0), (x1, 6.9, -2.0)), RED if i % 2 else WHITE); r.add(front(Polygon([(x0, 7.0), (x1, 7.0), (x1, 6.6), ((x0+x1)/2, 6.42), (x0, 6.6)]), -2.05, -1.98)[0], WHITE if i % 2 else RED)
    return [s, m, r]
def domino():
    """a round table with four stools and a game on it"""
    s = Cosa('MesaDomino', 'Limestone', smooth=32, solid='Precise'); s.add(lathe([(.9, 0), (.9, .2), (.35, .4), (.35, 2.5), (1.9, 2.7), (1.95, 2.85), (1.9, 2.95)], 20), WHITE); [s.add(lathe([(.5, 0), (.4, .2), (.4, 1.34), (.75, 1.48), (.75, 1.62)], 12, (3.0*math.cos(a), 0, 3.0*math.sin(a))), STONE) for a in np.arange(4)*math.pi/2]
    g = Cosa('Fichas', 'SmoothPlastic', smooth=20); r = random.Random(2); x, z, d = -1.2, 0., 0
    for i in range(11): t = i/10; g.add(bx(-.17, .17, 2.95, 3.02, -.09, .09).rotate((0, (0, 90)[i % 4 == 3], 0)).translate((-1.3+2.6*t, 0, .5*math.sin(t*5))), c3(246, 242, 230))
    for a in np.arange(4)*math.pi/2: [g.add(bx(-.07, .07, 2.95, 3.25, -.17, .17).translate((1.55, 0, -.6+k*.4)).rotate((0, math.degrees(a), 0)), c3(246, 242, 230)) for k in range(4)]
    return taller_([s, g], (1, .77, 1))
def bin_():
    s = Cosa('Bote', 'Metal', smooth=34, solid='Hull'); g = Cosa('BoteAro', 'Metal', smooth=34); s.add(lathe([(.75, 0), (.75, .15), (.62, .2), (.8, 2.5), (.7, 2.5), (.55, .4)], 14), IRON); g.add(lathe([(.9, 2.4), (.95, 2.55), (.9, 2.7), (.72, 2.7), (.72, 2.5)], 14), GOLD); return [s, g]
def dress():
    """the skirt of the quinceanera: three rows of ruffles, belt at 2.72, hem just over the floor"""
    s = Cosa('Vestido', 'Fabric', smooth=50, join=False); P1, P2, T = c3(255, 132, 178), c3(255, 176, 206), c3(246, 212, 120)
    def row(y0, y1, r0, r1, waves, deep, color, turn=0.):
        o = Polygon([((r0*(1+deep*math.cos(waves*t)))*math.cos(t), (r0*(1+deep*math.cos(waves*t)))*math.sin(t)) for t in np.linspace(0, 2*math.pi, waves*6+1)[:-1]])
        m = mf.CrossSection([np.array(orient(o, 1.).exterior.coords[:-1], 'f8')]).extrude(y1-y0, 2, 0., (r1/r0, r1/r0)).rotate((-90, turn, 0)).translate((0, y0, 0)); s.add(m, color)
    row(.06, 1.28, 2.06, 1.30, 13, .050, P1); row(1.02, 2.06, 1.62, .92, 11, .055, P2, 9.); row(1.80, 2.80, 1.20, .50, 9, .060, P1, 17.)
    s.add(lathe([(.50, 2.66), (.53, 2.72), (.50, 2.80)], 14), T)
    for i in range(5): a = -.5+i*.5+math.pi*1.25; s.add(gem(1.28*math.cos(a), 1.72-.08*(i % 2), 1.28*math.sin(a), .34), T)
    return [s]
THINGS = dict(Vestido=dress, Banca=bench, Farol=lamp, Mastil15=lambda: mast(15), Mastil13=lambda: mast(13.5), PapelPaseo1=lambda: string(34, 2.0, seed=1), PapelPaseo2=lambda: string(34, 2.0, seed=2), PapelKiosko1=lambda: string(18.1, 1.5, seed=3), PapelKiosko2=lambda: string(18.1, 1.5, seed=4), PapelMercado1=lambda: string(29.4, 1.0, 2.4, holes=False, seed=5), PapelMercado2=lambda: string(29.4, 1.0, 2.4, holes=False, seed=6),
    CarroElotes=lambda: cart('elotes'), CarroRaspados=lambda: cart('raspados'), CarroChurros=lambda: cart('churros'), Globero=balloons, PuestoFrutas=lambda: stall('frutas', 1), PuestoSombreros=lambda: stall('sombreros', 2), PuestoBarro=lambda: stall('barro', 3), PuestoDulces=lambda: stall('dulces', 4), PuestoFlores=lambda: stall('flores', 5),
    Cochinito10=lambda: pig(c3(232, 148, 140), 1), Cochinito50=lambda: pig(c3(244, 176, 72), 2), Cochinito100=lambda: pig(c3(104, 186, 168), 3), Cochinito500=lambda: pig(c3(236, 130, 148), 4), Peana=pedestal, MuroDonadores=wall, TablerosTop=boards, Podio1=lambda: podium(1), Podio2=lambda: podium(2), Podio3=lambda: podium(3),
    BolardosN=lambda: bollards(47), BolardosO=lambda: bollards(55), BolardosM=lambda: bollards(9), Amarradero=horse_rail, Abrevadero=trough, Asta=flagpole, Bandera=flag, Agave1=lambda: agave(1), Agave2=lambda: agave(2), Bugambilia1=lambda: bougainvillea(3), Bugambilia2=lambda: bougainvillea(5, c3(226, 96, 40)), Nopal1=lambda: nopal(1), Lapida=plaque, Bolero=shoeshine, Domino=domino, Bote=bin_)
if __name__ == '__main__':
    from fundir import fuse
    for n, f in THINGS.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        for s in f(): b = fuse(s)[0]; print('%-16s %-16s %5d -> %5d %s' % (n, s.name, s.tris(), len(b['F']), 'OPEN %d' % closed(b['P'], b['F']) if closed(b['P'], b['F']) else ''))
