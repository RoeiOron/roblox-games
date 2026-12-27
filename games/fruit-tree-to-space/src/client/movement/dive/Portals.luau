--!strict
-- The openings in each floor and the sign above a tunnel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local D = Config.Dive

local Tunnels = require(script.Parent.Tunnels)
type Tunnel = Tunnels.Tunnel

type Dive = Tunnels.Dive

local Rings = require(script.Parent.Rings)

local Portals = {}

-- Floor portals (one part each) + the "DIVE" sign on top of each tunnel
local portals: { [string]: { part: BasePart, pos: Vector3 } } = {}
local signs: { [Model]: BillboardGui } = {}

function Portals.makeLabel(parent: Instance, text: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0
	l.Parent = parent
	return l
end

local function makePortal(pos: Vector3, hue: number): BasePart
	local p = Instance.new("Part")
	p.Name = "DivePortal"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.25, D.PortalRadius * 2, D.PortalRadius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)) -- lying flat
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromHSV(hue, 0.55, 1)
	p.Transparency = 0.35
	p.Parent = workspace
	local att = Instance.new("Attachment")
	att.Parent = p
	local pe = Instance.new("ParticleEmitter") -- sparkles drifting UP out of the hole
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Shape = Enum.ParticleEmitterShape.Cylinder
	pe.EmissionDirection = Enum.NormalId.Right -- (the part is turned: Right = up)
	pe.Rate = 14
	pe.Speed = NumberRange.new(3, 7)
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Size = NumberSequence.new(0.6, 0)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hue, 0.5, 1))
	pe.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 40)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.Parent = p
	Portals.makeLabel(bb, "🪂 DIVE ↓", Color3.fromRGB(255, 235, 120))
	return p
end

local function sign(t: Tunnel)
	local bb = signs[t.plot]
	if not bb then
		local att = Instance.new("Attachment")
		att.Name = "DiveSign"
		att.Parent = workspace.Terrain
		bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(150, 52)
		bb.MaxDistance = 420
		bb.LightInfluence = 0
		bb.Adornee = att
		bb.Parent = player:WaitForChild("PlayerGui")
		Portals.makeLabel(bb, "🪂 DIVE", Color3.fromRGB(255, 235, 120))
		signs[t.plot] = bb
	end
	(bb.Adornee :: Attachment).CFrame = CFrame.new(t.axis.X, t.topY + 9, t.axis.Z)
end

-- keep rings near the camera drawn + portals / signs in place (4x a second, every frame while diving)
function Portals.refreshWorld()
	Tunnels.tunnelList = Tunnels.readTunnels()
	local camPos = camera.CFrame.Position
	local cands = {}
	local alive: { [Model]: boolean } = {}
	local livePortals: { [string]: boolean } = {}
	for _, t in Tunnels.tunnelList do
		alive[t.plot] = true
		sign(t)
		for i, y in t.floors do
			local key = t.plot.Name .. ":" .. i
			local pos = Vector3.new(t.axis.X, y, t.axis.Z)
			local pt = portals[key]
			if pt and (pt.pos - pos).Magnitude > 0.5 then
				pt.part:Destroy()
				pt = nil
			end
			if not pt then
				portals[key] = { part = makePortal(pos, t.hue), pos = pos }
			end
			livePortals[key] = true
		end
		if Vector3.new(camPos.X - t.axis.X, 0, camPos.Z - t.axis.Z).Magnitude < D.ShowRange then
			local n = math.floor((t.topY - t.bottomY - 10) / D.TunnelSpacing)
			for i = 0, n do
				local y = t.topY - i * D.TunnelSpacing
				local p = Vector3.new(t.axis.X, y, t.axis.Z)
				local d = (p - camPos).Magnitude
				if d < D.ShowRange then
					table.insert(
						cands,
						{
							key = t.plot.Name .. ":" .. i,
							plotName = t.plot.Name,
							p = p,
							d = d,
							color = Color3.fromHSV((t.hue + i * 0.05) % 1, 0.7, 1),
						}
					)
				end
			end
		end
	end
	for key, pt in portals do
		if not livePortals[key] then
			pt.part:Destroy()
			portals[key] = nil
		end
	end
	for plot, bb in signs do
		if not alive[plot] then
			if bb.Adornee then
				bb.Adornee:Destroy()
			end
			bb:Destroy()
			signs[plot] = nil
		end
	end
	table.sort(cands, function(x, y)
		return x.d < y.d
	end)
	local want = {}
	for i = 1, math.min(#cands, D.MaxRings) do
		want[cands[i].key] = cands[i]
	end
	for key, ring in Rings.used do
		if not want[key] then
			Rings.showRing(ring, false)
			ring.key, ring.flashAt = nil, nil
			Rings.used[key] = nil
			table.insert(Rings.pool, ring)
		end
	end
	for key, w in want do
		local ring = Rings.used[key]
		if not ring then
			ring = table.remove(Rings.pool) or Rings.newRing()
			Rings.used[key] = ring
			ring.key, ring.plotName = key, w.plotName
			for _, beam in ring.beams do
				beam.Color = ColorSequence.new(w.color)
			end
			Rings.styleRing(ring, Rings.BASE_W, Rings.BASE_T)
			Rings.showRing(ring, true)
			ring.y = math.huge
		end
		if ring.y ~= w.p.Y or (ring.center - w.p).Magnitude > 0.5 then
			ring.y, ring.center = w.p.Y, w.p
			Rings.placeRing(ring, w.p, D.RingRadius)
		end
	end
end

-- rings you dive through flash bigger and fade back; portals pulse
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, ring in Rings.used do
		if ring.flashAt then
			local k = (now - ring.flashAt) / 0.35
			if k >= 1 then
				ring.flashAt = nil
				Rings.styleRing(ring, Rings.BASE_W, Rings.BASE_T)
				Rings.placeRing(ring, ring.center, D.RingRadius)
			else
				Rings.styleRing(ring, Rings.BASE_W + k * 3, Rings.BASE_T + k * 0.7)
				Rings.placeRing(ring, ring.center, D.RingRadius * (1 + k * 0.7))
			end
		end
	end
	local pulse = 0.3 + 0.15 * math.sin(now * 3)
	for _, pt in portals do
		pt.part.Transparency = pulse
	end
end)

return Portals
