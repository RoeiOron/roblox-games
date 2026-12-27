--!strict
-- Opens the shop window of the stall you are standing at, and closes it when you walk away.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local SoundEffects = require(Client.audio.SoundEffects)
local Windows = require(Client.ui.Windows)

local StallPrompts = {}

local CLOSE_DISTANCE = 26

function StallPrompts.init()
	local counter: BasePart? = nil
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name ~= "OpenShop" then
			return
		end
		Windows.show(if prompt:GetAttribute("Shop") == "robux" then "robux" else "shop")
		counter = prompt.Parent :: BasePart
		SoundEffects.play("buy")
	end)
	RunService.Heartbeat:Connect(function()
		local root = Characters.root(Players.LocalPlayer)
		if counter and root and (root.Position - counter.Position).Magnitude > CLOSE_DISTANCE then
			Windows.close("shop") -- the Robux shop stays: it can be opened from anywhere
			counter = nil
		end
	end)
end

return StallPrompts
