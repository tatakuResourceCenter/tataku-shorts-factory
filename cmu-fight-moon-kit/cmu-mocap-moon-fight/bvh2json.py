import sys,os,json,math
import numpy as np
def rot(axis,deg):
    a=math.radians(deg);c,s=math.cos(a),math.sin(a)
    if axis=='X': return np.array([[1,0,0],[0,c,-s],[0,s,c]])
    if axis=='Y': return np.array([[c,0,s],[0,1,0],[-s,0,c]])
    return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def parse(fn):
    L=open(fn).read().split('\n');i=0;joints=[];stack=[];cur=None
    while True:
        t=L[i].split();i+=1
        if not t: continue
        if t[0] in('ROOT','JOINT'):
            j={'name':t[1],'parent':stack[-1] if stack else None,'ch':[],'kids':[]};joints.append(j);cur=j
            if j['parent'] is not None: joints[j['parent']]['kids'].append(len(joints)-1)
        elif t[0]=='End':
            cur={'name':None};
        elif t[0]=='{':
            stack.append(len(joints)-1 if cur is not None and cur.get('name') else -1)
        elif t[0]=='}':
            stack.pop(); stack[:]=[s for s in stack]  # noop
        elif t[0]=='OFFSET':
            if cur.get('name'): cur['off']=np.array(list(map(float,t[1:4])))
            else: joints[[k for k in stack if k!=-1][-1]].setdefault('end',np.array(list(map(float,t[1:4]))))
        elif t[0]=='CHANNELS': cur['ch']=t[2:]
        elif t[0]=='MOTION': break
    # fix parents (stack had -1 for end sites)
    nf=int(L[i].split()[1]);ft=float(L[i+1].split()[2]);i+=2
    data=np.array([list(map(float,l.split())) for l in L[i:i+nf] if l.strip()])
    return joints,data,ft
def fk(joints,row):
    G={};P={};k=0
    for idx,j in enumerate(joints):
        R=np.eye(3);pos=np.zeros(3)
        for c in j['ch']:
            v=row[k];k+=1
            if c.endswith('position'): pos['XYZ'.index(c[0])]=v
            else: R=R@rot(c[0],v)
        if j['parent'] is None: G[idx]=R;P[idx]=pos+j['off']
        else:
            p=j['parent'];G[idx]=G[p]@R;P[idx]=P[p]+G[p]@j['off']
    return G,P
M=np.diag([-1.,1,-1])
def shortest(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=np.dot(a,b)
    if np.linalg.norm(v)<1e-8: return np.eye(3)
    vx=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]])
    return np.eye(3)+vx+vx@vx*(1/(1+c))
def m2q(m):
    t=m.trace()
    if t>0: s=math.sqrt(t+1)*2;w=.25*s;x=(m[2,1]-m[1,2])/s;y=(m[0,2]-m[2,0])/s;z=(m[1,0]-m[0,1])/s
    elif m[0,0]>m[1,1] and m[0,0]>m[2,2]: s=math.sqrt(1+m[0,0]-m[1,1]-m[2,2])*2;w=(m[2,1]-m[1,2])/s;x=.25*s;y=(m[0,1]+m[1,0])/s;z=(m[0,2]+m[2,0])/s
    elif m[1,1]>m[2,2]: s=math.sqrt(1+m[1,1]-m[0,0]-m[2,2])*2;w=(m[0,2]-m[2,0])/s;x=(m[0,1]+m[1,0])/s;y=.25*s;z=(m[1,2]+m[2,1])/s
    else: s=math.sqrt(1+m[2,2]-m[0,0]-m[1,1])*2;w=(m[1,0]-m[0,1])/s;x=(m[0,2]+m[2,0])/s;y=(m[1,2]+m[2,1])/s;z=.25*s
    q=[w,x,y,z]
    if w<0: q=[-v for v in q]
    return [round(v,4) for v in q]
MAP={'LowerTorso':('hip',None),'UpperTorso':('chest',None),'Head':('head',None)}
for S,s in(('Left','l'),('Right','r')):
    MAP[S+'UpperArm']=(s+'Shldr',s+'ForeArm');MAP[S+'LowerArm']=(s+'ForeArm',s+'Hand');MAP[S+'Hand']=(s+'Hand',s+'Mid1')
    MAP[S+'UpperLeg']=(s+'Thigh',s+'Shin');MAP[S+'LowerLeg']=(s+'Shin',s+'Foot');MAP[S+'Foot']=(s+'Foot',None)
def convert(fn,t0,t1,fps,out):
    joints,data,ft=parse(fn);ix={j['name']:i for i,j in enumerate(joints)}
    A={}
    for part,(src,ch) in MAP.items():
        A[part]=shortest(np.array([0,-1.,0]),M@joints[ix[ch]]['off']) if ch else np.eye(3)
    hipH=data[0][1]  # frame0 standing T-pose hip height
    # clamp: if frame0 not tpose, estimate from leg chain
    legH=-(joints[ix['rThigh']]['off'][1]+joints[ix['rShin']]['off'][1]+joints[ix['rFoot']]['off'][1]+joints[ix['rFoot']]['end'][1]+joints[ix['rButtock']]['off'][1])
    n=len(data);f0=int(t0/ft);f1=min(n-1,int(t1/ft));step=1/(fps*ft)
    G0,P0=fk(joints,data[f0]);fw=G0[ix['hip']]@np.array([0,0,1.]);yaw=math.atan2(fw[0],fw[2])
    Y=rot('Y',-math.degrees(yaw));base=P0[ix['hip']].copy()
    frames=[];k=f0
    while k<=f1:
        G,P=fk(joints,data[int(round(k))]);fr={}
        for part,(src,ch) in MAP.items():
            W=M@(Y@G[ix[src]])@M.T; fr[part]=m2q(W@A[part])
        d=Y@(P[ix['hip']]-base); d[1]=P[ix['hip']][1]-legH
        fr['pos']=[round(v/legH,4) for v in (M@d)]
        frames.append(fr);k+=step
    json.dump({'fps':fps,'frames':frames},open(out,'w'))
    return len(frames)
def energy(fn):
    joints,data,ft=parse(fn);ix={j['name']:i for i,j in enumerate(joints)}
    pts=[]
    for r in data[::4]:
        G,P=fk(joints,r);pts.append(np.concatenate([P[ix[n]]-P[ix['hip']] for n in('lHand','rHand','lFoot','rFoot')]))
    pts=np.array(pts);v=np.linalg.norm(np.diff(pts,axis=0),axis=1);return v,ft*4,len(data)*ft
if __name__=='__main__':
    print(energy(sys.argv[1])[2])
