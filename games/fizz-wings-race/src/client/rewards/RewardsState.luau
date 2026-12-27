--!strict
-- What the reward windows share.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local HudController = require(script.Parent.Parent.hud.HudController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

export type GiftCell = {
	index: number,
	card: Frame,
	stroke: UIStroke?,
	icon: TextLabel,
	sub: TextLabel,
	button: GuiButton,
	label: TextLabel,
	last: number, -- os.clock() of the last click
}
export type DayCard = {
	stroke: UIStroke?,
	name: TextLabel,
	icon: TextLabel,
	sub: TextLabel,
	mark: TextLabel,
	paint: (string) -> (), -- "done" | "today" | "later"
	kind: (string) -> (), -- reward kind -> 3D icon
}

local RewardsState: any = {}

RewardsState.G = Config.GiftsUi
RewardsState.D = Config.DailyUi
RewardsState.O = Config.OfflineUi
RewardsState.RU = Config.RewardUi
RewardsState.LB = Config.Leaderboards
RewardsState.STYLE = Config.UiStyle
RewardsState.SKIN = ShopUiConfig.Ui
RewardsState.OFF = RewardsState.SKIN.Offline -- Offline Earnings popup (Claim + CLAIM 10X)
RewardsState.localPlayer = Players.LocalPlayer

RewardsState.remotes = {} :: { [string]: RemoteEvent }
RewardsState.giftCells = {} :: { GiftCell }
RewardsState.dayCards = {} :: { DayCard }

RewardsState.dailyLastClick = 0

RewardsState.shownOfflineId = nil :: number?
local strokeBase: { [UIStroke]: { color: Color3, thickness: number } } = {}

-- Helpers
function RewardsState.serverNow(): number
	return workspace:GetServerTimeNow()
end

function RewardsState.setMaxText(label: TextLabel, size: number)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
end

-- Card border: remember the HUD look, so a highlight can be undone.
function RewardsState.strokeOf(card: Frame): UIStroke?
	local stroke = card:FindFirstChildOfClass("UIStroke")
	if stroke then
		strokeBase[stroke] = { color = stroke.Color, thickness = stroke.Thickness }
	end
	return stroke
end

function RewardsState.setHighlight(stroke: UIStroke?, color: Color3?)
	local base = stroke and strokeBase[stroke]
	if not stroke or not base then
		return
	end
	stroke.Color = color or base.color
	stroke.Thickness = if color then base.thickness + 1 else base.thickness
end

-- icon, text for a reward (Config.RewardUi). Fizz / Wins amounts use the same formula as the server.
-- clampToBar (a reward that can be claimed now): a Fizz reward shows what the bar can still take, or BAR FULL (the server refuses it then).
function RewardsState.describe(reward: any, short: boolean, clampToBar: boolean?): (string, string)
	local kind = reward.Kind
	local template: string = (if short then RewardsState.RU.Short else RewardsState.RU.Lines)[kind] or ""
	local icon: string = RewardsState.RU.Icons[kind] or ""
	if kind == "Fizz" or kind == "Wins" then
		local fizz = tonumber(StateController.GetValue("fizz")) or 0
		local amount = Formulas.RewardAmount(reward, HudController.Context(), fizz)
		if kind == "Fizz" and clampToBar then
			local room = Formulas.FizzCap(tonumber(StateController.GetValue("rebirths")) or 0) - fizz
			if room < 1 then
				return icon, RewardsState.RU.BarFull
			end
			amount = math.min(amount, math.floor(room))
		end
		return icon, UiKit.Fill(template, { amount = Format.Number(amount) })
	elseif kind == "Boost" then
		return icon,
			UiKit.Fill(template, {
				what = Config.Shop.BoostWhat[reward.Boost] or "",
				minutes = tostring(math.floor((tonumber(reward.Seconds) or 0) / 60)),
			})
	elseif kind == "Pet" then
		local pet = Config.Pets[reward.Pet]
		return icon, UiKit.Fill(template, { name = if pet then pet.Name else "" })
	elseif kind == "Egg" then
		local egg = Formulas.GetEgg(reward.Egg)
		return icon, UiKit.Fill(template, { name = if egg then egg.Name else "Egg" })
	end
	return icon, ""
end

return RewardsState
