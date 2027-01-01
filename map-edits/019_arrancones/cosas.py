"""The things that stand around at the strip: start lights, barriers, tools, engines, speakers, carts, trailer, tow truck ...
   things() -> { name: [Solid, ...] }.  cosas.py <picture.png> [names] draws them. Feet at y = 0, looking to -z"""
import sys
from carkit import *
import props
Y,R1,G1,B1=rgb(250,196,36),rgb(206,30,32),rgb(36,140,78),rgb(30,84,180)

def tree():
    """the start lights ("el arbolito"): a post, and for the lane on each side three big lamps, green and red, small ones on top. The lamps
       themselves are parts of their own (start.luau reads the places in LAMPS)"""
    r=Solid('Arbolito',smooth=38); K=rgb(20,20,23)
    r.add(box(-1.5,1.5,0,.35,-.9,.9,.08),rgb(70,72,78)); r.add(box(-.34,.34,.3,10.6,-.22,.34,.05),K); r.add(hull(*[(x,y,z) for x in(-.9,.9) for y,z in((.35,-.5),(.35,.6),(1.3,-.15),(1.3,.3))]),Y)
    r.add(box(-1.55,1.55,10.2,11.5,-.35,.45,.08),K); r.add(hull(*[(x,y,z) for x in(-1.7,1.7) for y,z in((11.5,-.9),(11.5,.5),(11.7,-.95),(11.85,.5))]),R1)
    for k in(-1,1):
        r.add(box(*sorted((k*.3,k*1.62)),2.55,10.05,-.10,.36,.06),K)
        for i in range(5):
            y=9.3-1.45*i; r.add(rod((k*.98,y,-.34),(k*.98,y,-.06),.66,16)-rod((k*.98,y,-.5),(k*.98,y,-.1),.52,16),CHROME)
            h=rod((k*.98,y,-.85),(k*.98,y,-.05),.70,16)-rod((k*.98,y,-1),(k*.98,y,.1),.62,16); r.add(h^box(-3,3,y+.18,y+2,-2,1),K)            # the shade over the lamp
        for x in(.45,1.15): r.add(rod((k*x,10.85,-.44),(k*x,10.85,-.3),.26,10)-rod((k*x,10.85,-.6),(k*x,10.85,-.34),.19,10),CHROME)
    return [r]
LAMPS=dict(small=[(.45,10.85,-.38),(1.15,10.85,-.38)],big=[(.98,9.3-1.45*i,-.22) for i in range(5)])

def barrier():
    """a concrete barrier like those of road works, 10 long"""
    b=Solid('Barrera',True,smooth=20); b.add(prism_z([(-1.0,0),(1.0,0),(1.0,.35),(.55,1.05),(.36,2.9),(-.36,2.9),(-.55,1.05),(-1.0,.35)],-4.96,4.96),rgb(214,212,206)); return [b]
def toolbox():
    r=Solid('Herramienta',smooth=30); r.add(box(-1.7,1.7,.45,3.6,-.9,.9,.06),R1); r.add(box(-1.75,1.75,3.6,3.72,-.95,.95),rgb(40,40,44)); r.add(box(-1.55,1.55,3.72,4.9,-.7,.75,.06),R1)
    for i in range(6): r.add(box(-1.55,1.55,.62+i*.49,1.04+i*.49,-.95,-.88),rgb(176,24,26)); r.add(box(-.9,.9,.90+i*.49,.97+i*.49,-1.0,-.93),CHROME)
    for i in range(2): r.add(box(-1.4,1.4,3.82+i*.5,4.22+i*.5,-.75,-.68),rgb(176,24,26)); r.add(box(-.9,.9,4.1+i*.5,4.17+i*.5,-.8,-.73),CHROME)
    for x in(-1.35,1.35):
        for z in(-.65,.65): r.add(disc(x-.1,x+.1,.24,z,.24,10),DARK)
    return [r]
def jack():
    r=Solid('Gato',smooth=34); r.add(box(-.55,.55,.25,.55,-1.9,1.2,.06),R1); r.add(rod((0,.45,-1.4),(0,1.05,-1.55),.14,8),STEEL); r.add(rod((0,1.05,-1.55),(0,1.15,-1.55),.34,12),DARK); r.add(hull(*[(x,y,z) for x in(-.16,.16) for y,z in((.45,.6),(.62,.6),(1.0,-1.5),(.8,-1.5))]),R1)
    r.add(rod((0,.6,1.0),(0,3.2,2.9),.07,6),DARK); r.add(rod((-.5,3.2,2.9),(.5,3.2,2.9),.1,8),DARK)
    for k in(-1,1):
        for z in(-1.6,.95): r.add(disc(k*.62-.1,k*.62+.1,.25,z,.25,10),STEEL)
    return [r]
def stand():
    """a stand that holds up a car"""
    r=Solid('Burro',smooth=30)
    for k in(-1,1):
        for q in(-1,1): r.add(rod((k*.55,0,q*.55),(k*.14,1.3,q*.14),.08,5),R1)
    r.add(box(-.22,.22,1.2,1.5,-.22,.22),R1); r.add(box(-.3,.3,1.5,1.62,-.14,.14),STEEL); return [r]
def v8(s,at=(0,0,0)):
    """an engine without its car"""
    def a(m,c): s.add(m.translate(at),c)
    a(box(-.75,.75,0,1.35,-1.35,1.3,.1),rgb(40,92,180)); a(sym(hull(*[(x,y,z) for z in(-1.25,1.2) for x,y in((.35,1.25),(1.05,.95),(1.4,1.5),(.75,1.95))])),rgb(40,92,180)); a(sym(hull(*[(x,y,z) for z in(-1.15,1.1) for x,y in((.95,1.55),(1.3,1.4),(1.55,1.75),(1.1,2.0))])),CHROME)
    a(box(-.55,.55,1.35,2.0,-.9,.9,.08),STEEL); a(rod((0,2.0,0),(0,2.45,0),.85,16),CHROME); a(disc(-.12,.12,0,0,.62,14).rotate((0,90,0)).translate((0,.75,-1.5)),DARK); a(disc(-.1,.1,0,0,.34,10).rotate((0,90,0)).translate((.5,1.5,-1.45)),STEEL)
    for k in(-1,1):
        for i in range(4): a(rod((k*1.15,1.0,-.95+i*.62),(k*1.5,.35,-.85+i*.55),.13,6),rgb(176,120,80))
def hoist():
    """a shop crane with an engine on its hook"""
    r=Solid('GruaMotor',smooth=32); o=rgb(250,150,30)
    for k in(-1,1): r.add(box(*sorted((k*1.5,k*1.25)),.25,.5,-3.6,2.2,.04),o); r.add(disc(k*1.38-.12,k*1.38+.12,.25,-3.4,.25,10),DARK); r.add(disc(k*1.38-.12,k*1.38+.12,.25,2.0,.25,10),DARK); r.add(rod((k*1.2,.5,1.9),(k*.2,3.4,1.9),.1,6),o)
    r.add(box(-1.5,1.5,.25,.5,1.75,2.1,.04),o); r.add(box(-.2,.2,.4,6.2,1.7,2.1,.04),o); r.add(hull(*[(x,y,z) for x in(-.17,.17) for y,z in((6.0,2.1),(6.4,2.1),(6.9,-2.7),(6.65,-2.7))]),o); r.add(rod((0,2.6,1.6),(0,6.2,.2),.13,8),STEEL)
    for a,b in(((0,6.65,-2.6),(0,5.3,-2.6)),((0,5.3,-2.6),(-.9,4.4,-2.6)),((0,5.3,-2.6),(.9,4.4,-2.6))): r.add(rod(a,b,.045,5),STEEL)
    v8(r,(0,2.55,-2.6)); return [r]
def engine():
    r=Solid('Motor',smooth=32); v8(r,(0,1.55,0))
    for k in(-1,1): r.add(rod((k*.6,1.6,.9),(k*1.2,0,1.5),.09,6),DARK); r.add(rod((k*.6,1.6,-.9),(k*1.2,0,-1.5),.09,6),DARK)
    return [r]
def generator():
    r=Solid('Generador',smooth=32); r.add(box(-1.3,1.3,.35,2.1,-.85,.85,.12),Y); r.add(box(-1.0,1.0,2.1,2.45,-.6,.6,.1),DARK); r.add(box(-.9,.9,.6,1.8,-.92,-.84),DARK)
    for i in range(3): r.add(rod((-.55+.5*i,1.2,-.98),(-.55+.5*i,1.2,-.9),.16,10),WHITE)
    for z in(-.9,.9):
        r.add(rod((-1.45,.2,z),(-1.45,2.7,z),.07,6),DARK); r.add(rod((1.45,.2,z),(1.45,2.7,z),.07,6),DARK); r.add(rod((-1.45,2.7,z),(1.45,2.7,z),.07,6),DARK); r.add(rod((-1.45,.2,z),(1.45,.2,z),.07,6),DARK)
    for k in(-1,1): r.add(disc(k*1.62-.14,k*1.62+.14,.42,.5,.42,12),DARK)
    return [r]
def soundsystem():
    """a wall of speakers with its lights: the "sonidero" """
    r=Solid('Sonidero',smooth=26); K=rgb(24,24,28)
    for i,x in enumerate((-4.8,-1.6,1.6,4.8)):
        r.add(box(x-1.55,x+1.55,0,3.4,-1.3,1.3,.08),K); r.add(rod((x,1.75,-1.42),(x,1.75,-1.25),1.28,20),rgb(70,70,76)); r.add(rod((x,1.75,-1.48),(x,1.75,-1.3),.5,14),[R1,Y,Y,R1][i])
        r.add(box(x-1.55,x+1.55,3.45,6.1,-1.15,1.15,.08),K)
        for q in(-.75,.75): r.add(rod((x+q,5.15,-1.27),(x+q,5.15,-1.1),.64,16),rgb(70,70,76)); r.add(rod((x+q,5.15,-1.31),(x+q,5.15,-1.15),.24,10),rgb(190,192,198))
        r.add(box(x-1.2,x+1.2,3.7,4.3,-1.25,-1.1,.04),rgb(50,50,56))
        r.add(box(x-1.5,x+1.5,6.15,7.9,-.95,.95,.08),K); r.add(box(x-1.25,x+1.25,6.45,7.6,-1.05,-.9,.04),rgb(70,70,76)); 
    for x in(-6.9,6.9): r.add(rod((x,0,0),(x,10.4,0),.16,8),STEEL)
    r.add(rod((-6.9,10.2,0),(6.9,10.2,0),.14,8),STEEL); r.add(rod((-6.9,9.3,0),(6.9,9.3,0),.14,8),STEEL)
    for i in range(12): r.add(rod((-6.9+1.15*i,9.3 if i%2 else 10.2,0),(-5.75+1.15*i,10.2 if i%2 else 9.3,0),.08,5),STEEL)
    for i in range(6): r.add(rod((-5.5+2.2*i,9.1,-.1),(-5.5+2.2*i,8.55,-.55),.32,10,.42),K)
    return [r]
SPOTS=[(-5.5+2.2*i,8.48,-.62) for i in range(6)]
def console():
    r=Solid('Consola',smooth=30); r.add(box(-2.4,2.4,0,3.0,-.9,.9,.06),rgb(30,30,36)); r.add(box(-2.5,2.5,3.0,3.15,-1.0,1.0),rgb(60,60,66)); r.add(box(-2.3,2.3,.3,2.7,-.98,-.88),rgb(120,40,160))
    for k in(-1,1): r.add(box(*sorted((k*.75,k*2.2)),3.15,3.35,-.75,.75,.03),DARK); r.add(rod((k*1.45,3.35,0),(k*1.45,3.43,0),.6,18),STEEL); r.add(rod((k*1.45,3.43,0),(k*1.45,3.46,0),.2,10),R1)
    r.add(box(-.6,.6,3.15,3.40,-.75,.75,.03),rgb(50,52,60))
    for i in range(4): r.add(box(-.45+i*.26,-.35+i*.26,3.4,3.46,-.5+.15*i,-.3+.15*i),[Y,R1,G1,WHITE][i])
    return [r]
def flatbed():
    """a trailer for a car"""
    r=Solid('Plataforma',smooth=32); r.add(box(-3.5,3.5,1.35,1.6,-8.5,8.5,.04),rgb(120,92,58)); 
    for k in(-1,1):
        r.add(box(*sorted((k*3.5,k*3.72)),1.2,1.75,-8.6,8.6,.04),rgb(46,48,54)); r.add(box(*sorted((k*3.45,k*4.95)),2.55,2.72,-1.6,4.4,.05),rgb(46,48,54)); r.add(rod((k*3.2,1.4,-8.4),(0,1.35,-12.4),.2,6),rgb(46,48,54))
        for z in(-.2,3.0): wheel(r,k*4.85,1.1,z,1.1,1.0,WHITE,n=16)
        r.add(hull(*[(k*x,y,z) for x in(1.3,2.9) for y,z in((1.55,8.6),(1.35,8.6),(.05,12.4),(.2,12.5))]),rgb(96,98,104)); r.add(box(*sorted((k*2.9,k*3.5)),1.45,1.8,8.55,8.72),RED)
    r.add(box(-3.5,3.5,1.1,1.36,-8.4,-8.0)+box(-3.5,3.5,1.1,1.36,8.0,8.5),rgb(46,48,54)); r.add(rod((0,.1,-11.0),(0,1.5,-11.0),.13,6),STEEL); r.add(box(-.35,.35,1.2,1.65,-12.9,-12.1,.08),DARK); return [r]
def towtruck():
    """the tow truck that waits behind the finish"""
    b,r=props.pickup(); b.name,r.name='Pintura','Resto'; W=3.6; o=rgb(250,150,30)
    r.add(box(-3.2,3.2,4.4,4.75,3.0,9.4,.06),STEEL); r.add(box(-2.9,2.9,4.75,7.6,3.0,3.4,.06),o); r.add(box(-1.2,1.2,4.7,5.9,3.6,6.0,.1),rgb(60,62,68)); r.add(rod((-1.25,5.3,4.8),(1.25,5.3,4.8),.55,14),STEEL)
    for k in(-1,1): r.add(hull(*[(k*x,y,z) for x in(.5,.8) for y,z in((4.75,4.2),(4.75,5.0),(8.9,10.6),(8.4,10.9))]),o); r.add(rod((k*.65,4.8,8.6),(k*.65,7.3,8.9),.12,6),STEEL)
    r.add(rod((-.8,8.65,10.75),(.8,8.65,10.75),.22,10),STEEL); r.add(rod((0,8.5,10.85),(0,5.0,10.9),.05,5),STEEL); r.add(box(-.25,.25,4.5,5.0,10.7,11.1,.05),R1); r.add(box(-2.6,2.6,3.0,3.3,11.2,11.5,.05),STEEL)
    r.add(box(-2.4,2.4,6.72,6.9,-.4,.4,.04),DARK)
    for k in(-1,1): r.add(box(*sorted((k*.6,k*2.2)),6.9,7.35,-.35,.35,.08),AMBER)
    return [b,r]
def cone():
    r=Solid('Cono',smooth=40); r.add(box(-.62,.62,0,.12,-.62,.62,.03),rgb(236,92,24)); r.add(rod((0,.1,0),(0,2.1,0),.46,12,.10),rgb(236,92,24)); r.add(rod((0,.95,0),(0,1.4,0),.325,12,.245),WHITE); return [r]
def can():
    r=Solid('Bidon',True,smooth=30); r.add(box(-.55,.55,0,1.5,-.35,.35,.1),R1); r.add(rod((.3,1.45,0),(.42,1.95,0),.11,8),R1); r.add(box(-.4,.1,1.5,1.78,-.06,.06),R1); return [r]
def extinguisher():
    r=Solid('Extintor',smooth=40); r.add(rod((0,.05,0),(0,1.5,0),.32,14),R1); r.add(rod((0,1.5,0),(0,1.7,0),.32,14,.12),R1); r.add(box(-.1,.1,1.7,1.95,-.25,.2),DARK); r.add(rod((.1,1.75,0),(.42,.8,-.1),.05,5),DARK); return [r]
def trophy():
    r=Solid('Trofeo',smooth=40); g=rgb(240,190,60); r.add(box(-.62,.62,0,.5,-.62,.62,.05),rgb(40,26,20)); r.add(box(-.45,.45,.5,.75,-.45,.45,.04),rgb(40,26,20)); r.add(rod((0,.75,0),(0,1.3,0),.34,12,.12),g); r.add(rod((0,1.3,0),(0,2.35,0),.16,14,.62),g); r.add(rod((0,2.35,0),(0,2.5,0),.68,14),g)
    for k in(-1,1):
        for a,b in(((.55,2.25),(1.0,2.1)),((1.0,2.1),(.95,1.65)),((.95,1.65),(.35,1.55))): r.add(rod((k*a[0],a[1],0),(k*b[0],b[1],0),.07,6),g)
    return [r]
def camera():
    """a video camera on its three legs"""
    r=Solid('Camara',smooth=34); r.add(box(-.42,.42,4.5,5.3,-.9,.8,.08),DARK); r.add(rod((0,4.9,-.85),(0,4.9,-1.6),.3,14,.36),rgb(60,60,66)); r.add(rod((0,4.9,-1.58),(0,4.9,-1.64),.31,14),rgb(100,140,190)); r.add(box(.42,.62,4.75,5.25,-.4,.3,.04),rgb(60,60,66)); r.add(rod((-.3,5.3,-.3),(-.3,5.55,-.9),.1,8),DARK); r.add(rod((0,4.5,0),(0,3.9,0),.14,8),DARK)
    for i in range(3): a=2*np.pi*i/3+.5; r.add(rod((0,4.0,0),(1.25*np.cos(a),0,1.25*np.sin(a)),.07,6),rgb(60,60,66))
    r.add(mf.Manifold.sphere(.08,6).translate((.25,5.36,-.86)),R1); return [r]
def hotdogs():
    """the cart of the dogos: a hot plate with sausages, buns, a striped roof"""
    r=Solid('Dogos',smooth=32); r.add(box(-2.4,2.4,1.3,3.5,-1.2,1.2,.08),WHITE); r.add(box(-2.42,2.42,2.1,2.6,-1.23,1.23),R1); r.add(box(-2.5,2.5,3.45,3.62,-1.3,1.3,.04),STEEL); r.add(box(-2.2,.2,3.62,3.74,-.9,.9),DARK)
    for i in range(6): r.add(rod((-2.0+i*.38,3.84,-.6),(-2.0+i*.38,3.84,.3),.11,7),rgb(186,84,50))
    for i in range(3):
        for j in range(2): r.add(box(.55+i*.6,1.0+i*.6,3.62,3.95,-.75+j*.75,-.25+j*.75,.12),rgb(226,170,96))
    for x,c in((.5,R1),(.85,Y),(1.2,WHITE)): r.add(rod((x,3.62,.95),(x,4.3,.95),.13,8),c); r.add(rod((x,4.3,.95),(x,4.55,.95),.13,8,.03),c)
    for x in(-2.3,2.3):
        for z in(-1.1,1.1): r.add(rod((x,3.5,z),(x,7.4,z),.07,6),WHITE)
    for i in range(8): r.add(slab([(-2.8+i*.7,7.3,-1.9),(-2.1+i*.7,7.3,-1.9),(-2.8+i*.7,7.3,1.9),(-2.1+i*.7,7.3,1.9)],[(-2.8+i*.7,7.95,0),(-2.1+i*.7,7.95,0)]),R1 if i%2 else WHITE)
    for k in(-1,1): wheel(r,k*2.65,.95,0,.95,.24,R1,n=16); r.add(rod((k*2.2,1.4,1.0),(k*2.2,0,1.0),.09,6),DARK)
    return [r]
def raspados():
    """shaved ice: a block of ice, bottles of every color"""
    r=Solid('Raspados',smooth=32); c=rgb(60,180,200); r.add(box(-1.9,1.9,1.3,3.4,-1.1,1.1,.08),c); r.add(box(-2.0,2.0,3.35,3.52,-1.2,1.2,.04),WHITE); r.add(box(-1.6,-.5,3.5,4.3,-.6,.5,.06),rgb(214,236,246))
    for i,q in enumerate((rgb(220,30,50),rgb(250,170,30),rgb(60,170,70),rgb(60,90,210),rgb(160,60,180),rgb(240,110,160),rgb(250,220,60),rgb(120,70,40))): x=-.1+(i%4)*.48; z=-.5 if i<4 else .25; r.add(rod((x,3.5,z),(x,4.25,z),.17,9),q); r.add(rod((x,4.25,z),(x,4.55,z),.17,9,.05),WHITE)
    for i in range(3): r.add(rod((-1.5+i*.45,3.52,.85),(-1.5+i*.45,3.95,.85),.13,9,.19),WHITE); r.add(mf.Manifold.sphere(.21,9).translate((-1.5+i*.45,4.0,.85)),[rgb(240,70,90),rgb(90,200,110),rgb(250,190,60)][i])
    r.add(rod((1.75,3.4,.9),(1.75,7.6,.9),.07,6),WHITE)
    for i in range(10): a,b=2*np.pi*i/10,2*np.pi*(i+1)/10; r.add(hull((1.0,8.3,0),(1.0,8.24,0),*[(1.0+2.6*np.cos(t),y,2.6*np.sin(t)) for t in(a,b) for y in(7.35,7.41)]),[rgb(240,70,120),WHITE][i%2])
    for k in(-1,1): wheel(r,k*2.15,.95,0,.95,.24,Y,n=16); r.add(rod((k*1.7,1.4,.9),(k*1.7,0,.9),.09,6),DARK)
    return [r]
def grill():
    """half a drum with coal: carne asada"""
    r=Solid('Asador',smooth=34); d=rod((-2.0,3.1,0),(2.0,3.1,0),1.0,16)^box(-3,3,1,3.1,-2,2); r.add(d,rgb(40,40,44)); r.add(box(-2.05,2.05,3.08,3.16,-1.0,1.0),STEEL); r.add(box(-1.9,1.9,3.0,3.09,-.9,.9),rgb(210,80,30))
    for i in range(5):
        for j in range(2): r.add(hull(*[(-1.6+i*.72+a,y,-.5+j*.85+b) for a,b in((0,0),(.5,.05),(.55,.5),(.05,.55)) for y in(3.16,3.26)]),rgb(126,62,40) if (i+j)%3 else rgb(150,80,50))
    for i in range(3): r.add(rod((1.3+.2*i,3.2,.6),(1.2+.3*i,3.28,.9),.07,5),rgb(70,150,60))
    for k in(-1,1):
        for z in(-.7,.7): r.add(rod((k*1.6,2.4,z),(k*1.9,0,z*1.3),.09,6),DARK)
    r.add(box(2.05,3.2,2.95,3.1,-.9,.9,.03),rgb(140,100,60)); r.add(rod((2.6,3.1,0),(2.6,3.5,0),.3,10),rgb(200,60,40)); return [r]
def container():
    """a shipping container, 20 long: the ground floor of the tower"""
    b,r=Solid('Lamina',True,smooth=20),Solid('Marco',True,smooth=20); c=rgb(206,62,34); W,L,H=4.1,10.0,8.4
    def wave(n,a,bb):
        p=[]; s=(bb-a)/n
        for i in range(n): t=a+i*s; p+=[(t,0),(t+s*.18,.22),(t+s*.5,.22),(t+s*.68,0)]
        return p+[(bb,0)]
    w=wave(13,-L+.35,L-.35)
    for k in(-1,1):
        q=[(z,W-.05-d) for z,d in w]; pts=[(W*0+x,z) for z,x in q]; poly=[(x*k,z) for x,z in pts]+[((W-.34)*k,z) for z in(L-.35,-L+.35)]; a=np.array(poly,'f8'); t=(a[:,0]*np.roll(a[:,1],-1)-np.roll(a[:,0],-1)*a[:,1]).sum(); m=mf.CrossSection([a if t>0 else a[::-1]]).extrude(H-.7)
        b.add(m.transform(np.array([[1,0,0,0],[0,0,1,.35],[0,1,0,0]],'f8')),c)
    w=wave(5,-W+.35,W-.35)
    for k in(-1,1):
        poly=[(x,(L-.05-d)*k) for x,d in w]+[(x,(L-.34)*k) for x in(W-.35,-W+.35)]; a=np.array(poly,'f8'); t=(a[:,0]*np.roll(a[:,1],-1)-np.roll(a[:,0],-1)*a[:,1]).sum(); m=mf.CrossSection([a if t>0 else a[::-1]]).extrude(H-.7); b.add(m.transform(np.array([[1,0,0,0],[0,0,1,.35],[0,1,0,0]],'f8')),c)
    b.add(box(-W+.2,W-.2,H-.35,H-.1,-L+.2,L-.2),c)
    for x in(-W,W-.4):
        for z in(-L,L-.4): r.add(box(x,x+.4,0,H,z,z+.4),c*.8)
        r.add(box(x,x+.4,H-.45,H,-L,L),c*.8); r.add(box(x,x+.4,0,.45,-L,L),c*.8)
    for z in(-L,L-.4): r.add(box(-W,W,H-.45,H,z,z+.4),c*.8); r.add(box(-W,W,0,.45,z,z+.4),c*.8)
    return [b,r]
def lights_bar():
    """a mast with a row of stadium lamps (the lamps are parts of their own)"""
    r=Solid('Reflectores',smooth=30); r.add(rod((0,0,0),(0,26,0),.5,10,.3),rgb(120,124,132)); r.add(box(-4.2,4.2,24.6,24.95,-.2,.2,.04),rgb(70,72,78)); r.add(box(-4.2,4.2,27.0,27.35,-.2,.2,.04),rgb(70,72,78)); r.add(rod((0,25.5,0),(0,27.6,0),.3,8),rgb(120,124,132)); r.add(box(-1.1,1.1,0,.5,-1.1,1.1,.08),rgb(150,148,142))
    for x in(-3.3,-1.1,1.1,3.3):
        for y in(24.8,27.2): r.add(hull(*[(x+a*.85,y+b*.75-.15,z) for a in(-1,1) for b in(-1,1) for z in(-1.15,)]+[(x+a*.45,y+b*.4,-.15) for a in(-1,1) for b in(-1,1)]),DARK)
    return [r]
LAMPS_BAR=[(x,y-.15,-1.2) for y in(24.8,27.2) for x in(-3.3,-1.1,1.1,3.3)]

THINGS=dict(Arbolito=tree,Barrera=barrier,Herramienta=toolbox,Gato=jack,Burro=stand,GruaMotor=hoist,Motor=engine,Generador=generator,Sonidero=soundsystem,Consola=console,Plataforma=flatbed,Grua=towtruck,Cono=cone,Bidon=can,Extintor=extinguisher,Trofeo=trophy,Camara=camera,Dogos=hotdogs,Raspados=raspados,Asador=grill,Contenedor=container,Reflectores=lights_bar)
def things(): return {k:f() for k,f in THINGS.items()}
if __name__=='__main__':
    want=sys.argv[2:] or list(THINGS); at=[]; x=0; cams=[]
    for n in want:
        s=THINGS[n](); print('%-12s'%n,[(q.name,len(q.bodies),q.tris()) for q in s]); lo,hi=measure(s); w=(hi-lo).max()
        for q in s: at.append((q,(x,0,0),0))
        c=(lo+hi)/2; cams+=[(-145,16,w*1.75,x+c[0],c[1],c[2],38)]; x+=60
    draw(at,sys.argv[1],cams,size=(420,360),cols=6,scale=1)
