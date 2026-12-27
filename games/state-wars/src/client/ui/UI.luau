--!strict
-- Values and pages that several screens share.

local GuiService = game:GetService("GuiService")

local UI: any = { scale = 1, refW = 1100, refH = 720, maxScale = 1, portrait = false }
UI.Art = require(script.Parent.Art)
UI.Squad = require(script.Parent.Parent.menu.SquadPage)
UI.Shop = require(script.Parent.Parent.menu.ShopPage)
UI.Stats = require(script.Parent.Parent.menu.StatsPage)
UI.Tut = require(script.Parent.Parent.tutorial.Tutorial) -- first-time guide
UI.Wheel = require(script.Parent.Parent.menu.DailyRewardAndWheel) -- daily reward + lucky wheel
if GuiService:IsTenFootInterface() then -- console on a TV: everything a bit bigger for couch distance
	UI.refW, UI.refH, UI.maxScale = 960, 620, 1.3
end

return UI
