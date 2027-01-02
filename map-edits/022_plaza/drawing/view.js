// view.js <scene> <out prefix> W H day  name:x,y,z>tx,ty,tz:fov ...   pictures of what plaza.py wrote, with sun and shadows
// (SUN=x,y,z where the sun stands; MID=x,y,z and HALF: the piece of the world that gets shadows)
const http = require('http'), fs = require('fs'), path = require('path');
const { chromium } = require('playwright');
const [,, pre, out, W, H, light, ...cams] = process.argv;
const page_ = `<html><body style="margin:0"><canvas id=c></canvas><script>
const V=\`#version 300 es
in vec3 p;in vec3 n;in vec4 c;uniform mat4 m;uniform mat4 lm;uniform vec3 eye;out vec3 N;out vec4 C;out float D;out vec3 P;out vec4 L;
void main(){gl_Position=m*vec4(p,1.);N=n;C=c;P=p;D=distance(p,eye);L=lm*vec4(p+normalize(n)*.18,1.);}\`;
const F=\`#version 300 es
precision highp float;precision highp sampler2DShadow;in vec3 N;in vec4 C;in float D;in vec3 P;in vec4 L;uniform sampler2DShadow sm;uniform vec3 fog;uniform vec3 sun;uniform float mode;uniform float far;uniform vec3 eye;uniform float nt;uniform int ln;uniform vec4 lp[90];uniform vec3 lc[90];out vec4 o;
float shade(){vec3 q=L.xyz/L.w*.5+.5;if(q.x<0.||q.x>1.||q.y<0.||q.y>1.)return 1.;float s=0.;vec2 t=1./vec2(textureSize(sm,0));
for(int i=-2;i<=2;i++)for(int j=-2;j<=2;j++)s+=texture(sm,vec3(q.xy+vec2(float(i),float(j))*t*.8,q.z-.0006));return s/25.;}
void main(){vec3 n=normalize(N);if(dot(n,eye-P)<0.)n=-n;float l=max(dot(n,sun),0.)*shade();float up=n.y*.5+.5;
vec3 col=pow(C.rgb,vec3(2.1));float glow=mode>.5?0.:C.a;vec3 x=col*(mix(vec3(.30,.29,.28),vec3(.46,.54,.66),up)+vec3(1.16,1.06,.90)*l*1.05);
if(nt>.5){x=col*mix(vec3(.05,.055,.08),vec3(.09,.10,.155),up);for(int i=0;i<ln;i++){vec3 d=lp[i].xyz-P;float r=length(d);if(r<lp[i].w){float a=1.-r/lp[i].w;x+=col*lc[i]*a*a*(.25+.75*max(dot(n,d/max(r,.01)),0.))*1.5;}}}
x=mix(x,C.rgb*C.rgb*1.35,glow);
x=x/(1.+x*.12);x=pow(x,vec3(1./2.1));x=mix(x,fog,clamp(1.-exp(-pow(D/far,1.5)),0.,1.));o=vec4(x,mode>.5?C.a:1.);}\`;
const TV=\`#version 300 es
in vec3 p;in vec2 t;uniform mat4 m;out vec2 T;void main(){gl_Position=m*vec4(p,1.);T=t;}\`;
const TF=\`#version 300 es
precision highp float;in vec2 T;uniform sampler2D s;out vec4 o;void main(){o=texture(s,T);if(o.a<.05)discard;}\`;
const KV=\`#version 300 es
in vec2 p;out vec2 q;void main(){q=p;gl_Position=vec4(p,1.,1.);}\`;const KF=\`#version 300 es
precision highp float;in vec2 q;uniform vec3 x;uniform vec3 y;uniform vec3 z;uniform vec2 k;uniform vec3 sun;uniform float nt;out vec4 o;void main(){vec3 d=normalize(x*q.x*k.x+y*q.y*k.y-z);float h=clamp(d.y*1.5,0.,1.);vec3 c=mix(vec3(.80,.90,.97),vec3(.30,.56,.86),pow(h,.62));c+=vec3(1.,.9,.7)*pow(max(dot(d,normalize(sun)),0.),60.)*.25;if(d.y<0.)c=mix(vec3(.66,.80,.90),vec3(.17,.46,.62),1.-exp(d.y*9.));if(nt>.5)c=d.y<0.?vec3(.03,.05,.08):mix(vec3(.10,.12,.20),vec3(.02,.03,.08),pow(h,.5));o=vec4(c,1.);}\`;let kprog,kvao;const SV=\`#version 300 es
in vec3 p;uniform mat4 m;void main(){gl_Position=m*vec4(p,1.);}\`;const SF=\`#version 300 es
precision highp float;void main(){}\`;let sprog,stex,sfb;const SS=6144;let gl,prog,tprog,bufs={},signs=[],W,H,night,lamps=[],at_=[0,0,0];
function sh(v,f){const p=gl.createProgram();for(const [k,s] of [[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const x=gl.createShader(k);gl.shaderSource(x,s);gl.compileShader(x);if(!gl.getShaderParameter(x,gl.COMPILE_STATUS))throw gl.getShaderInfoLog(x);gl.attachShader(p,x)}gl.linkProgram(p);return p}
async function load(w,h,nt){W=w;H=h;night=nt;const c=document.getElementById('c');c.width=w;c.height=h;gl=c.getContext('webgl2',{antialias:true,preserveDrawingBuffer:true});prog=sh(V,F);tprog=sh(TV,TF);sprog=sh(SV,SF);kprog=sh(KV,KF);kvao=gl.createVertexArray();gl.bindVertexArray(kvao);{const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);const l=gl.getAttribLocation(kprog,'p');gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,2,gl.FLOAT,false,0,0)}stex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,stex);gl.texImage2D(gl.TEXTURE_2D,0,gl.DEPTH_COMPONENT24,SS,SS,0,gl.DEPTH_COMPONENT,gl.UNSIGNED_INT,null);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);sfb=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,sfb);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,stex,0);gl.bindFramebuffer(gl.FRAMEBUFFER,null);
const info=await (await fetch('/w.json')).json();lamps=info.lights||[];
for(const k of ['solid','glass']){const n=info[k];if(!n){bufs[k]=null;continue}const d=await (await fetch('/w.'+k)).arrayBuffer();const vao=gl.createVertexArray();gl.bindVertexArray(vao);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,d,gl.STATIC_DRAW);
const P=36*n;const at=(name,size,type,norm,off,stride)=>{const l=gl.getAttribLocation(prog,name);gl.enableVertexAttribArray(l);gl.vertexAttribPointer(l,size,type,norm,stride||0,off)};
at('p',3,gl.FLOAT,false,0);at('n',3,gl.FLOAT,false,P);
// color and glow are two arrays: put them together
const col=new Uint8Array(d,2*P,9*n),g=new Uint8Array(d,2*P+9*n,3*n),m=new Uint8Array(12*n);for(let i=0;i<3*n;i++){m[4*i]=col[3*i];m[4*i+1]=col[3*i+1];m[4*i+2]=col[3*i+2];m[4*i+3]=g[i]}
const b2=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b2);gl.bufferData(gl.ARRAY_BUFFER,m,gl.STATIC_DRAW);at('c',4,gl.UNSIGNED_BYTE,true,0);bufs[k]={vao,n};const sv=gl.createVertexArray();gl.bindVertexArray(sv);gl.bindBuffer(gl.ARRAY_BUFFER,b);const sl=gl.getAttribLocation(sprog,'p');gl.enableVertexAttribArray(sl);gl.vertexAttribPointer(sl,3,gl.FLOAT,false,0,0);bufs[k].sv=sv}
// signs. Face: 0 right 1 top 2 back 3 left 4 bottom 5 front
const ax=[[1,0,0],[0,1,0],[0,0,1],[-1,0,0],[0,-1,0],[0,0,-1]];
for(const t of info.texts){const s=t.s,f=t.f,n=ax[f];let u,v,w,h;if(f==5){u=[-1,0,0];v=[0,1,0];w=s[0];h=s[1]}else if(f==2){u=[1,0,0];v=[0,1,0];w=s[0];h=s[1]}else if(f==0){u=[0,0,-1];v=[0,1,0];w=s[2];h=s[1]}else if(f==3){u=[0,0,1];v=[0,1,0];w=s[2];h=s[1]}else if(f==1){u=[1,0,0];v=[0,0,-1];w=s[0];h=s[2]}else{u=[1,0,0];v=[0,0,1];w=s[0];h=s[2]}
const d=Math.abs(n[0])*s[0]/2+Math.abs(n[1])*s[1]/2+Math.abs(n[2])*s[2]/2+.03;const M=t.m;const wp=(a,b)=>{const l=[0,1,2].map(i=>n[i]*d+u[i]*a*w/2+v[i]*b*h/2);return [0,1,2].map(i=>t.p[i]+M[3*i]*l[0]+M[3*i+1]*l[1]+M[3*i+2]*l[2])};
const px=Math.min(64,1024/Math.max(w,h)),cw=Math.max(8,Math.round(w*px)),ch=Math.max(8,Math.round(h*px));const cv=document.createElement('canvas');cv.width=cw;cv.height=ch;const g=cv.getContext('2d');if(t.img){const im=new Image();im.src=t.img;await im.decode();g.drawImage(im,0,0,cw,ch)} // (a picture on a board: img = data URL, l = [])
const rows=t.l.length;t.l.forEach((l,i)=>{const own=l.r&&l.r[3]>0&&l.r[3]<.999,y0=own?ch*l.r[1]:ch*i/rows,hh=own?ch*l.r[3]:ch/rows,mx=own?cw*(l.r[0]+l.r[2]/2):cw/2,room=own?cw*l.r[2]:cw*.94;if(l.bt<.9){g.globalAlpha=1-l.bt;g.fillStyle='rgb('+l.b.map(x=>x*255)+')';g.fillRect(0,y0,cw,hh);g.globalAlpha=1}
g.fillStyle='rgb('+l.c.map(x=>x*255)+')';const lines=l.t.replace(/<[^>]*>/g,'').split('\\n');let fs_=hh/lines.length*.82;g.textAlign='center';g.textBaseline='middle';g.font='bold '+fs_+'px sans-serif';const wide=Math.max(...lines.map(x=>g.measureText(x).width));if(wide>room){fs_*=room/wide;g.font='bold '+fs_+'px sans-serif'}lines.forEach((x,j)=>g.fillText(x,mx,y0+hh*(j+.5)/lines.length))});
const q=[wp(-1,-1),wp(1,-1),wp(1,1),wp(-1,1)];const vao=gl.createVertexArray();gl.bindVertexArray(vao);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);const a=[];for(const [i,tu,tv] of [[0,0,1],[1,1,1],[2,1,0],[0,0,1],[2,1,0],[3,0,0]])a.push(...q[i],tu,tv);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(a),gl.STATIC_DRAW);
const lp=gl.getAttribLocation(tprog,'p'),lt=gl.getAttribLocation(tprog,'t');gl.enableVertexAttribArray(lp);gl.vertexAttribPointer(lp,3,gl.FLOAT,false,20,0);gl.enableVertexAttribArray(lt);gl.vertexAttribPointer(lt,2,gl.FLOAT,false,20,12);
const tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,cv);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);signs.push({vao,tex})}
return [gl.getError(),signs.length]}
function mul(a,b){const r=new Array(16).fill(0);for(let i=0;i<4;i++)for(let j=0;j<4;j++)for(let k=0;k<4;k++)r[4*j+i]+=a[4*k+i]*b[4*j+k];return r}
const sub=(a,b)=>a.map((x,i)=>x-b[i]),nrm=a=>{const l=Math.hypot(...a);return a.map(x=>x/l)},crs=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
function ortho(mid,dir,half,deep){let z=nrm(dir),x=nrm(crs([0,1,0],z)),y=crs(z,x);const e=mid;const v=[x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,e),-dot(y,e),-dot(z,e),1];const o=[1/half,0,0,0,0,1/half,0,0,0,0,-1/deep,0,0,0,0,1];return mul(o,v)}
function draw(eye,to,fov,sun,mid,half){at_=to;sun=nrm(sun);const lm=ortho(mid,sun,half,900);gl.bindFramebuffer(gl.FRAMEBUFFER,sfb);gl.viewport(0,0,SS,SS);gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.clear(gl.DEPTH_BUFFER_BIT);gl.enable(gl.POLYGON_OFFSET_FILL);gl.polygonOffset(1.5,3);gl.useProgram(sprog);gl.uniformMatrix4fv(gl.getUniformLocation(sprog,'m'),false,lm);{const q=sprog;gl.bindVertexArray(bufs.solid.sv);gl.drawArrays(gl.TRIANGLES,0,3*bufs.solid.n)}gl.disable(gl.POLYGON_OFFSET_FILL);gl.bindFramebuffer(gl.FRAMEBUFFER,null);const top=Math.abs(eye[0]-to[0])<.01&&Math.abs(eye[2]-to[2])<.01;let z=nrm(sub(eye,to)),x=crs([0,1,0],z);if(Math.hypot(...x)<1e-4)x=[1,0,0];x=nrm(x);const y=crs(z,x);const view=[x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,eye),-dot(y,eye),-dot(z,eye),1];
const f=1/Math.tan(fov*Math.PI/360),n=top?600:.8,r=top?9000:5000;const proj=[f*H/W,0,0,0,0,f,0,0,0,0,(r+n)/(n-r),-1,0,0,2*r*n/(n-r),0];const m=mul(proj,view);
const sky=night?[.05,.07,.12]:top?[.157,.431,.588]:[.78,.88,.96];gl.viewport(0,0,W,H);gl.clearColor(...sky,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);
if(!top){gl.disable(gl.DEPTH_TEST);gl.useProgram(kprog);const K=k=>gl.getUniformLocation(kprog,k);gl.uniform3f(K('x'),...x);gl.uniform3f(K('y'),...y);gl.uniform3f(K('z'),...z);gl.uniform2f(K('k'),W/H/f,1/f);gl.uniform3f(K('sun'),...sun);gl.uniform1f(K('nt'),night?1:0);gl.bindVertexArray(kvao);gl.drawArrays(gl.TRIANGLES,0,3);gl.enable(gl.DEPTH_TEST)}
gl.useProgram(prog);const U=k=>gl.getUniformLocation(prog,k);gl.uniformMatrix4fv(U('m'),false,m);gl.uniform3f(U('eye'),...eye);gl.uniform3f(U('fog'),...sky);gl.uniform3f(U('sun'),...sun);gl.uniform1f(U('nt'),night?1:0);
if(night){const q=[0,1,2].map(i=>eye[i]+(Math.max(-60,Math.min(60,at_[i]-eye[i]))));const near=lamps.map(l=>[Math.hypot(l[0]-q[0],l[1]-q[1],l[2]-q[2])-l[3],l]).sort((a,b)=>a[0]-b[0]).slice(0,90).map(e=>e[1]);gl.uniform1i(U('ln'),near.length);if(near.length){gl.uniform4fv(U('lp'),new Float32Array(near.flatMap(l=>l.slice(0,4))));gl.uniform3fv(U('lc'),new Float32Array(near.flatMap(l=>l.slice(4,7))))}}
gl.uniform1f(U('far'),top?1e9:2600);gl.uniformMatrix4fv(U('lm'),false,lm);gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,stex);gl.uniform1i(U('sm'),1);gl.activeTexture(gl.TEXTURE0);gl.uniform1f(U('mode'),0);gl.disable(gl.BLEND);
gl.viewport(0,0,W,H);if(bufs.solid){gl.bindVertexArray(bufs.solid.vao);gl.drawArrays(gl.TRIANGLES,0,3*bufs.solid.n)}
gl.useProgram(tprog);gl.uniformMatrix4fv(gl.getUniformLocation(tprog,'m'),false,m);gl.enable(gl.CULL_FACE);gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);for(const s of signs){gl.bindVertexArray(s.vao);gl.bindTexture(gl.TEXTURE_2D,s.tex);gl.drawArrays(gl.TRIANGLES,0,6)}gl.disable(gl.CULL_FACE);
if(bufs.glass){gl.useProgram(prog);gl.uniform1f(U('mode'),1);gl.enable(gl.BLEND);gl.depthMask(false);gl.bindVertexArray(bufs.glass.vao);gl.drawArrays(gl.TRIANGLES,0,3*bufs.glass.n);gl.depthMask(true);gl.disable(gl.BLEND)}
gl.finish();return gl.getError()}
</script></body></html>`;
(async () => {
  const server = http.createServer((q, r) => { if (q.url === '/') { r.setHeader('content-type', 'text/html'); r.end(page_); } else if (q.url.startsWith('/w.')) fs.createReadStream(pre + q.url.slice(2)).pipe(r); else { r.statusCode = 404; r.end(); } }).listen(0);
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage({ viewport: { width: +W, height: +H } });
  p.on('pageerror', e => console.log('page error', e.message || e)); p.on('console', m => console.log('page:', m.text()));
  await p.goto('http://127.0.0.1:' + server.address().port + '/');
  const r = await p.evaluate(([w, h, n]) => load(w, h, n), [+W, +H, light === 'night']);
  if (r[0]) console.log('gl error', r);
  for (const c of cams) {
    const [name, way, fov] = c.split(':'); const [a, t] = way.split('>').map(s => s.split(',').map(Number));
    const e = await p.evaluate(([a, t, f, sun, mid, half]) => draw(a, t, f, sun, mid, half), [a, t, +(fov || 60), (process.env.SUN || '-.55,1.05,-.62').split(',').map(Number), (process.env.MID || '670,0,150').split(',').map(Number), +(process.env.HALF || 330)]); if (e) console.log('gl error', e);
    await p.screenshot({ path: `${out}${name}.png` }); console.log(name);
  }
  await b.close(); server.close();
})().catch(e => { console.error(e); process.exit(1); });
