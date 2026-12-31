"""is every body of every piece a clean solid? Roblox gives back a plain box for one with open edges, folded triangles or triangles that
cut through each other. check_solid.py [look]"""
import numpy as np, sys
def report(P,F):
    P=np.asarray(P,'f4').astype(float); F=np.asarray(F); e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); d={}
    for a,b in e: d[(a,b)]=d.get((a,b),0)+1
    open_=sum(1 for (a,b),n in d.items() if d.get((b,a),0)!=1 or n!=1)
    T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); A=np.linalg.norm(n,axis=1)/2; L=np.linalg.norm(T-np.roll(T,1,1),axis=2); h=2*A/np.maximum(L.max(1),1e-12)
    same=len(P)-len(np.unique(np.round(P,5),axis=0)); N=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-15)
    fe={}
    for i,(a,b,c) in enumerate(F):
        for x,y in((a,b),(b,c),(c,a)): fe[(x,y)]=i
    fold=[(i,fe[(b,a)]) for (a,b),i in fe.items() if a<b and (b,a) in fe and N[i]@N[fe[(b,a)]]<-.9]
    return dict(open=open_,least_height=float(h.min()),thin=int((h<1e-4).sum()),same_points=same,folded=len(fold)),fold
def crossings(P,F,most=10):
    P=np.asarray(P,'f4').astype(float); T=P[F]; lo,hi=T.min(1),T.max(1); hits=[]
    order=np.argsort(lo[:,0]); 
    for k in range(len(F)):
        c=np.where((lo<=hi[k]+1e-9).all(1)&(hi>=lo[k]-1e-9).all(1))[0]; c=c[c>k]
        if not len(c): continue
        sh=(F[c][:,:,None]==F[k][None,None,:]).any((1,2)); c=c[~sh]
        if not len(c): continue
        for a,b in((np.repeat([k],len(c)),c),(c,np.repeat([k],len(c)))): # edges of a against triangle b
            for q in range(3):
                p0,p1=T[a,q],T[a,(q+1)%3]; d=p1-p0; v0,v1,v2=T[b,0],T[b,1],T[b,2]; e1,e2=v1-v0,v2-v0; h=np.cross(d,e2); det=(e1*h).sum(1); ok=np.abs(det)>1e-14; f=np.where(ok,1/np.where(ok,det,1),0); s=p0-v0; u=f*(s*h).sum(1); g=np.cross(s,e1); v=f*(d*g).sum(1); t=f*(e2*g).sum(1)
                hit=ok&(u>1e-9)&(v>1e-9)&(u+v<1-1e-9)&(t>1e-9)&(t<1-1e-9)
                for i in np.where(hit)[0]: hits.append((k,int(c[i])))
    return hits
if __name__=='__main__':
    import dress; S=dress.shapes(); bad=0; seen=0
    for look in ('texas','sinaloa'):
        for q in dress.pieces(look,S):
            for b in range(int(q['bodies'].max())+1):
                f=q['bodies']==b; F=np.asarray(q['F'])[f]; used,inv=np.unique(F,return_inverse=True); P=np.asarray(q['P'])[used]; F=inv.reshape(-1,3); d,_=report(P,F); c=crossings(P,F); seen+=1
                if d['open'] or d['same_points'] or d['thin'] or c: bad+=1; print(look,q['name'],'body',b,len(F),d,'crossing',len(c))
    print(seen,'bodies,',bad,'not clean')
