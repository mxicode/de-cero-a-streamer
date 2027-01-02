"""leer.py: reads the parts that came back from Roblox's cloud (build/plaza_*.rbxm) and compares them with the shapes that were sent: size, and the area of
every color. Prints only what differs"""
import sys, glob, os; sys.dont_write_bytecode = True
from pack import things
from taller import *
from fundir import fuse
sys.path.insert(0, os.path.join(HERE, '..', 'drawing'))
import rbx, triangles as tr
W = things(); here = {}; n = bad = 0
for f in sorted(glob.glob(os.path.join(HERE, 'build', 'plaza_*.rbxm'))):
    P = rbx.Place(f, None) if rbx.Place.__init__.__defaults__ else rbx.Place(f, {'Name', 'SolidMeshHolder', 'size', 'InitialSize', 'CFrame', 'CollisionFidelity', 'CanCollide', 'Material'})
    for r, c in P.cls.items():
        if c == 'PartOperation': here.setdefault(P.path(r).split('/')[-2] if '/' in P.path(r) else P.path(r), []).append((P.name(r), tr.solid(P.sstr[P.props[r]['SolidMeshHolder']]), P.props[r]))
def areas(T, C):
    a = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1)/2; k = np.round(np.asarray(C)*50).astype(int); d = {}
    for q, v in zip(map(tuple, k), a): d[q] = d.get(q, 0)+v
    return d
for m, f in W.items():
    S = f(); got = here.get(m, [])
    if len(S) != len(got): print('!!!', m, 'has', len(got), 'of', len(S), 'parts'); bad += 1; continue
    for s, (name, (T, N, C), q) in zip(S, got):
        b = fuse(s)[0]; A = areas(b['P'][b['F']], b['C'][b['ci']]); B = areas(T, C[:, 0]); n += 1; whole = sum(A.values()); diff = sum(abs(A.get(k, 0)-B.get(k, 0)) for k in set(A) | set(B))
        if name != s.name or diff > .02*whole: bad += 1; print('!!! %s.%s: area %.1f, came back %.1f, colors differ by %.1f %%' % (m, s.name, whole, sum(B.values()), 100*diff/whole))
print(n, 'parts compared,', bad, 'differ')
