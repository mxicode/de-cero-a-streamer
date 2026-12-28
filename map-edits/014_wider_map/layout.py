# The wider map, worked out on the list of parts (list_parts.luau). Writes nothing: it reports how big the map gets and
# which parts would stand in a new road.   python3 layout.py <parts.txt>
# x < 0 is McAllen, x > 0 Los Mochis, x = 0 the river, z = 0 the boulevard. Every street is a cut: what lies beyond it moves
# away from the river and the boulevard by as much as the street gets wider, so each block keeps its look.
import re, sys, math, collections
A,B,C=16,24,12                 # each side: avenue 24->56, boulevard 40->88, street of the Colonia 20->44
FW,FE,FS=96,220,140            # room for the freeway between the city and the ring track
XW,XE,ZS,ZN,R=-1166,1036,-960,860,320   # middle line of the freeway
FWID=100
# the cuts: (middle of the street today, half its width today, how far each side moves); half width 0 = only an offset, no street
def xcuts(x,z):
    if x<0:
        first=(-322.5,0,A) if z<-162 else (-290,12,A)
        return [first,(-450,12,A),(-570,12,A) if z<0 else (-568,0,A)]
    first=(210,0,A) if z<-162 else (212,10,A) if z<0 else (230,12,A) if z<318 else (300,0,A)
    return [first,(450,12,A),(570,12,A)]
def zcuts(x,z):
    if z<0: return [(0,20,B),(-150,12,A)]
    if x<0: extra=(113,0,C)
    elif x<230: extra=(145,0,C)
    elif x<450: extra=(160,10,C)
    elif x<570: extra=(176,0,C)
    else: extra=(110,0,C)
    return [(0,20,B),extra,(330,12,A)]
def along(v,cuts):
    s=1 if v>=0 else -1; a=abs(v); d=0.0
    for c,h,w in cuts:
        c=abs(c); full=w if c==0 else 2*w; lo,hi=(0 if c==0 else c-h),c+h
        if a>=hi: d+=full
        elif a>lo and hi>lo: d+=full*(a-lo)/(hi-lo)
    return s*d
def move(x,z): return along(x,xcuts(x,z)),along(z,zcuts(x,z))
def ramp(v,a,b): return min(1,max(0,(v-a)/(b-a)))
OW,OE,OS,ON=-(6*A+FW),6*A+FE,-(B+2*A+FS),B+2*C+2*A
# the outskirts (ring track, water, open land) follow smoothly from nothing at the river to the full way at the edge
def outer(x,z):
    return (OW*ramp(-x,60,1030) if x<0 else OE*ramp(x,60,783), OS*ramp(-z,0,827) if z<0 else ON*ramp(z,0,860))
STRIP=(2*A,B+2*C+A)
# these move as one piece, whatever street runs beside them
RIGID={ '10_Speedway':(-3*A,B+2*C),'19_Estadio_Beisbol':(5*A,-(B+2*A)),'15_Carril_Caballos':(0,B+2*C+2*A),'9_Cerro':(0,B+2*C),
  '14_Dunas_DelRio':(0,-B),'12_Dunas_ElIngenio':None,'16_Guarnicion_Militar':(0,B),'15_BorderPatrol':(0,-B),
  'Arena':(0,B+2*C+A),'11_Arena_Pro':(0,B+2*C+A),'Visuals2':(0,B+2*C+A),'13_Renta_OffRoad':(6*A,B+2*C),
  'MontanasSur':(-3*A,-(B+2*A)),'Laguna':(-3*A,-(B+2*A)),'SpeedingVibes_BurnoutPit':(-6*A,0),
  '5_Mall':(0,-(B+2*A)),'16_OvalParkExpansion':(0,-(B+2*A)),'Letras_LosMochis':(6*A,-(B+2*A)),
  '18_Expendio_SIXSEVEN':(2*A,B),'PlayaArrancones':(OE,STRIP[1]),'Puente_OffRoad':(OE,STRIP[1]) }
clean=lambda s: re.sub(r'~\d+[mf]?$','',s)
FLAT=re.compile(r'Line|Ground|Beach|Playa|Orilla|Tierra|Malecon|Franja|Highway|Calle|Av_|Expressway|Arena(Road)|Banqueta|Bordillo|EdgeLine|Camellon|Cebra|Plaza$|Pavimento|River|Wall|Muro|Patrol|Lote$|Cable|Linea|Marca|Guarnicion|Losa|Barandal|Walk|Zebra|Paso|Dash|Entrada|Glorieta|Reja|Fence|Paseo|Cordon|Barda|Vereda|Cruce|Andador|Piso',re.I)
# old asphalt and paint that is built new
OLD=re.compile(r'^/Map/Roads/|^/Map/(McAllen|LosMochis)_v4/Calles/((Calle|Av|Expressway)_\w+|EdgeLine)$|^/Map/Q2_Calles/(Marcas|PasosPeatonales)/|^/Map/McAllen_v4/12_AutoCenter/Entrada(Linea)?$|TierraNueva/(Tierra|Playa)_|^/Map/Bounds/')
rows=[]; kids=collections.defaultdict(list)
for i,l in enumerate(open(sys.argv[1],encoding='utf-8')):
    f=l.rstrip('\n').split('|')
    c=[float(v) for v in f[2].split(',')]; s=[float(v) for v in f[3].split(',')]; a=[float(v) for v in f[4].split(',')]
    e=[abs(a[k])*s[0]/2+abs(a[3+k])*s[1]/2+abs(a[6+k])*s[2]/2 for k in range(3)]
    segs=f[0].strip('/').split('/')
    rows.append([segs,f,c,s,a,e,None,'/'+'/'.join(clean(q) for q in segs)])
    for n in range(1,len(segs)+1): kids['/'.join(segs[:n])].append(i)
def box(ids):
    return (min(rows[i][2][0]-rows[i][5][0] for i in ids),max(rows[i][2][0]+rows[i][5][0] for i in ids),
            min(rows[i][2][2]-rows[i][5][2] for i in ids),max(rows[i][2][2]+rows[i][5][2] for i in ids))
def place(ids,d):
    for i in ids: rows[i][6]=(d[0],d[1],None)
def stretch(i,fn):
    x,z=rows[i][2][0],rows[i][2][2]; ex,ez=rows[i][5][0],rows[i][5][2]
    l,r=fn(x-ex+.01,z)[0],fn(x+ex-.01,z)[0]; t,u=fn(x,z-ez+.01)[1],fn(x,z+ez-.01)[1]
    rows[i][6]=((l+r)/2,(t+u)/2,(r-l,u-t))
def strip(x,z): return (OE if x>=1000 else STRIP[0]),STRIP[1]
def visit(path,ids,depth):
    name=clean(path.split('/')[-1])
    if name=='10_Arrancones':
        for i in ids:
            segs=[clean(q) for q in rows[i][0]]
            hit=[q for q in segs if q in ('PlayaArrancones','Puente_OffRoad')]
            if hit: rows[i][6]=RIGID[hit[0]]+(None,)
            else: stretch(i,strip)
        return
    if name in RIGID:
        x0,x1,z0,z1=box(ids); place(ids,RIGID[name] or move((x0+x1)/2,(z0+z1)/2)); return
    if name in ('Expansion_OffRoad','Bounds'):
        for i in ids:
            segs=[clean(q) for q in rows[i][0]]
            hit=[q for q in segs if q in RIGID]
            if hit and RIGID[hit[0]]: rows[i][6]=RIGID[hit[0]]+(None,); continue
            stretch(i,outer)
        return
    x0,x1,z0,z1=box(ids); kind=path.split('~')[-1][-1]
    a,b,c,d=move(x0+.01,z0+.01),move(x1-.01,z1-.01),move(x0+.01,z1-.01),move(x1-.01,z0+.01)
    if a==b==c==d: place(ids,a); return
    if kind=='m' and (x1-x0)<60 and (z1-z0)<60: place(ids,move((x0+x1)/2,(z0+z1)/2)); return
    if kind in 'mf':
        g=collections.defaultdict(list)
        for i in ids: g['/'.join(rows[i][0][:depth+1])].append(i)
        for p,q in g.items(): visit(p,q,depth+1)
        return
    if max(x1-x0,z1-z0)<=26 and not FLAT.search(name): place(ids,move((x0+x1)/2,(z0+z1)/2)); return
    stretch(ids[0],move)
top=collections.defaultdict(list)
for i,r in enumerate(rows): top[r[0][0]].append(i)
for p,q in top.items(): visit(p,q,1)
# ---- the new roads: (name, x0,x1,z0,z1, kind)
BW,AW,CW=2*(20+B),2*(12+A),2*(10+C)
STREETS=[
 ('Boulevard McAllen',-814,-50,-BW/2,BW/2,'blvd','x'),('Boulevard Los Mochis',50,XE-FWID/2,-BW/2,BW/2,'blvd','x'),
 ('Expressway Sur',XW+FWID/2,-205,-190-AW/2,-190+AW/2,'ave','x'),('Calle Malecon Sur',202,764,-190-AW/2,-190+AW/2,'ave','x'),
 ('Arena W',-334,-56,394-AW/2,394+AW/2,'ave','x'),('Arena E',56,348,394-AW/2,394+AW/2,'ave','x'),
 ('Calle Colonia',274,470,196-CW/2,196+CW/2,'ave','x'),
 ('Calle Arena W',-306-AW/2,-306+AW/2,BW/2,366,'ave','z'),('Calle Sur W',-306-AW/2,-306+AW/2,-162,-BW/2,'ave','z'),
 ('Av Main Norte',-498-AW/2,-498+AW/2,BW/2,188,'ave','z'),('Av Main Sur',-498-AW/2,-498+AW/2,-486,-BW/2,'ave','z'),
 ('Av Ware Sur',-650-AW/2,-650+AW/2,-486,-BW/2,'ave','z'),
 ('Calle Arena',246-AW/2,246+AW/2,BW/2,366,'ave','z'),('Calle Sur',228-26,228+26,-162,-BW/2,'ave','z'),
 ('Av Centro Norte',498-AW/2,498+AW/2,BW/2,353,'ave','z'),('Av Centro Sur',498-AW/2,498+AW/2,-396,-BW/2,'ave','z'),
 ('Av Estadio Norte',650-AW/2,650+AW/2,BW/2,224,'ave','z'),('Av Estadio Sur',650-AW/2,650+AW/2,-526,-BW/2,'ave','z'),
 ('Camino Militar',-147,-107,422,ZN-FWID/2,'small','z'),('Camino Arrancones',298,342,422,ZN-FWID/2,'small','z')]
def loop(step=8.0):
    # clockwise seen from above (x right, z down): from the middle of the west side towards -z
    pts=[]; W,H=XE-XW,ZN-ZS
    segs=[('l',XW,0.0,0,(0-(ZS+R))),('a',XW+R,ZS+R,math.pi),('l',XW+R,ZS,1,W-2*R),('a',XE-R,ZS+R,1.5*math.pi),
          ('l',XE,ZS+R,2,H-2*R),('a',XE-R,ZN-R,0.0),('l',XE-R,ZN,3,W-2*R),('a',XW+R,ZN-R,.5*math.pi),('l',XW,ZN-R,0,ZN-R)]
    D=[(0,-1),(1,0),(0,1),(-1,0)]
    for g in segs:
        if g[0]=='l':
            n=max(1,round(g[4]/step))
            for k in range(n): pts.append((g[1]+D[g[3]][0]*g[4]*k/n,g[2]+D[g[3]][1]*g[4]*k/n,D[g[3]][0],D[g[3]][1]))
        else:
            n=max(1,round(R*math.pi/2/step))
            for k in range(n):
                t=g[3]+math.pi/2*k/n; pts.append((g[1]+R*math.cos(t),g[2]+R*math.sin(t),-math.sin(t),math.cos(t)))
    return pts
L=loop(); LEN=[0.0]
for a,b in zip(L,L[1:]+L[:1]): LEN.append(LEN[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
def smooth(t): t=min(1,max(0,t)); return t*t*(3-2*t)
def s_of(x,z): return min(range(len(L)),key=lambda i:(L[i][0]-x)**2+(L[i][1]-z)**2)
i0,i1=s_of(XE,372),s_of(XE,512)
UP,DOWN,HB=300.0,380.0,18.6
def height(i):
    s=LEN[i]; a,b=LEN[i0],LEN[i1]
    if s<a: return HB*smooth((s-(a-UP))/UP)
    if s<=b: return HB
    return HB*(1-smooth((s-b)/DOWN))
print('loop',round(LEN[-1]),'studs; world x %d..%d z %d..%d'%(-1165+OW,1104+OE,-955+OS,995+ON),'= %.0f%% of today'%(100*(1104+OE+1165-OW)*(995+ON+955-OS)/(2269*1950)))
def on_loop(x,z,m=0):
    # signed room to the freeway's edge (<0 = on it)
    if XW+R<=x<=XE-R: d=min(abs(z-ZS),abs(z-ZN))
    elif ZS+R<=z<=ZN-R: d=min(abs(x-XW),abs(x-XE))
    else:
        cx=XW+R if x<XW+R else XE-R; cz=ZS+R if z<ZS+R else ZN-R; d=abs(math.hypot(x-cx,z-cz)-R)
    return d-FWID/2-m
def in_street(x,z,m):
    for n,x0,x1,z0,z1,k,ax in STREETS:
        if x0+m<x<x1-m and z0+m<z<z1-m: return n
# ---- what stands in the way
bad=collections.Counter(); where={}; drop=set(); bush=collections.Counter()
new=[]
for i,(segs,f,c,s,a,e,d,path) in enumerate(rows):
    if OLD.search(path): continue
    n=[c[0]+d[0],c[1],c[2]+d[1]]; s2=list(s); e2=list(e)
    if d[2]:
        for ax,k in ((0,0),(2,1)):
            if abs(d[2][k])>0.01:
                j=max(range(3),key=lambda q:abs(a[q*3+ax])); s2[j]=max(0.05,s2[j]+d[2][k]/max(0.5,abs(a[j*3+ax]))); e2[ax]+=d[2][k]/2
    bottom,topy=c[1]-e[1],c[1]+e[1]
    if topy>0.95 and bottom<7 and float(f[7])<0.95:
        hit=None
        for px,pz in ((n[0],n[2]),(n[0]-e2[0],n[2]),(n[0]+e2[0],n[2]),(n[0],n[2]-e2[2]),(n[0],n[2]+e2[2])):
            hit=in_street(px,pz,1.5) or (on_loop(px,pz,-1.5)<0 and 'freeway')
            if hit: break
        if hit:
            if 'Expansion_OffRoad' in path or 'RiverBanks' in path: bush['/'.join(path.split('/')[2:6])]+=1; continue
            k=hit+' <- '+'/'.join(path.split('/')[2:6]); bad[k]+=1; where.setdefault(k,[round(v) for v in n])
    new.append((f,n,s2,a,path))
if __name__=='__main__':
    print(sum(bad.values()),'parts would stand in a new road:')
    for k,v in bad.most_common(70): print('  %4d %-70s %s'%(v,k,where[k]))
    print('bushes, posts and marks of the outskirts to clear:',sum(bush.values()),dict(bush.most_common(12)))
