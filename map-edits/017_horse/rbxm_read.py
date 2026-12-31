"""Reads the chunks of a Roblox model or place file (.rbxm, .rbxl): load(path) -> shared strings, classes, counts, properties"""
import struct, sys, lz4.block, zstandard, collections
def chunks(path):
    data = open(path,'rb').read()
    pos=32
    while True:
        name=data[pos:pos+4]; clen,ulen=struct.unpack_from('<II',data,pos+4); pos+=16
        raw=data[pos:pos+(clen or ulen)]; pos+=clen or ulen
        if clen:
            raw = zstandard.ZstdDecompressor().decompress(raw,max_output_size=ulen) if raw[:4]==b'\x28\xb5\x2f\xfd' else lz4.block.decompress(raw,uncompressed_size=ulen)
        yield name,raw
        if name==b'END\0': break
def interleaved_u32(raw,n):
    out=[]
    for i in range(n):
        out.append(raw[i]<<24|raw[n+i]<<16|raw[2*n+i]<<8|raw[3*n+i])
    return out
def load(path):
    shared=[]; classes={}; counts={}; props={}
    for name,raw in chunks(path):
        if name==b'SSTR':
            ver,n=struct.unpack_from('<II',raw,0); p=8
            for i in range(n):
                h=raw[p:p+16]; p+=16
                l,=struct.unpack_from('<I',raw,p); p+=4
                shared.append(raw[p:p+l]); p+=l
        elif name==b'INST':
            cid,sl=struct.unpack_from('<II',raw,0); classes[cid]=raw[8:8+sl].decode(); counts[cid]=struct.unpack_from('<I',raw,9+sl)[0]
        elif name==b'PROP':
            cid,sl=struct.unpack_from('<II',raw,0); props[(classes[cid],raw[8:8+sl].decode())]=(raw[8+sl],raw[9+sl:],counts[cid])
    return shared,classes,counts,props
