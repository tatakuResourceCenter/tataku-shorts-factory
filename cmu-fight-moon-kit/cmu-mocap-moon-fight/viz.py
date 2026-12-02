import json,sys,numpy as np,matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
def q2m(q):
    w,x,y,z=q;return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def skel(fr):
    W={k:q2m(v) for k,v in fr.items() if k!='pos'};hip=np.array([0,3.23,0])+np.array(fr['pos'])*3.23;S=[]
    up=hip+W['LowerTorso']@[0,0.4,0];neck=up+W['UpperTorso']@[0,1.6,0];head=neck+W['Head']@[0,1.2,0];S+=[(hip,up),(up,neck),(neck,head)]
    for s,sx in(('Left',-1),('Right',1)):
        sh=up+W['UpperTorso']@[sx*1.0,1.4,0];e=sh+W[s+'UpperArm']@[0,-1.3,0];h=e+W[s+'LowerArm']@[0,-1.2,0];hh=h+W[s+'Hand']@[0,-.5,0];S+=[(sh,e),(e,h),(h,hh),(up+W['UpperTorso']@[0,1.4,0],sh)]
        hp=hip+W['LowerTorso']@[sx*.5,-.2,0];k=hp+W[s+'UpperLeg']@[0,-1.5,0];a=k+W[s+'LowerLeg']@[0,-1.5,0];t=a+W[s+'Foot']@[0,-.2,-.6];S+=[(hp,k),(k,a),(a,t),(hip,hp)]
    return S
names=sys.argv[1:];fig,ax=plt.subplots(len(names),8,figsize=(16,2.4*len(names)))
for r,nm in enumerate(names):
    d=json.load(open(f'json/CMU_{nm}.json'));F=d['frames']
    for c in range(8):
        a=ax[r][c];fr=F[int(c*(len(F)-1)/7)]
        for p,q in skel(fr): a.plot([-p[0],-q[0]],[p[1],q[1]],'b-' if (p[0]+q[0])<0 else 'r-',lw=2)  # view from front (-Z): mirror x
        a.set_xlim(-5,5);a.set_ylim(-1,9);a.set_aspect('equal');a.axis('off');a.set_title(f'{nm} {c}',fontsize=7)
plt.tight_layout();plt.savefig('viz.png',dpi=60)
