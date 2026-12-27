--!strict
--[[
	SkyStepsService: SKY STEPS (the Replant 2.0 Seed Shop perk, or the Robux pass "SkySteps").
	Jump while you're in the air and a block pops up under your feet. The LocalScript
	SkySteps makes YOUR block at once (so it never lags) and tells us (remote "SkyStep"); we
	check that you have Sky Steps, the rate and that the spot is right under you, then show a copy
	to everyone else. The copy can't be touched or stood on (so nobody can block or trap other
	players with it), and your own client hides it (attribute Owner). ROBUX EXTRAS: Super Steps
	(pass SuperSteps: bigger, stands longer, bounces you higher) and block STYLES (passes
	Steps<Style>, Config.SkyStepStyles). Remote "SkyStepsOptions": ("Style", key) picks a style you
	own ("Default" = your tree look's color), ("On", bool) switches Sky Steps on or off. A style you
	buy goes on at once (if you hadn't picked one yet). Locked floors: the client won't make a block
	into one, and LayerService sends anyone who gets up there anyway back down.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local SkyStepsService = {}

local last: { [Player]: number } = {}
local lastOpt: { [Player]: number } = {}
local counts: { [Player]: number } = {}
local folder: Folder

-- the Seed Shop perk OR the Robux pass
function SkyStepsService.Owns(player: Player): boolean
	return Config.PerkLevel(DataService.Get(player, "ReplantPerks"), "SkySteps") >= 1
		or MonetizationService.HasPass(player, "SkySteps")
end

local function ownsStyle(player: Player, key: string): boolean
	local st = Config.StepStyleByKey(key)
	return st ~= nil and MonetizationService.HasPass(player, st.Pass)
end

local function onStep(player: Player, pos: any)
	if typeof(pos) ~= "Vector3" or pos ~= pos then
		return -- not a position (or NaN)
	end
	local S = Config.SkySteps
	local t = os.clock()
	if last[player] and t - last[player] < S.Cooldown * 0.8 then
		return
	end
	if not SkyStepsService.Owns(player) or DataService.Get(player, "SkyStepsOff") == 1 then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - pos).Magnitude > 14 then
		return -- a block only goes right under you
	end
	last[player] = t
	counts[player] = (counts[player] or 0) + 1
	local super = MonetizationService.HasPass(player, "SuperSteps")
	local styleKey = DataService.Get(player, "StepStyle")
	if not ownsStyle(player, styleKey) then
		styleKey = "" -- "Default", nothing picked, or a style you don't own: your tree look's color
	end
	local color, material = Config.SkyStepLook(DataService.Get(player, "TreeLook"), styleKey, counts[player])
	local p = Instance.new("Part")
	p.Name = "SkyStep"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = super and S.Super.Size or S.Size
	p.Position = pos
	p.Color = color
	p.Material = material
	p.Transparency = styleKey == "Cloud" and 0.1 or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Owner", player.UserId)
	p.Parent = folder
	Debris:AddItem(p, (super and S.Super.Life or S.Life) + 0.4)
end

local function onOption(player: Player, action: any, arg: any)
	if typeof(action) ~= "string" then
		return
	end
	local t = os.clock()
	if lastOpt[player] and t - lastOpt[player] < 0.3 then
		return
	end
	lastOpt[player] = t
	if action == "On" and typeof(arg) == "boolean" then
		if SkyStepsService.Owns(player) then
			DataService.Set(player, "SkyStepsOff", arg and 0 or 1)
		end
	elseif action == "Style" and typeof(arg) == "string" then
		if arg == "Default" or ownsStyle(player, arg) then
			DataService.Set(player, "StepStyle", arg)
		end
	end
end

function SkyStepsService.Start(remotes: Folder)
	folder = Instance.new("Folder")
	folder.Name = "SkySteps"
	folder.Parent = workspace
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SkyStep" -- client -> server: "I made a block here"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onStep)
	local options = Instance.new("RemoteEvent")
	options.Name = "SkyStepsOptions" -- client -> server: ("On", bool) / ("Style", key)
	options.Parent = remotes
	options.OnServerEvent:Connect(onOption)

	-- the Robux passes: Sky Steps only if you don't have it from the Seed Shop already; Super
	-- Steps and the styles only once you have Sky Steps (they do nothing without it)
	MonetizationService.SetPassCanBuy("SkySteps", function(p)
		return not SkyStepsService.Owns(p)
	end)
	MonetizationService.SetPassCanBuy("SuperSteps", SkyStepsService.Owns)
	for _, st in Config.SkyStepStyles do
		MonetizationService.SetPassCanBuy(st.Pass, SkyStepsService.Owns)
		MonetizationService.OnPassGranted(st.Pass, function(p)
			-- a style you buy goes on at once (unless you already picked one; this also runs on join)
			if DataService.IsLoaded(p) and DataService.Get(p, "StepStyle") == "" then
				DataService.Set(p, "StepStyle", st.Key)
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		lastOpt[p] = nil
		counts[p] = nil
	end)
end

return SkyStepsService
