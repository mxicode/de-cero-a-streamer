"""The people of the strip: who drives, who gives the start, who works in the pits, who watches. Made with the sculptor of the people at the
   horse track (../018_horse_track/people.py): two solids each, `Camisa` (its color can be changed in the place) and `Resto`.
   people() -> { name: [Solid, ...] }.  gente.py <picture.png> [names] draws them. Feet at y = 0, looking to -z"""
import sys, os, numpy as np, concurrent.futures as cf
HERE=os.path.dirname(os.path.abspath(__file__))
for d in('018_horse_track','017_horse'): sys.path.insert(0,os.path.join(HERE,'..',d))
from forge import *
import clay, people as P
from people import person,both_arms,SKIN,JEANS,BLUE,BLACK,KHAKI,BOOT,HAIR,GRAY,STRAW,FELT,WHITE,BELT,UP,CLAP,FILM,FOLD,POINT,RAIL,SIT,KNEES,phone,put,turn,ring,gorra
V=clay.V
ORANGE,NAVY,PINK,SNEAK=rgb(236,104,24),rgb(34,48,82),rgb(232,92,150),rgb(232,232,228)
GOLD,NOIR,BLOND=rgb(232,184,72),rgb(24,24,28),rgb(214,172,92)
HEAD=P.HEAD
def flag(a,b,c1=rgb(20,20,22),c2=rgb(244,244,240),w=1.9,h=1.25,n=5,m=3,hang=(0,-1,0),color=None):
    """a pole from a to b and a cloth at its end, checkered unless `color` is given; `hang` = the way the cloth falls from the pole"""
    a,b=np.array(a,float),np.array(b,float); u=(b-a)/np.linalg.norm(b-a); d=np.array(hang,float); d=d-u*(d@u); d/=np.linalg.norm(d); k=np.cross(u,d); out=[(rod(a,b,.045,6),rgb(196,160,110))]
    for i in range(n):
        for j in range(m):
            q=[]
            for s in(0,1):
                for t in(0,1):
                    p=b-u*(h*(j+s)/m+.05)+d*(w*(i+t)/n); p=p+k*.10*np.sin(2.6*(i+t)/n*np.pi*.8)
                    q+=[p+k*.02,p-k*.02]
            out.append((M.hull_points(np.array(q,'f8')),(color if color is not None else (c1 if (i+j)%2 else c2))))
    return out
def glasses(look=(0,0,0),dark=True,c=NOIR):
    R=turn(*look); e=[]
    for k in(-1,1): e.append((box(k*.155-.11,k*.155+.11,-.03,.11,-.475,-.44,.02).transform(np.hstack([R,(HEAD+0)[:,None]]).astype('f8')),c if dark else rgb(190,220,235)))
    e.append((box(-.40,.40,.05,.085,-.455,-.43).transform(np.hstack([R,(HEAD+0)[:,None]]).astype('f8')),c)); 
    for k in(-1,1): e.append((box(*sorted((k*.385,k*.425)),.045,.085,-.44,.06).transform(np.hstack([R,(HEAD+0)[:,None]]).astype('f8')),c))
    return e
def wear(look,*things):
    """things given around the middle of the head, turned with it"""
    R=turn(*look); return [(m.transform(np.hstack([R,(HEAD+0)[:,None]]).astype('f8')),c) for m,c in things]
def mesh_of(P_,F): return mf.Manifold(mf.Mesh(vert_properties=np.asarray(P_,'f4'),tri_verts=np.asarray(F,'u4')))
def backwards(c,look=(0,0,0)):
    """a cap worn back to front"""
    out=[]; R=turn(*look)@turn(0,180,0)
    for q,F,k in gorra(c): out.append((put(q,HEAD+turn(*look)@V(0,.27,.03),R),F,k))
    return out
def with_raw(s,raws):
    for q,F,c in raws: s[1].mesh(q,F,c)
    return s
DRIVE=both_arms((.95,3.22,-.66),(.40,3.60,-1.42),(-.15,.35,-.9))
ELBOW=(DRIVE[0],(V(-1.46,4.02,-.10),V(-1.66,4.06,-.98),V(.05,.05,-1)))                       # one on the wheel, one on the door
def driver(arms=DRIVE,**k):
    """sits in a car: only what one sees over the door (no legs)"""
    s=person(arms,SIT,belt=None,**k); pants=k.get('pants',JEANS); boots=k.get('boots',BOOT)
    s[1].bodies=[b for b in s[1].bodies if not any(np.allclose(b['C'],c) for c in(pants,boots,boots*.5))]; return s

def drivers():
    W=dict()
    def chelo(): # La Pulga: glasses, a bun, her shawl
        look=(4,0,0); R=turn(*look); e=glasses(look,False,rgb(150,40,90)); e+=wear(look,(mf.Manifold.sphere(.24,10).translate((0,.42,.30)),rgb(222,222,226)),(mf.Manifold.sphere(.05,6).translate((.40,-.14,0)),GOLD),(mf.Manifold.sphere(.05,6).translate((-.40,-.14,0)),GOLD))
        e+=[(hull((-.66,3.95,-.40),(.66,3.95,-.40),(-.80,3.55,-.42),(.80,3.55,-.42),(-.62,4.16,.30),(.62,4.16,.30),(-.78,3.5,.42),(.78,3.5,.42),(0,3.25,-.52)),rgb(170,50,110))]
        return driver(look=look,hat=None,hair=rgb(214,214,218),style='corto',skin=SKIN[1],slim=.88,shirt=rgb(246,222,120),extra=e)
    def beto(): # the taxi
        look=(0,-8,0); e=wear(look,(hull(*[(.42*np.cos(a)*r,.30+y,.02+.48*np.sin(a)*r) for a in np.linspace(0,2*np.pi,11)[:-1] for r,y in((1.0,.0),(1.04,.10),(.72,.24))]),rgb(112,86,58)),(hull(*[(.34*np.sin(a),.30+y,-.36-.34*np.cos(a)) for a in np.linspace(-1.1,1.1,6) for y in(0,.05)]),rgb(92,70,46)))
        return driver(ELBOW,look=look,hat=None,hair=GRAY,beard=True,skin=SKIN[2],shirt=rgb(214,232,240),sleeves='corta',extra=e)
    def flaco(): look=(0,0,0); return with_raw(driver(ELBOW,look=look,hat=None,skin=SKIN[1],slim=.9,shirt=rgb(30,30,34),sleeves='corta',extra=glasses(look)),backwards(rgb(206,240,40),look))
    def guera(): # the pickup: a red scarf around her hair
        look=(0,-6,0); q,F=ring([(0,.50,0),(.24,.47,.28),(.42,.30,.48),(.445,.16,.50),(.44,.12,.49),(0,.12,0)],12); return with_raw(driver(ELBOW,look=look,hat=None,hair=BLOND,style='cola',skin=SKIN[0],slim=.9,shirt=rgb(84,116,168),sleeves='corta'),[(put(q,HEAD+turn(*look)@V(0,.05,.03),turn(*look)@turn(-8)),F,rgb(204,26,34))])
    def junior(): # the sports car: dark glasses, a gold watch
        look=(-6,10,0); e=glasses(look,True,rgb(30,30,34)); e+=[(rod((-1.63,4.055,-.80),(-1.645,4.058,-.90),.15,10),GOLD)]; return driver(ELBOW,look=look,hat=None,hair=rgb(40,28,20),skin=SKIN[0],shirt=rgb(250,170,190),sleeves='corta',extra=e)
    def tuercas(): look=(4,0,0); q,F=ring([(0,.47,0),(.24,.44,.28),(.42,.28,.48),(.44,.17,.50),(.43,.13,.49),(0,.13,0)],12); return with_raw(driver(look=look,hat=None,hair=HAIR,beard=True,skin=SKIN[2],slim=1.1,shirt=rgb(38,38,42),sleeves='corta',vest=rgb(64,44,30)),[(put(q,HEAD+turn(*look)@V(0,.05,.03),turn(*look)@turn(-8)),F,NOIR)])
    def star(): # a whole helmet with a dark visor; the suit has the color of the car
        look=(2,0,0); R=turn(*look); q,F=ring([(0,.56,0),(.26,.53,.30),(.46,.36,.52),(.54,.06,.60),(.52,-.22,.60),(.42,-.44,.50),(0,-.46,0)],18); s=driver(look=look,hat=None,style='calvo',skin=SKIN[1],shirt=rgb(230,40,110),slim=.95)
        v=mesh_of(q,F); v=(v.scale((1.03,1.03,1.03))^box(-.60,.60,-.10,.22,-.8,.02)); g=Solid('Casco',True,smooth=50); g.mesh(put(q,HEAD+R@V(0,.06,.02),R),F,rgb(240,240,244))
        m=v.to_mesh(); a,f=weld(np.array(m.vert_properties)[:,:3].astype(float),np.array(m.tri_verts).astype(int)); s[1].mesh(put(a,HEAD+R@V(0,.06,.02),R),f,rgb(20,22,30)); return s+[g]
    W.update(P_Pulga=chelo,P_Cafetera=beto,P_Bala=flaco,P_Consentida=guera,P_Caprichito=junior,P_Alacran=tuercas,P_Dragster=star); return W

def starter():
    """La Chispa gives the start: one figure per moment, the script shows one at a time. Overall, cap back to front, a flag in each hand"""
    O=rgb(226,62,30); base=dict(hat=None,hair=rgb(44,26,18),style='cola',skin=SKIN[1],slim=.9,pants=O*.96,shirt=O,boots=NOIR,belt=NOIR); cap=rgb(250,206,40); W=dict()
    def made(arms,look,flags,lean=0.,legs=None): 
        s=person(arms,legs,look=look,**base); raw=[(a,F,c) for a,F,c in backwards(cap,look)]
        for m,c in flags: q=m.to_mesh(); a,F=weld(np.array(q.vert_properties)[:,:3].astype(float),np.array(q.tri_verts).astype(int)); raw.append((a,F,np.asarray(c,float)))
        with_raw(s,raw)
        if lean:
            c,k=np.cos(np.radians(lean)),np.sin(np.radians(lean))
            for o in s:
                for i,b in enumerate(o.bodies): # the flags turn as they are, the body bends at the hips
                    q=b['P']; w=np.clip((q[:,1]-2.35)/.45,0,1)[:,None]; w=w*0+1 if o is s[1] and i>=len(o.bodies)-len(flags) else w; y,z=q[:,1]-2.45,q[:,2]; b['P']=q*(1-w)+np.stack([q[:,0],2.45+y*c+z*k,z*c-y*k],1)*w
        return s
    down=(V(1.02,3.15,.05),V(1.12,2.42,-.22),V(.05,-1,-.1)); dl=tuple(a*V(-1,1,1) for a in down)
    def idle(): return made((down,dl),(0,0,0),flag((1.13,2.55,-.24),(1.35,.75,-.62),hang=(0,0,1),w=1.2,h=1.0,n=4)+flag((-1.13,2.55,-.24),(-1.35,.75,-.62),hang=(0,0,1),w=1.2,h=1.0,n=4))
    def point(k): # k = 1: at the car on her right
        a=(V(1.30,4.02,-.55),V(1.72,4.30,-1.28),V(.45,.18,-1)); b=tuple(x*V(-1,1,1) for x in down); f=flag((1.60,4.20,-1.05),(2.55,4.95,-2.9),w=1.3,h=1.15,n=4)+flag((-1.13,2.55,-.24),(-1.35,.75,-.62),hang=(0,0,1),w=1.2,h=1.0,n=4); s=made((a,b),(0,-24,0),f)
        if k<0:
            for o in s:
                for b in o.bodies: b['P']=b['P']*V(-1,1,1); b['F']=np.asarray(b['F'])[:,::-1]
        return s
    def up(): a=(V(1.06,4.62,-.06),V(.98,5.42,-.16),V(.02,1,-.06)); return made((a,tuple(x*V(-1,1,1) for x in a)),(-4,0,0),flag((.99,5.30,-.14),(1.25,7.55,-.45),hang=(1,-.15,0),w=1.7)+flag((-.99,5.30,-.14),(-1.25,7.55,-.45),hang=(-1,-.15,0),w=1.7),legs=((V(.44,1.36,-.10),V(.56,.34,.02),V(.35,0,-1)),(V(-.44,1.36,-.02),V(-.56,.34,.06),V(-.35,0,-1))))
    def drop(): a=(V(1.25,3.35,.52),V(1.55,2.72,1.02),V(.35,-.5,.75)); return made((a,tuple(x*V(-1,1,1) for x in a)),(-26,0,0),flag((1.52,2.80,.95),(2.3,1.7,2.55),hang=(0,1,.2),w=1.5)+flag((-1.52,2.80,.95),(-2.3,1.7,2.55),hang=(0,1,.2),w=1.5),lean=46,legs=((V(.50,1.55,-.62),V(.58,.36,-.30),V(.25,0,-1)),(V(-.50,1.42,-.10),V(-.62,.36,.55),V(-.3,0,-1))))
    W.update(Chispa1=idle,Chispa2=lambda:point(1),Chispa3=lambda:point(-1),Chispa4=up,Chispa5=drop); return W

def crew():
    W=dict(); grease=rgb(70,84,110)
    def bujias(): # runs the place: list in one hand, a megaphone in the other
        e=[(box(-.42,.42,-.02,.03,-.62,.40,.01).rotate((38,0,0)).translate((-.30,3.52,-1.0)),rgb(150,108,62)),(box(-.36,.36,.03,.05,-.54,.36).rotate((38,0,0)).translate((-.30,3.52,-1.0)),rgb(250,250,246)),(rod((1.08,2.42,-.05),(1.18,2.30,-.95),.10,10,.42),rgb(236,70,40)),(rod((1.08,2.42,.25),(1.08,2.42,-.05),.14,10),WHITE),(box(.48,.84,2.05,2.72,.30,.44,.03),rgb(200,40,40))]
        return person(((V(1.02,3.20,.05),V(1.08,2.52,-.10),V(0,-1,-.1)),(V(-.98,3.12,-.28),V(-.62,3.28,-.88),V(.5,.2,-.6))),hat='gorra',hatc=rgb(250,206,40),pants=grease*.98,shirt=grease,boots=NOIR,skin=SKIN[2],hair=GRAY,beard=True,slim=1.1,extra=e)
    def leaning(): return person(both_arms((.86,3.30,-.62),(.42,2.72,-1.15),(-.2,-.75,-.5)),hat='gorra',hatc=rgb(40,90,180),skin=SKIN[2],shirt=grease,pants=grease*.97,boots=NOIR,sleeves='corta',lean=40,look=(20,0,0))
    def kneeling(): e=[(rod((.42,2.95,-1.45),(.42,3.75,-1.70),.05,6),rgb(206,208,214))]; return person(both_arms((.92,3.20,-.52),(.38,3.05,-1.30),(-.1,.2,-1)),((V(.42,1.62,-1.02),V(.44,.90,-1.10),V(.1,0,-1)),(V(-.40,.92,-.30),V(-.42,.80,.72),V(0,-.9,.3))),hat='gorra',hatc=rgb(180,30,34),skin=SKIN[1],shirt=rgb(60,60,66),pants=NAVY,boots=NOIR,sleeves='corta',look=(14,0,0),extra=e)
    def tire(): e=[(disc(-.48,.48,3.05,-1.05,1.05,18)-disc(-.6,.6,3.05,-1.05,.62,14),rgb(26,26,28)),(disc(-.40,.40,3.05,-1.05,.64,14),rgb(190,192,198))]; return person(((V(1.02,3.05,-.45),V(.62,2.70,-1.05),V(-.4,.2,-.8)),(V(-1.02,3.05,-.45),V(-.62,2.70,-1.05),V(.4,.2,-.8))),hat=None,hair=rgb(40,26,20),style='cola',skin=SKIN[1],slim=.9,shirt=rgb(206,40,60),pants=NAVY,boots=NOIR,sleeves='corta',extra=e)
    def laptop(): e=[(box(-.52,.52,2.52,2.58,-1.35,-.62,.01),rgb(70,72,78)),(hull((-.52,2.58,-1.35),(.52,2.58,-1.35),(-.52,2.58,-1.30),(.52,2.58,-1.30),(-.52,3.28,-1.58),(.52,3.28,-1.58),(-.52,3.28,-1.53),(.52,3.28,-1.53)),rgb(70,72,78)),(hull((-.47,2.64,-1.355),(.47,2.64,-1.355),(-.47,3.22,-1.53),(.47,3.22,-1.53),(-.47,2.64,-1.28),(.47,2.64,-1.28),(-.47,3.22,-1.47),(.47,3.22,-1.47)),rgb(90,220,160))]; return person(both_arms((.94,3.10,-.34),(.34,2.78,-.92),(-.1,-.2,-1)),SIT,hat='gorra',hatc=NOIR,skin=SKIN[0],shirt=rgb(60,60,66),pants=NAVY,boots=SNEAK,sleeves='corta',look=(18,0,0),extra=e+glasses((18,0,0),False))
    def dj(): look=(8,0,0); e=wear(look,(rod((-.47,.02,.04),(-.40,.02,.04),.17,10),NOIR),(rod((.40,.02,.04),(.47,.02,.04),.17,10),NOIR),(hull((-.44,.1,0),(-.44,.1,.08),(.44,.1,0),(.44,.1,.08),(-.3,.5,0),(-.3,.5,.08),(.3,.5,0),(.3,.5,.08),(0,.56,0),(0,.56,.08)),NOIR)); return person(((V(1.02,3.42,-.40),V(.62,3.30,-1.18),V(-.1,-.1,-1)),(V(-1.10,4.25,-.25),V(-.72,4.66,-.32),V(.6,.3,0))),hat=None,skin=SKIN[1],shirt=rgb(120,40,160),pants=BLACK,boots=SNEAK,sleeves='corta',look=look,extra=e)
    def voice(): e=[(rod((.34,4.12,-.95),(.18,4.38,-.64),.06,8),NOIR),(mf.Manifold.sphere(.11,10).translate((.16,4.43,-.58)),rgb(150,152,158))]; return person(((V(.98,3.45,-.45),V(.38,3.98,-1.02),V(-.4,.8,.2)),(V(-1.16,4.22,-.55),V(-1.35,4.85,-1.10),V(-.1,.6,-.7))),hat='gorra',hatc=rgb(206,30,40),skin=SKIN[2],beard=True,shirt=rgb(250,206,40),pants=JEANS,boots=SNEAK,sleeves='corta',extra=e)
    def checkers(k): # the flag at the finish, in two moments
        if k: a=(V(1.10,4.50,-.10),V(1.30,5.25,-.25),V(.2,1,-.1)); f=flag((1.28,5.15,-.23),(1.9,7.9,-.55),w=2.6,h=1.8,n=6,m=4,hang=(1,-.25,0))
        else: a=(V(1.16,4.10,-.45),V(.60,4.72,-1.05),V(-.8,.5,-.2)); f=flag((.72,4.66,-1.0),(-1.6,6.4,-1.5),w=2.6,h=1.8,n=6,m=4,hang=(-.2,-1,-.2))
        return person((a,(V(-1.10,3.20,.18),V(-.64,2.80,-.26),V(.75,-.55,-.2))),hat='gorra',hatc=rgb(20,20,24),skin=SKIN[3],shirt=rgb(244,244,240),pants=NOIR,boots=SNEAK,beard=True,look=(-6,0,0),extra=f)
    W.update(Bujias=bujias,Mecanico1=leaning,Mecanico2=kneeling,Mecanica=tire,Laptop=laptop,Dj=dj,Locutor=voice,Cuadros1=lambda:checkers(1),Cuadros2=lambda:checkers(0)); return W

EARS=both_arms((1.22,4.12,-.22),(.62,4.72,-.10),(-.55,.35,.05))
def crowd():
    W=dict()
    W['Oidos']=lambda: person(EARS,hat='gorra',hatc=rgb(40,120,80),skin=SKIN[1],shirt=rgb(240,240,236),sleeves='corta',pants=JEANS,boots=SNEAK,look=(8,10,0))
    W['Oidos2']=lambda: person(EARS,hat=None,style='largo',hair=rgb(60,34,22),skin=SKIN[0],slim=.86,shirt=rgb(246,200,60),sleeves='corta',pants=BLUE,boots=SNEAK,look=(8,-10,0))
    def selfie(): # films herself with the cars behind: the phone on a stick with a ring of light
        e=[(rod((.98,4.28,-1.22),(1.42,4.95,-2.45),.035,6),NOIR),(box(1.10,1.74,4.80,5.20,-2.53,-2.46,.02),NOIR),(disc(-.04,.04,0,0,.62,20)-disc(-.1,.1,0,0,.50,18),rgb(255,250,230))]; e[2]=(e[2][0].rotate((0,90,0)).translate((1.42,5.0,-2.42)),e[2][1])
        return person(((V(1.12,4.02,-.62),V(1.00,4.24,-1.18),V(.15,.35,-1)),(V(-1.08,4.05,-.40),V(-1.16,4.80,-.72),V(0,1,-.1))),hat=None,style='largo',hair=rgb(150,40,90),skin=SKIN[1],slim=.86,shirt=rgb(150,90,230),sleeves='corta',pants=BLACK,boots=SNEAK,look=(-6,-20,0),extra=e)
    def photo(): # on one knee with a long lens
        e=[(box(-.34,.34,4.30,4.72,-1.02,-.72,.04),NOIR),(rod((0,4.50,-1.0),(0,4.46,-1.95),.17,12,.24),rgb(60,60,64)),(rod((0,4.46,-1.92),(0,4.46,-1.97),.20,12),rgb(110,150,190))]
        return person(both_arms((.86,3.66,-.55),(.34,4.30,-.98),(-.3,.7,-.3)),((V(.42,1.62,-1.02),V(.44,.90,-1.10),V(.1,0,-1)),(V(-.40,.92,-.30),V(-.42,.80,.72),V(0,-.9,.3))),hat='gorra',hatc=rgb(70,70,76),skin=SKIN[2],shirt=rgb(120,116,92),pants=KHAKI,boots=NOIR,vest=rgb(94,88,64),extra=e)
    def shoulders(): # a child on dad's shoulders
        a=person(both_arms((1.08,3.55,-.45),(.48,3.95,-.72),(-.3,.6,.2)),hat='gorra',hatc=rgb(30,60,150),skin=SKIN[1],shirt=rgb(230,90,40),beard=True,sleeves='corta',pants=JEANS,boots=SNEAK,look=(-6,0,0))
        b=person(UP,((V(.52,2.40,-.95),V(.44,1.20,-.92),V(0,-.6,-.6)),(V(-.52,2.40,-.95),V(-.44,1.20,-.92),V(0,-.6,-.6))),hat=None,style='cola',skin=SKIN[1],small=.62,shirt=rgb(250,120,170),pants=BLUE,boots=SNEAK,sleeves='corta',look=(-10,0,0))
        for s,t in zip(a,b):
            for q in t.bodies: q['P']=q['P']+V(0,2.75,.10); a[1].bodies.append(q)
        return a
    W.update(Selfie=selfie,Foto=photo,Hombros=shoulders)
    W['Brazos']=lambda: with_raw(person(FOLD,hat=None,skin=SKIN[2],shirt=rgb(40,40,46),sleeves='corta',pants=BLUE,boots=SNEAK,look=(0,12,0),extra=glasses((0,12,0))),backwards(rgb(210,40,44),(0,12,0)))
    def towel(): e=flag((.90,5.20,-.2),(1.02,5.95,-.3),color=rgb(40,150,90),w=1.9,h=.7,n=5,m=1,hang=(1,.25,.3)); return person(((V(1.04,4.60,-.10),V(.90,5.34,-.22),V(.1,1,-.05)),(V(-1.06,4.30,-.35),V(-.78,4.95,-.75),V(.2,.9,-.4))),hat=None,skin=SKIN[3],shirt=rgb(40,150,90),sleeves='corta',pants=JEANS,boots=SNEAK,look=(-8,0,0),extra=e)
    def seller(): e=[(box(-1.15,1.15,3.02,3.22,-1.62,-.52,.04),rgb(250,206,40))]+[(box(-1.0+i*.42,-.68+i*.42,3.22,3.75+.1*(i%2),-1.35+.3*(i%2),-1.0+.3*(i%2),.04),[rgb(214,40,40),rgb(250,250,246),rgb(240,140,30),rgb(60,150,70),rgb(230,80,140)][i]) for i in range(5)]+[(rod((k*.95,3.2,-.6),(k*.42,4.08,.02),.05,5),NOIR) for k in(-1,1)]; return person(both_arms((1.06,3.05,-.30),(.98,3.05,-1.02),(-.1,.1,-1)),hatc=STRAW,skin=SKIN[3],beard=True,shirt=WHITE,pants=KHAKI,extra=e)
    W.update(Porra=towel,Botanas=seller); return W

def light(f,cell=1.7,share=.26):
    """the same people for the crowd: bigger triangles, and without what nobody sees in a crowd (belt, soles, collar, eyebrows), because every
    small piece that cuts through another one costs as much again when they are joined"""
    mesh,rg=clay.mesh,P.ring
    clay.mesh=lambda g,lo,hi,c,n,**k: mesh(g,lo,hi,c*cell,max(20,int(n*share)),**{**k,'relax':1}); P.ring=lambda rows,n=20,shape=None: rg(rows,max(7,int(n*.45)),shape)
    try: s=f()
    finally: clay.mesh,P.ring=mesh,rg
    a,r=s[0],s[1]; a.bodies=a.bodies[:1]                                                      # the shirt without its collar
    k=a.bodies[0]['P'][:,1].min()/2.6; keep=[]                                                # (children are smaller)
    for b in r.bodies:
        lo,hi=b['P'].min(0)/k,b['P'].max(0)/k; q,y=hi-lo,(lo[1]+hi[1])/2
        if abs(y-2.7)<.16 and q[1]<.34: continue                                              # belt, buckle
        if len(b['F'])<=12 and (y<.2 or max(q)<.36): continue                                 # soles, eyebrows
        if len(b['F'])>40 and y>4.9 and q[1]<.24 and q[0]<1: continue                         # the band of a hat
        if max(q)<.2 and y>4.4:                                                               # an eye: a small box does
            m=box(*[v for p,q_ in zip(b['P'].min(0),b['P'].max(0)) for v in(p,q_)]).to_mesh(); P_,F=weld(np.array(m.vert_properties)[:,:3].astype(float),np.array(m.tri_verts).astype(int)); b={**b,'P':P_,'F':F}
        keep.append(b)
    r.bodies=keep
    for o in s: o.smooth=70
    return s
CLAP2=both_arms((1.00,3.62,-.40),(.22,4.10,-.92),(-.25,.75,-.5))
def stands():
    """those in the stands"""
    W=dict(); G=lambda *a,**k:(lambda: light(lambda: person(*a,**k)))
    W['L_Sienta1']=G(KNEES,SIT,hatc=STRAW,skin=SKIN[1],shirt=rgb(226,226,222)); W['L_Sienta2']=G(CLAP,SIT,hat='gorra',hatc=rgb(206,34,40),skin=SKIN[2],sleeves='corta',pants=BLUE,boots=SNEAK); W['L_Sienta3']=G(KNEES,SIT,hat=None,style='largo',skin=SKIN[0],slim=.86,sleeves='corta',hair=rgb(44,28,20),boots=SNEAK)
    W['L_Sienta4']=G(FILM,SIT,hat='gorra',hatc=rgb(30,40,90),skin=SKIN[1],sleeves='corta',pants=BLACK,boots=SNEAK,extra=phone()); W['L_Grita1']=G(UP,hat='gorra',hatc=rgb(30,110,60),skin=SKIN[1],sleeves='corta',boots=SNEAK,look=(-8,0,0)); W['L_Grita2']=G(UP,hat=None,style='largo',skin=SKIN[2],slim=.86,sleeves='corta',pants=BLACK,boots=SNEAK,look=(-8,0,0))
    W['L_Aplaude']=G(CLAP2,hatc=rgb(238,232,220),skin=SKIN[2],pants=JEANS); W['L_Apunta']=G(POINT,hat='gorra',hatc=rgb(250,206,40),skin=SKIN[3],sleeves='corta',pants=BLUE,boots=SNEAK); W['L_Graba']=G(FILM,hat=None,skin=SKIN[1],sleeves='corta',pants=BLACK,boots=SNEAK,extra=phone()); W['L_Morro']=G(UP,hat='gorra',hatc=rgb(40,120,220),skin=SKIN[1],small=.72,look=(-12,0,0),sleeves='corta',boots=SNEAK)
    return W
def everybody(): return {**drivers(),**starter(),**crew(),**crowd(),**stands()}
def make(n): return everybody()[n]()
if __name__=='__main__':
    W=everybody(); want=[n for n in W if not sys.argv[2:] or any(n.startswith(q) for q in sys.argv[2:])]; at=[]; cams=[]
    with cf.ProcessPoolExecutor(4) as ex: made=dict(zip(want,ex.map(make,want)))
    for i,n in enumerate(want):
        s=made[n]; x=i*30; print('%-12s'%n,[(q.name,len(q.bodies),q.tris()) for q in s],'all',sum(q.tris() for q in s),[clay.flaws(b['P'],b['F']) for q in s for b in q.bodies if clay.flaws(b['P'],b['F'])])
        for q in s: at.append((q,(x,0,0),0))
        cams+=[(-155,8,11.5,x,2.9,0,36)]
    draw(at,sys.argv[1],cams,size=(360,440),cols=7,scale=1)
