--!strict
-- What the screen files share: its parts, the saved numbers and small helpers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)

local HudState: any = {}

HudState.HUD = Config.Hud
HudState.localPlayer = Players.LocalPlayer

-- Left-grid button -> panel name -> window object (all inside MainHUD.Root)
HudState.GRID_PANELS = {
	Shop = "Shop",
	Rebirth = "Rebirth",
	Gifts = "Gifts",
	Teleport = "Teleport",
	Pets = "Pets",
	Daily = "Daily",
	Bottles = "Bottles",
}
HudState.WINDOWS = {
	Shop = "Window_Shop",
	Rebirth = "Window_Rebirth",
	Gifts = "Window_Gifts",
	Daily = "Window_Daily",
	Teleport = "Window_Teleport",
	Pets = "Window_Pets",
	Bottles = "Window_Bottles",
	Worlds = "Window_Worlds",
	Offline = "Window_Offline",
	Settings = "Window_Settings",
}
HudState.FILLED_PANELS = { Bottles = true, Settings = true } -- no "coming soon" label
HudState.PACKS = {
	{ button = "PackS", product = "FizzPackS" },
	{ button = "PackM", product = "FizzPackM" },
	{ button = "PackL", product = "FizzPackL" },
}
HudState.FLOATING = { "HintLine", "NextGoal", "Banner", "StageCard", "Toasts", "SettingsButton" }
HudState.SIDE_BLOCKS = { "Left", "Right", "Bottom" }

-- instances

HudState.blocks = {} :: { [string]: GuiObject }
HudState.gridButtons = {} :: { [string]: GuiObject }
HudState.labels = {} :: { [string]: TextLabel }
HudState.packButtons = {} :: { [string]: GuiObject }
HudState.packAmounts = {} :: { [string]: TextLabel }
HudState.packPrices = {} :: { [string]: TextLabel }

HudState.levelBarFrame = nil :: Frame?
HudState.lastLevel = nil :: number?

HudState.boostLabels = {} :: { [string]: TextLabel }

HudState.remotes = {} :: { [string]: RemoteEvent }

-- state
HudState.clipSet = {} :: { [string]: boolean }
HudState.clipOn = false
HudState.flightLock = false
HudState.keepClear = {} :: { [string]: Rect }
HudState.clearHidden = {} :: { [string]: boolean }
HudState.cardActive = false
HudState.bannerOn = false
HudState.nextGoalOn = false
HudState.cardToken = 0
HudState.lastWorld = nil :: number?
HudState.ultraEndsAt = nil :: number?
HudState.refreshQueued = false
HudState.winsHold = nil :: number? -- while set, WinsCount shows this instead of the real Wins
HudState.winsShown = 0
HudState.holdToken = 0

-- Helpers
function HudState.child(parent: Instance, ...: string): Instance
	local current = parent
	for _, name in ipairs({ ... }) do
		local found = current:WaitForChild(name, 10)
		if not found then
			error(`[HudController] {current:GetFullName()} has no child "{name}"`)
		end
		current = found
	end
	return current
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- The numbers Formulas needs, from the replicated state (`inGroup` is replicated from Step 9).
function HudState.buildContext(): { [string]: any }
	local state = StateController.Get()
	local equippedIds: { string } = {}
	local pets = state.pets
	local equipped = state.equippedPets
	if type(pets) == "table" and type(equipped) == "table" then
		for _, uid in ipairs(equipped) do
			local pet = pets[uid]
			if type(pet) == "table" and type(pet.id) == "string" then
				table.insert(equippedIds, pet.id)
			end
		end
	end
	local boosts = if type(state.boosts) == "table" then state.boosts else {}
	local now = serverNow()
	return {
		level = Formulas.LevelOf(tonumber(state.fizz) or 0, tonumber(state.rebirths) or 0),
		rebirths = tonumber(state.rebirths) or 0,
		bottleIndex = tonumber(state.equippedBottle) or 1,
		padIndex = tonumber(state.equippedPad) or 1,
		wingsIndex = if type(state.flight) == "table" then tonumber(state.flight.wings) else nil,
		petBonusSum = Formulas.PetBonusSum(equippedIds),
		passes = if type(state.passes) == "table" then state.passes else {},
		fizzBoost = (tonumber(boosts.fizz2x) or 0) > now or (tonumber(state.serverBoostEnds) or 0) > now, -- own boost or the server's
		winsBoost = (tonumber(boosts.wins2x) or 0) > now,
		inGroup = state.inGroup == true,
		inShakeZone = false,
		worldId = tonumber(state.currentWorld) or 1,
	}
end

HudState.Context = HudState.buildContext

function HudState.promptProduct(key: string)
	Store.PromptProduct(key)
end

function HudState.promptPass(key: string)
	Store.PromptPass(key)
end

return HudState
