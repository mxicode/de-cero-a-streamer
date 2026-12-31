"""All pieces of the horse with their colors, in two looks. pieces(look) -> list of dict(name, bone, P, N, F, C, corner, material, smooth)"""
import numpy as np, pickle, os, sys, concurrent.futures as cf
import horse as H, hair, tack
from clay import *
RGB=lambda r,g,b: np.array([r,g,b],float)/255
LOOK=dict(
  texas=dict(coat=RGB(160,82,42),light=RGB(190,118,70),deep=RGB(104,48,26),white=RGB(238,232,222),nose=RGB(120,74,62),horn=RGB(78,62,50),pale=RGB(202,176,136),
    hair=(RGB(128,86,46),RGB(196,152,92),RGB(232,204,150)),socks=dict(D=(None,1.42),I=(1.02,1.50)),blaze=1.,
    pad=(RGB(226,108,34),RGB(250,240,222),RGB(92,44,24)),leather=(RGB(126,72,36),RGB(88,46,24),RGB(164,104,58)),silver=RGB(214,216,222),strap=RGB(96,52,28),charro=False),
  sinaloa=dict(coat=RGB(44,39,42),light=RGB(66,56,56),deep=RGB(24,21,23),white=RGB(238,234,228),nose=RGB(74,58,54),horn=RGB(46,42,42),pale=RGB(196,176,144),
    hair=(RGB(18,16,19),RGB(38,34,39),RGB(72,65,72)),socks=dict(D=(1.12,1.40),I=(1.12,1.40)),blaze=.45,
    pad=(RGB(34,132,66),RGB(244,240,232),RGB(192,36,40)),leather=(RGB(58,36,26),RGB(34,22,18),RGB(232,222,200)),silver=RGB(226,228,234),strap=RGB(40,26,20),charro=True))
def mix(a,b,t): t=np.clip(np.asarray(t,float),0,1); t=t[:,None] if t.ndim==1 else t; return a*(1-t)+b*t
def smooth(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def noise(p,s,seed=0):
    """soft noise -1..1"""
    r=np.random.default_rng(seed); out=0
    for k in range(5): d=r.normal(size=3); d/=np.linalg.norm(d); out=out+np.sin(p@d*s*(1+.37*k)+r.uniform(0,6.28))
    return out/3.
def coat(p,n,k,side,part):
    L=LOOK[k]; c=np.tile(L['coat'],(len(p),1))
    c=mix(c,L['light'],.45*smooth(-n[:,1],.1,.9)*smooth(p[:,1],2.2,2.9)*(p[:,1]<3.6))         # paler belly
    c=mix(c,L['deep'],.45*smooth(n[:,1],.55,1.)*smooth(p[:,1],4.3,4.8))                       # darker along the back
    c=c*(1+.045*noise(p,3.1,3))[:,None]
    if part in('leg','hoof'):
        front=part_front; sock=L['socks'][side][0 if front else 1]
        c=mix(c,L['deep'],.35*smooth(-p[:,1],-1.9,-1.0))
        if sock: c=mix(c,L['white'],smooth(sock-p[:,1]+.07*noise(p,7.,11 if side=='D' else 12),-.05,.05))
        if part=='hoof':
            z0=H.J['hoof' if front else 'hhoof'][2]; edge=.385-.28*(p[:,2]-z0); h=smooth(edge-p[:,1],-.015,.02); horn=mix(np.tile(L['pale'] if sock else L['horn'],(len(p),1)),L['deep'],.30*smooth(p[:,1],.12,.0)+.10*np.abs(np.sin(p[:,1]*42)))
            c=mix(c,horn,h)
    return c
part_front=True
def headpaint(p,n,k):
    L=LOOK[k]; q=p-H.HO; s=q@H.HU; m=q@H.HN; x=np.abs(q[:,0]); c=coat(p,n,k,'D','head')
    c=mix(c,L['light'],.5*smooth(s,1.15,1.7)); c=mix(c,L['nose'],.75*smooth(s,1.52,1.80))
    if L['blaze']>=1:
        w=.135*np.exp(-((s-.42)/.17)**2)+.060+.035*smooth(s,1.0,1.7)+.012*noise(p,9.,5); up=smooth(m,.05,.16)
        b=smooth(w-x,-.012,.022)*up*smooth(s,.20,.30)*(1-smooth(s,1.80,1.93)); c=mix(c,L['white'],b)
        c=mix(c,RGB(222,168,152),.8*b*smooth(s,1.66,1.82))                                     # pink between the nostrils
    else: c=mix(c,L['white'],smooth(1-(x/.085)-np.abs(s-.44)/.20,-.10,.12)*smooth(m,.2,.3))      # a star
    e=np.linalg.norm(np.stack([x,q[:,1],q[:,2]],1)-(H.EYE-H.HO),axis=1); c=mix(c,L['deep']*.6,.85*(1-smooth(e,.105,.165)))
    g=np.linalg.norm((np.stack([x-.222,m-.055,s-1.745],1))/np.array([.055,.045,.078]),axis=1); c=mix(c,RGB(38,20,18),.92*(1-smooth(g,.75,1.25)))   # nostrils
    lip=np.abs(m-(-.135+.05*(s-1.40)))/.022; c=mix(c,RGB(46,26,22),.75*(1-smooth(lip,.5,1.4))*smooth(s,1.40,1.46)*(x>.03))
    return c
def eyes(k):
    a=np.linspace(0,2*np.pi,15)[:-1]; b=np.linspace(0,np.pi,9); P=np.array([[np.sin(t)*np.cos(u),np.cos(t),np.sin(t)*np.sin(u)] for t in b for u in a]); F=[]; m=14
    for i in range(8):
        for j in range(m): j2=(j+1)%m; F+=[t for t in((i*m+j,i*m+j2,(i+1)*m+j2),(i*m+j,(i+1)*m+j2,(i+1)*m+j)) ]
    _,first,inv=np.unique(np.round(P,9),axis=0,return_index=True,return_inverse=True); P=P[first]; F=[tuple(int(inv.reshape(-1)[x]) for x in t) for t in F]; F=[t for t in F if len(set(t))==3] # one point at each pole
    F=np.array([t for t in F if np.linalg.norm(np.cross(P[t[1]]-P[t[0]],P[t[2]]-P[t[0]]))>1e-6]); F=hair.outward(P,F); out=[]
    glint=unit(V(.62,.62,-.48)); 
    for s in(1,-1):
        c=mix(np.tile(RGB(30,17,12),(len(P),1)),RGB(92,54,30),.5*smooth(P@unit(V(1,-.45,-.2)),.6,1.)); c=mix(c,RGB(255,255,255),smooth(P@glint,.945,.975)); out.append((P*[s,1,1]*.092+H.EYE*[s,1,1],P*[s,1,1],F if s>0 else F[:,::-1],c))
    return out
def merge(parts):
    P=[];N=[];F=[];C=[];W=[];k=0
    for i,(p,n,f,c) in enumerate(parts): P.append(p);N.append(n);F.append(f+k);C.append(c);k+=len(p);W.append(np.full(len(f),i))
    merge.bodies=np.concatenate(W)                     # which body each triangle belongs to
    r=np.concatenate(P),np.concatenate(N),np.concatenate(F),np.concatenate(C); merge.fresh=r[0]; return r
merge.bodies=np.zeros(0,int); merge.fresh=None
def shape_job(n):
    if n=='Crin': return n,hair.mane()
    if n=='Cola': return n,hair.tail()
    if n=='Copete': return n,hair.forelock()
    if n=='Blanket': return n,tack.blanket()
    if n=='Skirt': return n,tack.skirt()
    if n=='Seat0': return n,tack.saddle(False)
    if n=='Seat1': return n,tack.saddle(True)
    if n=='Straps': return n,tack.girth()
    if n=='Fender': P,F,x=tack.fender(); return n,(P,F,tack.stirrup(x))
    if n=='Bridle': return n,tack.bridle()
    if n=='Silver': return n,(tack.silver_head(),tack.silver_saddle())
    return n,H.build([n])[n]
JOBS=['Cuello','Blanket','Skirt','Torso','Hombro','Muslo','Cabeza','Bridle','Fender','Straps','Crin','Copete','Seat0','Seat1','Silver','Cola']+[n for n in H.SHAPES if n not in('Cuello','Torso','Hombro','Muslo','Cabeza')]
def shapes(only=None,cache='build/shapes.pkl'):
    old=pickle.load(open(cache,'rb')) if os.path.exists(cache) else {}
    todo=[j for j in JOBS if j not in old or (only is not None and (only=='all' or j in only))]
    if todo:
        with cf.ProcessPoolExecutor(4) as ex:
            for n,r in ex.map(shape_job,todo): old[n]=r
        pickle.dump(old,open(cache,'wb'))
    return old
LEG=dict(Hombro=('shoulder',True),Antebrazo=('forearm',True),Cana=('cannon',True),Casco=('hoof',True),Muslo=('thigh',False),Pierna=('gaskin',False),CanaT=('hcannon',False),CascoT=('hhoof',False))
def pieces(k,S):
    global part_front
    L=LOOK[k]; out=[]
    def put(name,bone,P,N,F,C,mat='SmoothPlastic',smooth_=60,corner=False,rough=.5,metal=0.,bodies=None):
        b=bodies if bodies is not None else merge.bodies if len(merge.bodies)==len(F) and merge.fresh is P else np.zeros(len(F),int)
        out.append(dict(bodies=b,name=name,bone=bone,P=P,N=N,F=F,C=np.clip(C,0,1),corner=corner,material=mat,smooth=smooth_,rough=rough,metal=metal))
    for n,b in(('Torso','trunk'),('Cuello','neck')): P,N,F=S[n]; put(n,b,P,N,F,coat(P,N,k,'D','body'))
    P,N,F=S['Cabeza']; put('Cabeza','head',*merge([(P,N,F,headpaint(P,N,k))]+eyes(k)))
    for side,s in(('D',1),('I',-1)):
        m=np.array([s,1,1]); f=lambda F: F if s>0 else F[:,::-1]
        P,N,F=S['Oreja']; c=coat(P,N,k,side,'ear'); c=mix(c,L['deep']*.7,.8*smooth(-N[:,2],.2,.7)*smooth(.13-np.linalg.norm((P-(H.J['ear']+V(.03,.2,-.06)))[:,[0,2]],axis=1),0,.08)); put('Oreja'+side,'ear'+side,P*m,N*m,f(F),c)
        for n,(b,fr) in LEG.items():
            part_front=fr; P,N,F=S[n]; put(n+side,b+side,P*m,N*m,f(F),coat(P,N,k,side,'hoof' if n.startswith('Casco') else('leg' if n not in('Hombro','Muslo') else 'body')))
        P,F,(P2,F2)=S['Fender']; c=np.tile(L['leather'][0],(len(P),1)); e=np.tile(L['silver']*.92 if L['charro'] else RGB(150,104,62),(len(P2),1)); put('Estribo'+side,'stirrup'+side,*merge([(P*m,hair.normals(P*m,f(F)),f(F),c),(P2*m,hair.normals(P2*m,f(F2)),f(F2),e)]),mat='Leather',smooth_=40)
    a,b,c=L['hair']
    def strand(g): return mix(mix(np.tile(a,(len(g),1)),b,g*1.6),c,(g-.55)*1.7)
    for i,(P,N,F,g,r) in enumerate(S['Crin']): put('Crin%d'%(i+1),'mane%d'%(i+1),P,N,F,strand(g))
    P,N,F,g,r=S['Copete']; put('Copete','forelock',P,N,F,strand(g))
    for i,(P,N,F,g,r) in enumerate(S['Cola']): put('Cola%d'%(i+1),'tail%d'%(i+1),P,N,F,strand(g))
    # blanket: each stripe one color
    P,N,F,row=S['Blanket']; q=L['pad']; pat=np.array([2,1,0,1,2,0,0,0,0,0,0,1,2,1,0,2]); col=np.array(q)[pat[np.clip(row,0,15)]]; put('Sudadero','trunk',P,N,F,np.repeat(col,3,0),mat='Fabric',corner=True,smooth_=40,rough=.95)
    d,e,t=L['leather']; seat=S['Seat1' if L['charro'] else 'Seat0']; P,N,F=seat
    c=np.tile(d,(len(P),1)); c=mix(c,e,smooth(P[:,1],5.02,4.85)*.6); c=mix(c,t,.55*smooth(N[:,1],.55,.95)*(np.abs(P[:,2]-.12)<.36)*(np.abs(P[:,0])<.40)*(P[:,1]<5.3)); c=mix(c,t,.8*smooth(P[:,1],5.33,5.40)*(P[:,2]>.3))
    c=mix(c,t if not L['charro'] else L['silver'],smooth(P[:,1],5.52,5.58)*(P[:,2]<-.4))
    P2,N2,F2=S['Skirt']; z,x=P2[:,2],np.abs(P2[:,0]); c2=np.tile(d,(len(P2),1)); rim=np.maximum(smooth(np.abs(z+.03),.52,.60),smooth(-P2[:,1],-4.22,-4.10)); c2=mix(c2,e,.7*rim)
    G,Gf=S['Straps']; g=np.tile(L['strap'],(len(G),1))
    put('Montura','trunk',*merge([(P,N,F,c),(P2,N2,F2,c2),(G,hair.normals(G,Gf),Gf,g)]),mat='Leather',smooth_=40)
    P,F,w=S['Bridle']; put('Brida','head',P,hair.normals(P,F),F,np.tile(L['strap'],(len(P),1)),mat='Leather',smooth_=40,bodies=w[F[:,0]])
    (P,F,w),(P2,F2,w2)=S['Silver']; put('PlataCabeza','head',P,hair.normals(P,F),F,np.tile(L['silver'],(len(P),1)),mat='Metal',smooth_=40,rough=.25,metal=.9,bodies=w[F[:,0]]); put('PlataSilla','trunk',P2,hair.normals(P2,F2),F2,np.tile(L['silver'],(len(P2),1)),mat='Metal',smooth_=40,rough=.25,metal=.9,bodies=w2[F2[:,0]])
    return out
unit=H.unit
if __name__=='__main__':
    import stage
    S=shapes(sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] not in('','all') else (sys.argv[2] if len(sys.argv)>2 and sys.argv[2] else None))
    look=sys.argv[3] if len(sys.argv)>3 else 'texas'; ps=pieces(look,S); print(len(ps),'pieces',sum(len(q['F']) for q in ps),'triangles;',', '.join('%s %d'%(q['name'],len(q['F'])) for q in ps))
    cams={'all':[(90,4,17,0,3.3,-.2,28),(140,8,16,0,3.4,-.6,28),(35,10,16,0,3.3,.3,28),(125,6,7.5,0,5.6,-2.3,28)],'close':[(70,14,9,0,4.3,0,28),(160,6,7,0,5.5,-2.6,28),(20,25,9,0,4.6,.2,28),(-90,4,17,0,3.3,-.2,28)]}[sys.argv[4] if len(sys.argv)>4 else 'all']
    stage.view(ps,sys.argv[1],cams,size=(900,680))
