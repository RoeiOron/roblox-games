--!strict
--[[
	QuickSellService — two ways to sell your basket without the long walk back:

	  • Teleport to Sell (FREE): puts you in front of the nearest Sell stand: your own
	    plot's stand, or on a floor (Sky / Space) YOUR stand next to your tree on that floor
	    (World.Layers.<floor>.Rings.PlotN.SellStand, tools/BuildFloorSellStalls;
	    the floor's market Sell stall if there's none).
	  • Sell Anywhere (game pass "SellAnywhere"): sells your basket right where you are.

	Remote "QuickSell" (action: "Teleport" | "Sell").
	SERVER-SIDE VALIDATION: known action, basket not empty, pass owned for "Sell",
	rate limits (teleport every 3 s, sell every 0.5 s). The client only asks.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local FruitService = require(script.Parent.FruitService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local QuickSellService = {}

local TELEPORT_COOLDOWN = 3
local SELL_COOLDOWN = 0.5
local lastTeleport: { [Player]: number } = {}
local lastSell: { [Player]: number } = {}
local notify: RemoteEvent?

-- A spot 7 studs in front of a stand (on the side facing `towards`), looking at it
local function inFront(standPos: Vector3, towards: Vector3, floorY: number): CFrame
	local dir = Vector3.new(towards.X - standPos.X, 0, towards.Z - standPos.Z)
	dir = dir.Magnitude > 1 and dir.Unit or Vector3.xAxis
	local pos = Vector3.new(standPos.X, floorY + 4, standPos.Z) + dir * 7
	return CFrame.lookAt(pos, Vector3.new(standPos.X, pos.Y, standPos.Z))
end

-- Nearest Sell stand for where the player is right now
local function sellSpot(player: Player, root: BasePart): CFrame?
	local y = root.Position.Y
	-- on a floor (Sky / Space): YOUR Sell stand next to your tree on that floor (else the
	-- floor's market Sell stall, near the middle of the floor)
	local index = player:GetAttribute("PlotIndex")
	for i = #Config.Layers, 2, -1 do
		local layer = Config.Layers[i]
		if y >= layer.FloorY - 5 then
			local floor = workspace.World.Layers:FindFirstChild(layer.Name)
			local rings = floor and floor:FindFirstChild("Rings")
			local ring = index and rings and rings:FindFirstChild("Plot" .. index)
			local own = ring and ring:FindFirstChild("SellStand")
			local ownPrompt = own and own:FindFirstChild("SellPrompt", true)
			if ownPrompt and ownPrompt.Parent:IsA("BasePart") then
				local angle = (index - 1) / Config.MaxPlots * math.pi * 2
				local center = Vector3.new(math.cos(angle), 0, math.sin(angle)) * Config.PlotRingRadius
				local cf, size = own:GetBoundingBox()
				return inFront(ownPrompt.Parent.Position, center, cf.Position.Y - size.Y / 2) -- (stand's bottom = the floor)
			end
			local market = floor and floor:FindFirstChild("Market")
			local stall = market and market:FindFirstChild("Stall_Sell")
			local prompt = stall and stall:FindFirstChild("StallPrompt", true)
			if prompt and prompt.Parent:IsA("BasePart") then
				return inFront(prompt.Parent.Position, Vector3.new(0, layer.FloorY, 0), layer.FloorY)
			end
			break
		end
	end
	-- on the ground: your own plot's Sell stand
	local plot = index and workspace.World.Plots:FindFirstChild("Plot" .. index)
	local prompt = plot and plot:FindFirstChild("SellPrompt", true)
	if prompt and prompt.Parent:IsA("BasePart") then
		local angle = (index - 1) / Config.MaxPlots * math.pi * 2
		local center = Vector3.new(math.cos(angle), 0, math.sin(angle)) * Config.PlotRingRadius
		return inFront(prompt.Parent.Position, center, Config.PadTop)
	end
	return nil
end

local function onQuickSell(player: Player, action: any)
	if action ~= "Teleport" and action ~= "Sell" then
		return
	end
	if DataService.Get(player, "FruitCount") <= 0 then
		return -- nothing to sell
	end
	local t = os.clock()
	if action == "Sell" then
		-- the AFK Auto Farm pass sells for you too (the HUD's AFK loop asks with "Sell")
		if
			not (MonetizationService.HasPass(player, "SellAnywhere") or MonetizationService.HasPass(player, "AutoFarm"))
		then
			return -- SERVER-SIDE: the pass attribute is set by the server only
		end
		if lastSell[player] and t - lastSell[player] < SELL_COOLDOWN then
			return
		end
		lastSell[player] = t
		FruitService.SellAll(player)
		return
	end

	-- Teleport
	if lastTeleport[player] and t - lastTeleport[player] < TELEPORT_COOLDOWN then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local cf = sellSpot(player, root)
	if not cf then
		return
	end
	lastTeleport[player] = t
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 3)
	end)
	character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	if notify then
		notify:FireClient(player, "🚀 Teleported to the Sell stand!")
	end
end

function QuickSellService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "QuickSell"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onQuickSell)
	Players.PlayerRemoving:Connect(function(p)
		lastTeleport[p] = nil
		lastSell[p] = nil
	end)
end

return QuickSellService
