--!strict
-- Everything a player sees of a holiday event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)

local EventState = require(script.Parent.EventState)
local EventShop = require(script.Parent.EventShop)
local EventWindow = require(script.Parent.EventWindow)
local PumpkinRings = require(script.Parent.PumpkinRings)
local PumpkinHunt = require(script.Parent.PumpkinHunt)
local Bats = require(script.Parent.Bats)

local EventController = { Priority = 45 }

-- On / off
local function setActive(on: boolean)
	if on == EventState.active then
		EventState.refreshHud()
		return
	end
	EventState.active = on
	if on then
		PumpkinRings.pumpkinRingsOn()
		Bats.buildBats()
		task.delay(1, function()
			PumpkinHunt.refreshHuntVisibility()
			PumpkinHunt.applyLights()
		end)
	else
		PumpkinRings.pumpkinRingsOff()
		Bats.clearBats()
		if EventState.windowFrame and EventState.windowFrame.Visible and not EventState.ownsCosmetics() then
			FrameManager.Close("Event")
		end
	end
	EventState.refreshHud()
	if EventState.windowFrame and EventState.windowFrame.Visible then
		EventShop.refreshWindow()
	end
end

function EventController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs({ "EventAction", "EventState", "EquipBottle", "EquipWings", "Teleport" }) do
		EventState.remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

function EventController:Start()
	local hud = EventState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	EventWindow.build(hud)

	EventState.remotes.EventState.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if payload.kind == "Gain" then
			EventState.popGain(tonumber(payload.amount) or 0)
			if payload.source == "Ring" then
				-- through a ring: the evil laugh (one at a time: a new ring restarts it)
				local laugh = EventState.H.Sources.RingLaugh
				if laugh then
					if EventState.laughSound and EventState.laughSound.Parent then
						EventState.laughSound:Stop()
						EventState.laughSound:Destroy()
					end
					local sound = SoundController.Play(laugh.Sound, { volume = laugh.Volume, pitch = laugh.Pitch })
					EventState.laughSound = sound
					if sound and laugh.MaxSeconds then
						-- keep it short: fade out after MaxSeconds
						task.delay(laugh.MaxSeconds, function()
							if sound.Parent then
								local fade =
									TweenService:Create(sound, TweenInfo.new(laugh.FadeSeconds or 0.3), { Volume = 0 })
								fade.Completed:Once(function()
									sound:Destroy()
								end)
								fade:Play()
							end
						end)
					end
				end
			end
			if payload.source == "Hunt" then
				SoundController.Play("Ring", { pitch = 1.5 }) -- a hidden pumpkin: the coin chime
				task.delay(0.2, PumpkinHunt.refreshHuntVisibility)
			end
		end
	end)

	StateController.Changed:Connect(function(changed)
		if changed.events or changed.cosmetics then
			EventState.refreshHud()
			PumpkinHunt.refreshHuntVisibility()
		end
		if
			EventState.windowFrame
			and EventState.windowFrame.Visible
			and (changed.events or changed.cosmetics or changed.bottles or changed.equippedBottle or changed.flight)
		then
			EventShop.refreshWindow()
		end
	end)

	ReplicatedStorage:GetAttributeChangedSignal(EventState.H.Attribute):Connect(function()
		setActive(Events.IsActive(EventState.NAME))
	end)
	-- the decoration (and its hunt pumpkins) is built by the server: catch it when it arrives
	Workspace.ChildAdded:Connect(function(child)
		if child.Name == "Event" then
			task.delay(1, function()
				PumpkinHunt.refreshHuntVisibility()
				PumpkinHunt.applyLights()
			end)
		end
	end)
	task.spawn(function()
		StateController.WaitForLoad()
		setActive(Events.IsActive(EventState.NAME))
		while true do
			task.wait(0.25)
			if EventState.active then
				PumpkinHunt.huntTick()
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			EventState.refreshHud()
			if EventState.active then
				PumpkinHunt.refreshHuntVisibility()
				PumpkinHunt.applyLights()
			end
		end
	end)
	RunService.Heartbeat:Connect(function()
		if EventState.active then
			Bats.stepBats(os.clock())
		end
	end)
end

return EventController
