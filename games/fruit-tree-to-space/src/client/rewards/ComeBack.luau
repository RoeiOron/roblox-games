--!strict
--[[
	reasons to come back.
	  • FAVORITE: right after your FIRST Evolve (the happiest moment of the first visit, after the
	    "NEW TREE!" reveal and the Evolve chest) Roblox's own "Favorite this experience?" prompt shows
	    once (hint FavPrompt). Favorites put the game on the player's Home page.
	  • WELCOME BACK: the server sets attribute WelcomeBackCash (HelperService: what your pets earned
	    offline); a banner under the top bar shows it with a "Go get it" button -> arrows to your crate.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local AvatarEditorService = game:GetService("AvatarEditorService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local function attr(name: string, default: any): any
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end
local function seen(hint: string): boolean
	return string.find("," .. attr("SeenHints", "") .. ",", "," .. hint .. ",", 1, true) ~= nil
end

-- favorite prompt after the first Evolve
local FAV_DELAY = 16 -- seconds: after the NEW TREE! reveal (EvolveReveal) and the Evolve chest (6 s)
local lastTier = attr("TreeTier", 0)
local asked = false
player:GetAttributeChangedSignal("TreeTier"):Connect(function()
	local now = attr("TreeTier", 0)
	if now == 2 and lastTier == 1 and not asked and not seen("FavPrompt") and attr("Replants", 0) == 0 then
		asked = true
		task.delay(FAV_DELAY, function()
			local hs = remotes:FindFirstChild("HintSeen")
			if hs then
				hs:FireServer("FavPrompt")
			end
			pcall(function()
				AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
			end)
		end)
	end
	lastTier = now
end)

-- welcome back banner
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeComeBack"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local banner = UIKit.frame(gui, rgb(255, 190, 60), UDim2.fromOffset(560, 96), UDim2.new(0.5, 0, 0, 206), 5) -- under the tutorial goal line (y 158)
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Visible = false
UIKit.corner(banner, 16)
UIKit.stroke(banner, UIKit.INK, 4)
UIKit.gradient(banner, Color3.new(1, 1, 1), rgb(200, 200, 200))
local scale = Instance.new("UIScale")
scale.Parent = banner
local title =
	UIKit.label(banner, "🐾 Welcome back!", UDim2.new(1, -200, 0, 40), UDim2.fromOffset(14, 8), 32, 6, nil, 3)
title.TextXAlignment = Enum.TextXAlignment.Left
local line = UIKit.label(banner, "", UDim2.new(1, -200, 0, 34), UDim2.fromOffset(14, 52), 22, 6, nil, 2.5)
line.TextXAlignment = Enum.TextXAlignment.Left
local go = UIKit.button(
	banner,
	rgb(60, 200, 80),
	UDim2.fromOffset(170, 64),
	UDim2.new(1, -182, 0, 16),
	6,
	"📦 Go get it!",
	26
)
local close = UIKit.button(banner, rgb(230, 55, 60), UDim2.fromOffset(34, 34), UDim2.new(1, -20, 0, -14), 7, "✖", 18)

local shownAt = 0
local function hide()
	banner.Visible = false
end
close.Activated:Connect(hide)

local function cratePos(): Vector3?
	local index = attr("PlotIndex", nil)
	local plots = workspace:FindFirstChild("SkyTreePlots")
	local plot = index and plots and plots:FindFirstChild("Plot" .. index)
	local crate = plot and plot:FindFirstChild("HelperCrate")
	return crate and crate.Position or nil
end

go.Activated:Connect(function()
	local pos = cratePos()
	local guideTo = ClientEvents.find("GuideTo")
	if pos and guideTo then
		guideTo:Fire(pos, "📦 Collect your pets' cash!", 40)
	end
	hide()
end)

local function show(amount: number)
	if amount <= 0 then
		return
	end
	line.Text = "Your pets earned $" .. Config.Abbrev(amount) .. " while you were away!"
	banner.Visible = true
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local stamp = os.clock()
	shownAt = stamp
	task.delay(14, function()
		if shownAt == stamp then
			hide()
		end
	end)
end

player:GetAttributeChangedSignal("WelcomeBackCash"):Connect(function()
	show(attr("WelcomeBackCash", 0))
end)
if attr("WelcomeBackCash", 0) > 0 then
	show(attr("WelcomeBackCash", 0))
end

return nil
