"""pack.py <props|people|horses> <parts> <part> > build/<name>.luau : the shapes as a script for Roblox's cloud, which joins the bodies of every
solid and hands back a model file (assemble.luau; run by build.sh). <parts>, <part>: the list cut in so many pieces, and which one of them."""
import sys, os, base64, numpy as np
from forge import *
import rbxm
HERE=os.path.dirname(os.path.abspath(__file__))
def centered(b):
    P=np.asarray(b['P'],float); F=np.asarray(b['F']); C=np.asarray(b['C'],float); at=(P.min(0)+P.max(0))/2
    T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N=np.zeros_like(P)
    for k in range(3): np.add.at(N,F[:,k],n)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12); Q=(P-at).astype('f4'); mid=(Q.min(0)+Q.max(0))/2; Q=Q-mid; F=F.reshape(-1)
    C=C[None] if C.ndim==1 else C
    return dict(P=Q,N=N.astype('f4'),U=np.zeros((0,2),'f4'),C=C.astype('f4'),pi=F,ni=F,ui=np.zeros(0,int),ci=np.zeros(len(F),int) if len(C)==1 else F),at+mid
if __name__=='__main__':
    what,parts,part=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
    if what=='props': import props; W=props.things()
    elif what=='people': import people; W={n:f() for n,f in people.everybody().items()}
    else: import horses; W=horses.statues()
    names=sorted(W,key=lambda n:-sum(len(s.bodies) for s in W[n])); names=names[part::parts]; items=[]; meta=[]
    for n in names:
        for s in W[n]:
            if not s.bodies: continue
            for b in s.bodies: m,at=centered(b); items.append(rbxm.solid(s.name,m,at,smooth=float(s.smooth)))
            c=(np.asarray(s.bodies[0]['C'],float).reshape(-1,3)[0]*255).round().astype(int)
            meta.append('{ model = "%s", name = "%s", bodies = %d, smooth = %d, paint = %s, material = "%s", color = Color3.fromRGB(%d, %d, %d), triangles = %d },'%(n,s.name,len(s.bodies),s.smooth,'true' if s.paint else 'false',s.material,*c,s.tris()))
    os.makedirs(HERE+'/build',exist_ok=True); f=HERE+'/build/raw_%s_%d.rbxm'%(what,part); n=rbxm.write(f,items); data=base64.b64encode(open(f,'rb').read()).decode()
    print('local META = {\n\t'+'\n\t'.join(meta)+'\n}'); print('local DATA = "'+data+'"'); print(open(HERE+'/assemble.luau').read())
    print(what,part,len(names),'models',len(items),'bodies',sum(s.tris() for k in names for s in W[k]),'triangles',n,'bytes',file=sys.stderr)
