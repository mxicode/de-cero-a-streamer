"""pack.py <cars|gente|cosas> <parts> <part> > build/<name>.luau : the shapes as a script for Roblox's cloud, which joins the bodies of every solid and
hands back a model file (../018_horse_track/assemble.luau; run by build.sh). <parts>, <part>: the list cut in so many pieces, and which one of them."""
import sys, os, base64, importlib, importlib.util, numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); OLD=os.path.join(HERE,'..','018_horse_track')
from carkit import *
spec=importlib.util.spec_from_file_location('pack018',OLD+'/pack.py'); old=importlib.util.module_from_spec(spec); spec.loader.exec_module(old); rbxm=old.rbxm
if __name__=='__main__':
    what,parts,part=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); m=importlib.import_module(what)
    F=m.CARS if what=='cars' else m.THINGS if what=='cosas' else m.everybody()
    order=sorted(F,key=lambda n:list(F).index(n)); names=order[part::parts]; W={n:F[n]() for n in names}; items=[]; meta=[]
    for n in names:
        for s in W[n]:
            if not s.bodies: continue
            for b in s.bodies:
                for P,F in [(b['P'],b['F'])]+b.get('ways',[]): q,at=old.centered(dict(P=P,F=F,C=b['C'])); items.append(rbxm.solid(s.name,q,at,smooth=float(s.smooth)))
            c=(np.asarray(s.bodies[0]['C'],float).reshape(-1,3)[0]*255).round().astype(int)
            meta.append('{ model = "%s", name = "%s", bodies = %d, ways = {%s}, smooth = %d, paint = %s, material = "%s", color = Color3.fromRGB(%d, %d, %d), triangles = %d },'%(n,s.name,len(s.bodies),','.join(str(1+len(b.get('ways',[]))) for b in s.bodies),s.smooth,'true' if s.paint else 'false',s.material,*c,s.tris()))
    os.makedirs(HERE+'/build',exist_ok=True); f=HERE+'/build/raw_%s_%d.rbxm'%(what,part); n=rbxm.write(f,items); data=base64.b64encode(open(f,'rb').read()).decode()
    print('local META = {\n\t'+'\n\t'.join(meta)+'\n}'); print('local DATA = "'+data+'"'); print(open(OLD+'/assemble.luau').read())
    print(what,part,len(names),'models',len(items),'bodies',sum(s.tris() for k in names for s in W[k]),'triangles',n,'bytes',file=sys.stderr)
