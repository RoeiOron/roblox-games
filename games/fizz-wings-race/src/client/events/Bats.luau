--!strict
-- Bats that fly around the lobby.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)

local EventState = require(script.Parent.EventState)

local Bats = {}

-- bats circling over the lobby (client only)
local bats: { { model: Model, body: BasePart, wings: { BasePart }, r: number, h: number, speed: number, phase: number } } =
	{}
function Bats.buildBats()
	if #bats > 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "HalloweenBats"
	local count = if EventState.lowFx() then 3 else 8
	local rng = Random.new(13)
	for i = 1, count do
		local m = Instance.new("Model")
		m.Name = "Bat"
		local function part(name: string, size: Vector3, color: Color3): BasePart
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size
			p.Color = color
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = m
			return p
		end
		local body = part("Body", Vector3.new(1, 1, 1.6), Color3.fromRGB(30, 24, 36))
		local wings = {
			part("WingL", Vector3.new(2.6, 0.2, 1.4), Color3.fromRGB(60, 36, 86)),
			part("WingR", Vector3.new(2.6, 0.2, 1.4), Color3.fromRGB(60, 36, 86)),
		}
		m.PrimaryPart = body
		m.Parent = folder
		table.insert(
			bats,
			{
				model = m,
				body = body,
				wings = wings,
				r = rng:NextNumber(40, 110),
				h = rng:NextNumber(30, 70),
				speed = rng:NextNumber(0.25, 0.5) * (if i % 2 == 0 then 1 else -1),
				phase = rng:NextNumber(0, math.pi * 2),
			}
		)
	end
	folder.Parent = Workspace
end

function Bats.clearBats()
	for _, b in ipairs(bats) do
		b.model:Destroy()
	end
	table.clear(bats)
	local folder = Workspace:FindFirstChild("HalloweenBats")
	if folder then
		folder:Destroy()
	end
end

function Bats.stepBats(t: number)
	if #bats == 0 then
		return
	end
	local center = Config.Flight.Lobby.Center + Config.Flight.Lobby.ArcCenter
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - center).Magnitude > 600 then
		return -- far from the lobby: no work
	end
	local parts: { BasePart } = {}
	local cfs: { CFrame } = {}
	for _, b in ipairs(bats) do
		local a = b.phase + t * b.speed
		local pos = center + Vector3.new(math.cos(a) * b.r, b.h + math.sin(t * 1.3 + b.phase) * 4, math.sin(a) * b.r)
		local ahead = center
			+ Vector3.new(
				math.cos(a + 0.05 * math.sign(b.speed)) * b.r,
				b.h,
				math.sin(a + 0.05 * math.sign(b.speed)) * b.r
			)
		local cf = CFrame.lookAt(pos, Vector3.new(ahead.X, pos.Y, ahead.Z))
		local flap = math.sin(t * 14 + b.phase) * 0.7
		table.insert(parts, b.body)
		table.insert(cfs, cf)
		table.insert(parts, b.wings[1])
		table.insert(cfs, cf * CFrame.new(-0.5, 0, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-1.3, 0, 0))
		table.insert(parts, b.wings[2])
		table.insert(cfs, cf * CFrame.new(0.5, 0, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(1.3, 0, 0))
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return Bats
