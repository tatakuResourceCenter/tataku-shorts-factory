-- ServerScriptService.RunTest (Script) : 캐릭터를 A↔B로 걷다 뛰게 하는 테스트 무대
-- 블렌더에서 만든 달리기(AnimSaves.yjm_run)가 있으면 그것을 쓰고, 없으면 기본 달리기.
local RS=game.ReplicatedStorage
if not RS:GetAttribute("RunTest") then return end
local c=workspace:WaitForChild("YJM_0613") -- 캐릭터 이름만 바꾸기
local h=c:WaitForChild("Humanoid"); local root=c.HumanoidRootPart
local A=Vector3.new(-50,0,-14); local B=Vector3.new(40,0,-14)
root.CFrame=CFrame.lookAt(A+Vector3.new(0,root.Position.Y,0),B+Vector3.new(0,root.Position.Y,0))
for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Anchored=false; pcall(function() p:SetNetworkOwner(nil) end) end end
local animator=h:FindFirstChildOfClass("Animator") or Instance.new("Animator",h)
local function load(id,pri) local a=Instance.new("Animation"); a.AnimationId="rbxassetid://"..id; local t=animator:LoadAnimation(a); t.Priority=pri; t.Looped=true; return t end
local idle=load(507766388,Enum.AnimationPriority.Idle)
local walk=load(913402848,Enum.AnimationPriority.Movement)
local run
do local ks=c:FindFirstChild("AnimSaves") and c.AnimSaves:FindFirstChild("yjm_run")
 if ks and RS:GetAttribute("UseBlenderRun")~=false then
  local id=game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(ks)
  local a=Instance.new("Animation"); a.AnimationId=id; run=animator:LoadAnimation(a); run.Priority=Enum.AnimationPriority.Movement; run.Looped=true
  print("RUNTEST using Blender run")
 else run=load(913376220,Enum.AnimationPriority.Movement) end end
idle:Play(0.2)
local RunS=game:GetService("RunService")
local function go(GOAL)
 walk:Play(0.3,0.001,1); run:Play(0.3,0.001,1)
 h:MoveTo(GOAL)
 local t0=os.clock()
 while true do
  RunS.Heartbeat:Wait()
  local t=os.clock()-t0
  local dist=(Vector3.new(root.Position.X,0,root.Position.Z)-GOAL).Magnitude
  h.WalkSpeed= dist<9 and math.max(0,dist*1.6) or math.min(22,6+t*14)
  local v=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude
  local rw=math.clamp((v-8)/8,0,1)
  walk:AdjustWeight(math.max(0.001,(1-rw)*math.clamp(v/3,0,1)),0.15); walk:AdjustSpeed(math.max(0.2,v/14.5))
  run:AdjustWeight(math.max(0.001,rw),0.15); run:AdjustSpeed(math.max(0.3,v/16))
  if (v<0.6 and t>1 and dist<1.5) or t>12 then break end
 end
 walk:Stop(0.35); run:Stop(0.35)
end
while RS:GetAttribute("RunTest") do
 task.wait(2); go(B); task.wait(2); go(A)
end
