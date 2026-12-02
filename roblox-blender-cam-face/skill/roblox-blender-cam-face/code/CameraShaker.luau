-- ReplicatedStorage.CameraShaker (ModuleScript)
-- CameraShaker.new(renderPriority, callback(shakeCFrame)) ; :Start() :Stop()
-- :Shake(instance) one-shot ; :ShakeSustain(instance) ; :ShakeOnce(mag,rough,fadeIn,fadeOut,posInf,rotInf)
-- CameraShakeInstance.new(magnitude, roughness, fadeInTime, fadeOutTime)
--   .PositionInfluence (studs per magnitude) .RotationInfluence (degrees per magnitude)
local RunService=game:GetService("RunService")
local Inst={}; Inst.__index=Inst
function Inst.new(mag,rough,fadeIn,fadeOut)
 local s=setmetatable({},Inst)
 s.Magnitude=mag; s.Roughness=rough; s.fadeInDuration=fadeIn or 0; s.fadeOutDuration=fadeOut or 0
 s.PositionInfluence=Vector3.new(0.15,0.15,0.15); s.RotationInfluence=Vector3.new(1,1,1)
 s.tick=math.random()*1000; s.currentFade=(fadeIn and fadeIn>0) and 0 or 1
 s.sustain=(fadeIn and fadeIn>0) and true or false; s.oneShot=false; s.ScaleMagnitude=1; s.ScaleRoughness=1
 return s
end
function Inst:Update(dt)
 local t=self.tick
 local off=Vector3.new(math.noise(t,0)*0.5,math.noise(0,t)*0.5,math.noise(t,t)*0.5)
 if self.fadeInDuration>0 and self.sustain then
  if self.currentFade<1 then self.currentFade=math.min(1,self.currentFade+dt/self.fadeInDuration) end
 elseif self.fadeOutDuration>0 then
  self.currentFade=math.max(0,self.currentFade-dt/self.fadeOutDuration)
 end
 if self.sustain then self.tick+=dt*self.Roughness*self.ScaleRoughness else self.tick+=dt*self.Roughness*self.ScaleRoughness*self.currentFade end
 return off*self.Magnitude*self.ScaleMagnitude*self.currentFade
end
function Inst:StartFadeOut(t) if t==0 then self.currentFade=0 end self.fadeOutDuration=t; self.fadeInDuration=0; self.sustain=false end
function Inst:StartFadeIn(t) if t==0 then self.currentFade=1 end self.fadeInDuration=t or self.fadeInDuration; self.fadeOutDuration=0; self.sustain=true end
function Inst:IsDead() return (not self.sustain) and self.currentFade<=0 end

local Presets={
 Bump=function() local c=Inst.new(2.5,4,0.1,0.75); c.PositionInfluence=Vector3.new(0.15,0.15,0.15); c.RotationInfluence=Vector3.new(1,1,1); return c end,
 Explosion=function() local c=Inst.new(5,10,0,1.5); c.PositionInfluence=Vector3.new(0.25,0.25,0.25); c.RotationInfluence=Vector3.new(4,1,1); return c end,
 Earthquake=function() local c=Inst.new(0.6,3.5,2,10); c.PositionInfluence=Vector3.new(0.25,0.25,0.25); c.RotationInfluence=Vector3.new(1,1,4); return c end,
 BadTrip=function() local c=Inst.new(10,0.15,5,10); c.PositionInfluence=Vector3.new(0,0,0.15); c.RotationInfluence=Vector3.new(2,1,4); return c end,
 HandheldCamera=function() local c=Inst.new(1,0.25,5,10); c.PositionInfluence=Vector3.new(0,0,0); c.RotationInfluence=Vector3.new(1,0.5,0.5); return c end,
 Vibration=function() local c=Inst.new(0.4,20,2,2); c.PositionInfluence=Vector3.new(0,0.15,0); c.RotationInfluence=Vector3.new(1.25,0,4); return c end,
 RoughDriving=function() local c=Inst.new(1,2,1,1); c.PositionInfluence=Vector3.new(0,0,0); c.RotationInfluence=Vector3.new(1,1,1); return c end,
 -- ours: running camera operator (sustained) and footstep impact (one-shot)
 RunHandheld=function() local c=Inst.new(1,0.9,0.4,0.8); c.PositionInfluence=Vector3.new(0.05,0.06,0); c.RotationInfluence=Vector3.new(0.9,0.6,0.7); return c end,
 Footstep=function() local c=Inst.new(1,7,0.03,0.28); c.PositionInfluence=Vector3.new(0.01,0.09,0); c.RotationInfluence=Vector3.new(0.9,0.15,0.35); return c end,
}

local Shaker={}; Shaker.__index=Shaker
Shaker.CameraShakeInstance=Inst; Shaker.Presets=Presets
local id=0
function Shaker.new(priority,callback)
 id+=1
 return setmetatable({_p=priority,_cb=callback,_list={},_name="CameraShaker_"..id,_running=false},Shaker)
end
function Shaker:Start()
 if self._running then return end; self._running=true
 RunService:BindToRenderStep(self._name,self._p,function(dt) self._cb(self:_update(dt)) end)
end
function Shaker:Stop() if self._running then RunService:UnbindFromRenderStep(self._name); self._running=false end end
function Shaker:_update(dt)
 local pos,rot=Vector3.zero,Vector3.zero
 for i=#self._list,1,-1 do local c=self._list[i]
  if c:IsDead() then table.remove(self._list,i) else
   local o=c:Update(dt); pos+=o*c.PositionInfluence; rot+=o*c.RotationInfluence end
 end
 return CFrame.new(pos)*CFrame.fromOrientation(math.rad(rot.X),math.rad(rot.Y),math.rad(rot.Z))
end
function Shaker:Shake(c) c.sustain=false; c.currentFade=1; if c.fadeOutDuration<=0 then c.fadeOutDuration=0.5 end; c.fadeInDuration=0; table.insert(self._list,c); return c end
function Shaker:ShakeSustain(c) c.currentFade=0; c:StartFadeIn(c.fadeInDuration>0 and c.fadeInDuration or 0.2); table.insert(self._list,c); return c end
function Shaker:ShakeOnce(mag,rough,fi,fo,pi,ri) local c=Inst.new(mag,rough,fi,fo); if pi then c.PositionInfluence=pi end; if ri then c.RotationInfluence=ri end
 c.sustain=false; c.currentFade=1; table.insert(self._list,c); return c end
function Shaker:StopSustained(t) for _,c in ipairs(self._list) do if c.sustain then c:StartFadeOut(t or 1) end end end
return Shaker
