--!strict
-- Colours, font and texture of every window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local WorldSettings = require(Shared.settings.World)

local Theme = {}

Theme.FONT = InterfaceSettings.FONT_UI
Theme.STUDS = "rbxassetid://" .. WorldSettings.STUD_TEXTURE

Theme.CREAM = Color3.fromRGB(255, 248, 236)
Theme.PANEL = Color3.fromRGB(246, 232, 210)
Theme.BUTTER = Color3.fromRGB(255, 205, 70)
Theme.SYRUP = Color3.fromRGB(150, 82, 32)
Theme.BROWN = Color3.fromRGB(78, 48, 30)
Theme.MUTED = Color3.fromRGB(115, 85, 65)
Theme.BORDER = Color3.fromRGB(150, 95, 45)
Theme.DARK_BORDER = Color3.fromRGB(70, 40, 15)

Theme.GOOD = Color3.fromRGB(86, 170, 96)
Theme.BAD = Color3.fromRGB(205, 85, 75)

Theme.ROBUX = Color3.fromRGB(80, 190, 110)
Theme.BUY = Color3.fromRGB(40, 110, 50)
Theme.BUY_BORDER = Color3.fromRGB(20, 60, 25)
Theme.DISABLED = Color3.fromRGB(120, 120, 110)

return Theme
