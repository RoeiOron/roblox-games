--!strict
-- Your best run, flying next to you.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local StateController = require(script.Parent.Parent.state.StateController)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local Ghost = {}

-- Ghost (best run)
function Ghost.clearGhost()
	if FlightState.ghostModel then
		FlightState.ghostModel:Destroy()
		FlightState.ghostModel = nil
	end
	table.clear(FlightState.ghostPath)
end

function Ghost.loadGhost(courseId: string)
	Ghost.clearGhost()
	local data = StateController.GetValue("flight")
	local ghost = type(data) == "table" and type(data.ghosts) == "table" and data.ghosts[courseId]
	if type(ghost) ~= "table" or type(ghost.p) ~= "string" then
		return
	end
	for x, y, z in string.gmatch(ghost.p, "(%-?%d+),(%-?%d+),(%-?%d+)") do
		table.insert(
			FlightState.ghostPath,
			Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number)
		)
	end
	if #FlightState.ghostPath < 2 then
		return
	end
	local m = Instance.new("Model")
	m.Name = "FlightGhost"
	local function block(size: Vector3, offset: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = F.Ghost.Color
		p.Transparency = F.Ghost.Transparency
		p.Size = size
		p:SetAttribute("Offset", offset)
		p.Parent = m
		return p
	end
	local body = block(Vector3.new(2, 1.2, 4), CFrame.new())
	body.Name = "Body"
	block(Vector3.new(1.4, 1.2, 1.4), CFrame.new(0, 0, -2.6))
	block(Vector3.new(6, 0.4, 1.6), CFrame.new(-3.5, 0.3, 0.6))
	block(Vector3.new(6, 0.4, 1.6), CFrame.new(3.5, 0.3, 0.6))
	m.PrimaryPart = body
	m.Parent = Workspace
	FlightState.ghostModel = m
end

function Ghost.updateGhost(t: number)
	local m = FlightState.ghostModel
	if not m or #FlightState.ghostPath < 2 then
		return
	end
	local fi = t * F.Server.GhostHz + 1
	local i = math.floor(fi)
	if i >= #FlightState.ghostPath then
		m.Parent = nil
		return
	end
	m.Parent = Workspace
	local a, b = FlightState.ghostPath[i], FlightState.ghostPath[i + 1]
	local pos = a:Lerp(b, fi - i)
	local dir = b - a
	local cf = if dir.Magnitude > 0.05 then CFrame.lookAt(pos, pos + dir) else CFrame.new(pos)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			p.CFrame = cf * (p:GetAttribute("Offset") :: CFrame)
		end
	end
end

return Ghost
