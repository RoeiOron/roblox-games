--!strict
-- Fizz training stations: stand on an unlocked coloured tile and you earn Fizz AFK
--   Fizz/sec = Formulas.FizzPerShake(ctx) x tier.Mult x TrainingConfig.ShakesPerSecond   (clamped by the Fizz cap like a shake)
-- Tier 1 is free; the others are bought with Robux (TrainingConfig.Tiers[i].ProductId; 0 = not created yet).
-- Unlocks live in profile.trainUnlocked["T<tier>"] = true. Receipts: call TrainingService.Unlock(player, tier) once the dev product is paid.
-- Server only: nothing to fake from the client. Visuals: TrainingBuilder + TrainingController.
-- API
--   TrainingService.IsUnlocked(player, tier) -> boolean
--   TrainingService.Unlock(player, tier) -> boolean

local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local Training = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local ShakeService = require(script.Parent.ShakeService)
local Zones = require(ReplicatedStorage.Shared.logic.Zones)

local TrainingService = { Priority = 13 }

local standingOn: { [Player]: number } = {}
local lastPrompt: { [Player]: { [number]: number } } = {}
local manual: { [Player]: boolean } = {} -- HUD SHAKE tile = curl anywhere at Training.Manual.Tier (x1)

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function TrainingService.IsUnlocked(player: Player, tier: number): boolean
	local profile = DataService.Get(player)
	if not profile then
		return false
	end
	local def = Training.Tiers[tier]
	if not def then
		return false
	end
	if def.Price <= 0 then
		return true
	end
	return type(profile.trainUnlocked) == "table" and profile.trainUnlocked["T" .. tier] == true
end

function TrainingService.Unlock(player: Player, tier: number): boolean
	if not Training.Tiers[tier] or not DataService.Get(player) then
		return false
	end
	DataService.Update(player, function(p)
		if type(p.trainUnlocked) ~= "table" then
			p.trainUnlocked = {}
		end
		p.trainUnlocked["T" .. tier] = true
		return "trainUnlocked"
	end)
	notify(
		player,
		fill("Unlocked the {mult}x Fizz/sec station!", { mult = tostring(Training.Tiers[tier].Mult) }),
		"Good"
	)
	return true
end

local function tierAt(position: Vector3): number?
	for _, tile in ipairs(CollectionService:GetTagged(Training.Tag)) do
		if tile:IsA("BasePart") and tile:IsDescendantOf(workspace) then -- Backups in ServerStorage kept the tag and shadowed the real pads (wrong multiplier)
			local localPos = tile.CFrame:PointToObjectSpace(position)
			local half = tile.Size / 2
			local reach = Training.Reach
			if
				math.abs(localPos.X) <= half.X + reach
				and math.abs(localPos.Z) <= half.Z + reach
				and localPos.Y >= -2
				and localPos.Y <= half.Y + 10
			then
				local tier = tile:GetAttribute("Tier")
				if type(tier) == "number" then
					return tier
				end
			end
		end
	end
	return nil
end

local function promptLocked(player: Player, tier: number)
	local now = os.clock()
	local last = lastPrompt[player] or {}
	lastPrompt[player] = last
	if now - (last[tier] or -1e9) < 6 then
		return
	end
	last[tier] = now
	local def = Training.Tiers[tier]
	if def.ProductId > 0 then
		notify(player, fill(Training.Ui.LockedToast, { mult = tostring(def.Mult) }), "Error")
		TelemetryService.Prompted(player, "TrainPad" .. tier, "TrainingPad")
		task.spawn(function()
			pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, def.ProductId)
		end)
	else
		notify(player, Training.Ui.ComingSoon, "Error")
	end
end

local function tick(player: Player, dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local profile = DataService.Get(player)
	if not root or not root:IsA("BasePart") or not profile then
		standingOn[player] = nil
		manual[player] = nil
		player:SetAttribute("ManualCurl", nil)
		player:SetAttribute("Curling", nil)
		return
	end
	local tier = tierAt(root.Position)
	if tier ~= standingOn[player] then
		standingOn[player] = tier
		if tier and not TrainingService.IsUnlocked(player, tier) then
			promptLocked(player, tier)
		end
	end
	local active = tier ~= nil and TrainingService.IsUnlocked(player, tier)
	-- manual curl (HUD SHAKE tile): stops when you run, die or step on a launch pad
	if manual[player] then
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local v = (root :: BasePart).AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if
			not humanoid
			or humanoid.Health <= 0
			or Zones.OnLaunchPad(root.Position)
			or speed > Training.Manual.MaxSpeed
		then
			manual[player] = nil
		end
	end
	player:SetAttribute("ManualCurl", if manual[player] then true else nil)
	if not active and manual[player] then
		tier = Training.Manual.Tier -- a locked pad or open ground: the free x1 rate
		active = true
	end
	-- Every client curls the arms of players standing on an unlocked pad (TrainingController), with the
	-- bottle they own in hand
	player:SetAttribute("Curling", if active then true else nil)
	if not tier or not active then
		return
	end
	local ctx = ShakeService.BuildContext(player, profile, false)
	local perSecond = Formulas.FizzPerShake(ctx) * Training.Tiers[tier].Mult * Training.ShakesPerSecond
	local gain = perSecond * dt
	if gain ~= gain or gain <= 0 or gain == math.huge then
		return
	end
	local added = 0
	DataService.Update(player, function(p)
		local before = p.fizz
		p.fizz = Formulas.ClampFizz(p.fizz, gain, p.rebirths)
		added = p.fizz - before
		p.totalFizzEarned += added
	end)
	player:SetAttribute("TrainingFizzPerSec", perSecond)
	-- analytics: batched Fizz source + milestones (a training tick counts as a shake)
	if added > 0 then
		TelemetryService.Economy(
			player,
			"Source",
			"Fizz",
			added,
			profile.fizz,
			"Gameplay",
			"TrainingPad" .. tostring(tier)
		)
		TelemetryService.Milestone(player, "FirstShake")
	end
	if standingOn[player] == tier and TrainingService.IsUnlocked(player, tier) then
		TelemetryService.Milestone(player, "FirstTrainingPad")
		if (Training.Tiers[tier].Price or 0) > 0 then
			TelemetryService.Milestone(player, "FirstPaidTrainingPad")
		end
	end
end

function TrainingService:Start()
	task.spawn(function()
		while true do
			local dt = Training.TickSeconds
			task.wait(dt)
			for _, player in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(tick, player, dt)
				if not ok then
					warn("[TrainingService] " .. tostring(err))
				end
			end
		end
	end)
	RemoteService.Connect("Curl", function(player: Player, wanted: any)
		if type(wanted) ~= "boolean" then
			return
		end
		manual[player] = if wanted then true else nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		standingOn[player] = nil
		lastPrompt[player] = nil
		manual[player] = nil
	end)
end

return TrainingService
