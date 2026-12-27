--!strict
-- Converts a label designed in pixels to a size in studs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)

local WorldSigns = {}

function WorldSigns.size(w: number, h: number): UDim2
	return UDim2.fromScale(w / InterfaceSettings.SIGN_PX_PER_STUD, h / InterfaceSettings.SIGN_PX_PER_STUD)
end

return WorldSigns
