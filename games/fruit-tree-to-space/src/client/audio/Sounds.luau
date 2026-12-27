--!strict
--[[
	MUSIC, SOUND EFFECTS and the / buttons.

	• MUSIC per layer (Config.Audio.Music): Earth / Sky / Space tracks that crossfade as your
	  camera climbs (the same heights as the sky colours in Atmosphere).
	• EFFECTS (Config.Audio.Sfx) for what players do: pick fruit, sell, buy, grow, evolve,
	  replant, hatch, gifts, button clicks, "not enough cash".
	  They react to YOUR data attributes changing (FruitCount, Coins, TreeLevel...), so no other
	  script has to know about sounds. Other scripts can still ask for one:
	  PlayerScripts.PlaySfx:Fire("Hatch").
	• Music / effects on-off: Menu > Settings. The server saves it (remote SetSound -> attributes
	MusicOff / SfxOff), so it stays off next time. musicOn / sfxOn read them here.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local A = Config.Audio

local player = Players.LocalPlayer

local function musicOn(): boolean
	return player:GetAttribute("MusicOff") ~= 1
end
local function sfxOn(): boolean
	return player:GetAttribute("SfxOff") ~= 1
end

-- EFFECTS
local folder = Instance.new("Folder")
folder.Name = "SkyTreeSfx"
folder.Parent = SoundService
local templates: { [string]: Sound } = {}
for name, s in A.Sfx do
	local snd = Instance.new("Sound")
	snd.Name = name
	snd.SoundId = s.Id
	snd.Volume = s.Volume or 0.5
	snd.PlaybackSpeed = s.Speed or 1
	snd.Parent = folder
	templates[name] = snd
end

local lastPlayed: { [string]: number } = {}
local function play(name: string)
	local t = templates[name]
	if not t or not sfxOn() then
		return
	end
	local now = os.clock()
	if lastPlayed[name] and now - lastPlayed[name] < 0.06 then
		return -- the same sound twice in one frame: once is enough
	end
	lastPlayed[name] = now
	if name == "Click" then
		SoundService:PlayLocalSound(t) -- tiny + frequent: no copies
		return
	end
	local s = t:Clone() -- copies, so quick repeats (picking fruit) can overlap
	s.Parent = folder
	s.Ended:Once(function()
		s:Destroy()
	end)
	s:Play()
	task.delay(12, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

-- other scripts: PlayerScripts.PlaySfx:Fire("Hatch")
local playSfx = Instance.new("BindableEvent")
playSfx.Name = "PlaySfx"
playSfx.Parent = ClientEvents.folder
playSfx.Event:Connect(play)

-- What changed in your data -> which sound. The bigger moment wins (Evolve over Buy...).
local last = {}
for _, k in
	{
		"FruitCount",
		"Coins",
		"TreeLevel",
		"TreeTier",
		"Replants",
		"Helpers",
		"MysteryOpened",
		"PlaytimeClaimed",
		"StreakDay",
		"Codes",
		"ClimbLevel",
		"BagCapacity",
		"OwnedStyles",
		"Decor",
	}
do
	last[k] = player:GetAttribute(k)
end
local bigUntil = 0 -- after a big sound, small ones (Buy/Sell) stay quiet for a moment
local function big(name: string)
	bigUntil = os.clock() + 0.6
	play(name)
end
local function changed(k: string): (any, any)
	local old, new = last[k], player:GetAttribute(k)
	last[k] = new
	return old, new
end
local function count(list: string?): number
	local n = 0
	for _, c in string.gmatch(list or "", "[%w_]+:(%d+)") do
		n += tonumber(c) or 0
	end
	return n
end

player:GetAttributeChangedSignal("Replants"):Connect(function()
	local old, new = changed("Replants")
	if (new or 0) > (old or 0) then
		big("Replant")
	end
end)
player:GetAttributeChangedSignal("TreeTier"):Connect(function()
	local old, new = changed("TreeTier")
	if (new or 0) > (old or 0) and (old or 0) >= 1 then
		big("Evolve")
	elseif (new or 0) == 1 and (old or 0) == 0 then
		big("Grow") -- your first tree
	end
end)
player:GetAttributeChangedSignal("TreeLevel"):Connect(function()
	local old, new = changed("TreeLevel")
	if (new or 0) > (old or 0) then
		task.defer(function()
			if os.clock() > bigUntil then
				big("Grow")
			end
		end)
	end
end)
player:GetAttributeChangedSignal("FruitCount"):Connect(function()
	local old, new = changed("FruitCount")
	old, new = old or 0, new or 0
	if new > old then
		play("Pick")
	elseif new == 0 and old > 0 then
		task.defer(function()
			if os.clock() > bigUntil then
				play("Sell")
			end
		end)
	end
end)
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local old, new = changed("Coins")
	if (new or 0) < (old or 0) then
		-- spent money: wait a moment, Grow / Evolve / Replant play their own sound
		task.delay(0.05, function()
			if os.clock() > bigUntil then
				play("Buy")
			end
		end)
	end
end)
player:GetAttributeChangedSignal("Helpers"):Connect(function()
	local old, new = changed("Helpers")
	if count(new) > count(old) then
		big("Hatch")
	end
end)
player:GetAttributeChangedSignal("MysteryOpened"):Connect(function()
	local old, new = changed("MysteryOpened")
	if (new or 0) > (old or 0) then
		big("Hatch")
	end
end)
for _, k in { "PlaytimeClaimed", "StreakDay", "Codes" } do
	player:GetAttributeChangedSignal(k):Connect(function()
		local old, new = changed(k)
		if #tostring(new or "") > #tostring(old or "") or (type(new) == "number" and new > (old or 0)) then
			big("Reward")
		end
	end)
end
-- "Need $X more!" from the server -> a low "nope"
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text)
	if typeof(text) == "string" and text:find("Need $", 1, true) then
		play("Nope")
	end
end)

-- a soft click on every button in our menus
local playerGui = player:WaitForChild("PlayerGui")
local function hookButton(b: Instance)
	if b:IsA("GuiButton") then
		b.Activated:Connect(function()
			play("Click")
		end)
	end
end
for _, d in playerGui:GetDescendants() do
	hookButton(d)
end
playerGui.DescendantAdded:Connect(hookButton)

-- MUSIC: one track per layer, crossfading by camera height
local tracks: { [string]: Sound } = {}
for name, id in A.Music do
	local s = Instance.new("Sound")
	s.Name = "Music_" .. name
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.Parent = SoundService
	tracks[name] = s
end
local current: string? = nil
local fades: { [Sound]: Tween } = {}
local function fadeTo(s: Sound, volume: number, after: (() -> ())?)
	if fades[s] then
		fades[s]:Cancel()
	end
	local tw = TweenService:Create(s, TweenInfo.new(A.Fade, Enum.EasingStyle.Sine), { Volume = volume })
	fades[s] = tw
	tw.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and after then
			after()
		end
	end)
	tw:Play()
end
local function zone(y: number): string
	if y >= A.SpaceFrom then
		return "Space"
	elseif y >= A.SkyFrom then
		return "Sky"
	end
	return "Earth"
end
local function setTrack(name: string?)
	if name == current then
		return
	end
	local old = current and tracks[current]
	current = name
	if old then
		fadeTo(old, 0, function()
			if old ~= (current and tracks[current]) then
				old:Pause() -- keeps its place for when you come back
			end
		end)
	end
	local new = name and tracks[name]
	if new then
		if not new.IsPlaying then
			new:Resume()
			if not new.IsPlaying then
				new:Play()
			end
		end
		fadeTo(new, A.MusicVolume)
	end
end
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	setTrack(musicOn() and zone(camera.CFrame.Position.Y) or nil)
end)

-- (the / on-off switches live in Menu > Settings now: Menu)

return nil
