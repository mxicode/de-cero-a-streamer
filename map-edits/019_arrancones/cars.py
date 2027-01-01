"""The cars of the strip: the rivals' ones and those that stand around.  cars() -> { name: [Solid, ...] }
   cars.py <picture.png> [names] draws them. No real make and no real model: every one is drawn for this game.
   Solids: `Pintura` (its color is set in the place), `Resto`, `Vidrio` (see-through), `Rueda_F` and `Rueda_T` (front and rear wheel around
   their own middle; WHEELS says where they go). The middle of every car is between its axles, the road is y = 0"""
import sys
from carkit import *
WHEELS={}
def wheels(name,zf,zr,xf,xr,front,rear):
    """front, rear = (radius, width, style, what else `rims` takes). -> one front wheel, one rear wheel, and all four in their places with fewer
       triangles (`Ruedas`) for a car that only stands there"""
    WHEELS[name]=dict(zf=zf,zr=zr,rf=front[0],rr=rear[0],xf=xf,xr=xr); four=Solid('Ruedas',smooth=40)
    for (r,w,s,k),z,x in((front,zf,xf),(rear,zr,xr)):
        one=rims('x',r,w,s,**{**k,'n':14,'plain':True})
        for b in one.bodies:
            P,F=b['P'],b['F']; four.mesh(P+np.array([x,r,z]),F,b['C']); four.mesh(P*np.array([-1,1,-1])+np.array([-x,r,z]),F,b['C'])
    return [rims('Rueda_F',*front[:3],**front[3]),rims('Rueda_T',*rear[:3],**rear[3]),four]

def coupe():
    """El Alacran: a seventies coupe with wide hips, a blower through the hood and fat tires behind"""
    b,r,g=Solid('Pintura',True,smooth=38),Solid('Resto',smooth=38),Solid('Vidrio',smooth=38); c=rgb(232,112,24); K=rgb(24,24,27)
    z0,z1,zf,zr,rf,rr=-8.9,8.3,-5.5,5.1,1.22,1.55
    T=tub(z0,z1,bot=Line(-8.9,1.15,-7.5,.85,-3.5,.72,3.5,.72,7,.95,8.3,1.3),top=Line(-8.9,2.72,-7.8,2.98,-5.5,3.14,-2,3.22,2,3.26,5.1,3.42,7.2,3.44,8.3,3.52),
        wide=Line(-8.9,3.28,-7.4,3.48,-5.5,3.60,-2.2,3.38,.5,3.36,3,3.52,5.1,3.80,6.8,3.66,8.3,3.38),low=Line(-8.9,2.9,-5.5,3.1,5.1,3.15,8.3,2.9),mid=.52,inn=Line(-8.9,.25,0,.30,5.1,.46,8.3,.35),r=.44,crown=Line(-8.9,.05,-5,.20,-1.9,.16,3,.06,8.3,.04),n=24)
    zs=[-2.15,-1.9,-1.4,-.8,-.35,-.1,.5,1.1,1.5,2.2,3.0,3.8,4.6,5.2,5.6]
    roof=Line(-2.15,3.12,-1.9,3.26,-.35,4.78,.1,4.95,.9,5.0,1.5,4.95,3.0,4.42,4.6,3.72,5.6,3.34)
    shape=dict(top=roof,belt=3.14,wbelt=Line(-2.15,2.95,0,3.06,3,3.04,5.6,2.75),wroof=Line(-2.15,2.25,0,2.36,1.5,2.34,5.6,2.0),r=.36)
    C,I=cabin(zs,**shape),cabin(zs,**shape,d=.15); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.10)
    sidew=prism_x([(-1.45,3.42),(-.25,4.62),(1.55,4.66),(2.35,4.22),(2.45,3.42)],0,4); front=prism_z([(-2.72,3.36),(2.72,3.36),(2.16,4.74),(-2.16,4.74)],-2.6,.0); back=prism_z([(-2.25,3.72),(2.25,3.72),(1.85,4.72),(-1.85,4.72)],1.9,5.3)
    holes=sym(sidew)+front+back
    for z,rad in((zf,rf),(zr,rr)): T=T-sym(disc(2.35,4.3,rad,z,rad+.26,24)); 
    pit=box(-2.8,2.8,1.05,4.0,-1.7,3.1,.15); scoop=box(-.95,.95,2.9,4.2,-5.5,-3.1)
    b.add(((T+(C-I-holes))-pit)-scoop,c)
    g.add((M1-M2)^(front+back),GLASS)
    # black underneath, wheel houses, inside
    r.add(box(-2.5,2.5,.62,2.6,-8.2,-1.9,.1)+box(-2.5,2.5,.62,2.4,3.2,7.7,.1),K); r.add((pit-pit.scale((.985,.96,.985)).translate((0,.06,.0)))-box(-3,3,3.0,5,-3,5),K)
    r.add(box(-2.7,2.7,2.5,3.18,-1.75,-.9,.1),K); steering(r,-1.2,3.0,-.62); seat(r,-1.25,1.15,.95); seat(r,1.25,1.15,.95)
    # engine through the hood: blower, scoop, belts
    r.add(box(-.9,.9,2.6,3.5,-5.3,-3.2,.08),rgb(70,72,76)); r.add(box(-.62,.62,3.5,4.15,-5.0,-3.4,.12),CHROME)
    for i in range(5): r.add(box(-.66,.66,3.56+i*.11,3.60+i*.11,-5.04,-3.36),STEEL)
    r.add(hull(*[(x,y,z) for x in(-.72,.72) for y,z in((4.15,-5.05),(4.15,-3.5),(4.72,-5.15),(4.62,-3.6))]),K); r.add(box(-.60,.60,4.24,4.60,-5.2,-5.02),RED)
    r.add(rod((0,3.75,-5.25),(0,3.75,-5.0),.34,12),DARK); r.add(box(-.30,.30,2.6,3.8,-5.24,-5.10),DARK)
    for k in(-1,1):
        for i in range(4): r.add(rod((k*.85,3.05,-4.9+i*.45),(k*1.25,2.95,-4.85+i*.45),.11,6),CHROME)
    # stripes
    top=(T+(C-I))-holes-scoop
    for k in(-1,1):
        q=box(*sorted((k*.55,k*1.35)),2.6,5.4,-8.95,8.35); s=(T.translate((0,.022,0))^q)-scoop-pit-box(-3.06,3.06,2.9,5,-2.2,5.7); r.add(s,K)
        s=((C.translate((0,.022,0))-C.translate((0,-.05,0)))^(q^box(-2,2,4.6,5.3,-.25,1.9)))-holes; r.add(s,K)
    body=T+C; seam(r,body,frame_x([(-2.05,.95),(-2.05,3.3),(-.4,4.72),(1.95,4.72),(2.55,3.35),(2.4,1.4),(2.0,.95)],.05,2.2,4)-box(0,5,3.36,6,-5,5))
    # nose: dark mouth with four lamps; bumper, tail
    r.add(box(-3.02,3.02,1.95,2.62,-8.98,-8.6,.1),K)
    for k in(-1,1):
        for x in(1.75,2.55): r.add(rod((k*x,2.28,-9.0),(k*x,2.28,-8.8),.30,14),CHROME); r.add(rod((k*x,2.28,-9.04),(k*x,2.28,-8.9),.25,14),LAMP)
        r.add(box(*sorted((k*3.15,k*3.52)),1.62,1.84,-8.72,-8.25,.04),AMBER)
    r.add(box(-3.35,3.35,1.28,1.70,-9.22,-8.78,.10),CHROME); r.add(box(-3.35,3.35,1.45,1.90,8.15,8.58,.10),CHROME)
    r.add(box(-2.95,2.95,2.35,3.02,8.05,8.34,.06),K)
    for k in(-1,1):
        for i in range(3): r.add(box(*sorted((k*(1.15+i*.60),k*(1.62+i*.60))),2.45,2.92,8.2,8.42,.04),RED)
    for k in(-1,1): r.add(rod((k*1.75,1.05,7.3),(k*1.95,1.02,8.75),.20,10),CHROME); r.add(box(*sorted((k*3.34,k*3.42)),2.55,2.68,1.05,1.65),CHROME); r.add(rod((k*2.95,3.35,-1.35),(k*3.35,3.5,-1.3),.05,5),CHROME); r.add(box(*sorted((k*3.25,k*3.85)),3.38,3.74,-1.42,-1.22,.05),c*.9)
    r.add(hull(*[(x,y,z) for x in(-3.1,3.1) for y,z in((3.42,7.55),(3.42,8.3),(3.95,8.62),(3.90,8.48))]),K)                       # ducktail
    for k in(-1,1): r.add(rod((k*2.6,.55,1.8),(k*2.6,.55,4.6),.14,6),STEEL)                                                      # ladder bars
    return [b,r,g]+wheels('Alacran',zf,zr,3.0,2.95,(rf,.95,'rayos',dict(hub=K)),(rr,1.75,'rayos',dict(hub=K,band=WHITE)))

def seam(s,T,ring,color=rgb(16,16,18),up=.012,k=(-1,1)):
    """the gap around a door or a lid: ring = a thin outline seen from the side, drawn on the skin T"""
    for q in k:
        m=ring if q>0 else ring.mirror((1,0,0)); m=(T.translate((q*up,0,0))^m); m=m-T.translate((q*-.03,0,0)) if not m.is_empty() else m
        if not m.is_empty(): s.add(m,color)
def frame_x(poly,w,x1,x2):
    """an outline as wide as w"""
    a=np.array(poly,'f8'); turn=(a[:,0]*np.roll(a[:,1],-1)-np.roll(a[:,0],-1)*a[:,1]).sum(); q=mf.CrossSection([a if turn>0 else a[::-1]]); m=(q-q.offset(-w,mf.JoinType.Miter)).extrude(x2-x1)
    return m.transform(np.array([[0,0,1,x1],[0,1,0,0],[1,0,0,0]],'f8'))
def eggs(x,y,z,rx,ry,rz,n=22): return mf.Manifold.sphere(1,n).scale((rx,ry,rz)).translate((x,y,z))
def inside(r,x=2.6,z0=-1.7,z1=3.1,y0=1.05,y1=4.,c=DARK):
    """the hole for the people and its black lining"""
    pit=box(-x,x,y0,y1,z0,z1,.15); r.add((pit-pit.scale((.985,.97,.985)).translate((0,.06,0)))-box(-x-1,x+1,y1-.95,y1+2,z0-1,z1+1),c); return pit

def bug():
    """La Pulga: small and round like a pea, with the groceries on the roof, lashes on its lamps and an engine that looks out behind"""
    b,r,g=Solid('Pintura',True,smooth=42),Solid('Resto',smooth=38),Solid('Vidrio',smooth=42); c=rgb(96,196,204); K=rgb(28,28,31)
    zf,zr,rf,rr=-4.35,4.15,1.15,1.45
    T=tub(-6.5,6.5,bot=Line(-6.5,1.25,-4,.95,4,.95,6.5,1.35),top=Line(-6.5,1.95,-6.1,2.45,-5.0,3.02,-3.4,3.42,-1.8,3.58,2,3.56,4.2,3.28,5.6,2.62,6.5,1.95),
        wide=Line(-6.5,1.05,-6,1.45,-4.6,1.95,-2.2,2.45,0,2.55,2.5,2.5,4.6,2.1,6,1.55,6.5,1.1),low=Line(-6.5,.9,-4.6,1.7,0,2.35,4.6,1.8,6.5,.9),mid=.55,inn=Line(-6.5,.35,-4,.62,0,.25,4,.6,6.5,.35),r=Line(-6.5,.35,-4,.9,0,.35,4,.9,6.5,.35),crown=Line(-6.5,.12,-4,.34,-1.9,.22,2,.2,4.5,.42,6.5,.12),n=22,edge=((0,.22),(.14,.08)))
    zs=[-2.3,-2.1,-1.7,-1.2,-.85,-.5,0,.7,1.4,2.1,2.8,3.5,4.2,4.8,5.3]
    roof=Line(-2.3,3.45,-2.1,3.62,-.95,5.12,-.3,5.42,.5,5.52,1.4,5.42,2.6,4.98,3.8,4.25,4.8,3.45,5.3,2.95)
    shape=dict(top=roof,belt=3.42,wbelt=Line(-2.3,2.0,-1,2.35,1,2.42,3.4,2.2,5.3,1.5),wroof=Line(-2.3,1.6,0,1.78,2,1.74,5.3,1.2),r=.62,crown=.2)
    C,I=cabin(zs,**shape),cabin(zs,**shape,d=.14); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.095)
    sidew=prism_x([(-1.62,3.72),(-.85,4.78),(-.35,4.98),(.75,5.02),(.95,3.72)],0,4)+prism_x([(1.2,3.72),(1.05,4.98),(1.75,4.88),(2.75,4.25),(2.9,3.72)],0,4)
    front=prism_z([(-1.78,3.78),(1.78,3.78),(1.42,5.06),(-1.42,5.06)],-3,-.2); back=prism_z([(-1.15,4.12),(1.15,4.12),(.95,4.92),(-.95,4.92)],2.2,5); holes=sym(sidew)+front+back
    F=sym(eggs(2.28,1.55,zf,.98,1.42,1.95)+eggs(2.30,1.72,zr,1.12,1.62,2.05)); F=F-box(-4,4,-1,.92,-8,8)
    wells=sym(disc(2.0,4.5,rf,zf,rf+.22,22)+disc(1.95,4.5,rr,zr,rr+.22,22)); run=sym(box(2.1,3.05,.92,1.16,zf+1.2,zr-1.2,.08))
    pit=inside(r,2.1,-1.75,2.7,1.15,4.0); tail=box(-1.15,1.15,2.1,3.5,5.0,7,.1)
    b.add((((T+(C-I-holes))+F)-wells-pit)-tail,c); g.add((M1-M2)^(front+back),GLASS); r.add(run,K); r.add(box(-1.9,1.9,.75,1.9,-5.2,5.4,.1),K)
    seam(r,T+C,frame_x([(-1.95,1.35),(-1.9,3.6),(-.95,5.0),(-.35,5.15),(1.0,5.18),(1.08,3.6),(1.08,1.35)],.05,1.9,4)-prism_x([(-3,3.7),(3,3.7),(3,6),(-3,6)],0,5))
    # lid propped open, the engine shows: fan, pipes that end like trumpets
    r.add(hull(*[(x,y,z) for x in(-1.1,1.1) for y,z in((3.42,4.95),(3.34,4.85),(3.95,6.35),(3.85,6.45))]),c*.92); r.add(rod((.7,2.6,5.6),(.7,3.7,6.1),.04,5),STEEL); r.add(rod((-.7,2.6,5.6),(-.7,3.7,6.1),.04,5),STEEL)
    r.add(box(-1.0,1.0,1.6,2.55,4.8,6.0,.1),rgb(70,72,76)); r.add(rod((0,2.75,5.3),(0,2.75,6.0),.52,14),STEEL); r.add(rod((0,2.75,5.98),(0,2.75,6.06),.40,14),K); r.add(rod((-.75,2.2,6.0),(-.75,2.2,6.15),.24,10),CHROME); r.add(rod((.75,2.2,6.0),(.75,2.2,6.15),.24,10),CHROME)
    for k in(-1,1): r.add(rod((k*.55,1.5,5.8),(k*.95,1.55,7.0),.13,8),CHROME); r.add(rod((k*.95,1.55,7.0),(k*1.12,1.85,8.0),.14,10,.30),CHROME)
    # face: lamps with lashes, a smile of a bumper
    for k in(-1,1):
        r.add(rod((k*2.25,2.28,-5.55),(k*2.28,2.34,-6.02),.52,16),CHROME); r.add(rod((k*2.28,2.33,-5.98),(k*2.29,2.35,-6.10),.43,16,.34),LAMP)
        for i in range(5):
            a=np.radians(140-25*i); p=np.array([k*2.28+.50*np.cos(a),2.34+.50*np.sin(a),-6.02]); q=np.array([k*2.28+.92*np.cos(a),2.34+.88*np.sin(a),-6.42]); r.add(rod(p,q,.055,5,.02),K)
        r.add(rod((k*2.25,3.0,-4.9),(k*2.25,3.12,-5.3),.13,8,.06),AMBER); r.add(rod((k*2.36,2.15,6.02),(k*2.40,2.18,6.24),.30,12),RED); r.add(rod((k*2.36,2.15,5.9),(k*2.38,2.16,6.14),.35,12),CHROME)
        r.add(rod((k*.0,1.18,-6.95),(k*1.6,1.22,-6.75),.12,8),CHROME); r.add(rod((k*1.6,1.22,-6.75),(k*2.7,1.42,-6.25),.12,8),CHROME); r.add(rod((k*.9,1.05,-6.9),(k*.9,1.75,-6.9),.10,8),CHROME)
        r.add(rod((k*2.55,3.55,-1.35),(k*2.95,3.85,-1.45),.04,5),CHROME); r.add(rod((k*2.98,3.9,-1.52),(k*2.98,3.9,-1.42),.24,12),CHROME); r.add(box(*sorted((k*2.52,k*2.62)),2.95,3.06,.35,.85),CHROME)
    r.add(rod((0,3.02,-5.2),(0,3.72,-2.5),.045,6),CHROME)
    # the groceries on the roof
    for k in(-1,1):
        r.add(rod((k*1.35,5.92,-.9),(k*1.35,5.92,2.3),.05,6),CHROME)
        for z in(-.6,2.0): r.add(rod((k*1.35,5.92,z),(k*1.45,5.2,z),.05,6),CHROME)
    for z in(-.6,.05,.7,1.35,2.0): r.add(rod((-1.35,5.92,z),(1.35,5.92,z),.045,6),CHROME)
    r.add(box(-1.15,.15,5.95,6.75,-.5,.75,.10),rgb(206,170,120)); r.add(box(.3,1.2,5.95,6.55,-.35,.6,.08),rgb(214,60,54)); r.add(box(.3,1.2,6.5,6.6,-.38,.63,.04),WHITE); r.add(eggs(-.5,6.28,1.45,.62,.45,.50,12),rgb(60,140,60)); r.add(eggs(.65,6.2,1.35,.40,.34,.40,10),rgb(226,150,40))
    for i in range(4): a=i*.5; r.add(rod((-.95+.3*i,6.6,.1),(-1.1+.42*i,7.35+.08*(i%2),.15+.1*i),.06,5,.09),rgb(90,160,70) if i%2 else rgb(224,196,120))
    steering(r,-.95,3.1,-.6,r=.5); seat(r,-1.05,1.2,.95,rgb(120,62,44),.72,1.6); seat(r,1.05,1.2,.95,rgb(120,62,44),.72,1.6); r.add(box(-1.9,1.9,2.6,3.42,-1.7,-1.0,.1),c*.9)
    return [b,r,g]+wheels('Pulga',zf,zr,2.62,2.62,(rf,.62,'plato',dict(rim=c*.98,band=WHITE)),(rr,1.35,'plato',dict(rim=c*.98,band=WHITE)))

def taxi():
    """La Cafetera: a square old sedan with the sign of a taxi, one fender of another color, and steam under the hood"""
    b,r,g=Solid('Pintura',True,smooth=30),Solid('Resto',smooth=34),Solid('Vidrio',smooth=30); c=rgb(244,238,214); K=rgb(28,28,31); G=rgb(28,104,80)
    zf,zr,rf,rr=-5.0,4.7,1.2,1.25
    T=tub(-7.8,7.7,bot=Line(-7.8,1.25,-6.8,1.05,6.5,1.05,7.7,1.35),top=Line(-7.8,3.02,-6.5,3.16,-2.2,3.30,4,3.32,7.7,3.18),wide=Line(-7.8,3.12,-6,3.25,0,3.32,6,3.25,7.7,3.1),low=Line(-7.8,2.95,0,3.1,7.7,2.95),mid=.58,inn=.14,r=.20,crown=Line(-7.8,.02,-2.5,.07,4,.05,7.7,.02),n=14,edge=((0,.16),(.12,.05)))
    zs=[-2.5,-2.3,-1.55,-.95,-.75,0,1,2,2.9,3.1,3.7,4.1]
    roof=Line(-2.5,3.18,-2.3,3.34,-.95,5.16,-.6,5.24,1,5.30,2.9,5.20,3.1,5.08,4.1,3.3)
    shape=dict(top=roof,belt=3.26,wbelt=3.1,wroof=2.55,r=.22,crown=.06); C,I=cabin(zs,**shape),cabin(zs,**shape,d=.15); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.1)
    sidew=prism_x([(-1.85,3.50),(-.72,5.0),(.72,5.04),(.72,3.50)],0,4)+prism_x([(1.0,3.50),(1.0,5.04),(2.62,4.96),(3.35,3.50)],0,4); front=prism_z([(-2.72,3.52),(2.72,3.52),(2.3,5.04),(-2.3,5.04)],-3,-.5); back=prism_z([(-2.6,3.56),(2.6,3.56),(2.25,5.0),(-2.25,5.0)],2.4,5); holes=sym(sidew)+front+back
    for z,q in((zf,rf),(zr,rr)): T=T-sym(disc(2.2,4,q,z,q+.22,20))
    pit=inside(r,2.75,-2.0,3.3,1.25,4.2); hood=box(-2.55,2.55,2.75,3.6,-7.3,-2.75)
    body=((T+(C-I-holes))-pit)-hood; wing=box(2.0,3.6,1.0,3.14,-7.9,-2.62)
    b.add(body-wing,c); r.add(body^wing,rgb(150,62,50)); g.add((M1-M2)^(front+back),GLASS)
    r.add(box(-2.45,2.45,1.0,2.95,-7.2,-2.8),K); r.add(hull(*[(x,y,z) for x in(-2.5,2.5) for y,z in((3.26,-2.8),(3.36,-2.8),(3.55,-7.35),(3.66,-7.35))]),c)   # the hood does not quite close
    r.add(box(-2.6,2.6,.8,2.0,-7.2,7.0,.1),K)
    body=T+C; seam(r,body,frame_x([(-2.1,1.35),(-2.1,3.45),(-.8,5.1),(.86,5.14),(.86,1.35)],.05,2.3,4)-box(0,5,3.5,6,-5,5)); seam(r,body,frame_x([(.86,1.35),(.86,5.14),(2.7,5.05),(3.5,3.45),(3.3,2.6),(3.1,1.35)],.05,2.3,4)-box(0,5,3.5,6,-5,5))
    # a green belt line with checks, chrome, lamps
    for k in(-1,1):
        band=((T.translate((k*.02,0,0))-T.translate((k*-.04,0,0)))^box(*sorted((k*2.6,k*4)),2.02,2.42,-7.0,7.0)); r.add(band,G)
        for i in range(12): r.add((T.translate((k*.03,0,0))-T.translate((k*-.04,0,0)))^box(*sorted((k*2.6,k*4)),2.02+.2*(i%2),2.22+.2*(i%2),-1.9+i*.43,-1.47+i*.43),WHITE)
        r.add(box(*sorted((k*3.34,k*3.44)),2.72,2.84,.25,.75),CHROME); r.add(box(*sorted((k*3.34,k*3.44)),2.72,2.84,2.45,2.95),CHROME)
        r.add(rod((k*2.25,2.42,-7.95),(k*2.25,2.42,-7.72),.46,16),CHROME); r.add(rod((k*2.25,2.42,-8.0),(k*2.25,2.42,-7.9),.38,16),LAMP); r.add(box(*sorted((k*2.0,k*2.95)),2.02,2.9,7.55,7.78,.04),RED); r.add(box(*sorted((k*2.0,k*2.3)),2.02,2.9,7.56,7.80,.04),AMBER)
        r.add(rod((k*2.95,3.45,-1.9),(k*3.4,3.62,-1.85),.05,5),CHROME); r.add(box(*sorted((k*3.28,k*3.85)),3.48,3.88,-1.95,-1.78,.05),CHROME)
    r.add(box(-1.7,1.7,2.0,2.84,-7.92,-7.6,.04),K)
    for i in range(7): r.add(box(-1.62+.5*i,-1.5+.5*i,2.05,2.8,-7.97,-7.8),CHROME)
    r.add(box(-3.25,3.25,1.3,1.68,-8.2,-7.75,.08),CHROME); r.add(box(-3.25,3.25,1.3,1.68,7.65,8.1,.08),CHROME); r.add(box(-.7,.7,1.85,2.3,7.6,7.76),WHITE); r.add(rod((1.9,.95,6.6),(1.9,.92,8.2),.13,8),STEEL)
    # on the roof: sign, a spare tire and the water for the radiator
    r.add(hull(*[(x,y,z) for x,y in((-1.05,5.34),(1.05,5.34),(-.9,5.98),(.9,5.98)) for z in(-.42,.1)]),rgb(250,204,40)); r.add(disc(-.35,.35,0,0,1.12,18).rotate((0,0,90)).translate((.9,5.72,2.05)),TIRE); r.add(disc(-.37,.37,0,0,.5,12).rotate((0,0,90)).translate((.9,5.72,2.05)),STEEL)
    r.add(rod((-1.2,5.35,2.1),(-1.2,6.35,2.1),.52,14),rgb(96,170,226)); r.add(rod((-1.2,6.35,2.1),(-1.2,6.6,2.1),.52,14,.2),rgb(96,170,226)); r.add(rod((-1.2,6.6,2.1),(-1.2,6.78,2.1),.2,10),WHITE)
    r.add(rod((2.5,3.3,-3.2),(2.9,6.3,-3.5),.03,5),STEEL); r.add(rod((2.88,6.1,-3.48),(2.9,6.35,-3.5),.13,8),RED)
    steering(r,-1.3,3.3,-.95); seat(r,-1.3,1.35,.55,rgb(150,120,86)); seat(r,1.3,1.35,.55,rgb(150,120,86)); r.add(box(-2.6,2.6,1.6,2.1,2.0,3.2,.1),rgb(150,120,86)); r.add(box(-2.7,2.7,2.7,3.3,-2.05,-1.35,.1),K)
    return [b,r,g]+wheels('Cafetera',zf,zr,2.78,2.75,(rf,.85,'plato',dict(rim=rgb(206,206,202),band=WHITE)),(rr,.95,'plato',dict(rim=rgb(206,206,202),band=WHITE)))

def hatch():
    """El Bala: a small hatchback with a wing bigger than its engine"""
    b,r,g=Solid('Pintura',True,smooth=38),Solid('Resto',smooth=36),Solid('Vidrio',smooth=38); c=rgb(30,110,226); K=rgb(22,22,25); Y=rgb(206,240,40)
    zf,zr,rf,rr=-4.75,4.25,1.25,1.25
    T=tub(-7.1,6.4,bot=Line(-7.1,.72,-6.5,.6,5.5,.6,6.4,.85),top=Line(-7.1,2.18,-6.4,2.52,-4.75,2.92,-2.4,3.18,0,3.3,4,3.42,6.4,3.34),wide=Line(-7.1,2.95,-6.2,3.25,-4.75,3.55,-2.6,3.28,1.8,3.28,4.25,3.56,5.8,3.38,6.4,3.15),low=Line(-7.1,2.9,-4.7,3.35,0,3.25,4.25,3.35,6.4,2.95),mid=.5,inn=Line(-7.1,.3,-4.75,.5,0,.2,4.25,.42,6.4,.25),r=.36,crown=Line(-7.1,.05,-4,.18,-2.3,.14,6.4,.04),n=22,edge=((0,.26),(.16,.10)))
    zs=[-3.0,-2.8,-2.1,-1.2,-.8,-.4,.4,1.6,2.8,3.8,4.5,5.1,5.7,6.1]
    roof=Line(-3.0,2.98,-2.8,3.14,-.8,4.78,-.1,4.98,1.2,5.08,2.8,5.02,4.2,4.80,4.6,4.68,5.7,3.7,6.1,3.36)
    shape=dict(top=roof,belt=3.18,wbelt=Line(-3,2.75,-.5,3.0,3,3.0,6.1,2.72),wroof=Line(-3,2.2,0,2.38,3,2.36,6.1,2.1),r=.36,crown=.10); C,I=cabin(zs,**shape),cabin(zs,**shape,d=.15); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.1)
    sidew=prism_x([(-2.05,3.42),(-.75,4.62),(1.1,4.80),(1.1,3.46)],0,4)+prism_x([(1.42,3.46),(1.42,4.80),(3.3,4.66),(4.1,3.95),(3.6,3.50)],0,4); front=prism_z([(-2.5,3.34),(2.5,3.34),(2.12,4.78),(-2.12,4.78)],-3.4,-.4); back=prism_z([(-2.3,3.74),(2.3,3.74),(2.0,4.66),(-2.0,4.66)],4.3,6.5); holes=sym(sidew)+front+back
    for z,q in((zf,rf),(zr,rr)): T=T-sym(disc(2.35,4.3,q,z,q+.20,24))
    pit=inside(r,2.6,-2.1,3.9,.95,4.2); b.add((T+(C-I-holes))-pit,c); g.add((M1-M2)^(front+back),GLASS); r.add(box(-2.5,2.5,.55,2.2,-6.4,5.8,.1),K)
    body=T+C; seam(r,body,frame_x([(-2.35,.95),(-2.35,3.3),(-.85,4.72),(1.25,4.9),(1.25,1.7),(.95,.95)],.05,2.2,4)-box(0,5,3.42,6,-5,5))
    # carbon hood with two vents, splitter, skirts, a mouth; the wing on its two stands
    hood=((T.translate((0,.025,0))-T.translate((0,-.05,0)))^prism_z([(-2.55,0),(2.55,0),(2.55,5),(-2.55,5)],-6.3,-3.0))^box(-3,3,2.2,4,-7,-2.5); r.add(hood,rgb(34,35,40))
    for k in(-1,1): r.add(hull(*[(k*x,y,z) for x in(.7,1.7) for y,z in((3.02,-4.9),(3.02,-3.9),(3.28,-3.95),(3.24,-4.15))]),K)
    r.add(box(-3.15,3.15,.42,.62,-7.75,-5.9,.06),K); r.add(sym(box(3.1,3.55,.42,.72,-3.2,2.8,.06)),K); r.add(box(-2.1,2.1,.95,1.85,-7.3,-6.7,.1),K); r.add(box(-2.0,2.0,1.1,1.2,-7.34,-7.2),STEEL); r.add(box(-2.0,2.0,1.5,1.6,-7.34,-7.2),STEEL)
    for k in(-1,1):
        r.add(hull(*[(k*x,y,z) for x,y,z in((1.75,2.0,-7.04),(2.85,2.12,-6.60),(1.75,2.32,-6.98),(2.9,2.62,-6.34),(1.75,2.0,-6.6),(2.85,2.12,-6.1),(1.75,2.32,-6.5),(2.9,2.62,-6.0))]),LAMP); r.add(hull(*[(k*x,y,z) for x in(1.35,3.02) for y in(2.45,3.05) for z in(6.0,6.50 if x<2 else 6.36)]),RED)
        r.add(hull(*[(k*x,y,z) for x in(2.0,2.14) for y,z in((3.3,5.4),(3.3,6.1),(5.75,6.0),(5.75,6.9))]),K); r.add(hull(*[(k*x,y,z) for x in(3.35,3.45) for y,z in((5.55,5.7),(5.55,7.5),(6.5,5.9),(6.5,7.6))]),Y)
        r.add(rod((k*2.95,3.4,-1.9),(k*3.3,3.55,-1.85),.05,5),K); r.add(box(*sorted((k*3.2,k*3.8)),3.42,3.80,-2.0,-1.8,.06),c*.9)
        for i in range(3): r.add((T.translate((k*.02,0,0))-T.translate((k*-.04,0,0)))^prism_x([(-3.0+i*.9,1.0),(-2.6+i*.9,1.0),(-1.2+i*.9,2.3),(-1.6+i*.9,2.3)],*sorted((k*2.6,k*4))),Y)
    r.add(hull(*[(x,y,z) for x in(-3.4,3.4) for y,z in((5.85,5.9),(5.72,6.4),(5.95,6.6),(6.12,7.4),(6.05,7.45))]),K)
    r.add(rod((1.5,.95,5.6),(1.5,1.0,7.1),.42,16)-rod((1.5,1.0,6.6),(1.5,1.02,7.3),.33,16),CHROME); r.add(rod((1.5,.98,6.5),(1.5,.99,6.62),.34,14),K); r.add(box(-2.6,2.6,.6,1.2,5.9,6.5,.08),K)
    r.add(hull(*[(x,y,z) for x in(-.7,.7) for y,z in((5.1,.3),(5.1,1.9),(5.5,.35),(5.2,1.9))]),K)
    steering(r,-1.2,3.0,-1.1,r=.5); seat(r,-1.2,1.05,.7,rgb(190,30,34)); seat(r,1.2,1.05,.7,rgb(190,30,34)); r.add(box(-2.5,2.5,2.4,3.1,-2.1,-1.3,.1),K)
    for k in(-1,1): r.add(rod((k*2.1,1.2,2.4),(k*1.9,4.7,2.4),.09,6),rgb(206,240,40))
    r.add(rod((-1.9,4.7,2.4),(1.9,4.7,2.4),.09,6),rgb(206,240,40)); r.add(rod((-2.1,1.2,2.4),(1.9,4.7,2.4),.08,6),rgb(206,240,40))
    return [b,r,g]+wheels('Bala',zf,zr,3.0,3.0,(rf,.95,'finos',dict(rim=Y,hub=K)),(rr,.95,'finos',dict(rim=Y,hub=K)))

def dragtruck():
    """La Consentida: a small pickup on the floor, tires like barrels under its bed, a roll cage and a scoop"""
    b,r,g=Solid('Pintura',True,smooth=36),Solid('Resto',smooth=36),Solid('Vidrio',smooth=36); c=rgb(224,28,120); K=rgb(24,24,27)
    zf,zr,rf,rr=-5.9,5.3,1.15,1.62
    T=tub(-8.9,8.6,bot=Line(-8.9,.95,-8,.7,7.5,.72,8.6,1.0),top=Line(-8.9,2.95,-8,3.16,-5.5,3.34,-2.6,3.46,2.6,3.5,8.6,3.5),wide=Line(-8.9,3.25,-7.5,3.5,-5.9,3.56,-3,3.46,2,3.46,5.3,3.56,8.6,3.4),low=Line(-8.9,3.0,0,3.25,8.6,3.1),mid=.56,inn=.24,r=.32,crown=Line(-8.9,.04,-5,.20,-2.8,.15,8.6,.03),n=20,edge=((0,.24),(.15,.09)))
    zs=[-2.95,-2.75,-2.0,-1.2,-.9,-.5,.3,1.1,1.7,2.0,2.3]
    roof=Line(-2.95,3.3,-2.75,3.46,-1.1,5.28,-.6,5.44,.6,5.50,1.7,5.42,1.9,5.3,2.3,3.55)
    shape=dict(top=roof,belt=3.38,wbelt=3.18,wroof=2.5,r=.34,crown=.10); C,I=cabin(zs,**shape),cabin(zs,**shape,d=.15); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.1)
    sidew=prism_x([(-2.1,3.66),(-.85,5.14),(1.3,5.18),(1.45,3.66)],0,4); front=prism_z([(-2.8,3.62),(2.8,3.62),(2.3,5.22),(-2.3,5.22)],-3.3,-.5); back=prism_z([(-2.3,3.95),(2.3,3.95),(2.0,5.1),(-2.0,5.1)],1.5,2.8); holes=sym(sidew)+front+back
    T=T-sym(disc(2.45,4,rf,zf,rf+.20,22)); T=T-sym(disc(1.0,4,rr,zr,rr+.22,24)); bed=box(-3.0,3.0,2.35,4,2.55,8.25,.06); pit=inside(r,2.75,-2.3,1.9,1.05,4.3)
    b.add(((T+(C-I-holes))-pit)-bed,c); g.add((M1-M2)^(front+back),GLASS); r.add(box(-2.4,2.4,.62,2.4,-8.0,-1,.1)+box(-.95,.95,.62,2.4,-1,8.2,.05),K)
    body=T+C; seam(r,body,frame_x([(-2.6,1.05),(-2.6,3.55),(-.95,5.25),(1.6,5.28),(1.75,3.5),(1.75,1.05)],.05,2.2,4)-box(0,5,3.6,6,-5,5)); seam(r,body,frame_x([(2.28,.9),(2.28,3.7),(2.33,3.7),(2.33,.9)],.02,2.2,4)); seam(r,body,frame_x([(7.9,.9),(7.9,3.7),(7.95,3.7),(7.95,.9)],.02,2.2,4))
    # wheel tubs and a floor of polished metal in the bed, the tank, the cage
    r.add(box(-2.95,2.95,2.3,2.42,2.6,8.2),STEEL); r.add(sym(hull(*[(x,y,z) for x in(1.35,2.96) for z,y in arch(zr,1.9,1.72,0,180,9)])),STEEL); r.add(rod((-1.0,2.95,7.2),(1.0,2.95,7.2),.5,14),RED); r.add(rod((-1.02,2.95,7.2),(-1.1,2.95,7.2),.5,14,.4),CHROME)
    for k in(-1,1):
        r.add(rod((k*2.2,2.4,2.9),(k*2.1,5.5,2.55),.13,8),WHITE); r.add(rod((k*2.1,5.5,2.55),(k*1.2,2.5,6.3),.11,8),WHITE)
        r.add(rod((k*2.1,1.1,1.6),(k*2.0,5.1,1.5),.10,6),WHITE); r.add(rod((k*2.5,1.9,-2.0),(k*2.1,1.2,1.5),.08,6),WHITE)
    r.add(rod((-2.1,5.5,2.55),(2.1,5.5,2.55),.13,8),WHITE); r.add(rod((-2.15,4.2,2.7),(2.15,4.2,2.7),.1,8),WHITE)
    # scoop, stripes that run back from the nose, nose, tail
    r.add(hull(*[(x,y,z) for x in(-.95,.95) for y,z in((3.4,-6.2),(3.4,-3.4),(4.32,-6.35),(4.2,-5.0),(3.7,-3.5))]),c); r.add(box(-.80,.80,3.66,4.2,-6.42,-6.22),K); r.add(box(-.80,.80,3.66,4.2,-6.36,-6.34),RED)
    for k in(-1,1):
        skin=(T.translate((k*.02,0,0))-T.translate((k*-.04,0,0)))
        for z0,z1 in((-8.6,-5.9),(-5.9,-2),(-2,2.2),(2.2,5.3),(5.3,7.9)): # in pieces, long thin ones do not come through whole
            q=box(-9,9,0,9,z0,z1); r.add(skin^prism_x([(-8.6,2.35),(7.9,2.62),(7.9,2.50),(-8.6,2.12)],*sorted((k*2.6,k*4)))^q,WHITE); r.add(skin^prism_x([(-8.6,2.0),(7.9,2.40),(7.9,2.32),(-8.6,1.88)],*sorted((k*2.6,k*4)))^q,rgb(250,190,60))
        r.add(box(*sorted((k*1.95,k*3.05)),2.1,2.72,-8.98,-8.6,.06),LAMP); r.add(box(*sorted((k*2.6,k*3.25)),2.05,3.2,8.38,8.66,.05),RED); r.add(box(*sorted((k*3.42,k*3.52)),2.9,3.02,1.0,1.55),CHROME); r.add(rod((k*3.1,3.6,-2.0),(k*3.5,3.72,-1.95),.05,5),CHROME); r.add(box(*sorted((k*3.4,k*3.95)),3.58,3.98,-2.1,-1.9,.05),c*.9)
        r.add(rod((k*.7,.75,7.6),(k*.7,1.0,10.2),.07,6),STEEL); r.add(disc(k*.7-.12,k*.7+.12,.42,10.2,.42,12),K); r.add(rod((k*.7,1.0,10.2),(k*.7,.42,10.2),.06,5),STEEL)
    r.add(rod((-.7,.9,9.6),(.7,.9,9.6),.06,6),STEEL); r.add(box(-1.75,1.75,2.0,2.8,-8.96,-8.6,.05),K); r.add(box(-3.3,3.3,1.1,1.5,-9.15,-8.7,.1),c*.85); r.add(box(-1.4,1.4,2.2,2.9,8.45,8.64),c*.8); r.add(box(-.6,.6,1.3,1.7,8.5,8.7),WHITE)
    steering(r,-1.25,3.3,-1.15,r=.5); seat(r,-1.25,1.15,.35,K); seat(r,1.25,1.15,.35,K); r.add(box(-2.6,2.6,2.7,3.4,-2.3,-1.5,.1),K)
    return [b,r,g]+wheels('Consentida',zf,zr,3.05,2.4,(rf,.6,'estrella',dict(hub=K)),(rr,2.0,'estrella',dict(hub=K)))

def toy():
    """El Caprichito: the newest and dearest one, still with the bow of the present on its roof"""
    b,r,g=Solid('Pintura',True,smooth=40),Solid('Resto',smooth=36),Solid('Vidrio',smooth=40); c=rgb(240,240,244); K=rgb(20,20,23); B=rgb(206,20,40)
    zf,zr,rf,rr=-5.1,4.7,1.28,1.38
    T=tub(-8.2,7.5,bot=Line(-8.2,.75,-7.4,.52,6.2,.52,7.5,1.0),top=Line(-8.2,1.62,-7.2,2.34,-5.1,3.02,-2.8,2.98,0,3.02,2.5,3.18,4.7,3.36,6.6,3.28,7.5,3.12),wide=Line(-8.2,2.9,-7,3.45,-5.1,3.72,-2.5,3.42,.5,3.44,4.7,3.92,6.5,3.72,7.5,3.3),low=Line(-8.2,2.9,-5,3.5,0,3.4,4.7,3.6,7.5,3.0),mid=.52,inn=Line(-8.2,.35,-5.1,.62,0,.35,4.7,.72,7.5,.4),r=Line(-8.2,.3,-5.1,.52,0,.36,4.7,.55,7.5,.35),crown=Line(-8.2,.04,-7.2,-.10,-5.1,-.34,-3.4,-.06,0,.06,4.7,-.06,7.5,.05),n=26,edge=((0,.34),(.2,.14)))
    zs=[-3.9,-3.7,-2.8,-1.6,-1.0,-.4,.3,1.0,1.8,2.8,3.8,4.8,5.6,6.1]
    roof=Line(-3.9,2.62,-3.7,2.80,-1.3,4.10,-.3,4.30,.6,4.32,1.8,4.16,3.8,3.66,5.6,3.24,6.1,3.1)
    shape=dict(top=roof,belt=2.84,wbelt=Line(-3.9,2.65,-1,3.0,1.5,2.95,6.1,2.0),wroof=Line(-3.9,1.9,0,2.15,2,2.05,6.1,1.5),r=.40,crown=.10); C,I=cabin(zs,**shape),cabin(zs,**shape,d=.13); M1,M2=cabin(zs,**shape,d=.05),cabin(zs,**shape,d=.1)
    sidew=prism_x([(-2.6,3.02),(-1.0,3.92),(.9,4.02),(1.9,3.72),(1.5,3.08)],0,4); front=prism_z([(-2.5,2.98),(2.5,2.98),(1.9,4.08),(-1.9,4.08)],-4.5,-.9); back=prism_z([(-1.7,3.52),(1.7,3.52),(1.55,4.04),(-1.55,4.04)],1.9,5.0); holes=sym(sidew)+front+back
    for z,q in((zf,rf),(zr,rr)): T=T-sym(disc(2.4,4.6,q,z,q+.18,26))
    scoop=sym(hull(*[(x,y,z) for x,y,z in((3.0,1.3,1.3),(4.2,1.3,1.3),(3.0,2.75,1.9),(4.2,2.75,1.9),(3.1,1.45,3.1),(3.1,2.6,3.1),(3.0,1.5,3.1))])); pit=inside(r,2.5,-2.5,1.9,.85,3.9)
    b.add(((T+(C-I-holes))-pit)-scoop,c); g.add((M1-M2)^(front+back),GLASS); r.add(sym(box(2.7,3.06,1.32,2.74,1.3,3.1)),K); r.add(box(-2.3,2.3,.5,1.7,-6.9,6.6,.1),K)
    body=T+C; seam(r,body,frame_x([(-2.9,.95),(-2.9,2.9),(-1.1,4.0),(1.05,4.1),(1.45,2.9),(1.1,1.2),(.6,.95)],.05,2.2,4.4)-box(0,5,3.0,6,-5,5))
    # lamps: thin lines of light; a wide mouth; the light that goes all the way across the tail
    eye=sym(prism_z([(1.35,1.9),(1.55,2.35),(3.2,2.95),(3.45,2.9),(3.3,2.45),(2.4,2.1)],-8.0,-5.9)); r.add((T.translate((0,.012,-.02))-T.translate((0,-.05,.06)))^eye,K)
    for k in(-1,1):
        r.add(hull(*[(k*x,y,z) for x,y,z in((1.55,2.02,-7.75),(3.20,2.52,-6.62),(1.55,2.16,-7.62),(3.24,2.72,-6.42),(1.55,1.9,-7.2),(3.05,2.4,-6.2))]),LAMP); r.add(hull(*[(k*x,y,z) for x in(1.7,2.95) for y,z in((.75,-8.0),(1.45,-7.95),(.75,-7.2),(1.45,-7.2))]),K)
        r.add(rod((k*.85,1.1,6.4),(k*.85,1.12,7.95),.34,16)-rod((k*.85,1.12,7.5),(k*.85,1.13,8.1),.26,16),CHROME); r.add(rod((k*.85,1.12,7.4),(k*.85,1.12,7.52),.27,12),K)
        r.add(rod((k*2.85,2.95,-2.3),(k*3.45,3.2,-2.2),.06,6),K); r.add(hull(*[(k*x,y,z) for x in(3.3,4.0) for y,z in((3.08,-2.4),(3.38,-2.3),(3.1,-2.0),(3.34,-2.05))]),K)
        r.add(hull(*[(k*x,y,z) for x in(2.2,2.34) for y,z in((3.1,5.9),(3.1,6.9),(3.95,6.6),(3.95,7.3))]),K)
    r.add(hull(*[(x,y,z) for x in(-3.5,3.5) for y,z in((3.9,6.5),(3.9,7.5),(4.05,6.6),(4.18,7.55))]),K); r.add(box(-1.5,1.5,.7,1.35,-8.35,-7.4,.1),K); r.add(box(-3.3,3.3,.45,.62,-8.55,-6.8,.05),K); r.add(box(-3.1,3.1,2.55,2.75,7.1,7.62,.04),RED); r.add(box(-2.75,2.75,.6,1.9,6.6,7.62,.1),K)
    for i in range(5): r.add(box(-1.9+.95*i-.05,-1.9+.95*i+.05,.5,1.25,6.9,7.85),K)
    r.add(((C.translate((0,.02,0))-C.translate((0,-.05,0)))^box(-2.6,2.6,4.0,4.6,-1.25,1.75))-holes,K)
    # the bow
    L=sym(hull(*[(x,y,z) for x,y,z in((.1,4.42,-.35),(.1,4.42,.35),(1.5,4.45,-.85),(1.5,4.45,.85),(1.5,5.3,-.75),(1.5,5.3,.75),(.1,4.85,-.25),(.1,4.85,.25),(1.9,4.9,-.5),(1.9,4.9,.5))])); r.add(L-sym(hull(*[(x,y,z) for x,y,z in((.5,4.62,-2),(.5,4.62,2),(1.6,4.60,-2),(1.6,4.60,2),(1.6,5.12,-2),(1.6,5.12,2))])),B); r.add(box(-.32,.32,4.38,4.98,-.36,.36,.1),B*.85)
    for k in(-1,1): r.add(((C.translate((0,.035,0))-C.translate((0,-.02,0)))^hull(*[(k*x,y,z) for y in(2.9,4.7) for x,z in((.05,.05),(.3,-.25),(2.4,1.5),(2.7,1.0))])),B)
    steering(r,-1.15,2.55,-1.55,r=.48); seat(r,-1.2,.72,.2,B,.75,1.55); seat(r,1.2,.72,.2,B,.75,1.55); r.add(box(-2.5,2.5,2.0,2.7,-2.5,-1.7,.1),K)
    return [b,r,g]+wheels('Caprichito',zf,zr,3.05,3.05,(rf,1.05,'finos',dict(rim=rgb(60,60,66),hub=B)),(rr,1.3,'finos',dict(rim=rgb(60,60,66),hub=B)))

def dragster():
    """the star: a rail of tubes 26 long, the engine behind the driver, tires as high as a child and a wing above them"""
    b,r,g=Solid('Pintura',True,smooth=40),Solid('Resto',smooth=36),Solid('Vidrio',smooth=40); c=rgb(20,150,110); K=rgb(22,22,25); P=rgb(226,34,120)
    zf,zr,rf,rr=-15.2,5.6,.95,2.15
    N=tub(-17.6,-.6,bot=Line(-17.6,.75,-16,.55,-5,.5,-.6,.5),top=Line(-17.6,.95,-15,1.25,-9,1.75,-5.2,2.25,-3.2,2.55,-.6,2.55),wide=Line(-17.6,.35,-15,.55,-9,.85,-5,1.28,-2.5,1.42,-.6,1.42),low=Line(-17.6,.3,-15,.5,-5,1.15,-.6,1.3),mid=.5,inn=Line(-17.6,.1,-5,.28,-.6,.3),r=Line(-17.6,.1,-9,.3,-.6,.4),crown=Line(-17.6,.05,-9,.14,-3,.18,-.6,.1),n=20,edge=((0,.16),(.2,.05)))
    hole=box(-1.02,1.02,1.1,3.4,-4.0,-.9,.1); b.add(N-hole,c); r.add((hole-hole.scale((.96,.98,.98)).translate((0,.06,-.03)))-box(-3,3,2.3,5,-6,0),K)
    shield=eggs(0,2.5,-3.9,1.0,.72,.9,18)-eggs(0,2.45,-3.85,.94,.66,.84,18); g.add(shield^box(-2,2,2.6,4,-6,-3.75),GLASS)
    # stripe on the nose in the second color, tubes of the frame, cage over the head
    r.add((N.translate((0,.02,0))-N.translate((0,-.05,0)))^box(-.42,.42,0,4,-17.7,-4.6),P)
    for k in(-1,1):
        r.add((N.translate((k*.02,0,0))-N.translate((k*-.04,0,0)))^prism_x([(-16.5,.7),(-4.6,1.2),(-1.2,1.9),(-1.2,1.3),(-4.6,.85)],*sorted((k*.3,k*3))),P)
        for a,z in(((1.25,2.5,-3.6),(1.15,4.5,-2.1)),((1.15,4.5,-2.1),(1.15,4.5,-1.2)),((1.15,4.5,-1.2),(1.3,2.4,-.5)),((1.3,2.4,-.5),(1.25,1.0,6.6)),((1.3,.7,-.7),(1.2,.7,6.9)),((1.15,4.5,-1.2),(1.1,2.6,2.3)),((1.3,.7,1.8),(1.25,2.05,1.6))): r.add(rod((k*a[0],a[1],a[2]),(k*z[0],z[1],z[2]),.085,6),K)
    for y,z in((4.5,-2.1),(4.5,-1.2),(2.4,-.5)): r.add(rod((-1.2,y,z),(1.2,y,z),.085,6),K)
    # engine: block, heads, blower, scoop, pipes that point up
    r.add(box(-.95,.95,.7,2.1,.6,4.2,.1),rgb(70,72,76)); r.add(sym(hull(*[(x,y,z) for z in(.8,4.0) for x,y in((.55,2.0),(1.25,1.6),(1.5,2.15),(.85,2.55))])),STEEL); r.add(box(-.7,.7,2.2,3.35,1.0,3.8,.12),CHROME)
    for i in range(7): r.add(box(-.74,.74,2.32+i*.14,2.37+i*.14,.96,3.84),STEEL)
    r.add(hull(*[(x,y,z) for x in(-.95,.95) for y,z in((3.35,1.2),(3.35,3.5),(4.35,.7),(4.2,3.3))]),c); r.add(box(-.8,.8,3.62,4.2,.72,.95),K); r.add(disc(-.72,-.30,0,0,.55,14).rotate((0,90,0)).translate((0,2.8,.3)),K)
    for k in(-1,1):
        for i in range(4): z=1.1+i*.8; r.add(rod((k*1.3,1.75,z),(k*1.95,1.9,z+.25),.19,8),CHROME); r.add(rod((k*1.95,1.9,z+.25),(k*2.35,3.15,z+.85),.19,8,.22),CHROME)
    # back axle, wing, wheelie bar with its two little wheels, the bag of the parachute
    r.add(box(-.55,.55,1.55,2.75,4.9,6.3,.15),rgb(70,72,76)); r.add(rod((-3.2,rr,zr),(3.2,rr,zr),.3,10),STEEL)
    for k in(-1,1):
        r.add(rod((k*.9,2.4,5.0),(k*1.3,7.3,7.0),.09,6),K); r.add(rod((k*.9,2.5,6.4),(k*1.3,7.3,7.7),.09,6),K); r.add(hull(*[(k*x,y,z) for x in(2.95,3.05) for y,z in((7.0,6.1),(7.0,8.3),(8.35,6.4),(8.35,8.5))]),P)
        r.add(rod((k*.45,1.2,6.4),(k*.45,.75,11.6),.08,6),STEEL); r.add(rod((k*.45,2.3,6.2),(k*.45,.85,11.4),.07,6),STEEL); r.add(disc(k*.45-.14,k*.45+.14,.4,11.6,.4,12),K)
        r.add(rod((k*.4,1.0,zf),(k*1.55,rf,zf),.07,6),STEEL); r.add(rod((k*.4,1.1,zf+.7),(k*1.5,rf,zf),.06,6),STEEL)
    r.add(rod((-.45,.9,10.4),(.45,.9,10.4),.06,6),STEEL)
    r.add(hull(*[(x,y,z) for x in(-3.0,3.0) for y,z in((7.25,6.2),(7.05,6.9),(7.2,7.3),(7.95,8.3),(7.85,8.35))]),c); r.add(rod((-.55,2.3,6.6),(-.55,2.35,7.7),.36,12),rgb(250,180,30)); r.add(rod((.55,2.3,6.6),(.55,2.35,7.7),.36,12),rgb(250,180,30))
    steering(r,0,2.5,-3.35,r=.42); r.add(box(-.8,.8,1.15,1.5,-2.7,-1.1,.1),K); r.add(hull(*[(x,y,z) for x in(-.85,.85) for y,z in((1.3,-1.3),(1.3,-.95),(3.9,-1.15),(3.9,-.85))]),K)
    return [b,r,g]+wheels('Dragster',zf,zr,1.6,2.75,(rf,.35,'finos',dict(hub=K,n=20)),(rr,2.3,'disco',dict(rim=rgb(200,202,208),hub=K,n=26)))

CARS=dict(Pulga=bug,Cafetera=taxi,Bala=hatch,Consentida=dragtruck,Caprichito=toy,Alacran=coupe,Dragster=dragster)
def cars(): return {k:f() for k,f in CARS.items()}
def placed(name,S,x=0,turn=0):
    """the pieces of a car with its four wheels in place, for a picture"""
    w=WHEELS[name]; out=[]
    for s in S:
        if s.name=='Ruedas': continue
        if s.name.startswith('Rueda'):
            f=s.name=='Rueda_F'; z,rad,X=(w['zf'],w['rf'],w['xf']) if f else (w['zr'],w['rr'],w['xr'])
            out+=[(s,(x+X,rad,z),0),(s,(x-X,rad,z),180)]
        else: out.append((s,(x,0,0),0))
    return out
if __name__=='__main__':
    want=sys.argv[2:] or list(CARS); at=[]; cams=[]; x=0
    for n in want:
        S=CARS[n](); print('%-10s'%n,[(q.name,len(q.bodies),q.tris()) for q in S],'all',sum(q.tris()*(0 if q.name=='Ruedas' else 2 if q.name.startswith('Rueda') else 1) for q in S),'standing',sum(q.tris() for q in S if not q.name.startswith('Rueda_')),measure([q for q in S if not q.name.startswith('Rueda')]))
        at+=placed(n,S,x); d=25 if n!='Dragster' else 42
        cams+=[(-145,14,d,x,2.3,0,34),(35,16,d,x,2.3,0,34),(-90,4,d,x,2.3,0,34),(180,6,d,x,2.3,0,30)]; x+=70
    draw(at,sys.argv[1],cams,size=(760,430),cols=2,scale=1)
