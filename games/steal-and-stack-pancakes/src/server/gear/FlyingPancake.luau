--!strict
-- Flying Pancake: puts a giant pancake under your feet. The client steers while FlyUntil is in the future.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local Characters = require(Shared.logic.Characters)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local FlyingPancake = {}

local function rideParts(root: BasePart, gear: GearSettings.GearDef): { BasePart }
	local ride = Instance.new("Part")
	ride.Name = "FlyingPancake"
	ride.Shape = Enum.PartType.Cylinder
	ride.Size = Vector3.new(0.7, 7, 7)
	ride.Color = gear.color
	ride.Material = gear.material
	ride.Massless = true
	ride.CanCollide = false
	ride.CanQuery = false
	ride.CanTouch = false
	ride.CFrame = root.CFrame * CFrame.new(0, -3.2, 0) * CFrame.Angles(0, 0, math.rad(90))
	local butter = Instance.new("Part")
	butter.Name = "Butter"
	butter.Size = Vector3.new(1.4, 0.5, 1.4)
	butter.Color = Color3.fromRGB(255, 225, 110)
	butter.Material = Enum.Material.SmoothPlastic
	butter.Massless = true
	butter.CanCollide = false
	butter.CanQuery = false
	butter.CanTouch = false
	butter.CFrame = root.CFrame * CFrame.new(1.8, -2.6, 1.2)
	local trail = Instance.new("ParticleEmitter")
	trail.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 220, 140))
	trail.LightEmission = 0.6
	trail.Size = NumberSequence.new(0.4)
	trail.Lifetime = NumberRange.new(0.5, 0.9)
	trail.Rate = 18
	trail.Speed = NumberRange.new(0.5, 1)
	trail.Parent = ride
	return { ride, butter }
end

function FlyingPancake.use(player: Player, gear: GearSettings.GearDef)
	local root = Characters.livingRoot(player)
	if not root then
		return
	end
	player:SetAttribute("FlyUntil", workspace:GetServerTimeNow() + GearSettings.FLY_TIME)
	for _, p in ipairs(rideParts(root, gear)) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		p.Parent = player.Character
		Debris:AddItem(p, GearSettings.FLY_TIME)
	end
	Notify:FireClient(
		player,
		("🥞 Fly for %ds! Steer with the camera, Space to go up"):format(GearSettings.FLY_TIME),
		"good"
	)
	Sfx:FireAllClients("dash", player)
end

return FlyingPancake
