--!strict
-- Aiming, shooting and swinging, with help for touch and controller.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local remotes = SkyTree:WaitForChild("Remotes")
local weaponsRemote = remotes:WaitForChild("Weapons", 60) :: RemoteEvent
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()

local WeaponView = require(script.Parent.WeaponView)

local Aiming = {}

-- using a weapon (tools with the attribute "Weapon")
local function screenAssist(aim: Vector3): Vector3
	-- a dummy / player / my bug close to where you clicked on screen: aim at it
	local pos = UserInputService:GetMouseLocation()
	local best, bestD = nil, 70
	local function try(p: Vector3)
		local sp, on = camera:WorldToViewportPoint(p)
		if on then
			local d = (Vector2.new(sp.X, sp.Y) - pos).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	local f = workspace:FindFirstChild("RagdollDummies")
	for _, d in f and f:GetChildren() or {} do
		local t = d:FindFirstChild("UpperTorso")
		if t then
			try(t.Position)
		end
	end
	for _, o in Players:GetPlayers() do
		local r = o ~= player and o.Character and o.Character:FindFirstChild("HumanoidRootPart")
		if r then
			try(r.Position)
		end
	end
	local bugs = workspace:FindFirstChild("SkyTreeBugs")
	local now = workspace:GetServerTimeNow()
	for _, b in bugs and bugs:GetChildren() or {} do
		if b:GetAttribute("Owner") == player.UserId then
			local bp = BugPath.Position(b, now)
			if bp then
				try(bp)
			end
		end
	end
	return best or aim
end

local swingTrack: AnimationTrack? = nil
local function playSwing()
	local _, hum = WeaponView.charParts()
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local P = WeaponView.RC.Anims and WeaponView.RC.Anims.Punch
	if not (animator and P) then
		return
	end
	if not swingTrack or swingTrack.Parent == nil then
		local a = Instance.new("Animation")
		a.AnimationId = P.Id
		local ok, tr = pcall(animator.LoadAnimation, animator, a)
		if not ok then
			return
		end
		swingTrack = tr
		tr.Priority = Enum.AnimationPriority.Action2
	end
	local tr = swingTrack :: AnimationTrack
	tr:Play(0.05, 1, P.Speed)
	tr.TimePosition = P.Right[1]
	local stamp = os.clock()
	tr:SetAttribute("Stamp", stamp)
	task.delay((P.Right[2] - P.Right[1]) / P.Speed, function()
		if tr:GetAttribute("Stamp") == stamp then
			tr:Stop(0.12)
		end
	end)
end
player.CharacterAdded:Connect(function()
	swingTrack = nil
end)

function Aiming.sound(id: string, at: Vector3, vol: number, speed: number?)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = speed or 1
	s.RollOffMaxDistance = 220
	s.Parent = a
	s:Play()
	Debris:AddItem(a, 4)
end
function Aiming.pick(list: { string }?): string
	if not list or #list == 0 then
		return ""
	end
	return list[math.random(1, #list)]
end

local lastUse = {}
local function useWeapon(tool: Tool)
	local key = tool:GetAttribute("Weapon")
	local w = typeof(key) == "string" and WeaponView.W[key]
	local char, hum, root = WeaponView.charParts()
	if not (w and char and hum and root) or hum.Health <= 0 or player:GetAttribute("RagdollBusy") then
		return
	end
	if os.clock() - (lastUse[key] or 0) < (w.Cooldown or 0.5) then
		return
	end
	lastUse[key] = os.clock()
	if key == "Axe" then
		-- the swing: like the bat, the client says what it touched
		playSwing()
		Aiming.sound(Aiming.pick(WeaponView.RC.Sfx.Swing), root.Position, 0.5, 0.8)
		task.delay(0.12, function()
			if not root.Parent then
				return
			end
			local look = root.CFrame.LookVector
			local center = root.Position + look * w.Reach + Vector3.new(0, 0.4, 0)
			-- my bugs first
			local bugs = workspace:FindFirstChild("SkyTreeBugs")
			local now = workspace:GetServerTimeNow()
			for _, b in bugs and bugs:GetChildren() or {} do
				if b:GetAttribute("Owner") == player.UserId then
					local bp = BugPath.Position(b, now)
					if bp and (bp - center).Magnitude <= w.Radius + 3 then
						weaponsRemote:FireServer("Melee", "Axe", b)
						return
					end
				end
			end
			local include: { Instance } = {}
			local f = workspace:FindFirstChild("RagdollDummies")
			if f then
				table.insert(include, f)
			end
			local chars = {}
			for _, o in Players:GetPlayers() do
				if o ~= player and o.Character then
					table.insert(include, o.Character)
					chars[o.Character] = true
				end
			end
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = include
			-- the limb nearest the blade wins (so you chop what you aimed at)
			local bestM, bestP, bestD = nil, nil, math.huge
			for _, p in workspace:GetPartBoundsInRadius(center, w.Radius, params) do
				local m = p:FindFirstAncestorOfClass("Model")
				while m and m.Parent and m.Parent ~= f and m.Parent:IsA("Model") and not chars[m] do
					m = m.Parent :: Model
				end
				if
					m
					and (m.Parent == f or chars[m])
					and p.Parent == m
					and p.Name ~= "HumanoidRootPart"
					and p.Transparency < 1
				then
					local d = (p.Position - center).Magnitude
					if d < bestD then
						bestM, bestP, bestD = m, p, d
					end
				end
			end
			if bestM and bestP then
				weaponsRemote:FireServer("Melee", "Axe", bestM, bestP.Name)
			end
		end)
		return
	end
	-- aimed shots (the server flies them)
	local aim = screenAssist(mouse.Hit.Position)
	local flat = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	if flat.Magnitude > 1 and player:GetAttribute("ClimbingNow") ~= true then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
	if key == "Bomb" or key == "Slingshot" then
		playSwing()
	end
	Aiming.sound(Aiming.pick(WeaponView.RC.Sfx.Throw), root.Position, 0.5, key == "Slingshot" and 1.5 or 0.9)
	weaponsRemote:FireServer("Use", key, aim)
end

local hooked = setmetatable({}, { __mode = "k" })
local function hook(t: Instance)
	if t:IsA("Tool") and t:GetAttribute("Weapon") and not hooked[t] then
		hooked[t] = true
		t.Activated:Connect(function()
			useWeapon(t)
		end)
	end
end
local function watch(c: Instance?)
	if not c then
		return
	end
	for _, t in c:GetChildren() do
		hook(t)
	end
	c.ChildAdded:Connect(hook)
end
watch(player:FindFirstChildOfClass("Backpack"))
watch(player.Character)
player.CharacterAdded:Connect(function(char)
	watch(char)
	task.defer(function()
		watch(player:FindFirstChildOfClass("Backpack"))
	end)
end)

return Aiming
