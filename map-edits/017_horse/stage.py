"""Draws pieces: view(pieces, out, cams): piece = dict(P,N,F,C[,ci per corner], rough, metal, m=4x4 or None)"""
import json,os,subprocess,base64,numpy as np
H=os.path.dirname(os.path.abspath(__file__)); THREE=os.environ.get('THREE',H+'/node_modules/three/build/three.module.js')   # npm package three; playwright does the drawing
def b64(a): return base64.b64encode(np.ascontiguousarray(a).astype('<f4').tobytes()).decode()
def view(pieces,out,cams,size=(900,640),cols=2,ground=0.,scale=1,bg='#9db6cc'):
    """cams: list of (yaw,pitch,dist,tx,ty,tz,fov)  yaw 0 = from behind, 90 = from its right side, 180 = from the front"""
    G=[]
    for q in pieces:
        P,N,F=np.asarray(q['P'],float),np.asarray(q['N'],float),np.asarray(q['F']); M=q.get('m')
        if M is not None: P=P@M[:3,:3].T+M[:3,3]; N=N@M[:3,:3].T
        C=np.asarray(q['C'],float); c=C if q.get('corner') else (C[F.reshape(-1)] if C.ndim==2 else np.tile(C,(F.size,1)))
        n=N if q.get('ncorner') else N[F.reshape(-1)]
        G.append(dict(v=b64(P[F.reshape(-1)]),n=b64(n),c=b64(c),r=q.get('rough',.5),m=q.get('metal',0.),t=q.get('t',0.)))
    C=[]
    for q in cams:
        yaw,pit,dist,tx,ty,tz,fov=q; y,p=np.radians(yaw),np.radians(pit); C.append(dict(p=[tx+dist*np.cos(p)*np.sin(y),ty+dist*np.sin(p),tz+dist*np.cos(p)*np.cos(y)],t=[tx,ty,tz],f=fov))
    W,Hh=size; rows=-(-len(C)//cols); html=H+'/_s%d.html'%os.getpid(); js=H+'/_s%d.js'%os.getpid()
    open(html,'w').write('''<html><body style="margin:0"><script type="module">
import * as T from \''''+THREE+'''\';
const G='''+json.dumps(G)+''',C='''+json.dumps(C)+''';
const r=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});r.setPixelRatio(%d);r.setSize(%d,%d);document.body.appendChild(r.domElement);r.shadowMap.enabled=true;r.shadowMap.type=T.PCFSoftShadowMap;r.toneMapping=T.ACESFilmicToneMapping;r.toneMappingExposure=.95;
const s=new T.Scene();s.background=new T.Color('%s');
const e=new T.Scene();const g=new T.SphereGeometry(50,32,24);const q=[];const a=g.attributes.position;for(let i=0;i<a.count;i++){const y=a.getY(i)/50;const c=y>0?new T.Color(0xa9c0d8).lerp(new T.Color(0x3f70ae),Math.pow(y,.6)):new T.Color(0x6e6a62);q.push(c.r,c.g,c.b)}g.setAttribute('color',new T.Float32BufferAttribute(q,3));e.add(new T.Mesh(g,new T.MeshBasicMaterial({vertexColors:true,side:T.BackSide})));
const pm=new T.PMREMGenerator(r);s.environment=pm.fromScene(e,0.02).texture;s.environmentIntensity=.8;
const d=new T.DirectionalLight(0xfff2e0,2.9);d.position.set(10,16,-8);d.castShadow=true;d.shadow.mapSize.set(4096,4096);d.shadow.bias=-.0004;d.shadow.normalBias=.02;const k=d.shadow.camera;k.left=-9;k.right=9;k.top=9;k.bottom=-9;k.far=60;s.add(d);
const b=x=>new Float32Array(Uint8Array.from(atob(x),q=>q.charCodeAt(0)).buffer);
for(const o of G){const m=new T.BufferGeometry();m.setAttribute('position',new T.BufferAttribute(b(o.v),3));m.setAttribute('normal',new T.BufferAttribute(b(o.n),3));const c=b(o.c);const t=new T.Color();for(let i=0;i<c.length;i+=3){t.setRGB(c[i],c[i+1],c[i+2],T.SRGBColorSpace);c[i]=t.r;c[i+1]=t.g;c[i+2]=t.b}m.setAttribute('color',new T.BufferAttribute(c,3));
const me=new T.Mesh(m,new T.MeshStandardMaterial({vertexColors:true,roughness:o.r,metalness:o.m,transparent:o.t>0,opacity:1-o.t}));me.castShadow=o.t<.5;me.receiveShadow=true;s.add(me);}
const pl=new T.Mesh(new T.PlaneGeometry(300,300),new T.MeshStandardMaterial({color:0x8a7f6c,roughness:1}));pl.rotation.x=-Math.PI/2;pl.position.y=%f;pl.receiveShadow=true;s.add(pl);
r.setScissorTest(true);r.autoClear=false;const W=%d,HH=%d,cols=%d,rows=%d;C.forEach((q,i)=>{const x=(i%%cols)*W,y=(rows-1-Math.floor(i/cols))*HH;const c=new T.PerspectiveCamera(q.f,W/HH,.1,400);c.position.set(...q.p);c.lookAt(...q.t);r.setViewport(x,y,W,HH);r.setScissor(x,y,W,HH);r.clear();r.render(s,c)});window.done=1;
</script></body></html>'''%(scale,W*cols,Hh*rows,bg,ground-.001,W,Hh,cols,rows))
    open(js,'w').write('''const {chromium}=require('playwright');(async()=>{const b=await chromium.launch({args:['--allow-file-access-from-files','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});const p=await b.newPage({viewport:{width:%d,height:%d},deviceScaleFactor:%d});p.on('pageerror',e=>console.log('ERR',e.message));await p.goto('file://%s');await p.waitForFunction('window.done===1',null,{timeout:90000});await p.screenshot({path:'%s'});await b.close()})()'''%(W*cols,Hh*rows,scale,html,out))
    r=subprocess.run(['node',js],capture_output=True,text=True); print((r.stdout+r.stderr).strip()[-500:] or 'drawn '+out); os.remove(html); os.remove(js)
