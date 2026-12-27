--!strict
-- Every sound effect, and the ones the server asks for.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local CameraShake = require(Client.effects.CameraShake)

local Remotes = ReplicatedStorage.Remotes
local Sfx = Remotes.Sfx :: RemoteEvent

local SoundEffects = {}

local player = Players.LocalPlayer
local HEARING_RANGE = 40

local SOUNDS: { [string]: { id: number, volume: number, looped: boolean? } } = {
	pickup = { id = 140323850218372, volume = 0.35 },
	grab = { id = 140323850218372, volume = 0.6 },
	bank = { id = 135483737426662, volume = 0.6 },
	buy = { id = 135483737426662, volume = 0.6 },
	trap = { id = 135483737426662, volume = 0.6 },
	dash = { id = 138890894929151, volume = 0.5 },
	robbed = { id = 9120903990, volume = 0.6 },
	lock = { id = 127004816100960, volume = 0.6 },
	discover = { id = 112485797063762, volume = 0.6 },
	rebirth = { id = 112485797063762, volume = 0.6 },
	restock = { id = 112485797063762, volume = 0.6 },
	swing = { id = 9120972321, volume = 0.6 },
	slap = { id = 9116650982, volume = 0.9 },
	zap = { id = 9114238479, volume = 0.9 },
	panhit = { id = 116309305821243, volume = 1 },
	impact = { id = 82235785832022, volume = 1 },
	burn = { id = 82235785832022, volume = 0.6 },
	sizzle = { id = 6377822658, volume = 0.7, looped = true },
}

local sounds: { [string]: Sound } = {}
local pickupPitch = 1

-- Each pickup in a row sounds a little higher, so a growing stack feels like progress.
local function raisePitch(sound: Sound)
	pickupPitch = math.min(1.6, pickupPitch + 0.04)
	sound.PlaybackSpeed = pickupPitch
	task.delay(1.2, function()
		pickupPitch = math.max(1, pickupPitch - 0.04)
	end)
end

function SoundEffects.play(name: string)
	local sound = sounds[name]
	if not sound then
		return
	end
	if name == "pickup" then
		raisePitch(sound)
	end
	sound:Play()
end

-- The frying sound while standing on a griddle. 0 turns it off.
function SoundEffects.setSizzle(heat: number)
	local sizzle = sounds.sizzle
	if heat <= 0 then
		if sizzle.Playing then
			sizzle:Stop()
		end
		return
	end
	sizzle.Volume = 0.4 + heat * 0.6
	if not sizzle.Playing then
		sizzle:Play()
	end
end

local function playVaried(name: string, lowest: number, spread: number)
	sounds[name].PlaybackSpeed = lowest + math.random() * spread
	sounds[name]:Play()
end

-- A hit is three sounds: the clang of the pan, a thud under it and a slap just after.
local function playHit(name: string)
	playVaried("panhit", 0.9, 0.25)
	playVaried("impact", 0.85, 0.2)
	if name == "bump" then
		task.delay(0.05, SoundEffects.play, "slap")
	elseif name == "zap" then
		SoundEffects.play("zap")
	end
end

local function isTooFar(who: Player): boolean
	local mine, theirs = Characters.root(player), Characters.root(who)
	return not mine or not theirs or (mine.Position - theirs.Position).Magnitude > HEARING_RANGE
end

-- `who` is the player it happened to; nil means everyone should hear it.
local function onServerSound(name: string, who: Player?)
	local isMe = who == player
	if who and not isMe and isTooFar(who) then
		return
	end
	if name == "bump" or name == "zap" or name == "freeze" then
		CameraShake.shake(if isMe then 1.2 else 0.5, 0.45)
		playHit(name)
		return
	elseif name == "robbed" or name == "burn" then
		CameraShake.shake(if isMe then 0.8 else 0.25, 0.4)
	end
	SoundEffects.play(name)
end

function SoundEffects.init()
	for name, def in pairs(SOUNDS) do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = "rbxassetid://" .. def.id
		sound.Volume = def.volume
		sound.Looped = def.looped == true
		sound.Parent = SoundService
		sounds[name] = sound
	end
	Sfx.OnClientEvent:Connect(onServerSound)
end

return SoundEffects
