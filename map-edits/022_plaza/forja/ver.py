"""ver.py <scene file outside the repo> <thing[@x,z,turn]> ... : puts shapes down on a bare floor; ../drawing/view.js takes the pictures.
   MAPA=1: every thing that is made around ORIGIN stands where it stands on the map"""
import sys, os, importlib
from taller import *
D = os.path.join(HERE, '..', 'drawing'); sys.path.insert(0, D)
import mock
def all_things():
    T = {}
    for n in ('piso', 'jardin', 'kiosko', 'iglesia', 'muebles'):
        try: m = importlib.import_module(n)
        except ModuleNotFoundError as e:
            if e.name != n: raise
            continue
        T.update(getattr(m, 'THINGS', {}))
    return T
def show(solids, at=(0, 0, 0), turn=0., colors={}):
    t = np.radians(turn); R = np.array([[np.cos(t), 0, np.sin(t)], [0, 1, 0], [-np.sin(t), 0, np.cos(t)]])
    for s in solids:
        for b in s.bodies:
            P, F = np.asarray(b['P'], float), np.asarray(b['F']); C = np.asarray(b['C'], float); N = shade(P, F, s.smooth).reshape(-1, 3, 3)
            C = np.repeat(C[np.asarray(b['ci'])][:, None], 3, 1) if 'ci' in b else np.tile(C, (len(F), 3, 1)) if C.ndim == 1 else C[F]
            if s.paint and s.name in colors: C = np.tile(np.array(colors[s.name]), (len(F), 3, 1))
            mock.put((P[F] @ R.T+np.array(at)).astype(np.float32), np.clip(C, 0, 1).astype(np.float32), 1. if s.material == 'Neon' else 0., s.clear, (N @ R.T).astype(np.float32))
if __name__ == '__main__':
    T = all_things(); n = 0
    if not any(a.startswith('Piso') for a in sys.argv[2:]): mock.BB(-400, 400, -1, 0, -400, 400, (176, 160, 132))
    for a in sys.argv[2:]:
        k, _, w = a.partition('@'); w = [float(v) for v in w.split(',')] if w else []; w += [0]*(3-len(w)); s = T[k](); n += sum(q.tris() for q in s); show(s, (w[0], 0, w[1]), w[2])
    mock.save(sys.argv[1]); print(n, 'triangles')
