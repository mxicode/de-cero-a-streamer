"""plaza.py <place.rbxl> <columns.txt> <out> [x0,x1,z0,z1]: the plaza as a drawing on the live map. Nothing of this is in the game.
First the map without what goes away (cut), then everything new: parts.py."""
import sys, time, os
from world import *
import world, random
t0 = time.time(); rnd = random.Random(27)
PLACE, COLUMNS, OUT = sys.argv[1:4]; BOX4 = (440, 960, -190, 470) if len(sys.argv) < 5 else tuple(map(float, sys.argv[4].split(',')))
P = world.load(PLACE)
Y = .62 # the floor of the plaza = the sidewalks around it
# ---------- what goes away
GYM = ('LosMochis_v4/7_Gym_Trocas/GimnasioDeBox',)
def has(p, *w): return any(x in p for x in w)
gym = []
def cut(p, lo, hi):
    x, z = (lo[0]+hi[0])/2, (lo[2]+hi[2])/2
    if has(p, 'GimnasioDeBox') or (has(p, 'Q3_Edificios') and 708 < x < 790 and 51 < z < 132): gym.append(p); return True
    if has(p, 'LosMochis_v4/2_Centro', '12_Dunas_ElIngenio', '13_Renta_OffRoad', '3_Mercado_Museo', 'Mirador_Dunas', 'Av_Estadio_Norte', 'Spawn_Mochis', 'MaleconMarker'): 
        if 'Av_Estadio_Norte' in p and z < 40: return False
        return True
    if has(p, 'Q3_Edificios') and ((540 < x < 640 and -156 < z < -60) or (540 < x < 640 and 140 < z < 200)): return True
    if has(p, 'Pad_b_gym', 'Pad_b_vlog', 'Pad_b_mercado'): return True
    if 538 < x < 800 and z > 43 and has(p, 'Q2_Calles', 'Calles', 'Streetlight', 'PostesLuz'):
        if has(p, 'Banquetas') and x < 552: return False          # along Av. G. Leyva and the round corner stay
        if has(p, 'Luminaria', 'Mobiliario') and z < 51: return False
        if has(p, 'Semaforos') and not (676 < x < 704 and z > 52): return z > 56 and x > 560
        return x > 541
    if 798 < x < 806 and 80 < z < 300 and has(p, 'Streetlight'): return True
    if z > 393 and not has(p, 'Ground') and hi[2]-lo[2] < 150: return True  # (behind the rock: nobody sees it from here)
    if lo[0] > 940 or (hi[0] > 1010 and z > 300): return True
    if has(p, 'Ocean', 'Mar', 'Sea', 'Water') and hi[0]-lo[0] > 300: return True
    return False
def sand(x, z, y, c):
    if c == (214, 190, 140) and x < 892 and 172 <= z < 392: return None
    return y, c
n, gone = WORLD(P, *BOX4, cut, COLUMNS, sand)
print('map', n, 'parts, left out', gone, '%.1f s' % (time.time()-t0))
# ---------- things of the map to put down again
def find(*w, cls='Model'): return [r for r, c in P.cls.items() if c == cls and has(P.path(r), *w)]
ws = next(r for r, c in P.cls.items() if c == 'Workspace')
class Group(Thing):
    def __init__(s, parts, foot):
        s.p, s.t = [], []; o = np.array(foot, float)
        for x in parts:
            T, N, C, g, tr = tri(P, x)
            if tr <= .97: s.p.append((T-o, N, C, g, tr))
            for l in labels(P, x): s.t.append({**l, 'p': l['p']-o})
gp = [r for r in P.below(ws) if P.cls[r] in KINDS and (lambda p, e: 'GimnasioDeBox' in p or ('Q3_Edificios' in p and 708 < (e[0][0]+e[1][0])/2 < 790 and 51 < (e[0][2]+e[1][2])/2 < 132))(P.path(r), extent(P, r))]
Group(gp, (750, 0, 52)).put(590, 0, -57, math.pi)
ws_people = [r for r in P.below(ws) if b'Gente' in P.props[r].get('Tags', b'')]
def person(r):
    t = Thing(P, r); q = [x for x in P.below(r) if P.cls[x] in KINDS]; root = next((x for x in q if P.name(x) in ('Cuerpo', 'Torso', 'HumanoidRootPart', 'Bulto', 'Cadera', 'Tronco')), q[0])
    R = P.props[root]['CFrame'][0]; f = -R[:, 2]; return t, math.atan2(-f[0], -f[2])   # which way they look: yaw of -z
import struct
def attrs(b):
    out = {}
    if not b: return out
    k_, p = struct.unpack('<I', b[:4])[0], 4
    for _ in range(k_):
        l = struct.unpack('<I', b[p:p+4])[0]; k = b[p+4:p+4+l].decode(); p += 4+l; t = b[p]; p += 1
        if t == 2: l = struct.unpack('<I', b[p:p+4])[0]; out[k] = b[p+4:p+4+l].decode(errors='replace'); p += 4+l
        elif t == 3: out[k] = b[p] != 0; p += 1
        elif t == 5: out[k] = struct.unpack('<f', b[p:p+4])[0]; p += 4
        elif t == 6: out[k] = struct.unpack('<d', b[p:p+8])[0]; p += 8
        else: break
    return out
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parts.py')).read())
print('drawn', save(OUT), '%.1f s' % (time.time()-t0))
