"""Where each bone of the horse turns, in chassis space (y=0 is 1.35 above the ground) -> bones.json (the tests read it)"""
import json, pickle, numpy as np
import horse as H, tack
UP=1.35
def bones(S):
    b={'trunk':(0,3.72,0)}
    J=H.J; b['neck']=J['neck']; b['head']=J['head']
    for side,s in(('D',1),('I',-1)):
        for name,j in(('ear','ear'),('shoulder','shoulder'),('forearm','elbow'),('cannon','knee'),('hoof','fetlock'),('thigh','hip'),('gaskin','stifle'),('hcannon','hock'),('hhoof','hfetlock')): b[name+side]=J[j]*np.array([s,1,1])
        b['stirrup'+side]=tack.STIR*np.array([s,1,1])+np.array([.25*s,0,0])
    for i,q in enumerate(S['Crin']): b['mane%d'%(i+1)]=q[4]
    for i,q in enumerate(S['Cola']): b['tail%d'%(i+1)]=q[4]
    b['forelock']=S['Copete'][4]
    return {k:[round(float(v[0]),4),round(float(v[1])-UP,4),round(float(v[2]),4)] for k,v in b.items()}
if __name__=='__main__':
    S=pickle.load(open('build/shapes.pkl','rb')); B=bones(S); json.dump(B,open('bones.json','w'),indent=0); print(len(B),'joints -> bones.json')
