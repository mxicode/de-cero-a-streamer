"""pack.py <parts> <part> > build/kit_<part>.luau : the pieces of kit.py as a script for Roblox's cloud, which joins the bodies of every solid
and hands back a model file (../018_horse_track/assemble.luau; run by build.sh). <parts>, <part>: the list cut in so many pieces, and which one."""
import sys, os, base64, importlib.util, numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); OLD=os.path.join(HERE,'..','018_horse_track')
import kit
spec=importlib.util.spec_from_file_location('pack018',OLD+'/pack.py'); old=importlib.util.module_from_spec(spec); spec.loader.exec_module(old); rbxm=old.rbxm
if __name__=='__main__':
    parts,part=int(sys.argv[1]),int(sys.argv[2]); W=kit.everybody(); names=list(W)[part::parts]; items=[]; meta=[]; total=0
    for n in names:
        for s in W[n]():
            for b in s.bodies: q,at=old.centered(b); items.append(rbxm.solid(s.name,q,at,smooth=float(s.smooth)))
            c=(np.asarray(s.bodies[0]['C'],float).reshape(-1,3)[0]*255).round().astype(int); total+=s.tris()
            meta.append('{ model = "%s", name = "%s", bodies = %d, smooth = %d, paint = %s, material = "%s", color = Color3.fromRGB(%d, %d, %d), triangles = %d },'%(n,s.name,len(s.bodies),s.smooth,'true' if s.paint else 'false',s.material,*c,s.tris()))
    os.makedirs(HERE+'/build',exist_ok=True); f=HERE+'/build/raw_kit_%d.rbxm'%part; n=rbxm.write(f,items); data=base64.b64encode(open(f,'rb').read()).decode()
    print('local META = {\n\t'+'\n\t'.join(meta)+'\n}'); print('local DATA = "'+data+'"'); print(open(OLD+'/assemble.luau').read())
    print(part,len(names),'pieces',len(items),'bodies',total,'triangles',n,'bytes',file=sys.stderr)
