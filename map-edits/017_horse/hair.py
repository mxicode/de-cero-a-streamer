"""Mane and tail: hanging locks as closed thin shapes, made from rows and columns"""
import numpy as np
from clay import *
import horse as H
def closed_sheet(front,back):
    """front, back: (rows, cols, 3) the two faces of a sheet that touch at its rim -> P, F"""
    r,c,_=front.shape; P=[front.reshape(-1,3)]; inner=np.zeros((r,c),int)-1; k=r*c; Q=[]
    for i in range(r):
        for j in range(c):
            if 0<i<r-1 and 0<j<c-1: inner[i,j]=k; k+=1; Q.append(back[i,j])
            else: inner[i,j]=i*c+j
    P=np.concatenate([P[0],np.array(Q).reshape(-1,3)]); F=[]
    for i in range(r-1):
        for j in range(c-1):
            corner=(i,j) in((0,c-2),(r-2,0)); a,b,d,e=i*c+j,i*c+j+1,(i+1)*c+j+1,(i+1)*c+j; F+=[(a,b,e),(b,d,e)] if corner else [(a,b,d),(a,d,e)]; a,b,d,e=inner[i,j],inner[i,j+1],inner[i+1,j+1],inner[i+1,j]; F+=[(a,e,b),(b,e,d)] if corner else [(a,d,b),(a,e,d)]
    F=np.array([t for t in F if len(set(t))==3]); return P,F
def behind(A,t,out):
    """the other face of a sheet: every inner point goes t deep into it. `out` = a direction that leaves the front"""
    dr=np.gradient(A,axis=0); dc=np.gradient(A,axis=1); n=np.cross(dr,dc); n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1e-9); n*=np.sign((n*out).sum(2,keepdims=True)+1e-12); B=A-n*t
    for i in(0,-1): B[i]=A[i]; B[:,i]=A[:,i]
    return B
def normals(P,F):
    T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N=np.zeros_like(P)
    for i in range(3): np.add.at(N,F[:,i],n)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
def outward(P,F):
    T=P[F]; return F if (np.cross(T[:,0],T[:,1])*T[:,2]).sum()>0 else F[:,::-1]
_neck=None
def neckskin():
    global _neck
    if _neck is None: _neck=add(H.front_skin(),lambda p:np.full(len(p),9.),.01)
    return _neck
def crest(t):
    """t 0 (behind the ears) .. 1 (withers): the ridge of the neck (y,z) and its direction down"""
    n=H.NECK[::-1]; k=np.arange(len(n)); c=CubicSpline(k,np.stack([n[:,1],n[:,0]],1)); u=np.clip(t,0,1)*(len(n)-1.6)+.1; p=c(u); d=c(u,1); return p,d/np.linalg.norm(d)
def bundle(strands,k=.030):
    """strands = [(points, radii)]: the solid of some locks of hair lying side by side, and how close a point is to the next one"""
    T=[tube(p,r) for p,r in strands]
    def f(p):
        d=T[0](p)
        for t in T[1:]: d=smin(d,t(p),k)
        return d
    def crease(p):
        D=np.sort(np.stack([t(p) for t in T],1),axis=1); return np.clip((D[:,1]-D[:,0])/.055,0,1) if D.shape[1]>1 else np.ones(len(p))
    return f,crease
def lock(t0,t1,length,seed,side=1,strands=4,tris=300):
    """a part of the mane between t0 and t1 of the crest, hanging over to one side. -> P,N,F, shade (0 deep .. 1 on top), root"""
    rng=np.random.default_rng(seed); f=neckskin(); S=[]
    for j in range(strands):
        a=(j+.5)/strands; t=t0+(t1-t0)*a; (y,z),d=crest(t); L=length*(.72+.28*rng.uniform(0,1)**.6)*(1.05-.12*abs(a-.5)*2); fall=np.array([-.985,.15+.07*rng.uniform(-1,1)]); fall/=np.linalg.norm(fall); ph=rng.uniform(0,6.28); pts=[];rad=[]
        w=(t1-t0)*2.95/strands*.62                                    # half as wide as its place, and a bit
        for i,b in enumerate((0,.10,.24,.42,.62,.82,1.0)):
            s=b*L; yy=y+.055*(1-min(1,b/.2))+fall[0]*s; zz=z+fall[1]*s+.035*np.sin(ph+b*4.5)*b; x=0.
            if s>.03:
                xs=np.linspace(0,1.0,81); v=f(np.stack([xs,np.full(81,yy),np.full(81,zz)],1)); ins=np.where(v<0)[0]; x=xs[ins[-1]] if len(ins) else 0.
            r=w*(.62,.86,1.,1.,.82,.50,.10)[i]; x=max(x,s*.35 if s<.2 else 0)+r*.42; pts.append((side*x,yy,zz)); rad.append(r)
        S.append((pts,rad))
    g,crease=bundle(S); P0=np.concatenate([np.array(p) for p,_ in S]); P,N,F=mesh(g,P0.min(0)-.12,P0.max(0)+.12,.026,tris); m=crest((t0+t1)/2); low=np.clip((P[:,1].max()-P[:,1])/length,0,1)
    return P,N,F,(.18+.82*crease(P))*(.50+.30*low+.22*np.clip(N[:,0]*side,0,1)),np.array([0,m[0][0]-.02,m[0][1]])
TAIL=[(4.60,2.10),(4.62,2.42),(4.36,2.78),(3.75,2.98),(3.05,3.03),(2.30,2.98),(1.55,2.90),(.85,2.84)]
def tail():
    """four parts like layers of hair: the tips of each lie on top of the next one"""
    pts=np.array(TAIL); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; c=CubicSpline(k,pts); T=k[-1]
    W=PchipInterpolator([0,.08,.20,.38,.62,.85,1],[.09,.13,.21,.31,.33,.25,.12]); D=PchipInterpolator([0,.08,.20,.38,.62,.85,1],[.09,.12,.17,.23,.23,.17,.07])
    cuts=[0,.17,.42,.69,1.0]; over=.15; n=18; out=[]
    for i in range(4):
        a,b=cuts[i],cuts[i+1]; last=i==3; lo=0 if i==0 else a-.05; hi=b if last else b+over; rows=9 if not last else 12; P=[];G=[]
        for r in range(rows):
            u=lo+(hi-lo)*r/(rows-1); v=min(u,1); y,z=c(v*T); dy,dz=c(v*T,1); l=np.hypot(dy,dz); dy/=l; dz/=l; ny,nz=dz,-dy
            base=1.
            if i>0: base=.60+.36*np.clip((u-lo)/(over+.07),0,1)**.8            # starts under the layer above
            if r==0: base*=.5
            q=np.clip((u-b)/over,0,1) if not last else np.clip((u-.70)/.30,0,1)
            for j in range(n):
                t=2*np.pi*j/n; ph=t+.9*u; s=.5+.5*np.cos(6*ph+i*1.3); s2=.5+.5*np.cos(3*ph+2.1*i)
                g=base*(1+.12*(s-.5)*min(1,u*5))
                if q>0: g*=1.05-.52*q**1.7-.55*q*(1-s)*(.55+.45*s2) if not last else 1-.50*q**2-.62*q**1.2*(1-s)*(.5+.5*s2)
                g=max(g,.10); dn=.10*q*(s*s2)*(1 if not last else 1.9)
                x=np.cos(t)*W(v)*g; w=np.sin(t)*D(v)*g; P.append((x,y+ny*w+dy*dn,z+nz*w+dz*dn)); G.append(.15+.85*s*(.65+.35*v))
        P=np.array(P); F=[]
        for r in range(rows-1):
            for j in range(n): k1=(j+1)%n; F+=[(r*n+j,r*n+k1,(r+1)*n+k1),(r*n+j,(r+1)*n+k1,(r+1)*n+j)]
        for r in(0,rows-1):
            P=np.concatenate([P,[P[r*n:(r+1)*n].mean(0)]]); G.append(.2); m=len(P)-1
            for j in range(n): F.append((r*n+(j+1)%n,r*n+j,m) if r==0 else (r*n+j,r*n+(j+1)%n,m))
        F=np.array(F); F=outward(P-P.mean(0),F); y,z=c(a*T); out.append((P,normals(P,F),F,np.array(G),np.array([0,y,z])))
    return out
def forelock():
    f=H.head(); S=[]
    for j,(a,L,bend) in enumerate(((-.72,.66,.00),(-.26,.92,.05),(.20,1.00,.10),(.68,.74,.09))):
        pts=[];rad=[]
        for i,b in enumerate((0,.14,.32,.55,.78,1.0)):
            s=-.17+b*L; x=a*.135*(1+.12*np.sin(np.pi*b))+bend*b**1.5; ns=np.linspace(.0,.62,63); q=np.array([H.hp(s,n,x) for n in ns]); v=f(q); ins=np.where(v<0)[0]; n=ns[ins[-1]] if len(ins) else .16; r=.070*(.70,.95,1.,.88,.55,.10)[i]; pts.append(H.hp(s,n+r*.35,x)); rad.append(r)
        S.append((pts,rad))
    g,crease=bundle(S); P0=np.concatenate([np.array(p) for p,_ in S]); P,N,F=mesh(g,P0.min(0)-.1,P0.max(0)+.1,.024,280); up=H.hp(0,1,0)-H.hp(0,0,0)
    return P,N,F,(.18+.82*crease(P))*(.60+.40*np.clip(N@up,0,1)),H.hp(-.10,.30)
LOCKS=[(.02,.24,.78,1),(.20,.44,1.02,2),(.40,.63,1.16,3),(.59,.81,1.08,4),(.77,.945,.66,8)]
def mane(): return [lock(a,b,l,s) for a,b,l,s in LOCKS]
