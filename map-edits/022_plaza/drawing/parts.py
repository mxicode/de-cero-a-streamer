# parts.py: everything new on the plaza, in studs of the map (x east, z south, y up). plaza.py runs it.
# ---------- colors
CREAM, ROSE, ROSE2, DARK, STONE, WHITE = (204,188,158), (190,136,116), (168,106,88), (108,94,88), (196,182,158), (246,244,238)
LAWN, LAWN2, HEDGE, IRON, WOOD = (98,148,72), (86,134,64), (52,98,46), (34,58,46), (120,80,48)
PAPEL = [(232,40,130), (250,130,30), (250,206,44), (30,182,190), (66,176,84), (138,66,178), (224,52,48), (44,112,214)]
X0, X1, Z0, Z1 = 546, 800, 52, 352; AX = 670; KX, KZ = 670, 172; FX, FZ = 748, 172; TX_, TZ_ = 592, 172; CZ = 264 # axis, kiosko, fountain (to the sea), big tree with the carts, front of the church
def circle(x, z, r, n=64): return Point(x, z).buffer(r, quad_segs=n//4)
def line(*p, w=8, cap='flat'): return LineString(p).buffer(w/2, cap_style=cap)
def octo(x, z, r): return Polygon([(x+r*math.cos(math.pi/8+i*math.pi/4), z+r*math.sin(math.pi/8+i*math.pi/4)) for i in range(8)])
# ---------- the floor
floor = unary_union([rect(X0, Z0, X1, Z1), rect(558, 44, 800, 52.1)])
SLAB(floor, -.3, Y, CREAM)
for x in range(X0+12, X1, 12): BB(x-.14, x+.14, Y-.05, Y+.012, Z0, Z1, (184,168,138))
for z in range(Z0+12, Z1, 12): BB(X0, X1, Y-.05, Y+.012, z-.14, z+.14, (184,168,138))
SLAB(rect(558, 44, 800, 51.4), .4, Y+.02, (204,200,190)); BB(558, 800, .5, .72, 44, 44.6, (226,224,218))
ring = lambda a, b: a.difference(b)
walk_ns, walk_we = rect(AX-15, 52, AX+15, 232), rect(X0, KZ-13, X1, KZ+13)
prom = ring(rect(X0, Z0, X1, Z1), rect(X0+12, Z0+12, X1-12, Z1-12))
SLAB(prom, Y-.1, Y+.03, ROSE)
for g, along in ((walk_ns, 1), (walk_we, 0)): SLAB(g, Y-.1, Y+.05, ROSE)
def diamond(x, z, r, c, y=Y+.07): SLAB(Polygon([(x-r, z), (x, z-r), (x+r, z), (x, z+r)]), Y, y, c)
for z in range(64, 232, 12):
    if abs(z-KZ) > 34: diamond(AX, z, 5.2, CREAM); diamond(AX, z, 2.6, ROSE2, Y+.09); [diamond(AX+s*10.5, z+6, 2.4, ROSE2) for s in (-1, 1)]
for x in range(560, 800, 12):
    if abs(x-KX) > 32 and abs(x-FX) > 22 and abs(x-TX_) > 22: diamond(x, KZ, 5.2, CREAM); diamond(x, KZ, 2.6, ROSE2, Y+.09); [diamond(x+6, KZ+s*9, 2.2, ROSE2) for s in (-1, 1)]
for x0, x1, z0, z1 in ((AX-15.6, AX-14.6, 52, 232), (AX+14.6, AX+15.6, 52, 232), (X0, X1, KZ-13.6, KZ-12.6), (X0, X1, KZ+12.6, KZ+13.6)): BB(x0, x1, Y, Y+.06, z0, z1, DARK)
# ---------- open places: round the kiosko, round the fountain, the church's forecourt, donors, weekly top, market, flag
RK, RF = 35, 23
ATRIO = rect(AX-49, 224, AX+49, CZ+2)
DON, TOP, MERC, FLAG = (600, 99), (742, 99), rect(560, 220, 619, 338), (755, 288)
rooms = [circle(KX, KZ, RK), circle(FX, FZ, RF), circle(TX_, TZ_, RF), ATRIO.buffer(3), rect(569, 73, 632, 126), rect(708, 73, 787, 126), MERC.buffer(3), circle(*FLAG, 20), rect(AX-43, CZ, AX+50, 352)]
paths = [walk_ns, walk_we] + [line((KX, KZ), q, w=9) for q in ((556, 222), (790, 226))] + [line((FLAG[0], FLAG[1]), q, w=8) for q in ((714, 230), (790, 230), (716, 340), (790, 340))] + [line((AX, 99), (620, 99), w=17), line((AX, 99), (712, 99), w=17), line((600, 120), (TX_, TZ_), w=8), line((745, 120), (FX, FZ), w=8), line((FX, FZ), FLAG, w=8), line((TX_, TZ_), (588, 222), w=8)]
beds = rect(X0+13, Z0+13, X1-13, Z1-13).difference(unary_union(rooms+paths)).buffer(-3).buffer(3, quad_segs=8)
beds = [b for b in polys(beds) if b.area > 90]
# round places on the floor
for cx, cz, r in ((KX, KZ, RK-2), (FX, FZ, RF-1.5), (TX_, TZ_, RF-1.5), (*FLAG, 18)):
    c = circle(cx, cz, r); SLAB(c, Y-.1, Y+.10, CREAM)
    SLAB(ring(c, circle(cx, cz, r-2)), Y, Y+.12, DARK); SLAB(ring(circle(cx, cz, r-3.5), circle(cx, cz, r-7)), Y, Y+.12, ROSE)
    k = 16 if r > 30 else 12
    for i in range(k):
        a = 2*math.pi*i/k; SLAB(Polygon([(cx+(r-8)*math.cos(a-.09), cz+(r-8)*math.sin(a-.09)), (cx+(r-8)*math.cos(a+.09), cz+(r-8)*math.sin(a+.09)), (cx+r*.36*math.cos(a), cz+r*.36*math.sin(a))]), Y, Y+.13, ROSE2 if i % 2 else DARK)
for cx, cz, w, d, k_, c_ in ((*DON, 62, 52, 'heart', (186,60,64)), (TOP[0]+5, TOP[1], 78, 52, 'star', (206,156,60))):
    SLAB(rect(cx-w/2, cz-d/2, cx+w/2, cz+d/2), Y-.1, Y+.06, (214,202,178)); q = rect(cx-w/2+1.5, cz-d/2+1.5, cx+w/2-1.5, cz+d/2-1.5); SLAB(ring(q, q.buffer(-1.3, join_style='mitre')), Y, Y+.09, (36,92,160)); SLAB(ring(q.buffer(-2.4, join_style='mitre'), q.buffer(-3.0, join_style='mitre')), Y, Y+.09, (36,92,160))
    for i in range(int((w-10)/6)+1):
        for j in range(int((d-10)/6)+1):
            px, pz = cx-w/2+6+i*(w-12)/int((w-10)/6), cz-d/2+6+j*(d-12)/int((d-10)/6)
            if (i+j) % 2 == 0: diamond(px, pz, 2.2, ROSE, Y+.09)
    sx, sz = cx+(13 if k_ == 'heart' else -22), cz; SLAB(circle(sx, sz, 11), Y, Y+.10, (232,224,204)); SLAB(ring(circle(sx, sz, 11), circle(sx, sz, 10)), Y, Y+.12, (36,92,160))
    SLAB(unary_union([circle(sx-.1, sz-2.9, 3.7), circle(sx-.1, sz+2.9, 3.7), Polygon([(sx-2.3, sz-5.9), (sx-2.3, sz+5.9), (sx-8.2, sz)]), rect(sx-2.4, sz-4, sx, sz+4)]) if k_ == 'heart' else Polygon([(sx+(8.4 if i % 2 == 0 else 3.5)*math.cos(i*math.pi/5), sz+(8.4 if i % 2 == 0 else 3.5)*math.sin(i*math.pi/5)) for i in range(10)]), Y, Y+.13, c_)
# ---------- beds: curb, lawn, hedge, flowers
def flowers(g, step, cols, size=1.5, y=1.5):
    x0, z0, x1, z1 = g.bounds; x = x0
    while x < x1:
        z = z0
        while z < z1:
            px, pz = x+rnd.uniform(-.5, .5)*step, z+rnd.uniform(-.5, .5)*step
            if g.contains(Point(px, pz)): s = size*rnd.uniform(.8, 1.25); BALLS(px, y, pz, s, s*.8, s, cols[int((px*.13+pz*.11)) % len(cols)] if rnd.random() < .8 else rnd.choice(cols))
            z += step
        x += step
trees = []; benches = []; lamps = []
for b in beds:
    SLAB(ring(b, b.buffer(-1, join_style='mitre')), Y-.1, 1.5, STONE); SLAB(b.buffer(-.9), Y-.1, 1.15, LAWN)
    inner = b.buffer(-2.2); H = ring(inner, inner.buffer(-1.5)); SLAB(H, 1, 2.9, HEDGE)
    f = ring(inner.buffer(-1.7), inner.buffer(-4.2)); flowers(f, 2.1, PAPEL[:3]+[(240,240,235), (224,52,48)], 1.35, 1.5)
    core = b.buffer(-7)
    # a wavy middle of a lighter green
    if not core.is_empty: SLAB(core.buffer(-3).buffer(3), 1, 1.19, LAWN2)
    for q in polys(core):
        pts = []; 
        for _ in range(900):
            x0, z0, x1, z1 = q.bounds; p = Point(rnd.uniform(x0, x1), rnd.uniform(z0, z1))
            if q.contains(p) and not (abs(p.x-AX) < 34 and p.y < 132) and all(p.distance(o) > 19 for o in pts) and all(math.hypot(p.x-t[0], p.y-t[1]) > 17 for t in trees): pts.append(p)
        trees += [(p.x, p.y) for p in pts]
    e = b.exterior; L = e.length; k = max(2, int(L/26))
    for i in range(k):
        for what, off in ((benches, .25), (lamps, .75)):
            d = L*(i+off)/k; p, q = e.interpolate(d), e.interpolate((d+.6) % L); t = math.atan2(q.y-p.y, q.x-p.x)
            for s in (1, -1):
                nx, nz = -math.sin(t)*s, math.cos(t)*s
                if not b.contains(Point(p.x+nx, p.y+nz)): what.append((p.x+nx*(2.1 if what is benches else -1.5), p.y+nz*(2.1 if what is benches else -1.5), math.atan2(-nx, -nz))); break
def laurel(x, z, s=1):
    h = rnd.uniform(7, 8.5)*s; CONE(x, 1, z, .95*s, .6*s, h, (104,80,58), n=10); g = rnd.choice([(64,116,50), (74,126,56), (58,106,48)])
    for i in range(6): a = i*math.pi/3+rnd.random(); r = 4.6*s; k = rnd.uniform(.9, 1.1); BALLS(x+r*math.cos(a), h+4.0*s+rnd.uniform(-.7, .7), z+r*math.sin(a), 9.5*s*k, 7.8*s*k, 9.5*s*k, tuple(int(c*rnd.uniform(.92, 1.08)) for c in g))
    BALLS(x, h+6.8*s, z, 11*s, 8.5*s, 11*s, tuple(int(c*1.1) for c in g))
def tabachin(x, z, s=1):
    h = 8.5*s; CONE(x, 1, z, .95*s, .55*s, h, (118,92,70), n=10)
    for i in range(5): a = i*1.257+rnd.random()*.5; ROD((x, h*.72, z), (x+6*s*math.cos(a), h+2.6*s, z+6*s*math.sin(a)), .3*s, (118,92,70))
    for i in range(9): a = i*.698+rnd.random()*.4; r = 7.2*s*(1 if i % 2 else .62); BALLS(x+r*math.cos(a), h+3.1*s+rnd.uniform(-.3, .5), z+r*math.sin(a), 8.6*s, 3.6*s, 8.6*s, (92,142,58))
    for i in range(46): a, r = rnd.random()*6.283, math.sqrt(rnd.random())*10.5*s; k = rnd.uniform(2.0, 3.3)*s; BALLS(x+r*math.cos(a), h+4.9*s-r*.11+rnd.uniform(-.2, .3), z+r*math.sin(a), k, k*.55, k, rnd.choice([(222,62,28), (236,88,34), (206,44,30), (240,110,48)]))
for i, (x, z) in enumerate(trees): (tabachin if i % 5 in (1, 3) else laurel)(x, z, rnd.uniform(.86, 1.05))
def bench(x, z, yaw):
    with At(x, Y, z, yaw):   # one sits looking to +z of this place
        for k in range(4): B(0, 1.55, -.55+k*.42, 6, .16, .3, WHITE)
        for k in range(4): B(0, 2.0+k*.42, -.86-k*.07, 6, .3, .14, WHITE)
        for s in (-1, 0, 1): B(s*2.7, .8, .5, .22, 1.6, .22, WHITE); B(s*2.7, 1.6, -.8, .22, 3.2, .22, WHITE)
        for s in (-1, 1): B(s*2.9, 2.35, -.05, .2, .2, 1.5, WHITE)
def lamp(x, z):
    CONE(x, 1, z, .8, .5, 1.3, IRON, n=8); CY(x, 2.2, z, .24, 8.6, IRON, n=8); BALLS(x, 12.0, z, 1.5, 1.7, 1.5, (255,240,204), glow=.55)
    for s in (-1, 1): ROD((x, 9.6, z), (x+1.7*s, 9.9, z), .12, IRON); BALLS(x+1.7*s, 10.7, z, 1.25, 1.4, 1.25, (255,240,204), glow=.55)
for x, z, t in benches: bench(x, z, t)
for x, z, t in lamps: lamp(x, z)
# ---------- fountain
with At(FX, Y, FZ, size=.94):
    SLAB(ring(circle(0, 0, 14), circle(0, 0, 9)), 0, .35, STONE); SLAB(ring(circle(0, 0, 11.6), circle(0, 0, 10.2)), .2, 2.7, WHITE); SLAB(ring(circle(0, 0, 12), circle(0, 0, 9.9)), 2.6, 3.05, STONE)
    for i in range(44): a = 2*math.pi*i/44; B(11.65*math.cos(a), 1.5, 11.65*math.sin(a), .2, 1.3, 1.5, (34,92,168) if i % 2 else (246,246,240), yaw=-a)
    CY(0, .3, 0, 10.3, 1.9, (84,176,206), n=40); CONE(0, .3, 0, 2.6, 1.5, 4.6, STONE); CONE(0, 4.7, 0, 1.6, 6.2, 1.5, WHITE, n=28); CY(0, 6.1, 0, 5.7, .18, (120,200,224), n=28); CONE(0, 6, 0, 1.3, .9, 3, STONE); CONE(0, 8.8, 0, .9, 3.5, 1.1, WHITE); CY(0, 9.8, 0, 3.1, .18, (120,200,224)); CONE(0, 9.8, 0, .8, .3, 1.6, STONE); BALLS(0, 11.7, 0, 1.3, 1.3, 1.3, WHITE)
    CONE(0, 2.3, 0, 7.3, 6.2, 3.9, (205,236,248), n=36, tr=.55); CONE(0, 6.2, 0, 4.3, 3.5, 3.7, (205,236,248), n=28, tr=.5)
    for i in range(12):
        a = 2*math.pi*i/12
        for k in range(7): t = k/6; r = 9.4-5.4*t; BALLS(r*math.cos(a), 2.3+5.4*math.sin(math.pi*t*.86), r*math.sin(a), .55, .75, .55, (214,240,250), tr=.25)
# ---------- kiosko with the banda
with At(KX, Y, KZ, size=.84):
    o = lambda r: octo(0, 0, r)
    SLAB(o(17.4), 0, .7, DARK); SLAB(o(15.6), .5, 3.5, STONE); SLAB(o(16.1), 3.3, 3.8, WHITE); SLAB(o(14.6), 3.7, 3.86, (184,92,70))
    for s in (1, -1):
        for k in range(5): BB(-4.5, 4.5, 0, 3.6-.7*k, min(s*14.5, s*(15.9+1.2*k)), max(s*14.5, s*(15.9+1.2*k)), STONE)
    C8 = [(13.6*math.cos(math.pi/8+i*math.pi/4), 13.6*math.sin(math.pi/8+i*math.pi/4)) for i in range(8)]
    for i, (x, z) in enumerate(C8):
        CY(x, 3.8, z, .62, .9, WHITE, n=10); CY(x, 4.6, z, .34, 9.6, WHITE, n=10); CY(x, 13.6, z, .7, .7, WHITE, n=10)
        x2, z2 = C8[(i+1) % 8]; mid = ((x+x2)/2, (z+z2)/2); a = math.atan2(z2-z, x2-x); L = math.hypot(x2-x, z2-z)
        if abs(mid[0]) > 2:
            for y in (4.3, 6.4): ROD((x, y, z), (x2, y, z2), .16, (36,110,74))
            for k in range(1, 12): t = k/12; ROD((x+(x2-x)*t, 4.3, z+(z2-z)*t), (x+(x2-x)*t, 6.4, z+(z2-z)*t), .09, (36,110,74))
        B(mid[0], 13.7, mid[1], L, 1.0, .25, WHITE, yaw=-a)
        for k in range(9): t = (k+.5)/9; BALLS(x+(x2-x)*t, 13.1, z+(z2-z)*t, 1.15, 1.0, .3, (36,110,74), yaw=-a)
    R8 = [(17.3, 14.2), (16.9, 15.0), (12.5, 17.3), (8.4, 20.4), (5.6, 23.6)]
    for (r0, y0), (r1, y1) in zip(R8, R8[1:]):
        f, col = [], []
        for i in range(8):
            a, b_ = math.pi/8+i*math.pi/4, math.pi/8+(i+1)*math.pi/4; A, B_, C_, D = [r0*math.cos(a), y0, r0*math.sin(a)], [r0*math.cos(b_), y0, r0*math.sin(b_)], [r1*math.cos(b_), y1, r1*math.sin(b_)], [r1*math.cos(a), y1, r1*math.sin(a)]
            f += [[A, D, C_], [A, C_, B_]]; c = rgb((186,62,46) if y0 > 14.5 else WHITE); col += [[c]*3]*2
            if y0 > 14.5: ROD(A, D, .2, (236,226,206))
        put(go(np.array(f)), np.array(col))
    SLAB(o(16.9), 14.0, 14.2, (226,214,190)); CONE(0, 23.4, 0, 4.6, 4.6, .5, WHITE, n=8, turn=math.pi/8); CONE(0, 23.8, 0, 3.3, 3.3, 2.6, WHITE, n=8, turn=math.pi/8); CONE(0, 26.2, 0, 4.3, 4.3, .4, WHITE, n=8, turn=math.pi/8); DOME(0, 26.5, 0, 3.7, 3.1, (186,62,46), n=16); CY(0, 29.4, 0, .18, 2.6, (226,178,66), n=8); BALLS(0, 31, 0, 1, 1, 1, (226,178,66))
banda = {}
for r in ws_people:
    k = P.name(r)
    if k in ('Canta', 'Trompeta', 'Trompeta2', 'Tarola', 'Tambora', 'Clarinete', 'Tuba') and 'Carril' in P.path(r): banda.setdefault(k, []).append(r)
def stand(r, x, y, z, look, size=1):
    """a person of the map, looking along (dx, dz)"""
    R = P.props[next(q for q in P.below(r) if P.name(q) == 'Camisa')]['CFrame'][0]; f = -R[:, 2]; have, want = math.atan2(f[0], f[2]), math.atan2(look[0], look[1]); Thing(P, r).put(x, y, z, want-have, size)
spots = {'Canta': [(0, -8)], 'Trompeta': [(-5.5, -4.5)], 'Trompeta2': [(5.5, -4.5)], 'Clarinete': [(-9, 0), (9, 0)], 'Tarola': [(-3.5, 3)], 'Tambora': [(3.5, 3)], 'Tuba': [(0, 8)]}
for k, l in spots.items():
    for r, (x, z) in zip(banda.get(k, []), l): stand(r, KX+x*.84, Y+3.86*.84, KZ+z*.84, (x*.25, -1))
print('banda', {k: len(v) for k, v in banda.items()})
# ---------- papel picado: strings of it between two points
def papel(p, q, sag=1.6, step=1.75, w=1.5, h=1.25):
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q-p); k = int(L/step); at = lambda t: p+(q-p)*t-np.array([0, sag*4*t*(1-t), 0]); a = -math.atan2(q[2]-p[2], q[0]-p[0])
    for i in range(8): ROD(at(i/8), at((i+1)/8), .05, (90,80,70))
    c0 = rnd.randrange(8)
    for i in range(k): m = at((i+.5)/k); B(m[0], m[1]-h/2, m[2], w, h, .06, PAPEL[(i+c0) % 8], yaw=a, pitch=rnd.uniform(-.25, .25))
def mast(x, z, h=15):
    CONE(x, Y, z, .7, .5, 1, IRON, n=8); CY(x, Y+1, z, .2, h-1, IRON, n=8); BALLS(x, Y+h+.3, z, .9, .9, .9, (226,178,66))
for i in range(12):
    a = math.pi/12+i*math.pi/6; x, z = KX+(RK-2.5)*math.cos(a), KZ+(RK-2.5)*math.sin(a); mast(x, z, 13.5); papel((KX+13.6*math.cos(a), 13.4, KZ+13.6*math.sin(a)), (x, Y+13.4, z))
for z in (76, 92, 108, 124, 215, 223):
    for s in (-1, 1): mast(AX+s*17, z, 15)
    papel((AX-17, Y+15, z), (AX+17, Y+15, z), 2)
# ---------- church: front at z = CZ, looking north
W1, W2, GLASSY, GOLD, BELL = WHITE, (226,220,206), (54,84,132), (214,166,62), (150,112,52)
def window(x, y0, w, h, z, face_z=-1, col=GLASSY):
    """a tall window with a round top in a wall that looks to -z (z = plane of the wall)"""
    FACE(ring(arch(x, y0-.5, w+1.5, h+1.3), arch(x, y0, w, h)), z-.45, z+.1, W2); FACE(arch(x, y0, w, h), z-.12, z+.05, col)
    for s in (-.25, .25): B(x+s*w, y0+(h-w/2)/2, z-.16, .16, h-w/2, .12, W2)
    for k in (1, 2, 3): B(x, y0+k*(h-w/2)/3, z-.16, w, .16, .12, W2)
def cornice(x0, x1, y, z0, z1, h=1.1, d=.7, c=W2): BB(x0-d, x1+d, y, y+h*.55, z0-d, z1+d, c); BB(x0-d*1.5, x1+d*1.5, y+h*.5, y+h, z0-d*1.5, z1+d*1.5, W1)
def balustrade(p, q, y, h=2.6, post=True):
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q-p); k = max(2, int(L/1.25)); a = -math.atan2(q[1]-p[1], q[0]-p[0]); m = (p+q)/2
    for yy, t in ((y+.15, .35), (y+h-.15, .42)): B(m[0], yy, m[1], L, t, .8, W1, yaw=a)
    for i in range(k): c = p+(q-p)*(i+.5)/k; CONE(c[0], y+.3, c[1], .2, .32, (h-.5)/2, W1, n=7); CONE(c[0], y+.3+(h-.5)/2, c[1], .32, .2, (h-.5)/2, W1, n=7)
    if post:
        for c in (p, q): B(c[0], y+h/2+.1, c[1], 1.3, h+.2, 1.3, W1); B(c[0], y+h+.3, c[1], 1.6, .3, 1.6, W2); BALLS(c[0], y+h+1.1, c[1], 1.3, 1.4, 1.3, W1)
with At(AX, Y, CZ, size=1.2):
    G = 2.0 # the church stands this much higher than the plaza
    # forecourt with steps and balustrade
    SLAB(rect(-41, -32, 41, 2), 0, G, STONE); SLAB(rect(-40, -31, 40, 1), G-.1, G+.05, (222,212,190))
    for i in range(-6, 7):
        for j in range(5):
            if (i+j) % 2 == 0: SLAB(Polygon([(i*6-3, -28+j*6), (i*6, -31+j*6), (i*6+3, -28+j*6), (i*6, -25+j*6)]), G, G+.08, (150,138,126))
    for k in range(4): BB(-16-k*.0, 16, 0, G-.5*k, -32-1.3*(k+1), -32-1.3*k, STONE)
    for s in (-1, 1): balustrade((s*17, -31.3), (s*40.3, -31.3), G); balustrade((s*40.3, -31.3), (s*40.3, 1), G)
    # nave
    BB(-22, 22, G, 32, 0, 60, W1); BB(-22.5, 22.5, G, G+2.2, -.5, 60, W2)
    FACE(Polygon([(-22, 32), (22, 32), (0, 43)]), 2, 60, W1)
    roof = [[[-23, 31.6, 1.5], [0, 43.4, 1.5], [0, 43.4, 61]], [[-23, 31.6, 1.5], [0, 43.4, 61], [-23, 31.6, 61]], [[23, 31.6, 1.5], [23, 31.6, 61], [0, 43.4, 61]], [[23, 31.6, 1.5], [0, 43.4, 61], [0, 43.4, 1.5]]]
    put(go(np.array(roof)), rgb((186,92,66)))
    for z in range(6, 60, 3): ROD((-23, 31.9, z), (0, 43.7, z), .16, (164,76,54)); ROD((23, 31.9, z), (0, 43.7, z), .16, (164,76,54))
    # front: a wall higher than the roof, with the gable
    FACE(Polygon([(-22, 30), (22, 30), (22, 33), (14.5, 33), (9, 38.5), (4.5, 44.2), (0, 46), (-4.5, 44.2), (-9, 38.5), (-14.5, 33), (-22, 33)]), 0, 2.2, W1)
    for a_, b_ in (((-14.8, 33.2), (-9, 39)), ((-9, 39), (-4.6, 44.7)), ((-4.6, 44.7), (0, 46.6)), ((0, 46.6), (4.6, 44.7)), ((4.6, 44.7), (9, 39)), ((9, 39), (14.8, 33.2))): ROD((a_[0], a_[1], .6), (b_[0], b_[1], .6), .55, W2)
    BB(-1.1, 1.1, 46, 47.6, .2, 2, W2); B(0, 51, 1, .8, 7, .8, W1); B(0, 52.2, 1, 4.2, .8, .8, W1)
    CONE(0, 0, 0, 0, 0, 0, W1) if False else None
    FACE(ring(circle(0, 37.6, 3.2), circle(0, 37.6, 2.4)), -.5, .1, GOLD); FACE(circle(0, 37.6, 2.4), -.2, .1, (170,40,48))
    FACE(unary_union([circle(-.62, 38.1, .85), circle(.62, 38.1, .85), Polygon([(-1.38, 37.75), (1.38, 37.75), (0, 36.0)])]), -.4, 0, GOLD)
    for x in (-21, -8.2, 8.2, 21): BB(x-1.1, x+1.1, G, 30.4, -.9, .3, W1); BB(x-1.5, x+1.5, G, G+2.6, -1.3, .3, W2); BB(x-1.4, x+1.4, 28.6, 29.6, -1.2, .3, W2)
    cornice(-22, 22, 17.2, 0, 1); cornice(-22, 22, 30, 0, 1.5, 1.5, .9)
    for s in (-1, 1): balustrade((s*15.6, .6), (s*21.6, .6), 33, 2.4, post=False); B(s*21.4, 35.2, .8, 1.8, 4.4, 1.8, W1); BALLS(s*21.4, 38.3, .8, 1.9, 2.2, 1.9, W1)
    # portal: round arch with columns, two doors beside it, three tall windows above
    FACE(ring(arch(0, G, 11.4, 15), arch(0, G, 8.6, 13.2)), -1.0, .1, W2); FACE(arch(0, G, 8.6, 13.2), -.1, .1, (104,66,38))
    for s in (-1, 1):
        for k in range(3): B(s*2.1, G+1.9+k*2.9, -.2, 2.9, 2.3, .25, (128,84,50))
        CY(s*6.6, G, -1.7, .95, 1.6, W2); CY(s*6.6, G+1.5, -1.7, .66, 9.8, W1); CY(s*6.6, G+11.2, -1.7, .95, .9, W2)
        FACE(ring(arch(s*14.6, G, 6.6, 10.6), arch(s*14.6, G, 5, 9.4)), -.6, .1, W2); FACE(arch(s*14.6, G, 5, 9.4), -.1, .1, (104,66,38)); B(s*14.6, G+3.6, -.16, .16, 7, .2, (70,44,26))
    B(0, G+4.6, -.3, .2, 9, .2, (70,44,26))
    for x, w, h in ((-14.6, 4.6, 9.2), (0, 5.4, 10), (14.6, 4.6, 9.2)): window(x, 19, w, h, 0)
    # tower, to the left of whoever looks at the church
    TX, TZ = 31, 6.5
    def body(w, y0, y1, ch=None): BB(TX-w/2, TX+w/2, y0, y1, TZ-w/2, TZ+w/2, W1)
    body(17, G, 35); BB(TX-8.9, TX+8.9, G, G+2.2, TZ-8.9, TZ+8.9, W2); cornice(TX-8.5, TX+8.5, 17.2, TZ-8.5, TZ+8.5); cornice(TX-8.5, TX+8.5, 34, TZ-8.5, TZ+8.5, 1.6, .9)
    for s in (-1, 1): BB(TX+s*7.4-1.1, TX+s*7.4+1.1, G, 34, TZ-9.2, TZ-8, W1)
    FACE(ring(arch(TX, G, 7, 11.6), arch(TX, G, 5.4, 10.4)), TZ-9.1, TZ-8.4, W2); FACE(arch(TX, G, 5.4, 10.4), TZ-8.65, TZ-8.4, (104,66,38)); window(TX, 20.5, 4.4, 9, TZ-8.5)
    for a_, b_ in (((-7.9, -7.9), (7.9, -7.9)), ((7.9, -7.9), (7.9, 7.9)), ((7.9, 7.9), (-7.9, 7.9)), ((-7.9, 7.9), (-7.9, -7.9))): balustrade((TX+a_[0], TZ+a_[1]), (TX+b_[0], TZ+b_[1]), 35.6, 2.4)
    def belfry(w, y0, y1, aw, bell):
        t = w/2
        for q in range(4):
            with At(TX, 0, TZ, q*math.pi/2): FACE(ring(rect(-t, y0, t, y1), arch(0, y0+2, aw, y1-y0-4)), -t, -t+1.5, W1); FACE(ring(arch(0, y0+1.6, aw+1.4, y1-y0-3.2), arch(0, y0+2, aw, y1-y0-4)), -t-.35, -t+.1, W2)
        for a_ in (-1, 1):
            for b_ in (-1, 1): BB(TX+a_*t-1, TX+a_*t+1, y0, y1, TZ+b_*t-1, TZ+b_*t+1, W1)
        BB(TX-t, TX+t, y0, y0+.6, TZ-t, TZ+t, W2)
        if bell: CONE(TX, y0+5.4, TZ, 2.5, 1.2, 3.4, BELL, n=18); ROD((TX-4, y0+9.3, TZ), (TX+4, y0+9.3, TZ), .3, (90,64,40)); BALLS(TX, y0+5.2, TZ, .9, .9, .9, (90,70,40))
    belfry(13.6, 35.6, 51, 6.2, True); cornice(TX-6.8, TX+6.8, 51, TZ-6.8, TZ+6.8, 1.5, .8)
    for a_ in (-1, 1):
        for b_ in (-1, 1): CONE(TX+a_*6.4, 52.4, TZ+b_*6.4, .9, .5, 1.6, W1, n=8); BALLS(TX+a_*6.4, 54.8, TZ+b_*6.4, 1.5, 1.7, 1.5, W1)
    belfry(10.4, 52.4, 64, 4.6, False); cornice(TX-5.2, TX+5.2, 64, TZ-5.2, TZ+5.2, 1.3, .7); CONE(TX, 65.2, TZ, 5.3, 5.3, 1.6, W1, n=16); DOME(TX, 66.8, TZ, 5.5, 6.4, (236,232,222), n=24, ribs=(206,200,188)); CONE(TX, 72.8, TZ, 1.5, 1.5, 3, W1, n=8); DOME(TX, 75.8, TZ, 1.8, 1.9, (236,232,222), n=12); B(TX, 80, TZ, .5, 5, .5, W1); B(TX, 80.8, TZ, 2.8, .5, .5, W1)
    # aisles and the sides
    for s, x0, x1, z0 in ((-1, -33, -22, 12), (1, 22, 34, 18)):
        BB(x0, x1, G, 17, z0, 53, W1); cornice(x0, x1, 17, z0, 53, 1.2, .6); SLAB(rect(x0+.5, z0+.5, x1-.5, 52.5), 18, 18.15, (214,206,190))
        xs = x0 if s < 0 else x1
        balustrade((xs-s*.2, z0), (xs-s*.2, 53), 18.1, 2)
        for z in range(z0+6, 53, 11):
            with At(xs, 0, z, math.pi/2 if s < 0 else -math.pi/2): window(0, 6, 3.6, 7.5, 0)
        for z in range(18, 58, 12):
            with At(s*22, 0, z, math.pi/2 if s < 0 else -math.pi/2): window(0, 20.5, 3.4, 7, 0)
    CY(0, G, 60, 11.6, 22, W1, n=30); DOME(0, G+22, 60, 11.9, 5, (186,92,66), n=30)
    SLAB(rect(-34, 0, 35, 60), 0, G, STONE)
# ---------- donors: wall with two boards, four piggy banks
def pig(x, z, s, yaw, body, price):
    with At(x, Y, z, yaw):   # looks to -z
        CY(0, 0, 0, s*.62, .9, (36,92,160), n=24); SLAB(ring(circle(0, 0, s*.62), circle(0, 0, s*.5)), .9, 1.05, (246,246,240)); y = 1+s*.5
        for a_ in (-1, 1):
            for b_ in (-1, 1): CONE(a_*s*.2, .9, b_*s*.22, s*.09, s*.1, s*.24, body, n=10)
        put(go(FINE*np.array([s*.72, s*.68, s*.95])+np.array([0, y, 0])), rgb(body)); BALLS(0, y+s*.06, -s*.48, s*.44, s*.42, s*.36, body); CONE(0, 0, 0, 0, 0, 0, body) if False else None
        ROD((0, y+s*.02, -s*.6), (0, y+s*.02, -s*.72), s*.1, tuple(int(c*.9) for c in body))
        for a_ in (-1, 1):
            B(a_*s*.04, y+s*.02, -s*.725, s*.035, s*.05, .05, (90,40,40)); BALLS(a_*s*.12, y+s*.14, -s*.62, s*.06, s*.07, s*.05, (30,24,24)); WEDGE(a_*s*.16, y+s*.27, -s*.42, s*.13, s*.16, s*.06, tuple(int(c*.92) for c in body), pitch=-.3)
            for k, c in ((0, PAPEL[2]),): BALLS(a_*s*.345, y+.04*s, .05*s, s*.1, s*.1, s*.1, c)
            for k in range(7): t = k*2*math.pi/7; BALLS(a_*s*.335, y+.04*s+.1*s*math.sin(t), .05*s+.1*s*math.cos(t), s*.07, s*.1, s*.1, WHITE if s < 6 else PAPEL[0] if s < 9 else PAPEL[6])
        B(0, y+s*.335, .04*s, s*.05, s*.03, s*.26, (40,26,26)); CY(0, y+s*.42, .04*s, s*.13, s*.045, GOLD, n=18) if False else None
        ROD((0, y+s*.1, s*.47), (s*.08, y+s*.2, s*.53), s*.025, body)
        SIGN(0, 2.3+.0*s, -s*.62-1.5, 4.6 if s < 9 else 5.4, 2.3, [(price, (20,24,34), (255,214,70))], 'N', .3, (36,92,160)); B(0, .7, -s*.62-1.5, .3, 1.4, .3, (36,92,160))
def board(x, y, z, w, h, title, rows, face, head, foot=None):
    lines = [(title, (20,24,34), head)]+[(t, (250,248,240), (22,36,60) if i % 2 else (28,46,76)) for i, t in enumerate(rows)]
    SIGN(x, y, z, w, h, lines, face, .3, (16,28,48))
def talavera(w, h, d=1.2): # h: where the curve starts
    """a white wall with blue tiles and a curved top, standing at the origin and looking to -z"""
    top = Polygon([(-w/2, 0), (w/2, 0), (w/2, h)] + [(w/2-w*t, h+2.2*math.sin(math.pi*t)**.8*(1+.25*math.sin(math.pi*t*3))) for t in np.linspace(0, 1, 40)] + [(-w/2, h)])
    FACE(top, 0, d, WHITE); BB(-w/2, w/2, 0, 1.6, -.12, d+.12, (36,92,160))
    for i in range(int(w/1.6)): x = -w/2+.8+i*1.6; B(x, .8, -.16, .8, .8, .1, (246,246,240) if i % 2 else PAPEL[2], roll=math.pi/4); B(x, .8, d+.16, .8, .8, .1, (246,246,240) if i % 2 else PAPEL[2], roll=math.pi/4)
    for s in (-1, 1): BB(s*w/2-1.2, s*w/2+1.2, 0, h+1.4, -.5, d+.5, STONE); BALLS(s*w/2, h+2.6, d/2, 2.4, 2.6, 2.4, (36,92,160))
with At(571.5, Y, DON[1], -math.pi/2):   # looks east, to the middle of the plaza
    talavera(50, 20)
    SIGN(0, 20.2, -.25, 27, 3.4, [('LA COOPERACHA', (186,40,48), None)], 'N')
    board(-12.2, 12.1, -.2, 20.5, 11.6, 'ESTA SEMANA', ['1   Tu nombre   1,500', '2   Jugador   900', '3   Jugador   650', '4   Jugador   500', '5   Jugador   100'], 'N', (255,214,70))
    board(12.2, 12.1, -.2, 20.5, 11.6, 'DE SIEMPRE', ['1   Tu nombre   12,400', '2   Jugador   8,050', '3   Jugador   5,000', '4   Jugador   3,210', '5   Jugador   2,500'], 'N', (255,170,190))
for z, s, c, pr in ((79, 5, (232,150,140), '10'), (88.5, 6.6, (240,176,80), '50'), (101, 8.2, (120,190,170), '100'), (114.5, 10, (232,140,150), '500')): pig(586+(s-5)*.5, z, s, -math.pi/2, c, pr+' ROBUX')
# ---------- weekly top: three boards, podium with the three best
with At(784.5, Y, TOP[1], math.pi/2):    # looks west
    for x, t, r, c in ((-17.5, 'HORAS EN VIVO', ('31 h', '28 h', '22 h', '19 h'), (255,90,90)), (0, 'CLIPS', ('64', '51', '47', '40'), (255,214,70)), (17.5, 'CARRERAS', ('88', '73', '61', '55'), (90,200,255))):
        for f in (-1, 1): BB(x+f*7.8-.35, x+f*7.8+.35, 0, 21, -.35, .35, (40,44,58))
        board(x, 14.6, 0, 16, 11.4, t, ['%d  %s  %s' % (i+1, 'Tu nombre' if i == 0 else 'Jugador', v) for i, v in enumerate(r)], 'N', c); BB(x-8.2, x+8.2, 20.3, 20.9, -.5, .5, c, glow=.8)
    BB(-27, 27, 22.2, 26.8, -.7, .7, (22,28,46)); SIGN(0, 24.5, -.75, 50, 3.9, [('TOP DE LA SEMANA', (255,222,110), None)], 'N')
    for i in range(28): BALLS(-26.3+i*52.6/27, 27.1, -.5, .6, .6, .6, (255,236,180), glow=1)
    for s in (-1, 1): BB(s*27-.8, s*27+.8, 0, 27.6, -.8, .8, (40,44,58))
for dz, h, c, k in ((0, 3.6, (232,186,62), '1'), (-9, 2.5, (196,200,208), '2'), (9, 1.7, (190,122,74), '3')):
    with At(762, Y, TOP[1]+dz, math.pi/2): BB(-4.3, 4.3, 0, h, -4.3, 4.3, (240,238,232)); BB(-4.5, 4.5, h-.35, h+.05, -4.5, 4.5, c); SIGN(0, h/2-.1, -4.35, 4, min(h-.35, 2.9), [(k, c, None)], 'N')
winners = [r for r in ws_people if 'Carril_Largo' in P.path(r) and attrs(P.props[r].get('AttributesSerialize', b'')).get('Papel') == 'baila']
for (dz, h), r in zip(((0, 3.65), (-9, 2.55), (9, 1.75)), winners): stand(r, 762, Y+h, TOP[1]+dz, (-1, 0), 1.25)
# ---------- carts: elotes, raspados, churros, balloons
def sombrilla(x, z, y, r, a_, b_):
    for i in range(8): 
        a, q = i*math.pi/4, (i+1)*math.pi/4; put(go(np.array([[[x, y+r*.42, z], [x+r*math.cos(q), y, z+r*math.sin(q)], [x+r*math.cos(a), y, z+r*math.sin(a)]]])), rgb(a_ if i % 2 else b_))
    CY(x, Y, z, .12, y-Y+r*.42, (230,230,230), n=6)
def cart(x, z, yaw, name, c, c2, what):
    with At(x, 0, z, yaw):
        BB(-3, 3, Y+1.1, Y+3.5, -1.5, 1.5, c); BB(-3.2, 3.2, Y+3.5, Y+3.75, -1.7, 1.7, (230,232,234)); SIGN(0, Y+2.3, -1.56, 5.4, 1.6, [(name, WHITE, None)], 'N')
        for s in (-1, 1): ROD((s*2.0, Y+1.1, -1.75), (s*2.0, Y+1.1, -1.95), 1.1, (40,40,44)); ROD((s*2.0, Y+1.1, 1.75), (s*2.0, Y+1.1, 1.95), 1.1, (40,40,44))
        sombrilla(0, .2, Y+9, 4.6, c, c2)
        if what == 'elote':
            for i in range(9): ROD((-2.4+i*.55, Y+3.8, -.6), (-2.4+i*.55, Y+5.3, -.6), .22, (250,206,70)); 
            CY(1.9, Y+3.7, .4, .8, 1.5, (190,194,200))
        if what == 'raspado':
            BB(-2.6, -.6, Y+3.7, Y+5.0, -1, .9, (214,240,250), tr=.3)
            for i, q in enumerate(((220,40,60), (250,150,40), (70,180,80), (130,60,170), (40,120,220))): CY(.2+i*.58, Y+3.7, .2, .22, 1.5, q, n=8)
        if what == 'churro':
            for i in range(14): ROD((-2.5+i*.36, Y+3.9, -.9), (-2.5+i*.36, Y+4.0, .8), .15, (206,140,70))
BIG = 11.5
for a, nm, c1, c2, w_ in ((-.72, 'ELOTES', (214,60,44), (250,206,70), 'elote'), (.72, 'RASPADOS', (30,140,200), (246,246,246), 'raspado'), (2.42, 'CHURROS', (130,70,40), (246,220,170), 'churro')):
    cart(TX_+15*math.cos(a), TZ_+15*math.sin(a), math.atan2(-math.cos(a), -math.sin(a)), nm, c1, c2, w_)
with At(TX_, Y, TZ_):   # the big old tree with a bench all around
    SLAB(ring(circle(0, 0, 7.4), circle(0, 0, 5.6)), 0, 1.6, WHITE); SLAB(circle(0, 0, 5.7), 0, 1.3, LAWN); CONE(0, 1, 0, 2.3, 1.5, 11, (104,80,58), n=14)
    for i in range(6): a = i*1.047; ROD((0, 8.5, 0), (7.5*math.cos(a), 14, 7.5*math.sin(a)), .6, (104,80,58))
    for i in range(9): a = i*.698; BALLS(9*math.cos(a), 15.6+.8*math.sin(i*2.1), 9*math.sin(a), 11, 8.5, 11, (62+i*2, 114+i*2, 50))
    for i in range(5): a = i*1.257+.3; BALLS(4*math.cos(a), 19.4, 4*math.sin(a), 11, 8.5, 11, (74,128,58))
with At(TX_+15*math.cos(-2.42), Y, TZ_+15*math.sin(-2.42)):
    for i in range(26): a, r = rnd.random()*6.283, rnd.uniform(.2, 2.6); y = 12+rnd.uniform(-2.2, 2.8); BALLS(r*math.cos(a), y, r*math.sin(a), 1.7, 2, 1.7, PAPEL[i % 8]); ROD((0, 4.2, 0), (r*math.cos(a), y-.9, r*math.sin(a)), .03, (220,220,220))
# ---------- market: two lanes of stalls with tarps
def stall(x, z, yaw, c, goods):
    with At(x, Y, z, yaw):   # open to -z
        for a_ in (-1, 1):
            for b_, h in ((-1, 8.6), (1, 7.2)): CY(a_*5, 0, b_*4, .14, h, (150,150,154), n=6)
        T = np.array([[[-6, 8.6, -5.4], [6, 7.2, 4.8], [6, 8.6, -5.4]], [[-6, 8.6, -5.4], [-6, 7.2, 4.8], [6, 7.2, 4.8]]], float); put(go(T), rgb(c)); put(go(T-np.array([0, .12, 0])), rgb(tuple(int(v*.8) for v in c)))
        BB(-5, 5, 2.4, 2.7, -3.6, -.4, WOOD); BB(-5, 5, 0, 2.4, -3.5, -3.3, tuple(int(v*.9) for v in c))
        for i in range(5):
            BB(-4.8+i*1.95, -3.2+i*1.95, 2.7, 3.1, -3.3, -.7, (168,120,72))
            for k in range(7): BALLS(-4.5+i*1.95+rnd.random()*1.0, 3.3+rnd.random()*.3, -3+rnd.random()*2, .62, .6, .62, goods[i % len(goods)])
FR = [(236,130,30), (200,36,40), (96,168,58), (250,206,60), (150,60,140), (120,80,50)]; TARP = [(214,48,52), (40,104,200), (246,196,44), (58,160,86), (232,90,150), (240,236,226), (250,130,40), (80,180,200)]
k = 0
for x, t in ((565.5, -math.pi/2), (583.5, math.pi/2), (595.5, -math.pi/2), (613.5, math.pi/2)):
    for z in range(236, 332, 13): stall(x, z, t, TARP[(k*3+int(x)) % 8], FR[k % 4:]+FR[:k % 4]); k += 1
for z in range(230, 334, 15): papel((560, 10.3, z), (589, 10.3, z+4), 1); papel((590, 10.3, z+4), (619, 10.3, z), 1)
# ---------- flag, horses, malecon, rock garden, bollards
with At(FLAG[0], Y, FLAG[1]):
    SLAB(circle(0, 0, 8), 0, 1.3, STONE); SLAB(ring(circle(0, 0, 7.2), circle(0, 0, 3.4)), 1.2, 1.5, LAWN); flowers(ring(circle(0, 0, 6.9), circle(0, 0, 3.6)), 1.35, [(224,52,48), (246,246,240), (40,140,70)], 1.3, 1.9)
    SLAB(circle(0, 0, 3.2), 1.2, 2.2, WHITE); CONE(0, 2, 0, .7, .35, 46, (236,236,236), n=12); BALLS(0, 48.4, 0, 1.3, 1.3, 1.3, GOLD)
    for i, c in enumerate(((0,104,71), (250,250,250), (206,17,38))):
        for j in range(4):
            u0, u1 = (i*4+j)/12, (i*4+j+1)/12; w_ = lambda u: (21*u, 1.3*math.sin(u*9)*u); (xa, za), (xb, zb) = w_(u0), w_(u1); q = np.array([[[xa, 35, za], [xa, 47, za], [xb, 47, zb]], [[xa, 35, za], [xb, 47, zb], [xb, 35, zb]]]); put(go(q), rgb(c))
    BALLS(10.5, 41, 0.9, 3, 3, .6, (132,104,52))
hs = [r for r, c in P.cls.items() if c == 'Model' and P.name(r) in ('Caballo_Mochis', 'Caballo_McAllen')]
for i, x in enumerate((763, 770, 777)): Thing(P, hs[i % len(hs)]).put(x, Y, 223, math.pi+rnd.uniform(-.1, .1)) if hs else None
for x in (758, 767, 776, 783): B(x, Y+1.8, 217.5, .5, 3.6, .5, WOOD)
BB(757.5, 783.5, Y+3.1, Y+3.5, 217.2, 217.8, WOOD); BB(786.5, 790, Y, Y+2, 218, 226, STONE); BB(787, 789.5, Y+1.7, Y+2.05, 218.5, 225.5, (84,176,206))
PL, PL2 = (150,112,78), (196,160,120)
BB(800, 848, 0, .36, 116, 352, PL); BB(822, 826, .3, .41, 116, 352, PL2); BB(848, 874, 0, .7, KZ-14, KZ+14, PL)
for z in range(120, 352, 4): BB(800, 848, .3, .375, z-.06, z+.06, (128,92,62))
def rail(p, q, y=.4):
    (xa, za), (xb, zb) = p, q; L = math.hypot(xb-xa, zb-za); k = int(L/6)
    for yy in (y+1.5, y+2.8): ROD((xa, yy, za), (xb, yy, zb), .16, (245,245,242))
    for i in range(k+1): t = i/max(k, 1); B(xa+(xb-xa)*t, y+1.5, za+(zb-za)*t, .35, 3, .35, (245,245,242))
rail((848.2, 124), (848.2, KZ-15)); rail((848.2, KZ+15), (848.2, 352)); rail((800, 352), (848, 352)); rail((848, KZ-14), (874, KZ-14), .7); rail((848, KZ+14), (874, KZ+14), .7); rail((874, KZ-14), (874, KZ+14), .7)
mp = [r for r, c in P.cls.items() if c == 'Model' and P.name(r) == 'BeachPalm']; palm = Thing(P, mp[0]); palm2 = Thing(P, next(r for r, c in P.cls.items() if c == 'Model' and P.name(r) == 'Palma' and '5_Parque' in P.path(r)))
for z in range(146, 352, 24):
    if abs(z-KZ) > 18: palm.put(858, 0, z, rnd.random()*6.28)
def farol(x, z): CY(x, .4, z, .4, 11.6, (70,74,76), n=8); BALLS(x, 12.3, z, 1.8, 1.6, 1.8, (255,240,204), glow=.5)
for i, z in enumerate(range(132, 352, 24)): farol(818 if i % 2 else 831, z); bench(829 if i % 2 else 819, z+11, math.pi/2)
for x in range(560, 800, 24):
    if abs(x-AX) > 20: palm2.put(x, Y, 58, rnd.random()*6.28, .85); SLAB(ring(circle(x, 58, 2.4), circle(x, 58, 1.8)), Y, Y+.9, STONE); SLAB(circle(x, 58, 1.9), Y, Y+.6, LAWN)
for z in range(70, 346, 23):
    if abs(z-KZ) > 16: palm2.put(794, Y, z, rnd.random()*6.28, .8); SLAB(ring(circle(794, z, 2.2), circle(794, z, 1.7)), Y, Y+.9, STONE); SLAB(circle(794, z, 1.8), Y, Y+.6, LAWN)
for x in [560+5.2*i for i in range(47)]: CY(x, Y, 50.6, .42, 2.6, IRON, n=8); BALLS(x, Y+2.7, 50.6, .9, .7, .9, GOLD)
for z in [66+5.2*i for i in range(55)]: CY(547.4, Y, z, .42, 2.6, IRON, n=8); BALLS(547.4, Y+2.7, z, .9, .7, .9, GOLD)
for x in [802+5.2*i for i in range(9)]: CY(x, .4, 74, .42, 2.6, IRON, n=8); BALLS(x, 3.1, 74, .9, .7, .9, GOLD)
SLAB(rect(546, 352, 880, 380), -.2, .9, (150,128,92)); g = rect(548, 354, 878, 372); SLAB(g, .5, 1.1, LAWN2)
for i in range(64):
    x, z = 552+i*5.1+rnd.uniform(-1.5, 1.5), rnd.uniform(357, 370)
    if abs(x-AX) < 24 and z < 364: continue
    if i % 3 == 0:
        for k_ in range(11): a = k_*.571; r = 2.3*rnd.uniform(.8, 1.1); ROD((x, 1, z), (x+r*math.cos(a), 3.4+rnd.random(), z+r*math.sin(a)), .24, (96,140,120))
    elif i % 3 == 1: laurel(x, z, rnd.uniform(.75, 1.0))
    else: s = rnd.uniform(3, 4.6); BALLS(x, 2.2, z, s, s*.8, s, rnd.choice([(60,110,50), (200,40,110), (78,128,60)]))
# ---------- people of the map, walking and sitting here
walk = [r for r in ws_people if (lambda a: a.get('Papel') in ('publico', 'camina') and not a.get('Sentado') and a.get('Trae') in (None, 'Celular', 'Elote', 'Vaso'))(attrs(P.props[r].get('AttributesSerialize', b'')))]
rnd.shuffle(walk); i = 0
free = unary_union([walk_ns, walk_we, circle(KX, KZ, RK), circle(FX, FZ, RF), prom, ATRIO]).difference(unary_union([octo(KX, KZ, 20), circle(FX, FZ, 14), circle(TX_, TZ_, 19)]))
here = []
while i < 74:
    p = Point(rnd.uniform(550, 796), rnd.uniform(56, 346))
    if free.contains(p) and all(p.distance(q) > 5 for q in here):
        here.append(p); up = 2.46 if ATRIO.contains(p) and abs(p.x-AX) < 47 and p.y > 227 else .1; d = rnd.random()*6.283; stand(walk[i], p.x, Y+up, p.y, (math.sin(d), math.cos(d))); i += 1
        if rnd.random() < .45: stand(walk[i], p.x+3.2*math.sin(d), Y+up, p.y+3.2*math.cos(d), (-math.sin(d), -math.cos(d))); i += 1
sell = [(TX_+18.2*math.cos(a), TZ_+18.2*math.sin(a), (-math.cos(a), -math.sin(a))) for a in (-.72, .72, 2.42)]+[(TX_+11.2*math.cos(a), TZ_+11.2*math.sin(a), (math.cos(a), math.sin(a))) for a in (-.66, -.8, .76, 2.36)]+[(TX_+13*math.cos(-2.42), TZ_+13*math.sin(-2.42), (.7, .7))]
for x, z, d in sell+[(594, 86, (-1, 0)), (597, 96, (-1, .2)), (604, 118, (-1, -.1)), (752, 88, (1, .2)), (748, 97, (1, 0)), (751, 108, (1, -.2)), (744, 103, (1, 0)), (574.5, 252, (-1, 0)), (575, 278, (1, 0)), (604.5, 244, (1, 0)), (604, 300, (-1, 0)), (575, 306, (0, -1)), (604.5, 270, (0, 1)), (574.5, 322, (0, 1))]: stand(walk[i], x, Y+.1, z, d); i += 1
SLAB(rect(546, -158, 634, -52), .3, .6, (198,194,186))
for x in (551, 629):
    for z in (-146, -122, -98, -74): laurel(x, z, .62)
for i in range(9): BB(521, 538, .42, .47, 262+i*10.5-.25, 262+i*10.5+.25, (240,240,236))
BB(520.6, 521.2, .42, .47, 262, 346.5, (240,240,236)); SIGN(506, .47, 300, 16, 16, [('P', (240,240,236), None)], 'U', .02)
with At(590, 0, -47.5): SLAB(rect(-4, -4, 4, 4), .6, .8, (0,255,170), glow=.3)
with At(551, 0, 240): SLAB(rect(-4, -4, 4, 4), .6, .8, (0,255,170), glow=.3)
print(len(trees), 'trees', len(benches), 'benches', len(lamps), 'lamps', len(beds), 'beds', i, 'people')
