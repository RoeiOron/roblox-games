--!strict
-- One swing at whoever is in front. A pan knocks pancakes off; the Tazer and Freeze Pans only stun, for longer.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local Characters = require(Shared.logic.Characters)
local GearMath = require(Shared.logic.GearMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Knockdown = require(Server.gear.Knockdown)
local Targets = require(Server.gear.Targets)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local PanSwing = {}

local function findTarget(player: Player, gear: GearSettings.GearDef): Targets.Target?
	local range = gear.range
	if PlayerData.hasPass(player, "Spatula") then
		range += GearSettings.SPATULA_RANGE_BONUS
	end
	local target = Targets.inFront(player, range)
	if not target then
		Targets.explainMiss(player, range)
	end
	return target
end

-- Protects the victim for a while and counts the hit.
local function countHit(player: Player, victim: Player?)
	Quests.progress(player, "bump", 1)
	local session = victim and PlayerData.getSession(victim)
	local profile = PlayerData.getProfile(player)
	if not victim or not session or not profile then
		return
	end
	session.ImmuneUntil = os.clock() + GearSettings.HIT_IMMUNITY
	victim:SetAttribute("ImmuneUntil", os.time() + GearSettings.HIT_IMMUNITY)
	profile.Bumps += 1
end

function PanSwing.knock(player: Player, gear: GearSettings.GearDef)
	Sfx:FireAllClients("swing", player)
	local root = Characters.livingRoot(player)
	local target = findTarget(player, gear)
	if not root or not target then
		return
	end
	local victim = target.player
	local victimProfile = victim and PlayerData.getProfile(victim)
	local count = GearMath.dropCount(gear.drop, if victimProfile then victimProfile.Upgrades.Balance else 0)
	if PlayerData.hasPass(player, "Spatula") then
		count += GearSettings.SPATULA_DROP_BONUS
	end
	local dropped = Targets.knockPancakes(target, count, player)
	Knockdown.knockOver(target.character, gear.stun, root.Position)
	countHit(player, victim)

	local name = Targets.nameOf(target)
	if dropped > 0 then
		Notify:FireClient(
			player,
			("%s You knocked %d pancakes off %s - grab them!"):format(gear.icon, dropped, name),
			"good"
		)
	else
		Notify:FireClient(player, ("%s You knocked %s down!"):format(gear.icon, name), "good")
	end
	if victim and dropped > 0 then
		Notify:FireClient(
			victim,
			("%s %s hit you with the %s! %d pancakes fell off"):format(
				gear.icon,
				player.DisplayName,
				gear.name,
				dropped
			),
			"bad"
		)
	elseif victim then
		Notify:FireClient(
			victim,
			("%s %s knocked you down with the %s!"):format(gear.icon, player.DisplayName, gear.name),
			"bad"
		)
	end
	Sfx:FireAllClients("bump", victim or player)
end

-- The glow and sparks on someone who was tazed.
local function electrify(model: Model, seconds: number)
	local old = model:FindFirstChild("Zapped")
	if old then
		old:Destroy()
	end
	local h = Instance.new("Highlight")
	h.Name = "Zapped"
	h.FillColor = Color3.fromRGB(90, 190, 255)
	h.OutlineColor = Color3.fromRGB(255, 240, 110)
	h.FillTransparency = 0.55
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	local root = model:FindFirstChild("HumanoidRootPart")
	if root then
		local e = Instance.new("ParticleEmitter")
		e.Name = "ZapSparks"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 245, 140), Color3.fromRGB(120, 210, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.15, 0.35)
		e.Rate = 40
		e.Speed = NumberRange.new(4, 9)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = root
		Debris:AddItem(e, seconds)
	end
	Debris:AddItem(h, seconds)
end

function PanSwing.stun(player: Player, gear: GearSettings.GearDef)
	Sfx:FireAllClients("swing", player)
	local root = Characters.livingRoot(player)
	local target = findTarget(player, gear)
	if not root or not target then
		return
	end
	local isFreeze = gear.kind == "freeze"
	if isFreeze then
		Knockdown.freeze(target.character, gear.stun, gear.color)
	else
		Knockdown.knockOver(target.character, gear.stun, root.Position)
		electrify(target.character, gear.stun)
	end
	countHit(player, target.player)

	local toPlayer = if isFreeze then "🧊 You froze %s for %ds!" else "⚡ You tazed %s for %ds!"
	Notify:FireClient(player, toPlayer:format(Targets.nameOf(target), gear.stun), "good")
	if target.player then
		local toVictim = if isFreeze then "🧊 %s froze you solid for %ds!" else "⚡ %s tazed you! Stunned for %ds"
		Notify:FireClient(target.player, toVictim:format(player.DisplayName, gear.stun), "bad")
	end
	Sfx:FireAllClients(if isFreeze then "freeze" else "zap", target.player or player)
end

return PanSwing
