--!strict
--[[
	heights in YOUR units on world text.

	The server writes labels everyone shares (the label above each tree, the Tallest Trees
	board). It can't know each viewer's units, so it tags them "HeightText" and stores:
	    Prefix, HeightStuds, Suffix   (attributes)
	Here we rebuild the text locally: Prefix .. Config.FormatHeight(studs, imperial) .. Suffix.
	A local Text change only affects THIS player's screen (it isn't sent to anyone).
	(HUD heights are formatted directly in the HUD.)
	Fruit pickup prompts ("Candy Puff · 2.43 kg") get the same treatment: kg -> lb.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local TAG = "HeightText"

local function format(label: Instance)
	if not label:IsA("TextLabel") then
		return
	end
	local studs = label:GetAttribute("HeightStuds")
	if typeof(studs) ~= "number" then
		return
	end
	label.Text = (label:GetAttribute("Prefix") or "")
		.. Config.FormatHeight(studs, player:GetAttribute("Imperial") == true)
		.. (label:GetAttribute("Suffix") or "")
end

local function formatAll()
	for _, label in CollectionService:GetTagged(TAG) do
		format(label)
	end
end

-- fruit prompts: rewrite the weight when the prompt pops up (a local change only)
ProximityPromptService.PromptShown:Connect(function(prompt)
	local fruit = prompt.Parent
	local kg = fruit and fruit:GetAttribute("Kg")
	if typeof(kg) == "number" then
		prompt.ObjectText = fruit.Name .. " · " .. Config.FormatWeight(kg, player:GetAttribute("Imperial") == true)
	end
end)

CollectionService:GetInstanceAddedSignal(TAG):Connect(format)
player:GetAttributeChangedSignal("Imperial"):Connect(formatAll)
formatAll()

return nil
