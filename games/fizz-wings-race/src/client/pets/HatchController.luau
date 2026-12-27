--!strict
-- Hatching at an egg stand.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local StateController = require(script.Parent.Parent.state.StateController)

local HatchState = require(script.Parent.HatchState)
local HatchPanel = require(script.Parent.HatchPanel)
local HatchReveal = require(script.Parent.HatchReveal)

local HatchController = { Priority = 56 }

-- Egg stand prompts
local function bindStand(instance: Instance)
	if not instance:IsA("BasePart") or HatchState.prompts[instance] then
		return
	end
	local egg = Formulas.GetEgg(instance:GetAttribute("EggId"))
	if not egg then
		return
	end
	local stand = instance
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = egg.Name
	prompt.ActionText = HatchState.H.PromptAction
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = HatchState.H.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand
	HatchState.prompts[stand] = prompt
	prompt.Triggered:Connect(function()
		HatchPanel.openFor(egg, stand)
	end)
end

function HatchController:Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	HatchState.hatchRemote = remotes:WaitForChild("HatchEgg") :: RemoteEvent
	HatchState.resultRemote = remotes:WaitForChild("HatchResult") :: RemoteEvent
	HatchState.needWinsRemote = remotes:WaitForChild("NeedWins") :: RemoteEvent
end

function HatchController:Start()
	local hud = HatchState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	HatchPanel.buildPanel(hud:WaitForChild("Root") :: Frame)
	HatchReveal.buildOverlay()

	local tag = Config.Tags.EggStand
	for _, instance in ipairs(CollectionService:GetTagged(tag)) do
		bindStand(instance)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(bindStand)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		HatchState.prompts[instance :: any] = nil -- an event stand is removed when its event ends (the prompt goes with it)
	end)

	HatchState.resultRemote.OnClientEvent:Connect(HatchReveal.onResult)
	FrameManager.Opened:Connect(function(name)
		if name == "Hatch" then
			HatchPanel.startWatch()
		end
	end)
	StateController.Changed:Connect(function(changed)
		if changed.wins or changed.passes or changed.pets or changed.events then
			HatchPanel.refreshPanel()
		end
	end)
end

HatchController.Hatch = HatchPanel.Hatch

return HatchController
