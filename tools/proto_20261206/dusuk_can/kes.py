import numpy as np, wave, os, sys
sr=44100
w=wave.open("src.wav"); x=np.frombuffer(w.readframes(w.getnframes()),np.int16).astype(np.float64)/32768
h=220
def envl(sig):
    n=len(sig)//h
    e=np.sqrt(np.mean(sig[:n*h].reshape(n,h)**2,axis=1))
    k=np.hanning(9);k/=k.sum()
    return np.convolve(e,k,'same')
E=envl(x); R=sr/h
ZONES={"yavas":(34,56,.16,.34),"orta":(66,88,.15,.27),"hizli":(114,134,.11,.2),"cok_hizli":(158,180,.09,.16)}
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True)
for name,(a,b,dmin,dmax) in ZONES.items():
    s=E[int(a*R):int(b*R)]; th=0.12*s.max(); g=int(.035*R)
    pk=[i for i in range(g,len(s)-g) if s[i]>th and s[i]==s[i-g:i+g+1].max()]
    T=[a+i/R for i in pk]; V=[s[i] for i in pk]
    beats=[]
    for i in range(1,len(T)-2):
        d=T[i+1]-T[i]
        if dmin<d<dmax and T[i]-T[i-1]>d*1.15 and T[i+2]-T[i+1]>d*1.15:
            beats.append((T[i],T[i+1],T[i+2],V[i],V[i+1]))
    per=np.median(np.diff([q[0] for q in beats]))
    cand=[]
    for l,d,n,vl,vd in beats:
        p0=int((l-.14)*R); i0=p0+int(np.argmin(E[p0:int((l-.02)*R)]))
        e0=int((d+.06)*R); i1=e0+int(np.argmin(E[e0:int((n-.02)*R)]))
        i1=min(i1,int((d+.26)*R))
        cand.append((vl,vd,l,d,i0*h,i1*h,E[i0],E[i1]))
    score=lambda c:min(c[0],c[1]*1.5)-3*(c[6]+c[7])-.6*max(0,c[1]-c[0])
    cand.sort(key=score,reverse=True)
    sel=[]
    for c in cand:
        if all(abs(c[2]-q[2])>1.5*per for q in sel): sel.append(c)
        if len(sel)==3: break
    print(name,"beats",len(beats),"bpm %.0f"%(60/per),"lubdub %.3f"%np.median([q[1]-q[0] for q in beats]))
    for k,c in enumerate(sel):
        y=x[int((c[2]-.05)*sr):c[5]].copy()
        fi,fo=int(.012*sr),min(int(.07*sr),len(y)//4)
        y[:fi]*=.5-.5*np.cos(np.linspace(0,np.pi,fi)); y[-fo:]*=.5+.5*np.cos(np.linspace(0,np.pi,fo))
        y-=0
        g=min(.92/np.abs(y).max(), .34/max(c[0],c[1]))
        y*=g
        p=os.path.join(OUT,"kalp_%s_%d.wav"%(name,k+1))
        o=wave.open(p,"w");o.setnchannels(1);o.setsampwidth(2);o.setframerate(sr);o.writeframes((y*32767).astype(np.int16).tobytes());o.close()
        print("  ",k+1,"t=%.2f lub %.3f dub %.3f"%(c[2],c[0],c[1]),"len %.3f"%(len(y)/sr),"bas %.4f"%E[int((c[2]-.05)*R)],"gain %.1f dB"%(20*np.log10(g)),"pk %.2f rms %.3f"%(abs(y).max(),np.sqrt(np.mean(y**2))),"uc %.4f %.4f"%(c[6],c[7]))
