"""draws the moving horse: act.py out.png <texas|sinaloa> <yaw,pitch,dist> case:frame[,frame...] ...   (cases: driving-tests/horse.luau)
FILE=1 draws the finished model file (build/Caballo_<look>.rbxm) instead of the pieces it was made from"""
import sys, json, subprocess, pickle, numpy as np, os
import dress, bones, stage
LUNE=os.environ.get('LUNE','lune'); REPO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/'
TMP='build/_act%d.png'%os.getpid()
def frames(case,n): return json.loads(subprocess.run([LUNE,'run',REPO+'map-edits/driving-tests/horse.luau','draw',case,str(n)],capture_output=True,text=True,cwd=REPO).stdout)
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
        c,f=a.split(':'); f=[int(x) for x in f.split(',')]; fr=frames(c,max(f)); shots+=[(place(ps,B,fr[k-1]),(yaw,pitch,dist,0,3.1,-.4,28)) for k in f]
    cols=4 if len(shots)>4 else len(shots); W,H=(620,470); from PIL import Image
    rows=-(-len(shots)//cols); sheet=Image.new('RGB',(W*cols,H*rows))
    for i,(p,c) in enumerate(shots):
        stage.view(p,TMP,[c],size=(W,H),cols=1); sheet.paste(Image.open(TMP).convert('RGB'),((i%cols)*W,(i//cols)*H))
    os.remove(TMP); sheet.save(sys.argv[1]); print('drawn',sys.argv[1],len(shots))
