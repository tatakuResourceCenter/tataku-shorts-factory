import sys,glob,numpy as np;import os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));import bvh2json as b
for fn in sorted(glob.glob('CMU/*/*.bvh')):
    v,dt,dur=b.energy(fn);W=int(4.5/dt);s0=int(1.5/dt)
    c=np.convolve(v,np.ones(W),'valid');i=s0+int(np.argmax(c[s0:])) if len(c)>s0 else 0
    # activity segments (above 40% max smoothed)
    sm=np.convolve(v,np.ones(int(.5/dt))/int(.5/dt),'same');act=(sm>0.35*sm.max()).mean()
    print(f"{fn.split('/')[-1][:32]:34s} dur={dur:5.1f} best={i*dt:5.1f}-{i*dt+4.5:5.1f} active={act:.2f}")
