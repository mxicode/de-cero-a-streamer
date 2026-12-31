"""Forge: hard-edged shapes (trucks, trailers, lamps, chairs) out of closed bodies, each with one color.
   A solid is a list of bodies; Roblox joins them into one part (assemble.luau) and keeps the colors.
   Coordinates in studs: x right, y up, z back (a vehicle looks to -z)."""
import os, sys, numpy as np, manifold3d as mf
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','017_horse'))
M=mf.Manifold
def rgb(*c): return np.array(c,float)/255
class Solid:
    """name = name of the part. paint = its color can be changed in the place (UsePartColor): one color only"""
    def __init__(o,name,paint=False,smooth=32,material='SmoothPlastic'): o.name,o.paint,o.smooth,o.material,o.bodies=name,paint,smooth,material,[]
    def add(o,m,color,at=(0,0,0),rot=None):
        if rot is not None: m=m.rotate(rot)
        m=m.translate(at); g=m.to_mesh(); P=np.array(g.vert_properties)[:,:3].astype(float); F=np.array(g.tri_verts).astype(int)
        P,F=weld(P,F); o.bodies.append(dict(P=P,F=F,C=np.asarray(color,float))); return o
    def mesh(o,P,F,C,N=None): o.bodies.append(dict(P=np.asarray(P,float),F=np.asarray(F,int),C=np.asarray(C,float),N=N)); return o
    def tris(o): return sum(len(b['F']) for b in o.bodies)
def weld(P,F):
    _,first,inv=np.unique(np.round(P,5),axis=0,return_index=True,return_inverse=True); P=P[first]; F=inv.reshape(-1)[F]
    F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; return P,F
def box(x1,x2,y1,y2,z1,z2,r=0.):
    """a box from its edges; r = how much its edges are cut off"""
    if r<=0: return M.cube((x2-x1,y2-y1,z2-z1)).translate((x1,y1,z1))
    p=[]
    for sx in(0,1):
        for sy in(0,1):
            for sz in(0,1):
                X=[x1,x2][sx]; Y=[y1,y2][sy]; Z=[z1,z2][sz]; dx,dy,dz=(r if sx==0 else -r),(r if sy==0 else -r),(r if sz==0 else -r)
                p+=[(X,Y+dy,Z+dz),(X+dx,Y,Z+dz),(X+dx,Y+dy,Z)]
    return M.hull_points(np.array(p,'f8'))
def hull(*pts): return M.hull_points(np.array(pts,'f8'))
def slab(a,b):
    """solid between two outlines with the same number of corners (each a list of points)"""
    return M.hull_points(np.array(list(a)+list(b),'f8'))
def rod(a,b,r,n=8,r2=None):
    """round bar from a to b"""
    a,b=np.asarray(a,float),np.asarray(b,float); d=b-a; l=np.linalg.norm(d); d=d/l; u=np.cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0)); u/=np.linalg.norm(u); v=np.cross(d,u); r2=r if r2 is None else r2; p=[]
    for i in range(n): t=2*np.pi*(i+.5)/n; w=u*np.cos(t)+v*np.sin(t); p+=[a+w*r,b+w*r2]
    return M.hull_points(np.array(p,'f8'))
def disc(x1,x2,y,z,r,n=20,r2=None): return rod((x1,y,z),(x2,y,z),r,n,r2)
def side(poly,x1,x2):
    """an outline (z, y) seen from the side, as thick as x1..x2"""
    a=np.array(poly,'f8'); turn=(a[:,0]*np.roll(a[:,1],-1)-np.roll(a[:,0],-1)*a[:,1]).sum()
    m=mf.CrossSection([a if turn>0 else a[::-1]]).extrude(x2-x1)                            # (z, y, thickness)
    return m.transform(np.array([[0,0,1,x1],[0,1,0,0],[1,0,0,0]],'f8'))                     # (a mirror as well: the library turns the triangles)
def arch(cz,cy,r,a0=0,a1=180,n=9): return [(cz+r*np.cos(np.radians(a)),cy+r*np.sin(np.radians(a))) for a in np.linspace(a0,a1,n)]
def wheel(s,x,y,z,r,w,rim,tire=rgb(26,26,28),n=20,hub=rgb(60,60,64),deep=.62):
    """tire and rim; x = its outer side, w = how wide (inwards)"""
    k=1 if x>0 else -1
    s.add(disc(x-k*w,x-k*.12,y,z,r,n),tire); s.add(disc(x-k*w*.8,x,y,z,r*.93,n),tire)
    s.add(disc(x-k*.3,x+k*.02,y,z,r*deep,14),rim); s.add(disc(x-k*.2,x+k*.09,y,z,r*.24,8),hub)
    for i in range(5):
        t=2*np.pi*i/5; s.add(rod((x+k*.045,y+r*.16*np.cos(t),z+r*.16*np.sin(t)),(x+k*.045,y+r*.5*np.cos(t),z+r*.5*np.sin(t)),r*.075,6),hub)
def shade(P,F,angle):
    """one normal per corner, soft where neighbours meet at less than `angle` (what Roblox does with SmoothingAngle)"""
    T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); a=np.linalg.norm(n,axis=1,keepdims=True); u=n/np.maximum(a,1e-12); at={}; c=np.cos(np.radians(angle)); out=np.zeros((len(F),3,3))
    for i,t in enumerate(F):
        for v in t: at.setdefault(int(v),[]).append(i)
    for i,t in enumerate(F):
        for j,v in enumerate(t):
            q=np.array(at[int(v)]); q=q[u[q]@u[i]>=c]; m=n[q].sum(0); out[i,j]=m/max(np.linalg.norm(m),1e-12)
    return out.reshape(-1,3)
def draw(solids,out,cams,colors={},**k):
    """a look at some solids: solids = [(Solid, place, turn around y in degrees)]"""
    import stage
    ps=[]
    for s,at,turn in solids:
        for b in s.bodies:
            P,F=b['P'],b['F']
            c=colors.get(s.name,b['C']) if s.paint else b['C']
            C=np.tile(c,(len(F)*3,1)) if np.asarray(c).ndim==1 else np.asarray(c)[F.reshape(-1)]
            t=np.radians(turn); m=np.eye(4); m[:3,:3]=[[np.cos(t),0,np.sin(t)],[0,1,0],[-np.sin(t),0,np.cos(t)]]; m[:3,3]=at
            N=shade(P,F,s.smooth)
            ps.append(dict(P=P,N=N,F=F,C=C,corner=True,ncorner=True,rough=.55,metal=0.,m=m))
    stage.view(ps,out,cams,**k)
