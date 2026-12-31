"""draws the moving horse: act.py out.png <texas|sinaloa> <yaw,pitch,dist> case:frame[,frame...] ...   (cases: driving-tests/horse.luau)
FILE=1 draws the finished model file (build/Caballo_<look>.rbxm) instead of the pieces it was made from
RIDE=1 puts a rider on it (cases: driving-tests/mounted.luau; RIDE=0.8,0.9 = a short and thin one)"""
import sys, json, subprocess, pickle, numpy as np, os
import dress, bones, stage
LUNE=os.environ.get('LUNE','lune'); REPO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/'
TMP='build/_act%d.png'%os.getpid()
RIDE=os.environ.get('RIDE')
def frames(case,n):
    who=(RIDE.split(',') if ',' in RIDE else ['1','1']) if RIDE else []
    return json.loads(subprocess.run([LUNE,'run',REPO+'map-edits/driving-tests/%s.luau'%('mounted' if RIDE else 'horse'),'draw',case,str(n)]+who,capture_output=True,text=True,cwd=REPO).stdout)
def box(size,cf,color,cut=.1):
    """one part of the avatar: a block with its edges taken off"""
    h=np.array(size)/2; c=min(cut,min(h)*.6); P=[];N=[];F=[]
    pts=np.array([(sx*(h[0]-(0 if a==0 else c)),sy*(h[1]-(0 if a==1 else c)),sz*(h[2]-(0 if a==2 else c)),a) for a in range(3) for sx in (-1,1) for sy in (-1,1) for sz in (-1,1)])
    from scipy.spatial import ConvexHull
    hull=ConvexHull(pts[:,:3])
    for t,e in zip(hull.simplices,hull.equations):
        q=pts[t,:3]
        if np.dot(np.cross(q[1]-q[0],q[2]-q[0]),e[:3])<0: q=q[::-1]
        F.append([len(P),len(P)+1,len(P)+2]); P+=list(q); N+=[e[:3]]*3
    R=np.array(cf[3:]).reshape(3,3); P=np.array(P)@R.T+cf[:3]+np.array([0,1.35,0]); N=np.array(N)@R.T
    return dict(P=P,N=N,F=np.array(F),C=np.tile(np.array(color,float),(len(P),1)),rough=.8,metal=0.)
WEAR=dict(Head=(.93,.76,.6),UpperTorso=(.75,.2,.17),LowerTorso=(.2,.27,.42),Hand=(.93,.76,.6),Arm=(.75,.2,.17),Leg=(.2,.27,.42),Foot=(.35,.2,.12))
def rider(fr): return [box(q['size'],q['cf'],next(c for k,c in WEAR.items() if k in q['name'])) for q in fr.get('parts',[])]+[box((.09,.09,.09),list(h)+[1,0,0,0,1,0,0,0,1],(.1,.9,.2)) for h in fr.get('hold',[])]
def place(ps,B,fr,shift=(0,0,0)):
    out=[]
    for q in ps:
        x=np.array(fr['bones'][q['bone']]); R=x[3:].reshape(3,3); at=x[:3]+[0,1.35,0]+np.array(shift); p0=np.array(B[q['bone']])+[0,1.35,0]
        out.append(dict(q,P=(q['P']-p0)@R.T+at,N=q['N']@R.T))
    return out
def finished(path,S,look):
    """the pieces as they are in the finished model file"""
    import readback; M=readback.load(path); out=[]
    for q in dress.pieces(look,S):
        T,N,C=readback.corners(M[q['name']]); n=len(T)*3; out.append(dict(name=q['name'],bone=q['bone'],P=T.reshape(-1,3)+[0,1.35,0],N=N.reshape(-1,3),F=np.arange(n).reshape(-1,3),C=C.reshape(n,-1)[:,:3],rough=q['rough'],metal=q['metal']))
    return out
if __name__=='__main__':
    S=pickle.load(open('build/shapes.pkl','rb')); B=bones.bones(S); ps=finished('build/Caballo_%s.rbxm'%sys.argv[2],S,sys.argv[2]) if os.environ.get('FILE') else dress.pieces(sys.argv[2],S); yaw,pitch,dist=map(float,sys.argv[3].split(',')); shots=[]
    for a in sys.argv[4:]:
        c,f=a.split(':'); f=[int(x) for x in f.split(',')]; fr=frames(c,max(f)); shots+=[(place(ps,B,fr[k-1])+rider(fr[k-1]),(yaw,pitch,dist,0,4.2 if RIDE else 3.1,-.4,28)) for k in f]
    cols=4 if len(shots)>4 else len(shots); W,H=(620,470); from PIL import Image
    rows=-(-len(shots)//cols); sheet=Image.new('RGB',(W*cols,H*rows))
    for i,(p,c) in enumerate(shots):
        stage.view(p,TMP,[c],size=(W,H),cols=1); sheet.paste(Image.open(TMP).convert('RGB'),((i%cols)*W,(i//cols)*H))
    os.remove(TMP); sheet.save(sys.argv[1]); print('drawn',sys.argv[1],len(shots))
