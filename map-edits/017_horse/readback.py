"""readback.py <model.rbxm> [look]: reads the finished model file as a player's phone would (place, size, own shape of every part)
and compares it with what was drawn. `load(path)` gives the pieces with their points in chassis space, ready to be drawn."""
import sys, struct, numpy as np, rbxm_read, solidmesh as sm
K='PartOperation'
def floats(raw,n,k):
    out=np.empty((n,k),'<f4')
    for a in range(k):
        r=raw[a*4*n:(a+1)*4*n]; b=np.frombuffer(r,'u1').reshape(4,n); u=(b[0].astype('u4')<<24)|(b[1].astype('u4')<<16)|(b[2].astype('u4')<<8)|b[3]
        u=(u>>1)|((u&1)<<31); out[:,a]=u.astype('<u4').view('<f4')
    return out
AX=[np.array(v,float) for v in((1,0,0),(0,1,0),(0,0,1),(-1,0,0),(0,-1,0),(0,0,-1))]
def cframes(raw,n):
    R=[];p=0
    for i in range(n):
        k=raw[p]; p+=1
        if k==0: R.append(np.frombuffer(raw[p:p+36],'<f4').reshape(3,3).astype(float)); p+=36
        else: a,b=AX[(k-1)//6],AX[(k-1)%6]; R.append(np.stack([a,b,np.cross(a,b)],1))
    return R,floats(raw[p:],n,3).astype(float)
def strings(raw,n):
    out=[];p=0
    for i in range(n): l,=struct.unpack_from('<I',raw,p); p+=4; out.append(raw[p:p+l].decode('utf8','replace')); p+=l
    return out
def load(path):
    shared,classes,counts,props=rbxm_read.load(path); g=lambda k:(props[(K,k)][1],props[(K,k)][2]); names=strings(*g('Name')); n=len(names); R,at=cframes(*g('CFrame')); size=floats(*g('size'),3); ini=floats(*g('InitialSize'),3); ids=rbxm_read.interleaved_u32(*g('SolidMeshHolder')); out={}
    smooth=floats(*g('SmoothingAngle'),1)[:,0]; mat=rbxm_read.interleaved_u32(*g('Material')); pc=g('UsePartColor')[0]; vol=floats(*g('UnscaledVolume'),1)[:,0]
    for i in range(n):
        m=sm.decode(shared[ids[i]]); P=(m['P']*(size[i]/ini[i]))@R[i].T+at[i]; N=m['N']@R[i].T
        out[names[i]]=dict(name=names[i],P=P,N=N,C=m['C'],pi=m['pi'],ni=m['ni'],ci=m['ci'],at=at[i],size=size[i],smooth=smooth[i],material=mat[i],part_color=bool(pc[i]),volume=float(vol[i]))
    return out
def corners(q): F=q['pi'].reshape(-1,3); return q['P'][F],q['N'][q['ni']].reshape(-1,3,3),q['C'][q['ci']].reshape(-1,3,q['C'].shape[1])
if __name__=='__main__':
    import dress, bones
    from scipy.spatial import cKDTree
    M=load(sys.argv[1]); look=sys.argv[2]; S=dress.shapes(); up=np.array([0,bones.UP,0]); worst=0
    print('%-12s %6s %6s  %9s %9s  %8s %8s %6s'%('piece','drawn','file','box diff','far point','normal','color','volume'))
    for q in dress.pieces(look,S):
        m=M.pop(q['name']); T,TN,TC=corners(m); P=np.asarray(q['P'])-up; lo,hi=P.min(0),P.max(0); a,b=T.reshape(-1,3).min(0),T.reshape(-1,3).max(0); box=max(np.abs(lo-a).max(),np.abs(hi-b).max())
        # every corner in the file against the closest drawn corner: normal and color
        F=np.asarray(q['F']); DP=P[F].reshape(-1,3); DN=np.asarray(q['N'])[F].reshape(-1,3); DC=(np.asarray(q['C']) if q['corner'] else np.asarray(q['C'])[F].reshape(-1,3)); t=cKDTree(DP); d,j=t.query(T.reshape(-1,3)); on=d<1e-3
        ang=np.degrees(np.arccos(np.clip((TN.reshape(-1,3)[on]*DN[j[on]]).sum(1),-1,1))); col=np.abs(TC.reshape(-1,TC.shape[2])[on][:,:3]-DC[j[on]]).max(1)
        print('%-12s %6d %6d  %9.4f %9.3f  %7.1f%% %7.1f%% %6.3f %s'%(q['name'],len(F),len(T),box,d.max(),100*(ang>12).mean(),100*(col>.03).mean(),m['volume'],'PART COLOR' if m['part_color'] else '')); worst=max(worst,box)
    print('largest difference of a bounding box %.4f; left over:'%worst,list(M))
