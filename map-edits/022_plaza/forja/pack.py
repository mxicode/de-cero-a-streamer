"""pack.py <parts> <part> [thing ...] > build/<name>.luau : the shapes as a script for Roblox's cloud, which makes real parts out of them and hands back a
model file (assemble.luau; run by build.sh). <parts>, <part>: the list cut in so many pieces, and which one of them"""
import sys, os, base64, importlib
from taller import *
from fundir import fuse
import rbxm
FILES = ('piso', 'jardin', 'kiosko', 'iglesia', 'muebles')
def things():
    T = {}
    for n in FILES:
        try: T.update(importlib.import_module(n).THINGS)
        except ModuleNotFoundError as e:
            if e.name != n: raise
    return T
def centered(b):
    P, F, C = np.asarray(b['P'], float), np.asarray(b['F']), np.asarray(b['C'], float); at = (P.min(0)+P.max(0))/2; T = P[F]; n = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, F[:, k], n)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12); Q = (P-at).astype('f4'); mid = (Q.min(0)+Q.max(0))/2; f = F.reshape(-1)
    return dict(P=Q-mid, N=N.astype('f4'), U=np.zeros((0, 2), 'f4'), C=C.astype('f4'), pi=f, ni=f, ui=np.zeros(0, int), ci=np.repeat(np.asarray(b['ci']), 3)), at+mid
if __name__ == '__main__':
    parts, part = int(sys.argv[1]), int(sys.argv[2]); W = things(); names = sys.argv[3:] or list(W); S = {n: W[n]() for n in names}
    # every part of the list gets about the same number of triangles
    load = [0]*parts; mine = []
    for n in sorted(names, key=lambda n: -sum(s.tris() for s in S[n])):
        i = load.index(min(load)); load[i] += sum(s.tris() for s in S[n]); mine += [n] if i == part else []
    items, meta = [], []
    for n in sorted(mine, key=names.index):
        for s in S[n]:
            if not s.bodies: continue
            (b,) = fuse(s); m, at = centered(b); items.append(rbxm.solid(s.name, m, at, smooth=float(s.smooth))); c = (b['C'][0]*255).round().astype(int)
            meta.append('{ model = "%s", name = "%s", smooth = %d, paint = %s, material = "%s", color = Color3.fromRGB(%d, %d, %d), triangles = %d, solid = "%s", shadow = %s, fine = %s, clear = %g, shine = %g },' % (n, s.name, s.smooth, str(s.paint).lower(), s.material, *c, len(b['F']), s.solid, str(s.shadow).lower(), str(s.fine).lower(), s.clear, s.shine))
    os.makedirs(HERE+'/build', exist_ok=True); f = HERE+'/build/raw_%d.rbxm' % part; n = rbxm.write(f, items); data = base64.b64encode(open(f, 'rb').read()).decode()
    print('local META = {\n\t'+'\n\t'.join(meta)+'\n}'); print('local DATA = "'+data+'"'); print(open(HERE+'/assemble.luau').read())
    print(part, len(mine), 'things', len(items), 'parts', sum(len(s['pi'])//3 if isinstance(s, dict) and 'pi' in s else 0 for s in items), n, 'bytes', file=sys.stderr)
