"""look.py <picture.png> <people.json of look.luau> [width height columns turn up] : draws them with the shapes Roblox made (build/kit_*.rbxm)"""
import sys, os, json, glob, struct, numpy as np
HERE=os.path.dirname(os.path.abspath(__file__))
for d in('019_arrancones','018_horse_track','017_horse'): sys.path.insert(0,os.path.join(HERE,'..',d))
from forge import *
import rbxm_read, readback as rb, solidmesh as sm, inspect
def refs(raw,n):
    u=np.array(rbxm_read.interleaved_u32(raw,n),np.int64); return np.cumsum((u>>1)^-(u&1))
def parents(path,child,parent):
    """for every `child` (in the order of the file): which one of the `parent`s it is in"""
    ids={}; up={}
    for name,raw in rbxm_read.chunks(path):
        if name==b'INST':
            sl=struct.unpack_from('<I',raw,4)[0]; n=struct.unpack_from('<I',raw,9+sl)[0]; ids[raw[8:8+sl].decode()]=refs(raw[13+sl:],n)
        elif name==b'PRNT': n=struct.unpack_from('<I',raw,1)[0]; up=dict(zip(refs(raw[5:5+4*n],n),refs(raw[5+4*n:],n)))
    where={r:i for i,r in enumerate(ids[parent])}; return [where[up[r]] for r in ids[child]]
def shapes():
    """kind/part -> points for a part of size 1, triangles, colors"""
    out={}
    for f in sorted(glob.glob(HERE+'/build/kit_*.rbxm')):
        shared,classes,counts,props=rbxm_read.load(f); K='PartOperation'; g=lambda c,k:(props[(c,k)][1],props[(c,k)][2]); G=lambda k:g(K,k)
        names=rb.strings(*g(K,'Name')); n=len(names); ini=rb.floats(*g(K,'InitialSize'),3); kinds=rb.strings(*g('Model','Name'))
        src=inspect.getsource(rb.load); a=src.index('ids='); expr=src[a+4:].split(';')[0].split('\n')[0]; ids=eval(expr,dict(rb.__dict__,g=G,n=n,rbxm_read=rbxm_read,props=props,shared=shared,np=np))
        own=parents(f,'PartOperation','Model')
        for i in range(n):
            m=sm.decode(shared[ids[i]]); P=m['P']/ini[i]; F=m['pi'].reshape(-1,3); c=m['C'][m['ci']][:,:3].reshape(-1,3,3)[:,0]; c=c/255. if c.max()>1.01 else c
            out[kinds[own[i]]+'/'+names[i]]=(P,F,c)
    return out
if __name__=='__main__':
    data=json.load(open(sys.argv[2])); o=sys.argv[3:]; W,H,COLS,TURN,HIGH=[float(o[i]) if i<len(o) else v for i,v in enumerate((300,380,8,-155,8))]
    K=shapes(); at=[]; cams=[]; lost=set()
    for i,q in enumerate(data):
        s=Solid('x',False,smooth=55); x=i*40
        for p in q['parts']:
            if p.get('piece') not in K: lost.add(str(p.get('piece'))+' '+p['name']); continue
            P,F,C=K[p['piece']]; c=p['at']; P=(P*np.array(p['size']))@np.array(c[3:]).reshape(3,3).T+np.array(c[:3]); C=np.round(C,3)
            if p['paint']: s.mesh(P,F,np.array(p['color']))
            else:
                for col in np.unique(C,axis=0): s.mesh(P,F[np.all(C==col,axis=1)],col)
        at.append((s,(x,0,0),0)); cams.append((TURN,HIGH,13.5,x,3.0,0,36))
    print(len(data),'people, not found:',lost or 'nothing'); draw(at,sys.argv[1],cams,size=(int(W),int(H)),cols=int(COLS),scale=1)
