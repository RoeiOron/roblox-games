--!strict
-- Checks a reported landing against the server's own heights, then pays for it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState = require(script.Parent.RagdollState)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)
local Punching = require(script.Parent.Punching)

local FallPay = {}

-- landings: the client reports, the server checks against its own height history
-- a limp fall pays like a dive of that height off your own tree
FallPay.lastFallPay = {} :: { [Player]: number }
FallPay.fallPaidOnce = {} :: { [Player]: boolean }
local DataServiceRef = nil
local function fallPay(player: Player, drop: number, now: number): number
	local FM = RC.FallMoney
	if not (FM and FM.On) then
		return 0
	end
	DataServiceRef = DataServiceRef or require(script.Parent.Parent.data.DataService)
	local DS = DataServiceRef
	if not DS.IsLoaded(player) or now - (FallPay.lastFallPay[player] or -99) < (FM.Cooldown or 2) then
		return 0
	end
	local sv = workspace:GetServerTimeNow()
	if sv - (player:GetAttribute("DivePaidAt") or 0) < 4 then
		return 0 -- (a dive already paid this fall)
	end
	local tier = DS.Get(player, "TreeTier") or 0
	local level = DS.Get(player, "TreeLevel") or 1
	local coins =
		math.floor(Config.DiveReward(tier, level, drop) * Config.SellMultiplier(player) * (FM.Mult or 1) + 0.5)
	if coins <= 0 then
		return 0
	end
	FallPay.lastFallPay[player] = now
	player:SetAttribute("FallPaidAt", sv)
	DS.Add(player, "Coins", coins)
	if not FallPay.fallPaidOnce[player] then
		FallPay.fallPaidOnce[player] = true
		PunchStats.logEvent(player, "Fall_FirstPaid")
	end
	return coins
end

function FallPay.landed(player: Player, drop: number, clientAt: any, dev: boolean?)
	local char = player.Character
	local body = char and BodyControl.torsoOf(char)
	if not body then
		return
	end
	-- only a LIMP body cracks the ground
	if not dev and not RagdollState.active[char] then
		return
	end
	local now = os.clock()
	local hist = RagdollState.history[player]
	if not hist or #hist == 0 then
		return
	end
	-- your client knows first where you landed (the server still sees you ~30 studs up for a moment
	-- after a fast fall). Believe it only if it's close to what the server sees.
	local at = body.Position
	if
		typeof(clientAt) == "Vector3"
		and clientAt.X == clientAt.X
		and clientAt.Y == clientAt.Y
		and clientAt.Z == clientAt.Z
	then
		local off = clientAt - body.Position
		if Vector3.new(off.X, 0, off.Z).Magnitude < 30 and off.Y < 6 and off.Y > -90 then
			at = clientAt
		end
	end
	local y = at.Y
	local peak = -math.huge
	for _, h in hist do
		if now - h[1] < 14 then
			peak = math.max(peak, h[2])
		end
	end
	local real = peak - y
	if real < RC.MinDrop - 6 then
		return -- the server never saw you that high
	end
	drop = math.clamp(drop, RC.MinDrop, real + 10)
	FallAndGetUp.rayParams.FilterDescendantsInstances = FallAndGetUp.ignoreList()
	local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), FallAndGetUp.rayParams)
	local pos = hit and hit.Position or (at - Vector3.new(0, 2, 0))
	local C = RC.Crack
	local radius = math.min(C.Base + drop * C.PerStud, C.Max)
	local coins = fallPay(player, math.min(drop, real), now)
	RagdollState.fxRemote:FireAllClients("Land", pos, drop, player.UserId, radius, coins)
	Punching.shockwave(player, pos, radius)
	RagdollState.history[player] = { { now, y } } -- the next landing is measured from here
end

return FallPay
