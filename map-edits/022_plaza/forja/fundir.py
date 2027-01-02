"""fundir: joins the bodies of a Cosa here, before Roblox sees them: what lies hidden inside goes away, every triangle keeps the color of its body"""
import numpy as np, manifold3d as mf
from forge import weld
def man(P, F):
    m = mf.Manifold(mf.Mesh(vert_properties=np.asarray(P, 'f4'), tri_verts=np.asarray(F, 'u4'))); return m if m.status() == mf.Error.NoError else None
def fuse(s):
    """-> list of bodies with P, F, C (palette), ci (color of every triangle). Patterns with many colors stay as they were; they never touch
    anything of the same Cosa, so all of it can be one body in the end"""
    pal, at, ms, rest = [], {}, [], []
    def color(c):
        k = tuple(np.round(np.clip(c, 0, 1), 3)); at.setdefault(k, len(pal)); pal.append(k) if at[k] == len(pal) else None; return at[k]
    for b in s.bodies:
        P, F, C = np.asarray(b['P'], float), np.asarray(b['F']), np.asarray(b['C'], float)
        if 'ci' in b: k = np.array([color(c) for c in C])[np.asarray(b['ci'])]
        elif C.ndim == 1: k = np.full(len(F), color(C))
        else: k = np.array([color(c) for c in C[F].mean(1)])
        if 'ci' in b and len(C) > 1 or not getattr(s, 'join', True): rest.append((P, F, k)); continue
        m = man(P, F)
        if m is None: rest.append((P, F, k)); continue
        m = m.as_original(); ms.append((m, int(k[0])))
    out = []
    if ms:
        ids = {m.original_id(): c for m, c in ms}; u = mf.Manifold.batch_boolean([m for m, c in ms], mf.OpType.Add); g = u.to_mesh(); P = np.array(g.vert_properties)[:, :3].astype(float); F = np.array(g.tri_verts).astype(int); k = np.zeros(len(F), int); ri, ro = np.array(g.run_index)//3, np.array(g.run_original_id)
        for a, b, i in zip(ri, ri[1:], ro): k[a:b] = ids[int(i)]
        P, F, k = tidy(P, F, k); out.append(dict(P=P, F=F, C=np.array(pal), ci=k))
    if rest:
        n = 0; Ps, Fs, ks = [], [], []
        for P, F, k in rest: Ps.append(P); Fs.append(F+n); ks.append(k); n += len(P)
        if out: o = out.pop(); Ps.append(o['P']); Fs.append(o['F']+n); ks.append(o['ci'])
        out.append(dict(P=np.concatenate(Ps), F=np.concatenate(Fs), ci=np.concatenate(ks)))
    for b in out: u, i = np.unique(b['ci'], return_inverse=True); b['C'], b['ci'] = np.array(pal)[u], i
    return out
def tidy(P, F, k):
    """corners that lie on one another become one; triangles without area go"""
    key = np.round(P/2e-4).astype(np.int64); u, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); Q = P[i]; G = inv.reshape(-1)[F]; ok = (G[:, 0] != G[:, 1]) & (G[:, 1] != G[:, 2]) & (G[:, 0] != G[:, 2]); return Q, G[ok], k[ok]
