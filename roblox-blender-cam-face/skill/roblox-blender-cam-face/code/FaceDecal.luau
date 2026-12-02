-- 얼굴을 머리 곡면에 입히는 방식 (TalkLab에서 발췌, LocalScript 안에서 사용)
-- 원리: Head를 복제한 Eyes / Mouth 파트(투명, SpecialMesh 스케일 +0.6% / +1.2%)를 Head에 용접하고,
--       표정별 Decal(Face=Front)을 미리 전부 붙인 뒤 Transparency 0/1로만 바꾼다.
-- EYE / MOUTH = { 표정이름 = 이미지ID } 표 (ModuleScript SimpleFace 등에 둔다)
local function buildFace(C, EYE, MOUTH)
 local head=C.Head
 for _,d in ipairs(head:GetChildren()) do if d:IsA("Decal") then d.Transparency=1 end end -- 원래 얼굴 숨김
 local L={eye={},mouth={},cur={}}
 for i,kind in ipairs({"eye","mouth"}) do
  local old=C:FindFirstChild(kind=="eye" and "Eyes" or "Mouth"); if old then old:Destroy() end
  local p=head:Clone(); p.Name=(kind=="eye" and "Eyes" or "Mouth")
  for _,ch in ipairs(p:GetChildren()) do if not ch:IsA("SpecialMesh") then ch:Destroy() end end
  local m=p:FindFirstChildOfClass("SpecialMesh"); m.Scale=m.Scale*(1+0.006*i)  -- 눈 +0.6%, 입 +1.2%
  p.Transparency=1; p.CanCollide=false; p.CanQuery=false; p.Massless=true; p.Anchored=false; p.CFrame=head.CFrame; p.Parent=C
  local w=Instance.new("WeldConstraint",p); w.Part0=head; w.Part1=p
  local list={}
  for nm,id in pairs(kind=="eye" and EYE or MOUTH) do
   local d=Instance.new("Decal"); d.Name=nm; d.Face=Enum.NormalId.Front; d.Texture="rbxassetid://"..id; d.Transparency=1; d.ZIndex=i; d.Parent=p
   L[kind][nm]=d; table.insert(list,d)
  end
  game:GetService("ContentProvider"):PreloadAsync(list) -- 미리 불러와서 바꿀 때 비지 않게
 end
 -- 한 종류당 정확히 한 장만 보이게 (눈 두 겹·눈썹 겹침 방지)
 function L.show(kind,nm) if not L[kind][nm] then return end
  for k,d in pairs(L[kind]) do local want=(k==nm) and 0 or 1; if d.Transparency~=want then d.Transparency=want end end
  L.cur[kind]=nm end
 return L
end
-- 사용 예 (매 프레임):
--  눈: 대사 한 줄에 눈 1개. 2.5~5초마다 blink 0.12초. 새 표정 직후 1.3초는 깜빡이지 않음.
--  입: 말하는 동안 0.1초마다 {"ah","ah_small","oo","ah_small","ah","smile"} 순환, 0.62초마다 마지막 0.1초는 "flat"(단어 사이).
--  고개 숙임 방지: PreSimulation에서 Neck.Transform 피치를 -0.12~0.22, 요를 -0.35~0.35로 clamp.
return buildFace
