--!strict
-- Taser: the Prank Taser gadget (Alien app, Config.Upgrades.Taser). Once bought, every crew member has
-- a "Taser" tool in their hotbar. Equip it and click: the nearest co-worker in front of you (within
-- Config.TaserRange) gets zapped — sparks, a buzz, and they flop over for Config.TaserStun seconds.
-- Players are zapped first (annoy your friends); with nobody in front of you, a HUMAN customer gets it
-- instead: they flop over too, and the humans notice a bit (Config.TaserHumanSuspicion). Server-side,
-- with a cooldown.

local Players = game:GetService("Players")

local Util = require(script.Parent.Parent.util.Util)

local Taser = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local addSuspicion: ((number) -> ())? = nil
local lastZap: { [Player]: number } = {}
local stunned: { [Player]: boolean } = {}

local ZAP_SOUND = "rbxassetid://9114238479" -- "Electric Arcing 8" (ProSoundEffects, free Creator Store)

local function toolOf(plr: Player): Tool?
	local char = plr.Character
	local t = char and char:FindFirstChild("Taser")
	if t and t:IsA("Tool") then
		return t
	end
	local bp = plr:FindFirstChildOfClass("Backpack")
	local b = bp and bp:FindFirstChild("Taser")
	return if b and b:IsA("Tool") then b else nil
end

local function sparks(at: BasePart, seconds: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255), Color3.fromRGB(255, 255, 140))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.5, 0)
	pe.Lifetime = NumberRange.new(0.2, 0.4)
	pe.Rate = 60
	pe.Speed = NumberRange.new(6, 10)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = at
	local s = Instance.new("Sound")
	s.SoundId = ZAP_SOUND
	s.Volume = 0.7
	s.Parent = at
	s:Play()
	task.delay(seconds, function()
		pe.Enabled = false
		task.wait(0.5)
		pe:Destroy()
		s:Destroy()
	end)
end

local function zap(plr: Player)
	local t = os.clock()
	if t - (lastZap[plr] or 0) < cfg.TaserCooldown then
		return
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	-- nearest other player in front of you
	local best: Player? = nil
	local bestD = cfg.TaserRange
	for _, other in Players:GetPlayers() do
		local oc = other.Character
		local orp = oc and oc:FindFirstChild("HumanoidRootPart") :: BasePart?
		if other ~= plr and orp and not stunned[other] then
			local to = orp.Position - root.Position
			local d = to.Magnitude
			if d <= bestD and (d < 3 or to.Unit:Dot(root.CFrame.LookVector) > 0.3) then
				best, bestD = other, d
			end
		end
	end
	lastZap[plr] = t
	if not best then
		-- no crewmate in front: a human customer?
		local live = workspace:FindFirstChild("Station") and (workspace.Station :: any):FindFirstChild("LiveCustomers")
		local human: Model? = nil
		local humanD = cfg.TaserRange
		if live then
			for _, m in (live :: Instance):GetChildren() do
				local hr = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hr then
					local to = hr.Position - root.Position
					local d = to.Magnitude
					if d <= humanD and (d < 3 or to.Unit:Dot(root.CFrame.LookVector) > 0.3) then
						human, humanD = m :: Model, d
					end
				end
			end
		end
		if human then
			local hh = human:FindFirstChildOfClass("Humanoid")
			local hroot = human:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hh and hroot and hh.Health > 0 and not hh.PlatformStand then
				sparks(hroot, 0.8)
				hh.PlatformStand = true
				hroot.AssemblyLinearVelocity += (hroot.Position - root.Position).Unit * 10 + Vector3.new(0, 12, 0)
				hroot.AssemblyAngularVelocity = Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
				local l = Util.billboard(hroot, "Blast", UDim2.fromScale(2.6, 1.3), Vector3.new(0, 3.8, 0), 70)
				l.Text = "⚡ BZZZT!"
				notify(plr, "⚡ You zapped a human! They're staring at you...", "info")
				if addSuspicion then
					(addSuspicion :: (number) -> ())(cfg.TaserHumanSuspicion or 4)
				end
				task.delay(cfg.TaserStun, function()
					if hh.Parent then
						hh.PlatformStand = false
						hh:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
					local g = l.Parent and l.Parent.Parent
					if g then
						g:Destroy()
					end
				end)
				return
			end
		end
		sparks(root, 0.3) -- a harmless crackle in the air
		return
	end
	local victim = best :: Player
	local vc = victim.Character :: Model
	local hum = vc:FindFirstChildOfClass("Humanoid")
	local vroot = vc:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not vroot then
		return
	end
	stunned[victim] = true
	sparks(vroot, cfg.TaserStun)
	hum.PlatformStand = true
	vroot.AssemblyLinearVelocity += (vroot.Position - root.Position).Unit * 12 + Vector3.new(0, 14, 0)
	vroot.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), 0, math.random(-6, 6))
	notify(victim, "⚡ " .. plr.DisplayName .. " zapped you!", "info")
	notify(plr, "⚡ You zapped " .. victim.DisplayName .. "!", "info")
	task.delay(cfg.TaserStun, function()
		stunned[victim] = nil
		if hum.Parent then
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

local function giveTool(plr: Player)
	local bp = plr:FindFirstChildOfClass("Backpack")
	if not bp then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Taser"
	tool.ToolTip = "⚡ Zap a co-worker (click near them)"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	pcall(function()
		require(script.Parent.TaserModel).addTo(tool, plr:GetAttribute("TaserSkin") :: string?)
	end)
	tool.Activated:Connect(function()
		zap(plr)
	end)
	tool.Parent = bp
end

function Taser.init(c: any, s: any, n: (Player?, string, string?) -> (), suspicion: ((number) -> ())?)
	cfg, state, notify, addSuspicion = c, s, n, suspicion
	task.spawn(function()
		while true do
			local owned = state:level("Taser") > 0
			for _, plr in Players:GetPlayers() do
				local t = toolOf(plr)
				if owned and not t and plr.Character then
					giveTool(plr)
				elseif not owned and t then
					t:Destroy()
				end
			end
			task.wait(1)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastZap[p] = nil
		stunned[p] = nil
	end)
end

return Taser
