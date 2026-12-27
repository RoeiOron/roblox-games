--!strict
--[[
	where a bug is at any moment. The server never moves bug models: each one carries its path as
	attributes and every client animates it with BugPath.State; the server uses the same maths to
	check swats (BugService). attributes: T0 (server time it starts), Spawn, Land, FruitAt, Normal
	(Vector3s) phases: Fly (Spawn -> Land, an arc) -> Crawl (Land -> FruitAt) -> Eat -> Leave (flies
	off) -> Gone
]]

local Config = require(script.Parent.Parent.settings)
local B = Config.Bugs

local BugPath = {}

local function ease(t: number): number
	return t * t * (3 - 2 * t)
end

local function look(pos: Vector3, fwd: Vector3, up: Vector3): CFrame
	if fwd.Magnitude < 0.01 then
		fwd = Vector3.new(0, 0, -1)
	end
	fwd = fwd.Unit
	if math.abs(fwd:Dot(up.Unit)) > 0.97 then
		up = math.abs(fwd.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	end
	return CFrame.lookAt(pos, pos + fwd, up)
end

-- (CFrame?, phase) at server time `t`. nil = not visible (waiting / gone)
function BugPath.State(bug: Instance, t: number): (CFrame?, string)
	local t0 = bug:GetAttribute("T0")
	local sp, la, fa = bug:GetAttribute("Spawn"), bug:GetAttribute("Land"), bug:GetAttribute("FruitAt")
	local n = bug:GetAttribute("Normal") or Vector3.yAxis
	if typeof(t0) ~= "number" or typeof(sp) ~= "Vector3" or typeof(la) ~= "Vector3" or typeof(fa) ~= "Vector3" then
		return nil, "Gone"
	end
	local s = t - t0
	if s < 0 then
		return nil, "Wait"
	end
	local crawlDir = fa - la
	if s < B.FlyTime then
		local e = ease(s / B.FlyTime)
		local pos = sp:Lerp(la, e) + Vector3.new(0, math.sin(math.pi * e) * 5, 0)
		local flat = Vector3.new(la.X - sp.X, 0, la.Z - sp.Z)
		-- turns from flying level to sitting on the bark as it lands
		local up = Vector3.yAxis:Lerp(n, math.clamp((e - 0.7) / 0.3, 0, 1))
		local fwd = flat:Lerp(crawlDir, math.clamp((e - 0.7) / 0.3, 0, 1))
		return look(pos, fwd, up) * CFrame.Angles(math.sin(t * 22) * 0.12, 0, 0), "Fly"
	end
	s -= B.FlyTime
	if s < B.CrawlTime then
		local c = s / B.CrawlTime
		local pos = la:Lerp(fa, c)
		return look(pos, crawlDir, n) * CFrame.Angles(0, math.sin(t * 12) * 0.25, 0), "Crawl"
	end
	s -= B.CrawlTime
	if s < B.EatTime then
		return look(fa, crawlDir, n) * CFrame.Angles(math.sin(t * 30) * 0.18, 0, 0), "Eat"
	end
	s -= B.EatTime
	if s < B.LeaveTime then
		local e = s / B.LeaveTime
		local away = Vector3.new(sp.X - fa.X, 0, sp.Z - fa.Z)
		away = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
		local pos = fa + away * (e * 30) + Vector3.new(0, e * e * 18, 0)
		return look(pos, away, Vector3.yAxis), "Leave"
	end
	return nil, "Gone"
end

function BugPath.Position(bug: Instance, t: number): Vector3?
	local cf = BugPath.State(bug, t)
	return cf and cf.Position or nil
end

-- seconds from T0 until it eats (and until it's gone)
function BugPath.EatAt(): number
	return B.FlyTime + B.CrawlTime + B.EatTime
end
function BugPath.Total(): number
	return B.FlyTime + B.CrawlTime + B.EatTime + B.LeaveTime
end

return BugPath
