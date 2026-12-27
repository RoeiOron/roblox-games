--!strict
-- The flight along the lane, moved by the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local MapService = require(script.Parent.Parent.world.MapService)
local Ragdoll = require(script.Parent.Ragdoll)
local L = Config.Launch
local LC: any = require(ReplicatedStorage.Shared.settings.features.LaneConfig) -- lane air minigame (steer, coins, rings)

local LaunchState = require(script.Parent.LaunchState)
type Runtime = LaunchState.Runtime

local Pads = require(script.Parent.Pads)
local Payout = require(script.Parent.Payout)
local Explosion = require(script.Parent.Explosion)
local LaneCoins = require(script.Parent.LaneCoins)

local Flight = {}

local function land(player: Player, rt: Runtime, finish: Vector3)
	if rt.flight then
		rt.flight:Disconnect()
		rt.flight = nil
	end
	local root = rt.root
	local character = root and root.Parent
	if not root or not (character and character:IsA("Model")) then
		Pads.reset(player, rt)
		return
	end
	root.CFrame = CFrame.lookAt(finish, finish + LaunchState.LANE_DIRECTION)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	Pads.removeTrail(rt)
	Pads.restoreWalkSpeed(rt)
	LaunchState.setState(player, rt, "landed")
	Ragdoll.Apply(character, L.LandRagdollSeconds)
	RemoteService.FireAll("LaunchFx", { kind = "Land", userId = player.UserId, position = finish })
	LaneCoins.awardAir(player, rt)
	Pads.sendPending(player, rt)

	local token = rt.token
	task.delay(L.ReturnDelaySeconds, function()
		if rt.token == token then
			Explosion.returnPlayer(player, rt, false)
		end
	end)
end

-- Starts the deterministic flight for `power` from the player's pad. Pays out first.
function Flight.fly(player: Player, rt: Runtime, power: number, allowSecret: boolean, bypassGate: boolean?)
	local profile = DataService.Get(player)
	local root, humanoid, pad, stand = rt.root, rt.humanoid, rt.pad, rt.standCFrame
	if not profile or not root or not root.Parent or not humanoid or not pad or not stand then
		Pads.reset(player, rt)
		return
	end
	local laneStart = MapService.GetLaneStart(rt.worldId)
	if not laneStart then
		warn(`[LaunchService] No lane for world {rt.worldId}`)
		Pads.reset(player, rt)
		return
	end
	if not LaunchState.isFinite(power) or power < 0 then
		power = 0
	end
	-- lane gate: the last zone needs maxed gear (best bottle + best wings); otherwise the landing stops before it
	if not bypassGate then
		local flightData: any = profile.flight
		local wingsIndex = if type(flightData) == "table" then tonumber(flightData.wings) else nil
		local capped: boolean
		power, capped = Formulas.LaneGatedPower(rt.worldId, power, profile.equippedBottle, wingsIndex)
		if capped then
			RemoteService.Fire("Notify", player, L.GearCapText, "Warn")
		end
	end

	local landingZ, zone = Formulas.LandingZ(rt.worldId, power)
	local secret = allowSecret and LaunchState.rng:NextNumber() < L.SecretChance
	local meters = math.floor(power)
	local wins = Formulas.WinsForLaunch(Pads.context(player, profile, rt.worldId), zone, secret)
	rt.pending = Payout.payout(player, "Land", zone, meters, wins, secret)

	local start = stand.Position
	local perp = Vector3.new(LaunchState.LANE_DIRECTION.Z, 0, -LaunchState.LANE_DIRECTION.X) -- sideways across the lane
	local lateral = perp * (start - laneStart):Dot(perp) -- the pad's offset from the lane centre line
	local finish = Vector3.new(laneStart.X, laneStart.Y + (start.Y - LaunchState.topOf(pad)), laneStart.Z)
		+ LaunchState.LANE_DIRECTION * landingZ
		+ lateral
	local horizontal = (Vector3.new(finish.X, 0, finish.Z) - Vector3.new(start.X, 0, start.Z)).Magnitude
	local duration = Formulas.FlightDuration(zone)
		* (if LC.Enabled then LC.AirTimeMult else 1)
		* (if rt.clipMode then L.ClipSlowMo else 1)
	local apex = Formulas.ApexHeight(horizontal)

	-- lane air minigame: this player's own coins and rings along the arc (nobody else sees or takes them)
	local air: any = nil
	if LC.Enabled then
		local coins, rings = {}, {}
		for i = 1, LC.CoinCount do
			local a = LC.FirstAlpha + (LC.LastAlpha - LC.FirstAlpha) * (i - 1) / math.max(1, LC.CoinCount - 1)
			local pos = Formulas.ParabolaPoint(start, finish, apex, a)
				+ perp * LaunchState.rng:NextNumber(-LC.CoinSpread, LC.CoinSpread)
				+ Vector3.yAxis * LaunchState.rng:NextNumber(-LC.CoinLift, LC.CoinLift)
			coins[i] = { id = i, pos = Vector3.new(pos.X, math.max(pos.Y, finish.Y + 4), pos.Z), got = false }
		end
		for i, spec in ipairs(LC.Rings) do
			local pos = Formulas.ParabolaPoint(start, finish, apex, spec.Alpha)
				+ perp * LaunchState.rng:NextNumber(-LC.RingSpread, LC.RingSpread)
			rings[i] = {
				id = i,
				pos = Vector3.new(pos.X, math.max(pos.Y, finish.Y + LC.RingRadius + 2), pos.Z),
				alpha = spec.Alpha,
				mult = spec.Mult,
				done = false,
			}
		end
		local baseOffset = (start - laneStart):Dot(perp)
		air = {
			coins = coins,
			rings = rings,
			coinsGot = 0,
			mult = 1,
			lat = 0,
			steer = 0,
			minLat = -LC.LaneHalf - baseOffset,
			maxLat = LC.LaneHalf - baseOffset,
		}
		rt.air = air
	end

	Pads.freePad(rt, true)
	root.Anchored = true
	Pads.addTrail(rt, root, secret)
	LaunchState.setState(player, rt, "flying")
	if air then
		local sendCoins, sendRings = {}, {}
		for _, coin in ipairs(air.coins) do
			table.insert(sendCoins, { id = coin.id, pos = coin.pos })
		end
		for _, ring in ipairs(air.rings) do
			table.insert(sendRings, { id = ring.id, pos = ring.pos, mult = ring.mult })
		end
		RemoteService.Fire(
			"LaneAir",
			player,
			{
				kind = "Start",
				coins = sendCoins,
				rings = sendRings,
				coinRadius = LC.CoinRadius,
				ringRadius = LC.RingRadius,
				direction = LaunchState.LANE_DIRECTION,
			}
		)
	end
	RemoteService.FireAll("LaunchFx", {
		kind = "Launch",
		userId = player.UserId,
		position = start,
		finish = finish,
		duration = duration,
		meters = meters,
		zone = zone,
		secret = secret,
	})

	local pitch = CFrame.Angles(math.rad(L.FlightPitch), 0, 0)
	local startedAt = os.clock()
	local token = rt.token
	rt.flight = RunService.Heartbeat:Connect(function(dt)
		if rt.token ~= token then
			return
		end
		if not root.Parent or humanoid.Health <= 0 then
			Pads.reset(player, rt) -- reset / death mid-flight
			return
		end
		local alpha = math.min(1, (os.clock() - startedAt) / duration)
		local flightAir = rt.air
		if flightAir then
			-- perp = (Dz, 0, -Dx) points to the LEFT of the lane direction; D/Right (steer +1) must move to the right = -perp
			flightAir.lat =
				math.clamp(flightAir.lat - flightAir.steer * LC.SteerSpeed * dt, flightAir.minLat, flightAir.maxLat)
		end
		local offset = if flightAir then perp * flightAir.lat else Vector3.zero
		if alpha >= 1 then
			land(player, rt, finish + offset)
			return
		end
		local position = Formulas.ParabolaPoint(start, finish, apex, alpha) + offset
		local ahead = Formulas.ParabolaPoint(start, finish, apex, alpha + LaunchState.TANGENT_STEP) + offset
		if flightAir then
			LaneCoins.collectAir(player, flightAir, position, alpha)
		end
		local direction = ahead - position
		if direction.Magnitude > 1e-4 then
			root.CFrame = CFrame.lookAt(position, ahead) * pitch -- body faces the travel direction
		else
			root.CFrame = CFrame.new(position)
		end
	end)
end

return Flight
