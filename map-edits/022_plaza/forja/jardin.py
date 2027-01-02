"""jardin: the garden beds (curb of cantera, flowers, trimmed hedge, lawn) and the trees of the plaza: laureles de la India, some of them cut
round as on every Mexican plaza, tabachines in bloom, palms, and the big old tree. Trunks are whitewashed up to the chest, as they do it there."""
from taller import *
from medidas import *
import clay
from clay import V, union, add, egg, cone
CURB, LAWN, LAWN2, HEDGE, HEDGE2 = c3(214, 202, 178), c3(104, 152, 70), c3(92, 140, 62), c3(58, 104, 46), c3(68, 118, 54)
BLOOM = [c3(232, 40, 130), c3(250, 130, 30), c3(250, 206, 44), c3(240, 240, 235), c3(224, 52, 48), c3(150, 70, 190)]
BARK, BARK2, LIME = c3(112, 88, 66), c3(126, 100, 78), c3(238, 236, 228)
# ------------------------------------------------------------- noise
def noise(p, size, seed=0):
    q = p/size; i = np.floor(q).astype(int); f = q-i; f = f*f*(3-2*f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                n = (i[:, 0]+dx)*374761393+(i[:, 1]+dy)*668265263+(i[:, 2]+dz)*2147483647+seed*1274126177; n = (n ^ (n >> 13))*1274126177 & 0x7fffffff; n = (n ^ (n >> 16)) & 0xffff
                out = out+n/65535.*np.where(dx, f[:, 0], 1-f[:, 0])*np.where(dy, f[:, 1], 1-f[:, 1])*np.where(dz, f[:, 2], 1-f[:, 2])
    return out*2-1
def leaves(s, P, F, N, colors, seed, top=None, lift=(.15, .75)):
    """every small face has its own green, like a bunch of leaves: dark below and inside, light above; top = (colors, how much of it): blossoms"""
    T = P[F].mean(1); n = np.cross(P[F][:, 1]-P[F][:, 0], P[F][:, 2]-P[F][:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); r = np.random.default_rng(seed)
    h = (T[:, 1]-P[:, 1].min())/(np.ptp(P[:, 1])+1e-9); k = np.clip(lift[0]+lift[1]*h+.20*n[:, 1]+.26*noise(T, 2.1, seed+9)+r.uniform(-.13, .13, len(F)), 0, 1)[:, None]; C = colors[0]*(1-k)+colors[1]*k
    if top is not None:
        cols, share, mix = (*top, 1.)[:3]; w = noise(T, 2.3, seed+21)*.55+r.uniform(-.5, .5, len(F))+mix*(1.25*n[:, 1]+1.1*(h-.5)); w = w > np.quantile(w, 1-share); C[w] = np.array(cols)[r.integers(0, len(cols), w.sum())]
    return add_colored(s, P, F, C, np.arange(len(F)))
def biggest(P, F):
    """only the largest piece: no leaves that hang in the air by themselves"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    e = np.concatenate([F[:, :2], F[:, 1:]]); n, l = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(P), len(P))), directed=False); k = np.bincount(l[F[:, 0]], minlength=n).argmax(); F = F[l[F[:, 0]] == k]; u, i = np.unique(F, return_inverse=True); return P[u], i.reshape(-1, 3)
def crown(name, f, lo, hi, cell, tris, colors, seed, top=None, material='Grass', rough=(.8, .5)):
    g = lambda p: f(p)+rough[0]*noise(p, 3.0, seed)+rough[1]*noise(p, 1.45, seed+5); P, N, F = clay.mesh(g, V(*lo), V(*hi), cell, tris, relax=1); P, F = biggest(P, F)
    return leaves(Cosa(name, material, smooth=22), P, F, N, colors, seed, top)
def trunk(name, pts, rads, white=0., bark=BARK, limbs=(), n=8, solid='Precise'):
    """a trunk through points with these radii; whitewashed up to the height `white`; limbs = (from, to, radius, radius)"""
    s = Cosa(name, 'Wood', smooth=50, solid=solid); pts = [np.array(p, float) for p in pts]
    for (a, b), (r0, r1) in zip(zip(pts, pts[1:]), zip(rads, rads[1:])):
        if white and a[1] < white-.01:
            if b[1] > white+.01: t = (white-a[1])/(b[1]-a[1]); m, rm = a+(b-a)*t, r0+(r1-r0)*t; s.add(rod(a, m, r0*1.02, n, rm*1.02), LIME); s.add(rod(m, b, rm, n, r1), bark)
            else: s.add(rod(a, b, r0*1.02, n, r1*1.02), LIME)
        else: s.add(rod(a, b, r0, n, r1), bark)
    for a, b, r0, r1 in limbs: s.add(rod(a, b, r0, 6, r1), bark)
    return s
def laurel(seed, size=1.):
    """a broad round crown that gives shade"""
    r = np.random.default_rng(seed); z = size; H = 8.2*z; E = [egg((0, H+5.6*z, 0), (5.8*z, 4.4*z, 5.8*z))]
    for i in range(6): a = i*math.pi/3+r.random()*.7; d = 4.5*z*r.uniform(.9, 1.1); E.append(egg((d*math.cos(a), H+(3.6+r.uniform(-.8, 1.))*z, d*math.sin(a)), (4.1*z*r.uniform(.88, 1.1), 3.3*z, 4.1*z*r.uniform(.88, 1.1))))
    L = [((0, H*.62, 0), (3.6*z*math.cos(a), H+2.6*z, 3.6*z*math.sin(a)), .42*z, .2*z) for a in (.4, 2.3, 4.4)]
    return [trunk('Tronco', [(0, .2, 0), (0, 1.3, 0), (.15*z, 4.2, 0), (0, H+1.5*z, .1)], [1.25*z, .92*z, .8*z, .55*z], 4.2, BARK, L),
            crown('Copa', union(.9, *E), (-10.5*z, H-1.5*z, -10.5*z), (10.5*z, H+11.5*z, 10.5*z), .9*z, 720, (c3(48, 90, 42), c3(104, 156, 66)), seed)]
def cut_laurel(seed, size=1.):
    """cut like a drum with a round cap: they stand around the kiosko"""
    z = size; H = 6.6*z
    def f(p): r = np.hypot(p[:, 0], p[:, 2]); y = p[:, 1]-(H+3.6*z); top = 3.9*z-.05*r*r/z; q = np.stack([r-4.9*z, np.maximum(y-top, -3.3*z-y)], 1); return np.minimum(q.max(1), 0)+np.linalg.norm(np.maximum(q, 0), axis=1)-.5
    s = [trunk('Tronco', [(0, .2, 0), (0, 1.2, 0), (0, 4.0, 0), (0, H+1, 0)], [1.05*z, .74*z, .62*z, .55*z], 4.0, BARK)]
    g = lambda p: f(p)+.24*noise(p, 1.5, seed); P, N, F = clay.mesh(g, V(-6.5*z, H-1.2*z, -6.5*z), V(6.5*z, H+9.5*z, 6.5*z), .8*z, 480, relax=1)
    return s+[leaves(Cosa('Copa', 'Grass', smooth=22), P, F, N, (c3(44, 88, 38), c3(98, 152, 62)), seed, lift=(.3, .35))]
def tabachin(seed, size=1.):
    """an umbrella full of red and orange blossoms"""
    r = np.random.default_rng(seed); z = size; H = 8.6*z; E = [egg((0, H+4.3*z, 0), (6.4*z, 2.3*z, 6.4*z))]
    for i in range(7): a = i*.8976+r.random()*.5; d = 6.1*z*r.uniform(.85, 1.1); E.append(egg((d*math.cos(a), H+(3.1+r.uniform(-.6, .6))*z, d*math.sin(a)), (4.3*z, 1.75*z, 4.3*z)))
    L = [((0, H*.58, 0), (5.2*z*math.cos(a), H+2.5*z, 5.2*z*math.sin(a)), .46*z, .2*z) for a in (.2, 1.5, 2.9, 4.1, 5.3)]
    return [trunk('Tronco', [(0, .2, 0), (0, 1.3, 0), (.2*z, 4.1, .1), (0, H+1.5*z, 0)], [1.2*z, .86*z, .72*z, .45*z], 4.1, BARK2, L),
            crown('Copa', union(.8, *E), (-12*z, H-.5*z, -12*z), (12*z, H+8*z, 12*z), .9*z, 760, (c3(62, 104, 42), c3(126, 168, 72)), seed, ([c3(226, 58, 28), c3(240, 92, 34), c3(208, 42, 30), c3(246, 124, 44)], .47), rough=(.55, .4))]
def old_tree(seed=9):
    """the big one in the middle of the food carts: a wide trunk, heavy limbs"""
    r = np.random.default_rng(seed); E = [egg((0, 20.5, 0), (8.5, 5.6, 8.5))]
    for i in range(9): a = i*.698; E.append(egg(((9.2+r.uniform(-.6, .8))*math.cos(a), 15.9+.9*math.sin(i*2.1), (9.2+r.uniform(-.6, .8))*math.sin(a)), (5.3, 4.0, 5.3)))
    for i in range(5): a = i*1.257+.3; E.append(egg((4.6*math.cos(a), 20.6, 4.6*math.sin(a)), (5.2, 4.2, 5.2)))
    L = [((.6*math.cos(a), 7.8, .6*math.sin(a)), (7.6*math.cos(a), 14.8, 7.6*math.sin(a)), .95, .4) for a in np.arange(6)*1.047]+[((1.1*math.cos(a), 2.6, 1.1*math.sin(a)), (3.6*math.cos(a), .9, 3.6*math.sin(a)), .95, .35) for a in np.arange(7)*.8976+.2]
    return [trunk('Tronco', [(0, .9, 0), (0, 2.6, 0), (.2, 6, .1), (0, 9, 0), (0, 15, 0)], [2.9, 2.2, 1.85, 1.75, .9], 0, BARK, L, 12),
            crown('Copa', union(1.1, *E), (-16, 10, -16), (16, 28, 16), 1.0, 2600, (c3(50, 94, 44), c3(110, 162, 70)), seed, rough=(1.2, .7))]
def palm(seed, h=22., lean=1.2, fronds=12):
    """a tall palm: ringed trunk, the lower half whitewashed, long fronds with teeth like leaflets"""
    r = np.random.default_rng(seed); n = 7; at = [np.array([lean*(t**2), .2+h*t, 0]) for t in np.linspace(0, 1, n+1)]; rad = [1.0, .74, .66, .62, .58, .55, .52, .50]
    t = trunk('Tronco', at, rad, 5.2, c3(150, 130, 104), (), 7); top = at[-1]; t.add(rod(top, top+V(.12, 2.1, 0), .52, 7, .34), c3(96, 138, 62))
    s = Cosa('Copa', 'Grass', smooth=24, join=False); top = top+V(.1, 1.7, 0)
    for i in range(fronds):
        a = 2*math.pi*i/fronds+r.uniform(-.14, .14); old = i % 3 == 2; up_ = .15 if old else r.uniform(.55, 1.0); L = r.uniform(8.6, 10.2)*(.94 if old else 1.); d = V(math.cos(a), 0, math.sin(a)); w = V(-math.sin(a), 0, math.cos(a)); k = 9; P, F = [], []
        for j in range(k+1):
            u = j/k; c = top+d*(L*(u-.12*u*u))+V(0, up_*L*(.62*u-1.22*u*u)-(.14*L*u*u if old else 0), 0); wide = (1.25*math.sin(math.pi*min(1, u*.9+.1))**.7+.05)*(1 if j % 2 else .58)*(0.06 if j == k else 1); drop = wide*.55
            P += [c+V(0, .09, 0), c+w*wide-V(0, drop, 0), c-V(0, .10, 0), c-w*wide-V(0, drop, 0)]
        for j in range(k):
            for m in range(4): p, q = 4*j+m, 4*j+(m+1) % 4; F += [[p, p+4, q], [q, p+4, q+4]]
        F += [[0, 1, 2], [0, 2, 3], [4*k, 4*k+2, 4*k+1], [4*k, 4*k+3, 4*k+2]]; P, F = np.array(P), np.array(F)
        if volume(P, F) < 0: F = F[:, ::-1]
        g = np.repeat(np.linspace(0, 1, k+1), 4)[:, None]; base, tip = (c3(120, 128, 60), c3(150, 140, 70)) if old else (c3(58, 104, 44), c3(112, 158, 66)); s.mesh(P, F, base*(1-g)+tip*g)
    return [t, s]
# ------------------------------------------------------------- beds
def bed(i):
    b = beds[i]; r = np.random.default_rng(100+i); o = np.array(ORIGIN); sh = lambda ms: [m.translate(tuple(-o)) for m in ms]; inner = lambda d: b.buffer(-d, join_style='mitre')
    curb = Cosa('Cantera', 'Limestone', smooth=20); put_in(curb, sh(up(ring(b, inner(1.)), Y-.1, 1.42)), CURB); put_in(curb, sh(up(ring(b.buffer(.12, join_style='mitre'), inner(1.12)), 1.3, 1.55)), CURB*1.04)
    lawn = Cosa('Pasto', 'Grass', smooth=20, solid='Precise', shadow=False); put_in(lawn, sh(up(inner(.9), Y-.1, 1.15)), LAWN)
    hedge = Cosa('Seto', 'Grass', smooth=28, solid='Precise'); h = ring(inner(2.9), inner(4.5)); put_in(hedge, sh(up(h, 1.0, 2.75)), HEDGE); put_in(hedge, sh(up(h.buffer(-.24, join_style='mitre'), 2.6, 3.05)), HEDGE2)
    fl = Cosa('Flores', 'SmoothPlastic', smooth=40, shadow=False); e = inner(1.95).exterior; n = int(e.length/2.5); col = None
    for k in range(n):
        p = e.interpolate(e.length*(k+.5)/n); x, z = p.x-o[0]+r.uniform(-.18, .18), p.y-o[2]+r.uniform(-.18, .18); g = r.uniform(.9, 1.15)
        if k % 5 == 0: col = BLOOM[(k//5*2+i) % len(BLOOM)]
        fl.add(M.sphere(.5, 4).rotate((0, r.uniform(0, 90), 0)).scale((1.7*g, 1.0*g, 1.7*g)).translate((x, 1.35, z)), c3(74, 124, 54))
        for j in range(3): a = j*2.09+r.random()*1.2; fl.add(M.sphere(.5, 4).rotate((r.uniform(0, 40), r.uniform(0, 90), 0)).scale((.72*g, .58*g, .72*g)).translate((x+.48*g*math.cos(a), 1.72*g+.05*j, z+.48*g*math.sin(a))), col*r.uniform(.92, 1.06) if r.random() < .85 else BLOOM[3])
    return [curb, lawn, hedge, fl]
TREES = dict(Laurel1=lambda: laurel(1), Laurel2=lambda: laurel(2, .94), Laurel3=lambda: laurel(3, 1.06), Laurel4=lambda: cut_laurel(4), Tabachin1=lambda: tabachin(5), Tabachin2=lambda: tabachin(6, .93), ArbolGrande=old_tree,
    Palma1=lambda: palm(7), Palma2=lambda: palm(8, 19.5, -1.6, 11), Palma3=lambda: palm(11, 25, .5, 12))
THINGS = dict(TREES, **{'Jardin%d' % (i+1): (lambda i=i: bed(i)) for i in range(len(beds))})
if __name__ == '__main__':
    for n, f in THINGS.items(): print(n, [(s.name, s.tris()) for s in f()])
