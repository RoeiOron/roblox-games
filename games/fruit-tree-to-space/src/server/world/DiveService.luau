--!strict
--[[
	DiveService — money for diving off a tree (Config.Dive). The look is all Dive (client).

	Remote "Dive":
	  client -> server  ("Start")  I just jumped off a tree, diving now
	                    ("Land")   I landed
	  server -> client  ("Reward", coins, dropStuds)  show the money

	SERVER-SIDE VALIDATION (the client only says when): the heights come from where the SERVER sees
	your character. Start must be next to a plot tree and no higher than its top (+ a margin), the
	drop at least MinDrop, the fall not faster than MaxSpeed, at most one paid dive per Cooldown.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local DiveService = {}
local D = Config.Dive
local IS_STUDIO = game:GetService("RunService"):IsStudio()

local starts: { [Player]: { y: number, t: number, plot: Model? } } = {}
local lastPaid: { [Player]: number } = {}
local remote: RemoteEvent
local notify: RemoteEvent? = nil

local function rootOf(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- the plot tree you're jumping off (any player's), and its top Y
local function treeAt(pos: Vector3): (Model?, number?)
	local plots = workspace:FindFirstChild("SkyTreePlots")
	for _, plot in plots and plots:GetChildren() or {} do
		local c, r = plot:GetAttribute("Center"), plot:GetAttribute("TrunkRadius")
		local b, h = plot:GetAttribute("TrunkBottomY"), plot:GetAttribute("TreeHeight")
		if typeof(c) == "Vector3" and r and b and h then
			if Vector3.new(pos.X - c.X, 0, pos.Z - c.Z).Magnitude < r + D.TreeReach then
				return plot, b + h
			end
		end
	end
	return nil, nil
end

local function onDive(player: Player, action: any)
	local root = rootOf(player)
	if not root or not DataService.IsLoaded(player) then
		return
	end
	local now = os.clock()
	if action == "Start" then
		local plot, topY = treeAt(root.Position)
		if plot and topY and root.Position.Y <= topY + 120 then -- (+120: launched off the top by a Grow)
			local rec = { y = root.Position.Y, t = now, plot = plot }
			starts[player] = rec
			-- the client's position reaches us a moment late: keep the highest point of the next 0.4 s
			task.spawn(function()
				for _ = 1, 8 do
					task.wait(0.05)
					if starts[player] ~= rec or not root.Parent then
						return
					end
					rec.y = math.min(math.max(rec.y, root.Position.Y), topY + 120)
				end
			end)
		else
			starts[player] = nil
		end
	elseif action == "Land" then
		local s = starts[player]
		starts[player] = nil
		if not s then
			return
		end
		local drop = s.y - root.Position.Y
		local dt = now - s.t
		if drop < D.MinDrop or dt < D.MinSeconds or dt > 30 or drop / dt > D.MaxSpeed then
			if IS_STUDIO then
				print(string.format("[Dive] not paid: drop %.0f in %.2f s", drop, dt))
			end
			return
		end
		if lastPaid[player] and now - lastPaid[player] < D.Cooldown then
			return
		end
		-- a limp fall (RagdollService) already paid this landing: never both
		if workspace:GetServerTimeNow() - (player:GetAttribute("FallPaidAt") or 0) < 4 then
			return
		end
		lastPaid[player] = now
		player:SetAttribute("DivePaidAt", workspace:GetServerTimeNow())
		-- the dive is worth the tree you jumped off: someone else's tree pays by ITS tier/level (your own cash
		-- boosts still apply)
		local owner = s.plot and PlotService.GetOwner(s.plot)
		local src = player
		if owner and owner ~= player and owner.Parent and DataService.IsLoaded(owner) then
			src = owner
		end
		local tier = DataService.Get(src, "TreeTier") or 0
		local level = DataService.Get(src, "TreeLevel") or 1
		local coins = math.floor(Config.DiveReward(tier, level, drop) * Config.SellMultiplier(player) + 0.5)
		if coins <= 0 then
			return
		end
		-- someone else's tree: its owner gets OwnerCut (15%), you keep the rest (85%)
		if owner and owner ~= player and owner.Parent and DataService.IsLoaded(owner) then
			local cut = math.floor(coins * (D.OwnerCut or 0) + 0.5)
			if cut > 0 then
				coins -= cut
				DataService.Add(owner, "Coins", cut)
				if notify then
					notify:FireClient(
						owner,
						string.format(
							"🪂 %s dove off your tree: +$%s for you!",
							player.DisplayName,
							Config.Abbrev(cut)
						)
					)
					notify:FireClient(
						player,
						string.format(
							"🪂 %d%% ($%s) went to %s for their tree",
							math.floor((D.OwnerCut or 0) * 100 + 0.5),
							Config.Abbrev(cut),
							owner.DisplayName
						)
					)
				end
			end
		end
		DataService.Add(player, "Coins", coins)
		remote:FireClient(player, "Reward", coins, drop)
	end
end

function DiveService.Start(remotes: Folder)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Dive"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onDive)
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	Players.PlayerRemoving:Connect(function(p)
		starts[p] = nil
		lastPaid[p] = nil
	end)
end

return DiveService
