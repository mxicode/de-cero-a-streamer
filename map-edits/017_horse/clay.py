"""Clay: soft shapes as distance fields, turned into triangle meshes.
   A field takes points (n,3) and gives how far outside (+) or inside (-) they are. Coordinates: x right, y up, z back."""
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from skimage.measure import marching_cubes
import fast_simplification
V=lambda *a: np.array(a,float)

def smin(a,b,k):
    h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def union(k,*fs):
    def f(p):
        d=fs[0](p)
        for g in fs[1:]: d=smin(d,g(p),k)
        return d
    return f
def add(f,g,k): return lambda p: smin(f(p),g(p),k)
def cut(f,g,k): return lambda p: smax(f(p),-g(p),k)
def both(f,g,k): return lambda p: smax(f(p),g(p),k)
def ball(c,r): c=np.asarray(c,float); return lambda p: np.linalg.norm(p-c,axis=1)-r
def egg(c,r,rot=None):
    """ellipsoid; rot = 3x3 whose columns are its own axes"""
    c=np.asarray(c,float); r=np.asarray(r,float)
    def f(p):
        q=p-c
        if rot is not None: q=q@rot
        k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/(r*r),axis=1); return np.where(k1>1e-9,k0*(k0-1)/np.maximum(k1,1e-9),-r.min())
    return f
def cone(a,b,ra,rb,flat=None,axis=(1,0,0)):
    """round cone from a (radius ra) to b (radius rb); flat = how wide it is across `axis` compared with its radius"""
    a=np.asarray(a,float); b=np.asarray(b,float); ax=np.asarray(axis,float)
    def f(p):
        s=1.
        if flat is not None:
            # squash the space along the axis around the middle line
            m=a[None]+0; t=np.clip(((p-a)@(b-a))/((b-a)@(b-a)),0,1); c=a+(b-a)*t[:,None]; off=(p-c)@ax; q=p+np.outer(off*(1/flat-1),ax); s=min(1.,flat)
        else: q=p
        ba=b-a; l2=ba@ba; rr=ra-rb; a2=l2-rr*rr; il2=1/l2; pa=q-a; y=pa@ba; z=y-l2; w=pa*l2-np.outer(y,ba); x2=(w*w).sum(1); y2=y*y*l2; z2=z*z*l2; k=np.sign(rr)*rr*rr*x2
        d=(np.sqrt(np.maximum(x2*a2*il2,0))+y*rr)*il2-ra
        d=np.where(np.sign(z)*a2*z2>k,np.sqrt(x2+z2)*il2-rb,d); d=np.where((np.sign(y)*a2*y2<k)&~(np.sign(z)*a2*z2>k),np.sqrt(x2+y2)*il2-ra,d)
        return d*s
    return f
def plane(at,n): at=np.asarray(at,float); n=np.asarray(n,float)/np.linalg.norm(n); return lambda p:(p-at)@n   # outside = where n points
def mirror(f): return lambda p: f(np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],1))
def frame(u,up=(0,1,0)):
    """axes (columns): x across, y up, z along u"""
    z=np.asarray(u,float)/np.linalg.norm(u); x=np.cross(up,z); x/=np.linalg.norm(x); return np.stack([x,np.cross(z,x),z],1)
class Loft:
    """sections along a line in the middle plane (x=0): table rows (s, top, bottom, half width, where it is widest, exponent above, exponent below);
    caps = how far the rounded ends go on before the first and after the last section"""
    def __init__(o,table,origin,along,up=None,caps=(.1,.1)):
        t=np.array(table,float); o.s=t[:,0]; o.c=[PchipInterpolator(t[:,0],t[:,i]) for i in range(1,t.shape[1])]; o.o=np.asarray(origin,float); o.caps=caps
        u=np.asarray(along,float); u=u/np.linalg.norm(u); n=np.asarray(up,float) if up is not None else np.cross(u,(1,0,0)); n=n/np.linalg.norm(n); o.u,o.n=u,n
    def raw(o,p):
        q=p-o.o; s=q@o.u; h=q@o.n; x=np.abs(q[:,0]); a,b=o.s[0],o.s[-1]; sc=np.clip(s,a,b)
        top,bot,w,yw,pu,pd=[c(sc) for c in o.c]
        up=h>=yw; v=np.where(up,(h-yw)/(top-yw),(yw-h)/(yw-bot)); ex=np.where(up,pu,pd); r=((x/w)**ex+v**ex)**(1/ex)
        d=np.where(s<a,(a-s)/o.caps[0],np.where(s>b,(s-b)/o.caps[1],0)); return np.sqrt(r*r+d*d)-1
    def __call__(o,p): return field(o.raw,p)
def field(raw,p,e=2e-3):
    """turns any r-1 into a distance (first order)"""
    f=raw(p); g=np.stack([(raw(p+d)-raw(p-d))/(2*e) for d in np.eye(3)*e],1); m=np.linalg.norm(g,axis=1); return np.clip(f/np.clip(m,.3,60),-.8,2.)
def muscle(c,r,along,front=(0,0,1)):
    """an egg: r = (half width in x, half depth, half length), long axis `along`"""
    return egg(c,r,frame(along,front))
def capped(d,r): return np.where(d<=0,0,.22*d+np.where(d<r,r-np.sqrt(np.maximum(r*r-np.minimum(d,r)**2,0)),r+3*(d-r)))
def piece(skin,*ends):
    """the part of a skin between joints: ends = (joint, direction out of the part, radius of the round end). It is flush with the
    skin up to the joint; `shade` keeps the light flush a bit further, so the cut does not show"""
    E=[(np.asarray(j,float),np.asarray(n,float)/np.linalg.norm(n),r) for j,n,r in ends]
    def f(p):
        d=skin(p)
        for j,n,r in E: d=d+capped((p-j)@n,r)
        return d
    def shade(p):
        d=skin(p)
        for j,n,r in E: d=d+capped((p-j)@n-min(.10,.35*r),r)
        return d
    f.shade=shade
    return f
def tube(points,radii,flat=None):
    """a smooth tube through points; radii = one per point (or (across, thick) pairs with flat axes given)"""
    P=np.array(points,float); R=np.array(radii,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; c=CubicSpline(t,P); r=PchipInterpolator(t,R); n=max(8,int(t[-1]/.06)); u=np.linspace(0,t[-1],n); Q=c(u); q=r(u)
    def f(p):
        d=np.full(len(p),1e9)
        for i in range(n-1):
            a,b=Q[i],Q[i+1]; ba=b-a; h=np.clip((p-a)@ba/(ba@ba),0,1); d=np.minimum(d,np.linalg.norm(p-a-np.outer(h,ba),axis=1)-(q[i]+(q[i+1]-q[i])*h))
        return d
    return f

def flaws(P,F):
    """what Roblox's engine does not take: open edges, triangles folded onto each other, slivers"""
    P=np.asarray(P,'f4').astype(float); e={}
    for i,(a,b,c) in enumerate(F):
        for q in((a,b),(b,c),(c,a)): e.setdefault(q,[]).append(i)
    if any(len(v)!=1 or (q[1],q[0]) not in e for q,v in e.items()): return 1000
    T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); A=np.linalg.norm(n,axis=1); n=n/np.maximum(A,1e-15)[:,None]; h=A/np.maximum(np.linalg.norm(T-np.roll(T,1,1),axis=2).max(1),1e-12)
    return int((h<2e-3).sum())+sum(1 for q,v in e.items() if q[0]<q[1] and n[v[0]]@n[e[(q[1],q[0])][0]]<-.8)
def slivers(P,F):
    """takes out triangles without any height: their shortest edge closes, or the long one flips to the other side"""
    F=[list(t) for t in F]
    for _ in range(60):
        A=np.array(F); T=P[A]; l=np.linalg.norm(T-np.roll(T,-1,1),axis=2); h=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/np.maximum(l.max(1),1e-12); bad=np.where(h<2e-3)[0]
        if not len(bad): break
        i=int(bad[0]); k=int(l[i].argmin()); a,b=F[i][k],F[i][(k+1)%3]
        if l[i][k]<.25*l[i].max(): # needle: join its two close points, if that keeps the surface whole
            na={x for t in F if a in t for x in t}-{a}; nb={x for t in F if b in t for x in t}-{b}
            if len((na&nb)-{a,b})==2: F=[[a if x==b else x for x in t] for t in F]; F=[t for t in F if len(set(t))==3]; continue
        k=int(l[i].argmax()); a,b,c=F[i][k],F[i][(k+1)%3],F[i][(k+2)%3]; j=[n for n,t in enumerate(F) if n!=i and a in t and b in t]
        if len(j)!=1: break
        d=[x for x in F[j[0]] if x not in(a,b)][0]
        if any(c in t and d in t for t in F): break
        F[i],F[j[0]]=[a,d,c],[d,b,c]
    return np.array(F)
def mesh(f,lo,hi,cell,tris,sharp=None,keep=6.,relax=2):
    """the surface f=0 inside the box lo..hi, with about `tris` triangles and exact smooth normals. -> P, N, F"""
    lo=np.asarray(lo,float).copy(); hi=np.asarray(hi,float).copy()
    for turn in range(8): # the box grows where the shape touches it
        n=np.ceil((hi-lo)/cell).astype(int)+1; ax=[lo[i]+cell*np.arange(n[i]) for i in range(3)]
        G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); D=np.concatenate([f(G[i:i+200000]) for i in range(0,len(G),200000)]).reshape(n)
        side=[(D[0].min(),lo,0,-1),(D[-1].min(),hi,0,1),(D[:,0].min(),lo,1,-1),(D[:,-1].min(),hi,1,1),(D[:,:,0].min(),lo,2,-1),(D[:,:,-1].min(),hi,2,1)]; bad=[q for q in side if q[0]<=cell*.5]
        if not bad: break
        for d,v,i,w in bad: v[i]+=w*max(.12,3*cell)
    else: raise ValueError('the shape does not end')
    P0,F0,_,_=marching_cubes(D,0.,spacing=(cell,)*3,gradient_direction='ascent'); P0=P0+lo
    def grad(p,e=.004): return np.stack([f(p+d)-f(p-d) for d in np.eye(3)*e],1)/(2*e)
    best=None
    for more,agg in [(m,keep) for m in(0,8,-8,16,-16,24,-24,34)]+[(m,a) for a in(4.,5.,3.,7.,8.,2.) for m in(0,12,-12,30)]: # another way to simplify, until no triangle is spoiled
        P,F=P0,F0
        if tris and tris<len(F0): P,F=fast_simplification.simplify(P0.astype('f4'),F0.astype('i4'),target_count=tris+more,agg=agg); P=P.astype(float)
        for _ in range(relax): # onto the real surface
            g=grad(P); m=(g*g).sum(1); step=(f(P)/np.maximum(m,1e-6))[:,None]*g; l=np.linalg.norm(step,axis=1,keepdims=True); P=P-step*np.minimum(1,.02/np.maximum(l,1e-9))
        F=np.asarray(F); F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]; F=slivers(P,F); used,inv=np.unique(F,return_inverse=True); P,F=P[used],inv.reshape(-1,3); k=flaws(P,F)
        if best is None or k<best[0]: best=(k,P,F)
        if k==0 or not tris: break
    k,P,F=best
    if k: print('   still %d flaws'%k)
    w=getattr(f,'shade',f); g=np.stack([w(P+d)-w(P-d) for d in np.eye(3)*.012],1); N=g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
    T=P[F]; fn=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])
    if (fn*N[F].mean(1)).sum()<0: F=F[:,::-1]
    return P,N,F
def closed(F):
    e={}
    for t in F:
        for a,b in((0,1),(1,2),(2,0)): e[(t[a],t[b])]=e.get((t[a],t[b]),0)+1
    return sum(1 for(a,b),c in e.items() if e.get((b,a),0)!=c)
