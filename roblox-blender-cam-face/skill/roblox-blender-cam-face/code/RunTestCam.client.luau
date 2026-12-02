-- StarterPlayerScripts.RunTestCam (LocalScript) : 걸음걸이에 맞춰 따라가는 카메라
-- RS 속성 RunTest=true 일 때만 동작. ShakeScale(0~2)로 흔들림 세기 조절.
local RS=game.ReplicatedStorage
if not RS:GetAttribute("RunTest") then return end
local CameraShaker=require(RS:WaitForChild("CameraShaker"))
local P=CameraShaker.Presets
local cam=workspace.CurrentCamera
local c=workspace:WaitForChild("YJM_0613"); local root=c:WaitForChild("HumanoidRootPart"); local head=c:WaitForChild("Head") -- 캐릭터 이름만 바꾸기
local feet={c:WaitForChild("LeftFoot"),c:WaitForChild("RightFoot")}
local L=game.Lighting; local dof=L:FindFirstChildOfClass("DepthOfFieldEffect")
local shaker=CameraShaker.new(0,function() end)       -- updated manually below (no extra bind)
local hand=shaker:ShakeSustain(P.RunHandheld())        -- camera operator running alongside
local idleHand=shaker:ShakeSustain(P.HandheldCamera()) -- slow breathing drift (always)
idleHand.ScaleMagnitude=0.35
local pos; local cur=Vector3.zero
local lastY={0,0}; local dir={0,0}; local lastStep=0
game:GetService("RunService"):BindToRenderStep("RunTestCam",Enum.RenderPriority.Camera.Value+1,function(dt)
 cam.CameraType=Enum.CameraType.Scriptable; cam.FieldOfView=50
 local r=root.Position
 local v=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude
 local k=math.clamp(v/16,0,1.4)
 -- 1) operator shake grows with speed
 hand.ScaleMagnitude=0.15+0.85*k; hand.ScaleRoughness=0.6+0.8*k
 -- 2) footstep impact: foot reaches its lowest point while running
 for i,f in ipairs(feet) do
  local y=f.Position.Y; local d=(y>lastY[i]) and 1 or -1
  if dir[i]==-1 and d==1 and v>6 and (os.clock()-lastStep)>0.12 then
   local s=shaker:Shake(P.Footstep()); s.ScaleMagnitude=0.5+0.6*k; lastStep=os.clock()
  end
  dir[i]=d; lastY[i]=y
 end
 -- 3) head-follow, light
 local off=root.CFrame:PointToObjectSpace(head.Position)-Vector3.new(0,1.5,0)
 cur=cur:Lerp(Vector3.new(off.X*0.85,off.Y*0.45,off.Z*0.85),math.clamp(dt*18,0,1))
 local sway=root.CFrame:VectorToWorldSpace(cur)*0.2
 local want=Vector3.new(r.X-3,r.Y+1.6,r.Z+13)
 pos = pos and pos:Lerp(want,1-math.exp(-dt*5)) or want
 local base=CFrame.lookAt(pos,Vector3.new(r.X+1.5,r.Y+1.1,r.Z)+sway)
 local sh=shaker:_update(dt); local sc=RS:GetAttribute("ShakeScale") or 1
 cam.CFrame=base*CFrame.new():Lerp(sh,math.clamp(sc,0,1))*(sc>1 and CFrame.new():Lerp(sh,sc-1) or CFrame.new())
 if dof then dof.FocusDistance=(pos-r).Magnitude end
end)
