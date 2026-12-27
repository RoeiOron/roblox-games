--!strict
-- The arrow's temporary goal, and which hints the player has already seen.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local hintSeen = remotes:WaitForChild("HintSeen")
local player = Players.LocalPlayer

local GuideState: any = {}

GuideState.HALF = Config.PlotSize / 2

-- On-demand goal (see header). Cleared when the time runs out or you arrive.
local guideTo = ClientEvents.get("GuideTo")

GuideState.tempGoal = nil :: { pos: Vector3, text: string, untilT: number }?
guideTo.Event:Connect(function(pos: Vector3, text: string, seconds: number?)
	if typeof(pos) == "Vector3" then
		GuideState.tempGoal = { pos = pos, text = tostring(text or ""), untilT = os.clock() + (seconds or 20) }
	end
end)

function GuideState.attr(name: string): any
	return player:GetAttribute(name)
end

local function seen(hint: string): boolean
	for entry in string.gmatch(GuideState.attr("SeenHints") or "", "[^,]+") do
		if entry == hint then
			return true
		end
	end
	return false
end

local localSeen = {} -- so we don't spam the remote before the attribute updates
function GuideState.markSeen(hint: string)
	if not localSeen[hint] and not seen(hint) then
		localSeen[hint] = true
		hintSeen:FireServer(hint)
	end
end
function GuideState.isSeen(hint: string): boolean
	return localSeen[hint] or seen(hint)
end

return GuideState
