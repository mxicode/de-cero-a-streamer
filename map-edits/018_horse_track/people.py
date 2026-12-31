"""The people at the track: who watches, the band, the riders. Every one is two solids: `Camisa` (its color can be changed in the
   place) and `Resto` (skin, jeans, boots, hat ... painted).   people() -> { name: [Solid, Solid] }
   people.py <picture.png> [names] draws them. Coordinates in studs, feet at y = 0, looking to -z, about as tall as a player."""
import sys, os, numpy as np, concurrent.futures as cf
from forge import *
import clay
from clay import V, union, add, cut, both, egg, ball, cone, plane, Loft, muscle, tube
SKIN=[rgb(224,172,130),rgb(198,142,100),rgb(168,112,74),rgb(140,90,58)]
JEANS,BLUE,BLACK,KHAKI=rgb(44,62,104),rgb(74,98,146),rgb(30,30,34),rgb(150,124,84)
BOOT,HAIR,GRAY=rgb(92,56,32),rgb(28,20,17),rgb(176,174,170)
STRAW,FELT,WHITE=rgb(224,200,150),rgb(52,38,30),rgb(240,236,226)

def ring(rows,n=20,shape=None):
    """a closed surface around the y axis: rows = (radius x, y, radius z), the first and last one close to a point. shape(p) bends it"""
    P=[(0,rows[0][1],0)]; F=[]; k=[]
    for rx,y,rz in rows[1:-1]:
        k.append(len(P)); P+=[(rx*np.cos(2*np.pi*i/n),y,rz*np.sin(2*np.pi*i/n)) for i in range(n)]
    P.append((0,rows[-1][1],0)); e=len(P)-1
    for i in range(n): j=(i+1)%n; F.append((0,k[0]+i,k[0]+j)); F.append((e,k[-1]+j,k[-1]+i))
    for a,b in zip(k,k[1:]):
        for i in range(n): j=(i+1)%n; F+=[(a+i,b+i,b+j),(a+i,b+j,a+j)]
    P=np.array(P,float); F=np.array(F); 
    if shape is not None: P=shape(P)
    T=P[F]; v=np.einsum('ij,ij->i',T[:,0],np.cross(T[:,1],T[:,2])).sum()
    return P,(F if v>0 else F[:,::-1])
def put(P,at,R=None,s=1.): return (P*s if R is None else (P*s)@np.asarray(R).T)+np.asarray(at,float)
def turn(x=0,y=0,z=0):
    a,b,c=np.radians([x,y,z]); X=np.array([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]]); Y=np.array([[np.cos(b),0,np.sin(b)],[0,1,0],[-np.sin(b),0,np.cos(b)]]); Z=np.array([[np.cos(c),-np.sin(c),0],[np.sin(c),np.cos(c),0],[0,0,1]]); return Y@X@Z
def aim(d,up=(0,1,0)):
    """a turn whose y axis goes along d"""
    y=np.asarray(d,float)/np.linalg.norm(d); x=np.cross(y,(0,0,1) if abs(y[2])<.9 else (1,0,0)); x/=np.linalg.norm(x); return np.stack([x,y,np.cross(x,y)],1)

def sombrero(color,band,wide=.98):
    """a cowboy hat: brim curled up at the sides, crown with a crease"""
    def bend(P):
        P=P.copy(); r=np.hypot(P[:,0],P[:,2]); out=np.clip((r-.40)/(wide-.40),0,1); P[:,1]+=out**1.5*(.34*np.abs(P[:,0]/np.maximum(r,1e-6))**2.2-.10*np.abs(P[:,2]/np.maximum(r,1e-6))**2)
        top=np.clip((P[:,1]-.42)/.2,0,1)*(r<.42); P[:,1]-=top*.13*np.exp(-(P[:,0]/.11)**2); P[:,0]*=1-.16*top*np.clip(-P[:,2]/.3,0,1); return P
    P,F=ring([(0,.62,0),(.14,.62,.17),(.32,.52,.39),(.375,.24,.445),(.41,.04,.485),(.70,.03,.78),(wide,.05,wide*1.08),(wide,.005,wide*1.08),(.70,-.03,.78),(.40,-.045,.47),(0,-.045,0)],16,bend)
    b,G=ring([(0,.17,0),(.30,.17,.36),(.41,.165,.485),(.42,.05,.495),(.30,.045,.36),(0,.045,0)],14)
    return [(P,F,color),(b,G,band)]
def gorra(color):
    """a cap: the shade is a flat tongue in front"""
    P,F=ring([(0,.40,0),(.2,.38,.23),(.36,.26,.41),(.42,.04,.47),(.42,-.04,.47),(0,-.04,0)],14)
    q=[]; 
    for y in(-.03,.03):
        for a in np.linspace(-62,62,7): q.append((.40*np.sin(np.radians(a)),y-.02,-.30-.55*np.cos(np.radians(a))**.6))
        q+=[(.38,y,-.2),(-.38,y,-.2)]
    g=mf.Manifold.hull_points(np.array(q,'f8')).to_mesh(); v,f=weld(np.array(g.vert_properties)[:,:3].astype(float),np.array(g.tri_verts).astype(int)); return [(P,F,color),(v,f,color*.82)]

HEAD=V(0,4.66,-.02)
def head(skin,hair,style,beard,at,R,small=1.):
    """-> bodies; style: 'corto', 'largo', 'cola', 'calvo'"""
    out=[]
    f=add(egg((0,.06,.02),(.395,.44,.44)),egg((0,-.20,-.06),(.30,.32,.34)),.10)                 # skull, jaw
    f=add(f,egg((0,-.04,-.43),(.075,.12,.11),turn(-18)),.05); f=add(f,egg((0,-.40,.06),(.20,.34,.20)),.07)      # nose, neck
    for k in(-1,1): f=add(f,egg((k*.40,-.02,.05),(.055,.12,.085)),.03)
    f=cut(f,egg((0,-.235,-.41),(.13,.012,.06)),.02)
    P,N,F=clay.mesh(f,(-.55,-.8,-.65),(.55,.55,.55),.065,220,relax=2); out.append((P,F,skin))
    for k in(-1,1):
        e=mf.Manifold.sphere(1,6).scale((.052,.07,.03)).translate((k*.155,.045,-.395)).to_mesh(); out.append((*weld(np.array(e.vert_properties)[:,:3].astype(float),np.array(e.tri_verts).astype(int)),rgb(20,15,13)))
        e=box(-.085,.085,-.016,.016,-.03,.03).rotate((0,0,k*-6)).translate((k*.155,.165,-.40)).to_mesh(); out.append((*weld(np.array(e.vert_properties)[:,:3].astype(float),np.array(e.tri_verts).astype(int)),hair*.8))
    if beard:
        e=hull((-.17,-.185,-.36),(.17,-.185,-.36),(-.15,-.235,-.36),(.15,-.235,-.36),(-.09,-.145,-.47),(.09,-.145,-.47),(-.10,-.215,-.47),(.10,-.215,-.47)).to_mesh(); out.append((*weld(np.array(e.vert_properties)[:,:3].astype(float),np.array(e.tri_verts).astype(int)),hair))
    if style!='calvo':
        h=egg((0,.10,.05),(.43,.45,.47)); face=egg((0,-.12,-.42),(.36,.42,.34)); h=cut(h,face,.05); h=cut(h,lambda p:p[:,1]+.16+.25*p[:,2],.04)
        if style=='largo': h=add(h,both(egg((0,-.30,.16),(.40,.62,.30)),lambda p:.02-p[:,2],.05),.06)
        if style=='cola': h=add(h,tube([(0,.16,.44),(0,.10,.66),(0,-.25,.72),(0,-.55,.66)],[.12,.13,.12,.05]),.05)
        P,N,F=clay.mesh(h,(-.6,-.95,-.5),(.6,.65,.8),.075,100 if style=='corto' else 150,relax=1); out.append((P,F,hair))
    return [(put(P,at,R,small),F,c) for P,F,c in out]

# where the joints are: shoulders and hips stay, the rest is up to the pose
def person(arms,legs=None,hat='vaquero',hatc=STRAW,band=None,skin=SKIN[1],hair=HAIR,style='corto',beard=False,shirt=rgb(226,226,222),sleeves='larga',pants=JEANS,boots=BOOT,
           look=(0,0,0),lean=0.,slim=1.,belt=rgb(70,42,24),small=1.,extra=None,vest=None,helmet=None):
    """arms = ((elbow, wrist, way of the hand) right, left); legs = ((knee, ankle, way of the toes) right, left)"""
    a,r=Solid('Camisa',True,smooth=55),Solid('Resto',smooth=55); up=V(0,0,0); B=[]                            # B: (P, F, color, which solid)
    hip=[V(k*.29,2.50,.02) for k in(1,-1)]; sh=[V(k*.70*slim,3.92,.04) for k in(1,-1)]
    legs=legs or ((V(.34,1.36,-.06),V(.36,.34,.03),V(.25,0,-1)),(V(-.36,1.36,-.02),V(-.40,.34,.08),V(-.35,0,-1)))
    # jeans
    f=add(egg((0,2.52,.02),(.53*slim+.03,.36,.39)),egg((0,2.30,.02),(.44,.30,.33)),.1)
    for h,(k,an,to) in zip(hip,legs): f=add(f,add(cone(h,k,.325,.235),cone(k,an,.235,.205),.06),.07)
    top=2.74; f=both(f,plane((0,top,0),(0,1,0)),.03)
    lo=np.min([p for l in legs for p in l[:2]],0)-.5; hi=np.maximum(np.max([p for l in legs for p in l[:2]],0)+.5,V(.8,2.95,.6)); lo=np.minimum(lo,V(-.8,1.9,-.6))
    P,N,F=clay.mesh(f,lo,hi,.085,200); B.append((P,F,pants,r))
    # boots
    for k,an,to in legs:
        t=to/np.linalg.norm(to); s=np.cross(t,(0,1,0)); s/=np.linalg.norm(s); u=np.cross(s,t); R=np.stack([s,u,-t],1)
        g=add(cone((0,.02,0),(0,-.17,0),.205,.17),egg((0,-.20,-.24),(.155,.125,.33)),.07); g=both(g,plane((0,-.305,0),(0,-1,0)),.02)
        P,N,F=clay.mesh(g,(-.35,-.45,-.7),(.35,.35,.35),.075,60,relax=1); B.append((put(P,an,R),F,boots,r)); h=box(-.13,.13,-.335,-.25,-.02,.19).to_mesh(); q,G=weld(np.array(h.vert_properties)[:,:3].astype(float),np.array(h.tri_verts).astype(int)); B.append((put(q,an,R),G,boots*.5,r))
    # shirt
    T=Loft([(0,.36,-.36,.50*slim,0,2.3,2.3),(.55,.40,-.38,.55*slim,0,2.3,2.3),(1.05,.45,-.43,.68*slim,0,2.4,2.4),(1.36,.39,-.42,.71*slim,0,2.4,2.4),(1.56,.27,-.33,.56*slim,0,2.2,2.2),(1.68,.19,-.23,.27,0,2,2)],(0,2.62,.02),(0,1,0),(0,0,-1),(.12,.06))
    f=T; fore=[]
    for s,(e,w,d) in zip(sh,arms):
        f=add(f,cone(s,e,.265*slim+.01,.195),.12)
        if sleeves=='larga': f=add(f,cone(e,e+(w-e)*.86,.195,.155),.05)
    pts=np.array([p for x in arms for p in x[:2]]); lo=np.minimum(pts.min(0)-.35,V(-.85,2.5,-.6)); hi=np.maximum(pts.max(0)+.35,V(.85,4.5,.6))
    f=both(f,plane((0,2.60,0),(0,-1,0)),.03); P,N,F=clay.mesh(f,lo,hi,.085,290); a.mesh(P,F,shirt)
    P,F=ring([(0,4.42,0),(.20,4.42,.21),(.255,4.36,.27),(.27,4.18,.30),(.2,4.12,.24),(0,4.12,0)],10); a.mesh(P+V(0,0,.03),F,shirt*.92)   # collar
    if vest is not None:
        g=both(lambda p:T(p)-.035,lambda p:np.abs(p[:,0])*-1+.13+.10*np.clip(p[:,1]-3.2,0,2)*(p[:,2]<0)-.5*(p[:,2]>0),.02); g=both(g,plane((0,4.12,0),(0,1,0)),.02); g=both(g,plane((0,2.66,0),(0,-1,0)),.02)
        g=cut(g,union(.02,*[ball(s+V(np.sign(s[0])*.10,-.04,0),.33) for s in sh]),.03); P,N,F=clay.mesh(g,(-1,2.4,-.7),(1,4.4,.7),.08,190,relax=1); B.append((P,F,vest,r))
    # hands and forearms
    for e,w,d in arms:
        d=np.asarray(d,float)/np.linalg.norm(d); g=add(cone(e+(w-e)*(.02 if sleeves!='larga' else .7),w,.15 if sleeves!='larga' else .125,.115),egg(w+d*.17,(.135,.20,.085),aim(d)),.05); o=np.cross(d,(0,0,1) if abs(d[2])<.8 else (1,0,0)); o/=np.linalg.norm(o); g=add(g,cone(w+d*.10,w+d*.20+o*.13,.05,.045),.04)
        q=np.array([e,w,w+d*.4]); P,N,F=clay.mesh(g,q.min(0)-.25,q.max(0)+.25,.065,84 if sleeves!='larga' else 56,relax=1); B.append((P,F,skin,r))
    # belt and buckle
    if belt is not None:
        P,F=ring([(0,2.79,0),(.40*slim,2.79,.28),(.545*slim+.01,2.78,.405),(.545*slim+.01,2.62,.405),(.40*slim,2.61,.28),(0,2.61,0)],12); B.append((P+V(0,0,.02),F,belt,r))
        h=box(-.15,.15,2.60,2.80,-.43,-.36,.03).to_mesh(); B.append((*weld(np.array(h.vert_properties)[:,:3].astype(float),np.array(h.tri_verts).astype(int)),rgb(226,196,96),r))
    R=turn(*look); at=HEAD+V(0,0,0)
    for P,F,c in head(skin,hair,style,beard,at,R): B.append((P,F,c,r))
    hats=[]; g=Solid('Gorra',True,smooth=55)
    if helmet is not None:
        P,F=ring([(0,.47,0),(.2,.45,.22),(.37,.32,.40),(.45,.10,.50),(.46,-.10,.51),(.40,-.10,.45),(0,-.05,0)],18); g.mesh(put(P,at+R@V(0,.15,.03),R),F,helmet)
        P,F=ring([(0,.05,0),(.36,.05,.30),(.40,.0,.34),(.36,-.03,.30),(0,-.03,0)],14); g.mesh(put(P,at+R@V(0,.13,-.36),R@turn(12)),F,helmet)
    if hat=='vaquero': hats=sombrero(hatc,band if band is not None else hatc*.45)
    elif hat=='gorra': hats=gorra(hatc)
    for P,F,c in hats: B.append((put(P,at+R@V(0,.27,.03),R@turn(-4)),F,c,r))
    for m,c in (extra or []):
        q=m.to_mesh(); P,F=weld(np.array(q.vert_properties)[:,:3].astype(float),np.array(q.tri_verts).astype(int)); B.append((P,F,np.asarray(c,float),r))
    for P,F,c,s in B: s.mesh(P,F,c)
    # leaning forward or back from the hips; smaller ones: children
    if lean:
        c,s=np.cos(np.radians(lean)),np.sin(np.radians(lean))
        for q in(a,r,g):
            for b in q.bodies:
                P=b['P']; k=np.clip((P[:,1]-2.35)/.45,0,1)[:,None]; y,z=P[:,1]-2.45,P[:,2]; b['P']=P*(1-k)+np.stack([P[:,0],2.45+y*c+z*s,z*c-y*s],1)*k
    if small!=1:
        for q in(a,r):
            for b in q.bodies: b['P']=b['P']*small
    return [a,r]+([g] if helmet is not None else [])

R_,L_=V(.70,3.92,.04),V(-.70,3.92,.04)
def both_arms(e,w,d): e,w,d=V(*e),V(*w),V(*d); m=V(-1,1,1); return ((e,w,d),(e*m,w*m,d*m))
BELT=both_arms((1.12,3.20,.18),(.64,2.80,-.28),(-.75,-.55,-.2))
UP=((V(1.02,4.62,-.10),V(.86,5.36,-.22),V(-.1,1,-.05)),(V(-1.00,4.60,-.06),V(-1.02,5.32,-.20),V(.05,1,0)))
CLAP=both_arms((.98,3.30,-.35),(.20,3.55,-.95),(-.25,.75,-.6))
FILM=both_arms((.92,3.42,-.50),(.34,4.35,-1.02),(-.35,.9,-.2))
FOLD=((V(.98,3.28,-.10),V(.05,3.36,-.60),V(-1,.12,.05)),(V(-.98,3.26,-.08),V(-.10,3.18,-.56),V(1,.2,.02)))
POINT=((V(1.12,4.05,-.62),V(1.02,4.20,-1.40),V(-.05,.10,-1)),(V(-1.10,3.20,.18),V(-.64,2.80,-.26),V(.75,-.55,-.2)))
RAIL=both_arms((1.00,3.30,-.75),(.45,3.42,-1.30),(-.7,.05,-.5))
SIT=((V(.42,2.42,-1.00),V(.44,1.36,-1.10),V(.2,0,-1)),(V(-.42,2.42,-1.00),V(-.46,1.36,-1.06),V(-.2,0,-1)))       # (the seat is at y 2.1: the model is put lower)
KNEES=both_arms((1.00,3.12,-.30),(.50,2.78,-.98),(-.15,-.35,-1))
def phone(at=(0,4.52,-1.10)): x,y,z=at; return [(box(x-.48,x+.48,y-.24,y+.24,z-.04,z+.04,.02),rgb(24,24,28)),(box(x-.43,x+.43,y-.20,y+.20,z+.03,z+.05),rgb(110,190,240))]
def wave():
    e=[]
    for P,F,c in sombrero(STRAW,rgb(96,56,30)): e.append((P,F,c))
    return e

def crowd():
    W=dict()
    W['Parado1']=lambda: person(BELT,hatc=STRAW,beard=True,skin=SKIN[1],shirt=rgb(236,234,226))
    W['Parado2']=lambda: person(BELT,hatc=rgb(34,32,34),skin=SKIN[2],pants=BLACK,boots=rgb(40,28,22),hair=GRAY,beard=True,vest=rgb(96,60,36))
    W['Cruzado']=lambda: person(FOLD,slim=1.03,hatc=rgb(236,232,222),beard=True,skin=SKIN[0],look=(0,14,0))
    W['Cruzado2']=lambda: person(FOLD,hat='gorra',hatc=rgb(180,30,34),skin=SKIN[2],pants=BLUE,sleeves='corta',boots=rgb(226,226,222),look=(0,-12,0))
    W['Grito1']=lambda: person(UP,hatc=STRAW,skin=SKIN[2],look=(-10,0,0),sleeves='larga')
    W['Grito2']=lambda: person(UP,hat='gorra',hatc=rgb(28,60,140),skin=SKIN[1],sleeves='corta',pants=BLUE,boots=rgb(230,230,226),look=(-8,10,0))
    W['Ella1']=lambda: person(UP,hat=None,style='largo',skin=SKIN[0],sleeves='corta',slim=.86,hair=rgb(58,34,22),look=(-8,-8,0),boots=rgb(150,90,50))
    W['Ella2']=lambda: person(CLAP,hatc=rgb(246,240,228),style='largo',skin=SKIN[1],slim=.86,pants=BLUE,boots=rgb(170,60,50),look=(0,8,0))
    W['Ella3']=lambda: person(BELT,hat=None,style='cola',skin=SKIN[2],slim=.86,sleeves='corta',pants=BLACK,look=(0,-10,0))
    W['Graba']=lambda: person(FILM,hat='gorra',hatc=rgb(30,30,34),skin=SKIN[1],sleeves='corta',pants=BLACK,boots=rgb(232,232,230),extra=phone())
    W['Apunta']=lambda: person(POINT,hatc=FELT,skin=SKIN[2],look=(0,-10,0),beard=True)
    W['Recargado']=lambda: person(RAIL,hatc=STRAW,skin=SKIN[3],lean=16,look=(8,0,0),beard=True)
    W['Sentado1']=lambda: person(KNEES,SIT,hatc=rgb(236,232,222),skin=SKIN[1],beard=True)
    W['Sentado2']=lambda: person(CLAP,SIT,hat='gorra',hatc=rgb(24,110,60),skin=SKIN[2],sleeves='corta',pants=BLUE)
    W['Ella4']=lambda: person(KNEES,SIT,hat=None,style='largo',skin=SKIN[0],slim=.86,sleeves='corta',hair=rgb(36,24,20))
    W['Morro']=lambda: person(UP,hatc=STRAW,skin=SKIN[1],small=.72,look=(-12,0,0))
    W['Abuelo']=lambda: person(KNEES,SIT,hatc=rgb(230,210,170),hair=GRAY,beard=True,skin=SKIN[2],pants=KHAKI)
    def waves():
        s=person(((V(1.08,4.55,-.12),V(1.20,5.32,-.25),V(.1,1,0)),(V(-1.10,3.20,.18),V(-.64,2.80,-.26),V(.75,-.55,-.2))),hat=None,skin=SKIN[1],beard=True,look=(-8,6,0))
        for P,F,c in sombrero(STRAW,rgb(96,56,30)): s[1].mesh(put(P,(1.62,5.72,-.30),turn(20,0,-62)),F,c)
        return s
    W['Ondea']=waves
    return W

GOLD,SILVER,NOIR=rgb(232,184,72),rgb(214,218,226),rgb(24,24,28)
def bell(a,b,r0,r1,n=16,steps=6,k=3.2):
    """a horn that opens from a (radius r0) to b (radius r1), as a stack of slices"""
    a,b=V(*a),V(*b); out=[]
    for i in range(steps):
        t0,t1=i/steps,(i+1)/steps; q=lambda t: r0+(r1-r0)*t**k; out.append((rod(a+(b-a)*t0,a+(b-a)*(t1+.01),q(t0),n,q(t1)),GOLD))
    return out
def coil(points,r,color,n=8): return [(rod(V(*a),V(*b),r,n),color) for a,b in zip(points,points[1:])]
def band():
    W=dict(); suit=dict(hatc=rgb(240,236,226),pants=NOIR,boots=NOIR,shirt=rgb(28,70,170),beard=True)
    def tuba():
        loop=[(.98*np.cos(a)*1.0,3.35+.95*np.sin(a)*1.0,-.10-.62*np.cos(a)*0+.55*np.sin(a)*.35) for a in np.linspace(-2.2,3.4,15)]
        e=coil(loop,.17,GOLD)+coil([loop[-1],(-.95,4.6,.35),(-.70,5.75,.25),(-.35,6.35,-.05)],.24,GOLD)+bell((-.35,6.35,-.05),(-.10,6.62,-1.05),.26,.94,k=2.1)+coil([(.55,3.05,-.62),(.45,3.9,-.70),(.12,4.40,-.62)],.07,GOLD)
        for i in range(3): e.append((rod((.32+.2*i,2.95,-.62),(.32+.2*i,3.55,-.62),.085,8),SILVER))
        return person(((V(1.02,3.30,-.30),V(.60,3.28,-.86),V(-.5,-.2,-.4)),(V(-1.12,3.35,-.05),V(-.98,2.95,-.55),V(.4,.5,-.3))),extra=e,skin=SKIN[1],slim=1.08,**suit)
    def trompeta(k=0):
        e=coil([(.10,4.42,-.52),(.12,4.44,-1.75)],.055,GOLD)+bell((.12,4.44,-1.75),(.13,4.46,-2.45),.06,.34)+coil([(.12,4.22,-.85),(.12,4.20,-1.6)],.05,GOLD)
        for i in range(3): e.append((rod((.12,4.08,-1.02-.14*i),(.12,4.62,-1.02-.14*i),.06,8),SILVER))
        return person(both_arms((.92,3.55,-.45),(.24,4.05,-1.08),(-.3,.8,-.3)),extra=e,skin=SKIN[2] if k else SKIN[0],**suit)
    def clarinete():
        e=coil([(.0,4.38,-.50),(.0,3.05,-1.18)],.075,NOIR)+[(rod((0,3.10,-1.155),(0,2.82,-1.30),.08,10,.19),NOIR)]
        for i in range(4): e.append((rod((-.09,4.0-.24*i,-.70-.122*i),(.09,4.0-.24*i,-.70-.122*i),.05,6),SILVER))
        return person(((V(.95,3.10,-.20),V(.20,3.35,-.92),V(-.6,.3,-.4)),(V(-.95,3.20,-.25),V(-.20,3.82,-.72),V(.6,.3,-.4))),extra=e,skin=SKIN[1],**suit)
    def tambora():
        e=[(disc(-.62,.62,2.55,-1.55,1.18,20),rgb(188,28,32))]
        for x in(-.66,.56): e.append((disc(x,x+.10,2.55,-1.55,1.24,20),rgb(244,240,228)))
        e+=[(rod((0,3.72,-1.55),(0,3.98,-1.55),.05,6),SILVER),(rod((0,3.96,-1.55),(0,4.03,-1.55),.62,18),GOLD),(rod((0,4.12,-1.55),(0,4.19,-1.55),.62,18),GOLD)]
        for k in(-1,1): e+=[(rod((k*.5,1.5,-1.55),(k*.95,0,-2.2),.06,6),SILVER),(rod((k*.5,1.5,-1.55),(k*.95,0,-.95),.06,6),SILVER)]
        e+=[(rod((1.02,3.35,-1.05),(.80,2.75,-1.75),.05,6),rgb(196,160,110)),(rod((.82,2.82,-1.68),(.74,2.60,-1.92),.16,8),rgb(240,236,226))]
        return person(((V(1.12,3.28,-.30),V(1.05,3.30,-.92),V(-.1,.1,-1)),(V(-.98,3.45,-.35),V(-.34,3.98,-1.10),V(.5,.2,-.5))),extra=e,skin=SKIN[3],slim=1.1,**suit)
    def tarola():
        e=[(rod((0,2.62,-1.35),(0,3.10,-1.35),.66,18),SILVER),(rod((0,3.09,-1.35),(0,3.16,-1.35),.68,18),rgb(244,240,228))]
        for a in range(3): e.append((rod((0,2.6,-1.35),(.85*np.cos(2.1*a+.5),0,-1.35+.85*np.sin(2.1*a+.5)),.06,6),SILVER))
        for k in(-1,1): e.append((rod((k*.62,3.42,-.92),(k*.10,3.24,-1.42),.035,5),rgb(196,160,110)))
        return person(both_arms((1.02,3.18,-.25),(.66,3.34,-.82),(-.2,.1,-1)),extra=e,skin=SKIN[2],**suit)
    def canta():
        e=[(rod((.30,4.18,-.86),(.16,4.42,-.62),.065,8),NOIR),(mf.Manifold.sphere(.115,10).translate((.13,4.47,-.56)),rgb(150,152,158))]
        return person(((V(.98,3.45,-.45),V(.36,4.02,-.95),V(-.4,.8,.2)),(V(-1.16,4.02,-.35),V(-1.62,4.72,-.65),V(-.3,.9,-.3))),extra=e,skin=SKIN[1],hatc=NOIR,band=GOLD,pants=NOIR,boots=rgb(120,30,28),beard=True,vest=rgb(150,24,30))
    W.update(Tuba=tuba,Trompeta=trompeta,Trompeta2=lambda:trompeta(1),Clarinete=clarinete,Tambora=tambora,Tarola=tarola,Canta=canta); return W

def staff():
    W=dict()
    def juez(): # gives the start
        e=[(rod((1.02,5.05,-.30),(1.10,7.0,-.42),.045,6),rgb(230,230,226)),(hull(*[(x,y,z) for x in(1.075,1.115) for y,z in((5.75,-.36),(6.95,-.40),(5.95,.95),(6.85,1.05))]),rgb(24,140,66))]
        return person(((V(1.05,4.60,-.12),V(1.00,5.12,-.25),V(0,1,-.08)),(V(-1.10,3.20,.18),V(-.64,2.80,-.26),V(.75,-.55,-.2))),hatc=rgb(240,236,226),pants=KHAKI,skin=SKIN[1],beard=True,hair=GRAY,vest=rgb(30,110,60),extra=e)
    def don(): # the one who runs the place, with his list
        e=[(box(-.42,.42,-.02,.03,-.62,.40,.01).rotate((38,0,0)).translate((-.12,3.52,-1.0)),rgb(150,108,62)),(box(-.36,.36,.03,.05,-.54,.36).rotate((38,0,0)).translate((-.12,3.52,-1.0)),rgb(250,250,246))]
        return person(((V(1.02,3.20,-.20),V(.42,3.62,-.98),V(-.6,.1,-.5)),(V(-.98,3.12,-.28),V(-.52,3.28,-.88),V(.5,.2,-.6))),hatc=NOIR,band=GOLD,pants=NOIR,boots=rgb(120,74,40),skin=SKIN[2],beard=True,vest=rgb(118,72,38),slim=1.1,extra=e)
    def groom(): # leads a horse: the rope goes from his right hand
        return person(((V(1.02,3.30,-.05),V(1.25,3.05,.62),V(.3,.1,1)),(V(-.96,3.12,.05),V(-.98,2.42,-.12),V(0,-1,-.05))),legs=((V(.33,1.40,-.28),V(.33,.36,-.42),V(.06,0,-1)),(V(-.33,1.36,.10),V(-.35,.40,.52),V(-.06,-.12,-1))),hatc=STRAW,skin=SKIN[3],pants=BLUE)
    def doc():
        e=[(box(-1.32,-.92,1.55,2.25,-.75,.35,.05),rgb(150,96,50)),(rod((-1.12,2.25,-.35),(-1.12,2.42,-.2),.04,5),NOIR),(rod((-1.12,2.42,-.2),(-1.12,2.25,-.02),.04,5),NOIR)]
        return person(((V(1.0,3.2,.1),V(.95,2.5,-.2),V(0,-1,-.1)),(V(-.98,3.2,.05),V(-1.10,2.50,-.15),V(0,-1,-.02))),hat=None,skin=SKIN[0],pants=KHAKI,boots=BOOT,vest=rgb(238,240,242),hair=rgb(70,48,34))
    W.update(Juez=juez,DonNacho=don,Caballerango=groom,Doctora=doc); return W

RIDE_UP,RIDE_BACK=1.34,.10 # where its feet (y = 0) are, compared with the middle of the horse
def rider():
    """a jockey, crouched over the neck; the middle of the horse (its Chassis) is at 0, its back 3.4 above that.
       `Gorra` (cap and sleeves ends) has the second color of the stable"""
    legs=((V(.98,1.92,-.50),V(1.02,1.02,.16),V(.12,-.12,-1)),(V(-.98,1.92,-.50),V(-1.02,1.02,.16),V(-.12,-.12,-1)))
    A=both_arms((.92,3.86,-.62),(.30,3.92,-1.30),(-.2,.55,-.8))
    return person(A,legs,hat=None,style='calvo',skin=SKIN[1],pants=rgb(242,242,238),boots=rgb(24,22,24),look=(42,0,0),lean=56,slim=.9,belt=NOIR,shirt=rgb(220,40,40),helmet=rgb(250,214,60))
def everybody(): return {**crowd(),**band(),**staff(),'Jinete':rider}
def make(n): return everybody()[n]()
if __name__=='__main__':
    W=everybody(); want=sys.argv[2:] or list(W); at=[]; cams=[]
    with cf.ProcessPoolExecutor(4) as ex: made=dict(zip(want,ex.map(make,want)))
    for i,n in enumerate(want):
        s=made[n]; x=i*30; print('%-10s'%n,[(q.name,len(q.bodies),q.tris()) for q in s],[clay.flaws(b['P'],b['F']) for q in s for b in q.bodies if clay.flaws(b['P'],b['F'])])
        for q in s: at.append((q,(x,0,0),0))
        cams+=[(-158,8,11.5,x,2.9,0,32),(35,10,11.5,x,2.9,0,32)] if os.environ.get('TWO') else [(-155,8,11.5,x,2.9,0,32)]
    draw(at,sys.argv[1],cams,size=(360,440),cols=6,scale=1)
