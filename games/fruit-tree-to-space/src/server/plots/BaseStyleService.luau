--!strict
--[[
	BaseStyleService — players change how their plot looks (Meadow, Desert, Snow...).

	Every recolorable part of a plot (Workspace.World.Plots.PlotN) has a StyleRole
	attribute: TileA, TileB, Border, BorderTop, Hedge, Path, Trim, Lamp.
	A style (Config.BaseStyles) is just a table role -> color/material, so applying one
	is a single loop over the plot's parts.

	SERVER-SIDE VALIDATION (remote "BaseStyle" (action, styleName)):
	  • styleName must exist in Config; action must be "Buy" or "Equip"
	  • Buy: coins are checked + taken here; Robux styles go through MonetizationService
	  • Equip: only styles you own
	  • rate limited
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local BaseStyleService = {}

local DEFAULT_STYLE = "Meadow"
local DEFAULT_MATERIAL = {
	TileA = Enum.Material.SmoothPlastic,
	TileB = Enum.Material.SmoothPlastic,
	Border = Enum.Material.SmoothPlastic,
	BorderTop = Enum.Material.SmoothPlastic,
	Hedge = Enum.Material.Grass,
	Path = Enum.Material.SmoothPlastic,
	Trim = Enum.Material.SmoothPlastic,
	Lamp = Enum.Material.Neon,
}

local byName = {}
for _, style in Config.BaseStyles do
	byName[style.Name] = style
end

local lastRequest: { [Player]: number } = {}

-- Recolor plot `index` with style `name`
function BaseStyleService.Apply(index: number, name: string)
	local style = byName[name] or byName[DEFAULT_STYLE]
	-- at Christmas the plain Meadow plot is snowy (bought styles stay)
	if style == byName[DEFAULT_STYLE] and Config.Christmas and Config.Christmas.On and byName.Snow then
		style = byName.Snow
	end
	local plotModel = workspace.World.Plots:FindFirstChild("Plot" .. index)
	if not plotModel then
		return
	end
	for _, p in plotModel:GetDescendants() do
		local role = p:IsA("BasePart") and p:GetAttribute("StyleRole")
		if role then
			local color = style.Colors[role]
			if color then
				p.Color = color
			end
			p.Material = (style.Materials and style.Materials[role])
				or DEFAULT_MATERIAL[role]
				or Enum.Material.SmoothPlastic
			local light = role == "Lamp" and p:FindFirstChildOfClass("PointLight")
			if light then
				light.Color = p.Color
			end
		end
	end
end

local function equip(player: Player, name: string)
	DataService.Set(player, "BaseStyle", name)
	local index = player:GetAttribute("PlotIndex")
	if index then
		BaseStyleService.Apply(index, name)
	end
end

local function grant(player: Player, name: string)
	DataService.ListAdd(player, "OwnedStyles", name)
	equip(player, name)
end

local function onRequest(player: Player, action: any, name: any)
	if typeof(action) ~= "string" or typeof(name) ~= "string" then
		return
	end
	local style = byName[name]
	if not style then
		return
	end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.3 then
		return
	end
	lastRequest[player] = now

	local owned = DataService.ListHas(player, "OwnedStyles", name)
	if action == "Equip" then
		if owned then
			equip(player, name)
		end
	elseif action == "Buy" then
		if owned then
			equip(player, name)
		elseif style.GamePassId then
			MonetizationService.PromptPass(player, style.GamePassId, function(p)
				grant(p, name)
				return true
			end)
		else
			local price = style.Price or 0
			-- coin styles unlock with the tree (Config.Unlocks.StylesDecor); the stall is locked till then
			if DataService.Get(player, "TreeTier") < Config.Unlocks.StylesDecor then
				return
			end
			if DataService.Get(player, "Coins") >= price then
				DataService.Add(player, "Coins", -price)
				grant(player, name)
			end
		end
	end
end

-- Call after the player got a plot
function BaseStyleService.OnPlayerReady(player: Player)
	for _, style in Config.BaseStyles do
		if style.GamePassId and MonetizationService.OwnsPass(player, style.GamePassId) then
			DataService.ListAdd(player, "OwnedStyles", style.Name)
		end
	end
	local name = DataService.Get(player, "BaseStyle")
	if not DataService.ListHas(player, "OwnedStyles", name) then
		name = DEFAULT_STYLE
	end
	equip(player, name)
end

-- Call before the plot is released: back to the default look
function BaseStyleService.OnPlayerLeaving(player: Player)
	local index = player:GetAttribute("PlotIndex")
	if index then
		BaseStyleService.Apply(index, DEFAULT_STYLE)
	end
	lastRequest[player] = nil
end

function BaseStyleService.Start(remotes: Folder)
	for i = 1, Config.MaxPlots do
		BaseStyleService.Apply(i, DEFAULT_STYLE)
	end
	for _, style in Config.BaseStyles do
		if style.GamePassId then
			MonetizationService.RegisterPass(style.GamePassId, function(p)
				grant(p, style.Name)
				return true
			end)
		end
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = "BaseStyle"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onRequest)
end

return BaseStyleService
