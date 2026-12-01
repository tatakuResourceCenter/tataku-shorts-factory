import json,math,os,re
LEG=3.23
TREE={"LowerTorso":"HumanoidRootPart","UpperTorso":"LowerTorso","Head":"UpperTorso",
"LeftUpperArm":"UpperTorso","LeftLowerArm":"LeftUpperArm","LeftHand":"LeftLowerArm",
"RightUpperArm":"UpperTorso","RightLowerArm":"RightUpperArm","RightHand":"RightLowerArm",
"LeftUpperLeg":"LowerTorso","LeftLowerLeg":"LeftUpperLeg","LeftFoot":"LeftLowerLeg",
"RightUpperLeg":"LowerTorso","RightLowerLeg":"RightUpperLeg","RightFoot":"RightLowerLeg"}
kids={}
for c,p in TREE.items(): kids.setdefault(p,[]).append(c)
I=[[1,0,0],[0,1,0],[0,0,1]]
def q2m(q):
    w,x,y,z=q; n=math.sqrt(w*w+x*x+y*y+z*z); w,x,y,z=w/n,x/n,y/n,z/n
    return [[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]
def T(a): return [[a[j][i] for j in range(3)] for i in range(3)]
def mul(a,b): return [[sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
ref=[0]
def r(): ref[0]+=1; return "RBX%08X"%ref[0]
def cf(m,p):
    s='<CoordinateFrame name="CFrame"><X>%g</X><Y>%g</Y><Z>%g</Z>'%p
    for i in range(3):
        for j in range(3): s+='<R%d%d>%.4f</R%d%d>'%(i,j,m[i][j],i,j)
    return s+'</CoordinateFrame>'
def pose(part,fr,W,o):
    if part=="HumanoidRootPart": m=I; p=(0,0,0)
    else:
        m=W[part] if TREE[part]=="HumanoidRootPart" else mul(T(W[TREE[part]]),W[part])
        p=tuple(round(v*LEG,3) for v in fr["pos"]) if part=="LowerTorso" else (0,0,0)
    o.append('<Item class="Pose" referent="%s"><Properties><string name="Name">%s</string>%s<token name="EasingDirection">0</token><token name="EasingStyle">0</token><float name="Weight">1</float></Properties>'%(r(),part,cf(m,p)))
    for k in kids.get(part,[]): pose(k,fr,W,o)
    o.append('</Item>')
o=['<roblox version="4"><Item class="Folder" referent="%s"><Properties><string name="Name">MocapAnims_CMU</string></Properties>'%r()]
for fn in sorted(os.listdir("json")):
    d=json.load(open("json/"+fn)); nm=fn[:-5]
    o.append('<Item class="KeyframeSequence" referent="%s"><Properties><string name="Name">%s</string><bool name="Loop">false</bool><token name="Priority">2</token></Properties>'%(r(),nm))
    for i,fr in enumerate(d["frames"]):
        W={"HumanoidRootPart":I}
        for p in TREE: W[p]=q2m(fr[p])
        o.append('<Item class="Keyframe" referent="%s"><Properties><string name="Name">Keyframe</string><float name="Time">%.4f</float></Properties>'%(r(),i/d["fps"]))
        pose("HumanoidRootPart",fr,W,o); o.append('</Item>')
    o.append('</Item>')
o.append('</Item></roblox>')
open("MocapAnims_CMU.rbxmx","w").write("".join(o))
print(os.path.getsize("MocapAnims_CMU.rbxmx"))
