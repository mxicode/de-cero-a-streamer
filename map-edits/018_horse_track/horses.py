"""The horses that stand around (one solid per color, so every coat is only a matter of colors) and the jockey on a galloping one.
   statues() -> { name: [Solid ...] }: Cuerpo (coat), Patas (lower legs), Crin (mane and tail), Detalle (hooves, eyes, nostrils: painted)
   horses.py <picture.png>        the statues
   horses.py <picture.png> race   the jockey on a galloping horse, as src/client/Carril puts them together"""
import sys, os, pickle, numpy as np
from forge import *
HERE=os.path.dirname(os.path.abspath(__file__)); OLD=os.path.join(HERE,'..','017_horse')
import fast_simplification, clay
GROUP=dict(Cuerpo=('Torso','Cuello','Cabeza','Oreja','Hombro','Antebrazo','Muslo','Pierna'),Patas=('Cana',),Crin=('Crin','Copete','Cola'),Detalle=('Casco',))
LESS=dict(Torso=.27,Cuello=.27,Cabeza=.26,Oreja=.25,Hombro=.25,Antebrazo=.24,Muslo=.27,Pierna=.25,Cana=.26,Casco=.26,Crin=.26,Copete=.26,Cola=.26)
def pieces():
    at=os.getcwd(); os.chdir(OLD); import dress,bones
    S=pickle.load(open('build/shapes.pkl','rb')); ps=[q for q in dress.pieces('texas',S) if not any(q['name'].startswith(x) for x in('Estribo','Sudadero','Montura','Brida','Plata'))]; B=bones.bones(S); os.chdir(at); return ps,B
def kind(name,table): return next(k for k in sorted(table,key=len,reverse=True) if name.startswith(k))
def body(P,F,n=0): # one closed body with fewer triangles
    if not n: return P,F
    for m in(0,8,-8,16,-16,30,-30):
        p,f=fast_simplification.simplify(P.astype('f4'),F.astype('i4'),target_count=int(n)+m,agg=5.); p,f=weld(p.astype(float),f)
        f=clay.slivers(p,f); used,inv=np.unique(f,return_inverse=True); p,f=p[used],inv.reshape(-1,3)
        if clay.flaws(p,f)==0: return p,f
    return P,F
def statue(ps,B,pose):
    out={g:Solid(g,g!='Detalle',smooth=60) for g in GROUP}; colors=dict(Cuerpo=rgb(150,84,44),Patas=rgb(60,40,30),Crin=rgb(40,28,22),Detalle=rgb(58,48,42))
    for q in ps:
        g=next(k for k,v in GROUP.items() if any(q['name'].startswith(x) for x in v)); M=pose.get(q['bone'])
        for b in range(int(q['bodies'].max())+1):
            F=np.asarray(q['F'])[q['bodies']==b]; used,inv=np.unique(F,return_inverse=True); P=np.asarray(q['P'],float)[used]; F=inv.reshape(-1,3); eye=q['name']=='Cabeza' and b>0
            P,F=body(P,F,0 if eye else len(F)*LESS[kind(q['name'],LESS)])
            if M is not None: P=P@M[:3,:3].T+M[:3,3]
            if eye: out['Detalle'].mesh(P,F,rgb(18,12,10))
            else: out[g].mesh(P,F,colors[g])
    return [out[g] for g in GROUP]
def turnx(at,deg): # around a point in the middle plane; + = nose down
    c,s=np.cos(np.radians(deg)),np.sin(np.radians(deg)); R=np.array([[1,0,0],[0,c,s],[0,-s,c]]); M=np.eye(4); M[:3,:3]=R; M[:3,3]=np.asarray(at)-R@np.asarray(at); return M
def poses(B):
    up=np.array([0,1.35,0]); neck,head=np.array(B['neck'])+up,np.array(B['head'])+up; out={}
    for n,(a,b) in dict(Caballo1=(4,0),Caballo2=(70,-20)).items(): # looking ahead, with its head down
        N=turnx(neck,a); H=N@turnx(head,b); M={'neck':N,'head':H,'earD':H,'earI':H,'forelock':H}
        for i in range(1,6): M['mane%d'%i]=N
        out[n]=M
    return out
def statues():
    ps,B=pieces(); return {n:statue(ps,B,M) for n,M in poses(B).items()}
if __name__=='__main__':
    if len(sys.argv)>2:
        os.environ.setdefault('LUNE','lune'); ps,B=pieces(); os.chdir(OLD); import act; import people; case,k=sys.argv[3],int(sys.argv[4]); fr=act.frames(case,k+1)[k]; os.chdir(HERE); J=people.rider(); at=[]
        for q in ps:
            x=np.array(fr['bones'][q['bone']]); R=x[3:].reshape(3,3); p0=np.array(B[q['bone']])+[0,1.35,0]; s=Solid(q['name'],smooth=60); s.mesh((q['P']-p0)@R.T+x[:3]+[0,1.35,0],q['F'],q['C'] if not q['corner'] else rgb(120,70,40)); at.append((s,(0,0,0),0))
        t=np.array(fr['bones']['trunk']); 
        for s in J: at.append((s,(0,people.RIDE_UP+t[1]-B['trunk'][1]+1.35,t[2]-B['trunk'][2]+people.RIDE_BACK),0))
        draw(at,sys.argv[1],[(90,6,15,0,3.6,0,34),(-150,14,15,0,3.8,0,34),(20,12,15,0,3.8,0,34),(180,6,15,0,3.8,0,34)],size=(620,480),cols=2)
    else:
        W=statues(); at=[]; cams=[]
        for i,(n,l) in enumerate(W.items()):
            print(n,[(q.name,len(q.bodies),q.tris(),sum(clay.flaws(b['P'],b['F']) for b in q.bodies)) for q in l])
            for q in l: at.append((q,(i*30,0,0),0))
            cams+=[(-120,10,17,i*30,3,0,34),(60,12,17,i*30,3,0,34)]
        draw(at,sys.argv[1],cams,size=(560,420),cols=4)
