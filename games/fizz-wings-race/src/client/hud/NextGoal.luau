--!strict
-- The "Next:" line: how far the next zone is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)
local HudVisibility = require(script.Parent.HudVisibility)

local NextGoal: any = {}

-- Refresh from state
-- Next goal: "Next: SCHOOL — 3,200 m to go" (zone Fizz reaches at 100% charge, Formulas.ZoneFor, and the next threshold)
function NextGoal.refreshNextGoal(fizz: number)
	if not StateController.IsLoaded() then
		return
	end
	local worldId = tonumber(StateController.GetValue("currentWorld")) or 1
	local world = Formulas.GetWorld(worldId)
	local rebirths = tonumber(StateController.GetValue("rebirths")) or 0
	fizz = Formulas.NormFizz(fizz, rebirths) -- zones are defined on the normalised Fizz
	local zone = Formulas.ZoneFor(world.Id, fizz)
	local nextZone = world.Zones[zone + 1]
	local text: string
	local more = if nextZone then Formulas.RebirthsToReachBase(nextZone.Threshold, rebirths) else 0
	if nextZone and more > 0 then
		-- the next zone is above the Fizz cap: only rebirths get you there
		text =
			UiKit.Fill(if more == 1 then HudState.HUD.NextGoal.RebirthTextOne else HudState.HUD.NextGoal.RebirthText, {
				n = tostring(more),
				place = string.upper(nextZone.Place or ""),
			})
	elseif nextZone then
		text = UiKit.Fill(HudState.HUD.NextGoal.Text, {
			place = string.upper(nextZone.Place or ""),
			meters = Format.Meters(math.ceil(nextZone.Threshold - fizz)),
		})
	else
		local nextWorld = Config.Worlds[world.Id + 1]
		text = if nextWorld
			then UiKit.Fill(HudState.HUD.NextGoal.MaxText, { world = string.upper(nextWorld.Name) })
			else HudState.HUD.NextGoal.FinalText
	end
	if HudState.nextGoal.Text ~= text or not HudState.nextGoalOn then
		HudState.nextGoal.Text = text
		HudState.nextGoalOn = true
		HudVisibility.applyVisibility()
	end
end

-- Bar full: one toast per rebirth cycle (per session; a second one when the level is reached). The Rebirth button
-- wiggles only when a rebirth is really possible (full bar AND Formulas.RebirthLevel).
NextGoal.pulsing = false

return NextGoal
