--!strict
--[[
	GearToolService — the Robux GEAR TOOLS. Config.GearTools + Config.GamePasses (SpeedCoil /
	JumpCoil / GrappleHook). Owning one = its Tool sits in your Backpack AND your StarterGear (so it
	comes back after a respawn). The look of each tool =
	ReplicatedStorage.SkyTree.GearToolModels.<Key> (welded parts, Handle at the origin; the model's
	"Grip" attribute = Tool.Grip). The info card (BuyInfo) shows the same model. The client
	(GearTools) holds the tool and does the effect: running, jumping and the rope pull are
	your own character's movement (client physics, like walking). The Grapple Hook's rules (no
	trees, no fruit, not far up, no locked floors) are in that script.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local GearToolService = {}

local function makeTool(def): Tool?
	local models = ReplicatedStorage.SkyTree:FindFirstChild("GearToolModels")
	local template = models and models:FindFirstChild(def.Key)
	if not template then
		warn("[GearTools] no model for", def.Key)
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = def.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = def.Name
	tool:SetAttribute("GearKey", def.Key)
	local grip = template:GetAttribute("Grip")
	if typeof(grip) == "CFrame" then
		tool.Grip = grip
	end
	local m = template:Clone()
	for _, c in m:GetChildren() do
		c.Parent = tool
	end
	m:Destroy()
	return tool
end

local function has(container: Instance?, name: string): boolean
	return container ~= nil and container:FindFirstChild(name) ~= nil
end

function GearToolService.Give(player: Player, def)
	if not MonetizationService.HasPass(player, def.Key) then
		return
	end
	local starterGear = player:FindFirstChild("StarterGear") or player:WaitForChild("StarterGear", 10)
	if starterGear and not has(starterGear, def.Name) then
		local t = makeTool(def)
		if t then
			t.Parent = starterGear
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack and not has(backpack, def.Name) and not has(player.Character, def.Name) then
		local t = makeTool(def)
		if t then
			t.Parent = backpack
		end
	end
end

function GearToolService.Start(_remotes: Folder?)
	for _, def in Config.GearTools do
		-- bought now, or found owned on join
		MonetizationService.OnPassGranted(def.Key, function(player)
			GearToolService.Give(player, def)
		end)
	end
end

return GearToolService
