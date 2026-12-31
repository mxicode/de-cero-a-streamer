"""Roblox's SolidMesh (what a PartOperation keeps in SolidMeshHolder): read and write.
   P points, N normals, U uvs, C colors 0..1; pi, ni, ui, ci: which of them each corner of each triangle uses (ui may be empty)"""
import struct, numpy as np
def decode(d):
    assert d[:2]==b'\x03\x01', d[:4]
    l1,z,l2=struct.unpack_from('<III',d,2); assert l1==l2==len(d)-14 and z==0,(l1,z,l2,len(d))
    assert d[14:23]==b'SolidMesh'; ver,=struct.unpack_from('<I',d,23); o=27
    def arr(o,k):
        n,=struct.unpack_from('<Q',d,o); o+=8
        return np.frombuffer(d,'<f4',n*k,o).reshape(-1,k).copy(),o+4*n*k
    def idx(o):
        n,=struct.unpack_from('<Q',d,o); o+=8; out=np.empty(n,np.int64); v=0
        for i in range(n):
            b=d[o]; o+=1
            if b<64: v+=b
            elif b<128: v+=b-128
            else:
                s=((b-128)<<16)|(d[o]<<8)|d[o+1]; o+=2
                v+=s-(1<<23) if s>=1<<22 else s
            out[i]=v
        return out,o
    m={'version':ver}
    m['P'],o=arr(o,3); m['N'],o=arr(o,3); m['U'],o=arr(o,2); m['C'],o=arr(o,3)
    for k in('pi','ni','ui','ci'): m[k],o=idx(o)
    assert o==len(d)
    return m
def encode(m):
    out=[b'SolidMesh',struct.pack('<I',m.get('version',0))]
    for k in('P','N','U','C'):
        a=np.asarray(m[k],'<f4'); out+= [struct.pack('<Q',len(a)),a.tobytes()]
    for k in('pi','ni','ui','ci'):
        a=np.asarray(m[k],np.int64); out.append(struct.pack('<Q',len(a))); b=bytearray(); v=0
        for x in a.tolist():
            s=x-v; v=x
            if 0<=s<64: b.append(s)
            elif -64<=s<0: b.append(s+128)
            else:
                s&=(1<<23)-1; b+=bytes([128|(s>>16),(s>>8)&255,s&255])
        out.append(bytes(b))
    body=b''.join(out)
    return b'\x03\x01'+struct.pack('<III',len(body),0,len(body))+body
