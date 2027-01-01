"""Car bodies: a closed skin lofted from the nose to the tail, hollowed out and cut with the solid shapes of `forge`.
   Coordinates in studs: x right, y up, z back (a car looks to -z), y = 0 is the road. Everything is the same left and right."""
import os, sys, numpy as np
HERE=os.path.dirname(os.path.abspath(__file__))
for d in('018_horse_track','017_horse'): sys.path.insert(0,os.path.join(HERE,'..',d))
from forge import *
from scipy.interpolate import PchipInterpolator
import forge
import clay, check_solid
def tidy(m):
    """a closed shape as meshes that Roblox's engine may take: cuts leave needles and folded triangles behind, which it does not. Nothing moves
       more than a hundredth. -> for each of its separate pieces up to seven ways to write it, the cleanest first: which one the engine takes
       only the engine knows, so assemble.luau tries them one after the other"""
    out=[]
    for c in m.decompose():
        if c.volume()<2e-5: continue
        ways=[]
        for tol in(.008,.012,.005,.016,.003,.022,.0015,.0,.03):
            q=c.simplify(tol) if tol else c
            if q.num_tri()<4: continue
            g=q.to_mesh(); P,F=weld(np.array(g.vert_properties)[:,:3].astype(float),np.array(g.tri_verts).astype(int)); bad=clay.flaws(P,F)
            if 0<bad<1000:
                try: P2,F2=clay.slivers(P,F); b2=clay.flaws(P2,F2); P,F,bad=(P2,F2,b2) if b2<bad else (P,F,bad)
                except Exception: pass
            if bad<1000: bad+=5*len(check_solid.crossings(P,F))
            ways.append((bad,P,F))
            if not bad and len(ways)>2: break
        ways.sort(key=lambda w:w[0]); out.append(ways[:7])
    return out
class Solid(forge.Solid):
    flawed=[]
    def add(o,m,color,at=(0,0,0),rot=None):
        if rot is not None: m=m.rotate(rot)
        if m.num_tri()<=36: return super().add(m,color,at)                                     # boxes and bars are fine as they are
        for w in tidy(m.translate(at)):
            bad,P,F=w[0]
            if bad: Solid.flawed.append((o.name,len(F),bad))
            o.bodies.append(dict(P=P,F=F,C=np.asarray(color,float),ways=[(p,f) for _,p,f in w[1:]]))
        return o
CHROME,GLASS,TIRE,DARK,LAMP,RED,AMBER=rgb(206,208,214),rgb(34,42,50),rgb(26,26,28),rgb(30,30,33),rgb(250,246,226),rgb(176,22,24),rgb(236,130,30)
WHITE,STEEL,SEAT=rgb(240,240,236),rgb(150,152,158),rgb(44,42,44)

def solid(P,F):
    m=mf.Manifold(mf.Mesh(vert_properties=np.asarray(P,'f4'),tri_verts=np.asarray(F,'u4')))
    assert m.status()==mf.Error.NoError,(m.status(),len(P),len(F))
    return m if m.volume()>0 else mf.Manifold(mf.Mesh(vert_properties=np.asarray(P,'f4'),tri_verts=np.asarray(F,'u4')[:,::-1]))
def loft(rings):
    """rings = [(z, [(x, y) ...])]: the right half of every section, from the middle below to the middle above (x = 0 at both ends)"""
    P=[]; F=[]; n=None
    for z,h in rings:
        h=[(float(x),float(y)) for x,y in h]; full=h+[(-x,y) for x,y in h[-2:0:-1]]; n=n or len(full); assert len(full)==n; P+=[(x,y,z) for x,y in full]
    for i in range(len(rings)-1):
        for j in range(n): k=(j+1)%n; a,b,c,d=i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j; F+=[(a,b,c),(a,c,d)]
    for i,s in((0,1),(len(rings)-1,-1)):
        q=np.array(P[i*n:(i+1)*n]); P.append(tuple(q.mean(0))); c=len(P)-1
        for j in range(n): k=(j+1)%n; F.append((c,i*n+k,i*n+j) if s>0 else (c,i*n+j,i*n+k))
    return solid(P,F)
class Line:
    """a number that changes along the car: Line(z, value, z, value ...), soft in between"""
    def __init__(o,*a): z,v=np.array(a[0::2],float),np.array(a[1::2],float); o.f=PchipInterpolator(z,v) if len(z)>1 else (lambda x:np.full_like(np.asarray(x,float),v[0])); o.a,o.b=z[0],z[-1]
    def __call__(o,z): return float(o.f(np.clip(z,o.a,o.b)))
def line(v): return v if isinstance(v,Line) else Line(0,v)
def tub(z0,z1,bot,top,wide,low,mid=.45,inn=.30,r=.42,crown=.14,n=22,extra=(),edge=((0,.30),(.16,.12)),d=0.):
    """the lower half: bot, top = heights of the floor and of the shoulder; wide = half width at its widest, `low` = at the floor;
       mid = how high up the widest place is (share); inn = how far the shoulder comes in; r = how round it is; crown = how much the middle
       of the hood is higher. edge = how the nose and the tail are rounded off: (distance from the end, how much smaller)"""
    bot,top,wide,low,mid,inn,r,crown=[line(v) for v in(bot,top,wide,low,mid,inn,r,crown)]
    zs=sorted(set(np.round(np.concatenate([np.linspace(z0+.5,z1-.5,n),[z0+a for a,_ in edge],[z1-a for a,_ in edge],list(extra)]),4))); out=[]
    for z in zs:
        b,t,w,l,m,i,q,c=[float(f(z)) for f in(bot,top,wide,low,mid,inn,r,crown)]; s=0.
        for a,k in edge:
            if z-z0<=a+1e-6 or z1-z<=a+1e-6: s=max(s,k)
        w-=s; l-=s; t-=s*.6+d; b+=s*.35+d; w-=d; l-=d; h=t-b
        y=b+h*m; e=w-i
        ring=[(0,b),(l-.16,b),(l,b+.14),(l+(w-l)*.72,b+(y-b)*.55),(w,y),(w-i*.18,y+(t-q-y)*.62),(w-i*.45,t-q)]
        for k in range(1,4): a=np.pi/2*k/4; ring.append((w-i*.45-(i*.55+q*.35)*(1-np.cos(a)),t-q+q*np.sin(a)))
        ring+=[(e-q*.35,t),(e*.55,t+c*.72),(0,t+c)]
        out.append((z,ring))
    return loft(out)
def cabin(zs,top,belt,wbelt,wroof,r=.34,crown=.12,d=0.,below=.5):
    """the upper half: top = the line of windshield, roof and rear window; wbelt, wroof = half widths at the belt line and where the roof
       begins; d = how much smaller (to hollow it out)"""
    top,belt,wbelt,wroof,r,crown=[line(v) for v in(top,belt,wbelt,wroof,r,crown)]; H=max(top(z)-belt(z) for z in zs); out=[]
    for z in zs:
        t,b,w0,w1,q,c=[float(f(z)) for f in(top,belt,wbelt,wroof,r,crown)]; t-=d; w0-=d; w1-=d; h=max(t-b,.02); k=h/H; w=w0+(w1-w0)*k; q=min(q,h*.6)
        sl=(w1-w0)/H; ring=[(0,b-below),(w0,b-below),(w0,b),(w0+sl*(h-q)*.5,b+(h-q)*.5),(w0+sl*(h-q),b+h-q)]
        for j in range(1,4): a=np.pi/2*j/4; ring.append((w0+sl*(h-q)-q*(1-np.cos(a))*1.1,b+h-q+q*np.sin(a)))
        e=w0+sl*(h-q)-q*1.1; ring+=[(e,b+h),(e*.55,b+h+c*k*.72),(0,b+h+c*k)]; out.append((z,ring))
    return loft(out)
def prism_x(poly,x1,x2): return side(poly,x1,x2)                    # an outline (z, y) seen from the side
def prism_z(poly,z1,z2):
    """an outline (x, y) seen from the front"""
    a=np.array(poly,'f8'); turn=(a[:,0]*np.roll(a[:,1],-1)-np.roll(a[:,0],-1)*a[:,1]).sum()
    return mf.CrossSection([a if turn>0 else a[::-1]]).extrude(z2-z1).translate((0,0,z1))
def sym(m): return m+m.mirror((1,0,0))
def ringx(x1,x2,y,z,r,hole,n=18): return disc(x1,x2,y,z,r,n)-disc(x1-.1,x2+.1,y,z,hole,n)
def rims(name,r,w,style,rim=CHROME,hub=DARK,tire=TIRE,band=None,n=22,plain=False):
    """a wheel around its own middle (it spins about x): outer side = +x; w = how wide. style: 'rayos' five spokes, 'plato' a steel
       wheel with a cap, 'estrella' five wide ones, 'finos' ten thin ones, 'disco' a flat racing disc"""
    s=Solid(name,smooth=40); q=.72 if style!='finos' else .78
    if plain: # a wheel that only stands there
        s.add(disc(-w/2,w/2,0,0,r+.02,n),tire); s.add(disc(w/2-.3,w/2+.02,0,0,r*q,n),rim if style in('plato','disco') else hub)
        if band is not None: s.add(disc(w/2-.3,w/2+.015,0,0,r*.92,n),band); s.add(disc(w/2-.3,w/2+.018,0,0,r*.80,n),tire)
    else: t=disc(-w/2,w/2,0,0,r,n)+disc(-w/2+.10,w/2-.10,0,0,r+.045,n); s.add(t-disc(-w/2-.1,w/2+.1,0,0,r*q,n),tire)
    if band is not None and not plain: s.add(ringx(w/2-.01,w/2+.03,0,0,r*.93,r*.80,n),band)
    if not plain: s.add(disc(-w/2+.06,w/2,0,0,r*(q+.02),n)-disc(-w/2,w/2+.1,0,0,r*(q-.07),n),rim)                                   # the edge of the rim
    if not plain: s.add(disc(-w*.30,w*.10,0,0,r*(q-.05),n),hub)
    f=w/2-.10 if not plain else w/2+.03
    if plain and style in('plato','disco'): s.add(rod((f-.1,0,0),(f+.10,0,0),r*.30,10,r*.2),CHROME if style=='plato' else hub); return s
    if style=='plato':
        s.add(rod((w*.08,0,0),(f-.08,0,0),r*(q-.07),n,r*.44),rim); s.add(rod((f-.1,0,0),(f+.06,0,0),r*.34,14,r*.22),CHROME)
        for i in range(8): a=2*np.pi*i/8; s.add(rod((w*.08,r*.55*np.cos(a),r*.55*np.sin(a)),(f-.02,r*.50*np.cos(a),r*.50*np.sin(a)),r*.07,6),hub)
    elif style=='disco':
        s.add(rod((w*.08,0,0),(f-.02,0,0),r*(q-.07),n,r*(q-.12)),rim); s.add(rod((f-.1,0,0),(f+.05,0,0),r*.16,10),hub)
        for i in range(5): a=2*np.pi*i/5; s.add(rod((f-.1,r*.40*np.cos(a),r*.40*np.sin(a)),(f+.03,r*.40*np.cos(a),r*.40*np.sin(a)),r*.055,6),hub)
    else:
        k,a0,a1={'rayos':(5,.15,.13),'estrella':(5,.24,.17),'finos':(10,.065,.05)}[style]
        for i in range(k):
            a=2*np.pi*i/k; u=np.array([0,np.cos(a),np.sin(a)]); v=np.array([0,-np.sin(a),np.cos(a)]); p=[]
            for rr,hw,x in((r*.12,a0*r*.8,f),(r*(q-.05),a1*r,f-.04)):
                for h in(-1,1):
                    for dx in(0,-.16): p.append(u*rr+v*hw*h+np.array([x+dx,0,0]))
            s.add(M.hull_points(np.array(p,'f8')),rim)
        s.add(rod((f-.2,0,0),(f+.07,0,0),r*.17,12 if not plain else 7,r*.13),rim)
        if not plain: s.add(rod((f+.05,0,0),(f+.10,0,0),r*.09,8),hub)
    return s
def seat(s,x,y,z,c=SEAT,w=.78,high=1.75):
    s.add(box(x-w,x+w,y,y+.34,z-.85,z+.75,.1),c); s.add(hull(*[(x+k*w,yy,zz) for k in(-1,1) for yy,zz in((y+.15,z+.55),(y+.15,z+.95),(y+high,z+1.0),(y+high,z+1.28))]),c)
    s.add(hull(*[(x+k*.38,yy,zz) for k in(-1,1) for yy,zz in((y+high,z+1.05),(y+high,z+1.25),(y+high+.5,z+1.12),(y+high+.5,z+1.32))]),c)
def steering(s,x,y,z,tilt=24,r=.55,c=DARK):
    t=disc(-.05,.05,0,0,r,16)-disc(-.2,.2,0,0,r-.13,16); t=t+box(-.04,.04,-.05,.05,-r+.05,r-.05)+box(-.04,.04,-r+.05,0,-.05,.05)
    s.add(t.rotate((0,90,0)).rotate((-tilt,0,0)).translate((x,y,z)),c); s.add(rod((x,y,z),(x,y-.35,z-.9),.07,6),c)
def measure(solids):
    P=np.concatenate([b['P'] for s in solids for b in s.bodies]); return P.min(0),P.max(0)
