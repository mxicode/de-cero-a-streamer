"""pack.py <texas|sinaloa> > build_<look>.luau : the painted pieces of one horse as a script for Roblox's cloud, which puts them
together (assemble.luau) and hands back the finished model (map-edits/pipeline/luau_file.py)."""
import sys, os, base64, pickle, json, numpy as np
import dress, bones, rbxm, tack, horse as H
HERE=os.path.dirname(os.path.abspath(__file__))
def centered(q):
    P=np.asarray(q['P'],float); at=(P.min(0)+P.max(0))/2; F=np.asarray(q['F']).reshape(-1); C=np.asarray(q['C'],float)
    m=dict(P=(P-at).astype('f4'),N=np.asarray(q['N'],'f4'),U=np.zeros((0,2),'f4'),C=C.astype('f4'),pi=F,ni=F,ui=np.zeros(0,int),ci=np.arange(len(C)) if q['corner'] else F)
    P2=m['P']; mid=(P2.min(0)+P2.max(0))/2; m['P']=P2-mid; return m,at+mid
def lua(v): return 'V(%.4f, %.4f, %.4f)'%tuple(v)
if __name__=='__main__':
    look=sys.argv[1]; S=dress.shapes(); ps=dress.pieces(look,S); items=[]; meta=[]
    for q in ps:
        nb=int(q['bodies'].max())+1
        for b in range(nb):                              # one body each: the engine joins them
            f=q['bodies']==b; F=np.asarray(q['F'])[f]; used,inv=np.unique(F,return_inverse=True); C=q['C'][np.repeat(f,3)] if q['corner'] else q['C'][used]
            m,at=centered(dict(q,P=q['P'][used],N=q['N'][used],F=inv.reshape(-1,3),C=C)); items.append(rbxm.solid(q['name'],m,at-[0,bones.UP,0],smooth=float(q['smooth'])))
        at=(q['P'].min(0)+q['P'].max(0))/2-[0,bones.UP,0]
        meta.append('{ name = "%s", bone = "%s", material = "%s", smooth = %d, at = %s, triangles = %d, bodies = %d },'%(q['name'],q['bone'],q['material'],q['smooth'],lua(at),len(q['F']),nb))
    os.makedirs('build',exist_ok=True); n=rbxm.write('build/pieces_%s.rbxm'%look,items); data=base64.b64encode(open('build/pieces_%s.rbxm'%look,'rb').read()).decode()
    B=bones.bones(S); L=dress.LOOK[look]; up=np.array([0,bones.UP,0]); bit=tack.BIT-up
    print('local V = Vector3.new'); print('local LOOK = "%s"'%look)
    print('local META = {\n'+'\n'.join(meta)+'\n}'); print('local BONES = {\n'+'\n'.join('\t%s = %s,'%(k,lua(v)) for k,v in B.items())+'\n}')
    print('local BIT = '+lua(bit)); print('local STRAP = Color3.new(%.4f, %.4f, %.4f)'%tuple(L['strap']))
    print('local DATA = "'+data+'"'); print(open(os.path.join(HERE,'assemble.luau')).read())
    print(look,len(ps),'pieces',sum(len(q['F']) for q in ps),'triangles',n,'bytes',file=sys.stderr)
