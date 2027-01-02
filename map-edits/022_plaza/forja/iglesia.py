"""iglesia: the church Sagrado Corazon de Jesus as the brief describes it: white, tall bell tower on the left with a round top, arched door, cross on
the gable, balustrade, three tall windows with round tops. Made in its own measure (x to the left of whoever comes out, z to the back, front at z = 0)
and put down 1.2 times as big. Eze's photo may still change its face: everything of the front is in front_wall() and in F.
The big door stands open and one can walk in (so one could in the church that stood here before): inside()."""
from taller import *
from medidas import Y, CZ
K, AT, G = 1.2, (0., Y, CZ-ORIGIN[2]), 2.0                       # G: this much higher than the plaza
WHITE, STONE, STONE2, TILE, WOOD, WOOD2, GOLD, BRONZE = c3(244, 242, 236), c3(222, 213, 194), c3(204, 194, 174), c3(178, 86, 62), c3(112, 70, 40), c3(84, 52, 30), c3(222, 172, 66), c3(150, 110, 52)
def big(s):
    """from the church's own measure to the plaza's"""
    for b in s.bodies: b['P'] = np.asarray(b['P'], float)*K+np.array(AT)
    return s
def bx(x0, x1, y0, y1, z0, z1): return M.cube((x1-x0, y1-y0, z1-z0)).translate((x0, y0, z0))
def one(*m):
    l = []
    for a in m: l += list(a) if isinstance(a, (list, tuple)) else [a]
    return M.batch_boolean(l, mf.OpType.Add)
# ------------------------------------------------------------- measures of the front
T = (31., 6.5)                                                  # middle of the tower
F = dict(door=(0, 8.6, 13.2), doors=((-14.6, 5, 9.4), (14.6, 5, 9.4)), windows=((-14.6, 4.6, 9.2), (0, 5.4, 10), (14.6, 4.6, 9.2)), wy=19.0)
BELL = [(x, 33+13.6*(.5+.5*math.cos(math.pi*x/15.2))**.92) for x in np.linspace(-15.2, 15.2, 33)]
def front_wall():
    p = Polygon([(-22, G-1), (22, G-1), (22, 33)]+[tuple(q) for q in BELL[::-1]]+[(-22, 33)]); m = one(front(p, 0, 2.4))
    hole = front(arc(F['door'][0], G-.5, F['door'][1], F['door'][2]+.5, 16), -1, 3)
    for x, w, h in F['doors']: hole += front(arc(x, G-.5, w, h+.5, 12), -1, 1.1)
    for x, w, h in F['windows']: hole += front(arc(x, F['wy'], w, h, 12), -1, 3)
    m = m-one(hole); return one(m, *[bx(x-1.15, x+1.15, G-1, 30.2, -.95, .5) for x in (-20.85, -8.2, 8.2, 20.85)])
def frame(x, y, w, h, t, z0, z1, n=12, foot=0.):
    """a stone band around an opening with a round top"""
    o, i = arc(x, y-foot, w+2*t, h+t+foot, n), arc(x, y-foot-.01, w, h+foot+.01, n); return front(o.difference(i), z0, z1)
def mold(x0, x1, y, z0, z1, rows):
    """a cornice: steps (height, how far it sticks out) from below to above"""
    out = []
    for h, d in rows: out.append(bx(x0-d, x1+d, y, y+h+.02, z0-d, z1+d)); y += h
    return one(*out)
CORN = ((.35, .35), (.4, .7), (.3, 1.05)); CROWN = ((.4, .4), (.5, .85), (.55, 1.35))
def baluster(x, y, z, h, n=6): return lathe([(.17, 0), (.34, h*.24), (.3, h*.42), (.15, h*.72), (.24, h)], n, (x, y, z), 30)
def rail(p, q, y, h=2.6, step=1.35, posts=True, n=6):
    """a balustrade from p to q (x, z)"""
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q-p); k = max(2, round(L/step)); e = lambda c, yy: (c[0], y+yy, c[1]); o = []
    o += [beam(e(p, .15), e(q, .15), .8, .34), beam(e(p, h-.16), e(q, h-.16), .9, .36)]
    o += [baluster(*(lambda c: (c[0], y+.28, c[1]))(p+(q-p)*(i+.5)/k), h-.58, n) for i in range(k)]
    if posts:
        for c in (p, q): o += [M.cube((1.4, h+.2, 1.4)).translate((c[0]-.7, y, c[1]-.7)), M.cube((1.8, .32, 1.8)).translate((c[0]-.9, y+h+.15, c[1]-.9)), ball(c[0], y+h+1.15, c[1], 1.45, 1.55, n=10)]
    return o
def standing(P):
    """mosaic() lays a pattern on the ground; this stands it up, looking to -z"""
    return np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1)
def rot_y(d): a = math.radians(d); return np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
IN, SPRING, RISE, ALTAR = 20.6, 22., 9.2, (17., 20.)              # the room: half as wide, where the vault starts, how high it goes up, the arch to the altar (wide, high from below the floor)
def lunettes(d=0.):
    """the small arches that cut into the vault, so that the high windows are seen from below"""
    return [m for s in (-1, 1) for z in (17, 29, 41, 53) for m in turned_to(front(arc(0, 20.5, 4.9-2*d, 8.75-d, 12), 1.3, 15), 1 if s < 0 else -1, (s*22, z))]
def vault(d=0.): return Polygon([(IN+.1-d, SPRING-.1)]+[((IN+.02-d)*math.cos(t), SPRING+(RISE-d)*math.sin(t)) for t in np.linspace(0, math.pi, 25)]+[(-IN-.1+d, SPRING-.1)])
GLASS = [c3(38, 70, 128), c3(54, 96, 158), c3(84, 134, 186), c3(196, 150, 60), c3(150, 46, 54)]
def leaded(s, x, y, w, h, z, n=12, back=False):
    """a stained-glass window: blue lozenges with a gold and red flower in the middle, a dark band around. back = the side one sees from inside"""
    o = arc(x, y, w, h, n); inner = o.buffer(-.42); L = [(o, GLASS[0])]; a, b = w*.30, w*.42; cells = {1: [], 2: []}
    for i in range(-4, 5):
        for j in range(int(h/b)+3):
            q = Polygon([(x+i*a, y+(j-.0)*b), (x+(i+1)*a, y+(j+.5)*b), (x+i*a, y+(j+1)*b), (x+(i-1)*a, y+(j+.5)*b)]) if (i+j) % 2 == 0 else None
            if q is not None and q.intersects(inner): cells[1 if (i//2+j) % 2 == 0 else 2].append(q.intersection(inner))
    for k, g in cells.items(): L.append((MultiPolygon([p for q in g for p in polys(q)]), GLASS[k]))
    c = y+h-w/2; rose = lambda r, m: unary_union([Point(x+r*math.cos(t), c+r*math.sin(t)).buffer(r*.52, quad_segs=3) for t in np.arange(m)*2*math.pi/m]); L += [(rose(w*.2, 6), GLASS[3]), (disk(x, c, w*.13, 10), GLASS[4])]
    P, F_, pal, CI = mosaic(o, L, 0, .06); P = standing(P)*np.array([1, 1, -1 if back else 1])+np.array([0, 0, z+(0 if back else .06)]); add_colored(s, P, F_[:, ::-1] if back else F_, pal, CI); return s.bodies[-1]
def bars(x, y, w, h, z, nx=2, ny=4, t=.17):
    o = arc(x, y, w, h, 12); g = [box2(x-w/2+w*i/(nx+1)-t/2, y, x-w/2+w*i/(nx+1)+t/2, y+h) for i in range(1, nx+1)]+[box2(x-w/2, y+(h-w/2)*j/ny-t/2, x+w/2, y+(h-w/2)*j/ny+t/2) for j in range(1, ny+1)]
    return front(unary_union(g).intersection(o), z-.16, z+.1)
def turned_to(l, q, at):
    """things made for a front at z = 0 that looks to -z: turned by q quarters around `at`"""
    return [m.rotate((0, 90*q, 0)).translate((at[0], 0, at[1])) for m in l]
def quarter(P, q, at):
    """the same turn as turned_to(), for corners"""
    return np.asarray(P, float)@rot_y(90*q).T+np.array([at[0], 0, at[1]])
# ------------------------------------------------------------- the pieces
def church():
    face = Cosa('Fachada', 'Plaster', smooth=30, solid='Precise'); wall_e, wall_o, top_, rear = Cosa('MuroOriente', 'Plaster', smooth=30, solid='Box'), Cosa('MuroPoniente', 'Plaster', smooth=30, solid='Box'), Cosa('Nave', 'Plaster', smooth=30, solid='Hull'), Cosa('MuroFondo', 'Plaster', smooth=30, solid='Precise')
    stone = Cosa('Cantera', 'Limestone', smooth=34); door = Cosa('Puertas', 'Wood', smooth=30); glass = Cosa('Vitrales', 'Glass', smooth=30, shadow=False, shine=.06); lead = Cosa('Plomos', 'SmoothPlastic', smooth=30, shadow=False)
    roof = Cosa('Tejas', 'ClayRoofTiles', smooth=30); tower = Cosa('Torre', 'Plaster', smooth=30, solid='Hull'); bells = Cosa('Campanario', 'Plaster', smooth=34, solid='Hull'); bell = Cosa('Campana', 'Metal', smooth=40); heart = Cosa('SagradoCorazon', 'SmoothPlastic', smooth=36)
    left, right, back = Cosa('NaveOriente', 'Plaster', smooth=30, solid='Hull'), Cosa('NavePoniente', 'Plaster', smooth=30, solid='Hull'), Cosa('Abside', 'Plaster', smooth=24, solid='Precise')
    # the big room: front, two side walls with their windows, the vault under the gable, the wall at the end with the arch to the altar
    side = [(s, z) for s in (-1, 1) for z in (17, 29, 41, 53)]; face.add(front_wall(), WHITE)
    for s, W_ in ((-1, wall_o), (1, wall_e)):
        cut = []; [cut.extend(turned_to(front(arc(0, 21, 3.6, 7.4, 10), -1, 2), 1 if s < 0 else -1, (q*22, z))) for q, z in side if q == s]; W_.add(bx(min(s*IN, s*22), max(s*IN, s*22), G-1, 32, 2.4, 60)-one(cut), WHITE)
    top_.add(one(bx(-IN, IN, SPRING, 32, 2.4, 60), front(Polygon([(-22, 31.9), (22, 31.9), (0, 43)]), 2.4, 60))-one(front(vault(), 2.3, 58.6), lunettes()), WHITE)
    rear.add(bx(-IN, IN, G-1, SPRING, 58.6, 60)-one(front(arc(0, G-.5, *ALTAR, 18), 58, 61)), WHITE)
    for s in (-1, 1):                                            # roof: two thick slopes, the ridge
        roof.add(hull(*[(s*a, b+d, z) for a, b in ((23.4, 31.3), (0, 43.0)) for d in (0, .75) for z in (2.5, 61)]), TILE)
    roof.add(bar((0, 43.85, 2.5), (0, 43.85, 61), .55, 8), TILE*.9)
    # the round end
    back.add(one(lathe([(11.6, G-1), (11.6, 22)], 28, (0, 0, 60))-lathe([(10.3, G-.2), (10.3, 13.5)]+[(10.3*math.cos(t), 13.5+7.3*math.sin(t)) for t in np.linspace(.2, 1.5, 7)], 28, (0, 0, 60))-bx(-12, 12, 0, 30, 47, 60)), WHITE); roof.add(lathe([(12.3, 21.9), (12.3, 22.5), (10.6, 24.6), (7.4, 26.6), (3.4, 27.8), (0, 28.2)], 28, (0, 0, 60))-bx(-20, 20, 0, 50, 40, 59.9), TILE)
    # stone of the front
    stone.add(one(bx(-22.4, 22.4, G-1, G+2.0, -.45, 60.45)-one(front(unary_union([box2(x-w/2-.9, 0, x+w/2+.9, 9) for x, w, h in (F['door'], *F['doors'])]), -2, 2.2))-bx(-IN-.3, IN+.3, 0, 9, 2.1, 59.6)-bx(-11.4, 11.4, 0, 9, 59, 61), *[bx(x-1.55, x+1.55, G-1, G+2.6, -1.35, 0) for x in (-20.85, -8.2, 8.2, 20.85)]), STONE)
    for y, rows in ((17.1, CORN), (30.0, CROWN)): stone.add(one(mold(-22, 22, y, 0, 1.2, rows), *[mold(x-1.15, x+1.15, y, -.95, .4, rows) for x in (-20.85, -8.2, 8.2, 20.85)]), STONE)
    for x in (-20.85, -8.2, 8.2, 20.85):                          # capitals of the flat pillars, on both floors
        for y in (15.9, 28.8): stone.add(one(bx(x-1.35, x+1.35, y, y+.35, -1.2, .2), bx(x-1.2, x+1.2, y-.9, y-.6, -1.05, .2)), STONE)
    edge = LineString(BELL).buffer(.62, cap_style='flat', join_style='round', quad_segs=2); stone.add(one(front(edge, -.55, 2.9)), STONE)
    stone.add(one(bx(-1.5, 1.5, 46.5, 47.6, -.2, 2.2), bx(-1.1, 1.1, 47.6, 48.3, .1, 1.9)), STONE)
    bells.add(one(bx(-.42, .42, 48.2, 55.4, .6, 1.4), bx(-2.3, 2.3, 52.2, 53.05, .6, 1.4)), WHITE)
    for s in (-1, 1):                                            # a bit of balustrade beside the gable, a corner post with a ball
        for m in rail((s*16.2, .9), (s*19.6, .9), 31.45, 2.2, 1.15, posts=False): stone.add(m, WHITE)
        stone.add(one(bx(s*20.8-1.05, s*20.8+1.05, 31.4, 35.4, -.2, 1.9), bx(s*20.8-1.35, s*20.8+1.35, 35.4, 35.8, -.5, 2.2)), WHITE); stone.add(lathe([(.5, 0), (.9, .5), (1.05, 1.1), (.8, 1.8), (.3, 2.4), (.12, 3.1)], 10, (s*20.8, 35.7, .85)), WHITE)
    # portal: two stepped arches, columns on pedestals, keystone
    x, w, h = F['door']; stone.add(one(frame(x, G, w, h, 1.0, -.75, .5, 18)), STONE); stone.add(one(frame(x, G, w+2.0, h+1.0, .8, -.35, .4, 18)), STONE2)
    stone.add(front(Polygon([(-.55, G+h-.2), (.55, G+h-.2), (.95, G+h+2.3), (-.95, G+h+2.3)]), -1.15, .2)[0], STONE)
    for s in (-1, 1):
        c = s*6.85; stone.add(one(bx(c-1.05, c+1.05, G-.02, G+2.4, -2.5, .2), bx(c-1.25, c+1.25, G+2.3, G+2.7, -2.7, .2)), STONE); stone.add(lathe([(.9, 0), (.9, .3), (.66, .55), (.7, 1), (.66, 5), (.56, 9.6), (.62, 9.8), (.95, 10.5), (.95, 10.9)], 14, (c, G+2.7, -1.45)), WHITE)
    stone.add(one(bx(-8.2, 8.2, G+13.55, G+14.0, -2.5, .2)-one(front(arc(0, G, w+1.9, h+.95, 18), -3, 1)), bx(-8.5, 8.5, G+14.6, G+15.1, -2.7, .2), *[bx(s*6.85-1.2, s*6.85+1.2, G+13.5, G+14.7, -2.55, .2) for s in (-1, 1)]), STONE)
    for x, w, h in F['doors']: stone.add(one(frame(x, G, w, h, .75, -.55, .5, 14)), STONE); stone.add(front(Polygon([(x-.4, G+h-.1), (x+.4, G+h-.1), (x+.65, G+h+1.5), (x-.65, G+h+1.5)]), -.85, .2)[0], STONE)
    for x, w, h in F['windows']: stone.add(one(frame(x, F['wy'], w, h, .7, -.5, .4, 14)), STONE); stone.add(one(bx(x-w/2-1.1, x+w/2+1.1, F['wy']-.75, F['wy']+.02, -1.0, .9), bx(x-w/2-.8, x+w/2+.8, F['wy']-1.2, F['wy']-.7, -.6, .2)), STONE)
    for x, w, h in F['windows']: leaded(glass, x, F['wy'], w, h, .7); [lead.add(m, WHITE) for m in bars(x, F['wy'], w, h, .7)]
    # doors: two wings with panels, in the round top a fan
    def doors(x, w, h, z, k):
        s = h-w/2; door.add(one(front(arc(x, G, w, h, 14), z, z+.2)), WOOD)
        for d in (-1, 1):
            for i in range(k):
                y0, y1 = G+.5+i*(s-.6)/k, G+(i+1)*(s-.6)/k; c = x+d*w*.245; door.add(bx(c-w*.19, c+w*.19, y0, y1, z-.16, z+.1), WOOD*1.12); door.add(bx(c-w*.12, c+w*.12, y0+(y1-y0)*.18, y1-(y1-y0)*.18, z-.26, z), WOOD2*1.25)
            door.add(ball(x+d*.55, G+s*.46, z-.3, .34, n=8), GOLD)
        door.add(bx(x-.09, x+.09, G, G+s, z-.3, z+.1), WOOD2); door.add(bx(x-w/2, x+w/2, G+s-.2, G+s+.25, z-.3, z+.1), WOOD2)
        for a in np.linspace(0, math.pi, 7)[1:-1]: r = w/2-.12; door.add(beam((x, G+s+.1, z-.02), (x+r*math.cos(a), G+s+r*math.sin(a), z-.02), .3, .16), WOOD2)
    [doors(*q, .8, 3) for q in F['doors']]; x, w, h = F['door']; s_ = h-w/2; door.add(one(front(arc(x, G, w, h, 16).intersection(box2(-9, G+s_, 9, 40)), 1.2, 1.5)), WOOD); door.add(bx(-w/2, w/2, G+s_-.25, G+s_+.3, 1.0, 1.8), WOOD2)
    for a in np.linspace(0, math.pi, 9)[1:-1]: r = w/2-.12; door.add(beam((0, G+s_+.1, 1.35), (r*math.cos(a), G+s_+r*math.sin(a), 1.35), .44, .18), WOOD2)
    wings = []
    for d, n in ((1, 'HojaOriente'), (-1, 'HojaPoniente')):
        o = Cosa(n, 'Wood', smooth=30, solid='Box'); q = 4.2; o.add(bx(-.16, .16, G+.05, G+s_-.3, 0, q), WOOD); H_ = s_-.5
        for i in range(3):
            y0, y1 = G+.45+i*H_/3, G+.15+(i+1)*H_/3; o.add(bx(-.28, .28, y0, y1, .45, q-.45), WOOD*1.12); o.add(bx(-.36, .36, y0+.45, y1-.45, .95, q-.95), WOOD2*1.25)
        o.add(ball(-d*.4, G+s_*.46, q-.35, .36, n=8), GOLD); o.bodies[:] = [dict(b_, P=(np.asarray(b_['P'], float)@rot_y(d*6).T)+np.array([d*(w/2+.02), 0, 2.45])) for b_ in o.bodies]; wings.append(o)
    # the heart: gold rays, a red disk, the heart with its flame and cross
    emblem(heart, 0, 37.9, 0)
    # the tower
    x0, z0 = T; a = 8.5; hole = front(arc(x0, G-.5, 5.4, 10.9, 12), z0-a-1, z0-a+1.1)+front(arc(x0, 20.4, 4.4, 9, 12), z0-a-1, z0-a+.95)+turned_to(front(arc(0, 20.4, 4.4, 9, 12), -1, .95), -1, (x0+a, z0))
    tower.add(one(bx(x0-a, x0+a, G-1, 35, z0-a, z0+a), *[bx(x0+s*7.3-1.2, x0+s*7.3+1.2, G-1, 34, z0-a-.7, z0-a+.5) for s in (-1, 1)], *[bx(x0+a-.5, x0+a+.7, G-1, 34, z0+s*7.3-1.2, z0+s*7.3+1.2) for s in (-1, 1)])-one(hole), WHITE)
    stone.add(one(bx(x0-a-.4, x0+a+.4, G-1, G+2.0, z0-a-.4, z0+a+.4)-front(box2(x0-3.5, 0, x0+3.5, 9), z0-a-2, z0-a+2)[0], *[bx(x0+s*7.3-1.5, x0+s*7.3+1.5, G-1, G+2.6, z0-a-1.05, z0-a+.5) for s in (-1, 1)]), STONE)
    stone.add(mold(x0-a, x0+a, 17.1, z0-a-.6, z0+a+.6, CORN), STONE); stone.add(mold(x0-a, x0+a, 33.7, z0-a-.6, z0+a+.6, CROWN), STONE)
    stone.add(one([m.translate((x0, 0, z0-a)) for m in frame(0, G, 5.4, 10.4, .75, -.5, .5, 14)]), STONE)
    for q, at in ((0, (x0, z0-a)), (-1, (x0+a, z0))):
        stone.add(one(turned_to(frame(0, 20.4, 4.4, 9, .7, -.5, .4, 14)+[bx(-3.3, 3.3, 19.65, 20.42, -1.0, .9)], q, at)), STONE); [lead.add(m, WHITE) for m in turned_to(bars(0, 20.4, 4.4, 9, .7), q, at)]
    leaded(glass, x0, 20.4, 4.4, 9, z0-a+.7); n0 = len(glass.bodies); leaded(glass, 0, 20.4, 4.4, 9, .7); b = glass.bodies[n0]; p = b['P']; b['P'] = np.stack([-p[:, 2]+x0+a, p[:, 1], p[:, 0]+z0], 1)
    s_ = len(door.bodies); doors(x0, 5.4, 10.4, 0, 3)
    for b in door.bodies[s_:]: b['P'] = np.asarray(b['P'])+np.array([0, 0, z0-a+.8])
    e = 7.9
    for p, q in (((-e, -e), (e, -e)), ((e, -e), (e, e)), ((e, e), (-e, e)), ((-e, e), (-e, -e))):
        for i, m in enumerate(rail((x0+p[0], z0+p[1]), (x0+q[0], z0+q[1]), 35.15, 2.3, 1.45, n=5)):
            if i < len(rail(p, q, 0, 2.3, 1.45, n=5))-3: stone.add(m, WHITE)
    def floor_of_bells(t, y0, y1, aw, rows):
        h = y1-y0-2.6; cut = [front(arc(0, y0+1.3, aw, h, 12), -t-1, t+1)[0]]; cut += turned_to(cut, 1, (0, 0)); inner = bx(-t+1.3, t-1.3, y0+1.3, y1-1.2, -t+1.3, t-1.3)
        bells.add((one(bx(-t, t, y0, y1, -t, t), *[bx(i*(t-.55)-.95, i*(t-.55)+.95, y0, y1, j*(t-.55)-.95, j*(t-.55)+.95) for i in (-1, 1) for j in (-1, 1)])-one(*cut, inner)).translate((x0, 0, z0)), WHITE)
        for q in range(4): stone.add(one(turned_to([m.translate((0, 0, -t)) for m in frame(0, y0+1.3, aw, h, .6, -.3, .25, 12)+[bx(-aw/2-1.0, aw/2+1.0, y0+.75, y0+1.32, -.55, .2)]], q, (x0, z0))), STONE)
        stone.add(mold(x0-t, x0+t, y1-.3, z0-t, z0+t, rows), STONE); stone.add(bx(x0-t-.5, x0+t+.5, y0-.1, y0+.5, z0-t-.5, z0+t+.5), STONE)
    floor_of_bells(6.8, 35.4, 51, 6.2, CROWN); floor_of_bells(5.2, 52.2, 64, 4.6, CORN)
    for i in (-1, 1):
        for j in (-1, 1): stone.add(lathe([(.95, 0), (.95, .5), (.5, .8), (.55, 1.1), (1.0, 2.0), (.85, 3.0), (.3, 3.9), (.1, 4.8)], 8, (x0+i*6.3, 52.15, z0+j*6.3)), WHITE); stone.add(lathe([(.7, 0), (.4, .5), (.75, 1.4), (.3, 2.5), (.08, 3.2)], 8, (x0+i*4.9, 65.0, z0+j*4.9)), WHITE)
    R = 5.2; dome = [(R+.25, 65.0), (R+.25, 66.7), (R+.55, 66.9), (R+.55, 67.3), (R, 67.5)]+[(R*math.cos(t), 67.5+6.2*math.sin(t)) for t in np.linspace(.12, 1.32, 9)]; bells.add(lathe(dome+[(1.3, 73.6)], 24, (x0, 0, z0)), WHITE)
    for k in range(8):
        t = k*math.pi/4; pts = [(R*1.02*math.cos(u), 67.5+6.32*math.sin(u)) for u in np.linspace(0, 1.3, 7)]
        for (r0, y0), (r1, y1) in zip(pts, pts[1:]): stone.add(bar((x0+r0*math.cos(t), y0, z0+r0*math.sin(t)), (x0+r1*math.cos(t), y1, z0+r1*math.sin(t)), .2, 5), STONE)
    bells.add(lathe([(1.7, 73.3), (1.7, 73.8), (1.25, 74.0), (1.25, 76.4), (1.75, 76.6), (1.75, 76.95), (1.5, 77.1), (1.3, 77.9), (.7, 78.6), (.3, 78.9), (.22, 79.6)], 14, (x0, 0, z0)), WHITE)
    for k in range(6): t = k*math.pi/3; stone.add(M.cube((.5, 1.7, .16), True).rotate((0, 90-math.degrees(t), 0)).translate((x0+1.27*math.cos(t), 75.2, z0+1.27*math.sin(t))), c3(70, 78, 92))
    bells.add(one(bx(x0-.26, x0+.26, 79.2, 84, z0-.26, z0+.26), bx(x0-1.6, x0+1.6, 81.8, 82.34, z0-.26, z0+.26)), WHITE)
    # the bell hangs from its beam: its own part, so that it can swing
    bell.add(lathe([(2.55, 0), (2.7, .15), (2.35, .7), (1.85, 1.7), (1.6, 2.9), (1.35, 3.7), (.8, 4.2), (.35, 4.35)], 20, (x0, 40.0, z0)), BRONZE); bell.add(bar((x0, 44.2, z0), (x0, 45.6, z0), .3, 8), BRONZE*.7); bell.add(ball(x0, 39.9, z0, .95, n=10), BRONZE*.55)
    stone.add(beam((x0-6, 45.7, z0), (x0+6, 45.7, z0), .9, .9), WOOD2)
    # side aisles with a flat roof and a balustrade
    for s, xa, xb, za, W_ in ((-1, -33, -21.9, 12, right), (1, 21.9, 34, 15.4, left)):
        out = xa if s < 0 else xb; zs = [z for z in (19.5, 31, 42.5) if z > za+3]; hollow = []
        for z in zs: hollow += turned_to(front(arc(0, 6.4, 3.6, 7.6, 10), -1, .7), 1 if s < 0 else -1, (out, z))
        W_.add(bx(xa, xb, G-1, 17.2, za, 53)-one(hollow), WHITE); stone.add(one(bx(xa-.35, xb+.35, G-1, G+1.8, za-.35, 53.35)), STONE); stone.add(mold(xa, xb, 17.0, za, 53, CORN), STONE)
        c = out-s*.1
        for m in rail((c, za+.4), (c, 52.6), 18.0, 2.0, 1.6, n=5)[:-3]: stone.add(m, WHITE)
        for z in zs:
            at, q = (out, z), 1 if s < 0 else -1; stone.add(one(turned_to(frame(0, 6.4, 3.6, 7.6, .55, -.4, .4, 10)+[bx(-2.6, 2.6, 5.8, 6.42, -.8, .7)], q, at)), STONE); [lead.add(m, WHITE) for m in turned_to(bars(0, 6.4, 3.6, 7.6, .5, 1, 3), q, at)]; [glass.add(m, GLASS[1]) for m in turned_to(front(arc(0, 6.4, 3.6, 7.6, 10), .5, .62), q, at)]
    for s, z in side:
        at, q = (s*22, z), 1 if s < 0 else -1; b = leaded(glass, 0, 21, 3.6, 7.4, .5, 10); b['P'] = quarter(b['P'], q, at); stone.add(one(turned_to(frame(0, 21, 3.6, 7.4, .5, -.35, .4, 10)+[bx(-2.5, 2.5, 20.4, 21.02, -.7, .7)], q, at)), STONE); [lead.add(m, WHITE) for m in turned_to(bars(0, 21, 3.6, 7.4, .5, 1, 3), q, at)]
    for s in (-1, 1): stone.add(one(*[bx(min(s*22, s*(22+d)), max(s*22, s*(22+d)), y, y+.42, 1.4, 60.2) for d, y in ((.45, 30.4), (.9, 30.8))]), STONE)
    # what it stands on, from the plaza's floor up
    base = Cosa('Zocalo', 'Limestone', smooth=30, solid='Precise', fine=True); foot = unary_union([box2(-22.9, .5, 22.9, 60.9), box2(-33.9, 11, -21, 53.9), box2(21, 8, 34.9, 53.9), box2(21, -3.2, 40.2, 16.2), disk(0, 60, 12.3, 28)])
    base.add(one(up(foot, 0, G-.55)), c3(176, 160, 132)); base.add(one(up(foot.buffer(-.45, join_style='mitre'), G-.6, G-.02)), c3(198, 184, 156))
    return [big(s) for s in (base, face, wall_e, wall_o, top_, rear, tower, bells, left, right, back, stone, roof, door, *wings, glass, lead, heart, bell)]
CREAM, BLUE, CARPET, IRON2 = c3(232, 222, 200), c3(186, 208, 228), c3(150, 34, 40), c3(44, 42, 44)
def emblem(s, x, y, z, k=1.):
    """the Sacred Heart: rays, ring, red disk, heart with its flame and cross; looks to -z"""
    A = lambda g, z0, z1, c: [s.add(m, c) for m in front(shapely.affinity.translate(shapely.affinity.scale(g, k, k, origin=(0, 0)), x, y), z+z0*k, z+z1*k)]
    A(Polygon([((3.6 if i % 2 == 0 else 2.7)*math.cos(i*math.pi/20), (3.6 if i % 2 == 0 else 2.7)*math.sin(i*math.pi/20)) for i in range(40)]), -.35, .1, GOLD); A(disk(0, 0, 2.5, 30).difference(disk(0, 0, 2.15, 30)), -.62, 0, GOLD*1.05); A(disk(0, 0, 2.3, 30), -.45, 0, c3(150, 34, 42))
    A(Polygon([(1.32*math.sin(t)**3, -.1+1.21*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/16) for t in np.linspace(0, 2*math.pi, 29)[:-1]]), -.85, -.2, GOLD); A(unary_union([box2(-.11, .9, .11, 2.0), box2(-.38, 1.45, .38, 1.67)]), -.8, -.2, GOLD)
def inside():
    """the nave: floor, pews, vault with its ribs, altar with a golden wall behind it, candles, chandeliers, the glass as one sees it from here"""
    Z = (10.9, 23, 35, 47); floor_ = box2(-IN, 2.0, IN, 58.6); L = [(floor_, c3(222, 212, 192))]; sq = [[], []]
    for i in range(-5, 5):
        for j in range(19): sq[(i+j) % 2].append(box2(i*4.12, 2.2+j*3, (i+1)*4.12, 2.2+(j+1)*3).buffer(-.12))
    L += [(MultiPolygon([p for q in sq[0] for p in polys(q.intersection(floor_))]), c3(196, 152, 132)), (MultiPolygon([p for q in sq[1] for p in polys(q.intersection(floor_))]), c3(236, 228, 210)), (box2(-2.5, 2.4, 2.5, 46), c3(222, 172, 66)), (box2(-2.25, 2.4, 2.25, 46), CARPET)]
    P, F_, pal, CI = mosaic(L[0][0], L, G-.5, G+.02); out = [add_colored(Cosa('PisoIglesia', 'Marble', smooth=20, solid='Box', shadow=False, fine=True, shine=.05), P, F_, pal, CI)]
    w = Cosa('Interior', 'Plaster', smooth=36, join=False); t = Cosa('Boveda', 'Plaster', smooth=40, shadow=False); gold = Cosa('Dorados', 'SmoothPlastic', smooth=36, shine=.12)
    t.add(one(front(vault(.05).difference(vault(.3)), 2.5, 58.5))-one(lunettes()), BLUE)
    for z in Z:
        w.add(one(front(vault(.06).difference(vault(1.0)), z-.9, z+.9)), CREAM)
        for s in (-1, 1): w.add(one(bx(min(s*IN, s*19.7), max(s*IN, s*19.7), G, SPRING, z-.9, z+.9), bx(min(s*IN, s*19.3), max(s*IN, s*19.3), G, G+1.6, z-1.2, z+1.2)), CREAM); gold.add(one(bx(min(s*20.5, s*19.3), max(s*20.5, s*19.3), SPRING-4.1, SPRING-3.2, z-1.2, z+1.2), bx(min(s*20.5, s*19.45), max(s*20.5, s*19.45), SPRING-4.7, SPRING-4.4, z-1.05, z+1.05)), GOLD)
    for s in (-1, 1):
        w.add(one(bx(min(s*IN, s*20.1), max(s*IN, s*20.1), SPRING-3.2, SPRING-1.8, 2.4, 58.6), bx(min(s*IN, s*19.6), max(s*IN, s*19.6), SPRING-2.4, SPRING-1.8, 2.4, 58.6)), CREAM); w.add(bx(min(s*IN, s*20.3), max(s*IN, s*20.3), G, G+3.6, 2.4, 58.6), c3(206, 190, 160)); w.add(bx(min(s*IN, s*20.1), max(s*IN, s*20.1), G+3.5, G+3.85, 2.4, 58.6), WOOD)
        for z in (17, 29, 41, 53): [w.add(m, CREAM) for m in turned_to(frame(0, 21, 3.6, 7.4, .55, 0, .35, 10), 1 if s > 0 else -1, (s*IN, z))]
        for i, z in enumerate((7, 14, 20, 26, 32, 38, 44)): [w.add(m, WOOD2) for m in (bx(min(s*IN, s*20.35), max(s*IN, s*20.35), G+7.2, G+9.6, z-.16, z+.16), bx(min(s*IN, s*20.35), max(s*IN, s*20.35), G+8.5, G+8.82, z-.75, z+.75))]   # the fourteen stations
    w.add(one(frame(0, G, ALTAR[0], ALTAR[1]-.5, .9, 58.15, 58.7, 20)), CREAM); gold.add(one(frame(0, G, ALTAR[0]+1.8, ALTAR[1]+.4, .3, 58.1, 58.6, 20)), GOLD); gold.add(one(frame(0, G, F['door'][1], F['door'][2], .5, 2.35, 2.75, 16)), GOLD)
    # steps and the table of the altar
    st = Cosa('Presbiterio', 'Marble', smooth=24, solid='Hull', fine=True); [st.add(m, c) for m, c in zip([up(box2(-15+k, 46+k*.9, 15-k, 58.6).buffer(-1).buffer(1, quad_segs=3).union(box2(-15+k, 52, 15-k, 58.58)), G-.1, G+.5*(k+1))[0] for k in (0, 1)], (CREAM, c3(240, 234, 222)))]
    st2 = Cosa('PisoAbside', 'Marble', smooth=24, solid='Hull', shadow=False); st2.add(one(up(disk(0, 60, 10.25, 28).intersection(box2(-12, 58.55, 12, 72)), G-.1, G+1.0)), c3(240, 234, 222)); y = G+1.0
    al = Cosa('Altar', 'Marble', smooth=30, solid='Hull', shine=.05); al.add(one(bx(-4.2, 4.2, y, y+.4, 51.4, 54.2), bx(-3.7, 3.7, y+.3, y+3.0, 51.8, 53.8)), c3(244, 240, 230)); al.add(bx(-4.7, 4.7, y+2.95, y+3.3, 51.2, 54.4), c3(250, 248, 242))
    gold.add(one(bx(-.18, .18, y+.9, y+2.5, 51.62, 51.85), bx(-.65, .65, y+1.75, y+2.1, 51.62, 51.85)), GOLD); [gold.add(one(*front(arc(x, y+.7, 1.5, 2.0, 8).difference(arc(x, y+.85, 1.2, 1.7, 8)), 51.68, 51.85)), GOLD) for x in (-2.3, 2.3)]
    cloth = Cosa('Manteles', 'Fabric', smooth=30); cloth.add(one(bx(-4.75, 4.75, y+3.28, y+3.36, 51.9, 53.7), bx(-4.8, -4.68, y+1.9, y+3.36, 51.9, 53.7), bx(4.68, 4.8, y+1.9, y+3.36, 51.9, 53.7)), WHITE)
    # wall of gold behind it, with the heart in the middle
    re = Cosa('Retablo', 'Wood', smooth=32, solid='Hull'); re.add(one(bx(-7.5, 7.5, y, y+3.4, 65.6, 67.2), bx(-7.2, 7.2, y+3.3, y+12.2, 66.3, 67.2)), c3(122, 44, 40)); re.add(one(front(unary_union([box2(-4.4, y+12.2, 4.4, y+13), disk(0, y+13, 4.2, 30)]).intersection(box2(-9, y+12, 9, 40)), 66.3, 67.2)), c3(122, 44, 40))
    for yy, h, d in ((y+3.3, .5, .3), (y+12.0, .9, .45)): gold.add(one(bx(-7.5-d, 7.5+d, yy, yy+h, 65.3-d, 67.1)), GOLD)
    for x in (-6.6, -3.7, 3.7, 6.6): gold.add(lathe([(.62, 0), (.62, .3), (.42, .5), (.46, .8), (.4, 4), (.36, 7.2), (.6, 7.8), (.62, 8.25)], 10, (x, y+3.8, 65.65)), GOLD)
    gold.add(one(front(disk(0, y+13, 4.5, 30).difference(disk(0, y+13, 3.9, 30)).intersection(box2(-9, y+12.8, 9, 40)), 66.0, 66.6)), GOLD); gold.add(one(bx(-.25, .25, y+17.2, y+20.2, 66.3, 66.7), bx(-1.0, 1.0, y+18.7, y+19.2, 66.3, 66.7)), GOLD); gold.add(one(front(arc(0, y+4, 6.0, 7.8, 16).difference(arc(0, y+4.01, 5.3, 7.4, 16)), 65.95, 66.5)), GOLD)
    ni = Cosa('Nichos', 'SmoothPlastic', smooth=40); ni.add(one(front(arc(0, y+4, 5.4, 7.45, 16), 66.15, 66.35)), c3(44, 84, 150)); emblem(ni, 0, y+7.3, 66.1, .74); emblem(ni, 0, y+14.6, 66.2, .5)
    for x in (-5.15, 5.15): ni.add(one(front(arc(x, y+4.3, 1.9, 6.2, 10), 66.1, 66.35)), c3(236, 224, 196)); ni.add(lathe([(.35, 0), (.6, .6), (.55, 1.1), (.28, 1.6), (.4, 1.9)], 9, (x, y+4.35, 65.7)), c3(246, 244, 238)); [ni.add(M.sphere(.5, 6).scale((.62, .55, .62)).translate((x+.42*math.cos(a), y+6.65+.3*(k % 2), 65.7+.42*math.sin(a))), (c3(250, 248, 244), c3(224, 70, 90), c3(250, 210, 90))[k % 3]) for k, a in enumerate(np.arange(6)*1.047)]
    # candles: on the altar, two tall ones, the stand with the veladoras
    wax = Cosa('Velas', 'SmoothPlastic', smooth=40); fl = Cosa('Flama', 'Neon', paint=True, smooth=60, shadow=False); F0 = lambda x, yy, z, k=1.: fl.add(M.hull_points(np.array([(x, yy+.62*k, z), (x, yy-.12*k, z)]+[(x+.14*k*math.cos(a), yy+.12*k, z+.14*k*math.sin(a)) for a in np.arange(5)*1.2566], 'f8')), c3(255, 196, 96))
    for x in (-3.9, -3.2, 3.2, 3.9): wax.add(lathe([(.34, 0), (.1, .2), (.1, .7), (.24, .8)], 8, (x, y+3.36, 52.8)), GOLD); wax.add(bar((x, y+4.1, 52.8), (x, y+5.2, 52.8), .14, 7), WHITE); F0(x, y+5.35, 52.8)
    for x in (-8.6, 8.6): wax.add(lathe([(.8, 0), (.25, .5), (.2, 3.2), (.5, 3.6), (.5, 3.8)], 9, (x, y, 55)), GOLD); wax.add(bar((x, y+3.7, 55), (x, y+6.4, 55), .28, 8), WHITE); F0(x, y+6.6, 55, 1.5)
    me = Cosa('Veladoras', 'Metal', smooth=36, solid='Hull', join=False); X, Z0 = 17.2, 48.9
    for k in range(3): me.add(bx(X-3.0, X+3.0, G+1.9+k*.62, G+2.02+k*.62, Z0+k*.75-.4, Z0+k*.75+.4), IRON2)
    for x in (X-2.9, X+2.9): me.add(beam((x, G, Z0-.2), (x, G+3.2, Z0+1.6), .14, .14), IRON2); me.add(beam((x, G, Z0+1.7), (x, G+3.2, Z0+1.7), .14, .14), IRON2)
    for k in range(3):
        for i in range(8): x, zz = X-2.55+i*.73, Z0+k*.75; wax.add(lathe([(.17, 0), (.24, .5)], 6, (x, G+2.02+k*.62, zz)), (c3(196, 36, 40), c3(220, 110, 40), c3(46, 110, 190))[(i*2+k) % 3]); F0(x, G+2.62+k*.62, zz, .8) if (i*5+k*3) % 7 else None
    # pews in two blocks; one sits looking at the altar
    pews = []
    for s, n in ((1, 'BancasOriente'), (-1, 'BancasPoniente')):
        b = Cosa(n, 'Wood', smooth=30, solid='Precise', join=False); x0, x1 = sorted((s*3.3, s*17.6))
        for k in range(7):
            z = 11.2+k*4.5; b.add(bx(x0, x1, G+1.35, G+1.58, z-.55, z+.75), WOOD*1.1); b.add(hull(*[(x, yy, zz) for x in (x0, x1) for yy, zz in ((G+1.55, z-.6), (G+1.55, z-.42), (G+3.25, z-1.0), (G+3.25, z-.84))]), WOOD*1.1); b.add(bx(x0+.3, x1-.3, G+.42, G+.56, z-1.75, z-1.25), WOOD2)
            for x in (x0, x1-.22): b.add(one(*side_plate_(Polygon([(z-1.15, G), (z+.85, G), (z+.85, G+1.0), (z+.7, G+2.2), (z+.2, G+2.5), (z-.55, G+2.4), (z-.8, G+3.45), (z-1.15, G+3.45)]), x, x+.22)), WOOD2*1.2)
        pews.append(b)
    # three chandeliers
    ch = Cosa('Candiles', 'Metal', smooth=36, join=False); bu = Cosa('Bulb', 'Neon', paint=True, smooth=60, shadow=False)
    for z in (13.5, 27, 40.5):
        ch.add(one(up(disk(0, z, 3.4, 20).difference(disk(0, z, 3.1, 20)), 16.2, 16.55)), IRON2); ch.add(bar((0, 16.1, z), (0, SPRING+RISE-.4, z), .07, 5), IRON2); ch.add(lathe([(.1, 0), (.5, .5), (.3, 1.0), (.12, 1.8)], 8, (0, 15.7, z)), GOLD)
        for i in range(8): a = i*math.pi/4; p = (3.25*math.cos(a), 16.4, z+3.25*math.sin(a)); ch.add(beam((0, 16.35, z), p, .12, .12), IRON2) if i % 2 == 0 else None; ch.add(bar((p[0], 16.5, p[2]), (p[0], 17.3, p[2]), .13, 6), WHITE); bu.add(M.hull_points(np.array([(p[0], 18.2, p[2]), (p[0], 17.2, p[2])]+[(p[0]+.27*math.cos(b_), 17.55, p[2]+.27*math.sin(b_)) for b_ in np.arange(5)*1.2566], 'f8')), c3(255, 222, 160))
        for i in range(4): a = i*math.pi/2; ch.add(bar((3.2*math.cos(a), 16.5, z+3.2*math.sin(a)), (0, 20.5, z), .05, 4), IRON2)
    # the glass from inside: shines by day, when the sun stands outside
    gl = Cosa('VitralesDentro', 'Neon', smooth=30, shadow=False); ld = Cosa('PlomosDentro', 'SmoothPlastic', smooth=30, shadow=False)
    for x, w_, h in F['windows']: leaded(gl, x, F['wy'], w_, h, .95, back=True); [ld.add(m, IRON2) for m in front(unary_union([box2(x+w_*i/3-w_/2-.07, F['wy'], x+w_*i/3-w_/2+.07, F['wy']+h) for i in (1, 2)]+[box2(x-w_/2, F['wy']+(h-w_/2)*j/4-.07, x+w_/2, F['wy']+(h-w_/2)*j/4+.07) for j in (1, 2, 3, 4)]).intersection(arc(x, F['wy'], w_, h, 12)), .97, 1.12)]
    for s in (-1, 1):
        for z in (17, 29, 41, 53): b = leaded(gl, 0, 21, 3.6, 7.4, .75, 10, back=True); b['P'] = quarter(b['P'], 1 if s < 0 else -1, (s*22, z)); [ld.add(m, IRON2) for m in turned_to(front(unary_union([box2(-.07, 21, .07, 28.4)]+[box2(-1.8, 21+5.6*j/3-.07, 1.8, 21+5.6*j/3+.07) for j in (1, 2, 3)]).intersection(arc(0, 21, 3.6, 7.4, 10)), .78, .92), 1 if s < 0 else -1, (s*22, z))]
    return [big(s) for s in (*out, w, t, gold, st, st2, al, cloth, re, ni, wax, fl, me, *pews, ch, bu, gl, ld)]
def side_plate_(g, x0, x1): return [m.rotate((0, -90, 0)).translate((x1, 0, 0)) for m in front(g, 0, x1-x0)]
def court():
    """the forecourt: 2.4 higher than the plaza, with steps in the middle and a balustrade around"""
    L = [(box2(-41, -32, 41, 2), STONE), (box2(-39.6, -30.6, 39.6, 2), c3(220, 208, 184))]; d = [Polygon([(i*6-3, -25.5+j*6), (i*6, -28.5+j*6), (i*6+3, -25.5+j*6), (i*6, -22.5+j*6)]) for i in range(-6, 7) for j in range(5) if (i+j) % 2 == 0]
    L += [(MultiPolygon([p for q in d for p in polys(q.intersection(box2(-39, -30, 39, 1.5)))]), c3(176, 150, 130)), (MultiPolygon([q.buffer(-1.35, join_style='mitre') for q in d]), c3(206, 190, 164))]
    P, F_, pal, CI = mosaic(L[0][0], L, 0, G); floor = add_colored(Cosa('Atrio', 'Limestone', smooth=20, solid='Box', shadow=False, fine=True), P, F_, pal, CI)
    steps = Cosa('Escalinata', 'Limestone', smooth=20, solid='Hull', fine=True)
    for k in range(4): steps.add(bx(-16, 16, 0, G-.5*k-(.0 if k else .002), -32-1.3*(k+1), -32-1.3*k+.01), STONE if k % 2 else c3(212, 202, 182))
    out = [floor, steps]
    for n, p, q in (('BarandaNE', (17.2, -31.2), (40.2, -31.2)), ('BarandaNO', (-40.2, -31.2), (-17.2, -31.2)), ('BarandaE', (40.2, -29.6), (40.2, -.2)), ('BarandaO', (-40.2, -29.6), (-40.2, -.2))):
        s = Cosa(n, 'Limestone', smooth=34, solid='Box'); r = rail(p, q, G, 2.6, 1.42)
        for m in (r if n in ('BarandaNE', 'BarandaNO') else r[:-6]+r[-3:]): s.add(m, WHITE)
        out.append(s)
    return [big(s) for s in out]
THINGS = dict(Iglesia=church, IglesiaDentro=inside, AtrioIglesia=court)
if __name__ == '__main__':
    for n, f in THINGS.items():
        for s in f(): print(n, s.name, s.tris(), len(s.bodies), 'open' if any(closed(b['P'], b['F']) for b in s.bodies) else '')
