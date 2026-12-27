--!strict
-- The platforms after the finish and what each one pays.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local DataService = require(script.Parent.Parent.data.DataService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local ShakeService = require(script.Parent.Parent.shaking.ShakeService)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
type Session = FlightState.Session

local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)
local RetryLastRing = require(script.Parent.RetryLastRing)

local FinishPlatform = {}

-- Finish platform (Config.Flight.FinishPlatform, Formulas.FinishPlatform): after a clear you drop onto a deck behind the finish
-- portal and choose by stepping on a platform: green = FREE, gold = the R$84 prompt (bought = 3x). Then the tier hub, never the
-- course. The checks run here (checkPlatforms every FinishPlatform.CheckSeconds), the client only walks.
FinishPlatform.FP = F.FinishPlatform

local function enterPlatform(player: Player, session: Session, spec: any)
	session.state = "platform"
	session.platformAt = os.clock()
	session.triplePromptAt = nil
	session.onTriple = false
	session.platformWarned = false
	BottleHug.placeAt(player, FlightHelpers.localCF(session.course, spec.Land.R, spec.Land.Y, spec.Land.D))
	TelemetryService.OfferShown(player, "FinishTriple") -- analytics: the gold 3x pad is in front of the player
end

local function leavePlatform(player: Player, session: Session, choice: string)
	StartAndCheckpoints.send(player, { kind = "PlatformChoice", id = session.id, choice = choice })
	TelemetryService.LogCustom(player, "FinishGate_" .. choice)
	TelemetryService.LevelReward(player) -- analytics: onboarding 6, LevelRun 7 (FREE, 3x or the timer)
	FlightEnd.returnToHub(player)
end

function FinishPlatform.checkPlatforms()
	local now = os.clock()
	for player, session in pairs(FlightState.sessions) do
		if session.state ~= "platform" then
			continue
		end
		local course = session.course
		local spec = Formulas.FinishPlatform(course)
		local _, _, root = FlightHelpers.rootOf(player)
		if not spec or not root then
			continue
		end
		if StateService.GetSession(player, "tripleDone") == true then
			leavePlatform(player, session, "x3") -- the 3x product was granted (MonetizationService)
			continue
		end
		local waited = now - (session.platformAt or now)
		local sincePrompt = now - (session.triplePromptAt or -math.huge)
		if waited >= FinishPlatform.FP.ChooseSeconds and sincePrompt >= FinishPlatform.FP.PromptGraceSeconds then
			leavePlatform(player, session, "auto")
			continue
		end
		if not session.platformWarned and waited >= FinishPlatform.FP.ChooseSeconds - FinishPlatform.FP.WarnSeconds then
			session.platformWarned = true
			StartAndCheckpoints.send(
				player,
				{ kind = "PlatformWarn", id = session.id, seconds = FinishPlatform.FP.WarnSeconds }
			)
		end
		local p = FlightPath.For(course):Local(root.Position, spec.Land.D) -- (R, Y, D) on the course
		local r, y, d = p.X, p.Y, p.Z
		local m = FinishPlatform.FP.LeaveMargin
		if d < spec.D0 - m or d > spec.D1 + m or math.abs(r - spec.R) > spec.Width / 2 + m or y < spec.Y - m - 3 then
			-- walked / jumped off the deck (or pushed out): back onto it, never back up the course
			BottleHug.placeAt(player, FlightHelpers.localCF(course, spec.Land.R, spec.Land.Y, spec.Land.D))
			continue
		end
		local function onPad(pad: any): boolean
			local half = pad.Size / 2 + 0.5
			return math.abs(r - pad.R) <= half
				and math.abs(d - pad.D) <= half
				and y >= pad.Y - 1
				and y <= pad.Y + FinishPlatform.FP.PadTop
		end
		if onPad(spec.Free) then
			leavePlatform(player, session, "x1")
		elseif onPad(spec.Triple) then
			-- stepping ON the gold platform opens the prompt once (again only after stepping off, or after the cooldown)
			if not session.onTriple and sincePrompt >= FinishPlatform.FP.TriplePromptCooldown then
				session.triplePromptAt = now
				StartAndCheckpoints.send(player, { kind = "PlatformTriple", id = session.id }) -- the client opens the WinsTriple prompt (Store.PromptProduct)
			end
			session.onTriple = true
		else
			session.onTriple = false
		end
	end
end

function FinishPlatform.finish(player: Player, session: Session, ghost: any, gate: string?)
	local course = session.course
	session.gate = gate
	local seconds = os.clock() - session.startedAt
	local medal = FlightEnd.medalFor(course, seconds)
	-- Wins = the course's Wins x medal factor x Wins multipliers (passes, boosts); the card offers 3x on top
	local base = (course.Wins or F.Rewards.FinishWins) * (if medal then F.Rewards.MedalFactor[medal] else 1)
	local current = DataService.Get(player)
	local winsMult = if current then Formulas.WinsMult(ShakeService.BuildContext(player, current, false)) else 1
	local wins = if session.race then 0 else math.max(1, math.floor(base * winsMult + 0.5))
	local newBest = false
	local ghostText = RetryLastRing.decodeGhost(ghost)
	local balance = 0
	if not session.race then
		DataService.Update(player, function(p)
			p.wins += wins
			p.totalWinsEarned += wins
			balance = p.wins
			local best = p.flight.best[session.courseId]
			if not best or seconds < best then
				p.flight.best[session.courseId] = seconds
				newBest = true
				if ghostText then
					p.flight.ghosts[session.courseId] = { t = seconds, p = ghostText }
				end
			end
			return "flight"
		end)
	end
	TelemetryService.Economy(
		player,
		"Source",
		"Wins",
		wins,
		balance,
		"Gameplay",
		"LevelClear-" .. session.courseId,
		nil,
		true
	)
	StateService.SetSession(player, "lastFinishWins", wins) -- the 3x WINS product pays 2x this on top (MonetizationService)
	StateService.SetSession(player, "tripleDone", false)
	session.state = "finished"
	BottleHug.hug(player, false)
	local platform = if session.race then nil else Formulas.FinishPlatform(course) -- the finish platform: you choose FREE / 3x by walking into a gate
	local result = {
		kind = "Result",
		id = session.id,
		result = "Finish",
		platform = platform ~= nil,
		baseWins = if session.race then 0 else math.max(1, math.floor(base + 0.5)), -- the pads show this (no multipliers); `wins` is what you got
		distance = math.floor(
			FlightHelpers.forwardD(
				course,
				FlightHelpers.localCF(course, course.Finish.R, course.Finish.Y, course.Finish.D).Position
			)
		),
		rings = session.ringCount,
		total = #course.Rings,
		time = seconds,
		fizz = session.ringFizz + session.airFizz,
		wins = wins,
		medal = medal,
		newBest = newBest,
		medals = course.Medals,
		gate = gate, -- "x1" | "x3" (end gates): the client prompts the 3x product after "x3"
		pct = 100,
	}
	session.result = result
	if session.race then
		-- a race finish: no result card, no trophy pad / platform, straight to the lobby spawn
		task.delay(Config.RaceEvent.FinishReturnSeconds or 0.8, function()
			if FlightState.sessions[player] == session then
				FlightEnd.returnToHub(player, F.Tunnels.LobbyArrive)
			end
		end)
	else
		StartAndCheckpoints.send(player, result)
		if platform then
			enterPlatform(player, session, platform)
		else
			FlightEnd.scheduleReturn(player, session)
		end
	end
	TelemetryService.LevelFinished(player, session.courseId, course, medal, session.race) -- analytics: onboarding 5 / 7, LevelRun 6, progression complete
	if session.race then
		FlightState.RaceFinished:Fire(player, session.courseId, seconds)
	else
		FlightState.LevelCleared:Fire(player, session.courseId, medal, seconds, course, gate)
	end
end

return FinishPlatform
