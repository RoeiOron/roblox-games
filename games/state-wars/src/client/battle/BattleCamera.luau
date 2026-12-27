--!strict
-- Fits the whole level on any screen size.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local camera = workspace.CurrentCamera

local Screen = require(script.Parent.Parent.ui.Screen)
local MenuFrame = require(script.Parent.Parent.menu.MenuFrame)
local WorldMap = require(script.Parent.Parent.map.WorldMap)
local BattleState = require(script.Parent.BattleState)

local BattleCamera = {}

function BattleCamera.fitBattleCamera()
	if BattleState.current then
		local b = BattleState.current.bounds
		if b then
			WorldMap.fitCameraTo(b[2] - b[1], b[4] - b[3], Config.MapY, 130, 130, (b[1] + b[2]) / 2, (b[3] + b[4]) / 2)
		else
			WorldMap.fitCameraTo(BattleState.current.map.w, BattleState.current.map.h, Config.MapY, 70, 110)
		end
	end
end
do -- after a resize/rotation the GUI (safe area, UI scale) settles a frame later, so refit then too
	local function refitCamera()
		if BattleState.current then
			BattleCamera.fitBattleCamera()
		elseif MenuFrame.menu.Visible then
			WorldMap.showOverviewCamera()
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		refitCamera()
		task.defer(refitCamera)
	end)
	Screen.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(refitCamera)
	end)
end

return BattleCamera
