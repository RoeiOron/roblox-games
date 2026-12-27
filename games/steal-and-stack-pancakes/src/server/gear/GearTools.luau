--!strict
-- Which gear a player owns, and the tools on their hotbar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local GearMath = require(Shared.logic.GearMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local GearModels = require(Server.gear.GearModels)

local GearTools = {}

-- Owned means: free, bought with coins, a game pass, or at least one single-use item left.
-- Gear that needs a rebirth waits for it, even if it was paid for.
function GearTools.owns(player: Player, key: string): boolean
	local gear = GearMath.byKey(key)
	if not gear then
		return false
	end
	local profile = PlayerData.getProfile(player)
	if gear.rebirth > 0 and (not profile or profile.Rebirths < gear.rebirth) then
		return false
	end
	if gear.passId then
		return PlayerData.hasPass(player, "Gear_" .. key)
	end
	if gear.consumable then
		return profile ~= nil and profile.Traps > 0
	end
	if gear.cost == 0 then
		return true
	end
	return profile ~= nil and profile.Gear[key] == true
end

-- A better pan replaces the ones before it, so only the best one is on the hotbar.
function GearTools.bestPan(player: Player): GearSettings.GearDef
	local best = GearSettings.List[1]
	for _, g in ipairs(GearSettings.List) do
		if g.kind == "pan" and GearTools.owns(player, g.key) then
			best = g
		end
	end
	return best
end

local function toolsOf(player: Player): { Tool }
	local tools = {}
	for _, holder in ipairs({ player:FindFirstChildOfClass("Backpack") :: any, player.Character :: any }) do
		for _, child in ipairs(holder:GetChildren()) do
			if child:IsA("Tool") and child:GetAttribute("GearKey") then
				table.insert(tools, child)
			end
		end
	end
	return tools
end

function GearTools.showTrapCount(player: Player)
	local profile = PlayerData.getProfile(player)
	for _, tool in ipairs(toolsOf(player)) do
		if tool:GetAttribute("GearKey") == "Trap" then
			tool.Name = ("🍯 Syrup Trap x%d"):format(if profile then profile.Traps else 0)
		end
	end
end

local function heldKey(player: Player): string?
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	return held and held:GetAttribute("GearKey") :: string?
end

-- Rebuilds the hotbar. What was in the hand stays there; a fresh character gets its best pan.
function GearTools.refresh(player: Player, equipBestPan: boolean?)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local bestPan = GearTools.bestPan(player)
	local keyToHold = heldKey(player) or (if equipBestPan then bestPan.key else nil)
	for _, tool in ipairs(toolsOf(player)) do
		tool:Destroy()
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	for _, gear in ipairs(GearSettings.List) do
		if GearTools.owns(player, gear.key) and (gear.kind ~= "pan" or gear.key == bestPan.key) then
			local tool = GearModels.buildTool(gear)
			tool.Parent = backpack
			if humanoid and gear.key == keyToHold then
				humanoid:EquipTool(tool)
			end
		end
	end
	GearTools.showTrapCount(player)
end

return GearTools
