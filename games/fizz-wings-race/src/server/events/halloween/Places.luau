--!strict
-- Which props stand where: lobby, plaza, lane and level hubs.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)

local KitBasics = require(script.Parent.KitBasics)
local HalloweenProps = require(script.Parent.HalloweenProps)
local EventStands = require(script.Parent.EventStands)

local Places = {}

-- Areas
function Places.buildLobby(parent: Instance, D: any, ui: any)
	local m = KitBasics.model(parent, "Lobby")
	local center = KitBasics.lobbyW(KitBasics.L.ArcCenter)
	-- the cauldron stands in the fountain's lower pool, in front of its column
	local pool = KitBasics.lobbyW(D.CauldronAt)
	-- the giant pumpkin with its sign (lit), next to the spawn path
	local gp = KitBasics.lobbyW(D.GiantPumpkin)
	-- jack-o'-lanterns: a pair along each gate path (lit for the tier gates) + the spawn path, faces
	-- toward the path
	local function pathPair(target: Vector3, glow: boolean)
		local dir = (Vector3.new(target.X, 0, target.Z) - Vector3.new(center.X, 0, center.Z)).Unit
		local at = center + dir * D.JackRadius
		local side = dir:Cross(Vector3.yAxis)
		for s = -1, 1, 2 do
			local p = at + side * s * D.JackSide
			local g = KitBasics.ground(p + Vector3.new(0, 30, 0), 60) or p
			HalloweenProps.jack(m, KitBasics.facing(g, at), 3.2, glow)
		end
	end
	for _, g in ipairs(KitBasics.L.Gates) do
		local a = math.rad(g.Angle)
		pathPair(center + Vector3.new(math.sin(a), 0, math.cos(a)) * 100, true)
	end
	for _, g in ipairs(KitBasics.L.SideGates) do
		local a = math.rad(g.Angle)
		pathPair(center + Vector3.new(math.sin(a), 0, math.cos(a)) * 100, false)
	end
	for _, v in ipairs({}) do
		local p = KitBasics.lobbyW(v)
		HalloweenProps.jack(m, KitBasics.facing(p, KitBasics.lobbyW(Vector3.new(0, 0, v.Z))), 2.6, false)
	end
	-- the Portal Line: a jack-o'-lantern on each pillar of the first arches, facing the spawn (the first pair lit)
	if PortalLayout.Enabled() then
		local A = Config.Flight.PortalLine.Arch
		for t = 1, D.ArchJacks or 0 do
			for s = -1, 1, 2 do
				local p = KitBasics.lobbyW(Vector3.new(s * A.HalfWidth, A.Height, PortalLayout.ArchZ(t)))
				HalloweenProps.jack(m, KitBasics.facing(p, p - Vector3.new(0, 0, 10)), 3, t == 1)
			end
		end
	end
	-- trees, graveyard, giant pumpkin, candy corn, board
	for i, v in ipairs(D.Trees) do
		HalloweenProps.spookyTree(m, KitBasics.lobbyW(v), 500 + i, 1.1 + (i % 3) * 0.15)
	end
	local gy = D.Graveyard
	local rng = Random.new(77)
	for i = 1, gy.Count do
		local p = KitBasics.lobbyW(
			gy.Center
				+ Vector3.new(rng:NextNumber(-gy.Spread, gy.Spread), 0, rng:NextNumber(-gy.Spread, gy.Spread) * 0.6)
		)
		HalloweenProps.grave(
			m,
			KitBasics.facing(p, KitBasics.lobbyW(Vector3.new(0, 0, -60))) * CFrame.Angles(0, math.pi, 0),
			i
		)
	end
	for i, v in ipairs(D.CandyCorn) do
		HalloweenProps.candyCorn(m, KitBasics.lobbyW(v), 40 + i)
	end
	local bp = KitBasics.lobbyW(D.Board)
	EventStands.eventBoard(m, KitBasics.facing(bp, KitBasics.lobbyW(D.BoardFace or Vector3.new(0, 0, -80))), ui)
	-- cobwebs in the top corners of every gate opening (the gate frame looks at the arc centre)
	local function webs(g: any, width: number, height: number)
		local a = math.rad(g.Angle)
		local at = if g.At
			then Vector3.new(g.At.X, 0, g.At.Z)
			else KitBasics.L.ArcCenter + Vector3.new(math.sin(a), 0, math.cos(a)) * KitBasics.L.ArcRadius
		local p = KitBasics.lobbyW(at)
		local look = if g.Face then KitBasics.lobbyW(g.Face) else center
		local cf = CFrame.lookAt(p, Vector3.new(look.X, p.Y, look.Z))
		for s = -1, 1, 2 do
			-- corner frame: X points into the opening, -Y down, slightly in front of the gate
			local corner = cf * CFrame.new(s * (width / 2 - 0.2), height - 0.4, -1.2)
			local into = if s > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
			HalloweenProps.cobweb(m, corner * into, math.min(width * 0.45, 9))
		end
	end
	for _, g in ipairs(KitBasics.L.Gates) do
		webs(g, KitBasics.L.GateWidth, KitBasics.L.GateHeight)
	end
	for _, g in ipairs(KitBasics.L.SideGates) do
		webs(g, KitBasics.L.SideGateWidth, KitBasics.L.SideGateHeight)
	end
	-- the moon (a part, not a texture)
	local moon = KitBasics.ball(m, "Moon", D.Moon.Diameter, KitBasics.L.Center + D.Moon.Offset, D.Moon.Color, true)
	-- seen only from the main lobby (client AreaLookController): from the launch lane it was a second moon
	local lobbyOnly = Config.Lighting and Config.Lighting.Areas and Config.Lighting.Areas.LobbyOnly
	if lobbyOnly then
		CollectionService:AddTag(moon, lobbyOnly.Tag)
	end
	moon.CastShadow = false
	-- a soft glow around the moon
	local halo = KitBasics.ball(
		m,
		"MoonHalo",
		D.Moon.Diameter * (D.Moon.Halo or 1.4),
		KitBasics.L.Center + D.Moon.Offset,
		D.Moon.Color,
		true
	)
	halo.Transparency = 0.86
	halo.CastShadow = false
	if lobbyOnly then
		CollectionService:AddTag(halo, lobbyOnly.Tag)
	end
end

function Places.buildPlaza(parent: Instance, D: any, ui: any)
	local m = KitBasics.model(parent, "Plaza")
	EventStands.eggStand(m, D.EggStand, ui)
	for i, v in ipairs(D.Jacks) do
		local g = KitBasics.ground(v + Vector3.new(0, 30, 0), 60) or v
		HalloweenProps.jack(m, KitBasics.facing(g, Vector3.new(0, g.Y, v.Z)), 2.8, i <= 2)
	end
	for i, v in ipairs(D.Trees) do
		HalloweenProps.spookyTree(m, KitBasics.ground(v + Vector3.new(0, 30, 0), 60) or v, 700 + i, 1.2)
	end
	local rng = Random.new(91)
	for i = 1, D.Graves.Count do
		local p = D.Graves.Center
			+ Vector3.new(
				rng:NextNumber(-D.Graves.Spread, D.Graves.Spread),
				0,
				rng:NextNumber(-D.Graves.Spread, D.Graves.Spread)
			)
		HalloweenProps.grave(m, KitBasics.facing(p, Vector3.new(0, 0, p.Z)) * CFrame.Angles(0, math.pi, 0), 20 + i)
	end
end

function Places.buildLane(parent: Instance, D: any)
	local m = KitBasics.model(parent, "Lane")
	local map = Workspace:FindFirstChild("Map")
	local props = map and map:FindFirstChild("LaneProps", true)
	local ignore: { Instance } = if props then { props } else {}
	local i = 0
	for z = D.FromZ, D.ToZ, D.Every do
		i += 1
		local side = if i % 2 == 0 then 1 else -1
		local kind = D.Kinds[(i - 1) % #D.Kinds + 1]
		local p = KitBasics.ground(Vector3.new(side * D.X, 120, z), 200, ignore)
		if not p then
			continue
		end
		local cf = KitBasics.facing(p, Vector3.new(0, p.Y, z))
		if kind == "PumpkinS" then
			HalloweenProps.jack(m, cf, 3)
		elseif kind == "PumpkinM" then
			HalloweenProps.jack(m, cf, 5)
		elseif kind == "PumpkinL" then
			HalloweenProps.jack(m, cf, 8)
		elseif kind == "Scarecrow" then
			HalloweenProps.scarecrow(m, cf)
		elseif kind == "Grave" then
			HalloweenProps.grave(m, cf, 60 + i)
		elseif kind == "WitchHat" then
			HalloweenProps.witchHat(m, cf, 4)
		end
	end
	-- the lane is where launches fly: nothing here may block or be hit by a flyer
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

function Places.buildHubs(parent: Instance, D: any)
	local m = KitBasics.model(parent, "Hubs")
	for _, worldId in ipairs(D.Hubs) do
		local world = Config.Flight.Worlds[worldId]
		if not world then
			continue
		end
		for _, pl in ipairs(world.Platforms) do
			local side = pl.Face:Cross(Vector3.yAxis)
			local p = pl.Pad + side * 9 - pl.Face * 4
			local g = KitBasics.ground(p + Vector3.new(0, 4, 0), 12) or p
			HalloweenProps.jack(m, KitBasics.facing(g, g - pl.Face * 10), 3, false, "PadPumpkin")
		end
		local t = world.Tower
		if t then
			-- the two front corners of the arrival deck, faces toward the player who just arrived (+Z side)
			for s = -1, 1, 2 do
				local p = Vector3.new(t.X + s * (t.Size / 2 - 2.5), t.Top, t.Z - t.Size / 2 + 2.5)
				HalloweenProps.jack(
					m,
					KitBasics.facing(p, Vector3.new(t.X, t.Top, t.Z + 50)),
					2.4,
					false,
					"TowerPumpkin"
				)
			end
		end
	end
end

function Places.buildHunt(parent: Instance, event: any): { [string]: Vector3 }
	local m = KitBasics.model(parent, "Hunt")
	local spots: { [string]: Vector3 } = {}
	for _, spot in ipairs(event.Hunt) do
		local from = if spot.Lobby then KitBasics.lobbyW(spot.Lobby) else spot.World
		local p = KitBasics.ground(from, 400)
		if p then
			HalloweenProps.huntPumpkin(m, p, spot.Id)
			spots[spot.Id] = p + Vector3.new(0, 1, 0)
		else
			warn(`[HalloweenKit] hunt spot {spot.Id} found no ground below {from}`)
		end
	end
	return spots
end

return Places
