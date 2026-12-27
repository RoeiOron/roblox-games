--!strict
-- All client audio. Every sound comes from Config.Sounds: a number = asset id, a string = a full
-- SoundId ("rbxasset://..."), 0 / missing = silent. One-shots play through the "SFX" SoundGroup, the
-- music loop through "Music".
--   SoundController.Play(key, options?) -> Sound?   options = { parent: Instance?, pitch: number?, volume: number?, looped: boolean? }
--                                                   nil when the key has no sound or the SFX setting is off
--   SoundController.SoundId(key) -> string?         the SoundId of a Config.Sounds key (nil = silent)
--   SoundController.Shake()                         the shake click (rate limited, tiny random pitch)
--   SoundController.Click()                         UI click (rate limited); UiKit.Press calls it for every button
-- The Music / SFX settings (SettingsController) fade the groups; the setting is also read when the saved state arrives.
-- Modules that need SettingsController load it lazily (UiKit -> SoundController -> SettingsController -> UiKit would be a cycle).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local StateController = require(script.Parent.Parent.state.StateController)

local SoundController = { Priority = 3 }

local A = Config.Audio

local sfxGroup: SoundGroup
local musicGroup: SoundGroup
local musicSound: Sound? = nil
local voices: { Sound } = {}
local lastShakeAt = -math.huge
local lastClickAt = -math.huge
local settingsModule: any = nil
local lastBottleCount = -1

-- Helpers
local function settingOn(key: string): boolean
	if not settingsModule then
		local ok, module = pcall(require, script.Parent.SettingsController)
		if not ok then
			return Config.DefaultSettings[key] == true
		end
		settingsModule = module
	end
	return settingsModule.Get(key)
end

function SoundController.SoundId(key: string): string?
	local value = Config.Sounds[key]
	if type(value) == "number" and value > 0 then
		return "rbxassetid://" .. tostring(value)
	elseif type(value) == "string" and value ~= "" then
		return value
	end
	return nil
end

local function forget(sound: Sound)
	local index = table.find(voices, sound)
	if index then
		table.remove(voices, index)
	end
end

-- One-shots and loops
function SoundController.Play(
	key: string,
	options: { parent: Instance?, pitch: number?, volume: number?, looped: boolean? }?
): Sound?
	local id = SoundController.SoundId(key)
	if not id or not settingOn("sfx") then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = id
	sound.SoundGroup = sfxGroup
	sound.Volume = (A.KeyVolumes[key] or 1) * ((options and options.volume) or 1)
	sound.PlaybackSpeed = (options and options.pitch) or 1
	local looped = options ~= nil and options.looped == true
	sound.Looped = looped
	sound.Parent = (options and options.parent) or SoundService

	table.insert(voices, sound)
	if #voices > A.VoicesMax then
		local oldest = table.remove(voices, 1)
		if oldest and oldest.Looped == false then
			oldest:Destroy()
		end
	end
	sound.Destroying:Once(function()
		forget(sound)
	end)

	sound:Play()
	local cut = A.CutSeconds and A.CutSeconds[key]
	if cut and not looped then
		-- only the first `cut` seconds of this sound (Config.Audio.CutSeconds), faded out
		task.delay(cut, function()
			if sound.Parent then
				game:GetService("TweenService"):Create(sound, TweenInfo.new(A.CutFade or 0.08), { Volume = 0 }):Play()
				task.delay(A.CutFade or 0.08, function()
					sound:Destroy()
				end)
			end
		end)
	end
	if not looped then
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		Debris:AddItem(sound, A.FallbackLifetime) -- a sound that never loads never ends
	end
	return sound
end

function SoundController.Shake()
	local now = os.clock()
	if now - lastShakeAt < A.ShakeMinGap then
		return
	end
	lastShakeAt = now
	SoundController.Play("Shake", { pitch = 1 + (math.random() * 2 - 1) * A.ShakePitchJitter })
end

function SoundController.Click()
	local now = os.clock()
	if now - lastClickAt < A.ClickMinGap then
		return
	end
	lastClickAt = now
	-- the cork pop, pitched way up and a little different every time
	SoundController.Play("Click", { pitch = 1 + math.random() * 0.06 }) -- a clean UI click, nearly unpitched
end

-- Groups, music and settings
local function applyGroups()
	sfxGroup.Volume = if settingOn("sfx") then A.SfxVolume else 0
	local music = musicSound
	local wanted = settingOn("music") and StateController.IsLoaded() -- the saved choice is known after the first state
	if music then
		if wanted and not music.IsPlaying then
			music:Play()
		end
		local tween = TweenService:Create(
			musicGroup,
			TweenInfo.new(A.MusicFadeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Volume = if wanted then A.MusicVolume else 0 }
		)
		tween:Play()
		if not wanted then
			tween.Completed:Once(function()
				if music.Parent and not settingOn("music") then
					music:Pause() -- stops streaming while the music is off
				end
			end)
		end
	else
		musicGroup.Volume = if wanted then A.MusicVolume else 0
	end
end

local function ownedBottles(state: any): number
	local count = 0
	if type(state.bottles) == "table" then
		for _ in pairs(state.bottles) do
			count += 1
		end
	end
	return count
end

function SoundController:Init()
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "SFX"
	sfxGroup.Volume = A.SfxVolume
	sfxGroup.Parent = SoundService
	musicGroup = Instance.new("SoundGroup")
	musicGroup.Name = "Music"
	musicGroup.Volume = 0
	musicGroup.Parent = SoundService
end

function SoundController:Start()
	local musicId = SoundController.SoundId("Music")
	if musicId then
		local music = Instance.new("Sound")
		music.Name = "MusicLoop"
		music.SoundId = musicId
		music.Looped = true
		local list = A.MusicPlaylist
		if type(list) == "table" and #list > 1 then -- a playlist: one track after the other, then round again
			music.Looped = false
			local index = 1
			music.SoundId = "rbxassetid://" .. tostring(list[1])
			music.Ended:Connect(function()
				index = index % #list + 1
				music.SoundId = "rbxassetid://" .. tostring(list[index])
				music:Play()
			end)
		end
		music.Volume = (A.KeyVolumes.Music or 1)
		music.SoundGroup = musicGroup
		music.Parent = SoundService
		musicSound = music
	end
	applyGroups()

	local settings = require(script.Parent.Parent.ui.SettingsController)
	settings.Changed:Connect(function(key)
		if key == "music" or key == "sfx" then
			applyGroups()
		end
	end)
	StateController.Changed:Connect(function(changed, state, isSnapshot)
		if changed.settings or isSnapshot then
			applyGroups() -- the saved choice arrived (or the server confirmed one)
		end
		if changed.bottles then
			local count = ownedBottles(state)
			if not isSnapshot and lastBottleCount >= 0 and count > lastBottleCount then
				SoundController.Play("Purchase") -- a bottle was bought
			end
			lastBottleCount = count
		end
	end)
end

return SoundController
