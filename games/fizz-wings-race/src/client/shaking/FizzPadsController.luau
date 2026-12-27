--!strict
-- Fizz pad stand visuals (local to each player): every pad tagged FizzPadsConfig.Tag is coloured by YOUR state:
--   green = unlocked (lifetime Wins >= pad.Wins), yellow = equipped (profile.equippedPad), red = locked.
-- The billboard over it shows the status line: "Unlocked" / "Equipped" / "Requires X wins". The server (FizzPadService) does
-- the equipping when you stand on a pad; this script only paints. Numbers/texts: shared/settings/features/FizzPadsConfig.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FizzPads = require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)

local FizzPadsController = { Priority = 64 }

local function statusLabel(plate: BasePart): TextLabel?
	local model = plate.Parent
	local anchorName = plate:GetAttribute("Info")
	local anchor = if model and type(anchorName) == "string" then model:FindFirstChild(anchorName) else nil
	local gui = anchor and anchor:FindFirstChild("Info")
	local label = gui and gui:FindFirstChild("Status")
	return if label and label:IsA("TextLabel") then label else nil
end

local function paint(plate: BasePart)
	local index = plate:GetAttribute("PadIndex")
	if type(index) ~= "number" or not FizzPads.Pads[index] then
		return
	end
	local wins = tonumber(StateController.GetValue("totalWinsEarned")) or 0
	local bought = StateController.GetValue("padsBought") -- pads bought with Robux
	local equipped = tonumber(StateController.GetValue("equippedPad")) or 1
	local colors = FizzPads.Stand.Colors
	local text, color
	if index == equipped and Formulas.PadUnlocked(wins, index, bought) then
		text, color = FizzPads.Ui.Equipped, colors.Equipped
	elseif Formulas.PadUnlocked(wins, index, bought) then
		text, color = FizzPads.Ui.Unlocked, colors.Unlocked
	else
		text = string.gsub(FizzPads.Ui.Locked, "{wins}", Format.Number(FizzPads.Pads[index].Wins))
		text = string.gsub(text, "{robux}", Format.Comma(FizzPads.Pads[index].Robux or 0))
		color = colors.Locked
	end
	plate.Color = color
	local label = statusLabel(plate)
	if label then
		label.Text = text
		label.TextColor3 = color
	end
end

local function paintAll()
	for _, plate in ipairs(CollectionService:GetTagged(FizzPads.Tag)) do
		if plate:IsA("BasePart") then
			paint(plate)
		end
	end
end

function FizzPadsController:Start()
	CollectionService:GetInstanceAddedSignal(FizzPads.Tag):Connect(function(plate)
		if plate:IsA("BasePart") then
			task.defer(paint, plate)
		end
	end)
	StateController.Observe("equippedPad", paintAll)
	StateController.Observe("totalWinsEarned", paintAll)
	StateController.Observe("padsBought", paintAll) -- Robux pads
	task.defer(paintAll)
end

return FizzPadsController
