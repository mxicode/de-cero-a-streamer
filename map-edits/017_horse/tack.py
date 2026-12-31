"""Saddle, blanket, girth, stirrups, bridle: leather that follows the horse's skin"""
import numpy as np
from clay import *
import horse as H
from hair import closed_sheet, normals, outward
_s=None
def body():
    """the whole standing skin"""
    global _s
    if _s is None: _s=add(add(H.front_skin(),mirror(add(H.shoulder_only(),H.front_leg(),.2)),.14),mirror(H.hind_leg()),.26)
    return _s
def ray(f,o,d,far=1.6,n=161):
    """the last crossing from inside to outside along o + d*t"""
    t=np.linspace(0,far,n); v=f(o[None]+d[None]*t[:,None]); i=np.where((v[:-1]<0)&(v[1:]>=0))[0]
    if len(i)==0: return 0.
    i=i[-1]; return t[i]+(t[1]-t[0])*v[i]/(v[i]-v[i+1])
AXIS=3.72
def around(z,a,out=0.): # a = degrees from the top, + to the right
    r=np.radians(a); d=np.array([np.sin(r),np.cos(r),0]); o=np.array([0,AXIS,z]); return o+d*(ray(body(),o,d)+out)
def cover(zs,amax,cols,out,thick,corner=None,flat=0.):
    """a sheet over the back: rows along z, columns from the left edge to the right one"""
    rows=len(zs); A=np.zeros((rows,cols,3)); B=A.copy(); zm,zh=(zs[0]+zs[-1])/2,(zs[-1]-zs[0])/2
    for i,z in enumerate(zs):
        lim=amax if corner is None else amax*(1-abs((z-zm)/zh*.995)**corner)**(1/corner)*.62+amax*.38
        for j in range(cols):
            a=(j/(cols-1)*2-1)*lim; e=.35 if i in(0,rows-1) or j in(0,cols-1) else 1.
            A[i,j]=around(z,a,out+thick*(.5+.5*e)); B[i,j]=around(z,a,out-.0)
    for i in(0,rows-1): B[i]=A[i]=(A[i]+B[i])/2
    for j in(0,cols-1): B[:,j]=A[:,j]=(A[:,j]+B[:,j])/2
    P,F=closed_sheet(A,B); c=np.array([0,AXIS-.4,zm]); F=outward(P-c,F); return P,F,rows,cols
def grad(f,p,e=.01): g=np.stack([f(p+d)-f(p-d) for d in np.eye(3)*e],1); return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
def strap(f,path,width,thick,lift=.012,n=24,loop=False,inward=None):
    """a flat strap along points near the skin f"""
    P=np.array(path,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
    c=CubicSpline(k,P,bc_type='periodic') if loop else CubicSpline(k,P); u=np.linspace(0,k[-1],n+1)[:-1] if loop else np.linspace(0,k[-1],n); Q=c(u)
    for _ in range(12): g=grad(f,Q); Q=Q-g*np.clip(f(Q)-lift,-.08,.08)[:,None]
    N=grad(f,Q); T=np.roll(Q,-1,0)-np.roll(Q,1,0) if loop else np.gradient(Q,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); W=np.cross(T,N); W/=np.linalg.norm(W,axis=1,keepdims=True); N=np.cross(W,T)
    ring=[(-1,-.3),(-.82,.9),(.82,.9),(1,-.3)]; m=len(ring); X=np.concatenate([(Q+W*width/2*a+N*thick*b)[:,None] for a,b in ring],1).reshape(-1,3); F=[]; r=len(Q)
    for i in range(r if loop else r-1):
        for j in range(m): a,b=i*m+j,i*m+(j+1)%m; d,e=((i+1)%r)*m+j,((i+1)%r)*m+(j+1)%m; F+=[(a,b,e),(a,e,d)]
    if not loop:
        for i in(0,r-1):
            X=np.concatenate([X,[X[i*m:(i+1)*m].mean(0)]]); v=len(X)-1
            for j in range(m): F.append((i*m+(j+1)%m,i*m+j,v) if i==0 else (i*m+j,i*m+(j+1)%m,v))
    F=np.array(F); vol=(np.cross(X[F[:,0]],X[F[:,1]])*X[F[:,2]]).sum(); F=F if vol>0 else F[:,::-1]; return X,F
def ring(c,r,t,ax,n=12,m=5):
    """a metal ring around the axis ax"""
    ax=ax/np.linalg.norm(ax); u=np.cross(ax,(0,1,0)) if abs(ax[1])<.9 else np.cross(ax,(1,0,0)); u/=np.linalg.norm(u); w=np.cross(ax,u); X=[];F=[]
    for i in range(n):
        a=2*np.pi*i/n; e=u*np.cos(a)+w*np.sin(a)
        for j in range(m): b=2*np.pi*j/m; X.append(c+e*(r+t*np.cos(b))+ax*t*np.sin(b))
    for i in range(n):
        for j in range(m): a,b=i*m+j,i*m+(j+1)%m; d,e=((i+1)%n)*m+j,((i+1)%n)*m+(j+1)%m; F+=[(a,b,e),(a,e,d)]
    X=np.array(X);F=np.array(F); return (X,F) if (np.cross(X[F[:,0]]-c,X[F[:,1]]-c)*(X[F[:,2]]-c)).sum()>0 else (X,F[:,::-1])
def button(c,n,r,h,k=9):
    """a round silver stud on a surface"""
    n=n/np.linalg.norm(n); u=np.cross(n,(0,0,1)) if abs(n[2])<.9 else np.cross(n,(1,0,0)); u/=np.linalg.norm(u); w=np.cross(n,u); X=[c-n*.01];F=[]
    for q,(a,b) in enumerate([(1,0),(.80,.70)]):
        for i in range(k): t=2*np.pi*i/k; X.append(c+(u*np.cos(t)+w*np.sin(t))*r*a+n*h*b)
    X.append(c+n*h); e=len(X)-1
    for i in range(k): F.append((0,1+(i+1)%k,1+i))
    for q in range(1):
        for i in range(k): a,b=1+q*k+i,1+q*k+(i+1)%k; F+=[(a,b,b+k),(a,b+k,a+k)]
    for i in range(k): F.append((1+k+i,1+k+(i+1)%k,e))
    X=np.array(X);F=np.array(F); return (X,F) if (np.cross(X[F[:,0]]-c,X[F[:,1]]-c)*(X[F[:,2]]-c)).sum()>0 else (X,F[:,::-1])
def join(*parts):
    P=[];F=[];k=0;W=[]
    for i,(p,f) in enumerate(parts): P.append(p);F.append(f+k);k+=len(p);W.append(np.full(len(p),i))
    return np.concatenate(P),np.concatenate(F),np.concatenate(W)
def flip(p): return p[0]*[-1,1,1],p[1][:,::-1]

# --- blanket: stripes across the horse at both ends --------------------------------------------------------------------
BZ=np.array([-.98,-.93,-.82,-.76,-.66,-.60,-.50,-.05,.33,.41,.47,.56,.62,.71,.75])   # (its back edge ends before the thigh of a gallop)
def blanket():
    P,F,r,c=cover(BZ,101,17,.012,.075); z=P[F].mean(1)[:,2]; return P,normals(P,F),F,np.searchsorted(BZ,z)-1   # which stripe each triangle is on
def skirt():
    P,F,r,c=cover(np.linspace(-.70,.64,9),74,15,.080,.055,corner=5.); return P,normals(P,F),F
# --- the seat ----------------------------------------------------------------------------------------------------------
def seat(charro=False):
    f=Loft([ # z top bottom width widest
        (-.56,5.14,4.70,.42,4.84,2.2,2.6),(-.34,5.03,4.70,.42,4.84,2.2,2.6),(-.12,4.985,4.70,.44,4.85,2.4,2.6),(.12,5.00,4.70,.49,4.86,2.6,2.6),(.34,5.06,4.70,.55,4.86,2.6,2.6),(.50,5.12,4.72,.55,4.88,2.6,2.6)],(0,0,0),(0,0,1),(0,1,0),caps=(.10,.10))
    f=add(f,tube([(-.52,4.86,-.52),(-.40,5.12,-.56),(-.20,5.22,-.58),(.20,5.22,-.58),(.40,5.12,-.56),(.52,4.86,-.52)],[.10,.135,.14,.14,.135,.10]),.12)     # the swell
    n=frame(unit(V(0,-.42,1)),(1,0,0)); up=frame(unit(V(0,-.42,1)),(0,1,0))
    f=add(f,egg(V(0,5.02,.50),(.56,.40,.075),up),.10)                                                            # the back, solid
    f=add(f,tube([(-.545,5.05,.51),(-.45,5.26,.60),(-.22,5.39,.65),(.22,5.39,.65),(.45,5.26,.60),(.545,5.05,.51)],[.045,.055,.058,.058,.055,.045]),.05)   # its rim
    top=V(0,5.58,-.72) if not charro else V(0,5.60,-.75)
    f=add(f,cone((0,5.22,-.60),top,.085,.062),.06)
    ax=frame(unit(V(0,1,-.28)),(0,0,1))
    return add(f,egg(top+V(0,.03,-.01),(.135,.155,.042) if not charro else (.25,.27,.045),ax),.03)
unit=H.unit
def saddle(charro=False): return mesh(seat(charro),(-.75,4.6,-1.15),(.75,5.9,.85),.036,1150)
# --- girth ----------------------------------------------------------------------------------------------
def girth():
    f=body(); pts=[around(-.62-.06*np.sin(np.radians(a)),a) for a in np.linspace(66,294,15)]; return strap(f,pts,.24,.035,.02,n=20)
# --- stirrup leather and stirrup (right side) ----------------------------------------------------------------------------
STIR=V(.60,4.66,-.10) # where it hangs
def fender():
    f=body(); rows,cols=11,7; A=np.zeros((rows,cols,3)); B=A.copy(); ys=np.linspace(4.66,3.66,rows); wd=PchipInterpolator([3.66,3.78,3.98,4.25,4.48,4.66],[.055,.085,.20,.215,.165,.12])
    for i,y in enumerate(ys):
        for j in range(cols):
            q=j/(cols-1)*2-1; z=-.10+q*float(wd(y))-.03*(4.66-y); x=ray(f,V(0,y,z),V(1,0,0)) if y>2.75 else .6
            k=np.clip((4.30-y)/.60,0,1); x=x+.115; x=x+(max(x,1.135)-x)*k*k*(3-2*k); e=.0 if i in(0,rows-1) or j in(0,cols-1) else .045; A[i,j]=(x+e,y,z); B[i,j]=(x-.01,y,z)
    # smooth it downwards so it hangs straight
    X=np.maximum.accumulate(A[:,:,0][:, :].copy(),axis=0); A[:,:,0]=X; B[:,:,0]=X-.05
    for i in(0,rows-1): B[i]=A[i]=(A[i]+B[i])/2
    for j in(0,cols-1): B[:,j]=A[:,j]=(A[:,j]+B[:,j])/2
    P,F=closed_sheet(A,B); F=outward(P-P.mean(0),F); return P,F,float(A[-1,3,0])
TREAD=3.17 # top of the tread above the ground: a sole stands here
def stirrup(x):
    """an open bell the foot goes into from behind"""
    c=V(x,TREAD+.27,-.16); w=[(0,.30),(-.17,.24),(-.275,.02),(-.265,-.20),(-.10,-.30),(.10,-.30),(.265,-.20),(.275,.02),(.17,.24),(0,.30)]
    P=np.array([c+V(a,b,0) for a,b in w]); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s=CubicSpline(k,P,bc_type='periodic'); m0=20; u=np.linspace(0,k[-1],m0+1)[:-1]; Q=s(u); T=np.roll(Q,-1,0)-np.roll(Q,1,0); T/=np.linalg.norm(T,axis=1,keepdims=True); Z=np.tile(V(0,0,1),(m0,1)); N=np.cross(T,Z)
    X=[];F=[]; r=[(-1,0),(-.8,.9),(.8,.9),(1,0),(.8,-.9),(-.8,-.9)]; m=6
    for i in range(m0):
        wd=.10+.055*np.clip((c[1]+.05-Q[i,1])/.3,0,1)
        for a,b in r: X.append(Q[i]+Z[i]*wd*a+N[i]*.030*b)
    for i in range(m0):
        for j in range(m): a,b=i*m+j,i*m+(j+1)%m; d,e=((i+1)%m0)*m+j,((i+1)%m0)*m+(j+1)%m; F+=[(a,b,e),(a,e,d)]
    X=np.array(X);F=np.array(F); return (X,F) if (np.cross(X[F[:,0]]-c,X[F[:,1]]-c)*(X[F[:,2]]-c)).sum()>0 else (X,F[:,::-1])
# --- bridle --------------------------------------------------------------------------------------------------------------
BIT=H.hp(1.46,-.125,.235)
def bridle():
    f=H.head(); h=H.hp; w,t=.080,.022
    cheek=[h(-.02,.27,.0),h(.02,.22,.17),h(.13,.06,.25),h(.34,-.02,.31),h(.62,-.10,.34),h(.92,-.115,.29),h(1.22,-.115,.225),h(1.44,-.125,.215)]
    brow=[h(.10,.02,.25),h(.17,.20,.27),h(.23,.34,.17),h(.25,.385,0),h(.23,.34,-.17),h(.17,.20,-.27),h(.10,.02,-.25)]
    a=np.linspace(0,2*np.pi,17); sc=1.16; nose=[h(sc-.05*np.cos(q),(.275 if np.cos(q)>0 else .325)*np.cos(q)*.98-.0,.225*np.sin(q)) for q in a]
    throat=[h(.14,.05,.255),h(.24,-.20,.28),h(.36,-.42,.19),h(.42,-.52,0),h(.36,-.42,-.19),h(.24,-.20,-.28),h(.14,.05,-.255)]
    c=strap(f,cheek,w,t,n=20); return join(c,flip(c),strap(f,brow,w,t,n=18),strap(f,nose[:-1]+[nose[0]],w*.95,t,n=22,loop=True),strap(f,throat,.055,.018,n=14))
def silver_head():
    f=H.head(); h=H.hp; b=ring(BIT,.082,.020,V(1,0,.05)); s=[]
    for q,r in((h(.13,.06,.25),.055),(h(1.16,-.115,.235),.042)):
        g=grad(f,q[None])[0]; q=q-g*(f(q[None])[0]-.03); s.append(button(q,g,r,.025))
    k=[b]+s; return join(*(k+[flip(x) for x in k]))
def silver_saddle(): # studs on the corners of the skirt
    k=[]
    for z,a in((-.50,56),(.44,56),(.44,38),(-.50,36)):
        p=around(z,a,.142); g=grad(body(),p[None])[0]; k.append(button(p,g,.075,.035))
    return join(*(k+[flip(x) for x in k]))
