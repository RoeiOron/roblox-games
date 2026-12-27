--!strict
-- Music: the radio. Background music for each mode (Config.Music: Lobby = space ambient, Game = chill store music).
--   /  mute (top centre)
--        opens the radio: station 1 "Shuffle Mix" (default) plays every track shuffled with a soft fade between
--           songs; the rest are single songs that loop. Shows what's playing.
--   ⏭      next song (Shuffle Mix) / restart (single song)
-- Mute and the chosen station last while you're in this server.
-- The in-world radio prop (Decorations II) is turned down on this client while the music plays, so they never clash.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local Mode = require(ReplicatedStorage.Shared.logic.Mode)
local UI = require(script.Parent.Parent.ui.UI)

type Track = { id: number, name: string }

local player = Players.LocalPlayer
local mode = Mode.get()
local set = if mode == "Lobby" then Config.Music.Lobby else Config.Music.Game
local tracks: { Track } = set and set.tracks or {}
if #tracks == 0 then
	return nil
end
local VOLUME: number = set.volume or 0.25
local FADE: number = Config.MusicFade or 1.5

local muted = player:GetAttribute("MusicMuted") == true
local station = 0 -- 0 = Shuffle Mix, k = single song k
local order: { number } = {} -- shuffled play order for the mix
local pos = 0
local current: Sound? = nil
local gen = 0 -- bumps on every song change, so stale "Ended" handlers do nothing
local onSong: (string) -> () = function() end

local function shuffle()
	order = {}
	for i = 1, #tracks do
		order[i] = i
	end
	for i = #order, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
	pos = 0
end

local function fadeOut(s: Sound)
	local tw = TweenService:Create(s, TweenInfo.new(FADE), { Volume = 0 })
	tw.Completed:Once(function()
		s:Destroy()
	end)
	tw:Play()
end

local playNext: () -> ()

local function play(k: number, loop: boolean)
	gen += 1
	local my = gen
	local old = current
	if old then
		fadeOut(old)
	end
	local t = tracks[k]
	local s = Instance.new("Sound")
	s.Name = "BackgroundMusic"
	s.SoundId = "rbxassetid://" .. t.id
	s.Looped = loop
	s.Volume = 0
	s.Parent = SoundService
	s:Play()
	current = s
	TweenService:Create(s, TweenInfo.new(FADE), { Volume = if muted then 0 else VOLUME }):Play()
	s.Ended:Once(function()
		if my == gen and not loop then
			playNext()
		end
	end)
	onSong(t.name)
end

playNext = function()
	if station == 0 then
		pos += 1
		if pos > #order then
			local last = order[#order]
			shuffle()
			-- never the same song twice in a row across a reshuffle
			if #order > 1 and order[1] == last then
				order[1], order[2] = order[2], order[1]
			end
			pos = 1
		end
		play(order[pos], false)
	else
		play(station, true)
	end
end

local function setStation(k: number)
	station = k
	if k == 0 then
		shuffle()
	end
	playNext()
end

local function applyMute()
	local s = current
	if s then
		TweenService:Create(s, TweenInfo.new(0.6), { Volume = if muted then 0 else VOLUME }):Play()
	end
end

-- the station's radio prop plays its own song; keep it quiet on this client while our music is on
local function quietRadios()
	for _, d in Workspace:GetDescendants() do
		if d:IsA("Sound") and d.Name == "RadioMusic" then
			d.Volume = if muted then 0.3 else 0
		end
	end
end
if mode == "Game" then
	task.spawn(function()
		while true do
			quietRadios()
			task.wait(5)
		end
	end)
end

-- buttons:   ⏭ in a row at the top centre (clear of the HUD corners and Roblox's top bar buttons)
-- they sit IN Roblox's top bar row (GuiService.TopbarInset), so on phones they don't hang down into the screen
local gui = UI.make(
	"ScreenGui",
	{ Name = "MusicToggle", ResetOnSpawn = false, DisplayOrder = 2, IgnoreGuiInset = true },
	player:WaitForChild("PlayerGui")
)
local bar = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 30),
		Size = UDim2.fromOffset(150, 44),
		BackgroundTransparency = 1,
	},
	gui
)
UI.make(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	bar
)
local function roundBtn(text: string, order: number): TextButton
	local b = UI.make("TextButton", {
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = UI.PANEL,
		BackgroundTransparency = 0.35,
		Text = text,
		TextScaled = true,
		FontFace = UI.FACE,
		TextColor3 = UI.WHITE,
		AutoButtonColor = true,
		LayoutOrder = order,
	}, bar)
	UI.corner(b, 0.5)
	return b
end
local muteBtn = roundBtn(if muted then "🔇" else "🔊", 1)
local radioBtn = roundBtn("📻", 2)
local skipBtn = roundBtn("⏭", 3)

-- the radio panel (drops down under the buttons)
local panel = UI.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 64),
	Size = UDim2.fromOffset(280, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = UI.PANEL,
	BackgroundTransparency = 0.1,
	Visible = false,
}, gui)
UI.corner(panel, 0.06)
UI.make("UIStroke", { Thickness = 2, Color = UI.ALIEN, Transparency = 0.2 }, panel)
UI.make(
	"UIPadding",
	{
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	},
	panel
)
UI.make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
local nowPlaying = UI.make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	FontFace = UI.FACE,
	TextSize = 16,
	TextColor3 = UI.ALIEN,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Text = "",
	LayoutOrder = 0,
}, panel)

local rows: { [number]: TextButton } = {}
local function highlight()
	for k, b in rows do
		local on = k == station
		b.BackgroundColor3 = if on then Color3.fromRGB(60, 140, 80) else Color3.fromRGB(44, 48, 58)
	end
end
local function row(k: number, text: string)
	local b = UI.make("TextButton", {
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = Color3.fromRGB(44, 48, 58),
		FontFace = UI.FACE,
		TextSize = 17,
		TextColor3 = UI.WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "  " .. text,
		AutoButtonColor = true,
		LayoutOrder = k + 1,
	}, panel)
	UI.corner(b, 0.2)
	b.Activated:Connect(function()
		setStation(k)
		highlight()
	end)
	rows[k] = b
end
row(0, "🔀  Shuffle Mix")
for k, t in tracks do
	row(k, "🎵  " .. t.name)
end

onSong = function(name: string)
	nowPlaying.Text = "▶ " .. name
end

muteBtn.Activated:Connect(function()
	muted = not muted
	player:SetAttribute("MusicMuted", muted)
	muteBtn.Text = if muted then "🔇" else "🔊"
	applyMute()
	if mode == "Game" then
		quietRadios()
	end
end)
radioBtn.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
skipBtn.Activated:Connect(function()
	playNext()
end)

setStation(0)
highlight()

-- keep the radio row centred in the top bar (and its panel just under it)
do
	local GuiService = game:GetService("GuiService")
	local function place()
		local inset = GuiService.TopbarInset
		local h = math.max(inset.Height, 44)
		local y = inset.Min.Y + h / 2
		bar.Position = UDim2.new(0.5, 0, 0, y)
		local size = math.clamp(inset.Height - 8, 34, 44)
		for _, b in bar:GetChildren() do
			if b:IsA("TextButton") then
				b.Size = UDim2.fromOffset(size, size)
			end
		end
		panel.Position = UDim2.new(0.5, 0, 0, inset.Min.Y + h + 6)
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	place()
end

return nil
