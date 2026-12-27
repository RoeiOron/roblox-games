--!strict
-- PORTAL LINE: where every portal of the line stands (Config.Flight.PortalLine). Used by the builder
-- (tools/PortalLine, LobbyBuilder, LobbyScenery), FlightService (start / retry / return
-- after a level) and the client (TunnelLobbyController: the per-player signs and the NEXT marker).
-- Lobby-local studs: x = left of the spawn's view, z = north (the way the spawn faces), y up from the floor top; + Lobby.Center = world.
-- Pairs run along +z: odd numbers on the left (+x), even numbers on the right (-x); after every PerTier portals a tier gap (the arch).
--   z(n) = FirstZ + (t - 1) * (pairs per tier * PairGap + TierGap) + pair * PairGap   (t = tier of n, pair = 0-based pair in the tier)

local Config = require(script.Parent.Parent.settings)

local F: any = Config.Flight
local PL: any = F.PortalLine
local L: any = F.Lobby

local PortalLayout = {}

local numberOf: { [string]: number } = {}
if PL then
	for n, id in ipairs(PL.Levels) do
		numberOf[id] = n
	end
end

function PortalLayout.Enabled(): boolean
	return PL ~= nil and PL.Enabled == true
end

function PortalLayout.Count(): number
	return if PL then PL.Count else 0
end

-- the course of portal n (nil = that level is not built yet)
function PortalLayout.CourseOf(n: number): string?
	return if PL then PL.Levels[n] else nil
end

-- the portal number of a course (nil = not on the line)
function PortalLayout.NumberOf(courseId: string?): number?
	return if courseId then numberOf[courseId] else nil
end

-- the tier (1-based) of portal n and its slot in the tier (1 .. PerTier)
function PortalLayout.Tier(n: number): (number, number)
	local t = math.floor((n - 1) / PL.PerTier) + 1
	return t, n - (t - 1) * PL.PerTier
end

-- lobby-local z of portal n (both portals of a pair share it)
function PortalLayout.Z(n: number): number
	local t, slot = PortalLayout.Tier(n)
	local pair = math.floor((slot - 1) / 2)
	local pairsPerTier = math.ceil(PL.PerTier / 2)
	return PL.FirstZ + (t - 1) * (pairsPerTier * PL.PairGap + PL.TierGap) + pair * PL.PairGap
end

-- +1 = the left side (+x), -1 = the right side (-x)
function PortalLayout.Side(n: number): number
	return if n % 2 == 1 then 1 else -1
end

-- lobby-local z of the arch in front of tier t
function PortalLayout.ArchZ(t: number): number
	return PortalLayout.Z((t - 1) * PL.PerTier + 1) - (PL.PairGap + PL.TierGap) / 2
end

-- lobby-local z where the avenue ends
function PortalLayout.EndZ(): number
	return PortalLayout.Z(PL.Count) + PL.PairGap / 2 + PL.EndPad
end

local function W(v: Vector3): Vector3
	return L.Center + v
end

-- the portal's ground centre (world), LookVector = toward the walkway (the portal's front)
function PortalLayout.PortalCFrame(n: number): CFrame
	local side = PortalLayout.Side(n)
	local p = W(Vector3.new(side * PL.PortalX, 0, PortalLayout.Z(n)))
	return CFrame.lookAt(p, p - Vector3.new(side, 0, 0))
end

-- the pad's centre (world, its top face at y = PadSize.Y), LookVector = toward the portal
function PortalLayout.PadCFrame(n: number): CFrame
	local side = PortalLayout.Side(n)
	local p = W(Vector3.new(side * PL.PadX, PL.PadSize.Y / 2, PortalLayout.Z(n)))
	return CFrame.lookAt(p, p + Vector3.new(side, 0, 0))
end

-- standing on the pad, facing the portal (a retry puts you here)
function PortalLayout.StandCFrame(n: number): CFrame
	local pad = PortalLayout.PadCFrame(n)
	local at = pad.Position + Vector3.new(0, PL.PadSize.Y / 2 + 3, 0)
	return CFrame.lookAt(at, at + pad.LookVector)
end

-- after a level: on the walkway beside the pad, facing the portal
function PortalLayout.ReturnCFrame(n: number): CFrame
	local side = PortalLayout.Side(n)
	local at = W(Vector3.new(side * PL.ReturnX, 3, PortalLayout.Z(n)))
	return CFrame.lookAt(at, at + Vector3.new(side, 0, 0))
end

-- is lobby-local (x, z) on the avenue (walkway, pads, portals and the blocks behind them)? Keeps the lobby scenery off it.
function PortalLayout.OnAvenue(x: number, z: number, margin: number): boolean
	if not PortalLayout.Enabled() then
		return false
	end
	return math.abs(x) < PL.HalfWidth + margin and z > PortalLayout.ArchZ(1) - PL.TierGap / 2 - margin
end

-- the Wins a portal pays per clear: the course's, or (not built yet) the last built level's x Growth^(levels past it)
function PortalLayout.Reward(n: number): number
	local id = PortalLayout.CourseOf(n)
	local course = id and F.Courses[id]
	if course then
		return course.Wins or 0
	end
	local last = F.Courses[PL.Levels[#PL.Levels]]
	return math.floor((last and last.Wins or 100) * PL.Reward.Growth ^ (n - #PL.Levels))
end

-- the theme key of portal n (Config.Flight.PortalLine.Looks)
function PortalLayout.Theme(n: number): string
	for _, th in ipairs(PL.Themes) do
		if n <= th.To then
			return th.Theme
		end
	end
	return PL.Themes[#PL.Themes].Theme
end

return PortalLayout
