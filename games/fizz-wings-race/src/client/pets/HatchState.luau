--!strict
-- What the egg windows share.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local Store: any = require(script.Parent.Parent.state.Store)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local HatchState: any = {}

HatchState.H = Config.Hatch
HatchState.BOTTLES = Config.Hud.Bottles -- button colors (can afford / can't)
HatchState.STYLE = Config.UiStyle
HatchState.SKIN = ShopUiConfig.Ui
HatchState.localPlayer = Players.LocalPlayer

-- panel

-- reveal overlay

HatchState.currentEgg = nil :: any
HatchState.currentStand = nil :: BasePart?
HatchState.busy = false -- a hatch was sent or is being shown
HatchState.animating = false
HatchState.waitToken = 0
HatchState.watchToken = 0
HatchState.queue = {} :: { { eggId: string, results: { any } } }

HatchState.prompts = setmetatable({}, { __mode = "k" }) :: any

-- Helpers
function HatchState.hasTriple(): boolean
	return Formulas.HasPass(StateController.GetValue("passes"), "TripleHatch")
end

function HatchState.petCount(): number
	local pets = StateController.GetValue("pets")
	local count = 0
	if type(pets) == "table" then
		for _ in pairs(pets) do
			count += 1
		end
	end
	return count
end

function HatchState.promptPass(key: string)
	local pass = Config.Passes[key]
	local id = if pass then pass.Id else 0
	if type(id) ~= "number" or id <= 0 then
		PopupController.Toast(Config.Toasts.ComingSoon, "Default")
		return
	end
	Store.SetEntry("HatchPanel")
	Store.Report("PromptedPurchase", key, "HatchPanel")
	MarketplaceService:PromptGamePassPurchase(HatchState.localPlayer, id)
end

function HatchState.distanceToBox(part: BasePart, position: Vector3): number
	local rel = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return Vector3.new(
		math.max(math.abs(rel.X) - half.X, 0),
		math.max(math.abs(rel.Y) - half.Y, 0),
		math.max(math.abs(rel.Z) - half.Z, 0)
	).Magnitude
end

return HatchState
