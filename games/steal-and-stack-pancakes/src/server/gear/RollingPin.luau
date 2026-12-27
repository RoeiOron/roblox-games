--!strict
-- Rolling Pin: hits the ground, knocks over everyone near and smashes their traps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local Characters = require(Shared.logic.Characters)

local Server = script.Parent.Parent
local Knockdown = require(Server.gear.Knockdown)
local SyrupTraps = require(Server.gear.SyrupTraps)
local Targets = require(Server.gear.Targets)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local RollingPin = {}

local SHOCKWAVE_COLOR = Color3.fromRGB(120, 180, 255)
local SHOCKWAVE_TIME = 0.35
local SHOCKWAVE_STEPS = 10

local function shockwave(center: Vector3, radius: number)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, 2, 2)
	ring.Color = SHOCKWAVE_COLOR
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.3
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = CFrame.new(center.X, center.Y - 2.5, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	for i = 1, SHOCKWAVE_STEPS do
		local k = i / SHOCKWAVE_STEPS
		ring.Size = Vector3.new(0.4, radius * 2 * k, radius * 2 * k)
		ring.Transparency = 0.3 + 0.7 * k
		task.wait(SHOCKWAVE_TIME / SHOCKWAVE_STEPS)
	end
	ring:Destroy()
end

function RollingPin.use(player: Player, gear: GearSettings.GearDef)
	local root = Characters.livingRoot(player)
	if not root then
		return
	end
	local center = root.Position
	task.spawn(shockwave, center, gear.range)
	local targets = Targets.around(player, center, gear.range)
	for _, target in ipairs(targets) do
		local dropped = Targets.knockPancakes(target, gear.drop, player)
		Knockdown.knockOver(target.character, gear.stun, center)
		if target.player then
			Notify:FireClient(
				target.player,
				("🔨 %s BANNED you with the Rolling Pin! %d pancakes fell off"):format(player.DisplayName, dropped),
				"bad"
			)
		end
	end
	local smashed = SyrupTraps.smash(player, center, gear.range + 4)
	Sfx:FireAllClients("panhit", player)

	local message = if #targets > 0 then ("🔨 Slammed %d!"):format(#targets) else "🔨 Nobody in range"
	if smashed > 0 then
		message ..= ("  %d trap%s smashed"):format(smashed, if smashed == 1 then "" else "s")
	end
	Notify:FireClient(player, message, if #targets + smashed > 0 then "good" else "info")
	if #targets > 0 then
		Quests.progress(player, "bump", #targets)
	end
end

return RollingPin
