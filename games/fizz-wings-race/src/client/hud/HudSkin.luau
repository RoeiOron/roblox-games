--!strict
-- Dresses the buttons and bars that were placed in Studio.

local Players = game:GetService("Players")

local GridButtons = require(script.Parent.skin.GridButtons)
local Packs = require(script.Parent.skin.Packs)
local RightColumn = require(script.Parent.skin.RightColumn)
local FontLook = require(script.Parent.skin.FontLook)
local LevelBar = require(script.Parent.skin.LevelBar)

require(script.Parent.skin.SkinBasics)
require(script.Parent.skin.OfferButton)
require(script.Parent.skin.CornerButtons)

local HudSkin = { Priority = 120 }

function HudSkin:Init() end

function HudSkin:Start()
	if FontLook.FONT_LOOK.Enabled then
		FontLook.watchFonts(Players.LocalPlayer:WaitForChild("PlayerGui"))
		if FontLook.FONT_LOOK.World then
			task.spawn(FontLook.watchFonts, workspace)
		end
	end
	local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root")
	local ok, err = pcall(GridButtons.skinLeft, root:WaitForChild("Left") :: Frame)
	if not ok then
		warn("[HudSkin] left: " .. tostring(err))
	end
	ok, err = pcall(RightColumn.skinRight, root:WaitForChild("Right") :: Frame)
	if not ok then
		warn("[HudSkin] right: " .. tostring(err))
	end
	ok, err = pcall(Packs.skinSettings, root)
	if not ok then
		warn("[HudSkin] settings: " .. tostring(err))
	end
	ok, err = pcall(Packs.skinPacks, root)
	if not ok then
		warn("[HudSkin] packs: " .. tostring(err))
	end
	ok, err = pcall(LevelBar.skinLevelBar, root)
	if not ok then
		warn("[HudSkin] level bar: " .. tostring(err))
	end
end

return HudSkin
