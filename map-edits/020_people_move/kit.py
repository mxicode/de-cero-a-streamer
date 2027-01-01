"""The pieces people are put together from, so that they can move. Every piece stands in its own joint: the joint is at (0,0,0), an arm or
   a leg hangs down from it (-y), the front is -z. Most are one color that the place gives them (shirt, skin, trousers), so the same few
   shapes make hundreds of different people; only heads, hats and things in their hands bring their own colors.
   Made with the sculptor of the people at the horse track (../018_horse_track/people.py).
   everybody() -> { piece: [Solid] }.   kit.py <picture.png> [names] draws pieces, kit.py <picture.png> + draws whole people"""
import sys, os, numpy as np, concurrent.futures as cf
HERE=os.path.dirname(os.path.abspath(__file__))
for d in('019_arrancones','018_horse_track','017_horse'): sys.path.insert(0,os.path.join(HERE,'..',d))
from forge import *
import clay, people as P, gente as G
from clay import V, union, add, cut, both, egg, ball, cone, plane, Loft, tube
from people import SKIN, STRAW, FELT, GRAY, HAIR, ring, put, turn, sombrero, gorra, bell, coil, GOLD, SILVER, NOIR

WAIST,NECK,SHOULDER,HIP=V(0,2.62,.02),V(0,4.22,.03),V(.70,3.92,.04),V(.29,2.50,.02)   # where the joints are on somebody who stands at 0
UPPER,FORE,THIGH,SHIN=.82,.84,1.14,1.02                                                  # elbow, wrist, knee, ankle: this far from the joint before
WHITE=rgb(240,236,226)

def solid(name,paint=True,smooth=60): return Solid(name,paint,smooth=smooth)
def clayed(s,f,lo,hi,cell,tris,color=(.8,.8,.8),relax=2): P_,N,F=clay.mesh(f,lo,hi,cell,tris,relax=relax); s.mesh(P_,F,color); return s
def raw(m): g=m.to_mesh(); return weld(np.array(g.vert_properties)[:,:3].astype(float),np.array(g.tri_verts).astype(int))
def things(s,items,off=(0,0,0)):
    for m,c in items: a,F=raw(m); s.mesh(a-np.asarray(off,float),F,np.asarray(c,float))
    return s

# ------------------------------------------------------------- the body
def camisa(slim):
    """from the hips to the collar, worn over the trousers; round at the shoulders, where the sleeves turn"""
    T=Loft([(-.22,.43,-.44,max(.60,.60*slim),0,2.5,2.5),(.15,.35,-.37,.50*slim,0,2.3,2.3),(.55,.39,-.38,.55*slim,0,2.3,2.3),(1.05,.44,-.43,.66*slim,0,2.4,2.4),(1.34,.38,-.42,.68*slim,0,2.4,2.4),(1.54,.26,-.32,.52*slim,0,2.2,2.2),(1.64,.19,-.23,.27,0,2,2)],(0,2.62,.02),(0,1,0),(0,0,-1),(.03,.06))
    f=T
    for k in(-1,1): f=add(f,ball(SHOULDER*V(k*slim,1,1),.255*slim+.01),.13)
    s=solid('Camisa',smooth=55); clayed(s,lambda p:f(p+WAIST),V(-.95,-.3,-.6),V(.95,1.8,.6),.095,190)
    p,F=ring([(0,4.42,0),(.20,4.42,.21),(.255,4.36,.27),(.27,4.18,.30),(.2,4.12,.24),(0,4.12,0)],9); s.mesh(p+V(0,0,.03)-WAIST,F,(.8,.8,.8)); return [s]
def chaleco(): # a vest, an overall, a white coat: over any shirt
    T=Loft([(-.20,.42,-.43,.60,0,2.3,2.3),(.15,.40,-.42,.545,0,2.3,2.3),(.55,.44,-.43,.60,0,2.3,2.3),(1.05,.49,-.48,.70,0,2.4,2.4),(1.34,.43,-.47,.69,0,2.4,2.4),(1.50,.31,-.37,.50,0,2.2,2.2)],(0,2.62,.02),(0,1,0),(0,0,-1),(.03,.05))
    f=both(T,lambda p:-np.abs(p[:,0])+.13+.10*np.clip(p[:,1]-3.2,0,2)*(p[:,2]<0)-.5*(p[:,2]>0),.02)
    for k in(-1,1): f=cut(f,ball(SHOULDER*V(k*1.12,.985,1),.34),.04)
    return [clayed(solid('Chaleco',smooth=50),lambda p:f(p+WAIST),V(-.9,-.3,-.65),V(.9,1.7,.65),.09,190,relax=1)]
def blindaje(): # a soldier's vest: closed, with pockets in front
    T=Loft([(.22,.43,-.45,.60,0,2.6,2.6),(.55,.46,-.47,.63,0,2.6,2.6),(1.05,.51,-.52,.71,0,2.6,2.6),(1.30,.46,-.49,.66,0,2.4,2.4),(1.46,.33,-.39,.46,0,2.2,2.2)],(0,2.62,.02),(0,1,0),(0,0,-1),(.03,.05))
    for k in(-1,1): T=cut(T,ball(SHOULDER*V(k*1.12,.985,1),.33),.04)
    s=clayed(solid('Chaleco',smooth=50),lambda p:T(p+WAIST),V(-.9,.0,-.7),V(.9,1.7,.7),.095,150,relax=1)
    for x in(-.34,0,.34): s.mesh(*raw(box(x-.14,x+.14,.42,.78,-.58,-.40,.02)),(.8,.8,.8))
    return [s]
def manga(slim): # a sleeve, rolled up at the elbow
    f=add(cone((0,0,0),(0,-UPPER,0),.258*slim+.01,.186*slim+.012),cone((0,-UPPER+.10,0),(0,-UPPER-.04,0),.203*slim+.012,.203*slim+.012),.03); return [clayed(solid('Manga'),f,V(-.35,-1.2,-.35),V(.35,.4,.35),.075,66)]
def puno(): return [clayed(solid('Puno'),cone((0,0,0),(0,-.74,0),.200,.158),V(-.3,-1.,-.3),V(.3,.3,.3),.07,46)]
def mano(): # forearm and hand, the thumb in front
    f=add(cone((0,0,0),(0,-FORE,0),.152,.110),egg((0,-1.03,0),(.088,.215,.140)),.05); f=add(f,cone((0,-.93,-.09),(0,-1.09,-.205),.055,.045),.03); return [clayed(solid('Mano'),f,V(-.3,-1.5,-.4),V(.3,.3,.3),.055,92)]
def legs(pose,who):
    """trousers and boots in one pose: whoever stands at a barrier or sits needs no more"""
    f=add(egg((0,2.44,.02),(.47,.34,.355)),egg((0,2.28,.02),(.44,.30,.33)),.1); B=[]
    for k,(kn,an,to) in zip((1,-1),pose): f=add(f,add(cone(HIP*V(k,1,1)-V(k*.02,.06,0),kn,.285,.235),cone(kn,an,.235,.205),.06),.07)
    f=both(f,plane((0,2.66,0),(0,1,0)),.03); q=np.array([p for l in pose for p in l[:2]])
    s=clayed(solid('Pantalon'),f,np.minimum(q.min(0)-.5,V(-.8,1.9,-.6)),np.maximum(q.max(0)+.5,V(.8,2.95,.6)),.092 if who=='S' else .10,166 if who=='S' else 150); b=solid('Botas')
    for kn,an,to in pose:
        t=to/np.linalg.norm(to); x=np.cross(t,(0,1,0)); x/=np.linalg.norm(x); R=np.stack([x,np.cross(x,t),-t],1); p,F=boot(); b.mesh(put(p,an,R),F,(.8,.8,.8))
    return [s,b]
def boot():
    g=add(cone((0,.02,0),(0,-.17,0),.212,.175),egg((0,-.20,-.24),(.158,.125,.33)),.07); g=both(g,plane((0,-.32,0),(0,-1,0)),.02); p,N,F=clay.mesh(g,(-.35,-.45,-.7),(.35,.35,.35),.085,60,relax=1); return p,F
STAND=((V(.34,1.36,-.06),V(.36,.34,.03),V(.25,0,-1)),(V(-.36,1.36,-.02),V(-.40,.34,.08),V(-.35,0,-1)))
EASY=((V(.32,1.37,.03),V(.33,.34,.12),V(.18,0,-1)),(V(-.47,1.40,-.30),V(-.56,.34,-.16),V(-.55,0,-1)))                 # the weight on one leg
SIT=((V(.42,2.42,-1.00),V(.44,1.36,-1.10),V(.2,0,-1)),(V(-.42,2.42,-1.00),V(-.46,1.36,-1.06),V(-.2,0,-1)))              # (the seat is at y 2.1: the model is put lower)
KNEEL=((V(.42,1.62,-1.02),V(.44,.90,-1.10),V(.1,0,-1)),(V(-.40,.92,-.30),V(-.42,.80,.72),V(0,-.9,.3)))
def cadera(): f=both(add(egg((0,2.44,.02),(.485,.34,.355)),egg((0,2.32,.02),(.46,.30,.34)),.1),plane((0,2.66,0),(0,1,0)),.03); return [clayed(solid('Cadera'),lambda p:f(p+WAIST),V(-.8,-.9,-.6),V(.8,.4,.6),.10,70)]
def muslo(): return [clayed(solid('Muslo'),cone((0,0,0),(0,-THIGH,0),.295,.232),V(-.5,-1.6,-.5),V(.5,.5,.5),.10,54)]
def espinilla(): return [clayed(solid('Espinilla'),cone((0,0,0),(0,-SHIN,0),.234,.205),V(-.4,-1.4,-.4),V(.4,.4,.4),.085,50)]
def bota(): p,F=boot(); s=solid('Bota'); s.mesh(p,F,(.8,.8,.8)); return [s]

# ------------------------------------------------------------- heads (the joint is the neck) and hats (they go along with the head)
def head(skin,hair,style,beard=False,extra=()):
    s=solid('Cabeza',False,55); mesh,at=clay.mesh,P.HEAD-NECK
    clay.mesh=lambda g,lo,hi,c,n,**k: mesh(g,lo,hi,c*1.2,max(20,int(n*.62)),**{**k,'relax':1})
    try: B=P.head(skin,hair,style if style!='trenzas' else 'corto',beard,at,np.eye(3))
    finally: clay.mesh=mesh
    for p,F,c in B:
        size=p.max(0)-p.min(0)
        if size.max()<.2 and len(F)>30: # an eye: twelve triangles do
            m=raw(hull(*[(x,y,z) for x in(p[:,0].min(),p[:,0].max()) for y in(p[:,1].min()+.02,p[:,1].max()-.02) for z in(p[:,2].min(),p[:,2].max())])); p,F=m
        s.mesh(p,F,c)
    if style=='trenzas': # two plaits with a bow
        for k in(-1,1):
            f=tube([at+V(k*.36,-.02,.16),at+V(k*.56,-.16,.18),at+V(k*.62,-.46,.12),at+V(k*.58,-.74,.06)],[.10,.12,.105,.05]); p,N,F=mesh(f,at+V(k*.5-.4,-.95,-.2),at+V(k*.5+.4,.25,.45),.085,46,relax=1); s.mesh(p,F,hair)
            s.mesh(*raw(mf.Manifold.sphere(.095,6).translate(tuple(at+V(k*.52,-.10,.18)))),rgb(232,92,150))
    for m,c in extra: s.mesh(*raw(m.translate(tuple(at))),c)
    return [s]
def shades(c=NOIR):
    e=[(hull(*[(k*x,y,z) for x,z in((.045,-.475),(.285,-.415)) for y in(-.035,.115) for z in(z,z+.05)]),c) for k in(-1,1)]
    e.append((box(-.06,.06,.055,.085,-.475,-.445),c)); return e+[(box(*sorted((k*.385,k*.425)),.045,.085,-.44,.06),c) for k in(-1,1)]
def bun(c=rgb(214,214,218)): return [(mf.Manifold.sphere(.24,8).translate((0,.42,.30)),c)]
def phones(): return [(rod((-.47,.02,.04),(-.40,.02,.04),.17,8),NOIR),(rod((.40,.02,.04),(.47,.02,.04),.17,8),NOIR),(hull((-.44,.1,0),(-.44,.1,.08),(.44,.1,0),(.44,.1,.08),(-.3,.5,0),(-.3,.5,.08),(.3,.5,0),(.3,.5,.08),(0,.56,0),(0,.56,.08)),NOIR)]
HEADS=dict(
    H1=lambda: head(SKIN[1],HAIR,'corto',True), H2=lambda: head(SKIN[2],HAIR,'corto'), H3=lambda: head(SKIN[3],HAIR,'corto',True), H4=lambda: head(SKIN[0],rgb(70,46,30),'corto'),
    H5=lambda: head(SKIN[2],HAIR,'corto',True,shades()), Abuelo=lambda: head(SKIN[2],GRAY,'corto',True), Abuela=lambda: head(SKIN[1],rgb(206,206,210),'corto',False,bun()),
    E1=lambda: head(SKIN[0],rgb(74,44,26),'largo'), E2=lambda: head(SKIN[2],HAIR,'largo'), E3=lambda: head(SKIN[1],rgb(40,26,20),'cola'), E4=lambda: head(SKIN[1],rgb(150,40,90),'largo'),
    E5=lambda: head(SKIN[3],HAIR,'cola',False,shades(rgb(60,24,60))), Nina=lambda: head(SKIN[1],rgb(50,30,22),'trenzas'), Dj=lambda: head(SKIN[1],HAIR,'corto',True,phones()))
SKINS=dict(H1=1,H2=2,H3=3,H4=0,H5=2,Abuelo=2,Abuela=1,E1=0,E2=2,E3=1,E4=1,E5=3,Nina=1,Dj=1) # the hands of a head
ON=P.HEAD-NECK+V(0,.27,.03)
def fewer(f,k):
    rg=P.ring; P.ring=lambda rows,n=20,shape=None: rg(rows,max(8,int(n*k)),shape)
    try: return f()
    finally: P.ring=rg
def hat(c,band): 
    s=solid('Gorro',False,50)
    for p,F,c in fewer(lambda: sombrero(c,band),.75): s.mesh(put(p,ON,turn(-4)),F,c)
    return [s]
def cap():
    s=solid('Gorro',True,50)
    for p,F,c in fewer(lambda: gorra(V(.8,.8,.8)),.75): s.mesh(put(p,ON,turn(-4)),F,(.8,.8,.8))
    return [s]
def helmet():
    p,F=ring([(0,.46,0),(.24,.43,.27),(.44,.28,.47),(.53,.06,.56),(.55,-.06,.58),(.50,-.06,.53),(0,.02,0)],14); s=solid('Gorro',True,50); s.mesh(put(p,ON+V(0,.04,0),turn(-4)),F,(.8,.8,.8)); return [s]
HATS=dict(Casco=helmet,Paja=lambda: hat(STRAW,rgb(96,56,30)),Negro=lambda: hat(rgb(34,32,34),GOLD),Blanco=lambda: hat(rgb(238,234,224),rgb(120,74,40)),Cafe=lambda: hat(rgb(96,62,40),rgb(40,26,18)),Gorra=cap)

# ------------------------------------------------------------- what they hold. In a hand: the joint is the elbow, the hand is 1.03 below it, the thumb in front
AT=V(0,-1.03,0)
def prop(items,name='Cosa'): return [things(solid(name,False,40),items)]
def at_hand(m): return m.translate(tuple(AT))
def celular(): # upright in a hand that is lifted: the screen looks at whoever holds it
    return prop([(at_hand(box(-.045,.045,-.26,.50,-.30,.16,.02)),rgb(24,24,28)),(at_hand(box(.03,.055,-.21,.45,-.26,.12)),rgb(110,190,240))])
def vaso(): return prop([(at_hand(rod((0,-.02,.24),(0,-.02,-.26),.13,9,.17)),rgb(236,70,60)),(at_hand(rod((0,-.02,-.25),(0,-.02,-.29),.18,9)),WHITE),(at_hand(rod((0,0,-.28),(0,.06,-.56),.025,5)),rgb(250,206,40))]) # (its top is where the thumb is)
def elote(): return prop([(at_hand(rod((0,0,.30),(0,0,-.20),.035,5)),rgb(196,160,110)),(at_hand(rod((0,0,-.14),(0,0,-.74),.125,8,.085)),rgb(248,206,92)),(at_hand(rod((0,0,-.50),(0,0,-.76),.118,8,.07)),rgb(250,244,230))])
def dogo(): return prop([(at_hand(rod((-.02,-.05,-.34),(-.02,-.05,.34),.12,8)),rgb(214,160,92)),(at_hand(rod((.06,-.05,-.38),(.06,-.05,.38),.07,7)),rgb(190,70,44))])
def llave(): return prop([(at_hand(rod((0,0,.20),(0,0,-.70),.045,6)),rgb(206,208,214)),(at_hand(rod((-.05,0,-.72),(.05,0,-.72),.12,8)),rgb(206,208,214))])
def sombrero_mano(): # a straw hat that is waved
    s=solid('Cosa',False,50)
    for p,F,c in fewer(lambda: sombrero(STRAW,rgb(96,56,30)),.75): s.mesh(put(p,AT+V(0,-.55,-.05),turn(90,0,0)),F,c)
    return [s]
def trapo(): return prop([(m.translate((0,-1.03,0)),c) for m,c in G.flag((0,.1,0),(0,-.55,0),color=rgb(40,150,90),w=1.5,h=.6,n=5,m=1,hang=(0,.2,1))])
def baqueta(ball_=False): return prop([(at_hand(rod((0,.05,.10),(0,-.10,-.95),.036,5)),rgb(206,170,116))]+([(at_hand(rod((0,-.08,-.84),(0,-.12,-1.12),.15,8)),WHITE)] if ball_ else []))
def micro(): return prop([(at_hand(rod((0,0,.10),(0,0,-.34),.055,7)),NOIR),(at_hand(mf.Manifold.sphere(.105,8).translate((0,0,-.42))),rgb(150,152,158))])
def megafono(): return prop([(at_hand(rod((0,-.05,.20),(0,-.05,-.25),.13,8)),WHITE),(at_hand(rod((0,-.05,-.22),(0,-.10,-.95),.12,10,.40)),rgb(236,70,40))])
def tabla(): # a clipboard; lies on the left forearm
    return prop([(box(.06,.11,-1.42,-.52,-.42,.42,.02),rgb(150,108,62)),(box(.11,.13,-1.36,-.60,-.36,.36),rgb(250,250,246))])
def brocha(): return prop([(at_hand(rod((0,0,.15),(0,0,-.34),.03,5)),rgb(236,200,60)),(at_hand(rod((0,0,-.34),(0,0,-.42),.03,5,.01)),NOIR)]) # (a pencil)
def camara(): # a big one with a long lens, held in front of the face
    return prop([(at_hand(box(-.10,.50,-.05,.36,-.32,.12,.04)),NOIR),(at_hand(rod((.20,.16,-.30),(.20,.16,-1.25),.17,10,.23)),rgb(60,60,64)),(at_hand(rod((.20,.16,-1.22),(.20,.16,-1.27),.19,10)),rgb(110,150,190))])
def selfie():
    a=[(at_hand(rod((0,-.10,0),(0,-1.45,-.10),.03,5)),NOIR),(box(-.34,.34,-.21,.21,-.04,.04,.02).translate((0,-2.55,-.14)),NOIR),(box(-.30,.30,-.17,.17,.03,.05).translate((0,-2.55,-.14)),rgb(120,200,245))]; return prop(a)
def bandera(c1,c2,w=1.7,h=1.05,long=1.9,n=4,m=3): # a flag on a pole that goes on from the hand
    return prop([(q.translate((0,-1.03,0)),c) for q,c in G.flag((0,.35,0),(0,-long,-.10),c1,c2,w=w,h=h,n=n,m=m,hang=(0,.15,1))])
def llanta(): return prop([(disc(-.48,.48,0,0,1.05,16)-disc(-.6,.6,0,0,.62,12),rgb(26,26,28)),(disc(-.40,.40,0,0,.64,12),rgb(190,192,198))],'Cosa')
# ... on the chest: the joint is the waist
def on_chest(items): return [(m.translate(tuple(-WAIST)),c) for m,c in items]
def charola(): return prop(on_chest([(box(-1.15,1.15,3.02,3.22,-1.62,-.52,.04),rgb(250,206,40))]+[(box(-1.0+i*.42,-.68+i*.42,3.22,3.75+.1*(i%2),-1.35+.3*(i%2),-1.0+.3*(i%2),.04),[rgb(214,40,40),rgb(250,250,246),rgb(240,140,30),rgb(60,150,70),rgb(230,80,140)][i]) for i in range(5)]+[(rod((k*.95,3.2,-.6),(k*.34,4.14,-.10),.04,5),NOIR) for k in(-1,1)]))
def laptop(): return prop(on_chest([(box(-.52,.52,2.52,2.58,-1.35,-.62,.01),rgb(70,72,78)),(hull((-.52,2.58,-1.35),(.52,2.58,-1.35),(-.52,2.58,-1.30),(.52,2.58,-1.30),(-.52,3.28,-1.58),(.52,3.28,-1.58),(-.52,3.28,-1.53),(.52,3.28,-1.53)),rgb(70,72,78)),(hull((-.47,2.64,-1.345),(.47,2.64,-1.345),(-.47,3.22,-1.52),(.47,3.22,-1.52),(-.47,2.64,-1.28),(.47,2.64,-1.28),(-.47,3.22,-1.47),(.47,3.22,-1.47)),rgb(90,220,160))]))
def mandil(): return prop(on_chest([(hull((-.42,3.55,-.43),(.42,3.55,-.43),(-.60,2.0,-.42),(.60,2.0,-.42),(-.42,3.55,-.38),(.42,3.55,-.38),(-.60,2.0,-.36),(.60,2.0,-.36)),WHITE)]))
def servicio(): # an officer: belt with radio, badge, microphone at the shoulder
    b=[(rod((0,2.58,.02),(0,2.76,.02),.5,16),NOIR)]; b=[(b[0][0].scale((1.24,1,.92)),NOIR)]
    return prop(on_chest(b+[(box(.50,.68,2.40,2.84,-.30,-.02,.03),rgb(40,40,44)),(box(-.66,-.52,2.30,2.72,-.22,.10,.03),rgb(40,40,44)),(hull((-.42,3.72,-.43),(-.22,3.72,-.43),(-.45,3.60,-.42),(-.19,3.60,-.42),(-.32,3.44,-.42),(-.42,3.72,-.49),(-.22,3.72,-.49),(-.45,3.60,-.49),(-.19,3.60,-.49),(-.32,3.44,-.48)),GOLD),(box(.30,.44,3.84,4.02,-.42,-.30,.02),NOIR)]))
def rifle(): # held low in front of the chest with both hands
    a,b=V(.62,2.62,-.66),V(-.62,3.86,-.98); d=(b-a)/np.linalg.norm(b-a); at=lambda t,y=0: tuple(a+d*t+V(0,y,0)); dark,gun=rgb(34,36,34),rgb(58,62,56)
    return prop(on_chest([(rod(at(.05),at(.52),.10,6,.08),gun),(rod(at(.50),at(1.05),.095,6),dark),(rod(at(1.05),at(1.85),.035,6),dark),(rod(at(.72,-.02),at(.66,-.34),.06,5),dark),(rod(at(.44,-.02),at(.36,-.24),.05,5),gun),(rod(at(.66,.12),at(.98,.12),.04,5),dark)]))
def tuba():
    loop=[(.98*np.cos(a),3.35+.95*np.sin(a),-.10+.55*np.sin(a)*.35) for a in np.linspace(-2.2,3.4,13)]
    e=coil(loop,.17,GOLD,7)+coil([loop[-1],(-.95,4.6,.35),(-.70,5.75,.25),(-.35,6.35,-.05)],.24,GOLD,7)+bell((-.35,6.35,-.05),(-.10,6.62,-1.05),.26,.94,k=2.1,n=14,steps=5)+coil([(.55,3.05,-.62),(.45,3.9,-.70),(.12,4.40,-.62)],.07,GOLD,6)
    for i in range(3): e.append((rod((.32+.2*i,2.95,-.62),(.32+.2*i,3.55,-.62),.085,7),SILVER))
    return prop(on_chest(e))
def trompeta(): # in the right hand, the mouthpiece at the thumb's side
    e=coil([(0,.10,.55),(0,.10,-.68)],.055,GOLD,6)+bell((0,.10,-.68),(0,.10,-1.38),.06,.34,n=12,steps=5)+coil([(0,-.10,.22),(0,-.10,-.53)],.05,GOLD,6)
    for i in range(3): e.append((rod((0,-.24,.05-.14*i),(0,.30,.05-.14*i),.06,6),SILVER))
    return prop([(at_hand(m),c) for m,c in e])
def clarinete():
    e=coil([(0,0,.62),(0,0,-.86)],.075,NOIR,8)+[(rod((0,0,-.80),(0,0,-1.10),.08,10,.19),NOIR)]
    for i in range(4): e.append((rod((-.09,0,.25-.24*i),(.09,0,.25-.24*i),.05,5),SILVER))
    return prop([(at_hand(m),c) for m,c in e])
# ... on the ground in front of them: the joint is the ground
def tambora():
    e=[(disc(-.62,.62,2.55,-1.55,1.18,18),rgb(188,28,32))]
    for x in(-.66,.56): e.append((disc(x,x+.10,2.55,-1.55,1.24,18),rgb(244,240,228)))
    e+=[(rod((0,3.72,-1.55),(0,3.98,-1.55),.05,6),SILVER),(rod((0,3.96,-1.55),(0,4.03,-1.55),.62,16),GOLD),(rod((0,4.12,-1.55),(0,4.19,-1.55),.62,16),GOLD)]
    for k in(-1,1): e+=[(rod((k*.5,1.5,-1.55),(k*.95,0,-2.2),.06,6),SILVER),(rod((k*.5,1.5,-1.55),(k*.95,0,-.95),.06,6),SILVER)]
    return prop(e)
def tarola():
    e=[(rod((0,2.62,-1.35),(0,3.10,-1.35),.66,16),SILVER),(rod((0,3.09,-1.35),(0,3.16,-1.35),.68,16),rgb(244,240,228))]
    for a in range(3): e.append((rod((0,2.6,-1.35),(.85*np.cos(2.1*a+.5),0,-1.35+.85*np.sin(2.1*a+.5)),.06,6),SILVER))
    return prop(e)
PROPS=dict(Celular=celular,Vaso=vaso,Elote=elote,Dogo=dogo,Llave=llave,Sombrero=sombrero_mano,Trapo=trapo,Baqueta=baqueta,Mazo=lambda: baqueta(True),Micro=micro,Megafono=megafono,Tabla=tabla,Lapiz=brocha,Camara=camara,Selfie=selfie,
    Cuadros=lambda: bandera(rgb(20,20,22),rgb(244,244,240)),CuadrosGrande=lambda: bandera(rgb(20,20,22),rgb(244,244,240),2.6,1.8,2.9,6,4),Verde=lambda: bandera(rgb(24,140,66),rgb(24,140,66),1.6,1.0,1.9,4,1),
    Llanta=llanta,Servicio=servicio,Rifle=rifle,Charola=charola,Laptop=laptop,Mandil=mandil,Tuba=tuba,Trompeta=trompeta,Clarinete=clarinete,Tambora=tambora,Tarola=tarola)
BODY=dict(Camisa_H=lambda: camisa(1.),Camisa_M=lambda: camisa(.86),Camisa_G=lambda: camisa(1.12),Chaleco=chaleco,Blindaje=blindaje,Manga=lambda: manga(1.),Manga_M=lambda: manga(.84),Puno=puno,Mano=mano,
    Parado=lambda: legs(STAND,'P'),Firme=lambda: legs(EASY,'F'),Sentado=lambda: legs(SIT,'S'),Hincado=lambda: legs(KNEEL,'H'),Cadera=cadera,Muslo=muslo,Espinilla=espinilla,Bota=bota)
def everybody(): return {**BODY,**{'Cabeza_'+k:f for k,f in HEADS.items()},**{'Gorro_'+k:f for k,f in HATS.items()},**{'Cosa_'+k:f for k,f in PROPS.items()}}
def make(n): return everybody()[n]()

# ------------------------------------------------------------- a look at them
def frame(d,thumb):
    """a limb that goes along d: its own axes as columns (it hangs along -y, its front is -z)"""
    y=-np.asarray(d,float)/np.linalg.norm(d); t=np.asarray(thumb,float); z=-(t-y*(t@y)); z/=np.linalg.norm(z); return np.stack([np.cross(y,z),y,z],1)
def whole(K,spec):
    """somebody out of the kit: a list of (points, triangles, color), for a picture"""
    out=[]; c=lambda *q: np.array(q,float)/255
    def piece(name,R,at,color=None):
        for s in K[name]:
            for b in s.bodies: out.append((b['P']@np.asarray(R,float).T+np.asarray(at,float),b['F'],b['C'] if color is None or not s.paint else color))
    I=np.eye(3); slim={'H':1.,'M':.86,'G':1.12}[spec.get('body','H')]; sh=spec['shirt']; k=spec['head']; skin=SKIN[SKINS[k]]
    piece('Camisa_'+spec.get('body','H'),I,WAIST,sh); piece('Cabeza_'+k,turn(*spec.get('look',(0,0,0))),NECK)
    if spec.get('hat'): piece('Gorro_'+spec['hat'][0],turn(*spec.get('look',(0,0,0)))@turn(0,180*(len(spec['hat'])>2)),NECK,spec['hat'][1])
    if spec.get('vest') is not None: piece('Chaleco',np.diag([slim,1,1]),WAIST,spec['vest'])
    for s in K[spec.get('legs','Parado')]:
        for b in s.bodies: out.append((b['P'],b['F'],spec['pants'] if s.name=='Pantalon' else spec['boots']))
    for side,(e,w,t) in zip((1,-1),spec['arms']):
        S=SHOULDER*V(side*slim,1,1); u=(e-S)/np.linalg.norm(e-S); E=S+u*UPPER; f=(w-e)/np.linalg.norm(w-e); R=frame(f,t)
        piece('Manga' if spec.get('body')!='M' else 'Manga_M',frame(u,t),S,sh if not spec.get('bare') else skin); piece('Mano',R,E,skin)
        if spec.get('long'): piece('Puno',R,E,sh)
        q=spec.get('hold',{}).get('R' if side>0 else 'L')
        if q: piece('Cosa_'+q,R,E)
    for q in spec.get('on',[]): piece('Cosa_'+q,I,WAIST)
    for q in spec.get('floor',[]): piece('Cosa_'+q,I,(0,0,0))
    return out
if __name__=='__main__':
    W=everybody(); people='+' in sys.argv[2:]; want=list(W) if people else [n for n in W if not sys.argv[2:] or any(n.startswith(q) for q in sys.argv[2:])]
    with cf.ProcessPoolExecutor(4) as ex: K=dict(zip(want,ex.map(make,want)))
    for n in want: print('%-16s'%n,' '.join('%s %d'%(q.name,q.tris()) for q in K[n]),[clay.flaws(b['P'],b['F']) for q in K[n] for b in q.bodies if clay.flaws(b['P'],b['F'])] or '')
    at=[]; cams=[]
    if people:
        import demo; specs=demo.specs()
        for i,q in enumerate(specs):
            s=Solid('x',False,smooth=55); x=i*30
            for p,F,c in whole(K,q): s.mesh(p,F,c)
            print('person',i,s.tris()); at.append((s,(x,0,0),0)); cams.append((-155+q.get('cam',0),8,12.5,x,2.9,0,36))
    else:
        for i,n in enumerate(want):
            x=i*30; lo=np.min([b['P'].min(0) for q in K[n] for b in q.bodies],0); hi=np.max([b['P'].max(0) for q in K[n] for b in q.bodies],0); m=(lo+hi)/2; r=np.linalg.norm(hi-lo)
            for q in K[n]: at.append((q,(x,0,0),0))
            cams.append((-145,12,r*2.1,x+m[0],m[1],m[2],32))
    draw(at,sys.argv[1],cams,size=(300,360),cols=8,scale=1)
