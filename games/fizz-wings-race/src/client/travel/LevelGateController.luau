--!strict
-- Rebirth gates on the Portal Line (Shared.GateConfig): a red see-through wall while the player lacks the rebirths, light gray and
-- walk-through (collision off, on this client only) once they have them. The server also checks the rebirths when a level starts.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local G: any = require(ReplicatedStorage.Shared.settings.features.GateConfig)
local StateController = require(script.Parent.Parent.state.StateController)

local LevelGateController = { Priority = 98 }

local function apply(wall: BasePart)
	local required = tonumber(wall:GetAttribute("Required")) or 0
	local rebirths = tonumber(StateController.GetValue("rebirths")) or 0
	local open = rebirths >= required
	local look = if open then G.Open else G.Closed
	wall.Color = look.Color
	wall.Transparency = look.Transparency
	wall.CanCollide = not open
	local text = if open then G.Ui.Open else (string.gsub(G.Ui.Closed, "{n}", tostring(required)))
	for _, gui in ipairs(wall:GetChildren()) do
		local label = gui:FindFirstChild("Label")
		if label and label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

local function refreshAll()
	for _, wall in ipairs(CollectionService:GetTagged(G.Tag)) do
		if wall:IsA("BasePart") then
			apply(wall)
		end
	end
end

function LevelGateController:Init() end

function LevelGateController:Start()
	task.spawn(function()
		StateController.WaitForLoad()
		refreshAll()
		StateController.Observe("rebirths", refreshAll)
		CollectionService:GetInstanceAddedSignal(G.Tag):Connect(function(wall)
			if wall:IsA("BasePart") then
				apply(wall)
			end
		end)
	end)
end

return LevelGateController
