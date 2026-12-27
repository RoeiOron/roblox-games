--!strict
-- Fizz pads: a 3-step stand of numbered "+N/step" pads. Stand on an unlocked pad and it is equipped:
-- it replaces the bottle's old per-shake number as the base Fizz per shake (Formulas.FizzPerShake).
-- Pads open with LIFETIME Wins (profile.totalWinsEarned >= pad.Wins), never spent. The pad does not
-- touch the bottle.
-- Server only: a loop checks where every character stands (no remote, nothing for the client to fake). Numbers: FizzPadsConfig.
-- The stand itself is built by tools/FizzPadsBuilder (parts tagged FizzPadsConfig.Tag, attribute PadIndex).
-- Visual state (green unlocked / yellow equipped / red locked) is per player and drawn by FizzPadsController from the profile.
-- API
--   FizzPadService.Equip(player, padIndex) -> boolean    equips an unlocked pad
--   FizzPadService.Unlocked(player, padIndex) -> boolean

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FizzPads = require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig)
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)

local FizzPadService = { Priority = 12 }

local lastLocked: { [Player]: { [number]: number } } = {}
local standingOn: { [Player]: number } = {}

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function FizzPadService.Unlocked(player: Player, padIndex: number): boolean
	local profile = DataService.Get(player)
	if not profile then
		return false
	end
	return Formulas.PadUnlocked(tonumber(profile.totalWinsEarned) or 0, padIndex, profile.padsBought)
end

function FizzPadService.Equip(player: Player, padIndex: number): boolean
	local profile = DataService.Get(player)
	if not profile or padIndex < 1 or padIndex > #FizzPads.Pads or math.floor(padIndex) ~= padIndex then
		return false
	end
	if not FizzPadService.Unlocked(player, padIndex) then
		return false
	end
	if profile.equippedPad == padIndex then
		return true
	end
	DataService.Update(player, function(p)
		p.equippedPad = padIndex
	end)
	notify(player, fill(FizzPads.Ui.EquipToast, { step = Format.Number(FizzPads.Pads[padIndex].Step) }), "Good")
	return true
end

local function padOf(part: BasePart): number?
	local index = part:GetAttribute("PadIndex")
	if type(index) == "number" and FizzPads.Pads[index] then
		return index
	end
	return nil
end

local function check(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		standingOn[player] = nil
		return
	end
	local found: number? = nil
	for _, part in ipairs(CollectionService:GetTagged(FizzPads.Tag)) do
		if part:IsA("BasePart") then
			local index = padOf(part)
			if index then
				local delta = root.Position - part.Position
				local radius = math.max(part.Size.X, part.Size.Z) / 2 * FizzPads.Reach
				if Vector3.new(delta.X, 0, delta.Z).Magnitude <= radius and math.abs(delta.Y) <= 8 then
					found = index
					break
				end
			end
		end
	end
	if found == standingOn[player] then
		return
	end
	standingOn[player] = found
	if not found then
		return
	end
	if FizzPadService.Unlocked(player, found) then
		FizzPadService.Equip(player, found)
	else
		local now = os.clock()
		local last = lastLocked[player] or {}
		lastLocked[player] = last
		if now - (last[found] or -1e9) >= FizzPads.LockedToastSeconds then
			last[found] = now
			local pad = FizzPads.Pads[found]
			notify(player, fill(FizzPads.Ui.LockedToast, { wins = Format.Number(pad.Wins) }), "Error")
			-- the purchase pops up right away (Products.FizzPad<i>; no Creator Hub id yet = COMING SOON)
			if (pad.ProductId or 0) > 0 then
				task.spawn(function()
					pcall(function()
						game:GetService("MarketplaceService"):PromptProductPurchase(player, pad.ProductId)
					end)
				end)
			elseif (pad.Robux or 0) > 0 then
				notify(player, Config.Toasts.ComingSoon, "Default")
			end
		end
	end
end

function FizzPadService.Start()
	-- first load of this feature: lift an old save to the best pad its lifetime Wins already open (nobody loses Fizz per shake)
	DataService.OnLoaded(function(player)
		local profile = DataService.Get(player)
		if profile and profile.padInit ~= true then
			DataService.Update(player, function(p)
				p.padInit = true
				p.equippedPad = Formulas.BestPad(tonumber(p.totalWinsEarned) or 0)
			end)
		end
	end)
	task.spawn(function()
		while true do
			for _, player in ipairs(Players:GetPlayers()) do
				check(player)
			end
			task.wait(FizzPads.StepSeconds)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastLocked[player] = nil
		standingOn[player] = nil
	end)
end

return FizzPadService
