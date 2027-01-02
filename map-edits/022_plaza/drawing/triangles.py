"""triangles.py: what the parts of a place look like as triangles: fused shapes, boxes, wedges, cylinders, balls"""
import struct
import numpy as np
def solid(b):
    """-> triangles (n,3,3), normals (n,3,3), colors (n,3,3) of a fused shape"""
    p = b.index(b'SolidMesh') + 9 + 4
    def count():
        nonlocal p
        n = struct.unpack('<Q', b[p:p+8])[0]; p += 8; return n
    n = count(); pos = np.frombuffer(b[p:p+12*n], '<f4').reshape(-1, 3); p += 12*n
    n = count(); nor = np.frombuffer(b[p:p+12*n], '<f4').reshape(-1, 3); p += 12*n
    n = count(); p += 8*n   # texture coordinates, if there are any
    n = count(); col = np.frombuffer(b[p:p+12*n], '<f4').reshape(-1, 3); p += 12*n
    def index():
        nonlocal p
        n = count(); r = np.zeros(n, np.int64); v = 0
        for i in range(n):
            a = b[p]
            if a < 128: d = a - 128 if a > 63 else a; p += 1
            else:
                d = (a & 127) << 16 | b[p+1] << 8 | b[p+2]; p += 3
                if d >= 1 << 22: d -= 1 << 23
            v += d; r[i] = v
        return r
    ip = index(); iN = index()
    n = count(); p += 0
    try: ic = index()
    except Exception: ic = np.zeros(len(ip), np.int64)
    if len(ic) != len(ip): ic = np.zeros(len(ip), np.int64)
    c = col[np.clip(ic, 0, len(col)-1)] if len(col) else np.ones((len(ip), 3), np.float32)
    return pos[ip].reshape(-1, 3, 3), nor[np.clip(iN, 0, len(nor)-1)].reshape(-1, 3, 3), c.reshape(-1, 3, 3)
CACHE = {}
def box():
    f = []
    for ax in range(3):
        for s in (1, -1):
            u, v = (ax+1) % 3, (ax+2) % 3
            q = []
            for a, c in ((-1,-1),(1,-1),(1,1),(-1,1)):
                w = [0,0,0]; w[ax] = s; w[u] = a; w[v] = c; q.append(w)
            if s < 0: q.reverse()
            f += [[q[0],q[1],q[2]],[q[0],q[2],q[3]]]
    return np.array(f, np.float32) * 0.5
def flat(t):
    n = np.cross(t[:,1]-t[:,0], t[:,2]-t[:,0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return np.repeat(n[:,None,:], 3, 1).astype(np.float32)
BOX = box()
W = np.array([ # wedge: full height at +Z (back), slope up from the front
 [[-.5,-.5,.5],[.5,-.5,.5],[.5,.5,.5]],[[-.5,-.5,.5],[.5,.5,.5],[-.5,.5,.5]],
 [[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5]],[[-.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5]],
 [[-.5,-.5,-.5],[-.5,.5,.5],[.5,.5,.5]],[[-.5,-.5,-.5],[.5,.5,.5],[.5,-.5,-.5]],
 [[.5,-.5,-.5],[.5,.5,.5],[.5,-.5,.5]],[[-.5,-.5,-.5],[-.5,-.5,.5],[-.5,.5,.5]]], np.float32)
def cyl(n=20):
    f = []; a = np.linspace(0, 2*np.pi, n+1)
    for i in range(n):
        y0,z0,y1,z1 = np.cos(a[i])/2,np.sin(a[i])/2,np.cos(a[i+1])/2,np.sin(a[i+1])/2
        f += [[[-.5,y0,z0],[-.5,y1,z1],[.5,y1,z1]][::-1],[[-.5,y0,z0],[.5,y1,z1],[.5,y0,z0]][::-1],[[.5,0,0],[.5,y0,z0],[.5,y1,z1]],[[-.5,0,0],[-.5,y1,z1],[-.5,y0,z0]]]
    return np.array(f, np.float32)
def ball(n=12, m=8):
    f = []
    def q(i, j): a, b = 2*np.pi*i/n, np.pi*j/m; return [np.sin(b)*np.cos(a)/2, np.cos(b)/2, np.sin(b)*np.sin(a)/2]
    for i in range(n):
        for j in range(m): f += [[q(i,j),q(i+1,j+1),q(i+1,j)][::1],[q(i,j),q(i,j+1),q(i+1,j+1)]]
    return np.array(f, np.float32)
CYL, BALL = cyl(), ball()
