--!strict
-- Using what is in the hand: click, tap, E, or X on a controller.
-- The cooldown here only avoids useless requests; the server keeps the real one.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local GearMath = require(Shared.logic.GearMath)

local Client = script.Parent.Parent
local SoundEffects = require(Client.audio.SoundEffects)
local PlayerStats = require(Client.ui.PlayerStats)

local Remotes = ReplicatedStorage.Remotes
local BumpRemote = Remotes.Bump :: RemoteEvent

local GearInput = {}

local player = Players.LocalPlayer

local SWING_ANIMATION = "rbxassetid://522635514"
local ARROW_CURSOR = "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png"
local SWUNG = { pan = true, tazer = true, freeze = true }

local lastUse: { [string]: number } = {}

local swingTrack: AnimationTrack? = nil
local swingTrackFor: Humanoid? = nil
local function getSwingTrack(): AnimationTrack?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	if swingTrack and swingTrackFor == humanoid then
		return swingTrack
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local anim = Instance.new("Animation")
	anim.AnimationId = SWING_ANIMATION
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if not ok then
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action
	swingTrack, swingTrackFor = track, humanoid
	return track
end

function GearInput.cooldownLeft(gear: GearSettings.GearDef): number
	local usedAt = lastUse[gear.key]
	return if usedAt then usedAt + gear.cooldown - os.clock() else 0
end

local function heldTool(): Tool?
	return player.Character and player.Character:FindFirstChildOfClass("Tool")
end

local function useHeldGear()
	local tool = heldTool()
	local key = tool and tool:GetAttribute("GearKey")
	local gear = if type(key) == "string" then GearMath.byKey(key) else nil
	if not gear or GearInput.cooldownLeft(gear) > 0 or PlayerStats.number("StunnedUntil") > os.time() then
		return
	end
	lastUse[gear.key] = os.clock()
	if not SWUNG[gear.kind] then
		BumpRemote:FireServer(gear.key)
		return
	end
	local track = getSwingTrack()
	if track then
		track:Play(0.05, 1, 1.5)
	end
	SoundEffects.play("swing")
	task.delay(0.15, function() -- the pan reaches the front of the swing
		BumpRemote:FireServer(gear.key)
	end)
end

-- Roblox changes the cursor to a circle while a tool is out; keep the normal arrow.
local function refreshCursor()
	UserInputService.MouseIcon = if heldTool() then ARROW_CURSOR else ""
end

local function watchCharacter(character: Model)
	local function onTool(child: Instance)
		if child:IsA("Tool") then
			child.Activated:Connect(useHeldGear)
			refreshCursor()
		end
	end
	character.ChildAdded:Connect(onTool)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(refreshCursor)
		end
	end)
	for _, child in ipairs(character:GetChildren()) do
		onTool(child)
	end
	refreshCursor()
end

function GearInput.init()
	if player.Character then
		watchCharacter(player.Character)
	end
	player.CharacterAdded:Connect(watchCharacter)
	ContextActionService:BindAction("Use", function(_name, state)
		-- With empty hands, E belongs to the prompts in the world (shop stalls, selling).
		if state ~= Enum.UserInputState.Begin or not heldTool() then
			return Enum.ContextActionResult.Pass
		end
		useHeldGear()
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
end

return GearInput
