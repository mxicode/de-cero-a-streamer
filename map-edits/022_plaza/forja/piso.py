"""piso: the floor of the plaza, all in one piece: rose walks, cream places, the round places with their rays, the heart in front of the
donors and the star in front of the weekly top."""
from taller import *
from medidas import *
CREAM, CREAM2, ROSE, ROSE3, ROSE2, DARK, STONE = c3(208, 193, 164), c3(199, 183, 153), c3(190, 136, 116), c3(182, 127, 107), c3(160, 98, 80), c3(104, 91, 86), c3(196, 182, 158)
BLUE, PALE, SAND, WALK = c3(36, 92, 160), c3(232, 224, 204), c3(216, 204, 180), c3(190, 186, 176)
def diamond(x, z, r): return Polygon([(x-r, z), (x, z-r), (x+r, z), (x, z+r)])
def checks(g, step, color, odd=0, x0=X0, z0=Z0):
    """every second square of a pattern over g"""
    a, b, c, d = g.bounds; out = []
    for i in range(int((a-x0)//step), int((c-x0)//step)+1):
        for j in range(int((b-z0)//step), int((d-z0)//step)+1):
            if (i+j) % 2 == odd: out.append(rect(x0+i*step, z0+j*step, x0+(i+1)*step, z0+(j+1)*step))
    return (MultiPolygon([q for o in out for q in polys(o.intersection(g))]), color)
def star(x, z, a, b, n=5, turn=0.): return Polygon([(x+(a if i % 2 == 0 else b)*math.cos(turn+i*math.pi/n), z+(a if i % 2 == 0 else b)*math.sin(turn+i*math.pi/n)) for i in range(2*n)])
def layers():
    L = []; ALL = rect(X0, Z0, X1, Z1); under = unary_union(beds)
    L.append((ALL, CREAM)); L.append(checks(ALL, 254/21, CREAM2))
    L.append((prom, ROSE)); L.append(checks(prom, 12, ROSE3))
    for g in (walk_ns, walk_we): L.append((g, ROSE))
    for x0, x1, z0, z1 in ((AX-15.6, AX-14.6, 52, 232), (AX+14.6, AX+15.6, 52, 232), (X0, X1, KZ-13.6, KZ-12.6), (X0, X1, KZ+12.6, KZ+13.6)): L.append((rect(x0, z0, x1, z1), DARK))
    for z in range(64, 232, 12):
        if abs(z-KZ) > 34: L += [(diamond(AX, z, 5.2), CREAM), (diamond(AX, z, 2.6), ROSE2)]+[(diamond(AX+s*10.5, z+6, 2.4), ROSE2) for s in (-1, 1)]
    for x in range(560, 800, 12):
        if abs(x-KX) > 32 and abs(x-FX) > 22 and abs(x-TX) > 22: L += [(diamond(x, KZ, 5.2), CREAM), (diamond(x, KZ, 2.6), ROSE2)]+[(diamond(x+6, KZ+s*9, 2.2), ROSE2) for s in (-1, 1)]
    # round places
    for cx, cz, r, rays in ((KX, KZ, RK-2, 16), (FX, FZ, RF-1.5, 12), (TX, TZ, RF-1.5, 12), (*FLAG, 18, 12)):
        L += [(circle(cx, cz, r), CREAM), (ring(circle(cx, cz, r), circle(cx, cz, r-2)), DARK), (ring(circle(cx, cz, r-3.5), circle(cx, cz, r-7)), ROSE)]
        for i in range(rays):
            a = 2*math.pi*i/rays; L.append((Polygon([(cx+(r-8)*math.cos(a-.09), cz+(r-8)*math.sin(a-.09)), (cx+(r-8)*math.cos(a+.09), cz+(r-8)*math.sin(a+.09)), (cx+r*.36*math.cos(a+.02), cz+r*.36*math.sin(a+.02)), (cx+r*.36*math.cos(a-.02), cz+r*.36*math.sin(a-.02))]), ROSE2 if i % 2 else DARK))
    # the two rooms to the left and to the right of the main walk: a blue border like a tablecloth
    for cx, cz, w, d, what in ((*DON, 62, 52, 'heart'), (TOP[0]+5, TOP[1], 78, 52, 'star')):
        q = rect(cx-w/2+1.5, cz-d/2+1.5, cx+w/2-1.5, cz+d/2-1.5); e = lambda k: q.buffer(-k, join_style='mitre')
        L += [(rect(cx-w/2, cz-d/2, cx+w/2, cz+d/2), SAND), (ring(q, e(1.3)), BLUE), (ring(e(2.4), e(3.0)), BLUE)]
        for i in range(int((w-10)/6)+1):
            for j in range(int((d-10)/6)+1):
                if (i+j) % 2 == 0: L.append((diamond(cx-w/2+6+i*(w-12)/int((w-10)/6), cz-d/2+6+j*(d-12)/int((d-10)/6), 2.2), ROSE))
        sx = cx+(13 if what == 'heart' else -22); L += [(circle(sx, cz, 11.5, 48), PALE), (ring(circle(sx, cz, 11, 48), circle(sx, cz, 10, 48)), BLUE)]
        if what == 'heart': # its point looks to the wall with the names; whoever comes from the main walk sees it the right way up
            t = np.linspace(0, 2*math.pi, 40)[:-1]; h = [(16*math.sin(a)**3, 13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a)) for a in t]; L.append((Polygon([(sx+.9+y*.52, cz+x*.47) for x, y in h]), c3(186, 52, 58)))
        else: L.append((star(sx, cz, 8.8, 3.7, turn=math.pi), c3(214, 162, 52)))
    # what lies under the beds nobody sees: one color, few corners
    L.append((under.buffer(-.6), STONE))
    return ALL, L
def floor():
    s = Cosa('Piso', 'Pavement', solid='Box', shadow=False, fine=True, smooth=10); ALL, L = layers(); P, F, pal, CI = mosaic(ALL, L, 0., Y)
    P = P-np.array(ORIGIN); bad = closed(P, F); assert bad == 0, 'the floor has %d open edges' % bad; assert volume(P, F) > 0
    return [add_colored(s, P, F, pal, CI)]
THINGS = dict(Piso=floor)
if __name__ == '__main__': s = floor()[0]; print(s.tris(), 'triangles', len(s.bodies[0]['P']), 'corners', len(s.bodies[0]['C']), 'colors')
