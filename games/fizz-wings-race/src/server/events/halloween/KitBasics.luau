--!strict
-- Parts, lights and small helpers for the Halloween props.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local K: any = require(script.Parent.Parent.LegoKit)

local KitBasics: any = {}

KitBasics.L = Config.Flight.Lobby
KitBasics.P = K.Palette

function KitBasics.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

KitBasics.ORANGE = KitBasics.rgb(255, 140, 30)
KitBasics.ORANGE_DARK = KitBasics.rgb(214, 98, 18)
KitBasics.FACE = KitBasics.rgb(255, 214, 80)
KitBasics.STEM = KitBasics.rgb(70, 120, 40)
KitBasics.BARK = KitBasics.rgb(46, 34, 52)
KitBasics.BARK2 = KitBasics.rgb(66, 44, 78)
KitBasics.STONE = KitBasics.rgb(150, 150, 160)
KitBasics.STONE2 = KitBasics.rgb(118, 118, 130)
KitBasics.DIRT = KitBasics.rgb(92, 64, 44)
KitBasics.WEB = KitBasics.rgb(235, 235, 245)
KitBasics.BLACK = KitBasics.rgb(30, 26, 36)
KitBasics.PURPLE = KitBasics.rgb(120, 60, 190)
KitBasics.GREEN = KitBasics.rgb(110, 255, 90)
KitBasics.POT = KitBasics.rgb(112, 64, 176) -- the cauldron: purple (black, then deep purple (60, 30, 95), read as a hole at night)
KitBasics.POT_RIM = KitBasics.rgb(200, 140, 255) -- a glowing rim outlines the pot in the dark
KitBasics.STRAW = KitBasics.rgb(236, 196, 92)

KitBasics.root = nil :: Folder?
KitBasics.undo = {} :: { () -> () }
KitBasics.board = {} :: { [string]: TextLabel }
KitBasics.lightsLeft = 0

-- Helpers
function KitBasics.lobbyW(v: Vector3): Vector3
	return KitBasics.L.Center + v
end

function KitBasics.model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- drop a point straight down onto the first solid thing below it (not the event decoration, not characters)
function KitBasics.ground(from: Vector3, depth: number?, extra: { Instance }?): Vector3?
	local ignore: { Instance } = table.clone(extra or {})
	if KitBasics.root then
		table.insert(ignore, KitBasics.root)
	end
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(from, Vector3.new(0, -(depth or 400), 0), rayParams)
	return hit and hit.Position or nil
end

-- the flat CFrame at `at` looking toward `target` (same height)
function KitBasics.facing(at: Vector3, target: Vector3): CFrame
	local flat = Vector3.new(target.X, at.Y, target.Z)
	if (flat - at).Magnitude < 0.01 then
		return CFrame.new(at)
	end
	return CFrame.lookAt(at, flat)
end

function KitBasics.ball(parent: Instance, name: string, d: number, at: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(d, d, d)
	p.Position = at
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

function KitBasics.light(parent: Instance, color: Color3, range: number, brightness: number)
	if KitBasics.lightsLeft <= 0 then
		return
	end
	KitBasics.lightsLeft -= 1
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

-- LED strip: a thin glowing Neon bar
KitBasics.LED_COLORS = {
	KitBasics.rgb(170, 90, 255),
	KitBasics.rgb(110, 255, 90),
	KitBasics.rgb(255, 140, 30),
	KitBasics.rgb(80, 220, 255),
	KitBasics.rgb(255, 80, 200),
}
local ledSeed = 0
function KitBasics.led(parent: Instance, cf: CFrame, size: Vector3, color: Color3?)
	ledSeed += 1
	K.Deco(
		parent,
		{
			Name = "Led",
			Size = size,
			CFrame = cf,
			Color = color or KitBasics.LED_COLORS[ledSeed % #KitBasics.LED_COLORS + 1],
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
end

return KitBasics
