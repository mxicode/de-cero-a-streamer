"""The horse in clay. Ground y=0, x right, y up, z back (it looks to -z). Units: studs (the rider is 5.3 tall)."""
import numpy as np
from scipy.spatial import cKDTree
from clay import *

# --- where the bones turn (right side) -----------------------------------------------------------------------------
J=dict(
    neck=V(0,4.20,-1.42), head=V(0,6.02,-2.60), ear=V(.165,6.33,-2.70),
    shoulder=V(.40,4.45,-1.10), elbow=V(.58,3.00,-1.42), knee=V(.57,1.66,-1.48), fetlock=V(.57,.68,-1.48), hoof=V(.57,.30,-1.70),
    hip=V(.40,4.15,1.40), stifle=V(.60,3.00,1.12), hock=V(.55,2.02,2.08), hfetlock=V(.55,.70,1.98), hhoof=V(.55,.30,1.78),
    dock=V(0,4.60,2.12))
def unit(v): return v/np.linalg.norm(v)
def towards(a,b): return unit(J[b]-J[a])
def bend(a,b,c): return unit(towards(a,b)+towards(b,c))     # the plane between two bones

# --- the trunk -----------------------------------------------------------------------------------------------------
TRUNK=Loft([ # z   top   bottom width  widest up   down
    (-2.02, 4.20, 2.98, .52, 3.52, 1.9, 2.0),
    (-1.80, 4.52, 2.84, .62, 3.54, 1.8, 2.1),
    (-1.50, 4.82, 2.74, .68, 3.56, 1.65,2.1),
    (-1.15, 4.97, 2.66, .72, 3.54, 1.55,2.1),
    (-0.80, 4.93, 2.61, .77, 3.50, 1.6, 2.1),
    (-0.40, 4.81, 2.59, .82, 3.48, 1.75,2.1),
    ( 0.05, 4.74, 2.61, .85, 3.50, 1.85,2.1),
    ( 0.45, 4.75, 2.70, .84, 3.56, 1.9, 2.1),
    ( 0.85, 4.82, 2.88, .79, 3.70, 2.0, 2.0),
    ( 1.20, 4.90, 3.12, .74, 3.90, 2.1, 2.0),
    ( 1.50, 4.93, 3.32, .72, 4.02, 2.2, 2.0),
    ( 1.80, 4.86, 3.48, .67, 4.06, 2.2, 2.0),
    ( 2.05, 4.70, 3.62, .54, 4.08, 2.2, 2.0)],(0,0,0),(0,0,1),(0,1,0),caps=(.26,.30))
def trunk():
    f=TRUNK
    f=add(f,mirror(egg((.30,3.46,-1.96),(.30,.40,.32))),.20)          # breast muscles
    f=add(f,mirror(egg((.40,4.12,1.62),(.42,.62,.72))),.30)           # croup
    f=cut(f,cone((0,3.10,-2.36),(0,3.95,-2.40),.05,.03),.12)          # the line between the breast muscles
    f=cut(f,cone((0,5.02,1.30),(0,4.84,2.12),.03,.03),.12)            # the line on the croup
    return f

# --- neck ----------------------------------------------------------------------------------------------------------
NECK=np.array([ # crest (z,y), throat (z,y), half width
    (-0.42,4.62,-1.50,3.15,.52),
    (-0.90,4.90,-1.98,3.55,.50),
    (-1.24,5.24,-2.16,4.02,.44),
    (-1.53,5.60,-2.26,4.48,.375),
    (-1.82,5.93,-2.35,4.90,.325),
    (-2.12,6.18,-2.48,5.26,.292),
    (-2.44,6.35,-2.70,5.52,.275),
    (-2.70,6.42,-2.92,5.68,.25)])
def neck_only():
    n=NECK; t=np.arange(len(n)); u=np.linspace(0,len(n)-1,48); q=np.stack([CubicSpline(t,n[:,i])(u) for i in range(5)],1)
    a=q[:,:2][:,::-1]; b=q[:,2:4][:,::-1]; c=(a+b)/2; h=np.linalg.norm(a-b,axis=1)/2; w=q[:,4]   # (y,z)
    ax=(a-b)/(2*h[:,None]); T=np.stack([-ax[:,1],ax[:,0]],1); T*=np.sign((T*np.gradient(c,axis=0)).sum(1))[:,None]   # along the neck, square to the section
    m=len(c); off=(c*T).sum(1)
    def raw(p):
        yz=p[:,1:]; D=yz@T.T-off[None]                       # how far past each section
        neg=D<0; i=np.where(neg.any(1),neg.argmax(1),m-1); i=np.clip(i,1,m-1); r=np.arange(len(p)); d0,d1=D[r,i-1],D[r,i]
        f=np.clip(d0/np.where(np.abs(d0-d1)<1e-9,1e-9,d0-d1),0,1); k=i-1; over=np.maximum(-D[:,0],0)+np.where(neg.any(1),0,np.maximum(D[:,-1],0))
        L=lambda A:(A[k]*(1-f)[:,None]+A[k+1]*f[:,None]) if A.ndim==2 else A[k]*(1-f)+A[k+1]*f
        aa=L(ax); aa/=np.linalg.norm(aa,axis=1,keepdims=True); hh=L(h); v=((yz-L(c))*aa).sum(1)
        x=np.abs(p[:,0]); wy=-.15*hh; vv=np.where(v>wy,(v-wy)/(hh-wy),(wy-v)/(hh+wy)); ex=np.where(v>wy,1.6,1.95); r0=((x/L(w))**ex+vv**ex)**(1/ex)
        return np.sqrt(r0*r0+(over/.28)**2)-1
    return lambda p: field(raw,p)
def front_skin():
    """trunk and neck as one skin"""
    f=add(trunk(),neck_only(),.34)
    return add(f,mirror(tube([(.36,3.62,-1.98),(.31,4.45,-2.08),(.235,5.10,-2.33),(.16,5.62,-2.52)],[.13,.11,.085,.05])),.20)  # the long muscle along the throat
NECKCUT=unit(V(0,-.70,.72))   # out of the neck, into the trunk
def shoulder_only():
    f=muscle((.42,3.86,-1.42),(.33,.44,.92),(.10,-.88,-.42))
    f=add(f,cone((.50,3.50,-1.84),(.56,3.10,-1.46),.24,.26),.18)
    return add(f,muscle((.52,3.50,-1.16),(.25,.34,.52),(.04,-.95,-.16)),.16)   # triceps
def thigh_only():
    f=muscle((.42,3.86,1.56),(.40,.70,.98),(.08,-.93,.02))
    f=add(f,cone((.46,3.95,2.02),(.54,2.90,1.84),.34,.23,.85),.25)     # the back of the thigh
    return add(f,cone((.46,3.75,1.22),(.60,3.02,1.13),.36,.25,.9),.22)   # to the stifle

# --- head: measured along the face from the poll (s) and up from its middle line (n) ---------------------------------
HO=V(0,6.06,-2.58); HU=unit(V(0,-.735,-.678)); HN=unit(V(0,.678,-.735))   # (HN: out of the forehead)
def hp(s,n,x=0.): return HO+HU*s+HN*n+V(x,0,0)
HX=np.stack([V(1,0,0),HN,HU],1)
def head():
    f=Loft([ # s  face  jaw  width widest  exponents
        ( .02, .30,-.33,.225,.04,2.0,2.0),
        ( .22, .365,-.46,.290,.06,2.2,1.9),
        ( .46, .385,-.525,.330,.07,2.5,1.8),
        ( .70, .362,-.505,.322,.06,2.6,1.8),
        ( .92, .318,-.415,.275,.05,2.6,1.8),
        (1.15, .272,-.320,.225,.03,2.5,1.9),
        (1.40, .245,-.270,.202,.00,2.3,2.0),
        (1.60, .235,-.268,.212,-.01,2.2,2.1),
        (1.76, .200,-.262,.208,-.03,2.1,2.1)],HO,HU,HN,caps=(.22,.17))
    f=add(f,mirror(egg(hp(.50,-.20,.225),(.13,.30,.32),HX)),.10)        # cheek
    f=add(f,mirror(egg(hp(.56,.175,.275),(.095,.075,.17),HX)),.09)      # brow
    f=cut(f,mirror(egg(hp(.665,.085,.365),(.075,.085,.13),HX)),.05)     # eye socket
    f=add(f,mirror(cone(hp(.80,-.02,.25),hp(1.32,.03,.185),.05,.03)),.09) # the bone under the eye
    f=add(f,mirror(egg(hp(1.70,.06,.150),(.085,.085,.13),HX)),.08)      # nostril rim
    f=cut(f,mirror(egg(hp(1.745,.055,.222),(.055,.045,.078),HX)),.035)   # nostril
    f=add(f,mirror(egg(hp(1.78,-.175,.07),(.12,.075,.12),HX)),.06)      # lower lip and chin
    f=cut(f,mirror(cone(hp(1.40,-.135,.250),hp(1.99,-.105,.075),.022,.022)),.05) # mouth
    return f
EYE=hp(.655,.095,.268)
def ear():
    a=J['ear']; tip=a+V(.045,.43,-.015); ax=frame(tip-a,(0,0,1)); m=(a+tip)/2
    f=both(egg(m+V(-.035,-.06,0),(.150,.105,.31),ax),egg(m+V(.045,-.06,0),(.150,.105,.31),ax),.02)
    return cut(f,egg(m+V(.012,.0,-.105),(.070,.080,.20),ax),.03)

# --- legs: one skin each -------------------------------------------------------------------------------------------
def cannon(k,b):
    f=cone(k+V(0,-.02,0),b+V(0,.05,0),.155,.135,.84)
    f=add(f,cone(k+V(0,-.10,.10),b+V(0,.12,.10),.070,.075,.8),.06)     # tendons
    f=add(f,egg(b+V(0,0,.01),(.152,.150,.165)),.07)                  # fetlock
    return add(f,egg(b+V(0,-.04,.13),(.085,.10,.08)),.06)
def hoofed(b,h,wide=1.):
    top=V(b[0],.375,h[2]+.035); low=V(b[0],0,h[2]-.075)
    f=cone(b,top+V(0,.02,.02),.132,.150,.92)
    def horn(p):                                                       # a cut cone, wider at the ground, higher in front
        y=np.clip(p[:,1],-.2,.5)/.375; cz=low[2]+(top[2]-low[2])*y; r=(.265-.075*y)*wide; q=np.sqrt((p[:,0]-b[0])**2+((p[:,2]-cz)*.93)**2)
        return smax((q-r)*.92,p[:,1]-(.40-.28*(p[:,2]-h[2])),.05)
    f=add(f,horn,.045)
    f=add(f,egg((b[0],.375,h[2]+.045),(.205*wide,.05,.215)),.04)        # the crown of the hoof
    return lambda p: smax(f(p),-p[:,1],.012)
def front_leg():
    e,k=J['elbow'],J['knee']
    f=cone(e+V(0,.05,.02),k+V(0,.10,0),.300,.150,.86)
    f=add(f,muscle((.60,2.62,-1.56),(.215,.19,.44),(0,-1,-.02)),.12)
    f=add(f,muscle((.58,2.70,-1.26),(.19,.17,.42),(0,-1,-.10)),.12)
    f=add(f,egg(k+V(0,.02,-.02),(.172,.18,.188)),.09)               # knee
    f=add(f,egg(k+V(0,.05,.13),(.085,.11,.07)),.06)
    f=add(f,cannon(k,J['fetlock']),.05)
    return add(f,hoofed(J['fetlock'],J['hoof']),.04)
def hind_leg():
    s,h=J['stifle'],J['hock']
    f=add(thigh_only(),cone(s+V(0,-.02,.10),h+V(0,.12,-.06),.290,.142,.82),.16)
    f=add(f,muscle((.58,2.72,1.62),(.21,.27,.46),(-.02,-.80,.58)),.14)
    f=add(f,cone((.56,2.72,1.94),(.55,2.22,2.27),.090,.062),.10)       # the big tendon
    f=add(f,egg(h+V(0,0,-.01),(.162,.20,.195)),.09)                   # hock
    f=add(f,cone(h+V(0,-.02,.10),h+V(0,.20,.205),.088,.078),.08)        # its point
    f=add(f,cannon(h+V(0,0,-.02),J['hfetlock']),.05)
    return add(f,hoofed(J['hfetlock'],J['hhoof'],.95),.04)

# --- the pieces ----------------------------------------------------------------------------------------------------
def region(skin,g,slope):
    """only the part of a skin around g: outside of it the surface sinks away, first gently, then quickly"""
    def f(p): d=np.maximum(g(p),0); return skin(p)+slope*d+4*np.maximum(d-.25,0)
    w=getattr(skin,'shade',skin)
    def shade(p): d=np.maximum(g(p),0); return w(p)+slope*.25*np.maximum(d-.10,0)+4*np.maximum(d-.25,0)
    f.shade=shade
    return f
def torso(): return piece(front_skin(),(J['neck']+V(0,.10,-.10),-NECKCUT,.75))
def neck(): return piece(front_skin(),(J['neck']+V(0,.10,-.10),NECKCUT,.80))
def front_limb(): return add(shoulder_only(),front_leg(),.20)
def shoulder():
    skin=add(trunk(),front_limb(),.14)
    return region(piece(skin,(J['elbow'],V(0,-1,0),.30)),add(muscle((.55,3.86,-1.42),(.60,.40,.86),(.08,-.88,-.42)),egg((.6,3.35,-1.42),(.6,.62,.52)),.2),.36)
def forearm(): return piece(front_limb(),(J['elbow'],V(0,1,0),.32),(J['knee'],V(0,-1,0),.165))
def fcannon(): return piece(front_leg(),(J['knee'],V(0,1,0),.165),(J['fetlock'],bend('knee','fetlock','hoof'),.14))
def fhoof(): return piece(front_leg(),(J['fetlock'],-bend('knee','fetlock','hoof'),.14))
def thigh():
    skin=add(trunk(),hind_leg(),.26); n=bend('hip','stifle','hock')
    return region(piece(skin,(J['stifle'],n,.34)),add(muscle((.55,3.80,1.60),(.60,.62,.86),(0,-1,.03)),egg((.6,3.3,1.5),(.6,.6,.70)),.2),.36)
def gaskin(): n=bend('hip','stifle','hock'); return piece(hind_leg(),(J['stifle'],-n,.32),(J['hock'],bend('stifle','hock','hfetlock'),.18))
def hcannon(): return piece(hind_leg(),(J['hock'],-bend('stifle','hock','hfetlock'),.18),(J['hfetlock'],bend('hock','hfetlock','hhoof'),.14))
def hhoof(): return piece(hind_leg(),(J['hfetlock'],-bend('hock','hfetlock','hhoof'),.14))

SHAPES={ # name: field, low corner, high corner, cell, triangles
    'Torso':   (torso,   (-1.1,2.4,-2.6),(1.1,5.3,2.6),.055,1700),
    'Cuello':  (neck,    (-.75,3.2,-3.2),(.75,6.7,-.5),.05,1000),
    'Cabeza':  (head,    (-.55,4.3,-4.25),(.55,6.75,-2.2),.032,2200),
    'Oreja':   (ear,     (.0,6.15,-2.95),(.5,7.05,-2.4),.02,190),
    'Hombro':  (shoulder,(.0,2.5,-2.4),(1.05,4.95,-.5),.045,560),
    'Antebrazo':(forearm,(.15,1.3,-2.0),(1.05,3.5,-.9),.035,400),
    'Cana':    (fcannon, (.3,.4,-1.8),(.86,1.95,-1.1),.028,280),
    'Casco':   (fhoof,   (.25,-.1,-2.15),(.91,.95,-1.2),.026,340),
    'Muslo':   (thigh,   (-.1,2.3,.5),(1.1,4.9,2.7),.05,640),
    'Pierna':  (gaskin,  (.2,1.65,.7),(1.05,3.5,2.6),.036,500),
    'CanaT':   (hcannon, (.3,.4,1.6),(.86,2.35,2.5),.028,290),
    'CascoT':  (hhoof,   (.25,-.1,1.35),(.91,1.0,2.3),.026,340),
}
def build(names=None,quick=False):
    out={}
    for n,(f,lo,hi,cell,tris) in SHAPES.items():
        if names and n not in names: continue
        out[n]=mesh(f(),lo,hi,cell*(1.35 if quick else 1),tris)
    return out
