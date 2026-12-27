--!strict
--[[
	SellPadService: the yellow SELL pads in front of every Sell stall (each plot's stand and the
	Sky / Space floor stalls). Step on one and your basket is sold: the same on PC, phones and
	controllers, no button to press. (Pads: tag "SellPad", built by
	tools/BuildSellPads and saved in the place.)

	SERVER-SIDE: the server checks where your character really is (inside the pad and close to
	its top), so a cheater can't sell from far away by faking a touch. Selling itself is
	FruitService.SellAll: the same maths as before (x2 Cash pass, drinks, friend boost).
	Two triggers: Touched (instant) + a check 4x a second (teleporting onto the pad, or standing
	on it when the basket fills up, doesn't fire Touched).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local DataService = require(script.Parent.Parent.data.DataService)
local FruitService = require(script.Parent.FruitService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local SellPadService = {}

local COOLDOWN = 1 -- seconds between two sales for one player
local last: { [Player]: number } = {}
local soldEvent: RemoteEvent? = nil
local notify: RemoteEvent? = nil
local padPlot: { [BasePart]: number | false } = {} -- the plot a pad belongs to (false = a shared market pad)
local lastWarn: { [Player]: number } = {}

-- is this character standing on the pad? (pad space: inside the square, 0..7 studs above it)
local function onPad(pad: BasePart, root: BasePart): boolean
	local rel = pad.CFrame:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= pad.Size.X / 2 + 1 and math.abs(rel.Z) <= pad.Size.Z / 2 + 1 and rel.Y > -1 and rel.Y < 7
end

local function trySell(player: Player, pad: BasePart)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not onPad(pad, root) then
		return
	end
	if DataService.Get(player, "FruitCount") <= 0 then
		return -- nothing to sell
	end
	-- a pad on a plot (or on that plot's ring up on a floor) only sells for the plot's owner
	if padPlot[pad] == nil then
		padPlot[pad] = PlotService.IndexOf(pad) or false
	end
	local owner = padPlot[pad]
	if owner and owner ~= player:GetAttribute("PlotIndex") then
		local t = os.clock()
		if notify and (not lastWarn[player] or t - lastWarn[player] > 4) then
			lastWarn[player] = t
			notify:FireClient(player, "🧺 That's someone else's SELL pad! Use the one at YOUR tree.")
		end
		return
	end
	local t = os.clock()
	if last[player] and t - last[player] < COOLDOWN then
		return
	end
	last[player] = t
	local before = DataService.Get(player, "Coins")
	FruitService.SellAll(player)
	local gained = DataService.Get(player, "Coins") - before
	if soldEvent and gained > 0 then
		soldEvent:FireClient(player, gained, pad.Position) -- client: coin burst + sound
	end
end

function SellPadService.Start(remotes: Folder)
	soldEvent = Instance.new("RemoteEvent")
	soldEvent.Name = "Sold" -- server -> client only
	soldEvent.Parent = remotes
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?

	local function hook(pad: Instance)
		if not pad:IsA("BasePart") then
			return
		end
		pad.Touched:Connect(function(hit)
			local model = hit.Parent
			local player = model
				and (Players:GetPlayerFromCharacter(model) or Players:GetPlayerFromCharacter(model.Parent))
			if player then
				trySell(player, pad)
			end
		end)
	end
	for _, pad in CollectionService:GetTagged("SellPad") do
		hook(pad)
	end
	CollectionService:GetInstanceAddedSignal("SellPad"):Connect(hook)

	task.spawn(function()
		while true do
			task.wait(0.25)
			local pads = CollectionService:GetTagged("SellPad")
			for _, player in Players:GetPlayers() do
				for _, pad in pads do
					trySell(player, pad)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		lastWarn[p] = nil
	end)
end

return SellPadService
