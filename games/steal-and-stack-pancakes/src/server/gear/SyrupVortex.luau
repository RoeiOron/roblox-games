--!strict
-- Syrup Vortex: pulls everyone close, then throws them outwards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local Characters = require(Shared.logic.Characters)

local Server = script.Parent.Parent
local Knockdown = require(Server.gear.Knockdown)
local Targets = require(Server.gear.Targets)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local SyrupVortex = {}

local PULL_TIME = 1.1
local SPIN_TIME = 1.4

local function spinSwirl(center: Vector3, gear: GearSettings.GearDef)
	local diameter = gear.range * 2
	local swirl = Instance.new("Part")
	swirl.Shape = Enum.PartType.Cylinder
	swirl.Size = Vector3.new(0.3, diameter, diameter)
	swirl.Color = gear.color
	swirl.Material = Enum.Material.Neon
	swirl.Transparency = 0.55
	swirl.Anchored = true
	swirl.CanCollide = false
	swirl.CanQuery = false
	swirl.CanTouch = false
	swirl.CastShadow = false
	swirl.CFrame = CFrame.new(center.X, center.Y - 2.8, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	swirl.Parent = workspace
	local startedAt = os.clock()
	while os.clock() - startedAt < SPIN_TIME and swirl.Parent do
		local k = (os.clock() - startedAt) / SPIN_TIME
		local d = diameter * (1 - 0.8 * k)
		swirl.CFrame *= CFrame.Angles(math.rad(25), 0, 0)
		swirl.Size = Vector3.new(0.3, d, d)
		task.wait(0.03)
	end
	swirl:Destroy()
end

function SyrupVortex.use(player: Player, gear: GearSettings.GearDef)
	local root = Characters.livingRoot(player)
	if not root then
		return
	end
	local center = root.Position
	task.spawn(spinSwirl, center, gear)
	local targets = Targets.around(player, center, gear.range)
	for _, target in ipairs(targets) do
		-- A knock-down pushes away from a point, so a point on the far side pulls inwards.
		local position = target.root.Position
		Knockdown.knockOver(target.character, 1.2, position + (position - center))
		if target.player then
			Notify:FireClient(target.player, ("🌀 %s's Syrup Vortex got you!"):format(player.DisplayName), "bad")
		end
	end
	Sfx:FireAllClients("zap", player)

	task.delay(PULL_TIME, function()
		for _, target in ipairs(targets) do
			if target.character.Parent then
				Knockdown.knockOver(target.character, gear.stun, center)
				Targets.knockPancakes(target, gear.drop, player)
			end
		end
		Sfx:FireAllClients("slap", player)
	end)

	if #targets > 0 then
		Notify:FireClient(player, ("🌀 Vortex grabbed %d!"):format(#targets), "good")
		Quests.progress(player, "bump", #targets)
	else
		Notify:FireClient(player, "🌀 Nobody close enough", "info")
	end
end

return SyrupVortex
