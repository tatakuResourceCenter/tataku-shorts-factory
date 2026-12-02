-- KStoMoon (단독 실행판): KeyframeSequence → Moon Animator 2 저장 파일
-- 사용: ReplicatedStorage에 ModuleScript "KStoMoon"으로 넣고
--   local K = require(game.ReplicatedStorage.KStoMoon)
--   for _, ks in ipairs(game.ReplicatedStorage.MocapAnims_CMU:GetChildren()) do
--     K.convert(ks, workspace.내리그, ks.Name); task.wait()
--   end
-- 대상 리그는 Motor6D R15(관절 15개)여야 한다. 프레임마다 가장 낮은 꼭짓점을 바닥에 맞춘다.
local M = {}
local HS = game:GetService("HttpService")
local function rot(c) return c - c.Position end

local function writeMoon(name, items, N)
	local ms = game.ServerStorage:FindFirstChild("MoonAnimator2Saves") or Instance.new("Folder", game.ServerStorage)
	ms.Name = "MoonAnimator2Saves"
	local o = ms:FindFirstChild(name) if o then o:Destroy() end
	local now = os.time()
	local it = {}
	for _, x in ipairs(items) do
		table.insert(it, {Path = {InstanceTypes = {"DataModel", "Workspace", "Model"}, ItemType = "Rig", InstanceNames = x.path}})
	end
	local sv = Instance.new("StringValue") sv.Name = name
	sv.Value = HS:JSONEncode({Information = {Created = now, ExportPriority = "Action", Modified = now, Length = N, Looped = false}, Items = it})
	for i, x in ipairs(items) do
		local fi = Instance.new("Folder", sv) fi.Name = tostring(i)
		local rig = Instance.new("Folder", fi) rig.Name = "Rig"
		for _, J in ipairs(x.joints) do
			local jf = Instance.new("Folder", rig) jf.Name = "_joint"
			local h = Instance.new("StringValue", jf) h.Name = "_hier" h.Value = J.hier
			local d = Instance.new("CFrameValue", jf) d.Name = "default" d.Value = J.default
			local kf = Instance.new("Folder", jf) kf.Name = "_keyframes"
			for f, T in pairs(J.frames) do
				local fr = Instance.new("Folder", kf) fr.Name = tostring(f)
				local vb = Instance.new("Folder", fr) vb.Name = "Values"
				local v = Instance.new("CFrameValue", vb) v.Name = "0" v.Value = J.default * T:Inverse()
			end
		end
	end
	sv.Parent = ms
	return sv
end

function M.convert(ks, rig, name)
	local motors = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then motors[d.Part1.Name] = d end
	end
	local low = math.huge
	for _, n in ipairs({"LeftFoot", "RightFoot"}) do local p = rig[n] low = math.min(low, p.Position.Y - p.Size.Y / 2) end
	local s = (rig.LowerTorso.Position.Y - low) / 3.23 -- rbxmx 이동량은 다리 길이 3.23 기준
	local function hier(p)
		local t = {}
		while p and p ~= rig.HumanoidRootPart and p:IsA("BasePart") do
			table.insert(t, 1, p.Name)
			local m = motors[p.Name] p = m and m.Part0
		end
		return table.concat(t, ".")
	end
	local J, N = {}, 0
	for _, kf in ipairs(ks:GetKeyframes()) do
		local f = math.floor(kf.Time * 60 + 0.5) N = math.max(N, f)
		for _, pose in ipairs(kf:GetDescendants()) do
			local m = pose:IsA("Pose") and motors[pose.Name]
			if m then
				local c = pose.CFrame
				local T = rot(m.C0):Inverse() * rot(c) * rot(m.C1)
				if pose.Name == "LowerTorso" then T = CFrame.new(rot(m.C0):Inverse() * (c.Position * s)) * T end
				J[pose.Name] = J[pose.Name] or {hier = hier(m.Part1), default = m.C1, frames = {}}
				J[pose.Name].frames[f] = T
			end
		end
	end
	-- 바닥 맞춤: 모든 파트 꼭짓점 중 가장 낮은 점 = 바닥 (점프 체공은 사라진다)
	local hrp = rig.HumanoidRootPart
	local rootJ = J.LowerTorso
	for f, Troot in pairs(rootJ.frames) do
		local cf = {}
		local function upd(p, pc)
			for n, mm in pairs(motors) do
				if mm.Part0 == p then
					local c = pc * mm.C0 * (J[n] and J[n].frames[f] or CFrame.new()) * mm.C1:Inverse()
					cf[n] = c upd(mm.Part1, c)
				end
			end
		end
		upd(hrp, hrp.CFrame)
		local lo = math.huge
		for n, c in pairs(cf) do
			local z = rig[n].Size / 2
			for _, a in ipairs({-1, 1}) do for _, b in ipairs({-1, 1}) do for _, e in ipairs({-1, 1}) do
				lo = math.min(lo, (c * Vector3.new(a * z.X, b * z.Y, e * z.Z)).Y)
			end end end
		end
		rootJ.frames[f] = CFrame.new(rot(motors.LowerTorso.C0):Inverse() * Vector3.new(0, low - lo, 0)) * Troot
	end
	local list = {}
	for _, j in pairs(J) do table.insert(list, j) end
	return writeMoon(name, {{path = {"game", "Workspace", rig.Name}, joints = list}}, N)
end

return M
