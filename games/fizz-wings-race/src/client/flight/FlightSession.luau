--!strict
-- What happens when the server says start, retry or finish.

local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local HudController = require(script.Parent.Parent.hud.HudController)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight
local UI = F.Ui
local INPUT = F.Input
local RAD = math.rad
local BOOST_ACTION = "FizzFlightBoost"
local RESTART_ACTION = "FizzFlightRestart"

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local FlightHud = require(script.Parent.FlightHud)
local CustomSpeed = require(script.Parent.CustomSpeed)
local WingAnimation = require(script.Parent.WingAnimation)
local Breakables = require(script.Parent.Breakables)
local Ghost = require(script.Parent.Ghost)
local CharacterControl = require(script.Parent.CharacterControl)
local FlightLoop = require(script.Parent.FlightLoop)
local ResultCard = require(script.Parent.ResultCard)

local FlightSession = {}

-- Session events
function FlightSession.cleanup()
	FlightState.holdToken += 1 -- cancels a race-rewind countdown
	local _, _, heldRoot = FlightHelpers.character()
	if heldRoot and heldRoot.Anchored then
		heldRoot.Anchored = false
	end
	local f = FlightState.flight
	if f then
		f.active = false
	end
	FlightLoop.stopLoop()
	CharacterControl.stopSounds()
	if f then
		CharacterControl.freezeCharacter(false, nil)
	end
	CharacterControl.restoreCamera()
	Ghost.clearGhost()
	Breakables.restoreBroken(true)
	if f then
		for i = 1, #f.course.Rings do
			FlightLoop.setRingVisible(f.courseId, "Rings", "Ring_", i, true)
		end
		for i = 1, #f.course.BoostRings do
			FlightLoop.setRingVisible(f.courseId, "BoostRings", "Boost_", i, true)
		end
		for i = 1, #(f.course.RefuelRings or {}) do
			FlightLoop.setRingVisible(f.courseId, "RefuelRings", "Refuel_", i, true)
		end
	end
	FlightState.flight = nil
	WingAnimation.localWingTilt = nil
	ResultCard.hideCard()
	FlightHud.showFlightUi(false)
	ContextActionService:UnbindAction(BOOST_ACTION)
	ContextActionService:UnbindAction(RESTART_ACTION)
	FlightState.boostHeld, FlightState.touchBoost = false, false
	HudController.SetFlightLock(false)
	HudController.SetClipMode(StateController.GetValue("clipMode") == true)
end

function FlightSession.requestRestart()
	local f = FlightState.flight
	if f and not f.finished then
		FlightLoop.report("Restart")
	end
end

-- "Retry last ring for X Robux": ask the server to hold the flight here, then open the purchase (a saved credit is used at once)
function FlightSession.onPaidRetry()
	local f = FlightState.flight
	local price = FlightState.retryPrice
	if not f or price == nil or FlightState.retryAsked then
		return
	end
	FlightState.retryAsked = true
	if price == 0 then
		FlightLoop.report("RetryUse")
		return
	end
	FlightLoop.report("RetryAsk")
	Store.PromptProduct("FlightRetry" .. tostring(price))
end

local function onAction(name: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if name == BOOST_ACTION then
		FlightState.boostHeld = state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
	elseif name == RESTART_ACTION and state == Enum.UserInputState.Begin then
		FlightSession.requestRestart()
	end
	return Enum.ContextActionResult.Sink
end

local function bindActions()
	ContextActionService:BindActionAtPriority(
		BOOST_ACTION,
		onAction,
		false,
		Enum.ContextActionPriority.High.Value + 10,
		table.unpack(INPUT.BoostKeys)
	)
	ContextActionService:BindActionAtPriority(
		RESTART_ACTION,
		onAction,
		false,
		Enum.ContextActionPriority.High.Value + 10,
		table.unpack(INPUT.RestartKeys)
	)
end

function FlightSession.onState(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local kind = payload.kind
	if kind == "WalkBack" then
		PopupController.Toast(UI.WalkBackToast, "Error")
		return
	end
	if kind == "Locked" and payload.gear then
		-- name what is missing: the Fizz level (fuel) and / or the wings (glide) the server found first that are good enough
		local parts = {}
		local needLevel = tonumber(payload.needLevel) or 0
		if needLevel > 0 then
			table.insert(parts, UiKit.Fill(UI.FuelNeed, { level = tostring(needLevel) }))
		end
		local wings = F.Wings[tonumber(payload.needWings) or 0]
		if wings then
			table.insert(parts, wings.Name)
		end
		local course = F.Courses[payload.course]
		PopupController.Toast(
			UiKit.Fill(UI.GearToast, {
				level = if course then course.Short or course.Name else "?",
				gear = table.concat(parts, UI.GearJoin),
			}),
			"Error"
		)
		return
	end
	if kind == "Recommend" then
		-- Weaker gear than the level's recommendation; you start anyway
		local parts = {}
		local needLevel = tonumber(payload.needLevel) or 0 -- fuel = Fizz level
		if needLevel > 0 then
			table.insert(parts, UiKit.Fill(UI.FuelNeed, { level = tostring(needLevel) }))
		end
		local wings = F.Wings[tonumber(payload.needWings) or 0]
		if wings then
			table.insert(parts, wings.Name)
		end
		local course = F.Courses[payload.course]
		PopupController.Toast(
			UiKit.Fill(UI.RecommendToast, {
				level = if course then course.Short or course.Name else "?",
				gear = table.concat(parts, UI.GearJoin),
			}),
			"Error"
		)
		return
	end
	if kind == "Locked" then
		local need = F.Courses[payload.requires]
		PopupController.Toast(
			UiKit.Fill(UI.LockedToast, { level = if need then need.Short or need.Name else "?" }),
			"Error"
		)
		return
	end
	if kind == "Start" then
		FlightSession.cleanup()
		-- the HUD Wins counter keeps the pre-flight Wins until the clear's Wins fly into it back in the hub
		if not ResultCard.pendingWinsFly then
			HudController.HoldWins(900)
		end
		local f = FlightLoop.newFlight(payload)
		if not f then
			return
		end
		FlightState.flight = f
		FlightState.barFullShown = false
		HudController.SetClipMode(true)
		HudController.SetFlightLock(true) -- whatever else sets clipMode meanwhile, the side HUD stays off while flying
		FlightHud.showFlightUi(true)
		ResultCard.hideCard()
		bindActions()
		FlightLoop.resetRings(f)
		Ghost.loadGhost(f.courseId)
		local need = Formulas.MinRings(f.course)
		if need > 0 and f.course.World and UI.NeedRingsToast then -- world levels: say how many rings the finish needs
			PopupController.Toast(
				UiKit.Fill(UI.NeedRingsToast, { need = tostring(need), total = tostring(#f.course.Rings) }),
				"Default"
			)
		end

		FlightLoop.startLoop(f)
		CustomSpeed.refreshSpeedVisibility()
		return
	end
	local f = FlightState.flight
	if not f or (payload.id ~= f.id and not (kind == "Hub" and payload.id == nil)) then
		return
	end
	if kind == "Fizz" then
		local amount = tonumber(payload.amount) or 0
		if amount <= 0 and payload.full and not FlightState.barFullShown then
			FlightState.barFullShown = true
			PopupController.ShowText(Config.ShakeFx.BarFullPopup)
		end
	elseif kind == "Ring" then
		-- rings pay Fizz: a popup per ring, one toast for a combo (it carries the amount), BAR FULL once when the bar can't take more
		local gained = tonumber(payload.gain) or 0
		if gained > 0 then
			if (payload.combo or 0) > 0 then
				PopupController.Toast(
					UiKit.Fill(UI.ComboToast, { count = tostring(payload.combo), fizz = Format.Comma(gained) }),
					"LevelUp"
				)
			end -- a single ring: no floating number any more
		elseif payload.full and not FlightState.barFullShown then
			FlightState.barFullShown = true
			PopupController.ShowText(Config.ShakeFx.BarFullPopup)
		end
	elseif kind == "PlatformTriple" then
		-- you stepped on the gold platform of the finish deck: the 3x prompt (granted = the server sends you home)
		Store.PromptProduct("WinsTriple")
	elseif kind == "PlatformChoice" then
		if payload.choice == "x3" and ResultCard.pendingWinsFly then
			ResultCard.pendingWinsFly = (ResultCard.pendingWinsFly :: number) * Config.Products.WinsTriple.Times -- the 3x was bought: the triple flies in
		end
	elseif kind == "PlatformWarn" then
		PopupController.Toast(UiKit.Fill(UI.PlatformWarn, { s = tostring(payload.seconds or 10) }), "Default")
	elseif kind == "CheckpointDenied" then
		-- the server did not see you pass it: the finish will not count (FlightService ends the flight as "Missed")
		PopupController.Toast(UI.CheckpointMissedToast, "Error")
	elseif kind == "RingDenied" then
		f.collected[payload.index] = nil
		f.ringCount = math.max(0, f.ringCount - 1)
		FlightLoop.setRingVisible(f.courseId, "Rings", "Ring_", payload.index, true)
	elseif kind == "Result" then
		f.awaitingResult = false
		if f.active then
			-- the server ended it (cancel / timeout)
			f.active = false
			FlightLoop.stopLoop()
			CharacterControl.stopSounds()
			CharacterControl.freezeCharacter(false, nil)
			CharacterControl.restoreCamera()
		end
		ResultCard.showResult(payload)
	elseif kind == "RetryCountdown" then
		-- the retry was paid: count down on the button, the server flies you on from the last ring (Restart)
		FlightState.retryAsked = true
		FlightState.retryToken += 1
		local token = FlightState.retryToken
		task.spawn(function()
			for s = math.max(1, math.ceil(tonumber(payload.seconds) or 3)), 1, -1 do
				if FlightState.retryToken ~= token or not FlightState.card.Visible then
					return
				end
				FlightState.cardRetryPaid.Visible = true
				FlightState.cardRetryPaidCaption.Text = UiKit.Fill(UI.RetryCountdown, { s = tostring(s) })
				FlightHud.setCaptionPrice(FlightState.cardRetryPaidCaption, nil)
				task.wait(1)
			end
		end)
	elseif kind == "Restart" then
		-- a race rewind arrives WHILE flying: the old loop was still bound, so a second RenderStep binding
		-- doubled every step. Stop the running loop (and unfreeze) before starting again.
		if f.active then
			FlightLoop.stopLoop()
			CharacterControl.freezeCharacter(false, Vector3.zero)
			f.active = false
		end
		FlightState.holdToken += 1
		FlightState.retryToken += 1
		FlightState.retryPrice = nil
		FlightState.cardRetryPaid.Visible = false
		ResultCard.hideCard()
		FlightHud.showFlightUi(true)
		local cf: CFrame = payload.cframe
		local look = cf.LookVector
		f.pos = cf.Position
		f.yaw = math.atan2(-look.X, -look.Z)
		f.pitch = RAD(tonumber(payload.pitch) or 0)
		f.roll = 0
		f.speed = tonumber(payload.speed) or f.speed
		f.fuel = tonumber(payload.fuel) or f.fuelMax
		f.nextCheckpoint = (tonumber(payload.checkpoint) or 0) + 1
		f.finished = false
		f.awaitingResult = false
		f.streak = 0
		f.boostUsed = {}
		f.refuelUsed = {}
		f.collected = {}
		f.ringCount = 0
		for _, index in ipairs(payload.rings or {}) do
			f.collected[index] = true
			f.ringCount += 1
		end
		Breakables.restoreBroken(true)
		FlightLoop.resetRings(f)

		local hold = tonumber(payload.hold) or 0
		if hold > 0 then
			-- race rewind: stand still on the last ring with a big 3-2-1 in the middle, then launch at the restart speed
			local token = FlightState.holdToken
			local _, _, root = FlightHelpers.character()
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
				root.Anchored = true
			end
			local camera = Workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(cf.Position - look * 16 + Vector3.new(0, 5, 0), cf.Position + look * 30)
			local label = Instance.new("TextLabel")
			label.Name = "RewindCountdown"
			label.BackgroundTransparency = 1
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.4)
			label.Size = UDim2.fromOffset(300, 160)
			label.FontFace = Font.new(Config.UiStyle.Font, Enum.FontWeight.Heavy)
			label.TextScaled = true
			label.TextColor3 = Color3.new(1, 1, 1)
			local pop = Instance.new("UIScale")
			pop.Parent = label
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 5
			stroke.Color = Color3.fromRGB(20, 20, 28)
			stroke.Parent = label
			label.Parent = FlightState.gui
			task.spawn(function()
				local RE = Config.RaceEvent
				local tick = RE.CountTick or 1
				for s = 3, 1, -1 do -- coloured 3-2-1, CountTick each (hold = 3 x CountTick)
					if FlightState.holdToken ~= token or FlightState.flight ~= f then
						label:Destroy()
						return
					end
					label.Text = tostring(s)
					label.TextColor3 = (RE.CountColors and RE.CountColors[s]) or Color3.new(1, 1, 1)
					pop.Scale = 1.5
					TweenService
						:Create(
							pop,
							TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Scale = 1 }
						)
						:Play()
					SoundController.Play("Click")
					task.wait(math.min(tick, hold / 3))
				end
				label:Destroy()
				if FlightState.holdToken ~= token or FlightState.flight ~= f then
					return
				end
				local _, _, r = FlightHelpers.character()
				if r then
					r.Anchored = false
				end
				FlightLoop.startLoop(f)
			end)
		else
			FlightLoop.startLoop(f)
		end
	elseif kind == "Hub" or kind == "Abort" then
		FlightSession.cleanup()
		ResultCard.padTitles(false)
		local amount = ResultCard.pendingWinsFly
		ResultCard.pendingWinsFly = nil
		if amount and amount > 0 then
			task.delay(UI.WinsFlyDelay, ResultCard.flyWinsToWallet, amount)
		else
			HudController.ReleaseWins() -- no clear (crash, abort, race): show the real Wins again
		end
		CustomSpeed.refreshSpeedVisibility()
	end
end

return FlightSession
