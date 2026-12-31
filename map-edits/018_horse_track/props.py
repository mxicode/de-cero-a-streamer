"""The things that stand around at the track: pickups, horse trailer, tractor, water truck, ambulance, light tower, chairs ...
   things() -> { name: [Solid, ...] }.  props.py <picture.png> [names] draws them."""
import sys, numpy as np
from forge import *
CHROME,GLASS,TIRE,DARK,LAMP,RED,AMBER=rgb(206,208,214),rgb(34,42,50),rgb(26,26,28),rgb(30,30,33),rgb(250,246,226),rgb(176,22,24),rgb(236,130,30)
WHITE=rgb(240,240,236)

def pickup():
    """an old square one, tailgate down"""
    b,r=Solid('Pintura',True),Solid('Resto'); W=3.6; c=rgb(168,38,34); zf,zr,R=-5.7,5.5,1.38
    # front and cab up to the belt line, cut out for the wheel
    b.add(side([(-9.0,1.75),(zf-1.75,1.6)]+arch(zf,1.42,1.72,175,5)+[(zf+1.75,1.45),(2.75,1.45),(2.75,4.35),(-2.7,4.35),(-8.9,4.15),(-9.1,3.9)],-W,W),c)
    b.add(slab([(-W+.25,4.3,-2.9),(W-.25,4.3,-2.9),(-W+.25,4.1,-8.8),(W-.25,4.1,-8.8)],[(-W+.7,4.52,-3.1),(W-.7,4.52,-3.1),(-W+.7,4.34,-8.6),(W-.7,4.34,-8.6)]),c)  # hood
    # bed: two walls, front wall, tailgate that hangs open
    wall=[(2.95,1.5),(zr-1.75,1.5)]+arch(zr,1.42,1.72,175,5)+[(zr+1.75,1.5),(9.45,1.7),(9.45,4.45),(2.95,4.45)]
    for k in(-1,1): b.add(side(wall,*sorted((k*W,k*(W-.32)))),c)
    b.add(box(-W+.3,W-.3,2.4,4.45,2.95,3.2),c); b.add(box(-W+.36,W-.36,2.34,2.62,9.5,11.35,.05),c)
    for k in(-1,1): b.add(box(*sorted((k*(W+.03),k*(W-.42))),4.38,4.56,2.95,9.5,.04),c)          # rails of the bed
    # cab: roof and posts
    roof=lambda y,i:[(-W+.75+i,y,-1.25+i),(W-.75-i,y,-1.25+i),(-W+.75+i,y,2.45-i),(W-.75-i,y,2.45-i)]
    b.add(slab(roof(6.42,-.05),roof(6.72,.12)),c)
    for k in(-1,1):
        p=lambda x,y,z:(k*x,y,z)
        b.add(hull(p(W-.05,4.3,-2.72),p(W-.4,4.3,-2.72),p(W-.05,4.3,-2.4),p(W-.4,4.3,-2.4),p(W-.72,6.45,-1.28),p(W-1.0,6.45,-1.28),p(W-.72,6.45,-1.0),p(W-1.0,6.45,-1.0)),c)
        b.add(hull(p(W-.05,4.3,2.1),p(W-.4,4.3,2.1),p(W-.05,4.3,2.72),p(W-.4,4.3,2.72),p(W-.72,6.45,1.95),p(W-1.0,6.45,1.95),p(W-.72,6.45,2.42),p(W-1.0,6.45,2.42)),c)
    # the rest
    r.add(slab([(-W+.12,4.3,-2.66),(W-.12,4.3,-2.66),(-W+.12,4.3,2.66),(W-.12,4.3,2.66)],[(-W+.8,6.5,-1.2),(W-.8,6.5,-1.2),(-W+.8,6.5,2.38),(W-.8,6.5,2.38)]),GLASS)
    r.add(box(-W+.45,W-.45,1.15,3.2,-8.4,9.2),DARK)                                              # frame, wheel houses
    r.add(box(-W+.3,W-.3,2.5,2.72,3.1,9.5),rgb(66,60,54))                                        # floor of the bed
    for k in(-1,1): r.add(box(*sorted((k*(W-.3),k*(W-1.25))),2.6,3.55,zr-1.7,zr+1.7,.1),rgb(66,60,54))
    r.add(box(-W-.05,W+.05,1.75,2.35,-9.55,-9.0,.08),CHROME); r.add(box(-W-.02,W+.02,1.45,1.95,9.45,9.95,.08),CHROME)   # bumpers
    r.add(box(-2.35,2.35,2.6,3.9,-9.2,-8.9),rgb(52,54,58)); 
    for y in(2.75,3.2,3.65): r.add(box(-2.3,2.3,y,y+.14,-9.27,-9.1),CHROME)
    for k in(-1,1):
        r.add(box(*sorted((k*2.5,k*3.45)),2.95,3.8,-9.24,-8.9,.05),LAMP); r.add(box(*sorted((k*2.5,k*3.45)),2.55,2.82,-9.22,-8.9),AMBER)
        r.add(box(*sorted((k*(W-.36),k*(W+.02))),2.5,3.9,9.4,9.56),RED)
        r.add(box(*sorted((k*(W-.05),k*(W+.04))),2.72,2.98,-8.6,-7.5),WHITE); r.add(box(*sorted((k*(W-.05),k*(W+.04))),2.72,2.98,-3.9,3.7),WHITE); r.add(box(*sorted((k*(W-.05),k*(W+.04))),2.72,2.98,7.4,9.3),WHITE)   # stripe
        r.add(box(*sorted((k*(W+.02),k*(W+.1))),3.55,3.68,1.4,2.1),CHROME)                          # door handle
        r.add(rod((k*(W-.1),4.5,-2.1),(k*(W+.55),4.75,-2.0),.06,6),CHROME); r.add(box(*sorted((k*(W+.35),k*(W+1.0))),4.55,5.35,-2.1,-1.95,.04),CHROME)
        for z in(zf,zr): wheel(r,k*(W-.12),R,z,R,1.05,CHROME)
    return [b,r]

def mamalona():
    """a new one: four doors, lifted, big wheels"""
    b,r=Solid('Pintura',True),Solid('Resto'); W=3.95; c=rgb(28,28,32); zf,zr,R=-6.1,5.9,1.85; B=2.35
    b.add(side([(-9.6,B+.35),(zf-2.05,B+.1)]+arch(zf,2.05,2.1,172,8)+[(zf+2.05,B),(3.45,B),(3.45,5.75),(-3.0,5.75),(-9.3,5.45),(-9.75,4.9)],-W,W),c)
    b.add(slab([(-W+.2,5.7,-3.1),(W-.2,5.7,-3.1),(-W+.3,5.35,-9.3),(W-.3,5.35,-9.3)],[(-W+.95,6.05,-3.4),(W-.95,6.05,-3.4),(-W+1.0,5.72,-8.9),(W-1.0,5.72,-8.9)]),c)
    wall=[(3.6,B),(zr-2.05,B)]+arch(zr,2.05,2.1,172,8)+[(zr+2.05,B),(9.5,B+.2),(9.5,5.85),(3.6,5.85)]
    for k in(-1,1): b.add(side(wall,*sorted((k*W,k*(W-.35)))),c)
    b.add(box(-W+.3,W-.3,3.3,5.85,3.6,3.9),c); b.add(box(-W+.4,W-.4,3.28,3.6,9.55,11.6,.05),c)
    roof=lambda y,i:[(-W+.85+i,y,-1.2+i),(W-.85-i,y,-1.2+i),(-W+.85+i,y,3.1-i),(W-.85-i,y,3.1-i)]
    b.add(slab(roof(7.85,-.05),roof(8.2,.2)),c)
    for k in(-1,1):
        p=lambda x,y,z:(k*x,y,z)
        for z0,z1,t0,t1 in((-3.1,-2.7,-1.25,-.95),(.35,.7,.35,.7),(2.6,3.4,2.45,3.05)):
            b.add(hull(p(W-.05,5.7,z0),p(W-.4,5.7,z0),p(W-.05,5.7,z1),p(W-.4,5.7,z1),p(W-.82,7.9,t0),p(W-1.1,7.9,t0),p(W-.82,7.9,t1),p(W-1.1,7.9,t1)),c)
        for z in(zf,zr): # flared fenders
            o,i=arch(z,2.05,2.38,170,10,9),arch(z,2.05,2.08,170,10,9)
            for a in range(8): b.add(hull(*[(k*x,y,zz) for x in(W-.1,W+.28) for zz,y in(o[a],o[a+1],i[a],i[a+1])]),rgb(20,20,22))
    r.add(slab([(-W+.12,5.7,-3.05),(W-.12,5.7,-3.05),(-W+.12,5.7,3.35),(W-.12,5.7,3.35)],[(-W+.92,7.95,-1.15),(W-.92,7.95,-1.15),(-W+.92,7.95,3.0),(W-.92,7.95,3.0)]),GLASS)
    r.add(box(-W+.5,W-.5,1.7,4.2,-9.0,9.2),DARK); r.add(box(-W+.32,W-.32,3.4,3.62,3.8,9.5),rgb(40,40,42))
    for k in(-1,1): r.add(box(*sorted((k*(W-.3),k*(W-1.3))),3.5,4.5,zr-2.0,zr+2.0,.1),rgb(40,40,42))
    r.add(box(-W-.05,W+.05,B+.1,3.4,-10.1,-9.5,.12),rgb(38,38,42)); r.add(box(-1.8,1.8,2.1,2.7,-10.25,-9.9,.05),CHROME); r.add(box(-W,W,B-.1,B+.6,9.45,10.0,.1),rgb(38,38,42))
    r.add(box(-2.6,2.6,3.45,5.2,-9.82,-9.5,.05),rgb(24,24,27))
    for y in(3.7,4.1,4.5,4.9): r.add(box(-2.45,2.45,y,y+.16,-9.92,-9.7),CHROME)
    for k in(-1,1):
        r.add(box(*sorted((k*2.7,k*3.85)),4.2,5.1,-9.78,-9.4,.06),LAMP); r.add(box(*sorted((k*(W-.4),k*(W+.03))),3.7,5.5,9.42,9.6),RED)
        r.add(box(*sorted((k*(W-.1),k*(W+.4))),1.85,2.05,-3.4,3.2,.05),rgb(38,38,42))                  # steps
        r.add(rod((k*(W-.1),5.9,-2.4),(k*(W+.6),6.1,-2.3),.08,6),DARK); r.add(box(*sorted((k*(W+.35),k*(W+1.15))),5.85,6.85,-2.45,-2.2,.06),DARK)
        for z in(-.6,2.3): r.add(box(*sorted((k*(W+.02),k*(W+.1))),4.7,4.86,z,z+.7),CHROME)
        for z in(zf,zr): wheel(r,k*(W+.18),R,z,R,1.45,rgb(48,48,52),hub=CHROME,deep=.6)
    r.add(box(-2.2,2.2,8.2,8.5,-1.0,-.7,.05),DARK); 
    for i in range(6): r.add(box(-2.05+i*.7,-1.5+i*.7,8.24,8.46,-1.06,-.95),LAMP)
    return [b,r]

def trailer():
    """for two horses, round in front, open behind"""
    b,r=Solid('Pintura',True),Solid('Resto'); W=3.3; c=WHITE
    plan=lambda w,z0:[(-w,z0+1.6),(-w*.55,z0),(w*.55,z0),(w,z0+1.6)]
    def skin(y0,y1,w,z0,z1,col,s): s.add(slab([(x,y0,z) for x,z in plan(w,z0)]+[(-w,y0,z1),(w,y0,z1)],[(x,y1,z) for x,z in plan(w,z0)]+[(-w,y1,z1),(w,y1,z1)]),col)
    skin(1.6,2.2,W,-6.5,6.0,c,b)                                                                  # floor pan
    for k in(-1,1):
        b.add(box(*sorted((k*W,k*(W-.18))),2.1,5.0,-4.9,6.0),c); b.add(box(*sorted((k*W,k*(W-.18))),6.5,8.6,-4.9,6.0),c)
        for z in(-4.9,-1.4,2.1,5.55): b.add(box(*sorted((k*(W+.02),k*(W-.2))),4.9,6.6,z,z+.45),c)
        b.add(hull(*[(k*x,y,z) for y in(2.1,8.6) for x,z in((W,-4.9),(W-.2,-4.9),(W*.55,-6.5),(W*.55-.2,-6.4))]),c)
        b.add(box(*sorted((k*(W+.02),k*(W-.24))),1.7,8.7,5.75,6.15),c)
    b.add(box(-W*.56,W*.56,2.1,8.6,-6.5,-6.3),c); skin(8.55,8.95,W+.06,-6.6,6.2,c,b)
    r.add(box(-W+.2,W-.2,2.2,2.32,-6.0,5.9),rgb(120,92,58)); r.add(box(-.1,.1,2.3,6.0,-5.4,5.6),rgb(90,92,96)); r.add(box(-W+.4,W-.4,1.2,1.7,-5.8,5.8),DARK)
    for k in(-1,1):
        r.add(box(*sorted((k*(W+.04),k*(W-.05))),3.1,3.7,-4.8,5.7),rgb(170,30,30)); r.add(box(*sorted((k*(W+.04),k*(W-.05))),3.8,3.95,-4.8,5.7),rgb(30,90,50))
        r.add(rod((k*W*.5,1.5,-6.2),(0,1.45,-9.6),.17,6),DARK); r.add(box(*sorted((k*(W-.05),k*(W+.9))),2.65,2.85,-1.3,3.7,.05),DARK)
        r.add(box(*sorted((k*(W-.4),k*(W-.02))),2.6,3.0,6.1,6.24),RED)
        for z in(0,2.5): wheel(r,k*(W+.82),1.05,z,1.05,.75,WHITE,n=16)
    r.add(rod((0,.1,-8.4),(0,1.6,-8.4),.12,6),DARK); r.add(box(-.35,.35,1.3,1.75,-9.9,-9.3,.08),DARK)
    r.add(hull(*[(x,y,z) for x in(-W+.15,W-.15) for y,z in((2.0,6.1),(2.25,6.15),(.02,10.3),(.2,10.5))]),rgb(120,92,58))   # ramp
    return [b,r]

def tractor():
    """with the harrow that rakes the dirt"""
    b,r=Solid('Pintura',True),Solid('Resto'); c=rgb(30,120,56)
    b.add(slab([(-1.25,3.0,-6.4),(1.25,3.0,-6.4),(-1.25,3.0,-1.4),(1.25,3.0,-1.4)],[(-1.05,4.9,-6.2),(1.05,4.9,-6.2),(-1.15,5.1,-1.4),(1.15,5.1,-1.4)]),c)
    for k in(-1,1):
        o=arch(2.0,2.6,2.95,160,20,8); i=arch(2.0,2.6,2.7,160,20,8)
        for a in range(7): b.add(hull(*[(k*x,y,z) for x in(1.5,3.35) for z,y in(o[a],o[a+1],i[a],i[a+1])]),c)
    r.add(box(-.8,.8,2.0,3.2,-6.2,3.0),DARK); r.add(box(-1.1,1.1,3.1,4.7,-6.52,-6.35),rgb(40,42,40)); 
    for k in(-1,1): r.add(box(*sorted((k*.4,k*.95)),4.0,4.5,-6.62,-6.4,.05),LAMP)
    r.add(box(-1.5,1.5,2.2,2.6,-1.4,2.6),DARK); r.add(box(-.9,.9,3.2,3.6,1.3,2.9,.08),rgb(236,200,40)); r.add(box(-.9,.9,3.5,4.9,2.7,3.0,.08),rgb(236,200,40))
    r.add(rod((0,4.6,-1.2),(0,5.2,-.3),.08,6),DARK); r.add(rod((-.62,5.2,-.32),(.62,5.2,-.32),.07,6),DARK); r.add(rod((0,4.8,-.05),(0,5.6,-.6),.07,6),DARK)
    r.add(rod((.7,4.8,-3.4),(.7,7.0,-3.4),.13,8),rgb(70,60,54))
    for k in(-1,1):
        wheel(r,k*3.3,2.6,2.0,2.6,1.5,rgb(236,200,40),n=22,hub=rgb(200,164,30)); wheel(r,k*2.1,1.35,-5.0,1.35,.75,rgb(236,200,40),n=16,hub=rgb(200,164,30))
        for x in(k*1.9,): r.add(rod((x,6.9,2.9),(x,3.3,2.9),.09,6),DARK)
    r.add(box(-2.2,2.2,6.85,7.05,-.4,3.3,.06),c)                                                      # sun roof
    r.add(rod((0,1.6,3.0),(0,1.2,6.0),.16,6),DARK); r.add(box(-4.6,4.6,.9,1.2,6.0,6.35),rgb(168,60,30)); r.add(box(-4.6,4.6,.9,1.2,7.7,8.05),rgb(168,60,30))
    for x in(-4.4,-1.5,1.5,4.4): r.add(box(x-.12,x+.12,.95,1.15,6.0,8.0),rgb(168,60,30))
    for i in range(10): r.add(rod((-4.4+i*.978,.95,6.15 if i%2 else 7.85),(-4.4+i*.978,.05,6.35 if i%2 else 8.05),.09,5),rgb(96,92,90))
    return [b,r]

def tanker():
    """the water truck that keeps the dust down"""
    b,r=Solid('Pintura',True),Solid('Resto'); W=3.8; c=rgb(224,120,28)
    b.add(side([(-10.2,2.0),(-9.6,1.9)]+arch(-7.6,1.6,1.95,165,15)+[(-5.6,1.9),(-3.6,1.9),(-3.6,8.1),(-4.4,8.4),(-9.2,8.4),(-10.3,5.0)],-W,W),c)
    r.add(slab([(-W+.3,5.2,-10.36),(W-.3,5.2,-10.36),(-W+.3,5.2,-10.0),(W-.3,5.2,-10.0)],[(-W+.45,7.8,-9.62),(W-.45,7.8,-9.62),(-W+.45,7.8,-9.2),(W-.45,7.8,-9.2)]),GLASS)
    for k in(-1,1): r.add(box(*sorted((k*(W-.1),k*(W+.03))),5.2,7.5,-8.7,-5.2,.05),GLASS); r.add(box(*sorted((k*2.4,k*3.5)),2.9,3.7,-10.45,-10.0,.05),LAMP)
    r.add(box(-W,W,1.7,2.4,-10.7,-10.1,.1),rgb(230,230,226)); r.add(box(-1.4,1.4,1.7,2.4,-10.0,10.2),DARK)
    p=[]
    for z in(-3.0,10.0):
        for i in range(16): t=2*np.pi*(i+.5)/16; p.append((3.6*np.cos(t),5.1+2.6*np.sin(t),z))
    r.add(M.hull_points(np.array(p,'f8')),rgb(222,226,230)); 
    for z in(-3.1,1.2,5.4,9.7):
        q=[(3.68*np.cos(2*np.pi*(i+.5)/16),5.1+2.68*np.sin(2*np.pi*(i+.5)/16),zz) for zz in(z,z+.4) for i in range(16)]; r.add(M.hull_points(np.array(q,'f8')),rgb(30,90,170))
    r.add(box(-.8,.8,7.5,8.1,2.8,4.4,.08),DARK); r.add(rod((-3.6,1.2,10.6),(3.6,1.2,10.6),.2,8),rgb(150,152,158)); r.add(rod((0,3.0,10.0),(0,1.2,10.6),.16,6),rgb(150,152,158))
    for k in(-1,1):
        wheel(r,k*(W-.1),1.6,-7.6,1.6,1.1,WHITE)
        for z in(5.0,8.3): wheel(r,k*(W-.1),1.6,z,1.6,1.9,WHITE)
        r.add(box(*sorted((k*1.4,k*(W-.2))),2.2,2.6,3.2,10.1),DARK)
    return [b,r]

def van():
    """the ambulance of the races"""
    b,r=Solid('Pintura',True),Solid('Resto'); W=3.6; c=WHITE
    b.add(side([(-9.0,1.7),(-7.9,1.5)]+arch(-6.0,1.35,1.65,170,10)+[(-4.2,1.4),(3.6,1.4)]+arch(5.4,1.35,1.65,170,10)+[(7.2,1.5),(8.8,1.6),(8.8,7.9),(8.4,8.2),(-3.4,8.2),(-6.3,4.9),(-8.8,4.4),(-9.1,3.4)],-W,W),c)
    r.add(slab([(-W+.35,5.0,-6.38),(W-.35,5.0,-6.38),(-W+.35,5.0,-6.0),(W-.35,5.0,-6.0)],[(-W+.55,7.7,-3.95),(W-.55,7.7,-3.95),(-W+.55,7.7,-3.6),(W-.55,7.7,-3.6)]),GLASS)
    for k in(-1,1):
        r.add(hull(*[(k*x,y,z) for x in(W-.1,W+.03) for y,z in((5.1,-5.8),(5.1,-2.4),(7.3,-2.4),(7.3,-3.9))]),GLASS)
        r.add(box(*sorted((k*(W-.1),k*(W+.03))),3.3,4.0,-8.4,8.7),rgb(206,30,32)); r.add(box(*sorted((k*(W-.1),k*(W+.03))),5.3,6.9,2.2,3.0),rgb(28,140,78)); r.add(box(*sorted((k*(W-.1),k*(W+.03))),5.7,6.5,1.4,3.8),rgb(28,140,78))
        r.add(box(*sorted((k*2.3,k*3.4)),3.4,4.1,-9.14,-8.8,.05),LAMP); r.add(box(*sorted((k*2.9,k*3.5)),2.6,4.4,8.7,8.92),RED); r.add(box(*sorted((k*.3,k*2.6)),5.0,7.2,8.7,8.86),GLASS)
        for z in(-6.0,5.4): wheel(r,k*(W-.1),1.35,z,1.35,1.0,rgb(190,192,198))
        r.add(box(*sorted((k*.5,k*1.9)),8.15,8.65,-2.8,-2.0,.08),rgb(214,24,28) if k<0 else rgb(30,70,200))
    r.add(box(-W+.4,W-.4,1.0,2.6,-8.6,8.6),DARK); r.add(box(-W,W,1.6,2.2,-9.35,-8.9,.08),rgb(60,60,64)); r.add(box(-W,W,1.4,1.9,8.7,9.2,.08),rgb(60,60,64)); r.add(box(-1.9,1.9,2.7,3.6,-9.2,-8.9),rgb(40,42,46))
    return [b,r]

def lamps():
    """portable light tower on a trailer, with its generator (the lamps themselves are neon parts: see south.luau)"""
    r=Solid('TorreLuz'); y=rgb(246,190,30); r.add(box(-1.9,1.9,1.3,3.9,-1.6,2.6,.12),y); r.add(box(-1.95,1.95,2.0,2.3,-1.65,2.65),DARK)
    for i in range(5): r.add(box(-1.4,1.4,2.55+i*.24,2.67+i*.24,2.6,2.72),DARK)
    r.add(box(-2.0,2.0,.95,1.35,-3.2,3.2),DARK); r.add(rod((0,1.1,-3.2),(0,1.0,-5.6),.14,6),DARK); r.add(rod((1.2,3.9,1.9),(1.2,5.0,1.9),.12,6),DARK)
    for k in(-1,1): wheel(r,k*2.45,.95,.6,.95,.5,WHITE,n=14); r.add(rod((k*1.9,1.2,-2.8),(k*3.6,.1,-3.4),.12,6),rgb(150,152,158)); r.add(rod((k*1.9,1.2,2.8),(k*3.6,.1,3.4),.12,6),rgb(150,152,158))
    for a,b,w in((3.0,11.0,.30),(10.6,18.6,.2)): r.add(box(-w,w,a,b,-2.3-w,-2.3+w),rgb(168,170,176))
    r.add(box(-3.2,3.2,18.5,18.8,-2.45,-2.15),rgb(168,170,176)); r.add(box(-3.2,3.2,16.4,16.7,-2.45,-2.15),rgb(168,170,176))
    for x in(-2.4,2.4):
        for h in(18.65,16.55): r.add(box(x-1.0,x+1.0,h-.65,h+.65,-3.0,-2.5,.1),DARK)
    return [r]

def chair():
    r=Solid('Silla',True); c=WHITE; r.add(box(-.85,.85,1.62,1.78,-.8,.8,.05),c); r.add(hull((-.85,1.7,.62),(.85,1.7,.62),(-.85,1.7,.8),(.85,1.7,.8),(-.72,3.55,1.05),(.72,3.55,1.05),(-.72,3.55,1.2),(.72,3.55,1.2)),c)
    for k in(-1,1):
        r.add(rod((k*.74,1.7,-.7),(k*.86,0,-.86),.11,5),c); r.add(rod((k*.74,1.7,.7),(k*.86,0,.98),.11,5),c); r.add(box(*sorted((k*.76,k*.98)),2.42,2.56,-.75,.95,.04),c); r.add(rod((k*.87,2.5,-.66),(k*.84,1.7,-.7),.09,5),c)
    return [r]
def table():
    r=Solid('Mesa',True); c=WHITE; r.add(box(-1.6,1.6,2.42,2.62,-1.6,1.6,.08),c)
    for i in(-1,1):
        for k in(-1,1): r.add(rod((i*1.3,2.5,k*1.3),(i*1.48,0,k*1.48),.13,5),c)
    return [r]
def drum():
    """an oil drum with a fire in it (the fire itself: camp.luau)"""
    r=Solid('Tambo'); c=rgb(92,52,34)
    r.add(rod((0,0,0),(0,3.1,0),1.05,16),c)
    for y in(.02,1.0,2.05,3.0): r.add(rod((0,y,0),(0,y+.13,0),1.13,16),rgb(74,42,30))
    r.add(rod((0,3.05,0),(0,3.22,0),.9,14),rgb(255,120,30))
    for a in range(4): t=a*1.7; r.add(rod((.5*np.cos(t),2.7,.5*np.sin(t)),(-.2*np.cos(t),4.0,-.25*np.sin(t)),.13,5),rgb(60,40,28))
    return [r]
def tires():
    r=Solid('Llantas')
    for i,(x,z) in enumerate(((0,0),(.12,-.08),(-.1,.1),(.05,.05))):
        r.add(rod((x,.02+i*.85,z),(x,.8+i*.85,z),1.4,16),TIRE if i%2 else rgb(38,38,41)); 
    r.add(rod((.05,3.36,.05),(.05,3.42,.05),.8,12),rgb(12,12,13)); return [r]
def cart():
    """elotes: corn on the cob and esquites from a cart"""
    r=Solid('Carrito'); y=rgb(250,196,36); r.add(box(-1.7,1.7,1.5,3.5,-1.1,1.1,.08),y); r.add(box(-1.85,1.85,3.45,3.65,-1.25,1.25,.05),rgb(200,204,210)); r.add(box(-1.72,1.72,2.2,2.5,-1.13,1.13),rgb(206,30,32))
    r.add(rod((-.8,3.6,0),(-.8,4.4,0),.62,14),rgb(186,190,196)); r.add(rod((-.8,4.38,0),(-.8,4.5,0),.66,14),rgb(150,154,160))
    for i in range(5): r.add(rod((.35+i*.28,3.65,-.5+.18*(i%2)),(.32+i*.28,4.55,-.42+.16*(i%2)),.15,7),rgb(250,206,70)); r.add(rod((.35+i*.28,3.3,-.5+.18*(i%2)),(.35+i*.28,3.7,-.5+.18*(i%2)),.05,5),rgb(196,160,100))
    for x in(-1.5,1.5):
        r.add(rod((x,3.6,1.0),(x,7.3,1.0),.07,6),rgb(230,230,230)); r.add(rod((x,3.6,-1.0),(x,7.3,-1.0),.07,6),rgb(230,230,230))
    for i in range(6): r.add(slab([(-2.1+i*.7,7.2,-1.6),(-1.4+i*.7,7.2,-1.6),(-2.1+i*.7,7.2,1.6),(-1.4+i*.7,7.2,1.6)],[(-2.1+i*.7,7.75,0),(-1.4+i*.7,7.75,0)]),rgb(206,30,32) if i%2 else rgb(250,250,246))
    for k in(-1,1): wheel(r,k*1.95,1.05,.2,1.05,.22,y,n=16)
    r.add(rod((-1.6,2.9,1.1),(-1.6,3.3,2.3),.07,6),DARK); r.add(rod((1.6,2.9,1.1),(1.6,3.3,2.3),.07,6),DARK); r.add(rod((-1.6,3.3,2.3),(1.6,3.3,2.3),.08,6),DARK); r.add(rod((0,1.5,-.9),(0,0,-.9),.1,6),DARK)
    return [r]
def cooler():
    r=Solid('Hielera',True); c=rgb(206,34,36); r.add(box(-1.1,1.1,0,1.25,-.65,.65,.06),c); r.add(box(-1.15,1.15,1.2,1.5,-.7,.7,.06),c); return [r]
def speaker():
    """two boxes on top of each other, for the back of a truck or the side of the stage"""
    r=Solid('Bocina'); r.add(box(-1.3,1.3,0,2.6,-1.1,1.1,.06),rgb(26,26,29)); r.add(box(-1.3,1.3,2.62,4.4,-1.0,1.0,.06),rgb(26,26,29))
    r.add(rod((0,1.3,-1.18),(0,1.3,-1.05),.98,18),rgb(60,60,65)); r.add(rod((0,1.3,-1.22),(0,1.3,-1.1),.42,12),rgb(18,18,20)); r.add(rod((-.55,3.5,-1.08),(-.55,3.5,-.95),.55,14),rgb(60,60,65)); r.add(box(.25,1.15,3.05,3.95,-1.08,-.95),rgb(48,48,52)); return [r]

THINGS=dict(Troca=pickup,Mamalona=mamalona,Remolque=trailer,Tractor=tractor,Pipa=tanker,Ambulancia=van,TorreLuz=lamps,Silla=chair,Mesa=table,Tambo=drum,Llantas=tires,Carrito=cart,Hielera=cooler,Bocina=speaker)
def things(): return {k:f() for k,f in THINGS.items()}
if __name__=='__main__':
    want=sys.argv[2:] or list(THINGS); at=[]; x=0
    cams=[]
    for n in want:
        s=THINGS[n](); print('%-10s'%n,[(q.name,len(q.bodies),q.tris()) for q in s])
        P=np.concatenate([b['P'] for q in s for b in q.bodies]); lo,hi=P.min(0),P.max(0); w=(hi-lo).max()
        for q in s: at.append((q,(x,0,0),0))
        c=(lo+hi)/2; cams+=[(-140,16,w*1.75,x+c[0],c[1],c[2],38),(38,20,w*1.75,x+c[0],c[1],c[2],38)]; x+=60
    draw(at,sys.argv[1],cams,size=(560,400),cols=4,scale=1)
