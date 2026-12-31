"""Writes a Roblox model file (.rbxm) from plain Python: parts whose shape is our own SolidMesh.
   write(path, items)   item = dict(cls='PartOperation', name=, parent=index or None, props={name:(type,value)})"""
import struct, numpy as np, hashlib, lz4.block
S,B,I,F,CF,EN,REF,V3,C3,I64,SH=0x01,0x02,0x03,0x04,0x10,0x12,0x13,0x0e,0x1a,0x1b,0x1c
def il(vals): # big-endian u32, byte-interleaved
    a=np.array([v&0xffffffff for v in vals],'>u4'); return a.view('u1').reshape(len(vals),4).T.tobytes()
def zz(v): return (v<<1)^(v>>31)
def rf(v): u=struct.unpack('<I',struct.pack('<f',v))[0]; return ((u<<1)|(u>>31))&0xffffffff
def string(s): s=s if isinstance(s,bytes) else s.encode(); return struct.pack('<I',len(s))+s
def refs(v):
    d=[];l=0
    for x in v: d.append(zz(x-l)); l=x
    return il(d)
def write(path,items):
    shared=[]; idx={}
    def share(b):
        if b not in idx: idx[b]=len(shared); shared.append(b)
        return idx[b]
    classes={}
    for n,it in enumerate(items): classes.setdefault(it['cls'],[]).append(n)
    chunks=[]
    for cid,(c,ns) in enumerate(classes.items()):
        chunks.append((b'INST',struct.pack('<I',cid)+string(c)+b'\0'+struct.pack('<I',len(ns))+refs(ns)))
    for cid,(c,ns) in enumerate(classes.items()):
        names={}
        for n in ns:
            for k,(t,v) in items[n]['props'].items(): names[k]=t
        names['Name']=S
        for k,t in names.items():
            vals=[(S,items[n]['name']) if k=='Name' else items[n]['props'][k] for n in ns] # (every part of a class has the same list)
            v=[x[1] for x in vals]
            if t==S: b=b''.join(string(x) for x in v)
            elif t==B: b=bytes(1 if x else 0 for x in v)
            elif t==I: b=il([zz(x) for x in v])
            elif t==F: b=il([rf(x) for x in v])
            elif t==EN: b=il(v)
            elif t==REF: b=refs(v)
            elif t==V3: b=b''.join(il([rf(float(x[a])) for x in v]) for a in range(3))
            elif t==C3: b=bytes(int(x[0]) for x in v)+bytes(int(x[1]) for x in v)+bytes(int(x[2]) for x in v)
            elif t==SH: b=il([share(x) for x in v])
            elif t==CF: b=b''.join(b'\x02' if x[1] is None else b'\0'+np.asarray(x[1],'<f4').tobytes() for x in v)+b''.join(il([rf(float(x[0][a])) for x in v]) for a in range(3))
            else: raise ValueError(t)
            chunks.append((b'PROP',struct.pack('<I',cid)+string(k)+bytes([t])+b))
    n=len(items); chunks.append((b'PRNT',b'\0'+struct.pack('<I',n)+refs(range(n))+refs([-1 if it.get('parent') is None else it['parent'] for it in items])))
    if shared: chunks.insert(0,(b'SSTR',struct.pack('<II',0,len(shared))+b''.join(hashlib.md5(x).digest()+string(x) for x in shared)))
    out=[b'<roblox!\x89\xff\r\n\x1a\n\0\0',struct.pack('<ii',len(classes),n),b'\0'*8]
    for name,raw in chunks:
        c=lz4.block.compress(raw,store_size=False,mode='high_compression'); out+=[name,struct.pack('<III',len(c),len(raw),0),c]
    end=b'</roblox>'; out+=[b'END\0',struct.pack('<III',0,len(end),0),end]
    data=b''.join(out); open(path,'wb').write(data); return len(data)
BLOCK=bytes.fromhex('43534750485300000000424c4f434b') # its hull is a plain box (these parts touch nothing)
def solid(name,mesh,at,rot=None,color=(163,162,165),material=272,smooth=60.,part_color=False,parent=None,transparency=0.,reflectance=0.,shadow=True,extra=None):
    """mesh = dict(P,N,U,C,pi,ni,ui,ci) around its own middle"""
    import solidmesh as sm
    lo,hi=np.asarray(mesh['P']).min(0),np.asarray(mesh['P']).max(0); size=hi-lo; assert np.abs(lo+hi).max()<1e-3,'not centered '+name
    p=dict(SolidMeshHolder=(SH,sm.encode(mesh)),PhysicalConfigData=(SH,BLOCK),size=(V3,size),InitialSize=(V3,size),CFrame=(CF,(at,rot)),Color3uint8=(C3,color),Material=(EN,material),
        UsePartColor=(B,part_color),SmoothingAngle=(F,smooth),OffCentered=(B,True),FormFactor=(EN,3),Anchored=(B,True),CanCollide=(B,False),CanTouch=(B,False),CanQuery=(B,False),Massless=(B,True),
        CastShadow=(B,shadow),Transparency=(F,transparency),Reflectance=(F,reflectance),RenderFidelity=(EN,0),TriangleCount=(I,len(mesh['pi'])//3),UnscaledVolume=(F,float(np.prod(size))*.5),
        TopSurface=(EN,0),BottomSurface=(EN,0))
    p.update(extra or {})
    return dict(cls='PartOperation',name=name,parent=parent,props=p)
